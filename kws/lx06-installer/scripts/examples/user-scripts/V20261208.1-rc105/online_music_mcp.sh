#!/bin/sh
# LX06-SCRIPT-VERSION: V20261208-rc104
# LX06-MUSIC-MCP: 1
# LX06-MUSIC-MCP-ASYNC: 1
# LX06-MUSIC-MCP-FINAL: 1
# LX06-MUSIC-MCP-LOCAL-VOICE: 1
# LX06-MUSIC-MCP-SKIP-TITLE: 1
# LX06-MUSIC-MCP-CHANNEL: 1
# LX06-OFFICIAL-MUSIC: 1
# LX06-OFFICIAL-MUSIC-READY: bilibili
# LX06-MCP-XIAOAI-REPLY: silent
# LX06-RUN: root
# LX06-RESIDENT: on
# WEBD-UNINSTALL-TIMEOUT: 12

# LX06-EXTENSION-BEGIN
# {"version":1,"title":"哔哩哔哩音乐","description":"仅使用哔哩哔哩音源，使用哔哩哔哩 App 扫码登录。支持数字多写法并行搜索、本地 TSV 曲目 ID 缓存与自动续播。小爱和小智共用同一份 MCP 通道词。","load":"load","fields":[{"name":"mcp_channel_words","label":"MCP 通道词 / 小爱通道词","type":"textarea","maxBytes":1536,"default":"播放音乐,随机播放,随便播放,随便听听,随便听,随机听歌,随便放首歌,随便放歌,抖音热曲,播放抖音热曲,抖音热歌,抖音热门歌曲,^(播放一首|播放|我要听|我想听|放首|来一首|来首|听) *(?<歌手>.+)的(专辑)?(?<专辑>.+)(专辑)?(里面|当中|里|中)的(?<歌名>.+)$,^(播放|我要听|我想听|放首|来首|听) *《(?<专辑>.+)》专辑$,^(播放(歌曲|一首)?|随便(播放|放)点|我(要|想)听|(放|来)(一)?首|来点|开点|听) *(?<歌名>.*(睡眠|助眠|嗨歌|主题曲|插曲|热歌|榜单|排行).*)$,^(播放(歌曲|一首)?|随便(播放|放)点|我(要|想)听|(放|来)(一)?首|来点|开点|听) *(?<歌手>.+)的专辑(?<专辑>.+)$,^(播放(歌曲|一首)?|随便(播放|放)点|我(要|想)听|(放|来)(一)?首|来点|开点|听) *(?<歌手>.+)的(?<专辑>.+)专辑$,^(播放(歌曲|一首)?|随便(播放|放)点|我(要|想)听|(放|来)(一)?首|来点|开点|听) *专辑(?<专辑>.+)$,^(播放|我要听|我想听|放一首|放首|来一首|来首|听) *(?<专辑>.+)专辑$,^(播放(歌曲|一首)?|随便(播放|放)点|我(要|想)听|(放|来)(一)?首|来点|开点|听) *(?<歌手>.+)的(歌|歌曲|热门歌曲|代表作)$,^(播放(歌曲|一首)?|随便(播放|放)点|我(要|想)听|(放|来)(一)?首|来点|开点|听) *(?<歌手>.+)的(?<歌名>.+)$,^(播放(歌曲|一首)?|随便(播放|放)点|我(要|想)听|(放|来)(一)?首|来点|开点|听) *(?<歌名>.+)$"},{"name":"preflight_seconds","label":"音源预检时长（秒）","type":"number","format":"integer","min":1,"max":5,"default":"2","env":"LX06_MUSIC_PREFLIGHT_SECONDS"},{"name":"official_music","label":"小爱点歌（打开小爱也会用该插件）","type":"checkbox","widget":"switch","default":"true"},{"name":"next_words","label":"下一首歌切换词","type":"text","maxBytes":256,"default":"^((播放)?下一首(歌)?|切到下一首|换一首|换首歌|切歌)$"},{"name":"end_dialog_next","label":"命令后结束小智对话","type":"checkbox","widget":"switch","default":"true"},{"name":"previous_words","label":"上一首歌切换词","type":"text","maxBytes":256,"default":"^((播放)?上一首(歌)?|切到上一首)$"},{"name":"end_dialog_previous","label":"命令后结束小智对话","type":"checkbox","widget":"switch","default":"true"},{"name":"stop_words","label":"结束播放音乐词","type":"text","maxBytes":256,"default":"^((停止|结束)播放(音乐)?|停止音乐|闭嘴|音乐停止|关掉音乐|退出音乐播放|(不要|别)放(音乐)?了)$"},{"name":"end_dialog_stop","label":"命令后结束小智对话","type":"checkbox","widget":"switch","default":"true"},{"name":"single_words","label":"单曲循环词","type":"text","maxBytes":256,"default":"^(开启|打开|这首歌)?单曲循环$"},{"name":"end_dialog_single","label":"命令后结束小智对话","type":"checkbox","widget":"switch","default":"true"},{"name":"cancel_single_words","label":"结束单曲循环词","type":"text","maxBytes":256,"default":"^(取消|关闭|退出|不要)单曲循环$"},{"name":"end_dialog_cancel_single","label":"命令后结束小智对话","type":"checkbox","widget":"switch","default":"true"}],"actions":[{"id":"load","label":"读取配置","fields":[]},{"id":"save","label":"保存","fields":["mcp_channel_words","preflight_seconds","official_music","next_words","end_dialog_next","previous_words","end_dialog_previous","stop_words","end_dialog_stop","single_words","end_dialog_single","cancel_single_words","end_dialog_cancel_single"]},{"id":"bilibili-login","label":"哔哩哔哩 App 扫码登录","fields":[]}]}
# LX06-EXTENSION-END

# 两个入口使用音箱本地保存的同一个哔哩哔哩账号、TSV 缓存和歌单。

set -e
music_entry=mcp
service_name=lx06-online-music
state_dir=/tmp/lx06-online-music
newline='
'
tab=$(printf '\t')
# Reserve working RAM for the stock audio pipeline and concurrent dialogue.
public_audio_reserve_kb=14336
music_log() {
    printf '%s\n' "$*" >&2
    if [ "${music_bg_log:-0}" = 1 ] && [ -w /tmp/lx06-keeper-logs/online_music_mcp.sh.log ]; then
        printf '%s\n' "$*" >>/tmp/lx06-keeper-logs/online_music_mcp.sh.log 2>/dev/null || :
    fi
}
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
error() { printf '{"code":1,"message":"%s"}\n' "$1"; exit 0; }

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
            music_album=$album
            if [ -n "$title" ] && [ -n "$artist" ]; then
                scope=song; selection="${artist}的$title"; music_title=$title
            elif [ -n "$title" ]; then
                if [ -z "$album" ]; then music_scope "$title"; return "$?"; fi
                scope=search; selection=$title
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
    case "$selection" in
        ''|歌|歌曲|音乐|免费音乐|听歌|听音乐|播放音乐|放首歌|放首音乐|来首音乐|点首歌|随机放歌|随机播放歌曲|随机歌曲|随机听歌|随便播放|随便听听|随便听|随便放首歌|随便放歌)
            scope=random; request_text='随机播放歌曲';;
        抖音热曲|抖音热门歌曲|抖音热门音乐)
            selection=抖音热歌; scope=chart; request_text='播放抖音热歌';;
        *专辑*)
            scope=album; request_text="播放$selection";;
        *热歌*|*榜单*|*排行*)
            scope=chart; request_text="播放$selection";;
        *睡眠*|*助眠*)
            scope=theme; request_text='播放助眠轻音乐';;
        *嗨歌*|*主题曲*|*插曲*)
            scope=theme; request_text="播放$selection";;
        *的歌|*的歌曲|*的热门歌曲|*的代表作)
            scope=artist; artist=${selection%%的*}; request_text="播放${artist}的歌";;
        *的?*)
            scope=song; artist=${selection%%的*}; request_text="播放$selection";;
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
bundled_music_sha=78d6aad554fbc987afdb9c5d4deff2baa8f9a00089e0787e0210b503b97729ff
bili_track_cache_dir=/data/lx06/online-music
bili_track_cache=/data/lx06/online-music/bili-track-ids-v1.tsv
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
    for item in bilibili-catalog login.sh qr-png; do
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
        rm -f "$1/payload.gz" "$1/bilibili-catalog" "$1/login.sh" "$1/qr-png" "$1/bili-track-ids.tsv" && rmdir "$1"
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
        if [ -n "$seed" ] && [ -s "$seed" ] && [ ! -L "$seed" ]; then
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
    [ -f "$bili_track_cache" ] && [ ! -L "$bili_track_cache" ] && [ -w "$bili_track_cache" ]
)

prepare_music_bundle() (
    [ -n "$bundled_music_sha" ] || { ensure_bili_track_cache '' || :; return 0; }
    [ -n "$bundle_cache" ] || return 1
    dir="$bundle_cache/$bundled_music_sha"
    if bundled_music_release >/dev/null; then
        ensure_bili_track_cache "$dir/bili-track-ids.tsv" || return 1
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
    for item in bilibili-catalog login.sh qr-png; do
        [ -f "$stage/$item" ] && [ ! -L "$stage/$item" ] && [ -O "$stage/$item" ] &&
            chmod 700 "$stage/$item" && mv -f "$stage/$item" "$dir/$item" || return 1
    done
    if [ -f "$stage/bili-track-ids.tsv" ] && [ ! -L "$stage/bili-track-ids.tsv" ] && [ -O "$stage/bili-track-ids.tsv" ]; then
        chmod 600 "$stage/bili-track-ids.tsv" && mv -f "$stage/bili-track-ids.tsv" "$dir/bili-track-ids.tsv" || return 1
    fi
    ensure_bili_track_cache "$dir/bili-track-ids.tsv" || return 1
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
    [ ! -e "$bundle_cache" ] && [ ! -L "$bundle_cache" ] && return 0
    lock_music_bundle || return 1
    for version in "$bundle_cache"/*; do
        [ "$version" != "$bundle_cache/lock" ] || continue
        digest=${version##*/}
        [ "${#digest}" -eq 64 ] || return 1
        case "$digest" in *[!a-f0-9]*) return 1;; esac
        [ -d "$version" ] && [ ! -L "$version" ] && [ -O "$version" ] &&
            clear_music_bundle_stage "$version/stage" &&
            rm -f "$version/bilibili-catalog" "$version/login.sh" "$version/qr-png" "$version/bili-track-ids.tsv" &&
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
    local path="$1" cookie curl_pid= rc=0 parser_mode= requested= singer=
    shift
    case "$path" in x/web-interface/wbi/search/type|x/player/pagelist|x/player/playurl) ;; *) exit 1;; esac
    if [ "$path" = x/web-interface/wbi/search/type ] && [ "${1:-}" = --parse-catalog ]; then
        parser_mode="$2" requested="$3" singer="$4"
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
        bili_parser "$parser_mode" "$requested" "$singer" <&6 || {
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
    awk -F '\t' 'NF >= 6 && ($2 + 0) >= 100000 && ($2 + 0) <= 480000 { print $1 "\t" $2 "\t" $3 "\t" $4 "\t" $5 "\t" $6 "\t\t500000\t1" }'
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
    local singer="${1:-}" exclude_url="${2:-}" seed
    [ -s "$bili_track_cache" ] && [ -n "$singer" ] && [ "$singer" != - ] || return 1
    seed=$(music_random_seed) || seed=29
    LX06_CACHE_ART="$singer" LX06_CACHE_EX="$exclude_url" awk -F '\t' -v seed="$seed" '
        NF == 7 && $3 == "studio" && $4 == "bili" && $1 == ENVIRON["LX06_CACHE_ART"] &&
        $5 ~ /^BV[A-Za-z0-9]{10}(:[0-9]+)?$/ && ($6 + 0) >= 100000 && ($6 + 0) <= 480000 {
            bv = $5; sub(/:.*/, "", bv)
            url = "bilibili:" bv
            if (url == ENVIRON["LX06_CACHE_EX"]) next
            rows[++n] = url "\t" $6 "\t哔哩哔哩\t" $2 "\t" $1 "\tfull\t\t500000\t1"
        }
        END {
            if (n < 1) exit 1
            st = seed + 1
            for (i = n; i > 1; i--) {
                st = (st * 1103515245 + 12345) % 2147483648
                j = (st % i) + 1
                tmp = rows[i]; rows[i] = rows[j]; rows[j] = tmp
            }
            lim = (n < 16 ? n : 16)
            for (i = 1; i <= lim; i++) print rows[i]
        }
    ' "$bili_track_cache"
)

bili_cache_random_rows() (
    [ -s "$bili_track_cache" ] || return 1
    local seed recent_urls= index cur_row
    seed=$(music_random_seed) || seed=17
    if [ -f "$state_dir/last-mixed-pick" ] && [ ! -L "$state_dir/last-mixed-pick" ]; then
        recent_urls=$(head -n 8 "$state_dir/last-mixed-pick" | cut -f1 | tr '\n' ' ')
    fi
    if { read -r _ _ index _ <"$state_dir/current"; } 2>/dev/null; then
        case "$index" in [1-9]|[1-9][0-9]|100)
            cur_row=$(sed -n "${index}p" "$state_dir/public-queue" 2>/dev/null) || cur_row=
            [ -z "$cur_row" ] || recent_urls="$recent_urls $(printf '%s\n' "$cur_row" | cut -f1)"
        ;; esac
    fi
    LX06_RECENT_URLS=" $recent_urls " awk -F '\t' -v seed="$seed" '
        NF == 7 && $3 == "studio" && $4 == "bili" && $5 ~ /^BV[A-Za-z0-9]{10}(:[0-9]+)?$/ && ($6 + 0) >= 100000 {
            bv = $5; sub(/:.*/, "", bv)
            cid = ""; if (index($5, ":") > 0) { cid = $5; sub(/^[^:]*:/, "", cid) }
            url = "bilibili:" bv
            row = url "\t" $6 "\t哔哩哔哩\t" $2 "\t" ($1 != "" ? $1 : "-") "\tfull\t" cid
            if (index(ENVIRON["LX06_RECENT_URLS"], " " url " ") > 0) {
                dep[++dn] = row
            } else {
                rows[++n] = row
            }
        }
        END {
            if (n + dn < 1) exit 1
            st = seed + 1
            for (i = n; i > 1; i--) {
                st = (st * 1103515245 + 12345) % 2147483648
                j = (st % i) + 1
                tmp = rows[i]; rows[i] = rows[j]; rows[j] = tmp
            }
            out = 0
            for (i = 1; i <= n && out < 16; i++) { print rows[i]; out++ }
            for (i = 1; i <= dn && out < 16; i++) { print dep[i]; out++ }
        }
    ' "$bili_track_cache"
)

bili_cache_save() (
    local row="$1" cid="${2:-}" url duration source title credit quality bv saved_bv saved_cid tmp existing=0
    IFS="$tab" read -r url duration source title credit quality _ <<EOF
$row
EOF
    [ "$quality" = full ] && [ "$source" = 哔哩哔哩 ] || return 0
    bv=${url#bilibili:}
    bili_id "$bv" || return 0
    [ -n "$title" ] || return 0
    [ -n "$credit" ] || credit=-
    case "$title:$credit" in *"$tab"*|*"$newline"*) return 0;; esac
    case "$duration" in ''|*[!0-9]*|???????*) return 0;; esac
    [ "$duration" -ge 55000 ] && [ "$duration" -le 900000 ] || return 0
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
       TRACK_ART="$credit" TRACK_TIT="$title" TRACK_BV="$bv" TRACK_EID="$entry_id" awk -F '\t' '
           NF==7 && $1==ENVIRON["TRACK_ART"] && $2==ENVIRON["TRACK_TIT"] && $4=="bili" &&
           ($5==ENVIRON["TRACK_EID"] || (ENVIRON["TRACK_EID"]==ENVIRON["TRACK_BV"] && index($5, ENVIRON["TRACK_BV"])==1)) { found=1; exit }
           END { exit !found }
       ' "$bili_track_cache"; then
        return 0
    fi
    tmp=$(mktemp "$bili_track_cache_dir/.bili-cache.XXXXXX") || return 0
    trap 'rm -f "$tmp"' EXIT
    if [ -r "$bili_track_cache" ]; then
        TRACK_ART="$credit" TRACK_TIT="$title" TRACK_BV="$bv" awk -F '\t' '
            NF==7 && $1==ENVIRON["TRACK_ART"] && $2==ENVIRON["TRACK_TIT"] && $4=="bili" && index($5, ENVIRON["TRACK_BV"])==1 { next }
            { print }
        ' "$bili_track_cache" >"$tmp" || return 0
    fi
    printf '%s\t%s\tstudio\tbili\t%s\t%s\t1\n' "$credit" "$title" "$entry_id" "$duration" >>"$tmp" || return 0
    if [ "$(wc -c <"$tmp")" -le 2097152 ]; then
        mv -f "$tmp" "$bili_track_cache" || return 0
        trap - EXIT
        music_log "已入库 歌手=$credit 歌名=$title ID=$entry_id"
    fi
)

bili_number_variants() {
    bili_parser --number-variants "$1" 2>/dev/null || printf '%s\n' "$1"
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
        query="$title${music_album:+ $music_album}";;
      artist) query="$singer 官方MV";;
      album)
        if [ -n "$singer" ]; then
            query="$selection"
        else
            case "$selection" in
                专辑?*) mode=theme; title=${selection#专辑}; query="$title 专辑 原版";;
                *的专辑?*) singer=${selection%%的*}; query="$selection";;
                *) return 0;;
            esac
        fi;;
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
        if [ "$mode" = song ] && [ -n "${music_album:-}" ]; then first_query="$query $music_album"; fi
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
    if [ "$mode" = search ]; then
        rows=$(bili_search search "$query" "$title" "$singer") || return "$?"
        if [ -n "$rows" ]; then printf '%s\n' "$rows"; return 0; fi
        if [ "$spoken_title" != "$title" ]; then
            bili_search search "$spoken_title${music_album:+ $music_album}" "$title" "$singer"
            return "$?"
        fi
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
        bili_search song "$singer $spoken_title${music_album:+ $music_album}" "$title" "$singer"
        return "$?"
    fi
    # Constrain verified recognition aliases to the original artist so a
    # similar title from another singer cannot replace the requested song.
    case "$singer:$title" in
        周杰伦:风|周杰伦:風|周杰倫:风|周杰倫:風) alternate=枫;;
        孙燕姿:意见|孫燕姿:意見|孫燕姿:意见|孙燕姿:意見) alternate=遇见;;
        张学友:一路上牛你|張學友:一路上牛你) alternate=一路上有你;;
        *) return 0;;
    esac
    music_trace catalog-speech-correction
    bili_search song "$singer $alternate" "$alternate" "$singer"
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
        recent=$(head -n 5 "$state_dir/last-mixed-pick")
    fi
    [ -z "$recent" ] || protect=1
    if { read -r _ _ index _ <"$state_dir/current"; } 2>/dev/null; then
        case "$index" in [1-9]|[1-9][0-9]|100) current=$(sed -n "${index}p" "$state_dir/public-queue" 2>/dev/null) || current=;; esac
    fi
    if [ -n "$current" ]; then
        recent=$current${recent:+$newline$recent}
        protect=$((protect+1))
    fi
    for step in 0 1 2 3; do
        public_network_allowed || return 5
        bucket=$(((seed + step) % 4))
        page=1
        case "$scope:$selection:$bucket" in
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
    if [ "$count" -ge 2 ]; then
        printf '%s\n' "$mixed"
        return 0
    fi
    local fallback
    if fallback=$(bili_cache_random_rows); then
        printf '%s\n' "$fallback" | bili_sanitize_queue_rows
        return 0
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
    local message saved values
    if bili_account_ready; then
        message='哔哩哔哩已保存登录。'
    else
        message='哔哩哔哩未登录。请用哔哩哔哩 App 扫码。'
    fi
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
    rm -f "$dir/status" "$dir/status.new" "$dir/origin" "$dir/service" "$dir/duration" "$dir/probe-window" "$dir/activate" "$dir/finish" \
        "$dir/audible" "$dir/audible.new" "$dir/lane-stream" "$dir/lane-prefill" \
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
    probe_seconds=$(get "$saved" '@.values.preflight_seconds') || probe_seconds=2
    case "$probe_seconds" in [1-5]) ;; *) probe_seconds=2;; esac
    bili_id "$id" || return 1
    public_pcm_wait_memory || { memory_result=$?; [ "$memory_result" != 3 ] || music_trace pcm-low-memory; return "$memory_result"; }
    service="lx06-bili-pcm-${dir##*.}"
    deadline=$(uptime_seconds) || return 1
    addresses=$(public_fresh_source=1 bili_lookup_sources "$id" "$duration" "$((deadline+8))" "$hint_cid") || return "$?"
    while IFS= read -r address; do
        bili_cdn_url "$address" || continue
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
            printf 'url = "%s"\nreferer = "https://www.bilibili.com/video/%s/"\nuser-agent = "Mozilla/5.0"\n' "$address" "$id" >"$dir/origin" || return 1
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
    local slot= reply message='没找到这首歌的完整版。'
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
    if [ -n "${refill_skip:-}" ] && [ "${skip_action:-}" != replay ]; then public_announce_skip "$row"; fi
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
    local row="$1" slot="$2" reuse="${3:-}" url duration source digest file playback_url request download id attempt binary hint_cid=
    local budget_release="${deferred_released:-0}"
    [ ! -f "$state_dir/pending-slot" ] || return 2
    IFS="$tab" read -r url duration source _ _ _ digest <<EOF
$row
EOF
    case "$source:$url" in
        哔哩哔哩:bilibili:*) ;;
        *) return 1;;
    esac
    case "$digest" in ''|*[!0-9]*) ;; *) hint_cid=$digest;; esac
    if binary=$(public_pcm_binary); then
        public_start_pcm "$row" "$slot" "${url#bilibili:}" "$duration" "$binary" "$hint_cid"
        return "$?"
    fi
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

public_finish_started_track() {
    local first="$1" remaining="$2" slot="$3" first_clean first_cid tracks source title singer quality continuation='已安排续播。'
    IFS="$tab" read -r _ _ _ _ _ _ first_cid <<EOF
$first
EOF
    case "$first_cid" in ''|*[!0-9]*) first_cid=;; esac
    first_clean=$(bili_sanitize_queue_row "$first")
    bili_cache_save "$first_clean" "$first_cid" || :
    case "$scope" in
        random|chart)
            tracks=$(printf '%s\n' "$remaining" | bili_sanitize_queue_rows)
            [ -n "$tracks" ] || tracks=$first_clean;;
        *) tracks=$(public_cached_artist_queue "$first_clean") || tracks=$first_clean;;
    esac
    stop_refill
    public_commit_slot "$slot" 1 || return 4
    case "$scope" in
        random|chart)
            { printf '%s\n' "$first_clean"; head -n 5 "$state_dir/last-mixed-pick" 2>/dev/null || :; } >"$state_dir/last-mixed-pick.new" &&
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
    json_add_string quality "$quality"
    json_add_string message "已从 $source 播放《$title》的整曲。$continuation"
    json_dump
}

begin_public_playlist() {
    local tracks="$1" first first_clean previous slot result attempts=0 remaining next
    local attempt_limit=4
    case "${scope:-}" in
        song|search|random|chart) attempt_limit=6;;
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
            if printf '%s\n' "$scope" "${selection:-}" "${artist:-}" "${request_text:-}" >"$state_dir/pending-scope" &&
               printf '%s\n' "$first_clean" >"$state_dir/pending-queue"; then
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

# Search pages independently so a new foreground request can take priority.
# Only publish once: it is then safe to refer to tracks by index.
public_catalog_merge() {
    if [ -n "${queue_shuffle_seed:-}" ]; then
        bili_parser --merge-shuffle "$queue_shuffle_seed"
    else
        bili_parser --merge
    fi
}

public_build_queue() (
    local generation="$1" first="$2" scope="$3" selection="$4" artist="$5" request_text="$6"
    local input output page rows rc=0 empty=0 previous= more attempt queue_shuffle_seed= first_url cached_rows
    exec 9>&-
    printf '%s\n' "$$" >"$state_dir/build.pid" 2>/dev/null || :
    case "$scope" in
        song) scope=artist;;
        search)
            artist=$(printf '%s\n' "$first" | cut -f5)
            if [ -n "$artist" ] && [ "$artist" != - ]; then scope=artist; else scope=random; fi;;
        artist|album|random|chart|theme) ;;
        *) rm -f "$state_dir/build.pid"; return 0;;
    esac
    if [ "$scope" = artist ]; then queue_shuffle_seed=$(music_random_seed) || return 1; fi
    input=$(mktemp "$state_dir/catalog.XXXXXXXX") || { rm -f "$state_dir/build.pid"; return 1; }
    output="$input.out"
    trap 'rm -f "$input" "$output" "$state_dir/build.pid"' EXIT
    trap 'exit 0' TERM INT HUP
    printf '%s\n' "$first" >"$input" || return 1
    first_url=$(printf '%s\n' "$first" | cut -f1)
    if [ "$scope" = artist ]; then
        if cached_rows=$(bili_cache_artist_rows "$artist" "$first_url") && [ -n "$cached_rows" ]; then
            printf '%s\n' "$cached_rows" >>"$input" || return 1
        fi
    elif [ "$scope" = random ]; then
        if cached_rows=$(bili_cache_random_rows) && [ -n "$cached_rows" ]; then
            printf '%s\n' "$cached_rows" | bili_sanitize_page_rows >>"$input" || return 1
        fi
    fi
    for page in 1 2 3; do
        attempt=0
        while [ "$attempt" -lt 16 ]; do
            attempt=$((attempt + 1))
            public_playlist_owns "$generation" || return 0
            rc=0
            rows=$(public_background=1 public_catalog_job=1 public_network bili_catalog "$page") || rc=$?
            [ "$rc" = 5 ] || break
            sleep 0.4
        done
        [ "$rc" = 0 ] || break
        if [ -z "$rows" ] || [ "$rows" = "$previous" ]; then
            empty=$((empty + 1))
            [ "$empty" -lt 2 ] || break
        else
            empty=0 previous=$rows
            printf '%s\n' "$rows" >>"$input" || return 1
            if public_catalog_merge <"$input" >"$output"; then
                if [ "$(wc -l <"$output")" -ge 10 ] || { [ -s "$state_dir/skip" ] && [ "$(wc -l <"$output")" -gt 1 ]; }; then
                    break
                fi
            fi
        fi
    done
    [ "$rc" = 0 ] || music_trace catalog-search-failed
    public_catalog_merge <"$input" >"$output" || { music_trace catalog-merge-failed; return 1; }
    if [ "$scope" = artist ] && [ "$(wc -l <"$output")" -le 1 ]; then
        # Catalog pages can contain only alternate copies of the requested song.
        public_playlist_owns "$generation" && ! public_request_current || return 0
        more=$(public_background=1 public_catalog_job=1 public_network bili_search page-artist "$artist 原版 音乐" '' "$artist" 1) || more=
        if [ -n "$more" ]; then
            printf '%s\n' "$more" >>"$input" || return 1
            public_catalog_merge <"$input" >"$output" || { music_trace catalog-merge-failed; return 1; }
        fi
    fi
    if [ "$(wc -l <"$output")" -le 1 ]; then
        # Fallback to shuffled studio TSV cache so playlist auto-continuation never stalls on 1 track.
        if more=$(bili_cache_random_rows) && [ -n "$more" ]; then
            printf '%s\n' "$more" | bili_sanitize_page_rows >>"$input" || return 1
            public_catalog_merge <"$input" >"$output" || { music_trace catalog-merge-failed; return 1; }
        fi
    fi
    [ "$(wc -l <"$output")" -gt 1 ] || { music_trace catalog-single-track; return 0; }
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
    public_store_artist_queue "$first" || :
    printf 'public %s\n' "$(wc -l <"$state_dir/public-queue")" >"$state_dir/last-batch"
    music_trace catalog-published
    music_log "歌单就绪 曲目数=$(wc -l <"$state_dir/public-queue") 模式=$scope"
)

public_search_pick() {
    local attempt result rows
    music_trace catalog-start
    for attempt in 1 2; do
        result=0
        case "$scope" in
            random|chart) rows=$(public_network bili_mixed_catalog) || result=$?;;
            *) rows=$(public_network bili_catalog) || result=$?;;
        esac
        if [ "$result" = 0 ] && [ -n "$rows" ]; then
            music_trace catalog-found
            printf '%s\n' "$rows"
            return 0
        fi
        [ "$result" != 5 ] && public_request_current "$public_request" && [ "$attempt" = 1 ] || break
        music_trace catalog-search-retry
        sleep 0.25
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
    if [ -n "${public_preferred_bitrate:-}" ]; then
        public_untried_rows "$1" "$alternatives" | head -n 2
        return "$?"
    fi
    result=0
    original=$(public_network bili_search song "$query 原版" "$title" "$singer") || result=$?
    [ "$result" != 5 ] || return 5
    public_untried_rows "$1" "$alternatives" "$original"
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
    local result alternatives extra_failure=0
    if begin_public_playlist "$1"; then return 0; else result=$?; fi
    [ "$result" = 1 ] || return "$result"
    case "${scope:-}" in song|search) ;; *) return 1;; esac
    public_request_current "$public_request" || return 5
    flock -u 9
    alternatives=$(public_search_exact_alternatives "$1" "$artist") || extra_failure=$?
    public_lock_refill && public_request_current "$public_request" || return 5
    [ "$extra_failure" != 5 ] || return 5
    [ -n "$alternatives" ] || return 1
    music_trace catalog-source-alternatives
    # Release the voice session as soon as its initial candidates are spent.
    # The same ticket owns the replacements and cancels with a newer pick.
    if [ "${LX06_MCP_SESSION:-0}" = 1 ] && [ "${LX06_MCP_MUSIC_FINAL:-0}" != 1 ] &&
       public_defer_pcm_pick "$alternatives"; then return 0; fi
    begin_public_playlist "$alternatives"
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

# Run all numeric/text variants of a song in parallel, immediately feed arriving
# candidates into preflight -> stream playback, and cancel all unfinished variant
# searches & stray preflights the instant playback starts.
public_parallel_variant_play() {
    local target_title="$1" variants vcount=0 variant vquery vpid search_dir
    local previous slot seen_ids=' ' queued_rows= candidate next_queued row cid_url
    local attempts=0 attempt_limit=6 result i all_done now deadline first_clean alternate=
    local speech_alt=
    variants=$(bili_number_variants "$target_title")
    [ -n "$variants" ] || variants=$target_title
    if [ "$scope" = song ]; then
        case "${artist:-}:$target_title" in
            周杰伦:风|周杰伦:風|周杰倫:风|周杰倫:風) speech_alt=枫;;
            孙燕姿:意见|孫燕姿:意見|孫燕姿:意见|孙燕姿:意見) speech_alt=遇见;;
            张学友:一路上牛你|張學友:一路上牛你) speech_alt=一路上有你;;
        esac
    fi
    previous=$(cat "$state_dir/public-slot" 2>/dev/null || :)
    case "$previous" in a) slot=b;; *) slot=a;; esac
    search_dir="$state_dir/search.$public_request"
    active_search_dir=$search_dir
    rm -rf "$search_dir" 2>/dev/null || :
    mkdir -m 700 "$search_dir" || return 1
    : >"$search_dir/pids"
    : >"$state_dir/active-search.pids"
    music_trace catalog-start
    music_log "并行搜索 歌手=${artist:--} 变体=$(printf '%s' "$variants" | tr '\n' ',' | sed 's/,$//')"
    # Release control.lock while parallel searches run so a newer voice pick preempts instantly.
    flock -u 9
    while IFS= read -r variant; do
        [ -n "$variant" ] || continue
        [ "$vcount" -lt 4 ] || break
        vcount=$((vcount + 1))
        if [ "$scope" = song ]; then
            vquery="${artist} ${variant}${music_album:+ $music_album}"
        else
            vquery="${variant}${music_album:+ $music_album}"
        fi
        (
            exec 9>&-
            local out=
            out=$(public_background=1 bili_search "$scope" "$vquery" "$target_title" "${artist:-}") || out=
            if [ -n "$out" ]; then
                printf '%s\n' "$out" >"$search_dir/v.$vcount.tmp" && mv -f "$search_dir/v.$vcount.tmp" "$search_dir/v.$vcount.rows"
            fi
            : >"$search_dir/v.$vcount.done"
        ) </dev/null >/dev/null 2>&1 &
        vpid=$!
        printf '%s\n' "$vpid" >>"$search_dir/pids"
        printf '%s\n' "$vpid" >>"$state_dir/active-search.pids"
    done <<EOF
