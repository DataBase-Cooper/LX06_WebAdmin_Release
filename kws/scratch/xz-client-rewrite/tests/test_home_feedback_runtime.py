"""Local smart-home submission and the native reply share one turn."""
import base64
import hashlib
import json
import os
import select
import shlex
import socket
import subprocess
import sys
import tempfile
import threading
import time
import traceback
from pathlib import Path

from test_runtime_integration import OpusCodec, recv_client_frame, recv_exact, send_server_binary, send_server_text


def write_executable(path, source):
    path.write_text(source, encoding="utf-8")
    path.chmod(0o700)


def run(binary, voice_amplitude, require_ack=False, manual_fixture=None, ack_flow="late_audio",
        parallel=False):
    with tempfile.TemporaryDirectory(prefix="lx06-home-feedback-") as temporary:
        root = Path(temporary)
        (root / "mic.raw").write_bytes(bytes(1920 * 4))
        write_executable(root / "mijia_mcp.sh", """#!/bin/sh
# LX06-HOME-MCP: 1
""" + ("# LX06-HOME-MCP-ACK: 1\n" if require_ack else "") + (
    "# LX06-HOME-MCP-PARALLEL-ACK: 1\n" if parallel else "") + """
test "$1" = --home-mcp-action || exit 2
if test "$2:$3" = query_status:书房暖气片; then
    test ! -e play-1-drained || exit 3
    printf '%s\n' "$3" >> calls
    printf '{"code":1,"status":"offline","message":"书房暖气片离线。"}\n'
    exit 0
fi
if test "$2:$3" = query_temperature:客厅; then
    printf '%s\\n' "$3" >> calls
    sleep .35
    : > reading-ready
    printf '{"code":0,"status":"confirmed","value":24.5,"unit":"°C","message":"客厅室温 24.5 摄氏度。"}\\n'
    exit 0
fi
test "$2" = off || exit 2
printf '%s\\n' "$3" >> calls
case "$3" in
    书桌灯) printf '{"code":0,"status":"confirmed","message":"设备已确认关闭。"}\\n';;
    床头灯) printf '{"code":0}\\n';;
    坏灯) printf '{"code":1,"status":"offline","message":"设备离线。"}\\n';;
    *) exit 2;;
esac
""")
        if manual_fixture:
            source = manual_fixture.script.read_text(encoding="utf-8")
            # These cases exercise the legacy completed-result contract for
            # manual script bindings, including cancellation before dispatch.
            source = source.replace("# LX06-HOME-MCP-ASYNC-RECEIPT: 1\n", "", 1)
            source = source.replace("# LX06-HOME-MCP-MIXED: 1\n", "", 1)
            if not parallel:
                source = source.replace("# LX06-HOME-MCP-PARALLEL-ACK: 1\n", "", 1)
            source = source.replace("\nset -e\n", f"\nPATH={shlex.quote(str(manual_fixture.root))}:/usr/bin:/bin; export PATH\nset -e\n", 1)
            write_executable(root / "mijia_mcp.sh", source)
            (root / "settings.json").write_bytes((manual_fixture.root / "settings.json").read_bytes())
        if require_ack:
            (root / "hold-first-player").touch()
        write_executable(root / "aplay", """#!/bin/sh
set -eu
n=1
while test -e "play-$n.raw"; do n=$((n + 1)); done
if test "$n" = 1 && test -e hold-first-player; then
    dd bs=2880 count=1 iflag=fullblock > "play-$n.raw" 2>/dev/null
    : > first-pcm-read
    while test ! -e release-first-player; do sleep .01; done
    cat >> "play-$n.raw"
else
cat > "play-$n.raw"
fi
sleep .15
: > "play-$n-drained"
""")
        errors = []
        with socket.socket() as listener:
            listener.bind(("127.0.0.1", 0))
            listener.listen(1)
            listener.settimeout(8)
            port = listener.getsockname()[1]

            def gateway():
                try:
                    conn, _ = listener.accept()
                    with conn:
                        conn.settimeout(8)
                        request = bytearray()
                        while not request.endswith(b"\r\n\r\n"):
                            request.extend(recv_exact(conn, 1))
                        key = next(line.split(b":", 1)[1].strip() for line in request.split(b"\r\n")
                                   if line.lower().startswith(b"sec-websocket-key:"))
                        accept = base64.b64encode(hashlib.sha1(
                            key + b"258EAFA5-E914-47DA-95CA-C5AB0DC85B11").digest())
                        conn.sendall(b"HTTP/1.1 101 Switching Protocols\r\nUpgrade: websocket\r\n"
                                     b"Connection: Upgrade\r\nSec-WebSocket-Accept: " + accept + b"\r\n\r\n")
                        opcode, message = recv_client_frame(conn)
                        assert opcode == 1 and json.loads(message)["features"]["mcp"]
                        send_server_text(conn, {
                            "type": "hello", "version": 1, "transport": "websocket", "session_id": "test-home",
                            "audio_params": {"format": "opus", "sample_rate": 24000, "channels": 1,
                                             "frame_duration": 60},
                        })

                        def wait_for_listen():
                            while True:
                                opcode, message = recv_client_frame(conn)
                                if opcode == 1:
                                    packet = json.loads(message)
                                    if packet["type"] == "listen" and packet["state"] == "start":
                                        return
                                    assert packet["type"] != "abort" and packet.get("state") != "detect"

                        def reply(text, amplitude=3000):
                            send_server_text(conn, {"type": "tts", "state": "start"})
                            send_server_text(conn, {"type": "tts", "state": "sentence_start", "text": text})
                            send_server_binary(conn, codec.encode_constant(24000, 1440, amplitude))
                            send_server_text(conn, {"type": "tts", "state": "stop"})

                        def request_tool(device, action, request_id=42):
                            send_server_text(conn, {"type": "mcp", "session_id": "test-home", "payload": {
                                "jsonrpc": "2.0", "id": request_id, "method": "tools/call", "params": {
                                    "name": "self.smart_home.control",
                                    "arguments": {"action": action, "device": device},
                                },
                            }})

                        def receive_result(accepted, expected, ready_file=None, request_id=42):
                            while True:
                                opcode, message = recv_client_frame(conn)
                                if opcode == 1:
                                    packet = json.loads(message)
                                    if manual_fixture and packet.get("type") == "listen" and packet.get("state") == "start":
                                        continue
                                    assert packet["type"] == "mcp", packet
                                    assert packet["payload"]["id"] == request_id, packet
                                    result = packet["payload"]["result"]
                                    assert result["isError"] is not accepted, result
                                    assert expected in result["content"][0]["text"], result
                                    if ready_file:
                                        assert (root / ready_file).exists()
                                    break

                        def tool_result(device, accepted, expected, action="off", ready_file=None):
                            request_tool(device, action)
                            receive_result(accepted, expected, ready_file)

                        codec = OpusCodec()
                        wait_for_listen()
                        if manual_fixture:
                            calls = root / "manual-calls"
                            if parallel:
                                # Cancel before audible PCM releases the bound script.
                                send_server_text(conn, {"type": "stt", "text": "打开玻璃门。"})
                                request_tool("玻璃门", "on", 50)
                                time.sleep(.15)
                                assert not calls.exists()
                                send_server_text(conn, {"type": "stt", "text": "停一下"})
                                while True:
                                    opcode, message = recv_client_frame(conn)
                                    if opcode == 1:
                                        packet = json.loads(message)
                                        assert packet.get("type") != "mcp", packet
                                        if packet.get("type") == "abort":
                                            break
                                assert not calls.exists()
                            for n, (spoken, registered) in enumerate((("玻璃门", "玻璃门"), ("小区的门", "小区门"))):
                                send_server_text(conn, {"type": "stt", "text": "帮我打开" + spoken + "。"})
                                send_server_text(conn, {"type": "tts", "state": "start"})
                                send_server_text(conn, {"type": "tts", "state": "sentence_start",
                                                        "text": ("好的，我帮你打开" + spoken + "。") if not n else "好的。"})
                                send_server_binary(conn, codec.encode_constant(24000, 1440, voice_amplitude))
                                time.sleep(.15)
                                assert len(calls.read_text().splitlines() if calls.exists() else []) == n
                                send_server_text(conn, {"type": "tts", "state": "sentence_start",
                                                        "text": "% self.smart_home.control..."})
                                request_tool(spoken, "on", 51 + n)
                                request_tool(spoken, "on", 51 + n)  # duplicate request, same utterance
                                receive_result(True, "模拟命令已受理", f"play-{2*n+1}-drained", 51 + n)
                                assert calls.read_text().splitlines()[-1] == registered
                                send_server_text(conn, {"type": "tts", "state": "sentence_start",
                                                        "text": "已经把开门请求发过去了。"})
                                send_server_binary(conn, codec.encode_constant(24000, 1440, -voice_amplitude))
                                send_server_text(conn, {"type": "tts", "state": "stop"})
                                if parallel:
                                    # Realtime listening may continue without a new WS start.
                                    until = time.monotonic() + 2
                                    while not (root / f"play-{2*n+2}-drained").exists():
                                        assert time.monotonic() < until, "result audio did not drain"
                                        time.sleep(.01)
                                    time.sleep(.05)
                                else:
                                    wait_for_listen()
                            if parallel:
                                assert calls.read_text().splitlines() == ["玻璃门", "小区门"]
                                send_server_text(conn, {"type": "goodbye"})
                                return
                            time.sleep(1.25)
                            send_server_text(conn, {"type": "stt", "text": "打开玻璃门。"})
                            request_tool("玻璃门", "on", 71)
                            request_tool("玻璃门", "on", 71)
                            request_tool("玻璃门", "on", 73)
                            request_tool("小区门", "on", 72)
                            receive_result(False, "本轮已经有一个设备请求", request_id=72)
                            assert calls.read_text().splitlines() == ["玻璃门", "小区门"]
                            receive_result(True, "模拟命令已受理", request_id=71)
                            receive_result(True, "模拟命令已受理", request_id=73)
                            send_server_text(conn, {"type": "goodbye"})
                            return
                        if require_ack:
                            send_server_text(conn, {"type": "stt", "text": "书房暖气片现在是什么状态？"})
                            if ack_flow == "unmarked_audio":
                                send_server_text(conn, {"type": "tts", "state": "start"})
                                send_server_text(conn, {"type": "tts", "state": "sentence_start",
                                                        "text": "我来看看暖气片现在的状态。"})
                                send_server_binary(conn, codec.encode_constant(24000, 1440, voice_amplitude))
                            request_tool("书房暖气片", "query_status")
                            if ack_flow != "unmarked_audio" and parallel:
                                deadline = time.monotonic() + .7
                                while not (root / "calls").exists():
                                    assert time.monotonic() < deadline, "configured worker waited for audio"
                                    time.sleep(.01)
                                assert not (root / "first-pcm-read").exists()
                                request_tool("书房暖气片", "query_status")
                            elif ack_flow != "unmarked_audio":
                                time.sleep(.18)
                                assert not (root / "calls").exists()
                            if ack_flow == "tool_only":
                                start = time.monotonic()
                                receive_result(False, "书房暖气片离线")
                                assert time.monotonic() - start < 2
                                (root / "release-first-player").touch()
                                reply("书房暖气片现在离线了。", -voice_amplitude)
                                wait_for_listen()
                                send_server_text(conn, {"type": "goodbye"})
                                return
                            elif ack_flow in ("late_audio", "stalled_player"):
                                reply("我帮你查一下。", voice_amplitude)
                            deadline = time.monotonic() + 2
                            while not ((root / "first-pcm-read").exists() and (root / "calls").exists()):
                                assert time.monotonic() < deadline, "action did not start during playback"
                                time.sleep(.01)
                            assert any((root / "play-1.raw").read_bytes())
                            assert not (root / "play-1-drained").exists()
                            if ack_flow == "stalled_player":
                                receive_result(False, "书房暖气片离线")
                                assert not (root / "play-1-drained").exists()
                                send_server_binary(conn, codec.encode_constant(24000, 1440, voice_amplitude))
                                send_server_text(conn, {"type": "tts", "state": "stop"})
                                reply("书房暖气片现在离线了。", -voice_amplitude)
                                wait_for_listen()
                                send_server_text(conn, {"type": "goodbye"})
                                return
                            guard_until = time.monotonic() + .12
                            while time.monotonic() < guard_until and select.select(
                                    [conn], [], [], max(0, guard_until - time.monotonic()))[0]:
                                opcode, message = recv_client_frame(conn)
                                if opcode == 1:
                                    packet = json.loads(message)
                                    assert packet["type"] != "mcp", ("reply before playback drain", packet)
                            (root / "release-first-player").touch()
                            receive_result(False, "书房暖气片离线", "play-1-drained")
                            if ack_flow == "unmarked_audio":
                                send_server_text(conn, {"type": "tts", "state": "stop"})
                                wait_for_listen()
                            reply("书房暖气片现在离线了。", -voice_amplitude)
                            wait_for_listen()
                            send_server_text(conn, {"type": "goodbye"})
                            return
                        send_server_text(conn, {"type": "stt", "text": "关闭书桌的灯。"})
                        end = time.monotonic() + 1
                        while time.monotonic() < end:
                            if (root / "calls").exists():
                                break
                            time.sleep(.01)
                        assert (root / "calls").read_text().splitlines() == ["书桌灯"]
                        tool_result("书桌灯", True, "设备已确认关闭")
                        reply("已经帮你关掉书桌灯啦。", voice_amplitude)
                        wait_for_listen()
                        time.sleep(.3)
                        send_server_text(conn, {"type": "stt", "text": "把床头灯关了。"})
                        tool_result("床头灯", True, "执行结果未返回")
                        # The gateway can choose different words and cadence
                        # on every turn, even when using the same voice.
                        reply("小爱接到了指令，还没返回结果。", -voice_amplitude)
                        wait_for_listen()
                        time.sleep(.3)
                        send_server_text(conn, {"type": "stt", "text": "把坏灯关了。"})
                        tool_result("坏灯", False, "设备离线")
                        reply("这次没有提交成功。")
                        wait_for_listen()
                        time.sleep(.3)
                        send_server_text(conn, {"type": "stt", "text": "客厅现在多少度？"})
                        reply("我帮你查一下。", -voice_amplitude)
                        wait_for_listen()
                        assert not (root / "reading-ready").exists()
                        tool_result("客厅", True, "客厅室温 24.5 摄氏度", "query_temperature", "reading-ready")
                        reply("客厅现在二十四点五度。", voice_amplitude)
                        wait_for_listen()
                        send_server_text(conn, {"type": "stt", "text": "今天星期几？"})
                        reply("普通对话依然有声音")
                        wait_for_listen()
                        send_server_text(conn, {"type": "goodbye"})
                except Exception:
                    errors.append(traceback.format_exc())

            thread = threading.Thread(target=gateway, daemon=True)
            thread.start()
            env = {**os.environ, "XZ_WS_URL": f"ws://127.0.0.1:{port}/ws",
                   "XZ_DEVICE_ID": "02:00:00:00:00:01", "XZ_CLIENT_ID": "test-home-client",
                   "XZ_ACCESS_TOKEN": "test-only-token", "XZ_MIC_FIFO": "mic.raw",
                   "XZ_APLAY": str(root / "aplay"), "XZ_TIMELINE_FILE": "-", "XZ_WAKE_TEXT": "",
                   "XZ_TALK_LOG": "talk", "XZ_HOME_MCP": "1", "XZ_HOME_MCP_SCRIPT": "mijia_mcp.sh",
                   "XZ_PLAYBACK_TAIL_MUTE_MS": "15"}
            if parallel:
                env.pop("XZ_HOME_MCP")
                env.pop("XZ_HOME_MCP_SCRIPT")
                env["XZ_MCP_SCRIPTS"] = json.dumps([{"fields": {"script": "mijia_mcp.sh"}}])
                if manual_fixture:
                    env["XZ_INTERRUPT_TEXT"] = "停一下"
            else:
                env.pop("XZ_MCP_SCRIPTS", None)
            process = subprocess.run([str(binary)], cwd=root, env=env, capture_output=True, text=True, timeout=20)
            thread.join(3)
        assert not errors and not thread.is_alive(), (errors, process.stderr)
        assert process.returncode == 0, process.stdout + process.stderr
        if manual_fixture:
            expected_calls = ["玻璃门", "小区门"] if parallel else ["玻璃门", "小区门", "玻璃门"]
            assert (root / "manual-calls").read_text().splitlines() == expected_calls
            events = [line for line in (process.stdout + process.stderr).splitlines() if "event=HOME_MCP_" in line]
            if parallel:
                assert sum("event=HOME_MCP_RESULT_SENT" in line for line in events) == 2, events
                return
            assert sum("event=HOME_MCP_ACK_UNAVAILABLE" in line for line in events) == 1, events
            assert sum("event=HOME_MCP_ACTION_RESULT" in line for line in events) == 3, events
            return
        if require_ack:
            assert (root / "calls").read_text().splitlines() == ["书房暖气片"]
            trace = process.stdout + process.stderr
            if ack_flow == "tool_only":
                assert "event=HOME_MCP_ACK_UNAVAILABLE" in trace
                assert "event=HOME_MCP_ACK_STARTED" not in trace
                assert "书房暖气片现在离线了。" in (root / "talk").read_text()
                return
            if ack_flow == "stalled_player":
                assert "event=HOME_MCP_ACK_PLAYED" not in trace, trace
                assert trace.index("event=HOME_MCP_ACK_AUDIO_TIMEOUT") < trace.index("event=HOME_MCP_RESULT_SENT")
                assert "event=CANCELED_TTS_STOP_IGNORED" in trace, trace
            else:
                assert trace.index("event=HOME_MCP_ACK_STARTED") < trace.index("event=HOME_MCP_ACK_PLAYED")
            players = sorted(root.glob("play-*.raw"))
            assert [p.name for p in players] == ["play-1.raw", "play-2.raw"], trace
            first, second = (p.read_bytes() for p in players)
            assert len(first) >= 2880 and any(first[:2880]) and not any(first[2880:]), trace
            assert len(second) == 2880 and any(second) and second != first[:2880], trace
            log = (root / "talk").read_text()
            ack = "我来看看暖气片现在的状态。" if ack_flow == "unmarked_audio" else "我帮你查一下。"
            assert log.index(ack) < log.index("书房暖气片现在离线了。")
            return
        assert (root / "calls").read_text().splitlines() == ["书桌灯", "床头灯", "坏灯", "客厅"]
        assert "event=HOME_MCP_VOICE_SUBMITTED" in process.stderr + process.stdout
        assert (root / "play-1.raw").read_bytes() != (root / "play-2.raw").read_bytes()
        for number in (1, 2, 3, 4):
            assert len((root / f"play-{number}.raw").read_bytes()) == 2880
        log = (root / "talk").read_text()
        assert all(text in log for text in ("已经帮你关掉书桌灯啦。", "这次没有提交成功。", "我帮你查一下。", "客厅现在二十四点五度。", "普通对话依然有声音"))
        assert log.index("我帮你查一下。") < log.index("客厅现在二十四点五度。")
        return (root / "play-1.raw").read_bytes()


