#!/usr/bin/env bash
# Resource selection is supplied by submit_das6.sh so it remains configurable.
# The defaults match the A6000 nodes observed in the DAS-6 defq partition.
set -eo pipefail

. /etc/bashrc
. /etc/profile.d/lmod.sh
set -u
module load "${NEUTRINO_CUDA_MODULE:-cuda12.6/toolkit}"

experiment_dir=${NEUTRINO_EXPERIMENT_DIR:?Set NEUTRINO_EXPERIMENT_DIR to the repository experiment directory}
"$experiment_dir/run_gpu.sh"
