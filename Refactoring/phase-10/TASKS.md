# Phase 10 Tasks — Cloudflare gateway foundation and security boundary

## Phase status

- Status: Technically complete; awaiting human checkpoint and hosted CI.
- Establishes: Gap G gateway foundation and Gap H security controls.
- Goal: create a tested, provider-disabled Cloudflare boundary before moving Qwen, ElevenLabs or sticker processing.
- Prerequisites: verified Phase 9 checkpoint and explicit `STATE.md` authorization for P10-T01.

## Phase checklist

- Quality dimensions affected: product architecture, SOLID, security, readability and prototype practicality.
- [x] Verify prior human checkpoint, sequential lock, branch, worktree and accepted Git baseline.
- [x] Record focused and full pre-change behavior evidence.
- [x] Execute every task strictly in listed order using Red-Green-Refactor where behavior changes.
- [x] Record exact focused, regression, build, static, secret and physical-device commands/results applicable to this phase.
- [x] Update nearby documentation, `EVIDENCE.md`, `SUMMARY.md`, gap status, plan-versus-reality review, risks and rollback notes.
- [x] Reach zero unexplained new analyzer or unused-artifact finding.
- [x] Recommend stated human commit; do not stage or commit.
- [ ] Verify human checkpoint before authorizing next phase.

## Scope

- New isolated `Cloudflare/` project or another recorded root selected at P10-T01.
- Shared Kida contracts, request validation, stable errors, app/device identity seam, quotas, allowlists, privacy-safe observability, deployment and rollback.
- Explicitly out of scope: enabling live Qwen, ElevenLabs or Cloudflare Images; changing iOS user behavior; deleting Mac/Gemini/BiRefNet paths.

## Ordered tasks

### P10-T01 — Refresh platform facts and choose bounded toolchain

- Status: Complete.
- Objective: verify current Cloudflare runtime, model, Images, authentication, privacy, pricing/free-tier and spend-control facts from official sources.
- Red: none; decision gate.
- Green: record runtime, language, package manager, test command, deployment environments and secrets mechanism.
- Acceptance: no provider assumption remains unstated; unsupported free/privacy requirement blocks affected task and returns to maintainer.
- Result: selected an isolated provider-disabled TypeScript Worker with npm lockfile, Workers-runtime Vitest, Web APIs, no initial runtime dependency, no real secrets, no content storage and dry-run-only deployment validation. Paid/live/provider decisions remain prohibited.

### P10-T02 — Bootstrap deterministic gateway harness

- Status: Complete.
- Objective: add smallest Worker project and local test runner.
- Red: repository/CI check fails because gateway test command and lockfile are absent.
- Green: add project manifest, pinned dependencies, local Worker harness and one health test.
- Refactor: keep generated/vendor output ignored and dependency count minimal.
- Acceptance: clean install and gateway tests work without credentials or internet inference.
- Result: `Cloudflare/` now has a locked npm toolchain, strict TypeScript Worker, Workers-runtime health test, explicit provider-disabled response, ignored local/generated state and hosted CI checks. Clean install, test, type-check, dry bundle, audit, repository tools and tracked-secret scan pass.

### P10-T03 — Version existing Kida contracts

- Status: Complete.
- Objective: make Cloudflare consume and produce same object-card and stable error contracts as iOS/Python.
- Red: cross-runtime fixtures fail in gateway.
- Green: implement schema validation/serialization only.
- Refactor: one authoritative fixture set; no copied divergent payload examples.
- Acceptance: valid, missing, oversized, unknown-field and malformed cases have deterministic results.
- Result: added one authoritative version manifest and a dependency-free TypeScript contract boundary that consumes the existing shared fixtures. Seven gateway cases and nine Python fixture cases pass; legacy payload fields remain unchanged.

### P10-T04 — Add validation and stable error mapping

