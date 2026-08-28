# Phase 2 Summary — Pure domain models and policies

- Date: 2026-08-28
- Technical status: Complete; awaiting the required human-created checkpoint commit.
- Completed tasks: P2-T01 through P2-T10, strictly sequential.
- Deferred work: existing Swift concurrency warnings (GAP-0-03/GAP-1-03), heuristic grammar (GAP-1-01), onboarding persistence (GAP-1-02), and classified dead-code candidates remain with their later-phase owners.

## Delivered boundaries

- Swift domain policy now has one explicit home for label normalization, risk, personality/voice identity, deterministic persona construction, and conversation safety.
- `FoundationPersonaGenerator` retains Foundation Models orchestration but delegates deterministic decisions.
- `AIModels.swift` was split into object-card, persona/voice, and conversation contracts under `Kida/Domain/Models`.
- Detection/segmentation models no longer expose `UIImage`; `CapturedImagePayload` contains UIKit at the infrastructure boundary.
- Python normalization, risk, short-text sanitation, and fact safety live in `Server/kida_policy.py`; both server and MLX runner route shared behavior through it.
- GAP-2-01, the Swift/Python label-normalization mismatch for plush and underscore input, is closed.

## TDD and validation

- Every behavior-bearing extraction recorded a failing test before production changes.
- iOS final gate: 42 tests passed, including the launch/navigation UI smoke.
- Server final gate: 38 tests passed in 4.64 seconds.
- Codable object-card fixtures, provider order, scan cancellation/fallback, persistence schema, routes, and runtime composition remain unchanged.
- Warning audit: the Phase 1 SAM/Vision/AIDebugLogger concurrency warnings and `UIRequiresFullScreen` deprecation remain; Phase 2 introduced no new warning.
- Repository audit: `git diff --check` passed, the index is empty, and no commit was created.

## Plan-versus-reality and gap review

- Persona safety filtering briefly required a task-local duplicate during P2-T06; P2-T07 removed it when the shared safety policy became the legal active task.
- The mechanical model split initially retained duplicate conversation declarations; the focused compile gate caught it before task completion, and the corrected contracts passed.
- The old `KidaModels.swift` teaching sample still contains commented `UIImage` text. It was not deleted because Phase 2 carried it as a dead-code candidate; Phase 6 must classify it with two forms of evidence.
- `ScannedItem.swift` remains a SwiftData persistence model under `Models`, not a pure domain model. A later organization phase should move persistence ownership without changing schema.
- Server and Swift share tested semantic matrices, not generated cross-language source. Drift remains a maintenance risk; keep parity tests mandatory.

## Quality movement and next-phase recommendation

Phase 2 materially improves architecture boundaries, folder ownership, SRP, dependency direction, readability, and testability. It does not claim the initiative-wide 8/10 target yet because presentation MVVM, oversized coordinators, concurrency adapters, and dead-code cleanup remain later work.

Phase 3 may start only after the human checkpoint below is created and verified. It should consume the carried warning evidence and preserve all Phase 2 contract matrices.

## Recovery and checkpoint

Rollback is a single Phase 2 checkpoint reversal because no schema, route, or fixture format changed.

Recommended human commit:

`refactor: extract deterministic domain policies`

Include the Phase 2 Swift/server production files, tests, refactoring records, and interim `APP_ARCHITECTURE.md` update. Codex did not stage or commit anything.

