"""What lets AssetGarden's tooling start other worlds: the machine settings file, the style's accent palette,
world.yaml `systems:` and `environment:`, and scripts/new_world.py."""
import json
import os
import subprocess
import sys
import tempfile
import unittest
from pathlib import Path

import yaml

from assetgarden.manifest import ROOT, Style, load_config
from assetgarden.world import OPTIONAL_SYSTEMS, World


class MachineFile(unittest.TestCase):
    def setUp(self):
        self.tmp = Path(tempfile.mkdtemp())
        self.old = os.environ.get("ASSETGARDEN_MACHINE")

    def tearDown(self):
        if self.old is None:
            os.environ.pop("ASSETGARDEN_MACHINE", None)
        else:
            os.environ["ASSETGARDEN_MACHINE"] = self.old

    def world(self, cfg: dict) -> Path:
        root = self.tmp / "w"
        root.mkdir(exist_ok=True)
        (root / "config.yaml").write_text(yaml.safe_dump(cfg), "utf-8")
        return root

    def test_config_overrides_the_machine_file(self):
        m = self.tmp / "machine.yaml"
        m.write_text(yaml.safe_dump({"hf_home": "D:/hf", "godot": "machine.exe", "venv_root": "D:/venvs"}), "utf-8")
        os.environ["ASSETGARDEN_MACHINE"] = str(m)
        cfg = load_config(self.world({"data_root": "D:/W", "godot": "world.exe"}))
        self.assertEqual(cfg["godot"], "world.exe")
        self.assertEqual(cfg["hf_home"], "D:/hf")
        self.assertEqual(cfg["venv_root"], "D:/venvs")

    def test_no_hf_home_anywhere_says_where_to_put_it(self):
        os.environ["ASSETGARDEN_MACHINE"] = str(self.tmp / "missing.yaml")
        with self.assertRaisesRegex(ValueError, "machine settings"):
            load_config(self.world({"data_root": "D:/W"}))


class StyleAccent(unittest.TestCase):
    BASE = {"name": "x", "prompt_prefix": "{subject}", "prompt_suffix": "", "negative_prompt": "", "materials": []}

    def test_magic_reads_as_accent(self):
        s = Style(**self.BASE, magic={"auto_emissive": ["#5ee6d0"]})
        self.assertEqual(s.accent["auto_emissive"], ["#5ee6d0"])
        self.assertEqual(s.magic, s.accent)

    def test_not_both(self):
        with self.assertRaises(ValueError):
            Style(**self.BASE, magic={}, accent={})


class SystemsAndEnvironment(unittest.TestCase):
    SECTIONS = [{"name": "start", "grid": [0, 0]}]

    def test_defaults_are_assetgardens(self):
        w = World(sections=self.SECTIONS)
        self.assertIsNone(w.systems)
        self.assertEqual(w.environment.gravity, 9.8)
        self.assertEqual(w.environment.sky_tint, "#ffffff")

    def test_unknown_system_is_refused(self):
        with self.assertRaisesRegex(ValueError, "unknown systems"):
            World(sections=self.SECTIONS, systems=["birds", "dragons"])

    def test_godot_knows_the_same_systems(self):
        gd = (ROOT / "godot" / "world" / "world.gd").read_text("utf-8")
        for name in OPTIONAL_SYSTEMS:
            self.assertIn(f'"{name}"', gd.split("const OPTIONAL_SYSTEMS")[1].split("]")[0], name)
            self.assertIn(f'has_system("{name}")', gd, name)

    def test_bad_tint_is_refused(self):
        with self.assertRaises(ValueError):
            World(sections=self.SECTIONS, environment={"sky_tint": "violet"})


class NewWorld(unittest.TestCase):
    def test_scaffold(self):
        dest = Path(tempfile.mkdtemp()) / "Reef"
        res = subprocess.run([sys.executable, str(ROOT / "scripts" / "new_world.py"), "Coral Reef", str(dest),
                              "--theme", "a reef city under a green sea", "--data-root", "D:/Worlds/reef"],
                             capture_output=True, text=True)
        self.assertEqual(res.returncode, 0, res.stderr)
        self.assertIn('config/name="Coral Reef"', (dest / "godot" / "project.godot").read_text("utf-8"))
        self.assertEqual(yaml.safe_load((dest / "config.yaml").read_text("utf-8"))["data_root"], "D:/Worlds/reef")
        w = World(**yaml.safe_load((dest / "world.yaml").read_text("utf-8")))
        self.assertEqual(w.systems, [])
        self.assertEqual([s.name for s in w.sections], ["start"])
        self.assertEqual([p.name for p in (dest / "godot" / "world" / "sections").iterdir()], ["start.yaml"])
        self.assertEqual(yaml.safe_load((dest / "assets" / "start.yaml").read_text("utf-8")), {"assets": []})
        style = Style(**yaml.safe_load((dest / "style" / "style.yaml").read_text("utf-8")))
        self.assertIn("a reef city under a green sea", style.prompt_suffix)
        agents = (dest / "AGENTS.md").read_text("utf-8")
        self.assertTrue(agents.startswith("# Coral Reef\n"))
        self.assertIn("app_userdata/Coral Reef/", agents)
        self.assertNotIn("AssetGarden Zoo", agents)
        self.assertTrue((dest / ".claude" / "skills" / "add-sections" / "SKILL.md").exists())
        self.assertFalse(any(b"\r\n" in f.read_bytes() for f in [dest / "world.yaml", dest / "config.yaml"]))

    def test_keeps_files_already_there(self):
        dest = Path(tempfile.mkdtemp())
        (dest / "Concepts").mkdir()
        (dest / "Concepts" / "01.jpg").write_bytes(b"mine")
        res = subprocess.run([sys.executable, str(ROOT / "scripts" / "new_world.py"), "X", str(dest), "--theme", "t"],
                             capture_output=True, text=True)
        self.assertEqual(res.returncode, 0, res.stderr)
        self.assertEqual((dest / "Concepts" / "01.jpg").read_bytes(), b"mine")
        self.assertTrue((dest / "world.yaml").exists())

    def test_refuses_to_overwrite(self):
        dest = Path(tempfile.mkdtemp())
        (dest / "world.yaml").write_text("mine", "utf-8")
        res = subprocess.run([sys.executable, str(ROOT / "scripts" / "new_world.py"), "X", str(dest), "--theme", "t"],
                             capture_output=True, text=True)
        self.assertNotEqual(res.returncode, 0)
        self.assertEqual([p.name for p in dest.iterdir()], ["world.yaml"])
        self.assertEqual((dest / "world.yaml").read_text("utf-8"), "mine")


if __name__ == "__main__":
    unittest.main()
