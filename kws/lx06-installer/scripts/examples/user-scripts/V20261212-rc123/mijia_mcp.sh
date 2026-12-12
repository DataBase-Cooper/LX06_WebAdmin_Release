#!/bin/sh
# LX06-LOG-NAME: 米家
# LX06-SCRIPT-VERSION: V20261212-rc123
# Use the built-in home service and explicit manual bindings.
# LX06-HOME-MCP: 1
# LX06-HOME-MCP-CAPABILITIES: 1
# LX06-HOME-MCP-VOLUME: 1
# LX06-HOME-MCP-NATIVE-CONTEXT: 1
# LX06-HOME-MCP-CLIMATE-QUERIES: 1
# LX06-HOME-MCP-ACK: 1
# LX06-HOME-MCP-PARALLEL-ACK: 1
# LX06-HOME-MCP-ASYNC-RECEIPT: 1
# LX06-HOME-MCP-BATCH: 1
# LX06-HOME-MCP-MIXED: 1
# LX06-HOME-MCP-MIXED-ORIGINAL: 1
# LX06-HOME-MCP-ORDERED-HVAC: 1
# LX06-MCP-XIAOAI-REPLY: silent
# LX06-RUN: root
# LX06-EXTENSION-BEGIN
# {"version":1,"title":"智能家居","description":"自定义设备每页显示 10 条。设备脚本须声明 LX06-HOME-DEVICE-ACTION 和 LX06-RUN: root，并实现设备通道入口。","load":"load","fields":[{"name":"speaker_room","label":"音箱所在房间（选填）","type":"text","maxBytes":96,"placeholder":"例如：客厅"},{"name":"end_dialog_after_control","label":"控制后结束对话（小智/豆包/超级小爱控制完成后自动退出，无需再说结束词）","type":"checkbox","widget":"switch","default":"false"},{"name":"manual_devices","label":"自定义设备","type":"textarea"},{"name":"device_scripts","label":"设备动作脚本","type":"select","dynamic":true,"options":["unbound"]}],"actions":[{"id":"load","label":"读取配置","fields":[]},{"id":"save","label":"保存配置","fields":["speaker_room","end_dialog_after_control","manual_devices"]}],"flow":{"initial":"home","steps":[{"id":"home","title":"智能家居","fields":["speaker_room","end_dialog_after_control","manual_devices"],"actions":["save"]}]},"row_types":[{"id":"device","fields":[{"name":"name","label":"MCP通道词","type":"text","maxBytes":192,"required":true,"placeholder":"多个通道词用逗号分隔，例如：打开玻璃门,打开小区门"},{"name":"target","label":"执行方式","type":"text","options_source":"device_scripts","maxBytes":80,"required":true},{"name":"kind","label":"操作","type":"select","options":["开关","打开","关闭","升降","情景","按脚本支持","仅登记"],"optionLabels":["打开和关闭","仅打开","仅关闭","升降和停止","执行情景","按脚本支持","仅登记"]}]}],"repeat_inputs":[{"id":"manual_devices","row_type":"device","display_field":"name","maxRows":16}],"conditions":[{"id":"legacy-mode-hidden","source":"row.name","equals":":legacy:"}],"visibility":[{"target":"row_types.device.fields.kind","conditions":["legacy-mode-hidden"]}]}
# LX06-EXTENSION-END

set -e
umask 077
apps=/data/lx06/apps
installed=$apps/mijia_mcp.sh
settings=/usr/lib/lx06/script-settings
native_ubus=/bin/ubus
native_instructions=/tmp/mico_aivs_lab/instruction.log
query_dir=/tmp/lx06-native-query
query_capture=$query_dir/capture
query_ready=$query_dir/ready
query_gate=/tmp/lx06-official-gate.pid
. /usr/share/libubox/jshn.sh

generate() (
    json_init
    json_add_int code "$1"
    json_add_string status "$2"
    json_add_string message "$3"
    case "${action:-}" in
        query_*) json_add_string query_message "$3";;
        batch) [ -z "${query_message:-}" ] || json_add_string query_message "$query_message";;
    esac
    if [ "$1" = 0 ] && [ "${action:-}" != inventory ] && [ "${LX06_HOME_BATCH_ITEM:-}" != 1 ]; then
        if [ "$(saved_value end_dialog_after_control 2>/dev/null || :)" = true ]; then
            json_add_int end_dialog 1
        fi
    fi
    json_dump
)
mijia_log() {
    local lf=/tmp/lx06-keeper-logs/mijia_mcp.sh.log tag='[成功]' ts sz
    [ "$1" = 0 ] || tag='[警告]'
    ts=$(date '+%Y-%m-%d %H:%M:%S' 2>/dev/null || :)
    ( umask 077; mkdir -p /tmp/lx06-keeper-logs 2>/dev/null || :
      if [ -f "$lf" ] && [ ! -L "$lf" ]; then
          sz=$(wc -c <"$lf" 2>/dev/null || echo 0)
          case "$sz" in ''|*[!0-9]*) sz=0;; esac
          [ "$sz" -le 60000 ] || mv -f "$lf" "$lf.1" 2>/dev/null || :
      fi
      [ ! -L "$lf" ] && printf '%s %s %s\n' "$ts" "$tag" "$2" >>"$lf" ) 2>/dev/null || :
}
end() {
    if [ "${1:-}" = 0 ] || [ "${1:-}" = 1 ]; then
        mijia_log "$1" "${3:-}"
    fi
    generate "$@"
    exit 0
}
get() { printf '%s\n' "$1" | jsonfilter -e "$2"; }
name_ok() {
    [ -n "$1" ] && [ "$(printf '%s' "$1" | wc -c)" -le 96 ] || return 1
    case "$1" in ' '*|*' '|*然后*|*同时*|*并且*|*以及*|*顺便*|*打开*|*关闭*) return 1;; esac
    printf '%s' "$1" | LC_ALL=C awk '
        BEGIN { n=0 }
        { if (++n!=1 || $0 !~ /^([a-zA-Z0-9_ -]|[\343-\357][\200-\277][\200-\277])+$/) exit 1 }
        END { if (n!=1) exit 1 }'
}

is_uint() { case "$1" in 0|[1-9]|[1-9][0-9]|100) return 0;; *) return 1;; esac; }
speaker_level() {
    local reply info status level
    reply=$("$native_ubus" -t 1 call mediaplayer player_get_context) || return 1
    [ "$(get "$reply" '@.code')" = 0 ] || return 1
    info=$(get "$reply" '@.info') || return 1
    status=$(get "$info" '@.status') || status=
    case "$status" in
        0|3) level=$(get "$info" '@.volume');;
        *) level=$(get "$info" '@.origin_volume')
           is_uint "$level" || level=$(get "$info" '@.volume');;
    esac
    is_uint "$level" && printf '%s\n' "$level"
}
speaker_volume() {
    local operation="$1" value="$2" level request reply
    level=$(speaker_level) || end 1 unconfirmed '无法读取小爱音箱的设备音量。'
    case "$operation" in
        get) [ -z "$value" ] || end 1 invalid '查询音量不需要数值。';;
        set) is_uint "$value" || end 1 invalid '音量须为 0 到 100。';;
        adjust)
            is_uint "${value#-}" || end 1 invalid '音量变化须为 -100 到 100。'
            value=$((level + value))
            [ "$value" -ge 0 ] || value=0
            [ "$value" -le 100 ] || value=100;;
        *) end 1 invalid '不支持的音量操作。';;
    esac
    if [ "$operation" != get ] && [ "$value" != "$level" ]; then
        json_init
        json_add_int volume "$value"
        json_add_string media common
        json_add_int beep 0
        json_add_boolean tts_silence 1
        request=$(json_dump)
        reply=$("$native_ubus" -t 1 call mediaplayer player_set_volume "$request") &&
            [ "$(get "$reply" '@.code')" = 0 ] || end 1 unconfirmed '小爱音箱未确认音量设置。'
        level=$(speaker_level) && [ "$level" = "$value" ] || end 1 unconfirmed '小爱音箱未确认音量设置。'
    fi
    end 0 confirmed "当前小爱音箱设备音量为 ${level}%。"
}
# This bounds wire format, not the device's temperature range. No exponent,
# leading zeros, whitespace or shell syntax may reach the native adapter.
celsius_ok() {
    case "$1" in ''|*[!0-9.-]*) return 1;; esac
    LC_ALL=C awk -v v="$1" 'BEGIN {exit(v !~ /^-?(0|[1-9][0-9]?[0-9]?[0-9]?)(\.[0-9][0-9]?[0-9]?)?$/)}'
}
canonical() { printf '%s\n' "$1" | sed 's/的//'; }

