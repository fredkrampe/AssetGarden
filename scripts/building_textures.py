"""Tiling texture sets for the buildings (godot/world/house_placeholder.gd): limewash plaster, brick, flint, limestone
rubble, ashlar, slate, clay tile, stone slate and thatch.

Each set starts as a flat, evenly lit photo of the surface from the concept image model (workers/zimage, a few
seeds), then is made to tile: its lighting evened out (divided by a heavy blur of itself), its edges blended
into the opposite edges over a band, so it wraps without a seam. From that, a normal map (from its brightness, as
height) and a roughness map. The sets go to godot/textures/buildings/<name>_{albedo,normal,rough}.png, with
sets.json: each set's mean colour (houses tint it to their own wall colour) and how many metres it covers.

    uv run python scripts/building_textures.py generate          # the photos (GPU), to <data_root>/textures/<name>/
    uv run python scripts/building_textures.py make [--pick brick=2,slate=1]   # the sets, from PICKED or the pick
    uv run python scripts/building_textures.py sheet             # a contact sheet of every seed, to pick from

The photos live under data_root and the sets are gitignored (like the assets): run both after a fresh checkout.
"""
from __future__ import annotations

import json
import subprocess
import sys
from pathlib import Path

import numpy as np
from PIL import Image, ImageFilter

ROOT = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(ROOT))
from assetgarden.manifest import load_project  # noqa: E402

OUT = ROOT / "godot" / "textures" / "buildings"
SEEDS = 3
SIZE = 1024
LOOK = ("seamless tileable texture, a flat straight-on orthographic photograph filling the whole frame edge to edge, "
        "evenly lit by an overcast sky, no shadows, no perspective, no vanishing point, no objects, no border")
# name -> (what it is, metres the texture covers, roughness range (darkest, lightest))
SETS = {
    "plaster": ("an old English cottage wall of white limewash over lime render, soft and slightly uneven, faint "
                "trowel marks, gentle grey weathering", 3.0, (0.95, 0.85)),
    "brick": ("a Georgian English red brick wall in Flemish bond, soft handmade bricks in warm orange reds with a "
              "few darker headers, thin pale lime mortar joints", 1.6, (0.95, 0.75)),
    "flint": ("an English country wall of knapped flint cobbles set in pale lime mortar, rounded grey, black and "
              "white flints with glossy broken faces, packed close together", 1.8, (0.9, 0.55)),
    "rubble": ("a Cotswold cottage wall of honey coloured limestone, roughly squared rubble stones in uneven "
               "courses with thin lime mortar, warm golden ochre, a little lichen", 2.4, (0.95, 0.8)),
    "ashlar": ("smooth dressed pale cream limestone blocks in level courses with fine joints, gentle weathering",
               3.0, (0.95, 0.8)),
    "slate": ("a grey Welsh slate roof seen straight on, rows of overlapping rectangular slates with dark gaps "
              "between them, subtle blue grey variation", 2.0, (0.9, 0.6)),
    "clay_tile": ("an old English cottage roof of handmade clay plain tiles seen straight on, small overlapping "
                  "rectangular tiles in neat rows, warm orange and brown with patches of moss and lichen", 1.6,
                  (0.95, 0.75)),
    "stone_slate": ("a Cotswold stone slate roof seen straight on, overlapping rows of thick limestone slates, "
                    "larger at the bottom and smaller higher up, grey and buff with yellow lichen", 2.4, (0.95, 0.8)),
    "thatch": ("an English cottage roof of combed water reed thatch seen straight on, dense straight reed ends "
               "packed tight, golden brown weathering to grey, even texture", 2.0, (1.0, 0.9)),
}


def _dirs() -> tuple[Path, dict]:
    p = load_project()
    return Path(p.config.data_root) / "textures", p.config


def generate() -> None:
    base, cfg = _dirs()
    jobs = [{"id": f"texture_{n}", "prompt": f"{LOOK}, {what}", "negative": "", "seed_base": 0, "seeds": SEEDS,
             "size": SIZE, "out_dir": str(base / n)} for n, (what, _, _) in SETS.items()]
    job_file = base / "job.json"
    job_file.parent.mkdir(parents=True, exist_ok=True)
    job_file.write_text(json.dumps({"hf_home": str(cfg.hf_home), "jobs": jobs}, indent=2), "utf-8", newline="\n")
    venv_py = Path(cfg.venv_root) / "zimage" / "Scripts" / "python.exe"
    subprocess.run([str(venv_py if venv_py.exists() else sys.executable), str(ROOT / "workers" / "zimage" / "run.py"),
                    str(job_file)], check=True)


def _tile(a: np.ndarray, band: float = 0.08) -> np.ndarray:
    """Made to wrap without a seam: cut `band` off the end of each axis, and fade the start of the image in from
    the strip that was cut off (which follows on from the new end), so the last row leads into the first."""
    for axis in (0, 1):
        n = a.shape[axis]
        b = int(n * band)
        m = n - b
        t = np.linspace(0.0, 1.0, b, dtype=np.float32)
        t = t[:, None, None] if axis == 0 else t[None, :, None]
        head = np.take(a, range(0, b), axis=axis)
        cut = np.take(a, range(m, n), axis=axis)
        out = np.take(a, range(0, m), axis=axis).copy()
        blended = head * t + cut * (1.0 - t)
        if axis == 0:
            out[:b] = blended
        else:
            out[:, :b] = blended
        a = out
    return a


