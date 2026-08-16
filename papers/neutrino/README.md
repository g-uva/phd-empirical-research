# Neutrino

Neutrino is a programmable GPU-kernel profiler described in the OSDI 2025
paper “Neutrino: Fine-grained GPU Kernel Profiling via Programmable Probing.”

- Paper: [`paper/2025-neutrino-osdi.pdf`](paper/2025-neutrino-osdi.pdf)
- Artifact overview: [`artifact/README.md`](artifact/README.md)
- Reproduction procedure: [`artifact/REPRODUCING.md`](artifact/REPRODUCING.md)
- Metadata: [`metadata/paper.json`](metadata/paper.json) and
  [`metadata/artifact.json`](metadata/artifact.json)
- Experiment index: [`artifact/experiments/index.json`](artifact/experiments/index.json)
- Preserved upstream snapshots: [`original/README.md`](original/README.md)

The source and official artifact-evaluation materials are present. The
CPU-only block-scheduling analysis is validated as `exp-0001`. `exp-0007`
defines a Triton GPU workload and DAS-6 Slurm workflow; immutable executions
`exp-0008`–`exp-0013` preserve the failure and validation sequence, and the
final RTX A6000/CUDA 12.6 target probe passed. The remaining paper-result
families and paper-identical A100 evaluation are not reproduced.