batch_wants_ac_start() {
    local spoken=$1 target=$2
    case "$target" in *空调) ;; *) return 1;; esac
    # Recover an explicit power-on clause if the model folded it into setpoint.
    # Match the entire clause and the exact target, never a negated mention.
    printf '%s\n' "$spoken" | LC_ALL=C awk -v target="$target" '
        { gsub(/的/, ""); gsub(/[ \t]/, ""); gsub(/，|。|；|、|！|,|;|!/, "|");
          n=split($0, parts, "[|]");
          for (i=1;i<=n;i++) {
            sub(/^(请帮我|麻烦帮我|帮我|请|然后|再)/,"",parts[i]);
            if (parts[i]=="打开" target || parts[i]=="开启" target || parts[i]=="开" target || parts[i]=="把" target "打开") found=1;
          }
        }
        END {exit(!found)}'
}
script_ok() {
    case "$1" in ''|.*|*[!a-zA-Z0-9_.-]*|mijia_mcp.sh) return 1;; *.sh) ;; *) return 1;; esac
    [ "$2" -le 80 ] && [ -f "$apps/$1" ] && [ ! -L "$apps/$1" ] && [ -O "$apps/$1" ] || return 1
    script_header "$(head -c 1024 "$apps/$1")"
}
script_header() {
    printf '%s\n' "$1" | grep -qx '# LX06-HOME-DEVICE-ACTION: 1' &&
    printf '%s\n' "$1" | grep -qx '# LX06-RUN: root'
}

# 1: legacy script without a declaration; 2: malformed declaration.
script_actions() {
    printf '%s\n' "$1" | LC_ALL=C awk '
        /^# LX06-HOME-DEVICE-ACTIONS:/ {
            if (++lines > 1 || !sub(/^# LX06-HOME-DEVICE-ACTIONS: /, "")) {bad=1; next}
            list=$0; n=split(list, actions, ",")
            if (!n || n > 16 || list ~ /^,|,$|,,/) bad=1
            for (i=1; i<=n; i++) {
                a=actions[i]
                if (a !~ /^(on|off|raise|lower|stop|scene|fresh_air_on|fresh_air_off|query_temperature|query_target_temperature|query_humidity|query_climate|query_status|mode|light_color|light_mode|temperature|brightness)$/ || seen[a]++) bad=1
            }
        }
        END {if (bad) exit 2; if (!lines) exit 1; print list}'
}

exec_device_with_timeout() {
    local seconds=$1
    shift
    if timeout --help 2>&1 | grep -q 'timeout \[-t'; then exec timeout -t "$seconds" "$@"
    else exec timeout "$seconds" "$@"; fi
}
saved_value() {
    local saved
    saved=$("$settings" show "$installed" 2>/dev/null) || return 1
    get "$saved" "@.values.$1"
}

configured_room() {
    local room
    room=$(saved_value speaker_room) && name_ok "$room" && printf '%s\n' "$room"
}

device_rows() {
    local rows
    rows=$(saved_value manual_devices) || return 1
    case "$rows" in \[*\]) printf '%s\n' "$rows";; *) return 1;; esac
}

find_custom() {
    # Return a single entry, treating aliases with/without 的 as the same name.
    wanted=$(canonical "$1")
    data=$(device_rows) || return 1
    [ -n "$data" ] || return 1
    i=0 match=''
    while [ "$i" -lt 16 ]; do
        row=$(get "$data" "@[$i].fields") || break
        label=$(get "$row" '@.name') || return 1
        kind=$(get "$row" '@.kind') || kind=''
        if [ -n "$kind" ] && name_ok "$label" && [ "$(canonical "$label")" = "$wanted" ]; then
            [ -z "$match" ] || return 1
            match=$row
        fi
        i=$((i+1))
    done
    [ -n "$match" ] && printf '%s' "$match"
}

phrase_key() {
    printf '%s\n' "$1" | sed -E 's/^[[:blank:]]+//;s/^(请帮我|麻烦帮我|帮我|请给我|给我|请|再)//;s/([[:blank:]]|[.?!]|。|！|？)+$//;s/的//g'
}

clause_lines() {
    printf '%s\n' "$1" |
        sed -E 's/，|。|；|、|！|？|[,;!?]|然后|并且|同时|以及|顺便/\n/g;s/并(打开|开启|关闭|调|切换|查询)/\n\1/g' |
        sed -E 's/^((再)?(打开|开启|开).+空调)[[:blank:]]*((切换到|切换为|切换成|切到|调整到|调整为|调整成|改成|进入)(制热|制冷|送风|除湿|自动)(模式)?)[[:blank:]]*$/\1\n\4/;
                s/^((再)?(打开|开启|开).+灯(光|带|泡)?)[[:blank:]]*(灯光(调|设).+)$/\1\n\5/;
                s/^((打开|开启|关闭|关掉).+灯)[[:blank:]]*((再)?(打开|开启|关闭|关掉).+灯)[[:blank:]]*$/\1\n\3/;
                s/^((打开|开启|关闭|关掉).+空调)[[:blank:]]*((再)?(打开|开启|关闭|关掉).+空调)[[:blank:]]*$/\1\n\3/;
                /^查询/ s/状态[[:blank:]]*(查询)/状态\n\1/g' |
        sed -E 's/^(.+灯(光|带|泡)?(调到|调整到|调至|设为|设置为)(最亮|最暗|百分之([0-9]|一|二|两|三|四|五|六|七|八|九|十|百|零)+))[[:blank:]]*((再)?(切换到|切换为|切换成|切到|进入|执行|启动)[^[:blank:]]+模式)[[:blank:]]*$/\1\n\6/;
                s/^((请帮我|帮我)?(查个天气|查下天气|查一下天气|查询天气|查天气))[[:blank:]]*([^[:blank:]]+(空调|灯|窗帘|插座)(的)?(现在)?(状态是什么|是什么状态|状态怎么样))[[:blank:]]*$/\1\n\4/;
                s/^((打开|开启|关闭|关掉|开)[^[:blank:]]+灯)[[:blank:]]*([^[:blank:]]+(空调|窗帘|插座)(的)?(现在)?(状态是什么|是什么状态|状态怎么样))[[:blank:]]*$/\1\n\3/'
}

spoken_clause() {
    local wanted="$1" utterance="$2" needle clause
    [ -n "$utterance" ] && [ "${#utterance}" -lt 384 ] || return 1
    needle=$(phrase_key "$wanted")
    [ -n "$needle" ] || return 1
    clause_lines "$utterance" |
        while IFS= read -r clause; do
            if [ "$(phrase_key "$clause")" = "$needle" ]; then
                printf '%s\n' "$clause"
                break
            fi
        done | awk 'NF {print; found=1} END {exit !found}'
}

phrase_list() {
    local list
    list=$(printf '%s\n' "$1" | sed 's/，/,/g')
    [ -n "$list" ] && [ "${#list}" -le 192 ] || return 1
    printf '%s\n' "$list" | LC_ALL=C awk -F, '
        NR!=1 || NF>6 {bad=1}
        { for (i=1;i<=NF;i++) {
            gsub(/^ +| +$/, "", $i)
            if ($i=="" || length($i)>96 || $i !~ /^([a-zA-Z0-9_ -]|[\343-\357][\200-\277][\200-\277])+$/) bad=1
            print $i
        } } END {exit(bad || NR!=1)}'
}

find_custom_phrase() {
    local key rows i row label kind list first phrase matched target
    key=$(phrase_key "$1")
    [ -n "$key" ] || return 1
    if [ "$#" -eq 2 ]; then rows=$2; else rows=$(device_rows) || return 1; fi
    [ "$rows" != '[]' ] || return 1
    i=0 matched=''
    while [ "$i" -lt 16 ]; do
        row=$(get "$rows" "@[$i].fields") || break
        i=$((i+1))
        label=$(get "$row" '@.name') || continue
        kind=$(get "$row" '@.kind') || kind=''
        target=$(get "$row" '@.target') || continue
        if [ "$target" != native_query ] && [ -n "$kind" ] && name_ok "$label"; then continue; fi
        list=$(phrase_list "$label") || continue
        first=$(printf '%s\n' "$list" | head -n 1)
        while IFS= read -r phrase; do
            [ "$(phrase_key "$phrase")" = "$key" ] || continue
            [ -z "$matched" ] || return 2
            case "$target" in native|native_query) phrase=$first;; esac
            matched="$target|$phrase"
        done <<EOF
$list
EOF
    done
    [ -n "$matched" ] && printf '%s\n' "$matched"
}

split_device_phrase() {
    local key=$1
    case "$key" in
        打开*) phrase_action=on; phrase_device=${key#打开};;
        开启*) phrase_action=on; phrase_device=${key#开启};;
        关闭*) phrase_action=off; phrase_device=${key#关闭};;
        关掉*) phrase_action=off; phrase_device=${key#关掉};;
        把*打开) phrase_action=on; phrase_device=${key#把}; phrase_device=${phrase_device%打开};;
        把*关闭) phrase_action=off; phrase_device=${key#把}; phrase_device=${phrase_device%关闭};;
        开*空调) phrase_action=on; phrase_device=${key#开};;
        关*空调) phrase_action=off; phrase_device=${key#关};;
        *空调开机) phrase_action=on; phrase_device=${key%开机};;
        *空调关机) phrase_action=off; phrase_device=${key%关机};;
        升起*|升高*|上升*|收起*|收回*)
            phrase_action=raise
            phrase_device=$(printf '%s' "$key" | sed -E 's/^(升起|升高|上升|收起|收回)//');;
        降下*|下降*|放下*|落下*)
            phrase_action=lower
            phrase_device=$(printf '%s' "$key" | sed -E 's/^(降下|下降|放下|落下)//');;
        暂停*) phrase_action=stop; phrase_device=${key#暂停};;
        停止*) phrase_action=stop; phrase_device=${key#停止};;
        执行*|进入*|启用*|切换到*)
            phrase_action=scene
            phrase_device=$(printf '%s' "$key" | sed -E 's/^(执行|进入|启用|切换到)//');;
        *) return 1;;
    esac
    name_ok "$phrase_device"
}

