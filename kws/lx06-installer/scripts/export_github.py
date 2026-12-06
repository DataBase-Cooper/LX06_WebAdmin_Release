"""Create a source snapshot and a flashable release without private user scripts.

This exports an allowlist, not the development checkout or its browser state.
Private deployment scripts are read only to reject accidental secret inclusion.
No GitHub credentials are read, and this program never uploads or flashes.
"""
from __future__ import annotations

import argparse
import hashlib
import json
import os
from pathlib import Path, PurePosixPath
import re
import runpy
import shutil
import zipfile
from sanitize_script_payloads import sanitize_payloads

ROOT = Path(__file__).resolve().parents[1]
# These directories contain source/fixtures consumed by the generator and its
# C/Python regressions. Never export the surrounding reports or private evidence.
A_SOURCE_DIRS = ('docs/plan/parallel-evidence/a/settings-draft',
                 'docs/plan/parallel-evidence/a/wt1-draft')
A_SOURCE_SUFFIXES = {'.c', '.h', '.inc', '.patch', '.py', '.html', '.js'}
A_SOURCE_NAMES = {'README.md', 'inputs.json', 'preflight-inputs.json'}
SOURCE_DIRS = ('assets', 'elevhelper', 'web', 'third_party', 'hooks',
               'patches', 'scripts', 'tests', 'runtime', 'tools', 'keys')
EXCLUDED = {'build', 'out', 'data', 'evidence', 'backups', 'door',
            'prebuilt', '__pycache__', '.git', '.pytest_cache', '.sysroot-lib',
            'node_modules', 'ref', '用户脚本'}
TEXT_SUFFIXES = {'.go', '.mod', '.sum', '.py', '.c', '.cc', '.h', '.cpp', '.hpp',
                 '.sh', '.init', '.patch', '.ps1', '.bat', '.html', '.css', '.js',
                 '.cjs', '.mjs', '.json', '.txt', '.md', '.mk', '.in', '.ac',
                 '.am', '.m4', '.inc', '.s', '.pl', '.yml', '.yaml', '.v43'}
ASSET_SUFFIXES = {'.ico', '.png', '.svg', '.wav', '.mp3', '.onnx', '.npz', '.a', '.syso',
                  '.pem', '.pub'}
# These are Go embed inputs, not permission to export arbitrary DLLs.
WEBVIEW_VENDOR = {
    'third_party/go-webview2/webviewloader/sdk/x64/WebView2Loader.dll':
        dict(sha256='c4674acf95f0800793a4a6d61132adf5dfa694c218e482d86093494c4e84100a', bytes=137640,
             architecture='x64', embed='third_party/go-webview2/webviewloader/module_amd64.go'),
    'third_party/go-webview2/webviewloader/sdk/x86/WebView2Loader.dll':
        dict(sha256='758f4003d91b3b81951d95de28e0e03f96e23922a73d7fe0abf6f607e2a89f2b', bytes=107416,
             architecture='x86', embed='third_party/go-webview2/webviewloader/module_386.go'),
    'third_party/go-webview2/webviewloader/sdk/arm64/WebView2Loader.dll':
        dict(sha256='255cad81b768fb29e68d7b1605ec64e4daeed8ad0f8e8a4547e1304e8aec505d', bytes=124328,
             architecture='arm64', embed='third_party/go-webview2/webviewloader/module_arm64.go'),
}
WEBVIEW_LICENSES = {
    'third_party/go-webview2/LICENSE': '3f10f3374cf30076196eb239667ce6063c64e4275afd2b397f6343f69676bb79',
    'third_party/go-webview2/webviewloader/sdk/LICENSE.txt': '0af8f1b807512aae39c2ac1aa4d0cae65cabecb6fd554b8439a5162a0d6eca55',
}
RC24_VERSION = 'V20261101.1-rc24'
RC24_STAGE = ROOT/'build/rc24-production-source-attempt4'
RC24_STAGE_SHA = '1b56f7f66eafdbb8a56c6966763a3feb6303a922793e48ea2454ee67aca76e5b'
RC24_PREPARATION = ROOT/'build/rc24-scripts'
RC24_PREPARATION_SHA = '4d53cfe555175d01e68484455d91d07b538d50314d52d04cc50923ea25f8b3be'
RC24_REBUILD_BASE_STAGE_SHA = RC24_STAGE_SHA
RC24_BASE_VERSION = 'V20261031.1-rc23'
RC24_SCRIPT_NAMES = ('chatgpt_account.sh', 'grok_account.sh', 'deepseek_account.sh',
                     'xz_watch.sh', 'doubao_watch.sh', 'door_open.sh')

