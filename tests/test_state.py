"""State bookkeeping that partial rebuilds depend on (assetgarden/state.py).

Run from the project root:  uv run python -m unittest discover -s tests -v
"""
from __future__ import annotations

import tempfile
import unittest
from pathlib import Path

from assetgarden.state import State


class MarkNew(unittest.TestCase):
    def setUp(self):
        self._tmp = tempfile.TemporaryDirectory()
        self.addCleanup(self._tmp.cleanup)
        self.state = State(Path(self._tmp.name))

    def test_marks_a_stage_that_is_not_done(self):
        self.state.mark_new("p", "mesh", True, backend="trellis2")
        self.assertTrue(self.state.done("p", "mesh"))
        self.assertEqual(self.state.get("p")["mesh"]["backend"], "trellis2")

    def test_leaves_a_done_stage_exactly_as_it_was(self):
        """A sibling part that was not re-rolled keeps its pipeline_type, peak memory and timestamp."""
        self.state.mark("p", "mesh", True, backend="trellis2", pipeline_type="512", peak_gb=31.1)
        before = self.state.get("p")
        self.state.mark_new("p", "mesh", True, backend="trellis2")
        self.assertEqual(self.state.get("p"), before)
        self.assertEqual(self.state.get("p")["mesh"]["pipeline_type"], "512")

    def test_keeps_a_seed_chosen_with_pick(self):
        self.state.mark("p", "concept", True, backend="zimage", chosen_seed=2)
        self.state.mark_new("p", "concept", True, backend="zimage")
        self.assertEqual(self.state.chosen_seed("p"), 2)

    def test_a_failed_or_reset_stage_is_marked_again(self):
        self.state.mark("p", "mesh", False, error="oom")
        self.state.mark_new("p", "mesh", True, backend="trellis2")
        self.assertTrue(self.state.done("p", "mesh"))
        self.state.reset("p", "mesh")
        self.state.mark_new("p", "mesh", True, backend="trellis2")
        self.assertTrue(self.state.done("p", "mesh"))


if __name__ == "__main__":
    unittest.main()
