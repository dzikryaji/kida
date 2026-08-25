# Phase 0 evidence — Stabilize and capture the baseline

## Evidence conventions

- Commands are recorded without secrets and with concise results.
- Full transient build logs remain outside Git unless a failure excerpt is needed.
- Each result is linked to a Phase 0 task ID.

## P0-T01 — Establish execution records and lock

- Date: 2026-08-25
- Starting branch: `current-main`
- Starting SHA: `ba775da78666f2a188afe15837d7bd2d67b43cb9`
- Initial `git status --porcelain=v2 --branch --untracked-files=all`: clean.
- `git worktree list --porcelain`: one worktree, `/Users/dzikryaji/Documents/code/Swift/Kida`, on `current-main`.
- Parallel plan work detected: No.
- Files created: `Refactoring/README.md`, `Refactoring/STATE.md`, `Refactoring/DECISIONS.md`, `Refactoring/phase-00/TASKS.md`, and this evidence record.

## P0-T02 — Verify accepted baseline commit and scope

- Date: 2026-08-25
- Candidate inspected: `ba775da78666f2a188afe15837d7bd2d67b43cb9`
- Actual subject: `docs: add architecture and sequential TDD refactoring plan`
- Author/committer: Dzikry Aji Santoso `<100667379+dzikryaji@users.noreply.github.com>`
- Changed paths: added `APP_ARCHITECTURE.md`; added `REFACTORING_TDD_PLAN.md`; no production, test, project, resource, server, secret, or dependency file.
- Parent: `ecd14bc1d1ba487acd361cbd82a2952e648b10d9`.
- Verification: both documents exist in the commit; `git diff-tree --no-commit-id --name-only -r` lists exactly those two paths.
- Working-tree review: the task began with only the intentional untracked `Refactoring/` execution records created by P0-T01.
- Result: this is a verified human-created Phase 0 baseline commit. The executor did not create or modify it.
- Documentation correction: both architecture documents now record the accepted SHA/subject and disclose that earlier uncommitted app changes were restored before the baseline.

### GAP-0-01 — Initial architecture audit observed a different live working tree

- Category: Plan/code documentation gap
- Severity: Medium
- Evidence: the original provenance paragraph said the guide described uncommitted app changes; baseline commit `ba775da` contains no app changes and production matches `ecd14bc`.
- Affected task/phase: P0-T02, P0-T05, Phase 1 characterization, and final architecture reconciliation.
- Current impact: structural and behavior claims derived only from the removed local changes cannot be assumed to describe committed behavior.
- Options considered: recreate removed work; ignore the mismatch; disclose and reverify against the accepted baseline.
- Recommended disposition: disclose and reverify. Do not recreate or infer deleted unrelated work.
- Disposition: Add verification to current inventory and Phase 1 characterization; retain final reconciliation requirement.
- Owner/review condition: Phase 1 executor must map characterization tests to actual `ba775da` production source; final documentation task must resolve all remaining differences.

## P0-T03 — Capture toolchain and executable baseline

- Date: 2026-08-25
- Xcode: 26.6 (build 17F113).
- Swift: Apple Swift 6.3.3, `swiftlang-6.3.3.1.3`, target `arm64-apple-macosx26.0`.
- macOS: 26.5.2 (build 25F84).
- System Python: 3.9.6.
- `xcodebuild -project Kida.xcodeproj -list`: one target and one shared scheme, both `Kida`; Debug and Release configurations.

### Server safety baseline

- Command: `python3 Server/test_safety_policy.py`
- Exit: 1 before test discovery.
- Reproducible failure: importing `mlx_vlm_runner.py` raises `ModuleNotFoundError: No module named 'PIL'`.
- Interpretation: the existing safety test is coupled to the ML runner's image dependency and cannot execute in dependency-light system Python. No packages were installed and no live service was contacted.

### Unsigned iOS build