# The public source checkout need not support native symlinks on Windows. Only
# this small wrapper materializes the recorded link in a private ext4 stage;
# the reviewed rebuild driver and every actual C/C++ source remain exact.
RC24_PUBLIC_REBUILD = '''"""Rebuild the exported rc24 source on WSL/Linux, without private history.

Only the explicitly nominated matching baseline image and fixed cross-toolchain
are needed. This never deploys, reads accounts or contacts a network service.
"""
import argparse
import hashlib
import json
from pathlib import Path, PurePosixPath
import subprocess
import sys
import tempfile

def inside(root, name):
    parts=PurePosixPath(name).parts
    if not parts or name.startswith('/') or any(p in ('..','.') for p in parts) or '\\\\' in name:
        raise ValueError('Invalid source path')
    path=root.joinpath(*parts)
    if not path.resolve().is_relative_to(root.resolve()):
        raise ValueError('Escaping source path')
    return path

def main():
    parser=argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--image',type=Path,required=True)
    parser.add_argument('--output',type=Path,required=True)
    args=parser.parse_args();root=Path(__file__).resolve().parent
    raw=(root/'manifest.json').read_bytes();manifest=json.loads(raw)
    if manifest['source_export']['upstream_manifest_sha256']!='1b56f7f66eafdbb8a56c6966763a3feb6303a922793e48ea2454ee67aca76e5b':
        raise ValueError('Wrong reviewed audio composition')
    with tempfile.TemporaryDirectory(prefix='lx06-public-source-') as temporary:
        stage=Path(temporary)/'stage';stage.mkdir()
        for name,item in manifest['files'].items():
            source=inside(root,name)
            if not source.is_file() or source.is_symlink():raise ValueError('Missing source: '+name)
            data=source.read_bytes()
            if len(data)!=item['bytes'] or hashlib.sha256(data).hexdigest()!=item['sha256']:
                raise ValueError('Changed source: '+name)
            target=inside(stage,name);target.parent.mkdir(parents=True,exist_ok=True);target.write_bytes(data)
        for name,target in manifest['symlinks'].items():
            link=inside(stage,name);link.parent.mkdir(parents=True,exist_ok=True)
            resolved=(link.parent/target).resolve()
            if not resolved.is_relative_to(stage.resolve()):raise ValueError('Escaping overlay link')
            link.symlink_to(target)
        (stage/'manifest.json').write_bytes(raw)
        subprocess.run([sys.executable,str(stage/'src/rebuild_rc24_audio.py'),
            '--stage',str(stage),'--image',str(args.image.resolve()),
            '--output',str(args.output.resolve())],check=True)

if __name__=='__main__':main()
'''


def rc24_public_rebuild(stage_sha):
    """Bind a fresh public rebuild wrapper to the nominated exact stage."""
    if re.fullmatch('[0-9a-f]{64}', stage_sha) is None:
        raise ValueError('Explicit rc24 stage SHA256 required')
    anchor = repr(RC24_REBUILD_BASE_STAGE_SHA)
    if RC24_PUBLIC_REBUILD.count(anchor) != 1:
        raise ValueError('Non-unique public rebuild identity anchor')
    return RC24_PUBLIC_REBUILD.replace(anchor, repr(stage_sha), 1)


def configure_rc24_sources(stage_manifest, stage_sha, scripts, scripts_sha):
    """Select a new immutable attempt explicitly; never rewrite prior output."""
    global RC24_STAGE, RC24_STAGE_SHA, RC24_PREPARATION, RC24_PREPARATION_SHA
    manifest = Path(stage_manifest).resolve()
    prepared = Path(scripts).resolve()
    if manifest.name != 'manifest.json' or not manifest.parent.is_relative_to(ROOT.resolve()):
        raise ValueError('Nominated rc24 staging must be a local manifest.json')
    if not prepared.is_relative_to(ROOT.resolve()):
        raise ValueError('Nominated rc24 preparation must be local')
    for path, expected in ((manifest, stage_sha), (prepared/'provenance.json', scripts_sha)):
        if re.fullmatch('[0-9a-f]{64}', expected or '') is None or not path.is_file() or path.is_symlink() or sha(path) != expected:
            raise ValueError('Nominated rc24 input identity differs')
    RC24_STAGE, RC24_STAGE_SHA = manifest.parent, stage_sha
    RC24_PREPARATION, RC24_PREPARATION_SHA = prepared, scripts_sha


def sha(path):
    with path.open('rb') as stream:
        return hashlib.file_digest(stream, 'sha256').hexdigest()


def index(folder):
    return {p.relative_to(folder).as_posix(): {'sha256': sha(p), 'bytes': p.stat().st_size}
            for p in sorted(folder.rglob('*')) if p.is_file() and '.git' not in p.parts
            and p.name != '文件校验.json'}


def write_json(path, value):
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_text(json.dumps(value, ensure_ascii=False, indent=2) + '\n', 'utf8', newline='\n')


def private_values(release):
    """Never emit these values or their hashes in reports."""
    values = set()
    fields = r'(?:DB_API_KEY|LOOKDOOR_PHONE|LOOKDOOR_DEVICE_ID|LOOKDOOR_EQUIPMENT_ID|LOOKDOOR_PASSWORD_MD5|XZ_ACCESS_TOKEN)'
    for name in ('doubao_watch.sh', 'xz_watch.sh', 'door_open.sh'):
        matches = list((release/'用户脚本').rglob(name))
        for path in matches:
            text = path.read_text('utf8')
            for m in re.finditer(r'(?m)^(?:export[ \t]+)?' + fields + r'[ \t]*=[ \t]*([^\n]*)', text):
                value = m[1].strip().strip('\"\'')
                if len(value) >= 8 and not value.startswith(('$', '@')):
                    values.add(value.encode())
            # Deployment connection URLs may have secrets in paths or queries.
            if name == 'xz_watch.sh':
                for m in re.finditer(r'(?m)^XZ_WS_URL=([^\s]+)', text):
                    values.add(m[1].strip('\"\'').encode())
    if not values:
        raise ValueError('private baseline scripts required for secret exclusion check')
    return values


def secret_hits(data, values):
    return [value for value in values if value in data]


