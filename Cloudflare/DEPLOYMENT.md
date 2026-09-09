# Cloudflare gateway deployment and rollback

## Safety state

Every environment is provider-disabled. No AI, image, voice, storage, identity, quota-state or secret binding exists. Preview and production protected requests therefore fail closed. Phase 10 authorizes local tests and dry runs only; any real preview/production deployment requires separate explicit authorization from the maintainer.

## Reproducible validation

Use Node 22 LTS and the committed npm lockfile:

```sh
npm ci
npm run typecheck
npm test
npm run deploy:dry
npm run deploy:dry:preview
npm run deploy:dry:production
```

These commands must report no binding. Provider-disabled state is represented by the complete absence of provider configuration, not by an unused feature flag. Never substitute a live deploy while validating this phase.

## Compatibility-date policy

`compatibility_date` is pinned in `wrangler.jsonc`. Review it at least quarterly and before a provider migration. Change it alone or in a narrowly scoped checkpoint, rerun all gateway tests and all three dry bundles, and record behavior changes in phase evidence. Do not auto-advance it in dependency automation.

## Authorized deployment procedure

Only after explicit authorization:

1. Reconfirm branch/checkpoint, account, environment and provider-disabled configuration.
2. Run the complete validation above and secret scan.
3. Deploy preview first with `wrangler deploy --env preview`; record command time, commit SHA and returned version ID.
4. Exercise synthetic data only. Do not send a real child image, question, voice or identity value.
5. Obtain separate production approval. Deploy with `wrangler deploy --env production`; record commit SHA and version ID.
6. Verify health and fail-closed protected-route behavior. Stop if any binding/provider is unexpectedly enabled.

## Rollback

Keep the immediately previous healthy version ID in the release record. On unexpected behavior, stop traffic/provider enablement and use Cloudflare version rollback for the exact environment and recorded version ID. Rollback itself is a live mutation and requires explicit authorization. After rollback, verify health, provider-disabled state and stable fallback errors, then document cause and corrective action.

If Phase 10 is not deployed, rollback is a normal Git revert of the `Cloudflare/` project and its CI hook together; existing iOS/Python behavior is independent.
