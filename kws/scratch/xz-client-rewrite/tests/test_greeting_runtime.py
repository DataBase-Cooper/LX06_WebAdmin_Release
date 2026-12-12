"""Exercise real C/Opus greeting code against a local fake Xiaozhi gateway."""
from contextlib import contextmanager, nullcontext
import base64
import hashlib
import io
import json
import math
import os
from pathlib import Path
import socket
import select
import struct
import subprocess
import sys
import tempfile
import threading
import time
import wave as wavfile

from test_runtime_integration import OpusCodec, recv_client_frame, recv_exact, send_server_binary, send_server_text
from test_dual_barge import SpeakerASR


BINARY = Path(sys.argv[1]).resolve()
HELLO = dict(type="hello", version=1, transport="websocket", session_id="greeting-test",
             audio_params=dict(format="opus", sample_rate=16000, channels=1, frame_duration=60))


def receive_text(sock):
    opcode, data = recv_client_frame(sock)
    assert opcode == 1, opcode
    return json.loads(data)


@contextmanager
def gateway(*handlers):
    with socket.socket() as listener:
        listener.bind(("127.0.0.1", 0))
        listener.listen(1)
        listener.settimeout(9)
        errors = []

        def serve():
            try:
                for handler in handlers:
                    conn, _ = listener.accept()
                    with conn:
                        conn.settimeout(9)
                        headers = bytearray()
                        while not headers.endswith(b"\r\n\r\n"):
                            headers.extend(recv_exact(conn, 1))
                        assert b"Authorization: Bearer simulated" in headers
                        key = next(line.split(b":", 1)[1].strip()
                                   for line in headers.split(b"\r\n")
                                   if line.lower().startswith(b"sec-websocket-key:"))
                        accept = base64.b64encode(hashlib.sha1(
                            key + b"258EAFA5-E914-47DA-95CA-C5AB0DC85B11").digest())
                        conn.sendall(b"HTTP/1.1 101 Switching Protocols\r\nUpgrade: websocket\r\n"
                                     b"Connection: Upgrade\r\nSec-WebSocket-Accept: " + accept + b"\r\n\r\n")
                        assert receive_text(conn)["type"] == "hello"
                        handler(conn)
            except Exception as error:
                errors.append(error)

        thread = threading.Thread(target=serve, daemon=True)
        thread.start()
        yield f"ws://127.0.0.1:{listener.getsockname()[1]}/"
        thread.join(10)
        assert not thread.is_alive() and not errors, errors


def wave(frequency, amplitude):
    return [int(amplitude * math.sin(2 * math.pi * frequency * t / 16000)) for t in range(960)]


def configured(rows):
    return json.dumps([dict(id=f"row_{i}",fields=dict(text=text)) for i,text in enumerate(rows)])


def env(directory, url, rows):
    return dict(os.environ, XZ_HOME=str(directory), XZ_WS_URL=url, XZ_DEVICE_ID="02:00:00:00:00:01",
                XZ_CLIENT_ID="greeting-test-client", XZ_ACCESS_TOKEN="simulated", XZ_WAKE_GREETINGS=configured(rows),
                XZ_TALK_LOG="0", XZ_IDLE_TIMEOUT_MS="8000", XZ_TIMELINE_FILE="stderr")


def run(args, settings, **kwargs):
    return subprocess.run([str(BINARY),*args], env=settings, capture_output=True, timeout=24, **kwargs)


codec=OpusCodec()
greeting_packet=codec.encode_pcm(16000,wave(650,2200))
other_voice=codec.encode_pcm(16000,wave(990,4200))


def synth(expected, packet, transcript=None, aborted=False, prefix="请只说："):
    def handle(conn):
        send_server_text(conn, HELLO)
        start=receive_text(conn)
        assert start["state"]=="start" and start["mode"]=="auto"
        request=receive_text(conn)
        assert request["state"]=="detect" and request["text"]==f"{prefix}{expected}", request
        send_server_text(conn, dict(type="tts",state="start"))
        send_server_text(conn, dict(type="tts",state="sentence_start",
                                    text=expected if transcript is None else transcript))
        for _ in range(15):
            send_server_binary(conn,packet)
        send_server_text(conn, dict(type="abort") if aborted else dict(type="tts",state="stop"))
    return handle


