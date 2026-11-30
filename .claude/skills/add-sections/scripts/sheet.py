"""Tile each section's `ag world NAME --shots` pictures into one contact sheet, so a batch reviews in a few images.

Run from the repo root (after the shots are rendered):
    uv run python .claude/skills/add-sections/scripts/sheet.py name1 name2 ... [--out DIR] [--cols 3] [--width 640]

Writes <out>/<name>_sheet.png per section (default out: <data_root>/qa/world/sheets) and prints the paths. The
overview is drawn at double size across the top, the walk shots in a grid below, each labelled with its file name.
Shots older than the section's YAML are flagged STALE in the label: re-render before judging them.
"""
import argparse
import sys
from pathlib import Path

from PIL import Image, ImageDraw

sys.path.insert(0, '.')
from assetgarden.cli import load_project


def label(img, text, stale):
    d = ImageDraw.Draw(img)
    w = int(d.textlength(text)) + 10
    d.rectangle([0, 0, w, 16], fill=(160, 20, 20) if stale else (0, 0, 0))
    d.text((5, 2), text, fill=(255, 255, 255))


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument('names', nargs='+')
    ap.add_argument('--out')
    ap.add_argument('--cols', type=int, default=3)
    ap.add_argument('--width', type=int, default=640, help='width of one walk shot on the sheet')
    a = ap.parse_args()
    root = Path(load_project().config.data_root) / 'qa' / 'world'
    out = Path(a.out) if a.out else root / 'sheets'
    out.mkdir(parents=True, exist_ok=True)
    for name in a.names:
        d = root / name
        shots = sorted(d.glob('*.png'))
        if not shots:
            print(f'{name}: no shots in {d} (run `uv run ag world {name} --shots`)')
            continue
        yml = Path(f'godot/world/sections/{name}.yaml')
        newest = yml.stat().st_mtime if yml.exists() else 0
        over = [p for p in shots if p.name.startswith('00_')]
        walks = [p for p in shots if not p.name.startswith('00_')]
        w = a.width
        first = Image.open(shots[0])
        h = round(w * first.height / first.width)
        cols = a.cols
        rows = (len(walks) + cols - 1) // cols
        top_w, top_h = (2 * w, 2 * h) if over else (0, 0)
        sheet = Image.new('RGB', (cols * w, top_h + rows * h), (30, 30, 30))
        if over:
            im = Image.open(over[0]).convert('RGB').resize((top_w, top_h))
            ostale = over[0].stat().st_mtime < newest
            label(im, f'{name} / {over[0].name}' + (' STALE' if ostale else ''), ostale)
            sheet.paste(im, ((cols * w - top_w) // 2, 0))
        for k, p in enumerate(walks):
            im = Image.open(p).convert('RGB').resize((w, h))
            stale = p.stat().st_mtime < newest
            label(im, p.name + (' STALE' if stale else ''), stale)
            sheet.paste(im, ((k % cols) * w, top_h + (k // cols) * h))
        path = out / f'{name}_sheet.png'
        sheet.save(path)
        print(path)


if __name__ == '__main__':
    main()
