-- Honeycomb Omega X core persistence schema.
-- Apply only to the Supabase project configured by NEXT_PUBLIC_SUPABASE_URL
-- after confirming the project identity, active status, and duplicate preflight.
-- Client reads are restricted to the single configured owner; Guard audit writes
-- are server-only through the service-role client after session authentication.

create table if not exists public.telemetry_events (
  id uuid primary key default gen_random_uuid(),
  event_id text not null,
  source text not null,
  level text not null check (level in ('info', 'warn', 'error', 'system')),
  message text not null,
  created_at timestamptz not null default now(),
  meta jsonb default '{}'::jsonb
);

create table if not exists public.positions (
  id uuid primary key default gen_random_uuid(),
  symbol text not null,
  side text not null check (side in ('LONG', 'SHORT')),
  size numeric not null,
  entry_price numeric not null,
  mark_price numeric,
  unrealized_pnl numeric,
  updated_at timestamptz not null default now(),
  source text not null
);

create table if not exists public.guard_intents (
  id uuid primary key default gen_random_uuid(),
  intent_id text not null,
  symbol text not null,
  side text not null,
  quantity numeric not null check (quantity > 0),
  order_type text,
  meta jsonb default '{}'::jsonb,
  decision text not null check (decision in ('approve', 'reject')),
  reason text,
  created_at timestamptz not null default now()
);

-- The API performs upsert(..., { onConflict: "intent_id" }). A non-unique
-- index cannot enforce this idempotency contract.
do $preflight$
begin
  if exists (
    select 1
    from public.guard_intents
    group by intent_id
    having count(*) > 1
  ) then
    raise exception 'HONEYCOMB_DUPLICATE_INTENT_IDS: resolve duplicate guard_intents.intent_id rows before applying the unique index.';
  end if;
end
$preflight$;

create unique index if not exists guard_intents_intent_id_uidx
  on public.guard_intents (intent_id);

create index if not exists telemetry_events_created_at_idx
  on public.telemetry_events (created_at desc);
create index if not exists telemetry_events_event_id_idx
  on public.telemetry_events (event_id);
create index if not exists positions_symbol_updated_at_idx
  on public.positions (symbol, updated_at desc);

alter table public.telemetry_events enable row level security;
alter table public.positions enable row level security;
alter table public.guard_intents enable row level security;

revoke all on public.telemetry_events, public.positions, public.guard_intents
  from public, anon, authenticated;

grant select on public.telemetry_events, public.positions to authenticated;

drop policy if exists telemetry_events_authenticated_read on public.telemetry_events;
create policy telemetry_events_owner_read
  on public.telemetry_events for select to authenticated
  using (lower(coalesce(auth.jwt() ->> 'email', '')) = 'sema.erdem35@gmail.com');

drop policy if exists positions_authenticated_read on public.positions;
drop policy if exists positions_owner_read on public.positions;
create policy positions_owner_read
  on public.positions for select to authenticated
  using (lower(coalesce(auth.jwt() ->> 'email', '')) = 'sema.erdem35@gmail.com');

-- No authenticated client policy or grant is created for guard_intents.
-- lib/supabase/admin.ts uses the service-role key server-side after the API
-- verifies the caller's Supabase session. Service-role access bypasses RLS.
drop policy if exists guard_intents_authenticated_read on public.guard_intents;
drop policy if exists guard_intents_authenticated_insert on public.guard_intents;
