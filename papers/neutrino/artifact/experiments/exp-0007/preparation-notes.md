# DAS-6 environment-preparation notes

## 16 August 2026

The DAS-6 `defq` partition exposed A6000 nodes rather than the A4000
constraint originally used by the draft workflow. A preflight allocation on
`node406` reported:

- NVIDIA RTX A6000;
- compute capability 8.6;
- driver 580.95.05;
- CUDA toolkit module `cuda12.3/toolkit`; and
- available `cuobjdump`, `ptxas`, `cc` and `nm` commands.

The compute node did not resolve `python3.11` through the login-shell pyenv
shim. The environment preparation therefore uses the explicit shared
interpreter `/home/gferreir/.pyenv/versions/3.11.9/bin/python3.11` and places
the virtual environment and run outputs under `/var/scratch/gferreir` rather
than the quota-constrained home directory.

The first clean environment attempt stopped during dependency resolution,
before Neutrino installation or workload execution. The draft combined
`torch==2.5.0` with `triton==3.0.0`; pip reported that PyTorch 2.5.0 requires
Triton 3.1.0 on Linux. No GPU workload or trace was produced. The preparation
script now pins `triton==3.1.0`, and the corrected attempt must use a new
scratch environment so that the initial failure remains distinct.

The second clean attempt resolved and installed the compatible Python package
set, but pip then created Neutrino's wheel workspace under the home-resident
source tree. The build stopped with `Disk quota exceeded` before Neutrino was
installed. No GPU workload or trace was produced. The preparation script now
disables pip's home cache and copies the artefact into the scratch-resident
environment before building. A third, new scratch environment is required for
the corrected attempt.

The third clean attempt reached Neutrino's native build, but the upstream
header search ignored the CUDA module environment and fell through to its
final hard-coded path, `/usr/local/cuda/targets/aarch64-linux/include`. That
path does not exist on the x86_64 DAS-6 node. The build stopped before
Neutrino installation or workload execution, and no trace was produced. The
minimal adaptation now checks the active `CUDA_HOME`, `CUDA_PATH`,
`CUDA_ROOT` and `CUDA_INSTALL_PATH` roots for the current machine architecture,
verifies that `cuda.h` exists, and fails with the complete search list when it
cannot resolve the header.

The fourth clean attempt confirmed the corrected CUDA-header selection. The
native build parsed 408 header symbols and resolved 572 of 707 symbols in the
DAS-6 driver library. Compilation then failed because upstream writes native
outputs to `neutrino/build/` without creating that directory. No workload or
trace was produced. The adaptation now creates the native output directory
deterministically before compilation. Package downloads are cached only under
the scratch parent of the requested environment; the home cache is not used.

The fifth clean attempt built and installed the Neutrino wheel. Its final
PyTorch import failed because the loaded CUDA 12.3 module path took precedence
over the CUDA 12.4 runtime libraries bundled with the PyTorch 2.5.0 wheel,
leaving `libcusparse.so.12` unable to resolve
`__nvJitLinkComplete_12_4`. No workload or trace was produced. Preparation and
execution now prepend the wheel's `nvidia/*/lib` directories while retaining
the module-provided compiler tools and system driver path.

A post-build non-interactive Slurm preflight stopped while sourcing
`/etc/bashrc`: the draft batch wrapper enabled undefined-variable checking
before the cluster initialisation file, which reads `BASHRCSOURCED` without a
default. No workload or trace was produced. The wrapper now sources DAS-6
initialisation under `set -e` and enables `set -u` immediately afterwards.

The resulting PyTorch import succeeded (`torch 2.5.0+cu124`, Triton 3.1.0,
NVIDIA RTX A6000), but `neutrino --help` then showed that the wheel omitted
`neutrino/build/config.toml` and its native libraries. Upstream's custom
installation hook generates those assets only after wheel contents have been
collected. No workload or trace was produced. The preparation workflow now
builds the native assets before wheel assembly and verifies that
`config.toml`, `libcuda.so.1` and `preload.so` exist in the installed package.

The sixth clean environment completed successfully on an A6000. It built the
native interception libraries, installed and verified the wheel assets,
loaded `torch 2.5.0+cu124` and Triton 3.1.0, detected the GPU, and passed the
Neutrino CLI preflight.

The first P3 submission, Slurm job `39463`, failed before `run_gpu.sh` and
before workload execution. Slurm executes a copied batch script from its spool
directory, so resolving the experiment directory from `BASH_SOURCE` targeted
`/var/spool/slurm/.../run_gpu.sh`, which does not exist. No run directory or
trace was produced. The submission wrapper now exports the original repository
experiment directory for the batch script to consume explicitly.

The second P3 submission, Slurm job `39464`, ran the workload on `node411` and
returned a zero process status, but it did not produce a valid probe result.
The trace retained the original kernel binaries and generated `probed.ptx`,
while each result directory remained empty. The event log recorded
`[probe] python failed`, the probe process log contained a traceback, and no
block-scheduling callback summary was emitted. The draft wrapper's generic
`*.bin` check therefore produced a false-positive `dynamic_probe_ok` marker.

An isolated assembler diagnostic showed that Triton 3.1.0 generated PTX
version 8.4, whereas CUDA 12.3's `ptxas` accepts at most PTX 8.3. CUDA 12.6's
assembler successfully compiled the preserved PTX 8.4 for `sm_86`. The
workflow now uses `cuda12.6/toolkit` and requires an instrumented binary under
`result/`, failure-free probe and callback logs, and a structurally valid
callback summary before reporting success. Neutrino's CLI also propagates the
target process status.

The third P3 submission, Slurm job `39470`, ran with CUDA 12.6 and completed
the requested `zero_kernel` probe. It produced eleven instrumented binaries,
eleven successful callback events, and eleven structurally valid scheduling
summaries. The workload also completed its numerical check on the A6000.
Three later PyTorch validation operations invoked packaged kernels without PTX
sections; Neutrino recorded those unrelated probes as failed even though the
CLI kernel filter requested only `zero_kernel`. The wrapper consequently
reported a false-negative validation result because it searched every trace
directory for failures. Validation is now scoped to the requested kernel,
requires matching positive result and callback counts, and records unrelated
probe failures as a limitation rather than treating them as evidence against
the selected target. A fresh submission is required to preserve the corrected
validation outcome as a distinct run.

The fourth P3 submission, Slurm job `39473`, reproduced the same eleven
successful target results and passed the count-based validation. It also
revealed that `event.log` is stored at the trace-session level rather than in
the selected kernel directory, causing a harmless missing-path diagnostic on
standard error. The validator now resolves the session event log from the
target kernel path before the final clean confirmation run.

The fifth P3 submission, Slurm job `39474`, confirmed that the three unrelated
PyTorch kernel failures share the same session event log as `zero_kernel`.
Consequently, even a target-session failure search remained too broad. The
final validator checks the target kernel's own process log and generated
`probed.bin`, requires a successful probe event, and uses equality between
result, successful-callback and callback-summary counts to detect callback
failures. The three unrelated failed probes remain explicitly counted.

The final P3 submission, Slurm job `39475`, passed without wrapper diagnostics.
On `node410` with an NVIDIA RTX A6000, driver 580.95.05 and the CUDA 12.6
toolkit, `zero_kernel` produced eleven 4,194,352-byte instrumented result
binaries, eleven successful callback events and eleven scheduling summaries.
The workload and validator both returned zero and the wrapper emitted
`dynamic_probe_ok`. Three non-target PyTorch packaged kernels still lacked
embedded PTX; this limitation is counted but kept outside the selected target's
success criterion. The immutable execution record is `exp-0013`.
