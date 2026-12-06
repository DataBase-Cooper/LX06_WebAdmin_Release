"""Fail if public source, archive members or extracted firmware contains a private value.

Run after export_github.py. This scans *decompressed* SquashFS files, not just
compressed bytes. The private baseline stays local and is never printed.
"""
from pathlib import Path
import gzip
import io
import re
import subprocess
import sys
import tempfile
import zipfile

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT/'scripts'))
from export_github import generic_secret, private_values, secret_hits


def check(data, values, label, vendor_key=False):
    # The unchanged stock libmibrainsdk.so embeds vendor key-formatted data.
    # Personal literals are still checked, and no other file gets this waiver.
    if secret_hits(data, values) or (not vendor_key and generic_secret(data)):
        raise RuntimeError('private content found in '+label)


def check_script_payloads(data, values, label):
    """Inspect generated octal gzip payloads without executing upload scripts.

    A scan of shell text alone cannot see literals inside compressed clients.
    Match only our literal printf format and bound decompression to 8 MiB.
    """
    groups={}
    pattern=rb"printf[ \t]+'((?:\\[0-3][0-7]{2})+)'[ \t]*>>[ \t]*\"([^\"\r\n]+[.]gz)\""
    for match in re.finditer(pattern,data):
        raw=bytes(int(v,8) for v in re.findall(rb'\\([0-3][0-7]{2})',match[1]))
        groups.setdefault(match[2],bytearray()).extend(raw)
    for payload in groups.values():
        with gzip.GzipFile(fileobj=io.BytesIO(payload)) as stream:decoded=stream.read(8*1024*1024+1)
        if len(decoded)>8*1024*1024:raise RuntimeError('oversize script payload in '+label)
        check(decoded,values,label+' embedded client')
    return len(groups)


def main():
    project = Path(sys.argv[1])
    artifacts = Path(sys.argv[2])
    version = sys.argv[3]
    source = ROOT/'build/releases'/('LX06Installer-'+version)
    values = private_values(source)
    scanned = 0
    payloads = 0
    for path in project.rglob('*'):
        if '.git' in path.parts or not path.is_file():
            continue
        relative = path.relative_to(project)
        placeholder_template = relative.as_posix() in {'kws/lx06-installer/runtime/doubao/doubao_watch.sh.tpl', 'kws/lx06-installer/scripts/examples/user-scripts/phone-bridge-v1/doubao_phone.sh.tpl'}
        if '用户脚本' in relative.parts or (path.name.endswith('.tpl') and not placeholder_template):
            raise RuntimeError('private script path in source')
        data=path.read_bytes()
        check(data, values, 'source '+str(relative))
        if path.suffix=='.sh':payloads+=check_script_payloads(data,values,'source '+str(relative))
        scanned += 1
    images = {}
    for archive in sorted(artifacts.glob('*.zip')):
        with zipfile.ZipFile(archive) as z:
            assert z.testzip() is None
            for name in z.namelist():
                relative = Path(name)
                if '用户脚本' in relative.parts or relative.parts[0] == 'data':
                    raise RuntimeError('private path in release '+name)
                data = z.read(name)
                check(data, values, 'release '+name)
                scanned += 1
                if name.endswith('/root.squashfs'):
                    images[relative.parts[0]] = data
    with tempfile.TemporaryDirectory(prefix='lx06-public-audit-') as td:
        temp = Path(td)
        for flavor, data in images.items():
            image = temp/(flavor+'.squashfs')
            image.write_bytes(data)
            tree = temp/flavor
            subprocess.run(['unsquashfs', '-q', '-d', str(tree), str(image)],
                           check=True, stdout=subprocess.DEVNULL)
            for path in tree.rglob('*'):
                if path.is_symlink() or not path.is_file():
                    continue
                relative = path.relative_to(tree)
                if relative.parts[0] == 'data':
                    raise RuntimeError('DATA payload in firmware '+str(relative))
                check(path.read_bytes(), values, 'image '+flavor+'/'+str(relative),
                      vendor_key=relative.as_posix() == 'usr/lib/libmibrainsdk.so')
                scanned += 1
    print('PASS public source, ZIP members and extracted firmware scanned:',
          scanned, 'files; embedded script clients:', payloads, '; images:', ','.join(sorted(images)),
          '(private values withheld)')


if __name__ == '__main__':
    main()
