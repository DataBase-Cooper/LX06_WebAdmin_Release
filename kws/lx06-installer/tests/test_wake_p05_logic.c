/* Offline P0.5 checks: pinyin, cloud verdicts, forensics budget, joint gate. */
#include <assert.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/stat.h>
#include <unistd.h>
#include "../hooks/wakeword/wake_pinyin.c"
#include "../hooks/wakeword/wake_forensics.c"
#include "../hooks/wakeword/wake_cloud_verify.c"
#include "../hooks/wakeword/wake_sample.c"

static int fails;
static void set_sample(struct wake_cloud_word *word, const char *hanzi) {
    char key[WAKE_PINYIN_CAP];
    int n = wake_pinyin_normalize(hanzi, key, sizeof(key));
    if (n < 2 || word->nsamples >= WAKE_SAMPLE_MAX) {
        fprintf(stderr, "FAIL cannot store sample %s\n", hanzi);
        fails++;
        return;
    }
    snprintf(word->sample_pinyin[word->nsamples], WAKE_PINYIN_CAP, "%s", key);
    word->nsamples++;
}

static void expect(int cond, const char *msg) {
    if (!cond) { fprintf(stderr, "FAIL %s\n", msg); fails++; }
    else printf("ok %s\n", msg);
}

static int poll_then_text(void *ctx, char *text, int cap) {
    int *step = ctx;
    if ((*step)++ < 2) return 0;
    snprintf(text, (size_t)cap, "%s", "小智小智");
    return 1;
}
static int edge_after(void *ctx) {
    int *step = ctx;
    return *step >= 1;
}
static int cancelled;
static void on_cancel(void *ctx) { (void)ctx; cancelled = 1; }

static void scored_clip_edges(void) {
    enum { frame = 320, n = 40000 };
    static int16_t pcm[n];
    int offset = -1;
    expect(wake_cloud_scored_clip(pcm, 28800, &offset) == 28800 && offset == 0,
           "a 1.8s score uses its original samples");
    expect(wake_cloud_scored_clip(pcm, n, &offset) < 0 && offset == 0,
           "an entirely silent long score has no cloud payload");
    expect(wake_cloud_scored_clip(pcm, n + frame, &offset) < 0,
           "an evidence buffer cannot be cropped into a cloud payload");
    for (int i = 21 * frame; i < 72 * frame; ++i)
        pcm[i] = (i / frame >= 31 && i / frame < 37) ? 0 : (i % 2 ? -800 : 800);
    pcm[18 * frame + 177] = -201;
    int len = wake_cloud_scored_clip(pcm, n, &offset);
    expect(offset == 15 * frame && len == 60 * frame && pcm[offset + 3 * frame + 177] == -201,
           "keeps quiet consonant, internal pause, entire word and 60ms at both ends");
    pcm[n - 1] = INT16_MIN;
    len = wake_cloud_scored_clip(pcm, n, &offset);
    expect(offset == 15 * frame && offset + len == n && pcm[offset + len - 1] == INT16_MIN,
           "the final nonquiet sample is preserved");
    memset(pcm, 0, sizeof(pcm));
    for (int i = 0; i < 100 * frame; ++i) pcm[i] = i % 2 ? -1200 : 1200;
    expect(wake_cloud_scored_clip(pcm, n, &offset) == 103 * frame && offset == 0,
           "a full 2s word and trailing padding fit in the cloud payload");
    for (int i = 100 * frame; i < n; ++i) pcm[i] = i % 2 ? -1200 : 1200;
    expect(wake_cloud_scored_clip(pcm, n, &offset) == n && offset == 0,
           "a fully voiced 2.5s scoring window is kept whole");
    memset(pcm, 0, sizeof(pcm));
    for (int i = n - 37 * frame; i < n; ++i) pcm[i] = i % 2 ? -1000 : 1000;
    len = wake_cloud_scored_clip(pcm, n, &offset);
    expect(offset == n - 40 * frame && len == 40 * frame && offset + len == n,
           "speech at the end of a winning window stays sample-aligned");
}

