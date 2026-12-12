#!/usr/bin/env python3
"""Host unit tests for chrome-fetch (cookie dedup, cross-site isolation, --json-only, --max-bytes, HTTPS-only)."""
import os
import stat
import subprocess
import tempfile
from pathlib import Path

SRC = Path(__file__).resolve().parent / "chrome-fetch.c"


def run_tests():
    with tempfile.TemporaryDirectory(prefix="lx06-chrome-fetch-") as td:
        p = Path(td)
        bin_path = p / "chrome-fetch"
        subprocess.run(
            ["gcc", "-O2", "-Wall", "-Wextra", "-Werror", "-fsanitize=address,undefined",
             str(SRC), "-ldl", "-o", str(bin_path)],
            check=True,
        )

        # Fake curl script that logs stdin config and emits controlled HTTP response
        fake_curl = p / "fake-curl.sh"
        cfg_log = p / "last.cfg"
        resp_file = p / "resp.bin"
        fake_curl.write_text(
            f"""#!/bin/sh
cat >"{cfg_log}"
cat "{resp_file}"
""",
            encoding="utf-8",
        )
        fake_curl.chmod(0o755)
        env = dict(os.environ, LX06_CURL_BIN=str(fake_curl))

        state = p / "state"
        state.mkdir(mode=0o700)

        # 1. Reject plaintext http://
        r = subprocess.run(
            [str(bin_path), "get", "--site", "bilibili", "--url", "http://api.bilibili.com/x"],
            env=env, capture_output=True,
        )
        assert r.returncode == 2, f"Expected rc=2 for http://, got {r.returncode}"

        # 2. First request absorbs Set-Cookie + streams JSON + enforces real Chrome headers
        bili_acct = p / "bili-acct"
        bili_acct.write_text("DedeUserID=12345; SESSDATA=real_sess_val", encoding="utf-8")
        bili_acct.chmod(0o600)

        resp_file.write_bytes(
            b"HTTP/1.1 200 OK\r\n"
            b"Content-Type: application/json; charset=utf-8\r\n"
            b"Set-Cookie: buvid3=ABC-123; Domain=.bilibili.com; Path=/; Max-Age=3600\r\n"
            b"Set-Cookie: SESSDATA=stale_jar_val; Domain=.bilibili.com; Path=/; Max-Age=3600\r\n"
            b"Set-Cookie: evil=1; Domain=.douyin.com; Path=/; Max-Age=3600\r\n"
            b"\r\n"
            b'{"code":0,"data":{"ok":true}}'
        )
        r = subprocess.run(
            [str(bin_path), "get", "--site", "bilibili",
             "--url", "https://api.bilibili.com/x/web-interface/wbi/search/type",
             "--data-urlencode", "search_type=video",
             "--data-urlencode", "keyword=周杰伦 枫",
             "--account", str(bili_acct),
             "--state-dir", str(state),
             "--referer", "https://www.bilibili.com/",
             "--origin", "https://www.bilibili.com",
             "--sec-site", "same-site",
             "--json-only", "--max-bytes", "131072"],
            env=env, capture_output=True,
        )
        assert r.returncode == 0, f"rc={r.returncode} stderr={r.stderr}"
        assert r.stdout == b'{"code":0,"data":{"ok":true}}'
        cfg = cfg_log.read_text(encoding="utf-8")
        assert 'proto = "=https"' in cfg
        assert "keyword=%E5%91%A8%E6%9D%B0%E4%BC%A6%20%E6%9E%AB" in cfg
        assert 'Sec-Fetch-Site: same-site' in cfg
        assert 'Origin: https://www.bilibili.com' in cfg
        assert cfg.count('header = "Cookie: ') == 1, f"Duplicate Cookie header!\n{cfg}"
        assert 'cookie = ' not in cfg and 'cookie-jar = ' not in cfg

        # Verify jar absorbed buvid3 (domain .bilibili.com), rejected evil (cross-domain .douyin.com)
        jar_txt = (state / "bilibili-jar.txt").read_text(encoding="utf-8")
        assert "buvid3" in jar_txt and "evil" not in jar_txt

        # 3. Second request merges jar buvid3 + account SESSDATA with ZERO duplicates (account wins over jar!)
        r2 = subprocess.run(
            [str(bin_path), "get", "--site", "bilibili",
             "--url", "https://api.bilibili.com/x/player/pagelist",
             "--account", str(bili_acct),
             "--state-dir", str(state),
             "--json-only"],
            env=env, capture_output=True,
        )
        assert r2.returncode == 0
        cfg2 = cfg_log.read_text(encoding="utf-8")
        assert cfg2.count('header = "Cookie: ') == 1
        cookie_line = [l for l in cfg2.splitlines() if l.startswith('header = "Cookie: ')][0]
        assert "buvid3=ABC-123" in cookie_line
        assert "SESSDATA=real_sess_val" in cookie_line
        assert "stale_jar_val" not in cookie_line, f"Jar overrode real account cookie! {cookie_line}"
        assert cookie_line.count("SESSDATA=") == 1

        # 4. Cross-site isolation: douyin site NEVER sees bilibili jar cookies
        dy_acct = p / "dy-acct"
        dy_acct.write_text("sessionid=dy_real_123", encoding="utf-8")
        dy_acct.chmod(0o600)
        r3 = subprocess.run(
            [str(bin_path), "get", "--site", "douyin",
             "--url", "https://www.douyin.com/aweme/v1/web/general/search/single/?keyword=test",
             "--account", str(dy_acct),
             "--state-dir", str(state),
             "--json-only"],
            env=env, capture_output=True,
        )
        assert r3.returncode == 0
        cfg3 = cfg_log.read_text(encoding="utf-8")
        assert "buvid3" not in cfg3 and "DedeUserID" not in cfg3
        assert "sessionid=dy_real_123" in cfg3

        # 5. --json-only rejects image/jpeg and text/html (no UI / no images!)
        for ct in (b"image/jpeg", b"image/png", b"text/html; charset=utf-8"):
            resp_file.write_bytes(b"HTTP/1.1 200 OK\r\nContent-Type: " + ct + b"\r\n\r\n<html>img</html>")
            rx = subprocess.run(
                [str(bin_path), "get", "--site", "douyin",
                 "--url", "https://www.douyin.com/test",
                 "--state-dir", str(state), "--json-only"],
                env=env, capture_output=True,
            )
            assert rx.returncode == 3 and rx.stdout == b"", f"Expected rc=3 empty stdout for {ct}, got {rx.returncode}"

        # 6. --max-bytes stops oversized responses cleanly
        resp_file.write_bytes(b"HTTP/1.1 200 OK\r\nContent-Type: application/json\r\n\r\n" + b"a" * 4096)
        rm = subprocess.run(
            [str(bin_path), "get", "--site", "douyin",
             "--url", "https://www.douyin.com/big",
             "--state-dir", str(state), "--json-only", "--max-bytes", "2048"],
            env=env, capture_output=True,
        )
        assert rm.returncode == 3, f"Expected rc=3 on max-bytes overflow, got {rm.returncode}"

        # 7. status subcommand
        rs = subprocess.run(
            [str(bin_path), "status", "--site", "bilibili", "--state-dir", str(state), "--account", str(bili_acct)],
            capture_output=True, text=True, check=True,
        )
        assert "site=bilibili jar=ok" in rs.stdout and "account=loaded" in rs.stdout
        print("ALL_7_CHROME_FETCH_UNIT_TESTS_PASSED (ASan+UBSan clean!)")


if __name__ == "__main__":
    run_tests()
