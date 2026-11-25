#!/usr/bin/env bash
set -euo pipefail

exec nvidia-smi -i 0 --query-gpu=timestamp,utilization.gpu,power.draw --format=csv -lms 250
