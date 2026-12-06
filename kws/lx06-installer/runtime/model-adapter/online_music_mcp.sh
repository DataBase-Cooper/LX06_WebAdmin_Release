#!/bin/sh
# LX06-SCRIPT-VERSION: V20261206-rc253
# LX06-MUSIC-MCP: 1
# LX06-MUSIC-MCP-ASYNC: 1
# LX06-MUSIC-MCP-FINAL: 1
# LX06-MUSIC-MCP-LOCAL-VOICE: 1
# LX06-MUSIC-MCP-SKIP-TITLE: 1
# LX06-MUSIC-MCP-CHANNEL: 1
# LX06-OFFICIAL-MUSIC: 1
# LX06-OFFICIAL-MUSIC-READY: public
# LX06-MCP-XIAOAI-REPLY: silent
# LX06-RUN: root
# LX06-RESIDENT: on
# WEBD-UNINSTALL-TIMEOUT: 12

# LX06-EXTENSION-BEGIN
# {"version":1,"title":"在线音乐","description":"小爱和小智共用点歌与播放器。哔哩哔哩登录后与已配置的洛雪曲库同时搜索。","load":"load","fields":[{"name":"mcp_channel_words","label":"MCP 通道词 / 小爱通道词","type":"textarea","maxBytes":1536,"default":"播放音乐,随机播放,随便播放,随便听听,随便听,随机听歌,随便放首歌,随便放歌,抖音热曲,播放抖音热曲,抖音热歌,抖音热门歌曲,^(播放一首|播放|我要听|我想听|放首|来一首|来首|听) *(?<歌手>.+)的(专辑)?(?<专辑>.+)(专辑)?(里面|当中|里|中)的(?<歌名>.+)$,^(播放|我要听|我想听|放首|来首|听) *《(?<专辑>.+)》专辑$,^(播放(歌曲|一首)?|随便(播放|放)点|我(要|想)听|(放|来)(一)?首|来点|开点|听) *(?<歌名>.*(睡眠|助眠|嗨歌|主题曲|插曲|热歌|榜单|排行).*)$,^(播放(歌曲|一首)?|随便(播放|放)点|我(要|想)听|(放|来)(一)?首|来点|开点|听) *(?<歌手>.+)的专辑(?<专辑>.+)$,^(播放(歌曲|一首)?|随便(播放|放)点|我(要|想)听|(放|来)(一)?首|来点|开点|听) *(?<歌手>.+)的(?<专辑>.+)专辑$,^(播放(歌曲|一首)?|随便(播放|放)点|我(要|想)听|(放|来)(一)?首|来点|开点|听) *专辑(?<专辑>.+)$,^(播放|我要听|我想听|放一首|放首|来一首|来首|听) *(?<专辑>.+)专辑$,^(播放(歌曲|一首)?|随便(播放|放)点|我(要|想)听|(放|来)(一)?首|来点|开点|听) *(?<歌手>.+)的(歌|歌曲|热门歌曲|代表作)$,^(播放(歌曲|一首)?|随便(播放|放)点|我(要|想)听|(放|来)(一)?首|来点|开点|听) *(?<歌手>.+)的(?<歌名>.+)$,^(播放(歌曲|一首)?|随便(播放|放)点|我(要|想)听|(放|来)(一)?首|来点|开点|听) *(?<歌名>.+)$"},{"name":"preflight_seconds","label":"音源预检时长（秒）","type":"number","format":"integer","min":1,"max":5,"default":"4","env":"LX06_MUSIC_PREFLIGHT_SECONDS"},{"name":"lx_source_urls","label":"洛雪在线音源","type":"textarea","maxBytes":1024,"default":"[{\"id\":\"source_1\",\"fields\":{\"url\":\"https://anhe-player.loc.cc/sources/f600412fe0.js\"}},{\"id\":\"source_2\",\"fields\":{\"url\":\"https://anhe-player.loc.cc/sources/89b501e4bd.js\"}}]"},{"name":"lx_source_schedule_mode","label":"洛雪音源定时更新","type":"select","options":["fixed","interval"],"optionLabels":["固定时间","时间间隔"],"widget":"segments","default":"fixed"},{"name":"lx_source_update_times","label":"更新时间","type":"text","maxBytes":256,"default":"06:00,12:00,18:00,20:00","placeholder":"06:00,18:30（留空可暂停）"},{"name":"lx_source_interval_minutes","label":"更新间隔（分钟）","type":"number","min":1,"max":10080,"step":1,"default":"30"},{"name":"lx_source_checked","label":"音源更新时间记录","type":"text","maxBytes":1024},{"name":"official_music","label":"小爱点歌（打开小爱也会用该插件）","type":"checkbox","widget":"switch","default":"true"},{"name":"next_words","label":"下一首歌切换词","type":"text","maxBytes":256,"default":"^((播放)?下一首(歌)?|切到下一首|换一首|换首歌|切歌)$"},{"name":"end_dialog_next","label":"命令后结束小智对话","type":"checkbox","widget":"switch","default":"true"},{"name":"previous_words","label":"上一首歌切换词","type":"text","maxBytes":256,"default":"^((播放)?上一首(歌)?|切到上一首)$"},{"name":"end_dialog_previous","label":"命令后结束小智对话","type":"checkbox","widget":"switch","default":"true"},{"name":"stop_words","label":"结束播放音乐词","type":"text","maxBytes":256,"default":"^((停止|结束)播放(音乐)?|停止音乐|闭嘴|音乐停止|关掉音乐|退出音乐播放|(不要|别)放(音乐)?了)$"},{"name":"end_dialog_stop","label":"命令后结束小智对话","type":"checkbox","widget":"switch","default":"true"},{"name":"single_words","label":"单曲循环词","type":"text","maxBytes":256,"default":"^(开启|打开|这首歌)?单曲循环$"},{"name":"end_dialog_single","label":"命令后结束小智对话","type":"checkbox","widget":"switch","default":"true"},{"name":"cancel_single_words","label":"结束单曲循环词","type":"text","maxBytes":256,"default":"^(取消|关闭|退出|不要)单曲循环$"},{"name":"end_dialog_cancel_single","label":"命令后结束小智对话","type":"checkbox","widget":"switch","default":"true"}],"actions":[{"id":"load","label":"读取配置","fields":[]},{"id":"save","label":"保存","fields":["mcp_channel_words","preflight_seconds","lx_source_urls","lx_source_schedule_mode","lx_source_update_times","lx_source_interval_minutes","official_music","next_words","end_dialog_next","previous_words","end_dialog_previous","stop_words","end_dialog_stop","single_words","end_dialog_single","cancel_single_words","end_dialog_cancel_single"]},{"id":"bilibili-login","label":"哔哩哔哩 App 扫码登录","fields":[]},{"id":"lx-source-update","label":"更新洛雪音源","fields":["lx_source_urls"]},{"id":"lx-source-test","label":"洛雪音乐测试","fields":["lx_source_urls"]}],"row_types":[{"id":"lx_source","fields":[{"name":"url","label":"在线导入链接","type":"text","required":true,"maxBytes":220,"placeholder":"粘贴洛雪在线导入链接"}]}],"repeat_inputs":[{"id":"lx_source_urls","row_type":"lx_source","minRows":0,"maxRows":3,"display_field":"url"}],"conditions":[{"id":"lx_schedule_fixed","source":"settings.lx_source_schedule_mode","equals":"fixed"},{"id":"lx_schedule_interval","source":"settings.lx_source_schedule_mode","equals":"interval"}],"visibility":[{"target":"fields.lx_source_update_times","conditions":["lx_schedule_fixed"]},{"target":"fields.lx_source_interval_minutes","conditions":["lx_schedule_interval"]},{"target":"fields.lx_source_checked","conditions":["lx_schedule_fixed","lx_schedule_interval"]}]}
# LX06-EXTENSION-END

# 两个入口使用同一套洛雪曲库和歌单。

set -e
music_entry=mcp
service_name=lx06-online-music
state_dir=/tmp/lx06-online-music
newline='
'
tab=$(printf '\t')
# Reserve working RAM for the stock audio pipeline and concurrent dialogue.
public_audio_reserve_kb=24576
# The MCP launcher may open this script by file descriptor. Resolve it before
# acquiring fd 9 below so the configured priorities and refill path stay tied
# to the installed script, even when that descriptor was 9.
installed_script=$(readlink -f "$0" 2>/dev/null) || installed_script=$0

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
error() {
    if [ "${LX06_MCP_MUSIC_VOICE:-0}" = 1 ]; then
        . /usr/share/libubox/jshn.sh
        json_init
        json_add_int code 1
        json_add_string message "$1"
        json_add_string speech "${2:-$1}"
        json_dump
    else
        printf '{"code":1,"message":"%s"}\n' "$1"
    fi
    exit 0
}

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
        kill "$announce_pid" 2>/dev/null || :
        wait "$announce_pid" 2>/dev/null || :
    fi
    if [ -n "${build_pid:-}" ]; then
        kill "$build_pid" 2>/dev/null || :
        wait "$build_pid" 2>/dev/null || :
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

# A repeated title may be transcribed as "歌名这首歌，这首歌的歌名叫歌名".
# Only remove the explanation when both mentions contain the same full title.
music_repeated_title() {
    local text="$1" marker prefix title
    for marker in '这首歌的歌名叫' '这首歌叫' '歌名叫'; do
        case "$text" in *"$marker"*) ;; *) continue;; esac
        prefix=$(printf '%s' "${text%"$marker"*}" |
            sed -E 's/(这首歌|[[:space:]]|，|,|。|；|;)+$//')
        title=$(printf '%s' "${text##*"$marker"}" | sed -E 's/^[[:space:]]*//; s/([[:space:]]|。|！|\.|!)+$//')
        [ -n "$title" ] || continue
        case "$prefix" in
            "$title") artist=; scope=search;;
            ?*的"$title") artist=${prefix%"的$title"}; scope=song;;
            *) continue;;
        esac
        selection=$prefix
        music_title=$title
        request_text="播放$selection"
        return 0
    done
    return 1
}

music_scope() {
    local fields title album
    selection=$(printf '%s' "$1" | sed -e 's/^[[:space:]]*//' -e 's/[[:space:]]*$//')
    music_album=
    music_title=
    case "$selection" in
        @lx06:*'|'*'|'*)
            fields=${selection#@lx06:}
            artist=${fields%%|*}
            fields=${fields#*|}
            title=${fields%%|*}
            album=${fields#*|}
            case "$album" in *'|'*) return 1;; esac
            [ -n "$artist$title$album" ] || return 1
            # The built-in artist-only channel also matches this verified
            # title. Restore the exact catalogue fields for older firmware.
            case "$artist|$title|$album" in
                '林俊杰的不为谁而作||'|'林俊傑的不为谁而作||')
                    artist=${artist%%的*}; title=不为谁而作的歌;;
                '不为谁而作||')
                    artist=; title=不为谁而作的歌;;
            esac
            music_album=$album
            if [ -n "$title" ] && [ -n "$album" ]; then
                scope=album-song; selection=$title; music_title=$title
            elif [ -n "$title" ] && [ -n "$artist" ]; then
                if music_repeated_title "${artist}的$title"; then return 0; fi
                scope=song; selection="${artist}的$title"; music_title=$title
            elif [ -n "$title" ]; then
                music_scope "$title"; return "$?"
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
        帮我*) selection=${selection#帮我};;
        给我*) selection=${selection#给我};;
        请*) selection=${selection#请};;
    esac
    case "$selection" in
        播放歌曲*) selection=${selection#播放歌曲};;
        播放一首*) selection=${selection#播放一首};;
        播放*) selection=${selection#播放};;
        放一首*) selection=${selection#放一首};;
        放首*) selection=${selection#放首};;
        我要听*) selection=${selection#我要听};;
        我想听*) selection=${selection#我想听};;
        随便播放点*) selection=${selection#随便播放点};;
        随便放点*) selection=${selection#随便放点};;
        开点*) selection=${selection#开点};;
        来一首*) selection=${selection#来一首};;
        来首*) selection=${selection#来首};;
        来点*) selection=${selection#来点};;
        听*) selection=${selection#听};;
    esac
    artist=
    if music_repeated_title "$selection"; then return 0; fi
    case "$selection" in
        ''|歌|歌曲|音乐|免费音乐|听歌|听音乐|随机播放|随机播放歌曲|随机歌曲|随机听歌|随便播放|随便听听|随便听|随便放首歌|随便放歌)
            scope=random; request_text='随机播放歌曲';;
        抖音热曲|抖音热歌|抖音热门歌曲|抖音热门音乐)
            selection=抖音热歌; scope=random; request_text='播放抖音热歌';;
        专辑?*|?*专辑|?*的专辑?*)
            scope=album; request_text="播放$selection"
            case "$selection" in
                专辑?*) music_album=${selection#专辑};;
                ?*的专辑?*) artist=${selection%%的专辑*}; music_album=${selection#*的专辑};;
                ?*的?*专辑) artist=${selection%%的*}; music_album=${selection#*的}; music_album=${music_album%专辑};;
                ?*专辑) music_album=${selection%专辑};;
            esac;;
        *热歌*|*榜单*|*排行*)
            scope=chart; request_text="播放$selection";;
        *睡眠*|*助眠*)
            scope=theme; request_text='播放助眠轻音乐';;
        *嗨歌*|*主题曲*|*插曲*)
            scope=theme; request_text="播放$selection";;
        不为谁而作的歌)
            scope=search; music_title=$selection; request_text="播放$selection";;
        *的歌|*的歌曲|*的热门歌曲|*的代表作)
            artist=${selection%%的*}
            case "${selection#*的}" in
                歌|歌曲|热门歌曲|代表作)
                    scope=artist; request_text="播放${artist}的歌";;
                *)
                    scope=song; music_title=${selection#*的}; request_text="播放$selection";;
            esac;;
        周杰伦的|翟潇闻的|肖战的|言承旭的|张靓颖的|摩登兄弟刘宇宁的|摩登兄弟刘雨宁的|摩登兄弟刘雨明的)
            scope=missing-title; artist=${selection%的};;
        *的?*)
            scope=song; artist=${selection%%的*}; request_text="播放$selection";;
        *)
            scope=search; request_text="播放$selection";;
    esac
    [ "$scope" != song ] || [ -n "$artist" ]
}

music_title_key() {
    # ASR omits parentheses and spaces. Match the text inside them, including
    # the version suffix, before accepting the candidate's title.
    printf '%s' "$1" | tr '[:upper:]' '[:lower:]' | sed 's/[[:space:]()]//g;s/（//g;s/）//g'
}

# Collapse display punctuation while retaining the entire performer name.
music_artist_key() {
    music_title_key "$1" | sed 's/[-_]//g;s/·//g;s/－//g;s/—//g'
}

title_matches() {
    local actual expected left right
    actual=$(music_title_key "$1")
    expected=$(music_title_key "$2")
    [ "$actual" != "$expected" ] || return 0
    case "$actual:$expected" in
        *[0-9０１２３４５６７８９]*)
            left=$(bili_numeric_title "$actual") && right=$(bili_numeric_title "$expected") &&
                [ "$left" = "$right" ];;
        *) return 1;;
    esac
}

catalog_line() {
    printf '%s\t%s\t%s\t%s\t%s\t%s\t%s\n' "$1" "$2" "$3" \
        "$(printf %s "$4" | tr -d '\r\n\t')" "$(printf %s "$5" | tr -d '\r\n\t')" "${7:-full}" "${6:-}"
}

portable_music_runtime=/data/lx06/music-provider-runtime
bundled_music_sha=
bundled_music_pcm=0
case "${installed_script##*/}" in
    ''|.*|*[!a-zA-Z0-9_.-]*) bundle_cache=;;
    *) bundle_cache="/tmp/lx06-music-bundle-${installed_script##*/}";;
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
    for item in bilibili-catalog $(music_extra_components); do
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

music_extra_components() {
    printf '%s\n' login.sh qr-png
    if [ "$bundled_music_pcm" = 1 ]; then printf '%s\n' music-pcm; fi
}

clear_music_bundle_stage() {
    [ ! -e "$1" ] && [ ! -L "$1" ] && return 0
    [ -d "$1" ] && [ ! -L "$1" ] && [ -O "$1" ] &&
        rm -f "$1/payload.gz" "$1/bilibili-catalog" "$1/login.sh" "$1/qr-png" "$1/music-pcm" && rmdir "$1"
}

# Called under the bundle lock only after the new extraction is usable.
# An in-progress playback or pick may still need its older bundled helpers.
prune_music_bundle_versions() (
    local version digest item fd idle
    case "$installed_script" in /data/lx06/apps/*.sh) ;; *) return 0;; esac
    if [ -d "$state_dir" ]; then
        [ ! -L "$state_dir" ] && [ -O "$state_dir" ] || return 0
        exec 9>"$state_dir/control.lock"
        flock -n 9 || return 0
        [ ! -e "$state_dir/public-slot" ] && [ ! -e "$state_dir/pending-slot" ] || return 0
        public_request_current && return 0
    fi
    for version in "$bundle_cache"/*; do
        digest=${version##*/}
        [ "$digest" != "$bundled_music_sha" ] && [ "${#digest}" -eq 64 ] || continue
        case "$digest" in *[!a-f0-9]*) continue;; esac
        [ -d "$version" ] && [ ! -L "$version" ] && [ -O "$version" ] || continue
        idle=1
        for item in "$version"/*; do
            case "${item##*/}" in bilibili-catalog|login.sh|qr-png|music-pcm) ;; *) idle=0; break;; esac
            [ -f "$item" ] && [ ! -L "$item" ] && [ -O "$item" ] || { idle=0; break; }
            for fd in /proc/[0-9]*/exe; do
                if [ "$fd" -ef "$item" ]; then idle=0; break; fi
            done
            [ "$idle" = 1 ] || break
        done
        if [ "$idle" = 1 ]; then
            rm -f "$version/bilibili-catalog" "$version/login.sh" "$version/qr-png" "$version/music-pcm" &&
                rmdir "$version" || :
        fi
    done
)

prepare_music_bundle() (
    [ -n "$bundled_music_sha" ] || return 0
    [ -n "$bundle_cache" ] || return 1
    bundled_music_release >/dev/null && return 0
    dir="$bundle_cache/$bundled_music_sha"
    stage="$dir/stage"
    umask 077
    mkdir "$bundle_cache" 2>/dev/null || :
    lock_music_bundle || return 1
    bundled_music_release >/dev/null && return 0
    mkdir "$dir" 2>/dev/null || :
    [ -d "$dir" ] && [ ! -L "$dir" ] && [ -O "$dir" ] || return 1
    clear_music_bundle_stage "$stage" || return 1
    mkdir "$stage" 2>/dev/null || :
    [ -d "$stage" ] && [ ! -L "$stage" ] && [ -O "$stage" ] || return 1
    trap 'clear_music_bundle_stage "$stage" || :' EXIT
    # BusyBox awk cannot print a NUL byte. Emit octal escapes for shell printf.
    LC_ALL=C awk '
        BEGIN { alphabet="ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/" }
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
    for item in bilibili-catalog $(music_extra_components); do
        [ -f "$stage/$item" ] && [ ! -L "$stage/$item" ] && [ -O "$stage/$item" ] &&
            chmod 700 "$stage/$item" && mv -f "$stage/$item" "$dir/$item" || return 1
    done
    bundled_music_release >/dev/null || return 1
    prune_music_bundle_versions || :
    return 0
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
    if [ -d "$lx_source_schedule_dir" ] && lx_source_schedule_directory; then
        lx_source_schedule_stop || return 1
    fi
    /usr/bin/lx06-keeper stop "$lx_source_job" >/dev/null 2>&1 || :
    rm -f "$lx_catalogue_cache" "$lx_source_snapshot" "$lx_source_snapshot".* || return 1
    [ ! -e "$bundle_cache" ] && [ ! -L "$bundle_cache" ] && return 0
    lock_music_bundle || return 1
    for version in "$bundle_cache"/*; do
        [ "$version" != "$bundle_cache/lock" ] || continue
        digest=${version##*/}
        [ "${#digest}" -eq 64 ] || return 1
        case "$digest" in *[!a-f0-9]*) return 1;; esac
        [ -d "$version" ] && [ ! -L "$version" ] && [ -O "$version" ] &&
            clear_music_bundle_stage "$version/stage" &&
            rm -f "$version/bilibili-catalog" "$version/login.sh" "$version/qr-png" "$version/music-pcm" &&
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

bili_account=/data/lx06/music-accounts/bilibili

bili_account_ready() {
    [ -f "$bili_account" ] && [ ! -L "$bili_account" ] && [ -O "$bili_account" ] && [ -s "$bili_account" ] || return 1
    case "$(ls -ld "$bili_account")" in -rw-------\ *) return 0;; *) return 1;; esac
}

bili_api() (
    local path="$1" cookie curl_pid= rc=0 parser_mode= requested= singer= album_bv=
    shift
    case "$path" in x/web-interface/wbi/search/type|x/player/pagelist|x/player/playurl) ;; *) exit 1;; esac
    if [ "$path" = x/web-interface/wbi/search/type ] && [ "${1:-}" = --parse-catalog ]; then
        parser_mode="$2" requested="$3" singer="$4"
        shift 4
    elif [ "$path" = x/player/pagelist ] && [ "${1:-}" = --album-parts ]; then
        parser_mode="$1" requested="$2" singer="$3" album_bv="$4"
        shift 4
    fi
    bili_account_ready || exit 2
    cookie=$(head -c 2049 "$bili_account") || exit 1
    [ "${#cookie}" -le 2048 ] || exit 1
    case "$cookie" in *[!A-Za-z0-9%_,=.+/\;\ -]*) exit 1;; DedeUserID=*'; SESSDATA='?*) ;; *) exit 1;; esac
    local temp
    temp=$(mktemp "$state_dir/api.XXXXXX") || exit 1
    trap 'rm -f "$temp"' EXIT
    trap '[ -z "$curl_pid" ] || { kill "$curl_pid" 2>/dev/null || :; wait "$curl_pid" 2>/dev/null || :; }; exit 1' TERM INT HUP
    # Open both ends before unlinking. Even a forced Keeper cancellation
    # releases the response when the last descriptor closes.
    exec 6<"$temp" 7>"$temp"
    rm -f "$temp" || exit 1
    set -- -qfsS --config - --proto '=https' --connect-timeout 2 --max-time 4 \
            --max-filesize 131072 -A 'Mozilla/5.0' -e 'https://www.bilibili.com/' \
            -G "$@" "https://api.bilibili.com/$path" -o -
    # A chunked response can exceed old curl's limit. Keep the kernel cap
    # and let curl report EFBIG as an ordinary write failure.
    trap '' XFSZ
    ulimit -f 256 || exit 1
    if [ "${public_background:-0}" = 1 ]; then
        # A superseded playlist must yield the network lock without waiting
        # for its background catalog response to time out.
        exec 8>&7
        curl "$@" >&8 2>/dev/null <<EOF &
header = "Cookie: $cookie"
EOF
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
        curl "$@" >&7 2>/dev/null <<EOF || rc=$?
header = "Cookie: $cookie"
EOF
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
        # The catalog parser consumes the verified response descriptor.
        # Avoid a second copy of the JSON in shell memory and a pipe process.
        bili_parser "$parser_mode" "$requested" "$singer" ${album_bv:+"$album_bv"} <&6 || {
            rc=$?
            case "$rc" in 13|14) exit "$rc";; esac
            music_trace catalog-response-rejected
            exit 1
        }
        exit 0
    fi
    cat <&6
)

bili_id() {
    [ "${#1}" = 12 ] || return 1
    case "$1" in *[!A-Za-z0-9]*) return 1;; BV*) return 0;; *) return 1;; esac
}

bili_track_id() {
    bili_id "${1%%.*}" || return 1
    case "$1" in
        *.*)
            local cid=${1#*.}
            case "$cid" in ''|0*|*[!0-9]*) return 1;; esac
            [ "${#cid}" -le 13 ];;
    esac
}

bili_search() {
    local mode="$1" query="$2" requested="$3" singer="$4" page="${5:-}"
    set -- --data-urlencode 'search_type=video' --data-urlencode "keyword=$query"
    [ -z "$page" ] || set -- "$@" --data-urlencode "page=$page" --data-urlencode order=click
    if [ -n "${bili_recent_until:-}" ]; then
        set -- "$@" --data-urlencode "pubtime_begin=$((bili_recent_until - 2592000))" \
            --data-urlencode "pubtime_end=$bili_recent_until"
    fi
    bili_api x/web-interface/wbi/search/type --parse-catalog "$mode" "$requested" "$singer" "$@"
}

bili_numeric_title() {
    case "$1" in
        *岁|*歲|*夜|*天|*年|*日|*月|*秒|*号|*號|*万字*|*萬字*) bili_parser --title-hanzi "$1";;
        *) return 1;;
    esac
}

bili_album_catalog() {
    local album="$1" singer="$2" title="$3" sources bv credit rows rc count=0
    [ -n "$album" ] || return 0
    if [ -n "${4:-}" ]; then
        sources=$(bili_parser --cached-bili-search "$4" album "$album" "$singer") || return "$?"
    else
        sources=$(bili_search album "${singer:+$singer }$album 专辑" "$album" "$singer") || return "$?"
    fi
    [ -n "$sources" ] || return 0
    while IFS="$tab" read -r bv credit; do
        bili_id "$bv" && [ -n "$credit" ] || continue
        public_network_allowed || return 5
        rc=0
        rows=$(bili_api x/player/pagelist --album-parts "$title" "$credit" "$bv" --data-urlencode "bvid=$bv") || rc=$?
        [ "$rc" != 5 ] || return 5
        [ "$rc" = 0 ] && [ -n "$rows" ] || continue
        printf '%s\n' "$rows"
        count=$((count + 1))
        [ -n "$title" ] && [ "$count" -lt 3 ] || return 0
    done <<EOF
$sources
EOF
}

# A raw possessive can be part of either field. Keep the complete request
# and ask the catalog to verify each remaining interpretation exactly.
bili_song_resplits() {
    local full="$1" original="$2" rest="$1" candidate tail rows rc tries=0
    while [ "$tries" -lt 4 ]; do
        case "$rest" in *的?*) ;; *) break;; esac
        tail=${rest#*的}
        candidate=${full%"的$tail"}
        rest=$tail
        [ -n "$candidate" ] && [ "$candidate" != "$original" ] || continue
        tries=$((tries + 1))
        rc=0
        rows=$(bili_search song "$candidate $tail" "$tail" "$candidate") || rc=$?
        [ "$rc" = 0 ] || return "$rc"
        if [ -n "$rows" ]; then printf '%s\n' "$rows"; return 0; fi
    done
    return 0
}

bili_catalog() {
    local page="${1:-}" mode="$scope" title="$selection" singer="$artist" query rows exact_query= numeric alternate spoken_title
    case "$mode" in
      song)
        title=${music_title:-${selection#*的}}
        spoken_title=$title
        if numeric=$(bili_numeric_title "$title"); then
            title=$numeric
            exact_query="$singer $title"
        fi
        query="$singer $title";;
      search)
        spoken_title=$title
        if numeric=$(bili_numeric_title "$title"); then title=$numeric; fi
        query="$title";;
      artist) query="$singer 官方MV";;
      album|album-song)
        [ -z "$page" ] || return 0
        rows=$(bili_album_catalog "$music_album" "$singer" "$music_title") || return "$?"
        if [ -n "$rows" ]; then printf '%s\n' "$rows"; return 0; fi
        if [ "$mode" = album ] && [ -n "$singer" ]; then
            # The same suffix can name an album without a performer:
            # e.g. 我要的幸福专辑. Verify that full album title separately.
            bili_album_catalog "${singer}的$music_album" '' ''
            return "$?"
        fi
        return "$?";;
      random) query='官方MV 流行歌曲';;
      chart)
        case "$selection" in *抖音*) query='抖音热门歌曲 原版 MV';; *) query="$selection 官方MV";; esac;;
      theme)
        title=${request_text#播放}
        case "$title" in
            助眠轻音乐) query='助眠 轻音乐 单曲';;
            嗨歌) query='高燃 热血 歌曲 单曲';;
            *主题曲|*插曲) query=$(printf '%s' "$title" | sed -e 's/^电视剧//' -e 's/^电影//' -e 's/的主题曲$/ 主题曲/' -e 's/的插曲$/ 插曲/');;
            *) query="$title";;
        esac;;
      *) return 0;;
    esac
    if [ -n "$page" ]; then
        bili_search "page-$mode" "$query" "$title" "$singer" "$page"
        return $?
    fi
    if [ "$mode" = song ] || [ "$mode" = artist ]; then
        local first_query="${exact_query:-$selection}"
        if [ "$mode" = artist ]; then
            first_query="$query"
            query="$singer 原版 音乐"
        fi
        rows=$(bili_search "$mode" "$first_query" "$title" "$singer") || return "$?"
        if [ -n "$rows" ]; then printf '%s\n' "$rows"; return 0; fi
    fi
    if [ "$mode" = chart ] && [ "$query" = '抖音热门歌曲 原版 MV' ]; then
        rows=$(bili_search chart "$query" "$title" "") || return "$?"
        if [ -n "$rows" ]; then printf '%s\n' "$rows"; return 0; fi
        bili_search chart '抖音热歌 官方MV' "$title" ""
        return "$?"
    fi
    if [ "$mode" = search ] && [ "$spoken_title" != "$title" ]; then
        rows=$(bili_search search "$query" "$title" "$singer") || return "$?"
        if [ -n "$rows" ]; then printf '%s\n' "$rows"; return 0; fi
        bili_search search "$spoken_title" "$title" "$singer"
        return "$?"
    fi
    if [ "$mode" != song ]; then
        bili_search "$mode" "$query" "$title" "$singer"
        return $?
    fi
    if [ "$first_query" != "$query" ]; then
        rows=$(bili_search song "$query" "$title" "$singer") || return "$?"
        if [ -n "$rows" ]; then printf '%s\n' "$rows"; return 0; fi
    fi
    if [ "$spoken_title" != "$title" ]; then
        bili_search song "$singer $spoken_title" "$title" "$singer"
        return "$?"
    fi
    # Constrain verified recognition aliases to the original artist so a
    # similar title from another singer cannot replace the requested song.
    case "$singer:$title" in
        周杰伦:风|周杰伦:風|周杰倫:风|周杰倫:風) alternate=枫;;
        孙燕姿:意见|孫燕姿:意見|孫燕姿:意见|孙燕姿:意見) alternate=遇见;;
        张学友:一路上牛你|張學友:一路上牛你) alternate=一路上有你;;
        *) alternate=;;
    esac
    if [ -n "$alternate" ]; then
        music_trace catalog-speech-correction
        bili_search song "$singer $alternate" "$alternate" "$singer"
        return $?
    fi
    if [ -z "$music_album" ]; then
        rows=$(bili_song_resplits "$selection" "$singer") || return "$?"
        if [ -n "$rows" ]; then printf '%s\n' "$rows"; return 0; fi
        # A plain title such as "最后的战役" has no artist separator at all.
        if [ "$selection" != "$title" ]; then
            rows=$(bili_search search "$selection" "$selection" "") || return "$?"
            if [ -n "$rows" ]; then printf '%s\n' "$rows"; return 0; fi
        fi
    fi
    return 0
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
lx_source_file=/data/lx06/music-lx-source
lx_catalogue_cache=/data/lx06/music-lx-catalogues
lx_source_snapshot=/data/lx06/music-lx-subscription
lx_source_schedule_dir=/tmp/lx06-music-source-schedule
lx_source_job=lx06-music-source-refresh
lx_source_refresh_min_kib=20480
lx_source_default_times='06:00,12:00'
lx_subscription='[{"id":"source_1","fields":{"url":"https://anhe-player.loc.cc/sources/f600412fe0.js"}},{"id":"source_2","fields":{"url":"https://anhe-player.loc.cc/sources/89b501e4bd.js"}}]'
lx_source_name='洛雪·汽水音乐'

