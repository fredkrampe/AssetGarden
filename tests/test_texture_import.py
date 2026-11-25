"""Textures in the Godot project import VRAM-compressed (assetgarden/stages/godot_import.py)."""
import tempfile
import unittest
from pathlib import Path

from assetgarden.stages.godot_import import vram_compress_textures

IMPORT = """[remap]

importer="texture"

[params]

compress/mode=0
compress/high_quality=false
compress/normal_map=0
mipmaps/generate=true
"""


class VramCompress(unittest.TestCase):
    def setUp(self):
        self.tmp = tempfile.TemporaryDirectory()
        self.dir = Path(self.tmp.name)
        for name in ("oak_oak_bark_albedo.png", "oak_oak_bark_normal.png", "oak_leaves_atlas.png"):
            (self.dir / f"{name}.import").write_text(IMPORT, "utf-8")

    def tearDown(self):
        self.tmp.cleanup()

    def test_every_texture_compressed_and_normal_maps_marked(self):
        self.assertEqual(len(vram_compress_textures(self.dir)), 3)
        albedo = (self.dir / "oak_oak_bark_albedo.png.import").read_text("utf-8")
        normal = (self.dir / "oak_oak_bark_normal.png.import").read_text("utf-8")
        self.assertIn("compress/mode=2\n", albedo)
        self.assertIn("compress/normal_map=0\n", albedo)
        self.assertIn("compress/mode=2\n", normal)
        self.assertIn("compress/normal_map=1\n", normal)
        self.assertIn("compress/high_quality=false\n", normal)  # the rest left as it was

    def test_already_compressed_is_left_alone(self):
        vram_compress_textures(self.dir)
        self.assertEqual(vram_compress_textures(self.dir), [])


if __name__ == "__main__":
    unittest.main()