def generic_secret(data):
    patterns = (
        rb'\b(?:gh[pousr]_[A-Za-z0-9_]{25,}|github_pat_[A-Za-z0-9_]{25,})',
        rb'-----BEGIN (?:OPENSSH |RSA |EC |DSA )?PRIVATE KEY-----\r?\n[A-Za-z0-9+/=]{32,}',
        rb'(?im)^\s*(?:export\s+)?(?:DB_API_KEY|XZ_ACCESS_TOKEN|LOOKDOOR_PASSWORD_MD5)\s*=\s*[\"\x27]?[a-zA-Z0-9-]{20,}',
    )
    return any(re.search(pattern, data) for pattern in patterns)


def allowed_source(path, base):
    relative = path.relative_to(base)
    if any(part in EXCLUDED for part in relative.parts):
        return False
    if path.is_symlink() or path.name in {'nul', '脚本上传'}:
        return False
    if any(part.endswith(('.bak', '.old', '.live', '.log')) for part in relative.parts):
        return False
    if base == ROOT and relative.as_posix() in WEBVIEW_VENDOR:
        expected = WEBVIEW_VENDOR[relative.as_posix()]
        if path.stat().st_size != expected['bytes'] or sha(path) != expected['sha256']:
            raise ValueError('reviewed WebView2 SDK loader identity changed')
        return path.is_file()
    # Generators require these exact sanitized source templates. Never allow
    # arbitrary personal deployment templates or a broader .tpl directory.
    if relative.as_posix() in {
            'runtime/doubao/doubao_watch.sh.tpl',
            'scripts/examples/user-scripts/phone-bridge-v1/doubao_phone.sh.tpl'}:
        return path.is_file()
    # Factory dropbear SSH host key: binary dropbear format with no extension.
    # Deliberately public project resource -- see keys/README.md.
    if relative.as_posix() == 'keys/dropbear_rsa_host_key':
        return path.is_file()
    if path.name.endswith('.tpl') or path.name in {'xz_watch_lx06.sh', 'xz_exit_xiaoai.sh', 'xz_stop_reply.sh', 'package-lx06.sh'}:
        return False
    try:
        if not path.is_file():
            return False
        if path.suffix.lower() in TEXT_SUFFIXES | ASSET_SUFFIXES:
            return True
        if path.suffix or path.stat().st_size > 2_000_000:
            return False
        return b'\0' not in path.read_bytes()
    except OSError:
        return False


def webview_source_dependencies():
    """Pin all three architecture embeds and both distinct upstream licenses."""
    for name, entry in WEBVIEW_VENDOR.items():
        path = ROOT/name
        if not path.is_file() or path.is_symlink() or path.stat().st_size != entry['bytes'] or sha(path) != entry['sha256']:
            raise ValueError('missing/changed exact WebView2 Go embed: ' + name)
        expected = '//go:embed sdk/' + entry['architecture'] + '/WebView2Loader.dll'
        if expected not in (ROOT/entry['embed']).read_text():
            raise ValueError('WebView2 Go embed source changed: ' + entry['embed'])
    for name, expected in WEBVIEW_LICENSES.items():
        if sha(ROOT/name) != expected:
            raise ValueError('WebView2 redistribution license changed: ' + name)
    module = 'v0.0.0-20260205173254-56598839c808'
    if 'github.com/jchv/go-webview2 ' + module not in (ROOT/'go.mod').read_text():
        raise ValueError('reviewed local WebView2 upstream source reference changed')
    return dict(upstream='https://github.com/jchv/go-webview2', module_version=module,
        local_replace='third_party/go-webview2', loader_file_version='1.0.992.28',
        identification='Existing vendored PE file metadata and SHA; no network download or binary execution',
        loader_source='Microsoft WebView2 SDK carried by the pinned go-webview2 module',
        license=dict(binding='MIT', sdk_loader='BSD-3-Clause', files=WEBVIEW_LICENSES),
        required_go_embed_files=WEBVIEW_VENDOR,
        note='Only these three exact loader paths are allowlisted; no general DLL export')


def oem_source_dependencies():
    """Verify the existing exact OEM input closure before any export writes."""
    root = ROOT/'sysroot/oem-glibc-2.25'
    verifier = runpy.run_path(str(root/'verify.py'))
    verified = verifier['verify'](root)
    manifest = root/'SHA256SUMS.txt'
    files = {}
    for line in manifest.read_text(encoding='utf8').splitlines():
        checksum, name = line.split('  ', 1)
        path = safe_relative(root, name)
        if path.is_symlink() or sha(path) != checksum:
            raise ValueError('OEM export input changed: ' + name)
        files['sysroot/oem-glibc-2.25/' + name] = checksum
    files['sysroot/oem-glibc-2.25/SHA256SUMS.txt'] = sha(manifest)
    return files, dict(path='kws/lx06-installer/sysroot/oem-glibc-2.25',
        manifest_sha256=sha(manifest), library_directory_sha256=verified['sysroot_sha256'],
        input_files=len(files), purpose='fixed host relink inputs, headers, CRT and licenses; not installed firmware')


def safe_relative(root, name):
    """Use manifest names as paths, never as shell text or escaping targets."""
    if not isinstance(name, str) or not name or '\\' in name or ':' in name:
        raise ValueError('invalid source-manifest path')
    parts = PurePosixPath(name).parts
    if name.startswith('/') or any(part in ('.', '..') for part in parts):
        raise ValueError('escaping source-manifest path')
    path = root.joinpath(*parts)
    if not path.resolve().is_relative_to(root.resolve()):
        raise ValueError('source-manifest path leaves its nominated tree')
    return path


def checked_public_bytes(data, values, name):
    """Exact rc24 sources may be rejected, never silently rewritten for a SHA."""
    if secret_hits(data, values) or generic_secret(data):
        raise ValueError('private content in reviewed public source: ' + name)
    if name.endswith('.sh'):
        cleaned, changes = sanitize_payloads(data, values)
        if changes or cleaned != data:
            raise ValueError('reviewed source needs compressed-payload redaction: ' + name)
    return data


