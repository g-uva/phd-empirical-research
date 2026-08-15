#!/usr/bin/env bash
# Resource selection is supplied by submit_das6.sh so it remains configurable.
# The defaults follow the official DAS-6 A4000 example.
set -euo pipefail

. /etc/bashrc
. /etc/profile.d/lmod.sh
module load "${NEUTRINO_CUDA_MODULE:-cuda12.3/toolkit}"

experiment_dir=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
"$experiment_dir/run_gpu.sh"
