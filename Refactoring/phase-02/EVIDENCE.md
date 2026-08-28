# Phase 2 Evidence — Pure domain models and policies

## P2-T01 — Checkpoint, baseline and ownership preflight

- Date: 2026-08-28.
- Status: Complete.
- Human checkpoint: `38118d9d4a3c4f7fb328b67ebe8fe440a19c8623`, subject `test: establish client and server characterization harnesses`, verified on `current-main` with clean index/tree and one worktree.
- Sequential audit: Phase 1 is closed before Phase 2 activation; P2-T01 is the only active task and no parallel agent/workstream is used.

- Baseline server gate: 27 passed in 4.62s.
- Baseline iOS gate: 21 tests passed; concurrency/full-screen warning set matches Phase 1.
- Ownership map: Swift card sanitation is in `AIModels.swift`; normalization in `ObjectLabelNormalizer.swift`; risk/personality/voice policy in `ObjectPersonality.swift`; deterministic persona and conversation safety are embedded in `FoundationPersonaGenerator.swift`. Python normalization/risk/sanitation remain embedded in `kida_vlm_server.py`, with a second card sanitizer in `mlx_vlm_runner.py`.
- Carried gaps: concurrency warnings remain later-adapter work; heuristic grammar/onboarding remain lower priority; dead-code candidates remain undeleted; no Phase 1 finding blocks pure-policy extraction.
- P2-T01 exit: passed.

## Evidence log
Append task evidence only after that task becomes active.

## P2-T02 — Object-card contracts

- Status: Complete.
- Red: added confidence/default, independently missing required-field, and sanitation-boundary cases to `ObjectIntelligenceCardTests`.
- Green/Refactor: no production correction was required; current decoding and conservative sanitation behavior already satisfied the strengthened contracts.
- Validation: focused suite passed 6 tests.

## P2-T03 — Object-label normalization

- Status: Complete.
- Red: expanded aliases, case, punctuation, underscore, blank, and unknown-label coverage; plush and underscore inputs exposed Swift/Python drift.
- Green: moved the Swift normalizer to `Kida/Domain/Policy`, added the Python-compatible `plush` alias, and normalized underscores/whitespace before alias matching.
- Refactor: callers retain the same entry point; the old service-owned file is removed as part of the move.
- Validation: focused normalization suite passed.
- Gap result: GAP-2-01 (cross-platform normalization mismatch) closed by parity tests.

## P2-T04 — Object-risk policy

- Status: Complete.
- Red: added a shared risk matrix plus phrase/token-boundary cases; initial build failed because `ObjectRiskPolicy` did not exist.
- Green: added pure `Kida/Domain/Policy/ObjectRiskPolicy.swift`; `PersonalityMapper` now delegates risk resolution and high-risk checks.
- Refactor: removed duplicated Swift risk sets and branches from the service mapper.
- Validation: focused risk and personality suites passed.

## P2-T05 — Personality and voice-identity policy

- Status: Complete.
- Red: added voice identity and face-emotion collapse cases; initial build failed because `PersonalityPolicy` did not exist.
- Green: added pure `Kida/Domain/Policy/PersonalityPolicy.swift`; personality resolution, fallback, voice-family/gender, and face-emotion decisions delegate to it.
- Refactor: removed the duplicated taxonomy and matching helpers from `ObjectPersonality.swift`; platform-facing types keep compatibility delegates.
- Validation: focused personality and risk suites passed.

## P2-T06 — Deterministic persona policy

- Status: Complete.
- Red/Green/Refactor: missing-policy compile failure; four persona matrices passed after extraction; generator now delegates scan persona construction.

## P2-T07 — Conversation safety policy

- Status: Complete. Seven new safety tests passed; generator validation/fallback paths and PersonaPolicy delegate to the single policy taxonomy.

## P2-T08 — Domain models and image boundary

- Status: Complete. Opaque image-boundary tests failed before `CapturedImagePayload`; model split and 21 focused contracts passed after correcting a compile-caught split boundary.

## P2-T09 — Python policy parity

- Status: Complete. Missing-module and MLX alias failures preceded extraction; full server suite passed 38 tests in 4.64 seconds.

## P2-T10 — Exit audit

- Status: Complete; awaiting human checkpoint.
- Full iOS gate: 42 tests passed including launch/navigation UI smoke.
- Existing SAM/Vision/AIDebugLogger concurrency and full-screen warnings remain; no new Phase 2 warning.
- `git diff --check` passed; index empty; one worktree; no Codex commit.
- Summary/gap review: `Refactoring/phase-02/SUMMARY.md`; interim architecture map reconciled.