def rc24_public_source_bytes(data, values, name):
    """Only generator endpoint defaults may change; compiled inputs stay exact."""
    hits = secret_hits(data, values)
    if hits:
        if Path(name).suffix not in ('.py', '.sh') or any(not value.startswith((b'ws://', b'wss://')) for value in hits):
            raise ValueError('private value in exact rc24 compilation source: ' + name)
        for value in hits:
            data = data.replace(value, b'wss://YOUR_XIAOZHI_HOST/xiaozhi/v1/')
    return checked_public_bytes(data, values, name)


def rc24_source_inputs(values):
    """Read-only identity/privacy gate; never follows private script outputs."""
    stage = RC24_STAGE
    if sha(stage/'manifest.json') != RC24_STAGE_SHA:
        raise ValueError('rc24 final source-staging identity differs')
    manifest = json.loads((stage/'manifest.json').read_text('utf8'))
    if (manifest.get('schema') != 'lx06-rc24-production-audio-staging-v1'
            or not manifest.get('passed') or not manifest.get('canonical_unchanged')
            or manifest.get('status') != 'pending_acoustic'):
        raise ValueError('rc24 reviewed source-staging contract differs')
    actual = {p.relative_to(stage).as_posix() for p in stage.rglob('*')
              if p.is_file() and not p.is_symlink() and p != stage/'manifest.json'}
    if actual != set(manifest['files']):
        raise ValueError('unindexed/missing rc24 staging source')
    actual_links = {p.relative_to(stage).as_posix(): os.readlink(p)
                    for p in stage.rglob('*') if p.is_symlink()}
    if actual_links != manifest['symlinks']:
        raise ValueError('rc24 staging overlay link changed')
    for name, entry in manifest['files'].items():
        path = safe_relative(stage, name)
        if path.is_symlink() or not path.is_file() or path.stat().st_size != entry['bytes'] or sha(path) != entry['sha256']:
            raise ValueError('rc24 staging input changed: ' + name)
        # Only source/ROM bytes will be public. Actual evidence, traces and the
        # private preparation root are never copied or admitted by suffix.
        if name.startswith('src/'):
            rc24_public_source_bytes(path.read_bytes(), values, name)
        elif name.startswith('rom/'):
            checked_public_bytes(path.read_bytes(), values, name)
    if sha(RC24_PREPARATION/'provenance.json') != RC24_PREPARATION_SHA:
        raise ValueError('rc24 script preparation identity differs')
    preparation = json.loads((RC24_PREPARATION/'provenance.json').read_text('utf8'))
    if (preparation.get('schema') != 'lx06-rc24-script-preparation-v1'
            or preparation.get('version') != RC24_VERSION
            or preparation.get('base_version') != RC24_BASE_VERSION
            or preparation.get('stage_manifest_sha256') != RC24_STAGE_SHA
            or preparation.get('script_count') != 6
            or preparation.get('sanitized_template_count') != 6
            or not preparation.get('compressed_payloads_scanned')):
        raise ValueError('rc24 public template preparation contract differs')
    templates = RC24_PREPARATION/'public-templates'/RC24_VERSION
    if {p.name for p in templates.glob('*.sh')} != set(RC24_SCRIPT_NAMES):
        raise ValueError('six rc24 public templates required')
    for name in RC24_SCRIPT_NAMES:
        path = templates/name
        entry = preparation['scripts'][name]['public']
        if path.is_symlink() or path.stat().st_size != entry['bytes'] or sha(path) != entry['sha256']:
            raise ValueError('rc24 public template changed: ' + name)
        checked_public_bytes(path.read_bytes(), values, name)
    return manifest, preparation, templates


def normalized_rc24_recipes(commands):
    """Remove workstation/random scratch paths without changing build flags."""
    compilers = ('arm-linux-gnueabihf-gcc', 'arm-linux-gnueabihf-g++')
    builds = [c for c in commands if Path(c[0]).name in compilers and '-c' in c]
    first = builds[0]
    maps = [a for a in first if a.startswith('-ffile-prefix-map=')]
    source_map = next(a for a in maps if a.endswith('/src=.'))
    old_source = source_map[len('-ffile-prefix-map='):-2]
    old_stage = str(Path(old_source).parent)
    old_project = next(a for a in maps if a != source_map)[len('-ffile-prefix-map='):-2]
    old_scratch = str(Path(first[first.index('-o')+1]).parent.parent)
    replacements = {old_stage: '/__LX06_STAGING__', old_project: '/__LX06_SOURCE__',
                    old_scratch: '/__LX06_BUILD__'}
    pattern = re.compile('|'.join(re.escape(k) for k in sorted(replacements, key=len, reverse=True)))
    allowed = set(compilers) | {'arm-linux-gnueabihf-strip', 'arm-linux-gnueabihf-readelf'}
    result = [[pattern.sub(lambda m: replacements[m.group()], a) for a in c]
              for c in commands if Path(c[0]).name in allowed]
    if not result or any(old in json.dumps(result) for old in replacements):
        raise ValueError('rc24 public compile recipe retained a private build path')
    return result


