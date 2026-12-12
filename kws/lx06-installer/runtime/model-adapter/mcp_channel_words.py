"""Shared channel settings for weather, news, calendar and story scripts."""

SETTINGS = {
    "weather": {
        "mcp": "今天天气怎么样,明天天气怎么样,今天下雨吗,明天下雨吗,查天气,"
               "^(请|请问|帮我|请帮我|给我)?(查(一下|一查|询)?|看看)?"
               "(.*)?(天气(预报|怎么样|怎样|如何|情况)?|气温(多少|怎么样)?|"
               "会不会下雨|会下雨(吗)?|下不下雨|下雨(了)?(吗|嘛|么|没有|了没)|"
               "要不要带伞|需要带伞(吗)?|要带伞(吗)?|会下雪(吗)?|下雪吗|冷不冷|热不热|几度|多少度)"
               "(吗|呢|呀|啊|吧)?$",
    },
    "news": {
        "mcp": "今天有什么新闻,今日新闻,今天的新闻,科技新闻,财经新闻,国际新闻,国内新闻,体育新闻,"
               "^.*(新闻|头条|热点|要闻|热搜|最新消息|发生了什么大事)(吗|呢|吧)?$,"
               "^(联网搜|实时搜|实时查|今天金价|今天汇率).*$,"
               "^((请|麻烦)?帮我|请|给我)?查(一下|一查|查|询).*(价格|报价|行情|币价|金价|汇率|股价|"
               "比分|赛果|比赛结果|资料|简介|是什么意思|是什么|是谁).*$",
    },
    "time": {
        "mcp": "现在几点,现在几点了,报时,今天几号,今天周几,今天星期几,"
               "^.*(几点了|几点钟|现在几点|现在是几点|现在什么时间|当前时间|现在时间|报时|日期|几月几|几号|星期几|"
               "周几|礼拜几|农历|阴历|黄历|万年历|宜忌|冲煞|星座|节气|时辰|闰月|闰年|干支|春节|端午|中秋|"
               "清明|冬至|元旦|什么节日).*$",
    },
    "story": {
        "mcp": "讲故事,讲个故事,听故事,睡前故事,儿童故事,童话故事,成语故事,下一个故事,上一个故事,"
               "换个故事,再讲一遍,故事循环,取消故事循环,停止讲故事,别讲故事了,"
               "^.*(讲|说|听|放|播放|来).*(故事)$",
    },
}

MATCH_SH = r"""
mcp_channel_match() {
    rules=$1
    utterance=$(printf '%s' "$2" | sed -E 's/^[[:space:]]+//; s/(。|！|？|，|、|[[:space:]?!.,])+$//')
    [ -n "$utterance" ] || return 1
    while [ -n "$rules" ]; do
        rule=DOLLAR{rules%%,*}
        if [ "$rules" = "$rule" ]; then rules=; else rules=DOLLAR{rules#*,}; fi
        case "$rule" in
            '^'*'$') printf '%s\n' "$utterance" | grep -Eq -e "$rule" && return 0;;
            '') ;;
            *) [ "$utterance" = "$rule" ] && return 0;;
        esac
    done
    return 1
}
""".replace("DOLLAR", "$")

MATCH_BRANCH = r"""
if [ "DOLLAR{1:-}" = --mcp-match ]; then
    [ "$#" -eq 2 ] || exit 2
    config=$("$SETTINGS" show "$0") || exit 2
    rules=$(printf '%s' "$config" | jsonfilter -e '@.values.mcp_channel_words') || exit 2
    rules=$(printf '%s' "$rules" | sed 's/，/,/g')
    if mcp_channel_match "$rules" "$2"; then printf 'match\n'; exit 0; fi
    exit 1
fi
""".replace("DOLLAR", "$")

