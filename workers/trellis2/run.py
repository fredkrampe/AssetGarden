"""Image-to-3D worker: TRELLIS.2-4B. Runs inside the trellis2-py311 venv via scripts/run_in_env.cmd.

Usage: run_in_env.cmd run.py <job.json>
Job file: {"hf_home", "repo_dir", "jobs": [{"id", "image", "out_glb", "seed", "texture_size", "decimation_target",
           "pipeline_type" (optional: "512" | "1024" | "1024_cascade" | "1536_cascade")}]}
Input images must be RGBA cutouts (alpha used directly, so the background-removal model is never loaded).
Writes a PBR GLB per job. Skips jobs whose out_glb exists.
"""
import json
import os
import sys
import warnings
from pathlib import Path

# cumesh (third-party, in this venv) calls torch.cross without `dim` and PyTorch warns on every run.
# Harmless: its vectors are (N, 3) so the default dimension is the right one. Silence just that message
# here rather than patching the installed package, which a venv rebuild would overwrite.
warnings.filterwarnings("ignore", message="Using torch.cross without specifying the dim arg", category=UserWarning)

os.environ.setdefault("PYTORCH_CUDA_ALLOC_CONF", "expandable_segments:True")


class _NoRembg:
    """Stand-in for BiRefNet/RMBG-2.0: our inputs already have alpha, so it is never called."""

    def __init__(self, **kwargs):
        pass

    def to(self, *_):
        return self

    def cpu(self):
        return self

    def __call__(self, image):
        raise RuntimeError("input image has no transparency; supply an RGBA cutout")


def main(job_file: str) -> None:
    spec = json.loads(Path(job_file).read_text("utf-8"))
    os.environ["HF_HOME"] = spec["hf_home"]
    sys.path.insert(0, spec["repo_dir"])  # official microsoft/TRELLIS.2 checkout (not pip-installed)

    import torch
    from PIL import Image

    import trellis2.pipelines.rembg as rembg_mod
    rembg_mod.BiRefNet = _NoRembg  # pipeline.json names BiRefNet; replace before from_pretrained
    from trellis2.pipelines import Trellis2ImageTo3DPipeline
    import o_voxel

    pipe = Trellis2ImageTo3DPipeline.from_pretrained("microsoft/TRELLIS.2-4B")
    pipe.cuda()

    for job in spec["jobs"]:
        out = Path(job["out_glb"])
        if out.exists():
            continue
        out.parent.mkdir(parents=True, exist_ok=True)
        image = Image.open(job["image"]).convert("RGBA")
        # pipeline_type None = the model default (1024_cascade). "512" is the low-memory fallback:
        # 1024_cascade never drops below 1024^3, so bulky solid shapes (e.g. a boulder) produce far
        # more voxels than the decoder can hold in 24 GB of VRAM.
        mesh = pipe.run(image, seed=job.get("seed", 0), pipeline_type=job.get("pipeline_type"))[0]
        print(f"[trellis2] {job['id']} decoded: {mesh.vertices.shape[0]:,} vertices, {mesh.faces.shape[0]:,} faces, "
              f"{mesh.coords.shape[0]:,} voxels", flush=True)
        # CuMesh/nvdiffrast allocate VRAM outside PyTorch; hand back PyTorch's cached blocks first.
        torch.cuda.empty_cache()
        mesh.simplify(16777216)  # nvdiffrast face limit, as in the official example
        torch.cuda.empty_cache()
        glb = o_voxel.postprocess.to_glb(
            vertices=mesh.vertices,
            faces=mesh.faces,
            attr_volume=mesh.attrs,
            coords=mesh.coords,
            attr_layout=mesh.layout,
            voxel_size=mesh.voxel_size,
            aabb=[[-0.5, -0.5, -0.5], [0.5, 0.5, 0.5]],
            decimation_target=job.get("decimation_target", 300000),
            texture_size=job.get("texture_size", 2048),
            remesh=True,
            remesh_band=1,
            remesh_project=0,
            verbose=False,
        )
        glb.export(str(out), extension_webp=False)  # plain PNG textures: friendlier to Blender/Godot
        print(f"[trellis2] {job['id']} -> {out}", flush=True)
        torch.cuda.empty_cache()


if __name__ == "__main__":
    main(sys.argv[1])