def _even(img: Image.Image) -> np.ndarray:
    """The photo with its lighting evened out: divided by a heavy blur of itself, scaled back to its mean."""
    a = np.asarray(img.convert("RGB"), dtype=np.float32) / 255.0
    blur = np.asarray(img.convert("RGB").filter(ImageFilter.GaussianBlur(SIZE / 10)), dtype=np.float32) / 255.0
    mean = a.reshape(-1, 3).mean(axis=0)
    return np.clip(a / np.maximum(blur, 0.02) * mean, 0.0, 1.0)


def _normal(height: np.ndarray, strength: float = 4.0) -> np.ndarray:
    gx = (np.roll(height, -1, axis=1) - np.roll(height, 1, axis=1)) * strength
    gy = (np.roll(height, -1, axis=0) - np.roll(height, 1, axis=0)) * strength
    n = np.dstack([-gx, gy, np.ones_like(height)])  # OpenGL-style (green up), as Godot reads it
    n /= np.linalg.norm(n, axis=2, keepdims=True)
    return (n * 0.5 + 0.5)


# The seed each set was made from, chosen on the contact sheet; `make` uses these unless --pick says otherwise
# (sets.json records the seed too, but it is gitignored with the sets).
PICKED = {"plaster": 1, "brick": 2, "flint": 1, "rubble": 1, "ashlar": 0, "slate": 1, "clay_tile": 2,
          "stone_slate": 1, "thatch": 1}
# The share of each photo's height cut off its top before it is made to tile: the roof photos show the ridge
# and a strip of sky there.
CROP_TOP = {"clay_tile": 0.12, "stone_slate": 0.08, "thatch": 0.3}


def make(picks: dict[str, int]) -> None:
    picks = {**PICKED, **picks}
    base, _ = _dirs()
    OUT.mkdir(parents=True, exist_ok=True)
    info = {}
    for name, (_, size_m, (r_dark, r_light)) in SETS.items():
        src = base / name / f"seed_{picks.get(name, 0)}.png"
        if not src.exists():
            print(f"{name}: no photo ({src}): run `generate` first")
            continue
        photo = Image.open(src)
        cut = int(photo.height * CROP_TOP.get(name, 0.0))
        if cut:  # keep it square: crop the sides by as much
            photo = photo.crop((cut // 2, cut, photo.width - (cut - cut // 2), photo.height))
        a = _tile(_even(photo))
        img = Image.fromarray((a * 255).astype(np.uint8)).resize((SIZE, SIZE), Image.LANCZOS)
        a = np.asarray(img, dtype=np.float32) / 255.0
        lum = a @ np.array([0.299, 0.587, 0.114], dtype=np.float32)
        hp = lum - np.asarray(Image.fromarray((lum * 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(6)),
                              dtype=np.float32) / 255.0  # fine relief only: joints sink, faces stand
        img.save(OUT / f"{name}_albedo.png")
        Image.fromarray((_normal(hp) * 255).astype(np.uint8)).save(OUT / f"{name}_normal.png")
        t = (lum - lum.min()) / max(1e-4, lum.max() - lum.min())
        rough = r_dark + (r_light - r_dark) * t
        Image.fromarray((np.clip(rough, 0, 1) * 255).astype(np.uint8)).convert("RGB").save(OUT / f"{name}_rough.png")
        info[name] = {"mean": [round(float(v), 4) for v in a.reshape(-1, 3).mean(axis=0)], "size_m": size_m,
                      "seed": picks.get(name, 0)}
        print(f"{name}: seed {picks.get(name, 0)} -> {OUT / name}_*.png, mean {info[name]['mean']}")
    old = json.loads((OUT / "sets.json").read_text("utf-8")) if (OUT / "sets.json").exists() else {}
    old.update(info)
    (OUT / "sets.json").write_text(json.dumps(old, indent=2) + "\n", "utf-8", newline="\n")
    _import()


def _import() -> None:
    """Import the sets into Godot with mipmaps (they tile across whole walls) and the normal maps as normal maps:
    import once to write the .import files, set those two, import again."""
    from assetgarden.stages.godot_import import GODOT_PROJECT, godot_exe

    exe = godot_exe(load_project().config)
    run = lambda: subprocess.run([exe, "--headless", "--path", str(GODOT_PROJECT), "--import"],  # noqa: E731
                                 capture_output=True, timeout=600)
    run()
    for imp in OUT.glob("*.png.import"):
        text = imp.read_text("utf-8")
        text = text.replace("mipmaps/generate=false", "mipmaps/generate=true")
        if imp.name.endswith("_normal.png.import"):
            text = text.replace("compress/normal_map=0", "compress/normal_map=1")
        imp.write_text(text, "utf-8", newline="\n")
    run()


def sheet() -> None:
    base, _ = _dirs()
    cell = 256
    rows = [n for n in SETS if (base / n).exists()]
    im = Image.new("RGB", (cell * SEEDS, cell * len(rows)), (40, 40, 40))
    for r, n in enumerate(rows):
        for s in range(SEEDS):
            p = base / n / f"seed_{s}.png"
            if p.exists():
                im.paste(Image.open(p).convert("RGB").resize((cell, cell)), (s * cell, r * cell))
    out = base / "sheet.png"
    im.save(out)
    print(out, rows)


if __name__ == "__main__":
    cmd = sys.argv[1] if len(sys.argv) > 1 else ""
    if cmd == "generate":
        generate()
    elif cmd == "make":
        picks = {}
        for a in sys.argv[2:]:
            if a.startswith("--pick"):
                continue
            for kv in a.split(","):
                if "=" in kv:
                    k, v = kv.split("=")
                    picks[k] = int(v)
        make(picks)
    elif cmd == "sheet":
        sheet()
    else:
        print(__doc__)