# Fetch bounded data without redirects or shell interpretation.
lx_get() (
    umask 077
    # This function already runs in a subshell. BusyBox ash unwinds local
    # variables before the exit trap, so keep the scratch path in its scope.
    body=$(mktemp /tmp/lx06-music-data.XXXXXX) || exit 1
    trap 'rm -f "$body"' EXIT
    trap 'exit 1' HUP INT TERM
    trap '' XFSZ
    ulimit -f 256 || exit 1
    curl -qfsS --proto '=https' --connect-timeout 2 --max-time 5 --max-filesize 131072 \
        -A 'Mozilla/5.0' "$@" -o "$body" || exit 1
    [ "$(wc -c <"$body")" -le 131072 ] || exit 1
    cat "$body"
)

# The editor accepts the release's subscription URLs as text. A supported
# manifest supplies only a known route name to the native player.
lx_source_proxy() {
    case "$1" in
        gh-proxy.org|gh.llkk.cc|github.moeyy.xyz|ghproxy.cn|gh.api.99988866.xyz|ghp.ci|ghproxy.net)
            return 0;;
        *) return 1;;
    esac
}

lx_source_link() (
    local url="$1" leaf host path
    [ "${#url}" -le 220 ] || return 1
    case "$url" in *"$newline"*|*,*) return 1;; esac
    url=$(printf '%s' "$url" | sed 's/\\\([:./]\)/\1/g;s/\\$//;s/^[[:space:]]*//;s/[[:space:]]*$//')
    case "$url" in
        https://anhe-player.loc.cc/sources/*.js)
            leaf=${url#https://anhe-player.loc.cc/sources/}
            leaf=${leaf%.js}
            case "$leaf" in ''|*[!0-9a-fA-F]*) return 1;; esac
            [ "${#leaf}" -le 64 ] && printf '%s\n' "$url"
            return "$?";;
        https://github.com/pdone/lx-music-source/blob/main/*)
            url="https://raw.githubusercontent.com/pdone/lx-music-source/main/${url#*/blob/main/}";;
        https://raw.githubusercontent.com/pdone/lx-music-source/main/*) ;;
        https://*/*)
            path=${url#https://}; host=${path%%/*}; path=${path#*/}
            lx_source_proxy "$host" || return 1
            path=${path#https://}
            case "$path" in raw.githubusercontent.com/pdone/lx-music-source/main/*) ;; *) return 1;; esac
            url="https://$host/$path";;
        *) return 1;;
    esac
    leaf=${url#*/lx-music-source/main/}
    case "$leaf" in */latest.js) leaf=${leaf%/latest.js};; *) return 1;; esac
    case "$leaf" in ''|*[!a-z0-9_-]*) return 1;; esac
    [ "${#leaf}" -le 32 ] && printf '%s\n' "$url"
)

# Read the repeat editor and the scalar saved by earlier releases.
lx_source_config_links() (
    local row index candidate link seen=
    case "$1" in
        ''|'[]') return 0;;
        '['*']')
            row="{\"rows\":$1}"
            if get "$row" '@.rows[3]' >/dev/null 2>&1; then return 1; fi
            for index in 0 1 2; do
                get "$row" "@.rows[$index]" >/dev/null 2>&1 || break
                candidate=$(get "$row" "@.rows[$index].fields.url") || return 1
                [ -n "$candidate" ] || continue
                link=$(lx_source_link "$candidate") || return 1
                case "$newline$seen$newline" in *"$newline$link$newline"*) return 1;; esac
                seen="${seen:+$seen$newline}$link"
            done
            [ -z "$seen" ] || printf '%s\n' "$seen";;
        *) lx_source_link "$1";;
    esac
)

lx_source_rows() {
    local link index=0 delimiter=
    printf '['
    while IFS= read -r link; do
        [ -n "$link" ] || continue
        index=$((index+1))
        printf '%s{"id":"source_%s","fields":{"url":"%s"}}' "$delimiter" "$index" "$link"
        delimiter=,
    done
    printf ']'
}

# The rc83 settings helper rejects a stored scalar once a field becomes a
# repeat. Convert that one value under the settings store's existing lock.
lx_source_migrate_scalar() (
    local dir=/data/lx06/script-settings app file stored raw urls rows
    app=${installed_script##*/}
    [ "$installed_script" = "/data/lx06/apps/$app" ] || return 1
    case "$app" in ''|.*|*[!A-Za-z0-9_.-]*) return 1;; esac
    file="$dir/$app.json"
    [ -e "$file" ] || return 0
    [ -d "$dir" ] && [ ! -L "$dir" ] && [ -O "$dir" ] &&
        [ ! -L "$dir/.lock" ] || return 1
    umask 077
    exec 6>>"$dir/.lock"
    flock -n 6 || { sleep .2; flock -n 6; } || return 1
    [ -f "$file" ] && [ ! -L "$file" ] && [ -O "$file" ] &&
        [ "$(wc -c <"$file")" -le 8192 ] || return 1
    stored=$(cat "$file") || return 1
    raw=$(get "$stored" '@.lx_source_urls') || return 0
    case "$raw" in '['*']') return 0;; esac
    urls=$(lx_source_config_links "$raw") || return 1
    rows=$(printf '%s\n' "$urls" | lx_source_rows) || return 1
    . /usr/share/libubox/jshn.sh
    json_load "$stored" || return 1
    json_add_string lx_source_urls "$rows"
    temp=$(mktemp "$dir/.music-source.XXXXXX") || return 1
    trap 'rm -f "$temp"' EXIT
    trap 'exit 1' HUP INT TERM
    json_dump >"$temp" && mv -f "$temp" "$file"
)

lx_source_cache_path() {
    local digest
    digest=$(printf '%s' "$1" | sha256sum) || return 1
    printf '%s.%s\n' "$lx_source_snapshot" "${digest%% *}"
}

lx_source_snapshot_read() (
    local tag link checked version endpoint routes file
    file=$(lx_source_cache_path "$1") || return 1
    for file in "$file" "$lx_source_snapshot"; do
        [ -f "$file" ] && [ ! -L "$file" ] && [ -O "$file" ] &&
            [ "$(wc -c <"$file")" -le 1049600 ] || continue
        {
            IFS= read -r tag && [ "$tag" = 'LX06-MUSIC-SOURCE-1' ] &&
                IFS= read -r link && [ "$link" = "$1" ] &&
                IFS="$tab" read -r checked version endpoint &&
                IFS= read -r routes
        } <"$file" || continue
        case "$endpoint" in track|track_v2) ;; *) continue;; esac
        case "$2" in
            endpoint) printf '%s\n' "$endpoint";;
            routes) printf '%s\n' "$routes" | tr ',:' '\n ' | lx_catalogue_routes;;
            checked)
                case "$checked" in ''|*[!0-9]*) continue;; esac
                [ "${#checked}" -le 11 ] && [ "$checked" -gt 0 ] || continue
                printf '%s\n' "$checked";;
            *) return 1;;
        esac
        return "$?"
    done
    return 1
)

# Keep the larger subscription limit separate from normal search responses.
# Subscriptions are parsed as data and are never passed to a JS runtime.
lx_source_download() (
    trap '' XFSZ
    ulimit -f 2048 || exit 1
    curl -qfsS --proto '=https' --connect-timeout 3 --max-time "$3" --max-filesize 1048576 \
        -A 'Mozilla/5.0' "$1" -o "$2" &&
        [ -s "$2" ] && [ "$(wc -c <"$2")" -le 1048576 ]
)

lx_source_contains() {
    case "$newline$1$newline" in *"$newline$2$newline"*) return 0;; esac
    return 1
}

lx_source_manifest() {
    LC_ALL=C awk '
        NR==1 && /^[[:space:]]*</ {bad=1}
        /^[ \t]*\*[ \t]+@version[ \t]+/ && $3 ~ /^[a-zA-Z0-9_.-]+$/ && length($3)<=32 {if (!version) version=$3}
        /QISHUI_H5_API/ && /https:\/\/api\.qishui\.com\/luna\/h5\/track/ {
            if ($0 ~ /api\.qishui\.com\/luna\/h5\/track_v2["\047]/) endpoint="track_v2"
            else if ($0 ~ /api\.qishui\.com\/luna\/h5\/track["\047]/) endpoint="track"
        }
        END {
            if (bad) exit 1
            printf "%s\t%s\n", version ? version : "-", endpoint ? endpoint : "track_v2"
        }
    '
}



lx_source_refresh_times() {
    printf '%s\n' "$1" | LC_ALL=C awk -F, '
        NR>1 {invalid=1}
        NR==1 && $0 ~ /^[ \t]*$/ {next}
        NR==1 {
            for (i=1; i<=NF; i++) {
                t=$i
                gsub(/^[ \t]+|[ \t]+$/, "", t)
                if (t !~ /^[0-2][0-9]:[0-5][0-9]$/ || substr(t,1,2)+0>23) {invalid=1; break}
                if (!seen[t]++) slots[++count]=t
            }
        }
        END {
            if (invalid) exit 1
            for (i=1; i<=count; i++) printf "%s%s", (i>1 ? "," : ""), slots[i]
            if (count) printf "\n"
        }
    '
}

lx_source_schedule_directory() {
    (umask 077; mkdir "$lx_source_schedule_dir" 2>/dev/null) || :
    [ -d "$lx_source_schedule_dir" ] && [ ! -L "$lx_source_schedule_dir" ] && [ -O "$lx_source_schedule_dir" ] || return 1
    case "$(LC_ALL=C ls -ld "$lx_source_schedule_dir")" in drwx------\ *) return 0;; *) return 1;; esac
}

lx_source_schedule_plan() (
    local mode setting interval
    mode=$(get "$1" '@.lx_source_schedule_mode') || mode=fixed
    case "$mode" in
        fixed)
            setting=$(get "$1" '@.lx_source_update_times') || setting=$lx_source_default_times
            setting=$(lx_source_refresh_times "$setting") || return 1
            [ -z "$setting" ] || printf '%s\n' "$setting" | tr ',' '\n'
            ;;
        interval)
            setting=$(get "$1" '@.lx_source_interval_minutes') || setting=30
            [ -n "$setting" ] || return 0
            interval=$(printf '%s\n' "$setting" | LC_ALL=C awk '
                NR!=1 || $0 !~ /^[0-9]+$/ || length($0)>5 || $0+0<1 || $0+0>10080 {exit 1}
                {print ($0+0)*60}
            ') || return 1
            printf '@interval %s\n' "$interval"
            ;;
        *) return 1;;
    esac
)

lx_source_schedule_stop() {
    rm -f "$lx_source_schedule_dir/times" "$lx_source_schedule_dir/.interval-next" || return 1
    ubus -t 1 call service delete '{"name":"lx06-music-source-refresh"}' >/dev/null 2>&1 || :
}

lx_source_schedule_sync() (
    local saved raw link entries existing anchor services request timer arg app
    app=${installed_script#/data/lx06/apps/}
    [ "$installed_script" = "/data/lx06/apps/$app" ] || return 1
    case "$app" in .*|*[!a-zA-Z0-9_.-]*) return 1;; *.sh) ;; *) return 1;; esac
    lx_source_schedule_directory || return 1
    exec 8>"$lx_source_schedule_dir/.schedule-lock"
    flock -n 8 || { sleep 0.2; flock -n 8; } || return 1
    saved=$(/usr/lib/lx06/script-settings show "$installed_script") || return 1
    entries=$(lx_source_schedule_plan "$(get "$saved" '@.values')") || return 1
    raw=$(get "$saved" '@.values.lx_source_urls') || raw=$lx_subscription
    link=$(lx_source_config_links "$raw") || return 1
    if [ -z "$entries" ] || [ -z "$link" ]; then lx_source_schedule_stop; return $?; fi
    existing=$(cat "$lx_source_schedule_dir/times" 2>/dev/null) || existing=
    case "$entries" in
        '@interval '*)
            case "$existing" in
                "$entries "*) entries=$existing;;
                *) anchor=$(uptime_millis) || return 1; entries="$entries $anchor";;
            esac;;
    esac
    if [ "$entries" != "$existing" ]; then
        umask 077
        schedule_tmp=$(mktemp "$lx_source_schedule_dir/.times.XXXXXX") || return 1
        trap 'rm -f "$schedule_tmp"' EXIT
        trap 'exit 1' HUP INT TERM
        printf '%s\n' "$entries" >"$schedule_tmp" &&
            mv -f "$schedule_tmp" "$lx_source_schedule_dir/times" || return 1
    fi
    services=$(ubus -t 1 call service list '{"name":"lx06-music-source-refresh"}') || return 1
    # Compare the complete timer program before reusing an existing service.
    # Keep the resident process small. Load this full script only for a due
    # update, under Keeper, independently of all playback jobs.
    timer='
        umask 077
        schedule=$1
        script=$2
        job=$3
        floor=$4
        last=
        if [ -f "$schedule/.last-slot" ]; then read -r last <"$schedule/.last-slot" || :; fi
        while [ -r "$schedule/times" ]; do
            token=
            read -r mode interval anchor <"$schedule/times" || { sleep 5; continue; }
            if [ "$mode" = "@interval" ]; then
                case "$interval" in ""|*[!0-9]*) sleep 5; continue;; esac
                case "$anchor" in ""|*[!0-9]*) sleep 5; continue;; esac
                read -r uptime _ </proc/uptime || { sleep 5; continue; }
                now=${uptime%%.*}
                deadline=$((anchor/1000+interval))
                if [ -r "$schedule/.interval-next" ] &&
                   read -r prior_interval prior_anchor prior_deadline <"$schedule/.interval-next" &&
                   [ "$prior_interval" = "$interval" ] && [ "$prior_anchor" = "$anchor" ]; then
                    case "$prior_deadline" in ""|*[!0-9]*) ;; *) deadline=$prior_deadline;; esac
                fi
                delay=$((deadline-now))
                if [ "$delay" -le 0 ]; then
                    token="interval:$interval:$anchor"
                    delay=5
                elif [ "$delay" -gt 5 ]; then delay=5
                fi
            else
                set -- $(date "+%Y%m%d%H%M %H:%M %S")
                [ "$#" = 3 ] || { sleep 5; continue; }
                delay=$((60-${3#0}))
                if [ "$1" != "$last" ] && grep -Fxq -- "$2" "$schedule/times"; then token=$2; fi
            fi
            if [ -n "$token" ]; then
                available=
                while read -r key value _; do
                    [ "$key" = MemAvailable: ] || continue
                    available=$value
                    break
                done </proc/meminfo
                if [ "${available:-0}" -lt "$floor" ]; then
                    printf "%s\n" "deferred: available=${available:-0} KiB" >"$schedule/.last-dispatch"
                    sleep 5
                    continue
                fi
                if /usr/bin/lx06-keeper start "$job" --root --timeout 60 -- /bin/nice -n 8 /bin/sh "$script" --music-source-tick "$token" >"$schedule/.last-dispatch" 2>&1; then
                    if [ "$mode" = "@interval" ]; then
                        printf "%s %s %s\n" "$interval" "$anchor" "$((now+interval))" >"$schedule/.interval-next.new" &&
                            mv -f "$schedule/.interval-next.new" "$schedule/.interval-next"
                    else
                        last=$1
                        printf "%s\n" "$1" >"$schedule/.last-slot"
                    fi
                else
                    sleep 5
                    continue
                fi
            fi
            sleep "$delay"
        done
    '
    . /usr/share/libubox/jshn.sh
    json_init
    if [ "$(get "$services" '@["lx06-music-source-refresh"].instances.timer.command[2]' || :)" = "$timer" ] &&
       [ "$(get "$services" '@["lx06-music-source-refresh"].instances.timer.running' || :)" = true ]; then return 0; fi
    json_add_string name "$lx_source_job"
    json_add_object instances
    json_add_object timer
    json_add_array command
    for arg in /bin/sh -c "$timer" sh "$lx_source_schedule_dir" "$installed_script" "$lx_source_job" "$lx_source_refresh_min_kib"; do
        json_add_string '' "$arg"
    done
    json_close_array
    json_add_array respawn
    json_add_string '' 3600
    json_add_string '' 5
    json_add_string '' 5
    json_close_array
    json_close_object
    json_close_object
    request=$(json_dump) || return 1
    ubus -t 1 call service set "$request" >/dev/null
)

lx_source_scheduled_links() (
    local saved raw plan mode interval anchor
    saved=$(/usr/lib/lx06/script-settings show "$installed_script") || return 1
    plan=$(lx_source_schedule_plan "$(get "$saved" '@.values')") || return 1
    case "$plan" in
        '@interval '*)
            read -r mode interval anchor <"$lx_source_schedule_dir/times" || return 1
            [ "$mode $interval" = "$plan" ] && [ "$1" = "interval:$interval:$anchor" ] || return 1;;
        *)
            [ -n "$1" ] && lx_source_contains "$plan" "$1" || return 1;;
    esac
    raw=$(get "$saved" '@.values.lx_source_urls') || raw=$lx_subscription
    lx_source_config_links "$raw"
)

lx_source_publish() (
    local link="$1" body="$2" info="$3" routes="$4" version endpoint packed target now
    IFS="$tab" read -r version endpoint <<EOF
$info
EOF
    [ -n "$version" ] && [ -n "$endpoint" ] || return 1
    packed=$(printf '%s\n' "$routes" | LC_ALL=C awk '{printf "%s%s:%s", (NR>1 ? "," : ""), $1, $2}') || return 1
    now=$(date +%s) || return 1
    target=$(lx_source_cache_path "$link") || return 1
    umask 077
    publish=$(mktemp "$target.XXXXXX") || return 1
    trap 'rm -f "$publish"' EXIT
    trap 'exit 1' HUP INT TERM
    {
        printf 'LX06-MUSIC-SOURCE-1\n%s\n%s\t%s\t%s\n%s\n' "$link" "$now" "$version" "$endpoint" "$packed" &&
            cat "$body"
    } >"$publish" && mv -f "$publish" "$target"
)

lx_source_prune() (
    local link file keep=
    while IFS= read -r link; do
        [ -n "$link" ] || continue
        file=$(lx_source_cache_path "$link") || return 1
        keep="${keep:+$keep$newline}$file"
    done <<EOF
$1
EOF
    for file in "$lx_source_snapshot".*; do
        [ -f "$file" ] || continue
        lx_source_contains "$keep" "$file" || rm -f -- "$file"
    done
)

# Audited catalogue declarations pinned to their file bytes.
lx_source_directory_routes() {
    case "$1" in
        05631b29ff18a4b8688b4464abf0f38952474cd4d8d6c4149c365b0190c7fd28) printf '%s\n' 'kg P' 'tx P' 'wy P' 'kw P' 'mg P';;
        08f2fcd707ac0e03ac2d57a229535dd528a7dee5aa1909d03707a0cb01fa96e9) printf '%s\n' 'kg P' 'tx P' 'wy P' 'kw P';;
        0caf26e8d20b6546c0487c7f69701926b52140f3c0be5138580d7ceddfc8cc2e) printf '%s\n' 'kg P' 'tx P' 'wy P' 'kw P' 'mg P' 'qs P';;
        0f48bdab4205e4423397f970b926565085a5af4f3b8a8a19f4cdc0e755647cd5) printf '%s\n' 'kg P' 'tx P' 'wy P' 'kw P' 'mg P' 'qs P';;
        15c166987edde41cf5917b3160c0ab253ff17e5e6bc6765c9eaa11a822c4aa97) printf '%s\n' 'tx P' 'wy P' 'kw P' 'kg P' 'mg P';;
        32ff5f7b44c1d7d038cb548cb6fac0349befb538bdae26fb658684115e823427) printf '%s\n' 'kg P' 'tx P' 'wy P' 'kw P' 'mg P';;
        337376552140487185c66eb3d7ffc2fc162135ed6f5a4fe683ee37f1b1799d2a) printf '%s\n' 'kg P' 'tx P' 'wy P' 'kw P';;
        42c54cfcee9519e5057bb08b9d56855b977d343f29c6867b1421c516e4922004) printf '%s\n' 'kg P' 'tx P' 'wy P' 'kw P' 'mg P';;
        46353bdc145c0cef0832538e8d7d994aae287d91b186e9d5d06d1ea1da661a20) printf '%s\n' 'kg P' 'tx P' 'wy P' 'kw P' 'mg P';;
        49486cab064e64d5ad63723e670c44ee55eadadcc790ccf493351fbde64284d7) printf '%s\n' 'kg P' 'tx P' 'wy P' 'kw P' 'mg P' 'qs P';;
        4a81129240ecae3ebf6b42f28c73e2d37bbcb6fccac9a73a401d90cdd36bee5f) printf '%s\n' 'tx P' 'wy P' 'kw P' 'mg P';;
        4faa246e52a78d8e3a26989a05f49be1cbb83c703fc0be797e9f1d438cdb27a3) printf '%s\n' 'kg P' 'tx P' 'wy P' 'kw P' 'mg P';;
        575c6a9cde2db14a7ebac8e4bf1b1c04516daa598bc7a6c247796e5afe7816f4) printf '%s\n' 'kg P' 'tx P' 'wy P' 'kw P' 'mg P';;
        5dd4752c16c17f7bab45dccf87dcd3f3c2a6e251e62bad68bde9554bfd275f79) printf '%s\n' 'kg P' 'tx P' 'wy P' 'kw P' 'mg P';;
        820403360953c039c8697d670ca9b3bc78a89f61cc85f555a1cb150b0ac0258a) printf '%s\n' 'kg P' 'tx P' 'wy P' 'kw P' 'mg P';;
        86f6c05f8fef7169fd010a1da362824b5c4b7f5695f89d384fe53564f3fa88d2) printf '%s\n' 'kg P' 'tx P' 'wy P' 'kw P' 'mg P';;
        9c35f66bf39c6b66e6dc64d3df27535f329a5e146fe80921406f5db910f63e33) printf '%s\n' 'kg P' 'tx P' 'wy P' 'kw P' 'mg P';;
        a4f25710ea8c993e20626df2345fb933607eb4b91b794bd323f954e7085b94df) printf '%s\n' 'kg P' 'tx P' 'wy P' 'kw P' 'mg P';;
        a711e152c4f28c32fd46b38839a70f476e0b669905773a90e2ce63246136af47) printf '%s\n' 'kg P' 'tx P' 'wy P' 'kw P' 'mg P';;
        a72f8a06e6aedc5ec822ed3152deb15809408849c8089f559d24984d966deab9) printf '%s\n' 'kg P' 'wy P' 'kw P' 'mg P';;
        a9adeb456690b523008038224091cee31977606302d79082eb06adb3c75c9146) printf '%s\n' 'kg P' 'tx P' 'wy P' 'kw P' 'mg P';;
        c630fa29c6f7f1b7edd6b7a17b0e122cae475161d1e055d5082a8a250197f1c2) printf '%s\n' 'kg P' 'tx P' 'wy P' 'kw P' 'mg P';;
        d10c9c28823b5c2ce4e3fef3b25b8ff16d2d165bd0883e2b866900ef7c0dc0ee) printf '%s\n' 'tx P' 'wy P' 'kw P' 'mg P';;
        d186346cec8f813dc447bebcc4d5a29a5ad41f62c90102edb196d67cc870eaf2) printf '%s\n' 'kg P' 'tx P' 'wy P' 'kw P' 'mg P' 'qs P';;
        d694275f382427d3fef809fc77338ef014dc330af710cca6b3233ece8740510f) printf '%s\n' 'tx P' 'wy P' 'kw P' 'kg P' 'mg P';;
        f5d589c4ebe583800b25fe12e35dfd4f807f1758bfbea83054df4b9a4f95aa29) printf '%s\n' 'kg P' 'tx P' 'wy P' 'kw P';;
        *) return 1;;
    esac
}
# Read literal compact sources:{...} tables as data. A known key must have
# its own actions array before it can enable the built-in public catalogue.
lx_source_compact_catalogues() {
    LC_ALL=C awk '
        function next_token(    c,d,i,out,q) {
            while (pos<=length(line)) {
                c=substr(line,pos++,1)
                if (c ~ /[[:space:]]/) continue
                if (c=="\"" || c=="\047") {
                    q=c; out=""; i=0
                    while (pos<=length(line)) {
                        d=substr(line,pos++,1)
                        if (d=="\\") {pos++; i=80; continue}
                        if (d==q) break
                        if (i++<30) out=out d
                    }
                    return (i>0 && i<=30 && out ~ /^[A-Za-z_][A-Za-z0-9_]*$/) ? out : "#"
                }
                if (c==sprintf("%c",96)) {
                    while (pos<=length(line)) {
                        d=substr(line,pos++,1)
                        if (d=="\\") pos++
                        else if (d==c) break
                    }
                    return "#"
                }
                if (c ~ /[A-Za-z_$]/) {
                    i=pos
                    while (pos<=length(line) && substr(line,pos,1) ~ /[A-Za-z0-9_$]/) pos++
                    return c substr(line,i,pos-i)
                }
                return c
            }
            return ""
        }
        length($0)>1000 && /sources[ \t]*["\047]?[ \t]*:[ \t]*\{/ {
            line=$0
            pos=1; depth=0; entry=""; support=0
            while ((token=next_token())!="") {
                if (!depth && token=="sources") {
                    if (next_token()==":" && next_token()=="{") {
                        depth=1; entry=""; support=0
                    }
                    continue
                }
                if (!depth) continue
                if (depth==1 && token ~ /^(qs|wy|tx|kg|kw|mg)$/) {
                    entry=token; support=0
                    token=next_token()
                    if (token==":") token=next_token()
                    if (token!="{") entry=""
                }
                if (depth==2 && entry!="" && token=="actions") {
                    token=next_token()
                    if (token==":") {
                        token=next_token()
                        if (token=="[") support=1
                    }
                }
                if (token=="{" || token=="[" || token=="(") depth++
                if (token=="}" || token=="]" || token==")") {
                    depth--
                    if (depth==1 && entry!="") {
                        if (support && !seen[entry]++) print entry,"P"
                        entry=""; support=0
                    }
                }
            }
        }'
}

lx_source_download_candidates() {
    local url="$1" path direct preferred= host
    case "$url" in
        https://raw.githubusercontent.com/pdone/lx-music-source/main/*)
            direct=$url;;
        https://*/raw.githubusercontent.com/pdone/lx-music-source/main/*)
            path=${url#https://}
            preferred=${path%%/*}
            lx_source_proxy "$preferred" || return 1
            direct="https://${path#*/}";;
        *) printf '%s\n' "$url"; return;;
    esac
    case "$preferred" in
        ''|gh-proxy.org) ;;
        *) printf '%s\n' "$url";;
    esac
    printf '%s\n' "$direct"
    case "$preferred" in
        ''|gh-proxy.org) ;;
        *) printf 'https://%s/%s\n' "$preferred" "$direct";;
    esac
    for host in gh.llkk.cc github.moeyy.xyz ghproxy.cn gh.api.99988866.xyz ghp.ci ghproxy.net; do
        [ "$host" != "$preferred" ] || continue
        printf 'https://%s/%s\nhttps://%s/%s\n' "$host" "${direct#https://}" "$host" "$direct"
    done
}

lx_source_catalogue_file() (
    local body="$1" routes digest
    if routes=$(lx_catalogue_declared_routes <"$body"); then printf '%s\n' "$routes"; return 0; fi
    if routes=$(lx_source_compact_catalogues <"$body" | lx_catalogue_routes); then
        printf '%s\n' "$routes"
        return 0
    fi
    digest=$(sha256sum "$body") || return 1
    digest=${digest%% *}
    if [ "$digest" = f7a661f01af7ea23035d5fac3b89d7c756372fc8a64bbfd649918f8a101cbf33 ]; then
        lx_source_juhe_routes | lx_catalogue_routes
    else
        lx_source_directory_routes "$digest"
    fi
)

# This audited script obtains its platform table from one JSON endpoint.
# Request only that declaration. Never use request or URL instructions
# supplied by a subscription or by the response.
lx_source_juhe_routes() (
    local metadata code
    metadata=$(lx_get --max-time 3 'https://api.music.lerd.dpdns.org/init.conf') || return 1
    [ "$(get "$metadata" '@.code')" = 200 ] || return 1
    for code in qs wy tx kg kw mg; do
        if get "$metadata" "@.data.init.sources.$code.actions[*]" | grep -Fxq musicUrl; then
            printf '%s P\n' "$code"
        fi
    done
)

lx_source_discover() (
    local link="$1" body="$2" timeout="$3" info routes candidates candidate result=5
    local started now budget remaining ceiling seconds digest examined=
    candidates=$(lx_source_download_candidates "$link") || return 5
    started=$(uptime_millis) || return 5
    budget=$((timeout * 1000))
    while IFS= read -r candidate; do
        [ -n "$candidate" ] || continue
        now=$(uptime_millis) || break
        remaining=$((started + budget - now))
        [ "$remaining" -ge 200 ] || break
        case "$candidate" in
            https://anhe-player.loc.cc/*) ceiling=$budget;;
            https://raw.githubusercontent.com/*) ceiling=4500;;
            *)
                # A failed mirror must leave time to contact GitHub directly.
                ceiling=2000
                [ "$budget" -gt 3000 ] || ceiling=950;;
        esac
        [ "$remaining" -le "$ceiling" ] || remaining=$ceiling
        seconds=$(printf '%d.%03d' "$((remaining/1000))" "$((remaining%1000))")
        if ! lx_source_download "$candidate" "$body" "$seconds"; then continue; fi
        result=6
        info=$(lx_source_manifest <"$body") || continue
        digest=$(sha256sum "$body") || continue
        digest=${digest%% *}
        lx_source_contains "$examined" "$digest" && continue
        examined="${examined:+$examined$newline}$digest"
        routes=$(lx_source_catalogue_file "$body") || continue
        printf '%s\n%s\n' "$info" "$routes"
        return 0
    done <<EOF
