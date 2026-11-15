# First MLP tracing exercise

Workload: X[M,1024] → Linear(1024,4096) → GELU → Linear(4096,1024).
CUDA C++ with two cuBLAS SGEMMs, one fused bias/GELU kernel, and one output bias kernel.
One host thread, one default CUDA stream, FP32, fixed weights and inputs, inference only.
This exercises the operation pattern; it is not a trained model or a production LLM benchmark.

## Run on the Linux GPU VM

Requires an NVIDIA GPU/driver, CUDA toolkit with cuBLAS, and bpftrace with permission to attach uprobes.
Extract the archive, enter mlp-tracing, and run:

```bash
bash build.sh
# If nvcc is not on PATH: NVCC=/usr/local/cuda-13.0/bin/nvcc bash build.sh
./mlp 128 100
sudo bpftrace -c './mlp 128 100' trace.bt
```

Do not strip the binary. The -c option starts the program after probes are attached;
the PID predicate restricts collection to that process. This command launches the workload
under sudo as well. For this first self-contained example it reads no private datasets.
No system configuration is modified by these scripts.

## What to look for

The application prints check=PASS and a mean CUDA-event interval. The trace should count:

| Host wrapper | Expected calls for 100 measured iterations |
| --- | ---: |
| stage_gemm | 200 |
| stage_gelu | 100 |
| stage_bias | 100 |
| stage_wait | 100 |

Ten warm-up forwards and setup/cleanup are excluded from the eBPF collection window.
The histogram buckets are nanoseconds. Both GEMMs share one histogram for simplicity.
The wrappers are non-nested, so one timestamp per thread is sufficient here.
These are application wrapper probes around CUDA/cuBLAS operations, not direct library API probes.
This avoids assuming an internal CUDA launch symbol and gives stable, readable stage names.

## Interpret the measurements correctly

- eBPF measures elapsed HOST wrapper time, including CPU descheduling and probe overhead.
- stage_gemm, stage_gelu, and stage_bias usually enqueue asynchronous work.
- stage_wait blocks until the end event completes; it measures the remaining wait, not all GPU work.
- CUDA events measure the STREAM interval containing the whole forward pass, including any
  GPU idle gaps while the CPU submits work. They do not report the sum of individual kernel durations.
- The event interval and host histograms overlap; do not add them together.
- Compare untraced and traced runs: uprobes can materially perturb this tiny workload.
- Each iteration waits for completion deliberately. This is a learning baseline, not a throughput setup.

After the baseline works, compare M=1, 128, and 1024. The GEMM work grows with M,
while the expected number of host wrapper calls remains the same.
For individual GPU kernels, an optional next capture is:

```bash
nsys profile --trace=cuda --sample=none --cpuctxsw=none -o mlp-profile ./mlp 128 100
```

Run Nsight separately from bpftrace initially. Its capture includes setup and warm-up.
cuBLAS may launch multiple GPU kernels per GEMM: wrapper counts are not GPU kernel counts.

## Running Nsight/CUPTI
```sh
nsys profile --trace=cuda --sample=none --cpuctxsw=none \
  -o mlp-profile ./mlp 128 100
```

## Validation status

Prepared on macOS without nvcc, an NVIDIA GPU, or bpftrace. Shell syntax and the non-Linux
guard were checked; CUDA compilation, GPU correctness and eBPF attachment remain unverified.
The program checks every output against an analytical constant-input result. This smoke test
does not establish correctness for arbitrary weights or detect every possible layout error.

References:
- https://docs.nvidia.com/cuda/cublas/index.html
- https://docs.nvidia.com/cuda/cuda-runtime-api/group__CUDART__EVENT.html
- https://bpftrace.org/docs/0.22
