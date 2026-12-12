#!/bin/sh
# LX06-LOG-NAME: 网络搜索
# LX06-SCRIPT-VERSION: @VERSION@
# LX06-RUN: root
# LX06-MCP-TOOL: self.news.search
# LX06-MCP-DESCRIPTION: 查天气、时间、农历、新闻或资料。query 填原话，直接播报结果。
# LX06-OFFICIAL-MCP: news
# LX06-MCP-CHANNEL-WORDS: @CHANNEL_WORDS@
# LX06-EXTENSION-BEGIN
# @SCHEMA@
# LX06-EXTENSION-END
set -eu
umask 077

SETTINGS=/usr/lib/lx06/script-settings
TOOL=/usr/bin/lx06-model-tool
APP=/data/lx06/apps/news_mcp.sh

@WEB_EMIT@

@CALENDAR_EMIT@

helper_path() (
    local name=$1 expected=$2 emit=$3 root=/tmp/lx06-network-search dir tmp
    mkdir -m 700 "$root" 2>/dev/null || :
    [ -d "$root" ] && [ -O "$root" ] && [ ! -L "$root" ] || exit 1
    dir=$root/$expected
    mkdir -m 700 "$dir" 2>/dev/null || :
    [ -d "$dir" ] && [ -O "$dir" ] && [ ! -L "$dir" ] || exit 1
    if [ ! -x "$dir/$name" ]; then
        tmp=$(mktemp "$dir/.helper.XXXXXX") || exit 1
        trap "rm -f '$tmp'" EXIT
        "$emit" | gzip -dc >"$tmp" || exit 1
        printf '%s  %s\n' "$expected" "$tmp" | sha256sum -c - >/dev/null || exit 1
        chmod 700 "$tmp" && mv -f "$tmp" "$dir/$name" || exit 1
    fi
    [ -f "$dir/$name" ] && [ -O "$dir/$name" ] && [ ! -L "$dir/$name" ] || exit 1
    printf '%s\n' "$dir/$name"
)

@CHANNEL_MATCHER@

@OFFICIAL_SPEECH@

quote() { printf '%s' "$1" | "$TOOL" quote; }

query_helper() (
    local trace log_dir=/tmp/lx06-keeper-logs line size status=0
    local log=$log_dir/news_mcp.sh.log
    if ! trace=$(mktemp /tmp/lx06-network-cache-log.XXXXXX); then
        "$@"
        exit $?
    fi
    trap "rm -f '$trace'" EXIT
    LX06_NETWORK_SEARCH_TRACE=1 "$@" 2>"$trace" || status=$?
    if [ -s "$trace" ]; then
        (
            mkdir -m 700 "/tmp/lx06-keeper-logs" 2>/dev/null || :
            [ -d "$log_dir" ] && [ -O "$log_dir" ] && [ ! -L "$log_dir" ] || exit 0
            [ ! -L "$log" ] || exit 0
            if [ -e "$log" ]; then
                [ -f "$log" ] && [ -O "$log" ] || exit 0
                size=$(wc -c <"$log") || size=0
                [ "$size" -le 60000 ] || mv -f "$log" "$log.1" || exit 0
            fi
            while IFS= read -r line; do
                case "$line" in
                    'LX06_CACHE_TRACE '*) printf '%s [信息] %s\n' "$(date '+%Y-%m-%d %H:%M:%S')" "${line#LX06_CACHE_TRACE }";;
                esac
            done <"$trace" >>"$log"
        ) 2>/dev/null || :
    fi
    exit "$status"
)

# Topical news takes priority when the subject itself mentions weather or a
# holiday. Plain forecast and date questions go to their dedicated providers.
search_kind() {
    case "$1" in
        *新闻*|*头条*|*热点*|*热搜*|*要闻*|*最新消息*) printf 'news\n';;
        *营业时间*|*开放时间*|*开放日期*|*开馆*|*闭馆*|*上映*|*开售*|*发售*|*比赛时间*|*航班*|*车次*) printf 'news\n';;
        *天气*|*气温*|*下雨*|*降雨*|*下雪*|*降雪*|*带伞*|*冷不冷*|*热不热*|*几度*|*多少度*) printf 'weather\n';;
        *几点*|*报时*|*当前时间*|*现在时间*|*现在什么时间*|*日期*|*几月几*|*几号*|*星期几*|*周几*|*礼拜几*|*农历*|*阴历*|*公历*|*阳历*|*万年历*|*黄历*|*宜忌*|*冲煞*|*节气*|*星座*|*时辰*|*闰月*|*闰年*|*干支*|*生肖*|*春节*|*清明*|*端午*|*中秋*|*冬至*|*元旦*|*节日*|*什么日子*|*哪天过年*) printf 'time\n';;
        *) printf 'news\n';;
    esac
}