def cache_key(directory, url, text):
    key=hashlib.sha256(f"XZG2\n{url}\n02:00:00:00:00:01\ngreeting-test-client\n{text}".encode()).hexdigest()
    return directory/"greetings"/key


def put_fixture(directory, url, text="我在"):
    file=cache_key(directory,url,text)
    file.parent.mkdir(mode=0o700,exist_ok=True)
    file.write_bytes(b"XZG1\x10"+(len(greeting_packet).to_bytes(2,"big")+greeting_packet)*24)
    file.chmod(0o600)
    return file


def test_generator(directory):
    with gateway(synth("我在",greeting_packet,"我在。"),synth("你说",other_voice)) as url:
        settings=env(directory,url,["我在","你说"])
        generated=run(["--greeting-update"],settings,umask=0o777)
        assert generated.returncode==0 and b"2/2" in generated.stdout,generated
        first=cache_key(directory,url,"我在")
        second=cache_key(directory,url,"你说")
        assert first.parent.stat().st_mode & 0o777 == 0o700
        assert all(file.stat().st_mode & 0o777 == 0o600 for file in (first,second,first.parent/".lock"))
        assert greeting_packet in first.read_bytes() and other_voice in second.read_bytes()
        original=first.read_bytes()
        played, program=player(directory)
        preview=run(["--greeting-preview",configured(["你说"])],dict(
            settings,XZ_APLAY=str(program),XZ_TEST_PLAY_FILE=str(played),
            XZ_TEST_PLAY_STARTED=str(directory/"started")))
        assert preview.returncode==0 and played.stat().st_size==15*1920,preview.stderr
        saved_row=json.loads(settings["XZ_WAKE_GREETINGS"])[1]
        browser=run(["--greeting-wav",json.dumps([saved_row])],settings)
        assert browser.returncode==0
        with wavfile.open(io.BytesIO(browser.stdout)) as decoded:
            assert decoded.getframerate()==16000
            assert decoded.readframes(decoded.getnframes())==played.read_bytes()
        assert run(["--greeting-wav",configured(["你说"])],settings).returncode==3
        missing_audio=dict(settings,XZ_WAKE_GREETINGS=configured(["还没有音频"]))
        assert run(["--greeting-wav",configured(["还没有音频"])],missing_audio).returncode==4
    # Disconnect the mock gateway to prove an ordinary save reuses exact clips.
    reused=run(["--greeting-update"],settings)
    assert reused.returncode==0 and b"2/2" in reused.stdout and first.read_bytes()==original
    with gateway(synth("我在",other_voice,"我在这儿。"),
                 synth("你说",other_voice,aborted=True)) as url:
        settings=env(directory,url,["我在","你说"])
        old=put_fixture(directory,url,"你说")
        old_contents=old.read_bytes()
        refreshed=run(["--greeting-refresh"],settings)
        assert refreshed.returncode==1 and b"2/2" in refreshed.stdout,refreshed
        assert other_voice in cache_key(directory,url,"我在").read_bytes()
        assert old.read_bytes()==old_contents
        status=run(["--greeting-status"],settings)
        assert status.returncode==0 and b"2/2" in status.stdout
        emptied=run(["--greeting-update"],dict(settings,XZ_WAKE_GREETINGS="[]"))
        assert emptied.returncode==0 and not list((directory/"greetings").glob("[a-f0-9]*"))


def test_cache_permissions(directory):
    cache=directory/"greetings"
    cache.mkdir(mode=0o500)
    settings=env(directory,"ws://127.0.0.1:1",["你好"])
    blocked=run(["--greeting-update"],settings)
    assert blocked.returncode==1 and "缓存目录不可写" in blocked.stdout.decode(),blocked
    assert not list(cache.iterdir())
    cache.chmod(0o700)
    lock=cache/".lock"
    lock.mkdir()
    blocked=run(["--greeting-update"],settings)
    assert blocked.returncode==1 and "无法写入问候音频缓存" in blocked.stdout.decode(),blocked
    assert not (cache/".pending").exists()


def player(directory):
    output=directory/"playback.raw"
    program=directory/"aplay"
    program.write_text('#!/bin/sh\nprintf x >> "$XZ_TEST_PLAY_STARTED"\n'
                       'cat >> "$XZ_TEST_PLAY_FILE"\nexec sleep "${XZ_TEST_PLAY_DELAY:-0}"\n')
    program.chmod(0o700)
    return output,program


