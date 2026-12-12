#!/bin/sh
# SPDX-License-Identifier: AGPL-3.0-only
set -eu
umask 077
base=https://passport.bilibili.com/x/passport-login/web/qrcode
accounts=/data/lx06/music-accounts
credential=$accounts/bilibili
fail() { printf '{"message":"%s"}\n' "$1"; exit 1; }
field() { printf '%s' "$1" | jsonfilter -e "$2"; }

prepare_account_store() {
    for parent in /data "${accounts%/*}"; do
        [ -d "$parent" ] && [ ! -L "$parent" ] && [ -O "$parent" ] || return 1
        permissions=$(LC_ALL=C ls -ld "$parent") || return 1
        case "$permissions" in ?????w*|????????w*) return 1;; esac
    done
    if [ ! -e "$accounts" ] && [ ! -L "$accounts" ]; then
        mkdir -m 700 "$accounts" 2>/dev/null || [ -d "$accounts" ] || return 1
    fi
    [ -d "$accounts" ] && [ ! -L "$accounts" ] && [ -O "$accounts" ] || return 1
    permissions=$(LC_ALL=C ls -ld "$accounts") || return 1
    case "$permissions" in drwx------\ *) ;; *) chmod 700 "$accounts" || return 1;; esac
    if [ -e "$credential" ] || [ -L "$credential" ]; then
        [ -f "$credential" ] && [ ! -L "$credential" ] && [ -O "$credential" ] || return 1
    fi
    return 0
}

prepare_account_store || fail '账号存储权限不正确。'
work=$(mktemp -d /tmp/lx06-bili-qr.XXXXXX) || exit 1
saved=
trap 'rm -f "$work/headers"; rmdir "$work"; if [ -n "$saved" ]; then rm -f "$saved"; fi' EXIT
trap 'exit 1' HUP INT TERM
request() (
    # Reject oversized responses even when the server doesn't advertise a size.
    ulimit -f 64
    printf 'url = "%s"\n' "$1" | /usr/bin/curl -qfsS --proto '=https' --noproxy '*' \
        --connect-timeout 3 --max-time 7 --max-filesize 32768 \
        -A 'Mozilla/5.0' -e https://passport.bilibili.com/ -D "$work/headers" --config -
)
data=$(request "$base/generate") || fail '无法连接哔哩哔哩扫码服务。'
[ "$(field "$data" '@.code' || :)" = 0 ] || fail '哔哩哔哩未返回二维码。'
url=$(field "$data" '@.data.url' || :)
key=$(field "$data" '@.data.qrcode_key' || :)
case "$key" in ''|*[!a-zA-Z0-9_-]*) fail '扫码凭据无效。';; esac
[ "${#key}" -le 128 ] || fail '扫码凭据无效。'
case "$url" in
    'https://account.bilibili.com/h5/account-h5/auth/scan-web?'*"qrcode_key=$key"*) ;;
    *) fail '扫码地址无效。';;
esac
[ "${#url}" -le 512 ] || fail '扫码地址无效。'
case "$url" in *[![:graph:]]*) fail '扫码地址无效。';; esac
printf '%s' "$url" | LC_ALL=C grep -Eq '^https://account\.bilibili\.com/h5/account-h5/auth/scan-web\?[A-Za-z0-9./:?=&_%+~-]+$' || fail '扫码地址无效。'
case "&${url#*\?}&" in *"&qrcode_key=$key&"*) ;; *) fail '扫码地址无效。';; esac
# Emit one bounded NDJSON record. If an encoder from an older installation
# returns a malformed or oversized image, the authorization link still works.
qr=$(printf '%s\n' "$url" | "$1") || qr=
case "$qr" in
    iVBORw0KGgo*)
        qr_data=${qr%%=*}
        case "$qr_data" in *[!A-Za-z0-9+/]*) qr=;; esac
        case "$qr" in *=*) case "${qr#"$qr_data"}" in '='|'==') ;; *) qr=;; esac;; esac
        [ "${#qr}" -ge 24 ] && [ "${#qr}" -le 2048 ] && [ "$((${#qr} % 4))" -eq 0 ] || qr=;;
    *) qr=;;
esac
login_prompt() {
    if [ -n "$qr" ]; then
        printf '{"message":"%s","qr":"%s","link":"%s"}\n' "$1" "$qr" "$url"
    else
        printf '{"message":"%s","link":"%s"}\n' "$1" "$url"
    fi
}
login_prompt '请用哔哩哔哩 App 扫码，并在手机上确认。'
now() { cut -d. -f1 /proc/uptime; }
end=$(($(now) + 175))
last=86101
while [ "$(now)" -lt "$end" ]; do
    sleep 3
    data=$(request "$base/poll?qrcode_key=$key") || continue
    [ "$(field "$data" '@.code' || :)" = 0 ] || continue
    state=$(field "$data" '@.data.code' || :)
    case "$state" in
        86101) ;;
        86090) [ "$last" = "$state" ] || printf '%s\n' '{"message":"已扫码，请在手机上确认。"}';;
        86038) fail '二维码已过期，请重新登录。';;
        0)
            # Parse only provider-issued Set-Cookie headers. Never display them.
            cookies=$(awk '
              tolower($0) ~ /^set-cookie:[[:space:]]*/ {
                sub(/^[^:]*:[[:space:]]*/,""); split($0,p,";"); sub(/\r$/, "", p[1]);
                if ($0 ~ /[Dd][Oo][Mm][Aa][Ii][Nn]=/ && tolower($0) !~ /;[[:space:]]*domain=\.?bilibili\.com([;\r[:space:]]|$)/) next;
                if (p[1] ~ /^SESSDATA=[A-Za-z0-9%_,=.+\/-]+$/) sess=p[1];
                if (p[1] ~ /^DedeUserID=[0-9]+$/) uid=p[1];
              }
              END { if (sess && uid) printf "%s; %s", uid, sess }
            ' "$work/headers")
            [ -n "$cookies" ] || fail '手机已确认，但平台没有返回可保存的登录凭据。'
            prepare_account_store || fail '账号存储权限不正确。'
            saved=$(mktemp "$accounts/.bili-login.XXXXXX") || fail '无法保存登录状态。'
            printf '%s' "$cookies" >"$saved" && mv -f "$saved" "$credential" || fail '无法保存登录状态。'
            saved=
            rm -f /tmp/lx06-online-music/bili-expired /tmp/lx06-online-music/bilibili-jar.txt /tmp/lx06-online-music/bilibili-jar.lock 2>/dev/null || :
            printf '%s\n' '{"message":"哔哩哔哩登录成功。"}'
            exit 0;;
    esac
    last=$state
done
fail '等待扫码超时，请重新登录。'