# Recover an explicit light alias when a gateway sends only one switch from
# a compound utterance. Other operations still require their usual tool path.
aliased_light_batch() (
    local requested_action=$1 requested_device=$2 utterance=$3 rows clauses
    local clause key match alias_seen=0 requested_seen=0 result='' op name spoken_name
    [ "${#utterance}" -lt 384 ] || return 1
    clauses=$(clause_lines "$utterance") || return 1
    case "$clauses" in *'
'*) ;; *) return 1;; esac
    rows=$(device_rows) || return 1
    [ "$rows" != '[]' ] || return 1
    requested_device=$(phrase_key "$requested_device")
    while IFS= read -r clause; do
        key=$(phrase_key "$clause")
        [ "${#clause}" -le 96 ] || return 1
        case "$key" in
            *不要*|*别*|*如果*|*或者*|*还是*) continue;;
            打开*灯|开启*灯|关闭*灯|关掉*灯) ;;
            开*灯) key=打开${key#开};;
            关*灯) key=关闭${key#关};;
            *) continue;;
        esac
        split_device_phrase "$key" || continue
        op=$phrase_action spoken_name=$phrase_device name=$phrase_device
        match=$(find_custom_phrase "$clause" "$rows") || {
            [ "$?" = 1 ] || return 1
            match=''
        }
        case "$match" in
            native\|*)
                split_device_phrase "$(phrase_key "${match#*|}")" || continue
                [ "$phrase_action" = "$op" ] || continue
                case "$phrase_device" in *灯) ;; *) continue;; esac
                name=$phrase_device
                alias_seen=1;;
            '') ;;
            *) continue;;
        esac
        if [ "$op" = "$requested_action" ] &&
           { [ "$name" = "$requested_device" ] || [ "$spoken_name" = "$requested_device" ]; }; then
            requested_seen=1
        fi
        result=$(printf '%s\nnative\t当前房间\t%s' "$result" "$clause")
    done <<EOF
$clauses
EOF
    [ "$alias_seen:$requested_seen" = 1:1 ] || return 1
    printf '%s\n' "$result" | LC_ALL=C awk 'NF {print; count++} END {exit(count<2 || count>8)}'
)

script_dispatch_allowed() {
    [ "${LX06_HOME_SCRIPT_GATE:-}" = 1 ] || return 0
    local decision
    IFS= read -r decision && [ "$decision" = 1 ]
}

require_script_dispatch() {
    script_dispatch_allowed || end 1 unconfirmed '未收到本轮执行许可，未运行绑定脚本。'
}

run_custom_phrase() {
    local target=${1%%|*} phrase=${1#*|} header declared rc=0
    [ "$target" != unbound ] || end 1 unavailable '该 MCP 通道词尚未选择执行方式。'
    case "$target:$action" in
        unsupported:*) end 1 unsupported '此设备不支持该 MCP 通道词。';;
        native_query:*) action=query_manual; native_query_phrase "$phrase";;
        native:*)
            if ordinary_dialogue "$phrase"; then native_query_phrase "$phrase"; fi
            case "$action" in query_*) end 1 unsupported '此通道词未配置为由小爱查询。';; esac
            native_context_action "$phrase";;
        *:query_*) end 1 unsupported '此通道词未配置为由小爱查询。';;
    esac
    script_ok "$target" "${#target}" || end 1 unavailable '绑定的设备脚本不可用。'
    exec 7< "$apps/$target"
    header=$(head -c 1024 /proc/self/fd/7)
    [ ! -L "$apps/$target" ] && [ "$apps/$target" -ef /proc/self/fd/7 ] &&
        script_header "$header" || end 1 unavailable '绑定的设备脚本已变更。'
    if printf '%s\n' "$header" | grep -qx '# LX06-HOME-DEVICE-PHRASE: 1'; then
        require_script_dispatch
        export LX06_HOME_DEVICE_PATH="$apps/$target"
        exec_device_with_timeout 4 /bin/sh /proc/self/fd/7 --home-device-phrase "$phrase"
    fi
    split_device_phrase "$(phrase_key "$phrase")" || end 1 unsupported '此脚本需要带操作的 MCP 通道词，例如「打开设备名」。'
    declared=$(script_actions "$header") || rc=$?
    [ "$rc" -lt 2 ] || end 1 unavailable '绑定的脚本操作声明无效。'
    if [ "$rc" = 0 ]; then
        case ",$declared," in *",$phrase_action,"*) ;; *) end 1 unsupported '绑定脚本不支持此操作。';; esac
    fi
    require_script_dispatch
    export LX06_HOME_DEVICE_PATH="$apps/$target"
    exec_device_with_timeout 4 /bin/sh /proc/self/fd/7 --home-device-action "$phrase_action" "$phrase_device" ''
}

hvac_setting_word() {
    case "$1" in
        heat) printf '%s' 制热;; cool) printf '%s' 制冷;;
        fan) printf '%s' 送风;; dry) printf '%s' 除湿;;
        auto) printf '%s' 自动;; *) return 1;;
    esac
}

spoken_temperature() {
    if celsius_ok "$1"; then printf '%s' "$1"; return; fi
    local tens ones digit
    case "$1" in
        十*) tens=1; ones=${1#十};;
        *十*) digit=${1%%十*}; ones=${1#*十}; tens=$(spoken_temperature_digit "$digit") || return 1;;
        *) spoken_temperature_digit "$1"; return;;
    esac
    digit=0
    if [ -n "$ones" ]; then digit=$(spoken_temperature_digit "$ones") || return 1; fi
    printf '%s' "$((tens * 10 + digit))"
}

spoken_temperature_digit() {
    case "$1" in
        零) printf 0;; 一) printf 1;; 二|两) printf 2;; 三) printf 3;;
        四) printf 4;; 五) printf 5;; 六) printf 6;; 七) printf 7;;
        八) printf 8;; 九) printf 9;; *) return 1;;
    esac
}

# Resolve only recognized HVAC presets and explicit temperature verbs.
# A configured scene name or a query must not establish HVAC control context.
spoken_hvac_clause() {
    local key=$1 context=$2 parsed prefix suffix number
    hvac_device='' hvac_setting='' hvac_action=''
    case "$key" in
        *不要*|*不想*|*别*|*如何*|*怎么*|*如果*|*否则*|*或者*|*还是*) return 1;;
    esac
    case "$key" in
        *度)
            parsed=$(printf '%s\n' "$key" | sed -nE \
                's/^(把|将)?(.*空调)?(温度)?(调整到|调整为|调整成|调到|调为|调成|设到|设为|设成|设置到|设置成|设置为|调|设)([-0-9.]+|(零|一|二|两|三|四|五|六|七|八|九|十)+)(摄氏)?度$/\2|\5/p')
            [ -n "$parsed" ] || return 1
            number=$(spoken_temperature "${parsed#*|}") || return 1
            hvac_device=${parsed%%|*}
            hvac_setting=$number hvac_action=temperature;;
        *制热|*制冷|*送风|*除湿|*自动|*制热模式|*制冷模式|*送风模式|*除湿模式|*自动模式)
            prefix=${key%模式}
            case "$prefix" in
                *制热) suffix=制热; hvac_setting=heat;;
                *制冷) suffix=制冷; hvac_setting=cool;;
                *送风) suffix=送风; hvac_setting=fan;;
                *除湿) suffix=除湿; hvac_setting=dry;;
                *自动) suffix=自动; hvac_setting=auto;;
            esac
            prefix=${prefix%"$suffix"}
            hvac_device=$(printf '%s|\n' "$prefix" | sed -nE \
                's/^(把|将)?(.*空调)?(切换到|切换为|切换成|切到|调整到|调整为|调整成|调到|调为|调成|设为|设置成|设置为|改成|进入|开启|打开)?[|]$/\2/p')
            [ -z "$prefix" ] || [ -n "$hvac_device" ] ||
                case "$prefix" in
                    切换到|切换为|切换成|切到|调整到|调整为|调整成|调到|调为|调成|设为|设置成|设置为|改成|进入|开启|打开) ;;
                    *) return 1;;
                esac
            hvac_action=mode;;
        *) return 1;;
    esac
    case "$hvac_device" in
        ''|空调) [ -z "$context" ] || hvac_device=$context;;
    esac
    [ -z "$hvac_device" ] || name_ok "$hvac_device"
}

