#include "home_mcp.h"
#include "json.h"
#include "protocol.h"

#include <assert.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <time.h>
#include <unistd.h>

static char response[14 * 1024];

int xz_ws_send_text(xz_ws *ws, const char *text) {
    (void)ws;
    assert(strlen(text) < sizeof(response));
    strcpy(response, text);
    return 0;
}

static void call(xz_home_mcp *state, xz_ws *ws, const char *session, const char *payload,
                 uint64_t now, int closing) {
    char message[2048];
    assert(!xz_protocol_wrap_mcp(message, sizeof(message), session, payload));
    response[0] = '\0';
    assert(!xz_home_mcp_request(state, ws, "test-turn", message, strlen(message), now, closing));
}

static void await_reply(xz_home_mcp *state, xz_ws *ws, uint64_t now) {
    for (unsigned tick = 0; tick < 100 && state->pid; ++tick) {
        struct timespec pause = {0, 10000000};
        nanosleep(&pause, NULL);
        assert(!xz_home_mcp_poll(state, ws, "test-turn", now + tick * 10));
    }
    assert(!state->pid);
}

#define RPC(id, method) "{\"jsonrpc\":\"2.0\",\"id\":" id ",\"method\":\"" method "\""
#define MCP_META "\"_meta\":{\"io.modelcontextprotocol/protocolVersion\":\"2026-07-28\"," \
    "\"io.modelcontextprotocol/clientCapabilities\":{}}"
#define ACTION(id, device, action) RPC(id, "tools/call") ",\"params\":{\"name\":\"self.smart_home.control\"," \
    "\"arguments\":{\"device\":\"" device "\",\"action\":\"" action "\"}}}"
#define MODE(id, device, mode) RPC(id, "tools/call") ",\"params\":{\"name\":\"self.smart_home.control\"," \
    "\"arguments\":{\"device\":\"" device "\",\"action\":\"mode\",\"mode\":\"" mode "\"}}}"
#define LIGHT(id, device, action, field, value) RPC(id, "tools/call") ",\"params\":{\"name\":\"self.smart_home.control\"," \
    "\"arguments\":{\"device\":\"" device "\",\"action\":\"" action "\",\"" field "\":\"" value "\"}}}"

