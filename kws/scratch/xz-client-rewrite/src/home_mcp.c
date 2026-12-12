#include "home_mcp.h"
#include "json.h"
#include "protocol.h"
#include "text_match.h"
#include "../../../lx06-installer/runtime/common/music-command.h"

#include <errno.h>
#include <fcntl.h>
#include <regex.h>
#include <signal.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/prctl.h>
#include <sys/socket.h>
#include <sys/stat.h>
#include <sys/wait.h>
#include <time.h>
#include <unistd.h>

#ifndef XZ_HOME_MCP_APPS
#define XZ_HOME_MCP_APPS "/data/lx06/apps"
#endif
#ifndef XZ_HOME_MCP_SETTINGS
#define XZ_HOME_MCP_SETTINGS "/data/lx06/script-settings"
#endif

#define HOME_TOOL "self.smart_home.control"
#define QUERY_TOOL "self.smart_home.query_xiaoai"
#define WEATHER_TOOL "self.weather.query"
#define TIME_TOOL "self.time.query"
#define NEWS_TOOL "self.news.search"
#define MUSIC_TOOL "self.music.playback"
#define VOLUME_TOOL "self.audio_speaker.set_volume"
#define HOME_VOLUME_DECL "\n# LX06-HOME-MCP-VOLUME: 1\n"
#define HOME_DUPLICATE_MS 5000
#define MCP_TOOL_LIST_CAP (12u * 1024u)
#define MCP_REPLY_CAP (MCP_TOOL_LIST_CAP + 1024u)
#define MCP_PAGE_TOOLS_BYTES 7600u
#define MCP_MODERN_ID '\x01'
#define MCP_MODERN_VERSION "2026-07-28"
#define MCP_SUPPORTED_VERSIONS "[\"" MCP_MODERN_VERSION "\",\"2024-11-05\"]"
#define MCP_SERVER_INFO "{\"name\":\"LX06 Local MCP\",\"version\":\"2.6-compat\"}"
#define HOME_STR_(x) #x
#define HOME_STR(x) HOME_STR_(x)

static const char volume_tool[] =
    "{\"name\":\"" VOLUME_TOOL "\",\"description\":\"控制当前小爱音箱的设备音量。指定百分比时用 set，调大或调小时用 adjust 和有正负号的幅度，查询用 get。以读回的音量为准。\","
    "\"inputSchema\":{\"type\":\"object\",\"properties\":{"
    "\"action\":{\"type\":\"string\",\"enum\":[\"get\",\"set\",\"adjust\"],\"default\":\"set\"},"
    "\"volume\":{\"type\":\"integer\",\"minimum\":-100,\"maximum\":100,"
    "\"description\":\"设为 0–100；相对调节可填 -100–100，调大或调小而未指定幅度时填 10 或 -10。\"}}}}";

static const char home_tool[] =
    "{\"name\":\"" HOME_TOOL "\","
    "\"description\":\"控制、查询智能家居和执行家庭情景。%s"
    "device 填房间、设备名或情景名。未指明房间时使用音箱所在房间。"
    "冲厕所或冲马桶用 flush，device 填厕所。"
    "房间太暗用 on 和房间加灯。用户表示有点冷或热、希望用空调改善时，用一次 comfort，device 填对应房间的空调，mode 分别填 heat 或 cool。comfort 会开机并设模式，不要拆成开机、调模式、调温，也不要擅自选温度。"
    "按用户的设备叫法调用，不依赖清单，不擅自换设备或先问房间。"
    "无法归类但明显是用户的设备或情景操作词时，可用 manual，device 填 MCP通道词，按本轮用户原话匹配已保存的口令。"
    "同一句明确要求多项操作时只调用一次，提交 actions 数组（最多" HOME_STR(XZ_HOME_BATCH_MAX) "项），保持顺序，不要省略。省略设备名的调光、空调模式和温度指同句已明确的设备。开机不指定模式时保留原模式；指定模式时可依次提交开机、模式、温度。"
    "晾衣架、窗帘等升降设备：升起、升高、收起或收回用 raise；下降、降下、放下或落下用 lower；暂停或停止用 stop。不要把升降当成 on/off。"
    "任意自定义情景用 scene，device 填情景原名。窗帘暂停和停止用 stop，打开到或关闭到某比例用 open_to 或 close_to，一半填 50，保留方向和比例。新风用 fresh_air_on 或 fresh_air_off。"
    "当前房间、批量灯光、相对调节或未列出的普通家居操作用 native，device 填当前房间，保留本轮原话。门禁只走已绑定的手动操作词或门名。"
    "控制设备时，用自己的话简短接话，同时只调用一次。提交回执用于内部确认，不要复述，不要追加完成播报，不要重试。混合请求中，普通对话由你回答，勿传到设备。设备查询等待读数再回答。查询没有读数就说明未查到。%s"
    "\","
    "\"inputSchema\":{\"type\":\"object\","
    "\"additionalProperties\":false,\"properties\":{"
    "\"actions\":{\"type\":\"array\",\"minItems\":2,\"maxItems\":" HOME_STR(XZ_HOME_BATCH_MAX) ",\"description\":\"仅用于同一句中的多项指令，每项填 device、action 和需要的 value、mode 或 color，不与单项字段混用\","
    "\"items\":{\"type\":\"object\",\"required\":[\"device\",\"action\"],\"additionalProperties\":false,\"properties\":{\"device\":{\"type\":\"string\"},\"action\":{\"type\":\"string\"},\"value\":{\"type\":\"number\"},\"mode\":{\"type\":\"string\"},\"color\":{\"type\":\"string\"},\"phrase\":{\"type\":\"string\",\"description\":\"native、manual、query_manual 的本轮原话分句\"}}}},"
    "\"device\":{\"type\":\"string\",\"description\":\"设备名或房间加设备名\"},"
    "\"action\":{\"type\":\"string\",\"enum\":[\"on\",\"off\",\"brightness\",\"temperature\","
    "\"mode\",\"comfort\",\"light_color\",\"light_mode\",\"fresh_air_on\",\"fresh_air_off\","
    "\"raise\",\"lower\",\"stop\",\"open_to\",\"close_to\",\"scene\",\"flush\",\"native\",\"manual\",\"query_temperature\",\"query_target_temperature\",\"query_status\"%s]},"
    "\"value\":{\"type\":\"number\",\"description\":\"亮度 1–100，开合比例 0–100（整数），摄氏度可含小数且范围由设备决定\"},"
    "\"mode\":{\"type\":\"string\",\"enum\":[\"cool\",\"heat\",\"auto\",\"dry\",\"fan\",\"moonlight\",\"highlight\"],"
    "\"description\":\"comfort 只用 heat 或 cool。mode 可选空调模式。light_mode 用于灯光月光或高亮。\"},"
    "\"color\":{\"type\":\"string\",\"enum\":[\"white\",\"yellow\"],"
    "\"description\":\"light_color 使用 white 白色或 yellow 黄色\"}}}}";

static const char music_tool[] =
    "{\"name\":\"" MUSIC_TOOL "\",\"description\":\"点歌和音乐控制使用音箱的本地音乐工具，直接提交用户要听的歌曲，以本工具返回的结果为准。点歌用 play，停止用 stop，下一首用 next，上一首用 previous，重播用 replay，继续播放用 resume。"
    "更改播放模式用 mode，query 传所需模式。点歌时让 query 包含你选定的歌名及用户指定的歌手、专辑或版本。"
    "点歌时使用本工具查询实际结果，无需另行调用云端音乐搜索。等本工具返回后，直接朗读工具中的播报句。未找到、音源故障和起播成功都以本工具返回为准。\","
    "\"inputSchema\":{\"type\":\"object\",\"required\":[\"action\"],"
    "\"properties\":{\"action\":{\"type\":\"string\",\"enum\":[\"play\",\"stop\",\"next\",\"previous\",\"replay\",\"resume\",\"mode\"]},"
    "\"query\":{\"type\":\"string\"}}}}";

static const char *const types[] = {"窗帘", "灯", "灯光", "灯泡", "灯带", "风扇", "空调", "空气净化器", "净化器",
                                    "加湿器", "电视", "投影仪", "插座", "扫地机器人", "音响",
                                    "热水器", "饮水机", "晾衣架", "壁挂炉", "壁炉", "新风机"};
static const struct { const char *word, *value, *action; } presets[] = {
    {"制冷", "cool", "mode"}, {"制热", "heat", "mode"}, {"自动", "auto", "mode"},
    {"除湿", "dry", "mode"}, {"送风", "fan", "mode"},
    {"白色", "white", "light_color"}, {"白光", "white", "light_color"},
    {"黄色", "yellow", "light_color"}, {"黄光", "yellow", "light_color"},
    {"月光", "moonlight", "light_mode"}, {"高亮", "highlight", "light_mode"},
};

static int starts_with(const char *text, const char *prefix) {
    return !strncmp(text, prefix, strlen(prefix));
}

static int ends_with(const char *text, const char *suffix) {
    size_t n = strlen(text), k = strlen(suffix);
    return n >= k && !strcmp(text + n - k, suffix);
}

static int preset_applies(const char *action, const char *device) {
    if (!strcmp(action, "mode")) return ends_with(device, "空调");
    return ends_with(device, "灯") || ends_with(device, "灯光") ||
           ends_with(device, "灯泡") || ends_with(device, "灯带");
}

/* The STT can say 客厅的空调 while a cloud tool uses 客厅空调 for the same target. */
static int normalize_device(char *name) {
    for (size_t i = 0; i < sizeof(types) / sizeof(types[0]); ++i) {
        if (!ends_with(name, types[i])) continue;
        size_t prefix = strlen(name) - strlen(types[i]);
        size_t particle = strlen("的");
        if (prefix > particle && !memcmp(name + prefix - particle, "的", particle))
            memmove(name + prefix - particle, name + prefix, strlen(types[i]) + 1);
        return 1;
    }
    return 0;
}

static int send_result(xz_ws *ws, const char *session, const char *id,
                       const char *kind, const char *body) {
    char wire_small[1024];
    char session_json[6 * 96 + 3];
    if (xz_protocol_quote(session_json, sizeof(session_json), session)) return -1;
    /* Keep the reply format with each request ID, even across asynchronous and
     * joined requests. The internal marker is never emitted as part of an ID. */
    int modern = *id == MCP_MODERN_ID;
    if (modern) ++id;
    const char *prefix = "";
    const char *separator = "";
    if (modern && !strcmp(kind, "result")) {
        if (*body != '{' || !body[1]) return -1;
        prefix = "{\"resultType\":\"complete\",\"_meta\":{\"io.modelcontextprotocol/serverInfo\":" MCP_SERVER_INFO "}";
        separator = body[1] == '}' ? "" : ",";
        ++body;
    }
    size_t cap = strlen(session_json) + strlen(id) + strlen(kind) + strlen(body) +
                 strlen(prefix) + strlen(separator) + 96;
    if (cap > MCP_REPLY_CAP) return -1;
    char *wire = cap <= sizeof(wire_small) ? wire_small : malloc(cap);
    if (!wire) return -1;
    int n = snprintf(wire, cap,
                     "{\"type\":\"mcp\",\"session_id\":%s,\"payload\":{\"jsonrpc\":\"2.0\",\"id\":%s,\"%s\":%s%s%s}}",
                     session_json, id, kind, prefix, separator, body);
    int rc = n < 0 || (size_t)n >= cap ? -1 : xz_ws_send_text(ws, wire);
    if (wire != wire_small) free(wire);
    return rc;
}

static int rpc_id(const xz_json_doc *doc, int payload, char *out, size_t capacity) {
    int index = xz_json_object_get(doc, payload, "id");
    if (index < 0) return -1; /* Notifications receive no reply. */
    const xz_json_token *id = &doc->tokens[index];
    size_t start = id->start, end = id->end;
    if (id->type == XZ_JSON_STRING) {
        --start;
        ++end;
    } else {
        char number[18], *tail;
        if (id->type != XZ_JSON_PRIMITIVE || end - start >= sizeof(number)) return -1;
        memcpy(number, doc->source + start, end - start);
        number[end - start] = '\0';
        errno = 0;
        long long value = strtoll(number, &tail, 10);
        if (tail == number || *tail || errno || value < -9007199254740991LL ||
            value > 9007199254740991LL) return -1;
    }
    if (end - start >= capacity) return -1;
    memcpy(out, doc->source + start, end - start);
    out[end - start] = '\0';
    return 0;
}

/* Treat this argument as a short device name, never a full voice command.
 * Accept ASCII names and common CJK characters used by Mi Home. */
static int device_name(const char *text) {
    const unsigned char *p = (const unsigned char *)text;
    if (!*p || *p == ' ') return 0;
    while (*p) {
        if ((*p >= '0' && *p <= '9') || (*p >= 'A' && *p <= 'Z') ||
            (*p >= 'a' && *p <= 'z') || *p == '-' || *p == '_' || (*p == ' ' && p[1])) {
            ++p;
            continue;
        }
        if (*p < 0xe3 || *p > 0xef || (p[1] & 0xc0) != 0x80 || (p[2] & 0xc0) != 0x80) return 0;
        unsigned cp = ((unsigned)(p[0] & 15) << 12) | ((unsigned)(p[1] & 63) << 6) | (p[2] & 63);
        if (!((cp >= 0x3400 && cp <= 0x9fff) || (cp >= 0xf900 && cp <= 0xfaff))) return 0;
        p += 3;
    }
    static const char *const clauses[] = {"然后", "同时", "并且", "以及", "顺便", "或者",
                                          "打开", "关闭", "再把", "再开", "再关"};
    for (size_t i = 0; i < sizeof(clauses) / sizeof(clauses[0]); ++i)
        if (strstr(text, clauses[i])) return 0;
    return 1;
}

static int read_celsius(const xz_json_doc *doc, int arguments, char out[XZ_HOME_VALUE_CAP]) {
    int v = xz_json_object_get(doc, arguments, "value");
    if (v < 0 || doc->tokens[v].type != XZ_JSON_PRIMITIVE) return -1;
    const char *s = doc->source + doc->tokens[v].start;
    size_t n = doc->tokens[v].end - doc->tokens[v].start, i = 0;
    if (!n || n >= XZ_HOME_VALUE_CAP) return -1;
    if (s[i] == '-') ++i;
    size_t start = i;
    while (i < n && s[i] >= '0' && s[i] <= '9') ++i;
    if (i == start || i-start > 4 || (i-start > 1 && s[start] == '0')) return -1;
    if (i < n) {
        if (s[i++] != '.') return -1;
        start = i;
        while (i < n && s[i] >= '0' && s[i] <= '9') ++i;
        if (i == start || i-start > 3) return -1;
    }
    if (i != n) return -1;
    memcpy(out, s, n);
    out[n] = '\0';
    return 0;
}

static int decode_action(const xz_json_doc *doc, int arguments, const xz_home_mcp *state, char device[97],
                         char action[24], char value_text[XZ_HOME_VALUE_CAP]) {
    int device_capabilities = state->device_capabilities;
    if (xz_json_get_string(doc, arguments, "device", device, 97) ||
        xz_json_get_string(doc, arguments, "action", action, 24) ||
        !device_name(device)) return -1;
    if (strcmp(action, "scene")) (void)normalize_device(device);
    value_text[0] = '\0';
    if (!strcmp(action, "query_manual"))
        return state->mixed_home && xz_json_object_get(doc, arguments, "value") < 0 ? 0 : -1;
    if (!strcmp(action, "query_humidity") || !strcmp(action, "query_climate"))
        return state->climate_queries && xz_json_object_get(doc, arguments, "value") < 0 ? 0 : -1;
    static const char *const no_value[] = {"on", "off", "scene", "flush", "native", "manual", "raise", "lower", "stop",
        "fresh_air_on", "fresh_air_off", "inventory", "query_temperature", "query_target_temperature", "query_status"};
    for (size_t i = 0; i < sizeof(no_value) / sizeof(no_value[0]); i++)
        if (!strcmp(action, no_value[i])) return 0;
    if (!strcmp(action, "comfort")) {
        if (!device_capabilities || !ends_with(device, "空调") ||
            xz_json_object_get(doc, arguments, "value") >= 0 ||
            xz_json_get_string(doc, arguments, "mode", value_text, XZ_HOME_VALUE_CAP)) return -1;
        return strcmp(value_text, "heat") && strcmp(value_text, "cool") ? -1 : 0;
    }
    if (!strcmp(action, "mode") || !strcmp(action, "light_mode") || !strcmp(action, "light_color")) {
        const char *field = !strcmp(action, "light_color") ? "color" : "mode";
        if ((!device_capabilities && !preset_applies(action, device)) ||
            xz_json_get_string(doc, arguments, field, value_text, XZ_HOME_VALUE_CAP))
            return -1;
        for (size_t i = 0; i < sizeof(presets) / sizeof(presets[0]); ++i)
            if (!strcmp(action, presets[i].action) && !strcmp(value_text, presets[i].value)) return 0;
        return -1;
    }
    if (device_capabilities && !strcmp(action, "temperature"))
        return read_celsius(doc, arguments, value_text);
    int value;
    if (xz_json_get_int(doc, arguments, "value", &value)) return -1;
    if ((!strcmp(action, "brightness") && value >= 1 && value <= 100) ||
        (device_capabilities && (!strcmp(action, "open_to") || !strcmp(action, "close_to")) && value >= 0 && value <= 100) ||
        (!strcmp(action, "temperature") && value >= 0 && value <= 100)) {
        snprintf(value_text, XZ_HOME_VALUE_CAP, "%d", value);
        return 0;
    }
    return -1;
}

/* Only a deployed regular script whose header declares this interface can be
 * selected. Pin the checked inode through exec to avoid an upload race. */
static int decode_batch(const xz_json_doc *doc, int array, const xz_home_mcp *state, char out[XZ_HOME_VALUE_CAP]) {
    if (doc->tokens[array].type != XZ_JSON_ARRAY) return -1;
    int count = 0;
    size_t used = 0;
    for (int i = doc->tokens[array].first_child; i >= 0; i = doc->tokens[i].next_sibling) {
        char dev[97], act[24], value[XZ_HOME_VALUE_CAP];
        if (++count > XZ_HOME_BATCH_MAX || decode_action(doc, i, state, dev, act, value) ||
            !strcmp(act, "inventory")) return -1;
        int native = !strcmp(act, "native");
        int custom = !strcmp(act, "manual") || !strcmp(act, "query_manual");
        if ((!state->mixed_home && (native || custom || !strcmp(act, "scene") || !strcmp(act, "flush") ||
            strstr(dev, "门禁") || strstr(dev, "门锁") || strstr(dev, "道闸") ||
            strstr(dev, "闸机") || ends_with(dev, "门")))) return -1;
        if (native || custom) {
            if (xz_json_get_string(doc, i, "phrase", value, 97) || !*value || strpbrk(value, "\r\n\t")) return -1;
            strcpy(dev, native ? "当前房间" : "MCP通道词");
        }
        int n = snprintf(out + used, XZ_HOME_VALUE_CAP - used, "%s\t%s\t%s\n", act, dev, value);
        if (n < 0 || (size_t)n >= XZ_HOME_VALUE_CAP - used) return -1;
        used += (size_t)n;
    }
    if (count < 2) return -1;
    out[used - 1] = '\0';
    return 0;
}

