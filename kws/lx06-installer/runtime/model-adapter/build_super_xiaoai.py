#!/usr/bin/env python3
"""Build & unit-test super-xiaoai-helper.arm and assemble super_xiaoai_account.sh."""
import base64
import gzip
import hashlib
import json
import os
import subprocess
import tempfile
from pathlib import Path

ROOT = Path(__file__).resolve().parent
INSTALLER = ROOT.parent.parent
SYSROOT_LIB = INSTALLER / "sysroot/oem-glibc-2.25/lib"
OUT_DIR = INSTALLER / "build/rc107-accounts"
OUT_SCRIPT = OUT_DIR / "super_xiaoai_account.sh"

MODELS = [
    "xiaomi/mimo-v2.6-flash",
    "xiaomi/mimo-v2.6-pro",
    "xiaomi/mimo-v2.6-pro-ultraspeed",
    "xiaomi/mimo",
    "xiaomi/mimo-pro",
    "xiaomi/mimo-v2.5",
    "xiaomi/mimo-v2.5-pro",
    "deepseek/deepseek-v4-flash",
    "deepseek/deepseek-v4-pro",
    "xiaomi/kimi-k2.5",
    "xiaomi/MiniMax-M2.5",
    "xiaomi/glm-5",
]

DEFAULT_MCP_SCRIPTS = json.dumps([
    {"id": "row_1", "fields": {"script": "weather_mcp.sh"}},
    {"id": "row_2", "fields": {"script": "news_mcp.sh"}},
    {"id": "row_3", "fields": {"script": "mijia_mcp.sh"}},
    {"id": "row_4", "fields": {"script": "online_music_mcp.sh"}},
    {"id": "row_5", "fields": {"script": "kids_story_mcp.sh"}},
], ensure_ascii=False, separators=(",", ":"))


