# Build a public catalogue from declarations in installed scripts.
local_mcp_options() (
  printf '%s' '{"options":{"XZ_MCP_CATALOG":['
  count=0
  for path in /data/lx06/apps/*.sh; do
    [ -f "$path" ] && [ ! -L "$path" ] || continue
    name=${path##*/}
    case "$name" in *[!A-Za-z0-9._-]*) continue;; esac
    [ "${#name}" -le 64 ] || continue
    declaration=$(head -c 1024 "$path")
    printf '%s\n' "$declaration" | grep -Eq '^# LX06-(HOME-MCP: 1|MUSIC-MCP: 1|MCP-TOOL: [a-z][a-z0-9_.]{0,45})$' || continue
    [ "$count" -eq 0 ] || printf ','
    printf '{"value":"%s","label":"%s"}' "$name" "$name"
    count=$((count + 1))
    [ "$count" -lt 48 ] || break
  done
  printf '%s\n' ']}}'
)

# Present the previous smart-home selection as a row until the list is saved.
# A saved empty list is an explicit removal.
local_mcp_migrate() {
  _mcp_config=$("$SETTINGS" show "$0") || return 0
  [ "$(printf '%s' "$_mcp_config" | jsonfilter -e '@.values.XZ_HOME_MCP')" = 1 ] || return 0
  _mcp_script=$(printf '%s' "$_mcp_config" | jsonfilter -e '@.values.XZ_HOME_MCP_SCRIPT')
  case "$_mcp_script" in ''|.*|*[!A-Za-z0-9._-]*) return 0;; esac
  case "$_mcp_script" in *.sh) ;; *) return 0;; esac
  [ "${#_mcp_script}" -le 64 ] || return 0
  export XZ_MCP_SCRIPTS="$(printf '[{"id":"legacy_home","fields":{"script":"%s"}}]' "$_mcp_script")"
}
