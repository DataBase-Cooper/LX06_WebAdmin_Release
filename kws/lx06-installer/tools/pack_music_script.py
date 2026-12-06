"""Build an uploadable music script with its provider-specific helpers."""

import argparse
import base64
import gzip
import hashlib
import io
from pathlib import Path
import tarfile
import textwrap


PROVIDER_FILES = ('bilibili-catalog', 'login.sh', 'qr-png')
KEEPER_FILE_LIMIT = 256 * 1024
BEGIN = b'# LX06-MUSIC-PAYLOAD-BEGIN\n'
END = b'# LX06-MUSIC-PAYLOAD-END\n'


def pack(source, component_dir, output, no_login=False):
    script = source.read_bytes()
    placeholder = b'\nbundled_music_sha=\n'
    if script.count(placeholder) != 1 or b'\r' in script or not script.endswith(b'\n'):
        raise ValueError('expected an unpacked LF music script')
    components = ('bilibili-catalog',) if no_login else PROVIDER_FILES
    if no_login and not (component_dir / 'music-pcm').is_file():
        raise ValueError('the public catalogue script must include its player and preflight component')
    if (component_dir / 'music-pcm').is_file():
        if script.count(b'\nbundled_music_pcm=0\n') != 1:
            raise ValueError('expected the music-pcm capability declaration')
        script = script.replace(b'\nbundled_music_pcm=0\n', b'\nbundled_music_pcm=1\n')
        components += ('music-pcm',)
    archive = io.BytesIO()
    with gzip.GzipFile(fileobj=archive, mode='wb', mtime=0) as compressed:
        with tarfile.open(fileobj=compressed, mode='w|', format=tarfile.USTAR_FORMAT) as payload:
            for name in components:
                data = (component_dir / name).read_bytes()
                if len(data) > KEEPER_FILE_LIMIT:
                    raise ValueError(f'{name} exceeds the keeper file size limit')
                info = tarfile.TarInfo(name)
                info.size = len(data)
                info.mode = 0o700
                payload.addfile(info, io.BytesIO(data))
    contents = archive.getvalue()
    if len(contents) > KEEPER_FILE_LIMIT:
        raise ValueError('compressed music archive exceeds the keeper file size limit')
    digest = hashlib.sha256(contents).hexdigest().encode('ascii')
    encoded = textwrap.wrap(base64.b64encode(contents).decode('ascii'), 76)
    comments = ''.join(f'# data {line}\n' for line in encoded).encode('ascii')
    packed = script.replace(placeholder, b'\nbundled_music_sha=' + digest + b'\n')
    packed += b'\n' + BEGIN + comments + END
    if len(packed) >= 1024 * 1024:
        raise ValueError('music script exceeds the Web88 script size limit')
    output.write_bytes(packed)
    output.chmod(0o755)


if __name__ == '__main__':
    args = argparse.ArgumentParser(description=__doc__)
    args.add_argument('source', type=Path)
    args.add_argument('component_dir', type=Path)
    args.add_argument('output', type=Path)
    args.add_argument('--no-login', action='store_true',
                      help='package the catalogue and playback components without the legacy login assets')
    pack(**vars(args.parse_args()))
