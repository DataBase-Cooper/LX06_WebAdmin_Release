#!/bin/sh
# Own only the local paired-stream subscriber and its children.
#AUDIO-PATH: native-vpm
dir=/usr/lib/lx06/wakeword
reader=/usr/lib/lx06/xiaoai/processed-mic-read
session=/usr/lib/lx06/xiaoai/session-run
keeper=/usr/bin/lx06-keeper
state=/tmp/lx06-openwakeword
work=$state/worker-$$
supervisor_pid=
log_pid=
launching=0
stopping=0
last_status=

umask 077
mkdir -p "$state" && mkdir "$work" || exit 1
for retired in "$state"/worker-*; do
    [ -d "$retired" ] && [ "$retired" != "$work" ] || continue
    pid=${retired##*-}
    case "$pid" in ''|*[!0-9]*) continue ;; esac
    kill -0 "$pid" 2>/dev/null && continue
    rm -f "$retired/control" "$retired/events" "$retired/diagnostics" "$retired/event" "$retired/status"
    rmdir "$retired"
done
rm -f "$state/ready"
capture_status() {
    [ "$last_status" = "$1" ] && return 0
    printf '%s\n' "$1" >"$work/status" && mv -f "$work/status" "$state/capture-status" &&
        last_status=$1
}
capture_status starting
progress() {
    local uptime seconds
    read -r uptime _ </proc/uptime || return 1
    seconds=${uptime%%.*}
    printf '%s %s\n' "$$" "$((seconds + $1))" >"$state/health"
}
progress 35
stop_pipeline() {
    if [ -n "$supervisor_pid" ]; then
        printf Q >&9 2>/dev/null || :
        wait "$supervisor_pid" 2>/dev/null || :
        supervisor_pid=
    fi
    exec 7<&- 8>&- 9>&-
}
cleanup() {
    rm -f "$state/ready"
    capture_status stopped
    stop_pipeline
    exec 6>&-
    [ -z "$log_pid" ] || wait "$log_pid" 2>/dev/null || :
    rm -f "$work/control" "$work/events" "$work/diagnostics" "$work/event" "$work/status"
    rmdir "$work"
}
trap cleanup EXIT
trap 'if [ "$launching" = 1 ]; then stopping=1; else exit 0; fi' INT TERM
note() { printf '%s %s\n' "$(date '+%F %T')" "$*" >&6; }

exec 6>/dev/null
if [ -x "$keeper" ] && mkfifo -m 600 "$work/diagnostics"; then
    exec 6<>"$work/diagnostics"
    if "$keeper" log prepare-fifo >&6; then
        "$keeper" log wake <"$work/diagnostics" 6>&- &
        log_pid=$!
    else
        exec 6>/dev/null
    fi
fi
mkfifo -m 600 "$work/control" "$work/events" || exit 1
failures=0
failure_start=0
model_warm=0
while :; do
    progress 35
    if "$session" busy; then
        capture_status dialogue
        sleep 2 6>&-
        continue
    fi
    if ! "$dir/openwakeword-detect" --enabled; then
        capture_status disabled
        sleep 2 6>&-
        continue
    fi
    available=0
    while read -r key value _; do
        [ "$key" = MemAvailable: ] || continue
        case "$value" in ''|*[!0-9]*) ;; *) available=$value;; esac
        break
    done </proc/meminfo
    if [ "$available" -lt 20000 ]; then
        capture_status resources
        sleep 2 6>&-
        continue
    fi
    if [ "$model_warm" = 0 ]; then
        # Populate read-only page cache before subscribing to the real-time tap.
        if ! cat "$dir/weights.bin" >/dev/null 6>&-; then
            capture_status model_wait
            note 'wake weights unreadable; retry in 15s'
            sleep 15 6>&-
            continue
        fi
        model_warm=1
    fi
    if [ "$failures" -eq 0 ]; then capture_status starting; fi
    rm -f "$state/suspended" "$state/ready"
    exec 9<>"$work/control" 8<>"$work/events"
    launching=1
    ( printf 'KWS_READY\n'
      exec "$dir/kws-supervisor" --watch-parent "$$" "$reader" --name kws --kws-paired -- "$dir/openwakeword-detect"
    ) <&9 9>&- 8>&- >"$work/events" 2>&6 6>&- &
    supervisor_pid=$!
    launching=0
    [ "$stopping" = 0 ] || exit 0
    exec 7<"$work/events"
    IFS= read -r ready <&7
    exec 8>&-
    [ "$ready" = KWS_READY ] || exit 1
    handed_off=0
    while read -r kind label score stock stock_first stock_end physical idle first end stamp trailing <&7; do
        if [ "$kind" = OWW_CAPTURE_READY ]; then
            progress 35
            : >"$state/ready"
            capture_status listening
            continue
        fi
        if [ "$kind" = OWW_CAPTURE_PROGRESS ]; then
            progress 35
            continue
        fi
        [ "$kind" = WAKE_PAIRED ] && [ -n "$stamp" ] && [ -z "$trailing" ] || continue
        case "$label" in nihao_xiaozhi|hey_jarvis|hey_mycroft|hey_rhasspy|hey_grok|haibao_haibao|hey_nova|hey_tars|\
             nihao_guanjia) ;; *) continue ;; esac
        printf '%s %s %s %s %s %s %s %s %s %s openwakeword\n' \
            "$label" "$score" "$stock" "$stock_first" "$stock_end" "$physical" "$idle" \
            "$first" "$end" "$stamp" >"$work/event" || continue
        printf E >&9 || break
        while IFS= read -r drain <&7; do
            case "$drain" in KWS_DRAINED|KWS_DRAIN_PENDING)
                if mv -f "$work/event" /tmp/lx06-ww-event.paired; then
                    handed_off=1
                    note "wake label=$label score=$score paired=1 detector=openwakeword"
                else
                    note "wake publish_failed label=$label detector=openwakeword"
                fi
                break ;;
            esac
        done
        break
    done
    rm -f "$state/ready"
    stop_pipeline
    IFS=' .' read -r now _ </proc/uptime || exit 1
    if [ "$handed_off" = 1 ] || [ -f "$state/suspended" ]; then
        if [ "$handed_off" = 1 ]; then capture_status dialogue; else capture_status resources; fi
        failures=0
    else
        capture_status stream_retry
        if [ "$failures" = 0 ] || [ "$((now - failure_start))" -ge 20 ]; then
            failure_start=$now
            failures=0
        fi
        failures=$((failures + 1))
        if [ "$failures" -ge 4 ]; then
            printf '%s\n' 'repeated stream interruptions' >"$state/suspended"
            note 'capture repeatedly interrupted; retry in 30s'
            progress 45
            sleep 30 6>&-
            failures=0
        fi
    fi
    sleep 2 6>&-
done