- Status: Complete.
- Objective: reject bad method, path, media type, body size and schema before provider dispatch.
- Red: boundary tests prove each invalid request reaches current placeholder dispatch.
- Green: implement narrow router/validator and versioned errors.
- Refactor: keep transport concerns outside provider adapters.
- Acceptance: no rejected payload invokes provider or logs body content.
- Result: one dependency-injected gateway rejects path, method, media type, declared/actual body size, malformed JSON and schema errors before dispatch. Stable errors retain the legacy string `error` while adding code, retryability and contract version.

### P10-T05 — Add app/device identity seam

- Status: Complete.
- Objective: support App Attest/DeviceCheck or separately approved equivalent without treating an app-bundled shared secret as durable authentication.
- Red: missing, invalid, replayed and stale identity tests fail.
- Green: add injectable verifier with deterministic fake; production verifier may remain disabled until credentials/environment exist.
- Refactor: isolate Apple verification transport and replay state.
- Acceptance: authentication policy and recovery behavior are documented; local tests need no Apple service.
- Result: required App-Attest-shaped evidence is request-hash-bound and verified through one injected port. Five tests prove missing, invalid, replayed, stale and valid behavior; default composition fails closed with no Apple service or shared secret.

### P10-T06 — Enforce allowlists, quotas and spend guards

- Status: Complete.
- Objective: prevent arbitrary upstream use and accidental cost.
- Red: tests attempt arbitrary URL/model/voice, oversized payload, burst and exhausted budget.
- Green: fixed routes/allowlists, per-identity limits, daily budget state and fail-closed dispatch.
- Refactor: centralize policy without coupling provider clients.
- Acceptance: exhausted allowance returns fallback-eligible stable error and cannot create further provider calls.
- Result: fixed operation boundary forbids client provider selection and inserts burst/device-daily/global-daily guard before dispatch. Five tests cover model/voice/URL rejection, burst/device allowance and fail-closed global budget; deployed composition remains disabled until atomic state exists.

### P10-T07 — Add privacy-safe observability

- Status: Complete.
- Objective: diagnose operations without storing child text, images, audio, credentials or model bodies.
- Red: log-capture tests expose forbidden fields.
- Green: allowlisted event schema with redaction and bounded retention configuration.
- Refactor: one logging boundary.
- Acceptance: privacy tests inspect success/error paths and thrown provider-shaped values.
- Result: one typed logger accepts only event, fixed operation, stable outcome and status. Success/provider-failure tests prove request, identity and thrown provider values are absent; logger failure cannot affect behavior and remote logs remain disabled.

### P10-T08 — Define deployment, preview and rollback

- Status: Complete.
- Objective: make preview/production separation reproducible.
- Red: configuration checks fail on placeholder secrets, production provider enablement and missing rollback metadata.
- Green: add environment configuration, secret names, compatibility date policy, deployment/rollback instructions and provider-disabled defaults.
- Acceptance: dry/local deployment validation passes; no live production deploy occurs without separate authorization.
- Result: local/preview/production configs are explicit, provider-disabled, privacy-disabled and CPU-bounded. Four repository checks and preview/production dry bundles pass; runbook requires authorization, version ID evidence and exact-environment rollback.

### P10-T09 — Regression and checkpoint request

- Status: Complete technically; human checkpoint/hosted CI pending.
- Acceptance: gateway tests/checks, shared fixtures, repository secret scan, server/iOS regressions and unsigned builds pass; no live provider is enabled.
- Artifacts: `EVIDENCE.md`, `SUMMARY.md`, dependency/license record and decision updates.
- Recommended human commit: `feat: establish secure Cloudflare gateway boundary`.
- Result: all local gates pass; architecture/gap/unused/dependency/plan-versus-reality records are reconciled; index is empty and one worktree exists. Phase 11 remains locked pending the human commit, push and hosted Quality result.

## Stop conditions

Stop for changed free-tier terms, unavailable identity mechanism, need to retain user content, contract incompatibility, unbounded billing, or any requirement for real child data. Ask before selecting paid service or weaker authentication/privacy.

## Rollback

Delete/revert provider-disabled gateway checkpoint and CI hook together. Existing app/server behavior remains unchanged.
