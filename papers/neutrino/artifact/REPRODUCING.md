# Reproducing Neutrino

The upstream artifact provides a CPU-only static evaluation over collected
traces and a dynamic evaluation that collects new traces on an NVIDIA GPU. The
Section 4.5 block-scheduling static analysis has been validated locally as
`exp-0001`; the other static families and dynamic path remain unvalidated.

## Quick reproduction: validated CPU experiment

From `papers/neutrino/artifact/`, run:

```bash
experiments/exp-0001/run_static_block_sched.sh
```

The script uses `evaluation/trace.zip` when it is already cached. Otherwise it
downloads the archive from the authors' URL. In either case, it requires the
observed SHA-256
`172d1bc569eb760afa98ccd090a19d9907346fdbd4e5d73b97f46216807a8961`
before extracting anything. It then creates a temporary Python environment,
installs `numpy==2.5.1`, and analyzes only the official block-scheduling trace.

Expected output:

```text
No.block:32768 Running:606207 Scheduling:139855(cycle)
```

This experiment parses a trace previously collected by the authors. It does
not require a GPU, load the Neutrino probe engine, or collect new measurements.
Use `NEUTRINO_TRACE_ZIP=/path/to/trace.zip` to select a cached archive and
`NEUTRINO_WORKDIR=/path/to/workdir` to retain the isolated environment.

## 1. Record the source and environment

Use main revision `4a82cd22f474c31ac2fecfa174d381a19bb3f469` for the
preserved implementation and artifact revision
`43182f3082f5617d8bc85cd8902af4f6fbaeeb24` for the evaluation notebooks.
Before running, record OS/kernel, Python, GNU toolchain, CUDA driver/toolkit,
GPU model/firmware, PyTorch, Triton, CUTLASS, model/workload revisions, exact
commands, and checksums of downloaded traces.

## 2. Remaining static evaluation

The static path requires Python and approximately 3 GB for the upstream
collected traces; it does not require a GPU or an installed Neutrino package.

1. First run the validated block-scheduling command above.
2. Create an isolated Python environment with NumPy, pandas, and Matplotlib.
3. Open `evaluation/static.ipynb`, skip its download cell, and use the verified
   archive. Note that some DMAT names in the notebook do not match the preserved
   archive and require an evidence-backed mapping before automation.
4. Run the remaining notebook sections for `dmat`, `kernel_overhead`,
   `max_mem`, `exposed_latency`, and `warp_sched`.
5. Save the executed notebook, generated tables/figures, trace manifest, Python
   package versions, and console output under new registered experiment runs.
6. Compare outputs with Sec. 4.5, Figs. 1 and 10--13, and Table 2.

The artifact authors state that original traces for some Table 2 and Sec. 4.5
values were deleted, so those exact values cannot be reproduced from the
provided static traces.

## 3. Dynamic evaluation

The upstream instructions require an NVIDIA GPU (A100 for paper-identical
hardware), at least 10 GB free space, CUDA tools (`cuobjdump`, `ptxas`), GNU
tools, Python, a PTX-included PyTorch 2.5.0 build, Triton, and CUTLASS 3.5.0.

1. Review `evaluation/prepare_env.py` before running it. It downloads executable
   code and a third-party PyTorch wheel without recorded checksums.
2. Prefer a disposable environment and pin/checksum every downloaded input.
3. Extract and install the pinned artifact-branch snapshot rather than allowing
   `prepare_env.py` to clone the moving `artifact` branch:

   ```bash
   mkdir -p /path/to/neutrino-ae
   unzip ../original/neutrino-artifact-43182f3082f5.zip -d /path/to/neutrino-ae
   cd /path/to/neutrino-ae/neutrino-artifact
   python3 -m venv .venv
   . .venv/bin/activate
   python -m pip install .
   neutrino --help
   ```

4. Verify `nvidia-smi`, `cuobjdump`, `ptxas`, `gcc`, `file`, `git`, and `nm`;
   confirm the workload contains PTX and no competing GPU workload is active.
5. Open `evaluation/dynamic.ipynb`, run one `block_sched` smoke test, and verify
   that a trace is produced and parsed.
6. Run each remaining evaluation section independently. Preserve probe files,
   workload commits, commands, raw traces, executed notebooks, and generated
   figures/tables.
7. Repeat timing experiments, report variance and failures, and compare against
   the paper. Results from non-A100 GPUs should be labelled similar rather than
   paper-identical.

### DAS-6 dynamic smoke test (`exp-0007`)

The catalogue supplies a smaller dynamic path that uses a Triton zeroing kernel
and Neutrino's built-in `block_sched` probe. This tests actual PTX probe
injection and trace collection; it is not another replay of the authors' data.

On a DAS-6 login node, import SLURM and request one GPU interactively to build
the environment on the same GPU/software stack used by the job:

```bash
module load prun
srun -N 1 -p defq -C A4000 --gres=gpu:1 --time=00:15:00 --pty bash
. /etc/bashrc
. /etc/profile.d/lmod.sh
module load cuda12.3/toolkit
cd /absolute/path/to/PhD-Repo-Repro-yr01/papers/neutrino/artifact
experiments/exp-0007/prepare_gpu_env.sh /absolute/shared/path/neutrino-gpu-venv
exit
```

Then submit the experiment from the login node:

```bash
cd /absolute/path/to/PhD-Repo-Repro-yr01/papers/neutrino/artifact
experiments/exp-0007/submit_das6.sh /absolute/shared/path/neutrino-gpu-venv
squeue --me
```

The defaults follow the official DAS-6 A4000 example: partition `defq`, node
constraint `A4000`, `--gres=gpu:1`, CUDA module `cuda12.3/toolkit`, and a
15-minute limit. Override them without editing scientific commands:

```bash
NEUTRINO_GPU_CONSTRAINT=A2 \
NEUTRINO_CUDA_MODULE=cuda12.3/toolkit \
NEUTRINO_TIME_LIMIT=00:15:00 \
  experiments/exp-0007/submit_das6.sh /absolute/shared/path/neutrino-gpu-venv
```

Local outputs go to ignored `local-runs/`: SLURM logs, environment, package
versions, `nvidia-smi`, exact command, exit status, checksums, and Neutrino's
event/kernel/result trace tree. A successful job ends with
`dynamic_probe_ok`. Do not mark `exp-0007` validated until the binary trace and
callback output have been inspected and registered.

## 4. Catalogue the evidence

The paper evaluation families are registered under `experiments/`; `exp-0001`
is the validated block-scheduling static execution, `exp-0002`--`exp-0006`
remain drafts, and `exp-0007` is the unexecuted DAS-6 dynamic smoke test.
After each additional real run, create a new experiment rather than combining
results from different executions, register configuration/result checksums in
`../metadata/provenance.json`, and update the content hash:

```bash
python3 scripts/experiment_versions.py update --paper neutrino exp-0001 \
  --reason "Record the Neutrino block-scheduling reproduction"
```
