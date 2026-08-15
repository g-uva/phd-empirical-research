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
CPU-only block-scheduling analysis has been validated as `exp-0001`; new GPU
trace collection and the remaining paper-result families are not reproduced.
Draft `exp-0007` implements a Triton GPU workload and DAS-6 SLURM wrapper for
the first dynamic probe-injection test; it awaits execution on a compute node.
