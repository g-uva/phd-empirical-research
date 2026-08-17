# Reproducing EnergAIzer

## Reproduction boundary

The upstream artifact exposes two materially different paths:

1. reproduce the reported prediction results from pre-collected data without a
   GPU; and
2. construct a new kernel database using NVIDIA GPUs, NVML and Nsight Compute.

The first path is the initial DAS-6 experiment. The second remains unvalidated
because it needs CUDA 12.4 or later, Nsight Compute, GPU frequency controls and
sudo access. These paths must not be reported as equivalent.

## Pinned source and external inputs

The flattened source corresponds to upstream commit
`c816608e154cbdb441d4ab5a78242f5350021476`. The repository includes workload
descriptions and ground-truth measurements under `test/data/`. Before running
the prediction scripts, the upstream download helper retrieves:

- the pre-collected A100/A10 kernel database into `database/data/`; and
- pre-trained NeuSight comparison weights into
  `experiments_endtoend/neusight_pretrained/pretrained_torch/`.

The upstream links do not publish checksums. Record SHA-256 digests and file
manifests immediately after download; do not treat a later download as the
same input without comparing those digests.

## Clean-room CPU prediction path

CPU-intensive work should run in a Slurm allocation rather than on the login
node. From the catalogue root, request a configurable CPU allocation, for
example:

```bash
srun -p "${ENERGAIZER_PARTITION:-defq}" \
  -t "${ENERGAIZER_TIME_LIMIT:-02:30:00}" \
  --mem="${ENERGAIZER_MEMORY:-16G}" \
  --cpus-per-task="${ENERGAIZER_CPUS:-4}" \
  --pty bash
```

Inside the allocation:

```bash
cd papers/energaizer/artifact
bash misc/download_files.sh

source /path/to/conda/bin/activate
conda env create -f misc/conda_env.yml
conda activate energaizer_env

bash figures/scripts/all.sh
```

The upstream README estimates one to two hours for `all.sh`. It runs the
single-kernel, end-to-end and DVFS prediction families used for Figures 7, 9,
10(a) and 11. Plotting remains a separate manual step:

```bash
jupyter notebook figures/figures.ipynb
```

For a non-interactive reproduction, parameterise the notebook or execute it
with a pinned notebook runner and archive the executed notebook and generated
figures. Do not claim success from script exit status alone.

## Evidence to preserve

For every run, preserve outside Git and register in experiment provenance:

- Slurm job ID, node, CPU, operating system and allocated resources;
- Python, Conda and package versions;
- upstream and catalogue Git revisions;
- SHA-256 manifests for the downloaded database and NeuSight weights;
- exact commands, standard output, standard error and exit codes;
- generated result CSVs, reports, executed notebook and figures; and
- numerical comparisons with the paper's reported errors.

The initial result checks should cover at least the paper's reported 900 MHz
A100-40GB-PCIE and A10 end-to-end averages, the kernel-level Figure 7/10(a)
outputs, and the 510-1410 MHz A100 DVFS series.

## Fresh GPU database path

The upstream collection procedure is documented in
[`database/code/README.md`](database/code/README.md). It uses cuBLAS, PyTorch,
NVML and Nsight Compute and reports an original environment of Ubuntu 22.04.4,
CUDA 12.4, C++ 11.4.0 and CMake 3.14.3. It also expects the argparse submodule at
revision `d924b84eba1f0f0adf38b20b7b4829f6f65b6570`.

Before adapting this path to DAS-6, verify cluster policy for GPU clock changes,
Nsight Compute and sudo. Run only inside an allocated GPU job. Capture a
baseline GPU description, driver/CUDA versions, device clocks, power limits,
NVML sampling period and NCU version. A fresh database experiment requires a
new experiment ID and must not overwrite the pre-collected-data experiment.

## Current status

Source inspection and P1 registration are complete. Clean-room installation,
functional prediction output, figure regeneration and paper-value comparison
have not yet been executed in this catalogue.