static int open_script(const char *name, char head[1026]) {
    if (!name) return -1;
    size_t n = strlen(name);
    if (n < 4 || n > 80 || name[0] == '.' || strcmp(name + n - 3, ".sh") ||
        strspn(name, "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789._-") != n)
        return -1;
    char path[sizeof(XZ_HOME_MCP_APPS) + 81];
    snprintf(path, sizeof(path), "%s/%s", XZ_HOME_MCP_APPS, name);
    int fd = open(path, O_RDONLY | O_NOFOLLOW | O_NONBLOCK);
    if (fd < 0) return -1;
    struct stat st;
    if (!fstat(fd, &st) && S_ISREG(st.st_mode)) {
        ssize_t rd = pread(fd, head, 1024, 0);
        if (rd > 0 && !memchr(head, '\0', (size_t)rd)) {
            head[rd] = '\0';
            return fd;
        }
    }
    close(fd);
    return -1;
}

static int open_provider(const char *name, char head[1026]) {
    int fd = open_script(name, head);
    if (fd < 0 || strstr(head, "\n# LX06-HOME-MCP: 1\n")) return fd;
    close(fd);
    return -1;
}

static xz_mcp_provider *find_tool(xz_home_mcp *state, const char *tool) {
    for (unsigned i = 0; i < state->provider_count; i++)
        if (!strcmp(state->providers[i].tool, tool)) return &state->providers[i];
    return NULL;
}

static void configure_home_provider(xz_home_mcp *state, const char *provider, const char *head) {
    state->provider = provider;
    state->device_capabilities = strstr(head, "\n# LX06-HOME-MCP-CAPABILITIES: 1\n") != NULL;
    state->climate_queries = strstr(head, "\n# LX06-HOME-MCP-CLIMATE-QUERIES: 1\n") != NULL;
    state->require_ack = strstr(head, "\n# LX06-HOME-MCP-ACK: 1\n") != NULL;
    state->parallel_ack = state->require_ack &&
        strstr(head, "\n# LX06-HOME-MCP-PARALLEL-ACK: 1\n") != NULL;
    state->native_context = strstr(head, "\n# LX06-HOME-MCP-NATIVE-CONTEXT: 1\n") != NULL;
    state->mixed_home = strstr(head, "\n# LX06-HOME-MCP-MIXED: 1\n") != NULL;
    state->mixed_original = state->mixed_home &&
        strstr(head, "\n# LX06-HOME-MCP-MIXED-ORIGINAL: 1\n") != NULL;
    state->ordered_hvac = state->mixed_original &&
        strstr(head, "\n# LX06-HOME-MCP-ORDERED-HVAC: 1\n") != NULL;
    if (strstr(head, HOME_VOLUME_DECL) && !find_tool(state, VOLUME_TOOL) &&
        state->provider_count < sizeof(state->providers) / sizeof(state->providers[0])) {
        xz_mcp_provider *entry = &state->providers[state->provider_count++];
        strcpy(entry->script, provider);
        strcpy(entry->tool, VOLUME_TOOL);
    }
}

void xz_home_mcp_configure(xz_home_mcp *state, const char *provider) {
    char head[1026];
    int fd = open_provider(provider, head);
    if (fd < 0) return;
    close(fd);
    configure_home_provider(state, provider, head);
}

static char *stock_reply_env(const char *head) {
    return strstr(head, "\n# LX06-MCP-XIAOAI-REPLY: native\n")
        ? "LX06_MCP_XIAOAI_REPLY=1" : "LX06_MCP_XIAOAI_REPLY=0";
}

static int provider_tool(const char *head, char tool[48]) {
    static const char prefix[] = "\n# LX06-MCP-TOOL: ";
    if (strstr(head, "\n# LX06-HOME-MCP: 1\n")) {
        strcpy(tool, HOME_TOOL);
        return 0;
    }
    if (strstr(head, "\n# LX06-MUSIC-MCP: 1\n")) {
        strcpy(tool, MUSIC_TOOL);
        return 0;
    }
    const char *start = strstr(head, prefix);
    if (!start) return -1;
    start += sizeof(prefix) - 1;
    const char *end = strchr(start, '\n');
    if (!end || end - start > 46 || *start < 'a' || *start > 'z') return -1;
    size_t n = (size_t)(end - start);
    if (strspn(start, "abcdefghijklmnopqrstuvwxyz0123456789_.") != n) return -1;
    memcpy(tool, start, n);
    tool[n] = '\0';
    return !strcmp(tool, HOME_TOOL) || !strcmp(tool, QUERY_TOOL) ||
           !strcmp(tool, MUSIC_TOOL) || !strcmp(tool, VOLUME_TOOL) ? -1 : 0;
}

static void provider_description(const char *head, char description[161]) {
    static const char prefix[] = "\n# LX06-MCP-DESCRIPTION: ";
    const char *start = strstr(head, prefix);
    if (!start) return;
    start += sizeof(prefix) - 1;
    const char *end = strchr(start, '\n');
    if (!end || end - start > 160) return;
    for (const unsigned char *p = (const unsigned char *)start; p < (const unsigned char *)end; p++)
        if (*p < 32 || *p == 127) return;
    memcpy(description, start, (size_t)(end - start));
    description[end - start] = '\0';
}

void xz_local_mcp_configure(xz_home_mcp *state, const char *rows) {
    if (!rows || strlen(rows) > 2048) return;
    char wrapped[2060];
    int length = snprintf(wrapped, sizeof(wrapped), "{\"rows\":%s}", rows);
    xz_json_doc doc;
    if (length < 0 || (size_t)length >= sizeof(wrapped) ||
        xz_json_parse(&doc, wrapped, (size_t)length)) return;
    int array = xz_json_object_get(&doc, doc.root, "rows");
    if (array < 0 || doc.tokens[array].type != XZ_JSON_ARRAY) return;
    int row = doc.tokens[array].first_child;
    for (unsigned i = 0; row >= 0 && i < XZ_MCP_MAX_PROVIDERS; i++, row = doc.tokens[row].next_sibling) {
        char script[81], tool[48], head[1026];
        int fields = xz_json_object_get(&doc, row, "fields");
        if (xz_json_get_string(&doc, fields, "script", script, sizeof(script))) continue;
        int fd = open_script(script, head);
        if (fd < 0) continue;
        close(fd);
        if (provider_tool(head, tool)) continue;
        if (!strcmp(tool, HOME_TOOL)) {
            if (!state->provider) {
                strcpy(state->selected_home, script);
                configure_home_provider(state, state->selected_home, head);
            }
        } else if (!find_tool(state, tool)) {
            xz_mcp_provider *entry = &state->providers[state->provider_count++];
            strcpy(entry->script, script);
            strcpy(entry->tool, tool);
            provider_description(head, entry->description);
            static const char marker[] = "\n# LX06-MCP-CHANNEL-WORDS: ";
            const char *words = strstr(head, marker);
            if (words) {
                words += sizeof(marker) - 1;
                const char *end = strchr(words, '\n');
                size_t length = end ? (size_t)(end - words) : sizeof(entry->channel_words);
                if (length < sizeof(entry->channel_words)) {
                    memcpy(entry->channel_words, words, length);
                    entry->channel_words[length] = 0;
                }
            }
        }
    }
}

int xz_local_mcp_enabled(const xz_home_mcp *state) {
    return state->provider || state->provider_count;
}

static size_t read_provider_settings(const char *provider, char *file, size_t capacity) {
    char path[256];
    int n = snprintf(path, sizeof(path), "%s/%s.json", XZ_HOME_MCP_SETTINGS, provider);
    if (n < 0 || (size_t)n >= sizeof(path)) return 0;
    int fd = open(path, O_RDONLY | O_CLOEXEC | O_NOFOLLOW | O_NONBLOCK);
    if (fd < 0) return 0;
    struct stat st;
    size_t count = 0;
    if (!fstat(fd, &st) && S_ISREG(st.st_mode) && st.st_uid == geteuid() && !(st.st_mode & 0022) &&
        st.st_size > 0 && st.st_size < (off_t)capacity) {
        while (count < (size_t)st.st_size) {
            ssize_t got = read(fd, file + count, (size_t)st.st_size - count);
            if (got < 0 && errno == EINTR) continue;
            if (got <= 0) break;
            count += (size_t)got;
        }
    }
    close(fd);
    return count;
}

/* Return -1 for older tool scripts without channel settings. Otherwise the
 * stored list fully replaces the default, including an explicitly empty list. */
static int channel_match(const xz_mcp_provider *entry, const char *utterance) {
    if (!entry->channel_words[0]) return -1;
    char raw[8193], rules[sizeof(entry->channel_words)], text[512];
    if (!utterance[0] || strlen(utterance) >= sizeof(text)) return 0;
    size_t bytes = read_provider_settings(entry->script, raw, sizeof(raw));
    xz_json_doc doc;
    if (bytes && !xz_json_parse(&doc, raw, bytes) &&
        xz_json_object_get(&doc, doc.root, "mcp_channel_words") >= 0) {
        if (xz_json_get_string(&doc, doc.root, "mcp_channel_words", rules, sizeof(rules))) return 0;
    } else strcpy(rules, entry->channel_words);
    while (*utterance == ' ' || *utterance == '\t') ++utterance;
    strcpy(text, utterance);
    static const char *const punctuation[] = {"。", "？", "！", "，", "、", " ", "?", "!", ".", ","};
    size_t length = strlen(text);
    int trimmed;
    do {
        trimmed = 0;
        for (size_t i = 0; i < sizeof(punctuation) / sizeof(*punctuation); ++i) {
            size_t n = strlen(punctuation[i]);
            if (n <= length && !strcmp(text + length - n, punctuation[i])) {
                length -= n;
                text[length] = 0;
                trimmed = 1;
                break;
            }
        }
    } while (trimmed);
    if (!length) return 0;
    char *cn;
    while ((cn = strstr(rules, "，"))) {
        *cn = ',';
        memmove(cn + 1, cn + 3, strlen(cn + 3) + 1);
    }
    char *save;
    for (char *rule = strtok_r(rules, ",", &save); rule; rule = strtok_r(NULL, ",", &save)) {
        while (*rule == ' ' || *rule == '\t') ++rule;
        size_t n = strlen(rule);
        while (n && (rule[n - 1] == ' ' || rule[n - 1] == '\t')) rule[--n] = 0;
        if (!n) continue;
        if (*rule == '^' && rule[n - 1] == '$') {
            regex_t expression;
            if (regcomp(&expression, rule, REG_EXTENDED | REG_NOSUB)) continue;
            int match = !regexec(&expression, text, 0, NULL, 0);
            regfree(&expression);
            if (match) return 1;
        } else if (xz_text_is_phrase(text, rule)) return 1;
    }
    return 0;
}

/* The gateway learns the user-selected query phrases with the tool list.
 * The provider checks the actual turn against live settings again on use. */
static int home_dialogue_clause(const char *command) {
    if (starts_with(command, "请帮我")) command += strlen("请帮我");
    else if (starts_with(command, "帮我") || starts_with(command, "给我")) command += strlen("给我");
    return (strstr(command, "天气") && (starts_with(command, "查") || strstr(command, "怎么样") ||
            strstr(command, "如何") || ends_with(command, "天气预报"))) ||
           ((starts_with(command, "讲") || starts_with(command, "说") || starts_with(command, "来")) &&
            (ends_with(command, "笑话") || ends_with(command, "故事"))) ||
           !strcmp(command, "现在几点") || !strcmp(command, "今天星期几") ||
           !strcmp(command, "今天周几") || !strcmp(command, "今天几号");
}

static int configured_query_names(const char *provider, char *out, size_t capacity, const char *utterance) {
    char file[8193], rows[2060] = "{\"rows\":";
    size_t count = read_provider_settings(provider, file, sizeof(file));
    xz_json_doc doc;
    const size_t prefix = sizeof("{\"rows\":") - 1;
    if (!count || xz_json_parse(&doc, file, count) ||
        xz_json_get_string(&doc, doc.root, "manual_devices", rows + prefix, sizeof(rows) - prefix - 1)) return 0;
    strcat(rows, "}");
    if (xz_json_parse(&doc, rows, strlen(rows))) return 0;
    int array = xz_json_object_get(&doc, doc.root, "rows");
    if (array < 0 || doc.tokens[array].type != XZ_JSON_ARRAY) return 0;
    size_t used = 0;
    for (int row = doc.tokens[array].first_child; row >= 0; row = doc.tokens[row].next_sibling) {
        int fields = xz_json_object_get(&doc, row, "fields");
        char target[24], name[193];
        if (xz_json_get_string(&doc, fields, "target", target, sizeof(target)) ||
            (strcmp(target, "native_query") && strcmp(target, "native")) ||
            xz_json_get_string(&doc, fields, "name", name, sizeof(name))) continue;
        for (char *alias = name; alias; ) {
            char *next = strstr(alias, "，");
            char *ascii = strchr(alias, ',');
            if (ascii && (!next || ascii < next)) next = ascii;
            if (next) { size_t width = *next == ',' ? 1 : 3; *next = '\0'; next += width; }
            if (!*alias || (!strcmp(target, "native") && !home_dialogue_clause(alias))) {
                alias = next;
                continue;
            }
            if (utterance) {
                if (xz_text_is_phrase(utterance, alias)) return 1;
            } else {
                const char *separator = used ? "；" : "";
                int n = snprintf(out + used, capacity - used, "%s%s", separator, alias);
                if (n < 0 || (size_t)n >= capacity - used) { out[used] = '\0'; return 0; }
                used += (size_t)n;
            }
            alias = next;
        }
    }
    return 0;
}

typedef struct {
    const char *name;
    size_t start, end;
} mcp_tool_span;

static int list_tools(xz_home_mcp *state, xz_ws *ws, const char *session, const char *id,
                      const char *cursor) {
    char result[MCP_TOOL_LIST_CAP];
    mcp_tool_span tools[XZ_MCP_MAX_PROVIDERS + 3];
    unsigned count = 0;
    static const char prefix[] = "{\"tools\":[";
    memcpy(result, prefix, sizeof(prefix));
    size_t used = sizeof(prefix) - 1;
    int n;
    if (state->provider) {
        char configured[385] = "", aliases[sizeof(configured) * 4 + 3] = "", hint[420] = "";
        if (state->mixed_home) {
            configured_query_names(state->provider, configured, sizeof(configured), NULL);
            if (*configured && !xz_protocol_quote(aliases, sizeof(aliases), configured)) {
                aliases[strlen(aliases) - 1] = '\0';
                strcpy(hint, "用户已设置的小爱查询使用 self.smart_home.query_xiaoai，等待结果后播报。");
            }
        }
        const char *instruction = state->mixed_home ?
            "操作时自然简短接话并立即调用一次，受理后不用再播报。查询时等待设备读数再回答。组合指令的绑定脚本用 manual，保留原话分句到 phrase；普通相对调节或情景可用 native 加原话分句；明确查询通道词用 query_manual。问音箱所在房间用 inventory。" :
            state->require_ack ?
            "用你自己的声音自然地简短接话，说明正准备做什么，不要提前说完成。开始播报时就调用一次，无需等接话播完；收到实际回执后再回复。" :
            "立即调用一次，收到回执后再简短回复。";
        const char *climate = state->climate_queries ?
            "查湿度用 query_humidity，同时查温度和湿度用 query_climate，设备名填温湿度计或房间名。" : "";
        if (state->mixed_home) strncat(hint, "天气等一般问题未匹配上述通道时，按普通对话处理。", sizeof(hint) - strlen(hint) - 1);
        strncat(hint, climate, sizeof(hint) - strlen(hint) - 1);
        char optional[96];
        snprintf(optional, sizeof(optional), "%s%s",
                 state->climate_queries ? ",\"query_humidity\",\"query_climate\"" : "",
                 state->mixed_home ? ",\"query_manual\",\"inventory\"" : "");
        size_t start = used;
        n = snprintf(result + used, sizeof(result) - used, home_tool, instruction, hint, optional);
        if (n < 0 || (size_t)n >= sizeof(result) - used) goto catalogue_overflow;
        used += (size_t)n;
        tools[count++] = (mcp_tool_span){HOME_TOOL, start, used};
        if (*aliases) {
            start = used + 1;
            n = snprintf(result + used, sizeof(result) - used,
                ",{\"name\":\"" QUERY_TOOL "\",\"description\":\"用小爱查询以下已配置的问题：%s。"
                "听到匹配的问题就调用一次，按返回结果用自己的声音回答。\","
                "\"inputSchema\":{\"type\":\"object\",\"properties\":{},\"additionalProperties\":false}}", aliases + 1);
            if (n < 0 || (size_t)n >= sizeof(result) - used) goto catalogue_overflow;
            used += (size_t)n;
            tools[count++] = (mcp_tool_span){QUERY_TOOL, start, used};
        }
    }
    for (unsigned i = 0; i < state->provider_count; i++) {
        const xz_mcp_provider *entry = &state->providers[i];
        const char *tool = entry->tool;
        if (used + 3 >= sizeof(result)) goto catalogue_overflow;
        if (i || state->provider) result[used++] = ',';
        size_t start = used;
        if (!strcmp(tool, MUSIC_TOOL)) n = snprintf(result + used, sizeof(result) - used, "%s", music_tool);
        else if (!strcmp(tool, VOLUME_TOOL)) n = snprintf(result + used, sizeof(result) - used, "%s", volume_tool);
        else {
            char description[970];
            if (xz_protocol_quote(description, sizeof(description),
                                  !strcmp(tool, NEWS_TOOL) && *entry->channel_words ?
                                  "热点新闻、今日新闻、头条和实时资讯请调用本机搜索并播报结果。也用于天气、时间、万年历和资料查询。听到读取结果时获取本轮已查结果。query 填用户原话。" :
                                  entry->description[0] ? entry->description : tool)) goto catalogue_overflow;
            n = snprintf(result + used, sizeof(result) - used,
                         "{\"name\":\"%s\",\"description\":%s,"
                         "\"inputSchema\":{\"type\":\"object\",\"required\":[%s],"
                         "\"properties\":{\"query\":{\"type\":\"string\"}}}}", tool, description,
                         !strcmp(tool, WEATHER_TOOL) ? "" : "\"query\"");
        }
        if (n < 0 || (size_t)n >= sizeof(result) - used) goto catalogue_overflow;
        used += (size_t)n;
        tools[count++] = (mcp_tool_span){tool, start, used};
    }
    if (cursor) {
        unsigned first = 0;
        if (*cursor) {
            while (first < count && strcmp(cursor, tools[first].name)) ++first;
            if (first == count)
                return send_result(ws, session, id, "error", "{\"code\":-32602,\"message\":\"Invalid cursor\"}");
        }
        unsigned next = first;
        size_t start = count ? tools[first].start : sizeof(prefix) - 1;
        while (next < count && tools[next].end - start <= MCP_PAGE_TOOLS_BYTES) ++next;
        if (next == first && count) goto catalogue_overflow;
        size_t bytes = count ? tools[next - 1].end - start : 0;
        used = sizeof(prefix) - 1;
        memmove(result + used, result + start, bytes);
        used += bytes;
        n = snprintf(result + used, sizeof(result) - used,
                     "],\"ttlMs\":60000,\"cacheScope\":\"private\"%s%s%s}",
                     next < count ? ",\"nextCursor\":\"" : "",
                     next < count ? tools[next].name : "",
                     next < count ? "\"" : "");
        if (n < 0 || (size_t)n >= sizeof(result) - used) goto catalogue_overflow;
        int result_rc = send_result(ws, session, id, "result", result);
        if (!result_rc) {
            ++state->catalog_pages; state->more_pages = next < count;
            for (unsigned j=first;j<next;++j)
                if (!strcmp(tools[j].name,NEWS_TOOL)) state->news_page=state->catalog_pages;
        }
        return result_rc;
    }
    if (used + 3 > sizeof(result)) goto catalogue_overflow;
    memcpy(result + used, "]}", 3);
    int result_rc=send_result(ws,session,id,"result",result);
    if (!result_rc) {
        ++state->catalog_pages; state->more_pages=0;
        if (find_tool(state,NEWS_TOOL)) state->news_page=state->catalog_pages;
    }
    return result_rc;
catalogue_overflow:
    return send_result(ws, session, id, "error",
                       "{\"code\":-32603,\"message\":\"本机工具目录超过长度限制\"}");
}

