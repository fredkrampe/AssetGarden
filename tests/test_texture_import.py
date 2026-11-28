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


class MapLimits(unittest.TestCase):
    """A category's `import_maps` caps some maps by kind; other assets and other kinds keep size_limit=0."""

    def setUp(self):
        self.tmp = tempfile.TemporaryDirectory()
        self.dir = Path(self.tmp.name)
        self.names = ("mill_mill__tower_albedo.png", "mill_mill__tower_normal.png", "mill_mill__tower_orm.png",
                      "mill_big_mill_big_normal.png")  # mill_big is another asset, not a part of mill
        for name in self.names:
            (self.dir / f"{name}.import").write_text(IMPORT + "process/size_limit=0\n", "utf-8")
        for glb in ("mill.glb", "mill_big.glb"):
            (self.dir / glb).write_bytes(b"")

    def tearDown(self):
        self.tmp.cleanup()

    def limit(self, name):
        text = (self.dir / f"{name}.import").read_text("utf-8")
        return int(text.split("process/size_limit=")[1].split("\n")[0])

    def test_caps_by_asset_and_kind(self):
        vram_compress_textures(self.dir, {"mill": {"normal": 2048, "orm": 2048}})
        self.assertEqual([self.limit(n) for n in self.names], [0, 2048, 2048, 0])
        self.assertEqual(vram_compress_textures(self.dir, {"mill": {"normal": 2048, "orm": 2048}}), [])

    def test_removing_the_cap_restores_full_size(self):
        vram_compress_textures(self.dir, {"mill": {"normal": 2048}})
        vram_compress_textures(self.dir, {})
        self.assertEqual(self.limit("mill_mill__tower_normal.png"), 0)


if __name__ == "__main__":
    unittest.main()
