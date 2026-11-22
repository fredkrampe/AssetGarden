#!/usr/bin/env bash
# Build the TRELLIS.2 environment on Windows (Git Bash). Needs patched sources in D:/AssetGarden/src
# (TRELLIS.2/o-voxel, FlexGEMM) -- see notes in the project README. Python 3.11 is required:
# 3.10.7's inspect.getsource truncates kernels with lambda decorators, which breaks Triton/FlexGEMM.
set -euo pipefail
VENV=D:/AssetGarden/venvs/trellis2-py311
PY=$VENV/Scripts/python.exe
cd "$(dirname "$0")/.."

uv venv "$VENV" --python 3.11
uv pip install --python "$PY" torch==2.6.0 torchvision==0.21.0 --index-url https://download.pytorch.org/whl/cu124
uv pip install --python "$PY" imageio imageio-ffmpeg tqdm easydict opencv-python-headless ninja trimesh \
  transformers tensorboard pandas lpips zstandard kornia timm pillow \
  "git+https://github.com/EasternJournalist/utils3d.git@9a4eb15e4021b67b12c460c7057d642626897ec8"
# torch 2.6 pairs with Triton 3.2; uv would otherwise pick a much newer triton-windows
uv pip install --python "$PY" "triton-windows<3.3"

for pkg in 'nvdiffrast' 'CuMesh' 'FlexGEMM'; do
  echo "== building $pkg"
  cmd //c "scripts\\build_env.cmd D:\\AssetGarden\\src\\$pkg" > "D:/AssetGarden/build2_$pkg.log" 2>&1 \
    || { echo "FAILED $pkg (see D:/AssetGarden/build2_$pkg.log)"; exit 1; }
done
echo "== building o-voxel"
cmd //c "scripts\\build_env.cmd D:\\AssetGarden\\src\\TRELLIS.2\\o-voxel --no-deps" > "D:/AssetGarden/build2_ovoxel.log" 2>&1 \
  || { echo "FAILED o-voxel"; exit 1; }
echo "ALL BUILT"

# --- Source patches required on Windows/MSVC (applied to local clones; re-apply after re-cloning) ---
# CuMesh  src/dtypes.cuh : make Vec3f()/Vec3f(..)/QEM()/QEM::zero() `__host__ __device__`.
#   CUB's segmented reduce builds its initial value on the host; with device-only ctors it was
#   uninitialised memory -> random garbage vertices (z ~ -4e35) from fill_holes -> long streaks.
# o-voxel: flexible_dual_grid.cpp (1e-6d -> 1e-6, 0.0d -> 0.0); filter_parent/filter_neighbor/svo.cpp
#   (cast sizes to int64_t in braced init).
# FlexGEMM: sparse_neighbor_map.cu (hoist data_ptr<T>() into locals; explicit torch::Tensor types).
