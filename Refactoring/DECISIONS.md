# Refactoring decisions

Record decisions that change direction, scope, contracts, persistence, supported behavior, or execution rules. Phase evidence may record observations that do not require a decision.

## D-0001 — Accept the current human-created documentation commit as the Phase 0 baseline

- Date: 2026-08-25
- Status: Accepted from repository evidence and the user's instruction to run Phase 0 on `current-main`
- Decision: Use `ba775da78666f2a188afe15837d7bd2d67b43cb9` (`docs: add architecture and sequential TDD refactoring plan`) as the reproducible Phase 0 baseline.
- Evidence: the commit author and committer are Dzikry Aji Santoso; the commit adds only `APP_ARCHITECTURE.md` and `REFACTORING_TDD_PLAN.md`; the starting tree was clean.
- Consequence: production source at the accepted baseline matches parent `ecd14bc1d1ba487acd361cbd82a2952e648b10d9`. Earlier audit observations from uncommitted app changes require revalidation and are not treated as committed behavior.
- Authorization boundary: this records an existing user-created commit. The executor did not create, amend, stage, or rewrite it.

## D-0002 — Accept Phase 0 sign-off and authorize Phase 1 preparation

- Date: 2026-08-25
- Status: Accepted
- Decision: Treat the user's instruction to run the next phase as review/sign-off of the Phase 0 summary, after verifying the requested human checkpoint.
- Evidence: commit `9ada58a071d65ebdfe55ae71e45eaa7034e2dd49` has subject `chore: record phase 0 baseline verification`, is authored/committed by Dzikry Aji Santoso, and changes exactly the nine recommended documentation paths.
- Consequence: Phase 0 may be marked Complete. Phase 1 may be prepared only after carrying forward GAP-0-01 through GAP-0-05 and the Phase 0 inventory constraints.
- Authorization boundary: this authorizes sequential Phase 1 execution, not automatic staging or commits.

## D-0003 — Permit minimal Phase 1 substitution seams and stale-scan invalidation

- Date: 2026-08-25
- Status: Implemented pending human Phase 1 checkpoint
- Decision: Add capability-specific constructor-injected boundaries for HTTP, persistence, sticker, voice, clock, and phrase choice; retain the existing production concrete defaults. Add a scan-generation token because the required stale-result test exposes a cancellation race.
- Evidence: 21 iOS unit tests pass, including provider order/transport and duplicate, centroid, fallback, placement-reset, and stale-cancellation scan cases; unsigned build passes.
- Consequence: later phases may extract application/domain ownership behind these ports without first reopening concrete testability. Explicit cancellation can no longer allow a completed stale segmentation to reach placement.
- Simplicity boundary: no general dependency container, module split, or speculative provider hierarchy was added. The UI smoke launch can skip eager preparation through one scoped argument; ordinary launches keep eager preparation.

## D-0004 — Preserve known product gaps below refactoring priority during Phase 1

- Date: 2026-08-25
- Status: Accepted for carry-forward
- Decision: Characterize rather than fix the heuristic “a object” grammar, missing onboarding persistence, unwired hybrid segmentation fallback, remote-only sticker behavior, absent AVSpeech fallback, placeholder collection filtering, and other architecture-guide gaps during Phase 1.
- Evidence: shared fixtures preserve current server text; architecture reconciliation identified the onboarding documentation mismatch; `DEAD_CODE_AUDIT.md` distinguishes dormant fallback capability from confirmed dead code.
- Consequence: Phase 2 proceeds with pure domain extraction first. Gap corrections remain lower priority and require their own failing tests, explicit product intent where behavior is ambiguous, and documentation after change.

## D-0005 — Accept Phase 1 checkpoint and authorize Phase 2

- Date: 2026-08-28
- Status: Accepted
- Decision: Treat the user's instruction to run the next phase as Phase 1 review/sign-off after verifying human commit `38118d9d4a3c4f7fb328b67ebe8fe440a19c8623` (`test: establish client and server characterization harnesses`).
- Evidence: commit author/committer is Dzikry Aji Santoso; its 49-path scope matches the recommended Phase 1 checkpoint; branch `current-main`, clean index/tree, and one-worktree gate were verified.
- Consequence: Phase 1 is Complete. Phase 2 may execute strictly sequentially while retaining every open Phase 1 finding and lower-priority product gap.
- Authorization boundary: this authorizes Phase 2 implementation, not staging or committing by the executor.

