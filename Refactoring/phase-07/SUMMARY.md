# Phase 7 Summary — Remove dead code, unused resources, and obsolete dependencies

- Date: 2026-09-08
- Status: Complete; human-created checkpoint `8c2d57a` verified on 2026-09-08.
- Completed tasks: P7-T01 through P7-T12, strictly sequential.
- Starting checkpoint: `9c0cde96b9ab21e1c6b29eefdef621593e3204f7` (`refactor: modularize Python server`).
- Recommended checkpoint message: `refactor: remove confirmed unused code and resources`.

## Outcome

Phase 7 leaves no confirmed-unused production declaration, file, resource, configuration value, persistence operation, Python import, test artifact, or generated repository artifact. Every removal had reference/manual or analyzer corroboration and an executable post-removal gate. Static-tool findings that represent synthesized value semantics, framework dispatch, or approved product-gap seams are explicitly retained or deferred rather than hidden.

No product behavior was intentionally changed. The lower-priority Gap A segmenter fallback, Gap C on-device sticker fallback, Gap D collection search/filter, Gap F iPad/full-screen behavior, TTS fallback, onboarding/tab intent, short-question policy, and server-hardening work remain outside this cleanup phase.

## Material cleanup

- Removed the unused 159-line `LocalPersonaFactory` production file.
- Removed unused Swift protocol requirements, methods, wrappers, overloads, properties, parameters, enum/type declarations, presentation APIs, scan metadata, and test-double conformance residue.
- Removed unused persistence search/update/bulk-delete/image-replace operations while preserving the SwiftData schema and live add/read/single-delete workflow.
- Reduced `KidaModels.swift` from 418 to 63 lines by deleting duplicated historical models and a stale commented SAM example.
- Removed three unreferenced mug image sets, six tracked files total, reducing the built Debug app from about 142 MB to 134 MB.
- Removed seven legacy ElevenLabs plist fields that no runtime parser consumed; retained the live API-key configuration.
- Removed two unused Python test imports. No production Python finding remained.
- Removed four tracked personal Xcode files: UI state, breakpoint state, and per-user scheme-management state. Shared project configuration remains intact.
- Removed local coverage, pytest-cache, and macOS metadata artifacts and added precise ignore rules for recurring coverage/cache output.

## Analyzer reconciliation

| Tool | Baseline | Final | Resolution |
| --- | ---: | ---: | --- |
| Periphery 3.8.0 | 56 rows | 18 rows | Remaining rows are two Gap A types, Gap C parameters, synthesized session identity, synthesized test snapshot fields, and test conformance parameters |
| Ruff 0.13.3 | 2 F401 rows | 0 | Both unused test imports removed |
| Vulture 2.14, 80% | 0 | 0 | Clean |
| Vulture 2.14, 60% | 5 | 5 | Standard-library HTTP/thread dispatch hooks; retained false positives |

Periphery is archived upstream and deprecated by Homebrew, so it remains corroborating evidence rather than sole deletion authority.

## Validation

- Server: 192/192 tests pass in 14.55 seconds with 87% branch-aware `kida_server` coverage. API/application modules are 99–100%; services are 99–100%.
- Python: compileall, Ruff, high-confidence Vulture, compatibility imports, legacy/package server help, MLX runner help, and four shell syntax checks pass.
- iOS: 145 Swift Testing cases and both UI journeys pass on the iPhone 17 Pro simulator with parallel testing disabled.
- Builds: final unsigned generic-iOS Debug and Release builds pass.
- Resources: final `Assets.car` contains only `AccentColor`, `AppIcon`, and `Splashscreen`; all three runtime-loaded SAM models and all eight runtime-mapped USDZ assets remain in the app bundle.
- Configuration/persistence: plist lint and focused configuration, voice, saving, collection, persistence, contract, image, and scan suites pass. No SwiftData or Codable schema changed.
- Repository: `git diff --check` passes; index is empty; branch remains `current-main` at the Phase 6 checkpoint; exactly one worktree exists; generated/cache/backup artifacts are absent.
- Warnings: only carried `UIRequiresFullScreen`, SAM/Vision/logger Swift-concurrency warnings, the no-AppIntents metadata notice, and non-failing simulator/LLDB diagnostics remain. None was introduced or suppressed by cleanup.

## Physical-device decision

