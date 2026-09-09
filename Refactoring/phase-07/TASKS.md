# Phase 7 Tasks — Remove dead code, unused resources, and obsolete dependencies

## Phase status

- Status: Complete
- Goal: leave zero confirmed-unused production declarations, files, resources, configuration, schema fields, routes, scripts, dependencies, tests, or repository artifacts while protecting dynamic, persisted, optional, documented, and public compatibility behavior.
- Active task: None. Human checkpoint `8c2d57a` verified.
- Previous-phase gate: Phase 6 checkpoint `9c0cde9`, 192 server tests, 89% package coverage, complete iOS scheme, unsigned build, architecture update, and package audit verified.
- Execution: tasks run in listed order. No phase, task, agent, worktree, or repository implementation stream may run in parallel.

## Phase checklist

### Prerequisites and lock

- [x] Verify Phase 6 checkpoint provenance/scope, clean tree/index, one worktree, and no competing execution record.
- [x] Re-run complete server/coverage, iOS scheme, Debug/Release unsigned builds, launcher/import, warning, secret, and repository baselines.
- [x] Pin or record exact analyzer versions and commands; analyzers report only and never rewrite/delete automatically.
- [x] Create `DEAD_CODE_AUDIT.md` and map every carried/new finding to one ordered task.

### Scope

- In scope: Swift/Python declarations and imports; source/test files; assets, USDZ, Core ML, fixtures; Xcode user/build metadata; plist/xcconfig/environment/schema fields; server routes/compatibility facades; shell launchers; requirements profiles; comments containing obsolete implementation; generated/cache/temp artifacts; dependency warnings.
- Product-gap code is classified but not implemented. `HybridObjectSegmenter`, `UIRequiresFullScreen`, onboarding/tab behavior, on-device sticker fallback, TTS fallback, and short-question policy require later product decisions or gap tasks unless dead-code proof and user-approved scope say otherwise.
- Public/dynamic hazards: SwiftData and Codable compatibility, SwiftUI previews, Objective-C selectors/delegates, notification names, bundle/string resource loads, Core ML/USDZ names, filesystem-synchronized target membership, Python dynamic imports, CLIs, launch scripts, optional profiles, documented import paths.
- Explicitly out of scope: architecture redesign, behavior changes, warning fixes unrelated to confirmed dead code, feature-gap implementation, dependency upgrades, deployment hardening, and broad folder migration.

### Rules and stop conditions

- Never delete from search absence alone. Each removal needs at least two practical evidence forms and one executable post-removal gate.
- Classify every finding as Remove, Retain, Deprecate/migrate, Deferred contract/product decision, False positive, or Unresolved.
- Add characterization before deleting unique or uncertain behavior. Use Red/characterization, smallest deletion, then refactor/gates.
- Delete in small capability batches. Stop if removal changes public behavior, persisted data, JSON, API, asset appearance, device-only behavior, launcher support, optional profile, or documented product intent.
- Stop and ask on ambiguous product ownership or compatibility removal. Never treat analyzer confidence as authorization.
- Never stage or commit. Recommend exact human commit after each coherent verified batch and at least one phase checkpoint.

### Validation commands

- Server: `/private/tmp/KidaPhase7Venv/bin/python -m pytest Server/tests -q` and `--cov=Server/kida_server --cov-branch --cov-report=term-missing`.
- Python static: pinned Ruff unused/redefinition rules and pinned Vulture report; exact versions recorded in evidence.
- Swift static: pinned Periphery report against `Kida`; compiler warnings from Debug and Release builds; exact version recorded.
- iOS: complete `Kida` scheme on iPhone 17 Pro simulator with parallel testing disabled.
- Builds: unsigned generic-iOS Debug and Release into separate `/private/tmp/KidaPhase7*DerivedData` paths.
- Resources: source-string inventory, asset/model/project membership, and built-product comparison before/after resource changes.
- Server compatibility: dependency-light blocked imports, all three CLIs/help paths, four script syntax checks, four HTTP routes, and optional-profile import/install smoke where feasible.
- Repository: `git diff --check`; empty index; one worktree; no bytecode, coverage, patch, reject, backup, secret, tracked Xcode-user, or temporary artifact.

## Sequential task checklist

### P7-T01 — Verify checkpoint, expand plan, baseline, and toolchain

