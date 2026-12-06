"""Relocate the device log sink in tests of wake and enrollment behavior."""


def relocate_wake_log(source, log):
    sink = log.with_name('wake-log-fixture')
    sink.write_text('''#!/usr/bin/env python3
import fcntl
import os
import sys

if sys.argv[1:] == ['log', 'prepare-fifo']:
    fcntl.fcntl(1, fcntl.F_SETFL, fcntl.fcntl(1, fcntl.F_GETFL) | os.O_NONBLOCK)
elif sys.argv[1:] == ['log', 'wake']:
    with open(''' + repr(str(log)) + ''', 'ab', buffering=0) as output:
        while chunk := os.read(0, 4096):
            output.write(chunk)
else:
    sys.exit(2)
''')
    sink.chmod(0o755)
    return source.replace('/usr/bin/lx06-keeper', str(sink))
