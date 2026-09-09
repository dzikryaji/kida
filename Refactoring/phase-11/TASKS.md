# Phase 11 Tasks — Cloud-first Qwen and on-device understanding fallback

## Phase status

- Status: Pending; planning only.
- Closes: object-understanding portion of Gap G.
- Goal: make Cloudflare-hosted Qwen primary while retaining automatic on-device understanding under offline, quota and provider failures.
- Prerequisites: verified Phase 10 checkpoint, provider-disabled gateway security gates, explicit `STATE.md` authorization.

## Phase checklist

- Quality dimensions affected: product architecture, SOLID, readability and prototype practicality.
- [ ] Verify prior human checkpoint, sequential lock, branch, worktree and accepted Git baseline.
- [ ] Record focused and full pre-change behavior evidence.
- [ ] Execute every task strictly in listed order using Red-Green-Refactor where behavior changes.
- [ ] Record exact focused, regression, build, static, secret and physical-device commands/results applicable to this phase.
- [ ] Update nearby documentation, `EVIDENCE.md`, `SUMMARY.md`, gap status, plan-versus-reality review, risks and rollback notes.
- [ ] Reach zero unexplained new analyzer or unused-artifact finding.
- [ ] Recommend stated human commit; do not stage or commit.
- [ ] Verify human checkpoint before authorizing next phase.

## Scope

- Representative non-private image/card fixtures; Cloudflare Qwen adapter/route; iOS gateway client; on-device fallback selection/runtime; provider cascade and release composition.
- Existing Mac Qwen/MLX and Gemini remain migration/development references until Phase 17 disposition.
- Explicitly out of scope: voice, stickers, collection, accessibility and deleting legacy providers.

## Ordered tasks

### P11-T01 — Freeze behavior and build quality corpus

- Status: Pending.
- Objective: preserve current object-card semantics, risk policy and persona inputs.
- Red: add fixture/score tooling that identifies missing required fields, invalid cards and target-object errors.
- Green: create non-private representative corpus and deterministic evaluators; do not embed live outputs as unquestioned truth.
- Acceptance: corpus covers common, contextual, dangerous, cluttered, low-light and segmented/full-context inputs.

### P11-T02 — Select and pin eligible Qwen model

- Status: Pending.
- Objective: choose concrete Cloudflare-hosted Qwen vision model using official availability, license, cost, latency, JSON reliability and quality evidence.
- Red: candidate benchmark rejects model below approved thresholds.
- Green: record selected model ID/configuration and fallback-eligible errors.
- Acceptance: maintainer approves any material accuracy/cost tradeoff; selection is configurable at deployment, not client-controlled.

### P11-T03 — Implement gateway Qwen route

- Status: Pending.
- Red: route contract tests fail for valid image, segmented crop/context, timeout, quota, malformed model output and unsafe card.
- Green: call allowlisted Qwen model, sanitize/validate output and return stable contract.
- Refactor: provider adapter owns Cloudflare details; application service owns orchestration/policy.
- Acceptance: no raw image/model body enters logs; cancellation/timeouts are bounded.

### P11-T04 — Add iOS Cloudflare visual client

- Status: Pending.
- Red: client tests fail for request construction, auth proof, card decoding, stable errors, cancellation and stale scan.
- Green: implement adapter behind `VisualUnderstandingProviding`.
- Refactor: reuse image normalization/contract decoding; no networking in views.
- Acceptance: focused infrastructure and composition tests pass.

### P11-T05 — Select and package on-device fallback

- Status: Pending.
- Objective: choose FastVLM-class Core ML artifact or approved Apple/Vision alternative.
- Red: automated gates reject missing license/provenance, unsupported deployment target, excessive size, invalid output or unacceptable latency.
- Green: add smallest accepted artifact/runtime behind existing port.
- Refactor: lazy loading, bounded memory and deterministic validation.
- Acceptance: installed app is below 500 MB per supported device slice; representative quality and minimum-device latency are recorded.

### P11-T06 — Compose cloud-first fallback cascade

- Status: Pending.
- Red: cascade tests cover cloud success, offline, timeout, quota, malformed output, cancellation, local failure and generic safe fallback.
- Green: production composition selects Cloudflare first and on-device provider second.
- Refactor: one orchestration owner; exact-once fallback and stale-result suppression.
- Acceptance: scan remains usable under every provider failure and no developer Mac is contacted.

### P11-T07 — Restrict legacy providers to migration/development

- Status: Pending.
- Red: release-composition and artifact scans fail while Mac/Gemini routes or secrets remain selectable.
- Green: build/configuration boundary excludes direct Mac/Gemini from release; preserve explicit development mode and fixtures.
- Refactor: remove duplication only with two-source evidence; defer final deletion to Phase 17.
- Acceptance: release has no provider secret and no Mac dependency.

### P11-T08 — Size, performance and physical-device proof

- Status: Pending.
- Acceptance: online Qwen, airplane-mode fallback, quota/error simulation, cancellation, memory pressure, cold/warm latency and installed-size measurements pass on supported minimum/reference devices.
- Stop: below-threshold quality, over-500MB package, thermal/memory instability, incompatible license or unavailable model.

### P11-T09 — Regression and checkpoint request

- Status: Pending.
- Acceptance: gateway, shared contract, server, iOS, build, secret, static and device gates pass; parity report names limitations.
- Artifacts: `EVIDENCE.md`, `SUMMARY.md`, model card/provenance record, rollback instructions and decision updates.
- Recommended human commit: `feat: add cloud Qwen with on-device fallback`.

## Rollback

Disable Cloudflare Qwen release route and revert production composition as one reviewed checkpoint. Keep previous migration provider available only through documented development/recovery procedure; never restore exposed production secrets.
