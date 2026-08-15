# Neutrino experiment catalogue

`exp-0001` is the validated CPU-only block-scheduling analysis. Experiments
`exp-0002`--`exp-0006` remain paper-result drafts. `exp-0007` implements the
DAS-6 dynamic GPU smoke test and remains draft until it is executed in SLURM.
A later execution must get a new immutable
`exp-####` ID and derived UID; do not combine results from multiple machines or
runs in one experiment.

Create metadata, add it to `index.json`, increment `next_experiment_number`,
register configuration/result checksums in `../../metadata/provenance.json`,
then run:

```bash
python3 scripts/experiment_versions.py update --paper neutrino exp-0007 \
  --reason "Register the new Neutrino experiment"
python3 scripts/experiment_versions.py check
python3 scripts/validate_metadata.py
```

The permanent ID/UID identifies the experiment. The full `content_hash` versions
its metadata and changes when the record changes. Generated traces remain
outside Git; their manifests and checksums belong in provenance metadata.
