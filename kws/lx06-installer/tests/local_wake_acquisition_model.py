"""Abstract test-only model, not a device capture source or production gate.

acquire() assumes the whole decision window has known acquisition state. That
assumption is unproven for vendor buffering. Object identity is not IPC security.
"""
from dataclasses import dataclass
from threading import Lock


@dataclass(frozen=True, eq=False)
class _Record:
    label: str
    generation: int
    acquired_busy: bool


class Model:
    def __init__(self):
        self._lock = Lock()
        self._generation = 0
        self._busy = False
        self._issued = set()
        self.starts = []

    def start_reply(self):
        with self._lock:
            if self._busy:
                raise ValueError('already busy')
            self._generation += 1
            self._busy = True

    def end_reply(self):
        with self._lock:
            if not self._busy:
                raise ValueError('not busy')
            self._generation += 1
            self._busy = False

    def acquire(self, label):
        with self._lock:
            record = _Record(label, self._generation, self._busy)
            self._issued.add(record)
            return record

    def consume(self, record):
        with self._lock:
            if record not in self._issued:
                return False
            self._issued.remove(record)
            if record.acquired_busy or self._busy or record.generation != self._generation:
                return False
            self.starts.append(record.label)
            self._generation += 1
            self._busy = True
            return True