/* Providers run outside the audio loop. The parent polls one nonblocking
 * result pipe and owns the worker's process group until the job completes. */
static pid_t start_worker(int socket_fd, const int gate[2], int *output,
                          char *const argv[], char *const env[]) {
    int fds[2];
    if (pipe(fds)) return -1;
    pid_t parent = getpid();
    pid_t pid = -1;
    if (!fcntl(fds[0], F_SETFL, O_NONBLOCK) && !fcntl(fds[0], F_SETFD, FD_CLOEXEC))
        pid = fork();
    if (!pid) {
        if (prctl(PR_SET_PDEATHSIG, SIGKILL) || getppid() != parent) _exit(127);
        (void)setpgid(0, 0);
        close(fds[0]);
        close(socket_fd);
        if (dup2(fds[1], STDOUT_FILENO) < 0) _exit(127);
        if (fds[1] != STDOUT_FILENO) close(fds[1]);
        if (gate) {
            close(gate[0]);
            if (dup2(gate[1], STDIN_FILENO) < 0) _exit(127);
            if (gate[1] != STDIN_FILENO) close(gate[1]);
        }
        if (env) execve("/bin/sh", argv, env);
        else execv("/bin/sh", argv);
        _exit(127);
    }
    close(fds[1]);
    if (pid < 0) {
        close(fds[0]);
        return -1;
    }
    (void)setpgid(pid, pid);
    *output = fds[0];
    return pid;
}

static int start_local(xz_mcp_provider *entry, int socket_fd, const char *action,
                       const char *query, const char *id, uint64_t now) {
    char head[1026] = "", tool[48], path[32];
    int volume = !strcmp(entry->tool, VOLUME_TOOL);
    int script = open_script(entry->script, head);
    if (script < 0) return -1;
    int music = !strcmp(entry->tool, MUSIC_TOOL);
    int play = music && !strcmp(action, "play");
    int early = play && strstr(head, "\n# LX06-MUSIC-MCP-ASYNC: 1\n");
    int final = play && strstr(head, "\n# LX06-MUSIC-MCP-FINAL: 1\n");
    int local_feedback = final && strstr(head, "\n# LX06-MUSIC-MCP-LOCAL-VOICE: 1\n");
    int progress = local_feedback && strstr(head, "\n# LX06-MUSIC-MCP-PROGRESS: 1\n");
    int skip_title = music && (!strcmp(action, "next") || !strcmp(action, "previous")) &&
                     strstr(head, "\n# LX06-MUSIC-MCP-SKIP-TITLE: 1\n");
    if (play && !*id && !early) {
        close(script);
        return -1;
    }
    if (provider_tool(head, tool) ||
        (volume ? strcmp(tool, HOME_TOOL) || !strstr(head, HOME_VOLUME_DECL) : strcmp(entry->tool, tool))) {
        close(script);
        return -1;
    }
    snprintf(path, sizeof(path), "/proc/self/fd/%d", script);
    char *const argv[] = {"sh", path, volume ? "--home-mcp-volume" : music ? "--music-mcp" : "--mcp-tool",
                          (char *)(music || volume ? action : tool), (char *)query, NULL};
    static char *const weather_days[] = {
        "LX06_WEATHER_DAY=today", "LX06_WEATHER_DAY=tomorrow", "LX06_WEATHER_DAY=day_after"
    };
    char *const env[] = {"PATH=/usr/bin:/bin", "LD_LIBRARY_PATH=/usr/lib",
                         "LX06_MCP_SESSION=1", stock_reply_env(head),
                         final ? "LX06_MCP_MUSIC_FINAL=1" : "LX06_MCP_MUSIC_FINAL=0",
                         local_feedback ? "LX06_MCP_MUSIC_VOICE=1" : "LX06_MCP_MUSIC_VOICE=0",
                         progress ? "LX06_MCP_MUSIC_PROGRESS=1" : "LX06_MCP_MUSIC_PROGRESS=0",
                         skip_title ? "LX06_MCP_SKIP_TITLE=1" : "LX06_MCP_SKIP_TITLE=0",
                         !strcmp(entry->tool, WEATHER_TOOL) && entry->weather_day >= 0
                             ? weather_days[entry->weather_day] : NULL, NULL};
    pid_t pid = start_worker(socket_fd, NULL, &entry->fd, argv, env);
    close(script);
    if (pid < 0) return -1;
    entry->pid = pid;
    unsigned timeout = volume ? 4000 : !strcmp(entry->tool, WEATHER_TOOL) ? 17000 : 12000;
    if (music && !strcmp(action, "play")) timeout = progress ? 65000 : 36000;
    if (music && (!strcmp(action, "next") || !strcmp(action, "previous") || !strcmp(action, "replay")))
        timeout = 22000;
    entry->deadline = now + timeout;
    entry->used = 0;
    entry->handoff = play || (music && (!strcmp(action, "next") ||
                                        !strcmp(action, "previous") || !strcmp(action, "mode")));
    entry->early_reply = early && !final;
    entry->local_music_feedback = local_feedback;
    entry->music_progress_enabled = progress;
    entry->music_progress_replied = 0;
    entry->music_progress_text[0] = 0;
    entry->skip_title_enabled = skip_title;
    entry->skip_title_sent = 0;
    entry->skip_title[0] = '\0';
    entry->voice_request = music && !*id;
    snprintf(entry->command, sizeof(entry->command), "%s", action);
    entry->completed_at = 0;
    entry->joined_count = 0;
    entry->retried_music_query = 0;
    entry->music_retry_query[0] = '\0';
    strcpy(entry->id, id);
    return 0;
}

static const char *music_title_end(const char *text)
{
    const unsigned char *next = (const unsigned char *)text + 1;
    while ((*next & 0xc0) == 0x80) ++next;
    return (const char *)next;
}

/* Let the assistant repair a single misheard character in the same artist's
 * title. Only the original catalog's confirmed miss permits a second search. */
static void remember_music_correction(xz_mcp_provider *entry, const char *heard, const char *suggested)
{
    if (entry->retried_music_query || *entry->music_retry_query || starts_with(heard, "@lx06:")) return;
    if (starts_with(suggested, "播放")) suggested += strlen("播放");
    while (*suggested == ' ') ++suggested;
    const char *heard_title = strstr(heard, "的");
    const char *suggested_title = strstr(suggested, "的");
    if (!heard_title || heard_title == heard || !suggested_title ||
        heard_title - heard != suggested_title - suggested ||
        memcmp(heard, suggested, (size_t)(heard_title - heard))) return;
    heard_title += strlen("的");
    suggested_title += strlen("的");
    size_t title_length = strlen(suggested_title);
    if (starts_with(suggested_title, "《") && ends_with(suggested_title, "》")) {
        size_t brackets = strlen("《》");
        if (title_length <= brackets) return;
        suggested_title += strlen("《");
        title_length -= brackets;
    }
    unsigned different = 0, same = 0;
    const char *end = suggested_title + title_length;
    for (const char *a = heard_title, *b = suggested_title;;) {
        if (!*a || b == end) {
            if (*a || b != end || different != 1) return;
            if (!same && (a - heard_title != 3 || title_length != 3 ||
                          (unsigned char)heard_title[0] < 0xe4 || (unsigned char)heard_title[0] > 0xe9 ||
                          (unsigned char)suggested_title[0] < 0xe4 || (unsigned char)suggested_title[0] > 0xe9))
                return;
            break;
        }
        const char *ax = music_title_end(a), *bx = music_title_end(b);
        if (bx > end) return;
        if (ax - a != bx - b || memcmp(a, b, (size_t)(ax - a))) {
            if (++different > 1) return;
        } else {
            ++same;
        }
        a = ax;
        b = bx;
    }
    size_t prefix = (size_t)(heard_title - heard);
    if (prefix + title_length < sizeof(entry->music_retry_query)) {
        memcpy(entry->music_retry_query, heard, prefix);
        memcpy(entry->music_retry_query + prefix, suggested_title, title_length);
        entry->music_retry_query[prefix + title_length] = '\0';
    }
}

#include "music_channels.inc"

static int music_shuffle_word(const char *word) {
    return !strcmp(word, "shuffle") || !strcmp(word, "随机播放") ||
        !strcmp(word, "随机播放歌曲") || !strcmp(word, "随机歌曲") || !strcmp(word, "随机听歌") ||
        !strcmp(word, "打乱播放") || !strcmp(word, "打乱歌单") || !strcmp(word, "切换到随机播放");
}

lx06_music_reply_status xz_home_mcp_music_reply(const xz_home_mcp *state, uint64_t now) {
    for (unsigned i = 0; i < state->provider_count; ++i) {
        const xz_mcp_provider *entry = &state->providers[i];
        if (strcmp(entry->tool, MUSIC_TOOL)) continue;
        if (entry->local_music_feedback &&
            (entry->pid || (entry->completed_at && now - entry->completed_at <= 30000)))
            return LX06_MUSIC_REPLY_LOCAL;
        if (!entry->voice_request || entry->early_reply || strcmp(entry->command, "play")) break;
        if (entry->pid) return LX06_MUSIC_REPLY_PENDING;
        if (entry->completed_at && now - entry->completed_at <= 30000)
            return entry->accepted ? LX06_MUSIC_REPLY_STARTED : LX06_MUSIC_REPLY_FAILED;
        break;
    }
    return LX06_MUSIC_REPLY_UNRELATED;
}

void xz_local_music_voice(xz_home_mcp *state, xz_ws *ws, const char *text, uint64_t now) {
    xz_mcp_provider *entry = find_tool(state, MUSIC_TOOL);
    if (!entry) return;
    state->music_voice_query[0] = '\0';
    state->music_progress[0] = '\0';
    state->music_progress_spoken = 0;
    entry->voice_request = 0;
    if (entry->pid) return;
    entry->local_music_feedback = 0;
    static const char *const fillers[] = {"嗯，", "嗯,", "哦，", "哦,"};
    for (size_t i = 0; i < sizeof(fillers) / sizeof(fillers[0]); i++) {
        if (!starts_with(text, fillers[i])) continue;
        text += strlen(fillers[i]);
        while (*text == ' ') text++;
        break;
    }
    static const char *const polite[] = {"请帮我", "麻烦帮我", "帮我", "给我", "请"};
    for (size_t i = 0; i < sizeof(polite) / sizeof(polite[0]); i++) {
        if (!starts_with(text, polite[i])) continue;
        text += strlen(polite[i]);
        while (*text == ' ') text++;
        break;
    }
    static const char *const mode_words[] = {
        "单曲循环", "开启单曲循环", "打开单曲循环", "这首歌单曲循环",
        "取消单曲循环", "关闭单曲循环", "退出单曲循环", "不要单曲循环",
        "顺序播放", "按顺序播放", "按歌单顺序播放", "切换到顺序播放",
        "随机播放", "打乱播放", "打乱歌单", "切换到随机播放",
    };
    const char *control = NULL;
    int configured = configured_music_request(entry->script, text, state->music_voice_query, &control);
    if (control) {
        int is_mode = !strcmp(control, "single") || !strcmp(control, "cancel");
        (void)start_local(entry, ws->fd, is_mode ? "mode" : control, is_mode ? control : "", "", now);
        return;
    }
    for (size_t i = 0; i < sizeof(mode_words) / sizeof(mode_words[0]); i++) {
        const char *word = mode_words[i];
        if (configured && lx06_music_is_configurable_control(word)) continue;
        if (!starts_with(text, word)) continue;
        const char *tail = text + strlen(word);
        if (!*tail || !strcmp(tail, "。") || !strcmp(tail, "！") || !strcmp(tail, ".") || !strcmp(tail, "!")) {
            int shuffle = music_shuffle_word(word);
            int start_shuffle = shuffle && access("/tmp/lx06-online-music/public-slot", F_OK);
            if (shuffle) {
                strcpy(state->music_voice_query, word);
                state->music_voice_at = now;
            }
            (void)start_local(entry, ws->fd, start_shuffle ? "play" : "mode", word, "", now);
            return;
        }
    }
    if (!configured) control = lx06_music_control(text);
    if (control) {
        (void)start_local(entry, ws->fd, control, "", "", now);
        return;
    }
    if (configured > 0) {
        state->music_voice_at = now;
        (void)start_local(entry, ws->fd, "play", state->music_voice_query, "", now);
        return;
    }
    if (configured < 0) return;
    static const char *const explicit[] = {"播放歌曲", "播放一首", "放一首", "放首", "来一首", "来首", "播放"};
    static const char *const scoped[] = {"我要听", "我想听", "随便播放点", "随便放点", "开点", "来点", "听"};
    int matched = 0;
    for (size_t i = 0; i < sizeof(explicit) / sizeof(explicit[0]); i++) {
        if (!starts_with(text, explicit[i])) continue;
        text += strlen(explicit[i]);
        matched = 1;
        break;
    }
    for (size_t i = 0; !matched && i < sizeof(scoped) / sizeof(scoped[0]); i++) {
        if (!starts_with(text, scoped[i])) continue;
        text += strlen(scoped[i]);
        matched = 2;
    }
    while (*text == ' ') text++;
    size_t n = strlen(text);
    char query[257];
    if (!n || n >= sizeof(query) || strpbrk(text, "\r\n\t") ||
        strstr(text, "然后") || strstr(text, "同时")) return;
    memcpy(query, text, n + 1);
    if (ends_with(query, "。") || ends_with(query, "！")) n -= strlen("。");
    else if (ends_with(query, ".") || ends_with(query, "!")) n--;
    query[n] = '\0';
    int open_listening = !strcmp(query, "随便听听") || !strcmp(query, "随便听") ||
        !strcmp(query, "随机听歌") || !strcmp(query, "抖音热曲") ||
        !strcmp(query, "抖音热歌") || !strcmp(query, "抖音热门歌曲");
    if (!matched && !open_listening) return;
    if (matched == 2 && !strstr(query, "的") && !strstr(query, "专辑") &&
        !ends_with(query, "歌") && !ends_with(query, "歌曲") && !ends_with(query, "音乐") &&
        !ends_with(query, "榜单") && !ends_with(query, "排行榜") && !open_listening) return;
    if (strstr(query, "新闻") || strstr(query, "故事") || strstr(query, "视频")) return;
    if (n) {
        memcpy(state->music_voice_query, query, n + 1);
        state->music_voice_at = now;
        (void)start_local(entry, ws->fd, "play", query, "", now);
    }
}

static void close_local(xz_mcp_provider *entry) {
    if (!entry->pid) return;
    if (kill(-entry->pid, SIGKILL)) (void)kill(entry->pid, SIGKILL);
    while (waitpid(entry->pid, NULL, 0) < 0 && errno == EINTR) {}
    close(entry->fd);
    entry->pid = 0;
}


/* A configured provider owns these spoken queries before the hosted assistant
 * can choose its own weather or calendar service. Match the user's transcript,
 * never a tool marker or a sentence generated by the assistant. */
static int contains_one(const char *text, const char *const words[]) {
    for (size_t i = 0; words[i]; ++i)
        if (strstr(text, words[i])) return 1;
    return 0;
}

/* A weather question can omit “天气”. Strip the same question phrases when
 * extracting its optional city, so a rain question can use the default. */
static const char *const weather_queries[] = {
    "天气", "天氣", "气温", "会下雨", "会不会下雨", "下不下雨",
    "下雨吗", "下雨嘛", "下雨么", "下雨了吗", "下雨了没", "下雨没有",
    "要带伞", "需要带伞", "要不要带伞", "用不用带伞", "带伞吗",
    "会下雪", "下雪吗", "冷不冷", "热不热", "几度", "多少度", NULL
};

static const char *info_intent(const char *text) {
    static const char *const other[] = {
        "放一首", "放首", "来一首", "听一首", "播放", "听歌", "故事", "闹钟", "提醒我", "定时",
        "室内", "客厅", "卧室", "空调", "家里温度", "写一", "翻译", "什么意思", NULL
    };
    static const char *const calendar[] = {
        "几点了", "几点啦", "现在几点", "现在是几点", "现在几时", "现在什么时间",
        "现在是什么时间", "现在的时间", "当前时间", "当前的时间", "现在时间", "报时",
        "万年历", "萬年曆", "农历", "阴历", "黄历", "老黄历", "节气", "宜忌", "时辰",
        "几月几", "几月初", "星期几", "礼拜几", "周几", "今天几号", "今天是几号",
        "今天多少号", "今天是什么日子", "今天的日期", "什么星座", "什么节日", NULL
    };
    if (contains_one(text, other)) return NULL;
    if (contains_one(text, weather_queries)) return WEATHER_TOOL;
    if (contains_one(text, calendar)) return TIME_TOOL;
    return NULL;
}

