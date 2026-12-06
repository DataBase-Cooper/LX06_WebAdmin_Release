"""Official dispatch uses the verified native bridge, never a microphone switch."""
import re
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
WEBD = ROOT / 'hooks' / 'webd' / 'webd.c'

class OfficialWakeSafetyTest(unittest.TestCase):
    def test_unverified_mic_switch_is_not_used_as_a_wake(self):
        source = WEBD.read_text(encoding='utf-8')
        start = source.index('if (!ran && !word->link[0]) {', source.index('static void ww_dispatch('))
        end = source.index('/* ---- web88 端点 ---- */', start)
        fallback = re.sub(r'/\*.*?\*/', '', source[start:end], flags=re.S)
        self.assertNotIn('event_notify', fallback,
                         'src=1,event=1 is mic-switch, not a proven cloud wake')
        self.assertNotIn('ww_kws_gate(', fallback,
                         'do not mutate official wake switch without a real route')
        self.assertIn('OFFICIAL-REQUEST-FAIL', fallback,
                      'make a failed native request observable')
        self.assertIn('rename("/tmp/lx06-native-request.web", "/tmp/lx06-native-request")',fallback)
        self.assertIn('unlink(WWEVENT)', fallback,
                      'consume the event instead of retrying the unsafe action')

if __name__ == '__main__': unittest.main()