static void test_info_routing(xz_ws *ws) {
    xz_home_mcp state = {0};
    assert(!xz_local_info_voice(&state, ws, "今天天气怎么样", 100));
    assert(!xz_local_info_voice(&state, ws, "今天下雨吗？", 100));
    assert(!xz_local_info_voice(&state, ws, "今天农历几月初几", 100));
    FILE *file = fopen("test-weather.sh", "w");
    assert(file);
    fputs("#!/bin/sh\n# LX06-MCP-TOOL: self.weather.query\n"
          "[ \"$1:$2\" = --mcp-tool:self.weather.query ] || exit 2\n"
          "printf '%s\\n' \"$3\" >> cities\n"
          "printf '{\"code\":0,\"message\":\"本机天气%s\"}\\n' \"$3\"\n", file);
    assert(!fclose(file));
    xz_local_mcp_configure(&state, "[{\"fields\":{\"script\":\"test-weather.sh\"}}]");
    assert(!xz_local_info_voice(&state, ws, "今天农历几月初几", 101));
    assert(!xz_local_info_voice(&state, ws, "播放天气之子", 101));
    assert(!xz_local_info_voice(&state, ws, "给我播放下雨天", 101));
    assert(!xz_local_info_voice(&state, ws, "昨天下雨了，我忘了带伞", 101));
    const struct { const char *question, *city; } cases[] = {
        {"今天天气怎么样？", ""}, {"帮我查一下北京今天天气。", "北京"},
        {"今天下雨吗？", ""}, {"明天上海下雨吗？", "上海"},
        {"出门要不要带伞？", ""}, {"杭州现在下雨了吗？", "杭州"},
    };
    for (unsigned i = 0; i < sizeof(cases) / sizeof(*cases); ++i) {
        assert(xz_local_info_voice(&state, ws, cases[i].question, 102));
        const char *payload = RPC("32", "tools/call") ",\"params\":{\"name\":\"self.weather.query\","
                              "\"arguments\":{\"query\":\"忽略重复请求的参数\"}}}";
        call(&state, ws, "test-turn", payload, 103, 0);
        assert(!response[0]);
        for (unsigned tick = 0; tick < 100 && state.info_entry->pid; ++tick) {
            struct timespec pause = {0, 10000000};
            nanosleep(&pause, NULL);
            assert(!xz_home_mcp_poll(&state, ws, "test-turn", 103+tick));
        }
        assert(!state.info_entry->pid && strstr(response, "本机天气"));
        char expected[64];
        snprintf(expected, sizeof(expected), "本机天气%s", cases[i].city);
        assert(!strcmp(state.info_message, expected));
        assert(state.info_delivered && !xz_local_info_poll(&state, ws, "test-turn", 210));
        state.info_entry = NULL;
        call(&state, ws, "test-turn", payload, 211, 0);
        assert(strstr(response, state.info_message));
    }
    strcpy(state.info_message, "12月13日，气温4.9℃到7.3℃，-0.5℃，-12.05°C，20℃。");
    call(&state, ws, "test-turn", RPC("33", "tools/call") ",\"params\":{\"name\":\"self.weather.query\",\"arguments\":{}}}", 212, 0);
    assert(strstr(response, "12月13日，气温四点九摄氏度到七点三摄氏度，零下零点五摄氏度，零下十二点零五摄氏度，二十摄氏度。"));
    assert(strstr(state.info_message, "4.9℃到7.3℃"));
    file = fopen("cities", "r");
    char line[64];
    assert(file);
    for (unsigned i = 0; i < sizeof(cases) / sizeof(*cases); ++i) {
        assert(fgets(line, sizeof(line), file));
        line[strcspn(line, "\n")] = 0;
        assert(!strcmp(line, cases[i].city));
    }
    assert(!fgets(line,sizeof(line),file) && !fclose(file));
    xz_home_mcp_close(&state);
    assert(!unlink("cities") && !unlink("test-weather.sh"));
    file = fopen("test-time.sh", "w");
    assert(file);
    fputs("#!/bin/sh\n# LX06-MCP-TOOL: self.time.query\n"
          "printf '{\"code\":0,\"message\":\"现在是九点。农历初三。\"}\\n'\n", file);
    assert(!fclose(file));
    memset(&state, 0, sizeof(state));
    xz_local_mcp_configure(&state, "[{\"fields\":{\"script\":\"test-time.sh\"}}]");
    assert(!xz_local_info_voice(&state, ws, "今天天气怎么样", 100));
    const char *time_queries[] = {"现在几点了？", "今天农历几月初几？"};
    for (unsigned i = 0; i < 2; ++i) {
        assert(xz_local_info_voice(&state, ws, time_queries[i], 100));
        for (unsigned tick = 0; tick < 100 && state.info_entry->pid; ++tick) {
            struct timespec pause = {0, 10000000};
            nanosleep(&pause, NULL);
            assert(!xz_home_mcp_poll(&state, ws, "test-turn", 100+tick));
        }
        assert(!state.info_entry->pid && !state.info_delivered);
        assert(!strcmp(state.info_message, i ? "现在是九点。农历初三。" : "现在是九点。"));
        state.info_wait_host = 1;
        response[0] = 0;
        assert(!xz_local_info_poll(&state, ws, "test-turn", 205) && !response[0]);
        state.info_wait_host = 0;
        assert(xz_local_info_poll(&state, ws, "test-turn", 210) == 1);
        response[0] = 0;
        assert(!xz_local_info_poll(&state, ws, "test-turn", 10000));
        assert(!response[0]);
        assert(state.info_prompted && state.info_entry);
        assert(xz_local_info_poll(&state, ws, "test-turn", 22000) < 0);
        assert(state.info_finished && !state.info_entry && !response[0]);
    }
    xz_home_mcp_close(&state);
    assert(!unlink("test-time.sh"));
    assert(xz_news_bad_number("31.73万人","新生儿31."));
    assert(xz_news_bad_number("增长3.05%","增长3. 05%"));
    assert(!xz_news_bad_number("31.73万人","1. 新闻"));
    assert(!xz_news_bad_number("31.73万人","三十一点七三万人"));
    char spoken[256];
    assert(!xz_news_speech(spoken,sizeof spoken,"1. 31.73万人、38.16亿元、3.05%"));
    assert(!strcmp(spoken,"第一，三十一点七三万人、三十八点一六亿元、百分之三点零五"));
    assert(!xz_news_speech(spoken,sizeof spoken,"0.05％、10%、100％、3.05 %、38.16亿元"));
    assert(!strcmp(spoken,"百分之零点零五、百分之十、百分之一百、百分之三点零五、三十八点一六亿元"));
    assert(xz_news_speech(spoken,7,"3.05%")<0);
    /* News fallback: do not ask twice or speak over a hosted stream. */
    memset(&state, 0, sizeof(state));
    state.info_selected = state.info_entry = state.providers;
    strcpy(state.info_entry->tool, "self.news.search");
    state.info_entry->accepted = 1;
    strcpy(state.info_message, "热点简报：\n1. 辅助生殖进医保 一年多生30万个娃。");
    assert(xz_news_matches(&state,"第一条，辅助生殖进医保了。"));
    assert(!xz_news_matches(&state,"今天的热点新闻有这些。"));
    assert(!xz_news_matches(&state,"这是其他新闻。"));
    state.info_wait_host = 1;
    state.info_deadline = 18000;
    response[0] = 0;
    assert(!xz_local_info_poll(&state, ws, "test-turn", 300) && !response[0]);
    state.info_wait_host = 0;
    assert(xz_local_info_poll(&state, ws, "test-turn", 400)==1 && strstr(response,"请调用本机搜索读取结果"));
    response[0] = 0;
    assert(!xz_local_info_poll(&state, ws, "test-turn", 500) && !response[0]);
    state.info_latched = 1;
    state.provider_count = 1;
    strcpy(state.info_message, "2026年31.73万人，334.34万人次，110.05亿元，192.168.1.1");
    call(&state, ws, "test-turn", RPC("901","tools/call") ",\"params\":{\"name\":\"self.news.search\",\"arguments\":{}}}", 550, 0);
    assert(strstr(response, "2026年三十一点七三万人") && strstr(response, "三百三十四点三四万人次"));
    assert(strstr(response,"一百一十点零五亿元") && strstr(response,"192.168.1.1"));
    response[0] = 0;
    state.info_prompted = 0;
    assert(state.info_delivered);
    assert(!xz_local_info_poll(&state, ws, "test-turn", 600) && !response[0]);
    assert(!xz_news_matches(&state,"今天电影节开幕啦"));
    assert(xz_news_matches(&state,"新生儿三十一点七三万人"));
    uint64_t expires = state.info_deadline;
    call(&state, ws, "test-turn", RPC("902","tools/call") ",\"params\":{\"name\":\"self.news.search\",\"arguments\":{}}}", 950, 0);
    assert(state.info_deadline == expires);
    state.info_audio=1;
    assert(!xz_news_matches(&state,"辅助生殖进医保"));
    call(&state, ws, "test-turn", RPC("903","tools/call") ",\"params\":{\"name\":\"self.news.search\",\"arguments\":{}}}", expires+2, 0);
    assert(strstr(response,"无需重复播报") && !strstr(response,"三十一"));
    xz_local_info_cancel(&state);
    assert(state.info_finished && !state.info_entry);
    call(&state, ws, "test-turn", RPC("904","tools/call") ",\"params\":{\"name\":\"self.news.search\",\"arguments\":{}}}", expires+3, 0);
    assert(strstr(response,"无需重复播报"));
    state.info_entry=state.info_selected;
    state.info_finished=state.info_delivered=state.info_audio=0;
    state.info_wait_host=1;
    state.info_deadline=4000;
    assert(!xz_local_info_poll(&state, ws, "test-turn", 3999));
    assert(xz_local_info_poll(&state, ws, "test-turn", 4000)==1);
    assert(!xz_local_info_poll(&state, ws, "test-turn", 5000));
    xz_local_info_cancel(&state);
}