No Phase 7 change affects a referenced camera, AR, SAM/Core ML, USDZ, speech/audio, network, or migration path. Removed resources had no loader/preview/test/documentation consumer; removed configuration had no parser; persistence cleanup removed uncalled operations without changing stored fields. Prior user-confirmed physical checks therefore remain applicable, and no new device run is required for this phase.

## Plan versus reality

- The plan expected `xcuserdata` classification. A case-sensitive initial query incorrectly reported none tracked; P7-T04 corrected this with a case-insensitive Git-path audit and removed four tracked personal files.
- The plan described four requirements profiles; the fresh inventory found five. All five map to supported documented execution tiers and were retained.
- Optional profile `pip --dry-run` was unavailable in the disposable Python 3.9 environment because pip 21.2.4 lacks that option. Installing large ML stacks was unnecessary for ownership proof and would have expanded the phase. Manifest graph, runtime imports, documentation, existing adapter tests, and CLI gates supplied the applicable evidence.
- The phase removed dormant collection search support rather than preserving unused code for Gap D. Gap D must build the complete UI-to-repository path test-first when prioritized.
- Static analysis found fewer removable Python symbols than anticipated; compatibility imports/modules were retained because identity, test, launcher, and documentation evidence proves live compatibility use.

## Quality score movement

| Aspect | After Phase 6 | After Phase 7 | Evidence |
| --- | ---: | ---: | --- |
| Product architecture | 9.1 | 9.2 | Dormant internal APIs and contradictory implementation history no longer blur supported capabilities |
| Folder organization | 9.2 | 9.4 | Orphan production file and tracked personal Xcode state removed; remaining files have active responsibilities |
| MVVM adherence | 8.8 | 8.8 | Presentation API now exposes only live collection intents; no architectural behavior change |
| SOLID adherence | 9.2 | 9.3 | Narrower protocols remove unused persistence and face-building obligations |
| Readability | 9.1 | 9.4 | More than 500 lines of dormant/commented Swift implementation removed; model file is 63 lines |
| Prototype practicality | 9.0 | 9.0 | Smaller app/repository surface with all launch/test paths preserved; optional profiles remain simple and lazy |

All requested dimensions remain above 8/10. Scores do not claim known product gaps, CI, Swift 6 migration, or production server hardening are complete.

## Remaining gaps and Phase 8 recommendations

1. Phase 8 should add CI/reproducible quality gates for server tests/coverage, Swift tests, unsigned builds, Ruff, and a maintained Swift-analysis strategy because Periphery is archived.
2. Normalize stale `README.md`, `INTEGRATION_NOTES.md`, `TESTING.md`, and plan claims against current package/configuration/resource reality.
3. Keep known gaps below structural/CI work as planned. When selected, start each with a failing product-level test and do not restore dormant helper APIs ahead of a real caller.
4. Give Swift 6 concurrency warnings an explicit owner and migration gate; they are live-code risks, not dead code.
5. Preserve narrow dynamic allowlists for HTTP hooks, synthesized equality/identity, bundle resources, optional imports, and compatibility facades. Revalidate only when their owning framework or contract changes.
6. Re-read and reconcile `APP_ARCHITECTURE.md` again at initiative completion, even though its Phase 7 interim snapshot is updated now.

## Rollback

- Symbol/persistence/config cleanup can be reverted as one Phase 7 checkpoint before later work depends on it.
- Removed assets and personal/generated files have temporary recoverable copies under `/private/tmp/KidaPhase7RemovedAssets`, `/private/tmp/KidaPhase7RemovedXcodeState`, and `/private/tmp/KidaPhase7RemovedGenerated`; temporary storage is not a durable backup.
- If a removed internal capability becomes a real product requirement, reintroduce only the smallest required API behind a failing use-case/UI test rather than restoring all dormant code.

## Checkpoint request

Codex did not stage or commit. The technical exit gate is complete, but Phase 7 is not checkpoint-complete until the human maintainer reviews and creates at least one commit.

Recommended commit:

```text
refactor: remove confirmed unused code and resources
```

Recommended scope: all Phase 7 Swift/Python/config/resource/metadata/ignore changes; Phase 6 checkpoint reconciliation records; Phase 7 task/evidence/audit/summary/state records; and the interim `APP_ARCHITECTURE.md` update.