int main(void) {
    char buf[128], dir[] = "/tmp/lx06-p05-logic-XXXXXX";
    struct wake_cloud_word words[2];
    memset(words, 0, sizeof(words));
    words[0].ratio = 0.90f;
    words[1].ratio = 1.05f;
    struct wake_cloud_request request = {0};
    struct wake_official_view official = {0};
    float held[3] = {0.18f, 0.19f, 0.20f};
    float cross_bad[1] = {0.15f};
    float cross_ok[1] = {0.30f};
    float out = 0; int near = 0;
    scored_clip_edges();
    if (!mkdtemp(dir)) return 2;
    snprintf(words[0].label, sizeof(words[0].label), "小智小智");
    snprintf(words[1].label, sizeof(words[1].label), "贾维斯");
    expect(wake_pinyin_warn_similarity("小明小明", "小智小智") >= WAKE_PINYIN_WARN, "xiaoming warns against xiaozhi");
    expect(wake_pinyin_warn_similarity("豆包豆包", "小智小智") < WAKE_PINYIN_WARN, "doubao is not a text warning");
    expect(wake_pinyin_asr_match("小吱小吱", "小智小智"), "retired fuzzy helper still records the old measurement");
    expect(wake_pinyin_asr_match("古维斯", "贾维斯"), "retired fuzzy helper still records guweisi");
    {
        char a[WAKE_PINYIN_CAP], b[WAKE_PINYIN_CAP];
        expect(wake_pinyin_normalize("小智，小智。", a, sizeof(a)) == 4, "punctuation is ignored");
        expect(wake_pinyin_normalize("小智 小智", b, sizeof(b)) == 4, "spaces are ignored");
        expect(wake_pinyin_key_equal(a, b), "punctuated and spaced forms share a key");
        expect(wake_pinyin_normalize("小智小智", b, sizeof(b)) == 4 && wake_pinyin_key_equal(a, b), "plain form matches");
        expect(wake_pinyin_normalize("小吱小吱", b, sizeof(b)) >= 2 && wake_pinyin_key_equal(a, b), "same toneless reading is one key");
        expect(wake_pinyin_normalize("古维斯", a, sizeof(a)) >= 2, "guweisi normalizes");
        expect(wake_pinyin_normalize("贾维斯", b, sizeof(b)) >= 2 && !wake_pinyin_key_equal(a, b), "two thirds is not a match");
        expect(wake_pinyin_normalize("豆包豆包", b, sizeof(b)) >= 2 && !wake_pinyin_key_equal(a, b), "doubao is not guweisi");
    }
    /* Label says 豆包, but the recording was recognized as 小智. */
    snprintf(words[0].label, sizeof(words[0].label), "豆包豆包");
    set_sample(&words[0], "小智小智");
    set_sample(&words[1], "贾维斯");
    expect(wake_cloud_classify(1, "小智小智", "豆包豆包", words, 2, buf, sizeof(buf)) == WAKE_CLOUD_DISPATCH && !strcmp(buf, "豆包豆包"), "sample pinyin passes, not the typed label");
    expect(wake_cloud_classify(1, "小智，小智", "豆包豆包", words, 2, buf, sizeof(buf)) == WAKE_CLOUD_DISPATCH, "wake punctuation still matches the sample");
    expect(wake_cloud_classify(1, "小吱小吱", "豆包豆包", words, 2, buf, sizeof(buf)) == WAKE_CLOUD_DISPATCH, "same toneless reading of a sample passes");
    expect(wake_cloud_classify(1, "古维斯", "豆包豆包", words, 2, buf, sizeof(buf)) == WAKE_CLOUD_DISCARD, "different syllables do not pass");
    words[0].nsamples = 0;
    set_sample(&words[0], "小智小智");
    set_sample(&words[0], "豆包豆包");
    expect(wake_cloud_classify(1, "豆包豆包", "豆包豆包", words, 2, buf, sizeof(buf)) == WAKE_CLOUD_DISPATCH, "any one sample matches");
    expect(wake_cloud_classify(1, "小智小智", "豆包豆包", words, 2, buf, sizeof(buf)) == WAKE_CLOUD_DISPATCH, "the other sample also matches");
    words[0].nsamples = 0;
    words[1].nsamples = 0;
    set_sample(&words[0], "豆包豆包");
    snprintf(words[1].label, sizeof(words[1].label), "小智小智");
    set_sample(&words[1], "小智小智");
    expect(wake_cloud_classify(1, "小智小智", "豆包豆包", words, 2, buf, sizeof(buf)) == WAKE_CLOUD_REASSIGN && !strcmp(buf, "小智小智"), "other word sample reassigns inside the band");
    words[1].ratio = 1.40f;
    expect(wake_cloud_classify(1, "小智小智", "豆包豆包", words, 2, buf, sizeof(buf)) == WAKE_CLOUD_DISCARD, "far word does not pass and does not steal");
    words[1].ratio = 1.05f;
    words[0].nsamples = 0;
    words[1].nsamples = 0;
    set_sample(&words[0], "小智小智");
    set_sample(&words[1], "小智小智");
    expect(wake_cloud_classify(1, "小智小智", "豆包豆包", words, 2, buf, sizeof(buf)) == WAKE_CLOUD_DISCARD, "shared pinyin does not cross-trigger");
    words[0].nsamples = 0;
    words[1].nsamples = 0;
    set_sample(&words[0], "小智小智");
    set_sample(&words[1], "贾维斯");
    expect(wake_cloud_classify(1, "今天天气", "豆包豆包", words, 2, buf, sizeof(buf)) == WAKE_CLOUD_DISCARD, "unrelated text discards");
    words[0].nsamples = 0;
    words[1].nsamples = 0;
    words[0].missing = 2;
    snprintf(words[0].label, sizeof(words[0].label), "小智小智");
    expect(wake_cloud_classify(1, "小智小智", "小智小智", words, 2, buf, sizeof(buf)) == WAKE_CLOUD_LOCAL, "missing pinyin falls back and ignores the label");
    expect(wake_cloud_classify(0, "", "小智小智", words, 2, buf, sizeof(buf)) == WAKE_CLOUD_LOCAL, "empty falls back");
    expect(wake_cloud_classify(-2, "", "小智小智", words, 2, buf, sizeof(buf)) == WAKE_CLOUD_LOCAL, "timeout falls back");
    expect(wake_cloud_classify(-1, "", "小智小智", words, 2, buf, sizeof(buf)) == WAKE_CLOUD_LOCAL, "unavailable falls back");
    {
        char json_path[512], recdir[512], listed[1024];
        struct wake_cloud_word loaded;
        snprintf(recdir, sizeof(recdir), "%s/recs", dir);
        snprintf(json_path, sizeof(json_path), "%s/1.asr.json", recdir);
        if (mkdir(recdir, 0700)) return 2;
        expect(wake_sample_write(json_path, "0", "小智小智") == 0, "enrollment stores asr");
        {
            FILE *wav = NULL;
            char wav_path[512];
            snprintf(wav_path, sizeof(wav_path), "%s/1.wav", recdir);
            wav = fopen(wav_path, "w");
            if (wav) { fputs("RIFF", wav); fclose(wav); }
            snprintf(wav_path, sizeof(wav_path), "%s/2.wav", recdir);
            wav = fopen(wav_path, "w");
            if (wav) { fputs("RIFF", wav); fclose(wav); }
        }
        memset(&loaded, 0, sizeof(loaded));
        snprintf(loaded.label, sizeof(loaded.label), "豆包豆包");
        loaded.ratio = 0.90f;
        expect(wake_samples_load(recdir, &loaded) == 0 && loaded.nsamples == 1 && loaded.missing == 1, "stored pinyin loads and a bare wav is missing");
        expect(wake_cloud_classify(1, "小智小智", "豆包豆包", &loaded, 1, buf, sizeof(buf)) == WAKE_CLOUD_DISPATCH, "loaded sample matches");
        expect(wake_samples_json(recdir, listed, sizeof(listed)) == 0, "sample list writes");
        expect(strstr(listed, "\"status\":\"needs_rerecord\"") != NULL, "wav without pinyin asks for re-record");
        expect(strstr(listed, "xiao") != NULL, "list shows the stored pinyin");
        expect(wake_sample_write(json_path, "2", "小智小智") == 0, "unavailable asr is stored");
        memset(&loaded, 0, sizeof(loaded));
        wake_samples_load(recdir, &loaded);
        expect(loaded.nsamples == 0 && loaded.missing >= 1, "failed asr is not a reference");
    }
    expect(!strcmp(wake_cloud_send_mode(), "burst"), "send mode is burst");
    expect(wake_cloud_clip_samples(16000, 64000) == 16000, "1s winner window is sent");
    expect(wake_cloud_clip_samples(32000, 64000) == 32000, "2s clip is sent whole");
    expect(wake_cloud_clip_samples(64000, 64000) < 0, "forensics buffer is not sent");
    request.enabled = 0; request.gray = 1; request.clip_samples = 16000;
    expect(!wake_cloud_should_send(&request), "switch off never sends");
    request.enabled = 1; request.gray = 0;
    expect(!wake_cloud_should_send(&request), "clear event is not gray");
    request.gray = 1; request.clip_samples = 40000;
    expect(wake_cloud_should_send(&request), "maximum scoring window can be sent");
    request.clip_samples++;
    expect(!wake_cloud_should_send(&request), "clip beyond the bounded scoring window is skipped");
    request.clip_samples = 16000;
    official.router_busy = 1;
    request.official = official;
    expect(!wake_cloud_should_send(&request), "router busy skips even if session idle");
    official.router_busy = 0; official.native_recent = 1; request.official = official;
    expect(!wake_cloud_should_send(&request), "recent native wake skips");
    official.native_recent = 0; official.session_busy = 1; request.official = official;
    expect(!wake_cloud_should_send(&request), "session-run busy is an extra skip");
    memset(&official, 0, sizeof(official)); request.official = official;
    expect(wake_cloud_should_send(&request), "gray idle clip is sent");
    {
        int step = 0; struct wake_cloud_pump pump = {poll_then_text, edge_after, on_cancel, &step, 0, 20};
        char text[32];
        expect(wake_cloud_pump(&pump, 800, text, sizeof(text)) == -3 && cancelled, "official edge cancels");
    }
    expect(wake_joint_tighten(0.22f, 0.24f, 0.15f, held, 3, cross_bad, 1, &out, &near) == 1, "cross inside the gate conflicts when it cannot tighten");
    expect(out <= 0.22f, "conflict path does not loosen");
    expect(wake_joint_tighten(0.22f, 0.24f, 0.15f, held, 3, cross_ok, 1, &out, &near) == 0 && out <= 0.22f, "safe cross keeps or tightens");
    expect(wake_joint_tighten(0.22f, 0.24f, 0.15f, held, 3, NULL, 0, &out, &near) == 0 && out == 0.22f, "no cross leaves the gate");
    {
        float zero[1] = {0};
        expect(wake_joint_tighten(.22f, .24f, .15f, zero, 1, zero, 1, &out, &near) == 1 && out == .22f,
               "identical zero-distance negative cannot publish a zero gate");
        expect(wake_joint_tighten(.1f, .24f, .15f, held, 3, NULL, 0, &out, &near) == 1 && out == .1f,
               "held-outs must all pass even without cross negatives");
    }
    {
        char id[32], path[512], body[64];
        FILE *mem;
        snprintf(path, sizeof(path), "%s/meminfo", dir);
        mem = fopen(path, "w"); fputs("MemAvailable: 8000 kB\n", mem); fclose(mem);
        expect(wake_mem_available_kib(path) == 8000, "reads MemAvailable");
        expect(wake_mem_available_kib(path) < WAKE_FORENSICS_MEM_FLOOR_KIB, "8MiB is under the audio floor");
        for (int i = 0; i < 25; i++) {
            snprintf(id, sizeof(id), "e%02d", i);
            snprintf(body, sizeof(body), "{\"id\":\"%s\",\"pinned\":false}\n", id);
            expect(wake_forensics_commit(dir, id, body, "RIFF", 4, 20, WAKE_FORENSICS_MAX_BYTES, 10) >= 0, "store event");
        }
        snprintf(path, sizeof(path), "%s/e00.json", dir);
        expect(access(path, F_OK) != 0, "oldest unpinned event was evicted");
        snprintf(path, sizeof(path), "%s/e24.json", dir);
        expect(access(path, F_OK) == 0, "newest event remains");
        snprintf(body, sizeof(body), "{\"id\":\"pin\",\"pinned\":true}\n");
        wake_forensics_commit(dir, "pin", body, "RIFF", 4, 20, WAKE_FORENSICS_MAX_BYTES, 10);
        for (int i = 0; i < 30; i++) {
            snprintf(id, sizeof(id), "n%02d", i);
            snprintf(body, sizeof(body), "{\"id\":\"%s\",\"pinned\":false}\n", id);
            wake_forensics_commit(dir, id, body, NULL, 0, 20, WAKE_FORENSICS_MAX_BYTES, 10);
        }
        snprintf(path, sizeof(path), "%s/pin.json", dir);
        expect(access(path, F_OK) == 0, "pinned event survives count eviction");
    }
    {
        char sha[65], path[512];
        FILE *file;
        snprintf(path, sizeof(path), "%s/abc", dir);
        file = fopen(path, "w"); fputs("abc", file); fclose(file);
        expect(wake_sha256_file(path, sha) == 0, "sha256 reads");
        expect(!strcmp(sha, "ba7816bf8f01cfea414140de5dae2223b00361a396177a9cb410ff61f20015ad"), "sha256 abc");
    }
    printf(fails ? "FAILED %d\n" : "ALL_OK\n", fails);
    return fails ? 1 : 0;
}