weather_request() {
    local query=$1 city day quoted stamp now offset target
    # Some assistants expand "明天" to a calendar date before calling the tool.
    case "$query" in
        *[0-9]月[0-9]*|*[0-9]-[0-9]*-[0-9]*|*[0-9]/[0-9]*/[0-9]*)
            stamp=$(printf '%s' "$query" | sed -nE 's/年|月|\//-/g; s/.*([0-9]{4})-0?([0-9]{1,2})-0?([0-9]{1,2})(日|号)?.*/\1-\2-\3/p')
            [ -n "$stamp" ] || stamp=$(printf '%s' "$query" | sed -nE 's/^[^0-9]*0?([0-9]{1,2})月0?([0-9]{1,2})(日|号)?.*/\1-\2/p')
            now=$(date +%s) || return 1
            target=
            for offset in 0 1 2; do
                set -- $(date -d "@$((now + offset * 86400))" '+%Y %m %d')
                case "$stamp" in
                    "$1-${2#0}-${3#0}"|"${2#0}-${3#0}")
                        case "$offset" in 0) target=今天;; 1) target=明天;; 2) target=后天;; esac
                        break;;
                esac
            done
            [ -n "$target" ] || return 2
            query=$(printf '%s' "$query" | sed -E "s/([0-9]{4}(年|\/|-))?[0-9]{1,2}(月|\/|-)[0-9]{1,2}(日|号)?/$target/");;
        *大后天*|*昨天*|*前天*) return 2;;
    esac
    case "$query" in
        *未来*|*接下来*|*这几天*|*三天*|*一周*|*今天*明天*) day=forecast;;
        *后天*|*後天*) day=day_after;;
        *明天*|*明日*) day=tomorrow;;
        *) day=today;;
    esac
    city=$(printf '%s' "$query" | sed -E \
        -e 's/^((请|麻烦|能不能)?帮我|请问|请|给我|告诉我|我想知道)?(查一下|查一查|查查|查|查询|看一下|看看|搜索一下|搜索|搜一下|播报|预报)?([[:space:]:,]|，|：)*//' \
        -e 's/^(今天|今日|明天|明日|后天|後天|现在|当地|本地|我这里|我这儿|未来三天|未来几天|未来|接下来几天|这几天)+//' \
        -e 's/(今天|今日|明天|明日|后天|後天|未来三天|未来几天|未来|接下来几天|这几天|现在|当地|本地|我这里|我这儿|的)*(天气.*|气温.*|会不会下雨.*|会下雨.*|下不下雨.*|下雨.*|降雨.*|会下雪.*|下雪.*|降雪.*|要不要带伞.*|需要带伞.*|带不带伞.*|带伞.*|冷不冷.*|热不热.*|多少度.*|几度.*)$//' \
        -e 's/^[[:space:]]+|([[:space:]?!]|，|、|。|！|？)+$//g')
    quoted=$(quote "$city") || return 1
    printf '{"city":%s,"day":"%s"}' "$quoted" "$day"
}

calendar_backup() {
    local query=$1 today shift_days=0 sample helper
    case "$query" in
        *几点*|*报时*|*当前时间*|*现在时间*)
            sample=$(date '+现在是%H点%M分。') || return 1
            printf '{"code":0,"message":%s}\n' "$(quote "$sample")"
            return;;
    esac
    # The online source supplies Gregorian-to-lunar conversion only.
    case "$query" in
        *节气*|*宜忌*|*春节*|*节日*|*冲煞*|*黄历*|*星座*|*闰月*|*闰年*|*哪天*) return 1;;
    esac
    case "$query" in
        *后天*|*後天*) shift_days=2;;
        *明天*|*明日*) shift_days=1;;
        *昨天*|*昨日*) shift_days=-1;;
        *今天*|*今日*|*现在*|*农历*|*阴历*|*几号*|*日期*) ;;
        *) return 1;;
    esac
    # Leave exact-date and lunar-to-Gregorian questions to the primary parser.
    case "$query" in *[0-9]年*|*[0-9]月*|*初一*|*初二*|*十五*|*下周*|*上周*) return 1;; esac
    today=$(date +%s) || return 1
    sample=$(date -d "@$((today + shift_days * 86400))" +%F) || return 1
    helper=$(helper_path mcp-web-tool @WEB_SHA@ emit_web_gz) || return 1
    printf '{"date":"%s"}' "$sample" | query_helper "$helper" --calendar-online
}