query_key() {
    local key
    key=$(phrase_key "$1" | sed -E 's/^(请)?(先|再)(查)/\3/; s/(呢|呀|啊)$//')
    case "$key" in 查询*) ;; 查*状态) key=查询${key#查};; esac
    printf '%s\n' "$key"
}

status_target() {
    local key
    key=$(query_key "$1")
    case "$key" in
        查询*状态) key=${key#查询}; key=${key%状态};;
        *现在是什么状态) key=${key%现在是什么状态};;
        *状态是什么) key=${key%状态是什么};;
        *是开着还是关着的) key=${key%是开着还是关着的};;
        *是关着还是开着的) key=${key%是关着还是开着的};;
        *是开着还是关着) key=${key%是开着还是关着};;
        *是关着还是开着) key=${key%是关着还是开着};;
        *) return 1;;
    esac
    name_ok "$key" && printf '%s' "$key"
}

native_light_alias() {
    local label=$1 match
    case "$label" in *灯|*灯光|*灯带|*灯泡) ;; *) return 1;; esac
    match=$(find_custom_phrase "打开$label" "${2:-$(device_rows)}") || return 1
    case "$match" in native\|*) ;; *) return 1;; esac
    split_device_phrase "$(phrase_key "${match#*|}")" || return 1
    [ "$phrase_action" = on ] || return 1
    case "$phrase_device" in
        *灯|*灯光|*灯带|*灯泡) printf '%s' "$phrase_device";;
        *) return 1;;
    esac
}

latest_transition() {
    printf '%s\n' "$1" | LC_ALL=C awk -F '\t' -v device="$2" -v kind="$3" \
        '$1==device && kind=="mode" && $2=="power" && $3=="off" {value=""}
         $1==device && (kind=="last" || $2==kind) {value=$3} END {print value}'
}

power_reading_matches() {
    case "$1:$2" in
        on:*开着*|on:*已开启*|on:*已打开*|on:*已经开*|on:*打开了*|on:*开启了*) return 0;;
        off:*关着*|off:*已关闭*|off:*已经关*|off:*关闭了*|off:*关了*) return 0;;
        *) return 1;;
    esac
}

mode_reading_matches() {
    local word=$1 answer=$2
    case "$answer" in
        *"不是$word"*|*"未切换到$word"*|*"不支持$word"*) return 1;;
        *"是$word"模式*|*"处于$word"模式*|*"当前$word"模式*|*"模式是$word"*|*"模式为$word"*|*"模式：$word"*) return 0;;
        *) return 1;;
    esac
}

# Wait for the device state rather than treating a submission as an action.
# Keep the confirmation private and bounded; it is not an extra user query.
confirm_hvac_transition() {
    local device=$1 kind=$2 wanted=$3 readback answer attempt=0 word
    [ -n "$wanted" ] || return 0
    [ "$wanted" != 'failed' ] || return 1
    if [ "$kind" = mode ]; then word=$(hvac_setting_word "$wanted") || return 1; fi
    while [ "$attempt" -lt 3 ]; do
        readback=$(action=query_hvac_mode; value=''; LX06_HOME_FAST_QUERY=1
                   if [ "$kind" = power ]; then action=query_status; fi
                   native_action) || readback='{}'
        if [ "$(get "$readback" '@.status')" = confirmed ]; then
            answer=$(get "$readback" '@.message') || answer=''
            if [ "$kind" = mode ]; then
                if mode_reading_matches "$word" "$answer"; then return 0; fi
            elif power_reading_matches "$wanted" "$answer"; then
                return 0
            fi
        fi
        attempt=$((attempt+1))
        [ "$attempt" = 3 ] || sleep 0.35
    done
    return 1
}

native_action() {
    local command setting room
    case "$device" in
        当前房间|灯|灯光|大灯|空调|温湿度计|窗帘)
            if room=$(configured_room); then
                if [ "$device" = 当前房间 ]; then device=$room; else device="$room$device"; fi
            fi;;
    esac
    local query_device=$device
    if [ "$device" = 当前房间 ]; then query_device=这个房间; fi
    case "$action" in
        on) command="打开$device";; off) command="关闭$device";;
        raise) command="升起$device";; lower) command="降下$device";;
        stop) command="停止$device";; scene) command="执行$device";;
        open_to) command="把${device}打开到百分之$value";;
        close_to) command="把${device}关闭到百分之$value";;
        flush) command='帮我冲一下厕所';;
        fresh_air_on) command="打开$device的新风";; fresh_air_off) command="关闭$device的新风";;
        temperature) command="把$device的温度设为$value度";;
        brightness) command="把$device亮度设为百分之$value";;
        mode|comfort)
            setting=$(hvac_setting_word "$value") || end 1 invalid '不支持该空调模式。'
            command="把$device切换到$setting模式";;
        light_mode)
            case "$value" in moonlight) setting=月光;; highlight) setting=高亮;; esac
            command="把$device切换到$setting模式";;
        light_color)
            case "$value" in white) setting=白色;; yellow) setting=黄色;; esac
            command="把$device调成$setting";;
        query_temperature) command="${query_device}现在多少度";;
        query_target_temperature) command="${query_device}设定温度是多少";;
        query_humidity) command="${query_device}现在的湿度是多少";;
        query_climate) command="${query_device}现在的温度和湿度分别是多少";;
        query_status) command="${query_device}现在是什么状态";;
        query_hvac_mode) command="${query_device}的运行模式是什么";;
        *) end 1 unsupported '这项操作尚未开放给小爱转发。';;
    esac
    native_context_action "$command"
}

query_reading() {
    local answer=$1
    [ -n "$answer" ] && [ "${#answer}" -le 336 ] || return 1
    printf '%s\n' "$answer" | LC_ALL=C awk 'NR != 1 || /[[:cntrl:]]/ {exit 1}' || return 1
    case "$answer" in
        *不支持查询*|*没有查到*|*没查到*|*查不到*|*没有找到*|*找不到设备*)
            printf '%s\n' "$answer"; return 0;;
    esac
    # Require the requested units. A submit acknowledgment or an echo of the
    # question is not a reading, even when the stock request was accepted.
    case "$action" in
        query_temperature|query_target_temperature|query_climate)
            printf '%s\n' "$answer" | LC_ALL=C grep -Eq '([0-9]|零|一|二|两|三|四|五|六|七|八|九|十)[[:blank:]]*(摄氏度|℃|°[Cc]|度)' || return 1;;
    esac
    case "$action" in
        query_humidity|query_climate)
            case "$answer" in *湿度*) ;; *) return 1;; esac
            printf '%s\n' "$answer" | LC_ALL=C grep -Eq '[0-9][[:blank:]]*(%|％)|百分之[[:blank:]]*([0-9]|零|一|二|两|三|四|五|六|七|八|九|十)' || return 1;;
    esac
    case "$action:$answer" in
        query_status:*离线*|query_status:*不在线*|query_status:*开着*|query_status:*关着*|query_status:*已开*|query_status:*已关*|query_status:*开启*|query_status:*关闭*|query_status:*打开*|query_status:*暂停*|query_status:*停止*|query_status:*运行*|query_status:*不可用*|query_status:*未连接*|query_status:*在线*|query_status:*%*|query_status:*％*) ;;
        query_status:*) return 1;;
        query_hvac_mode:*制热模式*|query_hvac_mode:*制冷模式*|query_hvac_mode:*送风模式*|query_hvac_mode:*除湿模式*|query_hvac_mode:*自动模式*|query_hvac_mode:*模式是制热*|query_hvac_mode:*模式是制冷*|query_hvac_mode:*模式是送风*|query_hvac_mode:*模式是除湿*|query_hvac_mode:*模式是自动*) ;;
        query_hvac_mode:*) return 1;;
        query_weather:*晴*|query_weather:*雨*|query_weather:*雪*|query_weather:*阴*|query_weather:*多云*|query_weather:*雾*|query_weather:*大风*|query_weather:*气温*) ;;
        query_weather:*) return 1;;
    esac
    printf '%s\n' "$answer"
}

instruction_cursor() {
    LC_ALL=C ls -Lidn "$native_instructions" 2>/dev/null |
        awk 'NR == 1 && $1 ~ /^[0-9]+$/ && $6 ~ /^[0-9]+$/ {print $1 ":" $6; found=1} END {exit !found}'
}

