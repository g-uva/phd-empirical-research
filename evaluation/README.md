# Exploratory artefact evaluation

This directory turns the research framework into versioned, machine-readable
evaluation material. It preserves the distinction between what a paper
reports, what source inspection supports, and what an observed run validates.

## First exploratory phases

The initial pass covers:

1. **P1 — paper-to-artefact audit:** source identity, revisions, licences,
   feasibility and reproduction targets;
2. **P2 — clean-room installation:** a recorded reduced or full installation,
   or an explicit blocked/not-applicable result; and
3. **P3 — functional smoke test:** inspectable output rather than process exit
   alone, or an explicit reason why no execution is possible.

Completion does not imply that later validity, fidelity-cost, scale,
compatibility or independent-review phases have passed. A partial or blocked
phase is a result when its evidence and boundary are explicit.

## Files

- [`protocol.json`](protocol.json) defines P1–P10, Q1–Q18 and B1–B7.
- [`selection-log.json`](selection-log.json) applies the mandatory repository
  gates without removing paper-only studies from the literature map.
- [`capability-matrix.json`](capability-matrix.json) separates execution-layer
  coverage, observation targets, probe mechanisms and semantic attribution.
- [`claim-evidence-matrix.json`](claim-evidence-matrix.json) maps every
  material paper claim to its source, reproduction status, evidence boundary
  and next-phase decision.
- [`claim-scope.md`](claim-scope.md) defines which claims proceed, remain
  pending, are deferred for environmental reasons or remain paper-only.
- [`profiles/`](profiles/) contains one P1–P3 status profile per artefact and
  preliminary Q1–Q18 pilots for XProf and Neutrino.
- [`exploratory-summary.md`](exploratory-summary.md) provides a concise,
  presentation-ready synthesis of the first exploratory phases, their
  evidence boundaries and the next evaluation decisions.
- [`../schemas/canonical-observation.schema.json`](../schemas/canonical-observation.schema.json)
  defines the common E0–E5 observation record, correlation status, clock,
  ownership, provenance and evidence-quality fields.
- [`../schemas/experiment-run.schema.json`](../schemas/experiment-run.schema.json)
  and [`../schemas/evaluation-evidence.schema.json`](../schemas/evaluation-evidence.schema.json)
  define future run and finding records.

The profiles deliberately publish no aggregate score. `null` means that a
dimension has not yet been assessed; `N/A` requires a scope justification and
is never converted to zero.

## Validation

Run from the repository root:

```bash
python3 scripts/validate_metadata.py
python3 scripts/experiment_versions.py check
git diff --check
```

The validator checks every JSON Schema, validates the catalogue-linked
evaluation records, resolves their paper and artefact identifiers, verifies
evidence paths, and enforces complete Q1–Q18 coverage for quality-pilot
profiles.
