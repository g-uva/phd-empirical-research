#!/usr/bin/env bash
set -euo pipefail
cd -- "$(dirname -- "$0")"
if [[ $(uname -s) != Linux ]]; then
  echo 'Build and run this example on the Linux GPU VM.' >&2
  exit 2
fi
"${NVCC:-nvcc}" -O2 -lineinfo -std=c++17 --cudart shared \
  mlp.cu -lcublas -lnvidia-ml -o mlp
echo 'Built ./mlp. Run ./mlp 128 100, then sudo bpftrace -c "./mlp 128 100" trace.bt'