## D-0006 — Accept Phase 2 checkpoint and authorize Phase 3

- Date: 2026-08-28
- Status: Accepted
- Decision: Treat the user's instruction to continue as Phase 2 review/sign-off after verifying human commit `c8c9dce3277da3e2706e8f834abc818b118bfc06` (`refactor: extract deterministic domain policies`).
- Evidence: the checkpoint is HEAD on `current-main`; repository index/tree are clean; exactly one worktree exists; its scope contains the recorded Phase 2 policies, contracts, tests, server parity work, architecture update, and closeout records.
- Consequence: Phase 2 is Complete. Phase 3 may execute only through the ordered P3-T01–P3-T14 adapter tasks while retaining all policy matrices and carried gaps.
- Authorization boundary: this authorizes Phase 3 implementation, not staging or committing by the executor.

## D-0007 — Propagate grounded fact-retrieval cancellation

- Date: 2026-08-28
- Status: Implemented pending human Phase 3 checkpoint
- Decision: Treat `CancellationError` from the remote object-fact retriever as terminal; do not invoke the local fallback. Continue using local facts for ordinary remote failures.
- Evidence: the P3-T07 red test proved cancellation previously entered fallback; the corrected four-test fact-search suite and complete 77-test iOS unit target pass.
- Consequence: dismissing or superseding grounded chat no longer performs avoidable local retrieval work, and cancellation semantics now match the visual-provider cascade established in P3-T05.
- Compatibility boundary: request cleaning, card-first answers, cache keys, ordinary failure fallback, response payloads, and server contracts are unchanged.

## D-0008 — Reject unresolved server secret placeholders during configuration parsing

- Date: 2026-08-28
- Status: Implemented pending human Phase 3 checkpoint
- Decision: Treat values containing `$(` as unavailable for `KIDA_VLM_SERVER_TOKEN`, `KIDA_TAVILY_API_KEY`, and `TAVILY_API_KEY`. If the Kida-prefixed Tavily value is a placeholder, continue to the legacy `TAVILY_API_KEY` fallback.
- Evidence: the P3-T10 configuration suite covers placeholder rejection and precedence; all 51 server tests pass.
- Consequence: unresolved build-style placeholders can no longer become a literal HTTP auth token or silently suppress a valid legacy Tavily key.
- Compatibility boundary: valid Kida-prefixed values still take precedence; public environment names, CLI arguments, defaults, and launcher behavior are unchanged.

## D-0009 — Gate remote fact retrieval with the complete card risk signal

- Date: 2026-08-29
- Status: Implemented pending human Phase 3 checkpoint
- Decision: Tavily retrieval must stop when shared policy classifies either the normalized object identity or the card’s suggested risk plus visible safety evidence as high risk.
- Evidence: the P3-T11 test proves no transport call occurs for an inherently hazardous knife or a high-risk candle with visible-flame evidence; all 56 server tests pass.
- Consequence: active-hazard cards no longer leave the device for optional web enrichment.
- Compatibility boundary: ordinary/contextual objects, local fallback, request/response payloads, sanitation, cache, and source-merging behavior remain unchanged.
## D-0010 — Accept Phase 3 checkpoint and authorize Phase 4

- Date: 2026-08-29
- Status: Accepted
- Decision: Treat the user’s instruction to continue as Phase 3 review/sign-off after verifying human commit e2f21a93f60d224edafd3ab238ee1b9d1f1967f5 (refactor: split external service adapters).
- Evidence: the checkpoint is HEAD on current-main; author and committer are Dzikry Aji Santoso; its scope contains the recorded Phase 3 client/server adapters, tests, summaries, and architecture update; the index and worktree are clean; exactly one worktree exists.
- Consequence: Phase 3 is Complete. Phase 4 may execute only through its ordered orchestration/MVVM tasks while retaining Phase 3 ports, contracts, known gaps, warning evidence, and physical-device exit requirement.
- Authorization boundary: this authorizes Phase 4 implementation, not staging or committing by the executor.

## D-0011 — Close Phase 4 technically while retaining human-only gates

