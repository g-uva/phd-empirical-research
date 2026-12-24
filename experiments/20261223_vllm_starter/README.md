# vLLM + bpftime + NVML telemetry smoke test

Tests end-to-end userspace CUDA launch tracing (`bpftime` uprobes on `libcuda.so.1`), NVML telemetry polling, and vLLM `/metrics` scraping under concurrent streaming inference against `Qwen/Qwen2.5-7B-Instruct`.

## Components (`smoke_test/`)

- `cuda_launch.bpf.c` / `cuda_launch.c`: eBPF uprobe program and userspace loader counting `cuLaunchKernel` and `cuGraphLaunch` calls per second via a BPF hash map.
- `nvml_metrics_poller.cpp`: Polls GPU 0 via NVML every 20 ms (power, GPU/memory utilization, SM clock) and scrapes vLLM `http://127.0.0.1:8000/metrics` every 1 s (`num_requests_running`, `num_requests_waiting`, `kv_cache_usage_perc`), writing `telemetry.csv` on `SIGINT`.
- `load_gen.cpp`: Concurrent SSE load generator against `/v1/chat/completions` (`max_tokens=128`, streaming) reporting TTFT and TPOT percentiles (p50, p95, p99).

## Installation

1. System dependencies (Ubuntu/Debian):

```sh
sudo apt update && sudo apt install -y \
  clang llvm llvm-dev libbpf-dev linux-tools-common linux-tools-$(uname -r) \
  libcurl4-openssl-dev libstdc++-12-dev pkg-config \
  libelf1 libelf-dev libssl-dev zlib1g-dev make cmake git \
  libboost-all-dev binutils-dev libyaml-cpp-dev ca-certificates
```

2. vLLM virtual environment:

```sh
python3 -m venv .venv && source .venv/bin/activate
pip install --upgrade pip && pip install vllm
python -c "import torch; print(torch.cuda.is_available(), torch.cuda.get_device_name(0))"
```

3. Build and install `bpftime`:

```sh
cd smoke_test
git clone --recursive https://github.com/eunomia-bpf/bpftime.git
cd bpftime
cmake -Bbuild -DCMAKE_BUILD_TYPE=Release -DBPFTIME_ENABLE_LTO=NO -DBPFTIME_LLVM_JIT=YES
cmake --build build --config Release --target install -j$(nproc)
```

4. Build the smoke test binaries (adjust the `libcuda.so.1` path in `cuda_launch.bpf.c` if `ldconfig -p | grep libcuda.so.1` differs):

```sh
cd smoke_test
make
```

## Run

bpf
Run across three terminals from `smoke_test/`:

```sh
# Terminal 1: load eBPF uprobes into bpftime shared memory
bpftime load ./cuda_launch
# Terminal 2: start vLLM under bpftime userspace instrumentation
source ../.venv/bin/activate
bpftime start vllm serve Qwen/Qwen2.5-7B-Instruct \
  --host 127.0.0.1 --port 8000 --max-model-len 4096

# Terminal 3: poll NVML + /metrics while driving load (4 workers, 10s warmup, 30s measure)
./nvml_metrics_poller telemetry.csv &
./load_gen 4 10 30
kill -INT %1
```

Optional health check on vLLM metrics:

```sh
curl -s http://127.0.0.1:8000/metrics | grep -E "vllm:(num_requests_running|kv_cache_usage_perc)"
```

## Results (2026-12-23)

Captured in `smoke_test/telemetry.csv` on GPU 0 (`NVIDIA RTX PRO 6000 Blackwell Server Edition`, driver `595.112.13`) serving `Qwen/Qwen2.5-7B-Instruct` with `load_gen 4 10 30`.

- Window: 40.900 s, 2,046 samples (50 idle samples before first active scrape, 1,996 active samples with `req_running > 0`).
- Poll cadence: 19.635 / 19.999 / 20.331 ms (min / median / max).
- Power update cadence: 403 observed power changes, 99.654 / 100.002 / 200.005 ms (min / median / max) between changes.

| Metric | All samples (n = 2,046) min / median / max | Active (`req_running > 0`, n = 1,996) min / median / max |
| --- | ---: | ---: |
| Power (mW) | 88,294 / 331,821 / 360,443 | 244,379 / 331,881 / 360,443 |
| GPU utilization (%) | 0 / 100 / 100 | 99 / 100 / 100 |
| Memory utilization (%) | 0 / 83 / 83 | 81 / 83 / 83 |
| SM clock (MHz) | 2,355 / 2,422 / 2,422 | 2,355 / 2,422 / 2,422 |
| `req_running` | 0 / 4 / 4 | 2 / 4 / 4 |
| `req_waiting` | 0 / 0 / 0 | 0 / 0 / 0 |
| `kv_cache_perc` | 0 / 0.000193 / 0.000278 | 0.000085 / 0.000193 / 0.000278 |

### Notes and caveats

- Terminal outputs from `cuda_launch` (launch rates) and `load_gen` (TTFT/TPOT percentiles) were not saved to files in this run.
- In `smoke_test/cuda_launch.bpf.c`, `KEY_CU_GRAPH_LAUNCH` is currently defined as `0` (same as `KEY_CU_LAUNCH_KERNEL`), so both probes increment key `0` and `cuGraphLaunch/s` reports `0`.