def host_test_helper(helper_c: Path):
    print("=== 1. Host ASAN/UBSAN unit tests for super-xiaoai-helper.c ===", flush=True)
    with tempfile.TemporaryDirectory(prefix="lx06-sx-test-") as td:
        td_path = Path(td)
        bin_path = td_path / "sx-helper"
        subprocess.run([
            "gcc", "-O2", "-Wall", "-Wextra", "-fsanitize=address,undefined",
            "-I", str(INSTALLER / "runtime/doubao/src"),
            str(helper_c),
            str(INSTALLER / "runtime/doubao/src/json.c"),
            "-o", str(bin_path),
        ], check=True)

        def run(args, stdin_text="", expect_rc=0, env_extra=None):
            env = os.environ.copy()
            if env_extra:
                env.update(env_extra)
            r = subprocess.run([str(bin_path), *args], input=stdin_text, text=True, capture_output=True, env=env)
            assert r.returncode == expect_rc, f"{args} rc={r.returncode} != {expect_rc} stderr={r.stderr}"
            return r.stdout

        # MD5 uppercase
        assert run(["--md5-upper"], "abc").strip() == hashlib.md5(b"abc").hexdigest().upper()
        assert run(["--md5-upper"], "P@ssw0rd!中文").strip() == hashlib.md5("P@ssw0rd!中文".encode()).hexdigest().upper()

        # SHA1 base64
        sample = b"nonce=9123456789012345678&ssecKey=="
        expect_b64 = base64.b64encode(hashlib.sha1(sample).digest()).decode("ascii")
        assert run(["--sha1-b64"], sample.decode()).strip() == expect_b64

        # URL encode
        assert run(["--urlencode"], "a+b/c=1&2").strip() == "a%2Bb%2Fc%3D1%262"

        # Strip Xiaomi prefix + raw 64-bit int
        raw_resp = '&&&START&&&{"code":0,"nonce":9123456789012345678,"ssecurity":"abc==","location":"https://api.miclaw.xiaomi.net/sts"}'
        assert run(["--strip-json"], raw_resp).startswith('{"code":0')
        assert run(["--raw-int", "nonce"], raw_resp).strip() == "9123456789012345678"
        assert run(["--raw-int", "code"], raw_resp).strip() == "0"

        # 2FA options
        assert run(["--first-2fa-option"], '&&&START&&&{"options":[8,4]}').strip() == "4"
        assert run(["--first-2fa-option"], '&&&START&&&{"options":[8]}').strip() == "8"
        assert run(["--first-2fa-option"], '&&&START&&&{"twoFactorAuth":true,"options":[4]}', expect_rc=2).strip() == "HARDWARE_2FA"

        # Cookie & Location extraction
        hdrs = (
            "HTTP/1.1 302 Found\r\n"
            "Set-Cookie: serviceToken=EXPIRED; Path=/\r\n"
            "Set-Cookie: serviceToken=tok_real_123+==; Path=/; HttpOnly\r\n"
            "Location: https://api.miclaw.xiaomi.net/next?a=1\r\n\r\n"
        )
        assert run(["--extract-cookie", "serviceToken"], hdrs).strip() == "tok_real_123+=="
        assert run(["--extract-location"], hdrs).strip() == "https://api.miclaw.xiaomi.net/next?a=1"

        # MCP discovery & tools JSON generation (all 5 standalone scripts)
        apps = td_path / "apps"
        apps.mkdir()
        (apps / "weather_mcp.sh").write_text("#!/bin/sh\n# LX06-MCP-TOOL: self.weather.query\n# LX06-MCP-DESCRIPTION: 查询天气\n", encoding="utf-8")
        (apps / "news_mcp.sh").write_text("#!/bin/sh\n# LX06-MCP-TOOL: self.news.search\n# LX06-MCP-DESCRIPTION: 新闻与搜索\n", encoding="utf-8")
        (apps / "mijia_mcp.sh").write_text("#!/bin/sh\n# LX06-HOME-MCP: 1\n", encoding="utf-8")
        (apps / "online_music_mcp.sh").write_text("#!/bin/sh\n# LX06-MUSIC-MCP: 1\n", encoding="utf-8")
        (apps / "kids_story_mcp.sh").write_text(
            "#!/bin/sh\n# LX06-MCP-TOOL: self.story.playback\n# LX06-MCP-DESCRIPTION: 播放儿童故事\n",
            encoding="utf-8",
        )
        tools_raw = run(["--build-tools-json"], DEFAULT_MCP_SCRIPTS, env_extra={"SX_APPS_DIR": str(apps)})
        tools = json.loads(tools_raw)
        tnames = [t["function"]["name"] for t in tools]
        assert tnames == [
            "self_weather_query", "self_news_search",
            "mijia_home_control", "speaker_volume",
            "online_music", "self_story_playback",
        ], tnames

        # Resolve MCP tools
        assert run(["--resolve-mcp-tool", "self_weather_query"], DEFAULT_MCP_SCRIPTS, env_extra={"SX_APPS_DIR": str(apps)}).strip() == f"generic\t{apps}/weather_mcp.sh"
        assert run(["--resolve-mcp-tool", "self_news_search"], DEFAULT_MCP_SCRIPTS, env_extra={"SX_APPS_DIR": str(apps)}).strip() == f"generic\t{apps}/news_mcp.sh"
        assert run(["--resolve-mcp-tool", "mijia_home_control"], DEFAULT_MCP_SCRIPTS, env_extra={"SX_APPS_DIR": str(apps)}).strip() == f"home\t{apps}/mijia_mcp.sh"
        assert run(["--resolve-mcp-tool", "speaker_volume"], DEFAULT_MCP_SCRIPTS, env_extra={"SX_APPS_DIR": str(apps)}).strip() == f"volume\t{apps}/mijia_mcp.sh"
        assert run(["--resolve-mcp-tool", "online_music"], DEFAULT_MCP_SCRIPTS, env_extra={"SX_APPS_DIR": str(apps)}).strip() == f"music\t{apps}/online_music_mcp.sh"
        assert run(["--resolve-mcp-tool", "self_story_playback"], DEFAULT_MCP_SCRIPTS, env_extra={"SX_APPS_DIR": str(apps)}).strip() == f"generic\t{apps}/kids_story_mcp.sh"

        # Build OpenAI chat body with tools
        tools_file = td_path / "tools.json"
        tools_file.write_text(tools_raw, encoding="utf-8")
        req = json.dumps({"input": [{"role": "user", "content": "北京今天天气怎么样"}]}, ensure_ascii=False)
        body = json.loads(run(["--build-chat", "xiaomi/mimo-v2.6-flash", "--tools-file", str(tools_file)], req))
        assert body["model"] == "xiaomi/mimo-v2.6-flash" and body["stream"] is True
        assert body["messages"][0]["role"] == "system" and "当前时间" in body["messages"][0]["content"]
        assert body["messages"][1] == {"role": "user", "content": "北京今天天气怎么样"}
        assert len(body["tools"]) == 6 and body["tool_choice"] == "auto"

        # SSE streaming normal text
        sse = (
            'data: {"choices":[{"delta":{"reasoning_content":"先思考一下"},"finish_reason":null}]}\n\n'
            'data: {"choices":[{"delta":{"content":"你好，"},"finish_reason":null}]}\n\n'
            'data: {"choices":[{"delta":{"content":"我是超级小爱。"},"finish_reason":"stop"}]}\n\n'
            'data: [DONE]\n\n'
        )
        stream_out = [json.loads(l) for l in run(["--stream"], sse).splitlines() if l.strip()]
        assert stream_out == [{"delta": "你好，"}, {"delta": "我是超级小爱。"}], stream_out

        prev_out = json.loads(run(["--preview"], sse))
        assert prev_out == {"message": "你好，我是超级小爱。"}, prev_out

        # SSE streaming tool_calls (chunked arguments, exit code 3)
        tc_file = td_path / "tcalls.json"
        sse_tc = (
            'data: {"choices":[{"delta":{"tool_calls":[{"index":0,"id":"call_abc123","type":"function","function":{"name":"get_weather","arguments":""}}]},"finish_reason":null}]}\n\n'
            'data: {"choices":[{"delta":{"tool_calls":[{"index":0,"id":null,"type":"function","function":{"name":null,"arguments":"{\\"city\\":"}}]},"finish_reason":null}]}\n\n'
            'data: {"choices":[{"delta":{"tool_calls":[{"index":0,"id":null,"type":"function","function":{"name":null,"arguments":"\\"北京\\"}"}}]},"finish_reason":null}]}\n\n'
            'data: {"choices":[{"delta":{},"finish_reason":"tool_calls"}]}\n\n'
            'data: [DONE]\n\n'
        )
        run(["--stream", "--tool-out", str(tc_file)], sse_tc, expect_rc=3)
        assert run(["--tool-call-count", str(tc_file)]).strip() == "1"
        assert run(["--tool-call-get", str(tc_file), "0", "id"]) == "call_abc123"
        assert run(["--tool-call-get", str(tc_file), "0", "name"]) == "get_weather"
        assert run(["--tool-call-get", str(tc_file), "0", "arg:city"]) == "北京"

        # Append tool turn and rebuild Round 2 chat body
        res_dir = td_path / "res"
        res_dir.mkdir()
        (res_dir / "0.txt").write_text("北京今日晴，气温 5℃。", encoding="utf-8")
        hist_file = td_path / "hist.jsonl"
        run(["--append-tool-turn", str(hist_file), str(tc_file), str(res_dir)])
        body2 = json.loads(run(["--build-chat", "xiaomi/mimo-v2.6-flash", "--tool-history", str(hist_file)], req))
        assert len(body2["messages"]) == 4
        assert body2["messages"][2]["role"] == "assistant"
        assert body2["messages"][2]["tool_calls"][0]["function"]["name"] == "get_weather"
        assert body2["messages"][3] == {"role": "tool", "tool_call_id": "call_abc123", "content": "北京今日晴，气温 5℃。"}

        # Parse MCP reply
        parsed = run(["--parse-mcp-reply"], '{"code":0,"status":"confirmed","message":"已打开客厅灯。","end_dialog":1}').strip()
        assert parsed == "0\t1\t已打开客厅灯。", parsed

        # Quota summary
        q = '{"code":0,"data":{"creditAmount":10000,"usedAmount":250,"level":10000,"abnormal":0}}'
        qsum = run(["--quota-summary"], q).strip()
        assert "250 / 10000" in qsum and "9750" in qsum, qsum
        print("  HOST_TESTS_PASSED", flush=True)


