"""Base footprint read from a .glb: the lowest band of the mesh, not the whole box."""
import json
import struct
import tempfile
import unittest
from pathlib import Path

from assetgarden import footprint


def glb(meshes: dict[str, list[tuple[float, float, float]]], translate=(0.0, 0.0, 0.0)) -> bytes:
    """A minimal .glb: one node per mesh (POSITION only), under a parent node moved by `translate`."""
    blob = b""
    views, accessors, gmeshes, nodes = [], [], [], []
    for i, (name, pts) in enumerate(meshes.items()):
        data = b"".join(struct.pack("<3f", *p) for p in pts)
        views.append({"buffer": 0, "byteOffset": len(blob), "byteLength": len(data)})
        accessors.append({"bufferView": i, "componentType": 5126, "count": len(pts), "type": "VEC3"})
        gmeshes.append({"primitives": [{"attributes": {"POSITION": i}}]})
        nodes.append({"name": name, "mesh": i})
        blob += data
    nodes.append({"name": "root", "translation": list(translate), "children": list(range(len(meshes)))})
    gltf = {"asset": {"version": "2.0"}, "scene": 0, "scenes": [{"nodes": [len(nodes) - 1]}], "nodes": nodes,
            "meshes": gmeshes, "accessors": accessors, "bufferViews": views, "buffers": [{"byteLength": len(blob)}]}
    j = json.dumps(gltf).encode()
    j += b" " * (-len(j) % 4)
    blob += b"\0" * (-len(blob) % 4)
    body = struct.pack("<II", len(j), 0x4E4F534A) + j + struct.pack("<II", len(blob), 0x004E4942) + blob
    return struct.pack("<III", 0x46546C67, 2, 12 + len(body)) + body


def box(x0, x1, y0, y1, z0, z1):
    return [(x, y, z) for x in (x0, x1) for y in (y0, y1) for z in (z0, z1)]


class BaseFootprint(unittest.TestCase):
    def setUp(self):
        self.tmp = tempfile.TemporaryDirectory()
        self.dir = Path(self.tmp.name)

    def tearDown(self):
        self.tmp.cleanup()

    def write(self, name, data):
        p = self.dir / name
        p.write_bytes(data)
        return p

    def test_tree_base_is_the_trunk_not_the_canopy(self):
        trunk = box(-0.3, 0.3, 0, 3, 0.2, 0.8)          # off-centre towards +z
        canopy = box(-4, 4, 2.5, 7, -4, 4)
        col = box(-4, 4, 0, 7, -4, 4)                     # collision-only hull: ignored
        p = self.write("tree.glb", glb({"trunk": trunk, "leaves": canopy, "tree_col-colonly": col}))
        b = footprint.base(p)
        self.assertEqual((b["bw"], b["bd"]), (0.6, 0.6))
        self.assertAlmostEqual(b["bz"], 0.5)

    def test_solid_prop_base_is_its_box_and_node_moves_apply(self):
        p = self.write("bale.glb", glb({"bale": box(-0.3, 0.3, 0, 0.5, -0.6, 0.6)}, translate=(1, 0, 0)))
        b = footprint.base(p)
        self.assertEqual((b["bw"], b["bd"], b["bx"]), (0.6, 1.2, 1.0))

    def test_cached_base_survives_a_bad_file(self):
        self.assertIsNone(footprint.cached_base(self.write("bad.glb", b"nope" * 10)))
        self.assertIsNone(footprint.cached_base(self.dir / "missing.glb"))


if __name__ == "__main__":
    unittest.main()
