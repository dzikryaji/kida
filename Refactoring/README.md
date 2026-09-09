# Kida refactoring execution records

This directory records execution of `REFACTORING_TDD_PLAN.md`. The plan remains authoritative when these records conflict with it.

## Current initiative

- Authoritative branch: `refactor`
- Execution state: [STATE.md](STATE.md)
- Cross-phase decisions: [DECISIONS.md](DECISIONS.md)
- Active phase tasks: [phase-10/TASKS.md](phase-10/TASKS.md)
- Active phase evidence: [phase-10/EVIDENCE.md](phase-10/EVIDENCE.md)
- Latest technical phase summary: [phase-10/SUMMARY.md](phase-10/SUMMARY.md)
- Phase 0 read-only inventory: [phase-00/INVENTORY.md](phase-00/INVENTORY.md)
- Last checkpoint-complete phase summary: [phase-09/SUMMARY.md](phase-09/SUMMARY.md)
- Phase 9 checkpoint `1f67cb2` is verified on `refactor`. Phase 10 is technically complete and awaits its human checkpoint plus hosted Quality result.

## Pending post-Phase-8 roadmap

These records define sequential work. Phase 9 is checkpoint-complete; Phase 10 awaits checkpoint verification. Phase 11 remains locked.

- [Phase 9](phase-09/TASKS.md): complete — Gaps A/J closed; checkpoint `1f67cb2` verified.
- [Phase 10](phase-10/TASKS.md): technically complete; checkpoint pending — Gaps G/H foundation.
- [Phase 11](phase-11/TASKS.md): Cloudflare Qwen primary and on-device understanding fallback — Gap G.
- [Phase 12](phase-12/TASKS.md): ElevenLabs gateway and Apple TTS fallback — Gap B.
- [Phase 13](phase-13/TASKS.md): Cloudflare foreground segmentation and SAM/Vision sticker fallback — Gap C.
- [Phase 14](phase-14/TASKS.md): collection search/filtering — Gap D.
- [Phase 15](phase-15/TASKS.md): entry, onboarding, device-family and orientation policy — Gaps E/F.
- [Phase 16](phase-16/TASKS.md): accessibility and localization readiness — Gap I.
- [Phase 17](phase-17/TASKS.md): production fallback/privacy proof and legacy-server disposition — remaining Gaps G/H.
- `FINAL-T01`: mandatory architecture reconciliation after verified Phase 17 closure.

## Execution rules

- Exactly one phase and one task may be active.
- Phases and tasks run sequentially; do not start Phase 1 until Phase 0 is complete, signed off, and recorded.
- Check `STATE.md`, Git status, branch, worktrees, and the active task before every task transition.
- A blocked task blocks the phase. Record ambiguity and ask the user instead of skipping ahead.
- Tests/builds may use internal concurrency, but no second plan task or repository workstream may run concurrently.
- The executor recommends commits but never stages or commits without separate user authorization.
- Never record secrets, private images, child data, or sensitive service responses here.
