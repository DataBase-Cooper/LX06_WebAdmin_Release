#!/bin/sh
# LX06-LOG-NAME: 门禁
# LX06-SCRIPT-VERSION: V20261212-rc123
# 小爱通道指令=打开玻璃门,打开小区门
# LX06-SETTINGS: official_command
# LX06-RUN: root
# LX06-HOME-DEVICE-ACTION: 1
# LX06-HOME-DEVICE-ACTIONS: on
# 官方 mibrain TTS 需要访问系统 ubus，使用固件已有的 root 运行声明。
# LX06 官方通道单次动作；由固件统一拦截此轮官方回复，无常驻进程。
# 仅收到配置的官方口令后执行。所有账号与门禁设备标识均通过扩展页面配置，不写入脚本。

# LX06-EXTENSION-BEGIN
# {"version":1,"title":"门禁账户","description":"填写手机号、原始密码和门禁设备标识（小爱语音通道与 MCP 共用）。多个口令用逗号分隔。","load":"load","fields":[{"name":"phone","env":"LOOKDOOR_PHONE","label":"手机号","type":"text","maxBytes":20},{"name":"password","env":"LOOKDOOR_PASSWORD","label":"密码","type":"password","maxBytes":128},{"name":"official_command","env":"LOOKDOOR_OFFICIAL_COMMAND","label":"小爱通道词（留空关闭）","type":"text","format":"aliases","default":"打开玻璃门,打开小区门","maxBytes":240},{"name":"mcp_client_id","label":"登录设备标识（deviceId，小爱与 MCP 共用）","type":"text","env":"LOOKDOOR_MCP_CLIENT_ID","maxBytes":96},{"name":"mcp_glass_id","label":"玻璃门设备标识（equipmentId，留空关闭）","type":"text","env":"LOOKDOOR_MCP_GLASS_ID","maxBytes":96},{"name":"mcp_community_id","label":"小区门设备标识（equipmentId，留空关闭）","type":"text","env":"LOOKDOOR_MCP_COMMUNITY_ID","maxBytes":96},{"name":"equipment_flag","label":"设备类型标志（equipmentFlag，默认 2）","type":"text","env":"LOOKDOOR_EQUIPMENT_FLAG","default":"2","maxBytes":8}],"actions":[{"id":"load","label":"读取配置","fields":[]},{"id":"save","label":"保存","fields":["phone","password","official_command","mcp_client_id","mcp_glass_id","mcp_community_id","equipment_flag"]}]}
# LX06-EXTENSION-END

