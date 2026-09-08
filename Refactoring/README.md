# Kida refactoring execution records

This directory records execution of `REFACTORING_TDD_PLAN.md`. The plan remains authoritative when these records conflict with it.

## Current initiative

- Authoritative branch: `current-main`
- Execution state: [STATE.md](STATE.md)
- Cross-phase decisions: [DECISIONS.md](DECISIONS.md)
- Active phase tasks: [phase-07/TASKS.md](phase-07/TASKS.md)
- Active phase evidence: [phase-07/EVIDENCE.md](phase-07/EVIDENCE.md)
- Latest technical phase summary: [phase-07/SUMMARY.md](phase-07/SUMMARY.md)
- Phase 0 read-only inventory: [phase-00/INVENTORY.md](phase-00/INVENTORY.md)
- Last checkpoint-complete phase summary: [phase-06/SUMMARY.md](phase-06/SUMMARY.md)
- Phase 6 checkpoint `9c0cde9` is verified. Phase 7 technical work is complete through P7-T12 and awaits the human checkpoint; Phase 8 remains locked.

## Execution rules

- Exactly one phase and one task may be active.
- Phases and tasks run sequentially; do not start Phase 1 until Phase 0 is complete, signed off, and recorded.
- Check `STATE.md`, Git status, branch, worktrees, and the active task before every task transition.
- A blocked task blocks the phase. Record ambiguity and ask the user instead of skipping ahead.
- Tests/builds may use internal concurrency, but no second plan task or repository workstream may run concurrently.
- The executor recommends commits but never stages or commits without separate user authorization.
- Never record secrets, private images, child data, or sensitive service responses here.