- Command: `xcodebuild -project Kida.xcodeproj -scheme Kida -configuration Debug -sdk iphoneos -destination generic/platform=iOS -derivedDataPath /private/tmp/KidaPhase0DerivedData CODE_SIGNING_ALLOWED=NO build`
- SDK: iPhoneOS 26.5; destination: generic iOS device; configuration: Debug; signing disabled.
- Sandboxed attempt: exit 65 because nested Xcode `sandbox-exec` operations for the linker/Core ML tools were denied by the outer execution sandbox. This was an environment failure, not a source failure.
- Approved outside-sandbox retry: exit 0 with `** BUILD SUCCEEDED **`.
- Observed warnings: `UIRequiresFullScreen` is deprecated from iOS 26.0; `SAM2ObjectSegmenter.swift` emits actor-isolation warnings that become errors in Swift 6 language mode; AppIntents metadata reports no AppIntents dependency/shortcuts.
- Generated output: `/private/tmp/KidaPhase0DerivedData`, outside the repository.
- Not exercised: camera, AR, physical-device Core ML behavior/performance, ASR, TTS, local VLM, sticker service, Gemini, ElevenLabs, Tavily, or network fallbacks.

### GAP-0-02 — Server safety test cannot run in a dependency-light environment

- Category: Tooling/test gap
- Severity: High for refactoring safety; current production behavior is unchanged.
- Evidence: system Python fails during import of `PIL` before `unittest` runs any test.
- Affected task/phase: P0-T03 and Phase 1.
- Current impact: server risk-policy behavior cannot be verified without installing ML/image dependencies.
- Options considered: install the full ML profile now; run no test; isolate pure risk policy and test dependencies in Phase 1.
- Recommended disposition: Phase 1 must create a dependency-light structured test target and separate pure safety policy from ML runner imports before server refactoring.
- Disposition: Change/add Phase 1 prerequisite task.
- Owner/review condition: Phase 1 executor; complete when safety-policy tests run in a clean lightweight Python environment without model/Pillow imports unless the tested behavior needs images.

### GAP-0-03 — Swift concurrency warnings are future errors

- Category: Code/tooling gap
- Severity: Medium.
- Evidence: successful build warns that main-actor-isolated model properties and `SAMFeatureProvider` initialization/conformance are used from a nonisolated actor context; diagnostics state this is an error in Swift 6 language mode.
- Affected task/phase: Phase 1 characterization and the later segmentation extraction.
- Current impact: Swift 5 mode builds, but migration/toolchain strictness can turn warnings into failures.
- Recommended disposition: capture segmentation behavior first, then resolve isolation at the owning boundary; do not silence warnings without tests.
- Disposition: Change/add Phase 1 warning-baseline task and carry into segmentation phase.
- Owner/review condition: Phase 1 records warning count/contracts; relevant refactoring phase removes or justifies diagnostics.

## P0-T04 — Audit secret tracking and project identity

- Date: 2026-08-25

### Secret filename/index/history audit

- `.gitignore` rules explicitly ignore `Secrets.xcconfig`, `Server/.env`, `Server/.env.local`, and `Server/secrets.env`.
- `git check-ignore -v` confirmed those four representative local paths are ignored by the intended rules.
- `git ls-files` found none of the prohibited local filenames tracked.
- Filename-only Git history search found no prohibited local secret filename. It found only the safe `Server/.env.example` template.
- Safe templates tracked: `Supporting/Secrets.example.xcconfig` and `Server/.env.example`.
- Local `Supporting/Secrets.xcconfig` exists and is ignored. Its contents were not read or printed.
- Result: no secret file is tracked or introduced by Phase 0. This is a filename/index audit, not a full historical secret-content scanner; secret scanning remains a CI task.

### Canonical Xcode project audit

- Git tree/index canonical path: `kida.xcodeproj` (lowercase), including `project.pbxproj` and workspace metadata.
- The current case-insensitive macOS checkout presents the directory as `Kida.xcodeproj`; both spellings resolve locally, but only lowercase is reproducible on a case-sensitive clone.
- `Kida 2.xcodeproj` is ignored and contains only `xcuserdata` files. It has no `project.pbxproj` and no workspace `contents.xcworkspacedata`, so it cannot define an independent buildable project.
- Classification: confirmed disposable local Xcode user-state residue. It was not deleted because Phase 0 is read-only for cleanup and the plan requires evidence before removal.
- Documentation correction: reproducible commands and plan rules now use the exact tracked lowercase path.
- Additional hygiene candidate: several `xcuserdata` paths are already tracked under canonical `kida.xcodeproj` despite current ignore rules. They require a reviewed removal batch later; ignore rules alone do not untrack them.

