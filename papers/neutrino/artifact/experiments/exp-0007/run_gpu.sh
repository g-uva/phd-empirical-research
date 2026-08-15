#!/usr/bin/env bash
set -euo pipefail

experiment_dir=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
artifact_root=$(cd "$experiment_dir/../.." && pwd)
environment_dir=${NEUTRINO_ENV:?Set NEUTRINO_ENV to the prepared virtual environment}
run_root=${NEUTRINO_RUN_ROOT:-$artifact_root/local-runs}
job_id=${SLURM_JOB_ID:-manual}
run_dir="$run_root/exp-0007-$job_id"

if [[ ${SLURM_JOB_ID:-} == "" ]]; then
  echo "This dynamic GPU experiment must run inside a SLURM allocation." >&2
  exit 1
fi
if [[ ${CUDA_VISIBLE_DEVICES:-} == "" || ${CUDA_VISIBLE_DEVICES:-} == "NoDevFiles" ]]; then
  echo "No SLURM-allocated GPU is visible." >&2
  exit 1
fi
for required_file in \
  "$environment_dir/bin/python" \
  "$environment_dir/bin/neutrino"; do
  [[ -x "$required_file" ]] || {
    echo "Missing prepared executable: $required_file" >&2
    exit 1
  }
done

mkdir -p "$run_dir/trace"
env | sort >"$run_dir/environment.txt"
"$environment_dir/bin/python" -m pip freeze >"$run_dir/python-packages.txt"
nvidia-smi -q >"$run_dir/nvidia-smi.txt"
printf '%s\n' \
  "neutrino -p block_sched --callback $artifact_root/neutrino/tools/block_sched_callback.py --kernel zero_kernel --tracedir $run_dir/trace $environment_dir/bin/python $experiment_dir/workload.py" \
  >"$run_dir/command.txt"

set +e
"$environment_dir/bin/neutrino" \
  -p block_sched \
  --callback "$artifact_root/neutrino/tools/block_sched_callback.py" \
  --kernel zero_kernel \
  --tracedir "$run_dir/trace" \
  "$environment_dir/bin/python" "$experiment_dir/workload.py" \
  >"$run_dir/stdout.log" 2>"$run_dir/stderr.log"
status=$?
set -e
printf '%s\n' "$status" >"$run_dir/exit-status.txt"

find "$run_dir" -type f ! -name 'files.sha256' -print0 \
  | sort -z | xargs -0 sha256sum \
  >"$run_dir/files.sha256"
echo "Neutrino run directory: $run_dir"
cat "$run_dir/stdout.log"
if [[ $status -ne 0 ]]; then
  cat "$run_dir/stderr.log" >&2
  exit "$status"
fi
if ! find "$run_dir/trace" -type f -name '*.bin' -print -quit | grep -q .; then
  echo "Neutrino exited successfully but produced no binary trace." >&2
  exit 1
fi
echo "dynamic_probe_ok"