$candidates
EOF
    return "$result"
)

lx_source_refresh_room() {
    local key available
    while read -r key available _; do
        [ "$key" = MemAvailable: ] || continue
        [ "$available" -ge "$lx_source_refresh_min_kib" ]
        return $?
    done </proc/meminfo
    return 1
}

lx_source_refresh_note() {
    printf 'slot=%s source=%s %s\n' "$1" "$2" "$3" >&2
}

# Complete and clean up each address before fetching the next one. Readers
# keep using the previous snapshot until the replacement is validated.
lx_source_refresh() (
    local mode="$1" urls="$2" slot="${3:-}" current good=0 fail=0 index=0 link info routes timeout=8 attempt outcome stale
    lx_source_schedule_directory || return 7
    exec 7>"$lx_source_schedule_dir/.refresh-lock"
    flock -n 7 || return 3
    umask 077
    for stale in "$lx_source_schedule_dir"/.refresh.??????; do
        [ -d "$stale" ] && [ ! -L "$stale" ] || continue
        rm -f -- "$stale/source.js" && rmdir "$stale" || return 7
    done
    scratch=$(mktemp -d "$lx_source_schedule_dir/.refresh.XXXXXX") || return 7
    trap 'rm -f -- "$scratch/source.js"; rmdir "$scratch"' EXIT
    trap 'exit 1' HUP INT TERM
    [ "$mode" != missing ] || timeout=3
    while IFS= read -r link; do
        [ -n "$link" ] || continue
        if [ "$mode" = missing ] &&
            { lx_source_snapshot_read "$link" routes || lx_catalogue_read "$link"; } >/dev/null; then
            continue
        fi
        index=$((index+1))
        if [ "$mode" = scheduled ]; then
            current=$(lx_source_scheduled_links "$slot") || return 4
            lx_source_contains "$current" "$link" || continue
            for attempt in 1 2 3; do
                lx_source_refresh_room && break
                sleep 2
            done
            if ! lx_source_refresh_room; then
                fail=$((fail+1))
                lx_source_refresh_note "$slot" "$index" result=low-memory
                continue
            fi
            lx_source_refresh_note "$slot" "$index" start
        fi
        outcome=publish-failed
        if info=$(lx_source_discover "$link" "$scratch/source.js" "$timeout"); then
            if [ "$mode" = scheduled ]; then
                current=$(lx_source_scheduled_links "$slot") || return 4
            else
                current=$(lx_catalogue_active_links) || return 7
            fi
            routes=${info#*"$newline"}
            if lx_source_contains "$current" "$link" && [ "$routes" != "$info" ] &&
                lx_source_publish "$link" "$scratch/source.js" "${info%%"$newline"*}" "$routes"; then
                outcome=updated
            fi
        else
            case "$?" in 5) outcome=download-failed;; *) outcome=manifest-invalid;; esac
        fi
        rm -f -- "$scratch/source.js" || return 7
        if [ "$outcome" = updated ]; then good=$((good+1)); else fail=$((fail+1)); fi
        if [ "$mode" = scheduled ]; then
            lx_source_refresh_note "$slot" "$index" "result=$outcome"
        fi
    done <<EOF
$urls
EOF
    if [ "$mode" = missing ] && [ "$index" = 0 ]; then
        printf '%s\n' '0 0'
        return 0
    fi
    if [ "$mode" = scheduled ]; then
        current=$(lx_source_scheduled_links "$slot") || return 4
    else
        current=$(lx_catalogue_active_links) || return 7
    fi
    lx_source_prune "$current" || return 7
    printf '%s %s\n' "$good" "$fail"
)

lx_source_tick() (
    local slot="$1" links counts
    links=$(lx_source_scheduled_links "$slot") && [ -n "$links" ] || return 0
    if counts=$(lx_source_refresh scheduled "$links" "$slot"); then
        printf 'slot=%s updated=%s failed=%s\n' "$slot" "${counts% *}" "${counts#* }" >&2
    else
        printf 'slot=%s refresh-stopped code=%s\n' "$slot" "$?" >&2
    fi
)

lx_qishui_json() {
    local path="$1"
    shift
    case "$path" in sug|h5/track|h5/track_v2) ;; *) return 1;; esac
    lx_get --max-time "${LX_QISHUI_TIMEOUT:-2}" --get "$@" "https://api.qishui.com/luna/$path"
}

# Read declared capabilities as data. Only the fixed routes below are called.
lx_source_catalogues() {
    LC_ALL=C awk '
        function remember(key, search) {
            if (key=="" || length(key)>12 || seen[key]++) return
            if (size<12) { codes[++size]=key; cansearch[key]=search }
        }
        function platform_keys(text, parts, n, i, key) {
            n=split(text,parts,",")
            for (i=1;i<=n;i++) {
                key=parts[i]
                if (key !~ /^[ \t]*["\047]?(qs|wy|tx|kw|kg|mg)["\047]?[ \t]*:/) continue
                sub(/:.*/,"",key); gsub(/[ \t"\047]/,"",key)
                if (!aggregate_seen[key]++) aggregate_codes[++aggregate_size]=key
            }
        }
        function capability(key, line, actions, closing) {
            if (length(key)>12 || key=="" || !match(line, /actions[ \t]*:[ \t]*\[/)) return
            actions=substr(line,RSTART+RLENGTH)
            closing=index(actions,"]")
            if (!closing) return
            actions=substr(actions,1,closing-1)
            if (actions ~ /["\047](musicUrl|search)["\047]/) remember(key,actions ~ /["\047]search["\047]/)
        }
        /QISHUI_H5_API.*https:\/\/api\.qishui\.com\/luna\/h5\/track/ { qs=1 }
        /CHKSZ_API.*https:\/\/api\.chksz\.top\/api["\047]/ { wy=1 }
        /https:\/\/oiapi\.net\/api\/Kuwo["\047]/ { kw=1 }
        /https:\/\/api\.xcvts\.cn\/api\/music\/migu["\047]/ { mg=1 }
        # Aggregate manifests derive registered source keys from a literal table.
        /^[ \t]*const[ \t]+PLATFORM_QUALITIES[ \t]*=[ \t]*\{/ {
            platform_table=1
            aggregate_line=$0
            sub(/^[^{]*\{/,"",aggregate_line)
        }
        platform_table {
            if (aggregate_line=="") aggregate_line=$0
            close_table=index(aggregate_line,"}")
            if (close_table) {
                aggregate_line=substr(aggregate_line,1,close_table-1)
                platform_table=0
            }
            sub(/\/\/.*/,"",aggregate_line)
            platform_keys(aggregate_line)
            aggregate_line=""
        }
        /^[ \t]*Object\.keys\(PLATFORM_QUALITIES\)\.forEach\([ \t]*platform[ \t]*=>[ \t]*\{/ {
            aggregate_loop=1; next
        }
        aggregate_loop && /^[ \t]*sourceConfig\[platform\][ \t]*=[ \t]*\{/ { aggregate_entry=1; next }
        aggregate_entry && /^[ \t]*actions[ \t]*:[ \t]*\[[ \t]*["\047]musicUrl["\047][ \t]*\]/ { aggregate_music=1 }
        aggregate_entry && /^[ \t]*\}/ { aggregate_entry=0 }
        /^[ \t]*\}\);/ { aggregate_loop=0 }
        /^[ \t]*sources[ \t]*:[ \t]*sourceConfig[ \t]*,?[ \t]*$/ { aggregate_publish=1 }
        /^[ \t]*const[ \t]+CONFIG[ \t]*=[ \t]*\{/ {
            config_table=1; match($0,/^[ \t]*/); config_indent=RLENGTH; next
        }
        config_table {
            match($0,/^[ \t]*/)
            if (RLENGTH==config_indent && $0 ~ /^[ \t]*\};/) config_table=0
            else if ($0 ~ /^[ \t]*(tx|wy|kw|kg|mg|qs)[ \t]*:[ \t]*\{/) {
                name=$0; sub(/^[ \t]*/,"",name); sub(/[ \t]*:.*/,"",name)
                if (!config_seen[name]++) config_codes[++config_count]=name
            }
        }
        /^[ \t]*const[ \t]+sourceKeys[ \t]*=[ \t]*Object\.keys\(CONFIG\)/ { config_keys=1 }
        /sources\[s\][ \t]*=[ \t]*\{.*actions[ \t]*:[ \t]*\[[ \t]*["\047]musicUrl["\047]/ { config_register=1 }
        # Some manifests register musicUrl providers from their quality table.
        /^[ \t]*(const|let|var)[ \t]+MUSIC_QUALITY[ \t]*=[ \t]*\{/ { quality_table=1; next }
        /^[ \t]*(const|let|var)[ \t]+MUSIC_QUALITY[ \t]*=[ \t]*JSON\.parse\(/ { quality_json=1 }
        quality_json {
            line=$0
            while (match(line, /"(tx|wy|kw|kg|mg|qs)"[ \t]*:/)) {
                name=substr(line,RSTART+1,2)
                if (!quality_seen[name]++) quality_codes[++quality_size]=name
                line=substr(line,RSTART+RLENGTH)
            }
            if ($0 ~ /^[ \t]*\)/) quality_json=0
        }
        quality_table && /^[ \t]*\}/ { quality_table=0; next }
        quality_table && /^[ \t]*["\047]?(tx|wy|kw|kg|mg|qs)["\047]?[ \t]*:/ {
            name=$0; sub(/^[ \t]*/,"",name); sub(/[ \t]*:.*/,"",name); gsub(/["\047]/,"",name)
            if (!quality_seen[name]++) quality_codes[++quality_size]=name
        }
        /^[ \t]*(const|let|var)[ \t]+MUSIC_SOURCE[ \t]*=[ \t]*Object\.keys\(MUSIC_QUALITY\)/ { quality_keys=1 }
        /^[ \t]*(MUSIC_SOURCE|Object\.keys\(MUSIC_QUALITY\))\.forEach\(/ { quality_register=1 }
        /^[ \t]*availablePlatforms[ \t]*=[ \t]*\[/ {
            list=$0; sub(/^[^[]*\[/,"",list); sub(/\].*/,"",list)
            n=split(list, parts, ",")
            for (j=1;j<=n;j++) {
                part=parts[j]; gsub(/[ \t"\047]/,"",part)
                if (part ~ /^[a-z][a-z0-9_]*$/) remember(part,0)
            }
        }
        /^[ \t]*["\047]?sources["\047]?[ \t]*:[ \t]*\{/ || /^[ \t]*const[ \t]+registeredSources[ \t]*=[ \t]*\{/ {
            match($0,/^[ \t]*/); indent=RLENGTH; listing=1; key=""; next
        }
        listing {
            match($0,/^[ \t]*/)
            if (RLENGTH<=indent && $0 ~ /^[ \t]*\}/) { listing=0; key=""; next }
            if ($0 ~ /^[ \t]*["\047]?[a-z][a-z0-9_]*["\047]?[ \t]*:[ \t]*\{/) {
                key=$0; sub(/:.*/, "", key); gsub(/[ \t"\047]/, "", key); entry=""
            }
            if (key!="" && length(entry)<2048) {
                entry=entry " " $0
                capability(key,entry)
            }
        }
        END {
            if (!config_table && config_keys && config_register)
                for (i=1;i<=config_count;i++) remember(config_codes[i],0)
            if (quality_keys && quality_register)
                for (i=1;i<=quality_size;i++) remember(quality_codes[i],0)
            if (!platform_table && aggregate_music && aggregate_publish)
                for (i=1;i<=aggregate_size;i++) remember(aggregate_codes[i],0)
            for(i=1;i<=size;i++) {
                key=codes[i]; route="U"
                if (key ~ /^(tx|kg|wy|kw|mg|qs)$/) route="P"
                if (key=="qs" && qs && cansearch[key]) route="A"
                if ((key=="wy" && wy || key=="kw" && kw || key=="mg" && mg) && cansearch[key]) route="S"
                print key,route
            }
        }
    '
}

lx_source_probe_time() (
    local code="$1" route="$2" query="$3" start end data result=0 elapsed key
    if [ "$route" = U ]; then printf 'U'; return; fi
    start=$(uptime_millis) || { printf 'F'; return; }
    case "$code:$route" in
        qs:A|qs:P)
            key='@.sugs'
            data=$(LX_QISHUI_TIMEOUT=6 lx_qishui_json sug --data-urlencode "q=$query" --data-urlencode sug_scene=search_sug) || result=$?;;
        kw:S)
            key='@.data'
            data=$(lx_get --max-time 6 --get --data-urlencode "msg=$query" --data-urlencode n=1 \
                'https://oiapi.net/api/Kuwo') || result=$?;;
        mg:S|mg:P)
            key='@[0].songName'
            data=$(lx_get --max-time 6 --get -H 'Accept: application/json' \
                --data-urlencode "text=$query" --data-urlencode pageNo=1 --data-urlencode pageSize=5 \
                'https://app.u.nf.migu.cn/pc/resource/song/item/search/v1.0') || result=$?;;
        tx:P)
            key='@.data.song.itemlist[0].name'
            data=$(lx_qq_suggest "$query") || result=$?
            if [ "$result" = 0 ] && ! get "$data" "$key" >/dev/null 2>&1; then
                key='@.data.singer.itemlist[0].name'
            fi;;
        kg:P)
            key='@.data.lists[0].SongName'
            data=$(lx_get --max-time 6 --get --data-urlencode "keyword=$query" --data-urlencode page=1 \
                --data-urlencode pagesize=1 'https://songsearch.kugou.com/song_search_v2') || result=$?;;
        wy:P|wy:S)
            key='@.result.songs[0].name'
            data=$(lx_get --max-time 6 --get -e 'https://music.163.com/' --data-urlencode "s=$query" \
                --data-urlencode type=1 --data-urlencode limit=1 --data-urlencode offset=0 \
                'https://music.163.com/api/search/get/web') || result=$?;;
        kw:P)
            key='@.abslist'
            data=$(lx_get --max-time 6 --get --data-urlencode "all=$query" --data-urlencode ft=music \
                --data-urlencode rn=1 --data-urlencode pn=0 --data-urlencode rformat=json \
                --data-urlencode encoding=utf8 'https://search.kuwo.cn/r.s') || result=$?;;
        *) printf 'U'; return;;
    esac
    end=$(uptime_millis) || { printf 'F'; return; }
    elapsed=$((end-start))
    if [ "$result" = 0 ] && get "$data" "$key" >/dev/null 2>&1; then
        printf '%s' "$elapsed"
    elif [ "$elapsed" -ge 5900 ]; then
        printf 'T%s' "$elapsed"
    else
        printf 'F%s' "$elapsed"
    fi
)

lx_source_test() (
    local raw urls link index=0 pid code route first second report=LX06-CATALOG-1 group key file
    raw=$(get "$1" '@.values.lx_source_urls') || raw=
    if ! urls=$(lx_source_config_links "$raw") || [ -z "$urls" ]; then
        printf '%s\n' '{"message":"请添加 1 至 3 个有效且互不重复的洛雪音源地址。"}'
        return 1
    fi
    umask 077
    batch=$(mktemp -d /tmp/lx06-music-source-test.XXXXXX) || return 1
    pids=
    trap 'for pid in $pids; do kill "$pid" 2>/dev/null || :; done; rm -rf -- "$batch"' EXIT
    trap 'exit 1' HUP INT TERM
    while IFS= read -r link; do
        index=$((index+1))
        (
            result=0
            lx_source_discover "$link" "$batch/$index.js" 6 >"$batch/$index.info" || result=$?
            printf '%s\n' "$result" >"$batch/$index.result"
        )
    done <<EOF
$urls
EOF
    for pid in $pids; do wait "$pid" || :; done
    pids=
    # Reuse the same test result for subscriptions declaring the same
    # catalogue and transport while probing each catalogue separately.
    for file in "$batch"/*.info; do
        [ -f "$file" ] || continue
        [ "$(cat "${file%.info}.result")" = 0 ] || continue
        sed '1d' "$file"
    done | LC_ALL=C sort -u >"$batch/routes"
    while read -r code route; do
        (
            first=$(lx_source_probe_time "$code" "$route" '周杰伦')
            second=$(lx_source_probe_time "$code" "$route" '枫')
            printf '%s:%s:%s:%s\n' "$code" "$route" "$first" "$second" >"$batch/$code-$route"
        )
    done <"$batch/routes"
    for pid in $pids; do wait "$pid" || :; done
    pids=
    for file in "$batch"/*.info; do
        [ -f "$file" ] || continue
        case "$(cat "${file%.info}.result")" in
            0)
                group=$(sed '1d' "$file" | while read -r code route; do
                    cat "$batch/$code-$route"
                done | awk 'NF {printf "%s%s", (seen++ ? "/" : ""), $0}') || group=U
                report="$report|${group:-U}";;
            6) report="$report|U";;
            *) report="$report|F";;
        esac
    done
    printf '{"message":"%s"}\n' "$report"
)

lx_source_update_action() (
    local raw urls current counts good fail
    current=$(lx_catalogue_active_links) || return 1
    raw=$(get "$1" '@.values.lx_source_urls') || raw=
    urls=$(lx_source_config_links "$raw") || urls=
    if [ -z "$urls" ] || [ "$urls" != "$current" ]; then
        printf '%s\n' '{"message":"请先保存洛雪地址列表，再更新音源。"}'
        return 1
    fi
    if ! counts=$(lx_source_refresh manual "$urls"); then
        printf '%s\n' '{"message":"暂时无法更新洛雪音源，已保留上次可用的文件。"}'
        return 1
    fi
    good=${counts% *} fail=${counts#* }
    if [ "$fail" = 0 ]; then
        lx_source_stamp_event "$(printf '{"message":"已更新 %s 条洛雪音源。"}' "$good")" "$raw"
    else
        lx_source_stamp_event "$(printf '{"message":"更新成功 %s 条，失败 %s 条。失败的音源保留上次可用的文件。"}' "$good" "$fail")" "$raw"
        [ "$good" -gt 0 ]
    fi
)

lx_qishui_id() {
    case "$1" in ''|0*|*[!0-9]*) return 1;; esac
    [ "${#1}" -le 20 ]
}

lx_qishui_detail() {
    local data endpoint="$1" id="$2" result
    lx_qishui_id "$id" || return 1
    data=$(lx_qishui_json "h5/$endpoint" --data-urlencode "track_id=$id" --data-urlencode device_platform=web) || return 1
    result=$(get "$data" '@.status_code' 2>/dev/null || :)
    # Both H5 routes can omit the code on success. Require the exact track ID
    # independently and leave completeness and playback to the media checks.
    case "$result" in 0|'') ;; *) return 1;; esac
    [ "$(get "$data" '@.track.id' || :)" = "$id" ] || return 1
    printf '%s\n' "$data"
}

lx_qishui_media() {
    local media="$1" duration="$2" size actual protection
    for protection in play_auth spade_a; do
        [ -z "$(get "$media" "@.$protection" 2>/dev/null || :)" ] || return 1
    done
    size=$(get "$media" '@.video_duration' 2>/dev/null) || return 1
    case "$size" in ''|*[!0-9.]*|*.*.*) return 1;; esac
    [ "${#size}" -le 16 ] || return 1
    actual=$(awk -v s="$size" 'BEGIN {printf "%.0f",s*1000}')
    public_duration_matches "$actual" "$duration" ''
}

# Suggestions provide labels, not authoritative track metadata. Prioritize
# exact labels and retain the remaining IDs for a search without a usable hit.
lx_qishui_suggestions() (
    local data="$1" title="$2" singer="$3" row id label title_key forward reverse
    local count=0
    title_key=$(music_title_key "$title")
    forward=$(music_title_key "$singer$title")
    reverse=$(music_title_key "$title$singer")
    get "$data" '@.sugs[*]' 2>/dev/null | while IFS= read -r row; do
        id=$(get "$row" '@.entity.track.id') || continue
        lx_qishui_id "$id" || continue
        count=$((count + 1))
        if [ -z "$title" ]; then
            printf '1\t%s\n' "$id"
        else
            label=$(get "$row" '@.suggestion') || label=
            label=$(music_title_key "$label")
            case "$label" in
                "$title_key"|"$forward"|"$reverse") printf '1\t%s\n' "$id";;
                *) printf '2\t%s\n' "$id";;
            esac
        fi
        [ "$count" -lt 5 ] || break
    done | awk -F '\t' '
        $1 == 1 { if (!exact[$2]++) print; next }
        !loose[$2]++ { fallback[++size] = $2 }
        END { for (i = 1; i <= size; ++i) if (!exact[fallback[i]]) print "2\t" fallback[i] }
    '
)

lx_catalog() {
    local title singer="$artist" album="${music_album:-}" endpoint backup used keyword data id detail t people duration media deadline now matched_artist= count=0 exact_hit=0 rank
    case "$scope" in
        song) title=${music_title:-${selection#*的}};;
        search|album-song) title=${music_title:-$selection};;
        artist) title=;;
        *) return 0;;
    esac
    local query_title="${title:-}" version heard_key= alternate=0 candidate_key numeric
    local sound_key= sound_row= sound_conflict=0 lyric_title= lyric_verified= lyric_hint= lyric_bytes lyrics
    if numeric=$(bili_numeric_title "$query_title"); then
        query_title=$numeric
        case "$numeric" in
            *万字?*)
                if [ -n "$singer" ]; then
                    lyric_title="${numeric%%万字*}万字"
                    lyric_hint=$(music_title_key "${numeric#"$lyric_title"}")
                    case "$lyric_hint" in
                        *现场*|*合唱*|*改编*|*伴奏*|*纯音*|*live*|*dj*|*版*) lyric_hint=;;
                    esac
                    lyric_bytes=$(printf '%s' "$lyric_hint" | wc -c)
                    if [ "$lyric_bytes" -ge 9 ] && [ "$lyric_bytes" -le 96 ]; then
                        # A lyric in the request is only used with the exact artist
                        # and the recorded text from the returned track.
                        query_title=$lyric_title
                    else
                        lyric_title= lyric_hint=
                    fi
                fi;;
        esac
    fi
    if [ -n "$singer" ] && [ -n "$title" ]; then heard_key=$(music_title_key "$title"); fi
    # The suggestion service ranks version-qualified titles differently when
    # ASR omits parentheses. Keep the original title for strict verification.
    for version in 纯音版 纯音乐版 氛围版 现场版 伴奏版; do
        case "$query_title" in
            ?*"$version") query_title="${query_title%"$version"} ($version)"; break;;
        esac
    done
    keyword="${singer:+$singer }$query_title"
    [ -n "$keyword" ] || return 0
    lx_catalogue_has_route qs || return 1
    music_trace qishui-network-entered
    endpoint=$(lx_source_choose) || return 1
    now=$(uptime_seconds) || return 1
    deadline=$((now + 6))
    case "$endpoint" in track) backup=track_v2;; track_v2) backup=track;; *) return 1;; esac
    music_trace qishui-search-sent
    data=$(lx_qishui_json sug --data-urlencode "q=$keyword" --data-urlencode sug_scene=search_sug) || return 1
    music_trace qishui-search-received
    lx_qishui_suggestions "$data" "$title" "$singer" | {
    while IFS="$tab" read -r rank id; do
        # Do not fetch unrelated suggestions after a full same-title candidate
        # has already been verified. Keep other exact labels as alternatives.
        if [ "${lx_loose_only:-0}" = 1 ]; then
            [ "$rank" = 2 ] || continue
        elif [ "$rank" = 2 ] && [ "$exact_hit" = 1 ]; then
            [ "${lx_reuse_initial:-0}" != 1 ] || printf '%s\n' '@qishui-more'
            break
        fi
        public_network_allowed || return 5
        now=$(uptime_seconds) && [ "$now" -lt "$deadline" ] || break
        used=$endpoint
        if ! detail=$(lx_qishui_detail "$used" "$id"); then
            used=$backup
            public_network_allowed || return 5
            detail=$(lx_qishui_detail "$used" "$id") || continue
        fi
        t=$(get "$detail" '@.track.name') || continue
        [ -n "$t" ] && [ "${#t}" -le 160 ] || continue
        alternate=0
        if [ -n "$title" ] && ! title_matches "$t" "$title"; then
            [ -n "$heard_key" ] && [ "${lx_loose_only:-0}" != 1 ] || continue
            if [ -n "$lyric_title" ] && title_matches "$t" "$lyric_title"; then
                alternate=2
            else
                alternate=1
            fi
        fi
        if [ -n "$album" ]; then
            [ "$(get "$detail" '@.track.album.name' || :)" = "$album" ] || continue
        fi
        people=$(get "$detail" '@.track.artists[*].name') || continue
        [ -n "$people" ] && [ "${#people}" -le 180 ] || continue
        if [ -n "$singer" ]; then
            printf '%s\n' "$people" | awk -v artist="$singer" '$0==artist {ok=1} END{exit !ok}' || continue
            people=$singer
        else
            people=$(printf '%s\n' "$people" | awk 'NR==1{printf "%s",$0;next}{printf " / %s",$0}')
        fi
        if [ "$alternate" != 0 ]; then
            candidate_key=$(music_title_key "$t")
            if [ "$alternate" = 2 ]; then
                lyrics=$(get "$detail" '@.lyric.content') || continue
                [ "${#lyrics}" -le 8192 ] || continue
                lyrics=$(printf '%s' "$lyrics" | sed 's/\[[0-9][0-9:.,]*\]//g;s/<[0-9][0-9,]*>//g;s/，//g;s/。//g;s/！//g;s/？//g;s/、//g' | tr -d '\r\n\t ')
                case "$lyrics" in *"$lyric_hint"*) ;; *) continue;; esac
                if [ "$scope" = song ] && [ -z "$album" ]; then lyric_verified=$t; fi
            else
                bili_parser --title-sound "$heard_key" "$candidate_key" || continue
            fi
            if [ -n "$sound_key" ] && [ "$sound_key" != "$candidate_key" ]; then
                sound_conflict=1
            fi
            sound_key=$candidate_key
            [ "$sound_conflict" = 0 ] && [ -z "$sound_row" ] || continue
        fi
        duration=$(get "$detail" '@.track.duration') || continue
        case "$duration" in ''|*[!0-9]*) continue;; esac
        [ "${#duration}" -le 6 ] && [ "$duration" -ge 5000 ] && [ "$duration" -le 900000 ] || continue
        media=$(get "$detail" '@.track_player.video_model' 2>/dev/null) || media=
        if ! lx_qishui_media "$media" "$duration"; then
            [ "$used" = "$endpoint" ] || continue
            public_network_allowed || return 5
            detail=$(lx_qishui_detail "$backup" "$id") || continue
            media=$(get "$detail" '@.track_player.video_model') || continue
            lx_qishui_media "$media" "$duration" || continue
            used=$backup
        fi
        if [ "$alternate" != 0 ]; then
            sound_row=$(catalog_line "qishui:$id" "$duration" "$lx_source_name" "$t" "$people" "$used") || sound_row=
            continue
        fi
        if [ -n "$title" ]; then
            [ -z "$matched_artist" ] || [ "$people" = "$matched_artist" ] || continue
            matched_artist=$people
        fi
        if [ "${lx_reuse_initial:-0}" = 1 ] && [ "$count" -eq 0 ] && [ "${#media}" -le 12288 ]; then
            case "$media" in
                *"$newline"*|*"$tab"*) ;;
                *) printf '@qishui-media\t%s\t%s\n' "$id:$used:$duration" "$media";;
            esac
        fi
        catalog_line "qishui:$id" "$duration" "$lx_source_name" "$t" "$people" "$used"
        [ "$rank" != 1 ] || exact_hit=1
        count=$((count + 1))
        [ "$count" -lt 5 ] && { [ -z "$title" ] || [ "$count" -lt 3 ]; } || return 0
    done
    if [ "$count" = 0 ] && [ "$sound_conflict" = 0 ]; then
        if [ -n "$sound_row" ]; then
            printf '@qishui-speech-fallback\t%s\n' "$sound_row"
        elif [ -n "$lyric_verified" ]; then
            # Metadata can identify the song even when this source only has
            # a preview. Let the other provider verify its own full stream.
            printf '@qishui-lyric-title\t%s\n' "$lyric_verified"
        fi
    fi
    }
}

lx_qishui_url() {
    local host=${1#https://}
    [ "$host" != "$1" ] && [ "${#1}" -le 3500 ] || return 1
    case "$1" in *[[:space:]]*|*'"'*|*'\'*) return 1;; esac
    host=${host%%/*}
    case "$host" in *[!A-Za-z0-9.-]*) return 1;; esac
    case "$host" in *.douyinvod.com|*.douyin.com|*.qishui.com|*.bytecdn.cn) return 0;; *) return 1;; esac
}

lx_qishui_verified_media() (
    local id="$1" duration="$2" first="$3" other endpoint detail media
    case "$first" in track) other=track_v2;; track_v2) other=track;; *) return 1;; esac
    for endpoint in "$first" "$other"; do
        public_network_allowed || return 5
        detail=$(lx_qishui_detail "$endpoint" "$id") || continue
        media=$(get "$detail" '@.track_player.video_model') || continue
        if lx_qishui_media "$media" "$duration"; then
            printf '%s\n' "$media"
            return 0
        fi
    done
    return 1
)

lx_qishui_audio() {
    local media renditions row url bitrate field
    if [ -n "${public_request:-}" ] && [ "${lx_initial_key:-}" = "$1:$3:$2" ]; then
        media=$lx_initial_media
        music_trace qishui-detail-reused
    else
        media=$(lx_qishui_verified_media "$1" "$2" "$3") || return "$?"
    fi
    renditions=$(get "$media" '@.video_list[*]') || return 1
    printf '%s\n' "$renditions" | head -n 8 | while IFS= read -r row; do
        for field in play_auth spade_a video_meta.play_auth video_meta.spade_a; do
            [ -z "$(get "$row" "@.$field" 2>/dev/null || :)" ] || continue 2
        done
        bitrate=$(get "$row" '@.video_meta.bitrate' 2>/dev/null || :)
        case "$bitrate" in ''|*[!0-9]*) bitrate=0;; esac
        [ "${#bitrate}" -le 8 ] || continue
        url=$(get "$row" '@.main_url') || continue
        lx_qishui_url "$url" && printf '%s\t%s\n' "$bitrate" "$url"
    done | sort -rn | cut -f2 | awk '!seen[$0]++'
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
# Only the bounded playlist contains these rows. The selected row still
# goes through the normal full-track and audible check when it is played.
hot_playlist_rows() {
    LX06_HOT_FIRST="$1" awk -F '\t' '
        BEGIN {
            split(ENVIRON["LX06_HOT_FIRST"], first, FS)
            gsub(/[[:space:]]|《|》/, "", first[4])
        }
        NF == 7 && $6 == "full" && $1 != first[1] {
            title = $4
            gsub(/[[:space:]]|《|》/, "", title)
            key = title SUBSEP $5
            if (title != "" && title != first[4] && !ids[$1]++ && !titles[key]++) {
                print
                if (++count == 16) exit
            }
        }'
}

bili_mixed_catalog() {
    local seed recent= index current= count=0 query page rows= mixed= result step bucket protect=0
    local bili_recent_until=
    case "$scope:$selection" in
        random:*|chart:*抖音*)
            bili_recent_until=$(date +%s) || bili_recent_until=
            case "$bili_recent_until" in
                ''|*[!0-9]*|???????????*) bili_recent_until=;;
                *) [ "$bili_recent_until" -ge 1700000000 ] || bili_recent_until=;;
            esac;;
    esac
    seed=$(music_random_seed) || return 1
    if [ -f "$state_dir/last-mixed-pick" ] && [ ! -L "$state_dir/last-mixed-pick" ]; then
        recent=$(LC_ALL=C awk -F '\t' '$1 ~ /^bilibili:BV[A-Za-z0-9]+$/ && length($1)==21 && NF==7 {
            print
            if (++count==5) exit
        }' "$state_dir/last-mixed-pick")
    fi
    [ -z "$recent" ] || protect=1
    if { read -r _ _ index _ <"$state_dir/current"; } 2>/dev/null; then
        case "$index" in [1-9]|[1-9][0-9]|100) current=$(sed -n "${index}p" "$state_dir/public-queue" 2>/dev/null) || current=;; esac
    fi
    if [ -n "$current" ]; then
        case "$current" in
            bilibili:BV??????????"$tab"*)
                recent=$current${recent:+$newline$recent}
                protect=$((protect+1));;
        esac
    fi
    for step in 0 1 2 3; do
        public_network_allowed || return 5
        bucket=$(((seed + step) % 4))
        page=1
        case "$scope:$selection:$bucket" in
            random:*:0) query='华语流行热门歌曲 官方MV';;
            random:*:1) query='华语飙升热歌 原版MV';;
            random:*:2) query='抖音流行歌曲 原版单曲';;
            random:*:3) query='华语热门歌曲 原版MV';;
            chart:*抖音*:0) query='抖音热门歌曲 原版 MV';;
            chart:*抖音*:1) query='抖音热歌 官方MV';;
            chart:*抖音*:2) query='抖音神曲 原版单曲';;
            chart:*抖音*:3) query='抖音热门音乐 高音质 单曲';;
            chart:*) query="$selection 官方MV"; page=$((step + 1));;
        esac
        result=0
        page=$(bili_search "page-$scope" "$query" "$selection" '' "$page") || result=$?
        [ "$result" != 5 ] || return 5
        [ "$result" = 0 ] && [ -n "$page" ] || continue
        rows=${rows:+$rows$newline}$page
        mixed=$(printf '%s\n' "$rows" | bili_parser --mix "$seed" "$recent" "$protect") || continue
        [ -n "$mixed" ] || continue
        count=$(printf '%s\n' "$mixed" | wc -l)
        if [ "$step" -ge 1 ] && [ "$count" -ge 6 ] &&
           printf '%s\n' "$mixed" | awk -F '\t' '$5!="-" && !seen[$5]++ {count++} END {exit count<2}'; then
            break
        fi
    done
    [ "$count" -ge 2 ] || return 0
    printf '%s\n' "$mixed" | hot_playlist_rows "$current"
}

bili_cdn_url() {
    local path host
    case "$1" in https://*/*) ;; *) return 1;; esac
    case "$1" in *[[:space:]]*|*'"'*|*'\'*) return 1;; esac
    path=${1#https://}; host=${path%%/*}
    case "$host" in *[!A-Za-z0-9.-]*) return 1;; *.bilivideo.com) return 0;; *) return 1;; esac
}

bili_resolve_audio() {
    local bv="$1" expected="$2" reply cid duration wanted candidates audio item rc bitrate
    bili_track_id "$bv" || return 1
    case "$bv" in
      *.*) cid=${bv#*.}; bv=${bv%%.*};;
      *)
    # Only the single audio part is needed. Video detail can contain a large
    # related-video collection and exceed the bounded API response budget.
    reply=$(bili_api x/player/pagelist --data-urlencode "bvid=$bv") || {
        rc=$?; [ "$rc" != 5 ] || return 5; return 2; }
    [ "${#reply}" -le 131072 ] && [ "$(get "$reply" '@.code' 2>/dev/null)" = 0 ] || return 1
    [ "$(get "$reply" '@.data[0].page' 2>/dev/null)" = 1 ] || return 1
    if get "$reply" '@.data[1]' >/dev/null 2>&1; then return 1; fi
    cid=$(get "$reply" '@.data[0].cid' 2>/dev/null) || return 1
    case "$cid" in ''|*[!0-9]*) return 1;; esac
        ;;
    esac
    [ "${public_live_lane:-0}" != 1 ] || music_trace pcm-video-ready
    reply=$(bili_api x/player/playurl --data-urlencode "bvid=$bv" --data-urlencode "cid=$cid" \
        --data-urlencode fnval=16 --data-urlencode qn=16 --data-urlencode fourk=0) || {
        rc=$?; [ "$rc" != 5 ] || return 5; return 2; }
    [ "${public_live_lane:-0}" != 1 ] || music_trace pcm-playurl-ready
    if [ "${3:-}" = rate ]; then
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
    [ "${#duration}" -le 6 ] && public_duration_matches "$duration" "$expected" '' || return 1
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
    bv=${bv%%.*}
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
    local bv="$1" duration="$2" deadline="$3" attempt addresses result now slot
    for attempt in 1 2; do
        public_network_allowed || return 5
        result=0
        addresses=$(bili_resolve_audio "$bv" "$duration") || result=$?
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

music_display_words() (
    local value
    . /usr/share/libubox/jshn.sh
    json_load "$1" || return 1
    json_get_var value stop_words
    if [ "$value" = '停止播放,停止播放音乐,停止音乐,结束播放,结束音乐播放,闭嘴,音乐停止,关掉音乐,退出音乐播放,不要放音乐了,不要放了,别放了' ]; then
        json_add_string stop_words '^((停止|结束)播放(音乐)?|停止音乐|闭嘴|音乐停止|关掉音乐|退出音乐播放|(不要|别)放(音乐)?了)$'
    fi
    json_get_var value single_words
    if [ "$value" = '单曲循环,开启单曲循环,打开单曲循环,这首歌单曲循环' ]; then
        json_add_string single_words '^(开启|打开|这首歌)?单曲循环$'
    fi
    json_get_var value cancel_single_words
    if [ "$value" = '取消单曲循环,关闭单曲循环,退出单曲循环,不要单曲循环' ]; then
        json_add_string cancel_single_words '^(取消|关闭|退出|不要)单曲循环$'
    fi
    json_dump
)

lx_source_checked_rows() (
    local received="$1" input raw link checked index
    case "$received" in '['*']') input="{\"rows\":$received}";; *) input='{"rows":[]}';; esac
    . /usr/share/libubox/jshn.sh
    json_init
    json_add_array rows
    for index in 0 1 2; do
        raw=$(get "$input" "@.rows[$index].fields.url") || break
        link=$(lx_source_link "$raw") || continue
        checked=$(lx_source_snapshot_read "$link" checked) || checked=
        json_add_object ''
        json_add_string url "$raw"
        json_add_string checked "$checked"
        json_close_object
    done
    json_close_array
    json_dump
)

lx_source_stamp_event() (
    local event="$1" urls="${2:-}" checked
    if [ "$#" -lt 2 ]; then urls=$(get "$event" '@.values.lx_source_urls') || urls=; fi
    checked=$(lx_source_checked_rows "$urls") || return 1
    . /usr/share/libubox/jshn.sh
    json_load "$event" || return 1
    if json_is_a values object; then json_select values; else json_add_object values; fi
    json_add_string lx_source_checked "$checked"
    json_select ..
    json_dump
)

music_settings_status() {
    local message saved values legacy link
    if bili_account_ready; then
        message='已保存哔哩哔哩登录，点歌时与洛雪同时搜索。'
    else
        message='哔哩哔哩未登录，可扫码加入搜索。'
    fi
    saved=$(/usr/lib/lx06/script-settings show "$installed_script") || return 1
    values=$(get "$saved" '@.values') || return 1
    values=$(music_display_words "$values") || return 1
    if legacy=$(get "$values" '@.lx_source_urls' 2>/dev/null); then
        case "$legacy" in
            '['*']') ;;
            *)
                link=$(lx_source_config_links "$legacy") || link=
                . /usr/share/libubox/jshn.sh
                json_load "$values" || return 1
                json_add_string lx_source_urls "$(printf '%s\n' "$link" | lx_source_rows)"
                values=$(json_dump) || return 1;;
        esac
    fi
    case "$values" in
        '{'*'}') lx_source_stamp_event "$(printf '{"message":"%s","values":%s}' "$message" "$values")";;
        *) return 1;;
    esac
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
        official-play|mcp-play|official-next|mcp-next|request|replacement-ready|replacement-budget-release|replacement-early-release|replacement-stopped|replacement-parallel-stock-stopped|skip|catalog-start|catalog-luoxue-start|catalog-found|catalog-empty|catalog-ready|catalog-failed|guard-wait|guard-refused|guard-ready|refill-dialog|refill-owned|download-low-ram|download-low-tmp|download-ready|download-done|download-failed|prepared-ready|prepared-used|prepare-refused|submitted|progress|queue-published|slot-released|pending-released|stock-gain-held|stock-gain-released) ;;
        worker-request|worker-running|worker-launch-timeout|worker-entry|worker-admitted|worker-rejected|worker-return|worker-error|worker-signal) ;;
        catalog-published|catalog-merge-failed|catalog-single-track|catalog-search-failed|catalog-publication-deferred|catalog-transport-failed|catalog-response-rejected|catalog-search-retry|refill-eof-single-track|refill-stream-failed) ;;
        resolve-retry|download-budget-exceeded|mode-applied|refill-rebased|source-reused|source-prepared|pcm-low-memory|refill-memory-retry|skip-title-ready|skip-speech-start|skip-speech-end|pcm-prepare-start|pcm-prepare-ready) ;;
        pcm-memory-wait|pcm-memory-ready|pcm-memory-serialized|replacement-pcm-budget-release|pcm-memory-deferred|pcm-memory-resumed|pcm-memory-expired|pcm-stock-status-wait|pcm-stock-status-ready) ;;
        catalog-speech-correction|catalog-verified-alias|catalog-asr-index|catalog-asr-ambiguous|catalog-asr-exact-guard|catalog-queue-fallback|catalog-literal-title|catalog-source-alternatives|queue-source-replaced|qishui-detail-reused|qishui-network-entered|qishui-search-sent|qishui-search-received|qishui-results-read|catalog-artist-alternative|catalog-race-start|catalog-race-bilibili|catalog-race-qishui|catalog-race-kuwo|catalog-race-migu|catalog-race-netease|catalog-race-exhausted|clarification-speech-request|clarification-speech-accepted|clarification-speech-rejected) ;;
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
    if [ -n "$bundled_music_sha" ]; then
        [ "$bundled_music_pcm" = 1 ] && root=$(bundled_music_release) || return 1
        printf '%s\n' "$root/music-pcm"
        return 0
    fi
    path=/usr/lib/lx06/music-pcm
    if [ -x "$path" ] && [ -f "$path" ] && [ ! -L "$path" ] && [ -O "$path" ]; then
        printf '%s\n' "$path"
        return 0
    fi
    root=$(installed_music_release) || root="$portable_music_runtime"
    for path in "$root/bilibili-pcm" "$portable_music_runtime/bilibili-pcm"; do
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
        [ "$attempt" -lt 12 ] || return 1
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
    rm -f "$dir/status" "$dir/status.new" "$dir/origin" "$dir/service" "$dir/duration" "$dir/probe-window" "$dir/activate" "$dir/finish" \
        "$dir/flac" "$dir/mp3" "$dir/audible" "$dir/audible.new" \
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
    awk -v watermark="/proc/sys/vm/watermark_scale_factor" -v minimum="/proc/sys/vm/min_free_kbytes" '
        /^MemAvailable:/ { available=$2 }
        /^MemFree:/ { free=$2 }
        /^CmaFree:/ { cma=$2 }
        /^SwapFree:/ { swap=$2 }
        END {
            # Starting a decoder and curl also needs physically free pages
            # for kernel stacks. Cached pages included in MemAvailable are
            # insufficient when non-CMA free pages are already low.
            if (free-cma<6144) exit 1
            if (available>=24576 && (swap>=1024 || available>=32768)) exit 0
            # MemAvailable subtracts the larger reclaim reserve. For a
            # bounded stream, also accept measured free non-CMA pages with
            # that reserve active and ample remaining compressed swap.
            if (available>=22528 && swap>=8192 &&
                (getline scale < watermark) > 0 && scale>=100) exit 0
            # MemAvailable excludes the increased kernel reserve. Admit
            # bounded streaming with that reserve only if physical headroom
            # and swap are both comfortably above their ordinary limits.
            if (available>=20480 && free-cma>=8192 && swap>=12288 &&
                (getline reserve < minimum) > 0 && reserve>=3072) {
                close(watermark)
                if ((getline scale < watermark) > 0 && scale>=100) exit 0
            }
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
        if [ -n "${1:-}" ]; then
            memory_deadline=$((now + $1))
        elif [ "${LX06_MCP_SESSION:-0}" = 1 ]; then
            memory_deadline=$((now + 2500))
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
    local id="$1" duration="$2" dir="$3" binary="$4" addresses address deadline now attempt=0 service waited track= endpoint referer lx_media=
    local memory_deadline= memory_result probe_seconds saved="${music_settings_snapshot:-}"
    if [ -z "$saved" ]; then saved=$(/usr/lib/lx06/script-settings show "$installed_script" 2>/dev/null) || saved=; fi
    probe_seconds=$(get "$saved" '@.values.preflight_seconds') || probe_seconds=2
    case "$probe_seconds" in [1-5]) ;; *) probe_seconds=2;; esac
    case "$id" in
        qishui:*:*)
            track=${id#qishui:}; endpoint=${track#*:}; track=${track%%:*}
            lx_qishui_id "$track" || return 1
            case "$endpoint" in track|track_v2) ;; *) return 1;; esac
            referer='https://www.qishui.com/';;
        lxkw:*)
            case "${id#lxkw:}" in ''|*[!0-9]*) return 1;; esac
            lx_media=kw
            referer='https://www.kuwo.cn/';;
        lxwy:*)
            case "${id#lxwy:}" in ''|*[!0-9]*|?????????????*) return 1;; esac
            lx_media=wy
            referer='https://music.163.com/';;
        lxtx:*)
            lx_qq_mid "${id#lxtx:}" || return 1
            lx_media=tx
            referer='https://y.qq.com/';;
        lxkg:*:*)
            local hash="${id#lxkg:}"
            lx_kg_id "${hash%%:*}" || return 1
            lx_media=kg
            referer='https://www.kugou.com/';;
        lxmg:*:*)
            lx_migu_id "${id##*:}" || return 1
            lx_media=mg
            referer='https://music.migu.cn/';;
        *)
            bili_track_id "$id" || return 1
            referer="https://www.bilibili.com/video/${id%%.*}/";;
    esac
    public_pcm_wait_memory || { memory_result=$?; [ "$memory_result" != 3 ] || music_trace pcm-low-memory; return "$memory_result"; }
    service="lx06-bili-pcm-${dir##*.}"
    deadline=$(uptime_seconds) || return 1
    if [ -n "${race_addresses:-}" ]; then
        addresses=$race_addresses
    elif [ -n "$lx_media" ]; then
        lx_catalogue_has_route "$lx_media" || return 1
        local refresh= refresh_id
        case "$lx_media" in
            kw) refresh=$(lx_kuwo_queue_streams "$lx_media_title" "$lx_media_artist" "$id") || return 1;;
            tx) refresh=$(lx_qq_catalogue "$lx_media_title" "$lx_media_artist" "" "${id#lxtx:}" "") || return 1;;
            kg) refresh=$(lx_kg_catalogue "$lx_media_title" "$lx_media_artist" "" "${id#lxkg:}" "") || return 1;;
            wy) addresses=$(lx_netease_queue_stream "${id#lxwy:}" "$duration") || return "$?";;
            mg) refresh=$(lx_migu_catalogue "$lx_media_title" "$lx_media_artist" "" "${id#lxmg:}") || return 1;;
        esac
        if [ "$lx_media" != wy ]; then
            refresh_id=${refresh%%"$tab"*}
            [ "$refresh_id" = "$id" ] || return 1
            addresses=${refresh#*"$newline"}
        fi
    elif [ -n "$track" ]; then
        lx_catalogue_has_route qs || return 1
        addresses=$(lx_qishui_audio "$track" "$duration" "$endpoint") || return "$?"
    else
        addresses=$(public_fresh_source=1 bili_lookup_sources "$id" "$duration" "$((deadline+8))") || return "$?"
    fi
    while IFS= read -r address; do
        local codec=aac
        if [ -n "$lx_media" ]; then
            codec=${address%%"$tab"*}
            address=${address#*"$tab"}
            case "$lx_media:$codec" in
                kw:aac) lx_kuwo_cdn "$address" || continue;;
                kw:flac) lx_kuwo_cdn "$address" && "$binary" --stream-flac || continue;;
                kw:mp3) lx_kuwo_cdn "$address" && "$binary" --stream-mp3 || continue;;
                tx:aac) lx_stream_host_allowed tx "$address" || continue;;
                tx:flac) lx_stream_host_allowed tx "$address" && "$binary" --stream-flac || continue;;
                tx:mp3|kg:mp3) lx_stream_host_allowed "$lx_media" "$address" && "$binary" --stream-mp3 || continue;;
                wy:mp3) lx_netease_cdn "$address" && "$binary" --stream-mp3 || continue;;
                mg:mp3) lx_migu_cdn "$address" && "$binary" --stream-mp3 || continue;;
                *) continue;;
            esac
        elif [ -n "$track" ]; then lx_qishui_url "$address" || continue
        else bili_cdn_url "$address" || continue; fi
        public_network_allowed || return 5
        [ "$attempt" -lt 6 ] || break
        attempt=$((attempt + 1))
        if [ -f "$dir/service" ]; then public_pcm_remove_path "$dir" && mkdir -m 700 "$dir" || return 1; fi
        if [ "${public_live_lane:-0}" = 1 ]; then
            : >"$dir/lane-stream"
            if [ -S "$state_dir/pcm-output.sock" ]; then : >"$dir/lane-prefill"; fi
        fi
        case "$codec" in flac|mp3) : >"$dir/$codec" || return 1;; esac
        printf '%s\n' "$service" >"$dir/service" && printf '%s\n' "$duration" >"$dir/duration" &&
            printf '%s\n' "$probe_seconds" >"$dir/probe-window" &&
            printf 'url = "%s"\nreferer = "%s"\nuser-agent = "Mozilla/5.0"\n' "$address" "$referer" >"$dir/origin" || return 1
        public_pcm_wait_memory || { memory_result=$?; [ "$memory_result" != 3 ] || music_trace pcm-low-memory; return "$memory_result"; }
        public_network_allowed || return 5
        [ "${public_live_lane:-0}" != 1 ] || music_trace pcm-stream-launch
        public_pcm_launch "$dir" "$binary" "$service" || :
        if [ "${public_background:-0}" != 1 ]; then
            local pcm_request="${public_request:-}"
            [ "${catalog_request_kind:-}" != queue ] || pcm_request=
            waited=0
            "$binary" --wait-ready "$dir" "$state_dir" "$pcm_request" || waited=$?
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
        "$state_dir/ended" "$state_dir/play-request" "$state_dir/queue-race-request" "$state_dir/queue-race-request.new" "$state_dir/skip-result" "$state_dir/skip-result.new" \
        "$state_dir/skip-title" "$state_dir/skip-title.new" "$state_dir/playlist-id" "$state_dir/visited" "$state_dir/history"
    public_clear_prepared
    public_clear_slot a
    public_clear_slot b
    public_clear_idle_scratch
}