def export_rc24_source(destination, values, identities):
    """Export a versioned source closure, never the private staging directory."""
    upstream, preparation, templates = rc24_source_inputs(values)
    prefix = Path('kws/lx06-installer')
    bundle_prefix = prefix/'runtime/model-adapter/releases'/RC24_VERSION/'native-audio'
    bundle = destination/bundle_prefix
    public_files = {}
    source_transforms = {}
    public_origins = json.loads((RC24_STAGE/'source-origins.json').read_text())
    stage_origin = RC24_STAGE.relative_to(ROOT).as_posix()
    preparation_origin = RC24_PREPARATION.relative_to(ROOT).as_posix()

    def emit(relative, data, origin, kind, original=None, in_bundle=True):
        checked_public_bytes(data, values, relative)
        target = safe_relative(bundle if in_bundle else destination, relative)
        if target.is_symlink(): raise ValueError('refusing to overwrite a source symlink')
        target.parent.mkdir(parents=True, exist_ok=True)
        target.write_bytes(data)
        entry = dict(sha256=sha(target), bytes=len(data), origin=origin, origin_kind=kind,
                     original_sha256=original or hashlib.sha256(data).hexdigest())
        identities[target.relative_to(destination).as_posix()] = entry
        if in_bundle: public_files[relative] = dict(sha256=entry['sha256'], bytes=entry['bytes'])

    # Every C/C++ source, fixture, header and third-party license is exact. ROM
    # products and startup code are safe compiled/derived outputs, not SDK libs.
    for name in sorted(upstream['files']):
        if name.startswith(('src/', 'rom/')):
            path = RC24_STAGE/name
            record = upstream['source_origins'].get(name.removeprefix('src/'))
            origin = record['source'] if name.startswith('src/') and record else stage_origin+'/'+name
            kind = record['kind'] if name.startswith('src/') and record else 'reviewed formal ROM output'
            original = path.read_bytes()
            public_data = rc24_public_source_bytes(original, values, name) if name.startswith('src/') else original
            if public_data != original:
                transformed = dict(original_sha256=sha(path), public_sha256=hashlib.sha256(public_data).hexdigest(),
                    transformation='Private generator WebSocket endpoint default replaced by YOUR_XIAOZHI_HOST; not a compiled ELF input')
                source_transforms[name] = transformed
                public_origins[name.removeprefix('src/')].update(public_export=transformed)
                kind = 'generator source with explicit private endpoint placeholder'
            emit(name, public_data, origin, kind, sha(path))
    recipes = normalized_rc24_recipes(json.loads((RC24_STAGE/'compile-commands.json').read_text()))
    emit('compile-commands.json', (json.dumps(recipes, ensure_ascii=False, indent=2)+'\n').encode(),
         stage_origin+'/compile-commands.json',
         'compile/link recipes with source and scratch prefixes normalized', sha(RC24_STAGE/'compile-commands.json'))
    emit('source-origins.json', (json.dumps(public_origins, ensure_ascii=False, indent=2)+'\n').encode(),
         stage_origin+'/source-origins.json',
         'upstream source origins plus explicit public generator endpoint transformations', sha(RC24_STAGE/'source-origins.json'))
    emit('upstream-staging-manifest.json', (RC24_STAGE/'manifest.json').read_bytes(),
         stage_origin+'/manifest.json',
         'exact metadata only; referenced raw evidence and stage scripts excluded', RC24_STAGE_SHA)
    emit('rebuild.py', rc24_public_rebuild(RC24_STAGE_SHA).encode(), 'scripts/export_github.py::rc24_public_rebuild',
         'portable source wrapper; materializes recorded ROM link only in temporary ext4')
    readme = f'''# {RC24_VERSION} native account-audio source

This is a source/build export of reviewed stage `{RC24_STAGE_SHA}`. It is not a
private staging dump, firmware package, account backup or acoustic acceptance.
All compilation C/C++/headers, third-party licenses and ROM products/startup code
are exact. Private WebSocket defaults in noncompiled Python/shell generators use
YOUR_XIAOZHI_HOST; every such change is explicit in source-origins.json. Compile
recipes only normalize workstation/random scratch prefixes.
`source-origins.json` explains every source; `upstream-staging-manifest.json`
preserves original identities and the metadata of intentionally excluded evidence.
Actual evidence/trace logs, generated stage scripts, accounts, recordings and
enrollment models are excluded. Six sanitized upload templates are separately at
`scripts/examples/user-scripts/{RC24_VERSION}/` in the project.

On WSL/Linux with the fixed ARM hardfloat GCC/G++ toolchain and unsquashfs:

```
python3 rebuild.py --image /path/to/matching/root.squashfs --output /new/output
```

The baseline is the rc23 official+SSH image whose SHA is in manifest.json. It
provides the original stock glibc2.25/SDK link libraries. No private build-history
folders, accounts or live device are required. The wrapper creates the original
ROM symlink in private temporary ext4 so Windows Git checkout need not preserve
symlinks. The exact reviewed src/rebuild_rc24_audio.py recompiles all11 ELF and
refuses any product SHA mismatch. It never deploys or executes the SDK.

The original stage independently rebuilt all11 ELF identically; this public
export must also be rebuilt after export. Local build success does not establish
real audio acceptance. See docs/rc24-production-audio-source-staging.md in the
project for the accepted source identities and the remaining real-device gate.
'''
    emit('README.md', readme.encode(), 'scripts/export_github.py::export_rc24_source',
         'public standalone rebuild and baseline-dependency instructions')
    dependencies = dict(schema='lx06-rc24-public-source-dependencies-v1', version=RC24_VERSION,
        baseline=dict(version=RC24_BASE_VERSION, flavor='official-ssh', filename='root.squashfs',
            sha256=upstream['baseline_image_sha256'], purpose='read-only original stock ABI/SDK link libraries',
            included_in_source=False, required_for_rebuild=True,
            acquisition='Use the matching project firmware release; do not substitute a live device or export account data'),
        toolchain='ARM hardfloat GCC/G++12 stock-compatible CRT, binutils, unsquashfs; see compile-commands.json',
        private_build_history_required=False, accounts_required=False, network_requests=False)
    emit('build-dependencies.json', (json.dumps(dependencies, ensure_ascii=False, indent=2)+'\n').encode(),
         'reviewed stage baseline SHA and compile recipes', 'public external source/build dependencies')
    descriptor = dict(schema='lx06-rc24-public-source-export-v1', version=RC24_VERSION,
        path=bundle_prefix.as_posix(), upstream_manifest_sha256=RC24_STAGE_SHA,
        preparation_sha256=RC24_PREPARATION_SHA, acoustic_status='see separate real-device acceptance',
        omitted=['evidence/*', 'scripts/* from private staging', 'private preparation root scripts',
                 'accounts', 'logs', 'recordings', 'enrollment models'],
        transformations=['compile recipe path prefixes normalized',
                         'known private endpoint defaults replaced only in noncompiled generators; source-origins records both hashes',
                         'manifest files describe public source closure; upstream manifest retained exactly',
                         'ROM symlink represented as metadata and created by rebuild.py only in temporary ext4'],
        source_transformations=source_transforms,
        overlay_symlinks=upstream['symlinks'], dependencies=dependencies)
    derived = dict(upstream)
    derived.update(files=public_files, source_origins=public_origins, source_export=descriptor)
    manifest_bytes = (json.dumps(derived, ensure_ascii=False, indent=2)+'\n').encode()
    # No physical links are required in the public checkout. rebuild.py recreates
    # precisely manifest.symlinks before invoking the untouched standalone tool.
    emit('manifest.json', manifest_bytes, 'reviewed final stage manifest plus explicit public closure',
         'derived public manifest; product and source identities unchanged', RC24_STAGE_SHA)
    expected = set(public_files)
    observed = {p.relative_to(bundle).as_posix() for p in bundle.rglob('*') if p.is_file() or p.is_symlink()}
    if observed != expected or any(p.is_symlink() for p in bundle.rglob('*')):
        raise ValueError('unindexed/stale/symlink file in managed rc24 public source bundle')
    template_prefix = prefix/'scripts/examples/user-scripts'/RC24_VERSION
    template_public = {}
    for name in RC24_SCRIPT_NAMES:
        path = templates/name
        emit((template_prefix/name).as_posix(), path.read_bytes(),
             preparation_origin+'/public-templates/'+RC24_VERSION+'/'+name,
             'exact sanitized versioned upload template from pinned preparation', sha(path), False)
        template_public[name] = preparation['scripts'][name]['public']
    provenance = dict(schema='lx06-rc24-public-template-provenance-v1', version=RC24_VERSION,
        preparation_sha256=RC24_PREPARATION_SHA, upstream_audio_manifest_sha256=RC24_STAGE_SHA,
        templates=template_public, private_scripts_included=False, private_preparation_included=False)
    emit((template_prefix/'provenance.json').as_posix(),
         (json.dumps(provenance, ensure_ascii=False, indent=2)+'\n').encode(),
         'public-only subset of pinned rc24 preparation identities', 'public template provenance only', in_bundle=False)
    descriptor['public_manifest_sha256'] = hashlib.sha256(manifest_bytes).hexdigest()
    descriptor['public_template_path'] = template_prefix.as_posix()
    return descriptor