search() {
    local query=$1 kind helper request quoted out code
    kind=$(search_kind "$query")
    case "$kind" in
        weather)
            helper=$(helper_path mcp-web-tool @WEB_SHA@ emit_web_gz) || return 1
            request=$(weather_request "$query") || {
                [ "$?" = 2 ] || return 1
                printf '%s\n' '{"code":1,"message":"当前预报只覆盖今天、明天和后天。"}'
                return 0
            }
            printf '%s' "$request" | query_helper env DB_WEATHER_CITY="${WEATHER_CITY:-北京}" "$helper" --weather;;
        time)
            case "$query" in
                *日期*|*农历*|*阴历*|*星期*|*万年历*|*黄历*|*几月*|*几号*|*节气*) ;;
                *几点*|*报时*|*当前时间*|*现在时间*|*现在什么时间*)
                    calendar_backup "报时"
                    return;;
            esac
            quoted=$(quote "$query") || return 1
            case "$query" in
                *黄历*|*万年历*|*宜忌*|*冲煞*|*生肖*|*星座*|*干支*|*时辰*|*节气*|*节日*|*什么日子*) ;;
                *农历*|*阴历*|*几号*|*几月*|*星期几*|*周几*|*礼拜几*|*日期*)
                    export TIME_INCLUDE_HOLIDAY=false TIME_INCLUDE_ZODIAC_CLASH=false TIME_INCLUDE_ALMANAC=false
                    case "$query" in *农历*|*阴历*) ;; *) export TIME_INCLUDE_LUNAR=false;; esac;;
            esac
            if helper=$(helper_path mcp-time-tool @CALENDAR_SHA@ emit_calendar_gz) &&
               out=$(printf '{"query":%s}' "$quoted" | query_helper "$helper" --time) &&
               code=$(printf '%s' "$out" | "$TOOL" get code) && [ "$code" = 0 ]; then
                printf '%s\n' "$out"
            else
                calendar_backup "$query"
            fi;;
        news)
            helper=$(helper_path mcp-web-tool @WEB_SHA@ emit_web_gz) || return 1
            quoted=$(quote "$query") || return 1
            printf '{"query":%s}' "$quoted" | query_helper "$helper" --news;;
    esac
}

query_from_args() {
    local raw=${1:-} field value
    if [ "$raw" = self.news.search ]; then
        [ "$#" -eq 2 ] || return 1
        printf '%s' "$2"
        return
    fi
    case "$raw" in
        '{'*)
            for field in query topic keyword; do
                value=$(printf '%s' "$raw" | "$TOOL" get "$field" 2>/dev/null) || continue
                [ -n "$value" ] || continue
                printf '%s' "$value"
                return
            done;;
        *) printf '%s' "$raw";;
    esac
}

if [ "${1:-}" = --configured ]; then
    shift
else
    case "${1:-}" in
        --mcp-tool|--official-command)
            settings_script=$0
            case "$0" in
                /proc/self/fd/*)
                    settings_script=$APP
                    [ "$0" -ef "$settings_script" ] || exit 2;;
            esac
            exec "$SETTINGS" run "$settings_script" /bin/sh "$0" --configured "$@";;
    esac
fi

cache_seconds=${NETWORK_CACHE_SECONDS:-600}
export WEATHER_CACHE_SECONDS="$cache_seconds" NEWS_CACHE_SECONDS="$cache_seconds" TIME_CACHE_SECONDS="$cache_seconds"

case "${1:-}" in
    --official-command)
        [ "$#" -eq 2 ] && [ -n "$2" ] || exit 2
        case "${OFFICIAL_NEWS:-false}" in true|1) ;; *) exit 2;; esac
        out=$(search "$2") || out='{"code":1,"message":"暂时无法完成查询，请稍后再试。"}'
        official_reply "$out";;
    --mcp-tool)
        shift
        query=$(query_from_args "$@") || exit 2
        out=$(search "$query") || out='{"code":1,"message":"暂时无法完成查询，请稍后再试。"}'
        if [ "$(search_kind "$query")" != news ]; then
            code=$(printf '%s' "$out" | "$TOOL" get code)
            case "$code" in 0|1) ;; *) exit 1;; esac
            message=$(printf '%s' "$out" | "$TOOL" get message | "$TOOL" clip 500)
            printf '{"code":%s,"direct":true,"message":%s}\n' "$code" "$(quote "$message")"
        else
            printf '%s\n' "$out"
        fi;;
    --web-action)
        case "${2:-}" in
            load)
                config=$("$SETTINGS" show "$0") || exit 1
                values=$(printf '%s' "$config" | "$TOOL" get values) || exit 1
                printf '{"message":"已读取网络搜索配置。","values":%s}\n' "$values";;
            save) "$SETTINGS" save "$0";;
            *) exit 2;;
        esac;;
    --uninstall)
        "$SETTINGS" forget "$0" >/dev/null 2>&1 || :
        printf '%s\n' '{"message":"网络搜索已卸载。"}';;
    *) printf '%s\n' '网络搜索已安装。可在各助手的 MCP 扩展中选择。';;
esac