$variants
EOF
    [ "$vcount" -le 1 ] || music_trace catalog-numeric-variants
    now=$(uptime_millis) || now=0
    deadline=$((now + 6500))
    while public_request_current "$public_request" && [ "$attempts" -lt "$attempt_limit" ]; do
        i=1
        all_done=1
        while [ "$i" -le "$vcount" ]; do
            if [ -f "$search_dir/v.$i.rows" ] && [ ! -f "$search_dir/v.$i.consumed" ]; then
                : >"$search_dir/v.$i.consumed"
                while IFS= read -r row; do
                    [ -n "$row" ] || continue
                    [ "$(printf '%s\n' "$row" | cut -f6)" = full ] || continue
                    cid_url=${row%%"$tab"*}
                    case "$seen_ids" in *" $cid_url "*) continue;; esac
                    seen_ids="$seen_ids$cid_url "
                    queued_rows=${queued_rows:+$queued_rows$newline}$row
                done <"$search_dir/v.$i.rows"
            fi
            [ -f "$search_dir/v.$i.done" ] || all_done=0
            i=$((i + 1))
        done
        if [ -n "$queued_rows" ]; then
            music_trace catalog-found
            candidate=${queued_rows%%"$newline"*}
            next_queued=${queued_rows#*"$newline"}
            [ "$next_queued" != "$queued_rows" ] || next_queued=
            queued_rows=$next_queued
            if ! public_lock_refill || ! public_request_current "$public_request"; then
                public_kill_search_pool "$search_dir"
                active_search_dir=
                return 5
            fi
            result=0
            if public_start "$candidate" "$slot"; then
                public_kill_search_pool "$search_dir"
                active_search_dir=
                public_finish_started_track "$candidate" "$candidate" "$slot"
                return "$?"
            else
                result=$?
            fi
            if [ "$result" = 2 ]; then
                public_kill_search_pool "$search_dir"
                active_search_dir=
                stop_refill
                first_clean=$(bili_sanitize_queue_row "$candidate")
                if printf '%s\n' "$scope" "${selection:-}" "${artist:-}" "${request_text:-}" >"$state_dir/pending-scope" &&
                   printf '%s\n' "$first_clean" >"$state_dir/pending-queue"; then
                    start_music_worker --music-pending-refill "$slot" "$public_submission" || :
                fi
                return 2
            fi
            case "$result" in 5) ;; *) public_clear_slot "$slot";; esac
            if [ "$result" != 1 ] && [ "$result" != 10 ]; then
                public_kill_search_pool "$search_dir"
                active_search_dir=
                return "$result"
            fi
            attempts=$((attempts + 1))
            flock -u 9
            continue
        fi
        [ "$all_done" = 0 ] || break
        now=$(uptime_millis) || break
        [ "$now" -lt "$deadline" ] || break
        sleep 0.06
    done
    public_kill_search_pool "$search_dir"
    active_search_dir=
    public_lock_refill && public_request_current "$public_request" || return 5
    if [ "$attempts" = 0 ] && [ -n "$speech_alt" ]; then
        music_trace catalog-speech-correction
        flock -u 9
        alternate=$(public_network bili_search song "$artist $speech_alt" "$speech_alt" "$artist") || alternate=
        public_lock_refill && public_request_current "$public_request" || return 5
        if [ -n "$alternate" ]; then
            begin_public_playlist "$alternate"
            return "$?"
        fi
    fi
    if [ "$attempts" -gt 0 ]; then
        return 8
    fi
    return 1
}

play_from_sources() {
    local rows= cache_rows= failure=0 deferred_guard=1 deferred_receipt= deferred_released=0
    local old_req_pid= cache_title=
    bili_account_ready || return 7
    public_clear_idle_scratch
    { read -r _ old_req_pid _ <"$state_dir/play-request"; } 2>/dev/null || old_req_pid=
    public_request_begin || return 4
    public_reclaim_old_tasks "$old_req_pid"
    music_trace request
    cache_title=${music_title:-${selection:-}}
    if [ "$scope" = song ] && [ -z "${music_title:-}" ]; then cache_title=${selection#*的}; fi
    music_log "搜歌请求 入口=$music_entry 类别=$scope 歌手=${artist:--} 歌名=${cache_title:-随机播放歌曲} 专辑=${music_album:--}"
    # Step 1: Check persistent Bilibili TSV ID cache first.
    case "$scope" in
        song|search)
            if cache_rows=$(bili_cache_lookup "${artist:-}" "$cache_title") && [ -n "$cache_rows" ]; then
                music_log "缓存库=命中 歌手=${artist:--} 歌名=$cache_title 候选=$(printf '%s\n' "$cache_rows" | wc -l)"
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
                music_log "缓存库=预检未通过 回退并行在线搜索 歌手=${artist:--} 歌名=$cache_title"
            else
                music_log "缓存库=未命中 歌手=${artist:--} 歌名=$cache_title"
            fi;;
        random)
            if cache_rows=$(bili_cache_random_rows) && [ -n "$cache_rows" ]; then
                music_log "缓存库=命中 随机播放 候选=$(printf '%s\n' "$cache_rows" | wc -l)"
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
                music_log "缓存库=随机预检未通过 回退在线随机"
            else
                music_log "缓存库=未命中 随机播放"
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
    flock -u 9
    rows=$(public_search_pick) || failure=$?
    public_lock_refill && public_request_current "$public_request" || return 9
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
        single) [ "$queue_mode" = single ] || queue_resume=$queue_mode; queue_mode=single; message='已开启单曲循环。';;
        ordered) queue_mode=ordered; queue_resume=ordered; message='已切换到顺序播放。';;
        shuffle) queue_mode=shuffle; queue_resume=shuffle; message='已切换到随机播放。';;
        cancel) [ "$queue_mode" != single ] || queue_mode=$queue_resume; message='已取消单曲循环。';;
        *) return 1;;
    esac
    printf '%s %s\n' "$queue_mode" "$queue_resume" >"$state_dir/mode.new" &&
        mv -f "$state_dir/mode.new" "$state_dir/mode" || error '未能保存播放方式。'
    music_trace mode-applied
    public_clear_prepared
    printf '{"code":0,"mode":"%s","message":"%s"}\n' "$queue_mode" "$message"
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
        if [ -n "$next_row" ] && public_start "$next_row" "$candidate_slot" "$reuse"; then
            return 0
        else
            result=$?
        fi
        if [ "$result" = 1 ] && [ -n "$next_row" ] && [ -z "$reuse" ]; then
            if public_start_same_queue_song "$next_row" "$candidate_slot"; then return 0; else result=$?; fi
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
    local last_duration="$1" last_pos="$2" last_clock="$3" now manual next_index next_row next_original_row result
    local failures=0 unknown_since= advancing=1 transition key current_player_key position stamp busy ended=0
    local terminal_since= terminal_pos= last_busy=0 stream_failed
    local public_guard_key public_guard_position public_guard_stamp public_automatic public_proven_eof
    local refill_receipt="${4:-}" refill_mode public_receipt skip_id refill_skip light_position same_track
    local build_after build_until build_started=0 next_mode skip_action skip_entry command old_index previous_from_history=0
    local announced_skip= next_tit= next_art=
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
        if [ "$build_started" = 0 ] && [ "$#" -eq 8 ] && [ -n "$5" ] && [ "$total" = 1 ] &&
           { [ -n "$skip_id" ] || { [ "$now" -ge "$build_after" ] && ! public_dialog_busy 1; }; }; then
            public_build_queue "$refill_receipt" "$current" "$5" "$6" "$7" "$8" 9>&- &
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
        bili_cache_save "$next_row" || :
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
    public_complete_pending "$slot" "$first" "$submission" || return 1
    if [ -f "$state_dir/pending-scope" ]; then
        { IFS= read -r saved_scope; IFS= read -r saved_selection; IFS= read -r saved_artist; IFS= read -r saved_request; } \
            <"$state_dir/pending-scope" || :
    fi
    first_clean=$(bili_sanitize_queue_row "$first")
    bili_cache_save "$first_clean" || :
    public_commit_slot "$slot" 1 || return 1
    public_begin_queue "$first_clean" || return 1
    music_trace queue-published
    music_stock_light "$play_position" || :
    flock -u 9
    public_refill "$play_duration" "$play_position" "$public_started_at" "$submission" \
        "$saved_scope" "$saved_selection" "$saved_artist" "$saved_request"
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
                payload=$(head -c 8193)
                [ "${#payload}" -le 8192 ] || exit 1
                rules=$(get "$payload" '@.values.mcp_channel_words') || rules=
                if ! music_channel_rules_valid "$rules"; then
                    printf '%s\n' '{"message":"请检查 MCP 通道词。最多 32 条，以逗号分隔。正则须以 ^ 开头、以 $ 结尾，并标记歌手、歌名或专辑。"}'
                    exit 1
                fi
                printf '%s' "$payload" | /usr/lib/lx06/script-settings save "$installed_script";;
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
        public_can_set_mode && read -r slot <"$state_dir/public-slot" || error '没有正在播放的哔哩哔哩歌曲。'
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
                next) message='已播放下一首。';;
                previous) message='已播放上一首。';;
                replay) message='已重新播放当前曲目。';;
            esac
            printf '{"code":0,"message":"%s"}\n' "$message"
        else
            error '没有正在播放的哔哩哔哩歌单。'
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
        printf '%s\n' '{"code":0,"message":"音乐已停止。"}';;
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
        [ -n "$text" ] && music_scope "$text" || error '请说出要播放的歌曲或歌手。'
        if [ "${LX06_MCP_SESSION:-0}" = 1 ]; then
            /bin/wakeup.sh --lx06-music-arm >/dev/null 2>&1 || :
        fi
        trap 'public_kill_search_pool "${active_search_dir:-}"; public_drop_stage' EXIT
        trap 'exit 0' TERM INT
        if play_from_sources; then exit 0
        else
            failure=$?
            case "$scope:$failure" in song:1|search:1|song:8|search:8) public_missing_title;; esac
            case "$failure" in
                4) error '播放器暂未确认起播，请稍后查看播放状态。';;
                3) error '音箱当前可用内存不足，请稍后重试。';;
                7) error '请先在音乐配置中登录哔哩哔哩。';;
                8) error '找到了相关曲目，但暂时无法取得可播放的整曲。';;
                9) error '本次点歌已取消或有更新的播放请求。';;
                5) error '部分音源暂时未响应，请稍后再试。';;
                6) error '只找到试听版本，未播放。';;
                1) error '没找到这首歌的完整版。';;
                *) error '没有找到可播放的完整版。';;
            esac
        fi;;
    *) exit 2;;
esac