def export_source(destination, values, version):
    identities = {}
    redactions = []
    collections = []
    webview = webview_source_dependencies()
    oem_files, oem = oem_source_dependencies()
    if version == RC24_VERSION:
        # Validate every pinned input before writing any part of an export.
        rc24_source_inputs(values)

    def copy(path, base, prefix, exact_sha=None):
        if exact_sha is None:
            if not allowed_source(path, base):
                return
        elif path.is_symlink() or not path.is_file() or sha(path) != exact_sha:
            raise ValueError('exact source dependency changed: ' + path.relative_to(base).as_posix())
        data = path.read_bytes()
        original_digest = hashlib.sha256(data).hexdigest()
        if exact_sha is not None:
            # Compiler input bytes may fail privacy checks, never be silently
            # rewritten into an apparently matching relink closure.
            checked_public_bytes(data, values, path.relative_to(base).as_posix())
        if exact_sha is None and path.suffix=='.sh':
            data,payload_changes=sanitize_payloads(data,values)
            if payload_changes:redactions.append((prefix/path.relative_to(base)).as_posix())
        hits = secret_hits(data, values)
        if hits and exact_sha is not None:
            raise ValueError('private value in exact source dependency')
        if hits:
            # Public clients require the user's endpoint via environment variables.
            if b'\0' in data or any(not value.startswith((b'wss://', b'ws://')) for value in hits):
                raise ValueError('private value in source: ' + str(path.relative_to(base)))
            for value in hits:
                data = data.replace(value, b'wss://YOUR_XIAOZHI_HOST/xiaozhi/v1/')
            redactions.append((prefix/path.relative_to(base)).as_posix())
        if generic_secret(data):
            raise ValueError('credential-shaped source content: ' + str(path.relative_to(base)))
        target = destination/prefix/path.relative_to(base)
        target.parent.mkdir(parents=True, exist_ok=True)
        target.write_bytes(data)
        identities[target.relative_to(destination).as_posix()] = {
            'sha256': sha(target), 'original_sha256': original_digest, 'bytes': len(data),
            'origin': path.relative_to(base).as_posix(),
            'origin_root': prefix.as_posix(), 'origin_kind': 'allowlisted development source'}
        if base == ROOT and path.relative_to(ROOT).as_posix() in WEBVIEW_VENDOR:
            identities[target.relative_to(destination).as_posix()].update(
                origin_kind='exact vendored WebView2 SDK loader required by Go embed',
                upstream=webview['upstream'], module_version=webview['module_version'],
                license='BSD-3-Clause; third_party/go-webview2/webviewloader/sdk/LICENSE.txt')

    prefix = Path('kws/lx06-installer')
    for p in ROOT.iterdir():
        if p.is_file() and (p.suffix in {'.go', '.mod', '.sum', '.bat', '.syso'} or p.name in {'DATA说明.md', 'AGENTS.md'}):
            copy(p, ROOT, prefix)
    for name in SOURCE_DIRS:
        for p in (ROOT/name).rglob('*'):
            copy(p, ROOT, prefix)
    # The pin includes binary SONAME/CRT files whose suffixes are deliberately
    # not allowed for arbitrary development-tree export.
    for name, checksum in sorted(oem_files.items()):
        copy(ROOT/name, ROOT, prefix, exact_sha=checksum)
    collections.append(dict(schema='lx06-oem-relink-source-closure-v1', **oem))
    repository = ROOT.parents[1]
    for name in A_SOURCE_DIRS:
        source = repository/name
        if not source.is_dir() or source.is_symlink():
            raise ValueError('missing required A source dependency: ' + name)
        for path in sorted(source.rglob('*')):
            if path.is_file() and (path.suffix.lower() in A_SOURCE_SUFFIXES or path.name in A_SOURCE_NAMES):
                relative = path.relative_to(repository).as_posix()
                safe_relative(repository, relative)
                copy(path, repository, Path('.'), exact_sha=sha(path))
    # Architecture/API documents, not historical device dumps or debug evidence.
    for p in (ROOT/'docs').glob('*.md'):
        if any(word in p.name for word in ('玻璃门', '用户脚本', '20261028', '20261029-候选', 'rc12')):
            continue
        copy(p, ROOT, prefix)
    for module, target in [('scratch/xz-client-rewrite', 'kws/scratch/xz-client-rewrite'),
                           ('lwake-c', 'kws/lwake-c')]:
        base = ROOT.parent/module
        for p in base.rglob('*'):
            copy(p, base, Path(target))
    # Credential-free developer helpers only; never copy generated upload scripts.
    for name in ('build_xz_deploy.py', 'build_webdeploy.py'):
        copy(ROOT.parent/'webdeploy166'/name, ROOT.parent/'webdeploy166', Path('kws/webdeploy166'))
    if version == RC24_VERSION:
        collections.append(export_rc24_source(destination, values, identities))
    write_json(destination/'source-manifest.json', {
        'schema': 'lx06-public-source-manifest-v2', 'version': version, 'files': identities,
        'source_collections': collections,
        'vendor_binary_dependencies': {'webview2_loaders': webview, 'oem_relink_inputs': oem},
        'endpoint_placeholders': sorted(redactions),
        'excluded': 'Private user scripts, personal door settings, recordings/models, account/browser state, raw device evidence/logs and private keys; only explicitly pinned sanitized versioned templates are included'})
    return identities