- Date: 2026-08-29
- Status: Recorded
- Decision: Treat P4-T01 through P4-T14 as technically complete after the full automated gates, architecture reconciliation, unused-code audit, and documented physical-device blocker. Do not mark Phase 4 checkpoint-complete or authorize Phase 5 yet.
- Evidence: 75 server tests, the complete iOS scheme including UI smoke, and the unsigned generic-iOS build pass. Reference search plus successful compile/tests find no confirmed-unused Phase 4 addition. The registered iPhone is offline, so camera/AR/speech/provider behavior was not physically exercised.
- Consequence: the next action is human review, the recommended Phase 4 commit, and physical-device smoke when the device is available. Phase 5 remains locked until the checkpoint is verified and the device gate is completed or explicitly deferred by the user with the residual risk documented.
- Authorization boundary: Codex did not stage or commit and cannot claim the manual smoke result.


## D-0012 — Verify the Phase 4 checkpoint and retain the physical gate

- Date: 2026-08-29
- Status: Recorded
- Decision: Verify human checkpoint `56ca018f2917aff3536292ef73da911b453a94c3`, but do not authorize Phase 5 from the user’s continuation request until the remaining physical observations are confirmed or explicitly deferred.
- Evidence: the checkpoint is HEAD on `current-main`, authored and committed by Dzikry Aji Santoso with subject `refactor: extract scan workflow coordinators`; index and worktree were clean and exactly one worktree existed before this follow-up documentation. The signed current source built, installed, and launched on Aji’s iPhone 26.6.1 under test bundle `com.dzikryaji.kida2`; the user confirmed the blank/low-detail scan returned `object`.
- Consequence: the human commit gate is satisfied. Ordinary scan, character transitions, chat/voice, suspended-work removal, persistence/delete, and provider-unavailable outcomes remain a Phase 4 blocker unless the user reports success or accepts their residual risk.
- Authorization boundary: no Phase 5 implementation, staging, or commit is authorized by this record.


## D-0013 — Accept the Phase 4 physical gate and authorize Phase 5

- Date: 2026-08-29
- Status: Accepted
- Decision: Accept the user’s explicit report that all remaining physical checks passed and mark Phase 4 Complete. Authorize Phase 5 to begin only at P5-T01.
- Evidence: current-source signed build, install and launch succeeded on Aji’s iPhone 26.6.1; the user confirmed ordinary scan/placement, character transitions, chat/voice, suspended-work removal, persistence/delete, unavailable-provider behavior, and the blank/low-detail `object` fallback. Human checkpoint `56ca018` is verified.
- Consequence: Phase 5 may execute its expanded AR/presentation tasks strictly in order. Lower-priority known gaps remain deferred.
- Authorization boundary: this authorizes Phase 5 implementation under TDD, not staging or committing by the executor.

## D-0014 — Accept the Phase 5 checkpoint and authorize Phase 6

- Date: 2026-09-01
- Status: Accepted
- Decision: Treat the user's instruction to continue the next phase as Phase 5 review/sign-off after verifying human commit dbf5da0cdc82de67925217e6747813ccfb5ffef0 (refactor: simplify AR and presentation structure). Authorize Phase 6 to begin only at P6-T01.
- Evidence: the checkpoint is HEAD on current-main; author and committer are Dzikry Aji Santoso; its parent is the verified Phase 4 checkpoint; server, complete iOS, unsigned-build, and user-confirmed physical gates passed; index is empty and exactly one worktree exists. The remaining diff contains only expected post-checkpoint Phase 5 closure records.
- Consequence: Phase 6 may modularize the Python server strictly through its expanded ordered tasks while preserving all routes, payloads, configuration, launchers, fallbacks, optional-dependency behavior, shared fixtures, and lower-priority gaps.
- Authorization boundary: this authorizes Phase 6 implementation under TDD, not staging or committing by the executor.

## D-0015 — Close Phase 6 technically while retaining the human checkpoint gate

