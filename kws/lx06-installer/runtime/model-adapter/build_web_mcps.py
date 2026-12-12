#!/usr/bin/env python3
"""Build & test standalone weather_mcp.sh and news_mcp.sh (shared across 小智 / 豆包 / 超级小爱)."""
import gzip
import hashlib
import json
import os
import subprocess
import tempfile
from pathlib import Path
from mcp_channel_words import add_channel_fields, channel_headers, channel_shell, official_handler

ROOT = Path(__file__).resolve().parent
INSTALLER = ROOT.parent.parent
SYSROOT_LIB = INSTALLER / "sysroot/oem-glibc-2.25/lib"
OUT_DIR = INSTALLER / "build/rc107-mcp"
VERSION = "V20261209-rc107"

CITIES = [
    "北京", "上海", "广州", "深圳", "杭州", "成都", "重庆", "武汉",
    "南京", "西安", "苏州", "郑州", "长沙", "天津", "青岛", "厦门",
]


def host_test(src: Path):
    print("=== 1. Host ASAN/UBSAN tests for mcp-web-tool.c ===", flush=True)
    with tempfile.TemporaryDirectory(prefix="lx06-webmcp-") as td:
        bin_path = Path(td) / "mcp-web-tool"
        subprocess.run([
            "gcc", "-O2", "-Wall", "-Wextra", "-Werror", "-fsanitize=address,undefined",
            "-I", str(INSTALLER / "runtime/doubao/src"),
            str(src),
            str(INSTALLER / "runtime/doubao/src/json.c"),
            str(INSTALLER / "runtime/doubao/src/web_tool.c"),
            "-ldl", "-lpthread",
            "-o", str(bin_path),
        ], check=True)

        env = dict(os.environ, DB_TOOL_MOCK="深圳今日多云，22℃。")
        r = subprocess.run([str(bin_path), "--weather"], input='{"city":"深圳"}', text=True, capture_output=True, env=env, check=True)
        j = json.loads(r.stdout)
        assert j["code"] == 0 and "深圳" in j["message"], j

        env2 = dict(os.environ, DB_TOOL_MOCK="1. 今日头条新闻")
        r2 = subprocess.run([str(bin_path), "--news"], input='{"query":"今天有什么新闻"}', text=True, capture_output=True, env=env2, check=True)
        j2 = json.loads(r2.stdout)
        assert j2["code"] == 0 and "头条" in j2["message"], j2
        print("  MCP_WEB_TOOL_HOST_TESTS_OK", flush=True)


def build_arm(src: Path, out_arm: Path, *, max_json_tokens: int | None = None):
    print("=== 2. Cross-compile mcp-web-tool.arm (glibc 2.25) ===", flush=True)
    subprocess.run([
        "arm-linux-gnueabihf-gcc", "-O2", "-Wall", "-Wextra", "-Werror", "-Wno-format-truncation",
        "-U_TIME_BITS", "-D_TIME_BITS=32",
        "-U_FILE_OFFSET_BITS", "-D_FILE_OFFSET_BITS=32",
        "-fno-asynchronous-unwind-tables", "-fno-unwind-tables",
        "-nodefaultlibs", f"-L{SYSROOT_LIB}", f"-Wl,-rpath-link,{SYSROOT_LIB}",
        "-Wl,--as-needed", "-Wl,--unresolved-symbols=ignore-in-shared-libs",
        "-I", str(INSTALLER / "runtime/doubao/src"),
        *([f"-DXZ_JSON_MAX_TOKENS={max_json_tokens}"] if max_json_tokens else []),
        str(src),
        str(INSTALLER / "runtime/doubao/src/json.c"),
        str(INSTALLER / "runtime/doubao/src/web_tool.c"),
        str(INSTALLER / "hooks/robust/shim225.c"),
        str(INSTALLER / "hooks/robust/stat225_shim.c"),
        "-o", str(out_arm),
        "-l:libdl.so.2", "-l:libpthread.so.0", "-l:libc.so.6", "-l:libgcc_s.so.1", "-lgcc",
    ], check=True)
    subprocess.run(["arm-linux-gnueabihf-strip", "-s", str(out_arm)], check=True)
    dyn = subprocess.run(["arm-linux-gnueabihf-readelf", "--dyn-syms", "-W", str(out_arm)],
                         capture_output=True, text=True, check=True).stdout
    bad = [l for l in dyn.splitlines() if "@GLIBC_2." in l and any(f"@GLIBC_2.{x}" in l for x in range(26, 45))]
    assert not bad, f"GLIBC > 2.25: {bad[:5]}"
    print(f"  mcp-web-tool.arm ABI OK: {out_arm.stat().st_size:,} B", flush=True)