def verify_complete_installer(manifest, files):
    # A release is the entire usable installer minus private scripts and
    # generated runtime data. Fail closed if any listed tool/image is lost.
    expected = {name for name in manifest['files']
                if '用户脚本' not in Path(name).parts
                and Path(name).parts[0] != 'data'}
    required = {
        'LX06Installer.exe', 'elevhelper.exe',
        'flash-tool/bin/update.exe',
        'flash-tool/drivers/WorldCup_Device.inf',
        'flash-tool/drivers/dpinst64.exe',
        'official/root.squashfs', 'official/firmware.json',
        'official-ssh/root.squashfs', 'official-ssh/firmware.json',
        'init-apps/README.txt', 'README.txt',
    }
    if manifest.get('version') != 'V20261029.1-rc14':
        required.add('GITHUB提交说明.md')
    if not required <= expected:
        raise ValueError('private installer manifest lacks required payload: '
                         + ', '.join(sorted(required - expected)))
    if set(files) != expected:
        raise ValueError('incomplete public installer payload: '
                         + ', '.join(sorted(expected - set(files))))
    for name in expected - {'README.txt', 'init-apps/README.txt'}:
        if Path(name).name != 'firmware.json' and files[name]['sha256'] != manifest['files'][name]['sha256']:
            raise ValueError('installer payload changed unexpectedly: ' + name)


