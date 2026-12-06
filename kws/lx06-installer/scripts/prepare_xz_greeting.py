"""Compose a local Xiaozhi upload from the current release and the tested ARM client."""
import argparse
import json
from pathlib import Path
from shlex import quote

from replace_script_payload import replace_payload

HERE = Path(__file__).resolve().parent
FIELD = "XZ_WAKE_GREETINGS"
REFRESH = "xz-greeting-refresh"
PREVIEW = "xz-greeting-preview"
LEGACY_MUSIC_FIELD = "XZ_ONLINE_MUSIC"
DEFAULT_GREETING_TEXT = ("你好啊，我在呢！", "你叫我啊，想我啦？", "来了，我来了")
DEFAULT_GREETINGS = json.dumps([
    {"id": f"row_{index}", "fields": {"text": text}}
    for index, text in enumerate(DEFAULT_GREETING_TEXT, 1)
], ensure_ascii=False, separators=(",", ":"))


def retain_legacy_music_setting(schema):
    # MCP script rows replaced the old music switch. Keep its saved value for
    # rollback, without a default, UI control, save input or environment mapping.
    if not any(field["name"] == LEGACY_MUSIC_FIELD for field in schema["fields"]):
        schema["fields"].append(dict(name=LEGACY_MUSIC_FIELD, label="旧版在线音乐",
                                     type="select", options=["0", "1"]))
    return schema


def declaration(schema, greetings=DEFAULT_GREETINGS):
    retain_legacy_music_setting(schema)
    for field in schema["fields"]:
        if field["name"] == FIELD:
            field["default"] = greetings
            return schema
    index=next(i for i,f in enumerate(schema["fields"]) if f["name"]=="XZ_MCP_SCRIPTS")
    schema["fields"].insert(index+1,dict(
        name=FIELD,env=FIELD,label="唤醒后问候语", type="textarea",default=greetings,maxBytes=1600))
    schema["row_types"].append(dict(id="xz_greeting",fields=[
        dict(name="text",label="问候语",type="text",required=True,maxBytes=120)]))
    schema["repeat_inputs"].append(dict(id=FIELD,row_type="xz_greeting",minRows=0,maxRows=5,display_field="text"))
    next(action for action in schema["actions"] if action["id"]=="save")["fields"].append(FIELD)
    schema["actions"].extend([
        dict(id=REFRESH,label="重新生成问候",fields=[]),
        dict(id=PREVIEW,label="试听",fields=[FIELD]),
    ])
    schema["description"]+=(" 问候留空时由小智自然应答。保存问候或修改服务器音色后，点击「重新生成问候」。"
                            " 问候使用小智返回的音频，措辞可能变化，可逐条试听。")
    settings=next(step for step in schema["flow"]["steps"] if step["id"]=="configure")
    fields=settings["fields"]
    fields.insert(fields.index("XZ_MCP_SCRIPTS")+1,FIELD)
    settings["actions"].extend([REFRESH,PREVIEW])
    return schema


def replace_one(text, old, new):
    if text.count(old)!=1:
        raise ValueError(f"expected one script anchor {old[:72]}")
    return text.replace(old,new,1)


def update_declaration(text, configure=declaration):
    start=text.index("# LX06-EXTENSION-BEGIN\n")+len("# LX06-EXTENSION-BEGIN\n")
    end=text.index("# LX06-EXTENSION-END\n",start)
    config=json.loads("\n".join(line[2:] for line in text[start:end].splitlines()))
    config=configure(config)
    raw=json.dumps(config,ensure_ascii=False,separators=(",",":"))
    if len(raw.encode())+1>8192:
        raise ValueError("Xiaozhi extension declaration exceeds Web88 limit")
    return text[:start]+"# "+raw+"\n"+text[end:]


def export_greeting_default(text, greetings):
    # The runtime settings loader exports saved overrides only. A clean install
    # and an early wake both need the same default as the Web88 declaration.
    start = "# LX06-XZ-GREETING-DEFAULT-BEGIN\n"
    end = "# LX06-XZ-GREETING-DEFAULT-END\n"
    block = (start + 'if [ "${XZ_WAKE_GREETINGS+x}" != x ]; then\n'
             + "  export XZ_WAKE_GREETINGS=" + quote(greetings) + "\nfi\n" + end)
    if start in text:
        before, _, remainder = text.partition(start)
        return before + block + remainder.split(end, 1)[1]
    return replace_one(text, "# LX06-EXTENSION-END\n", "# LX06-EXTENSION-END\n" + block)


