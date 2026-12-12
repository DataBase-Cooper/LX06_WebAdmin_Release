#! /bin/sh
export LED_PARENT=wakeup.sh

# Record the order before logging, LED RPCs or other scripts can delay it.
# /proc/uptime is monotonic and has centisecond precision on the speaker.
case "$1" in
    WuW|WuW_oneshot|WuW_first|WuW_first_unregister|bf|bf_end|think|speek|multirounds|noangle|noangle_end|ready|ready_delay|continous_md_end|stop|command_timeout|--lx06-music-focus-idle)
        IFS=' .' read -r focus_seconds focus_fraction _ </proc/uptime || focus_seconds=
        case "$focus_seconds:$focus_fraction" in
            :*|*:|*[!0-9:]*) ;;
            *) pcm_focus_event_tick=$((focus_seconds*100 + 1$focus_fraction - 100));;
        esac
        pcm_focus_event="$1"
        if read -r wake_kind wake_number _ </tmp/lx06-native-wake 2>/dev/null; then
            case "$wake_kind:$wake_number" in
                local:[0-9]*|official:[0-9]*)
                    case "$wake_number" in *[!0-9]*) ;; *) pcm_focus_wake="$wake_kind-$wake_number";; esac;;
            esac
        fi
        ;;
esac

case "$1" in
    --lx06-music-refresh|--lx06-music-stock|--lx06-music-announce|--lx06-music-unavailable|--lx06-music-focus-idle|--lx06-stop-tts) ;;
    *) logger -t wakeup.sh -p 3 "$*";;
esac

music_is_playing()
{
    local fields
    fields=$(ubus -t 1 call mediaplayer player_get_play_status 2>/dev/null |
        jsonfilter -e '@.info' | jsonfilter -e 'state=@.status' -e 'kind=@.media_type' \
        -e 'length=@.play_song_detail.duration' -e 'track=@.track_list[0]') || :
    case "$fields" in
        'export state=1;'*|"export state='1';"*) ;;
        'export state=0;'*|'export state=2;'*|'export state=3;'*|\
        "export state='0';"*|"export state='2';"*|"export state='3';"*) return 1;;
        *) return 2;;
    esac
    case "$fields" in
        *' export kind=3;'*' export length='*|*" export kind='3';"*' export length='*) return 0;;
        *" export track='';"*) return 1;;
        *' export track='*) return 0;;
        *) return 1;;
    esac
}

music_mixer_levels()
{
    local data line pair left right
    data=$(amixer cget name="$1" 2>/dev/null) || return 1
    while IFS= read -r line; do
        case "$line" in *': values='*) ;; *) continue;; esac
        pair=${line#*: values=}
        left=${pair%%,*}
        right=${pair#*,}
        [ "$pair" != "$right" ] || return 1
        case "$left:$right" in *[!0-9:]*|:*|*:) return 1;; esac
        printf '%s %s\n' "$left" "$right"
        return
    done <<EOF
$data
EOF
    return 1
}