public_music_speak() (
    . /usr/share/libubox/jshn.sh
    json_init
    json_add_string text "$1"
    json_add_int play 1
    json_add_int save 0
    reply=$(ubus -t 3 call mibrain text_to_speech "$(json_dump)") || return 1
    [ "$(get "$reply" '@.code')" = 0 ]
)

public_music_clarify() {
    local deadline now
    now=$(uptime_millis) || return 1
    deadline=$((now + 5000))
    while public_dialog_busy; do
        public_request_current "$public_request" || return 1
        now=$(uptime_millis) && [ "$now" -lt "$deadline" ] || break
        sleep 0.15
    done
    public_request_current "$public_request" || return 1
    music_trace clarification-speech-request
    if public_music_speak "$1"; then
        music_trace clarification-speech-accepted
    else
        music_trace clarification-speech-rejected
        return 1
    fi
}

public_missing_title() {
    local failure="${1:-1}" slot= reply label message
    label=$(printf '%s' "${selection:-}" | tr -d '[:cntrl:]')
    [ "${#label}" -le 120 ] || label=
    case "$label" in *'"'*|*'\'*) label=;; esac
    case "$failure:$scope" in
        8:*) message='找到了对应曲目，音源暂时无法播放。'
             [ -z "$label" ] || message="找到了《$label》，音源暂时无法播放。";;
        1:album) message='没找到指定的专辑。'
                 [ -z "$music_album" ] || message="没找到《$label》对应的专辑。";;
        *) message='没找到对应的歌曲。'
           [ -z "$label" ] || message="我听到的是「$label」，没找到对应的歌曲。";;
    esac
    if [ -d "$state_dir/public-a.pcm" ] || [ -d "$state_dir/public-b.pcm" ]; then
        public_clear_slot a && public_clear_slot b || error '这次点歌未成功，播放器暂未确认停止。'
    elif { read -r slot <"$state_dir/public-slot"; } 2>/dev/null; then
        case "$slot" in
            a|b)
                if public_snapshot && public_player_holds_slot "$slot"; then
                    reply=$(stop_player) && [ "$(get "$reply" '@.code')" = 0 ] && stopped_status ||
                        error '这次点歌未成功，播放器暂未确认停止。'
                fi;;
        esac
    fi
    public_teardown_music
    if [ "$music_entry" = official ]; then public_music_speak "$message" || :; fi
    flock -u 9
    case "$failure:$scope" in
        8:*) error "$message" '这首歌暂时播不了。';;
        1:album) error "$message" '没找到这张专辑。';;
        *) error "$message" '没找到这首歌。';;
    esac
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
    rm -f "$state_dir"/api.?????? "$state_dir"/catalog.???????? \
        "$state_dir"/catalog.????????.out "$state_dir"/refill.???????? "$state_dir"/bili-source.[1-4] \
        "$state_dir"/bili-source.new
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

public_catalog_request_current() {
    if [ "${catalog_request_kind:-}" != queue ]; then
        public_request_current "$1"
        return "$?"
    fi
    local id pid until now refill_receipt refill_skip public_receipt
    { read -r id pid until refill_receipt refill_skip <"$state_dir/queue-race-request"; } 2>/dev/null || return 1
    case "$pid:$until" in *[!0-9:]*|:*|*:) return 1;; esac
    read -r now _ </proc/uptime || return 1
    [ "$id" = "$1" ] && [ "${now%%.*}" -lt "$until" ] && kill -0 "$pid" 2>/dev/null &&
        ! public_request_current && public_refill_still_owns && public_skip_unchanged
}

public_request_begin() {
    local now
    read -r public_request </proc/sys/kernel/random/uuid || return 1
    [ -n "$public_request" ] && now=$(uptime_seconds) || return 1
    printf '%s %s %s\n' "$public_request" "$$" "$((now + 120))" >"$state_dir/play-request.new" &&
        mv -f "$state_dir/play-request.new" "$state_dir/play-request" &&
        rm -f "$state_dir/queue-race-request"
}

public_network_allowed() {
    if [ -n "${public_request:-}" ]; then
        public_catalog_request_current "$public_request"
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
    deadline=$((($2 + 1) * 1000))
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
        sleep 0.1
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
    [ -z "${refill_skip:-}" ] || poll_interval=0.25
    [ ! -d "$state_dir/public-$slot.pcm" ] || poll_interval=0.18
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

# public_snapshot normally describes the managed slot. Check the underlying
# stock player separately before a managed replacement. Leave speech intact.
public_release_parallel_stock_music() {
    local info key position stamp play_status play_type play_id play_duration play_position
    local public_proven_eof=0
    info=$(status) && player_fields "$info" || return 6
    case "$play_status:$play_type" in 1:3|2:3) ;; *) return 0;; esac
    key=$(public_player_key) || return 0
    position=$play_position
    stamp=$(uptime_millis) || return 1
    info=$(status) && player_fields "$info" || return 6
    case "$play_status" in 0|3) return 0;; esac
    public_can_replace "$key" "$position" "$stamp" || return 1
    stop_player >/dev/null 2>&1 || :
    stopped_status || return 1
    music_trace replacement-parallel-stock-stopped
}

# The stock status endpoint can briefly disappear during a player restart.
# Keep the one prepared decoder while its original request is still current.
public_wait_parallel_stock_music() {
    local slot="$1" previous result now deadline waited=0
    now=$(uptime_millis) || return 4
    deadline=$((now + 8000))
    while :; do
        result=0
        public_release_parallel_stock_music || result=$?
        if [ "$result" = 0 ]; then
            [ "$waited" = 0 ] || music_trace pcm-stock-status-ready
            return 0
        fi
        [ "$result" = 6 ] && [ -z "${refill_receipt:-}" ] || return 4
        [ "$waited" = 1 ] || music_trace pcm-stock-status-wait
        waited=1
        now=$(uptime_millis) && [ "$now" -lt "$deadline" ] || return 4
        flock -u 9 || return 4
        sleep 0.2
        public_lock_refill && public_request_current "$public_request" || return 5
        [ ! -e "$state_dir/pending-slot" ] || return 5
        previous=$(cat "$state_dir/public-slot" 2>/dev/null) || return 5
        [ "$previous" = "$slot" ] || return 5
    done
}

public_start_pcm() {
    local row="$1" slot="$2" id="$3" duration="$4" binary="$5" directory old_slot result=0 admissible=0
    if [ -n "${race_ready_directory:-}" ]; then
        directory=$race_ready_directory
    else
        directory=$(mktemp -d "$state_dir/pcm.XXXXXXXX") || return 1
        flock -u 9
        music_trace pcm-prepare-start
        public_pcm_prepare_job "$id" "$duration" "$directory" "$binary" || result=$?
        [ "$result" != 0 ] || music_trace pcm-prepare-ready
        if ! public_lock_refill; then public_pcm_remove_path "$directory" || :; return 5; fi
    fi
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
        public_wait_parallel_stock_music "$old_slot" || result=$?
        if [ "$result" != 0 ]; then
            public_pcm_remove_path "$directory" || :
            return "$result"
        fi
        if [ ! -s "$directory/audible" ] || ! public_pcm_reader_path "$directory" || [ "$pcm_phase" != ready ]; then
            public_pcm_remove_path "$directory" || :
            return 1
        fi
        public_clear_slot "$old_slot" || { public_pcm_remove_path "$directory" || :; return 4; }
    else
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
    if ! public_clear_slot "$slot" || ! mv "$directory" "$state_dir/public-$slot.pcm"; then
        public_pcm_remove_path "$directory" || :
        return 4
    fi
    if ! public_publish_pending "$slot"; then
        public_clear_pending || :
        public_clear_slot "$slot" || :
        return 4
    fi
    if ! : >"$state_dir/public-$slot.pcm/activate"; then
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
    local row="$1" slot="$2" reuse="${3:-}" url duration source digest file playback_url request download id attempt binary
    local budget_release="${deferred_released:-0}"
    [ ! -f "$state_dir/pending-slot" ] || return 2
    IFS="$tab" read -r url duration source _ _ _ digest <<EOF
$row
EOF
    case "$source:$url" in
        哔哩哔哩:bilibili:*)
            id=${url#bilibili:}
            bili_account_ready && bili_track_id "$id" || return 1
            if binary=$(public_pcm_binary) && "$binary" --progressive-mp4; then
                public_start_pcm "$row" "$slot" "$id" "$duration" "$binary"
                return "$?"
            fi
            return 1;;
        洛雪·酷我音乐:lxkw:*|洛雪·咪咕音乐:lxmg:*|洛雪·网易云音乐:lxwy:*|洛雪·QQ音乐:lxtx:*|洛雪·酷狗音乐:lxkg:*)
            case "$source:$digest" in 洛雪·酷我音乐:kuwo|洛雪·咪咕音乐:migu|洛雪·网易云音乐:netease|洛雪·QQ音乐:qq|洛雪·酷狗音乐:kugou) ;; *) return 1;; esac
            local lx_media_title lx_media_artist
            IFS="$tab" read -r _ _ _ lx_media_title lx_media_artist _ _ <<EOF
$row
EOF
            if binary=$(public_pcm_binary) && "$binary" --progressive-mp4; then
                public_start_pcm "$row" "$slot" "$url" "$duration" "$binary"
                return "$?"
            fi
            return 1;;
        "$lx_source_name":qishui:*)
            case "$digest" in track|track_v2) ;; *) return 1;; esac
            if binary=$(public_pcm_binary) && "$binary" --progressive-mp4; then
                public_start_pcm "$row" "$slot" "$url:$digest" "$duration" "$binary"
                return "$?"
            fi
            return 1;;
        *) return 1;;
    esac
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

public_note_mixed_queue() {
    local first="$2"
    case "$1" in
        random|chart)
            # The newly requested mixed queue should play even if the old
            # playlist was in single-track loop mode.
            if (public_read_mode && [ "$queue_mode" = single ]); then
                printf '%s\n' 'ordered ordered' >"$state_dir/mode.new" &&
                    mv -f "$state_dir/mode.new" "$state_dir/mode" || :
            fi
            { printf '%s\n' "$first"; head -n 5 "$state_dir/last-mixed-pick" 2>/dev/null || :; } >"$state_dir/last-mixed-pick.new" &&
                mv -f "$state_dir/last-mixed-pick.new" "$state_dir/last-mixed-pick" || :;;
    esac
}

