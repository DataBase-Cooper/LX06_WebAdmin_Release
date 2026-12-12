"""Offline routing checks for the network MCP shell, including month rollover."""
import json
import os
from pathlib import Path
import subprocess
import unittest

TEMPLATE = Path(__file__).with_name("network-search-mcp.sh.tpl").read_text(encoding="utf-8")
ROUTING = TEMPLATE[TEMPLATE.index("search_kind() {"):TEMPLATE.index("query_from_args() {")]
STUBS = r"""
quote() { printf '"%s"' "$1"; }
date() {
    if [ "$1" = +%s ]; then command date -d '2026-12-31 09:05:00' +%s
    elif [ "$1" = -d ]; then command date "$@"
    else command date -d '2026-12-31 09:05:00' "$1"; fi
}
helper_path() { echo fixture; }
query_helper() { cat; }
"""


class NetworkRoutingTest(unittest.TestCase):
    def shell(self, function, query):
        return subprocess.check_output(
            ["sh", "-eu", "-c", STUBS + ROUTING + '\n' + function + ' "$1"', "test", query],
            text=True, env=dict(os.environ, TZ="CST-8", LC_ALL="C")).strip()

    def test_weather_day_and_city(self):
        for query, city, day in [
            ("明天下雨吗？", "", "tomorrow"),
            ("帮我查一下明天天气怎么样", "", "tomorrow"),
            ("遵义明天的天气", "遵义", "tomorrow"),
            ("2027年1月1日天气", "", "tomorrow"),
            ("2027年01月01日遵义天气", "遵义", "tomorrow"),
            ("遵义2027-01-01的天气", "遵义", "tomorrow"),
            ("遵义2027/1/2天气", "遵义", "day_after"),
            ("12月31号遵义气温", "遵义", "today"),
            ("遵义1月1日天气", "遵义", "tomorrow"),
        ]:
            with self.subTest(query=query):
                self.assertEqual(json.loads(self.shell("search", query)), dict(city=city, day=day))

    def test_outside_forecast_does_not_return_today(self):
        for query in ["2027年1月3日天气", "昨天天气", "大后天天气"]:
            self.assertEqual(json.loads(self.shell("search", query))["code"], 1)

    def test_clock_and_news(self):
        self.assertEqual(json.loads(self.shell("search", "现在几点啦"))["message"], "现在是09点05分。")
        for query in ["天气新闻", "博物馆营业时间", "帮我查一下今日比特币价格"]:
            self.assertEqual(self.shell("search_kind", query), "news")
        self.assertEqual(self.shell("search_kind", "明天农历几号"), "time")


if __name__ == "__main__":
    unittest.main()
