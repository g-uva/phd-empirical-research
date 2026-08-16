# Neutrino reproducibility artifact

This directory contains the Neutrino implementation imported from upstream
`main` at `4a82cd22f474c31ac2fecfa174d381a19bb3f469`. The official OSDI artifact
evaluation is pinned separately at `43182f3082f5617d8bc85cd8902af4f6fbaeeb24`;
its notebooks and environment helper are preserved under `evaluation/`.

The files are tracked directly by the catalogue's root Git repository. See
[`../original/README.md`](../original/README.md) for source ZIP checksums and
[`REPRODUCING.md`](REPRODUCING.md) for static and dynamic reproduction steps.

## Status

- Source preserved: yes
- Official evaluation notebooks preserved: yes
- Static block-scheduling analysis run locally: yes (`exp-0001`)
- Remaining static evaluation families run locally: no
- Reduced dynamic NVIDIA GPU smoke test run on DAS-6: yes (`exp-0013`)
- DAS-6 dynamic GPU wrapper implemented and validated: yes (`exp-0007`)
- Paper-identical A100 results reproduced locally: no
- Licence resolved: no; upstream statements conflict and licence texts are absent

The original upstream documentation is retained as
[`UPSTREAM_README.md`](UPSTREAM_README.md).