def make_payload_fn(raw_bin: bytes):
    bin_sha = hashlib.sha256(raw_bin).hexdigest()
    gz = gzip.compress(raw_bin, compresslevel=9, mtime=0)
    gz_sha = hashlib.sha256(gz).hexdigest()[:16]
    lines = ["emit_helper_gz() {\n"]
    for i in range(0, len(gz), 128):
        chunk = "".join(f"\\{b:03o}" for b in gz[i:i + 128])
        lines.append(f"  printf '{chunk}'\n")
    lines.append("}\n")
    return gz_sha, bin_sha, "".join(lines), len(gz)


def build_weather_script(gz_sha: str, bin_sha: str, payload_fn: str):
    schema = {
        "version": 1,
        "title": "天气查询 MCP",
        "description": "输入全国任意省、市或区县名称（如：遵义、贵州遵义、贵阳、北京、杭州、大理、播州区），支持中国气象局实时数据与未来三天预报。配置后对小智、豆包或超级小爱说「今天天气怎么样」无需说出城市名。",
        "load": "load",
        "fields": [
            {
                "name": "weather_city",
                "env": "WEATHER_CITY",
                "label": "默认城市 / 区县（支持全国任意省市区县）",
                "type": "text",
                "placeholder": "直接输入城市或区县，如：遵义、贵州遵义、贵阳、成都、苏州、浦东",
                "maxBytes": 64,
                "default": "北京",
            },
            {"name": "weather_cache_seconds", "env": "WEATHER_CACHE_SECONDS", "label": "缓存时间（秒）",
             "type": "number", "min": 600, "max": 604800, "step": 1, "format": "integer",
             "default": "600"},
        ],
        "actions": [
            {"id": "load", "label": "读取配置", "fields": []},
            {"id": "save", "label": "保存配置", "fields": ["weather_city", "weather_cache_seconds"]},
            {"id": "test-weather", "label": "测试查询天气", "fields": ["weather_city", "weather_cache_seconds"]},
        ],
        "flow": {
            "initial": "weather",
            "steps": [{
                "id": "weather",
                "title": "默认城市设置",
                "fields": ["weather_city", "weather_cache_seconds"],
                "actions": ["save", "test-weather"],
                "description": "支持全国任意地级市、县级市及区县；说出其它城市时仍优先查所说城市。",
            }],
        },
    }
    add_channel_fields(schema, "weather")
    schema_line = json.dumps(schema, ensure_ascii=False, separators=(",", ":"))
    script = f"""#!/bin/sh
# LX06-LOG-NAME: 天气
# LX06-SCRIPT-VERSION: {VERSION}
# LX06-RUN: root
# LX06-MCP-TOOL: self.weather.query
# LX06-MCP-DESCRIPTION: 查天气。query 填城市，没说留空；day 填 today、tomorrow 或 day_after。只用一句话播报所问日期的天气和气温。
{channel_headers("weather")}# LX06-EXTENSION-BEGIN
# {schema_line}
# LX06-EXTENSION-END
set -eu
umask 077
SETTINGS=/usr/lib/lx06/script-settings
TOOL=/usr/bin/lx06-model-tool
HELPER_SHA='{gz_sha}'
HELPER_BIN_SHA='{bin_sha}'
export WEATHER_CITY="${{WEATHER_CITY-北京}}"

{payload_fn}
ensure_helper() {{
    local dir="/tmp/lx06-webmcp-bin/$HELPER_SHA"
    HELPER="$dir/mcp-web-tool"
    [ -x "$HELPER" ] && return 0
    mkdir -p /tmp/lx06-webmcp-bin
    chmod 700 /tmp/lx06-webmcp-bin 2>/dev/null || :
    local td
    td=$(mktemp -d /tmp/lx06-webmcp-bin/.unpack.XXXXXX) || return 1
    emit_helper_gz > "$td/h.gz" &&
        gzip -dc "$td/h.gz" > "$td/mcp-web-tool" &&
        [ "$(sha256sum "$td/mcp-web-tool" | cut -d ' ' -f 1)" = "$HELPER_BIN_SHA" ] || {{
        rm -rf "$td"; return 1
    }}
    rm -f "$td/h.gz"
    chmod 700 "$td/mcp-web-tool"
    mv -f "$td" "$dir" 2>/dev/null || rm -rf "$td"
    [ -x "$HELPER" ]
}}

weather_log() {{
    local lf=/tmp/lx06-keeper-logs/weather_mcp.sh.log ts sz
    ts=$(date '+%Y-%m-%d %H:%M:%S' 2>/dev/null || :)
    ( umask 077; mkdir -p /tmp/lx06-keeper-logs 2>/dev/null || :
      if [ -f "$lf" ] && [ ! -L "$lf" ]; then
          sz=$(wc -c <"$lf" 2>/dev/null || echo 0)
          case "$sz" in ''|*[!0-9]*) sz=0;; esac
          [ "$sz" -le 60000 ] || mv -f "$lf" "$lf.1" 2>/dev/null || :
      fi
      [ ! -L "$lf" ] && printf '%s %s\\n' "$ts" "$*" >>"$lf" ) 2>/dev/null || :
}}

effective_city() {{
    if [ -n "${{WEATHER_CITY:-}}" ]; then
        printf '%s' "$WEATHER_CITY"
    elif [ -n "${{WEATHER_CITY_CUSTOM:-}}" ]; then
        printf '%s' "$WEATHER_CITY_CUSTOM"
    else
        printf '%s' "${{WEATHER_CITY_PRESET:-北京}}"
    fi
}}

{channel_shell()}
if [ "${{1:-}}" = --configured ]; then shift; else
    if [ "${{1:-}}" = --mcp-tool ] || [ "${{1:-}}" = --official-command ]; then
        settings_script=$0
        case "$0" in
            /proc/self/fd/*)
                settings_script=/data/lx06/apps/weather_mcp.sh
                [ "$0" -ef "$settings_script" ] || exit 2;;
        esac
        exec "$SETTINGS" run "$settings_script" /bin/sh "$0" --configured "$@"
    fi
fi

{official_handler("weather")}
case "${{1:-}}" in
    --uninstall)
        "$SETTINGS" forget "$0" >/dev/null 2>&1 || :
        printf '%s\\n' '{{"message":"天气 MCP 已卸载。"}}'
        exit 0;;
    --web-action)
        case "${{2:-}}" in
            load)
                cfg=$("$SETTINGS" show "$0") || {{ printf '%s\\n' "$cfg"; exit 1; }}
                vals=$(printf '%s' "$cfg" | "$TOOL" get values) || exit 1
                printf '{{"step":"weather","message":"已读取天气配置。","values":%s}}\\n' "$vals";;
            save)
                "$SETTINGS" save "$0";;
            test-weather)
                req=$(cat)
                vals=$(printf '%s' "$req" | "$TOOL" get values 2>/dev/null || printf '{{}}')
                city=$(printf '%s' "$vals" | "$TOOL" get weather_city 2>/dev/null || :)
                [ -n "$city" ] || city=北京
                ttl=$(printf '%s' "$vals" | "$TOOL" get weather_cache_seconds 2>/dev/null || printf 600)
                ensure_helper || {{ printf '%s\\n' '{{"message":"天气组件初始化失败。"}}'; exit 1; }}
                printf '{{}}' | DB_WEATHER_CITY="$city" SX_DEFAULT_CITY="$city" WEATHER_CACHE_SECONDS="$ttl" "$HELPER" --web-weather;;
            *) exit 2;;
        esac
        exit $?;;
    --mcp-tool)
        ensure_helper || {{ printf '%s\\n' '{{"code":1,"message":"天气组件初始化失败。"}}'; exit 0; }}
        city=$(effective_city)
        req_json="${{2:-}}"
        if [ "$req_json" = self.weather.query ]; then
            [ "$#" -eq 3 ] || exit 2
            arg=$(printf '%s' "$3" | "$TOOL" quote) || exit 2
            case "${{LX06_WEATHER_DAY:-}}" in
                today|tomorrow|day_after) req_json=$(printf '{{"query":%s,"day":"%s"}}' "$arg" "$LX06_WEATHER_DAY");;
                *) req_json=$(printf '{{"query":%s}}' "$arg");;
            esac
        fi
        [ -n "$req_json" ] || req_json='{{}}'
        weather_log "[信息] 实时查天气（默认城市：${{city:-未设置}}）"
        out=$(printf '%s' "$req_json" | DB_WEATHER_CITY="$city" SX_DEFAULT_CITY="$city" "$HELPER" --weather) || out='{{"code":1,"message":"查询天气失败，请检查网络。"}}'
        printf '%s\\n' "$out"
        exit 0;;
    *)
        printf '%s\\n' '天气查询 MCP 已安装。可在小智、豆包、超级小爱的「MCP 扩展」中选择本脚本，并在本脚本配置中设置默认城市。'
        exit 0;;
esac
"""
    out_path = OUT_DIR / "weather_mcp.sh"
    out_path.write_text(script, encoding="utf-8", newline="\n")
    out_path.chmod(0o755)
    subprocess.run(["sh", "-n", str(out_path)], check=True)
    print(f"  Generated {out_path}: {out_path.stat().st_size:,} B (schema={len(schema_line.encode())} B)", flush=True)


