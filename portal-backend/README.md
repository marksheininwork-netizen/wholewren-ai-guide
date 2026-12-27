# Private Wholewren portal
Production target is an isolated **Supabase Free** project, with a server-only private schema, Postgres adapter and Edge Function. Do not add client records to source. No keys, access hashes or real customer information belong in GitHub. The server uses 256-bit access keys, SHA-256 hashes, one-hour session tokens, server-enforced project ownership, client/admin roles, size and input validation, HTTPS, account deletion and no-store responses. Client access keys expire after 90 days; rotate and revoke old sessions if lost. Global and per-key sign-in limits avoid trusting forwarded headers.

The Worker-shaped core in worker.mjs is shared across local SQLite tests and the Supabase adapter. An earlier D1 schema remains for development tests only; do not deploy Cloudflare on a paid/overage model without separate approval. Use the SQL in supabase/schema.sql and supabase/cleanup.sql and deploy supabase/index.ts, adapter.mjs, deno.json and worker.mjs as files of the Edge Function. Its own high-entropy session authentication (not Supabase JWT) protects every non-health/non-login data route. DB URL is supplied by Supabase server environment only; no public table grants or policies. Postgres parameter binding prevents untrusted data from becoming SQL.

Before launch create an owner-only account through the authorized database administration interface (generate a cryptographically random token locally, persist hash only, deliver key to authorized owner via secure handoff). Never expose production admin access to reviewers; create a time-limited synthetic client separately and revoke it after review. Use fictional accounts for tests, not actual customer data.

Run `node tests/test_portal.mjs` for local semantics; `python tests/test_portal_live.py` for HTTPS behavior with a short-lived test admin whose key is provided privately using an environment or protected file. Live test creates and deletes only its fictional clients. Daily UTC cron removes expired sessions and rate-limit buckets. The portal provider may process network security logs; never log request bodies, bearer tokens or access keys. Confirm current hosting free limits and actual retention disclosures. No credentials are present in source.

Live test invocation (use a short-lived admin dedicated only to QA, and empty synthetic data; never point at real customer accounts):
```
WHOLEWREN_QA_ALLOW_LIVE=1 WHOLEWREN_QA_ADMIN_FILE=/path/to/private-test-only.json python tests/test_portal_live.py
```