begin_public_playlist() {
    local tracks="$1" first previous slot source title quality result attempts=0 remaining next continuation='已安排续播。'
    local attempt_limit=3 preferred=192000 ranked result_rank=0
    case "${scope:-}" in
        album) preferred=;;
        song|search|album-song|random|chart) attempt_limit=5;;
    esac
    previous=$(cat "$state_dir/public-slot" 2>/dev/null || :)
    case "$previous" in a) slot=b;; *) slot=a;; esac
    [ "${#tracks}" -le 8191 ] || return 1
    case "${scope:-}:$tracks" in
        song:*"$newline"*|search:*"$newline"*|album-song:*"$newline"*)
            if [ -n "${public_request:-}" ]; then
                flock -u 9
                ranked=$(public_network public_rank_song_rows "$tracks") || result_rank=$?
                public_lock_refill && public_request_current "$public_request" || return 5
                [ "$result_rank" != 5 ] || return 5
                [ -z "$ranked" ] || tracks=$ranked
            fi;;
    esac
    remaining=$tracks
    while [ -n "$remaining" ] && [ "$attempts" -lt "$attempt_limit" ]; do
        first=${remaining%%"$newline"*}
        next=${remaining#*"$newline"}
        [ "$next" != "$remaining" ] || next=
        [ "$(printf '%s\n' "$first" | cut -f6)" = full ] || return 1
        if public_preferred_bitrate=$preferred public_start "$first" "$slot"; then break; else result=$?; fi
        if [ "$result" = 2 ]; then
            # The old worker must not mistake this slot for its own next track.
            stop_refill
            if printf '%s\n' "$scope" "${selection:-}" "${artist:-}" "${request_text:-}" "${music_album:-}" >"$state_dir/pending-scope" &&
               printf '%s\n' "$first" >"$state_dir/pending-queue"; then
                start_music_worker --music-pending-refill "$slot" "$public_submission" || :
            fi
        fi
        case "$result" in 2|5) ;; *) public_clear_slot "$slot";; esac
        [ -z "${race_ready_directory:-}" ] || return "$result"
        case "$result:$preferred" in 1:*|10:192000) ;; *) return "$result";; esac
        attempts=$((attempts + 1))
        remaining=$next
        # Try a bounded number of matching candidates at the preferred rate
        # before accepting a verified standard-quality copy.
        if [ -n "$preferred" ] && { [ "$attempts" = 3 ] || [ -z "$remaining" ]; }; then
            preferred= remaining=$tracks attempts=0
        fi
    done
    [ -n "$remaining" ] && [ "$attempts" -lt "$attempt_limit" ] || return 1
    case "$scope:$first" in
        song:*|search:*|album-song:*) tracks=$first;;
        album:*|random:*|chart:*|artist:qishui:*|artist:lxkw:*) tracks=$remaining;;
        *:qishui:*|*:lxkw:*|*:lxmg:*|*:lxwy:*|*:lxtx:*|*:lxkg:*) tracks=$first;;
        *) tracks=$(public_cached_artist_queue "$first") || tracks=$first;;
    esac
    stop_refill
    public_commit_slot "$slot" 1 || return 4
    public_note_mixed_queue "$scope" "$first"
    # The request is complete; its still-live caller must not block the worker.
    rm -f "$state_dir/play-request"
    if ! public_begin_queue "$tracks" ||
       ! start_music_worker --music-public-refill "$play_duration" "$play_position" "$public_started_at" "$public_submission" \
            "$scope" "${selection:-}" "${artist:-}" "${request_text:-}" "${music_album:-}"; then
        continuation='续播暂未就绪。'
    else
        music_trace queue-published
    fi
    if [ "${LX06_MCP_SESSION:-0}" = 1 ]; then
        /bin/wakeup.sh --lx06-music-start >/dev/null 2>&1 || :
    else
        music_stock_light "$play_position" || :
    fi
    local performer
    IFS="$tab" read -r _ _ source title performer quality _ <<EOF
$first
EOF
    json_init
    json_add_int code 0
    json_add_string quality "$quality"
    json_add_string message "已从 $source 播放《$title》的整曲。$continuation"
    if [ "${LX06_MCP_MUSIC_VOICE:-0}" = 1 ]; then
        json_add_string state playing
        json_add_string speech "正在为你播放《$title》。"
        json_add_string speech_artist "$performer"
    fi
    json_dump
}

public_write_queue() {
    local rows="$1"
    [ -n "$rows" ] && [ "${#rows}" -le 40000 ] || return 1
    printf '%s\n' "$rows" >"$state_dir/public-queue.new" &&
        mv -f "$state_dir/public-queue.new" "$state_dir/public-queue"
}

public_begin_queue() {
    public_clear_prepared
    rm -f "$state_dir/skip" "$state_dir/visited" "$state_dir/playlist-id" "$state_dir/history"
    printf '1\n' >"$state_dir/visited" && public_write_queue "$1" &&
        printf '%s\n' "$public_submission" >"$state_dir/playlist-id" || return 1
    note_batch public "$1"
}

public_playlist_owns() {
    local generation
    { read -r generation <"$state_dir/playlist-id"; } 2>/dev/null && [ "$generation" = "$1" ]
}

public_cached_artist_queue() (
    local first="$1" path key expected until now rows name seed
    case "$scope" in song|search|artist) ;; *) return 1;; esac
    name=$(printf '%s\n' "$first" | cut -f5) || return 1
    [ -n "$name" ] && [ "$name" != - ] || return 1
    expected=$(printf '%s\n' "$name" | sha256sum) && now=$(uptime_seconds) || return 1
    expected=${expected%% *}
    seed=$(music_random_seed) || return 1
    for path in "$state_dir"/artist-queue.[1-3]; do
        [ -s "$path" ] || continue
        { read -r key until <"$path"; } 2>/dev/null || continue
        case "$until" in ''|*[!0-9]*) continue;; esac
        [ "$key" = "$expected" ] && [ "$now" -lt "$until" ] || continue
        rows=$(LX06_QUEUE_FIRST="$first" LX06_QUEUE_ARTIST="$name" awk -F '\t' '
            BEGIN { split(ENVIRON["LX06_QUEUE_FIRST"], first, FS) }
            NR>101 {exit}
            NR>1 && NF==7 && $1!=first[1] && $4!=first[4] &&
                $3=="哔哩哔哩" && $5==ENVIRON["LX06_QUEUE_ARTIST"] && $6=="full" {
                print
                if (++n==99) exit
            }
        ' "$path") || continue
        [ -n "$rows" ] || continue
        printf '%s\n%s\n' "$first" "$rows" | bili_parser --shuffle-tail "$seed"
        return "$?"
    done
    return 1
)

public_store_artist_queue() {
    local name key now path saved slot  dest
    [ "$scope" = artist ] || return 0
    name=$(printf '%s\n' "$1" | cut -f5) || return 1
    [ -n "$name" ] && [ "$name" != - ] || return 0
    key=$(printf '%s\n' "$name" | sha256sum) && now=$(uptime_seconds) || return 1
    key=${key%% *}
    slot=3
    for path in "$state_dir"/artist-queue.[1-3]; do
        if { read -r saved _ <"$path"; } 2>/dev/null && [ "$saved" = "$key" ]; then
            slot=${path##*.}
            break
        fi
    done
    { printf '%s %s\n' "$key" "$((now + 1200))"; cat "$state_dir/public-queue"; } >"$state_dir/artist-queue.new" || return 1
    while [ "$slot" -gt 1 ]; do
        dest=$((slot - 1))
        path="$state_dir/artist-queue.$dest"
        if [ -f "$path" ]; then mv -f "$path" "$state_dir/artist-queue.$slot" || return 1; fi
        slot=$dest
    done
    mv -f "$state_dir/artist-queue.new" "$state_dir/artist-queue.1"
}

# Build artist continuation from bounded metadata after the first track starts.
# Take the network lock separately for each lookup so a new pick can interrupt it.
public_kuwo_artist_tail() {
    local generation="$1" singer="$2" index row rc attempt
    for index in 1 2 3 4 5 6 7 8; do
        rc=0
        attempt=0
        while [ "$attempt" -lt 6 ]; do
            attempt=$((attempt + 1))
            public_playlist_owns "$generation" || return 5
            rc=0
            row=$(public_background=1 public_catalog_job=1 public_network \
                lx_kuwo_catalogue '' "$singer" '' '' "$index" metadata) || rc=$?
            [ "$rc" = 5 ] || break
            sleep .5
        done
        [ "$rc" != 5 ] || return 5
        [ "$rc" != 0 ] || printf '%s\n' "$row"
        [ ! -s "$state_dir/skip" ] || [ "$index" -lt 4 ] || break
    done
}

# Search pages independently so a new foreground request can take priority.
# Only publish once: it is then safe to refer to tracks by index.
public_catalog_merge() {
    if [ -n "${queue_shuffle_seed:-}" ]; then
        bili_parser --merge-shuffle "$queue_shuffle_seed"
    else
        bili_parser --merge
    fi
}

# Bilibili albums can label pages as 8周杰伦-困兽之斗. Strip
# the label only from a Bilibili album part with its known singer.
public_queued_track_title() {
    local id="$1" title="$2" artist="$3" part name
    case "$id" in bilibili:BV*.*) ;; *) printf '%s\n' "$title"; return;; esac
    part=$(printf '%s\n' "$title" | sed 's/^[0-9][0-9]*[ ._-]*//')
    case "$part" in
        "$artist"-*|"$artist"' '*|"$artist"－*|"$artist"—*)
            name=$(printf '%s\n' "${part#"$artist"}" | sed 's/^[[:space:]-]*//;s/^－//;s/^—//;s/^[[:space:]]*//')
            [ -z "$name" ] || title=$name;;
    esac
    printf '%s\n' "$title"
}

music_same_artist() {
    [ -n "$1" ] && [ -n "$2" ] || return 1
    [ "$1" = "$2" ] || [ "$(music_artist_key "$1")" = "$(music_artist_key "$2")" ]
}

# Metadata is scoped before it is stored. Addresses are fetched only when
# a specific row is selected for playback.
public_scoped_queue_rows() (
    local generation="$1" first="$2" scope="$3" artist="$4" album="$5" provider plan rows= rc
    local links
    IFS="$tab" read -r first_id _ _ _ first_artist _ _ <<EOF
$first
EOF
    links=$(lx_catalogue_active_links) || return 1
    plan=$(music_catalogue_plan "$links")
    first_provider=${first_id%%:*}
    case "$scope" in
        album|album-song)
            [ -n "$album" ] || return 1
            # Prefer the provider that proved the selected track. If it
            # lacks a collection endpoint, tie the fallback to its credit.
            [ -n "$artist" ] || artist=$first_artist
            case "$first_provider" in
                bilibili) providers='bilibili kw wy tx';;
                lxwy) providers='wy kw tx bilibili';;
                lxtx) providers='tx kw wy bilibili';;
                *) providers='kw wy tx bilibili';;
            esac;;
        artist)
            [ -n "$artist" ] || return 1
            # Kuwo's artist catalogue exposes media-backed metadata. The
            # search-only lists from other services may contain previews.
            case "$first_provider" in
                bilibili) providers='bilibili kw wy mg tx';;
                lxtx) providers='tx kw wy mg bilibili';;
                *) providers='kw wy mg tx bilibili';;
            esac;;
        *) return 1;;
    esac
    for provider in $providers; do
        public_playlist_owns "$generation" || return 5
        printf '%s\n' "$plan" | awk -v route="$provider" '$1==route {found=1} END {exit !found}' || continue
        rc=0
        case "$scope:$provider" in
            album*:bilibili)
                local bv=${first_id#bilibili:}
                case "$first_id" in
                    bilibili:*.*)
                        bv=${bv%%.*}
                        rows=$(public_background=1 public_catalog_job=1 public_network bili_api x/player/pagelist \
                            --album-parts "" "$artist" "$bv" --data-urlencode "bvid=$bv") || rc=$?;;
                    *) rows=$(public_background=1 public_catalog_job=1 public_network bili_album_catalog "$album" "$artist" "") || rc=$?;;
                esac;;
            artist:bilibili)
                rows=$(public_background=1 public_catalog_job=1 public_network bili_search artist "$artist 官方MV" "" "$artist") || rc=$?;;
            album*:kw) rows=$(public_background=1 public_catalog_job=1 public_network lx_kuwo_album_rows "$album" "$artist") || rc=$?;;
            album*:wy) rows=$(public_background=1 public_catalog_job=1 public_network lx_netease_album_rows "$album" "$artist") || rc=$?;;
            *:tx) rows=$(public_background=1 public_catalog_job=1 public_network \
                lx_qq_catalogue "" "$artist" "$album" "" "" metadata) || rc=$?;;
            artist:kw) rows=$(public_kuwo_artist_tail "$generation" "$artist") || rc=$?;;
            artist:wy) rows=$(public_background=1 public_catalog_job=1 public_network \
                lx_netease_catalogue "" "$artist" "" "" "" metadata) || rc=$?;;
            artist:mg) rows=$(public_background=1 public_catalog_job=1 public_network \
                lx_migu_catalogue "" "$artist" "" "" "" metadata) || rc=$?;;
        esac
        if [ "$rc" != 5 ] && [ -n "$rows" ]; then printf '%s\n' "$rows"; fi
        # An album is a single verified collection. Keep alternate providers
        # as fallback when the previous catalogue yielded no collection.
        if [ -n "$rows" ] && [ "$rc" = 0 ]; then
            case "$scope" in album*) return 0;; esac
            [ "$(printf '%s\n' "$rows" | grep -c .)" -lt 4 ] || return 0
        fi
    done
)

public_shuffle_scoped_tail() {
    local first="$1" seed="$2"
    FIRST_SCOPED_ROW="$first" LC_ALL=C awk -F '\t' -v seed="$seed" '
        BEGIN {
            split(ENVIRON["FIRST_SCOPED_ROW"],first,FS)
            seen_id[first[1]]=1
            title=first[4]; gsub(/[[:space:]]/,"",title); seen_title[title]=1
        }
        NF==7 && $6=="full" && $1 ~ /^(lxkw|lxwy|lxmg|lxtx|lxkg|qishui|bilibili):/ && $4!="" {
            title=$4; gsub(/[[:space:]]/,"",title)
            if (!seen_id[$1]++ && !seen_title[title]++ && count<48) rows[++count]=$0
        }
        END {
            srand(seed)
            for (i=count;i>0;i--) {
                j=1+int(rand()*i)
                print rows[j]
                rows[j]=rows[i]
            }
        }'
}

public_build_queue() (
    local generation="$1" first="$2" scope="$3" selection="$4" artist="$5" album="$6"
    local output rows rc attempt tail seed
    exec 9>&-
    case "$scope:$selection" in
        album:*|album-song:*|artist:*|song:*|search:*|random:*|chart:*抖音*) ;;
        *) return 0;;
    esac
    output=$(mktemp "$state_dir/catalog.XXXXXXXX") || return 1
    trap 'rm -f "$output"' EXIT
    trap 'exit 0' TERM INT HUP
    case "$scope" in
        album|album-song|artist)
            seed=$(music_random_seed) || return 1
            rows=$(public_scoped_queue_rows "$generation" "$first" "$scope" "$artist" "$album") || return 0
            # Filter every artist entry against the requested credit even
            # when a catalogue returns loosely related search matches.
            if [ "$scope" = artist ]; then
                rows=$(printf '%s\n' "$rows" | while IFS= read -r row; do
                    [ -n "$row" ] || continue
                    IFS="$tab" read -r _ _ _ _ credit _ _ <<EOF
$row
EOF
                    music_same_artist "$artist" "$credit" && printf '%s\n' "$row"
                done)
            fi
            tail=$(printf '%s\n' "$rows" | public_shuffle_scoped_tail "$first" "$seed") || return 1;;
        *)
            for attempt in 1 2 3 4 5 6 7 8; do
                public_playlist_owns "$generation" || return 0
                rc=0
                rows=$(public_background=1 public_catalog_job=1 public_network public_hot_catalog "$first") || rc=$?
                [ "$rc" = 5 ] || break
                sleep 0.5
            done
            [ "$rc" = 0 ] || { music_trace catalog-search-failed; return 0; }
            tail=$(printf '%s\n' "$rows" | hot_playlist_rows "$first") || return 1;;
    esac
    [ -n "$tail" ] || { music_trace catalog-single-track; return 0; }
    printf '%s\n%s\n' "$first" "$tail" >"$output" || return 1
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
        [ "$(wc -l <"$state_dir/public-queue")" = 1 ] &&
        [ "$(sed -n '1p' "$state_dir/public-queue")" = "$first" ] || return 0
    mv -f "$output" "$state_dir/public-queue" || return 1
    printf 'public %s\n' "$(wc -l <"$state_dir/public-queue")" >"$state_dir/last-batch"
    music_trace catalog-published
)

# This chart fallback only participates when the configured subscription
# declares a playable NetEase route. It contributes no media URLs.
lx_recent_chart() {
    local chart="$1" seed="$2" response row id title artist duration updated now
    response=$(lx_get --max-time 4 --get -e 'https://music.163.com/' \
        --data-urlencode "id=$chart" --data-urlencode n=20 \
        'https://music.163.com/api/v6/playlist/detail') || return 1
    updated=$(get "$response" '@.playlist.updateTime') || return 1
    case "$updated" in ''|*[!0-9]*) return 1;; esac
    [ "${#updated}" -eq 13 ] || return 1
    updated=${updated%???}
    now=$(date +%s) || return 1
    [ "$updated" -ge "$((now - 604800))" ] && [ "$updated" -le "$((now + 3600))" ] || return 1
    get "$response" '@.playlist.tracks[*]' | while IFS= read -r row; do
        public_network_allowed || return 5
        case "$(get "$row" '@.fee')" in 0|8) ;; *) continue;; esac
        id=$(get "$row" '@.id') || continue
        case "$id" in ''|*[!0-9]*|?????????????*) continue;; esac
        title=$(get "$row" '@.name') && [ "${#title}" -le 160 ] || continue
        case "$title" in *'('*|*'（'*|*伴奏*|*试听*|*片段*|*纯音乐*) continue;; esac
        artist=$(get "$row" '@.ar[0].name') && [ "${#artist}" -le 160 ] || continue
        if get "$row" '@.ar[1].name' >/dev/null 2>&1; then continue; fi
        duration=$(get "$row" '@.dt') || continue
        case "$duration" in ''|*[!0-9]*|???????*) continue;; esac
        [ "$duration" -ge 100000 ] && [ "$duration" -le 480000 ] || continue
        catalog_line "lxwy:$id" "$duration" '洛雪·网易云音乐' "$title" "$artist" netease
    done | awk -F '\t' -v seed="$seed" '
        NF==7 && $4!="" && $5!="" && count[$5]++<2 {rows[++n]=$0}
        END {srand(seed); while (n) {
            i=1+int(rand()*n); print rows[i]; rows[i]=rows[n--]
        }}'
}

public_hot_catalog() {
    local first="${1:-}" rows= seed initial backup chart
    lx_catalogue_has_route wy || return 0
    public_network_allowed || return 5
    seed=$(music_random_seed) || return 1
    if [ "$((seed % 2))" = 0 ]; then initial=19723756 backup=3778678
    else initial=3778678 backup=19723756; fi
    for chart in "$initial" "$backup"; do
        public_network_allowed || return 5
        rows=$(lx_recent_chart "$chart" "$seed" | hot_playlist_rows "$first") || rows=
        public_network_allowed || return 5
        if [ "$(printf '%s\n' "$rows" | grep -c .)" -ge 2 ]; then
            printf '%s\n' "$rows"
            return 0
        fi
    done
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
        if bili_track_id "${id#bilibili:}"; then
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
            begin_public_playlist "$rows"
            return "$?"
        fi
        sleep .25
    done
    music_trace pcm-memory-expired
}

# Workers search independently. One decoder prepares a candidate at a time.
public_race_prepare() (
    local group="$1" workspace="$2" directory="$3"
    shift 3
    exec 8>"$state_dir/pcm-candidate.lock"
    until flock -n 8; do
        public_network_allowed || return 5
        sleep 0.05
    done
    [ ! -e "$workspace/ready-$group" ] && [ ! -e "$workspace/ready-fast-asr" ] || return 11
    public_network_allowed || return 5
    printf 'music-search %s pcm-start tick=%s\n' "$race_worker_key" "$(uptime_millis)" >&2
    public_pcm_prepare "$1" "$2" "$directory" "$3" || return "$?"
    [ -s "$directory/audible" ] && public_pcm_reader_path "$directory" &&
        [ "$pcm_phase" = ready ] || return 1
    if [ -f "$workspace/fast-asr" ]; then
        : >"$workspace/ready-fast-asr" || return 1
    fi
    : >"$workspace/ready-$group" || return 1
    printf 'music-search %s pcm-ready tick=%s\n' "$race_worker_key" "$(uptime_millis)" >&2
)

# This is a single, bounded record of the configured subscription's routes.
# No subscription code, media addresses, or per-song results are retained.
lx_catalogue_read() (
    local key
    [ -f "$lx_catalogue_cache" ] && [ ! -L "$lx_catalogue_cache" ] &&
        [ -O "$lx_catalogue_cache" ] && [ "$(wc -c <"$lx_catalogue_cache")" -le 272 ] || return 1
    {
        read -r key && [ "$key" = "$1" ] || return 1
        lx_catalogue_routes
    } <"$lx_catalogue_cache"
)

lx_catalogue_routes() {
    LC_ALL=C awk '
        NF != 2 || $1 !~ /^(qs|wy|tx|kg|kw|mg)$/ ||
            $2 !~ /^(P|S|A)$/ || seen[$1]++ {invalid=1; next}
        { lines[++count]=$1 " " $2 }
        END {
            if (invalid || count < 1 || count > 6) exit 1
            for (i=1; i<=count; i++) print lines[i]
        }
    '
}

lx_catalogue_declared_routes() {
    lx_source_catalogues | LC_ALL=C awk '$1 ~ /^(qs|wy|tx|kg|kw|mg)$/' | lx_catalogue_routes
}

lx_catalogue_active_links() (
    local saved setting
    saved=${music_settings_snapshot:-}
    if [ -z "$saved" ]; then
        saved=$(/usr/lib/lx06/script-settings show "$installed_script" 2>/dev/null) || return 1
    fi
    setting=$(get "$saved" '@.values.lx_source_urls' 2>/dev/null) || setting=$lx_subscription
    lx_source_config_links "$setting"
)

lx_catalogue_plan() (
    local links="$1" link
    [ -n "$links" ] || return 1
    while IFS= read -r link; do
        [ -n "$link" ] || continue
        lx_source_snapshot_read "$link" routes || lx_catalogue_read "$link" || :
    done <<EOF | LC_ALL=C awk '
        BEGIN { strength["A"]=3; strength["S"]=2; strength["P"]=1 }
        !($1 in route) { order[++n]=$1 }
        strength[$2]>strength[route[$1]] { route[$1]=$2 }
        END { for(i=1;i<=n;i++) print order[i],route[order[i]] }
    ' | lx_catalogue_routes
$links
EOF
)

music_catalogue_plan() {
    bili_account_ready && printf '%s\n' 'bilibili P'
    lx_catalogue_plan "$1" || :
}

lx_catalogue_has_route() {
    local route="$1" links
    links=$(lx_catalogue_active_links) && [ -n "$links" ] || return 1
    lx_catalogue_plan "$links" | awk -v route="$route" '$1 == route {found=1} END {exit !found}'
}

lx_source_choose() (
    local links link routes
    links=$(lx_catalogue_active_links) || return 1
    while IFS= read -r link; do
        [ -n "$link" ] || continue
        routes=$(lx_source_snapshot_read "$link" routes || lx_catalogue_read "$link") || continue
        if printf '%s\n' "$routes" | awk '$1=="qs" && $2=="A" {found=1} END {exit !found}'; then
            lx_source_snapshot_read "$link" endpoint && return 0
        fi
    done <<EOF
$links
EOF
    printf '%s\n' track_v2
)

lx_kuwo_cdn() {
    local host
    case "$1" in https://*.kuwo.cn/*) ;; *) return 1;; esac
    case "$1" in *[[:space:]]*|*'\'*|*'"'*|*"'"*|*'#'*) return 1;; esac
    host=${1#https://}; host=${host%%/*}
    case "$host" in *[!a-z0-9.-]*|.*|*..) return 1;; *) return 0;; esac
}

lx_kuwo_catalogue() (
    local title="$1" singer="$2" album="$3" found t a collection length id url codec
    local result_index="${5:-1}" bitrate="${7:-1}"
    case "$result_index" in [1-8]) ;; *) return 1;; esac
    case "$bitrate" in 1|5) ;; *) return 1;; esac
    if [ -n "${4:-}" ]; then
        found=$(cat "$4") || return 6
    else
        local keyword="${singer:+$singer }$title"
        if [ -z "$title" ]; then
            keyword=$singer
            [ -z "$album" ] || keyword="${singer:+$singer }$album"
        fi
        [ -n "$keyword" ] || return 1
        found=$(lx_get --max-time 3 --get --data-urlencode "msg=$keyword" \
            --data-urlencode "n=$result_index" --data-urlencode "br=$bitrate" 'https://oiapi.net/api/Kuwo') || return 6
    fi
    t=$(get "$found" '@.data.song') && a=$(get "$found" '@.data.singer') || return 1
    [ -n "$t" ] && [ "${#t}" -le 160 ] && [ -n "$a" ] && [ "${#a}" -le 160 ] || return 1
    [ -z "$singer" ] || [ "$singer" = "$a" ] ||
        [ "$(music_artist_key "$singer")" = "$(music_artist_key "$a")" ] || return 1
    id=$(get "$found" '@.data.rid') && id=${id#MUSIC_} || return 1
    case "$id" in ''|*[!0-9]*|?????????????????*) return 1;; esac
    # This promotional credit is the same confirmed recording; preserve
    # explicit Live, remix and other user-requested versions verbatim.
    case "$id:$a:$t:$title" in
        '661397:徐若瑄:爱笑的眼睛-《别爱我》台湾偶像剧插曲:'|'661397:徐若瑄:爱笑的眼睛-《别爱我》台湾偶像剧插曲:爱笑的眼睛')
            t=爱笑的眼睛;;
    esac
    case "$title:$a:$t" in
        '慌啥子嘛:赵本山:慌啥子嘛 (赵本山版)-网剧《走马上任》推广曲') t=$title;;
        '冬眠:严浩翔:冬眠 (In My Mind)') t=$title;;
    esac
    if [ -n "$title" ]; then
        title_matches "$t" "$title" || return 1
    elif [ -z "$album" ]; then
        music_studio_title "$t" || return 1
    fi
    if [ -n "$album" ]; then
        collection=$(get "$found" '@.data.album') && [ "$album" = "$collection" ] || return 1
    fi
    length=$(get "$found" '@.data.time') || return 1
    case "$length" in ''|*[!0-9]*|????*) return 1;; esac
    [ "$length" -ge 5 ] && [ "$length" -le 900 ] || return 1
    public_race_identity
    if [ "${6:-}" = metadata ]; then
        catalog_line "lxkw:$id" "$((length*1000))" '洛雪·酷我音乐' "$t" "$a" kuwo
        return "$?"
    fi
    codec=$(get "$found" '@.data.format') || return 10
    case "$codec" in aac|flac|mp3) ;; *) return 10;; esac
    url=$(get "$found" '@.data.url') || return 8
    case "$url" in http://*.kuwo.cn/*) url="https://${url#http://}";; esac
    lx_kuwo_cdn "$url" || return 8
    catalog_line "lxkw:$id" "$((length*1000))" '洛雪·酷我音乐' "$t" "$a" kuwo
    printf '%s\t%s\n' "$codec" "$url"
)

# Resolve the collection ID before reading tracks so that versions and
# same-title albums cannot widen an existing queue.
lx_kuwo_queue_streams() (
    local title="$1" artist="$2" wanted="$3" response row id rank quality url first= found= last=
    # Query only the selected recording. The fallback bitrate is allowed
    # when it returns that same catalogue ID.
    for rank in 1 2 3; do
        for quality in 1 5; do
            public_network_allowed || return 5
            response=$(lx_kuwo_catalogue "$title" "$artist" "" "" "$rank" "" "$quality") || continue
            case "$response" in *"$newline"*) ;; *) continue;; esac
            row=${response%%"$newline"*}; id=${row%%"$tab"*}
            [ "$id" = "$wanted" ] || continue
            url=${response#*"$newline"}
            [ -n "$first" ] || first=$row
            [ "$last" = "$url" ] || found="${found:+$found$newline}$url"
            last=$url
        done
        [ -z "$first" ] || break
    done
    [ -n "$first" ] && [ -n "$found" ] || return 1
    printf '%s\n%s\n' "$first" "$found"
)

lx_kuwo_album_rows() (
    local album="$1" singer="$2" revision collection label credit album_id= rows song n id artist duration title
    revision=$(lx_get --max-time 4 --get --data-urlencode ft=album --data-urlencode "all=$album" \
        --data-urlencode pn=0 --data-urlencode rn=12 --data-urlencode rformat=json \
        --data-urlencode encoding=utf8 'https://search.kuwo.cn/r.s') || return 6
    for n in 0 1 2 3 4 5 6 7 8 9 10 11; do
        collection=$(get "$revision" "@.albumlist[$n]") || break
        label=$(get "$collection" '@.name') || continue
        title_matches "$label" "$album" || continue
        credit=$(get "$collection" '@.artist') || continue
        [ -z "$singer" ] || music_same_artist "$singer" "$credit" || continue
        id=$(get "$collection" '@.albumid') || continue
        case "$id" in ''|0*|*[!0-9]*|?????????????*) continue;; esac
        # With an explicit performer, the first exact collection can win.
        # With just the album title, multiple exact IDs need disambiguation.
        if [ -n "$album_id" ] && [ "$album_id" != "$id" ]; then return 13; fi
        album_id=$id
        [ -z "$singer" ] || break
    done
    [ -n "$album_id" ] || return 1
    public_network_allowed || return 5
    rows=$(lx_get --max-time 4 --get --data-urlencode stype=albuminfo --data-urlencode "albumid=$album_id" \
        --data-urlencode pn=0 --data-urlencode rn=48 --data-urlencode rformat=json \
        --data-urlencode encoding=utf8 'https://search.kuwo.cn/r.s') || return 6
    [ "$(get "$rows" '@.albumid')" = "$album_id" ] &&
        title_matches "$(get "$rows" '@.name')" "$album" || return 1
    if [ -n "$singer" ]; then music_same_artist "$singer" "$(get "$rows" '@.artist')" || return 1; fi
    get "$rows" '@.musiclist[*]' | head -n 48 | while IFS= read -r song; do
        public_network_allowed || exit 5
        [ "$(get "$song" '@.albumId')" = "$album_id" ] || continue
        title=$(get "$song" '@.name') && artist=$(get "$song" '@.artist') || continue
        [ -n "$title" ] && [ -n "$artist" ] && [ "${#title}" -le 160 ] && [ "${#artist}" -le 160 ] || continue
        id=$(get "$song" '@.musicrid') || continue
        id=${id#MUSIC_}
        case "$id" in ''|*[!0-9]*|?????????????????*) continue;; esac
        duration=$(get "$song" '@.duration') || continue
        case "$duration" in ''|*[!0-9]*|????*) continue;; esac
        [ "$duration" -ge 5 ] && [ "$duration" -le 900 ] || continue
        catalog_line "lxkw:$id" "$((duration*1000))" '洛雪·酷我音乐' "$title" "$artist" kuwo
    done
)

