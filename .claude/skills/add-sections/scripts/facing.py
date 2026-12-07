"""Which side of an asset is its front: side views from its mesh, and the turn that faces that side somewhere.

    uv run python .claude/skills/add-sections/scripts/facing.py ASSET [ASSET ...] [--out DIR]

Assets face +z at turn 0 (south in a section), but a generated mesh's door, portico or seat may be on any side.
For each asset this writes DIR/ASSET_sides.png (default: <data_root>/qa/facing): the four sides seen from outside, shaded by depth (near light, far dark), each labelled with the side
it shows and the turn that puts that side facing south. Read the picture to judge the front: a doorway, portico
or porch shows as a dark recess low in the middle, a bench's seat as a step.

It also prints, per side, how much detail the picture shows (edges, counting the lower half double), how deep the
lower middle lies and how much of the view the asset covers, and guesses the front as the most detailed side
(on buildings the door and pediment side usually wins). The guess is a hint: confirm it on the picture. A
symmetric thing (a bench, a cart) gets no guess; tell its front from the side views (a bench's back rises on the
side away from the front).

Turning: if the front is on side A (+z 0, +x 90, -z 180, -x -90), `turn = face(frm, to) - A` faces it at `to`;
to face a compass direction D (south 0, east 90, north 180, west -90), `turn = D - A`.
"""
import argparse, json, struct, sys
from pathlib import Path
import numpy as np
from PIL import Image, ImageDraw
sys.path.insert(0, '.')
from assetgarden import footprint as F

# side name -> (angle A, outward axis index, sign); viewer outside that side looking in
SIDES = [('+z', 0, 2, 1), ('+x', 90, 0, 1), ('-z', 180, 2, -1), ('-x', -90, 0, -1)]
PX = 220  # picture width of each view
_COMP = {5121: ('B', 1), 5123: ('H', 2), 5125: ('I', 4)}


def mesh(path):
    """Vertices (N x 3, the asset's frame, y up) and triangles (M x 3) of its visible meshes."""
    data = path.read_bytes()
    jlen = struct.unpack_from('<I', data, 12)[0]
    gltf = json.loads(data[20:20 + jlen])
    bin0 = 20 + jlen + 8
    views_, accs = gltf.get('bufferViews', []), gltf.get('accessors', [])
    verts, tris = [], []

    def read(i, ncomp, fmt, size):
        acc = accs[i]
        view = views_[acc['bufferView']]
        start = bin0 + view.get('byteOffset', 0) + acc.get('byteOffset', 0)
        stride = view.get('byteStride', ncomp * size)
        if stride == ncomp * size:
            return np.frombuffer(data, dtype='<' + fmt, count=acc['count'] * ncomp, offset=start).reshape(-1, ncomp)
        return np.array([struct.unpack_from('<' + fmt * ncomp, data, start + k * stride) for k in range(acc['count'])])

    def walk(i, parent):
        node = gltf['nodes'][i]
        m = F._mat_mul(parent, F._node_matrix(node))
        if 'mesh' in node and 'colonly' not in node.get('name', '').lower():
            M = np.array(m).reshape(4, 4).T
            for prim in gltf['meshes'][node['mesh']]['primitives']:
                if prim.get('mode', 4) != 4:
                    continue
                pos = read(prim['attributes']['POSITION'], 3, 'f', 4).astype(float)
                pos = pos @ M[:3, :3].T + M[:3, 3]
                if 'indices' in prim:
                    fmt, size = _COMP[accs[prim['indices']]['componentType']]
                    idx = read(prim['indices'], 1, fmt, size).reshape(-1, 3).astype(int)
                else:
                    idx = np.arange(len(pos)).reshape(-1, 3)
                tris.append(idx + sum(len(v) for v in verts))
                verts.append(pos)
        for c in node.get('children', []):
            walk(c, m)

    ident = [1.0, 0, 0, 0, 0, 1.0, 0, 0, 0, 0, 1.0, 0, 0, 0, 0, 1.0]
    for i in gltf['scenes'][gltf.get('scene', 0)]['nodes']:
        walk(i, ident)
    return np.concatenate(verts), np.concatenate(tris)


def raster(u, v, depth, tris, normal_shade, w, h):
    """Z-buffer of the triangles, (u, v) already in pixels; returns depth and shade per pixel (inf/0 empty)."""
    zb = np.full((h, w), np.inf)
    sh = np.zeros((h, w))
    for t, s in zip(tris, normal_shade):
        x, y, z = u[t], v[t], depth[t]
        x0, x1 = max(int(np.floor(x.min())), 0), min(int(np.ceil(x.max())), w - 1)
        y0, y1 = max(int(np.floor(y.min())), 0), min(int(np.ceil(y.max())), h - 1)
        if x0 > x1 or y0 > y1:
            continue
        det = (y[1] - y[2]) * (x[0] - x[2]) + (x[2] - x[1]) * (y[0] - y[2])
        if abs(det) < 1e-9:
            continue
        gx, gy = np.meshgrid(np.arange(x0, x1 + 1) + 0.0, np.arange(y0, y1 + 1) + 0.0)
        a = ((y[1] - y[2]) * (gx - x[2]) + (x[2] - x[1]) * (gy - y[2])) / det
        b = ((y[2] - y[0]) * (gx - x[2]) + (x[0] - x[2]) * (gy - y[2])) / det
        c = 1 - a - b
        inside = (a >= -0.01) & (b >= -0.01) & (c >= -0.01)
        if not inside.any():
            continue
        zz = a * z[0] + b * z[1] + c * z[2]
        win = zb[y0:y1 + 1, x0:x1 + 1]
        hit = inside & (zz < win)
        win[hit] = zz[hit]
        sh[y0:y1 + 1, x0:x1 + 1][hit] = s
    return zb, sh