native_query_result() {
    local dialog=$1 info=$2 cursor=$3 command_text=$4
    local answer line text identity start_size start_id previous='' attempt=0 limit=20 exact_id=0
    answer=$(get "$info" '@.nlp_result.text' 2>/dev/null) || answer=''
    if [ "$answer" != "$command_text" ] && query_reading "$answer"; then return 0; fi
    start_id=${cursor%:*}
    start_size=${cursor##*:}
    # The stock logger can truncate the file in place when starting a new
    # NLP request. Its fresh 128-bit dialogue IDs allow a bounded tail read
    # even if the pre-request byte offset is no longer valid.
    case "$dialog" in *[!0-9a-fA-F]*) ;; *) [ "${#dialog}" -ne 32 ] || exact_id=1;; esac
    [ "$exact_id" = 1 ] || { [ -n "$start_id" ] && [ -n "$start_size" ]; } || return 1
    [ "${capture_tts:-0}" != 1 ] || limit=80
    if [ "${LX06_HOME_FAST_QUERY:-0}" = 1 ]; then limit=28; fi
    while [ "$attempt" -lt "$limit" ]; do
        # A rotation or truncation removes our starting cursor. Only inspect
        # fresh, bounded lines belonging to this exact returned dialog.
        identity=$(instruction_cursor) || identity=''
        if [ "$exact_id" = 1 ] || { [ "${identity%:*}" = "$start_id" ] && [ "${identity##*:}" -ge "$start_size" ]; }; then
            answer=$(
                { if [ "$exact_id" = 1 ]; then
                      tail -c 65536 "$native_instructions" 2>/dev/null
                  else
                      tail -c "+$((start_size + 1))" "$native_instructions" | head -c 65536
                  fi; } |
                    grep -F -- "$dialog" | head -n 24 |
                    { reading=''
                      while IFS= read -r line; do
                        case "$line" in *\{*) line="{${line#*\{}";; *) continue;; esac
                        [ "$(get "$line" '@.header.dialog_id' 2>/dev/null)" = "$dialog" ] || continue
                        [ "$(get "$line" '@.header.namespace' 2>/dev/null)" = SpeechSynthesizer ] || continue
                        case "$(get "$line" '@.header.name' 2>/dev/null)" in Speak|SpeakStream) ;; *) continue;; esac
                        text=$(get "$line" '@.payload.text' 2>/dev/null) || continue
                        [ -n "$text" ] && [ "$text" != "$command_text" ] || continue
                        reading=$reading$text
                        [ "${#reading}" -le 336 ] || break
                        case "$action" in
                            query_weather|query_dialogue) ;;
                            *) query_reading "$reading" && break;;
                        esac
                      done
                      case "$action" in query_weather|query_dialogue) query_reading "$reading";; esac; }
            ) || answer=''
            if [ -n "$answer" ]; then
                if [ "$action" = query_weather ] && [ "$previous" != "$answer" ] &&
                   [ "$attempt" -lt "$((limit - 1))" ]; then
                    previous=$answer
                    attempt=$((attempt+1))
                    sleep 0.12
                    continue
                fi
                if [ "$exact_id" != 1 ]; then
                    identity=$(instruction_cursor) || return 1
                    [ "${identity%:*}" = "$start_id" ] && [ "${identity##*:}" -gt "$start_size" ] || return 1
                fi
                printf '%s\n' "$answer"
                return 0
            fi
        else
            return 1
        fi
        attempt=$((attempt+1))
        [ "$attempt" -eq "$limit" ] || sleep 0.10
    done
    return 1
}

capture_ready() {
    local owner gate name
    [ -d "$query_dir" ] && [ ! -L "$query_dir" ] && [ -O "$query_dir" ] || return 1
    [ -f "$query_ready" ] && [ ! -L "$query_ready" ] && [ -O "$query_ready" ] &&
        [ -f "$query_gate" ] && [ ! -L "$query_gate" ] && [ -O "$query_gate" ] || return 1
    read -r owner <"$query_ready" && read -r gate _ <"$query_gate" || return 1
    case "$owner:$gate" in *[!0-9:]*|:*|*:) return 1;; esac
    read -r name <"/proc/$owner/comm" && [ "$name" = official-router ] &&
        read -r name <"/proc/$gate/comm" && [ "$name" = mico_aivs_lab ]
}

capture_mark() {
    local tick
    read -r tick _ </proc/uptime || return 1
    printf '%s %s\n' "$((${tick%%.*} + 15))" "$1" >"$query_capture.new" &&
        mv -f "$query_capture.new" "$query_capture"
}

native_request() {
    local request reply info dialog cursor='' answer command_text=$1 capture_tts=0
    case "$action" in
        query_*)
            cursor=$(instruction_cursor) || cursor=''
            if capture_ready; then
                exec 8>"$query_capture.lock"
                if flock -n 8 && capture_mark -; then capture_tts=1; fi
            fi;;
    esac
    json_init
    json_add_string nlp_text "$1"
    json_add_string caller wakeup
    json_add_int nlp 1
    json_add_int nlp_execute 1
    # Queries can capture the native text only when the router can suppress
    # playback for the exact returned dialogue. Operations never request TTS.
    json_add_int tts "$capture_tts"
    json_add_int tts_play 0
    json_add_int tts_save 0
    request=$(json_dump)
    reply=$("$native_ubus" -S -t 2 call mibrain ai_service "$request") ||
        end 1 unconfirmed '未收到接收回执，不能确认结果。'
    [ "$(get "$reply" '@.code')" = 0 ] || end 1 failed '请求未被受理。'
    info=$(get "$reply" '@.info') || info=''
    dialog=$(get "$info" '@.dialog_id') || dialog=''
    case "$dialog" in ''|*[!0-9A-Za-z_-]*) end 1 unconfirmed '没有收到可核对的请求回执。';; esac
    [ "${#dialog}" -le 80 ] || end 1 unconfirmed '没有收到可核对的请求回执。'
    [ "$capture_tts" = 0 ] || capture_mark "$dialog" ||
        end 1 unconfirmed '未能建立查询会话，无法核对结果。'
    case "$action" in
        query_*)
            if answer=$(native_query_result "$dialog" "$info" "$cursor" "$command_text"); then
                case "$answer" in
                    *不支持查询*|*没有查到*|*没查到*|*查不到*|*没有找到*|*找不到设备*)
                        end 1 unavailable "$answer";;
                esac
                end 0 confirmed "$answer"
            fi
            if [ "$action" = query_weather ]; then end 1 unconfirmed '小爱已受理查询，但没有回传天气。'; fi
            end 1 unconfirmed '查询已受理，但没有回传设备状态或读数。';;
    esac
    end 0 accepted '操作指令已受理，未返回设备执行结果。'
}

check_native_text() {
    local spoken=$1 guard
    [ -n "$spoken" ] && [ "${#spoken}" -lt 192 ] ||
        end 1 invalid '没有可转发的本轮操作。'
    case "$(phrase_key "$spoken")" in
        开|关|打开|开启|关闭|关掉|切换|调整|设置|查询|执行|启动)
            end 1 unconfirmed '这一项缺少设备或操作内容。';;
    esac
    # 门厅 is a room label; 打开门厅的灯 is not an open-door command.
    guard=$(printf '%s' "$spoken" | sed 's/门厅/玄关/g')
    case "$guard" in
        *门禁*|*门锁*|*门铃*|*玻璃门*|*小区门*|*小区的门*|*车库门*|*道闸*|*闸机*|*解锁*|*开锁*|*开门*|*打开*门|*发短信*|*打电话*|*发消息*|*购物*|*付款*)
            end 1 unsupported '此操作需要使用专用设备路径，未转发。';;
    esac
    printf '%s\n' "$spoken" | LC_ALL=C awk 'NR>1 || /[[:cntrl:]]/ {exit 1}' ||
        end 1 invalid '语音操作格式无效。'
}

native_context_action() {
    check_native_text "$1"
    native_request "$1"
}

weather_query_text() {
    case "$1" in
        *天气怎么样|*天气如何|*天气预报|*会下雨吗|*会下雪吗|查天气|查个天气|查下天气|查一下天气|查询天气) return 0;;
        *) return 1;;
    esac
}

ordinary_dialogue() {
    local key
    key=$(query_key "$1")
    case "$key" in
        *然后*|*同时*|*并且*|*以及*|*顺便*|*，*|*,*|*；*|*打开*|*关闭*|*开启*|*切换*) return 1;;
    esac
    if weather_query_text "$key"; then return 0; fi
    case "$key" in
        讲*笑话|说*笑话|来*笑话|讲*故事|说*故事|现在几点|今天星期几|今天周几|今天几号)
            return 0;;
        *) return 1;;
    esac
}

query_text_ok() {
    local key
    key=$(query_key "$1")
    case "$key" in
        *然后*|*同时*|*并且*|*以及*|*顺便*|*打开*|*关闭*|*开启*|*设为*|*设置*|*调整*|*调到*|*切换*|*冲一下*) return 1;;
    esac
    if [ "${2:-}" = weather ] && weather_query_text "$key"; then return 0; fi
    case "$key" in
        *多少|*是多少|*多少度|*几度|*什么状态|*状态是什么|*状态怎么样|*现在怎么样|*在线吗|*是否在线|*开着吗|*关着吗|*开了吗|*关了吗|*有没有开|*有没有关|*开了没有|*关了没有|*开着还是关着|*关着还是开着|*开着还是关着的|*关着还是开着的) return 0;;
        查询*温度|查询*湿度|查询*状态|播报*温度|播报*湿度|播报*状态) return 0;;
        *) return 1;;
    esac
}

