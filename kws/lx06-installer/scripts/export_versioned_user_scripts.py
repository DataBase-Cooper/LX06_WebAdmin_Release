"""Export a versioned, credential-free script source bundle for Git tracking."""
from __future__ import annotations

import argparse
from pathlib import Path
import re
import shutil
import sys

ROOT = Path(__file__).resolve().parents[1]


def sanitize(text: str) -> str:
    replacements = {
        'DB_API_KEY': 'REPLACE_WITH_DOUBAO_API_KEY',
        'LOOKDOOR_PHONE': 'REPLACE_WITH_PHONE_NUMBER',
        'LOOKDOOR_DEVICE_ID': 'REPLACE_WITH_DEVICE_ID',
        'LOOKDOOR_EQUIPMENT_ID': 'REPLACE_WITH_EQUIPMENT_ID',
        'LOOKDOOR_PASSWORD_MD5': 'REPLACE_WITH_PASSWORD_MD5',
        'XZ_ACCESS_TOKEN': 'REPLACE_WITH_XIAOZHI_TOKEN',
        'XZ_WS_URL': 'wss://YOUR_XIAOZHI_HOST/xiaozhi/v1/',
    }
    for key, value in replacements.items():
        pattern = re.compile(r'(?m)^(\s*(?:export\s+)?)'+re.escape(key)+r'\s*=.*$')
        text = pattern.sub(lambda m: m.group(1)+key+'='+repr(value), text)
    return text


def main() -> None:
    parser = argparse.ArgumentParser()
    parser.add_argument('--release', type=Path, required=True)
    parser.add_argument('--version', required=True)
    args = parser.parse_args()
    source = args.release/'用户脚本'
    names = ('chatgpt_account.sh', 'grok_account.sh', 'deepseek_account.sh',
             'doubao_watch.sh', 'xz_watch.sh', 'door_open.sh')
    target = ROOT/'scripts/examples/user-scripts'/args.version
    if target.exists():
        raise SystemExit('versioned script export exists; preserve it: '+str(target))
    files = {}
    for name in names:
        path = source/name
        if not path.is_file():
            raise SystemExit('missing release script: '+name)
        files[name] = sanitize(path.read_text('utf8'))
    # Use the same private-value detector as the public-source exporter without
    # printing values. Fail closed if any source connection or credential remains.
    sys.path.insert(0, str(ROOT/'scripts'))
    from export_github import private_values, secret_hits, generic_secret
    from sanitize_script_payloads import sanitize_payloads
    secrets = private_values(args.release)
    for name, text in files.items():
        data = text.encode('utf8')
        data,_=sanitize_payloads(data,secrets)
        for value in secrets:
            replacement = (b'wss://YOUR_XIAOZHI_HOST/xiaozhi/v1/'
                           if value.startswith((b'wss://', b'ws://')) else b'REDACTED_PRIVATE_VALUE')
            data = data.replace(value, replacement)
        if secret_hits(data, secrets) or generic_secret(data):
            raise SystemExit('credential scan failed for versioned script: '+name)
        files[name] = data.decode('utf8')
    target.mkdir(parents=True)
    for name, text in files.items():
        (target/name).write_text(text, encoding='utf8', newline='\n')
    (target/'README.md').write_text(
        f'# User Script Sources - {args.version}\n\n'
        'These source copies are safe templates for review and adaptation. Personal values are replaced with placeholders. '
        'Fill in your own provider credentials, XiaoZhi endpoint, and door-controller settings before deployment. '
        'The public installer and firmware archives intentionally do not install or bundle these scripts.\n\n'
        'Files: ChatGPT, Grok, DeepSeek, Doubao, XiaoZhi, and door control. The door template cannot operate until the '
        'owner supplies valid device settings. Do not commit personal values to this directory.\n',
        encoding='utf8', newline='\n')
    print('VERSIONED_SCRIPTS_OK', args.version, 'files=', len(files))


if __name__ == '__main__':
    main()