lx_netease_album_rows() (
    local album="$1" artist="$2" raw state response=
    state=$(mktemp "$state_dir/album-search.XXXXXXXX") || return 4
    trap 'rm -f "$state" "$state.detail"' EXIT
    trap 'exit 1' HUP INT TERM
    for raw in "${artist:+$artist }$album" "$album"; do
        [ "$raw" != "$response" ] || break
        response=$raw
        public_network_allowed || return 5
        lx_get --max-time 3 --get -e 'https://music.163.com/' --data-urlencode "s=$raw" \
            --data-urlencode type=10 --data-urlencode limit=8 --data-urlencode offset=0 \
            'https://music.163.com/api/search/get/web' >"$state" || continue
        if lx_netease_album "$album" "$artist" "$state" >"$state.detail"; then
            lx_netease_catalogue "" "" "$album" "" "$state.detail" metadata album
            return "$?"
        fi
    done
    return 1
)

lx_netease_queue_stream() (
    local id="$1" duration="$2" response url
    public_network_allowed || return 5
    response=$(curl -qfsS --proto '=https' --connect-timeout 2 --max-time 3 -A 'Mozilla/5.0' \
        -e 'https://music.163.com/' -o /dev/null -w '%{http_code} %{redirect_url}' \
        "https://music.163.com/song/media/outer/url?id=$id") || return 1
    case "$response" in 301\ *|302\ *|307\ *|308\ *) ;; *) return 1;; esac
    url=${response#* }
    case "$url" in http://*.music.126.net/*) url="https://${url#http://}";; esac
    lx_netease_cdn "$url" || return 1
    curl -qfsS --proto '=https' --connect-timeout 2 --max-time 3 --include \
        --range 0-2047 --max-filesize 4096 "$url" | head -c 8192 |
        bili_parser --netease-full-mp3 "$duration" || return 1
    printf 'mp3\t%s\n' "$url"
)

music_catalogue_identity() {
    [ -z "$1" ] || title_matches "$4" "$1" || return 1
    [ -z "$2" ] || music_same_artist "$2" "$5" || return 1
    [ -z "$3" ] || title_matches "$6" "$3" || return 1
    [ -n "$1" ] || [ -n "$3" ] || music_studio_title "$4"
}

lx_stream_host_allowed() {
    local provider="$1" url="$2" host
    case "$url" in
        https://*/*) ;;
        *) return 1;;
    esac
    case "$url" in *[[:space:]]*|*'\'*|*'"'*|*"'"*|*'#'*) return 1;; esac
    host=${url#https://}; host=${host%%/*}
    case "$host" in ''|*[!a-z0-9.-]*|.*|*..*) return 1;; esac
    case "$provider:$host" in
        tx:aqqmusic.tc.qq.com|tx:*.qqmusic.qq.com|tx:*.stream.qqmusic.com) ;;
        kg:*.kugou.com|kg:*.kgimg.com|kg:*.kugoucdn.com) ;;
        *) return 1;;
    esac
}

# Verify the authorized download represents the catalogue's complete file.
# AAC also passes the renderer's MP4 duration check before audio is admitted.
lx_stream_range() (
    local url="$1" expected="$2" seconds="$3" codec="$4" headers 
    headers=$(curl -qfsS --proto '=https' --connect-timeout 2 --max-time 3 \
        --range 0-63 --max-filesize 256 -D - -o /dev/null "$url") || return 1
    printf '%s\n' "$headers" | LC_ALL=C awk -v expected="$expected" -v seconds="$seconds" -v codec="$codec" '
        { sub(/\r$/,"") }
        /^HTTP\// { status=($2==206); media=0; total=0 }
        tolower($1)=="content-type:" {
            type=tolower($2)
            media=(type ~ /^audio\// || type=="application/octet-stream")
            if (codec=="aac") media=(type ~ /^(audio|video)\/mp4/)
        }
        tolower($1)=="content-range:" && $2=="bytes" && $3 ~ /^0-63\/[0-9]+$/ {
            sub(/^0-63\//,"",$3); total=$3+0
        }
        END { exit !(status && media && total>=seconds*6000 && total<=80000000 &&
            (!expected || total==expected)) }'
)

lx_qq_mid() {
    case "$1" in ''|*[!a-zA-Z0-9]*) return 1;; esac
    [ "${#1}" -ge 12 ] && [ "${#1}" -le 24 ]
}

lx_qq_stream() (
    local mid="$1" media="$2" song="$3" seconds="$4" type="$5" response path origin url
    local quality codec suffix size_key size filename index
    for quality in F000 M800 M500 C400; do
        case "$quality" in
            F000) codec=flac; suffix=flac; size_key=size_flac;;
            M800) codec=mp3; suffix=mp3; size_key=size_320mp3;;
            M500) codec=mp3; suffix=mp3; size_key=size_128mp3;;
            C400) codec=aac; suffix=m4a; size_key=;;
        esac
        size=0
        if [ -n "$size_key" ]; then
            size=$(get "$song" "@.file.$size_key") || continue
            case "$size" in ''|0|*[!0-9]*|?????????*) continue;; esac
        fi
        filename="$quality$media.$suffix"
        public_network_allowed || return 5
        response=$(lx_get --max-time 3 --get --referer 'https://y.qq.com/' \
            --data-urlencode "data={\"req_0\":{\"module\":\"vkey.GetVkeyServer\",\"method\":\"CgiGetVkey\",\"param\":{\"guid\":\"10000\",\"songmid\":[\"$mid\"],\"songtype\":[$type],\"filename\":[\"$filename\"],\"uin\":\"0\",\"loginflag\":1,\"platform\":\"20\"}},\"comm\":{\"uin\":0,\"format\":\"json\",\"ct\":24,\"cv\":0}}" \
            'https://u.y.qq.com/cgi-bin/musicu.fcg') || continue
        [ "$(get "$response" '@.req_0.data.midurlinfo[0].songmid')" = "$mid" ] &&
            [ "$(get "$response" '@.req_0.data.midurlinfo[0].result')" = 0 ] || continue
        path=$(get "$response" '@.req_0.data.midurlinfo[0].purl') || continue
        case "$path" in "$filename"\?*) ;; *) continue;; esac
        for index in 0 1; do
            origin=$(get "$response" "@.req_0.data.sip[$index]") || continue
            case "$origin" in http://*) origin="https://${origin#http://}";; esac
            url="$origin$path"
            lx_stream_host_allowed tx "$url" && lx_stream_range "$url" "$size" "$seconds" "$codec" || continue
            printf '%s\t%s\n' "$codec" "$url"
            return 0
        done
    done
    return 8
)

lx_qq_gateway() {
    local module="$1" method="$2" params="$3" response
    public_network_allowed || return 5
    response=$(lx_get --max-time 3 --get --referer 'https://y.qq.com/' \
        --data-urlencode "data={\"req_0\":{\"module\":\"$module\",\"method\":\"$method\",\"param\":$params},\"comm\":{\"uin\":0,\"format\":\"json\",\"ct\":24,\"cv\":0}}" \
        'https://u.y.qq.com/cgi-bin/musicu.fcg') || return 8
    [ "$(get "$response" '@.req_0.code')" = 0 ] || return 8
    get "$response" '@.req_0.data'
}

lx_qq_detail() {
    local mid="$1" data song
    lx_qq_mid "$mid" || return 1
    data=$(lx_qq_gateway music.pf_song_detail_svr get_song_detail_yqq "{\"song_mid\":\"$mid\"}") || return "$?"
    song=$(get "$data" '@.track_info') || return 8
    [ "$(get "$song" '@.mid')" = "$mid" ] || return 8
    printf '%s\n' "$song"
}

lx_qq_suggest() {
    lx_get --max-time 3 --get --referer 'https://y.qq.com/' \
        --data-urlencode "key=$1" --data-urlencode format=json \
        'https://c.y.qq.com/splcloud/fcgi-bin/smartbox_new.fcg'
}

lx_qq_collection() (
    local results="$1" artist="$2" album="$3" suggestion expected mid name credit data
    if [ -n "$album" ]; then
        expected=album
    else
        expected=singer
    fi
    for index in 0 1 2 3; do
        suggestion=$(get "$results" "@.data.$expected.itemlist[$index]") || break
        mid=$(get "$suggestion" '@.mid') && lx_qq_mid "$mid" || continue
        name=$(get "$suggestion" '@.name') || continue
        if [ "$expected" = album ]; then
            credit=$(get "$suggestion" '@.singer') || continue
            title_matches "$name" "$album" || continue
            [ -z "$artist" ] || music_same_artist "$artist" "$credit" || continue
            data=$(lx_qq_gateway music.musichallAlbum.AlbumSongList GetAlbumSongList \
                "{\"albumMid\":\"$mid\",\"begin\":0,\"num\":16,\"order\":2}") || return "$?"
            [ "$(get "$data" '@.albumMid')" = "$mid" ] || return 8
        else
            music_same_artist "$artist" "$name" || continue
            data=$(lx_qq_gateway musichall.song_list_server GetSingerSongList \
                "{\"singerMid\":\"$mid\",\"begin\":0,\"num\":16,\"order\":1}") || return "$?"
            [ "$(get "$data" '@.singerMid')" = "$mid" ] || return 8
        fi
        printf '%s\n' "$data"
        return 0
    done
    return 1
)

lx_qq_catalogue() (
    local title="$1" artist="$2" album="$3" expected="$4" cached="$5" metadata="${6:-}"
    local results song detail i mid media t a collection length type rendition selected=0 tried=0 final=1
    if [ -z "$expected" ]; then
        if [ -n "$cached" ]; then results=$(cat "$cached") || return 6
        else
            results=$(lx_qq_suggest "${artist:+$artist }${title:-$album}") || return 6
        fi
        [ "$(get "$results" '@.code')" = 0 ] || return 6
        if [ -z "$title" ]; then
            detail=$(lx_qq_collection "$results" "$artist" "$album") || return "$?"
        fi
    fi
    for i in 0 1 2 3 4 5 6 7 8 9 10 11 12 13 14 15; do
        if [ -n "$expected" ]; then
            [ "$i" = 0 ] || break
            song=$(lx_qq_detail "$expected") || return "$?"
        elif [ -z "$title" ]; then
            song=$(get "$detail" "@.songList[$i].songInfo") || break
        else
            t=$(get "$results" "@.data.song.itemlist[$i].name") || break
            title_matches "$t" "$title" || continue
            a=$(get "$results" "@.data.song.itemlist[$i].singer") || continue
            [ -z "$artist" ] || music_same_artist "$artist" "$a" || continue
            mid=$(get "$results" "@.data.song.itemlist[$i].mid") && lx_qq_mid "$mid" || continue
            [ "$selected" -lt 2 ] || break
            selected=$((selected+1))
            song=$(lx_qq_detail "$mid") || { final=8; continue; }
        fi
        mid=$(get "$song" '@.mid') && lx_qq_mid "$mid" || continue
        t=$(get "$song" '@.title') && a=$(get "$song" '@.singer[0].name') || continue
        [ -n "$t" ] && [ -n "$a" ] && [ "${#t}" -le 160 ] && [ "${#a}" -le 160 ] || continue
        collection=$(get "$song" '@.album.name') || collection=
        music_catalogue_identity "$title" "$artist" "$album" "$t" "$a" "$collection" || continue
        if [ -n "$artist" ] && get "$song" '@.singer[1].name' >/dev/null 2>&1; then continue; fi
        if [ "$(get "$song" '@.pay.pay_play')" != 0 ]; then final=12; continue; fi
        length=$(get "$song" '@.interval') || continue
        case "$length" in ''|*[!0-9]*|????*) continue;; esac
        [ "$length" -ge 15 ] && [ "$length" -le 900 ] || continue
        public_race_identity
        if [ "$metadata" = metadata ]; then
            catalog_line "lxtx:$mid" "$((length*1000))" '洛雪·QQ音乐' "$t" "$a" qq
            final=0
            continue
        fi
        media=$(get "$song" '@.file.media_mid') && lx_qq_mid "$media" || continue
        type=$(get "$song" '@.type') || type=0
        case "$type" in [0-9]|[0-9][0-9]) ;; *) continue;; esac
        tried=$((tried+1))
        if rendition=$(lx_qq_stream "$mid" "$media" "$song" "$length" "$type"); then
            catalog_line "lxtx:$mid" "$((length*1000))" '洛雪·QQ音乐' "$t" "$a" qq
            printf '%s\n' "$rendition"
            return 0
        fi
        final=8
        [ "$tried" -lt 2 ] || break
    done
    return "$final"
)

lx_kg_id() {
    case "$1" in *[!a-fA-F0-9]*) return 1;; esac
    [ "${#1}" -eq 32 ]
}

lx_kg_stream() (
    local id="$1" album="$2" song="$3" duration="$4" response hash url size
    public_network_allowed || return 5
    response=$(lx_get --max-time 3 --get --referer 'https://www.kugou.com/' \
        --data-urlencode 'r=play/getdata' --data-urlencode "hash=$id" \
        --data-urlencode "album_id=$album" --data-urlencode platid=4 \
        --data-urlencode mid=00000000000000000000000000000000 \
        'https://wwwapi.kugou.com/yy/index.php') || return 6
    [ "$(get "$response" '@.status')" = 1 ] || return 15
    hash=$(get "$response" '@.data.hash') && [ "$(printf '%s' "$hash" | tr a-f A-F)" = "$id" ] || return 8
    size=$(get "$song" '@.FileSize') || return 8
    case "$size" in ''|0|*[!0-9]*|?????????*) return 8;; esac
    url=$(get "$response" '@.data.play_url') || return 8
    case "$url" in http://*) url="https://${url#http://}";; esac
    lx_stream_host_allowed kg "$url" && lx_stream_range "$url" "$size" "$duration" mp3 || return 8
    printf 'mp3\t%s\n' "$url"
)

lx_kg_catalogue() (
    local title="$1" artist="$2" album="$3" expected="$4" cached="$5"
    local results song i hash aid t a collection length rendition result final=1 tried=0
    if [ -n "$cached" ]; then results=$(cat "$cached") || return 6
    else
        results=$(lx_get --max-time 3 --get --data-urlencode "keyword=${artist:+$artist }${title:-$album}" \
            --data-urlencode page=1 --data-urlencode pagesize=8 'https://songsearch.kugou.com/song_search_v2') || return 6
    fi
    for i in 0 1 2 3 4 5 6 7; do
        song=$(get "$results" "@.data.lists[$i]") || break
        hash=$(get "$song" '@.FileHash') && lx_kg_id "$hash" || continue
        hash=$(printf '%s' "$hash" | tr a-f A-F)
        aid=$(get "$song" '@.AlbumID') || continue
        case "$aid" in ''|*[!0-9]*|?????????????*) continue;; esac
        [ -z "$expected" ] || [ "$expected" = "$hash:$aid" ] || continue
        t=$(get "$song" '@.SongName') && a=$(get "$song" '@.SingerName') || continue
        [ -n "$t" ] && [ -n "$a" ] && [ "${#t}" -le 160 ] && [ "${#a}" -le 160 ] || continue
        collection=$(get "$song" '@.AlbumName') || collection=
        music_catalogue_identity "$title" "$artist" "$album" "$t" "$a" "$collection" || continue
        if [ "$(get "$song" '@.Privilege')" != 0 ] || [ "$(get "$song" '@.PayType')" != 0 ]; then final=12; continue; fi
        length=$(get "$song" '@.Duration') || continue
        case "$length" in ''|*[!0-9]*|????*) continue;; esac
        [ "$length" -ge 15 ] && [ "$length" -le 900 ] || continue
        public_race_identity
        tried=$((tried+1))
        result=0
        rendition=$(lx_kg_stream "$hash" "$aid" "$song" "$length") || result=$?
        case "$result" in
            0) catalog_line "lxkg:$hash:$aid" "$((length*1000))" '洛雪·酷狗音乐' "$t" "$a" kugou; printf '%s\n' "$rendition"; return 0;;
            5) return 5;;
            15) return 15;;
        esac
        final=8
        [ "$tried" -lt 2 ] || break
    done
    return "$final"
)

lx_migu_search() {
    lx_get --max-time 5 --get -H 'Accept: application/json' \
        --data-urlencode "text=$1" --data-urlencode pageNo=1 --data-urlencode "pageSize=$2" \
        'https://app.u.nf.migu.cn/pc/resource/song/item/search/v1.0'
}

lx_migu_id() {
    case "$1" in ''|*[!A-Za-z0-9]*) return 1;; esac
    [ "${#1}" -le 32 ]
}

lx_migu_cdn() {
    case "$1" in https://freetyst.nf.migu.cn/*) ;; *) return 1;; esac
    case "$1" in *[[:space:]]*|*'\'*|*'"'*|*"'"*|*'#'*) return 1;; *) return 0;; esac
}

lx_migu_stream() (
    local song="$1" content="$2" copyright="$3" seconds="$4" format index kind size answer url headers
    for format in HQ PQ; do
        for index in 0 1 2 3 4 5 6 7; do
            kind=$(get "$song" "@.audioFormats[$index].formatType") || break
            [ "$kind" = "$format" ] && [ "$(get "$song" "@.audioFormats[$index].resourceType")" = 2 ] || continue
            size=$(get "$song" "@.audioFormats[$index].asize") || continue
            case "$size" in ''|*[!0-9]*|?????????*) continue;; esac
            [ "$size" -ge "$((seconds*12000))" ] && [ "$size" -le 40000000 ] || continue
            answer=$(curl -qfsS --proto '=https' --connect-timeout 2 --max-time 3 --get \
                -e 'https://music.migu.cn/' -o /dev/null -w '%{http_code} %{redirect_url}' \
                --data-urlencode "toneFlag=$format" --data-urlencode netType=00 --data-urlencode ua=Android_migu \
                --data-urlencode version=5.1 --data-urlencode "copyrightId=$copyright" \
                --data-urlencode "contentId=$content" --data-urlencode resourceType=2 --data-urlencode channel=0 \
                'https://app.pd.nf.migu.cn/MIGUM2.0/v1.0/content/sub/listenSong.do') || continue
            [ "${answer%% *}" = 302 ] || continue
            url=${answer#* }
            lx_migu_cdn "$url" || continue
            headers=$(curl -qfsS --proto '=https' --connect-timeout 2 --max-time 3 \
                --range 0-63 --max-filesize 256 -D - -o /dev/null "$url") || continue
            printf '%s\n' "$headers" | awk -v size="$size" '
                { sub(/\r$/,"") }
                /^HTTP\// { status = ($2 == 206); media = 0; bytes = 0 }
                tolower($1) == "content-type:" { media = (tolower($2) ~ /^audio\/mpeg/) }
                tolower($1) == "content-range:" { bytes = ($2 == "bytes" && $3 == "0-63/" size) }
                END { exit !(status && media && bytes) }
            ' || continue
            printf 'mp3\t%s\n' "$url"
            return 0
        done
    done
    return 8
)

lx_migu_catalogue() (
    local title="$1" artist="$2" album="$3" expected="${4:-}" results song t a seconds id copyright rendition index
    local rejected=1 top_artist= metadata="${6:-}"
    if [ -n "${5:-}" ]; then
        results=$(cat "$5") || return 6
    else
        results=$(lx_migu_search "${artist:+$artist }$title" 8) || return 6
    fi
    for index in 0 1 2 3 4 5 6 7; do
        song=$(get "$results" "@[$index]") || break
        t=$(get "$song" '@.songName') && [ -n "$t" ] && [ "${#t}" -le 160 ] || continue
        if [ -n "$title" ]; then title_matches "$t" "$title" || continue
        elif [ -z "$album" ]; then music_studio_title "$t" || continue; fi
        a=$(get "$song" '@.singerList[0].name') && [ -n "$a" ] || continue
        [ -z "$artist" ] || [ "$artist" = "$a" ] || continue
        if get "$song" '@.singerList[1].name' >/dev/null 2>&1; then continue; fi
        [ -z "$album" ] || [ "$(get "$song" '@.albumName')" = "$album" ] || continue
        id=$(get "$song" '@.contentId') && lx_migu_id "$id" || continue
        copyright=$(get "$song" '@.copyrightId') && lx_migu_id "$copyright" || continue
        [ -z "$expected" ] || [ "$expected" = "$id:$copyright" ] || continue
        [ -n "$top_artist" ] || top_artist=$a
        case "$(get "$song" '@.restrictType')" in
            0) ;; *) rejected=12; continue;;
        esac
        if get "$song" '@.showTags[*]' 2>/dev/null | grep -Fxq vip; then rejected=12; continue; fi
        seconds=$(get "$song" '@.duration') || continue
        case "$seconds" in ''|*[!0-9]*|????*) continue;; esac
        [ "$seconds" -ge 5 ] && [ "$seconds" -le 900 ] || continue
        public_race_identity
        if [ "$metadata" = metadata ]; then
            catalog_line "lxmg:$id:$copyright" "$((seconds*1000))" '洛雪·咪咕音乐' "$t" "$a" migu
            rejected=0
            continue
        fi
        if rendition=$(lx_migu_stream "$song" "$id" "$copyright" "$seconds"); then
            if [ -n "${5:-}" ] && [ -z "$artist" ] && [ "$a" != "$top_artist" ]; then
                printf '@ranked-backup\t'
            fi
            catalog_line "lxmg:$id:$copyright" "$((seconds*1000))" '洛雪·咪咕音乐' "$t" "$a" migu
            printf '%s\n' "$rendition"
            return
        fi
        rejected=8
    done
    return "$rejected"
)

lx_netease_cdn() {
    local host
    case "$1" in https://*.music.126.net/*) ;; *) return 1;; esac
    case "$1" in *[[:space:]]*|*'\'*|*'"'*|*"'"*|*'#'*) return 1;; esac
    host=${1#https://}; host=${host%%/*}
    case "$host" in *[!a-z0-9.-]*|.*|*..*) return 1;; *) return 0;; esac
}

music_studio_title() {
    case "$1" in
        *现场*|*現場*|*演唱会*|*演唱會*|*[Ll][Ii][Vv][Ee]*|*翻唱*|*伴奏*|*剪辑*|*剪輯*|*试听*|*試聽*|*串烧*|*串燒*) return 1;;
    esac
    return 0
}

lx_netease_album() (
    local album="$1" singer="$2" index result collection credit id detail
    result=$(cat "$3") || return 6
    for index in 0 1 2 3 4 5 6 7; do
        collection=$(get "$result" "@.result.albums[$index]") || break
        title_matches "$(get "$collection" '@.name')" "$album" || continue
        credit=$(get "$collection" '@.artist.name') || continue
        [ -z "$singer" ] || [ "$(music_artist_key "$credit")" = "$(music_artist_key "$singer")" ] || continue
        id=$(get "$collection" '@.id') || continue
        case "$id" in ''|*[!0-9]*|?????????????*) continue;; esac
        public_network_allowed || return 5
        detail=$(lx_get --max-time 3 -e 'https://music.163.com/' "https://music.163.com/api/album/$id") || return 6
        title_matches "$(get "$detail" '@.album.name')" "$album" || continue
        [ "$(get "$detail" '@.album.id')" = "$id" ] || continue
        printf '%s\n' "$detail"
        return 0
    done
    return 1
)

lx_netease_catalogue() (
    local title="$1" artist="$2" album="$3" expected_id="$4" cached="${5:-}"
    local results song index actual singer collection id duration response url failure=1 top_artist=
    local list='@.result.songs' metadata="${6:-}" body_type="${7:-}"
    [ "$body_type" != album ] || list='@.songs'
    if [ -n "$cached" ]; then
        results=$(cat "$cached") || return 6
    else
        results=$(lx_get --max-time 3 --get -e 'https://music.163.com/' \
            --data-urlencode "s=$artist $title" --data-urlencode type=1 --data-urlencode limit=8 \
            --data-urlencode offset=0 'https://music.163.com/api/search/get/web') || return 6
    fi
    if [ "$body_type" = album ] && ! get "$results" '@.songs[0]' >/dev/null 2>&1; then
        list='@.album.songs'
    fi
    for index in 0 1 2 3 4 5 6 7; do
        song=$(get "$results" "$list[$index]") || break
        actual=$(get "$song" '@.name') && [ -n "$actual" ] && [ "${#actual}" -le 160 ] || continue
        if [ -n "$title" ]; then title_matches "$actual" "$title" || continue
        elif [ -z "$album" ]; then music_studio_title "$actual" || continue; fi
        singer=$(get "$song" '@.artists[0].name') && [ -n "$singer" ] || continue
        [ -z "$artist" ] || [ "$(music_artist_key "$singer")" = "$(music_artist_key "$artist")" ] || continue
        if get "$song" '@.artists[1].name' >/dev/null 2>&1; then continue; fi
        if [ -n "$album" ] && [ "$body_type" != album ]; then
            collection=$(get "$song" '@.album.name') && title_matches "$collection" "$album" || continue
        fi
        id=$(get "$song" '@.id') || continue
        case "$id" in ''|*[!0-9]*|?????????????*) continue;; esac
        [ -z "$expected_id" ] || [ "$id" = "$expected_id" ] || continue
        duration=$(get "$song" '@.duration') || continue
        case "$duration" in ''|*[!0-9]*|???????*) continue;; esac
        [ "$duration" -ge 15000 ] && [ "$duration" -le 900000 ] || continue
        public_race_identity
        [ -n "$top_artist" ] || top_artist=$singer
        if [ "$metadata" = metadata ]; then
            catalog_line "lxwy:$id" "$duration" '洛雪·网易云音乐' "$actual" "$singer" netease
            failure=0
            continue
        fi
        public_network_allowed || return 5
        failure=8
        response=$(curl -qfsS --proto '=https' --connect-timeout 2 --max-time 3 -A 'Mozilla/5.0' \
            -e 'https://music.163.com/' -o /dev/null -w '%{http_code} %{redirect_url}' \
            "https://music.163.com/song/media/outer/url?id=$id") || continue
        case "$response" in 301\ *|302\ *|307\ *|308\ *) ;; *) continue;; esac
        url=${response#* }
        case "$url" in http://*.music.126.net/*) url="https://${url#http://}";; esac
        lx_netease_cdn "$url" || continue
        if curl -qfsS --proto '=https' --connect-timeout 2 --max-time 3 \
            --include --range 0-2047 --max-filesize 4096 "$url" |
            head -c 8192 | bili_parser --netease-full-mp3 "$duration"; then
            if [ -n "$cached" ] && [ -z "$artist" ] && [ "$singer" != "$top_artist" ]; then
                printf '@ranked-backup\t'
            fi
            catalog_line "lxwy:$id" "$duration" '洛雪·网易云音乐' "$actual" "$singer" netease
            printf 'mp3\t%s\n' "$url"
            return 0
        fi
    done
    return "$failure"
)


public_race_identity() {
    [ -n "${race_worker_key:-}" ] && [ -f "$workspace/fast-asr" ] || return 0
    : >"$workspace/$race_worker_key.identity"
}

