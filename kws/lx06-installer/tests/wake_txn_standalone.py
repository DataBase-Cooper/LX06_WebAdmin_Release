#!/usr/bin/env python3
"""Synthetic, isolated transaction experiment. NOT suitable for user data.

Caller must independently enforce exclusive namespace access throughout, including
recovery. Fixed synthetic names and bytes deliberately prevent production use.
"""
import hashlib, json, os, stat, sys

ROOT = sys.argv[2]
CRASH = sys.argv[3] if len(sys.argv) > 3 else ''
D = os.open(ROOT, os.O_RDONLY | os.O_DIRECTORY | os.O_NOFOLLOW)

def point(label):
    print(label, flush=True)
    if CRASH == label:
        os._exit(77)

def digest(data): return hashlib.sha256(data).hexdigest()

def read(name):
    fd = os.open(name, os.O_RDONLY | os.O_NOFOLLOW, dir_fd=D)
    try:
        s = os.fstat(fd)
        if not stat.S_ISREG(s.st_mode) or s.st_size > 65536: raise ValueError('type/size')
        data = b''
        while len(data) < s.st_size:
            b = os.read(fd, s.st_size-len(data))
            if not b: raise ValueError('short read')
            data += b
        if os.read(fd, 1): raise ValueError('changed size')
        return data, s.st_dev, s.st_ino
    finally: os.close(fd)

def exists(name):
    try: os.stat(name, dir_fd=D, follow_symlinks=False); return True
    except FileNotFoundError: return False

def syncdir(label):
    os.fsync(D); point(label)

def create(name, data, label):
    fd = os.open(name, os.O_WRONLY | os.O_CREAT | os.O_EXCL | os.O_NOFOLLOW, 0o600, dir_fd=D)
    point(label + ':create')
    try:
        off = 0
        while off < len(data):
            n = os.write(fd, data[off:])
            if n <= 0: raise OSError('short write')
            off += n
            point(label + ':write')
        os.fsync(fd); point(label + ':fsync')
    finally: os.close(fd)
    syncdir(label + ':dirsync')

def canonical(obj): return json.dumps(obj, sort_keys=True, separators=(',', ':')).encode() + b'\n'

def journal(phase, manifest):
    name = '.journal-' + phase
    if exists(name):
        if read(name) != read('.manifest'): raise ValueError('journal mismatch')
    else:
        os.link('.manifest', name, src_dir_fd=D, dst_dir_fd=D, follow_symlinks=False)
        point(phase + ':create')
    # A link observed after an interruption may not have been synced.
    fd = os.open(name, os.O_RDONLY | os.O_NOFOLLOW, dir_fd=D)
    try: os.fsync(fd); point(phase + ':resync')
    finally: os.close(fd)
    syncdir(phase + ':redirsync')

def begin():
    reserved = ['new-model', '.backup-config', '.stage-config', '.stage-manifest', '.manifest',
                '.journal-move', '.journal-config', '.journal-commit']
    if any(exists(n) for n in reserved): raise ValueError('collision')
    model, dev, ino = read('old-model')
    old, cdev, cino = read('config')
    if old != b'old config\nunknown=keep\n' or model != b'model\x00original': raise ValueError('synthetic fixture only')
    for n in ('old-model', 'config'):
        st = os.stat(n, dir_fd=D, follow_symlinks=False)
        if st.st_nlink != 1: raise ValueError('hardlink')
    new = b'new config\nunknown=keep\n'
    create('.backup-config', old, 'backup')
    create('.stage-config', new, 'stage')
    staged = read('.stage-config')
    m = canonical({'version':1, 'model':[dev,ino,digest(model)],
                   'config':[cdev,cino,digest(old)], 'staged':[staged[1],staged[2],digest(new)],
                   'backup_sha256':digest(old)})
    create('.stage-manifest', m, 'manifest')
    os.link('.stage-manifest', '.manifest', src_dir_fd=D, dst_dir_fd=D, follow_symlinks=False)
    point('manifest:publish')
    syncdir('manifest:publish-dirsync')
    recover()

def recover():
    m, md, mi = read('.manifest')
    if read('.stage-manifest') != (m, md, mi): raise ValueError('manifest identity')
    obj = json.loads(m)
    if canonical(obj) != m or set(obj) != {'version','model','config','staged','backup_sha256'} or obj['version'] != 1: raise ValueError('manifest schema')
    # Validate all existing records before changing any namespace entry.
    for phase in ('move', 'config', 'commit'):
        n = '.journal-' + phase
        if exists(n) and read(n) != (m, md, mi):
            raise ValueError('journal mismatch')
    if exists('.journal-config') and not exists('.journal-move'): raise ValueError('missing journal')
    if exists('.journal-commit'):
        if not all(exists('.journal-' + n) for n in ('move', 'config')): raise ValueError('missing journal')
        if exists('old-model') or not exists('new-model') or exists('.stage-config'): raise ValueError('committed state mismatch')
        model = read('new-model')
        config = read('config')
        if [model[1], model[2], digest(model[0])] != obj['model'] or [config[1], config[2], digest(config[0])] != obj['staged']:
            raise ValueError('committed identity mismatch')
    # A published but previously unsynced manifest must be made durable first.
    fd = os.open('.manifest', os.O_RDONLY | os.O_NOFOLLOW, dir_fd=D)
    try: os.fsync(fd); point('manifest:resync')
    finally: os.close(fd)
    syncdir('manifest:redirsync')
    if digest(read('.backup-config')[0]) != obj['backup_sha256'] or obj['backup_sha256'] != obj['config'][2]: raise ValueError('backup mismatch')
    journal('move', m)
    old, new = exists('old-model'), exists('new-model')
    expected = obj['model']
    if old and list(read('old-model')[1:]) != expected[:2]: raise ValueError('source identity')
    if new and list(read('new-model')[1:]) != expected[:2]: raise ValueError('destination identity')
    if not (old or new): raise ValueError('missing model')
    if digest(read('old-model' if old else 'new-model')[0]) != expected[2]: raise ValueError('model content')
    if not new:
        os.link('old-model','new-model',src_dir_fd=D,dst_dir_fd=D,follow_symlinks=False); point('model:link')
    syncdir('model:link-dirsync')
    if old:
        os.unlink('old-model',dir_fd=D); point('model:unlink-old')
    syncdir('model:unlink-dirsync')
    journal('config', m)
    config = read('config')
    st = obj['staged']
    if exists('.stage-config'):
        stage = read('.stage-config')
        if [stage[1],stage[2],digest(stage[0])] != st: raise ValueError('stage mismatch')
        if [config[1],config[2],digest(config[0])] != obj['config']: raise ValueError('config before mismatch')
        os.replace('.stage-config','config',src_dir_fd=D,dst_dir_fd=D); point('config:replace')
    elif [config[1],config[2],digest(config[0])] != st:
        raise ValueError('config after mismatch')
    syncdir('config:dirsync')
    journal('commit', m)

try:
    if sys.argv[1] == 'begin': begin()
    elif sys.argv[1] == 'recover': recover()
    else: raise ValueError('bad command')
except (OSError, ValueError, KeyError, TypeError, IndexError, json.JSONDecodeError) as e:
    print('BLOCKED: ' + str(e), file=sys.stderr)
    sys.exit(2)
finally:
    os.close(D)
