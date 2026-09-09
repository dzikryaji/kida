# Phase 12 Tasks — Expressive voice with offline system fallback

## Phase status

- Status: Pending; planning only.
- Closes: Gap B.
- Goal: keep ElevenLabs as primary expressive voice through secure gateway and make Apple system TTS reliable fallback.
- Prerequisites: verified Phase 11 checkpoint and explicit `STATE.md` authorization.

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

- ElevenLabs gateway route/adapter, iOS gateway voice client, `AVSpeechSynthesizer` adapter, cascade, audio/ASR lifecycle, release secret removal and device checks.
- Explicitly out of scope: changing personality/voice identity policy, speech-recognition provider, stickers and UI redesign.

## Ordered tasks

### P12-T01 — Characterize voice identity and playback

- Status: Pending.
- Objective: preserve voice bucket, stable identity, emotion settings, MP3 playback, interruption and cancellation behavior.
- Red: none until existing behavior is covered by public-port tests.
- Acceptance: fixtures contain no real child text, credentials or provider audio.

### P12-T02 — Add allowlisted ElevenLabs gateway route

- Status: Pending.
- Red: tests cover valid synthesis, forbidden voice/model/URL, empty/oversized text, auth, quota, timeout, invalid audio and privacy-safe errors.
- Green: fixed provider endpoint, server-owned key, voice/model allowlist and stable response/error contract.
- Refactor: keep provider details inside gateway adapter.
- Acceptance: no caller-supplied upstream and no sensitive logs.

### P12-T03 — Migrate iOS remote voice adapter

- Status: Pending.
- Red: tests fail for gateway request/auth, audio response, stable errors, cancellation and stale generation.
- Green: route existing ElevenLabs behavior through gateway.
- Refactor: preserve `VoiceSynthesizing` and playback boundaries.
- Acceptance: release artifact contains no ElevenLabs key or direct provider URL.

### P12-T04 — Add Apple system TTS adapter

- Status: Pending.
- Red: locale/voice availability, empty text, stop, interruption and completion tests fail against new port contract.
- Green: minimal `AVSpeechSynthesizer` implementation.
- Refactor: isolate Apple delegate/state handling from coordinator.
- Acceptance: unavailable preferred voice selects documented system default.

### P12-T05 — Compose exact-once voice cascade

- Status: Pending.
- Red: remote success, missing configuration, offline, quota, timeout, invalid audio and dual-failure tests.
- Green: remote first, Apple TTS second.
- Refactor: one cascade owner; do not place fallback branching in views.
- Acceptance: each request speaks at most once and failure never blocks text chat.

### P12-T06 — Coordinate ASR, cancellation and audio session

- Status: Pending.
- Red: starting recognition while TTS speaks, rapid replacement, view dismissal and stale response cases.
- Green: stop active speech before listening; suppress stale completions.
- Refactor: keep session/interruption policy explicit and tested.
- Acceptance: no self-listening or overlapping engines.

### P12-T07 — Security, device regression and checkpoint request

- Status: Pending.
- Acceptance: gateway/iOS tests, secret scan, full regressions/builds and physical online/offline/quota/interruption checks pass.
- Artifacts: `EVIDENCE.md`, `SUMMARY.md`, voice fallback matrix and rollback notes.
- Recommended human commit: `feat: add secure voice and Apple TTS fallback`.

## Stop conditions and rollback

Stop if ElevenLabs terms, free quota, child-data handling or commercial license conflicts with release intent. Revert gateway route, client and cascade together; Apple fallback may remain only if independently approved and tested.