- Date: 2026-09-08
- Status: Recorded
- Decision: Treat P6-T01 through P6-T15 as technically complete after the package/dependency audit, compatibility proof, dead-code review, complete server/coverage/iOS/build gates, architecture update, and phase summary. Do not authorize Phase 7 until the required human-created Phase 6 commit is verified.
- Evidence: 192 server tests pass with 89% package coverage; API/application and application services have 99–100% coverage; the package graph has zero cycles or direction violations; dependency-light imports, all launchers/CLIs, the complete iOS scheme, unsigned generic-iOS build, warnings, secrets, and repository hygiene gates pass; no confirmed-unused Phase 6 artifact remains.
- Consequence: Phase 6 is awaiting checkpoint rather than active implementation. The next legal action is human review/commit followed by checkpoint verification. Phase 7 remains locked.
- Authorization boundary: Codex did not stage or commit. The recommended human commit is `refactor: modularize Python server`.

## D-0016 — Accept Phase 6 checkpoint and authorize Phase 7

- Date: 2026-09-08
- Status: Accepted
- Decision: Treat the user's instruction to continue to the next phase as Phase 6 review/sign-off after verifying human commit `9c0cde96b9ab21e1c6b29eefdef621593e3204f7` (`refactor: modularize Python server`). Authorize Phase 7 to begin only at P7-T01.
- Evidence: checkpoint is HEAD on `current-main`; author and committer are Dzikry Aji Santoso; parent is verified Phase 5 checkpoint `dbf5da0`; its 67-file scope matches the recommended Phase 6 package, compatibility, test, and documentation boundary; tree/index are clean; exactly one worktree exists.
- Consequence: Phase 6 is Complete. Phase 7 may inventory and remove only evidence-confirmed dead code/resources/configuration/scripts/dependencies through ordered, test-backed batches. Known product-gap implementation remains lower priority.
- Authorization boundary: this authorizes Phase 7 execution under TDD and the two-source deletion rule, not staging or committing by Codex.

## D-0017 — Close Phase 7 technically while retaining the human checkpoint gate

- Date: 2026-09-08
- Status: Recorded
- Decision: Treat P7-T01 through P7-T12 as technically complete after two-source cleanup, analyzer reconciliation, complete server/iOS/build/resource/repository gates, and architecture/summary updates. Do not authorize Phase 8 until the human-created Phase 7 commit is verified.
- Evidence: Ruff and 80%-confidence Vulture are empty; Periphery fell from 56 to 18 fully classified false-positive/deferred rows; 192 server tests with 87% branch coverage, 145 Swift tests, two UI tests, and unsigned Debug/Release builds pass; zero confirmed-unused item remains.
- Consequence: Phase 7 awaits human review and the recommended `refactor: remove confirmed unused code and resources` checkpoint. Phase 8 remains locked. Known gaps retain lower priority and their explicit owners.
- Authorization boundary: Codex did not stage or commit. Temporary recoverable copies of removed local/binary artifacts are not durable backups.

## D-0018 — Accept Phase 7 checkpoint and authorize Phase 8

- Date: 2026-09-08
- Status: Accepted
- Decision: Treat the user's request to finish Phase 8 as Phase 7 review/sign-off after verifying human checkpoint `8c2d57ac5f8823d81493ca2ad9ea152dd769b7dd` (`refactor: remove confirmed unused code and resources`). Authorize Phase 8 to begin only at P8-T01.
- Evidence: checkpoint is HEAD on `current-main`, authored and committed by Dzikry Aji Santoso; its scope matches Phase 7 cleanup and records; tree/index were clean; exactly one worktree exists.
- Consequence: Phase 7 is Complete. Phase 8 may migrate folders, mirror tests, reconcile documentation, add CI/secret gates, and produce the scorecard strictly through its ordered tasks. Known product gaps remain lower priority.
- Authorization boundary: this authorizes Phase 8 execution, not staging or committing by Codex.

## D-0019 — Close Phase 8 technically while retaining the human checkpoint gate

