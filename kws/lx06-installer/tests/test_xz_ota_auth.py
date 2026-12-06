from pathlib import Path
import os
import subprocess
import tempfile
import unittest


AUTH = Path(__file__).resolve().parents[1] / "runtime/model-adapter/xiaozhi-ota-auth.sh"


class OTAAuthTest(unittest.TestCase):
    def test_automatic_launch_fetches_each_time_and_never_starts_without_a_token(self):
        source = AUTH.read_text(encoding="utf-8")
        marker = '\nif [ "${1:-}" = --launch-client ]; then'
        self.assertEqual(source.count(marker), 1)
        source = source.replace(marker, r'''
xz_ota_token() {
    printf 'fetch\n' >> "$FIXTURE/events"
    [ -n "$ISSUED" ] || return 1
    printf %s "$ISSUED"
}
log() { :; }
''' + marker, 1)
        with tempfile.TemporaryDirectory() as tmp:
            root = Path(tmp)
            binary = root / "client.sh"
            binary.write_text('#!/bin/sh\nprintf "client:%s\\n" "$XZ_ACCESS_TOKEN" >> "$FIXTURE/events"\n',
                              encoding="utf-8")
            binary.chmod(0o700)
            for configured, issued, status in (("", "first", 0), ("", "second", 0),
                                                ("REPLACE_WITH_TOKEN", "", 5), ("manual", "", 0)):
                with self.subTest(configured=configured, issued=issued):
                    run = subprocess.run(
                        ["sh", "-c", source, "test", "--launch-client"],
                        env={
                            **os.environ, "FIXTURE": str(root), "BIN": str(binary),
                            "XZ_CLIENT_ID_FILE": "client_id", "XZ_MIC_FIFO": "mic_fifo",
                            "XZ_ACCESS_TOKEN": configured, "ISSUED": issued,
                        },
                        capture_output=True, text=True, timeout=5,
                    )
                    self.assertEqual(run.returncode, status, run.stderr)
            self.assertEqual((root / "events").read_text(encoding="utf-8").splitlines(),
                             ["fetch", "client:first", "fetch", "client:second", "fetch", "client:manual"])
