# Cloudflare gateway dependency record

Resolved by `package-lock.json` on 2026-09-09. The deployed Worker has no runtime npm dependency. All direct packages are development/test/build tools.

| Package | Locked version | License | Purpose |
|---|---:|---|---|
| `@cloudflare/vitest-plugin` | 1.1.6 | MIT | Execute Vitest inside the local Workers runtime |
| `vitest` | 4.1.11 | MIT | Test runner and assertions |
| `typescript` | 7.0.2 | Apache-2.0 | Strict/no-unused static checking |
| `wrangler` | 4.130.0 | MIT OR Apache-2.0 | Cloudflare configuration and dry bundling |
| `@types/node` | 26.5.0 | MIT | Type-check the Node-hosted Vitest/Wrangler configuration |

`sharp` 0.35.4 (Apache-2.0) is a transitive Miniflare/Wrangler tool dependency forced through npm `overrides`. The first current resolution selected vulnerable 0.35.2; the override is required until the upstream dependency floor includes 0.35.4 or newer. Remove it only after `npm ci`, full Worker tests, all dry bundles and `npm audit --audit-level=high` pass without it.

Rules:

- Review license, advisories, compatibility and actual usage before adding any package.
- Prefer Web APIs and local focused code over a runtime framework for this small boundary.
- Keep exact resolution in `package-lock.json`; CI must use `npm ci`.
- Run `npm audit --audit-level=high` before every gateway checkpoint.
- Remove direct dependencies, overrides and generated configuration when their final source/test/build reference disappears.
