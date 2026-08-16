#!/usr/bin/env bash
set -euo pipefail

experiment_dir=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
environment_dir=${1:?Usage: submit_das6.sh /absolute/path/to/prepared/venv}
partition=${NEUTRINO_SLURM_PARTITION:-defq}
constraint=${NEUTRINO_GPU_CONSTRAINT:-A6000}
time_limit=${NEUTRINO_TIME_LIMIT:-00:15:00}
cuda_module=${NEUTRINO_CUDA_MODULE:-cuda12.6/toolkit}
run_root=${NEUTRINO_RUN_ROOT:-$(cd "$experiment_dir/../.." && pwd)/local-runs}

if ! command -v sbatch >/dev/null; then
  if command -v module >/dev/null; then
    module load prun
  fi
fi
command -v sbatch >/dev/null || {
  echo "sbatch is unavailable; run this from a DAS-6 login node after 'module load prun'." >&2
  exit 1
}
[[ "$environment_dir" = /* ]] || {
  echo "The virtual-environment path must be absolute and visible on the compute node." >&2
  exit 1
}

mkdir -p "$run_root"
sbatch \
  --job-name=neutrino-exp-0007 \
  --partition="$partition" \
  --nodes=1 \
  --constraint="$constraint" \
  --gres=gpu:1 \
  --time="$time_limit" \
  --output="$run_root/slurm-%j.out" \
  --error="$run_root/slurm-%j.err" \
  --export="ALL,NEUTRINO_ENV=$environment_dir,NEUTRINO_CUDA_MODULE=$cuda_module,NEUTRINO_RUN_ROOT=$run_root,NEUTRINO_EXPERIMENT_DIR=$experiment_dir" \
  "$experiment_dir/das6.sbatch"
