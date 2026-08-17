# First exploratory phases: presentation summary

**Evaluation date:** 17 August 2026

**Repository branch:** `exploration`

**Scope:** P1 paper-to-artefact audit, P2 clean-room installation and P3
functional smoke test

**Artefacts:** ProfInfer, Neutrino, XProf, eGPU, eInfer and EnergAIzer

## 1. Purpose

The exploratory phase tests whether published AI-observability artefacts can
support a rigorous empirical comparison. It does not rank tools. Instead, it
separates artefact availability, executable evidence, observation capability,
cross-layer correlation and evidential uncertainty.

The work operationalises the research framework through:

- a ten-phase evaluation protocol (P1–P10);
- eighteen quality dimensions (Q1–Q18), scored individually from 0 to 3 or
  marked `N/A`, without an aggregate score;
- seven benchmark scenarios (B1–B7);
- a six-layer execution model (E0–E5); and
- explicit distinctions between direct, reconstructed, inferred and allocated
  evidence.

## 2. What was implemented

The repository now contains versioned schemas and records for the evaluation
protocol, selection decisions, capability mapping, canonical observations,
experiment runs and evidence findings. Every catalogue artefact has one
selection record, one E0–E5 capability record and one P1–P3 profile. XProf and
Neutrino additionally have preliminary Q1–Q18 profiles.

The claim-to-evidence matrix covers 34 material contribution, functionality and
empirical claim families. It records two reproduced, five partially reproduced,
fourteen not reproduced, seven currently unreproducible and six paper-only
claims. Five claim families are eligible for controlled next-phase work;
sixteen remain pending prerequisites, seven are environment-deferred and six
are excluded from the implementation arm while retained as literature evidence.

The validators enforce identifier integrity, complete profile and paper-claim
coverage, evidence-path resolution, the exact P/Q/B code sets and the
prohibition on a total quality score. All 35 registered experiment content
hashes and the full metadata catalogue pass validation.

## 3. P1–P3 status

| Artefact | P1 audit | P2 installation | P3 smoke test | Exploratory disposition |
|---|---|---|---|---|
| XProf | Completed | Partial | Completed | Empirical cross-layer core |
| Neutrino | Completed | Completed | Completed | Conditional fine-grained pilot |
| ProfInfer | Completed | Completed (Linux CPU scope) | Completed (Linux CPU scope) | Conditional bridge candidate |
| eGPU | Completed | Blocked | Blocked | Conditional GPU candidate |
| eInfer | Completed | Not applicable | Not applicable | Paper-only comparator |
| EnergAIzer | Completed | Not started | Not started | Conditional GPU power-and-energy estimation bridge |

These states are evidence outcomes rather than success labels. `Partial`
identifies a validated subset with an explicit boundary; `Blocked` records an
unmet environmental or policy condition; and `Not applicable` prevents the
absence of a released artefact from being misrepresented as an execution
failure.

## 4. Principal findings

### XProf: strongest executable cross-layer core

The stable-package demonstration installs in an isolated environment and
processes preserved profiles. The registered smoke test returned HTTP 200,
exposed two sessions and ten tools per session, and supported manual
inspection of graph views. XProf therefore provides the strongest current
cross-layer empirical basis, spanning E2–E5 through processed XPlane data.

The boundary is material: the pinned source revision has not been built, no
new workload profile has been captured and fleet-scale claims have not been
reproduced. Preliminary strengths are licensing, documentation, deployability
and usability. Validity, observer effect, robustness, privacy and scalability
remain unassessed.

### Neutrino: validated static and dynamic fine-grained subsets

The static block-scheduling analysis is reproducible from a pinned input and
produces inspectable output. The observed result was:

```text
No.block:32768 Running:606207 Scheduling:139855(cycle)
```

The dynamic workflow was then executed through six immutable DAS-6 Slurm
records. Early runs exposed batch-path and PTX-version incompatibilities, and
later runs separated the requested target from unrelated packaged PyTorch
kernels. The final run, job `39475` (`exp-0013`), passed on an RTX A6000 with
CUDA 12.6. It produced eleven 4,194,352-byte instrumented binaries, eleven
successful callback events and eleven matching scheduling summaries. Their
rounded means were 1,031,283 running cycles and 178,648 scheduling cycles.

This validates dynamic probe injection and callback execution for the reduced
`zero_kernel` workload. It does not reproduce the paper-identical A100
evaluation, independently establish event-level validity or provide
cross-layer request or operator correlation. Three later non-target PyTorch
kernels lacked embedded PTX, and licensing remains unresolved.

### ProfInfer: validated Linux CPU bridge

ProfInfer connects operator/runtime context with host-side probes and
performance events, making it a promising bridge between upper-layer meaning
and lower-layer execution. Experiment `exp-0016` now provides a fresh,
revision-pinned GD5 run: the three configured uprobes produced a balanced
3,788-event Qwen2.5 trace and runtime metrics. The precise environments of the
older runs remain incomplete; accelerator and OpenHarmony paths remain
unvalidated, and no covering licence has been identified.

