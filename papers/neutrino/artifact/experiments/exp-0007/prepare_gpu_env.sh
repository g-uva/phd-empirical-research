#!/usr/bin/env bash
set -euo pipefail

artifact_root=$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)
environment_dir=${1:?Usage: prepare_gpu_env.sh /absolute/path/to/venv}
bootstrap_python=${NEUTRINO_PYTHON_BOOTSTRAP:-python3.11}
build_source="$environment_dir/source"
pip_cache_dir=${NEUTRINO_PIP_CACHE_DIR:-$(dirname "$environment_dir")/pip-cache}

mkdir -p "$pip_cache_dir"
export PIP_CACHE_DIR="$pip_cache_dir"

if [[ ${SLURM_JOB_ID:-} == "" ]]; then
  echo "Run this inside a DAS-6 GPU allocation, not on a login node." >&2
  exit 1
fi
if [[ ${CUDA_VISIBLE_DEVICES:-} == "" || ${CUDA_VISIBLE_DEVICES:-} == "NoDevFiles" ]]; then
  echo "SLURM did not allocate a visible GPU (--gres=gpu:1 is required)." >&2
  exit 1
fi
for command_name in nvidia-smi cuobjdump ptxas cc nm; do
  command -v "$command_name" >/dev/null || {
    echo "Missing required command: $command_name" >&2
    exit 1
  }
done

nvidia-smi --query-gpu=name,compute_cap,driver_version \
  --format=csv,noheader
command -v "$bootstrap_python" >/dev/null || {
  echo "Missing Python bootstrap command: $bootstrap_python" >&2
  exit 1
}
"$bootstrap_python" -m venv "$environment_dir"
"$environment_dir/bin/python" -m pip install --upgrade pip
"$environment_dir/bin/python" -m pip install \
  'numpy==2.1.2' 'torch==2.5.0' 'triton==3.1.0' 'toml==0.10.2'
mkdir -p "$build_source"
cp -a "$artifact_root/." "$build_source/"
(
  cd "$build_source"
  "$environment_dir/bin/python" neutrino/build.py
)
"$environment_dir/bin/python" -m pip install "$build_source"

python_site=$(
  "$environment_dir/bin/python" -c \
    'import sysconfig; print(sysconfig.get_paths()["purelib"])'
)
wheel_library_path=$(
  find "$python_site/nvidia" -mindepth 2 -maxdepth 2 -type d -name lib -print \
    | sort | paste -sd: -
)
if [[ $wheel_library_path != "" ]]; then
  export LD_LIBRARY_PATH="$wheel_library_path${LD_LIBRARY_PATH:+:$LD_LIBRARY_PATH}"
fi
for built_file in config.toml libcuda.so.1 preload.so; do
  [[ -f "$python_site/neutrino/build/$built_file" ]] || {
    echo "Installed Neutrino wheel lacks native asset: $built_file" >&2
    exit 1
  }
done

"$environment_dir/bin/python" - <<'PY'
import torch
import triton
assert torch.cuda.is_available(), "PyTorch cannot see the allocated CUDA GPU"
print("torch", torch.__version__)
print("triton", triton.__version__)
print("gpu", torch.cuda.get_device_name(0))
PY
"$environment_dir/bin/neutrino" --help >/dev/null
echo "Prepared Neutrino GPU environment: $environment_dir"
