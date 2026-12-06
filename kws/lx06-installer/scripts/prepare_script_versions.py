"""Stamp and package the user-script batch without editing the input scripts."""
from collections.abc import Mapping
from datetime import date, datetime, timedelta, timezone
import argparse
import hashlib
import json
from pathlib import Path
import re
import shutil
import tempfile
import zipfile


MARKER = b"# LX06-SCRIPT-VERSION:"
MANIFEST = "文件校验.json"
PATTERN = re.compile(r"V([0-9]{8})-(?:rc|sh)([1-9][0-9]{0,7})")


def parse_version(version):
    match = PATTERN.fullmatch(version)
    if not match:
        raise ValueError(f"invalid script version: {version}")
    day = match[1]
    date(int(day[:4]), int(day[4:6]), int(day[6:]))
    return int(match[2])


def without_version(data):
    """Remove only a declared version in the initial comment block."""
    lines = data.splitlines(keepends=True)
    matches = []
    for index, line in enumerate(lines):
        if line.startswith(MARKER):
            matches.append(index)
        elif line.strip() and not line.lstrip().startswith(b"#"):
            break
    if len(matches) > 1:
        raise ValueError("duplicate script version declarations")
    if matches:
        del lines[matches[0]]
        return b"".join(lines)
    return data


def stamp(data, version):
    parse_version(version)
    body = without_version(data)
    if not body or b"\r" in body or b"\0" in body:
        raise ValueError("expected a nonempty LF shell script")
    position = body.index(b"\n") + 1 if body.startswith(b"#!") else 0
    mark = MARKER + b" " + version.encode("ascii") + b"\n"
    return body[:position] + mark + body[position:]


def fingerprint(data):
    return dict(bytes=len(data), sha256=hashlib.sha256(data).hexdigest())


def pick_version(previous: Mapping, bodies, changed_date):
    version = previous["script_version"]
    number = parse_version(version)
    entries = {name: meta["body_sha256"] for name, meta in previous["files"].items()
               if name.endswith(".sh")}
    if entries == {name: fingerprint(data)["sha256"] for name, data in bodies.items()}:
        return version.replace("-sh", "-rc", 1)
    next_version = f"V{changed_date:%Y%m%d}-rc{number + 1}"
    parse_version(next_version)
    return next_version


def package(source, output, firmware_version, version, previous=None, replacements=None):
    if output.exists() or output.resolve() == source.resolve():
        raise FileExistsError(output)
    replacements = replacements or {}
    files = sorted(path for path in source.iterdir() if path.name != MANIFEST)
    if any(not path.is_file() or path.is_symlink() for path in files):
        raise ValueError("script bundle input must be a flat directory of regular files")
    scripts = {path.name: path for path in files if path.suffix == ".sh"}
    if not scripts or not replacements.keys() <= scripts.keys():
        raise ValueError("replacement names must match existing shell scripts")
    bodies = {name: without_version(replacements.get(name, path).read_bytes())
              for name, path in scripts.items()}
    if previous is not None:
        today = datetime.now(timezone(timedelta(hours=8))).date()
        version = pick_version(previous, bodies, today)
    parse_version(version)
    output.parent.mkdir(parents=True, exist_ok=True)
    with tempfile.TemporaryDirectory(prefix=".script-version-", dir=output.parent) as tmp:
        stage = Path(tmp) / "package"
        stage.mkdir()
        folder = stage / "配套脚本"
        folder.mkdir()
        manifest = dict(version=version, script_version=version,
                        firmware_version=firmware_version, user_scripts_included=True, files={})
        for path in files:
            target = folder / path.name
            if path.name in bodies:
                body = bodies[path.name]
                data = stamp(body, version)
                if without_version(data) != body:
                    raise ValueError(f"unexpected content change: {path.name}")
                target.write_bytes(data)
                info = fingerprint(data) | {"body_sha256": fingerprint(body)["sha256"],
                                             "script_version": version}
            else:
                shutil.copyfile(path, target)
                info = fingerprint(target.read_bytes())
            manifest["files"][target.name] = info
        index = folder / MANIFEST
        index.write_text(json.dumps(manifest, ensure_ascii=False, indent=2) + "\n",
                         encoding="utf-8", newline="\n")
        archive = stage / f"LX06Scripts-{version}.zip"
        with zipfile.ZipFile(archive, "w", compression=zipfile.ZIP_DEFLATED) as z:
            for path in sorted(folder.iterdir()):
                z.write(path, path.name)
        with zipfile.ZipFile(archive) as z:
            if z.testzip() or json.loads(z.read(MANIFEST)) != manifest or set(z.namelist()) != {*manifest["files"], MANIFEST}:
                raise ValueError("script archive verification failed")
            for name, info in manifest["files"].items():
                if fingerprint(z.read(name)) != {key: info[key] for key in ("bytes", "sha256")}:
                    raise ValueError(f"archive member mismatch: {name}")
        stage.rename(output)
    return version, len(scripts)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("source", type=Path)
    parser.add_argument("output", type=Path)
    parser.add_argument("--firmware-version", required=True)
    revision = parser.add_mutually_exclusive_group(required=True)
    revision.add_argument("--version")
    revision.add_argument("--previous", type=Path, help="previous script package's 文件校验.json")
    parser.add_argument("--replace", action="append", default=[], metavar="NAME=PATH")
    args = parser.parse_args()
    replacements = {}
    for item in args.replace:
        name, sep, path = item.partition("=")
        if not sep or not path or name in replacements:
            parser.error("--replace requires distinct NAME=PATH arguments")
        replacements[name] = Path(path)
    previous = json.loads(args.previous.read_text(encoding="utf-8")) if args.previous else None
    version, count = package(args.source, args.output, args.firmware_version, args.version,
                             previous, replacements)
    print(f"{version} {count} scripts -> {args.output}")


if __name__ == "__main__":
    main()
