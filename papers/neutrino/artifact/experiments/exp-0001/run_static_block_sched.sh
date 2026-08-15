#!/usr/bin/env bash
set -euo pipefail

artifact_root=$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)
workdir=${NEUTRINO_WORKDIR:-$(mktemp -d /tmp/neutrino-block-sched.XXXXXX)}
trace_zip=${NEUTRINO_TRACE_ZIP:-$artifact_root/evaluation/trace.zip}
trace_url=https://pub-eef24bf0aa5b4950860ea28dfbe39d8c.r2.dev/trace.zip
trace_sha256=172d1bc569eb760afa98ccd090a19d9907346fdbd4e5d73b97f46216807a8961

mkdir -p "$workdir/input"
if [[ ! -f "$trace_zip" ]]; then
  trace_zip="$workdir/trace.zip"
  echo "Downloading the authors' collected trace archive..."
  curl --fail --location "$trace_url" --output "$trace_zip"
fi

printf '%s  %s\n' "$trace_sha256" "$trace_zip" | sha256sum --check --status || {
  echo "Trace archive checksum mismatch: $trace_zip" >&2
  exit 1
}

unzip -q "$trace_zip" \
  'block_sched/block_sched.py' \
  'block_sched/Jan_23_06_27_37_268336/result/0.486795.bin' \
  -d "$workdir/input"

python3 -m venv "$workdir/venv"
"$workdir/venv/bin/python" -m pip install --upgrade pip
"$workdir/venv/bin/python" -m pip install 'numpy==2.5.1'

echo "Running the CPU-only Neutrino block-scheduling analysis..."
"$workdir/venv/bin/python" \
  "$workdir/input/block_sched/block_sched.py" \
  "$workdir/input/block_sched/Jan_23_06_27_37_268336/result/0.486795.bin"
