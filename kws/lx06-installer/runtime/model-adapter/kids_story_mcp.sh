#!/bin/sh
# LX06-LOG-NAME: 故事
# LX06-SCRIPT-VERSION: V20261212-rc123
# LX06-RUN: root
# LX06-RESIDENT: on
# LX06-MCP-TOOL: self.story.playback
# LX06-MCP-DESCRIPTION: 用户要求讲故事或听故事时调用此工具在音箱播放，query 填故事名或类别，也支持停止和切换。
# LX06-MCP-CHANNEL-WORDS: 讲故事,讲个故事,听故事,睡前故事,儿童故事,童话故事,成语故事,下一个故事,上一个故事,换个故事,再讲一遍,故事循环,取消故事循环,停止讲故事,别讲故事了,^.*(讲|说|听|放|播放|来).*(故事)$
# LX06-MCP-XIAOAI-REPLY: silent
# LX06-SETTINGS: official_command
# 小爱通道指令=讲故事,讲个故事,说故事,说个故事,听故事,听个故事,我要听故事,我想听故事,想听故事,要听故事,来个故事,放故事,放个故事,播放故事,随机讲故事,随便讲个故事,给宝宝讲故事,给宝宝讲个故事,给小朋友讲故事,给小朋友讲个故事,给孩子讲故事,给孩子讲个故事,儿童故事,睡前故事,童话故事,成语故事,寓言故事,神话故事,西游记故事,三国故事,历史故事,科普故事,恐龙故事,动物故事,绘本故事,习惯故事,民间故事,探险故事,古诗故事,名著故事,上一个故事,再讲一遍,讲个{story}故事,说个{story}故事,讲{story}故事,说{story}故事,听个{story}故事,听{story}故事,播放{story}故事,放个{story}故事,放{story}故事,我要听{story}故事,我想听{story}故事,想听{story}故事,要听{story}故事,来个{story}故事,给我讲{story}故事,帮我讲{story}故事,给宝宝讲{story}故事,给小朋友讲{story}故事,给孩子讲{story}故事
# 小爱通道下一个故事=下一个故事,换个故事,换一个故事
# 小爱通道故事循环=故事循环,循环讲故事,单曲循环故事,取消故事循环,关闭故事循环
# 小爱通道停止讲故事=停止讲故事,不要讲故事了,别讲故事了,结束讲故事
# WEBD-UNINSTALL-TIMEOUT: 12

# LX06-EXTENSION-BEGIN
# {"version":1,"title":"儿童故事（B站+抖音）","description":"与音乐脚本共用哔哩哔哩/抖音登录（任一脚本登录即双边生效），并与音乐共用播放器（播故事自动停音乐，播音乐自动停故事）。【18类随机故事】儿童故事、睡前故事、童话故事、成语故事、寓言故事、神话故事、西游记、三国、历史、科普、恐龙、动物、绘本、习惯养成、民间、侦探冒险、诗词国学、经典名著。【防重复与故事单】未指定故事名时自动跨1-5页随机搜索并生成故事单连续自动播放，每天不重复；开启「跳过已听过的故事」后已听故事随机时自动跳过（指定故事名仍可重复听）。【语音示例】「讲个三只小猪的故事」「说个睡前故事」「下一个故事」「故事循环」「停止讲故事」。","load":"load","fields":[{"name":"official_story","label":"小爱讲故事（打开后小爱同学也会用该插件讲故事）","type":"checkbox","widget":"switch","default":"true"},{"name":"skip_played","label":"跳过已听过的故事（随机点播跳过已听故事，指定故事名仍可重复点播）","type":"checkbox","widget":"switch","default":"true"},{"name":"music_source_priority","label":"故事源优先级","type":"select","options":["douyin_first","bili_first","bili_only","douyin_only"],"optionLabels":["抖音优先（哔哩哔哩兜底）","哔哩哔哩优先（抖音兜底）","仅使用哔哩哔哩","仅使用抖音"],"default":"douyin_first"},{"name":"story_next_words","label":"下一个故事词（逗号分隔）","type":"text","maxBytes":256,"default":"下一个故事,换个故事,换一个故事"},{"name":"story_loop_words","label":"故事循环词（逗号分隔，含取消/关闭自动退出循环）","type":"text","maxBytes":256,"default":"故事循环,循环讲故事,单曲循环故事,取消故事循环,关闭故事循环"},{"name":"story_stop_words","label":"停止讲故事词（逗号分隔）","type":"text","maxBytes":256,"default":"停止讲故事,不要讲故事了,别讲故事了,结束讲故事"},{"name":"official_command","label":"小爱通道词（支持 {story} 模板）","type":"textarea","maxBytes":1024,"default":"讲故事,讲个故事,说故事,说个故事,听故事,听个故事,我要听故事,我想听故事,想听故事,要听故事,来个故事,放故事,放个故事,播放故事,随机讲故事,随便讲个故事,给宝宝讲故事,给宝宝讲个故事,给小朋友讲故事,给小朋友讲个故事,给孩子讲故事,给孩子讲个故事,儿童故事,睡前故事,童话故事,成语故事,寓言故事,神话故事,西游记故事,三国故事,历史故事,科普故事,恐龙故事,动物故事,绘本故事,习惯故事,民间故事,探险故事,古诗故事,名著故事,上一个故事,再讲一遍,讲个{story}故事,说个{story}故事,讲{story}故事,说{story}故事,听个{story}故事,听{story}故事,播放{story}故事,放个{story}故事,放{story}故事,我要听{story}故事,我想听{story}故事,想听{story}故事,要听{story}故事,来个{story}故事,给我讲{story}故事,帮我讲{story}故事,给宝宝讲{story}故事,给小朋友讲{story}故事,给孩子讲{story}故事"},{"name":"preflight_seconds","label":"音源预检时长（秒）","type":"number","format":"integer","min":1,"max":5,"default":"1","env":"LX06_MUSIC_PREFLIGHT_SECONDS"},{"name":"douyin_cookie","label":"抖音登录凭据（请用小爱-抖音登录工具）","type":"password","maxBytes":2048},{"name":"mcp_channel_words","label":"MCP 通道词","type":"text","maxBytes":760,"default":"讲故事,讲个故事,听故事,睡前故事,儿童故事,童话故事,成语故事,下一个故事,上一个故事,换个故事,再讲一遍,故事循环,取消故事循环,停止讲故事,别讲故事了,^.*(讲|说|听|放|播放|来).*(故事)$","placeholder":"逗号分隔，支持完整问句和以 ^ 开头、$ 结尾的正则。留空关闭。"}],"actions":[{"id":"load","label":"读取配置","fields":[]},{"id":"save","label":"保存配置","fields":["official_story","skip_played","music_source_priority","story_next_words","story_loop_words","story_stop_words","official_command","preflight_seconds","mcp_channel_words"]},{"id":"bilibili-login","label":"哔哩哔哩 App 扫码登录","fields":[]},{"id":"bilibili-logout","label":"退出哔哩哔哩登录","fields":[]},{"id":"douyin-save-cookie","label":"保存抖音凭据","fields":["douyin_cookie"]},{"id":"douyin-logout","label":"退出抖音登录","fields":[]},{"id":"story-clear-played","label":"清空已听故事记录","fields":[]}]}
# LX06-EXTENSION-END

# 两个入口使用音箱本地保存的同一个哔哩哔哩账号、TSV 缓存和歌单。

set -e
music_entry=mcp
official_play_wake=
service_name=lx06-online-music
state_dir=/tmp/lx06-online-music
newline='
'
tab=$(printf '\t')
# Reserve working RAM for the stock audio pipeline and concurrent dialogue.
public_audio_reserve_kb=14336
music_log() {
    local _ts _tag _msg="$*" _lf=/tmp/lx06-keeper-logs/kids_story_mcp.sh.log _sz
    _ts=$(date '+%Y-%m-%d %H:%M:%S' 2>/dev/null || :)
    case "$_msg" in
        '['*) _tag=;;
        缓存命中\ *|缓存未命中\ *|缓存更新\ *|缓存回退\ *) _tag='[信息] ';;
        已起播*|歌单就绪*|按需补故事队列*|队列续播*) _tag='[成功] ';;
        *触发风控*|*冷却*|*回退*|*未通过*|*警告*|*跳过*) _tag='[警告] ';;
        *失败*|*错误*|*异常*|*无可用*) _tag='[错误] ';;
        *) _tag='[信息] ';;
    esac
    if ( umask 077; mkdir -p /tmp/lx06-keeper-logs 2>/dev/null || :
         if [ -f "$_lf" ] && [ ! -L "$_lf" ]; then
             _sz=$(wc -c <"$_lf" 2>/dev/null || echo 0)
             case "$_sz" in ''|*[!0-9]*) _sz=0;; esac
             [ "$_sz" -le 60000 ] || mv -f "$_lf" "$_lf.1" 2>/dev/null || :
         fi
         [ ! -L "$_lf" ] && printf '%s %s%s\n' "$_ts" "$_tag" "$_msg" >>"$_lf" ) 2>/dev/null; then
        :
    else
        printf '%s %s%s\n' "$_ts" "$_tag" "$_msg" >&2
    fi
}
# The MCP launcher may open this script by file descriptor. Resolve it before
# acquiring fd 9 below so the configured priorities and refill path stay tied
# to the installed script, even when that descriptor was 9.
installed_script=$(readlink -f "$0" 2>/dev/null) || installed_script=$0

SETTINGS=/usr/lib/lx06/script-settings

mcp_channel_match() {
    rules=$1
    utterance=$(printf '%s' "$2" | sed -E 's/^[[:space:]]+//; s/(。|！|？|，|、|[[:space:]?!.,])+$//')
    [ -n "$utterance" ] || return 1
    while [ -n "$rules" ]; do
        rule=${rules%%,*}
        if [ "$rules" = "$rule" ]; then rules=; else rules=${rules#*,}; fi
        case "$rule" in
            '^'*'$') printf '%s\n' "$utterance" | grep -Eq -e "$rule" && return 0;;
            '') ;;
            *) [ "$utterance" = "$rule" ] && return 0;;
        esac
    done
    return 1
}

if [ "${1:-}" = --mcp-match ]; then
    [ "$#" -eq 2 ] || exit 2
    config=$("$SETTINGS" show "$0") || exit 2
    rules=$(printf '%s' "$config" | jsonfilter -e '@.values.mcp_channel_words') || exit 2
    rules=$(printf '%s' "$rules" | sed 's/，/,/g')
    if mcp_channel_match "$rules" "$2"; then printf 'match\n'; exit 0; fi
    exit 1
fi

player() { ubus -t 1 call mediaplayer "$@"; }
get() { printf '%s' "$1" | jsonfilter -e "$2"; }
status() {
    local reply code
    reply=$(ubus -S -t 2 call mediaplayer player_get_play_status) || return "$?"
    code=$(get "$reply" '@.code') || return 1
    [ "$code" = 0 ] || return 1
    get "$reply" '@.info'
}
stopped_status() {
    local attempt=1 info
    while [ "$attempt" -le 3 ]; do
        if info=$(status) && player_fields "$info"; then
            case "$play_status" in 0|3) return 0;; esac
        fi
        attempt=$((attempt + 1))
        [ "$attempt" -le 3 ] || break
        sleep 0.2
    done
    return 1
}
queue() { get "$1" '@.track_list[*]' || :; }

# Read the player fields from one snapshot. jsonfilter emits labelled
# values, so an absent field cannot shift the other fields into its position.
# jsonfilter can return status 1 after emitting the fields that do exist.
player_fields() {
    local fields item key value
    play_status= play_id= play_position= play_duration= play_type=
    fields=$(printf '%s' "$1" | jsonfilter \
        -e 'state=@.status' -e 'kind=@.media_type' -e 'id=@.play_song_detail.audio_id' \
        -e 'pos=@.play_song_detail.position' -e 'length=@.play_song_detail.duration') || :
    while [ -n "$fields" ]; do
        fields=${fields# }
        [ -n "$fields" ] || break
        case "$fields" in *';'*) ;; *) return 1;; esac
        item=${fields%%;*}
        fields=${fields#*;}
        case "$item" in 'export '*=*) ;; *) return 1;; esac
        key=${item%%=*}
        value=${item#*=}
        value=${value#\'}
        value=${value%\'}
        case "$value" in ''|*[!0-9]*) continue;; esac
        case "$key" in
            'export state') play_status=$value;;
            'export kind') play_type=$value;;
            'export id') play_id=$value;;
            'export pos') play_position=$value;;
            'export length') play_duration=$value;;
        esac
    done
    [ -n "$play_status" ]
}
# The stock player's common mode releases URL playback; "common" only pauses it.
stop_player() { ubus -t 4 call mediaplayer player_play_operation '{"action":"stop","media":"common_mode"}'; }
next_track() {
    response=$(player player_play_operation '{"action":"next","media":"common"}') &&
        [ "$(get "$response" '@.code')" = 0 ]
}
stop_refill() { ubus -t 1 call service delete '{"name":"lx06-online-music"}' >/dev/null 2>&1 || :; }
error() { music_log "[警告] $1"; printf '{"code":1,"message":"%s"}\n' "$1"; exit 0; }

uptime_seconds() {
    local elapsed idle
    read -r elapsed idle < /proc/uptime || return 1
    printf '%s' "${elapsed%%.*}"
}

uptime_millis() {
    local elapsed whole fraction
    read -r elapsed _ </proc/uptime || return 1
    whole=${elapsed%.*}
    fraction=${elapsed#*.}
    case "$whole:$fraction" in *[!0-9:]*|:*|*:) return 1;; esac
    [ "${#fraction}" = 2 ] || return 1
    printf '%s\n' "$((whole * 1000 + (1$fraction - 100) * 10))"
}

# Only the worker observing a committed playlist may authorize custom frames.
music_ring_start() {
    local helper release dir=/tmp/lx06-dialog-led
    music_ring_pid=
    helper=/usr/lib/lx06/music-ring
    if [ ! -x "$helper" ]; then
        release=$(installed_music_release) || release="$portable_music_runtime"
        helper="$release/music-ring"
    fi
    [ -f "$helper" ] && [ ! -L "$helper" ] && [ -O "$helper" ] && [ -x "$helper" ] || return 0
    [ -d "$dir" ] || mkdir "$dir" 2>/dev/null || :
    [ -d "$dir" ] && [ ! -L "$dir" ] && [ -O "$dir" ] && [ ! -L "$dir/lease" ] || return 0
    : >>"$dir/lease" || return 0
    rm -f "$state_dir/ring-ready.$$" "$state_dir/ring-yield.$$"
    "$helper" 9>&- </dev/null >/dev/null 2>&1 &
    music_ring_pid=$!
}

music_refill_cleanup() {
    if [ -n "${announce_pid:-}" ]; then
        kill_pid_tree "$announce_pid"
        wait "$announce_pid" 2>/dev/null || :
    fi
    if [ -n "${build_pid:-}" ]; then
        kill_pid_tree "$build_pid"
        wait "$build_pid" 2>/dev/null || :
        rm -f "$state_dir/build.pid"
    fi
    if [ -n "${music_ring_pid:-}" ]; then
        kill "$music_ring_pid" 2>/dev/null || :
        wait "$music_ring_pid" 2>/dev/null || :
        rm -f "$state_dir/ring-ready.$$" "$state_dir/ring-yield.$$"
    fi
    public_drop_stage
}

# Preserve the original gain and stock LED behavior without the optional helper.
music_pcm_led_focus() {
    local tick action event finished kind number owner=- now
    if ! { read -r tick action event finished <"$state_dir/pcm-stock-focus-order"; } 2>/dev/null; then
        return 0
    fi
    [ "$action" = stop ] || return 0
    case "$tick" in ''|*[!0-9]*|??????????*) return 0;; esac
    if { read -r kind number _ </tmp/lx06-native-wake; } 2>/dev/null; then
        case "$kind:$number" in
            local:[0-9]*|official:[0-9]*)
                case "$number" in *[!0-9]*) ;; *) owner="$kind-$number";; esac;;
        esac
    fi
    [ "$owner" = "$finished" ] || return 0
    [ "$event" != idle-observed ] || return 1
    now=$(uptime_seconds) || return 0
    # A short tail allows stock TTS to drain. An LED left behind by a
    # finished dialogue cannot renew focus for the entire playlist.
    [ "$((now * 100 - tick))" -lt 350 ]
}

music_pcm_reconcile_idle() {
    local tick action uptime
    { read -r tick action _ <"$state_dir/pcm-stock-focus-order"; } 2>/dev/null || return 0
    [ "$action" = start ] || return 0
    case "$tick" in ''|*[!0-9]*|??????????*) return 0;; esac
    IFS=' .' read -r uptime _ </proc/uptime || return 0
    [ "$((uptime * 100 - tick))" -ge 2000 ] || return 0
    /bin/wakeup.sh --lx06-music-focus-idle "$tick" >/dev/null 2>&1 || :
}

music_stock_light() (
    local position="$1" flags label silent= dialog=0 speaking=0 rhythm=0 playing=0 labels idle_effect=0 custom=0
    local lease=/tmp/lx06-dialog-led had_gain=0
    local stock_levels=/tmp/lx06-music-duck/stock-levels
    local ready="$state_dir/ring-ready.$$" yield="$state_dir/ring-yield.$$" mixed=0 slot stamp
    if { read -r slot <"$state_dir/public-slot"; } 2>/dev/null && [ -d "$state_dir/public-$slot.pcm" ]; then mixed=1; fi
    if [ -n "${music_ring_pid:-}" ] && kill -0 "$music_ring_pid" 2>/dev/null; then
        custom=1
    elif [ -e "$state_dir/ring-phase" ]; then
        # A command process can race the worker. The worker owns the lamps.
        return 0
    fi
    [ ! -f /tmp/lx06-music-duck/levels ] || return 0
    case "$position" in
        gain-only) [ -f "$stock_levels" ] || return 0;;
        off) ;;
        ''|*[!0-9]*) return 0;;
        *)
            playing=1
            # The native switch controls stock effect 14. A deployed music
            # renderer owns confirmed playback independently of that effect.
            if [ "$custom" = 0 ]; then
                flags=$(player get_playled_status 2>/dev/null | jsonfilter -e '@.info') || return 0
                [ "$flags" = 1 ] || position=off
            fi;;
    esac
    [ -d "$lease" ] || { (umask 077; mkdir "$lease") 2>/dev/null || :; }
    [ -d "$lease" ] && [ ! -L "$lease" ] && [ -O "$lease" ] && [ ! -L "$lease/lease" ] || return 1
    exec 8>>"$lease/lease"
    flock -n -x 8 || return 0
    [ ! -f /tmp/lx06-music-duck/levels ] || return 0
    if [ -r /tmp/silent.flag ]; then read -r silent </tmp/silent.flag || :; fi
    if [ "$silent" = 1 ] && [ "$position" != gain-only ]; then position=off; fi
    flags=$(ubus -t 1 call led status 2>/dev/null | jsonfilter -e '@.info') || return 0
    labels=$(get "$flags" '@.effect[*].type' 2>/dev/null || :)
    for label in $labels; do
        case "$label" in
            1|2|9|11) dialog=1;;
            3) dialog=1 speaking=1;;
            5) [ "$custom" = 1 ] || return 0; idle_effect=1;;
            14) rhythm=1;;
            *) [ "$custom" = 0 ] || : >"$yield"; return 0;;
        esac
    done
    # The ready callback can close the voice hook before the stock effects
    # finish. Refresh focus from the live dialogue effects as well.
    if [ "$mixed" = 1 ]; then
        if [ "$dialog" = 0 ] && [ -f "$state_dir/pcm-stock-focus" ] &&
           [ -f /tmp/lx06-openwakeword/ready ]; then
            music_pcm_reconcile_idle
        fi
        if [ "$dialog" = 1 ] && music_pcm_led_focus && read -r stamp _ </proc/uptime; then
            printf '%s\n' "${stamp%%.*}" >"$state_dir/pcm-stock-effects"
        elif [ -e "$state_dir/pcm-stock-effects" ]; then
            rm -f "$state_dir/pcm-stock-effects"
        fi
    fi
    if [ "$speaking" = 1 ] && [ -f "$stock_levels" ]; then
        /bin/wakeup.sh --lx06-music-stock try-release >/dev/null 2>&1 || :
    fi
    if [ "$position" = gain-only ]; then
        if [ "$custom" = 1 ]; then
            if [ "$dialog" = 1 ]; then : >"$yield"; else rm -f "$ready" "$yield"; fi
        fi
        # A stock TTS handoff can hide the track. Mixer ownership and
        # the dialogue LED lease still suffice to release our gain.
        [ "$dialog" = 1 ] || /bin/wakeup.sh --lx06-music-stock idle >/dev/null 2>&1 || :
        if [ ! -f "$stock_levels" ]; then music_trace stock-gain-released; fi
        return 0
    fi
    if [ "$dialog" = 1 ]; then
        [ "$custom" = 0 ] || : >"$yield"
        if [ "$playing" = 1 ] && [ "$speaking" = 0 ] && [ "$mixed" = 0 ]; then
            if [ -f "$stock_levels" ]; then had_gain=1; fi
            /bin/wakeup.sh --lx06-music-stock active >/dev/null 2>&1 || :
            if [ "$had_gain" = 0 ] && [ -f "$stock_levels" ]; then music_trace stock-gain-held; fi
        fi
        # The wrappers acquire this same lease. Call the LED service while
        # holding it so a wrapper cannot silently skip our transition.
        [ "$rhythm" = 0 ] || ubus -t 1 call led shut '{"L":14}' >/dev/null 2>&1 || :
        return 0
    fi
    if [ -f "$stock_levels" ]; then
        if [ "$rhythm" = 1 ] && [ "$custom" = 0 ]; then
            /bin/wakeup.sh --lx06-music-stock try-release >/dev/null 2>&1 || :
        else
            /bin/wakeup.sh --lx06-music-stock idle >/dev/null 2>&1 || :
        fi
        [ ! -f "$stock_levels" ] || return 0
        music_trace stock-gain-released
    fi
    if [ "$custom" = 1 ]; then
        if [ "$position" = off ]; then
            rm -f "$ready" "$yield"
            return 0
        fi
        # Yield until the targeted stock effects have been relinquished.
        if [ "$idle_effect$rhythm" != 00 ]; then
            rm -f "$ready"
            if [ "$idle_effect" = 1 ]; then ubus -t 1 call led shut '{"L":5}' >/dev/null || return 0; fi
            if [ "$rhythm" = 1 ]; then ubus -t 1 call led shut '{"L":14}' >/dev/null || return 0; fi
            flags=$(ubus -t 1 call led status 2>/dev/null | jsonfilter -e '@.info') || return 0
            case "$flags" in *'"effect"'*) ;; *) return 0;; esac
            labels=$(get "$flags" '@.effect[*].type' 2>/dev/null || :)
            [ -z "$labels" ] || return 0
        fi
        : >"$ready"
        rm -f "$yield"
        return 0
    fi
    # The stock player can lose effect 14 during a wake or a track switch.
    # Restore it only with confirmed playback and with the dialogue lease free.
    if [ "$position" != off ] && [ "$rhythm" = 0 ]; then
        ubus -t 1 call led show '{"L":14}' >/dev/null 2>&1 || return 0
    fi
    if [ "$position" = off ]; then
        if [ "$rhythm" = 1 ] && [ -f "$state_dir/ring-present" ]; then
            ubus -t 1 call led shut '{"L":14}' >/dev/null 2>&1 || return 0
        fi
        rm -f "$state_dir/ring-present"
    else
        : >"$state_dir/ring-present"
    fi
)

music_follow_player() {
    local info failures=0
    while [ -f "$state_dir/last-batch" ]; do
        sleep 0.5
        if ! info=$(status) || ! player_fields "$info"; then
            failures=$((failures + 1))
            [ "$failures" -lt 20 ] || return 1
            continue
        fi
        failures=0
        case "$play_status:$play_type" in
            1:3) music_stock_light "$play_position" || :;;
            0:*|2:3|3:*) music_stock_light off || :; return 0;;
        esac
    done
}


# Check if $1 is a known singer/band (local TSV cache col 1 + fast built-in list). Zero network calls!
music_known_artist() {
    local name="${1:-}"
    [ -n "$name" ] && [ "$name" != - ] || return 1
    case "$name" in
        周杰伦|林俊杰|陈奕迅|邓紫棋|周深|薛之谦|毛不易|王菲|张学友|刘德华|郭富城|黎明|谭咏麟|张国荣|梅艳芳|\
        李宗盛|罗大佑|周华健|任贤齐|齐秦|张信哲|李健|朴树|许巍|赵雷|陈粒|汪峰|伍佰|刀郎|许嵩|汪苏泷|徐良|\
        张杰|张靓颖|田馥甄|张韶涵|蔡依林|孙燕姿|梁静茹|莫文蔚|刘若英|那英|韩红|李荣浩|华晨宇|陶喆|王力宏|\
        潘玮柏|罗志祥|萧敬腾|林宥嘉|杨宗纬|李克勤|古巨基|陈慧娴|容祖儿|谢霆锋|郑中基|黄家驹|Beyond|beyond|\
        陈百强|许冠杰|郑智化|张雨生|赵传|张宇|巫启贤|费玉清|邓丽君|卓依婷|凤凰传奇|降央卓玛|云朵|谭维维|\
        郁可唯|张碧晨|单依纯|袁娅维|周笔畅|李宇春|胡彦斌|胡歌|周传雄|小刚|光良|品冠|曹格|苏打绿|吴青峰|\
        魏如萱|徐佳莹|A-Lin|黄丽玲|戴佩妮|范玮琪|郭静|王心凌|杨丞琳|张悬|陈绮贞|蔡健雅|林忆莲|叶倩文|\
        辛晓琪|万芳|孟庭苇|周慧敏|苏芮|甄妮|彭佳慧|顺子|张惠妹|萧亚轩|李玟|温岚|弦子|金莎|庄心妍|阿悄|\
        本兮|程响|任然|阿悠悠|海来阿木|王琪|大欢|小阿七|半吨兄弟|蓝心羽|陈雪凝|买辣椒也用券|隔壁老樊|颜人中|\
        焦迈奇|柳爽|郭顶|方大同|卢广仲|韦礼安|周兴哲|李圣杰|阿杜|迪克牛仔|动力火车|老狼|郑钧|崔健|窦唯|\
        张楚|何勇|谢天笑|郝云|宋冬野|马頔|尧十三|李志|陈鸿宇|谢春花|花粥|阿肆|回春丹|棱镜|橘子海|康姆士|\
        声音玩具|腰乐队|寸铁|海龟先生|刺猬|达达乐队|麻园诗人|夏日入侵企画|银河快递|队长|黄霄雲|黄霄云|\
        刘宇宁|摩登兄弟|王赫野|姚晓棠|林志炫|齐豫|蔡琴|姜育恒|童安格|王杰|陈淑桦|潘越云|苏慧伦|许茹芸|\
        许美静|江美琪|梁咏琪|郑秀文|杨千嬅|卢巧音|谢安琪|薛凯琪|卫兰|泳儿|侧田|张敬轩|林峯|陈柏宇|周柏豪|\
        洪卓立|麦浚龙|方力申|邓丽欣|吴雨霏|Twins|S.H.E|SHE|五月天|逃跑计划|痛仰|痛仰乐队|新裤子|告五人|\
        二手玫瑰|旅行团|落日飞车|万能青年旅店|草东没有派对|房东的猫|筷子兄弟|水木年华|羽泉|信乐团|飞儿乐团|\
        南拳妈妈|纵贯线|好妹妹|黑豹乐队|唐朝乐队|零点乐队|花儿乐队|大张伟|时代少年团|TFBOYS|王源|王俊凯|\
        易烊千玺|鹿晗|张艺兴|蔡徐坤|于文文|张含韵|尚雯婕|萨顶顶|霍尊|银临|河图|双笙|等什么君|司南|不才|\
        李玉刚|屠洪刚|韩磊|孙楠|刘欢|沙宝亮|满文军|庞龙|郑源|欢子|冷漠|六哲|陈瑞|乌兰图雅|乌兰托娅|格格|\
        玖月奇迹|小虎队|草蜢|陈小春|郑伊健|张远|陆虎|陈楚生|苏醒|王栎鑫|王铮亮|魏晨|胡夏|张栋梁|林宇中|\
        Zyboy忠宇|忠宇|GAI|周延|马思唯|宝石Gem|董宝石|汪东城|范晓萱|阿桑|陈慧琳|黎瑞恩|关淑怡|徐小凤|\
        张明敏|费翔|高胜美|韩宝仪|龙飘飘|李翊君|张清芳|陈明|杨钰莹|毛宁|林依轮|景岗山|零点|黑豹|唐朝|\
        周迅|赵薇|范冰冰|杨幂|肖战|王一博|檀健次|周震南|小鬼|王琳凯|汪小敏|庄达菲|陈粒|房东的猫)
            return 0;;
    esac
    if [ -s "${bili_track_cache:-/data/lx06/online-music/bili-track-ids-v1.tsv}" ]; then
        LX06_ART_CHK="$name" awk -F '\t' '
            NF == 7 && $1 == ENVIRON["LX06_ART_CHK"] { found=1; exit }
            END { exit !found }
        ' "${bili_track_cache:-/data/lx06/online-music/bili-track-ids-v1.tsv}" 2>/dev/null && return 0
    fi
    return 1
}

# Check if "prefix + 的 + suffix" is overwhelmingly a song title containing "的" rather than "歌手的歌名".
music_de_title_like() {
    local pre="$1" suf="$2"
    [ -n "$pre" ] && [ -n "$suf" ] || return 1
    case "$pre" in
        # Locative / temporal / structural endings (e.g. 魔鬼中的天使, 夜空中最亮的星, 夏天的风, 雨后的彩虹)
        *中|*里|*上|*下|*前|*后|*外|*内|*边|*旁|*间|*底|*顶|*处|*时|*候|*年|*月|*天|*夜|*日)
            return 0;;
        # Pronouns / verbs / superlatives / negations / numbers (e.g. 你的答案, 我的歌声里, 最美的期待, 不能说的秘密, 听妈妈的话, 给我一首歌的时间)
        我*|你*|他*|她*|它*|咱*|谁*|什*|这*|那*|最*|不*|没*|别*|会*|能*|要*|想*|爱*|听*|看*|说*|写*|给*|等*|追*|唱*|忘*|留*|走*|来*|去*|飞*|飘*|落*|开*|关*|笑*|哭*|怕*|敢*|懂*|采*|数*|找*|卖*|拔*|一*|两*|三*|四*|五*|六*|七*|八*|九*|十*|百*|千*|万*)
            return 0;;
        # Common family / poetic / adjective / noun prefixes (e.g. 妈妈的话, 隐形的翅膀, 外婆的澎湖湾, 蒲公英的约定, 白色的风车, 月亮代表我的心)
        妈妈|爸爸|父亲|母亲|外婆|外公|爷爷|奶奶|哥哥|姐姐|弟弟|妹妹|宝贝|孩子|小孩|少年|姑娘|女孩|男孩|女人|男人|朋友|恋人|情人|爱人|\
        魔鬼|天使|隐形|月亮|太阳|星星|星空|天空|海洋|大海|海边|春风|秋风|微风|红*|白*|黑*|蓝*|绿*|黄*|紫*|灰*|金*|银*|粉*|\
        简单|温柔|孤独|孤单|寂寞|安静|沉默|熟悉|陌生|幸福|快乐|伤心|难过|痛苦|美丽|漂亮|可爱|亲爱|小小|大大|遥远|平凡|勇敢|自由|永恒|永远|\
        曾经|后来|以后|以前|今天|明天|昨天|今年|去年|青春|岁月|时光|时间|世界|人间|城市|故乡|远方|童话|故事|回忆|往事|梦想|希望|遗憾|错过|约定|承诺|秘密|\
        蜗牛|蝴蝶|玫瑰|蔷薇|蒲公英|向日葵|薰衣草|手写|手心|心动|心碎|失眠|无名|完美|完整|特别|唯一|真正|原来|如果|关于|所有|一切|每个|每次)
            return 0;;
    esac
    # Unknown prefix >= 12 UTF-8 bytes (4+ Chinese chars, e.g. 月亮代表我 / 夜空中最亮 / 父亲写的散文诗) is almost never a singer name
    [ "${#pre}" -ge 12 ] && return 0
    return 1
}

# Classify a "X的Y" phrase into scope=song (confident artist / ambiguous) vs scope=search (song title containing "的").
music_classify_de_phrase() {
    local full="$1" pre suf
    music_de_confident=
    # Handle known artists whose name itself contains "的" (e.g. 房东的猫的云烟成雨)
    case "$full" in
        房东的猫的?*)
            scope=song; artist=房东的猫; music_title=${full#房东的猫的}; selection=$full
            music_de_confident=artist
            return 0;;
    esac
    pre=${full%%的*}
    suf=${full#*的}
    if [ -n "$pre" ] && [ -n "$suf" ]; then
        if music_known_artist "$pre"; then
            scope=song; artist=$pre; music_title=$suf; selection=$full
            music_de_confident=artist
            return 0
        fi
        if music_de_title_like "$pre" "$suf"; then
            scope=search; artist=; music_title=$full; selection=$full
            music_de_confident=title
            return 0
        fi
        scope=song; artist=$pre; music_title=$suf; selection=$full
        music_de_confident=ambiguous
        return 0
    fi
    scope=search; artist=; music_title=$full; selection=$full
    return 0
}

music_scope() {
    local fields title album
    selection=$(printf '%s' "$1" | sed -e 's/^[[:space:]]*//' -e 's/[[:space:]]*$//')
    music_album=
    music_title=
    music_de_confident=
    case "$selection" in
        @lx06:*'|'*'|'*)
            fields=${selection#@lx06:}
            artist=${fields%%|*}
            fields=${fields#*|}
            title=${fields%%|*}
            album=${fields#*|}
            case "$album" in *'|'*) return 1;; esac
            [ -n "$artist$title$album" ] || return 1
            music_album=$album
            if [ -n "$title" ] && [ -n "$artist" ]; then
                if [ -z "$album" ]; then
                    music_classify_de_phrase "${artist}的${title}"
                else
                    scope=song; selection="${artist}的$title"; music_title=$title; music_de_confident=artist
                fi
            elif [ -n "$title" ]; then
                if [ -z "$album" ]; then music_scope "$title"; return "$?"; fi
                scope=search; selection=$title; music_title=$title
            elif [ -n "$album" ]; then
                scope=album; selection="专辑$album"
                [ -z "$artist" ] || selection="${artist}的$selection"
            else
                scope=artist; selection="${artist}的歌"
            fi
            request_text="播放$selection"
            return 0;;
    esac
    case "$selection" in
        请帮我*) selection=${selection#请帮我};;
        麻烦帮我*) selection=${selection#麻烦帮我};;
        给宝宝*) selection=${selection#给宝宝};;
        给小朋友*) selection=${selection#给小朋友};;
        给孩子*) selection=${selection#给孩子};;
        帮我*) selection=${selection#帮我};;
        给我*) selection=${selection#给我};;
        请*) selection=${selection#请};;
    esac
    case "$selection" in
        随机播放*) selection=${selection#随机播放};;
        随机放*) selection=${selection#随机放};;
        随便播放点*) selection=${selection#随便播放点};;
        随便播放*) selection=${selection#随便播放};;
        随便放点*) selection=${selection#随便放点};;
        随便放首*) selection=${selection#随便放首};;
        随便放*) selection=${selection#随便放};;
        播放歌曲*) selection=${selection#播放歌曲};;
        播放一首*) selection=${selection#播放一首};;
        播放点*) selection=${selection#播放点};;
        播放*) selection=${selection#播放};;
        放一首*) selection=${selection#放一首};;
        放首*) selection=${selection#放首};;
        放点*) selection=${selection#放点};;
        放些*) selection=${selection#放些};;
        我要听*) selection=${selection#我要听};;
        我想听*) selection=${selection#我想听};;
        开点*) selection=${selection#开点};;
        来一首*) selection=${selection#来一首};;
        来首*) selection=${selection#来首};;
        来点*) selection=${selection#来点};;
        来些*) selection=${selection#来些};;
        听*) selection=${selection#听};;
    esac
    selection=$(printf '%s' "$selection" | sed -e 's/^[[:space:]]*//' -e 's/[[:space:]]*$//')
    artist=
    # Preserve real artist requests like '周杰伦的热门歌曲' / '房东的猫的歌' before generic category matching
    case "$selection" in
        *的歌|*的歌曲|*的热门歌曲|*的代表作)
            local maybe_art=
            case "$selection" in
                *的热门歌曲) maybe_art=${selection%的热门歌曲};;
                *的代表作) maybe_art=${selection%的代表作};;
                *的歌曲) maybe_art=${selection%的歌曲};;
                *的歌) maybe_art=${selection%的歌};;
            esac
            case "$maybe_art" in
                ''|*听|最火|很火|爆火|火|热门|流行|好听|最好听|最新|最近|今年|经典|怀旧|以前|伤感|欢快|开心|快乐|轻松|安静|舒缓|放松|治愈|励志|甜蜜|浪漫|温柔|运动|健身|跑步|开车|车载|睡觉|睡前|助眠|学习|工作|读书|跳舞|广场舞|抖音|网红|网络|华语|中文|国语|粤语|港乐|英文|英语|欧美|日文|日语|韩文|韩语|古风|国风|民谣|摇滚|说唱|爵士|儿童|儿歌|适合*|最近*|今年*|现在*|当下*|大家*|年轻人*|女生*|男生*)
                    ;;
                *)
                    scope=artist; artist=$maybe_art; request_text="播放${artist}的歌"
                    return 0;;
            esac;;
    esac
    case "$selection" in
        ''|歌|首歌|一首歌|歌曲|音乐|首音乐|一首音乐|免费音乐|听歌|听音乐|听首歌|听一首歌|播放音乐|播放歌曲|播放一首歌|播放一首音乐|播放点音乐|放音乐|放首歌|放一首歌|放首音乐|放一首音乐|放点音乐|放点歌|来首歌|来一首歌|来首音乐|来一首音乐|来点音乐|来点歌|播音乐|播首歌|播一首歌|点首歌|随机放歌|随机播放音乐|随机播放歌曲|随机歌曲|随机听歌|随便播放|随便播放音乐|随便听听|随便听|随便放首歌|随便放歌|随便放音乐|推荐歌曲|推荐几首歌)
            scope=random; request_text='随机播放歌曲';;
        *热门歌曲*|*热门音乐*|*热歌*|*最火*|*爆火*|*很火*|*火的歌*|*神曲*|*网红歌*|*网络歌曲*|*新歌*|*最新歌曲*|*排行榜*|*热榜*|*飙升榜*|*榜单*|*KTV*|*ktv*|*好听的歌*|*好听歌曲*|*来点好听*|*抖音热曲*|*抖音热门*|*抖音的歌*)
            selection=热门歌曲; scope=theme; request_text='播放热门歌曲';;
        *儿歌*|*儿童歌曲*|*儿童音乐*|*童谣*|*摇篮曲*|*胎教*|*宝宝巴士*|*贝瓦*)
            selection=儿歌; scope=theme; request_text='播放儿歌';;
        *流行歌曲*|*流行音乐*|*流行歌*|*华语流行*|*流行金曲*|流行|*华语歌曲*|*华语金曲*|*中文歌*|*国语歌*)
            selection=流行歌曲; scope=theme; request_text='播放流行歌曲';;
        *粤语*|*广东歌*|*港乐*|香港老歌)
            selection=粤语歌曲; scope=theme; request_text='播放粤语歌曲';;
        影视歌曲|影视金曲|影视音乐|影视原声|电影歌曲|电视剧歌曲|电影主题曲|电视剧主题曲|影视主题曲|影视插曲|国漫歌曲|OST|ost)
            selection=影视歌曲; scope=theme; request_text='播放影视歌曲';;
        *经典老歌*|*老歌*|*怀旧*|*年代金曲*|经典金曲|*60后*|*70后*|*80后*|*90后*|*八零后*|*九零后*)
            selection=经典老歌; scope=theme; request_text='播放经典老歌';;
        *摇滚*|*乐队歌曲*|重金属|朋克)
            selection=摇滚乐; scope=theme; request_text='播放摇滚乐';;
        *轻音乐*|*纯音乐*|*钢琴曲*|*古筝曲*|*小提琴曲*|*助眠*|*睡眠*|*睡前*|*睡觉*|*催眠*|*冥想*|*放松*|*舒缓*|*安静的歌*|*白噪音*|*班得瑞*|*久石让*)
            selection=轻音乐; scope=theme; request_text='播放轻音乐';;
        *民谣*|*音谣*)
            selection=民谣; scope=theme; request_text='播放民谣';;
        *古风*|*国风*|*中国风*|*戏腔*)
            selection=古风歌曲; scope=theme; request_text='播放古风歌曲';;
        *英文*|*英语歌*|*欧美流行*|*欧美歌曲*|*欧美金曲*|*外文歌*)
            selection=英文歌曲; scope=theme; request_text='播放英文歌曲';;
        *日文*|*日语*|*日本歌*|*韩文*|*韩语*|*韩国歌*|*日韩*|*二次元*|*动漫歌*|*动漫音乐*|*ACG*|*acg*|*KPOP*|*kpop*)
            selection=日韩歌曲; scope=theme; request_text='播放日韩歌曲';;
        *说唱*|*嘻哈*|*饶舌*|*rap*|*RAP*|*hiphop*)
            selection=说唱; scope=theme; request_text='播放说唱';;
        *车载*|*开车*|*自驾*|*兜风*|*公路音乐*)
            selection=车载音乐; scope=theme; request_text='播放车载音乐';;
        *运动*|*健身*|*跑步*|*撸铁*|*燃脂*|*高燃*|*热血*|*提神*)
            selection=运动健身; scope=theme; request_text='播放运动健身歌曲';;
        *嗨歌*|*DJ*|*dj*|*舞曲*|*蹦迪*|*电音*|*电子音乐*|*动感音乐*)
            selection=DJ舞曲; scope=theme; request_text='播放DJ舞曲';;
        *爵士*|*蓝调*|*布鲁斯*|*咖啡厅*|*R\&B*)
            selection=爵士乐; scope=theme; request_text='播放爵士乐';;
        *伤感*|*张感情歌*|情歌|*情歌大全|*经典情歌|*流行情歌|*苦情歌|*抒情歌|*抒情*|*苦情*|*失恋歌*|*失恋音乐*|*难过的歌*|emo|EMO|*emo歌*|*EMO歌*)
            selection=伤感情歌; scope=theme; request_text='播放伤感情歌';;
        治愈|励志|*治愈歌*|*治愈音乐*|*治愈系*|*励志歌*|*励志音乐*|*正能量歌*|*正能量音乐*|*温暖的歌*)
            selection=治愈励志; scope=theme; request_text='播放治愈励志';;
        欢快|轻松|*欢快歌*|*欢快音乐*|*欢快的歌*|*开心歌*|*开心的歌*|*开心音乐*|*快乐歌*|*快乐的歌*|*快乐音乐*|*轻松歌*|*轻松音乐*|*甜歌*|*甜蜜歌*|*甜蜜的歌*|*浪漫歌*|*浪漫音乐*|*告白歌*|*告白的歌*|*恋爱歌*|*恋爱的歌*|*夏日歌*|*夏日音乐*|*下午茶*|*学习音乐*|*学习歌*|*读书音乐*|*工作音乐*|*专注音乐*|*背景音乐*|BGM|bgm)
            selection=欢快轻松; scope=theme; request_text='播放欢快轻松歌曲';;
        *广场舞*|*草原歌*|*跳舞的歌*)
            selection=广场舞; scope=theme; request_text='播放广场舞';;
        *红歌*|*民歌*|*民族歌曲*|*军歌*|*爱国歌曲*)
            selection=红歌民歌; scope=theme; request_text='播放红歌民歌';;
        *闽南语*|*闽南歌*|*台语*)
            selection=闽南语; scope=theme; request_text='播放闽南语歌曲';;
        *戏曲*|*京剧*|*黄梅戏*|*越剧*|*豫剧*|*评剧*|*秦腔*|*昆曲*|*粤剧*)
            selection=戏曲; scope=theme; request_text='播放戏曲';;
        *专辑*)
            scope=album; request_text="播放$selection";;
        *主题曲|*插曲)
            scope=theme; request_text="播放$selection";;
        *的热门歌曲)
            scope=artist; artist=${selection%的热门歌曲}; request_text="播放${artist}的歌";;
        *的代表作)
            scope=artist; artist=${selection%的代表作}; request_text="播放${artist}的歌";;
        *的歌曲)
            scope=artist; artist=${selection%的歌曲}; request_text="播放${artist}的歌";;
        *的歌)
            scope=artist; artist=${selection%的歌}; request_text="播放${artist}的歌";;
        *的?*)
            music_classify_de_phrase "$selection"; request_text="播放$selection";;
        *)
            scope=search; request_text="播放$selection";;
    esac
    [ "$scope" != song ] || [ -n "$artist" ]
}

title_matches() {
    [ "$(printf %s "$1" | tr '[:upper:]' '[:lower:]')" = "$(printf %s "$2" | tr '[:upper:]' '[:lower:]')" ]
}

catalog_line() {
    printf '%s\t%s\t%s\t%s\t%s\t%s\t%s\n' "$1" "$2" "$3" \
        "$(printf %s "$4" | tr -d '\r\n\t')" "$(printf %s "$5" | tr -d '\r\n\t')" "${7:-full}" "${6:-}"
}

portable_music_runtime=/data/lx06/music-provider-runtime
bundled_music_sha=a024f776c65e0e6897ded28a0e1509a158ecfedeab277b0fbfa4512803593958
bili_track_cache_dir=/data/lx06/online-music
bili_track_cache=/data/lx06/online-music/story-track-ids-v1.tsv
dy_url_store=/data/lx06/online-music/dy-aac-urls.tsv
legacy_douyin_track_cache=/data/lx06/online-music/.story-no-legacy
douyin_account=/data/lx06/music-accounts/douyin
douyin_ua='Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/131.0.0.0 Safari/537.36'
case "${installed_script##*/}" in
    ''|.*|*[!a-zA-Z0-9_.-]*) bundle_cache=;;
    *) bundle_cache=/tmp/lx06-music-bundle;;
esac

# Legacy installs may still have a complete release on DATA.
installed_music_release() (
    local base="$portable_music_runtime/releases" selected dir item
    for dir in "$portable_music_runtime" "$base"; do
        [ -d "$dir" ] && [ ! -L "$dir" ] && [ -O "$dir" ] || return 1
        case "$(LC_ALL=C ls -ld "$dir")" in drwx------\ *) ;; *) return 1;; esac
    done
    [ -f "$base/current" ] && [ ! -L "$base/current" ] && [ -O "$base/current" ] || return 1
    IFS= read -r selected < "$base/current" || return 1
    case "$selected" in ''|.*|*[!a-zA-Z0-9_.-]*) return 1;; esac
    dir="$base/$selected"
    [ -d "$dir" ] && [ ! -L "$dir" ] && [ -O "$dir" ] || return 1
    case "$(LC_ALL=C ls -ld "$dir")" in drwx------\ *) ;; *) return 1;; esac
    for item in bilibili-catalog bilibili-pcm music-ring login.sh qr-png; do
        [ -f "$dir/$item" ] && [ ! -L "$dir/$item" ] && [ -O "$dir/$item" ] &&
            [ -x "$dir/$item" ] || return 1
    done
    printf '%s\n' "$dir"
)

bundled_music_release() (
    [ -n "$bundle_cache" ] && [ -d "$bundle_cache" ] && [ ! -L "$bundle_cache" ] &&
        [ -O "$bundle_cache" ] || return 1
    local dir="$bundle_cache/$bundled_music_sha" item
    [ -d "$dir" ] && [ ! -L "$dir" ] && [ -O "$dir" ] || return 1
    for item in bilibili-catalog login.sh qr-png douyin-helper music-pcm chrome-fetch; do
        [ -f "$dir/$item" ] && [ ! -L "$dir/$item" ] && [ -O "$dir/$item" ] &&
            [ -x "$dir/$item" ] || return 1
    done
    printf '%s\n' "$dir"
)

lock_music_bundle() {
    [ -d "$bundle_cache" ] && [ ! -L "$bundle_cache" ] && [ -O "$bundle_cache" ] || return 1
    [ ! -e "$bundle_cache/lock" ] || { [ -f "$bundle_cache/lock" ] && [ -O "$bundle_cache/lock" ]; } || return 1
    [ ! -L "$bundle_cache/lock" ] || return 1
    exec 8>"$bundle_cache/lock"
    flock -x 8
}

clear_music_bundle_stage() {
    [ ! -e "$1" ] && [ ! -L "$1" ] && return 0
    [ -d "$1" ] && [ ! -L "$1" ] && [ -O "$1" ] &&
        rm -f "$1/payload.gz" "$1/bilibili-catalog" "$1/login.sh" "$1/qr-png" "$1/bili-track-ids.tsv" "$1/douyin-helper" "$1/music-pcm" "$1/chrome-fetch" && rmdir "$1"
}

prune_music_bundle_dir() {
    local root="$1" keep="${2:-}" version digest
    [ -d "$root" ] && [ ! -L "$root" ] && [ -O "$root" ] || return 0
    for version in "$root"/*; do
        [ -e "$version" ] || continue
        [ "$version" != "$root/lock" ] || continue
        digest=${version##*/}
        [ "$digest" != "$keep" ] || continue
        [ "${#digest}" -eq 64 ] || continue
        case "$digest" in *[!a-f0-9]*) continue;; esac
        if [ -d "$version" ] && [ ! -L "$version" ] && [ -O "$version" ]; then
            clear_music_bundle_stage "$version/stage" 2>/dev/null || :
            rm -f "$version/bilibili-catalog" "$version/login.sh" "$version/qr-png" \
                "$version/bili-track-ids.tsv" "$version/douyin-helper" "$version/music-pcm" "$version/chrome-fetch" 2>/dev/null || :
            rmdir "$version" 2>/dev/null || :
        fi
    done
    if [ -z "$keep" ]; then
        rm -f "$root/lock" 2>/dev/null || :
        rmdir "$root" 2>/dev/null || :
    fi
}

prune_music_runtime_tmp() {
    local legacy f pid
    prune_music_bundle_dir "$bundle_cache" "$bundled_music_sha"
    for legacy in /tmp/lx06-music-bundle-online_music_mcp.sh /tmp/lx06-music-bundle-kids_story_mcp.sh; do
        [ "$legacy" != "$bundle_cache" ] && [ -d "$legacy" ] && prune_music_bundle_dir "$legacy" ''
    done
    if [ -d "$state_dir" ] && [ ! -L "$state_dir" ] && [ -O "$state_dir" ]; then
        for f in "$state_dir"/ring-ready.* "$state_dir"/ring-yield.*; do
            [ -e "$f" ] || continue
            pid=${f##*.}
            case "$pid" in ''|*[!0-9]*) continue;; esac
            kill -0 "$pid" 2>/dev/null || rm -f "$f" 2>/dev/null || :
        done
        find "$state_dir" -maxdepth 1 -name 'dy-aac-*' -type f -mtime +0 -delete 2>/dev/null || :
    fi
}

# Pre-create cache directory, lock file, and seeded TSV track cache on install/load/play
# so runtime cache lookups and inserts never fail on missing directories or permissions.
ensure_bili_track_cache() (
    local seed="${1:-}" tmp
    umask 077
    mkdir -p "$bili_track_cache_dir" /data/lx06/music-accounts 2>/dev/null || return 1
    [ -d "$bili_track_cache_dir" ] && [ ! -L "$bili_track_cache_dir" ] && [ -O "$bili_track_cache_dir" ] || return 1
    chmod 700 "$bili_track_cache_dir" /data/lx06/music-accounts 2>/dev/null || :
    exec 6>"$bili_track_cache_dir/.cache.lock" || return 1
    chmod 600 "$bili_track_cache_dir/.cache.lock" 2>/dev/null || :
    flock -x 6 || return 1
    if [ ! -s "$bili_track_cache" ]; then
        if false && [ -n "$seed" ] && [ -s "$seed" ]; then
            tmp=$(mktemp "$bili_track_cache_dir/.bili-seed.XXXXXX") || return 1
            if cp "$seed" "$tmp" && chmod 600 "$tmp" && mv -f "$tmp" "$bili_track_cache"; then
                :
            else
                rm -f "$tmp"
                return 1
            fi
        else
            : >"$bili_track_cache" || return 1
            chmod 600 "$bili_track_cache" 2>/dev/null || :
        fi
    else
        chmod 600 "$bili_track_cache" 2>/dev/null || :
    fi
    if [ -s "$legacy_douyin_track_cache" ] && [ ! -L "$legacy_douyin_track_cache" ] && [ -f "$bili_track_cache" ]; then
        local mtmp
        if mtmp=$(mktemp "$bili_track_cache_dir/.merge-dy.XXXXXX"); then
            awk -F '\t' 'NR==FNR { seen[$4 "|" $5]=1; print; next }
                NF==7 && ($3=="studio" || $3 ~ /^cat:/) && $4=="douyin-aac" && $5 ~ /^[0-9]+$/ && ($6+0)>=45000 && !seen[$4 "|" $5]++ {
                    if ($3=="studio" && $2 ~ /(盘点|天花板|哪一首|推荐一部|十首|串烧|合集|解说|创作的原声)/) next
                    if ($3 ~ /^cat:/ && $2 ~ /(盘点|天花板|哪一首|推荐一部|十首|解说|创作的原声)/) next
                    if (index($2, "\357\277\275") > 0 || length($2) > 48) next
                    print
                }' "$bili_track_cache" "$legacy_douyin_track_cache" >"$mtmp" &&
                chmod 600 "$mtmp" && mv -f "$mtmp" "$bili_track_cache" && rm -f "$legacy_douyin_track_cache" || rm -f "$mtmp"
        fi
    elif [ -e "$legacy_douyin_track_cache" ]; then
        rm -f "$legacy_douyin_track_cache" 2>/dev/null || :
    fi
    [ -f "$bili_track_cache" ] && [ ! -L "$bili_track_cache" ] && [ -w "$bili_track_cache" ]
)

prepare_music_bundle() (
    [ -n "$bundled_music_sha" ] || { ensure_bili_track_cache '' || :; return 0; }
    [ -n "$bundle_cache" ] || return 1
    dir="$bundle_cache/$bundled_music_sha"
    if bundled_music_release >/dev/null; then
        ensure_bili_track_cache "$dir/bili-track-ids.tsv" || return 1
        if [ -d /tmp/lx06-music-bundle-online_music_mcp.sh ] || [ -d /tmp/lx06-music-bundle-kids_story_mcp.sh ]; then
            prune_music_runtime_tmp
        fi
        return 0
    fi
    stage="$dir/stage"
    umask 077
    mkdir "$bundle_cache" 2>/dev/null || :
    lock_music_bundle || return 1
    if bundled_music_release >/dev/null; then
        ensure_bili_track_cache "$dir/bili-track-ids.tsv" || return 1
        return 0
    fi
    mkdir "$dir" 2>/dev/null || :
    [ -d "$dir" ] && [ ! -L "$dir" ] && [ -O "$dir" ] || return 1
    clear_music_bundle_stage "$stage" || return 1
    mkdir "$stage" 2>/dev/null || :
    [ -d "$stage" ] && [ ! -L "$stage" ] && [ -O "$stage" ] || return 1
    trap 'clear_music_bundle_stage "$stage" || :' EXIT
    # BusyBox awk cannot print a NUL byte. Emit octal escapes for shell printf.
    LC_ALL=C awk 'BEGIN { alphabet="ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/" }
        $0=="# LX06-MUSIC-PAYLOAD-BEGIN" { payload=1; next }
        $0=="# LX06-MUSIC-PAYLOAD-END" { exit }
        payload && /^# data / {
            row=substr($0,8)
            if (length(row)>76 || length(row)%4) exit 1
            for (i=1; i<=length(row); i+=4) {
                a=index(alphabet,substr(row,i,1))-1; b=index(alphabet,substr(row,i+1,1))-1
                c=index(alphabet,substr(row,i+2,1))-1; d=index(alphabet,substr(row,i+3,1))-1
                if (a<0 || b<0) exit 1
                printf "\\0%03o", a*4+int(b/16)
                if (c<0) break
                printf "\\0%03o", (b%16)*16+int(c/4)
                if (d<0) break
                printf "\\0%03o", (c%4)*64+d
            }
            print ""
        }
    ' "$installed_script" |
        while IFS= read -r escaped; do printf '%b' "$escaped" || exit 1; done >"$stage/payload.gz" || return 1
    digest=$(sha256sum "$stage/payload.gz") || return 1
    [ "${digest%% *}" = "$bundled_music_sha" ] || return 1
    tar -xzf "$stage/payload.gz" -C "$stage" || return 1
    for item in bilibili-catalog login.sh qr-png douyin-helper music-pcm chrome-fetch; do
        [ -f "$stage/$item" ] && [ ! -L "$stage/$item" ] && [ -O "$stage/$item" ] &&
            chmod 700 "$stage/$item" && mv -f "$stage/$item" "$dir/$item" || return 1
    done
    if [ -f "$stage/bili-track-ids.tsv" ] && [ ! -L "$stage/bili-track-ids.tsv" ] && [ -O "$stage/bili-track-ids.tsv" ]; then
        chmod 600 "$stage/bili-track-ids.tsv" && mv -f "$stage/bili-track-ids.tsv" "$dir/bili-track-ids.tsv" || return 1
    fi
    ensure_bili_track_cache "$dir/bili-track-ids.tsv" || return 1
    prune_music_runtime_tmp
    bundled_music_release >/dev/null
)

uninstall_music_bundle() (
    [ -n "$bundled_music_sha" ] && [ -n "$bundle_cache" ] || return 0
    if [ -d "$state_dir" ] && [ ! -L "$state_dir" ] && [ -O "$state_dir" ] &&
       { [ -e "$state_dir/public-slot" ] || [ -e "$state_dir/pending-slot" ] ||
         [ -d "$state_dir/public-a.pcm" ] || [ -d "$state_dir/public-b.pcm" ] ||
         [ -e "$state_dir/play-request" ] || [ -e "$state_dir/memory-retry" ]; }; then
        stopped=$(sh "$installed_script" --music-mcp stop '') || return 1
        [ "$(get "$stopped" '@.code')" = 0 ] || return 1
    fi
    for other in /data/lx06/apps/*.sh; do
        [ -f "$other" ] && [ "$other" != "$installed_script" ] || continue
        if grep -q "^bundled_music_sha=$bundled_music_sha\$" "$other" 2>/dev/null; then
            return 0
        fi
    done
    [ ! -e "$bundle_cache" ] && [ ! -L "$bundle_cache" ] && return 0
    lock_music_bundle || return 1
    for version in "$bundle_cache"/*; do
        [ "$version" != "$bundle_cache/lock" ] || continue
        digest=${version##*/}
        [ "${#digest}" -eq 64 ] || return 1
        case "$digest" in *[!a-f0-9]*) return 1;; esac
        [ -d "$version" ] && [ ! -L "$version" ] && [ -O "$version" ] &&
            clear_music_bundle_stage "$version/stage" &&
            rm -f "$version/bilibili-catalog" "$version/login.sh" "$version/qr-png" "$version/bili-track-ids.tsv" "$version/douyin-helper" "$version/music-pcm" "$version/chrome-fetch" &&
            rmdir "$version" || return 1
    done
    rm -f "$bundle_cache/lock" && rmdir "$bundle_cache"
)

music_provider_release() {
    if [ -n "$bundled_music_sha" ]; then
        bundled_music_release
    else
        installed_music_release
    fi
}

bili_parser() (
    local helper release
    if release=$(music_provider_release); then
        exec "$release/bilibili-catalog" "$@"
    fi
    [ -z "$bundled_music_sha" ] || exit 1
    for helper in "$portable_music_runtime/bilibili-catalog" /usr/lib/lx06/bilibili-catalog; do
        [ -x "$helper" ] && [ -f "$helper" ] && [ ! -L "$helper" ] && [ -O "$helper" ] || continue
        exec "$helper" "$@"
    done
    exit 1
)


douyin_helper() (
    local release
    if release=$(music_provider_release) && [ -x "$release/douyin-helper" ]; then
        exec "$release/douyin-helper" "$@"
    fi
    return 1
)

chrome_fetch() (
    local release
    if [ -x /usr/lib/lx06/chrome-fetch ] && [ -f /usr/lib/lx06/chrome-fetch ] && [ ! -L /usr/lib/lx06/chrome-fetch ] && [ -O /usr/lib/lx06/chrome-fetch ]; then
        exec /usr/lib/lx06/chrome-fetch "$@"
    fi
    if release=$(music_provider_release) && [ -x "$release/chrome-fetch" ]; then
        exec "$release/chrome-fetch" "$@"
    fi
    return 1
)

music_source_priority_mode() {
    local saved mode
    saved=$(/usr/lib/lx06/script-settings show "$installed_script" 2>/dev/null) || saved=
    mode=$(get "$saved" '@.values.music_source_priority') || mode=
    case "$mode" in
        bili_first|douyin_first|bili_only|douyin_only) printf '%s\n' "$mode";;
        *) printf '%s\n' douyin_first;;
    esac
}

music_end_dialog_flag() {
    local key="$1" saved val
    saved=$(/usr/lib/lx06/script-settings show "$installed_script" 2>/dev/null) || saved=
    val=$(get "$saved" "@.values.$key" 2>/dev/null) || val=
    case "$val" in
        false|0) printf '0\n';;
        *) printf '1\n';;
    esac
}

douyin_account_ready() {
    local cookie
    [ -s "$douyin_account" ] && [ ! -L "$douyin_account" ] && [ -O "$douyin_account" ] || return 1
    IFS= read -r cookie <"$douyin_account" 2>/dev/null || return 1
    case "$cookie" in
        *sessionid=*|*sessionid_ss=*|*sid_guard=*) return 0;;
        *) return 1;;
    esac
}

douyin_in_cooldown() {
    local until now
    [ -s "$state_dir/douyin-cooldown" ] && [ ! -L "$state_dir/douyin-cooldown" ] || return 1
    IFS= read -r until <"$state_dir/douyin-cooldown" 2>/dev/null || return 1
    case "$until" in ''|*[!0-9]*) return 1;; esac
    now=$(date +%s 2>/dev/null || printf 0)
    [ "$now" -gt 0 ] && [ "$now" -lt "$until" ]
}


bili_in_cooldown() {
    local until now
    [ -s "$state_dir/bili-cooldown" ] && [ ! -L "$state_dir/bili-cooldown" ] || return 1
    IFS= read -r until <"$state_dir/bili-cooldown" 2>/dev/null || return 1
    case "$until" in ''|*[!0-9]*) return 1;; esac
    now=$(date +%s 2>/dev/null || printf 0)
    [ "$now" -gt 0 ] && [ "$now" -lt "$until" ]
}

# Gentle per-platform search pacing (0ms on first pick; spaces consecutive requests to avoid WAF burst triggers).
music_search_pace() {
    local site="$1" min_ms="$2" pf="$state_dir/last-search-$1" prev now diff wait_ms
    mkdir -m 700 -p "$state_dir" 2>/dev/null || :
    now=$(uptime_millis 2>/dev/null) || return 0
    if [ -r "$pf" ] && [ ! -L "$pf" ]; then
        IFS= read -r prev <"$pf" 2>/dev/null || prev=0
        case "$prev" in ''|*[!0-9]*) prev=0;; esac
        diff=$((now - prev))
        if [ "$diff" -ge 0 ] && [ "$diff" -lt "$min_ms" ]; then
            wait_ms=$((min_ms - diff))
            if [ "$wait_ms" -ge 1000 ]; then
                sleep "$((wait_ms / 1000)).$(( (wait_ms % 1000) / 100 ))" 2>/dev/null || sleep 1
            elif [ "$wait_ms" -ge 100 ]; then
                sleep "0.$((wait_ms / 100))" 2>/dev/null || :
            fi
            now=$(uptime_millis 2>/dev/null) || now=$((now + wait_ms))
        fi
    fi
    printf '%s\n' "$now" >"$pf" 2>/dev/null || :
}

bili_auth_expired() {
    [ -f "$state_dir/bili-expired" ] && [ ! -L "$state_dir/bili-expired" ] || return 1
    if [ -f "$bili_account" ] && [ "$bili_account" -nt "$state_dir/bili-expired" ]; then
        rm -f "$state_dir/bili-expired" 2>/dev/null || :
        return 1
    fi
    return 0
}

douyin_auth_expired() {
    [ -f "$state_dir/douyin-expired" ] && [ ! -L "$state_dir/douyin-expired" ] || return 1
    if [ -f "$douyin_account" ] && [ "$douyin_account" -nt "$state_dir/douyin-expired" ]; then
        rm -f "$state_dir/douyin-expired" 2>/dev/null || :
        return 1
    fi
    return 0
}

music_auth_check_prompt() {
    local mode
    mode=$(music_source_priority_mode)
    case "$mode" in
        bili_only)
            if ! bili_account_ready; then
                printf '%s\n' '请到管理页面登录哔哩哔哩账号，才可以点播。'
                return 0
            fi
            if bili_auth_expired; then
                printf '%s\n' '哔哩哔哩登录已失效，请到管理页面重新登录哔哩哔哩账号，才可以点播。'
                return 0
            fi;;
        douyin_only|douyin_first)
            if ! douyin_account_ready; then
                printf '%s\n' '请到管理页面登录抖音账号，才可以点播。'
                return 0
            fi
            if douyin_auth_expired; then
                printf '%s\n' '抖音登录已失效，请到管理页面重新登录抖音账号，才可以点播。'
                return 0
            fi;;
        *)
            if ! bili_account_ready; then
                printf '%s\n' '请到管理页面登录哔哩哔哩账号，才可以点播。'
                return 0
            fi
            if bili_auth_expired; then
                printf '%s\n' '哔哩哔哩登录已失效，请到管理页面重新登录哔哩哔哩账号，才可以点播。'
                return 0
            fi;;
    esac
    return 1
}

official_speak_prompt() {
    local msg="$1"
    [ -n "$msg" ] || return 0
    /bin/wakeup.sh --lx06-music-stock release >/dev/null 2>&1 || :
    (
        . /usr/share/libubox/jshn.sh
        json_init
        json_add_string text "$msg"
        json_add_int play 1
        json_add_int save 0
        ubus -t 3 call mibrain text_to_speech "$(json_dump)" >/dev/null 2>&1
    ) || :
}

music_account_ready() {
    ! music_auth_check_prompt >/dev/null
}

douyin_cdn_url() {
    local rest host
    case "$1" in
        https://*) rest=${1#https://};;
        *) return 1;;
    esac
    case "$1" in *[[:cntrl:]\"\'\ \\]*) return 1;; esac
    host=${rest%%/*}
    [ -n "$host" ] && [ "$host" != "$rest" ] || return 1
    case "$host" in
        *.douyinvod.com|*.douyinstatic.com|*.bytecdn.cn|*.snssdk.com|*.zjcdn.com|*.bytegecko.com|*.pstatp.com|*.amemv.com) return 0;;
        *) return 1;;
    esac
}

story_parse_page() (
    local mode="$1" title="$2" singer="$3" dir reader rc=0
    if [ -z "${page_tail:-}" ] || ! dir=$(mktemp -d "$state_dir/page.XXXXXXXX"); then
        DOUYIN_ALT_TITLES="$douyin_alt_titles" douyin_helper parse-search "$mode" "$title" "$singer" "$state_dir"
        return $?
    fi
    trap 'rm -f "$dir/pipe"; rmdir "$dir" 2>/dev/null || :' EXIT
    if ! mkfifo "$dir/pipe"; then
        rmdir "$dir" 2>/dev/null || :
        DOUYIN_ALT_TITLES="$douyin_alt_titles" douyin_helper parse-search "$mode" "$title" "$singer" "$state_dir"
        return $?
    fi
    # The provider response can exceed the file limit. Stream it to both views.
    ( DOUYIN_ALT_TITLES= douyin_helper parse-search story-cat 儿童故事 - "$dir" || : ) <"$dir/pipe" >"$page_tail" 2>/dev/null &
    reader=$!
    tee "$dir/pipe" | DOUYIN_ALT_TITLES="$douyin_alt_titles" douyin_helper parse-search "$mode" "$title" "$singer" "$state_dir" || rc=$?
    wait "$reader" || :
    local file
    for file in "$dir"/dy-aac-*; do
        [ -f "$file" ] || continue
        if [ "$rc" = 0 ]; then mv -f "$file" "$state_dir/" || :; else rm -f "$file"; fi
    done
    rm -f "$dir/pipe"
    rmdir "$dir" 2>/dev/null || :
    trap - EXIT
    return "$rc"
)

douyin_search() (
    local mode="$1" query="$2" req_title="${3:--}" req_singer="${4:--}" page="${5:-1}"
    local cookie enc qs ab ab_enc url rc=0 offset=0 now out=
    douyin_account_ready || return 7
    if douyin_in_cooldown; then return 13; fi
    music_search_pace douyin 2500
    # Never send offset>0 (is_load_more without search_id triggers Douyin verify_check).
    offset=0
    IFS= read -r cookie <"$douyin_account" || return 7
    enc=$(douyin_helper urlencode "$query") || return 1
    qs="device_platform=webapp&aid=6383&channel=channel_pc_web&search_channel=aweme_general&enable_history=1&keyword=${enc}&search_source=normal_search&query_correct_type=1&is_filter_search=0&from_group_id=&offset=${offset}&count=10&pc_client_type=1&version_code=190600&version_name=19.6.0&cookie_enabled=true&browser_language=zh-CN&browser_platform=Win32&browser_name=Chrome&browser_version=131.0.0.0&browser_online=true"
    ab=$(douyin_helper sign --ua "$douyin_ua" "$qs") || return 1
    ab_enc=$(douyin_helper urlencode "$ab") || return 1
    url="https://www.douyin.com/aweme/v1/web/general/search/single/?${qs}&a_bogus=${ab_enc}"
    mkdir -m 700 -p "$state_dir" 2>/dev/null || :
    # Pure zero-file streaming pipe (bypasses keeper RLIMIT_FSIZE=256KB for 600KB-1.5MB Douyin JSON!).
    # Multi-variant / multi-'的' / ambiguous / ASR-alias alternates run in-memory inside douyin-helper via DOUYIN_ALT_TITLES.
    out=$(chrome_fetch get --site douyin --url "$url" --account "$douyin_account" \
        --state-dir "$state_dir" --referer "https://www.douyin.com/search/${enc}" \
        --sec-site same-origin --json-only --max-bytes 1572864 \
        --connect-timeout 3 --max-time 8 2>/dev/null |
        story_parse_page "$mode" "$req_title" "$req_singer") || rc=$?
    if [ "$rc" = 12 ]; then
        : >"$state_dir/douyin-expired" 2>/dev/null || :
        music_log "抖音搜歌=登录已过期(2483)，需要重新登录抖音"
        return 12
    fi
    if [ "$rc" = 13 ]; then
        now=$(date +%s 2>/dev/null || printf 0)
        if [ "$now" -gt 0 ]; then
            printf '%s\n' "$((now + 180))" >"$state_dir/douyin-cooldown" 2>/dev/null || :
        fi
        music_log "抖音搜歌=触发风控冷却(3分钟) 自动回退哔哩哔哩"
        return 13
    fi
    if [ "$rc" = 0 ] && [ -n "$out" ]; then
        rm -f "$state_dir/douyin-expired" "$state_dir/douyin-cooldown" 2>/dev/null || :
        printf '%s\n' "$out"
        return 0
    fi
    [ "$rc" -ne 0 ] || rc=1
    return "$rc"
)

douyin_lookup_aac_url() (
    local aweme_id="$1" force_fresh="${2:-0}" cache_file="$state_dir/dy-aac-$1" out= row_meta= m_art= m_tit=
    case "$aweme_id" in ''|*[!0-9]*) return 1;; esac
    # 1. Fast path: live /tmp/dy-aac-<id> (checked by pure-C stat + exact hex expiry in URL)
    if [ "$force_fresh" != 1 ] && [ -s "$cache_file" ] && [ ! -L "$cache_file" ] && [ -O "$cache_file" ]; then
        if out=$(douyin_helper url-fresh "$cache_file" 43200 2>/dev/null) && [ -n "$out" ]; then
            printf '%s\n' "$out"
            return 0
        fi
    fi
    # 2. Persistent URL companion cache (survives reboots for up to 20h, verified for exact hex expiry!)
    if [ "$force_fresh" != 1 ] && [ -s "$dy_url_store" ] && [ ! -L "$dy_url_store" ]; then
        local u_saved tmp_u
        u_saved=$(awk -F '\t' -v id="$aweme_id" '$1==id { print $2; if ($3!="") print $3; if ($4!="") print $4; exit }' "$dy_url_store" 2>/dev/null)
        if [ -n "$u_saved" ]; then
            mkdir -m 700 -p "$state_dir" 2>/dev/null || :
            printf '%s\n' "$u_saved" >"$cache_file" 2>/dev/null || :
            if out=$(douyin_helper url-fresh "$cache_file" 0 2>/dev/null) && [ -n "$out" ]; then
                printf '%s\n' "$out"
                return 0
            fi
            rm -f "$cache_file" 2>/dev/null || :
        fi
    fi
    # 3. Refresh via general/search/single (HTTP 200; aweme/detail is 403 Argus-blocked) using shared cache artist/title
    douyin_account_ready || return 1
    if [ -r "$bili_track_cache" ]; then
        row_meta=$(awk -F '\t' -v id="$aweme_id" 'NF==7 && $4=="douyin-aac" && $5==id { print $1 "\t" $2; exit }' "$bili_track_cache" 2>/dev/null) || row_meta=
    fi
    if [ -n "$row_meta" ]; then
        IFS="$tab" read -r m_art m_tit <<META_EOF
$row_meta
META_EOF
        [ "$m_art" = - ] && m_art=
        local alt_row alt_id
        alt_row=$(story_search_title douyin "${m_tit:--}" "$m_art" 2>/dev/null | head -n 1) || alt_row=
        if [ -s "$cache_file" ] && out=$(douyin_helper url-fresh "$cache_file" 43200 2>/dev/null) && [ -n "$out" ]; then
            printf '%s\n' "$out"
            return 0
        fi
        # If exact aweme_id rotated out of page 1, reuse the SAME search result's freshest URL (0 extra calls!)
        alt_id=${alt_row%%"$tab"*}
        case "$alt_id" in
            douyin-aac:[0-9]*)
                alt_id=${alt_id#douyin-aac:}
                if [ -s "$state_dir/dy-aac-$alt_id" ] && out=$(douyin_helper url-fresh "$state_dir/dy-aac-$alt_id" 43200 2>/dev/null) && [ -n "$out" ]; then
                    printf '%s\n' "$out"
                    return 0
                fi;;
        esac
    fi
    return 1
)

douyin_shuffle_rows() {
    local seed="${1:-1}" recent_urls= index cur_row
    if [ -n "${state_dir:-}" ]; then
        if [ -f "$state_dir/last-mixed-pick" ] && [ ! -L "$state_dir/last-mixed-pick" ]; then
            recent_urls=$(head -n 16 "$state_dir/last-mixed-pick" | cut -f1 | tr '\n' ' ')
        fi
        if { read -r _ _ index _ <"$state_dir/current"; } 2>/dev/null; then
            case "$index" in [1-9]|[1-9][0-9]|100)
                cur_row=$(sed -n "${index}p" "$state_dir/public-queue" 2>/dev/null) || cur_row=
                [ -z "$cur_row" ] || recent_urls="$recent_urls $(printf '%s\n' "$cur_row" | cut -f1)"
            ;; esac
        fi
    fi
    SEED="$seed" LX06_RECENT_URLS=" $recent_urls " awk -F '\t' '
        function shuf(arr, n, st,   i, j, tmp) {
            for (i = n; i > 1; i--) {
                st = (st * 48271) % 2147483647
                j = int(st / 2147483647 * i) + 1
                tmp = arr[i]; arr[i] = arr[j]; arr[j] = tmp
            }
            return st
        }
        NF >= 6 && !seen[$1]++ {
            if (index(ENVIRON["LX06_RECENT_URLS"], " " $1 " ") > 0) dep[++dn] = $0
            else rows[++n] = $0
        }
        END {
            st = (ENVIRON["SEED"] + 0) + 13
            st = shuf(rows, n, st)
            st = shuf(dep, dn, st)
            for (i = 1; i <= n; i++) print rows[i]
            for (i = 1; i <= dn; i++) print dep[i]
        }
    '
}

douyin_catalog() {
    local page="${1:-}" query= de_q= req_title= req_singer= rows= seed bcount bucket step part= dy_page
    if douyin_in_cooldown; then return 13; fi
    case "$page" in ''|*[!0-9]*) dy_page=1;; *) dy_page=$page;; esac
    case "$scope" in
        song)
            [ "$dy_page" -le 1 ] || return 1
            req_title=${music_title:-${selection#*的}}
            req_singer=${artist:-}
            local dy_num_vars dy_num_q dy_alts
            dy_num_vars=$(music_numeral_variants_clean "$req_title")
            dy_num_q=$(printf '%s\n' "$dy_num_vars" | tr '\n' ' ' | sed -e 's/  */ /g' -e 's/^ //' -e 's/ $//')
            query="${req_singer:+$req_singer }${dy_num_q:-$req_title}"
            dy_alts=$dy_num_vars
            case "$req_title" in
                *的*)
                    de_q=$(music_de_to_space "$req_title")
                    query=$(music_append_unique_tokens "$query" "$de_q")
                    [ -z "$de_q" ] || dy_alts="${dy_alts}${newline}search|${de_q}|-";;
            esac
            query=$(music_with_full_suffix "$query")
            rows=$(douyin_alt_titles="$dy_alts" douyin_search song "$query" "$req_title" "$req_singer" 1) || rows=;;
        search)
            [ "$dy_page" -le 1 ] || return 1
            req_title=${music_title:-$selection}
            local dy_num_vars dy_num_q dy_alts
            dy_num_vars=$(music_numeral_variants_clean "$req_title")
            dy_num_q=$(printf '%s\n' "$dy_num_vars" | tr '\n' ' ' | sed -e 's/  */ /g' -e 's/^ //' -e 's/ $//')
            query="${dy_num_q:-$req_title}"
            dy_alts=$dy_num_vars
            case "$req_title" in
                *的*)
                    de_q=$(music_de_to_space "$req_title")
                    query=$(music_append_unique_tokens "$query" "$de_q")
                    [ -z "$de_q" ] || dy_alts="${dy_alts}${newline}search|${de_q}|-";;
            esac
            query=$(music_with_full_suffix "$query")
            rows=$(douyin_alt_titles="$dy_alts" douyin_search search "$query" "$req_title" "-" 1) || rows=;;
        artist)
            case "$dy_page" in
                1) query="${artist} 歌曲 完整版";;
                2) query="${artist} 经典歌曲 完整版";;
                3) query="${artist} 热门歌曲 完整版";;
                *) query="${artist} 代表作 完整版";;
            esac
            rows=$(douyin_search artist "$query" "-" "$artist" 1) || rows=;;
        album)
            req_title=${music_album:-$selection}
            case "$dy_page" in
                1) query="${artist:+$artist }${req_title}";;
                2) query="${artist:+$artist }${req_title} 专辑";;
                *) query="${artist:+$artist }${req_title} 歌曲";;
            esac
            case "$req_title" in
                *的*) query=$(music_append_unique_tokens "$query" "$(music_de_to_space "$req_title")");;
            esac
            query=$(music_with_full_suffix "$query")
            rows=$(douyin_search search "$query" "$req_title" "${artist:--}" 1) || rows=;;
        theme)
            req_title=${selection:-${request_text#播放}}
            bcount=$(music_category_bucket_count "$req_title")
            seed=$(music_random_seed 2>/dev/null || printf 1)
            if [ -n "$page" ]; then
                bucket=$(( (seed + page - 1) % bcount ))
                query=$(music_category_query "$req_title" "$bucket" douyin)
                rows=$(douyin_search category "$query" "$req_title" "-" 1) || rows=
            else
                for step in 0 1; do
                    ! douyin_in_cooldown || break
                    bucket=$(( (seed + step) % bcount ))
                    query=$(music_category_query "$req_title" "$bucket" douyin)
                    part=$(douyin_search category "$query" "$req_title" "-" 1) || part=
                    [ -z "$part" ] || rows=${rows:+$rows$newline}$part
                    [ -n "$rows" ] && break
                done
                [ -z "$rows" ] || rows=$(printf '%s\n' "$rows" | douyin_shuffle_rows "$seed")
            fi
            if [ -z "$rows" ]; then
                rows=$(music_cache_category_rows "$req_title" douyin_only) || rows=
            fi;;
        chart|random)
            seed=$(music_random_seed 2>/dev/null || printf 1)
            bcount=$(music_category_bucket_count 热门歌曲)
            if [ -n "$page" ]; then
                bucket=$(( (seed + page - 1) % bcount ))
                query=$(music_category_query 热门歌曲 "$bucket" douyin)
                rows=$(douyin_search category "$query" 热门歌曲 "-" 1) || rows=
            else
                for step in 0 1; do
                    ! douyin_in_cooldown || break
                    bucket=$(( (seed + step) % bcount ))
                    query=$(music_category_query 热门歌曲 "$bucket" douyin)
                    part=$(douyin_search category "$query" 热门歌曲 "-" 1) || part=
                    [ -z "$part" ] || rows=${rows:+$rows$newline}$part
                    [ -n "$rows" ] && break
                done
                [ -z "$rows" ] || rows=$(printf '%s\n' "$rows" | douyin_shuffle_rows "$seed")
            fi;;
        *) return 1;;
    esac
    [ -n "$rows" ] || return 1
    printf '%s\n' "$rows"
}

douyin_cache_lookup() (
    local want_artist="${1:-}" want_title="${2:-}"
    [ -s "$bili_track_cache" ] && [ -n "$want_title" ] || return 1
    bili_parser --cache-lookup "$bili_track_cache" "$want_artist" "$want_title" douyin-aac
)

douyin_cache_save() (
    local row="$1" url duration source title credit quality extra kind id tmp cache_kind=story min_ms=45000
    IFS="$tab" read -r url duration source title credit quality extra <<EOF
$row
EOF
    [ "$(cat "$state_dir/owner" 2>/dev/null || :)" != music ] || return 0
    [ "$quality" = full ] && [ "$source" = 抖音 ] || return 0
    case "$url" in
        douyin-aac:*) kind=douyin-aac; id=${url#douyin-aac:};;
        *) return 0;;
    esac
    case "$id" in ''|*[!0-9]*) return 0;; esac
    [ -n "$title" ] || return 0
    [ -n "$credit" ] || credit=-
    case "$title:$credit" in *"$tab"*|*"$newline"*) return 0;; esac
    case "$title" in *盘点*|*天花板*|*哪一首*|*哪首*|*推荐一部*|*十首*|*前十*|*回顾*|*解说*|*分解动作*|*慢动作*|*简单的版本*|*简单版本*|*教大家*|*跟跳*|*创作的原声*) return 0;; esac
    if [ "${scope:-}" != theme ]; then
        case "$title" in *串烧*|*合集*|*合辑*|*专场*|*歌单*) return 0;; esac
    fi
    case "$extra" in ''|*[!0-9]*) extra=1;; esac
    case "$duration" in ''|*[!0-9]*|????????*) return 0;; esac
    local max_ms=900000
    if [ "${scope:-}" = theme ] && [ -n "${selection:-}" ]; then
        cache_kind="cat:${selection}"
        max_ms=7200000
        [ "${selection}" != 儿歌 ] || min_ms=45000
    elif [ "${scope:-}" = album ] && [ -n "${music_album:-${selection:-}}" ]; then
        cache_kind=album
        title=${music_album:-$selection}
        [ -z "${artist:-}" ] || credit=$artist
    fi
    [ "$duration" -ge "$min_ms" ] && [ "$duration" -le "$max_ms" ] || return 0
    umask 077
    mkdir -p "$bili_track_cache_dir" 2>/dev/null || return 0
    exec 6>"$bili_track_cache_dir/.cache.lock" || return 0
    flock -x 6 || return 0
    if [ -r "$bili_track_cache" ] &&
       TRACK_ART="$credit" TRACK_TIT="$title" TRACK_TAG="$cache_kind" TRACK_KIND="$kind" TRACK_ID="$id" awk -F '\t' '
           NF==7 && $1==ENVIRON["TRACK_ART"] && $2==ENVIRON["TRACK_TIT"] && $3==ENVIRON["TRACK_TAG"] && $4==ENVIRON["TRACK_KIND"] && $5==ENVIRON["TRACK_ID"] { found=1; exit }
           END { exit !found }
       ' "$bili_track_cache"; then
        return 0
    fi
    tmp=$(mktemp "$bili_track_cache_dir/.dy-cache.XXXXXX") || return 0
    trap 'rm -f "$tmp"' EXIT
    if [ -r "$bili_track_cache" ]; then
        cat "$bili_track_cache" >"$tmp" || return 0
    fi
    printf '%s\t%s\t%s\t%s\t%s\t%s\t%s\n' "$credit" "$title" "$cache_kind" "$kind" "$id" "$duration" "$extra" >>"$tmp" || return 0
    if [ "$(wc -c <"$tmp")" -le 2097152 ]; then
        mv -f "$tmp" "$bili_track_cache" && chmod 600 "$bili_track_cache" 2>/dev/null || return 0
        trap - EXIT
        music_log "缓存更新 类型=故事 来源=抖音 分类=$cache_kind 歌手=$credit 故事=$title ID=$kind:$id"
    fi
    # Also persist fresh 24h CDN mirror URLs so shared cache hits survive speaker reboots!
    if [ -s "$state_dir/dy-aac-$id" ]; then
        local u1= u2= u3= utmp
        { IFS= read -r u1; IFS= read -r u2 || u2=; IFS= read -r u3 || u3=; } <"$state_dir/dy-aac-$id" 2>/dev/null || :
        if douyin_cdn_url "$u1"; then
            if utmp=$(mktemp "$bili_track_cache_dir/.dy-urls.XXXXXX"); then
                if [ -r "$dy_url_store" ]; then
                    awk -F '\t' -v id="$id" '$1 != id { print }' "$dy_url_store" | tail -n 199 >"$utmp" 2>/dev/null || :
                fi
                printf '%s\t%s\t%s\t%s\n' "$id" "$u1" "$u2" "$u3" >>"$utmp" 2>/dev/null &&
                    chmod 600 "$utmp" && mv -f "$utmp" "$dy_url_store" || rm -f "$utmp"
            fi
        fi
    fi
)

douyin_extract_cookie_input() {
    local raw="$1" extracted
    # Also accept pasted "Copy as cURL" (-H 'cookie: ...' or -b '...')
    case "$raw" in
        *"curl "*)
            extracted=$(printf '%s' "$raw" | sed -n "s/.*-[Hb][[:space:]]*['\"]\([Cc]ookie:[[:space:]]*\)\{0,1\}\([^'\"]*sessionid=[^'\"]*\)['\"].*/\2/p" | head -n 1)
            [ -z "$extracted" ] || raw=$extracted;;
    esac
    raw=$(printf '%s' "$raw" | tr -d '\r\n' | sed 's/^[Cc]ookie:[[:space:]]*//; s/^[[:space:]]*//; s/[[:space:]]*$//')
    printf '%s' "$raw"
}

douyin_save_cookie_action() {
    local payload raw cookie tmp test_rows= rc=0
    if ! prepare_music_bundle; then
        printf '%s\n' '{"message":"音乐脚本组件初始化失败，请重新上传脚本。"}'
        return 1
    fi
    payload=$(head -c 8193)
    [ "${#payload}" -le 8192 ] || { printf '%s\n' '{"message":"请求体过大。"}'; return 1; }
    raw=$(get "$payload" '@.values.douyin_cookie') || raw=
    cookie=$(douyin_extract_cookie_input "$raw")
    case "$cookie" in
        *sessionid=*|*sessionid_ss=*|*sid_guard=*) ;;
        *)
            printf '%s\n' '{"message":"未检测到有效的抖音登录 Cookie（缺少 sessionid），请先使用小爱-抖音登录工具。"}'
            return 1;;
    esac
    case "$cookie" in
        *[[:cntrl:]\"\']*)
            printf '%s\n' '{"message":"抖音 Cookie 包含非法字符，请重新同步。"}'
            return 1;;
    esac
    umask 077
    mkdir -p /data/lx06/music-accounts 2>/dev/null || { printf '%s\n' '{"message":"无法创建账号目录。"}'; return 1; }
    chmod 700 /data/lx06/music-accounts 2>/dev/null || :
    tmp=$(mktemp /data/lx06/music-accounts/.douyin.XXXXXX) || { printf '%s\n' '{"message":"无法创建临时凭据文件。"}'; return 1; }
    printf '%s\n' "$cookie" >"$tmp" && chmod 600 "$tmp" && mv -f "$tmp" "$douyin_account" || {
        rm -f "$tmp"
        printf '%s\n' '{"message":"保存抖音登录凭据失败。"}'
        return 1
    }
    rm -f "$state_dir/douyin-expired" "$state_dir/douyin-cooldown" "$state_dir/douyin-jar.txt" "$state_dir/douyin-jar.lock" 2>/dev/null || :
    # Live search self-test using douyin-helper + saved cookie
    test_rows=$(douyin_search song "周杰伦 枫 完整版" "枫" "周杰伦") || rc=$?
    if [ "$rc" = 12 ]; then
        printf '%s\n' '{"message":"抖音 Cookie 已保存，但抖音返回未登录（2483），请用小爱-抖音登录工具重新登录。"}'
        return 1
    elif [ "$rc" = 0 ] && [ -n "$test_rows" ]; then
        printf '%s\n' '{"message":"抖音登录已保存，现网搜歌自检通过！现在可同时使用哔哩哔哩和抖音双音源点歌。"}'
        return 0
    else
        printf '%s\n' '{"message":"抖音登录已保存（当前网络自检未返回曲目，点歌时将自动尝试抖音并支持哔哩哔哩兜底）。"}'
        return 0
    fi
}

douyin_logout_action() {
    rm -f "$douyin_account" "$state_dir/douyin-expired" "$state_dir/douyin-cooldown" "$state_dir/douyin-jar.txt" "$state_dir/douyin-jar.lock" 2>/dev/null || :
    printf '%s\n' '{"message":"已退出抖音登录，当前仅使用哔哩哔哩音源。"}'
}

bili_logout_action() {
    rm -f "$bili_account" "$state_dir/bili-expired" "$state_dir/bilibili-jar.txt" "$state_dir/bilibili-jar.lock" 2>/dev/null || :
    printf '%s\n' '{"message":"已退出哔哩哔哩登录。"}'
}

bili_account=/data/lx06/music-accounts/bilibili

bili_account_ready() {
    [ -f "$bili_account" ] && [ ! -L "$bili_account" ] && [ -O "$bili_account" ] && [ -s "$bili_account" ] || return 1
    case "$(ls -ld "$bili_account")" in -rw-------\ *) return 0;; *) return 1;; esac
}

bili_api() (
    local path="$1" cookie curl_pid= rc=0 parser_mode= requested= singer=
    shift
    case "$path" in x/web-interface/wbi/search/type|x/player/pagelist|x/player/playurl) ;; *) exit 1;; esac
    if [ "$path" = x/web-interface/wbi/search/type ] && [ "${1:-}" = --parse-catalog ]; then
        parser_mode="$2" requested="$3" singer="$4"
        shift 4
    fi
    bili_account_ready || exit 2
    if [ "$path" = x/web-interface/wbi/search/type ]; then
        if bili_in_cooldown; then exit 13; fi
        music_search_pace bilibili 800
    fi
    cookie=$(head -c 2049 "$bili_account") || exit 1
    [ "${#cookie}" -le 2048 ] || exit 1
    case "$cookie" in *[!A-Za-z0-9%_,=.+/\;\ -]*) exit 1;; DedeUserID=*'; SESSDATA='?*) ;; *) exit 1;; esac
    local temp
    temp=$(mktemp "$state_dir/api.XXXXXX") || exit 1
    trap 'rm -f "$temp"' EXIT
    trap '[ -z "$curl_pid" ] || { kill "$curl_pid" 2>/dev/null || :; wait "$curl_pid" 2>/dev/null || :; }; rm -f "$temp"; exit 1' TERM INT HUP
    exec 6<"$temp" 7>"$temp"
    set -- get --site bilibili --keepalive --url "https://api.bilibili.com/$path" \
            --account "$bili_account" --state-dir "$state_dir" \
            --referer 'https://www.bilibili.com/' --origin 'https://www.bilibili.com' \
            --sec-site same-site --json-only --max-bytes 130048 \
            --connect-timeout 2 --max-time 4 "$@"
    # A chunked response can exceed old curl's limit. Keep the kernel cap
    # and let chrome-fetch enforce --max-bytes cleanly.
    trap '' XFSZ
    ulimit -f 256 || exit 1
    if [ "${public_background:-0}" = 1 ]; then
        # A superseded playlist must yield the network lock without waiting
        # for its background catalog response to time out.
        exec 8>&7
        chrome_fetch "$@" >&8 2>/dev/null &
        curl_pid=$!
        while kill -0 "$curl_pid" 2>/dev/null; do
            if ! public_network_allowed; then
                kill "$curl_pid" 2>/dev/null || :
                wait "$curl_pid" 2>/dev/null || :
                exit 5
            fi
            sleep .12
        done
        wait "$curl_pid" || rc=$?
        curl_pid=
    else
        chrome_fetch "$@" >&7 2>/dev/null || rc=$?
    fi
    if [ "$rc" != 0 ]; then
        [ -z "$parser_mode" ] || music_trace catalog-transport-failed
        exit 1
    fi
    if ! [ "$(wc -c </proc/self/fd/6)" -le 131072 ]; then
        [ -z "$parser_mode" ] || music_trace catalog-response-rejected
        exit 1
    fi
    if [ -n "$parser_mode" ]; then
        local prc=0 pout= now=
        pout=$(bili_parser "$parser_mode" "$requested" "$singer" <"$temp") || prc=$?
        if [ "$prc" = 12 ]; then
            : >"$state_dir/bili-expired" 2>/dev/null || :
            music_log "[警告] 哔哩哔哩登录已失效(-101)，需要重新扫码登录"
            music_trace catalog-response-rejected
            exit 12
        elif [ "$prc" = 13 ]; then
            now=$(date +%s 2>/dev/null || printf 0)
            if [ "$now" -gt 0 ]; then
                printf '%s\n' "$((now + 180))" >"$state_dir/bili-cooldown" 2>/dev/null || :
            fi
            music_log "[警告] B站接口触发风控冷却(v_voucher, 3分钟) 自动回退抖音"
            music_trace catalog-response-rejected
            exit 13
        elif [ "$prc" != 0 ]; then
            music_trace catalog-response-rejected
            exit 1
        fi
        # 1-HTTP multi-variant in-memory parse: if primary mode missed, re-parse the SAME JSON across
        # newline-separated "mode|title|singer" (or plain whole-title) alternates with 0 extra HTTP!
        if [ -z "$pout" ] && [ -n "${bili_alt_search_title:-}" ]; then
            local alt_spec alt_m alt_t alt_s
            while IFS= read -r alt_spec; do
                [ -n "$alt_spec" ] || continue
                case "$alt_spec" in
                    *'|'*'|'*)
                        alt_m=${alt_spec%%|*}; alt_t=${alt_spec#*|}; alt_s=${alt_t#*|}; alt_t=${alt_t%%|*};;
                    *)
                        alt_m=search; alt_t=$alt_spec; alt_s=;;
                esac
                [ -n "$alt_t" ] || continue
                pout=$(bili_parser "$alt_m" "$alt_t" "$alt_s" <"$temp" 2>/dev/null) || pout=
                [ -z "$pout" ] || break
            done <<BILI_ALT_EOF
$bili_alt_search_title
BILI_ALT_EOF
        fi
        rm -f "$state_dir/bili-expired" "$state_dir/bili-cooldown" 2>/dev/null || :
        if [ -n "$page_tail" ] && [ "$parser_mode" = story ] && [ -n "$pout" ]; then
            bili_parser story-cat 儿童故事 "" <"$temp" >"$page_tail" 2>/dev/null || :
        fi
        [ -z "$pout" ] || printf '%s\n' "$pout"
        exit 0
    fi
    cat <&6
)

bili_id() {
    [ "${#1}" = 12 ] || return 1
    case "$1" in *[!A-Za-z0-9]*) return 1;; BV*) return 0;; *) return 1;; esac
}

bili_search() {
    local mode="$1" query="$2" requested="$3" singer="$4" page="${5:-}"
    set -- --data-urlencode 'search_type=video' --data-urlencode "keyword=$query"
    [ -z "$page" ] || set -- "$@" --data-urlencode "page=$page" --data-urlencode order=click
    bili_api x/web-interface/wbi/search/type --parse-catalog "$mode" "$requested" "$singer" "$@"
}

bili_numeric_title() {
    case "$1" in
        *岁|*歲|*夜|*天|*年|*日|*月|*秒|*号|*號|*万字|*萬字) bili_parser --title-hanzi "$1";;
        *) return 1;;
    esac
}

# Kill a worker PID and its children + grandchildren (e.g. subshell -> bili_api -> curl)
# without spawning ps. Bounded single pass over /proc/[0-9]*/stat.
kill_pid_tree() {
    local root="$1" descendants
    case "$root" in ''|*[!0-9]*) return 0;; esac
    [ "$root" -gt 1 ] || return 0
    descendants=$(awk -v root="$root" '
        {
            p = FILENAME; sub(/^\/proc\//, "", p); sub(/\/stat$/, "", p)
            s = $0; sub(/^.*\) /, "", s)
            split(s, f, " ")
            pp[p] = f[2]
        }
        END {
            for (p in pp) if (pp[p] == root) { c1[p] = 1; print p }
            for (p in pp) if (pp[p] in c1 && !(p in c1) && p != root) print p
        }
    ' /proc/[0-9]*/stat 2>/dev/null) || descendants=
    if [ -n "$descendants" ]; then kill $descendants 2>/dev/null || :; fi
    kill "$root" 2>/dev/null || :
    sleep 0.05
    if [ -n "$descendants" ]; then kill -9 $descendants 2>/dev/null || :; fi
    kill -9 "$root" 2>/dev/null || :
}

public_kill_stray_preflight() {
    local scratch killed=0
    for scratch in "$state_dir"/pcm.????????; do
        [ -d "$scratch" ] || continue
        public_pcm_remove_path "$scratch" >/dev/null 2>&1 || :
        killed=1
    done
    [ "$killed" = 1 ]
}

public_kill_search_pool() {
    local dir="${1:-}" pid killed=0
    if [ -n "$dir" ] && [ -r "$dir/pids" ]; then
        while IFS= read -r pid; do
            [ -n "$pid" ] || continue
            if kill -0 "$pid" 2>/dev/null; then
                kill_pid_tree "$pid"
                killed=1
            fi
        done <"$dir/pids"
        rm -rf "$dir" 2>/dev/null || :
    fi
    if [ -r "$state_dir/active-search.pids" ]; then
        while IFS= read -r pid; do
            [ -n "$pid" ] || continue
            if kill -0 "$pid" 2>/dev/null; then
                kill_pid_tree "$pid"
                killed=1
            fi
        done <"$state_dir/active-search.pids"
        rm -f "$state_dir/active-search.pids"
    fi
    if public_kill_stray_preflight; then killed=1; fi
    [ "$killed" = 0 ] || music_log "资源回收 已停止未完成搜索/预检"
}

# Preempt & reclaim all stale background work (previous foreground search/preflight,
# parallel search pool, stray preflights, old queue builder, old refill worker,
# and memory-retry) BEFORE starting a new song pick.
# Keeps the currently audible PCM slot playing smoothly until the new song swaps in.
public_reclaim_old_tasks() {
    local old_req_pid="${1:-}" pid reclaimed=0 sdir
    if [ -n "$old_req_pid" ] && [ "$old_req_pid" != "$$" ]; then
        case "$old_req_pid" in
            ''|*[!0-9]*) ;;
            *)
                if [ "$old_req_pid" -gt 1 ] && kill -0 "$old_req_pid" 2>/dev/null; then
                    kill_pid_tree "$old_req_pid"
                    reclaimed=1
                fi;;
        esac
    fi
    if [ -r "$state_dir/active-search.pids" ]; then
        while IFS= read -r pid; do
            [ -n "$pid" ] || continue
            if kill -0 "$pid" 2>/dev/null; then
                kill_pid_tree "$pid"
                reclaimed=1
            fi
        done <"$state_dir/active-search.pids"
        rm -f "$state_dir/active-search.pids"
    fi
    for sdir in "$state_dir"/search.*; do
        [ -d "$sdir" ] || continue
        [ "$sdir" != "$state_dir/search.${public_request:-}" ] || continue
        if [ -r "$sdir/pids" ]; then
            while IFS= read -r pid; do
                [ -n "$pid" ] || continue
                if kill -0 "$pid" 2>/dev/null; then
                    kill_pid_tree "$pid"
                    reclaimed=1
                fi
            done <"$sdir/pids"
        fi
        rm -rf "$sdir" 2>/dev/null || :
    done
    if public_kill_stray_preflight; then reclaimed=1; fi
    if [ -f "$state_dir/memory-retry" ]; then
        rm -f "$state_dir/memory-retry" "$state_dir/memory-retry.new"
        ubus -t 1 call service delete '{"name":"lx06-bili-memory-retry"}' >/dev/null 2>&1 || :
        reclaimed=1
    fi
    if [ -r "$state_dir/build.pid" ]; then
        IFS= read -r pid <"$state_dir/build.pid" 2>/dev/null || pid=
        if [ -n "$pid" ] && kill -0 "$pid" 2>/dev/null; then
            kill_pid_tree "$pid"
            reclaimed=1
        fi
        rm -f "$state_dir/build.pid"
    fi
    if refill_running; then
        stop_refill
        reclaimed=1
    fi
    rm -f "$state_dir"/catalog.???????? "$state_dir"/catalog.????????.out \
        "$state_dir/skip" "$state_dir/skip.new" "$state_dir/skip-result" "$state_dir/skip-title"
    public_clear_prepared || :
    if [ -e "$state_dir/pending-slot" ]; then
        local pslot=
        { read -r pslot <"$state_dir/pending-slot"; } 2>/dev/null || pslot=
        case "$pslot" in
            a|b)
                local cur_slot=
                { read -r cur_slot <"$state_dir/public-slot"; } 2>/dev/null || cur_slot=
                if [ "$pslot" != "$cur_slot" ]; then public_clear_slot "$pslot" || :; fi;;
        esac
        public_clear_pending || :
        reclaimed=1
    fi
    [ "$reclaimed" = 0 ] || music_log "资源回收 已停止旧搜索/预检/歌单与下一首准备任务"
}

bili_sanitize_queue_row() {
    local url duration source title credit quality
    IFS="$tab" read -r url duration source title credit quality _ <<EOF
$1
EOF
    printf '%s\t%s\t%s\t%s\t%s\t%s\t\n' "$url" "$duration" "$source" "$title" "$credit" "$quality"
}

bili_sanitize_queue_rows() {
    awk -F '\t' 'NF >= 6 { print $1 "\t" $2 "\t" $3 "\t" $4 "\t" $5 "\t" $6 "\t" }'
}

bili_sanitize_page_rows() {
    local max_ms=480000
    [ "${scope:-}" != theme ] || max_ms=7200000
    awk -F '\t' -v max_ms="$max_ms" 'NF >= 6 && ($2 + 0) >= 100000 && ($2 + 0) <= max_ms { print $1 "\t" $2 "\t" $3 "\t" $4 "\t" $5 "\t" $6 "\t\t500000\t1" }'
}

bili_cache_cid_for_bv() {
    local bv="$1"
    [ -s "$bili_track_cache" ] && bili_id "$bv" || return 1
    awk -F '\t' -v bv="$bv" '
        NF == 7 && $4 == "bili" && index($5, bv ":") == 1 {
            c = substr($5, length(bv) + 2)
            if (c ~ /^[0-9]+$/) { print c; found = 1; exit }
        }
        END { exit !found }
    ' "$bili_track_cache"
}

bili_cache_lookup() {
    local singer="${1:-}" title="${2:-}"
    [ -s "$bili_track_cache" ] && [ -n "$title" ] || return 1
    bili_parser --cache-lookup "$bili_track_cache" "$singer" "$title"
}

bili_cache_artist_rows() (
    local singer="${1:-}" exclude_url="${2:-}" seed mode
    [ -s "$bili_track_cache" ] && [ -n "$singer" ] && [ "$singer" != - ] || return 1
    seed=$(music_random_seed) || seed=29
    mode=$(music_source_priority_mode 2>/dev/null || printf bili_first)
    LX06_CACHE_ART="$singer" LX06_CACHE_EX="$exclude_url" LX06_MODE="$mode" awk -F '\t' -v seed="$seed" '
        function shuf(arr, n, st,   i, j, tmp) {
            for (i = n; i > 1; i--) {
                st = (st * 48271) % 2147483647
                j = int(st / 2147483647 * i) + 1
                tmp = arr[i]; arr[i] = arr[j]; arr[j] = tmp
            }
            return st
        }
        NF == 7 && $3 == "studio" && $1 == ENVIRON["LX06_CACHE_ART"] && ($6 + 0) >= 100000 && ($6 + 0) <= 480000 {
            m = ENVIRON["LX06_MODE"]
            if ($4 == "bili" && $5 ~ /^BV[A-Za-z0-9]{10}(:[0-9]+)?$/) {
                if (m == "douyin_only") next
                bv = $5; sub(/:.*/, "", bv)
                url = "bilibili:" bv
                if (url == ENVIRON["LX06_CACHE_EX"]) next
                r = url "\t" $6 "\t哔哩哔哩\t" $2 "\t" $1 "\tfull\t\t500000\t1"
                if (m == "douyin_first") sec[++sn] = r; else pri[++pn] = r
            } else if ($4 == "douyin-aac" && $5 ~ /^[0-9]+$/) {
                if (m == "bili_only") next
                url = "douyin-aac:" $5
                if (url == ENVIRON["LX06_CACHE_EX"]) next
                r = url "\t" $6 "\t抖音\t" $2 "\t" $1 "\tfull\t\t500000\t1"
                if (m == "douyin_first" || m == "douyin_only") pri[++pn] = r; else sec[++sn] = r
            }
        }
        END {
            if (pn + sn < 1) exit 1
            st = seed + 1
            st = shuf(pri, pn, st)
            st = shuf(sec, sn, st)
            out = 0
            for (i = 1; i <= pn && out < 16; i++) { print pri[i]; out++ }
            for (i = 1; i <= sn && out < 16; i++) { print sec[i]; out++ }
        }
    ' "$bili_track_cache"
)

bili_cache_random_rows() (
    [ -s "$bili_track_cache" ] || return 1
    local seed recent_urls= index cur_row
    seed=$(music_random_seed) || seed=17
    if [ -f "$state_dir/last-mixed-pick" ] && [ ! -L "$state_dir/last-mixed-pick" ]; then
        recent_urls=$(head -n 16 "$state_dir/last-mixed-pick" | cut -f1 | tr '\n' ' ')
    fi
    if { read -r _ _ index _ <"$state_dir/current"; } 2>/dev/null; then
        case "$index" in [1-9]|[1-9][0-9]|100)
            cur_row=$(sed -n "${index}p" "$state_dir/public-queue" 2>/dev/null) || cur_row=
            [ -z "$cur_row" ] || recent_urls="$recent_urls $(printf '%s\n' "$cur_row" | cut -f1)"
        ;; esac
    fi
    local mode
    mode=$(music_source_priority_mode 2>/dev/null || printf bili_first)
    LX06_MODE="$mode" LX06_RECENT_URLS=" $recent_urls " awk -F '\t' -v seed="$seed" '
        function push_row(prov, row, url) {
            if (index(ENVIRON["LX06_RECENT_URLS"], " " url " ") > 0) {
                if (prov == "pri") pdep[++pdn] = row; else sdep[++sdn] = row
            } else {
                if (prov == "pri") pri[++pn] = row; else sec[++sn] = row
            }
        }
        function shuf(arr, n, st,   i, j, tmp) {
            for (i = n; i > 1; i--) {
                st = (st * 48271) % 2147483647
                j = int(st / 2147483647 * i) + 1
                tmp = arr[i]; arr[i] = arr[j]; arr[j] = tmp
            }
            return st
        }
        NF == 7 && $3 == "studio" && ($6 + 0) >= 100000 {
            m = ENVIRON["LX06_MODE"]
            if ($4 == "bili" && $5 ~ /^BV[A-Za-z0-9]{10}(:[0-9]+)?$/) {
                if (m == "douyin_only") next
                bv = $5; sub(/:.*/, "", bv)
                cid = ""; if (index($5, ":") > 0) { cid = $5; sub(/^[^:]*:/, "", cid) }
                url = "bilibili:" bv
                row = url "\t" $6 "\t哔哩哔哩\t" $2 "\t" ($1 != "" ? $1 : "-") "\tfull\t" cid
                push_row((m == "douyin_first") ? "sec" : "pri", row, url)
            } else if ($4 == "douyin-aac" && $5 ~ /^[0-9]+$/) {
                if (m == "bili_only") next
                url = "douyin-aac:" $5
                row = url "\t" $6 "\t抖音\t" $2 "\t" ($1 != "" ? $1 : "-") "\tfull\t0"
                push_row((m == "douyin_first" || m == "douyin_only") ? "pri" : "sec", row, url)
            }
        }
        END {
            if (pn + sn + pdn + sdn < 1) exit 1
            st = seed + 1
            st = shuf(pri, pn, st)
            st = shuf(sec, sn, st)
            out = 0
            for (i = 1; i <= pn && out < 16; i++) { print pri[i]; out++ }
            for (i = 1; i <= sn && out < 16; i++) { print sec[i]; out++ }
            for (i = 1; i <= pdn && out < 16; i++) { print pdep[i]; out++ }
            for (i = 1; i <= sdn && out < 16; i++) { print sdep[i]; out++ }
        }
    ' "$bili_track_cache"
)

bili_cache_save() (
    local row="$1" cid="${2:-}" url duration source title credit quality bv saved_bv saved_cid tmp existing=0
    IFS="$tab" read -r url duration source title credit quality _ <<EOF
$row
EOF
    if [ "$quality" = full ] && [ "$source" = 抖音 ]; then douyin_cache_save "$row"; return 0; fi
    [ "$(cat "$state_dir/owner" 2>/dev/null || :)" != music ] || return 0
    [ "$quality" = full ] && [ "$source" = 哔哩哔哩 ] || return 0
    bv=${url#bilibili:}
    bili_id "$bv" || return 0
    [ -n "$title" ] || return 0
    [ -n "$credit" ] || credit=-
    case "$title:$credit" in *"$tab"*|*"$newline"*) return 0;; esac
    case "$title" in *盘点*|*天花板*|*哪一首*|*哪首*|*推荐一部*|*十首*|*前十*|*回顾*|*解说*|*分解动作*|*慢动作*|*简单的版本*|*简单版本*|*教大家*|*跟跳*) return 0;; esac
    if [ "${scope:-}" != theme ]; then
        case "$title" in *串烧*|*合集*|*合辑*|*专场*|*歌单*) return 0;; esac
    fi
    case "$duration" in ''|*[!0-9]*|????????*) return 0;; esac
    local cache_kind=story min_ms=45000 max_ms=900000
    if [ "${scope:-}" = theme ] && [ -n "${selection:-}" ]; then
        cache_kind="cat:${selection}"
        max_ms=7200000
        [ "${selection}" != 儿歌 ] || min_ms=45000
    elif [ "${scope:-}" = album ] && [ -n "${music_album:-${selection:-}}" ]; then
        cache_kind=album
        title=${music_album:-$selection}
        [ -z "${artist:-}" ] || credit=$artist
    fi
    [ "$duration" -ge "$min_ms" ] && [ "$duration" -le "$max_ms" ] || return 0
    if [ -z "$cid" ] && [ -r "$state_dir/last-resolved-cid" ]; then
        { read -r saved_bv saved_cid <"$state_dir/last-resolved-cid"; } 2>/dev/null || :
        if [ "$saved_bv" = "$bv" ]; then cid=$saved_cid; fi
    fi
    case "$cid" in ''|*[!0-9]*) cid=;; esac
    umask 077
    mkdir -p "$bili_track_cache_dir" 2>/dev/null || return 0
    exec 6>"$bili_track_cache_dir/.cache.lock" || return 0
    flock -x 6 || return 0
    local entry_id="$bv${cid:+:$cid}"
    if [ -r "$bili_track_cache" ] &&
       TRACK_ART="$credit" TRACK_TIT="$title" TRACK_KIND="$cache_kind" TRACK_BV="$bv" TRACK_EID="$entry_id" awk -F '\t' '
           NF==7 && $1==ENVIRON["TRACK_ART"] && $2==ENVIRON["TRACK_TIT"] && $3==ENVIRON["TRACK_KIND"] && $4=="bili" &&
           ($5==ENVIRON["TRACK_EID"] || (ENVIRON["TRACK_EID"]==ENVIRON["TRACK_BV"] && index($5, ENVIRON["TRACK_BV"])==1)) { found=1; exit }
           END { exit !found }
       ' "$bili_track_cache"; then
        return 0
    fi
    tmp=$(mktemp "$bili_track_cache_dir/.bili-cache.XXXXXX") || return 0
    trap 'rm -f "$tmp"' EXIT
    if [ -r "$bili_track_cache" ]; then
        TRACK_ART="$credit" TRACK_TIT="$title" TRACK_KIND="$cache_kind" TRACK_BV="$bv" awk -F '\t' '
            NF==7 && $1==ENVIRON["TRACK_ART"] && $2==ENVIRON["TRACK_TIT"] && $3==ENVIRON["TRACK_KIND"] && $4=="bili" && index($5, ENVIRON["TRACK_BV"])==1 { next }
            { print }
        ' "$bili_track_cache" >"$tmp" || return 0
    fi
    printf '%s\t%s\t%s\tbili\t%s\t%s\t1\n' "$credit" "$title" "$cache_kind" "$entry_id" "$duration" >>"$tmp" || return 0
    if [ "$(wc -c <"$tmp")" -le 2097152 ]; then
        mv -f "$tmp" "$bili_track_cache" || return 0
        trap - EXIT
        music_log "缓存更新 类型=故事 来源=哔哩哔哩 分类=$cache_kind 歌手=$credit 故事=$title ID=$entry_id"
    fi
)

bili_number_variants() {
    bili_parser --number-variants "$1" 2>/dev/null || printf '%s\n' "$1"
}

# Print filtered numeral variants one per line (up to 3) for single-query space joining
# and 1-HTTP multi-title in-memory parsing:
#   - Keeps original + natural Arabic/lowercase Chinese forms (e.g. 1000年以后 + 一千年以后, 1001夜 + 一千零一夜)
#   - For *岁/*歲 titles also keeps full uppercase form (e.g. 17岁 + 十七岁 + 拾柒岁)
#   - Skips bare uppercase (拾柒) and unrelated financial uppercase (壹仟年以后)
music_numeral_variants_clean() {
    local title="$1" variants v seen='|' allow_upper=0 cnt=0
    case "$title" in *岁|*歲) allow_upper=1;; esac
    variants=$(bili_number_variants "$title")
    [ -n "$variants" ] || { printf '%s\n' "$title"; return 0; }
    while IFS= read -r v; do
        [ -n "$v" ] || continue
        case "$v" in
            *壹*|*贰*|*貳*|*叁*|*參*|*肆*|*伍*|*陆*|*陸*|*柒*|*捌*|*玖*|*拾*|*佰*|*仟*)
                [ "$allow_upper" = 1 ] || continue
                case "$v" in *岁|*歲) ;; *) continue;; esac;;
        esac
        case "$seen" in *"|$v|"*) continue;; esac
        seen="${seen}${v}|"
        printf '%s\n' "$v"
        cnt=$((cnt + 1))
        [ "$cnt" -lt 3 ] || break
    done <<EOF
$variants
EOF
    [ "$cnt" -gt 0 ] || printf '%s\n' "$title"
}



music_de_to_space() {
    printf '%s' "$1" | sed -e 's/的/ /g' -e 's/  */ /g' -e 's/^ //' -e 's/ $//'
}

# Group numeral spellings at their original word position, then emit each
# search term once. Full, unsplit titles remain available to the parsers.
music_title_terms() {
    printf '%s\n' "$1" | awk '
        {
            gsub(/的/, " ")
            for (i=1; i<=NF; i++) word[i, NR]=$i
            if (NF>width) width=NF
        }
        END {
            for (i=1; i<=width; i++) {
                for (j=1; j<=NR; j++) {
                    term=word[i,j]
                    if (term!="" && !seen[term]++ && count<12) {
                        printf "%s%s", count ? " " : "", term
                        count++
                    }
                }
            }
            print ""
        }'
}

music_with_full_suffix() {
    case "$1" in
        *完整版*) printf '%s\n' "$1";;
        *) printf '%s 完整版\n' "$1";;
    esac
}

# Append unique space-separated tokens from $2 onto $1 (max 12 tokens) for single-HTTP combined queries.
music_append_unique_tokens() {
    local base="$1" extra="$2" out="$1" tok cnt=0
    for tok in $out; do cnt=$((cnt + 1)); done
    for tok in $extra; do
        [ -n "$tok" ] || continue
        case " $out " in
            *" $tok "*) continue;;
        esac
        [ "$cnt" -lt 12 ] || break
        out=${out:+$out }$tok
        cnt=$((cnt + 1))
    done
    printf '%s\n' "$out"
}

# Return 0 only if playing $1 requires ZERO online search requests.
music_row_has_zero_search_play() {
    local url="${1%%"$tab"*}" id u_saved tmp_u
    case "$url" in
        bilibili:BV*) return 0;;
        douyin-aac:[0-9]*)
            id=${url#douyin-aac:}
            if [ -s "$state_dir/dy-aac-$id" ] && [ ! -L "$state_dir/dy-aac-$id" ] &&
               douyin_helper url-fresh "$state_dir/dy-aac-$id" 43200 >/dev/null 2>&1; then
                return 0
            fi
            if [ -s "$dy_url_store" ] && [ ! -L "$dy_url_store" ]; then
                u_saved=$(awk -F '\t' -v id="$id" '$1==id { print $2; if ($3!="") print $3; if ($4!="") print $4; exit }' "$dy_url_store" 2>/dev/null)
                if [ -n "$u_saved" ]; then
                    mkdir -m 700 -p "$state_dir" 2>/dev/null || :
                    tmp_u="$state_dir/dy-aac-$id"
                    printf '%s\n' "$u_saved" >"$tmp_u" 2>/dev/null || return 1
                    if douyin_helper url-fresh "$tmp_u" 0 >/dev/null 2>&1; then
                        return 0
                    fi
                    rm -f "$tmp_u" 2>/dev/null || :
                fi
            fi
            return 1;;
        *) return 1;;
    esac
}

# Pull verified zero-search unplayed local stories (Bilibili cached tracks + fresh-URL Douyin tracks).
story_cache_zero_search_unplayed() (
    local cat_name="${1:-儿童故事}" mode="${2:-douyin_first}" raw= row out= cnt=0
    raw=$(story_cache_category_unplayed "$cat_name" "$mode" 2>/dev/null) || raw=
    [ -n "$raw" ] || return 1
    while IFS= read -r row; do
        [ -n "$row" ] || continue
        if music_row_has_zero_search_play "$row"; then
            out=${out:+$out$newline}$row
            cnt=$((cnt + 1))
            [ "$cnt" -lt 12 ] || break
        fi
    done <<ZERO_STORY_EOF
$raw
ZERO_STORY_EOF
    [ -n "$out" ] || return 1
    printf '%s\n' "$out"
)

music_category_bucket_count() {
    case "$1" in
        儿歌) printf '%s\n' 12;;
        热门歌曲) printf '%s\n' 8;;
        *) printf '%s\n' 4;;
    esac
}

music_category_query() {
    local label="$1" bucket="$2" src="${3:-bili}"
    if [ "$src" = douyin ]; then
        case "$label:$bucket" in
            儿歌:0) printf '%s\n' '#儿歌'; return 0;;
            儿歌:1) printf '%s\n' '#经典儿歌'; return 0;;
            儿歌:2) printf '%s\n' '#宝宝儿歌'; return 0;;
            儿歌:3) printf '%s\n' '#儿童歌曲'; return 0;;
            儿歌:4) printf '%s\n' '#童谣'; return 0;;
            儿歌:5) printf '%s\n' '#宝宝巴士儿歌'; return 0;;
            儿歌:6) printf '%s\n' '#贝瓦儿歌'; return 0;;
            儿歌:7) printf '%s\n' '#儿歌 虫儿飞'; return 0;;
            儿歌:8) printf '%s\n' '#儿歌 小星星'; return 0;;
            儿歌:9) printf '%s\n' '#儿歌 听我说谢谢你'; return 0;;
            儿歌:10) printf '%s\n' '#儿歌 两只老虎'; return 0;;
            儿歌:11) printf '%s\n' '#儿歌 葫芦娃'; return 0;;
            流行歌曲:0) printf '%s\n' '#流行歌曲'; return 0;;
            流行歌曲:1) printf '%s\n' '#华语流行'; return 0;;
            流行歌曲:2) printf '%s\n' '#流行金曲'; return 0;;
            流行歌曲:3) printf '%s\n' '#好听的流行歌'; return 0;;
            粤语歌曲:0) printf '%s\n' '#粤语歌'; return 0;;
            粤语歌曲:1) printf '%s\n' '#粤语经典'; return 0;;
            粤语歌曲:2) printf '%s\n' '#港乐'; return 0;;
            粤语歌曲:3) printf '%s\n' '#粤语金曲'; return 0;;
            影视歌曲:0) printf '%s\n' '#影视金曲'; return 0;;
            影视歌曲:1) printf '%s\n' '#电视剧主题曲'; return 0;;
            影视歌曲:2) printf '%s\n' '#电影主题曲'; return 0;;
            影视歌曲:3) printf '%s\n' '#影视原声'; return 0;;
            经典老歌:0) printf '%s\n' '#经典老歌'; return 0;;
            经典老歌:1) printf '%s\n' '#怀旧老歌'; return 0;;
            经典老歌:2) printf '%s\n' '#8090经典老歌'; return 0;;
            经典老歌:3) printf '%s\n' '#港台老歌'; return 0;;
            摇滚乐:0) printf '%s\n' '#摇滚乐'; return 0;;
            摇滚乐:1) printf '%s\n' '#华语摇滚'; return 0;;
            摇滚乐:2) printf '%s\n' '#经典摇滚'; return 0;;
            摇滚乐:3) printf '%s\n' '#摇滚歌曲'; return 0;;
            轻音乐:0) printf '%s\n' '#轻音乐'; return 0;;
            轻音乐:1) printf '%s\n' '#纯音乐'; return 0;;
            轻音乐:2) printf '%s\n' '#钢琴曲'; return 0;;
            轻音乐:3) printf '%s\n' '#助眠音乐'; return 0;;
            民谣:0) printf '%s\n' '#民谣'; return 0;;
            民谣:1) printf '%s\n' '#华语民谣'; return 0;;
            民谣:2) printf '%s\n' '#校园民谣'; return 0;;
            民谣:3) printf '%s\n' '#吉他民谣'; return 0;;
            古风歌曲:0) printf '%s\n' '#古风歌曲'; return 0;;
            古风歌曲:1) printf '%s\n' '#国风音乐'; return 0;;
            古风歌曲:2) printf '%s\n' '#中国风歌曲'; return 0;;
            古风歌曲:3) printf '%s\n' '#古风戏腔'; return 0;;
            英文歌曲:0) printf '%s\n' '#英文歌'; return 0;;
            英文歌曲:1) printf '%s\n' '#欧美金曲'; return 0;;
            英文歌曲:2) printf '%s\n' '#经典英文歌'; return 0;;
            英文歌曲:3) printf '%s\n' '#欧美流行'; return 0;;
            说唱:0) printf '%s\n' '#中文说唱'; return 0;;
            说唱:1) printf '%s\n' '#说唱歌曲'; return 0;;
            说唱:2) printf '%s\n' '#华语嘻哈'; return 0;;
            说唱:3) printf '%s\n' '#中文Rap'; return 0;;
            DJ舞曲:0) printf '%s\n' '#DJ舞曲'; return 0;;
            DJ舞曲:1) printf '%s\n' '#劲爆DJ'; return 0;;
            DJ舞曲:2) printf '%s\n' '#电音舞曲'; return 0;;
            DJ舞曲:3) printf '%s\n' '#高燃嗨歌'; return 0;;
            爵士乐:0) printf '%s\n' '#爵士乐'; return 0;;
            爵士乐:1) printf '%s\n' '#爵士音乐'; return 0;;
            爵士乐:2) printf '%s\n' '#咖啡厅音乐'; return 0;;
            爵士乐:3) printf '%s\n' '#蓝调爵士'; return 0;;
            伤感情歌:0) printf '%s\n' '#伤感情歌'; return 0;;
            伤感情歌:1) printf '%s\n' '#伤感歌曲'; return 0;;
            伤感情歌:2) printf '%s\n' '#抒情情歌'; return 0;;
            伤感情歌:3) printf '%s\n' '#催泪情歌'; return 0;;
            治愈励志:0) printf '%s\n' '#治愈系音乐'; return 0;;
            治愈励志:1) printf '%s\n' '#励志歌曲'; return 0;;
            治愈励志:2) printf '%s\n' '#温暖歌曲'; return 0;;
            治愈励志:3) printf '%s\n' '#正能量歌曲'; return 0;;
            广场舞:0) printf '%s\n' '#广场舞歌曲'; return 0;;
            广场舞:1) printf '%s\n' '#草原歌曲'; return 0;;
            广场舞:2) printf '%s\n' '#凤凰传奇'; return 0;;
            广场舞:3) printf '%s\n' '#热门广场舞'; return 0;;
            红歌民歌:0) printf '%s\n' '#红歌'; return 0;;
            红歌民歌:1) printf '%s\n' '#经典民歌'; return 0;;
            红歌民歌:2) printf '%s\n' '#爱国歌曲'; return 0;;
            红歌民歌:3) printf '%s\n' '#红色经典'; return 0;;
            热门歌曲:0) printf '%s\n' '#抖音热歌'; return 0;;
            热门歌曲:1) printf '%s\n' '#热门歌曲'; return 0;;
            热门歌曲:2) printf '%s\n' '#热歌榜'; return 0;;
            热门歌曲:3) printf '%s\n' '#华语热歌'; return 0;;
            热门歌曲:4) printf '%s\n' '#KTV必点金曲'; return 0;;
            热门歌曲:5) printf '%s\n' '#新歌推荐'; return 0;;
            热门歌曲:6) printf '%s\n' '#爆火神曲'; return 0;;
            热门歌曲:7) printf '%s\n' '#流行热歌'; return 0;;
            车载音乐:0) printf '%s\n' '#车载音乐'; return 0;;
            车载音乐:1) printf '%s\n' '#开车听的歌'; return 0;;
            车载音乐:2) printf '%s\n' '#车载金曲'; return 0;;
            车载音乐:3) printf '%s\n' '#动感车载'; return 0;;
            运动健身:0) printf '%s\n' '#运动歌曲'; return 0;;
            运动健身:1) printf '%s\n' '#运动音乐'; return 0;;
            运动健身:2) printf '%s\n' '#健身音乐'; return 0;;
            运动健身:3) printf '%s\n' '#跑步音乐'; return 0;;
            欢快轻松:0) printf '%s\n' '#欢快音乐'; return 0;;
            欢快轻松:1) printf '%s\n' '#甜歌'; return 0;;
            欢快轻松:2) printf '%s\n' '#轻松音乐'; return 0;;
            欢快轻松:3) printf '%s\n' '#学习背景音乐'; return 0;;
            日韩歌曲:0) printf '%s\n' '#日语歌'; return 0;;
            日韩歌曲:1) printf '%s\n' '#动漫歌曲'; return 0;;
            日韩歌曲:2) printf '%s\n' '#韩语歌'; return 0;;
            日韩歌曲:3) printf '%s\n' '#日韩金曲'; return 0;;
            闽南语:0) printf '%s\n' '#闽南语歌曲'; return 0;;
            闽南语:1) printf '%s\n' '#台语金曲'; return 0;;
            闽南语:2) printf '%s\n' '#闽南语老歌'; return 0;;
            闽南语:3) printf '%s\n' '#经典闽南语'; return 0;;
            戏曲:0) printf '%s\n' '#黄梅戏'; return 0;;
            戏曲:1) printf '%s\n' '#京剧'; return 0;;
            戏曲:2) printf '%s\n' '#越剧'; return 0;;
            戏曲:3) printf '%s\n' '#经典戏曲'; return 0;;
        esac
    fi
    if [ "$label" = 儿歌 ] && [ "$src" = bili ]; then
        case "$bucket" in
            0) printf '%s\n' '儿歌 两只老虎 单曲 MV'; return 0;;
            1) printf '%s\n' '儿歌 小星星 单曲 MV'; return 0;;
            2) printf '%s\n' '儿歌 虫儿飞 单曲 原版'; return 0;;
            3) printf '%s\n' '儿歌 蜗牛与黄鹂鸟 单曲'; return 0;;
            4) printf '%s\n' '儿歌 听我说谢谢你 单曲'; return 0;;
            5) printf '%s\n' '儿歌 采蘑菇的小姑娘 单曲'; return 0;;
            6) printf '%s\n' '儿歌 娃哈哈 单曲'; return 0;;
            7) printf '%s\n' '儿歌 拔萝卜 单曲'; return 0;;
            8) printf '%s\n' '儿歌 小兔子乖乖 单曲'; return 0;;
            9) printf '%s\n' '葫芦娃 主题曲 儿歌 单曲'; return 0;;
            10) printf '%s\n' '黑猫警长 主题曲 儿歌 单曲'; return 0;;
            11) printf '%s\n' '宝宝巴士 儿歌 单曲'; return 0;;
        esac
    fi
    case "$label:$bucket" in
        儿歌:0) printf '%s\n' '儿歌 两只老虎 小星星 完整版';;
        儿歌:1) printf '%s\n' '儿歌 数鸭子 拔萝卜 完整版';;
        儿歌:2) printf '%s\n' '儿歌 小兔子乖乖 虫儿飞 完整版';;
        儿歌:3) printf '%s\n' '儿歌 找朋友 粉刷匠 完整版';;
        儿歌:4) printf '%s\n' '儿歌 葫芦娃 黑猫警长 完整版';;
        儿歌:5) printf '%s\n' '儿歌 小燕子 小红帽 完整版';;
        儿歌:6) printf '%s\n' '儿歌 卖报歌 小毛驴 完整版';;
        儿歌:7) printf '%s\n' '儿歌 蓝精灵 蜗牛与黄鹂鸟 完整版';;
        儿歌:8) printf '%s\n' '儿歌 听我说谢谢你 花园种花 完整版';;
        儿歌:9) printf '%s\n' '儿歌 采蘑菇的小姑娘 捉泥鳅 完整版';;
        儿歌:10) printf '%s\n' '儿歌 娃哈哈 上学歌 完整版';;
        儿歌:11) printf '%s\n' '宝宝巴士 贝瓦儿歌 经典儿歌';;
        流行歌曲:0) printf '%s\n' '华语流行歌曲 官方MV 周杰伦 林俊杰';;
        流行歌曲:1) printf '%s\n' '华语流行金曲 原版单曲 邓紫棋 薛之谦';;
        流行歌曲:2) printf '%s\n' '华语热门歌曲 官方MV 毛不易 周深';;
        流行歌曲:3) printf '%s\n' '华语流行歌曲 官方MV 陈奕迅 李荣浩';;
        粤语歌曲:0) printf '%s\n' '#粤语歌 官方MV';;
        粤语歌曲:1) printf '%s\n' '#粤语经典 原版歌曲';;
        粤语歌曲:2) printf '%s\n' '经典港乐 粤语歌曲';;
        粤语歌曲:3) printf '%s\n' '#粤语金曲 完整版';;
        影视歌曲:0) printf '%s\n' '经典影视金曲 主题曲';;
        影视歌曲:1) printf '%s\n' '电视剧主题曲 经典原声';;
        影视歌曲:2) printf '%s\n' '电影主题曲 影视插曲';;
        影视歌曲:3) printf '%s\n' '国漫经典歌曲 影视原声OST';;
        经典老歌:0) printf '%s\n' '华语经典老歌 官方MV';;
        经典老歌:1) printf '%s\n' '怀旧经典金曲 原版';;
        经典老歌:2) printf '%s\n' '80后90后经典老歌 完整版';;
        经典老歌:3) printf '%s\n' '港台经典老歌 官方MV';;
        摇滚乐:0) printf '%s\n' '华语摇滚 官方MV Beyond 许巍';;
        摇滚乐:1) printf '%s\n' '经典摇滚歌曲 原版 伍佰 汪峰';;
        摇滚乐:2) printf '%s\n' '中国摇滚乐队 官方MV 五月天 逃跑计划';;
        摇滚乐:3) printf '%s\n' '华语摇滚金曲 完整版 痛仰 新裤子';;
        轻音乐:0) printf '%s\n' '治愈轻音乐 纯音乐 班得瑞';;
        轻音乐:1) printf '%s\n' '经典钢琴曲 舒缓纯音乐 久石让';;
        轻音乐:2) printf '%s\n' '助眠轻音乐 放松纯音乐 神秘园';;
        轻音乐:3) printf '%s\n' '古筝纯音乐 经典轻音乐 单曲';;
        民谣:0) printf '%s\n' '华语民谣歌曲 官方MV 赵雷 陈粒';;
        民谣:1) printf '%s\n' '校园民谣 经典单曲 朴树 老狼';;
        民谣:2) printf '%s\n' '好听的民谣歌曲 原版 房东的猫 毛不易';;
        民谣:3) printf '%s\n' '华语吉他民谣 完整版 鹿先森 宋冬野';;
        古风歌曲:0) printf '%s\n' '经典古风歌曲 国风音乐';;
        古风歌曲:1) printf '%s\n' '中国风歌曲 古风金曲';;
        古风歌曲:2) printf '%s\n' '古风戏腔歌曲 完整版';;
        古风歌曲:3) printf '%s\n' '国风热门歌曲 原版';;
        英文歌曲:0) printf '%s\n' '经典英文歌曲 欧美金曲';;
        英文歌曲:1) printf '%s\n' '欧美流行歌曲 Official';;
        英文歌曲:2) printf '%s\n' '好听的英文歌 完整版';;
        英文歌曲:3) printf '%s\n' '欧美热门金曲 英文歌';;
        说唱:0) printf '%s\n' '中文说唱 经典说唱歌曲';;
        说唱:1) printf '%s\n' '华语嘻哈 说唱金曲';;
        说唱:2) printf '%s\n' '好听的说唱歌曲 完整版';;
        说唱:3) printf '%s\n' '中文Rap 热门说唱';;
        DJ舞曲:0) printf '%s\n' '劲爆嗨歌 高燃热血歌曲';;
        DJ舞曲:1) printf '%s\n' '车载动感音乐 DJ舞曲';;
        DJ舞曲:2) printf '%s\n' '电音舞曲 动感嗨歌';;
        DJ舞曲:3) printf '%s\n' '高燃电音 劲爆舞曲';;
        爵士乐:0) printf '%s\n' '经典爵士乐 爵士音乐';;
        爵士乐:1) printf '%s\n' '咖啡厅爵士 轻松爵士乐';;
        爵士乐:2) printf '%s\n' '萨克斯爵士 蓝调布鲁斯';;
        爵士乐:3) printf '%s\n' 'R&B爵士 舒缓音乐';;
        伤感情歌:0) printf '%s\n' '经典伤感情歌 完整版';;
        伤感情歌:1) printf '%s\n' '华语抒情情歌 伤感歌曲';;
        伤感情歌:2) printf '%s\n' '催泪伤感歌曲 原版';;
        伤感情歌:3) printf '%s\n' '温柔情歌 经典抒情';;
        治愈励志:0) printf '%s\n' '治愈系歌曲 温暖歌曲';;
        治愈励志:1) printf '%s\n' '经典励志歌曲 正能量';;
        治愈励志:2) printf '%s\n' '阳光青春 励志金曲';;
        治愈励志:3) printf '%s\n' '温暖治愈 华语歌曲';;
        广场舞:0) printf '%s\n' '经典广场舞歌曲 完整版';;
        广场舞:1) printf '%s\n' '草原经典歌曲 广场舞';;
        广场舞:2) printf '%s\n' '凤凰传奇 广场舞金曲';;
        广场舞:3) printf '%s\n' '热门广场舞 民族舞曲';;
        红歌民歌:0) printf '%s\n' '经典红歌 爱国歌曲';;
        红歌民歌:1) printf '%s\n' '经典民歌 民族歌曲';;
        红歌民歌:2) printf '%s\n' '红色经典歌曲 完整版';;
        红歌民歌:3) printf '%s\n' '经典军歌 民歌金曲';;
        热门歌曲:0) printf '%s\n' '华语热门歌曲 官方MV 完整版';;
        热门歌曲:1) printf '%s\n' '抖音热门歌曲 爆火神曲 原版';;
        热门歌曲:2) printf '%s\n' '最新华语热门金曲 官方MV';;
        热门歌曲:3) printf '%s\n' '全网爆火网络热歌 完整版';;
        热门歌曲:4) printf '%s\n' 'KTV必点华语金曲 官方MV';;
        热门歌曲:5) printf '%s\n' '华语热歌榜 流行金曲 原版';;
        热门歌曲:6) printf '%s\n' '热门华语单曲 周杰伦 林俊杰 邓紫棋';;
        热门歌曲:7) printf '%s\n' '热门华语单曲 陈奕迅 薛之谦 毛不易 周深';;
        车载音乐:0) printf '%s\n' '车载音乐 华语动感歌曲 完整版';;
        车载音乐:1) printf '%s\n' '开车听的歌 经典车载金曲';;
        车载音乐:2) printf '%s\n' '自驾游公路音乐 动感流行';;
        车载音乐:3) printf '%s\n' '车载劲爆金曲 高品质单曲';;
        运动健身:0) printf '%s\n' '#运动歌曲 完整版';;
        运动健身:1) printf '%s\n' '#健身音乐 单曲';;
        运动健身:2) printf '%s\n' '#跑步音乐 高燃单曲';;
        运动健身:3) printf '%s\n' '运动健身歌曲 燃脂战歌';;
        欢快轻松:0) printf '%s\n' '欢快轻松歌曲 甜蜜情歌 完整版';;
        欢快轻松:1) printf '%s\n' '开心快乐的歌 轻快华语流行';;
        欢快轻松:2) printf '%s\n' '浪漫告白甜歌 温柔轻快单曲';;
        欢快轻松:3) printf '%s\n' '学习工作背景音乐 轻松惬意歌曲';;
        日韩歌曲:0) printf '%s\n' '经典日文歌曲 日语金曲 官方MV';;
        日韩歌曲:1) printf '%s\n' '动漫经典主题曲 日语歌曲 完整版';;
        日韩歌曲:2) printf '%s\n' '热门韩语歌曲 KPOP 官方MV';;
        日韩歌曲:3) printf '%s\n' '经典韩剧OST 韩国热门歌曲';;
        闽南语:0) printf '%s\n' '经典闽南语歌曲 爱拼才会赢 完整版';;
        闽南语:1) printf '%s\n' '热门台语金曲 浪子回头 茄子蛋';;
        闽南语:2) printf '%s\n' '闽南语老歌 世界第一等 伍佰';;
        闽南语:3) printf '%s\n' '经典台湾闽南语歌曲 完整版';;
        戏曲:0) printf '%s\n' '#黄梅戏 完整版';;
        戏曲:1) printf '%s\n' '#京剧 名段唱段';;
        戏曲:2) printf '%s\n' '#越剧 名段戏曲';;
        戏曲:3) printf '%s\n' '#豫剧 经典戏曲';;
        *)
            case "$label" in
                *主题曲|*插曲)
                    printf '%s\n' "$(printf '%s' "$label" | sed -e 's/^电视剧//' -e 's/^电影//' -e 's/的主题曲$/ 主题曲/' -e 's/的插曲$/ 插曲/')";;
                *)
                    printf '%s\n' "$label 完整版";;
            esac;;
    esac
}

music_cache_category_rows() (
    local category="$1" mode="${2:-bili_only}" seed recent_urls= index cur_row
    [ -s "$bili_track_cache" ] && [ -n "$category" ] || return 1
    seed=$(music_random_seed 2>/dev/null) || seed=23
    if [ -f "$state_dir/last-mixed-pick" ] && [ ! -L "$state_dir/last-mixed-pick" ]; then
        recent_urls=$(head -n 16 "$state_dir/last-mixed-pick" | cut -f1 | tr '\n' ' ')
    fi
    if { read -r _ _ index _ <"$state_dir/current"; } 2>/dev/null; then
        case "$index" in [1-9]|[1-9][0-9]|100)
            cur_row=$(sed -n "${index}p" "$state_dir/public-queue" 2>/dev/null) || cur_row=
            [ -z "$cur_row" ] || recent_urls="$recent_urls $(printf '%s\n' "$cur_row" | cut -f1)"
        ;; esac
    fi
    LX06_CAT="cat:$category" LX06_MODE="$mode" LX06_RECENT_URLS=" $recent_urls " awk -F '\t' -v seed="$seed" '
        function push_row(prov, row, url) {
            if (index(ENVIRON["LX06_RECENT_URLS"], " " url " ") > 0) {
                if (prov == "pri") pdep[++pdn] = row; else sdep[++sdn] = row
            } else {
                if (prov == "pri") pri[++pn] = row; else sec[++sn] = row
            }
        }
        function shuf(arr, n, st,   i, j, tmp) {
            for (i = n; i > 1; i--) {
                st = (st * 48271) % 2147483647
                j = int(st / 2147483647 * i) + 1
                tmp = arr[i]; arr[i] = arr[j]; arr[j] = tmp
            }
            return st
        }
        NF == 7 && $3 == ENVIRON["LX06_CAT"] && ($6 + 0) >= 45000 {
            m = ENVIRON["LX06_MODE"]
            if ($4 == "bili" && $5 ~ /^BV[A-Za-z0-9]{10}(:[0-9]+)?$/) {
                if (m == "douyin_only") next
                bv = $5; sub(/:.*/, "", bv)
                cid = ""; if (index($5, ":") > 0) { cid = $5; sub(/^[^:]*:/, "", cid) }
                url = "bilibili:" bv
                row = url "\t" $6 "\t哔哩哔哩\t" $2 "\t" ($1 != "" ? $1 : "-") "\tfull\t" cid
                push_row((m == "douyin_first") ? "sec" : "pri", row, url)
            } else if ($4 == "douyin-aac" && $5 ~ /^[0-9]+$/) {
                if (m == "bili_only") next
                url = "douyin-aac:" $5
                row = url "\t" $6 "\t抖音\t" $2 "\t" ($1 != "" ? $1 : "-") "\tfull\t0"
                push_row((m == "douyin_first" || m == "douyin_only") ? "pri" : "sec", row, url)
            }
        }
        END {
            if (pn + sn + pdn + sdn < 1) exit 1
            st = seed + 7
            st = shuf(pri, pn, st)
            st = shuf(sec, sn, st)
            st = shuf(pdep, pdn, st)
            st = shuf(sdep, sdn, st)
            out = 0
            for (i = 1; i <= pn && out < 16; i++) { print pri[i]; out++ }
            for (i = 1; i <= sn && out < 16; i++) { print sec[i]; out++ }
            for (i = 1; i <= pdn && out < 16; i++) { print pdep[i]; out++ }
            for (i = 1; i <= sdn && out < 16; i++) { print sdep[i]; out++ }
        }
    ' "$bili_track_cache"
)

bili_catalog() {
    local page="${1:-}" mode="$scope" title="$selection" singer="$artist" query rows b_num_q b_num_vars b_alts= b_page_num de_q
    case "$page" in ''|*[!0-9]*) b_page_num=1;; *) b_page_num=$page;; esac
    case "$mode" in
      song)
        title=${music_title:-${selection#*的}}
        b_num_vars=$(music_numeral_variants_clean "$title")
        b_num_q=$(printf '%s\n' "$b_num_vars" | tr '\n' ' ' | sed -e 's/  */ /g' -e 's/^ //' -e 's/ $//')
        query="${singer:+$singer }${b_num_q:-$title}${music_album:+ $music_album}"
        case "$title" in
            *的*)
                de_q=$(music_de_to_space "$title")
                query=$(music_append_unique_tokens "$query" "$de_q")
                [ -z "$de_q" ] || b_alts="search|${de_q}|";;
        esac
        case "$singer:$title" in
            周杰伦:风|周杰伦:風|周杰倫:风|周杰倫:風)
                query=$(music_append_unique_tokens "$query" 枫)
                b_alts="${b_alts:+$b_alts$newline}song|枫|${singer}";;
            孙燕姿:意见|孫燕姿:意見|孫燕姿:意见|孙燕姿:意見)
                query=$(music_append_unique_tokens "$query" 遇见)
                b_alts="${b_alts:+$b_alts$newline}song|遇见|${singer}";;
            张学友:一路上牛你|張學友:一路上牛你)
                query=$(music_append_unique_tokens "$query" 一路上有你)
                b_alts="${b_alts:+$b_alts$newline}song|一路上有你|${singer}";;
        esac
        query=$(music_with_full_suffix "$query");;
      search)
        b_num_vars=$(music_numeral_variants_clean "$title")
        b_num_q=$(printf '%s\n' "$b_num_vars" | tr '\n' ' ' | sed -e 's/  */ /g' -e 's/^ //' -e 's/ $//')
        query="${b_num_q:-$title}${music_album:+ $music_album}"
        case "$title" in
            *的*)
                de_q=$(music_de_to_space "$title")
                query=$(music_append_unique_tokens "$query" "$de_q")
                [ -z "$de_q" ] || b_alts="search|${de_q}|";;
        esac
        query=$(music_with_full_suffix "$query");;
      artist)
        case "$b_page_num" in
            1) query="${singer} 歌曲 完整版";;
            2) query="${singer} 经典歌曲 完整版";;
            3) query="${singer} 热门歌曲 完整版";;
            *) query="${singer} 代表作 完整版";;
        esac;;
      album)
        local alb_q=${music_album:-$selection}
        alb_q=$(printf '%s' "$alb_q" | sed -e 's/^专辑//' -e 's/专辑$//')
        mode=search
        title=$alb_q
        if [ -n "$singer" ]; then
            case "$b_page_num" in
                1) query="$singer $alb_q";;
                2) query="$singer $alb_q 专辑";;
                *) query="$singer $alb_q 歌曲";;
            esac
        else
            query="$alb_q 专辑"
        fi
        case "$alb_q" in
            *的*) query=$(music_append_unique_tokens "$query" "$(music_de_to_space "$alb_q")");;
        esac
        query=$(music_with_full_suffix "$query");;
      random) query='官方MV 流行歌曲 完整版';;
      chart)
        case "$selection" in *抖音*) query='抖音热门歌曲 完整版';; *) query=$(music_with_full_suffix "$selection");; esac;;
      theme)
        title=${selection:-${request_text#播放}}
        local cat_bcount cat_bidx
        cat_bcount=$(music_category_bucket_count "$title")
        if [ -n "$page" ]; then
            cat_bidx=$(( (page - 1) % cat_bcount ))
            query=$(music_category_query "$title" "$cat_bidx" bili)
            page=$(( ((page - 1) / cat_bcount) + 1 ))
        else
            cat_bidx=$(music_random_seed 2>/dev/null || printf 0)
            cat_bidx=$((cat_bidx % cat_bcount))
            query=$(music_category_query "$title" "$cat_bidx" bili)
        fi;;
      *) return 0;;
    esac
    # Strictly ONE HTTP search request per bili_catalog call (0 secondary retries, 0 pagelist probing!).
    if [ -n "$page" ]; then
        bili_alt_search_title="$b_alts" bili_search "page-$mode" "$query" "$title" "$singer" "$page"
        return $?
    fi
    bili_alt_search_title="$b_alts" bili_search "$mode" "$query" "$title" "$singer"
}

music_random_seed() {
    local uuid hex
    IFS= read -r uuid </proc/sys/kernel/random/uuid || return 1
    hex=${uuid%%-*}
    case "$hex" in ????????) ;; *) return 1;; esac
    case "$hex" in *[!0-9a-f]*) return 1;; esac
    printf '%s\n' "$((0x$hex & 65535))"
}

# Discover only metadata here. Each selected track is probed on playback.
bili_mixed_catalog() {
    local seed recent= index current= count=0 query page rows= mixed= result step bucket protect=0
    seed=$(music_random_seed) || return 1
    if [ -f "$state_dir/last-mixed-pick" ] && [ ! -L "$state_dir/last-mixed-pick" ]; then
        recent=$(head -n 15 "$state_dir/last-mixed-pick")
    fi
    if [ -n "$recent" ]; then
        protect=$(printf '%s\n' "$recent" | wc -l)
    fi
    if { read -r _ _ index _ <"$state_dir/current"; } 2>/dev/null; then
        case "$index" in [1-9]|[1-9][0-9]|100) current=$(sed -n "${index}p" "$state_dir/public-queue" 2>/dev/null) || current=;; esac
    fi
    if [ -n "$current" ]; then
        recent=$current${recent:+$newline$recent}
        protect=$((protect+1))
    fi
    [ "$protect" -le 16 ] || protect=16
    local bcount=4
    [ "$scope" != theme ] || bcount=$(music_category_bucket_count "$selection")
    for step in 0 1; do
        public_network_allowed || return 5
        ! bili_in_cooldown || break
        bucket=$(((seed + step) % bcount))
        page=1
        case "$scope:$selection:$bucket" in
            theme:*)
                query=$(music_category_query "$selection" "$bucket" bili);;
            random:*:0) query='华语流行歌曲 官方MV';;
            random:*:1) query='经典流行歌曲 官方MV';;
            random:*:2) query='港台经典歌曲 官方MV';;
            random:*:3) query='华语热门歌曲 原版MV';;
            chart:*抖音*:0) query='抖音热门歌曲 原版 MV';;
            chart:*抖音*:1) query='抖音热歌 官方MV';;
            chart:*抖音*:2) query='抖音神曲 原版单曲';;
            chart:*抖音*:3) query='抖音热门音乐 高音质 单曲';;
            chart:*) query="$selection 官方MV"; page=$((step + 1));;
        esac
        result=0
        if [ "$scope" = theme ] && [ "$selection" = 儿歌 ]; then
            page=$(bili_search page-theme "$query" "$selection" '') || result=$?
        else
            page=$(bili_search "page-$scope" "$query" "$selection" '' "$page") || result=$?
        fi
        [ "$result" != 5 ] || return 5
        [ "$result" = 0 ] && [ -n "$page" ] || continue
        rows=${rows:+$rows$newline}$page
        mixed=$(printf '%s\n' "$rows" | bili_parser --mix "$seed" "$recent" "$protect") || continue
        [ -n "$mixed" ] || continue
        count=$(printf '%s\n' "$mixed" | wc -l)
        [ "$count" -ge 1 ] && break
    done
    if [ "$count" -ge 1 ]; then
        printf '%s\n' "$mixed"
        return 0
    fi
    if [ "$scope" != theme ]; then
        local fallback
        if fallback=$(bili_cache_random_rows); then
            printf '%s\n' "$fallback" | bili_sanitize_queue_rows
            return 0
        fi
    else
        local cat_fb
        if cat_fb=$(music_cache_category_rows "$selection" "$(music_source_priority_mode 2>/dev/null || printf bili_only)"); then
            printf '%s\n' "$cat_fb" | bili_sanitize_queue_rows
            return 0
        fi
    fi
    [ "$count" -lt 1 ] || printf '%s\n' "$mixed"
}

bili_cdn_url() {
    local path host
    case "$1" in https://*/*) ;; *) return 1;; esac
    case "$1" in *[[:space:]]*|*'"'*|*'\'*) return 1;; esac
    path=${1#https://}; host=${path%%/*}
    case "$host" in *[!A-Za-z0-9.-]*) return 1;; *.bilivideo.com) return 0;; *) return 1;; esac
}

bili_resolve_audio() {
    local bv="$1" expected="$2" mode="${3:-}" hint_cid="${4:-}" reply cid= used_hint=0 duration wanted candidates audio item rc bitrate out
    bili_id "$bv" || return 1
    if [ -z "$hint_cid" ]; then
        hint_cid=$(bili_cache_cid_for_bv "$bv" 2>/dev/null) || hint_cid=
    fi
    case "$hint_cid" in
        ''|*[!0-9]*) hint_cid=;;
        *) cid=$hint_cid; used_hint=1;;
    esac
    if [ -z "$cid" ]; then
        # Only the single audio part is needed. Video detail can contain a large
        # related-video collection and exceed the bounded API response budget.
        reply=$(bili_api x/player/pagelist --data-urlencode "bvid=$bv") || {
            rc=$?; [ "$rc" != 5 ] || return 5; return 2; }
        [ "${#reply}" -le 131072 ] && [ "$(get "$reply" '@.code' 2>/dev/null)" = 0 ] || return 1
        [ "$(get "$reply" '@.data[0].page' 2>/dev/null)" = 1 ] || return 1
        if get "$reply" '@.data[1]' >/dev/null 2>&1; then return 1; fi
        cid=$(get "$reply" '@.data[0].cid' 2>/dev/null) || return 1
        case "$cid" in ''|*[!0-9]*) return 1;; esac
    fi
    [ "${public_live_lane:-0}" != 1 ] || music_trace pcm-video-ready
    reply=$(bili_api x/player/playurl --data-urlencode "bvid=$bv" --data-urlencode "cid=$cid" \
        --data-urlencode fnval=16 --data-urlencode qn=16 --data-urlencode fourk=0) || {
        rc=$?; [ "$rc" != 5 ] || return 5; return 2; }
    if [ "$used_hint" = 1 ] && [ "$(get "$reply" '@.code' 2>/dev/null)" != 0 ]; then
        # Cached CID may have changed; fall back to pagelist once.
        reply=$(bili_api x/player/pagelist --data-urlencode "bvid=$bv") || {
            rc=$?; [ "$rc" != 5 ] || return 5; return 2; }
        [ "${#reply}" -le 131072 ] && [ "$(get "$reply" '@.code' 2>/dev/null)" = 0 ] || return 1
        [ "$(get "$reply" '@.data[0].page' 2>/dev/null)" = 1 ] || return 1
        if get "$reply" '@.data[1]' >/dev/null 2>&1; then return 1; fi
        cid=$(get "$reply" '@.data[0].cid' 2>/dev/null) || return 1
        case "$cid" in ''|*[!0-9]*) return 1;; esac
        reply=$(bili_api x/player/playurl --data-urlencode "bvid=$bv" --data-urlencode "cid=$cid" \
            --data-urlencode fnval=16 --data-urlencode qn=16 --data-urlencode fourk=0) || {
            rc=$?; [ "$rc" != 5 ] || return 5; return 2; }
    fi
    printf '%s %s\n' "$bv" "$cid" >"$state_dir/last-resolved-cid" 2>/dev/null || :
    [ "${public_live_lane:-0}" != 1 ] || music_trace pcm-playurl-ready
    if [ "$mode" = rate ]; then
        printf '%s' "$reply" | bili_parser --audio-rate "$expected"
        return "$?"
    fi
    rc=0
    printf '%s' "$reply" | bili_parser --audio "$expected" ${public_preferred_bitrate:+"$public_preferred_bitrate"} || rc=$?
    # Exit 2 indicates a catalog binary from before the native metadata mode.
    if [ "$rc" != 2 ]; then return "$rc"; fi
    # Older catalog binaries do not implement the optional quality preference.
    [ -z "${public_preferred_bitrate:-}" ] || return 10
    [ "${#reply}" -le 131072 ] && [ "$(get "$reply" '@.code' 2>/dev/null)" = 0 ] || return 1
    case "$(get "$reply" '@.data.is_preview' 2>/dev/null || :)" in 0|false|'') ;; *) return 1;; esac
    duration=$(get "$reply" '@.data.timelength' 2>/dev/null) || return 1
    case "$duration" in ''|*[!0-9]*) return 1;; esac
    [ "${#duration}" -le 7 ] && public_duration_matches "$duration" "$expected" '' || return 1
    candidates=$(get "$reply" '@.data.dash.audio[*]' 2>/dev/null) || return 1
    # Compatibility path for older helpers. The bundled catalog sorts by rate.
    for wanted in 30280 30232 30216; do
        printf '%s\n' "$candidates" | while IFS= read -r audio; do
            [ "$(get "$audio" '@.id' 2>/dev/null)" = "$wanted" ] &&
                [ "$(get "$audio" '@.codecs' 2>/dev/null)" = mp4a.40.2 ] || continue
            bitrate=$(get "$audio" '@.bandwidth' 2>/dev/null || :)
            case "$bitrate" in ''|*[!0-9]*) continue;; esac
            [ "$bitrate" -gt 0 ] || continue
            { get "$audio" '@.baseUrl' 2>/dev/null || get "$audio" '@.base_url' 2>/dev/null || :;
              get "$audio" '@.backupUrl[*]' 2>/dev/null || get "$audio" '@.backup_url[*]' 2>/dev/null || :;
            } | head -n 2 | while IFS= read -r item; do
                bili_cdn_url "$item" || continue
                [ "${#item}" -gt 4096 ] || printf '%s\n' "$item"
            done
            break
        done
    done
}

bili_download_audio() (
    local bv="$1" file="$2" limit="$3" addresses="$4" deadline="$5" address bytes kind budget result limited=0
    ulimit -f "$((limit / 512))" || exit 1
    while IFS= read -r address; do
            bili_cdn_url "$address" || continue
            budget=$(uptime_seconds) || exit 1
            budget=$((deadline - budget))
            [ "$budget" -gt 0 ] || break
            [ "$budget" -le 8 ] || budget=8
            public_network_allowed || exit 5
            # The CDN receives the page Referer, never the account cookie.
            result=0
            printf 'url = "%s"\n' "$address" | curl -qfsS --config - --proto '=https' --connect-timeout 3 --max-time "$budget" \
                -A 'Mozilla/5.0' -e "https://www.bilibili.com/video/$bv/" --max-filesize "$limit" -o "$file" 2>/dev/null || result=$?
            if [ "$result" = 0 ] &&
                bytes=$(wc -c <"$file") && [ "$bytes" -ge 50000 ] && [ "$bytes" -le "$limit" ] &&
                kind=$(dd if="$file" bs=1 skip=4 count=4 2>/dev/null) && [ "$kind" = ftyp ]; then
                exit 0
            fi
            if [ "$result" = 63 ] ||
               { [ "$result" = 23 ] && bytes=$(wc -c <"$file") && [ "$bytes" -ge "$((limit - 512))" ]; }; then
                limited=1
            fi
            # Drop partial bytes before opening another connection. Keep the
            # mktemp pathname allocated and let the owner unlink it on exit.
            : >"$file" || exit 1
    done <<EOF
$addresses
EOF
    [ "$limited" = 0 ] || exit 3
    exit 1
)

# The four small records are private to /tmp and serialized by network.lock.
# Reuse a resolved address for an adjacent track, then resolve again on expiry.
bili_cached_sources() (
    local path id duration expires now
    [ "${public_live_lane:-0}" != 1 ] && [ -z "${public_preferred_bitrate:-}" ] || return 1
    now=$(uptime_seconds) || return 1
    for path in "$state_dir"/bili-source.[1-4]; do
        [ -f "$path" ] && [ ! -L "$path" ] && [ -O "$path" ] || continue
        exec 6<"$path" || continue
        read -r id duration expires <&6 || continue
        [ "$id:$duration" = "$1:$2" ] || continue
        case "$expires" in ''|*[!0-9]*) continue;; esac
        [ "$now" -lt "$expires" ] || continue
        head -c 24600 <&6
        return
    done
    return 1
)

bili_lookup_sources() {
    local bv="$1" duration="$2" deadline="$3" hint_cid="${4:-}" attempt addresses result now slot
    for attempt in 1 2; do
        public_network_allowed || return 5
        result=0
        addresses=$(bili_resolve_audio "$bv" "$duration" '' "$hint_cid") || result=$?
        case "$result" in 5|10) return "$result";; esac
        if [ "$result" = 0 ] && [ -n "$addresses" ]; then
            if [ "${public_fresh_source:-0}" != 1 ] && [ "${public_live_lane:-0}" != 1 ] &&
               [ -z "${public_preferred_bitrate:-}" ] &&
               now=$(uptime_seconds) && public_network_allowed; then
                if { printf '%s %s %s\n' "$bv" "$duration" "$((now + 600))"; printf '%s\n' "$addresses"; } \
                     >"$state_dir/bili-source.new"; then
                    for slot in 4 3 2; do
                        [ ! -f "$state_dir/bili-source.$((slot-1))" ] ||
                            mv -f "$state_dir/bili-source.$((slot-1))" "$state_dir/bili-source.$slot" || :
                    done
                    mv -f "$state_dir/bili-source.new" "$state_dir/bili-source.1" || :
                fi
            fi
            printf '%s\n' "$addresses"
            return
        fi
        [ "$result" = 2 ] && [ "$attempt" = 1 ] && [ "$(uptime_seconds)" -lt "$deadline" ] || return 1
        music_trace resolve-retry
    done
}

bili_fetch_audio() (
    local bv="$1" expected="$2" file="$3" limit="$4" cached="${5:-}" deadline addresses result
    deadline=$(uptime_seconds) || return 1
    deadline=$((deadline + 15))
    if [ -z "$cached" ]; then
        cached=$(bili_cached_sources "$bv" "$expected") || cached=
    fi
    if [ -n "$cached" ]; then
        music_trace source-reused
        result=0
        bili_download_audio "$bv" "$file" "$limit" "$cached" "$deadline" || result=$?
        case "$result" in 0|3|5) return "$result";; esac
    fi
    addresses=$(bili_lookup_sources "$bv" "$expected" "$deadline") || return "$?"
    bili_download_audio "$bv" "$file" "$limit" "$addresses" "$deadline"
)

bili_login_status() {
    local message dy_msg saved values
    if bili_account_ready; then
        if bili_auth_expired; then
            message='哔哩哔哩：登录已过期，请重新扫码登录'
        elif bili_in_cooldown; then
            message='哔哩哔哩：已扫码登录（风控冷却中，自动用抖音兜底）'
        else
            message='哔哩哔哩：已扫码登录'
        fi
    else
        message='哔哩哔哩：未登录（请点下方扫码）'
    fi
    if douyin_account_ready; then
        if douyin_auth_expired; then
            dy_msg='抖音：登录已过期，请用小爱-抖音登录工具重新登录'
        elif douyin_in_cooldown; then
            dy_msg='抖音：已保存登录（风控冷却中，自动用B站兜底）'
        else
            dy_msg='抖音：已保存登录'
        fi
    else
        dy_msg='抖音：未登录（请用小爱-抖音登录工具）'
    fi
    local sc_cnt=0 sp_cnt=0
    [ ! -r "$bili_track_cache" ] || sc_cnt=$(wc -l <"$bili_track_cache" 2>/dev/null || printf 0)
    [ ! -r "$story_played_log" ] || sp_cnt=$(wc -l <"$story_played_log" 2>/dev/null || printf 0)
    message="$message ｜ $dy_msg ｜ 故事缓存 ${sc_cnt} 个 / 已听 ${sp_cnt} 个"
    saved=$(/usr/lib/lx06/script-settings show "$installed_script") || return 1
    values=$(get "$saved" '@.values') || return 1
    case "$values" in '{'*'}') printf '{"message":"%s","values":%s}\n' "$message" "$values";; *) return 1;; esac
}

music_channel_rules_valid() {
    local binary
    binary=$(public_pcm_binary) || return 1
    printf '%s' "$1" | "$binary" --validate-channels
}

public_duration_matches() {
    local actual="$1" expected="$2" tolerance=2500
    # The stock decoder can estimate VBR durations imprecisely. Allow a modest
    # difference when the complete file matches the HTTPS Archive manifest.
    if [ -n "$3" ] && [ "$((expected / 10))" -gt "$tolerance" ]; then tolerance=$((expected / 10)); fi
    [ "$actual" -gt 0 ] && [ "$actual" -ge "$((expected - tolerance))" ] &&
        [ "$actual" -le "$((expected + tolerance))" ]
}

# One bounded timestamp per observation. Never pass speech, media IDs,
# URLs, account data, or other caller-controlled fields to this function.
music_trace() {
    local tick
    case "$1" in
        official-play|mcp-play|official-next|mcp-next|request|replacement-ready|replacement-budget-release|replacement-early-release|replacement-stopped|skip|catalog-start|catalog-found|catalog-empty|catalog-ready|catalog-failed|guard-wait|guard-refused|guard-ready|refill-dialog|refill-owned|download-low-ram|download-low-tmp|download-ready|download-done|download-failed|prepared-ready|prepared-used|prepare-refused|submitted|progress|queue-published|slot-released|pending-released|stock-gain-held|stock-gain-released) ;;
        worker-request|worker-running|worker-launch-timeout|worker-entry|worker-admitted|worker-rejected|worker-return|worker-error|worker-signal) ;;
        catalog-published|catalog-merge-failed|catalog-single-track|catalog-search-failed|catalog-publication-deferred|catalog-transport-failed|catalog-response-rejected|catalog-search-retry|refill-eof-single-track|refill-stream-failed) ;;
        resolve-retry|download-budget-exceeded|mode-applied|refill-rebased|source-reused|source-prepared|pcm-low-memory|refill-memory-retry|skip-title-ready|skip-speech-start|skip-speech-end|pcm-prepare-start|pcm-prepare-ready) ;;
        pcm-memory-wait|pcm-memory-ready|pcm-memory-deferred|pcm-memory-resumed|pcm-memory-expired) ;;
        catalog-speech-correction|catalog-source-alternatives|queue-source-replaced|catalog-numeric-variants) ;;
        *) return 0;;
    esac
    read -r tick _ </proc/uptime || return 0
    printf '%s\n' "$tick" >"$state_dir/trace-$1" || :
}

public_download_limit() {
    local memory available swap_free reserve="$public_audio_reserve_kb" limit tmp_free
    memory=$(awk '$1 == "MemAvailable:" {available=$2} $1 == "SwapFree:" {swap=$2} END {print available, swap}' /proc/meminfo) || return 1
    read -r available swap_free <<EOF
$memory
EOF
    case "$available:$swap_free" in *[!0-9:]*|:*|*:) return 1;; esac
    # With little swap left, leave additional physical RAM for allocations
    # that can arrive while curl and the stock player are both active.
    [ "$swap_free" -ge 1024 ] || reserve=$((reserve + 8192))
    limit=$(((available - reserve) * 1024))
    [ "$limit" -ge 262144 ] || { music_trace download-low-ram; return 1; }
    tmp_free=$(df -Pk "$state_dir" | awk 'NR == 2 {print $4}') || return 1
    case "$tmp_free" in ''|*[!0-9]*) return 1;; esac
    # Keep room for dialogue scratch files on the same filesystem.
    if [ "$((tmp_free - 2048))" -lt "$((limit / 1024))" ]; then limit=$(((tmp_free - 2048) * 1024)); fi
    [ "$limit" -ge 262144 ] || { music_trace download-low-tmp; return 1; }
    printf '%s\n' "$limit"
}

public_clear_slot() {
    local file="$state_dir/public-$1.mp3"
    if [ -d "$state_dir/public-$1.pcm" ]; then public_pcm_remove "$1" || return 1; fi
    rm -f "$file" "$file.ready" "$file.headers" "$state_dir/public-$1.m4a"
}

public_pcm_binary() (
    local root path
    if root=$(music_provider_release 2>/dev/null) && [ -x "$root/music-pcm" ] && [ -f "$root/music-pcm" ] && [ ! -L "$root/music-pcm" ] && [ -O "$root/music-pcm" ]; then
        printf '%s\n' "$root/music-pcm"
        return 0
    fi
    path=/usr/lib/lx06/music-pcm
    if [ -x "$path" ] && [ -f "$path" ] && [ ! -L "$path" ] && [ -O "$path" ]; then
        printf '%s\n' "$path"
        return 0
    fi
    root=$(installed_music_release) || root="$portable_music_runtime"
    for path in "$root/music-pcm" "$root/bilibili-pcm" "$portable_music_runtime/bilibili-pcm"; do
        [ -x "$path" ] && [ -f "$path" ] && [ ! -L "$path" ] && [ -O "$path" ] || continue
        printf '%s\n' "$path"
        return 0
    done
    return 1
)

# Progress belongs to the decoder for this slot, independent of the native
# media status (which can describe a simultaneous voice reply).
public_pcm_state() {
    case "$1" in a|b) ;; *) return 1;; esac
    public_pcm_state_path "$state_dir/public-$1.pcm"
}

public_pcm_state_path() {
    local dir="$1" extra
    [ -d "$dir" ] && [ ! -L "$dir" ] && [ -O "$dir" ] || return 1
    { read -r pcm_phase pcm_position pcm_tick pcm_pid pcm_duck extra <"$dir/status" &&
      read -r pcm_duration <"$dir/duration"; } 2>/dev/null || return 1
    [ -z "$extra" ] || return 1
    case "$pcm_position:$pcm_tick:$pcm_pid:$pcm_duration" in *[!0-9:]*|:*|*:|*::* ) return 1;; esac
    case "$pcm_phase" in loading|ready|live|done|error) ;; *) return 1;; esac
    case "$pcm_duck" in 0|1) ;; *) return 1;; esac
    [ "$pcm_duration" -gt 0 ] && [ "$pcm_pid" -gt 1 ]
}

public_pcm_reader() {
    public_pcm_reader_path "$state_dir/public-$1.pcm"
}

public_pcm_reader_path() {
    local fd dir="$1"
    public_pcm_state_path "$dir" || return 1
    for fd in /proc/"$pcm_pid"/fd/*; do
        [ "$fd" -ef "$dir" ] && return 0
    done
    return 1
}

public_pcm_remove() {
    case "$1" in a|b) ;; *) return 1;; esac
    public_pcm_remove_path "$state_dir/public-$1.pcm"
}

public_pcm_remove_path() {
    local dir="$1" attempt=0 service services tick underruns queued buffered extra
    [ -d "$dir" ] && [ ! -L "$dir" ] && [ -O "$dir" ] || return 1
    if { read -r service <"$dir/service"; } 2>/dev/null; then
        case "$service" in lx06-bili-pcm-????????) ;; *) return 1;; esac
        case "$service" in *[!a-zA-Z0-9-]*) return 1;; esac
        if ! ubus -t 1 call service delete "{\"name\":\"$service\"}" >/dev/null 2>&1; then
            services=$(ubus -S -t 1 call service list "{\"name\":\"$service\"}") || return 1
            [ "$services" = '{}' ] || return 1
        fi
    fi
    while public_pcm_reader_path "$dir"; do
        attempt=$((attempt + 1))
        if [ "$attempt" -eq 8 ]; then
            kill "$pcm_pid" 2>/dev/null || :
        elif [ "$attempt" -eq 14 ]; then
            kill -9 "$pcm_pid" 2>/dev/null || :
        elif [ "$attempt" -ge 18 ]; then
            return 1
        fi
        sleep 0.05
    done
    if { read -r tick underruns queued buffered extra <"$dir/underruns"; } 2>/dev/null && [ -z "$extra" ]; then
        case "$tick:$underruns:${queued:-0}:${buffered:-0}" in *[!0-9:]*|:*|*::*|*:) ;; *)
            printf '%s %s %s %s\n' "$tick" "$underruns" "${queued:-0}" "${buffered:-0}" >"$state_dir/last-pcm-underrun" || :;;
        esac
    fi
    if { read -r tick queued buffered extra <"$dir/underrun-timing"; } 2>/dev/null && [ -z "$extra" ]; then
        case "$tick:$queued:$buffered" in *[!0-9:]*|:*|*::*|*:) ;; *)
            printf '%s %s %s\n' "$tick" "$queued" "$buffered" >"$state_dir/last-pcm-underrun-timing" || :;;
        esac
    fi
    # Persist learned full-track EBU-R128 integrated RMS for constant ReplayGain on future plays
    local tid lrms ldb=/data/lx06/music-accounts/loudness.tsv
    if { read -r tid <"$dir/track-id"; } 2>/dev/null && { read -r lrms <"$dir/loudness"; } 2>/dev/null; then
        case "$tid" in
            ''|*[!a-zA-Z0-9_.:-]*) ;;
            *) case "$lrms" in ''|*[!0-9]*) ;; *)
                if [ "$lrms" -ge 500 ] && [ "$lrms" -le 32768 ]; then
                    mkdir -p /data/lx06/music-accounts 2>/dev/null || :
                    [ -f "$ldb" ] || : >"$ldb" 2>/dev/null || :
                    awk -F '\t' -v k="$tid" -v v="$lrms" '
                        $1 != k && NF == 2 { a[++n] = $0 }
                        END {
                            a[++n] = k "\t" v
                            start = n > 1000 ? n - 999 : 1
                            for (i = start; i <= n; i++) print a[i]
                        }
                    ' "$ldb" 2>/dev/null >"$ldb.new.$$" && mv -f "$ldb.new.$$" "$ldb" 2>/dev/null || rm -f "$ldb.new.$$" 2>/dev/null || :
                fi;;
            esac;;
        esac
    fi
    rm -f "$dir/status" "$dir/status.new" "$dir/origin" "$dir/origin.1" "$dir/origin.2" "$dir/service" "$dir/duration" "$dir/probe-window" "$dir/activate" "$dir/finish" \
        "$dir/audible" "$dir/audible.new" "$dir/lane-stream" "$dir/lane-prefill" \
        "$dir/track-id" "$dir/loudness-in" "$dir/loudness" "$dir/loudness.new" \
        "$dir/underruns" "$dir/underruns.new" "$dir/underrun-timing" "$dir/resume" && rmdir "$dir"
}

public_pcm_launch() {
    local dir="$1" path="$2" service="$3" request
    . /usr/share/libubox/jshn.sh
    json_init
    json_add_string name "$service"
    json_add_object instances
    json_add_object audio
    json_add_array command
    json_add_string '' "$path"
    json_add_string '' "$dir"
    json_add_string '' "$state_dir"
    json_close_array
    json_close_object
    json_close_object
    request=$(json_dump) || return 1
    ubus -t 1 call service set "$request" >/dev/null
}

public_pcm_memory_available() {
    awk '
        /^MemAvailable:/ { available=$2 }
        /^MemFree:/ { free=$2 }
        /^CmaFree:/ { cma=$2 }
        /^SwapFree:/ { swap=$2 }
        END {
            # Keep physical non-CMA headroom for kernel stacks while allowing
            # smooth concurrent streaming + voice dialogue backed by zram.
            if (free-cma<2560) exit 1
            if (available>=14336 && swap>=2048) exit 0
            if (available>=18432) exit 0
            exit 1
        }
    ' /proc/meminfo
}

public_pcm_wait_memory() {
    local now
    public_pcm_memory_available && return 0
    [ "${public_background:-0}" != 1 ] &&
        [ -n "${public_request:-}${refill_skip:-}" ] || return 3
    now=$(uptime_millis) || return 3
    if [ -z "$memory_deadline" ]; then
        if [ "${LX06_MCP_SESSION:-0}" = 1 ]; then
            memory_deadline=$((now + 500))
        else
            memory_deadline=$((now + 7000))
        fi
    fi
    music_trace pcm-memory-wait
    while [ "$now" -lt "$memory_deadline" ]; do
        public_network_allowed || return 5
        sleep 0.25
        if public_pcm_memory_available; then
            public_network_allowed || return 5
            music_trace pcm-memory-ready
            return 0
        fi
        now=$(uptime_millis) || break
    done
    return 3
}

public_pcm_prepare() {
    local id="$1" duration="$2" dir="$3" binary="$4" hint_cid="${5:-}" addresses address deadline now attempt=0 service waited
    local memory_deadline= memory_result probe_seconds saved
    saved=$(/usr/lib/lx06/script-settings show "$installed_script" 2>/dev/null) || saved=
    probe_seconds=$(get "$saved" '@.values.preflight_seconds') || probe_seconds=1
    case "$probe_seconds" in [1-5]) ;; *) probe_seconds=1;; esac
    local is_douyin=0
    case "$id" in
        douyin-aac:*) is_douyin=1;;
        *) bili_id "$id" || return 1;;
    esac
    public_pcm_wait_memory || { memory_result=$?; [ "$memory_result" != 3 ] || music_trace pcm-low-memory; return "$memory_result"; }
    chmod 700 "$state_dir" 2>/dev/null || :
    service="lx06-bili-pcm-${dir##*.}"
    deadline=$(uptime_seconds) || return 1
    if [ "$is_douyin" = 1 ]; then
        addresses=$(douyin_lookup_aac_url "${id#douyin-aac:}") || return 1
    else
        addresses=$(public_fresh_source=1 bili_lookup_sources "$id" "$duration" "$((deadline+8))" "$hint_cid") || return "$?"
    fi
    while IFS= read -r address; do
        if [ "$is_douyin" = 1 ]; then
            douyin_cdn_url "$address" || continue
        else
            bili_cdn_url "$address" || continue
        fi
        public_network_allowed || return 5
        [ "$attempt" -lt 6 ] || break
        attempt=$((attempt + 1))
        if [ -f "$dir/service" ]; then public_pcm_remove_path "$dir" && mkdir -m 700 "$dir" || return 1; fi
        if [ "${public_live_lane:-0}" = 1 ]; then
            : >"$dir/lane-stream"
            if [ -S "$state_dir/pcm-output.sock" ]; then : >"$dir/lane-prefill"; fi
        fi
        printf '%s\n' "$service" >"$dir/service" && printf '%s\n' "$duration" >"$dir/duration" &&
            printf '%s\n' "$probe_seconds" >"$dir/probe-window" &&
            printf '%s\n' "$id" >"$dir/track-id" &&
            (
                cached_rms=
                if [ -s /data/lx06/music-accounts/loudness.tsv ]; then
                    cached_rms=$(awk -F '\t' -v k="$id" '$1==k {v=$2} END{if(v+0>=500 && v+0<=32768) print v}' /data/lx06/music-accounts/loudness.tsv 2>/dev/null || :)
                fi
                if [ -n "$cached_rms" ]; then
                    printf '%s\n' "$cached_rms" >"$dir/loudness-in" || :
                else
                    rm -f "$dir/loudness-in" 2>/dev/null || :
                fi
            ) &&
            if [ "$is_douyin" = 1 ]; then
                printf 'url = "%s"\nreferer = "https://www.douyin.com/"\nuser-agent = "%s"\n' "$address" "$douyin_ua" >"$dir/origin" || return 1
                local dy_alt dy_idx=0
                rm -f "$dir/origin.1" "$dir/origin.2" 2>/dev/null || :
                while IFS= read -r dy_alt; do
                    [ -n "$dy_alt" ] && [ "$dy_alt" != "$address" ] || continue
                    douyin_cdn_url "$dy_alt" || continue
                    dy_idx=$((dy_idx + 1))
                    printf 'url = "%s"\nreferer = "https://www.douyin.com/"\nuser-agent = "%s"\n' "$dy_alt" "$douyin_ua" >"$dir/origin.$dy_idx" || :
                    [ "$dy_idx" -lt 2 ] || break
                done <<DY_ALT_EOF
$addresses
DY_ALT_EOF
            else
                printf 'url = "%s"\nreferer = "https://www.bilibili.com/video/%s/"\nuser-agent = "Mozilla/5.0"\n' "$address" "$id" >"$dir/origin" || return 1
                # Also write up to 2 backup CDN mirrors of the exact same .m4s file for seamless Range failover.
                local base_path alt_addr alt_path alt_idx=0
                base_path=${address%%\?*}; base_path=${base_path##*/}
                rm -f "$dir/origin.1" "$dir/origin.2" 2>/dev/null || :
                while IFS= read -r alt_addr; do
                    [ -n "$alt_addr" ] && [ "$alt_addr" != "$address" ] || continue
                    bili_cdn_url "$alt_addr" || continue
                    alt_path=${alt_addr%%\?*}; alt_path=${alt_path##*/}
                    [ "$alt_path" = "$base_path" ] || continue
                    alt_idx=$((alt_idx + 1))
                    printf 'url = "%s"\nreferer = "https://www.bilibili.com/video/%s/"\nuser-agent = "Mozilla/5.0"\n' "$alt_addr" "$id" >"$dir/origin.$alt_idx" || :
                    [ "$alt_idx" -lt 2 ] || break
                done <<ALT_EOF
$addresses
ALT_EOF
            fi
        public_pcm_wait_memory || { memory_result=$?; [ "$memory_result" != 3 ] || music_trace pcm-low-memory; return "$memory_result"; }
        public_network_allowed || return 5
        [ "${public_live_lane:-0}" != 1 ] || music_trace pcm-stream-launch
        public_pcm_launch "$dir" "$binary" "$service" || :
        if [ "${public_background:-0}" != 1 ]; then
            waited=0
            "$binary" --wait-ready "$dir" "$state_dir" "${public_request:-}" || waited=$?
            case "$waited" in 0) return 0;; 5) return 5;; 2) ;; *) continue;; esac
        fi
        # A previous binary can still play. Fall back to its status file.
        deadline=$(uptime_millis) || return 1
        deadline=$((deadline+probe_seconds*1000))
        while now=$(uptime_millis) && [ "$now" -lt "$deadline" ]; do
            public_network_allowed || return 5
            if public_pcm_state_path "$dir"; then
                [ "$pcm_phase" != error ] || break
                [ "$pcm_phase" != ready ] || return 0
            fi
            sleep 0.05
        done
    done <<EOF
$addresses
EOF
    if [ "$is_douyin" = 1 ] && [ "${dy_refreshed:-0}" != 1 ]; then
        rm -f "$state_dir/dy-aac-${id#douyin-aac:}" 2>/dev/null || :
        local fresh_addrs
        if fresh_addrs=$(douyin_lookup_aac_url "${id#douyin-aac:}" 1) && [ -n "$fresh_addrs" ]; then
            dy_refreshed=1 public_pcm_prepare "$id" "$duration" "$dir" "$binary" "$hint_cid"
            return "$?"
        fi
    fi
    return 1
}

public_pcm_prepare_job() (
    local attempts=0
    exec 9>&-
    exec 8>"$state_dir/pcm-candidate.lock"
    until flock -n 8; do
        public_network_allowed || return 5
        attempts=$((attempts + 1))
        [ "$attempts" -lt 20 ] || return 5
        sleep 0.1
    done
    public_network_allowed || return 5
    public_network public_pcm_prepare "$@"
)

public_clear_pending() {
    rm -f "$state_dir/pending-slot" "$state_dir/pending-id" "$state_dir/pending-until" "$state_dir/pending-queue" "$state_dir/pending-scope"
}

public_teardown_music() {
    stop_refill
    if command -v public_lane_stop >/dev/null 2>&1; then public_lane_stop; fi
    /bin/wakeup.sh --lx06-music-stock release >/dev/null 2>&1 || :
    music_stock_light off || :
    public_clear_pending
    rm -f "$state_dir/last-batch" "$state_dir/public-slot" "$state_dir/public-queue" "$state_dir/public-queue.new" \
        "$state_dir/skip" "$state_dir/mode" "$state_dir/mode.new" "$state_dir/current" "$state_dir/current.new" \
        "$state_dir/ended" "$state_dir/play-request" "$state_dir/skip-result" "$state_dir/skip-result.new" \
        "$state_dir/skip-title" "$state_dir/skip-title.new" "$state_dir/playlist-id" "$state_dir/visited" "$state_dir/history"
    public_clear_prepared
    public_clear_slot a
    public_clear_slot b
    public_clear_idle_scratch
}

public_missing_title() {
    local slot= reply message='暂时没有找到合适的未听儿童故事，请换个故事名或稍后再试。'
    if [ -d "$state_dir/public-a.pcm" ] || [ -d "$state_dir/public-b.pcm" ]; then
        public_clear_slot a && public_clear_slot b || error '没找到这首歌的完整版，暂未确认播放器已停止。'
    elif { read -r slot <"$state_dir/public-slot"; } 2>/dev/null; then
        case "$slot" in
            a|b)
                if public_snapshot && public_player_holds_slot "$slot"; then
                    reply=$(stop_player) && [ "$(get "$reply" '@.code')" = 0 ] && stopped_status ||
                        error '没找到这首歌的完整版，暂未确认播放器已停止。'
                fi;;
        esac
    fi
    public_teardown_music
    flock -u 9
    if [ "$music_entry" = official ]; then
        (
            . /usr/share/libubox/jshn.sh
            json_init
            json_add_string text "$message"
            json_add_int play 1
            json_add_int save 0
            ubus -t 3 call mibrain text_to_speech "$(json_dump)" >/dev/null
        ) || :
    fi
    error "$message"
}

# A downloader owns this temporary file until it reacquires control.lock.
public_drop_stage() {
    [ -z "${public_stage:-}" ] || rm -f "$public_stage"
    public_stage=
}

# Retire scratch from an interrupted job when no playlist or request owns it.
# Take the network lock as well so a remaining curl cannot be using these paths.
public_clear_idle_scratch() (
    [ ! -e "$state_dir/public-slot" ] && [ ! -e "$state_dir/pending-slot" ] &&
        ! public_request_current && ! refill_running || return 0
    exec 7>"$state_dir/network.lock"
    flock -n 7 || return 0
    for scratch in "$state_dir"/pcm.????????; do
        [ ! -d "$scratch" ] || public_pcm_remove_path "$scratch" || :
    done
    rm -f "$state_dir"/story-tail.???????? "$state_dir"/api.?????? "$state_dir"/catalog.???????? \
        "$state_dir"/catalog.????????.out "$state_dir"/refill.???????? "$state_dir"/bili-source.[1-4] \
        "$state_dir"/bili-source.new
    douyin_helper prune-cache "$state_dir" 7200 >/dev/null 2>&1 || :
)

public_read_receipt() {
    { read -r public_receipt _ <"$state_dir/current"; } 2>/dev/null && [ -n "$public_receipt" ]
}

public_lock_refill() {
    local attempts=0
    until flock -n 9; do
        attempts=$((attempts + 1))
        [ "$attempts" -lt 20 ] || return 1
        sleep 0.1
    done
}

public_request_current() {
    local id pid until now ignored
    { read -r id pid until <"$state_dir/play-request"; } 2>/dev/null || return 1
    case "$pid:$until" in *[!0-9:]*|:*|*:) return 1;; esac
    read -r now ignored </proc/uptime || return 1
    [ -n "$id" ] && [ "${now%%.*}" -lt "$until" ] && kill -0 "$pid" 2>/dev/null || return 1
    [ -z "${1:-}" ] || [ "$id" = "$1" ]
}

public_request_begin() {
    local now
    read -r public_request </proc/sys/kernel/random/uuid || return 1
    [ -n "$public_request" ] && now=$(uptime_seconds) || return 1
    printf '%s %s %s\n' "$public_request" "$$" "$((now + 120))" >"$state_dir/play-request.new" &&
        mv -f "$state_dir/play-request.new" "$state_dir/play-request"
}

public_network_allowed() {
    if [ -n "${public_request:-}" ]; then
        public_request_current "$public_request"
    else
        ! public_request_current && { [ "${public_background:-0}" != 1 ] ||
            { [ "${public_catalog_job:-0}" = 1 ] && [ -s "$state_dir/skip" ]; } ||
            ! public_dialog_busy "${public_catalog_job:-0}"; }
    fi
}

# Serialize network allocations. No curl or parser can inherit the control lock.
public_network() (
    local attempts=0
    exec 9>&-
    exec 7>"$state_dir/network.lock"
    until flock -n 7; do
        public_network_allowed || return 5
        attempts=$((attempts + 1))
        [ "$attempts" -lt 200 ] || return 5
        sleep 0.1
    done
    public_network_allowed || return 5
    "$@"
)

public_download_stage() {
    local limit
    limit=$(public_download_limit) || return 3
    music_trace download-ready
    local result=0
    bili_fetch_audio "$1" "$2" "$3" "$limit" "${4:-}" || result=$?
    case "$result" in
        0) music_trace download-done;;
        3) music_trace download-budget-exceeded;;
        *) music_trace download-failed;;
    esac
    return "$result"
}

public_refill_still_owns() {
    public_read_receipt && [ "$public_receipt" = "$refill_receipt" ]
}

public_read_skip() {
    local receipt request until now action entry ignored
    { read -r receipt request until action entry <"$state_dir/skip"; } 2>/dev/null || return 1
    [ "$receipt" = "$refill_receipt" ] && [ -n "$request" ] || return 1
    case "$until" in ''|*[!0-9]*) return 1;; esac
    read -r now ignored </proc/uptime && [ "${now%%.*}" -lt "$until" ] || return 1
    case "$action" in ''|next) skip_action=next;; previous|replay) skip_action=$action;; *) return 1;; esac
    skip_entry=$entry
    skip_id=$request
}

public_skip_unchanged() {
    local skip_id= skip_action= skip_entry=
    if [ -n "${refill_skip:-}" ]; then
        public_read_skip && [ "$skip_id" = "$refill_skip" ]
    else
        [ ! -e "$state_dir/skip" ]
    fi
}

public_skip_complete() {
    [ -n "${refill_skip:-}" ] || return 0
    printf '%s %s\n' "$refill_skip" "$1" >"$state_dir/skip-result.new" &&
        mv -f "$state_dir/skip-result.new" "$state_dir/skip-result" || :
}

public_wait_skip_result() {
    local wanted="$1" now deadline id outcome title reported=0
    now=$(uptime_millis) || return 1
    deadline=$((now+8000))
    flock -u 9 || return 1
    while now=$(uptime_millis) && [ "$now" -lt "$deadline" ]; do
        if [ "${LX06_MCP_SKIP_TITLE:-0}" = 1 ] && [ "$reported" = 0 ] &&
           { IFS="$tab" read -r id title <"$state_dir/skip-title"; } 2>/dev/null &&
           [ "$id" = "$wanted" ] && [ -n "$title" ]; then
            printf 'title\t%s\n' "$title"
            reported=1
        fi
        if { read -r id outcome <"$state_dir/skip-result"; } 2>/dev/null && [ "$id" = "$wanted" ]; then
            [ "$outcome" = played ]
            return "$?"
        fi
        sleep 0.08
    done
    return 2
}

public_refill_can_commit() {
    public_refill_still_owns || return 1
    ! public_request_current || return 1
    [ ! -e "$state_dir/pending-slot" ] && public_skip_unchanged && ! public_music_switch_waits || return 1
    public_read_mode
    [ "$queue_mode:$queue_resume" = "$refill_mode" ]
}

public_note_exit() {
    # A single bounded record: no song titles, track identifiers or URLs.
    printf '%s %s\n' "$(uptime_seconds)" "$1" >"$state_dir/refill-exit" || :
}

public_pcm_note_finish() {
    local stage code position extra
    { read -r stage code position extra <"$state_dir/public-$1.pcm/finish"; } 2>/dev/null || return 0
    case "$stage" in launch|stream|wait|download|audio|drain) ;; *) return 0;; esac
    case "${code#-}:$position" in *[!0-9:]*|:*|*:) return 0;; esac
    [ -z "$extra" ] || return 0
    printf '%s %s %s %s\n' "$(uptime_millis)" "$stage" "$code" "$position" >"$state_dir/last-pcm-finish" || :
}

public_record_current() {
    local slot="$1" index="$2" file_id
    if [ -d "$state_dir/public-$slot.pcm" ]; then
        public_pcm_state "$slot" && [ "$pcm_phase" = live ] || return 1
        file_id="pcm:$pcm_pid"
    else
    # The stock BusyBox image has ls but does not ship the stat applet.
        file_id=$(LC_ALL=C ls -Lidn "$state_dir/public-$slot.m4a" | awk 'NR==1 && $1 ~ /^[0-9]+$/ && $6 ~ /^[0-9]+$/ && $6+0>0 {print $1 ":" $6}')
    fi
    [ -n "$file_id" ] || return 1
    printf '%s %s %s %s\n' "$public_submission" "$slot" "$index" "$file_id" >"$state_dir/current.new" &&
        mv -f "$state_dir/current.new" "$state_dir/current"
}

# Call after the new track has confirmed progress, with control.lock held.
# Publish ownership before unlinking the old audio; repeat keeps its own slot.
public_commit_slot() {
    local slot="$1" index="$2" retired had_audio=0
    case "$slot" in a) retired=b;; b) retired=a;; *) return 1;; esac
    public_record_current "$slot" "$index" || return 1
    printf '%s\n' "$slot" >"$state_dir/public-slot" || return 1
    public_clear_pending || return 1
    if [ -e "$state_dir/public-$retired.m4a" ] || [ -d "$state_dir/public-$retired.pcm" ]; then had_audio=1; fi
    public_clear_slot "$retired" || return 1
    if [ "$had_audio" = 1 ]; then music_trace slot-released; fi
}

# Call with control.lock held. A TTS handoff, pause, failed query, or
# playing URL may still need the file. Require two stopped snapshots.
public_reclaim_stopped_cache() {
    local info attempt slot="$1" current duck_dir=/tmp/lx06-music-duck active now
    if [ -n "$slot" ]; then
        read -r current <"$state_dir/public-slot" || return 0
        [ "$slot" = "$current" ] || return 0
    fi
    if { read -r active <"$state_dir/public-slot"; } 2>/dev/null && public_pcm_state "$active"; then
        case "$pcm_phase" in
            done|error) ;;
            live)
                now=$(uptime_millis) || return 0
                [ "$((now-pcm_tick))" -ge 8000 ] || return 0
                public_clear_slot "$active" || return 1;;
            *) return 0;;
        esac
    else
      for attempt in 1 2; do
        [ ! -e "$duck_dir/levels" ] && [ ! -e "$duck_dir/stock-levels" ] || return 0
        info=$(status) && player_fields "$info" || return 0
        case "$play_status:$play_type" in 0:|0:3|3:|3:3) ;; *) return 0;; esac
        [ "$attempt" = 2 ] || sleep 0.25
      done
    fi
    [ ! -e "$duck_dir/levels" ] && [ ! -e "$duck_dir/stock-levels" ] || return 0
    public_player_holds_slot a && return 0
    public_player_holds_slot b && return 0
    public_clear_slot a && public_clear_slot b || return 1
    public_clear_pending && public_clear_prepared &&
        rm -f "$state_dir/public-slot" "$state_dir/public-queue" "$state_dir/skip" "$state_dir/last-batch" "$state_dir/current" "$state_dir/ended" "$state_dir/playlist-id" "$state_dir/visited" "$state_dir/history"
}

# A timed-out URL submission can outlive its caller. Allow a replacement
# after the recovery window only if the player positively reports idle.
public_expire_pending() {
    local until now pending
    [ -f "$state_dir/pending-slot" ] || return 0
    read -r until <"$state_dir/pending-until" || return 1
    case "$until" in ''|*[!0-9]*) return 1;; esac
    now=$(uptime_seconds) || return 1
    [ "$now" -ge "$until" ] || return 1
    if read -r pending <"$state_dir/pending-slot" && [ -d "$state_dir/public-$pending.pcm" ]; then
        public_clear_slot "$pending" && public_clear_pending
        return "$?"
    fi
    public_reclaim_stopped_cache '' || return 1
    [ ! -f "$state_dir/pending-slot" ]
}

# Wait without monopolizing the lock needed by the confirmation worker.
# A newer command invalidates this wait before we touch the player.
public_wait_pending() {
    local deadline now
    [ -f "$state_dir/pending-slot" ] || return 0
    now=$(uptime_seconds) || return 1
    deadline=$((now + $1))
    while public_request_current "$public_request"; do
        public_expire_pending && return 0
        now=$(uptime_seconds) || break
        [ "$now" -lt "$deadline" ] || break
        flock -u 9 || return 1
        sleep 0.25
        public_lock_refill || return 1
    done
    return 1
}

# Called with control.lock held. A stock catalog track has a numeric audio
# ID; our local and direct-URL tracks do not. Reclaim only when the player
# positively identifies a stock track, never on an incomplete status read.
public_reclaim_native_cache() {
    public_snapshot || return 1
    case "$play_status:$play_type" in 1:3|2:3) ;; *) return 1;; esac
    [ -n "$play_id" ] || return 1
    public_player_holds_slot a && return 1
    public_player_holds_slot b && return 1
    public_clear_slot a && public_clear_slot b && public_clear_prepared &&
        rm -f "$state_dir/public-slot" "$state_dir/public-queue" "$state_dir/skip" "$state_dir/last-batch" \
            "$state_dir/current" "$state_dir/ended" "$state_dir/playlist-id" "$state_dir/visited" "$state_dir/history"
}

public_player_holds_slot() {
    local slot="$1" file pid fd pids
    case "$slot" in a|b) ;; *) return 1;; esac
    if [ -d "$state_dir/public-$slot.pcm" ]; then
        public_pcm_reader "$slot" && [ "$pcm_phase" = live ]
        return "$?"
    fi
    file="$state_dir/public-$slot.m4a"
    [ -s "$file" ] && [ ! -L "$file" ] || return 1
    pids=$(pidof mediaplayer) || return 1
    for pid in $pids; do
        case "$pid" in ''|*[!0-9]*) continue;; esac
        for fd in /proc/"$pid"/fd/*; do
            [ "$fd" -ef "$file" ] && [ "$(readlink "$fd")" = "$file" ] && return 0
        done
    done
    return 1
}

public_confirm_progress() {
    local info
    if [ -d "$state_dir/public-$1.pcm" ]; then
        public_pcm_reader "$1" && [ "$pcm_phase" = live ] && [ "$pcm_position" -gt 100 ] || return 1
        play_status=1 play_type=3 play_id= play_position=$pcm_position play_duration=$pcm_duration
        return 0
    fi
    info=$(status) && player_fields "$info" || return 1
    [ "$play_status" = 1 ] && [ "$play_type" = 3 ] && [ -z "$play_id" ] || return 1
    # The decoder's duration may differ from the upstream catalog. Require
    # the player to have opened this local file before claiming its progress.
    [ "${play_position:-0}" -gt 100 ] && [ "${play_duration:-0}" -ge "$play_position" ] &&
        public_player_holds_slot "$1"
}

public_pending_matches() {
    local pending id
    { read -r pending <"$state_dir/pending-slot" && [ "$pending" = "$1" ] &&
      read -r id <"$state_dir/pending-id" && [ "$id" = "$2" ]; } 2>/dev/null
}

# Success passes the lock to the caller, which publishes the queue before
# another control can run. Explicit stop remains available while we wait.
public_wait_late() {
    local slot="$1" submission="$3" deadline previous=0 previous_duration= poll_interval=0.5
    [ -z "${refill_skip:-}" ] || poll_interval=0.20
    [ ! -d "$state_dir/public-$slot.pcm" ] || poll_interval=0.10
    [ -n "$submission" ] || return 1
    if [ -n "${4:-}" ]; then
        deadline=$(( $(uptime_seconds) + $4 ))
    else
        { read -r deadline <"$state_dir/pending-until"; } 2>/dev/null || return 1
        case "$deadline" in ''|*[!0-9]*) return 1;; esac
    fi
    while [ "$(uptime_seconds)" -lt "$deadline" ]; do
        sleep "$poll_interval"
        flock -n 9 || continue
        if ! public_pending_matches "$slot" "$submission"; then
            flock -u 9
            return 1
        fi
        if public_confirm_progress "$slot"; then
            if [ "$previous" -gt 0 ] && [ "$previous_duration" = "$play_duration" ] && [ "$play_position" -gt "$previous" ]; then
                public_submission=$submission
                if ! public_started_at=$(uptime_millis); then
                    flock -u 9
                    return 1
                fi
                # Catch a late native media submission as PCM becomes live.
                if [ "$music_entry" != official ] && [ -z "${refill_receipt:-}" ] &&
                   [ -d "$state_dir/public-$slot.pcm" ]; then
                    if _mp_info=$(status) && player_fields "$_mp_info"; then
                        case "$play_status:$play_type" in
                            1:3|1:5|2:3|2:5) stop_player >/dev/null 2>&1 || :;;
                        esac
                    fi
                fi
                music_trace progress
                return 0
            fi
            previous=$play_position previous_duration=$play_duration
        else
            previous=0
        fi
        flock -u 9
    done
    return 1
}

# Only the worker for this exact submission may retire it. An old worker
# can wake after a stop or replacement has already reused the same slot.
public_complete_pending() {
    public_wait_late "$1" "$2" "$3" && return 0
    public_lock_refill || return 1
    if public_pending_matches "$1" "$3"; then
        public_note_exit unconfirmed-start
        if public_expire_pending; then
            music_trace pending-released
            music_stock_light off || :
        fi
    fi
    flock -u 9
    return 1
}

public_read_player_key() {
    # A snapshot without a usable identity is not permission to stop a player.
    case "$play_status:$play_type" in
        0:|0:3|3:|3:3) current_player_key=idle;;
        1:3|2:3)
            # The stock player can keep its active state while decoder metadata
            # is unavailable. A zero duration does not identify another song.
            [ -n "$play_position" ] && [ "${play_duration:-0}" -gt 0 ] || return 1
            current_player_key="$play_status:$play_id:$play_duration";;
        *) return 1;;
    esac
}

public_player_key() {
    local current_player_key
    public_read_player_key && printf '%s\n' "$current_player_key"
}

public_can_replace() {
    local key="$1" position="$2" stamp="$3" current now elapsed ended_receipt ended_at
    current=$(public_player_key) || return 1
    if [ "${public_proven_eof:-0}" = 1 ]; then
        # Only the owned refill worker can prove this terminal snapshot.
        # The decoder can change status at EOF without changing the track.
        case "$key" in
            idle) [ "$current" = idle ];;
            [12]::*)
                [ "$position" -ge "${key##*:}" ] &&
                    { [ "$current" = idle ] ||
                      { [ "${current#*:}" = "${key#*:}" ] && [ "$play_position" = "$position" ]; }; };;
            *) return 1;;
        esac
        return $?
    fi
    if [ "$current" = idle ]; then
        [ "$key" = idle ] && return 0
        [ "${key%%:*}" = 1 ] || return 1
        # The refill worker can attest natural EOF only for the same track.
        if [ "${public_automatic:-0}" != 1 ]; then
            [ "${public_guard_receipt:-}" ] && public_read_receipt &&
                [ "$public_receipt" = "$public_guard_receipt" ] || return 1
            if { read -r ended_receipt ended_at <"$state_dir/ended"; } 2>/dev/null &&
                [ "$ended_receipt" = "$public_guard_receipt" ] && [ "$ended_at" -ge "$stamp" ]; then
                return 0
            fi
        fi
        now=$(uptime_millis) || return 1
        public_track_ended "${key##*:}" "$position" "$((now - stamp))"
        return $?
    fi
    [ "$current" = "$key" ] && [ "$key" != idle ] || return 1
    if [ "$play_status" = 2 ]; then
        [ "$play_position" = "$position" ]
    else
        # A running URL can restart with the same duration. A backward jump
        # is not a continuation of the snapshot we authorized.
        now=$(uptime_millis) || return 1
        elapsed=$((now - stamp))
        [ "$elapsed" -ge 0 ] && [ "$play_position" -ge "$position" ] &&
            [ "$((play_position - position))" -le "$((elapsed + 1500))" ]
    fi
}

public_snapshot() {
    local info slot now
    if { read -r slot <"$state_dir/public-slot"; } 2>/dev/null && [ -d "$state_dir/public-$slot.pcm" ]; then
        play_status=3 play_type=3 play_id= play_duration=0 play_position=0
        if public_pcm_state "$slot" && [ "$pcm_phase" = live ] && now=$(uptime_millis) &&
           [ "$((now-pcm_tick))" -lt 5000 ]; then
            play_status=1 play_position=$pcm_position play_duration=$pcm_duration
        fi
        return 0
    fi
    info=$(status) && player_fields "$info"
}

public_guard_replacement() {
    public_guard_key=$(public_player_key) || return 1
    public_guard_position=$play_position
    public_guard_stamp=$(uptime_millis)
    public_guard_receipt=
    if [ "${public_automatic:-0}" != 1 ] && [ "${public_guard_key%%:*}" = 1 ] &&
        [ -z "$play_id" ] && public_read_receipt; then
        public_guard_receipt=$public_receipt
    fi
    [ -n "$public_guard_stamp" ]
}

# Official speech can report playing with neither a media type nor any
# track fields. Download while that speech plays. Afterward, replace only
# an idle player or the same owned file that resumed after the reply.
public_unidentified_speech() {
    [ "$music_entry" = official ] || return 1
    case "$play_status:$play_type:$play_id:$play_position:$play_duration" in
        1::::|1:1:*) return 0;;
    esac
    return 1
}

public_wait_idle_guard() {
    local deadline now slot
    now=$(uptime_millis) || return 1
    deadline=$((now + 8000))
    while public_request_current "$public_request"; do
        if public_snapshot; then
            if [ "$(public_player_key)" = idle ]; then public_guard_replacement; return $?; fi
            if [ -n "${deferred_receipt:-}" ] && public_read_receipt &&
               [ "$public_receipt" = "$deferred_receipt" ] &&
               read -r slot <"$state_dir/public-slot" && public_player_holds_slot "$slot"; then
                public_guard_replacement && return 0
            fi
            public_unidentified_speech || return 1
        fi
        now=$(uptime_millis) && [ "$now" -lt "$deadline" ] || return 1
        flock -u 9 || return 1
        sleep 0.4
        public_lock_refill || return 1
        [ ! -e "$state_dir/pending-slot" ] || return 1
    done
    return 1
}

public_dialog_busy() {
    local name stamp now= age limit
    [ ! -e /tmp/lx06-music-duck/levels ] && [ ! -e /tmp/lx06-music-duck/stock-levels ] || return 0
    for name in pcm-stock-focus pcm-stock-effects; do
        # A stale stock animation must not starve the catalog. The actual
        # wake/assistant gain lease still defers background network work.
        [ "${1:-0}" != 1 ] || [ "$name" != pcm-stock-effects ] || continue
        { read -r stamp <"$state_dir/$name"; } 2>/dev/null || continue
        case "$stamp" in ''|0*|*[!0-9]*) continue;; esac
        [ "${#stamp}" -le 10 ] || continue
        [ -n "$now" ] || now=$(uptime_seconds) || return 1
        age=$((now - stamp))
        case "$name" in pcm-stock-focus) limit=120;; *) limit=3;; esac
        [ "$age" -lt 0 ] || [ "$age" -ge "$limit" ] || return 0
    done
    return 1
}

public_music_switch_waits() {
    local slot
    if { read -r slot <"$state_dir/public-slot"; } 2>/dev/null && [ -d "$state_dir/public-$slot.pcm" ]; then return 1; fi
    public_dialog_busy
}

public_prepare_player() {
    public_snapshot || return 1
    public_can_replace "$public_guard_key" "$public_guard_position" "$public_guard_stamp" || return 1
    [ "${public_automatic:-0}" != 1 ] || ! public_dialog_busy || return 1
    case "$play_status" in
        0|3)
            if [ -z "${refill_receipt:-}" ] && [ -n "${deferred_receipt:-}" ] && [ "${budget_release:-0}" = 0 ]; then
                music_trace replacement-stopped
            fi;;
        1|2)
            # The OEM player may apply a stop even when its reply times out.
            stop_player >/dev/null 2>&1 || :
            stopped_status || return 1
            [ -n "${refill_receipt:-}" ] || music_trace replacement-stopped;;
        *) return 1;;
    esac
}

# If both complete files cannot fit within the download budget, free the
# verified old file and try once more. Wrong tracks and TTS are never stopped.
public_make_room_for_pick() {
    local old_slot
    if [ -n "${refill_receipt:-}" ]; then
        [ -n "${refill_skip:-}" ] && public_refill_can_commit || return 1
    else
        [ -n "${deferred_receipt:-}" ] && public_wait_idle_guard &&
            public_read_receipt && [ "$public_receipt" = "$deferred_receipt" ] || return 1
    fi
    read -r old_slot <"$state_dir/public-slot" || return 1
    case "$old_slot" in a|b) ;; *) return 1;; esac
    public_prepare_player || return 1
    public_player_holds_slot "$old_slot" && return 1
    public_clear_slot "$old_slot" || return 1
    music_trace replacement-budget-release
    public_snapshot && [ "$(public_player_key)" = idle ] && public_guard_replacement
}

# Only the legacy file player needs early release for its download budget.
# A live PCM stream keeps playing until public_start_pcm has a ready candidate.
public_stop_owned_for_new_pick() {
    local old_slot
    [ -n "$deferred_receipt" ] && public_request_current "$public_request" &&
        public_read_receipt && [ "$public_receipt" = "$deferred_receipt" ] &&
        { read -r old_slot <"$state_dir/public-slot"; } 2>/dev/null || return 1
    case "$old_slot" in a|b) ;; *) return 1;; esac
    [ ! -d "$state_dir/public-$old_slot.pcm" ] || return 1
    public_snapshot || return 1
    case "$play_status:$play_type:$play_id" in 1:3:|2:3:) ;; *) return 1;; esac
    public_player_holds_slot "$old_slot" && public_guard_replacement && public_prepare_player || return 1
    public_player_holds_slot "$old_slot" && return 1
    public_clear_slot "$old_slot" && rm -f "$state_dir/skip" "$state_dir/ended" || return 1
    music_trace replacement-early-release
    public_snapshot && [ "$(public_player_key)" = idle ] && public_guard_replacement
}

public_replacement_needs_room() {
    local limit
    [ -n "${refill_skip:-}${deferred_receipt:-}" ] || return 1
    case "$1" in ''|0*|*[!0-9]*) return 1;; esac
    [ "${#1}" -le 6 ] || return 1
    if ! limit=$(public_download_limit); then return 0; fi
    # Use a conservative size estimate for the accepted AAC renditions.
    # If even 64 kbit/s would exceed the budget, avoid failing a full transfer.
    [ "$limit" -lt "$(($1 * 8))" ]
}

public_admit_deferred() {
    [ "${deferred_guard:-0}" = 1 ] || return 0
    if ! public_wait_idle_guard; then
        music_trace guard-refused
        return 1
    fi
    deferred_guard=0
    music_trace guard-ready
}

public_publish_pending() {
    read -r public_submission </proc/sys/kernel/random/uuid || return 1
    [ -n "$public_submission" ] &&
        printf '%s\n' "$public_submission" >"$state_dir/pending-id" &&
        printf '%s\n' "$(( $(uptime_seconds) + 30 ))" >"$state_dir/pending-until" &&
        printf '%s\n' "$1" >"$state_dir/pending-slot"
}

# Compare with the wake that handed off this request before touching stock audio.
public_official_wake_current() {
    local current
    [ -n "$official_play_wake" ] &&
        { IFS= read -r current </tmp/lx06-native-wake; } 2>/dev/null &&
        [ "$current" = "$official_play_wake" ]
}

public_start_pcm() {
    local row="$1" slot="$2" id="$3" duration="$4" binary="$5" hint_cid="${6:-}" directory old_slot result=0 admissible=0
    directory=$(mktemp -d "$state_dir/pcm.XXXXXXXX") || return 1
    flock -u 9
    music_trace pcm-prepare-start
    public_pcm_prepare_job "$id" "$duration" "$directory" "$binary" "$hint_cid" || result=$?
    [ "$result" != 0 ] || music_trace pcm-prepare-ready
    if ! public_lock_refill; then public_pcm_remove_path "$directory" || :; return 5; fi
    if [ -n "${refill_receipt:-}" ]; then
        public_refill_can_commit && admissible=1
    elif public_request_current "$public_request" && [ ! -e "$state_dir/pending-slot" ]; then
        admissible=1
    fi
    if [ "$admissible" != 1 ] || [ "$result" != 0 ]; then
        public_pcm_remove_path "$directory" || :
        [ "$admissible" = 1 ] || return 5
        return "$result"
    fi
    if [ ! -s "$directory/audible" ] || ! public_pcm_reader_path "$directory" || [ "$pcm_phase" != ready ]; then
        public_pcm_remove_path "$directory" || :
        return 1
    fi
    old_slot=
    { read -r old_slot <"$state_dir/public-slot"; } 2>/dev/null || :
    case "$old_slot" in a|b|'') ;; *) public_pcm_remove_path "$directory" || :; return 4;; esac
    if [ -n "$old_slot" ] && [ -d "$state_dir/public-$old_slot.pcm" ]; then
        # Never send a stop to the native player while it may be speaking.
        public_clear_slot "$old_slot" || { public_pcm_remove_path "$directory" || :; return 4; }
    elif [ "$music_entry" != official ] || [ -n "${refill_receipt:-}" ]; then
        if ! public_snapshot; then
            public_pcm_remove_path "$directory" || :
            return 4
        fi
        if [ "$play_type" = 3 ] && [ "$play_status" = 1 ] &&
           { ! public_guard_replacement || ! public_prepare_player; }; then
            public_pcm_remove_path "$directory" || :
            return 4
        fi
    fi
    # Non-official requests retain the existing native-player handoff.
    if [ "$music_entry" != official ] && [ -z "${refill_receipt:-}" ]; then
        if _mp_info=$(status) && player_fields "$_mp_info"; then
            case "$play_status" in
                1|2)
                    stop_player >/dev/null 2>&1 || :
                    stopped_status >/dev/null 2>&1 || :
                    ;;
            esac
        fi
    fi
    if ! public_clear_slot "$slot" || ! mv "$directory" "$state_dir/public-$slot.pcm"; then
        public_pcm_remove_path "$directory" || :
        return 4
    fi
    if ! public_publish_pending "$slot"; then
        public_clear_pending || :
        public_clear_slot "$slot" || :
        return 4
    fi
    if [ -n "${refill_skip:-}" ] && [ "${skip_action:-}" != replay ]; then public_announce_skip "$row"; fi
    if { [ "$music_entry" = official ] && [ -z "${refill_receipt:-}" ] &&
         ! public_official_wake_current; } || ! : >"$state_dir/public-$slot.pcm/activate"; then
        public_clear_pending || :
        public_clear_slot "$slot" || :
        return 4
    fi
    music_trace submitted
    [ -z "${refill_receipt:-}" ] || return 2
    flock -u 9
    public_wait_late "$slot" "$row" "$public_submission" 5 && return 0
    public_lock_refill || return 5
    public_pending_matches "$slot" "$public_submission" || return 5
    return 2
}

public_start() {
    local row="$1" slot="$2" reuse="${3:-}" url duration source digest file playback_url request download id attempt binary hint_cid=
    local budget_release="${deferred_released:-0}"
    [ ! -f "$state_dir/pending-slot" ] || return 2
    IFS="$tab" read -r url duration source _ _ _ digest <<EOF
$row
EOF
    case "$source:$url" in
        哔哩哔哩:bilibili:*|抖音:douyin-aac:*) ;;
        *) return 1;;
    esac
    case "$digest" in ''|*[!0-9]*) ;; *) hint_cid=$digest;; esac
    if [ "$source" = 哔哩哔哩 ] && binary=$(public_pcm_binary); then
        public_start_pcm "$row" "$slot" "${url#bilibili:}" "$duration" "$binary" "$hint_cid"
        return "$?"
    fi
    if [ "$source" = 抖音 ] && [ "${url#douyin-aac:}" != "$url" ] && binary=$(public_pcm_binary); then
        public_start_pcm "$row" "$slot" "$url" "$duration" "$binary" ""
        return "$?"
    fi
    [ "$source" = 哔哩哔哩 ] || return 1
    [ "${public_live_lane:-0}" != 1 ] || return 1
    file="$state_dir/public-$slot.m4a"
    playback_url="file://$file"
    if [ "$reuse" = repeat ]; then
        [ -s "$file" ] && [ ! -L "$file" ] && [ -O "$file" ] || return 1
    fi
    if [ -z "$reuse" ]; then
        public_clear_prepared || return 1
        if [ "$budget_release" = 0 ] && public_replacement_needs_room "$duration"; then
            public_make_room_for_pick || return 3
            deferred_guard=0
            budget_release=1
        fi
        for attempt in 1 2; do
            public_stage=$(mktemp "$state_dir/refill.XXXXXXXX") || return 1
            flock -u 9
            download=0
            public_network public_download_stage "${url#bilibili:}" "$duration" "$public_stage" || download=$?
            if ! public_lock_refill; then public_drop_stage; return 5; fi
            if [ -n "${refill_receipt:-}" ]; then
                public_refill_can_commit || { public_drop_stage; return 5; }
            elif ! public_request_current "$public_request" || [ -e "$state_dir/pending-slot" ]; then
                public_drop_stage; return 5
            fi
            [ "$download" != 0 ] || break
            public_drop_stage
            [ "$download" = 3 ] && [ "$attempt" = 1 ] && [ "$budget_release" = 0 ] &&
                public_make_room_for_pick ||
                return "$download"
            deferred_guard=0
            budget_release=1
        done
        if [ -z "${refill_receipt:-}" ] && [ -n "${deferred_receipt:-}" ]; then
            music_trace replacement-ready
        fi
        public_admit_deferred || { public_drop_stage; return 4; }
        public_clear_slot "$slot" && mv -f "$public_stage" "$file" || { public_drop_stage; return 1; }
        public_stage=
    fi
    . /usr/share/libubox/jshn.sh
    json_init
    json_add_string url "$playback_url"
    json_add_int type 3
    json_add_string media common
    json_add_string src lx06
    request=$(json_dump)
    # A URL submission can wait behind an active stock playlist. Release the
    # old player before opening the next URL.
    public_prepare_player || { music_trace prepare-refused; return 4; }
    # A late ubus reply does not cancel the submitted URL. Keep the file
    # until the stock player either shows this stream or exhausts the check.
    public_publish_pending "$slot" || return 4
    music_trace submitted
    ubus -t 3 call mediaplayer player_play_url "$request" >/dev/null || :
    # The pending ID fences confirmation while control is unlocked.
    [ -z "${refill_receipt:-}" ] || return 2
    flock -u 9
    public_wait_late "$slot" "$row" "$public_submission" 6 && return 0
    public_lock_refill || return 5
    { read -r id <"$state_dir/pending-id"; } 2>/dev/null && [ "$id" = "$public_submission" ] || return 5
    # The caller arranges bounded late confirmation while retaining both files.
    return 2
}

refill_running() {
    services=$(ubus -t 1 call service list '{"name":"lx06-online-music"}') || return 1
    [ "$(get "$services" '@["lx06-online-music"].instances.refill.running')" = true ]
}

note_batch() {
    # A single bounded receipt in RAM, with no track IDs or song titles.
    count=$(printf '%s\n' "$2" | wc -l)
    printf '%s %s\n' "$1" "$count" >"$state_dir/last-batch"
}

start_music_worker() {
    local argument request attempt poll
    . /usr/share/libubox/jshn.sh
    case "$installed_script" in /data/lx06/apps/*.sh) ;; *) return 1;; esac
    json_init
    json_add_string name "$service_name"
    json_add_object instances
    json_add_object refill
    json_add_array command
    for argument in /bin/sh "$installed_script" "$@"; do json_add_string '' "$argument"; done
    json_close_array
    json_close_object
    json_close_object
    request=$(json_dump) || return 1
    music_trace worker-request
    for attempt in 1 2; do
        # procd may accept the service even if ubus loses its reply.
        ubus -t 1 call service set "$request" >/dev/null 2>&1 || :
        for poll in 1 2 3 4 5 6 7 8 9 10 11 12; do
            if refill_running; then music_trace worker-running; return 0; fi
            sleep 0.2
        done
    done
    music_trace worker-launch-timeout
    return 1
}

# Preserve existing queue lines (1..keep_n) in exact order; deduplicate by track ID,
# exact title|artist, and BusyBox UTF-8-safe normalized core title; append up to max_add rows.
public_dedup_append_rows() {
    local keep_n="${1:-1}" seed="${2:-0}" max_add="${3:-0}"
    STORY_REQUEST="$story_requested" KEEP_N="$keep_n" SEED="$seed" MAX_ADD="$max_add" awk -F '\t' '
        function storykey(t,     a,b,u) {
            t=tolower(t)
            gsub(/《|》|【|】|（|）|，|。|！|？|：|；|、|·|—|“|”|「|」|～|『|』/, "", t)
            gsub(/[[:space:]().,!?:;_~|"-]/, "", t)
            gsub(/完整版|高清版|有声版|配音版|原版/, "", t)
            sub(/儿童故事$/, "", t)
            u=t
            sub(/^(贝瓦|宝宝巴士|凯叔)?(经典)?(儿童故事|睡前故事|童话故事|绘本故事|儿童绘本|成语故事大全|成语故事|寓言故事|讲故事)+/, "", u)
            sub(/(的故事|儿童故事|睡前故事|绘本故事)$/, "", u)
            if(u!="") t=u
            return t
        }
        function episode(t) {
            return t ~ /第([0-9]|零|一|二|三|四|五|六|七|八|九|十|百|两)+(集|话|章|回|部|季|篇)/ || t ~ /(上集|下集|上篇|下篇|上部|下部|[0-9]+)$/
        }
        function aliasof(t,w, x) {
            if (w=="" || length(w)<6 || episode(t)) return 0
            if (index(t,w)) return 1
            x=t
            sub(/学/,"",x)
            return length(w)>=12 && x==w
        }
        function invalid(t) {
            return t ~ /评论区|免费获取|加微信|私信|领取/ || t ~ /^(儿童|睡前|童话|成语|寓言|神话|恐龙|历史|动物|绘本|民间|科普|宝宝|晚安)?故事$/ 
        }
        BEGIN {
            keep = ENVIRON["KEEP_N"] + 0
            seed = ENVIRON["SEED"] + 0
            max_add = ENVIRON["MAX_ADD"] + 0
            want=storykey(ENVIRON["STORY_REQUEST"])
            n = 0; m = 0
        }
        NF >= 6 && $6 == "full" && ($1 ~ /^bilibili:BV/ || $1 ~ /^douyin-aac:[0-9]+$/) {
            r = $1 "\t" $2 "\t" $3 "\t" $4 "\t" $5 "\tfull\t"
            tk = tolower($4 "|" $5)
            nt=storykey($4)
            if (n < keep) {
                seen[$1]=1
                seen_nt[nt]=1
                if(match(nt,/第[0-9]+(集|章|回|话)/)){
                    seriesname=substr(nt,1,RSTART-1)
                    snum=substr(nt,RSTART+length("第"))+0
                    if(seriesname!="" && snum>lastno[seriesname]) lastno[seriesname]=snum
                }
                kept[++n]=r
            } else {
                if (seen[$1]++ || nt=="" || seen_nt[nt]++ || aliasof(nt,want)) next
                if (invalid($4)) next
                if (episode(nt)) {
                    group=nt
                    sub(/第([0-9]|零|一|二|三|四|五|六|七|八|九|十|百|两)+(集|话|章|回|部|季|篇).*$|[0-9]+$|上集$|下集$|上篇$|下篇$|上部$|下部$/,"",group)
                    seq=0
                    if (match(nt,/第[0-9]+/)) seq=substr(nt,RSTART+length("第"),RLENGTH-length("第"))+0
                    else if (match(nt,/[0-9]+$/)) seq=substr(nt,RSTART)+0
                    else if(nt~/上集$|上篇$|上部$/) seq=1
                    else if(nt~/下集$|下篇$|下部$/) seq=2
                    if(seq && group!="" && lastno[group]>=seq) next
                    ++ns
                    pos=ns
                    if(seq && group!="") for(z=1;z<ns;z++) if(series[z]==group && number[z]>seq){pos=z;break}
                    for(z=ns;z>pos;z--){serial[z]=serial[z-1]; series[z]=series[z-1]; number[z]=number[z-1]}
                    serial[pos]=r;series[pos]=group;number[pos]=seq
                    continue
                }
                rest[++m] = r
            }
        }
        END {
            if (n == 0) exit 1
            for (i = 1; i <= n; i++) print kept[i]
            if (seed > 0 && m > 1) {
                for (i = m; i > 1; i--) {
                    seed=(seed*48271)%2147483647
                    j=int(seed/2147483647*i)+1
                    t = rest[i]; rest[i] = rest[j]; rest[j] = t
                }
            }
            lim = 100 - n
            if (max_add > 0 && lim > max_add) lim = max_add
            for(i=1;i<=ns && lim>0;i++) {print serial[i]; lim--}
            if (m > lim) m = lim
            for (i = 1; i <= m; i++) print rest[i]
        }
    '
}

story_initial_queue() {
    local first="$1" tail="$2" story_requested= seed
    [ "$scope" != story ] || story_requested=$selection
    seed=$(music_random_seed) || seed=29
    { printf '%s\n' "$first"; printf '%s\n' "$tail" "$page_extra" | story_filter_played "$story_requested"; } |
        public_dedup_append_rows 1 "$((seed+1))" 15
}

public_finish_started_track() {
    local first="$1" remaining="$2" slot="$3" first_clean first_cid tracks source title singer quality continuation='已安排续播。'
    IFS="$tab" read -r _ _ _ _ _ _ first_cid <<EOF
$first
EOF
    case "$first_cid" in ''|*[!0-9]*) first_cid=;; esac
    first_clean=$(bili_sanitize_queue_row "$first")
    bili_cache_save "$first_clean" "$first_cid" || :
    tracks=$(story_initial_queue "$first_clean" "$remaining") || tracks=$first_clean
    [ -n "$tracks" ] || tracks=$first_clean
    stop_refill
    public_commit_slot "$slot" 1 || return 4
    story_mark_played "$first_clean" "$selection" || :
    case "$scope" in
        random|chart|theme)
            { printf '%s\n' "$first_clean"; head -n 15 "$state_dir/last-mixed-pick" 2>/dev/null || :; } >"$state_dir/last-mixed-pick.new" &&
                mv -f "$state_dir/last-mixed-pick.new" "$state_dir/last-mixed-pick" || :;;
    esac
    # The request is complete; its still-live caller must not block the worker.
    rm -f "$state_dir/play-request"
    if ! public_begin_queue "$tracks" ||
       ! start_music_worker --music-public-refill "$play_duration" "$play_position" "$public_started_at" "$public_submission" \
            "$scope" "${selection:-}" "${artist:-}" "${request_text:-}"; then
        continuation='续播暂未就绪。'
    else
        music_trace queue-published
    fi
    if [ "${LX06_MCP_SESSION:-0}" = 1 ]; then
        /bin/wakeup.sh --lx06-music-start >/dev/null 2>&1 || :
    else
        music_stock_light "$play_position" || :
    fi
    IFS="$tab" read -r _ _ source title singer quality _ <<EOF
$first_clean
EOF
    music_log "已起播 入口=$music_entry 源=$source 歌手=${singer:--} 歌名=$title 歌单曲目=$(printf '%s\n' "$tracks" | wc -l)"
    json_init
    json_add_int code 0
    json_add_int end_dialog 1
    json_add_string quality "$quality"
    json_add_string message "已从 $source 开始讲《$title》。$continuation"
    json_dump
}

begin_public_playlist() {
    local tracks="$1" first first_clean previous slot result attempts=0 remaining next
    local attempt_limit=3 page_extra=
    case "$tracks" in
        *"$newline#story-page$newline"*)
            page_extra=${tracks#*"$newline#story-page$newline"}
            tracks=${tracks%%"$newline#story-page$newline"*};;
    esac
    previous=$(cat "$state_dir/public-slot" 2>/dev/null || :)
    case "$previous" in a) slot=b;; *) slot=a;; esac
    [ "${#tracks}" -le 8191 ] || return 1
    remaining=$tracks
    while [ -n "$remaining" ] && [ "$attempts" -lt "$attempt_limit" ]; do
        first=${remaining%%"$newline"*}
        next=${remaining#*"$newline"}
        [ "$next" != "$remaining" ] || next=
        [ "$(printf '%s\n' "$first" | cut -f6)" = full ] || { remaining=$next; continue; }
        if public_start "$first" "$slot"; then break; else result=$?; fi
        if [ "$result" = 2 ]; then
            # The old worker must not mistake this slot for its own next track.
            stop_refill
            first_clean=$(bili_sanitize_queue_row "$first")
            if printf '%s\n' "$scope" "${selection:-}" "${artist:-}" "${request_text:-}" "${from_cache:-0}" >"$state_dir/pending-scope" &&
               story_initial_queue "$first_clean" "$next" >"$state_dir/pending-queue"; then
                start_music_worker --music-pending-refill "$slot" "$public_submission" || :
            fi
        fi
        case "$result" in 2|5) ;; *) public_clear_slot "$slot";; esac
        case "$result" in 1|10) ;; *) return "$result";; esac
        attempts=$((attempts + 1))
        remaining=$next
    done
    [ -n "$remaining" ] && [ "$attempts" -lt "$attempt_limit" ] || return 1
    public_finish_started_track "$first" "$remaining" "$slot"
}

public_write_queue() {
    local rows="$1"
    [ -n "$rows" ] && [ "${#rows}" -le 40000 ] || return 1
    printf '%s\n' "$rows" >"$state_dir/public-queue.new" &&
        mv -f "$state_dir/public-queue.new" "$state_dir/public-queue"
}

public_begin_queue() {
    public_clear_prepared
    if [ "$from_cache" = 1 ]; then
        printf '%s\n' "$public_submission" >"$state_dir/story-cache-start" || :
    fi
    rm -f "$state_dir/skip" "$state_dir/visited" "$state_dir/playlist-id" "$state_dir/history" "$state_dir/build-online-round"
    printf 'story\n' >"$state_dir/owner" 2>/dev/null || :
    case "${scope:-}" in
        theme|random|chart)
            printf 'shuffle shuffle\n' >"$state_dir/mode.new" && mv -f "$state_dir/mode.new" "$state_dir/mode" || :;;
        story|album)
            printf 'ordered ordered\n' >"$state_dir/mode.new" && mv -f "$state_dir/mode.new" "$state_dir/mode" || :;;
    esac
    printf '1\n' >"$state_dir/visited" && public_write_queue "$1" &&
        printf '%s\n' "$public_submission" >"$state_dir/playlist-id" || return 1
    note_batch public "$1"
}

public_playlist_owns() {
    local generation
    { read -r generation <"$state_dir/playlist-id"; } 2>/dev/null && [ "$generation" = "$1" ]
}

# Search pages independently so a new foreground request can take priority.
# Only publish once: it is then safe to refer to tracks by index.
public_catalog_merge() {
    local tmp
    tmp=$(cat)
    case "$tmp" in
        *douyin-aac:*)
            printf '%s\n' "$tmp" | SEED="${queue_shuffle_seed:-0}" awk -F '\t' '
                BEGIN { seed = ENVIRON["SEED"] + 0; if (seed > 0) srand(seed); n = 0 }
                NF >= 6 && $6 == "full" && ($1 ~ /^bilibili:BV/ || $1 ~ /^douyin-aac:[0-9]+$/) {
                    if (seen[$1]++) next
                    tk = tolower($4 "|" $5)
                    if (n > 0 && seen_t[tk]++) next
                    seen_t[tk] = 1
                    r = $1 "\t" $2 "\t" $3 "\t" $4 "\t" $5 "\tfull\t"
                    if (n == 0) { first = r; n = 1 } else { rest[++m] = r; n++ }
                }
                END {
                    if (n == 0) exit 1
                    print first
                    if (seed > 0) {
                        for (i = m; i > 1; i--) {
                            j = int(rand() * i) + 1
                            t = rest[i]; rest[i] = rest[j]; rest[j] = t
                        }
                    }
                    lim = m > 30 ? 30 : m
                    for (i = 1; i <= lim; i++) print rest[i]
                }
            '
            return "$?"
            ;;
    esac
    if [ -n "${queue_shuffle_seed:-}" ]; then
        printf '%s\n' "$tmp" | bili_parser --merge-shuffle "$queue_shuffle_seed"
    else
        printf '%s\n' "$tmp" | bili_parser --merge
    fi
}

public_build_queue() (
    local story_requested= page_tail=
    local generation="$1" first="$2" orig_scope="$3" scope="$3" selection="$4" artist="$5" request_text="$6" init_total="${7:-1}" build_round="${8:-1}"
    local input output rows= rc=0 attempt queue_shuffle_seed=0 q_src_mode new_total local_rows= online_round=0 refill_src=local
    case "$init_total" in ''|*[!0-9]*|0) init_total=1;; esac
    case "$build_round" in ''|*[!0-9]*|0) build_round=1;; esac
    exec 9>&-
    printf '%s\n' "$$" >"$state_dir/build.pid" 2>/dev/null || :
    case "$scope" in
        story) story_requested=$selection; scope=theme; selection=儿童故事;;
        theme) ;;
        *) rm -f "$state_dir/build.pid"; return 0;;
    esac
    renice 12 "$$" >/dev/null 2>&1 || :
    queue_shuffle_seed=$(music_random_seed 2>/dev/null || printf 29)
    queue_shuffle_seed=$((queue_shuffle_seed+1))
    input=$(mktemp "$state_dir/catalog.XXXXXXXX") || { rm -f "$state_dir/build.pid"; return 1; }
    output="$input.out"
    trap 'rm -f "$input" "$output" "$state_dir/build.pid"' EXIT
    trap 'exit 0' TERM INT HUP
    if [ -s "$state_dir/public-queue" ] && [ "$(wc -l <"$state_dir/public-queue")" = "$init_total" ]; then
        cat "$state_dir/public-queue" >"$input" || return 1
    else
        printf '%s\n' "$first" >"$input" || return 1
        init_total=1
    fi
    q_src_mode=$(music_source_priority_mode)
    new_total=$init_total
    # A title hit from disk had no search response. Only fetch its page as the queue runs out.
    if [ "$orig_scope" = story ] && [ "$init_total" = 1 ] && [ "$build_round" = 1 ] &&
       [ "$(cat "$state_dir/story-cache-start" 2>/dev/null)" = "$generation" ] &&
       public_playlist_owns "$generation"; then
        local platform=
        case "$first" in
            douyin-aac:*) douyin_account_ready && ! douyin_in_cooldown && platform=douyin;;
            bilibili:*) bili_account_ready && ! bili_in_cooldown && platform=bili;;
        esac
        if [ -n "$platform" ]; then
            rows=$(public_background=1 public_catalog_job=1 public_network story_page_matches story_search_title "$platform" "$story_requested") || rows=
            if [ -n "$rows" ]; then
                { cat "$input"; printf '%s\n' "$rows" | story_filter_played "$story_requested"; } |
                    public_dedup_append_rows "$init_total" "$queue_shuffle_seed" 15 >"$output" || return 1
                new_total=$(wc -l <"$output")
                [ "$new_total" -le "$init_total" ] || refill_src=page
            fi
        fi
    fi
    if [ "$new_total" -le "$init_total" ] &&
       local_rows=$(story_cache_zero_search_unplayed "$selection" "$q_src_mode" 2>/dev/null) && [ -n "$local_rows" ]; then
        { cat "$input"; printf '%s\n' "$local_rows"; } | public_dedup_append_rows "$init_total" "$queue_shuffle_seed" 4 >"$output" || return 1
        new_total=$(wc -l <"$output")
    fi
    # Step B (strictly 1 cross-platform online search ONLY if local unplayed cache yielded 0 new stories):
    if [ "$new_total" -le "$init_total" ]; then
        refill_src=online
        online_round=$(cat "$state_dir/build-online-round" 2>/dev/null || printf 0)
        case "$online_round" in ''|*[!0-9]*) online_round=0;; esac
        if [ "$online_round" -ge 6 ]; then
            music_trace catalog-single-track
            return 0
        fi
        online_round=$((online_round + 1))
        printf '%s\n' "$online_round" >"$state_dir/build-online-round" 2>/dev/null || :
        attempt=0
        while [ "$attempt" -lt 12 ]; do
            attempt=$((attempt + 1))
            public_playlist_owns "$generation" || return 0
            rc=0
            rows=
            case "$q_src_mode" in
                douyin_only)
                    if ! douyin_in_cooldown; then
                        rows=$(public_background=1 public_catalog_job=1 public_network story_douyin_catalog "$((online_round + 1))") || rc=$?
                    fi;;
                bili_only)
                    if ! bili_in_cooldown; then
                        rows=$(public_background=1 public_catalog_job=1 public_network story_bili_catalog "$online_round") || rc=$?
                    fi;;
                douyin_first)
                    # Odd online refill rounds -> Bilibili first (maximizes Douyin spacing!); even -> Douyin.
                    if [ $((online_round % 2)) -eq 1 ] && bili_account_ready && ! bili_in_cooldown; then
                        rows=$(public_background=1 public_catalog_job=1 public_network story_bili_catalog "$(( (online_round + 1) / 2 ))") || rc=$?
                        if [ -z "$rows" ] && [ "$rc" != 5 ] && douyin_account_ready && ! douyin_in_cooldown; then
                            rc=0
                            rows=$(public_background=1 public_catalog_job=1 public_network story_douyin_catalog "$((online_round + 1))") || rc=$?
                        fi
                    elif douyin_account_ready && ! douyin_in_cooldown; then
                        rows=$(public_background=1 public_catalog_job=1 public_network story_douyin_catalog "$((online_round + 1))") || rc=$?
                        if [ -z "$rows" ] && [ "$rc" != 5 ] && bili_account_ready && ! bili_in_cooldown; then
                            rc=0
                            rows=$(public_background=1 public_catalog_job=1 public_network story_bili_catalog "$online_round") || rc=$?
                        fi
                    elif bili_account_ready && ! bili_in_cooldown; then
                        rows=$(public_background=1 public_catalog_job=1 public_network story_bili_catalog "$online_round") || rc=$?
                    fi;;
                *)
                    if [ $((online_round % 2)) -eq 0 ] && douyin_account_ready && ! douyin_in_cooldown; then
                        rows=$(public_background=1 public_catalog_job=1 public_network story_douyin_catalog "$((online_round / 2 + 1))") || rc=$?
                        if [ -z "$rows" ] && [ "$rc" != 5 ] && bili_account_ready && ! bili_in_cooldown; then
                            rc=0
                            rows=$(public_background=1 public_catalog_job=1 public_network story_bili_catalog "$online_round") || rc=$?
                        fi
                    elif bili_account_ready && ! bili_in_cooldown; then
                        rows=$(public_background=1 public_catalog_job=1 public_network story_bili_catalog "$online_round") || rc=$?
                        if [ -z "$rows" ] && [ "$rc" != 5 ] && douyin_account_ready && ! douyin_in_cooldown; then
                            rc=0
                            rows=$(public_background=1 public_catalog_job=1 public_network story_douyin_catalog "$((online_round + 1))") || rc=$?
                        fi
                    elif douyin_account_ready && ! douyin_in_cooldown; then
                        rows=$(public_background=1 public_catalog_job=1 public_network story_douyin_catalog "$((online_round + 1))") || rc=$?
                    fi;;
            esac
            [ "$rc" = 5 ] || break
            sleep 0.4
        done
        if [ "$rc" = 0 ] && [ -n "$rows" ]; then
            printf '%s\n' "$rows" >>"$input" || return 1
        else
            music_trace catalog-search-failed
        fi
        # Append whatever unique stories Page-1 provides (capped at 6; fewer is totally fine, never pad!).
        public_dedup_append_rows "$init_total" "$queue_shuffle_seed" 6 <"$input" >"$output" || { music_trace catalog-merge-failed; return 1; }
        new_total=$(wc -l <"$output")
    fi
    [ "$new_total" -gt "$init_total" ] || { music_trace catalog-single-track; return 0; }
    [ "$(wc -c <"$output")" -le 40000 ] || return 1
    exec 9>"$state_dir/control.lock"
    for attempt in 1 2 3 4 5 6 7 8; do
        public_playlist_owns "$generation" || return 0
        public_lock_refill || continue
        if ! public_request_current && [ ! -e "$state_dir/pending-slot" ]; then break; fi
        flock -u 9
        sleep 0.5
    done
    flock -n 9 || { music_trace catalog-publication-deferred; return 0; }
    public_playlist_owns "$generation" && ! public_request_current &&
        [ ! -e "$state_dir/pending-slot" ] &&
        [ "$(wc -l <"$state_dir/public-queue")" = "$init_total" ] || return 0
    mv -f "$output" "$state_dir/public-queue" || return 1
    printf 'public %s\n' "$new_total" >"$state_dir/last-batch"
    music_trace catalog-published
    if [ "$refill_src" = page ]; then
        music_log "按需补故事队列(点播首页) 新增=$((new_total - init_total)) 曲目数=$new_total"
    elif [ "$refill_src" = local ]; then
        music_log "按需补故事队列(本地0搜索) 轮次=$build_round 新增=$((new_total - init_total)) 曲目数=$new_total 分类=$selection"
    else
        music_log "按需补故事队列(在线单次) 轮次=$build_round 在线轮=$online_round 新增=$((new_total - init_total)) 曲目数=$new_total 分类=$selection"
    fi
)

public_search_pick() {
    local attempt result rows
    music_trace catalog-start
    for attempt in 1 2; do
        result=0
        local sp_mode
        sp_mode=$(music_source_priority_mode)
        case "$sp_mode" in
            douyin_only)
                rows=$(public_network douyin_catalog) || result=$?
                if douyin_auth_expired; then return 7; fi;;
            douyin_first)
                if douyin_account_ready && ! douyin_in_cooldown; then
                    rows=$(public_network douyin_catalog) || result=$?
                fi
                if douyin_auth_expired; then return 7; fi
                if [ -z "$rows" ] && bili_account_ready; then
                    result=0
                    case "$scope" in
                        random|chart|theme) rows=$(public_network bili_mixed_catalog) || result=$?;;
                        *) rows=$(public_network bili_catalog) || result=$?;;
                    esac
                fi;;
            bili_only)
                case "$scope" in
                    random|chart|theme) rows=$(public_network bili_mixed_catalog) || result=$?;;
                    *) rows=$(public_network bili_catalog) || result=$?;;
                esac
                if bili_auth_expired; then return 7; fi;;
            *)
                if bili_account_ready; then
                    case "$scope" in
                        random|chart|theme) rows=$(public_network bili_mixed_catalog) || result=$?;;
                        *) rows=$(public_network bili_catalog) || result=$?;;
                    esac
                fi
                if bili_auth_expired; then return 7; fi
                if [ -z "$rows" ] && douyin_account_ready; then
                    result=0
                    rows=$(public_network douyin_catalog) || result=$?
                fi;;
        esac
        if [ "$result" = 0 ] && [ -n "$rows" ]; then
            music_trace catalog-found
            printf '%s\n' "$rows"
            return 0
        fi
        [ "$result" = 2 ] &&
            public_request_current "$public_request" && [ "$attempt" = 1 ] || break
        music_trace catalog-search-retry
        sleep 0.6
    done
    return "$result"
}

public_search_exact_alternatives() {
    local first title singer query alternatives original= result=0
    first=${1%%"$newline"*}
    IFS="$tab" read -r _ _ _ title singer _ <<EOF
$first
EOF
    [ -n "$title" ] || return 1
    if [ -z "$singer" ] || [ "$singer" = - ]; then
        [ "${scope:-}" = search ] && [ -z "${refill_receipt:-}" ] || return 1
        singer=
    fi
    [ -z "${2:-}" ] || [ "$singer" = "$2" ] || return 1
    query="${singer:+$singer }$title"
    alternatives=$(public_network bili_search song "$query" "$title" "$singer") || result=$?
    [ "$result" != 5 ] || return 5
    local untried=
    untried=$(public_untried_rows "$1" "$alternatives") || untried=
    if [ -n "$untried" ] || [ -n "${public_preferred_bitrate:-}" ]; then
        printf '%s\n' "$untried" | head -n 2
        return 0
    fi
    result=0
    original=$(public_network bili_search song "$query 原版" "$title" "$singer") || result=$?
    [ "$result" != 5 ] || return 5
    public_untried_rows "$1" "$original"
}

# Compare only the current title's known matching copies. Rate-only lookups do
# not retain addresses, and at most one selected source is decoded at a time.
public_rank_song_rows() (
    local rows="$1" remaining row id duration rate rc rank=0 ranked=
    [ -n "$rows" ] && [ "${#rows}" -le 8191 ] || return 1
    case "$rows" in *"$newline"*) ;; *) printf '%s\n' "$rows"; return;; esac
    remaining=$rows
    while [ "$rank" -lt 3 ] && [ -n "$remaining" ]; do
        row=${remaining%%"$newline"*}
        case "$remaining" in *"$newline"*) remaining=${remaining#*"$newline"};; *) remaining=;; esac
        public_network_allowed || return 5
        IFS="$tab" read -r id duration _ <<EOF
$row
EOF
        rate=0 rc=0
        if bili_id "${id#bilibili:}"; then
            rate=$(bili_resolve_audio "${id#bilibili:}" "$duration" rate) || rc=$?
        fi
        [ "$rc" != 5 ] || return 5
        case "$rate" in ''|*[!0-9]*) rate=0;; esac
        ranked=${ranked:+$ranked$newline}$(printf '%s\t%s' "$rate" "$row")
        rank=$((rank + 1))
    done
    printf '%s\n' "$ranked" | awk '
        { cut = index($0, "\t"); rate[NR] = substr($0, 1, cut - 1) + 0; row[NR] = substr($0, cut + 1) }
        END {
          for (seen = 1; seen <= NR; seen++) {
            best = 0
            for (i = 1; i <= NR; i++) if (rate[i] >= 0 && (!best || rate[i] > rate[best])) best = i
            print row[best]; rate[best] = -1
          }
        }' || return 1
    [ -z "$remaining" ] || printf '%s\n' "$remaining"
)

public_untried_rows() {
    { printf '%s\n' "$1" | head -n 5; shift; printf '%s\n' "$@"; } |
        awk -F '\t' -v tried="$(printf '%s\n' "$1" | head -n 5 | wc -l)" \
            'NR <= tried { seen[$1] = 1; next } NF && !seen[$1]++ { print; if (++count == 3) exit }'
}

public_defer_pcm_pick() {
    local now request argument
    case "$installed_script" in /data/lx06/apps/*.sh) ;; *) return 1;; esac
    public_request_current "$public_request" && now=$(uptime_seconds) || return 1
    [ "${#1}" -le 8191 ] || return 1
    printf '%s\n' "$public_request" "$((now + 18))" "$scope" "$selection" "${artist:-}" "$request_text" "$1" >"$state_dir/memory-retry.new" &&
        mv -f "$state_dir/memory-retry.new" "$state_dir/memory-retry" || return 1
    . /usr/share/libubox/jshn.sh
    json_init
    json_add_string name lx06-bili-memory-retry
    json_add_object instances
    json_add_object play
    json_add_array command
    for argument in /bin/sh "$installed_script" --music-memory-retry "$public_request"; do
        json_add_string '' "$argument"
    done
    json_close_array
    json_close_object
    json_close_object
    request=$(json_dump) || return 1
    if ! ubus -t 1 call service set "$request" >/dev/null 2>&1; then
        rm -f "$state_dir/memory-retry"
        return 1
    fi
    music_trace pcm-memory-deferred
    printf '%s\n' '{"code":0,"state":"preparing","message":"正在准备这首歌曲。"}'
}

public_begin_pick() {
    begin_public_playlist "$1"
}

public_resume_pcm_pick() {
    local ticket="$1" saved until current rows now deferred_guard=1 deferred_receipt=
    public_lock_refill || return 1
    [ -r "$state_dir/memory-retry" ] || return 1
    {
        IFS= read -r saved && IFS= read -r until && IFS= read -r scope &&
            IFS= read -r selection && IFS= read -r artist && IFS= read -r request_text &&
            rows=$(head -c 8192)
    } <"$state_dir/memory-retry" || return 1
    [ "$ticket" = "$saved" ] || return 1
    rm -f "$state_dir/memory-retry"
    { read -r current _ <"$state_dir/play-request"; } 2>/dev/null && [ "$current" = "$ticket" ] || return 0
    case "$until" in ''|*[!0-9]*) return 1;; esac
    now=$(uptime_seconds) && [ "$now" -lt "$until" ] && [ "${#rows}" -le 8191 ] && [ -n "$rows" ] || return 1
    public_request=$ticket
    printf '%s %s %s\n' "$public_request" "$$" "$until" >"$state_dir/play-request.new" &&
        mv -f "$state_dir/play-request.new" "$state_dir/play-request" || return 1
    flock -u 9
    while public_request_current "$public_request"; do
        if public_pcm_memory_available; then
            public_lock_refill && public_request_current "$public_request" || return 0
            [ ! -f "$state_dir/pending-slot" ] || return 0
            public_read_receipt && deferred_receipt=$public_receipt
            music_trace pcm-memory-resumed
            public_begin_pick "$rows"
            return "$?"
        fi
        sleep .25
    done
    music_trace pcm-memory-expired
}

public_prepare_play_context() {
    public_wait_pending 6 || return 4
    public_request_current "$public_request" || return 5
    if public_read_receipt; then deferred_receipt=$public_receipt; fi
    if public_stop_owned_for_new_pick; then
        deferred_released=1
        deferred_guard=0
    fi
    if [ "$deferred_guard" = 1 ] && [ -z "$deferred_receipt" ] &&
       public_snapshot && public_guard_replacement; then
        deferred_guard=0
    fi
    if [ "$deferred_guard" = 1 ]; then music_trace guard-wait; else music_trace guard-ready; fi
    rm -f "$state_dir/skip"
    return 0
}

# Sequential single-shot priority search (anti-risk-control):
#   - Strictly AT MOST 1 HTTP search per platform (Douyin & Bilibili use the exact same unified keyword ending in 完整版).
#   - Numeral variants, multi-'的' / ambiguous 'X的Y' phrases, and ASR aliases are merged into ONE query
#     and parsed in-memory across all alternates on the SAME Page-1 JSON (0 extra HTTP!).
#   - Remaining Page-1 rows are passed directly to public_finish_started_track to build the deduplicated Page-1 playlist.
public_parallel_variant_play() {
    local target_title="$1" variants variant previous slot seen_ids=' '
    local attempts=0 attempt_limit=3 result rows= rc=0
    local speech_alt= src_mode primary_plat= secondary_plat= plat
    local tried_bili='|' tried_dy='|' search_count=0
    local de_conf="${music_de_confident:-}" full_phrase= q_main= q_num_terms= dy_alt_titles= bili_alt_titles= de_tokens=
    variants=$(music_numeral_variants_clean "$target_title")
    [ -n "$variants" ] || variants=$target_title
    # Combine natural numeral variants with spaces into ONE single HTTP query
    # and register alternates for 1-HTTP in-memory multi-title parsing on BOTH platforms!
    while IFS= read -r variant; do
        [ -n "$variant" ] || continue
        q_num_terms=$(music_append_unique_tokens "$q_num_terms" "$variant")
        if [ "$variant" != "$target_title" ]; then
            if [ "$scope" = song ]; then
                bili_alt_titles="${bili_alt_titles:+$bili_alt_titles$newline}song|${variant}|${artist:-}"
                dy_alt_titles="${dy_alt_titles:+$dy_alt_titles$newline}song|${variant}|${artist:--}"
            else
                bili_alt_titles="${bili_alt_titles:+$bili_alt_titles$newline}search|${variant}|"
                dy_alt_titles="${dy_alt_titles:+$dy_alt_titles$newline}search|${variant}|-"
            fi
        fi
    done <<EOF
$variants
EOF
    [ -n "$q_num_terms" ] || q_num_terms=$target_title
    if [ "$scope" = song ]; then
        case "${artist:-}:$target_title" in
            周杰伦:风|周杰伦:風|周杰倫:风|周杰倫:風) speech_alt=枫;;
            孙燕姿:意见|孫燕姿:意見|孫燕姿:意见|孙燕姿:意見) speech_alt=遇见;;
            张学友:一路上牛你|張學友:一路上牛你) speech_alt=一路上有你;;
        esac
    fi
    if [ "$scope" = song ] && [ -n "${artist:-}" ] && [ -n "$target_title" ]; then
        full_phrase="${artist}的${target_title}"
    fi
    if [ "$scope" = song ]; then
        if [ -n "$full_phrase" ] && [ "$de_conf" != artist ]; then
            q_main=$(music_append_unique_tokens "$full_phrase" "${artist} ${q_num_terms}")
            case "$full_phrase" in
                *的*的*)
                    de_tokens=$(music_de_to_space "$full_phrase")
                    q_main=$(music_append_unique_tokens "$q_main" "$de_tokens");;
            esac
            bili_alt_titles="search|${full_phrase}|${bili_alt_titles:+$newline$bili_alt_titles}"
            dy_alt_titles="search|${full_phrase}|-${dy_alt_titles:+$newline$dy_alt_titles}"
            if [ -n "$de_tokens" ]; then
                bili_alt_titles="${bili_alt_titles}${newline}search|${de_tokens}|"
                dy_alt_titles="${dy_alt_titles}${newline}search|${de_tokens}|-"
            fi
        else
            q_main="${artist} ${q_num_terms}"
            case "$target_title" in
                *的*的*)
                    de_tokens=$(music_de_to_space "$target_title")
                    q_main=$(music_append_unique_tokens "$q_main" "$de_tokens")
                    bili_alt_titles="${bili_alt_titles:+$bili_alt_titles$newline}search|${de_tokens}|"
                    dy_alt_titles="${dy_alt_titles:+$dy_alt_titles$newline}search|${de_tokens}|-";;
            esac
        fi
        if [ -n "$speech_alt" ]; then
            music_trace catalog-speech-correction
            q_main=$(music_append_unique_tokens "$q_main" "$speech_alt")
            bili_alt_titles="${bili_alt_titles:+$bili_alt_titles$newline}song|${speech_alt}|${artist:-}"
            dy_alt_titles="${dy_alt_titles:+$dy_alt_titles$newline}song|${speech_alt}|${artist:--}"
        fi
        [ -z "${music_album:-}" ] || q_main=$(music_append_unique_tokens "$q_main" "$music_album")
        q_main=$(music_with_full_suffix "$q_main")
    else
        q_main=$q_num_terms
        case "$target_title" in
            *的*)
                de_tokens=$(music_de_to_space "$target_title")
                q_main=$(music_append_unique_tokens "$q_main" "$de_tokens")
                if [ -n "$de_tokens" ]; then
                    bili_alt_titles="${bili_alt_titles:+$bili_alt_titles$newline}search|${de_tokens}|"
                    dy_alt_titles="${dy_alt_titles:+$dy_alt_titles$newline}search|${de_tokens}|-"
                fi;;
        esac
        [ -z "${music_album:-}" ] || q_main=$(music_append_unique_tokens "$q_main" "$music_album")
        q_main=$(music_with_full_suffix "$q_main")
    fi
    previous=$(cat "$state_dir/public-slot" 2>/dev/null || :)
    case "$previous" in a) slot=b;; *) slot=a;; esac
    active_search_dir=
    music_trace catalog-start
    src_mode=$(music_source_priority_mode)
    case "$src_mode" in
        bili_only)
            bili_account_ready && ! bili_in_cooldown && primary_plat=bili;;
        douyin_only)
            douyin_account_ready && ! douyin_in_cooldown && primary_plat=douyin;;
        douyin_first)
            if douyin_account_ready && ! douyin_in_cooldown; then primary_plat=douyin; fi
            if bili_account_ready && ! bili_in_cooldown; then
                if [ -z "$primary_plat" ]; then primary_plat=bili; else secondary_plat=bili; fi
            fi;;
        *)
            if bili_account_ready && ! bili_in_cooldown; then primary_plat=bili; fi
            if douyin_account_ready && ! douyin_in_cooldown; then
                if [ -z "$primary_plat" ]; then primary_plat=douyin; else secondary_plat=douyin; fi
            fi;;
    esac
    if [ -z "$primary_plat" ]; then
        if music_auth_check_prompt >/dev/null; then return 7; fi
        return 1
    fi
    music_log "[提示] 顺序搜索 策略=$src_mode 主源=$primary_plat 备源=${secondary_plat:--} 类别=$scope 歌手=${artist:--} 歌名=$target_title 的判定=${de_conf:-normal}"

    # Helper: try starting full-quality Page-1 candidates (capped at attempt_limit=3 clicks),
    # and pass ALL remaining Page-1 rows into public_finish_started_track to form the deduplicated playlist!
    _try_play_batch() {
        local batch="$1" rem="$1" row next_rem cid_url
        [ -n "$batch" ] || return 10
        music_trace catalog-found
        while [ -n "$rem" ]; do
            row=${rem%%"$newline"*}
            next_rem=${rem#*"$newline"}
            [ "$next_rem" != "$rem" ] || next_rem=
            rem=$next_rem
            [ -n "$row" ] || continue
            [ "$attempts" -lt "$attempt_limit" ] || return 10
            [ "$(printf '%s\n' "$row" | cut -f6)" = full ] || continue
            cid_url=${row%%"$tab"*}
            case "$seen_ids" in *" $cid_url "*) continue;; esac
            seen_ids="$seen_ids$cid_url "
            result=0
            if public_start "$row" "$slot"; then
                public_finish_started_track "$row" "$rem" "$slot"
                return "$?"
            else
                result=$?
            fi
            if [ "$result" = 2 ]; then
                stop_refill
                first_clean=$(bili_sanitize_queue_row "$row")
                if printf '%s\n' "$scope" "${selection:-}" "${artist:-}" "${request_text:-}" "${from_cache:-0}" >"$state_dir/pending-scope" &&
                   story_initial_queue "$first_clean" "$rem" >"$state_dir/pending-queue"; then
                    start_music_worker --music-pending-refill "$slot" "$public_submission" || :
                fi
                return 2
            fi
            case "$result" in 5) ;; *) public_clear_slot "$slot";; esac
            if [ "$result" != 1 ] && [ "$result" != 10 ]; then
                return "$result"
            fi
            attempts=$((attempts + 1))
        done
        return 10
    }

    # Helper: run ONE single deduplicated search on $1 (bili|douyin), release control.lock during I/O, then try playing.
    _run_one_search() {
        local p="$1" smode="$2" q="$3" req_t="$4" req_a="$5" alt_t="${6:-}" out= src=0 prc=10
        [ -n "$q" ] || return 10
        public_request_current "$public_request" || return 5
        if [ "$p" = bili ]; then
            ! bili_in_cooldown || return 13
            case "$tried_bili" in *"|$q|"*) return 10;; esac
            tried_bili="${tried_bili}${q}|"
            search_count=$((search_count + 1))
            flock -u 9
            out=$(public_background=1 bili_alt_search_title="$alt_t" bili_search "$smode" "$q" "$req_t" "$req_a") || src=$?
            public_lock_refill && public_request_current "$public_request" || return 5
            if [ "$src" = 12 ]; then return 7; fi
            if [ "$src" = 13 ]; then return 13; fi
        else
            ! douyin_in_cooldown || return 13
            case "$tried_dy" in *"|$q|"*) return 10;; esac
            tried_dy="${tried_dy}${q}|"
            search_count=$((search_count + 1))
            flock -u 9
            out=$(douyin_alt_titles="$dy_alt_titles" douyin_search "$smode" "$q" "$req_t" "${req_a:--}") || src=$?
            public_lock_refill && public_request_current "$public_request" || return 5
            if [ "$src" = 12 ]; then return 7; fi
            if [ "$src" = 13 ]; then return 13; fi
        fi
        [ -n "$out" ] || return 10
        if _try_play_batch "$out"; then return 0; else prc=$?; fi
        return "$prc"
    }

    # Strictly ONE HTTP search per platform (identical unified keyword on Douyin & Bilibili).
    for plat in $primary_plat $secondary_plat; do
        [ -n "$plat" ] || continue
        local pr=10
        if [ "$scope" = song ] && [ -n "$full_phrase" ] && [ "$de_conf" = ambiguous ]; then
            local amb_bili_alts="song|${target_title}|${artist:-}${bili_alt_titles:+$newline$bili_alt_titles}"
            local amb_dy_alts="song|${target_title}|${artist:--}${dy_alt_titles:+$newline$dy_alt_titles}"
            local saved_dy_alts=$dy_alt_titles
            dy_alt_titles=$amb_dy_alts
            _run_one_search "$plat" search "$q_main" "$full_phrase" "" "$amb_bili_alts" && return 0 || pr=$?
            dy_alt_titles=$saved_dy_alts
        elif [ "$scope" = song ]; then
            _run_one_search "$plat" song "$q_main" "$target_title" "${artist:-}" "$bili_alt_titles" && return 0 || pr=$?
        else
            _run_one_search "$plat" search "$q_main" "$target_title" "" "$bili_alt_titles" && return 0 || pr=$?
        fi
        case "$pr" in 2|3|4|5) return "$pr";; 7) [ "$plat" != "$primary_plat" ] || [ -n "$secondary_plat" ] || return 7; continue;; 13) continue;; esac
    done

    music_log "搜索结束 总请求数=$search_count 尝试起播=$attempts"
    if music_auth_check_prompt >/dev/null; then return 7; fi
    if [ "$attempts" -gt 0 ]; then return 8; fi
    return 1
}


story_played_log=/data/lx06/online-music/story-played-v1.tsv
story_cursor_file=/data/lx06/online-music/story-page-cursor.tsv

story_skip_played_enabled() {
    local saved val
    saved=$(/usr/lib/lx06/script-settings show "$installed_script" 2>/dev/null) || saved=
    val=$(get "$saved" '@.values.skip_played') || val=
    case "$val" in
        false|0) return 1;;
        *) return 0;;
    esac
}

story_clear_played_action() {
    rm -f "$story_played_log" "$story_cursor_file" 2>/dev/null || :
    printf '%s\n' '{"message":"已清空已听故事记录，随机讲故事将重新从全部故事库中抽选。"}'
}

story_title_key() {
    printf '%s' "$1" | awk '{
        gsub(/《|》|【|】|（|）|，|。|！|？|：|；|、|·|—|“|”|「|」/, "")
        gsub(/[ \t().,!?:;_-]/, "")
        print tolower($0)
    }'
}

story_mark_played() (
    local row="$1" cat_name="${2:-儿童故事}" url title tkey today tmp
    IFS="$tab" read -r url _ _ title _ <<EOF
$row
EOF
    [ -n "$url" ] && [ -n "$title" ] || return 0
    today=$(date +%Y-%m-%d 2>/dev/null || printf '2026-01-01')
    tkey=$(story_title_key "$title")
    umask 077
    mkdir -p "$bili_track_cache_dir" 2>/dev/null || return 0
    exec 6>"$bili_track_cache_dir/.story-played.lock" || return 0
    flock -x 6 || return 0
    tmp=$(mktemp "$bili_track_cache_dir/.played.XXXXXX") || return 0
    trap 'rm -f "$tmp"' EXIT
    if [ -r "$story_played_log" ]; then
        awk -F '\t' -v d="$today" -v u="$url" '!($1==d && $2==u)' "$story_played_log" >"$tmp" || return 0
        if [ "$(wc -l <"$tmp")" -gt 1999 ]; then
            tail -n 1999 "$tmp" >"$tmp.tail" && mv -f "$tmp.tail" "$tmp" || { rm -f "$tmp.tail"; return 0; }
        fi
    fi
    printf '%s\t%s\t%s\t%s\n' "$today" "$url" "$tkey" "$cat_name" >>"$tmp" || return 0
    chmod 600 "$tmp" && mv -f "$tmp" "$story_played_log" && trap - EXIT || :
)

# Filter out played stories from stdin rows:
# - When skip_played=true: exclude ALL URLs & normalized titles in story-played-v1.tsv (plus played cache entries).
# - When skip_played=false: exclude TODAY's (YYYY-MM-DD) played stories + the last 20 played stories (never repeat same day!).
story_filter_played() {
    local skip_all=1 today
    story_skip_played_enabled || skip_all=0
    today=$(date +%Y-%m-%d 2>/dev/null || printf '2026-01-01')
    local request="${1:-}"
    STORY_TITLE="$request" STORY_SKIP_ALL="$skip_all" STORY_TODAY="$today" STORY_PLAYED="$story_played_log" awk -F '\t' '
        function storykey(t,     a,b,u) {
            t=tolower(t)
            gsub(/《|》|【|】|（|）|，|。|！|？|：|；|、|·|—|“|”|「|」|～|『|』/, "", t)
            gsub(/[[:space:]().,!?:;_~|"-]/, "", t)
            gsub(/完整版|高清版|有声版|配音版|原版/, "", t)
            sub(/儿童故事$/, "", t)
            u=t
            sub(/^(贝瓦|宝宝巴士|凯叔)?(经典)?(儿童故事|睡前故事|童话故事|绘本故事|儿童绘本|成语故事大全|成语故事|寓言故事|讲故事)+/, "", u)
            sub(/(的故事|儿童故事|睡前故事|绘本故事)$/, "", u)
            if(u!="") t=u
            return t
        }
        function episode(t) {
            return t ~ /第([0-9]|零|一|二|三|四|五|六|七|八|九|十|百|两)+(集|话|章|回|部|季|篇)/ || t ~ /(上集|下集|上篇|下篇|上部|下部|[0-9]+)$/
        }
        function aliasof(t,w, x) {
            if (w=="" || length(w)<6 || episode(t)) return 0
            if (index(t,w)) return 1
            x=t
            sub(/学/,"",x)
            return length(w)>=12 && x==w
        }
        function invalid(t) {
            return t ~ /评论区|免费获取|加微信|私信|领取/ || t ~ /^(儿童|睡前|童话|成语|寓言|神话|恐龙|历史|动物|绘本|民间|科普|宝宝|晚安)?故事$/ 
        }
        BEGIN {
            want=storykey(ENVIRON["STORY_TITLE"])
            skip_all = ENVIRON["STORY_SKIP_ALL"] + 0
            today = ENVIRON["STORY_TODAY"]
            n_hist = 0
            while ((getline line < ENVIRON["STORY_PLAYED"]) > 0) {
                split(line, f, "\t")
                if (f[2] == "") continue
                h_date[++n_hist] = f[1]
                h_url[n_hist] = f[2]
                h_key[n_hist] = storykey(f[3])
                if(f[4]!="" && f[4]!~/故事$/ && index(h_key[n_hist],storykey(f[4])) && !episode(h_key[n_hist]))
                    requested[n_hist]=storykey(f[4])
            }
            close(ENVIRON["STORY_PLAYED"])
            for (i = 1; i <= n_hist; i++) {
                if (skip_all || h_date[i] == today || i > n_hist - 20) {
                    ban_url[h_url[i]] = 1
                    if(requested[i]!="") ban_key[requested[i]]=1
                    if (h_key[i] != "") ban_key[h_key[i]] = 1
                }
            }
        }
        NF >= 6 {
            if (ban_url[$1]) next
            tk=storykey($4)
            if (tk=="" || ban_key[tk] || aliasof(tk,want)) next
            if (invalid($4)) next
            if (!episode(tk)) {
                stem=tk
                sub(/学/,"",stem)
                if (length(stem)>=12 && ban_key[stem]) next
                for(p=9;p<length(tk) && p<=36;p+=3) if (substr(tk,1,p) in ban_key) next
            }
            if (seen_u[$1]++) next
            if (tk != "" && seen_k[tk]++) next
            print
        }
    '
}

# Persistent per-category page cursor (cycles across pages 1..3 mixed with random seed so it never repeats Page 1 and avoids empty deep offsets!)
story_pick_page() {
    local cat_name="${1:-儿童故事}" seed="${2:-1}" cur=0 next_p tmp
    if [ -r "$story_cursor_file" ]; then
        cur=$(awk -F '\t' -v c="$cat_name" '$1==c { print $2; exit }' "$story_cursor_file" 2>/dev/null || printf 0)
    fi
    case "$cur" in ''|*[!0-9]*) cur=0;; esac
    # Advance across pages 1..3 where both Douyin & Bilibili reliably return fresh stories on the first call
    next_p=$(( ((cur + (seed % 2)) % 3) + 1 ))
    umask 077
    mkdir -p "$bili_track_cache_dir" 2>/dev/null || :
    if tmp=$(mktemp "$bili_track_cache_dir/.scur.XXXXXX" 2>/dev/null); then
        if [ -r "$story_cursor_file" ]; then
            awk -F '\t' -v c="$cat_name" '$1!=c { print }' "$story_cursor_file" >"$tmp" 2>/dev/null || :
        fi
        printf '%s\t%s\n' "$cat_name" "$next_p" >>"$tmp" 2>/dev/null &&
            chmod 600 "$tmp" && mv -f "$tmp" "$story_cursor_file" || rm -f "$tmp"
    fi
    printf '%s\n' "$next_p"
}

story_category_list() {
    printf '%s\n' 睡前故事 童话故事 成语故事 寓言故事 神话故事 西游记 三国故事 历史故事 科普故事 恐龙故事 动物故事 绘本故事 习惯养成 民间故事 侦探冒险 诗词国学 经典名著
}

story_category_bucket_count() {
    case "$1" in
        睡前故事|童话故事|成语故事) printf '%s\n' 8;;
        *) printf '%s\n' 6;;
    esac
}

story_category_hashtag() {
    local label="$1" s="${2:-0}" alt=$(( ${2:-0} % 2 ))
    case "$label:$alt" in
        儿童故事:0) printf '%s\n' '#儿童故事';;
        儿童故事:*) printf '%s\n' '#宝宝故事';;
        睡前故事:0) printf '%s\n' '#睡前故事';;
        睡前故事:*) printf '%s\n' '#晚安故事';;
        童话故事:0) printf '%s\n' '#童话故事';;
        童话故事:*) printf '%s\n' '#安徒生童话';;
        成语故事:0) printf '%s\n' '#成语故事';;
        成语故事:*) printf '%s\n' '#儿童成语故事';;
        寓言故事:0) printf '%s\n' '#寓言故事';;
        寓言故事:*) printf '%s\n' '#伊索寓言';;
        神话故事:0) printf '%s\n' '#神话故事';;
        神话故事:*) printf '%s\n' '#中国神话故事';;
        西游记:0) printf '%s\n' '#西游记故事';;
        西游记:*) printf '%s\n' '#西游记';;
        三国故事:0) printf '%s\n' '#三国故事';;
        三国故事:*) printf '%s\n' '#三国演义';;
        历史故事:0) printf '%s\n' '#历史故事';;
        历史故事:*) printf '%s\n' '#中华上下五千年';;
        科普故事:0) printf '%s\n' '#科普故事';;
        科普故事:*) printf '%s\n' '#十万个为什么';;
        恐龙故事:0) printf '%s\n' '#恐龙故事';;
        恐龙故事:*) printf '%s\n' '#恐龙科普';;
        动物故事:0) printf '%s\n' '#动物故事';;
        动物故事:*) printf '%s\n' '#儿童动物故事';;
        绘本故事:0) printf '%s\n' '#绘本故事';;
        绘本故事:*) printf '%s\n' '#儿童绘本';;
        习惯养成:0) printf '%s\n' '#习惯养成';;
        习惯养成:*) printf '%s\n' '#好习惯故事';;
        民间故事:0) printf '%s\n' '#民间故事';;
        民间故事:*) printf '%s\n' '#中国民间故事';;
        侦探冒险:0) printf '%s\n' '#侦探故事';;
        侦探冒险:*) printf '%s\n' '#儿童探险故事';;
        诗词国学:0) printf '%s\n' '#诗词国学';;
        诗词国学:*) printf '%s\n' '#古诗故事';;
        经典名著:0) printf '%s\n' '#经典名著';;
        经典名著:*) printf '%s\n' '#名著故事';;
        *) printf '#%s\n' "$label";;
    esac
}

story_category_query() {
    local label="$1" bucket="$2"
    case "$label:$bucket" in
        睡前故事:0) printf '%s\n' '儿童睡前故事 晚安故事 宝宝听';;
        睡前故事:1) printf '%s\n' '凯叔睡前故事 儿童绘本故事';;
        睡前故事:2) printf '%s\n' '宝宝巴士睡前故事 温柔哄睡';;
        睡前故事:3) printf '%s\n' '贝瓦儿童睡前故事 经典单集';;
        睡前故事:4) printf '%s\n' '米小圈睡前故事 儿童有声故事';;
        睡前故事:5) printf '%s\n' '小熊小兔睡前童话 晚安故事';;
        睡前故事:6) printf '%s\n' '温暖治愈儿童睡前故事 完整版';;
        睡前故事:7) printf '%s\n' '口袋故事 儿童晚安睡前故事';;

        童话故事:0) printf '%s\n' '安徒生童话 儿童故事 完整版';;
        童话故事:1) printf '%s\n' '格林童话 儿童有声故事';;
        童话故事:2) printf '%s\n' '世界经典童话故事 宝宝听';;
        童话故事:3) printf '%s\n' '公主王子童话故事 儿童版';;
        童话故事:4) printf '%s\n' '丑小鸭 卖火柴的小女孩 童话故事';;
        童话故事:5) printf '%s\n' '白雪公主 灰姑娘 童话故事';;
        童话故事:6) printf '%s\n' '小红帽 拇指姑娘 童话故事';;
        童话故事:7) printf '%s\n' '三只小猪 小红帽 经典童话';;

        成语故事:0) printf '%s\n' '儿童成语故事 经典成语典故';;
        成语故事:1) printf '%s\n' '小学生成语故事 守株待兔 掩耳盗铃';;
        成语故事:2) printf '%s\n' '历史成语故事 卧薪尝胆 破釜沉舟';;
        成语故事:3) printf '%s\n' '动物成语故事 狐假虎威 井底之蛙';;
        成语故事:4) printf '%s\n' '勤奋学习成语故事 囊萤映雪 凿壁偷光';;
        成语故事:5) printf '%s\n' '智慧成语故事 曹冲称象 司马光砸缸';;
        成语故事:6) printf '%s\n' '凯叔成语故事 儿童有声故事';;
        成语故事:7) printf '%s\n' '中华经典成语寓言故事 单集';;

        寓言故事:0) printf '%s\n' '伊索寓言 儿童故事 完整版';;
        寓言故事:1) printf '%s\n' '中国古代寓言故事 儿童版';;
        寓言故事:2) printf '%s\n' '龟兔赛跑 乌鸦喝水 寓言故事';;
        寓言故事:3) printf '%s\n' '农夫与蛇 狼来了 寓言故事';;
        寓言故事:4) printf '%s\n' '小学生必听寓言故事 哲理故事';;
        寓言故事:5) printf '%s\n' '经典智慧寓言故事 有声朗读';;

        神话故事:0) printf '%s\n' '中国古代神话故事 盘古开天地 女娲补天';;
        神话故事:1) printf '%s\n' '中国神话故事 哪吒闹海 精卫填海';;
        神话故事:2) printf '%s\n' '神话故事 后羿射日 嫦娥奔月 夸父逐日';;
        神话故事:3) printf '%s\n' '儿童神话故事 大禹治水 愚公移山';;
        神话故事:4) printf '%s\n' '古希腊神话故事 儿童有声版';;
        神话故事:5) printf '%s\n' '山海经神话故事 儿童版';;

        西游记:0) printf '%s\n' '西游记儿童故事 孙悟空大闹天宫';;
        西游记:1) printf '%s\n' '凯叔西游记 三打白骨精 儿童故事';;
        西游记:2) printf '%s\n' '西游记故事 三借芭蕉扇 火焰山';;
        西游记:3) printf '%s\n' '西游记故事 真假美猴王 盘丝洞';;
        西游记:4) printf '%s\n' '西游记故事 猪八戒 沙僧 取经故事';;
        西游记:5) printf '%s\n' '西游记儿童有声故事 单集';;

        三国故事:0) printf '%s\n' '三国演义儿童故事 桃园三结义 三顾茅庐';;
        三国故事:1) printf '%s\n' '三国故事 诸葛亮 草船借箭 空城计';;
        三国故事:2) printf '%s\n' '三国儿童故事 火烧赤壁 过五关斩六将';;
        三国故事:3) printf '%s\n' '凯叔三国演义 儿童历史故事';;
        三国故事:4) printf '%s\n' '三国演义故事 关羽 张飞 赵云';;
        三国故事:5) printf '%s\n' '少儿三国故事 有声故事单集';;

        历史故事:0) printf '%s\n' '中华上下五千年 儿童历史故事';;
        历史故事:1) printf '%s\n' '中国古代名人故事 儿童有声故事';;
        历史故事:2) printf '%s\n' '儿童历史故事 岳飞 花木兰 孔融让梨';;
        历史故事:3) printf '%s\n' '唐朝宋朝历史故事 儿童版';;
        历史故事:4) printf '%s\n' '秦始皇 汉武帝 儿童历史故事';;
        历史故事:5) printf '%s\n' '中外名人成长故事 儿童故事';;

        科普故事:0) printf '%s\n' '十万个为什么 儿童科普故事';;
        科普故事:1) printf '%s\n' '宇宙太空奥秘 儿童科学故事';;
        科普故事:2) printf '%s\n' '海洋自然百科 儿童科普故事';;
        科普故事:3) printf '%s\n' '人体奥秘生活科学 儿童科普故事';;
        科普故事:4) printf '%s\n' '神奇大自然 动物植物科普故事';;
        科普故事:5) printf '%s\n' '奇妙科学小实验 儿童百科故事';;

        恐龙故事:0) printf '%s\n' '恐龙故事 霸王龙 三角龙 儿童故事';;
        恐龙故事:1) printf '%s\n' '恐龙王国大冒险 儿童恐龙故事';;
        恐龙故事:2) printf '%s\n' '神奇恐龙科普故事 宝宝听';;
        恐龙故事:3) printf '%s\n' '侏罗纪恐龙故事 剑龙 翼龙';;
        恐龙故事:4) printf '%s\n' '宝宝巴士恐龙故事 儿童有声';;
        恐龙故事:5) printf '%s\n' '小恐龙成长冒险故事 睡前故事';;

        动物故事:0) printf '%s\n' '森林小动物故事 儿童故事';;
        动物故事:1) printf '%s\n' '小兔子 小熊 小猴子 儿童动物故事';;
        动物故事:2) printf '%s\n' '聪明的小动物故事 狐狸 狮子 老虎';;
        动物故事:3) printf '%s\n' '小猫小狗农场动物故事 宝宝听';;
        动物故事:4) printf '%s\n' '昆虫王国小蚂蚁小蜜蜂 动物故事';;
        动物故事:5) printf '%s\n' '经典动物绘本故事 有声朗读';;

        绘本故事:0) printf '%s\n' '经典儿童绘本故事 有声绘本';;
        绘本故事:1) printf '%s\n' '幼儿园必读绘本故事 宝宝听';;
        绘本故事:2) printf '%s\n' '早教启蒙图画书 绘本故事';;
        绘本故事:3) printf '%s\n' '温馨亲子绘本故事 讲给宝宝听';;
        绘本故事:4) printf '%s\n' '世界大奖儿童绘本故事 单集';;
        绘本故事:5) printf '%s\n' '睡前绘本故事 故事姐姐讲故事';;

        习惯养成:0) printf '%s\n' '儿童好习惯故事 爱刷牙 爱洗手';;
        习惯养成:1) printf '%s\n' '宝宝情商培养故事 懂礼貌 会分享';;
        习惯养成:2) printf '%s\n' '儿童安全教育故事 自我保护';;
        习惯养成:3) printf '%s\n' '不挑食 按时睡觉 儿童好习惯故事';;
        习惯养成:4) printf '%s\n' '勇敢独立自信 儿童品德故事';;
        习惯养成:5) printf '%s\n' '宝宝巴士好习惯安全故事';;

        民间故事:0) printf '%s\n' '中国传统民间故事 儿童版';;
        民间故事:1) printf '%s\n' '十二生肖的故事 年兽的故事';;
        民间故事:2) printf '%s\n' '传统节日故事 端午 中秋 春节';;
        民间故事:3) printf '%s\n' '经典民间故事 神笔马良 宝莲灯';;
        民间故事:4) printf '%s\n' '牛郎织女 孟姜女 民间故事儿童版';;
        民间故事:5) printf '%s\n' '中华民间传说故事 宝宝听';;

        侦探冒险:0) printf '%s\n' '儿童侦探故事 破案推理故事';;
        侦探冒险:1) printf '%s\n' '口袋神探 神奇校车 儿童探险故事';;
        侦探冒险:2) printf '%s\n' '森林寻宝大冒险 儿童奇幻故事';;
        侦探冒险:3) printf '%s\n' '魔法城堡奇幻冒险 儿童故事';;
        侦探冒险:4) printf '%s\n' '黑猫警长 动物侦探故事 儿童版';;
        侦探冒险:5) printf '%s\n' '少儿冒险探险有声故事 单集';;

        诗词国学:0) printf '%s\n' '唐诗背后的故事 儿童古诗故事';;
        诗词国学:1) printf '%s\n' '李白杜甫诗人故事 儿童国学故事';;
        诗词国学:2) printf '%s\n' '三字经 弟子规 儿童国学故事';;
        诗词国学:3) printf '%s\n' '经典古诗词故事 少儿有声';;
        诗词国学:4) printf '%s\n' '论语成语国学启蒙故事 儿童版';;
        诗词国学:5) printf '%s\n' '凯叔诗词来了 儿童古诗故事';;

        经典名著:0) printf '%s\n' '一千零一夜 阿里巴巴 儿童名著故事';;
        经典名著:1) printf '%s\n' '木偶奇遇记 匹诺曹 经典名著故事';;
        经典名著:2) printf '%s\n' '绿野仙踪 爱丽丝梦游仙境 儿童故事';;
        经典名著:3) printf '%s\n' '水浒传儿童故事 武松打虎 鲁智深';;
        经典名著:4) printf '%s\n' '小王子 鲁滨逊漂流记 儿童名著';;
        经典名著:5) printf '%s\n' '世界经典名著儿童有声故事 单集';;

        *) printf '%s\n' "$label 儿童故事 完整版";;
    esac
}

story_scope() {
    local raw="$1"
    selection=$(printf '%s' "$raw" | awk '{ gsub(/^[ \t]+|[ \t]+$/, ""); gsub(/[.!?]+$|。$|！$|？$/, ""); print }')
    artist=
    music_title=
    music_album=
    case "$selection" in
        请帮我*) selection=${selection#请帮我};;
        麻烦帮我*) selection=${selection#麻烦帮我};;
        给宝宝*) selection=${selection#给宝宝};;
        给小朋友*) selection=${selection#给小朋友};;
        给孩子*) selection=${selection#给孩子};;
        帮我*) selection=${selection#帮我};;
        给我*) selection=${selection#给我};;
        请*) selection=${selection#请};;
    esac
    case "$selection" in
        随机播放*) selection=${selection#随机播放};;
        随机讲*) selection=${selection#随机讲};;
        随机说*) selection=${selection#随机说};;
        随便讲个*) selection=${selection#随便讲个};;
        随便讲一个*) selection=${selection#随便讲一个};;
        随便讲*) selection=${selection#随便讲};;
        随便说个*) selection=${selection#随便说个};;
        随便放个*) selection=${selection#随便放个};;
        播放一个*) selection=${selection#播放一个};;
        播放个*) selection=${selection#播放个};;
        播放*) selection=${selection#播放};;
        讲一个*) selection=${selection#讲一个};;
        讲个*) selection=${selection#讲个};;
        说一个*) selection=${selection#说一个};;
        说个*) selection=${selection#说个};;
        放一个*) selection=${selection#放一个};;
        放个*) selection=${selection#放个};;
        来一个*) selection=${selection#来一个};;
        来个*) selection=${selection#来个};;
        我要听一个*) selection=${selection#我要听一个};;
        我要听个*) selection=${selection#我要听个};;
        我要听*) selection=${selection#我要听};;
        我想听一个*) selection=${selection#我想听一个};;
        我想听个*) selection=${selection#我想听个};;
        我想听*) selection=${selection#我想听};;
        要听一个*) selection=${selection#要听一个};;
        要听个*) selection=${selection#要听个};;
        要听*) selection=${selection#要听};;
        想听一个*) selection=${selection#想听一个};;
        想听个*) selection=${selection#想听个};;
        想听*) selection=${selection#想听};;
        听一个*) selection=${selection#听一个};;
        听个*) selection=${selection#听个};;
        听*) selection=${selection#听};;
        讲*) selection=${selection#讲};;
        说*) selection=${selection#说};;
        放*) selection=${selection#放};;
    esac
    selection=$(printf '%s' "$selection" | sed -e 's/^[[:space:]]*//' -e 's/[[:space:]]*$//')
    case "$selection" in
        ''|故事|儿童故事|小孩故事|宝宝故事|少儿故事|幼儿故事|小故事|好听的故事|经典故事|随机故事|随便故事)
            scope=theme; selection=儿童故事; request_text='随机讲儿童故事';;
        *睡前*|*晚安*|*哄睡*|*摇篮故事*|*催眠故事*)
            scope=theme; selection=睡前故事; request_text='随机讲睡前故事';;
        *童话*|*安徒生*|*格林童话*|*公主故事*|*王子故事*)
            scope=theme; selection=童话故事; request_text='随机讲童话故事';;
        *成语*)
            scope=theme; selection=成语故事; request_text='随机讲成语故事';;
        *寓言*|*伊索*|*哲理故事*)
            scope=theme; selection=寓言故事; request_text='随机讲寓言故事';;
        *神话*)
            scope=theme; selection=神话故事; request_text='随机讲神话故事';;
        西游记|西游记故事|西游故事|孙悟空故事|美猴王故事)
            scope=theme; selection=西游记; request_text='随机讲西游记故事';;
        三国|三国故事|三国演义|三国演义故事)
            scope=theme; selection=三国故事; request_text='随机讲三国故事';;
        *历史*|*名人故事*|*古代故事*|*五千年*)
            scope=theme; selection=历史故事; request_text='随机讲历史故事';;
        *科普*|*十万个为什么*|*科学故事*|*百科故事*|*宇宙故事*|*太空故事*|*自然故事*)
            scope=theme; selection=科普故事; request_text='随机讲科普故事';;
        *恐龙*)
            scope=theme; selection=恐龙故事; request_text='随机讲恐龙故事';;
        *动物故事*|*小动物*|*森林故事*|*昆虫故事*)
            scope=theme; selection=动物故事; request_text='随机讲动物故事';;
        *绘本*|*图画书*|*早教故事*|*启蒙故事*)
            scope=theme; selection=绘本故事; request_text='随机讲绘本故事';;
        *习惯*|*情商*|*安全故事*|*礼貌故事*|*品德故事*|*勇敢故事*)
            scope=theme; selection=习惯养成; request_text='随机讲习惯养成故事';;
        *民间*|*传统故事*|*节日故事*)
            scope=theme; selection=民间故事; request_text='随机讲民间故事';;
        *侦探*|*探险*|*冒险*|*奇幻故事*|*魔法故事*)
            scope=theme; selection=侦探冒险; request_text='随机讲侦探冒险故事';;
        *古诗*|*唐诗*|*诗词*|*国学*|*三字经*|*弟子规*|*论语*)
            scope=theme; selection=诗词国学; request_text='随机讲诗词国学故事';;
        *名著*|*水浒*|*红楼梦*|*一千零一夜*)
            scope=theme; selection=经典名著; request_text='随机讲经典名著故事';;
        *)
            # Specific story title (e.g. 三只小猪的故事 -> 三只小猪)
            case "$selection" in
                *的故事) selection=${selection%的故事};;
                *故事)
                    if [ "${#selection}" -gt 6 ]; then selection=${selection%故事}; fi;;
            esac
            selection=$(printf '%s' "$selection" | sed -e 's/^[[:space:]]*//' -e 's/[[:space:]]*$//')
            if [ -z "$selection" ]; then
                scope=theme; selection=儿童故事; request_text='随机讲儿童故事'
            else
                scope=story; music_title=$selection; request_text="讲故事：$selection"
            fi;;
    esac
}

story_bili_search() {
    local smode="$1" query="$2" req="$3" page="${4:-}"
    set -- --data-urlencode 'search_type=video' --data-urlencode "keyword=$query"
    [ -z "$page" ] || set -- "$@" --data-urlencode "page=$page"
    bili_api x/web-interface/wbi/search/type --parse-catalog "$smode" "$req" '' "$@"
}

# Search once with split title tokens, then match original and alternate titles
# against the same response. Keep the original title for cache and playback.
story_page_matches() {
    local page_tail= exact= rc=0
    page_tail=$(mktemp "$state_dir/story-tail.XXXXXXXX") || page_tail=
    exact=$("$@") || rc=$?
    if [ "$rc" = 0 ] && [ -n "$exact" ]; then
        printf '%s\n' "$exact"
        if [ -s "$page_tail" ]; then
            # Only a queue candidate, never a substitute for the requested first track.
            printf '%s\n' '#story-page'
            head -n 16 "$page_tail"
        fi
    fi
    [ -z "$page_tail" ] || rm -f "$page_tail"
    return "$rc"
}

story_search_title() {
    local platform="$1" title="$2" credit="${3:-}" variants variant words query= alts= rows=
    variants=$(music_numeral_variants_clean "$title")
    query=$(music_title_terms "${variants:-$title}")
    [ -n "$query" ] || query=$title
    while IFS= read -r variant; do
        [ -n "$variant" ] || continue
        words=$variant
        case "$variant" in
            *的*) words=$(music_de_to_space "$variant"); words=${words:-$variant};;
        esac
        if [ "$variant" != "$title" ]; then
            alts="${alts:+$alts$newline}story|${variant}|"
        fi
        if [ "$words" != "$variant" ]; then
            alts="${alts:+$alts$newline}story|${words}|"
        fi
    done <<STORY_VARIANTS
${variants:-$title}
STORY_VARIANTS
    query=$(music_with_full_suffix "${credit:+$credit }$query 儿童故事")
    case "$platform" in
        bili) rows=$(bili_alt_search_title="$alts" story_bili_search story "$query" "$title") || return $?;;
        douyin) rows=$(douyin_alt_titles="$alts" douyin_search story "$query" "$title" "-" 1) || return $?;;
        *) return 1;;
    esac
    [ -n "$rows" ] || return 1
    printf '%s\n' "$rows" | REQUEST="$title" awk -F '\t' '
        NF>=6 && $6=="full" {
            if(index($4,ENVIRON["REQUEST"])) print
            else later[++n]=$0
        }
        END { for(i=1;i<=n;i++) print later[i] }'
}

# Multi-page randomized story catalog across Bilibili (pages 1..5, different buckets, strict anti-repeat!)
story_bili_catalog() {
    local req_page="${1:-}" rows= filtered= seed cat_eff bcount bucket page step part q cidx
    seed=$(music_random_seed 2>/dev/null || printf 17)
    if [ "$scope" = story ]; then
        story_page_matches story_search_title bili "$selection"
        return $?
    fi
    # Category / generic random story: rotate across 17 sub-categories when selection=儿童故事,
    # and advance persistent page cursor across pages 1..5 so Page 1 never repeats!
    local base_page
    if [ -n "$req_page" ]; then
        base_page=$req_page
    else
        base_page=$(story_pick_page "$selection" "$seed")
    fi
    local step_list='0 1'
    [ -z "$req_page" ] || step_list='0'
    for step in $step_list; do
        public_network_allowed || return 5
        ! bili_in_cooldown || break
        if [ "$selection" = 儿童故事 ]; then
            cidx=$(( ((seed + step * 5) % 17) + 1 ))
            cat_eff=$(story_category_list | sed -n "${cidx}p")
        else
            cat_eff=$selection
        fi
        bcount=$(story_category_bucket_count "$cat_eff")
        bucket=$(( (seed + step * 3) % bcount ))
        page=$(( ((base_page - 1 + step) % 5) + 1 ))
        if [ "$step" = 0 ]; then
            q=$(story_category_hashtag "$cat_eff" "$seed")
        else
            q=$(story_category_query "$cat_eff" "$bucket")
            page=1
        fi
        part=$(story_bili_search page-story-cat "$q" "$cat_eff" "$page") || part=
        if [ -z "$part" ] && [ -z "$req_page" ] && [ "$step" = 0 ] && ! bili_in_cooldown; then
            q=$(story_category_query "$cat_eff" "$bucket")
            part=$(story_bili_search page-story-cat "$q" "$cat_eff" 1) || part=
        fi
        [ -n "$part" ] || continue
        part=$(printf '%s\n' "$part" | story_filter_played)
        [ -n "$part" ] || continue
        rows=${rows:+$rows$newline}$part
        [ -n "$rows" ] && break
    done
    if [ -n "$rows" ]; then
        printf '%s\n' "$rows" | SEED="$seed" awk -F '\t' '
            BEGIN { srand(ENVIRON["SEED"] + 0); n = 0 }
            NF >= 6 && !seen[$1]++ { r[++n] = $1 "\t" $2 "\t" $3 "\t" $4 "\t" $5 "\tfull\t" }
            END {
                for (i = n; i > 1; i--) { j = int(rand() * i) + 1; t = r[i]; r[i] = r[j]; r[j] = t }
                lim = n > 15 ? 15 : n
                for (i = 1; i <= lim; i++) print r[i]
            }
        '
        return 0
    fi
    return 1
}

# Multi-page randomized story catalog across Douyin (pages 1..5 -> offset 0,12,24,36,48, strict anti-repeat!)
story_douyin_catalog() {
    local req_page="${1:-}" rows= seed cat_eff bcount bucket page step part q cidx
    if douyin_in_cooldown; then return 13; fi
    seed=$(music_random_seed 2>/dev/null || printf 29)
    if [ "$scope" = story ]; then
        story_page_matches story_search_title douyin "$selection"
        return $?
    fi
    local base_page
    if [ -n "$req_page" ]; then
        base_page=$req_page
    else
        base_page=$(story_pick_page "$selection" "$seed")
    fi
    local step_list='0 1'
    [ -z "$req_page" ] || step_list='0'
    for step in $step_list; do
        ! douyin_in_cooldown || break
        if [ "$selection" = 儿童故事 ]; then
            cidx=$(( ((seed + base_page * 3 + step * 5) % 17) + 1 ))
            cat_eff=$(story_category_list | sed -n "${cidx}p")
        else
            cat_eff=$selection
        fi
        bcount=$(story_category_bucket_count "$cat_eff")
        bucket=$(( (seed + base_page + step * 3) % bcount ))
        if [ "$step" = 0 ]; then
            if [ $(( (seed + base_page) % 3 )) -eq 0 ]; then
                q=$(story_category_query "$cat_eff" "$bucket")
            else
                q=$(story_category_hashtag "$cat_eff" "$((seed + base_page))")
            fi
        else
            q=$(story_category_query "$cat_eff" "$bucket")
        fi
        [ "$step" = 0 ] || sleep 2.0
        # Always use page=1 (offset=0) so Douyin never triggers is_load_more verify_check!
        part=$(douyin_search story-cat "$q" "$cat_eff" "-" 1) || part=
        [ -n "$part" ] || continue
        part=$(printf '%s\n' "$part" | story_filter_played)
        [ -n "$part" ] || continue
        rows=${rows:+$rows$newline}$part
        [ -z "$rows" ] || break
    done
    if [ -n "$rows" ]; then
        printf '%s\n' "$rows" | douyin_shuffle_rows "$seed"
        return 0
    fi
    return 1
}

story_cache_lookup_plat() (
    local want_title="${1:-}" plat="${2:-}"
    [ -s "$bili_track_cache" ] && [ -n "$want_title" ] && [ -n "$plat" ] || return 1
    LX06_WANT="$want_title" LX06_PLAT="$plat" awk -F '\t' '
        function norm(s) {
            s = tolower(s)
            gsub(/[[:space:]《》「」『』【】（）()\-_~～·。，、！？!?,.:;]/, "", s)
            return s
        }
        BEGIN {
            want = norm(ENVIRON["LX06_WANT"])
            plat = ENVIRON["LX06_PLAT"]
            if (want == "") exit 1
            n1 = n2 = n3 = 0
        }
        NF == 7 && ($3 == "story" || $3 ~ /^cat:/) && $4 == plat && ($6 + 0) >= 45000 {
            if (plat == "bili") {
                if ($5 !~ /^BV/) next
                bv = $5; sub(/:.*/, "", bv)
                cid = ""; if (index($5, ":") > 0) { cid = $5; sub(/^[^:]*:/, "", cid) }
                key = "bilibili:" bv
                row = key "\t" $6 "\t哔哩哔哩\t" $2 "\t" ($1 != "" ? $1 : "-") "\tfull\t" cid
            } else if (plat == "douyin-aac") {
                if ($5 !~ /^[0-9]+$/) next
                key = "douyin-aac:" $5
                row = key "\t" $6 "\t抖音\t" $2 "\t" ($1 != "" ? $1 : "-") "\tfull\t0"
            } else {
                next
            }
            if (seen[key]++) next
            tn = norm($2)
            if (tn == want || tn == (want "的故事") || tn == (want "故事")) {
                r1[++n1] = row
            } else if (length(want) >= 4 && index(tn, want) > 0) {
                if ($2 ~ /评论区|免费获取|加微信|私信|领取/) r3[++n3] = row
                else r2[++n2] = row
            }
        }
        END {
            out = 0
            for (i = 1; i <= n1 && out < 6; i++) { print r1[i]; out++ }
            for (i = 1; i <= n2 && out < 6; i++) { print r2[i]; out++ }
            for (i = 1; i <= n3 && out < 6; i++) { print r3[i]; out++ }
            if (out == 0) exit 1
        }
    ' "$bili_track_cache" 2>/dev/null
)

story_cache_lookup_title() (
    local want_title="${1:-}" mode="${2:-douyin_first}"
    [ -s "$bili_track_cache" ] && [ -n "$want_title" ] || return 1
    local out=
    case "$mode" in
        douyin_only)
            if douyin_account_ready; then out=$(story_cache_lookup_plat "$want_title" douyin-aac) || out=; fi;;
        bili_only)
            if bili_account_ready; then out=$(story_cache_lookup_plat "$want_title" bili) || out=; fi;;
        douyin_first)
            if douyin_account_ready; then out=$(story_cache_lookup_plat "$want_title" douyin-aac) || out=; fi
            if [ -z "$out" ] && bili_account_ready; then out=$(story_cache_lookup_plat "$want_title" bili) || out=; fi;;
        *)
            if bili_account_ready; then out=$(story_cache_lookup_plat "$want_title" bili) || out=; fi
            if [ -z "$out" ] && douyin_account_ready; then out=$(story_cache_lookup_plat "$want_title" douyin-aac) || out=; fi;;
    esac
    [ -n "$out" ] || return 1
    printf '%s\n' "$out"
)

story_cache_category_unplayed() (
    local cat_name="$1" mode="$2" seed rows
    [ -s "$bili_track_cache" ] || return 1
    seed=$(music_random_seed) || seed=31
    rows=$(CAT="$cat_name" MODE="$mode" awk -F '\t' '
        BEGIN {cat=ENVIRON["CAT"]; mode=ENVIRON["MODE"]}
        NF==7 && $6+0>=45000 && $6+0<=1500000 && ($3=="cat:" cat || (cat=="儿童故事" && ($3=="story" || $3~/^cat:/))) {
            if($4=="bili" && mode!="douyin_only" && $5~/^BV[A-Za-z0-9]{10}(:[0-9]+)?$/) {
                split($5,id,":")
                print "bilibili:" id[1] "\t" $6 "\t哔哩哔哩\t" $2 "\t" ($1!=""?$1:"-") "\tfull\t" id[2]
            } else if($4=="douyin-aac" && mode!="bili_only" && $5~/^[0-9]+$/) {
                print "douyin-aac:" $5 "\t" $6 "\t抖音\t" $2 "\t" ($1!=""?$1:"-") "\tfull\t0"
            }
        }' "$bili_track_cache" | story_filter_played "$story_requested" | douyin_shuffle_rows "$seed" |
        awk -F '\t' -v mode="$mode" '
            {if ((mode=="bili_first" && $1~/^douyin/) || (mode=="douyin_first" && $1~/^bilibili/)) {
                if(b<16) alt[++b]=$0
            } else if(a<16) pri[++a]=$0}
            END {
                for(i=1;i<=a;i++) print pri[i]
                for(i=1;i<=b && i+a<=16;i++) print alt[i]
            }')
    [ -n "$rows" ] || return 1
    printf '%s\n' "$rows"
)

story_play_from_sources() {
    local rows= cache_rows= failure=0 sp_mode page_tail= page_extra= story_requested= from_cache=0
    music_account_ready || return 7
    public_clear_idle_scratch
    local old_req_pid=
    { read -r _ old_req_pid _ <"$state_dir/play-request"; } 2>/dev/null || old_req_pid=
    public_request_begin || return 4
    public_reclaim_old_tasks "$old_req_pid"
    music_trace request
    sp_mode=$(music_source_priority_mode)
    music_log "[提示] 故事点播 入口=$music_entry 模式=$scope 分类/故事=${selection:-儿童故事} 策略=$sp_mode"

    # Step 1: Check local story cache FIRST!
    # - Specific story title: repeats explicitly allowed.
    # - Category/theme: ONLY unplayed cached stories (strictly filtered by story_filter_played);
    #   starts playback in ~1.5s while public_build_queue fetches fresh online stories in background!
    if [ "$scope" = story ]; then
        if cache_rows=$(story_cache_lookup_title "$selection" "$sp_mode") && [ -n "$cache_rows" ]; then
            music_log "缓存命中 类型=故事 阶段=候选 故事=$selection 候选=$(printf '%s\n' "$cache_rows" | wc -l)"
            if ! public_prepare_play_context; then
                failure=$?; [ "$failure" = 5 ] && return 9; return "$failure"
            fi
            if from_cache=1 begin_public_playlist "$cache_rows"; then return 0; else failure=$?; fi
            case "$failure" in 2|4) return 4;; 3) return 3;; 5) return 9;; esac
            music_log "缓存回退 类型=故事 目标=在线搜索 原因=预检未通过 故事=$selection"
        else
            music_log "缓存未命中 类型=故事 故事=$selection"
        fi
    elif [ "$scope" = theme ]; then
        if cache_rows=$(story_cache_category_unplayed "$selection" "$sp_mode") && [ -n "$cache_rows" ]; then
            music_log "缓存命中 类型=故事 阶段=候选 分类=$selection 范围=未听 候选=$(printf '%s\n' "$cache_rows" | wc -l)"
            if ! public_prepare_play_context; then
                failure=$?; [ "$failure" = 5 ] && return 9; return "$failure"
            fi
            if begin_public_playlist "$cache_rows"; then return 0; else failure=$?; fi
            case "$failure" in 2|4) return 4;; 3) return 3;; 5) return 9;; esac
            music_log "缓存回退 类型=故事 目标=在线搜索 原因=预检未通过 分类=$selection 范围=未听"
        else
            music_log "缓存未命中 类型=故事 分类=$selection 范围=未听"
        fi
    fi

    # Step 2: Live multi-page anti-repeat search according to music_source_priority
    failure=0
    flock -u 9
    case "$sp_mode" in
        douyin_only)
            rows=$(public_network story_douyin_catalog) || failure=$?;;
        bili_only)
            rows=$(public_network story_bili_catalog) || failure=$?;;
        douyin_first)
            if douyin_account_ready && ! douyin_in_cooldown; then
                rows=$(public_network story_douyin_catalog) || failure=$?
            fi
            if [ -z "$rows" ] && ! douyin_auth_expired && bili_account_ready; then
                failure=0
                rows=$(public_network story_bili_catalog) || failure=$?
            fi;;
        *)
            if bili_account_ready; then
                rows=$(public_network story_bili_catalog) || failure=$?
            fi
            if [ -z "$rows" ] && ! bili_auth_expired && douyin_account_ready && ! douyin_in_cooldown; then
                failure=0
                rows=$(public_network story_douyin_catalog) || failure=$?
            fi;;
    esac
    public_lock_refill && public_request_current "$public_request" || return 9
    if music_auth_check_prompt >/dev/null; then return 7; fi
    [ "$failure" != 5 ] || return 9

    # Step 3: Fallback to unplayed cached stories if online search yielded nothing
    if [ -z "$rows" ] && [ "$scope" = theme ]; then
        rows=$(story_cache_category_unplayed "$selection" "$sp_mode") || rows=
        [ -z "$rows" ] || music_log "缓存回退 类型=故事 目标=未听缓存 原因=在线未命中 分类=$selection 候选=$(printf '%s\n' "$rows" | wc -l)"
    fi
    if [ -z "$rows" ]; then
        music_log "故事点播失败 模式=$scope 故事=${selection:-儿童故事}"
        return 1
    fi
    if ! public_prepare_play_context; then
        failure=$?; [ "$failure" = 5 ] && return 9; return "$failure"
    fi
    if public_begin_pick "$rows"; then return 0; else failure=$?; fi
    if [ "$failure" = 1 ]; then
        local sfb_rows= sfb_rc=0
        if [ "$sp_mode" = douyin_first ] && [ "${rows#douyin-aac:}" != "$rows" ] && bili_account_ready && ! bili_in_cooldown; then
            flock -u 9
            sfb_rows=$(public_network story_bili_catalog) || sfb_rc=$?
            public_lock_refill && public_request_current "$public_request" || return 9
            [ "$sfb_rc" != 5 ] || return 9
        elif [ "$sp_mode" = bili_first ] && [ "${rows#bilibili:}" != "$rows" ] && douyin_account_ready && ! douyin_in_cooldown; then
            flock -u 9
            sfb_rows=$(public_network story_douyin_catalog) || sfb_rc=$?
            public_lock_refill && public_request_current "$public_request" || return 9
            [ "$sfb_rc" != 5 ] || return 9
        fi
        if [ -n "$sfb_rows" ]; then
            music_log "故事主源起播未通过 回退备源 分类=${selection:-儿童故事}"
            if public_begin_pick "$sfb_rows"; then return 0; else failure=$?; fi
        fi
    fi
    if [ "$failure" = 3 ] && [ "${LX06_MCP_SESSION:-0}" = 1 ] && public_defer_pcm_pick "$rows"; then return 0; fi
    case "$failure" in 2|4) return 4;; 3) return 3;; 5) return 9;; esac
    return 8
}

play_from_sources() {
    local rows= cache_rows= failure=0 deferred_guard=1 deferred_receipt= deferred_released=0
    local old_req_pid= cache_title=
    music_account_ready || return 7
    public_clear_idle_scratch
    { read -r _ old_req_pid _ <"$state_dir/play-request"; } 2>/dev/null || old_req_pid=
    public_request_begin || return 4
    public_reclaim_old_tasks "$old_req_pid"
    music_trace request
    cache_title=${music_title:-${selection:-}}
    if [ "$scope" = song ] && [ -z "${music_title:-}" ]; then cache_title=${selection#*的}; fi
    case "$scope" in
        song|search|artist|album)
            local asr_norm n_scope n_art n_tit n_alb
            if asr_norm=$(bili_parser --asr-normalize "$bili_track_cache" "$scope" "${artist:--}" "${cache_title:--}" "${music_album:--}" 2>/dev/null) && [ -n "$asr_norm" ]; then
                IFS="$tab" read -r n_scope n_art n_tit n_alb <<ASR_EOF
$asr_norm
ASR_EOF
                [ "$n_art" = - ] && n_art=
                [ "$n_tit" = - ] && n_tit=
                [ "$n_alb" = - ] && n_alb=
                music_log "ASR纠偏 原=[$scope/${artist:--}/${cache_title:--}/${music_album:--}] -> 新=[$n_scope/${n_art:--}/${n_tit:--}/${n_alb:--}]"
                scope=$n_scope
                artist=$n_art
                music_album=$n_alb
                if [ "$scope" = song ] && [ -n "$artist" ] && [ -n "$n_tit" ]; then
                    music_title=$n_tit
                    cache_title=$n_tit
                    selection="${artist}的${n_tit}"
                elif [ "$scope" = album ]; then
                    [ -n "$n_alb" ] || music_album=$n_tit
                    cache_title=${music_album:-$n_tit}
                    selection="${artist:+${artist}的}${cache_title}专辑"
                elif [ "$scope" = artist ]; then
                    selection="${artist}的歌"
                    cache_title=$selection
                else
                    music_title=$n_tit
                    cache_title=$n_tit
                    selection=$n_tit
                fi
            fi;;
    esac
    music_log "[提示] 搜歌请求 入口=$music_entry 类别=$scope 歌手=${artist:--} 歌名=${cache_title:-随机播放歌曲} 专辑=${music_album:--}"
    # Step 1: Check persistent TSV ID caches (Bilibili & Douyin) according to priority.
    local cache_mode full_cache_title=
    cache_mode=$(music_source_priority_mode)
    if [ "$scope" = song ] && [ -n "${artist:-}" ] && [ -n "$cache_title" ]; then
        full_cache_title="${artist}的${cache_title}"
    fi
    case "$scope" in
        song|search)
            cache_rows=
            case "$cache_mode" in
                douyin_only)
                    cache_rows=$(douyin_cache_lookup "${artist:-}" "$cache_title") || cache_rows=
                    if [ -z "$cache_rows" ] && [ -n "$full_cache_title" ]; then
                        cache_rows=$(douyin_cache_lookup "" "$full_cache_title") || cache_rows=
                    fi;;
                douyin_first)
                    if douyin_account_ready; then
                        cache_rows=$(douyin_cache_lookup "${artist:-}" "$cache_title") || cache_rows=
                        if [ -z "$cache_rows" ] && [ -n "$full_cache_title" ]; then
                            cache_rows=$(douyin_cache_lookup "" "$full_cache_title") || cache_rows=
                        fi
                    fi
                    if [ -z "$cache_rows" ] && bili_account_ready && { ! douyin_account_ready || douyin_in_cooldown; }; then
                        cache_rows=$(bili_cache_lookup "${artist:-}" "$cache_title") || cache_rows=
                        if [ -z "$cache_rows" ] && [ -n "$full_cache_title" ]; then
                            cache_rows=$(bili_cache_lookup "" "$full_cache_title") || cache_rows=
                        fi
                    fi;;
                bili_only)
                    cache_rows=$(bili_cache_lookup "${artist:-}" "$cache_title") || cache_rows=
                    if [ -z "$cache_rows" ] && [ -n "$full_cache_title" ]; then
                        cache_rows=$(bili_cache_lookup "" "$full_cache_title") || cache_rows=
                    fi;;
                *)
                    if bili_account_ready; then
                        cache_rows=$(bili_cache_lookup "${artist:-}" "$cache_title") || cache_rows=
                        if [ -z "$cache_rows" ] && [ -n "$full_cache_title" ]; then
                            cache_rows=$(bili_cache_lookup "" "$full_cache_title") || cache_rows=
                        fi
                    elif douyin_account_ready; then
                        cache_rows=$(douyin_cache_lookup "${artist:-}" "$cache_title") || cache_rows=
                        if [ -z "$cache_rows" ] && [ -n "$full_cache_title" ]; then
                            cache_rows=$(douyin_cache_lookup "" "$full_cache_title") || cache_rows=
                        fi
                    fi;;
            esac
            if [ -n "$cache_rows" ]; then
                music_log "缓存命中 类型=故事 阶段=候选 歌手=${artist:--} 故事=$cache_title 候选=$(printf '%s\n' "$cache_rows" | wc -l)"
                if ! public_prepare_play_context; then
                    failure=$?; [ "$failure" = 5 ] && return 9; return "$failure"
                fi
                if begin_public_playlist "$cache_rows"; then return 0; else failure=$?; fi
                case "$failure" in
                    2|4) return 4;;
                    3)
                        if [ "${LX06_MCP_SESSION:-0}" = 1 ] && public_defer_pcm_pick "$cache_rows"; then return 0; fi
                        return 3;;
                    5) return 9;;
                esac
                music_log "缓存回退 类型=故事 目标=在线搜索 原因=预检未通过 歌手=${artist:--} 故事=$cache_title"
            else
                music_log "缓存未命中 类型=故事 歌手=${artist:--} 故事=$cache_title"
            fi;;
        random)
            if cache_rows=$(bili_cache_random_rows) && [ -n "$cache_rows" ]; then
                music_log "缓存命中 类型=故事 阶段=候选 模式=随机 候选=$(printf '%s\n' "$cache_rows" | wc -l)"
                if ! public_prepare_play_context; then
                    failure=$?; [ "$failure" = 5 ] && return 9; return "$failure"
                fi
                if begin_public_playlist "$cache_rows"; then return 0; else failure=$?; fi
                case "$failure" in
                    2|4) return 4;;
                    3)
                        if [ "${LX06_MCP_SESSION:-0}" = 1 ] && public_defer_pcm_pick "$cache_rows"; then return 0; fi
                        return 3;;
                    5) return 9;;
                esac
                music_log "缓存回退 类型=故事 目标=在线搜索 原因=预检未通过 模式=随机"
            else
                music_log "缓存未命中 类型=故事 模式=随机"
            fi;;
        theme)
            local cat_pmode cat_pri_cnt=0
            cat_pmode=$(music_source_priority_mode 2>/dev/null || printf bili_only)
            if cache_rows=$(music_cache_category_rows "$selection" "$cat_pmode") && [ -n "$cache_rows" ]; then
                case "$cat_pmode" in
                    douyin_first|douyin_only) cat_pri_cnt=$(printf '%s\n' "$cache_rows" | grep -c '^douyin-aac:' || true);;
                    *) cat_pri_cnt=$(printf '%s\n' "$cache_rows" | grep -c '^bilibili:' || true);;
                esac
            fi
            if [ "$cat_pri_cnt" -ge 3 ]; then
                music_log "缓存命中 类型=故事 阶段=候选 分类=$selection 候选=$(printf '%s\n' "$cache_rows" | wc -l)"
                if ! public_prepare_play_context; then
                    failure=$?; [ "$failure" = 5 ] && return 9; return "$failure"
                fi
                if begin_public_playlist "$cache_rows"; then return 0; else failure=$?; fi
                case "$failure" in
                    2|4) return 4;;
                    3)
                        if [ "${LX06_MCP_SESSION:-0}" = 1 ] && public_defer_pcm_pick "$cache_rows"; then return 0; fi
                        return 3;;
                    5) return 9;;
                esac
                music_log "缓存回退 类型=故事 目标=在线搜索 原因=预检未通过 分类=$selection"
            else
                music_log "缓存未命中 类型=故事 分类=$selection 主源候选=$cat_pri_cnt"
            fi;;
        artist)
            local art_pmode art_pri_cnt=0
            art_pmode=$(music_source_priority_mode 2>/dev/null || printf bili_only)
            if [ -n "${artist:-}" ] && cache_rows=$(bili_cache_artist_rows "$artist") && [ -n "$cache_rows" ]; then
                case "$art_pmode" in
                    douyin_first|douyin_only) art_pri_cnt=$(printf '%s\n' "$cache_rows" | grep -c '^douyin-aac:' || true);;
                    *) art_pri_cnt=$(printf '%s\n' "$cache_rows" | grep -c '^bilibili:' || true);;
                esac
            fi
            if [ "$art_pri_cnt" -ge 3 ]; then
                music_log "缓存命中 类型=故事 阶段=候选 歌手=$artist 候选=$(printf '%s\n' "$cache_rows" | wc -l)"
                if ! public_prepare_play_context; then
                    failure=$?; [ "$failure" = 5 ] && return 9; return "$failure"
                fi
                if begin_public_playlist "$cache_rows"; then return 0; else failure=$?; fi
                case "$failure" in
                    2|4) return 4;;
                    3)
                        if [ "${LX06_MCP_SESSION:-0}" = 1 ] && public_defer_pcm_pick "$cache_rows"; then return 0; fi
                        return 3;;
                    5) return 9;;
                esac
                music_log "缓存回退 类型=故事 目标=在线搜索 原因=预检未通过 歌手=$artist"
            else
                music_log "缓存未命中 类型=故事 歌手=$artist 主源候选=$art_pri_cnt"
            fi;;
    esac
    # Step 2: Parallel multi-variant search + pipelined preflight for song/search.
    if [ "$scope" = song ] || [ "$scope" = search ]; then
        if ! public_prepare_play_context; then
            failure=$?; [ "$failure" = 5 ] && return 9; return "$failure"
        fi
        if public_parallel_variant_play "$cache_title"; then return 0; else failure=$?; fi
        case "$failure" in 2|4) return 4;; 3) return 3;; 5) return 9;; 8) return 8;; esac
        music_log "点歌失败 入口=$music_entry 歌手=${artist:--} 歌名=$cache_title 专辑=${music_album:--} 错误码=$failure"
        return 1
    fi
    # Step 3: Live catalog lookup for artist / album / chart / theme / random fallback.
    failure=0
    flock -u 9
    rows=$(public_search_pick) || failure=$?
    public_lock_refill && public_request_current "$public_request" || return 9
    if [ "$failure" = 5 ]; then return 9; fi
    if [ -z "$rows" ] && [ "$scope" = artist ] && [ -n "${artist:-}" ]; then
        if rows=$(bili_cache_artist_rows "$artist") && [ -n "$rows" ]; then
            failure=0
            music_log "缓存回退 类型=故事 目标=共享缓存 原因=在线未命中 歌手=$artist 候选=$(printf '%s\n' "$rows" | wc -l)"
        fi
    fi
    case "$failure" in 0) ;; 5) return 9;; *) music_trace catalog-failed; return 5;; esac
    [ -n "$rows" ] || { music_trace catalog-empty; music_log "点歌失败 入口=$music_entry 歌手=${artist:--} 歌名=${cache_title:-随机播放歌曲} 专辑=${music_album:--} 错误码=1"; return 1; }
    music_trace catalog-ready
    if ! public_prepare_play_context; then
        failure=$?; [ "$failure" = 5 ] && return 9; return "$failure"
    fi
    if public_begin_pick "$rows"; then return 0; else failure=$?; fi
    if [ "$failure" = 3 ] && [ "${LX06_MCP_SESSION:-0}" = 1 ] &&
        public_defer_pcm_pick "$rows"; then return 0; fi
    case "$failure" in 2|4) return 4;; 3) return 3;; 5) return 9;; esac
    music_log "点歌失败 入口=$music_entry 歌手=${artist:--} 歌名=${cache_title:-随机播放歌曲} 专辑=${music_album:--} 错误码=8"
    return 8
}

public_track_ended() {
    local duration="$1" position="$2" elapsed="$3" remaining
    [ "$duration" -gt 0 ] && [ "$elapsed" -ge 0 ] && [ "$elapsed" -le 6000 ] || return 1
    [ "$(public_player_key)" = idle ] || return 1
    remaining=$((duration - position))
    [ "$remaining" -ge 0 ] && [ "$remaining" -le "$((elapsed + 1500))" ]
}

# The local M4A decoder can pin position at EOF without changing status.
# Require an unchanged terminal position; ordinary buffering and pauses
# before the end must not advance the queue.
public_pinned_eof() {
    { [ "$1" = 哔哩哔哩 ] || [ "$1" = 抖音 ]; } && [ "$2" -gt 0 ] && [ "$3" -ge "$2" ] &&
        [ "$3" = "$4" ] && [ "$5" -ge 2000 ]
}

public_read_mode() {
    queue_mode=ordered
    queue_resume=ordered
    if [ -f "$state_dir/mode" ]; then
        read -r queue_mode queue_resume <"$state_dir/mode" || :
        case "$queue_mode" in ordered|single|shuffle) ;; *) queue_mode=ordered;; esac
        case "$queue_resume" in shuffle) ;; *) queue_resume=ordered;; esac
    fi
}

# Exact aliases only. A title that contains one of these words still goes to search.
public_mode_word() {
    case "$1" in
        single|单曲循环|开启单曲循环|打开单曲循环|这首歌单曲循环) printf '%s\n' single;;
        ordered|顺序播放|按顺序播放|按歌单顺序播放|切换到顺序播放) printf '%s\n' ordered;;
        shuffle|随机播放|打乱播放|打乱歌单|切换到随机播放) printf '%s\n' shuffle;;
        cancel|取消单曲循环|关闭单曲循环|退出单曲循环|不要单曲循环) printf '%s\n' cancel;;
        *) return 1;;
    esac
}

public_set_mode() {
    local target="$1" message
    public_can_set_mode || error '请先播放一首歌，再切换播放方式。'
    public_read_mode
    case "$target" in
        single) [ "$queue_mode" = single ] || queue_resume=$queue_mode; queue_mode=single; message='已开启故事循环。';;
        ordered) queue_mode=ordered; queue_resume=ordered; message='已切换到顺序播放。';;
        shuffle) queue_mode=shuffle; queue_resume=shuffle; message='已切换到随机播放。';;
        cancel) [ "$queue_mode" != single ] || queue_mode=$queue_resume; message='已取消故事循环。';;
        *) return 1;;
    esac
    printf '%s %s\n' "$queue_mode" "$queue_resume" >"$state_dir/mode.new" &&
        mv -f "$state_dir/mode.new" "$state_dir/mode" || error '未能保存播放方式。'
    music_trace mode-applied
    public_clear_prepared
    local _ed=1
    case "$target" in
        single) _ed=$(music_end_dialog_flag end_dialog_single);;
        cancel) _ed=$(music_end_dialog_flag end_dialog_cancel_single);;
    esac
    printf '{"code":0,"end_dialog":%s,"mode":"%s","message":"%s"}\n' "$_ed" "$queue_mode" "$message"
}

public_can_set_mode() {
    local slot
    [ -s "$state_dir/public-queue" ] &&
        { read -r slot <"$state_dir/public-slot"; } 2>/dev/null &&
        public_read_receipt || return 1
    case "$slot" in a|b) ;; *) return 1;; esac
    [ -s "$state_dir/public-$slot.m4a" ] || [ -d "$state_dir/public-$slot.pcm" ]
}

story_ordered_next() {
    awk -v cur="$1" -v size="$2" -v exclude="$3" '
        /^[0-9]+$/ { seen[$1+0]=1 }
        END {
            split(exclude,ids," ")
            for (i in ids) seen[ids[i]+0]=1
            for(k=1;k<size;k++){
                idx=(cur-1+k)%size+1
                if(!seen[idx]) {print idx;exit 0}
            }
            exit 1
        }' "$state_dir/visited"
}
public_next_index() {
    local mode="$1" current="$2" size="$3"
    if [ "$mode" = single ]; then printf '%s\n' "$current"; return; fi
    [ "$size" -gt 1 ] || return 1
    if [ "$mode" = shuffle ]; then
        public_shuffle_retry "$current" "$size" ''
    else
        story_ordered_next "$current" "$size" ""
    fi
}

public_shuffle_retry() {
    local current="$1" size="$2" exclude="$3" roll
    roll=$(music_random_seed) || return 1
    case "$roll" in ''|*[!0-9]*) return 1;; esac
    { cat "$state_dir/visited" 2>/dev/null || :; } | awk \
        -v current="$current" -v size="$size" -v roll="$roll" -v exclude="$exclude" '
        /^[0-9]+$/ { seen[$1 + 0] = 1 }
        END {
            split(exclude, items, " ")
            for (k in items) excluded[items[k] + 0] = 1
            for (i = 1; i <= size; i++) if (i != current && !excluded[i] && !seen[i]) unseen++
            for (i = 1; i <= size; i++)
                if (i != current && !excluded[i] && !seen[i]) choices[++n] = i
            if (n) print choices[roll % n + 1]; else exit 1
        }'
}

public_mark_visited() {
    if ! awk -v idx="$2" '$1 == idx { found=1 } END {exit !found}' "$state_dir/visited" 2>/dev/null; then
        printf '%s\n' "$2" >>"$state_dir/visited"
    fi
}

public_clear_prepared() {
    rm -f "$state_dir/prepared" "$state_dir/prepared.new" "$state_dir/prepared.m4a"
}

# Resolve another complete copy before advancing past an unavailable song.
# The caller holds control.lock and still owns the current playlist.
public_start_same_queue_song() {
    local original="$1" slot="$2" choice="${3:-}" rows row result=0
    [ -n "${refill_receipt:-}" ] || return 1
    flock -u 9
    rows=$(public_search_exact_alternatives "$original") || result=$?
    if [ "$choice" = ranked ] && [ "$result" != 5 ]; then
        rows="$original${rows:+$newline$rows}"
        rows=$(public_network public_rank_song_rows "$rows") || result=$?
    fi
    public_lock_refill && public_refill_can_commit || return 5
    [ "$result" != 5 ] || return 5
    [ -n "$rows" ] && [ "$(sed -n "${next_index}p" "$state_dir/public-queue")" = "$original" ] || return 1
    while IFS= read -r row; do
        result=0
        public_start "$row" "$slot" || result=$?
        case "$result" in
            0|2) next_row=$row; return "$result";;
            1|10) :;;
            *) return "$result";;
        esac
    done <<EOF
$rows
EOF
    return 1
}

public_store_queue_source() {
    local index="$1" previous="$2" row="$3"
    [ "$row" != "$previous" ] || return 0
    [ "$(sed -n "${index}p" "$state_dir/public-queue")" = "$previous" ] || return 1
    { printf '%s\n' "$row"; cat "$state_dir/public-queue"; } |
        awk -v "line=$index" 'NR == 1 { replacement=$0; next } NR == line+1 { $0=replacement } { print }' \
            >"$state_dir/public-queue.new" || return 1
    mv -f "$state_dir/public-queue.new" "$state_dir/public-queue" || return 1
    music_trace queue-source-replaced
}

# The current slot remains intact while searching/downloading a replacement.
# Only a candidate that failed before touching the player (code 1) can be
# skipped. Memory limits or an unconfirmed submission must end the attempt.
public_start_next() {
    local current_index="$1" size="$2" current_slot="$3" mode="$4" verb="${5:-next}"
    local candidate_slot reuse attempts=0 remaining result exclude= step=1 preferred
    previous_from_history=0
    case "$verb" in
        replay) next_index=$current_index;;
        previous)
            step=$((size - 1))
            [ "$size" -gt 1 ] || return 1
            next_index=$(tail -n 1 "$state_dir/history" 2>/dev/null) || next_index=
            case "$next_index" in ''|*[!0-9]*) next_index=0;; esac
            if [ "$next_index" -ge 1 ] && [ "$next_index" -le "$size" ] && [ "$next_index" != "$current_index" ]; then
                previous_from_history=1
            else
                next_index=$(((current_index + size - 2) % size + 1))
            fi;;
        next)
            next_index=$(public_next_index "$mode" "$current_index" "$size") || return 1;;
        *) return 1;;
    esac
    case "$current_slot" in a) candidate_slot=b;; *) candidate_slot=a;; esac
    reuse=
    remaining=$((size - 1))
    if [ "$next_index" = "$current_index" ]; then
        if [ ! -d "$state_dir/public-$current_slot.pcm" ] && ! public_pcm_binary >/dev/null; then
            candidate_slot=$current_slot
            reuse=repeat
        fi
        remaining=$size
        [ "$verb" != replay ] || remaining=1
    fi
    # Lowest-click cap: try at most 3 stories per transition (0 replacement searches!).
    [ "$remaining" -le 3 ] || remaining=3
    while [ "$attempts" -lt "$remaining" ]; do
        next_slot=$candidate_slot
        next_row=$(sed -n "${next_index}p" "$state_dir/public-queue") || return 1
        next_original_row=$next_row
        if [ -n "$next_row" ] && public_start "$next_row" "$candidate_slot" "$reuse"; then
            return 0
        else
            result=$?
        fi
        if [ "$candidate_slot" != "$current_slot" ] && [ "$result" != 2 ] && [ "$result" != 5 ]; then
            public_clear_slot "$candidate_slot"
        fi
        [ "$result" = 1 ] || return "$result"
        attempts=$((attempts + 1))
        [ "$attempts" -lt "$remaining" ] || return 1
        case "$current_slot" in a) candidate_slot=b;; *) candidate_slot=a;; esac
        reuse=
        if [ "$mode" = shuffle ] && [ "$verb" = next ]; then
            exclude="$exclude $next_index"
            next_index=$(public_shuffle_retry "$current_index" "$size" "$exclude") || return 1
        elif [ "$verb" = next ] && [ "$mode" != single ]; then
            exclude="$exclude $next_index"
            next_index=$(story_ordered_next "$current_index" "$size" "$exclude") || return 1
        else
            next_index=$(((next_index - 1 + step) % size + 1))
            if [ "$next_index" = "$current_index" ]; then next_index=$(((next_index - 1 + step) % size + 1)); fi
        fi
    done
    return 1
}

public_announce_skip() {
    local title
    [ "${announced_skip:-}" != "$refill_skip" ] || return 0
    IFS="$tab" read -r _ _ _ title _ <<EOF
$1
EOF
    [ -n "$title" ] && [ "${#title}" -le 112 ] || return 0
    announced_skip=$refill_skip
    printf '%s\t%s\n' "$refill_skip" "$title" >"$state_dir/skip-title.new" &&
        mv -f "$state_dir/skip-title.new" "$state_dir/skip-title" || return 0
    music_trace skip-title-ready
    [ "$skip_entry" = official ] || return 0
    if [ -n "${announce_pid:-}" ] && kill -0 "$announce_pid" 2>/dev/null; then return 0; fi
    (
        exec 9>&-
        music_trace skip-speech-start
        /bin/wakeup.sh --lx06-music-announce "播放歌曲$title"
        music_trace skip-speech-end
    ) </dev/null >/dev/null 2>&1 &
    announce_pid=$!
}

public_update_history() {
    local previous="$1" index="$2" pop="$3"
    [ "$previous" != "$index" ] || return 0
    if [ "$pop" = 1 ]; then
        sed '$d' "$state_dir/history" >"$state_dir/history.new" || return 1
    else
        { tail -n 99 "$state_dir/history" 2>/dev/null || :; printf '%s\n' "$previous"; } >"$state_dir/history.new" || return 1
    fi
    mv -f "$state_dir/history.new" "$state_dir/history"
}

# Only stop a still-owned terminal snapshot. After a failed continuation,
# a pause or an unidentifiable player must retain its cache.
public_finish_eof() {
    local slot="$1" reply
    [ "$public_proven_eof" = 1 ] && public_refill_can_commit && public_snapshot || return 1
    public_can_replace "$public_guard_key" "$public_guard_position" "$public_guard_stamp" || return 1
    if [ "$(public_player_key)" != idle ]; then
        public_refill_can_commit && public_snapshot &&
            public_can_replace "$public_guard_key" "$public_guard_position" "$public_guard_stamp" || return 1
        if [ "$(public_player_key)" != idle ]; then
            reply=$(stop_player) && [ "$(get "$reply" '@.code')" = 0 ] || return 1
        fi
    fi
    public_refill_can_commit || return 1
    public_reclaim_stopped_cache "$slot" || return 1
    [ ! -f "$state_dir/public-slot" ] || return 1
    music_stock_light off || :
}

public_refill() {
    local current index=1 slot next_slot total origin
    local last_duration="$1" last_pos="$2" last_clock="$3" now manual next_index next_row next_original_row result
    local failures=0 unknown_since= advancing=1 transition key current_player_key position stamp busy ended=0
    local terminal_since= terminal_pos= last_busy=0 stream_failed
    local public_guard_key public_guard_position public_guard_stamp public_automatic public_proven_eof
    local refill_receipt="${4:-}" playlist_gen="${4:-}" refill_mode public_receipt skip_id refill_skip light_position same_track
    local next_build_allowed build_until=0 build_round=0 build_pid= next_mode skip_action skip_entry command old_index previous_from_history=0
    local visited_cnt=1 unseen_cnt=0 rem_ms=0 need_lazy_build=0
    local announced_skip= next_tit= next_art=
    local memory_retry_at=0 memory_retry_skip= memory_retry_until=0
    local lamp_state= lamp_update_at=0 next_lamp
    local stock_guard_until=$((last_clock + 12000)) stock_guard_next=0 _sg_info
    total=$(wc -l <"$state_dir/public-queue") || return 1
    [ "$total" -gt 0 ] && [ "$total" -le 100 ] || return 1
    current=$(sed -n '1p' "$state_dir/public-queue") || return 1
    read -r slot <"$state_dir/public-slot" || return 1
    public_refill_still_owns || { music_trace worker-rejected; return 1; }
    renice 10 "$$" >/dev/null 2>&1 || :
    music_trace worker-admitted
    # Never fire background refill right after playback starts (45s guard for normal stories; 15s for <=65s stories).
    local init_guard=45000
    if [ "${last_duration:-0}" -gt 0 ] && [ "$last_duration" -le 65000 ]; then init_guard=15000; fi
    next_build_allowed=$((last_clock + init_guard))
    music_ring_start
    while [ -f "$state_dir/public-slot" ]; do
        sleep 0.2
        flock -n 9 || continue
        public_refill_still_owns || return 0
        if [ -d "$state_dir/public-$slot.pcm" ] && now=$(uptime_millis) &&
           [ "$now" -lt "$stock_guard_until" ] && [ "$now" -ge "$stock_guard_next" ]; then
            stock_guard_next=$((now + 1000))
            if _sg_info=$(status) && player_fields "$_sg_info"; then
                case "$play_status:$play_type" in
                    1:3|1:5|2:3|2:5) stop_player >/dev/null 2>&1 || : ;;
                esac
            fi
        fi
        if public_request_current; then
            flock -u 9
            continue
        fi
        if ! public_snapshot; then
            terminal_since= terminal_pos=
            music_stock_light gain-only || :
            flock -u 9
            failures=$((failures + 1))
            # Unknown player state is not permission to unlink its files.
            if [ "$failures" -ge 20 ]; then public_note_exit status-unavailable; return 1; fi
            continue
        fi
        failures=0
        IFS="$tab" read -r _ _ origin _ <<EOF
$current
EOF
        if ! now=$(uptime_millis) || ! public_read_player_key; then
            terminal_since= terminal_pos=
            music_stock_light gain-only || :
            flock -u 9
            # Speech may temporarily obscure player metadata. Persistent
            # unidentifiable playback is never a reason to take over or unlink.
            if [ -n "$now" ]; then
                unknown_since=${unknown_since:-$now}
                if [ "$((now - unknown_since))" -ge 90000 ]; then
                    public_note_exit unidentified-player
                    return 1
                fi
            fi
            continue
        fi
        key=$current_player_key
        unknown_since=
        position=$play_position stamp=$now
        light_position=
        same_track=1
        case "$key" in
            idle) light_position=off;;
            [12]::*)
                if [ "$play_duration" != "$last_duration" ] || [ "$position" -lt "$last_pos" ] ||
                   [ "$((position - last_pos))" -gt "$((now - last_clock + 1500))" ]; then
                    ended=0 advancing=0 terminal_since= terminal_pos=
                    # Stock wake/TTS can reopen the same file and reset the
                    # reported position. Only an exact file match re-anchors it.
                    if public_player_holds_slot "$slot"; then
                        last_duration=$play_duration last_pos=$position last_clock=$now
                        music_trace refill-rebased
                    else
                        same_track=0
                    fi
                fi
                if [ "$same_track" = 1 ]; then
                    light_position=$position
                    if [ "$play_status" = 2 ] || [ "$position" -ge "$play_duration" ]; then light_position=off; fi
                fi;;
        esac
        if [ -n "$light_position" ] && [ ! -e "$state_dir/pending-slot" ] && ! public_request_current; then
            if [ "$light_position" = off ]; then next_lamp=off; else next_lamp=play; fi
        else
            light_position=gain-only next_lamp=gain-only
        fi
        # PCM focus changes are published by the native wake hooks and
        # sampled by the renderer. Avoid spawning the LED status pipeline
        # twice a second during otherwise steady playback.
        if [ ! -d "$state_dir/public-$slot.pcm" ] || [ "$lamp_state" != "$next_lamp" ] ||
           [ "$now" -ge "$lamp_update_at" ]; then
            music_stock_light "$light_position" || :
            lamp_state=$next_lamp lamp_update_at=$((now + 1400))
        fi
        skip_id= skip_action=
        if [ -e "$state_dir/skip" ] && ! public_read_skip; then rm -f "$state_dir/skip"; fi
        if [ -n "${build_pid:-}" ] && ! kill -0 "$build_pid" 2>/dev/null; then
            total=$(wc -l <"$state_dir/public-queue") || return 1
            [ "$total" -gt 0 ] && [ "$total" -le 100 ] || return 1
            build_pid=
        fi
        visited_cnt=$(wc -l <"$state_dir/visited" 2>/dev/null || printf 1)
        case "$visited_cnt" in ''|*[!0-9]*) visited_cnt=1;; esac
        unseen_cnt=$((total - visited_cnt))
        [ "$unseen_cnt" -ge 0 ] || unseen_cnt=0
        # Edge-of-queue incremental story refill: ONLY trigger when truly on the last story (unseen_cnt==0)!
        if [ -z "${build_pid:-}" ] && [ "$#" -eq 8 ] && [ -n "$5" ] && [ "$total" -lt 80 ] && [ "$build_round" -lt 12 ]; then
            need_lazy_build=0
            if [ -n "$skip_id" ] && [ "$skip_action" != replay ] && [ "$skip_action" != previous ] && [ "$unseen_cnt" -le 0 ]; then
                need_lazy_build=1
            elif [ "$unseen_cnt" -le 0 ] && [ "$now" -ge "$next_build_allowed" ] && ! public_dialog_busy 1; then
                public_read_mode
                if [ "$queue_mode" != single ] && [ "${play_duration:-0}" -gt 0 ]; then
                    rem_ms=$((play_duration - position))
                    if [ "$rem_ms" -le 30000 ] || { [ "$play_duration" -le 60000 ] && [ "$position" -ge $((play_duration / 2)) ]; }; then
                        need_lazy_build=1
                    fi
                fi
            fi
            if [ "$need_lazy_build" = 1 ]; then
                build_round=$((build_round + 1))
                build_until=$((now + 18000))
                next_build_allowed=$((now + 90000))
                public_build_queue "$playlist_gen" "$current" "$5" "$6" "$7" "$8" "$total" "$build_round" 9>&- &
                build_pid=$!
            fi
        fi
        flock -u 9
        busy=0
        if public_music_switch_waits; then busy=1; fi
        if [ "$busy" != "$last_busy" ]; then
            if [ "$busy" = 1 ]; then music_trace refill-dialog; else music_trace refill-owned; fi
            last_busy=$busy
        fi
        transition=
        case "$key" in
            idle)
                stream_failed=0
                if public_pcm_state "$slot"; then
                    ended=0
                    case "$pcm_phase" in done|error) public_pcm_note_finish "$slot";; esac
                    [ "$pcm_phase" != done ] || ended=1
                    [ "$pcm_phase" != error ] || stream_failed=1
                elif [ ! -s "$state_dir/public-$slot.m4a" ]; then
                    ended=0 terminal_since= terminal_pos=
                elif { [ -n "$terminal_since" ] && [ "$((now - terminal_since))" -ge 2000 ]; } ||
                     { [ "$advancing" = 1 ] && public_track_ended "$last_duration" "$last_pos" "$((now - last_clock))"; }; then
                    ended=1
                    if flock -n 9; then
                        if public_refill_still_owns && [ ! -f "$state_dir/pending-slot" ] &&
                            (public_snapshot && [ "$(public_player_key)" = idle ]); then
                            printf '%s %s\n' "$refill_receipt" "$now" >"$state_dir/ended"
                        fi
                        flock -u 9
                    fi
                fi
                [ "$busy" = 0 ] || continue
                if [ -n "$skip_id" ]; then
                    transition=next
                elif [ "$ended" = 1 ]; then
                    transition=end
                elif [ "$stream_failed" = 1 ]; then
                    transition=failed
                else
                    flock -n 9 || continue
                    public_refill_still_owns || return 0
                    if [ ! -f "$state_dir/pending-slot" ] && [ ! -e "$state_dir/skip" ] && ! public_request_current; then
                        public_reclaim_stopped_cache "$slot" || :
                    fi
                    flock -u 9
                    if [ ! -f "$state_dir/public-slot" ]; then
                        public_note_exit stopped
                        music_stock_light off || :
                        return 0
                    fi
                    continue
                fi;;
            1::*|2::*)
                if [ "$same_track" = 0 ]; then
                    [ "$busy" = 0 ] || continue
                    public_note_exit track-changed
                    return 0
                fi
                ended=0
                if [ ! -d "$state_dir/public-$slot.pcm" ] && [ "$origin" = 哔哩哔哩 ] && [ "$position" -ge "$play_duration" ] && [ "$advancing" = 1 ]; then
                    if [ "$position" != "$terminal_pos" ]; then terminal_since=$now terminal_pos=$position; fi
                else
                    terminal_since= terminal_pos=
                    [ "$play_status" != 2 ] || advancing=0
                fi
                if [ -n "$skip_id" ]; then
                    transition=next
                elif [ -n "$terminal_since" ] && public_pinned_eof "$origin" "$play_duration" "$position" "$terminal_pos" "$((now - terminal_since))"; then
                    transition=end
                else
                    if [ "$play_status" = 1 ] && [ "$play_position" -gt "$last_pos" ]; then
                        last_pos=$play_position last_clock=$now advancing=1
                    fi
                    continue
                fi;;
            *)
                ended=0 advancing=0 terminal_since= terminal_pos=
                [ "$busy" = 0 ] && flock -n 9 || continue
                public_refill_still_owns || return 0
                if [ ! -e "$state_dir/pending-slot" ] && ! public_request_current && ! public_dialog_busy &&
                   public_reclaim_native_cache; then
                    public_note_exit foreign-track
                    return 0
                fi
                flock -u 9;;
        esac
        flock -n 9 || continue
        public_refill_still_owns || return 0
        [ "$(cat "$state_dir/public-slot" 2>/dev/null)" = "$slot" ] || return 0
        manual=0 public_automatic=1 public_proven_eof=0
        refill_skip=$skip_id command=next
        if [ "$transition" = next ]; then manual=1 public_automatic=0 command=${skip_action:-next}; fi
        if [ "$now" -lt "$memory_retry_at" ] &&
           { [ "$manual" = 0 ] || [ "$memory_retry_skip" = "$refill_skip" ]; }; then
            flock -u 9
            continue
        fi
        case "$transition" in end|failed) public_proven_eof=1;; esac
        if [ -f "$state_dir/pending-slot" ] || public_request_current || public_music_switch_waits || ! public_snapshot ||
           ! public_skip_unchanged || ! public_can_replace "$key" "$position" "$stamp" || ! public_guard_replacement; then
            flock -u 9
            continue
        fi
        public_read_mode
        if [ "$transition" = failed ]; then
            # The current stream has exhausted its resume attempts. Keep
            # the verified playlist moving without retrying bad bytes forever.
            [ "$queue_mode" != single ] || queue_mode=$queue_resume
            music_trace refill-stream-failed
        fi
        refill_mode="$queue_mode:$queue_resume"
        total=$(wc -l <"$state_dir/public-queue") || return 1
        [ "$total" -gt 0 ] && [ "$total" -le 100 ] || return 1
        visited_cnt=$(wc -l <"$state_dir/visited" 2>/dev/null || printf 1)
        case "$visited_cnt" in ''|*[!0-9]*) visited_cnt=1;; esac
        unseen_cnt=$((total - visited_cnt))
        [ "$unseen_cnt" -ge 0 ] || unseen_cnt=0
        if [ "$unseen_cnt" -le 0 ] && [ "$command" != replay ] && [ "$command" != previous ] &&
           { [ "$manual" = 1 ] || [ "$queue_mode" != single ]; } &&
           [ "$now" -lt "$build_until" ] && [ -n "${build_pid:-}" ] && kill -0 "$build_pid" 2>/dev/null; then
            flock -u 9
            continue
        fi
        if [ "$manual" != 1 ] && [ "$queue_mode" != single ] && [ "$unseen_cnt" -le 0 ] && [ "$public_proven_eof" = 1 ]; then
            if public_finish_eof "$slot"; then music_trace refill-eof-single-track; return 0; fi
            flock -u 9
            sleep 2
            continue
        fi
        if [ "$manual" = 1 ]; then
            if { [ "$total" -le 1 ] || { [ "$unseen_cnt" -le 0 ] && [ "$command" != previous ]; }; } && [ "$command" != replay ]; then
                public_note_exit next-unavailable
                public_skip_complete unavailable
                rm -f "$state_dir/skip"
                flock -u 9
                continue
            fi
            [ "$queue_mode" != single ] || queue_mode=$queue_resume
        fi
        next_mode=$queue_mode
        old_index=$index
        if public_start_next "$index" "$total" "$slot" "$next_mode" "$command"; then
            [ "$manual" != 1 ] || rm -f "$state_dir/skip"
            current=$next_row index=$next_index
        else
            result=$?
            if [ "$result" = 5 ]; then flock -u 9; continue; fi
            if [ "$result" = 2 ]; then
                [ "$manual" != 1 ] || rm -f "$state_dir/skip"
                flock -u 9
                if ! public_complete_pending "$next_slot" "$next_row" "$public_submission"; then
                    public_skip_complete unavailable
                    return 1
                fi
                current=$next_row index=$next_index
            else
                if [ "$result" = 4 ] && public_music_switch_waits; then flock -u 9; continue; fi
                if [ "$result" = 3 ]; then
                    now=$(uptime_millis) || return 1
                    if [ "$manual" = 1 ] && [ "$memory_retry_skip" != "$refill_skip" ]; then
                        memory_retry_skip=$refill_skip
                        memory_retry_until=$((now + 12000))
                    fi
                    if [ "$manual" = 0 ] || [ "$now" -lt "$memory_retry_until" ]; then
                        memory_retry_at=$((now + 3000 - manual * 1000))
                        music_trace refill-memory-retry
                        flock -u 9
                        continue
                    fi
                fi
                if [ "$manual" = 1 ]; then
                    public_note_exit "next-failed-$result"
                    public_skip_complete unavailable
                    rm -f "$state_dir/skip"
                    flock -u 9
                    continue
                fi
                public_note_exit "next-failed-$result"
                if public_finish_eof "$slot"; then return 0; fi
                flock -u 9
                sleep 2
                continue
            fi
        fi
        public_store_queue_source "$next_index" "${next_original_row:-$next_row}" "$next_row" || return 1
        public_commit_slot "$next_slot" "$next_index" || return 1
        scope="${5:-}" selection="${6:-}" bili_cache_save "$next_row" || :
        story_mark_played "$next_row" "${6:-儿童故事}" || :
        IFS="$tab" read -r _ _ _ next_tit next_art _ <<EOF
$next_row
EOF
        music_log "队列续播 索引=$index/$total 歌手=${next_art:--} 歌名=${next_tit:--}"
        public_skip_complete played
        public_clear_prepared
        public_update_history "$old_index" "$index" "$previous_from_history" || :
        [ "$next_mode" = single ] || public_mark_visited "$next_mode" "$index" || :
        refill_receipt=$public_submission
        memory_retry_at=0 memory_retry_skip= memory_retry_until=0
        music_trace queue-published
        slot=$next_slot
        last_pos=$play_position last_duration=$play_duration last_clock=$public_started_at advancing=1 ended=0
        terminal_since= terminal_pos=
        music_stock_light "$play_position" || :
        flock -u 9
    done
}

public_recover_playlist() {
    local slot="$1" submission="$2" first first_clean saved_scope= saved_selection= saved_artist= saved_request=
    case "$slot" in a|b) ;; *) return 1;; esac
    # Preserve the empty seventh TSV field required by the catalog merger.
    IFS= read -r first <"$state_dir/pending-queue" || return 1
    local recovered from_cache=0
    recovered=$(cat "$state_dir/pending-queue") || return 1
    public_complete_pending "$slot" "$first" "$submission" || return 1
    if [ -f "$state_dir/pending-scope" ]; then
        { IFS= read -r saved_scope; IFS= read -r saved_selection; IFS= read -r saved_artist; IFS= read -r saved_request; IFS= read -r from_cache; } \
            <"$state_dir/pending-scope" || :
    fi
    first_clean=$(bili_sanitize_queue_row "$first")
    bili_cache_save "$first_clean" || :
    public_commit_slot "$slot" 1 || return 1
    story_mark_played "$first_clean" "$saved_selection" || :
    scope="$saved_scope" public_begin_queue "$recovered" || return 1
    music_trace queue-published
    music_stock_light "$play_position" || :
    flock -u 9
    public_refill "$play_duration" "$play_position" "$public_started_at" "$submission" \
        "$saved_scope" "$saved_selection" "$saved_artist" "$saved_request"
}

story_word_in_csv() {
    local needle="$1" csv="$2"
    [ -n "$needle" ] && [ -n "$csv" ] || return 1
    awk -v needle="$needle" -v csv="$csv" 'BEGIN {
        gsub(/，/, ",", csv)
        n = split(csv, a, ",")
        for (i = 1; i <= n; i++) {
            gsub(/^[ \t]+|[ \t]+$/, "", a[i])
            if (a[i] != "" && a[i] == needle) exit 0
        }
        exit 1
    }'
}
story_classify_dispatch() {
    local raw="$1" clean saved cfg_next cfg_loop cfg_stop
    clean=$(printf '%s' "$raw" | sed -E 's/^[[:space:]]+//; s/[[:space:]]+$//; s/(。|！|？|\.|!|\?)+$//')
    saved=$(/usr/lib/lx06/script-settings show "$installed_script" 2>/dev/null) || saved=
    cfg_stop=$(get "$saved" '@.values.story_stop_words' 2>/dev/null) || cfg_stop=
    cfg_next=$(get "$saved" '@.values.story_next_words' 2>/dev/null) || cfg_next=
    cfg_loop=$(get "$saved" '@.values.story_loop_words' 2>/dev/null) || cfg_loop=
    if [ -n "$cfg_stop" ] && story_word_in_csv "$clean" "$cfg_stop"; then printf 'stop\n'; return 0; fi
    if [ -n "$cfg_next" ] && story_word_in_csv "$clean" "$cfg_next"; then printf 'next\n'; return 0; fi
    if [ -n "$cfg_loop" ] && story_word_in_csv "$clean" "$cfg_loop"; then
        case "$clean" in *取消*|*关闭*|*退出*|*不要*|*结束*) printf 'mode-cancel\n';; *) printf 'mode-single\n';; esac
        return 0
    fi
    case "$clean" in
        停止讲故事|停止播放|停止播放故事|停止播放音乐|停止音乐|闭嘴|不要讲故事了|别讲故事了|别讲了|不要讲了|关掉故事|退出故事|停止|结束讲故事|结束播放)
            printf 'stop\n';;
        下一个故事|换个故事|换一个故事|下一首|下一首歌|下一个|换一个|切歌|跳过)
            printf 'next\n';;
        上一个故事|上一首|上一首歌|上一个)
            printf 'previous\n';;
        再讲一遍|重播|重新讲|重新播放)
            printf 'replay\n';;
        故事循环|循环讲故事|单曲循环故事|单曲循环|开启单曲循环|打开单曲循环|这个故事单曲循环)
            printf 'mode-single\n';;
        取消故事循环|关闭故事循环|退出故事循环|不要故事循环|取消单曲循环|关闭单曲循环|退出单曲循环|不要单曲循环)
            printf 'mode-cancel\n';;
        顺序播放|随机播放)
            printf 'mode\n';;
        *)
            printf 'play\n';;
    esac
}

if [ "${1:-}" = --mcp-tool ] || [ "${1:-}" = --official-command ]; then
    if [ "$1" = --official-command ]; then
        music_entry=official
        { IFS= read -r official_play_wake </tmp/lx06-native-wake; } 2>/dev/null || official_play_wake=
    else
        music_entry=mcp
    fi
    story_raw=${2:-}
    if [ "$1" = --mcp-tool ] && [ "$story_raw" = self.story.playback ]; then
        [ "$#" -eq 3 ] && [ -n "$3" ] || exit 2
        story_raw=$3
    fi
    case "$story_raw" in
        '{'*'}') story_raw=$(get "$story_raw" '@.query' 2>/dev/null || printf '%s' "$story_raw");;
    esac
    story_act=$(story_classify_dispatch "$story_raw")
    case "$story_act" in
        stop|next|previous|replay) set -- --music-mcp "$story_act" '';;
        mode-single) set -- --music-mcp mode single;;
        mode-cancel) set -- --music-mcp mode cancel;;
        mode) set -- --music-mcp mode "$story_raw";;
        *) set -- --music-mcp play "${story_raw:-儿童故事}";;
    esac
fi

if [ "${1:-}" = --official-music ]; then
    if [ "$#" != 3 ] || [ -z "$2" ] || [ -z "$3" ] || [ "${#3}" -gt 159 ]; then
        printf '%s\n' 'music-worker: invalid official launch arguments' >&2
        exit 2
    fi
    permit=/tmp/lx06-official-music-permit
    authorized=
    for attempt in 1 2 3 4 5 6 7 8 9 10; do
        if [ -f "$permit" ] && [ ! -L "$permit" ] && [ -O "$permit" ]; then
            read -r authorized <"$permit" || :
            [ "$authorized" != "$3" ] || break
        fi
        sleep 0.1
    done
    if [ "$authorized" != "$3" ]; then
        printf '%s\n' 'music-worker: official handoff canceled (no matching permit)' >&2
        exit 0
    fi
    rm -f "$permit"
    printf '%s\n' 'music-worker: official handoff accepted' >&2
    music_entry=official
    { IFS= read -r official_play_wake </tmp/lx06-native-wake; } 2>/dev/null || official_play_wake=
    official_token=$3
    case "$2" in
        next|previous|replay|resume|stop) set -- --music-mcp "$2" '';;
        *) if public_mode_word "$2" >/dev/null; then
               set -- --music-mcp mode "$2"
           else
               set -- --music-mcp play "$2"
           fi;;
    esac
fi

case "${1:-}" in
    --uninstall) [ "$#" -eq 1 ] || exit 2; uninstall_music_bundle; exit $?;;
    --web-action)
        case "${2:-}" in
            load)
                if ! prepare_music_bundle; then
                    printf '%s\n' '{"message":"音乐脚本组件初始化失败，请重新上传脚本。"}'
                    exit 1
                fi
                bili_login_status;;
            save)
                /usr/lib/lx06/script-settings save "$installed_script";;
            bilibili-login)
                if ! prepare_music_bundle; then
                    printf '%s\n' '{"message":"音乐脚本组件初始化失败，请重新上传脚本。"}'
                    exit 1
                fi
                if release=$(music_provider_release); then
                    exec sh "$release/login.sh" "$release/qr-png"
                fi
                for helper in /usr/lib/lx06/bilibili-qr "$portable_music_runtime/bilibili-qr" /tmp/lx06-bili-qr-runtime; do
                    [ -d "$helper" ] && [ ! -L "$helper" ] && [ -O "$helper" ] &&
                    [ -f "$helper/login.sh" ] && [ ! -L "$helper/login.sh" ] && [ -O "$helper/login.sh" ] &&
                    [ -x "$helper/qr-png" ] && [ ! -L "$helper/qr-png" ] && [ -O "$helper/qr-png" ] || continue
                    exec sh "$helper/login.sh" "$helper/qr-png"
                done
                printf '%s\n' '{"message":"哔哩哔哩扫码组件未安装。"}'
                exit 1;;
            bilibili-logout)
                bili_logout_action;;
            douyin-save-cookie)
                douyin_save_cookie_action;;
            douyin-logout)
                douyin_logout_action;;
            story-clear-played)
                story_clear_played_action;;
            *) exit 2;;
        esac
        exit $?;;
    --music-mcp)
        [ "$#" -eq 3 ] || exit 2
        if [ "$2" = play ] && [ -n "$bundled_music_sha" ]; then
            public_pcm_binary >/dev/null || error '请先升级到带音乐播放器的固件。'
            prepare_music_bundle || error '音乐脚本组件初始化失败，请重新上传脚本。'
        fi;;
    --music-public-refill) [ "$#" -eq 9 ] || exit 2;;
    --music-pending-refill) [ "$#" -eq 3 ] || exit 2;;
    --music-memory-retry) [ "$#" -eq 2 ] || exit 2;;
    *)
        prepare_music_bundle || exit 1
        printf '%s\n' '儿童故事脚本已就绪，请打开配置页设置（与音乐共用 B 站/抖音登录），小智可在「MCP 扩展」中添加本脚本。'
        exit 0;;
esac
umask 077
mkdir "$state_dir" 2>/dev/null || :
if [ ! -d "$state_dir" ] || [ -L "$state_dir" ] || [ ! -O "$state_dir" ]; then
    printf '%s\n' 'music-worker: invalid state directory' >&2
    exit 2
fi
chmod 700 "$state_dir" 2>/dev/null || :
exec 9>"$state_dir/control.lock"
if [ "$1" = --music-public-refill ]; then
    music_bg_log=1
    music_trace worker-entry
    trap 'case $? in 0) music_trace worker-return ;; *) music_trace worker-error ;; esac; music_refill_cleanup' EXIT
    trap 'music_trace worker-signal; exit 0' TERM INT
    shift
    public_refill "$@"
    exit 0
fi
if [ "$1" = --music-pending-refill ]; then
    music_bg_log=1
    music_trace worker-entry
    trap 'case $? in 0) music_trace worker-return ;; *) music_trace worker-error ;; esac; music_refill_cleanup' EXIT
    trap 'music_trace worker-signal; exit 0' TERM INT
    public_recover_playlist "$2" "$3"
    exit 0
fi
if [ "$1" = --music-memory-retry ]; then
    trap 'public_drop_stage' EXIT
    public_resume_pcm_pick "$2"
    exit $?
fi
tries=0
until flock -n 9; do
    tries=$((tries + 1))
    [ "$tries" -lt 20 ] || error '音箱正在切换歌单，请稍后再试。'
    sleep 0.1
done
if [ "$music_entry" = official ]; then
    # A single bounded receipt proves which official dialog reached the
    # shared player. Keep only a digest and the action, never speech or ID.
    official_dialog=${official_token%:*}
    official_dialog=${official_dialog%:*}
    official_dialog=${official_dialog%:*}
    official_digest=$(printf '%s' "$official_dialog" | sha256sum) || official_digest=
    if [ -n "$official_digest" ]; then
        printf '%s %s\n' "${official_digest%% *}" "$2" >"$state_dir/official-receipt.new" &&
            mv -f "$state_dir/official-receipt.new" "$state_dir/official-receipt" || :
    fi
fi
case "$2" in
    resume)
        public_can_set_mode && read -r slot <"$state_dir/public-slot" || error '当前没有正在播放的故事。'
        if [ -d "$state_dir/public-$slot.pcm" ]; then
            public_pcm_state "$slot" && [ "$pcm_phase" = live ] || error '当前故事没有在播放。'
        else
            info=$(status) && player_fields "$info" && [ "$play_status" = 1 ] || error '当前故事没有在播放。'
        fi
        printf '%s\n' '{"code":0,"message":"正在继续播放当前故事。"}';;
    next|previous|replay)
        music_trace "$music_entry-next"
        if [ -f "$state_dir/public-slot" ] && [ -s "$state_dir/public-queue" ] &&
           [ ! -e "$state_dir/pending-slot" ] && public_read_receipt && refill_running; then
            read -r skip_request </proc/sys/kernel/random/uuid && skip_now=$(uptime_seconds) || error '无法创建切歌请求。'
            rm -f "$state_dir/play-request"
            printf '%s %s %s %s %s\n' "$public_receipt" "$skip_request" "$((skip_now + 90))" "$2" "$music_entry" >"$state_dir/skip.new" &&
                mv -f "$state_dir/skip.new" "$state_dir/skip" || error '无法通知播放器切歌。'
            music_trace skip
            if [ "$music_entry" = official ]; then
                # The refill worker owns playback and its matching title.
                # Release Keeper so another voice command can arrive at once.
                printf '%s\n' '{"code":0,"message":"已受理切歌。"}'
                exit 0
            fi
            skip_result=0
            public_wait_skip_result "$skip_request" || skip_result=$?
            case "$skip_result" in
                1) error '音箱没有切换到目标曲目，请重试。';;
                2) error '切歌尚未确认，音箱仍在处理。';;
            esac
            case "$2" in
                next) message='已切换下一个故事。'; _ed=$(music_end_dialog_flag end_dialog_next);;
                previous) message='已切换上一个故事。'; _ed=$(music_end_dialog_flag end_dialog_previous);;
                replay) message='已重新播放当前曲目。'; _ed=1;;
            esac
            music_log "[成功] $message"
            printf '{"code":0,"end_dialog":%s,"message":"%s"}\n' "$_ed" "$message"
        else
            error '当前没有正在播放的故事单。'
        fi;;
    stop)
        { read -r _ old_req_pid _ <"$state_dir/play-request"; } 2>/dev/null || old_req_pid=
        public_request_begin || error '无法创建停止请求。'
        public_reclaim_old_tasks "$old_req_pid"
        rm -f "$state_dir/memory-retry" "$state_dir/memory-retry.new"
        ubus -t 1 call service delete '{"name":"lx06-bili-memory-retry"}' >/dev/null 2>&1 || :
        if [ -d "$state_dir/public-a.pcm" ] || [ -d "$state_dir/public-b.pcm" ]; then
            public_clear_slot a && public_clear_slot b || error '无法确认音乐是否停止。'
        else
            public_wait_pending 4 || error '上一首仍在确认起播，暂不能确认已停止。'
            reply=$(stop_player) || error '播放器没有响应。'
            [ "$(get "$reply" '@.code')" = 0 ] || error '播放器未接受停止请求。'
            stopped_status || error '无法确认音乐是否停止。'
        fi
        public_teardown_music
        music_log '[信息] 故事已停止播放'
        _ed=$(music_end_dialog_flag end_dialog_stop)
        printf '{"code":0,"end_dialog":%s,"message":"故事已停止。"}\n' "$_ed";;
    mode|play)
        music_trace "$music_entry-play"
        [ -n "$3" ] && [ "${#3}" -le 256 ] || exit 2
        text=$(printf '%s' "$3" | sed -e 's/^[[:space:]]*//' -e 's/[[:space:]]*$//' -e 's/[.!?]$//' -e 's/。$//' -e 's/！$//' -e 's/？$//')
        if mode=$(public_mode_word "$text"); then
            if [ "$mode" != shuffle ] || public_can_set_mode; then public_set_mode "$mode"; exit $?; fi
            text='随机播放歌曲'
            printf '%s\n' 'shuffle shuffle' >"$state_dir/mode.new" &&
                mv -f "$state_dir/mode.new" "$state_dir/mode" || error '未能保存播放方式。'
        elif [ "$2" = mode ]; then
            error '不支持的播放方式。'
        fi
        story_scope "${text:-儿童故事}"
        if auth_msg=$(music_auth_check_prompt) && [ -n "$auth_msg" ]; then
            if [ "$music_entry" = official ]; then
                official_speak_prompt "$auth_msg"
            fi
            error "$auth_msg"
        fi
        if [ "${LX06_MCP_SESSION:-0}" = 1 ]; then
            /bin/wakeup.sh --lx06-music-arm >/dev/null 2>&1 || :
        fi
        trap 'public_kill_search_pool "${active_search_dir:-}"; public_drop_stage' EXIT
        trap 'exit 0' TERM INT
        if story_play_from_sources; then exit 0
        else
            failure=$?
            if auth_msg=$(music_auth_check_prompt) && [ -n "$auth_msg" ]; then
                if [ "$music_entry" = official ]; then
                    official_speak_prompt "$auth_msg"
                fi
                error "$auth_msg"
            fi
            case "$scope:$failure" in song:1|search:1|song:8|search:8) public_missing_title;; esac
            case "$failure" in
                4) error '播放器暂未确认起播，请稍后查看播放状态。';;
                3) error '音箱当前可用内存不足，请稍后重试。';;
                7) error '请到管理页面登录对应账号，才可以点播。';;
                8) error '找到了相关故事，但暂时无法取得可播放的音频。';;
                9) error '本次点歌已取消或有更新的播放请求。';;
                5) error '部分音源暂时未响应，请稍后再试。';;
                6) error '只找到试听版本，未播放。';;
                1) error '暂时没有找到合适的未听儿童故事，请换个故事名或稍后再试。';;
                *) error '没有找到可播放的完整版。';;
            esac
        fi;;
    *) exit 2;;
esac

# LX06-MUSIC-PAYLOAD-BEGIN
# data H4sIAAAAAAAC/+Tdf1xcxaHw/9kfwAKbBBWVKOryQ90EEleDBhsaV7I5EkMNKvaipWY1GDdKlUa0
# data a0LNmhClLa1roN5NQEXltjRBBaVeEtHQlqelLfZZlHqxJc1ei2UTNskSl7Aakjwzyyc25bl/fP/5
# data fv/5xtfhfeacOXPmzMyZH7v44v4NlRvul9uidfdV31f56IPi/4V/Nvlvqc0W0zbbpXlLli7NO3ts
# data 5vi119qW3iAsNvH/wb/HH6u+b6O8vfj/578tK4s1nU73VdggrEKFDr0gRJ60+jcGIYwiLk9YRJI8
# data d5lIV+erHJ/oxNnNJOOpzcgWL2auPbvZdTPb2fMyReHT/XObL2Y2dU7Hdu6/UXkPtcXFQrrY+dIB
# data /Vdbz6Q88CdT7L7qvF7l54z+qy0qw1HydTYP1bp/btliZjOes5XI+53dGmW48Zxzt39WXfE/laVK
# data P0Vud8jz5+avfYmIbWefT5lKOdxy213ib3fntF1Q1b9n2Hr4g/f+/o+Vuq9/artGvpbXVFYsqtzw
# data yOPuRfdt/I5r/eLHHl28RJxTRrr/B/U7Wnm2XpNiDsfuqsJp4pFz4p2vnkv3r+Grzwlnyu3OWfEP
# data nXPeIrfds84/Niu9ebPO62aFl8+Kf8+s8w/NOt846/wzs8KbZsWfnHVem3X+7Vnnb5h1fuCc8+fJ
# data LTgrfsGssGlW+NiscOascNms+x2cdf6CWed/OKv8358V/9VZYeescPys9G6Y9XyPz4r/0azwd2dd
# data v3NW+MFZ8X88K/2mWecvmxWeMys9x6zzV88Kx+n/tTwunHXeNitcPCss1q+vfPwxl3iseuO6qifF
# data +kerHnhEBR5Z950qUfV49Tr14zGxdm2lWw4a1eK++x/dWC0jVGyIRat+tLJSWXX/xoeVj1WdPSzW
# data P/iAvFAGKmWK33ngO489UB2LUb1RpvbAxo2PPLq28lE5Am94NHZa3U8m++jj1bGQysu6ykcfe2Am
# data ucdlevLw2dytu++xB9QFa9euq36y6oG196uk1OUy3ZncfxVh/Uy+139v44bqB8T6jQ/cVyGPbnjs
# data 0XU33rj2ifWPrbvvkfWxJF0bxXcfUw93NlH5EI9+74GNsaTlMfd9a9dveOS+yg2bHpDBmVRllr7z
# data 6BMPfHWb+2KPOHNj2ZmtW6sG2uq137lPltZ6mbdHZe4eqdq44ZHq9TLGfQ/cd/+GtRsqNjzxnUdV
# data ph78zqOPcMXar04/fva8Sk91hzeovQfXybRV6Fpxy4oVa5csvl7cUryqcMXa6xYv/Wrvuuu+2s0T
# data a1eVfmOtLJ8HHtzwWPUDG0u/saLy0UceKL3v/soHZs79j2f4p+c/nexD9bP+kwPl/3Xsn/H/79j/
# data cww1wnXpZsYS1Y7vuurJZDVq/Jr3Qd15N+fVv4s3bJgjW7/4A8e2Pv9CvOrhhwinxs7rxUGuV2PS
# data xaq/wXJ0YgW6sBKrsBrdWIMerMU6rEcvNqIPm7EFW7EN27EDu7Abe7AX+7AfB9CPQziMIxjAUQxi
# data CMMYwShOo/hgRiOa0IwpmIppmI4WzEYr5qIN8zAfC9CODizCYizBUizDcnRiBbqwEquwGt1Ygx6s
# data xTqsRy82og+bsQVbsQ3bsQO7sBt7sBf7sB8H0I9DOIwjGMBRDGIIwxjBKE6j+BP1jyY0YwqmYhqm
# data owWz0Yq5aMM8zMcCtKMDi7AYS7AUy7AcnViBLqzEKqxGN9agB2uxDuvRi43ow2ZswVZsw3bswC7s
# data xh7sxT7sxwH04xAO4wgGMIghDGMEoziN4n9T72hCM6ZgKqZhOmajFXPRhnmYjwVoRwcWYTGWYCmW
# data YTk6sQJdWIlVWI1urEEP1mId1qMXG9GHzdiCrdiG7diBXdiNPdiLfdiPA+jHIRzGEQzgKAYxhGGM
# data YBSnUfipdzShGVMwFdMwHS2YjVbMRRvmYT4WoB0dWITFWIKlWIbl6MQKdGElVmE1urEGPViLdViP
# data XmxEHzZjC7ZiG7ZjB3ZhN/ZgL/ZhPw6gH4dwGEcwgKMYxBCGMYJRnEYxSP2jCc2YgqmYhulowWy0
# data Yi7aMA/zsQDt6MAiLMYSLMUyLEcnVqALK7EKq9GNNejBWqzDevRiI/qwGVuwFduwHTuwC7uxB3ux
# data D/txAP04hMM4ggEcxSCGMIwRjOI0ig+pfzShGVMwFdMwHS2YjVbMRRvmYT4WoB0dWITFWIKlWIbl
# data 6MQKdGElVmE1urEGPViLdViPXmxEHzZjC7ZiG7ZjB3ZhN/ZgL/ZhPw6gH4dwGEcwgKMYxBCGMYJR
# data nEbxEfWPJjRjCqZiGqajBbPRirlowzzMxwK0owOLsBhLsBTLsBydWIEurMQqrEY31qAHa7EO69GL
# data jejDZmzBVmzDduzALuzGHuzFPuzHAfTjEA7jCAZwFIMYwjBGMIrTKIaofzShGVMwFdMwHS2YjVbM
# data RRvmYT4WoB0dWITFWIKlWIbl6MQKdGElVmE1urEGPViLdViPXmxEHzZjC7ZiG7ZjB3ZhN/ZgL/Zh
# data Pw6gH4dwGEcwgKMYxBCGMYJRnEbxZ+ofTWjGFEzFNExHC2ajFXPRhnmYjwVoRwcWYTGWYCmWYTk6
# data sQJdWIlVWI1urEEP1mId1qMXG9GHzdiCrdiG7diBXdiNPdiLfdiPA+jHIRzGEQzgKAYxhGGMYBSn
# data UXxM/aMJzZiCqZiG6WjBbLRiLtowD/OxAO3owCIsxhIsxTIsRydWoAsrsQqr0Y016MFarMN69GIj
# data +rAZW7AV27AdO7ALu7EHe7EP+3EA/TiEwziCARzFIIYwjBGM4jSK/6L+0YRmTMFUTMN0tGA2WjEX
# data bZiH+ViAdnRgERZjCZZiGZajEyvQhZVYhdXoxhr0YC3WYT16sRF92Iwt2Ipt2I4d2IXd2IO92If9
# data OIB+HMJhHMEAjmIQQxjGCEZxGsUw9Y8mNGMKpmIapqMFs9GKuWjDPMzHArSjA4uwGEuwFMuwHJ1Y
# data gS6sxCqsRjfWoAdrsQ7r0YuN6MNmbMFWbMN27MAu7MYe7MU+7McB9OMQDuMIBjCEYYxgFKdRfEJ9
# data ownNmIKpmIbpaMFstGIu2jAP87EA7ejAIizGEizFMixHJ1agCyuxCmvQg7VYh/XoxUb0YTO2YCu2
# data YTt2YBd2Yw/2Yh/24wD6cQiHcQQDOIpBDGEYIxjFaRR/ob7RhGZMwVRMw3S0YDZaMRdtmIf5WIB2
# data dGARFmMJlmIZlqMTK9CFlViF1ejGGvRgLdZhPXqxEX3YjC3Yim3Yjh3Yhd3Yg73Yh/04gH4cwmEc
# data wQCOYhBDGMYIRnEaxV+pfzShGVMwFdMwHS2YjVbMRRvmYT4WoB0dWITFWIKlWIbl6MQKdGElVmE1
# data urEGPViLdViPXmxEHzZjC7ZiG7ZjB3ZhN/ZgL/ZhPw6gH4dwGEcwgKMYxBCGMYJRnEYxQv2jCc2Y
# data gqmYhulowWy0Yi7aMA/zsQDt6MAiLMYSLMUyLEcnVqALK7EKq9GNNejBWqzDevRiI/qwGVuwDdux
# data A7uwG3uwF/uwHwfQj0M4jCMYwFEMYgjDGMEoTqM4QL2jCc2YgqmYhulowWy0Yi7aMA/zsQDt6MAi
# data LMYSLMUyLEcnVqALK7EKq9GNHqzFOqxHLzaiD5uxBVuxDduxA7uwG3uwF/uwHwfQj0M4jCMYwFEM
# data YgjDGMEoTqP4G/WOJjRjCqZiGqajBbPRirlowzzMxwK0owOLsBhLsBTLsBydWIEurMQqdGMNerAW
# data 67AevdiIPmzGFmzFNmzHDuzCbuzBXuzDfhxAPw7hMI5gAEcxiCEMYwSjKA5S32hCM6ZgKqZhOlow
# data G62YizbMw3y0owOLsBhLsBTLsBydWIEurMQqrEY31qAHa7EO69GLjejDZmzBVmzDduzALuzGXuzD
# data fhxAPw7hMI5gAEcxiCEMYxSnUQSoZzRjCqZiGqajBbMxF22Yh/lYgHZ0YBGWYCmWYTk6sQJdWIlV
# data WI016MFarMN69GIj+rAFW7EN27EDu7Abe7AX+3AA/TiEwziCARzFIIYwglGcRvHf1COa0IwpmIpp
# data aMFstGIu2jAP89GODizCYizBUizDcnRiBbqwEquwGmvQg7VYh/XoxUZsxhZsxTZsxw7swm7swV7s
# data wwH04xAO4wgGcBSDGMIIRnEaxafUJ5rQjCmYiulowWy0Yi7aMA/zsQDt6MBiLMFSLMNydGIFurAS
# data q9GNNejBWqzDevRiI/qwGVuwDduxA7uwG3uwF/uwHwfQj0M4jCMYwFEMYgjDGMEoTqP4O/WLJjRj
# data CqZiGqajBbPRirlowzzMxwK0owOLsBhLsBTL0IkV6MJKrMJqdGMNerAW67AevdiIPmzGFmzFNmzH
# data DuzCbuzBPuzHAfTjEA7jCAZwFIMYwjBGMIrTKEapbzShGVMwFdMwHS2YjVa0YR7mYwHa0YFFWIwl
# data WIplWI5OrEAXVmIVVmMNerAW67AevdiIPmzGFmzFNmzHLuzGHuzFPuzHAfTjEA7jCAZwFIMYwjBG
# data MIrTKD6jntGEKZiKaZiOFsxGK+aiDfMwHwvQjg4swmIswVIsw3J0YgW6sBKrsBrd6MFarMN69GIj
# data +rAZW7AV27AdO7ALu7EHe7EP+9GPQziMIxjAUQxiCMMYwShOo/gH9YwmNGMKpmIapqMFs9GKuZiH
# data +ViAdnRgERZjCZZiGZajEyvQhZVYhdXoxhr0YC3WYT16sRGbsQVbsQ3bsQO7sBt7sBf7sB8H0I9D
# data OIwjGMBRDGIIwxjFaRRj1DOa0IwpmIppmI4WzEYr5mIe5mMB2tGBRViMJViKZViOTqzASqzCanRj
# data DXqwFuuwHr3ow2ZswVZsw3bswC7sxh7sxX4cQD8O4TCOYABHMYghjGAUp1EEqVc0oRlTMBXTMB0t
# data aMVctGEe5mMB2tGBRViMJViKZViOTqxAF1ZiFVajG2vQg7VYh/XoxUb0YTO2YCu2YTt2YBd2Yw/2
# data YT8OoB+HcBhHMICjGMQQhjGCUZxGcYj6RjOmYCqmYTpaMButmIs2zMN8LEA7OrAIS7AUy7AcnViB
# data LqzEKqxGN9agB2uxDuvRi43ow2ZsxTZsxw7swm7swV7sw34cQD8O4TCOYABHMYghDGMEoziN4jD1
# data jCY0YwqmYTpaMButmIs2zMN8LEA7OrAIi7EES7EMnViBLqzEKqxGN9agB2uxDuvRi43ow2ZswVZs
# data xw7swm7swV7sw34cQD8O4TCOYABHMYghDGMEoziNYpz6RTOmYCqmYTpaMButmIs2zMN8LEA7OrAI
# data i7EES7EMy9GJFejCSqzCanRjDXqwFuuwHr3YiD5sxhZsxTZsxw7swm7swV7sw34cwCEcxhEM4ChO
# data owjxvqIJs9GKuViMJViK1ejGGvRgM7ZgK7ZhO3ZgF3ZjD/ZiH/bjAPpxCIdxBAMYxBCGMYJRnEZx
# data hHJCE5oxBVMxDdPRgtloxVy0YR7mYwHasQiLsQRLsQzL0YkV6MJKrMJqdGMNerAW67AevdiIPmzG
# data FmzFNmzHDuzCbuzBXuzDfhxAPw7hMI5gAEcxiCEMYwSjOI3iKPWOJjRjCqZiGqajBbPRirlowzzM
# data xwK0owOLsBhLsBTLsBydWIEurMQqrEY31qAHa7EO69GLjejDZmzBVmzDduzALuzGHuzFPuzHAfTj
# data EA7jCAZwFIMYwjBGMIrTKI5R/2hCM6ZgKqZhOlowG62YizbMw3wsQDs6sAiLsQRLsQzL0YkV6MJK
# data rMJqdGMNerAW67AevdiIPmzGFmzFNmzHDuzCbuzBXuzDfhxAPw7hMI5gAEcxiCEMYwSjOI0iTP2j
# data Cc2YgqmYhulowWy0Yi7aMA/zsQDt6MAiLMYSLMUyLEcnVqALK7EKq9GNNejBWqzDevRiI/qwGVuw
# data FduwHTuwC7uxB3uxD/txAP04hMM4ggEcxSCGMIwRjOI0ignqH01oxhRMxTRMRwtmoxVz0YZ5mI8F
# data aEcHFmExlmAplmE5OrECXViJVViNbqxBD9ZiHdajFxvRh83Ygq3Yhu3YgV3YjT3Yi33YjwPoxyEc
# data xhEM4CgGMYRhjGAUp1Ecp/7RhGZMwVRMw3S0YDZaMRdtmIf5WIB2dGARFmMJlmIZlqMTK9CFlViF
# data 1ejGGvRgLdZhPXqxEX3YjC3Yim3Yjh3Yhd3Yg73Yh/04gH4cwmEcwQCOYhBDGMYIRnEaxefUP5rQ
# data jCmYimmYjhbMRivmog3zMB8L0I4OLMJiLMFSLMNydGIFurASq7Aa3ViDHqzFOqxHLzaiD5uxBVux
# data DduxA7uwG3uwF/uwHwfQj0M4jCMYwFEMYgjDGMEoTqOIUP9oQjOmYCqmYTpaMButmIs2zMN8LEA7
# data OrAIi7EES7EMy9GJFejCSqzCanRjDXqwFuuwHr3YiD5sxhZsxTZsxw7swm7swV7sw34cQD8O4TCO
# data YABHMYghDGMEoziNYpL6RxOaMQVTMQ3T0YLZaMVctGEe5mMB2tGBRViMJViKZViOTqxAF1ZiFVaj
# data G2vQg7VYh/XoxUb0YTO2YCu2YTt2YBd2Yw/2Yh/24wD6cQiHcQQDOIpBDGEYIxjFaRQnqH80oRlT
# data MBXTMB0tmI1WzEUb5mE+FqAdHViExViCpViG5ejECnRhJVZhNbqxBj1Yi3VYj15sRB82Ywu2Yhu2
# data Ywd2YTf2YC/2YT8OoB+HcBhHMICjGMQQhjGCUZxGMUX9ownNmIKpmIbpaMFstGIu2jAP87EA7ejA
# data IizGEizFMixHJ1agCyuxCqvRjTXowVqsw3r0YiP6sBlbsBXbsB07sAu7sQd7sQ/7cQD9OITDOIIB
# data HMUghjCMEYziNIoo9Y8mNGMKpmIapqMFs9GKuWjDPMzHArSjA4uwGEuwFMuwHJ1YgS6sxCqsRjfW
# data oAdrsQ7r0YuN6MNmbMFWbMN27MAu7MYe7MU+7McB9OMQDuMIBnAUgxjCMEYwitMovqD+0YRmTMFU
# data TMN0tGA2WjEXbZiH+ViAdnRgERZjCZZiGZajEyvQhZVYhdXoxhr0YC3WYT16sRF92Iwt2Ipt2I4d
# data 2IXd2IO92If9OIB+HMJhHMEAjmIQQxjGCEZxGsWX1D+a0IwpmIppmI4WzEYr5qIN8zAfC9CODizC
# data YizBUizDcnRiBbqwEquwGt1Ygx6sxTqsRy82og+bsQVbsQ3bsQO7sBt7sBf7sB8H0I9DOIwjGMBR
# data DGIIwxjBKE6jOEn9ownNmIKpmIbpaMFstGIu2jAP87EA7ejAIizGEizFMixHJ1agCyuxCqvRjTXo
# data wVqsw3r0YiP6sBlbsBXbsB07sAu7sQd7sQ/7cQD9OITDOIIBHMUghjCMEYziNIpp6h9NaMYUTMU0
# data TEcLZqMVc9GGeZiPBWhHBxZhMZZgKZZhOTqxAl1YiVVYjW6sQQ/WYh3Woxcb0YfN2IKt2Ibt2IFd
# data 2I092It92I8D6MchHMYRDOAoBjGEYYxgFKdRnKL+0YRmTMFUTMN0tGA2WjEXbZiH+ViAdnRgERZj
# data CZZiGZajEyvQhZVYhdXoxhr0YC3WYT16sRF92Iwt2Ipt2I4d2IXd2IO92If9OIB+HMJhHMEAjmIQ
# data QxjGCEZxGsVp6h9NaMYUTMU0TEcr5qIN8zAfC9CODizCYizBUizDcnRiBbqwEquwGt1Ygx6sxTqs
# data Ry82og+bsQVbsQ3bsQO7sBt7sBf7sB8HcAiHcQQDOIpBDGEYIxjFaRRnaE/CMJMuBnAUgxjCMEYw
# data itModDMa0YRmTMFUTMN0tGA2WjEXbZiH+ViAdnRgt8zXhXGyvJUJsryVF8nyVl4hy1uZrf6ekHSh
# data LG+lTeZXepFB/c0OqVH9jSipTCdNGS/zqzSpvwkiTVR/s0qaJPOrTJb5VZrV37mRzlF/e0s6V+ZX
# data OU/9fSJpisyv8nz193SkF8j2r0xVfw9HeqFs/0r5IKXKNNn+lfNl+1deov6OkPRS2f6V6bL9Ky+T
# data 7V95uWz/Svmc1UqLbP/KDNn+lZmy/SuzZPtXXinbv/Iq2f6VV8v2r7Sqv+8kXSDbvzJHtn9lrmz/
# data ykWy/SsXy/avvEa2f+W1sv0rr5PtX7lEtgf7okM/ShLjJs97QWNg0WfGwMufzQ08FzCF3/9MNOiF
# data +O1zny74Q/2n4vOez9y3nBo7G44c7/ns7H7o+L+eC5xzbvicff85+/3n7Pees999zn7HOftt5+y3
# data nLPvO2ffe85+3Tn7nln5qz7nXOWsc85Z4dJz4hafs+84Z79g1jW2c85Zz9m3nLOfNusa8znnjOfs
# data T0/8cz9yzn7onP3Rc/ZHJv41Xf855/pnnes551zXOfvts+K1nHPOd86+95z9Orm/6FB4jcF6MOpZ
# data 9vpk9bfjte0dmx1zNEODCF+zbcUVuhxx/LTnYLTiUpfrSceZqb8c9Wjy9Qzv3xa32B5eu+1gtIQz
# data f+LMZduN8syD8kw+Z3qPJsgz9vCh2jVhnWnO5O0Pi+w9J4ayjIvTnYXh/VvTwrp5+vC7W4Mug1vk
# data iHDeNsdxe0bv8Xm653Ybw9+JqlQXbrtKU1cfjAa/pssw7DoYHd19R9Tg/dKhy+w9rteXaJ9Ehe3M
# data lPHYisuN2tuT4iZPOHObPCbOTHUfVXe/dNufoyZv94SYd3P4vzyPuOIyD0ZbL7FpKoeVx1L2xt2g
# data 0t9zvG+dK1NkpGlnpvKPHXbpH1wTPnNd76FLNmx1imt04fM81g0ZmoxVsWcy635ZLl+bMxm8x/ng
# data ZsfBaHlS0oQ5qS/qbnE7SpyyZJLcDq+0WOqXFknTnEbvnOPF67rbLnAmhp+PPh0rmQ+2/t11wcQD
# data shQSPLoce/h/bc10iYUi/Kut928QC28O52+//1GxUB9O88g73z+0QeWkcHvDBhn385e3XqglB0o0
# data Q7j9zPgjiRO6xKTJdzZdKkvSHs7aujijRHtlpef45VvPTHUcFRnCesjfMp5kMOd8NrhCxvnUnzTR
# data Y9DZPjgkbLdrB6NtiUkTlxr+EnVmuGW5nD7y5zGjLH3z1gSZy3u3HozWz5+p04+PJHtF7NifD+m3
# data /fmQ8ZY3Nqi6e3979m7zjot2x+1IkalVLLBkbJKxnzkqu/LwL7cfjJbOt8RK/J0jqlZvf9aimZuc
# data mWnLEhvmyyf47JS4RoS/++zBqG1+fizeq7F4+c/ma8/tacmcr8U3GMIfnhKLRXidjJUyf6b+vLFY
# data 1zxr07pjsZJkrP2nVF2LcM4zPtkyVN6ueuZgNJBmj13xwpGnY601XR7z56s6PBgdqFP1J1t/w8Fo
# data X37UoVrq3MbNDlODyDI2yDh3pixJaLhVWxMR3y2R7eMZeddyf1KG2tcfNXWKLEPVnFho+shMKGHX
# data +VFjgcgZ9Rtkq5Wt/nifUx84P6pbtq4zMefLwYQF/+W3RzMsumv1UV2xOi5yjsujA4OqHd6sjbgs
# data MjXLkfxO+TalzZTcJfKuPYPGpjURb/WcXTLeA84M40lDtmmXbomxwaLdKa/405GHXaZdLRnGCads
# data /789skeGjJOeKkuGfBuPGJvenvQ8umuwSJvbfGZq4Iiqm7dkOQxfPHOHYChlryyVW2ocGVqi78xU
# data IGTUVL00yTg9F8/Uy8exOF3f2+KI992o7hiyrEjdr8sSWbK0ZO14ZFzfxTO10xuL633wKce1WpJM
# data rzt0MFp7sbCamuJ8TzrS5FWmhjNTb4SE9f5B1S+otvttf/yLVpluyZF46799cjBadnF8vtWhUtsl
# data 4902KN+qpZsdhhOpaQ5NHzgzNRqqe/s+l1Uz5YkFU/KsbalZM7642RH/8uXavIaEwAtRp+2CzjNT
# data /lCwM37S+0R7YfyEU5evGSd0xrCMb7xFXB3/ov34zRfVOCIF+sB/FurCP9huHP+dwarplt7tOjPV
# data Je/7uYwZuGHPCV+hyNjsOK+qIWgQ5qasaF56onlFNN9siF6Xrp5GltNF6tnOTBWGZOwVCZp8Jvm2
# data OLerdpjxzNmnvDn8oOxbG4mbG1JxPNtlSysVGSl55ZkWzRE1phsLzkwdDxl3Jvp0WZmaMfzSFyre
# data 7c/KHmjdzHs+r1a+WaSSFEsls/bsPezhy541Nan77vKovFwa62PbtifuOhtDhJu3xzfJ1O5LdIsF
# data IuzdnuQTXlkm8XE7VS/w5fjB6PT1hl0flaXJchChFekfTYjEVeOGRGdgjUv2xBfOtImBcWPsnbpc
# data 9v1DHPv1uLBuiYTaZS+hM2caw3d82fGl54s1h++eXxgYjBrl03dcOPNGvsHVgacPRls41jre9rYs
# data H0LNMq0n/QejdYQbx3WxK47Jp3dz7IfjM2ON/2n19uquUs/YoaU5Px3VWxNk7ZVeONN/PSHTKvWv
# data CesTi7Q5ctyL63gvGH5OlXyby5yXIfuij6IqnW9sk6NCYmgsbnFQXp3O1WXjaqw7OJi7Qb2fp8fN
# data 1k/kWXGhPnPmDXLIOvDLI5HUlnQVLgolWfsH22Nvc3C8xfrr4WOufLn/qdzvGbbInnLAod62M1Np
# data 8sq3BzM0dfZ8uf/6oO7qB0bbXLqMr3K5Ji685X1Znoa4hpwN8YuNcqSeI0vcK1MQ1p/71Rja6jfK
# data Gn/Fr2r3JVli7lSVi/TxbTLXL/jV+37H9qxYzffLsitPncl16HBsZJdHSjgyeljW1uffSkyULdrO
# data sb/EYv1CxrJxxB870iKPZHOkX10XqUiM86kzadtnxvXzZP9vjOWk+7DhcvXeJ8he9Q8PyfFwQ21Y
# data Z1D9bHzDPbH+tUg+/8exdA21SRkqdMf42R5WhW49G5q8vaJV9pXqSf/bv3vCoJf97JWtk1mz+tmP
# data /tnPlv+zn+0flDHXH1j1pKNDtuzKw3GyfN4fnHJ9smqm9VYcjo+1pi+3Jsry7PQnNN3Zqe4ePx63
# data K3Fc6Io0ffiaU8La6pfpPGjcudmV1JAm39DnTwrrLv9NG1RPeH2tqsvQ4W1XzM9J9j43/BvSXj6+
# data rFzkPDuYvEs+/4obtTRNd51Z9oOuwz1rtjjUE7SecC9pPTGUKUfajDkN9g3znYkZ5zn1brHwpkjl
# data m6tPtFzbe3yObv1uQ/iv8n43Re5/c07Tpa65DZdot5743WO7CrdM3f1mss+zweDO6nxu97oMQ/h3
# data J9P2yhSzEjMvcarx7INoXkvKkj9o8xp/paVr3VpyQ/zLuoBxsrf6vcK4CV2cLnxLbansgX5SGBk0
# data 71St9y+HhPXoYL82qB2Q11rHYrO5q9Vb1q0t165wnpla/K5M+Xb5Fl07R5ZExRfxmk72z8sPW7Uu
# data meYrcarHPfHXP3+2bdXMG/vWIfXG3hSZ2L30H7F3NnPPifwVcYtlCzem7V+pXeI07V+0QbWgmyI3
# data vnH57jUnznzXEL4/9sTXvqHytFzWUsekWHvTiQVvfLszJxYz+w2rdsPuFPnM34jFTH9D5urfNqab
# data l6p3S1wpy3y9urcpIDLmLdJVGUaWxfrKt7c9mL7Mna8lZSyTo0XaYdUnHRmct8j++dJtKl+XuHYX
# data igOXOdNWyxQchl13rvm4bItDtdjrYm93zaGkDNVqn6/tniiZp1RHI4dElrCO+9dE3tloqNJlWDT9
# data SdPGuPB/ybwFBk0TOtOBsX1evbioRa6ZXxEi6RW1phbi3oWJok8e23W7QXxbriOfLhPish/I9eCC
# data RDHyshDH5Zb6ghDflC6Wm0luu2XY3GYUphflevenMm6zEPvk/ofSF6RvSB+SbpUub5JxpPdu0gv7
# data z+Q10opdQrzUKMRF0vAOIQ7vmvk7wT+Uvi+3tp1yfb5rJqy2n8jtBrnZ5ZYmz1mkTuk3fUK887wQ
# data l0jz5WaV2+U+9eGPXH/L80PPyfz+u1xLyzhl0pDM9+JVBiHr/cElsTosfN2mZgCHWqw3nSh4Xb1F
# data t8b2b3j9YLSg3KZ937FAHvMcUiNM7usLYn2m+5DRq8LZry+Lja+dW0WmTa5m5FyxXj9xZpkuPHhG
# data 9k0TqvVHHeYlqxLjGtomIiZD05qwSPqBFt+oeqrTTw9HRYpK7/7gTE82HDWW2LQF8n3fcEav+q7M
# data 1E6xcEsk3P7uxMvzTMNxvgWaYYfMYdCwS7W30fZl7gtkDHu4dJuhYa+ciab7RzrlXCL8/JnuvYam
# data BZpNEznm/ebMxEz5Xp52dRpjY/TGberOapy9Kqja0bPbdbJPTJrQJcm5yQWmCZNp10pd+Lpty9y7
# data x1TL2hG8OX0wNhrrEneOHozmLtss36mv7zsYtSarsbtkX+WGz0fPziiaz5lR/CFo3HXgUGJKlhzr
# data 7poukjPM6MIsOT9ric3Y24Mz85jgJXHNTzos2umpvx2zyzgjl6ge/vTUx8dUKX+05+wc4qbIB3vU
# data nFX15yLjYLT71ubMEm2+s0aN08H4FzM0q0yj55gqm+49qhzmnFEpvLXn7JxEF/6jJ9GXIWO1HeuQ
# data T5S2X428B6PVXxNXHYxW3aNWWFWbvu9I1+Y25GgfRNNbviH7oBTPFseBaFrLTi0xcLum5rvG8IdR
# data lfL2PcZJb/WNWsdKES5+Vs1+dTecntokc3DcLxYF/as09VQbZfhTvyrJ9GDirgw5x9aHtS+FdXjw
# data 4JgcrS7Jjz2t85iaQW2JdLarlN9o1131xajIUr2VUfbYa2Vpj6y68OUamZO8jgMyZ8YTqakfRPO9
# data xsDpKd8xVY9dtfe5SmKz08lB1Y/Iec8GlXuz9pTjMndibH6a1Xl6ynNsZixVc1THSjVHLYnNUY/K
# data 2YRnlWyjif+co3bKlvDfW43jvzeUaGrdd7dL5VQ+36DuqnlNqjf79TNikT38dO1te+c26XIsg7LP
# data sp+e+tkxg1Ucb5frp7z5svTtIlu2mwVPOu7UjFWbHOZmw+8dci6bLWe18b5Es1HOaVsyTk+1Hptp
# data Eab5ap4pW8DRmZrLf1eVzH/s/mdLeHt3fLOcFabNtJSOYwlaS+GWE227Vd3LeLKViKvKM6/V9kwO
# data O38+bky83Hl6auuxxIkzS+7Nufn4fU+fbRE3RX6yW77R+9rk2+B5t0zW1hPH4neKBTdFrt8jZ4Fu
# data 2apL5ErClWLbItuGJ/8pxz5tsyNOzh96NxrzfyDjVx67K2qsiZsYNP45Wp0RN2GZq967uAmbQa53
# data b0vYK2tE9r2np354NG6y9/FfrRwbPDP1g3267IR/yLIxqfenr1uWTWxvj9yzxvY+kHuW2F6lrPn0
# data fPXGOeVeqlW9OaX78uWdj+yXJeV6Soa3y7WP0b1F7j0k96ZvUW/EnXIvmqBSaJRphWN7r3brss9M
# data rX9Xl5Uo29Qt76pZkRovdLJf05+M2xEX7o2165523fV75Zvee/FMPZx/VJWr/c0zU1N7v5ah7t1z
# data 1BCbFz+27deXmhcmN2yJ3CXLq/FifeZMa44cVems3nN6qvFocpM/KgKb0hMmks26DDkzmrc8miJS
# data wqZ5pv0io3Hl5OBMecvcFLae6JvbqOW7nnSZd+xztQcThMj8SdRsUTX1H3vuic1LXtmzNl3lofro
# data PNlT75L3tVw8c9ffHlXznS0R7x65Xn9XPVnsue6PC5fGnmuFfC77aIJ89sl9cU3KiX0zZTGyL/Zp
# data kfcK1065kn9MzsBOTzmOxmkJVtOwXKlfVBRL/4Wjxl3bC/X+X8l3+cJ952lFWlLmwWjbC6enfnLk
# data YLT1BrldJVvMXZsd5us3OcqWfOHYpv06Klrm/XF7cJ6wahlaQvj3Zz6J1pR8Eq21XbYibsUng59E
# data PbY1kW8X9h7/jv7uy58v9H/42niywX6i/Q6R073/W4UNhb8b6dPWhA1JiZP2kq9pbdqK4ynJiZO9
# data K1Ycb477KNqe4o82235UmDiZcnP7fpGlyxqM9qQknzQ0VtxdX9i9X58l9yOJ40bD3Xff/bZYfHP4
# data jad/WKj7PP9p42Rh6b23Z+ct1Yod12sfHDIu6NTWazcf1xnivZlui6a7Pt1xXadu6Uz79R5RZ/SL
# data dCO6a44d6NKMu27T9skx48ChOO9/Dq7UAppYdFNk45uyDFjHnZ5KP1KY/uGEMBWN602qzDbvVSNP
# data vGwjhvCWk6pG3mn/dWzk0Glq5JDjhtmiGQtOT7UfMe7K0hJ3xvsM4fwvVOsbb9dlmnbINfmVWVp8
# data bAQ5PVV/5ODozNF8eTTR54wd9Rw5M/Va9wey52scVZ/P3BRZ8wubzM0/QurzmC2Rol8cjJqvj5fv
# data cUJDuiYCy7WhqPM848Sl4nvp+vBHp017VU9nnHyn+paV4cEbtb0T+nlXHZD9r0NkyZ+tO7UaORt7
# data 53uX5n3p8GnGnw5FV55nUW95nD7cddq+N+GkqaV14lKdan9tsh11hGR6+s6VKsXntbFB44s3y9WY
# data L0+dl++M0SxzMmdy3pNuh7hKtrojqu/+IJrW8Zo256eXukwNPm211qldromshOYPojbvLu0Tbam2
# data c+X6A/sm5s1bN6LmmeLKJi0uED/5zhOGcNFpYV02uHLltXL0UTPsz//6LS3hRdmvJxsnevT3asYd
# data HxxK9PXtTm6I2/HNlQu0+AldvNUf12TRXpuwmQxh6+mntRs1o0/NKGyD+vD0dNxEj7hZi5t853F9
# data eHI6vulm7TW5ZjjffV2neg/1obPr7T86Ph77lqZbop70jTE58vvenTDMS26aHAkVqafN0IwNbof+
# data ZJJQs43TU9khY9NYLF5y09/H/ijHWpt3ufaDsE6nxuV98v6psofQybD6zOCKrfIZTJvH/nKr+iwt
# data vkl9krZJ1sTW74oGOTo17ZV52RpSpVeeeaO250Sefc5ks/sK2fM/I4/2GZrV0UmzUx2pCf1+VUns
# data nW4e71/9jRNh8/8+caZms2Pev1/QcOG/f3BoTo8a/VW7W9Ge0KTaQ1/67y7ZfPm9OfHDaky/IbTi
# data 8jjtpZy4T/aumhmD3ONjY3N84qprtfLMFrmqajlRbXtVU+OOFkrY+TXNLq9qH5/jeyg9Q2s5Mbzk
# data b3eperPJoy3jFzQZJu94WI3kb42rXnXT1m9Fjavtsr8QuRE5Kte99erqk44PDqVs2uxYq+3W3taM
# data zXO1y7S5gXx3SawO7OM3atZOdY8dsRSe2J4w6f3ezwpnand8cP0e484Dh1KqL9FSGuyyJd2lPsuN
# data 3qvN9OJz5Qzw/IYK2bqz39qlnXQkn0i9VOWmMpbWtVv/GjWm2LTkCVOyWKA+nzK+dad2XuOvtdSf
# data nnQYm+doPjkzamJ2cUfsGuMzyZPezf9RmCxnF7ZYKzw6uELzq08hXlEtMfXFLx27JyJJpdqv5dXG
# data gJp5Nq1UnxEax/9oUPfSJau5xkKZWnjwvGZ1bcESw6LEnb791mV2zXCNb3/qsvMaTk/1HT6vybY3
# data fqcqyfflvtgbt2Turl2F+09c9+b5u5wZHxyae90NbXOaUna9Jmul9Bvfd6hx37S/ULtAWyiveWh8
# data ibQlY2becv/4RWNGOXMuc+nDP/tC9RaPyfnBo/uSvaqUC8aTm/TaM6OqjV3mnpn/FG5V/d6P9uiu
# data Wl48Z2I4scZhPDFSXRNYLNc3l2/Ui/QGIc6X2/0/FOLjH8l1kVyLPCTD1c1GcYl0Wq61CuSxPz2q
# data F81NRlEhbZTrlvV1QrikjfK8X/qq3F5Lk2ssab/c3peb1yvEM3KrkZtXhp+RW43cNj43c23gx0Js
# data +okQdTItq9zSt+hFz1N6EbrJEFtvWWrlOlBuf5HhFrn55PbLFULcKq1YbhAvyDw3PyuER9OLUulw
# data g1E8JY899KBeFMp9ozS4RYjc9Xpxeur0IVXzc7bL1fylRZqahcqZS7Fs34fjZI9ZVSCP/8iuzXxi
# data /sPtcmZw2KBZL7lZe7GwyBH+RM7+5fWhQV2WWLwl8vfdc3fpFsq17Xb15s7M1D7frdbDiTvV2Nx/
# data SNW5ehP7Ynd9bOvBaNfDq2NjwFOO6+Txpw7H+7K06zQ1r3QfPjP14T45h++45UTn+b8/sfT+OS+q
# data GeA3tTTXmuNrl/zmxCMrjA36k+K6PZNZzrgdqq+SLePwwWiFXOskyxmpU2puMDYlNojFyyO/eF19
# data LnqJ+/y9pqYXCx8ZSY6t7Eq1OZOOJw0TPSZ59sE98h1P+qmxITFgbFoRXWhXPZ4uzzT5jvtnhZf7
# data 1crxuH/964kT9UKt+G798rlf2LX45/XhlV/uke00fqdVu9R9qXyfSg+p1YN5p3q3b5P7I/6Px5Je
# data 3Bcrxeu3Je7Sjs9Z13t8viHOJ++Yd7ucmb7jlmWxSbfccFJkbXHENaTJnnb6UGk0o6VQU89nOpkU
# data +dl4UtKy+caG+TJV56FfTNiEyNCH3/vS2GQcN+lkjOM3OtJUv3LombEdGvPEar/sVYevU2OTcUdC
# data 04GopcN40rTUeDL5+fzYG2sIJ5207f22nNHFntmjnlnNHjrkrFeV/r7YaOx6U5XTK2PrXCLnqUj/
# data 7tNTW967U5v3j/W7U2Lf6EwvyNLUSF4q77/rUOdncvYa+w7m9NSfgjPfqHy6VbUiezh128HoMOd6
# data 5Tm1whwg3B2c+d5LL+P0LFihnqEo7qebHHIElbk/GG1fIK66Uo6j6j7xO/QB3VI1ar1ZeOdf9k4k
# data zCsZGYpWnLez8PNBOS/Qqx4rQbWKJ9QIKkfPx007khuuDJRFc0osWvzJuMmk8TidbHPBqrfjmow7
# data 17pUb/FE0NsZv1PtbQy6OuPkjCDBd7vM2UNB2145oupMsVBFsKVTld0nK/9rUI6EjyfLean6xuq1
# data E326m6MLqlS9THyhRqCEpnY1Vj7+ycrkpp+PjI/pluRq8Tk7B09P3dcjFonwhOfsuyLC4x71rqj+
# data aP0/1DdNciva7FDrRsOJ1ItkXXgORLO9NY6lWvILiYFcOT+waTfLMWG97POeisxvNy19yqU+Wbzh
# data abFowp/w0yu1AteC2GrWHFwlRw2LJnL+7j89dU9QWA/6T7tMS8XiI4PJL8k7eA9Gy/NFdocm+/QL
# data Nztem4gkJPz7Mu1qrVhT97xc0y1dpaV3qhlZgSyJKlf8TkN4Yey+B/aYbniz8OigWnWJXDGRImTJ
# data 616Rs99mfer+1Zohyx41ppu1hJc1bU5DgleufIOydSyd+6IcueVbGlqa3LjZkdJQeHzeY+aGawLz
# data dsbJNfmpqbeO2d6Om3Ca5MgXNpwR76qZzTx/jvuvnSnyPTs19eqxjk712UGxXJ8vSFOfHDzxpatz
# data zq7VcqZ5s3w7D3ypvzzugLlpl5ylf6tWrvVrdXlxk97HjU2vFQ7IXs4tV1wXB05NDR1TLe7nW5dp
# data udotclz7Zwo9pNBQKD6/dJv6NN10w8dRo2emN2zcqnI05l+hXal1a1doebGyPjX1zWOJO/WqrBf6
# data B2+RaY6OqTX2lsgjbYkvWjJUzqPHjFqbXPk+0Bb7dLZN9R2t43GJujyRUZ65R85B5ssZSHwwy32V
# data psuz5HzpVz3pbW17J9bOu+nErW23td8qZ9nqXvcek73Gz1SvJTK/dCRN3vGQIZpoMcqncsU+L3hp
# data 2z1R47cs2gI5z1dzkvqfye2FLx1fOOYFdsk1052dJTKV6aO3y3mISu+22FVvbEua9G4yNq3SXi5M
# data mNAlHBq0aOvbjTtFVqYslYenVa4T2r73952y9JftT37pF9pB2V7zL4p/8UmHer6Bo3JtfMMHUbtH
# data td4Uj2pNcr0nj+R1bHbMbVD3eNejXdqX/picm+mGf+NeotbCF6k52ampN44eHZNt6Vuqd06eSEm+
# data Xc7NyrTVUWO76tFOTW06dp18niJ5n78dndP02vG+dYZofMtcNRt7yCCfPCRXsev88rkfLtKu1cTi
# data ycE9E0b9EvmmJOzQh80y9/3+lJf0MubHR+1vf9clVwE3qO8GD0QLWuZqCbJc1DeCp6b6j/Z3qnLQ
# data VibJ+ZAlNicLD6pcqU9adIG3Vrb6E8b/YLBoqse826Vyrr4JVO+rLI0L5Vy0I6HpSYf5xYNR25UX
# data RI0Fht+rT/ZWa3fK/mtlNN8cF81Ld2Yk+tSnQ6emxDFVA6NHM7TC9HifrNujp6c+26vynhDrYcPZ
# data S2I97Kmpw0dfGjsYHc2bk2lo1mXI1Y1xTdic+Pcyt+NSmYtN8rpX9p3vPTN1fN9te1ZEjXtU/r65
# data 8ovBV7Vfjap7nZ56V5Z3e6rR96QcaU5NRY7ENQnr1yMH5Dqw3jFfU+ubpMwszdDsdqwJz5Epq3Rv
# data k+k+vu9gtKbiKYcpsHcibp7q35ZPnfqFTVNpJMle9nbtlZXqtwyO/fX01IS8R2m26hWWaa/IfJtt
# data 4oVTU/VHl7n1st3c/N763fdqKdq7WsrL39JSdjjlc1iz79LOa1ZPuOnomSmv+gwlb2YFUiJXW6em
# data vEd1AV145ZkS7eeF6i6yRmXrnPyrep74Xbdo85r7tYSFM99ALJ8a270m0vt4ss/cZMkw5pu9etnj
# data J/s+v9Xq2OSQPVJlss8q03QcNTfFTWSLNMfcziNrtjiO3LZMS4nNRk5N3XD0Os38UtxEnkhqeiXD
# data 5vjz9aemco+qb5Wq5s98g3rG8+nqzY5Pb30lo/XEULbKefrR+J3JPnnnxzJdhpM6w1zfbw59W786
# data PV7Oel/ap/r3+J23xvoJzxHV8+uWyjfWuUy7OKrLsSz80r9oYdQvFi6P/OCND2Irpg9um1kxtWSU
# data aE854ifvWC/r/4h6w92x3234wvPNqHGzRa79xDWRwV+v+c1tyS9ucTzlmBtY5r5TrjJOTc09ciNv
# data 972xKxKfVqsMY9O1cg6n5viH1ad/G4yyPxFZt8r3e/OX/xVYIesh9UW/XP1fsU/1Xssjk6+LxTdF
# data Lthzeir8XnyzyLWH3/aoT6aXRzb/4udFHx0SGW759MdDaw77n5Rj294pl3yrrtkSqX79Fq1ltbjq
# data G5p68xOajMuMss+v3qFWhTWuLxz6QPfEefOW+O+W88/Yetx0aqpdfaPu190Q+2R76UuF/xhMaLog
# data 9vsSyyM/a0tuUjOQV9vqb9s9YTQmNLXI2rJoxmXXxZ4w/kXV252a2iHTWB55rm1mNql6pZIjp6d+
# data 1L2oM9+VuPPU1LA8/8HgnF05sq/PkGPHb88I6/+Sfb2vMOmvvxo0ymOnpqpknHf9yU26JckN/zmW
# data pZm9c9XvTsh3c+ERkZXc8PrYak2MrVDfNexLkOvrtCtk7x+a+dxj5qp/jCb4VmjmHS0Z999qzFft
# data wxy78i+j6hlWv67ag6qZwyGD9akTK14/OxfYElm/e2xUfbJw9XvqDZQzo25VJ6pG/m1vya2qxpbF
# data egPVD34a2sM3ncsj33l91arVmvlFXeaTjqJi044ah+H3mdq5vc2pqT+E4n13apmyXE5N9YVOT935
# data 3vJZKe4L/XlMXHVqqvS9lXLkeCpy7I014STTr9Tnd91zn9CL+KeE6LrRIIxyfXEi3yDsNUK45eb7
# data vlxXbBPiEamQ7rhPL2xyrXK59J5NQpTLY//YKuN+Xa5FfmQUoadlPJnW0L168WGBXvTK695yC5H2
# data PSH+9oT6fVIhLvEIEZXrlVG5/U3GfVVu048LccsNQuyS5slr3NIWebxQGqwW4oUb9eL+Z43CLI/1
# data y3xly2N9+Xrxh8eEyJSbf6MQ+fLYG9Kn5JZbFNBU+1Xr8PdPuN/4lSyDM/utt65vz4mViaojW0iN
# data 0zOlXNe+RMu4NfM2WWoPxr+4Sb5vLRn5mvipfP9D6jMtXaYzw7RDtcjU0LKvWuBcWdYP91woU73z
# data q1SNoY/Gzrad/HHVdtr3zLSdM1M/f/ds60mk9RwdV63nzNSud8V+vyzPh74rxG+fFKJImiq30Sqh
# data Zl/Jcpur73lIM3bpug5G01riXtsle3JhMHUZi+6JCnFqqm781JQ+FHLphV/9vrDt5c9SLS9/ZrA9
# data F9BbGsaEuOPvl5+5RvebyTOHh2ScPhknvihhdcKtbsdm2X9uKzT441Z/VGboTLul6hax/7cLDaJP
# data bm/JuD3q95KLEle7HYm3bnZceskmxyfzdOOv6Val/Os1zTK+T2618pohdc0vk1Yn3apSv9T98N5E
# data GTOr0yR71zQ59rwl14L7z8Sv1mVudlxSZXpvvbyuVF7XLa/L3KAXmrr/mNivk/HLyqtuWa9PFAa3
# data IRzWBxYaBwvd+nCvzrNA5xeWqlueduvCvcJjjQ6mGXbo9JGa+3Xhm3Set1JWmFa0TDaveHuydY11
# data v4op9otf3nLcUSjnxoGiEx+u8xWm7fcWnnYUndjwmCxNvWl/mnbziYczEgL68TsNy6MX9NauzNt/
# data T/p87UeXPF8YGb75xENZuwqTh9VTLImeb9tWGDcYP7Mvvh01nlwTPmP7csybrBPlcnN/rP7/05pr
# data B6M1GQ2FhkHjtUabHG/2+S6pumXRoegaoxbnFovW+leviZcjdO7Ta8JXJckx83n1HYe1MyrndCdl
# data b5qad6V7e2dq5o2xMcYsW9SkPy7z5ljIOJ6/94En4/LEoqODImtJ1XvB6HNxmati504cTtsblxcf
# data 1e3521h85t2xY6HDlr1XZ8Wro8s+Grt2VVzmzAwtEDsei73sd2O5q+I5PnS4rHPhKiOhPx2u2luQ
# data ZYzF6hrLJJ03x+K1s/e2fBW3+7CzM8v9ac5c/7Gc9MF17ndz5g++5t6fc9GgIe+FseWk8vzY/W7P
# data QpP/05zxQbUXHHzVXb/wiH907FX3jxYe8h8f27Iobf8Vi9T3YnX75RXfcss2UfGREJ9Wyn5Bbkfl
# data tkNuW+VWI7cyuaX80ijHx4tWqXxUHTJ16iwp712waiZfLrl2PzF4HiGnDB0bnEvoHhkKDpoJ3SFD
# data /z2YSKj4kMhP269SEvuHH5b1Krc/yK1Pbr+WW8/DZ+87P3bfPO57Edfnxu6bSig7dt+zubg8dt95
# data hC6K3fdsLlJk6C+DSYRMX+WiUd7PK7efyK1OblvlViO3J2blIxz813wEg+fmIxA8Nx9/CZ6bjw+D
# data 5+ZjIHhuPvqCZ/NRLO/nkNvX5GaT20K5Zcvtcrnl/9KsJbru7ozT9IHSqPGKaztVn/kzmdKUX2fJ
# data f8+k5b9X9ct4LeEb33fkXmG/XhdoL0zwq5hq/rlD5VTGq3rvJzY55vxyjratQ1hv9BvdtVrX260T
# data 6wx/fevinAuH1W8FP63/i/38sE6fPFiZWyZ7h3s6H8lK1cSEzqzL/LFcFRkCK9yunOV+2bVoP0rT
# data BRIWzvcborrVL2jpUd0a3XUid3JQP2Ey6Bc+7DBETcVzhudO6PUqty8EDR2290RWTtWMP44m2D66
# data 7GHHBVGT+UGrzq+7bnxMXilcjpRoUvEjuScGU6LJZhE+adxgTdt/X65R9jsyRfOw/9CYzIldTOjN
# data tW5dpsjdO6iXuflxVGf/w9j63LdkrsXCN/2uf8n3z8cWHQqvMLpbJ2xxa7/cPt0zkTjvnk9E7l1+
# data zS0W3+HfLvuPu/1xE1XmnsWm/cdyzft1V4ur135ZH4tZv19cnRDWJYhr7OFPPH/Pvd3vjYrenolD
# data cq37gufRb+iyv++Im3DMrbw+IXBX1PjoUnfPyjy/Li8p9zz/vYSPD37PrbvBG9V5uleGBp91P+H+
# data z8LgoLhad+UdgZ6J4LxSf8/EZ/PK/SrVBYOOdLt7pzV+0Onuturl3eOzdVfKUre8FwxvE9lz5KIr
# data 1ZnuVCGrFhn7Z8p9pNw7ODjmWbxnsNb9bG7bYIGmu/KKgEr/Gpn+P+atlD/H5hXLn6OxO34276rY
# data /t1+lZM/xu7utf5O3r3d2jeou7rweEr11zWz02C52HmZs2fM4X4rNyTTfjtX5U0v8/bZ4LGxle7n
# data Fi3yr3T/eFGhX6XwY+vPZArbrK/JFNZENskUDsgrm3LlDO7NWvc70vvfFFd3yOt0th8t8g7a3e9b
# data fyzjfl37/djM8z8jr3/fuk0eq8j+uvb+2Hb3tkXqjgZ5xz8MviNTey/3Qr/D/W7uRbE7dlu3RL7z
# data ptP9rHTDm6/K+E8v2jso52tX/8eE1/h17cWxWndH7j8GP5a+nPvZ4FuyD7zoGr18v+ZobYX6j74W
# data aCu8yG/UdLYstyUn6l94qX6h7sDfZd/7H4WmT7I0XeDFwiv96doFsRVJ1G+R712uFh4zuD05RwZX
# data uL05csWwKpD+pGN6aliueNP2by/8708MtpxL9Dl/OmBw/z3njzKWJ6d/cJv7+Zz/NTgxlqupNIza
# data J2O1Dwqh/r+CpwsTtB90mDX9cEKgpzDOn6mlRnVfV7lJlWPb0NaowzTREW+aaEwUV+oCnSsvj60P
# data 8rXpqZdid3y2MC/2O8W1hY37RZYhrDOInHF/W2Fu7LtUsci0f0XsWNr+OK1zZWDw+53vFdqPL3s6
# data Rz7du4Uf+uWz5ZZfPl/L0iwLT/jNsi565PlDnn9fvVzev3zHZoeu4YXVX8iRteytzQ59w09Xn5Tz
# data HkNDoxy9jbGfcQ0N8md87GdCgz7QVSjC/+m5XtPd8GZhjvu1CYvh7S+3fb7m8J0XyLlElsg56u8q
# data rNu/RDMMHxprlnEPeHyU8JS/ddyUtG9CN2/kgF6Oxnb5lJGjzr2mCb1BxXzB44vqbZYcEX7ec2m8
# data mPiJZ9+EYd5vDxjlKK3i/u2oWtVtk0eN897163bGZaqjH8qjbv8+uUrv9Ot3xseO9ctjj8hjCfMS
# data DqxfZcpUv2c3PfV+7PMSA3G+dlT97rqRUJ4M3eWPI5QrQ7f54wldJUO3+BMIXa7+XwqZtmle6oGS
# data VYmknXq04+1vfBUyH3W/vfqrUPxR+9tFq+IJnT5ielv7KhQ94u9c8VUofMTXefP/YetN4KIst8fx
# data 511mGGBYFNRRSAdGbWBAR3FLvYnD8AiupGWmVqBWY3WT0rqTLY5LReXtolixqbiU5gKMS1dEhdTb
# data tcXuvGqG25UyHWBAZxB4XwHhf847L9bvfv98OPO859mX85znnGdNT6bqWMQamjKdhyyrWtLLhtCX
# data B8bTPhIzcQjVmzTCcRgPEENbtGkDaroRxZr6XouU2ATWe52dER/rCjCFXhuWfnNQQKxRjv1k0zin
# data Kb0HO9pEnENoGfSTgNoyoEw5fpky+1AjDZR3A5fQIW6gVznGufEXhS8Gov877uOWX/9P+uejvgX6
# data L7hFqvYlgLz6PCFfAhwC2AJQDXAS4DTAtwBnAGqfI+QIwNcAhwAOAOwD+BKgBGAewOznsB9Js7RA
# data rXUluaAVhne1W2PoahoE/aZbnNEVMFhFSzyBAUG+xiC+dq7Eh3WKXzfxoPWl0V0W7tIIW6dobTpy
# data cG6qV8D22910xPKw67pUXNJuDfJ5VUGtZ1YOo8xgCBmF7g2N5oonpMHl8+B7I/gNcDETvec0o/ek
# data egTk2NI/xtOnIO5O+RyCV2AUu8myXXgT7ntm9C3ubdYZqTlVU2nkpQj7BsqMfBb6qN60w5fIwWgU
# data Q2IYU37VZC/DxDj3WJqEDZQ8XOb+Asqxz22Pg3EdgMTrqkgcll5TRQbPcxVQzq6iWtqX3jA97tpn
# data QZ6y7394yvuzdnpUGiZ2lTUAyhXQevFvfO18uU4Smli608MGW1LnUXXNZYmEd4pHGrFHved4Esaw
# data GDqV4nmDtG7c8blMuGvnxuhNnNBXYibpTR0uo+kt10j7nfgnhNfsx+JnCwfsOfGzhJfSuTFvWs1Q
# data ctrIULNzKsUdi0O7edwhOFhPsW6QR+4CHplr2ilkpiPtmRtxx6uuap2l6FJd9FSK5ye03R3Ru539
# data aRDlRmyDsoXbbxjNru2WwHO9QE5aD/xhsyOI9pKYYD3ISZssA10PUS5ph2VS28qyePuN+FUtb5S9
# data CLLyqpbXyvbYN4D5SlmTm5iOuTB3pY1T6QidSs7dL108PePsyV2G3WH8Qci1bzCeEardC6EWYuR6
# data ON3Fy7ty3yqrd49KZ6CUH7uxhXMg7+9ZNlxiaTrFmPtCHX4kND891rrdl8CxXpHRx0HZTZtkvr0g
# data vodDfyvciFcJb0FdsEKlfb3phGsCjCAq4U27I44VKuy5cYdBJ0D8mIznxO133ZnAQ4jjE/iqSnvx
# data hLeRHkzbXb3SOXkfU6eY24i7rEMf4DmAb3QFP8Adjf69m+PdsfQ59+NGlmTuImTMIuhXXxHyWRYh
# data HwG8C+CnNeLd5cBRaxBV0fP2f8C45YpGGgh/QAPEW+Dg7HdMb8DId8y0HFo1x5QtPJX+r2g/V7HK
# data ZxiW4Ah7DsegHZZ3oZ16RtiMaY1Ag6qgXymMLqVhP6yvCyMw3lViX7vqcVAWepaRulK5mk7xRdDo
# data XnfNTL0t7LNoL81o63r1P23dIww0mjITkCfpx587MCCeXkJ6P+JTh2kuPZKunujX0DrF6R7k4Bpf
# data d9Jw00M1cTRphoWOo++AyzhP+GhiCJA0Zm5fiG+UJuxs2LcIn9Zx5H0AlLNx/P1vQ06lNVUUwmRO
# data aIK22iS8BK23QdgLlPyJoE/3l/j7Bj8l51T9K3qte3I723wu4NCFzZY9QgItd2dPGULXuvumpyr1
# data c0jeT72qZVnZOTfmfL+bGCZk+9NItX5h+VypNdWfau1d9xD6Nsg2874A3WE+S3IygZc+xZIXnwWd
# data ZpdfzlDRUPpeOYxqHm5QsYk0n3V8kx5A/WmubPCfK/nUsQ96UbWjchbv4zSrIDWHd/FqEmOiH9Ig
# data fZ5ESnZ6uNA9PjO7iZ47EBifX8Uk6S6d8LFhF6pILBN71HcnDKgkFs/lbXPMBy6QDH2y0L7dl6vN
# data HokhSPOnDi5pYQPDMj6GId6PHCqgqQ8cpCPwux2Ws+eTvasdm6eSIZunTW87O/PHth9nrrSyrfxr
# data Z+tZO8qUe2k53Uj/RlEqSYN+CCNiw490SeqHlDTXOCbTSnld9TcHY9RUsYmMj9NG4h7ZUJwFclp0
# data VTPhu5aekFetrjiYIs7jIMkvl0uk1mHPyd4GJvA9wtg/piQu2furY1cHH8mMDvLxQXzirIYL/Gnh
# data JL0GeVlW+7rSulfr/e21qGzg8Fjca+cM1F+Xqldvpx1WyRrcWvOmprXGztXOk8YTrOkJAz6wqDwc
# data H3DpKWl8uB5KcFLeAVAirzYf9WnD6mEU8Z+1Ad7VYi9bHDW1ba/++7Y9+pIOTq8HbY31ZLCFA4JS
# data GgSQ0H410grK5HVZUUcJ9SUHwMhRGxT3iOtJiR/OjNgIrXYhtU3YKDElzEjQGsrPp94RciW2ZLZ9
# data Y2qDwJlLLL+eZ4pm0Tg6APiV2sMFwfhYn0z3eNTqTjG2QUWR2gc2mHQDrTwtGVZWwwI/zgC7nfUv
# data Rk+mQR4eSralntHvcKNuoZW1jX6ynlEA2tnf4z8T1tjXxucJZ9yItQK2Or5Z+MZNU5GnyLuYg9PB
# data rSB+NbidAM78btkB93VpXXWn9Ri0SbHEVsdInCcHzF5ubKFaCm1W7bDjDB+0WnVOdpw72PN98BXp
# data 0Ktk+KSWZ8quS2kOybr5VhbVAhXccsu1GAu1GMt1sM0HfE9MmtQ2rWydex30ke3PgFxhYMlnABnw
# data 3RzLEi/AOoC2BYSMAhkj+3Ao5em58r9S3FE/twv7dAKN22+W8ZmAa6tGUFz37BQv4454b3Lg7PLs
# data 49j31LQf/Ud5NP0IqMoOkoV3dYhPExri02nPSnw1Svgva/42A3XKcVza6LAfPgGu9ykAcj/UQdc6
# data XhuY1rxlcXUzwxUCHxlHZ9fgGvEWC2ne5niYQs94HfMBfWYa9JlpneKSetwHjbsuD1uG1+DqbJqA
# data fQJla/8ZxF3QG/zjTqprnqQ3c2OZQl3ObCleX2QPAMntYYnTRtgLKDE9IuztUA0J8nWPP+rrnjSr
# data 4WdViCuUxsljm7n+sOU/l45ZmlxKOwbWucdF4fwqznL08K3rEv/nEtdiia2a99w1OMMwdkDOgxQT
# data 9rmZovm2CPucgxE53NiN2L6B4JYAbhMr3eapSTQ8Jmj3Suh3t+uIJ5mE+B5m9dbeMPpwo0osnM+R
# data ssNn5uZJBnN/iJWHWAdLXDTO8XHZjP6f7kKsoxSooxQB+OEXHdzoJk2Be3LzU8vPNv8z4ssOzgC6
# data 72sLgtmOiOchFv2N6F45G+3bs2Mc8m4+V6+pK61o099RmP2+c9dDX7euXFXVMqkMS4Ll+M1Rmc37
# data AgNGuwPAZ737y1dPAV/+Xs8S+gRLagaxpHY+IblPEbLoKaQpLe0DMtuBcmJ6zWXB0mofBikw1tTP
# data dcM0w/WbiREc8U+5tL4zDGNeatXi/IZ0ZuJ85zHf6TCNK4Ja7H7/boExk/g2AXxyr9AQD6clBi34
# data 3Az50oOPQJAbQE4bHgijuD7+nizxjKrLdxJf90QSe8j6rY/h+NoIjzZsvcToA1zRElN/whcI3PyE
# data Tx/W7IqAmkfaxpo3140EunbEHxRW298Y8d0BVVzIpf/NYakb55bbmfw4n3DSfiqaxDtdOhpBv3QX
# data 033uF6HsAw6C3JrSh0bYbzgDaDjNoR1i450SY58aqMvcCtDgwq8i3YZf2zZ0IlV3BL7BgGYZ6MI1
# data rW2jOkTjHZyPA/lsbfaUbfpAyH8cPYOnmDsCcUY1pUPMqYK+NzmE8vZOp5r2qu0QS+8MPsDZkqRI
# data c1SA+ucOsfAOZ5sjDTarJGYCM2aUfaEzVu35mfd6uVpToIsZA/bTRtlJwl0B57GAklcvl/c9HYTf
# data O67BU1nDKPtKa9+RTO0UU2+Xa6Gg45LWWSQhza72MaGfSUw1M2IdaBXl9nR7jqVR4Mb86O6XzhpI
# data bHKzYeCb1mdGcLXcSC7ptdRQVy+Jqz6jWwKcOhfDmf9mfwFC/tOebP8AQh5s3bAKdWZenkHnWk8u
# data j7AOyOFGF9lVqPNBz3EBnXmPga4E8C6A9zBP15Z3iKPuxNqxzL3NUSr2AtFz5d7jTJmKBsXiSmmH
# data uPE2s4WnSfbxJi/I7SbZ59oWsvjU3WrDIeMZhUf8JgTFPkKzozvElbeZwt72CcaaKhL/izAxlu3g
# data yQVIO/sw8R1jebqmnPiiuNCZIbj7c+O7VpeUGROcZrd2iLbbqRVB04L0d+f1t7HAF7KTO8TBVeq0
# data C/VPxaD7vNt3IJ6Ns1gy5kn/eapHweTswQezD0OvTYVem4rjOOMz80FDA2u/6NBOPOG5GhZcg9Ln
# data Np85NMWp7ggdATKK1jwh0HT7EtFnH2f0J2EEQTMiE9cxNIdP2T62jBFcUo55lrd7xJTmtEXfZE5p
# data 1mV9DBwxz2ISigbguUuXlKsfcDClOZxNaS7WuqT14WwHx86WtPoNln7XcqVN+qkVpNUxe6P0qT4W
# data vgh8faaf7cQQxJfDgG9CWi0ZOnOHGH6b6DXHpzRrFuVZ7gmsAdtq3OFZLV+mVDcHcAWWXldVlNjt
# data zsDpQelvW9+08q2aFX/M/HaIe5r+PPNLqo4NYMn4ucg/1FRDQ8DHzNs88OOI2i0WTRUTq5ZndbLG
# data 94/fJMtl/Z/W9c96pH8cYizIDyMr4iDMu024e/amgHWTLc8nVwO9xN/uNqqosap7iMPZIWpuE9tr
# data A0N83SMiKHDZWWxSUdRmS4Y0OJkBrKUmdPorNDSdGPy5NqxY/oQ/3484zZgrJd/JwC9U6f6T7l90
# data I0aq1FCGhFcJsT0hy6eT09u60kB+twdAecjQifZ9ToO6L/TFWq7a9KzL3yfHga7DeatZR/xiFzN2
# data efTwYanS0OSB1C2YKfbODrG8ibMxY6FPJ+/06bmdrckZoaYSXxD5rCqtnbvrnx/b2bpqcn7VWvh6
# data NgE4I879xpJYlTG/ygJ1o3mEifN/RaRUCj+6ea/EeU3/fpDySeGosoZ2XLinrJ8dEXbyURzX8nYS
# data 31IbGZ2Cq2h5jDYFbBbzY6NTjrh7Qu8QdjKcdxLHt0hLWHDZ6+6J7TNhMFfEYAjWO4ndeYAD18iU
# data IpzHnhVCI2lTubbsEYpnPmzdE79Syxro4u4vLbur3rfAiD6YDE72Njkc00J8jcHb6Hbck+/Ta9i8
# data oL3qTWfr+VFBtc7WnbOqvd+BnBkZhPtVmFFfWlKuPSkNJgsk/tndljYXrvl90Vo8Gdf93OeYDV0i
# data 384UcLkY8sY53GHWeY8rUtE5DYS5cmEt0BrKrJddbOFkynrWcuelM2yX+G0HW8gXsJ73VD/L+ImO
# data fIlkkMSTLr4gGahiamNOpaqIGRXk44K+hDGb4VR5lVev1at+wzF2kOupBpabI3wJ9iin98wd1shz
# data h2+BPas+AVLM1+3vt81qmNsX7IeiBnKminoZNRn2opBB/ypLHQFFxJTj4oui7Ewezn9utqx2hfji
# data mBBfDAHKbkSp/c2yfIkJx/M7K8q+8C1imKLvDoTGqWqsbQzRtzO+7wJSL6i8d5glcekC573DLTGt
# data anm2DPfuBwUxSeq8he6AIqAppsK/11+mrysVFbKU5d/53+sgO2xmAxsKGtJQZiiWSIc5dgb5Rgb1
# data 5BRrdta9kW4mXlOFPrSyhMYMu/BgRneTALxq/Ab3Dsgj5pCtOZN8MuDohRf+8sIEU0qEtyNsVUtE
# data Gc5vr9Cxsr4XDXKFsxz3Un7ncMwIow66QT4N2iF+JO9wP+GYIO+0POHAU6EdosPjP2/O5r0x7Y30
# data t6zsFq5NE/Gm9SGqysNW+9bDgb+UCtxVWeKIs3WIx+R4Ch31Ns1oEtcoYB30v3ZdKtkWQm0zcQ+e
# data YyXeZ5EBoTM8zGiO7vGVMMk0qqJD3AJh33bhnrIZqU3C09NITHFs4G6cRV4wDSTbty5TzQbQ8Tbw
# data edyGDlHdGLCJKwJ6DgYqeRx6rpotGpjM1Wa5GiHtRuc4OtSJOVqBa7xCDE2ibGwy9I8skMqbrmWk
# data Nlw2UL5wDS2JmUc1oztEl+dlG9RvHkn4Vc51/LVJMyZNe8d6FnSlt6yqVsfrhfQxipy3peELX0kw
# data R79odbw6jr5V0Rd4YrJnXkUSfUpJYzikwV0jRfmWwVeGufz7KrelXheuQVybQa4mpkSBLRzp5AqZ
# data kdxGJr7QFVBsqiT6EXLLs3lT3DFUs7tDrG4gxs9dTBGTxOTluR+auoCSXDwlhG52D+bW5X5K9rkH
# data fH6v+PzWHVDMAJ1fFHpN1ewtiUEJrUPM9OAqd4f4WYN/tfEM0AUBPWZMX5aceIyQusU8WQNmBkBX
# data BtgD7gKzfRYhZ2b55wv6UdZeVL7yIE8/pgNpYjzOiF5YTYasSJeA12ta05dytczop6TR4YEHMa2v
# data G1Aee2XaK1NBPvH8i1tpPS9tmpgZg7Sl88TINDZTyU+UXHZct7sAuq4fy5qhaZ1t+wZolK19CvjR
# data DGecXIaP5HgXTDVByX5xo34/CGgsc8M9q7q2QGLMCyoCW3PffDo10oUn35jRxNTmSqeJJq8LQ7/Y
# data gGfxZ0ydRjEnWDfnGv7lnjqDxEydtjCW2/2OFfmkJpDdAFS38mw9iegQf2rgavuCTsQ/2wR5QFrC
# data s68T7hNjC9CS77KJMkBLmTFpVG4LA8mrc+MuzA75BMBvLgItQ/L+K+c16dqIadelMw6g5c8l6yAa
# data UAv8xjynghmtac21702Ndflv3mlzJZp8rkeoptWR3SEerce9340Cpo0t2S12dhLj75B61JVfBeC1
# data QAW7Ia0rSlq/uJmtmyWNGffGPllGipDb4crIJDGjLGIqu3eldby799Q1NEXea8PuBjrP7RCnN1QC
# data XQyIZMkhaPP2CJYkg5kJcHsmITlZPNkHZjNAPsBnABczeXJoBiG7Z/jn3CPpGvohlDu8IdPooCBd
# data 6Bl9Seq4qmQvQ85Ugr5tAH3bsKNDYzB4GZXKM0d1xKNSJQpYV231jtSHheE0HKR6reu++J8ulGCe
# data bLjwBmiRAQOE++K3XessUcLu1H6Xgjwqcl8sBh+B8MWNvi9+1qWmZBhw0gQ91crzBzgTcEmZfwda
# data c5vpPbd/fe3j8rP1jGHwJfTxIeSYpzX0afosDdyr2RPw1TOQA97KjJ2eGlETmE+MmnwYTYfgPVeo
# data 4WPM01ODzunp2XrN813iBYkY3ZBKsEyzmuH3rvZp0GjbBGzrPkJ6s+P56uZ89UIaNISvDcgXUlUd
# data wcEvXsqA0AHWwE1d4iHpYOoaq+/8NXda89ZXQJ8PXUKfo7X0ear6/Gw99xOE2ryQrrEKqRP9oZ4P
# data /KxLLJA0W8lwn+uaFF0N+unfjqWGuR4/GJgINT6YGcxvPZKaU2X1MjxJcAqqDm3OEHrNzTt3W1Mp
# data t5VJBMpeMQ7KVJKaX7XLsh7LpEVNs6iGK8bYamlAh8r6HOU2LaHfuJkhF91cEUnQVJEhqq0p1ibd
# data BzC+M0UPZQY5GUNEZmQR5xyUyejfAU39lETKWaC2Fld0ZjPQklzfdCr9pRykUt/gIDI0YMNj9HuJ
# data ZHaLAfcKlDumPnSE7E8sC/Gt0EynE6gF9DmuNlJiwojxLeizoZkPfZYIZR4k4c7HQdRgz0WJEMI5
# data HUPpDornunpJamuSfZrTHxpPTmkkpB6S4BUWUtVn2j3Be0N8xuC+oIFgSVUF8ynktVpPf4DfbwHU
# data IEd5u9RFxDjZdQVKge030RVl2+kJ5KMq9ja/vPzfpqWXiGEg/cvUbTGqonHQFszBlVYD9fed0roS
# data 45xrJjqSkhg8da3tJsaxwkjoYYyM892uip0Vw9P9NwO0i647RmeivAekXfz+zriKFDqPgmQe0yXe
# data gfHjLwLOaT0p09TgP9Jb+0d6b0B6F68G5I+HcQnGNYkk3BT+4x6g+GXz0Cfzqd9vJviteOB3mnTQ
# data 3fOdKn3hVoE89JIzyTZg0BzLnMkD6SfgapFdx0iVbtWmTDcDpV7rrplKyDGAAwArAKZO9Y8LH4E+
# data /fdyvB/nCwf2qJIRlyCP2nIVtLhOoyrjSz+GWhhPR8D4CXJnwVlJl3tfHNdtsmM5b5nChBft++O1
# data wh77gfhAAWRAbkHq4vMY0zwaItfATdCl60zTXCBbgpvv3EcSSWZGF9IE0MQFGFe15cQAduZb7hft
# data J+LrIab18beUmC6fGzaVG73SysRwG3CeZo9Ewj+SWH0hve5OoIudKZSF3q636+VdwE1Q96IQSvvR
# data fDydugfXdUgeyti/3a+rWBQV5GEhzvJzGUBlhXQItGP8nUr3S/YCU7mw177VtF9Jdeu53nKqp9y9
# data ZLPKHT5Vsz+gKBy4rRFC5d8J8hCOpQtSP5Lj4vLaRfUdrmgIxMoYuDyQ6+gm6D+4b/FyGiHfA4xJ
# data 8+tFPFD/ufJ2sfy2roLRz8YaWr2Mou4e4tupgb7QqXdOlm+O0HbWVDwijxam7snUryEM7eaoOeWG
# data C3fbx9HJwDO1VXoYi9vFnNs9c5QY42TZ7t3bxHhN+MHtn5faU35ffLE7BmK6L+7p5iG+nVHt4oA7
# data JZZ+rpKEHOT2l+JBl2P2xkJr6yB88W3et5sN8bB8HNQnL+2c2C1u7kY/rNxP28Xc23ibC6OPl3VA
# data pCee9qVry8PArfE27yEa//68Yd0x01R4ajwQT+DsYx0TyEaQ14oS6HmQqx6j2KcG3l4LdGaU5/wH
# data up6iwdB3u8R70kjKUYwF7zIr7LZVjJTXjLrFTdBHf3WNl926xJvAXy6DbsrJNAfjaCEPI2mehXfp
# data bO3il7dX03+759E77p3Rsjw9Bdthf+vgd9rFhiY9tEQIfEPID16hvC9KM4ImU5UvKjCurEs83ZWG
# data rdPathJ0ny7ed4zM3od3dhzpwnPIj8HXwS4z9IZrLn85TjbZoN2wdk6Aviy4cN9Dt8h0+2Wl793k
# data QVrryr2gpXPDPigP8ZlD/0r30d7FOFd8AmAfwJY6jqwHULmIPgDLlcyXZ08hn+2jw2Yyhnetap9G
# data 9a2UM+IY+A37V6x8Vr4Y/L8HQGLMlPeul7B9DDM1IPPgHvv4V9vFV6DNLgq8TxMwPGacXO94B9RZ
# data 16moUNP310Jj1a2Jr4aOa5fvITwplFm05yJnBoxaNvBdK3D1QVguNcRw2LXL0iaY7EXOWHmde5Os
# data dS/Ek6yga69STBK/TegjMZOIyQNUUozyCd7nuoeQn1Ll/pASTNenf1POAyfVAeW0i4ObAuiXB5Ps
# data eQdxHCjuzj5Y5sQd9d/QtTPWpr8D0vzG198EmfIJiR+0+iDWNyvPShD9ZKyhtbhjbm0Hnnt6z4Hf
# data FR0OPOOpMVN59NfcF1s6/rhr5YJ72YxsiPVNq+MvnBwniVvowlhxF32b67x7lXPpjKVyuhcfpBvn
# data RB/fNmK6J914ZipEyFJGg2Nge0R4VsHwBj2nrJOohQWK3R6w2yWQYctceOfPXBfW6NymnlmaHGe7
# data OKbJBWPan+ZpwvzzNAslPWEAa6mpo2npeG4aJHdJZW4XHY11ThzDrcrp78tdqA2/XobnFDLLVrhB
# data H5JLmTC6p5RuuZRL5FJmuh+Rb6ZqFxc24u7GMQqGO/7PC6NkrEsshzh/FHZVjJBnftpFCq6nhWEK
# data lgzYcSFBwcYB9rUQNyNeTlXV2vb6n2suXq65IW753JsQq9TLQFmDjyobpOB9ZTyiLFopU3aXn8MF
# data uX8E2nl+AEtywQwH89FMkHH7syTbCjjYhQKoAT4B/FwKIfHglgHfrwG8DPA8wDMA8wBmAxwCHbsB
# data /cF3LMCtFJk2p2jplplbpl4uf9dKgPPjXgLOu7yLG6i6ootlO7jFhTY+ngPKm4+U98H5eu7hqgFv
# data DdSaWms2pof4wjVYb72s46HEbaDxaaQAM2oHZtNN18ezkukq6yMUKUQHYxqJuyJ8MDXEpw2cBqms
# data tHLyXUGCgDe8LplwsPXEqh9qHFMZcNOUbjOstJK8JMjLD9AiVQJS+cJ7fo6zvnGs7p+WANcb8o1r
# data 7eK6xgArqRhLf5aySzLAPbZRTdOceD4u0ZTs3e8oBO0FT/vsdkyw47p/P2XdH/mCtvFR3QkLW3O4
# data 9p8WlWsk7avsOelL70axpuS7HzqeTv/SxwaxsRlyWmpor3eFoyCVqiVWO/DSXNC1mNqtkJsIiYme
# data PxDXC/RxbS6Wno8iMWpTr2ztNdwRESjvkVALlfaPJnBCb4mLvhG3TM7Bjx41/JZ6iO1R61vQG06x
# data ENOgg5YMKSachS9RmCCfxH60bOLUEbsnpq+Ub8u8cB93cYwqe0Spg+YG+bassrdlbrdbvp1xSFn9
# data K8F2kxPvuxoln/qLLgNpyxEVkzBVT19athLC7fTELUNu3y7O9Hhewfs4BoCGG1nVn2K7WT3YNrNa
# data Vr7G6IEW7p6WMke03/qnZd153AO+1f0YyJKY3hE5vYyyfulH+sv8wWO2BlinuHtLbLQj7mMoLxP9
# data cRxfxUrcRG7sWjdrnNQ2p+yqG997KAY6PHBBI9PrKPjWA7AAc5MJiUwnZKCFkL4Av00mxD4Z99hn
# data xvTMQqOsUWgRpMzVuFNg9NXT75KECa7R04kvKmDUg1lpTp7dJXHT5fp+BnVzV08M+anGq3ffZQbv
# data cMbNUsOYGJe+CkIFtGr+xtU+KYea6EqGUBY5FGPYYQl31Q5A6SM/NfjqDxCSmH6Vd0uhTSDYENMl
# data 4WfJFnNRso0ohJHZew3PCaD7z9KSERelJcxai65KN+CmgNIm2E9uF/sf/SM/asgPMV1zaelhdzD9
# data 1q0FaetfMKYM5VmycxIhXo4lr0zyy7U4vn9c3o8OpNekx6uP4VyWwL24uKK6XjMUUk2KLFyz6NQi
# data bnHK4h7tz1Uf2Jsz4U4HYiB6wyK/rWUZ7n6oduDp8As4BxizGFe5Y3A/wX8cO/6P7S+uC1KGco72
# data kgPDehxlM1DywTEk5vX901SeDwNxx+W+abj/kqv9KnWJHAb4Y+UR0PIv1PfZ3iLMo9s9QSyzsV1M
# data a2AK11g8Alf0FOU8QUCPF+s5Op+y+f1Bj7oucN44oOArl9ki3pcRyO8vBZkqx1kBMkEpAFsU7GO0
# data lT4mrACkgk8ATkk53xBvg4MtnOXVhQb7WO4YuJ4EOSK0I3hY2NlQnyZ0psQfK5VXrf1hkr3Xwf9J
# data KbJaF7tqWmQB5LxD26wZuTUjwoq3RT+TWZB5OXNA1vwsYjA894R79gA+flXLgrLXp6605ujmLFxs
# data esWFc62zy1Lslugs+JpRhqu8K+ArrWyOHW2sZYaleD4suWzxMiY2NouYLC52OF81JPO5zNFuzrbD
# data o2WIydm+2jer4bFeNXJtT2pJKlv7EjGNECILsVWr60PfYJekLFm75NSS3u4dSyNMk8TEMiaJGb4j
# data a1VLUNnsaSQWc/9FZuxzmG+oi1dP1bNv9IecF2ZdzpJu+eM5XR/5xvbnbjxneH7x87dvfW7RQC7u
# data 3nLVhwGFZLmIYcfiG7eSoVXVcqtGvR7hTrHjbvVlkP/a0mgoGZb2Smkx8Nfn4Oti6Q0blu1cKT+c
# data d2EKNzLnLHzdHVlUFMWYoly8qUVIxF23Hk5b9HSiqUnAkLj6OsLkFjA+s+mGbDcCWnyZdwmH4Z9Q
# data 9lRES+pM87DzwgU359MHnZIiy6Fcq8PO7lFa8COAftN0sXKrJZ2S+OooaCF1fKEQkWa3aqy902W5
# data pI4YNwiLoQ0+ERgDO3xxlqbqucwc6F97IlhS6NLIb+ZtEVlS/h+N/F7khV4sWfeThswEwPdCw8Hs
# data /Rf/2NmH5pb330qGz74ykHLLeJpDK3EtKx5nm1OWVVqGugyDcDfAHIkfftTSX8ARNfDur7rwJB7q
# data QLOUGCcKgR1s7M0M3WasrxLdzKwvMlIy12ZOW0T04fKIi6seuLJ8VWh1r13GmH6+yiTxG7FdNRsD
# data NnIebnTgRs0eXcGm0eoNG6EO/g6w44XF/dk8fq/qs7AfusVH24nxFyHziZ/dGQNRIuw2+2O+Ws8s
# data R+kkQOCMf3PpDCSW6whMGZD1jRvXAma48A4m4t3o4IxeYYcnIOiojG91HPUFhiV7P1x9XXqcn03x
# data Vlm7dRxwzXtip3wWf+ZqPjHZO2W1DtpdY+pToyvaYok8d11KiAwa8qY11NrfqqpVdRDzJ5YSn5kE
# data uGDMnbDDZ2YD4+9ewtydltaTf7rlNcmYHJD7MuuIAct7WtI6djy36IUdL2S7OeOXSp6CIE+r5d3T
# data m4W70BMrdeeeXhL/uQCj6PCs+DzZXB7/D2GB3WZaLzCJHwmnJY3jA/eVKN60TrgulZzqtAZ4tKHR
# data ILksNuEucKRqe9kWoMNQHxOKvfbVsoFKP35Ztke7F8qYxFUtS8pOS7wjE/KzquWZsstRKuAI88vO
# data p11I76mT1+6wiZoqYtRUnZayHdPcP0EPaNddeXopxJEKXAFTm1wGmmeiTtAVbozSxEfW6Ao/s0Sc
# data +1da0BC7VW0Nl+uLM5RbcJ+IXF+m7T4zExgn11fSaSnHPMh9dNpsejT9LesgSHUcvSeOkduiwIFt
# data QaEtNkdpEvvWbLH0hZY4c3KWNyi0E3qili2G2EM7SNKm1B1ya/T2t0ZP7OZd6UGxpyUHQTnjnhgk
# data 3w9ZX6pJjJLbdRXE5vgjNlJsZUFixxi5CDlGLhhjjNrmMwcEDr97SZX4NIyip6V15m9vEVO7q80N
# data 9amHeuaWQc0dL8XWWgJfR0oX2JGnHCqdSvnEAYKflqbKafY5ty4NUgzSFWHt6CD/QR1sklw77ANq
# data 6sn/yN9ewJaNdPtrar2ZhVb7sPT1tMDY1x+0UYl8c967paelFY6Vt7LTZ1N/aTfJ9q+V8ok7BazB
# data te4X0+Nll/dv+1eeCtzE8Lkc940Xnr511KcOmyQsSptNF/3R/nIcGaVcIkjRUPJcc/qtBWmYM12B
# data zmC3MlkkxpK1JutkVtCe9zKZId9mVks5j3HemHv+le6gginNf2W/bR7VewNIqIwB14AxlqG3ggtS
# data modZTraZF22wNAvHJbN+ZPxt4bYbTwg8KqSkBcSmPMjFMDkXIaWbpE1m5NGaUl2RNg/zHZoXlheS
# data x/s2cWxe+N6z9UFzI+o5ErQX+Qhyj0GSpmKdtIlgvTXtx74/CbQt7HerWm7uT4CyJjxIpbMJpcyF
# data ZTU38STBTWEouA594NoIridc3980pGO6/joGyjLfE2vlcHdLj90kVeU/aoh3AiHvgzkUoPkHDSkG
# data cI0nZA2YcwGGAowEvP17Dbn1CCH7wBwHIH2nIS8DLo0jpAGgGPA6MMf7WNIXvt+A7/IzGmIGcyOY
# data 7WMJ2TTWL0tx9o/Lieldl5pao/tRZgjRq2tXgdY/yLTiUiTQ1FvOQFObELQ3MJHzvMe96OIlRsuM
# data TpEGT4+U752+I5A4bVWAIdCw2bJASE8PjjXLlBIPNT8H9Jd74sWmPsaZQkq62hdM0MV4O8hIheR0
# data Lh8x3Hc/SXg0XS1jvZt4Wl0ZUBRl31t5TQrPxXnotQevSZEO1K4WHEyD+EqbSoxDa5Lhaw98xdSw
# data BcH2u84ZbeZnqpv/Gjq97ez0H9t+nE5isa8E1u7rIOUHPK6wkBrsJ72An73khK/gUg9HKqFVsQ81
# data XsL9436ZEO+a/jfI2oWWlktqXyCDPGViUzoNAB0BuEsT3t5wDL5GNgUm/i5o8vEm5+uugNZDry3z
# data ksn3xXdAb/vFFbjZCOHmNzGg55ns5gmXD6jif6z5N0jC38OYa4S6HwAwHWCm0g7E8MGs/a2L3/lQ
# data nptdBRop7pAa54T2OWiheEv0fXFW17yD707D+00l56LSDuuTEleCdzVflogea/rLxqAYDnTFDue2
# data hL6ue6K+Sb6hmZIELUhUgfJdd0RrpilOtoM/sFYi1d3i/S6zkyRcEXCWbDHOXP2DGXXBTRLaXDjP
# data fU9c04i3rEMrAz+tcPT3MjDuHHA8K9+x98y0rIF2K2n9OvstaLvopiUGHZ0/lRjmpxdQvP2IL+c+
# data 3UjVNI8+BDTBbiQbztbzdhx7a6pw3ifs2rMUTVUt3qAQ0Pr1386kvuHC/apdYlQXrimcSX3FxYzG
# data WzP2WZhrztTaK9fquSevQcxIEyTxVVeNrKl9bX80nTaHLKpu7s9yeBNUR6A0Ydqb1rP1XMVb1t2t
# data X9vzrT23b6k+D/R1j3mSFlFmA9kYXTuCjgu6J25vZIognpXTowP2azxBzId0Ng3q4EdhO6obZ9MY
# data irRH4AvXOplH74ntHlKEMTPDuI6Af165CjmrUG1li5na++LM+3pKYvCWp0up/LVK3+IwvHep+Vq/
# data aR3zdLZ74mlPSvQ8y7zJVjfBVF/FWxuZjkDzBhpEH4N0fvSsdeNdb3PL9PQJN1v8i1udwMp3aNMs
# data jlRncuTZu93du8HMBxgMMDDTf88a7g064wyhjL3CGWf/ylk2HW/ivyc+48lx7p8WQ3FH2uA/7Vi6
# data J2Z4/Dt/so9raPbxL6abqT+E1WN37lBCxD3QJhtdGGaMB/XC393FD3wPA98Fiu9hD3z/LPvWy77P
# data ujc+8N0XfOcqvsc88H1C9q2RfX/t/vCBbwK+31d8T3rge5fsu1nWULe6Vz3wXddgd76j+J76wHeu
# data 7Puy7DvH/Ua6n0uda8hxrpi+QtGZ56zgFd+TWt4sQ/8nG/Akerb7rw9iP9rgcL6oxP7Mn/xnyf73
# data yP7nuRcr8W9vSHZmpaO+m538ppVptb3aKd6qeFpx3QSuC/7kuhxcf6mYp7iuA9e5f3J9C1zPVMxW
# data XN8A14w/ub6X1SlWVMxQXJ8H12l/cv0QXPdUTFFc54Fr6p9c/wGuRRUWxTUNXJP/5LoJXNdXTFRc
# data xzcgNxivYCMb8DT1WAVLgJCj/xSyAEIuqxipuEbLIYcrWF/wm/gnv1vB71MV8X+y2Qk2GRVdSUDU
# data AaCPgPmTmiWlYJaAmQPma2AuAtMK5kQw+4KJ74k1qFiiAfP2SEKOwPe3YL4PZjmYNjALwZwK5jow
# data E8B8BcxQMOeB6eVZYgHzHJgJYA4F0APkAx4EJg/wMnzP51llzaekHPQZl8o+5GCIPZSGHOwUR0jh
# data lbi3fKmkouWV+HqKXi5zcT2uYV6XykF7KO/rp7mflvj7YpwTOfhH9XJfHGKkenmt57q0Hvyu9/tt
# data fvxxv9/HZL8rZL91bhXt8R1CfwOtMRNCZCohtEt66N/rwjB4+r/N9RP4sip5whsADgt4D5Yfn1qP
# data r3SA1vIAxzdL9Apmqc8GTKdgE+vHAaZVsFH15GDPfVjAD+rP4B3sffzYwHozuHlTAfr4y33zQc5y
# data 5JyFyjlbDTlzgS+X31fz1SV/9LDXy9Bfex32sL+68aUVf9zeOv/rJDsVvK4uA1Iu7oN0xrQ2Zsl1
# data M7lTjD+Cb634/VysM4Mfh99P87FXGyG+FYrbGdntZb9bWwLzX6xTxe2o7DZPcXubcYHbdMVtXx2e
# data ILwuJSv4TvmmgevSKAUvlsMmKPkKzcJTE3rF7RMlbKSCvy/71SrppPUqduN7LH43u+wXd8y8062i
# data torrUmOk3+XlOhuEqo30pzAwC2uzxo+17ey1ErAfFZ9zIY56SK9awWfK6R1R/Opilrjxpi2/W7KS
# data txIFHyf7zVf8WmNmgt/1ilu84teh4LGyX7vid0XMOPD7suIWqfjNVHCtv26V3MdnxWLdym6S2HVH
# data qVsFb7tTjW9IyX4l0StrZ8+VXpeMis0t2WYh2EQraV+Iab91XQpXwuN9///F22UV/Kc7uG7Wle7H
# data zgD2H6FTwaoBOyPcU7CjgH0jiAp2ALCjQouC7buDr900K9hOwPYJdxRsyx2jsyndX7axWYdueRT7
# data jfIN9/UK9hFgHuGWgq2DML/7w7QdGVF46zfF3i6HqVWwbDnMNQV7EcJcUcJ0jnDcuqTYPyOH+UXB
# data 5sphLihYBoQ5p+QtNev5Wy7F3iqH+UnBJsphflAw1LN/F75TsGF3cDX6WwUzyrV5WsH0EPtJJUen
# data J4+9Va3YR8qxH1ewUPBVqfjSPjb4VoViz8q+/qlg7bcxD4cUDG9+/104oGCN8op4mYLdup18cH+6
# data nxpqZS3w8f17FLxGxqfv36XgLhm37t+p4GdkfOL+bQpefVuFWu+QpJtblNi/lt8AnOMqSg+M/YMS
# data nhYCR02I4kxPXvssfZeP0yRTLrYnZ7qqI9SaWtXSe/9uD6854lsVNknU7n+JWkCy1FFJvHBb43Pg
# data erwGV4JwRckxURLXyLfhS/twBUgS35bz5d23Sl796MHr972t5PNlGa/d96aCL1Hy/cvvbyj5ni/n
# data e4cQI8f3uOL+79+P0HL3K8qNOJI4HcpSKKhH5YOuUpxIyBscjLdgTgXTayJEB2YzmKBTk/UA6wDe
# data B8gB+Eix+wTgXZYlkWDOA/PWcEIs8D0eIBLwgWDiInIQmBfAbAP3I2D+BuZlgIsAbwN+EsyjABnw
# data /SWYmwAGwLcW4DX4fnE4vk/LkrlgzhyOb4qyZDyYI4fju6UsiUX/w/FtVJaowewaRkiNEWQJI77n
# data CrIB4CcAjgAExROyE8wtAPkAGwFc4M/RzZAV8P0KgA1gOuDzwJyN3wA6wCeCOQbAPAzf32WIHswB
# data AJEAoQAaADXA++DWBnXZGIfvFDPkKpgXAY6B3dcA5QD7/n9gj2LuBBgMkAwwEaArAeJKUHTIobjv
# data Yd3TI+gH5Xk0pHX3ys2xA8tCfPsC2dyE3VzedxLJlMRRt0fQzbFP7P5exobdvi5lJwBoR9Bdvmh1
# data iLwCabcmUdb7oaSvQDppa9IaA1yoqSVDrOuelvcr/KOfFD3RYrorLLfPNXmFzdIz8spIqAv6U9Mu
# data 3wCWseEOHlwJMDhHSBFmXcC1n0Xg6ZqEXT4tD7xXm6ykZaB48+xsCV8h+wG4sjeKzUc61Mo3/30C
# data UlCtYsPKNu+tTnSa7FGgvXSKb3Y76FhJm5DaPGNxoYV4xTWM4UnAA/KmtbmX/9RcOQdtr65Bu/Rm
# data d8pPzYfnMKDd8xuI9/4a/7xSYB7uP3/ZJftpq4dQB1Mw1EU5VFrbzcU/NW+V49km3was+T8+xXUw
# data Nil5LMdz2l7c6TKrISNcU0X0OCP5+Nrr0mDFR4m8+v1kGYz3Uf4e91mjDSUpBcttRGmJKFhOo4SS
# data 1AA/tqYRR75GBVvZmAPY7wq2ohElnxoFe7lRJ7/Ck+wN/eC6dGZlsuG6dDqexKyCOsc9aOMo483v
# data 9r8v1KsM5dXK+9el3fEcDc37ci9fEE35vHF0VkvycmwlA/he3a2WfbeXovQR3q4H2qhrDKC9cyXx
# data +8bw3JDmzw3EBr+z3f1xNXfrn1ZzQ1oPLmYL4oHXBeXdF71dyNculoa05U8hg2e1rHothoa0FRPA
# data ubNSflpIHnDtxgf2yROBUmsaoYbiAYJmtTgW+yknpAhvQRzdrXGGFEVnX5da+rPyLj4J75wDSjGu
# data gdrp76+P32WbQWuIQfVpr7yQoig7mYBzmUf8+/wNWFPfrQ0tnNWycvl16VB/vGcUz5+Gb5TEEx6Q
# data L/sHUH/7VXuwRV9fE17Ys36Jr5MtK8VXJYOAEhz9/fx5p/IGIFnHUFWhFH1fNN4vwp2VYCetxfS8
# data 7/P5sfQROgdqf7DEFeM7CpLIN6IvPT1mNlUUyjsxGW/Q6vMg1xvjFsi3ksLY3Ig7XsaATKN7E6D/
# data KmtA27wnQWZW1m8ntcSVYlwvyvvsr0uddgbCS8Zkw//T/l2MfCI6AvzyGzrFo51Y+pTm/JHVzX1Z
# data roN07G0dnnJmQp5lUhtT+uVe0GWMQBcF44A28D2E5OV+ylgh70nx7ke64O9hulc9qlysN1VBAFKE
# data AakiU4dUkW958gFVAN+xA2UsAalQhyU49KS/9dTyyvqZ/f6ytApICUAX0UgL6g2SeA7aY6IRQIMU
# data pC74gyImQG4Su9QFxPkI0INe52+xWw3YYr1X45zK5v3+N9UK9vP5cZAWvvc3qWXjfqidfrzs+0wD
# data T7Oxl/X7d7S/JU80mJ0fWPhzXNTVgSUJyc2b3r9Wz/O8NQbKW9oB/aqfQ/a3p8H/ykH7Oo1PzeZZ
# data cqqiaUkq3spiTf1/7/bY6dEElAw3VpU8XJJKvEvfXxltsTK1zCQVrhv8hfNWcw6T6JpMx9M0yOPp
# data BmIIlALMOB/6VgXewH16nckeAbJ/xpPvWEFOftgEdJFGkTLGQN0kP7wNejueL8e2tlvnQK1svx/u
# data 9O/GxFMeI6RCZY9v4TqkO+BFT2LNf9uQjrvkyDtI5w34BtUxAlJvA9bVaSnTKYnj5HcMi9YxBq4Y
# data uCcB7jwU57oOLT9d/xSzEnJzQW23Mt7C+/qKC5JtBDFVtX1VyhUSw0nAdtx6EkaA9LacpO+Af0K/
# data aZmLrZwwEzjpd80V2JNaZuz37/3YuX/KzbHge1rzpgi0f2h/P0k9Eefxdfv5PHxNJ/bmDvneUdV+
# data /qYcL8TwQ5s7CX3HKPEem3OmLVeOV6fEa9/fW4n3H7J95z5/vChptf7OF+AOzQUyRbeWPiLv13xc
# data 5leOfY23sO4/ec+IPasBKGQ0iTkr6R1vWXfTH2kIvUi5VtviiFxV3tn64K9VW0bZwjaRhBTXDdpM
# data Iz/F+s1oiCiMoWss2z2EN1/SeHgVxvVZfa/ctMqdPi6QTQi5BNpVH40nkNPJ8mMf4IXf1/cpwlrX
# data foA39ehNEUIqvUSvQcqxVLvF1P+alFCO+xFi10APC3lsoB6o/R+rg2iLe67EzyIJ3wiRm69C7lRF
# data zGhVIuczcqq8MoiDGDCOX+k1yG0z7ZWn+vS1mzKHgrrYtS+w6HLApNZf9237HXVRf0+y1GNPClyj
# data ym8Xj3enNZcsqm5m2KltZ5bjWl8EDS8stHS31e9F3jgIeONgqOFJ4q97UfdUyTHo5DsUnO+j9unv
# data b+GyDb7ZWx6JuKZek4s2v67WFKHeyYEs/aY1GeqpvS5A7l9XVxODNu9IKn9ul0fDlsQn390Mod+O
# data fMD95dfmvl3do20CB6jzv/0ZnMcWo5bpt71ch+u4obl+7IIcCl8f7dEzv1dCheXxxT0vhErikTrU
# data NB3Uj5XXBRRF5KIcEa28OHEARh1tZJBctu1ynL++h9w6Qn4Tb/oafAMvuMj/Mp+/tpO9/1mnypfE
# data 5PqUgVtNk9rS96oK8EbbC/fCK7HPT3MiFxhZ3/NO532Ra99dATyIuS+evOeo4LcmxowDH0Pr/ffc
# data xO3FEQfvUb5zD9P/SabY3vUsxRcHB+xlRsbJfCW/DtNf4JwH36ziGgyuT9EMsPmoDveVRXf1cIov
# data 3+sZoQ7U+bmEJJbW9fCI3XWBsrSx8z2sBU5QF53ysSBb9SqKcAYWcUmBeVwxiQnPPz5V5hVSJhOY
# data v9J6WlrCVKSdlmy9kGc45Jea6vf38I2/7/vtZkgxpnioLrwoVhfS9vnk8xKpBpMDSg8rfLBvsme/
# data 2KB916XiNbvSJaumbZMdx8N5ynjYe984KoqX7+D8UbeYf3RrHGn+yPHO3jiQSYI3aqCX9a7TFBBD
# data cKGq+OPHwwp65qdWuvh8UTyBZ9hdmiJVXrf4a2UPrznT5l6MHITs9fOa8jk/tBUb0Ebc48+PZS++
# data /OVv5cXCmhlOyhe/AzT6ha9cs+4vkphWN4w+rAuqVRUaQQ64L/aTX0NOWkNhVODew5NNyHlF8d07
# data 2LJ3XdiOw+pUhUN0MRTvdO7GXcCuiXSfJfJSPMjbm0AaLVvdB3eWTtDDCOK/WeoLi8oV82D00dIl
# data UYsGDo//sSaOxkJLz4T4N90hhiCJN3eLxypVn3aLyypVxWEFPbNvxPv0mhCohfFy7b3lBspjn8L7
# data 0+W3znZAGb0V4UXT2zIt1c0qdkfrqaQSWWa4+RXKRH3Xaj7vf4sxBOcl39J+Hn9rDOiOhddZcg70
# data rWFgglRKjgKsHEJI9WDQG+H72MOgK4K5EICCDpZs9OMnrrGkFPxMj8N3QwlpuQq6owH0KvheCH4W
# data xhLyMuC5MYQYRYacGwRhrkAYsB8DcT7fxpDcoaDjwfdvl1myEr5tANvB/0gwn4c8vAFhtoD54yWW
# data ZIPZAjrqfPjec5chSyBufiDogrH+tOoAogGXHgJ9E9w2AqwHWANgjyLkNYBogG9BRxv6M0t0MGLO
# data 14Nue4chRUq/ClmrKVgArTkexmWP3P7X12gL8f251K/4ot4FT+m4Wp2dGak3skIE3WCRauYDzUZs
# data CMrrEJ+U/Z9aMw/aMPZOUFFEAUu/G5BjqWp5+CvdwgKdHton9isdnQ9xT5ZfN4v6au9vwCt1yJ9E
# data cbZ8D1/fdcifrks2HS/bUnkmYS/IRAsVm0dlm+1gM12xGSXbFIBNshJXgmyTCzZmxSZWtvkAbAYr
# data NgP8ew7AJlKJJ1y2eR1sNIqNRrZ5eT/ySHwbmCRManlhfw+nHCfzzxduXpeu9vP79zah/5kQw4/9
# data /Knckm1S91+rDzUQ5daufIqx/QV87VN8XZB9jQSbYsXme9kmDmxyFZuTTeU+ovHvLx94kzGE5d37
# data fQidcyvRsAfy0y1mVUKtgQzWLU6sfDsmGVphifxe4aqWrj0GGV+o4G17usV7R0FmVXK9SU5rIYyM
# data 5il8Pq4uieJHst1s+Z1Bv681sk062IQrNnbZJhlseMUmW7YZCzYtff02z8s2w4C3ZUCsmTL28N4Y
# data GZvX5N/D0S0OquQ3/3YT3xzEkUwUH5f3I9TvxnMw/+nIBB10n+JCZZeru2E0VmwelW3Og02uYjNK
# data tvkebNYpNgmyzTdgs0KxiZVtjoCNra9RtukNNtNcQGeKj96yj13gY7pio5FttoBNsmJDZJtPwcas
# data xHJbvje/FDTqwYqf2/KN9mt3d4k7qvyU82jLFnDXzFUV4r4+2+I8y7stn5ap2tJeT6B8rSj+iHuc
# data W9aX4ZtSfD5qHX1qgcb6+FM4Aa57BVyZ8ONfN+I82nG3CPo+hssuewLChcjhNJsZWcfsFn88oip8
# data Cnp2p/gsSJAvCvzmBRT1Pazhtm5izMK58j5crD/OXChXtoArEX58XSNSzguuDyzPXeKS+Np8ieiZ
# data JH08K+TTrRaxBvu8sQkkIE5F8y0nWoaVpYKUNJ/GQezTus0VXeKQKv+9Y1OEh6iJlkGY3SDp6yDF
# data ZDmFuU2aCg1IV1AvfdSK3fSmctB9OiP9mKUR331X0Z4Q2O7vttwrJYmPtrSVllnebbtb6q/fVS1b
# data d3eLnx/p9SmOH7OOkIe7xa0Vj8h3N4p4GgE0GBxfNlfwRVvcuyE3FZdE8WhjvJ2zMaP9t57cvVDm
# data vi7lRHKxfjpWNyF3G7Ma1xBCmouM/jxIHo5qcvUVNb9D6RKxPvrTlFSp5rr0+CgtDf18G8iEb1m1
# data G7m2luXBecQwiAYX4U0TfFRwnoaGbRDF9Y0sNQzQ5ocVrLEEnNPRsDxR1DWGyTI2t5offksghtCt
# data mjx8wfz8UeQ3Pe341n2OeiugxPqggz1cu10M70ZqGyJzrFUtA/aGFiVVFihUt7hUXZTSoOEMKata
# data 0vaCZnGih5OVOmBMLHzRqcpn87CmLQO3xj/aNq2UlWMZCqNq59FQ+bWKyaXXp7HFb1mD8vS0P0oD
# data oB/bXFfS/bRuByzLJaeiwpfiLAK2zsOlmIMrFXirAsYxqLR3cUkCaJyDScKjLbpSsH/ar2cyAjOx
# data xc0X+FvqE4+/pbQy972zp+dO3XYXjkjuPXrw0+hRybJi7R59DOINsr5+aQ++OIg85mUPvoKmKRgP
# data 9TMH6ufrbpL4TyGgaIFcKx1Ov0R5VggqYEGq0EHof7u6xJ+OY+7HCiBdhHeJGfcyDqqL5kDNFQr+
# data ujwshBXNcQYUpVRsSWdl+mgHXfQTCOk8XqjY4H6ANWCz+7h/9BhfpoIUNnlQrl7V9vaeLrHoeEiB
# data Kr9L1MNo+JPQJeYd/yOfi7qr3drPNZ93izUV0VRT9DDQGZeEVPBdxdp0P00ekc8c9NsTUWRwImXk
# data 025Rd/RtxRV3ANwVVirYdnluIW3f3xS8sAFXLHAsmf97zwjyxFG+IDO6d5GqsL+1U+zXibEbIZ9T
# data jrPye7HPHuWLZtLeBapCHUUf6k7kdeP2d4nuE9BXnB3WLrH5xFTaoxFqt6A22A0ZXZCuklPNlHM8
# data 5atucVzlk0pO5sp29Ct84R5vOw3eKIobG4IL0+QdOYES68DaBW2DzXeCLDmRGac3hQqsxPy9zf2/
# data o+qqlif2dYu1ldNoPmWSkEvhvVVnUie1jP4KR8CLDZOpJRppa2ZDt2iq2A3y0pd9CSkGeBFgFMBI
# data gLfBfhGYCwE0AOdApjoGcBKgGuA3kKMGRBMSCRAOoAbgAeZG+fF3I0BWg+8GgFqAiwAtfQg5DeZR
# data gGr4fqU/IUvgu7OeIY8DPh2grjchVwHiR+LZI0IyARYCXOwFYQF0dQxZh350IBsCvgTgRBghKwBe
# data AZgJcBHcNBBXSyQha20fW/yvNnyDb9m97ap/yID31Ws7mKTZzv60Uzxx/8ZS3Au5PZOzEv2NrPDj
# data rvqo3o5XusSoTp97jQ19r3EmL82oqLXlWAIunasnXP6UbmN+VfUBUhN+nDEQ/WIIxdp62zIWhvvP
# data Z07m6fu2NeWDkAqqf3KmLCWm2YJq6eFWMmnm5Zeiuay/Os22CHq2nrwdBGPE17byKbj3zkhZeffA
# data 6qw7bt52Qcp5LCxxzFXd0JeiT0s5IyCX4/CEhbpD5VV3cCnEFx6qt1bXs715TygbkHVS4h0nJY3j
# data FJiXrqg7tClGOn8pidfiO7RVT2dpO9SLb8zjOtTPz/LquN1VY/rjiZrdVa9n3szwp8sYFmdBKqOP
# data uvGGM/NhzkwG4674WQ38QNyzt8OXpbI0hPJ4J2XopR2+sfwO35OsKtEKdjt8k7n8KnRlLqlMfM26
# data 1F8Fotdmmo/jHl7zcby7iad9aLXNsHSO06GLOHehXmXOn2KvuGF7CGr+Zua44ztsUQPyLOpLi206
# data lEbr0cWHe1vN45RzrxssPP2gfMi5j2lfGuLjAgxLY21znOfrCehAudAqy+Udw/5VkQhbhBRs1tGF
# data xr9LnLm3i4n1n/Ot7MaVyxp8Kyj4mdRrNYttEc7fbCSm4HGi/9Ud7GM0NPXKJYyZmGa4MO7JctxC
# data zakDC+V748a4hptGuRZNuHwgIv7bmgjT6Rp2+2zJYB5gDZ9CqgYxhKzq7u7uAcP/4P8LEf/j/hjx
# data 42Fgvxy+Qwz+nGMpusWFkPttro/dpw5sdGMJNeZDkGdVoDN19bkQnyYo2MdqnqDBPnWwYelkimWY
# data LJcBSzCpLbvs1AHc4Yd3t9WkNgkZlAG+o+n238UZs5Qp2tE6z7L64K9LXz14oJUsS5BvwiIPzpmu
# data aplVtsp0+UBxFTPk75JWH1/D742nHGg1ojiuLp4ycg0HyfGNL/uBTnMHGra6gwyblbxWuzWGz91a
# data w6dujP3RquOxVTF3DD+f4zA289+lkPC/S6H6C268zenU3Q96WbwO9iD4DDiX5Z3EsOArRA8+w0+5
# data 8baoU3cDzAdbHZMmex0M3p9Ry10+X6Ql3klksTeM4+U4M72rOIgT4g2DkCHmL/F+i8nMw1abg0bX
# data 1oCPHRYTSD/j62qkSLPKllJxEXp4DPX3cZUnWcVcOiNFZptyivh+P9dIfDIz6gz81kiaTDLsv0KN
# data RDJesu2wBEIcujqTTWWLelrlSVGhf/cF7FV4TiOM8tRVz0Sske8W2ug4ZSuwJJ/DuvrpfqxxgnCh
# data npkzq61rzH/aKp9nRj+XGQe8fJzrN9sGS+K5RUvXVPa0oKmm+kCsMck1yBhzCcIYFhpZH8NkZboF
# data YprgugGx9jnHjtTTRZnd4rb7rxtHuUp8CznirWKvHNCZDDW0nbsbG69VbkjqcGJvkfv+B9j3RbfB
# data Nh/SvHsuyjZvYazxB2GxLZ6Sz7mYp6P19DmIc8N9v+/YeMY13Hgd8x3xFYRaYPvGDd/bg3w81w69
# data Kc8i1LSJuXdwBFtNcRennl6SSEm3OPc+J1PgeCnCfIU/8fMFiS854uPDGgUIy+ywZWWudsfaZtuu
# data uTmI9SX//RiTB0F/X1POU7IBx9UU22Q6P9qSOQDv1b6vGph9BWsyohtzQ0xWuR5SzzNjgmvxK+vc
# data NMj9Ysi97v4HlpmuBOM8Af13dB3xMWHhrpHyPlLifUwC/UeO6XaXP6brApbsmjtOpuoooOoJsvt/
# data ZfeXnBj7yAex13eON5rkmH/quiDXyR35t8BSIbf0pc4jlkNYYwZm5KLM5c6spRsq/muLozrg/raK
# data Ht6P7sTkhZR1MUyHKmlAls/dw5cb3cnxmTXew3jWcG15JMRZ0PWznNO/uDyQzqxzeGL/i85Yo9X1
# data lpGvYh5+xzDWtcAYXbXM9gjVCcNrPTYjLbBEnesWN3YS73WOpwlGXdXTJr2rTTx6G+95XCrf9FjE
# data B15gRizN3Av843fBBKGwHDfO/8PykCuYgowWY6Tks27xw068GdEEpaxyL4Xysg8/bYiVb7EgILnF
# data dqMrYvJ9Aclv3kJ6uylz9Owp3sP+27G1wEvIkA/LcdY61cuo3qnkKd4uEUdntZx5rU3cfjse7/VI
# data xXsHz9ZzT5ytVz0R8Cmz30hP15MXTkvre3WLy6Ft4IvpdQVrILSLLaq0BAsXpPUj5DPE1hIbM85/
# data 8igQcuR/N4lAP0qB8plda23LD560mQ9rKd7HSuI/LPffbjfIxeyHFBlM2UiZjexGSDs2YGO3OAHS
# data C7+iLlpegeldvK8umlbBFu2wqIWA/D9S8o99PSbeo6h3YplITJs46gTiOKeN/GFB4JwGYfk4vF9x
# data dQDdQLFmclLN13RD1R0M87GNMcULM5aSRPXlobV8h3rJROtzNpKov6KCMR3kgZUTrAttJEF3ZXfq
# data nWuX8Q5uk0dIo23if5su13MRCwbkW24ILB1n01jTwdYGutwVAe9p934AORvl/8o+nFMeulm7JcRJ
# data Bidk1jmttqtOkgj1MayfC2/V32BZL9+YF15ztp5Xh+SfrVdzNko2QdtYuU3d4vBOXQVXZMrUlGf3
# data 1HCV+XAkhTI2f1g+O3B2g/DaICxhzAZL1GW8bQl3w2PbR7qwlRjmIxsXHyqQXBsV6rne3KcQcwqk
# data BS2ufqJb7O7oqcl2d7dYWpkN8sRDNKccx8RD7evuLgjUbpnT4Fo+CNo9Z0Q+poF3HSX674Xzp0GS
# data 18hpuCB+zDuXB2nMhTSSII2kbvFsxx+59x4OoANpHsSf0C3HNNyf2ycaXK8nCDoD10Gy19p401CM
# data bdTvAxYNfDReX/OIjS2LpeNAP2gTSxt5XxoX4uF4Xkpe2CbGNvE0KHYcjLnMp0My28RXGjmqt5kr
# data mMJYZ29774qkzIg/qLOqTVx4rE08AtB8LPQQObymnNszGzRnZmOb+EkjW/60xHu48uwpoYfM4Kba
# data LLeVcYCLhxb+rTFkKiPfPNsG2ixP7U71njiKIbMxTRoNfjob9TLPMSdjLEgHbW4dT0gQjOKcvk38
# data 6zFS1fP9+Z++78F3+OFNEMea8iC6WLYlm9rEqZAnlH81yYn1GsdxkNRZ8heQX5IBghUzXDGHKuZo
# data xeQUU62YkYoZqpghijlEMXsrplExWcXUKWagYgYpZs/fxOHP/fVRTD/rr9kT0DTYR46dgGbSIzL+
# data 6uvLViD+Mv6C+YLfvLmu6tb+9bLp3vsFIfBTV76DkFsbPnCXld4qOgB+6tZ+cuvTAvBTuhn+AT9e
# data Wb/14O8VueDmPlr24Lt+43Z37iHw9/9x9h7gdV11ou/aDIEUSCihhDQRSLBj7LiQRkLAjo3juMTY
# data jp3ixFGkY1uxLNkqtuU4w5HkIx313izJ6sXqsmT1MgSG+SDADe++4Q2PKe8S7XJmGDJzc0OAmTD3
# data 919rn2MnwPfe9z7paO+zy1r/9e9tb5V1uoNcZxdecJtauaa5TW/tvC4nd4xtXa+ec+PjxDkvMV74
# data vJ7Irb7EWHyf7vYW+2Sebm9+Xqk3gvkq0jihvItjjJ2rIg1Tyi7JVk7RgnIbFtTS/Ajfc9XSbIta
# data mspXXvkA95TzqVBHTxBvJccnyFoPJ6UF0vV2pd5JPXgwKSEpPlnOOXWtTkmLrLHeqZ1mW9riFoT1
# data 1q4eNduOEbbzNcBoD3UK7oaKnZpxfZmK9Ndz3Bvvlf2WMWcGhDiDHWaMxnlveJD1XezU2wP+gQP+
# data gTfnitUvg9V8apVTO6JxwzrswTola9HbOzP5APOLSclJ8vnqnenX3Jl4jV1VbVddMH+vkUPp1xzM
# data TE6+RsnJOxOZuzwcacxTKjnpREDW+Xh8lopPfjHzqKx5uNqpz+Gail6neWRprptj6RmZiUmpzLXq
# data 7vQ7M2VGfz/d7NsXwfvgRegwqeJfTEgMHDx0OOmlI8lHU1KPHU/j7hMnT2WdXr/h0Y2bvrn5sS2P
# data b922fccTO7+1a/eeJ/fue+rpZ1avWbvuK/fed/8DD65aKeNFBubcmibWOVxjQzblLs5qfGccDhwN
# data xHjKx3HRXGw/LXA06ZTAMzdt6DMf1tuE1BOBNFlbuEzz1NLMgF3Qw72zZ532EEeV8JwZw/Cd2U9I
# data SlSJmWnxGUmpKQLXsfi0DNnGrVp5QG9XCh8WqfTUlEPy/Y1gNvRYpZGSkJqocbtyzeo1sk2Mz5D/
# data kAGM6ZnJjJKRdDSQHEg5lHFYqaT0A8fSAieSAifhy/jk9IC+Pv2wXB9vUK8ARb0Yn5J4MilRbtHj
# data JzDR0WNfiV/1ldWr1io5nx54Mi1Zbw9kpmkefjE+4UjmsSf1F7NvzsR4ZsNe9ecp8+epeZlm4PkK
# data hpM5hdu0/ITLNW/bw1Veb9DokeFmLft2QQnbrvP6u9e16ExNCX8XIAUiV3l2mch+T4XTMMQ42eWR
# data BdE1hb1uATO4s/VOE3yxNN3q5A5zfqQiUoeOcUrbIw0XRKdU6u3SQjeHhI/qvOESLXP2YLfwf4lX
# data USf8Mer15Ml4ZXaI+e3pxaUp+M6ZGtbKy5xH9IzKE13Eofd85zys5B8y10fyK/zzwOvM9V9xvZ7H
# data C2ZraWaeYNCpgw+dS9leW7HWr87sOb0erW/RmZGOUg233i5NDUZ3lVc06tTmc+1Aj7tQKmscNzxf
# data P2tXwbxu+JLd0c/xqmZvJJd75zqds+gyJzekZ3cuzjpnRQ8VjtqLdXrtdtMM3C9jlxSg2kSPt5tr
# data Ryr01s0djNT16q053hR0s/s1HfUK7a55La9Od5NdUiP0qNTrimLEnguivhk/vy9yYYHtYjko4nh2
# data lzcjsE4yT5esqd1e7Nc2xWleEDw3mfnquiItF/TWrL2uS/MXB/V3tvr70kyxM9Bmh3JFP9TN2yWy
# data vrIRfc6bKNSy7432661TWKvti9lGV3bld0O72HeNgdh3f+Wx7+E8Z2BBvi9NzUba681Jp6wyassM
# data v8R4ie25s8otyLc7x821sj+y4N+XXe6g/n077NSElmaKlLEl8KdbOgLFtIyfEO2ATsk6FkiJ1yoS
# data nZ2alhXdrkyIF8WVkZSRHNB6qlC9Od+Ebsk4nIpitPOH7bJq5h4ds0fK7Kawitp1e3JccxH4Gm92
# data q0R2yjq89qLLsBhZvvx9+16ztrKRGJyzcxgcLQ/Yy3BjzDVQzly13VUmcmGugPu86XD0vkiwQFsp
# data 7hupAAVC14v2YLnRA9WzRp7DjW7jlB0a0zifa3Ux91w3Az9EtQjrjj+k0gPxaQmHhS5V3kKF8GJr
# data dFe5AwMK1Z6UDpLS0LGpGMKEw0bZR/2BOF8Rx74fzUxPSogD8wFRz5eP+0cuX3dCJSQaeyL6Vq5d
# data LXZhZUrm0RcDaStPxKclxadkpOtjCfEJhwMrk1NT0dPo/pQslZiamZWE9THblfHitaCyr/juW33D
# data gFfa+zvTr/3/7Bvoa1eu1Byy8nB8yukkDY9e5Mr49LSV8ckZgbSU+AzhnzPXfPRa7QOkw71YOz3O
# data tZqXtfSYcaNHL4+bnpqZkmjGDaQdCkS3K9MPZx48mCzf/b2VGfFJyfo6bc9XrtTIX5lmpo9+l614
# data LSvFLgv+Ltuk/z8WDbgTr8XGAxBjrX9yz2MHNj21c8uuTRtlEXecOHAiNRPqpN2h9h7Y+8STjz62
# data add78Ltqzdr/dxQLzGAzJTXtaHxy0ukAend8abbLLhed7u8vFGvfswv7V6m8BvFfB9GhxcrraGO/
# data iE+hkqu8hWkVySlUYvwitVX4urXo4GlkNxfbW7E0KzZyvtVsZ2v11u4O8yv2YYpf2Y5iE8a4TO+7
# data AyIb02N2fpvR72Jb2GoAZduFfXaHgka/T11wWtAb9mCnWyRjd45qnz5S3bA0j711ivvs3myxt6VO
# data c1cUIrmuyb0ww6oYcGlmSEWaK536Lu1HOqJ8lqZq3Rqt7ye0XfeGRuzFPJH383rrNC5gStnW99qd
# data YudnC/XWqS/VWyykXT7tLeaL3lps0r770lRwaapP7F6b01Qg30uc+mHBR45zHpvvli3YreNGJ1WP
# data Ls2dU9F9p0nsCApK29eluXGts5zJSWM3qqfduVqznRTbOF4trn5vjujp/BI7PKG3XofgDS2wNHXR
# data ze1ReptfKT7SxZhPWig2bDZX+6Q6xsJWyTGxVXo7fFYbD7en2wtVy3rz9L1e4Whkrsr4sYQPxrcN
# data FjhDl4CbBehteYneGnuoTSE8c0H2+87H7KQxfmIr5SBbZ3pB84VTNOcUlIAW71I7/kofelio0Tlu
# data bJ3QCy0Kkt3BAm2/a5vskVHNLcBXfJbrvcYiraNLJDRj7Am7fNitHhE8j7Z4EktGGohLJrVfvjTd
# data 4JZqe7iY7fYX2WVFRia032f8KmT00c0qPuGQemKnUps2avuv/cetO+WIUkeOpR6T7daV5sDj/vGX
# data /OPYO2e8yy09a09p+7Q0HXKJ14bEid21fuO+Ldt37pbjTz+xfvcTG7aoDdvWP7p155YdWzm2Yc9u
# data teVJtls2b1i/Y7N64oq4ET/HXoRpcGK0pcN/8ZrEr7zUp+G2Kwrdhnmx70UifshDmYi7lqdztdrv
# data 0f4Psm6XhL3iCRlzsBt3V9svZ6xXbGWlO1fF2Pm53tkcHWuyq30zry0oOLqIMyL8VW9ieXAm/p9c
# data tGHzdvXioaPKm7rg5kwL/+Q4ReIfh5qMvxka8CZFNkpqjN8SztN+nl1Sqhln65696kjGCT8uFosf
# data jZElsmbO83VLi4WEj0rT1O6q8RZDsp9T5Y73Ox1CS6+2cWm6yBvp1jFnoxbHKmXizklw4jSXeiUd
# data zqULmj/6vKIyZ2xS47ZVDwwOl2aqsfRCt9lZ9+yEyFCNJ7LllhaBfztf83J+p51PHNtqd+VrXhya
# data smVQ79IlzWvyfVJikXHjF0MQE4PkNZrvM+1ewUWJ24sRJberVp8VvFbYlcX8xehFjzr1rfboKHdo
# data ni/wSguQTKX9YuirXRfRdV5dGdTSHjbnZjvQO8bvdktr0X8A6i1OG34stkMjduNCpDGk/b6GErtz
# data yC6pcksb9b3hYCRX4oKZCqfpkvHT68rMWPj3bgP6xS66pP37SP2YHSrQ+Qcvdz6SL7rCae82uZeu
# data alxv4ZFW56LkOXImTaxQWEm4ILFGt96i32FZOT/gjIkunRzVx00s4Y7NimzFnz5tcgpm69WVeH34
# data bvZUbgT1XjssspOcqXMuL/pbu7LWrmmzS2WRu+7aoNLuelFtSE1Pl4DZK++1Q0XmvkjjrNa5mzZu
# data V4FE+LevT+vkSNeEF5Y4o6tSb9Pij6ld8lm/Ux1OOnZYpP2xpGOPyXbz+i0iI26R4KRtXue3nLEa
# data gjLmKljgFN/HF5jTLRAiRC4MOMFmu3rYzyt0jGnfGD2xOXBU06xIbHZnn9ZPF+whcOw2NtpD+TpG
# data 0/LiDJZrO2p31uo4ZVPKoeQkwvuAv90Tn5Usfvj6xID2zx/PTM8Qn29TYtzuw4EALik4S8tMSY3b
# data Hp8GwvibKhmJR1OTE48lx4ubr9Ynx6fE7YtPPhJIU4/iuyYnBeJ2ZupUgVp/Ik3cKbUvkJ6RnHRQ
# data +1DbklKOJKXE7YxPO6K2J+HtBpLjHo9POJLOwNviE7PiNscfEvzvSsIbTIlXG5KSZchNSRpiE5u2
# data S+zWVKS3Epv6u5JnMfYpfFFvudbrCImcNiwttAq/jMHU4LZqYmlK5wYxHuh/bMfSbHBpOmyXa/5G
# data B7ilBXb4nJ5vSsdxMECkvcIJ9ulMgIlR6wcdCQ+Q6c6luQmxs5eWppqNPXRK292+OtGtIdwDPCd/
# data comxBwSW1ja7cTAacYudLBA3SvSWe1HbZ8kJiJAX9xs9V2TnDUTySw1vRFqrTdzbPc2vwBDMdovm
# data xFcad1qRKW8E+LqMHuCve1HyqWe7vcWwUUgR4u5Q2OkYMvmSSK7onpI69IhernLKa51ZcJWWmnBE
# data 5t/lbyVAqhcZ7c2JnCuEPwJZqeJcv+hv3b5uzbT2eDXhtdjUCm9UZLu63Glq1jrVHkOPunWNS7Mj
# data OrcoeqG5EifUqQvZM4Kz2hGvo9PoraXFNqa0G0W3RYK56AtvqM0OV2qcNJ5njUtTsn6JvQuK3NJ+
# data t2JEmVyCzqngA0XyK+xRrZuaipCvqD2JZj+ieZDL+RLz/Yp8ir7+/d8vx+T+eH62VGg4YdfmGXtQ
# data iEiWaTva4ObX2D2LWv9lR5obvGJNt+q2pYVmLJfw1ESVzgdFMzVO/qQXBscPrDZ++oP+1pka1nGu
# data 9ts7YvD42aRovufyeiQ/1F2r9ZiO/dnyXbt2Ol/Q5l+IafCy2Xli9x6VSlCKcdF+g3vxkvHLdJ7K
# data 99VmO5zmUbMPPNrxjHQ3sKttJW6D8Z3scL29MAmEstaRQbuyLDLTYvSXJ1GyPTQtZkzLEbzvhHrs
# data 3nEjg9DKLurU+712Sa49EDI2HsZwu7qMTZbsdUmHxmnIKxjzCsd8W5vX6vsBuRVuT1CrP23jQz1O
# data TZk/zmKep309kbmGBXtObLo3V3PZj9Y5XlNDECLaI2VOWbk+hE7tie27A42aWeFBL7dN2ykdjzjV
# data CyaPVDZoL9S5Fee1HPfb46WRPu0zl+c5LcRd4l+4XefdnnpUgorZNV3N0PQLVRpfKlSp7YY9PMGv
# data yWtqXVJ3wdREpuc0IgXO+hZHxBT6dtplfXCU11CqebtmJILK1LLlFFV75c12SZPOdcAz1Rxfmq7l
# data l/ivn7EiHVpuChZEdDQ93Ysoxkm7uFVwVdHvFXbbvTrfNVuBpvIGuyM1iyZ3UoaKtKfmtXzUOoVd
# data Pt9wHDnQ8wucw42RC4JDr6rZvbjgZl8yuMXDZ3pzmfKa6twCXLVSHPTIdE5kSmoj5QM4Qd7wOIqO
# data Xx1HOsW1dkWQv0bngUy3p8SoQPRAvldf4ZUJHzglBc5YV2QspPFTCK/6sGV32TOT/v5gnTNc4vP3
# data WBeLNOuUnaqwTnUK/N7kmNfYIPtF+c5INZDjtNplFXqdDfO2mCEVlcRoBsop7fVKyiVGbCC40eEg
# data uu3yvqnzvHlFLGj2fxmsUrL3VcmF8HkVxok7Exdzh2P7uMNvzjfFjsf2Of5GsJgxwrqmx/V+vcUO
# data 9sf8ZzunQsvEWMx/tgf7Y7rLnrtkD04ZXsCvXpqaN0YzcrYnMlMX24/528ix0z1k/Gm7sABm98qG
# data /XGaijgltBo8511oNXrB6SqMyTowiD7oF//O6x3V/rI30aD9Z2Q/0jLhTFwyY8X2tW5tulK3uuUi
# data RGB2aSrXLqu2K9pN7Jirc49yHNPRMAPn6OPzrRjdy4c2r9q0avuqOH+rzDbO33L95k3yTW/VoVWB
# data VUe51myVOhQ4qs+xVY8/Hqf/T8nj8Vn62OPrn9bbTfF4PuxtItTbEWfqdb050ayA6EnJtpo8njlq
# data 9mP5Aj8da0+2cUjJVsxiLJvgNo7rGCvSNWi2HcNmq3mRCEzF5hwWBEhtLprhFTn00w/Km+wVC91w
# data zqQowFsXX0w+o6zSrb7k33s4NVPXkQjkNDzxSdEqWtR+6NKLbz+8C6OmpqDti+TVZRtpqfLz6lXm
# data uJ/ldUbGnUuVxvfqmiOK0HQMwi+RxgnZ6WzCxvfa2RP4OJHsfG9oBFu4iNOEB+hJFsboH8yyiYkI
# data DGZ7I8FC41d6w3XaT9FbqQkN1ul0D/zVInmEnrPatsyYfP5wnQ4CxVfUMXVzk1stsWpXvj0Nw0YG
# data q3HvgbV13GmDYHha2sjbw7O6bg0y7ZD2ubJhNre6xcup1bqOmLhO176HicG1f+v2FGl8a2IR+Ng1
# data 4lt0znkXxSYMFdgh8YfDk25Bg8QQdfhBRh/VtMvxvCWpcTjFFZEOicOLBtx+zrvTfSan0bjgVs8u
# data TXdrH3TYq2wwOCrui9oE8z2v0D8+7m/7zVbiGbdoSCM0amW8czneuWwTc4pydIvK3aIpv54mvNc0
# data BQ10aU3w7PVUmn13cc7U2woq9HZpocydr3Nn+vR1M8ZHV7o+p+tpGG12BQf59pDc19nnXhC+bRpx
# data y3N1vUfH586lSWdccNLVhY0VfTypM/TQ3PhP5SWaltiCpakiwnvRQNPj8FKzPu+ey7enhGYjeYTn
# data hjeaioQHpryKRskkGj+nM19s9Ji7MG/0kxhPp3HaqSrRMYLdka39Ui88bQdb3KFBLd8XZuyWUnxa
# data kamcFg0/QRt4BkXa9vc74u3Cl7bOMTTMR/p6MZXGTkbqpu1Oor9+o9MKGNgrHPRqCpyCfF3nFAFz
# data G+tZqqx/zO6VdVf12eWVOj/qLoi/0I8RF567uGCXCF07p1zJHyLgOq60q866zW3G35DxhOcWkHmt
# data r1vnDF+HBnAljc+rfaG5Qndc+K/qIm6OqclqHxLHtCaka+2x4g1W357TvF3o5EgdEv+pVmKYtqAX
# data En8nf8JpDgr/TDjlMkZ5udMjMncRW1Cjezm8YdEb9eOmHnuuDndE+yS2OAPecJsef404HHUTWmeY
# data PaXWxo51xo6tix0riB1DEeqizZrVq3U+916zUev87Vp/izDq6pG3eN6pHDR+bjCEj+oFtX2xK4vt
# data 6TEwjdLz8zlib/zMM/c1EtdXm7pohcjcVLc33qNze+6Q5KcuFXnDKCKvpwPnJ1rNEx3Z4PYW6a2p
# data NYfztB6IhCrt8h6d+9axlalhXa6NSYJIauBGpqKV72h8Gs3+ib4RWXt1EqVmLxS9Omkv5hq6NhXY
# data HSO+/tB1clPHc1ugSZ74XaUwilMYdJpQaGXaergtg25BPmMVFOkbIarO/5s5TBVN51EzTmhj50yE
# data tSccaSjRNWW7JN9sy+ojwRadP2Jr7KKdXxbbd0LtuOBKpSQdOpyRkJomdik9OfVkgDh1XaJbOuzO
# data 1sg8D1yxb/aM4700Xyq11Zwhk1M3X2Oxuj9fdbtdUW72jf/vHy/riPWHOMX59pzEwCOdxDSR/OJI
# data vokTsRHV02Ijjb3WfRdJ5p74JAiE0Gie0LQ21weFlgt9gCk9HfEJ0R4RZ3LSLujTdVydb0fmdY7V
# data KYX+kmPtvIAn7DRrH66qDxGISEgIvlrZMX4umi+2j12K7Udy53GT7K5pH0bzHRT430Weyjpwf+W+
# data 0ZDWuW5/i97iyzrNkusqG9S6l7U458t1HkHzMfrMGZ/VfoRdPqrbmuDhcX0MregO1dkNvTE8R3sV
# data fH9I92j5ONY1a/94XcjuzY/W901e0vhFeustjkf9H+PMGP/H1FsSUlMSAmkZUhPWMbbUhvNndB7H
# data 1GGm8mHQmFsk8o6v9EffY56T8Y+IuDmXmXIsOfPQIWE/FZ+QKtk23QvmtdXpigbbSOug8aPifEcq
# data 6nGx1QAaP0zrDWggkUVBkaltXfAulaNKQKFwKRvkTmbPHlYmF+yf0XVvr2BGdBdaIlJp8sElhTFd
# data h3aKFcHRd5pR7jUb7jHbtf52jb/1sg0Ho/fM9kK3ly12sKDP1L3ZzgHJOkIyLWc9JdFUkh8PCUvm
# data mh6HwWJd54tCd58/x/3+9gF/CyFE30iaWR1OPZaUkKrUY0/s3PLoExLL9IOzcVOnm8oVoevWPkbv
# data rN4R36Rw1K2aNHVB0yei6yPwsfYe5D6pS7jaESems7tzIo1ax5cPmHIm6BZvFix7ufOijs+dlSBe
# data 9B6rwQW2y7FAdXq9ZYVuxTk8ERWtY+oSjOQgnXCf01GicwMFkWbx4cqznUshHcPqG+zQyNLMoD1T
# data ZvKO9ki9PdTutGr9LXWDpl6va9EO5Upz09JsF7Z7abpISz3rXGiwSyZN7449f8FrmDY9O13zInFV
# data 2gfZnvpSUkaqrofp5N/S4pCbMyfVt9yQwUMJ7pc3ku0Fi5fmm6LldmAfdnKbnIttfjETDWH0VF5B
# data 1N1RXm6xPTzNX6eoyyEUh8kwSW5fc8x3v1yJ9kbznEt5zsVpR7wN7QdB4sjonNFHmu/twU5cW0yq
# data HBsutjv67dFRKU4bXACxNz/g9sz6OdpYQlAWPB0SSvVkmxzfEG6OUltZCtjSzpYzWe+M6pxkided
# data LbkFHargI7ey/ivwoWNEWVmx/u6MtTkXxW8KFchiwH2n9uXt2iZnwKQmlB2sdGp0/bFL2hWJF7pw
# data T8V3a81hMFQ7HpHmxXPeYhMaFgggrLCR4ZnqWR3zVdQLfBXiFgb7dDzS6Ta1yAiaNZHtkO6cscPn
# data 5FcXQmWWzlpm9HPXztkyDaFzrsep79H21Tkr9fLcMsmpLDY4rZM6CBZfGgNr6vLaTQmKQIlWaanS
# data fapwWfRKw/MlnVKMHW9Vvn8qxJM4YaHUmW3Tvt6wm92POOrhBk3NK1SgnWhvYcEpKrDHL2iPReLC
# data Lh3kgQEYeGkmT/NBnVM7beOt9NYrP4cmtSQpRHfNmb6z0osm6WPq9TKRJoGOI6fbJG/RISuZ1nnG
# data upDpgdM9A8LaJlBz+7KxX0Lm/D6QIjVUcUz8LjaheZ/T1mX8cUlybYtPz4jbGI/xMLW7UekbKM7j
# data l9nMVCpaDbSHpp36KrusbmmuUzR215hBoOj0s4tQR5n+AJ3LK5+1w/1RfSJ1hKYCWY6RHXxOxhBf
# data DM1TnucaG+R2Nbvdkq/sQpK6TKZMVnZFi4GKdC26RXNApCWW79jKxSYNja4B2nkjkUaJKxfrZdEj
# data 40YGJW1yMVvzWa72DN2BXgkTB3V+R/OJlFcntc0RPM80SiZOp3fh4RaWZXeW+Tk5UbZt3Sb3LfHw
# data SIUsbkrzktPbpgthkZnZSGPQ+AeEXyNaZ+YXEDNJLuN8ZKoFj9prLvBjKQmnunOWprVNI4gQ1NRp
# data XUGsM9tj9AbOpuawpal2mMowR6QvW+QaqRNUho1PHSxFErRdJkbVBVeNWIJhu6tGh+XqPYbA1Oqc
# data Dqm/CipHzEoj9Yt2Xl1Ub7h4cW3hP9GPIiQy9lD3v8jXphZ7IRSLEaSTJJJdBfPH0rG6d4ZzC412
# data aDb6fUAXh5vm3ObG9/TARFdm+mRk/LoJCThNH44A3Nl0OSZBnDA8/vcr7o7OGc1waHiX5lok9ymi
# data 1mRXZevasJvbIpWlxl6jG4pEMfQ3eMUTUmQK12v9Lmp5pihaUwuPAof0b+SWyRywS4XoL5y4SF+F
# data SNoF3ccTaVu0a7rN1Zf1MfN7bb12VZf0UVfrekZhq6GvnF0YklLSPJq8RHQGIh3N9U0VChTzY0pS
# data RmId0HGEjjqE1DIZDNqLl6RhUvP9oq5nR4J5pq6Nbqqv5g4duWtd5i0URDuKuF4r5ytghY/zStzC
# data aW+03+AuDOmRGWmu8mmf028q6mK1JYdRPQqnu4vVxo9rx3+xO/t9nWsHq3XhwugrqfibpiqJvybG
# data TB+WbjkCEHkGAEz43SHSe9AaaZf+kNpBdJkzVOTbEFOzhHA+TMaIGp72KgbcTtHpM+X25HmzSKSW
# data WMOtbjI2QMQruKAlVMu1Nz8UzY+LzanVvSbGdzCgCbwmXr0Mmz2UjaLQeRXMgAmWDS/rXJCwR924
# data W5Tj93vrHFgsx29kL2YkvOJcdAk+ksmn2DPdEEtnCnQ/kJPbqsvkRr8RqGpxLu+J5HRLDqoZvF4e
# data QfovFsL2YoMfvzWP2DM9Jj+KNOl0keQx7LJpbeb9/J5TO4Jg6PmqSu2KbtaNENpV3ZefdxCYZwq9
# data henLPa0SI7UVR3XWAOMYf0HTZK6WCR548P5775c+dp09iDTk6X6dqRKj5MVvQaUFi3EkNJ5qR6Kp
# data MRUTWGdqBlxBpyl7sN7MJbWchnk3e8T4F8iQMchCrdwxqWqZmEPyZTPV6AnDVTpmc0fHInWSO8zP
# data szvzpYNQqScfuJ+47YIAbzIEjYMCi74r15s0Na7yYbdzxp6vieVodT0L/S7Rsy5JwwvNLM/A6Ey1
# data oZ/77ErhpZF6zYO+K6C84JjuS/EuXRJ3s3HSxOx2T16ks9y0e+hnbMZqIjWLYEHjc/4i7rNEYiMV
# data Yq5BGXbX7jyrr51ArHVLfZe+d7hMzG941g+MxwfNaqL+ODbODKJjmU5u5y+XR/t3SmfXrl692lzg
# data Fpc64Un0vmEj3Tcn+Rj8U29GdFFZH0NGGiRFLCKPEdRaWILXqVInWGnkwrQyOlrZ6Py14ReJkHSa
# data TvQIxj62Ft3ALTVHaDB4wR6UBgCJIybHTLiszJ2SOdXup+9by5NA2vzLePbQuaXpAu2HY6MXDAWN
# data 31YmacGiAtP0aM/UmJ6fqSk/z4mTqe0sTCf2VIIs/YxWqMguabKLKrXeLOKy+9faZfU6FhdBRgN5
# data zeNes45R82vskQWzb4/nO0VS69dF9cs+moFZK4N5CbCd1grnPCzUqSuIxo7VDvt+ZWmLNxIS6oyM
# data QtOYE4xzpjEo9WjpZ5C8bnNVpF3HvKX9Tm2+V33O1JmlYqRrj+488XzP0nyFX8ceqnMbpS7mzNe7
# data pUNOi47jqkci3V1u9VlTl4Y2kcazpqaNnbKrdF16vtztkVxeT5OXc9HJrjQ1LV10jrRc0A1f9mCD
# data 09Vqaudd5wyxvdw2e77bqTV5nFKnoVe3BcnYbnuPo/MpkdxsVLDfX1RSI2puZtivqcvFUh8f6rLr
# data C/z6O2uYGfBpW1CFFTT5PruwEXdeP12h+yftoYnIhelY/4VhAOlrGp6+ot4Nob3SUXacxrlYj3/0
# data 6b/oc4BEQvwqv/cut9XvcynvcWoGvJDOf5ePS+PI2Iip39iTvXbLjKGFhBax/blCTTrgK8WuybFB
# data CR1bTE9Ce6QpL1JdZOgAusy1S7Oz3ngnFFA6701oDktrWKfd0gIspIELI+nnwaWfoA7TrfuBLmlZ
# data k/NNCMyYP3Zo3KdrSzc2VKfWlb1Qjuvhleq1tWfbvSF3dtxc7w5UuzWhKA/l61Zl6UuLtE3wa/op
# data uNhcD+7d2SG3TAw2/qbTVmHsXumQW96n8TCocwvS6zA75I2fN7zEYk2THzRemjpvaqXgeGnmnDcv
# data ThmeB+SIteDoGlyTpKBMSwc+3LwzJr1ng5PSmxs6a8/5+aQ6p2gs2vVtaomwtj5pYi4zoHOhnvuM
# data knE6RiP6+bty6Vtk5ihfNYQjU4sxHvYKFgxf2jNiQOzuEp3XKbKlziJrz2nlV5m6T3OXHDH2T3Lx
# data 4yNEcjLmuWq7I1s6bXoLja0d8RY6nM5KYge3Gt2PDsY5Qg0aGyZ2uqXMG+27XCOebo7GNej8vAZY
# data 1vgdurnYnuomRBQ3WacvTH4zly9+S5fcUz0au0fzpV1SizA5LeO+/9I1ZuIqyYy11xGumfDA7yEX
# data fyy7X2rUYuTqFwnNDJ7d0XmTz5MWxhg9pD7V4xRpuc25yMVuWNvFkWyvuM5u7PHKTFxbWhnp63Vq
# data GnQ1R/DZojs6wKV+KJOYKSbwpn/YDnUtLcDw2ebZmJxZaSKZkqooHho0msTumod5nM6QbjCJ8pLU
# data Z0aLYmlArWem5RnQxZB+FlSUlWzl2dCCgegzopev37Dp6Sd2bNQ0j8w22jr/7IyNaANiehvjdp9M
# data OpihruwBPqTbJ6Umf2VbsF+zv3zI9FpKRTPs98CGJQQ3/RDaZ9NureTM5bFf6QHWNcuNjwONNxHL
# data EzUVmb/GzxfrfHYqbpl0pc1VuQXh5XLdxqTTp7Pi5G9q3DKEUp4bLJxarlAu3mK+RK6wUQd6fNjv
# data O7gCTvRUzClEmwOj7kV4z9o2H05Nz4hbBvsj33b+8HIV7QmPNOa5s1VL81XqsfiUI3elvJh+7KHt
# data qS8mB3Rv571rUxLNsd0ZaYFAhtnfo5+G3RaIPyp9mtsDyamJSQnx5tyyxzKPxmcE/IGSTi1X2x+N
# data E5Mi2ekiE98USCA7X+Lk50gQtuP0yaSUOLSXN5kr5Q7pXy5GuHfFZ5lRdFOpbtdVW3xgMtPSAimJ
# data gTTzdWMgPm3ZrsDR+PSMQFrAB3jt6jX3Lvdhip7TuN6deSRJYopwpd3dqXtTEw6nB5LNpZuZKl4/
# data KqQ2Roffm5p20j+WHp+in6U2z52Y3JCrc/zZIq4XCvRzHw0SAuE6DbSKjzQ5anf2+XaM61BTkYp+
# data 419545jVZoyfX7vVVaFYPLDyctZa16UL9+/PXL167X0xp8P/fkXDutS7Qu2xrKO//G1JJwLLVz76
# data 6J69K9fc6z/i1l4Rya6Scu/8BXPEGc2//Fzf0lS/fmiCKMkrkbxfJFTpNA+/ORc2Z+DbN+fkWZbp
# data amyXU6ef6WjsI8Q3OQU72KB7w+vqTG5gfgzzH40ZFoadsXlnotv3Ics6xXOfq5dcYjgvcm5BHqsb
# data Cus6yvQMOtbIkdQ6whWSmB3uIn7Gzxcd6Qd4otuktiOSVtxkvg9NOPXa/2nq1YHsoNGBblmO29Lh
# data 1zs6JtyZUZMn0BZiaaozDgj8fAdwSQJrOgz1ok8E6bhf3FVoH56O1k3Qsz3lxj3ROaRLI3HLrjwe
# data lXMhTrBElyz93Jj2N885TX2E60IRbMNC6dKU1t/t0i4zq/MY4VmWIddi7WZqZOXlJfpJfB2/Sr5A
# data +yNikXCVNBHRGrbR10X2UDFcCW0lFWOXD3g92V7ZBafMPAt5sc3N7Xay5wBZ0sQ6hzNTZFjJGx5f
# data rvVdHr+mDuLW9HnFZ00Cz9RQzPPs9WU6ppKwoaXLaZCl6ByL+D0IQLjZz/fVSUo3kldpbO6oPPZe
# data 32VSaZJrtss6rqh3rLAXhvjFMPu8vPHxKC5j9Rj/TOzdD8v9OXuWFqISsDFwNFWvo7Ex0tyOm4zZ
# data 9U+hJ74iSdVLkwTzIADBi6VJzTyNg8Qt0Xh6xA7NL00XObUG95219oW8aP3IH/HosXWr1i73c2gS
# data bjfW+3GfuDVjfRKRzPZFGifcdt3Lq2s9seWZHTEhRV16qaaG5Z/fumcvB82jYMujz8dpTNfb89PE
# data mu3sCXzaVfJ1PIJnWMKvb8RWvvp+s/L3LPg91wjifIS7uS1SjqqvsvMmoyjXpebl0TrVn1/De87H
# data 7or2dYru6DXpQSn8Npz7ExS9Qi/6ak8SD01hXd7DX6jTPfZ49112b/6K99XnVtjTF1FfKwwqV7jd
# data s/KglE6EeG29cMSKWBHuMldIDwgBBdrucqedPGhWgBwt/xPwIM86SSVOVnu3PV8Zy3f7tTLx57X/
# data 3adTclLWQVEAkDOh4676AifUY2oqXQK4E2yGT7TfXFnszvQIjcN1Xhjfcu3aVQbQ15tfv+TvLb6+
# data 8Prk6xf5O/tTn7lfn3t9/j3nx16fen309fmf5v4056fFfg/zQLv09waXZrsu5wrsrnxTwy+/5JZP
# data mCZ5u2siEupLPZFq+Eou1mcxCn66ONhsL+IGztmhQShjKjw6/dIrxsI8o29KhwhLtAVW2b3Zpt+l
# data DMkYkxGmSjABJg87WL002wk0UVMXHl+av2DrnlGcUMlzmdgdcvYU4VCYr8pYCjS5eRRTnp1AI5k4
# data 0dRPveFhByPOcu2hKSkVS06cqzFE0jA33WK+muwx7lr0mznvf51vFV0zPOeF++wq3Y8+PO2b/K55
# data N2fa9N3g24/VmPO+Bq8s8nKl+uqEik0zqo4ZWuCZyHSnjidwLpqKRBtJuQdbqFMSfuUrf1gJB4f7
# data ZdX5M6KATQXUacBchnxUXfkaFf18i/BckTe8EOPwtffCciaOM91H7+scNc38bn/DchlfZG1hKJKn
# data 9Uikbgi9IjlvU3bkfCS/1HSDX7aBpqgr+XN5Tl9sSTQLLg1QpjehwdSizi3YJeNxot1n8yJNtTEd
# data T8A4U+yVF5s5JS3P36YR/mKDYSx8WkLzjhH/Bn19hZ/va2Q1bRqX2rZ7i/OyhlCBn+MoqTLxgpdb
# data jAaQvuJsp+5C9Dm/P/atRIcVFLmz7Vd6VX5OpXTIbMf7TXxolw1LuMff2S5/HfjzSzp/YmeXmRpM
# data fqnwwtCEyQF4BfLcRPPlmE+OoT4rdP4xXCpqoKdX5xZGZOz8GSNvImN5A8b/kvSYZiz+2hWF3nCB
# data tsDReo7f8TuSi/cnx8550mVlSvcSjS7Wi/iIcz7dbH79pcbsje4DCNpD5953QgPU9sf632mt0JT5
# data c+ej9sHkld8/m+RgpOFTauHhEnuh7k8awaXFZqewkxW+73bxc4bH/3hMeXp4aMKUUt9/1jxbaaJ7
# data 45/5NWIpiteLCC6EDQ//8bg6RxNeWmzbnZqsdSROgwS6g++71K1j/nZ7akjeAjG0aM7ujE/LWGN2
# data 16y5h9+19ym/b6ykLlIZ9nX1XKvRqs7FBiUvmujs189mmMIg9POGRt5TBxZ1IY1Ixfr9HtPojMu1
# data eum1Lp/Hqvsy7Y1k2/NVun4UkktMMcPksSVct4cW7Yr5y70NTn3LnjVr113uyzWFJvxUHMmuMeO7
# data NC544SanQfdfDXYQFiC2ax588H6DL8l7medyOkft0lnx8nWlzbwToPri0jShFL/ZccvknBTiSmWi
# data qU7cXS172fmwr2R5mwrEkErhXOgwK/1aTY26OEWwIHmW9pBIx0hHtOckNChP/DQ26vJMdawuh9m5
# data rCDvkyLghYE/qR3lUbmhbK0d9fOyTCBJ9JDph5udNWl+b7LiTa6tLI4pEnl+bbHRNIlLz4fpJywr
# data krZuXTN8n3rhXImQsVxLcGXLSlyTB6+slf9p6Dp7vMXzQBftBtT84xXMSBPm0MQVvi9hFm6QlKBr
# data 8/1IsLtJzE53k4kHl6uojjCR+2Vn1IBoepbeC7WTXWR644l38iavrB/PwKaXrrj4sjNoelsEVaal
# data TYqIaCTdVxrDXtS4XRwTPT+tn+PSVl8spN650uN/D1DvH0P4JL+NBcX8t3anoS6iG6Ikl9ojLeHv
# data I8YfjRF9Pjz6faBHHnfubeI36qbOlYhnZ/o4Tc+e7pbsi4zOvcchFoGBuGtXm6K4H0iHCnA675Wy
# data jv8YiCbn++GQuKpmgJBJRfslLjNxTK2sWrPGuTjlhRa0DDeZaYyUyzMilYPy9HBo6sqJ/tSaY3h6
# data Px71tRXEb3b5uBeUoqcSB6dGnj+36/3napvsoQ5vYcHoNndm2hzTj0ppPz7XzpNQF5Mmnj3nnNGW
# data KNEx2vhSteWX8yDiusQccKaVpz7O5f15YlzpPy7N5zlnF6W9rGYRt+k9lJakfng09txhSa6u6erm
# data sfw+p7RnmXlCCZIl+7zV6y4UurmFOk7KMQ/So7SkZaWMRTm50+JJThXaU83Lr7zmz1+i6+hNc1Jv
# data 8+uIAEuAI21aUXuEu2x6dZyWMfx47corb7zFtANFe57acuymvMt5eLG1g+3iNolel/eavDlX7DT1
# data SZNI47hd2CqF+aYW1NZlbIl+1u8/aa9y9HMQk5M6Tn8fP/v9VX5PQEOvU1/mzujno8dHnKIFLyfP
# data vHODIGppKvr+jQXpt5s7Lz0odnjk8rtaZGwdD+gcRVhcnW7NN7q9QTLi2SXi85TPC6YK8uOW4b5J
# data FiWnQ3JFOjKWq5rbl8v9+KD+M6jDXcaMSMZe+rou9jhtFXZ7r34aTHq26nDUTN1K+/7mAmPPxouc
# data hSbD6y56ObcJj1+gWRCreIVtHW8U532hWT/bNiDqM1zBSOdr7M5xSciUVUSaCkTE27tNLjZkz4/i
# data EPnPVU306B4lbySs68D4yiYwcwsQNPhkEL+3AVvc7Pu94muIcwlwOpQed0aDfk+wxAVNBcamY5h1
# data T7K+yw2eI9R0L4ivLM8IlOS6jaE4J2/BP+pmL+qgxe1rthsLxc0UDBYCCMPkTdrjF8S/1zuaX/Ek
# data 7LoqLzwdff6TeC7YZ8+dvaLJyr9mImTCoct9R+bFOdBfVLl2Z1krVnLCvKHB+Bvyjh1pDzLvdnGL
# data +/QzSubtL5wCv1MhqcP7sUDnBYkUFhoiY+f9Gg1h2xXPZL/fxX9PHB/VKTMLzsJZW6JKRhICS4Tx
# data frOgx6wedup0TVi7quZYb5OOheyysGnBksxXfrEJhIT3JCHfvEgo4tfHRqVvunhCGubmgn4sKzWr
# data At9PMpkLvxtsodm7VGt8+2hzkZ1bpqtNTmGhEW2naE5syWyDOS9jXeo37xAw+oR41q+T1w/LO+Xq
# data TU2vekQ/iHw541rYK62v8kBrVFebbIF+yq9fHhJHbXjyDgFMvDzjt1Cge6UaYqlyEQ13oVNXsB7N
# data TM7ITItWCVJP+HvLdmamH46m3XfLO7uuqCO4iy3OfH6kTopSdsEF475GGnRvpvTXnSszz83LAw6m
# data PmagN3Jq6EDMPDTmBGukw2whKO0el3R/m1s3js6Uu6q1PvVyap1wvV+zC4sdHjK9O3M5opPgrLng
# data e3om/Q4r3ZcR7SHEs3KKFvUMGF1vyE9mSU5ufgj36k/ZJB0SxI6gg38ZbBK+MXl94v1y6Vbw2vuF
# data IL1t9lzZL4PyToXoHW5NyMsulGajqSrUunn2z8wL0+uXr3iFg85wdbT3V55WG4v1pUSbx+KWxar8
# data Jn9XVIbvGOnuffRwICUhS2IDqUu153qLphekONcbv2QPaf2cXeRm92uZPu81LkiPhF3WL3nwHtPX
# data hcrImzS9hnp/hF/TCeT3U5iHf8Qb6ZTeXTxPe+i8nEMOTH1aGB6ln6Pfk5JdJ6//irUSyQN5U02m
# data 5u3kDDiikb1K6Wyzzy7uTkk9uepxqS9LLkfzsVfVHLmo3wE64w1n26FRPy9k3r8T6a/3Jlsi54t0
# data rXyh3G6WBM2uLRs3xT2xK27jlk2gKn/MGZwVDtCW2w5NCLg+PpFIcWeq+iTnrlNGGl8t05GuUaQx
# data kKZrfOXzOIjOdK0zVqifAcmusgvPb974qP+crd2bj6iaJKfuTVxosEP9kdxe8eTgF/3gGPGEeQem
# data mK0ak37w3zukE5DrjwZSog7n4iyh6FfNtxjvLNfXesXTXuGU3998ybynSD/HaCgo2kYnkwQuea42
# data 1rdoupwhmUnJSg+E0zSgVZr2V4ZGtFqUd0yJGUDbGXsryrulVDJMusVYeYt9+h04jToraHQT0V3s
# data 3USRnCrcf7e/1fgy6BzBnYlZpQdnotsZM/qp9Ir3rJk8m3t+AH4pN/3iuYMydX6bqUkKuUwuDh+0
# data vcH0S0iThfFIlhZ1L0R+hVDBxKz6mVjIPzwpwWnhqNssmjm2s9xc7+p3temUv3NxzLmUbXqrwiYP
# data VtUnFT7zNJX0bLaX8mt8HnTa05kBfn1fKBt3qlSKyKi0UI9J7IjeI8Ru671ce5KlaN8l1ncK22k/
# data R9fhnJIWv29Y3o8lbQdd6or+ZqfhnPScSo+IvKxC4J73nwMuKZTndkvMIzGmViP9ZToW1/c0V+oi
# data v1NXZ09JBHlFf3/kfKt9ocft0vd1ZHPS68mJxZVX5MnqmrR1F2KU9UFaY/CkP0x6ovQz225PkS6L
# data t/CrTH+Khz7V/SPcZBwywcLZFq+nQL8rx87GpdL9V+VBp0DeizdYppugpD9beuUi04vENPoZK704
# data qWdF9VDcyjgVd889+ln9A/q5PHk/5iEVnyrvNZZPkrwfWT6HzHuPU9WLci7A8UCKfMxx7juWJNv4
# data FPM9PtVsA3xS5KOvOyb3ZiqVEC+fJD4p8tHnErglwR8v4XC8fJL8/ZToVk6e9rd8TzXHA/Lxrwn4
# data 55JUOp+Ew6n+99RMcz5TPnpg2aZEt4f01p8v0x8r04yfpJ+bM3AxTILAn+nDxC0JXJ7ApYnx8n7p
# data JD4p8jlk3k/NcZg80V9XYpJ8zL2JPo4SwVFiUvR8pkr050pkrkTmSvTnSmSuROZKZC5Zrbx8+2C8
# data fFLko+85CF0OcvKgP99B7j/IOMfYyounDgHfIa4/5F9/CBAOAd9hOce9h7j3kH/vodToNlMdkvsz
# data 4+WjcXTIh+mQQR1b7gW2Q8AmZBOS+WRSQqbDMgfjC5l8EimfNEpIA1n4xCufNMonjfJJo4Q0QhYh
# data yUtc8VJSvHz0NUfYyL5c95KP05fQLC+B15cy5ZicN3O9lJTqX5fJOXP/S4x7JF7GSZKxDpkxU9UR
# data YD4CvEd8eI+kRreZ6gjjHgHeIz68R/yxjvjwHgHeIzIu8CYzdjKXJXNJsj9+MuMngw95MVmyP768
# data xTaZdSX760r215TsrymZ9SSzluSk6PWZKtmHKRmYkoEp+QQfH5bkE1wPDMnAIM0sR4HhKKeO+jAc
# data ZVh5q/FR4MB8ysccT5KPGeOoP/dR5j7K3EeTotdkqqOcOcq8R5k3JV4+SXxS5KOvSeHWFMZPYfwU
# data xk/xx09Jko8ZP8VfY4o/TwrzpDBPSlL02kyV4q8xReY5IVv/XtaXwtpEso/FyyeJT4p8jK5hyGPM
# data fYy5j/lzH/PnPebPd4z5jjHfsZh+ylTHge84dDjuX3vch/G4f89x7jnOPcf9e477PHUcWI8Dy3Ef
# data vuPw4HHwLy+aS/NhSmMIeVA7DZjSfJjSkuQ9ZP4+86cxRpo/Rhp8lCZjsE55cV86a0znVLo/Xjrj
# data pTNWuj9WOoKc7uvNdF9vpvuCmO7rS6IQ+fjnAv45ox/TEcR0EUSzrwdK94Ux3RfGdF9Ppvt6Mt3X
# data k+kcTWeYdEZK9+FP59J0LkvnEnlTfwYjZnAqw4c/A5Dk7cMZPvwZSfIx92b4+M4A3xk+rjNSo9tM
# data lcE8Gf48GcyTwTwZzHOSeU4yz0lOnfTnOQkfnGTJJ/15TjLySe4/lSSfePnocU75tD7lz30KGp5K
# data kk+KfA6Za1L9azI5L9f49zJ/FnNnxcvWXJvFMFmsLytJPinyMcdT5RPdz1RZjJPlj5PFnFmMdZqx
# data TrOO0/Gyb649zXinGe806znNek7768EmyifJ30/xt6lmG5CPfyzg21Du9xXwaZ/2p6H9aZ/2p33a
# data n/Zpf9qn/Wmf9qd92p/2aX+ajbzc+rS/ptMMeTpTjvuwcNtpbgmILRVdwHm7Y1pyZ/g12UqyZ0tz
# data JcppqVROSbG8s1N8Z+kbk74W6UMk9hiUZ53lGRfpBVImre+/j0D/mw//WfmGoUjwnDfcbL7KuxS9
# data vvPvOXdh1D9n/i2IP0b0/T2xc5di98Xe5+OfM/8nwP/fFvp9lJf3Y3Pp9+nH9i/Dp98D5P+fDf2O
# data /dh+7BrzjqDYfuz6hwNH4xKS49PTv3bHkUDWydS0xDvkX9HI/zV5I5jz5lz2m3MtbwT5e+7NucY3
# data goVvBIveCJa/Eax4c06a2l6dfCMYfHOu5JfB6l8Guwm/CbB/Gaz/ZbDhjSADlOD39ts5FfJ2rMF+
# data 8y4s8+YreclV82ikvTfSP+Q2zHnZ887ZRq+vTzCS3WF3tttNlZHsUqchx+to8zrKIsEGO1gUyTkb
# data qS2K1DVFGubds21O3kSkZtLpzbFzJiO1VV53kZd90asrkZczd1V59YORhRKvocUbKrSDFV5vvdc3
# data 4ubMuJe63ZE2u3Yo0j3ghfPtkRJn8KI7HoIkkcaL8jasigIHOPurl2Zy3Jp+tyDP6+6zR4oibfWR
# data 7FZnpMOdxPFtjBQGndpJd+GC1z0TKR6OtJVFZs/bw91euDCS3eDkTzqDwFYFt9jhrkhjuzdUZYcu
# data RM7N2gvFzmC50zvtzRZGauHJuW6neUQijMEG8y5A86Ywr6TDxA/SvMVv+YDEJ/oxa2d6QdpmGgcl
# data XKmbMO/I0L2Ufd5ivaQ+QmOR+jHpjlnM0yn78qW5zkjdOIG13TEiUTxO+/l+OyQ5P7ts0i6rJ24j
# data 7PRGsuV5sdkG89S9LuiVEibYF7OlFwSWnqmINDfIe6HnK5fmq5amR93qWWJAeev/8KxzdlFe5T1S
# data 7c7I2/AiVRNO7eDSdAHBRaS6IdLeJI0eQ+edup4IYUYwaJfmyYOT8h8C+glfvKEL5g180gox0OO0
# data Vnjz3fLayMMZGcfSv3rPPcKbq+RF7vr9/asS5H8AHLA2qbfUJusO9XHrc9Z2K6g+rQLWs+pu9W3r
# data t+oGtUz9p7pRPW+tU5vVMusu9U3Vr561PmElE6E8Y/1Gnbb2qpVqSJ2xNlkPq83WGatXhdWb6seq
# data WG2wFhg/y9pqpVmn1LdUt/p35al31GF1F8f/miveYuRt1hNWHPPOqEvqWuttrgpYp6xlaqdawV6z
# data Osy9b6mtVqF6kRl3ceXXrG9aFSqkUhglTmWq19QTnH3I6le/U9eqXdZV/BywbuVvt9qkUqwC9TTr
# data uUMVqHz1IVYyqT6nXmKG1ax6n9phPcyVb7Oeh9QwI97Ava+pv1L7rdPWDcybo7LVVdaTajdQVHB+
# data KxDsYzV7OZ9ofVu9ApQftzZbK4Huc9bn9eiCh2vVQfW36sOMeau1Fjw+ozYowdB6cHWWO++30sDQ
# data LVaA+faps1ZA/UI9bP2tSrAeBZoy9c+qExg+xOw7VVA9aIWYe5nKVVnWl1SD6mXEM4zyQ+iSyJnt
# data 1jgYOWndAn7PqdvVPwD5SfDxMXWv2gENS1XYeoe7EqwVzNYLJa4B7rfUbua/G4pe4FgOa9oH9Ry1
# data V31AXa+S1HUqznpE5al1jHUAiPPV51WtKuGat1lbrvW4NaXSofDvGSEbKK8HD/8KBc5aD4G3PGsJ
# data Wl1UT3LXESWzXg2O18m/N1S/VPerD6ovqc9A/W3WALzwaVaYAwZWWGfhu0L1FPx0rdXF6rdah62D
# data 1pPWcpVp7bBeUlXqu2qresRaZj1rfU09xrXXWn9QV4GHEbXNamebpPZYN0KvMDgPWfuB5XaoFqeK
# data 1P+hnlMWWHrJmmeUV9XVcFQp2MIiMsffwOubWf2N6pRazrqb4M8ejuywBpnlLZVjLYfLHoWmOeor
# data cP0vWPMurt8HPsvVGfUN8PKk9Yj1QVYInyp8evD3qHpEc9BvwWEuZx6z9lhZ6hBjjsCdz6lVHLvJ
# data clUEDH2CeQ5xfT10/jyr+gy8UwX2jjD+dsa83/qW1cosh4Dgfut/IrlB7r2Wld7GKvfBxb+GD94B
# data 9hvUt5mvV/0BHkyEi7ZaM2qQtZyx/hE5eFfdzLkCeCwNTroWvviuetr6jupS+4DxNThnl3UN1wQ0
# data 9q9R61jX00C4D77Igi+WIQ9JUKpJbbeOqD2qmfneZb6PwRfLgO8G6zYk5RXmzmKk6+C+XOg5o37C
# data XNfClZ9WGVaZGlOJ1hhreRzO2gwfzasX4KCg+i90QQn3Fajfwzs7kO1ecPMM9L4F2vWqk+pBdRDO
# data edbKA0Mr4J5lcMO70Onj1k2MeRuYSrS+aO1CTuM4fjtw7QPDd1sbVR1yGYaCj7CXBc9lWlehJarU
# data GuRqGXd9CpofZ7y1aI9HGWcfxw+o55DWIN8fhkdOAsEjzJ6mpe4ZaxrpGlLrrResPWDnd+opeHEb
# data XJ8K3DXqLqQsi3NbrS/AnfdA/ZPg9BmLVaEHnwejP+L7AeshtcS417Guo+o3HPkpMCZaL1sH1Vpw
# data k6ZeR4P8M7rklPob4E+ytkONJI4XQ7t96mWweRCtMQqFfwH0L6k0xhyE+/8aLs+yngOrB9QRqwp9
# data tcPaC+YOWJb6N8Y7AV89ar2ARDjoUQst28Savqp2WtdzbRbaRPjuH9QP1YvWAfUGMiuc8yM4dKd1
# data Ahx8Gg2cwNjPWvdYq5XFGtch/1vBSqe6xzpqvczde5Gn26Hs59GPvYzzGWsD68i0qtEhn7OkHnG/
# data +gr88WU46QYo2opc2OpG69vWz+GWTaqDub4EvxezwgTG+Qk83woXnwTHG9ElL1hvYIVeYe40OPEp
# data 4Euzvqf+hf0A+kfqTnvRKxbwVKmvqk9Yd8IJy4A5X22Bb76kjnMmBcr9HGkogUcs6PxBrrkbbf2W
# data uhnp+TXYPwgvTCMhW9RHVbz1KtD+Cmn6gipkjAHmTle3InvPW9/A3uQx2hjYKuD+HWgB0d15jPEx
# data bMq18NdxVvMZVvVt9QF4+L/xs9n6T+iWwyp2wy0/UV+3toG1g9Z5ZG+zNQk3HFRH4btE5DCArvoD
# data f3+vXubIbdZL4OQAPHME7B0A5pNWE3LzFpjPsj4Md+5WH1FrkevT2JkaKJrDt164dCtaKRuOP8/3
# data DdZ+tNgG5PcGNPNrSMSX1BfVPaoVnhplLXuszaz9WbjhBetbKgBkG1W1+hx8vAF+aUA/vc6xBHA3
# data A1/fBO89zXYZWuWo+hmwfppxH8KuZIGLfwayT1r12IKtYOhXrOFtPe5GKHqNWo+Ve9baonqw0Hep
# data FdZqOOpjrO8BVh0HtWbRkXFWApzzGpLSr45b+6wfIHHYH7gjDdx+AGxfZQXBTBU4FB9kBZK1D13V
# data DJ02wgvboVOAGb8NPzxgrUGCnsNOHAPerwFfAxTfjhz0gd9nkd8fw8FPwk357H+E8c7CrcnYrQ3q
# data Fvjkn9Q/ckUO0B5XX7KuRQt8k7n3qWlgkHUEGbtAfU/9PfAFwPNu8B6AVn+L1H5VLUKn34LvEDDn
# data Q+NlWIfN1k3Wv3HXWdYZQo4OIL23AW2IM4/C0c9Yf8HxS9CrF87dbP1fyGMJsrweXvsuczyKnXxX
# data a85PYSE+zrh/ydyFqh2+jeO6h5DPfdYicx8E/hvASTx4DbDqTzLTDq0Zfg2172D89WDg8+q/qx+A
# data 623ohJusv2OUafVFoMmHp2vx0ELWA2oVK76OVezEilzDmg+ClW8hVZfgizi0cojz1yLP30U/rWb1
# data 6eDgdusDajme4wl01NfwF5LAyCYgPoDFWYYFvhX6PWWJVn4ZqBLRUSlAsxNf404sd6PCkwDeIJh5
# data FW2+j/WksvrfAettWJWtSGU6n5fVA/gLy6ynscW346/eAl43W0WMc7O1E5nMYbTPWc+Ar0SkawC8
# data P4NW3Q8EL4CVSuhUwPV/h9a9AQkPY+fEE9oKXP8u9t/KQAbwk7AF2/iEkZr10O8AvBKwVvL3GWB8
# data GyqXYpfexf/YAc7bxSdAxgKsZy/rGUY2DqETv4+EbIbT5qH500hcFjYmpE5Zl6BlAA9uL9LcqdrA
# data +nJGvJ+x89AKO+Gz5dZHsakH1Ua0gWj726Dv22BJNOByzTkPAu0dWKpvMPYGJR7rSvD9NBosEb3w
# data DpAnsqrb8BaD4mtiF5/gbAGcswx7fQfWdBkr3IzXvA4JttVXrT7gexnvIwvOewits826Gk8bPY/+
# data PsoaXsWy78MvmoW/xdfeha8jWuZneFh7gPJljfGXwGsQXXY9Z/ET8Qi2ohviGTOCbvke1mUfccMe
# data oNmLNIlveT1YiiMGSECaAkDRAYU+qFrUAD7eLuzJC+BDPNBEZirH2xBa/AN/r9c+NPzEFfvUCTTc
# data euB6FYqcglsL2dtkXY8d+o1IKlg4AleOoYlf0VrrJiTzYUb+rPo4nPcr7hSp8Rjzi1z/TaKWexnj
# data ITRehkQPahxttg++aFNfx6feBlYC1hnOPgcOT1lfx1aIrt+toXqE2a5CNtda9/LzAPN905pDM53G
# data 690KjpZb51hHFpbrZ+iR3cBbjkY6jdeyHFlegndXqS+Am2NosX+EX2wodgrd1gffP6T1x6/A+EHi
# data i8Ng87d4nHno3gPWfweeZVx1Bo7KBKf7WWs2cCGt1j+pDPUEPLoZOBKB/3+h73cowUC5ugWpPowO
# data Po+vuY3IIJWxXkH+l2OXmjXEL8PP/zee3FPo9u9Dvevg1iAwPIJPdzd42oTuvZ9VntKY2czdG+DA
# data m7AZ1wHfTcRKSejgJ6xscPZBMP8Od70NBgPW95VgTORhPzD0aM3cjCY4iK/8Niu5FS/xNXWvNcs6
# data yhk5AU75BFbiHbTAcjTEW8y+gu1meOWDcOlfIY1DeBHfYdTn1AEd8+3D0lwNP9+lfdPf4Ev/Bul6
# data S0mUk8vnWaQoH80xptZA8VP89GJl78HPLEJDnmK9t6PdPosf8jRy/lXizg1AUQd8WVYLM34STP89
# data 3vEX1V9gofchATvwh+5i5C+gU6+SyNZ6xfqa9Rgx5wl4NQIX1hFb/oaZroGWN0B5sZQ/QHc9QwT3
# data fcY4A+fejqT9DJu9j7EdVnVYYiAkeQMrDeNtuczyITTaKLAnECv9Av8qBYjE9pyCyn9QX7CSrEr0
# data /1/CFz9CQg4B8W+RtwZi0EexpJfAyGqipteRDdFMQbBsgb0HkX+JnR9Cn28lpnoY3shFH14Fpm9G
# data 75fAkZ1YiRzxWVjBoPoQEOGTMfOPgHkHOmk7WHtU/U8kK4iF/V+s4Hn02wRS8UWuqlXfgPce5K4H
# data 4KkPgfvDwPYwvJKEHZNcwTVWvvUUnt/9aLED2JZniFC/DA8Uc/dGrnkef7UdzywOKl8E+i9D02vh
# data hQehRw7+3vPY709Yv0S/fRiavQ1/MA4ycAvU+BB24ZNAciOaMJ24935wn4Xf8QPoM4AmyFNvwrs3
# data oDdTVRH2/4too3fA7oPq29bPGGlM3Qcm9mNVb7JuVuK5/Q4qfohZc+HuzygXHjtifcAq0P5gFnzz
# data NNhItJ5FW+0GzwfR8q9C8e+zmi+h7UJI7fXI/X71cTzFkPaJ3uG6fUQY6UC6Bw5oJzoegGN2WSfB
# data RAH37WPFxO1oBTQPErQM/ZVB3DVObPGUVQhnhK0RrS8lz/FhsFsMLEexA/uwiq3MlgqvNKHtDlt/
# data Aeecx9v6PBHJX3LPNsZcax1hNfFEAotoo0zGDzD633LNy/gkX0A6C7C16FCs7/OM8QrjbYLvP60k
# data WryTNReiD37P3yPM2w9GnrLEa4uz/h948G/glyAcfg3csh6aiC59muv/G7rmXXglAf/9ZqzNrXBA
# data oXUI7F1n/Yo1vwtdT1odQP0FpP87jLAZyn0E6YyzzjCCRDh7iUqS0F778R1ugoN70VWfxXP4ONy4
# data hbvi0A0Posv34/t8Tx1DS+UTvT2HZ2kjecvhmCA24wbm2A1EJ7FCH8ECH2UV67j3qCX5lbuQ373Q
# data sR4bmKX9mGzu2Y71vxFO+CFzv6Us6xriqu3AfgSpTbN+Ac1vgwo5aOIfM9MIMi5+dRbnPg7tsiyJ
# data +cbQP+3M8wUo14vM7oReZ5BjySGlEdMdwHe6BMSZ4PUrWNzNRAgf4KcEGUWG4PqXkati7VmetL4G
# data HO8Q+x1RZ7HM98BTD8OV/cSzi+pqPLsQmL4ZP0+wdA/afxd43AWEw3h3b6lkrsnTFmcdNvxTxLw9
# data wJ6Jd/ck+DgAVbM4FoZntyBjU6zyeTjyVvyR1VBkF5K4At7uUT+Bh55inBX43eV4JfF4Mv+G5m2H
# data p+5U4mntgqZXW2E0z9Xwe5q1irvvVyNYndValu8Bc6ehUi72+gyYOQV3FOCFrACyO5DcbVYmFIlH
# data borglv2seQOj3YUGfgLsrQCr2BT4+nd4aV3I8u/RqLfBP28Tk7+sc2dLwLJN+3qNxK27mV8yibeA
# data 01NYI+Hqt/DIHtKR3Q/UvVDjAb59Ds4Vn/jX2K8+rcOIh7TOX1KP45tsQKce1LnG18DBFua4XsnP
# data DXzmoflrSN1aVvpx7shBtp4G0nfhCdEOc1BA8q+PICMrwfg+uOP3jJnC3KIRq7Cs4xw5bN3JTwJy
# data 9BDQ/ifaSWTxNnDyFvyfKn4BsQyeIVpjKxHYq0D0TSKlIH7IY9aTXPUkGuwAeuUgcdOtUGQbM7+G
# data 3vwumPhn+HoRXpechsmInmL9cZZYI7gaaiUyayZaLQNtsIv5/0Cs8qrqxivbr77FKpfBUb+AoyLg
# data /S00yBko8BT26/tYvv3A/VGiC4lLp+CCT6GJCuHuV1jnfiLPIHp4GxQ8y9nN2ns/gUX/Ct4+3iq4
# data fxld+6i2LyNI4NusUXKnudYtjBDk2F/CKf8ABk5gx65GQrZxx9PgvANsSuyWwpiLRK0/R85uAZYd
# data RJQl+Pf3M4d4533M+Dj3rFcfhT53qBuRoCQs6zNweio6KteSvOQ2NMBbcNQ6qPg6UrkOrCy3boA+
# data 4tm8AH1Pg9fVQPMsXPM9aHYQKxLCB87RUd6t/JwBmnfhkDTs2OPWY2ByM3rqKaicyB0OUH7d+q76
# data F+44BU9n4EuFGG0TerlZiZfzLLMf5OoRdCsRB9Taxlp+h1Xai//zl+B9NRhbgZXYoCO4LP5+xboP
# data fkyGbyUfN4v8jCOTl5RYx/XM82voNYZ97WWmm6F6O/Ac4Lo5qBGH3L0MJ8azdsGSC/bHsAqd3PsF
# data dMoZvOw4tM1deEZEYGDmV9wv2vODWG2Rkz61Ei38SSThOPHk0+Dyafg2npU/iRVI4uhVUPfj6q/x
# data 0F6Bf45axVzzEtK23ypirnuA6gtotgr4NQts/QbowswewXNbg3U/g17doMQn/hJr+RL+wkNw1H44
# data qJNzz6JTdwHn81irdVjUD0LFTcC4l1FT4Y1UVvdXyN51SEcIX+5Z7rDQbk+B+Rxo9hk06D74XioE
# data 1zD+x/BpbmKMJ+HKqy3JX8eBq8N4a7NoiW3cO8B8z0Llo8SSu+C0a9BO96FNbbjBYn8fdu8qvJvn
# data rC+CzX/Vft8WvifCbX+PvvwhMtmJPL2m/dqDxIVv4xtvQ7ccZLZeMLoFTZrDnZXIwR/42YWu/QB6
# data /yU1zSiHsRR/DydfhyRu155tgOt/QWwQQvfeDjduh5vO4XkE0L+iqUqg/AvWl9HNveigv8XTO4pk
# data fx7++o76LDrwFrynU9B+DziYZ7sD7j/JTItonyxWVYjEfJCVsXI8TZHWp+CwALHCJqAtBqrH8G82
# data cf1mnReQ2HkDa7kWDVKFPH8f/XUSe/UtvNxEeO4Mcv8cOurD8MN/KoFqBD3Yh+UK43Gc1fWl87oK
# data tg5MD2m/zFb/Ac62IxuvA2s86/qIdSNa8AgjWUj//Wod4zxlSQwo/Ps0/HgTOvgx/J9DYF+k4MPq
# data A3jMW9Dpw9h7sQYnwcBHiURugLcfQrYfsG7jJ8G6A8kSjfYLibTwCm6FA3/CmtDM2G3x8nZxJh/a
# data iMSM4LmcRCYngHkX2LwbrEgd4Ou6ciL881O1CW04gCUqBhf/A0j3M+5VHJOKwCq49Qz8LlBUAdfD
# data jHYfuAiCu6fg/huhZQJU+ANX70dLZ4Ctx5DJGxgnC/97K1zcqQTza609SMn1cNVmMHS/jkBO4iUG
# data WMMBrPUniY8fEz9Siddyu/VV4rC1eC1Tuh6Xbv0X2uEFdMEZKGVx1QHm2ID+fIr1v4uMfgOv6ENI
# data 8NeB/Azfn4fnLCR8E/z7KeB/Gf38APQOECf/C5Q4gGX5C21RcpRkgp9FEl04/jto39fAyT5i6iyp
# data OHF0G8e/iyf3MDoyl8jsAJQ4yZGDVggcPIW0vcramuDmH+L3PYstOIUntB7ocsBHobqTK7YAw2vo
# data yHz4egvzPY/PN8+Yd4PXu/Hh/gYp/jX+xHewyO+AnW+ou6xcMDmkMzXvwuMr4LICtI3kKG+1xCd6
# data EA/A4kgQ6mzDBjYRZ01jUb8NtXOZ+QZ49NtEF9skcwSPo62AKh3Y94H5j+F1fQr+SYJLe8Hqw9B7
# data BZh7HV6QDO4260vA9Q5263G0TTz4+C/W8ytw8yi60UK3XkeUvAn8X8d8d8LJW1jdx6Dxr7huPdS7
# data Der8DK65Wn0Ci/wgmDyB/UiGkr9nRd+QWjCr2IYu+Y76DLZb8i29cOkybN0OXQvZR4yRZZ3Fbp0C
# data J/h9eEqvYp0etH7Nqk9ajyhZ643gZQydv43rxQJ/wJLYvxfpTMNXX2Y9go28EXk+zezfA75XGfUH
# data 4Pp3Sng2DioG+Zav8xLbLLHc43y/GZ/nKmK5LO66W62whDtlRonrn4eWNwLNB6xvYTP+g7v+g5hz
# data pcphrt+C4Y8h++/wQQasEFJUhB5+HF++Cso/hrcQgH4BfJJeZDADDhE9JnHwciT3cVYqtnq/knzw
# data VXwy0ZandJUlB05cD6/1wmfLWO1H8KFCHEmxJCP7Kc6PQoEdQPMNcPIHaN4kkoY03QLfXq8+C2ce
# data xh4sU5LRfNY6x8qew67maMn8PTQIqi9btRyRODmFtWxAAz8scyMnT8A5wEaU+q/IbjN2+3mt4+8D
# data nuuBqp3tr1jfX6O5j4CxMdayAUiQRzTup5HBNsaXyLQLGENY4au441NcnQGejD8Rwrt+mTP9/NwE
# data Xu6HS/LA0MeJdSRHdoqx1jLvOvzAmxnrqFUB//ySvW1QaAVyVwBGpDaZBQe9xfFdklOHbsugVADb
# data LNHlAey/aMImnUvbDE5W62rSc+pHzDaJRc5itN1Ysziu3o912YeVD8OB2xj3NBBKJmYFPHJA+gng
# data 8KuhXL36C2zHKyoevhd/Mg/ufpj4Zyce31645SuWVGWlTjjM5y1wtwbLnQxNN6NNbker3432+wMQ
# data ZOApjKtssFEF1sWHa+fO7ynJoCyztoPXj0kOXvuN4+x/H2oVKMman0TSn0cWeuHmHHyfX6NXupDe
# data e6wfomN34SPcZB0HurfRMi8DX4H1FBzwX1zxe2xYEn77N/FMpnTfwkHOXIXuyCRCzrIkZhS9fpwV
# data 7McXWmSeYebfy/4OSzFDPlTZBu4TmF96FbZIPZTtsJLK/Ttcez9rPmOJB5GGJ/ZBzu6STBo2ohLt
# data dkIiILVTfd76MTBL5PgFNPhhrNEydFonoy/Bc2VA76FDdqKJnoezlzPLw8z5c/4OY8lGod0viGv7
# data 8GjCcOk65hF9sEIqa6zlGqsbPJ6BKi+jlZ+DcvuRzc+zWtE3e5CF3cjxj7AO1fgEAaB7m6OFeHy3
# data Qvk74IVbodfL2K/rmGWN5aEVzhLFZEPHLO2pvUBELZG2VK0L1T+CwQZW+ZJ0oXA0pJ4kuvpX9X8y
# data 3/1qBljOEYMks/bX4dZ/kN4WOFO0ewRfYYP1d1CjD+58AE5rZcXPAqXA+RuuysPP+QraOs76idqh
# data Pgas4jnu077Ud4lb7rO+Qbw7zrzXQq1P4uuuk/oXcA4hqV+GF+LxKddbfboedsD6JLbmTpUM3/0c
# data XsziupNaap4Df8u5T/Zv4WcZvPAAMeNd+IYvs5UaxofVMTD3YUY6DRSfg84pcOq1SqRtJZjYhsZ5
# data CMx9B06/G29/OVr/RaQ8B00qa7oZHInN/jGaeBMWVTK4N6PJJKMyBwfdoCOqLOB9G12Wz4hBNPhb
# data YFf0yEeIqIP4hLv1NYeJS57B41iHbGxGs+wAis9rmCT3a8GRaxhb4qQqnSMKIEEHLOlGuh4tfZP1
# data EeQhrOsPYlHm0SHZ8Oc886yF874EVUeV1Lb+g1joBetFrUHXAuVtUFeyq2d1fHkbvHUteHsYz/QP
# data 3LOHVV9lSTfGGeQoG21xPVL4iu7/kAhqD7o2XtdRVlkvWDNKdJV0E1yP5DyC/uhVEnV9BsgWdWUu
# data EXlN1PZqB1Dl6mhyGby8A2lJhLKSW5sDl4UqR3cylCJ1+/AQl1ufZSWPoJNTocrTzH4QydkDJsPQ
# data 9S1dYb9eZ7/+Hew9jJ74sfqqhi1eR2M34PMErB3w5TXaP3xCuqjU/wK6zXjDp+CfbF2JbsYrlRzB
# data evRBOZJ4Ful18Kq/g425Gq5/mpjpFPgIqieQc7wS4pot8Na16JLrWHU7Z3rhgnh49ldKen/2Qb+/
# data RqOdgI/uxZP6GfD+BovTh5Wog3euh1JPw0UfwWN4RRXiieexjsOMGgSbXcB7HLgOYLW5EluwG06U
# data 3OC11hrreWb7HP7BDksyEfehmY6Cx0ww+3O8lV3YqFd19n5M/Q8k6m1gIdKCi6UGtozRX5GqAF7R
# data dut27aVJ7PER1nkDnHAT3HgcbXIUHbkP/nmMWf4TGqVBQ9GEFnZVvLxbLKndP8z8d/Hth4y5n7jg
# data jNUCX72An5Flydqz0RTiI90s+QQwsFd6M6ROq8SDk3rWN/DZsuD/V1l9K3BJPfZB4JWa/x/g+qNw
# data RTzQx8H/uyypNX0MuBKBaZ5tM6vcSFRxUa2GLzvQttuQmruhzu/QH+KpLkNaJbO8Dj9sCnm/g9XO
# data c9UdWlJ/had3Bthvkmyf1l7fgabfxi/oZcQSJPpd9S3rn8D+HiR/Bzh5xsrUPUEHrE+joySrihZS
# data d6CFT8Nbv8OXOUgM90FkLhtrG/nf7L31d1rZF/eftJ26u7u7u7uk6AWCBAhOkBDcilsKBGiBEEJJ
# data van7VKY+baduU536VKYu0860ndp3k0+ftb7r+QueH+4769UT4HLukX322efck1WILcnQLn/BPetV
# data RX2whgBr2Agr0QngtXtm/Q158aE2WbD+WAf3T1RFOPMh77bgqXdD/UeBrQuh1kqwiTqQSz/o07FQ
# data yskwm/wDlqcFu8KClRTDe7ACgHE4FO7jgLhIAq0K/g+u8UDP50D0BbMLXPcV+shTtePZFmrEgxz7
# data Zfb2oD+08F4l2A8f/HFvyCOzZ52JzW2ZdUbm9AF4My2MuWrg296B/Wae59qyMj7kIYxaGqzRKNDP
# data u2DcZp5IE+EumT1+JYxOH+SnhDGhg1KYIC76CrFiphVTYOu9oX69qyKGnlWxsyGzWwTRhaTqDvps
# data OtSvY5YF8vZW7VR9gH+ZYAMLIGbsBZFoACICc7Y3+0/oLyfY0uKqlVsPyGka1B78diYah5xOVcX+
# data mT0LAowrJozMzPO2XOh5N8xzdCjZEZjtToKX6Qf2kAcjInPq6wi0WMaWHVknoDcVcPflVWdh6ODd
# data 1dD7AojsZ0Mb9M7K7EBNAR9jgrHLh9V8Zo7tBGsQMoyok2ABjeDfehnvAW3eGiJhDMTsXeHbBhjB
# data Q7PfVEVKZvCUOChhfchvLKzMU2BF+zP7wGAnhdBL/3uOuQnGdmbuo0PZvkCOy6C1KVVReGfo06EQ
# data YzyDNlwGcRcFYuDGML/RYQ1flJ2ZRRkwHtrDLKyEOnlhnqRATzCq1kU+iGIyzxzc2RthvMBaNdsH
# data EXgdWPdk7MmQPRgi3n9hPsrszEyFkjytikP+d1KvEmZIiJSzyqDXPsO43A5xvwPmjIbwbuZJhA3G
# data 0XqYuftmDc4ekmWEb2TOPtWFdvBAraZmzgTACOoP9/FB7i+z6mSPgu9PhNjiHXzjBozTEVkNYKU9
# data OatD1V53Drz2QD+MBE+V2dXeBGOqM8SImZiHB9Y1H2owC1aUNGjDXBiZ1iq7rAcWLgD72A42mHn6
# data rYe2q4So+z9o7YLszMm5b/CZu+rp5Hrw2fWgtaWZHeLMDiG0QqZ9n8EInw+rxe1w1SbwDJmzbI2q
# data VqmZnx4wCodAuqHqWRu/apTIIHbKh5m+OHPWF2xXDt/M+IlZ2Zn9uDFQDn+Vt8DB/NMCai8HT595
# data bt8gs3sB47wP2NXwTPQGq/JcGHEtISKcALX+UjXbjqraxyiAGmTOFckgviVDb5ggv+3QD5k5ZHfV
# data GZ0c8PgDIIVVF8TPZrCbiRnfA3H8YLDkvOwa0JKZGvnB3zSE1wQYNUehXixY4XMh0t4H/ZqCqAUB
# data X1cbRlDmeXghWMMXqH1z8PD1oDReGFWZc9N8WI8ZsjNR+wqoWWYfTZSd8X5MGBkl0BaVMNNlzk7J
# data wO57gKXOhtGEAX/bsOqUQ1ewqRaQ12aYs3kQN36BUf0MeowFdgr2ClGUCGbBqTCvFkJv9gM/vxJi
# data wPHQfxiIZ3pCm7gh7kjA3L0qK/NU7hqMhsEwx47ISoPN6SEHBGbIbxDlDoN4vmVmZV91wpsK0QYv
# data O7OyN0I91mcVV9n9Z4hz58HoOQUtVQN+6kGfQ09Cu+igbBoo6Yaqs16Z2JIAo/1Q1l0Y9XTIdwi0
# data ZA6MKSO0WD2I32tlZdr5E7QAeLGsCLSlNWtC9i2IcPjwfT0ggCh0MdhAS0iFsBY8De1jh5UpL3ss
# data jJXN4O3+yTxFACsYDB4/c6ptflbmeRgOrugJLc2seoI9HlZk06Alw+BxzZm93KyZEG9mzt2y4X0W
# data RIL67OZVZ687Q1QwDHwfG+IKM7QFFXzGCLDKGFjYoOzMCqof9BETLIacPSbrZ+gPYvYWiJDAP4Hd
# data rYCoNvM3I/+CPWeele8HrzUJyp/OzMIwdw0C6y2G8R+Eej6DmsyoGt2HYSx9hDz+hcgAAzPoB2if
# data uVl9wVqywYMdhLkcgX9PwshkZWWesN+Ale4WKENtKK/9x8rgF8g9s5s3BeaVjP/O7KtmnhfNq/LN
# data IyHvyXDPVWA36zJ7YPAdLFjVoaxu4AHp0HKzswdmNcj4f/AHDoioI/CZEtpOAp8Mzj4OMywe2kkJ
# data NQlAP6zI/PUAROWZdbulylIzc+rXrApYjSphtfMd7DCz0pkH/TsPVhf1oGREiIfYYCFeKKEL/FsW
# data eMx6VR5kO0TkPWAUbYM6uqB16GA3DTOrePAI/aC2IijVM7D+QdC7m2HcY7Iz+y+zYDSaYQSzoVWW
# data VJ1I7QqvcmAOhPg8eyC08TkoDawwsjMnszIrRJgFwP76QUtNg9GRWVfiofyVkGcmusyclbNBL4+D
# data Mj6D9raCdSBgUZuyuoN3Y2dnQ8m2g2U2At+ViQIyP1OhZxaBX/oV7IwFowOfnTkFwgBPUQ3SDzBL
# data Zs5b1YG7Ns48FwCbnwWetzArs2sxHGYaNqSZpwwzIMdC6JGeUAZK9ozMnj14+VoQNSignNuhhC2y
# data Mk++7NC6+dmLoQffZE3OLqz6fRS0vjUTi0FL/QIlagpza2fwuW/AvsnQz43g7n0h1msCPwiMlIFV
# data J6rbwFzKhTJkooxhsIrMgXLxIX4iQJkccFUdsEVWNg7WOVgYF80za0EoySWIOTAwH3eEFofoG/pr
# data C4yDTDTQBOaT87A6XAKjAwt+jQhRZeYUJBXy/Arf3gGzc++s3lV/eeCFkTU1+04m8ssGHw9XumE0
# data 7gbv87IqeqZnl2Rl9n8WQz+2gfcMsLadB954C1hTm6p95WFQQxP0FhZaagJY1BTwbXKYDVjgLxfD
# data amZbVubU4BywBybUOg3jcAzEBtkQedpgdv0GNtwM5oONmacVWZkzmkugXj9BGx+sOne4Hua3WVDu
# data k/BZ5uQ6ET7LnGbbDtZaB+4yBL6ROcme+YsNN7RH5vwcF0q+Dvo48xcbY7KlYDuZE9H/Qc95wYrS
# data WV2q/k7kKljeQrgis382Hdb8mb/ZyJyca5zVDOqXmdfF4A9XQ5nx2U2hVY+DxUqgzpk5qBIi6EDm
# data xCV494cwb0JJoPaZMwG0bEZVKwugVXuDz8dB9EgGe9wJkWldKFEQ7p3pPQx4qHkwNo9mVQNLfAEz
# data gB7ez8zWB8H686p20/NhxtsCvsOdFaiyvHyYHcTgyTIr9hKYx45UPfVrDyXaC3fMnH49CRGBGe7U
# data GUp4NUsFfXQSZtp+4H8zf6/yFdqgEnqiTdWZ4IxPOF5VzhmwLhXAWM48ySDBtfPAAjN+6AuMA2V2
# data 5kxzr6r4azO0eKbvolCaIXDHudmZpz1O8EvCbHAhmGxMdUwtTG1MHUxdTD1MfUwDTENMY0wTTDNM
# data c0wLTEtMa0wbTFtMO0x7TAdMR0xXTHdMD0wvTG9MX0w/TH/MAMxgzFDMcMxIzGjMGMxYzDjMBMxE
# data zCTMNMwMzCzMbMwczDxMDmY+BoPBYnAYAoaIQTBkTC6GimFg8jBMDAvDxuRjBBgxRoEpwqgwFowH
# data 48MUY/yYACaIKcGEMBHMIsxiTBQTwyQwSUw5pgKzFLMMsxyzErMKsxqzBlOJWYtZj9mA2YjZhNmG
# data 2Y7ZidmL+QVzEHMIcxhzBPMr5ijmGOY45jfMScwpzGnMWcw5zEXM75jLmCuYq5hrmOuYG5jbmDuY
# data u5j7mAeYh5hHmCeYZ5jnmBeYN5i/Me8w/2D+xXzAfMZ8xXwHM62DrYttgG2IbYRtjG2CbYVtjW2D
# data bYtth+2I7YTtjO2K7Y7tge2J7YXti+2HHYQdjB2KHY4diR2NHYsdj52AnYadiZ2PxWCxWBwWjyVi
# data SVgKNhdLxdKwdCwDm4dlYllYNpaL5WH5WCFWjJViC7EKrAqrxmqxJqwZa8FasU6sC+vDFmP92CA2
# data hI1go9hSbDl2CXYpdgV2FXY1dg22ErsWuw67AbsJuxm7E3sQ+yv2KPYY9hT2HPY89gL2IvYa9jr2
# data D+wt7G3sHexd7H3sA+xj7BPsU+wz7EvsK+xr7FvsO+xH7H/Yb9j6uAa4RrimuOa41rg2uLa49rhO
# data uC64HrieuN64Pri+uP64AbiBuLG48biJuGm4WbjZuBwcBofFkXA0HAPHx0lxWpwOZ8JZcFacDefG
# data +XBB3ArcKtwaXCVuLW4DbhtuL+4X3HncVdwfuMe4v3AvcC9xr3DvcP/gPuNq4mvh6+Gb4rvgJ+En
# data 46fgp+Gn42fgZ+Jn4+fg5+Hn4/F4BE/Ck/E0PAPPwfPxIrwEL8XL8HK8Al+EV+HVeA1ei9fh9XgD
# data 3oQ34xfgbXg73oF34334YnwAH8QvwsfwcXwpvgxfjk/hl+KX41fiV+HX4zfgN+O34Lfit+G343fi
# data f8bvwv+C34ffjz+EP4o/jv8NfxJ/Gn8Gfx5/EX8Tfxt/D38f/xD/HP8S/xr/Bv8O/w/+X/xH/Cf8
# data f/jP+C/4r/jveAhrCdUI1Qk1CbUItQl1CQ0IDQlNCE0JLQmtCK0JbQhtCe0IHQidCd0JvQl9CP0I
# data AwgDCYMJwwgjCaMIowljCGMJ4wgTCJMIkwlTCFMJ0whzCTmE+QQcAU9ACGQCg8Ak5BP4BCFBTCgg
# data FBKUhAUEK8FOcBB8hDBhMaGcsISQJlQQlhKWEZYTVhAqCWsJ6wjrCRsIGwlbCdsI2wkHCAcJvxJ+
# data I5wknCZcIFwiXCVcJ9wlPCS8IXwi/Ef4RvhOyCL+RKxJrE1sQGxEbExsQWxJbEVsQ2xL7EDsTOxC
# data 7EbsSexLHEgcQxxLHEecSJxEnEKcRpxBnEWcTZxDnEvEELFEPJFAJBJJRDKRQqQRGUQmkUVkE/OJ
# data HCKXyCMKiEKimCghyomFRAWxiKgiqokaoo6oJxqJVqKD6CK6iR5iMdFPDBCDxBgxQUwSlxAriMuJ
# data K4iriKuJlcS1xE3En4m/EA8SDxOPEE8QTxJPEU8TzxDPEi8SLxOvEq8RrxNvEG8S7xLvER8QHxIf
# data ER8TnxCfEp8RnxNfEF8SXxFfE98Q3xL/Jr4j/kP8l/iB+JH4ifiZ+IX4lZiNVEdqIDWR2kgdpC5S
# data H2mANEQaIY2RJkhTpBnSAmmJtELaIR2QjkgnpDPSBemG9ER6Ib2RPkg/pD8yABmIDEKGIEOR4cgI
# data ZDQyBhmHjEcmIpORachMZDYyF5mH4BACQkQQhISQEQqSi1AROsJAOAgPESAipAhRIipEg2gRHaJH
# data TIgZWYDYEAfiQjyIHwkgJUgICSOLkCgSQ+JIGZJEypElyApkJbIaWYNUImuRdch6ZAOyEdmMbEW2
# data IzuQ3cgvyH7kIHIIOYwcQY4ix5HfkBPISeQMchY5h5xHLiAXkUvI78hl5ApyDbmB/IHcQm4jd5C7
# data yCPkMfIX8gR5ijxDXiKvkL+Rd8h/yBfkK/IdySbVJNUi1SE1IjUmNSE1J7UjdSZ1JXUjdSf1IvUl
# data 9ScNJA0iDSYNIQ0jjSKNJ00kTSJNIU0jTSfNJM0hzSXhSCQSmcQg5ZN4JD5JQBKSCkhSkowkJ2lI
# data WpKOpCeZSGaShWQj2UkOkpPkInlJPlIxaSHJTwqRIqQoKUEqI6VIS0gVpDWkraTtpJ2kXaQ9pF9I
# data +0kHSEdJx0gnSWdIZ0kXSZdIv5Muk66SbpFuk+6S7pMekB6SHpEek56QnpGek16QXpP+Jr0j/UP6
# data QPpK+kaCMIBcm1yHXJ/ckNyI3JrcjtyR3Incjdyd3IvcnzyAPIQ8lDycPJI8hjyOPImcQ55PxpAR
# data MoWcS6aSGWQOmUcWkcXkArKELCUXkbVkE9lMdpM95BJyiLyYvIK8mbyLvI98inyZfI38B/km+Tb5
# data Dvku+R75PvlP8kPyc/JL8hvyW/J78j/kT+T/yF/J38jfydUpNSg1KbUpdSh1Ke0pnSjdKL0pfSh9
# data Kf0pAygDKYMogynDKGMoYynjKBMpkylTKbMocyk5lPkUDAVLwVHwFAqFRqFTGJQ8CpPCorAp+RQe
# data RUARUcSUAoqEIqMUUlQULUVHMVHMFAfFSXFR3BQPxU8JUBZRFlPKKUspyyjLKSsoKymrKWsoaynr
# data KRspmyjbKDsouylHKL9STlPOUc5TLlEuU65QrlNuUP6g3KbcpdyjPKS8pLymvKd8pHyi/Ef5SsnK
# data rZZbM7dWbr3cBrlNclvktsntmNs5t0tu99y+uYNzR+ROz83JnZ+Lz0Vyc3OZufxcSa4015Jry7Xn
# data OnPducW5i3IX55blJnPTuRW5lblrc/flHs49lnsx90ruw9znuS9yX+W+yX2X+2/up9xq1BrUWtQG
# data 1EbU5tQW1JbUNtS21PbUTtTu1B7UXtQ+1L7UftQB1IHUQdQh1OHUUdTR1DHUsdTx1CnUqdTp1FnU
# data 2dQ51HlUDBVLxVMRKolKplKouVQalU3lUPlUFVVN1VL1VAN1AdVOdVCdVBfVQ/VSfdSF1CB1EXUx
# data NU4tpZZR09QV1JXUVdRK6lrqOup66ibqZuo26h7qL9QD1OPUU9TT1AvUi9RL1N+pl6nXqNepf1Bv
# data UW9TH1AfUZ9QX1A/UT9Tv1OzadVpNWg/0WrSatFq0+rQ6tOa0JrRWtPa0zrROtO60XrQ+tCG0IbS
# data htNG0sbTJtNm0ubQ5tJINBqNQxPSCmhqmoampeloRpqVtoiWpJXT1tG20bbTdtJ20w7QDtOO0E7S
# data ztAu0S7TrtKu027R7tHu0x7QHtOe0p7T3tLq0FvSW9GH0ofTR9En03F0PJ1IR+gkOoWeS6fSaXQ6
# data nUHPo7PoHDqXzqPz6QK6mF5Al9IV9CK6iq6hG+kL6Da6ne6ku+huupfuoxfT/fQAPURfTI/RS+kJ
# data ehk9SS+np+hL6Gn6Uvoy+nL6CvpK+ir6avo6+nr6Fvp2+g76TvrP9N30PfT99AP0g/Qj9KP0Y/Tj
# data 9N/oZ+gX6Jfov9Nv0+/Q79Lv0x/SH9Gf0F/R39A/0j/R/6N/pn+hf6dnM2owajLqMOoyGjGaMJoz
# data WjBaMloz2jLaMzowujK6M3owejH6M4YwhjNGM8YwxjLGMcYzJjAmMiYxJjOmMKYyZjBmM+Yw5jLm
# data MTAMLAPHwDNIDCqDyWAz8hlcBp8hYMgZhYwihoFhZFgZdoaD4WMEGEFGmBFhRBlxRikjwShjJBnl
# data jBRjOWMFYy1jPWMDYyNjK2M7YydjF2M3Yz/jIOMw4yjjNOMS4wbjPuMh4xHjMeMJ4xnjJeMN4zOj
# data Wl71vJp5tfIa5jXPa5nXLq9jXve8nnm98vrkDcgbmDc8b0LexLxZeXPz5uXl5OXm0fPy8sR5kjxp
# data XmGeOs+RV5a3JG9X3rG8s3k3827n3cm7n/dn3qO8x3l/5T3Je5r3PO9V3uu8t3l/573Le5/3Ie9r
# data 3re8bGY1ZnXmT8yazNrM+sxGzMbMJszmzBbMlszWzDbMtsx2zPbMDsyezF7MAcyBzCHMUczRzHHM
# data 8cwJzKnM6cwZzBwmwiQx6UwmM5/JYSqZKqaaqWXqmUamiWlmLmBamTami+lhepkLmX5miBlmRpiL
# data mVFmjBlnljLLmElmiplmVjCXMlcxVzPXMDcytzN3Mn9m7mLuZu5hHmCeZJ5iXmReYv7OvMq8yXzC
# data fMZ8z/yX+YH5H/Mb8zsz82ClGqs6qwarNqsuqx6rEasJqxmrBasVqzWrHasTqzOrB6snqxerD6sv
# data awBrEGsIawxrLGs8azILxyKwiCwSi8yisHJZeax8FofFYwlYYlYBS8qSsRSsIpaKpWMZWCaWmWVj
# data 2VkOlovlZnlZPlYxayHLzwqwwqxFrBirlJVglbFSrGWsStY61kbWJtZO1i7WPtZ+1q+so6xjrOOs
# data k6wzrLOs86wLrIusS6yrrGus66wbrNuse6z7rIesv1jPWM9ZL1mvWG9Z/7A+sj6zvrK+sb6zstjZ
# data 7Grs6uwa7J/YNdl12Q3YDdmN2E3Zzdkt2C3Zbdjt2O3ZHdid2V3YPdg92b3Yvdl92H3Z/diD2CPY
# data 49jj2ZPYU9hT2dPY89jz2Tg2gU1iU9k0dh6bw+ayeWwhW8QWswvYEraULWMXshVsFVvL1rMNbCPb
# data xDazF7CtbCfbxS5mB9hB9iJ2lB1nJ9nl7CXsCvZS9gr2anYlez17A3sjezN7K3sbewd7N/sX9j72
# data MfZx9in2afZF9hX2dfYf7Fvs2+y77Hvsx+y/2E/YT9nP2S/YL9mv2K/Zb9jv2O/Z/7I/sf9jZx7A
# data 1syvnV8nv0F+w/xG+S3y2+Z3yu+c3y2/e37P/F75/fIn5c/On5ufk4/Jx+eT8vPyOfnCfFG+Il+T
# data r8v355fkR/OX5K/Jr8xfm78hf1f+gfwj+SfyT+Wfzr+Yfyn/cv7j/H/yv+fX5NTm1OXU49TnNOA0
# data 5DTiNOY04TTltOC05LTitOa05bTjdOJ04XTldOf04PTl9OcM5AzjDOeM4kzgTORM4kzmTOFM48zi
# data zObM4czj5HDmczAcPIfAIXIQTi6HzuFyBBwhR8wp4Eg4Uo6MI+cUchQcFUfLMXDMHAvHyrFxXJxi
# data zkJOhLOIs5gT48Q5pZwEJ8kp51RwlnKWcZZzVnJWcSo56zkbOFs5Ozl7OL9w9nH2cw5yjnCOco5x
# data jnN+45zgnOSc4pzhnOWc41zgXOL8zrnMucq5xrnOucH5g3OTc4tzl/Mn5wHnEecx5y/OE85TzgvO
# data S84rzmvOW847znvOv5wPnC+cr5xvnO+cbG41bi1ubW4dbkNuE25LbltuO24HbkduJ25nbhduV243
# data bnduD25vbl9uP+4g7lDuGO5Y7gTuVO407gzuTO4c7jxuDnc+F8PFcnFcEpfJZXHzuRwulyvkirky
# data rpxbxNVydVwj18S1cR1cL9fHLeYu5Aa4JdwQN8xdxI1zE9yl3OXcFdxV3DXcSu5a7jruBu5G7ibu
# data Fu527g7uLu5u7l7uPu4B7lHuce5J7lnuOe557gXuJe5V7h3uPe597gPuU+4z7kvu39z33H+5H7lf
# data ud+5mT+nrMb7iVePV5/XiNeY14zXnNeO157XkdeZ14XXk9eX1583gDecN5Y3gTeJN4U3nTeDN5M3
# data izebN5dH4CG8XB6TJ+SJeTKenmfgGXkOnovn5nl5Ed4iXowX55Xx0ryVvLW8DbyNvE28LbydvF28
# data 3by9vH28Q7wjvGO8s7xzvAu8S7xrvOu8O7w/eQ95j3lZ/Dr8pvzW/B78fvyB/EH84fwR/JH80fwx
# data /HH8ifxJ/Bn82fw5/Bw+lo/nk/hkPpVP5+fxmXwOn8sX8CV8KV/BV/LVfB3fy/fzA/wwP8JfzC/l
# data l/HL+Sl+BX8ZfyV/FX8Nfy1/PX8jfzN/C38Pfx9/P/8w/1f+Uf4x/nH+af4Z/jn+ef4l/lX+Nf49
# data /p/8R/zH/L/4T/hP+S/4L/mv+K/5b/hv+f/yP/D/42cJqgmqC2oK6grqCxoKGgmaCZoLWgjaCDoI
# data Ogk6C3oIegl6CwYIBgmGCIYLRghGCsYLJgqmCKYJ5glyBFgBQUAUIAKSgCygCGgCliBfwBMIBCKB
# data XFAoUAjUAq1AJzAKLAKHwCXwCgKCiCAuKBUsEawRVAo2CXYI9ggOCG4IbgpuCW4LHgueCt4I/ha8
# data E7wXfBB8EnwRfBN8F2QJawvrCOsK6wkbCBsLmwtbCFsJ2wk7CDsJewp7C/sK+wn7CwcIBwmHCIcL
# data RwjHCicIJwunCqcJZwpnC+cIc4QYIVaIE+KFRCFZyBAyhSwhW5gv5AtFQrGwQCgTFgoVQqVQJdQI
# data dUKz0CK0Cu1Cl9ArLBb6hWFhTFgqTAiTwpRwiTAtXC5cIVwlXCOsFK4TrhduFG4WbhFuF+4U/izc
# data JdwtPCz8VXhUeF54QXhReEn4u/Cy8LrwhvAP4S3hbeEd4T3hn8JHwqfCF8LXwjfCt8J3wvfCr8Lv
# data wizRT6JaotqiOqK6onqi+qKGokaiJqJmopaiVqIOoi6iPqK+oqGiYaJRotGiMaLxogmiiaLJoimi
# data qaJpoumiGaKZotmiOaK5ohwRRoQT4UVEESIiidiifBFHxBXxRHyRQCQUiURikUSkFmlFOpFd5BS5
# data RR5RSLRYVCpaLlotWiOqFG0UbRZtEW0X7RQdEh0RnRSdFp0VXRJdEV0X/SG6J3ogeiV6I3or+kf0
# data SfSf6IsoW/yTuJ64gbihuLG4qbiTuLO4u3iAeLB4uHiMeIJ4kniqGBFTxDRxnpgpZou5YoFYIpaL
# data i8Q6sV5sEJvFNrFD7BJ7xF6xT1wsDoqj4pg4IS4Xp8RrxJXi9eKN4q3iHeJd4l/Eh8WnxGfE58QX
# data xJfFN8V3xffEL8V/i7+Kv4vrFrQqaF3QqaBLQe+CvgWDCoYUjCiYUDCxYHrBrAJcQW4BtYBekF/A
# data LygqMBSYC2wFroKSgnBBpKC0YGnB2oL1BRsKOku6SLpKukm6S3pJhkpGScZIxkomSqZJZkpmSeZI
# data ciRUCUfClfAkfIlAIpQUSAwSk8QssUscEqfEJfFIvJJiyUKJXxKULJIslsQlSUm5ZJlknWS7ZIdk
# data p2SX5KDksOSI5JjktOSs5LzkkuR3yWXJFclVyTXJDclNyX3JM8lzyWvJO8k/kk+Sr5KfpDWltaQN
# data pI2kjaVNpM2kzaUtpC2lraVtpG2l7aSdpF2kXaXdpT2lvaS9pX2kfaUDpYOkg6VDpcOlI6SjpROk
# data k6VTpFOlM6WzpHOkc6U4KSIlSSlSupQhzZMypSwpW5ov5UlFUrG0QKqQKqVqqVZqkC6QWqR2qUPq
# data lLqlHqlPWiwNSEPSsHSxNCotk5ZLK6TLpCukK6WrpKula6Rrpeuk66UbpZukW6XbpNulu6V7pL9I
# data 90n3Sw9ID0qPSo9JT0pPSc9IL0h/l16WXpFelV6T3pTekd6T3pf+KX0gfSR9In0mfS59JX0tfSN9
# data K30n/Uf6r/SD9KP0P+ln6RfpV+k3abashqyWrJ6svqyhrKmslayNrK2snayjrIesl6yvrJ9soGyI
# data bKhsmGyEbIxsnGy8bIJsomyKbJpshmymbJZstmyubJ5svgwjw8rwMoKMKENkVBlNxpAxZWwZVyaQ
# data iWUFMrmsUKaW6WR6mVnmkLllPlmxLCArkUVki2VRWUxWLlsiS8sqZEtly2QrZCtlq2VrZJWytbJ1
# data svWyTbLNsm2ynbLdsoOyQ7KjsmOy47LfZKdlZ2QXZVdl12U3ZLdld2T3ZPdlD2WPZc9lL2SvZG9l
# data 72QfZJ9kn2VfZD/J68rryxvIG8oby5vIm8tbylvJ28o7yDvLu8i7ybvLe8j7yPvJB8gHyYfKh8tH
# data y8fKp8mny+fLMXKiHJGT5blyupwll8jlcovcKnfK3XKPvFgekoflCXlKXiFfLl8lXyNfJ98s3yrf
# data Jt8h/1m+S75X/ot8v/yw/Ij8N/lp+Xn5Rfnv8svyK/Jr8j/kd+R35ffk9+V/yh/KH8kfy5/In8rf
# data yz/JqxXWLKxT2KiwWWHzwhaFnQu7F/Yp7FvYr3BA4aDCIYXDCkcWTiycWTircF7h/MLcQkYhs5BT
# data KCiUFcoLlYXqQn2hsdBc6Cr0FRYXBgqDhSWFqcJlhWsKtxf+XLin8FDhkcKThRcLLxXeKbxXeL/w
# data VeHrwiaKtop2im6KEYoxihwFVsFUSBRShUxRqFAoNAqtQq8wKywKq8KmcCuKFQsVJYpFiqgipogr
# data yhQpxRLFesUGxUbFJsVmxVbFdsUuxW7FHsUvin2K/YpDisOKI4pfFScUpxTXFTcUNxV3FQ8VjxV/
# data KZ4oniqeK14oXipeKz4oPim+KuoU1S1qXNSsqEVRy6LWRW2K2hb1LBpUNLhoSNHIohlFc4tyijBF
# data jCJmEa9IUCQsEhXJi5RFqiJ9kbFoQZGraGFRqChalCgqK6ooWlpUWbShaHvRzqI9Rb8WnSu6XHSl
# data 6F7Ro6K/il4VfSqqqeyg7K3sq+yvHKwcohyhHKkcpRytHKMcp5ygnKScpZytzFHOVxKUZCVVSVfm
# data KVnKfCVHKVAKlWKlXFmoVCo1SoPSqLQorUqb0q50KRcq/cqgMqRcpKxQblBuVG5WblHuUP6s3KXc
# data rdyjPKw8ovxVeVR5QnlWeU55QXlJeU15Q3lHeU95X/lE+VT5QvlS+Ur5WvlG+Vb5t/Kd8r3yg/Kj
# data 8j/lZ+UXZbaquqquqqGqmaqFqqWqlaqdqr2qg6qjqouqq6qHqo+qr6qfqr9qoGqIarhqlGq0aoxq
# data omqSar4KpyKoKCq2SqqSqQpVFpVL5VUVq/yqElVEFVeVqypUy1VrVetVm1SbVVtU21TbVbtUe1W/
# data qA6pjqhOqE6qTqnOqs6rLqguqm6o7qjuqR6p/lI9Vb1U/a2qrv5JXVNdR11X3UjdWN1W3U7dVd1D
# data 3VPdW91X3V89UD1YPUw9XD1CPVI9Xj1FTVJT1FQ1TU1XM9RMNUstUyvUWrVObVHb1Ha1U+1V+9Ul
# data 6rA6pU6r16gr1WvVe9WX1LfUd9T31H+qH6gfqh+rX6lfq9+r/1V/UH9X19A00DTSNNE007TWtNG0
# data 1bTXdNL00PTW9NH00/TXDNAM0gzWDNEM1QzTjNCM0ozWjNWM00zUTNbM0MzWzNPkaDAarAbRUDU0
# data DV3D0PA1Ak2BRqlRa/Qag8aqcWo8Gr8mpIloFmmimrimVFOmSWqWaCo0SzXLNCs0KzWrNOs1GzSb
# data NJs1WzRbNds02zU7NDs1uzV7NPs0+zUHNEc0v2qOao5pftOc0JzUnNKc1VzSXNZc0VzVXNfc1NzR
# data /Kl5oHmoeaz5S/NE80zzXPNG81bzXvNJ80XzXZOlzdZW1/6krautr22sbaFtpW2tbaNtp+2k7azt
# data qu2u7aHtqe2j7avtpx2gHawdph2uHaEdrR2vnaidpJ2snabN0c7XIlqylqFlarlaibZQq9eatAu0
# data Fq1D69J6tF6tT+vXlmgj2sXauLZMu1K7SbtVu027Q3tQe0R7THtce0J7SntWe057XntBe1F7SXtZ
# data e1V7TXtde1N7V/tI+0r7WvtW+7f2vfaj9pP2i/abNltXQ1dLV1tXR1dP10DXRtdW10nXWddV11PX
# data W9dHN0A3SDdCN1I3SjdaN1Y3XjdZN0U3TTdLh9PhdTQdXZev4+i4Or5OoBPpJDqpzqBboLPorDqb
# data zqVz6wK6oK5EF9Et0lXoluqW61bp1ujW6tbpNui26Lbrdup+0e3XHdSd1V3T3dTd0v2pe6B7pPtL
# data 91T3XPdC91L3SvdO96/uo+6r7pvuuy5Ln62vpq+jr69voG+ib6pvrm+pb6VvrW+rb6/voO+k76bv
# data oe+p76Xvo++vH6AfrB+uH6UfrR+jH6sfpx+vn6ifrJ+hn6XP0WP0OD1BT9KT9RR9nr5AL9FL9TK9
# data XK/Tm/VefbE+oA/qS/QR/WJ9qT6hT+rL9Sl9hX6ZfoV+lX6Nfot+q36bfrt+h36P/oD+sP6Y/qT+
# data lP60/oL+sv6K/ob+if6F/m/9e/0H/X/6bMNPhmaGjobuhuGGsYZxhvGGiYbJhimGmYbZhjkGooFs
# data oBhoBrqBYcgzMA0sA9vAMfANQoPIIDMUGnQGvcFosBnsBpfBbVhoCBmShjWG7YY9hr2GXwz7DQcM
# data hwyHDb8ajhtOGk4bzhouGi4ZrhiuG+4aHhgeGh4b/jI8NTw3vDS8NrwxfDR8Nnw1ZBmrGasbaxrr
# data GRsYGxqbG1sZ2xo7GjsbuxmHGUcZxxjHGccbJxgnGWca8UaKUWFUG7VGnVFvNBiNRqvRZrQbnUaX
# data 0WP0GYPGiHGRMWaMG0uNCWPKuMRYYVxqXGVcbaw0bjBuNG43HjSeNl413jDeMd413jM+MD4yPja+
# data NL42fjL+Z/xq/G6sbqphqmmqbaprqmdqZGpiam5qYWpjamfqaOps6m7qYepp6m3qa+pn6m8aaBpi
# data GmYabRprGm+aaJphmmWaY5pnyjFhTTgT3kQwISayKddEM9FNeSa2iWOSm4pMSpPGpDMZTCaTxWQz
# data uU1BU9gUNcVMpaaUaYlpmWm5abVpjanStNa0zrTetMG00bTVtMO023TYdNz0m+mM6aLpd9MN0x+m
# data 26b7pkemx6Znplemt6YPpi+mb6Za5nrm+uZG5pbmTuae5l7mvubR5knmyeYp5vlmlVltNpnN5gXm
# data YnPEvMgcM5eaE+aUeYk5ba4wLzevNK8yrzNvMm81bzNvN+8x7zPvNx8wHzYfM/9mPmE+ZT5jPmu+
# data Yr5qvma+Yb5lvmu+Z35ifm3+aP5srrug84KuC3ot6Ldg0AL5At2C1Qs2LRhnmWKZZXFYyi0VlqWW
# data ZZbllhWWlZZVltWWNZZKy1rLOst6ywbLRstmyxbLVss2y3bLTsvPll2W3ZY9lr2W/ZYDloOWQ5bD
# data liOWXy1HLccsxy2/WU5YTlpOWU5bzljOWs5ZzlsuWC5aLll+t1y2XLFcs1y33LD8YblpuWW5bblj
# data uWu5Z7lv+dPywPLI8tjyl+WJ5anlmeW55aXlleW15Y3lreVvyzvLe8s/ln8tHywfLf9ZPlu+WL5a
# data vlm+W7Ks2dZq1urWGtafrDWttay1rXWs9az1rQ2sDa2NrE2sTa3NrM2tLawtra2sra1trG2t7azt
# data rR2snaydrV2sXa3drN2tPaw9rb2sva19rH2t/az9rQOsA62DrIOtQ6xDrcOsw60jrCOto61jrVOt
# data 060zrDgr3opYSVaKNddKs7Ks+VaOVWQVWwuscmuRVWlVWw1Wi9VuXWgNWEusUWvSusSatlZYl1lX
# data WtdYN1u3WLdZd1v3WPdZ91sPWg9bj1lPWc9Yz1kvW69Yr1vvWu9Z71sfWR9bn1pfWd9Y31rfWT9b
# data v1izbNm26rYatp9sNW31bPVtDWyNbU1tzW0tbC1trWytbW1s7W2dbV1tPWw9bb1svW19bH1tQ2zD
# data bCNsI22jbKNt42wTbJNsU23TbDNtc23zbDm2+TaCDbHl2mg2sa3AVmSz2mw2p81l89i8tmKb3xaw
# data LbbFbQlb0lZuS9mW2CpsS23LbMttK22rbGtt62zrbRttm2ybbVtt22w7bLtse237bPttB2wHbYds
# data h21HbL/ajtqO287YztrO2a7artlu2P6w3bTdst223bHdtz20PbL9ZXtie2p7Zntue2F7aXtte2N7
# data a/vb9s723vav7aPtP9sX21dbNXtNex17XXsDe0N7I3tjexN7U3sze3N7S3tre1t7R3t/+yD7EPtQ
# data +0j7aPtE+0z7bPtc+zx7jh1nx9uJdsROslPtNDvbzrcL7WK7zC63K+xFdrXdYDfaTXazfYHdYrfa
# data bXaH3WdfaA/ZI/aEvdyesi+xr7Cvtlfa19m32/faf7Efsh+2H7H/aj9uP2U/Y39g/8v+zP7C/tL+
# data zv7e/tn+xf7NnuXIdlRz1HD85KjpqO9o4GjsaOpo7mjnaO/o6Ojk6OLo6ujm6O3o6+jn6O8Y4Bjk
# data GOwY4hjmGO4Y4RjpGOUY7RjjGOeY6JjumOWY45jnwDpyHTQHyyFyyB2FDoVD6VA51A6Dw+hY4LA4
# data rA6Hw+XwORY6/I6go8QRckQcixyljoSjzJFyLHFUOJY5VjpWOVY7Kh1rHesc6x0bHBsdmxybHVsc
# data Wx3bHTscuxy7HXsc+x0HHIcdRx2/OU44TjlOO844zjrOOc47LjouOX53XHZccVxzXHfcdNxy3HHc
# data ddxz3Hc8cDx0PHI8djx3vHa8dbx3fHB8cnx2ZDurOas7azh/ctZ01nLWdtZx1nc2dDZyNnE2d7Zw
# data tnK2dbZztnf2cvZ29nP2dw5wDnIOcQ5zDneOcI50jnaOcY51jndOdk5zznTOcs5xYp04J95JcCJO
# data mpPuZDiZTpaT7cx3cp08J98pcAqdIqfYWeCUOKVOmVPuLHTqnHqnyWl2LnC6nR5nsbPEuci52Jlw
# data ljtTzrRzqbPSuda5zrneucW51bnNud25w/mzc5dzt3OPc69zn3O/85DzsPOY8zfnKecZ53nnZedV
# data 53XnLedt513nPed95yPnU+cz5xvnW+ffzo/OT86vzmxXdVcNV01XPVd9VwNXQ1cjVxNXa1d7VwdX
# data d1cPV09XL1dv1xDXaNd41wTXTBfeRXFRXTQX3cVw5bu4LrFL4pK6ZK4il8qlcWldepfR5XB5XT5X
# data scvvCrhKXKWuMlfKtcy12bXNtcO127XHtde133XQddh11HXSdcp11nXBddH1u+uq67brruue64Hr
# data keux64XrjeuL67urvruJu5m7lbutu5O7i7ufu797lHu0e4x7rHuce7x7gnuae7Z7jnuum+ymuplu
# data nlvkVrrVboPb6Da5LW6X2+32ukPucnfKvdJd6V7n3uTe7N7i3uXe4z7sPuk+777g/t19xX3L/dD9
# data 1P3Z/d39k6eJp6Wnl6ePZ7RnvGe+B+PBenAevAfx0DxMD8cj8Ug9ck+Rx+Axekwes2eBx+Kxemwe
# data u8fhWejxewKeoGexJ+ZJeZZ4VnhWetZ4Kj1rPes8GzybPVs8Wz07PDs9P3v2eg55jnqOe37znPSc
# data 8pz2nPOc91zwXPRc9lz33PDc9Nzx3PU89Dz1vPS88rzxvPX87Xnnee/56Pnk+ebJ8lbzVvfW8tb2
# data 1vHW9TbwNvU287bwtvK29rb1tvd29HbxdvV28/bw9vEO9A7xDveO8o7zTvRO8s7yzvbO8eZ4MV6i
# data l+Kletlerpfn5XvlXoVX7dV6TV6zd4HX4nV4nV631+f1e4Pexd5Sb4W30rveu8G70bvZu92707vX
# data u997yHvce8p72nvRe8n7u/em9573kfeZ95X3k/ebt7qvrq+Zr4Wvpa+dr4uvq2+ob4xvvG+yb7pv
# data hi/HN9+H+Cg+qi/fx/FxfTwf3yfyiX0Sn9Qn9yl8Sp/Ot8Bn8Vl9dp/D5/K5fT6f3xf0LfLFfSnf
# data ct9K33rfRt9W3y7fPt9h3xHfMd9x30nfOd8l32XfFd913w3fXd+fvge+h75Hvie+N763vne+976P
# data vk++L75vvmrFdYsbFzctblbcprhtcbviLsU9ivsW9yseXDy8eGTxlOLpxcxiVrGg2FRsLbYXO4s9
# data xYeLjxQfLT5WfLz4t+ITxSeLTxWfLj5TfK74fPGF4ovFl4qvFv9RfKv4TvGD4kfFj4ufF78uflec
# data tbDWwokLZy80LCxeuHDh4oW1/D39Ar/Uv9S/zL/cv8K/0r/Kv9q/xl/pX+tf51/v3+jf5N/s3+Lf
# data 5t/u3+Hf6f/Zv8u/27/Hv9e/z7/ff8B/0H/If9h/xP+r/6j/mP+4/4T/pP+U/7T/jP+s/5z/vP+i
# data /5L/d/9l/xX/Vf81/3X/Df8f/pv+W/7b/jv+u/57/vv+P/0P/A/9j/yP/X/5n/if+p/7X/hf+l/5
# data X/vf+N/6//a/87/3/+P/1//B/9H/yf+f/7P/i/+r/5v/uz8rkB2oFqgeqBH4KVAzUCtQO1A3UC9Q
# data P9Ag0DDQKNA40CTQNNAs0DzQItAy0CrQOtAm0DbQLtA+0CHQKdA50CXQNdAt0D3QI9Az0CvQO9An
# data 0DfQL9A/MCAwMDAoMDgwJDA0MCwwPDAiMDIwKjAlMDMwKzAnkBMgBWiB/AAnUBCQBFQBfcAQMAYc
# data AXegOLAwEAhEA4lAh2DHYKdgl2DXYLdg92CPYM9gr2DvYJ9g32C/YP/ggODA4KDg4OCQ4NDgsODw
# data 4IjgyOCo4OjgmODY4Ljg+OCE4MTgpODk4JTg1OC04PTgjODM4Kzg7OCc4NzgvGBOcH4QE8QGcUFi
# data EAmSguRgbpAapAXpQUYwL8gMsoP5QU6QG+QFBUFhUBKUBRVBVVAd1AS1QV3QHnQF3cGFQX8wEowG
# data K4IrgluD24M7gjuDu4N7g/uCB4IHg78GjwaPB08HzwTPBc8HLwavBq8F/wjeDN4O3gneDT4IPgw+
# data CT4LPg++CL4Ovgv+E/wQ/Bj8FPwv+Dn4NfhTSZ2SuiX1SxqVNC/pUNKxpFNJ15JuJX1K+pb0LxlY
# data MqhkSMmIkjElY0smlEwumVIytWR6yayS2SVzSuaWzCvBlxBKqCWCEnGJtERWUliiKFGWqEu0JeYS
# data a4m9xF3iLQmVhEuiJamSdMn6kg0lm0u2lewtOVciCAlDopA4JAlJQ7KQPFQYUoSKQsqQKqQOaULa
# data kC6kDxlCxpApZA4tCFlC1pA95Ag5Q66QO+QJeUO+UHFoYcgfCoZKQqFQOBQJLQ5FQ7FQPFQaSoTK
# data QslQeSgVSocqQitClaG1ofWhLaGtoZ9De0L7QwdCh0NHQkdDx0K/hU6EzoUuhC6Gfg9dDl0JXQ/d
# data CN0M3QrdDt0J3Q39GXoYehR6HHoSehp6Fnoeehl6FXoTehf6EPoY+hT6GsoKZ4erhauHa4R/CtcM
# data 1wnXDdcLNwg3CjcONwk3DTcPtwy3CrcNtwt3CHcMdwp3DncJdw33DA8IDwwPCo8IjwyPDo8Ljw9P
# data DE8JTw1PD88Kzw9jw7gwPkwIE8OUcG6YHuaEuWF+WBSWheVhdVgTXhC2hm1hR9gZ9oX94Uh4cTgW
# data Lg2XhcvDS8LLwsvDK8Krw+vCG8KbwpvDW8Jbw9vDO8I7wz+Hd4f3hPeGfwkfCB8OHw0fC/8WPhU+
# data Fz4fvhC+GP49fC18M3wrfDt8P/xn+HH4r/CT8PPwy/Dr8Pvwx/DX8LdwtUiNSJtIx0jXSLfIoMiQ
# data yJjItMjMyJzI3Mi8SE5kfgQTwUZwEUKEEqFF8iLMSH6EE+FGeBF+RBwpiEgj8khhRBEpiigj6ogm
# data oo3oIvqIIbIgYolYI+6IN1Ic8UcCkWAkHIlEFkWSkfLI8siKyLrIxsimyObIjsjOyN7Ib5GTkVOR
# data M5GzkXOR85GLkVsR9aKSRZsWnVg0cXHB4tDiU4uvLp4YlUTdUU/UG/VFi6MLo/5oIBqMlkRD0XB0
# data UXRxNBqNRUujZdFktDyaii6JpqMV0aXRZdHl0RXRldFV0dXRNdHK6Nrouuj66Iboxuim6ObolujW
# data 6Lbo9uiO6M7oz9Fd0d3RPdG90V+i+6L7oweiB6OHooejR6K/Ro9Gj0WPR09ET0ZPRU9Hz0TPRs9F
# data L0QvRi9Fr0SvRq9Fr0dvRG9Gb0VvR+9E70bvRe9H/4w+iD6MPor+FX0SfRp9Fn0efRF9GX0VfR19
# data E30b/Tv6Lvo++k/03+iH6Mfop+h/0S/Rr9Fv0e/RrFh2rFqseqxG7KdYzVitWO1YnVjdWL1Y/ViD
# data WMNYo1jjWJNY01izWPNYi1jLWKtY61ibWNtYu1iHWMdYp1iXWNdYt1j3WI9Yz1jvWJ9Y31i/WP/Y
# data gNjA2KDY4NiQ2NDY8NiI2MjYqNjo2JjY2Ni42PjYxNik2OTYlNjU2PTYjNjM2KzYnNjcWE5sfgwT
# data w8ZwMXyMECPGkBg5RonlxqgxeowRy4sxY6xYfowT48Z4MX5MEBPGRDFxrCAmiUljslhhTBEriilj
# data qpg2Zo09iT2NPYs9j72MvYq9jr2JvY39HXsXex/7J/Zv7EPsY+xT7L/Y59iX2NfYt1hWPDteLV49
# data XiP+U7xmvHa8TrxuvF68frxBvGG8UbxxvEm8abx5vEW8ZbxVvE28bbx9vEO8U7xLvGu8b3xgfEh8
# data aHxYfHh8RHxkfFx8fHxCfFJ8cnxqfHp8RnxmfFZ8dnxOfF48Jz4/josjcVKcHmfF8+OcOC8ujIvi
# data 4nhBXBpXxtVxTVwb18XdcU/cF/fHg/FQPByPxkvjiXhZPBVfE98S3x7/Ob4nvi++P34gfih+OH40
# data fix+PP5b/GT8TPxs/Fz8fPxS/Er8XvxJ/Gn8Wfx1/F383/iH+Kf4t3hWaXZpjdKapbVKa5fWKW1Q
# data 2rC0UWmz0pal7Us7lvYtHVA6uHRo6ejSMaUTSwmlxFJyKbWUXsosZZfml3JK+aXiUlWpulRbai51
# data l/pLg6WR0kWl0dJE6dLSFaXrSzeWbi7dVrqj9HHpX6VPS5+VPi99Ufqy9F3pP6X/lmoS2oQuoU8Y
# data EsaEKWFOLEhYEtaELWFPOBLOhCvhTngS3oQvUZxYmAgkgolQIpyIJBYnool4ojSRSCQT5YlUYkki
# data nahILE0sSyxPrEysSqxOrEmcS1xMXEr8nriSuJ64kfgjcSdxN/FX4kmiQVnjsoFlSBmpjFvGLxOW
# data icrEZQVlkjJpmaxMXlZYpigrKlOWqcs0ZdoyXZmxzFy2oMxaZiuzl7nK3GWeMm+Zr2xhmb8sWBYq
# data C5dFyhaVLS6LlsXK4mWlZYmysrJVZZVl0qQsKU8WJhXJoqQqqU5qktqkLqlPGpLGpClpTi5IWpLW
# data pC1pTzqSrqQ76Ul6k77kwqQ/GUiGkuFkJLkouTgZT5YmE8lksjyZSi5JppMVyaXJZcnlyRXJlclV
# data yTXJyuSW5Nbkz8ldyd3Jvcl9yUPJw8kjyWPJ08kzyYvJ35PXk3eT95OPk8+TL5Ovk5+Sn5PVy2uX
# data NypvVt6pvFv5oPKh5ePKx5dPKZ9aPq18evmM8lnls8vnlM8vx5bjy5Fyc8qasqccKXfKk/KmfCl/
# data KpgqSYVTkdSiVDQVSyVT5alUKp2qSC1NLUstT61IrUytSq1OrUlVptam1qc2pjaltqS2praltqd2
# data pHamfk7tSu1O7U39ktqX2p/6NXU0dSx1PPVb6lTqdOpM6mzqXOp86kLq99Tl1JXU1dS11PXUjdSt
# data 1O3UndTd1J+pTunO6S7prulu6R7pnune6T7pvul+6f7pAelB6SHpoelh6RHpkelR6dHpMemx6Qnp
# data ielJ6Snpqelp6enpGemZ6Vnp2ek56bnpeemcNCaNTePTpDQlnZumpelpRpqZ5qZ5aUFamBalxemC
# data tCQtTcvSinRRWpW2pK1pR9qb9qX96UXpxekl6Yr06vSO9O70L+n96QPpo+mT6bPpc+nz6Yvpy+nr
# data 6ZvpW+nb6bvpe+k/04/Sf6Wfpp+lX6c/pT+nv6S/petVNKhoWNG4ollFq4o2FZ0rulb0rxhUMapi
# data TMW4igkVEyumV+Aq8BXWCluFs8JV4a7wVHgrfBXFFQsr/BWBirKKZEV5RUXF0oqsrAlZWVmTgXo/
# data 0sY/0p4/0hE/0uo/0po/0uY/0oY/0gY/0h4/0qY/0t4/0mo/0tY/0jo/0ro/0v+jlfu/WbN//F7j
# data R3kyr2dhSFXvVf+R1//5nAdY2n47NXM6NsvUVW1Q8LuO7crjc7r271qo+t+v4nw5vJLnyzIfcZWF
# data KtUAdWGhNPM/0MoHcPJVfPhUy1eqxIVyuGDUKHiZr+SKxGo+N/NfvcN7+TLeyOFdF2ShQoUKFSpU
# data qFChQoUKFSpUqFChQoUKFSpUqFChQoUKFSpUqFChQoUKFSpUqFChQoUKFSpUqFChQoUKFSpUqFCh
# data QoUKFSpUqFChQoUKFSpUqFChQoUKFSpUqFChQoUKFSpUqFChQoUKFSpUqFChQoUKFSpUqFChQoUK
# data FSpUqFChQoUKFSpUqFChQoUKFSpUqFChQoUKFSpUqFChQoUKFSpUqFChQoUKFSpUqFChQoUKFSpU
# data qFChQoUKFSpUqFChQoUKFSpUqFChQoUKFSpUqFChQoUKFSpUqFChQoUKFSpUqFChQoUKFSpUqFCh
# data QoUKFSpUqFChQoUKFSpUqFChQoUKFSpUqFChQoUKFSpUqFD9P6j7pVlZywBXt+ysN02zsz4CNZpl
# data ZzUGArWzs1pD2hnoDQwGxtfMzhoN6XQgB0CAXIANrITP+kuys06Q4FpIhwOjgfHAZGA6MFvyv+vq
# data Q9oYaA60BtpnrhsD94K0O9AbuAzXsbtkZ/EAESAF7jWAzyANd83OSgBLgUpgC7Ab2AccBc4Al4Hr
# data wC3gHvAEeAN8BLKgbgrIZ3zL7CwzpLMh9UF6vX12VhTSox0gb0g3ALsBBD4/CqkN0guQXoDPb0Ha
# data vyPkC+kteP0e0ubwOgvy/wKv62fuCde3ztwf0s6Q9gaGAw/hPpMz5YE0B9JcQAQoAFvm+42hTSA/
# data Vy34HqTd/391759pjyb/Q/0j7V/7fwz+kY7v/j+WDvkfvp7/w9bkfzSe/z9cTf7H8Nr/w/fj96PQ
# data 9vuAHUBnKMstKEei9//6+gSkuwdkZx0CXECNgdlZDHiPB+gBBSCF9+vD+1sgrQSWAgmgObzXHugO
# data hOF1f0if9AM7gXQykNH/bYuj4bUIUGfS/pACW+D3C5DagFvAvm7/+26NtnAvDthuG7AzSCuBDcAW
# data YAewGzgEHAVOAGeAC8B14BZwD3gCvAHeAx+BLC6UA6gN1AcaA82B9sChodA+kPYG+gPDgfHAdCAH
# data QIBcgA2IACmgAPSADXABASAKpICVwAZgB7A7kz9wFDgBXAAuA9eBW8A94CHwBHgDvAc+Alk8KC9Q
# data H2gOtAY6A92B/sBgYDgwHpgMTAf00F6zIc0BcAAC5AJsgAeIAAWgzlwLmAEb4AJ8QBiIAgkgBSwF
# data VgIbgB3AbmAfcAg4AVwArgO3gHvAQ+AJ8AJ4D3wEvgBZfKgLUB9oDrQG2gOdgd7AYGA0MB6YDEwH
# data ZgM5AALkAmxABEgBBaAG9IAN8AEBIAokgBSwFKgENgBbgB3APuAocAI4A1wArgP3gCfAC+AN8B74
# data CHwBsgRgM0B9oDHQHGgPdAa6A/2B4cB4YDIwHcgBcEAuwADYAA+QAgpADegBM2ADXEAACANRIAGk
# data gJVAJbAF2A3sAw4BJ4AzwAXgMnAduAXcAx4CL4A3wHvgI/AFqCGEegCNgdZAZ6A70BsYDAwHxgOT
# data gelADoADAnWgDyDNBRgAG+ABUkABqAE9YAN8QBiIAglgKbASqAQ2ADuAfcBR4ARwBrgM3ALuAQ+B
# data F8Ab4D3wEcgSQdmB2kB9oDnQGugMdAd6A4OB4cBoYDwwGZgOzAZwme+Bj0IgzQXYAA+QAmrADLgA
# data HxAGEsBSYCWwAdgB7AOOAmeAy8AtoD+0yz1IHwJPgDfAe+Aj8AXIEkO5gdpAY6A50BroDHQH+gPD
# data gdHAZGA2kAPggFyAAbABHiACpIAC0ANmwAb4gAAQBqJAAlgKVAJbgB3AbmAfcBQ4A1wALgO3gHv/
# data HzvvAxdVmbeNnzMzwAyioqKhkY6AisqfmWFgBtSNPzMjJCqpFSqmI4wy6wDjzGBotmHZRmVlK1uY
# data VO5mm1u2YdKGpQs92/b6PK89C7s++1LRk88uMCi0DUYLKTrvdZ9zDxyQtvb3e5/9/H6f977q4rrv
# data c+7/f7/3OWcEO8Bu0Af2g4PgEMj9EGUHw8AIMBKMAmPBODAe1IB60AhmgCYwB8wD88ECsBAsBh2g
# data B6wEq8Bq8ABYA9aBR8HjYD3YCDaD58AWsA1sBy+C3WAv6AMHwSGQg51xkKzvUOUO0S7oDRF1nVHU
# data LVSdVNclirqX+g9SPUr1BNVGqh9QbaF6kaqPakOKaIeEpYkaSTWOast8UfXUv5TqmSRRM6g/j2oh
# data 1RKqlWmifbOf6kGqdVRPUG2meo7qhTTR7mmj2k11kGqDBn0DrdGKqkgXNQy6BVqsFTWDahS9Hkc1
# data nqqe6jqtaF8p9aIa00U1UQ3Xi3ZUXrqoBVRLqFami/ZWNdVinag11H+MajPVFmjGrYhLtT1ZVB+5
# data D/stL1RUbomoSqrhVNVLRDsxPFlUE9WSZNE+PEi1mmo9tB7p16eK2ky1hWoc0ou7A+1BNYdqAdUt
# data VB1Uq6nWQs+hPr5UUTkD+gx6fImoDVQ/oNq2RLRzO6j2Uz2eKurQEtEuVS4VNYJq1FLRbm0ziBpH
# data /XqqS6EFESiPTtQ86i+kWk+vV0Kj8jCH9aI6lopauZQfPpcMhohtosgSNYxqBNUoqo23ihpP/Xqo
# data B7ZMBjQHLMgSx2oJ1Uqq1dAohKvNEsf6sSxxLtZniWVshDbMGCkPuUfmEglL4pPxSsZ65Qxx7JHx
# data ROKRcUHGAOlvMpbIuD0xQ0yL1JG0L2lLof3uEPuL9MkBsBb1r4UehZbgHHFiqXi+IGcLJdR3m3i+
# data IGeLY7cgX1J/hPkAbCFtB78SjASN4AfI4zzYvlQ8d3RDjyL9fhJ2GdoUjADVy8RzTjjWo0aUKQ5+
# data DWgETWA+WAiWgB6wGDZ2IbgfrIK/GqwBj5J0wHAyVsBu0n/QFmgbeI6MefDMMrGvzkF90BJwHRhL
# data yj9T7JcLqGc/2nOQ1B/huEnwQxU/QN0xbs6gHhFwq8F40AiawHziRhwPWAh3MbkOtxO6F6wGa8Cj
# data 4AmwEfwAPA+2gR2gDxwClbcjD1ANxoNG0ATmgQXgFtABVoL7wYPgUbAebATPgW0kLtrASPocbh84
# data BCoykDaYQ8Yu6EBbekA1rtWgb/eDJ0DPLWIbx+O6EcwA88BCsASsBA+AzWgTPeZvLdyOVPEMSc6S
# data x+BvAM+BbWA3OETyzkR7Z4rnTj00A7yANHLINbAYdIJV4EGwFjwKngCbwRawHezNFNuJjK+hTHG+
# data HNz63efXGoSpA8c76xXgPLclfuSsFzj7kbNePrkPbgGr4T8I1oIH4D9KzoVgs+R8SM6G3eA5+Puh
# data Q/SsqIBdFw5GgmpyRsW1OpSPg8bBbwRzwAKwOEGs116sAVE42+5HuO4FqBPcETi7ZixE+IXis5K9
# data OC8fBFsm4F4k0sD1fLAANCF8HrgOjAejEDcWjCfnX3A/0s+A5oCmMMSDFoDFoBPcC1aDNeAxsEON
# data voVGwj5ohp4DW8A28OJi8Vy9H3vYxenoY+Tng38QXAq3Au0QBkaCatKuGJ/xUCNoAvNA3wR6Hke5
# data ziWIZWuBtiWI9SX1jpCUn9SFtEHOt5Q7UJ5A+UjZLyKt7gSxDqT8pB79CWKZA+1N2pmAPIMgzx8C
# data zxrIM4bKBPF5BHkOcZA+YzhKnzmQZw+B5xQE5HnWGWKPgWGLUHYwCowF40E9mAHmgevALWAJ6AGr
# data wANgLXgMrAfPgOfAC2D7opFnZL1wt5DxBuVQH+ViMf8TGDcNoBL2/wXoeaxpx7HWKVTitQjQRNoH
# data Y+siGBErxiN2yDnqb1kgXluHa3VwHwPrwUawWRKnEPcPwF9Dr9XBT+LEYWwqgsUwxfDn4f46sBAs
# data Bh2gB9wL7pek50DYIfSRAtfCwUhQDcaDS2mZPAhzDGFOgI1kTJI+nS/ar23gRdA3n84lhC2G2wF6
# data wL3gAbAGrJs/ki8ZL2RsxILxoJ7YwqAJzAPXgYU0zQMI2z4P8wL0gUOgAvfC6P0a3N+PawfAGrAO
# data PAaeABvAM2Ab8v0Aeh68MG+kHKT9SuB30mv6OSjzPLE9CY7hvpr4QQ1oBDPAHDAfLAC3SNI7gfAN
# data 6P9u+H3kGu4pwXAwUhKuAeHOgB+Azbh2joyBWLGcF2NHwlVCq8DzCHcBrIa7hjz/A4+D9WCjJHw7
# data wkTBHQtqwAwwH9wCOiThiApjLVS0h8n4JGOLjCFS916M434wfJK4RxMMBSH+HDFM1BwxXCw0jDwf
# data htZMEtsvgjxbBJfOGYlvgjsf3AI6wEqwmsQBj4InwEbwHHgBvAj2goMkP6yHEWAcuBTMAQvAYtAJ
# data 7gWrwRrwKHgCbATPqcVya1CWqtkjz7hzoAfgz4fWQOvA42ADeAYsIM+ng8X2+AD+ErjPzx6xXS5C
# data e2eLNoxijphHCdawGthvdeBxcIiMA+iZ20bsWWJjBmxIYvsRm5LYfkPUDiQ2oHq2aBsSW4fYN/nE
# data 3pkt2o3E9iHoIHMecbagfwqh66DFxC6FOsn5BloJOsBYlGsvru0n5xVSPpT/AFHap71k/mOPUOBa
# data MfaFMBIfe1QENAqMBWuwh8dD9eQsdBtdYxDHA+4nz9XBY2BDFP+t9nQVtalrqU0snFuoHdtG7WZi
# data PwvrDcpRjfY6CNaCR8Hjt460YzO1OQP2J7HRic1M7HJim/qofUrs9oDNSmzygL2WEyXui4U0v73I
# data 7yJstG5wcJZo90tt7lhqyxlpHqQ+OdS2LaR2rgfceytd25CeGukcgMZBa6Aa6FLQBOaB66itTWzu
# data gI1I7O5K2jYH4a4Fj4MN4BnwHNgyS8zjKNI0YY85Ds2DrgMLwWLQMVM8K+0F94MHwTry3BysB8+A
# data 54ktDl4Ee8EhUIm0w0EN9uhBuv7VI/1jsHcaoSegDeAZsBn8ADwHtoBtYDvYAfaC/eBQpGj3R1Db
# data Pw7Ug0tnimk7kUc98moEm8HKYNHOqibzEnGrqM1VS+wu3K/DtaORYtxmlMcIdwYpA9w50HywECwG
# data HWAluJekA1bTeMR+G4Lt3QZV4FpYpGjPRYGxGOex0Hga9iLCNCNsN/QctIXEI7Y7yuJA2A64e8H+
# data W8TwxK4qgXtognj+81B7n9j9x6jd30DDKjDHfOSZCnSQjDdcV4LhoBrUgxlgHlhA40QgbBQYRp6x
# data hInz1IG8uqEHMM8jyFmUvI8CY0HNjJG+jMB9Bfxkvv+9M29V4Mw6QzxTBs645FwmPddKz8YEpI/W
# data oRyFYD/yHKJ9SvqN9HOgb0l5SRlI2Y1Yg9olZRPWFVIn0AMenz56fJybLo4Nsj6QdNvA9umiTdkB
# data 9k6n8xlxl8JtAveTtiFtBfc6sBAsJv1H4k0Q+3IvCQceBGvBo9PFvYKsC23UVq5DGsfAmghxDT1D
# data /NDj4AnyDIQorjUQkvvgB+B58ALYDnZEiPsHh/TDwAhQDcaCcdNH+spI1+Y27FUdoA9sQbpDUAXi
# data h4FRYDy4lDyPiRD7YQvoAD3gXrCa9s0F9HcJ4raTZ50kTWgltA1p7odeJG0ErQHryPte8ATYCDaT
# data 94Ik/2l03JK9c5K415M9ZAvOCsegTugZaCW0GqwF68GlZO+fJNbpDPznwBbQAX8HtB8cWkjXTXr+
# data 6geHQAXs/zByFosbfWYgZyxy7iHnHenZK3B+cNL3lfvBA3Ej7ziPgsfBevKeE2yOE88YBZLzXSR9
# data F96C6xfJ2YqcUVA+JRhOzoKgGoxbKDkrjTkPCrb9DrjBYtADVu3gx31PfxDX68ATYOO3hCE4R96b
# data gxf/ThhhP8f9QVDh+PvhwnE/CowD9X8nbMCuace5p5ucxem+00/O1XRODMWIY18RK47/MGLH0rEb
# data GLfCHKLn8OFvEeCOIufyGPH5QEbM6OcAw88HYsTnALUx4nmePAMgZ31y9idnvxb6jlhD3vuTd/7k
# data vT7YnIX5B/aDYdnoN1BDdSlVTisqeeZtoroOWgJWggfA42A92AJeBH0kngljAowCt4B61MkJrQbr
# data wGNgA9gMtoPd4CDImTFewKXgfvAAeAJsBM+BLeBFsBdUWhDWIq65agPygHspaALzLaIdWZeMcQ93
# data iUV8zhcFeuDeaxGf+eynehRaDzZTbbeIz/+6ocrlyAfUgEvBHDAf3AI6wRrw6HLx+eIJqg3Lxedq
# data Z6AtYPvy0e9Qeql/iKoiR9Raej+O+k1UC6kepFpH9QTVhsD1+aKeo/42qook+u6F+vNoPuG5osZT
# data zaHXl1J/HtVCqlVUa6luoeEbqP8C1V6q/dBI8mwfPA6WJIr7aL9W1OY7RD0PbQMvgoMgtwJlA2NB
# data B+gB94MHwFrwGNi2QhwvPuggGJaHdqPPmvfTZ/p66jdRPUiv74Wuw7UtoJM8gwfrwTNgC9gO9oOK
# data leh7MBbUg+vAGvAY2AB+AHaA/WDYKtQVXArmUM2nWgAWg85V4vPbSmgVWAvWg2cwPxqhH4AXwIur
# data xOfh3dB+cAhUrsYakIL4UPVqUY3gutViO5RAnavF5+1VVOuoNlC9QLWfali+qBqqOVS3UN1LtYZq
# data I9VzVC9Cw+5EvcE4UAPmgQVgCVgJVoO14HGwHjwPtoHdYD9V5RrxPUC7TtR4+DPAnDWi3Z+/RrS9
# data tlCtpBpJ35k1UP8HVPuphq8VtYBqDdV6qoPJNB71n6d6IXCfqnId2hvUgAXgfrAObAdj70JZwYN3
# data idfPQM+D7WA36AOHwLC70SZ30+fm0ANgLdgANlPtuFu0PZX30HeiVGOp7g28+wy8O8V6rMe9DDAf
# data 3HLP6HdVNQE/9qU6uI/dI+oJqmeonqN6Abx4j9jevdD+e0TVG0W7d/AeUZUFaA9QDa4Dt4BOsAqs
# data A4+DH4AtYD/IrRdVCQ0Ho9aLz9b168Xn+mTeLyVusAT0gNXgQbBxvbjOEz0HtoO9oHID2geMAzUb
# data xLNyDtUC6BawFmwAm8FzYAvYCw5S5TaiPGDURvquM1lUzUbxXcNSqiaiYAlVD7gfPADWgcepknYg
# data 7ysaN4pK/M1wnwfbwQ4wshD9WSiqHlwKmqgWUPWA+8EDVOuokrMP0ROF4juqZugFcIiqfhPyBEs2
# data ie+lKqE14DGwAWwGW8CL4NAmcV8i79uU96I8YOy94jsdDTQDzAPXgcWgE6y8V3z3Uw2tBY/dK56P
# data mu8deZdN9Bz1R1G/BtqBaz6Q24w23yyek9RUjVQzqDowfvPhLgD3gtXgQbCW6nGqjeC5zeJ8I2eu
# data C3BfBH0gtwX5bBGfb/RinVDDHQ8uBXOo5lMtpLoFLAE9W8R3XVXQavAgWLeFPj+FHgfPgxe2iO+J
# data Oqj2Uh2CKq0Yt2A8uNQqnicjNaLGUy3A9RLQA+4HD1jFZys10DrwONgINoMXwItW8V1dr1V8/zVE
# data VbFVVPLsOwJuNagBl4L5YCFYDDpAD7iXvIPaKrabdN8P2AUBOyWwv5dQ9QS+AaF6IHG03XIsYA9Q
# data PUe1jWoHVR/VocTR9kkY1QiqaqoaqhlU86kWUi2m6kkavU7uTxr9LUkN9Z9IGv0tyQeBcFQvUu2l
# data OpQ0st5K+1E9pj+XUs0L9C/VEqpOqnup7qdaQ/WYZuQbE6JnqJ6n2kb1ItVuqsROJxqpHT3vYiXz
# data T/pNSo529HwNfLPioN+0eKjupXpQO/qbl2NUT1A9Q+2581QvUL2oHW3vDVEN04kaoRPnLXk+KHwr
# data TP2kHkQ11G+k37RkUM2jWqgb/c2LU/KtBdFq3ehvM+Lps4DjutHfZjTq6DcMVM9TbafaQXWIKumv
# data wH4h/RYmkmrcmG9j8iTfyBCtHPONTOCbmTqqxyXfzpBnqmeonk8e/c1Ob/JoOybwDRF57xH4dihg
# data J5FnVbFU46kupZpHtUAvPs8qpuqgWkm/WdmrH/0NS41e/C6hXi+++ybaTP3kvXq7fmT9JfcVKaJG
# data UNWkjNgzxJ9PtZiqh+p+qjVUj1El35CR59DnqLZR7aU6lCKWJyJVVDJeicamit8N5KWK3w2QcRA4
# data F0jPD4HzwtHUkW+F/t63TGSeEr2YevO3SUTDDSPnVfK8UEOVPFslaqT+HKr5hpH9kKiH6n6qNYFv
# data ngyiXdZAlbxPItpM/S2G0XbhRardVAepKo0j52SisVSJ/Sf0zxxRTVS3UHVQraRaTbWG6lGqJ6g2
# data UiXvrIgupelHUP8Fev8i1XNUewPp0XBO9cizmVjMgV7yjGIK0gfPgM3gObAFbAMvgt1gO85rvdB+
# data cAhUoP3DwAgwaqrYH/FTxecWS0ETmAcWThWfbXvAveB+8MBU8R1QHXgMPAE2TBXPdOfAFrANvAh2
# data T6XvbJHnQbAGrAXrwKXYYwbBo3AfA4+DJ8D6KWIc8vc1XtQG/Akj77ocHDcRGhfEczPJ+/HzMu5W
# data 8hwSnAUWwB9F/V/f8JeTeEFwh+FPMPQ8/KHQOTKOm0Cee4HTaXvK6V8ZSQfhIqBTwFtI+XeI7v4Q
# data jptKnm8Xcdw08rkYeM3vLyfOG9Aa3PdDSRo+aDz8V6GOsO//Wx2lXzbs9jn+/8Nvg7Z8xN2O9u3F
# data GB4EFeRbtLni+wryLiMsRHz2fwH32tXiewHy7YsR10wh4u9TGujvVT6gv1dphDaD58AcXs51Psdx
# data z5znuOv1Yn5+Cf67f2MlzeefkR8DAwMDAwMDAwMDAwMDAwMDAwMDAwMDAwMDAwMDAwMDAwMDAwMD
# data AwMDAwMDAwMDAwMDAwMDAwMDAwMDAwMDAwMDAwMDAwMDAwMDAwMDAwMDAwMDAwMDAwMDAwMDAwMD
# data AwMDAwMDAwMDAwMDAwMDAwMDAwMDAwMDAwMDAwMDAwMDAwMDAwMDAwMDAwMDAwMDAwMDAwMDAwMD
# data AwMDAwMDAwMDAwMDAwMDAwMDAwMDAwMDAwMDAwMDAwMDAwMDAwPDPxPLs7PT1XEm21a7tUyt1SXq
# data EzUJKQupi8vUIYjVZt1q5/g4OIMMCZlccGhIppJXyUIVUxXT+Ah+On+LPJKfyc+SRfHRPJfoLnF7
# data XB7rVi6xrNxjS9xeVpG4tcLuKE6wF3OJ9jKPzeXkhKslVncJl1i8u8y9u1RUj0u8s8vmctvLy0Z5
# data NuOey+Yg4USH0+Eh6dnx12OrxN9t8OBWebHVY+USM9esTLRV2osruURbyeZtLmupjZYoMys3wWPd
# data Tn1Oa9EO63abmNRmq8tl3S0mFXCT5IQMXeVCKa2l9iKUrNwj3uISt7rdXGJReWmprcwj5mv1eFz2
# data rRUem/sf6YsJYAgoAz28yFjJfQXV2SBPw9XyImdKwvFU54N/8/vLSbgGXmSkJB0FpYbmTcKd50Vm
# data yNHb8MtpmHDQSP0kXFiQyDmym/PNAP003/gQkSWSfGWUK8EbNFxNiMgtnJivTBK+EFTRa/0hImuL
# data RtdDCdpouCzwwA6RBbx4/xZJuDJa1mCwwyEybJx2tkvC+RwiM2SjwxF6JOE05SIHf3pzensk4eKC
# data eIHKcfKtkvSvBmEIIy7cHK5aDOd8CGr6mBdI0gsbE+6QJL08hCFUjJPvC5Lxl48whOpxwr0uCedE
# data GELPOOFOg5PomFl3XiZwbL6EvwMn03AFCFPwLeFaaT1IuEKEITyhuznf/6RtTMIp/TKBg3RcSceL
# data V5Ke+FfOtY2Tb68kXJsQRs4Z37853ys0XRIu/F/kAk1tITeFG6DpaaifhJs9Zv7y1IG0nIHriQiX
# data PM48H6mDCCvJm785HIGjfLu9DEv0f+eeogEMGo2gmptUqwMC1+h1g16j5dSaf8aGV+H2WF3I8v/S
# data /T5mbtJWe1mSuyQ0Rr0231SQkGcvspW5bQm5xdi97NvsNle6OnN5fl5CMiyB8jLH7lC3zaNOsFWE
# data VpRa3TvUGoMhdKvVbVtW4vE43elJSU6r2+0sd3kSt9oddkKyFSZVDl9PEIZc0n22rUk7XUXlxbZQ
# data a1FReUWZx70sieyfSY5KTWpSaYXbXpQQuBNa5LIJ5bE6lsUGLiYFMgjdZrU74haq71c7XbAntqkX
# data 3B9danO7sYtHp0fPc0c/UFi2QB0dq41eooYF4FFrl6gfCEXVHMWjYs1zi6HUe9U/dJeXbbM7YJug
# data qrioiyZRQp0um9Pqsm2mRdjs9pS7bCSNUDWwrdylJrfLPGp7mVqoDKLeHyjvvKRFDyCZ4nIhMMFG
# data dUIxQohxotWb1PPn49pcdULezVcTVo+6tnev2mXzVLhgpA0n57S5Su1uYhu5l8XG5WVvzszLW5at
# data drjVCQ5JPgvHjVyEPiRhRtKIJrW4neC+RXtvp7hv0cLhuEvQnG5rkZBEcXmZTXDYt4lVIIkFaj62
# data apLrS9SeElvZcClKdxTb0eSlaqwXowLqfpBUbNuVVFbhcJDi05aTZjC2UtvsoZI2/h5FkbTz30v3
# data u1p5OO7N7fwtbVzsuq8yQUChGs2LZsXfopLS8uKbmkGSorT1hUYXmnxkotCybxTrOer6mEZHkG03
# data RZU20jh3hGa6KbPxOoBe04R+2/whEckMVi/obvhF59PvdL5R2/nQ8a4XHr50+GBH45Ndb7zs/dmv
# data /lL10ILQ+8pdO9DmpTs8tlIn6dckT6lTWC8SyDqQsNOVWCBAaHpxqoe6rbtsxctCPS6rU73AVSrW
# data laSUVGKzFuMsgTnpKiXDTrwMr9icZbggRB5uMXUgunh5Caq4QG0uyF1HUxdzXKDOuStfnbtqnXqd
# data ec3KUJdtZ4XN7cEqESe0R4x6je2HtiKPulw4yOyxFaOJsDJi0XWrbbuQy30kK+SndttcCIO5ZXOX
# data LfCorcXweewYQ1Y1iZgopFfhsJciW5QrVS8OULqcVbgc6mVqsv4Flj8sbEkVbpew4heR2wk7t7nX
# data qhMSnK5yT7l6gbiGL8CFsnJcqtytXrBogbpweKAkJBSVl5Wh7Akee6mtvMKjTsa1Umul4FcbqAcL
# data p42UT52sM6QapfEz1QtWlu+xOxzWpJREzQIyZP/+tqFOMI3tLbEU2+zb1QmhC0PJIoshQRsZYcle
# data lLTdVmZzWT02cQ6Kg6vruaNdp37a3fRi11OvdB6q6Tz0S/Fv12Ove4/u66p7svPxnwmjbCNSiRN2
# data BzhI+tHqBRmJZKdaQFJLXxiNZtWIA15MelRyda91N9V0Hnmx490D3vcakLSQKFp72TipCmdJ3KMp
# data h+6w7f7WYOJuuRlBAqHpeoIrwjqyYMHeRRvnWhP2ZCZs0CSkbU7YhHWEVl6oZOejb3Q9+SvSED+t
# data JqUKLCGkxvfHIJkH0LoOG077Rmn1xo8cyB2lJ7kLnbwg0Jt0go/uzJKUwPUE4qzwlCS5i6xlCTAF
# data bl+wKHqkfsuEKglLoZDs2GrU1Xe+UCWtRqikGigPrUaKVjdONcZEHlMNNVpwY/p2TOeS9E2bvjNj
# data sf1GGxBCSnvVwzvDdix66gTzTvWCe8c0T+Fw+xR+VwMV3r4RvYq+RccmJqXfvmz+5nmLf5SwaXHs
# data gu9Zw/mx96NkMYsKb39gvljT6Pljmnx+9PD2832qHaM2k5UHO796KwpdjJVslemOtatXYUErKncV
# data J6pzt6mtZWpbGcnFpd7mKi8l/nIH8dnLYHljJfBgH0RS4jbhxtJWanXAkipFarCnRhZJeynsuXhh
# data XSQtU+6y7xHiqh32sh1qtweriposFO7E0J0uTKKRThGXP9otZB0UVgUECvT9TtfwCLbfnbV6zX2a
# data Fcu3ly9aOLxw7XRtFhea+3e65s1btuiBsWYTDRAYQcNdtTiJjCFkJd2tR8UToywjO754CVnEjCT4
# data gDizly3Yu2DZsgWB3hlJcGy64hzY6SJTYLtNrdMHNuyRy5gZOo3eOHIjLk68p56n1i/E6pZg2xlY
# data 34SMAnNQ9AjZCTb8ZuwRpU7PsP07sm2Sao21Mr7FNo/HvA+4SE+OsdhpYmL3CWnZHG7bdyc6flLD
# data icA2eWBUJWB8vPmOt+a4dClXZzqdanEKfHnmQOfpX3fWHe967Imuunc7Gh+HTdL9q2PC/Corv084
# data RxRhQ0zAqE/YplUnIdmipAon2RjJ0cFWVryMNHQcAi9UL1ZrDSkLF4Y6rG7PMmOqVqMNva8Eu6bY
# data HSQI6SeynSGe0JT01OB22LCYJIsm97hbn7Pc4bh97FIqDHjsmh57WYUtNDBOvu8mNyoiJq3H9q17
# data lCQBqcUrRBqeYwRCpYcXePGKJk2zUCgYaRaS/3BEoRijJ/SoLu98563hfkI/jttP0Q8sGJ1bsjGw
# data zA1v1Uinu+nRrrqXxHQuPfpk17P13sPvdZ79Kd1oAvE1I4uDaNTlW12oKjkgo6Dlu+xY4hJg5Fdg
# data 5Vpr8yRkl5fvsMPaEY2YRPUqm2DZ2d1Oh3U3mSiliaMSLBLCkxOG9b4d6gWj7qnVnnJH+X02V1ws
# data GuxH6qR7cSRPEGOkb9yY7nZai2xk90qiE1MKd8XWuKR7N96bvmnR6LDx0dELl6hRHrsH6cY746OX
# data CBdI+EJXbFK8Ojo6Xu3cqN20cMlNqWLqIxIpy0ZT8aaNq8s3bVxZumljpnXTxlz7po2ryjYtSyLL
# data jbTgcxF6ibQIxeWlVnvZssLE20dti3EblxS6RoLtjV2YtFBdZqv0jF8MUkKhUdaa1641Za7LXDay
# data c87bHL8scXFhEtk3kQgsbvcyEv47UjLhmHMXjPFc07KNSEWMXGEvHjfuA2P85lUmrA0kPZIdaQTE
# data XBgYzVihlqjJikWuxgslGpPCgrEG8OiRR1dcOl6iRxs8ZA5gTItzAGO64+yPO0+f6ny6vuutn3XV
# data PSYaqp1Pv9nR9AJOXd7n94tjXTT1hLVNmtX/y9PbqFEoHMqGj3IjR9wkwSQSnxHRw9zNRjwtrlBW
# data 7+O/7qraN05ZpSbZcOv8YPhIh34o3SU9zY05z/7jWdKDpvSSeF4cOaViebCX2RKEh1vC46sEW6XT
# data jlz/Xhgh3A+trkRPped7hXOUF+0Y+8Ak/Vta5+alVLIBitXtqj7Y+fhL4go6KhXhuKuhi+KwFSLs
# data aeLCHSo8FRKb0fvGY52/eURcpbt//UjXc78ef40NZe9g/5nY6Upwlm3/781DeP6fkjL+83+dRpdq
# data 0I99/q/V6tjz/38GHjTnWXh+5I2QnIsT3g99EcJxevJejRdemAbpOTUXintR3K3CO8YIHccFqKTv
# data uQLvx8i7Nr2EGbzIwH255D114F31THqPH/N+iqBBJzKIvr0i9+tuEPICHbhQyYv5kvvkPeSxG4S8
# data QPKub5CWa/gdLT/6nXqs5B6hWjfCGk5k4N6dnZ7i8doymL4XX4P70vIVI49ifqR+RCNoOyxfdRfn
# data SJ9v+PT3//FYsvlPu6483PFO2V0fpSVhPU9yFCdgja+oTLC6Sku2JbrLE5Ol7wP579G/sUGBfg2V
# data vG0n/lu4/ZJwU8GNEn80+KLET977/mBMeH6M/4dj/IvG+FeO8bvG+N8dk59mzP11Y/wzJP4poGHM
# data feUYv2VM+H8dk1/4mPBRY/zctm2OCncJ56zwFJVg0bBuLXd5OLen2F7Gbd5sdcNC9Gwmux23bbvN
# data 48Ydl8NWxpXaSmGfE1+R21lGwpdXeMjVIudu4WqJC9GLKq2bt9nLrA77Hhu5WVq+y4bLGAZFm8kS
# data 5dlMjGPOZbW7bRy5SoZDKrc8Lzcre7MuUc9tzl23cjMMRNt2u9tjc61bme3A7rvOutVB0tleWl5G
# data 09ksBh034PAYkQnzaOS/8XxkJj4uabcIu30iiVtD/WTsk+8sjlId9PP0uwuZoB3wT8dk6CaKcdpL
# data NIzjfEQnc1w/UTT8ENFpHHccOgOT5gRRxKsniknXQBTrVSNRdPoZoiqOayaKYf8B0Qkcd44o0j9P
# data FCVtITqJ4y4QRSXaiGJgtBPFBL1IdDrGUUbCpTMc16OsOtutuJjQqbj4Uueki09fVPp+01l4FbPg
# data w6f/POffDvy58OqZzoB7ncSdJ3GbJO6lErde4o6XuGMl7iiJO0LiDpO4FRL30Dcj7n6JuxfuhEu+
# data 1RlX+LmfD35wcueKN/62d9k10+Q34iwbB+WaWSX+gYYv1ad59URcP9vte/qHuXGW3Sb/wLNfLi4M
# data XXylNXv2qa+5B//6h4lX2rODDnGxk2Li1632+XUHf/nRJV4XZ+Fjgp6X13CHeN/M61zcJy1BtRP7
# data 4lWc77khrm9yENenDA177QvlnZYqS45lR9S/DnIZIYc+uhRmenLQmMH5Fn4TbrnTwvnmfcPHXI58
# data bFCpkV0LHQjpmyAL/slbX1eVv9U28esvt63uP+M65fTPvf/diVcedOqq0i0P9z+YPeA8VVV++ZaY
# data Uzv9A7u+TLZEW9aZf/BHeQoXjTjFq31VoW9wWeb01pB5q32cko9NMr2ZtbrNdFmZ6ZvJ+XoHNTnK
# data uZUmzpf2TVLOxOhcC3HnfpOQE/y8VnBnf7M4h4ueIriXfbNwxf2mjSUTTnK+Pw2Gqv0DWV/OW0Fa
# data MBItGPxldlRBVkFmoTfkMK//ZOcE02kvNzeo9qNLyqm8r/bqZ9CCkxNuC+r5Iyf3hcgXXZV/FTHI
# data Ncdflstj1vHaanN3a8gRXneb6Rde56bVf+vbyaeoTbyv5EaYRdmj4IQrPuuNassLXq7pqW94YX38
# data cC7HfY7FrB38D/DfwXODPFeAe6jxBHCS7MwPLYoGvuHzwcijQS8/b8I1ubJBkbMBm6R/4F/+6h/o
# data +Ov+AV74zipC81JnhPqlTrnm6Ysy9SEvdre/zPYn8ev9/ssOhMkn+15OyIqQOypN95v2mB7OkrcE
# data rfhjgfxk5HLncq7pXYRpBO8A88ianKNaUWlS3XG/6dZZe0wfT+Z7XuZzw0fHOYiwB8AokHz/pXw7
# data dEXoHST1Wyt3nFYhZMxJJVqetHIOStvkD17BR99vmuVUnt2AOL1/47kcst7DnQ5+gPaR3yYf5G9T
# data hT6cdbXVuXzw7dmIv6Hktkp+kfbjwkrZoqSWFytnrX5dmcA/aAryaYLMlyOmDxb6Bzb8tXKTf+Du
# data v0YIPc0vfqzpGLdMrfAtVZguPxtR3WTcRMowSbgrWzzp47AVwb7bg+831eL60r+GruBQrg1bBs/C
# data wJj/795l6q9QlkmkfjA4/hPlbCZlhfsXUOfbCotylTnyR6ZXsrhW51lXScQgf+vaKPcW+eKT6/pb
# data /QMv+/sQ34OwA28HWyZa+DenWIyWCIt/4Gm/Yq5/4D/xVwPfJ/6ok3MtcXD9h//zQVMzF43ZmazQ
# data K5bVZCnbPs424s4uIcbv/PJ631n5opqmk4W/LFyRoZyb/RV29jTuchhXdXmtfKCV13UgT/XDjV84
# data kWfIPE79W1Xm1aB+hY9X8Mt+2/NbmbznIfnqyxmyiGvB/Z++9Ye3Hr4skz98WSFve+vSH5xnB9/m
# data 4xSWSZbZLSFzed8t19XxXJ8shOvjgya3hPSYODuXwfEa3hd6PYM7xoXquYSg9uCYZKfRMnh2lvpr
# data r+cuflnsLLTbgq+9J7/mVivfTvwDHxfWGhqzPjtyhUz7s2vyaQXKetw53oRaapRnZcbguKltn3dz
# data PsWU0ClTwsO4CTHya7yP12SEX/ae47q9EwV/h9eKcZRxxapT5ipz7jftNlVijXN8QVL51Bup/hj1
# data fv211177E4whP4yB524jY3HF7AWLQz+es2J1/wOuOblzEG96shgz/4uZK0K0vJGU6FZVSNxtYhlC
# data o8KjoubPmHHHHpOs52F57Q+VZyOou2DHoHcqdUc6rnjDqbvN0eudhBwedE3MnTScw0deTn0RZerz
# data +Xwvoky/Q5lewvz2wF0CFoL54FKwCPeugeELnW/L2jRX+X5Vy+QV70ZPzg1HegW0xH/r5dPyoshY
# data u61EjTBCn6b9NfyL7CBfSNCJjJ9uis+uuSuqhNdHbbns7cXaMg1pngSNb2fPDrKQlohCOV9z3Zob
# data hXR30HT/rRdrvIKP464p+hV9CsXqy4qIKWL/D82MkWmCE7hr8q9e7guVi2qQH+uRK841xS491tci
# data P/V112rVxyqk+yuXMlc1nO4fvGqL8SzXVINyvHcrx72AciyFuwjuh4QyKSqP9U0PqkuQtx3I4j+u
# data yQptm4T+naibJLRiFS3d3l7ZNcUUft75cN4XwvP6oKt8n2xTzMmsy7z807fkdxnPRsN11fs3tO1t
# data SHsT0sZ+uTzEUm15xjLbwsU2ZIV9in3x0d0z+RRlLR+zBvOp2b/S/LdPeb3Py83D+hw64M0q4Xsy
# data +fC3n8kK/SQS5fj36MjcSJTjGVoOYy+3aO5nD5ccyprd+n6JrCdLfjhrZqvcfihrRms2/k5r5Utq
# data uCr7yZ6HJk/49KGs801cDB+zP0vZ/kxWQxOn5tWRpvCzXMzXXi6GUw96y1Den87iuBixvKsf5UL6
# data pgQ9Uh9m2WfBznMt6IraMhF7b4juD+G8zj/Q1bPYMs/JR3Nzg9VcjX/gSf8i7NzBcznB92O/Koab
# data O8uitIT0qYLIlQdwRYnQcRbi2+VXxqiiF1rE0OX+O7GX+weUN+r7OOWC9tN9wZMnfRZsCI6RI4ZR
# data iLHJL48Jjk6jMe72B9UT22LWYFB4UMyswWBulkWWxtXIjFhR/XzKcbOqhUv8snWT+YvWAS83X9nn
# data X5JiueLlU+vNv/+Mm3ev+YrX+HaQZUJJmEV+eropMnquRX0bZmHPvC3Gs8a35QuDLGGW0I/D0fK5
# data U8Vxf4K2/J4e/8CLN8JyZbNX+xZyu02NTSE6jNUpC03PfNPMPfNNsTb8mtzX3PNnjoy3/tkcdysO
# data qKfRtu1wh78tr3y5b7qiLl7e9gTG2aGsCW0TMFozXRNyJyAX+dcyt5iPpUd2TT6F6/kvjoy0jEpl
# data JufjOfRZ01NI51Qkx32FdMMbFJUHsoIwXuUfbxpUrOBiDncRdS5Xvl1wmozgvmhxHZBfmRkjpjyr
# data h6s82jddXocZSNawr6LFNSwQ4guv8qweeaxHHiEo91S4DXD3zyRjY2B1yKJqyy0W/uCEj9PJChid
# data lpsuxF5M0798WWn5fLDtqH/grJ/YDfss/O3/0yz7VC70GTc/xcLXbrAsRI9X+n2ng5OCsNaF+EKj
# data FyWlZi7ngnomKDqyyWoivzgBf/eDJHQGwm/x77/MyYnv07eIP/YGn3Kv6ZfmP7VO6OMnnPeGXgvq
# data b+i76/YDTVwsH/sXL0krFOtIv/eVa6HTVl/eoVD0rFX83htMUsdux/sM185nhTXxsVzsea94JfHa
# data gZm/EWKK/vnXwky/9l7A+v0NDh6T0R5kXcccyQxZON0y4WMT2iA4OjvXJLRBCm2DksuZ2NflPVVc
# data y6BJl3HFkJ95+bd8aEyYZetUfgl3TXblocsmxWCr6fK+2P39xy0/9k0N7pgW2qIna060PlcvSe1/
# data eS1XFV9FW+Q+Xq7EDOL1/oFXrwfHf9X64VdV00KiyTWMyeuqWGX0h181T5si7N7PXv/wKw5zLkS4
# data +/R1ksYHfZN4IZVoMZX91yfHX2mFe4F/wHtDYbl/9n/dSu5ZYE/yBhLSP+C6rkq60hqy4H/0TZb/
# data +VaSF7kr3iu+zt9+pfVYn1JG7HblXPRv5vrOFqwhX+OAPQHjpTlKXF9fhf8/I8W15Xns6M/Vh1he
# data GKzWfDZ4sJ7/ieKQ87T95OeDsWn/Ho2/M0EVmQvT6VxovvRuHzdZ8Zn6yPNmvj1ucdhnnw8q0n6P
# data sAqEVUjCdnv5I/LF8ra5R/hk5eIdH38+2G1sQbjuSFA5Eu6C9/PBdmPGlc90GKm410buXakQ2vtD
# data b9ugQiM7JHu+bTBM8xasg4l//HywEaH/jNANCN0gCf2m9xQNcQwh/oIQRxHiqCTEi0iP4+60BB3y
# data D1y/FnQkPG4iylWF0J0IvReh90pCP+rlo2WHH8p4JmvOJwqNsi9cGWlSmBqQxy2fqPp41aSLoX18
# data KH84H7362nX5wcmnucTaVswz1TJLoyXPssr8Uqv8SEPPbycrhfbytnLqJ5D/LcLs4xcojqw4mWYh
# data sZ+4ziNc8+S2piUW/hBvUCT5WldfflzGzZ2iK7BMfHNNdmC1/2s3F1NrmXio3jy5deKRl7MMLZ8P
# data njdcQbuevwUMGWnXOO8SywZLXIliLimRf+Cza3EldyKvfdeQB+6UwO7+47WekhVmebuyj1eGp1zw
# data vlay+vIlOT+3pbD8skpOzjMbLKSmkZlLLMoM/8B717q8Yn1113/HkRKT/i8w/A35FyD/Akn+3V0L
# data b11iUSzcYDnepMBu5B+ouzbxMKfeYFmRRdZRknpB0/qsJZZcwe8fOHBt4pGCkIWoUYRhCCmGI8Vw
# data SYpNXWrLft91BamXElavB+Ffz+r/NLTPn7xg8WQywlJX99e4Ph/smAEGk558SOjJn3f1xnZjnF3Y
# data tjCaP5Jv+ZEJK/rWNaafYI/4yTfN+TKMh93X+MMKoTc+GNox+7bFQQflh0KR5rEZwVeejcE4Cs64
# data sn0qSe3+rkXYiScdJ2dP/8D8bvkRfn5B8g6TfFDtmPQmaW1jpVZoN+yBV1eaQwb5CRlf/etDSyoL
# data MuAO+9L72aVg7MpqC7fgray2Jj55keUw8uW6J72uOnTanN6us2D3MK9vDzpinXklMsYS89I0pNG4
# data 7oksWa3MNNB6zsSnyo6cyvqkfb1Q4p5r5G/kNcVs7IH6Arh/N8TN7wgPsZhn/4WTH+ISMtp/3fPB
# data 5D1o2/aUjCv3oHXbpoNBpHXjhdYN74ocDFGrLTGVoYfXZsifVx66MfDUl/IjqI/sz+u46KLZikM4
# data 7U6b8JNanKjav1E8P3WQv13xk4KMcOeE53ndT7O+bOcNL+GcHFN7OEvRFHx4zazIQXk4n7xvnexw
# data qOlZb3DCah+vUjYFzQvqIaNLJlccUvX5jcuxksiWnfAqnn8V17lFyqZay0eDyirSvq/0KHnZ8wWW
# data oGfQ0kPVp+VHgg6fypr4WczzX4UXWP5YeCVb5guR8anTMmXPiyvh51cbsULJWkj7/96LHJXt3gKc
# data ePwDS4YUlg/nvJ3VfOWdqnKfPEjRE6R65HJnpXL+8Z7OSlVPkFx26MM+hTwimlvc2LQxK9vc2JRt
# data icYa+3HIlP/4sC8k5HJUmqXAIv8JLKQh+fM/u5W0tHxI9jy56h+4cY3/wX/+gU8JSvhj66TX8y0z
# data LWRcbf0mZDb3VX3Vu7Cl4j67yxIWk/m3eTsvY+/hhb3HHDTYar4cmvJmRIbvtSqs4MpjfROCg9BS
# data WssKSzpSLg3HWL+qg4/kw6f6B0qv1sOe4g3BSd2tMcJ8vHyVrLMZvsf3cdHlPi77o0uyGNnz6y0x
# data teIo7b62wfLZJR6zbPtQgcWEGA3XJvYZVUEWs3l3Oxmz8ClXmrmv3qviFgT1+dNWm5uvXIf7B5az
# data WdxXt+2D5dlX7lNxETE52fJrwRwX19iUkaU08UbON/kGb1TFZVyZue/P2DV/G/1fuX8Wds3/Jcy+
# data v3RgvsAiJW0UfnUhcUcXWGQp/gHVVQN6CHn5/Mb1l5Vy2ZECy4ZNhzfBDojhYu4wZZrIyuQf+Pqb
# data xj7Z5C9aSZ+ehqurlU95MysUluXnWGFfz2pv/Rtsy/tnp1jkh/pgW76T9eDA8jflR7h5L2b5vM2w
# data 6r5xNeU2C2X6jVCmwx3c/Khog+UtzOQcy42BrL9mWcRe/OpqvnluK58alHhrq1zPG85m9bWSPS+o
# data RWPh5i+y5CLML66mQxtniqV76WqaYDVf/iYOJ1LOdJf3L5/x+v/ykrDkHP/0VRI/uHWhEOp/0VBi
# data fvx8/8C7Vx+y/Jt3pDwZKM/VL0gOpDyvf0d5MhHmXpQnE+UR15x7UB5ik/2c5jRtuDyZQnmWD5eH
# data hHqahhLzI+Vx0fKEYHfTCiMQVtRVxbN8ahV8WsG/5WqVeVKr4vAawbcevpDWNfTeGviUTXL9KvPn
# data n/KGT7rICCTlI/dMV7mTfCppN7O5HyO4pStUyD1+RV3WhI8LMHp+F12QWyAZPViP35MfWW+RPV+X
# data FVP7myZ5jezIXMyrB6/KMOJlh5SLH+x//Fdzj4QsnvDxCvT0AdeK3BU5Upvl2HtzhZngH7Bd5Wvn
# data Ht6AcnRc5dXpHRqLbC4py40Bj99sDrbcPjDnDfVs2WGsohpufpulOZzz9VyXHdk4K/hQ9q0hh4KO
# data TMAJtygq9NDtnY26BdxDOFe+Op3j/gp79G6474f7U7gT4V4L9yzYWVPhNsD9I1zvgM2qgjsC1/8F
# data bm8Ex82Euwbu0xHi9T/BVrs2jeNcJE2474dbBbcC7oVw/wH2278h3JdTOe443PVw/wzuZrh/gXD/
# data cwrHzYM7D/nsnMxxvYjTiLQ/m8RxOXBPApMnclwTwv074n0VhvQRzve2wqJQP1E/2TIdp+PggzcG
# data FvtVB3mNHFZLnHNCve/sC4N5Gh3WNH7u1CPBx/lDU45whz66JDeHH/noUojHP/Cnqz3e8Ld/XK+s
# data w1U9H4NZrf/oEp8dF0tOiv/janB9OE50BafD0MvXoifkhgm97BV6+cZATa+88nBW8B8OZSk+9g9o
# data viFnLJzb1Fe9XFMcyrpyAtoljDy7iTvJG8Ox9+w4zauVZ8m5abEucG66RlNz9GqWqBb3fMypv0D8
# data T8I5zh/KcW9MJs8XjCfDVppmP2CKGOTn2JFG+EUV0kjVqYSnFPIrk5PFNO7ojcNM1PRycZdajWdr
# data EPdZpPMe0rFPJuW4MfD8jeyo8Bby1GrCH0Mw9u50heSGCGPvDreYRlxviKZZqcRZcQ3i3oe4WyYL
# data tndmkGWGZY6l2nLp9IaT5LlCqU58riD/eg2NG9qrUN8YKMFpICvqltapCLNTNzV3qiRMr3eKhYS5
# data G2Gyo75omX9Sh3lmRKnP9Chi4iy/u8Sl/u6SzAN7cx95N7IE+Wcj/yvgLXAbxbJkk7KQJwzrT6ej
# data Fptd9Bz59T20JB/2KJHmsZ4qpM6rOYyN226EIMfQVi1KtU+nydVKwnd5ubiPBhVVQZ/9y20cTm5/
# data wPz6SQ83l1+qtKz2hSon9oWp5M+g9ZNeO609SZ6uyF/XWXjtjYEnbsiPvJc1v2U2Un1WNzt3tiTV
# data 97ya9D++pcJJeRbuPqGbmTtLcveEl9cqr3Fq+cI/tIbOXWHRobzFNzg1j5VM8brs2WmXJnOPdE/m
# data 4izC84qHuaYDqPtJFcddwrwohHsf3OfgDoZ7Mdw1cHeDE+G2TiLt5F8ejNP2RLTSEpTgRd2S3CXC
# data eHHR8aITWmlqj8Iy1yITWunx61WW+j7/7aGtOsR4WafN1UlidKKd+BqxlYxCK3E9nw+eOIoT87Kf
# data Wa6a5DXTMUJ/djr+pPz1dEuwsE9dvS4/km1e3BKNfipzzc2NlqR31puPEG2X80/fhtze0N2We5vk
# data 7q+8R3tCuQSstipV3skcC0lzgnA2uDHw++t5lnNePvZD0lbPkbb6MdpKY1GQtnqUa9qG+j+h5Lg0
# data rBt6uNfDfRTufszHDqgKfhf0Q7AnhOPKJ4rnS/J0+4n6Wyy1KNePLz9k+Wxw3cEXBgvrnadnHMmy
# data fHSJO8RbIrB6yO+BvVfvH3h7cIJwNlp9+TGFxjJFX5wdou8IJ+djxY36k3di7PkHsm8czdK1LcJe
# data E3zcP3D0xnBKcyOwKgXSavOSnU51owCxZIgVh1i3DMea6f+L9+fmyW3JhYvX8ZqHzFdbFeo7hTXv
# data 5BBZ82QtWNFeafVyaqPzba/vbVgsmB8h6gjLxNnISy4/NOGT+WSv0s3PnS+08ZN0DGguP5ggf3NS
# data +zSncu4SC1k/5l5Hm9aMtGkQVtK3v65arfpENndaldKyBGEmX19iibZMmtvlDc99Mmtq+7Qq+dxD
# data zmA1uccL9ybMPT71xsC1IeIOnfu7r1Rcq5esWn/UKemq9SQdA7dnTea2ol8ehYk2B31xEetmENwv
# data gHfMVjY5lzf7YvdVZ2VcmbFvShbnu2Vf/dWqr05e3Xfl5z1y+W/75sgVP5f1yKcRu/8lC9f05ldc
# data VX3P+w9yTVk9Mllc09Ge9531Pfsk/n3wZ0r8mfDzEj8P//vlkvhbEF/i3wd/psSfCT8v8fPwv79Z
# data Ej8f8SX+ffBnSvyZ8PMSPw//+6sl8TMQX+LfB3+mxJ8JPy/x8/C/f7skvgbxJf598GdK/Jnw8xI/
# data D//7SZL4asSX+PfBnynxZ8LPS/w8/O/PkcQPR3yJfx/8mRJ/Jvy8xM/D//5kSXwO8SX+ffBnSvyZ
# data 8PMSP8+FW5zLYZOrObVzORkp/9I3R6a+KvM5lytPkvcsnK/4NLdwsEX+tn/goxtnu4MzZNe4r37W
# data I+edy4WPCBZyvh/sq7rMh+U05WbdMZvzzdkn53KasrOewDicLYzDmH2nrj58Ban7jiJfkoPiKNcj
# data m4pxyD1Hx+EpYRxm9ODw0fRyz/vuU8I4DPj3wZ8p8WfCz0v8PPxkHA7HLzoljMPh+PBnSvyZ8PMS
# data Pw8/GYfD8deeEsbhcHz4MyX+TPh5iZ+Hn4zD4fjZp4RxOBwf/kyJPxN+XuLn4SfjcDh+8ilhHA7H
# data hz9T4s+En5f4efjJOByOH3NKGIfD8eHPlPgz4eclfh5+Mg6H4087JYzD4fjwZ0r8mfDzEj8PPxmH
# data w/Hlp4RxOBwf/kyJPxN+XuLn5WdwbsnBqdO5vO5ywGVs4tSKptWXe50ZsBhHxicJG4MxKobi4s41
# data 4Vyc0diE8ZTB+cIauYX9wnhtGDNeZW+v9im56wODf5WdJd+MkO9FyJcyy+i/gTKBajjV+VRTqMqp
# data BlONoDqJ6kSq86hOpRpHVUY1kqqKaijVACaGco/lr1o+MXRWKJebY1rD5Zoy13G55lUmLqm0zJNU
# data lEQ+dncnrb8rNzdJ+ElHZRL5At3jstnc4sfHbqfNusPmShA+800Qf1ie5NEZkxMyNcYEV0UZ+d1L
# data gruoxFZqTdpxH41Ff/JlcyXREPRn/oEfTCTtdCU47B5b0i5bWXG5i/77ANttZYlF3Darw23jNOql
# data y9RlFaVZdo/wKX3AiavaVHIhrqLMbd9eZitWO8rLti/cZXWof/CD4WDLlqk13HCqm+82r1mbu3rV
# data 5pW5q0gK5BcZSIIIfOMEyyzgdBojuemyuSscHhKaunBNl5aqN3I6rRhZ+AEs7lMXKaDBQC4IVagk
# data rkr1UklA4fpu4to9fJ0rkyS2SJ0s1l8IjiTVeloX9dxl6lV35eVxcePXbZFaL/zkaOG3FT1u3MqO
# data xBPzjbOXeRYK/+gDaehhD+4YuK2kedHS2hSxkd227e5Ascj35w5b2Xe0fqm97G7xX3YSvs0f8ZF7
# data 1krpvRHft/bTSIFtRY7h8hI3rieTCwna76pTYLBll1hdgdEmunE9d9U6bepIVqh/nq1su6eEhBvx
# data 3BywqGgrHbvUJQxdToxCmoj8jgrzr5gM2MDlpeLlbKvTWmT37Jbemqc2ig37d2qMbhRG4reP+0DT
# data 7vqudhUaDZexFJDw1DUq+Bqz2bR57eq81SsRx2ReDr8Q1R6oHSn2IrVxZMxIayB0hNABaeKFcada
# data SqoRyOPIP/Q1PPo1Wl2yPiXVYEzLzMo2mS3Lc3LvWJG3ctXq/DvXrF131933FKzfoI6dt2hxQmJS
# data upi48OsT8rskoqM6S/jXO8YbwGIpEkf6GIEStFyxfTupTqAstHfEews0C4SuF3qduBakLbg5nWWB
# data UcQJpQmk9O11sW4tKrZt215i/+EOR2lZuRPrhKdi132Vu/eMtMTiJI4rsjqK1tq2k3+OLCuQG0fH
# data cjb51Y0wnsR9IozuNyq6X02k39GGUyol4axOJ9ZpEnldeVbFtm02F7fd5llVUbrGep8JzbeyvLjC
# data YXNjLfCIzizxV8LcNjvElW8rszo8u4US5Fs9HpurzE0TILGzMZyw6xS7OX9I6OSIWVMjImeDs2bP
# data iIyaHQXMnj0LlMIfGj5ramT41BkzEGpGZGRU1Cwg6mb4J86YipBTZ0RERs2KjJhNQs4WEhub4pSo
# data GeEzkExkVGQUUkTGyDRy9k3w8wQyQEEQDIQolSpVaFhY2MRJk8OnTJ02LWL6jMiZfiEYggQFBZH7
# data oRMmTgqfMmVqxPRbZs6Kum3O3Jh58+MWJyRp/WK44GClUhkaFh42JXzq9Ihbbpl5623R0TEkiCY5
# data xbjkB5kmEpCkh4ATJoSHTw2fNn3mzJnRs9Ux8+IWIVRq2tLbsyx3rLxz+9h+GJmzuLWW7DfoUsfu
# data lVgBuWKX9T5LuavUKo4Ofvj3AaKdMRJV/HU3HV/uzOJd1rIipI0U15VjtxdiW4uLzUVFmWXFueSf
# data +3PYrLtsGP+24rXljvLS8rLs8lJnhcdmsu+yu8tdQtYjvU98efbtJR5LRVkR+cF3YFghBzqE1haV
# data u2yjayMGklyzuzGubC570ahrmQ5nibXsphvSGSMMbKFxRu6XwvjJ2k3+Ob/R127Oglz9lkzILXOR
# data nfv/nH3Y9h/+B3nJv1EWTr/1J79VkI6BwH3yY4gfzbrxbxbTau7+aM9uJ/kdWbFta3R8dLlbdNqt
# data ZfCVWUvJrSJXudud4CkvdxSVWO1lCeR3y7hL9x4EMBjgtbqKSmALFnkqXCSStbQ4VR/9APvFFgMD
# data AwMDAwMDAwMDAwMDAwMDAwMDAwMDAwMDAwMDAwMDAwMDAwMDAwMDAwMDAwMDAwMDAwMDAwMDAwMD
# data AwMDAwMDAwMDAwMDAwMDAwMDAwMDAwMDAwMDAwMDAwMDAwMDAwMDAwMDAwMDAwMDAwMDAwMDAwMD
# data AwMDAwMDAwMDAwMDAwMDAwMDAwMDAwMDAwMDAwMDAwMDAwMDAwMDAwMDAwMDAwMDAwMDAwMDAwMD
# data AwMDAwMDAwMDAwMDAwMDAwMDAwMDAwMDAwMDw38XOpUc9wrIw/04GAbGBnHcRGjBAo6bCa27wXO3
# data QhXgLPAo/FHU//UNf3kDIiMKFy/nuGDoefhDoX8BJ4Dh4HSan5yk5+c5GbQSjACngLeAJxSiuxA6
# data FZoPTgNRPG421Wt+fzmSV96ALkU4v+jnfNBw+K9CFf9A/Y/d4IfdmqD/5xwP30iuK1Dj5dnZ6eo4
# data k22r3Vqm1uoS9YmahJSF1MVl6hDMarNutXN8HJxBhoRMLjg0JFPJq2ShiqmKaXwEP52/RR7Jz+Rn
# data yaL4aJ5LdJe4PS6PdSuXWFbusSVuL6tI3FphdxQn2Iu5RHuZx+ZycsLVEqu7hEss3l3m3l0qqscl
# data 3tllc7nt5WWjPJtxz2VzkHCiw+nwkPTs+OuxVeLvNnhwq7zY6rFyiZlrVibaKu3FlVyirWTzNpe1
# data 1EZLlJmVm+Cxbqc+p7Voh3W7TUxqs9Xlsu4Wkwq4kaG11F6EwpQjEzHxrW43l1hUXlpqK/OIWVk9
# data Hpd9a4XH5v7e/UzGYQhIxp2HFxnLSftHBBlnPA1Xy4ucKQkXGC3zwb9hrJFwZPwTRkrSUVBqaN4y
# data Oi8It9D5IqdhyPwwUr+MziPCv4yTbwYnjnkSjox3wnhJvjLKleANGo7ME0I1J+bLS8IXgioah8w7
# data wvwx9SDzzkbDZdF5SlhJ78+QhCuj6QfTdYQwbJx2tkvCBebQuTHhCD2ScINBIrfMHQmnpLpHEo6s
# data W4TKcfKtkvTvlgUiG0JvDlcthnM+RNYonUglN1KXQLhDkvSidCIV4+T7gmT8qXWU44R7XRIuQyfS
# data M0640+CkwHqKNazuxs35Ev4OnEzDkXX76LeEa6VtJ6dr4jGEG6TjRToOPqH1DazjdX6OKx4nvc8l
# data 4cTa8OP2RydNVy6oDOTHHS+XaXqa4X7nhbkqnR+EX4lpObnhecpzyePMo5GyiViPK3L+5nD/J7DV
# data 7rAneFxY+7AsuxM97l3/5/dxDZCq1wsKjFFtqlZvCFwTr2u1yVodp9b8M4yMCrfH6kL2/5faWKv2
# data 3Gcvu/Te/u53Hu6qPqjqPvAY/le5PRXF9nIVGRyqrLu1Oan6lan3mUvuStcn64x6bWoa/lNpdVr0
# data lkob2vHuT7sfflXlPfFM58FXx8b94Qr9bu0Gg02XnoxO1aalGY0qXWoyjfnee979v1Z1PvpY50tP
# data jY2ZlYKYBYZt5enatGSNUW80JKt0yWNiHnzK+96r3VWPjI1s1Ou12h2Gkq3pWm1Kmi4tRYPIet2o
# data yN66J7y/bBobc1UmYu40rF9LsjVq9Dp9ikqXkkZjnv1pV8M+VWf90131jd1NdWMjr63INmclm53m
# data dBLFYEzWkJbS6WlLdT56rPPR+o4zRztfeVTVVVflfej1rvpnup57+tLLN1U/04Zy6AwbKtK1eq0+
# data OcWoMaIKxlSaUnVt52/e6XzyKVXnk/s6Gh/ufGvf2ARKku80ZBnNyw3pyYYUbZoGXZeiRVn0JAXd
# data 90nBs6FixZ7t5lV3pidr0OXJqSlGrXakGTufOY6qXDqyX4UB1FX79Njod6WYtFkrzMkeFECvS9aj
# data PZPTVMn6lOHoyL1z3yuqzuqqzsee6fzFQ10//8XYRCpK7tmVutx8R0q6LlWTrDcmG5I1BpWW9Mfo
# data RC4dOd7x7rtjo+/M2128R2vevhND12jQ6tCQGtKfkujHXuusfkHlPXy267lXUIBLP/7J2ES0mdkr
# data 97jNljvT9XodOkWvTTaiV7W6fySR1Gztqj0Gs3MXSpJmFIYGGVnaZNodzxzvegFD4xeqrhdfHxv3
# data zrScH6YWm3fr0jEcU/UofooWcQ2G4QJ8e1zbnXdsS002Z1UirjFNqzNqU/UYSAbj2Hy9x9+79IvD
# data Y6OvsGMW7jbkZKenpGi0mmSjNk2l0yWPzXj8yGtWLl+BhjNvS8dMSsVoTtPokKlOP5L3OydV3pqX
# data SN+/ceCmJivRluzJMS/fgXZHa6HqqUYDVg/9SO5/L3q2E9HLzcudYvRkQyqiBqIj9zcOex/9aeer
# data TarOM1Wdrz7R9ehDHe/++Kamr0T91xiMO9KTU1IxpQ0GDGQ0n/YfSaSscvv2PTvMa4rTk7VYjwwa
# data A1ojkIhWkkhX9TMdjU9eev433U2P3lQdt+GePavMLpREo9OlpaYma/U6VXJgFcaaRFri7E8unT6m
# data 8j5xAqtb57FfdjQ+3lVXfdMal73DvafCvGEDWkabmpyaqktJRcNqAovLmaNdDx/t/MVpVfev93U9
# data 98ux0Vfm3XFf6h7zmrvTk9OE6aDRp0lL8h3R15gt5Xvs5kobmjTNoE9LTkNMVbIwp0mTnjnq/fmr
# data XYePqzofecz7/P6uZ093HnxmbCLld2N5LDNswNqk0+jJaE5WaY264RJ0P/abztrHVN7XX+k83XDT
# data nCCRrQaTG8u00aBLSSazSZsWiPyLzjcOqtB43rqXxsbcZkZMvaHElY5txWDQaZLRjzojjfmbg+gF
# data LPKqrjef7mis6nrjlbHx96zFClJssFnTtakabbIBExkJJI8k0P3EK95n9qu81Sexn6L23roz3heO
# data jE2mdAOSWWVIXoFktGlYj7CMYDzR6nc990j3zw50Hvl5x+mDl2pfUol71aWHz3aceb6z7vhNOw1p
# data jRTDLnM6NugUfVpqchpZIGhzdL3wVOevnvMeOaLqera+88eHSY889+o4022DE8lsMOStwKhAxQyp
# data WOuN2rGJkIo9v7/jvZc73nvnJjtjJ+aa1eAsSU9JNaJ1jVq9pFIvPNX95Mtdb/9ShQ7txK5Z91hH
# data 403r/T35SMJpWL4dhUjFWo/VbmSd/H5JuDxI4g5DijEdW24qRpZBG0hCJ0mia98T4+w3puK7crJW
# data mVfkpWOZIMMxNVlHGlM/tgTjR19bsPvuPXeY71xBtiutMRXFTyUVSA3kfryj8UXvwVNkt0NLjo2+
# data 3WLamaU177Jix03Wphp0pNxY8ehu1/Xicx1Nj2PFVmFwdj75MFqh471XYEONTefugpLlWLftRqxX
# data 2G9gOmiFddv4D6azLWvHLizgd68n64wWi2eKLjk1kI5udDoY6B2Nj44zWXN277DuMZmL80gixuRk
# data snlrR0yy75fIXfmVy1PNZksxGlarSU3REFM0kIi0JF37mzoan+raf5MxZHDpt+65z2xLgSGrwehI
# data w9RFCsm6753CijsrtHtKzTl3kF1ApzViFdfDGE5OHVsR7ALdTbVdD5/qfOX0TcVYgZlfabB6YBam
# data kuXTSEwR/T+URuka7Z17Ks07i8nGqMfUR++SREa6peuRV7sPPkkmK/airpMPjU1hfQ7myFrD3Xdh
# data yTBosXmgUTHORkpBE7h0s319Zxai6gyr8tNTMD9SklPJ/NAHRtbP91164XD3gdOqrocfGWeNuWtP
# data WvL6e8zZxemwhLHuG9PS9JrAeUL3ndHv9lQaUlead5jIKNCRvUtH9r3UwCr180NdjS+oOt95p/Pp
# data l8fGtcJ22nOnWbuKNBo6EBZY8nD/f0fc7dsQ12zOWyPGxdqKOSAZOydf6mjEUlSv6vzxk501J7t+
# data /kj34ye7629KJ2XHjpw9y815wr4Ncyw12aiHMRw4FHzvdNbbtPY9a8wrXKQ8WKNhF6bpA+kI5en+
# data DRlCBzsfuWm3WHlHdsWe9eatTsEYTsMBCV2IOR1ow7eqO2EAdZw9ip2m89Brlx69qRd2brurLOtu
# data 89oKskYasM6lCrmnGUalcOmFn3TV3rR/6kv37M6ym7MzYTtgDqbhoGccXiC/I252ChahAkO2Jd2g
# data MxoNmjQYLcOGnPfhlzqfO9T960c6D72C0XMKFcA+hXNZ58HTndX1MOo6f3zipppUuD2p68zlVown
# data gw6rG3YrpKmlpfE+9UTX4XrVpUefRKEuPfqU96nXvc/U37Tf3INilRoq7klPMaSkpqToMKr0hpEU
# data 6DJb925XY+P/Zu/No5q6tsfxczNAwiA4o1INoBbBIUyC0zOEcCtixbFFi08QUFAUBFScahAVnNGg
# data AnFAcUBFIA4tERXb2tbX2r7ETo6VtiQ3CYqJgrmCwG+fm6tSfGt9hrV+3/X941t7ss/eZ9pnn332
# data 3ufeE6LP283m3z0pTZkS7jd6ZfiiNHB9EO6G+LNnbf+/daWr2Ko7WfFO24DFY0anhc/GbhOCspBg
# data CPZBrEEBf2tr2K6C057+wpl3TtvJmctGLw7/GPYGPqqKYVGDR0NE91oORVdxdFp0VWioPKGX76pX
# data 50EgARbqnRAi02/Kmg/D0xZgvfQH74uP0BCXstYBB3MVW/UlV1j1wstUI4feuvaTFZAZnpgVvjQO
# data H8P94NA4Gs6NndblTT9g4MBW6xTy/2Cul0+dtXj0gvC5YK7HYD8Bse4YkGfQ66W5esBQJoedVg6R
# data om53nv7Qifrqd53XAr8la9LCpybjHQtyEcN6BAn9gsWs1v23Okkfk7EKjnAZq0DN4NAI0URQUODr
# data TvwcINTV7ysX6gsr4ewAn/9BN2ZPBh2bHpyRNNYvwB+iioAgfBBiPahh+27D1svGk2VhSYnL4lcL
# data 9Qc+g+OH7liOofYdoUxflDEJjuNSbEHhABIM4Tt2xgHB//OusmYv8xu9MDwYZuU/JjA4EE53gaBz
# data AUE20eCutlXgWeny35nPgqkwnzXBsmngfwLADgQE4Ecb4tcT2rnVcPCYULdzG7VRravNeceUJ49e
# data LJ0WnjYbqwd4oIDRwWL/t8+WDAVHddknjMrNQuryMcPW88azhYbPjxgPb39HGCF+q6RrwjPgWAfr
# data Av5AHBKE1TX4f9hP/BpwiYuDFy+A2QSFgDv1w1ZEzIacuBvlVcaoVm+liq7pNp/DT2wuF9RXn6FO
# data HKJOvvPgZUoi9PcxtijYP0II5wd66x/0lqv/WXcJC0DYUgjHx4LfAuaC/N8e4Q37lfXq7Yaqk0L9
# data lQLdnsKubf2TP168JjJ88gI4pgWCPcLR5JjXRum/bj43OjpOKgtfkolXCo4EgcHg897aNENFtQ5H
# data 88dPG68V6TafNeaUQXe6ilr9vne8zjS/JX5rMsM/9sM7ESbkFwL9vX2Y8D/pKn7lkuVrQsPDljBh
# data bSDWXBylj36tudBV7QGwMCDhyzYDBfbKkLODOiQHowc2R5d39j8E/2ljZn8kTQyf8yH2i0GjxUFw
# data doD+xox+y+H/pttVqcwT2MmLIWYKggMeDhnYToHXi2pq11Z99WbGx2w9AyHDO/vUnzlrxofgiBNW
# data IEg8plPUarh0SX+wXKdSCfWbd+j2nYCjs67wnfNqYPTHiRB4TcGP4YJG+4eMASsaAgHHmP9JJ8lh
# data GR+MnhseFIY7GeMPuhQc4v/6UaC/g1GeY/h8j6HiqC5vL54NHAT05Uf1G8/XXznetavo0SCTwGAy
# data CQ5K4GjG+DEPBdkd8reO9Jc+N1a/E0qsioOFDwhOHTM2BA7vgeAo8bGGtcfGjYr66qu6fCV2UzZ3
# data Z6h8x6jHzYYuZgfPnQRHeObJVgjepWLWBhn3HjHuy9V/phQaKk7jpcnLNRb/p8fEpBTCsWXhU0km
# data HAsJ8BsTFBj49kDw3+5nwaS5a+YEhU+eNNYfe0ww7EE4MA9gD0jGwlqd8prhaBl+rIOndXCr/vxR
# data +KQOHsFPKfJUYOf/k0df/SE5WhbuF82cxwMDAiDUfPMQ2u9/3W38sknTIfCaMgt8B8RM2Brhh5qv
# data n23jbisOCQ3ybCqvGj51J98JEcLx1p0TvHrM2DHiMYH4wSZokt9brv6L5tOxTZwUHDhzbIgfE8d3
# data Cp+NRXm6E/sMtZvxk/X/cBYlVwQu9fsweGEQbKgQfwiB/fDLidcP3/6r1nELFwSsCQtfMQlOkWCL
# data wQEzL0bE7w5+4mq9ejOEBIZT7/jeldMYjxM6kzkBiv3H4MdHgW850H++R3/0JH6lA65LV/WOXU5f
# data nJQIxjRkNX76hh/32I6yQa8FqPwMPC/79IlSVtfXHjXkntF9/s4Di2kZzNPlKYvH+sEuAIs3JhjH
# data aa+7OV1erz4yPyw9bsGC5Ey8FXWqWtCSd87EWeT0NYHha2ZiLzEax0Vj8KHgteH873azZmHqhxAW
# data jJkKRiEYdjTYg5DAt6YSu++cg9S1XULdNXn95e263WcMOVd1ysO6PRfesQ/YvqwKTpuKX97AQR90
# data JPjtGeltT/hVwekrRsU7IUrQTOggPjgADgVg50LgbAFr7O/ftT115Z2lCVwILTPw0RwiPf/AADij
# data gWa/Nm01m4zXNuH3V0blOye7RQlTV62ZFD5r+ViYO340EuCPd8XrUz3b1lhcoDtf/c5+kKWFjCbD
# data J4+BDQmeKygwGGJucIlsKPT/LrP9X/pfQuqK1cnLRiQlpqQlpv//NAZ2i8HvvPdnob8YrHZgl/f/
# data 4sCggP/3/v//xH8bwqeQBPH2RgkHeTP3S4b0J1Agvp+Fy3iIH4hEyAHK+iE35u6RfAlC8iUEkwTs
# data PZnX92vwXZ1AJhFMkkADCfG2nPvm/hrBJHyHrR9bRvztfosNc09BTOKzNEwttODEYVJSN4Qyu9nG
# data xeX4Ro+4HScOk+oAr2P5enN3i7lnRzAJ37Ub3KkMp7wlOBFMKgC8oFPZdF1mwn+SpR17X24GlHfl
# data Dydep/ttvVg5fDB1NjoVOGLIjKEfhey62OHyYEvrZV7gaftRKckLRqUkjEhJXrYia0Rc+tKkhSMz
# data Ukcy14WGsHefXNl7bwjFomwJ4Yq8JTdhJnFy5NodSbK7b3JCSCSXSPegjaK9SJL5lSiblya4LvJB
# data wnrEEwmhgx0CnlTS+YqoPQtxvw7snbJu7D3YHuyd117snVk3dt0GsG3wvdv3IA1Cb++PebCyxbdG
# data 8V3AEZBGsXel/LrID18yDYIUjPXu3BjnVb8p15kmHFrXd1Smy/rtGS7rxLGue045raz2XdI717x/
# data neTDQ+sKsg6v+7Zb3YRRUye8uG9F/6zZp3Cf+LLjCkmscKmqKitY/6S7yyfF41wO1ijcrzbmf/fy
# data ikvlV7tyO8TVG511vyvc96zY6Gz1+lE0GOB3+xXuP0x0qpR/P8AFbb0/wQ7G7fh2vOvK1L/SKmJz
# data O6ZdKnP1+LewbT7UO9y6zCVjfMG6j/9hjF4UEeG5AvIf3Ve4i65fUb4cHn3Nde3BdTkbTl3ta1rZ
# data 3lVP7nfKY7nO73ShC8stukv5/i74553wHuz95M549y54aRe8TxfctQu+jPg7TnTBJ3fBTV3aj+iC
# data T+6Cj+rSfnCX8pddcNSlvrFLebcu5TO6lKu64Gu64NIu+D+74Au74Nld8KVd8NNd8HFd8N1dcKIL
# data 7t4F9+wyP0GX8kNdcEGX+te6lP/cBf+rC17VBffu0l9ml/KnXfC1Xep/06W8qQue1wWP6tI+tAt+
# data vEt9/y74n131JyMzPT5tNUpPjEtISE5HGelxyxLQwtS0xGW4aFn80jQUn5KakYgLM5OXJqL581Oy
# data IC7IRCuWgQFegtJWZMYnQZgAPaSkpMajuAWp6ZnQNiGZ6SEzNSUFLUrMTEtOsKHQO6AZGEmBQZYm
# data Ls1IxPXT8c12wPCI0Dp1RSZaiPtmPjOYEuBzIcMMWmobC7OJGZs/Pz5zdVri/AXzMRW6T1y2EneS
# data mJ6OFq5KT85MRAvxDFFcZmoy/khh5p0EpWnpycsyF6LlGZjr1/1AhdRVielMb3HMDHB1YAwmn7wg
# data fj6OizLnL43DU1zG9gADYOEw3wSYn5yQvHIpTHX+/EVLU5ex9ee/KU7wT1nzBknxT0C4V+zDRuPc
# data ongYAWN++KsH8wNGBqEPpkRIw+b7jwy0xSHYj//9H/cdyv/uH/ed/mxRxR7CZguxDZ49dLUj9tBH
# data CPQm6sgl3trKXsnJzpjLU2z54w4O6k3g73oAhA6bMAQHT2MIDt8dYB98rxpDcISDMQTn6o0hONvh
# data GIKjFWMIPQdiCIY0BENwqOMxdIE4CkNwqjIMIRqYhCEwPAVDYG4ahmBQZ2EIjjQaQ3DQMRh6QqSA
# data ITjvBAzBKSdhOAyhFAzB+aZhCAFBJobgSLIwBIexDkOYlxxDCHQ2YQhOPA9DMFg7MIRgIB9DcPAF
# data GEKwUIihA76PDRAcfgmGEEAcxxBWugxDCBrKMewPtgfDgQhdxNAHoWoMISi5gqEvQtcxhADoBoaw
# data QjcxHIrQLQxHIqTB8H2wcRiORugOhmAwH2DoBXEghuAw6zGEAMaAIRgJgWSEUctFDQL5VQOvboSO
# data V3dE161ud53AfE33+Dks7De7/xz03Y4/Hz+/onudr++Uf9Ap/3On/K1O+Rud8lc65S92ypd3yh/v
# data lD/YKV/QKb+jU35Tp/w6yGd90Ea9xtM6lSV1ysd2ykd3yk/rlJ/UKS/plA/plBd3ynt3yos65d06
# data 5V075QWd8qhTnn72Nm/ulDd0ytd1yt/plNd0yt/slL/eKV/dKV/VKV/WKV/SKV/YKZ/fKZ/XKS9/
# data 9ne5Z3YqS+mUT+iUj+mUn9UpPwXyI4zmKMI7OHLEE872c82e87ZXrZXZkc6kncLhgX+kXfFP0Q5J
# data fhFuSatlHdaVTzleo+qmJI2MEJEYL2/Mr+GMbNI4N389K6oJhQoCZfQdp7KkDqv4KX8gcY/wcqtz
# data br42nefp6tdhPdloR3qTHdbLTzkjLQ970XfGR/g6aHvRv42X+RoB/jo+YJxbLeHFVUz5q8O3jinh
# data muu4deOeUz3ZEdMbufkQ6pvjc1xYyuJGOJWY1TmckVWa8iRifC+acMGUHTkOog7ryKfI61dqroVA
# data D8CGboVAsQbSTEi8SLDBtI88yrSNa1/kYCGEEpKn6LBKmf565UwNlzz3yHFQEp79Y3lKX1k0zCrk
# data qaPSLfY7spqE+g4fkOfDH95HoyY2ZVYi0ScmHrd/Pl/bYZ3cGNW0JkPeyr04wNIRFELKLB0BfaDn
# data 6kaut+TZkJxH9KwEXkiI7FOZH0jDoRHPZ2AO2g+S+ugRPX6w6+hxZOgzAbFGJobyLxvxZ3GjxxmC
# data FJM8c/PLR7Q7b9gZnkeWzPlFmR3P/BgoToNPvhgvOPlCxl0jO/kiRMgvdG42rOmetzern7w4DXnd
# data pJH4X5BgDRv5xVyS69Gv7AeaJ/+BRiUc8/cvAeY/n9x09g6NXKeRa2R8BTLvanNubom/CyVuIBlk
# data jm5TW5DLI7qs9FZtlCkCEaJhJuPqDqtn42TSnuQXtcBqfPNkMjmG5BUi87COEOD7/BO/0xj7sZ0w
# data 32qVk4T5X60C82wuMs+2x2Oc4dorCHMt0M4ICXNN6z0aoQgzIYxWg748kUMPbo15EP53WIc3Ep7f
# data 0eDerB812je6OlxurFt75MnlJSef3UjnF0WZBiy+Oun9Rru102Pti740cvoee/9L4Lyt8du1fRvz
# data xy71vVFLBISZCe6ABvC65jMEF7gINRPEzLjucVFmV25C883lXxrtMjqspidHnpxcG/q4t+P8lu3P
# data 0XB7xeZG+yVHnpSu/f65vZdAAZ9hQoUXuaXR/hNccqFRsBbnzzc6LdncaLf9auPN7dx7sPYBMgvi
# data 3j+PhjsoXuMdvJMvBnNvPLcfNneN497idfeznBUnX/C4J5/Vr3TaW7ym29576wasdtnrquhTnLG+
# data uwL5ZKy2rvn6uf3QHoqG8z0VkAvrpYgy9Y7vrfAlOfdSzRvCGtyiTD2T+iiRL+ceMSGMGXPj5D4K
# data RwuX62xZ57hGdv+8wCMaZHnwCf7MfDLmLPLsR/IVPLInOZ3mORIBAt+NJsShtQ+Njn6gVfxsUaTE
# data uShS0g2SCyRXSN2L1koiJT2KJktOPDu+fKbEvnimRFD8BUh5pkRY/GPsTIlDcY7JgTtT0hOgEGCv
# data 4gyJ3dCZkt5Qsw/QBEBza3T1wW3jJTnmdm5fRTevL4xEMIJPvhfh6bDAqXjyAq7nF0YHjnOhY9z3
# data cYL490RfGJ05jsVfGF28eZa5AkHxtoSnnt8lRJnykGvx5EQhlPTx6gGfbl69irct7F383UI36MF9
# data QXfgTi7qVhyZ8IVxYMAXRg+vL+gd4uwnvbY5QEm+SOH5BV0gcoGWQ736wKe31zCglIt6QmmZ+Auj
# data OOwL+ibA4T5DPe33fGEc6QU277F90S1PO5DjtMfDIuwsNzkq0q65KmO1rDtNOEppnotC+lI7h0Se
# data BVL0fHT2nMC+yhMvAvkkPVhMmCe32MMe+KDFHjQfa6NvWlRTr4wlcpdIe9gRH5g59qlp6P3LZFkr
# data VywRcMSIAJv3mE8OqrNFgcskti9C7paw366RoKzc/mfPnDnjHwExjQyhZ5MQso+BHQOwh5lA6R9A
# data TEki5GDhcPkNuY5h4fJnFjlh5rfAzhYj8x4O17wMdsMerkPYXZrnGk6/L0JmKYcwX3UizFJCanLi
# data fE/zRHdpAdCHI8cwXjDH/JMTxzycIzE5oZ5h39MC9D3tJHawcB2EFifhl+E379tbhEJ7i0AwCeTU
# data 4zGPlA786j1+4TSaN4BDE4P4+QqpVYs8ZtMeIsJPLeXSxChaO7DS7WyUGTlOInm0oOonz/5pHdam
# data hjDSk/yWRlWEBz/f2ZLpQBxwtiQJwCaVEebUjt9A+4QWPtiHugawHWJshyaTEpo3rsMqbxBaeMQj
# data esqQEJKntKeJqjUysHNyZPZoxTY1oQF7owUNIvj8ZwO/sMMa04BtVnQDWNggu2LCg1f4c3T/Yi+w
# data /JsaPJKwPxE/5oJl9ZznWHX1MWf7VYN5t7BIAm2GNkxTTw3fYH1e/tpXLGzIIZ1IQ72AKe/TgLw3
# data NNWX4zp/MHU+SeIr7tY/oqsDo8wch4e0E/hdvuIRXR4YQ84n18rsIX88cK1MALAEoBDgQYAOAAsB
# data OipqoXV+wqeyPwDuAPiwHmsg4R8GOnhdfywcry+spriylgjmBMPaimEdxb6UyCziho7r5+t4t8Qi
# data 5gp97QGO4BK+3LvzvQnNp94c8GF7G+bWDxE9okNmdVh3NHhlrZcNEBpiOqxbIM81u3ANMY+pR7So
# data l80Hl5my1PyRG6zms78YeV6/GDnE32QUxTW7Xmlj/fVeE/bgEvMVOWekm+ZsEvZh6P2TzfcToprk
# data rh7gad6PJcw/vuSTItXPsO414HPstXildpg6rL/WPI5cK6unTjYrFzs3184SBI4hj1vcBKHP7nC+
# data MyJHCfkdLUhrqgR/AWuJzOkt92iBWBne764pZq1PHy0RAOWg9QtbsG/jK+5Bb3YK6C35rpE4rwjn
# data 3wWplfSnOaL1PiItxDUfeZOC0R3WqaZfafN6NGqDdd9ZXvPwFd7Qd3sr8p7YtPOsBHb0LtpbxSsc
# data R/qQoYCdewl1MtEQWR3yGO9J0nfcT1p+Bh3908Qvknhivra9Qt7/1uCcRwveWXPDb96GUV3HDruh
# data Jfz/BZSHRj7s/RZjoTqUDCGxj8S1HVqA1wW3jUTP7dLK292T/hUzfNhZmJUi9iBFeOAai9pMlAhg
# data ZaurCmv2VBMRxGuWJwD/Ew5JLfcP6w+zK3HLiNfhPKzDxKaeZ7kj/TUG0NtPTTyyIgmkEycmuebG
# data Nqy3A84+pOuCuU1pYReaUdQGqP2QfhWMfDdYu53tsN42go98+JB2DSmUch9+1f+gtOMF5+zmCDEz
# data ykkjn8RyenkGDa0il0Yl1k1+cZ33A4V5E5u83MSqnjQxnAhx8OmucfZx0WDep4NkZ2lWvo75jCFq
# data EUnAKhiMv1NgK3bWU6M8uBDLuJuQt0UzyoOAfB8TAeOYNNiC3CPvkrAXXApVo7y7a2osDi6/a5D5
# data MvR6736USdjP0UI4Rpj6r5aYHPpHmOpWG6gai8Dllpac3L/BnkgGD7pHmgGfX93G8cYCY2hkofTq
# data Q1dLFjfKVJcutSDOzPD0BiHnwk8Qs81yDfQho5r2x+EZSUCmexhtdTChkbdqkRcBPmP/ZRk7lx5G
# data LM+YM1jmc85wRw5iZH7DaEf+Qgvk2FIsZuVVeuYRXZePYA8+KOmwiowvZfZkiwz3/CfIA0N32A/5
# data l6Oa/viojkIWR569ZwSJeWiHMUygu9c+iWq6vtzR4uoYRs4go0k4MluLjXhlo2FlCVjZ37Sd11Wj
# data xWt4RHrrYWv/w9J/3cOxwgvD1xSq7ehWXtwxuu9WZJmZqAAfYwDPc14KZ/owOM9Diof0mYlAZyA9
# data BroP4CWzEdoGcAkkCdDqIbWGIuQ+BaFV4xDaAx7s7FiEPgGI1wxSN86VxSTvInHxEe1Wwi8tlgGN
# data K7jImzSXxhFgkwEkabxeD2Pg5yPiI7peoiM6rnh3HUekoBCa8dfAjlHEilcdpjKogx2m6+TukdeN
# data yAt5uka6Rlw3cnq6RnLjuJa7YdzmTVzus8aMsLhSy+SZpc3OPUtfzPPKiRNGfhWHvLgLkdd1Y3+v
# data tA9QbWofeYb6fK8IZLft3m/SwX2viFNPT+3WWgXnplB3Eg3dJbW7X98fefafbad0jwVrl21nIbq5
# data 0nby5eF2Fo7Tr7VoyEJyJcmz8Hg3a13pbtN2hJfVovejTPwh1bW588JNgvDqWmL0qLDl4VGmfZO+
# data fs4P6gG6wKN5O2bP49HcmO9qv32+ufeEIbPn7YCa9uaJ9jyaE1NeO2HIL1BOxFylXC8JI2RJG5OO
# data SYW3uUnKGOG4++f7+nLvhLZwn9+3R7+4XiX8N8Y2Uo87NnQQISJPV5qYyFWnfVBqERLEMOKus2+z
# data lpP2nCKa5dNRs3yalr4l0tC3kGv/tA9CLvFAD+YaCFKr+nBg/Dyu+TpH7sPT9DTLXbhawlNYN4y0
# data UE99ne48gnTdN7CW8OR4hrl/0r9YStxFXvGzQ67yPF9QXM8mCp81zzV3X+9U7kkS+YRFgiKzeH7d
# data aV7MAF6YiR8PezbGN6w7zC5PCrgXRFPjnmg9SVfRDIgcCLHMW5G8LynbxCV6Lsk2ZYTOXJxjWhGf
# data YyK4OablYZC8foo3ar0g9pqJo1p/ic9dqI2Ir2in7s1a4givIghWzOXfLl8/pN3lBwwuaDMkXjHY
# data 2q85CoJ8aBTWRZn85xIN/nNcRkY9CI76xiLiLgIpRsqOklGmjEXcA9vg82fa1W+cbIcJojXJOFm2
# data qZt9mAz8hjzXhBy4R4jRUaZPx/ACP5DtgpMi54hGJhlZLYsyvZrLyS+AXuiPc010cK5JYF9Guml5
# data 5TeMyJ9Q3jByTvQf5B4AtiD/hpG3HGY8aBbMQiHFM+ge+wJ2dPf1OOKYRM6GM1Z/8jTlGmlnHmT/
# data rUVkP8XEd3Q0cRzjW+ytUQyvq+K3mVYtBk6XcxVOJj73sizSxOXOlO0yIeDWRXIS9nW/8Furtx3K
# data XcNZRl9yJnPcCH+5h8bYf2UOLXKdLuWYJ0IUOJHgkdG1k6Uv0JcWCZc0fbzS3jfK9K39nVrJWOTB
# data sYiAHsIRySZebremPw3oton+JHYTHS0OcKISecDZJnqOOMABDd1EzxVLvLwWei27IO31wHPQMJIP
# data bWGWE79Pe89hZ9p7TgO6fZhGwIrnSZ9rReRVAy3psA68pu4nIiVg+/9o/wP0hw7jwU4SCYFLcR7Z
# data m1S6SRr+TLsBmGjZdYvEfpLsstTuXrt1Y6PXMl+Z10LoJUcydCzZbl3TOHHk0IUvHtps5OX2Sqnj
# data vcYBArD3kpGTyLJayVB/qLWwURJsotDQVioEJMKswCChWkCGXPWG0pFwVm/WECIrWBusy3zyaBXy
# data jtaMihB4rpa1W6VPkfd0Ld8i4I3yEEH9W1A/QrNJ+oGGN2DDcNmdp+8ZgFrWqIG4xr6B50CSfWEn
# data urTkvBxH9xP1sOf8PGIc4Su+027d1MhN+jh8Jj1MLKCJcQ1ankXOJSYskSFPLi0f3htaKdU9o94j
# data N8g+pnnbJdDrtsZNUv5dUf9QUgyc/P4kT0UECUY81QrrSi0enHk+/DuevlzN+76EJsb3dy0SeVRh
# data XSJELaAHNwMR0j8k8JxC7UhXiFt7g4x2dRTiCExebeG4dHuA3q8Od37gONkXfJ08zq4hT7QGxklv
# data 9EoiArwYuzeMtGvIFbVbS54g7xcaIlhPhQXBWZsUh3x5XujjcrfUEsfh+3DulFo+Rtj2hLJYMGBR
# data 5g5x2gdYpi5kH3JzFT75F7RpmDiH+xMS8W3cQrzjOQxODkOIgJzYO0bi6PRw8+07NBJFut+EuG5a
# data jKc3X9tX1U2FvNbOJkR/UTEQ4fwmnxn+8PYOXEOiiVkBlC/l29/jKmaG377jOo+zt8N6roNTTORz
# data GghhEc0FT3Oig0cW0TzIlXTkQA6fL5QdhDLMxHOaYnJ0ijEhp4s/D+bITNxArpIXhseWmRx7HW+O
# data jhSRNc3y1CW3nfw4xdvC+9xGo1Zo0MgMTYP7YWnaXQ/HOPMgYvXsCbIbzzd355kn8uLMG4gE8wZe
# data clp5WnTdTzExvjptEW0vXuH7B0ABjPzPjioLcrh3v4gWAvZxB3cgofgJMAfApgHGUdwCzBGwiA6O
# data Euo63bhPFLvC6cxBLDFxXfEpraQ5RlIFfH1+G3h1XXThnxckpu0isPVi3/cOSwffzXaKM7swfF1/
# data zvfDPCWnXQcOkXkiwliseQM6nWZIs69bpVqm2jCcf2cJzEdwd93s98ix1MVmlOpy+yxQiDu+ZDN1
# data VGib2USmRzy7lDQT1JJP7GhaW3mxOW9Qw+0vqRLLMu7983a+dneme3qCje1pJlzcakUiNOqBZon7
# data Bend21mz/419RmjoMB7pQnJAa7GedVhzX4FmzDwrfXHbLulZjKcPX4s8oSS0O2jNw2trfQK1WD86
# data rBmvcpIOSe3uPotZ7wO+KqA0lhA9pIhg5Ckicd1v25H3zxrm/PeqFGr+CDXH+nwPNceQpdD+iw7k
# data fYMpn8qUX4Py4T4cpqcH1Hqfz7Q/U5/AOcE22nhmNA7UmedzE/R/DGNpjkAfx5g+hjN9HOzUxxNq
# data ns8D4OdU7Kmkq9Kqu31oe9htw13OagTmR9x5vqc07da9j7lJAbSbWMkz/XLEZnc+AMtE7qrqsHKx
# data HA5EheMd0g3vkFywLHKwaXZuoEGevgO0nHKRpweMPQNm+lhzCJ99fA0aB0/iNMTZXoSCa4bzuPJr
# data IyKQ7wONW1ZVi9wsEd6hRvjyate658RqaEGJNvzfd9utUx+70Q5iIsmP7inuz//ml36TjiXtCe99
# data 143miIF23b0JpQq14b4Od3x8He76QgQiYqIP3i+E/7FYA5Xo26L5bQDn7KhRbqR37aj3/UhslSsa
# data 7MF7LJaBJ6HF7u3WmMfTH7s6tltXPsY8ERDXOSPEw3bBmZST55o3zdsM885thXkvOC/l3uYlHY1Z
# data O0ygQR4S0hlKGTsR1WGtv4YjHjg7tG5M2i8V3j0as36YnRbT3tTaPbjcqfKUxdUO4kMR8pDR68Yf
# data t4znIsVnkSScYNfKuArkNd6zH4kKnS3THGW0ZHy7FT2WeM4hcZx+GuLnOxqck7SCJTo2I1yLLVF+
# data P+YUBzrkzy2KJmG3gUV0ayhTn7K4Ebj2oA7meQFu02Ob9HPcxnUrnOIk5lY54Y/rf0Xtj4gmsT95
# data ZcIntCfMucC59Q6U7Q2XPNPJ8RhroUUO2wJi/hZbqf1dXLZ+GGg7U3KTOm5J4RKKnEiIpYVrZRzF
# data cE/kQRTK6LSD7dbiBrGnHzMbaRs+cyyvxPk7LcDb+bnhtU3JlXdsp2GY0YamBZWEP6dIzM6pwhSt
# data Wsac8cCjmbxVKWz+mCmrJqppQzryGFJ2A+QBPrUB93qO4VARLrqLT9eePu5a8CMLsG7y2jzJUxZ3
# data wrl5L6zY1Ve49v4Wm3xqm96vfC0hATunQ3DSxXWetRmp9cO2aXpTnwybq+2wrmNlwGVk8MkwHqMV
# data Hdbf28Kp13JazNbhMXXmDZvYtKQSS8bZUuBg43oaaePaieF6BsuHB7NO22I68132qjPfcQzfY9/w
# data 7fQO3z+yfO8HvueBPFsrhgPlHMxhQ9PFCludWfS64chng7W84hf65j8+MnK2Bqh+MVb1DA3PaBBy
# data a1+UVDyip5Twm/1Xfk3fHMlv2OgJoy/iNPtntsjGkWI45zHeuVm+sN163GTfLF90UvpM+7WxautG
# data PaolRiG0dSRC/4D0fARCzyBdwu+AL/WKXCsbkJSj6hnhOmW1zCFpplRz/v756NpoadizMVxeKyfA
# data y4zCHGNDrjp+uF7mnTRJ3W791ciDHTzJFCuBfWsivHxj2615puvnH1NLp34TGnOHQFMh+UDCZwiU
# data laRi3s7Md1YTIvu6dutgE7ZsvcU9m1DsM23IVRzduYBlm6QSZIWoBGTiwHbrQJOchGjHpUSNIzli
# data dFV4d01v2i4fv4l4BtbRbFTP4yZBnCSaSXuIi6VPNBREbw1UuVQApU1GaDscj9JDPJd/7+d2q8l4
# data Zp4N/4R/+2dC9BMTU2J7Gq0SXhBkSWDcdmu90Z4sIYnAQjh3vh75c2lPjRs7shn6vmg83WVkHTOy
# data gNRThKiewnMWq1CWSOU8aPabKBL7gW86XkeRtnj2EV0udyGxFtIy0JlpInIY8EAb7MhqFY46Dxrt
# data gM5zFUP+sSFJtUXqeHvzgFUjBA98SD8yBKhORhzvYD6FFkIosAgEagvX5Y4WeXlm9VDNcV/lK9T6
# data quYOVMeIhrlrhMP6a5Bnyyw95eVDaCQ+LlqPLDiPBXY3P3IhoNSq7UX2oIkBomEtgNGaB1TLLCLQ
# data kbxD9STvU0k3mTjxA3vgOyU/yky45pEvYd+LQBtKVGgo6F8Q6F/YWWmPu1elA28vRRDLS71rJ5DJ
# data YN9/NojVODI+aUCDcYxvzuWRDpEnGuwcSvrNIAmPOTRXPCCp3VpnsJNtDL93l3lzFVs620B5/0Kg
# data esT4P1ivvuRPVQNh1ZD3eA0366cLApDrrfaqC2hk4EP3yKimkuUDJq+VIYUXySlfIxORxL52q7tR
# data BLvjevqkZ6EeeATewIH3YTfloyEvZfYNm73x3uzVEqvC0fSfhlCSQ2JO+xsJ5rlKu7WXkQiqkBIa
# data 7ghKi/GPjDOxH8lBtauHIZQM6ckI27kA69O5Z+s+7LD60+CpMmrAU+FIZa2PPdgkEekMZTY/lV9j
# data ix0G0jlJRyB+x5GKLTZQ/tGtwuZ/nBs4KAD21pcGCVhrrEFLWvA7w+3ZOE/QPxuJnLBwuTkn+/2k
# data FohfJOZPs7+OIALEEMOslrVZ7zwVq709+c03luP6H7Z41F1jbHWb9dbT6Jp9dJ5fWM3AShGcKZEn
# data 8vrBONALZNmapnoIOcInw4IIwf0fQMO8PVSToZc0HPevNGAJfNUBY3sppHJzeLZn0m2IayTmiGzM
# data /VHqFDtG8VM3dQmMfmd5LVXK0vKBFgu0XssvUUdY2pan6B0utrYi7+80b/m4cV/6zHX5Nvxsjqit
# data jWpas5xo5ZqPtRJeA9y+NlZ4XaR2sr398yn2nO1yzGVaR2lSIfhNq7wFVkBifi7HHLZbExg6/27L
# data G5kXUM6wd/DTKOwluWWge1XtVjuD2DOUkXvlSyz3fzO9huO5l84EuX8r/5nx+1wRlv11+VKQvYSV
# data fX/gYyWjLSNgtGLGN3FFn/jwGD2A9W+ZU2fj5r1O5fN8pmj4L24tHsj4JptfGlT2LX6fab3+FPdm
# data x0re77Zn0k8xnr4jGK80Bnqc93IffesfNWr8JuMcXaiaHBHCSETT6K2exOa/awxRkZPHwW5Ay/Hb
# data 3jbrLqbX++22Xl1u21bTnpHKNfBSIsa3PYZ4lWBouPYNtjbJ1p7IlMRRfhESZpSDjSWgXbcGboV4
# data oD194J5BZQMr26yxzEgn2/FsB+PZQpwqAu5ROua+ncZ8T6eR9w8aEctteqNYPZDNp8CJ+rpmAMs7
# data yCgWcy9++hnw+BFE5BObBlSyu2u3jetHL0/r1/s0aWeB/1vvjdApSGJIjpDa3kfIDOkspG+HInQM
# data UgmktYBPBGgYAudiSFeH2vY1fqOD3zR8XoVXr83a0hgNc5G032eiUd7t+2C9T0M8agerG00Gs7Ho
# data YTXh/z0TM/m23we4H04kp2NsMRqmN/1hf5ajaIlEQ/EboPGgeRyION0EdvvbrDcbJaB7+Enschrr
# data 3qNsPKI9HjH9Muy737JtY46FaFCbTfjziyQk7rPN+vuT6hpc19KGxzwgtb97BqIXntabOQ9MpvvU
# data 4aj3B+NQYuhp3P9PL5Ngxw/tQQxLtyBkj3d8DxH562RvDyzhT5mZft92n4lu5GYlHpeNW/dm2+Zx
# data lPqeXfmSJ95q0Md0nsWbiCa/pb5h6QVPkPcCLe7pJMsV7w5i3kw7vfyRwpKzal/Lah9b4++yqqEe
# data 0Zq96H1ny0HBSxmWlYQcem7ogTZrIEhqGIn7fgD+9ZQG5zJYfktu27gdO0wJ/USQ3qyMpjypAjvE
# data ay5Yjmtf78Cfc9g2W26/neEAdobfgJZhbi/RRkrBzsnniUjtwawQpy2F2s1SBz7B9ofLrJaYncnW
# data u3iGW97McDBL5zAz3KV5RPM2ovf7nuUqaGZmXNCCaIc+MLdvnkg8pzNzW9aB4/QxlTjPw5zunQxx
# data ul/lay3Y0OQLUXooOY2d4b3HVWpe8/DlmL8/adzK+Oo+G6H2qXw7wzNyG1dfUrER05gZXHuMZ3BQ
# data jtv8+xXmdE845tQWV+P+/OlfqddzucbWwKs1781qfUPh1lWvbHymvNkfi97I4Bjbrjcjgx4sHbfa
# data x/J5/M06TGdLf6ZCIm0x+0GHtTIes2OmgRb8QBeCfRQ/ea0Hd+DMu5nRg9Q3c/608rUmbGjKAknx
# data il7rAvm4hF3Hm4ycZr9pk/BGTgKWg68ZPWi3qjrwCeS4ZgaLn+44ykT2kZWfAiWFiezjK47qCY8d
# data +vVw1rCvYGzCbmewKZLBCM2AxIf0xAuhqZD+ie8PeoIdgmTvabM5+eRGOPdy179Hcirg7Lr6e9Kf
# data RO8HkmjPyzA4uw8IIVERsZcIBl/zuD9NuBLFnzfLNzhCSSPEf/1JvyzCvx9NOJ4HKnjLAK7s/vm6
# data GDug/DHLDDXcyP7kWang/o5i5DVz9k7le3BC5jLPmQn/2+ePxghk188PjTk5y2PWyRg/mRvNjf3X
# data +biY5ZIdhy2ziIA/2Gf6uSPOPUuZ57GnJYKf7wr647rXUQEeoMEaUdUif55Duhauln0i7A+0vQ3P
# data GZpbPtQq/ETYD2h5DSGqxghcp826sQHrXbncUYl8kfm43DjFjcRzQ+/bketkxy08h7k0b3c1ROF8
# data LRHsHcgf1aR1PBhYJ4FagsdbpE/vOipPNiBhKMltEKI261zoT6dVWzguwru/RZy2cPmOSq7nall0
# data vzbrugaxylEZKetJE+NFvre1H5JoxDKNY/GSgbdjRD7xmnbfRXdKyLnljkU+JLb30Q34fca3LKfD
# data G76OGMjMos06tAHPaWDxJ0JR/nsK5COoxbc7hAr89hpHHGg4qUW+EvOx7HORPxidA52bc724zefj
# data ByThWU7YeJrRaCcFpqsicMlqmVsSeBiTQ/51FaaWv6F2WLUvsYx+lWP6qU70f77kDsQ36BwUaHi4
# data llcgKLAv6FmQ+cd75F7qIT1cLiNLKMeDMJLgIFXMvJFss94wYb+yQy5UYv5+lkNEL5z84maGkyIH
# data czpuD1vvM1OWajf7FnMPM36hfAeLezJ4vrzzrIq0bzEHRQ7by16TfT7yXqeRsy0l0HKNdj2LjQEs
# data Q7uWxfwBS9FmsZgvYIna1++EjTSXxD3FaLGEkXm3XKDgKVLZ0t4MPxXZKeyoM5jnKCezk1l8MoMf
# data zl7I4lIG358dz+JjTTY59lT8WjefpYlN+M1tSmUMi3ubQGJASai8SyLfD7QhkYkUluFU7XhVERk0
# data NQik5xT/Ax2SP4/yj+RRhFcApNUU5jdYY688yeQitYTXD7RrlUDxAdvvKyPyJrXhLNYE2EStlMUa
# data jTa+7BVbYSy8UjzFD7So6gfau6p/JKzaChivCsad+RuUvy0zU7aca9X3DB0NR+be2bZVdmI0D8rz
# data oWY+rPiYH2j3/DkU8uIpCC+BAnl9C3x/TUlWDUD58wlUUuOMYv/qg7aLEJJDWgFJBvbM7V8Eah+E
# data 0JeQrkH6YiBCQ78l0MeQd4IUBPjxbwj0EODT9yDuArtXDHkFpB2QNrMpC1IqpIWQ5kFqgLp/QlJB
# data OgOpFJJQeZTkKYD/5bmRggIHRsth1j27FSCvHZ4/GLt7bY7kH1kr81Rsilwr81J0V3oUf2XZwS2W
# data oucn5D2UhG/o8zj5p5HOzU9iexThiG4tSHeqCa9IqPljeRbEYlCWWEXiiOwXY/lp5+ZDi/jFOOa8
# data bCFcIBa1IC6caTKqa38xVpxGCr7Fm9tmfWxMiJwZjt9a46c19vcXMVFru/Vlh0AtsBACGHk0v3nL
# data bLegC9KfHuD3KqHPRfL5zGjPFgcxo8UwN1J6KC9ICXNP+T3jscKZTKwbQqph5CwL4jg030ivrr1n
# data PF6I9vKL26xVRjISeUaGpzcION3v2xWFMLFMrBrPDs+NDyOfgUiM08pH4WDFmgwOzVvmEqMdLG4O
# data 31Gvd+lPcLoIinRSRJKgJ/lv9AF0Ya3epinDI4+SWNrYft3WEV6p+t/om/9AvsKH9s3+aXAmbBGp
# data 8NgCiFHmaD2LsF0sNtiRJTUHL3hlbb/gVYRt6F5D7AVcq7ldcsH+xa1E/IRjTovrhUER3oyOrzPU
# data qX4zVvj3/PCQdGUDh+h97zdjuetOyCO+y71P+i9oQJx+pCuJfDj35kgXNEiR5IU6oEiaBlHroPvd
# data lfbNWz52CybGdVdwKaynaKY9o7e7IfV2R2j1AIS4f3V0xEC+6isCNQL+KUBef4SIob/RVf59FL/R
# data F/37KvoonYoJ375KfBOktvY3upopucKUKKQ2+jf3nZV9ihXSbsq+xYrQ2vv2oAd8hT1oRm/47JUx
# data AD4LMtxZPzA8G++8YdleWdjqD8l+RK/rZ9vZdgZshd2z3ZWgaYkcRVSTaPkApTf5iI4dRih6K9fI
# data QMeUbdbLhkf0tH7ejFb9CPHNFu0jWsb08cr6+9Mk9SN6PIvhU/8jWsximqf5qke0N9tS1Y4tV3Ll
# data I9qt32oZXoGydmwBH8j/CfG1gG3zGdMfYrEqpr8mNxtW9tQN+nvstlr2CFoYWOphhvoAqD8D9Q5L
# data 3ctQNUD9F1BvsdQ8hnodqNeAeoWlrmOoF4F6AahVLDWdoR4HahlQS1jqQoZaCNRDQC1gqTEMNQ+o
# data e4G6iaVOY6jrgJoL1CyWSjJzSmGxfzB1EqDOCqgTy1IDGeosoC4G6jSW6s1QJwF1PlBlLHUgQw0B
# data 6iygBrLUHgx1OFAjgOrNUgUM1R2o/wCqG0t91RgCHLmy2As47X6MzwVutnX7hXlKv7MC1qGvbd1K
# data mPtZmyAyPJf4iK4/daJZkmGncFe2yDiKGeQAJdYjrD9IYVfIV76yFj8VMXFVjXygMgxGutjXrpB5
# data gs/0E1vBY0ovZbsx0UDBRjdlLwXIlq21j6n1IYy/iaXsYCgyaNf9EG5JZ6/7EyTa18b//kasQbEs
# data tqsRSzuaxfIa8fynwDyu6UGSLHUd00LCYiuZFoEstqwxFsuxr00WUYws7IEXd+gjC8sQ6uHdg+tG
# data M/04sS1nMP0gFpvMjEz3WS3LhpGb+tioEqaOgcVCmDp1UCcV6jxgqSOZXjUsNpRpcZPFREyLK9Di
# data I2hR3cfGpeYVls/Fc4/ocigZQrkr5RNe7+4ZJKHwJvHa4JX5sfERvYNt9QfTqujcOpVX1hLoNYsd
# data o+mJGLAUFtM/mYT1tY9NE75l2vSqXK8DbWVr/PqE0VKo8QRrKUv9jqGOB+qfQA1hqdcZ6nCg/oa1
# data lKVeZKgioN4CqjtLPcNQXYH6BVCdWOphhsoD6mdARSy1gKE29V4tOwtUc2929RmqAaglQK1nqZ8y
# data 1DtA3QfUn1lqOkO9BdRtQL3JUpMY6hWgbgBqNUuNYahVQM0EajlLncFQS4CaDNSDLJVkqAVAxVYv
# data n6WOf4LXeBOLBT7Ba7yOxUYyLdKgRTi0SGGpnkydBBZzZ+pEQ50AqDOLpboy1ClA9QbqpN62df6i
# data dTBg43vb9hK+n5gG9lzM4qtabdFeL4WDcjuM4M7Sb7fild5WDivAUhYwlOzyh0Z7/zAThz/bJOR/
# data qHkbf4ep3uYHZOGdXSwH+faytT7DtF5Qjn1UD7A211n64dZoFRo+sWk2jFTF3PRttyYxd16nlGP7
# data MLHp2bnuh85Mnvoi1gu/FRHU9iT7FBeznvH6s/Py45HgJ4txPKQIPV7bXcm19OKfrCO88OomsKMs
# data YUb3Ku+p/AnmOI2lBjJUNxhZxlJ8GYoLUAJZiidDsSt/OzcvdS/ga0PTq7O7qb/P+BkjjY43Z6VX
# data 1qmPkTfFUAcUYmq/JIjTWnCP6ZWY6v6G2tjiHbahaVGlhunzaac+hj/G0phbeZ8C6wfr1Kc4OTI5
# data 4ie3vsV2hQsgUiuS4rnXRyhCV8sGs/Nvt37T4lZTF2Gbw/UWg/p3Nn+5pVr9gM1fbMlT32PzFS3R
# data 6jtsvqzFW/0rmz/WglT9gvrDjMO0+OQxodOJS/G3Ff+EwR7Rg0sxpUU2ncTc32qQ1wRCZOZ14asI
# data m5beaDCrkBe/0IN0UbRb01twTLApuzfgsE4tG0mMr8t2Ud5Xo5ETmyLO4lP4hqbwsyS5+4/3gIPf
# data NNVMnLN4I0mGkXA+cdjyp7vKi9G4j7Mxjvngv5FsaEuJ+u8rEAJz/bv0R7W4MN/4mpQ9IgiNROZ5
# data 2dXMiW/OxssAJzbZne1dhM/+77eJ1Xwm59mG6/tu/IicSSJPfrM8EY/ssjfyD3MEB6U956O0kvYO
# data 1xgn9JsbQj/2g/PKdQJJAY6DFAiJriWQGNJiyC+EtADSsWsEmglwPEAZwBdXCRQEsBrgcICTAaZ6
# data I/TqCoHsAT8JkIb+pwE0AuQAvAdwBqSKGgKpAaYBPANwLEAl/mMXAHcA/OYygeQANwFcDnAxJG/I
# data T+uL0GFI2y7BmMDfr8CLCvAzkEohuasJVABwJ6QtkI5XA68QAsdBfi6kmZD6YxrACZC+/BxiYijv
# data BskeUgzgFb0ROgHp1QXouxfUh/xnnxHoUyjfBDAV4FyAsQC9AU4H+AL4kQKsBhgAcCPAwQBll2z9
# data OwC0A3jrIoGs0F8xQAPAaQDvAhwI8DuAdTBmDcBjAMtZPg5DmgL4boB5+I+CQH41wG/OQ58g73qQ
# data 9dGeCPmrCDQP4EcgwxaQ1Y/A+4NKkBlAGaTxkBZ1R8gL0mJIm6Hue5DWQMqClAEpE9IiV4Sm40SK
# data yFfWsSa8w49VEF4ZehelfxC2ejsrHtLjS4r0FuY5EMSCJi4pYXbE9dO2HXHltPeEXnWY8jlLuXA6
# data jHSss2nsOZZWWjGT/AhOW+Plj5ieBileWTmmQUqBamBxf7Wt7oHTA1VuxT3DJjbtPc1jYrIT8gN0
# data ld8gBY627stvR/RmeKgz4jtibrVY03+M4DP2YS+NvKdov2ex7YCFa//FYpsA+4f2GxZbD1iw9gaL
# data rQRMrP2CxVLpaTW1bD6ZFtVcZfPxtFldw+bn0dfVajb/MZ2v/pzNT6dj1ZfYfCQtVl9guG23hsMI
# data GzT9ggYx0eZ2+WXGamyTk6q/WwM/GlQw6DdjlX9BhM2WKkJ7KatrHYJ6qgRKrnrEhJKp/EL8Pcp2
# data 6wBarBqs8mPe1PamkdprAvZnztotkfh81le5toHL5d/fx9pOMfQ8d0KPIjgjx+MzMqcV3/lygxVf
# data aAx9dovTQ7l5WugzDceliAjIntZD0WG9XQ3jO9zU2dbl+7IcOKcXhm9o+qZs49TeRZ/KxGB5dIz/
# data uFrGL8LY7wz2WRm2Q7DKJY5UALPa9tRD2rXEl1rBSKbNeq0jRJ3B5quZ5/sZlS5BaRQeSa75SNXZ
# data HrZZT3XgXldU9puQzjxB6qfpcchhhPOLpOiyWochwn1lzdsSMadlzYJ4OL2XCBRCZXG4k9a+EPoZ
# data 4fwsZR5+toufgfyjaXvlPLKO+oV2m4B8pzzkN+9Ia7MqWrJJiepE8x3Ie+Gbh0JGq4S/0MivuIKv
# data +IXm+dlBxDoqi/C1Y8/Gv9ACP1ziBCXza2x6mivvrxyg7mc7bWSPrzzRfCNtDEhlc0fZi6wwWxTy
# data pxyfh/+Q287DdXJ/1g/JmdPwfbkXOWryGllGHX5CdY0awTwheGVdbOApOWS+GvnO1vZnxros78fA
# data z+TuKs8s5AO6lO052ZdcI5tdh+k75LjeFS2updYSXg0Uqq39mWCeDaicYc9DSnVBaAmkRZAWQPon
# data pHmQPoLUA1I4/tsIkMZACnCx/bBcazeEFE42+7UN0jdlBNoFfTkC/V9CsKFQlgPpqAPYeHL8WSyD
# data fqTTXgdFm5XAcgh1UDoVC7PQsPGaUzDTEg8xObjylfWmAa9suqbz89Qlmr9HNPEMrnwTjbRa65/i
# data u8gHGFvSav39qasKR2lRTFSgmIzrrZENSIr1CAEt328IIJHHX3WE5wXqfVV/9Q5GWteoGPDW8aqt
# data zDq0Wq88naTyInOBMxW1BfT9JfP5gtoMn8+pzUyb49Q40pfCu8Gb2gifQ5hPTwqN2tA0oZKZ86p+
# data ZAiJ55zbDnOWOih7ZOEn5OPILOh5E7WPLhF7qVZO5ltKuGtkFVRvOm+8lypj8glLHv42M5XOPEVr
# data tWqeHqeis770WaZF5qforPdibU+aMwr5LIEZHlrgp4ocWBgjAr3ZKBeCdREUIq+wWT3/dpNlmCp2
# data MpbxGtCiPgYxyCG/A0tjZwfOpzP51A4cy3bX7qPdJygv8F+4T8f7otW69ynh9TXslM66DpIVwU5Z
# data jZ4VTMO7CGqmR5AIdml5+wmLN9eNmbW8zUEpUEtBKtJJEeQPRiIjS4b2PzTyvVqtrk/tlUSAvQI/
# data FcTfKXcLel8vKCQCpLPiyF51hIVwkvgQGi+fjVq3rP4kEeBqu6PjbdUyM3MUecPMvGlNf5DoxKa1
# data lbjFkWH12hVUP3IFhaP3f1Ti3TWxaWxlP6UXrKuDAsvyx0ZsZ0ZUilht+aZRpBqkcmCi+gUVv9Ci
# data iY7FyNet1pPsSbrh9df3AD3eJ0BoAOj1HkgZkEIBnwPwJMASSMWQJgIeLrTBMZAGOiL0FOiPIF2w
# data R2grwAyAI2FPLLJD6AmkOfa2d11oCH6TlFvlqHhE3wj8wcgnopqQK/4OpPMLNy53b+mzB5k8hQc5
# data JLbNerXNnhSohiaR6hCy1fppIyHC9s2eeb/GU0aZO/xLn93KLG1uibdXABZgX3TDiOxE5InYUCPH
# data 65U1sb006bC07i6+E/KQubnwyvpJO5xAAtfKnBU/GwlFZDj/Nr7/7kZzxet9B2jtlcCFwL54Ji0Y
# data P4PmDS99caF79zCJOSgbzmaBgmL8vfyforNk/WAvjn6KuQpsdBJdoMAeeoz3LG2mF5Y+u5LmFwt7
# data s9F2k6fNugU84W0NjjTeA34iw2/ddmPukdzUOoMPwVy1WuknhWqeUkSWNrfGtVk7XuLaduzdi4vs
# data 3YsqZgalFMXcf4ERnoSodGz+DvMu+qFcRAL/dq+shjY8ktz8M56Z6BOwlv+Wn3x2a61NBnfxW+XS
# data mTD3+7ZbLeJ5vk5aKF/5KzNi7W1/GHGeTw2MeCG2mooGbmrxm2y5Jrzhdj9aAPUpzVqwukfkE0eg
# data 5wflNyJONtOxmJOCJ3Vq8LaCk83Xk6NJQSufFjYIiDbr9A7cjqsigvDcCttsc7vBzu06M7cLMJLA
# data QnC/h5qvrFvaTjab44WKCubtBXCXtVbmpLgD7Rz2KqT827Z7q3jdGN7Tbd+Y/Dfzjcn1+HZugCL2
# data Jn5fAytz8tm6tH4g5x6NwiKJpwQ4qAEf+5cG52a03YHxHCCCuH+7P7Myv2mdICYQFuI7/61WnyfT
# data TEIHL+3EER4PYGZCmFm8BPaYsJX/ktsghLn91e6g7EkLxT1hdjg6wzN8n52hip3hOeBHS5bGHmZu
# data 2nwHerGJNjH5NusGOpPNraEJqiecRHMrvlYvZ21i/WNvdSqb//1xrCoxUlCcMum1FjY9wVpofuws
# data StOXAWc8haNyGEkouEqk4BViC9RuHfSSR0arP1TNn5QFfYifZJNuKi7jnQvlaDBur3mMht+qRSJC
# data 9KF+EuCznmwkE+qKyQV1M8gIUgKUW48FtINknQfOz3iCz4lLNMhCCNd54PqTQP/iNdtoJOGl8YsL
# data 8bfOwbJIybCsvSTyjcE1HYtoJEI+H2j4RdOghfxxtdoObNEM7biI1TLcx8rHaWquEnvFKE00OUDF
# data VWKLJ9MGRuCZJz2edsFROQNsK7owjOQVRkIMeIHmkWjkYY2dBX+rA49ZqEHD92sdGJ7aH9sBlwc0
# data JQ1CBxxnOWgcLB0B+O6Vs88ejYPPbs2F5toNu+7iGH5dZUYW7gX51oFdxd/U/oJ8SPcqOY6f71S1
# data ykoou6Jyilt0mSprNifdpJDvXxpXkGY59V0VnPPw3waCcOEYQD6kdrB1mZAGQSLB9kXY2aAI0gxI
# data Rfg3lwnb38TD332Qk07k8aq+pOCcN/bbrb0uxCI8Y0/SjgyFmXSDnB+Jy9LaUkgxUOgGDwbv1YY/
# data 17fibwC8ssa1jWGowrbB2EZmE6L7lANJkFxRq/W3K63Wfldsf6MI/32ipMzMtIyxo0ahBcmZ6XGZ
# data iWhFesr8lOSMTIT/Wtd8wNCCuPglK9KY7MK4lBSMMsiQjFFDMoZkoITVI+Li4keg5IT5+E+SDUlJ
# data SUCZyZkpiShuRWZSajpKWAE945/eTkuJW800TU7MGLF0RQb+AeylaQEwZjKKW5W4NHF+cgJKSMyI
# data R8uS45csw7+uvTI5ITEVMzcfczc/Dv+hYMR8zl+amBmHdJtqqbMn9Ps211/eDisfD5UWpaavRnHp
# data mXgSGanLFiGqeBPKyMRU5nMEVMLt9Od2sM0RJENVKUpJXpmIdFfUugIVqr9yUXdiN9LvK9KdO4ni
# data U1cmpiN93m698jyqv1yu23oK4R+qPLYZaChhMTLkHcZFugNluFuq4JLxyAVkUJ801J4BQYle/48M
# data V2ugpF6dj6jLlWxOt+00dbAEUeePGyrPId1VleHUFkTV7NZtxn8wHPen35OrrylGut3HjaW7kGG7
# data Sr8/FxkqL2JGZZMRlXdJV3oWWD6u33QE6c/X6DflIZ26VnfwMvAFIx3DnRiunjRcvQrzk0MOGWrz
# data ddvKkC77hOHyWWT4fI/+3AmkLz+mqz2LmdQfugazOMgMfuCE8chpDPCokGXAgau6nQeAoyrMsz4v
# data n2G9UmEokzPSrDyEqENHdVt3IurEYYwZTtTqq6tRffVWnRKY2LVFt/s8ok7t0RdVIH12vvFaEcih
# data jNp6GmZeqD9YjurVJfqcSqSv2mM8cBHpdx0zFp1Gui17Mai/dhIIIIEDhsqdCP8EBayRLn+nYc8B
# data WAxqax67HjiXnrg0OQvGPU/lnGJ5YtVFV7FDv+8irqPLrdTtLgDCIfz/5xexNA0XD1EK6DVPWX/1
# data IKiQbtcRXWkVLM8+WDZdxXGoXajfr166ks0w/TA5KNdfhmXddYShQTtYJv2BEv3OI2hhSlw8ik/A
# data BcazhVDTcLGMbYaGjAwRZ7z+K8qwpcYOyRDi3STUb9sPNYUYzRAuXJGSAtAB4T8quCJjfnxqQiJi
# data fkHetoWYzcvupmULU1Ho7FmT5odHT4uYES5zQJ6gx8kLV8+PT0qMX+KJOmPoo/AZEeSc+WGTwsMi
# data HZAsavaciKnzQ6fMmj8rYtaU8Jnow9Q1ySkpcaOCRopF3h8nL0tIXZUhmjpL5CceKR4nAsLowHGi
# data rNGBw0ShaWkpiR8nLohMzhwVFBA8MmC0yDty0qwPpwwXpSQvSRR9AMOlDhOFJaWnLk0c5RfgN1KM
# data /4lmxi2MS09mm6CEpDVZaEVG3KLEsXj3ZCQvWrZuBf4jiHjK69Li0jMSR2QkxqXHJ7FIAliE5JR1
# data zGxGgGERjRwJsecbFOEe0Ahok5gAIDMDPlbEofglCWl+SYFzIzNmS0PEoz5cuHJVwOjoiEUz/IN8
# data P54emhKeHDx1yoLU5XNmRU1bsWYpuXjysvTVWWMmffSBLG5mZlgiGpIwHOHfD1s3ZrR4nX9QUOA6
# data /JuukAPUL2CM/zox/APxBPgjGYy1KMl/7tKM6exYH+Gx/GYEBo34eDYeK2vqlFWvx4q0jRU8ZtKC
# data D+JtY72ZP+o8f9R5/uziswg0GLEwPTED6qSvWJYIxg/kYbPd6C/5Nkjb0Zdn0Zc1kNsBCTbs+UuG
# data M4ex/aivPoi3rq6mVH9IZTitwpYH73MMoAZYBGbzAwDMeETB2gdMBIwhMmaCIew/jXO4Y7AZGFzN
# data Y/bFviKqbDtakrkS7wn9Z3nYcBqLdhqqcpBuZy4Ddhca5UfAPJQAsG3X3WxOv/mYvuAauItFSZnx
# data qemJKAP/IcoEFJBA7aqkavahkNcZG8Cd11/dBYDaWIGMuTttCNiOrfU1+5m+C47p9uTjXP3lHYac
# data owxtdymVzxgK/Y5c8A9IV3Vct3m7MXcH/I/0BWrqyn4GfF6GjOcKIIfikqnaGjy/uGT8azRMBncQ
# data l6zLzwNziWzU+ivFbE5/ECb6+VFAMNApD2NgqL2IbE4CV8R2pWwjrmijGbZtZGlUpRxc1LL4xPRM
# data RCkv6rfvRMYT5xhQWokBmEMQOwaG3MtIX72ZcXHVufWXLwM/GNFtLgN38Xfk+CkWx78FtXsveDU2
# data Z1TWoBXL0lJWLFoEwo6LT12RkQnO3PB5JebfcPSA7vhFDIwl5xinmgQVEpmcyJbVFxUzUy8qxtMx
# data fF6mU4ONLzwBBHZy1K4qYOH1/HZf05VAhbw9+Cepzu3QbwXrffy04VI+NsylVcwSllZRBUcwf9mV
# data SHfiKkumaq4Ytl7GLkYv34+M5VdY409lX9Jd2Yj0Odv0G4GRjeXU/j3Astyw+QTo12f6Q3Jcmdp3
# data EJp+ps+H5cjP15+6Ct61yKjcB44IdB/0u/Ai452KDxhr9kBEsEe3Yz+4paO4az/8y94HPkP4l1Js
# data Of83lONsDuRrVG7BwHBtD/ITi+urz6Ag5jOA+fRnPmE9cDVD7WH93nOgytsN8s2GnaUGuRzp9u7Q
# data qS9Q56/BpsQCwj+IWr2f2gf+Xrm9vga0qfqk4eIp7PapCqhxabuhchMIT6XPBhnmbcGi1Fdd1F/a
# data y8QJJ67oj51Etp/iNCo/w5njIIKDZbrsz3Qnco3ZuYaKKhBqrTF3V31NkQEzV7UbONKdy8fxCbhk
# data 2EL5GGBXf+4AxDEw9hEoNpzahAwVlxmTcWgXVQRRwIlcnbqG2TIXYIeWXNQfhc1WWQNOGIKZEqoG
# data Nr36om4z1MS/KrUD1tewEeS7bSPYHAgzKnU7YZtWn6NObcfKg/eDPmezbh9ET8evGM5DeFexFUQH
# data 0/yc2lqE9BcPMIqzPVe/7xieez1EPjrlNaqgpl59EuzYaTBGsBaVhr1FbCzATG4HM0fd5gIG27LN
# data RrxoA2cZsP0AorZXYBnoSyv0hzGWT22vRsaD1SAbHNyANAyn9uIcVXuFiXa27mHo13ZTVw9Ql8+g
# data N7/EhMMiHNBQRdcgB5zk6iqg/vEz1OnLSHewisqHLZN7htr0GSzn5/qL27Hg62tKcQQEGxoMV4Ht
# data h1Rh3Q5hOlWcq6vGc9mi26IE9aw27FHWX65A+Gfbj+eCdl2gruHAsMRYClZdqdYrwGJcOq4rzUb4
# data 58/y1DqwthWgeKcv647sMlQchf1yBDNDXdsFgoAZQh9n9Xl78dLrcJhVdNV4pgyUErg+ZTygxj9I
# data V3EWTFMhcArLfkFXBrGy4owuH5rk76Ku1SLd2ZO6MljU89d0O0Gmx6upvM+wfYAlhJqbIHBjVvMa
# data WKH/j703D2vy6vqF952JhEFwRqA0DGoUh6g4a40h3DKo2GqttbaGSYMiIKBF1Mc4a20VxSqKVdpq
# data a60DOLRiVez4tH20TbQDFa3UCgmExOCUOADfb98JNs3b93zX+8f3nes6J7v9Za09D2vvtdfaSQtM
# data 3LKzdJHr1h6+dfozbJU3DCch0OLjhiKcpbWnccSJoeIEFdoemIKfvEHNdWPFxxw5toYSw4cfGCHQ
# data +pJ11Gw3vlHRcLaYmvIwwjnbXrux/ugpQvUyiOMW4wz7DRX1m87Wb3wL2st46j2s/yH696VK91KF
# data 5zh3hsOH6R+PPbKRs6Z37Kkrr4A2IsY319AzULoJw8WtA0NyyyfYaobt5YT+iUxsvIZd0AWfcnY2
# data zF8Yw/VnP6aXUP3hd+vWroaWnUsvV2o9z8/JziHz6AdmWX/ygGHzmrrTG8iS7OS87JQMkgIbc34O
# data /X9Np8DGyVhEz35dFa6Xqo85x2P7HuOePXTotIO6rW/QowhtgLlh3bfQo1V/+qP63TuoH0DdgVun
# data N+GgGd+EujryAcxyJBTXnzhIDOtXG9esonYsOGJYfQTqE+M+btiwDpqohPOvMAu4JMbTHxlWVdJN
# data 2/AR9sTaPdSNgfRwYWAcK43vvom7eCuVBMx95zpzbsK6Ui7G/ck7AhYCMRzYQbOg6qD6HAqvPamk
# data rK6iAoWx2BuNmzdCqvQiwITowcROhikO3b6/bn05tAuUDzTpjvo9G8AZqyrhcLxZt7Yc+qChdC21
# data QOr2H617q9iwuRTnRNuwejNksbV+DzbFGxV1VTuh+k/UrYWQj7xvXH2uYf0W4vhDoQT6s341rqMD
# data 2+FUEcffjiX1b2wDB8PpA0rqVh2uP3GI1H9aQWPzkgsLibH4Hc7UOb264fjK+h3HIMRF6XnQ7jvq
# data 3n63bvNaktsrhaRk5+UlE2PRQRgftEx62gJSV/JZXTGciQOfGDe8SXKTc4gmI0eDrTE3OYPKhKqm
# data hnfPUS8XShb+JDFuPI900vDR4XrtO3Xbj1FVZ6A35eZN9C8v78fADn+Ik43NsINadOlZc+FTaEh+
# data 8pJMePPJaelw7efRGz8LI5DmadLTc5OzSArMy2zpAhiiMEUy06ivT5Izk7Okrydnzofz/Hp6Xn5m
# data xhxqBmTNz8iSwmSdTxZkpGqS0zOl87Bj4atTZQ5J0t2Bw0gPKL1S3l9LcNXcOl+Gy/cE5EMainEx
# data Qf9uwWGDPj2y0aE364pKuZtl88a6DbuJ44/wcZdayZH6NVVUo906+wn1JA2HdkKFwMg6gu1GHX+H
# data +YcSp+gJxEE0HN+GEVADmG4vquSPbqpbdxiXHl23hjIYOdqVhk1noWFP1pdBzMdKub+XWUxVieH4
# data AdIA73vtBlwGJDcbrpXjz1eRlPQl2VlpxHDoA27dT26H+02tBmNFJVWdUNfcsD99CzrhUN0JXLQ7
# data S299Vk4tNbrJ3tkGpV6/c23dGYx/R7nx/f10Y9+qehfN15W+R1z/2By9Beje3g+nuXQvNuat05X0
# data DGBKGPQm7CDnEwOp12rrd35IRsihiclI7rP+9DFqLlK9VrWOcH+S+336qFF3roIS44frqJKE7m14
# data r4Q7tVu2UWLYuL6u/Hw7t/8k5bLhjUKknKrhPAruOJw+RjVRwwe7wJGnf2aMXkFQMXVbNnFX0/lP
# data 697aTIzlR+q2bWk4s4+ze7bg3jhaSQ88JEr/uNjaD+sOnqRix4zqNu0Hd5BefofXEtwQWB7DgQNc
# data s6XnYDAR+leMN54wvnGCE/Ku83VnYWJuew/WPd1phiPchV+/pYhL2P+hkzMcLuUWmnMI6BsCfa7B
# data IebIugP0uMML4Z5MthypO7/TsHUvJL4Wh8p4FMt/9OO6k5sbDuFyKVpXv+8A5kUfRQwflmADQgtu
# data 4xTl2m30iNYd+wT/ci8oh6FnzxznTIqt6w3HjnL31OrNnIlSeZZOnw61ZB/+5QzKLYewJY27ILy3
# data yxtwjGjFTduNRe/UvbXHab8g7VblDvxLjLs+Rgvcdb/xPN0OWHLDcZybT+veLCPGrR8b38B1vJru
# data Tex+45EPGt7m+qN/we00Ncd21L9xgBs30ta/zRl/GM2x0oaPTlJdhmscBjZdQmwD9MQp4D07DRtx
# data TDbTP/5VuarhNJRx0WH6t8WPnTSWv4d/b53DEX9zR91WbT01o6FnS2HbvUX1eMP69caSrcYt60n9
# data WxvrTxxoOAGlcPoN7BZuFCsP1J35lOOO7Kw/9ha3x04cwAzoJCgp3kC1JMZo/PSEsXQXZwSWb8f4
# data cFnVbdlKHH9TmNp4DWu31RXBXt6/hx4zaptqETt/CA4ktWvqT35GnaC6ogr6GlT/9kmagCNnOLqz
# data btdBp/vofFajj2/Go8fbPY7da9o57oHMGXGQevg6MI/oLUkdmzcq6t+pohYSTImGD3ZQjiPry0Do
# data 7HC6nRxM43Zu41uI0FPb8O556LmDxreKaP3VB4nxw/exytTmBYdL+da5PdR3dnKGozD336aabuMG
# data ans4444IfQGFGI9+AjdtH1aP6jLqQqTMXUAdFjqsodznEO5zMPc5iPs0ruQ8X7gtDieymHp09BZ/
# data 622UxmAatu0jAxwPXouz0wakZi9oj9LHrYxUR0rKkvz01LSsAalZZEBeVl5e2nxHeuE8LrW9yFz6
# data qOSI5tDqOQ4+eUH6gsUci8sF9xnn0EMbHDvCOfS7jjZod0MaXPKeTcZDe12SP6qgEcfDLFeg/U3E
# data kXzKWfrpAwn38si9zjo5Zz3HgwnXMPeK6uTax8A9oHBPgtzjqpNz5jreVZycs5x80OAh0UOHDR8x
# data crwyRhXLEsJ0IGT/0bYV7X8TKsD5t2Do34Qizr8PxXP+vQmaT//o1L+CWr9nVUlkaTj9Ix7ho8LT
# data 0lPC+4Vn5znYjOQsxOgrPOKpubA9+udnZ2fiws7I6p+SnJeO3MXpuXkZ2VkoMHw4ovQtKgPCyl+U
# data SyslL0gbFh2+3POX8TzBEzzBEzzBEzzBEzzBEzzBEzzBEzzBEzzBEzzBEzzBEzzBEzzBEzzBEzzB
# data EzzBEzzBEzzBEzzBEzzBEzzBEzzBEzzBEzzBEzzBEzzBEzzBEzzBEzzBEzzBEzzBEzzBEzzBEzzB
# data EzzBEzzBEzzBEzzBEzzBEzzBEzzBEzzBEzzBEzzBEzzBEzzBEzzBEzzBEzzBEzzBEzzBEzzBEzzB
# data EzzBEzzBEzzBEzzBEzzBEzzBEzzBEzzBEzzBEzzBEzzBEzzBEzzhf1eoeJkhp4BK4CxQBXwJjHuR
# data If8G/QGoBjSI3wRtAH4HbwW1AXXgW0GFMxniC3QGngHuIr03KA3fTGPIAPCXQH8ChoIfA8QACcDz
# data wAxgNpAB5AGFwBpgE7AdeAf4EKgAPgO+Bn4EfgP+BBoBG9AKCF/BWICuQCgQ+YpjHJNmMWQm0B/x
# data 4cB4IA5IAqYDamAekA/8C1gHvAVsB0qB94CPAB1QDpwDvgeuArcAC2AHGPQhBvyBboAUiAIGAyMB
# data BTABmAYkA1nAv4BNwNuzHGPdA/o+cAQ4CXwGfAF8B+iAX4HfgTqgCbgLPAKYV9E34A90B8KAPsAQ
# data YBQwHogDJgPTgJlAMrBnOkMeQjYdX3TISYO0RcAqYAuwA3gH2A98DBx/1THOFahXCf4C8D1wFWgE
# data bEB4hqMM8xrGBCxE2QLAH3wPIALo+9pf5WYhLxWYBwxC+ghgHMC6lHkReZMQnwa8AmiAbGAxsNyl
# data 3GSUW4P4JmAbsAsoAz4EjrqUm4Byp5zxKtBvgEuvOfIUyPsJfA1wE2gArIANaAW0c7HXZmOvzf6r
# data vZGo0xnxZ4DewABg6GxH3mDkjQMfD0wBXgJeA9KBTCDPWS4K5QrBrwQ2ANuAXUCZSz+RKPMh4hXA
# data aaAK+Aa4BPwE/OFs6xmUM4G/AzwB+GqGeANd1I78bsgPAy8DBgLDgLGACkhU/9WfP8q9gPjLzjS6
# data buLpjjxK1UifBywEHrnKnsocaStc2nqEPbbOJU4pbYO2ScvTfNrfiWkOWZwB/xbK/wD6ubPPP5Bn
# data BG4DO5G3FzgAHAZOAGeAr4D/AJedc6W66Te1Qzf9SSlNT2ZIAPAM0BsYAIwAxiU76rTrOhbxScA0
# data 4LVkh96jOi8FfAaQBeQBWmADsA3Y4WzjC5TdBb4M+A68DvgQ/FHgFHAW+BJYj/TvQfVANXATaHC2
# data cQR5J4HP6HiQZgNaAWEK9h/gjfSZQGfwQSmOOvsQ/wAIQ1wGDExxlKdl6FnnI28Y+LFAuXNdS5Cm
# data QjwReAF4GVADCwAt8Aaw3dn+ZpTdC/4AcByoAi4CvwG1zjJ0TgbwFuB+imN+baCiVIb4pTrKaFGm
# data C/hgIDzVoV/6gMqd+UuQPxz8GCAGmARMBV4FkoG5znJ0Pq7rQudI1+WJU6/tc67PQmf5bMQXgV8G
# data rAbWA5uBbcAuoAz4EDgKnAaqnPXa78LvENcBvwI3gHqgCbgLtAKSNIZ0AkKB3sCQNEf9ZNRnwccA
# data k4BpwCtACpAB5ACvA2uAzcDbwD7gA2f9E6BHgDPA58C3wI/ANaAeMAP3gMeAMB37I91Rj+6PbuCD
# data gXCgDyAHhgPPAbHAxHRH3amgM4EF6Y5z8TroSmAzUAK8B3zkbLccdCra/jTdsZfOg34FfA/ogWpn
# data ORZlboCvB6zAI4CZwxAf4Hfsv65zHGesxxxH+XYbRIp4X2DQHMe4R4AqgYnAdEANzAUWAkuBtcAW
# data YBfwPnDE2V4k2htAx4n4eeBr4EfgN6AWGEH36hyH7rGA3geeAHzoeT+gOxAGRM11tHeY2jJzHXpq
# data zFyHrooBPYN4Aujzcx13ygzQFCBj7l86LAd8IbAe2AqUAh8Dp2gd4DvgClALNAL3gFZArMGeAp4F
# data BgOxQBIwC5gD5ACFwBpgM1ACvAccBs5qHONutx/abQxqR7Tf/fQstt/v36D8Jc3f7Qpqb/yEtBqN
# data w+64Cdqgcdgfd2lZQAB97gNQ/fA+5pqPtrsi/qzz3ugDOsyp+xU0DXgeeAVIATKBxYAWWE/bAUoz
# data HHYjtR/fA38MqAS+A34BajMcdosBlN6zloz/3uZrt/Habb52++1fThuum9MGu4M2HgJtgHAe5gR0
# data BALnOeyldpvqWcR7zXPYUe12V/95//P5/Xfzap8TDcPQbizwEpAKZAOFwEbgbaAMOAScBD4H/uMc
# data h3uoRvpN4Dbw8L8pQ4NoPu5HIGg+87/0IyKRPwAY8f9STon8icB0QP2/KEtz1jMOuhUfvtTO8ME5
# data pOduKs5ma1v2SQZyQfyWCPcJaBof+p76NCjvAxoAdHW2x6fxNh7hgZYhvwtoR6A71ecShuPjQDuB
# data SqmtQPsDQp30cVtbNh1LK6gY5dpAaVtW0B1i5n/sd8lbeU/5LpjX/0lwD+/64QzExIySylTpKRnJ
# data WdJBgwdED5D3H9rHyZHxg+m1mJ6ckkEYGVjh8P7jicjba7yYkfC8BZ0EnZkuTFemOz+Q6cEE8UKY
# data cOy2PE1efm5+cgoZkJWdnz5gbtaiASmLMjLT+mekkQEZWfnpuTmES9Uk52nIgLQlWXlLFjhofq4j
# data Z3F6bl5GdtbfIrORl5ueScs5mJzMfNpeBj7z0wvwOQcRZGWnJecnkwHjX5g0IL0gI63AOY7xyvj+
# data +clznbGc5NT5yXPT0S0Kc83lZnNjSF6QkYp+s9FeSl4eGZCavWBBela+o73k/PzcjJRF+el5/5M9
# data Rfe8F0B3Vj7ORj5EEemSL3DSUOf5ouVKUK4EkR5uZ4+GXsAD5z6nZ+0kMsqZv9oROCF39s1znsE0
# data HDYtIHS2JXCexRHOc8hzntlbIsdZde9XAbSfL3q2duAA5riMn+fEJOd5pDw9k2KJo67Qmd9efhYg
# data cabRMx4ncZxx13nQM57uLKd06gSNxKEraH4Xl3JZzrGKnDpJ7OPQT+7rnOFSznE2CHmT9/dyFPku
# data 5cpwVsqg5LzZv8qJnbTQpRzVgYen/pXn2q/WRb4nUe4kyn3f/b+u8wYHn7OK1oEu1s53tOfr1l6x
# data y77agHIb5jvWz73fd13KHUS5g/Mdc3Mvd8w5BroXSpp5AKjvfy131jlXvlNfylsJqXXK11VuX7u0
# data R3V8QBv0Mvmv6/y9szz/6Y3A/KPcfnS2J3dZsVC380FR7Wglhzw9V7AJ/uEcMU/7dITnkWL8h3L/
# data J4cFi/IyUvvnpC74/7APOcJwuZyjcnc6WB49ZPDTNGf68KFDhxOp/P+PBViUl5+ciy7/L31nXhE7
# data kWWYv3Y6j8i4fd/SiyHRoEYBp2iF0dAs3sjrQQI53SQvh1xx6VCInee3/TxT3RDNgeGgQAUF81c+
# data p1+Y9juO4e64Hs485m/nzhG7iL4ohM40mtqvhYLHYQM63BMn5vql+Ty3fDvidue4nup2pv0uZri7
# data ONIlj2JEOQXDYTvi213ynq/LT/tHm9x5n76AfNf+f8KAKAQu924X5zpMmPwi6fEkaFL3uZ9O+blg
# data fcRLL698cci2dT8PzMxIGQibKTMja1FB/+TcBZo5A/KyB3BqLNlZl+p6b67njoTBAqtEvrDXNF1X
# data 8Q9G48JlaC5fsoonWBceECAm0k1SHyKVHjykIP3V4WKemH9hVufYAKIQM1Jy4XmxVE14mqC4TlIF
# data kap5qtqvZhEmQF60hnzppxDzvzUGEK1OEhZwSEoW8srWEjL2oyKBmMjUf9OhQuddI3be2d4uNhAN
# data fm5r1slp07f7A/Q6DHTuhyBnWjDwrJOncw4DIpwy6w30oW+zzvx+TjoQoIs1zBkf7tIntXdGAqOd
# data 8THAWBcbZ7yTj3HSCdQ+AeKd8QQnTaTv2U5+Cnd/EDIdeJm+6TjtGxrUTpritGWo/THPaa9ku4wr
# data x21tcp00j/z9vn7dhS+g73DAazuKQ54/dTBgek1xyJeb17edmj6oZei4uyPe/brxvYf9ZpzX5q/y
# data 66pY4rN42pjtWR1mlsyyZvrvuHj+j0vjfI8NnDz2ATkWbVxqnL7ZqFrwuv5i5vLPRHUlb096Z5nt
# data 16qTX64+Ia5V7dv+VXb8c7W7Lp9Jqnln2ecjAxYzEQ/3b5CeDlnI6oXvfFYcooz9uSntlOCV5eaO
# data /mfeLg55Zfdo/0OHfl0+fLSy33i05b3wpffHeP0knDoxq/uM2zuXdHmv9uoPkxZf2ff+z8b8Tk0f
# data Lr5YLcybsGfZu/s+8j+mXt+24sXrC5ep9yyrXH145ccLvnz8znSvrfmXzu2uXjgjZML+lQG9w7sm
# data vTnhZp/gfb+c67f3dqczf25bpgv6vrvk3Jag5CFz/H/9LvWWeVuedcji2p8faCd1OLvp4LHUxR+v
# data Wly3Y5l54Mf1/PCP6qUXzpb2TTq0MGDjrmWfnPG/33Xsil6Xnz1bPOVBn4B9u3c97j3qovDBjhBt
# data WM25/vLTq/yWdf/lRFDw2/feNoZWzRLfKKm6+lLwPJHhzfPrbnfo/nFh0dn5HZdELlrld6Hu7WUv
# data XeF/kmjtE/DmhAcHi3rU17LMIv8ra5dY2yoOnXz5YOmr66w7lr3+a+myrSj/8x8L/cccGel3c9f2
# data ZQP5g0Lunp/wXPGSzklf524wuesZfxfDhJ4HpeCvOPWXhwv/fr6W8f8ef1Pw9/iLbvEpbvWXu8V7
# data u53fVLf8yW7tDXWLR0BRnuY7BhWAky/j/T3/stt4k9zyO7m195xb/4PR/rexPk/b3+xWf59b/Uzm
# data 7/GzbvFdbuNh3PKr3fI3uq1Pf7f+vnAbj7db/bNu8zG5lf/Rrb1xbvkFbvkBWI+TT9e7C/nObXxj
# data 3Mp3d+u/k1v7ZW5xm9t6fOoW93eb3ym3+tlu/Y91k99vbu3x3Npb4tbeV27tvepWPsgtv8ktft0t
# data LnFbj2Pu+8ctf7Hb+p50K/+xW/nubufhV7fyCW7jX+UW7+nWXqhbPNZtPfe61T/ktr6+bv3fdJsP
# data 49b+S27xk27t33Frb5NbeZlbfphbfb2bfEvd6le4jW+WW3uhbvMrcYv3d2vviVt/I9zKB7rlf+eW
# data 7+2Wv9ZtPLPdyq92i2vc6jNu8xvkJs9n3dqPc4+7tT/Xrb0St/KH3OI93OSxwi2/g1t7Q93KP3Yr
# data P9ct/r5b/fFu8WL38bvFz7m1l+wWX+ZWvtgtX+gWv+UWv+M2n3lucZKXlTYbLvTstNzsnKeRvNdn
# data 5yTnJi/Im70gOTMzO5XLSM3PnJ2emb5g9uLkzEXps/PS82dnpP1DFZpBHdP82fma3PQ8TXbmX6Ve
# data z83IT894Gp2Loo5a/9SDS9+0cGpmdl76P5Wbk5vulp6Rxo0iK3nBP1ag3dLH3LnpuS7zT87IIrNn
# data z12QneUc/ux/mFzqotxc+qTanpObnpq92KWZv0r+bVTZOelZ/2WI/7S2SH5a8W/t/b1YbnryX4v6
# data tHEayclNR4V/Xg/uAXtOcqpL8/9VAI5lTk5OVWFqaem5s9mMzEzXuIOyuXRxXZKT6Chc4hPS86fm
# data Y5wL4rPmZLtmxLh3EJOdNSdj7gvJr5McumOS02bTt+rZ3PN4e8qCRfnpBbMXZWHB5j9NnJcNkbVH
# data UvGZn/73JjA9iDJ1fl5GYTpkm56bm5U9G00k59MX+hxuFVOzs7LSUyHR9Kw0kpWclZ2XmZ6eQ15P
# data zsjPwf5+2nw21icvY25Wcubf+0hLz8vPzV7iNtK/jTMvPXPO3xuirRPuMPy93l8Tx8Za7NJAfl6q
# data Jj2NE9U/1EB+Tm52fnZqdiaZk5qVn/kPZf55nFxfeRhsej5JL6B9olRW6oIckpORk06w4BlZ85Pz
# data yZzs3PkY01xuc2Zm5OVTYadk56Jyfho9OOkFaGhB+oJUTS7B+aJLN59unDncStAUmoSzg22TTGvl
# data ZqZTEWDL0WqYAU2j36KkZEAQtCUMAvXo4LJz8knaopzBJCcbTdKvaLLnz87lCuUsIXl/FUpOTU3P
# data yY8mixYk53G9pmctpsNOzUZjGdm0s9mz5xRgU2BKnPhpmUUYWSodJ9UM+RlUaeTn0onQk5XMTWsB
# data TjmZQ5vPy3MMnw5v9uzMjJRUp7pYQBXIHOyx7FzCCSQjGwLG8LLAZuXPQWnu66jZizLTMhYvyE77
# data KyEDCU9j7rkZ/1TavQBkkpKcl70oK40+tQym0Tlp8/vjlD2NOwVP43Ia53KGUW5uKuZAY4MgR+4b
# data qNmzU/LyHPNy5aESHTGcFY53Unp0JsTEzB4yYCiZMDFeGTN78IBB8r/Y4U/ZaM4m4OMfHvfJJwJn
# data nM+9jvGcMYbLb09xpNJvWgWAiIsxT9txlOD9rcZf7Quf9iF42kp7D4522kcjeNrHX+3zOMo8TWGe
# data 9su41GSetunaM//p+BwvfzyR442N+r0v9lriQ1/TEkTtr4V8Yhc68uk7TtHWHSL6KveCs85OLi4k
# data rzrjXTIy/OhLmuZpfYYYnfXJ03ze0/x7bTzSFbaEnVKe47uPbn0IiaYU9UZQKoY/RSmMGAWlsBVU
# data lA6BHUapmpCJlM6Dn03pfEKmURpFyAxKU2C/UqokRE2phJA0SrNhF1KaA3+DUkwwh9J+hORTOh1+
# data H6VesHcoHUGIltJUQtZQik2zgdJc+P+UpmN9KC0gZDulL8EOpHQOIXsonQI/j9LnCdlP6WhCDlIa
# data Q8hhSsMIKacUxuRJSoPhw1CaBf+V0pcJuUBpPPwxSkfCZqX0BUIuUppIiI7SroT8ROkw+NGUhhBy
# data jVINIbWUZsIeo/QZQoyUwthsonQMIVZKh0MulCZALpTmw36nlBpmkFO3idghlPYkRExpOPwbSuMc
# data 30l16wE5Uwq5BlK6kJAQSqdij1EK2UdSmgc/hdJnCelH6STIn9IIyJ/S3pA/pdMgf0r9IX9KJ0D+
# data lHaB/CnFxp1I6QzIn9I0yJ9Sb8if0rGQP6WLIH9KZ0H+lGZA/pTCNs2kdBTkTylOQD6lr0L+lA6F
# data /CntBvlTOhnyp9QX8qcUm/tNSvtD/pS+BvlT+jrkT+kCyJ/SAZA/pUsgf0pjIX9K4dwepvRFyJ9S
# data FvKntDvkT+lsyJ/ScZA/pTMhf0rlkD+lHSF/SpMgf0p7Qf6U9oX8KQ2E/CmVQf6UhkL+lA6C/Cl9
# data BfKnNIj+xgN0MOSq6N9QwicmsfacUVDbv05Qu6+uQ+2WWrH1fJ2qjiEFE1oM5JstN0O/f/Om4v7Z
# data unZ+hAsvd+FlLrzUhQ904QNceLELT1x4+72/eKsLb3Tha134ahde58J/68JfcOFPu/DlLvxBF77M
# data hS9x4Ytc+A0uvNaFL3Dhc1x4jQuvduFnuPBTXPg4F17hwo9w4eUuvMyFl7rwgS58gAsvduGJC2+/
# data 67L+LrzRha914atdeJ0L/60Lf8GFP+3Cl7vwB134Mhe+xIUvcuE3uPBaF77Ahc9x4TUuvNqFn+HC
# data T3Hh41x4hQs/woWXu/AyF17qwge68AEuvNiFJy68/Y7L+rvwRhe+1oWvduF1Lvy3LvwFF/60C1/u
# data wh904ctc+BIXvsiF3+DCa134Ahc+x4XXuPBqF36GCz/FhY9z4RUu/AgXXu7Cy1x4qQsf6MIHuPBi
# data F5648PZml/V34Y0ufK0LX+3C61z4b134C5Snb2YN1iSeTMS+W+7H+uknavbHS9klqjZbmlnEEpnC
# data WqKVs2Hl54zWLXzZa8h/x5k/zSyrPKjhcpJ41vzKEmd6nFnA1ROtPKhhrJsfe4WOqdkW/1YCzfvF
# data vDVeyybdC++0RDWCbbP9YD7dTPyFbGQNkUlrGNb7kByprEVW2aGUfy8n5sR9RRKjk7EBtQF722xX
# data zeuUdr0wTIEy8yxEdudqm22Pha+RsT5Rfro2W/5tBcvUEhlT02bLuk3bz7y9xsqI9hqYyDbbnNu3
# data DUKM6xvtwniNho7mThMd53ntzw38VEExHe3wxwJWzjLWIY9JPyGruMrrlXSvMI//WPSYsa60v5pI
# data wrWsPzutUeh9qUEcoWheryX9eDVS9DTsNtOL9G97kHFsce1M50p80URXcNy92cemO1POOFOmH5vq
# data TClvkla2r2GHc5OdqR9gZAv1jLTZkBgvjvA+RFOJ9VAbkZ3SvWOXqT9oHsQXRB2rfsfeRx5V4R11
# data SP+Ova+cRH2glz93wCDYJcMcZts1J/yaZRLhrukRCayUJdY32tQVol2i8DiM94JFxForvJyxMxZ7
# data BQkTH6TjOQOJFNcwVondh1XE8tg8kxezqea4SUxSwc2IXdhMmEs1qwzCXlKupgyfpy1N9UyvBwbS
# data p+3B4mPPJi5VCYtD8SniPr2KfzV4H6WSjW5SVATFkbACzPEw5jhWx+v1Yz0TRvNam2acoPSQpTNX
# data wmwgVWSDmGitj3i/w9bVAd8Ai2E334dtWkTTYOP9AtQCvwNmoA12Dws6ARgh8Iad5U0uxQ1iaZ+5
# data TVS+bbYCC+n3H/046bcT22x9LRpIftSjbxKXqZaqpOqDmkA1Yx386MvEnpqlqkC1LObwT5/Hk4gg
# data VkalgJ0U2XQ+sfyR1no+fqlKIVmCMo7cNltg0xkuJ+meYvBSVRirkHhvD1T7HDyFVQhSB4S32TTm
# data E/FJ98ThMk7Ok5u8QkVXyxPhBIUtVX3ZQJjFhs7hg9DSFyYhS3ewt4Xpb7nOjBU2a/nzVZ3tM5Z5
# data D6zXh7Hh7I6JcjbAzoyWj579aPWTs80Sf3LnltbrMTPoXSW584eWGfy20nKNROxKKFR90UA6kz7j
# data 7sUd2xlHepNwElGgIjsZ6/pHdDeOPcaE8aRtth1NRYl0xjRtyLFsqw9vJDeGzCY6PsZ689HGRAF7
# data WsmVuXtCuz5x/aSlquWqYI1MQ6KI9Qdtm22NaaB6NVoJRorC+sfKlZOWY8269dZyaasrbtifrLSr
# data 6AlebFqeuDyOCV+qKsDatNn+ZaapASZGyljffVzAlS+ueD2Rrkygps3WwTyrIh+pz2jo57OaPHyG
# data aE4+WnMvTbKQKz2/Iiex6u4rW5hwWidIncXFHLUtTfPp3DTiCuwwU8ZT/qxp7lN+jjn9KR9oTuXa
# data DK5ImUR6M5HLVYyUZ/35MbHefzg7IYq91MBjClWKMLJTzq2QFzszLunehbyZ8QWqQdB1MPFtr5mE
# data oZKapaHPRfGrR7FUqoub6C6Rmkk/hXX6yil0bayXHvqwk+N53O6SaMhWxnr24ft1JCzMQMJ82GcN
# data cZOS7mkhnXLTcpVMLbTmtWlZmYbqTYXVrFVyoxyNEX/b+LWdaMdx8fu1zyXw2UJVd81LlTijjQPV
# data dwyjnClk4Lh7UcdGYFd01ZD+2fpAeuYah9KVVZN+K2zSY9cMFwoDyPhVYvIV35vMu8kQMV9ApoGu
# data yqG/fxGQpaAnQVv/YEgS+Gsotwq4Ct82HPQTnjfZDISAvwdagPOaDzoKmAY8YryJClQJnKllyGmg
# data G/hOwB3kEWfeAKAXEA7sIAJSibO9F21FonwRaA7im5F+HHV8gQKgk/PXPTPAT6NtRRXrnn8q135N
# data jr0uNU1KxD7puVQ1Md6LpWc4kTujidw6JFBew33ibJPwzxtIxIT4JSo/teOTdfmMxSfNV3E1HZ8x
# data Lp/ySiXkLMN+eNAwUD3JILRua/Vi1RVjk1aoRiC1qWFM4lg1ldrdilGo0ad2FMrXG9psvzeMSBzI
# data 5WyqGO48U9H6ociNrB3qiENeiUeHfDYYaYn1g7m0PysGcfTjCr417yGRNegGOMveuDakoh9KMpFR
# data 3AmKru/LxUjvgfV9kPKLQYbPKwYZd2abDL1BjYZe+LRxnwfrE4g3GQxoACWgALKATOD7Vj78OQlp
# data BC4Ax4EPkGYFLEAtYEfaTYAFzgDfAv2AMqBDJvVjJeQR/e0rymqANMSN8wiZDHp1HvXDJWQU8Bn4
# data E8AnQBWQZCU+QAfe2Xms4CRz8oY9sEz4/m4V0vjik4K4mXbcC7YujW22KaYnvzCkmv73CfJ9dV2k
# data ++r48i21PGmxgZAX/gxtG8h0bGlrvIUyOvo+dKoLXRHo5SmNDP8ZXcdE2AOLEx9ood3LHosEz2pI
# data BGyD8W22zY1+rIDNrvDmds4LFR8+FjEkos22qpHHlgWONwkZ+7lRbEfWbrjXIiHnn/CJDlR+ioR3
# data myRg350l7uur798nUp9cKAnv+Yh3t7OVIV11/fsE65nBtw3d+9777d3mZL4wivebfKSkT0A1Mziy
# data 75/67fZIQu8bhURU68g3cPm3fpOfI9InBiJdQ6ynSISATbJqlXuUC008IrxCpEJ2aiNPJNRbz5WK
# data YxpX5W0TWw3fBCY1TiGxJp7XSaWi8euchSYv36TGF4WiKx8EJ+PmDwyMZpErbK9x3SA/pWsgU2cG
# data KtVazSplz2vVAXyrl0Bo+pMfppoZEjWrTSodTyL5CjErHkFkAdcSQrOtXoT0SWq8zCOPeXeqq0h4
# data R9XnzWIm4hFjlcbIz61WhMR0wp1Wj5HbDPwCHtsWJdbHFPCtVsbaR6jjYzPdjBLpiDRnwpd3x5PO
# data VpH/Q11RAV/iH3VPd+HuSsIfEVjFIHfEKSErZn2h2661lVTML0gpmKpgovyrPy4oK1jdSHidrL7+
# data Yr2/7M0qImWk/lEbqrRY8RGOVSPKgpUF/aVf3B3P/+LuBR4z+ksTvzNGPIQPrckzdeykm6UgORNI
# data VcgaQlYWxBSI4z6/u5JZbRXzClSrrQFcrS/vks5T7GFEp6hW0LLTUZbORMQT9RVjJh34vKguVUn3
# data itRJ9wJycibg9sCn/ZQAYza1CWGxdaD2VZsXS+2si20Mu1y6PEYT02p743YqbYcvihJXSa18QmTi
# data KjlrP0dIh/iAU5C0aomqQMZjD1YVhGuDigOITPWIf9fLUjSKZ+Xz7RZDIWNazS82k8K5lvWFUktv
# data b8O1gHMHV0Bt3g9IJaaVzAYl0edM0KEELfW6Zf281y3/LqxtYub92cQU3jYUmXkzP7GQUUVmwbwi
# data lNCZRTN1ZnHhUIsowWqZMO+G+bmEWMvqecMt6YU3zGNmLrL0HrXPPLrvDfPooEhLz4Qb5lEzUy0H
# data Ri22zJ35uuXrwnTL/pnDLH+CX1eI+gnDLF/NW2xZg7aFCUMtPWdOsHyZMNzSG/0whYstdfN0Zi+U
# data j0A/fUa9blnTV2sWFEZb0jEefmGK5X30Ezmqt4VXGGGJQP4B4KvCwZZ/J6Ra3gVfV5hnmTBzuIWP
# data OqkJiyw3Z861rCocbkmlbWNMB+ZdMJNR+ZYPAUPhBbMYcQbpE0YNs3iB90Iab9Qii2DUUItqptYs
# data Qhp/lNYsnEnl/JNu0HPHt+SM+/XEq+M+eyty3PJg1bhZIcvGqZ459hx8rRh4R72Ly/cpeTWdqd2/
# data +iesn+SIOjOLlRSVsc2WuYWfsIchc0GzQnIJeVjrwg7N4g507gHyw81iX8gC8lhfGICUyQCVU1zs
# data RbP3vPYc2spFs2TeD8j5XQ+PpjlSAru1jVofYW3Xzd6FN+xFtYLmON8ANo3rs1V1CanXzb5c3Uug
# data 180dnHwH8AFOPqBwr1lSeKqJmXkeu+EBqN5M5qVbRIWx6Le3RVjYFTJ8F7skPrYcJYqwK3ojp5ul
# data V+FBpGLMXNpclGKRnonx/6xnhi827IYef2AhhXLsxxbLhcLuliLvMpMuh9z1J+R4zgQ+y7uvVm/D
# data jOKZbWaFN5017/4UdcAp3n1pGt2fRVyKQi23eHnvM8dhZ3t5n7D4FXpZ1nOlt5m1yJeradl95vFc
# data Oq1z2XwB6Vo1Xbl95jFP03/i2gtQ8+6XpTnqDHPLu4A8kuaoJ3fLq3X2E/U0HbsVfG/vNtumtkAt
# data 74FYfcPc0zHqB2IFqDeolJ7HG2YpV9JRK5Tmk7/iwWj9c/Vf8UDEV7rEu3J1t5lXge/s5HmFDy0C
# data Z+8T22a8EABt8WIM0dbFkLJWFRG/G0tyLsWShZ0mkC3bJpDaL1XwrpTkSXeWdC6cQK4Ff0NI9BeE
# data dIrB5X8mZ0KMxnrKp5JIrecEmvQQoTqy4E2lTc+MFkTGwGIaryF9rDqRhhm5CHnDCsarRdYVXl6m
# data LzsPE/n8tEt58wo8kqk8TZCKp1ZqLgcp1Yz0NwMz5qb+Z4P1lDLUZyKRZltJrHcv3Abj+JXWc/LR
# data vx2X9BFXNwS9+1jQvdz0qz/vmugxkVtwU9w2XLp48aL91LqQzN4C1o8dxRJ4lK224xavBCZiJBuh
# data LVRFsTSlxMKMmOfU+dCXVWte494/xndngxN2lIeixBqzADb7PDaM5UtbbTyLlpVXSJHO3ibSbvS8
# data rhQ4XyZI0h296J1WW5F5rdKsZ54byQ5macn6JiFHB9wm/W9dP6q8qVvao7OdGeMddR0evZddqL1q
# data oH4t+p2wi+2buKGcYZeqtrG9Eq7bFdpATatNaRaG8q8SqZj2tz6LfRYeYavtDHxXGSjv9vuhkqjb
# data 1epQ0izlfEJpiHcfg570PsmOYZ9jvdkQO/OKfKzpuCTqWvX+x7wYZni/Hsxj0ZAYU93i08rb16Y1
# data ivg/6mDJ5JKIKWw82tSZy2AbiHhf1fCDkxqNuckmERMTu3X8SdylRHqGG2/TFYZ4nfKSZqB8eVNB
# data JVMiSdQ+5g++0J2+kVwwvacguz/v/sVjPsMvf9UueJxkbZMzsHdW/x4c0/kUw9Xb3pRTSfaQfr41
# data TAksp4TPu7fa7php/a9Qj1eOXSll2EcGhdKfe5fyZQfFl5ZvY3lHsFKsOoL6zL3bpJXSAofVE1/b
# data N8mvWeAzEyuzQjUSPXibZ7IjWSELE9ImAC9CjPKtTVqW9L+pIwNqdUT2u24kO5NLvwPPjch+0VMv
# data 7otWEUt90POtzAAt2/16UmPtUtdVGmNWxC40+TDeV0dyuynEHFEgq5xayUip7cCvjSiAnxxl1wVz
# data r2VhnLQumD4ykKofZxFyAcg5NXjShvLlqn6a6BPyiSSi/2TYkkOXqS41MMPI27wIfngPVoodILAQ
# data mc9VJoK34xI9J0/T7WYiC66JmCg6JPxomYqm9Goqr2CknWqfjY9gwzkfstV2EqV+vBrsknIYKd9w
# data OyrnnKiURNXpvA5ir5uIrFbvtUuqud4gTG+1/d6kqRSaYnleu44rpRpZ1WCMf4cpsJKWaIV/7lXS
# data arM2/Zu+yyzkkTN3JeQQkA98+Qohh19xnCUhG5JUVN5ma2gNTvBrDhCvUBWqOmuYIZ3VgQmYDSMP
# data gw1VrKC7rikgQcRSr3kkt1bfmOjZG8yOB1/bVK6UskI9rB2zrCKAO3n0dD40eCX2ZWn5pSoqgWYD
# data 9VNj0XcvPUN6gYoAdUTAKcWDEbm+aCnNXNY8jKd4wMvbrfSu/lNz4r41W1QdPKTcFOPvy+3vAM7q
# data s54SsV3YIw9Uy2lN3hF/9EHCcL6beBHU4mcGDFB/3cBENKkD9NJE0aGlKn6z1LcbG6h5WSMekhrL
# data /2Ywa9MHauTq4CVDFp5EL/zfiNQP7VnP9atIISNZv+bnSKst0tRpcnA0fPqYPuy/VGkknJVr6EzK
# data lAa9X7OXQA6fggkPw8hFZkZ2Xf+O3UvOi+LphbA9A9TM6BnKGeOvQAZTYfmVXWSICLR/gy1Jy36r
# data 8WPLTvRKTNBQf2+3coA+MnEjx+9SyrCSodjrvmyPz27YtWWb2Bv2ZUXDhj5SPVR9FstcYaSBtVft
# data JOBDkw/vN3hLzDbmsU+z0DSegZwamd2i0B5XmWh+P7FeOoynp6dE0kakfG6nc+U5HXUNO8pSIx32
# data M1fC3qo3NOmOKxuvnIA/+R+MeWKzhIwBQoF+QP8GO+yhjWwRO1fjNZCpJtKQ2l4aehYvPhGyXrIH
# data v61X3rsiCI9nywNbbXsbCyrFw761E/WBZjH/W7tAHqFhpFGqCHWq5pXgVPU5o331ANWK4F7quepf
# data DHQvQsdobti3a73Yoaxd1a/gVsWsfgL9vALSd4yON/SB4ZV+A3Sv9hPp/PoN1Hn366+L+axfv746
# data fvh4bj8OaAr4rItVS3dJJD+SRPRTReWMUQ8piGaZYdKoRzoJzjrV9MNMJFyqWqMUXg6AnpdG+SBH
# data ghy6Z5kIZugXBhLx2MBEXjcQO9O/0UCi7ukvGkwzCPy/pHu+YTvLca4aBaHeT++dbxpH4NaBBo2G
# data RmuSst3L5efoXTOzca3yjl5QWiq6rb9roPpkUMTEuC/K4+MLVH7NcP9yWm0X0ZLkalxcLNJabV8h
# data 5oeTr8TJZ8L70BPdQMf8uymqQB5l0jcbuh2ifZKISw38IUfsXeSttnWNgdydd9F00xD09La7rw/B
# data CAIxAquef1QCedMyWQ2O2+4Tk6T/f/RR8X2hGanG+baByL7UM4fpPi4Bf07PlPbaXaysrCkN4kd9
# data ci2ce5EhMuYqIy03PBsflEBrfdMgCH1QQ8LGhHsdFG1ttV1u7HfIsSJjnGNaZao3iI6Oc/Yud/Ze
# data YCL9r173j3f0fc9IZFd0Y3b3Kt2tXHntB/3Y3b3BfV+z1EDEYkLvso5Y+xDgzEvw8XGGNoO+9hKn
# data v2K6sc+w75RTL2zDkw3sSroPGi818EpEx27YC7QvhkGHpYck2FUhkyNLC6G5Bfx/qSLYESinaeyS
# data IOT0WTVOBD0Pr2E+QTXzQ6dGda2mWqvVlt94EHqtAz2NJk0lykkHsT6JAZw2O9nouNV4ta22DiYi
# data fYbzD6h+ew5jtE2HbsMYL02ncvdFPyuTRfTGaxSG+l8/oPTXQZOwijte41ttpJHIvq0SsoeVJzlb
# data J4fTcIz0EfZMZiI9GV7ocX+5Hxuseb8yI5GEZ8QvhdcYpKZv044XUdyZRkFot6vYhUNlbCSngZMT
# data fA4HhknZQoz2TsPsxDCWlneUNqL0bzV83CtBTlkdbqw1vIQ7oIs4kK7aokIV1fq/NEyN73h0YvgS
# data Fb1D9xjHxvB1SejxUkPYiMmJ/BLHO5cvPGPtoKR7ZBDk0Daikra3ppGPG2hVo6BEZ4Beb/BCmhU7
# data gMiUekkYg11yAbGAihXg0ozQn42nlXa9oISBFt+PPXGnpg+3W/aCb6rpy/LC6Cmfh91ZV9OFG/E0
# data rocp6KHVNrmxXxwTRs9QOKQorOGhlVVGWkrRSMKyrXyemJ4jYwT33UKrbWLDFwaaO5irPaCR9O9a
# data wy+hN8gc9Nfxqj/XG6+BhMvYjs5RCK5iZzfwNYKouzp+SbqBXyKuaLUFNPq7fCOggN7UmCVkBjAF
# data slf/hyH9QQf/h/6/vAiZ+G+GNL5IyJgmCVGDqoCrJgmx4T4LTiKRK1Qj2Bbb+ds9Ekew9PU8RN1i
# data e+32AWWv66EVEm5Mp43MYWoL/YSxOayWKRibCGOzGIlGILurUyiFtUxpZ+sKwtd/edcLet96LiYk
# data 5i7LJ1HWa9lWAbmPud81XGyUkCeNEs52I71u2MX7Pyq/YRdEP1JR+UoCOmzrWCwp3avUWu9pO5YG
# data a4aceJy0QjVW0/XEo8QbdmPxUtxGV+xEixtFISnt0+N9k8jnoEnAL42VVZWy3qWzVDPZkh6vqVps
# data 2ttlsd+h1K96GWaXcJtEjFbrDY3c61tjouP+U1j3ajuU3rDvKR4S06WKiSARfsUPVbeQ61uMHuQk
# data SnG3XEvCGei+zhGdj1xtIIM7x/hWjb+zIVrx4PC0cJYJo63vv01kna9SOTokxUjbbFPariQKWdoP
# data P4rcyVj5bST/sUDF9H6v9rbuh4nLVNi5L4TBwmyx/W7xCvVB7Tiu9h2u9qC2b7jaNwwZuq8cL4yx
# data X3KjjqmY1ijkC/VttvhHFxIdO6AqcUyPqoRYkyFnKWwppCguN5BBNT3GmwwL4UcNquRqRlTuS9yj
# data zGkmJPbyDftPq+wqqoUOVpyg7dtJUWUz8e+gr8DYemq+vq+N2KfsVX00XqYaxY7FyW+xVVt6qj+G
# data JqBv3ofo+7D6UNKhxBWqQ5xmGKsJ0UAiqrTg0uA9SllVCKQRzvZUlfTohbpnLGPVnQwttnUW3M5F
# data NYY224VWv1Ihy4/hw7Luw1kJREbu7tXydDvRdqphJ6yZy9x6K6yXtNsT21fyO61jJX1LsSa+Uxp9
# data +cT6ofYtLr838t/VbnKsV6fxQZkmHq8CN1NuM+EJr2BdfEn4Wu7Nfg1XXojyG7Wj0UPvlWsqZtC3
# data 24VSdv9jfkSppGtxi22VZVpi14Mvx3TbSsJabNGWgrgCzKWv5XWHJCoXO99+22zpLfncN2N5iflx
# data 9PuqEE2L7ayZ9Hv5+sKErsfa7ds2W/bDrIT2WCa4ThrRtvmOmcbipojN4CzgiZwFTE/llNtCNp37
# data 3igdt/Vg7nujFpvSIghte3D0KL0xWmyzblOtIjIeqB8hG3gtWCa4tvrZgKjev41mhbW9EsuaQ3hX
# data FHwrw298NqTvnqqIpF8VUxNKqrysjBftn993R9W3kZh5Pg+rSqJW3Hvh2ET6zUf/pSpxlbBnkDqe
# data +5YiytA18UvFVcMs2W09i5ThBlpnR72AHclxwww12E38MAVW6JHFnyV9FNZtWtJ7DLdTkqCjGNKF
# data XJmUEkB9N3pnvUtID0ZLulwgKhIAfVQPvXANoDriG+AMUA48apCQN0AJMAL4osGRtsrIJxpAB/4b
# data QAysAeYBGmADUABkOdNSnOnfG6GDgE+A3UbajoRkAnOAMoOEnAXU4C+AngYKgUeAFRAhPQgIf56Q
# data pq8ZEgyagvQpgBKQAVIgMJHPfSvJyFts+dxqjLu35FiXxCQrI75hn1i+VOVf3CnxMbReQLH/7tFs
# data QFjXgz5FLbYZlgD4vT67BOFUzsRMv2l97Zi4mRGfbhb4r7g36ZjIeQI/qJfVS4hfEu580MCvGPJD
# data nUOvCmC5B6wsLe8Ai7bNNswuhM/qj33yQ9O4RAXynpT7NcvE0C32e2WPVY+4s99iS2siUsmh2DvB
# data 4yWITTMPT1CEKdj2vSrZDetv25AEXjG1aMhLLTaehe5KWcJK9nmWSr7FZm/ih3oVD69JgH/WYguw
# data eJXGxQayg/UtttOWohM9ned5aiOP4en+DJqDswmraXC/4GcT5ppEIgUsAAHraF2B+pfNQjaI2/k9
# data sPM7OHf+N02CUBFuZtpDrVmKzzcsDm+a6paLdA9Kn2c7cPZSiy3E8iX2Hd1rd25Bvrf4pORLhlye
# data RIgV8bLJhOT/yScvgN75giFxoJ2Rt7qAx3a28ohIN9X5io67QSqQ5kzwOiWMYKAXJjYxh3jQCHZ4
# data nvSm74ibvsXW2OR413DIYJz0yP11r64ub7F5W+j7fNAjYWjnmu3xdEabE6g+VWO9xMWiGhFa6mLW
# data VIhLWmyRFnqfSC28CEmxpMQPLTg8KL/7RQVhLLWO9rTSb+xu2H230V/JyNiHqnjUGIV1kdekHQtj
# data R8EabrF90iRiZZWjM/76jQx85dqqjBZbXNN62Jc8XYvNYv4aGrnRPJiNZ2mvZfDNzuo18bjv0EKR
# data mR8qKj5ZkxVO1zrQPKJCVHIL5e818TW8KJPuQ4OohK4Ba5YUEZlVDytwxODDE+h33W374X35FYtK
# data +WEqe8GYLgfH39neOeZBSfjgxt48WVUQ/BZGomp4pkTVELxTZU/b02ITNBFZz6tUvvQO/ENHBvJq
# data qP7bw/3+h1dDd8QO8wTnt7QttqsmEVbrTXNMPOF+KdFiU5jo+q0x05lozWrDdV20PXfMb17qn0l4
# data dKKopCPSD5tEoTNqfCP87n9bqLKLx3QM9yuNZ0nxVOT9hNlP0E9Dqm9UjP66ffvWFttx08rYsXo6
# data An6NnKWngmWn2XPGnIDl8M3K6IfzxtBfNXy+Eu0VyLlXiSttgSfSSpkoqT69tHvC+/cfTS1WBlXP
# data 2ZUYykR1q55bUoaxZzZtrOwWL2MDuF0wy1TeTHzENUGHXuYkV20iJ2agr1AziRD8QXsN4tbg86ss
# data u+mP8fBNhNRHAS68xHC+yhvYs5cSCSm7KSHfJRCyHfw0+5Qx7X7Zr5hV3JvYtSZtrF7/KXTQYLFf
# data c5w3CVc1SCOEYTO42a/kfpMVu7KCu9t8izUfB7I+xa228w+J7BPd4XgqU69iGeu1m76ywU9pIbJD
# data 2Id73ut4yKvkkarDtufpXWTqsNu76Hk2Dvx0k3epliVRO3VE9rauw25HagLWebP+eoM3g3sMXsgG
# data /c54BSfBMY0BlTfs02CXtNpqWnisD3YlXVOfVqoFF8G7GvMeXenN8Y9gb1yFfeZd/GaiHtqL2nQ+
# data 26rtAim1YUbrvEuKlLH6artY6gNOoY9jLzV0GNRi69bov6tDKS33PfSEWENLBMHafa7pQswFf1lF
# data 2kfUts1oI7Jh+tef7rUnDYsSvXdTnZuf6MNR2ssz+oVcCWtljlMjRxhoq1kJaFUOvamGL9xKuG8b
# data 9QY68+oG9CxHGXkTvBNvzOq6ToITld943XDDvmYr1QxTEtpP9JRG7Atx3FUqncAmJoIJf8uukQd9
# data RN+F5Kxf87fiFlunpneQxsMaL9Exstf1ZKBPzXiWFzGCZezisbQk7pAmeo7spuH0tWDYNLtmzGfK
# data DH30wxTs3XQd1nPJCO7tcnErZCUj1lJqW8v5UQrranC+crrDP9JiL+JkJFmJ+E34nr4twxKHJ1Bb
# data M1gjKHb80oBf7FtKbZcpYWS0VwlmHcHDHoKWaYwJXcVOjuL/Rs/wSdMOA4/12kV5YloVq2Dv4X44
# data iD3xhj4ysS+niZZyp3kVVuZ8I1/jE8XTCWCVLDpKwqagVk7DadyGK+69f3R+vZybU4ttg4kM3Hq1
# data nP26TpE4kbMtxvwhIQ04CxSHgeB4QjbXSkgJUAhEA0FAB6ATIAaMNyTkPZQTgAaAtv4OW4T+z0DC
# data eVGYfb8V91Yce8b5Kwt6m8dzntALrcjzXWign3TFmXCcFIauucrEyIT6Lli3zhX0BB/VjaDjHd5i
# data k5sO0vJjfLgdNAV77AF8TMnVgGapfxfOH+dag63wM3xyO+6wUIxFd91xv4dFNOAGj/QRFC9P/A9u
# data 3qWqiUO8ipeiLXEx7j95YIEYGqTVtqVVVCBgyYB7OkEpM1pQ3EXn/bGw2KvUrzlaTHoWG73Itw3k
# data RWHpt3bxlNWI0dv0ZgMzolUm+I2+zWdwN89rA0Q68S6aN5N6yPpLhohZkVEWvTrxIzbwKLOD/oZv
# data u52U0V8FDtfdrxTBdqGlyxqp3x2jlzQzksrmAP+fq5nSu0GiISful6348fLziaJhhhB6bks3sHZR
# data v1523phlIVcNQ9jeLLP7eBAz+DjKfXaZGXamean/arR/Snemebn/cXzO8u+rTym4XEn61+lJxJCc
# data as5LoGe5c8x7uoDDzC6GG0EnaJfdesrdMeZyLZOeOsN7zXJG0mfzb8yuxUHMsE/Qy4bLc0P2hszM
# data OW840/yKfyJ6eNU/QUf6f6I/0yzzP/F0BuMe5B+LjOeHSzltJW8UV34Yst8Q9jRF1rgKMy7V86Of
# data C6O9Khu8uN9yvnyMH8wrFpbyi/mlU+2CV/jF9I7q18ArXa3soO/DBrG0tMIoZEdUzrD3lZK+K+6N
# data OxZn71u0yODdzHifaeb7/6EfamB6LjCQnvMNkacZcnACIcOANpaQyUA/YEwiEzYGp5K+3lDdceT+
# data 1wsC6SvJ63tmiEEvzJUcKQyRsRGwoxYbRaxU88T2y236W9wZ+k+V068w7GDODlBgLybpD79I9yyr
# data y0LaUOjIn4zl97UrxtCdES0NpVrND+3TNx/6SvNyC79AyF6pYIZLB5qrX4vqilN91ihT0ffOyKhb
# data +ig2qGBVpV+zQEzfGBXc6hBZtZ5ykcYhmuACEnVVf9mwtO8PuuV9L+pm9RXqZxYEVchHSfp+/Rsz
# data hBnyu6E322ig308vh1Y9j3NxHudi1EmG/MT9DkfAeieNf9C2eIXKt5J+d3dS2ZOVVQ1laX/07e2b
# data trVKRp8WfJv7PvB3rOFL9J0raanqrXJ6oi/cKdVOS1DcWT4edqpdPGSTUnFnm1ZeednuG1EadOL+
# data wBUXrG9oJ04i4YrIzuxyVQArvK9d9jF7lO3IzrKLs9f1kLOv2QXZ1+yCnPEmL+Z4YEwz4TNjrPoX
# data GvmiTNhbm429WO9wEvEuW8a+hxuJjxtwjfFSA8O8YhcM/KLi5wZlHikmuwj0t3AblRFTWqLkle4a
# data 732FlHY3ib2Eu0+zMSZv7+OB3dj4ZiJhosVDFf1u6Kc3SvjP4U6lLQa2lt1/tHDCA98UPrtVKa/G
# data zaIVHZUmBIZJk+zQ2HJ2hYquefcEwdOXyJHsE1vgbWFoj5pBbDgkMhi7g+6Ea0Zt5UnsUfoKOZLt
# data 6LSqc42ySn/uzUAc8SVWx4/TE4PZRMiV2gBBxs+471x2YI1nnWLICODQpwyZrIJtEkNIOjAMcuvv
# data XP8jD6KXU/kTa8PKPom+R+XopYem1db7obwiwmmNJhgFoWFXI9Ar9t/gIHUYPPEntjSL1PHrxspn
# data na/FvOv+YU9s6tsh8GBD4hy/HIWlbQziyt8xL7npfYQXIe7dJZwJ8y4mO+FrFUdh9gJLV6RE0V9B
# data 73xie2LO4t6PW2waY3UFpTOMVFdfMAiJmPT/lU/eA4pOMKRbtYQMA5QA5Yt+hR8LdEHeDXt59FJV
# data iJr+tvzmQ9JvP6yl/dMAeF7705bjs0ywTPUvFR0ZsQzUPFsZwf1KdsHKG/Y3oz+9b82+Yd+wfQxW
# data Q4bTa017iBrL0uCtlf1LhTta6wsLjV98yCQWHlCKTHGMrKonm9QY6zMT8+FZ+KUpwYNYvsmHvECe
# data 2B6Zn2cFJjHxaw70fmLre/uGPTp6VPB3dhJALZcb9n7RjjegK3aB9oZdGv09Z1V9j1iohgwQXqMW
# data z8WqydgxhKXvdUtVr2pIf+G101x6LE2PfZLY4lhxzRPujeWJbf/tR9y6DzOTgcS6Z6U90c69FV2x
# data B0T4cHNt0ZK+qTr+PvqaSSLOsmMe8qKYIXuUXzxexdirw1kSAalZ6Ct7i+3jJ+X3d6wIv6LwNsaP
# data k8mqxkmXqBiTlhcmZ0wXfKfCT52qft4ul+MESjubJPzx4PU4ybBaiNIk5l1EOjPkc6S02ZjWam7H
# data QKfNjoBcZqwmYbA9/5xwR/7ChAdty4Y/5I1e/ZiMDPaJaZTAhlfcPaF9/35jjHw0z/Q+Py+WaWaY
# data 01V5bGrswapU9k1lb9xft6qPJigfjOvMN4kixB/JeUS2+jEvN6nxz7wvTeFDfNQTHtzo7H2I5h6Y
# data vPqxaLEjpxe8a941JsJH3Vm9d7KjvjBChtpJjdMk9HeLfs1SsWv5RK4lWqp40urHwnT+XkdOT8z/
# data d9hdieqp6t9i0/XvOW2VC3d+1pZNCmf5u5aroriXc0bKk7badj6kt9PMo7sTmIgoNeedD+LWrZkw
# data 9NXw7YnLVFLspeNNLbZNj4udb41Sdiv3hsp9qpnwIqesVU2bnb+mDtFQ6vjd9er6VtvbdgF3D/Y8
# data Wli/jnsLf2KbbllXvyYuqVESUaDiq5MaxRExaroGtvqY2KoHScdKA+Oq+ENKAxxrzsI+Nn7+Czuc
# data JdInKmjZ4Fm4RyW8j5Q9rr9gl8qfUb2lPFjlx0JqwVGdJtoFs16OUVUx99vGrxj0XWfIJiSwwqeZ
# data 8REMy8W98buh8eoM1DIHvaU8jVp/GhzfTwq3PoFHKdxFZNE10kFh9F0S98b0tpDacff+feTl2HEP
# data vjryE2wNf9XHJsbnlUCl6Y/crxCHFm/7HivzGc7CuHtpx/il1E7mm9bzBcXQ4m30NwZ+LO1DsOsJ
# data PHUm9Jerjhcdvv/neumgFfdKjjj6krZtq8Pp2kp6KyaCvvtQtUz1SHXZMC5xHGdtB6mfc8rU9+pY
# data bv8+sVU3jU4kMvr26HNVKpfoFtaNYkdy34h9aM+pGMq9vg1t/y6thupA+p1z9HKqs+WJ2VYBb6lq
# data et1Q0cTUF0+UhtUeZ0j9L3xSAB02GZgI3IL+Pou0T4DXgMlANBAIPPmZT0J/QRnQLNDWCoZcBH8c
# data NB/QvdHWRrRtbSnlDGm8wicDfpaQ4z9JyFfgRT/xyWHQg8AOpPUDvgC/DTh+BbY68NxlPrmJdu6M
# data hf1+lCHbkfYt4keBGYi/CUpvkXfKAyv/7fBDPvtm4r+5/1IjTEPXZ4SZflPheDsvruS+Mdvy+SQS
# data JtUsxz6MbmLCZGpqCQ1oOos7Q6Neyt0Ypa1a7s3sRKuQ/TSuA3s0nu7aAU2C0KlXT8KDJhLHivar
# data ebFRxO+jK4+nmlUa8QJnCda3kBMk8gU2Ava+t28A28nOmI7C7pz9aOXjz5ol/gt+O9/s7d9BP62R
# data z/PRHVAuNvF5Xlf6B88x8UWn7hdmL24morlXSK89cQURSpYUF6hGYyy2Fuqh12l3xvFdUpta6Oma
# data oyt2vkVvc5zT9cdrRc7vbYXFT2xH4d8rKui46Ym2Nm3kdsReg/fTb2+t+ut2eRnWC15Zo75j6bNR
# data huuJrCBc+BGt0dQokN3QZyUKd+9W1uiFYTTtDLy2n3XIM8FLG30F9ki8iS/5wVBm8ib+sn3X9j/2
# data Vfj28H3M58eY/shbaqB3iLc+k3sHFKTsVoqrPlB2qWJ6kV5vGOZy/w2KIOa2YQ5Gthu+34OWVTg1
# data 9FfVz+lS6Or6yCNmYnWzramkxTa0peTEy7BV6PqK2Y7t/5VL63msbtBvL8Xzty2BvOABfMbfPa2R
# data xw/RvRe7yMTjB145YxJ4Kx6cHpJu4gl3xy5qJsIOlyeiTzXG7YNxe3HjDsG4eTyl6c/cH+Grz7IT
# data 2XF9TCLsLJFjlcdzq81TSnUKjPxKxuUGXjqJUty5NlVcNSUi0MTnb8+Y0Ey89irPjQ+uiT7B9KK/
# data z9+bfKVBHNHWN/v6PnO3pTm1Q5AWaWD65WIUPlflifS/dbmaPJCToJipM3zRwBteayADm2vKYl83
# data 8Xjmq6UZJKpaz/RqMuwzi5buM3vNb+s7UdfbIlrKDH4Ie/jYXe5/PY1Qq/imrEPrutjb4+gb0cQZ
# data UwddxRnMuSwhucB58PuBHUDhGEJmgs4DjQRCgZ+O4fweZshu0J8+Zsh5wBf8mNGEDAZKcPaygA5I
# data FwDXDjFEivhp0OP0fzLW9+i1feawpS2Wfy/tbvl/2HsPuKiOrnF45rYtLB2RFl2KiiJIUSG2hd3l
# data imiCNcU0UFAgCkgxiCaAmsRYEmBTgLVFTUIUsCaPmgJ2U8zDaorRGFOMiMgKCuyFpXxn7i4W8jzP
# data +77/9/d9v9/3fcz8zk49M2dmzpw5s3fu3KL5aUcq+N6Asb+ggECI9+yLj51yZAQv+Y3Iy96A5iug
# data RWhhl+Z3VUgs6tDGAI9lNwyeHsOLHL12kIWznyQn7ofEizM5rsvEHRFbH9Yb0Gm4cK9XTPVQ1tRJ
# data /M/kLNJD5n6/jP8OZNE50OUA3j1HW55JQt3fbn9j31XhbBHAvhF80PTtoKtzmk6ieYZ1aM1asrpd
# data Ao2YuB77kVImypQYnswzr4bh0y43kLMSlK9f7ApoQ57WLtkpmSnpMh260W1K72L5Kw2Mb+bBg2qJ
# data 4bhnQqOUPtB2Nj8L9go2l91jrgBerha9yxR3m77qZcrW7R/Dr+Ndmml7pgWzltNIvabXupE3VzEa
# data +ufmjTD+03qF9a0mIruI71r9EP5aPQoMwcfPydB2gC+/pdF6K6yOQMgD4oqa0IRPjWh+XZMir6hJ
# data FrvPqCHntFPrmmhyZnr+1abg2OZPyMno8cadqa/vW278M3WQ8VRejvHE/MXGXXkjpw83+qWmwejQ
# data Veea8Hzc4sZQLQrJcqNkfriRz9vUREG59nl0iwKdawIWM05NDTcOz+OMp1L3G6dCOpP3kvG1+eON
# data i1PPNdHzNzWxqReaaPHs8F3r2eGSJpQ6DHBY40d5i42v5s0zfpj3xy2cd1SdIZ5rpucnGV9PfdL4
# data Wio5qR5tfC3vd8BMhLSfDZJ9zV+QM9ZnpyD0lXWvEdjEbKjaR54rXxXcdsa15uVeFVx0rtWd2pNx
# data RL92OJhP/llEZqJhO0jNqNlsuna7JpbmHbzJ3qnL9FrDQesZjojkpyG8CnYm7CWkDNz3xS1mA+GE
# data UXwIxBc1vKpW8pHNawtApt5E/k2G6ulP8xOSV8LOsctUB7vfa6Ch2ejk5NmLuWI6yyvEp8X6gx8C
# data f+ua0IYPLK6+2zTXLCvawBO67lNVentrrEw/F6jiis41MBODeehv/SbAg1WtoXTa+tgCK5VEEo66
# data IRnCXVaLlGkbIuDX2FAUQ95cIusI8u02lfQgf33dxjhtu3LRVSF4dbU77ApKtC2IydcKsKY5mfep
# data 349af4nsF2N5smNEN9ghSy+7Vo4EOUwrSU9w/FNH7p8HYmFFySjqMjncKIym6/wB41BDKuzgFVVd
# data pn0NpJwRvpYnmI93Rny2zKrZMEQKhJDn4lt6lsahYUunYZ98res75H3gLpNwo0Ld2x6zl6w/PaJf
# data vTfp8VdgZMymr29XqEddci3tMtk1jK8n9eXdQC37aNtGGiGhcAmJeVL8L9l/79PTR/Eu1Su1g3hp
# data GH1OI0gVGoHxGsV/om4z+Ce7xY9a4bHsk3rkLa8wmyJu59e7llKwrwxumDHNtZT0p+JGcLJrmdnk
# data dDskOQK0B66B40nN52+goN52oZo8wz9oVluerBdY/klRWVuoMUx57GXtFKtOVnBnTQEaPjHmqtBc
# data lKsF+WKqvR3XymdKeORNJGD8DdX+8dMiYOUzm3YbyT+0JQVh4kpxAnZRca0Fsz3iP2zrzIQd/8Jy
# data Nbqzq8AWdGyzaZ1xXxt6Ad0pK4i8k7Qg8s6ihUXqdTU0T57DOcdn/RbNf1FfwX9mfT4WmfsyCO2X
# data sM83NHIAiPhWhl4DOU6HI+QE8Ml4hHZ8DboZwGqApRB+HiAS0oaDm/mx5VlEwdcy9CHAx+MQ5JOh
# data /Wdp5DeOXJxIo07wtwJ4VWD021iQxLswqgHcT8FdBfDsNKWvj6g/8eLOJHsv7P+Gy0c4Ev1p4s6W
# data YCTzl/8sD8hvXbz3fotV7fF7X6iXeUpGqkzP7JWYuTDIyV0D+V8wB/a3wUroi7dvI//81sDquNbI
# data KBIuMtJ85JGoWG8+KiYPdqxmUyv07Nw6kuZgdLsOHDgntZ6M2tU6NPwAvx92HhWNEoptnKo4APty
# data sqMU9+QLkPcFd7ZRQ2+ODjYgX7Np823gsW6yT+UuOIAexLVgbrX4X42krXnx4ejLF1HQJ3XIN5Qn
# data J4bNprW3o9pnzMF8qXr3z54xZlN1ExmpUnVEjRvvOR1GMH2l9jDUhOLd4svqYXfc+J35TXymftB0
# data mNshSh4PJ2uh2eQPLUL+Ww0O0CYHa5vWG8nZN7OpogkF5rdWV9lMJ/+sDImXi+vnh3+R8a4LQ0jS
# data CTr6WRn6bgdGE87I0E5jb28wuA4Anadl4tlRCT83RsGTUnc3zRb5+JnPZk2fLe7mPZPlyec9dqh9
# data zseJJxpSj3i4H2iLVMkukrec5fGxIsedaIsM26l2OB9D3nUEqkY38db5kFPXaxoDuu2yOhKf1xT1
# data uPqxq4K08BXtyyB52N8ip0XFrBBbNOF2GOR/2vCDgLaD/AjeDXrWTrXxAuwO9z3KP/q4WfuK9rKA
# data inY3ysT/RKYh8p/IiwjrPKDk3CasX+AZzHe4zUZmU0aTrJFBsyB+l5GU9Q1IVi/tyOlnBRQpvtd7
# data ZIRI3/Qjw2NI3VNuDxPdultY+chvvtPvn0Jr1sS1vqvZrL55YaiYY9TtIaL7+a1e04kuyxMg5jcP
# data Me7Arb4zsahmB/TtUQDlaRrxH2BUe4pGPQDPQlwJuE+Be3OXJd4f/KdPydC74N8McAn8d07SKA/c
# data HQCd4J8Jbi5A4imZ5Zsh4ppnz5NVj9pQ1Vbw2Jp9Bbx78vT2grAytZ1ho9gGKkBmWIFsIRXoukWR
# data FSyu18TWwPp4ANYHJRpGzjabgfYg47aml9fbwU4VF32hdjCgkaj5ZsE0RFX0mpqsT7oeKuct8jT+
# data qvD9MWpUl5Y1U81xNyNpaY1GG9HhgFxqKP5gB6X8hfT9kSXTtzUlrgSJWDC/oLTgUoFb4fzC0sJL
# data hdj3W0gne4I1TWjlVeHt9wGKyZnk8t/I+9cHBaZ2p4BqDwocuBS4UnAZcOXgcuAqwJWCaweuvJaU
# data ebneU0FVaG5SGvLG25xY1Fhod9hYnwezWpGn/dKIJrQbUazJKB3VbGQ8RhjJu0iSCSOMvqNCO6iJ
# data BIe8IXeggwrmwH+gg4tEAYeN12NHGNfMh5jYAx3ySM7oECsYr6c2G6Pna40JeVqjz/zDxtOp440f
# data enDGXfN54x/zifZUWdNsTIRcmtSXjIWgDZ0G7eo10K52gi6zGkACcWsBPszrhjpBY55AVtaRl5zJ
# data 72XPA0ECNfFz8jSyDofsbyt4QWIAWTGr1zRMXOci9iLvnxtQKC71dONh//AV+MkZNjRK1fryXjwB
# data j/taYJRu9XHNWFFUP7W9N+vHenb69/VY6fGQ3lwQTvbw8cBXagA3gMMngRcBMgAWAMQDLAJwOWl5
# data RkXedX0d9uRIKRG5fU0ynogDTBfp5H3Wp+ItFzUQB61Jv3W+yjLT9lfCSv6j+DSHNnSZfu45DTut
# data imk+oMHYiLcFVBZ8MF0OO/T3k93jdxEplrwz+aD6W8OOaYmQx9CAgj3dI1sQOga+rffuGCgv2DzN
# data RRl3k5fu9VqhnamRJW9vxIpd0f41u/jN0TZ14R3UrS+hDzkDDnql7h8d6DcSWlH3Vpy7drM6X/to
# data /HLDVI9cdW7UxmkrtNL43z1QMWp+pjBLQyQ/1r1+r6bYQhflimll/Fa+nJ+p2W7GksMyuijqzrpg
# data tYYu3W7mVsW1no3fYcbeK0EmfmRG0XE3iz1XTHMC6tE2ZFbMvCr8cowqGqzt0i6PkSXnatm3YX4U
# data XBXqjqHkLi3z3i8NKHozT1amJ+rIfpquSyO7IshDaKbqxDsM4smzOLaO3GHgHp8i/j/3uZh3sWUH
# data Fb1I/AcPjULN9QXYxyM+oF6nzm8duXduPQ6bqs2G8X+jHvmur5/QQX3zrXljNOGPJ6NNBnobDnlL
# data 7WxgyzaqqbKcRowdL+BgcpqjcIiBPK1uxFII2SHvVtjFoWE4FELyj+qR8m49s+2oeqLBQvPUh2jW
# data PkCzWqRZ/QDNkVaaLdqTPjq//YfqyVbJPGk6Kic+srYcbFxtX9D8RkHEdMs+KNyiX4lS6fPrumju
# data Z7xN0qiRh2nhV/JevYWSoIcoGf0AJaNESkbeo+TLOrIeHIF5Qc5dkHNsFcdoVASw9bgMbQRYC3Aa
# data IALi/AHaa2l0DWD3MRlaDW6uFeYDPAswA2A4gA+AmxVWQd7SGhplAqQBJFphJsDntTK0Fdyt4O4C
# data sAP/jS+hDoBLVpCJ7+2POSIlOnGy2fRdQ3j8lQbkIM5CkOttn2PluOuoZmsN6GkAGZ/YwUytaqt9
# data bO2+yP1R7UJmsXoceSsFYph9GV/sBx3SdJ6p8pwWyvu7D9d6zCB66PmGVdoA/oMWKfVBiwJHC4pn
# data lcmgPy+NFqRLQCe+OU9gJtGaywbbNjRPmewwjpx1HQkrLQ/7oDqDEugKbRzJ95pudn9d//66nSsk
# data fiiZKaoSXBw2Ca7B5P2hV7Zg5FVDzigP5ucP8eI5PqrdlGXLl6upn5F4utgthrwDQ85j/tyxVt1q
# data CN9PTtOKa2tkr0lX8+cjFdLIm6+huDu9TlWwDl2Sq2++6hTZHIk2CbTSm78k3SRQ6BmczGuah9Kb
# data QA5uEtjgLt9NAhfca8rq/ba+ebPlv0Vm1Bu8uG9sK3xswz5X3kZn21aooVviaarIM5nT+V1BbQVz
# data 3xakEb0BQwyorXamNLjL9E+hdv/3AuNGdPhhHYx49uV8F6M9pEbNuwr+9Dqoll4CDQST9COCw35y
# data 40dpAVWKvKPaFT5omNmUeDNsKK2j9HRbwTO0XtbISrao5ZfH8Zz+kXgyQoWP2dzbc5K9Ua6A/GPq
# data LkOdJNQoFPDkvAEj7za92yVtRAyRGqPqAty3qsdchrVOnuk5h8clnW5RvAPP6sg/FAaBKccQ6ja9
# data 3MXqsdZGi8suea1XT75M5oRLHRo91VBTL2mU0xG8O491XaZnhXVHxGfUbQ7pTB2tZxtjKZ266Rfb
# data Ix+qQ0DP/UZgIvC4bfXkPMScrt2NSIpLYb/XxTbKqUgtpaVD31X/emWm9lGR5nEClEVJj5TwP9bP
# data 5QF3XQm/s74D0hioazi073wdqY3RH22R279v+LQeDYN+oVnopacFVgk9NYctPSFI/QPcuXLneFY/
# data L/5yLt1cS9cGgL7hi3118V2mcIHTX4Q0tvS5XE5/6m4Ue6qFYR9J6DK5QMpTCTb66UfY0of6N67L
# data FHqY1TOTmDBG569DviN11xCrH/W2TsAFbs3YnjY4ePvDXvG1Xhp07eC9Z+8i57N3a2VlWlbvXyVr
# data nCbT5564W0i7N9Iyy0nzj8HH6i3USXS1RJMEWRnXTMndmqVS1PxHgcw77masnOjEz/TKWySYPJM1
# data m+b1SkT5H9c8mHKpYXxlvnLgx62gGwWHnxMU+1ZqKbMszN9HoQP3rgxoxTqJXuHtz9cGSGtU2Gwa
# data 24v1Mu89goONc2fBXX8YR9BZewsO7BGcbPa1FeWjO1sKpN6krqG98rINgqsN8bv3rjkg1bn67BFc
# data JmJvhd6f3yC4ByCfbwTFxA2CR4DZJO0lu9PNBZSIi3tf6Czo2CAM1hNJm1WHxdj2Hol37YENwhDP
# data Iy0UtKEXbxDcbDYIQz1dDMg/wyD1gbSAq0Ly8BHeMn2e1kM7orlZAnUEQG02KhZq8lTZysWy6npo
# data 6KFId+L/GvwbBG+R0pOi30f0f9mzQfC1ibtZ5i1rHkptEDw9v7qrddwgPALleXmSfnzWStnHPYRe
# data DJh+0DabFi8bs2lbDwnLxJLKes7cpUM3CHIbFdBsE3AU+JCclR65BesDtHqeaTxN66OnXKH0yIfw
# data 4RrChdflLVIs7mp6pvLKTnm7d/1VoWgYqVemd6uRKvO00hpO6aEd4r2+3h7qGmxD+oNgJPQw3oXi
# data iD8rtmeIGPtETy/4h0IupaeuXqo/2NaZP7aG/K9PVuFt9Sjoy8uV6s8vU/r5e/fxiZ6EkmsOFwRU
# data Sukfj/64kcN0W+2cipqzvCLMVmdb+lGLklbzShUaWVET6YZ5N77TdM04cgijP1wjCfHhI7VaLd34
# data O+40XTQin8ej4/bE3TzJfA8c7MzHvTezZNbb3jqvKzP1szZLwq5Jf5buarzAHGpD+YV3/ixEo/Hd
# data 64Wi/JoDa2wM8RHZaDZt7PHWazRu/Oa/rgprxypKVmpH6GzbD8M+qmg28iY0XL/NlSvKaH1JMi6x
# data bY9RO5fQbavm4HKvMMciOfC0nS5W4+Udq3EpudLg7C3XykqoFjsG6+3KdWpLjYxu9C86wSZi/m5J
# data iXOzgz1q3rdWprdte3WedBzy0wm2BfqVKEDaSNtACaGKGjyCHjFHoLZ/0H4ri5wxONFANCMaytr5
# data hNf4ndGo+as1HgJTFMYjn+I/43aPFeReXkr5trehpNnJYwVuyXq3QSUuAh7tnXugc/Wd2TI0EnSP
# data 0JugMyIz5SQp+SMPh0pLmPISQebvLIlsCS+8FhuwJ09b8lyxlGqmKfeMpzPKMy5lkGe+Y6oC9ti/
# data 4wAz11mwiX9zP8gEGjXPKwwV32ztNDkZyfPMcO04bdzNGOlnLYx9gwH57M5IzRiVMSwXBaLmFwul
# data +usrlHknWmg6IW9rpP220siySKBvUvuB2gNfHZioHZpLh9Jhu9XhWlqgVzkL1CoJ+Cjw4VX24MOr
# data mi4zeheBUWxrOiAnfUk3/0bvbImXrFSvjKpt1CDUVphhNv3QTUMuvKrZGJlKtzU+MUbrNR4N+0Id
# data 2TypcOaWuDKHYhTosHUkf7im4ZG5gt0kiY5tlrDfOHDAV0yIY+lYQTq6/VlHgZ50taksD2A+eUbu
# data KFBLnN7mGunhjkAzU0yXkVjc1vjMe9P2RJL5KZ28QuteDFrs3eDCq8KM48dh7SiJcwgevrJLm69N
# data b5bYoSBpzef8EHsvgcuYIpF9L2mmpUPw2RalVNH4k2R4p7S95jlJs4RzKDsYGaRltiz1GFRGT+Ya
# data T7Efq2vvFK3GExSGK4JXgZuAA2aDTH599XP8OQi33cJ5e/jJnM0PKID8wxN3U0MfqtlvXJy3DwA1
# data MXkr/m0ande/1GcfKvWLf4tJ5XX82zScd0VwKBjHo8CCO0GruRaphClzCO6W4safMFNsZ2aTVtYz
# data ehjDpwY1O7CSOjv9I0PimhU0cOiwoKjnNNHTA3aTszU0kSNSFmaFpyDbHsUH8+ca7EM7TV83zQKu
# data 67zlUC43SwV7PSXIHGQtvY8eaelVNRiYcZ82SrmrP0j06c320gCtRLf5ukO5J8ymo+Izv1B+lsi1
# data nU3EFwG+9qat14kU/AdZ9aDO3kdlnfIOUiJdOot3ghXpd7OTPiaa/EvQ63NjbudcHLZV3fzLmus7
# data 88jpy4PVHjG2LaepANAAnQScjsMcBOwpDwjROma0G3Zet9fvMy6SP/UcHifVl0aaTWu6PryF5Yeu
# data k0/kkB3to28unHJNjdDFSIQ+nYLQ41EIvTIJoZkA5D7jzJEIzQWofhQhYwRCTtsGQy1O73Xk/hon
# data Lc7Xhne41v4Slw97iRn4cpw9xAwWuFqyT0DN6wq2NZ2fL9lWwJthRHuNKBZwX5S8t0zqWlystuMr
# data alz5b1uU2K0YNZ5G9mW/2sU1s3YhHa7xKKj2zoWCuJvDg6byUlg5BhfTnXZ3q7Vcsz1rHxjZ7Fro
# data VqZotJOe5n07cSdTJm+xZ+lOxV2yeym4c6qAKQMsWUFg3M2f7XDjzzDyMAswNtu9ie7WwC7y7GpB
# data K21cLy1tGgq9aDKiVHLzymHxP4gRxuF5aPLgMsIRHwHd1drxjnsi31LXAq86FB3mc0Te+hPqsGuR
# data cofVcTd/ZHHjj/fqYP8qM7iWzfZAo/JNEdXSMvyotBiH5Leu3Bt43XKqW1ImEXsE5nOjpDju5vN2
# data 70YvF3vjgX6Q9fXDIdIPI6XhdKfs7sdiD5y+S7vG3byQx7Y4KNDkyka5F6FV2rhRsSfyMZCDF1Zs
# data bkJ5HKRWNsq80BRIHU5oH2EckUdykTk+jpfAPCL5SKwE5g1p1SZoFcwZBWnVL9CqX+63KumAYUej
# data HUVada6qr1VlhhN/kZHJAbokdvZl37UoJb6dEtNHjdclIR2D4z3qoY16WaddR3WL1E5zU0YH1n/S
# data VpB+qCbu5ilpBS9tVslBbssO12xriomVNUfKKsA3NXZ3o0wuMTrs9of0s1rBeCZV3ijDEOPhXhZ3
# data s8LtsPFMHm5cJ33N+Dr5Zyn1H0aUxxuHpXLG1/IuNjmIYygYT4quXT3pkRFl0FvSikaZG8ErFdv9
# data ep683h04sjpSOjlM41xPevgx0hKZfdlXLUqFb6eiq7LxuiKkwyv+UZLzG0Un2yWdrLmpoBfXg9Ra
# data uRcwJ2rO/mWn9xo7qByH2ekc9TNhhXZY6KiT60eEyXWPXqNCY6M9L12AGtuMkXktRodOieEC9Lc0
# data rC/cVEd7K0EW1N0k+yn/MLqxEL/flj8rShg9g2t8g8NjNdf27N6tcrB+HnQUzMMJIxByALg2EaFU
# data ACJDbOtgzc75oQH56tSHa5z53ckW91QDDguIZ/RjKuiyV9Q6WHWZtpfn0GG7GqcyTs1SamejhLbR
# data utTQw9Aw5D1TYBpxI6PAIdejK2sqeWeYz2+pYRX8psUAGkIIGnVVmPQ+rM2SbU0z1j//VKdWpuda
# data escfFPyKFDWRvhJfqQ52aSDN6LaXn5LopS2UlG4b96KrgF94+YiEnAmSybbS7aUTaL3XeLqteY5X
# data mFQ3Efbrcl3o74ye9o7goW/jQEb7U81KSl7SaXqi0dIz8vK+vpkljPY6otZckuo3qyPPM3o0CnhA
# data TtrmArM4JpWswc4S7x/kjSepEvHmIpy3yPgRwOup83mbNocEm8ZX2RIr/5NbmA4AEH55R01B3hZD
# data aC4Ot2lcbbOjPt4rUoo6ZeQJaIfSOFzuAvscV6hlUR7UQiD1h3o06nrdSP4p0EzvdPxeT/SD+IB1
# data Bmhtq8MyaH282XS9owD283eZT1RHfRDa4Y3QXWacau/e6VMG3T4xxVRIqb7fIFd90eKuypn8keqn
# data xEUqRr+7JYZ1FRxmkHahSTCP/Y7fraWP30VOzlqmPBHRjRq6RJD7H79bSDlrS4do1JqozZGuoFuQ
# data M4UZa6D2+BjfJwSvVUxLbwQyy5pR+6pg2swgWn/CTaJzFewnScrosKFaot81z/YKHQzaB/kHL2SN
# data VC8pPe/hDnwZ3zBH3Gmhu7FrKGhR0WJXwXGjxCwLf3a/r6iHycvNpuGdMb5Q8jw/8vvSyRYl7LMp
# data +8jmmWvcxtm23JCO2SPRyXQftLjRklJ3PsbHTtdpCm2w03/GS1rcFB7iu3OwZ3ewaZHa/BlNH3fm
# data Ww0jeVnpfHKvgMC2uOH5fEWLP+oxjRDInTQVLX7g9xb8wmPG4UnnDXN4eZtDvAdPt8RgMtrSUHIP
# data lxp8xep2Q1HYGnWzeILda3w5j/XTo1WmuL2wRxnxQtOC+WTGegHXDm1KBH/5zBeakmK9goc2LYp9
# data oWnRhDF7wDcB4kYNbVo8itFh/WdqdLdtNQ19kbHAqyzqjpa18DHR2M/eoHlcisvddQWYakFqeRGe
# data YFM6C0lAuqspWQld7sxTbWPnBmilUBKM0AKvsXgiZabn0Xpc3gijssHLQ5fejOk5mqG6Kb5zNH46
# data Nfz66l6BXx/Q+d10V4W3w1dqh8F+99U50jClbmd7V5arTqrf1a5YgMtkpXOEmEknheZgid7iaw2W
# data 6ne2lS30TD4pCBDb5++C+DmCluQNkVh9rSGQ985JjZgXYvv8XSFm0/kOXHalQebrrIWaZrvxQ0A/
# data OQtxu9oSFkQA7x/vkOtJaNaCidpHdG4Qc6RjmF5augtGj26JpKT6QUVIWTTRGfR5z6IJFUUTnXQ+
# data ejudr95e56d30HnoHSHFRTe8yF2vLN3efitjcNGgUrrtlTRYv2rplt/kTiDd6bb8F1Hy7/wxQUAu
# data pbOb7Oej5GNCFxpUGgkuwi6iy2Bn0RWwk+h2QRglS+Od4DcmfnjppIgCvhPmfM8tnDocZEASSAfW
# data +GHe3egnQAp8DCk3AJrEVZ9uS0ub3WQHvNGc59Rkm1rA023pLwJ2KmDnlTWh+cMAk7OWYikh3MiK
# data pZRa7gUUS/vLWtrzaU5NCmhHRN7sJpv5pLQXXuyjhZT2d3r+U2mPA21yoC0XaJOJtMX9L2ibArRJ
# data gbbNqbObJCJtqv8FbUFAGwe0fZ7q1MSKtI35X9A2BGhjgLZfgDZapG3o/xFts5sooMkOSsNQWlcy
# data 3WafIlip2tyPqu/ulVMJqUXWcn4Ty3EtjQx1eNRhYlETlptN4wTZFsetFXMGl1rCgYIDhFxLyX11
# data IB8Fxy25YhoJDRUOiyk0+N0Bz96KR8KOgp0Vj4KQXLC34pEQDXiDSj22xAQPKnIpjQl2KXIujYlw
# data LnKCX6ciz1KHCM8ix1J/7dAtjkUO4HpscSiyF8P2RcG8v9YO8jQH57fOrXbTM20oW15Ohbnphugf
# data 2easlenc9YO1dBvKcgdZIoVVGVbvMInOTe8UkN9aV4X1GFaGzEJKb9sWPZsqcwslchO31c6aLUht
# data NABl6g4DR1aIBTZl+mSQac42Olb/TK6H5JW2ZXsVehym0OGAKa2b9vaYUmpw4xq7i4hqUShkRXaN
# data a2wy+BboVQWEZzRxeW9GN0NoRhObZxZdJu+2QVZGVjw6nGpcQy3TVlyLax4q3XdtR4w7T+S+UpKr
# data BZz5y0Dmk/NSdU0S0AA/zFts/AC0w+F5rsZheTugrPfUx2AUGwxSWBNjwoqvVbTQuCSWPLfx5cmT
# data mzxtjLc/j81Sn0dBnh/tMVyjefJM9GrTax5vPLazrWsRUxbK72xLzX5Zu7PtizSurSj5bSjxRwAm
# data JGa8YtxFGGMGYmMmfRgNnJcablR6hBvj8+bB+L5kfC2VPN8c1EQBdUrxfsfxxsLU5cZjqRj4cRDA
# data IshzDKh/yThCvE/0WJN9Ksl3rGlw3hlD+MfIz7GJkeOxs2AXzYyeBZyBYR/l2CTzmAXy0bHJPs+x
# data yW79rCbb9eOh1OVQOtQOFCjzco2L5RHGEetzjbXgL1ifARy+zKiUjzfekC83VkBt0vXhxpi8eOMH
# data EFdRvtx4A3ARUBi/fpHxA6DQoXwE9GMUyK/lRpw63qhM5Y2n8qYad4H/NQ/iH29clOptZDyGG70h
# data v71HsFHigUEyeRt9wbXziDAu9njJuC7P20h7LDbuyMNNth5RTTZ5GcapeeR+0agmed6bBqZslsBM
# data d4mn2ooyDdDuYmiVockttRikUzjMQHKCjmoaD/ES8HPg9wO/gzg7yXNidZNTXrn6F8OWpsfznPkr
# data TTxwFlaM3/x5i5O9Bkom+aaUnxA2Ktc0jcs70eSYl9/qsBeHI9AibK8Bh8/yKiXru1tIh+nXW7rr
# data 6a29WV5ab23knV6X2XtsS314d22H6fytHpPTl6jmn5xf5B132CMDuAEEuVm+F4G8yVOl0sfIs4zi
# data fbZtf8yzbQt54oN2hbLDJDSF8cpk2ichmT6h5POnrYDyjt8ip5gzDNiH8oadGDKbjF2Uv8LA+bY8
# data cedZNFJyGYepb550kQe0Gw61FYxxFp9RlT7mKD5dPtSGXhjBkxM56EnsQ+7eM5u+6zqsvmXw80Cj
# data bxvYO61zrgqlxbZt2mQ0rKLdb2qHdo0gfQrBnvrVAoI97oKbDwINvMNU0WTbVjzTdo9kdwiPSlyC
# data fXha12Myd/5kfcfx+JUd0bUXkX/kXV1BRZtmQUfy8QbkcCS5OH5CCj3qoIHWMxXuoLutEpB/Zd2u
# data RjnDNcoxuXmpw9TaeKpe6vePeq31+euEOjW5c2QVeVL5dHIAv92ssFOY8e8dptwmlrfhJ4nnaWIP
# data ThTdUQcnxE6YlqddAX5Z8myPk21ofrB7SbR/TQkf2X44tMptbCx550x8k8Npk3oWr4saW4N9kI/Z
# data NLVrdTSjfbsGDcPD1tQH8Ib6UbGj7pW1Xv3TRezzYz0aTfbrw6zPs8ltE75WSlWtU/d6E1pzCK3P
# data J/sCrSxmzZxjh8mniZynrnXzmE7eHBHPR/sWqcuiRounVQPqyemjlXt/Fp/r57cu33u0reCFfFPm
# data 3kdgX9Btj1DpLhn6dqcMycGtA/ciwNcAJwEOAewGqAR4AsAH4HmA8Tst5wz8YNQu7CNPs6ZVXIAe
# data /vrWVWFd+FzewK/UnhNctp+DUTsnjN5+rsFu9zlBCa4juF4Q5wAgBYgEYLa76lz1pJ2auqvCjPC+
# data dr6QjHwt7ZRAO6tvYf3Bg+RpxjiDpcVXQQt/uM2W/vassjw/2Wh+5iZD+xqk/kMMV4UuV1q8q6DD
# data FNsYs3+LsCS4N8DbsEVYGkw3X6f/CPA0eFb0muJ75og87cA78qfrsc/Felz+Y73DfqS8Ux955Kpw
# data eDwZnadv0nSbAZfeqJf6twBep0nbTe7Da/z5qrDZ1avas0VKxzUz1ArtdthXBPMynRY4Q67rMCka
# data rwqrXPd1FrQyPiu0EuDLRFmHiYLYJSRWYMR7t+JuPuXWYWq/SVo7og751xjQ6ETxJoQEA9JP/8yx
# data XAY16NQHDQ76qHZTrqT8SkPsu5vdULk3P2sbaPrkvfvmZ9fqo3cYyOluSq+JjmxevJbsgif/hkZP
# data EcuaaCBvNKStRXoU8GYdht8Nhlg99rbVTdc762aBRizT4y2ejTTN6eT6IP6KMLqIcLgC1mlad0WY
# data VABaeSgulpbSZTIPu9J1anSnZA0qf1dNzggS2vNbF+7lyus8ukxG8UsWz+7Fvlj32h+ftSGVqn0e
# data ubEtCfs8zVtOkB7qXBOd3xq7d9pmNCay+afVZD5o9p5reOTFoZVXhblJj1SR+zJf0YbA+nigl5Q3
# data dq83yAny3yb59kp+62goMXiQr/g9lk7TdjGPz16/beSbCkP2+m59VzwNiu1V7YMhp3TQsKpRvCXv
# data ejGvYm905Yjd79yg0VoAJX9VuOFCUleKqd3V/nqbgPz2juqrwvcujM+I0hVaaTDMwJukbmN1H95V
# data 4XOXkfdKfk7EvQo4FS4Bu/158m5Ep2m2GPt9NV1ecg9ro0uglXKNmHqqOkiv0EmgxtrqQL2tzu2R
# data TpNDF4a6DleT8XOpcVEqlPQj29S9rXurgwEPd00rIpgV1VcaAvDJBoSvCpNcwqyluolPCN0Lx0Ir
# data Iu8MKgwrp0sokPadpr/MltsHbAodoI5fzYfbClRskap9bbXyiGLi4UYd9Ngr1QFV0ZXjqkP5vnZ2
# data TLOUe6uH8NHOwr741mmh1rZfFc9BJVTHNUvl4/VSsS3zxXLC7/Vyg7WUr8S806sjtkqC8tun3uvN
# data P6Y9aqX/sJhjQvWEbZIx+e3joY3DMMlxedpEa46PxBwjqyfp7aGmYdUTy21KnHLxKFX70OpxZXbF
# data Umhdujm8DBVJH7Ev7jSlmB/dzBUpITbRjEexfGSzpnAwYEqrXXyddGReqFqpaql+Fr8T+qmD3Amn
# data X6NWtQtVnJjWWrUrVjrlQzO14GDjeeijW1UoUNXaUCVVfdL4E4SvVTnppWNtSt20TOMputMUYpbC
# data Tprih/CP8O48+ffN3yzhSf1+5pfdiSwjGl9F9KpGrOhtPVWFWnonfd6G0mtaa6rqzWi8tFQ6dq36
# data DwNZET6tQiOlNdEwY/ZXkZuzdpoxg3yxmYvqMLndfC+W3OZDbvxZo85sxKig+WLBnx4JjRQV2X7K
# data cYOa3MlV0/p2Fa3nyhVhTjo7UfNGepDYBXIzfddOZw8x9jqF73yNTYmtfkzlmmk+vDQsUKfQr9AG
# data VkgnBuk6Tbe7SX8vqwou9xyV3760aozePQ+NzG9NrnpadBOrXpoWUuU1QckHA9eP4r3CxgDW9yLW
# data E1VkhCfvkfP0yDXgy29/rApDj2zrJLNpahUTwkyYXOzGTymhvVW7O03vihJkYlWknoIRCq9SlRfn
# data Dh2pag+tiqqkQxlvVYmqArSFiZFQQ4GYd1iVWq+AvN5VUeWOuZFAj1eVbSjrHVWi5DW7bSeqIeeL
# data Yk6HKu0WHJjfrqjSlAVPl+fWSU9EOjdjmjFQQAuuogIn1TkEqtq7KkfxMyo6TE43sO8sXdT0me9Y
# data binpMNU1YG8E2tXJG5OmM3zfV3quVUbvAYyP3XjBJNz22H2uwZ11/1gJK6VClBnfVz7Gf8zL9CBj
# data beR6kK1M3jVyZiT5usL3y+uengsaMTW8flou1SyhZum+kQ0yU+OO3T1Bx76jCJyuU5kOVZJzfar2
# data fZXTJPmtVZU/wZq+Z/fu3UqElKk7ZGg5gBrA3hahw+/L0AcKhDYCrAT4aCtG8TYIqQDcAHrlCN0A
# data OAfwOcBOgNkAvZarv9AJgA8B3gAYtUWG/KQI3ZUgVKKXoVUAaLSqdUklmTMw/iCvt6+eDLJ78ouq
# data akFL7gwmz51+6hJvZKiM2m0J/7OL9MKsyi3TNLuDxRl8WswRU6nVE1mhrdRsi4DZ8U7HdlhTJkOp
# data M1dHQ86xvKCNAvy9Yu6QSn6rDciMQLFcMqt2iuUOq4zg18Z2mpZ3RG/GvDySpGR0HIC1h+bzW10r
# data fUTJ4FS5KjbyDvamItdDHTaVZDY+10EVMaJkfKpjvsSxyO8Heyi/e4/DCKqczD1hz4m7xU7NnhSs
# data 8ZISSdmJu/Y+xH/i7uO+ci3dzNBM6AU3RucO477WSIky49c9f7o76CT1ihG/iKffnjQQWXFhDyp7
# data w/NjkODf7aFL0YhO09COoy1Se4bHPGugS+15JrjTNKiD4TeryTtova1H93DlO9SK8qNRva2H9vzm
# data YTZFiqtF9Z4s90Gw70UBzxmc9HTja0B9h0DzXLmjp6J8QaOEKhNnfW9r2Z4rDc5Og3W2pd0mO3Eu
# data Fu0ZrMfj/3Tz4gfpLe/NXTJg/QQeh2Fya4aW1vnyNtciydMCAZetU9vXEdpz7tGesYekHYe0QrX+
# data Qq8p+TNpCwP1HxFY8iQNfIcEsm49u0faopB+3KKQEfx5Iv4m6JuZe46Ib+++svdSPav/oF4KpekF
# data Iv1ORqvao/YwW/Y00or46JFaVfuEPbQWh/aaNn2m5CdAvteFEJ4Wz3dVdDF6L634hske8oZvr2nN
# data Z+S/8X09hBtmVPeavD4j9+BRyHynF/WwCF0GOMRavmtKvmk6LGtMxsKlgek52Rk52UFZ4lfRlySs
# data CMxMWpaTlJWNlDI5ROQsnpC4NCU3KRMNW7IkUTksRxmsDIaE+5g5aYlJmZk5aVlBaUkv/csEdPvz
# data jWgM+Xr1mJcSXkx6KT0zcUz6okUpC1MSlryQm5KQnpCCxmQvzRizJDd4fGBaQnbK8qRAkhP15VKK
# data 5WZlA5GBi9IX5mQFQhlAkxKiMpRoWJYSqMtRWkgkkChH5EviORaiLF6UnpmyOCXN6gQNyyFNykGB
# data gQvT07JT0nKSAhOygcyk5WPScpYsQWNysjLHLEhJG7MwJ3PJvdZb6smRo8ykrJylSffj83LEWq0k
# data WH/kqK8TArNTlqakLX6wf8TPr5O6M9OXWAIPJGaniB9+V8pR4IPRlq+oJyWKzbI0m7RWpCBH/q9y
# data AotMQtcOF6iQP/yOBEc1AS1Jz0lMS8qy9E5fACVmku+k3x+JLIhMSU8LSn8pDfqalE0GJTAxx0rq
# data A+PxQDhp0aKkhdlZfx9RK2MFkZ5bkk3GLiETCJSjJZCKEnISUxYsSRIpsvr7dabYQhEpJwMlLIQy
# data E7KTUPJLE4JRWnp2yqIVy9OX3GtMILRkxlPB41+YETdP+3j0nDkvPB43+zE0TRuGlqanLyc/i9BS
# data 4EmUnZnwIsp+MTkRgikJKDlxSSYin2tHMF6LoL4F5LP2WYnkJw9+FqbDmI0fS4IL4QcaujSR4GaM
# data TUBJWYlZpLxFKHsRxGXDuKNE6L0l6QmJaElCTtrCZJSckJYIbA3xaUnI8kn6wMCMzPTFmaS3oZug
# data JIixjGLgkgTI9VAokHwpfkW/uKycjIx00pkQTzovHUpMWrQkZXFy9kNpyxOWpECbkwIXAhlpSUuy
# data HozLeikle2FyYGbOkiQS/1JCSra1MiBvAczIFKD8JSRGKS2kK5FYPaksBaaMhZZsyLEUJeZkwrCn
# data pyHSeML5hFvFgYRRXJSSlpKVjAKXLcqaMwPqWpqQC1UlpmRmWabjopTFll7JTkeTk7OzM7L6gpZs
# data llxpwGdkXiVBV1gLISEUEhwRjALTUcPrGxu27KgvX4v++kJ37XAV8UEcca5Xbbz+xgbi/FW0CaaH
# data 7saXxSLbpZN3EGoQqotCSDiG0EwNQvM1qOCsBtXik6iZnOno1KLt70Sj5MpTqPnXaBRxFMBmKqpw
# data P4NyS6Za8GsBX3EcoVjAfx7wqzQo0vEkQhTgt2pRzPpodPgfp1CtMRpFfhCNeump6KLyDBrbh18B
# data +G6ArwX8BAAd4HufRBmAv/2WFjW/HI1uHD+FfuuKRuvejEbvdvCoZ8QZdKLYil8K+H6APwVwFwJk
# data A/0hJ9FMwK/9U4uKFgP+uVNoH8MjtARoaOTRoDFnCvz68NdFWb6xEg64iQDRgK8+ifbhaBT/sxZl
# data zAL6L54C+cSjjPBoRF3hkfv4M2h+kRW/APC1gB9sxXcHmHsSFUH/FZzTotqJ0Gd/nkLf2vHiN1+u
# data fccjbvKZgoVvAT6qRSge8OcC/kgr/b+qUW0S9B/k/a0G6h8O/d90Ch1y4lHk61p0q5ZHP2vOFES9
# data acWfCfjJgO8NuPEARYD/0kmkhLGr3Qfj5xiNgk3Qf4Og/RvVyOcgjzbFnilo3WjFDwb8VYDvAbjP
# data ATioEXr1JIps0yK0HcqAcrToNHrKjUcFK06i9R/waMisM+iVDVZ8JeCvA3xnwH0SAEUi5Zsn0W+3
# data tSh+kxYVXNCiSuY08vKA9jOn0OhSHq1/8gy6+gbgRwK+A+CXAL6NxsKDN46hyPdOotoGwM0EqNKi
# data b6Wn0SRPaP/jp5DdBh59/dyZgsHrrPgI8LcCPgO4MWQMjqP47dB+GPsCHvpwnRaVKk6jw4BfsekU
# data WrKKR1cWnkGjXiPjV0veXUdoN+B3QrsnA/6Hx1HBx0D/ZS2KHAxlTNcihcNptBnw6z45hWYu5NGX
# data KWcKXNc+gP8p4N8E/BDA/x7wD0D/fQ/99xXwslSLlM6nUTO0v+jqKVQXy6OUdGh/IeBvB/xawD9+
# data XBx35Av4PcdR5GeA/y3gP0rGU4NODgL63YH/2NOoK5RHv2SfQfL8qbzcN+rVEUi1aStSqV3nR25Y
# data hFW5x1nV3gN05DOttErl66jy7PhClXxHonrk3WGqcfveUUWU2qoKTk5TTezMVU2YOEg17eTrqq1X
# data n1ClPTtUNXzFLypj2RTV5NrRqs2TdkaO+3KSaqz7dFXhjSdVfs4LVc+vWaL6Zni26g3jCtW8f76s
# data 2n4sX7Xy7mjV1z95qnI3ylQzU2+J5w+82sumPLXjuSkVFeyUSbtDJ5MyCC7BIXlJHpJG8EkcKY+U
# data S/KQekh9BIfUT/BJXlIeKZfgknpIfaQsUj+Mw78EUjYpk5SF/o0hZZMySVkVa59RXTySoLrikaUq
# data PLpSFXXpFVX32XxVUke+alNvvqrnE1p16bWWKVTW9inZUydMeWTfscmvfTNissv7yZNCV2ZOtL7X
# data pdqY9NSULdenqaoXfzZl5AwfUrcIxE/iSBrJY6ETodU7jhlGe83YKLOaL3t+Nb7y/JYtSydXneu6
# data 9cu3n1du3rhqybMzJo32UvSnH1M0w0nltgzLSaQyG1v0vzSOtMU6WC2mHrYI/2eLe71ZJ5Zi/1aO
# data 1f5X+D5Yea+MPhxH6mHr0M+ifpaUQfce73m/p7jn/5SOMDqU9qV8KWdssSFUMEVTPpQ3doLSoSN6
# data f+8JYZ1ZH1bJejPejBNYCmxfPf1pvlev1YZBeaE4FPtCJNO7sMe3549uJ/ZYtyPjyPxPaS3sWdYz
# data h9Eys5lhzCx6Fj0I7ExGw7A0S49lwph5eC6OxuOwmvajo6goygUsITaStJEOpkOoEMoZrKV93mL7
# data mN45Pc49hu6+tv1tDPrT2G8MVveMYxJ6CEUz79GkYcYyLNCjptX0PCqamgt0zcFaDFTRhKZImhEp
# data CqGdgSqa9sEWS+ihe3f2LOiJ6gkRe927p3+//9txttpjPXPocfT+Hi09mx4G9Fj6ZCYeRA2iNGDH
# data gmXpSFpN+VFhUGAUdhFHJxgKYXtPdvt2H+96v6u46/9kfHBPS/fv3dnsVDaJfYLNYsPZRNbQPZ7N
# data ZDKZEWB5NoOVMBJmONi57Bw2nolnxrFadhltsS/h5XgxzsFP4kV4HlA9mB5ML2QWMFHds5hBTEh3
# data Ap1Au4LlwM6EHp6Nh2ENHot/7zJ0Qc9aezWYVmM/2PpH4pB7Y23hZbb3bvfO7jnddPexrgNdTmK/
# data Kv/THO431i+xy9nF7JPsIpa0EfeIrWSymHCwiWDnstHQqnFsJm2xI6yWZ3gmA2wOtGowNZhaRkvo
# data hfR4aMX+bi2ejRO6Z9HDqeHUAjqeTqASqGEwXq6UKwWcBJzt2E34eSy0iLRR5B0qlCJzNgTmqzhb
# data gXeY3iyYWxe6S7qzukO6vbudui2zto93SDsRg/4t/xT2LGZymCeZRUw2M5V5gkmik+gssOHMPIa0
# data hYzNCDqR5mGcBtMhPYT+DCzBc+loWkv/3r2AWkCRNsRbaU+A1hFOFLlQ5L0+viOc50eR+Rlm5T2G
# data yBwggus9ZRrXPrZtZ+uC1qjWkFaRB8H+t/mv+5pZY6bNBzrXdGo6ceedjvMdBzqKO1Z3LOhQd3h3
# data OHW0CH8Ix4UdwiNcobBMSBBmCSe449xo7hMuSjjGeXEhgoLzFhyFg9xEDgsHuBZTLPe7aRpnMAWw
# data Aex+sJ5g93E2XAq3i9vJTeDe4Z7mdrA72FFgW7vCujK7epkeppsxMl1ME2NmaphbzDkmqus7+jv6
# data CthZXVepX/Gv+Db+J+7EW3GLuZH+ku6gt9HV9GX6C3ov/gULzFvMt0yC+QYzy5xP59NVYC8x3zCf
# data M+lMO91O38QN2ITr8Zt0G/0zvYV+gX6F/pr+jG6l4+hjnSr6LnWXukhvoitxGr5DjaGKO5up6/gr
# data vJn+iz5KHaV+ol+mr1HXqI30UvpP6k9KD/YIvZtuwUOxPdg91PPU49RZ6kdqChWEg/Af1G/U73gI
# data tqN+oJ6jzlCrqO+pw9QG6jHqY6qcOk0twRfwZOof1Hl8HgdiA14J9hT1LFVGfURNwpNwHrWCOoQP
# data 4TpsiyvwenwSz8Cf4hfxM7gUv4Fr8XT8IU7F7+F1+AM8H7+LX8e5+CWQBO+zHuyxdjm7v/1R9v32
# data 4vYSdiRb2L6GjWCXtSe0z2ovZooZd7BFrIxdy8awI9io9tXMasYfbCHY7fg1nIzfxjr8Kn4K+Nci
# data WbLxVJyEn8DhOBHzOIvNZJcxy5jBYOcR+cQuZMezZCYvYIfDbHajLbaAKWCkYBPAuoIlsosDu7/1
# data X8l+NeMH8j8K5P04kPsPyXxxDXp4jeV6k8w/dHwvjBUOmcJMf7br2ue0O7XfaTO0HW97vw3mMGgJ
# data D8kpMifA9sl8qvuPruNdO7oKu5Z1JXTN6orqCuny7nLswl0t5t/N582fc+ncfvP75he4eu4V7muu
# data kvuMKza3cnHcXU7FbeLSuDvcGK7Q3MIN5b7iNnN/cUe5Pdzz3E/cy9w17nHuLLeR+5P7kVvKTeGO
# data cHruD243F8T9zg3hlpl/4J7jeqke6jbVTRmxEV+luqh/Uk3Ur5SZqsE1+Bb1HXUFOH0vbsRfAm+f
# data wx14G67Gl/EXWMBv4W+Bl7cCN+fjS7gKf4Pbwd6kmqkb+E3chn/GW/BFfB148jdshxM6Z3U+xkZ1
# data hnR6d05mA1nHTgP7D3Yl+wiLO59lK9j17El2Bvsp+yLb0nGCncR+xOaxqezvHaOZ0cxx9hP2DF6F
# data v8eH8Qb8MS7HpzHh2/PAlaeAL8uADxV4H36GPcaWsm+wXuwhdjr7IXuQfY+dyExkVrDr2APsB2wA
# data E8DMJ3KA8WRs2HfZFHYXG8u+zuayO9kJzATmHeZpZgczinmf8WBmCa8xyczbzDRGxzzKRAmvMk8B
# data T8qBt4twCbOcWcyMZNxpd7qYkTFrmRhR/q5hIkQZvJpeTfuDLQRL+G+qyH9JIJmzxNWGrC5EFs8D
# data adzSvlCUxeNpIo0X0MNhnXy/fQ4djzlRFo8DCT2bmk0NAzuLItJ4EDUTVhaLPmDRBFxAFkdRkVSf
# data PA7BZHUhOsHarnbTybbW1iyQyN7/c5ks6gSG7k7Q+fZ3C6yJzWfb2XS2l7bYNvYFtpVpZeLAqsDa
# data g73L7uoeQ1tsD0jKbnwVd4G8NAM/7RX55y3s032ny8gYuhqZX5hjXTdBXu4HvaWSKe76i7kMkvQW
# data hbubcBP+Dl8B/tqKq6ktIHe/BP77QuS0evw13ox/wneYZqaFbqGHgmW7GPPczgsdWR2+HX/CKpEl
# data hAkNTAPzDfs5e4N9k/2ZfYX9jL3IbmKvs2lMGvMV2KPsHvZ59mX2GnONeZw9y25kNjJ/gv0R7FL2
# data CFvYOYR5jFnW+Q8moXMKPYX+jbFjfmCeY84wq5jvmcOMHu8GfiwHiWmLP2ZOM0uYC8wp5lmmjq6j
# data K5j1TBlzknmR+Yg5QZ+gizuO0Qq6sCOICqL+oH+nPxHl53t4Mn2eDqQfoQ/SIR0GykCtAEk6g/6U
# data nkTn0cep49Ro+hnai66lD9HT6Q/pVHoiNZEqFA5QAdR+ikhcT8qT2kfb0O/SKfQuOpZ+nc6lJ1AT
# data qJ30O/QOagfV0ubB/d4Gq2Dbco6sc++D3c7JOR33KPcq9xRXwhLJPJJdzBVxxWwx6w5Wxq3lYrgn
# data uTVcBLeIW835s/5sNjeVK2QLWTewUrAFXBKXJeqJ4ewTXCKXCbJ4BFiem8dlgCwmcpnYp0U5/hJI
# data 8hw8mIlqC2nzbhsuymHHtnEMbiMSmMjeWSCHJXghHi/qvAsw4X+id/eXyS5Ej2IYJlSUyL739gWi
# data Lv6AXKZ7T/Ss6VH3+PTQPb1ML/NDV5J5Xqdfx9uCi5AlSuqS9qz2kHafdiKhcfu9uUFkM9ge+jbd
# data TV+lu+h/0ma6ht5L7aU6yVpPbaPeAivQJjqfyqfawaaDbaNeoFqpOFi9VRRZt4eCbaHt6WPdOtBa
# data nbub8YFuoyhbQaqCLkE0h1/oc/RNq+7wLd1Ab6UvgbbwDf05fYN+U9QO6kXtwGA+Zj5gTmOLzZvZ
# data v0SeLTS/zIocyy4z/8n+yC5lpwC/6tndbBD7OzuE/YF9jj3DrmK/Zw+zG9hK/BlI4k34N8qOqgOZ
# data SfSJozB/ruE/8GPsx2w5e5pdwl5gJ7PnQTL3yeVTrEUul92TzAmdfZL5ODsaZDKRt7Yge/tk7qyO
# data g2xUx/vsdGY68yFI7/fYFWxIh0yUwevAPiSDifxlUphYsER222AiXYvw+0Ius/MBWezBEDn80j1J
# data vAs0DCKL+2Qw0SIelr+rRQ2CaMJuTLGJSN1lTKEpnA6ns8heBmRvAZZiInOJRkxkMNGH70tfV5DJ
# data RPvVijLYshN7v13cg9Fj6ZmYxRapa9mj/judnvAgQkoUiRYghNaiQ+gS8oNVazf2oNZRNymEFjGH
# data 2IdtqORhi1BBcLf2yeC7zLjg5nC3YAyGooDRKZZlGADM0BizHIdhQoh+8leLguUkMrmNrZ29kzPH
# data sqwFJLSNHCGJRII4jqOlUhZJZZyCk8lknEzB2TshxNkrEKeQcZyTDEGswvI/j4JzgjSFQoEgArLI
# data CL7FSKVSuVwOSXZ2dk5OTm5ubkOGDPH393ciGCIOkAWZwOPg4ODi4gI5vLy8/Pz8qD7j4eFxv7x7
# data RVrKgzSlUjlq1Chref+hXsg3evRoQuR/zvcQfYxoOE786Z/Z1dUVMkdERPTPB+ZePkurgE61Wv0v
# data yrvXbsjh4+MDLREpZPrMf0GitM/8F/33YHn/qQv/c733u/C/Sx/zgPlPHdgv37/twL+X96870NpM
# data ucLOwcXNSzk8aOwk7YTxhN1IfhLlHxwROWO+2EH/LvcD0U6uHhA9fgo/w+/f5e4jCpoo1uAzKnT8
# data jK3oPq0Q7eTq5eMfNH587f3cYuYhw4MitHMXecDAS++TFzOzf9Dhnvep+IwCdC9pJoS230sVQ7XI
# data QRkseou276ut+01bCZLiM2Dpl+/d21UzONq79mj2+tq2Md/Uxn0rPfbWsqBjRaonjkHaMc+T7xy7
# data ML/y2IVPThzrPXv52O03Wo+dM3HHmQ7n433/DwN+JOBHAn4k4EcBfhTgR5FnSYAfBfhRgB8F+FGA
# data HwX4asBXu0V7q69eDFIX7p+kXvJtrJof8bT6Rs1i9ZNvL1cnGFaroUz10rASdY2iHObMDvV6xW71
# data iZAD6sHpR9U9J46roT51wYEL6lHTf1Gv7rimVn7RpN78Tru6dHWv+nIUowFaNC/H22om9zhqkj9w
# data 1Vyc56lJsVdqOgx+mqQtIzVvLgvSzHs8TFMeFqFRe0/WBA9Wa6YNmqrJ9JyhKRk5SwNt0Mx97hnN
# data mdXxGsPeJM3z11I1TyozNBULczSTqvM00D5NRuVqTdKzr2p+tF+nOXp6vUZauEnzjylFmtreEg20
# data XVOzoVTzwRN6zSm/rZrB7ds17369U/Pojg81nas+1kC/aD6buFdTNfSAZhf3iea95n9oVl85qnn+
# data 3BeaYbW1GugzTXz1ac3Zj7/ScBXfapw//qfmZuV5zbqDP2j++vyiBvpT891Pv2pmNvyuye++pnnC
# data 5YbmfGCjpmmaUbMjuUUDfa35Z5VJM+n7Ts3Y7m7N028j7dMBlLbsBK0d9ByrhXHQfqmTaq8Hy7XR
# data /7TR/pRmq91sb68t2u+gPTTXSQtjpC3YOkg7PHqw9u4tN239Ox5aFOmlndT4iLb8vaFaGD/tt8t7
# data 8zGRkAAOlldw0dTH54mcQQNQVi4j6YkAr3j0fM1r49BKn+wVGUk+E3wSkxb4jPZJz7J4UxLSIJSW
# data sJQkLcxMz8oKzE5PX7IwOSElLXBBQlYSpC5PyiSHGyBDeDgEEzIXJqdkJy3MzskkSAlLE8eP9XkZ
# data DZgBM2AGzIAZMANmwAyYATNgBsyAGTADZsAMmAEzYAbMgBkwA2bADJgBM2AGzIAZMANmwAyYATNg
# data BsyAGTADZsAMmAEzYAbMgBkwA2bADJgBM2AGzIAZMANmwAyYATNgBsyAGTADZsAMmAEzYAbMgBkw
# data A2bADJgBM2D+P2XIXWdfsRb3otW9YXUFq0txCJGrJk+6YUQ+ZrJ5E0ZtPb3phzBGkAVpbTGCLGgX
# data i5Ec3EwI2CDLXWqDrPWQe9T8eijxLrV1EHAB1xFgMMCkQVj0jwbXyYrnDCAFGGJ1zb296YSWHnAr
# data XTDqBZeU2Qzup874f9zu0d3UPX8dtGsA/t8NfebRIRidexOjESUYBQHoizCaCO6MtzDSEhdgjtVN
# data APgd0rPAfQVgjTXfg+Z9iKsA2Fsi8lwvieu1mv+SyRwG5MuAGTAPrjUWQ6FPYT6Ze++bqRrNBKW/
# data Vrw9UxkSGjQ2KDhw3EirD0WFAlJCUsKCFIT9wcuGB0YhTi6JkmIZJWecGGfsggfhwbQbdscelBf2
# data gdmflZyVnZmdsAAFpaVnJwUtTssJWpCTsiQxMCURBaWkZSdlZiAxNjkhKxkFJa5Iy1qx1OJmZ1pS
# data rNd0PhR4AdIyk5aQfBZPxpJsUl4K/GYn5cIv+b4kJKWTb86ioKjZjwUl5aYk5lrpiFJPC8xOWGwN
# data ZSQsfDFhcZJYbcLSlIVQVToUYUFdkJWFghamL12alJZtKSghOzszZUFOdlLW/6DfyVosQZZ7TLNh
# data zc6GgfB7IJ2xukOsY0TylUK+Ugi4/4vxGw7QDusuyUd0gEOQ0EzfL4exQrC1bsqqG+wCZWE7EMJa
# data y+q7bzUC3b9nlegSWluLDtG/3kiL7BXrJWv+p6AktD5AP2WFx6x6AvETXaESlI0CZKmXfiD/swAy
# data Kw7RPUYPstDzYDuI7pFkzae26iqTBll0GMaqp/TlS7PSyll1pZNuFr2pfz+nPJDPsn4hlMg+nI9A
# data 9gP5ImBdi4ABSky/n09qdfMeyEd0s82b7qc9WG/BA+O7C/Ltgnwbff6eb50lX8ZqMob7MIClPEW/
# data fLoH+CoC8kXsIzfA/7289x/I9xTke2qfpW398+21toG26meju0EHtY7bg+Nx2NqOPp3SrwehX/Df
# data +++LB/JZfoFX6b/33wmrnyQdpmnIg5GDWvq3fGet5QVbwyTfkH7zg4DBUlZGX/x5yBf2L+bRfdos
# data hmVAH/mX8nLA/E/MwuTM9KVJgYuSshcm/99VRzCY8OBg0Q3+mzsuLDT8XpwlPiQ4NGwsUgb/P9EB
# data OeQ71VD9/0/HPz96Bo/x/dlDI39xLrXBJnMskYOzRQHBwnCAXPdHnshDlHdeMQj1gdQ67/tkCZFL
# data Yx8AJbZAXzotrpn3gayb7tY0/C/m8ucxFmCt+wSSfvZxgOctsBGE5duUpV6SLu5W4wBesIK1UO7B
# data 9QLfB7K++z2QRiAm5n792VboS5v1V3biv+pL7gH5/J8MyeNi7Qdyd7px+3f72ZIIyWN52VOl/t9n
# data Hp03csuYJSkLxoD+tSQlLSc3MCFzafKioKz0oLAHZed/R+Z9bts3rnLRnZnQF3ZD7zxQAPkv4Zd+
# data 4X88ECZL36v3/wYQ165W9HD+xn7hN/uVN6hf+pP90s/1C1PUw2FdP/y2fvmX9Eu/0i8c3C88qV94
# data Yb/yvPrVH9sv/4l+4ef7hRX9yjvfL31zv/QJ/cJhD4TJfz5x/dJf6ReW9ivfrx/9T/TLP7pfuLcf
# data /p/90nf2C0v68cN7/dKf7Rde16/8If3SC/ulb+oXDujXnrL/q71vj2vqyvbfJwkhBAKIKAhIDwna
# data yFtBiyIVMR5ArNhKZ9RxSmIIJhJIBLSorWLb2+n0MUXTmYuk0zqj7cU3qe3cUrT04bROW3uTamfw
# data 0cq0aggJLytNBCF3rZOjjUw7M7/f5/fX72N0ZX33e++111577QNnMy79o3H1PT0uvHlc+IVx4bBx
# data 9R0eF140Lv9fxqWvHBd+d1z49XHhPePCN8fVXzMu/ctx6ZfHpcvGhe8bF35wXDhqXH2nxqXXjZff
# data uHRqXHjhuPAfxumHcFx9fxuXP3ZcuGJc+Mq48ORx+iAfl05qDepKTR2BI6rauJlo6jXqTaTCYNRU
# data Y1S1uspIjDqjhqgN1dUaNeTTratW6SFHTSWp01VpSFmZvh7cgzqysRrscCXR62rroHBVZbmuhtRo
# data VHq9QU1Uaw01daQMjq11pEpTBQ4V1m5cC5Ws09QZ4QBdqdNDrZC3klRAVC2m66EeY426To9laqGT
# data ZWWamppqQxlkU9XhOXqtrrqclG80ziKbaquNNXAIryBGA9Zk3Ah1YFMwqAq13lCrIRUQ9A0M6oeG
# data DEbojK9/G6tUtZWsDFS1GhwzDm1dFTSoxj/JUbYWm8Suaqo3QbZy6AaOrZwdMSsnrtzGWr1GYyQV
# data mAg58I92QCU6aG7u3LJNFbVqVXUFUdUZdPilJ4+qdOzosWWQSQU3hIpytp8qtVpjrLvdCShgeFRT
# data w3YF4upVZRU6mAvdFg07IqgGBlhl2KRhC9ayIsQ+wQzp1qrL0IerK6tS6apJBfTfUEMerdHVabCv
# data 2Md1VYZqLk8ZKdfjo4tyvU9w5Xq2O2Vl7BOTMn25blOVoZxgrbjfzkFUrkc4C+E6NTSGoZmkYNGi
# data ssy02aRgaVH+orJZaVm30X230axZpKyo9IEyEKpmHSpPTekDi/SGak2paq1e40v70ZTbp3T8RwH9
# data wx8t5v6Ba/YTKf7x1B0pwp8o8c//UePqJuwfglzO8z0HwPX98PTNwegFPcK7dSajyGK/9EidToJe
# data XMXtdD7J4f3w6DeKTRcQIxf3xM7fCdFT2cKFfeV5t8uj74c/E/mM41aOn+V4J8cvcryL45c53s1x
# data F8cHOH6d4x6O3+R4ocrHl3M8G/gkcErnI4ee5iGfSogC+b2ELEVeBH6AEmwVOHvhyMH5i0QO5aKR
# data w2E/Djls3jTyINi3kYO7JkcOEk1BHgL+C3KQQBbyUGgfOWxa85GDgPKQg6OgQA4GsBD5ROgHcnA4
# data lyMHJ6wU+WTYr5DDQNYgjyZEiRwc8XLkMYRokYNR1iOPA6cfORzi65DfQ0g9cpjYx5AnwFkBOTiK
# data TyGHzegZ5OBYP498GiGNyKeDr44c5NOEHIz2y8hnwH6IPImQfciTCWlBnkLIIeSphLQiTyPkTeTp
# data hLyNHJy648hnEvIe8lmEnEQOnvIp5HAA+Qz5bNAP5HNAP5DD5tiJPBv0A/lc0A/k80A/kOeAfiAH
# data J9GFPBf0A/n9oB/IF4B+IM8D/UCOmx/M92T8a2/IF4E/hlwB8498Mcw/cgbmH3kBzD9yPEMhB+eS
# data Rl4M8498Kcw/8gdg/pHDeScDOZxrspAvh/rzUh3RFHGKGk50C7pSrwi6Xr0S2vVil2jg3StyPLd9
# data 9OI3AZ88/4382vErtzDth6P9cLgfFvlh4oc9gz/gAT/cDbi+YNR+K3zRL+2sH/7MD5/0w8f98Jt+
# data +JAf3ueHX/bDL/nh5/3wU374MT9c54f1frjcD6/xw6V+eKkfVvjh+X44yw+n+OFEPxznhyP9cIgf
# data FvjhmwM/4Ot+2OWHL/vhi374rB/+zA+f9MPH/fCbfviQH97nh1/2wy/54ef98FN++DE/XOeH9X64
# data 3A+v8cOlfnipH1b44fl+OMsPp/jhRD8c54cjB+7UXZFfGuGwAHXf+wMe8MPdfrjLD3f6YSvguGJK
# data bnxLwGxVSBjRxZglMYX1CvPKKVqv+/N+Hm08sUwbVZTBbFZ43Ul9GW0BgyJqT/yJbmMeNfDYiQlc
# data SvwdKWRA1RHCpYT3EfkFm3+pnHdIx/NgM/LA574Jtm8+2L0AsIkhwEsGSDBQKO/4ekbwJvXmJU/0
# data noC9zQqI44veFBSu9sBZ0P3HPq/7+f4usD+FUEdkxqtXIulXr/AzXuzi0SY7IQ99G+9Np5Z6vT2n
# data II8Cn68UBhYHLqlXbFVsUTyZz7cGFJ9ZybdEFxgLSMcY9OUm0OuQdz7kFRUGFdcrgpZsVcTGbFGc
# data C6Oce6mi8DvLnIX8VqB6KLMUy7wlLhYvwdpj6yvbgiCnzCIq3qqIBin+rtfr7vAKiynpVkWMUXTi
# data FShXCOWyodyzgLcBnbSTjkXxEz1UGGkzFtwjDzi3Xc63SuWUdY38OxtFQ5uE56tBie3nQZlwmDMC
# data 9e/qJTKZ8qSDygw/YXwrgBFoI9v+7CAK44mzDqL0up/o3QO5tvV2wfdjvbTO667vpRmve1NvFuOw
# data G98SMhImkglpoxnjCSkzg8mAtNW9/PjA8173sj6+VpD8nbVkwJvRbx+xTlVcjnHYPdDy9PppzL0M
# data lfWbNjlDpnvdkX0p0cfzRVav29Mb6aFS+NpMT0SGWRB0Vs54Tnjdrl6MmZzRLPj72St2gYeqssNM
# data UfLwt0RLszso+jHQldbewjZhsRD071tW/37TR9Fed1Zv+InQpT59EcLeiz32ui/2KuJwFF97pUwA
# data MxPQ9F45jABTC+NCIGzzBjBSNiUaJJT8MKamOgYKUEKhTBTTxOxgFMe6tAshx7sueftZj2DPTGY5
# data hDJ6B9r2aOcCesN1qk2mXc78xUMyoE0XSvK8CyX5VxdK8qwL+2B1VWqDLVROpZKSHVSe6B741R+Y
# data RK0V5BQGffO6n+4VMtkMzoSAeTp/8pkWy1xGDuGbLqPl9fzQc3NiW6aEe6j5ackiG7Y64GodbhjI
# data C/KcoOibdkIP26HfC4XM4aEnf0m3EVoCHFrZwa8nyW6rjuEN/P1mAEPkgzaBOfoQ/7px0bEhUtJj
# data CzZTOceGGsqufDGRW41alxDyfWWNOspnqISS6w0PYb+6XQ0w6woF6pK4KBtyCjyCNV73m73EEmDE
# data HEIvtvU+zG6etwN09UXwZfaCX4T9qpYKmD2toYzgKEnAvA+x2hXSWylP7UxgqGmSwQhy2BO+3Otu
# data cYHPKcWR/6ZXEB9/oWRAJOL9TuIUCYksUjqD4ZsymdMe0uB181yTIJzJ0Fx42FktnctgvX/spS3I
# data d/WCTmbRDN2KkqCICNaDXEoSBJAW3ptSSCXUw3g2ucBzlT9gnVGEo9/WKy9SKjcraC2ugelFezhc
# data 05tY1MVhfa+0iFb5cEUvXaTksLI3vmgPh1f3xhV1cbi0N6aIXuvDy3rVWuXaWsterdryrXaFRaZb
# data ZFHrMi17dTLLt7qJFtl6vqWwDXN2O7GvOI53XIQOZ+e5C/zNS0BXgfqABoGGgEbw4QHIWggUMsOn
# data /7dWrKTr1or9o8u3YutcP6xY4wlcrz2gPZ4SsBXy+63SehmsWTpp2BqU5LGmJslsMqZkgAoiiWXx
# data 0xnDAFlSMiAWRXmosoxc5xtBySGdXw56M8RSIjvgvLLB645z7ckv6bmy1bIw5HzbIAmbYKNhhZ3o
# data 9ryYnCTqwLpIUKd934hoUcoU0Ygws9jJF/7NXp5f4WSEDruQsdtxpym0kPpsC5lW8cu0Nir3ntTn
# data OwgNNg6sxHmnz0pMHBARvi01jbKWpV2zUbMdYCsWaamZaN/Clj2lnaLYpvhDfvQ5kiLqAC2u+0N+
# data aKdcmwByWOpc2SYqFoEN+Y61IXoX2pAIZzlx2eXKQ0rjia8LfLbkA/D3s6E3ElgJsIa9YC1lq+JU
# data yi9LSQJiW2k2a09DmQkgbbThUuZLB+HPZKJBl/p6KrVEGqdI1uqVMQ8bTxBSC/PyQPwkD1US0sZr
# data xdHUsKOJzIgNDDy7bzCVTyXzz5WlUNZtKQJbAjtrHd6r9mmyFzyCDFGxNEgwECag9m9VZDDNa17w
# data BNB8aewvX/AIwfK0e7+wS9KxvwFMCCOCkmucCQwPrMiJ7uw8r/tgB6ZFMtR8tDcuL1jgBZltIUW+
# data dNT9bzokoBXi5EGrNBl2lWS+bU0CrsRt3oR65Fu8l2Fdz4KzTOibJdfJBrSUgWBx+I8/d1gyKBDz
# data jmQwD3sE5k88ZHkyswRKNDsF8YEX3hwi28Xn0c7i2l/nlUAJWJEF/FZjgWCQEuWhLRhNZoRQZiGD
# data pWEXcmZzlrnEi1LI6PnWztqSEpyN/2jdXEQdBU0Sb1ZkMzuZ0OYm5itPXutpsM8fO6gDXvcRr3T9
# data coba3VhgKJKu36xoLKjmeBXH9Ryv5Ph6juuKhExYM9Z72iPa43X/GtqXrseahEw76HOY1ewh9FqL
# data smg148uDstsEuWSQqwlyTTDXWmLr1ZZVYCcnNBPZZgXP5HVr/HJEcDkehBwRt3OU+uVASdE39+qW
# data MPnXIjbImaaCgiV7dfnXpBu2KDC0VzcLZjb/2r0bmgrehl6JrE2w/ySDHcln4x/cgHkoaV6CLzdP
# data +uBt9NZt9CcOEWkWhyip+jbacBttvo2+5NDE5mUcimyWsIiG/smZLQrF9wYVxk9qxn6kQj9ib6ck
# data Q8qkZgzlX5sAKVSCBFae0vGtDmtQrw8AjW8qkDMBaLFfJB2fwLn7KJAVaBKsRSmuRyAG6EEOJwJJ
# data gFyQpz3M9zsXxremMhd0Qia57aDuVI46WXCOkjlVJBH9F94Idb1Sl6STKUz51Dm+7Jo9xSJfj7om
# data t4AfMFYJKZUqhx1twi9Gifx7axdYR3fJr5lGBnfGRdacIpEU5/xnPd3tqJtZI6faa+IjYD2Z24WD
# data osB0do874FiQEMDO4z5H1bGmYy358g45czJ2XoKUjf3GQSwnY9XxN5NjOpVxgXO87mdHAiF+vYOn
# data fYf5+5TJUF/Y8JMjszyxhAROOpuaQyVHnGNr7qa66OSPOgnN98lJfsaG8eWObMXndjnzmf20g4C9
# data mu7ga6ndpHmFJzlD7KFyHlx81kZkOQ//1rKAXdcrHYWWhbGINo2A92I8BZ4zRZ+1Y8wjI0N2HljI
# data G/a/JhLilvnW3hPMM0w4M6/o8NC0x0uuv1fjdROHIJ53gQetxTjAhjpmLxEcXcSQxi2Kkuv0BuzV
# data EgeVnXdtm6wpXwS2mHcBd7SPHBKoAfsuL8J6MN/F7oD4vgvT2V2Y1y1kMtqwH60OTNN2/x18HPAb
# data uncwJT1dW6cWzmRw7250nAdrccmj3zOseLwN50LeHcBazfsdAYv+blvISvrNbiJ/33re/qVDKKOS
# data agcJxb+wc/FWJ58KPj9Dl8Hwdzq0vJ0PMiA12ZcOSuZ1d3anav8Kti6/QUQWPiEiHTD+54EqgDay
# data snCX7AaLk9H6lSP0VwIm3DyZIaZnmQkg5bTkYeufLJn17RZCj7k9/W8PUmGPDhJ+xIUPo/IWty8M
# data vVDMzGIeBE+Fnb0SkMY7s5ZtU9jt+H3ZPk2b2q7Wbk9e0knDiBuGA1h/83fDZNA7T6uMAa0gyQtt
# data OMbnh1uUhcCfGe5WrgT+1LBMm6xUa+UqKvPPDuGvpinVSllXt7aIGXM/0i9v12ofBHS2n7S3aGcC
# data Ku3vbEvTrQJ5jbmX9cvbUD7t+aKO/MUhVozb1I+1rhrGuuQqYgb/VbZX6dO5VO1BO2Uac1/vp8w8
# data 7UMeWcazYH+OgsxekBLyK6lPXw4PPfHLHa3CRhGTBfM65p7XH8A0glzCD4259f37BuOCAnE+tyQx
# data sEM/SEOb+f3Z7Lw/0i2BshTblqxenHPhjSnJgs6EJfnD/O8uBF79Mg58o0L2VJHS/SnIspUJSij2
# data CIKpOWNuV//KY4FpxEM9d91W6gkJAT0ZoeRPwi69AeaBf+FX+VucFP/k+VKPCNIO3AhsLPUIAL12
# data I9AcU0+S/ttKGon0tIP3J8EuYVOpJzKl1BMX53ULvAfsgWkttrP2773e0Uy5b4wNjLP48PeXJT3L
# data tip6wErg+VRsmjKtu3ibYjucJoNNdjjlhZg+XCy6gNrYONLQzqMlUALHtgrWZknPcwLx7uBBShzN
# data BIFMn+nLbrMuDvtqqWKd9gwD8cFd9pDdQU1j7sf6aEgZgpQK7aA9mI2rgdOzy2Zd3AOxSu2Y+yrI
# data +Fu7M77keteGTckZjLxjyrQxOAt/tEQy5KrPBElPhj0kjyH/uQBmYUv/+0tuxUmGnlaS/xxzG/tP
# data +MXZ2LiK/jaI0ydsUdAMhh/pp7LXy5s7D7DrNw9m7mZf6yAJFl4QJoy5I/tpy0qI+6Kf0L+2zz6K
# data 4144TLdh3Kl+it5u36rl07jPEfl124i2qaBdKzHlaMNNQY3yNom5qSAcRlbRd9VuKprFULCOnu7f
# data qptg4seLTfzzQU0TIIfTLhl6qxY8LUYvHXPL++EcIT3s0ULrT/ehJi3rW31kAZSs7xc3VUtR38P7
# data oy3iJqzrK7u4SQQ57+8n8iHbU0txH3oM9DOuL4EJgzLRwHnAI/u2gQ0EifQFN4os/PoVbVuXChIe
# data U2D9ov5gM5GjRxtsKrm+pbZyUZypDmZ6qkl6MMKU1RVhphLEzdFMjJKSrlbGNWPtRJ7ylbgpCfxx
# data DAXGJ1xIPCJKDJCRlyKlVMJpR+LsTEh5qZe8dM+hSRCTCfYL5q5XIE0ANA1O6nM9NJwOFsXDma1k
# data 0hlMpfunmqdqSepH1gUtIPFeHOHkfp+Mbknyg9777BT4iKs8Ui3FhDTifER6hEy0JQRSn+g9b5dp
# data waNLCGm+5IncCbRjF2MtpWRhJqHstCNmJh++o/k3FAuKPYoFD2xVTDItKH5ccdoxmWxVhDZGmt4B
# data D4RnbQYLENweaqb3Jxwgiacd0xUhykil/CWSnDfwWQMlTdlFZCmHRXBqy2ZSTdMPgU96Q96W2hxj
# data SdCy++QNlOtr3jft4oTlKOE+ASOyEBnfKJAWMRjzSl9Gm3hQwA81CSxU1h+ZD+yB0oVsSmNfNKQE
# data 8iNNg/YgaAHjnu5TtosHg/iTTHbOluMZcFsCIWM0IROBPw5UCdQH4W6gb4AuAb0/4PWO3AP+OtAH
# data 9xPixV/+A7wY+Fi8j+vBC1jOoFV7iG1bxJ9sOmbXFgVysYVcj6JMLXb17dj5XGy06ff2sqJwLnZW
# data nxxiwwnO/ZTGRvuqoiAuJZFNCYKUZ3pjGp+0lxaJuZRoNkVMvO6EG7GNm+zLbqeIuZQxd1evkNHZ
# data i273dKyXyLdfVx2F3kKqtTescbU9tMnrfnGEyBdcTzsaZp7R8pTyPQdRxFrAGqjgNDfKS5QMNgWB
# data VROlHKbNE02SwX3iv3gEDbNbKpVh5j87eHNi4VuQHWP+s4fsgb3imT976EahaYo5wBRtFpiizHzT
# data ZDPPNMlMmSLNxBTaHGwO2h34W/C1hp265yxxTJg5px3n642xiaCN810J8J3tSnmJpGy/fvXIvebL
# data VzPaDulOzVenvNRBEqnEq3Yq5bI1S86z3pdNyQM7z8HZSNY210wlBjU1FcC+lPilPRlGQpLPWMF+
# data rfWN5NWRz+w8mLehqYTYgc4BWYHeA7IA/XGqz54HMAuLDw8lPH7JQ/6wVZFXEsoMK/im7Yr7i9Gy
# data g7/fulUhMM2HlR5gOrh4LmvTX/cQebk1e4n4cOChFQz6PpPBZ0c7+YlrBuxORHbSQTL3wvqtu8mD
# data 0c3wChKE4KePuS+7iHyhLWnJFoVaS9IW2PApxIxCsnMug3bnZSfuw284cV3IxvCpTgLrNf3Mk9yA
# data uwYfd40gtL7Vzuy2/YvDz2fBnvEpu2e02gN2Y8papxxShiAFn14N2AVs7M+cRO607V/sgHi1lme6
# data bA+BPhy3h0D779p59F/sh8DtnANUFUfIo0D/CfgVoEjAEqBYIBOEd8X65La/VdIYuDOSAT84hwYf
# data KCjZY/2qKFhKs5qXxz5Vyhs4ukMwGMyPqY9jqMxbzxhyEnB8ES58PpVrQ0xcAicRtTgFvFw2bakr
# data ENLIQOOOp/LJwAs7qFiMjR0TNdbHtTgJNeaeNBbUKALJfjgqbsRdsWNUbA5pxDPWiSJxE/ZA6cpo
# data ay8KYfFql4BZbsH8AmdQ0wzWD4Md7J0G5qQ94Jgh7g2ca/HDzBlmq2KCqbX4tCd6z1ZFhOkIzPpE
# data U079c21o8cjAYAPW8U0PttjVg3262CNn/mp/rWS74qI9JwHt8+vO4Mb6Y+/HIv5gNLxxzL1hdMLu
# data QGkghP/kzG73TB1za0cDmXDOdyTJZOCdhsCmuZA+MIqjPtaANbf2YA27RsHbhNZaemD3gZyHG+5h
# data qPvesmNauZNiPrVH7A6QYugZp7GtHuqeN8qvD2TSk7+1ob49z9ZiGA1gLtgn7haxOWucDUxLWyBr
# data E2SjY+4bY+gthbHe0qMX8hhqOtilnnBncHCBs6tWaHrXTtKO26qKsDRr/0CX3rT5yvNHUxJwZElO
# data YimIy2YCGSojpx71IXZ/6E7+zpj9YTuJjLcz6sAjRZLB8qDTjqhMyaBSdNoxJXMz7CixmdlM3EE4
# data xzfiU73TjkgZNfDI8FfAefLQi6G7s8FbD9t92kHtLCnCHJsV1MCyYZ58u7vuaLRZnRx4cXFy3jV9
# data TWdHyfXhtRMV0aZLnuidaL3ijt5QrPII2Hl4qIcCfZprFQ1SorcHQ8Ku2cj0FfaSAUq83E5Nh9lu
# data OMYU2+fCLIrsgWZhM0mJhn0+0BQ86M2cuEhsy23LhNUiNgfulsBcXL05cjWJcdsfb0uDWEomMAnB
# data 5oWArQvcLTZLmtBmeN1XbnRDrn579Kt51yy1r+Zvd8ce/cqzphGfkW13TzraNnhP2AL3hKORUhns
# data 4+/1TDHfY5raEmP+r2v6R+NNseapptMOukkKNqW7h+7pqiXykx1m8IBLer6tEZpPdUxkhKbBq6wu
# data v1gPa5IHdDOGkDNANo7+YzIhn0wB/xyoAuiVLEI6Igm5APF/nux7VhvHnpxxz/51A5yV3bmM5Fhl
# data /LU1kiTaKk6KtwanTjm3oChAmsHOfWnP221JDJ2Adqq+R2nhT52tOJgv6qQyxtx7evYMlvOPDQ1v
# data J1/sUWUz+BR2KvM3+7faD9v2aknykDUN7IOvnoweIu+1zWDPIuk3Axgec9ZBKK/7i1HU2lmOS3ZJ
# data 6uVzsiIJlz8a8l+0CQcl/A1Tmpjn8gO+mOihkmmwJkFJ31tjioTSPDafoCf6WPTt0JijyzLpduh7
# data R4tlIozEFxpwGC3hsO/6Qt2ObEtoUTQXgrO6/DUbX/atitzbDL7EaBQhK4GeA9oAtB5Ijb+LAFQK
# data tDzKZxMp2TPM4aEpvxQmvNBKpgUy+5kU5gAzAfxFIhOZ0KsKm/hB8eTfblVEmt4vPu0Ifhj8KdN7
# data xUG/RTvTUYw25134FrPfEtOJYvS9TuS/d220wWeBIp+IQE+ZtROhT4SbRbupnNCmsORws7yDLws3
# data hZmpnPjkMAgJwZsTmfcONax9rbg5/5kO9PdEOw+w57Ll3U2WlqJQ1jYu6dZaXuewojvbso/D93ej
# data /b64I9hca9kDaz+alQzMEsTadgRDL1qHEX+6IwRy7L6d4ySb470d6Gm+yuZ4Z0ck4N3DAeyOcGzH
# data 9IN49p5Olh+VN0YzEjgB/X50gc8DdMCZQhTdAStTtH9xHtj/ew6S6fSBe/bHK+mD8crpB2O1k0zR
# data kDPNixJ4dgeeetCLiHRsXmI8GG2KMPt2Y2KKbppxeKJ5zM1z1MFJ6En1FDaNmDB1onkKlLnePQE8
# data GVJxRBlrid6Np9Dfe9CyPzRyzwH6YFRjhDZWG7RLbMJeX90hZGYfJPQlzzM7qXs/dBByQ9GkhJ2r
# data +8OoWNOMgw3MVO3sgzGmX8CMxZlIat7AmR2Soc9hjycDM5+QDJ4NSm/LZUqLClkZTRvtdJD/KmQe
# data LKJm5zAPQZxoUCQacxePLmdG3W/0Z8N3a/+R/Ku22b+P+malZ1rrESLevRJia/rz2irj2vMDzjOK
# data Gm3ErqkMNbvvqoRNK+/PYNP4kPZXdu+fxMav9IuvgRFdtmcVrYQ2R91L70iZuOtv9nQu5f47UoJ3
# data fWKfwaXMuiMlZNcJeyKXknhHSuiuVns8lxLdf6odU+awKZG79sKaIjfvIV6wRQ6gD4DOAE2fREg/
# data 2KUR4I9CeCKsqwlAmyH8xURCWoHCIZ4H9GkEIRchvg2oBehjCG+F+Eqg1UDFQJc8DbG+Hvy1bzn0
# data LcrUni+EPhi1o+7O/vDGKPMj9kseJZfnZF8hlyeAy/NRf1ijC3IouBxv9j3Ttj7unfxQSI9qFO0y
# data wvl79QglFzXD3klFmdMvTGJEjbOhRCRXornPyMok+Dza+6xORrH8wFRmgzbfMyM8CHy5eyCvK8aX
# data 96m+Rsslz2UutK3PCKFOLrSpr7WNShTZoX5TgJ2STTbx7BMaif3nnml7chNQa9b3C+H09MTiIBvu
# data UcMeXiLNSMAWSdgdAp8ZS5pCOhYkTIdz8AsjrzvF1HLQHTjr3qCYBgbLtIzkQT11fZKm3ARcgWPu
# data zSOSpg1xY27zyH1XUSdT+ikmtWuVJ4fMxVAfrkHd0+h9Hlv8nS3I+VEw7rbZN4o8cwj4EXPAkt/4
# data 1CMgMU2jcD6CVWE1xOXUk+QF11cdyUtbcP1nR9BnGnWH9KNtOG31eU333ogBr+mvnlzwLEbdY9DK
# data 19Zf5V/8ogH86mxGBH7TmPtjTyCDfu2HngYGazxtveRpnZLNymotnPL/bLvk2Tcljw2vhvAJ25Mg
# data jc91B+w/Z06AzJ/fT6ZHvTqs+G+/p4SCC42LY5trnHz+A+d1WrQE8htEXmD9EvZz/EmAgv1JAElS
# data WIsYXFeHejstYvMFCz5DEnUUM81sbHPfKtjNpjbinNzfn9c+tTnGwwtXHUufIbCuVoC3PD89eart
# data CSa+6xPmqt2hXeGZR6aaRt1P9zZapprFg5T4DZBlehvoRXQMa4lDR8i9cbu/dPBlMdCnuSOp2s+v
# data nMfRqB32Xcyw/VnGYyfpC647Ds9uGXWPeqNA2o29IA9RPYxe3Id6wa8vhhr31QsStitQ4nv68FnG
# data /cwlz0tsru97GxifnSMpZCBiB6wcOVgtcYRZn0BMWxQTzTieNX34FIhc4+0IgzB/kB+8CuZAeCMw
# data PvH8Jc9yEUq4iMm75o3AOlvg9Jn3nashCPy2UfeWvsD4hmv/0VAyECLKvxZuHHW/0ruKPbdf9bwN
# data fhl4/ANnGoh84MIlT0i0ZLBVNKkZ54/ArpmSmQa7xPHhS57rUXlMZDNK5S0IuaJCm3079pHhYHMm
# data rJeLUTGML+a14RA2xgoxKS0Y8/LwbAifjEriwi9BDW9HYUvhbC3Y+zH3ryG2JSqMjdk/dKJyzN0A
# data MU1RIq6lzRBqjJrMhWog9FTUBC5UOdwJdhefLn0KZ+NRt8t1wUMy2J+4l7w38EoDrq9UL8p/fl9Z
# data V5FtFE75kKs3gAm3YOwp1yXP/EBeAkpvaa8gPuzCDIi96qLgVDTq/sbFY/nXLl4K7ytEMX18WOVU
# data 1qg7si8v5QboPLkvZX8h876HNG5VFCtBXnO2Kp5TRpg/BewCHKyaaC5WgZXBeOBdwD9VEVnwWlgn
# data vdvp43aQR9BfYMaItIjBPn0BJ9aO7xOPjrqX9+LPka9Zp9oxJuUoyKs8yLzv2ss/lwzuE9HMVuUE
# data c7tysnlEKTLnQJ0fQy0fOwIyP3YEZoLeetBa/KlBzT4JPAs9JPLN1kK0XC4qcQLMVbJZZvnKER2B
# data 6/q9ETmkpLkkoMsvjeUxmV0CacugnGJPOh58qrHqaKeHhD/EPjHb7nmSwbiSo/uHjq9HKW8Zo2Qi
# data KEFDiU8cJAdrwRwLj553kGdF5hWLM77gJ+L46nuxJY8TWyobmwErqGIsCPCAUwzfLucvrrwzRMrO
# data MHL0oH5RxKxmpVLF1hZzFO1qkG01U8Q+tczxRLPzuKz3rP2AM1iMPtslG8YoeiGnwPu95ujH4A/j
# data +EV7nmREbdaCx+2zDwai3wb+PM2Em087BCtC4DwRbOaZQtlnKJOaiQmfE9bfWKuLaFzJNBZYC1Bu
# data nztv6kiK2BYBJ8Pt13959LjfM5Of2Tu+f/hoyqFLHsEkIsMzue+JxJjb7gGtiJzU7Dun90GoO9KH
# data zwPu4vBZwJ0c/hywlcOnAJ/i8AeA34sM52rqhdDbkWFc6KqnwpJZv8KSAf18eTQDbM+eyFmML+1N
# data yPkS6C18R25RYMxBiHk+MpIruw9CDVwbjYDrOfwsYCOHnwKs5fA2wEoO1wNeyeEawMsjQ7laf+/x
# data WQhFZAzXD6MnxJxyCOOybsdVeNBGyCOTuPAjHtSOnh7UjuWj+wblZNQd6jJacPUVQjgEwstGUV86
# data e8RNVOKo+2xP/uV9gzSB1aFBvcqzvDZ0QiMHbyLfpYXvPFeX/VohrvD5TiHTBJY5uK1/2TYIdzv5
# data 8aEmyXnIX/Ha0HFNBuSWu9APme762m6HPC77fTZIXQep5WEJFD3qPuCEM7IWW6USlMCtPRgKddXD
# data t9hFw7fIhfECVyf7+y+jbtopiA+4wEsYdb/TQ7Oaf6YYz2Fpyq2KSqUN/NeDSit8O5VElqz67grX
# data m3WvXXv5YexRlxPrvuhEKwfrrMeohTNBxKj7xFgDg321OrHWd24SGfjWmQeVb7M/Q8defeCc3YIS
# data OnQTTizQ/tWee7tG3W875cx3dtzNTntSGiSmvUPH1RHgq8Nqe0iyOxrKxfUI4oXnR93hTrQ/g1Yq
# data kem6D7R+9uFoLdZ+0Qqr24nztP0m1FNBpK9fc62YysQoQ5uIFC2oEU6PAqhhoMf3mzClbZgjVvvh
# data d4FS/sB2fsyiyA4qkYAVmnF4keX1a5+tMGt9tghPo1tuQA+vYEt5A9/skJj3Xnt59Xl8Bqk4NkSX
# data BJ7jJybC/Jc6cfe9/2ajXbJbyiDuGdvOPj8Ci7Mxh/l4kE99Ev3b/LBOxBSLnzsXx+A5Vpzktq2t
# data Fyddt/FkoV2+OEmSnY27bFtdL0n6u60Z8Nc2AZzxvo2dAjYoDHyGXSDlJxkhE2ISd4kTcK1V9Oxg
# data PJanYoNTpJ3gXwp/B3YWnzj0276Cs2c2M0VRFTNXkYR2zxFi/sQjWF6eE+gJaFQnk2sHGtB/qXO8
# data bsea5vQImGD51HMTd+PZH04RPXvapOzJf9T9WI/Rwps6c8qz+WI4+Y+69/WEmOHsz3sDzv7ZHXzo
# data D7b5rm264l07+u3vAe0HehJIC1QBpAL6GfjszhBC/gfouQmEpIcR8looIRmAzwHvCSfkJNCfgI4B
# data HQFqAdoL9DLQq0BmDiPh7wPsAOqE+s5wVAZhMdQlBOIBiTjulcA5A+iGxBf+HnhoEJw/gA8AuYFo
# data iN8M9BugI0Angf4GdJkjO9DxYEK+E8MYgNTBvrYCQ338LyI4v4B1rrRNNn9o2VC8BmzeyT9sVYSZ
# data jMXDiq2KcJOB1ZDqYnwiUM2e9qvgO8okA5/2YRvrZXaHmPF3GhZ8/+SRxy0i88F87/WPjiQxcxlc
# data /7xR3Ic2HQk2z2lMVgSb0G9XXhWzfoLSIWQyLCRWZKuLw/q+s7XbWbvlGLCQQe/cSE9QhiQ5umMH
# data 0zYYHBZxLli6kMH0tQ5lW5EPjQTt3gHe7IyWMXfAKO455d0k7W82TJvuECjOgCcdsmMN41F8bve1
# data Od3RwMgtwlhJmqhTNEgJmtkWw6EnEnn2ubDdEimGZznq2wWDEv4fpuz+h2c54buFUmyJdoQfm8jh
# data GEeXJZLDkY5WyyTQScShjgZL1O4gFoscyy3R0gcZxDwHbcH1esKWpVhlRymKOClu/15+5OsrwWZR
# data swykZcpf8D19BNcrynLNTfypyAeHP78S5Pw0+AKcW266Xf3oTfzPMJ5ivG5zG+loFxLSDfQ+0AdA
# data HwKd5OjpAPxdqUffEjCBr2S3+X4bEX9+bszD330iaUNgqZ7tDlpCgXS3KG66X2HPPT1W0YGZDLXr
# data prurX8CgHevs/sY+EXRRzFAMH3oW0OZ7fwLfnfC/A2EebdhYRxsqaHyhrmazmEjE7MtgG2vYl8Cy
# data CKKydXrDWpW+jL3Ixj9CrdeoqjcafXEaVe1mvyxssEaD7/r9EP7HApCOL+/9EGHU1FQYaqp8MbX4
# data CmKZymjUVJf7x+CLbmUqvZ4sZN+rm0dPq+Vg6lJV9bqNqnWaefQWbeqiZSlbtDkbcjPS5qZoqlmQ
# data TWo16lS1NnWjah4tLTAY1uk19CJWJNKcTbnSmZkzpSm0lI3Rbazyj1tmqCtbSOfXqKrL2ehZWdIf
# data KkutMqzV6aHZBRl+kUa9qg6HA039XFddbni0VkpWQCqDwk9VaGqh75oqY91mv9gHDOVQjdpQU+sX
# data uUJXp2GH+ZCmQlOjqWFxSY1una6ahYsMhkqdL8cDhi06vV6VPjstg5ZzrdLLSumZGWkZOTREzMnK
# data oevnZM2gFxqNes3PNWuLdXXpszPvS8ucQ8uLC0sfWJpC63WVGrpAo640zOCkkw5SSMvAf/QKVYWq
# data RscVIdq6OmPtvPR0Mq02bZq+nDwK7uIyTV2tWmXU0IWlpctpX+doBuQjJmnTaoNKH3p4cdBtrteX
# data Y2BarZik11UZ0/X1GXNSDfgOqia1amOtTk3KNRWqjfo6UqsCxTWwoyagFXqd7+XR9PW1huoUGq9Y
# data SgeJ6wAnpSeRdJBcem2tPl2tqamrTVerUhHoKrCUpjZNXVNHUlNr8cVJYHUQl4ovuqam6sr1GhhM
# data uroiFYbEvsgKoWm1qetVNWl19XV+oVuJvqz4KipZsWJp2aLFD5WWMUVLFxPQ2Vzu7c9c1IsybC+X
# data 1PhmMZf4BpNL1KyIcm+9nFuGb63C0swlVap6NuBDazdDz3MJjrcMJLQ5l2ys1ZRBT3JJuWHjZhCL
# data oZJUG6o1RG9QlWvKYTTQuGFjNb7uCw1Pq6UxMzBfg7W507ZspLksuTgDsCBTfWnzwBgE0Tn4nQO1
# data 4+umucSoqtOyXUmFNZZLNPVGXQ32aFp56rTM2tRp5fS08nnsf4I4s5b2j0JtSMcx1mmq61LxVdh5
# data RFcFNaWTTbpyjSGdqDaW64BVQJZ0wk6otq5Kf8dkG9R10MfauhqNqoqkb6ytSV+rq05H6wCj9X1z
# data 4gXEKQtMMCwlbq65l3FTUzlhp3LChhgcGPsutA+y4gaMd25h1ZpqNSxOiMAJQBXdDLjagKoAoFKj
# data Mar0uk0an56yralrDLW1PojSJDk0qAsImixdmTGnbNHDDy0tyy9aRtKNNQbQVY2+Il1TryHp5ZpN
# data 6dUbwcDVamqgvlmzWUXC+eF0yTdVnDph4JZGIeaUCiGnVz54p2rBWhX/oF63Qz4VA7UQ+6nZNEi8
# data pWmIZbT/LiLG3tG5tJTAMOoMiHJZqyAVE51xUxZ8V6v1G8th9deCDaiuA641PJrKvrt8u2O3pgGK
# data 3+oMG3UrrFbh8mWbga7UoAJW+4JaDeh6DcJb+8E/RP3rfQH6+kMhvz1izZ2bxBo0/WtwS1gDe8Ka
# data 2xvF+Hi/zYJLmpW1RvrjjfjtHT+R4Yd9ZM2tjWRcZT+6q/xEjh92mJ/IcGu3uSP59s7jF3drB/KL
# data urUTkdQNviVWoVtHUmHKWOH7qw29TlNH+ywwvaKodDHNLl92y1hRBiuD/gW4BrDia39JP0ajgd5Y
# data 659djG/xE188WaKqJoxmLXkAVuJCYw3wzWTJxmogcBI2roOd1EhK1HVkmWETUWjUJGPmrMys2XPu
# data y567MH+RYjGD70//xbv9371XC++0wUtxtsWMfcIoSshWKRoz6TxpuWatNEVqqPVBnaoaQnh1AIR9
# data pqDOYNCrtWBLU9eqajWQyt0dCBnuuw+Cqhq1FkaorttYg4VUVeVzsqSP37256+7n7ufu5+7n7gc/
# data vRGEHAY6V0DIV0B/B7oC5ADqBRoEGgK6ATQKROF9coW+O4zwDhLkizmOd5qEcHen4fVpN+/33U+H
# data 943EcntdDHfvSBwX9t3x7ruj7qLQdxfcZxDGW9faeT9+xztRcvd88u6847082IePi333GLWQH+54
# data x7vdEeKdrfPF5I673ZuCCBkG/n90lXbZD/CU5C79uzT+o5tAbt+v9//JDcwabVlFDV7yNO72ZSxc
# data pqqpAYeSLXwLYwVsEzWGf3JF8//lzcx33stM/s17mcm/eS+zj6LJP7+XGdczUnjAnfcjj7+XGdc/
# data Ujvvn9/LjOsV6Y//4l5mXOdI/+peZrQXSC3/4l5mtC9IaHcwffJP3MuM9g/pX93LfGtN7OH/83uZ
# data tRN8tCv1H+vzv5cZ7S3Sv7qXWbDAR3hn0ng5+9/L7H9P6Y/dy3yrvsRCHwl+pN3f++kf3g2K9GP3
# data Mh8ECuXmiL2fdNk/1of039x9g3xuH/nsJ/J96Hf3Md5vhfdhZPxIu1a/+6BZm17iKzj+Puhz/ncp
# data K9Fgwf8fuQ/6a798aNOWP/jjcrnsdx90KeQrffDH580x7p5nzPfv3PP8K8h34+49z3c/dz93P3c/
# data dz93P3c/dz//zz7/C70SZjkAgAcA
# LX06-MUSIC-PAYLOAD-END