def test_delayed(directory, local=True, retry=False):
    played, program=player(directory)
    mic=directory/"microphone"
    os.mkfifo(mic)
    playback_start=directory/"started"
    token_script=directory/"token"
    token_script.write_text('#!/bin/sh\nsleep 0.7\nprintf simulated\n')
    observed=[]

    def handle(conn):
        if local:
            assert playback_start.exists() and played.stat().st_size>0, "token or hello blocked local reply"
            assert not select.select([conn],[],[],5)[0], "audio escaped before the server hello"
        send_server_text(conn, HELLO)
        if not local:
            assert receive_text(conn)["state"]=="detect"
        initial=receive_text(conn)
        assert initial["state"]=="start" and initial["mode"]==("manual" if local else "auto")
        while True:
            opcode, packet=recv_client_frame(conn)
            if not local:
                assert opcode==2 and packet
                break
            if opcode==2: observed.append(codec.decode_rms(packet,16000,960))
            elif json.loads(packet)["state"]=="stop": break
            else: raise AssertionError(packet)
        conn.sendall(b"\x88\x00")

    def decline(conn):
        # A closed first handshake must never have received cached audio.
        assert not select.select([conn],[],[],.25)[0]

    handlers=(decline,handle) if retry else (handle,)
    with gateway(*handlers) as url:
        if local: put_fixture(directory,url)
        settings=dict(env(directory,url,["我在"] if local else []),
                      XZ_APLAY=str(program), XZ_TEST_PLAY_FILE=str(played),XZ_TEST_PLAY_STARTED=str(playback_start),
                      XZ_TEST_PLAY_DELAY="1.6",XZ_ACCESS_TOKEN="",XZ_TOKEN_SCRIPT=str(token_script),XZ_MIC_FIFO=str(mic))

        def feed():
            try:
                with mic.open("wb",buffering=0) as stream:
                    for frequency,power,count in ((0,0,4),(340,3600,5),(440,6200,7),(0,0,14)):
                        packet=struct.pack("<960h",*wave(frequency,power))
                        for _ in range(count):
                            stream.write(packet)
                            time.sleep(.060)
            except BrokenPipeError:
                pass

        microphone=threading.Thread(target=feed,daemon=True)
        microphone.start()
        result=run([],settings)
        microphone.join(2)
        assert result.returncode==0,result.stderr.decode()
    if local:
        assert b"LOCAL_GREETING_LISTEN_STOP" in result.stderr and b"WAKE_DETECT" not in result.stderr
        assert b"interrupted=1" in result.stderr,result.stderr
        assert sum(1500<r<3500 for r in observed)>=3,observed
        assert sum(r>3500 for r in observed)>=5,observed
        assert len(observed)<35,observed
        assert playback_start.read_text()=="x"
        if retry: assert b"HELLO_RETRY" in result.stderr
    else:
        assert b"WAKE_DETECT" in result.stderr and not played.exists()


def test_rejected_connection(directory):
    output,program=player(directory)
    mic=directory/"microphone"
    mic.write_bytes(b"")
    play_started=directory/"started"
    with socket.socket() as dead:
        dead.bind(("127.0.0.1",0))
        url=f"ws://127.0.0.1:{dead.getsockname()[1]}/"
        put_fixture(directory,url)
        result=run([],dict(env(directory,url,["我在"]),XZ_APLAY=str(program),XZ_MIC_FIFO=str(mic),
                           XZ_TEST_PLAY_FILE=str(output),XZ_TEST_PLAY_STARTED=str(play_started)))
    assert result.returncode==3 and b"reason=connection" in result.stderr,result
    assert output.stat().st_size>=100000


def test_overflow(directory):
    output,program=player(directory)
    mic=directory/"microphone"
    os.mkfifo(mic)
    spoken=struct.pack("<960h",*wave(340,4500))

    def handle(conn):
        time.sleep(1.8)
        send_server_text(conn,HELLO)
        opcode,_=recv_client_frame(conn)
        assert opcode==8, "a partial instruction must stay local on overflow"

    with gateway(handle) as url:
        put_fixture(directory,url)
        settings=dict(env(directory,url,["我在"]),XZ_APLAY=str(program),XZ_MIC_FIFO=str(mic),
                      XZ_TEST_PLAY_FILE=str(output),XZ_TEST_PLAY_STARTED=str(directory/"started"))

        def feed():
            try:
                with mic.open("wb",buffering=0) as stream:
                    time.sleep(.45)
                    for _ in range(290): stream.write(spoken)
            except BrokenPipeError:
                pass
        mic_thread=threading.Thread(target=feed,daemon=True)
        mic_thread.start()
        result=run([],settings)
        mic_thread.join(2)
        assert result.returncode==12 and b"reason=buffer" in result.stderr,result
    assert output.stat().st_size>=100000