def build_arm_helper(helper_c: Path, out_arm: Path):
    print("=== 2. Cross-compile super-xiaoai-helper.arm (glibc 2.25) ===", flush=True)
    subprocess.run([
        "arm-linux-gnueabihf-gcc", "-O2", "-Wall", "-Wextra", "-Wno-format-truncation",
        "-U_TIME_BITS", "-D_TIME_BITS=32",
        "-U_FILE_OFFSET_BITS", "-D_FILE_OFFSET_BITS=32",
        "-fno-asynchronous-unwind-tables", "-fno-unwind-tables",
        "-nodefaultlibs", f"-L{SYSROOT_LIB}", f"-Wl,-rpath-link,{SYSROOT_LIB}", "-Wl,--as-needed",
        "-Wl,--unresolved-symbols=ignore-in-shared-libs",
        "-I", str(INSTALLER / "runtime/doubao/src"),
        str(helper_c),
        str(INSTALLER / "runtime/doubao/src/json.c"),
        str(INSTALLER / "hooks/robust/shim225.c"),
        str(INSTALLER / "hooks/robust/stat225_shim.c"),
        "-o", str(out_arm),
        "-l:libc.so.6", "-l:libgcc_s.so.1", "-lgcc",
    ], check=True)
    subprocess.run(["arm-linux-gnueabihf-strip", "-s", str(out_arm)], check=True)
    dyn = subprocess.run(["arm-linux-gnueabihf-readelf", "--dyn-syms", "-W", str(out_arm)],
                         capture_output=True, text=True, check=True).stdout
    bad_glibc = [l for l in dyn.splitlines() if "@GLIBC_2." in l and any(f"@GLIBC_2.{x}" in l for x in range(26, 45))]
    assert not bad_glibc, f"GLIBC > 2.25: {bad_glibc[:5]}"
    bad_t64 = [l for l in dyn.splitlines() if "time64" in l or "__stat64_time64" in l]
    assert not bad_t64, f"time64 symbols: {bad_t64[:5]}"
    print(f"  super-xiaoai-helper.arm ABI OK: {out_arm.stat().st_size:,} B", flush=True)


