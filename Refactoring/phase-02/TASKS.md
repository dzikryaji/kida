# Phase 2 Tasks — Extract pure domain models and policies

## Phase status

- Status: Awaiting human checkpoint
- Goal: isolate deterministic cross-platform policy and contracts from UIKit, networking, model sessions, AR, and server transport without changing observable behavior.
- Active task: P2-T10 only.
- Previous-phase gate: Phase 1 Complete; human checkpoint `38118d9` verified.

## Carried findings and constraints

- [ ] Keep GAP-0-03/GAP-1-03 concurrency warnings visible; do not mix adapter isolation fixes into pure-policy extraction.
- [ ] Preserve GAP-1-01 heuristic grammar and GAP-1-02 onboarding behavior; both remain lower priority.
- [ ] Keep `HybridObjectSegmenter`, tracked user state, legacy/comment-only files, mug assets, and other dead-code candidates classified but undeleted.
- [ ] Preserve fixtures, persistence schema, routes, provider order, fallback behavior, and runtime composition.
- [ ] Domain code must not import SwiftUI, UIKit, ARKit, RealityKit, AVFoundation, Speech, SwiftData, Foundation Models, or networking APIs.

## Sequential task checklist

### P2-T01 — Verify checkpoint, baseline, and policy ownership
- Status: Complete
- [x] Verify Phase 1 checkpoint and repository state.
- [x] Re-run 27 Python and 21 Swift baseline tests.
- [x] Inventory Swift/Python policy declarations, callers, imports, overlaps, and hotspots.
- [x] Map every Phase 1 finding to a Phase 2 disposition or later owner.
- Exit: baseline green and policy sources of truth identified.

### P2-T02 — Complete object-card decoding and sanitation contracts
- Status: Complete
- Red: add missing confidence, required-field, optional-enum, array, name/description/risk and length cases.
- Green: smallest corrections only; odd current behavior remains characterization.
- Refactor: centralize fictional builders/fixtures without moving policy yet.
- Exit: comprehensive card contract/sanitation tests green.

### P2-T03 — Extract pure object-label normalization
- Status: Complete
- Red: expand Swift/Python parity for aliases, casing, underscores, commas, blanks and invalid input.
- Green: move normalization into pure domain files and route callers through it.
- Refactor: remove duplicates only after parity.
- Exit: one normalization source per platform, behavior unchanged.

### P2-T04 — Extract pure object-risk policy
- Status: Complete
- Red: cover high/contextual objects, active evidence, downgrades, toys/safety modifiers and generic notes.
- Green: extract deterministic Swift/Python policy; callers delegate.
- Refactor: remove duplicated sets/branches after parity.
- Exit: pure deterministic risk policy with cross-language agreement.

### P2-T05 — Extract personality and voice-identity policy
- Status: Complete
- Red: cover risk precedence, taxonomy, suggestions, deterministic voice identity and expression collapse.
- Green: extract pure policy and route current callers through it.
- Refactor: separate domain decisions from RealityKit bridges.
- Exit: personality/voice policy independently tested with no platform imports.

### P2-T06 — Extract deterministic persona policy
- Status: Complete
- Red: characterize safe/rejected names, fallback naming, facts, greeting, description, risk/emotion/voice and absent-model fallback.
- Green: move deterministic persona construction out of `FoundationPersonaGenerator`.
- Refactor: leave Foundation Models orchestration in the adapter.
- Exit: generator no longer owns scan-persona construction.

### P2-T07 — Extract conversation safety policy
- Status: Complete
- Red: cover unsafe, unsupported, empty/overlong, risky-object and model-failure responses.
- Green: extract pure classification/validation/fallback outside prompts.
- Refactor: route chat validation through policy without changing orchestration.
- Exit: safety testable without Foundation Models and cannot be bypassed by prompt changes.

### P2-T08 — Split domain models and remove platform images from domain contracts
- Status: Complete
- Red: protect Codable shapes and scan/provider behavior with compile/fixture tests.
- Green: split cohesive models and replace domain-facing `UIImage` with an opaque/application frame payload or data boundary.
- Refactor: keep UIKit compatibility in infrastructure; preserve JSON and SwiftData schema.
- Exit: pure models/policies have clear ownership and no UIKit dependency.

### P2-T09 — Extract equivalent Python policy modules and prove parity
- Status: Complete
- Red: shared matrices exercise current entry points and proposed pure modules.
- Green: move normalization, sanitation/risk and deterministic safety from handler/runner files.
- Refactor: handlers and runner import policy instead of duplicating it.
- Exit: dependency-light Swift/Python semantics agree where shared.

### P2-T10 — Audit, validate, summarize and request checkpoint
- Status: Complete
- [ ] Update dead-code audit for duplicates and new artifacts.
- [ ] Run server, Swift unit, UI smoke, unsigned build and repository checks.
- [ ] Compare all Phase 1 findings with Phase 2 work.
- [ ] Write summary, gap review, score movement and Phase 3 recommendations.
- [ ] Review/update `APP_ARCHITECTURE.md` if materially stale; preserve final reconciliation.
- [ ] Recommend exact commit scope/message; never stage or commit.
- Exit: technical Phase 2 gate passes and waits for human checkpoint.

## Phase exit checklist
- [x] P2-T01 through P2-T10 completed strictly in order.
- [x] Pure Swift policies have no prohibited platform imports.
- [x] Swift/Python normalization, risk and shared contracts agree.
- [x] Deterministic persona and conversation safety are outside model transport.
- [x] `FoundationPersonaGenerator` no longer constructs scan personas.
- [x] Full local gate passes with warning changes explained.
- [x] No confirmed-unused Phase 2 addition remains.
- [x] Summary, gap review, architecture review and Phase 3 recommendations complete.
- [ ] At least one human-created Phase 2 commit verified.

## Commit policy
The executor never stages or commits. Suggested final message: `refactor: extract deterministic domain policies`.
