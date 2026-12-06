"""A real client dispatches separate local providers and hands music off."""
import base64
from array import array
import hashlib
import json
import os
import shlex
import socket
import subprocess
import sys
import tempfile
import time
from pathlib import Path

from test_runtime_integration import OpusCodec, recv_client_frame, recv_exact, send_server_binary, send_server_text


def run(root, binary, music_linked, home_linked=True, voice=None, query="周杰伦的晴天", early=False,
        home_early=False, skip_title=False, correction=None, remote_action="play", remote_query=None,
        final_missing=False, manual_turn=False, direct_final=False, held_reply=None,
        control_reply=None, local_music=False):
    scripts = {
        "mijia.sh": "# LX06-HOME-MCP: 1\ntest \"$1:$2:$3\" = --home-mcp-action:off:客厅灯",
        "status.sh": ("# LX06-MCP-TOOL: self.status.check\n"
                      "# LX06-MCP-XIAOAI-REPLY: native\n"
                      "test \"$1:$2:$3:$LX06_MCP_XIAOAI_REPLY\" = --mcp-tool:self.status.check:状态:1"),
        "music.sh": """# LX06-MUSIC-MCP: 1
test "$1:$LX06_MCP_XIAOAI_REPLY" = --music-mcp:0 || exit 2
if [ "$2" = stop ]; then
    : > stopped
    printf '{"code":0}\n'
    exit 0
fi
test "$2" = play || exit 2
if [ "$3" = 不存在 ]; then
    printf '{"code":1}\n'
    exit 0
fi
printf '%s\n' "$3" > playlist
""",
    }
    if control_reply is not None:
        action, query, code, end_dialog = control_reply
        args = shlex.quote(f"--music-mcp:{action}:{query}")
        reply = shlex.quote(json.dumps({"code":code,"end_dialog":end_dialog}))
        scripts["music.sh"] = ("# LX06-MUSIC-MCP: 1\n"
                             f'test "$1:$2:$3" = {args} || exit 2\n'
                             f"printf '%s\\n' {reply}\nexit 0\n")
    if manual_turn:
        scripts["mijia.sh"] = (
            "# LX06-HOME-MCP: 1\n# LX06-HOME-MCP-NATIVE-CONTEXT: 1\n"
            "# LX06-HOME-MCP-MIXED: 1\n# LX06-HOME-MCP-MIXED-ORIGINAL: 1\n"
            "# LX06-HOME-MCP-ACK: 1\n# LX06-HOME-MCP-PARALLEL-ACK: 1\n"
            'test "$1:$2:$3" = --home-mcp-action:native:当前房间\n'
            'test "$4" = "$5"\n'
            'printf "%s\\n" "$5" >> received-query\n'
            'read gate && test "$gate" = 1\n'
            'printf \'{"code":0,"query_message":"客厅空调关着。"}\\n\'\n'
            'exit 0')
    if home_early:
        scripts["mijia.sh"] = (
            "# LX06-HOME-MCP: 1\n"
            "# LX06-HOME-MCP-ACK: 1\n"
            "# LX06-HOME-MCP-PARALLEL-ACK: 1\n"
            "# LX06-HOME-MCP-ASYNC-RECEIPT: 1\n"
            'test "$1:$2:$3" = --home-mcp-action:off:客厅灯\n'
            'touch home-started; sleep .50; touch home-finished')
    scripts["mijia.sh"] = scripts["mijia.sh"].replace(
        "# LX06-HOME-MCP: 1\n",
        '# LX06-HOME-MCP: 1\n# LX06-HOME-MCP-VOLUME: 1\n'
        'if [ "$1" = --home-mcp-volume ]; then\n'
        '    printf "%s %s\\n" "$2" "$3" > volume-action\n'
        '    echo \'{"code":0,"message":"volume from home"}\'\n'
        '    exit 0\n'
        'fi\n')
    if early:
        scripts["music.sh"] = scripts["music.sh"].replace(
            'test "$2" = play || exit 2',
            '# LX06-MUSIC-MCP-ASYNC: 1\ntest "$2" = play || exit 2\n'
            'if [ "$3" != 不存在 ]; then touch searching; sleep 1; fi')
    if final_missing or held_reply:
        scripts['music.sh'] = scripts['music.sh'].replace(
            '# LX06-MUSIC-MCP: 1\n',
            '# LX06-MUSIC-MCP: 1\n# LX06-MUSIC-MCP-ASYNC: 1\n# LX06-MUSIC-MCP-FINAL: 1\n')
        scripts['music.sh'] = scripts['music.sh'].replace(
            'if [ "$3" = 不存在 ]; then\n',
            'if [ "$3" = 不存在 ]; then\n    : > searching\n    sleep 1\n').replace(
            '{"code":1}', '{"code":1,"message":"没找到这首歌的完整版。"}')
    if local_music:
        scripts["music.sh"] = scripts["music.sh"].replace(
            "# LX06-MUSIC-MCP-FINAL: 1\n",
            "# LX06-MUSIC-MCP-FINAL: 1\n# LX06-MUSIC-MCP-LOCAL-VOICE: 1\n"
            'test "$LX06_MCP_MUSIC_VOICE" = 1 || exit 3\n')
    if held_reply:
        scripts['music.sh'] = scripts['music.sh'].replace(
            'printf \'%s\n\' "$3" > playlist',
            'touch searching; sleep 1\nprintf \'%s\\n\' "$3" > playlist')
    if local_music in ("notice", "tool-notice", "source-notice"):
        scripts["music.sh"] = scripts["music.sh"].replace(
            '{"code":1,"message":"没找到这首歌的完整版。"}',
            '{"code":1,"message":"没找到这首歌。","speech":"没找到这首歌。"}')
        scripts["music.sh"] += """\nprintf '%s\\n' '{"code":0,"state":"playing","speech":"正在为你播放《测试歌》。","speech_artist":"原唱"}'\nexit 0\n"""
    if local_music == "source-notice":
        scripts["music.sh"] = scripts["music.sh"].replace("没找到这首歌。", "这首歌暂时播不了。")
    if correction:
        scripts["music.sh"] = scripts["music.sh"].replace(
            'printf \'%s\n\' "$3" > playlist',
            'if [ "$3" = "孙燕姿的意见" ] || [ "$3" = "周杰伦的风" ]; then\n'
            "    printf '{\"code\":1,\"reason\":\"catalog_miss\"}\\n'\n"
            '    exit 0\nfi\n'
            'printf \'%s\\n\' "$3" > playlist')
    if skip_title:
        scripts["music.sh"] = scripts["music.sh"].replace(
            '# LX06-MUSIC-MCP: 1\n', '# LX06-MUSIC-MCP: 1\n# LX06-MUSIC-MCP-CHANNEL: 1\n')
        scripts["music.sh"] = scripts["music.sh"].replace(
            'test "$2" = play || exit 2',
            '# LX06-MUSIC-MCP-SKIP-TITLE: 1\n'
            'case "$2" in next|previous)\n'
            '    test "$LX06_MCP_SKIP_TITLE" = 1\n'
            '    touch switch-started\n'
            '    printf "title\\t稻香\\n"\n'
            '    sleep .55\n'
            '    printf "%s\\n" "$2" > switched\n'
            '    printf \'{"code":0}\\n\'\n'
            '    exit 0;;\n'
            'esac\n'
            'test "$2" = play || exit 2')
    rows = []
    for i, (name, script) in enumerate(scripts.items()):
        header, body = script.split("\n", 1)
        (root / name).write_text('#!/bin/sh\n' + header + '\nset -e\n' + body +
                                 '\nprintf \'{"code":0}\\n\'\n', encoding="utf-8")
        if (name != "music.sh" or music_linked) and (name != "mijia.sh" or home_linked):
            rows.append({"id": f"row_{i}", "fields": {"script": name}})
    player = root / "aplay"
    player.write_text("#!/bin/sh\ncat > reply.raw\n")
    player.chmod(0o700)
    if manual_turn:
        tone = array("h", (1800 if i % 32 < 16 else -1800 for i in range(960)))
        (root / "mic.raw").write_bytes(tone.tobytes() * 4 + bytes(1920 * 52))
    else:
        (root / "mic.raw").write_bytes(bytes(1920))
    with socket.socket() as listener:
        listener.bind(("127.0.0.1", 0))
        listener.listen(1)
        listener.settimeout(5)
        env = {
            **os.environ, "XZ_WS_URL": f"ws://127.0.0.1:{listener.getsockname()[1]}/ws",
            "XZ_DEVICE_ID": "02:00:00:00:00:01", "XZ_CLIENT_ID": "multi-mcp-test",
            "XZ_ACCESS_TOKEN": "public-test-token", "XZ_MIC_FIFO": "mic.raw",
            "XZ_PLAYBACK": "1", "XZ_APLAY": str(player), "XZ_MCP_SCRIPTS": json.dumps(rows),
            "XZ_ONLINE_MUSIC": "0", "XZ_HOME_MCP": "1", "XZ_HOME_MCP_SCRIPT": "mijia.sh",
            "XZ_WAKE_TEXT": "",
        }
        if manual_turn:
            env["XZ_LISTEN_PAUSE_MS"] = "3000"
        with subprocess.Popen([binary], cwd=root, env=env, stdout=subprocess.DEVNULL,
                              stderr=subprocess.DEVNULL) as process:
            try:
                conn, _ = listener.accept()
                with conn:
                    conn.settimeout(5)
                    request = bytearray()
                    while not request.endswith(b"\r\n\r\n"):
                        request.extend(recv_exact(conn, 1))
                    key = next(line.split(b":", 1)[1].strip() for line in request.split(b"\r\n")
                               if line.lower().startswith(b"sec-websocket-key:"))
                    accept = base64.b64encode(hashlib.sha1(key + b"258EAFA5-E914-47DA-95CA-C5AB0DC85B11").digest())
                    conn.sendall(b"HTTP/1.1 101 Switching Protocols\r\nUpgrade: websocket\r\n"
                                 b"Connection: Upgrade\r\nSec-WebSocket-Accept: " + accept + b"\r\n\r\n")

                    def receive(kind):
                        while True:
                            opcode, data = recv_client_frame(conn)
                            if opcode == 1 and (message := json.loads(data))["type"] == kind:
                                return message

                    assert receive("hello")["features"]["mcp"] is True
                    send_server_text(conn, {
                        "type": "hello", "version": 1, "transport": "websocket", "session_id": "multi",
                        "audio_params": {"format": "opus", "sample_rate": 24000, "channels": 1, "frame_duration": 60},
                    })
                    receive("listen")

                    def rpc(number, method, **params):
                        send_server_text(conn, {"type": "mcp", "session_id": "multi", "payload": {
                            "jsonrpc": "2.0", "id": number, "method": method, "params": params,
                        }})
                        result = receive("mcp")["payload"]
                        assert result["id"] == number, result
                        return result["result"]

                    if manual_turn:
                        assert receive("listen")["state"] == "stop"
                        text = "讲个笑话，查个天气，打开客厅灯，客厅空调的状态是什么，打开玻璃门，客厅灯调到最亮切换到投影模式"
                        send_server_text(conn, {"type": "stt", "text": text})
                        deadline = time.monotonic() + 1
                        while not (root / "received-query").exists() and time.monotonic() < deadline:
                            time.sleep(.01)
                        assert (root / "received-query").exists(), "device worker must start before the first tool call"
                        outcome = rpc(42, "tools/call", name="self.smart_home.control",
                                      arguments={"device": "客厅灯", "action": "query_status"},
                                      _meta={"io.modelcontextprotocol/protocolVersion": "2026-07-28",
                                             "io.modelcontextprotocol/clientCapabilities": {}})
                        assert outcome["resultType"] == "complete" and not outcome["isError"], outcome
                        assert "客厅空调关着。" in outcome["content"][0]["text"]
                        assert "继续回答用户原话中的普通对话" in outcome["content"][0]["text"]
                        time.sleep(15.2)
                        outcome = rpc(43, "tools/call", name="self.smart_home.query_xiaoai",
                                      arguments={"query": "客厅空调的状态是什么"},
                                      _meta={"io.modelcontextprotocol/protocolVersion": "2026-07-28",
                                             "io.modelcontextprotocol/clientCapabilities": {}})
                        assert not outcome["isError"], outcome
                        assert "客厅空调关着。" in outcome["content"][0]["text"]
                        assert (root / "received-query").read_text().strip() == text
                        send_server_text(conn, {"type": "goodbye"})
                        assert process.wait(5) == 0
                        return

                    tools = {"self.status.check"}
                    if home_linked:
                        tools.update(("self.smart_home.control", "self.audio_speaker.set_volume"))
                    if music_linked:
                        tools.add("self.music.playback")
                    assert {t["name"] for t in rpc(1, "tools/list")["tools"]} == tools
                    if home_linked:
                        for n, operation, level in ((80, "set", 35), (81, "adjust", -10), (82, "get", None)):
                            args = {"action": operation}
                            if level is not None:
                                args["volume"] = level
                            answer = rpc(n, "tools/call", name="self.audio_speaker.set_volume", arguments=args)
                            assert not answer["isError"] and answer["content"][0]["text"] == "volume from home"
                            assert (root / "volume-action").read_text() == f"{operation} {level if level is not None else ''}\n"
                        if home_early:
                            send_server_text(conn, {"type": "stt", "text": "关闭客厅灯"})
                        home_reply = rpc(2, "tools/call", name="self.smart_home.control",
                                         arguments={"device": "客厅灯", "action": "off"})
                        assert not home_reply["isError"]
                        if home_early:
                            assert "不要等待结果" in home_reply["content"][0]["text"]
                            assert not (root / "home-finished").exists()
                            send_server_text(conn, {"type": "tts", "state": "start"})
                            send_server_text(conn, {"type": "tts", "state": "sentence_start", "text": "我来关灯。"})
                            send_server_binary(conn, OpusCodec().encode_constant(24000, 1440, 900))
                            send_server_text(conn, {"type": "tts", "state": "stop"})
                            deadline = time.monotonic() + 2
                            while not (root / "home-finished").exists() and time.monotonic() < deadline:
                                time.sleep(.01)
                            assert (root / "home-started").exists() and (root / "home-finished").exists()
                    assert not rpc(3, "tools/call", name="self.status.check",
                                   arguments={"query": "状态"})["isError"]
                    if control_reply is not None:
                        action, query, code, end_dialog = control_reply
                        reply = rpc(4, "tools/call", name="self.music.playback",
                                    arguments={"action":action,"query":query})
                        assert reply["isError"] == bool(code), (control_reply, reply)
                        if not code and end_dialog:
                            receive("goodbye")
                        else:
                            time.sleep(2.75)
                            assert not rpc(5, "tools/call", name="self.status.check",
                                           arguments={"query":"状态"})["isError"]
                            send_server_text(conn, {"type":"goodbye"})
                    elif skip_title:
                        send_server_text(conn, {"type": "stt", "text": voice})
                        deadline = time.monotonic() + 1
                        while not (root / "switch-started").exists() and time.monotonic() < deadline:
                            time.sleep(.01)
                        assert (root / "switch-started").exists(), "switch must start from STT"
                        for number in (4, 5):
                            reply = rpc(number, "tools/call", name="self.music.playback",
                                        arguments={"action": remote_action})
                            assert not reply["isError"]
                            if number == 4:
                                assert "稻香" in reply["content"][0]["text"]
                            else:
                                assert "无需重复播报" in reply["content"][0]["text"]
                            assert not (root / "switched").exists()
                        deadline = time.monotonic() + 2
                        while not (root / "switched").exists() and time.monotonic() < deadline:
                            time.sleep(.01)
                        assert (root / "switched").read_text().strip() == remote_action
                        receive("goodbye")
                    elif music_linked and query is None:
                        send_server_text(conn, {"type": "stt", "text": voice})
                        deadline = time.monotonic() + 2
                        while not (root / "stopped").exists() and time.monotonic() < deadline:
                            time.sleep(.01)
                        assert (root / "stopped").exists()
                        assert not (root / "playlist").exists()
                        send_server_text(conn, {"type": "goodbye"})
                    elif held_reply:
                        failed = held_reply in ("failed", "clarify-failed")
                        song = "不存在" if failed else "测试歌"
                        send_server_text(conn, {"type": "stt", "text": "播放" + song})
                        deadline = time.monotonic() + .8
                        while not (root / "searching").exists() and time.monotonic() < deadline:
                            time.sleep(.02)
                        assert (root / "searching").exists()
                        send_server_text(conn, {"type": "tts", "state": "start"})
                        if held_reply == "hosted-search":
                            send_server_text(conn, {"type": "tts", "state": "sentence_start",
                                                    "text": "% search_music..."})
                            verdict = "曲库里缺这首，换一首吧。"
                        elif held_reply.startswith("clarify-"):
                            verdict = "你是说播放什么吗？"
                        elif held_reply == "accepted":
                            verdict = "没有直接找到这首歌。"
                        else:
                            verdict = "没找到这首歌。"
                        send_server_text(conn, {"type": "tts", "state": "sentence_start", "text": verdict})
                        send_server_binary(conn, OpusCodec().encode_constant(24000, 1440, 900))
                        send_server_text(conn, {"type": "tts", "state": "stop"})
                        audio = root / "reply.raw"
                        time.sleep(.25)
                        assert not audio.exists(), "unconfirmed failure must not be voiced"
                        if local_music in ("notice", "tool-notice", "source-notice"):
                            expected = "没找到这首歌。" if failed else "正在为你播放《测试歌》。"
                            if local_music == "source-notice":
                                expected = "这首歌暂时播不了。"
                            if local_music != "notice":
                                reply = rpc(4,"tools/call",name="self.music.playback",
                                            arguments={"action":"play","query":song})
                                assert not reply["isError"] and expected == reply["content"][0]["text"], reply
                            else:
                                time.sleep(4.6)
                                reply = rpc(4,"tools/call",name="self.music.playback",
                                            arguments={"action":"play","query":song})
                                assert not reply["isError"] and expected == reply["content"][0]["text"], reply
                            # Another cloud response still claiming failure must be dropped.
                            if local_music == "notice": time.sleep(3)
                            if not failed:
                                send_server_text(conn, {"type":"tts","state":"start"})
                                send_server_text(conn, {"type":"tts","state":"sentence_start","text":"正在播放翻唱的《测试歌》给你听～"})
                                send_server_binary(conn, OpusCodec().encode_constant(24000,1440,400))
                                send_server_text(conn, {"type":"tts","state":"stop"})
                                time.sleep(.15)
                                assert not audio.exists()
                            send_server_text(conn, {"type":"tts","state":"start"})
                            if local_music == "source-notice":
                                sentence = "啊……这首歌暂时播不了耶……要不要试试其他歌？"
                            elif failed:
                                sentence = "找不到这首歌～。"
                            elif local_music == "notice":
                                sentence = "正在为你播放《测试歌》～"
                            else:
                                sentence = "正在播放原唱的《测试歌》给你听喔～"
                            send_server_text(conn, {"type":"tts","state":"sentence_start","text":sentence})
                            send_server_binary(conn, OpusCodec().encode_constant(24000,1440,900))
                            if not failed:
                                send_server_text(conn, {"type":"tts","state":"sentence_start","text":"不过没有找到完整版。"})
                                send_server_binary(conn, OpusCodec().encode_constant(24000,1440,400))
                            send_server_text(conn, {"type":"tts","state":"stop"})
                            if failed:
                                intent = receive("listen")
                                while intent["state"] != "start":
                                    intent = receive("listen")
                                assert audio.stat().st_size == 2880
                                send_server_text(conn, {"type":"goodbye"})
                            else:
                                receive("goodbye")
                                assert audio.stat().st_size == 2880
                        elif failed:
                            deadline = time.monotonic() + 3
                            if local_music:
                                time.sleep(1.1)
                                assert not audio.exists(), "local failure must discard the hosted reply too"
                            else:
                                while not audio.exists() and time.monotonic() < deadline:
                                    time.sleep(.02)
                                assert audio.read_bytes()
                            assert not (root / "playlist").exists()
                            assert receive("listen")["state"] == "start"
                            send_server_text(conn, {"type": "stt", "text": "播放测试歌"})
                        if local_music not in ("notice", "tool-notice", "source-notice"):
                            receive("goodbye")
                            assert (root / "playlist").read_text(encoding="utf-8").strip() == "测试歌"
                            if not failed:
                                assert not audio.exists(), "a successful start must discard the cloud failure"
                    elif final_missing:
                        send_server_text(conn, {"type": "stt", "text": "播放不存在"})
                        deadline = time.monotonic() + .8
                        while not (root / "searching").exists() and time.monotonic() < deadline:
                            time.sleep(.02)
                        assert (root / "searching").exists(), "search must start from STT"
                        reply = rpc(4, "tools/call", name="self.music.playback",
                                    arguments={"action": "play", "query": "不存在"})
                        assert reply["isError"]
                        assert "没找到这首歌" in reply["content"][0]["text"]
                        assert not (root / "playlist").exists()
                        time.sleep(2.75)
                        send_server_text(conn, {"type": "stt", "text": "播放测试歌"})
                        if direct_final:
                            # No hosted tool call or spoken result follows this local start.
                            conn.settimeout(1.8)
                        else:
                            followup = rpc(5, "tools/call", name="self.music.playback",
                                           arguments={"action": "play", "query": "测试歌"})
                            assert not followup["isError"], followup
                        receive("goodbye")
                        assert (root / "playlist").read_text(encoding="utf-8").strip() == "测试歌"
                    elif music_linked:
                        if not early:
                            assert rpc(4, "tools/call", name="self.music.playback",
                                       arguments={"action": "play", "query": "不存在"})["isError"]
                        if voice:
                            send_server_text(conn, {"type": "stt", "text": voice})
                            time.sleep(.20)
                            if early:
                                assert (root / "searching").exists(), "search must start straight from STT"
                            assert not (root / "playlist").exists(), "STT must not start playback before a tool call"
                            for number in (5, 6):
                                reply = rpc(number, "tools/call", name="self.music.playback",
                                            arguments={"action": remote_action,
                                                       "query": remote_query or correction or "云端改写的点歌"})
                                assert not reply["isError"]
                                if early:
                                    assert not (root / "playlist").exists(), "ack must precede completed search"
                        else:
                            assert not rpc(5, "tools/call", name="self.music.playback",
                                           arguments={"action": "play", "query": query})["isError"]
                        send_server_text(conn, {"type": "tts", "state": "start"})
                        send_server_text(conn, {"type": "tts", "state": "sentence_start", "text": "这就给你放。"})
                        send_server_binary(conn, OpusCodec().encode_constant(24000, 1440, 900))
                        send_server_text(conn, {"type": "tts", "state": "stop"})
                        receive("goodbye")
                        assert (root / "playlist").read_text(encoding="utf-8").strip() == query
                        assert (root / "reply.raw").stat().st_size == 2880
                    else:
                        send_server_text(conn, {"type": "goodbye"})
                assert process.wait(5) == 0
            finally:
                if process.poll() is None:
                    process.kill()