def assemble_script(helper_arm: Path):
    print("=== 3. Assemble build/rc107-accounts/super_xiaoai_account.sh ===", flush=True)
    OUT_DIR.mkdir(parents=True, exist_ok=True)
    raw_bin = helper_arm.read_bytes()
    bin_sha = hashlib.sha256(raw_bin).hexdigest()
    gz_bytes = gzip.compress(raw_bin, compresslevel=9, mtime=0)
    helper_sha = hashlib.sha256(gz_bytes).hexdigest()[:16]
    oct_lines = []
    for i in range(0, len(gz_bytes), 128):
        chunk = "".join(f"\\{b:03o}" for b in gz_bytes[i:i + 128])
        oct_lines.append(f"  printf '{chunk}'\n")
    payload_block = "sx_emit_helper_gz() {\n" + "".join(oct_lines) + "}\n"

    schema = {
        "version": 1,
        "title": "超级小爱 · 账户与语音",
        "description": "登录小米账号即可使用超级小爱连续对话，支持实时天气、新闻、联网搜索及米家、音乐、故事等 MCP 扩展。",
        "load": "load",
        "fields": [
            {"name": "account", "label": "小米账号（手机号 / 邮箱 / 小米 ID）", "type": "text", "maxBytes": 254},
            {"name": "password", "label": "小米账号密码", "type": "password", "maxBytes": 256},
            {"name": "verify_code", "label": "短信 / 邮箱验证码（触发二次验证后填入）", "type": "password", "maxBytes": 16},
            {"name": "official_wake", "label": "小爱通道词（留空关闭）", "type": "text", "format": "aliases", "default": "超级小爱"},
            {"name": "MODEL_ID", "env": "MODEL_ID", "label": "对话模型", "type": "select", "default": "xiaomi/mimo-v2.6-flash", "maxBytes": 128, "options": MODELS},
            {"name": "SX_MCP_SCRIPTS", "env": "SX_MCP_SCRIPTS", "label": "MCP 扩展", "type": "textarea", "default": DEFAULT_MCP_SCRIPTS, "maxBytes": 2048},
            {"name": "SX_MCP_CATALOG", "label": "可用的 MCP 脚本", "type": "select", "default": "weather_mcp.sh", "options": ["weather_mcp.sh", "news_mcp.sh", "mijia_mcp.sh", "online_music_mcp.sh", "kids_story_mcp.sh"], "dynamic": True, "maxBytes": 64},
            {"name": "MODEL_INTERRUPT", "env": "MODEL_INTERRUPT", "label": "打断词", "type": "text", "default": "等一下,等等,停一下,你说的不对,你说得不对", "maxBytes": 450, "format": "words"},
            {"name": "MODEL_GOODBYE", "env": "MODEL_GOODBYE", "label": "结束词", "type": "text", "default": "结束对话,闭嘴,退下,拜拜了哦", "maxBytes": 450, "format": "words"},
            {"name": "MODEL_GREETING", "env": "MODEL_GREETING", "label": "唤醒后问候语", "type": "text", "default": "我是超级小爱，请说。", "maxBytes": 240},
            {"name": "MODEL_IDLE_SECONDS", "env": "MODEL_IDLE_SECONDS", "label": "无交互退出时间（秒）", "type": "number", "default": "120", "maxBytes": 450, "format": "integer", "min": 1, "max": 3600},
            {"name": "MODEL_MAX_SECONDS", "env": "MODEL_MAX_SECONDS", "label": "最长会话时间（秒）", "type": "number", "default": "900", "maxBytes": 450, "format": "integer", "min": 1, "max": 86400},
            {"name": "MODEL_TTS_YIELD", "env": "MODEL_TTS_YIELD", "label": "语音响应优化", "type": "select", "default": "0", "maxBytes": 450, "options": ["0", "1"], "widget": "switch", "group": "高级设置"},
            {"name": "MODEL_TRACE_ASR", "env": "MODEL_TRACE_ASR", "label": "识别调试日志（含说话内容）", "type": "select", "default": "0", "maxBytes": 450, "options": ["0", "1"], "widget": "switch", "group": "高级设置"},
            {"name": "question", "label": "文字测试（支持测试天气/新闻/MCP）", "type": "textarea", "default": "今天有什么热点新闻？", "maxBytes": 1800, "group": "文字测试"},
            {"name": "request", "label": "request", "type": "textarea", "maxBytes": 8192},
            {"name": "prompt", "label": "prompt", "type": "textarea", "maxBytes": 2048},
            {"name": "response", "label": "response", "type": "textarea", "maxBytes": 8192},
            {"name": "invocation", "label": "invocation", "type": "textarea", "maxBytes": 64},
            {"name": "status", "label": "status", "type": "textarea", "maxBytes": 64},
        ],
        "actions": [
            {"id": "login", "label": "密码登录", "fields": ["account", "password"]},
            {"id": "verify_login", "label": "验证码登录", "fields": ["verify_code"]},
            {"id": "resend_code", "label": "重发验证码", "fields": []},
            {"id": "save", "label": "保存对话设置", "fields": [
                "official_wake", "MODEL_ID", "SX_MCP_SCRIPTS",
                "MODEL_INTERRUPT", "MODEL_GOODBYE", "MODEL_GREETING",
                "MODEL_IDLE_SECONDS", "MODEL_MAX_SECONDS", "MODEL_TTS_YIELD", "MODEL_TRACE_ASR",
            ]},
            {"id": "status", "label": "检查登录与额度", "fields": ["invocation"]},
            {"id": "test", "label": "文字测试", "fields": ["MODEL_ID", "question"]},
            {"id": "logout", "label": "退出本地账户", "fields": []},
            {"id": "load", "label": "读取状态", "fields": []},
            {"id": "extract", "label": "extract", "fields": ["request", "prompt", "invocation"]},
            {"id": "understand", "label": "understand", "fields": ["request", "prompt", "invocation"]},
        ],
        "conditions": [
            {"id": "yield-off", "source": "settings.MODEL_TTS_YIELD", "equals": "0"},
            {"id": "yield-on", "source": "settings.MODEL_TTS_YIELD", "equals": "1"},
        ],
        "visibility": [
            {"target": "fields.SX_MCP_CATALOG", "conditions": ["yield-off", "yield-on"]},
        ],
        "row_types": [
            {"id": "local_mcp", "fields": [
                {"name": "script", "label": "MCP 扩展模块", "type": "text", "required": True, "maxBytes": 64, "options_source": "SX_MCP_CATALOG"},
            ]},
        ],
        "repeat_inputs": [
            {"id": "SX_MCP_SCRIPTS", "row_type": "local_mcp", "minRows": 0, "maxRows": 8, "display_field": "script"},
        ],
        "flow": {
            "initial": "login",
            "steps": [
                {
                    "id": "login",
                    "title": "登录小米账号",
                    "fields": ["account", "password", "verify_code"],
                    "actions": ["login", "verify_login", "resend_code"],
                    "description": "输入小米账号与密码点击密码登录；如触发二次验证将自动发码，填入验证码后点验证码登录。",
                },
                {
                    "id": "configure",
                    "title": "超级小爱 · 对话与 MCP 设置",
                    "fields": [
                        "official_wake", "MODEL_ID",
                        "SX_MCP_SCRIPTS", "SX_MCP_CATALOG",
                        "MODEL_INTERRUPT", "MODEL_GOODBYE", "MODEL_GREETING",
                        "MODEL_IDLE_SECONDS", "MODEL_MAX_SECONDS", "MODEL_TTS_YIELD", "MODEL_TRACE_ASR",
                        "question",
                    ],
                    "actions": ["save", "status", "test", "logout"],
                    "description": "点击「保存对话设置」生效。MCP 扩展已默认关联天气、新闻、米家、音乐与故事脚本，可像小智一样自由增删。",
                },
            ],
        },
        "structured": {
            "version": 1,
            "request_field": "request",
            "prompt_field": "prompt",
            "response_field": "response",
            "invocation_field": "invocation",
            "status_action": "status",
            "status_field": "status",
            "logged_in_value": "logged_in",
            "actions": ["extract", "understand"],
        },
    }

    schema_line = json.dumps(schema, ensure_ascii=False, separators=(",", ":"))
    assert len(schema_line.encode("utf-8")) < 7500, f"Schema too large: {len(schema_line.encode())}"

    common = (ROOT / "account-common.sh").read_text(encoding="utf-8")
    provider = (ROOT / "super-xiaoai-login.sh").read_text(encoding="utf-8")
    structured = (ROOT / "account-structured.sh").read_text(encoding="utf-8")
    voice = (ROOT / "account-voice.sh").read_text(encoding="utf-8")

    header = f"""#!/bin/sh
# LX06-LOG-NAME: 超级小爱
# LX06-SCRIPT-VERSION: V20261209-rc107
# LX06-RUN: root
# LX06-AUDIO-MODE: account-text
# LX06-RESIDENT: on
# LX06-LOCALWAKEUP: on
# LX06-LOCAL-ADMISSION: epoch-v1
# LX06-OFFICIALWAKEUP: on
# LX06-SESSION-MANAGED: on
# LX06-SETTINGS: official_wake
# 小爱通道唤醒词=超级小爱
# LX06-EXTENSION-BEGIN
# {schema_line}
# LX06-EXTENSION-END
SETTINGS=/usr/lib/lx06/script-settings
SX_HELPER_SHA='{helper_sha}'
SX_HELPER_BIN_SHA='{bin_sha}'
export MODEL_ID="${{MODEL_ID-xiaomi/mimo-v2.6-flash}}"
export MODEL_BARGE_ANY="0"
if [ "${{SX_MCP_SCRIPTS+x}}" != x ]; then
  export SX_MCP_SCRIPTS='{DEFAULT_MCP_SCRIPTS}'
fi
export MODEL_INTERRUPT="${{MODEL_INTERRUPT-等一下,等等,停一下,你说的不对,你说得不对}}"
export MODEL_GOODBYE="${{MODEL_GOODBYE-结束对话,闭嘴,退下,拜拜了哦}}"
export MODEL_GREETING="${{MODEL_GREETING-我是超级小爱，请说。}}"
export MODEL_IDLE_SECONDS="${{MODEL_IDLE_SECONDS-120}}"
export MODEL_MAX_SECONDS="${{MODEL_MAX_SECONDS-900}}"
export MODEL_TTS_YIELD="${{MODEL_TTS_YIELD-0}}"
export MODEL_TRACE_ASR="${{MODEL_TRACE_ASR-0}}"
XA=/usr/lib/lx06/xiaoai
VOICE=/usr/bin/lx06-model-voice
AUDIO=/usr/bin/lx06-model-audio
HTTP=/usr/bin/lx06-model-http
if [ "${{1:-}}" = --configured ]; then shift; else
  if [ "${{1:-}}" = --session-worker ]; then exec "$SETTINGS" run "$0" sh "$0" --configured "$@"; fi
  if [ "${{1:-}}" = --web-action ]; then case "${{2:-}}" in extract|understand|test) exec "$SETTINGS" run "$0" sh "$0" --configured "$@";; esac; fi
fi
"""

    full = header + common + "\n" + payload_block + "\n" + provider + "\n" + structured + "\n" + voice + "\n"
    assert "\r" not in full, "CR found in generated script"
    OUT_SCRIPT.write_text(full, encoding="utf-8", newline="\n")
    OUT_SCRIPT.chmod(0o755)
    subprocess.run(["sh", "-n", str(OUT_SCRIPT)], check=True)
    print(f"  Generated {OUT_SCRIPT}: {OUT_SCRIPT.stat().st_size:,} B (gz_helper={len(gz_bytes):,} B, schema={len(schema_line.encode())} B)", flush=True)


def main():
    helper_c = ROOT / "super-xiaoai-helper.c"
    helper_arm = ROOT / "build/armhf/super-xiaoai-helper"
    helper_arm.parent.mkdir(parents=True, exist_ok=True)
    host_test_helper(helper_c)
    build_arm_helper(helper_c, helper_arm)
    assemble_script(helper_arm)
    print("SUPER_XIAOAI_BUILD_OK", flush=True)


if __name__ == "__main__":
    main()
