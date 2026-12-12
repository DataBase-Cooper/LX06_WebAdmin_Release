#!/usr/bin/env python3
"""Inject unified 5-MCP support (schema + runtime dispatcher) into
deepseek_account.sh, grok_account.sh, and chatgpt_account.sh in build/rc107-accounts/.

Idempotent: safe to re-run whenever account-mcp.sh changes.
"""
import json
import re
import subprocess
from pathlib import Path

ROOT = Path(__file__).resolve().parent
INSTALLER = ROOT.parent.parent
ACCOUNTS_DIR = INSTALLER / "build/rc107-accounts"
MCP_SH = (ROOT / "account-mcp.sh").read_text(encoding="utf-8")

MCP_DEFAULT_ROWS = [
    {"id": "mcp_1", "fields": {"script": "time_mcp.sh"}},
    {"id": "mcp_2", "fields": {"script": "weather_mcp.sh"}},
    {"id": "mcp_3", "fields": {"script": "news_mcp.sh"}},
    {"id": "mcp_4", "fields": {"script": "mijia_mcp.sh"}},
    {"id": "mcp_5", "fields": {"script": "online_music_mcp.sh"}},
    {"id": "mcp_6", "fields": {"script": "kids_story_mcp.sh"}},
]
MCP_DEFAULT_JSON = json.dumps(MCP_DEFAULT_ROWS, ensure_ascii=False, separators=(",", ":"))
MCP_SEED_OPTS = [
    "time_mcp.sh", "weather_mcp.sh", "news_mcp.sh", "mijia_mcp.sh",
    "online_music_mcp.sh", "kids_story_mcp.sh",
]

MCP_BEGIN = "# LX06-ACCOUNT-MCP-BEGIN"
MCP_END = "# LX06-ACCOUNT-MCP-END"


def patch_schema(schema: dict) -> dict:
    # Remove any prior MCP fields/registries for idempotency
    schema["fields"] = [
        f for f in schema["fields"]
        if f.get("name") not in ("MODEL_MCP_SCRIPTS", "MODEL_MCP_CATALOG")
    ]
    # Insert MODEL_MCP_SCRIPTS + hidden MODEL_MCP_CATALOG before 'request' (structured) or at end
    insert_at = len(schema["fields"])
    for idx, f in enumerate(schema["fields"]):
        if f.get("name") == "request":
            insert_at = idx
            break
    schema["fields"][insert_at:insert_at] = [
        {
            "name": "MODEL_MCP_SCRIPTS",
            "env": "MODEL_MCP_SCRIPTS",
            "label": "MCP 扩展",
            "type": "textarea",
            "default": MCP_DEFAULT_JSON,
        },
        {
            "name": "MODEL_MCP_CATALOG",
            "label": "MCP 脚本目录",
            "type": "select",
            "dynamic": True,
            "options": MCP_SEED_OPTS,
        },
    ]

    # Add MODEL_MCP_SCRIPTS to save action
    for act in schema.get("actions", []):
        if act.get("id") == "save":
            fields = [x for x in act["fields"] if x != "MODEL_MCP_SCRIPTS"]
            fields.append("MODEL_MCP_SCRIPTS")
            act["fields"] = fields

    # Add MODEL_MCP_SCRIPTS & MODEL_MCP_CATALOG to configure step in flow
    for step in schema.get("flow", {}).get("steps", []):
        if step.get("id") == "configure":
            sfields = [x for x in step["fields"] if x not in ("MODEL_MCP_SCRIPTS", "MODEL_MCP_CATALOG")]
            # Put MCP 扩展 right before 'question' (or at end)
            q_idx = sfields.index("question") if "question" in sfields else len(sfields)
            sfields[q_idx:q_idx] = ["MODEL_MCP_SCRIPTS", "MODEL_MCP_CATALOG"]
            step["fields"] = sfields

    # Registries (same verified pattern as super_xiaoai_account.sh & doubao_watch.sh)
    schema["row_types"] = [{
        "id": "mcp_script",
        "fields": [{
            "name": "script",
            "label": "MCP 脚本",
            "type": "text",
            "options_source": "MODEL_MCP_CATALOG",
            "maxBytes": 64,
            "required": True,
        }],
    }]
    schema["repeat_inputs"] = [{
        "id": "MODEL_MCP_SCRIPTS",
        "row_type": "mcp_script",
        "display_field": "script",
        "minRows": 0,
        "maxRows": 8,
        "default": MCP_DEFAULT_ROWS,
    }]
    schema["conditions"] = [
        {"id": "mcp-cat-a", "source": "settings.MODEL_TTS_YIELD", "equals": "0"},
        {"id": "mcp-cat-b", "source": "settings.MODEL_TTS_YIELD", "equals": "1"},
    ]
    schema["visibility"] = [
        {"target": "fields.MODEL_MCP_CATALOG", "conditions": ["mcp-cat-a", "mcp-cat-b"]},
    ]
    return schema


