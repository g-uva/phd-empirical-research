#!/usr/bin/env bash
set -euo pipefail

script_dir=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
repo_root=$(git -C "$script_dir" rev-parse --show-toplevel)
linux_dir="$repo_root/papers/profinfer/artifact/Linux"
library_dir="$repo_root/llama.cpp/build/bin"

cd "$linux_dir"
sudo env LD_LIBRARY_PATH="$library_dir" \
  /usr/bin/python3 run_llama.py \
  --config ../experiments/exp-0016/config/config.json
