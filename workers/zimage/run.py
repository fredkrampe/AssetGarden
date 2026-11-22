"""Concept-image worker: Z-Image-Turbo via diffusers, plus background/shadow removal.

Usage: python run.py <job.json>
Job file: {"hf_home": str, "jobs": [{"id", "prompt", "negative", "seed_base"?, "seeds", "size", "out_dir"}]}
Writes <out_dir>/seed_<n>.png (raw) and <out_dir>/seed_<n>_cut.png (RGBA cutout, shadow removed).
Skips seeds already present; backfills missing cutouts.
"""
import json
import os
import sys
from pathlib import Path


def main(job_file: str) -> None:
    spec = json.loads(Path(job_file).read_text("utf-8"))
    hf_home = Path(spec["hf_home"])
    os.environ["HF_HOME"] = str(hf_home)
    os.environ["U2NET_HOME"] = str(hf_home.parent / "rembg_models")  # keep rembg weights off C:

    import torch
    from diffusers import ZImagePipeline
    from PIL import Image
    from rembg import new_session, remove

    cutter = new_session("isnet-general-use")
    pipe = None  # load the big model only if something needs generating

    def harden(rgba: "Image.Image") -> "Image.Image":
        """Make alpha binary and fill small see-through patches (glowing parts that the
        matting model mistakes for white background). Large openings (bench arm loops,
        gaps between slats) are real and stay open."""
        import numpy as np
        from scipy import ndimage as ndi

        a = np.asarray(rgba.getchannel("A"), dtype=np.float32) / 255.0
        mask = a > 0.3
        labels, n = ndi.label(mask)
        if n:  # drop specks, keep real parts (incl. small floating motes)
            sizes = ndi.sum(mask, labels, range(1, n + 1))
            keep = np.isin(labels, 1 + np.flatnonzero(sizes >= mask.sum() * 0.0005))
            mask = keep
        holes = ndi.binary_fill_holes(mask) & ~mask
        hl, hn = ndi.label(holes)
        if hn:
            hs = ndi.sum(holes, hl, range(1, hn + 1))
            small = np.isin(hl, 1 + np.flatnonzero(hs < mask.sum() * 0.01))
            mask = mask | small
        alpha = Image.fromarray((mask * 255).astype("uint8"))
        alpha = alpha.filter(__import__("PIL.ImageFilter", fromlist=["x"]).GaussianBlur(0.8))
        out = rgba.copy()
        out.putalpha(alpha)
        return out

    def cut(src: Path, dst: Path) -> None:
        rgba = harden(remove(Image.open(src).convert("RGB"), session=cutter))
        bbox = rgba.getchannel("A").point(lambda v: 255 if v > 16 else 0).getbbox()
        if bbox:  # crop to the object with a small margin, square canvas
            l, t, r, b = bbox
            side = int(max(r - l, b - t) * 1.1)
            cx, cy = (l + r) // 2, (t + b) // 2
            canvas = Image.new("RGBA", (side, side), (0, 0, 0, 0))
            canvas.paste(rgba, (side // 2 - cx, side // 2 - cy))
            rgba = canvas
        rgba.save(dst)

    for job in spec["jobs"]:
        out = Path(job["out_dir"])
        out.mkdir(parents=True, exist_ok=True)
        (out / "prompt.txt").write_text(job["prompt"], encoding="utf-8")
        base = job.get("seed_base", 0)
        for seed in range(base, base + job["seeds"]):
            raw, cutout = out / f"seed_{seed}.png", out / f"seed_{seed}_cut.png"
            if not raw.exists():
                if pipe is None:
                    pipe = ZImagePipeline.from_pretrained(
                        "Tongyi-MAI/Z-Image-Turbo", dtype=torch.bfloat16, low_cpu_mem_usage=False
                    ).to("cuda")
                # Turbo is distilled without CFG: guidance 0, so the negative prompt is unused.
                pipe(
                    prompt=job["prompt"], height=job["size"], width=job["size"],
                    num_inference_steps=9,  # 8 DiT forwards
                    guidance_scale=0.0,
                    generator=torch.Generator("cuda").manual_seed(seed),
                ).images[0].save(raw)
                print(f"[zimage] {job['id']} seed {seed} -> {raw}", flush=True)
            if not cutout.exists():
                cut(raw, cutout)
                print(f"[zimage] {job['id']} seed {seed} cutout -> {cutout}", flush=True)


if __name__ == "__main__":
    main(sys.argv[1])
