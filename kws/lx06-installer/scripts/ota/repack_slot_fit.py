"""Repack a trusted LX06 OTA for the 38 MiB system-slot layout."""

import argparse
import hashlib
import json
import os
from pathlib import Path
import subprocess
import sys
import tempfile

ROOT = Path(__file__).resolve().parents[2]
sys.path[:0] = [str(ROOT / "scripts"), str(ROOT / "tools")]
from build_rc20_images import inventory
from online_upgrade_package import (
    HEADER_SIZE, build, image_prefix, parse_header, regular_input, transfer, valid_version,
)

SYSTEM_SLOT_BYTES = 38 * 1024 * 1024
ERASE_BLOCK_BYTES = 128 * 1024
ROOTFS_BUDGET_BYTES = SYSTEM_SLOT_BYTES - 2 * ERASE_BLOCK_BYTES
SQUASHFS_BLOCK_BYTES = 512 * 1024
VERSION_MARKER = "lx06-firmware-version"
WAKE_MANIFEST = "usr/lib/lx06/wake-stack.json"


def pack_compatible_rootfs(tree, image):
    """Build the compatible image and enforce its budget before OTA assembly."""
    subprocess.run(
        ["mksquashfs", tree, image, "-noappend", "-comp", "xz", "-b", str(SQUASHFS_BLOCK_BYTES),
         "-Xbcj", "arm,armthumb", "-tailends", "-no-xattrs", "-no-exports", "-all-root",
         "-processors", "4", "-no-progress"],
        stdout=sys.stderr, check=True,
    )
    size = image.stat().st_size
    if size > ROOTFS_BUDGET_BYTES:
        raise ValueError(f"system image is {size} bytes, over the {ROOTFS_BUDGET_BYTES}-byte OTA budget")


def extract_ota(path, kernel, rootfs):
    payload = hashlib.sha256()
    with regular_input(path) as source:
        fields = parse_header(source.read(HEADER_SIZE))
        for part, destination in (("kernel", kernel), ("rootfs", rootfs)):
            size = int(fields[f"{part}_size"])
            image_prefix(source, part, size)
            with destination.open("wb") as out:
                digest = transfer(source, size, payload, out)
            if digest != fields[f"{part}_sha256"]:
                raise ValueError(f"{part} SHA-256 mismatch")
        if source.read(1) or payload.hexdigest() != fields["payload_sha256"]:
            raise ValueError("OTA length or payload SHA-256 mismatch")
    return fields


def repack(source, version, output):
    if os.geteuid() != 0:
        raise ValueError("run as root in WSL to preserve firmware filesystem metadata")
    valid_version(version)
    if os.path.lexists(output):
        raise FileExistsError(f"output exists: {output}")
    with tempfile.TemporaryDirectory(prefix="lx06-slot-fit-", dir="/var/tmp") as folder:
        work = Path(folder)
        kernel, rootfs, image = (work / name for name in ("boot.img", "base.sqfs", "fit.sqfs"))
        baseline = extract_ota(source, kernel, rootfs)
        tree = work / "root"
        subprocess.run(["unsquashfs", "-q", "-d", tree, rootfs], stdout=sys.stderr, check=True)
        before = inventory(tree)
        marker, wake_path = tree / VERSION_MARKER, tree / WAKE_MANIFEST
        wake = json.loads(wake_path.read_text(encoding="utf-8"))
        if (version == baseline["version"] or marker.read_text(encoding="utf-8").strip() != baseline["version"]
                or wake["version"] != baseline["version"]):
            raise ValueError("the baseline versions must agree and the output needs a new version")
        marker.write_text(version + "\n", encoding="utf-8")
        wake["version"] = version
        wake_path.write_text(json.dumps(wake, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")

        pack_compatible_rootfs(tree, image)
        checked = work / "verified"
        subprocess.run(["unsquashfs", "-q", "-d", checked, image], stdout=sys.stderr, check=True)
        after = inventory(checked)
        changed = {name for name in before.keys() | after.keys() if before.get(name) != after.get(name)}
        version_files = {VERSION_MARKER, WAKE_MANIFEST}
        if changed != version_files or any(after[name] != dict(before[name], sha256=after[name]["sha256"])
                                           for name in version_files):
            raise ValueError(f"unexpected packed filesystem change: {sorted(changed)}")
        if (checked / VERSION_MARKER).read_text(encoding="utf-8") != version + "\n" or json.loads(
                (checked / WAKE_MANIFEST).read_text(encoding="utf-8")) != wake:
            raise ValueError("packed version metadata differs from the staged files")
        result = build(kernel, image, version, output)
    return {
        **result, "source_version": baseline["version"], "squashfs_block_bytes": SQUASHFS_BLOCK_BYTES,
        "system_slot_bytes": SYSTEM_SLOT_BYTES, "rootfs_budget_bytes": ROOTFS_BUDGET_BYTES,
        "system_slot_headroom_bytes": SYSTEM_SLOT_BYTES - int(result["rootfs_size"]),
        "paths_checked": len(after), "changed_files": sorted(changed),
    }


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--source", type=Path, required=True)
    parser.add_argument("--version", required=True)
    parser.add_argument("--output", type=Path, required=True)
    args = parser.parse_args()
    try:
        result = repack(args.source, args.version, args.output)
    except (OSError, ValueError, subprocess.CalledProcessError) as exc:
        parser.exit(1, f"error: {exc}\n")
    print(json.dumps(result, indent=2))


if __name__ == "__main__":
    main()
