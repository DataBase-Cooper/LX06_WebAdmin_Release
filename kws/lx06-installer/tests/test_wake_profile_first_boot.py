"""Stock startup preserves the user's post-DSP bank with a retired raw marker."""
from pathlib import Path
import subprocess
import tempfile
import unittest

ROOT = Path(__file__).resolve().parents[1]

class StockStartup(unittest.TestCase):
    def test_retired_marker_does_not_seed_or_switch_model_store(self):
        with tempfile.TemporaryDirectory() as td:
            root = Path(td)
            data = root / 'wake'
            data.mkdir()
            conf = data / 'wakeword.conf'
            conf.write_text('word=小智小智|link=xz_watch.sh|threshold=0.22|feature=stock|enabled=1\n')
            before = conf.read_bytes()
            marker = root / 'epoch-capture-v2'
            marker.touch()
            capture = root / 'command'
            source = (ROOT/'hooks/wakeword/lx06wakeword').read_text()
            source = source.replace('/data/wakeword', str(data)).replace('/usr/lib/lx06/wakeword/epoch-capture-v2', str(marker))
            script = root/'start'
            script.write_text(source + """
procd_open_instance() { :; }
procd_set_param() { [ "$1" != command ] || printf '%s' "$2" > "$CAPTURE"; }
procd_close_instance() { :; }
start_service
""")
            subprocess.run(['sh', script], env={'CAPTURE': str(capture)}, check=True)
            self.assertEqual(capture.read_text(), '/usr/lib/lx06/wakeword/watch-ww.sh')
            self.assertEqual(conf.read_bytes(), before)
            self.assertEqual(list(data.iterdir()), [conf])

if __name__ == '__main__':
    unittest.main()