native_query_phrase() {
    if weather_query_text "$(query_key "$1")" && query_text_ok "$1" weather; then
        action=query_weather
        native_context_action "$1"
    fi
    if ordinary_dialogue "$1"; then
        action=query_dialogue
        native_context_action "$1"
    fi
    query_text_ok "$1" weather || end 1 invalid '请填写天气、设备状态或读数的查询通道词。'
    case "$1" in
        *温度*湿度*|*湿度*温度*|*温湿度*) action=query_climate;;
        *湿度*) action=query_humidity;;
        *温度*|*多少度*|*几度*) action=query_temperature;;
        *)
            action=query_status
            local key canonical_device
            key=$(query_key "$1")
            if device=$(status_target "$1") && canonical_device=$(native_light_alias "$device"); then
                device=$canonical_device
                native_action
            fi
            case "$key" in
                查询*状态|*状态是什么)
                    if device=$(status_target "$1"); then native_action; fi;;
            esac;;
    esac
    native_context_action "$1"
}

batch_phrase() {
    local op="$1" device="$2" setting="$3"
    case "$op" in
        manual|native|query_manual) spoken_clause "$setting" "$utterance";;
        on) spoken_clause "打开$device" "$utterance" || spoken_clause "开启$device" "$utterance" || spoken_clause "开$device" "$utterance";;
        off) spoken_clause "关闭$device" "$utterance" || spoken_clause "关上$device" "$utterance" || spoken_clause "关掉$device" "$utterance";;
        fresh_air_on) printf '打开%s的新风\n' "$device";;
        fresh_air_off) printf '关闭%s的新风\n' "$device";;
        mode)
            [ "$setting" = fan ] &&
                { spoken_clause "打开$device的新风" "$utterance" || spoken_clause "开启$device的新风" "$utterance" ||
                  spoken_clause "开$device的新风" "$utterance"; };;
        *) return 1;;
    esac
}

run_batch_phrase() {
    local op="$1" clause="$2" match="$3" permission="$4"
    action=$op
    if [ -n "$match" ]; then
        case "${match%%|*}:$op" in
            native_query:manual|native_query:native|native_query:query_*) ;;
            native_query:*) end 1 invalid '查询通道词需要用查询方式执行。';;
            native:query_manual) ;;
            *:query_manual) end 1 unsupported '该通道词未设置为由小爱查询。';;
            native:*|unsupported:*) ;;
            *) [ "$permission" = 1 ] || end 1 unconfirmed '未收到本轮脚本执行许可。';;
        esac
        LX06_HOME_SCRIPT_GATE=0
        run_custom_phrase "$match"
    fi
    case "$op" in
        native)
            if ordinary_dialogue "$clause"; then end 0 dialogue ''; fi
            if query_text_ok "$clause"; then native_query_phrase "$clause"; fi
            native_context_action "$clause";;
        *) end 1 unknown '未找到与原话相符的自定义通道词。';;
    esac
}

show() (
    json_init
    json_add_string message "$1"
    json_add_object options
    json_add_array device_scripts
    json_add_object ''
    json_add_string value unbound
    json_add_string label '未绑定脚本'
    json_close_object
    json_add_object ''
    json_add_string value native
    json_add_string label '由小爱执行'
    json_close_object
    json_add_object ''
    json_add_string value native_query
    json_add_string label '由小爱查询'
    json_close_object
    json_add_object ''
    json_add_string value unsupported
    json_add_string label '此设备不支持该操作'
    json_close_object
    n=0
    for f in "$apps"/*.sh; do
        [ "$n" -lt 32 ] || break
        name=${f##*/}
        script_ok "$name" "${#name}" || continue
        n=$((n+1))
        json_add_object ''
        json_add_string value "$name"
        json_add_string label "$name"
        json_close_object
    done
    json_close_array
    json_close_object
    json_dump
    if [ "${2:-}" = load ] || [ "${2:-}" = save ]; then
        rows=$(device_rows) || rows='[]'
        room=$(configured_room) || room=''
        end_ctrl=$(saved_value end_dialog_after_control 2>/dev/null) || end_ctrl='false'
        case "$end_ctrl" in true|false) ;; *) end_ctrl='false';; esac
        json_init
        json_add_string message "$1"
        json_add_object values
        json_add_string speaker_room "$room"
        json_add_string end_dialog_after_control "$end_ctrl"
        json_add_string manual_devices "$rows"
        json_close_object
        json_dump
    fi
)

case "${1:-}" in
    --web-action)
        case "${2:-}" in
            load) show '免登录使用小爱的房间和设备。通道词可用逗号填写多个说法，第一项是转发给小爱的语句。' load;;
            save)
                payload=$(head -c 8193)
                [ "${#payload}" -le 8192 ] || exit 1
                room=$(get "$payload" '@.values.speaker_room') || room=''
                [ -z "$room" ] || name_ok "$room" || {
                    printf '%s\n' '{"message":"请填写有效的房间名。"}'; exit 1; }
                rows=$(get "$payload" '@.values.manual_devices') || exit 1
                keys='|'; i=0
                while [ "$i" -lt 16 ]; do
                    row=$(get "$rows" "@[$i].fields") || break
                    label=$(get "$row" '@.name') || exit 1
                    target=$(get "$row" '@.target') || exit 1
                    kind=$(get "$row" '@.kind') || kind=''
                    case "$kind" in ''|开关|升降|情景|打开|关闭|按脚本支持|仅登记) ;; *) exit 1;; esac
                    case "$target" in unbound|native|native_query|unsupported) ;; *) script_ok "$target" "${#target}" || exit 1;; esac
                    if [ -n "$kind" ] && name_ok "$label"; then
                        list=$label
                    else
                        [ "$target" != unbound ] || exit 1
                        list=$(phrase_list "$label") || {
                            printf '%s\n' '{"message":"请填写有效的 MCP 通道词，多个通道词用逗号分隔。"}'
                            exit 1
                        }
                    fi
                    while IFS= read -r alias; do
                        if [ "$target" = native_query ] && ! query_text_ok "$alias" weather && ! ordinary_dialogue "$alias"; then
                            printf '%s\n' '{"message":"由小爱查询接受天气、设备状态或读数等查询通道词。"}'
                            exit 1
                        fi
                        key=$(phrase_key "$alias")
                        [ -n "$key" ] || exit 1
                        case "$keys" in *"|$key|"*)
                            printf '%s\n' '{"message":"MCP 通道词重复，请检查各页的自定义设备。"}'
                            exit 1;;
                        esac
                        keys="$keys$key|"
                    done <<EOF
$list
EOF
                    if [ "$kind" = 按脚本支持 ] && name_ok "$label"; then
                        if [ "$target" = native ] || [ "$target" = unbound ] ||
                            ! script_actions "$(head -c 1024 "$apps/$target")" >/dev/null; then
                            printf '%s\n' '{"message":"所选脚本未声明支持的操作，请手动选择。"}'
                            exit 1
                        fi
                    fi
                    i=$((i+1))
                done
                if [ "$i" = 16 ] && get "$rows" '@[16]' >/dev/null; then exit 1; fi
                printf '%s' "$payload" | "$settings" save "$installed" >/dev/null || exit 1
                show '智能家居配置已保存。' save;;
            *) exit 2;;
        esac
        exit;;
    --home-mcp-volume)
        [ "$#" -eq 3 ] || exit 2
        speaker_volume "$2" "$3";;
    --home-mcp-action) ;;
    *) printf '%s\n' '米家 MCP 已上传。请在小智的 MCP 扩展中选择此脚本。'; exit 0;;
esac

[ "$#" -eq 4 ] || [ "$#" -eq 5 ] || exit 2
action=$2 device=$3 value=$4 utterance=${5:-}
# A gateway can send a single native call for a multi-clause utterance.
# Route each original clause through the same checks as a typed batch.
if [ "$action:$device" = native:当前房间 ] && [ -n "$utterance" ] && [ "$value" = "$utterance" ]; then
    split_status=0
    if clauses=$(clause_lines "$utterance" | LC_ALL=C awk '
        /^[[:blank:]]*$/ {next}
        length($0)>96 || /[[:cntrl:]]/ {bad=1}
        {if (++n>12) bad=1; else print "native\t当前房间\t" $0}
        END {if (bad) exit 2; if (n<2) exit 1}'); then
        action=batch device=多项设备 value=$clauses
    else
        split_status=$?
    fi
    [ "$split_status" -le 1 ] || end 1 invalid '组合指令超过 12 项或包含无法处理的分句。'
fi
if [ -n "$utterance" ] && [ "${LX06_HOME_BATCH_ITEM:-}" != 1 ]; then
    case "$action:$device" in
        on:*灯|off:*灯)
            if clauses=$(aliased_light_batch "$action" "$device" "$utterance"); then
                action=batch device=多项设备 value=$clauses
            fi;;
    esac
