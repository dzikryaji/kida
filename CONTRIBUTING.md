# Contributing to Kida

This repository contains an iOS client, a dependency-light Python server, optional ML profiles, and shared JSON contracts. Preserve behavior and evidence across both platforms.

## Start here

1. Read `README.md`, `APP_ARCHITECTURE.md`, and `TESTING.md`.
2. Inspect `git status`, current branch, index, and worktrees before changing files.
3. Preserve existing user changes and ignored local configuration.
4. Copy secret templates only to their documented ignored paths. Never read, print, stage, document, or commit real credentials.

## Architecture boundaries

- `Kida/App` owns entry, navigation, and concrete dependency composition.
- `Kida/Domain` owns shared models, deterministic policy, and dependency contracts.
- `Kida/Features` owns user-facing Scan and Collection presentation/orchestration.
- `Kida/Infrastructure` owns Apple frameworks, HTTP/provider adapters, persistence, and external effects.
- `Kida/Resources` owns bundle assets/models without changing their runtime lookup names.
- `Server/kida_server` separates API transport, application services, domain logic, adapters, configuration, and observability.
- `Cloudflare/src` owns only the provider-neutral gateway boundary: contracts, transport, identity/usage ports, stable errors and safe event schema. Provider adapters must stay separate and default composition must remain fail closed until explicitly enabled.
- `Contracts` is the authoritative cross-runtime version/fixture source. Do not copy payload fixtures into a client or server tree.
- `Contracts/Fixtures` is the executable client/server JSON boundary.

Keep views declarative, view models focused on presentation state and intents, coordinators/use cases focused on one workflow, and infrastructure behind injected protocols. Do not add a design pattern or abstraction without a concrete behavior, caller, or test seam. Prefer the smallest readable change.

## Test-driven changes

For behavior-bearing work:

1. Red: add a public-behavior test and record the intended failure.
2. Green: make the smallest production change that passes it.
3. Refactor: improve structure while focused and regression suites remain green.

Tests should cover applicable success, validation failure, provider failure, cancellation, stale work, empty state, persistence round trip, safety policy, and client/server contract behavior. Do not couple tests only to private methods or concrete implementation details.

Run `TESTING.md` gates before recommending review. Camera, AR, model latency, speech/audio, local-network providers, and migration-sensitive changes also require a physical-device result.

## Refactoring execution lock

When executing `REFACTORING_TDD_PLAN.md`:

- exactly one numbered phase and one listed task may be active;
- phases and tasks run strictly in order;
- do not run parallel agents, worktrees, or implementation streams against the planned repository;
- check `Refactoring/STATE.md` before every transition;
- stop on contradictory state or architecture-changing ambiguity, record the blocker, and ask the maintainer;
- finish each phase with evidence, summary, gap review, next-phase recommendations, and at least one maintainer-created commit;
- the executor recommends commit scope/message but never stages, commits, amends, pushes, merges, or rewrites history without separate explicit authorization.

## Dead code and dependencies

Search absence is not proof. Confirm unused candidates with two practical evidence forms when possible: compiler/linter/analyzer output, symbol search, target membership, route/config lookup, dynamic framework rules, or focused tests. Protect SwiftData/Codable shapes, selectors/delegates, bundle names, optional imports, launchers, and public compatibility paths. Remove only confirmed candidates in small tested batches. Goal is zero confirmed unused artifacts, not zero analyzer warnings.

## Documentation and commits

Update nearby docs and `APP_ARCHITECTURE.md` when runtime structure, setup, contracts, fallbacks, or limitations change. Historical text must be labeled as history, never presented as current behavior.

Recommend concise Conventional Commit messages and include passed gates plus exclusions. Every phase requires a human-created checkpoint. Do not hide unrelated work inside that scope.
