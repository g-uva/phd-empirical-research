#!/usr/bin/env bash
set -euo pipefail

artifact_root=$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)
environment_dir=${1:?Usage: prepare_gpu_env.sh /absolute/path/to/venv}
bootstrap_python=${NEUTRINO_PYTHON_BOOTSTRAP:-python3.11}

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
  'numpy==2.1.2' 'torch==2.5.0' 'triton==3.0.0'
"$environment_dir/bin/python" -m pip install "$artifact_root"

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
