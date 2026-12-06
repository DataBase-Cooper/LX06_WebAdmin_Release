"""Build an installer-only revision, preserving the audited firmware bytes."""
from __future__ import annotations
import argparse
import json
import re
import shutil
import subprocess
import zipfile
from datetime import date
from pathlib import Path
from release_payloads import sha256, verify_scripts

ROOT = Path(__file__).resolve().parents[1]


def main():
    p = argparse.ArgumentParser(description=__doc__)
    p.add_argument('source', type=Path)
    p.add_argument('--revision', required=True)
    args = p.parse_args()
    source = args.source.resolve()
    if not re.fullmatch(r'ui[1-9][0-9]*', args.revision):
        p.error('revision must be ui1, ui2, ...')
    metadata = json.loads((source/'official-ssh/firmware.json').read_text(encoding='utf-8'))
    version = metadata['version']+'-'+args.revision
    dest = source.parent/('LX06Installer-'+version)
    archive = dest.parent/(dest.name+'.zip')
    if dest.exists() or archive.exists():
        raise SystemExit('Revision already exists; choose a new revision')
    original = json.loads((source/'文件校验.json').read_text(encoding='utf-8'))
    for name, identity in original['files'].items():
        if name.endswith('root.squashfs') and sha256(source/name) != identity['sha256']:
            raise SystemExit('Source firmware differs from audited package: '+name)
    verify_scripts(source/'用户脚本', metadata['companion_scripts'])
    go = Path(r'C:\Users\YUII\toolchains\go\bin\go.exe')
    exe = ROOT/'build'/('LX06Installer-'+version+'.exe')
    subprocess.run([str(go), 'vet', './...'], cwd=ROOT, check=True)
    subprocess.run([str(go), 'build', '-trimpath',
        f'-ldflags=-s -w -H=windowsgui -X main.version={version} -X main.buildDate={date.today().isoformat()}',
        '-o', str(exe), '.'], cwd=ROOT, check=True)
    # Copy only release content: exclude runtime logs, browser profiles, cookies.
    def ignore(folder, names):
        return {'data', '文件校验.json'} if Path(folder).resolve() == source else set()
    shutil.copytree(source, dest, ignore=ignore)
    shutil.copy2(exe, dest/'LX06Installer.exe')
    shutil.copy2(ROOT/'README.txt', dest/'README.txt')
    shutil.copy2(ROOT/'docs/installer-ui1.md', dest/'刷机软件更新说明.md')
    if (dest/'用户脚本/door_open.sh').exists():
        (dest/'用户脚本/玻璃门使用说明.md').write_text(
            '# 玻璃门\n\n将 door_open.sh 上传到 Web88 后，说“小爱同学”，听到提示后说“打开玻璃门”。\n\n'
            '开门结果由官方 TTS 播报：成功、登录失败和结果未知使用不同提示。脚本不需要常驻，上传和直接点运行不会开门。'
            '使用 rc10 固件的统一官方指令转发服务屏蔽原回复，主动结果播报仍可播放。官方 TTS 需要 root，脚本已声明相应运行权限。\n\n'
            '此文件含当前用户的门禁账号及密码摘要，属于私有脚本；接口返回成功代表开门指令已发送。'
            '登录 cookie 和接口响应只保留在 TMP，运行结束即清理。清空 DATA 刷机后重新上传即可。\n',encoding='utf-8')
    for name in original['files']:
        if name.endswith('root.squashfs'):
            assert sha256(dest/name) == sha256(source/name)
    files = {f.relative_to(dest).as_posix(): {'sha256':sha256(f),'bytes':f.stat().st_size}
             for f in sorted(dest.rglob('*')) if f.is_file()}
    (dest/'文件校验.json').write_text(json.dumps({'version':version,
        'firmware_version':metadata['version'], 'acceptance_complete':metadata.get('acceptance_complete',False),
        'files':files},ensure_ascii=False,indent=2)+'\n',encoding='utf-8')
    with zipfile.ZipFile(archive,'w',zipfile.ZIP_DEFLATED) as z:
        for f in sorted(dest.rglob('*')):
            if f.is_file():z.write(f,f.relative_to(dest))
    with zipfile.ZipFile(archive) as z:
        assert z.testzip() is None
        assert all(not n.startswith('data/') for n in z.namelist())
    print('RELEASE',dest)
    print('ZIP',archive)
    print('ZIP_SHA256',sha256(archive))


if __name__ == '__main__':
    main()