if __name__ == "__main__":
    binary = Path(sys.argv[1]).resolve()
    # Two connections can reuse the server's session ID with different voices.
    assert run(binary, 1000) != run(binary, -2000)
    run(binary, 2000, require_ack=True)
    run(binary, 2000, require_ack=True, ack_flow="tool_only")
    run(binary, 2000, require_ack=True, ack_flow="unmarked_audio")
    for flow in ("late_audio", "unmarked_audio", "tool_only", "stalled_player"):
        run(binary, 2000, require_ack=True, ack_flow=flow, parallel=True)
    sys.path.insert(0, str(Path(__file__).resolve().parents[3] / "lx06-installer/tests"))
    from test_mijia_mcp import ManualDevicesTest
    fixture = ManualDevicesTest()
    try:
        fixture.setUp()
        write_executable(fixture.root / "apps/open-door.sh", """#!/bin/sh
# LX06-HOME-DEVICE-ACTION: 1
# LX06-RUN: root
test "$1:$2:$4" = --home-device-action:on: || exit 2
printf '%s\\n' "$3" >> manual-calls
printf '%s\\n' '{"code":0,"status":"accepted","message":"模拟命令已受理。"}'
""")
        rows = [{"id": f"fake_{n}", "fields": {"name": name, "target": "open-door.sh", "kind": "打开"}}
                for n, name in enumerate(("玻璃门", "小区门"))]
        fixture.invoke("--web-action", "save", payload=json.dumps({"values": {"manual_devices": json.dumps(rows)}}))
        run(binary, 2000, manual_fixture=fixture)
        run(binary, 2000, manual_fixture=fixture, parallel=True)
    finally:
        fixture.doCleanups()
    print("smart home native reply runtime: PASS")
