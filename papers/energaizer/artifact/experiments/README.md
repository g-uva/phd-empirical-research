# EnergAIzer experiment provenance

Experiment IDs are immutable and sequential within `artifact:energaizer`.
Generated databases, result tables, executed notebooks and figures remain
outside Git unless explicitly approved; their checksums and manifests belong
in `../../metadata/provenance.json`.

Before execution, record the objective, command, source revision, input
checksums, environment and expected outputs. After execution, register the
configuration and result bundle, update the experiment status only as evidence
warrants, and refresh the content hash with:

```bash
python3 scripts/experiment_versions.py update --paper energaizer exp-0001 \
  --reason "Describe the EnergAIzer experiment change"
python3 scripts/experiment_versions.py check
python3 scripts/validate_metadata.py
```

A new GPU database collection is scientifically distinct from reproducing
figures with the upstream pre-collected database and must receive a new
experiment ID.
