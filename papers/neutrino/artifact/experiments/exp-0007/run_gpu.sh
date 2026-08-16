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

validation_status=0
: >"$run_dir/validation.log"
if [[ $status -ne 0 ]]; then
  printf 'Neutrino command exited with status %s.\n' "$status" \
    >>"$run_dir/validation.log"
  validation_status=$status
fi
target_kernel_info=$(
  grep -R -l -m1 --include='kernel.info' -x 'zero_kernel' \
    "$run_dir/trace" | head -1 || true
)
if [[ $target_kernel_info == "" ]]; then
  echo "Neutrino recorded no trace for the requested zero_kernel." \
    >>"$run_dir/validation.log"
  validation_status=1
else
  target_kernel_dir=$(dirname "$target_kernel_info")
  target_session_dir=$(dirname "$(dirname "$target_kernel_dir")")
  if grep -E -q 'Traceback \(most recent call last\)' \
      "$target_kernel_dir/process.log"; then
    echo "The requested zero_kernel process log contains a traceback." \
      >>"$run_dir/validation.log"
    validation_status=1
  fi
  if [[ ! -f $target_kernel_dir/probed.bin ]] || \
      ! grep -q '^\[probe\] python succeed$' "$target_session_dir/event.log"; then
    echo "The requested zero_kernel has no successful probe evidence." \
      >>"$run_dir/validation.log"
    validation_status=1
  fi
fi

result_count=$(find "$run_dir/trace" -type f -path '*/result/*.bin' | wc -l)
callback_count=$(
  grep -R -h --include='event.log' '^\[callback\] succeed$' \
    "$run_dir/trace" | wc -l || true
)
summary_count=$(
  grep -E -c \
    '^No\.block:[0-9]+ Running:[0-9]+ Scheduling:[0-9]+\(cycle\)$' \
    "$run_dir/stdout.log" || true
)
non_target_probe_failures=$(
  grep -R -h --include='event.log' '^\[probe\] python failed$' \
    "$run_dir/trace" | wc -l || true
)
printf '%s\n' \
  "target_kernel=zero_kernel" \
  "result_count=$result_count" \
  "callback_count=$callback_count" \
  "summary_count=$summary_count" \
  "non_target_probe_failures=$non_target_probe_failures" \
  >>"$run_dir/validation.log"

if [[ $result_count -eq 0 ]]; then
  echo "Neutrino produced no instrumented result binary." \
    >>"$run_dir/validation.log"
  validation_status=1
fi
if [[ $callback_count -eq 0 ]]; then
  echo "The requested probe produced no successful callback event." \
    >>"$run_dir/validation.log"
  validation_status=1
fi
if [[ $summary_count -eq 0 ]]; then
  echo "The block-scheduling callback produced no valid summary." \
    >>"$run_dir/validation.log"
  validation_status=1
fi
if [[ $result_count -ne $callback_count || $callback_count -ne $summary_count ]]; then
  echo "Result, callback-event and callback-summary counts differ." \
    >>"$run_dir/validation.log"
  validation_status=1
fi
printf '%s\n' "$validation_status" >"$run_dir/validation-status.txt"

find "$run_dir" -type f ! -name 'files.sha256' -print0 \
  | sort -z | xargs -0 sha256sum \
  >"$run_dir/files.sha256"
echo "Neutrino run directory: $run_dir"
cat "$run_dir/stdout.log"
if [[ $validation_status -ne 0 ]]; then
  cat "$run_dir/stderr.log" >&2
  cat "$run_dir/validation.log" >&2
  exit "$validation_status"
fi
echo "dynamic_probe_ok"
