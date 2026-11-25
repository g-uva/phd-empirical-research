Testing whether the `nvmlDeviceGetFieldValues()` gives more granular telemetry on my ampere-based GPU.

## Run on the A10

From this directory, run the idle baseline first with GPU 0 otherwise idle,
then run the loaded measurement. The host needs Python 3, an NVIDIA
driver with NVML, and the CUDA toolkit with `nvcc` on `PATH`.

```bash
./run_idle.sh
./run_loaded.sh
```

The runner compiles `workload.cu` for the A10 in a temporary directory.
It selects physical GPU 0 by UUID, waits for the first synchronized CUDA
batch, and polls for eight seconds while the approximately 12-second
workload runs. The poller sleeps 5 ms between queries and prints its
summary at the end of the window. The runner waits for the CUDA process
to finish and cleans up the temporary build.

To watch utilization and power during the run, start this in a second
terminal before launching the runner. Stop it with Ctrl+C.

```bash
./watch_gpu.sh
```

This display uses the power reading reported by `nvidia-smi`. The
experiment's field 186 timings come from `gpu_polling.py`.

## ABI verification

The local CUDA 13.0 header at
`/usr/local/cuda-13.0/targets/x86_64-linux/include/nvml.h` defines
`NVML_FI_DEV_POWER_INSTANT` as 186. A C probe compiled against that
header and the Python ctypes definitions both gave a 40-byte
`nvmlFieldValue_t` with 8-byte alignment and field offsets of 0, 4, 8,
16, 24, 28, and 32 bytes in declaration order. Both gave an 8-byte
`nvmlValue_t` with 8-byte alignment. The A10 returned
`NVML_VALUE_TYPE_UNSIGNED_INT` (1), decoded as `value.uiVal` in milliwatts.

## A10 measurements on 2026-11-25

GPU 0 was an NVIDIA A10 running driver 580.178.04. Each polling window was
8 seconds. Before the idle run, `nvidia-smi` reported 0% utilization and
no active GPU processes. The loaded run started after the first synchronized
batch of a 12-second CUDA workload. Each batch launched eight kernels of
1,024 blocks by 256 threads, with two FP32 fused multiply-add operations
per thread per loop iteration for 16,384 iterations. During polling,
`nvidia-smi` reported 100% GPU utilization.

| Condition | Polls / distinct timestamps | Timestamp step min / median / max (ms) | Observed power changes | Time between power changes min / median / max (ms) | Power range (mW) |
| --- | ---: | ---: | ---: | ---: | ---: |
| Idle | 1,571 / 1,571 | 5.019 / 5.094 / 5.524 | 8 | 998.271 / 1,002.552 / 1,003.499 | 10,463–10,855 |
| CUDA workload | 1,580 / 1,580 | 5.030 / 5.059 / 9.632 | 76 | 96.113 / 101.188 / 202.455 | 137,522–188,572 |

The returned timestamp advanced on every poll in both runs. The power
reading changed roughly once per second at idle and about ten times per
second under this load. Power change intervals use host monotonic time
when a different milliwatt value first appeared. Repeated identical
values leave the underlying sensor sampling cadence unresolved.