static size_t longest_prefix(const char *text, const char *const words[]) {
    size_t longest = 0;
    for (size_t i = 0; words[i]; ++i) {
        size_t size = strlen(words[i]);
        if (size > longest && !strncmp(text, words[i], size)) longest = size;
    }
    return longest;
}

static void weather_city(const char *text, char city[512]) {
    static const char *const words[] = {
        "天气预报", "天气怎么样", "天气怎样", "天气如何", "天气情况", "天气好不好",
        "今天天气", "今天的天气", "温度", "出门", "外面",
        "请帮我", "麻烦你", "告诉我", "帮我", "请问", "请用", "请", "给我", "查一下",
        "查一查", "查询", "查查", "查", "看一下", "看看", "播报", "预报", "想知道",
        "今天", "今日", "明天", "明日", "后天", "後天", "现在", "最近", "这几天", "未来三天", "未来几天", "未来", "三天", "怎么样", "如何",
        "多少", "是多少", "本地", "当地", "我这里", "我这儿", "默认城市", "所在地", "本机", "本地工具", "工具", "帮忙", "小智", "一下",
        "的", "吗", "呢", "呀", "啊", "吧", "？", "，", "。", "！", "?", ",", ".", "!", " ", NULL
    };
    char *out = city;
    while (*text) {
        size_t skip = longest_prefix(text, weather_queries);
        size_t filler = longest_prefix(text, words);
        if (filler > skip) skip = filler;
        if (skip) text += skip;
        else *out++ = *text++;
    }
    *out = 0;
}

const char *xz_local_info_voice(xz_home_mcp *state, xz_ws *ws, const char *text, uint64_t now) {
    if (state->info_entry || strlen(text) >= sizeof(state->channel_utterance)) return NULL;
    strcpy(state->channel_utterance, text);
    const char *legacy = info_intent(text);
    static const char *const local_queries[] = {WEATHER_TOOL, TIME_TOOL, NEWS_TOOL};
    xz_mcp_provider *entry = NULL;
    for (size_t i = 0; i < sizeof(local_queries) / sizeof(*local_queries); ++i) {
        xz_mcp_provider *candidate = find_tool(state, local_queries[i]);
        if (!candidate) continue;
        int match = channel_match(candidate, text);
        if (match > 0 && (!strcmp(candidate->tool, WEATHER_TOOL) || !strcmp(candidate->tool, NEWS_TOOL)) &&
            (strstr(text, "空调") || strstr(text, "室内") || strstr(text, "客厅") ||
             strstr(text, "卧室") || strstr(text, "家里温度") || strstr(text, "讲故事") ||
             strstr(text, "放一首") || strstr(text, "播放"))) match = 0;
        if (match > 0 || (match < 0 && legacy && !strcmp(legacy, candidate->tool))) {
            entry = candidate;
            break;
        }
    }
    if (!entry) return NULL;
    const char *tool = entry->tool;
    char city[512];
    const char *query = text;
    state->info_weather_day = -1;
    if (!strcmp(tool, WEATHER_TOOL)) {
        state->info_weather_day = 0;
        city[0] = 0;
        if (legacy && !strcmp(legacy, WEATHER_TOOL)) weather_city(text, city);
        query = city;
        if (strstr(text, "未来") || strstr(text, "这几天") || strstr(text, "三天") ||
            (strstr(text, "今天") && strstr(text, "明天"))) state->info_weather_day = -1;
        else if (strstr(text, "明天") || strstr(text, "明日")) state->info_weather_day = 1;
        else if (strstr(text, "后天") || strstr(text, "後天")) state->info_weather_day = 2;
        entry->weather_day = state->info_weather_day;
    }
    state->info_lunar = strstr(text, "农历") || strstr(text, "阴历");
    static const char *const clock_queries[] = {"几点", "现在几时", "时间", "报时", NULL};
    static const char *const calendar_topics[] = {"日期", "农历", "阴历", "宜忌", "黄历", "万年历", "时辰", "节气", NULL};
    state->info_clock_only = (!strcmp(tool, TIME_TOOL) ||
                              (!strcmp(tool, NEWS_TOOL) && legacy && !strcmp(legacy, TIME_TOOL))) &&
                             contains_one(text, clock_queries) &&
                             !contains_one(text, calendar_topics);
    state->info_latched = 1;
    state->info_entry = state->info_selected = entry;
    state->info_delivered = state->info_audio = state->info_finished = 0;
    /* The merged weather/calendar route owns this utterance from STT.
     * Its single voice request is driven by provider completion, never timeout. */
    state->info_local_voice = strcmp(tool, NEWS_TOOL) || legacy;
    state->info_wait_host = 0;
    state->news_intro = state->news_logged = state->news_retries = state->news_aborting = 0;
    state->info_deadline = now + (state->info_local_voice ? 18000 : 8000);
    state->info_prompted = state->info_skip_sentence = 0;
    state->info_expected[0] = 0;
    close_local(entry);
    entry->accepted = 0;
    state->info_message[0] = 0;
    if (start_local(entry, ws->fd, "query", query, "", now))
        strcpy(state->info_message, "本机查询工具启动失败。");
    return tool;
}

void xz_local_info_cancel(xz_home_mcp *state) {
    if (!state->info_entry) return;
    close_local(state->info_entry);
    state->info_entry = NULL;
    state->info_finished = 1;
    state->info_audio = 0;
}

static const char *const forecast_days[] = {"今天", "明天", "后天"};

static const char *forecast_row(const char *message, int day) {
    time_t when = time(NULL) + (8 * 3600) + day * 86400;
    struct tm china;
    if (!gmtime_r(&when, &china)) return NULL;
    const char *const formats[] = {"%Y-%m-%d", "%Y/%m/%d"};
    for (unsigned i = 0; i < sizeof(formats) / sizeof(*formats); ++i) {
        char date[16];
        if (!strftime(date, sizeof(date), formats[i], &china)) continue;
        const char *found = strstr(message, date);
        if (found && !strncmp(found + strlen(date), "：", strlen("："))) return found;
    }
    return NULL;
}

static void select_forecast_day(xz_home_mcp *state) {
    int day = state->info_weather_day;
    if (day <= 0) return;
    const char *row = forecast_row(state->info_message, day);
    if (!row) return;
    const char *end = strstr(row, "；");
    char selected[512];
    int bytes = end ? (int)(end - row) : (int)strlen(row);
    int length = snprintf(selected, sizeof(selected), "%s天气（%.*s）", forecast_days[day], bytes, row);
    if (length > 0 && (size_t)length < sizeof(selected)) strcpy(state->info_message, selected);
}

static void spoken_number(char out[16], unsigned value, int minutes) {
    static const char *const digit[] = {"零","一","二","三","四","五","六","七","八","九"};
    if (value < 10) snprintf(out, 16, "%s%s", minutes && value ? "零" : "", digit[value]);
    else snprintf(out, 16, "%s十%s", value >= 20 ? digit[value / 10] : "",
                  value % 10 ? digit[value % 10] : "");
}

static void short_info_answer(xz_home_mcp *state) {
    const char *message = state->info_message;
    if (!state->info_selected->accepted || strstr(message, "未能获取") || strstr(message, "暂时查不到")) {
        const char *tool = state->info_selected->tool;
        strcpy(state->info_expected, !strcmp(tool, WEATHER_TOOL) ? "暂时查不到天气" :
               !strcmp(tool, NEWS_TOOL) ? "暂时查不到结果" : "暂时查不到时间");
        return;
    }
    if (!strcmp(state->info_selected->tool, WEATHER_TOOL)) {
        int day = state->info_weather_day;
        if (day < 0) return;
        const char *row = forecast_row(message, day);
        const char *start = row ? strstr(row, "：") + strlen("：") : strstr(message, "，");
        if (!row && start) start += strlen("，");
        const char *end = start ? strstr(start, "，") : NULL;
        if (end && end - start <= 24)
            snprintf(state->info_expected, sizeof(state->info_expected), "%s%.*s",
                     forecast_days[day], (int)(end - start), start);
    } else if (state->info_clock_only) {
        const char *hour = strstr(message, "点");
        const char *end = hour ? strstr(hour, "分") : NULL;
        if (!end) return;
        const char *start = hour;
        while (start > message && start[-1] >= '0' && start[-1] <= '9') --start;
        unsigned h, m;
        if (start < hour && sscanf(start, "%2u点%2u分", &h, &m) == 2 && h < 24 && m < 60) {
            char hour_cn[16], minute_cn[16];
            spoken_number(hour_cn, h, 0);
            spoken_number(minute_cn, m, 1);
            snprintf(state->info_expected, sizeof(state->info_expected), "%s点%s%s",
                     hour_cn, m ? minute_cn : "整", m ? "分" : "");
        }
    } else if (state->info_lunar) {
        const char *lunar = strstr(message, "农历");
        const char *start = lunar ? strstr(lunar, "年") : NULL;
        if (!start) return;
        start += strlen("年");
        const char *end = strstr(start, "，");
        if (end && end - start <= 24)
            snprintf(state->info_expected, sizeof(state->info_expected), "农历%.*s", (int)(end - start), start);
    }
}

/* Some hosted replies use a built-in news provider instead of calling
 * self.news.search. Admit only an actual content match, never a date,
 * a tool marker or the generic introduction "今天的热点新闻". */
/* A cloud transcript ending in "31." has already been split by the
 * hosted TTS. Reject it before admitting that sentence's audio. Avoid
 * treating a list index or an ordinary sentence-ending dot as a decimal. */
int xz_news_bad_number(const char *facts, const char *sentence) {
    if (!sentence || *sentence=='%' || !facts || !*facts) return 0;
    for (const char *p=sentence; *p;) {
        size_t n=strspn(p,"0123456789");
        if (!n) { ++p; continue; }
        if (p[n]=='.' && n<16) {
            char prefix[20];
            memcpy(prefix,p,n+1); prefix[n+1]=0;
            const char *pos=facts;
            while ((pos=strstr(pos,prefix))) {
                if ((pos==facts || pos[-1]<'0' || pos[-1]>'9') &&
                    pos[n+1]>='0' && pos[n+1]<='9') return 1;
                ++pos;
            }
        }
        p+=n;
    }
    return 0;
}

int xz_news_matches(const xz_home_mcp *state, const char *text) {
    if (!state->info_selected || !state->info_selected->accepted ||
        state->info_local_voice || !text || *text=='%' || state->info_finished ||
        state->info_audio || state->info_wait_host==2) return 0;
    const char *facts=state->info_message;
    const char *body=strstr(facts,"\n1. ");
    if (body) facts=body+4;
    char rendered[6144];
    if ((strchr(facts,'.') || strchr(facts,'%') || strstr(facts,"％")) && !xz_news_speech(rendered,sizeof rendered,facts)) facts=rendered;
    unsigned run=0;
    unsigned need=state->info_delivered ? 4 : 6;
    char key[19];
    for (const unsigned char *q=(const unsigned char *)text; *q;) {
        if (*q>=0xe4 && *q<=0xe9 && (q[1]&0xc0)==0x80 && (q[2]&0xc0)==0x80) {
            ++run; q+=3;
            if (run>=need) {
                memcpy(key,q-3*need,3*need); key[3*need]=0;
                if (strstr(facts,key) && !strstr(key,"热点新闻") && !strstr(key,"今日新闻") &&
                    !strstr(key,"百度热搜") && !strstr(key,"热点简报") &&
                    !strstr(key,"年全国") && !strstr(key,"最新消息")) return 1;
            }
        } else {run=0;++q;}
    }
    return 0;
}

/* Start one local voice request only after both the worker and any
 * competing hosted synthesis have finished. A joined RPC owns the voice
 * path and must never be followed by another detect event. */
int xz_local_info_poll(xz_home_mcp *state, xz_ws *ws, const char *session, uint64_t now) {
    xz_mcp_provider *entry = state->info_entry;
    if (!entry || entry->pid) return 0;
    if (state->news_aborting) {
        if (now < state->info_deadline) return 0;
        xz_local_info_cancel(state);
        return -1;
    }
    if (state->info_wait_host && !state->info_delivered) {
        if (now < state->info_deadline) return 0;
        if (!state->info_local_voice && state->info_wait_host==1)
            state->info_wait_host = 0;
    }
    if (!state->info_wait_host && (state->info_local_voice || !strcmp(entry->tool, NEWS_TOOL)) &&
        !state->info_delivered && !state->info_prompted) {
        char cue[128], json[512];
        short_info_answer(state);
        /* detect accepts at most 15 characters. Pass longer facts only as
         * the result of the selected tool, never as a wake phrase. */
        size_t chars = 0;
        for (const unsigned char *c = (const unsigned char *)state->info_expected; *c; ++c)
            if ((*c & 0xc0) != 0x80) ++chars;
        if (chars && chars <= 11) snprintf(cue, sizeof(cue), "请只说：%s", state->info_expected);
        else strcpy(cue, !strcmp(entry->tool, WEATHER_TOOL) ? "请调用本机天气工具" :
                    !strcmp(entry->tool, NEWS_TOOL) ? "请调用本机搜索读取结果" : "请调用本机万年历");
        state->info_prompted = 1;
        if (!xz_protocol_build_detect(json, sizeof(json), session, cue) && !xz_ws_send_text(ws, json)) {
            state->info_deadline = now + 11000;
            return 1;
        }
    } else if (now < state->info_deadline) return 0;
    xz_local_info_cancel(state);
    return -1;
}

static int send_local_result(xz_ws *ws, const char *session, const char *id,
                             int accepted, const char *detail) {
    char quoted[8192], result[8300], voice[4096];
    if (accepted && strlen(detail)<1900 && (strchr(detail,'.') || strchr(detail,'%') || strstr(detail,"％")) &&
        !xz_news_speech(voice,sizeof voice,detail)) detail=voice;
    if (xz_protocol_quote(quoted, sizeof(quoted), *detail ? detail : accepted ? "操作成功。" : "本机脚本未完成请求。")) return -1;
    snprintf(result, sizeof(result), "{\"content\":[{\"type\":\"text\",\"text\":%s}],\"isError\":%s}",
             quoted, accepted ? "false" : "true");
    return send_result(ws, session, id, "result", result);
}

/* Keep decimal facts together when hosted TTS splits on ASCII dots. */
int xz_news_speech(char *out, size_t cap, const char *text) {
    static const char digits[] = "零一二三四五六七八九";
    const char *start = text;
    size_t used = 0;
    while (*text) {
        size_t n = strspn(text, "0123456789");
        if ((text==start || text[-1]=='\n') && n==1 && text[0]>'0' &&
            text[1]=='.' && text[2]==' ') {
            int k=snprintf(out+used,cap-used,"第%.3s，",digits+3*(text[0]-'0'));
            if (k<0 || (size_t)k>=cap-used) return -1;
            used += (size_t)k; text+=3; continue;
        }
        if (n && (text[n]=='.' || text[n]=='%' || !strncmp(text+n,"％",3)) && (text == start ||
            (text[-1] != '.' && text[-1] != 'v' && text[-1] != 'V'))) {
            int decimal = text[n]=='.';
            const char *fraction = text+n+decimal;
            size_t m = decimal ? strspn(fraction, "0123456789") : 0;
            if ((!decimal || m) && !(fraction[m] == '.' && strspn(fraction+m+1, "0123456789"))) {
                char whole[32];
                if (n <= 3 && (n == 1 || text[0] != '0')) {
                    unsigned num = 0;
                    for (size_t i = 0; i < n; ++i) num = 10*num + (unsigned)(text[i]-'0');
                    if (num < 100) spoken_number(whole, num, 0);
                    else {
                        char rest[16] = "";
                        if (num%100) spoken_number(rest, num%100, 0);
                        snprintf(whole, sizeof whole, "%.3s百%s%s%s", digits+3*(num/100),
                                 num%100 && num%100<10 ? "零" : "",
                                 num%100>=10 && num%100<20 ? "一" : "", rest);
                    }
                } else if (n < sizeof whole) { memcpy(whole,text,n); whole[n]=0; }
                else return -1;
                const char *unit=fraction+m;
                while (*unit==' ') ++unit;
                int percentage = *unit=='%' ? 1 : !strncmp(unit,"％",3) ? 3 : 0;
                int k = snprintf(out+used,cap-used,"%s%s%s",percentage?"百分之":"",whole,decimal?"点":"");
                if (k < 0 || (size_t)k + 3*m >= cap-used) return -1;
                used += (size_t)k;
                for (size_t i = 0; i < m; ++i) {
                    memcpy(out+used,digits+3*(fraction[i]-'0'),3); used += 3;
                }
                text = percentage ? unit+percentage : fraction+m;
                continue;
            }
        }
        if (!n) n = 1;
        if (used+n >= cap) return -1;
        memcpy(out+used,text,n); used+=n; text+=n;
    }
    out[used] = 0;
    return 0;
}

static int send_news_result(xz_ws *ws, const char *session, const char *id,
                            int accepted, const char *detail) {
    char answer[6144];
    static const char instruction[] =
        "请直接朗读下文，数字一律使用中文汉字，小数保留“点”并逐位读，百分比先读“百分之”。不要使用阿拉伯数字或百分号。\n";
    const char *facts = *detail ? detail : "暂时无法取得查询结果。";
    memcpy(answer, instruction, sizeof instruction);
    if (xz_news_speech(answer+sizeof instruction-1, sizeof answer-sizeof instruction+1, facts))
        return send_local_result(ws, session, id, accepted, facts);
    return send_local_result(ws, session, id, accepted, answer);
}

/* A decimal point can terminate a hosted speech segment. Spell out the
 * temperature only on the voice path. Keep dates and cached data intact. */