if __name__ == "__main__":
    for music, home, voice, query in (
        (False, True, None, ""), (True, False, None, "周杰伦的晴天"),
        (True, True, "播放歌曲周杰伦的晴天。", "周杰伦的晴天"),
        (True, True, "播放晴天", "晴天"),
        (True, True, "我要听周杰伦的歌", "周杰伦的歌"),
        (True, True, "来首周杰伦的歌", "周杰伦的歌"),
        (True, True, "随便播放点音乐", "音乐"),
        (True, True, "开点音乐", "音乐"),
        (True, True, "来点有助于睡眠的歌", "有助于睡眠的歌"),
        (True, True, "播放嗨歌", "嗨歌"),
        (True, True, "播放电视剧射雕英雄的主题曲", "电视剧射雕英雄的主题曲"),
        (True, True, "退出音乐播放。", None),
        (True, True, "不要放音乐了", None),
    ):
        with tempfile.TemporaryDirectory(prefix="lx06-local-mcp-") as work:
            run(Path(work), str(Path(sys.argv[1]).resolve()), music, home, voice, query)
    with tempfile.TemporaryDirectory(prefix="lx06-local-mcp-") as work:
        run(Path(work), str(Path(sys.argv[1]).resolve()), True, True,
            "我要听周杰伦的歌", "周杰伦的歌", early=True)
    with tempfile.TemporaryDirectory(prefix="lx06-local-mcp-") as work:
        run(Path(work), str(Path(sys.argv[1]).resolve()), True, True,
            "随机播放。", "随机播放", early=True, remote_action="mode", remote_query="shuffle")
    with tempfile.TemporaryDirectory(prefix="lx06-local-mcp-") as work:
        run(Path(work), str(Path(sys.argv[1]).resolve()), True, True,
            "我想听孙燕姿的意见", "孙燕姿的遇见", early=True, correction="播放孙燕姿的《遇见》")
    with tempfile.TemporaryDirectory(prefix="lx06-local-mcp-") as work:
        run(Path(work), str(Path(sys.argv[1]).resolve()), True, True,
            "我要听周杰伦的风", "周杰伦的枫", early=True, correction="播放周杰伦的《枫》")
    with tempfile.TemporaryDirectory(prefix="lx06-local-mcp-") as work:
        run(Path(work), str(Path(sys.argv[1]).resolve()), False, home_early=True)
    for voice, action in (("下一首", "next"), ("下一首歌", "next"), ("播放下一首歌", "next"),
                          ("换首歌", "next"), ("上一首歌", "previous"), ("播放上一首歌", "previous")):
        with tempfile.TemporaryDirectory(prefix="lx06-local-mcp-") as work:
            run(Path(work), str(Path(sys.argv[1]).resolve()), True,
                voice=voice, skip_title=True, remote_action=action)
    for direct in (False, True):
        with tempfile.TemporaryDirectory(prefix="lx06-local-mcp-") as work:
            run(Path(work), str(Path(sys.argv[1]).resolve()), True, final_missing=True, direct_final=direct)
    for outcome in ("accepted", "failed", "hosted-search", "clarify-accepted", "clarify-failed"):
        with tempfile.TemporaryDirectory(prefix="lx06-local-mcp-") as work:
            run(Path(work), str(Path(sys.argv[1]).resolve()), True, held_reply=outcome)
    for outcome in ("accepted", "failed"):
        with tempfile.TemporaryDirectory(prefix="lx06-local-mcp-") as work:
            run(Path(work), str(Path(sys.argv[1]).resolve()), True, held_reply=outcome, local_music=True)
    for mode, outcome in (("notice", "failed"), ("tool-notice", "accepted"), ("source-notice", "failed")):
        with tempfile.TemporaryDirectory(prefix="lx06-local-mcp-") as work:
            run(Path(work), str(Path(sys.argv[1]).resolve()), True, held_reply=outcome, local_music=mode)
    for action, query in (("next", ""), ("previous", ""), ("stop", ""),
                          ("mode", "single"), ("mode", "cancel")):
        for code, end_dialog in ((0, 0), (0, 1), (1, 1)):
            with tempfile.TemporaryDirectory(prefix="lx06-local-mcp-") as work:
                run(Path(work), str(Path(sys.argv[1]).resolve()), True, home_linked=False,
                    control_reply=(action, query, code, end_dialog))
    with tempfile.TemporaryDirectory(prefix="lx06-local-mcp-") as work:
        run(Path(work), str(Path(sys.argv[1]).resolve()), False, manual_turn=True)
    print("Multiple MCP providers and playlist handoff: PASS")
