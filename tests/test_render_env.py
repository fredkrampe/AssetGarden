"""Scripted Godot runs get a user folder of their own, apart from the player's saves (stages/godot_import.py)."""
import tempfile
import unittest
from pathlib import Path
from types import SimpleNamespace

from assetgarden.stages.godot_import import render_env, render_user_dir


class RenderEnvTest(unittest.TestCase):
    def test_user_folder_under_data_root(self):
        with tempfile.TemporaryDirectory() as tmp:
            cfg = SimpleNamespace(data_root=tmp)
            env = render_env(cfg)
            root = render_user_dir(cfg)
            self.assertEqual(Path(env["APPDATA"]), root)
            self.assertEqual(Path(env["XDG_DATA_HOME"]), root)
            self.assertTrue(root.is_dir())
            self.assertEqual(root.parent, Path(tmp))
            self.assertIn("PATH", {k.upper() for k in env})  # the rest of the environment is kept


if __name__ == "__main__":
    unittest.main()
