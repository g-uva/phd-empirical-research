# EnergAIzer reproducibility artifact

This is the ISPASS 2026 EnergAIzer artifact from
[`kyungmi-lee/energaizer-ispass26-artifact`](https://github.com/kyungmi-lee/energaizer-ispass26-artifact),
pinned at `c816608e154cbdb441d4ab5a78242f5350021476` and tracked directly by this
catalogue.

- Upstream documentation: [`UPSTREAM_README.md`](UPSTREAM_README.md)
- Catalogue reproduction procedure: [`REPRODUCING.md`](REPRODUCING.md)
- Licence: [`LICENSE`](LICENSE), MIT
- Main estimator: [`gee/`](gee/)
- Figure scripts and notebook: [`figures/`](figures/)
- Experiment catalogue: [`experiments/index.json`](experiments/index.json)

The quick artifact-evaluation path predicts from pre-collected data and does
not require a GPU. Fresh database construction is a separate path requiring an
NVIDIA GPU, CUDA 12.4 or later, Nsight Compute and elevated device controls.

Status: source, workload descriptions, ground-truth measurements and plotting
material are present. The external pre-collected database and NeuSight weights
are not embedded, and no clean-room or paper-identical run has been completed
on DAS-6.