fi
if [ "$action" = inventory ]; then
    if room=$(configured_room); then end 0 confirmed "本音箱配置在${room}。"; fi
    end 1 unavailable '控制使用小爱音箱原有房间。可在米家 MCP 配置中填写音箱所在房间。'
fi
if [ "$action" != batch ] && [ "${LX06_HOME_BATCH_ITEM:-}" != 1 ] && [ -n "$utterance" ]; then
    match_rc=0
    phrase_match=$(find_custom_phrase "$utterance") || match_rc=$?
    case "$match_rc" in
        0)
            case "${phrase_match%%|*}:$action" in
                native_query:manual|native_query:native|native_query:query_*) run_custom_phrase "$phrase_match";;
                native_query:*) ;;
                *) run_custom_phrase "$phrase_match";;
            esac;;
        2) end 1 ambiguous '两条手动设置匹配同一个 MCP 通道词，未执行。';;
    esac
fi
# A typed batch item can arrive without text, but an exact native alias
# still identifies the same device. Script-backed phrases require speech.
if [ -z "$utterance" ]; then
    case "$action:$device" in
        on:*灯) alias_phrase="打开$device";;
        off:*灯) alias_phrase="关闭$device";;
        *) alias_phrase='';;
    esac
    if [ -n "$alias_phrase" ]; then
        alias_match=$(find_custom_phrase "$alias_phrase") || alias_match=''
        case "$alias_match" in native\|*) run_custom_phrase "$alias_match";; esac
    fi
fi
if [ "$action" = manual ] || [ "$action" = query_manual ]; then
    end 1 unknown '本轮原话未匹配任何已保存的 MCP 通道词，未执行。'
fi
if [ "$action" != batch ] && [ -n "$utterance" ] && ordinary_dialogue "$utterance"; then
    end 1 unknown '这条问题没有配置小爱查询，请按普通对话处理。'
fi
if [ "$action" = batch ]; then
    [ "$device" = 多项设备 ] && [ "${#value}" -le 1023 ] || end 1 invalid '多项操作格式无效。'
    # Validate the full batch before performing the first side effect.
    # Arguments cannot contain NUL. Use index for CR because BusyBox awk
    # truncates a regular expression at a decoded NUL byte.
    printf '%s\n' "$value" | LC_ALL=C awk -F '\t' '
        NF!=3 || length($2)>96 || $2=="" || index($0,"\r") {bad=1}
        $1 !~ /^(on|off|brightness|temperature|mode|comfort|light_color|light_mode|fresh_air_on|fresh_air_off|raise|lower|stop|open_to|close_to|scene|flush|native|manual|query_manual|query_temperature|query_target_temperature|query_humidity|query_climate|query_status)$/ {bad=1}
        $1 ~ /^(native|manual|query_manual)$/ && ($3=="" || length($3)>96) {bad=1}
        $1=="native" && $2!="当前房间" {bad=1}
        $1 ~ /^(manual|query_manual)$/ && $2!="MCP通道词" {bad=1}
        $1 ~ /^(open_to|close_to|brightness)$/ && ($3 !~ /^(0|[1-9][0-9]?|100)$/ || ($1=="brightness" && $3=="0")) {bad=1}
        $1=="temperature" && $3 !~ /^-?(0|[1-9][0-9]?[0-9]?[0-9]?)(\.[0-9][0-9]?[0-9]?)?$/ {bad=1}
        $1=="mode" && $3 !~ /^(cool|heat|auto|dry|fan)$/ {bad=1}
        $1=="comfort" && $3 !~ /^(cool|heat)$/ {bad=1}
        $1=="light_mode" && $3 !~ /^(moonlight|highlight)$/ {bad=1}
        $1=="light_color" && $3 !~ /^(white|yellow)$/ {bad=1}
        $1 !~ /^(open_to|close_to|brightness|temperature|mode|comfort|light_mode|light_color|native|manual|query_manual)$/ && $3!="" {bad=1}
        END {exit(bad || NR<2 || NR>12)}' || end 1 invalid '多项操作格式无效。'
    # Keep stdin available for the acknowledgement socket. Read a permit
    # once, at the first actual script binding, without delaying native items.
    permission=''
    tab=$(printf '\t')
    newline='
'
    idx=0 failed=0 detail='' query_message='' handled='|' last_air='' last_light='' transitions=''
    batch_rows=$(device_rows) || batch_rows='[]'
    remaining=$value
    while [ -n "$remaining" ]; do
        row=${remaining%%"$newline"*}
        if [ "$row" = "$remaining" ]; then remaining=''; else remaining=${remaining#*"$newline"}; fi
        IFS="$tab" read -r op target setting <<EOF
$row
EOF
        idx=$((idx+1))
        if [ "$op" = temperature ] && batch_wants_ac_start "$utterance" "$target" &&
            ! printf '%s\n' "$value" | LC_ALL=C awk -F '\t' -v t="$target" '
                $2==t && $1~/^(on|off|comfort)$/ { found=1 } END { exit(!found) }'; then
            reply=$(LX06_HOME_BATCH_ITEM=1 /bin/sh "$0" --home-mcp-action on "$target" '') || reply='{}'
            code=$(get "$reply" '@.code') || code=1
            if [ "$code" = 0 ]; then
                detail="$detail $target 开机指令已受理。"
            else
                message=$(get "$reply" '@.message') || message='未收到开机回执。'
                detail="$detail 第${idx}项（$target）：$message 未继续设置温度。"
                failed=1
                continue
            fi
        fi
        clause='' match='' match_rc=0
        case "$op" in
            on|off|manual|native|query_manual|fresh_air_on|fresh_air_off|mode)
                clause=$(batch_phrase "$op" "$target" "$setting") || clause=''
                if [ -n "$clause" ]; then match=$(find_custom_phrase "$clause" "$batch_rows") || match_rc=$?; fi;;
        esac
        transition_device='' transition_kind='' transition_value='' query_device=''
        # A native compound carries the original clause; type the HVAC part
        # locally so an unrelated scene or query cannot change its target.
        if [ "$op" = native ] && [ -n "$clause" ] && ! query_text_ok "$clause"; then
            key=$(phrase_key "$clause" | sed -E 's/^(请)?(先|再)(打开|开启|关闭|关掉|把|切换到)/\3/')
            if spoken_hvac_clause "$key" "$last_air"; then
                if [ -z "$match" ] || { [ -n "$hvac_device" ] && [ "$hvac_device" != 空调 ]; }; then
                    if [ -n "$hvac_device" ]; then
                        target=$hvac_device setting=$hvac_setting op=$hvac_action
                        match='' match_rc=0
                        last_air=$target
                    else
                        op=unresolved_hvac
                    fi
                fi
            elif split_device_phrase "$key"; then
                case "$phrase_action:$phrase_device" in
                    on:*空调|off:*空调)
                        case "$phrase_device" in *和*|*与*|*或者*|*,*) last_air='';;
                            *) last_air=$phrase_device;;
                        esac;;
                esac
                case "$phrase_action" in
                    on|off)
                        transition_device=$phrase_device transition_kind=power transition_value=$phrase_action;;
                esac
                case "$phrase_device" in *灯|*灯光|*灯带|*灯泡) last_light=$phrase_device;; esac
            fi
        elif [ "$op" = native ] && [ -n "$clause" ]; then
            query_device=$(status_target "$clause") || query_device=''
        fi
        if [ -n "$transition_device" ]; then
            canonical_light=$(native_light_alias "$transition_device" "$batch_rows") &&
                transition_device=$canonical_light
        fi
        if [ -n "$query_device" ]; then
            canonical_light=$(native_light_alias "$query_device" "$batch_rows") && query_device=$canonical_light
        fi
        if [ -z "$match" ]; then
            case "$op:$target" in
                on:*|off:*) transition_device=$target transition_kind=power transition_value=$op;;
                mode:*空调|comfort:*空调)
                    last_air=$target
                    transition_device=$target transition_kind=mode transition_value=$setting;;
                query_status:*) query_device=$target;;
            esac
        fi
        case "$query_device:$match" in
            *空调:)
                prior_change=$(latest_transition "$transitions" "$query_device" last)
                # XiaoAI accepts the operation before the air conditioner applies it.
                case "$prior_change" in on|off|cool|heat|auto|dry|fan) sleep 2.5;; esac;;
        esac

        if [ "$match_rc" = 2 ]; then
            reply=$(generate 1 ambiguous '该通道词有重复设置。')
        elif [ "$op" = unresolved_hvac ]; then
            reply=$(generate 1 unconfirmed '请说明要调哪一台空调。')
        elif [ "$op" = temperature ] && [ "${target%空调}" != "$target" ]; then
            wanted_mode=$(latest_transition "$transitions" "$target" mode)
            wanted_power=$(latest_transition "$transitions" "$target" power)
            if [ -n "$wanted_mode" ] && ! confirm_hvac_transition "$target" mode "$wanted_mode"; then
                reply=$(generate 1 unconfirmed '尚未确认空调已切换到指定模式，未继续设置温度。')
            elif [ -z "$wanted_mode" ] && [ "$wanted_power" = on ] &&
                 ! confirm_hvac_transition "$target" power on; then
                reply=$(generate 1 unconfirmed '尚未确认空调已开机，未继续设置温度。')
            else
                reply=$(LX06_HOME_BATCH_ITEM=1 /bin/sh "$0" --home-mcp-action "$op" "$target" "$setting") || reply='{}'
            fi
        elif [ -n "$match" ]; then
            key=$(phrase_key "$clause")
            case "$handled" in
                *"|$key|"*) reply=$(generate 1 duplicate '本轮已处理该通道词。');;
                *) handled="$handled$key|"
                   case "${match%%|*}:$permission" in
                       *.sh:) if script_dispatch_allowed; then permission=1; else permission=0; fi;;
                   esac
                   reply=$(run_batch_phrase "$op" "$clause" "$match" "$permission") || reply='{}';;
            esac
        else
            case "$op" in
                native|manual|query_manual)
                    if [ -n "$clause" ]; then
                        if [ "$op" = native ]; then
                            case "$clause" in
                                灯光调*|灯光设*) [ -z "$last_light" ] || clause="$last_light${clause#灯光}";;
                            esac
                        fi
                        reply=$(run_batch_phrase "$op" "$clause" '' "$permission") || reply='{}'
                    else
                        reply=$(action=$op; generate 1 unconfirmed '该操作与本轮原话不符。')
                    fi;;
                *) reply=$(LX06_HOME_BATCH_ITEM=1 /bin/sh "$0" --home-mcp-action "$op" "$target" "$setting") || reply='{}';;
            esac
        fi
        case "$query_device:$match" in
            *空调:) ;;
            ?*:)
                expected_power=$(latest_transition "$transitions" "$query_device" power)
                case "$expected_power" in
                    on|off)
                        first_msg=$(get "$reply" '@.message') || first_msg=''
                        if ! power_reading_matches "$expected_power" "$first_msg"; then
                            sleep 0.35
                            fresher=$(action=query_status; device=$query_device; native_action) || fresher='{}'
                            [ "$(get "$fresher" '@.code')" != 0 ] || reply=$fresher
                        fi;;
                esac;;
        esac
        code=$(get "$reply" '@.code') || code=1
        if [ -n "$transition_device" ] && [ "$match_rc" != 2 ]; then
            [ "$code" = 0 ] || transition_value=failed
            transitions=$(printf '%s\n%s\t%s\t%s' "$transitions" "$transition_device" "$transition_kind" "$transition_value")
        fi
        if [ "$code" = 0 ]; then
            case "$op:${clause:-}" in
                scene:*|native:切换到*模式|native:执行*模式|native:进入*模式)
                    transitions=$(printf '%s\n' "$transitions" | LC_ALL=C awk -F '\t' '$1 ~ /空调$/');;
            esac
        fi
        message=$(get "$reply" '@.message') || message='未收到有效回执。'
        status=$(get "$reply" '@.status') || status=''
        [ "$status" != dialogue ] || continue
        spoken=$(get "$reply" '@.query_message') || spoken=''
        case "$op" in query_*) [ -n "$spoken" ] || spoken=$message;; esac
        if [ -n "$spoken" ]; then
            label="${query_device:+（设备名：$query_device）}"
            answer="${query_message:+$query_message }第${idx}项查询$label：$spoken"
            if [ "${#answer}" -gt 768 ] && [ -n "$label" ]; then
                answer="${query_message:+$query_message }第${idx}项查询：$spoken"
            fi
            [ "${#answer}" -le 768 ] && query_message=$answer
        fi
        if [ "$code" != 0 ]; then
            outcome=未完成; failed=1
        elif [ "$status" = confirmed ]; then
            outcome=已确认
        else
            outcome=已受理; message=''
        fi
        if [ "${#message}" -gt 100 ]; then message=''; fi
        detail="$detail 第${idx}项（$target / $op）：$outcome${message:+，$message}。"
    done
    [ "$failed" = 0 ] || end 1 partial "$detail"
    end 0 accepted "$detail"