set -u
umask 077
settings=/usr/lib/lx06/script-settings
mcp=0
log() {
    local _ts _line _lf=/tmp/lx06-keeper-logs/open-door.sh.log _sz
    _ts=$(date '+%Y-%m-%d %H:%M:%S' 2>/dev/null || :)
    case "$*" in
        '['*) _line="$_ts $*";;
        *) _line="$_ts [信息] $*";;
    esac
    if ( umask 077; mkdir -p /tmp/lx06-keeper-logs 2>/dev/null || :
         if [ -f "$_lf" ] && [ ! -L "$_lf" ]; then
             _sz=$(wc -c <"$_lf" 2>/dev/null || echo 0)
             case "$_sz" in ''|*[!0-9]*) _sz=0;; esac
             [ "$_sz" -le 60000 ] || mv -f "$_lf" "$_lf.1" 2>/dev/null || :
         fi
         [ ! -L "$_lf" ] && printf '%s\n' "$_line" >>"$_lf" ) 2>/dev/null; then
        :
    else
        printf '%s\n' "$_line" >&2
    fi
}
door_result() {
    # Only constant callers supply the JSON fields and messages below.
    if [ "${1:-}" = 0 ]; then log "[成功] $3"; else log "[警告] $3"; fi
    printf '{"code":%s,"status":"%s","message":"%s"}\n' "$1" "$2" "$3"
    exit 0
}
door_target() {
    case "$1" in 玻璃门) printf '%s' glass;; 小区门|小区的门) printf '%s' community;; *) return 1;; esac
}
show_readiness() {
    local client glass community account flag
    if [ -n "${LOOKDOOR_PHONE:-}" ] && [ -n "${LOOKDOOR_PASSWORD:-}" ]; then account='已保存'; else account='未配置'; fi
    client='已配置'; [ -n "${LOOKDOOR_MCP_CLIENT_ID:-}" ] || client='未配置'
    glass='已配置'; [ -n "${LOOKDOOR_MCP_GLASS_ID:-}" ] || glass='未配置'
    community='已配置'; [ -n "${LOOKDOOR_MCP_COMMUNITY_ID:-}" ] || community='未配置'
    flag=${LOOKDOOR_EQUIPMENT_FLAG:-2}
    case "$flag" in ''|*[!0-9]*) flag=2;; esac
    printf '{"message":"门禁账号 %s · 登录设备标识 %s · 玻璃门 %s · 小区门 %s · flag=%s"}\n' "$account" "$client" "$glass" "$community" "$flag"
}
case "${1:-}:${2:-}" in
    --web-action:load)
        saved=$("$settings" show "$0") || exit "$?"
        values=$(printf '%s\n' "$saved" | jsonfilter -e '@.values') || exit "$?"
        status=$("$settings" run "$0" /bin/sh "$0" --show-readiness) || exit "$?"
        # Older Web88 builds only return the final event; keep the public
        # settings and readiness message in that same JSON object.
        case "$values:$status" in '{'*'}:{"message":'*'}') ;; *) exit 1;; esac
        printf '{"values":%s,%s\n' "$values" "${status#\{}"
        exit 0;;
    --show-readiness:) show_readiness; exit 0;;
    --web-action:save) exec "$settings" save "$0";;
    --official-command:*)
        [ "$#" -eq 2 ] && [ -n "$2" ] || exit 0
        LOOKDOOR_DISPATCH=1 exec "$settings" run "$0" /bin/sh "$0" --door-worker "$2";;
    --home-device-action:*)
        [ "$#" -eq 4 ] && [ "$2" = on ] && [ -z "$4" ] ||
            door_result 1 unsupported '门禁只支持明确的开门请求。'
        target=$(door_target "$3") || door_result 1 unknown '没有找到对应的门禁。'
        installed=${LX06_HOME_DEVICE_PATH:-$0}
        [ "${installed##*/}" = open-door.sh ] && [ ! -L "$installed" ] && [ "$installed" -ef "$0" ] ||
            door_result 1 unavailable '门禁脚本来源已变更，未发送开门指令。'
        LOOKDOOR_DISPATCH=mcp exec "$settings" run "$installed" /bin/sh "$0" --door-mcp-worker "$target";;
    --door-mcp-worker:*)
        [ "${LOOKDOOR_DISPATCH:-}" = mcp ] && [ "$#" -eq 2 ] || exit 2
        case "$2" in glass|community) ;; *) exit 2;; esac
        mcp=1;;
    --door-worker:*)
        [ "${LOOKDOOR_DISPATCH:-}" = 1 ] && [ "$#" -eq 2 ] && [ -n "$2" ] || exit 0
        printf '%s\n' "${LOOKDOOR_OFFICIAL_COMMAND-打开玻璃门,打开小区门}" |
            sed 's/，/,/g;s/[[:space:].!?;:]//g;s/。//g;s/！//g;s/？//g;s/；//g;s/：//g;s/、//g;s/　//g' |
            tr ',' '\n' | grep -Fxq -- "$2" || exit 0;;
    *) printf '%s [信息] 门禁已就绪，可在扩展页面配置账号、设备标识与小爱通道词。\n' "$(date '+%Y-%m-%d %H:%M:%S')"; exit 0;;
esac

