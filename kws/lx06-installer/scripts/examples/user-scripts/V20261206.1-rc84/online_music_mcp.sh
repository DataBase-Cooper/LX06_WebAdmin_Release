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
bundled_music_sha=4c71d169fb2a1033c0836133025ad05d3cf31098292933e9b297a9d4f9202746
bundled_music_pcm=1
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

# LX06-MUSIC-PAYLOAD-BEGIN
# data H4sIAAAAAAAC/+S9e1xTVxb4u09OEhIegoqKgBoe2gioUVBjdWoM4ZSAFZ8trXYEQRuUKkVsI9oS
# data H3Vo67QqTgeJbWnVDgoKVNtK1UqntuO02kmq7eBroFNrCEEICOQoj9y1T5Ztym/u/e/efy5+dr57
# data n73Pfq2111775KRdlZObswrCpKzMgszcDc+R/xf+VPA3U6USqBrM6QnxCaqEh9c816dOVc2YRhQq
# data 8v/B36aNBZn50Dz5/+dfUdJ8jmGYX9MsURKaOv4oIQnArX8XESImkgSiIL6QN4aE0/y83McZ8jDI
# data oBwNYgxS4rn3YdAwnvAwn4VQyvwWRhNPoHkMBu8//2RGCBIhxQj5O50MBJEQ9lsIyfhULLRL86HH
# data ZHc/A0EkhIeVSr36WMD8FqKJJ4i9ghHG9TDsh/R+r7xFvxRk/6+5pPUHQVgM+d792xpIhPBwfJTB
# data OA+PL1hGfnp27Aejrf/sf5uflDG/ZGHgkOVtQ6bAspySmz0pN2f9JuOkzPznDWsmb9wwOZ7gfc9A
# data EGGbrxHFVKLTFtNrz0JYSQtVJzRrk35oPfPzvq2fX38q7NoL6eEvLp2z/+n2v27+X33XxDyUv++v
# data muD5DBFk9PBvGISz5Pfp8ezv01LR79OjBqVvDaqvzisdCeGtQfWbvepXQIgYVN/0Qem9g+p/alA+
# data M6j+7waVf3tQvnpQumdQ+fWD0s8NKt89KH11UPrxQf2bPyj/xqD0ikHl/Qa1v2ZQumnw/YPy47zS
# data QyEkD8rfNigtG1Rf2qD81kH5mwb1Vzso/9VB+bcH1Td3UNo8qPyRQfknRL/Xl7JB+csGpbcO6s/Y
# data QfnsoPTBQeVfG5R/blD/9gzKzyS/n++Lg/JHDKr/y0Hp+EHl+wellYPK/2tQfz4elL9kULppUPlD
# data g/KLB6X1g9p/flD+j4Pyfxk0/r5B5aMGpY8OXi+D0oGD0u2D+j9ysLwHpd8blC4YVJ9okH37dJA9
# data Gj4oP2zQ/csHpfsHpbcNSmdDfbf/5iOkg2Bn1EI65AsW0yHkpUH5WYPS+t+VH02WDUpvGFSerFmT
# data u2mjgWwsyM/K20xWG1dn5QqfL9JL67OezyN5OXmrycqVORs3ZM2atXLjxqzM9WvI+sz1Gzbmrl4N
# data 2ZsKNpI1G/LXkU3rYcdaRy9kGcCvyly1Ib8AasnOWU9WrjbmFJDnVz+fZcinFeetgvLrcnJzaWJj
# data 3nqKgg3ZHuSSNc+thkohkbt6PcnLzyqAcjnPrX4+r2DzxtVCPRT01oJ86Nrq/Pz1G1bmbgA/NmfD
# data eqEZ6Hf2prxpJG+D0Eb2hk0FnsrXrcwXCsBg12Tlbti42nN5k9CTrMyNq+mtUHvecznZUHVWwea8
# data 1StX0cppNdCSZ16w4MqVa4zgRBaQNS/l5xSsJmvyV2dmk/zV6zOfX027nJkl9AiGs3oT1AcNZq1b
# data CamCHMjPLNiQQ17KzCnIyxFGTudmTV5+zvqCNWRN9oY8GPsLG+kcPuwGTM2Gl1bnC52Ba8bMlWty
# data 1mfm5hRCw1nrYZJgYM9veBFqzspavVGYQE8nwaHIWkmd3YKVz2eCONbAODbASNZja1mb8nNXrs7c
# data uHnlahAviFu4AIPB2HO5G1Zl5q7Myl2duX5TnldxGErO+jUbPFee35RbkLOSplcK0+B1MX817ddK
# data Q+b67NzVvy8NeuGVzszO/h+l8lbng4Y9DyN57vkN63EkK71LgMQ25BX8rre/VS10dXBL/+dgvOsQ
# data Ljwskp+ZA3pCJ5H6YTOEGBSiiQRQ7Ww4PkHXVm3c6OmZdxx66UmtXp8txJEA8vh8vTZx5bTJM3+N
# data Tf0tChXrlz6xEjRu9XM5GwtW5y99IjF3w/rVSzNXwdwIef8zB/9Ewj9G8Igfxh7GH/5jf8377XPw
# data P+Z3+cz/yPX+J/5/rMv7+u/7wwz6x5JY1uNP079ROTkB1HPeitf+uvdtKfVOd2E6WMgXkb1oi6nf
# data PYruVcjdyD3I/chS5EFkOfIwsgJZhaxBnkKeRp5F1iMvIC8iLyEtyKvIBuRNZBPyNrIZ2Yp0IruQ
# data PLIPSTo8FCNlSH9kEDIYGYIMRyqQ0UglMg6pQiYg1cg5SA1Sh0xGzkcuRC5FpiNXIDOQ2UgDMg9Z
# data gDQityJNyJ3IYuRu5B7kfmQp8iCyHHkYWYGsQtYgTyFPI88i65EXkBeRl5AW5FVkA/Imsgl5G9mM
# data bEU6kV1IHtmHJJ0od6QM6Y8MQgYjQ5DhSAUyGqlExiFVyASkGjkHqUHqkMnI+ciFyKXIdOQKZAYy
# data G2lA5iLzkAVII3Ir0oTciSxG7kbuQe5HliIPIsuRh5EVyCpkDfIU8jTyLLIeeQF5EXkJaUFeRTYg
# data byKbkLeRzchWpBPZheSRfUhyD+WPlCH9kUHIYGQIMhypQEYjlcg4ZAJSjZyD1CB1yGTkfORC5FJk
# data OnIFMgOZjTQgc5F5yAKkEbkVaULuRBYjdyP3IPcjS5EHkeXIw8gKZBWyBnkKeRp5FlmPvIC8iLyE
# data tCCvIhuQN5FNyNvIZmQr0onsQvLIPiTpQrkjZUh/ZBAyGBmCDEcqkNFIJTIOqUImINXIOUgNUodM
# data Rs5HLkQuRaYjVyAzkNlIAzIXmYcsQBqRW5Em5E5kMXI3cg9yP7IUeRBZjjyMrEBWIWuQp5CnkWeR
# data 9cgLyIvIS0gL8iqyAXkT2YS8jWxGtiKdyC4kj+xDkm6UP1KG9EcGIYORIchwpAIZjVQi45AqZAJS
# data jZyD1CB1yGTkfORC5FJkOnIFMgOZjTQgc5F5yAKkEbkVaULuRBYjdyP3IPcjS5EHkeXIw8gKZBWy
# data BnkKeRp5FlmPvIC8iLyEtCCvIhuQN5FNyNvIZmQr0onsQvLIPiTpQfkjZUh/ZBAyGBmCDEcqkNFI
# data JTIOqUImINXIOUgNUodMRs5HLkQuRaYjVyAzkNlIAzIXmYcsQBqRW5Em5E5kMXI3cg9yP7IUeRBZ
# data jjyMrEBWIWuQp5CnkWeR9cgLyIvIS0gL8iqyAXkT2YS8jWxGtiKdyC4kj+xDEhfKHylD+iODkMHI
# data EGQ4UoGMRiqRcUgVMgGpRs5BapA6ZDJyPnIhcikyHbkCmYHMRhqQucg8ZAHSiNyKNCF3IouRu5F7
# data kPuRpciDyHLkYWQFsgpZgzyFPI08i6xHXkBeRF5CWpBXkQ3Im8gm5G1kM7IV6UR2IXlkH5LwKH+k
# data DOmPDEIGI0OQ4UgFMhqpRMYhVcgEpBo5B6lB6pDJyPnIhcilyHTkCmQGMhtpQOYi85AFSCNyK9KE
# data 3IksRu5G7kHuR5YiDyLLkYeRFcgqZA3yFPI08iyyHnkBeRF5CWlBXkU2IG8im5C3kc3IVqQT2YXk
# data kX1Ich/lj5Qh/ZFByGBkCDIcqUBGI5XIOKQKmYBUI+cgNUgdMhk5H7kQuRSZjlyBzEBmIw3IXGQe
# data sgBpRG5FmpA7kcXI3cg9yP3IUuRBZDnyMLICWYWsQZ5CnkaeRdYjLyAvIi8hLciryAbkTWQT8jay
# data GdmKdCK7kDyyD0keoPyRMqQ/MggZjAxBhiMVyGikEhmHVCETkGrkHKQGqUMmI+cjFyKXItORK5AZ
# data yGykAZmLzEMWII3IrUgTcieyGLkbuQe5H1mKPIgsRx5GViCrkDXIU8jTyLPIeuQF5EXkJaQFeRXZ
# data gLyJbELeRjYjW5FOZBeSR/YhSS/KHylD+iODkMHIEGQ4UoGMRiqRcUgVMgGpRs5BapA6ZDJyPnIh
# data cikyHbkCmYHMRhqQucg8ZAHSiNyKNCF3IouRu5F7kPuRpciDyHLkYWQFsgpZgzyFPI08i6xHXkBe
# data RF5CWpBXkQ3Im8gm5G1kM7IV6UR2IXlkH5L0ofyRMqQ/MggZjAxBhiMVyGikEhmHVCETkGrkHKQG
# data qUMmI+cjFyKXItORK5AZyGykAZmLzEMWII3IrUgTcieyGLkbuQe5H1mKPIgsRx5GViCrkDXIU8jT
# data yLPIeuQF5EXkJaQFeRXZgLyJbELeRjYjW5FOZBeSR/YhST/KHylD+iODkMHIEGQ4UoGMRiqRcUgV
# data MgGpRs5BapA6ZDJyPnIhcikyHbkCmYHMRhqQucg8ZAHSiNyKNCF3IouRvBvnhbCeeUH6I4OQwcgQ
# data ZDhSgYxGKpFxSBUyAalGzkFqkDpkMnI+sgn6N0IOcqf0A7lTRoDcKSeD3CnVIHfKZJA35VLQ3wER
# data GcmC/lKKQX8pJaC/lFLQX0of0F9KGegvJbRzitIX9JfSH/SXMgD0l3II6C9lIOgvZRDoL+VQ0F/K
# data YaC/lMNBfymDQX8pR8A4KEfCOChhYM2UITAOytEwDspQGAdlGMiFMhzGQzkGJgLGNXIsyIlyHMiJ
# data UgFyoowEOVFGgZwoo0FOlONBTpQTQE6Uj4CcKJUgJ8qJICfKGJATZSzIiTIO5EQ5CeRECfOsoZwC
# data cqJUgZwop4KcKKeB/lLGg/5SJoD+Uk4H/aWcAfpLORP0l3IW6C/lo6C/lLNBfynngP5S/gH0l/Ix
# data 0F/KuaC/lBrQX8p5oL+UWrBflIlgvyh1YL8ok0D+lBzIn/JxkD+lHuRPmQLyp0wF+VPOB/lTPgHy
# data p1wA8qdMA/lTLgT5Uy4C+VMuBvlTLgH5Uy4D+VM+CfKnfArkT5kO8qd8GuSlmWQfLyYOmelcs7hp
# data 0i/ipvd+GdL0VpPM+fkvqqsiQr5+67+Tvtn9X1XX2V8expVecYVXPMQrHgRx4+P9todpsVde373f
# data 4l1e8Vav+G2v+E2v+FWv+CWv+AWv+Fmv+CmveJVX/LBX/KBXfL9XfLdXfOe934/H6JWX5xU3eMUz
# data vOLpXvGFXvFkr7jGK672iqu84kqvuMIrHuIVD/KKy7zixCvOd/4Wd3rFm73iTV7xBq+4xSt+0Ste
# data 7xU/7RWv8YpXeMXLveKlXvE9XvFir7jJK270iud5xQ1e8YzO38ts6aB0sldZjVdc7RVXecWVXnGF
# data VzzEKx7kFZd5xYlXnO/wmnuveLNXvMkr3uAVt3jFL3rF673ip73iNV7xCq94uVe8FOKT7M40sbKR
# data nz/9ePfNZ8XctpotugBOUqJx/mBaYGjk1SNU3Gad2xXSVl73g13EEOcct6yOifZpsthFwxr5cIkR
# data cie0XQhUcAFQA1Nzrtn5ViMvw/v67hKlxpm8He7dNNtIYn+yqDm3q62tXHmzQQmxFoj9u6GRv6lT
# data c1t1EXBldztRfmeN4GjurnYxR5T/sMYaU2sb+bPRsdz7EQE9uZpCHfkr1N3WyFdlpzmJL+lwq69w
# data r0Ad0u7HXiTOejeUSpTskZbEGn/kxXsctVMNtL5Td+tr9ZyaY5wv957ueC+Q5WKvxRhJzKMWolRb
# data phqYKGmkkiPOlgGiVFlInNaawMU1ee7I7mWhL9us9L6EaxONErPP3nt1yVD6NbelzucAE6XmyEQ9
# data 53/eP1IeedNGIqWleu6y3Wea22WEWZjblV090SgrG1rrYyaxF60k5pbVr4Px03TOGy6bYU46av2s
# data gwSOspK4uV1p1d3JV+0kwqhbaGMir9umGhQGt+vJu8q6DIMe+jK2lyibrGlOxveWLSB6no1VBlhb
# data 9AYDnXEttLXcWmEgzi3umgemrmz5VJtIOdL6M+ZPu0vndG7XI9WNeCXmrvoME/Gr9NLEzgmf+StH
# data WgJBcud2LjD8qPfIcuTdirrDHeBsRGi12nnK3+SdJnIuOfsd1iaC9h0WUXTPnW/wvgetQXVMpCji
# data F9s/8IqzlSjvWqEuJkWbMo+JaLB9IdzdYVtvqMcy/2ltrvs8lYmQlIEsdWeTr6QbdRUpYTAPL949
# data aojkRM73eEYptSpArq/cTQxfoV0x7+wdkTL4PBMdEP3pnVqs57NWqoFtpuOCBnx0t1w5t+e9E/er
# data oFYt1TKR8xeezsdfTlyzbTAc1quFu8pbpVz6mQoD4+zvJ2//YBdH2Q2sU+YOaco1HNQrhDJvtpbW
# data lmG8WGjlzya6RmjpqhzR+Mt2kiRxrh0Qc3l3frvOjO+0vYmt5Laq65goKMfSPFrmjq0Y8/4INRZ1
# data La/+wc7u2qnXCNeWtqprt2N8gZCfWh0Pq2pu1+PVKo7Kno5uXvWGHLrK5gipR6thpPoKQW9C+ulI
# data FSfoSoy35KVu0eWl3D+uBC0lMwp1szlNZ+pQt2vh3dyUXP3mykLd5n3rUjbrTH8J4Qp1hftyUsj4
# data 7X8p1G3ZZ0gp1G3d9xx8Xra/MuzlfeKI1RDfti+FY53SvgptkYs/Ppubxs3jyF+ybCuhnW9sK3Gm
# data Oh1U/4q62k5wD6XLPS1IVyVId1cru1/0dmUOU7Iuh5TA6KOOGiTOxx8wSpn1Hf7yH2JrVbDmTvaL
# data x4aApHc6GfEXv6SgrC841HXJ+ijOP3Kzjq4Aaf/Ld5Iw7xOHqS4R8uSQ57TNw6tVDiq3nSY7rH3/
# data yNu2OXi93KGqo3pXYYiAeYvh796ZiTn7HKDNERWGNXfi8crrQh3d20jEPRt9L26yRUSWvkrIv7YR
# data Mgk4HMKRIvAlvxCRjSZCftxByD8hPAvXK4DbIRRBeBXCOgibIGQz4JO/KCE6iEdDGAFhDAQGQvd2
# data Qr7aAj4msBbqKwGWQngXQvnLhLwBXA/5oyGvGOKjXiLkHaDvJglZBHwaQjqElRBykEsg0LxGXoOW
# data e6wwqo+2SeICutU5R3vmx4O9EYGOStN63C/IzsflBB0PzTjSESQKOU+iWafGTXWrs4rq4YCjpluz
# data YW6Po6pPmMWpnIIjj9C5u19Zyj3GyUqijDfqaJ2hhs+05Na4jEb+UgJYcpmkbHPVFp20ZAzXyNcn
# data /Jj+aNORDn+RKEIBmhUILfzbWn/bN4Ku+e8dEo7USvOkU+Z2fVql5QhcZWayToWbateJKln3J0Yy
# data 6ZIlN/yi7XTHwsC5XYerPHd+4qA9faeKRMVwbB4D1yTdn2xinaxw594qWQcjm2ZI6yIv0NKWFqL8
# data D1h9AjXsqFKBhl5t2S5o8NaqRl6RkNb1ST7sg+J53BbdUk7YDVsDKqXvyktgF0zYovMtucUrash4
# data 0sRMl5vDDD4l72jV15/mVJxf9ydbGGcVrMkOC5NQnqSySLs/edFmk5ppnSpO1Os31W8v4zT3+x2g
# data 9hLugP2Ccf7QL9FdSXLcEHcw4p+t7KSfbvoKd0zlfDsYiajXV+V27W8pT5IL9QVNkliOcWdtZHwl
# data 97NtGXe0e3rW0R6Zit5BIqhswwwsjNjtMjjgery8ZHrdD6mSsivpITBWrmXRL/TqWOPIMz7m97Tj
# data biVwcOeWoz3J8YFN0J7vU0nEmb/Nr0Rm9i316/WdyjgT+/3MROm0MDNOaKXXpWW3+PByv15ppO8+
# data h+1qHd2vb/EhNUs5qGOGbxPMCbVgVo6PLmcSaI10XpYldd6MrhtSeUQ77+b4ll8KjqSKe8XzjqTo
# data g0S9MnVaS4hC6nxvIIo7oJ3+/c+hUNO0owuYP8hLF/NR5XRkr+hgHrqOOHx9pQ6x39MgR9+WsRUk
# data gtonmi/u/uSFdG4qLdXpdjXYd9qe5sZWMM5HQBpnrX/V+3WcJXQVHLQTZa31pC2RF6cyCZ/a/hnK
# data zL5g24Mrf7ddBeNh5Pf3UN1losc3vY67oMkOey+f1pIeQjVnmIVEiuPu7/OxbtLfP9YMO8lRwRLn
# data VsF98ibbK0J9P9vEcUVdq6q+4HTcZf72jg2CfTSmLebZ8iKdIUXNXefhYOzqsSeOlXInu8nc812P
# data VsI1AjbITjUyvvIHXlZO4ojzHdN9s7SkDMrT3WFq5UKYgYQWCSeFHSGmMlu/0LMzt7yqLeqKFHIv
# data tKxMhbU6XwJ6rI4P/HZ3cyBZkTqVy4D0uAyp89Pep9OKdAMb/s3vVI1NlCYWdUkr/82bVIkpT4/d
# data q53b4z62PEzTc2EYiT19frm2RDvX1XOMjfLp1ixP7Dzo69Ndr7nBH1RY+KqFiZ1B5JjWpztIW3We
# data jGfGf8+fVZBeydYVvG/9/qTT50XjkxKNoxfyvopjJ+tg9mSWOclDhZXV2UyU7p5vjp24Iz2wV/vo
# data TUm3dlkKFz39IvcHnYb33aM00rWrqjvdwQaOsEi6TcuY6V02peCFMTPcrrV2HzPN87HIyjy5TAxj
# data ieT+a2NmH7eSyXO7Dh4z3ckxOAxUamJLTA7Zp+IWc8xtLXcfdCA6g0kouUMmF3WtP+Eb7Xa9+tnK
# data e+vnBKwZTTTaQOGd6MeAr4Pd1+xmBRu+dx4hO99gSQEEA6T7XmNJlZGQ3FfA7kKYCKF1g4T8Ea5V
# data /ENEMgIl5Efg+BcJCQAN2VgpBX/wZKUPfP69UgL6sbhyAurYgmaqQ1OOR2Gaa6Y6oK2cnENt8By7
# data P6RmV47RiyI92tpp9+y8UytH62vCBfnbfSE9kWqNSQP3RNqpxxBR2WagNYQLqdDKIWkarkg3C658
# data LmjZ0MpZHM0/LaR8K9/nYA3I7u//8A453wz7zj0Is6D//wK+tJkQ0HE/CENEZ9dy4lPMqUY+pFxy
# data qEwH11jZKXHyM4IGVzS7XR/aT30pIrkwT8Gq934JVrz3C6t6q0mkKLERsvjnse4pzLI+d8tBKJNB
# data fxea7JPqk2LUbdEV6nZoWYsk9Uo6WxvyeN7j5LzvLpbIIBRC2XQoK0uWpxp18pQturDQQt21QMZx
# data iNEH/f6epldZchPCfLgnj97zsW+qbwqtPcy4rk4OJaNqZeDLhBgGXG+3u13n3dJUJnKLLjRPdu4Y
# data 3BcO9y2F+3ZdEJHXIX3BRs4zUD59Rd7j03IlZGeN6mO2ij2+E1ZWYErQ/EKdqLt+3lbdGwYmFiww
# data Kc4YdT4kYkkm08tGLskIiRT1srrAy7KEwAt/aWbJTgjnmlUacQ3tq8xfQkQQWCPrdIqaYkZbtUaR
# data s54xTQy2bjMyznpiUgZaQ9h9jKhr6yrGOZcxfRSUKEss7z6YeLL7cJryPFFAPRAe79Qlqj4u1YZb
# data knu+X5Xck7Nxj1Z2PoQbPp9EzetZF7FVd0A7tGFez9rIEu2ohiHg503jhyu2a4da/T1xojoHd+Xd
# data sX0TyjoWixL4YQtf1SacXxI+lPvJluZ0q9pgHt7+AeYFwuFyQkSeWcug40jfyRLVx+KDcXWiGMZa
# data z7cOJQrVOQvfuohMun/riNZlZWJk5+vtm6d22viPpZz/E4EciX5ZNxE0dMB1qS25LseghtjFNkWd
# data NNmoIw5xEH+OSQiaLo5rtRIFD22/flJE8iFMsvNpwdw2rpgrgzuq2qVcuTb+SoZyagMbIXUaewO4
# data zDMayClvr9E+Yp3CyR0S0MsF7h2cTIjp3WLuDNiF0Zb62h1JAZZ08DfcrpXup5J2cIE3iTLgBvUX
# data nnKnJ8ms7PQT2v80kClXYZ4Zxblm/i2i6LXRHoi56LRGfr9JAh7Onj1FOvgs53X3YTVM8Hugm2Ac
# data WTc5j5YPjpzF0fpGNsvqghM6bZLIeUJ6CKQlCS2Q1gtpaXNQnYRnznTZ2MhFcGXANdBuqA3Us5HU
# data 3x5w9bSragN+TTnbZXVswre2cZPZa0WTQ87DneuYhC9t4oOEvL6OkDcxaCGoIYz7mHRmDmc4UQnp
# data fGo4U0I6PmEJfI5gLXzQFAnM+IBL2UaUnnFKap7lxb3NawnJA1n5zCfjt+o0CUt5cRiV1s27IXXM
# data 9KGTeqx55xhFn62pVkTUH0ug3FbdTqGUvI5RqM8poezXcIrsthCFC+T3GZSb+XEAXP3sLokSc0yJ
# data plYpSF+sZ44pdHRcfW1MKVujOvchtC080+DeX8Aaj3eTZ1/RvVVDYonzsOkdPS1papcIs1TV9qpW
# data 4zxgkk4inW+bfCOp/zjgOti2N6W8e+2SbVzI7BIt6XzNtDd1yPEjHWIZ+IOLmQgNdy89DNZ/QpuU
# data q+kmK42W2JDX4ERGojfrWF48f8BluOsDVjbXEsPt1Ivz6FktyS7VaXn/J5L4IMj/sI1RPmtdxvvP
# data +S72aatPh9j3mEPG9oR+0k02LLJWckaorRzuSuVlTzwDPRK3FaRKYQ9mSzaCLRELn5ISMvkPgk+q
# data tpC4GZZlfEjuu2eW8cFxmk73xjLtJKg/KO4jqFF5Ja1FPvwjh3zc7vNXQs2hJ7sfpI1tyAJ9WCjo
# data wy7h+cwB07nC3sJZW4xbklpYkW+iKHGk1O/qu6ym88eNXEvSk9JEruWLkb4z3tVqOneYSHRhE3sg
# data IJLKNKHtdN1CvbQjgNDavm9boA9QbdapIG68+9ADStE/wxEFzX/3rpR73yY+MES4dyTojdN6pGM0
# data KznAlBzpCBHBaYKVdgyBI82RjmB2wBXUVt7B+t/sIGKdw1983bYgqb7B1yFlQ3mpwh3zjvGre9t8
# data PrU+A5ZvgHkw8SPrRLl8YrWVnXLccs0oKXlNzk78oOMBE3xeoRiqoE8a2APEoSXiSLEqBHojg7GX
# data Wm7ZxcPFkWxHNIGVA2fqtyx+jj/5BCV/dU8jqcuROh/jlTqp7jT4Feet9BkXeTZQeMY1MjXNycoa
# data +aU1MEubqXyGp/bqqISOg87KtgWAEzCa+eN5EVn7guc8Nwx0051DiLwAzm/AGxBuQ6iGMBUCeBtk
# data 5kZCnjMQMqMU7jEQwWaN4qRcsZb9Pt7IqBSxvMWfe1M75crhMGr3Uu7u1EqskRzdkWF+WzUnR4J+
# data sB23JWz321uOCjvz07CyaNkZrRl1y3hl+UKIT8b7Fgn3bW/NqKUjtH8vm/5s0s9gNyVNQ3nmD4rY
# data i5ZvbGi/zueeoDbUlSblRnClnD9HJuZZSEy+5VHQJirdv989XacWPNkB1x2HD2eq3akdco3htJwz
# data fCDc7TrgVtfGc6HcIa32+2FGJl4Rw1ve505p2WvBQlu8JWY+9RWOOqS+W3Xi7rcLqE1g9sqghz+2
# data irjtSdIrRx3EhzlAR6NsVdbS89CZDllgizUNWvF4JWvASpfWOcLHcMN5JlYR88CijAmwBEMflULP
# data 1t+tqBumZ6dv1kmazluZ6CFNgXoGUtSivO5gOFWtVnj2qHV7njDAyVOQdzB4gOT8C88R0rMJfLXj
# data IvKvNYSsAf/mz1sJ4T/24UZy4VwAN7W21FDfTVQSZ4S7Rut7Jcsg7ZV0MhG0z9LWQwZWdyiDP0fA
# data /lE75QN3vFoz4FrTyo4Tcwdj2Wsw90J7rwvPgQZcGoeUU9f9CVOPQoooUyyNfNAH98JJyQPd59pf
# data LPT0MZv7gvNVvKtd3vCCtZHna+m1l1PiuF5dWlfhSxycNv+7pVCXDLPE7JM6Gf4Sl5fKlL3GnU0y
# data ObebjmhFFjIRxjvhb73sKOpFn+4QB6a1/NvnFyspXR024Apu/TI8Vlcee6LhMzhVaMOjTE3h5EAZ
# data L1IdyhtwrXAwig9sY+Pea2jkd25j5zw2WszxOln3h5uf5hOCqI71tCyskzkuyBr4he/TJ52vW54C
# data TSUl79rg1BfnsG63jTa+36ESXf1IHhfQwMSnt4iYuV3Gak9fJHD6zq8mvfKJf7Z1hopiQm92hbH0
# data 5O486F7UImOKurKqdamnwU4yJYlQr0j4ZEu4pNXXGDM9ZbHd3235Q1P7xP+CvTgb02gtM4o68ph/
# data fiSfeK1hz6Ns/Nc2rnamnk3YrBtS/JoxmmdzxTwTfrpDFMhaq7SMlVH6WkQOE2ETLPzBobJiKOH/
# data mpGWWc4rg4YY6ekhs1pWzCbQHDLBk/eUTd7ByOs6fAN9LctBm9lI6mF800KUnVZZBys7YRMd8Fyr
# data b6E7HoupzyDVJmitRpD7R5C+Y3HeoStdycXBlQ9apoE+Xr506dIjoIcKCAyEP1aJyGIItytFxJ0N
# data +zCQWU2E+BcQ9H+ie3MAJ+a+r1nPTQU9PztAlCHnE7iJJ5RC+hSk/c9P5KYKu2R4C1hxp0a+uCbv
# data XB7s1f5wH9jlltO16zlP+YMDQXVEQfMnHldwE+FKyQAdyUTBsvTZPfe3gRVpteV9PJIrrpEI1iwW
# data rZkf92dt6PdgbSZRe/BMmChm+K3hvChO5GwUPRETYIVVLMSfjPGxlo0dzv0F7h3GM2MUE3nLCsGv
# data uNgiAk9ObJ3KKYUel9aOjRveMJF7nosUrgxpEXco2HU6mk8iWV4RR22RrIZ6Ib02orhvo1ZNzM1Y
# data EMjt4V6h5xK5tLvlxSd5cSW1laUtizgJJxLmY6Ej5KRHoj6BbdbYJ+i14hb6TONlndhB/CTd/KZl
# data vHj2+xwpCYG8whZmDzmQDLEVdilXX0efb3wG2tBqndY0XjfZGMcx0xWTH1hG/+qhjXVQD81q2zpZ
# data dj6Ou2x7VJAEnNX6GLPUwcrz6rR4Jd1NlBbLo9zTXDL9JqWPKP9pkTZpMa2HXLuFUXis1+SjItJT
# data ISKLVnn2FAkXvaCY2wujBUvaIu3mC6eESLulLz7Di88ooQbwO+C0aDqZDrGQFi1Hx+b5TmaMO+QM
# data tbXpEB/l5msrIcbA/LPf+6FEI7n3tcO/f2jTl4ZmjZ0S69cQydFZSLYzChIl58UquqfM4ZpsHyVd
# data sHr8PE2FSPDdJNxY7q0aur8Q559MJIY4d5rYaaM4kPpsRSzY89h8ywKYL49F3AUr40VL6q/2/ZUW
# data TZ1e74l/0BwEe1Dx+a/Cp3BHoIezjTDb0Cdt6vNcBUflvEV32OHjG/jtq3AmS4ex0/GW2yWw1yy8
# data IoJ5oFa7C87VeqtxtI8wytk4ykkp47mz2kTP3jX7xkehsWyD9gF774ZP5w+OMGnsrIa7Yetg5OMb
# data HpkfI+xNW6FHF5uDEsgjLy0THw+8FPgVDfvhXPcqBPHxZegnJzerTpKo+DxZU6j+5XDPzvRYMz27
# data m60e32OEvh+ud6JtEQe+b/3U9jO02X4tUF81ToqaVAr9lp0fz31mY2b6TvmXtQnmeKDR3evOIMQB
# data IW8DIWc/EZGFEO7BnvZhPiF+cN35sT+3Vv8+rFNaC2lW1hmE+ex3PWi/WLtGeI7f7+pqp57j56Ys
# data TLcK6U9MGeBlK7h+1+12oob9RBFR4zy3Au+/3h508hksf1Uo/67pKUxfEtJvm5Zi+oKQftO0CNNn
# data hfQu0wKo/zvbEwuUoLtToZ1v2mvq6HrohxMdUW6yJmP5w5Bab03C1LuQes6aCPfW2LTYm/3tdGfV
# data YGp3O91Z0yx/0MtRk56xF9fJp28MY2NH3VLrXWPVHPVzPCMNOT+TO6cNuEIUb9qm6aV4h8YOVtoq
# data nX7bNpNrtxWFFU1pu7mOexSsYojQU58OkyjAIfJh6PPwSB/eFNfvWgi13bB4RpDSXlGnEDyoftcf
# data 4fq/rGOw/4+1a+rCoPeLbEojfeqztHoilwo2NQ1kemklIf+AcApCJYTDEP4CYQ+EP0N4HcKfIOyC
# data 8AYEI4QXIORCWAfhOQgrIPS+REgC8PIfCfkJA6zHecXcNP3xbunzVObisb43nuciuBiOVVAZ+nDq
# data WmoDLc1EEQBlQDu3xeawXXmJJ7tJWof1RE6/q7B9l7bVGpvz5T0/9mR3fdEd66gTmh6RyDPmIXge
# data O9FMJt28tW5s5wpfOPGP4daNhRo2XPk+GObjpWWCBrQN04s5OjvRU+Gk1vyq9oJ1iN4v0uNxbm+m
# data T25J3GeWnwtJ7KcWeUo8l9YlytRwhXDvnXZGcQLmihTLSMezhFh2E9IIvAwh6GMxp8khSubGgCu3
# data Oc3pnsZEXbBLooLO8R8P09P+S8Yy14mCPzc0jUQHLijSTQubNVoJfa+BE4z/9X7XsXbWII69Z6Er
# data NaX5VDeZa2tQcHdsPRaxjqbuXOvAtukzwoxnJHDu9efkhhHgLfa7/tOmgBNleDOJisrIMBhq6byq
# data a0lUVoa40z/jXLNa0+8693lGBpnUY1GfS8yh/SWxzA1GEXSO0H7filgrr6U2lImENdZGv08QQ68y
# data hF45LExU1Kp2mxPuYia8UfN1pqwiAPpe0S6r/TAzoElWOo0TRfS75rQn18pK+10t7XL4bG5nog5l
# data +sHalZXCyXeVGErEtdNvIfpdpe2gv5lEqbbSVRZU+wpowpNt8lK6GvOh9Z4btJ6vhXoutPtAbn27
# data HD4/bz9kiMnJMLQZNuT8wIfXV9auW6eOINE++6vWSvfnpF+2i6dethPpkNRAfWDyFjjXX7aLthpB
# data etntl2yxa6Mjmm20zrL2iBwykb1OW9nfftAm4+hYZeaszA9t8SsISYEwd4Wgu4/7cI38ivLOGjyx
# data THigC+iQyU9omRtEMabpkCExibUwM8Tdu7K7bD/nELDrWYbFsHendTW9MBt2rH7XxTZGXdPdWORo
# data IBE0TWAWfrEyinxqif90fzkhPh/7KHIg57u7xjqmVJ5q6mWn1Y8Cr3tjveMDDSn7YtTfe1mGFZ6N
# data 0OdhDMfbdvwnLJGurSHceH1NTb8ruU0ylgUdU9FatwVVF0XOghpNd8Uc1TNFO4lz3hJ31LMBDlZM
# data osS8aY7b9aXbxAWMvX1jhF5aJa6MhF5v1rGVaihf0MYqG+C0SiXyqPB9v9XKvstM/u4WiYJ+5WvA
# data IkmcWb1ic6lWYj4w7+/XI2Bd9cN52+OtnbFRXY1Z7ln/1OubbBxZNyGP9m2aNOhqv0vUNuMj1hDP
# data j1SF+Uh/6HfdvMsalvATVODzzmam22xSp5Ntio23rjO+cbLSuOXk6DQyoUj3/Ew2sk5YOSl3Q06y
# data M5Im91iDIUfTGRVSpPv419xH7ypq2RlcUo81lpM1nQw/2b236H6DL/XoO68Nj9eFerzsODP1seew
# data 06ttzHSIrau0hbxGyINiQn4s9sif9v14d/TL/a5PWhV1DNio6Jep3CQdYT7U/1Vz4o4wWUDHYbnb
# data 9Zo7oPtwoZ6jT8J3uCUdZ8kibstxt+tltxji1LM1ulVgfW+Cb7sQevlmq6FOL8wb/fbfYpnH0W/d
# data cx949r1/gmf5D/B4z6oCwGfOBf86Qng6SOulfvNit8KoqvXYQEPrb142eGeJUm5kGuityZ8r0vG6
# data 6cYRdePpM8EdbOQsoT3/NmUtGzlPiEvbwF+c0Wrrd6nvBj549T5rYGbE86NVZvF/ryr/wExqvAbl
# data BelMFKTzb9uYdEI+X0v3+VHcpFTt2OPd7MsSbghXpqWnzwBIwaqHmsPvlit7GiaA90LfzBF3yEm/
# data S9calUoituiu8P2RkRlXeCaqhJfEr8pI6+rLj8qP070clZUvrqJj0tylOgX6Hn/Z/ko8nArcBm5E
# data qqTDl9miS8wYnirO2KLbkTEMZPplhthZDGeGemuRmcSeu2Eyr6t7h69VUSu+Da6csgZ01DJUr/Nb
# data qRUXKaps3W6GrF8mIQvgPGNvdrslLW73cwkemYthLN/X7AH/f2I1lVoqP4ujZxqF4L+muWOEszTY
# data Dgf4dZZXxxxx+IAXJQvkrlHdK2+Vq59Sahoi0S8wQalZ1nGYKnSUnhmD8QKH4UwYxtc71GdGY9zg
# data kJ0ZhfFVjoa6ERhf4aioG47xJx1iLq8uhfPI86xjImidlJeDpScwxsWCbSGKB7bLTxIyOoeQ608R
# data 8gMEC4RvIVyCfesz4MmnPM87NZ2XNo7gjneefWJJooWXlYs5CdiwXVlLEr8Jke77Lr3EQGJnWq7z
# data CSZ11HU+PM8Jc/AMz+6hfYlxtOlB/+75QErNLZdftsvi++EcYtfv4DwzFeKw6WV7PH7JMIeszIeb
# data dlJuHn7G76iGk+0dcJW5D/BElV4rO0BiNc4dplsphbpizqfpOq8wRUd9bSOxW6zX4Bp9er7ZSqbQ
# data Mj+mXodz8xbdM00kZoG1oYJMmWX5PjWtq/IFawp9LlCoS4WZ8W2VmKktvpzC9ujWSc2HdIW6dG65
# data gZRc54NV4JE6PNZZ2XBGn9ZVn58O93zgqOkgvuNufKGn/S1roXPD9koSv+TnyIhyvpWuXWMrLRns
# data 8G+qE9o87dWmxRG1hcT+HU4lATCf1N+G0Sk+qK2BEdA+t9dW0ycX+xoqTqRctjPDU8HDoHX0uz5y
# data kClNliO2o1DSbquAzy3C53bbPG5m7Ydw1882Ogc+lvi6w5C6aTuUSt8baLB9AKkfbHQWD9UFdKcb
# data JWa2Ry0Hn9YBvc9/XyfqlWj/zqtl6jMKA4nUgx7/p/eE7W30FZNblLVkyn+tV/kENYn9jyWgw+L7
# data 7LFFgiV7EVbWD5bdKeCdGVPBIzr0QqFOw13mSXm/6xnHN9AzAl5DaIuJozZsB9aogFMVcb5nMmE6
# data REiXmV7GdJCQ/oupENMyIb3H9BKmiZB+w1SAad5O07tM9N03jfNV0waYFSrZ+kyQq28i94GOSmWY
# data Ywfn1+GerYH4j3ZN58ASc9KuBpgB42JO2znsBVmvJLkBZoGuyowUbWfkCzRF/Tuj41lIf/FrOs+R
# data 1vVg1cEIT2mDwxwxr3P/ME9qlYOJzMKcFY6FKbqe2MyH9y110FgKtDYU5Dnf8dczeqhX8Wu9OiFf
# data 3DFWpO2cACXmUPlsVBhAv5J+4NUh4Km30G9F46oZReOd2TDKN2yP0tUgfL5qmyVoA/0ssqnpW1TC
# data 52bbTJynbDvUb1TWJcBVNUdbvgTnC0/ek3b6LqQKcjpsX5hkJOtpQpZDWAyhbych45cRMhTCMbAZ
# data tqWEnAYb8T3Y+loIL2QSooP0NghJkDcdro0HLoJ0KoRAiDMQ7i8hpBzqeGkHIe+CbRmJ7x6NghAE
# data QQ5BBGEFfbccggXCrFa3uxD4PdwbCXU8CWELhEsQAqGuAxCs2wiZAGXKgGOf9DyDEINvll0zhBsF
# data Wrkrh77N2Ktr5JeaeN1VXpV+Tstev8rHqaWxzC36rGBdeIzw3OMCr1K7Xa/2K2tpLhN/AT7v2OS9
# data ktU+qU9zX/Eh5WsN6TyrCjHAmdJ+Dfzu5dB+1RGR8N9P9Xw39JXhePfcJxr5hNl/qlHC+hvF+ewd
# data UQKWwx6tnOfkTOUGum9M6QXf2jnXdCSnkQ8KwzNjcyPvH0atZcgeejJfLg+H+4qb6ZXl8tEl4eas
# data utHmJXWNfHMo7hjNIbWiKHkJ40w+HdBdktjIXw1Vx9Ons6Fc09pG/mLZZt2XPDENgXqG2AN6QjbS
# data 5x/3ddKSy3ywiUxaYJF3S7fQJ0ziJs/ToyGBP9JniW8ouXnUk2qmzxIl5iGx31qkZknZdm2ctZE3
# data hkqFJ4f9rh67xAzn2q5dq6AORsWxHQw7/DwZLx1PZ5zWK4GW19ob+eTQJB3dr7+2k/TNuq/tomNE
# data sTFT2r1rzZAy8OGbJdynNrZ7V9ahzjjtMMOepBILo/raBrXHvmmRlNHdxv8vSxKlZbIS1iGS7+Ea
# data eJnqy1rpu7SNk4bEuqmGBp7+Ar6znT6XoK3TumuTnMKbr3O7cqv9zUy8f4nEzEyXde8yvKO9ZfU3
# data V9b5mEWxqyz+5rCSRr5iIoliIqIVhbrhGaHg8YKlsg/fQ21Lv0kalWojU+Z2JVf/AhIzjabz3+f6
# data rN1YC/OBqVPtGkjlYoo+MSjqUlUfWhtmXAfX0/F6uXA9uvrQOuHdpK5x1WvWed6zDK2m+/WbzfTN
# data iODqI+uox1AspAKqFWuncn2u7e1he+iTig9NGWsnQrqwnZ7XB07QUTxnvWqXMbBf8iFmCZzhiro6
# data T4CmhDTl0FbXCK3aT9De0LzbJ/zNtM2mE2TS3K5bJzLXVRj6XIuFUj+eaDa8v67PNR9OzzT93YmA
# data 7nf10ndv8RkmeUeI/Gh3VZa85EdeVkP3mzFWKn+4ljGVk4AOwW5CaE+l731mIDFPWmYZVFDzBKh5
# data oVVupmVncaLp9E2yPtf6domZPoOnskpM+uGmrGzIAWlpn2sVnBDDSjwzVNQ1rTpq7fsRBCQUrsxa
# data O6SU2so4WCvBIRLOM7qeNtrPwhNZaz1zuulE+aS5PfkwqiFQW3Mby/nvoSVyTkjLGE5SysRbM0Td
# data u1bt0PJWkY3O3tyujGoSdQE0jn7v49O967nlSe/eXMadsEnNxZHDD8Dq4g71GFcf6inIgB0IWi+d
# data ObFCPWOLLjZDebzfNaN5eNlELlDRB2ddGhNBTC3EGIhNax9+QMU93pmxuM/133a6T2mtbtfQ+5ft
# data gcwtu/RJhyGszvME9BkeNHSGpHvX6ne196yBZdoePupKyMiSIHNiB2FHldA15FviVxJoVsC1CGAk
# data MKqERAWUXLaPiaf5Zi64RFYSCvPFz6CnGp/48RB3QjzMIC+h31envErAasCee1axts/1ZDvVsTdP
# data ZEB8oRAvPsFCr3cJ2rD9BJ1fVUZQXZ9raVvhHZ/IgIg+VzLoRkgtlew37Z02mJ3HFet0M09lzOIG
# data XMPdqlo1aGdMu0jJXJPqPs6HNfI2LUMmgPwN93XqmbJe6T1pmZ5jZljS+1wj2/5NvQtYuYlOhv0H
# data xCXmk9rWm7fskoghpW7XyH4q2co6t+slns7IlyF05kaWzPOakxDz8FpaauNJmn7eplj7zrGCo25X
# data 9AOi/K8F5uJVMkH6Hs3jdb4lZ8BmqA3zoJcNd33NtOV4zpdahxlU9u9q2264XfP+R1vf2hr5U6+C
# data JX0RRvKcpza/Ep9eyb15XOnTfa6P7voJtcVyfoKteUfrvKG0jTG/ox1rftHBsqbO13aONC8PG1oy
# data ypzlkLLDSoaamdhh5o1Qe33nqZ10lgI6SmXqmZ7epbdt42o63HNdFshJeaTSt0PtO65k3IHrgrW7
# data LrwPoHGO2UbfZSPOd7Y18iHTackRZbQk7C0jroC9TeHGlYSArPLbGnky/Rav3nOLDzFt0UWXXOPn
# data KLfX0tpIpLxHDfajaWCcmYmMPnCRD1GEgFUVgyY82QZjmSnvvLSZ2s4z2p9hFzh7GNpJlnWoZTAb
# data mx/oGmDvfE9L7qVu8wNLG2bxO0DXOt1zRL1M/DNr6bP2bOhfcfTX1Vk51O+mXshV8OL7XDp8DqLp
# data TNxG59SvhO5h0Mc9j3PJHLUQA67aAYnZRyfv3pVTmtQl+Pnabb7QEnHe2OYr7BC0H2yv6MA1GBt9
# data f0Hj/G7bNT5cRb3CSxCLziNTiPMf2yKEbwuODNDPXQMmqN8dz8QGNoQI/qN6G7UHxDliW4A5tu6W
# data 3TdquIa2Mmobfab/xE8yaFNqGWMuBYm+IEi0fMf/vUS/3UFXe1HX8Opf9GT81yek7x3lKriPuBj6
# data 7fmQzTqfUhHsL7u384YAqJE4/7Td1/EVSeGnK+g8aDPiMz7kxU1Uk6heyma8o/3FGmAOKxueuKRF
# data xmqcb233L6Mze2bHGdASjbN0uw+ccKXvjOXAptRGCN9RqQa8bMoNBixFA3f5v7O5v/6cyP3l59kG
# data JpbafKOBzvkQ8xVerdyu9YFdl847Cx6oFub7qztfHyNRZfrofcMzQB9azxhgxjNhxl9iemUvkdg/
# data WKPLhhsuxk61Uj+EnivU8aJeWfwVXgOnhtnW8tQRZVfSCw0hBno2OaynVjvuLokccoD6uFT/ovex
# data vbKhjKCD7/ZHl10H36twFTP7G2ALaKhYxcR/A5+9q4ru/PnX2vZBbf+2vZYSHjviwOvpQYZCg8j6
# data Jly7bHtT+GUAE3nZxkSdyVx955nwi7xK8FUWcaJetoSJLMt8xjDOTNfFndb37tBfC4S8QK1N44N3
# data 7qi51OoB16T+R8EPGnCVuqmUPtjBgD2sPvHcqqo75hwq1aMnjt05zf3nzkMtGWM93cEESqxfcGOa
# data aIw495kUZvLI3dAI8xoHK3170osdRFpF/RM51aY0p0g2vonqW1GX5QS9Qu/abKU6FmJVmB/ed0q4
# data L/C61EwiynJi6q7nhNaVGYJLt2ufsUrKmKnUc9qr7bhBHvF4RKA70x+pPWkILisBnTploi2ILfcM
# data AZDWOKtMJ3OopleY7gk8bNq4lu4K5SbaLms5aaBXDwhriLV4LMs+E13V9DuTk4ZxJSV1cKYwUBk+
# data 6sioo6tQbvH93Xqn8/OShbarcYq3jTPTnjxpMYRrnMy2ZdzaJuaRo7Y67jT3IXwetn3BvW9L414C
# data f3oO+NKyZfS/2qsgYuBd8PP94DxR8baIvAjxl+DcELKGJXsXE/IMnE02AJ+CYFtECAuUA//c6HbT
# data /4C/JoslEVsIeb+QkPWFnv/Hwdg0QvQLCOl/gpCTQJmRkCHzCcmBUJ8K7cL1D4Epm+Ba+FHLb2OS
# data xAeXmQ1lWn9rCPjg3tc7195YW6ZVn1/GSczUi6beTFlSUddj1evC53axJ+gMPmUZcI3uj4Q1HiVY
# data DXeP63hQxwMW9iVxpLC3GOGcTyKiSvrgfCkd6+6xHf+6WtPjnjYLdoFjLds4FTClldZV5Lp2vJG/
# data EEyi1JwPL1dRT/ydvkb+dPB2fKbyNqSqgrdh6i1IHQ6WYqq4b5fW3XX6+IxQ+v5BovWzbnGau6vm
# data eF03Wenuqjr+SbcKWAEtFCTQVUZHOtaAY52+wTDg+rgPLAMrAt/jUa4+NMic6WCZy3bCNPK6YJXg
# data 4z7m8Fiee72VhuCSAdfBvst2BfPyL2vDi8DPGrjzf85qp+2z7iboRy72wwD9ICs/s4E19DfmUHt4
# data CXYiVcbpHGoPqV+y6bjaQC3UuL3gnwhvAow2U5s67oBGTiJLtbLzHbpVv5wWtDdO2B8DrdRG+ltk
# data giZ/ZbrMR++Z8JOsjJlGv2uUlyh+Glr2dcUwc1CM5AC13hXnAyP7XAvgzC27DjaihX7jMbcr8zis
# data rtm+PzXyKw41cAE9yZvoe0UPdF9Xso5v2ZP3pXAuOcot4p7mVQEgOfsyXhbuwy3jw/2/6Datmgiz
# data cwHO2kFQ4+dQo18sYxHH+lo9fie10eakaze+BE9wwhnWSneo/zxw2qCOOb4RX4couWlcEi/Lpb0J
# data qfuk27Th7vc/2YbuoeW+eTDUXKm9bvljGImYBrPf57oKPf/emh8Od8QFxoy4Nv5AYCS9/pn9Yt2H
# data HUNEko5ARknriwNfzx5qPgmzIzu/nAst+dTmF+NjfU/vObF8IDxfiRL2xTDrMl45h1pKSdnJBzvu
# data ZeQslw+4jL3UCxm2jeYtqR1wHe4N6n5742VeUTNG0O2xJW/aPn3wJ9doc5H8PW2uJRz2xBywlbS9
# data Bs5ko79iyWy6aheB7f+gl55pqo8NuLb1+pjps2NqHXVVdK+Rwxl0FpeRM+Ca26upBcsXlZFDPU61
# data 0P73gv0q6kqu/L/bj8/3pFXSfVUG/vDhvWRCThpwG5yH36HPwitz3qhbKewsa2FncQgWPrdq3Vp6
# data olhblQH7iR5mz2L/bTf9RbDU71lDzWeEsZg52P2S1NNjDebagO5D4O/mzZzFKQ0kkpkx4Ip/AB5M
# data 56WXTmq7rErYdSa3wCmxWfou/f3OGOGNlub7qhyiZG8FRmi0fS6jXVK2LlywJto269cV01JJRGIG
# data A/vvZ81Sc4hQUi6UXGWXlg030xONdN/wMib+mDbYSiLp90FDoccE5Oe6Kbb0uXbaqQ53WCan0rNA
# data VK0kCvy988NL/m3zzP1t8JW7LHJz/Bk6ngnU+mVTXzcqWdzr12XUTR+dA/3+o/BLiRcrxqaKO1Rk
# data RBkTodJdST+2NgzyLjRXri3VFnU9VyEvDeie+4SP8E5BALRTdZ6Bz6Pw6XZ9UacxvszU6AnZCeFV
# data CNshvKz32Ogo4GP5cP1xQs4kgR2m/40DsMlpwISnWPIq0OB53jJPyhWkltcEclvod2+yYO6K/Wum
# data uJklBhj3GntNXfhJBcRuN0s4DXCFvbiWwInwQzsDn4ftolKiFN/oc71rZyF90E4UCuE7MrY0houA
# data 8nH2Cu0dK8170w7W107Pw9lWppSBE1AMzILo+ivgHUubaZ1bhToLhTplN+jpPBRKtN0Qlcpq4aRr
# data nxNJIoZWwPmvOTlVn8JMoW9zJqcW6nz30XduuVT6yzT66VOSBJ8y4VNewlpEU6Kt9H0zvxLVOG2q
# data +OgWnX/JPEgHlGjgc4jwGVgyFz6DSgKiFvLiKb61YbEBVsWx2ckixw6WRBp1iXwerHFT899sM6Hc
# data Nds8PkrBxDfbaI8VQo8ZmIVwOyklk4pchdVT0kj0mAVFurgm+m10r2stnASjwGJlN1P9UVjoeMV2
# data MZyYxSUkkr411uu61C4dK4Yyi5s931d/DFrwVLXY/OU9n0jWWcSGJhZ1pVUruCdsjRaxjpTS767/
# data da3P1dQsj6BWiTT/SH/TADt/yAZC3tYRkgFhOoaZENQQwiCIkwmZBdRCSISg0hLyKDAKwpeJhFyd
# data LcHv5/bO35tyvWarbghXqCPC7/zO34dVc50onhG+BQmJYntJYplBHNNtvWJnh33gYGT0NOAfe7dh
# data Z6q4Wgt75hbdaF2vK7SdRPnwMtVsoyq2kZ4m31dzD3SLoN+7mmetIBN/sBamBHT4yxI5BbTFOoc+
# data YEBXvrE28ESVPftk9+dFFxryoYRC/n6UgvN8G8A6O6E3p630m18FvwhOJX2ujGa5g4jnJ8ksBuHt
# data DPC1m6n1LTGJdT/weeULYaZfad/GldZmCr+z6nUZ2wy1KRx9Ox8sSrO6boVe7JATwTdrTtaJde9z
# data wfhuUzLcm9EO17jkpOH03aI5jFoR67IcdshZUazvrQX6wx0iX1Gkp94C4UnaUu4Dbn7SsgYSFZVH
# data 79e0i+FzWPvUYxae1MthrubrgujbsOMOalfwEUEinglzWQ/gb8NSq/tdc4RfQHPVan2yUK9UeFbz
# data WPXWCFrfWOEZw8xq+3o/I30qQv4aFjE5RcWt21AIZdXtEzdIO86SXtfhNsd6aUcYCTWSmODzozk9
# data 3FvWRmeXfufMKJYkfs1nTB1um8+ts3neDvvAQqJeh/xjMDppbPmtUD0b6enBQWiz1DoK0sc6WEKv
# data qKBPb1nlHazcl2f9X7dRiXwCe8qnVvsdcr7vuphMAr367lEJMQLrQc/eB50zQVgDIRXCVdDJ+nlg
# data pyDMgKCEMPNj0nGWDQBpiznSEcYynIXPiJAlG6HFs3cn1UqTr9qfjqCpU3d9hXfpVJpeV8PnFzSE
# data /EfjeZ5cyjXy6pLj3feeTRy7o+Y+yG6E8Os8Zq/0Cn1/OAByPG/hfaWXRDKldDRxwttJ9M1UxlcS
# data z5QE9BieM0T+rSdhHYlI57af6HWVt9E3Ub7lZYq/9ehWfaqXVzDmzbpFGZ/o/86Tms26vRmn9N/a
# data Q6cHdHct2ayzZnyUEhT/kf7DjiBJoe5bPs8UBr7/t3yBamhGBPctb1wocv7opm8CfGy9wfsrmJha
# data IDjwMcctN/hgRWjtDTi3kdgPLbQPN+BELiqhNQfFhxl6IS8E7jhwS2Q+qJVfV3Ikwu1a5b7B5yro
# data L2eHGVfV7k99WnjmDiPD3+Jvt9FTzj4bk/Cz7U29Z9RdrTu4PXVvzN+qE5nNSbevn+mQBv5kkXSc
# data FU2EteHxrj7Z1OsaaG2z0WfCftZteGdDa31tEca/b91T+3Iq/RWn6AB9et/rym2jPTsLPVvEMQm0
# data DrdrmLvLVsoTDYlbZxWBL2OAkZ1e8k5kBPe3nlMLq2aUc+EZva62u7mpAd3HCum7wrSOsTeoN7rc
# data 8hy2dbCVzlmyNVtobx7naS+hjYA9ZBLgHDpQnmSy0BZlcV3WLTb2gAq03tSafnKR8M3uSvffeoKX
# data hBnDTi7TB3TU+HlqzWtdWAu9WTzMOK12EZcOdxhaZbUB0c13PKmBVtra37ofzwDv2e/DjrMMnNNJ
# data A+RUtDIJ9Fe9FbbLvMxEZ3hZ5VOcT0kcfZvRL7VpSPTXd67y2VOXJM2zikGf2RIx6Le4ZEYqfXJA
# data d7Hpwi72eJLcuqzylXBqcRP5R2pmgje7eeAROOcquCW8MgPa3/jHxKOwr4S2WmolB5jSXtdImHep
# data EAtqNdTCSmfY0okwGt9WVR1YAEYspEStQbXU579sezzp8i0qU3H3JwUi8/Ik5pbPlJpbnu8w2MAj
# data 1tuwbtveFJG/wjqq/tbtzgwmpHI4ITX/FpPTMyWC/3B/DiHmuYR8C3wb1nWYFNbwY4TEQLxSAmsa
# data 1vW22YQs1tL3GViOGDW1Q55IH0uifR8J4pm5w+sYRXCG89yhDpV05YNdfWc75IHyhm9DVfGHeiVz
# data TjluBooafHrF2c02onDg+9SwphMlXDD3Ro2IYyYQBX3vlMS+aCUT/c/7RMmj3tUWWDm9n/DOX6+L
# data u0uUuVa6u+5sHaF8zjpPL+nwEyzW/Lu+ypXWx/SsIPMXHUSZbp2tl3o0wEGfCi60+gi/fp5vvcUH
# data 7fFYZM5yiw82lQpxjbAfpLeWK2c3aCC2GGIzGsbrxd01+aJSt2uX23jyKtiryNQybcwtSYecUUCp
# data JoeevtUCFvm6Yx4nFmzzjw755FCrrFTcfSp/g5PMc7sM7uJa+Tu038pWRulnjTWqZl//SBQjbbgA
# data +iNukscGWuWTxVbmETXnR63XDt9K2Dn8WcculpmRyEfH5dvGxbZfKwIPfH01nTuyxIe8t4sh10FW
# data lyD0Q+ib47GRQ7iNqce7s16WcNJq+nY+iZqdQZRLLI9y9L8m4HZFuOk38/T9nCz6fs5b78fxFt8I
# data Oub/wLx1wj7B5pHJsyw/hYacZyJSwFOUd3+y2e2aCPf9bGUSroMto7/Yp3fwwi/2Sdy/LfSZVa+r
# data j76DrbRYuZNPnFmcTFfW4tTMsfR3o0EgiQWtac5sGVwtrIQa56f+kfPtFR8g0dQiPM2RqMebpnJf
# data 2x5PJdGNfDicGC4YRWW9umsc/VX2lzYyqdFSzjXaVNxlu3h4v+urfvEBOHt0f/LCwpMLkljhF/i6
# data pOs3jtRCC5vUqXMN4g63eotuRsrqRGZmoU687wjYjjG6iamU9MnSuJsM2CHmVnbsY9bJqSLhd/i9
# data ru0tieHp2vR5621M/CHtP25YrFnh4hL24e/+e8Uq2GtbxOZw7kvbqJR59Df6hWCVNoOnpBb1+sxU
# data +4r+L9LeBCyKKwsbvtXd7LhEjcElpgU1KAFBNDEaI5vlGjVqopOYEcTWJkEgLBFNZtKACIgICCqr
# data C24oawsoO2aZfTLTmGRGYzJxItXVrUZRo92Cy/+eqgZJZub7n+f7lKLuueu55571VtWl2+GxQ8XS
# data sStgl914ZR71qSpeAY/Gudf+RT/QbdtVZeEKnvRX/FW7xWfENZKej3rAFUsnFcBK6cW+753/mqFg
# data RW1K9m/I6LY2+VvnX+M+DtfINvlb58+0Qxsyg17qpGjus1CDNd13/u0F6/OCfA3zb7vh7oO7I+6T
# data OhUeBmuOelhd8O2hiuDbJSqDdddQRa9SMexXuUHPfJdjzVcvamJ3dSv2WPeq3ZFiSO1Tr9BTfXYr
# data HdpRqVTeDVruBiqMvMrovUiPr0XO40vRt95g1b7eadUGHgtSGQZ/R/GWb2vMfAN4vNO6YXxeEGco
# data GH1X9G3ttRyBrugWt9d2N6TVula6Vm/m6UvdYSVD/jbkd67FSq99tje17QxMLcVM0re4k5dFwXvg
# data xn8c4nD3XJDDLUe73FBq4c4H3uaUfW3Y+Jm8ovvPD+jcnmeXOrqr+d+G2N9d8H6vZRL4+x+djtOn
# data jifZ1V6l+OVvBuWYwV5/+W6wu/3tyX6DZ/ZaTiM+/Kxz6NLfhnjwlUF2X3JznoZ2WwyMm8RRib6w
# data Rb2WReD7m521otqr+qK7V6Vhrdcpw8deVztPQDZnGVTMeT1jv5tJ3ypBuy15eil7nr6yGhH/25BV
# data VpUXfa+h6OYeKMcNvuTm7qsFTcPJ314x2jFENcWp03kh6a0o84KmIXpObW3jnr8iKqYoOu0W0pvo
# data TH1XDEpUMN3fVWwnxtiCa3jDYY8RoM1w3pnneGf4VIruxQ+0TR6Ji/XcK/AA57oAf+Xl57w4aJF7
# data nYparJu6V3RDH/R+7HCek967ndk2coHbxMQQu17O7pRWOWVEJ53+M+EBfT3oAe35o2GI5If3WvZc
# data pXeJey3tZq/RJC3/FlVT/tX5tVn59ObRFUEXLyq1U1BOsYLKzDzC3/he/OZvKrb7JVlHsQmD+ap7
# data f50zHh7bnq1P86XurjXKnPHlijx1PjwQM/kOi8r/BJ8CPoj55qKbCwZ5IGbJG8/P5mlu30k7HOFJ
# data M8n/N7si/U6SuFAhfafQa5l2lUpXJQ265efwjJVbxl4I6J6XdBnxRoDj5QUBtp6CpZ4apZ5eTbok
# data nfUDC2Byzpmpv2CDVpiodGrS14sCPL5ewMZTpCK3K+lVSc+axifBXzbDhqiVWgfe3zrMd5Sdx9eD
# data 7t5/N4B3dn8d+L1i0vHfWf/ooEyc5TWyMyhxtpZqjbYb+nXjrfohg76lWhykydOEWi+NSfRomu35
# data bccrE1S9jqqmRYPudiU2QZMGxBHWbLw8+ju9DtKT7x90FMdn3Cdd3GOyz0HcaXIoZtpBdwvXuyH2
# data 4PyX26IQ+8LCoLvnkR/6wNJzn2Koz3X03uyRhTTC1pAAPjzYMa/H0n7z4EIVT3a0x3L+Zoo0x3/p
# data di12LCoKCrhzSkcnXtTq9ktc0GMpv0nns7DuEzqOn8ZfHvvA8tlDr0S5VaGOdtGP6Kbxk6XdBsUj
# data yq3QtUh7kKk6L34FP14q2dlL52il2L7AAtXNVDNZp5NWoUeKvbYZtgclXlT6pvDbg1QXi2Gz6dsQ
# data i4Gs6kemo9dclAVBb513ucbs6d2VNej1GfT6usGP34X6LrYvFH9lGAzY/uK0RM5PXocxdne/2oSR
# data faWRR5pZk/LFDQvtbfBgcyIiS18Ji2k3Qxc6SN8lkN5mZreWZ+pag9QXvSAX8wyKAteTPZYLN70S
# data FQWtvl5NpdYJfgurXJpWvfabkFWL6DS1bRJ3cWrHy70WNxO90TvC181h7t3qaqYeBFkgW+xShyjF
# data RSN6JfrTV4XOoWIAnyqO4kvERZgV0eofD5nnHzvtC6cBCkRU6wL4X4YOkbBo7STaNhkW91N20KPT
# data omPxuEVH7n7mf2h2XtCfLkxbKK9t1w1Tk69tZp/f8GzysaXbb6TrX7DRvRH5U2zp0zc89Z4LKVV9
# data w4Ef2sReWGJ4np+w0OGW0lGuUXZDlojvdEf4pMuyjxL6Vzv2W8j8K5D9lhcZexnp21+o2GX4KmMp
# data jasZ8O2XUQd3nxmMNUxj7NF0xvJ8GBsxh7F5axn7cCpjz6JsDC6DP2N7/Rh7B3W+8Ia/iqsBVx0u
# data e5TdnkZnK5U83cdNL0gy/Afd99ZdTw+6/Rc3GdtFN8grPGlQ8sV88DzlxeG2r+K+t0amotZoevpU
# data cc3Zmb6sHJm4xqoao8p15Hss/E0Fv3ye8/mKa0ypKnTjVZCZghuqYpKCrOS+r4SMnez5FsSqE56W
# data qe1zg8rTgcMIW86EG/J7THR+H+VQP6NvfG99MMIpZ2uIsqDHMgLQTyOS+Nhyqn/7Rx3fJL3P+L31
# data 8gi5DwV6XSd9m+6EXMMIkm7K/1b60rwZo52jPK084/NSbo2OnoUESF8rU+7vf6y9xZzcpGdwiy5T
# data ZHNoXtn5o9ccMY9DQ0q/DeQH3dI5khfYYxl3g9oxZ0er06Eey6c3dCFqvZtt32S4QV1RwBfynD+9
# data wamect/wyby5P/22ZgHaVd5YyAeNpR6++TFedLRyVT+IR/jneXhYHr8VCX8N8B8r4U+xE+G1bQBe
# data 31tVKOvatlyaRxTmsazz4UIZ2vijkr4d9lAV2eVBBqaEGN7Wk8aJLX9g+VMvcjDnizp6grdb5wsM
# data Nt7gZh70nHtvXrUfr0adRZL+/7uOtKAsYYFSzu913uMJ41U3kqUz/LyrScNR+Ype+esrkkFEWIyk
# data cIGUV6kbZSS6fsIfw8waROa1stNJeq9ocPV5m9x5SqswLolmbWdYWEFfmRKuMx/AZmxgzy/76ePY
# data l/lBt/8a83wojf67Rb+D9teFk/Z/mfeQtP+vrUz/fEzsSXoG9q8Hvk3jpadhFx8Qnher7IpKrTrf
# data X11VKAK6lUlMeuLYYBv9qnSS3R+qTi+UueqP0ll63bo2gejrxRM2y9HXJ9bQlhbpTTF9lX2x8zUl
# data 9zZfxBdCkxZhdel7cothCmq65D6whFtrmzxBqeYfXQoPX3Pm0oM6ftpXNRoa2vka49SIWbKrpki9
# data LpX2vtKrVNI7ADNrnKR7bA3hS1T6sMqu+FdXlcqgzgSB1irnR3mtoqtorYh2Xol1LfAYEglb+jaT
# data en2tV9u0Sb8Wqz6et8ICJfd46oP7Z7KrN3EJ+V6jpS/cX9bTmi7BrC2Ic9KBY6xNv629rtb7SVy+
# data 5jq0m3uWdcJ4OguTZrZEOt3vharJ/EJgYby+sJI8n7899ICtDrdZwm+uu55UQGr/cV1RrD6pREzY
# data YzEgPZ5XIirssfwZaceizxBBkhQrO+2KP7ulUDrkKYrZBIei8fyKBcq79XHBVtULyxclhowN3RbC
# data dX/w2LNJUfylVet3JKjj3g+ViuLP4F1/17XQtpqK68k88ZGPgWjiDo9G5qVhvfJbfv+olun5vIEo
# data rC7/sI7WNM/wNj+2/4t9NiXToCbJRLy744J6vJxmnrrO8dJso65/KNKq1dr6mvtTeeU/RWdp5b6q
# data 7lu5v1dTFP1HY6n1j36xJylnb6V98SGvufdyK4nen4qwEy5jeQeeNPAXwrwXGDs3i7GdsQq2Bbr9
# data FdiGNbh/Bt3djKsKlyf82lTct+PaADvxb+j8b3AJvvCrcb36BxXbhPspXL+PUjAf2IsbsAFv/U4l
# data nVddBThFS19wZQYN7fw0AnHa+ynRXK/CPyh6hX4U/8gS/+BKhDLkShhFTUdCKZYxmMcM00U9tlT1
# data 3BJVnjENwztXjnb0GnrBaQlTO0/8KCQ3iH0Z0xa+lvY4ELFfsOuFH+LnO/O2dPrOLfG8hx2LaVB6
# data DuLH8UM7V412AzV9rm8Pcu60X+AOfk0M8cS66a7J36DESGcT5HhI+/PLnuNVfEbtYP5p/jvzsBTm
# data taDTYFXnELe4SnHdObPj8+esnrpzZhf/4HCmdpL2OQ1mp4oFvGbxW/zr/Ichjy3nHqfrr2g/bFJ5
# data P9dZfs3BkeLc0Z2/XvxhyKV3fL1GdFBPnMeV0LelFgukNscfJ+o9It5r4jw8wsKj/fUKb4fOjaGq
# data y1TXLHLerHNSKPPwWP+5GBjt1KLQsinjvisKGtupe29BE9X53Dx49efWAN3n5qf8r2zQi/MWf2Ue
# data Mox63vrYVx8e4YGeFd7hYY4dG9HPkfBD4nr0MRp9uHWWRQyf8vS33DTOuywsv/OlRRhHsy3keKji
# data 7rngT82K1aWhNMKn1qG6T812/l+GJYtlaPux5eOaoqCPf/qoxmPzYhsOI4DDGuDwjH/4xmixqWXi
# data UnsPivymfPC9NafW/lqKc2/Im1ZV8Vfmp4ct5tWbH1umPF5et4inXWCue9ZDeqbzldmNU91arsxC
# data HDnkL72WSz3yVzV2/g55jhVfAJ8vgMlws5IpKvrq/KmHcH5RdFmqlMbz/eD34ul5f+q8g1hwMPhx
# data JNa3Dvz+a1xvfapif31XwRS4r31X+gY7WMX7vvZlre/C34RE8XZ3zy2YBn1ywerKHltG3A+om1zj
# data y9M7Dycfjucp2rn9uFs/aZEnjxpDSUf8C1p/2KVl3W6Ojr1seYpW4eUCvhkh8Y39pbELp/ELpBPJ
# data blg9sQqfW3/yWyntMDn1OqbPC3lPy7yUlyi/2++2+LJkR1oelFqPQqpFQ741yE9193CCl56eaUGH
# data wS83dcrp9Vf9eNWtw9Bsv776tbjhExXz8mLMFddrU+hvOpn8ZMlzlnkXsMHa5ZcXpPpSxoKkzWHh
# data +dEOC7aGjApJxEwe91KUSV/bxz++Cdp9pLZj2nMqSTbG8sHjqu7Oe8eOT62l/X77XMc9Dl+Sj7YA
# data ESTyJVkg3fXB1UOety9UL53CVy/8bQj56lz3+V7C2x4cdWqRL78t5KKW6w4C3TZ8c+K1ETUnFv0m
# data BHQP3hbiyVPJjAerKth4e8SkIeXB1pCxSnhmOVcPLqIzDYjiEx887U4ntIXDmrUZ7Atexqivmunp
# data yP6FoytGS1/NqvIeW2agvMqQt+jErRHKvrZZDyg2KutUFqfCJ98ZN0Z75G7JSkd45gUXBt29sFVV
# data QM/U6x7srRiF6Nku74GlCquxalpvE2a5EteKmf6vTBujHaYdkzgscXjw3J9+U0Me0trLT1W5utOb
# data 9G6SjY2t+UB6W6HH0g3vN9MQIdoV0v7ml4/oq+lBd/mVKv8xWPsVBup3JtK0N7rYIFa0V43m6QmB
# data A8Ye/LBbP5mndmcf/VG/fsmguzvfWr/I+ZardGYMUUwtUaykl74I4ZSc9CRvJVpz3a6gb4KhbyTO
# data 61lpVLsClb+r+0J+jLbX8uP9AsQ4CifC4BUbBprOJUv8+CWLPgqhvrnuaKyc7naJDjz0shM8xbeH
# data KAyNt14Z8lync2Ho2B7L8qsGvYcb5b+V6NrxjserHkVBT3UqfFUh+VYmvbHV1elQuJxPA4TaoEWD
# data YVm30ulzscfyppliMLflT//E3uAM3HRBdCpW3vWPWwk/YVCeI++S55rbY1lqdi1U8C45xFv2V12K
# data Zuq5GYOKHbyvdXLTHaxc5p9FBl93RMjvxecWr+ZX8fSUetxiOou0TXwWPPPsgvbKbRJ/O/WOWegu
# data fT/t+Zh57pUor+Zf8R+lhWcNzJIMmaJb+SA2DDyvBu//ezJjVztU7Gvc7z3P2HeejDUi7TsR93YV
# data ewFythd5a5AOx/2tjQq2H/UiPBhLb1OxTyYxJj3RDTmipXdG3qm5uIxN2hDRXvVxCHtBd/uBrtTq
# data 6jfobvk2stdLa55wwnA9nbAyr6YFtuPjnwJrlMUB90bEsvF/XgqeTaB1/G2Im/YF4K0yE2RfOEb7
# data mXXoMkp/usRN+xH4boVJWvtC8Ml8OvX0aWiKBVJe8EmCzwAOkGBHtFbeXj20xzLTVLfovlYtSUps
# data j35RcD9P+Us89UMPea/21eQbJpv8pHNCuO4r93XSe/k9VVbtIwv/iPj/p6oji9T8fe22EB/w55Ie
# data ekPjapVEjYAUrQrUuFJlMCunlV1TurjcejxtyJS5976pAn+vHq8d+tJb/JznRkEb3Lccv+lwzUWZ
# data K8mS0qra1WMZaU6Z9/FPn1eJFZ78KJ50Q4npxL36lTL/fvzT2aqDP/7mw+P3Ph+uvuHg4nBj6KzG
# data G3/4sP7GH1xu3Rja8/jeiSr7e5+PdLiR827jDbE/f+694qrEJVsX/Vyuuu9Tz/awUCfuvh0acO/k
# data ilGICRaZmM+ISzQXe2llB0saVpX37uKNEfSmRIT01kSE9L4E8/H/hmislGgcNvS+ZcdNjUBnZNA5
# data AF3Syahrq4gP6OnRbD3xgCc/Ezx53/LVDW3TZD64/L4l8ubA/D/eoCfh3CQ3j9cXbQtR9Sr9h4es
# data 1X5tdCzy4x0KuO6990/dTY+zy/Hlmfvo0EeW3zykU5TsCh5ZEpGaZwi4V7XSqYjlUW0vrJ/lPvOc
# data 1Tl3oaO7rLFWmQpaXrFpr1dMKj60xeGWymUqrPR9y+6bOl5dt2aeu2HGwkNYmTW8fR7VW2KyL04J
# data eqYTEW9tb4jL3Vkf0glAzojY71uibtoXK/iCILvzzoXl1xijXpbruel0aqGbx0TMwV6aw6+1m0T3
# data RUMr3BfYFcoSe+a+uonmQppS+Q2laEZ0H6tVFZcEff+dsmAyRvj2hir/okh/aogFZAfMgdzV71Kx
# data olYVi0Y6EteruJS4QltU7AjkNx7XaKTjcK9tVrE/TmDsd7iO4rqwXsGuN6lYLtL/aJLt3yC+6u7I
# data dzJqvzA7eCgT7XK8mlwSxzQNT6QdtqUpdgX3LT03Dnmy2wtSiGt/ktJBKQ7IvyGlX0n53rp9pCOi
# data hvsW04/0XU6iDbosxaMvpLxVaVcwHpr+XXorq4hWeCxPO76OHSN42luaZSBoNuL0kBc/DPneGjAp
# data 4Pa8p74ws+mVlV48cSx6vvG99YVJdFL58AlP7/neOgHpkbircX9mD3N32/PAMs466O4zKx3hU7ly
# data Y7Qtehmi5y6PHikgx898ay89xx/5jpPt7xuYZnwI7fq9tQv3T0Wqrxg/vNzRf7T2oSX1YZcYTKdX
# data zF34JfOwz2PjSVMNunszlE26b6m/Ueqess+P316eUnHfUg3sjs4YdOtbpzqe3hH63lowYzpP7wnZ
# data Fx8IGvVNr8Xw2LX43OhB0hucgfc2DC8Iev8W41y/uWh1k96an5Ncar04k2g+M5n2lGckv31VpQro
# data Tu/P35lMY/dYRj2mE2QKgfXMefSXHT4KoZNaWHcW8k91kox/b/WcqJZ8Edb9ALnPXnqiq5/p/Mo6
# data 4hDN53uraga91UTfKZBN+d76YDrhTvFd+iX7YjtgxZJSKPqYZRTpWbDbv+2KJks784t67flGvXKS
# data fXHBPN3tBh1oumKsh3qastfR48jd4StVs4sj6oJ0t7/SuRQv6x7r6trr+Mrpy7SOX/2Ywj/vRpxk
# data +DGJT5n39MXxblOkPjdbE/UjrE6+aniZ31vjR9B+15IQioDvW3beUIVwk6Zd/t4aOkLOKbiehBV9
# data vdNzPPVa+yNBKzvpvVi5PB3lBv3s0fZez1z83jp9RO842GaXrSFv8W780Lz7luvX1zQNLZ7CO11z
# data YaMwug98G3t+bMcynps0mz8RpLz4jG3X7lENc1fzo2NeBuec3YAI2ErcDA/GOluSkWM62XteKVmQ
# data hBo6gZ5yeiynHhboFZMiRdKJSt8eC63FccMyvlCcPVrh9ZeLpoUfjqM92a0hdeC9mxsG3a1fYVfg
# data Oo16/611aNOObs7+NVHunb6tuWf4p/jxT2/SWWpK+7zXxU28662xKno2OOTvQz7fb3Jg23HJuz9r
# data rapXKm+NdT0QdO1bl6KxHk6FtDZuoFX9dTePPy/aEeYMzbQtZHjIl1bVIZXo5vF7aCtnSVtRDnHB
# data 43up1YOLXuedC1j3hUdDijgp9eWjtkWU2hbCur949HzF0+6jeKe8RxanXjoBp9Ra4uvr9U/pLLuX
# data Kl3yiUMcvlHzToVjp9+3XLhGNLpYXbUwpdKdl8+u/HuPm95Lsm+Gam7S18aAO8d0iHLvntVu6ZQl
# data mHTk+wZKH1o21t3Rn57RLX3fDfYi8kd6S7BPzmFTr7/guVaCHW6/4Uct6UTI+5aSa/SU/lGFSx6V
# data 5Sxy9Je/inEpQN95EzzuWxqvy73sXEQldNpMX0nlda30TXoAaLfmusO4Fy4NutvwOuf3lGQBIq8/
# data BR/ukOfTF57KmQn4j9efKsoJGty5dSEnPTG6bzl3nfOcyTsY7lvUP1If7ddcLs/kLeJ9ixudjtrp
# data Uki5vtfpqR96Xh7Ic74pNb2Wfz2C7Zzmr6fzKO5bZl2j04q4CTJ0/hp45XVXv1xrmN97etIQpBvG
# data NJGGum9JvMa96HRrrNM5IYVfs2y5dOrzfcvoawFN31tXHe4JcS7mvH40cB7OeU6Xm4HJd1b1IQUg
# data zwqnvAmzB+f1WrY+/G/a6stvhhQt5seNHwzdr77uVDy0KGD8c8+tlDByuz530eBCp2LS0KOHceNH
# data 7Tly6xU2W/rbEmOfZ+7j9jy0fNtDNHb1B+6rXV+iJ9hYnzyHYmj6lYr9dsWPLS/BXh+6RN9+PKje
# data j7kxr1IDSdLBB3Tyg/0ENmGcQPtMbh2uE0YJignPCNyEpwXWQd9R33JnrA7+qYArFlc0rnhcSbiC
# data RzM2G9dEpKeQD3tWxfY9Y8cy0OYK4BDA3uMZuzaOsQ7ca9wYm4l485+IsZc0qNiruPhn4TM/x9g+
# data nrFzuJ/G5axmbDXyR6HdF7gvGCc/g3yaV/F5tQX8d+axsapcNsX+G+042m9+7DtcsjzK6DzEEpz3
# data kE7p2ff4dN/7ll3XVMX0rtgV2sfQfG5+1oOpRTEcNcd1HonmvMZ8y/kf2fSF2X6N8prS33G/8la+
# data PXlno6DRvjA7+ZeNcsmzr1DskfcOHkGDMM/vOg+9cYne4HJZZfXyzQuyM8hnbaqG3Ov8u0hWweXO
# data D25D/f/tNjKC+bBu+6ROM1dEFFZ3bl9MK+QLK/bI8tkjTz19n0NfGhx+dHnTbweUNTxy03PeXKeq
# data ODxU6nEx8/iLdajvQZF8/Fc74wfUPfjIt7+f3zz63KpjUQNKcx419pdGPUrUq7yf7TxxzVFhN2VU
# data p2aBZmEiLF0AJGrwVflsls+t21nYgPYxjyhq5rxbgMuR0EaRU/8IHBRDBnWuGVDrHdQ6ZVB4l6OW
# data x6Zj4ooBZcsG4OcN/NLZkgGlAQNKx6F0F5s3oNTvkVqv9A4xMOCVwwIGlEx4NLNpzgB4LCLefGu+
# data b12TvAM0xP+pPNWtfKUib1gFfJc1g/fTLpCrbRfoIZ1y2LTdms8U3h8jlvIa0JPl4YImzwHwTcnr
# data fqUGa7FppuixgHOnvz7E4BOcMyvWFEn7Xa6nzpnt/D8Lc/NwCLPbw7rDIVtHO+2K3BYOlfSVve2s
# data x2JRWC7tj5nt0j41O/ivXH/GOGIMY52Qo9ixjK3DVT3UjoXg7osrC7z/AeTma9T5BFcjrlpc0bgi
# data cGlrVIyNoX1TF/05bcx8pXYNfidLu6jb9AERQ5sua9ODlBeYmvMIDxvadt7MlAXzH3veu3DutEVU
# data aIdpl6+9I85E7UH8UP6I9j19aIRaL53EhPoz277TumnL55NGpTO0xmvp5HW7pxzDLKKlwZ7XaR1L
# data /6iPj8hvmh5Rf5etG/zNprEvhama9GHQPjPo3YbxfKqWoQdws0cc7dtOpzNju9te1NrfPRewXVt/
# data Vxd9B63SQt3UzJv1qjbNlnZ3/2BWDPsDKNobZrzEeu3CuRlvRbAp+o61YYDu3FkDz4st63ZTlnfo
# data Ril77e6Wd4SExr9uEGMamEfIOKXvCCs3dQxXdsvX7sZpJx+7C17B24N+whxcQmPaym6F2dl5Ky6s
# data njU8+I5YdisQEHfhpVkW24nsigjHhiC9TKnau7qPPSUd49gmU6tH9DbfmT+YD9Sq+MeW4MdJQWvP
# data 0x7YvMfunqs7NVrfZdwMTWiYlvKmo/Q1qfRFlLp0hmvpXNa3xq4PncKzfY8t7zxWSO9xP+c56+J6
# data 7VpPxS2OCwu9LO2pjXycHjT1omKaml8fSlCCp1rKd34crlX5pwSNv3Df8lcTeQRJPI120coOBYY8
# data tnCP2elZ0BTfqIZ+3XdW7Y1OahMeWifGe9pdeNvT/oK7Z5VhqmeFgWbWKq6dee708z2s+zOHe18f
# data FgPhFsaAIzTSHM4/Sg1yOX/fss80mbeXcgyP2OkXMUKxin0V0xau5dCzSeKhp3nE6Mpgvc5Nef4r
# data s51vwfzlEi/NbDuiHTM6L8h6MVzrFmK1nL95RcvUz4YIobdE+VRLVz6tdiQ/6JbSoT7I7sv3pC/4
# data /q1j6hGX5e/KZ8DLc7107nSWVcnWeroaOOmt/ceWzx/Lz2lpFPlbDRXmzM+7dzFQKh/1WDmu+9Kl
# data 0+5eLoYEr2sXNnsNv7Ae/mWNbvKFqV6cYa3XvzvlvtCz72NLCfq70Am6qZrFqNkOXucvKMpWWD18
# data R4cMne/HMVb6+PHjvgsmTYJhzpgfrkEeF8WNXk2drh5fi04eX4qqW3aOtfP05wfdcnRR3VI4fcPb
# data T18oYfU3aMtjl8gXd7FyLofn3enkTtLfGTmE/MLOKRFcsaLuasRtPfPaYzhydw2dFxid9SVX/LHX
# data xdNjL3ATsqyuQ+lUM+VJN95qeeGmO89J/c6R/krP1poQ/hBfIva1fKVj2b2HcVzev0T6Wwef3Ukb
# data Ftit46jE4fz67rkKBfWnzrIOGvqVqAD82R0H36BunaLurm6u0/nQ7ueYkmow1ECtwUM/EYtdWfdc
# data Ft49RBna/TFTUakvSlFjMGoMGVorOnqsFJ09Xhevatn4wlWjRTpPaxyfUWvHm/Rs8phLpD2LtZlB
# data I787pT+uJwvHqY5olV6DO0dAuyrLrZbqm1r+K7NyGDTJagVk5dojJ+gNWmdJAgOf4+Fh6YK1I+EV
# data vDU2KJTljoYVeWype2g3zu4b+oLUk5ekK4l4dv8jWSLfe5gUNPNL7kVKZz2iZy1unZOlE2NHgPZX
# data pL9SkGSr+wbqfnN+8Vg1Hx5K0CzPLyUJfP/RNGnHlXVPgjfwJ6nNJlub2Whzrr/N7IdpQUM712sd
# data Lkva4GFj0CeAuGnrQ+Uxg2FZKgzl4gueZwzHpFkFTKETuuDpXKSZyvg/tsy09e6K3m9L+mTwQ3dP
# data u04680WqE1gvfOjp2Ml5sLzfeEyxnYEb+fhf4tueyk4Fct/xuCN+ZVXp5H5MD5KC7KR+rj6w41/w
# data dIJ+CJ73O0MQr4J+Is009OE5kXV/r9ykfcer22C1FNzwls60expSb/qKe2lT6EWS3GDCNaNWxavJ
# data 6vpKOwApbLLVwKbcM7DxPPwwq+XPNz43Mw1iaN7tedoXnsWz8YryQbdUjr+3uuZYLc036NSmAJ7L
# data p/PkmGd36IVLdDpT20NFcUXQ+c47WodeZcghLTdT9vb+IsqnNKfXukmj0mnFwVo6nzAFv+8aPsPv
# data 2wY2udvAVY8FN/lCRtJvSN+T+dG7qMp58gnAlxGPM6/vOulk9LSHlP5nJ434VadDQd9YBlGt75tH
# data eHvMfDqBjs6czwEXD5W4+Euroy59nvN3i6Dp3JycejmO/maJovO1COatID6cPv6yXa/Tnmkhq7Ts
# data hXuXyuepvlX1OuVPD9Fof5TO5qkA39/tnAksu39U8F9Dg44ZXRR0vdNf+zJP2pL+aqEAzqNT7vrO
# data cEuvfYaHJ2xdkPOdNeAQPTtSdcq0kE5HG/8nKxtKJ00HS7SguPOmYV/QjxeI469e2MwPdffEeA9+
# data fKqYzlCmvwKkWgQveCaiBfDkxU5lMXrw/afobnyjK6bhWZ5sXdJjVTHH075Cmykm4GljdwOdxpNX
# data S89/nm2S/fDuNuZ5/xLzsRik3ZEVefS9Xud5s3J61+j1416dcu3CZK2iis6eHhXCnrda/nZddWuB
# data dHKjyhrwkdWS/6OKdwh1dudOevLcfqvlg+tKXq2l0165Ijblr4ZhiWzKnzr9Q/8kso5F4xw7Yuaf
# data 656QlB4UcHtk0lNBdMoBvaWj70m6XXZNqfzs1nNKVZnimnI47KTiIM86au4wXe21Tz5mHUHXFArP
# data jkPXPompvZY0AE4CHDgADgTMDYA5wJ9ED2gfivYD4CTAgQPgQMDcAJgD/Mm6Ae2Xo/0AOAlw4AA4
# data EDA3AOYAf7JsQPsAtB8AJwEOHAAHAuYGwBzgT+YOaO+L9gPgJMCBA+BAwNwAmAP8ydQB7dVoPwBO
# data Ahw4AA4EzA2AOcCfPDeg/VC0HwAnAQ4cAAcC5gbAHOBPhgxoz9B+AJwEOHAAHAiYGwBzbCgfM98V
# data kQ79hR/ilE9vPadQ9yi6Y+Y7St4K665vIh2mbHhs+eJRm8k+QNHL7hxG1B4zX9oznsy6X03SXeVc
# data F3QsDFo0jnU/l6RkCzqCgzLBh+MkPvRIqutJuY3euw9hXBpBdYhdUwwDH7L9Nj6sk/gw4Bpjnh1H
# data rn0SVyfxYR+cBDhwABwImBsAc4CJD/vbh9dJfNjfHnDgADgQMDcA5gATH/a3X1kn8WF/e8CBA+BA
# data wNwAmANMfNjfPrhO4sP+9oADB8CBgLkBMAeY+LC/vX+dxIf97QEHDoADAXMDYA4w8WF/e486iQ/7
# data 2wMOHAAHAuYGwBxg4sP+9sPrJD7sbw84cAAcCJgbAHOAiQ/72yvrJD7sbw84cAAcCJgbAHPKVmjl
# data BR0BQTHzS672pWZ2MLWqY9nV6zEB3Rx7wp9U1wM8Ktdinn/siO5mAY2wUSyAda9tZJN/kvi1/hf8
# data +mFTLHi5Hb2iZqD9ZccO5jmW2gbKnD63seqWo+tms+pvbLLTJeY1+hLrnm39zqq6/J1Z4UHv8AcE
# data hV0L5JgXfLZunwElcv6KoPBrwcqY+fKddT/7HzWelA0ZUNbXTtGwrNuRWS3rzYo28idyggbxCcBc
# data xRMlHA7O7OD4DV9Clu4xrwhDQ0/qLeYdZvhg9PFbatff31IPrgtQ9LjeUvTYW12C3XsG3w6ZF3xV
# data oUQPilfory7xzl9y6vprjirNNaUdQ0016jwVXBvwj7plV9coavmgq5/Fvu3ofPnoaKoxYdTmQG76
# data vFvMjv7ii6MhPwg9OXWfp3zKudfJRtn1DH40ocf+p8BrdtzEHtcHIVcHq0KuuqruBthwUtr12N9W
# data oWRCj/JO0FVXxehgVY/9nXOjw64puCH6P5jZPPKS6nu231L7FYqne5Lv0bzULzLvPdI7KPT35+lv
# data z9O3xHPoERUuF9t9qO0+yXafYbsrbXd7232E7T7Ydh9ku0+03YfZ7p62u8J2d7PdnWx3Z9u9798r
# data UzWbX2WTwjbHzGY/6DJx7WI3WzrY+xFx2oSIWRPjnCZucDLWF5uLT3161qhvM9bWmw/WdTXlOFFR
# data nNPGhMhI3J3xwwY5D3JmC1atWj514pQ49cQEFhwdFa+JivdetTVGM4upnVhYwoaI6KmbYzSb+stW
# data hEVtosL1W+M11Mh7YsLUiQnqieFsYYg/WxMRtYm9GbRiIbuiy2E3W9NZV2MaXULVfmbKqaSbufgM
# data E7KSmFjYzm62lTDjvlpj1S4m7DwplhxiYulhugnJlXQz7twH9G03MaWKKj4Bik8/Acz7y/uAYwcG
# data lKTvMFa2M2F/OTU1VxSIaSkM1U2HdRjxNIqBXYu5rEBqkr2HbmJ+g+nEDiHjBKWENj0TM9KEo/VS
# data EVK17ZSarV45b+XKkMBVgXNYiGaD5o04TezCkDlMqwnboIlVz1G7B0dHvxehmaWe6DPNd/rMOHdn
# data 5u29OSEuItw7Nixc470lOvY9TSybuj4iamqclk2MmzoxzidiA2gcEb+VTfR/EdSN3IArcgMTctKF
# data fD0z5jeJrftYV2u9cCybic01RJvIiA80bMO7TN3VmGdqz2Xa+PiYuFlTp4bFRPisj4iMoMsnPHrz
# data 1MSpWzTrvSOwjLEbgcDULesjpsZpwmLDtVPjseBz5fQ6Ss/5AIhET3pPsxVYbpgzMe5nvcq8JvUZ
# data mRAVNjUuYdNcXOviwjVRmjm2bpAx6f2BLaMjqG2UJp76mLo4YUv03Kg5fpPWx+LX5rhNPx8kxifB
# data J2qjz+aITQk+4VFTY8KnxmriohNigXZcdNSmqRHxms19yH/g5+M7NyZsk2ZpNLqixMqIbZo5MyfF
# data axLjB3Yb7rPV5/33JbzjYiLDI6MTNkzdGL4pwltags1hsfHroxPXRWm2+CB37sbo2M1h8XPexXhE
# data iIEdEQry4D7vJWyKTpC7ROY62+Q/mCYhZEMnTkbnv1BTYgcfvxf9pR6ILrY5bQKZsFpzpcXw850U
# data GbE5Ih59RG/cGKeJn+M7Ke7/opv/0UtY5PqEzfJvb5oEAyEi4uLBkfJ/G2vSYGzLekBq5L0WvS0i
# data MjJs6gwfXzalH5EtW7b8nOf6S/op/z+QZrJkyHhjALWc8t4YFhGp2aCOiydyynnOLCZWszEyYpM2
# data nr2foEnQbGA/q8w2RsTGxa+LhSBuZYTJOimDRSbaEmGREWFx3piIWLQdU/nlyPERmzXRCfG2MUlR
# data /rIGofczhH5WIT42LCouJjo2Xr05ITI+om8K4dEb0NsGZyLn5k0yOafGxEaHT92s2RwRtTGaOb+m
# data 2Rz4AWqHrY+EinVeuSUsho/VIIkCOeEcvDlMTv0SJ1mdeAMvGhgLC72hDguPh3aQRg0I27we0hSd
# data EEcYOLHpzI95v78xbiW0ErCIj2ZzpJUBGB4dFaUJj/e2EYLUVliiBNmSGzEhYmrm5+/n+9I05h3I
# data vOezqQlxsZI2C0+IjWThERtYDHBhah/vdUztDYOwE1cmriQg4APC93GKzWoJeflC3kn590Brxahw
# data IvW2SUOrRubrSdugN1lgUHDIPH7+goWLFi95bemy5a+vWLnqjTdXr/nVW2HrwzdoNm7SRrz7XuTm
# data qOiY97H8CR9sSdy6zddvmv/0GS++NPNlNnBcRiOy/93sfw/1pEMfbxZFvbi7s/XQo4yELyoMxJMN
# data sdjSCnXOhNZDNoUtVlayeK0GFcA4G6I3M6G6wLiviYVriXyQ1YjwiLBItbTgakkxP8mUQWH3QTED
# data XbbtxRBC9VEG5mSmthZ5QBYTGbaVbQiLD2NQomBJRlK+lDCKg7nWxC4haQfjxCfErSMuZeDg8PdY
# data uGzx2ZOZzfJ5waYc4uQ666hrGDEJjXWb0TbSlt6QEBsWHxEdNaC1j60okoaztdAAqc1hEVHriGX6
# data NANTD3J2cl/7/7iuWIb1EcAy3jYfKGVGBklSad7eRA9vjKqJkqb83+zX/5/Ro0Zx9AsqXpqr2ltt
# data GysCah5m//9sN7UzoFfZBs0HEeEaomQ8mZw50Ndsos+UuKnvx/lEbo2NCP85BAu6hZEsAvNN8VoW
# data EbcO6vCDCORuDIuMgysQBm9iPThpS8QGlNPswqHkYqaH+Uz39ZmGojjNG6A23SWyrwfCCTFv9Kek
# data zD5XJSwuFgosLv5nGWGR8CGiiLIfOQ0itwZWXYPuvEl6vDfH+JMSAX0jozfJvk5cQgwpROjmnxcM
# data AGkQqfNf5JN705f3gSY2YuNWb/IKvPs9JW9viS5xNl0IPRUfKXcQrtVs8CYlYStCprwE3mRANPFU
# data /t/yvDWJUJxPSvpb9ymdvpx+iw4z5kuMJd1lDboxYhPz1rD/cKr+r/2zJ/jIZOijRwQQ3qYNi7ZN
# data 3Ji6S9h7TKjKEQqKB1aJTOirIew8JLbsMeam0ZpqYjdRz1IJrH9C1IZ+SBsWtS2ir443Rt64USKs
# data LeUdD0tFxRGJ+C1FCt6StNkAuks+BVmBuAF64P9GrBm8d8n/bskWUhuhIXcZ99aTzoNHDy1nqi9n
# data po5CY0aWsaCGmXV9KShG+M03W4uYsTXflpq+mPn5zvRdzha8Tq2NjanUuakmC7FUHq589hH79CxT
# data f6SW9fBrbz5Jb/6AIpb+/P408sXsduFQvW2crv4RjSUppEjDNVDlYkcLefHh0VgUqGIinKlmr5BT
# data yUwnj5uS2piQcYoMAt1aa5hxb6FYnomKZMWhXYxnz6KECe2nxN01FBKYiyl4OS2mnGDmPWVijkyQ
# data zFZbylh1mglHEV/tP8bEE3uYkH2WmQoPMp8N0QlbI6I+iN5AbNcHyuknKor5UIQXvgEFUZIFWReW
# data AHUSF4PwZl0YQrtdsOTJuCfhOsiE3HJjaa2gq2DGA/u7OnYCsKWE5FxmLkwXju01daQiVWdLCVWF
# data Ytpe4UQHUhV9qdZDQtVxITsTqQahqpFS5uS8rsY2IaeYmbefMDfvt6XE+grjkUxmLN1tPF5tbDjJ
# data hPQCof2skLUbDJ6BlCm7hoLQ6YvVCyK8V2jiruhyCZYB4/5DxqyDMufYCrpLc9JwlXnjVy6uA7gq
# data /0u9/5Ilbj9szMmirLpTtqx+vvw5LJdjJaWoFuHc2XJbHEeGWqzPR8pYnszMaVlC+hm6mY60SYuc
# data toeJ6XqxMhdOq1jSKpYWgxNyTJnHTG0nbSkxdzsTmuqF2lxjSYbYUv8E6GpsZl3Np4WaHaCoeX89
# data Edpcmmcu22fLRh0p+6geUbfQkcJM5TpjRodxf5Utr6vjMAtZZC7oMJ1JZV1th8SSTPm3sSS9q7ka
# data SJm2N6o9gbC5NQ/cN5mFRGzbtlVNv6PVnqb8w6aa/aadjZMR/pebOtKEnN1oYz6y21hYw+b7zPN5
# data zQcLbVvUrpYW4ehJ4VAyE/JruhoRqR8tMnWUmFPaTMeThJJyZJkazjJj3WHj6Qo2f95rT5rO10bH
# data xas9xd2ZYk6dkFYzmRkbThlbKyArYkteV1seWxAW9d6kqPVxMbNfi4afvZXNmBa1Qc5YGQ/XOl5O
# data r5I8siWasM1hcL8jozdEhIfJJZ4LEhAYamx9RCROZq8Fq4lzj540NYAjidy6rrYsY1qyMT2XLd22
# data JSJKbW7ZbjqbYkzPYaZdGfhhK8K2yj0Ew82DO80W2nBIiI3VRG3QxMpgCAyA5wrNZlhHTazGhuc0
# data X78Zk23I9JVNZisT3ouAEJjS9wjHj9qWja3WhGvjNJFy5fkYCY4BC+nr/c3o2C2UERcWZWzOgSAe
# data FTMraS3TTonQVF2NSUJttnAyg5QrJiXmHzRWHkKhcFYvHD2FVaEqUFLm3AowUjPYXaguNdWXIjvD
# data nLbLphW6Wo97dzWmIMN8vBBFO/Gzdm2Cr++0F027K4z70kz5RTYY4mzKOkLibEwtw4+wr8RYWQZO
# data s812CbyByd7Bwave9PabIUuNuSzXnJQnnm4X2k7KOUZ9mri7VigBzzdWmIozmXiy2ZR1mPgtdY+x
# data tOZma7pcAD692ZrBupryu9rqiNfNxae6GjNR0bj/jKADrs25xv37saRYzzqhpsmYAeZsrzHWtRnP
# data HGdEiOyjJGutBdAKQvoOc1G7WNwoVMMXTy0Xmpq7mkpJWGCKwAldjVmmmmPCjixjSh2GEE7kCuUF
# data TEg7KqSBRIeEY2lMOFYGEglHK0BMSaEVH5CEbVeJBFWfMRaAqCXlkKGuxiraRQNdhdNJVCpmJ4sH
# data jyBvp3DkjNispzxSD5lI5ew2lh4jw28sKQdRjqqBqFQzp1xI3S5AfxN+LZWkBpKPdDWlY2lBAlIJ
# data Zt0OSCnxRHpTX5MTOcLxJkLM1FCr9hyYKUk+rZsuy6yDVciCfIMn0hh121yMUYTaImPJKfHgMVo0
# data qLL23dDuqFgmNHV0tcBipbdgglSxI0Vo3kuEysmibUMh+4yYXEHmGlSFuBmxvpiY0HocM8qERwAe
# data xZqDNMiuNJ1IMmWfNGbnMOPpw2LKcWNSKzCFUjl6Al12NWfK/GWqqZ8MLt2BHxHWW9x7yrRru2mn
# data njgXa2Iu3s7MpXsoAwJsLMimfCG1Xsg7DbN6CKuEiRgLaSIk6lQIsUgvZWJhG8yusey4ecce4Ks3
# data pR8wFhwTT8Cw6Q4K2Vim1Nqu5iqhOdtLaK/Gj6n9iI3FQxZJRBSyc4XjyWDIJylbhX57MVke8ERX
# data e594hGg2RyO3uNhcWmY8VgS/xlYAjTEdUmdsOGuuygcZIJL9ngo1qDI2NpLTIhTXCqltXU2Zxn2g
# data +NF9wskd5EPA9bJ1BOfeZxpa1O4QdhQT19ACldSKxQUEmHLajHWnjCmpYsspc/EZsWw3M+YkGRtS
# data bbf+KcoJMicwWxLPFNYDLdvNVm3xqjdRJu92TiYhlI2GEZLQ1gT3pgwpQhXsJSt5iCdxhfFsgVFf
# data 2z9z35fkmQ+Y8M9qENEkHMSUg1hpY0GesONsH60z0ozVDSgqbyHdRcUNZ//3LH5W3tfWVLJfzChm
# data ksxmQovCczUWFv3XxZSVpU0XdjXnw7gSVYSO/cYCyMlu8JBQnuYF/haOp+OHxLKm1EtoOg215iUT
# data z0s83iK06mhRclJMh8vBCl5C9i5j+injkawn7OBPmv1sObRgP13EykrobcjQf+IC8SVFIsuCmHdW
# data qnAWYpKaAesPFjkBXhfa4KPkHwSzSvv5ueViZSEcvlNQFLLFhroAgsYz8F4LMoypJ0iGhGM0C6Ou
# data FCxD/Qh7donNJ2iN0/eb0mvZtGk+MtKGUkODLdVhaDecNZzG75ZOG4cbWg1tPyuvMzQa9Ia2zpTO
# data 5M5dEoKVZcyYoetqOUZimw/ldCxN3H6GiTkNYs4Z02FUOnbGnHoq+oNoYieqJJXAWshsDhyFjoau
# data 1lYhtQoLA3NGvF+bjYUlKyIcg5NKxlMOVYy7y01ZMKnlSV0t+ZBhSEUdNW/MgoWAdoKxze9qOQok
# data +kxfen1X20nheDUTkypQrauZRO+kuSUXP4xW9EQmXArKlo0JdDgcKQKMOh26xtDMnJQm9V2dCa0k
# data 1NXCuSwTagtMNTVG2HaadHWj8UAFM+cXoi3sFoxWV9NBGUTXWCo4cX2QXG4D2w6BLWpaTemnhDzY
# data kpommx9wrE1MbhJyTkAnZBvr9lKhTXvvyTSltAFRCklzy6icuKNtj7npKCM/oySTNBFkswT2shaC
# data VyNk7Uc0BbeNEROnV9Cs05olfazXQ3qMhTCpqTaC9fMoE6syJB7LNNW093P4tBlgMvKAsyA5+8S9
# data u4Szh2FP+7kd8mxsrBErCidT5yRp7dXmHc3MvL8aqgSYkb9A6levN6ftNuVWmHYet9k88BCZVBAe
# data YeZeMiJwzVEEh7sOU6QpFxYxrI+QVa8mhd6yw1yyT1brrbAau0w5u2gcWl78LqnFbxhZMBI814pj
# data wpHaJ3VzzcWQtmKgfpiIRgbc1NFG6KZmSPFSVp5Qm89MKbsg6JRhTDlE1tl0Jsm4/6SUUVr7H94V
# data KaqMTLGlbKBfRZXF3dUMqAg5TcRblFFfYdKTEYIjnkW/W45RNlz5ruZKJiRlY+qIU3bTglefkSKR
# data DMh3abZwrE6ogkZP301SfQJog3DoIq1ZFiQSnh2V5HIBGZlR8FvI3WmqySBjKgudrBxNtSlw85BV
# data ZNoHrKBgDpRgXKGjgMSB3O2mUvnHNp8+o0Fy1KgTqov+M19IO/yfitx4KFci/f8q71P0tMQpdb/s
# data tAV4pFOUkp4ltO//r1asq6PUuPMo5vaLtuSy1NT/MrP4AGhqOgvS7/xFEYnYnl3kG4JGkm8FVpdM
# data cEcBCVJ7usySv2xWuhveKYK5ldGRUHMw+k05sP6/qCXux7hlQmM17VBXd8ily8Ni4/3kpJ/fVPxM
# data e5EZd6VBZM170iUFC39J0onG04UMXj3cWCjcdlqdxlNYKlN1LTl8OTsotCAxB1tADsSMJki65JQ1
# data 014FfAgYYpJEU22S0JYHBQOHQi4809VyBBEtSXUxmL26Q8glZwWOCjMWHFzlN80fK9Msr4OkEbLg
# data S8LvO1YnOxnF7ab0EmPhASjfI/Dvweh+L7/8ElEF/r3EWkf1wu4WctkllUoyLeaf7mpC9IOfJLUn
# data FZHC3U0jNB6FOyoTNQlSkZQGzgTZ4UWTmdueLZW0APGSYtJxgMTdGUI63KwdWbQ3VJZKrF97hDhY
# data yEqBXREL2+G9kV/fnC8x4Y4s6PMnOu1FMgcnK/+rQsNKCNVJkkKjlvDQahHCNe3CMEJVjjlVT3E1
# data 8c3uFtPZ3JtosGdXv0ZAjqmjGNZIaGqBi0jbE0J2JgiP6AK4/1xNZGfR8uVI8rnnoDe8iZcHbjX8
# data d+yOnjB1HAB2sltEDGPKaDaW1IDDBzipiJvgtiC4AQPZornjJWQjjpfIMd1km/jLYfYTZ9GGWnWG
# data ubTwZ1nGpEyJeRCU7Dhri3OID5vBkw0Dava5a4RxbgHRBnYc8Z5YmUt6puk46ydWnwE6XUf6uQnr
# data LNllsmFSYqA3/nNcftED8UfaYcyj380qMxbuN+dVUbghnoAP0Px/bq8/ZcqE1T3bB1eeMBfUCeUl
# data +OnzIluzyNlKz5EchQLaToEzYta3/sxLJfHAOk7zRTxGFl2OgFMz4BLOMJYclElvW7lfIkGxzt5K
# data RDPM3NxiLtY94dZ+deHj52c83WhKbZeEtUQeRBZnsbjeuKdKBNOnNg4c5j8n20+cXxIPNXMRUwk5
# data 9SYdBGcX4BKh+oipvZ0UlNjcJGXA+yhEoAkztYMiTNgeKeAoLTHqD/YtKMwpnJh9OU92J8h76PeC
# data MQIkxFy043+T+4kX19W2w7i9Ayto3tsBp+UX64hY4ICYU0dRARlQZJACyEphpOtgCdNOGXef8KS8
# data ylQsTmRfM7F9p5iyE6FKMjAxdTRBI5GsZ2NexpQm8uAadwqNpZOf1PhfFWg/p6SVXs0hwwFMEV5s
# data T+ozIXBWj4Fu+oPQKoyCdMxD38qMB+vgR5Mrbao/iC5JbUNHGg8nCyU75JhEso1VZeTHkJo+IHTs
# data uNm6CzG/sfSYsbhe2HkIXgR4CgroCbGMZUmQW9OuJiZkphnhz5Ai7thB1JBe+SnLMzaWMuHsWYqd
# data f8HIzLg3tavpsKRhC8sRpIvNHUCv1pjZbkreQXNAVNPVWEspU3st62o9gC5yoGlYv/wwmnB6rawd
# data pAEkb50ZT6eTq3K8nSrIcYw5KYt8lpw2ImBGmtoTbhZtZyQfoW0eKUilWqVlk6k1PETakjbVHJNt
# data hrCjUHJuTp8wHs4VysqFbMx11374UsbTh0mnkQMul8omqz7T2F5CTC5C66aUwO8mNNrJ5vXZzPpi
# data 8qPbS5mpqpKUY3ouujiwVzhaTxsj2bnmkgwS6LLjtBmaKrTp4cjAXh4znjlB2s1UC8I1VMNxpQBB
# data zIBIgU+q4IoWwriWymg0nCVHmxwGeH0UTJceI3cJ3ijQk0LbeqOeNmpPkptekiGbbJhe6c0lObzW
# data FSHeE0+eZebUPeBssThVbdzRbssTkzoodBBPlQrFO8k3JMLtBEboY8dZof4kOd1SQgrUhf15pvQm
# data iJYUWulOCa3buxrL5Aimr/xMqhSMSAsnbzbDrcUqk6qG54mgHBGfsGefsPcwyLGbcG9DPNrGxF2n
# data 8MOkeJhMDMjZmGrcJ3vl4u5MYWexUJ1NkyXfvb3QXHeANucRKD0p/aXL/bNAuk+fNLcb27cLcGHR
# data Ca0mOfw/1/jUX36Ncf8+JjuVUkZ5CQUiQnY6iRR4tew4HC85CiHmos3v0g4EBlI8rdcz064zcDQQ
# data TJG3jFJThuTsyBsFsp8N9jE17JMKs09LJnZ7h+SCy4EN5UOiGhAIpGRLMrdzpyzbxsxWMhgthX3V
# data GioQDdgUCgJIIgwEg17KK9gNZ6oW7iZ7shu6sxycQttlNv0sx+ZweWk7p7WCieWZQl4WhR8IDhDN
# data nupqLDG1ZzAM2L9bTUIgth+FB8iCEyLjE2L79uajP7ClPJcnxGn7Nr1X0lPOAbv3YsdBY1uaeX8L
# data EzJOyg6oufAUERIcLhRlM1gVY2mHpNf6NnJlYZRWAVFqdZ1RtxfWX2jXgW0R58CDrod2pBb5CMWS
# data 9xnTCySnLCed7Gp1CUKoZFIx4KBWnc2ZlxdCPLZPKG5DIH/M1FFCk5NGJRthSjkstB037tslRaHH
# data k0hIUsuNmR00IGyrqdq2lUSbYW3V8Jj+0yZJ/nw/DBX8g66EOEjebEe0nVMDHjGVVdDClB8WWrN/
# data 0JWy/gbi3lRT0k5IAjqCUqfNg+YKeVBwvTkNtNpZZazJZ8aiE8aCE0JqnVjXwkjFZuSJLRJDSe58
# data naTm+vPlvbPMbDiE5uPlwVpNVPhW8vbpOVFZiqkjCRycYqpvEKrbyZ0TkyokcT5gKm5nZKOzK2j3
# data +UQOIwWx4ywR5miJlK7FD4H0REt61IAf1v/QgZHbcTSblOMBeAwHqASyQXaZ+B76PRmrl3Oiq7mI
# data nrKZk/bTUxWpO9PZOmbKLQY3ijmnmDG50ggmNO3JhGkQtnesjIre4rOIkZFo3kFsbcorNZ9upODE
# data VJMkpOptuzGm/MOIHMzFqbRPY8o4ba4oMJ09aD6QKZW05wilR9mKhSHz1MtWqEMWzgPJ0uqMVS3E
# data E2TCTfuK4VCZao8zIfUM4S9tcO+DVhAzTtqIDXklbyfvFO2IS9s4Ng+XmaqPinDt5F0O08Em8zE9
# data 5FcTKz2hy2mDiTQ27TPW7WSmw/vNSXnCzgPzQ4KZvAUJ2ZY3JdFLo0BPX4+ehA4TUivMKeXk5IHL
# data 9u5iCCbo8bZk1/bK+wdMrD9kLiuhdmTZAzdrovo80Y4WRJ+zZKif5SZTTTgGpp2NjPaWG85SBhaf
# data yWtOUiNt/xBm0DwYHB4OPW8g9+NoNjl5poYGY0mlpAkbGmg/hZyc6lpSp6a2FrIW0JPZ+VIYdnA3
# data 7QbV1jNTxykhNRNGgvbvbFGd5FAxsy6FwqXqw0L6HtodF082U8BSopMfhJIeMifnIToQKw4xeVuD
# data iCkHseaUXOOZ48Y6UnW7pXcUpHCGNsjEA5XgMVSEW5hSRcikHSba0UKiGHnwkSQPtqxQgg6fscUz
# data XR3gzrRcWhIKYqFKd+y03cAzNWcpat2pF0tJ2fcnJlMTkZ5DS/v1xtN1xoYk6LyDZFW7mtOlDa28
# data U/TYDhOAw0UKvmw3fsgzgm78VYIGP5K3lAS/azc9CoZqTD3RpzsRbh8utz0qonlIHo7McyAouFF6
# data aJKVRB6oULNLOFIhb/PZHrgZsw5KLwAUppNXXnCMGNF0Yg+RuLAI1pxKxNwDEv5tpyTo9B6aNhwH
# data Zi7JgnBSLUF3EEGBHKxLrUr3YCTol/1CI4WWkpKtkpTugUPCyRPiMbQ5koQS04lkZj54XDzairiy
# data b6HkLTCwMFZTegi3v4R8Blqk7FNYatmqwhUtokYYsKvjMOJvJp7IlB59H8QPI+UFFQ1mRiPZpyMC
# data bT9oOoE2JyuhFYxnipkxR2fMOMPMVdnwbGlmppr9zNzUgThIeiAl6zP5fda+d4ls4PtxtsSWrbbE
# data e1tsic2bbIn4xL6iTUw9daqaHtvS0yOokyqkU3CvoG8ONJvV4ZFhcXFz3G1vPLm/St8ihFQypmtB
# data 4jfs//H1nonrXpjj4zV1ttqbXiy5oku+2Zp0s/XgFR1+F91sLb6i23lFl3lFl3NFl3uzlR7afnr2
# data ik53szXrB13+D7rjsGKwUz/oCn7QFV7RoQN4DLoKITmXXjepqpBfJpFfH6G3RUr15rJyc0W1WNhq
# data Smozbi82nTplOqkXk44IR8uEkj3mpN3GwmTTkcOmI9lmXaGgyzQnbzfvyzTvLzEXttHbHjvOmPee
# data NZYnC8lnzfvyTMczTUmnTfuzzC0pxmN5poIqc3uWqfCgqXqnoMs1lReYTtWKyc1iw3Gx9rCwr9p8
# data vNKUnibUIk46LdanCi1HzMWnzaUlptwMI/CsyO9qThb3VogZO0zHTwm1mebDBeakQ8baI+JZ8H2x
# data eafOuO+s2H7SdLzZvKvGfDjb3HJAqDluSt9pTio0pp01VgG3PKEkU0iHcSkzVecJqSfNRS1C+y5j
# data VY6xvMnUstO8T8foKWBpLclXVaH86o38sg08Vll26NEjfnIqSVxr6k01pcamdnrSU1xF0rv/DCmH
# data tF3S2wGnEDaSB5Fah5iYHux07JAi35yu1qPm/fUwP8KRWrKD4NsDFUIqOc5CNgK6AigwaGNTLUSu
# data GX6dWK0TsvZKu1y7IRrC6SR6iNHUQXstpWhyRmjb09WW19WkF/NboAqlN1ha4HDCYULoiOgP0mXO
# data O2PcV9XVlAGBgl8OcaWnFNUHjPtPwLWi3b3dO4zHWiH1tPl4vMVUjcDlKAljzm6E9cZDuaa24/RN
# data yYfu0tv+7rNYQGxY1Hv0RqH0lqQTY49t//rfW5Xe55Pe8pPeoJoavzlmamSi74ve0VGREVEa+Q3K
# data qfQyow+jFzqld8DXcfPYHTaPc2dPcaO51zgdG8k03NtsCvuYs7IhzJM9YCPYrzl/Np95cpMYzyrY
# data 29wwLpKtY29x99g27k3mzarZR9w87hU2n/uIK2fp7Cb7gu1iQVw7+t/KLeZiuUT2OjvObjETszAt
# data m4T836HGHfS8hFvGqTFuM2tgztxd1NJwiZwnW868kCplWrS9wxZzO9l6jLgCNedwPJfLUlkUelGz
# data BPYXtgyls7kKdp85sxWcHf6v457F7+NsHoviMtivMB93lsHSmD1mcpaNZu9iBF/MejVbyr2Cmncx
# data n9msBj0OQdu/sHNsLbeNG4Jxk1kSs+PeYCuBRS7KFwOD1ZjNmyjfwH0M9aPhnuLmc97AbjQ3Xuqd
# data 6ODMNrKvmQP6fJabBjq+xYIYUSgQtNqOli9xsaDQWE6D8Vaz7ZyGXWKvcF+zcC4Y2GSzq+wocLDH
# data 6MuZjr3MpWJsT5bCtnLPs0JWjh4/Qi9/xrpsQMlrXD0osoUbC/oWsefYd8B8C+gxlM1gS7GGu1k6
# data Z0GrcM4Lo5VjJZyA9x22EuNPwYqeRF4y5rQaq2dkbzIFG8wimAtTc6+yHcwffa0DxmlsPNvHslDn
# data LuaWwi3iGlkcVrgHPSQBy8Ggw49Yge3cbNBtB9eFtTrN3kCr9xiN6gga+3PDsbI/sJeYij3PnsHq
# data L+EqwQsjMcNkUMCL2w6+28nWgJ+cuWOY/WJOy23k3uAmswRuKfcuy2OfscXsVc6Te5ubwxagrjP3
# data iNmBDrVsCVeGewRbxY3AeqWD5qncWuDyHFZNzTLZefYO40Cld7k29PIpcwRH7Qa1IsDJG7k/gNfn
# data Y/YjWCKbjHmXgD9PIGcpV4VR7rBkbjK4LBhrmsymg+svYc4rUH816JnDPmIBoMsb3KucCjMEn7Jo
# data thn0C2avShxkBQ1TULKAW8VtZZvQZy248x3mg7xRnMjMoNAwjLMJ9QuwzuMxq2fAO3mg3nvo/zX0
# data +RL3OncIo2wCBi9xtyG5OrR1xkzHYZarwcU3wAcW4D6EfYzxytkj8OAGcNFirplVYS4fcf+CHDxk
# data Y1CWAR6LBSc5gy8+Y7/iPmHH2Grg+BdwzgrOCXU0EvWdmD/m9StguBp8sRV84Ql5iMBKlbDXuPfY
# data KlaK8R5ivKHgC0/gN4QbB0n5Dcbeip5cwH0pWM9m9jeM5QyuHMniuWxWxzZwdZjLInDWfPBRGwsF
# data B+nYY+iCLLTLYD3gnaWQ7XLQ5i2s91isXTnbwl5mG8E5b3M7QCEvcI8nuOEh1ukpbhT6HAdKbeAm
# data cCsgp2rkPwe8VoPCU7gQth9ymY4VfBWpreC5BM4OWiKP+UGuPNHqaaz5++hvGrRHMPpZjfx17B1I
# data qw7wK+CRLcDgVYweK0ndW1wTpKuaBXKh3CpQ5z5bA15cAq6PBt572SRI2VaULeY8wJ1TsfpbQNO3
# data OMwKevDXoOhfAa/jZrMu9OuCeW1m95DTCRw3cB9yG9k00CaWGaBBrkKXJLI/AP8I7jWsRgTyd2Ht
# data VrMPQc2N0Bp6rPAlYP8ui0WfVeD+34HLt3LvgKrr2HtcHvTVUu5NUG4dx7Fu9PcB+CqYC4VEGKFH
# data OWjZEsxpFlvODUbdrdAmxHffsT+z9dw6dgUyS5zzV3Docu4D0GAkNHA4+n6bm8r5Mg5z9If8LwZV
# data jrKp3GbuQ7R+E/L0HFZ2PPRjOfp5hgvCPBK4fOiQ0Vw1nLiX2HTwxwvgpCFY0UOQC4GN4D7mLoJb
# data 5rEjGOt58PsuzDAc/fwNPH8IXLwFNA6BLgnlrsAK/QZjx4IT1wC/WO5zdg1pDfRPAfp/E3qFAz55
# data bBYbxk0EJ3gC5zS2EHzzPHsfJVFYuYuQhizwCId1VqHOFGjrO2wMpOcGqL8RvNAECVnIBrEw7lNg
# data ex3S5MF2oo9KjB3HnoXs/ZoLgL3Zgd7qQK0MtF8KLUC6ewf6GAqb4gz+eh+zeQaz+pgpwMN/x//5
# data 3AOsWzJmsRLc8jc2l1sCqm3kDkD25nNnwQ0b2Wbw3QbIoQa66hF+97APkTOOexc0WQeeeQ/UWwec
# data t3AlkJs7oPxWzgHcuZK5smmQ622wM3uxosmAysGli6GVksDxBwAHcWuhxYIgv0Ogmf8CiXieTWBT
# data 2SHwlB5zWcXNx9zfBjeEcq8zDTALYflsNPg4CPxSCP1kQF44aNcMvh4F3vsV7p7QKpvZP4DrSPQ7
# data G3ZlK2hxFZgN5wpgCxaDQtcxh7tSvyFYUScWCCv3NreQnYCFnsS8OF9w1FDMbyZmrcZqtUBHqrlw
# data cM5fICkV7H1uNfcnSBzsD7gjFrRVgNp2nA6UyQMNyQfxgmSthq4qxTqFgBdewzppMOLH4IeZnB8k
# data 6B3YiRjgOwf4FWLFX4McnAJ934b8fgEOfgPclIa0K/rbDm6NhN0KYmPBJ9+zf6FGMrB9nz3POUML
# data 8Bh7NWsCDjQPHfrOYJ+zb4GfBnReCbprsFZfQ2pnsQ6skxX0TgXOaVhjT1iH+dyo/4+lrwBz4vre
# data zuAuxd1hcXeH4svEJslGNsnGs5HdjRtxJQkt0BZaoHhZXBYKFChF+0MLlFIoxVqguBQr/r2T//fk
# data 2V02mbn33HPe85733DvbEk9wVxTrjCGPZMjetrA2hk8mAtEiojLe34F4lQO5U4jfkY9Z5PJ4YO0Q
# data 5piIOvk+x5xNUCEaYlw/5p7NWAHctsd1I5GfAmI/5tbA/vrwSRH8qsaqG2EmMscMjxDtjhh/PDzQ
# data gfEr4xh8nQ9OaEFcxCi7GZ1hTQKY/goKLUYMY/TBimtjFSxUkZpYswZeYSOrdgAX7cHKMXxeC/l8
# data CPzUD6u3wgftiEqM7lCODnDUaOgFPTwyCRbLUHHyUIHbIH4FBM3KXlilAkeZYQ0LWqMLKvciBpQE
# data 7A3CMwfB5gKspwSrfw1b26KqzEBWWvHlZQyDXsgjhKjF7aBXW8OvU4g0xmlFsJCTYYzWkhDBXypk
# data 1wb4XQRWlcACObwyD3FK4fqLYN36yPAk6hythGbArqd0/SdsyAHoJNSCfHwlkTXjET8ZsKImeuO7
# data CDa+QJTnoC69h/4g4fMVtCZAjqmxHj7Wsxm5oQUnHkWGTAHS9iHmQmScGzUmxnAROxBLNRQcH9m8
# data irEcXu+OEYdi7DhYgQWcdSfqoqZqGJ+CDWi2b4v4voCXaAbsnkPOcFjbEZVqHMaewKAVa2/4WwgG
# data U4EXXsFyFVbVFmoxSGtN1EUmPk0BOXmo1x1RTfOwwilQzQORwbcYI4h1sM8L9eEG8kaCdfKJGlDa
# data 4HnwtwlrOIjKLoAu2gN801qbA61Ds8wFKCwKVnpzHi+GX4Pgsnr4FDoRimAGuKEIY94FtxxGdRGg
# data b6BgDR/ZRGvLevBSe/QASmSTGlasRISqMJYyNkDjcVBP5PAHrUBVmOlzqA06FlfwvV5OQwNPuELA
# data cIDhxsOug4iIC2idjX9NIuqhDr2kMxVeMACVFWDiWTnWaoHMHIWRmzMaAnkPcCedNXcwZmdcPxld
# data y2CMMRKMZ6O7B8Z2sJkAuFjOGAtNnQ+vqAkfPi2ED13EWNQKmuu5OavGYLaqyM0BxGC8hmG+ycRe
# data MJMHqncGfNSd+AbrcKNyXQCPcGHv52AkD1RLd+TyTWC3D6MTfFMKFrsKvNxCxFzgtnXA/cgcfzyA
# data xzXoL3Tw5n9QnHFwr4z4Ffbk4SofEGWHTyVYawh2IVuJawwbgwmMToEdKtj/HHxPMmgPfM5ojazW
# data gYO/hdbMR2dQgrFmIf+7oy4tyVnsBZ7/gJIrALcfRfRqA61B2DAGmq4H/DQJ3DsUq3TlPDMFd08A
# data AlugZtSGfS3QK+nBwUwiBJ9Vgedf4a4X8KCaOMqgPUbngwQ2rMkx8xIwgQZa+QVW0gYq8QRjMLEH
# data 6/gcIyuBlE9QJV6BBbqDIZ5h9p74OQVYqQKU/oRs3AQVcQCjFjJkuZ5PgEpTA3jumtOmL6GlXyK7
# data njHoLieCLzGyKAHmqGD0R8RdeJWjyvaFzkyDIV1YbzuwW3PoECHyfAT6zgmwYgHscxNLMWMjePpP
# data qOPOjMqo0AJkAAk91BUjdwKnVqU7W2IWMZqYip7TAazeBQoXoLd8iZlqIpb1EXm6Uh4Dd4nQwR3F
# data GD4gtx0y7QJqtgBj38aqdHQPhEyegJUmobb+wSzVwGhbYbsSvdJl6CszLKJrjwtR/sDoROiJeeB/
# data P3BxEhmihcX/Id++Rg86EZV0BzzSD13TGeQGzUxBeJmA94Yj/+neeST4fAZ6qlHARgR8WBWebgXe
# data zwKRq1AlwrRmwQo2MqrBImgyzHwSNpPgpJnw2kTGv8isICrsc6xACn77HlnRGVd9xRgH7A3HXcOA
# data qWrwvQ62jQJW9Khj9F5BTSJBFED5DQWLyVBbROhQewEDGdz9Ka6RQq+ugDJrjyhvg/W9ENNawMJw
# data xCMMvSdF/f6E+Av8Vh0xewF8YBzkQGtEoxrqQiNY0hhMaEXfOxS+d0N3HEN8NoAJ4ozHwG598GYJ
# data I4363xls9AreHc4IEBcwUgVjCDwhQVVtQbRi0MrtNaJYDbNGgO5mjH+AMQNRiUjl9KAbuBHCGypC
# data DLbiws8asPxBRPwoVtMNbBdD1tZD3ksYDaEUYzlN9ArXCdBhWGEpBQSsQHe8AYjhEE54IoX7BFgx
# data +nawApgHGZQH/rKh79qO3qKAmA1kJIktOb6k9zmqw7sZ2GJCHRCgKi7DbCXAymKwnY6oDOR8C7XV
# data AR2JH/fkY8wBhAGrKUInsB9sZMf4aoz+G67xQpN0QnamUGvBoai+UowxC+NNAu6bMuhusQvWPBt8
# data 8AbfDZh3PTxSQNCqrT1xHRj8GXgJAuE1gZbxiAnNpUJc/wu45j2wooR+b4Vq0wYImE1o4b3axAOs
# data +T3i6iRWwupOyP4DGGEKIlcH2dme8GEEusPhoyvRg70k0A4tgOBycFVzKIeGQOM03NUe3DAcXC6B
# data 9jnMKAVLJdC9FUJZ3kLmdQdigqgZ9TEHFxY5UYXqoAKbsIqBuNdE0PsrXZG/fMRxIWqgO6djQrhn
# data Jqp/YyDhOOZ+xiCImuirZsJ2A7LWQlxGzNsiCmEw8SnMtAU5TutqNz5riNi5CbrnqwD/rKD/M7+I
# data XDlyloV4+ZDH9B6SBT2dDNppByy2w6+DUHGnoEOohFcWOYocAuq9yKtMTlk6idGw4xV6PwMjisrc
# data F5gaBVSuRz+7n1EDyi4GT7eCzqO91Bfsz4EfObBwM9TdM4YR18RzFWcgangT9LxrYLsd6o4Hf8gQ
# data VTfeSwKz05Bju7BKKRDZBnqkHyLCQSb2BLbXME4DQwUE/b+lTaDivEOObQMvibFONeogrbQ4iGkN
# data IgnmqQG8W4g+uHsoYwuqTr9cLveF5zyIUgT12gfPuICOFFRIT1jWEZmbT9gRkSLkTRpokWDNEzBa
# data VzAwE97rCa+ipgDXr6HSViOX34BR2wI/L9CTe3N7ZzdhS35O6y1C38rF/PROYmv41IVqRKP6GRTZ
# data yFxnd4wxGNEYht9aArm0Jn6E+rUux2Hoh3Kcf5MxHdpkAjhVk9trPAEfTMMc9Rj0qz6+9iHmJ5B1
# data A7DShrgjjNwSwtL3wATNDnsRAXr/dQxypDc8LgA63mBMM+amGXE+Kut2vKMjuuClRB6NhLXvwE50
# data LraFT54B/yW0LkAvA2UI1piBDuwgLJqMTikIHTKV4OEqHhhMBl7RoG9qg4jkY+YT4M1D8MQ94Ho/
# data sE7vafzfjqgL629P0NUIqEa0VJjVDlazgQ04mP8DepWDjO+gyiQMNlaZB0RdBqLuwu/PwCA+RKAA
# data 9esoKp8EdtdFd0H3pbuAgiZgotlA9yysU4LOMwgezkcEo/h0Sk69O1DRB0HtQ63C915w7cRcfdmC
# data DHyBNdJ7pxGiNUYI4j0/kHIFHnCgjtVAhuTjDiF8vhLepHs3M8bcj671EvKsNWwh0VFmoe+HYg5a
# data na/DjNNxz3hGXcSnI6MxMkiPyioC0kvAURGC3pfMBwM8A6IGIopnkJUD4ZXuRH3Eh1Y2csTXA7/2
# data gzVioOYwYqZBFYlBA4dzXV4bvHyw5j0QYkEdm05MhSengKcKEGUV7rgNK8cShxj3cYcLmLZBS8Uw
# data 2iTw8hIGrXLEmF2Dq7eAW9FxIFr5WMtrVCU+9I8ffu8Hj/VElZiQ6+Dc+D6IGAI8GoFbej9uD/Jn
# data O3JyB4OujuMxzyPEqwL1tRwztULUV8AeGa7bi2i0R955gcQirJ320j/wfgWqwirc2wmc4oPKbg+2
# data 6QplhA4MnnmA+2n2rIKqTefJOkZvsHAjZEIZ+kkhfCkEbouwch6qgB7vVkV0GzKOQKHNAn5MRAbX
# data FCPbJEQac/WFVZ3AbHOBVze89RLWJTH7XSi3/qjuPvDqBAatibthLd2gF0YCURIgaBU+E4NTObBT
# data imo1EBW1CqI4CTbyMWoJsFGC1f2E3KuN7IhBy4lxBwF2K4Dnw4hZMzCoALinTwhqYvwG0DQtMAYP
# data qKxB0PvX7eErHdTaHrBEPu7dgPnEiLIJvSQHSKsJdhoCNr0FNBD4twB1ryrUTSHRGd58mNN90/C7
# data Cmj7E3x5HDm5Cvl0IqdrNegLX0Ab54NbNJitHB6dBiYN4855yIMPeHHAtZXA+8WM3RhFh0rxJ5Bc
# data G5k4M6ds1bj+MnqDGLi3HdA4E2j6BspDDf6lmSqLyMuJXuDmcnDQb1B6JmR2B+DrAKM5OLA11JML
# data safgg334SQL9Tsy0H+zjxqpmI2OqYGVYOZQmna0FQJgavcIkWJuBVVOhbybh+im5fQG6d56AtdQC
# data g8xHPh8FfzlRr9hQuSpgzoe8LwRHVQce3jFoq7aAB9ehciWhOKK586Vvc6dgA+HpTTlddovxFj6b
# data idw4A1uLsK46RGOwoAEjEcj+oYyBGKeAoHtAGr9C4LEFOHgq9I8W3qezoDqjEhTzNHD6ZtR7uho4
# data 4YG66ETqA9sjkdvDiLZ4KYmOyCya0S7TnRZUQRsg8DTWBGZG3aZVHgefJBAbOmO2QLk4kZPfw2YO
# data vNkDXqHPAcbmTk5o/JxlTAIbbkAlysAXN2CpBONWxXv0iUAfoNUHvNNWzIddozDaEPgiCN8VAP2N
# data EUslovABV0vA0jZ4aypysj7GcUN/zwCKVzFozw8gKGRJPaBqCjw0NNeBOKES1ViDDNW6EfrjqbSO
# data ZNCqpR0xAn3YAKiWXbnzOCvxEewgBxf4ECkCV8kwxwTwZwHW/x45Og6qqBoyeCws9+F3KTBHIMMn
# data Ab9NYL8X/DwM8VajT76PSMhQWSrnKkqYQe8Ei5GJ/wDxB8C+J+ATAXpqN33ihHfz8f4hKLlR4MgI
# data OjMZIuHEOxoiBh8UINsOYm2Lgebj0H1i1AIXlNB4WBeGP2YzuuCKabDhBDgyAVxPw3xSaL59GLMH
# data /NoDGu5nZPEj6IkDqMiv4J1xjK5EBJ7clNupeQ+M9wTKUmAbeo+yDUFrouFQAATeCSI6+aiBi9Fn
# data 7UZFDSDaEcxcHxgNoLvIp3eOgHGwFayywnYBPN8AqqsJ8KMHSsvh1VGId0947gywQO/g5hPdYNcr
# data 1K3pYJsi+OMj1vMAvpkIbiTArbXRJU+C/2tjvi5A8jSsrgFi/ADXjUf02iI6F4CaGoxPUJGHw5MO
# data 1A8jIvkGKxpHnwVjFfngkgOMZqjd9H5LOVCah1pH5s5CBOgx3EQUdcsFn0D3QSkdRHUaTjzCqp3E
# data GAa91sbwSwU4Px/X0xW4EkH3/uXITgu0eh4xBjWyMfLZg9kPw76DGPUYfP2aQWO2PaIYxG+J3L5E
# data PkFX7u34vRU0T1X0cm7c1YPRk6DRSc9I9/VSxLIxrKlEsFEz3uKut+g5ezPCmOs/eLgBcv8VvpAD
# data RAxZlAYPT4eWn4/IT4VaUCN+amiScuSgDQiheYzug7sjc6djpXStljDo/eCq+LKDLV25U5YwkDge
# data WCsHzvKw2jrQUDG8YyboHdkm+HwrIkDCmnHwyQfEfDGdacim1sBtPUZzIFOHepDHoHc0xfR/KptR
# data iLoazmXmG8QgyOhFfIV36D7ZjLVMAAOPoudGnjCBHNiGLvUhcncJ6rY0x/FDYE89WLUCPx9gfUfA
# data 3AZ4rAJrmQBLkI9g3KbIweUYn+5MV8PGGKpwVdzRBFfb4Kf/0xMxqGsvPlmPVwv4ZShQEoeHGqLX
# data offIXBhrAOYdCB3YCmOZiLnAz1/4Vz4i1BN5l4JH6LNJNxD0DO9z6D11xC0PkVKjNtPdpQz1n2bC
# data xbm9tCnwSb/caVIh4yRm24mK7MZoXFSz9rhaguoiQJVPAoH5GNcDC+mdmJ7AiIx+ngAIr4HILWRU
# data Ru2YxSgC7mk9GQe6R6H/YUHx8YGWQQR9KkufE27G1zP4rj8qtxExnQI2aQdW7wH2+wALbFAK2xkh
# data eGM+vE5ruBW48zCD3kHJI2bCrw3oPficbtyOfx9FtFIMetfciUyXIhfKgeYwtM8j8MpqZG9f4jg4
# data lgON0IIog3UvwDJe2JciCoCAj7jiDWqYHrp9MpTJrtxzCxp8UhXcYUeH7CbonpHm9TKsQAIttB/z
# data bMb8fPybJBiYIYGo5MP3SsxPP6swjT4Pxc/NDPrk/hWuHYo1+whaQVigxKrgUw69k4YaMQ/s5qA7
# data IAaL0YE4BZvpzrETGFyHapQHTluF0W8Cc5/B+jvgEBaYSApkd8csozDnJXzfjEq2FbG7jL52HRRN
# data EigdiHloPuhJn6xhLTWJ7+BHH6LiBSsXInIS5GYHrJbmGwq5wEUen0R1+AKaQA3rXuDd2VB8bRD5
# data jsBCG8TLi/pVG7P0J+6AFaLoYkKIozun1OToqOlOmz61ns24Cg9+jVUW00+h4N0Yg4fu6iHjPOYb
# data yvgBtnyDHsSItZ8BWq/Qz7YAmTS734VWmEBcRDTWAZ3DgLRlWLEYVtJ2vsRVceicQWDr9sRpBslo
# data AFtp5SjIaalD6FuGEOPQ727HvLUQrUbQugPp8y/YuQmZ2gtYKIKmHE+sy52HyYhGqDVdGEbg7hKw
# data 6MZ1zlzWFMJ/3XEf/e/WeOUBC8PQM3aFNvTiJ32GUZ1RCs9Vx0geWNEScTYDqbUYdLb1hifywTgj
# data 4bkDQHoPqP3uYH0FsjwMJqXX1Ao+omv2KTDxJFRUege3FZiM3lHZCwTVz3VUbtj7AlyWwIhBMPgz
# data eJfmkTroqIPQhNzcNTr0JSIojoHIjSlgFhJWdMjZRO/9EkBkf4xN90nzc3tEamSQjKCfRqoHlm5B
# data 1EE+JHPnD3RF2QcOCQGf+zDPACCvG6K6lUGfbb1FLyQnFDkGHQAr2yK69O5qNNdftgW2asFvo6BM
# data P+AeCquuStBPY/iQRyGwRT1k4azc8x90B0WBa4ty5yh9CDnxA4PmKvppgnrInDHgj3IG3XU1g2X7
# data cydzKuSrKlevSFgVyXWTecAyiWxRIbL03tpe+HI2I5x7kmEOsk4AhdidaI6VjAEnlyAqQsyuQeZQ
# data 8GQScX2WO2Gvl9v9egrvjQJPnGKMyNlWlOvG6kPzqAkSuKyZ04dM+ikqxnNYNwVq2AX8hHIn0Uug
# data Suk9gvHgg8+RiVFk722o6gOoMTWAeiF6Jhf8EWQwkedQJehrpgFbtcAltbHqFfikHCgoAmYfMOhn
# data fwSI3xEwmgM4GgwldQH2vkTFWYcqsQDYqYdICYGiOlAMsxizocTjWIcOowbhzdWwtwx2yVC1cSVq
# data ARdIpPcGaxH9CSlmawl9QBL0TsQQMJMJfrTDs5egVjioUQdzu/cVjBvIqBewBZ0WUEyfgeVh9Fn0
# data qQBU0UyiXU6l0b1HHayzPpDQAmgsA5uYwJEC4GcqZnmHGFkQQ5oJCdRVWuW1Juiz+1GYvyt+O44x
# data JegLfMRS4EoOneEm6LWHwBS0RmpF7yfAA3z62Qz6nJZBKzj6PGscNJsb+D+I1S+DXfR57HDYS5/5
# data fwDqTUBFEaxvD/xzCPqsqQHsUsGmffi5BKv8FF3FNkY/4HIl2DYfWdMD0XkN/qCVah6yld5ZHggd
# data tgv53hGr3YerOuYy9QGUng+2t6B3+3LsdQAxDUAXlGPELDL6PYNNXIP3KWQ+CZ+ICHvumSAZ0RQc
# data Re+qgoUYHcHCHmDrNbSMBj1cFeRcCNX2LrQlH375B3PWzqk+9BBAw0Z0oqPB2l0Z/2IsNVbDQP+x
# data DvMvzCmcmRi7JZh6F9Y/FFjXYtUWYKImRumJmI6AleNQTV4AeQ7gigmUpPAeOgDk4QDME4YuMsCr
# data 4D9cE0fk86G+UF1w3XvEKJ7b8WyJFakwYk96bw/xcOC9cuBHDT7Owxj0njWtzYN0n0E/fQA2cyDn
# data KoHbngG/9HlukEFzyE1krQg9mgBx3om8pU+kuZiF3uO3IDuTGM+CnHDCCi900XtoRdqLi4H1PKwv
# data L6cYuua0s5veLYK6MORmcBFirK8tw4+xE7mdqlf4LgUGZkEzdoMSzUAR+IgE8RfiFQGW5uc6ty4Y
# data aSJWD96m1ThGOp7T/vSeBQd5JUVm0udtBYh8DHVODMsOotodA8v0BB4KkRH0U18H4TEay2HG/xDN
# data Usy+IvcsjBjsbkP0NVD2U+GDPAa9AzUeHONF7qrRzdM1th16ED4y6hgQUB/fa9PsAZ83hxImodk7
# data 4m43MngA8SSnlHxgShYsrIPxRqAzXwwU7aP3gYGTEkTp/84xNyG36donhm3vMOJyeFuQU+HtEdMB
# data 0Bj34MPl0F0CaOAGqG9i9PBlBF1FJciH1qjCFqwpgTopQCQkub4oCRVDnznEiI3IF/SqRBIKvCb6
# data HhpPbqIfFO9L1CN6Z2YCLLmb0yH/96ReOSoklDLja0TtLfKyAro/jJpRD+/SJxFB5NF6VO4ejH5E
# data f4YHd9DPPtWCH+JY1QT6mQBkUC/Mk8ToDxk1iaG4fwy0xTPccQl5OphRF532OEab3F53Pn6PIw5D
# data wFT0rvYm5FR7aERa86iArplYwRR0lCL4sACZGcjhsjYQrgE+KoBB+vTbBd+VQ3W/gbeLCfrJuQ/4
# data LJY7nVwPzq4NbxvpHWJ6hxBeoP17Dxk+E91iBa7aBGagn2Wrn+tS6VcXZGF//NyQO2tT57LEBO1U
# data hEqfop/1BXbNuJPmiSkEvR83HHakc2zBQv1pgtWbwfT0uX1devcCed4duBpEqzd05QXIuKZQhKOx
# data 6ne5ajs0t49RjBXQzxWZoG/5iIYX41UgDnQN2ZV7RicfjN8bP9F1QT/7gJsxNPdAx/cDkguJKvAk
# data vaI0+KYefucgaw5jXTJ0+Eoo7b2I62KoFgpcVwMZRJ+HlwAN77D6xmD42rAmgayin5tWox9zE7Rq
# data X4mV0ftoOoJmPykyYw58UY5KRz87ZQLuuwCpU5FNJPi2Xu4ph47AVBOMtRk1WwXd+A5ZfQ8RkwGn
# data wCtUlA5VcALqagmi2RM8vwoacBTiR0LPdIVPYtAdC1G7VzPoU7nfkQ39UGMHM74F5lwYgUKF/ACV
# data OxB6vind2eee8BZCbagIurP3YB3rGakc7t9C585A9hyHp6rgVRsxRyThFydss8PSDblnvWhtyUG2
# data /8S4hqwXY9z+8GQ+csoDj9WGfq/OoP38Gh4AizHmwpcBxmjiTygcNe534UsDFTofGGiKn1r0gifg
# data nxA6UxUxArmyGWz3gj5FAAr6gfHpp9pmMujzMBau6ApPS3Mn2KPQkU2EJz8H4/rovVzGZOhN+rlb
# data Od6XQQm6iMa5Z6/bQxUMBPfJoSt88IUQnDEYqPwSCOtL0B1UT8RICsTwieGM7xEPLrEFCgn8BNyt
# data hKpNMhio2Q6CPivfB9YaC/u/paswaldfoDeF/M9infewkkm57D6AXPoPY7yEMiBRQV/BP9MZPYAW
# data Agy2H7WcwvdjyEwZgz5hv4ROdwtsqAF7Q/+/M9iD0endvPGoKzR/0/uq9HnRjBw3D8HY4zDnauBm
# data Hb0HhnuYQNVPjE5gQDE8N5Xow6hL8z/4IAxFPRefWeA7Az7pRxxFhWXDTxasJIM4rKT/egCqnO7b
# data /Tmk0jX1PWMpulELup2PwCHd6cxAfGegu6gNy7jQQ3IgJAELo+A3Bhizdo5BKqDIuyCLtmGNUXhH
# data DNzUo7t4MEJPrFYHq+4B/X0R3c3Ie5Kg91+mIBt9yGA5vLIk90RqR/yWjxoIfU70gY9Pwxp0GAT9
# data ZBbdIaIKAH894amJyA66r2TD/nKMSatL+lm5IKI8Ejbeg78DQAcFRG1idAa7yQkCllUAmfXBXbQK
# data oF8TEJl54KVDwJkM2cEm6KdAJGCKSvj5ClWSft6qJmZtQJ8LAPNTwLwlDHrXYhAqjRw/6VOGSRix
# data BBHpChsExCR6zx4sXx2qoRR2VsDCJgz65CsE7xYR8xHBJ4xxREnu30Ph/QCtxeCpPbDoE9TW9uDc
# data J8A3H3Guj9l7QOs1xItCpvTJPVHdArVUCRtolTEQXWQ+7FJDP3FgUxhX1QQWZQQLfQ4TedGY7gVh
# data yTloDhL1uC08DvWNeG1BHtBqoCHqyS/oDpcgO5jgNS5UJf0UpBBjvsfd21Gd8xh5ub88SCCzJhBX
# data aeVHgONxZQzZuAvs8zCnnsXEHAa9/zMfcWyB99zobWeAjbcATS1y+8oDsUIvosWEp0YDUePBbWZU
# data Axn4cj66mW0M+qnBacCDFKv+Fnk4HNqAgPIMorp+AIYboR5spE8rGPQzmkuwrqrw8f7cc4frUd+m
# data wO5j+Ix+cp2Lz+in2SqA1pqYpT/uoJ9kp/9iIwZ/0M/PKWH5OsSY/ouN4YQR2KGfiH6DyCWAom8Z
# data HXJ/J3IByJuNK+j9s0/R89N/s0E/OdeA0Qjro+u6Hnz4HWxmE5/Aq0eBWAPWTNegcijoDP3EJdj9
# data JuomLMHq6WcCRIQk52UNvJoHzmdBPfKBxx1QprVgURZz09EjwVAzkJuHGZWAxAeoAC68T1fr/UB/
# data YW43vQgVbwu4I8bI5JBXhOqgB5PRHfsc1LGDuVO/1rDoB8xIP/16DIrAh5naw8ILDCtidAyVtif4
# data l/57lffwQTki0SL3TDDNCUdzdk5CX6pBLtMnGTxcOwMIpHnoHfLAQtDPNHfL6a/N8Dgduy9gTX/M
# data OJ2gT3si4CUtnZBkZbI6WYOsSdYia5N1yLpkPbIB2ZBsRDYmm5BNyeZkC7Il2YpsTbYh25Idyc5k
# data F7IbmUf2IHuSvcjeZD9yADmIHEIOI4eTI8iR5GhyDDmWnEhOIqeQU8lp5Awyn5xJkiSTZJEckktS
# data JJ8sIIWkhCwkpaSMlJNFpIbUk6VkGWkl/WScTJIpMk1myCw5h/yMnEvOI+eTX5BfkgvJb8hF5FJy
# data GbmcXEGuIleT35FryHJyLbme3EBuJDeR28gKcgf5A7mH3E/+RB4gD5KHyMPkEfIo+TN5jDxOniBP
# data kafJs+Sv5HnyN/IC+Tt5kbxEXiGvktfIG+Tf5E3yFnmHvEfeJx+QT8h/yWfkC/Il+Yp8S74nPwKk
# data NZm1mHWZ9Zj1mQ2YDZnNmM2ZLZgtma2YbZntmO2ZHZmdmV2YXZndmD2YPZl9mf2YA5iDmEOYw5gj
# data mKOYo5kTmZOZM5kkk8lkMdlMLpPHFDALmEKmiClmSpiFTClTxpQzlUwVU83UMvVMI7OEWcq0Mm1M
# data B9PL9DH9zAAzwowyk8wUM83MMj9jzmV+wVzAXMRcwlzGXMlczfyOuYZZzlzLXMfcwNzE3MzcwdzP
# data PMQ8zDzCPM48zfyFeYZ5lvk78yLzD+afzCvMq8xrzBvMv5m3mXeYd5n3mA+Zj5iPmU+Zz5j/Md8w
# data PzDrsOqy6rM+YTVmNWe1YLVktWa1Y3VgdWF1ZeWxurN6sHqxerP6sEawRrHGsCayprCmsvJZJIvJ
# data 4rFELAlLzTKyHCwny8vyswKsICvGSrKyrJWs1aw1rHLWWtYG1jbWD6w9rF9YF1h/sG6z/mE9YD1k
# data PWI9Y71gvWVVY1dn12Z/wu7AHssexx7Pnsj+lD2JPZk9lT2NPYM9k81mU2wem88WsSVsBVvN1rEN
# data bCPbxDazS9llbCvbxrazHWwn28V2s71sH3sWO8gOscPsGDvJTrEz7Cx7HvtL9lfsBeyv2YvYi9nL
# data 2CvYq9ir2evZG9ib2VvYW9nb2BXsHezv2TvZe9h72fvYP7EPs4+yf2YfY59gn2T/wj7Lvsy+wr7O
# data vsG+yb7Pfsh+zH7CfsZ+wX7J/o/9mv2G/Zb9jv2e/ZENUcupxKnMqcapzqnBqcWpy6nHacj5hNOU
# data 04zTnNOC05LTitOG057TmZPH6c7pyenN6cPpxxnIGcIZyhnGGc4ZwRnJGc0ZyxnHGc+ZwJnImc7J
# data 58zksDhsDsXhcyQcKaeIo+ZoOXpOMaeEY+HM4gQ4IU6Yk+R8zpnPWcRZwvmWs5SzjLOcs4KzklPO
# data WctZx1nP2cDZyNnK2cap4PzI2c85xPmZc4xzgnOGc45zgXORc41zk/OE85rzhvOB85HD4FblVuPW
# data 4Nbl1uc24DbhNuU247bgtuS24bbnduB24nbl9uD24Q7njuCO5I7hjuWO507kTuJO4U7lTuNO55Jc
# data JpfN5XC5XB6XzxVwRVwJV8qVceXcIq6Cq+SquBqulqvnGrhmbgm3lFvGtXJtXDvXyXVxPdwAN8yN
# data cmPcODfFTXMz3Cz3S+5C7jfcJdyl3BXcldzV3O+45dy13E3c77l7uPu5B7gHuf/jHuMe557gnuSe
# data 4p7lnude4P7Ovci9xL3Mvca9zv2be5N7i3ube4d7l3uPe5/7gPuQ+4j7mPuE+5T7L/cZ9wX3JfcV
# data 9z/ua+5b7jvuey5BVaaqUNWoGlRNqhZVh6pL1aPqUw2ohtQnVCOqCdWUaka1otpQbal2VHuqA9WJ
# data 6kp1o/Ko7lRPqhfVm+pD9aX6UwOoQdRgahg1nBpJjaLGUOOoidRkaio1nZpBsSgOxaUoikfxKQFV
# data QAkpMSWhFJSK0lA6qoyyUFbKTjkoJ+WivJSPmkUFqTAVpeJUmspQc6jPqM+pedQX1JfUV9TX1DfU
# data ImoJtZJaRX1HraHKqbXUOmo9tYHaSG2mtlIV1HZqF7WH2kftp36iDlAHqcPUUepn6n/UMeokdYo6
# data Tf1CnaHOUueoX6nz1G/U79Ql6g/qT+oKdZW6Rt2iblP/UHeou9Q96iH1iPqXeka9od5R76mPFMGr
# data xqvOq8mrz2vAa8hrzGvFa8/ryOvE68zrxuvB68Xrw+vL68frzxvIG8obxRvDG8sbz5vI+5Q3mTeN
# data N53H4vF4fJ6EV8RT8dQ8DU/LK+YZeSaemWfnOXhOnovn5fl4fl6QF+KFeRFelJfgJXkp3mxemvcZ
# data by7vC95C3te8xbwlvKW8NbytvAreDt5O3m7eHt4+3o+8w7wjvGO8k7xTvLO8c7xfeed5F3h/8q7w
# data rvFu8P7m3eTd4t3m3eHd493nPeA95v3Le8Z7wXvFe8/7wIMI4Nfg1+TX4dfj1+c357fit+W343fi
# data d+Z34/fi9+b35w/gD+IP4Q/nj+SP5efzZ/JJPsUX8Av4Qr6Er+Cr+Dq+nl/MN/CN/DK+g+/l+/gx
# data fpw/h/8Zfz5/JX8zfyd/L/84/zz/d/4f/Mv8K/yr/Gv86/wb/L/4N/n3+Q/5T/hP+c/5L/iv+W/4
# data 7/kf+B/5lQVVBNUENQQ1BbUErQXtBJ0EeYLugh6CXoLegj6CvoJ+goGC4YIRgpGCMYJxggmCKYLp
# data gnzBTAEpYApYArZAIBAJxAKJoFAgFcgEckGRQCXQCHQCvaBYYBCYBCUCq8AhcAq8Ap8gLIgIooKY
# data IC5ICzKCeYL5gkWCZYLlghWClYJVgu8EawRrBesFGwWbBNsE2wW7BAcFhwQnBKcFvwjOCc4LfhNc
# data FFwS/CG4IrgmuC64KXgoeCx4LvhP8FrwRvBewCioVFCtoHpB7YK6BQ0LmhS0KGhb0L6gQ0Hngh4F
# data /QoGF3xakF8ws4BdQBUUFEgL1AWGAmOBvyBYECqIFMQKUgXzCuYXfF3wTcG3BUsLygvWFuwtOFBw
# data pOBswW8FNwvuFzwoeFTwpOBZwcuC1wWVhFWE1YV1hfWFjYVNhE2FLYQtha2F7YSdhV2E3YTdhT2E
# data PYW9hX2EfYX9hYOEQ4XDhMOFI4SjhOOFE4SfCqcIpwqnCWcISSFTyBZSQp6QLxQIC4QioVyoEKqF
# data VqFN6BC6hG7hLGFIGBZGhFFhXJgQJoWzhVnhPOF84VfCBcKvhd8KVwpXCVcLy4VrheuE64WbhJuF
# data 24S7hXuEPwqPCo8LTwjPCM8Kzwl/FZ4X/i68KPxD+KfwivBv4S3hHeED4WvhW+FHISGqLKoiqiqq
# data JqouqiGqKaojaihqJGouai1qJ2ov6iTqIuou6i8aIBokGiIaJRonmiyaJpou4olEIoVIKyoW2UR2
# data kUPkFHlEAdE80TeiRaJ1om2iCtEO0S7Rj6IDooOiY6KTonOi86ILoouiP0XXRTdEf4tui+6K7oue
# data imqKm4qbiQeIB4mHiseJWWK2mCumxDyxQFwgFopFYrFYIi4Uy8QKsVKsEqvFGrFeXCw2ikvFZWKr
# data 2C72iGeJg+KQOCKOimPihDgpTonT4oz4M/F88ZfiBeKF4q/F34gXiReLl4i/FS8TLxevEK8UrxKv
# data Fn8nXideL94irhBvF+8Qfy/eJd4t3if+UbxffFB8WHxEfFT8s/ik+Iz4nPhX8RXxVfE18Q3xTfEt
# data 8R3xI/ET8X/i1+I34rfid+KPYkJSRVJNUlNSS1Jf0lDSWNJE0lTSXNJS0lrSRtJR0lnSRdJN0kvS
# data XzJIMkwyXDJCMlIySjJaMkYyVjJOMl4yQTJJMlUyTTJdMkNCSpgSloQt4UmEEqlELimSKCVqiUZi
# data lpRIyiRuiUcSkIQkYUlSkpFkJZ9L5kq+kHwlWSBZKPla8o1kkWSxZIVkpWStZL1kg2SjZKukQrJD
# data slOyS7JPsl9yQHJYckJyTnJJckNyU3JLcltyR3JP8lDyRPJWUqmwcmG1wuqF9QobFzYtbFXYtrBz
# data YdfCboXdC3sX9ikcVDi6cEzhlMLphTMK8wsLCsWFhYX6QkOhsbCk0FYYLvy6cEnhzsIjhacKLxde
# data KbxaeKPwr8JbhbcL/ym8U3i38H7ho8LHhU8L/y18Vvi88FXh+8IPhYS0krSytKq0mrSGtI60vrSB
# data tKG0sbSJtKm0ubSFtKW0lbS1tI20q7SbtLe0j7S/dKh0mHSkdJR0tHSC9FPpJGm+lJLypGKpVFok
# data VUgtUqvUJnVIXVKP1Cv1SWdJA9KgNCqNSxPS2dK09DPp59K50vnSL6RfSr+SLpB+Lf1Gulj6rXSp
# data dJl0tfQ76RrpRmmFdIf0e+lO6S7pbumP0mPS49Kz0nPSX6UXpJeld6T3pM+lL6WvpG+kH6QfpfSx
# data SiVZZVkVWQ1ZLVltWX1ZQ1kjWRNZM1lzWStZO1l7WRdZV1k3WXdZD1lvWV9Zf9lw2QjZKNk4GUvG
# data kXFlPBlfJpAVyAplRTKFTCXTyPSyYplRZpKVyspkVplT5pZ5ZT5ZUBaShWVRWUyWkCVlKdlsWVqW
# data kX0umyf7UrZAtlD2tWyxbLmsXLZOtlG2SbZDtlO2V7ZPdkh2WHZEdlR2THZSdkr2i+yM7KzsnOyC
# data 7HfZRdkl2RXZddkN2U3ZP7J7svuyh7JHsqeyF7L/ZG9l72UfZB9lDDkhrySvLK8iryqvJq8lryuv
# data J68v/0TeWN5E3lTeQt5K3lreRt5e3kHeRd5V3k2eJ+8u7yHvKe8rHywfKR8lHysfL58gnyifIZ8p
# data Z8k5cp5cKBfJC+UKuVKukmvlOrleXiw3yI1yk7xEXiq3yh1yl9wt98i9cp98ljwgj8ij8pQ8I8/K
# data 58m/kH8l/0a+SL5EvlS+TL5S/p28XL5evkG+Ub5ZvlW+Tb5dvku+R75XfkR+VH5cfkJ+Vv6b/KL8
# data D/mf8ivya/Lr8tvyf+R35Hfl9+UP5A/lj+SP5U/kz+TP5S/lr+Vv5PTxa7WiGkU1i+oW1SuqX9Sk
# data qGVRu6L2RZ2KOhd1LepW1LNobNHUoulF+UVkEbuIV1RYpCjSFumKSovsRc6idNGcoi+KlhStKSov
# data Wlu0oWhn0Y9FB4v+V3S86ETR2aJzReeLbhe9KPpYVE1RQ1FLUVtRR1FXUU9RX9FA0VDxiaKJoqmi
# data maK5oqWilaKdooOio6Kzoouih6KXoo9ioGKQYqhitGKMYqxinGK8YqJiimKqYppihiJfMVNBKtgK
# data joKroBQFCrFCqdAotAq9olhhUBgVJoVZUaIoVVgVDoVb4VP4FQFFUBFVpBSzFXMV8xTzFV8qvlIs
# data UCxUfKNYpFiqWKZYrlihWKVYrShXrFdsUGxV7FDsVuxR7FXsU+xXHFQcVhxRHFX8rPif4pjiuOKk
# data 4pTitOKM4pziV8V5xQXF74qLikuKPxSXFX8qrin+UvytuKW4rfhHcUdxV/FA8VDxSPFY8VTxTPFc
# data 8VLxSvFO8V7xQfFRQSgrKasrayhrKuspGyqbKlsqWynbKNsq2ynbKzsoOyo7KTsruyjzlD2UPZV9
# data lQOUw5UjlKOVE5QTlZOUk5XTlDOU+cqZSlLJVLKUPKVUKVMWKRVKpVKr1CtNSrOyTOlQOpUepVcZ
# data VIaVCWVSmVLOVmaUc5SfKT9XzlN+pVyoXKZcoVypXK1coyxXrlWuU25QblRuUm5RVii3K3cqdyl/
# data UO5V/qg8rDyqPKY8pTyt/EV5RnlOeUF5VXldeUP5t/Ku8p7yofJf5XPlS+V/yvfKj0r6jykrqaqq
# data aqvqqOqrGqgaqRqrWqlaq9qq2qs6qLqqeqh6qXqrBqlGqEarxqrGqz5VTVJNVk1RTVVNV3FUlKpA
# data JVVpVXqVSeVSuVUeVVgVVcVUCdVc1TzVl6qvVF+rvlWtUq1VbVBtVG1SbVHtUO1U7VL9oNqr+kl1
# data UHVEdUp1WnVGdU71u+qi6qrqL9VN1W0VQ11T/Ym6ubqLuqe6j7qvepB6sHqIeph6uHqkeox6rHqS
# data eqp6mjpfzVSz1Tw1Xy1Ui9WFaqlaoVaqNWqD2qguVVvUNrVTnVCn1Rn15+q56vnqBeqv1YvUi9VL
# data 1cvVq9Sr1WvUa9Xr1RvVm9Vb1LvVe9X71AfUh9SH1UfUR9Un1CfVp9W/qM+pL6h/V19X/6W+pb6t
# data /kd9R31X/UD9UP1I/Vj9RP1U/VL9Sv1GzdBU0lTWVNPU0tTR1NPU1zTSNNY00bTQtNG007TXdNF0
# data 0+Rpemv6avprBmkGa4ZoRmnGaMZrJmpmaPI1TA1Hw9VQGp6GrxFoRBqZpkij0mg0Oo1ZU6Ip1dg0
# data Do1T49H4NWFNVJPQZDRzNV9pFmiWaNZoyjWbNNs1uzU/ai5pLmv+1FzR3Nbc1TzR/Kt5pnmueaV5
# data rXmn+aD5qGFoa2hramtpa2vrahtoG2ubaJtpW2nbaNtpu2rztD20PbW9tL21fbX9tYO0g7UjtKO1
# data 47QTtBO1k7VTtdO0+VpSy9SytGwtV8vXSrRSrUwr1xZp1VqdVq8t1pq0JdpSrUVr1dq1Tq1P69cG
# data tCFtVJvQprRp7efaL7ULtAu132gXa5dov9Wu0K7Urtau0ZZr12nXazdqN2u3aCu0O7Tfa3dqd2kP
# data aA9pD2t/0Z7RntWe0/6qPa+9qL2k/UP7p/aK9qr2uvYv7S3tXe0D7WPtE+1T7TPtc+177UctQ1dV
# data V11XQ1dTV0tXW1dHV09XX9dQ10jXVNdM10bXQddd10M3QDdQN1Q3TDdcN0o3WjdGN043XjdBN1H3
# data qW6SbrJuqm6abrouX0fqWDq2jqujdDydXFekU+iUOpVOrdPotDqdTq8z6Gw6h86pC+kiupgurvtM
# data N1+3QLdC951uja5ct1G3WbdFV6HboftJd1B3THdCd0p3Tveb7qLuD9113d+6R7onuqe6F7rXuje6
# data dzpCX1VfW19XX0/fQP+Jvp2+vb6zvre+n36Qfrh+tH6sfoKe0gv0In2hXqqX65V6jd6gN+vL9E69
# data S+/W+/RBfVgf1cf1CX1Sn9Jn9V/ov9Qv1C/SL9av0Zfr1+s36rfqt+t36vfoD+iP60/qT+vP6M/r
# data L+uv6a/rH+r/1b/Xf9TXKm5W3Ly4XXGH4rziHsV9i/sXDy4eXTym+NPiKcWs4oJiYbG4uKhYXVxW
# data 7C72FQeLo8Vzij8vnlu8oHhZ8dri9cUbitsbOhg6GjoZOhu6GQYYhhqGG0YYxhgmGiYbphimGfIN
# data QoPCoDSoDGqDxqA1FBvcBq/BZwgZwoaIIWqIGxKGlGG2IW3IGuYZ5hu+MnxjWGRYblhnqDBsN+ww
# data 7DTsNxwwHDQcMZwwnDL8Yjhn+NVw3vCb4YLhd8Mlw2XDDcM9w33DY8MzwwvDa8N7Q1VjNWN1Y11j
# data fWMDY0NjI2NjYxNjU2NzYwtjS2MrYztjB2NHY2djV2M3Y56xu7GHsY+xr7GfcYBxkHGwcZhxtHGc
# data cbxxgnGycYpxmnG6kWWkjDyjwCg2SoyFRqlRZpQbi4wqo86oNxYbS40Wo83oMLqNs4x+Y8gYNkaM
# data MWPcmDSmjBnjZ8bPjfONXxi/Ni4yLjUuN640rjKuNn5nXGNca1xnXG/caNxk3GrcZqww7jLuNu4x
# data 7jXuM/5o3G88bDxiPGY8bjxpPGP81Xje+JvxgvF342XjVeN14w3jX8a/jbeMd4z3jPeNj4yPjU+M
# data T43PjC+ML42vjP8Z3xjfGt8Z3xs/GAlTFVN1U21THVM90yemZqYWppamVqa2pi6mbqYepp6mPqb+
# data pgGmgabBpuGmkaZRptGmMabxpommSabJpimmqabpphmmmSbSxDSxTRwT10SZhCaRSWKSmuQmpUlj
# data 0puKTWZTiclmcppcJp8pbIqZkqaUKWOaY5prmm/6wvSlaZFpielb01LTMtNy00rTKtN3pjWmctNa
# data 0zrTetMm02bTNtMO0y7TftNPpsOmI6ajpp9NJ0wnTWdNF0wXTZdMV0xXTddNN0w3TbdN900PTI9M
# data T03PTK9Mr01vTe9MVc21zHXMdc31zA3MDc2NzU3NzcwtzW3M7c0dzJ3Mnc1dzN3NPc29zX3NA8yD
# data zMPMI8wTzZ+aZ5pJM9dMmfnmArPYLDMbzGaz3xwwR8wxc9ycMn9m/ty80LzYvNS8wrzavMa8zrzZ
# data vNW8zbzd/L15p/kH8x7zPvMB80Hzz+YT5l/MZ82/ms+bfzP/bv7DfNV8zXzdfMP8l/mm+Zb5tvmO
# data +a75ufm1uVJJtZKaJfVLGpU0LmlS0r6kc0n3kh4lPUt6l/Qt6V8ysGRIyZiSySVTSmaUzCwpKJGU
# data SEsUJZoSU4m5hP7/W7tKPCW+kmhJsiRVkinJlswpWVyyvGRNSUXJ9yW7S34qOVhyrORsybmSqyXX
# data S26UPCp5XNKwtGVpq9JOpYNLh5fmlzJLpaWGUmOpqbSktLTUXuoodZX6Sv2lgdJgaaw0VTq7dE7p
# data vNIvSr8s/ar069LFpUtK15duKN1Yuql0c+nW0orSnaW7SneX7indW7qv9KfSA6UHSw+V/q/0eOnF
# data 0kull0uvld4svV36T+md0rul90sflD4sfVz6qvR16fvSmmW1yhqUNSprUta0rHlZi7KWZV3L+pb1
# data K+tfNqRsUtn0svwyskxSJi1TlWnKtGW6MnOZpcxa5irzlM0qi5bNLvus7IuyhWVfly0tW1ZWXrah
# data rKJsR9nuskNlp8vOl/1Wdr3sVtk/ZY/KXpdVs7Sx5Fl6WHpZ+ln6WwZbhliGWoZZhltGWkZbxlqm
# data WKZa8i0zLRwL3yK0iC2FFpmlyKKwaCxai95itpRYLBa7xW3xWPyWgCVoCVmiltmWtCVr+cwyz7LU
# data ssGy0bLZssWy3fK9Zadll2W35YDloOWQ5bDlf5ZTltOWM5Zzlt8tlyxXLdctNyx3LHctDywPLY8s
# data jy1PLE8t/1qeWZ5bXln+s7yxvLW8sxDWytZa1nrWRtYm1qbWZtZW1tbWNta21g7WjtYu1u7WHtae
# data 1l7WPtb+1kHWodZh1uHWMdax1plWlpVjFVjlVqPVZC2x+q1Ra8Kasqatc6xzrV9ZF1mXWldY11rX
# data WzdZN1u3WLdZK6w7rT9Y91h/sh60/s96zHrcesr6i/WM9az1kvWq9br1lvUf613rQ+u/1sq2qrZq
# data tpq2Wrb6tga2lrZWto62LrautjxbD1svWx9bP9tA2yDbYNsQ2yjbeBvPJrAJbSKb2CaxSW0ym8lW
# data anPYnDa/LWgL2SK2hC1tm2P73LbY9q1tja3cttb2g+2c7U/bVdt121+2v203bbdtj2yPbc9tL22v
# data bB9tVex17fXtDe2N7M3tLewt7a3t7exd7Hn27vae9l723va+9n72/vYB9oH2wfah9mH2EfaR9jH2
# data cfZJ9qn2GfZ8O2ln2im70C6yi+0Su9qusRfbLXab3WV32wP2iD1uT9s/s8+1z7N/Yf/KvsD+tf0b
# data +xL7Uvsy+3L7Svsq+2r7evsG+yb7ZvsW+1b7NnuFfbt9h32Xfbd9r32f/Uf7Qfsh+2H7EfvP9v/Z
# data j9mP20/Zz9nP23+zX7BftF+2X7X/Zf/bftN+2/6P/Y79nv2+/Yn9qf25/bX9nf2jneEgHJUdVR21
# data HHUcDRxNHM0czR0tHK0c7RztHR0dnR1dHF0d3R09HD0dvR39HAMdgxyDHcMcoxxjHGMd4xwTHfmO
# data mQ7KwXdIHFKH0mFwlDhcDq9jlsPvCDuijrgj4Ug60o45jrmO+Y6vHF87Vjk2ObY6tjm2O/Y7DjqO
# data OI46/uc47jjlOO34xXHGcdZxznHeccHxu+Oi47LjmuOW45HjseOp41/Hc8d/jteOd44PDsJZxVnd
# data WcNZ01nbWdfZwtnS2c7Z3tnR2dWZ5+zu7O3s6xzsHOIc6hzmHOEc5RznHO+c6JziZDnZTpFT7Cxy
# data KpxKp9qpceqcBqfR6XbOcvqdAWfQGXXGnBln1jnHOdc5z7nUucy5wrnauca51rnOucG5xVnh3OHc
# data 49zn3O885fzdedn5p/Mv59/OW85/nHed950PnA+dj5zPnC+d/znfOz84PzoZLsJVyVXTVcdV19XQ
# data 9Ymrsaupq5mruaulq7Wrjaudq5Ori6urq5uru6uXq7ern2uQa6hrmGu4a4RrpGuUa4xrnGuSa4or
# data 30W6WC6Oi+fiuwSuQlexy+Ayukwus8vp8rkSrpQr48q65rjmuua7FrgWur5xLXItdi11LXetdK12
# data rXFtcW11bXNVuLa7drt+dB1wHXEdcx13nXCdcZ13/ea65LrjeuD61/Xc9cr1xkW4q7obudu6O7sH
# data uUe4R7pHuce4x7nHuye7p7qnubluvlvgFrnFbom70C11y9xyt8KtdmvdOrfJXeJ2ul1ujzvoDrmj
# data 7ph7tvsz9zfuNe4K9273D+497n3uH90/uQ+4D7mPuo+5T7hPuc+6z7l/c190X3P/7b7pvu3+x33X
# data fd/90P3Y/cT9n/ut+72b4ankqeyp5qntqeup52nsaeZp6Wnrae/p5BnoGeoZ7hnpGeUZ7Rnrmexh
# data ewSeUo/N4/A4PS6P2+PxBDxBT8gT8UQ9cU/Sk/XM9czzfOn5yrPAs9Cz2LPEs9SzzLPa852n3LPB
# data s9FT4dnvOeG54Lnkueq55rnu+dtzy3Pb89Dz2PPa88bz3vPRU9lbxVvNW8Nby1vbW9/b0NvY28Tb
# data wtvK29bb3tvZ28Xb1Zvn7eHt6e3l7ePt7x3oHeYd4R3lHeOd5J3inead4c33Mr0sL9vL8VJevrfA
# data K/KKvYVeuVfhNXvLvBav3ev0ur1er98b9Ma8We/n3i+8X3oXeBd7l3iXe1d4v/Ou8ZZ713rXedd7
# data N3g3erd6t3t3eQ94j3p/9p70nvX+6r3k/cN7xXvDe8t723vP+8j71PvK+877wVvdV9tXx1ff19TX
# data ztfV183XwzfMN9Y3zjfeN9Nn9dl8Xp/PN8uX8s31zfN96VvgW+hb7Fvi+9a31LfCt8q32rfOt8m3
# data 1bfNV+Hb7dvr2+f70XfAd8T3s+9/vuO+k75Tvt98F3y/+y75/vRd81333fE99v3ne+urNav9rI6z
# data us3qOavvLPMs56zvZm2aNdI/3j/FH/Yv8i/1L/Mv96/wr/Sv8q/2f+df4y/3r/Wv86/3b/Bv9G/2
# data b/Fv9W/zV/h3+L/37/Tv8u/2/+Df5//Rv9//k/+A/6D/kP+w/4j/qP9n///8x/zH/Sf8J/2n/Kf9
# data v/jP+M/6z/l/9Z/3/+b/3X/Rf8n/h/+y/0//Ff9V/zX/df8N/1/+v/23/Lf9//jv+O/67/nv+x/6
# data H/kf+5/4n/r/9T/zP/e/8L/0v/L/53/jf+t/53/v/+D/6GcEiEClQOVAlUDVQLVA9UCNQM1A7UCd
# data QN1AvUD9QMPAJ4FGgcaBJoGmgWaB5oEWgZaBVoHWgTaBdoH2gQ6BjoFOgc6BLoGugW6BvED3QI9A
# data z0CvQO9An0DfQL9A/8CAwMDAoMDgwJDAsMCIwITAp4FJAVaAHaACvIAgUBAQBWSBooAioAvoA8UB
# data c6AsYAnYAu6APxAKzA5kAnMCXwS+CSwJfBtYGlgeWBVYE9gc2BLYFtgV2B3YG9gX2B84EDgSOB44
# data GTgdOB/4LXAxcC1wPXAjcCtwO3A38CjwJPA08CzwNvAuwAgSwcrBKsGqwWrB2sE6wbrBBsFPgo2D
# data TYJNg82CzYMtgq2D7YMdg12CXYPdgnnB7sEewf7BgcHBwSHBocFhwZHB0cGxwQnBicHJwenBGcH8
# data 4MwgJ0gFC4KioD5YHCwLBoLBYCQYDcaDiWAqmA5mgvODXwUXBr8JLgouDi4JLg0uCy4PrgiuCq4O
# data rg2uC64PbgxuCm4Obg1uC24P7gz+ENwb3Bf8Mbg/+FPwQPBg8FDwcPBo8GTwVPB08ELw9+Cl4B/B
# data y8E/g1eCV4M3gjeDt4L/BO8E7wbvBe8HHwQfBh8HnwSfBv8NPgs+D74M/hd8E3wXfB+sFKoWqhmq
# data FaobqheqH2oQahj6JNQo1DjUNNQ81DLUNtQr1DfUPzQgNCQ0LDQmNDk0NTQ9NCOUH2KF2CFuiArx
# data QsKQKCQPqUPakD5kCplDpaGykC3kDnlC3pAvNCvkDwVCwVA4lAzNDn0WmhtaGFoUWhxaEloZ+i5U
# data HloXqgj9ENoT+il0IHQwdCh0NHQ8dDL0d+if0L3Qg9DD0LPQ89Db0LvQhxAjTIQrhauEq4arheuE
# data 64YbhD8JNw63CrcOtw23C3cIdwx3CueFe4R7hnuFe4f7hvuF+4cHhgeFB4eHhIeGh4WHh0eGx4Q/
# data DU8JTwvPCDPDBWFRWBbWhc3hknBp2BK2hm1hd9gTnhX2hwPhcDgaToZnh9PhbHhO+LPw3PC88ILw
# data wvDX4cXhJeGl4eXhVeHV4e/C5eG14XXh9eEN4Y3hTeHN4S3hreGK8PbwzvCu8O7wvvCP4QPhw+Gf
# data w/8LHw+fCJ8MnwqfDv8SPhs+F/41fD78W/j38MXw5fCf4avha+Hr4Rvhv8M3w7fCt8P3w4/DT8PP
# data w6/Cr8Nvw0SkUqRypEqkaqRapHqkRqRmpE6kXqR+pGGkcaRJpFmkZaRVpHWkWyQv0jPSK9I70jfS
# data PzIwMigyODIkMiwyPDIiMioyLjIxMjkyJTItwoywIuwIJ0JFRBFxRBKRRmQReaQoooyoIuqIJqKN
# data 6CL6SHHEEDFGTBFzpCTijLgi3ogvMisSi8QjqcicyLzI/MjCyKLI4si3kWWR8sjayLrI+siWyNbI
# data tkhFZHvk+8jOyK7I7sgPkb2RfZGfIgciRyI/R45HTkZ+iZyPXIhcjPwZuRK5FrkeuRG5FbkbuRd5
# data Enka+TfyX+R15H2EiFaOVolWi9aO1onWjdaL1o82jDaPto62iXaOdol2jXaL5kX7R4dFR0VHRydH
# data 2VFBVBgVRcVRSbQoqozqo4aoMWqKlkWtUXvUEXVFPdFwNBFNRlPRdDQTnRNdEP06uji6PLo5ui26
# data Pborujv6Q3RfdH/0QPRw9Fj0ePRU9Ez0bPTX6IXolei16PXo39Fb0dvRB9En0XfRj9E6sYaxRrFm
# data sZaxdrEOsZ6xXrGhsWGx4bERsZGxUbHRsYmxqbFpsekxfkwYk8ZUMV3MErPF3DFPzBvzx6KxWCwR
# data +yy2KLY4tipWHlsX2xTbHNsS2xnbHTsQOxb7JXYm9mvst9ifsZuxu7G3sY+xqvGG8abxbvHu8WHx
# data UfGZcTLOjLPi7DgVF8WlcUXcEDfGzfGyuDvuiXvjvvisuD8eiAfjoXg4Pjuejmfi2fj8+JfxxfEl
# data 8ZXxVfE18fL42vi6+Ib45viW+Nb49viO+PfxH+I/xQ/Hj8Z/jh+LH4+fiJ+O/xI/Ez8bPx+/GL8U
# data vxy/Gr8Wvxm/G38YfxR/En8a/zf+LP48/l/8dfxDnJGolKicqJ6okaiZqJWom/gk0SjRJNEs0TzR
# data MtE60TbRIdEx0SnRJdE90SfRPzEoMTQxMjEmMTYxJTE1MS2RnyAT3IQgIUzIE8qEKqFOmBOlCVvC
# data kfAmfIlZCX8inIgkYolkIp3IJuYnFiSWJsoT6xMbEhsTmxMViR2JHxL7Ej8ljiaOJ04kzibOJX5N
# data XE5cT9xK3Es8SrxOfEhUTtZKNko2STZNtkp2SHZMDkgOT45Kjkt+mpyUzE/OTFJJQVKYLEoqksqk
# data KqlO6pL6pCFpTJqTpUlL0pmclfQnA8lQMpyMJmPJZDKdzCbnJb9KLk6uSK5Krk9uTG5N7kzuTR5I
# data HkweSR5NHkueTp5Lnk/+lryYvJS8lvwr+XfyZvJW8k7ySfJp8lnyefK/5Ovku+SHZKVUrVSD1Cep
# data RqkWqZapVqkOqS6pHqmeqX6pQakhqfGpT1PSlCylSXlTgVQoFUnFUwdSB1OHU0dSR1M/p/6XOpY6
# data njqROpk6nfoldSZ1NnUudSH1R+rP1NXU36lbqdup+6nHqWcpxuzqs8fMnjrbPTs1e/bs+bOrp7um
# data NWljell6eXpFemV6VXp1+rv0mnR5em16XXp9emN6U3pzekt6W7oivT29I/19emd6V3p3+of03vS+
# data 9I/p/emf0gfSB9OH0ofTR9JH0/9LH0sfT59In0yfSp9O/5I+mz6X/jV9Pv1b+kL69/TF9KX0H+nL
# data 6T/TV9JX09fS19M30n+l/07fTN9K307/k76Tvpu+n36Qfph+lH6cfpJ+mv43/Sz9PP0i/TL9Kv1f
# data +nX6Tfpt+l36ffpD+mOakSEylTKVM1UyVTPVMtUzNTK1MrUzdTJ1M/Uy9TMNMg0zn2QaZRpnmmSa
# data ZpplmmdaZFpmWmVaZ9pk2mXaZzpkOmY6ZTpnumS6Zrpl8jLdMz0yPTO9Mr0zfTJ9M/0y/TMDMgMz
# data gzKDM0MyQzPjM5MzUzLTMvkZXkaUKcooMsUZQ8aacWXcGU8mnIllUpnZmUzmi8zCTJts22y7bIds
# data x2ynbOdsl2zXbLdsXrZ7tke2Z7ZXtne2T7Zvtl+2f3ZAdmB2UHZwdkh2aHZYdnh2RHZkdlR2dHZM
# data dmx2XHZ8dkJ2YvbT7KTs5OyU7NTstOz07IxsfnZmlswys6wsN0tleVl+tiArzIqy4qwkW5iVZuXZ
# data oqwiq8yqspr/x96bgDV5bW3D+0kChACCioqKGIIKqIyi4EBlCFHqgFXbYtViCEFSQxKToDhVtLW1
# data KiQpSQghDbZ2sKNatVVbi3bwtD3VSkdttfa0Kgq2gkNBUPKv/TwPECJ9z3n//3vf67+ub9+9btZe
# data e6+99jwlYMuXl68oLy7XlOvK9eUl5avKV5dvKn+6fEv5tvLt5aZyc3lt+a7yfeX7yw+UHyw/VH6k
# data /MPyj8rryj8p/7T8RPk/y78qP1X+dXl9+Q/lP5b/VP5z+fnyX8ovlP9efrH8SnljeVP5tfLr5TfL
# data b5e3lreV3ylvL+8ov1fuVeFbIajwrwisCK4YURFWMbJCVBFREV0xtmJ8RWxFXEVCxcSKyRVTKlIr
# data 0irSKzIqxBUzKmZWZFc8WDGr4qGK+RWLKgorFBXKiuIKdYWmQluhr1hVsb5iY8Wmii0Vz1YYKowV
# data 5gpHhbPizYq3KvZUvFtxpOJURaFhuaHIoDCsMCgNxQaVQW3QGFYatAadQW8oMawyrDaUGtYY1hrW
# data GdYbNhieNGw0bDJsNjxleNqwxfCM4VnDVsNzhm2G7YZyQ4XBYDAaTIZKg9lgMVgNVQabodpgN9QY
# data HAanodawy7Db8LrhTcNewz7De4bDhqOGjwzHDR8bPjV8ZviH4XPDKcNpQ73hW8N3hu8NZwxnDT8b
# data zhnOG34xXDD8ZrhouGS4bLhiuGpoNDQZ/jD8aWg23DS0GtoMdwz3DMhIGTlGrpFn9DJ6G32NAqOf
# data McAYaAwy9jcOMAYbBxuHGIcZhxtHGMOMI41CY7hRZBxjjDHGGuOME42TjCnGqcZpxgeM6cYMo9g4
# data wzjHmGOcZ3zION+4wPioMde42JhvlBnlxiJjsVFl1BtLjBuMG41lxs3Gp4xbjduNJmOl0WKsMlYb
# data a4wvGF80vmTcZXzV+IbxLeM7xj3GvcZ9xv3GA8aDxveMh4yHjUeMHxg/Mh43fmr8zPgP45fGU8av
# data jaeN9cZvjT8afzaeM543/sv4m/GyscF4xdhk/MN43XjL2Ga8Z+w0ckw801BTmElkijDFmRJMk02Z
# data Jokp2/SgaZZptmmOaa4pxzTPNN/0qOkx01LT4yapKd8kMxWY5CaF6QmT0qQyqU0a00qT1qQ3lZhW
# data mVabSk1rTBtMT5o2mraYnjU9Z9pu2mEqNxlNJtPzJrupxvSSaZfpDdPbpndMe0wHTAdNR0z/MH1h
# data +tL0lemk6ZTpa1O96ZxJ/3zF8+88//nzD1Q+UWmo/LLyh8oHzCvMW8zPmJ81bzU/Z95m3m7eYS43
# data V5gNZqP5eXOl2Wy2mKvM1Wa7ucbsML9gdpprzTvNL5pfMu8yv2x+xfyq+TXzbvPr5jfMb5rfMr9t
# data fse8x7zXvM/8rnm/+YD5oPk98/vmQ+bD5iPmD8wfmo+aPzLXmY+Zj5s/Nn9i/tT8mfmE+XPzF+Yv
# data zf80f2U+aT5lPm2uN39j/t78g/lH8xnzWfPP5nPm8+ZfzBfMv5r/Zf7N/Lv5ovmSucF8xXzV3Ghu
# data Ml8z/2H+03zd3GxuMd8w3zTfMt82/2VuNbeZ75jbzXfN98ydZpcZWSgLx8K18CxeFm+Lj4Vv8bUI
# data LH4Wf0uApZ8l0BJk6W8ZYBloCbYMsgy2DLGEWIZahlmGW0ZYwiwjLeEWkSXCMsoy2jLGEmWJtoy1
# data jLOMt8RYYi1xlnhLgiXRkmSZaJlkSbakWCZbplimWqZZHrBMt6RZ0i0ZFrElyyKxzLBkWx60zLbM
# data scy15FjmWR6yzLcssCy0PGJ51JJrWWRZbFliWWp53JJnkVryLTJLgUVuKbQstxRZFJYnLCssSkux
# data RW3RWFZatBadZZVlo+WK5aql0dJk+cPyp+W6pdnSYrlhuWm5Zblt+cvSammz3LG0Wzosdy33LJ0W
# data ZKWsHCvXyrN6Wb2tfKuvVWD1s/pbA6z9rIHWIGt/6wBrsHWQdbB1iHWodZg11DrCOtIabhVZx1pj
# data rQnWROsEa5J1onWSdap1mjXVOt2aZs2wiq1ZVol1hnWmNds6yzrbOsc6z7rQ+rB1sTXPKrXmWwus
# data y61FVoX1CavSqrXqrSXWVdbV1i3WZ6xbrdut5VaD1Wg1W6usNmu11WF9zbrXut/6nvWw9UPrUetH
# data 1mPW49ZPrZ9ZT1j/Yf3C+pX1pPWU9WvrN9bvrb9ar1ivWhut1603rX9ZW613rJ1WVEVV8aq8q3yq
# data +FW+VQFV/aoCqwZWDa4KrQqrGlsVUxVflViVUjW56oGq+VULqh6pWlS1uOrxqmVV0qr8KnmVokpX
# data pa9aVbW+akvV9qryKlPV81XmKlvVzqpdVW9WvV21p+rdqgNVl6saqq5WNVY1VV2r+qPqZtXtqr+q
# data SmyrbKttpbY1trW2dbb1tg22J20bbWW2TbbNtqdsT9u22J6xPWvbanvOts22w1ZuM9iMNpOt0ma2
# data WW1VNpvNbquxOWwv2Jy2WttO24u2l2wv216xvWp7zXbKVm/7xvat7XvbGdtZ20+2X2wXbA22K7aA
# data 6qDq2OqF1Q9Xy6rl1curi6oV1U9Ur6hWVhdXq6rV1ZrqldXaan11SfWq6tXVa6vXV2+o3lhdVr2p
# data +unqLdXPVD9bvbV6W/X26vJqQ7Wx2lT9fHVltbnaUm2trqq2VVdXv1K9u1ppL7ar7Gq7xr7SrrPr
# data 7SX2VfbV9lL7Gvta+zr7evsG+5P2jfYy+yb7ZvvT9i32Z+zP2rfat9m323fYDXaj3WR/3l5pt9qr
# data 7Da73V5jd9hfsDvttfad9hftL9l32V+2v2J/zb7bvte+z/6e/X37IfsR+4f2Y/bj9o/tn9n/af/K
# data Xm//1n7GfsH+L/tle5P9D/t1+x17h51bw68JrBlYM7ImoiauJrFmas20mvSajJrMGnFNVs2Mmpk1
# data 2TVzanJqHqpZWLPesdGxybHZscXxjONZx1bHdke5o8JhdJgczzvMDovD7qhxOBxOR61jp+NFx0uO
# data XY6XHa84XnW85tjteN3xpuNtxzuOvY59jncd+x0HHAcd7znedxxyHHF84PjQcdTxieNTx2eOE45/
# data OL50/NPxleOk45Tja8dpx7eO7xzfO35w/Og44zjrOOc47/jFccHxm2OkU+gMd4qcEc7RzjHOKGe0
# data c6xznHO8M8YZ50xwJjonOCc6JzmTnSnOyc4pzlTnA87pznRnhjPTKXZmOSXOGc6Zzmzng85ZztnO
# data uc4c50POh52POnOdjzkXO5c4H3fKnAXOQudyZ5FT4XzCucKpdBY7Nc6VTp3zSedG52bns86tzu3O
# data 552Vzhectc5XnQech5wfOI86P3J+6vzCedJ5yvm1s975nfOM82fnOed55wXnr87fnJecDc6rzkbn
# data decdZ4fzrrPT6VcbUNuvNqh2YO2Q2qG1wlpR7fjauNrk2sm1U2tTax+oFdfOq32odmNtWe1TtU/X
# data bql9pvbZ2q21z9Vuq91eu6O2utZeW1NbW7uzFqFUhFAa0I+VQawcw8qJrOSy0puVwazsx8oAVo5m
# data 5QBWRrGSw8oQVvqyUsDKLqTd7NxIsWEeWx+sz5j7MB3HZX11pRcAnxzW+aVEnIPWifRrNHLRFFGB
# data PF80XqTWMUGFVAWaSlqMk2RatU4Xo1erlbIiqUIVky/VySF1lVyrU6hVYJCcDKpUKytS6OUy/P9e
# data hThpccGkJNEGREBAQEBAQEBAQEBAQEBAQEBAQEBAQEBAQEBAQEBAQEBAQEBAQEBAQEBAQEBAQEBA
# data QEBAQEBAQEBAQEBAQEBAQEBAQEBAQEBAQEBAQEBAQEBAQEBAQEBAQEBAQEBAQEBAQEBAQEBAQEBA
# data QEBAQEBAQEBAQEBAQEBAQEBAQEBAQEBAQEBAQEBAQEBAQEBAQEBAQEBAQEBAQEBAQEBAQEBAQEBA
# data QEBAQEDw38IrUxGSA3MPI1R0mJFa4Hrg1A8Reo6VVpC7gG+z8gjwU+ApVj4FNrffQ+gu0Pt9hOa/
# data iVAIyGUgwyF9EcgokHHAycBM4INA/T6ElGD3UB8+VJAn6P0ePyNBjgaOAyYCw74EXyDTgDOAc4GP
# data Ah8Hyt9n/OqAG95n2rr8U4RuQbgTyD+E0ABgKHAMMB44BSgGzgXmApOPIJR/iGm/EuQqYBkweC9C
# data h6COHwLtQNkeqNMbCB2D8MdA9VGGz77PyO3vM5xznGHCGYaG9xnGf8qw8n2GVSxrWDkSfM//Gtrx
# data FfT7WYQ+Aoq/gLJAngB+CRRAOZNPIhQJthHAL15HaBvU1Q7cD/wZ+CeQgn7uD7zz7r9vx0Hwuwq4
# data BVgBfB34LrAKuBOoAW4EbgWagHbgLuBbwG+g3ueAn4GfeuB54FXgKeBPQCfwReBrwJUwB9KAb0BY
# data CcwH7gMuBi4EJrLzBEMAMhDIg/o/eQChzRA2Ar32MnG+IC9CuVeA14DNeJ5AnC+06y0Yx1rQ3wEe
# data AZ4AngHf/wJ6w1iHAROA6aycxcr5rCwCqlm5HlgBdAL3AP8JrAe2ADuB/T4Af8DRwEnA1cAtwB3A
# data F4HvAg8DvwB+C7wG/AvIhToKgGHALOA2oAm4F3gE+CWwHvgL8AqQB+PeDxgDnAKcAZwLfBiYd5SZ
# data swqQOuAGPCeBJqANWAt8DXiAlSeBPwEbWIk+groAg4ETgKnAR4DLgE8AVwI3ASuAe4FHgJ8CT7Hy
# data e+A54GXgHSC3jlmDwR8yMojVR7ByFCuzWJnDyidYWcbKfaz8gJWfs/JrVv7OykZWtrIy4BhbPiuT
# data WDmVlY+wsvYTRhayuo6VZax8iZWHWPktK39iZTsrA48zcjDIZOBDwE+APwEvAptYeYOVd4HeH0M9
# data gRHAscApwDnASqAd+BrwHeAh4MfAvz5m5os/1HkgcAww7RNmT3uQlQtZKWWlipXrQG4G7gA6gLuA
# data PwEvAluBFNR9CB4X3FdAMXAhcCUeA+BHwFPAn3GbgT6fwX4KHAOcCZzPykWsXAZ8AqgHrgNuAe4A
# data 7gIeBh4Dfgn8DvgvYNNnzFlzA+RdIPcEczbhMyoAwkNOMDIGKDnB9MMikMuAk6D+GlZuZ+UuVn7C
# data yt9Z2cbK0H8wMomV2awsYOVaVtaw8nVWHgfZCLwF5H2OkB9wFDAWOBU4E5gLLAKWADcAq4G7gPuA
# data H7DyFLAZOOEoI1uBAtjn+wNDgKIvmLMokZUzWbmZlTtYWc3Kf7DyV1aO/pKReaxc92XvM76C1S2s
# data dLDyI1aeAnkGeAM47J8wH4CPAauAF4B3gDO+YuJXgtxwEPYHkNuBzwMdwLeA3nBOiYDjgROAqcBF
# data QBkrt5xkzuhXWbmflUdZ+SUr8TzAsh70n4GXgDeALuz3FPg9xUgxK2cB5wMXsXIZKzWsXMvKp4EV
# data p5j+toGsPcXIXcA3gAdYeRz4T+D3QF84nwcCI4DxwNnAR4Bq4BpgDfAVVr4F3A88CvwW+BPwX18z
# data 6/5PkB3AIafh3gScCJwGlJ5m9nksVcBNwArga8ADwOPAz4G/AK+w8jbwLnBCPdQH+AhwKbAAWAbc
# data xkoT0AncDfwA+DErvwB+CzzPyovAdiDvG0b2AzkcKAImAqexEvfDbJALvmEk1h8DWQDUA9cB9wAP
# data s/IL4Gngj6xsZCX3WzgjgENYOYqVCawUAx8FSoF6oJ2V9cC7QO53YAccBpwElAAXAJcCi4Frgdbv
# data mHNpJ8g3gEeAnwJPAc8ArwBvAO8Afb+HtgCHAccCk4Bi4FygAqhj5VpWPsvKnax8DXgAeAx4Gnge
# data +AfwFisFPzCyPyvDQI4GjgfmABcBlwGXs3I1K58Gmn5g1lsNyJeAbwEPA08AvwX+in0CuT/CPAOO
# data AEayMpaVKaycBswEzgE+CnwcKAcqgauAZax8Fvg6cC/wKPBTVv6TlT8DLwGvA73gvjvgDHPnjmXl
# data RFZmgMwBLgIqgBrgauCTwC34ngysBb4KPAz8BHgS+CPwIvBPVt5mpRfcP/2Bg4ERwBhgGvBB4EPA
# data XGAeMB9sC88y/UbBdWccl5ETQfqDTBsLfQXy2G6EhoJ8upmDhoPkAYcBt4Ieyuq3O13qA5DZC+t8
# data 2ONA3gJdALIe/PmBDAIOYt9dEIV2dHIQB6QRfgSD7A8cAtwbyYTPQCUGYAmFDQQJblEYKztcLjW4
# data 53eCtIGdi9FRM8gfoLB2kAu5//k7cMc9Tnd49ljC/xP8O2TH9oR5MBNWwRunDLgNaAbOgreK9g3m
# data TYTfRl1vIPwe8vqEeR/hd9I8yPs6vN2/t8DZsorx53LD//RnB+7l/G+UR0BAQEBAQEBAQEBAQEBA
# data QEBAQEBAQEBAQEBAQEBAQEBAQEBAQEBAQEBAQEBAQEBAQEBAQEBAQEBAQEBAQEBAQEBAQEBAQEBA
# data QEBAQEBAQEBAQEBAQEBAQEBAQEBAQEBAQEBAQEBAQEBAQEBAQEBAQEBAQEBAQEBAQEBAQEBAQEBA
# data QEBAQEBAQEBAQEBAQEBAQEBAQEBAQEBAQEBAQEBAQEBAQEBAQEBAQEBAQEBAQEBAQEBAQEBAQEBA
# data QEBAQPC/iRmZmVOEUWJ5vkKqEiYkxibFxsdMjGZDKD0RTKRyab4CUVEQ9EqOSUfeAp90PuXLEfAG
# data 8AZSwdQgagg3hBpKDeOEUiIKxeqKdHqtXpqPYlVqvTx2uaokNr9EoSyIURSgWIVKL9dqEB1bJNUV
# data odiCNSrdmmJG6rVMyiq5VqdQq3opeZCmlSuxHRPQKPXYnwJ+6uWl8LMQFEhSF0j1UhSbPn9OrLxU
# data UVCKYuVFeYVaabGcrVF6RnaMXrqc1TRS2QrpcjnjKk+q1UrXMK66wtgdXaBWTddSWqyQQc3UeiYJ
# data xebrdChWpi4ulqv0TLlSvV6ryC/Ry3X/nbHwA/oAOUA9xXCUWzqPlWFAirWzUQyHutlRrBwD/Mvl
# data UmO7AxTDNDc/PJbxbNnY7hbFMMgbRht0LmsTBExhdWzH4zOs595fLi7DxZb7gx/Dj93K5bCcA+xk
# data 7Wz+DHFeL9ZXl/0SoC+b54w/y2G92wFVQXLWLgO4N5KhkcOkD3GzU7H+vXFdxzL076OfFW52s8cy
# data vMvtbYepd7ObGcuwdG2PHZ+Va93sju1myO+j3DK38f18N8OXnffbbWXsNJtBKmdQNLE/fw+7Sjd/
# data erDB5PVR7gtu868UbDCFfdi96WZnAxtMfR92h4H92DnzdDMHeH+5mJ8BA1m7rWC39W/s6tl2YLsd
# data YLcD7FDA/eX+wvYxbXcP7O5RdEYvj/nS4O6vE+w6KXrNeZZ7zc2uawWEHL+/3BusX2wRcpwL5KCv
# data LnPvs2tl/cWzOrYL81i/FBuA3Jqu+ElgN6GPdd5TN3begl0Qdb/d/81QqpcrVHA0/U+WEQ9Ijo+n
# data Zfx9MiEhOTmxK46NT05KSETC+P+NDijR6aVaKPL/0vGPCI/LV6jidEWCCOGCeeLcmNkKmVylk8dk
# data F8CprShUyLVThOkz5s2OmQA3ILVKuUagk+uFMfISQUmxVLdCGJ+cLMiX6uSpRXq9RjclLk4j1ek0
# data aq0+Nl+hVGDiK0BcaXd8DD3l4lbL8+NWamXqArlAKpOpS1R6XWocvjfEKUvjJ8UVl+gUspiuFIFM
# data K6frI1WmjuqKjOsqQFAoVSijooXrhBot3KMKhZHrRMVynQ5uL6IpotE60YYlqkihaFSCaKoQbj56
# data YcJU4QYBNE1Z0CvXaB1jJVwvfEKnVhUqlHAng6ZCZKIIZxFotHKNVCvPY6uQp9OrtXLsQyAEFKq1
# data Qpys0gsVKiHdGMi6rqu+o+PGbgA3BWraGGOxMKYALJg8IuFS4ZgxEBcujJl9f2xMTq+49euFWrm+
# data RAuX0253Grm2WKHDd0Jd6qio2Zl56bNnp2YKlTphjNKtnOg+M8tgDLFNjw8RbsV0jNVj109nsXps
# data dHfeqdCdOqmMdlGgVsnpgKKQaQJ21tVyz6a5xU8V6ovkqu5aFK8oUECXFwthv+hlmPhAXIF8VZyq
# data RKnE1Wd7zr0Az0YVKgRuffwfVMWtn/8rv/+ul7vz3t/Pf9PHBdrVpTE0lgihe6Fb4aesqFhdcF83
# data uHl073260+ku71kobN0XM+3sFe/R6WBSeF9W907qI4XupvsK62sA2Lh4wd+tH5wRr2Bh5JUDr14y
# data vH/pbdulzbsvv/DU1WrjxUPll9/e1fDiO7+XbY4UrFZrV0CfF6/Qy4s1eFzj9MUaer+IwftAzEpt
# data bC4NuuuZpS7QSVfJC1IFeq1UI4zUFjNtxZ7iiuTSAnhDwZrUFuNpx0SDynSnCiLozN09JuzKzkRP
# data hSZGCrNysxey3pkSI4UzH54nzJ67ULgwa/4cgVa+skSu08MuEUX3R4RwvvwJuUwvVNMPuLXyAugi
# data 2Blh09UJ5auglNW4KChPqJNrwQbWllynitQLpQWg6RUwh6RCnDGW9leiVBRDsVCvSUnMBGW3sxKt
# data UpgqxPtf1/YHG1tciU5L7/gynByzslC3QBgTo9Gq9WphJLOHR0KESg1RpWuEkWMjhUu6J0pMjEyt
# data UkHdY/SKYrm6RC+cAHHF0lJaFyazCmycclw/4YTE5Ekp7vnThZFz1GsVSqU0bmJsfCSesv/1sSGM
# data EXuOFlOLQsVyYYwgWoA3WZgSbCeDLT6L4pbLVXKtVC9n1iAzuS5X7by833Klznm54pVLleZLla8z
# data Py8/92bDzk2XHeWXtr1Iz7LF4CWKPh0ggP2LhJFpsfikisTepkSLoFvjmQnPuO7lzvHGlTrzpRrn
# data xSM7Gj44AK5pp9DbqX14pd/QkMZ6FqyQr/lbM+a0zAOTLmt2P4EYeh+JjFw/dnG4NGZtesxj8TGT
# data 82KWwj7CNp5u5KVn375c/g7uCMtWXKuuLQS3eF0EuNkAvauUCxMSU9yb13fmrtKh9rh0epAju0aT
# data XeC9B7NoYld8DA6W6IvidDKpKgauAtMjx4p62pdKN4neCmm3ns1w7L30Qpl7MwRuzYD6sM2YmJDY
# data RzM8Mns0Qwg9uHjKcljORVOWLv23BTP91/sCQXtaL+w+GZbDpieMyVopjHzco3uWdPfPkn/XQUum
# data L4ZRhbGFgY2NmzI9dUze6HFPxiwdNyryP2zhmFHroGYRY5dM3zCGaalojEeXjxF1Hz//SbMjhFl4
# data 54GTX5gPlS6AnWyu+MEFOXNhQ5OptQWxwuxCoVQllKtwKVphoVZdjHW1EmsKFdy8YSfQwzkIrphj
# data QgdbW7FUCTepYvAG96meTVJRDPe58fS+iHtGrVWspfMKlQrVCqFOD7uKEG8UuljBSi0sop5BYbY/
# data dljwPkjvCmDUNfYrtd0zWPFIRs781fGzZixXj43u3rhWavOYjWbdSu3o0aljN3hem1iDrhnUPVTj
# data 4vAcgqLcT+te+ZgsqfjEZ6KgiIgehxuYlZ0auT4yNTWya3R6HHr6ZdbASi1eAsvlwsSkrgO7JxpW
# data RmJ8UkpPQlQUkyYcLUyKht0tRr6ya3+jC+pag4xCF0ff4fPgjCjW6Lvvvz3HJm6W5y3jb+7m42Hd
# data d4XwSHrc2FlnzPDRvuRKnfzfO+3bVbcTuJts6NUIuHzseb/BvNt9KxemazRCZglc/3DHpcPvXXLs
# data vvzc9suOIxcPbYM7yZV3XqbXl0q9mn5HyOBAjIFZH1OYIIwDt7K4Eg0+GPHTQa4qSMUdHQXG0cJx
# data woTkidHRAqVUp09NmZQQnyBYXQSnJjMc2ASPEz7OIB/dleyrQaeUw2Yygbly93n0adRK5XTPrZSe
# data 8HBq6hWqErmga578p4dcr4ywaPXyvz2j3By433jpTN1rDINudPcGz8TET46PpiuGuwWX352Rrkbv
# data Bd1ryC+9/273OME49jlOog2RvUubkNK1zXUf1eDnSt2zlx21jJ+rz5Zftu5tqP7g0lELe9B05Y/v
# data 2RyYS908qRaaih/IUFH1KgVscTFwyS+BnWuBXB+TqVavUMBth7nExArnyumbnUKnUUrX4IVSHNvL
# data oYy2xy8M6eoVwsheaUKhXq1Ur5Zro0ZBhz0pjHscnuQxTI4pixdP0WmkMjk+veLYhekOXUl+VNzj
# data ix+fsnRsb9vxIlH0VCHUR6EHv+M140VT6Qhsv0Q7Km68UCQaL9QsTlgaPfU+r7D0IROuy2JxwdLF
# data Oeqli+cUL12cLl26OFuxdPFc1dLUOLzduFc8HKynulehQF0sVahSl8RO73UsRi2eukTbY7Z+VHRc
# data tFAlL9X3XQ1cQ7pTFmQtWCBOX5ie2nNyjs4bnxo7bkkcPjfBCdy4danY/t94EsMz52G4jGeLUxeD
# data FyZziaKgz7wbPPSsuWLYG7A/XBzuBMgZ3TWbYYeaKsQ7Fo4dT9fIw0Ok5wW498xjd1x2voh6X3jw
# data GoA5zawBmNMXjz5z6fD+S4a9l9998bLjOeaiesmw52LdC/DqarA/zcx15qpH723uRf1/fL31moX0
# data o6z7KdfzxI2jr0TMZ0TsY+7+SzxbXbquDdveu1y2qY+6ul/Junvnge4nHYxD8Sr315zHe/a/XyT7
# data 0Oy7FvdvWW4HDeP28lbjpW21zE7Vywv9rIxnN5/u054+O5gNUkB/+sJUt+Ht5y59tIXZDa+8t+Vy
# data 1Xt972UC5vO/ldoYjWr5/+xnjP/l57+J8YmTkpM8P/9NAEE+//1fwMas2RKK6vkmhIui6O9F/vBB
# data KAl/x4jTeMgrCQmRANJC0XD6u7XgRIS6yGe/3+n6Xgh/x5TkxjSKYVc61+372a7vaIeyaVQf38sc
# data SGToxX5rg9MdnZgUTSVElFJMuTgdf//2cicmRbMN9Da2Xt3fTVK9v0se5ZaGKUzsoRkx7Ep76JK+
# data oK++9Ga/D54P6e71K4AyCqie9mEZzPbDjLkPI+WUMck/f/39cxOyflh146mL76sePjk5Dg7AOGVB
# data DNxjS0pjpNriosJYnTp2gvv3YP/J91ejvLrGVeD2LTPWh6Cn3ewGABe76SKg21er9PedD3jYUx76
# data Ex76WA99joeu9dCPeJQX75G+0EMf7Kb3ByZ7pPM9dImH/Rce5QV52Id66KiwUFmiK0KaEr2sCDYN
# data ab5aq0c6fYFChfLypDq4Iejz8C6MCpfL9TpI0SrlKlQsL4b7GdZkOo0K26tL9DhWpllDxxZpIbus
# data VJpXqFBJlfDYxYnF8PKFaJgGsjy8Renz8OUIaaUKnRzhWDwdJqEZs7MzMvMSY5NQXvbCOXlwQZAv
# data V+j0cu3COZlKOBUWSvOV2M/yYrWK9ZPHmPZp2D1HOPQ66vmvLw2vxG1u/RasUATgvGZWx3Mf/37B
# data Tla2uSj29w04tLwI+iBYDFewhHl6DUt/hJqxDEToFpbQ8XexHIjQbpCDYdG8hSXk24slLLoDWMJ+
# data dQhLGPQPsfRF6BiWMO0/xdIPoc+xBP9fYQk1PY1lP4S+wxIacQZLmBjnsIQF+iuWg2AepcVc/RCh
# data Jn7Z0Su8X2Mu8X6tvdTvV8Ov/OaPLi1ph1VwwvDbyC93/Lak/cNLXeGFbuHZbmGxW3iaWzjJLTze
# data LTzKLRzqFg52C/u7hXlu4bt3esK33MLXIBxztTkn7QYVfqHt030rZ7391/rUDnHg21GSxW3c+GFF
# data rtYD14WHKWEAxB+90mx4IjtKskbsarVeH7dEMO5GfWbY/tto45/fBNw4l+lViUb1ixi/MKfZlWh8
# data /eRVKjFKQkV42blmVEk1D72Hon467WULaBnvi5qr7qKWQC/Uwhf4v/EH/yFJmWSmZEXoF20ozafy
# data 5FV/cXlbShpqjr4TJHlIgppH36EiGkOea+PHczoErT4tfhzv59+9XaZ+90zA7euFObc+1O7XuMLX
# data HQm4sVGTWDZF8tStjZmtmv1l6sYhEftXulpXXZ8gEUkWZj3wLXciEkGegpzmMsHbKCNrSr3P6Jxm
# data xKdGxYn3ZOScETfy05uHouZrbfEz+eGlYtQ8+U7czABRtgSHs+/EzPS2J9DhzDvjZiJRfzqceid6
# data 1jrx4iK/faj5hzaB0NWacX30LNyDIdCD3tczQ3MzctOXNPhUU0k/rfQTH25A4V62k1f5A6hmW/t5
# data kLn7/EZ4NX2LuM0+3LHt3JvBbejY+EYuN2IhlbA160q9Tw2VOEL8aoNmac5fLSupiUIx1VzU6S/h
# data N/EQHdMs7dwqeaEB1VXcoej98UQ4QhdgMzsH/B54Cvh5G4VyIQ1a7Afsx/nwCQnvAHXgQlvITq9d
# data djHEcfkHeDMfg0PS1frxn67Wi38+3UrRv18UHF97KVhYe4kbb/iVI6xsgNPt9zBXHLXI5WpUgs08
# data fO7N9Jnl82CpeJ14rfipDO5pr1nf5nL3hczQzEB1R8DmEPBB4Gy8J8/0nVUq9n1wnXj4sLXis4FU
# data 0y4qO6h3HiPY7gCGApfhPAcFswQPYu/DS1cc9gXLiH186HncyzOhtnUu71mUaJ14mIZ/9DHIc+0v
# data Cs3E+z2EpwA/hf7hjuC2USN8BU9ltNdrZrQdDIP8jxWNKKXGJpxdUsoZG3faWTos501+DLVR7NUc
# data 75XVGDyobYmr9bE/S5e6Wh/5M5geaWrcc3Uvo1Qhr3kaT9xoDd5al7IU16EfncoZ1++s/yzv5une
# data 68Q2iJ/2p2AWgno9tqztKFwwxpxqSBXehLr0w+2DC8cvUM9juK4QfhWk5iBPwp+bFfKk+JUMVK85
# data qi0KbqOGLwjVLeOO27fwVr2rdZerBfLrwbb1oLckQELt6S9JkQRLXK0GFy/c1foL/IwH7SdX6L5w
# data SRSEvnddaBMfQyJYnRN4SbxUcwb/zNnMFEhZRef4zMXd23yUO9Zct2/J60tmpfHDM2/CyT4ZNfqj
# data ssYF3NZ6KvEilCl86tAfGijTZzQSfuKb3u51i9dM8ajUT5o+4XCbNnNzGtM4wR3et35+95t3n2rk
# data cJ9q5HHPvHv1G83RtoNUFE/STxJ22iecah5yTzgetXB8UAvlFXjap0mMFCgNUfFUs+BeGnoZCZJQ
# data jNc574gJmhRJ29FhwtsN+oep1FHDoN8ibzfsu41y+Adjv6Gi/OsFEYsyQ2ZxEl7s4A7M5e+FlN11
# data 0Mp4/lFOinfUgDMXrqBmXn9B//5B/sgvgttBNVPxaUGNDZ+jKw0BtH6xQQrzKO2GNJGfzZ+5TrxG
# data XAp7nPIP7OXnhhDhWWj3m2+88cYPcBlywWWgagSei7PCIscJzo6clXNrg3Zk9kjIN2gCk3PeH0Nn
# data +SRQKbhGw319okYwdRCEBoWGjhk8+MG1Yk7TU1zbE/yjwWw4d0VbwwA2HKK80RDEhs8orzX0gxI2
# data agOy+3WXcLIBCX+FOrU0Nzc7oU6fQZ1qYX3rIVwEXAKcB5wGlEFaBzAoWnOQcya+nbrlezpw1hFR
# data YHYQ+Mtla/zXNWry7FA810YUCcGGHtPJfwb9kenV7OP1Vppl6fhM88OhRVRS6LLGhmuwtwwEn/uA
# data KQczw7wkuCdCoZ5vaIdnh4LfFazfL6/BHs+jolAH7xavhcfLaeQF92fG/+7QCE68dwzq4N7c1SLg
# data MjKZ+3ITl/d53ahpL7ec5u6/fTnH96wv+H1Hy8/27fb7TYNQknIU1ZmhHh8MR+gFqMc0CMsgvJmu
# data E6/05ZZBXo4Y7pkdGdRZc4bgTD8Y34DEfnQvlrG1W3+N08HrT43+Kohq9qGoJK92qoWzNGJfRiPF
# data /fld7sMpR0UQam/4C/p2BPheCr7hvJzhI9kqMUnCJGjUgQz/n+FcfHbNUGoi30ZFzIf1dMw1J+uv
# data n6mk5gY0GvZnQWtDRhHVlE4FHTRlCH4KgXqcEoVkh0A9TGw9Uq6hseHnnyqqzAirP17EacrgVmcM
# data recqKjMG12fCz4H1VJEZlSn2NW0O9Pt5c8ZXdSiCing6g3/OlHGgDgkpYYg46CiKuN2AIpCwrUEF
# data 9bUMQyiCqW/Os8inpb/Xlr3+kk0SOHk6vG4IJQFw9vokfhNEJbpaLzeNk4zWUCIU7i1EZldruWss
# data nNze4YjWnnH5RqDwYRK+xKfF1wvHbIAYPlhHSbC2ysWP8BVFSxhrteshOMtdrfzOvS2IH3nucIt3
# data YL/z3sneEVzIkULnWOriRniLJrM5HnF57cV3i2FtXkFeEcPavNEwCWcyMnNSYEd1URN3Z/meRrHX
# data 65dm/VHf2oDG8FtcUydKbjRQk/ZmfX0ejX4860ZDykEviV+Rv4R7eJA4RBQuEY6AVdg0elnK0ZSD
# data 3Ggvib9EcDYIej57ADPv32J7fm2Tq9XZ6Z/NCctpjkZrxIfqfBJhrvaPFpvuHEOmOwUJQR3c5mNN
# data vyE8326FITQcHqiHoW/PQTjoILd0V8sgnmM898x2mGeVGX5n/GC2pmv9sv2gFO5tjo4pR9LE6eD2
# data R03/QnimpZXy01EzhWDM6irAz/4QhG6C36ADvNIdGV4wX7lnl7bxZqGI6stYambwD+YexjO4RcTs
# data A9wbQyMYz8OaUOnOlkFcB6xAvIfdFDF7WJfFHw38o0lQxiIowwfqPQDCyRC+NRTPjdYcn7FbJUMk
# data lNHv7BS8A4omZ0+hc49j/Tc28iUX2s7sdLUedeF7wyYJNf2fWZyfufSYoTETJZTtMUk0jHipq/mw
# data d5wX7HU+zQLR2LhJ6TOQV5Mf72Im3k24v/rBz6eB2DoN7Je5nm5EXKz9/C7WR3VSEx8Xv571Q71f
# data C+X3VYOgw+vWgZaHp++oQ6OoUb83YF8C2EduNbzSIRiY07iCx2tawPu6wRt7h9OOak7u+CrDv44a
# data hUZ91cDExHbsGPoRnZPRx3T4i99r+A727zvw8AiE/sD7OqyRdJ/oQRK/s2LoA29RZraY7oOJbB8U
# data NabDuc5tKkOn28SJaTeS56U3fkIJIvwl+QOoqaiDc2Nzo5jXVi9u3DTq6Vu7Jc80D/C+OFBwOgnv
# data OaKk7CQ3bz82SNp5N0USbjPF5cMKopJcra/d8x5/s/7EzbKBPiIcB3Pynu8ovujEzWMD+9Ont/Xe
# data iZsI1pwPnWq4h3182tKPor2IGC9P3wscf6MewpGu1oZOnmRd2L+G4zQJ3CepZGzpatXe8427Ue8T
# data +Y+WQO5vw3FZOJVJK7hHTb9R/3ILn4Pv7fxwGN/0RZdOwx5yGx7YfjBfjoUy++troP8SwuwtdjjR
# data q/b6SF5o2xp/vs24l3qeV6k5rNh3oW3U5FMi+DkU6IvXwiB2LRy7eqQFBfLOC2vsWdS5qHH+5y+0
# data 8SZ/DbY8sOW52V5poGq447hnwmuoCfxxK85eaLuSchrsroQA+T123zVcaDuXknbjfCLMVEg7g9Nu
# data lND9faLhTBsvnlPJsZ9p849/F24HAd9eaDsE1r+B9QGwPuBmvadhP2vxMlj8DhY7wWKnm4UT/CH0
# data kMSr0tV6r8OrJigqAOpVBtaXwHo9WK93s362gRJxqjenmTJG/sSL57cE8UPEPPEBKGPIT74tlG+/
# data XwUtlICqngej+sY9rjHwMIq11cM6802VHJLMlszNqq3n1hxo+iSQT/dXQz0Sbofyh9Crj4rk1cza
# data N1mCc2+/R4HdscAzdVMlVCWVzItrrs9p3MZB4f0TcyUBe+Zndu32f15BETZJQOXerMD6gJpdGcmn
# data L7R9lXwD+vWrIUCfnn6NapgqeUwSVcQLxzVytZ7viCp6CMra1AFlQEoR3Lu/7WgqmpXFPcdvofhB
# data E79reKMop/Eqlwo/vUTd6MvF75nHJLilIelTJfw0V+sHHZcbmPYm3vsM4Rrj8c9N/gvKz4Xyc93K
# data v3I5evhUCS/6McnuOh6cRq5WR0dANRI+JpmVgfdR7D23blHGVEk2rbtad3QE1OT6REOLgpPvgscg
# data 8Bjk5rHuslDydPM9Hm4XH269erB/M+PWz4IW14TIcYF4hk3KuWXWXmi7OBjojUdyMz2SL12+NuoK
# data zLPvCqNFVM08yZNi2NHz54ufhzPi+TvH5nFgPqzpoKp59Gh8endF2IhxXkZupQB8vjzY+4Y1AuaR
# data d9qN5QOwt3WXx8JJ3G83fnu6Wsdc4dZQY3InrBBz24TKfntwb6eUJtD9Bmdg+5wsnzbKL+3mF5un
# data luamQdj/esP5q95wKgslKPLdjDN11ISxkmooF13p96Zv5eGsKecSJXB6ZC0651UjHXojJEISUTsQ
# data fBxauD2DY+OIW+s/F1OTODX7M346t4iucVMH/hnSwQuDMzApF8Kf3UVjLgb5SLLCfkfcShSTdu69
# data pk8D10LfnpuYduNR6N0zg4BeuHfH070bdDmkzUcolESUCqoXpHHt/MrO1orr3BpoD+e3hUgkC+NV
# data wmt3oN/zNnhRnbvDsw9oo6bzns9NC9L42alES8b1c1RyLbyTI2zVGbw67+r5w0LauEHUhE0LOdUC
# data sbXBOyanmfLl13mN9mrCs4vD5VX6trhSZsBOwkl9q4Fnfw3i0Vh+nU1yso1fhvv3lSY+xbHnSrxM
# data 0NN3tx7m1nhV788IOB9hvxmUK/l2yY1MTrMPh5o0MJ1jZ3bCC+2HYIfinMb9/3UDlMg/15ALLx5X
# data 69S7PMmJkQczjt14v0zdzPXiNXn5bmm8VMofs7vpUqlvkxeXU3mihccNFqFxh+oWZ2RmHarLlIhg
# data jz3r0//7Ey0+Po2hkyW5Eu7zcEO6y7W/OBz3NPcux45jXa2dHdQDv3xDTfSK+ba+35vzJEMleF7l
# data 3/EJQzf3lh2Bu1TU+Ycl/hHpf41e2QhnD0WfPVlebfVZjYKJe4LTmt8ogx2c/3KLn7cX9FSCZJZk
# data CnguDoK53p4IGi6HmuRqLW7fC/cpKtk77kp9BL0eG9vxPpvWvG0TEqmbUebJq5wIjn2RJMLGzNIr
# data HY9Jzl+lYJUtv5srEUOOAx0BLSm+XpKsrDXn8JwFjT8nC938oAxFerW4JudkHbtxD8IPSI5moJsj
# data NsHNs0Xd7IuCI2Zmcju8EYo6VJeWwRdTKag5sJNK8Y1KuzF0029wan4i+lf2b/Sp+SO9+n6/COsF
# data bqS4j4Lao3FYlCvhTHS1+rYnwwhBWc2ulEWNfC6nJlfy2NLqpXAPiEARD4rTxXhncrXevnOohRP4
# data Rz0e08MQulxPTdyTIYCb5QXYYd/MOFf/F9wt14VNlHArW+Bu+X7GxtYZe7g1aLQzo7nhGNzq7mjr
# data so/RdfqIrlP1RTQmVJQseRdW8kxJZ2vGnxkSZhRvts/LCq+nJnnFDq/nJlHJRzNa6vGZ53U6XoLG
# data jJVkg82r7VNAHhrK1K62fTJ9a268EwUvUiR+uOH381TSvxqwLX7HG9pxfu/6aNrqR9aKKY8a42o9
# data 0r5Z8mVDT33SoD7tf+AScH3e/Df1SQebx6E+6VAfZs95FOqD72QvsSUN7K5POl2fGd31wVYG1oop
# data D9dHy9bHB063BHoGwi2qnWelJpWBlkDry9rLsvrV86rn09oi0Hzq57Np80Hj13GT5mZd+JlK/uky
# data noG4fjhN3I72UZNwv2Vl3YIZfPqygC59/CxHht/ZXJg9n4lys3PdZg/sxx9waxZJOHZHRoTtozqu
# data mVMTDutqYzsHZjynkj9u461t74TX+IzzOzsLRnqHdlb2rJnud5aXPwinV4KrVd5O2cKrH4N6XGyn
# data hFMuxks44bguna16V1aWt2R668i3hWGcathF49GYM5JjQai56R6nZvEw78rM4T6VXjV+8MKVhQoq
# data p186lBiJNsO78rVBCP0J99FHILwOwj9DOBbCCyA8DO5ZAyCcDOEnIf4i3Fl9IRwM8R9DuCEYoaEQ
# data NkP4cDAT/wPc1ToGIqTFPiG8DsK+EOZBOBrC38D97Uuwuz4Aod0Q3gvhFyF8DMKvgt0/+yM0GsKz
# data oZyVgQhdgzyHwPf5fgjNhHA/4IQAhOrA7hTku+kP/sGu+SBPwhNu3xsoGQSvY29jZ+s4l6+RiufC
# data rSVK47e3+egLbbPjE2FPo8IH1Hjvpir716DKk1e5WUE1J6/66F2tP7Q3NQQdfGYv3wGxSVQErOqk
# data k1epzKhR+KX4j3bvvUHwoss97A+j3CHyy/anR7mBHuXOVvM1bml1hvc3lRm8s67W+Dv4jQXvNmF7
# data A6qLgrrO8YN+8cef3UTto1KC4OxZcZgS8o/id9O4xK53UwfrTXktfqrvuKazSPgH5P8pCCGXAKG3
# data A/HnCyn7/OeIwzaIg9uokQrwEfSrL/iYlOhLf0rBvRE4gfHx4LUoWInx11DU1fqUo2bIawU/H4Af
# data RSCuR2ervTMzNOg0/tTK71sfmHsPaX2yfei596CO8RF1zSf+GJ8Pb8X5kHc15F0WSN+9070kgyUj
# data JVslVw8/tg9/rlCcyHyuwL09n80ruMYTdrYWwWsgI3RI/QCwWZk4IHuAm821hv4SbPMI2GSG/nF6
# data zL5EWGcpUOsPm3gRUZLPrqJJn13l6OG+uQl/NzIVys+E8m8Ah0A4halLJq4L/oRh0eEp0Io8LfuO
# data vP0oW5MTTXzw+XJTGXinhAjmxohOHyhRUJ8AtdqUGJ+d4GZ/uQFFnWzjlXmd/3gEgpfbN7C+nm9C
# data 4dQ0viSnWcAPaPH35Zqg9+PeOJywD3+6wn0zUUIldLZu7+TWfJAx5nQYeLUmhmWHuXn9oCF+yrfv
# data +sJLeRikbk8cmj3MLfWtBiqB34GE3Ohv6gXhsySJUN+CTiSkYCfjvcmxDrwaiLZcCURREvrziqdQ
# data 3Q5o+z5fhK7CulgC4U0Q/hzC3hAeB2EzhK8AAyAs7Yf7yTXDG17bAdBLU6EGzsSp2VPp+aJl50si
# data 3UsDmniScAmH7qVt98oke1tc0wX1iZBjV2JCdqJbjkvQT5SZ6aUUupdQ04W2t3bCizn1RUm7mGse
# data BDP0xcPj93HfnCLxps+p9nvcmsyscadFME4qbXi2yM3f0YZ5YHGmcd7hEVDa24kjske4pb7TsLNJ
# data gGJgt/X1nb1vpgT79KPfBp2tX9+bLfm8gRp1AvdVFe6rZ6Cv4iU83FfPorpCaP92PkKTYd9IgvAi
# data CO+E8C1YjxdB+oKuBXkC2OSDkDqAeV/iT7e37x0isUG9nmncLDnfttD4QtuSvZrDg2syJCevokpK
# data Egy7B/dRuO/tdbUebPOj30Y5jc/x4iX9kwoyfZIuBuH3Ma9z776HYO65WjM7d2YknhkLZ433blfr
# data zs5uT+HBsCt1+TrTgE86385cyMWBXFGQa0h3rqGu3xteygo8M2HJuIVU/Oas9nqe8CF6z9t3F+95
# data nNOwo71S34CEKZqDDc0H4cYC68NHGCwJCIOyuNxKv5/G4LMqcUz2GLqPy9k5EN+4MYa7p9+5gRp+
# data +FQJ3j/C70Gfmnv61At20oO3y3J8f+KEDyzjS6aCTeC9qRKRpF/45Yag7PKMAecGlnHDKzXeQpxG
# data 0Wl+4bsHdLZ23MVhQfhnN31RfQPetb5N5LO7Vjk7B6ZnBKJ8GJdn4Yo2EsbiV9g3vSD8AvDBMH6d
# data Zsax5lGbtmak3Ri8qX8Gah6yaW972c197ZtuvNTE5X7SMpLLe4nTxB2I7/21ElS35yYq29t0fCOq
# data y2jicKLqdjYd1+xt2uSmbwI93U1PB51y0ynQj6vd8i+D/G76JtDT3fR00Ck3nQL9eJ5b/nmQ303f
# data BHq6m54OOuWmU6Afz3HLnwb53fRNoKe76emgU246Bfrx6W754yG/m74J9HQ3PR10yk2nQD8e55Zf
# data CPnd9E2gp7vp6aBTbjoF+vGRbvmDIL+bvgn0dDc9HXTKTadAPx7olh9Bfjd9E+jpbno66JSbTqEg
# data iWYG3MmFSKiZgWfKxy0jOcJ2TrNmBn8f/p4FNRccRtFtp7kHXa0nO49e8U7jdKCbLzZxKc0M+pcI
# data olHzA5vKGin/mXXZGQ+GoeaRm7hoZl1mxnaYh2H0PIzYtL/9qRvgvXknlItL4O1ETZwBMA9RFTsP
# data 99PzMK0JHh91u5qO6/bT87BL3wR6upueDjrlplOg43nYnV+2n56H3flBT3fT00Gn3HQKdDwPu/Mv
# data 2E/Pw+78oKe76emgU246BTqeh935M/fT87A7P+jpbno66JSbToGO52F3/gn76XnYnR/0dDc9HXTK
# data TadAx/OwO3/EfnoeducHPd1NTwedctMp0PE87M4/cD89D7vzg57upqeDTrnpFOh4Hnbn5+6n52F3
# data ftDT3fR00Ck3neJ+CO+WmfDq1MxwNHaFUuqQkFeX03hNkwY3xp75iW0jYI4yVijq8zp4F6cdqoP5
# data lIaa/Q+h6Fv0fD3gMV85B3Oa+ehea9ufnKP4d0bw74vg35RJZf/tDz9WBrFyDCsnspLLSm9WBrOy
# data HysDWDmalQNYGcVKDitDWOnLSgEruxAgQM/NmzsjQDBMgLJniuejbHH6QpSdNVeM4opV+jhZHP5l
# data Z13cooezs+PoX+kvjcO/gazXyuU65s8tdRq5dIVcG0P/+mkM84fFcfrElAkx6fEpMdoSFf67hxid
# data rEheLI1bsZrNxf7Jj1wbx1qwf+bd9QvzcSu1MUqFXh63Sq4qUGvZvw9fLlfFylChVKmTo3jhtFSh
# data qqQ4Q6Gnf5W6KwixCZNwRFSJSqdYrpIXCJVq1fLoVVKl8IEHus1SU4XxqNtr3iNZ8xdk58zNm5M9
# data F3vAv5EPLrAArQ+z9FyUGJ+CE7VyXYlSj63ZEMQlTp6UlIISE5jM9B9AQjobwhVMTsYRdBNKcahU
# data OM3NkI5fg0NruuORys3ZWOEEpv20ObgUJrFtEYanCuc+PHs2iuq7bWOFSfSfnET/XdWj+mxsTz6m
# data 3CiFSh9N/9E/7uhuBVKSUT7uXujphIlMJ+vky3Vd1cK/S62Uq/5N7xcrVI8w/6IR/bvZPRpOk5a6
# data p/VofztOPRWWy5Td9cVhiJ+AI2IS/l2buiZbZpFU2zXbmDDEZ89dmDCppyho/2y5arm+CNv1KPcb
# data ymT57NxlQ/TURUwW3EX472hg/RXgCdsVPY2JzpRqpDKFfo170mhhCtOx/0WLYRjpmfj3876ra1f9
# data u36lOw2iYSvA9myol/n8rCxx3oKc2TlzII84awbodFZFV+twtccKU3rmjHsL6IGgB2AyE9HnUps4
# data KQUwG+F/4Kp79scnJE5ImjgpOWVyekamOEsyY2b2g7Nmz5mbM++h+QsWPvzIo7mLHhOOGj12XExs
# data 3BTGOf3XB/jvUrDsNVj0v97Q1wRmahHbM8ZgFJOAChTLcXO66sKODpMWGR9JDz096jgUOTnyfj+p
# data XbMI0bXp8vT3bZHmywrkhcuLFE+sUBar1BrYJ/Qlq1aXrlnb0xPj4hCSSZWyBfLl+J/hyugqDbFz
# data ORP/1QU9n5hzwp89b3zZ8yqA/T3aIJZ8NzupRgP7NM68UJ1RUlgo16Llcv3ckuL50tVi6L456oIS
# data pVwHe4GeCWYwfyWKChUgtPPkKqlSv4auwTypXi/XqnSsA5w7E6YTnDoFOuTyEQQGDxsQHBIGHBY2
# data OCQ0LBQQFjYM6A6XIGjYgJCgAYMHg9XgkJDQ0GGA0PvhChg8ACwHDA4OCR0WEhyGLcNoZ54e+4cO
# data DhoMbkJCQ0LBIxQMhYaE3QcXhcEB8DC8AT58vq+vwN/fP6BfYFD/AQMHBg8aHDLURZuBiZeXF04X
# data +AX0C+rff0DwoCFDh4WOGBkeMXpM1LiYuAQXY+ftzefzBf5B/v2DBgwKHjJk6PARIlEENomfMDFl
# data 6gPpYmyI/YGhn19Q0ICggYOGDh0qChNGjI4aC1aTJk+bniF5cM5Dyz3HoWfNQtICfN7AkCrXzIEd
# data EBVopaslam2xlJkdVPffBzD3jJ6szF/3svNLl16wSqqSgW/wuFANpz2dW1pQkCWTpasKsvE/c6eU
# data S1fJYf7LCxaolepitSpTXawp0cvFilUKnVpLF90z+librVhepJeUqGT4D367phWUwE6hBTK1Vt67
# data NYyRW5xCB/NKrlXIesWlKzVFUtV9Ce4rhp7YdOf0pBfD5SdjDf5n7HrH3V8Ejv2bQnBSlkyB/n93
# data PzzzvWsj5fZvcwWxv+uP/1bBfQ50peM/hnhyWOeXEnEOWifSr9Hgv28qkOeLxovUOiaokKpAU0mL
# data cZJMq9bpYvRqtVJWJFWoYvDfrUIqe/aAQXIyqFKtrAjugjJ9iRZnkhYXTEoSbSD/YhcBAQEBAQEB
# data AQEBAQEBAQEBAQEBAQEBAQEBAQEBAQEBAQEBAQEBAQEBAQEBAQEBAQEBAQEBAQEBAQEBAQEBAQEB
# data AQEBAQEBAQEBAQEBAQEBAQEBAQEBAQEBAQEBAQEBAQEBAQEBAQEBAQEBAQEBAQEBAQEBAQEBAQEB
# data AQEBAQEBAQEBAQEBAQEBAQEBAQEBAQEBAQEBAQEBAQEBAQEBAQEBAQEBAQEBAQEBAQEBAQEBAQEB
# data AQEBAQEBAQEBAQEBAQEBAQEBAQEBAcH/FC7xEXoFSEF4G9AfOMoLoQCQuZEIDQXp6KTQcJA84DDg
# data TtBDWf12p0t9ADJDFjSei5A3yK9AF4D8HegHDAIOYsvjYn8uCnFAlgKDgf2BQ4Bv8ZjwEpADQM4D
# data DgRC9VAYKztcLjW453eCnAZ2LkZHzSCDQG8HyftvtP/lTqo7HO/1/5594Y5bPA9aPCMzc4owSizP
# data V0hVwoTE2KTY+JiJ0WwIpSeCmVQuzVcgKgqCXskx6chb4JPOp3w5At4A3kAqmBpEDeGGUEOpYZxQ
# data SkShWF2RTq/VS/NRrEqtl8cuV5XE5pcolAUxigIUq1Dp5VoNomOLpLoiFFuwRqVbU8xIvZZJWSXX
# data 6hRqVS8lD9K0ciW2YwIapR77U8BPvbwUfhaCAknqAqleimLT58+JlZcqCkpRrLwor1ArLZazNUrP
# data yI7RS5ezmkYqWyFdLmdc5Um1WukaxlVXGAqUFitkUBk1FMI4z9fpUKxMXVwsV+mZoqR6vVaRX6KX
# data 6/7jccbz0AeI552eYjgKuY8PAzzPKNbORjEc6mbXNVvGAP+CuYbt8PzHDHHzw2MZz5bNYdcF5jJ2
# data vXBZG7w+Ulidw64jzN/7KDcNMXMe2+H5jjnerVwOyznATtYOrxNMIWLKpdzslwB92Tx43WHO82gH
# data Xndy1i6DXaeYpWz6YDc7Fevfm91HMP376GeFm13XGvrcww5T72bX5sVwWXiPHZ+Va93s8L6Fye+j
# data 3DK38V0WyfCA4H67rYydZjPeoxIZ8lFPW7rsKt38hSYy5PVR7gtu80+YyLIPuzfd7NISGer7sDsM
# data 7Ne1n8Ie5ui8v1zMz4CBrB3et3f+jV0923dcdk98Geza2PniPg9+YtvbtY87XAgV9OHvgpsd0xqq
# data z/G4xPrl0pIDpPqcL42sv/jucafoteq+PjBvMr40qHudUmhCH+uop24MFkEMl7rf7v8Eikt0ClmM
# data Rlb8P3iOxwOS4+NpGe8pE+MnJCR3x7HxyRMnJSBh/P/GJaNEp5dqocj/S+9YG7NmSyiqZ0ZxURQ9
# data v9ZEIJSE7y44jYe8kmBHEEDaCLhd4b1nFGwGXeSz66RrfeG1muTGNIphVzrX7fzqOsOGsmlUH/P7
# data 0zcZerGzn06/h0nR3AEO12fx6XJxOl7RIfcwKYb4/KOYenXv3VTvs3aUWxp9Nr7ZQzNi2JX20CV9
# data QV996c2el/Nxulv96AZze9rHY++WOHrG3IdR7jJh6nH/h9/e8mfHXwfLB5TdO3ujME6pyI+Du5JS
# data oSopjZFqi4sKY3Xq2Ald99SV7M6Fy3wOCROQOGPrSvZMWoWN9iRdycj6/toHvz+//qOfHh1+dmVu
# data 6KqF08yLrlet6avuswd1jb/A7bTGegh6zm0zwnffBzz0WV699QZeb32Vhz7BTRcBr7vlx+fOZx7+
# data V6Le+pMeeoaH/xBOb32Ph17gYV/l4W+fh36L6q1/7eHvkIeu9PBv8NAHe+i3PfJ/5NH+Hz3qc9sj
# data fbGHftLD/2WP/Es90qd5jN9pD38bPfQ7Hv4GevQP5ZHez6O8pz38hXvk7/Swz/ewv+yh/8Oj/0Z5
# data 5Bd7tI/vkf6Rh97fo/67PMqzetif96j/Bo/0ax75J3vYR3mUN98jfaWHnoJ6r5fPPdJ9PcrjeOj9
# data PPTRHvp4j/pv9PB/3a2/cV896mFv9hiPYg//WR56tYf/1z303R7+H/HIn+xZfw/9JY/8HR71O+ZR
# data 3kse6Sc90j/2SP/NQ5/huZ94lH/Rw98vHvUN9tBDPfS3PPRyj/LvePj380gf4aEv86ivn3fv+XXG
# data o7yxHvmneOh2D32Nh37VQ8/10J0e5ek80id5rOdED/vXPOxXeOihHvnfB319BnPuBcFNxAL6Dvb8
# data C4Lz70uP9Pc8dAfoxm77oWi3h/6xhz2SSmViuUxdINfmSRRKpbvOSAn9KYVbdI5GrkJ5ecuL1ao8
# data fGHV5+W5J8+Q6xfotXJpcbaqUO2ekKlU6+RIpyrIgyt+XoFWrelWdKvzNFIoR5dXLFUq1TI6QaZX
# data 5smV8uK8VVJliTxPJ9fnKQr6yIITmHroi7RyXZFa2WO1WqvQyxXd6nIwZXL1VYJb2dhY1l1fD7tC
# data rdwjXlFA10KFe6qPDLhY/CHTcrnWrf1ShaqP1shKtFr8AU5XihZ6b5Vbvh7LXtVQ40HxrFNfnQnR
# data 3Rl7+ettBgPY04vdzrGi0cohQ98dQH+SViiVubm/v8eZftXgwZJCjBqidYrlKqkS6dSyFXI9kpfK
# data ZauQTq9VyYo1SKPQyBFYqeQyPSpRwSV0hVSPVFKVWqeUyzWoUK1dgbTy5XSrurwWl+jlpXnQ+BVI
# data qdDpofrSfLUWelVfAL2eJy9V6FGxvFhWpEUwOBqYVyvw5C+kc+AYHAXjAAMqxbm0SnCh0UL1kU6u
# data KsB5oWU4AX8+mJcn12pValyeVI8/I8xXMDa4/uANt0ut0XfXDn8ul0d/SlhQoklEGjUU3bvm0E5c
# data Ey3bEXr1ijxt7y5bLWWboFkDVeouQiqTyTX6JFRSLNXR3SJTQx0UalzzvLzCUlgoeo+y6IoU0gMO
# data dZWXQMtluHQ8bfUKmNG4KNwfUBHcYXl5slJpXqECRkyxVt67UQVyMFKvQYUyFRSI542UrmUxzGFU
# data iCun0zEdirsmLw9eFjJ28Rbj9VAIHanW4gZptAo1LN41iF7CMHkgQqUv7C7uCTWYd/cI/NR7VAV3
# data il4qW6FzryTd4p7uvz+aLlmtV8vUyj5Su5pXoMQfDxcomalcoKQXCCxoUKBFhQUrYmDfw2+kRKxL
# data deoSVUG3SidMwiG2AKzHY71AyRjlyelPdPPy8nU6pnfcw7DdMhpMRDrMSjwvZ8zOzsjMS4xN6g4l
# data xPcEk1Fe9sI50AqYF3hVaBfOgU1ZJV8ozVfKmbQ+U7pfYfg/Lv2Tokmxcb3DHPpTfA4bw6WlF7wO
# data GSuKTeN2W3t1W7l7ozx8cu6z8Ezr8fx3vnpyUd0ld+Vw/4952W/zYt7Q+N4RrFAE4Ff/116o++W/
# data 9r50rls6F2nYdAyjyeqNX8hn2bgqWuehi6zO5Od058dvdfxdD4+VfFb6szKIlcGsbHOx9uADyxBW
# data hrJSyMpRrIxi5XhWxrMyiZUprJzGyjRWilm5jJUFrCxi5VZWXoH6DOLDewNLX/y9E8hp8H7FUozQ
# data XSzzwX8nhQbDnSkNS7ibirGEPpiJJfTQbCx9EJqHJfhbiCVcX3Kx9ENoCZb+UB8soQcLsOwH9cEy
# data EN6/WEIHa7CEB4IeS7holWI5EO5CWAYjVIblIHgPYjkY2oElNGQHliEwfljCdcmM5TCEbFgOZz5T
# data HhzKfGY8eATzmfDgMHgnYDkS7sdYwgTZi2U4QgewFME7HcsIhD7EchTc+7EcjdCnWI6BdxSWkQh9
# data hSU8yk5jGY3Qd1iOhXswluMQOofleIR+xTIG7vNYxkL/YxkH/Y9lPPQ/lgnQ/1gmwnzBcgKMA5b4
# data gzEYj8ETYf5gOQnmG5bJMN+whEdeEJaTYb5hOQXmF5ZTYX5hCeMqxDIV5heWD8D8wnI6zC8s02B+
# data YZkO8+v/oetLwJo6tsfn3pvlJmxRUBGQZkGNBDWgVVwqIYRRQItb+yxqi1rb1LaK2lpEW0Bt66vt
# data KxDaAnFr7WJVNpc+qbX4qra+Vt9LXFoEfVBrDSEkJArkypb/mQvtL+9939/vO5kz+8w5Z86cMzMX
# data SagH+SJhCvCfhKnAfxJi4D8JwWmZR8J5wH8SpgH/SZgO/CdhBvCfhPOB/yRcAPwn4ePAfxJmAv9J
# data uBD4T8JFwH8SLgb+k3AJ8J+ES4H/JHwC+E/CJ4H/JPwL8J+Ey4D/JHwK+E/CLOA/CZcD/0m4YvBs
# data f+RK4D8Jnwb+k/AZ4D8JwZk5RsJVwH8SrgH+k/BZ4D8JQbN+Q8LngP8kfB74T0Ij8J+ELwD/SbgO
# data +E/CF4H/JHwJ+E/Cl4H/JFwP/CfhBuA/CXOAf7qJ9g8Y5GALzrYKWib+Lmg58Htwy/strPvb3y+1
# data Uih3br8Nff/+negf371zgfvm9z/wb/zwk374MT/8Uz98rx9e6oe/64fv8sO3++Gv+OEv+eHP+uEr
# data /PClfvh8P9zgh8/2w6f64XF+eIwfHuWHh/nhgX64wA/v8/4f3umHt/vhd/3wW374dT/8sh9+wQ//
# data xg8/6Ycf88M/9cP3+uGlfvi7fvguP3y7H/6KH/6SH/6sH77CD1/qh8/3ww1++Gw/fKofHueHx/jh
# data UX54mB8e6IcL/PC+bj/6++HtfvhdP/yWH37dD7/sh1/ww7/xw0/64cf88E/98L1+eKkf/q4fvssP
# data 3+6Hv+KHv+SHP+uHr/DDl/rh8/1wgx8+2w+f6ofH+eExfniUHx7mhwf64QI/vK/Lj/5+eLsfftcP
# data v+WHX/fDL/vhF/zwb/zwk374MT/8Uz98rx9e6oe/64fv8sO3++GvEBz+TbS7M2m1CH9cE4QjrPON
# data X6bJ8VaDz7vbKcI5tV8MxQogllj76VAsD2JIbbRqsaLmbKv7fUb9NNTcP5S7zqmuO2zkczIpd+vZ
# data 8qH0p50CqKVz04WHjZT7bL84enaTKW1POslrcRanFeDMTuXwrYZE7PM2OE97UIgQxzQhtbyJwtIj
# data Wkhd5lLXBZuZzpyUE126TMqixrIW2X6ft935lp6zChU6KLPdhdT3G33eT1yMUY0DNEEWn9fYocNU
# data C1JTTT7v6g7S/tMdu9yUaL+NioFWOzpsQvVYCz3uQ9vGobGy/Az/Zlk/FEd8/C3Li0Nxrl1eNzhD
# data 2s3VPzeU6mpH6iYrJffY1qQZjSTlLqRctd6wM2sEJjJrfb8AazHlntOP4oR4dCM9LrMzbzPTK+pF
# data 7uu+tAykLMAheGmbUHrFzqqyb6A4ukkO4xV1UOPQRF83rl7YsiCNVUmPkB4p9zIOqW9Z9nHq7M89
# data 8YxA83PDPm6CVlMr1Vit+7hYLdJcsWrnXLYJytXQ6y+c8USQRy0Rlj+pSsdySEnksmtF5SLlPOjj
# data K5cIu2vFQ7EaF1eLFOxhn9fS/jXwoq4JuXf6ArAulcabHWKqtum4g0VrAFuWutGDqCtNh23CcXK+
# data php+q1wd96hx3TY0YW+TImObQWgivyKTHH7FpgabtIpw9PH2ebVj5iFFruEVrc/7PVArv3NWta6F
# data UpDc4c7cEyT83DWCL9NuQ/VoN4sK3D30W7DPvzMEWwE2AIjANggA+AVsgWYAB4AdoANgL8BZsCW8
# data YC9wAB/+RqFNAB3z4vFg72+1E974vOtdKO57a9v8JHlbps8b4dpuMBrzgdbP9rVkHzb+wLUiyv10
# data 3+9GebY6JanrbtWdNKSKwGpeAnTtzWk1PQVukrLVoJP8wDVQhBpTYWaB9ZQKqWY9L6jP7CyYolqL
# data YmRKBQ44LC0FCXVeTcvsZJWDrWS1i6NFjf/OAMdFsc1w3j6NqrkXqoyHdlocQkzkd8BJTXTdph4T
# data egqYFw2h3LLt0sn3rAqsxHXztVjGUbO0s57p2dn3jUcSsrJB3EvFf6xf3kAlfKB330Kqusx8ww/2
# data aaFoQlLnrqq/zwPHSIlUuQZUSrmLe5A6qXNr1fEMJT6ets2w1XDbqMJkDlcd1WmFmOBKfpQ/wljq
# data QDKQZfeZI/ORYoOboVm8HXI2tZORU26lrwBWzQXuXTTh1m/rr3OlCGl07qjC69zeRQxGE3VuY6HP
# data W+q4wJUurAC5uMZZtKQE2lG24HUDihk5fk0LUnxuQ4oA/KmNUtByWL/tP3C3KKS+aB137/U60v8s
# data K+3++uG52nfnbzeQPnzelxxIBW1qE1tIvtIC9JZf4E5DTmw7pCPGPa4fqVutBVDj/8b1kd+4omBc
# data 8/hx5Q6Na/uvmZ1oqBWWb+W8TeiO8MGKtwz2quXL/7YeaZB7ObRlyaFi0GSd+0ChEWbTzB0s5AwN
# data 3Mn4zbWs5xUJWWPRDtbjRpTqEhcT7/P2tZO0k23N3PZCSk65l/oGy++sbeBqKKTweUval9Yuy2jg
# data Luu2GU727OocY3xW8gSM75mXn+BHeUyRVVv/YPn7lPI816JACoJf4w5TPu8r7QugRPgLbC2ZVwbg
# data DS8N6sPG9jS+bilF8hY7MB8r42N32w187BYf+1t7MsQiX4qs1S1A46kY4JC75eGcdA2+YqepPINO
# data gT4i66fbIcYz52V2nts8Iy3XMBL0+zmjz+tuE0ZLmrZFz9EwDTMxkeUeB5GqinYUp3OPLJxMOO4+
# data /TAAT0qDuXXT/IraIrFyU4ehYsqd+vCHuz7vG22DnLXdO5cnQ8k7WBQOa3jdHQp1A4yHdR0D0AO+
# data wXaIjwP4K+Drf6XQB6AX3gO4DHgJQCv4EwshjAboaaHQGMirgbAA4EmAH5sptBTCBIAPAQ+HUArQ
# data B7gLYAHokiXQxiTAUyGUQrwA8CxeCi2L0ESj5fwJIn+BIB+DFHQ5BmUYORYDJc9D6iKgZKabkiLl
# data 64Yb3Kfai9xBLVJd5IoOXuQsGy/aE1Ud2RtWVWdf5E5vvMhdB1ADyDeSdoNB7udwAnyDl7779otc
# data adH1OrJv5nuXVX1y7wZ3K3lq3WDuHZKrc9sY95e9gzVQ3APLUqD/zyQnRwvjaVy/7sxkfvR740/U
# data wRy0g21Nqzp0IpZfj+NawqHGN3Yi5z/afN7T9kFuvHTvOiePR5q7Ftq9cgCpWyxE+knt4bdGnYiC
# data ulQM23JtKC3J+0rVL7WjIHUUL13Xc3LuZdaN4Eu9eC+MhPzv97ZQ+P2V/7XbhsOvi/996t4w+G29
# data h+p//A+FPgUoBQgDCATIBP8xCkAEsP82hR5C6AFoBf/yJsA1gJ8BLEPxTDcKAAimv1mHBSepk81c
# data +EHhoQoDpDHsScG8LA4B/cLafN4Ex7uNFH/HG6Y98HuY/MDvjPb9FlpusiG0+Ldo32RqWL+v7RUo
# data Q+4xRfPEGeL0XMM2Q55hp56xCDOuLWNqw+fmzEX1x0GB1QAshrLfkIfK8yQZuQZJOqyuiDzDzRDK
# data cYhKk/13nd1QfhdADNQh70PZU9IMaTppPTL3xToJlFTVsmSNw1qrafV5632iDEq5zRCRw559Eup1
# data 3qTQaaj3dROFpkH8AtlLyVnXqSDCBTuiFrZRdLClwriutskIVskrkeHJsK8f6hUIkUrQSy0SuZO4
# data xLMyPAz3Qt1waEN7CilHLhDgj1ewsYHWiRNirKvyJMqxPfSDUDeFRlgmToi0UgkdtlGxnTc/9qxi
# data hBr6pnaGZIIMdqKY2N+spVwMIrulTiJqGcy38fl3b2rPInmfDcl3kcO1r3PmphjdpwLqkNx9VmBc
# data GyXMjsl9V++1UrMEMSnZSJVsRBPcFpGRmvEq5E3LTc4WufPFYsf50GmigOvl+jvXvrOjJbQxwkBn
# data 641XI/TZlPymjZp9x3rDRqlMz+bM1Z6yQImscH12gXGHfuytBhnjFguEjt8YhSErSrPCJ5cnoxhG
# data x2I2Eallt9KjN7jFCE3IbLtKo176fkM9Ug4z/MPDUqoeyi1P0Z7dqYtKGQ778D2YhdfG5NLYp2Gt
# data KbmM2025JwgtjHuAuaMRWZA8Z+75B8ko1C0KeWgpymUkIZpOy7kHhYhJDK+nIDfxlBCzOBBW3i1f
# data We2Luatzl+goTUjD0dyDuTvbED3cHRjCWkPU79YjOSUP0eyuLwDqJ/IU1OcW5k6Uf/cgmfnuwTma
# data mnXewYTCeKcw6XkG2jFsuGWFDsHsn0NoR64kjXYH0im5Ww3DDDvdLL3TLeNrXXr5/AMUatE16Igc
# data kvMaMgsRLYplYRbBDK0JA4umKDuzU5aTMxf0PvxypwQwXodPCFZmMGBnfGJMbMPLPgq/Ln89xZgi
# data dE/rW0PaYUQatl7uZhBSs/VazJ0NSZOdynQXgOWRq6bx4fpcZUGESYbUhh7mgdhVNJN2MwznsuVR
# data jp2MyRmR97zr7Ty5a7zUdkt2FtX/jZzYd8nWIEchtVuPrDlzLU6UZwJ4zfX2utdcP+S1tFPrfmun
# data 8jpsRU466ysXmlnkFKwrghIWpyjL4mTzHnWJ0t2uueuanXPSU1071013rc1rds7OetU1fuYB56zY
# data ZuesiBjX2PRm58ysNa7PZm5xPZ/1muti3lrXp1nTXL8B/lYe1E+f5rqwbotrF7QtTH/UNTZrrut8
# data +nTXeOiHytvi+n2dxSmG8iroZ8LM11y7YgucgryprrUwHiZvtesQ9BMzc7yLzlO5VJD/GcCFvATX
# data D+lrXB8D/nveZtfcrOkuBuqsSX/VdSfredeOvOmuNaRtGNNn68450cxXXF8A2PLOOVmIU5A+d+Y0
# data lxhwMaTRM191CWY+6jJkgYcHaczMAqcwi/D5uiV+zvH3c5J+ObEy6cx7MUmvRxqSVkRtTzKMqZ4D
# data PuNcAQZNWVxSg8Y/NBzQ003DiTf09nWgoqQy+6X1WFJ0EHtcz+d9hY8B5wUenfQK5AHF84I9bDCh
# data gEx7zMMGAkeAK2/nySDlcQDCrYWpl53SdX/kkFYuOyXr/gU5/wGfk/LESH1ehY9YD9G+205pnsAz
# data L1DiyQ2W4Wf5Pq9A2m1nYN4gHgh48BAeDLhsCJfl7XdK8k61U1nfgkR0Q2h1onVrXaK8VOh1vEuY
# data NwL4+DFIyqLUGihRBJIxHnJGusblHYZUGDGf9jyUwpD+Eoz+hpWa/prt3hqEul0oTwtS2e86lzfK
# data VSQ96LDkoAchCB3Pmctguis7uwTmk0aVOHVSMme6a2G27BTdJX+WyGgRn6LL1rrE0gPOeSDfYukJ
# data V1Ce2PU2X7rEWQD52mxS9oAzmU8nda46z0F6QTah2wHn7D/Tr/PtybLproPPDtaZ9j955yAPPTtY
# data T/s/eS1D/Wj+TAeJBXw88GGPL7yA7mazm51jB0fdzeoglEIoJ6uy2SnnSw7Wiib56P/ikdD6P7L/
# data Lx4O8UK/+Ai+bolzB+ChQzid99AlGOp9vm/ZYlj16IkUVPB7Cjo4YEDsx6ko50oq2jh8Lnq/ZC5q
# data OW+A3V6P+kZhFJo3F92K/B6hqd8hNDzFfUofHTAfyTe4Uap0HGjrJKbOfVY76+ZxyQS2wR7xca9g
# data VI3jlxD6FvjnWhdo8g7blcuXL4tPieUv4AHvk87cOqpMklHQyyScG0U8+XOOT3So4h+jvutlKKZm
# data JSfozXT7tBTmbDv/E5lC1k0Q1qZNTC+rIfbxVsOA91mnAOxi+ogCM/IB7z1nAdbVyqHt4A6oOVWO
# data w/l1JRo69QBzxcruH/Bucr6ld1jFZkrTahWZzz9gmRNd5/LvWH3eWp8dj8wQ4SscKgjBmW2/51Im
# data kYK06HIi9c+WAW+Yy8Khgz7vXt/XnoCQS1Y08XsLmnyhqUa/0SFmzjUVRK6C8LB+s4Ol6hqRYh7U
# data /Vf7Ldjzk8H3RhPjqcDl4EOfeivqpfECHIRnYgTe+oBX5BKnU6oZWFWQZ9BgknLfSSWuG9qXONDN
# data hiz+vCl5FI5M/7AmGkrcbSezX4cHZ2+E2Wv52f/NheQjycwLBX/O/L5VtG/A293+pt5ppebMwAmY
# data lFzWLuTDLS408e7tKv0dy7bRoRw1W6q5baXkYk5Y0GgjZwaE9uU4NmN3DYW3GUrwuPTbnK4g3Djg
# data /aRdGM00IjnLU3o9fgQ87QFvXLsAPJABb7rrULRE09GQHY08ct7XlkdJJ9isaPxJPBvPwVIcxVHL
# data tY85jks0txo+7aVTqOlxo6le0ZQUx+9bTus7bi1tEzH/Bh80bxNSLcRpWOjO6D0ItBbRF5qYyMy2
# data 1k2rHCIqJbU4+STs90j+NT/esqsUfzYXiOPTzDUlmK6E0eNsFfG8V/rkdfLcQcsprSU2M8gjCMiC
# data 0eYbZsCIj7Vn4RlYiBFQ9HPARRAj+MF28MYn3rGgSS0WpP6PZQbO4tNL28Xgpf9sJb7blgERJqdo
# data mwaoSQV41O3MtpZt/iN39ehSNzoCKGnjDJ7Dp9tVueq6JXWUnNgcTIsqFzx/DWeJ5M8FFTwFVzu+
# data BNnpXYZQO0DcPO2pXMNfa5gXppyInU+NHZfBKLcbrtipJbTikBGZ1rwgf2HAuwNkNbBRDnn/m7MF
# data coY1jZkvOiL8cruBpHzjyK6l5GzL6LQILNOSNTUVyliAo5Ia7dnbdqHqhGNxiLNBfBhyHMTvF5eT
# data erntC+tEFQRfjAa88x3hdYPprFNcBhLYft2G7ggQ2kijw1YKlQFkA7T/BaFslexUcnfi6kBM+jro
# data mUYnd9NrKvTSht+MJ7pyNogaIqfUOFJCAnl+ynhLzH1KhMNwZdf9laRmYU0IDup6di1SfNaduCYc
# data 2jG2q9OpSaLsPEOxMTl70Qvn7HRYqJX2hDOfdaufS0w4icONTxnZKSb9sVYGPYe7reHGy+CbRG59
# data lxNoT0KvgptIHgTtUzXus2xVXO1qNAOLPNEwt2DH8MzIqZmdBSmfe8KpfMOzSIlzQfJb2w/q71pz
# data jUhFKT/3jKYGvJfbKXWT9bPuGWs1ubSGtgrBTpQ9S81apl+WbLG9a6FQxb/BB/73oGySs8quGp/3
# data tf7VGUQTED9iuKoIZJth5E1PP/6G4YQRaYSNy9KQkgJJe7K9Jvsp8DbKjEgd07Qsbb1yq+Fc/ID3
# data SPugLC/NuDQ11YOE4MWsPW8fnroIyka8HFtbYTzelbeBuvbUC0/VLchASnImNkJ53j5K+SovZ0j+
# data q230+pfx3Plq/I6+mYv6OLw+4jnw4KhosMtJ2ca1mZ2tmwa8Jx1U0rSM7YYegyZ7wJvtOAzew6oX
# data wjHTkvgwVE5NkRnK9Q+trCOZFbqV3G8vr3o53HDo5U+MVDzTlbfGZTTpW9auWntoreGayMNKzBEi
# data DxVwaO1FLrBG6JZyZzzNIWO50cSnlFzgVhRd4JYWTb4pmbZm/YvZE/AWlBXVyLHIcF/HrH4uAXiu
# data bq/Rj7Fc4BYWtRtRXJllNFBsystIY7KEz2Onbl4/AecCr7KiXsze9BypVWBUQq1A4FpUPVJNWZtv
# data g56LqKTma2YbzbIoftniBRbgjRYgAuAI6OndEL4BYARQA3z4Lwr9DcB1ZZCHO/El40cgjeHgXY3i
# data qanPSDNuM1QYi/Vd1uUv1BnL9R6rwP2eLxALi9AEh3VWRjDYfu0F5Bx3ZgYHHi5rEpr366lrlPy2
# data rYELk4k90yRCcwMnQ4ccIunGlMVY4kgG6bLYhdEpjSM88pAJsFOt6Gvmjh1s4Ixa6RFRSY+BmsJW
# data XILYFfBFtQraJIJVaGkj+2RUeiFehJfB3C/bmWiJSdokKk+HWGObxFyYGo6DraAXHDm11FQmzmyB
# data XVE5AYfDSv68DalrG0tsA97nHG7bsIwsvpVtoCEEjlbbW5YjqbuuwXjRBIxiclImGSQOHfj6JQMf
# data kb1uB4tEQKc7QKdbAG8tRWgBQN8Sfg9LGYnH4H01xMvhenfjQhhNYtsVO10mqm7mcgueUMAs1kal
# data c4aox2PMeaDfBMwbBhVOhHLPtYWlCzGZVwMXiMhes9ouiI5oejF6iWZEQywmOvyltsN6OT8vqcNY
# data B+Xk8TggQ8aP/fO2wdVCtwx4e9qQfAzh2k4y3kmXKXQAxlcF8Co/Ti5FgP+Ki/DzRvFkqgHJo1rG
# data GYmeX8oJsVjdffNtfec1gTIN14SDXNlz69hplziU/ZmHZS6BVlEZKbnGoMpeY1weuSb7bCu3c5Ih
# data P3Jc9vPZP9vIPo5UImMzV1ogxo9izhCXe7d2RZzAui4Xxc620I9225bHTbKsjBNZguImW6RxEy0p
# data Z+LiYi2MMpnfF95ok50JcxcQLRnDxCBVnEGTMzt7Su5UTE2Ta3osEthHyM5eZkdKuWGXXnhVBvu6
# data XBMAORLIIdYBpaIe/c6GVL02Kua2DXHUxDYb0nRaL9vuLB682wrCSWlv1xTgrQY1pro+2liCRUpk
# data GvDq2mamIXUmObOuFz1KcmEc49H4AW9CmyA6sD7TTUnIOh5hjU9rjdpq6Pe2dyD1DMv3UZNAKzFd
# data H22mTHPbJAxtmg7jnZUbWReFY1sm4Q4bVS5SEj4Ht8lqaTPSuGC3VWaAjwytZbpFkjpYMeTUaQkn
# data iBSaWCwoHvCOswvKacwUEVvrvp2pEJp1daM5Widx0MyKOjkW8yszALTNGY8g5FcrijtvfWA7qw+6
# data iio+c7DCLxys+JCDZX7k0EIq5kdOkBOa/ZtNgH+16WC/UgMtAgE6n0Qo/AdybpPZGaj4qGbAe7VV
# data EC390/463JoI1hexO8His8vxKNg/ic01u/VN/X2rwGwWdUCvhKpCnCSv7BpYuRPa2G0nntgNnyCa
# data bSKn1O/2MNEBJmkj4d0RO61iTWxZEJRl+DnMq57A32A092SfaObUO8idnxykJxn3e//TIYwe2/Ts
# data kQn8aLJbRVhbZzQ/e8T/xk/UcpULL+r33u8oTFVjGuzZXLsYVsIWewJOBkuw37u0Q1cbALrjJftZ
# data WPn7Wxkjrem2vji0B4WBBhGbXE3rlWSdfd7K1orLbtnEZbRiwPtzK1uE1N1WoEDiBreYpnBQ96XX
# data MJRjW7/ozt0sNZFfcQWRDUYRdjgiO7l7WcJ5O1V23s58eJ4LK0q+Xxqa0DaOVtdHwEg+B4kZ2zjg
# data XQFjEGjA6ppENxGrSW4n56B0kw7wCHv60Ml8v3d7B7E8ZHYMYyX3e/1el4vMhLUTWgrsWbbbFqm5
# data afdN8bobSJmYIS4bBr08DlRb3fRFN5sXqBoGaxlkQKs9ikzPHu33boERLLI2QkqgZoH1C7A1rnEC
# data oN5ioF6qlYyCaSJr8efWVCw1m41H9Tr3mUKp+cTDYC25xzhVGNR1PVeND4MdEmQaDXwr7E08Ae2s
# data DjVSGqV1iXFU2qGuniV79FENxcaMaEoT3mAx1tQK3K/2ldeNSJNjWTqZh9vFRItAbwd5jJLROB34
# data 2+/N6WipJTq+rBWpPC1kFKWtZER1jak491ch7GcI4NxfKETs4RELESq7RCEqE6HrjyN0k5Np//AM
# data mqw3eZlodRWm3rAGeeYFnMzIdCdIkPInO+ioMqGC9LaDv32eVlhNbjFeCDEdBi0HewfoAnM/UtdZ
# data jqRpj0pMciypGLSyjzxE6ioL6LeSII8B7GtJ2UNDGtC7z5WFA4vS8ELAu12BZrCqNRWwxsssWXgw
# data td2F1MXW4PLAsn7vXbBF91g/SNPx/LzllNU1c/N3cND+LY7GASCxyUBVKX/rlgt7x9SSoK5L25o4
# data gfyh4aZd8M5NjtUGmghdZlh02KRPsDZxrLwkdZK133vJScr9E+JADUTS/8mFAWW/7ziXci5EXRtU
# data Ts7cAvuQWmt97U8pO+Z8NSOwAnb4bJDYg6Tl0dZNfK6lbiNvXUWsSrD1e8v+bP2ldGhbm2dYssrn
# data faQH8eeS/7b5vKNh1L9aoqBstOtXWzNXVEx2tSfT5XiQUt3OGg9i0xtFZWQtUCrgPksp34M9PhkT
# data a1TNr5F9EKeBhlstlPo1K5oU0KQ9SoNHOTqHlNF+2e8t7dBCyV0dk4huepSswYgXjuuN1hMPR4KU
# data PmsBiuVpYW+HNbDV59X2kFtH5N5XMCinjEbn3lVwDSzRRRak+iusBdC+7PstPm8klwjzznpBUDI9
# data 3WxkTHmGEDOxPhYq0CxJGcxSRZuMsIr+5kqJ3oEf1zA3dTAOXceHNhpLygle5tqRqsOdwItpsNLe
# data sY7LUIIMyGGf7vdede0AyjztYowBGtoi0OR37q5CimVQS+2s81CS/M7jVW/cU/Nz6veO7ECTihsP
# data 4yu/kxGO4PkBiht0EcXOaEH1uoz5/H2XGvT3RJD/CQCuBQilAuz4nkIJADEAYQBSgPsXKSSAvCgI
# data n5uP0CSAXRdgLSlpDfQgz+/cXj2aXwlIk9S5pXoRfz7b3QN5aL2N/BLqU0rtl4T2V12UWgT6g90c
# data mRtaS2TmS4uWjHxav/e06xDM8xOQc7ZRBrZdGO/vk7LhOQdslPyhLRr6zTkVCDwvXCWC1r5zCqND
# data bn+mD7EowYvU3RcnQytQ/1K9EB/Tn+Tr5/BeEyXvIftNSgh+Zn42+MHbDeSVCAt+Q4sR5LxdFC1q
# data Yg73e+85dbVknJtcg6cmvP+5c2m6bGqQJ0wSriAWGHp7Hg6oBIlzLmsTi0Muh1z8A0pbxehNAMZC
# data 7kKv2EfNmJfBlJEbsXdqIzcg/ny7ID6zE8X7vGbfwjrS0xwXA1I90yUoO28juR6gQaJTiMn6Iu9c
# data ZlslCgrW4g6IyWrzATO0k5kf1nNWQRkFGim3HanvNykwP27A25uUmFaQHSwBaPF700h+RlK+HxH0
# data 0+8VuFTzKEUuyFZ3uyBa2ERDK0+2y/mVNmZewJckJ8J5yUbquZykRpsTxQkbCU0YXhdttDFlCGrN
# data hP5kjSF8bz+3k91m2NAoWhuhHyfZrx5Y7tgYM5GOv1Q32/7zHdjC6QjVAZQC0OdBliB0pxE760Gy
# data CI/JRDH5BrHnFZasjBrHL9y7C3X4B+5dXb93nuMz/fjb0bUSBVnz+9upYwgosteJlOSMoJ9/HyFq
# data JBxFRoH6gUWnF7ZQ5lB3PhJYzz8Qy2n+LCglKuUBZpCm49YGtwB12uT4vu1f/xj0Y1DMqccP1DRz
# data 1z95A7y7K3aRTFIiMu/VF7gnF/7MFWl7a3/mSnNstT/bx70pMm8dfcghkBx2CJnyVHV9ORabFxjS
# data cfjo+UDBLY7Dqd9zexc2WxNhZNiBVN9zpdoG0G/bQW832NWqCtglfy2QmM0LVCmvG8L4dx2sqYF7
# data l7xeeOAtAEtDdcUeoGq0xyZQioDDoSlEglZtSr6/O6HfW+FA6o0w14XthMrtFkru8z7tE+Mb9ljt
# data kjZEI3d7wQ3uG3lILLpvK7hh1w5/KiLbQdO1XQVJmzyIPuduK7ho1/L3xJe04IkVPzRIPK8gkIK2
# data m9xlrabupj2W8nnXDPyTexc1c5ah/JvcuzWgRdvOwOrVPfi64CbUDvJMDaCm/BMw2H37y52x225y
# data 32iN6STtGy2/aijaZFC85xRsI5qLbS/Eq/m7/VVpuYYn+Lv9fi/tEEf7uvOr0/FTUCa4ndCtqn2L
# data rdjyVGa+AdbNYnICBWuhDfYDiRDmftVB5u6xFNiegh3WwL+MyNE22GNfnVL7lzYhw4DnM7//kj2O
# data Ss8Y7RCLUx32V4nXH/tq03pVXWLGAf2rHiRMvmpYQO7NS9HB2htcUQHRSyHWG1xZzg3utLYpsjx1
# data bMPstETgbKaB7L7vtF2EvBlDJwjqCc3crQKRmTNMS4uM3Eo4+6ozcoZhn15dPwYkIhZPNoSPjoN6
# data 69sucQdzfrkHqx5aKC24DXvfmwOsWYyZFMYqx4/wlm2iOvJWpFp0i+zko6uHw+/IalFLcMZBTxR9
# data TdckTuoKrh6TgSaDRgefQzievACwyM9z13Nu21aobbYbwAVK42wYYSN6HjQ5+RZjdDrI9zwA1znw
# data QwGWASQCVM1FaHE9hSogPPirBH0I+CaAFQDhEB8HYQQA1yJBn3wL4akQfHPdGBxq/IcnVjAS74VZ
# data RuHZtUo8wUD41Wd3rFMZHKvjjYmjkVISCT7igMAwNdtQJ/zzZQ45z6LJSS5oZu4sv+7mZiuRYn+N
# data qJKsYpGDUsYqiDcwbSBWLbCgGDmO5k9VN6YJ+LdN/d5GO9GOHus+Llq+jxujDU3Zx0XJaXc+HZpy
# data D1If0So1dyDUQG6sbB8Xpx1OneWU2fo2KmEfN1Gmbwsdfv6BXhxJbfmaccsYanpK27DQr44viwor
# data CvJMQiM+HF5CuUOo0I8GvL9yzdzCf3zS1fP0FftI6l7qVw305JMNIbNYTW0DNeerLvRM5dXMzrwt
# data KnywVyQW9VIbBe4r3LwMEX+SNU21Q7/ZQaE3rh6PWOVgGF33xWHv6Dd7EFNyVTeP5vXwf+zkXeA7
# data lsfSyNxmOman7QB9TvCpjplp4iF8kiMxrXAIVzumpRUM4UrH1LTRRYN4lCMhLWIIH+nQpkUO4TJH
# data VBF5fzfdgiY/aiHvPhIsRM4nW0abXzwRYV5+ItKccUJ3wjJ3B1afUGWo0mPSthkEJqTKA5m/YqcS
# data IrDwA8aETJfmltUtxOfmFtRGZYRX8DyVSVMk1mv2xNDb9pF0hZ6t360n3jiKWYhPzyW7SIR9jK0k
# data co2DYvJtqH5zKuLtcRHw/ogBoS8BvgL4HqDJQD4oR2gUgBYAA0z41ef7ZThCkgGfL+YbCh3NIJp6
# data m6Gyq3PlmzURb6BY5FYUxlRf41plxGO+0aut/Zj308DKAi9c2Xgwg/jKvoSs7P3ztxsEvJbb0Xqd
# data i4mfUncdtBtS07dDYD97xf7RfEoFJboO5lwAHQj7Yttg6cBW1Z2wSvBCx4UpKUWYCX2IVCNMGpib
# data snUEpGjA7kEfAv1biUdI9sPVbepaEs5v2wm919vI74ps8r5NTLOQTtvz0ymgrqjklYTgEqSptWwH
# data jeheQ14RLuSy569I6fdqW0VmxuMWiszXOHkh4ZfAeg1GTXyqbws2ZhpSNy5Q1xtwvqGZO/fx64Yg
# data T5GkxzAPz3r5BqeuZU2HHAGiz/VSRwalrh+HNyOxifiTsa1i8yeRi7DEwaDFiMyANQscAWg0Ztxn
# data +29wcYrDDgEzvOQiJ48XAiVucFrFDS4x/iKnHhYKqVPj+70/2oVAlz5vQQeKQ+43Cje88DhGY+d2
# data +8DLmwHtlPcHdXUukU2Z9pA+yjgKKerRj7vuL1qMF3Hs7CUp8+pTDMf0mW2/TRnH0bN/txKKMe5F
# data fTp+zSwHG/vc/fTCxxYQK5ho5pz4P7TGgPeNPqIZI6sp2Ldy4m/YUYJ5tB72s4uAJQxyV6jGfd6S
# data jn7vyYHrMNoL9mxKjS9wu+Mp1QXu3fg+b0wHedN2nSuKJ+GJnp0Plkses6nmZ3ZWb9xukBsHvAvA
# data J2l5Vtj4SIacfx0Tkf3rvQHvhV7S9+2qSFtwOdFUUns82Gsr7MQjPAo7YaB8RIakXMbb7d2tH4O9
# data LUQsOnKGQu1fg16FcCHAesCNAHcBrgIEA5QBbLnFIH0dhb4DKCXhaQppIZyoR8iRhFBS58GqU/qk
# data 7n1V2S9MwIHmLZGoN8B91MA4dGjAm9V3HSiwfLTe8fumC4ANeP/98IL9aQpNSurcXA2+inTA+/3D
# data K3YpteqFBKgtf4HqDfAwjmSqzzsOfP9/8yeqb1iBfuIBby2UFFOJQEeXC/xWNhFf5+TFfd7dLj3s
# data wan3I5OHFfWBN3ydeyU+rHpYhU5BTbkA+BU7U5KIadPCdLEZgSfEmpu52cWUCfbz1oeGBRkFOA3o
# data KTFJysnuDxQDGRJ1MNEhpuQmPUhOv3d4a4i5IDUcJ3Uurob9vzU5Pc9w1f50wpI2mhJYpOU/RQSU
# data rwI7RlwuLbtipxNqHShQbA4oZ8umpyNTNmhadvCk9ByMyURmcLWjEMfz1kY8WBsTeGujz/uji3iV
# data oqZ06LXP29BBrM0trVIPJf3aw4QkdbZVBg2dAPd5PwWvrL77merm32OOKuYHmsi5mzxju2GbIcj0
# data uC0645EhGdkGkss2qqHGHKiRu1bSKNeKLRd+Vw6djMl7jbXb14aBJlhmJO8mwRJoJbctnSuF/N4P
# data 9iizbe2x3wfPjalkhIx/p9DJOaAvISzXIXT3KwrtgVAN8XEAgQCpEH8a0nfm0jjUTSORZcnQixiw
# data KeUCec5coi8Vqps1QZ4YCWNamfFP8MtgDFPEpuUZ5Nz9JviK4bnsCXJuOK1flAt766ROC2OmZjGm
# data MIv0qMAkNhMbD401gX/zkx09ITD/xLELd0JMDtRrc1GJA2rBTXJL/RQ/k6cniSxsOcl7BbyQ+9Yr
# data NuWKmFiXVZcxGYd/KSwmb7iVuRV10pwmO1KQcwFpSkTKfyyyY8JySknqpXeQ20SCGVxVtt14WyzL
# data UZorltdjf7KsiA20rs6dWfuJR4sk6vM3qamUh2bTc6ipyfiabXmswbISAE3stqpjO63UdNnk2gZR
# data OcO3+1wHW0dPtdseSWP407E+79MdZPdtAclnpHMUCzGRcmJdfGQ56JAylElgpk20eQknWE6biGZ5
# data xUWZd+qDrRNwBCalS8FfS6xbzo2To9j8zterM7hxOXU2ahoz6TfrqzZq7AkbGlsL+17jKQqZYB0r
# data AD4Ans7OoBSzQXLIGTiRxcquiy+HEx/xtb3LWAjPPS+pzItSYxVI63WnCMshnMl7hcusf9c/eY3C
# data CZiMp8CF1JnWY0+Q/QFb1kPao9l9Xrmrpqsgf/ZN3pONJmctQdA+8X/I2WFKH5MrxNdqqenyyc6G
# data pzUjrH1e1qU2kLPxGM1dqwZH5O6oC/IIWLIGdNDLDuilwUqw7c4pxshcpGm0XrVti/0XcOQycERo
# data zcqNqNXOlMRevElNoab8xzYet9mIFXduACV+Cz74t0CDvOMUIscH5GWXNDO527cl3xBYR+71T+rH
# data YnX9o5j0R052Ex++qaesz0Z28O8lvgfa7R3a9/fVXLOvlQHfYETn7o8u7Pdm+Wgsxh/My1UhU64h
# data AAfjII9MEuQJZwe84zikXmh9fx6jmolJ7hSYfRQnBCqmWtMwJe/zfgheo856m5MdJBbSrKY307Qq
# data Pd7gXoO2GoR7+73/9O0+kYyPYg3OdEsDWTwM5FA785meHQPfeiQheTfz0hgTkaPh7a11jHl5G0OP
# data tmxI39VLK+6OuuD4GDyXvI13Rv3YS+lXpG5yMJT02klHgGC1g6F13aen7NUTbwxdpca+MB8p+Lfn
# data oJHDnZRCULQTD8ZkTmHRDvCYloP+6vNGOQXR8xvRxE2WZ8j7X3vElqczqJhthsgNkXUr+JQxXy/P
# data qHGxL24zZG2Iel5QgpTmDULTU5xglk+TdwtpNt864EzehuJes7ztEi0/67q4jbxEQrHPWB4HTwh2
# data dpEW+HzfITJf5OLiteDFXOS0sP8nJvO3RJl93sIzBx0sClF/eutob2DNcEdAQGAvw6Q47mxeb9Pz
# data 2g60Znt2nfTPdxcia6CZMfV5E9sZM3nJStbit06zTagg2AXgQZcFNEk7Oedy8+u+xokmvmctssXy
# data L0sjVEgT1PSRfgtQUNJUH/GcgxHp7n815YB+iweJfN2vV6OYfBul3GMb7xJuo6b4ND3W92wHnJJt
# data B5zS5V7AxNvetJ11/bBtt42fxfvVD/g/0en3r0X3/cHggbdSO5LIOxtyXnz8BIV+mo3QWYCPAT4C
# data uA4yPAPCMAilADRAdy2FFkM4qXbwHOHk/IlOwZ6jNYPvoJkTLeQt7Faw0naEVX9sbOa++YQzSHqR
# data m3b/7DuWzmCZIg/8px7gbl77oXTRn/d6i4AOWxzCaGEjkmtqzrYL9pCRJ/B71hvtb+nVeDus3AjQ
# data sS6rOWMRJnd82wwyyP0KKHrXWpwhMbFFIMP9qg0iHIRfPFHqjNtT6jSa+731/TvxO/i6nZYNjqTY
# data 9276UoWoiIwE9s+v33PS5vecaE+fV9v+Vtob6YV/jopIe6xDEP3H7pnYTvjV0P7GPKRCSrLKkGrA
# data +/5DpD5kycs0dMvXNHN3C7vD4beY3MznGziwkPL7a/RfJpc0khYH20HQZk5TWKUCx/IStMMhwsvq
# data wv+UISGsUiPYHSMdhamDErS/fZNNjqXH+rxl7aSd8Solb0V09M878zTvcb4LWll4O3xDeB05eRvw
# data /qf/qfmU8qk0BHZ+GKxbQdflnD7vXQdS+7oXVBN92sbjc6sFXT9Czr/akFrTGFbW5+1zzLbxO5oD
# data eQ4zQWA9I67wJWLj739I7MJJ1akZSjy8apshfEoYZqcwl1M4NjCFE0Qp8Ul9l1VuDM9Wbo3YeNxG
# data vojq885r224LK6MVMJ/26WlhZYSqMkdY+eCal7dd57VcG9CA9P6NA03ydfdV+bzb+skoH3eQr5w6
# data qzI7dckk/mQbA7vQuPQJWNB1PScP2jrXFl5Lcu7aW+4B5+LVmBp3gTu2qg+8Igb0n9saxZdu4Esf
# data bhPzu8llO5qc33mpSgsW88lV9547f4/YIrrc1ykByHZWDYU2z0SoAmAGAAVwfwZCNyD8GsIV1YP3
# data LG9BaASYAWkyCI8nIvQPEUJH7/t8ZH1E4WYucedfa0SYM4TgEZic28yqbbAbE0JTGGu/d2PfJbuR
# data +j6DvCBAsTr3BwUHsleuOs/bgonxkaPJm/LvALvKnY4nX91UFGS6wwKvGjPbUtnaqMBecd8xB40O
# data 6tX1clymD7DEP6TbvwXtLrJSE3MttQ9RC4lttlSnRRj26rcafszOsdyNoJT/4E4rmrlj372Y0mcQ
# data OVIYxnSLe4n/mkhcGKY4mH6L21tYjivw1pSPe2lZoURQnHx/d7ygLDPli15608Fe4RuZnZeySyTC
# data klv2DYovetGLdLH4w1vchWGoN/jMfnzLvun5vZgq/jhcVEz26xd5X5yxvM9/ybG3kIxKYHkvgyon
# data 8QvDvubj72TQJA4tfsOXfpvX8puefysz3/ALZ+H9wWMFlOoHwKmWr0G7kldLRFMsf+GonrOutlFT
# data kg15NkITvV6fTGZJyZ02pNptm/mQ/uly77vPZ7qpwEWpXitdTsXTxXSZoLxQP8IqLv+b/jVHABV2
# data jSon95VUPFVMz7CCtTLPQbGQEozGdWI0HinoYiqBfINiAummij02UXmxfqZ1cHYr/2t2Wf8zu7/8
# data z+yWDs1uSYawnKzgbxTF+g9vXuMsipl14AfHC3qF98936aaY9LOvZvBfJ1wj31FB/uCdUqFNCH2L
# data bjLllCNFqjHAL1VsGxyJ7r9GMud/RjLrv0byrYXc69TZfhk6ExRaf4F++rzZrT9wpQUvpcQP7pWQ
# data sqLVsX7JmUlpN2B0Ww3Sl69GlOqVN29wexVZdXfCj3fpksQNsE4TLnLX469FSNfu1YfejMnkT7nB
# data V+313ur4BXYJckauqvZ5m3kPN5rXRdrWyAWRma8b8klPbGLLtQWrZXcqwYYCOAnwNEA6QOMxCv0I
# data 8DXAMYBPAfqOgt8JcAvgXwAXAA4CbAJYDbAYwAAwDmDHEQq1AnwLEAeQjInn3+etsN/gLoP8Z8Hc
# data Fx4k8zviYJi9elfDDe56cTNXU3DEIREz5V/oOYO6fjxmHWkos21uQBbMqruDKb8TqcNPGRajXq+r
# data Q+CQwH5Gu/f0k3aAFsOiDI71Fzl58pLaCN5zdwMt99rJiUuvd3FH5b0bPFXclnUvHDUuSbnBNShQ
# data bGD9QaVauSQlMP1QL51w0lHySMu1wD9rvzFUe2qHzzurr/uekI/FdWy5h+oJ7QZ+YlDjl2BLfjm4
# data T0fhppcqu9BKEd5ZU4zL5l7n5hUIMeG22ELuzHQ4CHIH3xwQC+W3F3fq7197/kUtXvNy2dy39e3W
# data LwA/xOP3rOMBV/F4i/WR9Ot2GcXrqwRHODmhKNMXJ1+/hsE2ZaXVkatf/HsX2pDZ9lawGmx99DxS
# data SBw7wNuge6kHl7EUdI+kZQUnOHPwxeVccI0sMaMH9ao4+gxVtiv1vpWKD/YIgt/X26yKF2eBF+Lz
# data Lu1H6s8scwyn9JaGQzbBl+R9RnI3t4nBlV0FC4LwmzXF+sG3fQULhDXasxW7BccquTC5FKvSxI8i
# data o3kr7IVFQZ5R6D1upLbXO7JDhQ0cu+JTD0t/6gmkDFzgfNjLVo7mz8pvUb3exzuWcoLZTMp1K9Bo
# data KUmTkdeBixXA+93gvV2ykrQ+79JWpP7OssO4JJrSfNtAGUUZH3f1PLFPf7ohxbgsugaocOIquTV8
# data 0FdjI+eCs0H+tIcJf3xzkTJqftTj2w2jM8i5zhvg19OqwbObFv7sJrIWyQX82TBZR2UuNdgzq/Ou
# data 27P/2utNcJFVHWTR4wysxeijfi/u19bxXzaqLgyd/fi81x+C7jrcC17UVfIt069dwm+/oFBFPEKb
# data T4VhamZyt3czsZwq9DRQj67JORs2j1IqcK5hwHuvZ5e+0/rbmMOsru0tlHnfN7ySQ/JGqb7tzeE6
# data tw4oycgVuJF9j6PRcsqIU9yPMO9xAvl7nFDbp3qPE2l93jjfdeg3+Ms/7p+aufnTztd8gg/hsRh8
# data 89Ir9mGGsFJpaWjpiFJJqbiUKQ2BNKFBUEqVotIAU4C5wlhx4hrXgsDC3H6Nu5uNVAd7A6nAXtEw
# data 2v3XfhpTZs0JZNacSekuU10FG8z9KNk9+bNpZoe+PHlqPaVEyvAqln9/vb2HLtpd18xdfhQNnu5q
# data I1LWWamyFH4NDMO/gI3daqMq7tloM6tZaSWewsJ+ERar/3Kzmds7YnR1pIdlMt0CeqvhoIcNSMSB
# data JrD5mCBTr3fA2cxtH1HTU9AlUG41FICf97Kk19sJqS+R1IckNRH42OZE5sy2p0ZHnjCeefUM0dwa
# data K+Glzr1mJzKPqCDvV+XWEDPwZoukYl/4YjwBL8FM2Q69zi3bZU4dbkXjGPN+iEXuAovUtPm3lfw3
# data vqyVnNQpdg229dhOJDfZznShpJ6GZq59KViF+HUDeUHS83BnqtsqMJ/my723A2ns1mbO8kpE1RV7
# data xPKoynwDeV9HTrY39pEvd6OPDMbWQew6lDwcJj8yeE+xClJ+stzmdvE7yPcW+YGPOFRU56FCzkGf
# data u8KUVQl4sOR8KPmVRVcZc+TDVga9CaAGG8kYRvLmQN5hy1hzgOYzoPGyMIEyBqxFFlbpk2D5m61/
# data 1GjmdGHj/mxRBbXeszRz2jD1ES0WlJC00ZC20yKoKPmzRlhY7NBYA/h959VqjTnYJNbkd+dUx5pl
# data pvAxsOP1UWBrGqsJDcPqw+SBcmZMWaqv85nqRLAcF/UJikjNZdW37Wrqoh1RnjTtUJu/9pI3FCML
# data 42HsuvvDC7UVwhLaw4KmntY3+L6CLZRBD5P7TncVJLFFSd2PVsvrAmeddphCkronV6srdccSYEYf
# data wFh3ATSlDb5oOtVLOLmr8I/0n9PIO36Sc5g/ox1ePcUs5WcRxLcx9cgfJa8MtVDKlxuoenS/eFJ+
# data d0/VH/nfp007MlhiJ1/CWTX9gHhyfre96rZdSZES36YlDpXYxJe4VTXDHAI9NVTd5loOVoAGoGKT
# data uq1VCeXDilmY2z96p5YX4uE8fqZ32l5RkRywr3qpWCHWuccWjoK6X1eFqUJNhL5JnSerpGa6/BBQ
# data iXb/wBWmJnUfrRLxN+hfVL2Tzs75vJdefcJxFehzoApNTOrcW8UmnXL8AvGPqkLN7FQpeCYCx0Wm
# data z7urV2pCKhrs1TF4NI7GxHvJ6xVj0v+W3td5K/pw6hYHFejr3FqFPL7Z34A2ru/cXGXrRTOlZezU
# data Xfq7VhSb1LmuqlbP1qem5neurSLnGYd6KQFSUb3SZNr9l95t6QJMdrppCTv1mxwUKnB/U/BbBDml
# data Jbdde/gTjvrOeVVC83dYVBE4JdQ0zEzvZadITbSZ6ZU8CDMNN7NThpkCVVkpw0tk5rjK59NiwYOK
# data NQWbtxpiD7OzNKZ+7xn+ddPYqokVkbH53YqqOPPoPDQhvzOq6ik+DK9anjapKmqmGk8EWU/AUVPi
# data oNZBvpa0iqyRmUelmJmwE7D8bqqKAmo86CFeVG+lIF4wc2ZxOJ5VwihmHwGvi6/VUfmYmQbuOCpn
# data VxTnPjIhqfte5ZxKJkGgmF0y+zD4qLMeM/V5r/Nlb1YmmQOh7I3KORXDcnUwHktlUIJQMadEjXVH
# data gmYlQcl6vuSFymQzBSXPVeoqQnNvsjSU/bpycS7jFjMWybBehhGZvntwnhGaRNBikvdYpdBMzaI0
# data Sd1fVC4S53d+Won2ow8DzZEOJiDInAL+dN9dgYo2vXkvUHXrXmTkagdF62FPOXrkyJHvP6fQOgAM
# data 4JmMUAPADwDTfwC7D0IhQMskhP4J8BXAPoC/AbwGoAa4MRGhcwD7AAoA1gBEfELx/xHMvzUIEalc
# data UUn0aX7nsspmDu1MrL5iT1w+s5IDHZmMyZ1wM+8dp1XOPjIY/+UhoXly5am0OUNa4l98iUSgIFmx
# data Uyvn7FODhI7tEZjL9PmdcdBuTUmQp5XVHdENvQk7xdd4pDL5QACszUhoOw2TE/wv+bZDK9XYnN7n
# data FfTo9lFYqiOW9MDD46DpGZzfKaiMzSUrFFWa0nX3KQWtewd6eXiM9Ol4yBQJef1072GWeETR+Bsh
# data 0L7jWKZbxjIVZCX8fuz8g+LhXzjI6hTQkhJJ+fkHIUqCn3/wuEpqYNwCRpBwLVxsGo0pt22AnHYl
# data df94TOhgmRCT0pbpDmRv2ihYz/md9ccCzdR+4CMTbAoyT8e3OUMB8JORmW7bAxWgBWBdIBOlokzS
# data MtocGRFWtlMvu/YXWIWfHEN8C/uPBZvLIga8f+kn9PjoGCnruUfynrSSm5+/HTviEDMn9L7Ovx6j
# data y8jb4T7v1odsnBAzWGily8qxQNvnzXkoxB/otzooytf5KrR4VC8zb3ZIILb+2GFoXc23bjx2ZvRI
# data EwttL7eGmhnH20ClJQ9pHGxeFikzr4HyRXryN1x8nUuO3bYLZaNKfN6VvIbMODaqgpo+0nwkPM2D
# data JCPwAX2TlTKnYWoK2LtmlYE2/c1GTpbjHlLA8WALGXk8P/L9QLu4YyQv+iE5dd97LeYu6xFAzyMf
# data ijDLc2rYQ7I7jQaKsJ5ANnAWMpH6w/6sH8jTKqkzv7rRxlZ8YWOhNS83N/rvkDdwVHxghuGogxGf
# data hpj3KGOgEnzexjNEYn7naEzm4fP29IjNYwxkJveOUtN8XusZ8hXBvj7+78xU+bxNZ8jfwuy970OL
# data YxGaDCAAKHKimV+5UJbFGZhX5JSk17hSyLfB6yxOhnynm9XsjE93nyJf405zHVr3ds0W12/rRrgu
# data 5r3qOp/1vOvTvNiMca6YdevBCmQqrzipLMoTLqA9geItLnHWdBfOe89JQ7sheUzX3pwrTpTFdH2y
# data ucY1d91017g8keviulrXXCgjyHvN9VbWNNfz6644maz3nELSP/+9qnvoe9USJ1o3FuoIXV/kPe96
# data M+8J1+d5d9qpvK/1m51U3jWotdb19rq/uN5aR76RTnW9lfcr1HwW8m5axTXus+Tb3svkj953FSxE
# data qgKOTRy8cRLE/hWTU9DKrsIFe2pG4gBTUFdhCuPJZuiiSKPIFHMbaiwthfI+TbQVdZ1byIIsHuXO
# data 1V7nBOHzgAM+ToDJnVRJj8BwUo/cnxb8FnVCzzZKHAKK5H/AyWrJ3/0oK6DLkCK5O1CJxvZ679mn
# data PMKQnaWrYDljljiE4n16adOjWGQek038n8IFAX+epJL7waUcUs+zNEGfJHaRI3Yp2K/SAe+TPawD
# data CYjlFmvRjN6vn9xE7lE3RS7BVElPeDKWYaFJUELGLKigIDbgfawHdLUhwECVN0a9o3+siWjGMAuK
# data m2utt4kdUiYR9mGKnIJzu+v4u8Yu2QaBhTELHem0Se+8FVT3uT7eglQ/cYJE6tEDNvKeIbTniAOx
# data VNmAN7hH6JDSOgNtYBI+1P/n9kLDDH7Mwzhoi2brSvDPtqUY6u4uwYdsDyFPAH3RML+rFtKbwPy1
# data RxrysfUrGxoLdIEdhjY/xQnlQKklwrLzHKvWjBZVhGYLzU9kN8F+dI45pwmrp1WUypRNehGZGyBP
# data WLYyV2S++CBZeNEjEI5Z1evt8InMy1YFmDPqhGX/Rd/MPm/gaaFZMFswRWBSgy0ywXQXCc2xpSaO
# data Kgh3UyGMVaZQg/e12sdMzO/UVl96gEIvPTgnKTcIzepKiSNNYs49/6CQGe1gJIMv5L4ETGgeHJ3Y
# data dE7Df2MhzXTT0nA3yyL3vQKJIrMtXUr8wek+qUdMiTDB431i3q/PdI+iw+oFKolKCvK4fxv4W9Ov
# data cIE15GuMw5vpXskUtTIQvHDJAwmMlzKJzYEKNT6nYeuTwOcN9lFmieIoJwsI7Sl4oAZe9noFvoLj
# data R7nhATVdRfno/oECVkH6ezggLd/DjQwg+IOBncdZ00jlUS5sFqUINKvxHm60Bil/4gJn7eEiNL3e
# data OwPEFj5YQPN1mwaeAW9oDzfKTCzCVy0Un2oZECvOHd/DRUfWeWiYh4/aw4UH7OEeiRwJfs0mK6uE
# data PE0zVzBuvEJizjPQXfSmCMN4t1sM/Wigx4AkIfQWmRQk5ds7PMAApXSjCf4J4Hs4BT/avTyu5PEP
# data B/ZwqoDMtnKFxP0IvYeLjPznA8OwPdwYaC8qktDz6aHRFfJjpqBmDMwvwBMV0Ot9bYDEJXxLGwd+
# data eMAk7OGkAUkw7gDN1yCP+Z0LqyfsA//UYMYCx/eMOVV3mzYjJZHHnSCN4+9JPSxFai8emIvlPdLu
# data MbZm7tOxpF+JObyelecZ2HqRnO5avClaEWHYbQuB/kYFELrw/B8QKAp57ifwc4rmU+MGfIA/AqXk
# data kcU21nyiqyd/6tB3NZRknw1N+qbpmP7rJtqcVV2Dn40ko7kru8Yh2IMfT/3SIaKYrnNLDtdfwoFT
# data gkxBZV945Iwey5PQhMP1unAKh+Meb65rQjT4j/XieCXWGQwGxvEr1eN9yYWUj6dmHs1suyC4DtIc
# data ijM/WliyqFRhirq90Lxor3jKXfYm+6njmuBkF8ovvP+wEMVRD/oKeV225DyH5hGM6Mleb/aAwpyS
# data Eo4//L2ZK50aWELkt2rNeFNQ9+mUzM6ixUhBxpHdAfZ2OWMuMVIlQd3z9KElTNf2JVRF1JRhRcQ3
# data CDalp0Qp0lPCSm7bQxVSgwS8s2ABZQ6uMOkHexWY4m6ZuIDErCPiklC3LAS5T+6SmIO63nyCfRTF
# data mLigAvM2pGHBFoUWEsjXT8z4JRx98LPu9s3kzdV5O6WMyGagrUNPRk07lIrcV3ZGcIKiKRgpP/ot
# data 88hUTho1Nld6YLGxFNp6J3xESRhHxXnSjvfsuD+VE7201bBYQnUVZ6OJ4fVUQtRYYS9Ni0vu5FEJ
# data bAn4sZxEHSrWeRIL4w2ao8XcrZhilnYz9Oicp3IqchpzyEuNyZWaoyEfyGAlh3IB2X+rBT3BIPdT
# data heQWTQ00+sRJvoiabnjUkNk2jyVfRtmtSHkkZ11ObM7YXDQRuTcUsuZ7W+V55z0Msypvvy7kQJmu
# data XAfjnN19/Nzxfx6fZXgkl0lgphzRTzcwHLM9lKO3iwGjAaO2hwBGbXc2CcxhnCDwgPOUlNCTcbcw
# data hzzZ4m36bcnnHCmwexbm9Ho/7WegFLXd7dKtY7ocT042RE1DY8/qdW594cJ9meWyYjRRtn8CPl1v
# data H7OUC54tNgndYuFPMhHIlyB+WNlUjo3rXjGMY2Y3O/fmDS9lHCLVMI5+SeRgxg2D8QqKmXKSVvE4
# data 1eVYflT3hoF9jKxVUVfVqvBiFIseaAtLH/8OdpPx22TaNwwb3OJg0f2T20X3L2xBk9n6kzg6JIoT
# data 5cwRS66L3QwbTV3yyNlAxy/icT1sd/1KsVsskpWf0E0yCPa9HDGinHlM5Lgo/FJ/7r5pBzUz0Hqb
# data iyoI5yjNYtDU7+xYia9AvAtsjaP4MVHADaQReShRZlsKc7K+1vV8Xg0AAgtm6/83j8n731af+a9W
# data z/5/a9J5D/+/eVTebU5W8ChGEwvux+8QeVixoFym7Wcpxy+UoDi4V7h2m01gBi4uG+GWCcWWYPOY
# data aLDrGZDQsZOSV6Y0c2Efa470GKT329Mz3QzRKyzs3EwoJ6lJxlosKwkxUe4RPU+Bh7CiV1YR0Mty
# data IWaak8gkHt+MOo8vyW4VPPqVgxU13xCbN7hDWI1BbCq7J6uIhJVFbAqpNQEv4qV3vZNgiYCtc1bc
# data I5rx70NfHfpmSHr+X3tfAtbU0TU8c2fuJYTIqohIFQEVFxBE0bplJeLSKi6ttYsECIKyCcGFLoJ2
# data sda2IF1A3LV9rVr3vrUroKjdK9rFt5vaWheQlCiBECD8Z24CRmv7fe/7/c//fP/z5JxnMnNm5pw5
# data M3PmzFwS5kpbmURSlqD1hZ1qf5tvRXwc7OjazpCrc6xzcMxmVeNPKy/vKGDn4/37Aqb1MJ3EQ9mJ
# data 8wadDfaSjUeCBXtIh0ZpJDnNtZsue1UcMKZK5z2KR0sqyhRtLdPb37yOpfsu23+1iVDqQIReC0Po
# data QChCb4Yg9NUAhHKCEZoFoWd/hOb3Q8h3S2+Q7Pt66/KLMyQlKzVu9VrZJM2HrZ7gyZYfb9fI6u/H
# data r1nuP+FVwr6FATspPN9wdv4WCG5bntW2wbwC/2K315dI/EtKVJ7aXZX+WlR/EnmV/+I5o5GXRLf6
# data J6LIqhvnCmfUDQpfpvWEPaR3CbFKbu7SCI1evFeEorFv0RemYE9ZvcSdln+iDbV62jxNXjyxym6y
# data ESy88WkhLXc3SaSFETPqfoB5/wHDSpDSEmmbpAzdPF543nJ6favGvf4ld/cb1x8qb0Awgp1GtOhd
# data COx2l12VjUYtpAYVoIm9y5ld/AP03qWJ9dmjeFn1Afu1SfHH2jjRwn6DtuBJRjiqmlH3HY/rv2Nt
# data CbREaOOfeaXWv3xWIBq6smXUPkk5vldSgqNXNj2+f8hlN/O+hW7lT4vjATP1glvJjLp5kuI47Z3j
# data 4d41Hu+w8RgiM0lkxOp+8y1xLE7eJP4z6s4W8CZvTzRxX72U/VJooFv9S557FPeBPzy7YjP0TYDS
# data ffXu/dAkKB3EdB9sHFzAarGVPlorg9XE6rFcGawe1qsXoVewcjwT42bU/QK9+gVWDvQLY1g9B2u3
# data 10s41qtP3+7qVVlt5e9sjuJALzeJVzn4FbdQq1vLP+ovu0W39k7sdQV6uUdqlVh3mSQSdZ2UDLny
# data jrkw+0jljLoTnvu0no1y6Yy6+92PVp5vmDLVvVHhvgtS8VN317tL3YzeuyOh/CuNxXhqkRSeVCEn
# data MKB8Rt2+fkeNpwow9ORZeMZpNMaxGSzQGgcuEuA555cGb3EOLcZLYiy7wkZkcDnvGA/GZ+/3cwXS
# data K33AKvcpJBNj1H5X2Ajfx3ri7lX+KVgas7B99Zc9o1v7JY5lNevhLG+TTFTXeZKFV8B3Pb4fOMer
# data T/zuWRE0qtcGHONZ6lMxE3Zr72SfUmnF4BhpacwlbuTUuL4/nIUWzUZFgcnobXWrPQvjLYnpohtO
# data kwHsRtboVvasFR7Dfnu7zbwyQWkZPl2of17AoyZeuvel5El7du+WeztePmq8B6HL8Lw6CuKj4jcm
# data sHfnf3sNhZaqjlb6aXen2eMT13DMsERaMWIXKX9KVQo7LzU/OZvE7KyfTH0bJdwOeN720PSsJAPR
# data QDRgpoXW43oqw9GX4/ZW7tX6WYSql1WwE35uqoWTQjQayn4ZCvuz25aG6WsfmwerqcLd3J4umDpj
# data D1vCtsoqFaFuoZJSUiGF8z0xPznPDZ7vOQkxj17sb8ELMt9zq2BnNvfNpLls3MRpQbHsd6UTpj2u
# data kZaGX6QVZMBYLYzrDPDS4VxjMCddjxrv77SPinRD17gkWIYHvadS/yCp2KhSnKEVaCjMv5T1rSes
# data 4PhFbB/2cxvwrXt9DbdevBkJF6TCc3IqWMt8rYfZW+dR/wy/3mH77JanQxCYrbyq4qCuqXbkcjzG
# data o36Vx84riUEKCbJKG9taDrYGGwdJe8Lzjz+0kloArbCw6NsraOjl00O08+CUWtV68Qo7IyQOW1sL
# data PW3yXgI9T2xrOdK66gqqvEnfkV/ug9BOCJsh0Ap/i/d0pjeaAGs07NjNKnLsJvL109ANKYjUq8l6
# data izT82M0izk+zqd9i1WLlblM8v1HhD2cI9uuB51ZDC4nxoQ9Ygp6gps6xqM29ETU/EUXaKCIVxwPc
# data Sv0tXhPcyklMfw07yzXOChrZG04Z7JcR8atJhVsZ5CUERc8KtLZYr84Wn7TQzQWrOdC8eKG/xWed
# data W5v7mIyD0g2h4qmLa57HtbXYWuNDoYW5YexzWY0pGJ61OS9FY8rqgNHs730j9riVSkrfMAUQt7I+
# data 2vgQz1Jry2dXPSs+0LqZAmSB2h8tCMFzu7eHSeLxWxw55qdtqh2ilZTNh6dmRSdvCsDztbtM4cjW
# data cm8nu6dmlykM0jGdYWPiR+MJZ2pna6Vm78RALTHFYzazkpHsTi8VpEpUzbXFMatVjbXuJuweFLtB
# data iyumxclbpu2H55PB5y2K39jKDALrtGnON5yYT8wbZm5pqJkfFHW+oWYqpKaO2HO+4fi4LRAgHkpL
# data ccUHKnTTA8ZqRlNOUlC58oaGhzGbHRQjntOvEi0uwxv6lBZizoRU0mI8zqMsAbmBJ1dx7uvJBj8t
# data Zx41Z5hGApJgrpKCRuHxXBuZSyrwhnqYnxeCAkuzGzGZre5fOil0tjqsVAWfoaVPwWcInPQDSnfA
# data 2hgIz7zPzJbEBJfuaG7PY3/N29ksS8Ll7mWzLfETaiyNUW4V9lRTlKRih7k8uW9ajcUCuV3pdsif
# data bdGwutFujlRTNNS9UaMW60JuV7o9uq1lbysu//mae6ifBlqaFaDtB+eQ7ZC306xLYt/1bWyVVjAq
# data IWm85p7SAMgpbR1YISnbCbNHmtf4Sip6FaPg4vF+cH7vWzxuV/F439KQCs/S0Aqv0rAK79LACh8o
# data 6Vk6qLhPRXDZ1ubrOb2Le4E1PpUF+1QVMV2Q+oIXJ+aVi1HaRW21xYJ6ls1q8JqP0qot7ahXmQJi
# data hHuKMcV+YmzBvmLcDjRKkyT6wmd84qCyCWMLtVZY37breNEgWO968AS88c2Cm3EPwIp/C0quQmgQ
# data d3dizsqa1eAJltFY4NvQY1GhlpizFwP3IuAugBPD/IHAKTik2CWMMfKilDL7PYOitN8d0h7L8m2Q
# data QT/GFsxq8JjPpC1Y3KULk/Znff5O2v2gmxR0Ww66uYu6zfgf6DYJdJOAbhsXzWpwE3WTL/a5cJOO
# data lu/fP21Srz+OT2op4uTfvCCVf2TqI/8+JVUe2RuhVf4I/ec9iIQeCNCDDxf5NvBiD0b8D3rQD3pA
# data oQc/QQ+I2IP+/9HozmrgQCdPkIZBWnsaMXulWxxabbxDq6+65eyF0mKHnAuiHP8yxUjve73HFzdg
# data qbWlvdN9k8/mXbN7l9nppk5voPzL2A151paGTp9Ny8UyRl3uPCqWEEhfAD4vBx+jz3V6Ovg4oGo7
# data vRx8jPoM+HqVBW6Kj+pV3LMsPqpnsV9Z/Fi/Yl/49C3uW+Y9tm+xT1m4pv8mn2JviAM3eRd7ibRX
# data cZQ2XOMJdRqjVjYp9wVUUDMySDdwMQGl/Sru2eIH+3Kfit4aYkZ5fcDjSGIksGIlMW6lARW+w1Y2
# data ffQ2rsCwj6wo4ip6mONmceUBI5l3xeaqhFkWiYcaArtPSWB7SZJHeUUa+D0/j1K+4uHlgW5PmZP2
# data yypwjKwUD5vUVLjf1jK/Etev9jyHOJNMJin2rF/tkaM1wajKgJ7eIBS8FNcI1PQGvqBNjGnBH7WS
# data crZHkjFc/Wpuiabk0ozG/pKKS+4b+sDeEOzGNQegQC1wzV8CewP7e/npBjc4Eb5ZsND4BpwWBxX4
# data GwcWbAdpr6uqYR6v1UpgD42PefzSq1N2mQg6bUKSGY3x3ApNPPtLbvM8zO4/59okvveC73/c9v4l
# data ooWzjGxLw5qhO8ztqbR8pHaHeZHBs/kqv8P8UZpgLk5/BeR+B4FGx8fKRoNNBlLIjZ+wNQ7Si5YZ
# data ceAYo7KgVwMJXGZ8FuiTkOZARyzeLBlr3LZoqfHiIgx22QtCKtSphj4sMw4WbzOtbvBaxOpVN/Qu
# data OFU75i0UtqUhNdCngUrxqAR4yqbDE8BKsCkYJzS4ByaAR/Vp8CrwafBcm9DQY20sSF4KLSwzJoIW
# data wQXLjQulY42D1y43VkG6cG0OWPsS41ZprPGqdKlxF9STrB1jjC9INL4Bebs2LDVeXTQGzt2xxsS1
# data qcY3QEvvDYNhRJXg8ZYaByyKNQYv0hpPFEw27gT62UCWjjWmLtIZnw4cZMSLlA1egTlGt0AMvkxn
# data 3BGobPAMBB1gJNYU6IyrAxcat4OsHpDvUZBjnFzAbjhVNkgLXqql5QkWOq1nImcuzq2FvpdAr2ob
# data AhaVgD8bA6uRfZfCNcRCvhukBUiHQdpbXKnLYP5VDb4FG1Q/1W5quL/AT/tzgxasDMtiN35o8vVS
# data g2RWb9KG45Z1wasbRhccb/ApWNnkuR+PQXDu6GwxfwD2nhBUxk4EAdGtLY9cX3c5u6kzL0gzQKO4
# data 0dlz1p4eZSHaPprWlpnXbS3tH6HK/In/kH8thCk4H/v9UThEOuBt87n7XjzQwxw1N2o0+96qwkK1
# data 0nBFY3lhwhQi/r9sa4vq+oX39q2oXzGkIKNAW0c4qTpE7Ssg03OFZWTxCkWddmawWlFX7f2jEF8p
# data jTpgLhyx4lx7y/BOFJ5/GoX1MEtmk/1hMWjQaosk7f7DaHhs7fjpT2i2p6GhenZLdxQapqv9xv4b
# data pPxvLJe8t7bxAt+Gdagxvo3XftP9y4A5Z+rv+F3AKPF2O/WFI2a0wOPMSG2NuVAZ3od9Q3LAWtgc
# data FjCj7gH/T04HhCA4z7P/X2ptab7ew1wyk+wJ0aLSIdppWhplazll/d6CCol47gz6eWtc4DkULvlp
# data Z72E8vUSHAKrrbUlt37blffTEvrhIR7nWtOmNCsU28zWR56Oo+fitR1wrkbhl2vZ90Pn7ush3vvw
# data sPhN+ltXvpchFL7K/hLeqf0klTmTqxrDitaoFDf8i3xUqLF3EWh686C16Mb2ekKOm/oTup2rJ36w
# data orktWlTJ/s/gQH31SlSpgp6HV26tr845UF/kRBcBrXSilUBjJxoDXZ3txJ8I/E50EdBKJ1oJNHai
# data MdDVC5z4ZwK/E10EtNKJVgKNnWgMdPUMJ34F8DvRRUArnWgl0NiJxkBXy534o4DfiS4CWulEK4HG
# data TjQGunqEE38w8DvRRUArnWgl0NiJxkBX93fi9wZ+J7oIaKUTrQQaO9EY6GovJ34E/E50EdBKJ1oJ
# data NHaiMfLW5ky23+OYM5lZyjFTfy7YyjXmTJYcZP81hxq/eA8NsZwm73S2fGn76Kqg4NrQzW31BOfY
# data Xz89BDVOKiqsw7L4yimqqf1QY/8iguIr1aoXwA77iXYYWnTYuvoGSG/cCu2yFuhWVM/5gh2i1x12
# data eFi0Q0U9WHTljvrqvMOiHXbRRUArnWgl0NiJxkAzO+zmTz4s2mE3P9BKJ1oJNHaiMdDMDrv5Zx8W
# data 7bCbH2ilE60EGjvRGGhmh9386sOiHXbzA610opVAYycaA83ssJs/5rBoh938QCudaCXQ2InGQDM7
# data 7OYPPSzaYTc/0EonWgk0dqIx0MwOu/n9Dot22M0PtNKJVgKNnWgMNLPDbn5yWLTDbn6glU60Emjs
# data RGPC/qIaX6lQ5UzeWNeVGluJgmnljLrrOYpGjG7ZJ6sbCjZqr8Xu1cluRIqj7JsyBWo0HEVDmkR7
# data PXKHvT7+Xi7Y8scgFWoqhQuSShQexHiVdkt/8OjbJoks8xr9Cg1x/xENC/wRNc62/GyhF36+xoXS
# data AzmTFSpdvRKjYX2hROtUYs+fpUqGs1rOZHuMGkf/qcatssFOZV18s9+bCvrZtQKNou1ayW5p1Si7
# data TRvunRmNEtTa4n+V+4jtucWqHtp86CnVspFz2zK2EmtTzsLaa0bD0k+/Y33GhCJ0p5cGvmkKlp00
# data BXseVnBWmYmzChYPdYjV84YmTl3HEZDATWB3FGmlZ3HwEdip9PWER1AzGOr4qA8ovjs8o24ed0Cr
# data qjue+7BEemFnIKsR1idTicX7TY+asERy+hUVSHJvPMPyWU5zLerDWz1tYVahSVnP44FWWbumzpNq
# data 6mTUrHDoRHircINCSZiV3FTVybhANbUKN6vY3oy9Dp66huLYDnjE+rQpOLr8yiHrqmbWr+BYFLG+
# data 9uYVVMnejcjei8h+9zJRfLcpQh6O2NsRD3LEox0xccSCI+7piD0dcQ9HPNAR+zricEfMOeIAR+zu
# data iKWOuAtykjMjsvMNOfmGSPEN0APzRjhlsbc8o5wM3YqIXP2SfH2eAQW7SyEjf+G4lMz05fpcNDAj
# data IyV4YH5wVHCU1FlYflaKPjc3PysvMku/7K4F0FQwcOcH20WwkCJF7H3R+XYmexL98eE69FvhWggv
# data sNdyG3KzM+yqOgk1pIsv8g6WogjnbPvLqfUpojh7c6wVpu/AfOndaqLs3PSF6VmsW/koIoK1l56V
# data r4/QGdCIFP3SEVn5GRloRH5e7oik9KwRyfm5Gd0jwFikKFefl5+pR6nTdWr2hmXtdKWavWN5LGKp
# data BQvyxDfVL0hxvKKe6XXXghR9ht6gv3sZe5O0I+/uFXJys9l7rxfkg/IZ4tuas1P/loG9Lz6Jjan4
# data 7uq/rJKny8zJ0C/I1Rn+plJymi4rS5+R9zctpRvyFuQAYZeH7FMQkZSft+LWYBbki+bgsA3HhxR1
# data WU+EIT0zPWshsr/VPlw+AcI4cULzDNCPiNTsZDCdW7Q+NVWfbMhDIwyZOSMylkfFRmTpDOlL9V12
# data HcnmLQMsSHzjtR5aulUzD8YyPTsrMntZFhi8Lj8lPSlDL5qUI32HlqJtiXLyc5AuGZphA5a2bFwU
# data yso2pKeuWJqdAbaxVI8ys7OXso9UlJkCFmbI1S1GhsVpKUCm61BaSkYuYq/yRtDVVJCYlAEfeey9
# data 6HkF8JGcDeshdhQjk+EDepeZwnhzRumQPi8lj8lLRYZUyDPAkKEpmhiUAp3IyNaloAxdflZyGoLJ
# data SslOTYX8LD2yvws9IgLsZ2Eu6zSMD0iDHPssRqRm6JJvUZk5MUA4Zi9DBwJuoyLYq8ZX3JGXl5+T
# data k80GGPLZ6GVDY/rUjPSFaYbbypbqMtJhSPQR3ebklJe3LN2QnBaRm5+hZ/nsdfGOxkDzJH3EsnTo
# data 1DIkZgXbexWMxOZZY+mwgu262FdESj4YNMwvYuPCbIo5ihTHck6FxZaXhiKWpObNtvuD1PSF9iEy
# data ZKOJaQZDTp49Pwvsi1mlHroLOZm65SKFoqPGRqGIbHTtuXXXNm2/suFp9PtHpZeOvs1SkMeiy2+v
# data u/z8Cyz6vfhFdOlo6dWPS0TbymYv2JbIvHsGBAWHR41VxM+8k/TuTs5LzClE3UUzgdraXSpSVcg7
# data OEpMFm89UHX6AkKavQgVfgBtPMl2gsKoDs2DUTfp6KjGMQFRoz+eIB/VZ5q86OqD8jC/ZPljqzPk
# data nw8yyJ83rpDP/fpJ+dbqlfLHbw6Xf/Z9X/nyde7ymYuui3+7DGounzRv+6OTdu3iJ03YPXIidlpI
# data ywsiUtNz8wwRmfl56cn2zeX/LjjGjr1XHHRnOjNdmY5MN6aTIIJEKvMUx2pQ5KgJmnGxSCZC9/BN
# data n88xQH9R2ynb1z8QsmMnaaeH/VVtKgIUQAkrCBk6Mnb65u5sxgBigkLCI2Njq27VFiv3GxQ5VjMn
# data NdCR7WAASVIp6Ovp6enr6xsQENCvX7/w8HBII0kXsO54e/fs2ROKg4KCwsLCuC4IDLxdXrdIuzwo
# data Dg4OHjp0KJP39+1CveHDh0POf1s/6gR/rurv7w9Vx44de2c9gO569m6BliqV6i7yujsONUJCQqAf
# data TD+hC/5OOfa+e5kMJP3X4yc4wV8OHju//XW7twbv7+vdpl9XT/+L4buj3l8O35/l3X34kMDzvD24
# data EQ84RLq5uTGdiUTCI4m7IBPc3d0Fd5ngBVoKXjDeMndB8HVHkCtzF0EmsB4wYZABVeBEijki4wU3
# data d6lHD08vXz+epxQCpgRjXhAw6CSmGXAcIQQOtcFwek2CcXgaHUE/oDCcgXfjQG4NVwdlqfQIfzuO
# data dLsd7/QXoACFldaDghYSd48eXfmFlb3jBlS9b1hbZR7xedWMLyTVLy+JrC6WP1ANZdV9a16tPjt/
# data b/XZd45Xd37yY/UfzzdVf9kiHKOtfscc/HLgVwC/AvgVwK8EfiXwK6FMCfxK4FcCvxL4lcCvBH4V
# data 8KsC4gaozp+LVBUdnKDK+GKqSjv4IdXVyoWqB19ZqtLVrlKBTFVmzHpVpWwDzN521VrZbtXx6EOq
# data 3tnvq2zHj6mgPVXhobOqodN+Uq1qvaQK/qhBtfHVZlXZqk7Vj0qqBl3UTyb2UE+0+ajT3vBXn5vb
# data V53uFaxurQ1T6zcNUb+0JFI99/4Y9YaYsWrVgInqqN4q9ZRek9W5faer1w9JUEMf1HMefVh9alWi
# data una/Xv3YpUXqB4Nz1LuS89UT9hWooX/qnL2r1PpHnlF/57VG/f7JtWpJ0YvqdycVq6s616uh7+rK
# data F8rUbzxQoT4Rtlndu3mr+rXPdqjv3f6m2vrEW2oYF/UH4/er3+5/SL1TeEf9euO76lU/v69+7MuP
# data 1AOrqtQwZurEfSfVn7z1qVrY9YXa762v1XV7z6jXHP5W/fuH59Qwnuqvvv9FPfPaRfXKjkvqB3pe
# data VZ+JqFc3TDGqt6eZ1DDW6q/fblFP+MaqHtXRoX7oFaR5aBinKT9ONL0e5TUwD5qPSyWay1FSTdzX
# data Hprvs3poNnp5aYoPemuOzPHVwBxpCjf30gyK6625eT1Ac+XVQA1SBGkm1N+j2fB6fw3Mn6b9+k9f
# data fLh347onMh6ZPmF4kGzV9ura4UHT17k74GPbL8anHtu0KXPi21922cs6/bxJmy5Pke9b+MGkIdND
# data 5JApBpZmeayM1WF1Gceupx+Wn3tPJ/85ME9e9P7jcuUPT8k7Plkp17eulL/YuVJue4fIf3jWNInL
# data 2zrJMHncpHsOVE989vPBE3tuS5sw8vHc8Wz/Znsj28/Zvs72SrbPs/2e7Z1s/2f7N9sz2X7O9nW2
# data h7J9nu33bE9l+79dnz8HJpvJZLL+ardmsplMJksrDVU+MxjJX9yM5Cr/+YoXUrF8+TFevv8QUTzc
# data ROTyUB9539aP5Gk33OT3vDZQPvrAq/KxZT3khTVT5OOty+XjxveST6l5Tr75/APyrEf6ywet+Elu
# data LJ8kn1g1XL5xwg4FW9MInYb1Z4E1PBPsdL4aFX6iRlW4BjWy3+NZNWjrq3Eobe8J1PhLHBr7PgSP
# data yWhXn1No+frJdv4q4JfBGp8K/I8B/9tqpPCpgadt4G/SoPi1cejouydQlTEOKd6IQ51kMjoXfAqN
# data 6uLfBfwBwK8BfnhARKXAP6AG5QD/1usa1PhkHLp67AS60B6H1rwUh15r1SLb4FPoeImDvwz4w4B/
# data EvAmQzCA/tE1aCbwV/2mQcULgf/LE+gA1SKUATrUa1GvEacKw7r41yjt7+EaA7wpEOKAX1WDDuA4
# data lPgvDcpJAP3PnYDnaC3KGROHuJ+1qE/sKTS/2MFfCPwa4I9y8PeBMKcGFcP4FX6pQVXjYcx+O4G+
# data 8NSK7wW79JUWCRNPFSa/zP4uW4VQIvDPAf4hDv1/UaEqPYwf1L1QCe0PgvFvOIGO+GqR4jkNul6l
# data Rf9SnypUvuTgn8lueQP+AcCbCKEY+JfVoGCYu6oDMH8+cSiqBcavF/R/nQqFHNaiF6eeKmxa5+CP
# data Av4ngD8QeB+F4A0+9JkapDBrENoKMkCOBp1E8wK0qHBFDVr7hhb1SziFnnrBwR8M/GuA3w94H1SL
# data f0oJfqkGXfhDgxJf1KDCsxq0l55EQYHQf3oCDS/TorUPnkLnnwd+BfB7A/964PdQ223wajVSvF6D
# data qq4Bby6EtzXoC8lJNKEv9P/+E8jzBS367NFThb3XOPgR8G8Gfgq88WwOjqHErdB/mPtCLYzhGg0q
# data k51ER4F/14snUMYTWvRz8ik09Fk2f1XsziaEdgO/Ffo9EfjfPIYK3wL9fwQf1htkTNMgmfdJtBH4
# data T79zAs1M1qKP008V+j/txP9P4K8D/mjg/wb4D8H4fQPj9ynYskSDgv1Ookbof/H5E+j0VC1Kz4b+
# data F7Ebc4G/CviPHRPnHYUCv+0YUnwA/F8A/71sPtWophfo3wfsjz+J2kdq0U+GU0i6cvL/9MnAh9jR
# data 24GYux0R/nvEnQN4X57j/yTHgf8VfwgO7pbRxePD3Y7edyC6A5kM0nnMts1WYvtP9YghI0koF8r5
# data YTtGc1Ec4UK4AdgXpMNAdF60RfN+fAgfzA+gA6gvIAfY1c6dOne368AYkDcSj8ShkEk7k22htl87
# data fPnqDh/qQ/9dXYtsS2yzqYbOogNpAkkgvQBnUjXlCU9G0Rg6F8/BcXg0VpEwouSUXE9ApqyC9ZFE
# data kWgumvMDtPdvgNg/2jnb5mer7ejq25/m4E4d75iDVbbRVGdjGs3s1klNR1Ee9FERFZnLxXFzQK/Z
# data WINBK8J0UhAqahRN/EArQkKwHZk+pHOHLcmmtEWLoz7Adue4/+U8O7DaNpuMJgdtGjKLDAR97GMy
# data E/fienFqwFGAPFEQFRfGxYBAJe4pzk4UCOE7azpCO461b2svaf9P5gfbTB0XOwz8ZF7PP8Dn8WP4
# data FL62I5bPpbl0MKCWz+HdqBsdBDiHn80n0kQ6mtfwS4gdl+GleCHOxw/iVDwXtO5NepNkmkSVHQm0
# data F43u0BEd8QcUAGfCCM/CA7Eaj8IX22vbYWQdoxpFVDgMx2AFju6ea7st8503O3Z0zO4gHdXth9p9
# data xXEN/rs1fMdcL+OX8gv5B/lUnvUR28Re0jw6BjAFcA4fB70azecSOw52oJZqaQ5gPvSqN9ebW0Lc
# data SDKJhV4c7NDgWVjXkUAGcYO4JJJIdJyOGwjz5c/5c2BJYNk+HcyeR0GPWB9F2+FGcmzNRsN6FVcr
# data 2A7tzIO1dbZjfUdeR3THgA7fDvuq7bId1k9E0V/aT5FtIc2nD9JUaqCT6QNUT/QkD3AMnUtZX9jc
# data DCYpRAvz1JtE25j+OdgNzyFxREMudiRxSRzrQ6JDdx30jlmiaIWi7XXZHbO8MI6tzxiH7VHmc0AJ
# data ofNEy+jmUeYdTUlNyqboJtEGAf/b9tdxqU3dRtoOWVdb1VZsvdF6pvVQa0nrqtakVlXrgFbfVpPl
# data V8sxy3bLPUKRZYlFZ0mwHBeOCcOFdwSlpVoIEqItMmGAxcdyWBgvYMshwdQyVbjYMkWobRnGD+MP
# data AvYFPCB4COnCTmGHME54VXhI2M5v54cCNrXHtOe2d1Ib7aBG2k4baButpNfpl1TZ/hX5ivwMmNB+
# data nvsF/4L/wF9jK96MTW315GPSSraQfeRH8hHZj3/CFvoy/YLq2q7ShLaVZCV5G/AH+jn9kGbTZtJM
# data 6vA13IKv4JeImfyLbCILyFPkM/IBaSIzSLVVTm5yN7lz5EWyF2fhG9wIrsTayF3Gn+KN5HfyPvc+
# data 9z15klziLnHrSCb5jfuNqwB8j+wmJtwfewHu4R7j7uc+4b7jJnGROBL/yl3gLuJ+2JP7lnuUO8U9
# data wX3DHeVe4O7j3uI2cCe5DHwWT+Te5c7gMzgC1+LHAU9wj3Dl3D+4CXgCLuBWcEfwEXwa98C78Fpc
# data g6fjf+LF+GFchp/HVXgafhMvwq/jNfgNPB+/hp/Dy/Ey8ATb+EC+ulnKH2y+l9/WXNK8nh/CFzWv
# data 5sfyS5p1zQnNJbSE9gEs5t35p/l4fjCvbF5FV9FwwCLArfhZnIZfwaX4GTwP7NfuWQx4MtbjB/AY
# data nIK1OI/P5ZfQJbQ34Fzmn/hkPpZnKzmJHwSrOYDYsZAWUgmgDtAfkPkuAfBg0918v4qGgf9Xgr8f
# data DX7/Np8v7kG377FCp77t29ZvLKMsR1piWn5rLm2e3ezbfMNcaz5m3maGNQynhNv8FFsTgF0+n+v4
# data tf1Y+/b2ovYl7br2hHZle3T7gHafdtxuarvYdqbtQyFbONi2rW2BcEV4SvhM2Ct8IJS0NQkzhJuC
# data XHhRyBJuCCOEojaT0F/4VNgo/C68L+wRHhO+F54ULgn3C58I64TfhO+ETGGS8J5QIfwq7BYihYtC
# data P2FJ27fCo0InZ+P+4Do4Izbi81w79zXXwP3CtXGVuBJf577ifgZL34/r8cdg21/iVrwF78M/4o+w
# data Bb+MvwBb3gzWvBL/gN/Gn+NmwDqukbuKX8Jm/C+8CZ/Dl8EmL2BPrLMmWO/jldZo6wDrRD6C97HW
# data 8u/yj/P38Nj6CL+LX8vX8NP5f/KLeVPrcX4C/w++gF/EX2wdTofTY/w7/Cn8BP4GH8Uv4LfwBnwS
# data M7s9A1Z5AuyyHOxQhg/gh/lqvox/ng/ij/DT+Df5w/zr/Hg6nq7g1/CH+Df4YXQYnc/8AO1LPfjX
# data +HR+Jz+Vf45fzu/gx9Fx9FX6EN1Oh9JtNJAmWJ6lafQVOoWW0nup0vIMnQc2KQXbLsbr6VK6kA6h
# data fUgfUkLd6dM0XvS/q+lY0QevIqtIOGARILO/yaL96cEz54m7DdtdmC+eC97Y1Jws+uJYwrxxEhkE
# data ++S25tkkEQuiLx4NHnoWN4sbCJjAMW/ci5sJO4v9PGA/CfQEX6zkFFyXP47GbHdhZ4Kn25tbasxN
# data TXngkQf8+z5ZPBPUdljhzHeww8K38Cv5Zj6b7yR2NPML+CbaRGcAygG9AG/yOztGEDvawFN24PO4
# data HfxlG9jTftF+XsYhHTfajbS2vZ7+RKvb68BfHoRzy15a0v47/RE86XUOdzTgBvwV/hnsazPex20C
# data v/sx2N9HoqVdwZ/hjfh7fIM2UhMxkf6AfDttm2M925rXGtr6G+wSeZYYyzV6jX7Of8hf5V/i/8U/
# data xX/An+Nf5C/zWTSLfgr4Pr+Hf4x/kr9EL9H7+U/4dXQd/Q3wO8BM/j2+yNqP3keXWN+lOuskMolc
# data oJ70W/ooPUWfoN/Qo7QC7wZ73AAeswd+i56kGfQsPUEfoafJabKLrqXltIYupv+gx8lxUtJaTWSk
# data qDWSi+R+JRfJO6L/fB1PJGdIBLmHHCbRrbVcLbcCPOl08k8ygRSQY9wxbjh5mASRKnKETCNvkkVk
# data PDeeK7Ic4oZxBznmcftyfbkDxIO8RtLJTjKVPEeWk3HcOG4HeZVs57ZzJnOgcNEMu6B5qcD2uW2A
# data WwWpUCrcKzwjzBPW88wzD+EXCsVCCV/C9wF0F54W4oUHhdXCWCFVWCWE8+G8QZgsFPFFfACgBLBQ
# data 0At54jlxDP+AkCLkgi8eDKgV5go54IuZX2b4kOjHl4Enz8e9qdIcbR5gHiT6YR/zaIrNzAMz35sA
# data ftgNJ+NY8cybhJn9s3P3nT65JztHUUpHih45tPu5QDyLO/ll0nncttqmsoXYiK2TdtJv2/Vtc61h
# data ra9YelryRE+9vjmvObo5pJl5aNzcvTaYbwa0kT9IBzlP2snXpI1Ukv3cfs7K9npuC/cyoIW0kJXc
# data Sq4ZMBvQzC3gmrgZsHvLObZv9wc0ES9S3VEKp1a/jkZ8qMMo+lbwqnCWYCeHn8iXpM5xdviCXCOb
# data yQ9wWvicfEiukpfE08EV8XRQ21bddqgtiy9p28j/LtpsUduTvGix/JK23/jv+Ex+EthrBb+bj+Qv
# data 8v34b/lH+VP8E/w3/FH+BX4v/gA88Yv4AufJnQafyc4T78P6uYR/xffxb/Eb+JN8Bn+Wn8ifAc/c
# data 5ZdP8Ha/XN7tmXXWLs98jB8OPpn52x7ge7t8bkLrYV7Zuo2fRqfRN8F7v86v4KNb3UUfvAbwNh/M
# data /C9Np1MBme/2wMy7FuNtluV0h5MvDqTMDy/r9sQ74YTBfHGXD2aniNv97yrxBMFOwgG0pIV53SW0
# data qGUMGUPy2LMM+N5CLMHM57ITMfPB7Dx8y/v6g09mp1+N6IPtT2LbmsVnMDKKzMQ8tntd+zPqX53p
# data mQ3+b/t90JzlnSuxI00d+jB68v1zxTzikNVVngLhqUDbZ1rNDPR4iGFFjj5kXEiKPilkeEh2nj2Z
# data rssCKkuXyYqSc7Pz8iIM2dkZyWm69KyIJF2eHkqX6nPZby6gwpgxQOpyk9PSDfpkQ34uY9JlpsSO
# data CnkSucAFLnCBC1zgAhe4wAUucIELXOACF7jABS5wgQtc4AIXuMAFLnCBC1zgAhe4wAUucIELXOAC
# data F7jABS5wgQtc4AIXuMAFLnCBC1zgAhe4wAUucIELXOACF7jABS5wgQtc4AIXuMAFLnCBC1zgAhf8
# data L4clYQhFQ8hch9AyCEUQCtbZ73dM4O2xzhHnOOICR7wWYvbisum97HdNpj2LUB8mtAOjvsh+F2Qg
# data i4EOctBmW2f2EWAGVmRwt99d2YTtd04OFOx3XrL7JXs59GN3S0bZsHi/5Dxiv+PSB0JvxudjT8t8
# data 7HdbXoXgB0ECoZ8jbuvszAbxEhvE60BwJ8RMZiPEG7wQskIc8G+MV0AH7k7P6+UK/7+EO2FF4K00
# data BevqvAOUaxAaCusgCsI3zyF0L8RKCPEQTGsRmg+xHsIiR7kzMH52IyrYXucaKH8ZwmvrbpXZy2+H
# data TVA+Wa0eFxyuEW9HDY4eGTkqMipi9BBHCilHsqWo1yWlI8xucOXHRCiRIHVTSrA7J6W+1A/3xL1w
# data bxKA++BALgiHYBSZl5ZnyDXoklBkVrZBH7kwKz8yKT89IyUiPQVFpmcZ9Lk5SMxN0+WlociUFVl5
# data KzLtsSHXXuK4hvU2YgGU5eozWD17IifDwOSlw6dBvxw+2UtToSg7RWfQoUjlrPsi9cvTU5ajSH3a
# data gtRcXabeoZFSNSXCoFvooHJ0yYt1C/V2UQt0ubm6FXZRXWkmTmwwN1vUUpeZngyaZRvsRSgyKS8P
# data RSZnZ2bqswz2dnUGQ256Ur5Bn/fv+EXmh9irApnfMWB7CEPONmMH5mewo14Ztoc+TvW6vAW7u7cZ
# data fA2rx/wfCwonOdQRohxtcw6/yEKhm91fEnTr/t2x6Na9u8yPssD8553tKuw2J7bL/B0LjU7tco5w
# data HwSbox7zkywUotvbZfAIst8TzDn8LgtX7+gH87t6Rz2Vw0+zwPw3dfjurnpZDl0Fxz7Cguwu45zu
# data VK9rTQfxt9djweBUb3mgPTQ6vWJW4ogLnOqxfYsFyV3aLXSa35xn7eFI2J/rrbHXy1kFcdgee2Dy
# data ZHfUK3WSN3yPPdC7tLvJyf6i9thD8F3q7XGqN3OPPRjuUu89ZL8Xmjj2Z9Tx53ZZOAHBq2vOoR79
# data i3q1jn6wehKoJ+mw2+Wd7f7iGGPi2DsDoF6AY/93tpcrTvLYfh9lQ+g0/nO7153q2XuN0Tr05/m9
# data 4UizesVQbx3Uu66U/Klei0NelINm9frdsX6xIwGycrryd0NGzF3W+S3d7PAz5HjjP9dzgQtc4AIX
# data uMAFLnCBC1zgAhe4wAX/7+D/ABouB54AAAUA
# LX06-MUSIC-PAYLOAD-END