def test_listen_first_with_missing_audio(directory):
    output,program=player(directory)
    mic=directory/"microphone"
    os.mkfifo(mic)
    playing=directory/"started"
    spoken=struct.pack("<960h",*wave(380,4400))

    def handle(conn):
        send_server_text(conn,HELLO)
        assert receive_text(conn)["state"]=="start","configured greeting must omit cloud wake/detect"
        send_server_text(conn,dict(type="tts",state="start"))
        send_server_binary(conn,greeting_packet)
        send_server_text(conn,dict(type="tts",state="stop"))
        assert not playing.exists()
        voiced = 0
        while voiced < 5:
            opcode,packet=recv_client_frame(conn)
            assert opcode==2
            if codec.decode_rms(packet,16000,960)>1000: voiced += 1
        send_server_text(conn,dict(type="tts",state="start"))
        for _ in range(4):send_server_binary(conn,other_voice)
        send_server_text(conn,dict(type="tts",state="stop"))
        time.sleep(.2)
        conn.sendall(b"\x88\x00")

    with gateway(handle) as url:
        settings=dict(env(directory,url,["我在"]),XZ_APLAY=str(program),XZ_MIC_FIFO=str(mic),
                      XZ_TEST_PLAY_FILE=str(output),XZ_TEST_PLAY_STARTED=str(playing))

        def feed():
            try:
                with mic.open("wb",buffering=0) as stream:
                    time.sleep(.4)
                    for _ in range(10):
                        stream.write(spoken)
                        time.sleep(.06)
            except BrokenPipeError:
                pass
        mic_thread=threading.Thread(target=feed,daemon=True)
        mic_thread.start()
        result=run([],settings)
        mic_thread.join(2)
        assert result.returncode==0,result.stderr
    assert b"LOCAL_GREETING_SERVER_PROMPT_IGNORED" in result.stderr
    assert b"WAKE_DETECT" not in result.stderr and playing.read_text()=="x",result.stderr


def test_long_greeting(directory):
    output=directory/'played.raw'
    program=directory/'slow-aplay'
    program.write_text(
        '#!/usr/bin/env python3\n'
        'import os, sys, time\n'
        'time.sleep(.3)\n'
        'with open(os.environ["XZ_TEST_PLAY_FILE"], "wb") as clip:\n'
        '    while data := sys.stdin.buffer.read(960):\n'
        '        clip.write(data)\n'
        '        time.sleep(.020)\n'
    )
    program.chmod(0o700)
    mic=directory/'silence'
    mic.write_bytes(b'')
    rate=24000
    samples=[int(2100*math.sin(2*math.pi*650*t/rate)) for t in range(1440)]
    packet=codec.encode_pcm(rate,samples)
    count=125
    def handle(conn):
        send_server_text(conn, HELLO)
        assert receive_text(conn)['state']=='start'
        conn.sendall(b"\x88\x00")
    with gateway(handle) as url:
        file=cache_key(directory,url,'很长的问候测试')
        file.parent.mkdir(mode=0o700)
        file.write_bytes(b'XZG1\x18'+(len(packet).to_bytes(2,'big')+packet)*count)
        file.chmod(0o600)
        result=run([],dict(env(directory,url,['很长的问候测试']),XZ_APLAY=str(program),
                           XZ_TEST_PLAY_FILE=str(output),XZ_MIC_FIFO=str(mic)))
    assert result.returncode==0 and b'LOCAL_GREETING_PLAYBACK_ERROR' not in result.stderr,result.stderr
    assert b'played=1' in result.stderr and output.stat().st_size==count*1440*2,result.stderr


