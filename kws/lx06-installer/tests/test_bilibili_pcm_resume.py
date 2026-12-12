"""Exercise the bounded PCM transport against a failing network fixture."""

import os
from pathlib import Path
import subprocess
import tempfile
import unittest


SOURCE = Path(__file__).resolve().parents[1] / 'runtime/music-provider/bili-lite/bilibili-pcm.c'
FETCH = """#!/usr/bin/env python3
import os
import sys

assert sys.stdin.read() == 'fixture origin\\n'
size = 300000 if os.environ.get('TEST_PROGRESSIVE_RANGES') else 50000
data = bytes((index * 19 + 3) % 256 for index in range(size))
offset = int(sys.argv[sys.argv.index('--continue-at') + 1]) if '--continue-at' in sys.argv else 0
if os.environ.get('TEST_PROGRESSIVE_RANGES'):
    assert offset in range(0, size, 70000)
    end = min(size, offset + 70000)
    sys.stdout.buffer.write(data[offset:end])
    sys.exit(18 if end < size else 0)
assert offset in (0, 12537)
if offset == 0:
    sys.stdout.buffer.write(data[:12537])
    sys.exit(18)
if os.environ.get('TEST_PERSISTENT_FAILURE'):
    sys.exit(18)
sys.stdout.buffer.write(data[offset:])
"""
DRIVER = r'''
#undef main
#include <assert.h>

int main(void)
{
    static unsigned char data[300000];
    assert(!local_stock_wake_start(10500));
    FILE *wake = fopen(NATIVE_WAKE_RESULT, "w");
    assert(wake && fputs("10000 started\n", wake) >= 0 && !fclose(wake));
    assert(local_stock_wake_start(10000) && local_stock_wake_start(12999));
    assert(!local_stock_wake_start(9999) && !local_stock_wake_start(13000));
    assert(unlink(NATIVE_WAKE_RESULT) == 0);
    assert(!symlink("staged/origin", NATIVE_WAKE_RESULT));
    assert(!local_stock_wake_start(10500));
    assert(unlink(NATIVE_WAKE_RESULT) == 0);
    wake = fopen(NATIVE_WAKE_RESULT, "w");
    assert(wake && fputs("10000 session-changed\n", wake) >= 0 && !fclose(wake));
    assert(!local_stock_wake_start(10500));
    assert(unlink(NATIVE_WAKE_RESULT) == 0);
    struct dialogue_gain monitor = {.stock_seen_ms = -1};
    long levels[] = {192, 193};
    assert(!hold_dialogue_gain(&monitor, 8000, 0, 0, levels));
    assert(hold_dialogue_gain(&monitor, 8050, 1, 0, levels));
    levels[0] = 250;
    assert(hold_dialogue_gain(&monitor, 9549, 0, 0, levels) && levels[0] == 192);
    assert(hold_dialogue_gain(&monitor, 9550, 1, 0, levels));
    assert(hold_dialogue_gain(&monitor, 10000, 0, 1, levels));
    /* Both stock and script hold for 1500ms after exit before smooth fade-up */
    assert(hold_dialogue_gain(&monitor, 11499, 0, 0, levels) && levels[0] == 192);
    levels[0] = 180;
    assert(!hold_dialogue_gain(&monitor, 11500, 0, 0, levels) && levels[0] == 180);
    assert(hold_dialogue_gain(&monitor, 12000, 0, 1, levels));
    levels[0] = 250;
    assert(hold_dialogue_gain(&monitor, 14000, 0, 1, levels) && levels[0] == 180);
    assert(hold_dialogue_gain(&monitor, 15499, 0, 0, levels) && levels[0] == 180);
    levels[0] = 250;
    assert(!hold_dialogue_gain(&monitor, 15500, 0, 0, levels) && levels[0] == 250);
    /* Verify instant_wake_duck_ms handoff window (4000ms) */
    parent_state = open(".", O_RDONLY | O_DIRECTORY);
    assert(parent_state >= 0);
    assert(instant_wake_duck_ms(20000) == 0);
    wake = fopen(MUSIC_WAKE_DUCK_FILE, "w");
    assert(wake && fputs("18000\n", wake) >= 0 && !fclose(wake));
    assert(instant_wake_duck_ms(18000) == 18000 && instant_wake_duck_ms(21999) == 18000);
    assert(instant_wake_duck_ms(17999) == 0 && instant_wake_duck_ms(22000) == 0);
    assert(unlink(MUSIC_WAKE_DUCK_FILE) == 0);
    close(parent_state);
    parent_state = -1;
    /* Verify proportional fixed-point ramp math at indoor volume (notifyvol=180 -> ref=5817) */
    {
        int32_t ref_fp = (int32_t)5817 << 8;
        int32_t step_down = (ref_fp + FADE_DOWN_FRAMES - 1) / FADE_DOWN_FRAMES;
        int32_t step_up = (ref_fp + FADE_UP_FRAMES - 1) / FADE_UP_FRAMES;
        int32_t down_frames = (ref_fp + step_down - 1) / step_down;
        int32_t up_frames = (ref_fp + step_up - 1) / step_up;
        /* Expect ~220ms fade-down (10560 frames) and ~650ms fade-up (31200 frames) */
        assert(down_frames >= 10000 && down_frames <= 11000);
        assert(up_frames >= 30000 && up_frames <= 32000);
    }
    /* Verify script_session_open_at ignores 0-byte idle LOCK_EX probes and detects real LX06_SESSION_MAGIC sessions */
    {
        int sfd = open("test-session.owner", O_RDWR | O_CREAT | O_TRUNC, 0600);
        assert(sfd >= 0 && flock(sfd, LOCK_EX | LOCK_NB) == 0);
        /* 0-byte transient probe (native-wake-bridge) MUST NOT duck */
        assert(script_session_open_at("test-session.owner") == 0);
        /* Real 96-byte session-run record with LX06_SESSION_MAGIC MUST duck */
        uint32_t rec[24] = {0};
        rec[0] = LX06_SESSION_MAGIC;
        assert(pwrite(sfd, rec, sizeof(rec), 0) == (ssize_t)sizeof(rec));
        assert(script_session_open_at("test-session.owner") == 1);
        /* Truncating on exit clears duck even before close */
        assert(ftruncate(sfd, 0) == 0);
        assert(script_session_open_at("test-session.owner") == 0);
        close(sfd);
        assert(unlink("test-session.owner") == 0);
    }
    /* Verify 100% constant full-track ReplayGain & EBU-R128 gated histogram meter */
    {
        setenv("LX06_LOUDNESS_NORM", "1", 1);
        static int16_t loud_blk[PCM_BLOCK_FRAMES * PCM_OUT_CHANNELS];
        static int16_t quiet_blk[PCM_BLOCK_FRAMES * PCM_OUT_CHANNELS];
        static int16_t chorus_blk[PCM_BLOCK_FRAMES * PCM_OUT_CHANNELS];
        for (unsigned i = 0; i < PCM_BLOCK_FRAMES * PCM_OUT_CHANNELS; ++i) {
            loud_blk[i] = (i & 2) ? 12000 : -12000;
            quiet_blk[i] = (i & 2) ? 1500 : -1500;
            chorus_blk[i] = (i & 2) ? 9000 : -9000;
        }
        /* 1. First play of quiet ballad intro: ZERO blind boost (gain == 1.0x constant!) */
        struct loudness_norm nb = {0};
        norm_seed_from_queue(&nb, quiet_blk, PCM_BLOCK_FRAMES * PCM_OUT_CHANNELS, 0);
        assert(nb.track_gain_q12 == NORM_ONE);
        norm_apply_block(&nb, quiet_blk, PCM_BLOCK_FRAMES * PCM_OUT_CHANNELS);
        norm_apply_block(&nb, chorus_blk, PCM_BLOCK_FRAMES * PCM_OUT_CHANNELS);
        /* Gain MUST remain 100% constant across quiet intro AND loud chorus */
        assert(nb.track_gain_q12 == NORM_ONE);
        /* EBU -10 dB relative gate excludes the quiet 1500 intro, reports ~9000 integrated RMS */
        uint32_t integrated = norm_integrated_rms(&nb);
        assert(integrated >= 8500 && integrated <= 9500);
        /* 2. Cached full-track ReplayGain equalizes loud (12000) & quiet (3000) to ~6000 RMS */
        struct loudness_norm nl = {0}, nq = {0};
        norm_seed_from_queue(&nl, NULL, 0, 12000);
        norm_seed_from_queue(&nq, NULL, 0, 3000);
        assert(nl.track_gain_q12 == 2048); /* 0.50x (-6 dB) */
        assert(nq.track_gain_q12 == 8192); /* 2.00x (+6 dB) */
        for (unsigned i = 0; i < PCM_BLOCK_FRAMES * PCM_OUT_CHANNELS; ++i) {
            loud_blk[i] = (i & 2) ? 12000 : -12000;
            quiet_blk[i] = (i & 2) ? 3000 : -3000;
        }
        norm_apply_block(&nl, loud_blk, PCM_BLOCK_FRAMES * PCM_OUT_CHANNELS);
        norm_apply_block(&nq, quiet_blk, PCM_BLOCK_FRAMES * PCM_OUT_CHANNELS);
        assert(loud_blk[0] == -6000 && quiet_blk[0] == -6000);
        /* 3. First play of clearly loud pop track (>7500 prefill) gets constant attenuation */
        for (unsigned i = 0; i < PCM_BLOCK_FRAMES * PCM_OUT_CHANNELS; ++i)
            loud_blk[i] = (i & 2) ? 12000 : -12000;
        struct loudness_norm np = {0};
        norm_seed_from_queue(&np, loud_blk, PCM_BLOCK_FRAMES * PCM_OUT_CHANNELS, 0);
        assert(np.track_gain_q12 == 2048);
    }
    const int progressive = getenv("TEST_PROGRESSIVE_RANGES") != NULL;
    const size_t size = progressive ? sizeof(data) : 50000;
    assert(init_pcm_lock() == 0);
    FILE *file = fopen("staged/status", "w");
    assert(file && fputs("ready 0 10 42 0\n", file) >= 0 && fclose(file) == 0);
    file = fopen("play-request", "w");
    assert(file && fprintf(file, "fixture %ld %lld\n", (long)getpid(),
                           (long long)(millis() / 1000 + 10)) > 0 && fclose(file) == 0);
    assert(wait_candidate("staged", ".", "fixture") == 0);
    assert(wait_candidate("staged", ".", "stale") == 5);
    assert(wait_candidate("staged", ".", "") == 5);
    assert(unlink("play-request") == 0);
    assert(wait_candidate("staged", ".", "fixture") == 5);
    assert(wait_candidate("staged", ".", "") == 0);
    assert(unlink("staged/status") == 0);
    state = owned_dir("staged");
    assert(state >= 0);
    download_pid = start_download(0);
    assert(download_pid > 0);
    int capacity = fcntl(STDIN_FILENO, F_GETPIPE_SZ);
    assert(capacity > 0 && capacity <= CANDIDATE_PIPE_BYTES);
    probe_prefix = malloc(PROBE_PREFIX_BYTES);
    assert(probe_prefix != NULL);
    assert(stream_read(data, 12000, 1) == 12000);
    /* Replaying the quiet prefix must consume the buffered bytes exactly once
     * and continue at the same byte offset even after a CDN reconnect. */
    assert(probe_size >= 12000);
    probe_replaying = 1;
    stream_at = stream_end;
    assert(stream_read(data, 12000, 1) == 12000);
    assert(rename("staged", "active") == 0);
    (void)resize_download_pipe(STDIN_FILENO, STREAM_PIPE_BYTES);
    activated = 1;
    capacity = fcntl(STDIN_FILENO, F_GETPIPE_SZ);
    assert(capacity > 0 && capacity <= STREAM_PIPE_BYTES);
    size_t more = stream_read(data + 12000, size - 12000, 1);
    if (getenv("TEST_PERSISTENT_FAILURE")) {
        assert(more == 537 && transfer_failed && transfer_code == 18 && reconnects == 2);
    } else {
        assert(more == size - 12000);
        for (unsigned i = 0; i < size; ++i)
            assert(data[i] == (unsigned char)(i * 19 + 3));
        assert(stream_read(data, 8, 0) == 0 && !transfer_failed);
        assert(reconnects == (progressive ? 4u : 1u));
    }
    assert(probe_prefix == NULL);
    assert(download_pid == 0 && faccessat(state, "resume", F_OK, 0) == 0);
    return 0;
}
'''


