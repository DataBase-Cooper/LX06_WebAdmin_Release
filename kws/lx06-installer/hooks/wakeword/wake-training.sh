#!/bin/sh
# Prompt and enrollment from the processed microphone mirror.
set -eu
umask 077
exec 9>/tmp/lx06-ww-mutate.lock
/usr/bin/flock -n 9 || exit 13
cancel=/tmp/lx06-training-job/cancel
check_cancel() { if [ -f "$cancel" ]; then exit 22; fi; }
check_cancel
/bin/sh /usr/lib/lx06/wake-report.sh --check || exit $?
[ "$(cat /tmp/lx06-openwakeword/capture-status 2>/dev/null)" = listening ] || exit 13
work=$(mktemp -d /tmp/lx06-train.XXXXXX) || exit 20
mic=
player=
cleanup() {
    for child in "$player" "$mic"; do
        if [ -n "$child" ]; then kill "$child" 2>/dev/null || :; wait "$child" 2>/dev/null || :; fi
    done
    rm -f "$work/ready" "$work/gate" "$work/diagnostics"
    rmdir "$work" 2>/dev/null || :
}
trap cleanup EXIT
trap 'exit 20' INT TERM
wait_child() {
    elapsed=0
    while kill -0 "$1" 2>/dev/null; do
        check_cancel
        [ "$elapsed" -lt 100 ] || exit 20
        sleep .1
        elapsed=$((elapsed+1))
    done
    wait "$1" || exit 20
    check_cancel
}
check_cancel
# The default ALSA PCM uses the user's existing mysoftvol playback level.
/usr/bin/aplay -q -D default /usr/lib/lx06/wake-training-prompt.wav >/dev/null 2>&1 &
player=$!
wait_child "$player"
player=
/usr/lib/lx06/xiaoai/processed-mic-read --name enrollment --ready-file "$work/ready" \
    --gate-file "$work/gate" --preroll-ms 0 --dur 6 > "$1" 2>"$work/diagnostics" &
mic=$!
i=0
while [ ! -f "$work/ready" ]; do
    check_cancel
    kill -0 "$mic" 2>/dev/null || exit 20
    [ "$i" -lt 35 ] || exit 20
    sleep .1
    i=$((i+1))
done
/usr/bin/aplay -q -D notify /usr/lib/lx06/wake-training-beep.wav >/dev/null 2>&1 &
player=$!
wait_child "$player"
player=
touch "$work/gate"
wait_child "$mic"
mic=
grep -q ' lost=0 ' "$work/diagnostics" || exit 21

