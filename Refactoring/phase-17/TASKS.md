# Phase 17 Tasks — Production fallback, privacy and legacy-server closure

## Phase status

- Status: Pending; planning only.
- Completes: remaining Gap G and Gap H acceptance plus cross-gap release proof.
- Goal: prove production works without a Mac, fails safely when cloud services are unavailable, controls cost/privacy, and has an evidence-backed legacy disposition.
- Prerequisites: verified Phase 16 checkpoint and explicit `STATE.md` authorization.
- FINAL-T01 remains locked until this phase has a verified human checkpoint.

## Phase checklist

- Quality dimensions affected: all six scored dimensions plus security, privacy, operability and release practicality.
- [ ] Verify prior human checkpoint, sequential lock, branch, worktree and accepted Git baseline.
- [ ] Record focused and full pre-change behavior evidence.
- [ ] Execute every task strictly in listed order using Red-Green-Refactor where behavior changes.
- [ ] Record exact focused, regression, build, static, secret and physical-device commands/results applicable to this phase.
- [ ] Update nearby documentation, `EVIDENCE.md`, `SUMMARY.md`, gap status, plan-versus-reality review, risks and rollback notes.
- [ ] Reach zero unexplained new analyzer or unused-artifact finding.
- [ ] Recommend stated human commit; do not stage or commit.
- [ ] Verify human checkpoint before authorizing next phase.

## Scope

- Cloudflare gateway/providers, iOS release composition, on-device fallbacks, provider secrets/logging, quotas/spend, latency/size, offline journeys, Mac/MLX/BiRefNet/Gemini/Tavily/direct-ElevenLabs disposition, full regression and gap register.
- Explicitly out of scope: unrelated features and destructive legacy deletion without two-source evidence and rollback approval.

## Ordered tasks

### P17-T01 — Refresh release facts and baseline

- Status: Pending.
- Objective: verify current provider models, licenses, commercial terms, quotas, privacy, retention, platform limits and app-store requirements from authoritative sources.
- Acceptance: approved release matrix names each service, purpose, data sent, fallback, quota behavior and cost ceiling.
- Stop: paid requirement or policy conflict needs maintainer decision.

### P17-T02 — Abuse and authentication verification

- Status: Pending.
- Red: tests cover missing/invalid/replayed identity, tampered payload, arbitrary upstream/model/voice, burst, oversized body and exhausted allowance.
- Green: smallest hardening corrections.
- Refactor: shared gateway policy without provider leakage.
- Acceptance: attacks fail before provider cost and return bounded errors.

### P17-T03 — Privacy and retention verification

- Status: Pending.
- Red: end-to-end log/trace captures search for child text, images, audio, model bodies, tokens and identifiers beyond approved pseudonymous fields.
- Green: remove/redact and enforce retention.
- Acceptance: data-flow inventory and privacy documentation match runtime; no real child data used in tests.

### P17-T04 — Quota, spend and degraded-provider journeys

- Status: Pending.
- Red: simulate each provider's timeout, 4xx/5xx, invalid response and quota exhaustion.
- Green: exact fallback, retry and circuit/spend behavior.
- Acceptance: no unapproved charge path; visible progress ends; scan/chat/voice/sticker remain usable at documented fallback level.

### P17-T05 — Full offline journey

- Status: Pending.
- Acceptance: with network disabled, user can launch, complete onboarding, scan/select/place, receive local object understanding/facts, chat through supported on-device path, hear Apple TTS, save SAM/Vision sticker or raw image, browse/search collection and delete safely.

### P17-T06 — Performance, memory and installed-size gate

- Status: Pending.
- Acceptance: cold/warm cloud and local latency, peak memory, thermal behavior, cancellation responsiveness and installed size are measured on supported device matrix; every device slice stays below 500 MB.

### P17-T07 — Enforce release composition

- Status: Pending.
- Red: release artifact/configuration tests detect Mac URLs, direct provider secrets, development feature flags, unapproved Tavily/Gemini/direct ElevenLabs routes and debug logging.
- Green: exclude or fail closed.
- Acceptance: public build depends only on approved Cloudflare endpoints and on-device fallbacks.

### P17-T08 — Classify legacy server and providers

- Status: Pending.
- Objective: classify Mac server, MLX/Qwen, BiRefNet, Gemini, Tavily and direct ElevenLabs artifacts as retain-development, remove or defer.
- Evidence: at least two practical forms per removal candidate, including reference/config/route search plus build/test/runtime or parity evidence.
- Green: remove only approved confirmed-unused artifacts in small recoverable batches; otherwise document exact development purpose and switch.
- Acceptance: Mac server is development-only, frozen except critical compatibility/security/test support, and not needed by release.
- Stop: unique production behavior or missing rollback proof.

### P17-T09 — Complete regression and device matrix

- Status: Pending.
- Acceptance: gateway tests/checks, server coverage/lint, shared contracts, repository tools/secrets, complete iOS/UI suite, Debug/Release builds, analyzer/resource audit and physical online/offline/degraded-provider journeys pass.

### P17-T10 — Close gap register and checkpoint request

- Status: Pending.
- Objective: mark each Gap A–J closed or explicitly deferred with owner/reason; do not hide accepted limitations.
- Artifacts: `EVIDENCE.md`, `SUMMARY.md`, final release matrix, legacy disposition, recovery runbook and decision updates.
- Acceptance: no gap lacks evidence/status; next legal work is human checkpoint verification, then FINAL-T01 only.
- Recommended human commit: `chore: complete production gap closure and legacy disposition`.

## Rollback

Provider/config changes roll back through reviewed deployment and app checkpoints. Legacy deletion requires recoverable history and documented restoration. Never restore production secrets to app bundle or make Mac server a public dependency.
