# Claim reproduction scope

**Decision date:** 17 August 2026

The claim-to-evidence matrix is the authoritative boundary between a paper's
reported claims and results independently reproduced in this repository. A
paper or exploratory phase marked `completed` does not imply that all claims
in that paper have been reproduced.

## Decisions

| Decision | Meaning | Current application |
|---|---|---|
| Eligible next phase | An executable subset has sufficient evidence for its defined next controlled phase. | XProf's demonstration UI and cross-layer subset; Neutrino's block-scheduling and reduced dynamic-injection subsets; EnergAIzer's CPU-only figure-reproduction path. |
| Pending prerequisite | The claim remains in the implementation arm, but requires missing traces, a clean capture, verified external inputs, a comparison baseline or another defined prerequisite. | Most ProfInfer, XProf and Neutrino empirical claims, and EnergAIzer's reported accuracy, speed and transfer claims. |
| Deferred environment | The claim requires privileges, hardware, scale or platforms that DAS-6 cannot currently provide. It is not treated as failed or reproduced. | eGPU runtime claims, ProfInfer mobile/accelerator cases and XProf fleet-scale claims. |
| Excluded implementation arm | No executable artefact exists, so implementation reproduction is not attempted. | eInfer as a whole. |
| Retain paper-only | The claim remains in the literature and architectural comparison, explicitly without empirical reproduction evidence. | Used when a claim is outside the implementation arm but its artefact is otherwise executable. |

## Interpretation rules

1. `Reproduced` requires repository-registered execution evidence for the same
   mechanism and result family; source inspection or successful installation
   is insufficient.
2. `Partially reproduced` identifies the exact validated subset and records
   material differences in workload, hardware, scale or output.
3. Synthetic data may validate parsing or rendering code, but cannot reproduce
   a paper's empirical result.
4. Fixed values embedded in a plotting script are not experimental evidence.
5. Deferred and paper-only claims may inform the taxonomy and ontology but
   cannot support comparative statements about measured validity, overhead or
   scalability.

The machine-readable decisions and per-claim next actions are recorded in
[`claim-evidence-matrix.json`](claim-evidence-matrix.json).
