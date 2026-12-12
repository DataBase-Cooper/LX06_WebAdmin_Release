"""Verify the output lane keeps one handle and rejects an outdated switch."""
import os
from pathlib import Path
import subprocess
import tempfile
import unittest


SOURCE = Path(__file__).resolve().parents[1] / 'runtime/music-provider/bili-lite/bilibili-pcm.c'
DRIVER = r'''
#define main decoder_main
#include "bilibili-pcm.c"
#undef main
#include <assert.h>

static int output_log;
struct snd_pcm { int fake; };
static struct snd_pcm handle;

static void trace(char tag)
{
    assert(write(output_log, &tag, 1) == 1);
}

int snd_pcm_open(snd_pcm_t **out, const char *device, int stream, int mode)
{
    assert((strcmp(device, "dmixer") == 0 || strcmp(device, "plug:dmixer") == 0) && stream == 0 && mode == 0);
    *out = &handle; trace('O'); return 0;
}
int snd_pcm_set_params(snd_pcm_t *pcm, int form, int access, unsigned ch,
                       unsigned rate, int resample, unsigned latency)
{
    assert(pcm == &handle && form == S16_LE && access == INTERLEAVED && ch == 2);
    assert((rate == 44100 || rate == 48000) && (resample == 0 || resample == 1) && latency > 0);
    trace('C'); return 0;
}
int snd_pcm_get_params(snd_pcm_t *pcm, unsigned long *buffer, unsigned long *period)
{ (void)pcm; (void)buffer; (void)period; return -EIO; }
int snd_pcm_sw_params_malloc(snd_pcm_sw_params_t **p) { (void)p; return -ENOMEM; }
void snd_pcm_sw_params_free(snd_pcm_sw_params_t *p) { (void)p; }
int snd_pcm_sw_params_current(snd_pcm_t *p, snd_pcm_sw_params_t *q)
{ (void)p; (void)q; return 0; }
int snd_pcm_sw_params_set_start_threshold(snd_pcm_t *p, snd_pcm_sw_params_t *q, unsigned long n)
{ (void)p; (void)q; (void)n; return 0; }
int snd_pcm_sw_params(snd_pcm_t *p, snd_pcm_sw_params_t *q) { (void)p; (void)q; return 0; }
int snd_pcm_recover(snd_pcm_t *pcm, int err, int silent)
{ (void)pcm; (void)err; (void)silent; return -EIO; }
int snd_pcm_drop(snd_pcm_t *pcm) { assert(pcm == &handle); trace('D'); return 0; }
int snd_pcm_prepare(snd_pcm_t *pcm) { assert(pcm == &handle); trace('P'); return 0; }
int snd_pcm_drain(snd_pcm_t *pcm) { assert(pcm == &handle); trace('F'); return 0; }
int snd_pcm_close(snd_pcm_t *pcm) { assert(pcm == &handle); trace('X'); return 0; }
long snd_pcm_writei(snd_pcm_t *pcm, const void *values, unsigned long count)
{
    assert(pcm == &handle && count > 0);
    trace(((const int16_t *)values)[0]);
    return (long)count;
}

static void file(const char *name, const char *content)
{
    FILE *f = fopen(name, "w");
    assert(f && fputs(content, f) >= 0 && !fclose(f));
}

static void ticket(const char *value, const char *request)
{
    char line[100];
    assert(snprintf(line, sizeof(line), "%s %s\n", value, request) > 0);
    file(LANE_TICKET, line);
}

static int block(int peer, char value, const char *generation)
{
    int16_t pcm[2] = {value, value};
    lane_client = peer;
    if (generation) memcpy(lane_token, generation, sizeof(lane_token));
    return lane_exchange(generation ? LANE_BEGIN : LANE_BLOCK, pcm, 2);
}

static void verify_digital_prefix(void)
{
    int16_t mixed[6] = {0, 0, 0, -1, 0, 0};
    int16_t silence[4] = {0, 0, 0, 0};
    channels = 2;
    sample_rate = 48000;
    assert(lane_stream == 0);
    assert(skip_digital_silence(silence, 2) == 2);
    assert(skip_digital_silence(mixed, 3) == 1);
    assert(skip_digital_silence(silence, 2) == 0 && silent_prefix_frames == 3);
    silent_prefix_frames = sample_rate * 20 - 1;
    prefix_complete = 0;
    assert(skip_digital_silence(silence, 2) == 1);
    assert(skip_digital_silence(silence, 2) == 0);
    lane_stream = prefix_complete = silent_prefix_frames = 0;
}

static void verify_audible_preflight(void)
{
    int16_t window[160];
    sample_rate = 8000;
    channels = 1;
    for (unsigned i = 0; i < 160; ++i) window[i] = 2;
    for (unsigned i = 0; i < 249; ++i)
        assert(check_audio_signal(window, 160) && !audible);
    assert(!check_audio_signal(window, 160) && !audible);
    signal_total_frames = 0;
    for (unsigned i = 0; i < 140; ++i)
        assert(check_audio_signal(window, 160) && !audible);
    for (unsigned i = 0; i < 160; ++i) window[i] = i % 2 ? 55 : -55;
    assert(check_audio_signal(window, 160) && !audible);
    assert(check_audio_signal(window, 160) && audible);
    audible = 0;
    signal_energy = signal_frames = signal_total_frames = signal_windows = 0;
}

int main(void)
{
    static const char first[] = "44e00102-1234-4032-8076-123456789001";
    static const char second[] = "44e00102-1234-4032-8076-123456789002";
    static const char third[] = "44e00102-1234-4032-8076-123456789003";
    verify_digital_prefix();
    verify_audible_preflight();
    int log = open("output", O_CREAT | O_TRUNC | O_RDWR, 0600);
    assert(log >= 0);
    output_log = log;
    file("control.lock", "");
    char line[100];
    assert(snprintf(line, sizeof(line), "newest %ld %lld\n", (long)getpid(),
                    (long long)(millis() / 1000 + 10)) > 0);
    file("play-request", line);
    pid_t broker = fork();
    assert(broker >= 0);
    if (!broker) _exit(lane_run("."));
    for (unsigned i = 0; i < 100 && !lane_ready("."); ++i) usleep(10000);
    assert(lane_ready("."));
    channels = 2;
    sample_rate = 44100;
    ticket(first, "newest");
    int old = lane_connect(".");
    assert(old >= 0 && block(old, 'a', first));
    ticket(second, "outdated");
    int stale = lane_connect(".");
    assert(stale >= 0 && !block(stale, 's', second));
    close(stale);
    assert(block(old, 'b', NULL));
    ticket(second, "newest");
    int next = lane_connect(".");
    assert(next >= 0 && block(next, 'c', second));
    assert(!block(old, 's', NULL));
    close(old);
    assert(block(next, 'd', NULL));
    ticket(third, "newest");
    sample_rate = 48000;
    int final = lane_connect(".");
    assert(final >= 0 && block(final, 'e', third));
    close(next);
    lane_client = final;
    assert(lane_exchange(LANE_END, NULL, 0));
    close(final);
    int status;
    assert(waitpid(broker, &status, 0) == broker && WIFEXITED(status) && !WEXITSTATUS(status));
    char actual[40] = {0};
    assert(pread(log, actual, sizeof(actual) - 1, 0) > 0);
    assert(strcmp(actual, "OCabDPcdDCeFX") == 0);
    assert(!lane_ready("."));
    close(log);
    return 0;
}
'''


class BilibiliOutputLane(unittest.TestCase):
    def test_keeps_handle_rejects_old_request_and_discards_old_queue(self):
        with tempfile.TemporaryDirectory(prefix='bili-lane-') as scratch:
            folder = Path(scratch)
            program = folder / 'fixture.c'
            binary = folder / 'fixture'
            program.write_text(DRIVER, encoding='ascii')
            subprocess.run([os.environ.get('CC', 'cc'), '-std=c11', '-Wall', '-Wextra', '-Werror',
                            '-pthread', '-I', str(SOURCE.parent), '-ffunction-sections',
                            '-fdata-sections', '-Wl,--gc-sections', program, '-o', binary],
                           check=True, timeout=15)
            subprocess.run([binary], cwd=folder, check=True, timeout=12)
