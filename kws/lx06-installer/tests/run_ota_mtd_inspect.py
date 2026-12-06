#!/usr/bin/env python3
"""Offline Linux/WSL runner; all artifacts go to the supplied Hermes scratch dir.
Never run a standalone helper against devices: only syscall-seam test ELFs run.
"""
import argparse
import hashlib
import json
from pathlib import Path
import subprocess

parser = argparse.ArgumentParser()
parser.add_argument("--out", required=True, type=Path)
parser.add_argument("--host-only", action="store_true")
args = parser.parse_args()
root = Path(__file__).resolve().parents[1]
out = args.out.resolve()
if "hermes/cache/scratch/" not in out.as_posix():
    parser.error("--out must be a subdirectory of Hermes cache/scratch")
out.mkdir(parents=True, exist_ok=True)
common = ["-std=c11", "-D_GNU_SOURCE", "-Wall", "-Wextra", "-Werror"]

def run(cmd, name, expected=0):
    result = subprocess.run([str(v) for v in cmd], capture_output=True)
    (out / (name + ".stdout")).write_bytes(result.stdout)
    (out / (name + ".stderr")).write_bytes(result.stderr)
    assert result.returncode == expected, (name, result.returncode, result.stderr.decode(errors="replace"))
    assert not result.stderr, (name, result.stderr)
    return result.stdout

backends = [("host", ["gcc", *common, "-g", "-fsanitize=address,undefined", "-fno-omit-frame-pointer", "-no-pie"], [])]
if not args.host_only:
    backends.append(("arm", ["arm-linux-gnueabihf-gcc", *common, "-O2", "-static"], ["qemu-arm"]))
report = {}
for name, compiler, prefix in backends:
    binary = out / ("test-" + name)
    run([*compiler, root / "tests/test_ota_mtd_inspect.c", "-o", binary], name + "-compile")
    summary = run([*prefix, binary], name + "-unit").decode().strip()
    print(name + ": " + summary, flush=True)
    geometry_binary = out / ("test-geometry-" + name)
    run([*compiler, root / "tests/test_ota_mtd_geometry.c", "-o", geometry_binary], name + "-geometry-compile")
    print(name + ": " + run([*prefix, geometry_binary], name + "-geometry").decode().strip(), flush=True)
    for scenario in ("normal", "max", "failure", "ecc-failure", "ecc-before-failure", "corrected-up", "corrected-wrap"):
        failed = scenario not in ("normal", "max")
        raw = run([*prefix, binary, "--json", scenario], name + "-json-" + scenario, int(failed))
        payload = json.loads(raw)
        assert payload["read_only"] is True and payload["writer_verified"] is False
        assert len(payload["partitions"]) == 4
        for index, part in enumerate(payload["partitions"]):
            assert part["name"] == ("boot0", "boot1", "system0", "system1")[index]
            assert part["mtd"] == index + 2 and part["ok"] is not failed
            # Legacy keys stay present with their existing meaning/types.
            for key in ("raw_bytes", "erase_bytes", "page_bytes", "bad_blocks", "ecc_failed", "bbt_blocks", "physical_usable_bytes"):
                assert type(part[key]) is int
            evidence = part["read_only_evidence"]
            assert evidence["mapping_qualified"] is False
            assert evidence["positions_stable"] is not failed
            assert evidence["bitmap_encoding"] == "hex-lsb0-physical-eraseblock"
            assert evidence["bitmap_geometry"] == {key: part[key] for key in ("raw_bytes", "erase_bytes", "page_bytes")}
            before = None if scenario == "ecc-before-failure" else 4294967295 if scenario == "corrected-wrap" else 7
            after = None if scenario in ("ecc-failure", "ecc-before-failure") else 8 if scenario == "corrected-up" else 0 if scenario == "corrected-wrap" else 7
            assert evidence["ecc_corrected_before"] == before
            assert evidence["ecc_before_valid"] is (before is not None)
            assert evidence["ecc_after_valid"] is (after is not None)
            assert evidence["ecc_corrected_after"] == after
            assert evidence["ecc_corrected_delta"] == (None if after is None else after - before)
            assert evidence["ecc_delta_semantics"] == "signed-counter-difference-no-wrap-inference"
            bitmap = bytes.fromhex(evidence["bad_block_bitmap_hex"])
            assert len(bitmap) == evidence["bitmap_bytes"]
            if failed:
                assert not bitmap and part["physical_usable_bytes"] == 0 and part["error"]
            else:
                count = part["raw_bytes"] // part["erase_bytes"]
                assert evidence["block_count"] == count
                assert evidence["scans_completed"] == 2 and len(bitmap) == (count + 7) // 8
                positions = {bit for bit in range(len(bitmap) * 8) if bitmap[bit // 8] & (1 << (bit % 8))}
                expected = {0, count // 2, count - 1} if scenario == "max" else {count // 2}
                assert positions == expected and len(positions) == part["bad_blocks"]
                assert part["physical_usable_bytes"] == part["raw_bytes"] - len(positions) * part["erase_bytes"]
        print(name + ": JSON " + scenario + " complete, compatible, fail-closed", flush=True)
    report[name] = summary
# Independent helper compile ONLY; never invoke it, not even under QEMU.
for name, compiler, _ in backends:
    binary = out / ("ota-mtd-inspect-" + name)
    release = [v for v in compiler if v not in ("-g", "-fsanitize=address,undefined", "-fno-omit-frame-pointer", "-no-pie")]
    run([*release, "-fstack-usage", root / "hooks/upgrade/ota-mtd-inspect.c", "-o", binary], name + "-helper-compile")
    report[name + "_helper_sha256"] = hashlib.sha256(binary.read_bytes()).hexdigest()
report["source_sha256"] = {str(path.relative_to(root)): hashlib.sha256(path.read_bytes()).hexdigest()
                           for path in (root / "hooks/upgrade/ota-mtd-inspect.c", root / "tests/test_ota_mtd_inspect.c", Path(__file__).resolve())}
(out / "report.json").write_text(json.dumps(report, indent=2) + "\n")
print("PASS: offline seams + JSON; standalone helpers compiled only; no device access")
