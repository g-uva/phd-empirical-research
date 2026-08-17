# ProfInfer

ProfInfer is presented by its authors as an eBPF-based, fine-grained LLM inference profiler. This catalogue preserves the MLSys 2026 manuscript separately from its reproducibility artifact.

- Manuscript: [`paper/2026-profinfer-eurosys.pdf`](paper/2026-profinfer-eurosys.pdf)
- Artifact, installation, and usage: [`artifact/README.md`](artifact/README.md)
- Detailed Linux CPU reproduction: [`artifact/REPRODUCING.md`](artifact/REPRODUCING.md)
- Paper metadata: [`metadata/paper.json`](metadata/paper.json)
- Artifact metadata: [`metadata/artifact.json`](metadata/artifact.json)
- Entities and relationships: [`metadata/entities.json`](metadata/entities.json), [`metadata/relationships.json`](metadata/relationships.json)
- Experiment lineage: [`artifact/experiments/index.json`](artifact/experiments/index.json)

The Linux x86_64 CPU installation and function-trace path passed in the pinned GD5 experiment [`exp-0016`](artifact/experiments/exp-0016/metadata.json). ARM PMU, OpenHarmony, RKNPU/RKNN, Mali/OpenCL, event-validity, overhead and paper-identical results have not been reproduced. Model weights, generated traces and the external `llama.cpp` checkout are intentionally excluded from Git; their checksums and revisions are recorded in the experiment manifest.
