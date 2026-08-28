# Phase 1 Summary — Establish test infrastructure and seams

## Outcome

Phase 1 technical work is complete. Kida now has dependency-light server tests, iOS unit and UI targets, shared Swift/Python contract fixtures, deterministic dependency seams, initial scan/provider characterization, a reproducible local gate, and a carried-forward dead-code audit. The phase is not formally complete until the user reviews the work and creates at least one human checkpoint commit.

No architecture extraction or known-gap feature implementation was started. The only intentional product-safety correction is generation-based invalidation of an explicitly cancelled scan result, introduced by a failing stale-result test.

## Baseline and current state

- Branch: `current-main`.
- Immutable starting checkpoint: `9ada58a071d65ebdfe55ae71e45eaa7034e2dd49` (`chore: record phase 0 baseline verification`).
- Working tree: intentional Phase 1 changes plus four carried Phase 0 closeout/sign-off record corrections; nothing is staged.
- Executor commits: none.
- Phase 1 human commits: none yet; required checkpoint pending.
- Canonical project spelling used everywhere: `kida.xcodeproj`.

## Sequential task results

| Task | Result | Primary evidence |
|---|---|---|
| P1-T01 | Revalidated the actual Phase 0 SHA, server collection failure, unsigned build, and warning baseline | `EVIDENCE.md` P1-T01 |
| P1-T02 | Replaced the blocked script test with structured dependency-light pytest while retaining all 26 assertions | 10 safety/normalizer cases pass |
| P1-T03 | Characterized health, routes, auth, validation, fallback, retrieval, and sticker-unavailable HTTP behavior | 9 loopback API cases pass |
| P1-T04 | Added eleven fictional shared request/response/error fixtures and Python validation | 8 fixture cases pass |
| P1-T05 | Added `KidaTests` and `KidaUITests` with generated-scheme discovery | `build-for-testing` succeeds for all three targets |
| P1-T06 | Characterized Swift contracts, sanitation, label/risk/personality policy, SAM math, and fact ranking | 14 domain/contract tests pass |
| P1-T07 | Added narrow substitution seams and deterministic provider/initial-scan tests | Full iOS unit count increases to 21 and passes |
| P1-T08 | Added `TESTING.md` and ran server, unit, UI, and unsigned-build gates | 27 Python + 21 Swift + 1 UI; build passes |
| P1-T09 | Audited unused candidates/additions, reconciled gaps, and refreshed this architecture guide | `DEAD_CODE_AUDIT.md`, `APP_ARCHITECTURE.md`, this summary |

Exactly one phase and one task were active at a time. No agents, worktrees, threads, or task workstreams ran in parallel. Build/test tools used their own internal concurrency only.

## Changes made

### Server tests and collection boundary

- Added `Server/requirements-dev.txt` with test-only pytest and coverage dependencies.
- Added structured policy, API, and contract suites under `Server/tests`.
- Ported every assertion from `Server/test_safety_policy.py`; deleted the obsolete script only after parity passed.
- Moved Pillow import into `prepare_image_for_mlx`, so pure JSON normalization can collect without Pillow, MLX, torch, rembg, or model loading.
- Kept server routes, auth, payloads, fallback order, and runtime dependencies unchanged.

### Shared contracts

- Added eleven sanitized fictional documents under `Contracts/Fixtures` for understand, retrieve, sticker, lenient card, risk, heuristic, and error shapes.
- Python validates serializer/sanitizer compatibility; Swift decodes every fixture containing an object card.
- Preserved the current heuristic grammar as characterization instead of silently changing a cross-stack fixture.

### iOS test infrastructure

- Added filesystem-synchronized `KidaTests` and `KidaUITests` targets and their app dependencies/resources.
- Added deterministic tests for label normalization, flexible card decoding/sanitation, risk/personality mapping, coordinate math, fact ranking, shared fixtures, provider cascade/HTTP request formation, and initial scan orchestration.
- Added a UI launch/navigation smoke test that does not enter camera content or request permission.

### Minimal production seams

- Added `HTTPTransport`, `ScannedItemStoring`, `StickerProviding`, `ObjectVoicing`, `ScanClock`, and `ScanPhraseChoosing` boundaries at actual platform/nondeterminism/test variation points.
- `CollectionViewModel` and `ScanViewModel` accept capability dependencies while their ordinary construction retains the prior repository/services, `URLSession.shared`, system clock, and random choice.
- `ScanViewModel` uses one generation token to reject a cancelled stale segmentation result and exposes `cancelActiveScan()`; removal invalidates any in-flight scan first.
- The UI smoke argument skips only eager SAM/character preparation. It does not alter normal launch composition.

