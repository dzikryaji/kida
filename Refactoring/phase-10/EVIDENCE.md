# Phase 10 Evidence — Cloudflare gateway foundation and security boundary

## P10-T01 — Refresh platform facts and choose bounded toolchain

- Date: 2026-09-09.
- Status: Complete.
- Checkpoint: human commit `1f67cb244083e6a473ec8ee5a4872e13dd45fe07` (`fix: close safety and segmentation fallback gaps`) is verified at `HEAD` and `origin/refactor`; author and committer are Dzikry Aji Santoso.
- Sequential lock: one clean worktree exists, index is empty, no parallel task/phase/agent stream exists. Phase 10 is active only at P10-T01; Phase 11 remains locked.
- Research rule: use current official Cloudflare and Apple sources. Record dated facts, unknowns, pricing/privacy constraints, and stop conditions before adding gateway code.

### Current official facts

- Workers has a Free plan with 100,000 requests/day, 10 ms CPU/request, 128 MB memory, 50 subrequests/request and six simultaneous outgoing connections. The platform upload ceiling is 100 MB on Free/Pro, so Kida must enforce a much smaller application limit before reading a body. [Workers limits](https://developers.cloudflare.com/workers/platform/limits/)
- Workers Paid starts at USD 5/month. Cloudflare recommends a Wrangler CPU limit to reduce runaway-bill/denial-of-wallet exposure. Phase 10 selects no paid plan and performs no live deployment. [Workers pricing](https://developers.cloudflare.com/workers/platform/pricing/)
- Workers AI is available on Free/Paid plans. The current free allocation is 10,000 neurons/day; Free rejects further operations after exhaustion. Qwen prices and model availability are model-specific and must be rechecked in Phase 11. Phase 10 creates no AI binding and makes no inference. [Workers AI pricing](https://developers.cloudflare.com/workers-ai/platform/pricing/) [Workers AI limits](https://developers.cloudflare.com/workers-ai/platform/limits/)
- Cloudflare says Workers AI inputs/outputs are customer content, are not exposed to other customers, and are not used for model training/service improvement without explicit consent. Content can be stored when a storage product is connected. Kida will still minimize transmitted data and adds no content storage in Phase 10. [Workers AI data usage](https://developers.cloudflare.com/workers-ai/platform/data-usage/)
- Cloudflare Images Free includes transformations, not hosted image storage; hosted storage/delivery is paid. Phase 10 selects neither Images nor persistent media storage. [Images pricing](https://developers.cloudflare.com/images/pricing/) [Images limits](https://developers.cloudflare.com/images/get-started/limits/)
- SQLite-backed Durable Objects are available on Free and fail closed after daily free limits. They are a candidate for atomic replay/quota state, but P10-T01 provisions none; P10-T05/P10-T06 must first prove the smallest required state contract. [Durable Objects pricing](https://developers.cloudflare.com/durable-objects/platform/pricing/)
- Cloudflare budget alerts notify after an account-wide threshold is crossed; they are not a hard request-time spending cap. Kida therefore requires its own fail-closed daily allowance before any provider call. [Budget alerts](https://developers.cloudflare.com/billing/manage/budget-alerts/)
- Cloudflare recommends `wrangler.jsonc` for new Workers and treats Wrangler configuration as source of truth. Minimum deployment metadata is `name`, `main`, and `compatibility_date`; compatibility-date changes require tests. Secrets use encrypted secret bindings, with `.dev.vars` or `.env` for local values and never plaintext `vars`. [Wrangler configuration](https://developers.cloudflare.com/workers/wrangler/configuration/) [Compatibility dates](https://developers.cloudflare.com/workers/configuration/compatibility-dates/)
- Cloudflare recommends `@cloudflare/vitest-plugin` with Vitest 4.1 or newer; it runs tests in the Workers runtime through local Miniflare. [Vitest integration](https://developers.cloudflare.com/workers/testing/vitest-integration/) [First test](https://developers.cloudflare.com/workers/testing/vitest-integration/write-your-first-test/)
- Cloudflare's native Rate Limiting binding is per Cloudflare location, so it cannot alone provide globally exact replay prevention or a durable daily allowance. It may later be defense-in-depth only. [Rate Limiting binding](https://developers.cloudflare.com/workers/runtime-apis/bindings/rate-limit/)
- Workers Logs can retain logs for up to seven days and new Workers may have observability enabled by default. The baseline must explicitly disable remote observability until P10-T07 installs an allowlisted event boundary. [Workers Logs](https://developers.cloudflare.com/workers/observability/logs/workers-logs/)
- Apple requires a unique one-time server challenge, server-side attestation/assertion validation, careful key association and replay prevention. Kida retains App Attest as the production direction; P10-T05 first builds an injectable verifier and deterministic fake without weakening this to an app-bundled shared secret. [Apple validation guidance](https://developer.apple.com/documentation/devicecheck/validating-apps-that-connect-to-your-server)

### Bounded toolchain decision

- Root: isolated `Cloudflare/` project. It may depend on shared versioned fixtures but must not import Python or iOS implementation code.
- Runtime: Cloudflare Workers ES modules using TypeScript and Web-standard APIs. Do not enable Node compatibility without a proven requirement.
- Package manager: npm with committed `package-lock.json`. Local discovery found Node `v25.9.0` and npm `11.12.1`; CI will use Node 22 LTS for reproducibility.
- Test runner: Vitest in the Workers runtime via `@cloudflare/vitest-plugin`; tests need no credentials and no internet inference.
- Dependency rule: Wrangler, TypeScript, Vitest and the Cloudflare Vitest plugin are the only initial development dependencies. No runtime framework/schema/logging dependency is justified.
- Commands: `npm ci`, `npm test`, `npm run typecheck`, and a Wrangler dry-run bundle check. Live `wrangler deploy` is prohibited in this phase.
- Configuration: `wrangler.jsonc`, compatibility date `2026-09-09`, explicit low CPU ceiling and remote observability disabled. Provider bindings and secrets are absent by default.
- Environments: local test/development first; preview and production configuration are documented in P10-T08. Both remain provider-disabled until later phase and separate authorization.
- Secret mechanism: Cloudflare encrypted secrets when deployed and an ignored `.dev.vars` locally. Phase 10 needs no real secret and will not create one.

### Decision outcome and carried unknowns

- Result: safe to build a local provider-disabled foundation without selecting a paid service or sending child content. P10-T02 is authorized next.
- Recheck before Phase 11: exact Qwen model/license, pricing, quotas, data path and fallback behavior.
- Resolve during P10-T05/P10-T06: minimal atomic state design for App Attest replay protection and daily quotas. Durable Objects are a candidate, not an approved binding.
- Stop before any paid plan, live deployment, content retention, provider binding, production credential or weaker identity mechanism.

## P10-T02 — Bootstrap deterministic gateway harness

- Date: 2026-09-09.
- Status: Complete.
- Red: `npm --prefix Cloudflare test` exited 254 because `Cloudflare/package.json` did not exist. This proved the planned gateway test command and lockfile were absent before implementation.
- Green implementation: added isolated `Cloudflare/` configuration, strict TypeScript Worker, provider-disabled `/health`, one Workers-runtime Vitest, npm lockfile and hosted Quality job. The initial runtime has no bindings, secrets, storage or provider call.
- Pinned resolved tools: `@cloudflare/vitest-plugin` 1.1.6, Vitest 4.1.11, TypeScript 7.0.2, Wrangler 4.130.0 and Node declarations 26.5.0. CI selects Node 22 LTS; local verification used Node 25.9.0/npm 11.12.1.
- Security correction: the first resolution pulled `sharp` 0.35.2 through Miniflare and `npm audit` reported four high-severity dependency findings. A package override now forces patched `sharp` 0.35.4. The refreshed install and audit report zero vulnerabilities. This override is security configuration, not an application dependency.
- Clean install: `npm ci --cache /private/tmp/kida-npm-cache` passed; 87 packages installed and zero vulnerabilities reported.
- Worker test: `npm test` passed 1/1 file and 1/1 test in the local Workers runtime without credentials or network inference.
- Static check: `npm run typecheck` passed with no diagnostics.
- Bundle check: `npm run deploy:dry` passed; upload is 0.67 KiB raw/0.36 KiB gzip, reports `No bindings found`, and exits without deployment.
- Repository regression: `python3 -m unittest discover -s Tools/tests -p 'test_*.py'` passed 7/7; `python3 Tools/check_tracked_secrets.py` passed.
- Hygiene: `Cloudflare/node_modules`, `.wrangler`, `.dev.vars`, `.env` and coverage output are ignored; the index remains empty; `git diff --check` passes. `npm ls` labels three platform-specific optional Sharp packages as extraneous under local npm 11, but they exist only in ignored `node_modules`, are recreated by `npm ci`, and are not tracked source artifacts.
- CI: `.github/workflows/quality.yml` now performs locked install, type-check, Worker-runtime tests and dry bundle on Node 22. Hosted execution remains a checkpoint gate; no live deployment command exists in CI.
- Provider/privacy proof: health response explicitly returns `providersEnabled: false`; Wrangler dry-run proves zero bindings; no request body, credential, identity or child content exists in the project.
- Next authorized task: P10-T03 only. P10-T04 and later remain locked.

## P10-T03 — Version existing Kida contracts

- Date: 2026-09-09.
- Status: Complete.
- Prior finding applied: `Contracts/Fixtures` is already the one shared iOS/Python payload source. P10-T03 reuses it directly and adds `Contracts/contract-version.json`; it does not copy payload examples into `Cloudflare/` or add fields that would alter current clients.
- Red: focused Worker test failed before execution because the shared version manifest and `src/contracts.ts` did not exist.
- Green: `npm test -- --run test/contracts.spec.ts` passes 7/7. Cases cover authoritative version, current request, strict response, intentionally lenient response, missing field, malformed top-level type, unknown field and image-size overflow.
- Cross-runtime regression: `python3 -m pytest Server/tests/test_contract_fixtures.py -q` passes 9/9 against the same fixture directory. Full iOS fixture decoding remains scheduled in P10-T09 because payload fixtures were not changed.
- Boundary: request parser accepts only JPEG/PNG, caps decoded image content at 8 MiB, validates detector shape/ranges, rejects unknown request fields and returns deterministic internal error codes. Response validation intentionally retains existing flexible numeric confidence and future-enum tolerance.
- KISS/dependency result: validators use TypeScript and Web APIs only; no schema runtime dependency was added.
- Compatibility: object-card, retrieval, sticker and legacy string-error fixture payloads remain byte-for-byte unchanged. Contract version is external metadata until the P10-T04 transport supplies version headers/stable error metadata.
- Next authorized task: P10-T04 only.

## P10-T04 — Add validation and stable error mapping

- Date: 2026-09-09.
- Status: Complete.
- Prior finding applied: schema validation from P10-T03 is invoked before the sole injected dispatch seam; transport does not duplicate contract rules.
- Red: `npm test -- --run test/gateway-boundary.spec.ts` failed because `src/gateway.ts` did not exist.
- Green: focused Worker suite passes 7/7. It proves unknown path, wrong method, wrong media type, declared overflow, malformed JSON and missing required data never call dispatch; one valid shared fixture dispatches exactly once and preserves its response.
- Stable compatibility: every response carries `Kida-Contract-Version: 1`. Errors preserve the old top-level string `error` field and add stable `code`, `retryable` and `contractVersion` fields.
- Size boundary: 12 MiB encoded HTTP body ceiling is checked from `Content-Length` before reading and checked again from actual UTF-8 bytes. The nested decoded-image ceiling remains 8 MiB.
- Provider boundary: composition root injects a disabled dispatcher; valid current requests fail with generic fallback-eligible `provider_unavailable`. No provider binding/client exists.
- Privacy: errors contain allowlisted constant messages and never echo request content or thrown-provider text. Logging remains absent until P10-T07.
- Next authorized task: P10-T05 only.

## P10-T05 — Add app/device identity seam

- Date: 2026-09-09.
- Status: Complete.
- Prior finding applied: P10-T01 retained App Attest and rejected a bundled shared secret; P10-T04 supplies one pre-dispatch seam.
- Red: focused identity suite failed because `src/identity.ts` did not exist.
- Green: `npm test -- --run test/identity.spec.ts` passes 5/5 for missing, invalid, replayed, stale and verified identity. P10-T04 boundary regression remains 7/7.
- Binding: the verifier receives bounded key/assertion/challenge/time headers plus SHA-256 of the exact HTTP body, never raw child content. Dispatch receives only a verified opaque identity ID.
- Fail closed: default Worker composition uses `disabledIdentityVerifier`; unknown verifier failures and unavailable production verification return retryable `identity_unavailable` before provider dispatch.
- Recovery policy: `Cloudflare/SECURITY.md` documents challenge, assertion, app/team/environment, expiry, monotonic counter, atomic replay and reinstall behavior. It prohibits shared-secret downgrade and instructs local fallback on verifier outage.
- Deliberate residual: challenge issuance, Apple certificate verification and durable atomic replay storage are not faked as production-complete. The protected route remains unusable in production until those capabilities are implemented with credentials/state in a separately authorized phase.
- Next authorized task: P10-T06 only.

## P10-T06 — Enforce allowlists, quotas and spend guards

- Date: 2026-09-09.
- Status: Complete.
- Prior findings applied: Cloudflare's location-local rate limiter is not treated as globally atomic, budget alerts are not treated as hard caps, and no paid/provider choice is made.
- Red: focused policy suite failed because `src/policy.ts` did not exist.
- Green: `npm test -- --run test/policy.spec.ts` passes 5/5. Three cases reject arbitrary model, voice and upstream URL selection; one proves burst plus per-identity daily enforcement; one proves global exhaustion returns a fallback-eligible stable error and zero dispatch calls.
- Ordering: contract → identity → usage guard → provider dispatch. Failed identity or policy cannot consume provider allowance or make a provider call.
- Fixed allowlist: only the source-owned `object-understanding` operation exists. Request schema rejects unknown client fields; provider/model/voice/upstream values cannot cross the transport boundary.
- Budget state: `UsageGuard` is the production port. `InMemoryUsageGuard` is test-only and documents deterministic minute/day behavior. Default deployed composition uses `disabledUsageGuard`, returns retryable `policy_unavailable`, and cannot dispatch until atomic durable state is deliberately wired.
- Spend policy and fail-closed requirements are added to `Cloudflare/SECURITY.md`.
- Next authorized task: P10-T07 only.

## P10-T07 — Add privacy-safe observability

- Date: 2026-09-09.
- Status: Complete.
- Prior findings applied: remote observability remains explicitly disabled because new Workers may otherwise enable logs by default and Cloudflare retention can reach seven days.
- Red: the two log-capture tests executed but recorded zero events because no observability boundary existed.
- Green: `npm test -- --run test/observability.spec.ts` passes 2/2. The success path records only fixed operation/outcome/status; a thrown object containing prompt, image and token values produces the same bounded provider-unavailable event and leaks none of them.
- API constraint: `SafeEventLogger.write` accepts only a closed `SafeEvent` type. Gateway never supplies request/response content, raw exceptions, headers, identity evidence or identity ID. Logger exceptions are swallowed.
- Configuration: `wrangler.jsonc` still has `observability.enabled: false`; no `console` call or remote sink exists.
- Privacy/retention policy is recorded in `Cloudflare/SECURITY.md`.
- Next authorized task: P10-T08 only.

## P10-T08 — Define deployment, preview and rollback

- Date: 2026-09-09.
- Status: Complete.
- Red: `python3 -m unittest Tools.tests.test_cloudflare_configuration` produced three expected errors: provider-disabled environment variables, named dry-run scripts and deployment runbook were absent.
- Green: the focused configuration suite passes 4/4. It rejects provider enablement, AI binding names, secret placeholders, remote observability, missing dry-run commands, and missing version/authorization/rollback policy.
- Environments: local, `preview`, and `production` use explicit names/settings, `workers_dev: false`, 10 ms CPU ceiling and disabled observability. No variable, secret, AI, storage, service, image or voice binding exists; absence of provider configuration is the provider-disabled state.
- Preview dry validation: `npm run deploy:dry:preview` passes and exits without deployment. Final bundle size/binding evidence is recorded under P10-T09 after unused-code cleanup.
- Production dry validation: `npm run deploy:dry:production` passes and exits without deployment. Final bundle size/binding evidence is recorded under P10-T09.
- Runbook: `Cloudflare/DEPLOYMENT.md` defines Node/lockfile validation, pinned compatibility-date review, preview-first authorization, synthetic-data-only smoke, version ID recording, production approval and exact-version rollback. It states rollback is itself a live mutation requiring authorization.
- CI: Quality validates all three provider-disabled bundles. No live deploy command runs in CI.
- Next authorized task: P10-T09 only.

## P10-T09 — Regression and checkpoint request

- Date: 2026-09-09.
- Status: Complete technically; human checkpoint and hosted CI pending.
- Gateway tests: final `npm test` passes 28/28 in six Workers-runtime files.
- Gateway static/unused gate: `npm run typecheck` passes with strict mode plus `noUnusedLocals` and `noUnusedParameters`.
- Dependency gate: prior clean `npm ci` passed; final `npm audit --audit-level=high` reports zero vulnerabilities. Direct tool versions/licenses and the `sharp` 0.35.4 security override are recorded in `Cloudflare/DEPENDENCIES.md`; deployed code has no runtime npm dependency.
- Dry bundles: final local, preview and production commands each pass at 13.66 KiB raw/3.78 KiB gzip, print `No bindings found`, and exit without deployment. Base command explicitly uses `--env=""`, removing the earlier ambiguous-environment warning.
- Repository gates: `python3 -m unittest discover -s Tools/tests -p 'test_*.py'` passes 11/11; final tracked-secret scan passes. The new four configuration cases enforce binding-free environments, no secret placeholders, dry-run commands and authorization/rollback metadata.
- Server gate: disposable declared-requirement venv at `/private/tmp/kida-phase10.XZfrK9/venv`; Ruff `E4,E7,E9,F` passes; full pytest passes 197/197 in 15.04 seconds with 87% branch-aware `kida_server` coverage (86.78% exact) against the 80% floor.
- iOS gate: selected simulator `78DB3EAD-FAFB-4BCB-AC67-664EC8DC4B1A`; complete scheme passes 151 Swift tests and two UI journeys with zero failures and parallel testing disabled. Unsigned generic-device Debug and Release builds both pass.
- Environment-only reruns: first server run used system Python without Ruff and sandbox denied localhost, producing 29 socket failures while 168 tests passed; approved socket access plus the disposable declared toolchain passed all 197. Initial CoreSimulator lookup was also sandbox-denied and passed with approved service access. No product fix was made for these environmental failures.
- Carried diagnostics: existing Xcode run-destination, LLDB debugger-store, RealityKit simulator material, `UIRequiresFullScreen`, and Swift-concurrency warnings remain documented. Phase 10 changes no Swift source and introduced no compiler warning.
- Physical gate: not applicable. Phase 10 neither changes an iOS runtime path nor deploys/connects the Worker. Phase 9's verified physical behavior remains the current device evidence; future iOS/Cloudflare integration requires new device/network checks in Phase 11.
- Privacy/provider proof: source and configuration searches find no production `console` call, suppression, provider binding, secret, storage, dynamic upstream, provider client or live deploy. The default protected-route regression returns retryable `identity_unavailable`; provider dispatch cannot run.
- Unused/SRP proof: every production Worker source is at most 190 lines; `index.ts` is 15. A test-only provider-selection helper was removed and the in-memory quota fake moved under `test/support`. Every remaining direct dependency/config/file/symbol has source, build, test, security or runbook evidence. Vulture/Periphery were not rerun because Phase 10 changes no Python/Swift production source.
- Documentation: root readme, integration/testing/contribution guides, `APP_ARCHITECTURE.md`, Worker security/deployment/dependency records, decisions, state, tasks, evidence and summary are reconciled. The architecture guide correctly labels the Worker isolated, binding-free and not production-ready.
- Plan-versus-reality: latest Cloudflare tooling required a transitive security override; rate limiting/budget alerts could not provide atomic spend/replay state; App Attest needs later durable state/Apple verification; the plan correctly permits fail-closed ports. No task needs reopening.
- Gap disposition: Gap G gateway foundation and Gap H fail-closed boundary are technically complete. Gaps G/H remain open for Phase 11 provider/iOS/fallback work and later production identity/durable-state/deployment/privacy/spend/legacy-server proof.
- Recommended human commit: `feat: establish secure Cloudflare gateway boundary`.
- Checkpoint gate: Phase 11 remains locked until the maintainer creates and pushes that commit and its hosted Quality run is verified.
