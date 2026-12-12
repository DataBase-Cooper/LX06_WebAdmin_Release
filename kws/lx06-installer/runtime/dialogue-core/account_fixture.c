/* Offline parser/serialization/segmentation boundary fixture. Including the
 * module exposes pure internal functions only to this test translation unit.
 * No script, cloud, ASR, microphone, SDK, playback or device is used. */
#include "account.c"
#include <assert.h>

/* Exercise every byte boundary that can occur between UTF-8 stream deltas. */
static void check_spoken(dc_account *a, const char *raw, const char *expected) {
    dc_account_event event;
    char result[4096];
    for (size_t split = 0; split <= strlen(raw); ++split) {
        if (((unsigned char)raw[split] & 0xc0) == 0x80) continue;
        a->phrase_at = a->pending_since = 0;
        a->successful = a->protocol_done = 0;
        result[0] = 0;
        for (int pass = 0; pass < 2; ++pass) {
            a->protocol_done = pass;
            a->answer_len = pass ? strlen(raw) : split;
            memcpy(a->answer, raw, a->answer_len); a->answer[a->answer_len] = 0;
            while (dc_account_phrase(a, 500, &event) == 1) {
                assert(event.length && event.length <= 240 && strlen(event.text) == event.length);
                assert(valid_utf8((unsigned char *)event.text, event.length));
                assert(strlen(result) + event.length < sizeof result);
                strcat(result, event.text);
            }
        }
        assert(!strcmp(a->answer, raw) && !strcmp(result, expected));
    }
    a->phrase_at = 0;
}

int main(void) {
    unsigned checks = 0;
    dc_account *a = dc_account_create(); assert(a); ++checks;
    dc_account_event event;
    const char *good[] = {"{\"delta\":\"北京故宫。\"}",
        "{\"delta\":\"\\u4e2d\\u6587\\ud83d\\ude42\"}",
        "{\"done\":true}", "{\"done\":1}", "{\"error\":true}",
        "{\"error\":\"平台限制\"}", "{\"message\":\"请先登录账户。\"}"};
    for (unsigned i = 0; i < sizeof good / sizeof good[0]; ++i) {
        memset(&event, 0, sizeof event);
        assert(!parse_line(good[i], strlen(good[i]), &event)); ++checks;
    }
    const char *bad[] = {"{\"delta\":\"x\",\"done\":true}",
        "{\"delta\":\"x\",\"delta\":\"y\"}", "{\"done\":false}",
        "{\"done\":1.0}", "{\"delta\":\"\\ud800\"}",
        "{\"delta\":\"\\u0000\"}", "{\"error\":\"bad\\nnotice\"}",
        "{\"unknown\":true}"};
    for (unsigned i = 0; i < sizeof bad / sizeof bad[0]; ++i) {
        memset(&event, 0, sizeof event);
        assert(parse_line(bad[i], strlen(bad[i]), &event)); ++checks;
    }
    assert(!make_request(a, "请用两句话介绍北京故宫，保留后半句。", "user-selected-model")); ++checks;
    assert(a->input_len < sizeof a->input && strstr(a->input, "user-selected-model")); ++checks;
    check_spoken(a, "已经支持诞生新生儿31.73万人。", "已经支持诞生新生儿三十一点七三万人。");
    check_spoken(a, "气温-6.0℃到0.0℃。", "气温负六点零℃到零点零℃。");
    check_spoken(a, "10.01、12.50%、20.9。", "十点零一、十二点五零%、二十点九。");
    check_spoken(a, "v1.23 192.0.2.16 12. End.", "v1.23 192.0.2.16 12. End.");
    check_spoken(a, "一二三四五六七八九十一二三四五六七八九十一二三31.73万人。",
                    "一二三四五六七八九十一二三四五六七八九十一二三三十一点七三万人。");
    /* Packets and elapsed time cannot turn a partial word into a pause. */
    a->protocol_done = 0; a->pending_since = 1;
    strcpy(a->answer, "国家医保局今年已经支持诞生新生儿31.");
    a->answer_len = strlen(a->answer);
    assert(!dc_account_phrase(a, 900, &event)); ++checks;
    strcat(a->answer, "73万人，接下来还有其他新闻");
    a->answer_len = strlen(a->answer);
    assert(dc_account_phrase(a, 920, &event) == 1 &&
           !strcmp(event.text, "国家医保局今年已经支持诞生新生儿三十一点七三万人，")); ++checks;
    a->phrase_at = 0;
    strcpy(a->answer, "这是一段超过原来首段字节限制而且内容还没说完的天气预报");
    a->answer_len = strlen(a->answer);
    assert(dc_account_phrase(a, 1000, &event) == 1 &&
           !strcmp(event.text, "这是一段超过原来首段字节限制")); ++checks;
    a->phrase_at = 0;
    strcpy(a->answer, "他说：“温度是-6.0℃。”明天再看。");
    a->answer_len = strlen(a->answer);
    assert(dc_account_phrase(a, 1001, &event) == 1 &&
           !strcmp(event.text, "他说：“温度是负六点零℃。”")); ++checks;
    a->phrase_at = 0;
    a->tag = (dc_tag){17, 23, 31};
    strcpy(a->answer, "北京故宫位于北京市中心，随后内容必须连续。🙂");
    a->answer_len = strlen(a->answer); a->protocol_done = 1; a->next_sequence = 1;
    assert(dc_account_phrase(a, 300, &event) == 1); ++checks;
    assert(event.type == DC_ACCOUNT_PHRASE && event.tag.session_epoch == 17 &&
           event.tag.reply_generation == 23 && event.tag.utterance_id == 31 &&
           event.length <= 72 && valid_utf8((unsigned char *)event.text, event.length)); ++checks;
    size_t consumed = event.length;
    while (!dc_account_drained(a)) {
        assert(dc_account_phrase(a, 300, &event) == 1); ++checks;
        assert(event.length <= 240 && valid_utf8((unsigned char *)event.text, event.length)); ++checks;
        consumed += event.length;
    }
    assert(consumed == a->answer_len); ++checks;
    strcpy(a->question, "完整问题。"); commit_history(a);
    assert(dc_account_history_count(a) == 1 && !strcmp(a->history[0].question, "完整问题。")); ++checks;
    assert(!dc_account_cancel(a, (dc_tag){18, 23, 31}, 400)); ++checks;
    assert(dc_account_cancel(a, a->tag, 400) == 1); ++checks;
    assert(!dc_account_cancel(a, a->tag, 400) && dc_account_drained(a)); ++checks;
    assert(dc_account_history_count(a) == 1); ++checks;
    size_t storage = dc_account_storage_bytes();
    assert(storage <= 80 * 1024); ++checks;
    assert(dc_account_destroy(a) == 0); ++checks;
    printf("{\"passed\":true,\"assertions\":%u,\"storage_bytes\":%zu,"
           "\"scope\":\"pure account parser/request/phrase ABI\","
           "\"actual_audio\":false,\"provider_requests\":0}\n", checks, storage);
    return 0;
}