### Documentation and execution controls

- Added `TESTING.md` with ordered reproducible local commands and device/service exclusions.
- Added full Phase 1 tasks/evidence/dead-code/summary records and updated the global state/decisions.
- Rechecked and updated `APP_ARCHITECTURE.md` now, because its target/test topology, repository map, lifecycle claim, gap list, counts, and verification record were stale after Phase 1.

## Verification evidence

| Gate | Result |
|---|---|
| Server full suite | `27 passed in 4.61s` |
| iOS unit/contracts | 21 tests passed; exit 0 |
| iOS UI smoke | 1 test passed in 12.195 seconds |
| Unsigned generic-iOS Debug build | Exit 0 |
| Project syntax | `plutil -lint kida.xcodeproj/project.pbxproj`: OK |
| Patch whitespace | `git diff --check`: passed |
| External services/models | No public network, credentials, production model inference, camera, or microphone used |

The server HTTP suite requires permission to bind an ephemeral `127.0.0.1` port. Xcode test/build commands require CoreSimulator/developer-cache access outside the outer filesystem sandbox. Both are execution-environment requirements, not application failures.

## Behavior and compatibility

- Client/server JSON shapes: unchanged; fixtures now freeze the current shapes.
- Persistence schema and image layout: unchanged.
- Provider defaults and order: unchanged.
- Server runtime routes and auth: unchanged.
- Ordinary model/character preload: unchanged.
- Intentional correction: a scan cancelled while segmentation is in flight cannot subsequently place that stale result.
- Test-only behavior: `-kida-ui-smoke-test` suppresses eager dependency preparation for the UI smoke launch.

## Findings reviewed from Phase 0

| Finding | Phase 1 disposition |
|---|---|
| GAP-0-01 stale pre-baseline assumptions | Closed: every test and architecture correction uses actual checkpoint behavior |
| GAP-0-02 eager Pillow import | Closed for policy/contract collection through boundary-local import and structured tests |
| GAP-0-03 Swift concurrency warnings | Open and expanded with exact SAM2, Vision, and logger warnings; behavior first characterized |
| GAP-0-04 canonical lowercase project | Closed operationally: all commands/docs use `kida.xcodeproj` |
| GAP-0-05 tracked Xcode user data | Open, classified for later reviewed cleanup; nothing deleted |
| Phase 0 unused candidates | Every candidate carried into `DEAD_CODE_AUDIT.md`; no production candidate deleted |

## Gaps discovered or refined

| Gap | Severity/priority | Evidence | Disposition |
|---|---|---|---|
| GAP-1-01 heuristic “a object/as a object” grammar | Low; below refactoring | Shared heuristic fixture and server sanitizer output | Preserve contract now; later failing policy/contract test before correction |
| GAP-1-02 onboarding is not persisted | Medium product gap; below refactoring | `RootView` always transitions splash → onboarding; earlier architecture claim was wrong | Architecture corrected; require product approval and UI test before behavior change |
| GAP-1-03 Swift 6 isolation surface is wider than original SAM warning | Medium technical | SAM model/helper, Vision buffer/await, and logger warnings reproduced | Address in owning adapter phases after characterization; do not suppress |
| GAP-1-04 UI tests would eagerly prepare production models | Medium tooling, closed | App composition prepared SAM on launch | Scoped smoke argument and injection flag prevent it; ordinary launch unchanged |
| GAP-1-05 no hosted CI enforcement | Medium tooling | Local gate exists, no workflow | Keep local gate authoritative; add simple hosted enforcement only when environment/signing/runtime is defined |

Previously known product gaps—hybrid Vision fallback not composed, remote-only sticker behavior, no AVSpeech fallback, placeholder collection filtering, initial Collection tab, iPad/full-screen uncertainty, direct client secrets, historical integration notes, server production hardening, and device-only validation—remain lower priority than the sequential refactoring plan. They require independent failing tests and, where intent is ambiguous, user clarification.

## Dead-code and unused-item result

