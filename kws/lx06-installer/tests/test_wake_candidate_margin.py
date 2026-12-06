"""Real C arbitration: independent gates, order invariance and safe ambiguity."""
import ctypes
import itertools
from pathlib import Path
import subprocess
import tempfile
import unittest

ROOT=Path(__file__).resolve().parents[1]

class CandidateMarginTest(unittest.TestCase):
    def test_ineligible_low_raw_score_never_masks_eligible_word(self):
        source=(ROOT/'hooks/wakeword/wakeword_template.c').read_text()
        start=source.index('static int wake_candidate_select(')
        depth=0
        end=start
        for index,ch in enumerate(source[start:],start):
            if ch=='{': depth+=1
            elif ch=='}':
                depth-=1
                if depth==0:
                    end=index+1
                    break
        function=source[start:end].replace('static int','int',1)
        with tempfile.TemporaryDirectory() as td:
            p=Path(td);(p/'test.c').write_text('#include "wake_policy.h"\n'+function)
            subprocess.run(['gcc','-shared','-fPIC','-I',str(ROOT/'hooks/wakeword'),str(p/'test.c'),'-o',str(p/'test.so')],check=True)
            fn=ctypes.CDLL(str(p/'test.so')).wake_candidate_select
            fn.argtypes=[ctypes.POINTER(ctypes.c_float),ctypes.POINTER(ctypes.c_float),ctypes.c_int]
            def select(rows):
                floats=ctypes.c_float*len(rows)
                result=fn(floats(*(r[1] for r in rows)),floats(*(r[2] for r in rows)),len(rows))
                return None if result<0 else rows[result][0]
            rows=[('reject',.18,.15),('pass',.23,.25),('other',.29,.20)]
            for order in itertools.permutations(rows):self.assertEqual(select(order),'pass')
            self.assertEqual(select([('a',.20,.25),('b',.22,.25)]),None)
            self.assertEqual(select([('a',.20,.25),('b',.24,.25)]),'a')
            self.assertEqual(select([('a',.26,.25)]),None)
            self.assertEqual(select([('a',.20,.25)]),'a')
            # One word cleared its gate; a near miss inside 1+B=1.15 is a
            # competitor. Gap 0.06 < M=0.10, so the old single-passer accept
            # is now an ambiguity.
            near=[('pass',.240,.250),('near',.255,.250)]
            for order in itertools.permutations(near):self.assertIsNone(select(order))
            # 10-30 馒头/路遥 back-substitution from the plan. 路遥 is over its
            # own gate but inside the band; normalized gap 0.177 still accepts.
            mantou=( 'mantou', 0.194001, 0.205974)
            luyao=( 'luyao', 0.248244, 0.221884)
            for order in itertools.permutations((mantou, luyao)):
                self.assertEqual(select(order),'mantou')

if __name__=='__main__':unittest.main()
