# Phase 16 Tasks — Accessibility and localization readiness

## Phase status

- Status: Pending; planning only.
- Closes: Gap I.
- Goal: make core journeys perceivable, operable and locale-ready without claiming unsupported languages.
- Prerequisites: verified Phase 15 checkpoint, stable supported-device policy and explicit `STATE.md` authorization.

## Phase checklist

- Quality dimensions affected: product architecture, MVVM, readability and prototype practicality.
- [ ] Verify prior human checkpoint, sequential lock, branch, worktree and accepted Git baseline.
- [ ] Record focused and full pre-change behavior evidence.
- [ ] Execute every task strictly in listed order using Red-Green-Refactor where behavior changes.
- [ ] Record exact focused, regression, build, static, secret and physical-device commands/results applicable to this phase.
- [ ] Update nearby documentation, `EVIDENCE.md`, `SUMMARY.md`, gap status, plan-versus-reality review, risks and rollback notes.
- [ ] Reach zero unexplained new analyzer or unused-artifact finding.
- [ ] Recommend stated human commit; do not stage or commit.
- [ ] Verify human checkpoint before authorizing next phase.

## Scope

- Scan, save, close, chat, speech, collection and onboarding semantics; Dynamic Type; Reduce Motion; contrast; text alternatives; string catalogs; locale-aware ASR/TTS selection.
- Explicitly out of scope: professional translation for unapproved locales and visual redesign unrelated to accessibility failure.

## Ordered tasks

### P16-T01 — Audit accessibility and strings

- Status: Pending.
- Objective: inventory controls, focus order, spoken-only information, fixed-size text, motion, contrast, hard-coded user strings and locale assumptions.
- Red: automated audit/checks fail on known omissions.
- Acceptance: every finding has path, severity, owner and test/manual proof method.

### P16-T02 — Add semantics and focus behavior

- Status: Pending.
- Red: tests cover labels, values, hints, traits, grouping and focus transitions for core journeys.
- Green: smallest SwiftUI accessibility modifiers/state.
- Refactor: reusable semantics only for repeated components.
- Acceptance: no unlabeled actionable control or misleading dynamic value.

### P16-T03 — Support Dynamic Type

- Status: Pending.
- Red: layout tests at accessibility sizes expose clipping, overlap and hidden actions.
- Green: adaptive text/layout changes.
- Refactor: avoid fixed dimensions where content controls size.
- Acceptance: required actions remain visible or scrollable.

### P16-T04 — Respect Reduce Motion

- Status: Pending.
- Red: tests prove scanning/bubble/transition motion ignores preference.
- Green: reduced alternatives preserving state communication.
- Acceptance: no required information depends on animation.

### P16-T05 — Verify contrast and text alternatives

- Status: Pending.
- Red: contrast audit and speech-disabled journey identify inaccessible information.
- Green: approved colors/states and visible text equivalents.
- Acceptance: app remains understandable when audio unavailable.

### P16-T06 — Extract localizable strings

- Status: Pending.
- Red: string audit fails for user-facing literals and unsafe interpolation.
- Green: add string catalog/keys with base language.
- Refactor: stable semantic keys; no translation duplication.
- Acceptance: build detects missing keys and layout tolerates expansion fixtures.

### P16-T07 — Define locale-aware ASR/TTS fallback

- Status: Pending.
- Red: supported/unsupported locale and voice/recognizer availability tests.
- Green: select approved locale or documented fallback without silent language mismatch.
- Acceptance: on-device recognition requirement and Apple/ElevenLabs voice fallback are explicit.

### P16-T08 — Manual audit, regression and checkpoint request

- Status: Pending.
- Acceptance: automated checks, full iOS/UI/build gates, manual VoiceOver, Dynamic Type, Reduce Motion, contrast and locale device matrix pass.
- Artifacts: `EVIDENCE.md`, `SUMMARY.md`, accessibility matrix, locale claim and remaining exceptions.
- Recommended human commit: `feat: add accessibility and localization readiness`.

## Stop conditions and rollback

Stop when a supported-language claim lacks translation/reviewer evidence or accessibility fix changes product workflow. Revert focused components/settings, preserving string-key compatibility where released.