def views(pts):
    lo, hi = pts.min(0), pts.max(0)
    out = []
    for name, ang, ax, sign in SIDES:
        # the viewer looks along f = -sign * axis; their right is (-fz, 0, fx)
        f = np.zeros(3)
        f[ax] = -sign
        right = np.array([-f[2], 0.0, f[0]])
        u = pts @ right
        v = pts[:, 1]
        depth = (hi[ax] - pts[:, ax]) if sign > 0 else (pts[:, ax] - lo[ax])
        extent = max(hi[ax] - lo[ax], 1e-6)
        out.append((name, ang, u, v, depth, extent, ax, sign))
    return lo, hi, out


def analyse(asset, out_dir):
    pts, tris = mesh(Path(f'godot/assets/{asset}.glb'))
    lo, hi, vs = views(pts)
    size = hi - lo
    span = max(size[0], size[2])
    w = PX
    h = max(40, int(PX * size[1] / span))
    tn = np.cross(pts[tris[:, 1]] - pts[tris[:, 0]], pts[tris[:, 2]] - pts[tris[:, 0]])
    tn /= np.linalg.norm(tn, axis=1, keepdims=True) + 1e-12
    rows = []
    tiles = []
    for name, ang, u, v, depth, extent, ax, sign in vs:
        mid = (u.min() + u.max()) / 2
        pu = (u - (mid - span / 2)) / span * (w - 1)
        pv = (hi[1] - v) / max(size[1], 1e-6) * (h - 1)
        # light from the viewer, up and to the left; two-sided
        f = np.zeros(3)
        f[ax] = sign
        right = np.array([f[2], 0.0, -f[0]])
        light = f + 0.6 * np.array([0, 1.0, 0]) - 0.4 * right
        light /= np.linalg.norm(light)
        lam = np.abs(tn @ light)
        zb, sh = raster(pu, pv, depth, tris, lam, w, h)
        cov = np.isfinite(zb)
        rel = np.where(cov, zb / extent, 1.0)  # empty counts as fully open
        # picture: lit surface, dimmed with depth; empty grey-blue
        val = (40 + 200 * sh) * (1 - 0.55 * np.clip(rel, 0, 1))
        # detail: edges in the lit picture (doors, windows, columns, carving), over the side's covered area,
        # weighted to its lower half where doors and seats are
        gy, gx = np.gradient(np.where(cov, val, 0.0))
        edge = np.hypot(gx, gy) * (cov[:, :] & np.roll(cov, 1, 0) & np.roll(cov, 1, 1))
        wt = np.ones((h, 1))
        wt[h // 2:] = 2.0
        detail = float((edge * wt).sum() / max((cov * wt).sum(), 1))
        recess = float(rel[h // 2:, w // 4: 3 * w // 4].mean())
        rows.append((name, ang, detail, recess, float(cov.mean())))
        rgb = np.stack([val, val, val * 0.95], -1)
        rgb[~cov] = (70, 80, 100)
        tile = Image.fromarray(rgb.astype(np.uint8))
        tiles.append((tile, f'{name} side  (turn {-ang % 360:g} faces it south)'))

    pad = 22
    sheet = Image.new('RGB', (4 * (w + 8) + 8, h + pad + 8), (40, 44, 52))
    d = ImageDraw.Draw(sheet)
    for k, (tile, label) in enumerate(tiles):
        x = 8 + k * (w + 8)
        sheet.paste(tile, (x, pad))
        d.text((x, 5), label, fill=(230, 230, 230))
    out_dir.mkdir(parents=True, exist_ok=True)
    png = out_dir / f'{asset}_sides.png'
    sheet.save(png)

    order = sorted(rows, key=lambda r: -r[2])
    best, ang = order[0][0], order[0][1]
    sure = order[0][2] > 1.25 * order[1][2]
    print(f'{asset}: {size[0]:.2f} x {size[1]:.2f} (up) x {size[2]:.2f} m  ->  {png}')
    print('  side  turn->south  detail  lower-middle recess  covered')
    for name, a, det, rec, cov in rows:
        mark = '  <- guess' if name == best else ''
        print(f'  {name:>4}  {-a % 360:>11g}  {det:>6.1f}  {rec:>19.0%}  {cov:>7.0%}{mark}')
    if sure:
        print(f'  guess: front on {best} (A = {ang}): turn = face(frm, to) - ({ang}), or {-ang % 360:g} to face south. '
              'Check the picture.')
    else:
        print(f'  no clear front ({best} and {order[1][0]} are close): decide from the picture')


def main():
    ap = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    ap.add_argument('assets', nargs='+')
    ap.add_argument('--out', type=Path, default=None)
    a = ap.parse_args()
    out = a.out
    if out is None:
        from assetgarden.cli import load_project
        out = Path(load_project().config.data_root) / 'qa' / 'facing'
    for k, asset in enumerate(a.assets):
        if not Path(f'godot/assets/{asset}.glb').exists():
            sys.exit(f'{asset}: no godot/assets/{asset}.glb (import it first)')
        if k:
            print()
        analyse(asset, out)


if __name__ == '__main__':
    main()
