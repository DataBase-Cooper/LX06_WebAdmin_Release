from pathlib import Path
import subprocess
import tempfile
import unittest

ROOT = Path(__file__).resolve().parents[1]


def extract(path, start, end):
    text = (ROOT / path).read_text(encoding="utf8")
    left = text.index(start)
    return text[left:text.index(end, left)]


class StockMusicFocusOrder(unittest.TestCase):
    def test_ordered_focus_and_closed_dialogue_led(self):
        focus = extract("hooks/xiaoai/wakeup.sh", "music_pcm_focus()\n", "\n# Observe stock dialogue")
        focus = focus.replace("root=/tmp/lx06-online-music", "root=$state_dir")
        led = extract("runtime/model-adapter/online_music_mcp.sh",
                      "music_pcm_led_focus() {", "music_stock_light()")
        led = led.replace("/tmp/lx06-native-wake", "$state_dir/native-wake")
        harness = r'''
state_dir="$1"
event() {
    pcm_focus_event_tick="$1" pcm_focus_event="$2" pcm_focus_wake="$3" music_pcm_focus "$4" "$5"
}
event 10015 ready local-1 stop
event 10014 think local-1 start
[ ! -f "$state_dir/pcm-stock-focus" ]
event 10015 bf local-1 start
[ ! -f "$state_dir/pcm-stock-focus" ]
event 10120 think local-1 start
[ ! -f "$state_dir/pcm-stock-focus" ]
printf '%s\n' 'local 1 1' > "$state_dir/native-wake"
uptime_seconds() { echo 102; }
music_pcm_led_focus
uptime_seconds() { echo 104; }
if music_pcm_led_focus; then exit 41; fi

# An old delayed end does not own a newer wake.
event 10510 bf local-2 start
event 10502 ready_delay local-1 stop
[ "$(cat "$state_dir/pcm-stock-focus")" = 105 ]
printf '%s\n' 'local 2 1' > "$state_dir/native-wake"
music_pcm_led_focus

# An angle effect ending cannot close an active listening phase.
event 10523 noangle_end local-2 stop
[ -f "$state_dir/pcm-stock-focus" ]
event 10524 command_timeout local-2 stop
[ ! -f "$state_dir/pcm-stock-focus" ]
event 10525 think local-2 start
[ ! -f "$state_dir/pcm-stock-focus" ]

event 10710 noangle local-3 start
event 10721 noangle_end local-3 stop
[ ! -f "$state_dir/pcm-stock-focus" ]

# A missing end clears only the old focus generation observed while idle.
event 12010 bf local-4 start
event 14008 idle local-4 idle 12010
event 14010 idle local-3 idle 12010
event 14010 idle local-4 idle 12009
[ -f "$state_dir/pcm-stock-focus" ]
event 14011 idle local-4 idle 12010
[ ! -f "$state_dir/pcm-stock-focus" ]
[ "$(cat "$state_dir/pcm-stock-focus-order")" = '14011 stop idle-observed local-4' ]
event 14012 speek local-4 start
event 14015 idle local-4 idle 12010
[ ! -f "$state_dir/pcm-stock-focus" ]
printf '%s\n' 'local 4 1' >"$state_dir/native-wake"
uptime_seconds() { echo 141; }
if music_pcm_led_focus; then exit 42; fi

event 14020 multirounds local-4 start
event 14027 idle local-4 idle 12010
[ -f "$state_dir/pcm-stock-focus" ]
event 14031 ready local-4 stop
event 14390 speek local-4 start
[ ! -f "$state_dir/pcm-stock-focus" ]
'''
        with tempfile.TemporaryDirectory() as tmp:
            subprocess.run(["dash", "-ec", focus + "\n" + led + "\n" + harness, "test", tmp],
                           check=True, timeout=5)


if __name__ == "__main__":
    unittest.main()
