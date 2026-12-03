"""Auto-rig worker: SkinTokens (TokenRig), predicting a skeleton and skin weights for a mesh. Runs in the
skintokens venv (scripts/setup_skintokens_env.sh) with the SkinTokens clone as the working directory.

Usage: python run.py <job.json>
Job file: {"repo_dir", "hf_home", "num_beams", "jobs": [{"id", "in_glb", "out": [npz path per sample],
           "seeds": [seed per sample]}]}
Writes one .npz per sample: vertices, faces (the mesh as SkinTokens saw it, in its frame: the bounding box
centred, the longest side from -1 to 1, Blender axes), joints (J x 3), parents (J, -1 for the root), skin
(vertices x J). The collision hull is left out. Sampling is random, so several seeds give several rigs to choose from (assetgarden/rigging.py
checks them). Skips samples whose npz exists.

On Windows SkinTokens needs two changes, both made here at run time rather than in its clone:
- flash-attn is not built here: shim/flash_attn_interface.py is a stand-in on PyTorch's
  scaled_dot_product_attention (on PYTHONPATH, so the Blender helper process finds it too), and the Qwen3
  transformer is made with attn_implementation "sdpa" instead of "flash_attention_2";
- its Blender helper process dies when it exports a rig, so the rig is written to an .npz here instead (Blender
  binds it to the textured asset later: blender/rig_asset.py).
"""
import json
import os
import sys
import time
from pathlib import Path


SHIM = Path(__file__).resolve().parent / "shim"  # flash_attn_interface.py


def _visible_only(in_glb: Path, out_glb: Path) -> Path:
    """The asset without its collision hull: SkinTokens rigs every mesh in the file, and a hull round the body
    hides the limbs (a sheep's hull is a box over its legs)."""
    import trimesh

    scene = trimesh.load(in_glb, force="scene")
    for name in [n for n in scene.geometry if "colonly" in n or n.endswith("_col")]:
        scene.delete_geometry(name)
    scene.export(out_glb)
    return out_glb


def _sdpa_transformers() -> None:
    import transformers

    orig = transformers.AutoModelForCausalLM.from_config

    def from_config(*args, **kwargs):
        if kwargs.get("attn_implementation") == "flash_attention_2":
            kwargs["attn_implementation"] = "sdpa"
        return orig(*args, **kwargs)

    transformers.AutoModelForCausalLM.from_config = from_config


def main() -> None:
    job = json.loads(Path(sys.argv[1]).read_text("utf-8"))
    os.environ.setdefault("HF_HOME", job["hf_home"])
    os.environ.setdefault("PYTHONIOENCODING", "utf-8")
    os.chdir(job["repo_dir"])
    # the stand-in must reach the Blender helper process too (it imports SkinTokens' model code)
    os.environ["PYTHONPATH"] = os.pathsep.join([str(SHIM), job["repo_dir"], os.environ.get("PYTHONPATH", "")])
    sys.path[:0] = [str(SHIM), job["repo_dir"]]
    _sdpa_transformers()

    import numpy as np
    import torch
    import demo  # SkinTokens' demo.py: model loading and run_rig

    def save(kind, payload):
        asset = payload.get("source_asset") or payload.get("asset")
        out = Path(payload.get("export_path") or payload.get("filepath"))
        np.savez(out, vertices=asset.vertices, faces=asset.faces, joints=asset.joints, parents=asset.parents,
                 skin=asset.skin)
        return "ok"

    orig_post = demo.post_bpy_payload
    demo.post_bpy_payload = lambda kind, payload: save(kind, payload) if kind in ("transfer", "export") \
        else orig_post(kind, payload)

    demo.start_bpy_server()
    demo.wait_for_bpy_server()
    failed = 0
    for j in job["jobs"]:
        visible = None
        for out, seed in zip(j["out"], j["seeds"]):
            out = Path(out)
            if out.exists():
                continue
            out.parent.mkdir(parents=True, exist_ok=True)
            visible = visible or _visible_only(Path(j["in_glb"]), out.parent / "input.glb")
            t0 = time.time()
            torch.manual_seed(seed)
            np.random.seed(seed)
            try:
                demo.run_rig([visible.resolve()], 5, 0.95, 1.0, 2.0, job.get("num_beams", 10), False,
                             False, False, [out.resolve()], demo.MODEL_CKPTS[0], None)
            except Exception as e:  # one bad sample should not lose the others
                print(f"[skintokens] {j['id']} seed {seed}: FAILED {e!r}", flush=True)
                failed += 1
                continue
            d = np.load(out)
            print(f"[skintokens] {j['id']} seed {seed}: {len(d['joints'])} joints | {time.time() - t0:.0f} s", flush=True)
    sys.exit(1 if failed else 0)


if __name__ == "__main__":
    main()
