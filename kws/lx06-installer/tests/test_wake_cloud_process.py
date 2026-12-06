"""Real P0.5 helper process lifecycle, synthetic PCM and no cloud/device."""
import os
import json
from pathlib import Path
import socket
import subprocess
import tempfile
import threading
import time
import unittest

ROOT = Path(__file__).resolve().parents[1]
W = ROOT / 'hooks/wakeword'
SOURCE = ROOT / 'tests/wake_cloud_process_harness.c'


class CloudProcess(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.build = tempfile.TemporaryDirectory(prefix='lane-a-cloud-process-')
        cls.work = Path(cls.build.name)
        cls.binaries = []
        for name, extra in [('runner', []), ('sanitized', ['-O1', '-g', '-fsanitize=address,undefined',
                                                        '-fno-omit-frame-pointer', '-fno-pie', '-no-pie']),
                            ('helper', ['-DCLOUD_PROCESS_HELPER'])]:
            # Existing full detector warnings also occur in the exact HEAD;
            # retain -Werror for this fixture and every other warning.
            args = ['gcc', '-std=c11', '-O2', '-Wall', '-Wextra', '-Werror', '-Wno-unused-function',
                    '-Wno-missing-braces', '-Wno-misleading-indentation', '-Wno-format-truncation',
                    '-DWW_MFCC=3', '-I', str(W), str(SOURCE), *extra, '-o', str(cls.work/name), '-lm']
            result = subprocess.run(args, capture_output=True, timeout=60)
            if result.returncode:
                raise AssertionError(result.stderr.decode())
            if name != 'helper':
                cls.binaries.append(cls.work/name)
        cls.codec_cancel = cls.work/'codec-cancel'
        result = subprocess.run(['gcc', '-std=c11', '-O2', '-Wall', '-Wextra', '-Werror', '-Wno-unused-function',
                                 '-DCLOUD_PROCESS_CODEC_CANCEL', '-I', str(W), str(SOURCE),
                                 str(ROOT/'runtime/doubao/src/json.c'), '-lopus', '-o', str(cls.codec_cancel)],
                                capture_output=True, timeout=60)
        if result.returncode:
            raise AssertionError(result.stderr.decode())
        cls.codec = cls.work/'codec'
        subprocess.run(['gcc', '-std=c11', '-O2', '-Wall', '-Wextra', '-Werror', '-Wno-unused-function',
                        str(W/'wake_cloud_asr.c'), str(ROOT/'runtime/doubao/src/json.c'),
                        '-lopus', '-o', str(cls.codec)], check=True, capture_output=True, timeout=60)
        cls.codec_odd = cls.work/'codec-odd'
        subprocess.run(['gcc', '-std=c11', '-O2', '-Wall', '-Wextra', '-Werror', '-Wno-unused-function',
                        '-DCLOUD_PROCESS_CODEC_ODD', '-I', str(W), str(SOURCE),
                        str(ROOT/'runtime/doubao/src/json.c'), '-lopus', '-o', str(cls.codec_odd)],
                       check=True, capture_output=True, timeout=60)

    @classmethod
    def tearDownClass(cls):
        cls.build.cleanup()

    def run_mode(self, mode, expected, *, cap=160, rounds=1, fault=None, closed=False, helper=None, probe=None, route=None, tie=None, refs=(), long_clip=False):
        rows = []
        for binary in self.binaries:
            with self.subTest(binary=binary.name), tempfile.TemporaryDirectory(dir=self.work) as td:
                path = Path(td)
                env = {**os.environ, 'CLOUD_PROCESS_MODE': mode,
                       'CLOUD_PROCESS_CANCEL': str(path/'cancel'),
                       'LX06_WAKE_CLOUD_HELPER': str(helper or self.work/'helper'),
                       'LX06_WAKE_CLOUD_SOCKET': str(path/'unused.sock'),
                       'LX06_WAKE_NATIVE': str(path/'native'),
                       'LX06_WAKE_INSTR_LOG': str(path/'instruction'),
                       'LX06_WAKE_ROUTER_STATE': str(path/'router'),
                       'LX06_WAKE_SESSION': str(path/'session'),
                       'LX06_WAKE_DATA': str(path/'data'), 'LX06_WAKE_FORENSICS': '0',
                       'ASAN_OPTIONS': 'detect_leaks=1:abort_on_error=1',
                       'UBSAN_OPTIONS': 'halt_on_error=1:print_stacktrace=1'}
                if long_clip:
                    env['CLOUD_PROCESS_LONG_CLIP'] = '1'
                if route:
                    env['CLOUD_PROCESS_DECISION_VERDICT'] = route
                    if tie:
                        env['CLOUD_PROCESS_TIE'] = tie
                        for name in refs:
                            rec = path/'data'/'recs'/name
                            rec.mkdir(parents=True)
                            (rec/'1.wav').touch()
                            (rec/'1.asr.json').write_text('{"status":"ok","pinyin":"xiao zhi xiao zhi"}')
                    env['LX06_WAKE_CLOUD_VERIFY'] = 'off' if route == 'off' else 'on'
                    env['LX06_WAKE_FORENSICS'] = '1'
                    env['LX06_WAKE_FORENSICS_DIR'] = str(path/'events')
                else:
                    env.pop('CLOUD_PROCESS_DECISION_VERDICT', None)
                if fault:
                    env['CLOUD_PROCESS_FAULT'] = fault
                else:
                    env.pop('CLOUD_PROCESS_FAULT', None)
                if mode == 'initial-official':
                    (path/'native').write_text('official 1 1\n')
                elif mode == 'initial-router':
                    (path/'router').write_text('session\n')
                elif mode.startswith('initial-log-'):
                    instruction = path/'instruction'
                    def event(dialog_id, ns, name):
                        return json.dumps({'header': {'dialog_id': dialog_id, 'namespace': ns, 'name': name}})+'\n'
                    auxiliary = event('lx06-ctrl-test-7', 'SpeechRecognizer', 'RecognizeResult')
                    if mode == 'initial-log-finished':
                        contents = event('native', 'Dialog', 'Finish') + auxiliary
                    elif mode == 'initial-log-active':
                        contents = event('native', 'SpeechRecognizer', 'RecognizeResult') + auxiliary
                    elif mode == 'initial-log-aux':
                        contents = auxiliary
                    else:
                        contents = auxiliary.rstrip('\n')
                    instruction.write_text(contents)
                    stamp = time.time() - 3
                    os.utime(instruction, (stamp, stamp))
                seen, errors = [], []
                def serve(server):
                    try:
                        conn, _ = server.accept()
                        with conn:
                            conn.settimeout(2)
                            conn.send(b'{"type":"hello","asr_only":true}')
                            while True:
                                packet = conn.recv(8192)
                                if not packet:
                                    break
                                seen.append(packet[:1])
                                if packet[:1] == b'S':
                                    conn.send(b'{"type":"ready","dialog":"lx06-ctrl-test-1","epoch":0}')
                                if packet[:1] == b'E':
                                    if probe in ('auxiliary','other-dialog','mixed','payload-decoy'):
                                        def entry(dialog):
                                            return json.dumps({'header':{'dialog_id':dialog},'payload':{'text':'lx06-ctrl-test-1'}})+'\n'
                                        records=entry('lx06-ctrl-test-1')
                                        if probe=='other-dialog': records=entry('lx06-ctrl-test-2')
                                        if probe=='mixed': records=entry('official-123')+records
                                        if probe=='payload-decoy': records=entry('official-123')
                                        (path/'instruction').write_text(records)
                                    if probe in ('final','auxiliary'):
                                        conn.send(('{"header":{"dialog_id":"lx06-ctrl-test-1","namespace":"SpeechRecognizer",'
                                                   '"name":"RecognizeResult"},"payload":{"is_final":true,'
                                                   '"results":[{"text":"小智小智"}]}}').encode())
                                        break
                                    if probe == 'cancel':
                                        (path/'native').write_text('official 1 1\n')
                                if packet[:1] == b'C':
                                    break
                    except Exception as exc:
                        errors.append(repr(exc))
                if probe:
                    server = socket.socket(socket.AF_UNIX, socket.SOCK_SEQPACKET)
                    server.settimeout(2)
                    server.bind(env['LX06_WAKE_CLOUD_SOCKET'])
                    server.listen(1)
                    thread = threading.Thread(target=serve, args=(server,))
                    thread.start()
                result = subprocess.run([str(binary), str(expected), str(cap), str(rounds), str(int(closed))],
                                        env=env, capture_output=True, timeout=rounds*2+3)
                if probe:
                    thread.join(timeout=3)
                    server.close()
                    self.assertFalse(thread.is_alive())
                    self.assertEqual(errors, [])
                    self.assertIn(b'S', seen)
                    self.assertEqual(seen.count(b'A'), 125 if long_clip else 90)
                    self.assertIn(b'E', seen)
                    if probe not in ('final','auxiliary'):
                        self.assertEqual(seen[-1], b'C')
                self.assertEqual(result.returncode, 0, result.stderr.decode())
                if tie:
                    decisions = [line for line in result.stdout.decode().splitlines() if line.startswith('DECISION ')]
                    if tie == 'reject':
                        self.assertEqual(decisions, ['DECISION ambiguous -' if route == 'off' else 'DECISION discard -'])
                        self.assertNotIn(b'WAKE ', result.stdout)
                    else:
                        action = 'dispatch' if route in ('match', 'off') else 'reassign'
                        self.assertEqual(decisions, [f'DECISION {action} {tie}'])
                        self.assertIn(f'WAKE {tie} '.encode(), result.stdout)
                elif route in ('timeout', 'cancelled', 'unconfirmed'):
                    self.assertEqual(result.stdout.splitlines()[:-1], [b'DECISION discard -'])
                    self.assertNotIn(b'HIT ', result.stderr)
                elif route:
                    self.assertEqual(result.stderr, b'HIT alpha score=0.180000 end_ms=6880\n')
                    self.assertEqual(result.stdout.splitlines()[:-1],
                                     [b'WAKE alpha 0.180000', b'DECISION dispatch alpha'])
                else:
                    self.assertEqual(result.stderr, b'')
                if route == 'off':
                    self.assertFalse((path/'cancel').exists(), 'off path launched helper')
                if not closed:
                    row = [int(value) for value in result.stdout.splitlines()[-1].split()]
                    self.assertEqual(len(row), 5)
                    rows.append(row)
                if mode in ('cooperative', 'cancel-input', 'cancel-output'):
                    self.assertEqual((path/'cancel').read_bytes(), b'C')
        return rows

    def test_exact_pcm_burst_roundtrip_and_repeated_fd_balance(self):
        for row in self.run_mode('normal', 1, rounds=30):
            self.assertGreater(row[1], 0, 'fixture did not force partial sends')
            self.assertEqual(row[-1], 30)

    def test_maximum_scoring_clip_reaches_the_real_opus_helper_in_full(self):
        self.run_mode('normal', 1, helper=self.codec, probe='final', long_clip=True)

    def test_fragmented_utf8_output_accumulates_before_publish(self):
        self.run_mode('fragment', 1)

    def test_slow_reader_does_not_lose_pcm_on_backpressure(self):
        for row in self.run_mode('slow-input', 1):
            self.assertGreater(row[1], 0, 'fixture did not force partial sends')

    def test_never_reading_and_sigterm_ignoring_helper_is_bounded(self):
        for row in self.run_mode('blocked-input', -2):
            self.assertGreaterEqual(row[0], 700)
            self.assertGreater(row[2], 0)

    def test_closed_stdout_and_sigterm_ignoring_helper_is_bounded(self):
        self.run_mode('blocked-output', -2)

    def test_final_text_without_exit_cannot_bypass_budget(self):
        self.run_mode('nonexit', -2)

    def test_late_final_text_is_not_published(self):
        self.run_mode('late', -2)

    def test_final_after_old_deadline_is_accepted_within_new_budget(self):
        for row in self.run_mode('slow-final', 1):
            self.assertGreaterEqual(row[0], 1000)

    def test_completed_native_turn_and_auxiliary_tail_do_not_hold_preflight(self):
        self.run_mode('initial-log-finished', 1)
        self.run_mode('initial-log-aux', 1)
        self.run_mode('initial-log-active', -3)
        self.run_mode('initial-log-incomplete', -3)

    def test_timeout_gives_existing_helper_cancel_inside_budget(self):
        self.run_mode('cooperative', -2)

    def test_official_wake_during_backpressure_cancels(self):
        for row in self.run_mode('cancel-input', -3):
            self.assertLess(row[0], 250)

    def test_official_wake_while_waiting_for_final_cancels(self):
        for row in self.run_mode('cancel-output', -3):
            self.assertLess(row[0], 250)

    def test_official_wake_and_final_together_do_not_publish_stale_text(self):
        self.run_mode('cancel-final', -3)

    def test_router_becoming_busy_and_initial_official_busy_cancel(self):
        for mode in ('router-final', 'initial-official', 'initial-router'):
            self.run_mode(mode, -3)

    def test_early_closed_input_does_not_kill_detector_with_sigpipe(self):
        self.run_mode('closed-input', -1)

    def test_full_line_at_exact_capacity_and_eof_without_lf(self):
        self.run_mode('normal', 1, cap=13)
        self.run_mode('eof', 1)

    def test_no_truncated_success_for_small_destination(self):
        self.run_mode('normal', -1, cap=12)

    def test_oversized_nul_and_multiline_outputs_fail_closed(self):
        for mode in ('oversized', 'nul', 'multiline'):
            self.run_mode(mode, -1)

    def test_empty_final_and_helper_exit_status_are_distinct(self):
        for mode, rc in [('empty', 0), ('bad-exit', -1), ('cancel-exit', -3), ('budget-exit', -2), ('crash', -1)]:
            self.run_mode(mode, rc)

    def test_setup_failures_close_all_fds_without_child(self):
        for fault in ('socket', 'getfl', 'setfl', 'buffer', 'fork'):
            self.run_mode('normal', -1, fault=fault, rounds=10)

    def test_interrupted_io_retries_and_io_errors_fail_without_leaks(self):
        for fault in ('send-eintr', 'recv-eintr', 'poll-eintr'):
            self.run_mode('normal', 1, fault=fault)
        for fault in ('send-error', 'recv-error', 'poll-error'):
            self.run_mode('normal', -1, fault=fault)

    def test_real_codec_helper_cancel_cannot_block_on_full_probe_queue(self):
        result = subprocess.run([str(self.codec_cancel)], capture_output=True, timeout=1)
        self.assertEqual(result.returncode, 3, result.stderr)
        self.assertEqual(result.stderr, b'')

    def test_real_codec_and_parent_use_existing_probe_burst(self):
        self.run_mode('normal', 1, helper=self.codec, probe='final')

    def test_real_codec_handles_odd_byte_reads_without_dropping_pcm(self):
        self.run_mode('normal', 1, helper=self.codec_odd, probe='final')

    def test_actual_decision_off_path_does_not_launch_helper(self):
        for row in self.run_mode('blocked-input', 0, route='off'):
            self.assertEqual(row[0], 0)

    def test_ambiguous_acoustics_require_unique_recorded_pronunciation(self):
        self.run_mode('normal', 0, route='match', tie='alpha', refs=('alpha',))
        self.run_mode('normal', 0, route='reassign', tie='beta', refs=('beta',))
        self.run_mode('normal', 0, route='discard', tie='reject', refs=('alpha','beta'))
        self.run_mode('normal', 0, route='unconfirmed', tie='reject')
        self.run_mode('blocked-input', 0, route='timeout', tie='reject')
        self.run_mode('blocked-input', 0, route='off', tie='reject')

    def test_required_verification_rejects_timeout_cancel_and_missing_references(self):
        self.run_mode('blocked-input', 0, route='timeout')
        self.run_mode('cancel-output', 0, route='cancelled')
        self.run_mode('normal', 0, route='unconfirmed')

    def test_real_codec_sends_cancel_on_parent_timeout_and_official_wake(self):
        self.run_mode('normal', -3, helper=self.codec, probe='cancel')
        self.run_mode('normal', -2, helper=self.codec, probe='timeout')

    def test_actual_probe_dialog_does_not_cancel_itself(self):
        self.run_mode('normal', 1, helper=self.codec, probe='auxiliary')
        for mode in ('other-dialog','mixed','payload-decoy'):
            self.run_mode('normal', -3, helper=self.codec, probe=mode)

    def test_missing_helper_and_failed_exec_fall_back(self):
        self.run_mode('normal', -1, helper=self.work/'missing')
        malformed = self.work/'malformed'
        malformed.write_text('not an executable format\n')
        malformed.chmod(0o700)
        self.run_mode('normal', -1, helper=malformed)

    def test_closed_standard_descriptors_do_not_break_child_dup_or_leak(self):
        self.run_mode('normal', 1, closed=True)


if __name__ == '__main__':
    unittest.main()