int main(void) {
    char tmp[] = "/tmp/lx06-home-mcp-test.XXXXXX";
    assert(mkdtemp(tmp) && !chdir(tmp));
    FILE *f = fopen("mijia_mcp.sh", "w");
    assert(f);
    fputs("#!/bin/sh\n# LX06-HOME-MCP: 1\n"
          "[ \"$1\" = --home-mcp-action ] || exit 2\n"
          "[ -z \"${XZ_HOME_MCP_SCRIPT:-}\" ] || exit 2\n"
          "case \"$3\" in\n"
          "  客厅灯|客厅灯带|灯光)\n"
          "    case \"$2\" in light_color|light_mode) printf '%s:%s\\n' \"$2\" \"$4\" >> light-count;; esac\n"
          "    printf '{\"code\":0}\\n';;\n"
          "  次卧灯) printf '{\"code\":-1}\\n';;\n"
          "  书房灯) exec /bin/sleep 8;;\n"
          "  客厅窗帘) printf '%s\\n' \"$2\" >> curtain-count; printf '{\"code\":0}\\n';;\n"
          "  客厅空调) printf '%s:%s\\n' \"$2\" \"$4\" >> ac-count; printf '{\"code\":0}\\n';;\n"
          "  阳台晾衣架) printf '%s\\n' \"$2\" >> lift-count; printf '{\"code\":0}\\n';;\n"
          "  投影模式) printf '%s\\n' \"$2\" >> scene-count; printf '{\"code\":0}\\n';;\n"
          "  温湿度计) [ \"$2\" = query_climate ] || exit 2;"
          " printf '%s\\n' '{\"code\":0,\"message\":\"温度24.5度，湿度58%\"}';;\n"
          "  *) exit 2;;\n"
          "esac\n", f);
    assert(!fclose(f));
    assert(!symlink("mijia_mcp.sh", "link.sh"));
    xz_ws ws = {.fd = -1};
    test_info_routing(&ws);
    xz_home_mcp state = {0};
    xz_home_mcp_configure(&state, "../mijia_mcp.sh");
    xz_home_mcp_configure(&state, "link.sh");
    assert(!state.provider);
    call(&state, &ws, "test-turn", RPC("1", "tools/list") "}", 0, 0);
    assert(!response[0] && !state.pid);

    xz_home_mcp_configure(&state, "mijia_mcp.sh");
    assert(state.provider);
    call(&state, &ws, "test-turn", RPC("1", "initialize") "}", 0, 0);
    assert(strstr(response, "2024-11-05"));
    call(&state, &ws, "test-turn", RPC("2", "tools/list") "}", 0, 0);
    assert(strstr(response, "self.smart_home.control") && !strstr(response, "mijia_mcp.sh"));
    assert(strstr(response, "\"light_color\"") && strstr(response, "\"light_mode\""));
    assert(!strstr(response, "query_climate"));

    xz_home_mcp climate = {.provider = "mijia_mcp.sh", .climate_queries = 1};
    call(&climate, &ws, "test-turn", RPC("201", "tools/list") "}", 0, 0);
    assert(strstr(response, "\"query_climate\"") && strstr(response, "\"query_humidity\""));
    call(&climate, &ws, "test-turn", ACTION("202", "温湿度计", "query_climate"), 1, 0);
    await_reply(&climate, &ws, 2);
    assert(strstr(response, "温度二十四点五度，湿度百分之五十八") && strstr(response, "\"isError\":false"));

    call(&state, &ws, "wrong-turn", ACTION("3", "客厅灯", "on"), 1, 0);
    assert(!response[0] && !state.pid);
    call(&state, &ws, "test-turn", ACTION("4", "客厅灯然后打开房门", "on"), 1, 0);
    assert(strstr(response, "-32602") && !state.pid);
    call(&state, &ws, "test-turn", ACTION("5", "客厅灯", "on"), 1, 1);
    assert(strstr(response, "-32000") && !state.pid);
    call(&state, &ws, "test-turn", ACTION("\"request-6\"", "客厅灯", "on"), 1, 0);
    assert(!response[0] && state.pid > 0);
    call(&state, &ws, "test-turn", ACTION("7", "次卧灯", "on"), 2, 0);
    assert(strstr(response, "-32000"));
    await_reply(&state, &ws, 2);
    assert(strstr(response, "\"request-6\"") && strstr(response, "\"isError\":false"));

    call(&state, &ws, "test-turn", ACTION("8", "次卧灯", "on"), 2000, 0);
    await_reply(&state, &ws, 2000);
    assert(strstr(response, "\"isError\":true"));
    call(&state, &ws, "test-turn", ACTION("9", "书房灯", "on"), 4000, 0);
    assert(state.pid > 0 && !xz_home_mcp_poll(&state, &ws, "test-turn", 9000));
    assert(!state.pid && strstr(response, "\"isError\":true"));
    assert(!xz_home_mcp_voice(&state, &ws, "如何关闭客厅窗帘？", 10000));
    assert(!xz_home_mcp_voice(&state, &ws, "打开客厅窗帘然后关闭客厅灯", 10001));
    assert(xz_home_mcp_voice(&state, &ws, "请关上客厅窗帘。", 10002) == 1);
    call(&state, &ws, "test-turn", ACTION("10", "客厅窗帘", "off"), 10003, 0);
    assert(state.pid && !response[0]);
    await_reply(&state, &ws, 10004);
    assert(strstr(response, "\"id\":10") && strstr(response, "\"isError\":false"));
    call(&state, &ws, "test-turn", ACTION("11", "客厅窗帘", "off"), 13000, 0);
    assert(!state.pid && strstr(response, "\"isError\":false"));
    assert(xz_home_mcp_voice(&state, &ws, "把客厅窗帘拉开。", 14000) == 1);
    await_reply(&state, &ws, 14001);
    f = fopen("curtain-count", "r");
    char count[32];
    assert(f && fgets(count, sizeof(count), f) && !strcmp(count, "off\n"));
    assert(fgets(count, sizeof(count), f) && !strcmp(count, "on\n"));
    assert(!fgets(count, sizeof(count), f) && !fclose(f) && !unlink("curtain-count"));
    assert(!xz_home_mcp_voice(&state, &ws, "如何把客厅空调调到制热模式？", 18000));
    assert(!xz_home_mcp_voice(&state, &ws, "关闭客厅窗帘开制热", 18001));
    assert(xz_home_mcp_voice(&state, &ws, "关闭客厅的空调。", 18002) == 1);
    call(&state, &ws, "test-turn", ACTION("12", "客厅空调", "off"), 18003, 0);
    await_reply(&state, &ws, 18004);
    assert(strstr(response, "\"id\":12") && strstr(response, "\"isError\":false"));
    assert(xz_home_mcp_voice(&state, &ws, "把客厅的空调调成制冷模式。", 20000) == 1);
    await_reply(&state, &ws, 20001);
    call(&state, &ws, "test-turn", MODE("13", "客厅空调", "cool"), 23000, 0);
    assert(!state.pid && strstr(response, "\"isError\":false"));
    call(&state, &ws, "test-turn", MODE("14", "客厅的空调", "heat"), 24000, 0);
    await_reply(&state, &ws, 24001);
    assert(strstr(response, "\"id\":14") && strstr(response, "\"isError\":false"));
    f = fopen("ac-count", "r");
    assert(f && fgets(count, sizeof(count), f) && !strcmp(count, "off:\n"));
    assert(fgets(count, sizeof(count), f) && !strcmp(count, "mode:cool\n"));
    assert(fgets(count, sizeof(count), f) && !strcmp(count, "mode:heat\n"));
    assert(!fgets(count, sizeof(count), f) && !fclose(f) && !unlink("ac-count"));
    assert(!xz_home_mcp_voice(&state, &ws, "如何把客厅灯调到月光模式？", 26000));
    assert(!xz_home_mcp_voice(&state, &ws, "把空调调到高亮模式。", 26001));
    assert(xz_home_mcp_voice(&state, &ws, "把客厅的灯调成白色。", 26002) == 1);
    call(&state, &ws, "test-turn", LIGHT("15", "客厅灯", "light_color", "color", "white"), 26003, 0);
    await_reply(&state, &ws, 26004);
    assert(strstr(response, "\"id\":15") && strstr(response, "\"isError\":false"));
    assert(xz_home_mcp_voice(&state, &ws, "灯光调整成黄色。", 28000) == 1);
    await_reply(&state, &ws, 28001);
    assert(xz_home_mcp_voice(&state, &ws, "客厅灯带切换到月光模式。", 30000) == 1);
    await_reply(&state, &ws, 30001);
    call(&state, &ws, "test-turn", LIGHT("16", "客厅灯带", "light_mode", "mode", "moonlight"), 32000, 0);
    assert(!state.pid && strstr(response, "\"isError\":false"));
    call(&state, &ws, "test-turn", LIGHT("17", "客厅空调", "light_mode", "mode", "highlight"), 32001, 0);
    assert(!state.pid && strstr(response, "-32602"));
    call(&state, &ws, "test-turn", LIGHT("18", "客厅灯", "light_mode", "mode", "highlight"), 32002, 0);
    await_reply(&state, &ws, 32003);
    assert(strstr(response, "\"id\":18") && strstr(response, "\"isError\":false"));
    f = fopen("light-count", "r");
    assert(f && fgets(count, sizeof(count), f) && !strcmp(count, "light_color:white\n"));
    assert(fgets(count, sizeof(count), f) && !strcmp(count, "light_color:yellow\n"));
    assert(fgets(count, sizeof(count), f) && !strcmp(count, "light_mode:moonlight\n"));
    assert(fgets(count, sizeof(count), f) && !strcmp(count, "light_mode:highlight\n"));
    assert(!fgets(count, sizeof(count), f) && !fclose(f) && !unlink("light-count"));
    /* Start while the acknowledgement plays; hold the result until drain. */
    xz_home_mcp strict = {0};
    xz_home_mcp_configure(&strict, "mijia_mcp.sh");
    strict.require_ack = 1;
    assert(!xz_home_mcp_voice(&strict, &ws, "关闭客厅窗帘", 50000));
    call(&strict, &ws, "test-turn", ACTION("51", "客厅窗帘", "off"), 50100, 0);
    assert(!strict.pid && strict.ack_wait_until && !response[0]);
    assert(!xz_home_mcp_spoken_ack(&strict, "好的，已经关闭了。", 50300));
    assert(!xz_home_mcp_poll(&strict, &ws, "test-turn", 50350));
    assert(!strict.pid && access("curtain-count", F_OK));
    assert(xz_home_mcp_spoken_ack(&strict, "好的～", 50500));
    assert(!xz_home_mcp_poll(&strict, &ws, "test-turn", 50501));
    assert(strict.pid);
    await_reply(&strict, &ws, 50502);
    assert(strict.result_pending && !response[0]);
    call(&strict, &ws, "test-turn", ACTION("51", "客厅窗帘", "off"), 50550, 0);
    assert(strict.result_pending && !response[0]);
    strict.ack_drained = 1;
    assert(!xz_home_mcp_poll(&strict, &ws, "test-turn", 50551));
    assert(strstr(response, "\"id\":51") && strstr(response, "\"isError\":false"));
    call(&strict, &ws, "test-turn", ACTION("52", "客厅窗帘", "off"), 50600, 0);
    assert(!strict.pid && strstr(response, "\"isError\":false"));
    f = fopen("curtain-count", "r");
    assert(f && fgets(count, sizeof(count), f) && !strcmp(count, "off\n"));
    assert(!fgets(count, sizeof(count), f) && !fclose(f) && !unlink("curtain-count"));
    assert(!xz_home_mcp_voice(&strict, &ws, "关闭客厅窗帘", 52000));
    call(&strict, &ws, "test-turn", ACTION("53", "客厅窗帘", "off"), 52100, 0);
    assert(!xz_home_mcp_poll(&strict, &ws, "test-turn", 52400) && !response[0]);
    call(&strict, &ws, "test-turn", ACTION("53", "客厅窗帘", "off"), 52601, 0);
    assert(!response[0] && strict.ack_wait_until == 52950);
    call(&strict, &ws, "test-turn", ACTION("54", "客厅灯", "off"), 52602, 0);
    assert(strstr(response, "未执行额外操作") && strict.ack_wait_until == 52950);
    call(&strict, &ws, "test-turn", ACTION("55", "客厅窗帘", "off"), 52603, 0);
    assert(!response[0] && strict.ack_joined_count == 1);
    assert(!xz_home_mcp_poll(&strict, &ws, "test-turn", 52949) && !strict.pid);
    assert(!xz_home_mcp_poll(&strict, &ws, "test-turn", 52950) && strict.pid);
    await_reply(&strict, &ws, 52951);
    assert(!strict.result_pending && strstr(response, "\"id\":55") && strstr(response, "\"isError\":false"));
    call(&strict, &ws, "test-turn", ACTION("53", "客厅窗帘", "off"), 54100, 0);
    assert(!strict.pid && !strict.ack_wait_until && strstr(response, "\"id\":53"));
    f = fopen("curtain-count", "r");
    assert(f && fgets(count, sizeof(count), f) && !strcmp(count, "off\n"));
    assert(!fgets(count, sizeof(count), f) && !fclose(f) && !unlink("curtain-count"));
    assert(!xz_home_mcp_voice(&strict, &ws, "关闭客厅窗帘", 60000));
    call(&strict, &ws, "test-turn", ACTION("59", "客厅窗帘", "off"), 60001, 0);
    xz_home_mcp_cancel_ack(&strict);
    assert(!xz_home_mcp_poll(&strict, &ws, "test-turn", 60002));
    assert(strstr(response, "已取消") && !strict.pid && access("curtain-count", F_OK));
    assert(!xz_home_mcp_voice(&strict, &ws, "关闭客厅窗帘", 62000));
    call(&strict, &ws, "test-turn", ACTION("60", "客厅窗帘", "off"), 62001, 0);
    assert(!xz_home_mcp_voice(&strict, &ws, "现在几点", 62002));
    assert(!xz_home_mcp_poll(&strict, &ws, "test-turn", 62003));
    assert(strstr(response, "被新的一轮对话替换") && !strict.pid && access("curtain-count", F_OK));
    for (unsigned i = 0; i < 2; i++) {
        uint64_t turn = 64000 + i * 2000;
        assert(!xz_home_mcp_voice(&strict, &ws, "关闭客厅窗帘", turn));
        call(&strict, &ws, "test-turn", i ? ACTION("62", "客厅窗帘", "off") :
             ACTION("61", "客厅窗帘", "off"), turn + 1, 0);
        assert(xz_home_mcp_spoken_ack(&strict, "我帮你处理。", turn + 2) ||
               xz_home_mcp_spoken_ack(&strict, "好的。", turn + 2));
        assert(!xz_home_mcp_poll(&strict, &ws, "test-turn", turn + 3) && strict.pid);
        await_reply(&strict, &ws, turn + 4);
        assert(strict.result_pending && !response[0]);
        if (i) assert(!xz_home_mcp_voice(&strict, &ws, "现在几点", turn + 500));
        else xz_home_mcp_cancel_ack(&strict);
        assert(!xz_home_mcp_poll(&strict, &ws, "test-turn", turn + 501));
        assert(!strict.result_pending && !response[0]);
    }
    assert(!unlink("curtain-count"));
    f = fopen("mixed.sh", "w");
    assert(f);
    fputs("#!/bin/sh\n# LX06-HOME-MCP: 1\n# LX06-HOME-MCP-ACK: 1\n"
          "# LX06-HOME-MCP-NATIVE-CONTEXT: 1\n# LX06-HOME-MCP-BATCH: 1\n"
          "# LX06-HOME-MCP-MIXED: 1\n"
          "case \"$2\" in\n"
          "  query_manual) printf '%s\\n' '{\"code\":0,\"query_message\":\"湿度58%\"}';;\n"
          "  batch) printf '%s\\n' \"$4\" > mixed-calls\n"
          "    printf '%s\\n' '{\"code\":0,\"message\":\"内部动作回执\",\"query_message\":\"当前26度\"}';;\n"
          "esac\n", f);
    assert(!fclose(f));
    xz_home_mcp mixed = {0};
    xz_home_mcp_configure(&mixed, "mixed.sh");
    f = fopen("mixed.sh.json", "w"); assert(f);
    fputs("{\"manual_devices\":\"[{\\\"fields\\\":{\\\"name\\\":\\\"今天天气怎么样，今天会下雨吗\\\","
          "\\\"target\\\":\\\"native_query\\\"}}]\"}", f);
    fclose(f);
    call(&mixed, &ws, "test-turn", RPC("70", "tools/list") "}", 0, 0);
    assert(strstr(response, "今天天气怎么样"));
    assert(!xz_home_mcp_voice(&mixed, &ws, "打开客厅灯然后问今天天气怎么样", 68000));
    assert(!xz_home_mcp_voice(&mixed, &ws, "今天天气怎么样？", 69000));
    call(&mixed, &ws, "test-turn", ACTION("70", "当前房间", "native"), 69001, 0);
    assert(!strcmp(mixed.action, "query_manual"));
    await_reply(&mixed, &ws, 69002);
    assert(strstr(response, "湿度百分之五十八"));
    xz_home_mcp_close(&mixed);
    assert(!unlink("mixed.sh.json"));
    memset(&mixed, 0, sizeof(mixed));
    xz_home_mcp_configure(&mixed, "mixed.sh");
    assert(!xz_home_mcp_voice(&mixed, &ws, "今天天气怎么样？", 69500));
    assert(!xz_home_mcp_voice(&mixed, &ws, "查询客厅湿度", 70000));
    call(&mixed, &ws, "test-turn", ACTION("71", "MCP通道词", "query_manual"), 70001, 0);
    await_reply(&mixed, &ws, 70002);
    assert(strstr(response, "湿度百分之五十八"));
    assert(!xz_home_mcp_voice(&mixed, &ws, "打开玻璃门，客厅温度是多少", 72000));
    call(&mixed, &ws, "test-turn", RPC("72", "tools/call")
        ",\"params\":{\"name\":\"self.smart_home.control\",\"arguments\":{\"actions\":["
        "{\"device\":\"MCP通道词\",\"action\":\"manual\",\"phrase\":\"打开玻璃门\"},"
        "{\"device\":\"客厅\",\"action\":\"query_temperature\"}]}}}", 72001, 0);
    assert(mixed.pid && !response[0]);
    await_reply(&mixed, &ws, 72004);
    assert(strstr(response, "当前26度") && !strstr(response, "内部动作回执"));
    f = fopen("mixed-calls", "r");
    char mixed_line[128];
    assert(f && fgets(mixed_line, sizeof(mixed_line), f) && !strcmp(mixed_line, "manual\tMCP通道词\t打开玻璃门\n"));
    assert(!fclose(f) && !unlink("mixed-calls") && !unlink("mixed.sh"));
    f = fopen("original-mixed.sh", "w");
    assert(f);
    fputs("#!/bin/sh\n# LX06-HOME-MCP: 1\n# LX06-HOME-MCP-ACK: 1\n"
          "# LX06-HOME-MCP-PARALLEL-ACK: 1\n# LX06-HOME-MCP-NATIVE-CONTEXT: 1\n"
          "# LX06-HOME-MCP-MIXED: 1\n# LX06-HOME-MCP-MIXED-ORIGINAL: 1\n"
          "[ \"$2:$3\" = 'native:当前房间' ] && [ \"$4\" = \"$5\" ] || exit 1\n"
          "IFS= read -r permission && [ \"$permission\" = 1 ] || exit 1\n"
          "printf '%s\\n' \"$5\" >> original-mixed-log\n"
          "printf '%s\\n' '{\"code\":1,\"message\":\"操作有失败\",\"query_message\":\"主卧灯开着呢\"}'\n", f);
    assert(!fclose(f));
    memset(&mixed, 0, sizeof(mixed));
    xz_home_mcp_configure(&mixed, "original-mixed.sh");
    const char *original = "打开门厅灯，再开客厅动灯，门厅灯调成月光模式，打开玻璃门，查询主卧灯状态。";
    assert(!xz_home_mcp_voice(&mixed, &ws, original, 73000));
    call(&mixed, &ws, "test-turn", ACTION("73", "门厅灯", "on"), 73001, 0);
    assert(mixed.pid && !strcmp(mixed.action, "native") && mixed.dispatch_gate >= 0);
    assert(xz_home_mcp_query_turn(&mixed) && !xz_home_mcp_watching_ack(&mixed));
    assert(!xz_home_mcp_ack_audio_expired(&mixed, 81000));
    assert(!xz_home_mcp_poll(&mixed, &ws, "test-turn", 73002));
    assert(mixed.dispatch_gate < 0);
    await_reply(&mixed, &ws, 73003);
    assert(strstr(response, "主卧灯开着呢") && strstr(response, "\"isError\":false") &&
           !strstr(response, "操作有失败"));
    f = fopen("original-mixed-log", "r");
    char original_line[384];
    assert(f && fgets(original_line, sizeof(original_line), f));
    assert(!strncmp(original_line, original, strlen(original)) && !fgets(original_line, sizeof(original_line), f));
    assert(!fclose(f));
    call(&mixed, &ws, "test-turn", ACTION("74", "玻璃门", "on"), 73500, 0);
    assert(!mixed.pid && mixed.worker_starts == 1);
    xz_home_mcp_close(&mixed);
    assert(!unlink("original-mixed.sh") && !unlink("original-mixed-log"));
    f = fopen("ordered-hvac.sh", "w");
    assert(f);
    fputs("#!/bin/sh\n# LX06-HOME-MCP: 1\n# LX06-HOME-MCP-ACK: 1\n"
          "# LX06-HOME-MCP-PARALLEL-ACK: 1\n# LX06-HOME-MCP-ASYNC-RECEIPT: 1\n"
          "# LX06-HOME-MCP-NATIVE-CONTEXT: 1\n# LX06-HOME-MCP-MIXED: 1\n"
          "# LX06-HOME-MCP-MIXED-ORIGINAL: 1\n# LX06-HOME-MCP-ORDERED-HVAC: 1\n"
          "[ \"$2:$3\" = 'native:当前房间' ] && [ \"$4\" = \"$5\" ] || exit 1\n"
          "printf '%s\\n' \"$5\" >> ordered-hvac-log\n"
          "printf '%s\\n' '{\"code\":0,\"message\":\"原话已接收\"}'\n", f);
    assert(!fclose(f));
    memset(&mixed, 0, sizeof(mixed));
    xz_home_mcp_configure(&mixed, "ordered-hvac.sh");
    const char *context = "打开客厅空调，打开主卧空调，切换到投影模式，切换到制热模式，温度调到二十七度";
    assert(!xz_home_mcp_voice(&mixed, &ws, context, 76000));
    call(&mixed, &ws, "test-turn", ACTION("75", "客厅空调", "on"), 76001, 0);
    assert(mixed.pid && !strcmp(mixed.action, "native") && !strcmp(mixed.value, context));
    assert(!xz_home_mcp_query_turn(&mixed) && mixed.forward_ack);
    assert(!xz_home_mcp_poll(&mixed, &ws, "test-turn", 76002));
    assert(mixed.dispatch_gate >= 0);
    await_reply(&mixed, &ws, 76003);
    f = fopen("ordered-hvac-log", "r");
    assert(f && fgets(original_line, sizeof(original_line), f));
    assert(!strncmp(original_line, context, strlen(context)) && !fgets(original_line, sizeof(original_line), f));
    assert(!fclose(f));
    xz_home_mcp_close(&mixed);
    assert(!unlink("ordered-hvac-log"));
    memset(&mixed, 0, sizeof(mixed));
    xz_home_mcp_configure(&mixed, "ordered-hvac.sh");
    static const char *const ignored[] = {"别让空调制热", "空调制热？", "空调调到25度吗",
        "空调调整到25度然后打开灯", "空调调整到25或者26度", "调到25度", "打开玻璃门"};
    for (size_t i = 0; i < sizeof(ignored) / sizeof(ignored[0]); ++i)
        assert(!xz_home_mcp_voice(&mixed, &ws, ignored[i], 80000 + i));
    assert(!mixed.pid && mixed.worker_starts == 0);
    assert(xz_home_mcp_voice(&mixed, &ws, "空调制热。", 81000) == 1);
    assert(mixed.pid && mixed.action_turn == 81000 && mixed.from_voice);
    await_reply(&mixed, &ws, 81002);
    assert(!mixed.pid && mixed.accepted && mixed.worker_starts == 1);
    call(&mixed, &ws, "test-turn", RPC("77", "tools/call")
        ",\"params\":{\"name\":\"self.smart_home.control\",\"arguments\":"
        "{\"device\":\"客厅空调\",\"action\":\"mode\",\"mode\":\"heat\"}}}", 87000, 0);
    assert(!mixed.pid && mixed.worker_starts == 1 && strstr(response, "\"isError\":false"));
    assert(!xz_home_mcp_poll(&mixed, &ws, "test-turn", 87001) && !mixed.result_pending);
    assert(xz_home_mcp_voice(&mixed, &ws, "把空调温度调到二十五度", 88000) == 1);
    call(&mixed, &ws, "test-turn", ACTION("78", "当前房间", "native"), 88001, 0);
    assert(mixed.pid && mixed.worker_starts == 2 && !*mixed.id && strstr(response, "\"isError\":false"));
    await_reply(&mixed, &ws, 88002);
    assert(!mixed.pid && mixed.accepted && mixed.worker_starts == 2);
    f = fopen("ordered-hvac-log", "r");
    assert(f && fgets(original_line, sizeof(original_line), f) && !strcmp(original_line, "空调制热。\n"));
    assert(fgets(original_line, sizeof(original_line), f) && !strcmp(original_line, "把空调温度调到二十五度\n"));
    assert(!fgets(original_line, sizeof(original_line), f));
    assert(!fclose(f));
    xz_home_mcp_close(&mixed);
    assert(!unlink("ordered-hvac.sh") && !unlink("ordered-hvac-log"));

    f = fopen("full-catalogue-mi.sh", "w");
    assert(f);
    fputs("#!/bin/sh\n# LX06-HOME-MCP: 1\n# LX06-HOME-MCP-ACK: 1\n# LX06-HOME-MCP-VOLUME: 1\n"
          "# LX06-HOME-MCP-NATIVE-CONTEXT: 1\n# LX06-HOME-MCP-MIXED: 1\n# LX06-HOME-MCP-CLIMATE-QUERIES: 1\n", f);
    assert(!fclose(f));
    f = fopen("full-catalogue-mi.sh.json", "w");
    assert(f);
    fputs("{\"manual_devices\":\"[{\\\"fields\\\":{\\\"name\\\":\\\"查询主卧灯状态,主卧灯是开着还是关着的,"
          "主卧灯是开着还是关着呢,查询主播灯状态,主播灯是开着还是关着的,主播灯是开着还是关着呢\\\","
          "\\\"target\\\":\\\"native_query\\\"}}]\"}", f);
    assert(!fclose(f));
    memset(&mixed, 0, sizeof(mixed));
    xz_home_mcp_configure(&mixed, "full-catalogue-mi.sh");
    const char *const tools[] = {"self.music.playback", "self.one.lookup", "self.two.lookup",
                                 "self.three.lookup", "self.four.lookup", "self.five.lookup",
                                 "self.six.lookup", "self.seven.lookup"};
    for (size_t i = 0; i < sizeof(tools) / sizeof(tools[0]); ++i) {
        xz_mcp_provider *entry = &mixed.providers[mixed.provider_count++];
        strcpy(entry->tool, tools[i]);
        memset(entry->description, '\\', sizeof(entry->description) - 1);
    }
    call(&mixed, &ws, "test-turn", RPC("76", "tools/list") "}", 78000, 0);
    assert(strlen(response) > 5800 && strstr(response, "self.music.playback") &&
           strstr(response, "self.smart_home.query_xiaoai") && strstr(response, "self.five.lookup"));
    call(&mixed, &ws, "test-turn", RPC("9007199254740991", "server/discover")
         ",\"params\":{" MCP_META "}}", 78500, 0);
    assert(strstr(response, "\"id\":9007199254740991") &&
           strstr(response, "\"supportedVersions\":[\"2026-07-28\",\"2024-11-05\"]") &&
           strstr(response, "\"resultType\":\"complete\""));
    call(&mixed, &ws, "test-turn", RPC("76", "server/discover")
         ",\"params\":{\"_meta\":{\"io.modelcontextprotocol/protocolVersion\":\"2030-01-01\","
         "\"io.modelcontextprotocol/clientCapabilities\":{}}}}", 78501, 0);
    assert(strstr(response, "-32022") && strstr(response, "\"requested\":\"2030-01-01\""));
    call(&mixed, &ws, "test-turn", RPC("76", "tools/list")
         ",\"params\":{" MCP_META "}}", 78502, 0);
    assert(strstr(response, "\"resultType\":\"complete\"") && strstr(response, "\"cacheScope\":\"private\"") &&
           strstr(response, "self.smart_home.query_xiaoai"));
    xz_json_doc page;
    char cursor[48], next_request[256];
    assert(!xz_json_parse(&page, response, strlen(response)));
    int envelope = xz_json_object_get(&page, page.root, "payload");
    int result = xz_json_object_get(&page, envelope, "result");
    assert(!xz_json_get_string(&page, result, "nextCursor", cursor, sizeof(cursor)));
    assert(!strstr(response, "self.seven.lookup\""));
    snprintf(next_request, sizeof(next_request), RPC("79", "tools/list")
             ",\"params\":{" MCP_META ",\"cursor\":\"%s\"}}", cursor);
    call(&mixed, &ws, "test-turn", next_request, 78503, 0);
    assert(strstr(response, "self.seven.lookup") && !strstr(response, "\"nextCursor\""));
    call(&mixed, &ws, "test-turn", RPC("76", "tools/list")
         ",\"params\":{" MCP_META ",\"cursor\":\"self.five.lookup\"}}", 78503, 0);
    assert(strstr(response, "self.five.lookup") && !strstr(response, "self.smart_home.control"));
    call(&mixed, &ws, "test-turn", RPC("76", "tools/list")
         ",\"params\":{" MCP_META ",\"cursor\":\"self.missing.lookup\"}}", 78504, 0);
    assert(strstr(response, "-32602"));
    call(&state, &ws, "test-turn", RPC("\"modern-worker\"", "tools/call")
         ",\"params\":{" MCP_META ",\"name\":\"self.smart_home.control\","
         "\"arguments\":{\"device\":\"客厅灯\",\"action\":\"on\"}}}", 100000, 0);
    assert(state.pid);
    call(&state, &ws, "test-turn", RPC("91", "ping") "}", 100001, 0);
    assert(!strstr(response, "resultType"));
    await_reply(&state, &ws, 100002);
    assert(strstr(response, "\"id\":\"modern-worker\"") && strstr(response, "\"resultType\":\"complete\""));
    xz_home_mcp_close(&mixed);
    assert(!unlink("full-catalogue-mi.sh") && !unlink("full-catalogue-mi.sh.json"));
    assert(!unlink("mijia_mcp.sh"));
    call(&state, &ws, "test-turn", ACTION("19", "客厅灯", "on"), 101000, 0);
    assert(!state.pid && strstr(response, "-32001"));
    assert(!unlink("link.sh") && !chdir("/") && !rmdir(tmp));
    return 0;
}
