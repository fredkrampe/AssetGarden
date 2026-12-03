#!/usr/bin/env bash
# Build the SkinTokens environment (the auto-rigger behind `ag rig`, docs/rigging.md) on Windows (Git Bash).
# SkinTokens: https://github.com/VAST-AI-Research/SkinTokens (MIT), model weights from Hugging Face VAST-AI/SkinTokens.
# The clone stays unpatched: workers/skintokens/run.py makes its Windows changes at run time.
# Built and tested with Python 3.11.10, torch 2.7.0+cu128, transformers 5.25.1, diffusers 0.35.2, bpy 5.0.1,
# SkinTokens commit 273b691.
set -euo pipefail
SRC=D:/AssetGarden/src/SkinTokens
VENV=D:/AssetGarden/venvs/skintokens
PY=$VENV/Scripts/python.exe

[ -d "$SRC" ] || git clone https://github.com/VAST-AI-Research/SkinTokens.git "$SRC"
git -C "$SRC" checkout 273b691d35989d71cd17ff2895fdc735097b92d1

uv venv "$VENV" --python 3.11
uv pip install --python "$PY" torch==2.7.0 torchvision==0.22.0 --index-url https://download.pytorch.org/whl/cu128
uv pip install --python "$PY" -r "$SRC/requirements.txt"
# not in its requirements: scipy is imported by the data code; diffusers 0.36+ dropped a LayerNorm it imports
uv pip install --python "$PY" scipy "diffusers==0.35.2"
# flash-attn is not installed: workers/skintokens/shim/ stands in for it

# the two checkpoints (about 1.6 GB) into $SRC/experiments and the Qwen3-0.6B config into $SRC/models
(cd "$SRC" && "$PY" download.py --model)
echo "SkinTokens ready: set rig.python to $PY and rig.repo to $SRC in config.yaml"