fi
name_ok "$device" || end 1 invalid '设备或情景名称无效。'
case "$action" in
    fresh_air_on|fresh_air_off)
        clause=$(batch_phrase "$action" "$device" "$value")
        match_rc=0
        phrase_match=$(find_custom_phrase "$clause") || match_rc=$?
        [ "$match_rc" != 2 ] || end 1 ambiguous '两条手动设置匹配同一个 MCP 通道词，未执行。'
        [ "${phrase_match%%|*}" != unsupported ] || run_custom_phrase "$phrase_match";;
esac
if [ "$action" = native ]; then
    [ "$device" = 当前房间 ] || end 1 invalid '原厂语境请求无效。'
    if query_text_ok "$value"; then native_query_phrase "$value"; fi
    native_context_action "$value"
fi
case "$action:$value" in
    on:|off:|raise:|lower:|stop:|scene:|flush:|fresh_air_on:|fresh_air_off:|query_temperature:|query_target_temperature:|query_humidity:|query_climate:|query_status:) ;;
    mode:cool|mode:heat|mode:auto|mode:dry|mode:fan|comfort:heat|comfort:cool|light_color:white|light_color:yellow|light_mode:moonlight|light_mode:highlight) ;;
    temperature:*)
        celsius_ok "$value" || end 1 invalid '温度设定值无效。';;
    open_to:*|close_to:*)
        is_uint "$value" || end 1 invalid '开合比例应为 0 至 100。';;
    brightness:*)
        is_uint "$value" && [ "$value" -ge 1 ] || end 1 invalid '亮度应为 1 至 100。';;
    *) end 1 invalid '不支持该操作。';;
esac

manual_row=$(find_custom "$device") || manual_row=''
manual_target=''
if [ -n "$manual_row" ]; then
    manual_target=$(get "$manual_row" '@.target') || exit 2
    if [ "${LX06_HOME_BATCH_ITEM:-}" = 1 ] && [ "$manual_target" != native ]; then
        end 1 unsupported '组合中的脚本设备需要匹配本轮 MCP 通道词。'
    fi
fi

if [ -n "$manual_row" ]; then
    device=$(get "$manual_row" '@.name') || exit 2
    target=$manual_target
    kind=$(get "$manual_row" '@.kind') || exit 2
    [ "$target" != unbound ] && [ "$kind" != 仅登记 ] || end 1 unavailable '自定义设备未绑定动作。'
    case "$kind:$action" in 开关:on|开关:off|升降:raise|升降:lower|升降:stop|情景:scene|打开:on|关闭:off) ;;
        按脚本支持:*) [ "$target" != native ] || end 1 unsupported '请选择小爱支持的操作。';;
        开关:query_status) [ "$target" = native ] || end 1 unsupported '该脚本没有声明查询能力。';;
        *) end 1 unsupported '这项操作未在自定义设备中启用。';; esac
    if [ "$target" = native ]; then native_action; fi
    script_ok "$target" "${#target}" || end 1 unavailable '绑定的设备脚本不可用。'
    exec 7< "$apps/$target"
    header=$(head -c 1024 /proc/self/fd/7)
    [ ! -L "$apps/$target" ] && [ "$apps/$target" -ef /proc/self/fd/7 ] &&
        script_header "$header" || end 1 unavailable '绑定的设备脚本已变更。'
    declaration=0
    allowed=$(script_actions "$header") || declaration=$?
    case "$declaration" in
        0) case ",$allowed," in *",$action,"*) ;; *) end 1 unsupported '绑定的脚本不支持这项操作。';; esac;;
        1) [ "$kind" != 按脚本支持 ] || end 1 unavailable '绑定的脚本未声明支持的操作。';;
        *) end 1 unavailable '绑定的脚本操作声明无效。';;
    esac
    require_script_dispatch
    export LX06_HOME_DEVICE_PATH="$apps/$target"
    exec_device_with_timeout 4 /bin/sh /proc/self/fd/7 --home-device-action "$action" "$device" "$value"
fi

# The built-in service resolves room context, names, and device capabilities.
case "$device" in
    *门禁*|*门锁*|*门铃*|*车库*|*道闸*|*闸机*|*门)
        end 1 unavailable '此设备需要明确绑定控制脚本。';;
esac
if [ -n "$utterance" ]; then
    check_native_text "$utterance"
    case "$action:$utterance" in
        comfort:*) ;; # Convert indirect statements about feeling cold or hot.
        query_*:*) ;; # Use the typed, read-only query rather than forwarding free-form speech.
        scene:*|open_to:*|close_to:*|stop:*|*:*打开*|*:*关闭*|*:*关上*|*:*拉开*|*:*拉上*|*:*开灯*|*:*关灯*|*:*开一下*|*:*关一下*|*:*关掉*|*:*开启*|*:*启用*|*:*进入*|*:*执行*|*:*切换*|*:*调*|*:*设*|*:*升*|*:*降*|*:*收起*|*:*收回*|*:*放下*|*:*落下*|*:*冲*|*:*模式*|*:开*|*:关*)
            native_request "$utterance";;
    esac
fi
native_action