static int weather_speech(char *out, size_t cap, const char *text) {
    static const char *const digits[] = {"零","一","二","三","四","五","六","七","八","九"};
    size_t used = 0;
    while (*text) {
        const char *number = text + (*text == '-' || *text == '+');
        size_t n = strspn(number, "0123456789");
        if (n && n <= 2) {
            const char *end = number + n;
            const char *fraction = NULL;
            if (*end == '.') {
                fraction = ++end;
                end += strspn(end, "0123456789");
            }
            const char *unit = end;
            while (*unit == ' ') ++unit;
            int celsius = !strncmp(unit, "℃", strlen("℃")) || !strncmp(unit, "°C", strlen("°C"));
            if (celsius && (!fraction || end > fraction)) {
                unsigned value = (unsigned)(number[0] - '0');
                if (n == 2) value = value * 10 + (unsigned)(number[1] - '0');
                char whole[16];
                spoken_number(whole, value, 0);
                int k = snprintf(out + used, cap - used, "%s%s%s",
                                 *text == '-' ? "零下" : "", whole, fraction ? "点" : "");
                if (k < 0 || (size_t)k >= cap - used) return -1;
                used += (size_t)k;
                for (; fraction && fraction < end; ++fraction) {
                    const char *d = digits[*fraction - '0'];
                    if (strlen(d) >= cap - used) return -1;
                    memcpy(out + used, d, strlen(d));
                    used += strlen(d);
                }
                if (strlen("摄氏度") >= cap - used) return -1;
                memcpy(out + used, "摄氏度", strlen("摄氏度"));
                used += strlen("摄氏度");
                text = unit + strlen("℃");
                continue;
            }
        }
        if (used + 1 >= cap) return -1;
        out[used++] = *text++;
    }
    out[used] = 0;
    return 0;
}

static int send_info_result(xz_home_mcp *state, xz_ws *ws, const char *session, const char *id) {
    if (!strcmp(state->info_selected->tool, NEWS_TOOL) && !state->info_local_voice)
        return send_news_result(ws, session, id, state->info_selected->accepted, state->info_message);
    const char *intent = info_intent(state->channel_utterance);
    if (strcmp(state->info_selected->tool, WEATHER_TOOL) && (!intent || strcmp(intent, WEATHER_TOOL)))
        return send_local_result(ws, session, id, state->info_selected->accepted, state->info_message);
    char answer[4352];
    static const char instruction[] = "\n原样朗读上述天气，温度保留中文数字和“点”，不要改写成阿拉伯数字，不加建议。";
    if (weather_speech(answer, sizeof(answer) - sizeof(instruction), state->info_message))
        return send_local_result(ws, session, id, 0, "天气播报内容过长。");
    strcat(answer, instruction);
    return send_local_result(ws, session, id, state->info_selected->accepted, answer);
}

static int music_preparing(xz_ws *ws, const char *session, const char *id) {
    return send_local_result(ws, session, id, 1,
        "已开始找歌。请用自己的话简短接话。不要说已经播放，不用等待或再播报结果。");
}

static int send_music_skip_title(xz_mcp_provider *entry, xz_ws *ws, const char *session) {
    if (entry->skip_title_sent || !*entry->skip_title || !*entry->id) return 0;
    char detail[320];
    snprintf(detail, sizeof(detail),
             "正在切换到《%s》。请简短播报这首歌的歌名一次。正在准备播放，请勿重复切歌或追加完成播报。",
             entry->skip_title);
    if (send_local_result(ws, session, entry->id, 1, detail)) return -1;
    entry->skip_title_sent = 1;
    for (unsigned i = 0; i < entry->joined_count; ++i)
        if (send_local_result(ws, session, entry->joined_ids[i], 1, "正在处理同一次切歌，无需重复播报。")) return -1;
    entry->joined_count = 0;
    return 0;
}

static void collect_music_skip_title(xz_mcp_provider *entry) {
    static const char prefix[] = "title\t";
    if (!entry->skip_title_enabled || *entry->skip_title ||
        entry->used < sizeof(prefix) || memcmp(entry->reply, prefix, sizeof(prefix) - 1)) return;
    size_t offset = sizeof(prefix) - 1;
    const char *end = memchr(entry->reply + offset, '\n', entry->used - offset);
    if (!end) return;
    size_t length = (size_t)(end - entry->reply) - offset;
    if (length && length < sizeof(entry->skip_title) &&
        !memchr(entry->reply + offset, 0, length) &&
        !memchr(entry->reply + offset, '\r', length) &&
        !memchr(entry->reply + offset, '\t', length)) {
        memcpy(entry->skip_title, entry->reply + offset, length);
        entry->skip_title[length] = '\0';
    }
    size_t consumed = offset + length + 1;
    entry->used -= consumed;
    memmove(entry->reply, entry->reply + consumed, entry->used);
}

static void collect_music_progress(xz_mcp_provider *entry) {
    static const char prefix[] = "LX06-MUSIC-ANNOUNCE\t";
    const size_t offset = sizeof(prefix) - 1;
    if (!entry->music_progress_enabled || entry->music_progress_text[0] || entry->used < offset ||
        memcmp(entry->reply, prefix, offset)) return;
    const char *end = memchr(entry->reply + offset, '\n', entry->used - offset);
    if (!end) return;
    size_t len = (size_t)(end - entry->reply) - offset;
    if (len && len < sizeof(entry->music_progress_text) &&
        !memchr(entry->reply + offset, 0, len) && !memchr(entry->reply + offset, '\r', len) &&
        !memchr(entry->reply + offset, '\t', len)) {
        memcpy(entry->music_progress_text, entry->reply + offset, len);
        entry->music_progress_text[len] = 0;
    }
    size_t consumed = offset + len + 1;
    entry->used -= consumed;
    memmove(entry->reply, entry->reply + consumed, entry->used);
}

static int send_music_progress(xz_home_mcp *state, xz_mcp_provider *entry,
                               xz_ws *ws, const char *session) {
    if (entry->music_progress_replied || !entry->music_progress_text[0]) return 0;
    if (!*entry->id && entry->joined_count) {
        strcpy(entry->id, entry->joined_ids[0]);
        --entry->joined_count;
        memmove(entry->joined_ids, entry->joined_ids + 1,
                entry->joined_count * sizeof(entry->joined_ids[0]));
    }
    if (!*entry->id) return 0;
    char prompt[520];
    int bytes = snprintf(prompt, sizeof(prompt),
        "设备正在并行搜索。请立即只说这一句，不要查歌或追加别的回复：%s", entry->music_progress_text);
    if (bytes <= 0 || (size_t)bytes >= sizeof(prompt)) return -1;
    if (send_local_result(ws, session, entry->id, 1, prompt)) return -1;
    entry->music_progress_replied = 1;
    strcpy(state->music_progress, entry->music_progress_text);
    state->music_progress_spoken = 0;
    return 0;
}

static int poll_local(xz_home_mcp *state, xz_mcp_provider *entry, xz_ws *ws,
                      const char *session, uint64_t now) {
    if (!entry->pid) return 0;
    int local_info = state->info_entry == entry;
    int news = !strcmp(entry->tool, NEWS_TOOL);
    char *wire = local_info ? state->info_wire : news ? state->news_wire : entry->reply;
    size_t capacity = local_info ? sizeof(state->info_wire) : news ? sizeof(state->news_wire) : sizeof(entry->reply);
    ssize_t bytes = read(entry->fd, wire + entry->used, capacity - entry->used);
    if (bytes > 0) entry->used += (size_t)bytes;
    collect_music_progress(entry);
    if (send_music_progress(state, entry, ws, session)) return -1;
    collect_music_skip_title(entry);
    if (send_music_skip_title(entry, ws, session)) return -1;
    int status;
    pid_t done = waitpid(entry->pid, &status, WNOHANG);
    if (!done && now < entry->deadline) return 0;
    if (done < 0 && errno == EINTR) return 0;
    int accepted = 0, catalog_miss = 0, handoff = entry->handoff;
    char detail[512] = "", notice[sizeof(state->music_notice)] = "";
    char news_detail[sizeof(state->info_message)] = "";
    char artist[sizeof(state->music_notice_artist)] = "";
    if (done > 0 && WIFEXITED(status) && WEXITSTATUS(status) == 0) {
        bytes = read(entry->fd, wire + entry->used, capacity - entry->used);
        if (bytes > 0) entry->used += (size_t)bytes;
        collect_music_progress(entry);
        collect_music_skip_title(entry);
        xz_json_doc doc;
        int code;
        if (entry->used < capacity && !xz_json_parse(&doc, wire, entry->used) &&
            !xz_json_get_int(&doc, doc.root, "code", &code)) {
            accepted = code == 0;
            int end_dialog;
            if (accepted && !xz_json_get_int(&doc, doc.root, "end_dialog", &end_dialog) &&
                (end_dialog == 0 || end_dialog == 1)) {
                if (end_dialog && !strcmp(entry->tool, "self.story.playback")) {
                    /* The story player has already acquired playback. Drain no
                     * extra cloud confirmation over the opening sentence. */
                    char msg[512];
                    if (!xz_json_get_string(&doc, doc.root, "message", msg, sizeof(msg)) &&
                        (strstr(msg, "播放《") || strstr(msg, "开始讲《") || strstr(msg, "已播放") || strstr(msg, "已切换")))
                        state->music_handoff = XZ_MUSIC_HANDOFF_READY;
                    else state->home_handoff = 1;
                } else if (!strcmp(entry->tool, MUSIC_TOOL)) handoff = end_dialog;
                else if (end_dialog == 1) {
                    state->home_handoff = 1;
                    state->home_handoff_had_ack = 0;
                }
            }
            if (local_info) {
                if (xz_json_get_string(&doc, doc.root, "message", state->info_message, sizeof(state->info_message)))
                    state->info_message[0] = 0;
            } else if (news) {
                if (xz_json_get_string(&doc, doc.root, "message", news_detail, sizeof(news_detail)))
                    news_detail[0] = 0;
            } else (void)xz_json_get_string(&doc, doc.root, "message", detail, sizeof(detail));
            if (entry->local_music_feedback) {
                (void)xz_json_get_string(&doc, doc.root, "speech", notice, sizeof(notice));
                if (accepted)
                    (void)xz_json_get_string(&doc, doc.root, "speech_artist", artist, sizeof(artist));
            }
            char reason[24];
            catalog_miss = !accepted && !xz_json_get_string(&doc, doc.root, "reason", reason, sizeof(reason)) &&
                           !strcmp(reason, "catalog_miss");
        }
    }
    if (done) {
        close(entry->fd);
        entry->pid = 0;
    } else close_local(entry);
    if (local_info) {
        if (accepted && !strcmp(entry->tool, WEATHER_TOOL)) select_forecast_day(state);
        if (accepted && state->info_clock_only) {
            char *end = strstr(state->info_message, "。");
            if (end) end[strlen("。")] = 0;
        }
        entry->accepted = accepted && state->info_message[0];
        if (!entry->accepted && !state->info_message[0])
            strcpy(state->info_message, "本机没有返回查询结果。");
        if (*entry->id) { state->info_delivered = 1; state->info_deadline = entry->accepted ? now + 12000 : now; }
        if (*entry->id && send_info_result(state, ws, session, entry->id))
            return -1;
        for (unsigned i = 0; i < entry->joined_count; ++i)
            if (send_info_result(state, ws, session, entry->joined_ids[i])) return -1;
        return 0;
    }
    if (news) {
        entry->accepted = accepted && *news_detail;
        return *entry->id ? send_news_result(ws, session, entry->id, entry->accepted, news_detail) : 0;
    }
    if (catalog_miss && entry->early_reply && entry->voice_request && *entry->music_retry_query) {
        char query[257], id[96];
        strcpy(query, entry->music_retry_query);
        strcpy(id, entry->id);
        if (!start_local(entry, ws->fd, "play", query, id, now)) {
            strcpy(state->music_voice_query, query);
            state->music_voice_at = now;
            entry->voice_request = 1;
            entry->retried_music_query = 1;
            return 0;
        }
    }
    if (accepted && entry->music_progress_replied) notice[0] = 0;
    if (entry->local_music_feedback && *notice && !strpbrk(notice, "\n\r\t")) {
        strcpy(state->music_notice, notice);
        strcpy(state->music_notice_artist, artist);
        state->music_notice_uses_tool = (*entry->id && !entry->music_progress_replied) || entry->joined_count;
        state->music_notice_after_progress = entry->music_progress_replied;
    }
    if (accepted && handoff) {
        /* Without a matching tool call, the hosted response has no access
         * to the local result and can report a false miss. */
        int direct = entry->voice_request && !*entry->id &&
            (!strcmp(entry->command, "play") || !strcmp(entry->command, "mode"));
        state->music_handoff = direct && !*state->music_notice && !entry->music_progress_replied
            ? XZ_MUSIC_HANDOFF_READY : XZ_MUSIC_HANDOFF_DRAIN_REPLY;
    }
    entry->accepted = accepted;
    entry->completed_at = now;
    strcpy(entry->result_message, detail);
    if (accepted && send_music_skip_title(entry, ws, session)) return -1;
    if (entry->early_reply || entry->skip_title_sent) return 0;
    const int handled = accepted || *notice;
    if (*notice) strcpy(entry->result_message, notice);
    if (*entry->id && !entry->music_progress_replied &&
        send_local_result(ws, session, entry->id, handled, entry->result_message)) return -1;
    for (unsigned i = 0; i < entry->joined_count; ++i)
        if (send_local_result(ws, session, entry->joined_ids[i], handled, entry->result_message)) return -1;
    return 0;
}

static int batch_has(const char *value, const char *prefix) {
    size_t len = strlen(prefix);
    for (const char *row = value; row; ) {
        if (!strncmp(row, prefix, len)) return 1;
        row = strchr(row, '\n');
        if (row) ++row;
    }
    return 0;
}

static int home_has_query(const char *action, const char *value) {
    return !strncmp(action, "query_", 6) ||
           (!strcmp(action, "batch") && batch_has(value, "query_"));
}

static int home_raw_query(const char *text) {
    if (starts_with(text, "查") && strstr(text, "状态")) return 1;
    static const char *const words[] = {"查询", "多少", "几度", "什么状态", "状态是什么", "是否在线", "在线吗", "开着吗",
                                        "关着吗", "开着还是关着", "关着还是开着", "状态怎么样",
                                        "开了吗", "关了吗", "有没有", "开没开", "关没关"};
    for (size_t i = 0; i < sizeof(words) / sizeof(words[0]); ++i)
        if (strstr(text, words[i])) return 1;
    return 0;
}

enum { ORIGINAL_MIXED = 1, ORIGINAL_ORDERED_HVAC = 2,
       ORIGINAL_DIALOGUE = 4, ORIGINAL_COMMANDS = 8, ORIGINAL_CLEAR_MIX = 16 };

/* This identifies which complete transcripts the provider should interpret.
 * The adapter validates each action and requires exact matches for bindings. */
static unsigned home_original_text(const char *text) {
    static const char *const separators[] = {"，", "。", "；", "、", "？", "！", ",", ";", "?", "!",
                                             "然后", "并且", "同时", "以及", "顺便"};
    static const char *const controls[] = {"打开", "开启", "关闭", "关掉", "关上", "拉开", "拉上",
                                           "调亮", "调暗", "切换到", "切换为", "切换成", "执行", "进入", "把"};
    static const char status_end[] = "状态";
    unsigned control = 0, query = 0, dialogue = 0, clauses = 0;
    int air_anchor = 0, ordered_air = 0;
    while (*text) {
        const char *end = text, *next = NULL;
        while (*end && !next) {
            for (size_t i = 0; i < sizeof(separators) / sizeof(separators[0]); ++i) {
                if (!starts_with(end, separators[i])) continue;
                next = end + strlen(separators[i]);
                break;
            }
            if (!next && (size_t)(end - text) > sizeof(status_end) - 1 &&
                starts_with(text, "查询") && starts_with(end, "查询") &&
                !memcmp(end - (sizeof(status_end) - 1), status_end, sizeof(status_end) - 1))
                next = end;
            if (!next) ++end;
        }
        char clause[97];
        size_t len = (size_t)(end - text);
        if (len >= sizeof(clause)) return 0;
        memcpy(clause, text, len);
        clause[len] = '\0';
        const char *command = clause;
        while (*command == ' ') ++command;
        if (starts_with(command, "请帮我")) command += strlen("请帮我");
        else if (starts_with(command, "帮我")) command += strlen("帮我");
        else if (starts_with(command, "给我")) command += strlen("给我");
        if (starts_with(command, "先") || starts_with(command, "再")) command += strlen("先");
        if (*command) ++clauses;
        if (home_dialogue_clause(command)) ++dialogue;
        else if (home_raw_query(command)) ++query;
        else {
            int matched = 0;
            for (size_t i = 0; i < sizeof(controls) / sizeof(controls[0]); ++i) {
                if (!starts_with(command, controls[i])) continue;
                matched = 1;
                break;
            }
            if (!matched && (strstr(command, "灯") || strstr(command, "空调") ||
                strstr(command, "窗帘") || strstr(command, "插座"))) {
                matched = starts_with(command, "开") || starts_with(command, "关") ||
                          strstr(command, "调到") || strstr(command, "调整") ||
                          strstr(command, "调成") || strstr(command, "切换到");
            }
            control += matched;
            if (!starts_with(command, "不要") && !starts_with(command, "别") &&
                !starts_with(command, "如果") && !starts_with(command, "如何") &&
                !starts_with(command, "怎么") && !starts_with(command, "执行") &&
                !strstr(command, "或者")) {
                int air_setting = strstr(command, "制热") || strstr(command, "制冷") ||
                                  strstr(command, "除湿") || strstr(command, "送风") ||
                                  strstr(command, "自动模式") ||
                                  (strstr(command, "度") && (strstr(command, "调") || strstr(command, "设")));
                if (air_anchor && air_setting) ordered_air = 1;
                if (strstr(command, "空调") && (air_setting || starts_with(command, "打开") ||
                        starts_with(command, "开启") || starts_with(command, "关闭") ||
                        starts_with(command, "开") || starts_with(command, "关") ||
                        ends_with(command, "打开") || ends_with(command, "关闭") ||
                        ends_with(command, "开机") || ends_with(command, "关机")))
                    air_anchor = 1;
            }
        }
        text = next ? next : end;
    }
    return ((control && query) || query >= 2 ? ORIGINAL_MIXED : 0) |
           (ordered_air ? ORIGINAL_ORDERED_HVAC : 0) |
           (clauses >= 2 && dialogue ? ORIGINAL_DIALOGUE : 0) |
           (control >= 2 && control == clauses ? ORIGINAL_COMMANDS : 0) |
           (dialogue && control && dialogue + control + query == clauses ? ORIGINAL_CLEAR_MIX : 0);
}

static int mixed_original_text(const char *text) {
    return (home_original_text(text) & ORIGINAL_MIXED) != 0;
}

static int home_needs_result(const xz_home_mcp *state, const char *action, const char *value) {
    return home_has_query(action, value) ||
           (state->mixed_original && !strcmp(action, "native") &&
            (home_original_text(value) & (ORIGINAL_MIXED | ORIGINAL_DIALOGUE))) ||
           (state->mixed_home && home_raw_query(state->ack_user_text) &&
            (!strcmp(action, "native") || (!strcmp(action, "batch") && batch_has(value, "native\t"))));
}

