# Phase 10 Tasks — Cloudflare gateway foundation and security boundary

## Phase status

- Status: Pending; planning only.
- Establishes: Gap G gateway foundation and Gap H security controls.
- Goal: create a tested, provider-disabled Cloudflare boundary before moving Qwen, ElevenLabs or sticker processing.
- Prerequisites: verified Phase 9 checkpoint and explicit `STATE.md` authorization for P10-T01.

## Phase checklist

- Quality dimensions affected: product architecture, SOLID, security, readability and prototype practicality.
- [ ] Verify prior human checkpoint, sequential lock, branch, worktree and accepted Git baseline.
- [ ] Record focused and full pre-change behavior evidence.
- [ ] Execute every task strictly in listed order using Red-Green-Refactor where behavior changes.
- [ ] Record exact focused, regression, build, static, secret and physical-device commands/results applicable to this phase.
- [ ] Update nearby documentation, `EVIDENCE.md`, `SUMMARY.md`, gap status, plan-versus-reality review, risks and rollback notes.
- [ ] Reach zero unexplained new analyzer or unused-artifact finding.
- [ ] Recommend stated human commit; do not stage or commit.
- [ ] Verify human checkpoint before authorizing next phase.

## Scope

- New isolated `Cloudflare/` project or another recorded root selected at P10-T01.
- Shared Kida contracts, request validation, stable errors, app/device identity seam, quotas, allowlists, privacy-safe observability, deployment and rollback.
- Explicitly out of scope: enabling live Qwen, ElevenLabs or Cloudflare Images; changing iOS user behavior; deleting Mac/Gemini/BiRefNet paths.

## Ordered tasks

### P10-T01 — Refresh platform facts and choose bounded toolchain

- Status: Pending.
- Objective: verify current Cloudflare runtime, model, Images, authentication, privacy, pricing/free-tier and spend-control facts from official sources.
- Red: none; decision gate.
- Green: record runtime, language, package manager, test command, deployment environments and secrets mechanism.
- Acceptance: no provider assumption remains unstated; unsupported free/privacy requirement blocks affected task and returns to maintainer.

### P10-T02 — Bootstrap deterministic gateway harness

- Status: Pending.
- Objective: add smallest Worker project and local test runner.
- Red: repository/CI check fails because gateway test command and lockfile are absent.
- Green: add project manifest, pinned dependencies, local Worker harness and one health test.
- Refactor: keep generated/vendor output ignored and dependency count minimal.
- Acceptance: clean install and gateway tests work without credentials or internet inference.

### P10-T03 — Version existing Kida contracts

- Status: Pending.
- Objective: make Cloudflare consume and produce same object-card and stable error contracts as iOS/Python.
- Red: cross-runtime fixtures fail in gateway.
- Green: implement schema validation/serialization only.
- Refactor: one authoritative fixture set; no copied divergent payload examples.
- Acceptance: valid, missing, oversized, unknown-field and malformed cases have deterministic results.

### P10-T04 — Add validation and stable error mapping

- Status: Pending.
- Objective: reject bad method, path, media type, body size and schema before provider dispatch.
- Red: boundary tests prove each invalid request reaches current placeholder dispatch.
- Green: implement narrow router/validator and versioned errors.
- Refactor: keep transport concerns outside provider adapters.
- Acceptance: no rejected payload invokes provider or logs body content.

### P10-T05 — Add app/device identity seam

- Status: Pending.
- Objective: support App Attest/DeviceCheck or separately approved equivalent without treating an app-bundled shared secret as durable authentication.
- Red: missing, invalid, replayed and stale identity tests fail.
- Green: add injectable verifier with deterministic fake; production verifier may remain disabled until credentials/environment exist.
- Refactor: isolate Apple verification transport and replay state.
- Acceptance: authentication policy and recovery behavior are documented; local tests need no Apple service.

### P10-T06 — Enforce allowlists, quotas and spend guards

- Status: Pending.
- Objective: prevent arbitrary upstream use and accidental cost.
- Red: tests attempt arbitrary URL/model/voice, oversized payload, burst and exhausted budget.
- Green: fixed routes/allowlists, per-identity limits, daily budget state and fail-closed dispatch.
- Refactor: centralize policy without coupling provider clients.
- Acceptance: exhausted allowance returns fallback-eligible stable error and cannot create further provider calls.

### P10-T07 — Add privacy-safe observability

- Status: Pending.
- Objective: diagnose operations without storing child text, images, audio, credentials or model bodies.
- Red: log-capture tests expose forbidden fields.
- Green: allowlisted event schema with redaction and bounded retention configuration.
- Refactor: one logging boundary.
- Acceptance: privacy tests inspect success/error paths and thrown provider-shaped values.

### P10-T08 — Define deployment, preview and rollback

- Status: Pending.
- Objective: make preview/production separation reproducible.
- Red: configuration checks fail on placeholder secrets, production provider enablement and missing rollback metadata.
- Green: add environment configuration, secret names, compatibility date policy, deployment/rollback instructions and provider-disabled defaults.
- Acceptance: dry/local deployment validation passes; no live production deploy occurs without separate authorization.

### P10-T09 — Regression and checkpoint request

- Status: Pending.
- Acceptance: gateway tests/checks, shared fixtures, repository secret scan, server/iOS regressions and unsigned builds pass; no live provider is enabled.
- Artifacts: `EVIDENCE.md`, `SUMMARY.md`, dependency/license record and decision updates.
- Recommended human commit: `feat: establish secure Cloudflare gateway boundary`.

## Stop conditions

Stop for changed free-tier terms, unavailable identity mechanism, need to retain user content, contract incompatibility, unbounded billing, or any requirement for real child data. Ask before selecting paid service or weaker authentication/privacy.

## Rollback

Delete/revert provider-disabled gateway checkpoint and CI hook together. Existing app/server behavior remains unchanged.