- Confirmed unused additions from Phase 1: none.
- Obsolete test removed: only `Server/test_safety_policy.py`, after all 26 assertions were mechanically retained in structured tests.
- Strong pre-existing candidates retained: comment-only face/bubble files, `LocalPersonaFactory`, historical commented code, likely unused mug assets, and tracked user state.
- Dormant but product-significant: `HybridObjectSegmenter`; it must be wired or deleted after the fallback decision, not mislabeled as ordinary dead code.
- Live deprecated configuration: `UIRequiresFullScreen`; migration needs iPad/orientation intent.
- New protocols, doubles, fixtures, dev dependencies, and launch flag all have documented call sites/reasons.

## Quality score after Phase 1

Phase 1 improves testability and dependency direction but intentionally does not claim the final 8/10 architecture target before extraction.

| Aspect | Before | After | Why it changed | Main work remaining for 8/10 |
|---|---:|---:|---|---|
| Product architecture | 7.0 | 7.5 | Shared contracts and external boundaries are now explicit/tested | Named use cases/coordinators, composition root, safety separation |
| Folder organization | 7.0 | 7.5 | Dedicated test/fixture/record locations are navigable | Split catch-all production files; remove/isolate legacy code |
| MVVM adherence | 5.0 | 5.5 | ViewModels no longer require several concrete dependencies | Move workflows/entities out of `ScanViewModel`; presentation-only state |
| SOLID adherence | 5.0 | 6.0 | Small capability ports and substitutability tests reduce concrete coupling | Split multi-reason types and adapters; document semantic contracts |
| Readability | 6.0 | 6.5 | Tests document behavior and local gate/docs match reality | Decompose oversized files/functions and remove historical blocks |
| Prototype practicality | 8.0 | 8.5 | Most behavior can be verified without models/services/device | Keep abstractions light; add selective integration/device confidence |

## Plan-vs-execution gap review

- The phase achieved all technical exit gates in the approved order.
- The plan said dependency injection must preserve runtime composition. Defaults remain the same; the one stale-cancellation change is separately recorded as a test-driven safety correction.
- The plan requested a one-command script/Make target only if simple. Direct commands were clearer because simulator selection must be explicit, so no wrapper was added.
- Initial scan tests do not yet drive post-placement persona, conversation, voice playback, sticker persistence, or second-session cancellation end-to-end. Their fakes exist, and those workflows remain assigned to focused later phases rather than expanding Phase 1.
- Static whole-program analyzers were not installed. The audit therefore classifies candidates but authorizes no product deletion; Phase 7 still owns analyzer-backed cleanup.

## Recommendations for Phase 2

1. Start only after the human Phase 1 checkpoint is verified and this phase is signed off.
2. Use the 21 Swift and 27 Python tests as the mandatory green baseline; add the missing full policy matrices before extraction.
3. Extract pure label, risk, personality/voice, persona, and conversation-safety policies one at a time in the plan's order.
4. Keep UIKit/AR/transport DTOs outside the resulting domain boundaries; do not broaden the Phase 1 protocols into a framework.
5. Treat Swift/Python policy parity as a shared-fixture requirement, especially for risk and deterministic safety responses.
6. Do not fix lower-priority grammar/onboarding/fallback gaps inside a behavior-preserving extraction commit.
7. After Phase 2, compare actual work with this summary and update the next phase tasks if extraction exposes new adapter ownership or dead-code candidates.

## Recommended human checkpoint

- Why now: server/client characterization and test seams form one coherent safety-net checkpoint before pure-domain extraction.
- Recommended scope: all intentional Phase 1 production seams, test targets/tests, shared fixtures, server harness/import boundary, local testing guide, architecture reconciliation, and `Refactoring/` records currently shown by `git status`.
- Exclude: local virtual environments, derived data, xcresult bundles, secrets, generated files, ignored duplicate projects, and unrelated user changes.
- Recommended commit message: `test: establish client and server characterization harnesses`.
- Executor action: nothing was staged or committed.

## Phase sign-off

- [x] Technical exit gate passed.
- [x] Every P1-T01 through P1-T09 task executed sequentially.
- [x] Summary, gap review, dead-code review, architecture-doc review, and Phase 2 recommendations completed.
- [x] Executor reviewed evidence and created no commit.
- [x] Human reviews/signs off Phase 1 through the instruction to run the next phase.
- [x] Human-created Phase 1 commit `38118d9d4a3c4f7fb328b67ebe8fe440a19c8623` is verified with the recommended subject and scope.
- [x] Phase 1 is marked Complete and inactive before Phase 2 preparation.

- Reviewer/date: Dzikry Aji Santoso / 2026-08-28 (sign-off expressed by instruction to run the next phase).