def export_release(source, destination, values, version, installer):
    manifest = json.loads((source/'文件校验.json').read_text('utf8'))
    for name, entry in manifest['files'].items():
        relative = Path(name)
        if '用户脚本' in relative.parts or relative.parts[0] == 'data' or relative.as_posix() == 'README.txt':
            continue
        if not installer and relative.parts[0] not in {'official', 'official-ssh'}:
            continue
        path = source/relative
        assert path.resolve().is_relative_to(source.resolve()) and sha(path) == entry['sha256'], name
        data = path.read_bytes()
        if secret_hits(data, values) or generic_secret(data):
            raise ValueError('private data in release file: ' + name)
        output = destination/relative
        output.parent.mkdir(parents=True, exist_ok=True)
        output.write_bytes(data)
        if relative.name == 'firmware.json':
            meta = json.loads(data)
            meta.pop('companion_scripts', None)
            meta.pop('script_variants', None)
            meta['user_scripts_included'] = False
            write_json(output, meta)
    (destination/'README.txt').write_text(
        f'LX06 {version} GitHub 分发包\n\n'
        '本包不包含用户脚本、个人密钥、小智连接配置或开门配置。\n'
        + ('解压全部文件后运行 LX06Installer.exe，不要单独移动 EXE。\n'
           '第 1 步检测并安装驱动，第 2 步选择固件，第 3 步按提示刷写。\n'
           '刷机时是否清 DATA 由用户自行选择。刷机期间不要断电或拔线。\n'
           if installer else '本包提供 official 与 official-ssh 两份 system0 镜像和完整校验信息。\n')
        + '官方固件无 SSH/Web；增强固件提供 SSH89、Web88 和 MFCC 本地唤醒。\n'
        'SSH 用户 root，默认密码 DB_COOPER；刷机后在 Web88 修改。\n'
        '默认不预装用户程序，个人脚本请在刷机后自行通过 Web88 上传。\n'
        '固件镜像以包内 SHA256 和 image-audit.json 为准；增强版包含多词路由修复。\n'
        '这是人工验收版，真人、长期噪音和大 DID 故障机云端恢复仍待验收。\n',
        'utf8', newline='\n')
    if installer:
        (destination/'init-apps').mkdir(exist_ok=True)
        (destination/'init-apps/README.txt').write_text('本版本不预装用户脚本。请通过 Web88 自行上传个人脚本。\n', 'utf8')
    files = index(destination)
    if installer:
        verify_complete_installer(manifest, files)
    write_json(destination/'文件校验.json', {'version': version, 'user_scripts_included': False,
                                           'acceptance_complete': False, 'files': files})
    # Version names contain dots: with_suffix() would truncate the release name.
    archive = destination.parent/(destination.name + '.zip')
    assert not archive.exists()
    with zipfile.ZipFile(archive, 'w', zipfile.ZIP_DEFLATED) as z:
        for name in [*files, '文件校验.json']:
            z.write(destination/name, name)
    with zipfile.ZipFile(archive) as z:
        assert z.testzip() is None
        assert set(z.namelist()) == set(files) | {'文件校验.json'}
        assert not any('用户脚本' in n or n.startswith('data/') for n in z.namelist())
        for name, expected in files.items():
            with z.open(name) as stream:
                assert hashlib.file_digest(stream, 'sha256').hexdigest() == expected['sha256'], name
    return {'name': archive.name, 'sha256': sha(archive), 'bytes': archive.stat().st_size,
            'members_verified': len(files)+1, 'user_scripts_included': False}


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--project', required=True, type=Path)
    parser.add_argument('--artifacts', required=True, type=Path)
    parser.add_argument('--version', default='V20261029.1-rc14')
    parser.add_argument('--resume', action='store_true', help='Resume an incomplete, unpublished source export')
    parser.add_argument('--source-only', action='store_true', help='Refresh source snapshot without touching verified release archives')
    parser.add_argument('--stage-manifest', type=Path, help='Explicit new rc24 stage manifest; all four rc24 input options are required together')
    parser.add_argument('--stage-sha', help='SHA256 of the nominated rc24 stage manifest')
    parser.add_argument('--scripts', type=Path, help='Matching rc24 prepared script directory')
    parser.add_argument('--scripts-sha', help='SHA256 of that preparation provenance.json')
    args = parser.parse_args()
    nominated = (args.stage_manifest, args.stage_sha, args.scripts, args.scripts_sha)
    if any(value is not None for value in nominated):
        if args.version != RC24_VERSION or not all(value is not None for value in nominated):
            parser.error('The four explicit rc24 input options must be supplied together for '+RC24_VERSION)
        configure_rc24_sources(*nominated)
    source = ROOT/'build/releases'/('LX06Installer-'+args.version)
    # A source-only rc24 audit can precede a complete private installer. Secrets
    # are checked against immutable private rc23 defaults, never copied from it.
    secret_baseline = (ROOT/'build/releases'/('LX06Installer-'+RC24_BASE_VERSION)
                       if args.version == RC24_VERSION else source)
    assert secret_baseline.is_dir()
    assert args.source_only or source.is_dir(), 'a complete matching private installer is required for release assets'
    assert (not (args.project/'kws').exists() or args.resume), 'preserve prior exports'
    assert args.source_only or not args.artifacts.exists() or (args.resume and not list(args.artifacts.glob('*.zip'))), 'preserve completed release archives'
    values = private_values(secret_baseline)
    files = export_source(args.project, values, args.version)
    if args.source_only:
        print(json.dumps({'source_files': len(files), 'release_archives_unchanged': True}))
        return
    args.artifacts.mkdir(parents=True, exist_ok=args.resume)
    packages = []
    for installer in (True, False):
        name = ('LX06Installer-' if installer else 'LX06Firmware-') + args.version + '-GitHub'
        packages.append(export_release(source, args.artifacts/name, values, args.version, installer))
    write_json(args.project/'releases'/('release-'+args.version+'.json'), {
        'version': args.version, 'assets': packages, 'source_files': len(files),
        'enhanced_image_changed_from_rc13': True, 'user_scripts_included': False,
        'flashed': False, 'acceptance_complete': False})
    (args.artifacts/'SHA256SUMS.txt').write_text(''.join(
        f"{p['sha256']}  {p['name']}\n" for p in packages), 'utf8')
    print(json.dumps({'source_files': len(files), 'assets': packages}, ensure_ascii=False, indent=2))


if __name__ == '__main__':
    main()