static int start_request(xz_home_mcp *state, int socket_fd, char *action,
                         char *device, char *value, const char *id, uint64_t now) {
    char head[1026];
    int provider = open_provider(state->provider, head);
    if (provider < 0) return -1;
    if ((state->mixed_home && !strstr(head, "\n# LX06-HOME-MCP-MIXED: 1\n")) ||
        (state->mixed_original && !strcmp(action, "native") &&
         mixed_original_text(value) && !strstr(head, "\n# LX06-HOME-MCP-MIXED-ORIGINAL: 1\n")) ||
        (state->ordered_hvac && !strcmp(action, "native") &&
         (home_original_text(value) & ORIGINAL_ORDERED_HVAC) &&
         !strstr(head, "\n# LX06-HOME-MCP-ORDERED-HVAC: 1\n"))) {
        close(provider);
        return -1;
    }
    int parallel = state->parallel_ack && strcmp(action, "inventory") &&
                   (!state->mixed_home || strncmp(action, "query_", 6));
    if (parallel && !strstr(head, "\n# LX06-HOME-MCP-PARALLEL-ACK: 1\n")) {
        close(provider);
        return -1;
    }
    if (!strcmp(action,"batch") && !strstr(head,"\n# LX06-HOME-MCP-BATCH: 1\n")) {
        close(provider);
        return -1;
    }
    if ((!strcmp(action,"native") || !strcmp(action,"inventory")) &&
        !strstr(head,"\n# LX06-HOME-MCP-NATIVE-CONTEXT: 1\n")) {
        close(provider);
        return -1;
    }
    char executable[32];
    snprintf(executable, sizeof(executable), "/proc/self/fd/%d", provider);
    int gate[2] = {-1, -1};
    if (parallel && socketpair(AF_UNIX, SOCK_STREAM | SOCK_CLOEXEC, 0, gate)) {
        close(provider);
        return -1;
    }
    char *const argv[] = {"sh", executable, "--home-mcp-action", action, device, value,
        state->native_context && state->home_turn && now - state->home_turn <= 15000 ? state->ack_user_text : NULL, NULL};
    char *const env[] = {"PATH=/usr/bin:/bin", "LD_LIBRARY_PATH=/usr/lib", stock_reply_env(head),
                         parallel ? "LX06_HOME_SCRIPT_GATE=1" : NULL, NULL};
    pid_t pid = start_worker(socket_fd, parallel ? gate : NULL, &state->fd, argv, env);
    close(provider);
    if (parallel) close(gate[1]);
    if (pid < 0) {
        if (parallel) close(gate[0]);
        return -1;
    }
    state->pid = pid;
    unsigned items = 1;
    for (const char *p = value; *p; ++p) if (*p == '\n') ++items;
    /* Each cloud adapter can take four seconds; the legacy recovered power-on
     * clause can add one operation. The worker remains cancellable. */
    int needs_result = home_needs_result(state, action, value);
    unsigned item_timeout = needs_result ? 15000U : 4500U;
    state->deadline = now + (!strcmp(action, "batch") ? item_timeout * (items + 1) : item_timeout);
    if (state->mixed_home && !strcmp(action, "native"))
        state->deadline = now + item_timeout * XZ_HOME_BATCH_MAX;
    state->dispatch_gate = gate[0];
    if (parallel) {
        state->parallel_wait_until = now + (state->mixed_home ? 2500 : 850);
        state->deadline += 2500;
    }
    state->next_call = now + 250;
    state->used = 0;
    strcpy(state->device, device);
    strcpy(state->action, action);
    strcpy(state->value, value);
    strcpy(state->id, id);
    state->requested_at = now;
    state->worker_starts++;
    state->from_voice = !*id;
    state->forward_ack = parallel && *id && !needs_result &&
                        strstr(head, "\n# LX06-HOME-MCP-ASYNC-RECEIPT: 1\n");
    state->accepted = 0;
    state->home_end_dialog = 0;
    state->adapter_code = -1;
    state->result_message[0] = '\0';
    state->joined_count = 0;
    return 0;
}

static int same_action(const xz_home_mcp *state, const char *device, const char *action,
                       const char *value, uint64_t now) {
    return now - state->requested_at < HOME_DUPLICATE_MS && !strcmp(state->device, device) &&
           !strcmp(state->action, action) && !strcmp(state->value, value);
}

static const char query_reply_policy[] =
    "只播报每项查询当时返回的状态，完整保留设备名。后续操作的状态不能替代前面的查询读数。"
    "不要补报开关、模式和门禁等操作结果。";

static int action_result(const xz_home_mcp *state, xz_ws *ws, const char *session, const char *id) {
    if (!*id) return 0;
    if (state->forward_ack)
        return send_local_result(ws, session, id, 1, "指令正在处理，请勿再次执行或追加播报。");
    if (state->mixed_original && !strcmp(state->action, "native") &&
        (home_original_text(state->value) & ORIGINAL_DIALOGUE)) {
        char reply[sizeof(state->result_message) + sizeof(query_reply_policy) + 270];
        snprintf(reply, sizeof(reply),
                 "请继续回答用户原话中的普通对话，例如讲笑话。天气如有查询读数就按读数回答，"
                 "否则用你自己的天气功能，查不到就如实说明。不要重复执行。%s%s",
                 query_reply_policy, state->result_message);
        return send_local_result(ws, session, id, state->accepted, reply);
    }
    if (state->mixed_original && !strcmp(state->action, "native") && mixed_original_text(state->value)) {
        char reply[sizeof(state->result_message) + sizeof(query_reply_policy) + 72];
        snprintf(reply, sizeof(reply),
                 "按顺序播报查询结果。%s查询结果：%s", query_reply_policy, state->result_message);
        return send_local_result(ws, session, id, state->accepted, reply);
    }
    return send_local_result(ws, session, id, state->accepted, state->result_message);
}

static char *voice_preset(char *text, char action[24], char value[XZ_HOME_VALUE_CAP]) {
    static const char *const verbs[] = {"调整成", "调整到", "调整为", "调到", "调成", "调为",
                                        "切换到", "切换为", "切换成", "设为", "设置为", "设置成",
                                        "改成", "换成", "进入", "开启", "打开", "开"};
    if (starts_with(text, "把") || starts_with(text, "将") || starts_with(text, "给"))
        text += strlen("把");
    if (starts_with(text, "如何") || starts_with(text, "怎么") || starts_with(text, "能不能")) return NULL;
    for (size_t i = 0; i < sizeof(verbs) / sizeof(verbs[0]); ++i) {
        char *split = strstr(text, verbs[i]);
        if (!split) continue;
        const char *setting = split + strlen(verbs[i]);
        for (size_t j = 0; j < sizeof(presets) / sizeof(presets[0]); ++j) {
            const char *word = presets[j].word;
            if (!starts_with(setting, word)) continue;
            const char *suffix = setting + strlen(word);
            if (*suffix && strcmp(suffix, "模式")) continue;
            char delimiter = *split;
            *split = '\0';
            if (!preset_applies(presets[j].action, text)) {
                *split = delimiter;
                return NULL;
            }
            strcpy(action, presets[j].action);
            strcpy(value, presets[j].value);
            return text;
        }
    }
    return NULL;
}

static char *voice_reading(char *text, char action[24]) {
    static const struct { const char *tail, *action; } requests[] = {
        {"的设定温度是多少", "query_target_temperature"}, {"设定温度是多少", "query_target_temperature"},
        {"现在多少度", "query_temperature"}, {"现在几度", "query_temperature"},
        {"的室温是多少", "query_temperature"}, {"室温是多少", "query_temperature"},
        {"的温度是多少", "query_temperature"}, {"温度是多少", "query_temperature"},
        {"现在是什么状态", "query_status"}, {"的状态怎么样", "query_status"},
    };
    if (starts_with(text, "查询")) text += strlen("查询");
    if (starts_with(text, "如何") || starts_with(text, "怎么") || starts_with(text, "能不能")) return NULL;
    for (size_t i = 0; i < sizeof(requests) / sizeof(requests[0]); i++) {
        size_t n = strlen(text), k = strlen(requests[i].tail);
        if (n > k && ends_with(text, requests[i].tail)) {
            text[n-k] = '\0';
            strcpy(action, requests[i].action);
            return text;
        }
    }
    return NULL;
}

/* Some gateways answer explicit HVAC commands without calling MCP. */
static int standalone_hvac(const char *text) {
    char command[97];
    const char *end = text + strlen(text);
    while (*text == ' ') ++text;
    while (end > text && end[-1] == ' ') --end;
    if ((size_t)(end - text) >= sizeof(command)) return 0;
    memcpy(command, text, (size_t)(end - text));
    command[end - text] = '\0';
    if (ends_with(command, "。") || ends_with(command, "！"))
        command[strlen(command) - strlen("。")] = '\0';
    else if (ends_with(command, ".") || ends_with(command, "!"))
        command[strlen(command) - 1] = '\0';

    const char *p = command;
    if (starts_with(p, "请帮我")) p += strlen("请帮我");
    else if (starts_with(p, "帮我")) p += strlen("帮我");
    else if (starts_with(p, "请")) p += strlen("请");
    if (starts_with(p, "把") || starts_with(p, "将")) p += strlen("把");
    if (!starts_with(p, "空调")) return 0;
    p += strlen("空调");

    static const char *const modes[] = {"制热", "制热模式", "制冷", "制冷模式",
                                       "送风", "送风模式", "除湿", "除湿模式", "自动模式"};
    for (size_t i = 0; i < sizeof(modes) / sizeof(modes[0]); ++i)
        if (!strcmp(p, modes[i])) return 1;

    if (starts_with(p, "温度")) p += strlen("温度");
    static const char *const verbs[] = {"调整到", "调整为", "调整成", "调到", "调为", "调成",
                                       "设置到", "设置为", "设置成", "设到", "设为", "设成", "调", "设"};
    size_t verb = 0;
    for (; verb < sizeof(verbs) / sizeof(verbs[0]); ++verb)
        if (starts_with(p, verbs[verb])) break;
    if (verb == sizeof(verbs) / sizeof(verbs[0])) return 0;
    p += strlen(verbs[verb]);
    size_t digits = strspn(p, "0123456789");
    if (digits) {
        p += digits;
        if (*p == '.') {
            digits = strspn(++p, "0123456789");
            if (!digits) return 0;
            p += digits;
        }
    } else {
        static const char *const numbers[] = {"零", "一", "二", "两", "三", "四", "五",
                                              "六", "七", "八", "九", "十"};
        while (*p) {
            size_t i = 0;
            for (; i < sizeof(numbers) / sizeof(numbers[0]); ++i)
                if (starts_with(p, numbers[i])) break;
            if (i == sizeof(numbers) / sizeof(numbers[0])) break;
            ++digits;
            p += strlen(numbers[i]);
        }
    }
    return digits && (!strcmp(p, "度") || !strcmp(p, "摄氏度"));
}

/* Use final STT for explicit commands that the local provider can route. */
int xz_home_mcp_voice(xz_home_mcp *state, xz_ws *ws, const char *text, uint64_t now) {
    if (!state->provider) return 0;
    if (state->require_ack || state->native_context) {
        if (*text) {
            state->home_turn = now;
            state->ack_at = 0;
            state->ack_boundary_at = 0;
            state->ack_pcm_at = state->ack_sentence_turn = 0;
            state->ack_sentence_pcm = state->ack_sentence_sealed = 0;
            state->ack_pcm_pending = state->ack_pcm_deferred = state->ack_drained = 0;
            state->ack_fallback = 0;
            state->ack_user_text[0] = '\0';
            if (strlen(text) < sizeof(state->ack_user_text)) strcpy(state->ack_user_text, text);
            int mixed = state->mixed_original && (home_original_text(state->ack_user_text) & ORIGINAL_CLEAR_MIX);
            if (state->parallel_ack && !state->pid && !state->result_pending && now >= state->next_call &&
                (mixed || (state->ordered_hvac && standalone_hvac(state->ack_user_text))) &&
                !configured_query_names(state->provider, NULL, 0, state->ack_user_text)) {
                if (start_request(state, ws->fd, "native", "当前房间", state->ack_user_text, "", now))
                    return -1;
                state->action_turn = state->home_turn;
                return 1;
            }
        }
        return 0;
    }
    while (*text == ' ') ++text;
    static const char *const polite[] = {"请帮我", "帮我", "请给我", "给我", "请"};
    for (size_t i = 0; i < sizeof(polite) / sizeof(polite[0]); ++i) {
        if (starts_with(text, polite[i])) {
            text += strlen(polite[i]);
            break;
        }
    }
    char utterance[118];
    size_t n = strlen(text);
    if (!n || n >= sizeof(utterance)) return 0;
    memcpy(utterance, text, n + 1);
    while (n && (utterance[n-1] == ' ' || utterance[n-1] == '.' || utterance[n-1] == '!'))
        utterance[--n] = '\0';
    if (ends_with(utterance, "。") || ends_with(utterance, "！") || ends_with(utterance, "？"))
        utterance[n - strlen("。")] = '\0';
    else if (ends_with(utterance, "?"))
        utterance[n - 1] = '\0';
    static const struct { const char *word; const char *action; } verbs[] = {
        {"打开", "on"}, {"开启", "on"}, {"拉开", "on"}, {"关上", "off"},
        {"关闭", "off"}, {"关掉", "off"}, {"拉上", "off"}, {"开一下", "on"},
        {"关一下", "off"}, {"关了", "off"}, {"开", "on"}, {"关", "off"},
        {"升起", "raise"}, {"升高", "raise"}, {"上升", "raise"},
        {"收起", "raise"}, {"收回", "raise"},
        {"下降", "lower"}, {"降下", "lower"}, {"放下", "lower"}, {"落下", "lower"},
        {"暂停", "stop"}, {"停止", "stop"},
        {"执行", "scene"}, {"进入", "scene"}, {"启用", "scene"}, {"切换到", "scene"},
    };
    char value[XZ_HOME_VALUE_CAP] = "", action[24] = "";
    char *name = voice_reading(utterance, action);
    int read_only = name != NULL;
    if (!name) name = voice_preset(utterance, action, value);
    for (size_t i = 0; !name && i < sizeof(verbs) / sizeof(verbs[0]); ++i) {
        const char *word = verbs[i].word;
        if (starts_with(utterance, word)) name = utterance + strlen(word);
        else if (starts_with(utterance, "把") && ends_with(utterance, word)) {
            utterance[strlen(utterance) - strlen(word)] = '\0';
            name = utterance + strlen("把");
        }
        if (name) {
            strcpy(action, verbs[i].action);
            break;
        }
    }
    if (!name) return 0;
    while (*name == ' ') ++name;
    n = strlen(name);
    while (n && name[n-1] == ' ') name[--n] = '\0';
    if (n > 96 || !device_name(name)) return 0;
    /* A user-created scene is not a hardware type.  Its name may be any
     * valid Mi Home label, so never require it to end in a known device noun. */
    if (strcmp(action, "scene") && !normalize_device(name) && !read_only) return 0;
    if (same_action(state, name, action, value, now)) return 2;
    if (state->pid || now < state->next_call) return 0;
    return start_request(state, ws->fd, action, name, value, "", now) ? -1 : 1;
}

int xz_home_mcp_query_turn(const xz_home_mcp *state) {
    if (!state->mixed_home || !state->home_turn) return 0;
    if (state->action_turn == state->home_turn)
        return home_needs_result(state, state->action, state->value);
    return home_raw_query(state->ack_user_text) ||
           (state->mixed_original &&
            (home_original_text(state->ack_user_text) & (ORIGINAL_MIXED | ORIGINAL_DIALOGUE)));
}

int xz_home_mcp_redundant_completion(const xz_home_mcp *state, const char *sentence) {
    if (!state->mixed_home || !state->home_turn || state->action_turn != state->home_turn ||
        state->pid || state->result_pending || !state->accepted ||
        (!strstr(sentence, "已经帮你") && !strstr(sentence, "已帮你")) ||
        (home_original_text(state->ack_user_text) & ORIGINAL_DIALOGUE))
        return 0;
    /* Only withhold a standalone claim of completion. A query reading can
       legitimately have the same action words in the assistant's reply. */
    static const char *const reading_words[] = {"查询", "状态", "现在", "当前", "温度", "湿度", "，", "；"};
    for (size_t i = 0; i < sizeof(reading_words) / sizeof(reading_words[0]); ++i)
        if (strstr(sentence, reading_words[i])) return 0;
    static const char *const operations[] = {"打开", "关闭", "调亮", "调暗", "切换", "开启", "关掉", "调到", "设置", "执行"};
    for (size_t i = 0; i < sizeof(operations) / sizeof(operations[0]); ++i)
        if (strstr(sentence, operations[i]) && strstr(state->ack_user_text, operations[i])) return 1;
    return 0;
}

/* Recognize short acknowledgements after their actual PCM reaches the player. */
int xz_home_mcp_watching_ack(const xz_home_mcp *state) {
    return state->parallel_ack && !xz_home_mcp_query_turn(state) &&
           state->action_turn == state->home_turn &&
           state->ack_refused_turn != state->home_turn && !state->ack_drained &&
           state->parallel_wait_until && !state->ack_fallback &&
           (state->pid || state->result_pending);
}

static uint64_t parallel_ack_wait_until(const xz_home_mcp *state) {
    if (state->ack_sentence_turn == state->home_turn)
        return state->requested_at + 2500;
    return state->parallel_wait_until;
}

int xz_home_mcp_ack_audio_expired(const xz_home_mcp *state, uint64_t now) {
    if (!xz_home_mcp_watching_ack(state)) return 0;
    /* A stalled player must never keep the original tool result pending. */
    return now >= (state->ack_sentence_pcm ? state->requested_at + 5000 :
                   parallel_ack_wait_until(state));
}

int xz_home_mcp_spoken_ack(xz_home_mcp *state, const char *text, uint64_t now) {
    if (!state->require_ack || !state->home_turn || now - state->home_turn > 12000 ||
        state->ack_refused_turn == state->home_turn ||
        ((state->action_turn == state->home_turn || state->pid) && !xz_home_mcp_watching_ack(state))) return 0;
    static const char *const phrases[] = {
        "好的", "好", "行", "知道了", "收到", "明白了", "没问题", "好嘞",
        "我帮你查一下", "我帮你看看", "我帮你处理", "我这就帮你查",
        "好的我帮你查一下", "好的我帮你看看", "好的我这就来", "好的我来查一下"
    };
    char cleaned[112]; size_t n = 0;
    while (*text) {
        if (strchr(" \t\r\n,.!?~", (unsigned char)*text)) { ++text; continue; }
        if (starts_with(text, "，") || starts_with(text, "。") ||
            starts_with(text, "！") || starts_with(text, "？") ||
            starts_with(text, "～")) { text += 3; continue; }
        if (n + 1 >= sizeof(cleaned)) return 0;
        cleaned[n++] = *text++;
    }
    cleaned[n] = '\0';
    for (size_t i = 0; i < sizeof(phrases) / sizeof(phrases[0]); i++) {
        if (strcmp(cleaned, phrases[i])) continue;
        state->ack_at = now;
        return 1;
    }
    return 0;
}