- Date: 2026-09-09
- Status: Recorded
- Decision: Treat P8-T01 through P8-T12 as technically complete after the folder/resource migration, mirrored tests, documentation reconciliation, repository tools, CI definition, full regression, ownership audit, scorecard, and Phase 8 architecture snapshot. Do not begin known-gap implementation or `FINAL-T01` until the required human Phase 8 checkpoint is verified.
- Evidence: 192 server tests with 87% branch coverage, 145 Swift tests, two UI tests, unsigned Debug/Release builds, seven repository-tool tests, correctness Ruff, tracked-secret scanning, project/workflow syntax, repository hygiene, and ownership audit pass. All six quality scores are at least 9.0; zero unclassified confirmed-unused artifact remains.
- Consequence: Phase 8 awaits review and the recommended `chore: finish folder migration, docs and CI` checkpoint. After verification and first hosted CI result, accepted product gaps may run one at a time. The Phase 8 architecture snapshot does not satisfy mandatory initiative-final reconciliation.
- Authorization boundary: Codex did not stage or commit. No known-gap implementation is authorized by this record.
## D-0020 — Approve sequential post-Phase-8 gap-closure roadmap

- Date: 2026-09-09
- Status: Approved plan-only
- Decision: Expand accepted Gaps A–J into pending Phases 9–17. Order local safety/segmentation first, establish the Cloudflare security boundary before provider migrations, then migrate Qwen, voice and stickers, close collection/product/platform/accessibility gaps, and finish with production fallback/privacy proof plus evidence-backed legacy-server disposition.
- Evidence: the maintainer explicitly requested new phases after approving the updated Cloudflare/on-device gap direction. `REFACTORING_TDD_PLAN.md` maps each gap to a numbered phase, and `Refactoring/phase-09/TASKS.md` through `phase-17/TASKS.md` define sequential Red-Green-Refactor work, observable gates, stop conditions, rollback and human checkpoints.
- Consequence: Phase 8 remains technically complete and awaiting its human checkpoint. None of Phases 9–17 is active or authorized. Phase 9 may start only after the Phase 8 checkpoint and first hosted CI result are verified and `STATE.md` is explicitly advanced to P9-T01. `FINAL-T01` remains the mandatory last task after verified Phase 17 closure.
- Compatibility boundary: this decision changes planning documentation only. It does not alter production code, current runtime behavior, public contracts, provider configuration, deployment, Git staging or commits.

## D-0021 — Accept Phase 8 checkpoint; retain hosted-CI prerequisite for Phase 9

- Date: 2026-09-09
- Status: Accepted checkpoint; Phase 9 remains locked
- Decision: Accept human checkpoint `f3ae3ab6c8387833bf9e17a62ed21d38103973a9` (`chore: finish folder migration, docs and CI`) as Phase 8 closure. Do not activate P9-T01 until the first hosted Quality workflow result for this checkpoint is recorded.
- Evidence: checkpoint is HEAD on `current-main`, authored and committed by Dzikry Aji Santoso; tree and index are clean; exactly one worktree exists; commit scope matches Phase 8. Read-only GitHub lookup returned no workflow run, and `git ls-remote --heads origin current-main` returned no branch, proving `current-main` has not been pushed.
- Consequence: Phase 8 is Complete. Maintainer must push `current-main`; its push-triggered Quality workflow must finish and be recorded before `STATE.md` advances to Phase 9/P9-T01.
- Authorization boundary: Codex did not push, stage or commit. This record does not waive the CI prerequisite or authorize parallel gap work.

## D-0022 — Verify renamed branch and hosted CI; authorize Phase 9

- Date: 2026-09-09
- Status: Accepted
- Decision: Recognize `refactor` as the renamed authoritative branch and activate Phase 9 only at P9-T01.
- Evidence: local `refactor` tracks `origin/refactor` at human checkpoint `f3ae3ab`; one worktree exists; index is empty; only explained post-checkpoint Phase 8 acceptance records are modified. Hosted Quality run `34298268174` passed both `server-and-repository` and `ios` jobs, including repository tools, secret scan, Ruff, server coverage, complete iOS scheme, and unsigned Debug/Release builds.
- Consequence: Phase 8 is fully complete. Phase 9 may close Gap A and Gap J through P9-T01–P9-T07 strictly in order. Phases 10–17 remain locked.
- Follow-up: hosted runner reports Node.js 20 action-runtime deprecation for `actions/checkout@v4` and `actions/setup-python@v5`; record as CI maintenance debt outside Gap A/J scope.
- Authorization boundary: this authorizes Phase 9 TDD implementation, not staging, committing, pushing, or parallel gap work by Codex.

## D-0023 — Close Phase 9 technically; retain human checkpoint gate

