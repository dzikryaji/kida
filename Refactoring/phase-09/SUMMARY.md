# Phase 9 Summary — Local safety and segmentation reliability

## Status

P9-T01 through P9-T07 completed in strict order on `refactor`. Technical work is complete; the human-created Phase 9 checkpoint is pending. Codex did not stage, commit, or push.

Recommended checkpoint scope: all current intentional Phase 9 changes plus the Phase 8 checkpoint-acceptance records already present after `f3ae3ab`.

Recommended commit message: `fix: close safety and segmentation fallback gaps`

## Outcomes

- Closed Gap J without weakening fact sanitation. `is_safe_search_question` now accepts concise safe questions, while `is_safe_fact_snippet` retains its existing minimum-length and content restrictions.
- Preserved search-over-child precedence, markup/whitespace cleanup, the 160-character boundary, exact 400 errors, response payloads, and compatibility entry points.
- Closed Gap A by composing `HybridObjectSegmenter` in the live graph: SAM runs first, Vision runs once after nil, and dual failure keeps the center-guide behavior.
- Added cancellation protection after SAM completes, preventing late SAM output and preventing Vision work for canceled tasks.
- Added a Debug-only forced-Vision launch argument for repeatable physical testing. Release composition remains the hybrid.
- Updated shared fixtures, runtime/integration/testing/server docs, the architecture replication guide, gap plan, evidence, decision log, and execution state.

## TDD record

1. The short-question service test failed with `Unsafe searchQuestion`; the new question policy made it pass while fact-policy tests remained unchanged.
2. API, compatibility, schema and shared-fixture coverage proved accepted short questions and rejected unsafe short/long questions.
3. Hybrid behavior tests passed while two desired production-composition assertions failed, isolating the missing SAM-to-Vision wiring.
4. One composition-root change made the hybrid and composition suites pass.
5. A cancellation test failed because late SAM success escaped cancellation; a post-SAM check fixed it.
6. A full-unit-target Red proved the missing forced-Vision verification seam; the Debug-only argument made it pass.

No phase or task overlapped another. Tests may use their own internal concurrency, but one plan task and one worktree remained active.

## Final evidence

| Gate | Result |
|---|---|
| Server | 197/197 passed in 15.08 seconds; 87% branch-aware package coverage |
| Server correctness | Ruff `E4,E7,E9,F` passed |
| Repository tools | 7/7 passed |
| Secrets | tracked/untracked-nonignored scan passed |
| iOS | 151 Swift tests + 2 UI journeys passed; parallel testing disabled |
| Builds | final unsigned generic-device Debug and Release passed |
| Physical device | normal hybrid, cancel/no-late-result, forced Vision, blank surface, and restored normal scan passed on Aji's iPhone |
| Python unused audit | Vulture found zero at 80%; its five 60% findings are the previously classified standard-library HTTP/thread hooks |
| Swift unused audit | Periphery reported 10 previously classified synthesized/assign-only false positives; no unresolved production item and no dormant Gap A segmenter |
| Repository | `git diff --check` passed; index empty; one worktree; branch `refactor` |

Carried warnings remain: SAM/Vision/logger Swift concurrency, deprecated `UIRequiresFullScreen`, run-destination diagnostics, simulator RealityKit material messages, and the non-failing LLDB debugger-store diagnostic. Phase 9 introduced no new compiler warning.

## Architecture and quality review

Phase 9 preserves pragmatic MVVM with coordinators and ports/adapters. The composition root chooses segmentation strategy; neither `ScanViewModel` nor `ScanFrameProcessor` gained provider policy. Server question validation remains an injected pure domain policy. No file became a god object, and no production folder move was needed.

| Aspect | Phase 8 | Phase 9 assessment |
|---|---:|---:|
| Product architecture | 9.3 | 9.5 |
| Folder organization | 9.7 | 9.7 |
| MVVM adherence | 9.0 | 9.1 |
| SOLID adherence | 9.4 | 9.6 |
| Readability | 9.5 | 9.6 |
| Prototype practicality | 9.3 | 9.6 |

The improvements come from activating existing Strategy composition, separating two policy responsibilities, preserving a single fallback owner, and making physical fallback verification deterministic. Scores remain judgments tied to the observable criteria in the plan, not formal measurements.

## Unused-code and single-responsibility review

- Every Phase 9 production symbol has runtime and test references.
- `is_safe_search_question` is used by server composition and parity/service/API tests.
- `HybridObjectSegmenter` and `VisionObjectSegmenter` are now live production strategies; Periphery no longer classifies them as dormant Gap A work.
- The forced-Vision argument is Debug-only, documented, tested, and used by the physical checklist; it is not speculative dead code.
- The new test file owns only cascade behavior. Existing composition tests own only graph selection.
- High-confidence Python and reconciled Swift analyzers found zero unexplained unused class, file, function, property, parameter, import, resource, configuration value, or dependency.

## Plan-versus-reality review

| Finding | Response |
|---|---|
| The plan required physical Vision proof but provided no deterministic way to force the adapter | Added a tested Debug-only launch argument; Release behavior remains unchanged |
| Direct device launch initially failed because the developer profile was not trusted | Paused P9-T06, documented the blocker, resumed after user trust, then completed every device check |
| A method-level Swift Testing selector selected no case | Used the full unit target to obtain the intended Red, then used focused suites and the complete scheme for Green/regression |
| Exact stopwatch values were not supplied | User explicitly confirmed each checklist and its stated budgets passed; evidence records this limitation instead of inventing timings |
| Sandbox denied localhost and CoreSimulator access | Re-ran the same tests with approved access; passing reruns distinguish environmental denial from product failure |
| Hosted actions use a deprecated Node 20 runtime | Remains CI maintenance debt; unrelated to Gap A/J and does not reopen Phase 9 |

No plan defect requires reopening a Phase 9 task. Future physical plans should include the verification seam and require numeric timing capture before the first device run.

## Gap disposition and next phase

- Gap A: Closed technically; SAM-to-Vision production cascade, cancellation, center fallback and device behavior are proven.
- Gap J: Closed technically; safe short questions round-trip and unsafe questions stop before retrieval without weakening facts.
- No new product gap was created.
- Phase 10 remains locked until the maintainer creates and confirms the Phase 9 checkpoint.
- After checkpoint verification, Phase 10 may establish the Cloudflare gateway/security foundation only through P10-T01 onward.
- The mandatory initiative-final architecture reconciliation remains after Phase 17. This Phase 9 architecture update does not replace it.

## Rollback

Before checkpoint, revert the Phase 9 working-tree changes as one reviewed unit. After checkpoint, revert that commit rather than manually undoing policy or composition. There is no persisted-data or public-payload migration.