OFFICIAL_SPEECH = r"""
official_reply() {
    text=$(printf '%s' "$1" | "$TOOL" get message) || return 1
    [ -n "$text" ] || return 1
    text=$(printf '%s' "$text" | "$TOOL" clip 240) || return 1
    quoted=$(printf '%s' "$text" | "$TOOL" quote) || return 1
    request=$(printf '{"text":%s,"play":1,"save":0}' "$quoted")
    output=$(ubus -t 8 call mibrain text_to_speech "$request") || return 1
    [ "$(printf '%s' "$output" | jsonfilter -e '@.code')" = 0 ] || return 1
    printf '[回复] %s\n' "$text"
}
"""

OFFICIAL_SWITCHES = {
    "weather": ("official_weather", "小爱天气"),
    "time": ("official_time", "小爱万年历"),
    "news": ("official_news", "小爱新闻"),
}

def channel_fields(kind):
    data = SETTINGS[kind]
    fields = [{
        "name": "mcp_channel_words", "label": "MCP 通道词", "type": "text", "maxBytes": 760,
        "default": data["mcp"], "placeholder": "逗号分隔，支持完整问句和以 ^ 开头、$ 结尾的正则。留空关闭。",
    }]
    if kind in OFFICIAL_SWITCHES:
        key, label = OFFICIAL_SWITCHES[kind]
        fields[0]["label"] = "通道词（MCP / 小爱共用）"
        fields.append({
            "name": key, "env": key.upper(), "label": f"{label}（打开小爱也会用该插件）",
            "type": "checkbox", "widget": "switch", "default": "false",
        })
    return fields

def channel_headers(kind):
    data = SETTINGS[kind]
    head = "# LX06-MCP-CHANNEL-WORDS: " + data["mcp"] + "\n"
    if kind in OFFICIAL_SWITCHES:
        head += f"# LX06-OFFICIAL-MCP: {kind}\n"
    return head

def add_channel_fields(schema, kind):
    fields = channel_fields(kind)
    schema["fields"].extend(fields)
    names = [field["name"] for field in fields]
    for action in schema["actions"]:
        if action["id"] == "save":
            action["fields"].extend(names)
    if "flow" in schema:
        schema["flow"]["steps"][0]["fields"].extend(names)

def channel_shell():
    return MATCH_SH + MATCH_BRANCH


def official_handler(kind):
    block = r"""
if [ "DOLLAR{1:-}" = --official-command ]; then
    [ "$#" -eq 2 ] && [ -n "$2" ] || exit 2
    case "DOLLAR{CHANNEL_SWITCH:-false}" in true|1) ;; *) exit 2;; esac
    ensure_helper || exit 1
    query=$2
    MAKE_REQUEST
    out=$(printf '%s' "$request" | CALL_HELPER) || exit 1
    official_reply "$out"
    exit $?
fi
""".replace("DOLLAR", "$")
    if kind == "weather":
        make = r"""
    day=today
    case "$query" in *明天*|*明日*) day=tomorrow;; *后天*|*後天*) day=day_after;; esac
    case "$query" in
        *天气*|*气温*|*下雨*|*多少度*)
            city=$(printf '%s' "$query" | sed -E 's/(天气怎么样|天气如何|天气预报|天气|气温|今天|明天|后天|今日|明日|怎么样|下雨吗|多少度|查询|查一下|查|？|\?|。|[[:space:]])//g');;
        *) city=;;
    esac
    quoted=$(printf '%s' "$city" | "$TOOL" quote) || exit 1
    request=$(printf '{"city":%s,"day":"%s"}' "$quoted" "$day")"""
        call = 'DB_WEATHER_CITY="$(effective_city)" "$HELPER" --weather'
    else:
        make = r"""
    quoted=$(printf '%s' "$query" | "$TOOL" quote) || exit 1
    request=$(printf '{"query":%s}' "$quoted")"""
        call = '"$HELPER" --' + kind
    return OFFICIAL_SPEECH + (block.replace("    MAKE_REQUEST", make.strip("\n"))
                             .replace("CALL_HELPER", call)
                             .replace("CHANNEL_SWITCH", OFFICIAL_SWITCHES[kind][0].upper()))
