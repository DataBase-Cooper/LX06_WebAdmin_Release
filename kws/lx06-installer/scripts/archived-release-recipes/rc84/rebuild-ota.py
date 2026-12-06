#!/usr/bin/env python3
"""Assemble the rc84 OTA from the verified rc83 LX06 OTA and this tagged source."""
import argparse
import hashlib
import json
import os
import subprocess
import sys
import tempfile
from pathlib import Path

HERE = Path(__file__).resolve().parent
PROJECT = HERE.parents[2]
sys.path[:0] = [str(PROJECT / "scripts"), str(PROJECT / "scripts/ota")]
from online_upgrade_package import build, verify
from repack_slot_fit import VERSION_MARKER, WAKE_MANIFEST, extract_ota, inventory, pack_compatible_rootfs

BASE_VERSION = "V20261205.1-rc83"
BASE_HASH = "5cbe15819f36ddb7e13115cc00b090d761e11f5d2c3f806dfc520786b7360e80"
WEB = "usr/lib/lx06/web/index.html"
RECOVERY = "usr/lib/lx06/xiaoai-recovery.sh"

def digest(path):
    with path.open("rb") as stream:
        return hashlib.file_digest(stream, "sha256").hexdigest()

def unpack(source, dest):
    subprocess.run(["unsquashfs", "-q", "-no-progress", "-processors", "4", "-d", dest, source],
                   check=True)

def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("base", type=Path, help="verified LX06 rc83 OTA")
    parser.add_argument("output", type=Path, help="path for new OTA")
    args = parser.parse_args()
    report = json.loads((HERE / "assembly.json").read_bytes())
    if args.output.exists() or os.geteuid() != 0 or digest(args.base) != BASE_HASH:
        parser.error("run as Linux root with the exact rc83 input and a new output path")
    with tempfile.TemporaryDirectory(prefix="lx06-rc84-") as temp:
        work = Path(temp)
        kernel, old, image, packed, check = (work / name for name in ("kernel", "old.sqfs", "image", "new.sqfs", "check"))
        header = extract_ota(args.base, kernel, old)
        if header["version"] != BASE_VERSION:
            raise ValueError("unexpected baseline version")
        unpack(old, image)
        original = inventory(image)
        for target, source in ((WEB, "hooks/webd/index.html"), (RECOVERY, "hooks/robust/xiaoai-recovery.sh")):
            path = PROJECT / source
            if digest(path) != report["files"][target]:
                raise ValueError(f"wrong source bytes for {source}")
            (image / target).write_bytes(path.read_bytes())

        manifest = json.loads((image / WAKE_MANIFEST).read_bytes())
        if manifest["version"] != BASE_VERSION:
            raise ValueError("unexpected wake manifest version")
        manifest["version"] = report["version"]
        for name in (WEB, RECOVERY):
            if manifest["files"][name] != original[name]["sha256"]:
                raise ValueError(f"unexpected baseline bytes for {name}")
            manifest["files"][name] = digest(image / name)
        (image / WAKE_MANIFEST).write_text(json.dumps(manifest, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")
        (image / VERSION_MARKER).write_text(report["version"] + "\n", encoding="ascii")

        # Match the original SquashFS build time and the four rewritten files' mtimes.
        for name in report["changed_paths"]:
            os.utime(image / name, (1796556034, 1796556034))
        os.environ["SOURCE_DATE_EPOCH"] = "1796556051"
        pack_compatible_rootfs(image, packed)
        unpack(packed, check)
        final = inventory(check)
        changes = {name for name in original.keys() | final.keys() if original.get(name) != final.get(name)}
        if (changes != set(report["changed_paths"]) or final != inventory(image)
                or any(digest(check / name) != value for name, value in report["files"].items())
                or packed.stat().st_size > report["system_slot_budget"]):
            raise ValueError("repacked slot or release inventory does not match rc84")
        ota = work / "new.lx06ota"
        build(kernel, packed, report["version"], ota)
        checked = verify(ota)
        if checked["kernel_sha256"] != report["kernel_sha256"] or checked["rootfs_sha256"] != report["rootfs_sha256"]:
            raise ValueError("repacked image hash differs from release")
        if digest(ota) != report["sha256"]:
            raise ValueError("OTA hash differs from release")
        with args.output.open("xb") as output, ota.open("rb") as source:
            while data := source.read(1024 * 1024):
                output.write(data)
        print(digest(args.output), args.output)

if __name__ == "__main__":
    main()