An additional unprivileged smoke test was completed in Slurm job `39487`. A
deterministic synthetic fixture exercised the imported ProfDAG-style renderer
and Perfetto trace converter, producing a valid 24,432-byte PNG and a
ten-event JSON timeline with registered checksums. This establishes that the
user-space visualisation code path can execute on DAS-6. It does not reproduce
the paper's figures: the original trace bundles are absent. Fresh eBPF
collection is now validated on privileged GD5, while DAS-6 itself remains an
unprivileged rendering environment.

### eGPU: conceptually relevant, empirically blocked

eGPU is directly relevant to programmable device observation at E5 and has a
pinned MIT-licensed source snapshot. Nevertheless, the CUDA/eBPF build,
attachment privileges and cluster-policy compatibility have not been
validated. Plot scripts containing fixed values are not treated as a
functional smoke test because they do not demonstrate generated
instrumentation output.

### eInfer: retained as paper-only evidence

No official public implementation has been verified. eInfer remains useful
for architectural and vocabulary comparison, but it is excluded from the
implementation-reproduction arm until a source release can be identified.
This distinction preserves literature coverage without fabricating artefact
evidence.

### EnergAIzer: registered estimation branch, execution pending

EnergAIzer adds workload-level GPU latency, utilisation, power and energy
estimation to the ontology. The paper, MIT-licensed source at a pinned revision,
tracked workloads and measurements, and a CPU-only figure-reproduction
experiment are registered. The initial target is the artefact's stated path for
Figures 7, 9, 10(a) and 11 using pre-collected data.

No clean-room installation or prediction has yet been observed. External model
and database downloads do not have published checksums, and the separate fresh
GPU database workflow has privilege and hardware requirements. Reported
accuracy, speed, DVFS and architecture-transfer results therefore remain
paper-reported rather than independently reproduced.

## 5. Cross-artefact interpretation

No artefact currently provides complete E0–E5 observability with independently
validated semantic correlation. XProf offers the broadest executable
cross-layer view, while Neutrino and eGPU target finer device-level evidence.
ProfInfer is the clearest prospective bridge across runtime and host layers.
EnergAIzer introduces an inference-based bridge from workload and operator
descriptions to GPU power and energy. eInfer contributes paper-reported
request-centred structure but no executable verification.

This supports a compositional research direction: observation mechanisms and
correlation mechanisms should be evaluated separately, then studied as a
chain. Device-level fidelity cannot by itself establish request-level meaning;
upper-layer context cannot by itself establish low-level observational
validity.

## 6. Methodological implications

The first phases reveal four requirements for the later evaluation:

1. **Evidence type must remain explicit.** Direct observations must not be
   merged with reconstructed, inferred or resource-allocation relationships.
2. **Execution is subset-specific.** A working demo or static analysis does
   not establish that the complete pinned artefact is reproducible.
3. **Negative outcomes are reusable evidence.** Missing releases, unresolved
   licences, privilege restrictions and incompatible environments must be
   recorded rather than silently excluded.
4. **Quality dimensions should remain disaggregated.** Early strengths in
   availability or usability do not compensate for unmeasured validity,
   overhead, robustness, privacy or scale.

## 7. Next empirical decisions

With the Neutrino dynamic P3 gate completed, the next protocol stages should
prioritise:

- P2–P3 clean-room execution of EnergAIzer's CPU-only figure-reproduction path,
  with checksummed external inputs and non-interactive outputs;
- P4 controlled validity workloads for event identity, order, timing and loss;
- P5 a fixed representative inference workload for XProf and the viable
  device-level pilot;
- P7 paired observer-effect measurements, including runtime and data volume;
- P9 compatibility, privilege and incomplete-trace failures; and
- P10 an independently reviewed reproduction package.

Quality profiles should be revised only when those phases produce new
evidence. In particular, no current result supports a total score, a general
scalability claim or a claim of end-to-end semantic correctness.

## 8. Suggested presentation sequence

1. Research problem: trustworthy comparison of heterogeneous AI-observability
   artefacts.
2. Evaluation design: P1–P10, Q1–Q18 and B1–B7 without a league table.
3. Evidence model: E0–E5 plus observation and correlation planes.
4. First-phase status: the six-artefact P1–P3 table.
5. Empirical anchors: XProf's cross-layer demo and Neutrino's static and dynamic E5 results.
6. Boundary cases: ProfInfer's provenance gaps, eGPU's environment gate,
   eInfer's paper-only status and EnergAIzer's unchecked external inputs.
7. Main conclusion: no single artefact yet establishes validated end-to-end
   observability; compositional evaluation is required.
8. Next work: controlled validity, cost, failure, compatibility and
   independent-review phases.

## 9. Reproducibility references

- Protocol: [`protocol.json`](protocol.json)
- Selection decisions: [`selection-log.json`](selection-log.json)
- E0–E5 mapping: [`capability-matrix.json`](capability-matrix.json)
- Artefact profiles: [`profiles/`](profiles/)
- Validation procedure: [`README.md`](README.md)

This summary reports only repository-registered evidence available on the
evaluation date. It should be updated when later protocol phases are
registered.