### GAP-0-04 — Tracked project case differs from local displayed case

- Category: Folder/reproducibility gap
- Severity: Medium.
- Evidence: `git ls-tree` and `git ls-files --stage` report `kida.xcodeproj`; prior command examples used `Kida.xcodeproj`.
- Affected task/phase: P0-T04 and documentation/folder migration.
- Current impact: commands using uppercase can fail on a case-sensitive clone.
- Recommended disposition: use exact lowercase Git path in documentation and retain one canonical project.
- Disposition: Documentation fixed now; enforce during folder/CI work.
- Owner/review condition: later CI must build from a clean checkout using `kida.xcodeproj`.

### GAP-0-05 — Xcode user-state files are already tracked

- Category: Dead-code/repository hygiene gap
- Severity: Low.
- Evidence: Git contains `xcuserdata` scheme-management, breakpoint, and UI-state paths even though `.gitignore` excludes `xcuserdata/` and `*.xcuserstate` for new files.
- Affected task/phase: P0-T05 inventory and dead-code cleanup phase.
- Current impact: personal IDE state creates noise and ownership ambiguity; build source remains unaffected.
- Recommended disposition: verify no shared scheme depends on personal state, then remove tracked user data in a small human-reviewed cleanup commit.
- Disposition: Dead-code/repository hygiene phase; no deletion in Phase 0.
- Owner/review condition: cleanup executor verifies `xcodebuild -list` and unsigned build before/after removal.

## P0-T05 — Create read-only dead-code and repository inventory

- Date: 2026-08-25
- Durable inventory: `Refactoring/phase-00/INVENTORY.md`.
- Coverage: Swift/Python files and line counts; Xcode target/test state; shell scripts; requirements profiles; routes; resources/models/assets; configuration key classes; duplicate/comment-only files; reference searches; analyzer availability; tracked user state.
- No analyzer was installed and no candidate was deleted, moved, allowlisted, or declared safe to remove from one search alone.
- Strong initial candidates: two comment-only legacy AR files, `LocalPersonaFactory`, three mug asset sets, historical commented blocks, tracked Xcode user data, and the ignored non-project `Kida 2.xcodeproj` residue.
- Intentional dormant capability: `HybridObjectSegmenter` is not active but is retained as the planned Vision fallback until product/TDD work decides its fate.
- Verified runtime resources: SAM model package names and all face/accessory USDZ base names have source-level bundle references; physical-device/bundle validation remains required.
- Server result: routes, scripts, and four dependency profiles each have an observed handler or documented/source relationship; no server artifact is classified unused at this stage.
- Tooling limitation: Periphery, Ruff, and Vulture are unavailable; later analyzer findings must be reviewed rather than auto-deleted.
- Documentation correction: the accepted baseline has 94 tracked files, 35 Swift files, and 4 Python files.

## P0-T06 — Validate and close Phase 0

- Date: 2026-08-25
- Final sequential check: one worktree on `current-main`; no second phase/task; `STATE.md` moved from P0-T05 to P0-T06 only after P0-T05 completed.
- Final unsigned build command used the exact tracked path `kida.xcodeproj`; sandboxed attempt reproduced the outer-sandbox Core ML/linker denial, approved outside-sandbox retry exited 0 with `** BUILD SUCCEEDED **`.
- `git diff --check`: passed.
- Staging check: `git diff --cached --quiet` passed; the executor staged nothing.
- Secret filename/index gate: prohibited local filenames remain ignored and untracked.
- Working tree: only the two intentional architecture/plan corrections and new `Refactoring/` records.
- Phase summary: `Refactoring/phase-00/SUMMARY.md`.
- Technical Phase 0 exit criteria: passed.
- Formal phase status: Validation pending human review/sign-off and the recommended durable execution-record checkpoint. Phase 1 remains inactive and unexpanded.
- Recommended commit message: `chore: record phase 0 baseline verification`.
- Executor confirmation: no staging, commit, amend, tag, push, history rewrite, production change, test change, dependency installation, or candidate deletion was performed.