def build_news_script(gz_sha: str, bin_sha: str, payload_fn: str):
    schema = {
        "version": 1,
        "title": "新闻与联网搜索 MCP",
        "description": "获取今日实时热点新闻、分类新闻（国内/国际/科技/财经/体育/娱乐）以及实时联网搜索。默认配置开箱即用，支持在小智、豆包、超级小爱的「MCP 扩展」中接入。",
        "load": "load",
        "fields": [
            {
                "name": "news_default_topic",
                "env": "NEWS_DEFAULT_TOPIC",
                "label": "默认新闻偏好（问「今天有什么新闻」时使用）",
                "type": "select",
                "options": ["hot", "国内", "国际", "科技", "财经", "体育", "娱乐"],
                "optionLabels": ["综合热点（推荐）", "国内新闻", "国际新闻", "科技数码", "财经金融", "体育赛事", "娱乐影视"],
                "default": "hot",
            },
            {
                "name": "news_web_search",
                "env": "NEWS_WEB_SEARCH",
                "label": "实时联网搜索兜底（查百科、金价汇率、比赛结果等实时资讯）",
                "type": "checkbox",
                "widget": "switch",
                "default": "true",
            },
            {"name": "news_cache_seconds", "env": "NEWS_CACHE_SECONDS", "label": "缓存时间（秒）",
             "type": "number", "min": 600, "max": 604800, "step": 1, "format": "integer",
             "default": "600"},
        ],
        "actions": [
            {"id": "load", "label": "读取配置", "fields": []},
            {"id": "save", "label": "保存配置", "fields": ["news_default_topic", "news_web_search", "news_cache_seconds"]},
            {"id": "test-news", "label": "测试查询今日新闻", "fields": ["news_default_topic", "news_web_search", "news_cache_seconds"]},
        ],
        "flow": {
            "initial": "news",
            "steps": [{
                "id": "news",
                "title": "新闻与联网搜索设置",
                "fields": ["news_default_topic", "news_web_search", "news_cache_seconds"],
                "actions": ["save", "test-news"],
                "description": "已预设推荐默认配置，也可按需调整新闻偏好。",
            }],
        },
    }
    add_channel_fields(schema, "news")
    schema_line = json.dumps(schema, ensure_ascii=False, separators=(",", ":"))
    script = f"""#!/bin/sh
# LX06-LOG-NAME: 新闻
# LX06-SCRIPT-VERSION: {VERSION}
# LX06-RUN: root
# LX06-MCP-TOOL: self.news.search
# LX06-MCP-DESCRIPTION: 查询新闻、价格行情、汇率、赛事结果或公开资料。支持「帮我查一下」「帮我查查」，query 填主题。
{channel_headers("news")}# LX06-EXTENSION-BEGIN
# {schema_line}
# LX06-EXTENSION-END
set -eu
umask 077
SETTINGS=/usr/lib/lx06/script-settings
TOOL=/usr/bin/lx06-model-tool
HELPER_SHA='{gz_sha}'
HELPER_BIN_SHA='{bin_sha}'
export NEWS_DEFAULT_TOPIC="${{NEWS_DEFAULT_TOPIC-hot}}"
export NEWS_WEB_SEARCH="${{NEWS_WEB_SEARCH-true}}"

{payload_fn}
ensure_helper() {{
    local dir="/tmp/lx06-webmcp-bin/$HELPER_SHA"
    HELPER="$dir/mcp-web-tool"
    [ -x "$HELPER" ] && return 0
    mkdir -p /tmp/lx06-webmcp-bin
    chmod 700 /tmp/lx06-webmcp-bin 2>/dev/null || :
    local td
    td=$(mktemp -d /tmp/lx06-webmcp-bin/.unpack.XXXXXX) || return 1
    emit_helper_gz > "$td/h.gz" &&
        gzip -dc "$td/h.gz" > "$td/mcp-web-tool" &&
        [ "$(sha256sum "$td/mcp-web-tool" | cut -d ' ' -f 1)" = "$HELPER_BIN_SHA" ] || {{
        rm -rf "$td"; return 1
    }}
    rm -f "$td/h.gz"
    chmod 700 "$td/mcp-web-tool"
    mv -f "$td" "$dir" 2>/dev/null || rm -rf "$td"
    [ -x "$HELPER" ]
}}

news_log() {{
    local lf=/tmp/lx06-keeper-logs/news_mcp.sh.log ts sz
    ts=$(date '+%Y-%m-%d %H:%M:%S' 2>/dev/null || :)
    ( umask 077; mkdir -p /tmp/lx06-keeper-logs 2>/dev/null || :
      if [ -f "$lf" ] && [ ! -L "$lf" ]; then
          sz=$(wc -c <"$lf" 2>/dev/null || echo 0)
          case "$sz" in ''|*[!0-9]*) sz=0;; esac
          [ "$sz" -le 60000 ] || mv -f "$lf" "$lf.1" 2>/dev/null || :
      fi
      [ ! -L "$lf" ] && printf '%s %s\\n' "$ts" "$*" >>"$lf" ) 2>/dev/null || :
}}

{channel_shell()}
if [ "${{1:-}}" = --configured ]; then shift; else
    if [ "${{1:-}}" = --mcp-tool ] || [ "${{1:-}}" = --official-command ]; then
        settings_script=$0
        case "$0" in
            /proc/self/fd/*)
                settings_script=/data/lx06/apps/news_mcp.sh
                [ "$0" -ef "$settings_script" ] || exit 2;;
        esac
        exec "$SETTINGS" run "$settings_script" /bin/sh "$0" --configured "$@"
    fi
fi

{official_handler("news")}
case "${{1:-}}" in
    --uninstall)
        "$SETTINGS" forget "$0" >/dev/null 2>&1 || :
        printf '%s\\n' '{{"message":"新闻与联网搜索 MCP 已卸载。"}}'
        exit 0;;
    --web-action)
        case "${{2:-}}" in
            load)
                cfg=$("$SETTINGS" show "$0") || {{ printf '%s\\n' "$cfg"; exit 1; }}
                vals=$(printf '%s' "$cfg" | "$TOOL" get values) || exit 1
                printf '{{"step":"news","message":"已读取新闻配置。","values":%s}}\\n' "$vals";;
            save)
                "$SETTINGS" save "$0";;
            test-news)
                req=$(cat)
                vals=$(printf '%s' "$req" | "$TOOL" get values 2>/dev/null || printf '{{}}')
                topic=$(printf '%s' "$vals" | "$TOOL" get news_default_topic 2>/dev/null || printf hot)
                ws=$(printf '%s' "$vals" | "$TOOL" get news_web_search 2>/dev/null || printf true)
                ttl=$(printf '%s' "$vals" | "$TOOL" get news_cache_seconds 2>/dev/null || printf 600)
                ensure_helper || {{ printf '%s\\n' '{{"message":"新闻组件初始化失败。"}}'; exit 1; }}
                printf '{{}}' | NEWS_DEFAULT_TOPIC="$topic" NEWS_WEB_SEARCH="$ws" NEWS_CACHE_SECONDS="$ttl" "$HELPER" --web-news;;
            *) exit 2;;
        esac
        exit $?;;
    --mcp-tool)
        ensure_helper || {{ printf '%s\\n' '{{"code":1,"message":"新闻组件初始化失败。"}}'; exit 0; }}
        req_json="${{2:-}}"
        if [ "$req_json" = self.news.search ]; then
            [ "$#" -eq 3 ] || exit 2
            arg=$(printf '%s' "$3" | "$TOOL" quote) || exit 2
            req_json=$(printf '{{"query":%s}}' "$arg")
        fi
        [ -n "$req_json" ] || req_json='{{}}'
        news_log "[信息] 实时新闻/联网查询"
        out=$(printf '%s' "$req_json" | NEWS_DEFAULT_TOPIC="${{NEWS_DEFAULT_TOPIC:-hot}}" NEWS_WEB_SEARCH="${{NEWS_WEB_SEARCH:-true}}" "$HELPER" --news) || out='{{"code":1,"message":"获取新闻或搜索失败，请检查网络。"}}'
        # Small replies fit Xiaozhi's 512-byte decoded message buffer.
        if [ "${{2:-}}" = self.news.search ]; then
            code=$(printf '%s' "$out" | "$TOOL" get code) || exit 1
            case "$code" in 0|1) :;; *) exit 1;; esac
            msg=$(printf '%s' "$out" | "$TOOL" get message) || exit 1
            clipped=$(printf '%s' "$msg" | "$TOOL" clip 500) || exit 1
            if [ "$clipped" != "$msg" ]; then
                nl='
'
                complete=${{clipped%"$nl"*}}
                case "$complete" in *"$nl"*) clipped=$complete;; esac
            fi
            quoted=$(printf '%s' "$clipped" | "$TOOL" quote) || exit 1
            printf '{{"code":%s,"message":%s}}\\n' "$code" "$quoted"
        else
            printf '%s\\n' "$out"
        fi
        exit 0;;
    *)
        printf '%s\\n' '新闻与联网搜索 MCP 已安装。可在小智、豆包、超级小爱的「MCP 扩展」中选择本脚本。'
        exit 0;;
esac
"""
    out_path = OUT_DIR / "news_mcp.sh"
    out_path.write_text(script, encoding="utf-8", newline="\n")
    out_path.chmod(0o755)
    subprocess.run(["sh", "-n", str(out_path)], check=True)
    print(f"  Generated {out_path}: {out_path.stat().st_size:,} B (schema={len(schema_line.encode())} B)", flush=True)


def main():
    OUT_DIR.mkdir(parents=True, exist_ok=True)
    src = ROOT / "mcp-web-tool.c"
    arm_bin = ROOT / "build/armhf/mcp-web-tool"
    arm_bin.parent.mkdir(parents=True, exist_ok=True)
    host_test(src)
    build_arm(src, arm_bin)
    gz_sha, bin_sha, payload_fn, gz_len = make_payload_fn(arm_bin.read_bytes())
    print(f"  Gzipped helper: {gz_len:,} B (sha={gz_sha})", flush=True)
    build_weather_script(gz_sha, bin_sha, payload_fn)
    build_news_script(gz_sha, bin_sha, payload_fn)
    print("WEB_MCPS_BUILD_OK", flush=True)


if __name__ == "__main__":
    main()