public_race_worker() {
    local key="$1" public_request="$2" workspace="$3" scope="$4" title="$5" artist="$6" music_album="$7"
    local route=${key#alias-} corrected=0 race_worker_key="$key"
    local dir group=luoxue transport rows line url duration quality digest binary endpoint
    local ranked_backup candidate_group top_artist= credit catalog_request_kind= queue_duration= candidate_title
    if [ -f "$workspace/queue-duration" ]; then
        IFS= read -r queue_duration <"$workspace/queue-duration" || return 2
        case "$queue_duration" in ''|*[!0-9]*|???????*) return 2;; esac
        catalog_request_kind=queue
    fi
    [ "$key" = "$route" ] || corrected=1
    if [ "$corrected" = 1 ] && [ -z "$artist" ]; then scope=search; fi
    local result=0 attempts=0 race_addresses prepared_id normalized reason=empty
    public_catalog_request_current "$public_request" || return 5
    binary=$(public_pcm_binary) || return 1
    case "$scope" in artist|album) title=;; esac
    normalized=$(bili_numeric_title "$title") || normalized=$title
    case "$route" in
        bilibili) bili_account_ready || return 2;;
        qs|kw|tx|kg|wy|mg) ;; *) return 2;;
    esac
    { IFS= read -r dir; IFS= read -r transport; } <"$workspace/$key" || return 2
    case "$dir" in "$state_dir"/pcm.????????) ;; *) return 2;; esac
    [ -d "$dir" ] && [ ! -L "$dir" ] && [ -O "$dir" ] || return 2
    case "$route:$transport" in
        bilibili:*)
            group=bilibili
            if [ "$scope" = album ] || [ "$scope" = album-song ]; then
                # The album pages can have decorated display names. For a
                # queued request, match the selected title after projection.
                [ -z "$queue_duration" ] || normalized=
                rows=$(bili_album_catalog "$music_album" "$artist" "$normalized" "$workspace/$key.http") || result=$?
            else
                local lyric_base lyric_evidence tries=0
                if [ -n "$artist" ] && [ -f "$workspace/qs" ] &&
                   lyric_base=$(bili_parser --lyrics-search-title "$title"); then
                    while ! [ -s "$workspace/qs.lyric" ]; do
                        public_network_allowed || return 5
                        [ ! -s "$workspace/qs.result" ] && [ "$tries" -lt 50 ] || return 1
                        tries=$((tries+1))
                        sleep 0.05
                    done
                    IFS= read -r lyric_evidence <"$workspace/qs.lyric" || return 1
                    title_matches "$lyric_evidence" "$lyric_base" || return 1
                    normalized=$lyric_base
                    music_trace catalog-speech-correction
                fi
                rows=$(bili_parser --cached-bili-search "$workspace/$key.http" "$scope" "$normalized" "$artist") || result=$?
            fi;;
        qs:A|qs:P)
            endpoint=$(lx_source_choose) || endpoint=track_v2
            local lookup=--qishui-prefetched
            [ ! -e "$workspace/asr-verified" ] || lookup=--qishui-prefetched-exact
            rows=$(bili_parser "$lookup" "$title" "$artist" "$music_album" "$endpoint" "$workspace/$key.http") || result=$?
            race_addresses=${rows#*"$newline"}
            rows=${rows%%"$newline"*};;
        kw:S|kw:P)
            rows=$(lx_kuwo_catalogue "$title" "$artist" "$music_album" "$workspace/$key.http") || result=$?
            race_addresses=${rows#*"$newline"}
            rows=${rows%%"$newline"*};;
        tx:P|kg:P)
            case "$route" in
                tx) rows=$(lx_qq_catalogue "$title" "$artist" "$music_album" "" "$workspace/$key.http") || result=$?;;
                kg) rows=$(lx_kg_catalogue "$title" "$artist" "$music_album" "" "$workspace/$key.http") || result=$?;;
            esac
            race_addresses=${rows#*"$newline"}
            rows=${rows%%"$newline"*};;
        wy:S|wy:P)
            if [ "$scope" = album ]; then
                if lx_netease_album "$music_album" "$artist" "$workspace/$key.http" >"$workspace/$key.album"; then
                    rows=$(lx_netease_catalogue "" "$artist" "$music_album" "" "$workspace/$key.album" "" album) || result=$?
                else
                    result=$?
                fi
            else
                rows=$(lx_netease_catalogue "$title" "$artist" "$music_album" "" "$workspace/$key.http") || result=$?
            fi
            race_addresses=${rows#*"$newline"}
            rows=${rows%%"$newline"*};;
        mg:S|mg:P)
            rows=$(lx_migu_catalogue "$title" "$artist" "$music_album" "" "$workspace/$key.http") || result=$?
            race_addresses=${rows#*"$newline"}
            rows=${rows%%"$newline"*};;
        *) return 1;;
    esac
    case "$result" in
        0) ;;
        6) public_race_record "$workspace" "$key" search-failed; return 1;;
        8) public_race_record "$workspace" "$key" stream-failed; return 1;;
        10) public_race_record "$workspace" "$key" unsupported-format; return 1;;
        12) public_race_identity; public_race_record "$workspace" "$key" preview-only; return 1;;
        14) public_race_record "$workspace" "$key" identity-unverified; return 1;;
        15) public_race_record "$workspace" "$key" authorization-required; return 1;;
        13)
            public_race_record "$workspace" "$key" ambiguous
            printf '%s\n' '@ambiguous'
            return 0;;
        *) public_race_record "$workspace" "$key" empty; return 1;;
    esac
    [ "$corrected" = 0 ] || group="alias-$group"
    while IFS= read -r line; do
        [ -n "$line" ] && [ "${#line}" -lt 700 ] || continue
        ranked_backup=0
        case "$line" in
            '@ranked-backup'"$tab"*) ranked_backup=1; line=${line#*"$tab"};;
        esac
        IFS="$tab" read -r url duration _ candidate_title credit quality digest <<EOF
$line
EOF
        if [ -n "$queue_duration" ]; then
            if [ "$route" = bilibili ]; then
                candidate_title=$(public_queued_track_title "$url" "$candidate_title" "$credit")
            fi
            title_matches "$candidate_title" "$title" && music_same_artist "$artist" "$credit" &&
                public_duration_matches "$duration" "$queue_duration" '' || continue
        fi
        if [ "$quality" != full ]; then reason=preview-only; continue; fi
        public_race_identity
        if [ "$route" = bilibili ] && [ -z "$artist" ]; then
            [ -n "$top_artist" ] || top_artist=$credit
            [ "$credit" = "$top_artist" ] || ranked_backup=1
        fi
        candidate_group=$group
        [ "$ranked_backup" = 0 ] || candidate_group=ranked-backup
        public_network_allowed || return 5
        case "$route:$url" in
            bilibili:bilibili:*)
                prepared_id=${url#bilibili:}
                if ! race_addresses=$(public_fresh_source=1 bili_lookup_sources "$prepared_id" "$duration" "$(( $(uptime_seconds) + 5 ))"); then
                    reason=stream-failed
                    continue
                fi;;
            qs:qishui:*) prepared_id="$url:$digest";;
            kw:lxkw:*|mg:lxmg:*|wy:lxwy:*|tx:lxtx:*|kg:lxkg:*) prepared_id="$url";;
            *) continue;;
        esac
        printf 'music-search %s media-resolved tick=%s\n' "$key" "$(uptime_millis)" >&2
        result=0
        public_race_prepare "$candidate_group" "$workspace" "$dir" "$prepared_id" "$duration" "$binary" || result=$?
        case "$result" in
            0)
                if [ "$scope" = album ]; then
                    case "$route" in
                        bilibili) printf '%s\n' "$rows" >"$workspace/$key.queue";;
                        wy) lx_netease_catalogue "" "$artist" "$music_album" "" "$workspace/$key.album" metadata album >"$workspace/$key.queue" || :;;
                        mg) lx_migu_catalogue "" "$artist" "$music_album" "" "$workspace/$key.http" metadata >"$workspace/$key.queue" || :;;
                    esac
                fi
                public_race_record "$workspace" "$key" ready
                [ "$ranked_backup" = 0 ] || printf '@ranked-backup\t'
                printf '%s\n' "$line"
                return;;
            3)
                if [ "$ranked_backup" = 0 ] && [ -n "$race_addresses" ] && [ "${#race_addresses}" -le 4096 ]; then
                    printf '%s\n' "$line" "$prepared_id" "$duration" "$race_addresses" >"$workspace/$key.memory" ||
                        rm -f "$workspace/$key.memory"
                fi
                reason=memory-pressure
                break;;
            5|11) return "$result";;
            *) reason=preflight-failed;;
        esac
        attempts=$((attempts + 1))
        [ "$attempts" -lt 3 ] || break
    done <<EOF
$rows
EOF
    public_race_record "$workspace" "$key" "$reason"
    return 1
}

public_race_record() {
    printf '%s\n' "$3" >"$1/$2.result"
    printf 'music-search %s %s\n' "$2" "$3" >&2
}

verified_music_alternate() {
    # These alternatives use a verified catalogue identity and preserve explicit versions.
    # Keep the captured transcript and try exact recordings before using it.
    if [ "$1" = 张靓颖 ]; then
        local heard
        heard=$(printf '%s' "$2" | sed 's/，//g;s/、//g;s/。//g;s/（//g;s/）//g;s/[,()[:space:]]//g;s/^9万字/九万字/;s/^９万字/九万字/')
        case "$heard" in
            花心)
                printf '画心\t张靓颖\n'; return 0;;
            九万子|9万子|９万子)
                printf '九万字\t张靓颖\n'; return 0;;
            九万字我爱你*双*留有|九万字我爱你*双*留有余|九万字我爱你*双*留有余温)
                # The title and credit are already explicit. A bounded portion
                # of the verified lyric can vary under ASR; keep version and
                # multi-command requests in the normal matching path.
                local lyric=${heard#九万字我爱你}
                [ "${#lyric}" -le 48 ] || return 1
                case "$lyric" in
                    *版*|*现场*|*合唱*|*改编*|*翻唱*|*伴奏*|*纯音*|*混音*|*[dD][jJ]*|*[lL][iI][vV][eE]*|*然后*|*再播*|*播放*|*别放*|*不要*) return 1;;
                esac
                printf '九万字\t张靓颖\n'; return 0;;
            亲密友间)
                printf '亲密有间\t张靓颖\n'; return 0;;
        esac
    fi
    case "$1" in
        翟潇闻|翟潇文|翟孝文|翟肖文|翟晓文|翟小文|迪小文|翟肖闻|翟孝闻)
            [ "$1:$2" != 翟潇闻:阿嚏 ] || return 1
            case "$2" in
                阿嚏|啊嚏|阿[Tt]|阿[Yy]|阿提|阿替)
                    printf '阿嚏\t翟潇闻\n'; return 0;;
            esac;;
        肖战|挑战)
            [ "$1:$2" != 肖战:轻轻 ] || return 1
            case "$2" in
                轻轻|轻青|青轻|青青|轻亲|亲轻|青亲|亲青|亲亲)
                    printf '轻轻\t肖战\n'; return 0;;
            esac;;
        王娜)
            case "$2" in 玫瑰也曾温柔过DJ钓鱼佬版|'玫瑰也曾温柔过 (DJ钓鱼佬版)') return 1;; esac
            local wording
            wording=$(printf '%s' "$2" | sed 's/，//g;s/、//g;s/[[:space:],()]//g;s/（//g;s/）//g' | tr '[:upper:]' '[:lower:]')
            case "$wording" in
                玫瑰也曾温柔过dj钓鱼佬|玫瑰也曾温柔过dj钓鱼佬版|玫瑰也曾温柔过dj钓鱼岛|玫瑰也曾温柔过dj钓鱼岛版|玫瑰也曾温柔过dj钓鱼郎|玫瑰也曾温柔过dj钓鱼郎版)
                    printf '玫瑰也曾温柔过 (DJ钓鱼佬版)\t王娜\n'; return 0;;
            esac;;
    esac
    case "$1:$2" in
        李荣浩:有谊想)
            printf '有理想\t李荣浩\n';;
        戴佩妮:i疯啊|戴佩妮:I疯啊|戴佩妮:爱疯啊)
            printf '爱疯了\t戴佩妮\n';;
        王菲:没错)
            printf '美错\t王菲\n';;
        孙燕姿:当冬夜见暖)
            printf '当冬夜渐暖\t孙燕姿\n';;
        周杰伦:风)
            printf '枫\t周杰伦\n';;
        戴雨桐:来迟)
            printf '来迟\t戴羽彤\n';;
        言承旭:失眠心|言承旭:失眠新|言承旭:痴眠心|闫承旭:失眠信)
            printf '失眠信\t言承旭\n';;
        刘宇宁:无明宙现场版|刘宇宁:无名咒现场版|刘宇宁:无名者现场版|刘宇宁:无名镇现场版|刘雨宁:无名咒现场版|刘雨宁:无名正现场版)
            printf '无明宙 (Live)\t刘宇宁\n';;
        刘宇宁:无明宙|刘宇宁:无名咒|刘宇宁:无名照|刘雨宁:无明宙|刘雨宁:无明咒|刘雨宁:无名照|摩登兄弟刘宇宁:无明宙|摩登兄弟刘宇宁:无名咒|摩登兄弟刘宇宁:无名照|摩登兄弟刘雨宁:无明咒|摩登兄弟刘雨宁:无名咒)
            # The official catalogue release includes the Live label. Exact
            # matches still win, and the alternatives above preserve versions.
            printf '无明宙 (Live)\t刘宇宁\n';;
        X玖少年团肖战:我们|X玖少年团肖战DAYTOY:我们|x玖少年团肖战:我们|X9少年团肖战:我们|X9少年团肖战贼快:我们|X9少年团肖战贼怪:我们|"X9少年团挑战最 joy:我们"|X9少年团肖战DAYTOY:我们)
            printf '我们\t肖战\n';;
        卓源:越走越远|卓园:越走越远)
            printf '越走越远\t卓沅\n';;
        *) return 1;;
    esac
}

# Keep a literal title first. A possessive reading also requires both catalogue fields to match.
verified_music_possessive() {
    case "$1" in ?*嘅?*) ;; *) return 1;; esac
    local credit=${1%%嘅*} song=${1#*嘅}
    [ "${#credit}" -le 80 ] && [ "${#song}" -le 160 ] || return 1
    case "$credit:$song" in *然后*|*同时*) return 1;; esac
    verified_music_alternate "$credit" "$song" || printf '%s\t%s\n' "$song" "$credit"
}

public_run_catalog_race() (
    local n=0
    exec 9>&-
    exec 7>"$state_dir/network.lock"
    until flock -n 7; do
        public_catalog_request_current "$public_request" || return 5
        n=$((n + 1))
        [ "$n" -lt 20 ] || return 6
        sleep 0.05
    done
    local workspace="$1" priority="$2" title="$3" routes="$4"
    local ticket="$state_dir/play-request" runner=--catalog-live-race
    [ "${catalog_request_kind:-}" != queue ] || ticket="$state_dir/queue-race-request"
    [ ! -f "$workspace/fast-asr" ] || runner=--catalog-fast-asr-race
    shift 4
    bili_parser "$runner" "$ticket" "$public_request" "$installed_script" \
        "$workspace" "$priority" "$scope" "$title" "$artist" "$music_album" "$routes" "$bili_account" "$@"
)

# Called with control.lock held. Only the slot recorded before this request's
# search may be retired. A newer song, a native stream, and speech are untouched.
public_release_old_pcm_for_memory() {
    local expected="$1" old_slot receipt slot index identity pcm_phase pcm_pid
    [ -n "$expected" ] && public_request_current "$public_request" &&
        [ ! -e "$state_dir/pending-slot" ] || return 1
    { read -r old_slot <"$state_dir/public-slot" &&
      read -r receipt slot index identity <"$state_dir/current"; } 2>/dev/null || return 1
    case "$old_slot" in a|b) ;; *) return 1;; esac
    [ "$receipt" = "$expected" ] && [ "$slot" = "$old_slot" ] &&
        public_pcm_reader "$old_slot" && [ "$identity" = "pcm:$pcm_pid" ] &&
        [ "$pcm_phase" = live ] || return 1
    public_clear_slot "$old_slot" || return 1
    rm -f "$state_dir/public-slot" "$state_dir/current" "$state_dir/skip" "$state_dir/ended" || return 1
    stop_refill
    music_stock_light off || :
    music_trace replacement-pcm-budget-release
}

# The native search process has already exited, so its sockets and workers no
# longer compete with this one decoder. Keep the highest-priority usable row
# for this request only and recheck the same memory guard before opening it.
public_retry_race_candidate() (
    local directory="$1" id="$2" duration="$3" expected="$4" binary result=0 memory_deadline=
    public_pcm_wait_memory 750 || result=$?
    case "$result" in
        0) ;;
        3)
            public_lock_refill && public_request_current "$public_request" || return 5
            if ! public_pcm_memory_available; then public_release_old_pcm_for_memory "$expected" || :; fi
            flock -u 9 || return 5;;
        *) return 5;;
    esac
    binary=$(public_pcm_binary) || return 1
    public_pcm_prepare_job "$id" "$duration" "$directory" "$binary" || return "$?"
    [ -s "$directory/audible" ] && public_pcm_reader_path "$directory" &&
        [ "$pcm_phase" = ready ]
)

music_confirmed_artist_credit() {
    # These are catalogue-verified artist names. Keep literal-title lookup
    # for unknown possessives, where the first part can belong to the title.
    case "$1" in
        周杰伦|周杰倫|陈奕迅|陳奕迅|李荣浩|李榮浩|戴佩妮|王菲|孙燕姿|孫燕姿|林俊杰|林俊傑|田馥甄|刘德华|劉德華|张靓颖|張靚穎|徐若瑄) return 0;;
        *) return 1;;
    esac
}

# After parallel exhaustion, try a standard-quality rendition, followed by
# additional exact-artist candidates when no individual title was requested.
public_recover_kuwo_pick() {
    local title="$1" rank bitrate attempt attempts='1:5'
    local response= row= id= duration= result binary dir=
    local race_addresses= race_ready_directory= tick rest
    case "$scope" in
        artist) title=; attempts='2:1 3:1 4:1 1:5';;
        album) title=;;
    esac
    binary=$(public_pcm_binary) || return 4
    for attempt in $attempts; do
        rank=${attempt%:*} bitrate=${attempt#*:}
        public_request_current "$public_request" || return 9
        flock -u 9 || return 4
        result=0
        response=$(public_network lx_kuwo_catalogue "$title" "$artist" "$music_album" "" "$rank" "" "$bitrate") || result=$?
        if [ "$result" = 0 ]; then
            case "$response" in
                *"$newline"*) row=${response%%"$newline"*}; race_addresses=${response#*"$newline"};;
                *) result=8;;
            esac
        fi
        if [ "$result" = 0 ]; then
            IFS="$tab" read -r id duration rest <<EOF
$row
EOF
            dir=$(mktemp -d "$state_dir/pcm.XXXXXXXX") || result=4
            if [ "$result" = 0 ]; then
                music_trace catalog-artist-alternative
                public_pcm_prepare_job "$id" "$duration" "$dir" "$binary" || result=$?
            fi
        fi
        if ! public_lock_refill || ! public_request_current "$public_request"; then
            [ -z "$dir" ] || public_pcm_remove_path "$dir" || :
            return 9
        fi
        if [ "$result" = 0 ] && [ -s "$dir/audible" ] &&
           public_pcm_reader_path "$dir" && [ "$pcm_phase" = ready ]; then
            race_ready_directory=$dir
            if public_wait_pending 6 && public_request_current "$public_request"; then
                music_trace catalog-race-kuwo
                read -r tick rest </proc/uptime
                ( umask 077; printf '%s code=0 winner=kw kw=ready-after-fallback rank=%s\n' "$tick" "$rank" \
                    >"$state_dir/catalog-last-result.new" &&
                  mv -f "$state_dir/catalog-last-result.new" "$state_dir/catalog-last-result" ) || :
                if begin_public_playlist "$row"; then return 0; else result=$?; fi
            else
                result=4
            fi
        fi
        [ -z "$dir" ] || public_pcm_remove_path "$dir" || :
        dir=
        race_ready_directory=
        case "$result" in 2|4) return 4;; 3) return 3;; 5) return 9;; esac
    done
    return 8
}