# 小爱语音通道与 MCP 统一从扩展页面保存的配置读取设备标识，脚本中不写死任何凭据或设备 ID。
LOOKDOOR_DEVICE_ID=${LOOKDOOR_MCP_CLIENT_ID:-}
LOOKDOOR_EQUIPMENT_ID=''
LOOKDOOR_FLAG=${LOOKDOOR_EQUIPMENT_FLAG:-2}
case "$LOOKDOOR_FLAG" in ''|*[!0-9]*) LOOKDOOR_FLAG=2;; esac

if [ "$mcp" = 1 ]; then
    case "$2" in
        glass) LOOKDOOR_EQUIPMENT_ID=${LOOKDOOR_MCP_GLASS_ID:-};;
        community) LOOKDOOR_EQUIPMENT_ID=${LOOKDOOR_MCP_COMMUNITY_ID:-};;
    esac
    [ -n "$LOOKDOOR_DEVICE_ID" ] ||
        door_result 1 unavailable '门禁登录设备标识未配置，未发送开门指令。'
    if [ -z "$LOOKDOOR_EQUIPMENT_ID" ]; then
        case "$2" in
            glass) door_result 1 unavailable '玻璃门设备标识未配置，未发送开门指令。';;
            community) door_result 1 unavailable '小区门设备标识未配置，未发送开门指令。';;
        esac
    fi
else
    case "$2" in
        *小区*) LOOKDOOR_EQUIPMENT_ID=${LOOKDOOR_MCP_COMMUNITY_ID:-${LOOKDOOR_MCP_GLASS_ID:-}};;
        *玻璃*) LOOKDOOR_EQUIPMENT_ID=${LOOKDOOR_MCP_GLASS_ID:-${LOOKDOOR_MCP_COMMUNITY_ID:-}};;
        *) LOOKDOOR_EQUIPMENT_ID=${LOOKDOOR_MCP_GLASS_ID:-${LOOKDOOR_MCP_COMMUNITY_ID:-}};;
    esac
fi

native_wake=$(cat /tmp/lx06-native-wake 2>/dev/null) || native_wake=''
say_result() {
    # 新的官方唤醒已经接管时，不用迟到的开门结果打断新对话。
    current_wake=$(cat /tmp/lx06-native-wake 2>/dev/null) || current_wake=''
    if [ "$native_wake" != "$current_wake" ]; then
        log '[警告] 已有新的官方唤醒，开门结果已保留在日志，本次不追加语音。'
        return
    fi
    # $1 仅来自下方固定文案，不拼接云端响应或识别文本。
    # 官方主动 TTS 使用新 dialog_id；旧官方对话的拦截记录保持不变。
    tts_reply=$(ubus -t 6 call mibrain text_to_speech \
        "{\"text\":\"$1\",\"play\":1,\"save\":0}" 2>/dev/null) || {
        log '[警告] 官方 TTS 调用失败；开门结果见上方日志，不会重试开门。'
        return
    }
    tts_code=$(jsonfilter -s "$tts_reply" -e '@.code' 2>/dev/null) || tts_code=''
    if [ "$tts_code" = 0 ]; then
        log "[信息] 语音播报：$1"
    else
        log '[警告] 官方 TTS 未返回成功；开门结果见上方日志，不会重试开门。'
    fi
}
# 业务失败已记录，正常退出，避免网络故障被 keeper 当成程序崩溃。
fail() {
    log "[错误] $1"
    if [ "$mcp" = 1 ]; then
        case "${3:-failed}" in
            unconfirmed) door_result 1 unconfirmed '没有收到开门回执，请现场确认，不会自动重试。';;
            *) door_result 1 failed '开门请求未成功，详情可查看门禁脚本日志。';;
        esac
    fi
    say_result "${2:-开门失败，设备暂时无法执行，请查看脚本日志。}"
    exit 0
}
case "${LOOKDOOR_PHONE:-}" in ''|*[!0-9]*) fail '请在扩展中填写手机号。';; esac
[ -n "${LOOKDOOR_PASSWORD:-}" ] || fail '请在扩展中填写密码。'
[ -n "$LOOKDOOR_DEVICE_ID" ] || fail '请在扩展中填写登录设备标识（deviceId）。' '开门失败，请在后台配置门禁设备标识。'
[ -n "$LOOKDOOR_EQUIPMENT_ID" ] || fail '请在扩展中填写对应门的设备标识（equipmentId）。' '开门失败，请在后台配置门禁设备标识。'
case "$LOOKDOOR_DEVICE_ID:$LOOKDOOR_EQUIPMENT_ID" in *REPLACE_WITH*) fail '门禁设备未配置。';; esac
for tool in curl jsonfilter mktemp md5sum awk; do
    command -v "$tool" >/dev/null 2>&1 || fail "缺少依赖：$tool；未发送开门请求。"
