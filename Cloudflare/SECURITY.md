# Kida gateway security boundary

## Current state

The Worker is intentionally provider-disabled and identity-disabled in production composition. Local tests inject deterministic fakes. Do not replace the verifier with a token embedded in the iOS app: an extracted shared secret is not durable app/device identity.

## Production App Attest protocol

1. Gateway issues a cryptographically random, short-lived, one-use challenge. The challenge endpoint and durable record are not enabled until replay storage is provisioned and tested.
2. iOS uses App Attest and binds its assertion to a canonical request digest plus that challenge.
3. Protected requests send `X-Kida-Key-ID`, `X-Kida-Assertion`, `X-Kida-Challenge`, and `X-Kida-Issued-At`. Never place these values in query parameters.
4. The production verifier must validate Apple’s certificate/assertion chain, Kida app/team/environment identity, request digest, challenge ownership/expiry, monotonic counter, and one-time use before returning an opaque identity ID.
5. Challenge consumption and replay/counter updates must be atomic. A process-local set, location-local rate limiter, KV eventual consistency, or log entry is insufficient.

The gateway passes only the verified opaque identity to quota/provider boundaries. Raw key IDs, assertions, challenges, device identifiers, child text and media must never enter application logs.

## Failure and recovery

- `identity_required`, `identity_invalid`, or `identity_stale`: iOS may acquire a fresh challenge and attempt one new assertion. It must not retry the same evidence indefinitely.
- `identity_replayed`: never reuse the assertion; request a fresh challenge. Repeated replay indicates abuse and should stop remote attempts.
- `identity_unavailable`: use Kida’s local fallback and retry only after backoff. Do not bypass identity or fall back to an app-bundled secret.
- Lost/reinstalled App Attest key: register a new key through the attestation flow. Never silently transfer the old identity.

Production verification, challenge issuance, durable replay state, Apple credentials and device integration require later explicit implementation/authorization. Until then, protected routes fail closed before dispatch.

## Provider and spend policy

- Public API exposes fixed operation routes only. Request contracts reject client-supplied model, voice, upstream URL, or unknown fields.
- Every protected request must pass identity, per-identity burst, per-identity daily, and global daily gates before dispatch.
- The in-memory quota fake lives under test support only. It must not be moved into deployed composition because isolates and locations do not share memory.
- Production must use atomic durable state for challenge replay and budget consumption. Cloudflare’s location-local rate-limit binding and after-the-fact budget email alerts are defense-in-depth, not the authoritative budget.
- When budget state cannot be read or updated, fail with `policy_unavailable`; never dispatch optimistically.
- Provider selection and allowances remain empty/disabled in Phase 10. Later provider phases must add fixed server-owned allowlist entries and update cost calculations before activation.

## Observability and retention

- Remote Workers observability is explicitly disabled in Phase 10 configuration. Enabling it later requires a reviewed retention/sampling decision and privacy tests.
- Application diagnostics cross only `SafeEventLogger`. Its schema contains event, fixed operation, stable outcome code and HTTP status—never arbitrary strings or objects.
- Never log request/response bodies, object labels, child questions, images, audio, identity IDs/evidence, provider prompts/outputs, headers, URLs with query data, credentials or thrown error values.
- Logger failure is swallowed so diagnostics cannot break fallback behavior. Security decisions remain enforced independently of logging.
