# Honeycomb Omega X — Supabase Backend Layer

Updated: 2026-12-19

## What is connected

- `lib/supabase/server.ts` + `client.ts` provide SSR-safe, fail-closed clients.
- `app/api/health` checks Auth and the required data-plane tables.
- `app/api/telemetry` reads `telemetry_events`.
- `app/api/positions` reads `positions`.
- `app/api/guard/decide` requires an authenticated user, records a durable idempotent rejection in `guard_intents`, and always rejects until an independent Guard policy engine is connected.
- `lib/supabase/admin.ts` is server-only and uses the service-role key exclusively for the Guard audit write.

## Required Supabase tables

The production project must be verified before applying the migration. The migration file is additive and idempotent for table/index creation, but it deliberately stops if existing `guard_intents.intent_id` values contain duplicates.

The minimum contract for Guard idempotency is:

```sql
create table if not exists public.guard_intents (
  id uuid primary key default gen_random_uuid(),
  intent_id text not null,
  symbol text not null,
  side text not null check (side in ('BUY','SELL')),
  quantity numeric not null check (quantity > 0),
  order_type text,
  meta jsonb default '{}'::jsonb,
  decision text not null check (decision in ('approve','reject')),
  reason text,
  created_at timestamptz not null default now()
);

create unique index if not exists guard_intents_intent_id_uidx
  on public.guard_intents (intent_id);
```

The API uses `upsert(..., { onConflict: "intent_id", ignoreDuplicates: true })`; the unique index is required for PostgreSQL conflict handling and durable idempotency.

## Row-level security

- RLS is enabled on `telemetry_events`, `positions`, and `guard_intents`.
- Authenticated reads of telemetry and positions are restricted to the owner email `sema.erdem35@gmail.com`.
- No authenticated client grant or policy is created for `guard_intents`.
- Guard audit writes use the server-only service-role client only after `app/api/guard/decide` validates the Supabase user session.
- The service-role key bypasses RLS and must never be imported into browser code.

## Server configuration

Set these in Vercel or local `.env.local`:

- `NEXT_PUBLIC_SUPABASE_URL`
- `NEXT_PUBLIC_SUPABASE_PUBLISHABLE_KEY`
- `SUPABASE_SERVICE_ROLE_KEY` — server-only; never prefix with `NEXT_PUBLIC_`, never expose to a browser, and never commit a value.

The Guard endpoint requires a valid Supabase user session. If the audit write fails, the endpoint returns `503` and still does not approve the intent.

## Design invariants

- No fabricated telemetry, positions, or PnL.
- Guard always rejects until a real independent policy engine is attached.
- Guard audit writes are idempotent by `intent_id`; duplicate submissions do not overwrite the original audit row.
- RLS remains enabled; server-role credentials are used only in server-side code.
- No live order is submitted by this endpoint.
- All secrets live only in Vercel / Supabase dashboard.