def test_manual_wake_without_transcript(directory):
    output, program = player(directory)
    mic = directory / "microphone"
    os.mkfifo(mic)
    spoken = struct.pack("<960h", *wave(380, 4400))
    silence = bytes(len(spoken))
    observed = {}

    def handle(conn):
        # Cache an utterance and its silence before the handshake completes.
        time.sleep(1.9)
        send_server_text(conn, HELLO)
        assert receive_text(conn)["mode"] == "manual"
        listen_at = time.monotonic()
        while True:
            opcode, packet = recv_client_frame(conn)
            if opcode == 1:
                assert json.loads(packet)["state"] == "stop"
                break
            assert opcode == 2
        observed["listening"] = time.monotonic() - listen_at
        stopped_at = time.monotonic()
        conn.settimeout(11)
        assert recv_client_frame(conn) == (8, b"")
        observed["waiting"] = time.monotonic() - stopped_at

    with gateway(handle) as url:
        put_fixture(directory, url)
        settings = dict(env(directory, url, ["我在"]), XZ_APLAY=str(program), XZ_MIC_FIFO=str(mic),
                        XZ_TEST_PLAY_FILE=str(output), XZ_TEST_PLAY_STARTED=str(directory/"started"),
                        XZ_LISTEN_PAUSE_MS="1200", XZ_IDLE_TIMEOUT_MS="20000")

        def feed():
            try:
                with mic.open("wb", buffering=0) as stream:
                    for idx in range(200):
                        stream.write(spoken if 5 <= idx < 11 else silence)
                        time.sleep(.06)
            except BrokenPipeError:
                pass

        microphone = threading.Thread(target=feed, daemon=True)
        microphone.start()
        result = run([], settings)
        microphone.join(2)
        assert result.returncode == 17 and b"TURN_TRANSCRIPT_TIMEOUT" in result.stderr, result.stderr
    assert b"LOCAL_GREETING_REPLAY" in result.stderr, result.stderr
    assert observed["listening"] >= .48 and 7.8 <= observed["waiting"] < 10, observed


def test_manual_first_voice(directory, strong, greeting_echo=False, music=False):
    output, program = player(directory)
    mic = directory / "microphone"
    os.mkfifo(mic)
    silence = bytes(1920)
    weak = struct.pack("<960h", *wave(380, 430))
    normal = struct.pack("<960h", *wave(430, 4200))
    listening = threading.Event()
    request_sent = threading.Event()

    def handle(conn):
        send_server_text(conn, HELLO)
        assert receive_text(conn)["state"] == "start"
        send_server_text(conn, dict(type="stt", text="后。"))
        send_server_text(conn, dict(type="tts", state="start"))
        send_server_binary(conn, greeting_packet)
        send_server_text(conn, dict(type="tts", state="stop"))
        listening.set()
        while True:
            opcode, packet = recv_client_frame(conn)
            if opcode == 2:
                assert request_sent.is_set(), "unconfirmed microphone audio was uploaded"
                continue
            assert request_sent.is_set(), "weak pickup completed a false turn"
            assert opcode == 1 and json.loads(packet)["state"] == "stop"
            conn.sendall(b"\x88\x00")
            break

    with gateway(handle) as url, (SpeakerASR() if greeting_echo else nullcontext()) as asr:
        put_fixture(directory, url)
        settings = dict(env(directory, url, ["我在"]), XZ_APLAY=str(program), XZ_MIC_FIFO=str(mic),
                        XZ_TEST_PLAY_FILE=str(output), XZ_TEST_PLAY_STARTED=str(directory/"started"),
                        XZ_LISTEN_PAUSE_MS="1000")
        if asr:
            settings.update(XZ_BARGE_ANY="0", XZ_TEST_PLAY_DELAY=".8", LX06_CONTROL_ASR_SOCKET=asr.path)
        def feed():
            try:
                with mic.open("wb", buffering=0) as stream, (socket.socket(socket.AF_UNIX, socket.SOCK_DGRAM)
                                                            if music else nullcontext()) as source:
                    while not listening.is_set():
                        pickup = greeting_echo and (directory/"started").exists()
                        stream.write(normal if pickup else silence)
                        time.sleep(.06)
                    if music:
                        # Model a steady voice-shaped residual that differs from
                        # the reference plus an independent, interrupted onset.
                        residual = struct.pack("<960h", *wave(380, 510))
                        syllable = struct.pack("<960h", *wave(490, 1536))
                        reference = wave(1030, 750)[::4]
                        def play(frame, count, start):
                            for index in range(start, start+count):
                                for part in range(2):
                                    samples = reference[part*120:part*120+120]
                                    data = struct.pack("<IIII120h", 0x4d525831, index*2+part, 42, len(samples), *samples)
                                    try:
                                        source.sendto(data, "/tmp/lx06-xz-first-music.sock")
                                    except (FileNotFoundError, ConnectionRefusedError):
                                        assert request_sent.is_set()
                                stream.write(frame)
                                time.sleep(.06)
                        play(residual, 42, 0)
                        request_sent.set()
                        play(syllable, 2, 42)
                        play(residual, 1, 44)
                        play(syllable, 4, 45)
                        play(silence, 24, 49)
                        return
                    for packet, count in ((weak, 2), (silence, 20), (normal, 4 if greeting_echo else 3), (silence, 20)):
                        for _ in range(count):
                            stream.write(packet)
                            time.sleep(.06)
                    request_sent.set()
                    for packet, count in ((normal if strong else weak, 6), (silence, 24)):
                        for _ in range(count):
                            stream.write(packet)
                            time.sleep(.06)
            except BrokenPipeError:
                pass

        microphone = threading.Thread(target=feed, daemon=True)
        microphone.start()
        result = run([], settings)
        microphone.join(2)
        assert result.returncode == 0, result.stderr
    assert b"WAKE_DETECT" not in result.stderr and b"LOCAL_GREETING_REPLAY" not in result.stderr
    assert b"LOCAL_GREETING_STT_WITHOUT_USER_TURN" in result.stderr
    assert (directory/"started").read_text() == "x"
    assert result.stderr.count(b"FIRST_USER_SPEECH_CONFIRMED") == 1, result.stderr
    assert result.stderr.count(b"FIRST_USER_OPUS_SENT") == 1, result.stderr
    if music:
        assert any(b"music_ref_packets=" in line and not line.endswith(b"music_ref_packets=0")
                   for line in result.stderr.splitlines() if b"FIRST_USER_SPEECH_CONFIRMED" in line), result.stderr
    if greeting_echo:
        assert b"LOCAL_GREETING_INPUT_GUARDED" in result.stderr