public_try_catalog_race() {
    local title="$1" priority="$2" selected="$3" queue_slot="${4:-}"
    local workspace routes= plan route transport dir result=0 winner row race_ready_directory= reason
    local final_error=1 memory_blocked=0 alternate= alt_title= alt_artist= key alternate_routes=
    local race_notes= outcomes= index_result=0 index_used=0 exact_identity=0 exact_empty=0 fast_asr=0
    local memory_key= memory_row= memory_id= memory_duration= race_addresses= previous_pcm=
    if public_read_receipt; then previous_pcm=$public_receipt; fi
    if [ -z "$queue_slot" ] && [ -z "$music_album" ]; then
        case "$scope" in
            song)
                alternate=${music_title_split:-}
                if [ -z "$alternate" ]; then
                    if [ "$priority" = first_ready ] &&
                        alternate=$(bili_parser --music-asr-fast "$title" "$artist") && [ -n "$alternate" ]; then
                        fast_asr=1
                    else
                        alternate=$(verified_music_alternate "$artist" "$title") || alternate=
                    fi
                fi
                ;;
            search) alternate=$(verified_music_possessive "$title") || alternate=;;
        esac
    fi
    if [ -z "$queue_slot" ] && [ -z "$alternate" ]; then
        case "$scope" in
            song|search|album-song)
                alternate=$(bili_parser --music-asr-alternate "$title" "$artist") || index_result=$?
                if [ "$index_result" = 0 ] && [ -n "$alternate" ]; then
                    index_used=1
                    music_trace catalog-asr-index
                fi;;
        esac
    fi
    if [ -z "$queue_slot" ] && [ -z "$alternate" ] && [ -z "$music_album" ] && [ "$scope" = song ] &&
       [ -n "$artist" ] && ! music_confirmed_artist_credit "$artist" &&
       [ "$selection" = "${artist}的$title" ] && [ "${#selection}" -le 160 ]; then
        # Search the literal text as an exact title too. If the index sees
        # multiple homophones for the whole title, retain that signal until
        # both literal and artist/title lookups have completed.
        if [ "$index_result" != 13 ]; then
            local literal_result=0
            bili_parser --music-asr-alternate "$selection" "" >/dev/null || literal_result=$?
            [ "$literal_result" != 13 ] || index_result=13
        fi
        alternate=$(printf '%s\t' "$selection")
    fi
    alt_title=${alternate%%"$tab"*}
    alt_artist=${alternate#*"$tab"}
    [ -n "$title" ] && [ "${#title}" -le 160 ] || return 8
    case "$installed_script" in /data/lx06/apps/*.sh) ;; *) return 4;; esac
    bili_parser --catalog-race-supported || return 4
    if ! public_pcm_memory_available; then
        # A new request can take over while reclaim restores free pages.
        local memory_deadline= admission_result=0
        flock -u 9
        public_pcm_wait_memory 2500 || admission_result=$?
        public_lock_refill && public_catalog_request_current "$public_request" || return 9
        case "$admission_result" in
            0) ;;
            3) music_trace pcm-low-memory; return 3;;
            *) return 9;;
        esac
    fi
    workspace=$(mktemp -d "$state_dir/race.XXXXXXXX") || return 4
    if [ -n "$queue_slot" ]; then
        printf '%s\n' "$queue_duration" >"$workspace/queue-duration" ||
            { rmdir "$workspace"; return 4; }
    fi
    if [ "$fast_asr" = 1 ]; then
        : >"$workspace/fast-asr" || { rmdir "$workspace"; return 4; }
    fi
    if [ -n "$queue_slot" ] || [ "$fast_asr" = 1 ] || [ "$index_used" = 1 ] || [ "$index_result" = 13 ]; then
        : >"$workspace/asr-verified" ||
            { rm -f "$workspace/queue-duration" "$workspace/fast-asr"; rmdir "$workspace"; return 4; }
    fi
    flock -u 9
    if [ -n "$selected" ]; then
        lx_source_refresh missing "$selected" >/dev/null 2>&1 || :
    fi
    plan=$(music_catalogue_plan "$selected")


    while read -r route transport; do
        case "$route" in bilibili|qs|kw|tx|kg|wy|mg) ;; *) continue;; esac
        case "$transport" in P|S|A) ;; *) continue;; esac
        [ ! -e "$workspace/$route" ] || continue
        dir=$(mktemp -d "$state_dir/pcm.XXXXXXXX") || continue
        if ! printf '%s\n%s\n' "$dir" "$transport" >"$workspace/$route"; then
            rmdir "$dir"
            continue
        fi
        routes="${routes:+$routes,}$route"
        if [ -n "$alternate" ]; then
            case "$route" in
                bilibili|qs|kw|wy|mg|tx|kg)
                    # A literal title is an exact lookup, including on the
                    # catalogues that return only one ranked match.
                    if [ -n "$alt_artist" ] && [ "$route" = qs ] && [ "$index_used:$fast_asr" = 0:0 ]; then continue; fi
                    key="alias-$route"
                    dir=$(mktemp -d "$state_dir/pcm.XXXXXXXX") || continue
                    if printf '%s\n%s\n' "$dir" "$transport" >"$workspace/$key"; then
                        alternate_routes="$alternate_routes,$key"
                    else
                        rmdir "$dir"
                    fi;;
            esac
        fi
    done <<EOF
$plan
EOF
    routes="$routes$alternate_routes"
    if [ -n "$routes" ]; then
        music_trace catalog-race-start
        if [ -n "$alternate" ]; then
            winner=$(public_run_catalog_race "$workspace" "$priority" "$title" "$routes" "$alt_title" "$alt_artist" 2>"$workspace/diagnostics") || result=$?
        else
            winner=$(public_run_catalog_race "$workspace" "$priority" "$title" "$routes" 2>"$workspace/diagnostics") || result=$?
        fi
        race_notes=$(awk '$1 == "music-search" && $2 ~ /^(alias-)?(bilibili|qs|kw|tx|kg|wy|mg)$/ &&
            ($3 == "search-failed" || $3 == "timeout") {
                stage = ($4 ~ /^stage=(search|queued|preflight)$/) ? substr($4, 7) : "search"
                print $2, $3 "-" stage
            }' "$workspace/diagnostics" 2>/dev/null)
        (umask 077
            awk '$1 == "music-search" && $2 == "transport" && $3 == "multi-failed" &&
                $4 ~ /^code=[0-9]+$/ { print $2, $3, $4 }
                $1 == "music-search" && $2 ~ /^(alias-)?(bilibili|qs|kw|tx|kg|wy|mg)$/ &&
                (($3 == "worker-start" && $4 ~ /^ms=[0-9]+$/) ||
                 ($3 ~ /^(media-resolved|pcm-start|pcm-ready)$/ && $4 ~ /^tick=[0-9]+$/)) {
                    if ($3 == "worker-start" && $5 ~ /^active=[1-3]$/) print $2, $3, $4, $5
                    else print $2, $3, $4
                    if (++n == 96) exit
                }' "$workspace/diagnostics" >"$workspace/phases"
        ) && mv -f "$workspace/phases" "$state_dir/catalog-last-phases" || rm -f "$workspace/phases"
        rm -f "$workspace/diagnostics"
    else
        result=6
    fi
    route=${winner%%"$tab"*}
    row=${winner#*"$tab"}
    if ! public_lock_refill || ! public_catalog_request_current "$public_request"; then result=5; fi


    if [ "$result" = 0 ] && [ "$row" != "$winner" ]; then
        case "$route" in
            bilibili|qs|kw|tx|kg|wy|mg|alias-bilibili|alias-qs|alias-kw|alias-wy|alias-mg|alias-tx|alias-kg) IFS= read -r race_ready_directory <"$workspace/$route" || result=6;;
            *) result=6;;
        esac
    fi
    for route in bilibili qs kw tx kg wy mg alias-bilibili alias-qs alias-kw alias-wy alias-mg alias-tx alias-kg; do
        [ -f "$workspace/$route" ] || continue
        IFS= read -r dir <"$workspace/$route" || dir=
        reason=uncompleted
        if [ -f "$workspace/$route.result" ]; then
            IFS= read -r reason <"$workspace/$route.result" || :
        elif [ -n "$race_notes" ]; then
            reason=$(printf '%s\n' "$race_notes" | awk -v route="$route" '$1==route { print $2; exit }')
            reason=${reason:-uncompleted}
        fi
        case "$reason" in
            ready|empty|ambiguous|memory-pressure|preview-only|preflight-failed|stream-failed|unsupported-format|identity-unverified|authorization-required|search-failed|search-failed-search|timeout|timeout-search|timeout-queued|timeout-preflight|stream-resolver-unavailable|uncompleted) ;;
            *) reason=uncompleted;;
        esac
        if [ "$reason" = uncompleted ] && [ -n "$race_ready_directory" ]; then reason=cancelled; fi
        outcomes="$outcomes $route=$reason"
        if [ "${route#alias-}" = "$route" ] || [ -z "$alt_artist" ]; then
            case "$reason" in
                empty) exact_empty=1;;
                ready|preview-only|preflight-failed|stream-failed|unsupported-format|authorization-required|identity-unverified|memory-pressure)
                    exact_identity=1;;
            esac
        fi
        case "$reason" in memory-pressure)
            memory_blocked=1
            if [ -z "$memory_key" ] && [ -f "$workspace/$route.memory" ]; then
                {
                    IFS= read -r memory_row && IFS= read -r memory_id &&
                    IFS= read -r memory_duration && race_addresses=$(head -c 4097)
                } <"$workspace/$route.memory" &&
                    [ -n "$race_addresses" ] && [ "${#race_addresses}" -le 4096 ] && memory_key=$route
            fi;;
            preview-only|preflight-failed|stream-failed|unsupported-format) final_error=8;;
            identity-unverified) [ "$final_error" = 8 ] || final_error=14;;
            search-failed|search-failed-search|timeout|timeout-search|timeout-queued|timeout-preflight|uncompleted)
                [ "$final_error" != 1 ] || final_error=6;;
        esac
        case "$dir" in
            "$state_dir"/pcm.????????)
                if [ "$dir" != "$race_ready_directory" ]; then public_pcm_remove_path "$dir" || :; fi;;
        esac
        rm -f "$workspace/$route" "$workspace/$route.result" "$workspace/$route.http" "$workspace/$route.memory" "$workspace/$route.identity" \
            "$workspace/$route.queue" "$workspace/$route.album"
    done
    rm -f "$workspace/ready-bilibili" "$workspace/ready-luoxue" \
        "$workspace/ready-alias-bilibili" "$workspace/ready-alias-luoxue" "$workspace/ready-ranked-backup" "$workspace/qs.lyric" "$workspace/qs.lyric.new"
    rm -f "$workspace/asr-verified" "$workspace/queue-duration" "$workspace/fast-asr" "$workspace/ready-fast-asr"
    rmdir "$workspace" || :
    [ "$result" != 5 ] || return 9
    # The index may suggest a different recording with the same pronunciation.
    # Preserve positive evidence of the exact title even if its source failed.
    if [ "$index_used" = 1 ]; then
        case "${winner%%"$tab"*}:$memory_key" in
            alias-*:*|:alias-*)
                if [ "$exact_identity" = 1 ] || [ "$exact_empty" = 0 ]; then
                    if [ -n "$race_ready_directory" ]; then
                        public_pcm_remove_path "$race_ready_directory" || :
                    fi
                    race_ready_directory=
                    case "$memory_key" in alias-*) memory_key=;; esac
                    music_trace catalog-asr-exact-guard
                    if [ -n "$memory_key" ]; then result=1
                    elif [ "$exact_identity" = 1 ]; then result=8
                    else result=6; fi
                    outcomes="$outcomes asr-guard=kept-original"
                fi;;
        esac
    fi
    if [ -n "$outcomes" ]; then
        local catalog_tick catalog_rest selected_route=
        if [ -n "$race_ready_directory" ]; then selected_route=${winner%%"$tab"*}; fi
        read -r catalog_tick catalog_rest </proc/uptime
        ( umask 077; printf '%s code=%s winner=%s pick=%s%s\n' "$catalog_tick" "$result" "${selected_route:--}" "${catalog_request_kind:-direct}" "$outcomes"             >"$state_dir/catalog-last-result.new" &&
          mv -f "$state_dir/catalog-last-result.new" "$state_dir/catalog-last-result" ) || :
    fi
    if [ -n "$queue_slot" ]; then
        [ -n "$race_ready_directory" ] || {
            [ "$memory_blocked" = 0 ] || return 3
            return 1
        }
        if public_refill_can_commit &&
           [ "$(sed -n "${next_index}p" "$state_dir/public-queue")" = "$next_original_row" ]; then
            result=0
            public_start "$row" "$queue_slot" || result=$?
            case "$result" in 0|2) next_row=$row; return "$result";; esac
        else
            result=5
        fi
        [ ! -d "$race_ready_directory" ] || public_pcm_remove_path "$race_ready_directory" || :
        return "$result"
    fi
    if [ "$result" = 13 ]; then
        if [ "$fast_asr" = 1 ]; then music_trace catalog-asr-ambiguous; return 16; fi
        return 13
    fi
    if [ -z "$race_ready_directory" ] && [ -n "$memory_key" ]; then
        local retry_dir retry_result=0
        retry_dir=$(mktemp -d "$state_dir/pcm.XXXXXXXX") || return 4
        flock -u 9 || { rmdir "$retry_dir"; return 4; }
        music_trace pcm-memory-serialized
        public_retry_race_candidate "$retry_dir" "$memory_id" "$memory_duration" "$previous_pcm" || retry_result=$?
        if ! public_lock_refill || ! public_catalog_request_current "$public_request"; then
            public_pcm_remove_path "$retry_dir" || :
            return 9
        fi
        if [ "$retry_result" = 0 ]; then
            race_ready_directory=$retry_dir
            row=$memory_row
            winner="$memory_key$tab$memory_row"
        else
            public_pcm_remove_path "$retry_dir" || :
            case "$retry_result" in 3) return 3;; 5) return 9;; *) return 8;; esac
        fi
    fi
    if [ -z "$race_ready_directory" ]; then
        music_trace catalog-race-exhausted
        [ "$memory_blocked" != 1 ] || return 3
        if [ "$index_result" = 13 ] && [ "$exact_identity" = 0 ] && [ "$exact_empty" = 1 ]; then
            music_trace catalog-asr-ambiguous
            return 16
        fi
        if [ "$index_used" = 1 ] && [ "$exact_identity" = 1 ]; then
            # When an exact track was found, never retry a corrected identity serially.
            case "$outcomes " in
                *' kw=preflight-failed '*|*' kw=stream-failed '*|*' kw=unsupported-format '*) ;;
                *) return 8;;
            esac
        fi
        case "$outcomes " in
            *' kw=preflight-failed '*|*' kw=stream-failed '*|*' kw=unsupported-format '*)
                public_recover_kuwo_pick "$title"
                return "$?";;
            *' alias-kw=preflight-failed '*|*' alias-kw=stream-failed '*|*' alias-kw=unsupported-format '*)
                [ "$index_used" = 0 ] || [ "$exact_empty" = 1 ] || return 5
                if [ -n "$alt_artist" ]; then
                    artist=$alt_artist
                    music_title=$alt_title
                    selection="${artist}的$music_title"
                    public_recover_kuwo_pick "$alt_title"
                    return "$?"
                fi;;
            *' kw=empty '*)
                if [ "$scope" = artist ]; then public_recover_kuwo_pick "$title"; return "$?"; fi;;
        esac
        [ "$result" != 6 ] || return 5
        [ "$final_error" != 6 ] || return 5
        return "$final_error"
    fi
    if public_wait_pending 6 && public_catalog_request_current "$public_request"; then
        key=${winner%%"$tab"*}
        case "$key" in
            alias-*)
                if [ -n "$alt_artist" ]; then
                    music_trace catalog-verified-alias
                else
                    music_trace catalog-literal-title
                fi
                if [ -n "$alternate" ]; then
                    IFS="$tab" read -r _ _ _ music_title artist _ <<EOF
$row
EOF
                    selection="${artist}的$music_title"
                fi;;
        esac
        case "${key#alias-}" in
            bilibili) music_trace catalog-race-bilibili;;
            qs) music_trace catalog-race-qishui;;
            kw) music_trace catalog-race-kuwo;;
            mg) music_trace catalog-race-migu;;
            wy) music_trace catalog-race-netease;;
            tx) music_trace catalog-race-qq;;
            kg) music_trace catalog-race-kugou;;
        esac
        if begin_public_playlist "$row"; then return 0; else result=$?; fi
    else
        result=4
    fi
    [ ! -d "$race_ready_directory" ] || public_pcm_remove_path "$race_ready_directory" || :
    case "$result" in 5) return 9;; 2|4) return 4;; *) return 8;; esac
}

play_from_sources() {
    local rows failure=0 music_settings_snapshot= music_title_split=
    # The complete title has a verified original recording. Search it first
    # and keep the literal artist/title split as an exact-match fallback.
    # Explicit singer and album requests bypass this disambiguation.
    if [ "$scope:$artist:${music_title:-${selection#*的}}:$music_album" = 'song:春天:故事:' ]; then
        music_title_split=$(printf '故事\t春天')
        artist=董文华
        music_title=春天的故事
        selection="${artist}的$music_title"
        request_text="播放$selection"

    fi
    # Keep corrections tied to a verified song-and-performer pair. The
    # catalogue must still verify the canonical credit, title and programme.
    if [ "$scope" = song ]; then
        local spoken_title=${music_title:-${selection#*的}} corrected_artist= corrected_title=
        case "$artist:$spoken_title" in
            警笛:喂养回忆) corrected_artist=井迪;;
            罗伊克:加绒摇) corrected_artist=罗一刻;;
            罗伊克:家人谣|罗一刻:家人谣) corrected_artist=罗一刻; corrected_title=加绒摇;;
            范贵宾:烈火的飞蛾) corrected_title=恋火的飞蛾;;
            李晔:江南雪) corrected_artist=礼越;;
            GHOST王琳凯:浪漫集结体|Ghost王琳凯:浪漫集结体) corrected_artist='Ghost (王琳凯)';;
            GEM邓紫棋:唯一) corrected_artist=G.E.M.邓紫棋;;

            徐嘉良:说好再见却再也不见催泪版) corrected_artist=迟嘉良; corrected_title='说好再见却再也不见 (催泪版)';;
        esac
        case "$artist" in
            尘封|陈峰|宸枫)
                case "$spoken_title" in
                    错过缘分也错过了你错过了缘分错过你|错过缘分错过了你错过了缘分错过你)
                        corrected_artist=宸枫
                        corrected_title='错过缘分也错过了你 (错过了缘分错过你)';;
                esac;;
            罗伊克|罗一刻)
                if bili_parser --verified-luo-title "$spoken_title"; then
                    corrected_artist=罗一刻
                    corrected_title=加绒摇
                fi;;
            张三丰:再唱梅花谣) corrected_artist=江三丰;;
            林俊杰:谚语愁|林俊杰:愿语愁) corrected_title=愿与愁;;
            羊羊羊:烂奇迹不小心惹了上帝|羊羊羊:烂奇迹) corrected_artist=杨羊烊;;
            浮生生:牡丹亭白酒版) corrected_title=牡丹亭白九版;;
            日落烟熏:谁当好情人) corrected_artist=日落烟醺;;
            三月微醺:问漫天的雪) corrected_artist=山月微醺;;
            苏艺馨CHANCE:时过境迁|苏艺馨Chance:时过境迁|苏艺馨:时过境迁) corrected_artist=苏艺馨Chency;;
            翟潇闻:生日诺陪我) corrected_title=剩日落陪我;;
            王赫野:暗示神明) corrected_title=爱是神明;;
            时代少年团严浩翔:冬眠|时代少年团-严浩翔:冬眠) corrected_artist=严浩翔;;
            黄跃成:茉茉|黄跃成:默默) corrected_artist=Nzwin黄跃成; corrected_title=茉茉;;
            赵本山:黄傻子吗|赵本山:慌啥子吗|赵本山:黄啥子嘛|赵本山:黄山子吗|赵本山:黄山子嘛|赵本山:黄山吗) corrected_title=慌啥子嘛;;
        esac
        if [ "$artist" = 赵本山 ] && [ -z "$corrected_title" ] &&
            bili_parser --verified-zhao-title "$spoken_title"; then
            corrected_title=慌啥子嘛
        fi
        if [ -n "$corrected_artist$corrected_title" ]; then
            music_title_split=$(printf '%s\t%s' "${corrected_title:-$spoken_title}" "${corrected_artist:-$artist}")
            music_trace catalog-speech-correction
        fi
    fi
    music_settings_snapshot=$(/usr/lib/lx06/script-settings show "$installed_script" 2>/dev/null) || return 4
    local race_title= race_links
    race_links=$(lx_catalogue_active_links) || race_links=
    [ -n "$race_links" ] || bili_account_ready || return 1
    public_clear_idle_scratch
    public_request_begin || return 4
    music_trace request
    case "$scope:$selection" in
        random:*|chart:*抖音*)
            flock -u 9 || return 4
            lx_source_refresh missing "$race_links" >/dev/null 2>&1 || :
            rows=$(public_network public_hot_catalog) || failure=$?
            public_lock_refill && public_request_current "$public_request" || return 9
            [ "$failure" != 5 ] || return 9
            [ "$failure" = 0 ] && [ -n "$rows" ] || return 1
            begin_public_playlist "$rows"
            return "$?";;
    esac
    case "$scope" in
        song) race_title=${music_title:-${selection#*的}};;
        search|album-song) race_title=${music_title:-$selection};;
        artist) race_title=$artist;;
        album) race_title=$music_album;;
        chart|theme) race_title=$selection;;
    esac
    [ -n "$race_title" ] || return 1
    public_try_catalog_race "$race_title" first_ready "$race_links"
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
    [ "$1" = 哔哩哔哩 ] && [ "$2" -gt 0 ] && [ "$3" -ge "$2" ] &&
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
        shuffle|打乱播放|打乱歌单|切换到随机播放) printf '%s\n' shuffle;;
        cancel|取消单曲循环|关闭单曲循环|退出单曲循环|不要单曲循环) printf '%s\n' cancel;;
        *) return 1;;
    esac
}

# Optional local MCP completion preference. The action sets this only
# after its player or queue change has been confirmed.
public_music_control_reply() {
    local action="$1" message="$2" mode="${3:-}" field= saved configured close=1
    case "$action" in
        next) field=end_dialog_next;;
        previous) field=end_dialog_previous;;
        stop) field=end_dialog_stop; close=1;;
        single) field=end_dialog_single;;
        cancel) field=end_dialog_cancel_single;;
    esac
    printf '{"code":0'
    [ -z "$mode" ] || printf ',"mode":"%s"' "$mode"
    if [ -n "$field" ] && [ "${LX06_MCP_SESSION:-0}" = 1 ]; then
        if saved=$(/usr/lib/lx06/script-settings show "$installed_script" 2>/dev/null) &&
           configured=$(get "$saved" "@.values.$field"); then
            case "$configured" in true) close=1;; false) close=0;; esac
        fi
        printf ',"end_dialog":%s' "$close"
    fi
    printf ',"message":"%s"}\n' "$message"
}

public_set_mode() {
    local target="$1" message
    public_can_set_mode || error '请先播放一首歌，再切换播放方式。'
    public_read_mode
    case "$target" in
        single) [ "$queue_mode" = single ] || queue_resume=$queue_mode; queue_mode=single; message='已开启单曲循环。';;
        ordered) queue_mode=ordered; queue_resume=ordered; message='已切换到顺序播放。';;
        shuffle) queue_mode=shuffle; queue_resume=shuffle; message='已切换到随机播放。';;
        cancel) [ "$queue_mode" != single ] || queue_mode=$queue_resume; message='已取消单曲循环。';;
        *) return 1;;
    esac
    printf '%s %s\n' "$queue_mode" "$queue_resume" >"$state_dir/mode.new" &&
        mv -f "$state_dir/mode.new" "$state_dir/mode" || error '未能保存播放方式。'
    rm -f "$state_dir/queue-race-request"
    music_trace mode-applied
    public_clear_prepared
    public_music_control_reply "$target" "$message" "$queue_mode"
}

public_can_set_mode() {
    local slot
    [ -s "$state_dir/public-queue" ] &&
        { read -r slot <"$state_dir/public-slot"; } 2>/dev/null &&
        public_read_receipt || return 1
    case "$slot" in a|b) ;; *) return 1;; esac
    [ -s "$state_dir/public-$slot.m4a" ] || [ -d "$state_dir/public-$slot.pcm" ]
}

public_next_index() {
    local mode="$1" current="$2" size="$3"
    if [ "$mode" = single ]; then printf '%s\n' "$current"; return; fi
    [ "$size" -gt 1 ] || return 1
    if [ "$mode" = shuffle ]; then
        public_shuffle_retry "$current" "$size" ''
    else
        printf '%s\n' "$((current % size + 1))"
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
                if (i != current && !excluded[i] && (!seen[i] || !unseen)) choices[++n] = i
            if (n) print choices[roll % n + 1]; else exit 1
        }'
}

public_mark_visited() {
    if ! awk -v idx="$2" '$1 == idx { found=1 } END {exit !found}' "$state_dir/visited" 2>/dev/null; then
        printf '%s\n' "$2" >>"$state_dir/visited"
    elif [ "$1" = shuffle ]; then
        printf '%s\n' "$2" >"$state_dir/visited"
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

# Resolve the exact queued recording through the foreground's catalogue race.
# Its ticket is separate, so a foreground request can cancel it immediately.
public_start_queued_race() {
    local row="$1" slot="$2" id= queue_duration= title= credit= quality= links= now ticket result=0
    local queued_scope="$scope" scope=song artist= catalog_request_kind=queue public_request=
    IFS="$tab" read -r id queue_duration _ title credit quality _ <<EOF
$row
EOF
    [ "$quality" = full ] && [ -n "$title" ] && [ -n "$credit" ] && [ "$credit" != - ] || return 1
    case "$queue_duration" in ''|*[!0-9]*|???????*) return 1;; esac
    public_refill_can_commit || return 5
    case "$queued_scope" in album|album-song) scope=album-song;; esac
    artist=$credit
    title=$(public_queued_track_title "$id" "$title" "$artist")
    links=$(lx_catalogue_active_links) || links=
    now=$(uptime_seconds) && IFS= read -r ticket </proc/sys/kernel/random/uuid && [ -n "$ticket" ] || return 4
    (umask 077; printf '%s %s %s %s %s\n' "$ticket" "$$" "$((now+16))" "$refill_receipt" "${refill_skip:-}" \
        >"$state_dir/queue-race-request.new" && mv -f "$state_dir/queue-race-request.new" "$state_dir/queue-race-request") || return 4
    public_request=$ticket
    public_try_catalog_race "$title" first_ready "$links" "$slot" || result=$?
    if { IFS=' ' read -r now _ <"$state_dir/queue-race-request"; } 2>/dev/null && [ "$now" = "$ticket" ]; then
        rm -f "$state_dir/queue-race-request"
    fi
    case "$result" in 9) return 5;; *) return "$result";; esac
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
    while [ "$attempts" -lt "$remaining" ]; do
        next_slot=$candidate_slot
        next_row=$(sed -n "${next_index}p" "$state_dir/public-queue") || return 1
        next_original_row=$next_row
        preferred=
        [ "$next_index" = "$current_index" ] || preferred=192000
        result=0
        if [ -n "$next_row" ]; then
            public_start_queued_race "$next_row" "$candidate_slot" || result=$?
            if [ "$result" = 1 ]; then
                # Preserve a previously verified queue entry if catalogues no
                # longer index it. It still goes through the same preflight.
                music_trace catalog-queue-fallback
                result=0
                public_start "$next_row" "$candidate_slot" "$reuse" || result=$?
            fi
            [ "$result" != 0 ] || return 0
        else
            result=1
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
    local scope="${5:-}" music_album="${9:-}"
    local last_duration="$1" last_pos="$2" last_clock="$3" now manual next_index next_row next_original_row result
    local failures=0 unknown_since= advancing=1 transition key current_player_key position stamp busy ended=0
    local terminal_since= terminal_pos= last_busy=0 stream_failed
    local public_guard_key public_guard_position public_guard_stamp public_automatic public_proven_eof
    local refill_receipt="${4:-}" refill_mode public_receipt skip_id refill_skip light_position same_track
    local build_after build_until build_started=0 next_mode skip_action skip_entry command old_index previous_from_history=0
    local announced_skip=
    local memory_retry_at=0 memory_retry_skip= memory_retry_until=0
    local lamp_state= lamp_update_at=0 next_lamp
    total=$(wc -l <"$state_dir/public-queue") || return 1
    [ "$total" -gt 0 ] && [ "$total" -le 100 ] || return 1
    current=$(sed -n '1p' "$state_dir/public-queue") || return 1
    read -r slot <"$state_dir/public-slot" || return 1
    public_refill_still_owns || { music_trace worker-rejected; return 1; }
    music_trace worker-admitted
    build_after=$((last_clock + 2500))
    build_until=$((last_clock + 40000))
    music_ring_start
    while [ -f "$state_dir/public-slot" ]; do
        sleep 0.5
        flock -n 9 || continue
        public_refill_still_owns || return 0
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
            lamp_state=$next_lamp lamp_update_at=$((now + 900))
        fi
        skip_id= skip_action=
        if [ -e "$state_dir/skip" ] && ! public_read_skip; then rm -f "$state_dir/skip"; fi
        # Give the first audio stream and any reply time to finish opening
        # before starting background search. An explicit skip is urgent.
        if [ "$build_started" = 0 ] && [ "$#" -ge 8 ] && [ -n "$5" ] && [ "$total" = 1 ] &&
           { [ -n "$skip_id" ] || { [ "$now" -ge "$build_after" ] && ! public_dialog_busy 1; }; }; then
            public_build_queue "$refill_receipt" "$current" "$5" "$6" "$7" "${9:-}" 9>&- &
            build_pid=$! build_started=1
        fi
        # Only the first track's bounded catalog builder can expand this
        # receipt's queue; replacing the queue also replaces the receipt.
        if [ "$total" = 1 ] && [ -n "${build_pid:-}" ] && ! kill -0 "$build_pid" 2>/dev/null; then
            total=$(wc -l <"$state_dir/public-queue") || return 1
            [ "$total" -gt 0 ] && [ "$total" -le 100 ] || return 1
            build_pid=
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
        if [ "$total" = 1 ] && [ "$command" != replay ] && { [ "$manual" = 1 ] || [ "$queue_mode" != single ]; } &&
           [ "$now" -lt "$build_until" ] && [ -n "${build_pid:-}" ] && kill -0 "$build_pid" 2>/dev/null; then
            flock -u 9
            continue
        fi
        if [ "$manual" != 1 ] && [ "$queue_mode" != single ] && [ "$total" = 1 ]; then
            if public_finish_eof "$slot"; then music_trace refill-eof-single-track; return 0; fi
            flock -u 9
            sleep 2
            continue
        fi
        if [ "$manual" = 1 ]; then
            if [ "$total" -le 1 ] && [ "$command" != replay ]; then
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
        # Publish the title only after the replacement has output PCM.
        if [ -n "${refill_skip:-}" ] && [ "${skip_action:-}" != replay ]; then
            public_announce_skip "$next_row"
        fi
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
    local slot="$1" submission="$2" first saved_scope= saved_selection= saved_artist= saved_request= saved_album=
    case "$slot" in a|b) ;; *) return 1;; esac
    # Preserve the empty seventh TSV field required by the catalog merger.
    IFS= read -r first <"$state_dir/pending-queue" || return 1
    public_complete_pending "$slot" "$first" "$submission" || return 1
    if [ -f "$state_dir/pending-scope" ]; then
        { IFS= read -r saved_scope; IFS= read -r saved_selection; IFS= read -r saved_artist; IFS= read -r saved_request; IFS= read -r saved_album; } \
            <"$state_dir/pending-scope" || :
    fi
    public_commit_slot "$slot" 1 || return 1
    public_begin_queue "$first" || return 1
    public_note_mixed_queue "$saved_scope" "$first"
    music_trace queue-published
    music_stock_light "$play_position" || :
    flock -u 9
    public_refill "$play_duration" "$play_position" "$public_started_at" "$submission" \
        "$saved_scope" "$saved_selection" "$saved_artist" "$saved_request" "$saved_album"
}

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
    --migrate-lx-source) [ "$#" -eq 1 ] || exit 2; lx_source_migrate_scalar; exit $?;;
    --uninstall) [ "$#" -eq 1 ] || exit 2; uninstall_music_bundle; exit $?;;
    --web-action)
        case "${2:-}" in
            load)
                lx_source_schedule_sync >/dev/null 2>&1 || :
                if ! prepare_music_bundle; then
                    printf '%s\n' '{"message":"音乐脚本组件初始化失败，请重新上传脚本。"}'
                    exit 1
                fi
                music_settings_status;;
            save)
                payload=$(head -c 8193)
                [ "${#payload}" -le 8192 ] || exit 1
                rules=$(get "$payload" '@.values.mcp_channel_words') || rules=
                if ! binary=$(public_pcm_binary) ||
                   ! printf '%s' "$rules" | "$binary" --validate-channels; then
                    printf '%s\n' '{"message":"请检查 MCP 通道词。最多 32 条，以逗号分隔。正则须以 ^ 开头、以 $ 结尾，并标记歌手、歌名或专辑。"}'
                    exit 1
                fi
                for field in next_words previous_words stop_words single_words cancel_single_words; do
                    rules=$(get "$payload" "@.values.$field") || continue
                    if ! printf '%s' "$rules" | "$binary" --validate-switch-rules; then
                        printf '%s\n' '{"message":"请检查音乐控制词。用逗号分隔，正则须以 ^ 开头、以 $ 结尾。"}'
                        exit 1
                    fi
                done
                if rows=$(get "$payload" '@.values.lx_source_urls' 2>/dev/null) &&
                   ! lx_source_config_links "$rows" >/dev/null; then
                    printf '%s\n' '{"message":"最多添加 3 个有效且互不重复的洛雪在线音源地址。"}'
                    exit 1
                fi
                if ! lx_source_schedule_plan "$(get "$payload" '@.values')" >/dev/null; then
                    case "$(get "$payload" '@.values.lx_source_schedule_mode' || :)" in
                        interval) printf '%s\n' '{"message":"请输入 1 至 10080 的整数分钟。留空可暂停自动更新。"}';;
                        *) printf '%s\n' '{"message":"请输入 24 小时制的 HH:MM，多个时刻用英文逗号分隔。留空可暂停自动更新。"}';;
                    esac
                    exit 1
                fi
                saved=$(printf '%s' "$payload" | /usr/lib/lx06/script-settings save "$installed_script") || {
                    result=$?
                    printf '%s\n' "$saved"
                    exit "$result"
                }
                if ! lx_source_schedule_sync; then
                    printf '%s\n' '{"message":"配置已保存，暂时无法同步洛雪定时更新。请重新打开配置或再次保存。"}'
                    exit 1
                fi
                case "$saved" in
                    '{"message":"存在当前脚本未声明的保留字段，请检查配置兼容性；原值已保留。",'*) saved='{"message":"音乐设置已保存。旧版配置项已保留。",'${saved#*,};;
                esac
                lx_source_stamp_event "$saved";;
            bilibili-login)
                if prepare_music_bundle && release=$(music_provider_release); then
                    exec sh "$release/login.sh" "$release/qr-png"
                fi
                printf '%s\n' '{"message":"哔哩哔哩扫码组件初始化失败，请重新上传音乐脚本。"}'
                exit 1;;
            lx-source-test|lx-source-test-single)
                payload=$(head -c 8193)
                [ "${#payload}" -le 8192 ] || exit 1
                lx_source_test "$payload";;
            lx-source-update)
                payload=$(head -c 8193)
                [ "${#payload}" -le 8192 ] || exit 1
                lx_source_update_action "$payload";;



            *) exit 2;;
        esac
        exit $?;;
    --music-mcp)
        [ "$#" -eq 3 ] || exit 2;
        [ "$2" != play ] || lx_source_migrate_scalar || exit 2
        if { [ "$2" = play ] || [ "$2" = mode ]; } && [ -n "$bundled_music_sha" ]; then
            prepare_music_bundle || error '音乐脚本组件初始化失败，请重新上传脚本。'
            public_pcm_binary >/dev/null || error '音乐脚本的播放器组件不可用，请重新上传脚本。'
        fi;;
    --music-race-worker) [ "$#" -eq 8 ] || exit 2;;
    --music-public-refill) case "$#" in 9|10) ;; *) exit 2;; esac;;
    --music-pending-refill) [ "$#" -eq 3 ] || exit 2;;
    --music-memory-retry) [ "$#" -eq 2 ] || exit 2;;
    --music-source-tick) [ "$#" -eq 2 ] || exit 2; lx_source_tick "$2"; exit $?;;
    *)
        lx_source_migrate_scalar || exit 1
        lx_source_schedule_sync || printf '%s\n' '洛雪定时更新暂不可用，可打开音乐配置重试。' >&2
        prepare_music_bundle || exit 1
        printf '%s\n' '请打开本脚本的配置页。小智可在「MCP 扩展」中选择本脚本。'
        exit 0;;
esac
umask 077
mkdir "$state_dir" 2>/dev/null || :
if [ ! -d "$state_dir" ] || [ -L "$state_dir" ] || [ ! -O "$state_dir" ]; then
    printf '%s\n' 'music-worker: invalid state directory' >&2
    exit 2
fi
exec 9>"$state_dir/control.lock"
if [ "$1" = --music-race-worker ]; then
    exec 9>&-
    shift
    trap 'exit 0' TERM INT HUP
    public_race_worker "$@" || :
    exit 0
fi
if [ "$1" = --music-public-refill ]; then
    music_trace worker-entry
    trap 'case $? in 0) music_trace worker-return ;; *) music_trace worker-error ;; esac; music_refill_cleanup' EXIT
    trap 'music_trace worker-signal; exit 0' TERM INT
    shift
    public_refill "$@"
    exit 0
fi
if [ "$1" = --music-pending-refill ]; then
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
        public_can_set_mode && read -r slot <"$state_dir/public-slot" || error '没有正在播放的歌曲。'
        if [ -d "$state_dir/public-$slot.pcm" ]; then
            public_pcm_state "$slot" && [ "$pcm_phase" = live ] || error '当前歌曲没有在播放。'
        else
            info=$(status) && player_fields "$info" && [ "$play_status" = 1 ] || error '当前歌曲没有在播放。'
        fi
        printf '%s\n' '{"code":0,"message":"正在继续播放当前歌曲。"}';;
    next|previous|replay)
        music_trace "$music_entry-next"
        if [ -f "$state_dir/public-slot" ] && [ -s "$state_dir/public-queue" ] &&
           [ ! -e "$state_dir/pending-slot" ] && public_read_receipt && refill_running; then
            read -r skip_request </proc/sys/kernel/random/uuid && skip_now=$(uptime_seconds) || error '无法创建切歌请求。'
            rm -f "$state_dir/play-request" "$state_dir/queue-race-request"
            skip_deadline=$((skip_now + 20))
            if [ "$music_entry" = official ]; then skip_deadline=$((skip_now + 90)); fi
            printf '%s %s %s %s %s\n' "$public_receipt" "$skip_request" "$skip_deadline" "$2" "$music_entry" >"$state_dir/skip.new" &&
                mv -f "$state_dir/skip.new" "$state_dir/skip" || error '无法通知播放器切歌。'
            music_trace skip
            if [ "$music_entry" = official ]; then
                # The refill worker owns playback and its matching title.
                # Release Keeper so another voice command can arrive at once.
                printf '%s\n' '{"code":0,"message":"已受理切歌。"}'
                exit 0
            fi
            skip_result=0
            public_wait_skip_result "$skip_request" "$skip_deadline" || skip_result=$?
            case "$skip_result" in
                1) error '音箱没有切换到目标曲目，请重试。';;
                2) error '未能确认新歌起播，请重试。';;
            esac
            case "$2" in
                next) message='已播放下一首。';;
                previous) message='已播放上一首。';;
                replay) message='已重新播放当前曲目。';;
            esac
            public_music_control_reply "$2" "$message"
        else
            error '没有正在播放的歌单。'
        fi;;
    stop)
        public_request_begin || error '无法创建停止请求。'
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
        public_music_control_reply stop '音乐已停止。';;
    mode|play)
        music_trace "$music_entry-play"
        [ -n "$3" ] && [ "${#3}" -le 256 ] || exit 2
        text=$(printf '%s' "$3" | sed -e 's/^[[:space:]]*//' -e 's/[[:space:]]*$//' -e 's/[.!?]$//' -e 's/。$//' -e 's/！$//' -e 's/？$//')
        case "$text" in
            随机播放|随机播放歌曲|随机歌曲|播放音乐|随机听歌|随机|random|shuffle|play_random)
                text='随机播放歌曲';;
        esac
        if mode=$(public_mode_word "$text"); then
            if [ "$mode" != shuffle ] || public_can_set_mode; then public_set_mode "$mode"; exit $?; fi
            text='随机播放歌曲'
            printf '%s\n' 'shuffle shuffle' >"$state_dir/mode.new" &&
                mv -f "$state_dir/mode.new" "$state_dir/mode" || error '未能保存播放方式。'
        elif [ "$2" = mode ] && [ "$text" != 随机播放歌曲 ]; then
            error '不支持的播放方式。'
        fi
        [ -n "$text" ] && music_scope "$text" || error '请说出要播放的歌曲或歌手。'
        if [ "$scope" = missing-title ]; then
            message="想听${artist}的哪首歌？"
            if [ "$music_entry" = official ] && public_request_begin; then
                flock -u 9
                public_music_clarify "$message" || :
            fi
            error "$message"
        fi
        if [ "${LX06_MCP_SESSION:-0}" = 1 ]; then
            /bin/wakeup.sh --lx06-music-arm >/dev/null 2>&1 || :
        fi
        trap 'public_drop_stage' EXIT
        trap 'exit 0' TERM INT
        if play_from_sources; then exit 0
        else
            failure=$?
            case "$scope:$failure" in
                song:[18]|search:[18]|album:[18]|album-song:[18]) public_missing_title "$failure";;
            esac
            case "$failure" in
                4) error '播放器暂未确认起播，请稍后查看播放状态。';;
                3) error '音箱当前可用内存不足，请稍后重试。';;
                7) error '请先在音乐设置中添加洛雪音源。';;
                13|14|16)
                    case "$failure" in
                        13) message='找到多首同名歌曲，请加上歌手名。';;
                        14) message='请加上歌手名，我再帮你确认这首歌。';;
                        16) message='有多首发音相近的歌，请再说一次歌名或歌手。';;
                    esac
                    flock -u 9
                    if [ "$music_entry" = official ] && public_request_current "$public_request"; then
                        public_music_clarify "$message" || :
                    fi
                    error "$message";;
                8) error '找到了相关曲目，但暂时无法取得可播放的整曲。' '这首歌暂时播不了。';;
                9) LX06_MCP_MUSIC_VOICE=0 error '本次点歌已取消或有更新的播放请求。';;
                5)
                    if [ "${LX06_MCP_MUSIC_VOICE:-0}" = 1 ]; then
                        error '音源暂时没有响应，请稍后重试。'
                    fi
                    message='这次没有找到能播放的完整版。'
                    flock -u 9
                    if [ "$music_entry" = official ] && public_request_current "$public_request"; then
                        public_music_clarify "$message" || :
                    fi
                    error "$message";;
                6) error '只找到试听版本，未播放。';;
                1) error '没找到对应的音乐。';;
                *) error '没有找到可播放的完整版。';;
            esac
        fi;;
    *) exit 2;;
esac