- Date: 2026-09-09
- Status: Recorded
- Decision: Treat P9-T01 through P9-T07 as technically complete and Gaps A/J as technically closed. Do not authorize Phase 10 until the human-created Phase 9 checkpoint is verified.
- Evidence: 197 server tests pass with 87% branch coverage; Ruff, seven repository-tool tests, tracked-secret scan, 151 Swift tests, two UI journeys, final unsigned Debug/Release builds, normal/forced-Vision physical checks, cancellation, restored normal scan, architecture reconciliation, and unused-code audits pass. Periphery no longer reports the formerly dormant Gap A segmenters.
- Consequence: Phase 9 awaits maintainer review and checkpoint. Recommended commit: `fix: close safety and segmentation fallback gaps`. Phase 10 remains locked.
- Authorization boundary: Codex did not stage, commit, or push. No Phase 10 implementation is authorized by this record.

## D-0024 — Accept Phase 9 checkpoint and authorize Phase 10

- Date: 2026-09-09
- Status: Accepted
- Decision: Accept human checkpoint `1f67cb244083e6a473ec8ee5a4872e13dd45fe07` (`fix: close safety and segmentation fallback gaps`) and activate Phase 10 only at P10-T01.
- Evidence: checkpoint is `HEAD` and `origin/refactor`, authored and committed by Dzikry Aji Santoso; its 26-file scope matches Phase 9 implementation, tests, evidence, architecture reconciliation, and prior checkpoint records. Worktree and index are clean; exactly one worktree exists.
- Consequence: Phase 9 is Complete. Phase 10 may establish a provider-disabled Cloudflare gateway/security boundary strictly through P10-T01–P10-T09. Phase 11 remains locked.
- Authorization boundary: this authorizes Phase 10 TDD implementation, not staging, committing, pushing, live deployment, paid-service selection, or provider enablement by Codex.

## D-0025 — Select a provider-disabled Cloudflare Worker toolchain

- Date: 2026-09-09
- Status: Accepted for Phase 10
- Decision: Build the gateway in an isolated `Cloudflare/` TypeScript ES-module project using npm lockfile, Wrangler configuration, Web-standard APIs and `@cloudflare/vitest-plugin`. Begin with no runtime dependencies, provider bindings, real secrets, remote content storage or live deployment. Use Node 22 LTS in CI, compatibility date `2026-09-09`, an explicit CPU ceiling and disabled remote observability.
- Evidence: current official Cloudflare pricing, limits, data-usage, configuration, testing, logging, Images, rate-limiting, Durable Objects and billing documentation plus Apple App Attest validation guidance are recorded in `Refactoring/phase-10/EVIDENCE.md`. The design can be built and tested locally without paid services or child content.
- Consequence: P10-T02 may bootstrap only the deterministic local harness. App Attest replay state and exact daily quota state remain bounded decisions for P10-T05/P10-T06. Qwen/license/pricing/data-path selection remains Phase 11 work.
- Authorization boundary: no paid plan, provider enablement, production secret, content retention, live deployment, staging, commit or push is authorized.

## D-0026 — Close Phase 10 technically and retain production/checkpoint gates

- Date: 2026-09-09
- Status: Recorded
- Decision: Treat P10-T01 through P10-T09 as technically complete after the binding-free gateway, contract, validation, identity, usage, observability, environment, rollback, dependency, unused-code and full regression gates. Do not authorize Phase 11 until a human Phase 10 commit is pushed and its hosted Quality run is verified.
- Evidence: 28 Worker tests, strict/no-unused TypeScript, zero npm audit vulnerabilities, three binding-free dry bundles, 197 server tests at 87% branch-aware coverage, Ruff, 11 repository tests, secret scan, 151 Swift tests, two UI journeys and unsigned Debug/Release builds pass. `Refactoring/phase-10/EVIDENCE.md` and `SUMMARY.md` record exact outcomes and limitations.
- Consequence: Gap G's gateway foundation and Gap H's fail-closed security foundation are technically established. No provider, live App Attest verifier, durable replay/quota state, deployment or iOS integration is claimed; those remain later-phase work. Recommended human commit: `feat: establish secure Cloudflare gateway boundary`.
- Authorization boundary: Codex did not stage, commit, push, deploy, provision, enable a paid service/provider, or use real credentials/content. Phase 11 remains locked.
