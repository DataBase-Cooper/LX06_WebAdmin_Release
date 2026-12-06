# This fragment is embedded in xz_watch.sh before its Web action dispatcher.
xz_binding_identity() (
  umask 077
  [ ! -L "$BASE" ] || exit 1
  mkdir -m 700 "$BASE" 2>/dev/null ||
    { [ -d "$BASE" ] && [ ! -L "$BASE" ] && [ -O "$BASE" ]; } || exit 1
  chmod 700 "$BASE" || exit 1
  identity=$BASE/client_id
  if [ ! -e "$identity" ] && [ ! -L "$identity" ]; then
    id=$(cat /proc/sys/kernel/random/uuid) || exit 1
    case "$id" in ????????-????-????-????-????????????) ;; *) exit 1;; esac
    tmp=$(mktemp "$BASE/.client-id.XXXXXX") || exit 1
    trap 'rm -f "$tmp"' EXIT
    printf '%s\n' "$id" > "$tmp" || exit 1
    ln "$tmp" "$identity" 2>/dev/null || [ -f "$identity" ] || exit 1
  fi
  [ -f "$identity" ] && [ ! -L "$identity" ] && [ -O "$identity" ] &&
    [ -s "$identity" ] && chmod 600 "$identity"
)

xz_greeting_setup() {
  cache=$BASE/greetings
  if [ -e "$cache" ] || [ -L "$cache" ]; then
    { [ -d "$cache" ] && [ ! -L "$cache" ] && [ -O "$cache" ] && chmod 700 "$cache"; } ||
      { printf '%s\n' '{"message":"无法打开问候音频缓存，请检查目录权限。"}'; return 1; }
  fi
  [ -x "$BIN" ] && bin_ok ||
    { syslib_ok && payload_install >/dev/null; } ||
    { printf '%s\n' '{"message":"小智问候组件安装失败。"}'; return 1; }
  export XZ_HOME="$BASE" LD_LIBRARY_PATH=/usr/lib
  export XZ_CLIENT_ID_FILE="${XZ_CLIENT_ID_FILE:-$BASE/client_id}"
  export XZ_ALSA_DEVICE="${XZ_ALSA_DEVICE:-notify}"
  export XZ_TOKEN_SCRIPT="${LX06_SCRIPT_PATH:-$0}"
}

xz_greeting_run() {
  xz_greeting_setup || return 1
  "$SETTINGS" run "$0" "$BIN" "$@"
}

xz_greeting_schedule() {
  /usr/bin/lx06-keeper start xz-greeting-auto --root --timeout 180 -- \
    /bin/sh "$0" --greeting-install >/dev/null 2>&1
}

xz_greeting_after_binding() {
  if [ "${XZ_WAKE_GREETINGS:-[]}" != '[]' ]; then
    case "${XZ_ACCESS_TOKEN:-}" in
      ''|REPLACE_WITH_*)
        if XZ_ACCESS_TOKEN=$(/bin/sh "$0" --ota-token); then
          export XZ_ACCESS_TOKEN
        else
          case $? in
            3) printf '%s\n' '{"message":"绑定小智后将自动生成问候音频。"}'; return 0;;
            *) printf '%s\n' '{"message":"暂时无法确认小智绑定状态，请稍后检查绑定。"}'; return 1;;
          esac
        fi;;
    esac
  fi
  exec "$BIN" --greeting-update
}

xz_greeting_save() {
  "$SETTINGS" save "$0"
}

xz_greeting_preview() {
  printf '%s\n' '{"message":"请刷新 Web88 页面，在浏览器中试听。"}'
}

case "${1:-}" in
  --greeting-install)
    [ "$#" -eq 1 ] || exit 2
    xz_binding_identity ||
      { printf '%s\n' '{"message":"无法准备小智配置目录，请检查目录权限和可用空间。"}'; exit 1; }
    load_config
    xz_greeting_setup || exit 1
    exec "$SETTINGS" run "$0" /bin/sh "$0" --greeting-bound-update;;
  --greeting-bound-update)
    [ "$#" -eq 1 ] || exit 2
    xz_greeting_after_binding
    exit $?;;
esac
