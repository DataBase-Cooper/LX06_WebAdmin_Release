"""Test-only abstract acquisition model; NOT wired to the device poller."""
import unittest
from local_wake_acquisition_model import Model


class AcquisitionModelTest(unittest.TestCase):
    def test_delayed_busy_acquisition_cannot_start_after_reply_ends(self):
        m = Model()
        m.start_reply()
        record = m.acquire('小智同学')
        m.end_reply()
        self.assertFalse(m.consume(record))
        self.assertEqual(m.starts, [])

    def test_idle_event_is_single_use(self):
        m = Model()
        record = m.acquire('小智同学')
        self.assertTrue(m.consume(record))
        m.end_reply()
        self.assertFalse(m.consume(record))
        self.assertEqual(len(m.starts), 1)

    def test_idle_event_invalidated_by_intervening_session(self):
        m = Model()
        record = m.acquire('小智同学')
        m.start_reply()
        m.end_reply()
        self.assertFalse(m.consume(record))

    def test_foreign_record_rejected(self):
        a, b = Model(), Model()
        self.assertFalse(b.consume(a.acquire('小智同学')))
        self.assertEqual(b.starts, [])

if __name__ == '__main__':
    unittest.main()