def test_unnatural_transcript_retry_and_reject(directory):
    with gateway(
        synth("我在呢", greeting_packet, "你要我复述什么呀", prefix="请只说："),
        synth("我在呢", other_voice, "我在呢！", prefix="请直接说："),
        synth("你好！", greeting_packet, "你要我复述什么呀", prefix="请只说："),
        synth("你好！", greeting_packet, "不好意思我没听清楚", prefix="请直接说："),
        synth("你好！", greeting_packet, "你好呀！我是路遥，今天过得怎么样？", prefix="请原样读出："),
    ) as url:
        settings=env(directory,url,["我在呢","你好！"])
        old=put_fixture(directory,url,"你好！")
        old_contents=old.read_bytes()
        refreshed=run(["--greeting-refresh"],settings)
        assert refreshed.returncode==1 and b"2/2" in refreshed.stdout,refreshed
        assert "不自然" in refreshed.stdout.decode(),refreshed.stdout.decode()
        assert other_voice in cache_key(directory,url,"我在呢").read_bytes()
        assert old.read_bytes()==old_contents


with tempfile.TemporaryDirectory(prefix="xz-greeting-runtime-") as temp:
    home=Path(temp)
    for name, test in (("generation",test_generator),("unnatural-retry-reject",test_unnatural_transcript_retry_and_reject),
                       ("cache-permissions",test_cache_permissions),("delayed",test_delayed),
                       ("retry",lambda d:test_delayed(d,retry=True)),
                       ("empty",lambda d:test_delayed(d,False)),("failed",test_rejected_connection),
                       ("overflow",test_overflow),("long-greeting",test_long_greeting),("missing-cache-listen-first",test_listen_first_with_missing_audio),
                       ("manual-wake-no-transcript",test_manual_wake_without_transcript),
                       ("manual-first-quiet-voice",lambda d:test_manual_first_voice(d,False)),
                       ("manual-first-brief-voice",lambda d:test_manual_first_voice(d,True)),
                       ("manual-first-soft-voice-over-music",lambda d:test_manual_first_voice(d,False,music=True)),
                       ("keyword-greeting-echo",lambda d:test_manual_first_voice(d,True,True))):
        directory=home/name
        directory.mkdir()
        test(directory)
        print(f"PASS {name}",flush=True)
