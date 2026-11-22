@echo off
REM Usage: run_in_env.cmd <script.py> [args...]  -- runs inside the trellis2 venv with MSVC + CUDA on PATH.
call "C:\Program Files (x86)\Microsoft Visual Studio\2022\BuildTools\VC\Auxiliary\Build\vcvars64.bat" >nul
if errorlevel 1 exit /b 1
set "CUDA_HOME=C:\Program Files\NVIDIA GPU Computing Toolkit\CUDA\v12.2"
set "CUDA_PATH=%CUDA_HOME%"
set "PATH=%CUDA_HOME%\bin;%PATH%"
set TORCH_CUDA_ARCH_LIST=8.9
set NVCC_APPEND_FLAGS=-allow-unsupported-compiler -D_ALLOW_COMPILER_AND_STL_VERSION_MISMATCH
set HF_HOME=D:\AssetGarden\hf_cache
set ATTN_BACKEND=sdpa
REM sparse (varlen) attention has no sdpa path; flash-attn is not built on Windows, so use xformers
set SPARSE_ATTN_BACKEND=xformers
set OPENCV_IO_ENABLE_OPENEXR=1
D:\AssetGarden\venvs\trellis2-py311\Scripts\python.exe -I %*
