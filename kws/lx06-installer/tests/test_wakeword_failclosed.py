"""Offline wakeword fail-closed regression. Run under WSL with LX06_TEST_SCRATCH."""
import os
from pathlib import Path
import re
import subprocess
import tempfile
import unittest

ROOT = Path(__file__).resolve().parents[1]

class FailClosedTest(unittest.TestCase):
    def test_route_map_and_real_handlers(self):
        source = (ROOT / 'hooks/webd/webd.c').read_text(encoding='utf-8')
        routes = dict(re.findall(r'strcmp\(path, "(/api/wakeword/[^"?]+)"\) == 0\) \{\s*([^;]+);', source))
        for name, handler in {'add':'add', 'rename':'rename', 'del':'del', 'update':'update', 'record':'record', 'rec-del':'rec_del'}.items():
            self.assertIn('ww_modify(h_ww_'+handler+',', routes['/api/wakeword/'+name])
        self.assertIn('ww_modify(h_ww_rec_play,', routes['/api/wakeword/play'])
        self.assertIn('h_ww_official(', routes['/api/wakeword/official'])
        self.assertIn('h_ww_service(', routes['/api/wakeword/service'])
        root = os.environ.get('LX06_TEST_SCRATCH', '')
        if 'hermes' not in root.lower() or 'scratch' not in root.lower():
            raise RuntimeError('explicit Hermes LX06_TEST_SCRATCH required')
        with tempfile.TemporaryDirectory(prefix='ww-guard-', dir=root) as tmp:
            exe = Path(tmp)/'harness'
            flags = ['-Wl,--wrap='+x for x in ('open','fopen','flock','fork','system','unlink','rename','mkdir','rmdir')]
            cmd = ['gcc','-O0','-ffunction-sections','-fdata-sections','-Wl,--gc-sections',*flags,'-DARGTYPE=4',
                   '-I'+str(ROOT/'hooks/unified/dropbear-2017.75'),'-I'+str(ROOT/'hooks/robust'),
                   '-I'+str(ROOT/'hooks/unified/dropbear-2017.75/libtomcrypt/src/headers'),
                   str(ROOT/'tests/wakeword_failclosed_harness.c'),'-o',str(exe)]
            subprocess.run(cmd, check=True, env=dict(os.environ,TMPDIR=tmp), timeout=60)
            subprocess.run([str(exe)], check=True, timeout=10)

if __name__ == '__main__':
    unittest.main()
