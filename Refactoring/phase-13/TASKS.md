# Phase 13 Tasks — Cloud-refined stickers with on-device cutout fallback

## Phase status

- Status: Pending; planning only.
- Closes: Gap C.
- Goal: preserve sticker save behavior using Cloudflare foreground segmentation when online and SAM/Vision cutout when unavailable.
- Prerequisites: verified Phase 12 checkpoint and explicit `STATE.md` authorization.

## Phase checklist

- Quality dimensions affected: product architecture, MVVM, SOLID and prototype practicality.
- [ ] Verify prior human checkpoint, sequential lock, branch, worktree and accepted Git baseline.
- [ ] Record focused and full pre-change behavior evidence.
- [ ] Execute every task strictly in listed order using Red-Green-Refactor where behavior changes.
- [ ] Record exact focused, regression, build, static, secret and physical-device commands/results applicable to this phase.
- [ ] Update nearby documentation, `EVIDENCE.md`, `SUMMARY.md`, gap status, plan-versus-reality review, risks and rollback notes.
- [ ] Reach zero unexplained new analyzer or unused-artifact finding.
- [ ] Recommend stated human commit; do not stage or commit.
- [ ] Verify human checkpoint before authorizing next phase.

## Scope

- Sticker contracts, deterministic crop/alpha/outline rendering, Cloudflare Images gateway adapter, SAM/Vision cutout adapters, cascade, save/collection integration and quality/device evidence.
- BiRefNet stays development-only for comparison until Phase 17 disposition.
- Explicitly out of scope: retraining segmentation models or changing SwiftData schema.

## Ordered tasks

### P13-T01 — Characterize sticker and raw-save contracts

- Status: Pending.
- Red: add public behavior fixtures for alpha, crop, outline, orientation, target point, image normalization, failure and raw-image save.
- Green: no behavior change.
- Acceptance: deterministic synthetic/non-private fixtures represent normal and difficult edges.

### P13-T02 — Isolate deterministic sticker renderer

- Status: Pending.
- Red: renderer contract tests fail for mask/image mismatch, empty mask, orientation and outline geometry.
- Green: smallest app-owned renderer behind sticker port.
- Refactor: separate mask acquisition from PNG presentation.
- Acceptance: cloud and local masks share identical final rendering rules where possible.

### P13-T03 — Add Cloudflare Images segmentation adapter

- Status: Pending.
- Red: gateway tests cover valid foreground output, auth, media/size limits, quota, timeout, invalid alpha/output and privacy-safe errors.
- Green: fixed Cloudflare Images transformation path; no arbitrary source origin.
- Refactor: gateway owns cloud details, app owns user-facing fallback.
- Acceptance: current terms and direct-upload/privacy behavior are documented before live enablement.

### P13-T04 — Implement SAM on-device cutout

- Status: Pending.
- Red: target box/focus point, mask coordinate, crop, cancellation and failure tests.
- Green: adapt existing SAM result into sticker mask without a second unrelated segmentation policy.
- Refactor: reuse image-boundary helpers and avoid main-thread image work.
- Acceptance: offline cutout produces valid transparent PNG.

### P13-T05 — Add accepted Vision fallback

- Status: Pending.
- Red: SAM failure and Vision success/failure tests.
- Green: invoke Vision only where output satisfies selected-object contract.
- Refactor: explicit cascade ordering and exact-once calls.
- Acceptance: ambiguous multi-object result fails safely to raw save rather than selecting wrong subject.

### P13-T06 — Compose cloud/local sticker cascade

- Status: Pending.
- Red: cloud success, offline, quota, transport, invalid output, SAM failure, Vision failure, cancellation and stale save tests.
- Green: Cloudflare first, SAM second, accepted Vision third.
- Refactor: saving use case requests optional sticker and owns no provider branching.
- Acceptance: all failures preserve raw-image save and collection consistency.

### P13-T07 — Quality corpus and physical comparison

- Status: Pending.
- Acceptance: solid objects, hair, fur, glass, transparency, thin structures, holes, low contrast and multiple foreground objects are compared against development BiRefNet and local fallback; thresholds and known limits are approved.

### P13-T08 — Enforce production isolation

- Status: Pending.
- Red: release composition/artifact test fails if BiRefNet or Mac endpoint remains reachable.
- Green: explicit development-only switch and release exclusion.
- Acceptance: production requires neither Mac nor BiRefNet; no image content enters logs.

### P13-T09 — Regression and checkpoint request

- Status: Pending.
- Acceptance: gateway, iOS, persistence, collection, secret, build and physical online/offline save gates pass.
- Artifacts: `EVIDENCE.md`, `SUMMARY.md`, quality report, privacy/rollback notes.
- Recommended human commit: `feat: add cloud and on-device sticker cascade`.

## Rollback

Revert cloud route and production composition together. Preserve raw-save behavior and user image files; never delete persisted images during rollback.