- Status: Complete
- Objective: establish reproducible Phase 7 baseline, analyzer availability/version policy, carried-finding map, and deletion safety rules before any removal.
- [x] Verify Phase 6 human checkpoint identity, parent, author/committer, subject, 67-file scope, clean tree/index, branch, and one-worktree lock.
- [x] Run complete server coverage, complete iOS scheme, Debug/Release unsigned builds, syntax/import/launcher, warning, secret, and repository baselines.
- [x] Inventory tracked/untracked/ignored source, tests, resources, configuration, scripts, profiles, user metadata, generated artifacts, public entry points, dynamic lookups, and file/line hotspots.
- [x] Detect available Ruff, Vulture, Periphery, dependency, and coverage tools; pin exact Phase 7 versions or document installation blocker without weakening proof.
- [x] Reconcile Phase 0/1 candidates, Phase 2–6 summaries, current code, warnings, and known gaps into `DEAD_CODE_AUDIT.md`.
- Acceptance: green baseline, no unexplained repository state, complete candidate/task routing, analyzer policy recorded, no production deletion.
- Stop: baseline regression, unclean/unexplained state, competing work, missing evidence needed to scope a candidate, or tool installation requiring an unapproved repository dependency change.
- Artifacts: Phase 6 sign-off records, this checklist, `EVIDENCE.md`, and `DEAD_CODE_AUDIT.md` only.

### P7-T02 — Produce analyzer and manual candidate reports

- Status: Complete
- Objective: collect non-mutating Swift/Python analyzer, coverage, compiler, reference, commented-code, duplicate, and dependency candidates.
- Red/characterization: reports must expose candidates without auto-removal; record tool exclusions and false-positive risks.
- Green: add every finding to audit table with stable ID, source, location, preliminary references, dynamic/contract risk, and ordered owner.
- Refactor: deduplicate overlapping findings; never merge candidates with different runtime risks.
- Acceptance: every report row is routed; no code/resource deletion.

### P7-T03 — Audit and clean Swift declarations

- Status: Complete
- Objective: remove only confirmed-unused Swift types, protocols, extensions, enum cases, methods, properties, parameters, imports, test seams, and historical implementation comments.
- Tests first: add characterization for unique behavior or persisted/contract-shaped members before any removal.
- Green: delete smallest symbol batches with two-source proof.
- Refactor: narrow visibility only when tests/build prove no public/dynamic requirement.
- Acceptance: all Swift declaration findings classified; focused and complete iOS gates pass after each batch.
- Commit recommendation if multiple independent batches exist: `refactor: remove unused Swift declarations`.

### P7-T04 — Audit Swift files, duplicates, target membership, and Xcode metadata

- Status: Complete
- Objective: prove every Swift file and implementation path has one production/test responsibility; remove orphaned/duplicate files and portable-project user metadata.
- Preserve: filesystem-synchronized membership, shared schemes, Debug-only test composition, active compatibility facades, and unique behavior.
- Acceptance: no confirmed orphan/duplicate/comment-only production file or tracked personal Xcode state remains; complete scheme and both builds pass.
- Commit recommendation: `chore: remove obsolete Swift files and Xcode user state`.

### P7-T05 — Audit assets, USDZ, Core ML, and fixtures

- Status: Complete
- Objective: classify every resource through source lookup, build inclusion, test/preview use, naming contracts, and device risk.
- Tests first: protect dynamic asset/model names and unique visible behavior before deletion.
- Green: remove only resources with two-source proof; preserve unresolved/device-only resources.
- Acceptance: built-product resource comparison, tests/builds, and required physical checks pass for changed AR/model/visual resources.
- Commit recommendation: `chore: remove unused app resources`.

### P7-T06 — Audit configuration, build settings, persistence, and schemas

- Status: Complete
- Objective: classify plist/xcconfig/environment/build values, feature flags, Codable fields, SwiftData properties, server request/response fields, routes, and fixtures.
- Stop: any removal affecting migration, stored data, public API, auth, endpoint, fallback, privacy permission, or product behavior needs explicit approval.
- Acceptance: code/template/docs parity; contract and persistence round trips pass; only approved obsolete internal fields/config are removed.
- Commit recommendation: `chore: remove obsolete configuration and internal schema fields`.

### P7-T07 — Audit Python declarations, modules, imports, and compatibility facades

