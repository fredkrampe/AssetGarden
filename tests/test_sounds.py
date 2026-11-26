"""Ambient sounds (assetgarden/sounds.py): synthesized loops, and the files you supply in their place."""
import tempfile
import unittest
from pathlib import Path
from unittest import mock

import numpy as np

from assetgarden import sounds


class Synthesis(unittest.TestCase):
    def test_every_sound_loops_cleanly(self):
        for sid, make in sounds.SYNTH.items():
            if sid in sounds.STEP_SOUNDS or sid in sounds.CALLS:
                continue
            x = make(secs=12.0)  # long enough for every bird to have sung
            self.assertEqual(x.size, 12 * sounds.SR, sid)
            self.assertTrue(np.isfinite(x).all(), sid)
            self.assertGreater(np.abs(x).max(), 0, sid)
            # the loop's end runs into its start with no bigger step than the sound takes anywhere else
            self.assertLess(abs(x[-1] - x[0]), np.percentile(np.abs(np.diff(x)), 99.9), sid)

    def test_footsteps_each_in_its_own_slot(self):
        slot = int(sounds.STEP_SLOT_S * sounds.SR)
        for sid, make in sounds.STEP_SOUNDS.items():
            x = make()
            self.assertEqual(x.size, slot * sounds.STEPS_PER_FILE, sid)
            self.assertTrue(np.isfinite(x).all(), sid)
            for k in range(sounds.STEPS_PER_FILE):
                part = np.abs(x[k * slot:(k + 1) * slot])
                loudest = part.max()
                self.assertGreater(loudest, 0, f"{sid} step {k}")
                # it starts near the slot's start and has died away before the next begins
                self.assertLess(np.argmax(part > loudest * 0.1), int(0.02 * sounds.SR), f"{sid} step {k}")
                self.assertLess(part[-int(0.005 * sounds.SR):].max(), loudest * 0.01, f"{sid} step {k}")

    def test_calls_start_and_end_in_silence(self):
        for sid, make in sounds.CALLS.items():
            x = make()
            loudest = np.abs(x).max()
            self.assertGreater(loudest, 0, sid)
            self.assertLess(abs(x[0]), loudest * 0.01, sid)
            self.assertLess(np.abs(x[-int(0.05 * sounds.SR):]).max(), loudest * 0.02, sid)

    def test_same_seed_same_sound(self):
        np.testing.assert_array_equal(sounds.brook(secs=1.0), sounds.brook(secs=1.0))

    def test_events_wrap_round_the_loop(self):
        out = np.zeros(10)
        sounds.place(out, np.ones(4), 8)
        np.testing.assert_array_equal(out, [1, 1, 0, 0, 0, 0, 0, 0, 1, 1])


class Build(unittest.TestCase):
    def setUp(self):
        self.tmp = tempfile.TemporaryDirectory()
        self.dest, self.supplied = Path(self.tmp.name) / "out", Path(self.tmp.name) / "sounds"
        self.supplied.mkdir()
        tiny = lambda secs=0.1: np.sin(np.arange(int(secs * sounds.SR)) * 0.1)
        patch = mock.patch.multiple(sounds, SYNTH={"brook": tiny}, FILE_ONLY={"sheep": "a bleat"})
        patch.start()
        self.addCleanup(patch.stop)

    def tearDown(self):
        self.tmp.cleanup()

    def build(self):
        return dict(sounds.build(self.dest, self.supplied))

    def test_synthesized_and_file_only(self):
        got = self.build()
        self.assertEqual(got["brook"], "synthesized (written)")
        self.assertTrue((self.dest / "brook.wav").exists())
        self.assertTrue(got["sheep"].startswith("missing"))
        self.assertTrue((self.dest / ".gdignore").exists())

    def test_only_changes_are_written(self):
        self.build()
        self.assertEqual(self.build()["brook"], "synthesized")

    def test_your_file_replaces_the_synthesized_one_and_back(self):
        self.build()
        (self.supplied / "brook.ogg").write_bytes(b"OggS recording")
        (self.supplied / "sheep.wav").write_bytes(b"RIFF bleat")
        got = self.build()
        self.assertEqual(got["brook"], "your file brook.ogg (written)")
        self.assertEqual((self.dest / "brook.ogg").read_bytes(), b"OggS recording")
        self.assertFalse((self.dest / "brook.wav").exists())  # one file per sound
        self.assertEqual(got["sheep"], "your file sheep.wav (written)")
        (self.supplied / "brook.ogg").unlink()
        (self.supplied / "sheep.wav").unlink()
        got = self.build()
        self.assertEqual(got["brook"], "synthesized (written)")
        self.assertFalse((self.dest / "brook.ogg").exists())
        self.assertFalse((self.dest / "sheep.wav").exists())

    def test_several_takes(self):
        (self.supplied / "sheep_2.ogg").write_bytes(b"OggS two")
        (self.supplied / "sheep_10.wav").write_bytes(b"RIFF ten")
        (self.supplied / "sheep.ogg").write_bytes(b"OggS plain")
        (self.supplied / "sheep_x.ogg").write_bytes(b"not a take")
        got = self.build()
        self.assertEqual(got["sheep"], "your 3 takes sheep.ogg, ... (written)")
        self.assertEqual(sorted(f.name for f in self.dest.glob("sheep*")),
                         ["sheep_1.ogg", "sheep_2.ogg", "sheep_3.wav"])
        self.assertEqual((self.dest / "sheep_1.ogg").read_bytes(), b"OggS plain")  # the plain one, then by number
        self.assertEqual((self.dest / "sheep_3.wav").read_bytes(), b"RIFF ten")
        self.assertEqual(self.build()["sheep"], "your 3 takes sheep.ogg, ...")
        (self.supplied / "sheep_2.ogg").unlink()
        (self.supplied / "sheep_10.wav").unlink()
        self.assertEqual(self.build()["sheep"], "your file sheep.ogg (written)")
        self.assertEqual(sorted(f.name for f in self.dest.glob("sheep*")), ["sheep.ogg"])

    def test_a_changed_file_is_copied_again(self):
        (self.supplied / "brook.wav").write_bytes(b"RIFF one")
        self.build()
        (self.supplied / "brook.wav").write_bytes(b"RIFF two")
        self.assertEqual(self.build()["brook"], "your file brook.wav (written)")
        self.assertEqual((self.dest / "brook.wav").read_bytes(), b"RIFF two")


if __name__ == "__main__":
    unittest.main()
