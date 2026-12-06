"""Six full Chinese labels and malformed gates exercise the compiled detector."""
import os
from pathlib import Path
import struct
import subprocess
import tempfile
import unittest

ROOT=Path(__file__).resolve().parents[1]


class CLILimits(unittest.TestCase):
    def test_six_labels_are_bounded_and_invalid_gates_never_start(self):
        with tempfile.TemporaryDirectory() as td:
            p=Path(td);binary=p/'detector';model=p/'model.lwt'
            subprocess.run(['gcc','-O1','-ffast-math','-DWW_MFCC=3','-fsanitize=address',
                            str(ROOT/'hooks/wakeword/wakeword_template.c'),'-lm','-o',str(binary)],check=True)
            model.write_bytes(struct.pack('<IIII',0x3154574c,8,1,1)+b'x'+struct.pack('<II',51,32)+struct.pack('<f',1)*51*32)
            env={**os.environ,'ASAN_OPTIONS':'detect_leaks=0'}
            labels=['一二三四五'+str(i) for i in range(6)]
            args=[f'{name}={model}:.2' for name in labels]
            r=subprocess.run([str(binary),'detect',*args],input=b'',capture_output=True,env=env)
            self.assertEqual(r.returncode,0,r.stderr.decode())
            for name in labels:self.assertIn(name.encode(),r.stderr)
            self.assertNotIn(b'AddressSanitizer',r.stderr)
            for bad in ('nan','inf','0.2junk','','0','-1','3'):
                r=subprocess.run([str(binary),'detect',f'word={model}:{bad}'],input=b'',capture_output=True,env=env)
                self.assertEqual(r.returncode,2,(bad,r.stderr))
            r=subprocess.run([str(binary),'detect',*args,args[0]],input=b'',capture_output=True,env=env)
            self.assertEqual(r.returncode,2,r.stderr)


if __name__=='__main__':unittest.main()