class BilibiliPCMResume(unittest.TestCase):
    def run_transport(self, persistent_failure=False, progressive=False):
        with tempfile.TemporaryDirectory(prefix='bili-resume-') as scratch:
            root = Path(scratch)
            fetch = root / 'curl'
            fetch.write_text(FETCH, encoding='ascii')
            fetch.chmod(0o700)
            staged = root / 'staged'
            staged.mkdir(mode=0o700)
            (staged / 'origin').write_text('fixture origin\n', encoding='ascii')
            program = root / 'driver.c'
            source = SOURCE.read_text(encoding='utf-8')
            launch = 'execv("/usr/bin/curl", args);'
            self.assertEqual(source.count(launch), 1)
            source = source.replace(launch, f'execv("{fetch}", args);')
            program.write_text('#define main player_main\n'
                               '#define NATIVE_WAKE_RESULT "native-result"\n'
                               + source + DRIVER, encoding='utf-8')
            binary = root / 'driver'
            subprocess.run([os.environ.get('CC', 'cc'), '-std=c11', '-Wall', '-Wextra', '-Werror',
                            '-pthread', '-I', str(SOURCE.parent), '-ffunction-sections',
                            '-fdata-sections', '-Wl,--gc-sections', str(program), '-o', str(binary)],
                           check=True, timeout=15)
            fixture_env = os.environ.copy()
            fixture_env.pop('TEST_PERSISTENT_FAILURE', None)
            fixture_env.pop('TEST_PROGRESSIVE_RANGES', None)
            if progressive:
                fixture_env['TEST_PROGRESSIVE_RANGES'] = '1'
            if persistent_failure:
                fixture_env['TEST_PERSISTENT_FAILURE'] = '1'
            subprocess.run([str(binary)], cwd=root, env=fixture_env, check=True, timeout=10)

    def test_resumes_at_exact_byte_after_candidate_directory_is_renamed(self):
        self.run_transport(False)

    def test_successive_partial_ranges_resume_past_the_old_two_request_limit(self):
        self.run_transport(progressive=True)

    def test_repeated_transfer_failure_keeps_retry_limit_and_reaps_child(self):
        self.run_transport(True)


if __name__ == '__main__':
    unittest.main()
