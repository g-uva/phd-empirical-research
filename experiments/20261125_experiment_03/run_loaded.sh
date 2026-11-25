#!/usr/bin/env bash
set -euo pipefail

experiment_dir=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)
build_dir=$(mktemp -d)
workload_pid=

cleanup() {
    if [[ -n "$workload_pid" ]]; then
        kill "$workload_pid" 2>/dev/null || true
        wait "$workload_pid" 2>/dev/null || true
    fi
    rm -rf -- "$build_dir"
}
trap cleanup EXIT
trap 'exit 130' INT
trap 'exit 143' TERM

gpu_uuid=$(nvidia-smi -i 0 --query-gpu=uuid --format=csv,noheader)
nvcc -arch=sm_86 -O3 "$experiment_dir/workload.cu" -o "$build_dir/workload"
CUDA_VISIBLE_DEVICES="$gpu_uuid" "$build_dir/workload" >"$build_dir/workload.log" 2>&1 &
workload_pid=$!

for ((attempt = 0; attempt < 100; attempt++)); do
    if grep -qx ready "$build_dir/workload.log"; then
        break
    fi
    if ! kill -0 "$workload_pid" 2>/dev/null; then
        break
    fi
    sleep 0.05
done
if ! grep -qx ready "$build_dir/workload.log"; then
    cat "$build_dir/workload.log" >&2
    echo "CUDA workload did not become ready." >&2
    exit 1
fi

echo "CUDA workload active on $gpu_uuid. Polling for 8 seconds."
python3 "$experiment_dir/gpu_polling.py" --seconds 8
if ! kill -0 "$workload_pid" 2>/dev/null; then
    cat "$build_dir/workload.log" >&2
    echo "CUDA workload ended before the polling window could be verified." >&2
    exit 1
fi
if ! wait "$workload_pid"; then
    cat "$build_dir/workload.log" >&2
    exit 1
fi
workload_pid=
cat "$build_dir/workload.log"
