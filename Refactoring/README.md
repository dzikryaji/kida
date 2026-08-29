# Kida refactoring execution records

This directory records execution of `REFACTORING_TDD_PLAN.md`. The plan remains authoritative when these records conflict with it.

## Current initiative

- Authoritative branch: `current-main`
- Execution state: [STATE.md](STATE.md)
- Cross-phase decisions: [DECISIONS.md](DECISIONS.md)
- Active phase tasks: [phase-04/TASKS.md](phase-04/TASKS.md)
- Active phase evidence: [phase-04/EVIDENCE.md](phase-04/EVIDENCE.md)
- Phase 0 read-only inventory: [phase-00/INVENTORY.md](phase-00/INVENTORY.md)
- Last completed phase summary: [phase-03/SUMMARY.md](phase-03/SUMMARY.md)
- Technically completed phase summary: [phase-04/SUMMARY.md](phase-04/SUMMARY.md)
- Phase 4 remains the active checkpoint until a human commit is verified; physical-device smoke is also pending because the registered iPhone is offline.

## Execution rules

- Exactly one phase and one task may be active.
- Phases and tasks run sequentially; do not start Phase 1 until Phase 0 is complete, signed off, and recorded.
- Check `STATE.md`, Git status, branch, worktrees, and the active task before every task transition.
- A blocked task blocks the phase. Record ambiguity and ask the user instead of skipping ahead.
- Tests/builds may use internal concurrency, but no second plan task or repository workstream may run concurrently.
- The executor recommends commits but never stages or commits without separate user authorization.
- Never record secrets, private images, child data, or sensitive service responses here.
