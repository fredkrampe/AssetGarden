@echo off
REM Usage: build_env.cmd <package-dir> [extra pip args...]
REM Builds one CUDA extension into the trellis2 venv with MSVC + CUDA toolkit on PATH.
call "C:\Program Files (x86)\Microsoft Visual Studio\2022\BuildTools\VC\Auxiliary\Build\vcvars64.bat" >nul
if errorlevel 1 exit /b 1
set "CUDA_HOME=C:\Program Files\NVIDIA GPU Computing Toolkit\CUDA\v12.2"
set "CUDA_PATH=%CUDA_HOME%"
set "PATH=%CUDA_HOME%\bin;%PATH%"
set TORCH_CUDA_ARCH_LIST=8.9
REM CUDA 12.2 rejects the newer MSVC toolset; NVIDIA's documented override:
REM MSVC 14.44 STL also wants CUDA >= 12.4; Microsoft's documented macro skips that check:
set NVCC_APPEND_FLAGS=-allow-unsupported-compiler -D_ALLOW_COMPILER_AND_STL_VERSION_MISMATCH
set DISTUTILS_USE_SDK=1
set MAX_JOBS=4
set "PKG=%~1"
shift
uv pip install --python D:\AssetGarden\venvs\trellis2-py311\Scripts\python.exe --no-build-isolation "%PKG%" %1 %2 %3 %4 %5