/* Supply playback evidence as soon as the current sentence reaches the pipe.
 * The result is gated separately on successful player drain. */
int xz_home_mcp_ack_started(xz_home_mcp *state, uint64_t now) {
    if (!state->require_ack || !state->home_turn || state->ack_sentence_turn != state->home_turn ||
        now - state->home_turn > 12000 || state->ack_refused_turn == state->home_turn ||
        ((state->action_turn == state->home_turn || state->pid) && !xz_home_mcp_watching_ack(state))) return 0;
    if (xz_home_mcp_spoken_ack(state, state->ack_sentence, now)) return 1;
    strcpy(state->ack_boundary_text, state->ack_sentence);
    state->ack_boundary_at = now;
    return 1;
}

static void trim_switch_sentence(char *s, int spoken) {
    static const char *const tails[] = {"。", "！", "!", ".", " ", "呢", "哈", "哦", "吧", "啊", "～", "~"};
    int cut;
    do {
        cut = 0;
        for (size_t i = 0; i < (spoken ? sizeof(tails) / sizeof(*tails) : 5u); ++i) {
            if (!ends_with(s, tails[i])) continue;
            s[strlen(s) - strlen(tails[i])] = '\0'; cut = 1; break;
        }
    } while (cut);
}

/* Keep a user-named scene intact when the gateway mistakes it for a
 * device mode. The stock assistant resolves whether the scene exists. */
static int spoken_scene(const char *utterance, char device[97]) {
    char text[192];
    if (strlen(utterance) >= sizeof(text)) return 0;
    strcpy(text, utterance);
    trim_switch_sentence(text, 1);
    const char *label = text;
    while (*label == ' ') label++;
    static const char *const polite[] = {"请帮我", "帮我", "请"};
    static const char *const verbs[] = {"切换到", "切换成", "切换为", "打开", "开启", "执行", "启用", "进入", "启动"};
    for (size_t i = 0; i < sizeof(polite) / sizeof(*polite); i++)
        if (starts_with(label, polite[i])) { label += strlen(polite[i]); break; }
    for (size_t i = 0; i < sizeof(verbs) / sizeof(*verbs); i++)
        if (starts_with(label, verbs[i])) { label += strlen(verbs[i]); break; }
    if (!ends_with(label, "模式") || strlen(label) <= strlen("模式") || strlen(label) >= 97 ||
        !device_name(label) || strstr(label, "什么") || strstr(label, "怎么") ||
        strstr(label, "查询") || strstr(label, "切换")) return 0;
    char preset[56];
    for (size_t i = 0; i < sizeof(presets) / sizeof(*presets); i++) {
        snprintf(preset, sizeof(preset), "%s模式", presets[i].word);
        if (ends_with(label, preset)) return 0;
    }
    strcpy(device, label);
    return 1;
}

static int switch_sentence_matches(const char *input, const char *action, const char *device, int spoken) {
    char text[192], target[97];
    if (strlen(input) >= sizeof(text)) return 0;
    strcpy(text, input); trim_switch_sentence(text, spoken);
    char *p = text;
    while (*p == ' ') ++p;
    static const char *const affirm[] = {"好的", "好嘞", "没问题", "知道了", "收到", "行", "好"};
    static const char *const help[] = {"我这就帮你", "我现在帮你", "我来帮你", "我这就给你", "这就帮你",
                                     "我马上帮你", "我帮你", "我给你", "我来", "我这就", "这就", "帮你"};
    static const char *const polite[] = {"请帮我", "帮我", "请给我", "给我", "请"};
    int aid = 0, said_yes = 0;
    if (spoken) {
        for (size_t i = 0; i < sizeof(affirm) / sizeof(*affirm); ++i)
            if (starts_with(p, affirm[i])) {p += strlen(affirm[i]); said_yes = 1; break;}
        while (*p == ' ' || *p == ',' || starts_with(p, "，") || starts_with(p, "。"))
            p += (unsigned char)*p < 128 ? 1 : 3;
        for (size_t i = 0; i < sizeof(help) / sizeof(*help); ++i)
            if (starts_with(p, help[i])) {p += strlen(help[i]); aid = 1; break;}
        if (!said_yes && !aid) return 0;
    } else {
        for (size_t i = 0; i < sizeof(polite) / sizeof(*polite); ++i)
            if (starts_with(p, polite[i])) {p += strlen(polite[i]); break;}
    }
    if (!strcmp(action, "flush") && (!strcmp(device, "厕所") || !strcmp(device, "马桶") ||
        !strcmp(device, "冲厕所") || !strcmp(device, "冲一下厕所"))) {
        return !strcmp(p, "冲厕所") || !strcmp(p, "冲一下厕所") ||
               !strcmp(p, "冲马桶") || !strcmp(p, "冲一下马桶");
    }
    static const struct { const char *verb, *action; } verbs[] = {
        {"打开", "on"}, {"开启", "on"}, {"拉开", "on"}, {"关闭", "off"}, {"关上", "off"}, {"关掉", "off"},
        {"暂停", "stop"}, {"停止", "stop"},
        {"进入", "scene"}, {"执行", "scene"}, {"启用", "scene"}, {"打开", "scene"}, {"切换到", "scene"}
    };
    for (size_t i = 0; i < sizeof(verbs) / sizeof(*verbs); ++i) {
        if (strcmp(action, verbs[i].action) || !starts_with(p, verbs[i].verb)) continue;
        const char *label = p + strlen(verbs[i].verb);
        if (strlen(label) >= sizeof(target) || !device_name(label)) return 0;
        strcpy(target, label);
        if (strcmp(action, "scene")) (void)normalize_device(target);
        return !strcmp(target, device);
    }
    return 0;
}

static int home_ack_ready(const xz_home_mcp *state, const char *action, const char *device, uint64_t now) {
    if (!state->home_turn || now - state->home_turn > 12000 ||
        state->ack_refused_turn == state->home_turn) return 0;
    if (state->ack_at && state->ack_at >= state->home_turn && now - state->ack_at <= 8000) return 1;
    if (!state->ack_boundary_at || state->ack_boundary_at < state->home_turn ||
        now - state->ack_boundary_at > 8000) return 0;
    /* Ordinary device requests use the gateway's audio/tool boundary instead
     * of a fixed phrase. Retain explicit target matching for entry controls. */
    if (!strstr(device, "门禁") && !strstr(device, "门锁") && !strstr(device, "道闸") &&
        !strstr(device, "闸机") && !ends_with(device, "门")) return 1;
    return switch_sentence_matches(state->ack_user_text, action, device, 0) &&
           switch_sentence_matches(state->ack_boundary_text, action, device, 1);
}

void xz_home_mcp_cancel_ack(xz_home_mcp *state) {
    if (!state->require_ack || !state->home_turn) return;
    state->ack_refused_turn = state->home_turn;
    state->ack_at = state->ack_boundary_at = state->ack_sentence_turn = state->ack_pcm_at = 0;
    state->ack_sentence_pcm = state->ack_sentence_sealed = 0;
    state->ack_pcm_pending = state->ack_pcm_deferred = state->ack_drained = 0;
}

static int result_waits_for_ack(const xz_home_mcp *state, const char *action, const char *value) {
    return state->require_ack && strcmp(action, "inventory") &&
           (!state->mixed_home || !home_needs_result(state, action, value));
}

static int current_action(const xz_home_mcp *state) {
    return state->home_turn && state->action_turn == state->home_turn &&
           state->ack_refused_turn != state->home_turn;
}