# A music script owns this local file until it stops or changes tracks.
# The stock wake-stop operation also closes this kind of player source.
music_managed_file_active()
{
    local dir=/tmp/lx06-online-music slot file pid fd
    [ -d "$dir" ] && [ ! -L "$dir" ] && [ -O "$dir" ] || return 1
    read -r slot <"$dir/public-slot" 2>/dev/null || return 1
    case "$slot" in a|b) ;; *) return 1;; esac
    file="$dir/public-$slot.m4a"
    [ -f "$file" ] && [ -s "$file" ] && [ ! -L "$file" ] && [ -O "$file" ] || return 1
    if [ "${1:-}" = file-reader ]; then
        # The wake callback must not queue a status RPC ahead of player_wakeup.
        for pid in $(pidof mediaplayer); do
            for fd in /proc/"$pid"/fd/*; do
                [ "$fd" -ef "$file" ] && return 0
            done
        done
        return 1
    fi
    music_is_playing
}

music_pcm_active()
{
    local dir=/tmp/lx06-online-music slot
    [ -d "$dir" ] && [ ! -L "$dir" ] && [ -O "$dir" ] || return 1
    read -r slot <"$dir/public-slot" 2>/dev/null || return 1
    case "$slot" in a|b) ;; *) return 1;; esac
    [ -d "$dir/public-$slot.pcm" ] && [ ! -L "$dir/public-$slot.pcm" ] && [ -O "$dir/public-$slot.pcm" ]
}

music_pcm_focus()
(
    local root=/tmp/lx06-online-music order mark tick previous last_op last_event last_wake
    local op="$1" event="$pcm_focus_event" wake="${pcm_focus_wake:--}"
    tick="$pcm_focus_event_tick"
    case "$tick" in ''|*[!0-9]*) return 1;; esac
    [ -d "$root" ] && [ ! -L "$root" ] && [ -O "$root" ] || return 0
    order="$root/pcm-stock-focus-order"
    mark="$root/pcm-stock-focus"
    [ ! -L "$order" ] && [ ! -L "$mark" ] && [ ! -L "$root/pcm-stock-focus.lock" ] || return 1
    umask 077
    exec 9>>"$root/pcm-stock-focus.lock" || return 1
    flock -x 9 || return 1
    if [ -f "$order" ]; then
        read -r previous last_op last_event last_wake <"$order" || previous=
        case "$previous" in ''|*[!0-9]*) ;; *)
            [ "$tick" -ge "$previous" ] || return 0
            if [ "$op" = idle ]; then
                # Reconcile a lost end callback only against the exact old
                # focus observed without any native dialogue effects.
                [ "$previous" = "$2" ] && [ "$last_op" = start ] &&
                    [ "$wake" = "$last_wake" ] && [ "$((tick - previous))" -ge 2000 ] || return 0
                op=stop event=idle-observed
            fi
            if [ "$op" = start ] && [ "$last_op" = stop ] && [ "$wake" = "$last_wake" ]; then
                # End wins a same-tick race. A delayed passive update cannot
                # recreate a focus lease that this wake already finished.
                [ "$tick" -gt "$previous" ] || return 0
                case "$event" in
                    think|bf_end|noangle) return 0;;
                    speek) [ "$((tick - previous))" -le 350 ] && [ "$last_event" != idle-observed ] || return 0;;
                esac
            fi
            ;;
        esac
    fi
    # A no-angle completion owns only a no-angle start.
    if [ "$event" = noangle_end ] && [ "$last_event" != noangle ]; then return 0; fi
    case "$op" in
        start) printf '%s\n' "$((tick/100))" >"$mark.$$" && mv -f "$mark.$$" "$mark" || return 1;;
        stop) rm -f "$mark" || return 1;;
        *) return 2;;
    esac
    printf '%s %s %s %s\n' "$tick" "$op" "$event" "$wake" >"$order.$$" &&
        mv -f "$order.$$" "$order"
)

# Tie the speaking lamp to the ordered callback that owns it.
music_stock_speech_light()
(
    local op="$1" event="$pcm_focus_event" root=/tmp/lx06-online-music
    local observed action kind owner expected="${pcm_focus_wake:--}" light=/tmp/lx06-dialog-led silent=
    [ -d "$light" ] || (umask 077; mkdir "$light") 2>/dev/null || :
    [ -d "$light" ] && [ -O "$light" ] && [ ! -L "$light" ] && [ ! -L "$light/lease" ] || return 1
    umask 077
    exec 8>>"$light/lease" || return 1
    flock -x -w 1 8 || return 1
    if [ -d "$root" ]; then
        [ -O "$root" ] && [ ! -L "$root" ] &&
            [ ! -L "$root/pcm-stock-focus.lock" ] &&
            [ ! -L "$root/pcm-stock-focus-order" ] || return 1
        exec 9>>"$root/pcm-stock-focus.lock" || return 1
        flock -x 9 || return 1
        read -r observed action kind owner <"$root/pcm-stock-focus-order" || return 1
        [ "$observed" = "$pcm_focus_event_tick" ] && [ "$action" = "$op" ] &&
            [ "$event" = "$kind" ] && [ "$owner" = "$expected" ] || return 0
    fi
    if [ "$op" = start ]; then
        if [ -r /tmp/silent.flag ]; then read -r silent </tmp/silent.flag || :; fi
        [ "$silent" != 1 ] || return 0
        ubus -t 1 call led show '{"L":3}' >/dev/null
    else
        ubus -t 1 call led shut '{"L":3}' >/dev/null
    fi
)

# Observe stock dialogue independently of the early ready callback. Its
# player can overwrite mysoftvol during listening or while handing off to TTS.
music_stock_gain()
{
    local action="$1" dir=/tmp/lx06-music-duck stamp now last
    local current normal left right target_left target_right
    [ "$action" != try-release ] || action=release
    [ ! -f "$dir/levels" ] || return 0
    read -r stamp _ < /proc/uptime || return 1
    now=${stamp%%.*}
    if [ "$action" = active ]; then
        # notifyvol tracks the device volume while the stock player changes
        # mysoftvol for its own wake fade. Leave notifyvol untouched.
        normal=$(music_mixer_levels notifyvol)
        read -r left right <<EOF
$normal
EOF
        case "$left:$right" in *[!0-9:]*|:*|*:) return 1;; esac
        target_left=$((left > 48 ? left - 48 : left > 0 ? 1 : 0))
        target_right=$((right > 48 ? right - 48 : right > 0 ? 1 : 0))
        current=$(music_mixer_levels mysoftvol)
        if [ "$current" != "$target_left $target_right" ]; then
            amixer cset name=mysoftvol "$target_left,$target_right" >/dev/null 2>&1 || return 1
        fi
        printf '%s %s %s %s %s\n' "$now" "$left" "$right" "$target_left" "$target_right" >"$dir/stock-levels"
        return
    fi
    [ -r "$dir/stock-levels" ] || return 0
    read -r last left right target_left target_right <"$dir/stock-levels" || return 1
    case "$last:$left:$right:$target_left:$target_right" in *[!0-9:]*|*::*|:*|*:) return 1;; esac
    [ "$action" = release ] || [ "$((now - last))" -ge 2 ] || return 0
    current=$(music_mixer_levels mysoftvol)
    if [ "$current" = "$target_left $target_right" ]; then
        amixer cset name=mysoftvol "$left,$right" >/dev/null 2>&1 || return 1
    fi
    rm -f "$dir/stock-levels"
}

# LX06 uses mysoftvol for music and notifyvol for assistant replies.
# The music softvol control advances 0.20 dB per step. Subtracting 48 steps
# gives -9.6 dB, or approximately one-third of the original signal amplitude.
music_wake_gain()
{
    local action="$1" only_music="${2:-}" levels left right saved_left saved_right last_left last_right
    local gain_dir=/tmp/lx06-music-duck
    # The PCM worker applies gain to music samples only. Leave the native
    # dialogue mixer and its own wake protocol untouched.
    if [ -n "$only_music" ] && { music_pcm_active ||
         { [ "$only_music" = queued ] && { [ -x /usr/lib/lx06/music-pcm ] ||
             [ -x /data/lx06/music-provider-runtime/bilibili-pcm ]; }; }; }; then
        return 0
    fi
    if [ "$action" = stop ]; then
        # A late ready/stop from stock XiaoAi must not release the active
        # script session's gain or restart music lighting over its dialogue.
        if [ "$only_music" != owner ] &&
           [ -f "$gain_dir/levels" ] &&
           /usr/lib/lx06/xiaoai/session-run busy >/dev/null 2>&1; then
            return 0
        fi
        if [ "$only_music" != owner ] && [ -f "$gain_dir/stock-levels" ]; then
            ubus -t 1 call mediaplayer player_wakeup '{"action":"stop"}'
            music_stock_gain release
            return
        fi
        if [ "$only_music" != owner ] || ! music_managed_file_active; then
            ubus -t 1 call mediaplayer player_wakeup '{"action":"stop"}'
        fi
        if [ -d "$gain_dir" ] && [ ! -L "$gain_dir" ] && [ -O "$gain_dir" ] &&
           [ -f "$gain_dir/levels" ]; then
            # The native player sometimes skips gain restoration after a
            # rejected playlist has already stopped. Restore our own exact
            # attenuation only if it still owns the mixer.
            IFS=' ' read -r saved_left saved_right last_left last_right < "$gain_dir/levels"
            levels=$(music_mixer_levels mysoftvol)
            if [ "$levels" = "$last_left $last_right" ]; then
                case "$saved_left:$saved_right" in
                    *[!0-9:]*|:*|*:) ;;
                    *) amixer cset name=mysoftvol "$saved_left,$saved_right" >/dev/null 2>&1 || :;;
                esac
            fi
            rm -f "$gain_dir/levels"
            if music_is_playing &&
               [ "$(ubus -t 1 call mediaplayer get_playled_status 2>/dev/null | jsonfilter -e '@.info')" = 1 ]; then
                /bin/show_led 14 >/dev/null 2>&1 || :
            fi
        fi
        return
    fi
    if [ -z "$only_music" ]; then
        local managed=0
        if music_managed_file_active file-reader; then managed=1; fi
        ubus -t 1 call mediaplayer player_wakeup "{\"action\":\"$action\"}" || return 1
        if [ "$managed" = 1 ]; then
            /bin/shut_led 14 >/dev/null 2>&1 || :
            music_stock_gain active
        fi
        return
    fi
    if [ "$only_music" = queued ] || music_is_playing; then
        levels=$(music_mixer_levels mysoftvol)
        if [ -n "$only_music" ] && [ -r "$gain_dir/stock-levels" ]; then
            read -r _ saved_left saved_right last_left last_right <"$gain_dir/stock-levels" || :
            if [ "$levels" = "$last_left $last_right" ]; then levels="$saved_left $saved_right"; fi
        fi
    elif [ "$only_music" = music-only ]; then
        return 1
    fi
    if ! music_managed_file_active; then
        ubus -t 1 call mediaplayer player_wakeup "{\"action\":\"$action\"}" || return 1
    fi
    [ -n "$levels" ] || return 0
    IFS=' ' read -r left right <<EOF
$levels
EOF
    [ -d "$gain_dir" ] || { (umask 077; mkdir "$gain_dir") 2>/dev/null || :; }
    [ -d "$gain_dir" ] && [ ! -L "$gain_dir" ] && [ -O "$gain_dir" ] || return 0
    if [ -f "$gain_dir/levels" ] && [ ! -L "$gain_dir/levels" ]; then
        IFS=' ' read -r saved_left saved_right last_left last_right < "$gain_dir/levels"
        if [ "$left,$right" = "$last_left,$last_right" ]; then
            left=$saved_left right=$saved_right
        fi
    fi
    case "$left:$right" in *[!0-9:]*|:*|*:) return 0;; esac
    last_left=$((left > 48 ? left - 48 : left > 0 ? 1 : 0))
    last_right=$((right > 48 ? right - 48 : right > 0 ? 1 : 0))
    if amixer cset name=mysoftvol "$last_left,$last_right" >/dev/null 2>&1; then
        (umask 077; printf '%s %s %s %s\n' "$left" "$right" "$last_left" "$last_right" >"$gain_dir/levels")
        rm -f "$gain_dir/stock-levels"
    fi
    return 0
}

# Opening or replacing a playlist may rewrite mysoftvol after player_wakeup.
# Keep the current session's music attenuation without replaying the wake
# transition or touching notifyvol.
music_refresh_gain()
{
    local gain_file=/tmp/lx06-music-duck/levels saved_left saved_right last_left last_right levels left right
    if music_pcm_active; then return 0; fi
    [ -f "$gain_file" ] && [ ! -L "$gain_file" ] || return 0
    IFS=' ' read -r saved_left saved_right last_left last_right < "$gain_file" || return 0
    levels=$(music_mixer_levels mysoftvol)
    [ -n "$levels" ] && [ "$levels" != "$last_left $last_right" ] || return 0
    IFS=' ' read -r left right <<EOF
$levels
EOF
    last_left=$((left > 48 ? left - 48 : left > 0 ? 1 : 0))
    last_right=$((right > 48 ? right - 48 : right > 0 ? 1 : 0))
    if amixer cset name=mysoftvol "$last_left,$last_right" >/dev/null 2>&1; then
        (umask 077; printf '%s %s %s %s\n' "$left" "$right" "$last_left" "$last_right" >"$gain_file")
    fi
}

music_gain_locked()
(
    local dir=/tmp/lx06-music-duck
    [ -d "$dir" ] || { (umask 077; mkdir "$dir") 2>/dev/null || :; }
    [ -d "$dir" ] && [ ! -L "$dir" ] && [ -O "$dir" ] || exit 1
    umask 077
    exec 9>"$dir/lock" || exit 1
    if [ "$1" = music_refresh_gain ] || { [ "$1" = music_stock_gain ] && [ "$2" != release ]; }; then
        flock -n -x 9 || exit 0
    else
        flock -x 9 || exit 1
    fi
    "$@"
)

case "$1" in
    --lx06-music-announce|--lx06-music-unavailable)
        if [ "$1" = --lx06-music-unavailable ]; then
            message='暂时无法切换歌曲，请稍后再试。'
        else
            [ -n "$2" ] && [ "${#2}" -le 127 ] || exit 2
            phrase="$2"
            for prefix in 请帮我 麻烦帮我 帮我 给我 请; do
                case "$phrase" in "$prefix"*) phrase=${phrase#"$prefix"}; break;; esac
            done
            for prefix in 随便播放点 随便放点 播放歌曲 播放一首 我要听 我想听 放一首 来一首 播放 放首 来首 来点 开点 听; do
                case "$phrase" in "$prefix"*) phrase=${phrase#"$prefix"}; break;; esac
            done
            message="为你播放${phrase:-音乐}。"
        fi
        music_gain_locked music_stock_gain release || :
        . /usr/share/libubox/jshn.sh || exit 1
        json_init
        json_add_string text "$message"
        json_add_int play 1
        json_add_int save 0
        exec ubus -t 3 call mibrain text_to_speech "$(json_dump)";;
    --lx06-music-arm) music_gain_locked music_wake_gain start queued; exit $?;;
    --lx06-music-start) music_gain_locked music_wake_gain start music-only; exit $?;;
    --lx06-music-refresh) music_gain_locked music_refresh_gain; exit $?;;
    --lx06-music-focus-idle) music_pcm_focus idle "$2"; exit $?;;
    --lx06-music-stock)
        case "${2:-}" in active|idle|release|try-release) music_gain_locked music_stock_gain "$2"; exit $?;; *) exit 2;; esac;;
    --lx06-music-stop) music_gain_locked music_wake_gain stop owner; exit $?;;
    --lx06-stop-tts)
        # LX06 stops the common music player too when the TTS stop request is
        # sent while music owns it. Also skip the ~200ms stop RPC when
        # mediaplayer is already idle (status != 1).
        _st=$(ubus -t 1 call mediaplayer player_get_play_status 2>/dev/null || :)
        case "$_st" in
            *'"status": 1'*|*'"status":1'*|*'\"status\": 1'*|*'\"status\":1'*)
                if music_is_playing; then
                    exit 0
                fi
                exec ubus -t 1 call mediaplayer player_play_operation '{"media":"tts","action":"stop"}';;
            '')
                if [ -f /tmp/lx06-music-duck/levels ]; then
                    exit 0
                fi
                exec ubus -t 1 call mediaplayer player_play_operation '{"media":"tts","action":"stop"}';;
            *)
                exit 0;;
        esac;;
esac

is_wifi_ready()
{
    STRING=`wpa_cli status 2>/dev/null` || exit 0
    echo $STRING | grep -q 'wpa_state=COMPLETED' || exit 0
}

play_wakeup()
{
    music_gain_locked music_wake_gain start
    /usr/bin/voip_helper -e wakeup_start & > /dev/null 2>&1
    ubus -t 1 call ai_crontab remove_all &> /dev/null 2>&1
    # wakeup_start 会武装 voip filter，官方 TTS 的 FinishSpeakStream 被
    # rejected by voip filter 丢掉。ready 不来时过滤一直挂着。叮声后放开。
    ( sleep 1; /usr/bin/voip_helper -e wakeup_end >/dev/null 2>&1 ) &
}

play_wakeup_first()
{
    music_gain_locked music_wake_gain start
    /usr/bin/voip_helper -e wakeup_start & > /dev/null 2>&1
    ubus -t 1 call mediaplayer player_play_url {\"url\":\"file:///usr/share/sound/first_voice.opus\",\"type\":$1}
}

play_wakeup_oneshot()
{
    music_gain_locked music_wake_gain start
    /usr/bin/voip_helper -e wakeup_start & > /dev/null 2>&1
    ( sleep 1; /usr/bin/voip_helper -e wakeup_end >/dev/null 2>&1 ) &
}

WuW_audio_upload()
{
    local vendor=$(micocfg_speech_vendor)
    #local time=$(TZ=cst-8 date +%y%m%d%H%M%S)
    local time=$(date -u +%y%m%d%H%M%S)
    #local channel=$(micocfg_channel)

    killall pns_upload_helper > /dev/null 2>&1

    #if [ "release" = $channel ] && [ "misWuW" != $2 ]; then
    #    return 0
    #fi

    if [ -d /tmp/mipns/upload/ ]; then
        rm -rf /tmp/mipns/upload/* > /dev/null 2>&1
    else
        mkdir /tmp/mipns/upload/ > /dev/null 2>&1
    fi

    if [ "nuance" = $vendor ]; then
        cp -r /tmp/mipns/nuance/wuw_dump/* /tmp/mipns/upload/ > /dev/null 2>&1
        /usr/bin/pns_upload_helper nuance $2 & > /dev/null 2>&1
        /usr/bin/pns_upload_helper nuance ASR & > /dev/null 2>&1
    elif [ "soundai" = $vendor ]; then
        cp /tmp/mipns/soundai/wuw_dump/* /tmp/mipns/upload/ > /dev/null 2>&1
        rm /tmp/mipns/soundai/wuw_dump/* > /dev/null 2>&1
        cp /tmp/mipns/xiaomi/wuw_dump/* /tmp/mipns/upload/ > /dev/null 2>&1
        rm /tmp/mipns/xiaomi/wuw_dump/* > /dev/null 2>&1
        #if [ "misWuW" = $1 ]; then
        #    /usr/bin/pns_upload_helper soundai $1 $time $2 & > /dev/null 2>&1
        #fi
        # soundai mono-channel
        /usr/bin/pns_upload_helper soundai $1 $time $2 & > /dev/null 2>&1
        # xiaomi original
        /usr/bin/pns_upload_helper xiaomi Original $time $2 & > /dev/null 2>&1
    elif [ "gmems" = $vendor ]; then
        cp /tmp/mipns/gmems/wuw_dump/* /tmp/mipns/upload/ > /dev/null 2>&1
        rm /tmp/mipns/gmems/wuw_dump/* > /dev/null 2>&1
        #cp /tmp/mipns/xiaomi/wuw_dump/* /tmp/mipns/upload/ > /dev/null 2>&1
        #rm /tmp/mipns/xiaomi/wuw_dump/* > /dev/null 2>&1
        # gmems mono-channel
        /usr/bin/pns_upload_helper gmems $1 $time $2 & > /dev/null 2>&1
        # xiaomi original
        #/usr/bin/pns_upload_helper xiaomi Original $time $2 & > /dev/null 2>&1
    elif [ "horizon" = $vendor ]; then
        cp /tmp/mipns/horizon/wuw_dump/* /tmp/mipns/upload/ > /dev/null 2>&1
        rm /tmp/mipns/horizon/wuw_dump/* > /dev/null 2>&1
        cp /tmp/mipns/xiaomi/wuw_dump/* /tmp/mipns/upload/ > /dev/null 2>&1
        rm /tmp/mipns/xiaomi/wuw_dump/* > /dev/null 2>&1
        # horizon mono-channel
        /usr/bin/pns_upload_helper horizon $1 $time $2 & > /dev/null 2>&1
        # horizon original
        /usr/bin/pns_upload_helper horizon Original $time $2 & > /dev/null 2>&1
    elif [ "xiaomi" = $vendor ]; then
        cp /tmp/mipns/xiaomi/wuw_dump/* /tmp/mipns/upload/ > /dev/null 2>&1
        rm /tmp/mipns/xiaomi/wuw_dump/* > /dev/null 2>&1
        # xiaomi mono-channel
        /usr/bin/pns_upload_helper xiaomi $1 $time $2 & > /dev/null 2>&1
        # xiaomi original
        /usr/bin/pns_upload_helper xiaomi Original $time $2 & > /dev/null 2>&1
    fi
}

bf_end_show(){
    local hardware=$(micocfg_model)

    if [ "LX01" = $hardware ] || [ "LX05A" = $hardware ] || [ "LX05" = $hardware ] || [ "L07A" = $hardware ]; then
        sleep 1
    fi
    /bin/show_led 11 "$1"
}

play_tips() {
    if [ "$1" = "" ]; then
        index=`date '+%s'`
        index=$((index%6))
        sound_file=tip_ai.opus
        if [ $index -eq  1 ]; then
            sound_file=tip_en.opus
        elif [ $index -eq  2 ]; then
            sound_file=tip_shaodengo.opus
        elif [ $index -eq  3 ]; then
            sound_file=tip_shenme.opus
        elif [ $index -eq  4 ]; then
            sound_file=tip_shuoba.opus
        elif [ $index -eq  5 ]; then
            sound_file=tip_zaine.opus
        fi
    else
        sound_file=$1
    fi
    ubus -t 1 call mediaplayer player_play_url {\"url\":\"file:///usr/share/sound/${sound_file}\",\"type\":1}
}

play_tone() {
    ubus call pnshelper event_notify {\"src\":3,\"event\":12}
    logger -t wakeup.sh -p 3 "tone tts start"
    qplayer $1
    logger -t wakeup.sh -p 3 "tone tts end"
    ubus call pnshelper event_notify {\"src\":3,\"event\":13}  
}

# ---------- V28.2 OFFICIAL-GATE:「官方小爱同学」唤醒词开关 ----------
# /data/wakeword/official_xiaoai: 缺文件或 1=开；只有写成 0 才关。
# OFF → pns「小爱同学」KWS 触发的全部唤醒副作用(叮咚/LED/云对话上传)统一屏蔽,
#       说「小爱同学」= 无声音、无灯光、无云应答, 即「唤不醒」;
#       pns 仍常驻运行(它是唯一上行源: 本地唤醒词KWS/录音/小智/豆包流都来自其扇出),
#       mico 官方云链路保持, 供本地唤醒词(小智小智等)对接官方接口。
# 本地唤醒词触发官方链路时以 XAOAI_LOCAL=1 调用(webd/localwakeup), 不受屏蔽。
case "$1" in
    WuW|WuW_oneshot|WuW_first|WuW_first_unregister|WuW_uploading|WuW_next_song|bf|bf_end|think|speek|multirounds|wakeup_2|noangle|noangle_end|wuw_tips)
        _off=$(cat /data/wakeword/official_xiaoai 2>/dev/null)
        if [ "$XAOAI_LOCAL" != "1" ] && [ "$_off" = "0" ]; then
            # V40: 虚拟唤醒一次性 marker（webd 写 unix 时间戳）：本地唤醒词
            # 触发的 pns KWS 握手级联视同 XAOAI_LOCAL，不被 OFF 门屏蔽
            # （b2: 官方词关闭时本地词仍可走官方云）。15s 有效窗，消费即删。
            if [ -f /tmp/lx06-local-wake ]; then
                _lwts=$(cat /tmp/lx06-local-wake 2>/dev/null)
                _lwnow=$(date +%s)
                case "$_lwts" in ''|*[!0-9]*) _lwage=999 ;; *) _lwage=$((_lwnow - _lwts)) ;; esac
                rm -f /tmp/lx06-local-wake
                if [ "$_lwage" -ge 0 ] && [ "$_lwage" -le 15 ]; then
                    XAOAI_LOCAL=1
                    logger -t wakeup.sh -p 6 "OFFICIAL-GATE: local-wake marker (age ${_lwage}s) -> bypass"
                fi
            fi
        fi
        if [ "$XAOAI_LOCAL" != "1" ] && [ "$_off" = "0" ]; then
            logger -t wakeup.sh -p 6 "OFFICIAL-GATE: official_xiaoai=OFF -> suppress $1"
            exit 0
        fi
        : > /tmp/lx06-official-wake
        ;;
esac

# Stock firmware can enter listening through the beamforming callbacks
# without calling the wake chime. Keep focus through listening and speech.
case "$1" in
    WuW|WuW_oneshot|WuW_first|WuW_first_unregister|bf|bf_end|think|speek|multirounds|noangle)
        music_pcm_focus start || :;;
esac

case "$1" in
    WuW)
	play_wakeup
    ;;
    WuW_oneshot)
	play_wakeup_oneshot
    ;;
    WuW_first)
	play_wakeup_first 7
    ;;
    WuW_first_unregister)
	play_wakeup_first 1
    ;;
    WuW_uploading)
	WuW_audio_upload $2
    ;;
    WuW_next_song)
	ubus -t 1 call mediaplayer player_play_operation {\"action\":\"next\",\"media\":\"wakeup_local\"}
    ;;
    bf)
	# angle
	hardware=$(micocfg_model)
        if [ "L17A" = $hardware ]; then
		# in continues mode, bf called serval times
		[ -n "$2" ] && nice -n-20 /bin/show_led 1 "$2"
	else
		nice -n-20 /bin/show_led 1 "$2"
	fi
	;;
    bf_end)
	# angle
    /bin/shut_led 1
	bf_end_show "$2"
	;;
    ready)
	music_pcm_focus stop || :
        music_stock_speech_light stop || :
	nice -n-20 /bin/show_led 11 "$2"
	nice -n-20 /bin/shut_led 2
	music_gain_locked music_wake_gain stop
	/usr/bin/voip_helper -e wakeup_end & > /dev/null 2>&1
	hardware=$(micocfg_model)
	if [ "L09A" = $hardware ] || [ "L09B" = $hardware ] || [ "LX06" = $hardware ] || [ "L06A" = $hardware ]; then
		nice -n-20 /bin/shut_led 11
	fi
	if [ "L17A" = $hardware ]; then
		/bin/shut_led 11
		/bin/shut_led 1
	fi
	#WuW_audio_upload $3 $4
	;;
    ready_delay)
	sleep 2
	music_pcm_focus stop || :
        music_stock_speech_light stop || :
	nice -n-20 /bin/show_led 11 "$2"
	nice -n-20 /bin/shut_led 2
	music_gain_locked music_wake_gain stop
	/usr/bin/voip_helper -e wakeup_end & > /dev/null 2>&1
	hardware=$(micocfg_model)
	if [ "L09A" = $hardware ] || [ "L09B" = $hardware ] || [ "LX06" = $hardware ] || [ "L06A" = $hardware ]; then
		nice -n-20 /bin/shut_led 11
	fi
	if [ "L17A" = $hardware ]; then
		/bin/shut_led 11
		/bin/shut_led 1
	fi
	#WuW_audio_upload $3 $4
	;;
    continous_md_end)
    music_pcm_focus stop || :
        music_stock_speech_light stop || :
    /bin/shut_led 1
    music_gain_locked music_wake_gain stop
	/usr/bin/voip_helper -e wakeup_end & > /dev/null 2>&1
    ;;
    noangle)
	if [ ! -f /tmp/lx06-cont-listen-lit ]; then
		nice -n-20 /bin/show_led 9
	fi
	;;
    noangle_end)
	sleep 1
	music_pcm_focus stop || :
	/bin/shut_led 9
	/bin/shut_led 1
	;;
    stop)
	is_wifi_ready
	music_pcm_focus stop || :
        music_stock_speech_light stop || :
	nice -n-20 /bin/shut_led 9
	nice -n-20 /bin/shut_led 1
	music_gain_locked music_wake_gain stop || :
	;;
	wakeup_1)
	;;
	wakeup_2)
    ubus -t 1 call alarm wakeup_notify &> /dev/null 2>&1
	;;
    think)
	nice -n-20 /bin/show_led 2 "$2"
	;;
    speek)
	music_stock_speech_light start || :
    # Stock replies may use the same PCM volume as the previous music URL.
    # Restore it at the speech handoff, before the reply plays.
    [ ! -f /tmp/lx06-music-duck/stock-levels ] || music_gain_locked music_stock_gain release || :
	;;
    multirounds)
	ubus -t 1 call qplayer play {\"play\":\"/usr/share/common_sound/multirounds_tone.opus\"}
	music_gain_locked music_wake_gain multistart
	;;
    tone)
    play_tone $2
    ;;
    command_timeout)
        music_pcm_focus stop || :
        music_stock_speech_light stop || :
        ubus -t 1 call mediaplayer player_play_url {\"url\":\"file:///usr/share/sound/command_timeout.opus\",\"type\":1}
        ;;
    wifi_disconnect)
        sleep 2
        ubus -t 1 call mediaplayer player_play_url {\"url\":\"file:///usr/share/sound/wifi_disconnect.opus\",\"type\":1}
        ;;
    internet_disconnect)
        ubus -t 1 call mediaplayer player_play_url {\"url\":\"file:///usr/share/sound/internet_disconnect.opus\",\"type\":1}
        ;;
    mibrain_connect_timeout)
        ubus -t 1 call mediaplayer player_play_url {\"url\":\"file:///usr/share/sound/mibrain_service_unavailable.opus\",\"type\":1}
        ;;
    mibrain_service_timeout)
        ubus -t 1 call mediaplayer player_play_url {\"url\":\"file:///usr/share/sound/mibrain_service_unavailable.opus\",\"type\":1}
        ;;
    mibrain_network_unreachable)
        ubus -t 1 call mediaplayer player_play_url {\"url\":\"file:///usr/share/sound/mibrain_service_unavailable.opus\",\"type\":1}
        ;;
    mibrain_service_unreachable)
        sleep 2
        ubus -t 1 call mediaplayer player_play_url {\"url\":\"file:///usr/share/sound/mibrain_service_unavailable.opus\",\"type\":1}
        ;;
    mibrain_auth_failed)
        ubus -t 1 call mediaplayer player_play_url {\"url\":\"file:///usr/share/sound/mibrain_auth_failed.opus\",\"type\":1}
        ;;
    mibrain_start_failed)
        ubus -t 1 call mediaplayer player_play_url {\"url\":\"file:///usr/share/sound/mibrain_service_unavailable.opus\",\"type\":1}
        ;;
    mibrain_unregistered)
        ubus -t 1 call mediaplayer player_play_url {\"url\":\"file:///usr/share/sound/mibrain_auth_failed_loading.opus\",\"type\":1}
        ;;
    upgrade_now)
        ubus -t 1 call mediaplayer player_play_url {\"url\":\"file:///usr/share/sound/upgrade_now.opus\",\"type\":1}
        ;;
    upgrade_later)
        ubus -t 1 call mediaplayer player_play_url {\"url\":\"file:///usr/share/sound/upgrade_later.opus\",\"type\":1}
        ;;
    wuw_tips)
        play_tips "$2"
        ;;
    welcome)
        ubus -t 1 call mediaplayer player_play_url {\"url\":\"file:///usr/share/common_sound/welcome.opus\",\"type\":1}
        ;;
    unpair_adv_timeout)
        ubus -t 1 call mediaplayer player_play_url {\"url\":\"file:///usr/share/sound/wifi_timeout_exit_config.opus\",\"type\":1}
        ;;
esac
