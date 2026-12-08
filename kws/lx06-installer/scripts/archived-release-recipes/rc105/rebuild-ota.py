#!/usr/bin/env python3
"""Rebuild V20261208.1-rc105.lx06ota from a verified V20261208.1-rc104.lx06ota baseline.

Usage (Linux / WSL with root or fakeroot, squashfs-tools, optional node & qemu-arm-static):
  sudo python3 rebuild-ota.py /path/to/V20261208.1-rc104.lx06ota ./V20261208.1-rc105.lx06ota
"""
from pathlib import Path
import hashlib, json, os, re, shutil, subprocess, sys, tempfile

HERE = Path(__file__).resolve().parent
INSTALLER_ROOT = HERE.parents[2]
PRIOR = "V20261208.1-rc104"
VERSION = "V20261208.1-rc105"
ROOTFS_BUDGET_BYTES = 40 * 1024 * 1024 - 2 * 128 * 1024

sys.path[:0] = [str(INSTALLER_ROOT / "scripts"), str(INSTALLER_ROOT / "scripts/ota")]
from online_upgrade_package import build, verify


def sha(path: Path) -> str:
    with path.open("rb") as f:
        return hashlib.file_digest(f, "sha256").hexdigest()


def extract_ota(ota_path: Path, kernel_out: Path, rootfs_out: Path) -> dict:
    info = verify(ota_path)
    ksize = int(info["kernel_size"])
    rsize = int(info["rootfs_size"])
    with ota_path.open("rb") as f:
        f.seek(4096)
        kernel_out.write_bytes(f.read(ksize))
        rootfs_out.write_bytes(f.read(rsize))
    assert sha(kernel_out) == info["kernel_sha256"]
    assert sha(rootfs_out) == info["rootfs_sha256"]
    return info


def listing(image: Path) -> dict:
    text = subprocess.check_output(["unsquashfs", "-ll", str(image)], text=True, errors="replace")
    rows = {}
    for line in text.splitlines():
        marker = "squashfs-root/"
        at = line.find(marker)
        if at >= 0:
            rows[line[at + len(marker):]] = line[:at].rstrip()
    return rows


def main():
    if len(sys.argv) != 3:
        raise SystemExit(f"Usage: {sys.argv[0]} <input-rc104.lx06ota> <output-rc105.lx06ota>")
    source = Path(sys.argv[1]).resolve()
    output = Path(sys.argv[2]).resolve()

    index_html = INSTALLER_ROOT / "hooks/webd/index.html"
    wake_report = INSTALLER_ROOT / "hooks/wakeword/wake-report.sh"
    html_text = index_html.read_text(encoding="utf-8")
    assert "owwTraining" not in html_text, "owwTraining must be removed from index.html"
    assert 'event.word === "你好小智" || event.word === "你好管家"' in html_text

    replacements = {
        "usr/lib/lx06/web/index.html": (index_html, 0o644),
        "usr/lib/lx06/wake-report.sh": (wake_report, 0o755),
    }

    with tempfile.TemporaryDirectory(prefix="lx06-rc105-rebuild-") as tmp:
        work = Path(tmp)
        kernel, original, root, packed = (work / n for n in ("kernel", "old.sqfs", "root", "new.sqfs"))
        header = extract_ota(source, kernel, original)
        assert header["version"] == PRIOR, f"Expected baseline {PRIOR}, got {header['version']}"
        exclude = work / "exclude-dev.txt"
        exclude.write_text("dev\n", encoding="ascii")
        subprocess.run(
            ["unsquashfs", "-q", "-no-progress", "-exclude-file", str(exclude), "-d", str(root), str(original)],
            check=True,
        )

        for rel, (src_file, mode) in replacements.items():
            dst = root / rel
            shutil.copyfile(src_file, dst)
            os.chmod(dst, mode)

        hash_manifest = root / "usr/lib/lx06/native-audio.sha256"
        new_lines = []
        for line in hash_manifest.read_text(encoding="ascii").splitlines():
            m = re.fullmatch(r"([0-9a-f]{64})  /([a-zA-Z0-9_./-]+)", line)
            assert m, f"Bad manifest line: {line}"
            old_h, rel = m.groups()
            actual_h = sha(root / rel)
            if rel in replacements:
                new_lines.append(f"{actual_h}  /{rel}")
            else:
                assert actual_h == old_h, f"Unexpected change in {rel}"
                new_lines.append(line)
        hash_manifest.write_text("\n".join(new_lines) + "\n", encoding="ascii", newline="\n")
        os.chmod(hash_manifest, 0o644)

        (root / "lx06-firmware-version").write_text(VERSION + "\n", encoding="ascii")
        wake_manifest_path = root / "usr/lib/lx06/wake-stack.json"
        wake_manifest = json.loads(wake_manifest_path.read_bytes())
        wake_manifest["version"] = VERSION
        for name, recorded in list(wake_manifest.get("files", {}).items()):
            item = root / name
            if item.is_file() and not item.is_symlink():
                actual = sha(item)
                if actual != recorded:
                    wake_manifest["files"][name] = actual
        wake_manifest_path.write_text(json.dumps(wake_manifest, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")

        subprocess.run(
            [
                "mksquashfs", str(root), str(packed), "-noappend", "-comp", "xz", "-b", "524288",
                "-Xbcj", "arm,armthumb", "-tailends", "-no-xattrs", "-no-exports", "-all-root",
                "-no-progress", "-p", "dev d 755 0 0", "-p", "dev/console c 600 0 0 5 1",
            ],
            check=True,
        )
        assert packed.stat().st_size <= ROOTFS_BUDGET_BYTES, f"Rootfs over budget: {packed.stat().st_size}"
        final = listing(packed)
        assert final["dev/console"].startswith("crw-------") and "5," in final["dev/console"]

        candidate = work / output.name
        build(kernel, packed, VERSION, candidate)
        result = verify(candidate)
        if output.exists():
            output.unlink()
        output.parent.mkdir(parents=True, exist_ok=True)
        shutil.copyfile(candidate, output)
        print(json.dumps({"version": VERSION, "output": str(output), "sha256": sha(output), "rootfs_sha256": result["rootfs_sha256"]}, indent=2))


if __name__ == "__main__":
    main()
