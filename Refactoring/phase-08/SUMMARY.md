# Phase 8 Summary — Folder migration, documentation, and quality gates

## Status

P8-T01 through P8-T12 completed in strict order on `current-main`. Human-created checkpoint `f3ae3ab6c8387833bf9e17a62ed21d38103973a9` (`chore: finish folder migration, docs and CI`) is verified. Codex did not stage or commit.

Recommended checkpoint scope: all current intentional Phase 8 changes.

Recommended commit message: `chore: finish folder migration, docs and CI`

## What changed

- Reorganized the iOS client into `App`, `Domain`, `Features`, `Infrastructure`, and `Resources` without changing target membership, APIs, runtime names, or behavior.
- Moved all 38 Swift test/support files into production-mirrored capability folders without changing assertions or discovery count.
- Preserved all eight USDZ names, three Core ML packages, and asset-catalog output; verified them in the built app.
- Replaced stale README, integration, testing, and server guidance with current composition and explicit fallback truth.
- Added contributor rules for TDD, strict sequential execution, architecture ownership, secret handling, dead-code proof, documentation, and human-only commits.
- Added tested Git-bounded secret scanning and tested compatible-simulator selection.
- Added GitHub Actions gates for repository tools, secrets, server correctness lint, 192 server tests with an 80% branch-coverage floor, the complete iOS unit/UI scheme, and unsigned Debug/Release builds.
- Added the ownership audit and scorecard, then reconciled this Phase 8 repository truth into `APP_ARCHITECTURE.md`.

## TDD and sequential evidence

- P8-T01 established clean checkpoint and regression baselines before any move.
- Every production move group was followed immediately by an unsigned build; focused/full tests followed capability ownership changes.
- Secret-scanner tests failed first because the module did not exist, then passed after the smallest scanner implementation.
- Simulator-selector tests failed first because the module did not exist, then passed after the smallest selection implementation.
- Tasks transitioned only after their acceptance evidence passed. One worktree remained active, and the index remained empty.

## Final automated evidence

| Gate | Result |
|---|---|
| Server | 192 passed; 87% branch-aware package coverage; 80% floor satisfied |
| iOS | 145 Swift tests + 2 UI tests; zero failures/skips |
| Builds | unsigned generic-device Debug and Release passed |
| Repository tools | 7 unit tests passed |
| Python correctness lint | Ruff `E4,E7,E9,F` passed |
| Secrets | tracked/untracked-nonignored scan passed; ignored local secrets not opened |
| Project/workflow syntax | Xcode project plist and workflow YAML parsed |
| Repository hygiene | whitespace, empty index, ignored-tracked check, and single-worktree lock passed |

Carried warnings remain visible: deprecated `UIRequiresFullScreen`, SAM/Vision/logger Swift-concurrency isolation, Xcode run-destination, and LLDB debugger-store diagnostics. They are not Phase 8 regressions. The workflow itself has not run on GitHub because it is not committed/pushed yet; every invoked command and its syntax passed locally.

No new physical-device run is required for Phase 8. Production source/resource changes are path-only; compiled target membership, all resource names, all three compiled SAM models, all eight USDZ files, and the complete UI scheme were verified after migration. No camera, AR, segmentation, speech/audio, network, persistence schema, or runtime behavior changed, so the previously user-confirmed physical checklist remains applicable.

## Architecture result

| Aspect | Before initiative | Phase 8 |
|---|---:|---:|
| Product architecture | 7.0 | 9.3 |
| Folder organization | 7.0 | 9.7 |
| MVVM adherence | 5.0 | 9.0 |
| SOLID adherence | 5.0 | 9.4 |
| Readability | 6.0 | 9.5 |
| Prototype practicality | 8.0 | 9.3 |

The architecture is pragmatic MVVM with coordinators and ports/adapters. Strategy, Adapter, Repository, Factory, and Coordinator/Facade patterns are used at real seams. KISS remains intact: one app target, no needless module graph, and a dependency-light server core. No type owns UI, persistence, networking, AR, and AI together.

The audit finds zero unclassified confirmed-unused artifact. 75 of 83 Swift production files and all 30 package Python files meet the 300-line soft limit. Eight focused Swift exceptions are documented; `AppleGroundedChatService` and `ScanViewModel` are the first candidates only if future changes prove another independent responsibility.

## Plan-versus-reality review

| Finding | Response |
|---|---|
| Existing docs claimed live Vision, Apple TTS, and on-device sticker fallbacks | Corrected all current-behavior docs; retained Gaps A–C instead of inventing behavior during a structural phase |
| `requirements-dev.txt` did not install documented Ruff | Added a bounded Ruff dependency and verified clean installation |
| Broad Ruff defaults produced 76 pre-existing modernization/style findings | Scoped the required gate to correctness rules; corrected the one resulting multiple-import issue; recorded broad modernization as non-blocking debt |
| A fixed simulator name would make CI runner-dependent | Added a tested selector for the newest available iPhone meeting deployment target 26.5 |
| Hosted CI cannot execute before checkpoint/push | Verified YAML and every called command locally; require first hosted run after human push |
| Phase 8 moves did not implement product gaps | Correct per plan priority: structural Phases 0–8 finish first; gap work follows in isolated TDD tasks |

No Phase 8 plan defect requires reopening a completed task.

## Known-gap disposition and next recommendations

Phase 8 closes the stale-documentation and missing-CI-definition gaps. Product gaps remain deliberately lower priority and open:

1. Gap A: wire SAM-to-Vision fallback.
2. Gap B: route ElevenLabs through the production gateway and add Apple TTS fallback.
3. Gap C: cloud/on-device sticker fallback.
4. Gap D: collection search/filter.
5. Gap E: obtain decisions for initial tab and onboarding persistence.
6. Gap F: settle iPad/orientation/deprecated-full-screen behavior.
7. Gaps G–H: production Cloudflare boundary and hardening; keep Mac server development-only during migration.
8. Gap I: accessibility and localization.
9. Gap J: separate short-question safety from fact-snippet safety.
10. Maintenance: Swift 6 isolation/sendability migration, heuristic grammar correction, and monitored large-file seams.

After the human checkpoint and first hosted CI result, execute accepted gap tasks strictly one at a time in the plan's A–J priority/order unless the maintainer explicitly reprioritizes. Do not begin mandatory `FINAL-T01` until each gap is closed, explicitly deferred with owner/reason, or removed from scope. Then re-read and reconcile the architecture guide again; this Phase 8 snapshot does not replace that final task.

Security follow-up: a credential was exposed in earlier local terminal output. Rotate/revoke it outside repository work if not already done. Never inspect or commit `Supporting/Secrets.xcconfig` while doing so.

## Rollback

Before commit, revert the Phase 8 change set as one unit if the maintainer rejects it. After the human checkpoint, revert that checkpoint rather than moving files by hand. Resource runtime names and public behavior were preserved, so no data/schema migration rollback is required.