int xz_home_mcp_request(xz_home_mcp *state, xz_ws *ws, const char *session,
                     const char *message, size_t length, uint64_t now, int closing) {
    if (!xz_local_mcp_enabled(state) || length > 4096) return 0;
    xz_json_doc doc;
    char id[96], method[40], version[8], envelope_session[96];
    if (xz_json_parse(&doc, message, length)) return 0;
    if (xz_json_object_get(&doc, doc.root, "session_id") >= 0 &&
        (xz_json_get_string(&doc, doc.root, "session_id", envelope_session, sizeof(envelope_session)) ||
         (*envelope_session && strcmp(session, envelope_session)))) return 0;
    int payload = xz_json_object_get(&doc, doc.root, "payload");
    if (xz_json_get_string(&doc, payload, "jsonrpc", version, sizeof(version)) ||
        strcmp(version, "2.0") ||
        xz_json_get_string(&doc, payload, "method", method, sizeof(method)) ||
        starts_with(method, "notifications/")) return 0;
    int params = xz_json_object_get(&doc, payload, "params");
    int meta = xz_json_object_get(&doc, params, "_meta");
    const char *version_key = "io.modelcontextprotocol/protocolVersion";
    int caps = xz_json_object_get(&doc, meta, "io.modelcontextprotocol/clientCapabilities");
    int client = xz_json_object_get(&doc, meta, "io.modelcontextprotocol/clientInfo");
    int discover = !strcmp(method, "server/discover");
    int modern = discover || caps >= 0 || client >= 0 ||
                 xz_json_object_get(&doc, meta, version_key) >= 0 ||
                 xz_json_object_get(&doc, meta, "io.modelcontextprotocol/logLevel") >= 0;
    if (rpc_id(&doc, payload, id + modern, sizeof(id) - (size_t)modern)) return 0;
    if (modern) id[0] = MCP_MODERN_ID;
    if (params >= 0 && doc.tokens[params].type != XZ_JSON_OBJECT)
        return send_result(ws, session, id, "error", "{\"code\":-32602,\"message\":\"Invalid params\"}");
    if (meta >= 0 && doc.tokens[meta].type != XZ_JSON_OBJECT)
        return send_result(ws, session, id, "error", "{\"code\":-32602,\"message\":\"Invalid MCP request metadata\"}");
    if (modern) {
        char peer_version[40];
        if (caps < 0 || doc.tokens[caps].type != XZ_JSON_OBJECT ||
            xz_json_get_string(&doc, meta, version_key, peer_version, sizeof(peer_version)))
            return send_result(ws, session, id, "error",
                "{\"code\":-32602,\"message\":\"Missing or invalid MCP request metadata\"}");
        if (strcmp(peer_version, MCP_MODERN_VERSION)) {
            char quoted[243], error[384];
            if (xz_protocol_quote(quoted, sizeof(quoted), peer_version)) return -1;
            snprintf(error, sizeof(error),
                     "{\"code\":-32022,\"message\":\"Unsupported protocol version\",\"data\":"
                     "{\"supported\":" MCP_SUPPORTED_VERSIONS ",\"requested\":%s}}", quoted);
            return send_result(ws, session, id, "error", error);
        }
        int extensions = xz_json_object_get(&doc, caps, "extensions");
        int client_name = xz_json_object_get(&doc, client, "name");
        int client_version = xz_json_object_get(&doc, client, "version");
        if ((extensions >= 0 && doc.tokens[extensions].type != XZ_JSON_OBJECT) ||
            (client >= 0 && (doc.tokens[client].type != XZ_JSON_OBJECT ||
             client_name < 0 || doc.tokens[client_name].type != XZ_JSON_STRING ||
             client_version < 0 || doc.tokens[client_version].type != XZ_JSON_STRING)))
            return send_result(ws, session, id, "error",
                "{\"code\":-32602,\"message\":\"Invalid MCP client capabilities or identity\"}");
        ++state->modern_requests;
    }
    if (discover)
        return send_result(ws, session, id, "result",
            "{\"supportedVersions\":" MCP_SUPPORTED_VERSIONS
            ",\"capabilities\":{\"tools\":{}},\"ttlMs\":60000,\"cacheScope\":\"private\"}");
    if (!modern && !strcmp(method, "initialize")) {
        return send_result(ws, session, id, "result",
            "{\"protocolVersion\":\"2024-11-05\",\"capabilities\":{\"tools\":{}},"
            "\"serverInfo\":{\"name\":\"LX06 Local MCP\",\"version\":\"1.0\"}}");
    }
    if (!strcmp(method, "tools/list")) {
        char cursor[48] = "";
        if (modern) {
            int user_tools = xz_json_object_get(&doc, params, "withUserTools");
            if (xz_json_object_get(&doc, params, "cursor") >= 0 &&
                xz_json_get_string(&doc, params, "cursor", cursor, sizeof(cursor)))
                return send_result(ws, session, id, "error", "{\"code\":-32602,\"message\":\"Invalid cursor\"}");
            if (user_tools >= 0) {
                const xz_json_token *token = &doc.tokens[user_tools];
                size_t len = token->end - token->start;
                const char *text = doc.source + token->start;
                if (token->type != XZ_JSON_PRIMITIVE ||
                    !((len == 4 && !memcmp(text, "true", 4)) ||
                      (len == 5 && !memcmp(text, "false", 5))))
                    return send_result(ws, session, id, "error",
                        "{\"code\":-32602,\"message\":\"Invalid tool-list parameters\"}");
            }
        }
        return list_tools(state, ws, session, id, modern ? cursor : NULL);
    }
    if (!strcmp(method, "ping")) return send_result(ws, session, id, "result", "{}");
    if (strcmp(method, "tools/call"))
        return send_result(ws, session, id, "error", "{\"code\":-32601,\"message\":\"Method not found\"}");
    if (closing == XZ_MCP_WAITING_FOR_USER)
        return send_result(ws, session, id, "error", "{\"code\":-32000,\"message\":\"等待用户开口\"}");
    char name[48], device[97], action[24], value[XZ_HOME_VALUE_CAP];
    int args = xz_json_object_get(&doc, params, "arguments");
    if (modern && args >= 0 && doc.tokens[args].type != XZ_JSON_OBJECT)
        return send_result(ws, session, id, "error", "{\"code\":-32602,\"message\":\"Invalid tool arguments\"}");
    if (xz_json_get_string(&doc, params, "name", name, sizeof(name)))
        return send_result(ws, session, id, "error", "{\"code\":-32602,\"message\":\"Invalid tool name\"}");
    if (strspn(name, "abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789_.-") == strlen(name))
        strcpy(state->last_tool, name);
    xz_mcp_provider *entry = find_tool(state, name);
    if (state->info_latched) {
        if (state->info_finished || state->info_audio)
            return send_result(ws, session, id, "error", "{\"code\":-32000,\"message\":\"本轮已处理，无需重复播报\"}");
        if (entry && entry == state->info_selected) {
            if (entry == state->info_entry && entry->pid) {
                if (!*entry->id) { strcpy(entry->id, id); return 0; }
                if (!strcmp(entry->id, id)) return 0;
                for (unsigned i = 0; i < entry->joined_count; ++i)
                    if (!strcmp(entry->joined_ids[i], id)) return 0;
                if (entry->joined_count < 3) {
                    strcpy(entry->joined_ids[entry->joined_count++], id);
                    return 0;
                }
            } else {
                if (!state->info_delivered) state->info_deadline = entry->accepted ? now + 12000 : now;
                state->info_delivered = 1;
                return send_info_result(state, ws, session, id);
            }
        }
        return send_result(ws, session, id, "error", "{\"code\":-32000,\"message\":\"本轮由本机查询处理\"}");
    }
    if (closing == XZ_MCP_ONLY_MUSIC_RESULT &&
        (!entry || strcmp(name, MUSIC_TOOL)))
        return send_result(ws, session, id, "error", "{\"code\":-32000,\"message\":\"等待用户的新指令\"}");
    if (entry) {
        if (*state->channel_utterance && !channel_match(entry, state->channel_utterance))
            return send_result(ws, session, id, "error",
                               "{\"code\":-32000,\"message\":\"本轮原话未匹配本机 MCP 通道词\"}");
        entry->weather_day = -1;
        if (!strcmp(name, WEATHER_TOOL)) {
            char day[32];
            if (!xz_json_get_string(&doc, args, "day", day, sizeof(day))) {
                if (!strcmp(day, "today")) entry->weather_day = 0;
                else if (!strcmp(day, "tomorrow")) entry->weather_day = 1;
                else if (!strcmp(day, "day_after")) entry->weather_day = 2;
            }
        }
        char query[257] = "", command[16] = "";
        int valid = 1;
        if (!strcmp(name, VOLUME_TOOL)) {
            strcpy(command, "set");
            if (xz_json_object_get(&doc, args, "action") >= 0)
                valid = !xz_json_get_string(&doc, args, "action", command, sizeof(command));
            if (valid && strcmp(command, "get")) {
                int level = 0;
                int relative = !strcmp(command, "adjust");
                valid = (relative || !strcmp(command, "set")) &&
                    !xz_json_get_int(&doc, args, "volume", &level) &&
                    level >= (relative ? -100 : 0) && level <= 100;
                if (valid) (void)snprintf(query, sizeof(query), "%d", level);
            }
        } else if (!strcmp(name, MUSIC_TOOL)) {
            valid = !xz_json_get_string(&doc, args, "action", command, sizeof(command)) &&
                    (!strcmp(command, "play") || !strcmp(command, "stop") ||
                     !strcmp(command, "next") || !strcmp(command, "previous") ||
                     !strcmp(command, "replay") || !strcmp(command, "resume") || !strcmp(command, "mode"));
        }
        if (!strcmp(name, WEATHER_TOOL)) {
            if (xz_json_object_get(&doc, args, "query") >= 0)
                valid = !xz_json_get_string(&doc, args, "query", query, sizeof(query)) &&
                        !strpbrk(query, "\r\n\t");
        } else if (strcmp(name, VOLUME_TOOL) && strcmp(command, "stop") && strcmp(command, "next") &&
            strcmp(command, "previous") && strcmp(command, "replay"))
            valid = valid && !xz_json_get_string(&doc, args, "query", query, sizeof(query)) &&
                    *query && !strpbrk(query, "\r\n\t");
        if (!valid)
            return send_result(ws, session, id, "error", "{\"code\":-32602,\"message\":\"Invalid tool arguments\"}");
        if (closing == XZ_MCP_ONLY_MUSIC_RESULT) {
            if (!entry->local_music_feedback || strcmp(command, "play") ||
                strcmp(entry->command, command) || entry->pid || !entry->completed_at ||
                now - entry->completed_at > 8000 || !state->music_notice[0])
                return send_result(ws, session, id, "error", "{\"code\":-32000,\"message\":\"等待用户的新指令\"}");
            int result = send_local_result(ws, session, id, 1, entry->result_message);
            if (!result) state->music_notice_uses_tool = 1;
            return result;
        }
        if (!strcmp(name, MUSIC_TOOL) && entry->voice_request && music_shuffle_word(state->music_voice_query) &&
            music_shuffle_word(query) &&
            (!strcmp(command, "play") || !strcmp(command, "mode")) &&
            (!strcmp(entry->command, "play") || !strcmp(entry->command, "mode"))) {
            /* The cloud can call either verb for the same spoken shuffle. */
            strcpy(command, entry->command);
        }
        if (!closing && (!strcmp(name, VOLUME_TOOL) || !strcmp(name, MUSIC_TOOL)) &&
            *entry->id && !strcmp(entry->id, id)) {
            if (entry->pid) return 0;
            if ((entry->early_reply || entry->skip_title_sent || entry->music_progress_replied) &&
                entry->completed_at && now - entry->completed_at <= 8000) return 0;
            if (entry->completed_at && now - entry->completed_at <= 8000)
                return send_local_result(ws, session, id, entry->accepted ||
                    (entry->local_music_feedback && *state->music_notice), entry->result_message);
        }
        if (!closing && entry->voice_request && !strcmp(entry->command, command)) {
            /* Same spoken turn: one device operation even when the cloud
               rewrites the title or retries before the player confirms it. */
            if (entry->early_reply && entry->pid) {
                if (!strcmp(command, "play"))
                    remember_music_correction(entry, state->music_voice_query, query);
                if (*entry->id) {
                    if (!strcmp(entry->id, id)) return 0;
                    return send_local_result(ws, session, id, 1, "歌曲已在准备中，无需回复或重复点歌。");
                }
                strcpy(entry->id, id);
                return music_preparing(ws, session, id);
            }
            if (entry->skip_title_enabled && !*entry->id &&
                (entry->pid || (entry->accepted && entry->completed_at && now - entry->completed_at <= 8000))) {
                strcpy(entry->id, id);
                return send_music_skip_title(entry, ws, session);
            }
            if (entry->skip_title_sent)
                return send_local_result(ws, session, id, 1, "同一次切歌已提交，无需重复播报。");
            if (entry->pid && entry->joined_count < sizeof(entry->joined_ids) / sizeof(entry->joined_ids[0])) {
                strcpy(entry->joined_ids[entry->joined_count++], id);
                return 0;
            }
            if (!entry->pid && entry->completed_at && now - entry->completed_at <= 8000)
                return send_local_result(ws, session, id, entry->accepted ||
                    (entry->local_music_feedback && *state->music_notice), entry->result_message);
        }
        if (closing || entry->pid)
            return send_result(ws, session, id, "error", "{\"code\":-32000,\"message\":\"Tool is busy\"}");
        int music_play = !strcmp(name, MUSIC_TOOL) && !strcmp(command, "play");
        int spoken_play = music_play && *state->music_voice_query && now - state->music_voice_at <= 15000;
        if (spoken_play)
            strcpy(query, state->music_voice_query);
        if (start_local(entry, ws->fd, command, query, id, now))
            return send_result(ws, session, id, "error", "{\"code\":-32001,\"message\":\"Local script unavailable\"}");
        if (spoken_play) entry->voice_request = 1;
        if (entry->early_reply) return music_preparing(ws, session, id);
        return 0;
    }
    int query_tool = !strcmp(name, QUERY_TOOL);
    if (!state->provider || (!query_tool && strcmp(name, HOME_TOOL)))
        return send_result(ws, session, id, "error", "{\"code\":-32602,\"message\":\"无效的设备名或操作\"}");
    int batch = xz_json_object_get(&doc, args, "actions");
    /* A mixed batch may take longer than the window for starting a new
     * action. Keep serving its query result to calls from the same turn. */
    const unsigned result_turn = ORIGINAL_MIXED | ORIGINAL_DIALOGUE;
    int active_mixed = !closing && state->mixed_original && state->native_context &&
                       current_action(state) && now < state->deadline &&
                       !strcmp(state->action, "native") && !strcmp(state->value, state->ack_user_text) &&
                       (home_original_text(state->value) & result_turn);
    unsigned original = 0;
    if (state->mixed_original && state->native_context && state->home_turn && now - state->home_turn <= 15000)
        original = home_original_text(state->ack_user_text);
    int original_mixed = active_mixed || (original & result_turn) != 0;
    int original_hvac = state->ordered_hvac && (original & ORIGINAL_ORDERED_HVAC);
    int voice_native = state->native_context && state->from_voice && state->home_turn &&
                       now - state->home_turn <= 15000 && state->action_turn == state->home_turn &&
                       !strcmp(state->action, "native") && !strcmp(state->value, state->ack_user_text);
    int configured = state->mixed_home && state->home_turn && now - state->home_turn <= 15000 &&
                     configured_query_names(state->provider, NULL, 0, state->ack_user_text);
    if (active_mixed) {
        strcpy(action, "native");
    } else if (configured) {
        strcpy(action, "query_manual");
        strcpy(device, "MCP通道词");
        value[0] = '\0';
    } else if (original_mixed || ((original_hvac || voice_native || (original & ORIGINAL_COMMANDS)) && !query_tool)) {
        strcpy(action, "native");
    } else if (query_tool) {
        return send_local_result(ws, session, id, 0, "本轮没有匹配已配置的小爱查询，请按普通对话处理。");
    } else if (state->mixed_home && state->home_turn && now - state->home_turn <= 15000 &&
               batch < 0 && spoken_scene(state->ack_user_text, device)) {
        strcpy(action, "scene");
        value[0] = '\0';
    } else if (batch >= 0) {
        if (!state->require_ack || !state->native_context || doc.tokens[args].first_child < 0 ||
            doc.tokens[doc.tokens[args].first_child].next_sibling != batch || doc.tokens[batch].next_sibling >= 0 ||
            decode_batch(&doc, batch, state, value))
            return send_result(ws, session, id, "error", "{\"code\":-32602,\"message\":\"多项操作格式无效，未执行\"}");
        strcpy(action, "batch");
        strcpy(device, "多项设备");
    } else if (decode_action(&doc, args, state, device, action, value))
        return send_result(ws, session, id, "error", "{\"code\":-32602,\"message\":\"无效的设备名或操作\"}");
    if (!strcmp(action, "native")) {
        if (!state->native_context || !state->home_turn ||
            (!active_mixed && now - state->home_turn > 15000) || !state->ack_user_text[0])
            return send_local_result(ws, session, id, 0, "没有本轮可转发的用户原话，未执行。");
        strcpy(device, "当前房间");
        strcpy(value, state->ack_user_text);
    } else if (!strcmp(action, "manual") || !strcmp(action, "query_manual")) {
        if (!state->require_ack || !state->native_context ||
            (strcmp(device, "手动操作词") && strcmp(device, "MCP通道词")) ||
            !state->home_turn || now - state->home_turn > 15000 || !state->ack_user_text[0])
            return send_local_result(ws, session, id, 0, "没有本轮可匹配的 MCP 通道词，未执行。");
    }
    if (!closing && voice_native && !strcmp(action, "native") && !active_mixed)
        return send_local_result(ws, session, id, 1,
            "本轮指令已提交。用自己的话简短回应，已回应时无需重复播报。");
    if (result_waits_for_ack(state, action, value) && *state->id && !strcmp(state->id, id) &&
        (closing || !current_action(state) || state->pid || state->result_pending)) return 0;
    if (!closing && (!result_waits_for_ack(state, action, value) || current_action(state)) &&
        (active_mixed || same_action(state, device, action, value, now)) &&
        (state->from_voice || (*state->id && !strcmp(state->id, id)) ||
         ((state->require_ack || state->native_context) && state->home_turn && state->action_turn == state->home_turn))) {
        if (!state->pid && !state->result_pending) return action_result(state, ws, session, id);
        if (!*state->id) {
            strcpy(state->id, id);
            return 0;
        }
        if (!strcmp(state->id, id)) return 0;
        for (unsigned i = 0; i < state->joined_count; i++)
            if (!strcmp(state->joined_ids[i], id)) return 0;
        if (state->joined_count < sizeof(state->joined_ids) / sizeof(state->joined_ids[0])) {
            strcpy(state->joined_ids[state->joined_count++], id);
            return 0;
        }
    }
    if (closing || state->pid || (state->result_pending && current_action(state)) || now < state->next_call)
        return send_result(ws, session, id, "error", "{\"code\":-32000,\"message\":\"当前无法接收新的设备操作\"}");
    if (state->native_context && (!state->home_turn || now - state->home_turn > 15000 || state->action_turn == state->home_turn))
        return send_local_result(ws, session, id, 0, "本轮没有新的用户操作，不会重复执行。");
    if (result_waits_for_ack(state, action, value) && !state->parallel_ack) {
        if (state->ack_wait_until) {
            if (state->ack_wait_turn != state->home_turn)
                return send_local_result(ws, session, id, 0, "上一轮请求正在取消，请稍后重试。");
            if (!strcmp(id, state->ack_id)) return 0;
            for (unsigned i = 0; i < state->ack_joined_count; i++)
                if (!strcmp(id, state->ack_joined_ids[i])) return 0;
            if (!strcmp(device, state->ack_device) && !strcmp(action, state->ack_action) &&
                !strcmp(value, state->ack_value) && state->ack_joined_count < 3) {
                strcpy(state->ack_joined_ids[state->ack_joined_count++], id);
                return 0;
            }
            return send_local_result(ws, session, id, 0, "本轮已经有一个设备请求，未执行额外操作。");
        }
        if (!state->home_turn || now - state->home_turn > 12000 ||
            state->ack_refused_turn == state->home_turn || state->action_turn == state->home_turn)
            return send_local_result(ws, session, id, 0, "本轮没有可执行的新设备请求。");
        strcpy(state->ack_id, id);
        strcpy(state->ack_device, device);
        strcpy(state->ack_action, action);
        strcpy(state->ack_value, value);
        state->ack_wait_turn = state->home_turn;
        state->ack_joined_count = 0;
        state->ack_wait_until = now + 850;
        if (state->ack_sentence_turn == state->home_turn) state->ack_wait_until = now + 2500;
        if (state->ack_wait_until > state->home_turn + 12000)
            state->ack_wait_until = state->home_turn + 12000;
        return 0;
    }
    if (result_waits_for_ack(state, action, value) &&
        (!state->home_turn || now - state->home_turn > 12000 || state->ack_refused_turn == state->home_turn))
        return send_local_result(ws, session, id, 0, "本轮没有可执行的新设备请求。");
    if (start_request(state, ws->fd, action, device, value, id, now))
        return send_result(ws, session, id, "error", "{\"code\":-32001,\"message\":\"智能家居脚本不可用\"}");
    if (state->require_ack || state->native_context) state->action_turn = state->home_turn;
    if (state->forward_ack)
        return send_local_result(ws, session, id, 1,
            "已开始提交指令。请用自己的话简短接话，不要等待结果、再次发送或追加完成播报。");
    return 0;
}

static void close_dispatch_gate(xz_home_mcp *state, int allow) {
    if (state->dispatch_gate < 0) return;
    if (allow) {
        ssize_t n;
        do n = send(state->dispatch_gate, "1\n", 2, MSG_NOSIGNAL); while (n < 0 && errno == EINTR);
    }
    close(state->dispatch_gate);
    state->dispatch_gate = -1;
}

static void close_home(xz_home_mcp *state) {
    if (!state->pid) return;
    close_dispatch_gate(state, 0);
    if (kill(-state->pid, SIGKILL)) (void)kill(state->pid, SIGKILL);
    while (waitpid(state->pid, NULL, 0) < 0 && errno == EINTR) {}
    close(state->fd);
    state->pid = 0;
}

void xz_home_mcp_close(xz_home_mcp *state) {
    close_home(state);
    for (unsigned i = 0; i < state->provider_count; i++) close_local(&state->providers[i]);
}

int xz_home_mcp_poll(xz_home_mcp *state, xz_ws *ws, const char *session, uint64_t now) {
    for (unsigned i = 0; i < state->provider_count; i++)
        if (poll_local(state, &state->providers[i], ws, session, now)) return -1;
    if (state->result_pending && !current_action(state)) state->result_pending = 0;
    if (state->parallel_ack && state->parallel_wait_until &&
        (state->pid || state->result_pending)) {
        if (!current_action(state)) {
            close_home(state);
            state->parallel_wait_until = 0;
            return 0;
        }
        uint64_t until = parallel_ack_wait_until(state);
        if (state->pid && state->dispatch_gate >= 0) {
            /* Only an explicitly bound local script reads the gate. Native
             * requests run immediately, including native manual bindings. */
            int explicit_mixed = state->mixed_original && !strcmp(state->action, "native") &&
                                 !strcmp(state->value, state->ack_user_text) &&
                                 mixed_original_text(state->value);
            if (state->from_voice && (home_original_text(state->value) & ORIGINAL_CLEAR_MIX)) {
                /* Only native controls start on recognition. Keep script
                 * permissions tied to a tool call for this same turn. */
                until = state->action_turn + 12000;
                explicit_mixed = *state->id != '\0';
            }
            if (explicit_mixed || home_ack_ready(state, state->action, state->device, now))
                close_dispatch_gate(state, 1);
            else if (now >= until) close_dispatch_gate(state, 0);
        }
        if (xz_home_mcp_ack_audio_expired(state, now))
            state->ack_fallback = 1;
    }
    if (state->ack_wait_until && !state->pid && !state->result_pending) {
        int current = state->ack_wait_turn == state->home_turn &&
                      state->ack_refused_turn != state->home_turn;
        int spoken = current && home_ack_ready(state, state->ack_action, state->ack_device, now);
        int timed_out = now >= state->ack_wait_until;
        if (current && (spoken || timed_out)) {
            /* Keep the original RPC open. Some gateways cannot produce audio
             * before a tool completes; they get the real result directly. */
            state->ack_wait_until = 0;
            state->action_turn = state->home_turn;
            state->ack_fallback = !spoken;
            if (start_request(state, ws->fd, state->ack_action, state->ack_device,
                              state->ack_value, state->ack_id, now)) {
                strcpy(state->id, state->ack_id);
                strcpy(state->action, state->ack_action);
                strcpy(state->device, state->ack_device);
                strcpy(state->value, state->ack_value);
                state->requested_at = now;
                state->accepted = 0;
                state->ack_fallback = 1;
                strcpy(state->result_message, "智能家居脚本不可用，未执行。");
                state->result_pending = 1;
            }
            state->joined_count = state->ack_joined_count;
            memcpy(state->joined_ids, state->ack_joined_ids, sizeof(state->joined_ids));
        } else if (!current) {
            state->ack_wait_until = 0;
            const char *message = "该请求已取消或被新的一轮对话替换，未执行。";
            if (send_local_result(ws, session, state->ack_id, 0, message)) return -1;
            for (unsigned i = 0; i < state->ack_joined_count; i++)
                if (send_local_result(ws, session, state->ack_joined_ids[i], 0, message)) return -1;
        }
    }
    if (state->pid) {
        /* The pipe is small and nonblocking. Poll in the voice loop while ubus waits. */
        size_t room = sizeof(state->reply) - state->used;
        if (room) {
            ssize_t n = read(state->fd, state->reply + state->used, room);
            if (n > 0) state->used += (size_t)n;
        }
        int status, accepted = 0;
        pid_t done = waitpid(state->pid, &status, WNOHANG);
        if (!done && now < state->deadline) return 0;
        if (done < 0 && errno == EINTR) return 0;
        if (done > 0 && WIFEXITED(status) && WEXITSTATUS(status) == 0 &&
            state->used < sizeof(state->reply)) {
            /* The child may have written between our first read and waitpid. */
            ssize_t n = read(state->fd, state->reply + state->used, sizeof(state->reply) - state->used);
            if (n > 0) state->used += (size_t)n;
            if (state->used < sizeof(state->reply)) {
                xz_json_doc doc;
                int code;
                if (!xz_json_parse(&doc, state->reply, state->used) &&
                    !xz_json_get_int(&doc, doc.root, "code", &code)) {
                    accepted = code == 0;
                    state->adapter_code = code;
                    const char *field = state->mixed_home && strcmp(state->action, "inventory") ?
                                        "query_message" : "message";
                    (void)xz_json_get_string(&doc, doc.root, field, state->result_message,
                                             sizeof(state->result_message));
                    if (!strcmp(field, "query_message") && *state->result_message)
                        accepted = 1;
                    int end_dialog = 0;
                    if (accepted && !xz_json_get_int(&doc, doc.root, "end_dialog", &end_dialog) &&
                        end_dialog == 1)
                        state->home_end_dialog = 1;
                }
            }
        }
        if (done) {
            close_dispatch_gate(state, 0);
            close(state->fd);
            state->pid = 0;
        } else close_home(state);
        state->accepted = accepted;
        if (!*state->result_message) {
            if (state->mixed_home && strcmp(state->action, "inventory")) {
                int query = home_needs_result(state, state->action, state->value);
                int dialogue = !strcmp(state->action, "native") &&
                               (home_original_text(state->value) & ORIGINAL_DIALOGUE);
                if (!dialogue || home_raw_query(state->value))
                    strcpy(state->result_message, query ? "未收到可核对的查询结果。" :
                           "本轮指令已接收。用自己的话简短接话即可。已接话时无需再播报或重复执行。");
                if (!query) state->accepted = 1;
            } else {
                strcpy(state->result_message, accepted ? "已受理，设备执行结果未返回。" : "未收到有效的米家操作结果。");
            }
        }
        if (result_waits_for_ack(state, state->action, state->value) && !current_action(state)) return 0;
        state->result_pending = 1;
    }
    if (!state->result_pending || (result_waits_for_ack(state, state->action, state->value) &&
        !state->ack_fallback && !state->ack_drained &&
        (state->parallel_ack || now - state->requested_at < 5000))) return 0;
    state->result_pending = 0;
    state->parallel_wait_until = 0;
    if (!state->forward_ack && action_result(state, ws, session, state->id)) return -1;
    for (unsigned i = 0; i < state->joined_count; i++)
        if (action_result(state, ws, session, state->joined_ids[i])) return -1;
    state->results_sent++;
    if (state->home_end_dialog) {
        state->home_end_dialog = 0;
        if (state->accepted) {
            state->home_handoff = 1;
            state->home_handoff_had_ack = state->ack_drained &&
                !home_needs_result(state, state->action, state->value);
        }
    }
    return 0;
}