done
work=$(mktemp -d /tmp/lx06-door.XXXXXX) || fail '无法创建临时目录；未发送开门请求。'
cleanup() { rm -f "$work/cookie" "$work/response" "$work/phone" "$work/password-md5"; rmdir "$work" 2>/dev/null; }
trap cleanup 0
trap 'exit 0' 1 2 15

printf %s "$LOOKDOOR_PHONE" > "$work/phone" || fail '无法准备登录'
printf %s "$LOOKDOOR_PASSWORD" | md5sum | awk '{printf "%s",$1}' > "$work/password-md5" || fail '无法准备登录'
unset LOOKDOOR_PASSWORD
[ "$(wc -c < "$work/password-md5")" -eq 32 ] || fail '无法准备登录'
log '[信息] 收到开门指令，正在登录门禁服务…'
connect_timeout=4; request_timeout=7
if [ "$mcp" = 1 ]; then connect_timeout=3; request_timeout=6; fi
curl -q -fsS --connect-timeout "$connect_timeout" --max-time "$request_timeout" --max-filesize 32768 \
    -o "$work/response" -c "$work/cookie" \
    --data-urlencode "pNn@$work/phone" \
    --data-urlencode "newDeviceId=$LOOKDOOR_DEVICE_ID" \
    --data-urlencode "equipmentFlag=$LOOKDOOR_FLAG" \
    --data-urlencode "pWd@$work/password-md5" \
    --data-urlencode "deviceId=$LOOKDOOR_DEVICE_ID" \
    --data-urlencode "userNum@$work/phone" \
    'https://api.lookdoor.cn/func/hjapp/user/v1/login.json' 2>/dev/null \
    || fail '门禁登录网络失败；未发送开门请求。' '开门失败，无法连接门禁服务。'
code=$(jsonfilter -i "$work/response" -e '@.code' 2>/dev/null) || code=''
[ "$code" = 200 ] || fail '门禁登录未成功或响应无效；未发送开门请求，请检查扩展中的账号配置。' '开门失败，门禁登录未成功，请检查账号授权。'

log '[信息] 登录成功，正在发送开门请求…'
curl -q -fsS --connect-timeout "$connect_timeout" --max-time "$request_timeout" --max-filesize 32768 \
    -o "$work/response" -b "$work/cookie" \
    --data-urlencode "equipmentId=$LOOKDOOR_EQUIPMENT_ID" \
    --data-urlencode "userNum@$work/phone" \
    'https://api.lookdoor.cn/func/hjapp/house/v1/pushOpenDoorBySn.json' 2>/dev/null \
    || fail '开门接口网络异常，实际结果未知；没有自动重试，请查看门的状态。' '开门结果未确认，请查看门的状态。' unconfirmed
code=$(jsonfilter -i "$work/response" -e '@.code' 2>/dev/null) || code=''
[ "$code" = 200 ] || fail '开门接口未返回成功或响应无效；没有自动重试，请查看门的状态。' '开门接口未返回成功，请查看门的状态。' unconfirmed
log '[成功] 开门指令已发送成功（code=200），请现场确认门体状态。'
[ "$mcp" != 1 ] || door_result 0 accepted '门禁服务已受理开门指令，请现场确认门是否打开。'
say_result '开门指令已成功发送。'