def patch_script(path: Path):
    text = path.read_text(encoding="utf-8")

    # 1. Patch LX06-EXTENSION JSON block
    m = re.search(r"(# LX06-EXTENSION-BEGIN\n# )(\{[^\n]+\})(\n# LX06-EXTENSION-END)", text)
    assert m, f"Missing extension schema in {path.name}"
    schema = json.loads(m.group(2))
    schema = patch_schema(schema)
    new_json = json.dumps(schema, ensure_ascii=False, separators=(",", ":"))
    assert len(new_json.encode("utf-8")) < 8192, f"Schema too large for {path.name}: {len(new_json.encode())}"
    text = text[:m.start(2)] + new_json + text[m.end(2):]

    # 2. Strip any prior injected account-mcp block
    text = re.sub(
        rf"\n?{re.escape(MCP_BEGIN)}.*?{re.escape(MCP_END)}\n?",
        "\n",
        text,
        flags=re.S,
    )

    # 3. Inject account-mcp.sh right after "# LX06-EXTENSION-END\n" + env exports (before first function / XA= line)
    block = f"\n{MCP_BEGIN}\n{MCP_SH.rstrip()}\n{MCP_END}\n"
    anchor = "XA=/usr/lib/lx06/xiaoai\n"
    assert anchor in text, f"Missing '{anchor.strip()}' in {path.name}"
    text = text.replace(anchor, anchor + block, 1)

    # 4. Emit MODEL_MCP_CATALOG options in ui_settings() so Web88 repeat_inputs dropdown populates dynamically
    old_ui = '    ui_json=$("$SETTINGS" show "$0") || { printf \'%s\\n\' "$ui_json"; return 1; }\n'
    new_ui = (
        '    ui_json=$("$SETTINGS" show "$0") || { printf \'%s\\n\' "$ui_json"; return 1; }\n'
        '    account_mcp_catalog_json\n'
    )
    if '    account_mcp_catalog_json\n' not in text:
        assert old_ui in text, f"Missing ui_settings anchor in {path.name}"
        text = text.replace(old_ui, new_ui, 1)

    # 5. Wire account_mcp_try_handle at the top of model_request()
    if path.name == "deepseek_account.sh":
        old_mr = "model_request() { DS_VOICE_REQUEST=1;prepare;ds_infer; }"
        new_mr = "model_request() { DS_VOICE_REQUEST=1;prepare;if account_mcp_try_handle; then return 0; fi;ds_infer; }"
        if new_mr not in text:
            assert old_mr in text, f"Missing deepseek model_request anchor in {path.name}"
            text = text.replace(old_mr, new_mr, 1)
    else:
        old_mr = "model_request() {\n    # C supplies a bounded conversation array, never shell code. Platform\n    # response mapping and protocol fields remain replaceable in this script.\n    prepare\n"
        new_mr = (
            "model_request() {\n"
            "    # C supplies a bounded conversation array, never shell code. Platform\n"
            "    # response mapping and protocol fields remain replaceable in this script.\n"
            "    prepare\n"
            "    if account_mcp_try_handle; then return 0; fi\n"
        )
        if "if account_mcp_try_handle; then return 0; fi" not in text:
            assert old_mr in text, f"Missing model_request anchor in {path.name}"
            text = text.replace(old_mr, new_mr, 1)

    path.write_text(text, encoding="utf-8", newline="\n")
    path.chmod(0o755)
    subprocess.run(["sh", "-n", str(path)], check=True)
    print(f"  Patched {path.name}: {path.stat().st_size:,} B (schema={len(new_json.encode())} B)", flush=True)


def main():
    for name in ("deepseek_account.sh", "grok_account.sh", "chatgpt_account.sh"):
        patch_script(ACCOUNTS_DIR / name)
    print("ACCOUNT_MCPS_APPLIED_OK", flush=True)


if __name__ == "__main__":
    main()
