#!/usr/bin/env bash
set -euo pipefail

repository_root=$(git rev-parse --show-toplevel)
linux_dir="$repository_root/papers/profinfer/artifact/Linux"
experiment_dir="$repository_root/papers/profinfer/artifact/experiments/exp-0015"
output_dir=/var/scratch/gferreir/phd/profinfer-viz-exp-0015
python_bin=${PROFINFER_PYTHON:-/home/gferreir/.pyenv/versions/3.11.9/bin/python}
viz_libraries=${PROFINFER_VIZ_LIBS:-/var/scratch/gferreir/phd/profinfer-viz-libs}

mkdir -p "$output_dir/matplotlib"
export MPLBACKEND=Agg
export MPLCONFIGDIR="$output_dir/matplotlib"
export PYTHONPATH="$viz_libraries:$linux_dir"

cd "$linux_dir"
"$python_bin" scripts/draw_dag.py --config ../experiments/exp-0015/config/dag.json
"$python_bin" scripts/gen_trace_events.py --config ../experiments/exp-0015/config/timeline.json
"$python_bin" "$experiment_dir/validate_outputs.py" "$output_dir"
