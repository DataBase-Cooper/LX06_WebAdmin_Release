#!/bin/sh
set -eu
umask 077
config=/data/lx06/wake-report.curl

[ -f "$config" ] && [ ! -L "$config" ] || exit 12
mode_owner=$(/bin/busybox ls -ldn "$config" | awk '{print $1 ":" $3}')
case "$mode_owner" in -rw-------:0|-r--------:0) ;; *) exit 12;; esac
[ "$(wc -c < "$config")" -le 128 ] || exit 12
token=$(sed -n 's/^header = "Authorization: Bearer \([A-Za-z0-9_-]\{43\}\)"$/\1/p' "$config")
[ "$(printf '%s' "$token" | wc -c)" -eq 43 ] || exit 12
[ "$1" != "--check" ] || exit 0

recording=$1
word=$2
kind=$3
case "$word:$kind" in
    nihao_xiaozhi:negative|nihao_guanjia:negative) ;;
    *) exit 14;;
esac
[ -f "$recording" ] && [ "$(wc -c < "$recording")" -le 128044 ] || exit 14
exec 9>/tmp/lx06-wake-report-submit.lock
/usr/bin/flock -n 9 || exit 13
result=$(printf 'header = "Authorization: Bearer %s"\n' "$token" |
    curl --disable --config - --silent --show-error --connect-timeout 3 --max-time 8 \
      --proto '=https' --tlsv1.2 --cacert /etc/ssl/certs/ca-certificates.crt \
      -H 'Content-Type: audio/wav' -H "X-LX06-Wake-Word: $word" -H "X-LX06-Sample-Kind: $kind" \
      --data-binary "@$recording" --output /dev/null --write-out '%{http_code}' \
      'https://wakeup.xiaoai.app/api/v1/false-wakes') || exit 14
case "$result" in
    2??) exit 0;;
    401|403) exit 12;;
    429) exit 13;;
    *) exit 14;;
esac