# LX06-MUSIC-PAYLOAD-BEGIN
# data H4sIAAAAAAACA+Taf1Dc5Z3A8WeXhSxkSVBRV13rkqBulKQbg0oqd67J+pXe0YZ69IbpUFkMkOW6
# data gRU2djWpbghW7oaeWOgNJnSkV3JFxUqunEMsbenJ3HEnndu03BUtlh0lSuomfolL8lUx3PMs76Tr
# data Xufm/rn755Z5fD2f53m+z/f5fp8fO87mwcZA44Mybd5dG6oNNO8R/wsft/zcefvtSeXn095evO3O
# data Oy6VrZZv3eou3iqcbvF/8NnXGqptcTrF/9PP4/eWayaT6VKcIVxCRZvvFKJY6n/VLIRFZBYLp8iR
# data ddcLh6oP2q81iYvJKtupZCFlidVrLyaPaTVdrM+Qqdf0+3SNWE2qzkRK/YzKe6iUmYxMyfrRs7Ls
# data rDmZyv9NiK6bLcn7qno5YpG3YpLJnEy6jHXGdXEMIdPvU6FYTZaUVCjvdzH1yLgnpe5LJ0N1f+hd
# data qv7zZLpf1qeOryxXJNPF51Pm8x7u++KXxW1B7+J7lRtefewm21W5a//ld+u++smez8pt+dlA3eZA
# data Y9O+8Obalr3+hi2tzVu2iZR3ZPofzK93w8V5zUk6lbyriu2iKaXd5TLVmj4dl6TF61Ji1e2fpV3f
# data lVKvNtTzafVfSetvfVq9KS2+Ma39V9Lqv5RW35NW/820eDYt3px2/fVpcWlae2ta/B9p8Ya0+O60
# data /n6RVv9RWjyU9v5+lFb/t2mxLy0+nRbfkRJfpo66tPqfp8VVaePdk1b/rbT+jqTVX58WJ9Jib1p8
# data c1r847TnvzKt3p0Wl6fFoqEhsK/VL1pDLbuDj4iG5mB9kwqadu8NiuC+0G71n1ZRUxMIy0M/JGof
# data bG4JyQZ1jclmoeZAQBl8sOVrytbgxWLRsKdeXiiDgOxxb/3e1vpQskWoRfZW39LS1FwTaJbfoI3N
# data yWp1P9lt875QMlJj2R1obq1f7W6f7E8WJ0dXU7M79EiwvuZBdf3qWGtb69X1NTUNq6NsaKmvrZNh
# data Y2vz7u3bax5uaN1d29SQfEh/i3ioVT3DxW7kWJu/Xt+S7EyWhWtrGhqbagONj9bLcLU7eee9zQ/X
# data X+q/Nvkkq3eUZ87uGvV9GKrZWytfSoN8tOYW0doUbGlsCjWIltpG+RCqlTqL7hD3lX9+x86a27bc
# data eSl3222XssWi5vOVX6ipq2+p39PYGqpvqfzCzkBzU31l7YMBdfs9e5ubuFnNatM/2JCP+dKfSZ5d
# data 5rQ/y38pMSe/B/67v4v1ItnjHtPq2a0+Vzc2Jk/rhyhre/pvstSJuZ84P1lvFt9kvaoz/mrpGI7j
# data BE7iFEZxGmdwFmM4jwsYRx0TaOAyig9WtaAVbZiH+WhHBzqxEF1YhG4sxhIsRQ96sQzLsQIrsQqr
# data 0Yd16McABjGEYTyAEWzHDuzELuzBXuzDfhzAQRzCYRzBURzDcZzASZzCKE7jDM5iDOdxAeOoYwIN
# data XEaRYP7RijbMw3y0owOdWIguLEI3FmMJlqIHvViG5ViBlViF1ejDOvRjAIMYwjAewAi2Ywd2Yhf2
# data YC/2YT8O4CAO4TCO4CiO4ThO4CRO4TTO4CzGcB4XMI46JtDAZRRLzDta0YZ5mI92dKATC9GFRejG
# data YizBUvSgF8uwHCuwEquwGn1Yh34MYBBDGMYDGMF27MBO7MIe7MU+7McBHMQhHMYRHMUxHMcJnMQp
# data jOI0zuAsxnAeFzCOOibQwGUU55h/tKIN8zAf7ehAJxaiC4vQjcVYgqXoQS+WYTlWYCVWYTX6sA79
# data GMAghjCMBzCC7diBndiFPdiLfdiPAziIQziMIziKYziOEziJUxjFaZzBWYzhPC5gHHVMoIHLKM4z
# data /2hFG+ZhPtrRgU4sRBcWoRuLsQRL0YNeLMNyrMBKrMJq9GEd+jGAQQxhGA9gBNuxAzuxC3uwF/uw
# data HwdwEIdwGEdwFMdwHCdwEqcwitM4g7MYw3lcwDjqmEADl1EYzD9a0YZ5mI92dKATC9GFRejGYizB
# data UvSgF8uwHCuwEquwGn1Yh34MYBBDGMYDGMF27MBO7MIe7MU+7McBHMQhHMYRHMUxHMcJnMQpjOI0
# data zuAsxnAeFzCOOibQwGUUHzL/aEUb5mE+2tGBTixEFxahG4uxBEvRg14sw3KswEqswmr0YR36MYBB
# data DGEYD2AE27EDO7ELe7AX+7AfB3AQh3AYR3AUx3AcJ3ASpzCK0ziDsxjDeVzAOOqYQAOXUXzE/KMV
# data bZiH+WhHBzqxEF1YhG4sxhIsRQ96sQzLsQIrsQqr0Yd16McABjGEYTyAEWzHDuzELuzBXuzDfhzA
# data QRzCYRzBURzDcZzASZzCKE7jDM5iDOdxAeOoYwINXEbxMfOPVrRhHuajHR3oxEJ0YRG6sRhLsBQ9
# data 6MUyLMcKrMQqrEYf1qEfAxjEEIbxAEawHTuwE7uwB3uxD/txAAdxCIdxBEdxDMdxAidxCqM4jTM4
# data izGcxwWMo44JNHAZxTLzj1a0YR7mox0d6MRCdGERurEYS7AUPejFMizHCqzEKqxGH9ahHwMYxBCG
# data 8QBGsB07sBO7sAd7sQ/7cQAHcQiHcQRHcQzHcQIncQqjOI0zOIsxnMcFjKOOCTRwGcUnzD9a0YZ5
# data mI92dKATC9GFRejGYizBUvSgF8uwHCuwEquwGn1Yh34MYBBDGMYDGMF27MBO7MIe7MU+7McBHMQh
# data HMYRHMUxHMcJnMQpjOI0zuAsxnAeFzCOOibQwGUUF5h/tKIN8zAf7ehAJxaiC4vQjcVYgqXoQS+W
# data YTlWYCVWYTX6sA79GMAghjCMBzCC7diBndiFPdiLfdiPAziIQziMIziKYziOEziJUxjFaZzBWYzh
# data PC5gHHVMoIHLKFaYf7SiDSdExuo4cBpncBZjOI8LGEcdE2jgMgrTqha0og3zMB/t6EAnFqILi9CN
# data xViCw/L+V2bJ+VFa5fwoHXJ+lAVyfpQ3yXlRFsnxSK/KUL/pSC3qN3lpphyPUvbjUK5Rv0VKs9W/
# data EZDmyPEo18rxKG3qd0lprvq3DtJ1cjzK9er3Y2me3BfKy9Tvn9LL5b5QXqF+v5Tmy32hvFLuC+VV
# data cl8o5QNVK+3qd17pNXJfKK+V+0J5ndwXSvl8QeX1cl8oPyP3hfIGuS+UTrkvlBvkvlBulPtCWSj3
# data hfJGuS+UN6vfz6UuuS+Um+S+UN4i94XyVrkvlJvlvlBukftC+Vk5v57Np7yZ4j1r5CcLltjmk5bY
# data syfXxZ6KWfWfnux/0yzEPz311uZ/7Xyr/5OxkxfzvTIfvu+Tdy/GnSl17Wl14ZS6YEren5L3peSr
# data UvIVKfmylLwnJV+Sknen5F0peWfamPLTYmtavLz8+2sTKfl4Sn5++dPXzKTURVPykyn58bRrRlLq
# data hlLyAyn5vpR8T0q+M62vSEpdOK0ukFJXl5KvTmtXkVJXlpL3pORLZH7zKX1XhmvOKCt9cWnjV7O0
# data bw3v967XMruFHjiY6boianEJ3dtmdllPzBkuR9j/iHfl/O/OyK2nd7SZnbnymtzhnyzoT33BP2fY
# data HC5N1b9xxqKpFo+3zRnL162WReU1Hv0nh359ypxV2pi7tL4+I3z03KDZVHCZT9wq9AfaLnt+17mV
# data hxwvrOk267/8WF1f2ebWVs5Xvr9GG17yNIuz5W2BYxvDqvV9bWuOODVzwfcXXWaz/uNk6z9qE4W5
# data S4/tf9TRr9Vo39O2arlLZQ2qh+iZbeGcgteOqXzx+5/TLJpbsx1rN0SkwXF8MWu90G9oEwXZi6bs
# data NUsvf92i13+sxnplmyh664QcY0a5dq3/T+41vfmqIbrmjKK7xE2Zhx976e+1+40MGTvv2u/N6u7V
# data ropVbJH/a3iwRDPdsXJevL9Dy9CsSy+HTQUlmhrz6YOHDNFv0e9I9v7OwV0J8dDrhnCWyFG1nMkp
# data EK7fnhCyh9cPylKxcr4p+cZ+eTCizRnjn5MpZ1fi5Zb93q1a2Ctzj6ycXz6zU9YN3XJYy3r2F0Zh
# data RI7V+qj3F6fWajnfzv3OA5q4MTNWopn17RdUT5EnZwzh2aplLb388NEdmYumTP034kZrT5GWE9uq
# data yVEXm/XCC8PHVd6sv/ZRpjfrSOW92R9b7nj/RMbmnNmcwzmLpoztWvbHOU41ksNy3BvOZB9R78x2
# data 2LQtu/vwDvObryyuX//zN3O/q1qIgrV9R88NZRw9Vyf+XLvOr9qsnO88I1fF9l1na0pfPddU/pa2
# data 37uue+MLa7vVs1sOyrYZN4RvOG490rdDfPDUk2uPiJtt3cc1Vf6mYY/kdB89N5CR250Tyz2y07i5
# data y3Snmjf1nr94r9A3P5lz5Dq5QvTo2t575FP4PxKuMyfWPWNdHJNv9K9PC9fbJ955V63VyDWr67L9
# data 9Opa/c7BOSNI2aOnVYlNlvgoCSZL1smSSkr8p03J604cmjO8lD2Q7Muje9rU+t6lm9aqsT6g2X1z
# data hlFiKsg8PGc4npGrpv9Dr2nD+FmzuUx7wxDulfM/PL3zMxHtR0vi7oj+euSN1fk/nZz/yK8Na7/Y
# data 4tHfbP+1YenK3DBnzNrLkvfLO5N3PHsxM9t009GlZ3f7N4gCu5yT2dMf+c17dukrt42fuvZwm09+
# data Peru9pLGezTZyi/fo3nO6CuZNEJiv3fO6LWGvRVyfD3SLmmXNCrtlNp9cgft3jiY1T1phN0XXrjC
# data Z9GPrahRPRmZMWxu060evU3m5Bfvrd+Izhj57uuOzRgWGT0cVfeaMRzOb2vq/nufmDHssv3j5995
# data MavvKi1TWxMz6z/6cMYIuC1LL4euC287/g87nNouXZhWV6Y8TUoyD/+qyu5fOT8T3+mo2lF1zz+f
# data VDNnXL36tv8uvjpzicicsUBZX1yVvCHnaZaSnnhGstVrsmyKsr+Kq2fojqhZEhvUHFm2XOtbd8Lw
# data Z8i1c3ei+0XvWU/B+Nn1piueN+udHwrX3Ym/fFGOba3ppmrN/q58K3Wj/gLNpP/jJ6qnfYdMzkdO
# data jvpNBZfOw10W3fqKPOsy1nT/caNcg1HV83tRseVUdJvMvROdMzxXq7HUxSNyfL+NrulVo/z39ozk
# data +fbT9jmjMFlfHM/4jP1npo3WbjnaPblL32y88OIPlua+JjZm9WR379DUKeKSs35/8sn7D+UUqGg8
# data bj0mNmYEc5PRK0Q/kKtE7Y63o1l9zy3eKc9e4bTELjdMd6l7fv5g9q3GiTWbhH71oT81CpymrWbD
# data ZHv/3eRbKlRv6Sbt+5rD1/uOKnnFf3Rp7e6857rUWfO0XFVrk6vF53ghq2tNt0n/eOXCC9bu9bGj
# data S3O1r8lTzq3l+OSaqM3xPfb8xueE3phcR8VtmiY2WBdN1q1hsWnhhOyzfos/67um2Mr5W+IubUSe
# data U9/LtCyaLOd+s/SOfJ97tiVn6L6X1FleFu933X3unpfUCbojmb/rpTlD/7Jb+4Z3kzpV5Tt5PLH1
# data pU2aavEX8TVdKt700nZ5L4/+SrvYOGdMPuHWMhZX7sp82vCa9InlzGeGP4qctS5dHpbznXN/ttoB
# data Wd+2dmf3iE3qO0+u9jzVm/892S5Rly3Xe4Vb2yTXQvWF4UWRbf+Z3PfZjmPHF8X6xxMf/PDHi8+u
# data z5qx9qrxfPE9tZJO/XB7+JpkvUf//qGsI5lPv31s9phL9vDE8ujxzGfcmti0SbP9zLYhe4NZ/5Xh
# data P7bmiJqfY4fUvdV+uOU9NdfDh0wbs7vlmZzjOXvPFdZFq/WwPAF727eHn3v3Pzn7D7CojrZ/HJ+z
# data u3QEe7BEV7AgWLAltigscBTLLrBLb8suC4s9ViyJC4iCFcVCszdEpIiNohg1edLMs2vKo0mMJrJN
# data LGBjIyq/z5xF4/u87/e6/tdfOJwz58yZuecun/u+Z2bXO5Zn3a263p3rc2O5Z+MdS2PHPccmygdh
# data 2eRUIag60uSMUq8y8KI7z13I1firyZaldVxw90z3A33pvcYmR9yxKatX07c2NlF+vzn5Wk01LIMr
# data tZ4Uwh9lB6wJGIB7p7leHp4cwNIaZVzJcJLqTiZLtYkZ6CZfrKfxQF88f1GHK8YZI462gLPNvg7w
# data 23V2Q213rn22ufyOZXz33yz2hNJRep+2lIF7nrjnzN07wN1LK7cvklbR3iY22RUOdaM8/dlCxz+3
# data /Dfg0ijWMc8NXqGJs+hE3Ot8YOKAYNT3bLKihGvmgSZH4uzplLf2WUj5kyCeezDHj+gmZ053ppW3
# data t76571SktZC74DzPttixxcmZGQAbcp1i6Uw6N9u72jeQATsDn+tsoTFTn40op7L7JjM6jXiR5i8y
# data mTFOoIGO2HTf1ZM80Wb+GmTl+dgmj9huVf+ZuTrAKQ8WLj8OHh0HWgPlBnTK803tJXdArMRDO1Of
# data 8ctnvjgw6vKTTkAopnlSOx3P36c6FfVRu+b1Zmc/+Y+yULS2tfnUgVR+mkeVR6lyANPs2e5Wg/b4
# data Du69OVx3Lr5u7jS+ku0HLPZBVHBmeXur733KhW8zHYqc3UPYYhG1vGYdy/Zib1vGa+y8p7Z+dUry
# data 7Mxi6qGciqAbf/HamJZOz/8V2nm0yw60qnBmHQOcd3QqfBPgtJPXxDj/ahF0/tViL3zClpnsiKCl
# data E3Eu7lQI23LuPGCdxfly54DF4MWq+04FnYpDWablQ+JYdHCAkPpc3GNaLvHvur3FLd/mrMzt4M/2
# data GQcHrEIN+X2XIocCSs/h59OUoGSMa+FVi3zAjL4OOyjnuqqvWpIGzAMyj9bftggP5LCVQLAPWIcd
# data DncnskGsL0uaB732raLnAa81AfmIj6TwV806DzaWLWJp7OKwpz9L41SnHXYc1YVUd5lDLQP5JO9f
# data FnL5UIsn32n/sInO231YP5becd5P/zLN0zmp7D5FPXx/lqJW7inHohe9jz+Zt+Rf3oKbTpAW1Y25
# data GRRp4jAmxyKStyrAPn8Me91ir2H2tLc+Mh/w9H1anj6TDYUWIEZrDnxFcXN7ukMRuMXdmfzKUkNG
# data rH2WeGp2kC+nSb3N46tmdlx3N1O9lZ5yKEIU6s5ADwa+onTNOOVQ2KnANp9pHvzaX0957juD5DkU
# data rQpg8saw9vmUAsQl6F/7u31HzS6vvzVS2483+/WdLpru197aXsMM/Exvu7O2kd7/oY40LP6NR9Yl
# data EnJNTsjviTTnJ+TmXj5JRF6rxnkWjtoEQkxxyHPjCSnEkR9vvQ59IiAanHML+OQk8varEwlZjaO8
# data RUAuo53yWEK+xZGEd1/hPB3tHMD5WDQhE//FI51xjsThHkXIDzg8cSyPJGQOjq44JkYQ8ghHsYyQ
# data jThPxlkdRsiZUELG4vwMZV/Wthh2YHbYP4ElI6c+6woEHD+OerY7lrEqqmurA2zYz8HZyeafoWs2
# data LZ34QP88ZqwNdBXYnWfT8iHf5vmZZdBg03HRA117a0FdITwg9MbGNne4enEVRZz7JgFr62l/847l
# data bncrxow12xatE/G01LNJa3qxjsAeYPJSUGO6Y7k2Fgfym+nzVgesDVgVEDlGwF5BPuL63WaTK/Fj
# data 5ayg+d7LtoX/sawT+t/n2UfeJ/a3dP+xaHwCnkxBrOnKi+q3XaS92aeP74trXYn3hYYYUZ7o69/t
# data nvsGS5r5DnzkRECC55f9/Z90dv7RUib8xVLskyeye95ZVNZAPBiPG5Z6X/8nxTznNv6nOZGbRV83
# data 8Dxw/WxSr4LI1Oo6zp89Sd+CqP1luuC5SGa7Z+BYu92TA0awv7J2bBzrb+FV+j1heB5pQpZ6re4B
# data Y6qYcdT3Y+wm+qS2hefK/M4Mf3h7HDx2DeL622bb5Wd0tuwFtD712eKKlpnWmPBN6w+PRX3DReF+
# data lFv1F6hntHWn1jDpNdX35LLFjcb/aVFmJr+9lTXBT7Umlr/V6JK2aMPb60NtMw3XLX01YY0E0VZ7
# data 67Q6u6KhbKSaaV74krY5o4xtdMqlsnM2ORU9aLQrorXG1v0QRKPxN63xjzWcD9mnodH6ac03HfdD
# data H2eyvlVfdZRmoUQt+JDm6syxrO2+Ts9fpYUiB7LfY5fnsqthJhl0mh3J0ozSg+3O8u4yHzs+P7fq
# data uCj417oWO9fZv/9qSepSIHqqc2zpwyODHHbQTNCxpZ6HrG8pIrE8j7uRlkG+wcjSBM9G9XrT2v2x
# data utq+yK4gQT2efdPq/Di3yraAXtk/VlcJWvowDvmjQBV57FMjaKlnHLnSy0f5kMzJwFu622i1U5FD
# data XjDrUnQYkZyfxXsRAYb80ubUwjg5FFUYaY2TgZ2KSn9vMrrDrzFj+cOKoPP9a6lGdNc6A+Xc+mtb
# data iOOMJuK4Sb9hxiT24ABqT6sCyO43rZ8/npDGpx67DnGT42q9ZnY4LPCzAPu7F1psXKl2TG39+4Qn
# data KP76ESjkDWArA2nG8Pi39taHNbZcnrl0ZghijAhw7U3r4sfMXaZ5fZsnWy+yeX5u2SiW+rDnqP1L
# data jf3O9tbjF+ZwHnZ2Yyp3Dmp0KCbDwnQ0xpr6rE9p0vQfzWRAGlrKfXTZ9U3r1oZErt64RjJypdah
# data kH3SSXn5SS++XZvdp/w23uGgzg55bo6CZubVJNaRJXeZSYWiQ0183ssb7b1plEPpQ4ZI81rCTJEi
# data Y7UE8NocWo81OTjYN9nxHfN6YWyfP3LOp3z1aqP1HWlO/akfrffEDU/jHwFLLrCcD25vtantJHzT
# data KmrwZlc1ogdeCNtp12nkAefSBrFTWNsieLpcx93OO+zbbMeK2RwW5yohy3zENI97cwBZ1gudc2EQ
# data 67hPZBkiZz5mPgoPbNQNY8PZTns3cojHlnicdM7LMTruC2KdCx8Z7YoGTvK3CFYzH18SvdRJ2DVG
# data W7bfdMoh8oh4NrwYV+4DGl9eusBFvCPKHQfT8pNLpGGSHSE8YOpEKSHO/+aRYz/wyC/b+ByWuwNz
# data RwcDuyXAcByf41iOwzGEkBe4H+hGyGac1+FYjiMWR+kWPnmFOjQTw+HCq5/DCs4wZ+5Y3A7YHC4M
# data wD2+/RnB9GhEJ2+QHb9pXfeo5GseuUbnuH3267sL9+v5Ptvu8oR5Rnibe/3aRzJ2be33c1HnAv3c
# data 2HS7mXYz0gJWA18zRXytzcwfI/lVbtMWTSMNyzfyyVIcC1D3DJ1Ln+4wMy3AYcbqgD69VwXccmWa
# data DjNBnf/nO7NQfzoOX7zzNX3nrONMxxm09T5pc2scUNOjyh7aRfGMfdje2tBuO5NxXx3Qe5H9xZ54
# data rzPeq8R7N3B+kcMn14ykgUH9yNhF03r+JSD8NH5zM++ul0AnSuM1X2Y0QxktES6alp7GNF8mGk+L
# data zo2/g+E9W6NgmqcymtOd/e39Dzwv9q9+fkTi2UBrkgZydtqTANEdS+zd6S9uKPNFbg25ojcB01+k
# data LgE3efYNbqzfi7kDkK03SflTLN0urwsc2xDdtxe7qfd20bObfi/meBSKnG7SUYyxdPXJFNnobK3X
# data JM4iaJM0t/u8NArLCHlwEuNfQfdeJY3SISrLEzG6N61X6vN7L5o23Nw8TcDapJHhoVpvsR2d09JI
# data mgc73rGU5H4eYAn4O4B3t/vYQWlZVd3dR7FCaNeOh8TzudbG3Y8rbX44vka10mYsGf5IRzwmLUL+
# data vcHGPYh79vlDtxqbsXYW5uQfRo+0v7w7ax972+iUaXXePN3htAbvD7Rrh7s19B9OUSK7AfVivjUq
# data 0jRe9tq/vM06emXQHUrb7MXX/mU8lLbJ66mOP7bGaMe+7ceyhJCe0wnpiwPj8BekHWnxsUl4mfWq
# data vsXBNfoWsEXLppERodosjC9Ka9OyyLl+hH3D42HODcwQMiTh5Wau5uYGMsSumbEjI32bb2nuDQvR
# data 5iKKrG8xu5Lm3Zo7lvo/mYFvAlxaPG3t7oZbBAkj0+oDx2qZsY7DumjjO8pPdAvTmHG5FkZzIfCB
# data bkPa/LQKkUlHhjCDQu/Wt5hcZdr6Fr1rrJa2OlQX0Nc3rcDTVidPu+DJQ++2A5lBU6A/GFUmGdhJ
# data zgi7y/vKacmTfWb8p+VrHS1f1umMmhEndevSNgwr0U1mmUH979L2R6J9g2sg/hpdZ+FvI9ej3nUw
# data dx2lpZR8x/We6/kv9F7meU3HDBE96bz0E9ZZzhd+IP9QXm8MSDs97AHarh5GaeOBNr3usTEwbdvw
# data 4drAtC3DRVrawhbPY2gh0/MwWpA8W4UWbuPNomGIACrWpZ3DWVFBhlTiPcZn0/BcnW/aJc8tqPsJ
# data +43ROv71eP+SZybuJQ38hL1kzErLHE575KPHb3Xn0NrFYT20AWl1w3pyPV5AJDC/Qp62AefUikOo
# data nz68RvezkQw52pIr+ITda1yXVjnMoPsF5/3D9LrTsNn8Czwy/mwntkTE+3Hi3RJRT62AZXwQB3lb
# data tF59eF7M7XveLtqjIvtbHixzd69okLYv283CeAu9LFohO/7iMLbZyE/TeD/U+aflet/XdQq625fG
# data Em7Iqd0askR/3uL7ePfmef9wm592z/s71NJ4f63LTNvu/aWuxTiMpW0I2FvG6YGcjkrSRbZsTqUz
# data y7tpd/eMyEbrzna3MJ9QarrD9gIyLAH2LfPs7FuCHcgg5m5NYD9tlEXQh6L6H/dpj+tFYxsYD+Kx
# data TrQTkSG/meHTua0S0TAuTiTD7Rv8uXtuDTZsTeBd3WdVZ0W+T55ovDG6atENLcY2LLZfL9aDFXq9
# data 0DpDFmfw/KBmycxx6P/77auRgyye+XcAot+q1QG8vE9ntgGT+XmLgCwC7q9N3sKZNEaif+3ymLtl
# data otXaUpYZFx5II+1DLULe6ZcZTyT3Q7sC59yJ1yNtmSi7wYvl3zQbd4pI8y7NByyd9xJ6t2qPNNnZ
# data X2hhXH+/zQNm0NhoRNP4mtq+O0VB2to0oRer7WYb8NOFFr7rd7cF7lFcjb7g/ETthRaB6xdapsDG
# data nd7r2pRdTWOWC1pegS13x7HJF3fsXG1vs0H2uENlRpqaq/gdzzfev1wl6Lhedz+3yqbj+vP7ckRp
# data 1uu0+z5VdojYbN0R24D7OToZ+1Zetrr/lt7hPjzvnre7W3jDeM13eLO93LV23i63hwTp+9u5e3L9
# data B98fXzUw6G1p+n1SNYgth17a3S1HW15sj462eiCicuBWdoaw843ogWsx3OsX3dF+tP5j4zGRI+oz
# data nwxjvdMoH7uzeX3+BW37y0A8rhp9zvHImgDkXjjScChwrMOxHkc2jo04NuM4448cDIfCn+qmReKM
# data /Ly9Vf1mAJuBc8kbDfhd0uRoTynXBA7R3rHIc/8OcGiZZ+PQcsZhBMsMBBr2oZzaZ/apCbMMrIzE
# data 9UTUtdMyk5tv2I+bHdiko6hm2SZio9hgPP0BOXGzjum4N4G7dw33tLj3DPaaW80jxMutgQylFNk3
# data kIHh2gKWn2bDOrM92XveodAmajtl/8V9ieRIk4094742wK7ljKP2Y8HdaIsAMeQzM4890sRzEgVG
# data sjY3f0WuAp+F/pZrIwIf6gawM7gZMk07nc9O1D1N438k9ObrelqYqULvNq2n9zztmLTH3t11S9Lq
# data vbvoqtOyvV1044L4H60MoDbZ3cywPlUzWJoJxbcL6GzxQCFLx0Zx4ARwINf7mM4riMr7jQmeCxa8
# data TrT3lqnvDIy9vTWgva3vgSrkmyx/1EGMq3PaPU937SGR/Y0usNfNolFaR7aLhXESelq0O0VdtB+y
# data /DGHRVNffFbhlXbPa+2zlRVz4CXXPltWUZq2HedPKx4a31IQnKbxvKXLTdvu+YvuB2MsRmqdDXTk
# data xpqjvW+0CWIwjkLkDlpj82keyUas2NOPkK+Rj1tlQJqPayhq9Wdt2B/TtgG3tH0pfzq/4w9pLtDw
# data waHlQL567yUYcbb3Il1U0Jd9rVq+zkR7S6IIe4Ni0GHR5xjFW4QNnvkA0rFx/BP5g6Dcmk8D7+qo
# data HvU0a1getMaT1Qbyb75prTQRz2VaceAjXZnI+dbsF28+/feL9lEeNO+ZRG1EOPHG6d5e7C2qBxda
# data bF3tb00Isp1sy82qImrB22KtfUv7mJHeH94cyo6ZLYJ2f4Ynn5s6jyMedhZ7H35Zp5ax9q7XXb+i
# data xy4Tn6zHIbMI+lMd72fKrgsIbNW5cpbpDbTfqZsLKW/XnYSUt+qEQdYRO5qsUs5u+LJvptHvJe/J
# data DbszP+0VlSLSrzQumjaIzTT2DArk+PO69dljATfbu7DihpFSfspIoxtrH4EBR0V7Orhm8x7XPjcO
# data QiZAGpIQx89q4JFXUwn55RKPjMB5FmL+5rPObFrQwUobrocrj6dXLefmOV+31j8mnuO0jHBAZfPF
# data xUFWCk4/put0CztKZSiN1c7vqH8EJaNuTkdpH0p3deqO0m6UbulUHaVclG7olB2l7MdkPGxB+K0x
# data oeOOBs+v6OI6Smkdz2uNUWJP9vOAUezr1jWoEaAN76BD/diWJdWyIIcOtIw0XagKCbJ9i6QmUmM7
# data bkkfvrfgdk8Lf/KTfkbvD7Wj2V0i3o2IPmtH+t4mws1Gh3EPjYEd7fnS9mAJnml0Bm5txVB45tet
# data YzvoWG7saeFNLvS+TS1/8jrvW7pbxlFcjYGPuTmNirEdlPflyvEVozrK3blyeMWIjrJzR4uzjXPZ
# data oexE1g1tiB/btWh4cwIYtEg8eBbN5NetFuRvZVprH08e0TbGVvQL8uHaoM/26fp2tPgX93RQRa+O
# data 8q+PrD30NTpC3m+mEPIExzMcj3A0v1d+gWMzjvU4fsLRiMOEw4DjAI6xOIbhGEjvf4IcDGcejkVn
# data bVn72Z8F2LRoBTbPNy6jPt5OS+3AB9QWgp4X0KFFF4+d4nExjQ3rwmZVvm6d8pjfv9ibPPlOcznI
# data jrXyfV3HfoQ8TRl8/yVNrUTQwrdfC83WNCemkwHeyJIdhXkWcuBIE9+ltMWHt5O9cdrBK7+BGeN2
# data 61ILz/UnRBGMe23LY1c3Lp4gzfs10Wn1Xr7NRZrCtEMtuc6LRtM3yJM8DX9M7H2Gx7QwDGnO1tgA
# data v7I0pM3hm8Oi6z+u1RXPIIOKZ856cV38/YvvxasCeM/rF18389Jo9HqSrWR3sCtYGv9MB1Lym39p
# data +55NCsxhyZP/aPxY6xzbnxrG076BN5xp4bt0p6tNznReugqZ2yxcN7P1qEWaf9UwRVKLkFQii9Ck
# data ZS86iDOdtWfSNrF09etPzfE2QXdmnGOLwFEwXHL/J8GXuivsbVCy8O6yDn01PbTiQlJFv5HuN+9Y
# data rlU5CO9YLqcfYtuQlTk937zS/vnmNP7dSMtEAut6NKn3BpFNE19gdyvKMrEz1aqfuHXzAxo631fb
# data 4uxqhie24XAFHgSeQ9lnxouTwm9flAoPtPGFwmaGx2sK5hX2dvS/r0NO+qcnW8MyeW8CaC5U3iKw
# data IwOYu45DJ2gjLIKRzKgdkNhPgS90OyzMAWY0spPKHwMf63ItvAOhaTsC7+v4PgdEf/7IFElgBb3h
# data H22b+I6vW79+6MuWNtnavm71fGQD/IV9PfJ26xcgYA+MqLjJ4+KB163nHs7p68c6NgkwssqHjPCw
# data keYwzlxW8wGXzxQg697itVuXkZbplaf72khLz1FK93qi+8LIBlLfxa0GOgXhWYFXOp5dgn/8vOK0
# data 8Y5l3eVXAfUWcrfYwrs8wMJvysa5q5FKiEqsmdXQ9UcnKrXsRUONTk3fOv1m6fspnZ+Jr7hjma6x
# data BOw3fMq6QAcMRo6L7uCiO7+N9+R0S9jUqS9mVqwzymFPLycR8lUZj1Ti8JlMiAvOzjgOnOSR0Anw
# data s59QW3NhBeyNyvksXaWMfEN9xzB26CkfrhyMsnPDKNaKVg8eWFfnQisXXaR2Z4t4bVtlX3YjtGo5
# data ojNTeqcWe5dOLW7O1y2CyzST8LRfxtnxeP70ca7fbYV33YWDelkycq1ucb/pT/YpLz9h+IXwVuPZ
# data kJuiJ65L9onIk32aISysYhmlAvYyE/Yyk988+yX44iBp5jueFY24SVdRA3XUHmoRwXfnspLjsARr
# data /iHSRlqEPvyPmUK37FCLl7AoDfn95CEWvnO3tAK2ru5km80gx5b2ibUt7VMl93+26aR1QV8+sLve
# data L8+KtLfqRQ+1HTJ0MBnH96HzSxT13vrGOxby/mjvWgJyjHQ3BP/j3tnv+hpWYWSKotXd0qTV3bL5
# data H++gcnXAs2F4Nvmi0WfGGLbzAMeSVRRzH5AmX9KpZQhPGIDsZCp/7AERv0Xjf7jFhx9p8fDphVYF
# data aHWghd+XznTwFzHCGmMh5Y4/uOOvAwYebeOPe2hfZPR7ErXk+pPz3Y618T2QWy+OceK1dUtGK8J7
# data fbtk70g7tGiAppaboe0yY1UAvdNLU7hofdXxD889X7W24Zmogo6EjuMvTd0iQYuD3XijHWqajcc+
# data vQq/bzjBI0/O84ilhEe+Hg+s/wh6hqN3NWJm/x5st7R7VXZsZzYbOrP0wQHPHjfRXm4NMqbOv1Op
# data db59cPBk1rbNYTmDHNQBee5Q9uBYRAfIrF7oEDtmLpp2UOjQwvCHsl/THSZtDotw1/91a+d66J1f
# data J1aQ9qrKlu1y93XrRw8Gnuarx9D9J3a2P79udX/AV0stA31skOExH41Ni61yt236WdDczL/r7aBl
# data PsL9mWPTyLCn4KE3ncVJX5JGvJ9oq/H3sXbgDJ7H2LRVAT1HM3eneXfVamN1bvwx60QW3fQ02xbG
# data ZbeFucyMWhfYrKtMC0rLFj3Q8T/63vhBEM+DuPs+8ei3MiB+FP8ufzR/zOJAF20XC//y125JQKlc
# data +p7PirQUvHk+zTdtA96sfr59bXbDGFbAzaDxn19Z0i2gdzZ/XFEaaJw8CNqjBa81iYSwOFwSqa3W
# data +zhbbbWcWufKdkFLPRmFq6Xtnmk+VaPg8163ujX9Y6WkYdFZ0lLPE7AZlaSlD99F3Am+hez4PEBr
# data kQ9wmp4GzevdFFjjONNR+DSyl5oH3V7k+7r1Wp3t9J/MUQPoc8emx6BjI/Ki0I8IN38bjTM/zal6
# data 0VloXyC0L5DOyDItPgLHwQ53j7Y5T77U9Lur000apR9s8XHxr7JtcxkF/+rsM8nB+9EtAt/NCK8A
# data Aem5m5zORdqfvareJPpIp7Vk+0ia20dNezJd8YV82hO3xE2w6TyRt66oN90Lo7XkCntX+z/pzPN/
# data UuystWzuzGvj80ItzsLtog9u51p2CmfUkOea0B2WXUJ3XBFc7RaGVtE3SEs2g9qEPBcFu/kgMr1P
# data hPYXpz2xV+SJ/tbxPCi/fc5oLWo/nUUdUiay1X7dQGcxye+M0Kd+0TStJWmAzpI0qhAUaXs/1/nU
# data v25NqCUNNFPsjpw1B9x/dV/uqWF3NhAhIzwQOL7Bt5khX9cBoz2A0R6H2+w9PJoZG5smqc2FJhub
# data 4brpeOcvmt3qRrKdYQ3O2jetY17TXYoR939aDvSx66170+r1ep2oj64k8INbjk025E0rQQ0HXPHH
# data vWl9+QqR5Qh4nGFC1pnzOdR73OrIe8ezbUYf9m+jde5nU+V1M+Mx8BatkQOKBexNNo5NYB1O2pfa
# data nYgHBYIA5uNZgd1uOuQTT/t8oOogtGhPvQJteVag4w0he91sn/ymdf1rGpsToROHh/Yj//69x317
# data 5xc6Gqn00AU90SRffpJvG8s6DhLctcvXBdq0OTnNuRWMt+0CHHa+aU1+XR2YEdDy423j9Cf7F8AL
# data uCSxKvYum8za7Llu5v+At/bGshkBusDJ1reSHXa/aZ352n4/GdmivW3pexnYtqI+0FUrq3YYDo4P
# data ZAYK9l8IzG4IaGYEZFiVzqbNOXsQe9soqCoJCGT5+5nh8C9Lx2NMBwLzG46LNr+LoIpu8otpa3dZ
# data uzabABXL35nEfmFkBv1i5BeRYfYNZJDNfv+Ah24btLxCpuhDuWMV49FN3r2IX9Vfzgg/A8pftZBK
# data XhHxfqbtK39ipDrRLNkInNpSSffAHdVQjh8YdYu9bnFGXgSvYW9TISjfxPojRqd2e90sKLhucct9
# data 0/rrK2/kCJ/oDN6uujlpp7ycdaVpp70cdI4tfH5MoPJH2lIka915qwdGmbxnaunuzJjAlhsbLcSX
# data GVfIDgPC6XS30RfxwD0fg3EO4g8zWtrsZeho6dcbI2bwx60KYAbwt1MfUGohnTdaeMJC9o5xGKus
# data 8md50AZhmrCKzqVve0U8W3Uu8Pj5yCHsSmkuT/Ls8tpbb7wx1Sj6ODbx0GbljWBgeSE7CFrd1Vxn
# data nJtW4F2J/HS/96mOXvff6Mr1etXYhTs3GDvPsD9lV9R5wKoAil5LzY5NhM9jYwI3cm3x8163PjLx
# data iwahVcaDn7fdeJjdCf6uG01IVxw8HFdGcXObfgK2E9DxdWu+ya2GEYZSDqUvROQyAfw+Yt/eav5b
# data WOXHzUE0/n2zZgJL9y14t/uxtty9we181sf/npZ4OzcMZf1gU84NQi5GXGR6i6i0RT/uXjKy7Nu6
# data 74yLkOv2YEsr37Q6vx6Alt60zoJterJH+rxufWE6IPpAe2BYNkWDW17AY+akO6RNc7J1JkFLCa9T
# data E08wFPwUWI5Mbm/d207r8Lg4BDmqiWa7jNCLw3GqTwK2J5tZ6YpnX5sETcTeugKifeU+04al6/jU
# data i1xbzH/+6xKyg8kjRcPYHxElh3CxGzFlQtM8uTyinzaKdWpyELxpDXgzmuWztJ1uVe2tBe3qmtHc
# data jEd7a1478fxTO5G19uGDOPBX5Fx8TutIEVMoGEPy8kQCrZv6dWuGKZ39lzGSpX5i6QEuJ5tGZXHq
# data +cDPXrVqHwshjU64pmsmC1hBSx/7Uawva9PSx2FoRXtrz1fTqYSev1jV3tr5FfVooWV0D5njKxtc
# data h+DK5pUPLOK2lo7kVWvJYzVk54MrOjug09K9PO2t7W/eZvzkXV+UZ2SgHXvqxe+fuKCHwpUDIKtB
# data JXvdi9iBO1+3sqYB7F53cck3sBpkjyZEsF44HAewncs6eawKIHlpAR7QnVx7XnO3NmEN5aOzydlT
# data oEUfaJPywiNN5N2qU6aFez/T7UT2QeMqF+2r1vuPO7WIeIxaCiui8ZxH1ShLNx83uz9/bkUGkO3V
# data qSXYEZmAo29HP1KWDOA1331JZyJrLUQY+GS2slDUV4usQBj0wrzkhyfV/syAQhF/+2Vdj8KgJzX8
# data 714YxxSKanQ9C8VP6qVfv8hFFH1at9cS60O8y3WCu4UWHq7+0PHz7liEXr4e+OtIBtA9EbQ3XnPp
# data S0Eu8SzQvWrd+ZjOnPPVNrl0Ha+XzYc/B4NbbXNCWEf3V61vHjEsL/e25aYdP20iMMmmSJTWR82t
# data +D0jyqtPL3ucGfp1R9RNmh+kLz95x3JhKA6HXiwPvUme+S5Jwxg3sk7cGBe8tO7FjKugc6/tfwdD
# data kvLHtrmvWgMea5Hz2OaHsJ2e/KcbDpG9WzcL0z9TFGsZ0JmHq1ZkhkknOj0vUtL92S8DrpsdPnZ8
# data /uuqlQH9wedoi6D/0KrxaC/7EdBK6220337HMrkXL39lgOP+V62fP7pjGdsrg6Wz8a9a19E99jpB
# data oeTZMf/LT+z4dNdct4paLoP2Sr9jce4VzNVTPLLjZhCE6Qw7mgWKkfZWwRuK0aT5g3S6M60hk5c/
# data kQ1hZ2I8h4ECkaDg0iPvNCfo75iaAuDvbLZbDbLnyM8C7ljqPb1ZuoeN46zwV4OgaNYLuejyExve
# data 4edXxxyYlCea+uLf5Xcs+W5WOn24zwIsAkWb3Xy4O725z2DE484aNzq2V62duTuvM+5YFrnRsj1X
# data Dk/PYMEnN9DM68w67qBPXj10LOSzNrn0+aF0myJo1I2i3ge8fZ+6Zd6xjO/o8wWXu+9GD8M67jx6
# data CAx8GuPQCdrUt+Ne48M7lu5uzrnW0u8o2bs55q4M4OW/QqZN+6GzJS81dyzPPnDsqPXtQ8ci2vZj
# data DdWWvzV0t7YDN4byh9bdzg55xMMRvXz9gXVshzhabDMYD6e8ToXe3F7KWRzf52VQFBA98u+333vq
# data i3HlozgkePmK1s/KoKVXrS8feqfFVHniasQjHkt3qg4oZ0YPZafjzpWH0yGxS5YCbhc7aY7KsMru
# data 7kM/1qmlD3nV+uvDIJZK8VXrLw8FRd9Z5KMcivrUOBVdbaG7u+3yyYA7loFDnJ6fWfKdOYoBZ+yo
# data dfGah/0trPnNoh5FvBtedKogHt/h2t7oze1jZMFVyzHe/pcBjs+vpFFt/euhza6JboGsYMcB1vH5
# data zcWTWf4Ox7vBrKBgNHsII7r+6usaftFJEWnukx5mEVQIoWuvWns+pHr5REvt5/LD0axdE3G0+rSz
# data 4MAdrWB/RGD3W6Gwi1q8Wa7Z8W7VKyKQrmDUBtpoJ7AfdKxguLLHmxztVvUb6fXNzRB4iumszd4A
# data tOzzkHg4WOx88gyO7owP7ffFA2DBkK5pkzxvNhCvtc/synkFk915bQwfGftixNdPBXmv9JSfH2Gk
# data 3XtapXuZ26M+PJ3xgM2OcQUGvuph1ebT3E7tgvJabg/JcWi+qQff3Sr7Yu5zEIVo52aPTk9+69qZ
# data tee0OP/BWx3Oz7AvzBX5Ptme0Zll7mYimwRiPOC3tE/uxSrZSy1C12fazbCC4nFlTTzmutnxeAq7
# data OmAH22k7/7nNp/znDkvstzvn2RdJLYI+9nn2rMt22NdDHjupd6d8l4IMkd0NN9Ylj1Lpwunt5XTn
# data IvvCPJFedxttEQ+bPPs8haGWlRkZj055iwzEO15rU+jN8oBiiOVeHqiz53YXGcp4hbYFIW4FoHVY
# data Rm9IZSOkMjajG5WKkxBo5YW4wHW7S96b1pUvS2qoxv7ygMfeNruM+qZ3tqjh2ZdlbrEFbkLw6nKZ
# data G+uF1lUv6VxyTVkn9LD22cpy5yKPunxOl6c+Ky9zKHIq7Oa/9tna8uONvKLRrG1BAHqw2dsroL31
# data SBt9s7isRM/LH83N9Pybu5NXtl/vzNG7teyOZV53q802Iy9X0tW3jrIJ5Rgtbd//Ps8W9uxNP1FB
# data Rkx9tqSM9h9Twytw4vbqzy2zLToA20wpo7Y49oF9Id3B/FF5tzSht0DXtWMVx34Hretdbr+fWkP0
# data A1vOTj3KhQNoOZLTj77li/tO4KzW0NTD8CLIqh87m6yY4ZTXon8SZNW0jdxu8+/KH3eUM5re4goD
# data XLmht9JbqKEejgyQPFu7uNOT3xd9i+j3VevkB3/NuDdd8kyj/McrM8092jtXkQGIozvzCuiq2zbu
# data M2ez0x0KnQroeB39M3XEO1f3c5CVP5Edu99vdFAp4sqLEevcq7MpDIFuUE+x9SXduZtSgQzD+0+d
# data VW63tRSLbhrfSkXQRv3MGh3lT86pf/SqnNvFfqP8c/1wjxN445D+QkdfzlxfbWURhusW4YHrlu4H
# data uulvW+wPjGLp7sV53G7GxaeGD6CoUdZEEWTqs/yT1LPR5/ncc8UpXkFaX1voDNWVrdy9yFPtreve
# data o37ky3hjFyBsb9YR1tG3ybHIl36aw8IXvmpd1cRng6vsmwhD3Jm7jos8qrpYmE7AHk+Llo5T6G3f
# data 4Meuffavsi4dGuAXOBVabc86wvqimxwLRH2pvty9f7aRInxoE0X4tS96ggZRnU1BKOu0nz/qtsXz
# data gP12m7zixrfcmg9K1TrePm+WemMqqd7gU4JucRDf3Yo1S8GdON3CIGtp+X3iGa7NCJTdIi18+yuB
# data 9rf8gSGFgXHa/HdrXdQOuzaVNtnzcmGD/JMYla0Xxj0KrR/lPl/wd+kYlvskTR/h0NG6buBIYWDr
# data zX5sxLteJzaRGv5HsiDbjvLoppKqkA4axt4PDuKz1pr90NdATn7/LqXW9H3p6cC1L74p9eZs6frJ
# data 9lZdHWSpOWG0ye+HXq7fGpXGjOGpR1u6CLvaPP/pS6N90W96LXvEaB39JE5yZeXtrcdrndgfoAfd
# data L6/UU71waFw1kpA5C/ikN848nL8dQcjO+Xyixtkd53V7eeSr4YT7jPHnOE7j+lsfQtJwDscxfRgh
# data H+HwwnUjzo+GWc83cdzA8YcXIWdwXoVzIY6+tP4cPvmqkEeKPQlZP5SQeJxn4JhVwCM/4dyMYzeO
# data aBwKHAE45iXzyRH6JdW4Hj+YEJeBhAhwLB1EiBpHEg4FjnWVzWdtWf6IDZWdWnxc5rNlbNdiOt98
# data CUcZjn0mPtmMwwaxux3NYnwFlYumkd1l7Agx4/F5gG2Lvc1XluxR9ajr+qU76/eE4RejfhYOMsCH
# data ZZobX9F8zENs7y5kUf+516evWmfdp2t6ghZ7u5EcVvHu28Cirmuv9nHx/va2i7vt8+Gfuox/1brD
# data TFcfK0TON7qL7cYu7Pd5QHdEs1S37+PJWe1x0Qudd1pRlbu3W4PQe2cD407cY2ElomaGt7bjTLwO
# data 6nrAXoh3E7LCYuRaGQo+iZ9NiO1ALv+d5sweEh+a8Wvl5wEE8aUNS6nu9Yrfz+Y3N/hnvrJQLfDi
# data Y/zRdPwbfjTzhzT0Xt3P2fv5zd1BnVo629NPDXQJmEiR2kw87OH1qbX6eOu12yS+7NqACdQmzW7A
# data QTL0N92mGZ1anB1mopdVAUxzNbij091C/aRJ1c8vrf3u5roZDJ7Zlx/kMpwxoOVT1GnQ0dxW8Mqa
# data wV0wf+x2XmSnXdWBnJVmuwBS8zH7s2XRAYpQMrMtO70K2YnPcGD2GU2hhfGh6F2hmZRG9wF80IEf
# data lPdTzFPcLol4N+vvnhfZaEezPTsim57s0z487/DbiqBjLTxH66d6YJPg+yxdbWB+g62F59zvVjgL
# data Cu/uBy2w/L7R/dzYbqxw6Astj/2xDxlg691lkfPtSWn3vB10q9M03ra6urSNk/jwYPy+94au4Pp/
# data Y7KlsZyJqKcErO7XqeUqj+Yu1aLgd7nLJM6Op1b4iju1XHP0DaJa9OtyxMt0V1//kCo64mEmmrkM
# data M54XnfuReIxZpDN+3MGbfibuk1sVazhN+4Er9aowL3BK867idg5xnznpXHHdQjR9BnjNELJzF9Is
# data 41vT0IUCLoZdampagOyb9EYM3b2hF0vlOcdEZUYjN0ZIY7driHEfGULgD2gvv3O9BFW4BV3oRWm4
# data a/IJsAvwNXa18PpqhmZSD95301BBA8/Cn8z/eLWR50lXnw5BN88k8onJg5BzNQKyA/qZ5k6IHGUR
# data DmchIddyecRxACETcf8lzqU4MtWbRNZdrF+kSp6dW6M1f+jR+ayAdW5jxoRW9QLCb35zL5V+uvWQ
# data nB9AhPcSO1/Umvt01Sxob3WwtBitcySd2E2VH7D92NsW2WW6HtpLx5+jrLlsth+MN8d0L8xQXFXw
# data lf7KtzOXWrNDVz6i1YMa4kGEHgrrXdFCmmdc1ijVxPunBkQBA5R0VW8AXT/9t+bw/7r7H+1PlmDN
# data BS57vKWh7zZpDs6mszKfBdg8d122f6ZNUw6docnbN5Pua+PfPRGYxL2DiL6O7jD7ydzj0DNdJHuo
# data yZHH7Ghr/eUxU5ghatLxi6JYfpMjaWtd9JjPRsP/9mKJ9x0d0+wNfP/tV16RoCXYQXCqnP3Rkl1V
# data A/wqx8ErcmphnOtaGNcCINhWHFct2V8Q0M4rlDS7uTghg6nH0yvAPJc2pxGu111a7F3EFkF9ObdK
# data Z33Ht/ka6l+B33Bz/3Rm9wJQ3ub8xH70/uBuAVQO8fIC+a/y3onRicTDQxVmDO0tQEYQU5EyY1VA
# data tps0Vum9QJuE2DS0wj9N1DcRV7MraNS3FFfTK6Rp9E5AhUcqjV99K5QLGXf3RLp2xxspaBgkV8nH
# data Gfnqw03ODPGuepneIrkf0uUmx+2pz8ZUZM4l3qN03QupVC+bXZbzkvyTMpOuJnU1Hk7t5j21dXgF
# data M4YZeThx7TPHioCZxJ1Sf1TurqJ0gxefXjXzlvcC5YWJvyZaDNZ2rpm7Lz+kuqfySFYmPzLsEdmD
# data iqcGrdkVGsJqicdh5T3DaEjVlpOqw7JuRv80Aj4vBP13y/tiZHS0v5UXA6dUuPql/J6aju1GuWCk
# data QEt7uCeXxi4zdi8q6sN4v9AJoQtFcT7edC2/fQzj8djIbxE6XrV0rwSF6a7XSztksRFHz5lu7hz/
# data x1y1CC5/BF7bep3VdZmeFmAf0CVoZUBbq5zu6dApwc0TOsaDN1KZaN+gkh82/rGVR8LPCUj3eD6J
# data juOTeWcFpDiWT+y38EjAGQH5NYZPeDgP62f1Iz3Y3Mpe+8nI0N/6sfyFAjabrQMnGC+6mu+/sE40
# data WOvRn65kImcaWSvqpaPexeHpn26dxwia+M72qcRzss6hjeeuD3bbS8d1wE2ceDTYX54pn6kgws6c
# data 96Gf3Kcrgr/rnhszFzLeP//OjBHsoLKx32G3g9/EH+eww77UrWDnONvtOzD6LTgOpyh78fIEJ212
# data u37X3moLb/IfnTzsZ2NwPzduncba8u9mZgldZbTT8T1XaN08iDu/zcG/d+IXxhro+2xtTQsPNrpD
# data w/ds1h1usnOs5cr7NbUtDq6+zTn0c/6CUGSMwd3TAsYHUL6e4bJQcbpguG/ztHQ3yM7eu8dNt6J9
# data ou437liGdXcctDLAJaBXgM1dmzbis1V0oMWH2GnhfyYdbvHhOXg9vUWpu2bZTM4buXWoAdk+ba22
# data j4gHHe81i7PmsEqRcjhlkZHveayDJkfQlA6aBK57dU9hTXVuN+KSvPbo4FNGJnrlceclXtt0MWlq
# data 7806ZvhG3TVEhhuMv/UReK/T3bEcuPoqwK7J2aUvvLgS6HZeQzUzrWIfNNOlhXGhlvdpRb8OW5zH
# data 3af3UiqY4XTXxzWLQCMHPXSv0a99bGDV0RU/Tv8p6C1PvB7yhts3EE/7hmuWRZqZxh+gyS/dfotL
# data RRuBsGzam18F8RAMd9O5Fe7oY+/V/aZb4W5RtxtfTncclBZgG9CZ4xffo1JE17g5fnkfavFhHIZy
# data /BpzzZLt099YOzOUrQ1aHdAfvY5n21ofcZ/fL9BQWbCQxd4+9sN73twn6glJfH1F0uzo8irAtsmZ
# data V4zWXdrImJ2BhzlpdLVK423rPseDHN2vWTSE+ta21itcjmkutx/eh5PrWrSm+ac1UhzAY5Hro0V+
# data N65FvhNtsc/BFh87h5FPb9kMj9MyHtcs63y+MhDvl9oXRvBTCD7zF4JzF8uptJJwdaE8Jo3iwpny
# data GaxgeG+dVZdmcH32uLFuOnp0dCui3HED/Y5tvDEcd3jvtOkt/aP/SqGS7W60cmqzDw9SyylfNt3B
# data fdk7GVkz58/Lr1mWalYZFgWFstbRzuLuLy4XDD+ioxzMNM4J8uKeTOn4xoECI/HYw7V9LyXOUNti
# data 6zpVp5geyir+kT/XRnA5fzgiSow81yfIEDOdUuZW4OaRFsAkkgGixIzEK4mOpVlyZtBX8suW7BDS
# data 7NdOP22t1zkWTHsyn/fVk7FdtyNaYzwymxk+bWWwwanA/8kI0ZUXPortoie6ixYf4WivR7pHxtoW
# data O9cpOv/pdu7+76gwcNlSp/Kdlp0+FGfty92KnPMo3S55rnmd8gQtO/m8vM4nr5sdw7uZ+cTxJMUR
# data ih7Gv+1r1ll2Esq3h6eo7U99Jq+gdrf2mf7UMIx12LteznCfo4+tuKmvbbF31esG4+ngd0+P4Okl
# data 7bd6jyDar5XH0CxYeD733tPyej1pKDktIJ0/RC6Fcz8c96sEZCeO5j7IkXAW4+iHIxTlJ5UCYovz
# data EZx9cDRXCMjm3oS44XDEsRNle5xHR/CJC6539yKkpFxAgnHeiHNvnM+4Wff789M2VRLvz7W2bEDf
# data D1hmEBHa3l2LLKO/99JbyEEmra5ygB9yPOkwnN+UxZ+jFVgYZ2acv2XgrO7cd0M81pGhzg12Hg4e
# data e0UxuhlBTlym2taqxdikiOXbWjOaeniKdQFBti1OhD75ocnRk9X5BfHzaekGMqSpuqlBtlzp2/sC
# data 9nKdXVGftJPIZDvn0tmOzGrkpRpu3qh6OtqLbjrgOfimL67CcTXgJp1LeloV+MRnyuUndi6zXlyf
# data 9f2L72cRd2orDnfL2kjl6Sata6eb1E7ofMLcKlw5lTfxSR2kSm3owS26J9ka101/sr9jx9G/LPIB
# data T27ZtjgwFFcM94NYO8TGba137/vhqh5Xv993GP6Xzj6ffi/Hba3d8zOLFzYTv9et6Yi0f9Y67PXE
# data e4ImxvPfyN18Jv16muf17c1/WZJGfY34dzr4PxHHPBwLOmThymbPPPVc+VkG/YxnKckjHswO27zI
# data Kuv3fvykYQrptyC9bg1pp/NL32s+m0kG3rE8q1KcIoUH2baAePqtQ5pedw8OI80XNW2t398nw5wR
# data D9k1MwwfETsz1pP7tqEKTaaF5NLv+mlvfc19/88xDf2ukJsWIqQ0T7zvOIBP12+9b+no6vQe+j0u
# data GO/Y+7bc51O3cbuDfJtLNS/tfFsOa+Km008mxs1M7JcWQJ6fW7Qakqy/L2lOckAUYB85k787gQ1k
# data WYzquqXzAV4eGX6zgX6uvfPtm/RbXRxt6fclONLv6SkNpF7Nj/scxYO/6ex1aWCalvmIfo/QGRFz
# data e3bg3d9um/lzaP+hWqaIfsLVL4h90klx+Ukv3nWzIKaP2qHN5u+VATYt7eP5aHXizBPPz638EX3z
# data thcESJ4kjLn6YoE/s6M/2++uHyu530dImke182hLq2b1tTvl0OTIuLChrGObYCzlxWVzKDuApXpc
# data iyu6z80eLcPmzUwRbZl+OoTf5rT65u+gSwVNrbS9S1czlXSFcdvrVsmbSJYMcHp+bvVZEf+2coRt
# data C2P79HbPmYT7rHJba5rZ+v01emMt9znmpIqDrNLI0fPpnL5Mm41PD9YRmVhb6yrzKuiN4w4e97n5
# data Ef/ik9Kv+OTWH+3tm3F2x9H5K+vnJzPUNCvKqPJNDa65q84W2d26YSb8/GntnvkNl0+Tm50vMshk
# data lMiOeOqu6uDYztb1Yz8Bu16dUdkfmZHw8g9V/ogTQ3U2qWefk6niX+f25SfOr/JRd2Ovm8kaR3Di
# data nLpyGrVdT5bHrXunJz42CtQ/AcVdh3/0u9vguX3hoUcB88bTLMu2zabZto3vT1o6uwgDLpt5XQVN
# data Ljy7xCuII64gMkHMqrn1m22bs78nG51KvJxbGF5VQ1yic5ut8l4kv802GVkJv6Tho140Cy1pWCbX
# data B1v7ZTyUiehlXK2RtLRP9jnL9yEDaaQtuS/oR23+cEuijei+i4DuwXW5dbjlY8HhlgiezfAA3Dvc
# data 4sfPb6BPmVs23oKb6wL/1BGhs9znIo0BfMCX8eBkD/ay2iNVWqVx63bjJ7ONT/60tJp76g+RYerl
# data 4y8eVvfpnSeyvaVUu0HvS0z0SQv1jT7jO9blt4sE7IbKQTc2sT3ZTi18O49Ud7W06kcz4UWxuZDK
# data Ei7i4GadtnVTd7M4+bixsZ5bLHyfrlrG3bpmUwebb9LdhPYxTvGBt28q1d2q/lKTAQUyIvzTiFzO
# data ng387RZtmXjP1tK2/bi2dTevno4Fnrt7f6Qd6T1WqwAOdfP66mY372s3eYdCLR4+vQM6TyMN/RlC
# data 1ra3t789PP6r/N9Ht/96HkKsZVfcX4LrTh5Wyuko2ltjQf1B7Sbj1dM7jHSE9j5nQLONQ1Vg+o1O
# data LfaOyDbtw1inFlsnj1Q/lo7BjxsDHcHUF4sqrp6mn/ame/ZuBj7UBbPMifZW+3ZuLrpiQCpTdPh5
# data pCi9+s/UT6tPPycLh3E7ssm7ebG1zyQVa71/PV3cwAzaYnEWet0UnPRi+Sfc2Jet2sdeLMNx2JFr
# data b2LFd+xMo4PHfqOjx94OWi8b7RHtOHvsMtLWpzRcdG8Y8Njj5xt82prPFkunzlssLsKfjLzmqbyr
# data Tzd0ETVreNWoaXcjsXkqw0OtTkLU7HzVSD9re/WpnU/1c81Uv2YNQ/d/3eX/+mORM2meSpTNrnwB
# data 16a8eS0fbaJdV7zZyecYnbvwY4YEqDVs37v0+7UOi7xvvWz96jH9Zi0btX/NL7DwAazVxm2afG2Y
# data W19bui/yzi4SfPDzTYvAlxn7Nf7etNjLyYg/dMDz4LnqwyIHtHHksbfaRt0nzqbJ34bWN/5ErYrm
# data ea6sgNWamW4ZldRr7NBcVReIfG9w3+bx2t1zku4nMyOVvHjz0b9f1CUz41TyofAY47V/qbeLht9Q
# data pGbUvZWg983Lp909x2j7ew64hXc8Yj15LQyTKDfqiPck7T202uMGb7SQVcjbWw++XuY5VnugBeln
# data cwPvt9Nu3h432Zf8p+5ezh2fJ2yrotbC2f4GavutRg91NPp8eqOPOjLW3fM7nVLtxZI9/AFxfYWs
# data Cm1uf22t7e7FaEd63qF0dzuBt2LUXxhxfcixRcB/CWvKE+luvmzt+5h6rXTWHp5AyN6ykAPtreGv
# data +ZwGTrR08/lNcOnnnyyCA/QTfg90eJc5rE6Upxvd1aHq20Y+Wp1r3d/l1x/2nlEpYMl2IKrGX+3H
# data RvcVyXvTb6d6bdNv0W+Uk93aKTXEO4DjQ+CPzEdOd+lV4o2ZoF4J6t1ebxCJtcM8I3W0ftsb6nE6
# data a0dzvog0h1iI50yupUdvrC3d0dGR3TYO5bS6D7R6Evf8D+753Cra+uh3rZtfTfT05lr+4c1PHE8e
# data c38LRDWcpG+9uiA6QznmwYxWyJdUJaZur/lDPZR1A/qra95iP31OvJvRs9sA+KwxvRNbjG9x+YHR
# data 10t+s/ks/RRGZmV3tFnw5meO0k+0TehHcoPuJzr6yt0zQLvaU9DADPnM42NtjGffhoXqCaybbuTd
# data JrUnWyDqc6O9dccr0nyHL2CHebo1xHkLtS9b2Ud0f28qt8O3SODwEzMqVX4S+NGo88ZbdBz3ftwm
# data +lDrxE5kBQMQ0+xub815xa9svuiNUTYYUzFe3pA4D3dulx3Z097q3k6f0hK3m8l3pYHqm55D9EXT
# data ms9aP3nmDCwhg3IqaYYb2MzYfFYnYOnut6Gs5NnXi1+2ej7yot8rEkj3ql4388Oum23C7HYxpzzZ
# data a2aSgoysS3vrEsgGV0yX3ygHXN7wiupETrqfLJtHcfPxAQfUzHjrzIUDKLJ+Xp7AjvwxPh9tpnpJ
# data 9RW1z1lnlu5DJ145lc7cukB/LXMKPTK0Z0+W2cHbgb7d7Xa0t9Lvgur8m23Rkhra3y+vbYtm1vCK
# data DotsdXb5//Rk9X1vz3TvrbCKjokMeNlae5GW6U4Pig8xDtL7uiXj6Z7cdDt2O0s5kx3oc9ttsG0b
# data w2xSM95eutmpZLjtr4PvCtpskyYHqNRkuPA3G/h0xAOrJgXEqskwt99KAh/f/pV+vs27STcdmDzn
# data 4a9mfreY3vmiezoeO15tHxCEu+Qh8fxNRz872LwBlI21Xi06m13pstd5X6cqMnCY3FQVoP69igwH
# data P0Z8oGW88xu2izY3MAPJwM43ER3adsq/brblq1myE7IJ4O9sbx35yq2GX+Qtt69c9JbDDT5nu7P0
# data m95yKkMdQu/rFvenIxywXdTnV/q5ZRpTU9l311IpMcxGNd/LRUdy1azOzO/K34WW/dEXJG4b1t7a
# data 3vaWky+N7a3ldYsQT3zIZldSn3jm5bqnMQ7O+6T3tUv6Q+7Zo/JpH3Sv7nBn7vMK1j6IbwbXhxbt
# data U9r5eegjHH2MQR9j2luvt/1DffNZO7Yfm4f2h7VzLY20Uht2X7tsmM7Ng99GFmWqBd6DaWtjG3sr
# data +k3xEt6coOZVuCPq7hUAi3ogaJnO79TEFwgsvrEvW8sfCFhH+v05J5hdg+QvW20f8Fmh2qeGKXSv
# data 6prWtWaMvNs/2tnwsvVZ3cvWgPqXrZ/Xu5whZzMq+aWhFkEfZsfL1sEPeJVxFkETv3LRNJczPnhm
# data s5eTlWdvrQASXvCg0wzqi1eBil+bBGxalW3pUJa+aU/7ZPuiTsYDIYc5Pr60FaoHL4yzXJD3wovz
# data hS9b2+sQI3dce9T/c70W153P7kQbGZWOrJK7S3a+bP2riVdJ41/6ldgz+tk3LJp2uXlgerbI90nP
# data 9C4iuoOLanvVy/Qnh5r4/Kst/fmCQ7wmfjf6DRj7WdJQ8ZRoKpu+WEsaRE08nmfDgaYvFlU2pb9X
# data TkfZ772yH8rMe2UG5S8Wvve+HO+/V05H2e+9sh/KzHtlBuUvEt57Pxjvv1dOR9nvvbIfysx7ZQbl
# data LyTvve+L998rp6Ps917ZD2XmvTKD8hdT33vfB++/V05H2e+9sh/KzHtlBuUvRr73vhDvv1dOR9nv
# data vbIfysx7ZQblL/q/935nvP9eOR1lv/fKfigz75UZlL9wfe99gvffK6ej7Pde2Q9l5r0yQzqzi6bB
# data yoR0ZYpqypWW/jzhS17zomn2XKxCmpNqyFCLln8WtvrmosnWFzb99GATnwGa0n9DSfOUdM19xnl6
# data Q5BoRj/S3D+dT6Y3+Is2QQ/7cXrokV79MvMJWm8+gH5pD4IDpInXFXpI9nToYTWnh75NhHg2HG76
# data Ykk1p4dvy+ko+71X9kOZea/MoEz18N37ympOD9+9j7Lfe2U/lJn3ygzKVA/fvS+t5vTw3fso+71X
# data 9kOZea/MoEz18N37/tWcHr57H2W/98p+KDPvlRmUqR6+e39MNaeH795H2e+9sh/KzHtlBmWqh+/e
# data 96jm9PDd+yj7vVf2Q5l5r8ygTPXw3fvdqjk9fPc+yn7vlf1QZt4rMyhTPXz3Pr+a08N376Ps917Z
# data D2XmvTLDp3n29AZf0aJpxfffXo1vIEJBg+T+g0X0kyb/6Cet6wEdtdYinl83LGwmvhfovIwvaXa+
# data QIY+4/T1zH/pK++spNmevGx9ZOJdpN8pT79Pnv4vzZ/Q/1sCh1PHuXPHeXDHeVzHmd9xtu04d+84
# data u3ScO3WcB3Wcu3acPTvOvI6zW8fZoePs2HF++2/ySNX8KbT/xPmLJuF8T7OBmIvOEdPpaqLflknM
# data BReIfks6MWy6RIwFl0jjxUqUM0lj3X7SeGEDMeWW4Z1cHNvJ/OWEJM9LVNJ21amLVUu483DuYmFy
# data cqoyNXEefWbYc8CwZT8h+vJ8w+4anLfuN+Zk41x00VRxihDj6SPcOaHjRkLHDcPuSsOpzai38YSx
# data +ADq7T3InfUZZdzZsHG3eX/127Mx8xRX+/1y0en/UTbvKXmvfHTf/3yevd5QdomW9XtKuJbMJ/ON
# data GzLRb+Yp00ENpeM0KhHwoc58KN/6smHbDu7CuPOs6fh6fc5xwl3rL1bhXLiOGHM26I+csdal15WX
# data rNfgpf7UHkL5yZ0HLSNEkTovlR4TBy1xGJTkoM/bqc87Yf3rQG8tcUheNm+eA6EPByWBntPpRJ+7
# data FXI7T4xbK/XFtWhjeWoSHQP9L9UXJM7n/g/y2eEYy/7qxppcY129Pjeb3ktattj6X77TuqlLuf+s
# data /J5mE9HXnAFteaZL29F+/YG3l8RYVkYGQa5L1ar51robyZKFC1Lo+0tUiYuVakISFy9NXbKUkMWJ
# data C5IWzidEqcYd8o8uCOcvW5KqFIJC1ULy/v2OO/qLu0CmvvwIpSkxhZgu1lnJpv9/yrzElfSdxHmK
# data ZfPpWaFMUiWnqFPnzJ03f8HCRZ8uXrJ02fIVaStX+Yn8AwLZadODZsycNVssCQ4JlcrCwiMio6J9
# data Ro0eM3bcRx+PnzBiOG1LCVYtspJIhCOGJ3BnPBm0ZAQdKsaYTpQLkzgeJiUuTaRnKPeyeUspz+ar
# data 5qkWpCzFuFOXJCxarFqeqloBe0ict0TF1V+i5uhdlpRKB0ulogBfVqQm0Ve4dpXoZP6isYkjxvqM
# data GE3o8yWqsMXzuHPCssWc7SgSlXOXLQrjCtZr65N3uiIKJ//vEf+/ufQPL8D39xSN9km1jJ6HD1+w
# data bL5CtXj48sTFqYkLllKeDBrhtWTQMo491usl1mvDqdOor0xUqlXD5y1cCDqhF0utg6d00jog9f9X
# data HR+0xJH2zynM8MQli4cnzluqWrwgcSnl7RqHTo5c/0tgYeiee4+rz2ny8CULly1IIv+U1YkLVqVy
# data 5fmqxSmqt+fhS9TLkpPn0XLH1fClianzaD1OasMXW7t7Wyb/8Oz/H46D3iRH6Bs6ttKSmmZtm2r0
# data cKqHlJGwv8a6o9Sq311foqCmP1IMHD1KjMd3EFPBfmLcdkl/4Az4Xr9Tv7Oqsb6QvL02FGfS+rnZ
# data uIbdNtRx58b6M/qj21Dn/HkrZu6sMdbvtp7PAxWNtRXvbM14ZieuDSUZuDZv2KLPPsedTYcvUgzL
# data Bj6cNmYeJ9x5ww4OHzlkBWhy4Pa2IWPdNn3WBdzfWmLakkvxf7Nh1xkO+im2oprpDAVkU0OBIWeL
# data Ib+C3tf8cw0/Adofvzc26/VfmjwcOwktTUT58cVisgbnK+dhv2uEVjcD0Ht3DUeFOu/uv7vG/Xua
# data zWgnm/OjqE/020sMeysb64/R/rlrveYk7X/fnsaGjSi+u9ZnUFw0F2Trj+4yNWRx19XvrvWnCowb
# data dumPN3DXJ/+5rj+gP3VMv20Td31Wf+qC9dqckdd44aI+t4herzturt3TcZ2RZzxz0nB4k/X+u2vD
# data 3q2mLYcNZ09Yrw3Hyq3X+ux8/aXz+i2c/mzMwbVpG+XlvNTlnC4rFy5QqgB5yoXLVYs5PLPqoali
# data lx6unZhOHDOlc3LeYCg/izZySq2+AOd6NGTYVWAs2UTfS1S+9R/QKTxGnUulxq0VnO6Zi+AnzTsO
# data GXPfyntT/bvrgBnm/AbTOcomxBcHjMWbrH8NxdmNteWwadO6C0JPaJy5Pg9vDKX1AlJXrVoppH8X
# data Cj1NOw+aKvaYNl4YitilxNSwAfaC18yHtxoK0P+0EYEjZo/4h3ONdXX6Iyf0B6g+63dWNF6gvvxI
# data oamh2Jx50XQsXV9cgnums+fpWKoPGk5D4NMCZ7/PejJNvXDJUqGncesmY261fkMFJcpwttRQfxJD
# data NdblNV7MI9MTF8wdvECxZNGk2QsV81Scvxo3ekGS9Z506WKVaqn1WsZ50VmqxPnUqcxWzVuYlKpM
# data tD7znL5sPoCno6HUtKFktr+Qqs2RE6azHC2G4hzQ23hxi2FDhiF7OxGvWpG6QGiuW2c6n2nIziWm
# data zTn4JSQ0caW1FX844nlceEaCOohZtnixakGSarG1GAAP7hmqmp+4BCir6iB4tM+ocUM7aHr7jJOF
# data dNncVOiZKXuH/tgRDpuquHgsQqVUL1HNs74yDV0mcjBMAt52E75w8YqOe0sSFxhqKSacOmLcVEZl
# data vqHUCKBqvJCur9ymP5FjxQWM07hzv6HsAB7rz1fpj5RCcJzeXEiHHpq3U9tsrK0FkOjL95rO7LU+
# data yzFv2Ez+seXhjRcyccd8rADPNuI3NnaZj8/oj0xbTxp2bzDtLOwov2dUhqxD+NXvLjaUHYJ2drBh
# data Fqxo6HB/f1n48FHjrDBnPrTdnJ5nPH1Jf/GE9Y6hasPbaIzSctJUBKkZT9SathykSpq1w7C3ApBj
# data fQL9flyPwTbW7Gy8WG3Yc4raSlFp44VNqGvYc06vAc212w179lC5Q+jV+ooaQw6nB42XKgzVFw3n
# data KFZR/mw7As0w1ucj3tZnrzcXXjIWXdCXZxN9Vom+praxZq/V3gCu0JrGC1tMFUf167cYMqvRlf74
# data dn1JPni24Yh+A3h2QH90AxcLHz0EtumPnASTSQe+FO2z2u3mYmu5/Jwhn/NRxSUwx8YLdAzIIcB0
# data GqFydYzbMoz7D3P3N+oPnzPWVlnvmzYdNW3irnO3GvYepZh1wFBcQvl2RIgRcPVzS/RZ6/T1+znd
# data B+V1ZRinOeNwY002tAFMMu+hXy8L37EeEEB1KbuGdPSFd4/n6o/VdGCN6Wyl0PP9+2/xhQpbs8Ws
# data 2c+9BxyBPm3g8PdwY20RetVXFhqKS437j1JpF64zXtoKvKZ1D+lrGhrrTnPjqQMLaN2GTH3tLsrV
# data 3C1cdI9n284ZM04aLlDQgyRgzwZOQTBuPXU2EDjcIzQeegMm4n6Z6Xi6adsJw7Zcjr7TB42Zxwzp
# data 9SAfWHbkOFpvrN1kVVNTxZmhnL9aj18jDQuIcVepafM608Yqqx+DQM1F6+h49u7gbgItDPnbuGf6
# data rDP6vNPWPA1SxhANBXSIFFq45zC6bKo7xoKLCEEMh46Z1++w6vZbq6JjqjJl7zPkHzUe53RTr9mv
# data 3waB67MqG2tP6Wu3eesvlePXdOlwhy0FzHjLe/227fpjGdD69687ar2LS4Z20HK88dJbawxQzV/I
# data jbuoyLz3kOFoIQKQjkfArrGwc8PZ8+ZTO8EwgMC7SMnaZ9Epw4UL1rhJX1Spz7rYWLPJsNsqqyO7
# data 9SfWczEX4pmOFucvGjNi9FCir1yvX1/E6SGVb3GlsSi/Qy9NuRcN1aWGzCxjXSlSauMh6oMNuemG
# data s1lvz++Gbr2gbnDTUY4NhoIzIJN0nDvqzZSF46E1dBvK2b/V0RlgdBdrEIecRMx1CCVKO6euHT4J
# data AGFVL/jmfENV5Tuu+Hxs5cr/YMb/qEOZ2iEYY+Z+6IohP0+//vxbcXBhAR4aS+o4wdMKZ8//v8f1
# data P56/exvvFe8x5hRRrANgbALMIzI0FBT+H1J/D8c7YLqxdidCBY5dRN+wx5APU9wK1dOXbPCG3eiP
# data ZeOXwkDFXm99zWnArbeVrd7GY3X6eg2VWm6m6WAJtMZbv22zIbvUcHjLP5ozhnqg8yVA53dsQvoL
# data rwLbHPp/0AOM4EDMalvGvPMddc5XUf3PQUxDdek4DEd/cQc3P7AfOm6drEA9Y1kBjR1LAU/WMAQg
# data BWIN57gYOD/HkHWcs039UToog2Yv9Iu2p9+x2Vh7nOpC9h5TNgLT0aNHWAeh3as923HVoL2kPa89
# data jb91ug7j0NZrL/6P59XaC9oq7UVdpi5DZ801jsProc8cDfIPCgk791t9wQbjOuQCxtyzxtxzpoNc
# data 3aPnzFmlC5cvtOoercw9hYOzmgjo1Tecbayv12edgtQAGNRuKrdB8NTx6Y8i6KX+35o8vE0ViL4k
# data vbFuJ8UDWFQ1beHCFrgzYCKNGXY21h0BNW/ddvaZxosn9MfKKW/TT6JmY+16bhwnzHXb8cvF2hr9
# data 8U0ImKyPiNUDwsMgeuwoGzQa9EMnbShOpm+w9lW+CWior6Zxv7H2kL4y31RRYUDQApboyy9QEyTm
# data nQVoBY4XXrexZr+1iH4gUISxb0vW5x3FiwconlXUm7JL9XlHKX0VNR0hztGLxowafS5kDi4ZqndZ
# data n3d4lR2bTJkXQbgha7N++yHC1aHqdHGHuYaGYoQGU8WbKOLBzovh+ythwBX6LXuQ7iBsJdQCsk9S
# data bmyopY5AX1UF+zMUIDzI6mDn+ykQMZ7K4fRyk6ni0jsLGT0OaonsFI6y8cJu467N+vMHERW8sxYg
# data g+FChfFkwVDaPrXVS+Xm9RwemfeUA59AHw2FgPh4bt6w1bT9pGnjsX98tDUFpjJBLriL+jdjdhUe
# data 0Zy4GuOlHCjg4kBIUL/ljJB6k7r15uLd73xKPXzZZlPuZmufVBXwt7gSfxEjQPkQy588qj9c2fEC
# data V3+7uYiz3SKM5iDHSy4WMTVcpGPIyunI37bk6St3UgzL3AwE4e4ZMg9YgwzTuXTDnhPWe3sr/3dc
# data SfEwZ5Ox7tD7EaW1XeNWKDCI0+fWWJWS3jtz0lRl9YvIW7bQv3VHO8aH/Kextoxep28De7h75r15
# data 5kO7ubx9K9WX8nP0+aVcUw7Ny/Zu0x+t1p860XEPEL2dKjteNpZRWzUW1xv3FkHXtlJ4Oc7l5hAG
# data +t1Qa7Vjarvry6wxKoZiVUb81W/faKrI4SKGt77RCuCmykxEyPReoWk3BkWBb18xetQ35FNTpIlM
# data zV7rbwdL3vk7asgXNPrywv96wBF08H/7HMOB7Zw0/1/P3/okqj2Z1f/dG/qrAy3ZNCfM3qK/tOf/
# data dMKNDXsNG49ghP/1Oo3XKs787zZhFhCC6Tykt/G/n1Kb3rGZRtLgFhdn0tlXayzRkE/N9lK2Ve//
# data d7tQKYT2jQ0HpQvncdiLYKYmF1HNf1U17kH/h/QXyulMbnmD9Wlw4uKlo6yXo0aNxO/oj7g2N28A
# data UJh3ZHf4AKgTh9aG0wUEeRKSAOoTLlGRXSiF/EzllVRpctfTxI2+D4iB3nA2Z8ypAc5wQao1Dtlz
# data FPERIooOHDBVpusv5gHsEC/RKojiG+sO6yu3U1gpOgRsbdBvpzEZgjHu/fz9slGjx0B2tVYxcai0
# data BfE2AuKj1dYYquiSKbvYULCPm3M5jNQJ1jRqwoSPrfxC7sSpIM1X9VvraCbEIT6HK8adpxtrkG7i
# data N13oSZ9Rh7CVdnThCML2oR08Tz9K59Ks2ZE+fQPUGRJCOkId9rpt1jp1tTRWK6LwS8vGrTn6bC7O
# data XL+Fzs8dyqKWU3mY6r5+Syb8orHgEmJYmjLV7uTi6i2oCvfzD+B+RB3ZibL/E20hM315Ooe21ncR
# data olZWcTH5ZnSmP5Vrzqqy6ncdVbmtdabz2x/jvR2b3wET7pgaijAqfU0dImZuihCYswnSQQ6HkfwX
# data XOHZFiruXM7Sd+wfjrBpAhVd5XZudqL2/6b0yHFTwz5Q+nZ2idMzU06tobgCVvJe7I6UFSEaUkno
# data XUdWfayYurRjxdbcmsNMDkussyH/BM1WEvXlOea9Bf+T6vfp43QqfROnnTT3W3/+bW5JVboW6n32
# data vZf/CVzpWLbnU9YhXkEaDuCkSFZz7P05ubeO9HQ19Sk12+gzLvKg3pi7eD+D+R9E/ncbVJ82HMQA
# data 38WahwwFe8x53DxB3TrjccQ6tf8lnP/VRlWpaRNCifNvy2XHzfnV+pJi/L4Nqeu30EgzO/dtLJRP
# data p8kQfJmr6v9H8E4NDcIe7YMEmIYq1kmKrBwEyOMMxfutwukQ73/TQfPHXWVIBynttXXmIs0/Cv4O
# data jkaMGmU4fcGUdYmz/WJrN1Z0MBadMew4ZYSlZF14v6P/a8zv+PTffOTqbkduqs89Y9LA4jYTGkzt
# data Ogo70ecXWbG1WF9+2HTpkhUTjbU11nsItQoucjlHpn49TfXhCmkWgmeGqv1vhQ5wQNy2O/efOSYa
# data Jr1LFtAtzMxcuP7/LYz349nGi+sN6xogY/OuBoRo/6UryJ32GXOrOX9cwsUAuEcxZQtdA6DQCu+8
# data odSw9bgnvVuWBfHNe/uu8dJGY+ZGLs/LAEmmhhoAH4WPbRigIbOGRrAXNuov7B36fp3/dxWKZ4gg
# data 6Mom58YIJRyJ2br0f3waQvmj3FwMGAbcQruXttLBVdG9+4b91cg7uNSDmM7sRxfUf1B0xrODGfri
# data 9dbUztrXFqS+NISj/mKfvmH94/rNhuJSw96jhqIz+o0HECpBHwFz/3DTcCgdmGDaTAnQb9pgoEEc
# data 9QUN6zlecQmZ4VCe4cJe3D9/npu/+C9bIIZdWY01BzloR65eYsjfZqxt4OitNGy6ZMpYbx0bksXG
# data C5XWa9OlSuoz9qGtXOAavddhj5yMqvXZlVbkeWt7XL7Dzflk05Dr2CVrPWt+aE7fQmOv3IuU2zkb
# data hJ4IN+msVMZhOq/HzRDQWnsPDaXvI362rgWYKo5a3Zl+fQEN0wynjxsObtcfKtFv28nh8OY9CCYN
# data pw9SeKR5i7WC1a+e2WS4VGy1HSNwP7MY2Qql5hL1zu/5+DNFNPG4ROeKTKfKKDxnb0dL+3bpj5yh
# data E1zbtpuLcyhkHDpmnT/P0l+sQmDG+fejhnPH6TrzdlMl9ZtnyxHnWxNPYw4MF7p2CjF7AWKCvR0x
# data u+HseS5LobEPDYTpvMbeozQQLLau818q5qYXzhiqNFZfc4LmOsU51pgDgQO3SMa1ZtQUIsU2nqAy
# data MWftgLUYi7KEhvWXOu4a0xu4RMxYuldftJGGwZSzG0Egmll/Xn/mBM1ZuAvOFhDp6PfkmbJrYLdW
# data f1lq0JTq69c1XjhkTQ3f1TmXZU3xOmRsXchAEgC9oC6DC7fBA3jnc/odu/W7Dlrjoa10OBcRiVzk
# data nm8uxS+3Tm/1huD7hSzD7rf5jXHrJv3GIn35NisfaCZ0qcBcvY9Y43+kpe/V+e+05X/Mc7zFsdpL
# data hkvr9DSbRktUCWgG9d+uiGtzZ4VhDw3irGG19V5JMZfr6bdlU4uF0h86hmDTmuhR/aQLLXsbkGpZ
# data YwSkiXh/8zlETshdO3J41DHldMR01pkda+YBDTSd3W19vu20NU5Y12DNSzrSSO4ZTPYsl1tlbuMA
# data yLBxoxVKDJvqqW+rK/in7tmTyKjeYRpyeSvfYHN0H0n+Vo6enZUIwN/OLdDZ9Y0lUDU6b/rOd1hn
# data U5AP0Fm6+pPEWLJJn7eFy++QRtE5htLGC8WmSzTXBAHvlkeoiRkvHUEYTIj/snlLly1+u0K0cHnH
# data lWfwsiXqt0stUroG/t4akrFhv+HiBvOeOjrenBPWcNxcUEp5DYvRF0Ix4A4Nexus2Pp2jcBq71ZZ
# data ZZ/Ul1cbNLsQxegvaWAASA65ce85A6ymb+3ksN2UsduQnW+NRXOzaXxQXmzNWTMotkH76jUdWEcD
# data KU5mxqO79UUX6bzLUVNDMR0wRwTn00yZB/UXjxl2b+6YHziWTu0vq8SwqYGjAMGCqbxjwpDOf14s
# data R5j4f/lSLgV6dwe+4S9NMdU961pPPbCzAqplOnSSCq7koL5+21+avZTOjjeMu7JM6RthVGgJ7oZO
# data 99SetPYLwzFvoDzceMpQAUQ1FB435B/XZ1Ubq+s4ngDwc/KMdQ0d46aJTzUHtO+eWOdLN21DPGw+
# data VuKvVi1QrqR5EV3fPJRpakjn2tmcaTpzVl9+yRq/GtNPcnixz1R0idBQY9tJuq5xnIvjKBytP095
# data daSYu67ELy02ZBLr0peBs513y2BUloiujmyjGL0PQdA++gw2Zo0xqPHA6WRw8xy5xxtrC00XT3Bz
# data ZXvoEiDXsOl8NTFtL4IOG3OpbRkyygzUO5h2bILb0q9rkC5YuGLEDEIdWO16q02Y8vaaT1+g8qk1
# data VaTrs6o65tdMOw8i3zIXZVnn3kw5p80n803n95v3beKeXcrV76WTXqFBAYFCSagwICgQ7NxQbThV
# data R7WHi0pMu4sQSJoqufX8rHN0SBz+HdkN3DHmnCDv5AEUoCFdXildd+Gm6Mi7eB/tlB8xIry1TlpR
# data mvfXmI9WARlUi7k16NyL8O6Gmt2G6o3EdHCPOT1Pv3HftAB/K1bTqWnAhnWyGm1d0NO5IDopdalA
# data n3XSnFlCo13o5i5uTrWmjluL51zxLuu0D2dnZw6YDxVTWi5wsYrffNWCt8F5Qx3S/YnW0jt9HcrV
# data RcBj2niBW9suNdBFbtyDxqAfTlOo/XGTfJROgBwoQUxHrGtfNLo6ss061U5MZ88aiss4KKbX3GQZ
# data jevKKzlYp/u1qEsDWltjCuqI9m+lM4CVXDxoaijVZ22CJ+Nmdq34icyZCyut63eZNA8tP6jP3mH1
# data 18XGE7U0CSzWWDcGcPBH90QgtTKePGCNA4GblPfWeQRz5nbDuWOGaivWbuU2kljzROt8qXFfGfQV
# data taHQ5sxTlMQNB61r6lQNuDq4jzjRGucfKrCWD557mx82NnA6v2E7laZ1PgHgvn7j2zNUsOI8nUDY
# data WGXcSz3Su4uh1veM3P4bbpnIcLracJaza3P+fi5SaKzNts5z5pXStTUMDdEnbhgPbcWvNS4EXkct
# data U+G3I15MRxi6lW6eAFxnHbdOwlFML7pkOljyz9onHSIX31kVGdyHmtPa+i3pXMSur9isP3zSOiNs
# data 3WdA15sNW/Zbt6hwe12Q2uTTYAU6bjq+g4qkoBDhCn1m3L7POq6LpVxd4+kdHE8QJqFcvAWYQGty
# data a4NIu6zzKty7e3egXzpHtEd/gWb5HPyfsvqDfQf0J44bj3LvHU7HQ9Nxbl/S/mPGI/XI8t/NA/wz
# data NwojgSp0rEPvKeYiJCrcbaVQFWuggNi9kHsZ/Tc2HETuR3Xj+CZuO8l+/HLtAFbhS7h9IXjZGvRS
# data Lq7bbzpO3z1RBnwynCvi1vk0hhy6T+rUNqQF3LhNFTAKc00D8lCaK3Bs4tZd3+KucLiQCEeOFNK+
# data Erjx1dA8An2lE5pJICkHH9cjL9pBDFs2Iw7ZTW2K7m+ga56Ezhbps07RdVicT9J1ZTJZNV+onJe4
# data ZMkn7nNVK1csXJzkTrf7Erire5qMx/Xpj+v339Pgb+Hj+qJ7mo33NJvuaXLvabY/rqcbEa6cv6fR
# data PK7f8pdm51+aY3CPcIB/afL/0hTc06CBLZDdSX3GdrrT6dRJ6/4l624lugFpb5X5UIn5ZLmxoN6U
# data ftGwrshUWmo6UWVMP6w/ckhfvMOcvtVQkGE6fNB0eJtZU6DXbDJnrDPv3mTeU2wuuGhcd9Cw/px5
# data 13lDSYY+47x5d57p2CZT+mnTni3mukzD0TxT/inzpS2mgv2m8o16zXZTSb6ptNKYUWs8e8xYeVC/
# data u9x8rMyUvUFficzwtPFMlr7usLnotHlvsWl7jgF0ntzZWJth3HXSmLPedKxUX7nJfDDfnH7AUHnY
# data eB7CKTJv1Bh2nzdeOmE6VmveXGE+uM1ct09fccyUvdGcXmDYcN5wCrTl6Ys36bPhlQ6ZyvP0WSfM
# data hXX6S5sNp3INJTWmuo3m3ZBP/THD3kpqLacKrPu9rLu7EExbbYAucuM3t4zaYMUZU8VeQ80lujxY
# data dIqa5J5z1PQ3bOb2v5QibaahSVa1Ob+argI2rOemAnIb64+Y95yBs9IfrqQeFIq176Q+i8b1+m1I
# data XvOBVYBmUyWMphahpLFco9+yi5tE3ApV1p9Op+tZNQ10imovXjmnv7ij8WJeY02VcWcdcK+x9rS+
# data og7xLuIxpMpIc2EP5rxzht2nGmtyYADIGWBpdLGqfJ9hz3FEbnQ+det6w9F6mC6d/T1WZypHynWE
# data Gk/uVkPZccOB7aaLx+hmQfXSpYuWTBw5kurmCLohlNsDPEJJ9w0nMIHkKQlk3EkXpjczm9GQnkTF
# data xBAvspaxEFfiSV6R7iSeGUOmEU9mMGHJSRLDdGXmwYqimRdkFRNOhpNysoYJZCaTacwapoRkk8fk
# data OtlMRMwltL+SmcksZtJICDlGWoiJtBI1GYz7X6LGU7Q8i5EwQvRbS84SR+Y5aqmYNMaTBBNvXO0l
# data arz7lMxkNhIFegxFzU8YltlOssgCtCIky8h3RIKnk5iT5G/iSEIZG/wkMB/i7zESSBYwOSQK43En
# data OWQDscVIzpPeZA568MGoI4iYmYyazzGeSaQCLbri3e/IZRLLrGJc0W8GSSc2TBiRgorteD4TFERg
# data NOF4nsSsJZ+Byi7MNGY4qOvNDOBap3xwJMnkZ2KHNj9kRoOP0UREKIf8wKt1ePNjZjE41JdRob8I
# data so5Rkd/IZOZnomT8Qc02cp8cAQ226D2YaMgEJgt9e5JMspIZQgpICVpcg1a+hVyS8GQ2cwYcWcH0
# data BX8LSX9yG5SvAD86k3FEDBluJdlMK95SMt7orQSScADdT4kU/XtBoidwLwNjioD0DCSc8IgLSSVO
# data RMhMIevJGLSVAIo3kAFkN9mCOs8xtkxmBnOBLIGEX6KFdFDpAj48hATWMZPAt/VMI2R1moThrbmE
# data 9moPHo+hH7slf5GPiYAMIR9A+rOYMuhCT4wwAxzwZtZB7zaSSOiTI3MUo5/JqJlkJowZSpYxYmYO
# data ySNXyUwyhfFkYphPyHTUdWTeEBvwoZLMYg7hnEpkTHfIKxs8z2JiQUt/SE1INpEbJI4w4NIc5iJa
# data uULsoVFbwa1UaHIy8y/o+jSMvjtJI0Mx7mLo53HcETOn0MtTksEMhZb5Q6YZZCy0/jeMORT1I8DP
# data XLKG+IIvYcwURoARQk/JQjIf/PMnUzgNsoCHmXgynZExK0kK2qyEdsaREbjXizESMzjUFf2koH4+
# data 5DwAo/oAupMH7s1F+7PR5sdMCHMAvaSAgo+ZJ7BcDd51xEj7YZQR0OJH0INW0O5K1qK/EvIGOpgE
# data LZrJ1JJTGMsa5g/YwWvSB89yoGOLoUmO0IurJIr5ghwlEaDxO2hOKOOAOiqO+w5kDMYVBQojoBcr
# data oReesIdUSKqYzGbmEhnZi/5eo7/O0AtP0OfK9IOlfIa+V6IlJ2hfJuRZS35AX47Qyp5kKbONVJMk
# data phpjmQHNmgY9ukjk0CANaQcWbMF7OeQldEcM2y4Bb6Ih776QXQlZQSaQZGhODLMeHPKG9nhCG15D
# data Tl2YXmizHziVxAxkQmGnQtzvD7oiwGEvJoDsgV1mQ4JTcLUSOreMsQFK5JFRsCtPvNUDMv8U7Y0G
# data evijnQjcTyBxsFYNypOhIytAwRT0vpizumimBtZVTvwYOSMDd/4mkdDFWdD6haB7FxkMK1uJZzMZ
# data D2jnSEh/BXgazWBUwMF4cPR7lBOYSaQR7TphXPPJC9zRgcYkZjWTTEaDN4uJFghyH1iSRv4F+lOZ
# data 2ZBGKu5vhuwiyGpwMxmoUQUJ/wbq55DFaPMUtP9LaPlKJg5cTSBzmTzglZgJB+cS6H8AiPaWQ6/8
# data GTkswgAcZYCyxRjTRBLMuKDuSqAJ1bvb5FuiYBLIPdgs1ZzvoaHBzHLwoCcQWIm2Y5iRjA9hMMYx
# data sP+Z4MoRMpKZz6zG2+Gwp/6Q7ADgYwna+YARYRzLmJ3AkN4MnS/4mIyFfgyDJrlCogdgF3rSnVnL
# data 3IK2BJLD6GsI9H0zRqhEOz9A5w9Ai1eAxwHAEjlzD17oM/S9GJoYCfoWM9dIE65VwB86fxQOXGFA
# data Tx6ZSLoyg6AJnqB5AwmC3gwhn+LJAkjuFqxhC3SEgZwFqOMFtH5K+sB6HoH7ydCFGlhIEOlEEpkr
# data oPYBrMmDbEQbZeh7CfkQthfP+MLfrEdr1eBWDt4XAwUodq9HG53hUxyhX59iNB9gVGsJDzr8b/xM
# data Y15BbhkYhRTa8gOZyswC15KZfbC9acx5aEMymQ+9S4IdqoBVb/D3JVmNO/2YOeBJAnRmLriXAJpX
# data MMWwm6fg/ErGDtopJc5kNOx6FfzMLkg0A6USaOlMoFI6NH4fyiImFigmgv26Apm/g0UMIQPJSHIA
# data OlWFsciYaRh7DLRBzoQQFSgLIDtJb+ixCPpSAHzS4p4SvKuFXveC7kXh7AlUmU9+Aa090e4k+JWV
# data 4MV9UNaNyYcvmAkOPcAYnnPtBkCiDsQPXi6GCSLH4aEHE2/GBxrVGeMbj1ELIa06YKSQUUJzvoOl
# data nCSfMhHMN7A4+B9ox2Lwlgdu2zAacCYPPKQxiDcsKwJYtRdyCoAuzIacVOhxLfRhPDMKFhQHP7EI
# data 9H4C+gog8dmwg1LwNwb2ex0aHAZt2oBrZ7S3Dto6D35LRPpCT+6QP1AjA9R+SoYwjkABFn1HkBrQ
# data QMehQds55Br5HfSpwGcp+K6CrH6G1U4kDZCTBfzOAs0bIGNPeIdpTC+mGW+twzizYEcJsN5+oDYL
# data T/yh0dEMH/fPQl4l0NxpzH9gj1tgy37Qtavowx9+8jWHnD3gIbqg3c/R90ZyCHorRL1JsM8IpgF9
# data J4N+V/AkEXxVYdTd0JOYQ4ZHkLY72vcDBwaQH8k34PUsYEIv5iZaqSEDQc0G6PRuRGhZzHgyAiN2
# data wiiC4UUcMOZkcCUEVnUWeiEEKmfhuSPs+SrwyQejXwIe9Gd4ZCgix+XAqE8QL6SCI4GgOAEexxMe
# data +EPIL5KhqLwaVCUBoxaAmmDEGoPguYsIIgnQqwFnrgDNIzCehRj936C1H7zKTFjlEhyryXjEC55M
# data FHxxf8SrfcHXacwmtNOHCYZNZqC13kw0+JUE6yoD36OBqrGgQA6u7ICcclD/JlDXFRaeDT9HI6GZ
# data oKuF+n9mKWwAcRJ8wSwc2bAaP8gvAbqiYobjbzRofA4pb4Vfeo34QwyeH6IxAWxMhfGEYzwVsI0U
# data YOJXsJBp0LSLkHkULG4lfEwWSWPOQpYqRHDhsOYj5CC4PhQtfoy21wMVgqFnQ5lO8KnJJABoQNG+
# data H+T7HFyiCDiU05wJoNYdnsoXbYsIjViHg99RQLAk4EIrKE/CqPohWtTQWBN+UYKnOdAcT/hrd3hT
# data T4xwGqLmMbBgPZnIlIK+1Yg+VkLzJgF1ZjH2iLSB88Dv+RjDFXj2CMRFddBvGmuHItahKPMLIiwZ
# data qFzNcXwO+KoBlrngKeJERAQzgQ2JaNMMbLkG7xKBvEEGasJhTTS2dAGXhMgBlLAmFag4DAkJyH5S
# data hhgvFP5EDn7QCDQJPeUi2qCyuI2/LlwMDX1CjQiyHAjnB7quQCJp0NaNuApkXOCHXlBLBRfmQiur
# data gcSfcajVC5Y5GS27kS7QvAd4k1qNCW0ORH0WWcs4tDEJiLeUZg/kDNAsAnpxkExFTD0LXFExa/A0
# data DjxMY6bCV1Csl3JUTUFvNrDN0cw4/IxHfyxTD2Rahah3Jng0lCnEOFbCc/0CHJGC3lwg0ipELUNh
# data y43Q3RHEA7xZBBT7A/qih8TSgG2l0PtJHH48AMeTkV+owU0LIs71wN4E5kfQ44laa6BRy8DTWIw1
# data HXTBWpk7ZCmRQEengY4k0P8MeC8mlAO5pC+sWg0M3odYcxYyg4Vo6zPY/1D4pb0cxauhz78ikosE
# data tn8F6TlBWzWgYQpiOi/wKRDY+zFGmcZxZhreFkEDe8FnOIG+XsiVUoHBEiYdPBOA86146zk4qGK+
# data IpRj1B5iQcNxDpn3AgmSESs/x0g+RJT4HRnH1GEcuWhZCU3pCi/RChQYCoR4it69cZ4GXRFASy/D
# data GssRRXyBVuNIApfzRcDT2EOfB3Ox6QvE0i9gXU8JzXIyccTAijYAOarJKEg8DT8l8LIjEWduAkKm
# data Ybz9gW5uiEOiYOcTkXeKQMUe0LeS2Y8eu4HTvyM6Hkj48NARsAAx4qHBhH7B93q8gcyW+Yz5hJmO
# data nHM5dNUMLdyD3PIFenKALF0heeopvwF2RSOD+wptrIHm9oel/QKfHYG2DRiVmuZAsGQRRpqNaMuI
# data XmyBaFWgXYlc6TfEVwtAEfU9aZDyG+LBpDI7gP+fQy++h4WkgGIL7K0AOag/POlZcMQHWZMWtkGR
# data SQMuM+DeBNg/zZ0nAc9nIqeaDN3IBB7agNN9gPtboJFH4CUyaMyCEZwitqAIMRl6/h40i4FJs8E1
# data f/IElqWBh32GEcQD387BKgai1m7iC92bgLfGQ6dswXs1aJsMXUmFH6NzBQ7MBiYSkd/HQLEE+JZo
# data ZKjDoAOb8XYA6sQjXj2EyEwIKZ8G9cMgU0fowgTIIwPxXjz8d1fmL+CbHWT2HPqBdmADfSENW/iF
# data bqCkO5BwCfLej8H7lYg7voF8yoAE68lj6K4rcHMh2QT/PxBo1AruTiBrmV/QUjX5CJyIhVftxfQh
# data NHL7G1K0Ra+Z0O4PiBE6NpfhMTlcPLgSehMFbiQxMUArKficDJS/Aol/hdEMAdplwWpdYPexpAsi
# data xSwuJmpFvQhkGEtAqQwacAjZcRk0JpRZAU7k4L0IjBh5O1AByAML8gR+LUXedQa5RSSzEZqRzVRy
# data eEnnOezA3c2gZT78QAS84gH0thC6Ugy0UzN8aM4+RFsDkJF8jndmoc3RzFyMJhGZQAPQaBnaV6H1
# data n1FnNWISD1hnDnwtMBTeNx5tfIb2AqH3PQnNFgdhzBuBBy/xdy76PQmORDI0ahMyd6GD/4K+aKDh
# data DtAWP8iEYmkU6v8bWPMauqJE/N4H3uZDaMBGJgXcc2IeYMyvIdcVzGFQ7QHr/wItTIPknGGdQmYN
# data WqAZTjiyklSgVyxih17Q4BJglRsihy7QxiC8JQQ2TACWxyL2uUYWAaU2IHuLQ2Sph+UNhcZo4DNc
# data 0YcUFK2AF3KGB56PUYzBu/MZOr8yGPYbDjnmwweu5OKYdLwzG96/OzThW/T9lDCMA/Kq2aB9Lqx2
# data MfMbZN4PUsgAEl9HT5WwcRpXr8SzLpDdSobmfNXAn0PoxwOSK4HNBkNea2DHdA5pMXK6BMROZ0Hx
# data MvB1LDzuNGQIPPxsgY3ChqD1q2FXm7nIcgXzCehoRe43l6yDZx4JnZoMrTyJfLaB2COyywKn+yDO
# data o1waCfQPBR9DQWEForunZB7qrOc8zhj48B7IeY+D9mWI7sLAjwRIdSXuZUNng2BjFzDKeGjkh4hH
# data fCCRUFiiN3T7OPkBOhTJ0P+EbQM8zivY2GngUgzGqYIfpJFWKGRqz2QDeeyh74uZEXj7Y1IJr+PD
# data 2fJIcG4VpJQJf70GnEmDduQgCvEGZe6w3FnMMkgkEXazCdoSizGL0NpgILAE3PMGV+FToNd/I0o7
# data Clt+CUTtB/15jpx8NTd31ghaZnGxXhHyVin6pzOJfcHTNHgjqtVPEZFN4jK7b8g4SGM8Sr2huTQm
# data fgT/VcphGPIhDvMbyQzEJiJgajI31/gdeBCEPlwI/XHFcREy/w5WNxoj7YI3MmBbUaD0NXSCokM9
# data JEDnX6fARoaD4xHQjpdocwH6poiYB896BnfUzCD8KGFHk0DtK6ATtcV+4MlT6P9CGhcgl0FkCNSY
# data iQzsCihikSlpEIdMZ8JQKwwIlgBcSUbe9CEkMgs9fwfcvApO3IdeN0DX6ZyGdUY0DeMXMtQbQash
# data rST0ugyothRoEIr+3yBXuUKOISqLJSEYpSc06jdolBl8fwoEWQMJRMJ/fQXPFwu6OyG7oHnpBWhB
# data DyDRRmj3ZxhnLDJPDXB4FiS4Dk+ncdH7cnj0sYj2Ea2C96uBtf6cf6mEBT7HGOncaSbTFy1ocO9z
# data aMptcGA5/Jg9LGQW3ogCzw+DmzR3W4A2G5C13oKd9QUtYmSUWxDff4w+aHReih5n4B0/0gnycSfd
# data YUGp8KzR0PSFwKhMhs5LzgICPIVGjYEUtbDKMeDKUMYV8qGRjRzyXQW++oCaGGjNNcgsGV4kCzFw
# data BpflfYifNaDmNTRkMfzYDGY6ODkNOBUJKSfhDQOonMpcJU14Iw06vRSxVBZaCwQu7yU0yolB78mo
# data XQlsRcYBac3CWP6GVwpH/PM5+O4DjnnDS4i4DG4l/o5lPoI+zoPe0vm4OtjPGdjkWUK9ox/6eQR5
# data VcO/lqCnPpD6IdCTgHr1kIYQdrcampiIsVMuGcH9aniFI3jXA5iyBlG2EGgzGJERMjBw5gHep+gp
# data gNemdlJKhgOFu8ESPkU+GQVeRkFvEzHyMHiBVNy1gXS7kC8RoX0G/ZnPbEadObC2WGYT+hoJqjyA
# data bNuhryvBrRegLhu9mxG5jYJ3XwNcFREaEw/BWIYgXpgEjYqFBh3BsxhgaijojIe3GgOPKoAUA0Fj
# data OFpdCN1YiNFdhu05wTqyEMvF4A0G6BYJzmdAZh8AQSOg93SFwAHtd0ZM0wtthEEr7Rk6fy0Er9SI
# data 1uqAErPwbhn6i4GU5yOXDIWmOQCdPgKa6qENDK4j4PdsEN3EMQPBzYdc3BeEchK07Xfg5bewySOw
# data p++4uDYZeeFzxMazgC3J6K0EHA0CkmbgzR2wgzf4CQXW8oD7c0gNWlHDU/wOTXaCJc7mIlsV6v+G
# data 3CAL2Nsf2jgb2lSIyEMF/KVItQWSlzPDgM0lwKCfEenNh2UPgH59QdyAgX0RPaVB9jLw4CLOYmj/
# data CvTUAPRZiVFthMUIMDKMHJEmtdZIaJgKuUIgqN0MqqYjvglE/WncvADNnUUYiyMQJA/2/BXwawX8
# data VQii3CTo3BrYfRwwyg768IpQqiqBg6XwXNmIONZx60v7uFWwMeB0OReX6UkbeDYbtqEFrYkYlzPT
# data HSg4Fy0xsP6PyRi0E8nQHJDqbxT0sRcweDrinxRwn1qBHeEhYg4CplfA31NvsAIc6IRMxBW6PQm2
# data PZ7phx8l4w7Looj2G820EBV8CA38AWMCMsNv0ygvFE82QDbUYioRuayATZ4DzaHgphe4QtcBpnIr
# data J1R/dCQQaFgGT7QZvPgTlMaiXRvcoysCI6Cta6DvlIo80DUZrX0EXmjAu0hof3fIUgkpvEHtWKD0
# data UnBrOmzSFe2sRPw9E1p8hFDOj2ZksBIXaNU0cOhjLgNZgShRhTEkwFt3Q348ncaRhEYt/ZmJyMNG
# data I2q5wK3HLWHagQ5yYMEaSIpBrQT0IQJ+RmL8r2GjvoiKbGHBU0H5GpTjoXMMLDwQ+tsD9K8GPo+H
# data vFXIk5sgiQR4Fj7nUTIInQmOgSUaofFfAH2/A08ikFOvpCtOuDsL968ikpsMjMxEZpYASazAnWQm
# data CzyIhLVdwdiKoc3fIu6LgS9IQyTkB+oywI+NZBBqBIGG74CRG6DXQegvHjHfRbTpBb56IYb7F6z4
# data EeKJL+CRW8EdXzKYyQQny7mZmtfQcW9oWQ7Qhs5RfsjQmGgCIgAGdzSQziz4wGLkWTXwqGsh7Uz0
# data 7AodXYvsYhadOYKOA61A1RLQHgHOd0bU1QP6kwotLQFXJ0Pe3uCcFrpAZ3BnMUNAVyv81gygTSL4
# data 0Y7xPABv/IGNDLDVCVlyIPjvhP4GQZODMLrOkPED1POD9PpBOr9Aa+xJV3jkCeDkcviPeZDkS4zI
# data l64FYxSzgCVfkA/gu+l8Swm01BO+TsythUQgx1jJrIPfSgNPEPchUroC7zSBeYRRr2CmEDrW7uBL
# data NTB/FupTD8xjaO5fAutcjFjdk5kCH9kd9rwKvV8DfVfQ6jfg9d+E6qwQUtSgtIGbl5jFUM99BuU+
# data iHlskMutxFtexJuh2kl7pHl9PGTZHdTwmBD4jDa81YacczjJQF8WcLgzbL8VB2yAyYIVbQIOz0As
# data nwfJT0e0oIL8VIhJSmCDS6EhFMdoHjwUljsDI6W+OpbQ+WAbHMuAlmncKksGNNEPulYCPfPEaJ0R
# data Q2XhzgKGzsj2wPMqSEAManzBkzeQeTG1NFhTX+itC3GDZqrhDzwJndGMYQoxsjj41QzOMl9CBhoy
# data jNmNOzRPXoCxiIDAk2nfsBMJNAe0IUt9CNvdC78dz2H8R6DHBVQdwvkBxvclkHsuOFaNsYhACewR
# data iNsTNngQ7dPM9ChozIIXtsEbPVB7KfhkjSeyEF2vxpOT+OkFvnwMLVkPDnVBrkPnyNLQ1mj0OwZx
# data YB+0NZ/ZDv35C1ezICFv2F0OOELXJldCg57ifiidU4fcPCEpFXwzzS4T4P8pEhZzc2nTwBMfbjUp
# data jnyP3s7DI69Ea1J4MyFqx8K7RMDLZ0MDZ6HdVaCQzsR4Q0cS6H4CaLg9JJdP+PAdn5FE6D2NJ9dD
# data uycj/wlGxBcObRnL0FVZuk5YgeMpeDcKnnseZDoNaNIfqO4F9HsDCpYiUjhD0sGNPHCdxnCH8OY1
# data QmdQPJnZ4GtnOgfPxY1ncP0VpJVD6Kz5Clh6PGyhBNqcgdjnEXDlKKx3JPMtMDYUMUIv5lNQ9xwo
# data sxr05TCR0IB21HgJH5aKuJ1FZHKB27eQjCc2wI5lyJBXMjRnpLj+KUYQi1ioAf1UoP9wXIsZgh42
# data QCqzwHsl+qd7FYLoeijOFYSu3Lei7scY8xqGRhCLEYkJ8DSUzqTBR+wAui2nGRAJJgOY66CZZo4e
# data QHA1vJEnMO0IWm+Ezm0D9SZgSDCQKB6aPRS9TEaft/C3Ap6sCrL7DXltKSKabGjpGPRD8cCbrqxh
# data LA7MMfBxDaSyGqgcB8nFwjYHYLQUb2SwBSns+Ht4h52ICVSg7jnubkTE9yEk7w5d+BDyWg3/5YRe
# data RjEmoMI6ZDHpkONKLlKTI6OmmTZdtd5I/gAHCzDKOXQXCu5mkTBkVw/JT+jvY1ILWgqRg8zD2LXQ
# data 1tt0bws0k6K7GbGCiLkJaZRCO8dD0w5gxDGgktL5ArXWI84ZC7QWMj8QMekMWmnkGMHFUleRt3zE
# data +CLfPYN+HSGtboh1x9D1L9BZDksdBl1IREzpx5Ry62EJTDf4mkFkHvTuFnRxJeqt4KwmDvwbivfo
# data dV/8eEIXxiNnHIzYcDXOdA3DjiwC5+zQ0ipQ0RtyXgBNdSTU2oaDE7OAOJPAuS+g6V6I9ocC9RWw
# data 8gwgKR1TH/CI+uzrQOJAeFQ6g9sHSEZnVOqhQa5cRrUS9D4Hlm1Aixog+FNwl+KIMzJqDWJCKVdH
# data jbwkGhHHGNjGNCCLGFQM4Giic78MNHIU2qZ5Uh43R6SCBSUwdDeSC1C6F+MMe8jm1h+oR7kIDEmH
# data fl5EP6OheUMg1SpC17bakAvJGQWHoKNBZT9Il86uruPyy37QLUfwbTIi0zd4R4ZR2zB0N8Ya2FE6
# data 0MIFVvgZt/+DZlAyYG0it44ygpEztYRiFd1N4ALLmQL8KCE06/oAlDVwK3NJsNckzl+JQVUml016
# data QpfFsJYkSJbOrdWDlxtJBreTYSusLoL+h4OMG0YyBZi8EFKJQu/JsBwZOJkNuT7lVthduNmvFnBv
# data MnDiOpnI0ZbIZWOuiHlUjBh66cDFhxK6i4o8A3XTEA2nQX/SuZXovYhK6RyBH/AgF5a4DtZrQFT9
# data BXyMPbQ+CjlTGvihIRLYOaIS5DVB0C1HYIkTRn0IT0qgBYnQ2QeE7v2JgPy+BKIthx6NQyT1C+h9
# data AY9TCi+xB7rjAklFQYucETF8RjYiEl+PcajRqgbcPAp6PwVdCfDaqAlfIIUm0rlBR2YUE4/eeiM+
# data EDN0JuIjINN88HEZOHsL0UoofNQVbva+mvwJi3oOWpBpQYvpGpgnWv+MrgogKprN9OeiNJp7OGOc
# data rtCEXtDGT4Em84GREdCf6ejlFWS0GDKkSMjAr9Iory9D1+4no//BKH2LNmORF6xh9kOv5IgzVjJ0
# data 7OlAChoj9aHzCeBAON2bQddpCY3g6HqWL2K2ldD/Kxj9AdBF12MngF665v8GWj8fWpEI6oXQ/1CG
# data rjV1Bl1JoOkiznsxygBkFaeJD/TyMNB2FqzGC9L5G/hBI1VPWCudWR6DOOwC7N0do72IWu6cpT5A
# data pLcGtPeis30cen0Bma5FXFCCFrfAol+TEOYOuC+D5YvBk2hmGbcnKIHpCYyis6pAIeIOFF4F3fob
# data sUwycjgBbC4d3taM2DIcfDGiTycu6kMOAW04hUz0E6D2YPIEbakwGoL8oxT953MRzmy03RtIfQHj
# data /xi6noJRL4ZOOKAVb8h0Iqj0hTd5Ds1bDr2SQEtycA8ZAOxwNPrJQFw0F1wF/qHOekh+FqIveBfU
# data ew0ZredmPHtjRElo0ZvO7UEey3GvBPqjAh57og06Z01jcw3NM+juA6DZctgcD9j2FPpL13M1hGJI
# data I6w2GjlaBOR8HnZLV6Sl6IXO8S+GdWajvcWwiRWgYjXioteIFSkXi6HrnhifJxcxDOZi55V0tgjR
# data xVyuhzQmBuPrRz5H2xu4mapW/I2HDnyGmHEIItHNiAjWMBuYvyCvTOhSHpe5DUJL/hg9cJtG42jp
# data Wy72p3MWobCreFgmXW+LhOSz4OdiQNkVeLtvgDLe0Ic4WATd9XUFHKO6nEG+hjQXofdD3F6YGKD7
# data Ukg/GZH9dPDAk9AZKD9gzGrYrgrZPPWx/ZGDhMOivoEGuOKvE0UP8NwNkbAYMbs73l4JCx7NNHOR
# data 0hogZTAodEZ7E5GZF0OLLtJ5YOjJQkjJuo5ZDtumvi8GtL1CiwfB7QguChdCpqMRY9wHDw8i7opA
# data DNwZ/i0GOfynDPWisbCHvvDCizGmDfCTEZBELJcXZSOKoWsOWcwp2AtyVSYbEbgD8h6qTysZH0S8
# data L+CP6MyMCJSYuTjEulOvBB4SkTIpgNTaYJfViPsz4DNccJeuRGhgRyfhub2IDzOKrMIbdO+TI/iw
# data HqMS0T0BsKBh6CcbrT8kDszHeH8KYouneOMW7HQc6YRM25d8yM11z0J5PeTwEZCKzmqXw6aEiBFp
# data zJME7ZqNEUxDRhkNHkbCMtdyeukEDU+GflRDB+nqdxp4V4Ko+yW4PYehO+fe4FkWtzp5EpjtBG7P
# data ozPEdIYQXKD8vQ8Ln41ssRq1yoEMdC+bK5el0p9BsMJROJdxa20qzkrmI3ZKhKfPoXt9obsL8CbF
# data iWkMnY+bADo2cWgRDP/TA6NfAKSn6/ad6OwF7Hwo9Gosjd6QlUfC4noiIvwEo37FeduPuXmMORgB
# data 3Vc0H/FtOKSxGu1VQw7Uh1zg9ujMAuIPxxlZF+LnNdCbKRR7EMf7QJPjGAE4SUe0CXjjgnIorOYa
# data xpWADF+JSLseci1G1CID1tnDguh6+EJowyuMvjsQ3gnUbIBV0X3TKuRjKxkatR/GyOg8mpqh6BcP
# data y9gKXpTA09G9U/Oh94OgqdNhTWLgrQu3y8EdOtUDbVXAZychbnwFq74PiSVAT6GviKLU8IIi+NWF
# data kKY3cP4IYsDJkJ8Y8cxg8CQLcUc+fPdRQlfl/gNr8IGPHUf2QefS0IIMHvINotwxiOd70sye2+Ed
# data hWgjiaGZ/SqM4yTJ4fS+DXHuTFjPt+CUAD9OkDkkCb6sAG3LQGkZt9eLxpahsPbL5A6sPgbtjgIn
# data Z8GmVoFjTojf7Qjl89/gAFCMbAcv15JPmN8R4ajwfhqOZEShedCBnjinIBf8DvxJR2aaxEyErVQA
# data 7Z7TVQRogQ8Qn+5qm03oelgwagwGp+O5FezJyMj8wclcIO4aOpdLWMSbdN+tHPcTEAmmMd25vddC
# data RAVjgH1yxBVrwIsoYMY4aOUuaNhIhmZQ3pBRPDQmnJlAzkEeUqYSERLwCXp3GFEt/Rz7C+gzXSu/
# data CNSaCvr3US8M3zUS2psD+9+Ccd7HSAI56/4CtmRBGy8QGYjhQVvBnxnEC9rCAMEa4Mtl+PsNLDOB
# data 0BX2W8h0K0GDPehN78gM6tA6nc3zg1+h+E3nVel60UwOmz9C277o8yj0ppTOgeEdCbTqMvEAAsaA
# data c9OZEaQTxX/gQQYi6u14thi8m4snPsxX8LAh4NNijGQz5HCYfnoAUTnN2z/nNJX61NdkP7LRxch2
# data 2qGHNNOZCfnORHbhBMqkiIfk0JANoHAd8I0AMZ04BKlGRD4IVnQaY1wH7sRAb1xoFg9E8MZo1aDq
# data PrR/JKRbAbsXM3T+ZRqscQ0sWA6u7OV2pLqjNAs+EPE5MwI8/gHUIMNg6M4smiHCC0D/vMEpf1gH
# data zStDQH8J2qTRJd0rp4GUJ4HG++D3WmiHDBpVTgYC3eQMA8qqoZmuwC4aBdAfESSzA7h0FXqWAOsI
# data YegukFggBQ/nVnhJut/KAb12pusC0PlpQN6FhM5ajIWnkeNMVxkC0eJCSGQwaIhgAumcPVDeDlHD
# data ItBZDQp7ELrylQ7uJjJ5kGAz8WUWctcfg/traSwGTtWBoq7wrUJgbjP0OxxydkXvXoj1uuBHBksZ
# data we2o7gVfqgQNNMoYgyxyFuhSIX4KBU0ZqOUAXUxggpHnSGAX3WkuCEpuIOYQwx/3A8cRfUNelbAD
# data Gg10gT/5N7LDvbAOCXBNiqiS7oKMQpuv8fYZeGdP4sl98mADLEvE/EEjPwYYj5pZsMYLQJ+HXPQc
# data w2wldP4nD3LshXsrkdvOBBpXQpt6cfPKYzDC1ZCWBJz6BBrlB2xbAG+QALzMQzZzmtBdg0HQh3iM
# data eh/scAJiAwaRpwbe9Q10uBv8wSm6WkHoHs29GJcNeNzA7Ts8Cf82DXR/g2d057oUz+hutmpoqwN6
# data GYU36E52+omNLPCD7p9TgvJSyJh+YmMCMw+6Q3dEv4TkNkCL9pEB3OdEfoHmbUQNOn8WgJyffmaD
# data 7pzrTLphfNSvpwIPj4HmEKYruPoVNHYuxkx9UAki6M10xyXQvRF+E5Rg9HRPQDQTy3E5GVz1BOYH
# data I3oMhz6eRWTqCIq2oG8qPTEQaiZs8xrhQRMfwAOk4T711g3Q/jhuNj0RHq8S2JFFNnOalwjvkAok
# data oxn7VvixK9yqX19QVIse6e7XbxARrEFPQlD4C1kCGX0DT+sN/KWfV3kNHpRAEr24PcEUE77i6AxE
# data XpoMW6YrGWGoOxMaSHHoFexgMUP3NA/h4q8KcJzKbieoGYUeZzB0tScTuJTCAELEjJgvthPbix3E
# data jmInsbO4k9hF3FncRdxN3F3cQ9xT7CbuJe4t7iPuK/5Q3E/sLh4oHiQeIvYUe4m9xcPEw8U+4tHi
# data seKPxOPFE8QTxZPEn4iniKeK/cWB4mni6eIg8UzxLPFssVgsEQeLQ8VSsUwcLo4UR4ljxXHieHGC
# data WC5OFCeLU8WLxJ+Kl4g/F68XZ4tzxJvEm8VbxFvF28TbxTvEeeKd4l3ifHGhuEi8X3xAfFB8SHxE
# data fFR8THxcXCI+IT4pLhOfEpeLT4urxWfFteI6cYP4svgL8RXxVfE18Zfir8T/En8j/lb8nfi6+Aex
# data Tvyj+Cfxz+JfxP8R3xTfEt8W/yG+I/5TfE/cKNaLTeL74ibxA3Gz+In4qfi5+IW4Vdwmfi1uh5o6
# data SBwlnSQuEldJZ0kXyQcSN0kvSW9JH0k/SX+JUOIuGSgZJBksGSLxknhLRkp8JKMlYyUfScZLJkom
# data Sz6R+EtYyWyJWCKRBEtCJFJJmCRCEimJkkRLYiSxkjhJvCRBIpcoJUkSlSRFkiqZJ1koWSRZIlkq
# data WS5ZLVkj+VyyVpIpWSfJluRINkm2SLZJtkt2SvZIiiR7JQckhyVHJcckxyUlkhOSUkmZpFxSITkr
# data aZBclVyTfCn5VvKD5N8SrUQn+Y/kpuRXye+S25I/JHckf0ruSQwSk8QsuS95KHkkeSxpkTyVWCQv
# data JW8kzsGdgl2DuwZ3D3YL7hXcO7hvcP/gAcGDggcHewYPDfYKHhY8PHhE8MTgycFTgv2DpwVPD54V
# data LA6WBIcFRwfHBquC5wUvD14RvDr48+C1wZrgrODs4C3Bh4OPBh8PLgk+EVwWfDq4Nrgu+N/BvwT/
# data GmwINgY/CH4Y/Cj4afDz4LZg2xC7EKeQriEDQqaG+Ib4hfiHBIQEhrAh00OCQmaGzA4JCZGFhIWE
# data h0SHxIYoQlQh6pC5IfNC5ocsCFkU8mnIkpClIctCloesCEkLWRmyOmRNyGchmpD0kIyQrJDskJyQ
# data zSFbQnaE7ArZHbInpCCkKKQ45EDIoZAjIUdDToaUhVSEVIZUhZwOqQ45G3Iu5HxIXUh9yMWQyyHX
# data Qr4K+VfINyHfhXwf8u8QXchvIbdD7ob8GdIY0hTyMORxSHPI05DnIS9CLCF/h7wMaQt5FfI6pD0E
# data YW0oL5QfahtqF2of6hjaKdQltEto19CeoR+EuoX2Cu0d2if0w1Bh6MBQz9Chod6hw0NHhPqEjgn9
# data KPTj0PGhE0Inhk4K/SR0aqhvqF+oKNQ/dEborNDZocGhIaGy0PDQ2ND40MRQVWhKaGronNCFoYtD
# data PwtdG5oemhGaHZobmhdaFLo3dF/o/tADoQdDD4UeDi0JPRFaGnoytCz0VGhV6OnQ6tBLoQ2hV0P/
# data FfpN6Heh2tAbob+E3gy9E9oY2hz6d+jL0Deh7aFEaiO1ldpLO0ldpZ2lPaQ9pR9Ie0l7Sz+UCqUD
# data pB7SwVIv6QjpBOlE6STpFOlUqZ/UXxoonSadLg2SzpCKpRJpiDRUKpWGScOlEdJoaaw0XpoglUsT
# data pQqpUpokTZamSFOlc6ULpAuli6SfSpdIl0qXSVdI06SrpGulGdJ10izpemmOdJN0s3SLdJc0X1oo
# data 3SvdLz0kPSw9Kj0mLZGekJZLz0nrpA3SL6RXpF9Lv5F+K/1O+r30ulQn/Un6i/Q/0pvSW9LfpHek
# data d6X3pI1SvdQgNUnN0vvSJukD6UPpI+ljabO0RfpE+lT6XPpC2iq1SP+WtklfSV9LGRlfJpDZyuxl
# data DjJHmbOsk8xF5irrLOsi6yrrJush6yn7QNZH9qGsn6y/TCgbIPOQDZYNkXnKhsq8ZcNkw2UjZCNl
# data o2SjZWNl42TjZRNkk2STZVNkvjJ/GSubLpshmykLloXKpDKZLEwWLouQRcqiZDGyWJlCliRLlqll
# data n8oWy5bIlsmWy1bI0mSrZWtkn8k0sgzZOtl62SbZZtlW2TZZrmyHbKdsl2y3rEBWKCuS7ZUdlh2R
# data HZMdl5XITshKZSdlZbJTsgpZlaxadkZ2QVYnuyhrkF2WfSG7Irsm+0r2L9nXsm9k38uuy36Q/Vum
# data lelkN2Q/yn6S/Sz7j+yW7FfZ77Lbsj9kd2R6mUFmlJlkZtl92UPZI9kT2VPZS9kr2WtZu4wJsw2z
# data C3MIcw3rHNYlrHtYnzBhmHuYR9jAsCFhXmHDwkaEjQzzCRsVNibs47DJYVPCpob5hfmHBYSxYUFh
# data M8KCw8LCwsNiwxLDksJUYclhKWFzwuaFzQ9bELYsbHnYirC0sNVha8I+D9OEpYdlhGWGrQvbEJYd
# data lhO2MWxT2Law7WE7w/LDCsKKw/aG7Q87HlYVVh12Nux8WE1YXdjFsEth18K+DPsm7Puw62G6sBth
# data P4b9FPZL2O9ht8PuhP0Zdi+sMUwfZggzhd0Pawp7EPY47EnY07DnYa1hr8PehCEMCLcPdwh3DncJ
# data dw13C+8T3i+8f7hH+MDwIeHDwoeHjwofHT42/KPwCeGTwqeGzwqfHS4Ol4VHhEeGR4XHhivCk8LV
# data 4anhc8Lnhs8L/zR8efjq8DXhWeHrw7eGbwvPCz8cXhF+Prw+/Nvwn8L/E/5r+G/ht8P/CL8Tfjf8
# data z/C/whvDm8IfhjeHt4Q/C38e/nf4y/DX4W/C28P5EYII2wj7CIcIx4i+Ef0jPCI8I4ZGeEUMixge
# data MSJiZIRPxJiICRETIyZFTInwjRBFTIuYETErYnaEOEISERwREhERER0RExEbERcRH5EQIY9IjEiK
# data SI5QR6RGzImYGzE/YmHEkojlESsiVkesiciIyIxYF5EVsT5iU8TmiB0ReRFFEQciDkYcijgccSTi
# data WMTxiBMRJyNORZRHnI44E3Eh4krE1YjvIn6I+HfEjYifIn6OuBlxK+LXiNsRdyLuRjRGPIx4HPEs
# data whLxd8TLiNcRJJIXaRtpF+kU2SmyS2SPyF6R/SKFkQMiB0Z6RfpEjosMiJwVOTsyJFIWGRkZH6mK
# data nBs5L/LzSE1kemRmZFZkTuSOyLzIgsjCyH2R+yNLIk9E1kd+EfllpC7y58jGyKbIB5GPIpsjn0a+
# data iPw7khcliLKL6hTlGtU9qkdUz6heUb2j+kb1jxoYNShqSNTQKK8o76jhUSOiRkaNihob9XHU+KgJ
# data UROjJkf5RYmiAqKmRU2PCoqaGSWOkkSFRMmiwqLCoyKiIqOio+RRiihV1JKopVHLo9KiVkZ9FpUe
# data lRGVGbUuan3UhqjsqI1RW6J2ROVF7Y7aE1UQtS/qcNSRqKNRJVEnokqjTkaVR1VEnY6qiaqLuhT1
# data VdS3Ud9FaaN0UTeifoz6Keo/UTejfo36Pep21L0ofZQp6kHU31FtUe1RTDQ/WhBtE20bbRdtH+0Q
# data 7RzdJbpbtFt03+j+0cJoj+hB0UOjR0WPjh4b/VH05GjfaDY6KHpGdFh0dLQiOiV6TvTS6GXRy6NX
# data RK+KXhu9I7owuii6NPp0dHX02egL0Zeiv4i+Ev1N9PfRN6J/iv4l+mb079F3o/+MvhdtiDZHN0W3
# data RDvE9Iz5IGZ0zNiYj2N8Y4JjQmKkMbKYsJiImMiYqJjomJiY2Ji4mIQYRYwyJilGFZMckxozJ2Ze
# data zKKYT2OWxCyLWRXzWYwmJj0mM2ZdTFbMhpjsmJyYTTGbY7bF5MXsitkTkx9TEFMYUxRTHLM3Zl/M
# data gZiDMYdiDscciTkacyymNOZkTGVMdcyZmLMx52IuxNTEXIy5FNMQcyXmWsyXMV/F/Cvm+xhtzI2Y
# data H2Nux/wRcyfmz5jGGH2MKeZRTHOMJebvmJcxbTGvYtpjmFhBrG2sQ6xjrGtsl9jusT1ie8a6xfaO
# data 7Rv7Yax77MDYQbFDYofFjoodGzs+dkLsxNhJsZNjP4mdEjs11jfWL1YUGxg7PTYodkbszFhxrCQ2
# data ODYkNiw2KjY+Vh6bGKuMVcUmxy6IXRj7aezK2FWxa2PTYzNis2M3x26JzY3dHrszdnfsntj82ILY
# data wtii2OLYQ7GHY0/Enowtiz0VWxVbHXs29nzshdiLsQ2xX8Rei/0u9kbsrdg/Yxtj9bGGWFPs/diH
# data sc2xbbG8OH6cbZxdnEtc97iecX3i+sUNjBscNyRuaNzwuBFxY+M+iZsSNy1uRtzMuFlxkXExcXFx
# data qXFz4+bFLYxbGpcRVxC3N+583Jdx1+N+i7sd90fcn3F/xenjDHHGOFOcOa4p7lHc47iWuCdxT+Oe
# data xbXGvY57E8fE8+L58TbxtvH28c7xrvGd47vEd4/vEd8z3i2+V3zv+D7xfeM/jB8cPyR+ePyI+FHx
# data H8ePj58UPzn+k3hRfEB8YPyseFl8WHxMfHx8YrwifnH8kvil8cvj0+JXxa+OXxP/WfzaeE38uvj1
# data 8RviN8Zvit8Wnxu/PT4vfmf8rvjd8XviC+IL44vj98Xvjz8QfzT+WPzx+FPx1fFn48/Fn4+/EF8T
# data fyn+m/hv43XxN+J/jP8l/rd4U/z9+GfxL+Jb41/Gv4lvj6cLK7wEfoIgwT7BMcEpwTWhS0K3hB4J
# data HyS4JfRJ6J8gTBiUMDhhSMLQBK+E4QkjE0YlTEiYmDA5wTchOCE0QZoQlhCeEJEQmRCXkJigSEhK
# data SE5ITZiTMC9hfsKihE8TliSsSFiZsDphTYImIT0hI2FdQlbChoTshJyEjQmbEjYn5CbsSNiVsCch
# data P6EgoTjhYEJJQmnCqYTyhLMJ5xPqEy4mXE24lvBlwlcJ3yR8n3A94d8J2gRdwo2EXxL+k3Az4VbC
# data 7YS7CX8mNCYYE+4nNCU8THiU0JLwPMGS0JbwOuFNQnsCkTNynpwvF8ht5LZyR3knuYvcVd5V3l3e
# data Q95T3kveR95X/qFcKB8gHyQfLB8i95QPlXvJveUj5ePkk+ST5VPlfnKR3F8+Uz5bHiwPlYfJo+TR
# data 8ji5Qq6UJ8lT5Gp5qnyOfK58nny+fKF8kXyJfLk8Tb5Svkq+Wr5G/pl8rTxTvk6eI98s3yLfId8p
# data 3y0vlBfJ98r3yw/ID8uPyUvkJ+Vl8lPyCnmV/LT8jPyCvE5eL/9S/pX8W/l3cp38Z/lN+a/y3+W3
# data 5Xfkd+UGuVFukpvlTfIH8ofyR/LH8mb5U/kz+Qv53/KXcroAa5ton+iQ2CnRJdE1sUdi78T+icJE
# data j8SBiYMThyR6J05NnJ44I3FWojgxJDEsMS5RkZiSqE5clLgscUXipsStiTsT9yYeTyxJPJFYlng+
# data 8VLilcSvE79N/C5Rl3gj8adEQ+LzxPZEW4W9wlHhpHBWdFK4KFwVnRVdFF0VPRQ9FR8o3BS9FX0U
# data /RUDFO6KgYpBCi/FMMUIxRjFWMXHik8UUxRTFb4KP4W/YppiuiJIMVMxSzFbIVaEKEIVUoVMEamI
# data USgVyYoURapijmKuYp5ivmKBYqFikWKJYrlipWKN4nPFWoVGsU6Ro9io2K7YochT7FLsVuxR5CsK
# data FUWK/YoDioOKQ4ojiqOKEsVJRZmiSnFWUaOoU9QrLioaFFcU1xRfKr5S/EvxteIbxbeK7xXXFT8o
# data tIobih8VPyl+UfxHcVNxS/Gr4jfF74o7ir8U9xR6hUFhVJgUZsUDxUPFI8VjRYviqeKZ4oWiVfFK
# data 8VrxRtGuYJQ8pZ3SXumgdFF2UfZU9lb2UX6o7KfsrxQqByjdlR7KgcpBSk+ll9JbOVI5WjlBOVH5
# data iVKk9FcGKlllkHKmcpZytlKslCiDlWHKeGWCMlGpUCqVKcpU5XzlAuWnyuXKFcpVytVKjTJDuUGZ
# data rcxRblRuVm5VblPmKncodyvzlQeUh5SHlUeVx5UlyhPKUmWZ8pSyXFmprFaeUZ5XXlDWKuuVl5TX
# data lF8pv1FeV/6g/LdSq7yh/EX5h/Ku8k/lPaVZeV/5UPlE+Uz5QmlRvla2K+nHKXlJNklOSc5Jrkmd
# data k7oldU/qk9Q3qV+SMGlA0uAkr6RhScOTxiZNTPokaWqSX1JAUmASmzQtaXrSjKTQJFlSZFJ8UkpS
# data atL8pLSklUmrkjKS1iVlJW1I2p60I2lX0u6kgqR9SUeSTiSVJZ1KKk+qTDqbdD7pQlJtUn3S5aQr
# data SV8mXU/6IUmbdCPpP0k3k/5I+iupMcmQRFQOqq4qN9UglbdqhGqkaqxqnOoj1XjVBNUk1RTVVFWg
# data aroqSDVLJVGFqMJU4aooVYwqThWvUqiUqmTVXNU81SLVYtVS1QrVBtUm1WZVrmq7Kk+1R1WgKlIV
# data q/arDqqOqI6qjqtOqE6qTqkqVJWqGlW96qLqC9VV1TXVl6qvVN+pvlf9oPq36obqF9V/VHdVf6n0
# data KoPKqDKpzKoHqoeqR6rHqmZVi+qFqlX1UkWSecn8ZNtkx2TnZJdk1+Ruyd2TeyT3Sv4wuX+yMHlQ
# data 8pBkz+ThySOTRyWPTR6X/FHy5OQpyX7J/skzk2clS5JDk6XJsuSw5PDkiOTo5ITkxOSk5ORkdfKC
# data 5IXJi5KXJi9PXpG8Kvnz5Izkdckbkjcnb0/enbwneW/y8eSS5PLkM8k1yZeSbyX/lvx78u1kQ7I5
# data uTn5SfLT5GfJrcl/J79KfpPcnkxS7FMcUhxTnFI6pXRO6Z7SI+WDlD4pH6b0Txmc4pnileKdMixl
# data eMrIlFEpY1PGpUxM+STFN0WU4p/CpkxPCUqZlSJOkaQEp4SkSFPCU2JT4lMSUuQpiSmqFHVKasqc
# data lPkpC1MWpSxOWZKyLGVFypqUz1PWpqSnrEvZkJKTsiklN2VXyp6U/JTClOKUvSn7Ug6lHE45mnI8
# data pSSlNOVkyqmUipTKlOqUsynnUs6nXEj5IuVqyrWUf6doU3QpN1J+TPkp5WbKrZRfU35PuZ3yR8rd
# data lL9S9CnmlAcpj1OaU1pSnqY8S3md0p5C1DZqO7W92kHtqHZSO6td1K7qLupu6p7qD9Qfqgeoh6q9
# data 1KPVY9Qfq8erJ6gnqz9RT1H7qv3UIrW/OkAdqGbV09VB6hnqWWqxOlgdopaqZeowtVydqFaoleok
# data tUqdrE5Rq9Wp6rnqperl6hXqdHWmOku9Xr1Nnafeoz6kPqY+ri5Rn1JXqCvV1eqz6svqK+pv1N+p
# data r6tvqH9W31T/qr6rvqd+pG5Wt6ifq/9Wv1S/UjOpNqlOqZ1SXVI7p3ZN7Z8qTB2YOjzVJ3Vs6oTU
# data T1KnpopSZakRqdGpcanxqfJUZWpy6tzUBamfpq5ITUtdmbomVZOakboudX3qhtTs1JzULak7U3el
# data 5qcWpRanHk8tST2Zeiq1KvVM6vnUutQvUr9N/T71h1Rt6k+pv6XeSb2b+jD1Serr1PZUxzkfzHGb
# data 03/OgDmec7zmjJwzas64OZ/MmTInYM60OcFzIudEzYmZkzhHNefTOSvnrPn/2Hvz8Caq/u8/ZRMr
# data CArKIkooS8vShb3soCigRVBRkb20gZbMTJLJTPYmk8lOMskEMkmahpRV9h1lERQQFLEgKCjcIqBS
# data FkFBQQVF+H3SDFiQ+7nv3x/f7/Vc13Ne1/XqOzNz5pw5Z2bOzPzVWcws+yz/LH5WcFZk1vxZy2et
# data nLVqllTeTp4hby/vIM+U95D3lfeT95cPlj8nf0E+Qj5KXiB/Sz5dXiQvlsvkM+Qz5bPkerlRbpJb
# data 5azcJrfLnXKX3COfLffKOfkc+Vx5WB6TV8gXyFfIN8o3yd+Rb5Z/IN8l3y3fK/9UfkD+mfxz+Rfy
# data I/Kj8i/lX8mPy7+Wfyv/QX5Rfll+Vf6r/Ib8L3l9rAH2ENYYa4I1xR7DmmHNsSewJ7GWWCusNfYU
# data 1hZrh2VgHbBOWCaWhXXGumA5WC6Wh/XAemG9sXxsEDYUG4Y9i72AjcBGYS9iY7Fx2OvYm9hEbBI2
# data GZuCTcWmYYVYMVaClWKzMCVGYhSmwfRYGWbGrBiL2TAH5sTcmAfzYQGMx+ZiIawcq8AqsQXYImwx
# data tgR7G1uKLcdWYCux1dgabD22AduIbcG2Yu9h27Ed2PvYB9gebC/2CbYfq8IOYV9gR7Cj2JfYV9jX
# data 2EnsNPYt9h32PVaNncd+wC5iP2GXsSvYz9hV7FfsN+x37Dr2B/YndhP7C7uFpeH18IfwR/BG+KP4
# data 43gLvBXeGn8KfwbviGfiXfCueA7eHe+B98R74/3wAfhAfBA+GB+GP4c/j7+Aj8BH4i/iL+Gj8Zfx
# data Mfgr+Kv4a/g4/C18Aj4Jn4JPw4vwGXgpPgsncAVO4Vpch5twFnfgbtyD+3A/HsTn4iFcwCvweXgC
# data r8Tn4wvwRfhi/G18Kb4MX46vwFfia/C1+Ab8HXwL/gG+E9+D78U/wj/GP8Wr8MP4l/gx/Dj+DX4S
# data P41/i5/Bz+IX8Uv4T/jP+FX8d/wG/id+E69PpBONiMbEo0RT4jGiOfEk0YJoTTxNSIl2RHuiA9GR
# data 6Ex0JbKJXKIH0YvIJ/oTzxHDidHEy8RrxDjiDWI8MZGYSsgJgjATFsJGOAgn4SECBE9EiThRSSwk
# data lhBLiRXEWmI9sYHYRLxLbCa2Ee8RO4hdxG7iY+JT4jPiMPEFcYQ4SnxF/Is4SZwiThPfEt8RZ4hq
# data 4ixxnrhAXCNuEHUUDRQPK5oomimaK55QSBUdFJ0VXRRdFdmKXEV3RU9FH8VgxQuKEYqXFKMV4xWT
# data FFMU0xUzFLiCUJAKSqFTGBQmhV3hVngUPgWn8CviigWKpYqNincVWxU7FbsVnygOKz5XnFScVnyr
# data +ElxWfGYsrXyKWV7ZW9lP2WBcoxyilKuxJS4UqFUKmmlRqlTmpRmpUXJKB1Kj3K20q+cowwpBWVY
# data Wa6MK+cpVypXKVcr1yjXKtcrNyo3K7cotyrfU25X7lDuVO5S7lZ+qNyn3K88pjyu/Fp5SnlGeVZ5
# data TnleeUF5UXlJ+aPysvJ35Q3lX8qHVemqpqpmqidUT6paqlqpWqs6qXJVearuqj6q51UvqgpUL6sm
# data qaaoilUzVDNVJSpCRarUKp3KoCpT2VWzVQFVSBVVlasqVfNVy1SrVBtV76i2qj5UHVQdUR1VnVZV
# data q86pflLdUDUgnyazyC5kNzKP7E72JvuQfcl8sh85gBxEDiFHkCPJAnI0+Sr5BvkWOZGcTE4lC8np
# data 5AxyJllKEqSCJEma1JMG0kxaSIa0knZyNuklOTJAziEryVXkanItuY7cRL5Lbia3kFvJXeRu8kNy
# data D7mPPEAeJA+Rn5NfkcfJk+Rp8lvyPHmBvET+SP5EXiavkD+Tv5BXyWvk7+R18g/yT/Immaauq05X
# data P6pupn5C/aS6hfopdRv10+pn1O3UGeqO6s7qLuqu6m7qHHV3dS91X3W+up96sHqIerR6rPpV9Zvq
# data aWpMjasVarParnapPWqv2q8OqsPqCnWleqF6uXqleo16rXqdeoN6o3qzepv6PfVO9W71PvUn6v3q
# data A+rP1IfUh9XH1SfVp9XV6nPqC+of1b+o61L1qQbUw1Q61YRqSrWmnqIyqI5UJyqL6kJ1o3KoPKon
# data 1YvqTfWhBlLDqNepN6m3qAnURGoSNYWaSuGUktJQWspMMZSVslEuykv5KZ6KUwlqKbWMWk5toz6n
# data TlAnqdPUd9T31BnqLPUTdZm6Rv1G/U7dpurRjekm9GN0M7ol3YpuTbeh29Id6Sy6M92V7kZn07l0
# data Ht2d7kH3pHvTfel8uj89gB5MD6Wfp0fSL9EF9Mv0GHoc/RY9gZ5IT6Jl9Ax6Fk3SFK2j9bSFttFO
# data 2ksH6CA9hw7RYTpCl9Mxeh5dSc+nF9CL6MX0EnolvYpeQ6+l19Hr6Q30RnoT/Q69hd5Kb6d30O/T
# data u+kP6T30Xvpjeh/9Cb2fPkB/Th+hj9Jf0sfor+mT9Hf09/QZ+ix9jj5P/0BfpK/QP9PX6Bv0Tfo2
# data LdGkaepq6mvSNY00TTVPaFpoWmpaaZ7StNVINRmaDpqOmk6azpoumq6abE2epqeml6a3Jl8zUDNY
# data M0QzVPOcpkAzWjNO84ZmkmaKpkgj1yg0Oo1RU6Yxa1iNXePUuDRujVfj1wQ1czVhTblmsWaNZr1m
# data g2aT5gPNbs1ezUeafZr9mgOag5rPNIc0hzWfa45ovtR8pTmm+VpzSlOt+UlzWfOz5hfNNc11zQ3N
# data Tc0tTZq2nvYhbUPtw9pHtI21rbSttW21Um2GtpM2S9tZm63N1fbW9tH21eZr+2sHaodqh2mf047Q
# data jtW+op2gnagt1E7XFmll2hnaEq1ci2n12jKtWWvRMlq71qH1aTmtXxvUztFWaudrF2qXaJdql2tX
# data aFdp12k3at/Rvqfdof1Ae0D7lfZr7Qntd9rvtdXac9oL2ovaS9oftT9pr2p/017X/qW9pb2tlejS
# data dHV0D+sa6RrrHtM9rmuue1LXQtdS11rXRve0rq2uva6jrpMuU9dZ102XrcvT9dL11eXr+un66wbo
# data BuoG64bqnteN0BXoXtaN1b2qe133hu5N3WTdLJ1ch+lwHaHT6kw6l86j8+k4nV8X1M3VRXRRXUxX
# data oYvrKnULdIt0S3RLdet063UbdBt1m3Rbde/rdun26j7R7dd9qjukO6I7qjuuO6+7pPtFd033u+4P
# data XZq+vr6Z/hl9B30vfX/9AP1A/WD9UP0w/Qv6kfpR+tf0b+jf1E/QT9RP0k/WT9FP1U/TT9fL9DP1
# data JXpcr9Br9Tq9Qc/orXq73qGfrQ/oY/ql+o36rfpt+vf0O/Tv63fqd+k/1H+k/0T/qf6A/rD+c/1R
# data /TH9Kf33+jP6s/pz+gv6i/of9Zf1V/TX9X/q/9JLDHUMdQ0NDI8YGhseNTQ3tDC0NjxjkBraG3oa
# data +hr6GQYYBhoGGYYYXjC8YnjToDRQBo1Ba9AZ9AaDwWJgDFaDzWA3OA1uA2cIGuYYBEPYEDFEDXHD
# data PEOlYb5hieFtwzLDKsNqw0bDB4ZPDV8ajhtOGk4ZThu+N1Qbzhp+NFw23DD8YfjLcNtQ11jP2MDY
# data 0JhufMTYxPiYsbnxCWMr41PGZ4xSYwdjR2MnY5axi7GrsZsxx9jd2NOYb+xvHGgcbHzeOMI4yviS
# data scA4xjjW+IrxVeM44xvG8cYJxonGycZpxulGwqgykkbaqDXqjUaj2cgYHUbOyBtDRsEYMcaN84wL
# data jAuNbxuXGpcZlxtXGFcaVxlXG9cbNxm3GHcZPzJ+bKwyHjZ+YTxu/JfxG+O3xmrjWeMPxp+MPxt/
# data N9403jI+ZHrE1MjUxPSkqa2pkynT1MWUbxpiGmoaZhptUpsok9FkMpWZPKagaY5JMEVMUVPcNM+U
# data MFWaFpoWm5aYVpjWmNabNpg2mraatpt2mN437TLtNX1s2mfab6oyHTAdNX1p+sp03HTCdMp02nTe
# data dNl03fSnKb1MWpZRllnWtSy3jCjTlr1dtqZsgHmYeYSZNVeYK83zzQvMC82LzIvNS8xvm5eal5mX
# data m1eYV5pXmVeb15rXmdebN5g3mt8xv2vebN5i3mreZt5hft/8gXmneZd5t/lD8x7zXvNH5o/N+8yf
# data mPebPzVXmQ+YD5o/Mx8yHzZ/bv7CfMR81PyV+Zj5uPlf5q/NJ8zfmE+aT5lPm781f2f+3lxtPms+
# data Zz5vvmD+wXzR/KP5J/Nl8xXzz+ZfzFfN18y/mn8z/26+bv7D/Kf5pvkv8y3zbbPEkmapY6lrqWep
# data b2lgecjS0PKw5RFLI0tjy6OWJpbHLI9bmlmaW56wPGlpYWlpaWVpbXnK0sbytKWtRWppZ8mwtLd0
# data sHS0dLJkWrIsnS1dLF0t3SzZlhxLriXP0t3Sw9LT0svS29LHkm/pb3nWMtzyvGWs5RXLOMvrljct
# data 4y0TLFMthZbplhJLqWWWhbCoLKSFsugtZovVMtvis/gtIUvMMs+SsFRaFlgWW5Za1lrWWTZYtli2
# data WrZbdlg+sOyy7LXst1RZDlqOWI5ajllOWU5bvrVUW85aLlh+slyx/Gy5avnTctMiYdKYukw9pj7T
# data gHmEacQ0ZpoyjzPNmSeYJ5kWTEumFdOGkTIZTEemE5PJZDGdmS5Md6Yn05vpw/Rl8pkBzCBmCPMs
# data 8xzzAvMi8xJTwIxmXmXGMeOZCUwpM4tRMRaGYWyMnXEyLsbDeBkfM5cJM1EmxlQwcWYeU8nMZxYw
# data C5nFzBJmObOCWcmsZtYwa5n1zAZmE7OZ2cZsZ3Yw7zMfMDuZXcxu5kNmD/MRU8UcYA4yXzJfMceZ
# data fzFfMyeYb5iTzLfMGaaaOcecZy4wPzAXmUvMj8xl5grzM/MLc5W5xvzGXGf+YG4yfzF1rA2sD1vT
# data rY2tj1qbWJtaH7M+bm1mbW590trS2tr6jLWbNdfa3drD2seabx1sfcE60vqi9SVrgXWs9RXra9Zx
# data 1tetb1knWKdZZdaZ1lIrbiWsSqvKSln1VoPVaDVZy6xmq8XKWFmr2zrbGrAGrVFrhTVunWddZH3b
# data usy6wrrRus36nnWndZd1t/VD60fW/dYq6/fWc9YfrJesP1qvWq9Z/7TetN6yStg0tg5bj63PNmAb
# data sY3ZpuzjbHP2KbYN+wzblm3HZrDt2Sy2C9uV7cZms7lsHtud7cn2Ynuzfdi+bD7bjx3ADmaHsyPY
# data UexL7Bh2PDuBncqWsASrYJUsyapZitWzBraMNbMWlmXtrJudzXpZjvWzATbIzmEjbJQtZ+PsPLaS
# data XcAuZpewb7PL2OXsCnYlu4pdza5h17Lr2PXsRnYTu5ndwm5ld7Dvs7vYPezH7D52P/spW8UeYA+y
# data n7GH2c/ZL9gj7FH2K/YY+zV7gj3JnmJPs9+y37Nn2Gr2LHuRvcz+zF5jf2dvsH+yabY6trq2erb6
# data tga2h2wNbQ/bGtketTWxPWZrbnvC1sLW2vaUrY0t05Zl62rrZsu25dq623raetl62/rY8m39bP1t
# data A21Dbc/ZXrCNsI2yjbGNtb1ie9U2zjbBNtE2yTbFNtU2zVZoK7IV22S2GbaZthJbqW2WTW7DbLiN
# data sClsWpvOZrSZbGU2h81p89j8tjm2ubaorcIWtyVs823LbMttK2wrbets620bbBttm2zv2jbbtti2
# data 2rbZttt22Hbadtn22j627bdV2T6zHbF9aTtmO2H7xnbKdtr2ra3adsH2g+2K7WfbL7brthu2v2xp
# data 9rr2evYG9kfsjeyN7Y/am9gfs7e0t7E/be9g72jvZM+0Z9m72/PtA+2D7C/YX7G/aX/LPsE+0T7J
# data Xmgvspfa5XbMjttVdrWdtmvsOrvBztpddrfdY/fafXa/PWIvt8ftC+xr7Rvsm+xb7Fvt2+w77B/Y
# data d9n32D+x77cfsB+yH7Z/Yf/S/o39lP20/Xt7tf2s/ZL9iv2m/ba9keMxRzNHC0drR1tHO0dXRzdH
# data X0e+o5+jv2OAY6BjkOM5x0jHKMeLjjccbzmmOIodJQ7SQTn0DoPD6DA77A6Hw+UIOCocccdixzLH
# data Cscax1rHOsdmx1bHLscnjs8chxxfOI46TjjOOC44/nTcdtR3PuZ80pnp7OzMdw50jna+7BzjHOt8
# data xTnOOcE5xTndKXdiTsKpcuqdBqfRaXKWOc1Oi5NxWp2sc7bT6/Q5Oedcp+CMO+c5FzkXO5c6lzmX
# data O1c4VznXOtc51zs3Od9xvuvc5tzp3OP8yPmx8xPnfuenzoPOz5yHnIedR5zHnMedXztPOk85zzgv
# data OH90/uS84vzZ+YvzqvOa87rzhvOWU+Kq46rresjV0PWwK93V2PW4q5nrCVcLV0tXa1cb1zOudq4M
# data V3tXR1dnV46ru6uXq69rgGuwa4hrhGuka5SrwPWy6zXXm663XNNcRa5il8xFuJQuyqVxGV0mV5nL
# data 7GJdNpfD5XZ5XZxrriviqnQtc610rXKtdq11bXS949rm2uHa6frItd/1qeuw63PXF66vXadd1a4f
# data XD+5brhuueq6093N3E+4n3Q/5W7nznD3cPdzD3QPdQ93P+8ucI92j3O/6X7LXeie7i5yF7tl7hJ3
# data qVvuxtyEW+km3Vp3mdvstritbtZtdzvcbrfXzbnnuMPuuHuhe7F7pXu1e717s3u7e5d7t3uv+yP3
# data J+6D7s/dR9xH3cfcx92n3N+5v3efcVe7z7uvuH92X3Vfc19333DfdN9y1/Gke5p6Hvc087TytPY8
# data 5Wnn6ejp4unqyfP08vTxDPMM90zxTPXM8Bg9Fo/VY/M4Pbs8uz17PHs9H3k+9uzzfOLZ7/nUU+U5
# data 6PnMc8hz2PO550vPvzwnPCc933uqPWc9Fz2XPVc9ktkPzR48e+Rs/WzP7Nmz585+yNvJO8OLeed7
# data F3gXehd5F3uXeN/2LvUu8y73rvCu9K72rvGu9a7zbvBu9G7yvuN917vZu8W71bvNu927w/u+9wPv
# data Tu8u727vh9493r3ej7z7vJ9493s/9VZ5D3gPej/zHvZ+7v3Ce8R71Pul9yvvMe9x77+8X3tPeL/x
# data nvSe8p72fuv9zvu994y32nvWe8573nvBe9F7yfuj9yfvZe8V78/eX7xXvde8v3p/8/7uve694f3D
# data +6f3pvcv7y3vba/El+ar46vrq+er72vge8jX0Jfue8TXyNfY96ivia+p7zHf475mvua+J3xP+lr4
# data Wvpa+Vr7nvK18T3ta+uT+tr5MnztfR18HX2dfJm+LF9nXxdfV183X7Yvx5fry/N19/Xw9fT18vX2
# data 9fH19Q3zveAb4RvlK/C97pvgK/RN983yyX1qn86n9xl8rM/h8/hm+3y+kC/qe5p7hmvLteMyuPZc
# data B64j14nL5LK4zlwXrivXjcvmcrhcLo/rzvXgenK9uN5cH64vl8/14/pzA7iB3CBuMDeEG8oN457l
# data nuOGc89zL3AjuJHcKO5F7iWugBvNvcyN4cZyr3HjuNe5N7jx3FvcBG4iN4mbzE3hpnGF3HSuiCvm
# data ZnAzOTmHc0pOzVEczWk4LWfl7JyDm815uSAX4iq5Rdx6biO3iXuH28Jt47Zz73MfcB9ye7iPuE+5
# data Ku4g9xl3mPuS+4r7F/c19w13kjvFfc+d4c5zP3AXuUvcZe4q9yv3O3edu8H9wf3J/cXV9z/sT/c3
# data 8jfxN/c/7X/G39af4W/v7+zv4u/mz/Hn+rv7e/v7+fv7B/mH+of5n/UP94/wj/SP8r/of8n/iv9V
# data /1v+Gf5SP+bH/Qq/0k/6Kb/Gb/Jb/Fa/w+/yB/y8P+SP+xP+lf5V/rX+Df5t/oP+GYGZgZJAaUAe
# data wAJ4gAgoAsqAKkAG1AEqQAc0AW1AF9AHDAFjwBQoC5gDloA1wAZsAXvAEXAGXAF3wBOYHfAGuIA/
# data EAjwgWBgbiAUEALhQCQQDZQHYoGKQDyQCFQGFgWWBZYHVgbWBdYH3g1sDewIvB/YFdgd2BPYG/g4
# data sC9wMHAocDjwReBI4GjgWOB44OvAicA3gZOBU4HvAmcC1YGzgfOBC4EfAhcDPwZ+ClwJXA38Hrge
# data uBH4KyDh0/g6fF2+Hl+fb8A/zKfzj/CN+SZ8U/4x/nG+Of8k34JvzT/FP80/w7flpXw7PoPvxGfz
# data OXwu35vvw+fzA/iB/GB+GP8sP5wfwY/mx/Bj+Vf4V/nX+Df58fxEfjpfxMv4Eh7nCZ7iab6Mt/AM
# data z/I23s17+SA/lxf4CF/OV/Dz+AX8Qn4R/za/gl/Fr+HX8uv49fxGfhP/Dv8uv4Xfym/j3+Pf53fx
# data e/i9/Mf8fv4g/xl/iD/Mf8F/xX/Nn+C/4b/lv+PP8uf48/xF/kf+Mn+Nv87/xd/i6wTrBVsFnwlm
# data BNsHc4Pdg/2CzwVfCI4Kvhh8KVgQHB18OTgmODb4avDN4ITg5OCUYGFwerAoWByUBUuDs4JYkAgq
# data gsqgKkgGqSAd1AS1QV1QHywLmoOWoCPoCnqC3qAvyAX5YDA4JxgLVgQXBhcFVwRXB9cE1wY3Bd8J
# data bgt+HPwkuD9YFTwQPBj8LHg4eCJIzfHPWTNn35zBc2fNDczdP/fLuYND8pAj5Ay5Qu6QJzQ75A35
# data QlzIHwqE+NCc0NxQKCSEIqHyUCxUEYqH5oUSocrQ/NCC0MLQotDi0JLQ26GloWWh5aEVoZWhVaHV
# data oTWhtaF1ofWhDaGNoU2hd0LvhjaHtoS2hraF3gttD+0IvR/6ILQztCu0O/RhaE9ob+ij0L7QJ6H9
# data oU9DVaEDoYOhQ6HDoc9DR0Nfhr4KHQsdD30dOhH6JnQydCp0OvRt6LvQ96EzoerQudD50IXQD6GL
# data oUuhH0M/hS6HroR+Dv0Suhq6Fvo19Fvo99D10I3QH6Gbob9Ct0K3QxIhTagj1BXqCfWFBsJDQkPh
# data YSFdeERoJDQWHhWaCE2Fx4THhWZCc+EJ4UmhhdBSaCW0Fp4SnhaeEdoK7YQMob3QQegodBKyhM5C
# data F6Gr0E3IFnKEXCFP6C70EHoJvYU+Ql8hX+gn9BcGCAOFwcIQYagwTHhWGC48L7wgjBBGCS8KBcJo
# data 4WVhjDBWeEV4VXhNGCe8IbwpjBfeEiYKk4TJwhRhqlAoTBeKhGJBJswQZgolQqkwS5ALmIALCkEp
# data qARSUAsawSKcFy4IPwgXhR+Fn4TLwhXhZ+EX4apwTfhV+E34Xbgu3BD+EP4Ubgp/CbcESTgtXCdc
# data N1wvXD/cINww/HA4PfxIuFG4cfjRcJNw0/Bj4cfDzcNPhJ8Mtwi3CrcOtwk/HW4bbhfOCHcJ54S7
# data h3uEe4Z7hXuH+4QHhAeGB4WHhIeGnw0PDz8ffiE8IjwyPCr8UrggPDo8Njwu/Hp4YnhquDA8PVwc
# data nhkuCZeGZ4WxMBmmwnRYE9aGHWFn2B32hrlwIMyHQ+FIOBouD8fDS8PrwhvD74a3hreHd4TfD+8M
# data 7wrvCe8NfxT+OPxJuCp8IHww/Fn48/DR8Onw+fCF8A/hy+Gr4d/Cv4dvhG+FJZG0SL1Ig8hDkYaR
# data hyONI49GmkSaRZ6MtIk8E+kSyY7kRXpE8iP9IoMjr0Zei7wReSsyMTIlMi1SGJkekUVKI+oIFdFE
# data TBFHxBvhIsHInEgoEo3MjyyKrIysjqyNbIhsipyNnItciPwQuRi5FPkxcjXya+S3CB3VRLVRXVQf
# data NUSNUVO0LGqOWqJM1Bplo7aoPeqIOqOuqDvqic6O+qJcNBDlo8Ho3GgoGo5GotFoLFoRjUfnRRPR
# data yuj86ILowuji6JLo29Gl0YPRw9HPo19Ej0aPRY9H/xU9GT0VPRc9H21c3rQ8p3xc+evlReWy8pnl
# data JeWl5bPK5eVYOV5OlCvKleWqcrKcKqfLNeXackO5qbys3FLOlFvL7eWOcme5q9xdPrvcW86VB8r5
# data 8mD5nPK55aFyoTxcHimPlpeXLylfVo7F8BgRU8SUMVVMHaNidEwT08Z0MX3MEDPGTLGymDlmiTEx
# data a4yN2WOOmDPmirljs2PemC8WiPGxYGxObG4sHIvEorFYrCIWj82LJWKVsfmxBbGFsUWxxbElsaWx
# data ZbF1sfWxd2ObY1ti22LbYztju2K7Y3tjn8aqYodjX8SOxU7Fvo2djV2M/Ri7HLsR+zNWt6JhRZOK
# data ZhVtK9pX5Fb0qBhQMbBiWMWzFc9VDK94vmJExciKURWjK8ZUvFIxrsIUt8StcTbuiDvjrrg77o1z
# data cX+cjwfjc+KhuBCPxSvi8XgiXhmfH18QXxhfFF8cXxJ/O740viy+PL4yvjq+Jr4uvj6+Ib4xvin+
# data Tvzd+Ob4lvi2+Hvx7fEd8Q/je+J74x/FP47vj38ar4ofiB+MfxY/FP8ifiR+NP5l/Kv4sfjx+In4
# data N/GT8VPx7+JtE9JEu0RGon2iY6JTIivROdEl0TXRLZGdyE10T/RI9Ez0TvRJ9E3kJ/ol+icGJQYn
# data hiSGJZ5NPJcYnng+8UJiRGJkYlTixcRLiYLEy4kxiVcSryfeTIxPTEhMTExKTEkUJYoTMxIzEyWJ
# data 0sSshDyBJfCEMqFKqBPmhCXBJlwJd8KbmJOYm5iXqEy8ndiU2JJ4L7Ej8X5iT+KTxIHEwcRnicOJ
# data I4ljia8TJxLfJE4lTie+S1QnziUuJH5IXE7cSPyZuJm4lXiksnHlo5VNK5tVtqhsVSmtzKjsVplb
# data 2beyX+WAykGVgyuHV46tfKXSUslU2irtlY5KZ6Wr0l3pqZxd6a30VZZXxiorKisr51dKJIMkEslQ
# data 8BExm4rZSczeYtYVs4GYzcV8VMzGYnYU83Exs8SsI2ZLMR8WM13MOzR/+rYlTfxdTzye5PKIl1+v
# data WVdXrOvO9mLQ3PrW/heGj5EYMyi9UpbRP6NYNj2jW4ZCnfpZWkjAElGIJzcVkQq1OptSKLCiksJS
# data Int6oVoGWzUyUl2qIKBA376wWEgWlZRSsqLkv2qFdYV4cZ9eGWUSBAKBQCAQCAQCgUAgEAgEAoFA
# data IBAIBAKBQCAQCAQCgUAgEAgEAoFAIBAIBAKBQCAQCAQCgUAgEAgEAoFAIBAIBAKBQCAQCAQCgUAg
# data EAgEAoFAIBAIBAKBQCAQCAQCgUAgEAgEAoFAIBAIBAKBQCAQCAQCgUAgEAgEAoFAIBAIBAKBQCAQ
# data CAQCgUAgEAgEAoFAIBAIBAKBQCAQCAQCgUAgEAgEAoFAIBAIBAKBQCAQCAQCgUAgEAgEAoFAIP6H
# data 6JgvkVT3lUhGWiWSa6skkuEJieQ65E1QsloiqQc2BBuBTVenyh2CbUfAY+AJ8DR4BjwPXgKvgDoo
# data N9wN5cECcCzYEGwEjgOngRioA+0gD8bBZeAmcCdYBR4Dz4BXwJvJOjwSSXNQCm5xwrG6YD0ogW31
# data arXRNJk22AZl6sH2pmAbsAPYDewFDgSHgwXgeLAYxEAK1IEMeMSZ8rSYEltKnyOVl5wp7YmU42wp
# data rzhTSoWU15wpG9pSXhd/l8A4TQPHgzehzp2r/nO/9kCZqlX/7F83GJNenr/7OBB+DwcLwHHgJLAY
# data xEAKNIFukAejnlSf50Ou8qSujebQlhTsBuaDzaG9NuBAcCR4Itl/cKg9tW445BbYdw94Caw3WyJp
# data CWaJ2UvMgWKOAyeJiYEMyIOLwZ3gPvA8eB1s6IV9QCnYC9SBbpAHl4HbwT3gEfA0eBNs6IN9QCnY
# data C5wELgZXgVXgMfA8eAWUcDCeYBbYCxwHFoMUaALtIM+lrr045DJwE7gTrAKPgCfAM+A1MZv6oW0w
# data T8wCcDxYDNpBHlwFbgH3gFXgCfAS2DQAYw1mgb3EHAgOB8eCxaAykLqXGDF9YsbFXCzmPjGPiHlF
# data zIZ8KgeKOVLM8WJOE5MS0ySmT8zFYq4Ss0rMI2JeEVMSTGU9MZuL2UHMkWJOE9Mkpl3MxWJuF3MP
# data 5Hmw3hy4DkAejIOLxVwl5hZwD1gFngEvgTfBpnOhj+A0UAnqQDvIg3vmpq6XE5BnwOtg81BqbpKK
# data 2U3MgWIWiDkJshhUggzoBneCVeBp8BJYD+aC5mAHsBc4HCwGF4ObwD3gkeR8AdYLwzUAZoEF4Hgx
# data p4lZAlIgA7rBEBgHN4FV4BHwNHgJvAk2jEDfwTZgFpgHDgRHguPBYjFNYDSSGodVkJvAhnDse8Q8
# data LeZ1MVtGU5kv5lgxKTF9Yi4Wc6eYx8S8KWaj8lR2gBwLTgIxkAJ5MA6uAreDVeAJ8BJ4DWwag36B
# data 3cB8MQtAJagTkwFDYBxcDK6LpZ4pO8U8JmbzilRKxcwTc5qYJjH3iCmJp7KNmHliDhVzpJhjxaTE
# data tEPy4CrwCCiZB2MJjgfng9vBRonU+nzIkeB4sBjEQB3oBs8ky1RCWbA5KAUHgiPFxCpTz1pezPli
# data rhJzu5jJ6yCZe2D5EHgCvATeBPPmQ13zUzlczAJwHDhJzGIxKTEZMX1gdH5qvBdDrpqfynXgFnCP
# data mEfA0+AlULoAziE4ECwAS0AK5ME4uBOsEvMIeAI8D0oWwjUENl2Yuu+lkHlgATgexEAKjC9MzfPJ
# data XAXuBA+Bl8CbYKNFMJZgNzBfzJHgWNANLgbXgVvAneAJ8LyYV0DJYqgDlIJZYuaBA8GRYo4FS0BK
# data TAbkwSi4DNwkZnIc9kBWLU5lcvkI5GnwCng9uW4JHOeSVI4Ex4LjxcTEdINRcL6Y68TcKeYR8Dx4
# data DWz4Nhzv26ksAUNgHFwFbgGPgGfAa6BkKYw3KAUHLk09l0ZCjgOLk8ugCXSDUXAxuArcDu4DD4Gn
# data wUvgTbDhMpgDwDwx88UcKWaxmBhoAt1gFFwGbgF3inlMzNNiXgGvg5LlsD+YB+aDQ8UcK+Y0ULk8
# data db+ZIO0gD84H14E7wUPgafA6WG8FXCugVMwsMXuJmQ8OBQvA8eA0sARUgibQLSYPbgK3g1XgETFP
# data iHkJvA7WWwlzDdhtZerdeaSYY8WcBqkETaAPDIFxcDG4CtwC7gMPgWfAK+BNsCG8U7YEO4jZTcyB
# data ye8CcCw4DcRABvSBITAOLgZXgZtWpcYtDYZ5JvxpBDk8QyJpDBllJJJWkFt+qSN5CrIe2BrcDstt
# data xOVfb91WbIL96sPvKljRIJmwnA55FPIRyKbgE+L3S13xbx34OxK2N4d8DGwB3pSmfg9/SCJ5PNku
# data NN4MsiH45+3biuTPW5D1YPttyOQxX4FcCI3+Adm97n//HdX0dp27v8dm/N/vg9B3+Pv3IRjTfcnv
# data H/A0eCn5LcLCtQq5Dr5VtoA8/I4mvxnAZcn14HZX6jtmvPhdUyJ+10yCLAYxcGBaXUln+O7kZsB5
# data Hp1q73Yt/qe/eWu387/RHgKBQCAQCAQCgUAgEAgEAoFAIBAIBAKBQCAQCAQCgUAgEAgEAoFAIBAI
# data BAKBQCAQCAQCgUAgEAgEAoFAIBAIBAKBQCAQCAQCgUAgEAgEAoFAIBAIBAKBQCAQCAQCgUAgEAgE
# data AoFAIBAIBAKBQCAQCAQCgUAgEAgEAoFAIBAIBAKBQCAQCAQCgUAgEAgEAoFAIBAIBAKBQCAQCAQC
# data gUAgEAgEAoFAIBD/m4x47rn+0qzhsumlhYS0e4+cXjl52b07i78kw3pAkUJZ4fRSSVoW/KzfN3uY
# data pEH6Q8Mapj1cJ73e4/WapTVPeyKtRd2Waa3SWtdpk5aRJslRl6gpkiqcLskhFJQsZyZB50ynS7Hi
# data 7NJiSU4pQclIpaRmbUmhukSSU6wn1Ho8lRSZ2qKRkepSBXHPwlTYRsqwZLnUDyVGJesrhb+UTAd/
# data Z8ACbFIUF1KFkpxhr47OkelKi3WSHFnJ1BlkIS4Tj2jYs6OyqcKZ4pKysEheOFOWqmpqIUkW6lNV
# data 3fmdrK6mQVJRc5SFeGkRHJmCSm2S5ExXqyU5RQoclxFUqt1CiiJLp9OUTP3/51w8Aj4E1gGptJQd
# data am2vJ+YzYJpYLpqWslWtcmlidgJ/u31bkSy3KS1ly1r11BPNE9tOlqtKSympC2c7FTVlmoL54nJN
# data uXopj6b9s92h4G2x3YUNUk6r1W4d0dHgLbFcvYdSJvetL9Z1p/wk8GFxn+EPpdzS6t5+NARlYrln
# data wZvSlCPTUttb1CpHiPU3SNaXkbLRA8a5tFa5sRkps+rcWy4pVaucrkNK6aS/yzUU01CrXJRJ2fAB
# data 7TK1zu98JqWu/J/l3KlyShayZeu0GpP1Nbqv3Nxa9UmhTNJ6D2h3Xq3rrwOUSSp9QLmVtcoNhzJJ
# data qQeU2wo+Kl4zW36pA/6z3aR7wSZiue1Qbvu/KXdY7Eey3E4otxPKjW30z3ZPimOcLNf0dh0wTXJF
# data vK5qXy/natV358quekC7l2qVq4K/VVAuf9c/2/1FrLfmntldF6wjGT6+7j/K/S7Wl3dnPZR75r77
# data N038AXsr76zPgHI9H3Cf/92HFK9DuaYPuC/vB1PMLCVguv6ffL7kAX17965J4L7s3r1v3x531onr
# data +/bs00sizfvfePjRaqqQlEr/X332t2+XO72UyFWXpLeXvjZ2+PjsgtIiGaGWZY8qhidZ6YxSGdlf
# data OmzE2ILsnvBWoCAwfbpaRkmzZXQ6jReq5dK8vn3TpxeqZYNKKEqp7p+bqyxUq5UKksqZXoqVJk0+
# data FnN1d9dn11xyuVrZ9FwVWaQolqUXFhUpaIJSD8pNPktzMV1en1ycVpcWZd/Zkl5EymqOpxAb1OHO
# data ytw7DaTPKCzFsjpLjVIlCe8WM6SZxgxcplbDEz2jf0ZHdUbZJCJTmtGhe8YAKbwNUNLuA6Rl6dA1
# data rPievTqqU6WkJukstYKYUYrBewp0FVb2yEjukq4kZcpCUjZVPISpakpBypJ1pEuBGQpSmtxMUNJS
# data QlrTGdjVeOd4O+Z2KYNqihU1hZNMlGYXQ4nUPhnSydJOnWBdO2l2wT/XZo+5Z53JJCVlFE3CC9vd
# data 6pQyEi9VJ9+T1IM6ZBU8N3VYQcGg56SYWpqN1Wqn8wN3LoJzmCzzdx0ZyV4MSaLtYhoiou3S+e6+
# data A2A41YVFNVUUKwhZzY/SGakuJCu70/P7u1Zr/QApVSIj7h4FLi8uhSHHpX3z8u4p2GNwbrFMk0vQ
# data GJY8fHHkajdwf6dmlKbXGuP/4lBqjfP/qd7/NMp39/3nOP+bMS4mtbrsGiZJYXhhWOFvUQmuKP7H
# data MNSqsfbo1wx6zZD/faOIxz4x1c971t836FBkxj92rT1ID9hSM0z/aOxBJ0Bcl5f+7+6f5I7JO1ia
# data eX7T29WBzdWro9XssrPzbBfK+TNbuLOrF51bsOZ7hs1M1ypIOYw5LqdkuDJ5XnMpXFkzX2Qn54Fs
# data FZkzvoaaoU/d6unqQo2seFA6RRYqpZkknuprsqbcEllhMXxXwD1J4snLLrUaFlPDScCKmp3vjpj0
# data zu6p1QOgi5nS58ePGifWnmoxUzry9bHSUS+Pk457/tXR6aRMRcvUFMwSWTXj0V76qmyWrIiSKmo+
# data agyyYhgimBlh0lVLZRpoRZtsCtqTqmUklIF7S6YmMilpYTEsUaVwDRVKkzvm1NRHY6U4NAvH1adX
# data 6gIVpzOaxKSDpMn57870BxNbLq0ma2b8ouTmbNUM9WvS7GwlqaAU0szUHJ4JKwgFrNLppZldMqWT
# data 7l4o2dlFCoKAY8+mSnGZgqakPWEdXqirWZb2FRdg4pQlj0/as0ffPvm19x8mzRytMJRiWGFu75y8
# data zOQl+39+bEizh99/tlJHMaN0pjQ7vXN6cpKFS0IcZCibfBblzpQRMrKQkqXuwdTFdTYy/+xG4fwH
# data ibP+JdVzQ9Vzl6f+nvWsPDffejbOVc9eUHOVTYRasmqeDvAjWX+GNHNoTvJJlZmsrX/nDBjWvNQF
# data n6r6nuriK85/EKquSJzZ5jv33iaouqZSGO1BD6i15rsStok1p8tl+n9bLPW0nApF7pQW5xNYUzOP
# data ZGaaukxsV5htGJY9IS+739TsyTCPiJ2v6WS1a/VZbk1yIAR38qjuTCHJHhvbQzVlMLqYDL7882t3
# data 78E732kdjj7Zes1JzrxzNsUb/N6TWdL7zvrs5E+aKslVFxUS2fAqMCSzS8bf/RtU06WaqbCm2vu7
# data EV9XPY+p3Y30Wt2A4xG70bt7jwd0476d7+uGFEZwYv+ZcDuX9J88+T82nBq/e18gamoySe8+GWbC
# data pCfNfl4lzZxy3/BMujs+k/7TAE0aMhHOKpxbOLE5uf2HDOo0tWNXc/bkrh0y/8sedupghCNr32XS
# data kLJOqZ5mdLpvyDtl3H38/Dfdbi99PjnzwJNfOh0OuhhmspeHv/jamJdhQitSkMU50lEzpIWEVEYk
# data WyGlM0gFnlxWYMmlUgLevGEmoOA5CFWlHhNqmNrwQgzepHCoDd6n/p4kS3F4n+tWMy8mR0ZBlhpq
# data 9pVipYRcqqZgVpEmJwp1TrqKhJvo75OSmv7E05KcB2tmBSh059yryLtXcOkbz455VZv30oiZii6d
# data 705cKnJqaqIxqsiOHQd1Kbv/tUkscOcKunuquuYmryFoqvbT+p79UrsMSj7xU6ugifZ/V1iWurMH
# data ZZoyBw3KvHN2/q7w/npT94CKTN4CM2XSHr3uPLD/Xg13Ro+8Xvl/b8jKSm2TdpT26gyzW7ZMdWd+
# data q2nozj2YWqhpruYdfio8I3Aldff99+/HZrJb979l/Jt3825w39/5lTyT972xi5WlTl9NXTJMLfvP
# data lT64qruVwLtJ2T2dgJePtZvPhZbVnsqlw5RKaeoWuLzdV7313er4srMe79n4tjNbZsM7yfk1i2vu
# data L0KhrfmOKIIHYjZc9dkzuktzodqiXFqZfDAmPx1kRPGg5EBnQeHO0q7S7n17d+6cjhWqqUH5fbrn
# data dU/XlsBTM3U6kkWS5yn5OIP9aoZS/GpQYzKYTHqmXrkf+OhTKjBsyP1Tac0FD09NqpSgZel3rpP/
# data 9iF3z45w01Kyf/uMqlVB7Tfemp3u3mNJajp9d4JPrcnrl9e55sCSw5Js/+6ONYdx7w19zymv3rzh
# data 7nmC8/jA85RRlnlvaz3z70xzdx/VUM/5D1xn45Wpei64uLPhdefK36veIYgPmjv75/09OaRe6sYW
# data ktDV5AcyHKhCUwpTXDa85NMwc70mo7KfUyjkpfC2k3qJyZG+LKt5sytVK7FCffJGwXPuqbCopnzy
# data C6NQK5dm3rNNKqUUmEIrI7M6wICZpblT4JM8O7VH/4kT+6uVhUWy5NMrV7wxa6Omp2flTpk4pf/k
# data LveW7ZaR0XmAFI6nlIJ6uym7ZQyoWZEsP4nskNtNmpHRTaqc2H1y5wH/qBVufdgpeSwThxdPnjhG
# data MXniaHzyxGGFkyeOKp088WVi8qDc5HRT+8DbQekBtQ+hWIEXlhKDJuUMueexmDVxwCTy72KmDp1z
# data O0sJmY568GEkj7BmUF57/rXXhg8bN2zQ30/OjlO7DcrpOik3+dyESv4/dr49Lqrr2n/vOfM4M7yG
# data hwqIOMyggggMIwq+EmaYOTqiYnykaEzNCKNQeWUYLca2gknTvNo8sImKSUxj2zSPBny0koRimsSb
# data 9saGSdoUo9Y0UUcZTWZQMyMoc9c+5wBHYm7v/f0+937uH/vrZ7nXOnuttffZe+3XnHOAHXfDPKL/
# data LzxZ4ZizEjbjduu8u8CLYLypquKWtj8cJduWWGFuIP5IcaQRwDJzKJphhpqjIzMWuTqNr9EoD1NG
# data b4BvjjxxxhXjRX/zhoeMAYhpYQxATJ/pfPBsx4Gzj7ed2//CuT0PCxvVs4+/fqbrWTh1eXc/IMS6
# data sNXj5zZpUf+fp7ebopA/lA0f5UaOuLn8lkj4jUg8zH1zEy9Wl6+r95HfnWtqvkVdpVuy4da5bfhI
# data B/1Qs1l6mht1nv3vFykeNG9di29OWZKFRnB77qEnzj7yvDBT3eSFP1YaxclneLXn1w5hgtTwv74I
# data 1fW+9vDZP/xYmA3P/+7H55753a3nMo3w+9+9ruz62g3/s78x/qe//5qMppkF+aN//zXOMNHff/83
# data sM22iMN45OkAgzL4ZwWXVAjlk+dumH94pshHOqSBvBQ0nn/elGBCaIhY8ZnH0LMS8twlX0JFWKCh
# data fEbyzHLouWWSmIdv8azioEkghfgkg+TvGSSEeaqGC41YKJfkk2dS+wYJYZ5CIIfEeg0/r8M3P19N
# data l+QR0plGaAcSaCjvjrPuilu1pVJ8RroM8qX1q4AyKvDI/ZE0QWyH+UtWourZkwtOfPi3h6fbPtnc
# data d/+Z39euPDYrFxbA3OqKbNjHbmrMdrhqKtfnNNTlTJc+G8L/hf5NVwz1q0by5JXI49ADEr04oLsk
# data sh7oOYlMBshto/TxKPl7o+Spo+TFo2TXKPmNUeUZR+WvGCWPlcixQAWj8tlRMjdK/0+jytOO0k8Z
# data JaP166s3NVSi+k3u8kqHCznW1bncqMFdUVWL1q51NMAOwb2WzMJo/QanuwFyXNXOWlTjrIH9GZHK
# data G+priX7dJje5Wl6/hb9a6QLz8kbH2vVVtY5qOOySzBo4+cJlCIPytWSKcq8lmyPkclQ1OBG5SsJh
# data Jpq/yG4pXmvKyUdr7SsWr4UNgnNDVYPb6VqxuLgaVoUVjnXVxM+Gmrpa0c9aQfWWisMxIuPH0ci/
# data W0lkJD4iabeEqqooYrtDlEnsk2fue8U0FMbiM3gZn54BeQwMhvMkhTi9SNJIhPwkjUHoCkmh4a+T
# data NB6hlyAdC4PmVZKCXRtJYdAdJCl5H4Ck0OlvkVSN0BGSQti/S9IIhN4nKfj/gKRQ026SRiP0V5LC
# data TfSQFALjJElhgH5G0jEQR0XZF95CyMc2dZ6Xf5Z9Vv7Z82ejP3v8M9b/h7Nr+mEUHH3884l/fuzz
# data Nf1vnR3iV0j4RRLeKuHnSvh8CT9NwqdL+BQJnyDhIyW8XMJfvzbCX5HwF4HPvuAvLerDaadD77bf
# data W/La1z+YN2CNeS2DuyvEGJMrw8GDX+k6sC4Krnee9z/+PXsGt8UaDj79VdYaTVafpzj1wFW07cuP
# data ovpOFitaUHq0YdqKUn/Y9MRvjl3ApgwOGxS7mR2oBfuTbqCMT7sVO6MC09TI/8x1FIhRoACriXz5
# data EnsH18Qt4Dam/CmEilQtxy5EWn8aKixC/sxrWu4ODvknXcOG3sSHQ6xRNqAJqgIRMuVT+6821e3v
# data ibr61frSK2+5DtSH07a+EdW3rd7UNJu7/8q24mD9gaa63nGGA/eGg5u/ms7puRW22z5mZiA92FSU
# data +ps0ryGLbbZHNanUj1icnmt93VLaY+1lzf4k5L8YMi5g0xqtyD/rWu6CKL2dI7z9WvYC5e48ni++
# data lrUA6WN5ft61zJKt1rsqI9qR/5OQRhcOWr6aVEJaMBFaUPlVcUqZpcy8xqvahfM/vTfC2uFFaYqd
# data xy6wcdi/s/8UpGXtERMUvo8R41cxU/uZywkhdGRaL8MYVuC8h2znPapWbJpg/ZW3/u7SrwP34hk6
# data K/ZXDkZyrE+O+Ct+x+BD3LNe1PWza5ifH4+mIXQaJrOTQH8D+gvQ+yGMyiAP7jgCKFr21vc4+UF8
# data 8HQoca/ixd1WuMawB+ULVsMiGQ7+8ctw8MyXDwQx/85NgvH5swm6588yxsc/k+lavLC6fZEazsWr
# data wuHeatBZSta9BaoS1cJG61brfdb7LUy3ouTjMqY9cX79fNT1BugcBloItIjMyQvUJY1W9cKt1vHJ
# data 91mPx2Dfi9iuvdnmCdB9DCgFiLwzxB7SlGgWEu/jGzd2qEHT0M5Cy5NWXgC17QorS7B+qzW5nu1c
# data DTYXv8ZoAZnvgZ8N9C60DzOBCeEJas39ln5P/fzQoVSwX105oRFPzTu+plE2Nbf7ucbk0lfYbLzN
# data qvAbFbbehDGhNeHg6i8b7w4H7/wyge9pnPVw1z40Tyf3z5Vbe59OeKir8G5Sh2g+V5YVfTyyROm/
# data XbnVuhOuz/1SU4KgXqvvCXXCBmPyX7zzdJehLtHk/mDD8Q+o5xFSV+B/BWn9ITnHLrEl/sj6Swvy
# data 1He6KhNCePzylIZ7mKz2FVc84eCL4QDYu0E3eEjJRXH49ViukEvgwsHHw/K0cPAf8L8RpE/DKe1p
# data XAZwfwufDlmPID2MzunyfPm8HRa253hxIeRs5i3eCzNt/k5m6o6u9jW/WVNSxKYVX4aVfRbqjURN
# data vcuZoAebzkCZuvsPX6qHMlWTkO4dtblfcUXux3I87x3fOzLGt50p7S2SJQwor5zY/9H++3tlzP29
# data cqZn/4WP6jtDh3CGnIvmUrtVadg/7oZuGgrIVCiAFTHdKp8VVaEihI3Yr7lRhPYhTT7KVpxUGqbX
# data F3KhzmTdVa97JZ6XngztNuWqt/0qKmUP5XyEMyI9GsOq4sQSWd4LA0x8GdsGOS91wV0a2U5ZoTIj
# data ruf0eeSXx2piY7WRKMLADGA/NhZpe73vo/PeKF4+43VAHBX1OUysnV2w1brF2ghzXPUl4uWEN1F3
# data HO77lZdffvkT2AyFYTPwzAQSiyWpU7I0xyeWlF75oWuifSLYjZkuWC69lFSiysOFpEbj1aqMCUId
# data NCnalJTJY8cuvM8q893P7Pwe25kg8mUbQ944kU+s7vNqRb6n+qI3GkrY5oqyRw+XcMyLdJ9BnQJ+
# data v/85qNN7UKfnYXy7ga8EWiO+nzYXqBzyBoC0mfWHZD3GfnxF3R1T8oY+xq4Ff2Vijb++iGctSiGx
# data NqFSBzp8n876UnupWOFXKV4t+vnd04p3rEypxPkp9/R6L8LcEg8+24EKDxWnKjjSEilQz5dd4+0p
# data 4Hej6PfPF2GOl+MMNCC/Ig/I5aW98oRYof+vJxlkRmU2GmAuvxjQMEJawOzzMfL3u9Ln7gt0Mweu
# data nitVH1eD39+6WLt62O9HXh1X2Im6dkA93hyP0LNQj7nAlwO/na+TvHFfYIxiTzbT85gFH99h0fRE
# data Q/9GmaL5VmwSa/eDi7IBeSye9IEW+1UY5yv6cUB2t6Hd0ouZE/uZlYWdeuD6vV9D204A33eDb1gv
# data 56u4h7gnuVQOpR+0RJ6AdfEnW5LwDHYnNiyD8XQkvNj29Qmc7/eiSTA/a4JeSyX2mbH20JMWzaeJ
# data UI+/6BPtiVCPJ8V6FF5EU9NO3V/ZYkn1vF0p81mYXZYkD1PVYhnrKYb/4z24cgdqqmr3bY+JOLHd
# data 8kEXMmDDAxb25JOWg11Ih3WJVm0nMlz1IgPShby1UN+fJyNkEOpb+hOkCsQqftwWyTVzsPIMKPp0
# data XBSsvSrTR1psCgfP+bK4SfVYj9KUOrQjHPxpeCqs3Mo0xEsPhtUGlJbMsZwqoFaQKz+EKyxoZ3BE
# data 2hxmDWp9Jido14XvgLU8HGQH2wKInXKyI6CMiT6lLFAaGLAo5C3uDjMGpX6WaHFnWNFG9hbJIYVW
# data YUgOKVEyJ5uFdsgKYUYN4xkv2dTdKOcrz922S56gF01mA+E5M7g+L57ZZvvwFJr0XVuft/CQgouo
# data jOSYjjHWRH0ap5sAo9A36Z7CzsJDTKaCi+Q0x7XQ8vY4Ie5fFVv+Pl84+NxgpF2WWurPRFush7tU
# data JojV2Ezrk9eOoCevVeRpBxj/Ed/niMTblVSExsMBtQPa9iTw2kNM44uBMfI905ieRyHOWiwRPREQ
# data rWZXhD0CSmGuyhqEcjifbICJRb5/IhJpRY2sGfkxgj7r+hn4OZCI0GXwqz0ob3zMooB4ZY7fHZKX
# data IMOucyStn88eKusgERzQC/MA05dkEDwn+1Dj3sAYZg+MQDKHXdYLc9iQxiUv25kPZayCMlRQ7zjg
# data C4C/kkRiI1iqmvoQN47DT0Qcn01mQP0s+2zeOkv039vLcqdDPXvDwc4w2Tc0c/j2f7fJTjB8n6HJ
# data Mzi8czWXCT3eGPZ3KHMVMNep/Br91NyZ5vlI4YuQnykmswnzWQT8/wAQ0S4C/XvCD/Qihkgn9hM5
# data fRDP+K71N7ZPPBEBHPGBVzOguHIwsPL2x7pQOk7/wkt8aWAeueL95YAmvrR3o1zuWy7/0Ksk3mG1
# data w/6CgQ8skV04HaV/4BWu5Aw8lvQH3lKQJw9EWn/n/SvM39fg4BED7UHmdRgjZlXmGC7iuBXaQKkv
# data tlv5NpghtkFlrxnWdcbXhLpDVlNRX8FSc+87WGOI5NbF4TloQNa3vdcqD3msvc3pD1x5iXvQH6c8
# data E6/pzidzjj7fni/x9ncv1y+/rOcYP2ZYGEE4Pxz89Q3ltMueo5eb4lV6cg1i8oY6ndUfvXwkPpZf
# data vZ++cfQygjGn4nMfv0F8vBuIxrwXveDlgRsx0/o8wE8JB72Dcm5r6j/HkzwO9pO4gGiGg64b6tw+
# data j2rKvwVimM/Hk7JIrpBXcQPf3ufZF2BlZN/OpkH/mled7YY55CocsCMgXo6kCPPrr0H+R6Iwt+yG
# data Ff2ZNhX3bOgh46nQE234KXlLfUdV++lQ+qy/6OH/JCA1GQtjxLFw5MIbARQjP6Vr3W3DJzOyIk+d
# data DslnfQi6ctCVS3TPe3Erk8X0pLXi6WzWxuOnQ+cLu0HvfCIQO6L3V+/p0MnCor5TJohUyOsheX2b
# data +PY+6u0JyY2yFtnunlCkcT/sDqI+Ph06DNqfg/ZB0D4o0X7de0DU2AcaX4DGXtDYK9F4DvwhdAen
# data aAkHbwwoWrUZUVCvJtA+C9o/AO0fSLR/4sV62a7tRU9aJn4qN7IBLZtolVsPQhnjPlUHsDr6M00A
# data a/CupdCrL99gnojpQDk7PTDO1PO4w9wibonteQ/TetD3TgzLt5fXg3SPQvnj+NGHp8hbS9pnccT6
# data 0RsY9I7E9HTN4XALLpDn+j2lvY/IUFqsqYyLen1Z8dBs/+V5ZNjJRbW02WI8Ua0vWgq6T4c+KOiD
# data dv1gHJBqpF0zvHO41VxGpTyN1CgcPDWQUXkHlNU8AGVATiXsuz8e8FWW2JiTbACz2hl/9b5cWdp7
# data gcFp3WvqetUMOc+s5sidJprncGxROPjmwDmvcL+mG+8hUmPS/2UFX0P5ZVB+maT88+cyx8/h5Jmr
# data uZe65LAahYN7BqJ2Id1qrsRC5lHivaxrlWUOZ+flcPCxgajWMlUm3FFCwXXwqAWPWonHrnM67gH/
# data DTm5LxZ2vW7Qf8Vy5YQmEJ4+JSuGRNjM0is7XKdDZ8YCKUlPbud78hfnLqafhzj76/pMPW5dyv3I
# data CjP6umXWp2CNeOrakaUyiIctA3iXnO+Nd69vTJ2QpXiCadGAz31jlX1PGyCOlEV9G+KIt63npsJK
# data HP0SOXuGg5PPM614ctn0jVYmpKuOfp20dmFjHt9usAb2L7apQjii6PKfts9pLCsCPvIr76kLSliV
# data dRyast/S04WnT+V2QbnofPQr6pYO2+yTJg5WD9uqk4pWR1JfooEzPB8PPg6veNQi2ymzBj3vW/FM
# data WesBy6cnV/E19g2Q/xMH5KmwBuaXAf/edTT5jFbF2VK/QEwLyi46+TvfuzH3QduenFHU9x1o3Z4x
# data QArSutP41tWeSwypdDrO0KjZtbyI2c22DAZ/9hXTCvcj+3wF0penylvgtBsf8dROOFGdvCbfHRfC
# data t8ufKivS1kfsxqafW746iQueh3OyYecui7xLuWtZcmKI0eLpzStkuzTWp73K7FI/VrNdikkKH4ku
# data GSNvUQfChfNhJpHNe9Ur3/1ruI6msl07uWMhtom07y99LJbtLuMUT0JLX3+og2lV7DpgiTpl2H1Z
# data W8Z9vKavWOZXyfDMeLNstzATnu4/DDOUrJu0/4deKJE96S2DE084OOe6nDs68ZDlSN/vm+r8jELu
# data U6h/3Hu2kZ38ku9so9qnYGQtRwNyJkGPsg533WUpth3uKub0MMceV8X+7WhApepNmcWVccxTsEO6
# data zux+YTxpaea6bDe5Gg4ODuDb/vERnqHI/tgT/cpSLokjcbXumioVXW5regP2UhmnVnKRBvPXk+7t
# data hbUH82uPTRHy2Ho1M15PKPK/3AQzOLsvEKFUQEvlcSXcbPBco4VY7zeBRMrBM8PBmv422E/hAmXu
# data eY+BH4+9/WSeLfI/0oz0dX5UfOyCzCDbvYoz7BSi9PzAau7UBQyjbMP1Ms4KFgcHogKFagVns205
# data SWIWJHaxDV1+swlNUQTCs0ptR/puAH8b12lBlyc0w84zUOdXowTDgmJmQIlQxuGuIgtrxYXIHzOI
# data C9UZRX1JzZ/DqvmO/p/2z/lV8+/86PviDIwX2JGSNtL2ZxJeX8bJZoSD6v4C6CEoyx8uXNXLMrLW
# data Mm713bvuhn2AARkWWs1WMjOFg1evHQ7IYi55SJ92AHfOg2e8btHAzvI0zLCvWE56voa95dbUGRzT
# data EoC95e8t24LzX2da0aTnLH7vEdjVXXN12Y/wdfoDX6ddZ9DkFH0Btx9G8gJuMGj50sIJvXi5f6kt
# data zYNnKnLGe5h8XNBpCXjImqfoNnJo8lTODjq/6p8N6eEkoXbP98/id8291zLgRIqsK71fnML5//QS
# data XXKOf7yf2Cs9mbzW30UtoTw8ORx8o38792fvSH2KoD79l0gJpD6v/Iv6mEHnu1AfM9RHmHO+A/Uh
# data e7JfiCXFD9fHzNdn/nB9iNbjopZQHqmPS6yPCla3PD4CYRfVL38az2wCKY+X7+lvskV75LuW8dIq
# data kFSeZWLeMpDYLiZ/ie30CVzw6TkSgaR+JM/aj9rxTNJuNtsViODucxq+9GkleywRx8sget7Tl9nL
# data JNED8/GbTOsqTrZ7j8Ww8w9dzA5ZaxqMq239Moh4WQubte3KI79Na1VlRRwvgZ5+zFViL1kg3bPs
# data ezONHwnhoLMf70zbtRrqcaYf62afMXKyNFKXwaA7bLMpuduDE1/Tpcp2wSxqRJN7uCNa5PfdkLXe
# data laxsKR6valG0RsAJtzxF03L72cOmKWg7nCt/PQahL2E/eifwW4E/AXwO8MuBT4Z9VhzwBcD/CK6f
# data gT2rGvgEuP5H4L0JCCUBvwP4jgTh+iewVxuIR8hFfAK/FXg18HLgM4H/CPZvfwa9r+IQegn4NuBf
# data AP4I8L8CvX+PRWgS8IugnHtjELoINofB96lohBYAHw00PQqhLtD7C9hdjgT/oOc/JOfkukfbYrgx
# data cDpWPjEYzAqrn8BGBnYtGfURbf7OZ0OLjCaY03BaXKvyJdwS24pajl1gbNrWYxdU7nDwk36fV3vo
# data wTZ2D1zNxwYY1fnHLuDijHRyUvy3fmWbFk50ZR2R0MsD+gh7JN/LXr6XB4M7LjKNuyzKj1os8uPh
# data oPEaOWPBuU3X70VdGVDXxRHQLpHkt5uMdlyohbVnYwfWsZ3k3JRlGjo3DYjeqi8a56izfMeR7hLY
# data f6pFKKxB6LUY8vtCYXvkYmvqD60JITyxCnxoP1ODj5kmNf8rBdMXM13wsfBiBoxE40WUccFT2LkD
# data bJ8GP2+Cn6oYUo/B4O7B4hRtN/nVKuJjFcTeHS6VXcXH3sIGwUfGRZXxCMvCWXEZ2H4fbO+J4ffe
# data ZgU3lpvIPcRd6FjdTn5XqDEJvyswV5eJtpqLct1gsBJOA5aUcZ440LnXFGePk+hc9MZyROdO0ClO
# data udQ9ud0E46wQav2WT27I4N67gGa+d0Hmhv1mM3k2MgfKL4by+4DGAV8o1KWY1IX8wrCqYzbcxVqX
# data eI68+h2xJkd9LPjc52sC71iHIDYmDKqgRI0nD2rVbDLa8yT657wo41hI3qQ49ccJCE5uH8H4esqH
# data 0vBcliv1a9ioQKSaeRJaP/fljrx28usK84qJw3mDwUcHmdY3LZO7U8Hr06ZUe6rE65te4+yP96vh
# data pJwMuY+akuzJktxXvTiPHUA6JvMjjyathDNBfSsGkQ7DTCZ/RfZ0/IUY9OPzMSiD43+vuB91PQb3
# data 3q5G6AKMizXANwP/PvBK4LOA3wH8eaAo4B3RpJ3C85Vw2o6CVpoDNXjONMc+h48XlxgvJr6V4nxy
# data Lo2T8a30yI0mri0Qvl3jMYHFi6Y8u0licRbaCe8QWqmQbyXkOx16dS+cmOe9wPVbmR1jIEJf6JjW
# data zrwym1Py61T/Daa12JbVrYd+qnWl2fUSf53epaDR07u0YwKU9pppgn2CJPe33r0+DcqG2VatXtS+
# data gCM+I/izwWDwwxuLuPe9OP0oaatnSFs9CG1l5OSkrX6CutbD/T/KIjQL5o184FcBvxf4KzAez0Cq
# data BtkF6VEgnwqhuijhfEl+3X60bRy3E+r1YO927lRoxRPPhta01XeMbbVwxy6gFswlwOzBfAf2e23h
# data 4KFQBH82Ku19WG7kYvMrilX5Z7TkfCwfbGu/A2IvHCwe3Gsx9UyFtUb5Uji4d3DYU1oCzEpDvnq8
# data ZKVTD5aBlQysMsBq3LBVUvgL7y9sMT3T12StwMbttn6PXHcHP+e1XydznqwbZrRferxIV1h/yOs/
# data BDsWGB8qXQIXlQplMUxLxKeTyVplmmyfzLfxT8UYMPZuy2Zejz4ZX8+mzeHI/JF2A9p0x0ibKmAm
# data PXS1qVT9qSwtvonl5oBOzI05nJ6LTjvn1dp/aok7Gd/EpLXUK3UkD/N5EWkvxQ0GB64TXpP23mU1
# data 8njJrPWxiRVnrZ+KMXC7JQatg375CWzRJkJffAbzpgL4Z4EWprJd9fOP+NObH7IU9Y1tjrUg/7jm
# data tv6my+39zX2/8DHMO4GJjPwXMh8TT/b9z3Oo6/XLqKnN9/Y21GXxyWQZXXt9b9e3+ZolcjPIZols
# data BhlLZAzy23US+3vAXiI3g2yWyGaQsUTGIL+9VmK/FOwlcjPIZolsBhlLZAzy26US+yKwl8jNIJsl
# data shlkLJExyG/fLrE3gr1EbgbZLJHNIGOJjEF+O1dirwN7idwMslkim0HGEhmD/PZEib0W7CVyM8hm
# data iWwGGUtkDPLbMRJ7BPYSuRlks0Q2g4wlMkZarn4+7Ml1SFc/n0TKHwMTZbp+mb9+PttOnrMgf0UH
# data ygx1M4fCwWODneeVRbIBdPkFH4Pr5/MvEWQi/23NTb04ckGX3bIwFfknNjNoQVex5VGIw1Q+Dg3N
# data B/rv7wPv/r1QLilBvhf5ZHEQh+gZMQ4P8HFY5IPDR9eLvrcbDvBxOCQ3g2yWyGaQsUTGIJM4HLYv
# data P8DH4bA9yGaJbAYZS2QMMonDYfvlB/g4HLYH2SyRzSBjiYxBJnE4bF98gI/DYXuQzRLZDDKWyBhk
# data EofD9tMP8HE4bA+yWSKbQcYSGYNM4nDY3nCAj8Nhe5DNEtkMMpbIGGQSh8P28Qf4OBy2B9kskc0g
# data Y4mMQSZxOGzPHODjcNgeZLNENoOMJTJm3oJzywI4ddbP39M7xBV2IZ28q7T3Yn0R7BhH4pPoGiBG
# data BS2U8X4XnIuLDndBPBUhf+RhlHmFj9eDo+JVdqjUz6IbwdCXsk7yzgh5X4S8KTNP/HsYEWKqFdPJ
# data YjpDTBkxVYppgphGi2mUmE4S0zgxzRBTmZgmiqlaTDViOoQoDXp46ZL5UZpkDbIvsC5Ddqt5BbLb
# data llhRbk2tO7c8l7zs3JC7aqXdnsu/0t+YS95Adruczgbhc8uGeqdjo9OVzb9+mi18WJzrNhVOzzYb
# data C7Ndm2rJdw/ZDeWVzhpH7sbvi1biJz9OV66oIX7mPfTCfO69ruzqKrczd7OztqLOJX4fvsFZm1OO
# data 1juqG5zIqJs7T1e7qcZS5eZfpR5i4WreTHIhY1NtQ9WGWmeFrrqudkPmZke17rbbhtXmzdMZ0bDX
# data tXfali23ly5Zu9i+hHggb+SDC5KAdAs1cxkyGQtJpsvZsKnaTbRFDq6ZZs3ML0SmPMGY/wAS8kWO
# data VLCggFzgb6GRcI26uRJF/voWwm0Zvo5qJc6m6qYL98+rg0tdvngvurR5uiUrFy1CGbe+t6m6fP6T
# data k8xvq3rGLW92xE4oN6Oq1p3Jf/RPGnpYgJwCtI40L7R03gyhkRucGxqGqkXepa521v6L1q+pqr1T
# data +Cs//LvZIxLJczRK80akb+2nkQo7y6uH60t4uD6dXMjO+1f3NBRsxZUO11C0CTxcty9ZkTdzpCi4
# data /0XO2g3uSqI3InxTsbx8nRi7IseHLhJMSBOR72hg/FWQgB26PFe4XOyod5RXubdIsybpCoWG/U/u
# data GLqRj8Rvj/uhpt38r9qVbzS4DFMB0Re5m9SX2WzWtctLF5UuBhurbT7IvGnV0N2Rak/VFY7EjPQO
# data +I7gO2CWcOGWQ23GzELAIkT+6NNw9BvzTNPzZ8wsKJxlthRbbdz8BfaFJYsWLyldesey5StW3vmd
# data slWrdemTpmZl5+TOFpzzXx+Q71JIelNn8X+94VYBLNQiZ6SPQSk7D1VUbSC3M1QXsXeEvCnGKXzX
# data 871OuCmzpnzTz7yhKEJ8bYY8ffu9ONaVVzjXb6is+t7G6praunqYJ9ybNn+/cct9Iy2RlYtQuaO6
# data fLlzA/nTVJah0pAYy8Xkqws+noR1IlJcb9TiehUlvkerFYmV6Dnq62GeJsYr6iyb1q93utAGp3vJ
# data ppplju9bofkW11VsqnY2wFzgFliL8JUoWl8FiWups9ZR7d7C12Cpw+12umobRAfEuhjCCVadigYU
# data VmliEpLjEhJTgZJTxyampKYAUlOTgaQIa7TJcYnauLFjQWtsYmJKSjIg5ZsIR42NA824sQmJKcmJ
# data CalEM5V3NtpjbMpY7Vhwk5iSmAIeoWAoNDH1GwhjAhlATqAEqFhWrdZERkZGRcdoY+Pi4xPGjE1M
# data CvNqoKJQKEi+JiIqWhsbG5cwZlxScsqEiWmGSZMzsrJz88KCnlLJsqwmUhsZq40bkzBuXNL4CXq9
# data gagYp88onHOb2UoUiT9QjIjQauO08WOSkpL0qTrDpIypoDVz1tzbLdzCxXdsGN0PI2MWspaT9Qa6
# data tHrLYpgBUYXL8X2uzlXjEKIDD38fIOwzRkyFr3vF+GowV2x21JaDb/C4og5We97aUVFhKy8311bY
# data yZ9+q3Y6Njsh/p0Vy+uq62rqaovrauo3uZ3Wqs1VDXUuvuiR3ifSoqoNlW5uU205+eB3KKygBDGE
# data lpfXuZw3342gJLlW1QBx5XRVld90zVxdX+mo/UaGdMTwgc03zkh+DWx+LFvIn3a7+do3iyBXv6UQ
# data kmUrr0L/5/aHPX8Lb8OSv1elFd/1J98qSGNgKJ98DPGj5ME/c9ZStFXv3lJPvm+qcK7TT9PXNQhs
# data laMWpFpHDckqd9U1NGS76+qqyysdVbXZ5LtVyBXXHlAoKADR4SqvhL1guXuTixg5aipm5ut/SP9a
# data IwUFBQUFBQUFBQUFBQUFBQUFBQUFBQUFBQUFBQUFBQUFBQUFBQUFBQUFBQUFBQUFBQUFBQUFBQUF
# data BQUFBQUFBQUFBQUFBQUFBQUFBQUFBQUFBQUFBQUFBQUFBQUFBQUFBQUFBQUFBQUFBQUFBQUFBQUF
# data BQUFBQUFBQUFBQUFBQUFBQUFBQUFBQUFBQUFBQUFBQUFBQUFBQUFBQUFBQUFBQUFBQUFBQUFBQUF
# data BQUFBQUFBQUFBQUFBQUFBQUFBQUFBQUFBQUFBQUFxf8UzrII/RIIA/8IUCRQugKhKEjLpiCUBOme
# data QYzGQyoHSgbaC3KKKF8dDNcdBGMwQdMYhJSQfgCyBtIvgCKAtEBjxPIY4i+MkQzSRqAEoFigcUCv
# data ygV+DaRxkC4FigeC6qFUMR0Ih+vAPTsI6VzQCwsy8kOqBbkfUvl/4/73DeJh3qj4f6db4Zrkuhzu
# data eH5x8WxdhtW5rspRq8sz5eTnGLNnZIocMptAzeF0rKtCOANYRUG2GSk1KjOL1TKNPE4ejxPwGDyO
# data ScRJOFmWgvUY5TRUNrhdbsc6lFNb53bmbKjdlLNuU1V1RXZVBcqpqnU7XfWIv1rpaKhEORVbahu2
# data 1Aip2yXkbHa6Gqrqam8S1kKey1lN9ASmvtpN/FXB/25nI/y/HgTIqqtwuB0ox7xscY6zsaqiEeU4
# data K9eudzlqnGKNzBZ7ttuxQZTqHeUbHRucgqu1DpfLsUVwNcRDgY6aqnKoTB0UIjhf19CAcsrramqc
# data tW6hKIfb7apat8ntbPgv9zOJQxUQiTs3FigdSftHAIkzLOrtxAIlSfSGomUy0NcQa0SPxD+hRIkf
# data uUhGsWyZOC4I3SOOF0bUIeOjUJRl4jgi9MUtyi1CQswTPRLvhKZJypWJtBhoUNQj44SQDgnlYon+
# data GiC1aEPGHaGlo+6DjDunqGcRxymhRjF/rESvVvSvFOcRQpG3aOcqid7QGHp/lB4ht0QvpBDonrQR
# data PVZM75PokXmLEHuLcpsk/XvPFIEOar6p95CgV7+dzFEmgVg0ci9Dei0SfykmgeS3KPdZSfzpTCLd
# data Qu8ViV6RSSD3LfQ6gKKH5lOYw/YMfrNcQu8BxYh6ZN7e+y16/9GulSzFkWRb6dUq6ivqB7otPDwi
# data PCJ3SnDAmEyIYtw8AzHzxDzGCgSIRIhJQwEChESJQRMFUpVI5m/obW96kx4R+bZv07vu40kmiTJ4
# data T6KsrK3NHqESlGHcE+7X7z3nXE/9JZm775Kc+Bq/9/dkvVysg78m95vi8eV/3LhRdwne3y783tlu
# data bl56HiKJ+13i+3/g781L6+W/k3jq+bnfTPTqxf6Qf//nDKvjxnmf3rxBL+mj9NrOnir85Lubwd/7
# data I57a5v9q/lNPF7gPtNz9557uvj9ex1U8pq4nvuPJ+E5MorPUz85+TohmaDd+UP8VJqO3u6em64cf
# data /r96rGKnv7ktfjjq7424kVnFfzSB/5Tunt665nZFFocSLid5pl5k9vOmspBONUsnpo0/CtEITksh
# data 38cOnvkjm4r3fk7MbmbGthTog6Sa1WshShFh25alaCZNRh4eeqOfFTE+IVanMyPDBiIrWUN7iNhU
# data tXSLUUWjGZGz097hpj80lhls6TohraypNkSIYWu2oSJY174I9pYnvTenmZHFtxDZyapK5WstVdd0
# data Q9EMOxl5/Mz9dVgROzPuTtQ/Xc4MLu3N4mHKO3hIhjCLqjJTmp7MlBh/LcZ3Ykcvxfq44i4Pefff
# data uTtz7vxM/OfA9m/VYx0aq+4NEZ3o1LBUC1uwzCRSZEGc7ImpaUVMDceiI+LjcCZAEy1hYYvnshBl
# data BrFVHJ1BsBZdImjfgtBT3VvgNPLikhBVceTUNCxC0mkUc1vYSnxpVEEBuQszmeFlRjYJF3DagwXo
# data GtWRT2orVDfOw/F2MbyuiMiQmJgTG/fdtY1MkN6mij4zl+cbIc1UqW5RRlWmEHkeX4LEl7ZiBweZ
# data 4Z2Fg3UO4Y2dKF2LEQ2JVOV5Xgh//VZEVhRv8didX8cC4g8eZ4KQW1lFTjfPKQnpuoZD0Qm1cKpE
# data uwqImUWKHcY7+rAS20qUhqwsQpPHMbflrqA0NhT3xbvM2BI7r8Ws44NaCOVo6li+QRDL2PkC/vfY
# data +pL8BpPy8ABiLZtoFjF1FBKzMt/rbR3GNxYzwwua0YWDLC8rZBgqUalFbEXTaOaLLw++U5RbgMTx
# data hhA6yUQ126qGl2p6+t17u4r3dFWe/YdHgZQ1kSYnj+e2Iu/IFrZuWgzsoaff/n+FZ3UgvJ3ndpyF
# data U2YiNBWOt39Y9Mafic1TRRwNic1Jd/x+7OBBIPUD2P8dZrWGqGGipRlDISN95CogbQONjU4rv1MX
# data ogR8xFSGbKRAyAUQNzIXi07Fn5/4p+OB7XSzCqeYd2ElqqbZpkmJrik0xcLgJJmJ48fx/deKN/ke
# data 7CZev4lFH7rLkQDHZbV2O728uhqZISY1Tc0wkVg1RS5HL92Rl2JjX/E/D7vzbzLDiwrz+02H3ykP
# data UTvRDqpuX1zJV8Lv8Jx2p5kP1COlNtNtaiNSoYmelik9eumtbbqLW4oYm/Cej7o/7YvZuUyQ9nLQ
# data YxurBjdpqi6rmSrE0s5X4E+ciIUJxXu3LvZ/DfSEDK5h2d2gaYtpBpXdROxU8Ib4MKsged7yamZk
# data A0ekzpq6QpAVxjSV4hw1Kxl5MotTAMkr7i8zseiQ+2E9M94pBYPUsfqaEDFVQhkaGQA0DeBPrntz
# data o4oX2YWeYvfe8pG3spQJc68aMMWMFgCG2OAj0AjqKbl9d37Mf/VILK3F9mfjC6vKmVbFR45jR8/F
# data 8lZAaWQ2DNbHQxBoQ7dNakuCSKbDXZkW2/Pe0pLi/rQjHizKE5nfvKTdqjsAU80KC1AV2BgzwfUW
# data yQSRG3s+Gjv8OXa4F/AZnei1GtbRFDJMC9m1iH5hUyvT/tTP7m9vFByogGouT8SiAb6vuA2IDpbb
# data iEWY4HqwXZonvw2iqwcQ+cywQpBcE5XFSApCuwDhDk9eojfZdWV54WJeUBgCTchyNKkmk6lnruDy
# data 8NLKwXInn5cUSLkilonlm3IDZurtW7HoC2/2k1Q7ZDIzvDEnuzNMeF8NFJcSk2ly3WC8pNq5L+Zj
# data pw/B2AqKU0yNIAuxw3V4qEyc8sqmXPB2swW+gt7AOpAEb1tXxGkIt/aBwMurJM8QkKehUTOFo32J
# data g0KPRccvada8wdYaJ5vXFUoQi1Ip3iRtyb4NpOz2QK7JeU4dEktU01ClFU2BXFyJO3oai067owEz
# data xLr0Wqef1xswsiqqw0brAoFq34xQUNJLnHs8L1+qgEYssLgOM0zNzI1ABfzTBXfkk1jfDyyjAJ0/
# data wGp6YAtNSZ+WtCL6lTDu3SElzgDvrJPCqKP1cboSJH0s7timPzslmxVa5O7ez0SoykOPlLLyMlAG
# data IxAPJBV1ll5FEiAe9NclYYRqrPh2yEB/GNSU/aGnKmttOL6y6D/aV9yRsUs4psyxaVUFz6oLwQmD
# data 9y3b1tXUPKF9Nby8Z4CZRbw1W1aBJrVLk7pnplhq7YkbXVHE3p6Y+TkztgbeySnhpFgmDQcIB0bP
# data z/8rsY0NiOW88M5ZLLgVPXChdnZXY1FQ0Y4iHkyJp7vu2pj/cNffCeAYra15Ti4vTOg27JhJLR1m
# data ODUUfDNOVT1pdu7wgi65HnA0fKGtp3AS6/FPZAnNirGAWhTlZ/U6Vby2I2GGbQxIOEL0dCqHHyMC
# data Bih2/BJKI568jY8HTqGzoawtXM5LeyVHMvCcmXi7zb5AiK88dhcC+qnfcwbDzTzrFrwDetDGoGed
# data E+RXYrMMkFAly8oJMc2ymGrDtJwbOW9kVcw/8T+PiSfrqJ5P2AB0CnOZmN0XkR2YOvHgfWAnvd09
# data 5o+8vQb1xDSwG9QKmCS5Gm960l3cUeLjU1hUfHzam37nze0E9KYCy7rHeitCBjNMw9BQVTpLIyRp
# data dvnAjUbdyEzy/4OTUmEhJ2Yfb+yA9MHuWlpy1ta+gBLbE2JjOxBLW2yzg5dJ2YQpsxjMPtJq0C9i
# data /cldTHvup7eBabu5p81s4RXoDTmqqjhUZsLRpfKweCzd6eKx4v+y7g5Nx/YjMBJgqICF6CGFThHv
# data qJV1qUF95QgNX5pkB2nmtifcl0fJ8pLHdDgEtEycAdrD6wf4vRo5hhMMjSbmxgvnco4DggNXiydD
# data l9B1Z/GPLWYtrwZd21In4HVt5NNIHc3xvL81hE57D6coZiLuynosGhSvWtLqdPDiZtmxyIuK8zAU
# data wtRk1X0TSJfd3Y8RrrsfZYahEW7CMPQUCPkeVtd99l5xF37B7ICvl9RGWT5qrIR1N4UI1eAqqCEH
# data oaSC+pMz/sRBfGMrq6m+7e6g4s5/xvgh1kb800BSShq78zCOhyWDYgBhsO9SjCm7OtRAWRsxGzjD
# data rjRbZzqmOx01R42z1Eioh9tyV2I2sJ/aYuzHYdm3oT8UPECpvNpQUxuamvCX1xQx9dC7vy9ORwJU
# data 3my2hG/zjjJZHlAgajJVS98t+U9fieH1+NKY4h2s+RMf4+8W/L3V+IvJQDIs0h92eDfGOpwL9EC1
# data DFmu7Io4dx1IYgtrqcVuDAtySiSLqEnLKWGWjhOkGp3wFk/E2Ad5Y3PwNBZ9662veBuBi5fCeuBV
# data SEaR+ggLR1C3mpFe1dXg6mqR7DDseAi6hcUZWnqE939aiu1P+jsbinv0VMwtZMZqzRUtTgHPr8WY
# data poOPpJu0U6T09fDqysqacDZv7ZEnhZFAZ9C8NKf521Eh3fzrN/GTRTH2Lj6yBTixfeo+C6jObdJK
# data nB5eQWQnYkPEAl76MuEqUHf7WjudWzyrNWFrdVm50qWbqcoF1Ok8GAYZPjgjKPCVP/LIWxkC6YFz
# data ROTdJea/wy4rD9fzqiKpi4apGpgdgGeb6RX+Htj+9sQNbH4LPJOBAU9ahiQo1vrrvjc94UbHEhoz
# data 8RaWIdCnWmLWvGtJx4kTMFT7gmv1f/vNXX4vdncVd+yReLaO0VksBOZVvbKiHsarUF7DGaZm2WBR
# data C4bDvgpIc1Z3rlnNjSwJYmuoJWZpqatA7fv40Ii/N+dvvxKRx3I3GATc96/c+x9jR68zoSpN5ERn
# data OU0YlCA0NklcCiY75Asg97e9eDRgJfprcPCUtdshC8O7DqGUY02Sj+P3n8Six2J2ScrUmdz5vwRI
# data vaYMEGWsOg8jfOJmy5JdqiY5KP54Nf5s3P28pPjbb+TRRMbjzy+7Js4Jw4618eKchB2zKLENXU8P
# data BN+MU5tX7VQZPD8vpEnFBLEb0pjT5IAUXzgVSyf+qy15rSO3tTzhfnyFr97yqryliOyC5y9T9MGi
# data HDObk8rEPK5TCqt5fglNfjfs3ba8Ehivwh+hHfBMko3kpWbqblvCbq8o/tCwF4niq9gIWAQuW7eK
# data DdohW7V1ebGJSiLpVX0lvERyYh7TS0MWSfj4C/Y5vhgR68/80zF5s37JLJrTq98jRazBQENZGiww
# data kR9OpC7fvhZd01BLnSzem4cpElwMAU58MKIGX75+HNsfgyXwNwPa23c7oTi3ShMToKrZ8vpIT6/A
# data 3ZtzX23Ij3QgXWInwMtdLU31IFNrUN6+yeues1HWSCVw6TOUN3n75C1FY6ev/PG3Yi9wYXG7O3G7
# data XNgSIugCMJ7NpE9Lwbx5H9tf/c+srpra2uYe2Ypi9xRVEpiJB3JKHJ07pVIlTOmLbDkUpIjzW2Gc
# data hvYi2AK7GKTA0NHgA0tPU6WU75Fl72RaESdDsYNJMfPWHzkWSy/E3KcAP0h+6WcdxfLDGwz6qBGW
# data npHSSPKjgjdH8ScBi2KUAuAuoxgKwHMWZgucsaZlxntHgaPRGxDZLUdzOD1Np5jRUNkpajscjZ+M
# data ys+v4kuBya6xrrjfyeM/doawd3k1QjXZFampPhkbf/5UfIwG+iG7wzJzeL6NhoRyGTqD54YkJq3Q
# data 9T9mu36un+vn+rl+rp/r5/r5N3n+CetbWRoAEAQA
# LX06-MUSIC-PAYLOAD-END