def update_install_hooks(text):
    schedule = '\nxz_greeting_schedule || log "未能启动问候音频检查，可重新检查绑定"\npublish_bind_code\nwhile :; do\n'
    if schedule in text:
        return text
    old_identity = text.index('  mkdir -p "$BASE" 2>/dev/null\n', text.index('publish_bind_code() {'))
    identity_end = text.index('  CID=$(tr -d', old_identity)
    text = text[:old_identity] + '''  if ! xz_binding_identity; then
    say "无法准备小智配置目录，请检查目录权限和可用空间"
    return 1
  fi
''' + text[identity_end:]
    text = replace_one(text, '''  [ -z "$(printf '%s' "$response" | jsonfilter -e '@.activation' 2>/dev/null)" ] || exit 1
''', '''  [ -z "$(printf '%s' "$response" | jsonfilter -e '@.activation' 2>/dev/null)" ] || exit 3
''')
    text = replace_one(text, '''        printf '{"step":"configure","message":"小智已绑定。","values":%s}\\n' "$config_values"; binding_result=0; return;;''',
                       '''        xz_greeting_schedule || :
        printf '{"step":"configure","message":"小智已绑定。","values":%s}\\n' "$config_values"; binding_result=0; return;;''')
    text = replace_one(text, '\npublish_bind_code\nwhile :; do\n', schedule)
    text = replace_one(text, '''  mkdir -p "$BASE" 2>/dev/null || { rm -rf "$WORK"; log "INSTALL-RETRY mkdir $BASE"; return 1; }
  cp -f "$WORK/xz_client" "$BIN" || { rm -rf "$WORK"; log "INSTALL-RETRY cp xz_client"; return 1; }
  rm -rf "$WORK"
  chmod 755 "$BASE" "$BIN" 2>/dev/null
''', '''  if ! xz_binding_identity || ! pending=$(mktemp "$BASE/.xz-client.XXXXXX"); then
    rm -rf "$WORK"
    log "INSTALL-RETRY cannot prepare private Xiaozhi directory"
    return 1
  fi
  if ! cp "$WORK/xz_client" "$pending" || ! chmod 755 "$pending" || ! mv -f "$pending" "$BIN"; then
    rm -f "$pending"
    rm -rf "$WORK"
    log "INSTALL-RETRY cannot publish xz_client"
    return 1
  fi
  rm -rf "$WORK"
''')
    return replace_one(text, 'if [ "${1:-}" = --uninstall ]; then\n',
                       'if [ "${1:-}" = --uninstall ]; then\n'
                       '  /usr/bin/lx06-keeper stop xz-greeting-auto >/dev/null 2>&1 || :\n')


def compose(base, client, greetings=DEFAULT_GREETINGS):
    text=update_declaration(replace_payload(base,b"$WORK/xz_client.gz",client).decode("utf-8"),
                            lambda schema: declaration(schema, greetings))
    helper=HERE.joinpath("xz-greeting-actions.sh").read_text("utf-8").rstrip()
    text=replace_one(text,'if [ "${1:-}" = --web-action ]; then',
                     helper+'\n\nif [ "${1:-}" = --web-action ]; then')
    text=replace_one(text,'    save) exec "$SETTINGS" save "$0";;',
                     '    save) xz_greeting_save; exit $?;;\n'
                     '    xz-greeting-refresh) xz_greeting_run --greeting-refresh; exit $?;;\n'
                     '    xz-greeting-preview) xz_greeting_preview; exit $?;;')
    text=replace_one(text,'  # FIFO open rendezvous occurs when the client receives its cloud hello.\n'
                     '  # Do not wait for reader-ready before launching the consumer.',
                     '  # Local greetings open the microphone while token/hello are in flight.')
    text=replace_one(text,'if [ "${1:-}" = --launch-client ]; then',
                     'if [ "${1:-}" = --ota-token ]; then\n'
                     '  [ "$#" -eq 1 ] && [ -n "${XZ_CLIENT_ID_FILE:-}" ] || exit 2\n'
                     '  xz_ota_token\n  exit $?\nfi\n\n'
                     'if [ "${1:-}" = --launch-client ]; then')
    text=replace_one(text,'''  case "${XZ_ACCESS_TOKEN:-}" in
    ''|REPLACE_WITH_*)
      XZ_ACCESS_TOKEN=$(xz_ota_token) || { log '小智连接令牌获取失败，请检查绑定或网络'; exit 5; }
      export XZ_ACCESS_TOKEN
      ;;
  esac''','  export XZ_TOKEN_SCRIPT="${LX06_SCRIPT_PATH:-$0}"\n'
                     '  export XZ_GREETING_RECENT=/tmp/lx06-xz-last-greeting')
    text=replace_one(text,'  rm -rf "$BASE"\n','  rm -rf "$BASE"\n  rm -f /tmp/lx06-xz-last-greeting\n')
    return export_greeting_default(update_install_hooks(text), greetings).encode()


def update_installed_script(base, client, greetings=DEFAULT_GREETINGS):
    text=update_declaration(replace_payload(base,b"$WORK/xz_client.gz",client).decode("utf-8"),
                            lambda schema: declaration(schema, greetings))
    start=text.index("# This fragment is embedded in xz_watch.sh")
    end=text.index('if [ "${1:-}" = --web-action ]; then',start)
    helper=HERE.joinpath("xz-greeting-actions.sh").read_text("utf-8").rstrip()
    text=text[:start]+helper+"\n\n"+text[end:]
    return export_greeting_default(update_install_hooks(text), greetings).encode()


def main():
    parser=argparse.ArgumentParser(description=__doc__)
    for param in ("base","client","output"):
        parser.add_argument(param,type=Path)
    parser.add_argument("--installed-script", action="store_true", help="update an already composed Xiaozhi script")
    parser.add_argument("--greetings-file", type=Path, help="use the supplied JSON rows as the default greetings")
    args=parser.parse_args()
    if args.output.resolve()==args.base.resolve():
        parser.error("choose a separate output path")
    build=update_installed_script if args.installed_script else compose
    greetings=DEFAULT_GREETINGS
    if args.greetings_file:
        rows=json.loads(args.greetings_file.read_text(encoding="utf-8"))
        greetings=json.dumps(rows,ensure_ascii=False,separators=(",",":"))
    result=build(args.base.read_bytes().replace(b"\r\n",b"\n"),args.client.read_bytes(),greetings)
    args.output.parent.mkdir(parents=True,exist_ok=True)
    args.output.write_bytes(result)


if __name__=="__main__":
    main()
