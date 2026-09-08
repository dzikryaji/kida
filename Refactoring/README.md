# Kida refactoring execution records

This directory records execution of `REFACTORING_TDD_PLAN.md`. The plan remains authoritative when these records conflict with it.

## Current initiative

- Authoritative branch: `current-main`
- Execution state: [STATE.md](STATE.md)
- Cross-phase decisions: [DECISIONS.md](DECISIONS.md)
- Active phase tasks: [phase-06/TASKS.md](phase-06/TASKS.md)
- Active phase evidence: [phase-06/EVIDENCE.md](phase-06/EVIDENCE.md)
- Latest technical phase summary: [phase-06/SUMMARY.md](phase-06/SUMMARY.md)
- Phase 0 read-only inventory: [phase-00/INVENTORY.md](phase-00/INVENTORY.md)
- Last checkpoint-complete phase summary: [phase-05/SUMMARY.md](phase-05/SUMMARY.md)
- Phase 5 checkpoint `dbf5da0` and physical-device checklist are verified. Phase 6 technical work is complete and awaits the human checkpoint `refactor: modularize Python server`; Phase 7 remains locked.

## Execution rules

- Exactly one phase and one task may be active.
- Phases and tasks run sequentially; do not start Phase 1 until Phase 0 is complete, signed off, and recorded.
- Check `STATE.md`, Git status, branch, worktrees, and the active task before every task transition.
- A blocked task blocks the phase. Record ambiguity and ask the user instead of skipping ahead.
- Tests/builds may use internal concurrency, but no second plan task or repository workstream may run concurrently.
- The executor recommends commits but never stages or commits without separate user authorization.
- Never record secrets, private images, child data, or sensitive service responses here.