- Status: Complete
- Objective: resolve all Ruff/Vulture/coverage/manual Python findings without breaking public imports, monkeypatch seams, dynamic optional backends, or CLI behavior.
- Tests first: identity/CLI/route/optional-import contracts precede compatibility removal.
- Green: remove confirmed unused imports/locals/functions/constants/modules in small capability batches.
- Acceptance: zero unexplained Python finding; 192-case baseline or higher, branch coverage, blocked-import, route, CLI, and package-direction gates pass.
- Commit recommendation: `refactor: remove unused Python server code`.

### P7-T08 — Audit server scripts, requirements, and optional profiles

- Status: Complete
- Objective: prove each launcher/download script and each dependency entry belongs to a documented execution profile.
- Tests first: syntax, command construction, import mapping, and clean disposable-environment smoke before removal.
- Stop: network/model downloads or deleting a supported launcher/profile requires explicit compatibility evidence and approval.
- Acceptance: base/dev/MLX/SmolVLM/sticker CPU/GPU profiles have exact ownership; clean-environment applicable gates pass; no obsolete entry remains.
- Commit recommendation: `chore: prune obsolete server dependencies and scripts`.

### P7-T09 — Audit tests, doubles, fixtures, comments, and generated artifacts

- Status: Complete
- Objective: retain tests that protect behavior, remove orphaned helpers/fixtures/snapshots and obsolete implementation comments, and guarantee generated output stays outside Git.
- Preserve: regression tests for strange current behavior until an approved gap task changes it.
- Acceptance: every test/double/fixture is discovered and referenced or removed with proof; no commented-out implementation or generated artifact remains.
- Commit recommendation: `test: remove obsolete test artifacts`.

### P7-T10 — Re-run analyzers and resolve every audit row

- Status: Complete
- Objective: rerun all pinned tools/reference inventories after cleanup and close every row as removed, retained, deferred, false positive, or unresolved blocker.
- Acceptance: zero confirmed-unused item; every retained dynamic exception has smallest allowlist, reason, owner, and revalidation trigger; unresolved items block closeout.

### P7-T11 — Physical-device checklist for resource/runtime-sensitive changes

- Status: Complete
- Objective: validate only device-dependent capabilities touched by Phase 7, such as AR assets/models, camera segmentation, speech/audio, local network, or persistence migration.
- Acceptance: user reports required changed-path checks passed, or task records that no Phase 7 change needs a new physical gate.
- Stop: unavailable device blocks only when a changed candidate cannot be proven safely through other evidence.

### P7-T12 — Final validation, architecture snapshot, summary, and checkpoint request

- Status: Technical work complete; awaiting human checkpoint
- Objective: prove zero confirmed unused artifacts, compare plan with reality, update interim architecture, and close technical Phase 7.
- [x] Run complete analyzer, server/branch-coverage, contract, iOS, Debug/Release build, resource, launcher/profile, import, repository, warning, and secret gates.
- [x] Re-read all earlier findings and verify every candidate decision/evidence.
- [x] Update `APP_ARCHITECTURE.md` as interim post-cleanup truth; preserve mandatory initiative-final reconciliation.
- [x] Write `SUMMARY.md` with score movement, deviations, gaps, rollback, Phase 8 recommendations, and exact commit scope/message.
- Acceptance: all technical exit criteria pass; wait for human checkpoint.
- Final recommended commit: `refactor: remove confirmed unused code and resources`.

## Phase exit checklist

- [x] P7-T01 through P7-T12 completed strictly in order.
- [x] Every analyzer/linter/manual finding has a recorded decision and evidence.
- [x] Zero confirmed-unused production declaration, file, resource, configuration, endpoint, script, dependency, test artifact, or generated artifact remains.
- [x] Retained dynamic/public/persisted exceptions have narrow allowlist entries, owners, and revalidation triggers.
- [x] No commented-out implementation block or undocumented duplicate production implementation remains.
- [x] Clean-environment server profiles and all applicable launchers pass where feasible; optional large ML installs are ownership-verified and documented.
- [x] Complete server/contracts/iOS, Debug/Release builds, resource and applicable physical-device decision pass.
- [x] Interim architecture, phase summary, gap review, rollback, and Phase 8 recommendations are complete.
- [x] At least one human-created Phase 7 commit is verified: `8c2d57a`.

## Commit policy

Codex never stages or commits. Phase-level suggested human message: `refactor: remove confirmed unused code and resources`.
