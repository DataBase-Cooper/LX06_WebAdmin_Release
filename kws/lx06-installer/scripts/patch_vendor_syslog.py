"""Redirect the enhanced image's LX06 system logs to the bounded TMP writer."""
import argparse
import hashlib
from pathlib import Path


def patch_stage(root):
    root = root.resolve(strict=True)
    if root == Path('/'):
        raise ValueError('an extracted image directory is required')
    noop = '#!/bin/sh\n# The syslog-ng destination rotates each write in tmpfs.\nexit 0\n'
    jobs = {
        'etc/syslog-ng.conf': ('b3198a5d1d112710c74d739b92cef97209081fa6bc11e0869902e06b07707731', [
            ('file("/var/log/messages");', 'program("/usr/bin/lx06-keeper log syslog");'),
            ('file("/tmp/stat_points_rom.log" template(t_stat));',
             'program("/usr/bin/lx06-keeper log stat-points" template(t_stat));')]),
        'etc/crontabs/root': ('67cee60150ff03daefa15ab5f5aacd08abdb82351cf9757a7a698120993e1001', [
            ('*/5 * * * * /usr/sbin/easy_logcut size\n', '')]),
        'usr/sbin/easy_logcut': ('59091c6559364d1e392ec640ccd5882b6517f5992acacec9e356feebaf342d9c', noop),
        'usr/sbin/rotate_stat_points': ('0b61d45e079c9d4a0b55af80bddf6c832d6c9c0ca22a815e4fd5e5e07f5a8b3d', noop),
        'etc/init.d/statpoints_daemon': ('8eb3db2686790e40116f47503aa1150c18da661458a80bce7ca77669f49d9db0', [
            ('TMP_POINTS="/var/stat_points_rom.log"\nPOINTS="/data/log/stat_points_rom.log"\n', ''),
            ('  [ ! -f $TMP_POINTS ] && return 0\n  cat $TMP_POINTS >> $POINTS\n  echo "" > $TMP_POINTS', '  return 0'),
            ('  [ -f $POINTS ] && {\n    cat $POINTS >> $TMP_POINTS\n    rm -f $POINTS\n  }\n', '')]),
        'usr/sbin/upload_stat_points': ('8040174c5bb1b3c9d1baa543796c6a468f850de11956c4093fa2d18a2108741b', [
            ('[ -f /data/log/stat_points_rom.log ] && {\n  cat /data/log/stat_points_rom.log >> /var/stat_points_rom.log\n  rm -f /data/log/stat_points_rom.log\n}\n', '')]),
    }
    pending = {}
    for relative, (expected, replacements) in jobs.items():
        path = root / relative
        if path.resolve(strict=True) != path:
            raise ValueError(f'unexpected symlink in {relative}')
        original = path.read_bytes()
        if hashlib.sha256(original).hexdigest() != expected:
            raise ValueError(f'unexpected stock bytes in {relative}')
        if isinstance(replacements, str):
            updated = replacements
        else:
            updated = original.decode()
            for old, new in replacements:
                if updated.count(old) != 1:
                    raise ValueError(f'unexpected line in {relative}')
                updated = updated.replace(old, new)
        pending[path] = updated.encode()
    for path, content in pending.items():
        path.write_bytes(content)


if __name__ == '__main__':
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('stage', type=Path)
    patch_stage(parser.parse_args().stage)
