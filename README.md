# Honeycomb Omega X — Quant Control Plane

[![CI](https://github.com/Erdemhasates35/honeycomb-omega-x/actions/workflows/417268337/badge.svg?branch=main)](https://github.com/Erdemhasates35/honeycomb-omega-x/actions/workflows/417268337)
[![Sponsors](https://img.shields.io/badge/Sponsors-GitHub-pink)](https://github.com/sponsors/Erdemhasates35)

**Production control-plane UI:** https://honeycomb-omega-x.vercel.app/

Honeycomb Omega X is a deployed Next.js control-plane UI with live Binance USDⓈ-M and Bitget USDT-Futures public market-data adapters plus an authenticated, read-only Binance account adapter. It is **not yet an autonomous or live order-execution system**.

## Verified integration boundary

- `GET /api/market` reads live Binance USDⓈ-M and Bitget USDT-Futures prices for BTCUSDT, ETHUSDT, SOLUSDT, BNBUSDT and XRPUSDT.
- `GET /api/exchange/binance/account` is a server-side signed, read-only integration for USDⓈ-M balances and open positions. It requires a Supabase-authenticated session and server-side Binance credentials.
- The account adapter calls only Binance GET endpoints. It does not place, amend or cancel orders.
- Bitget is currently connected for public futures market data only; private Bitget account access is not configured.
- Dashboard refreshes live service snapshots every 10 seconds.
- Trade and command-bar actions remain disabled.
- The Supabase telemetry and positions APIs require the migration in `supabase/migrations/`; the migration file is committed but has not been applied to the configured production project.
- No telemetry, positions, PnL, latency, fill ratio or agent status are fabricated.
- Exchange credentials are never returned to the browser.

## Sponsorship & Support

Support the development of verifiable exchange telemetry and guarded execution infrastructure through [GitHub Sponsors](https://github.com/sponsors/Erdemhasates35).

## Required production environment

Vercel Production variables:

- `NEXT_PUBLIC_SUPABASE_URL`
- `NEXT_PUBLIC_SUPABASE_PUBLISHABLE_KEY`
- `BINANCE_API_KEY`
- `BINANCE_SECRET_KEY`

The Binance API key needs USDⓈ-M Futures read permission. No trading permission is used by the account telemetry adapter.

## Supabase schema

Apply the idempotent migration:

`supabase/migrations/20261119000000_honeycomb_core_tables.sql`

It creates `telemetry_events`, `positions`, and `guard_intents`, indexes, grants and authenticated RLS policies. The production migration remains pending until the configured Supabase project is active and the idempotency/RLS contract is verified.

## UI modules

- Dashboard and service connectivity
- Trade desk (disabled until Guard and Executor APIs exist)
- Positions (Supabase-backed after schema migration; Binance read-only account snapshot is shown separately)
- Signals and net-edge reference
- Risk policy reference (not active policy state)
- Scout / Cartographer / Judge / Guard / Executor role topology (not connected)
- Execution boundary and release requirements
- Self-healing governance reference
- Event log connection state
- Admin/integration inventory without browser-side secrets
- Deployment/configuration status

## Local development

Requires Node.js 20.9+ and Next.js 15.5.29 as pinned in `package.json`.

    npm install
    npm run typecheck
    npm run build
    npm run dev

The repository currently has no committed package-lock.json. Dependency reproducibility is therefore not certified until a lockfile is generated, reviewed and committed.

## Remaining work before live execution

1. Restore the configured Supabase project and verify the existing schema before applying migrations.
2. Add a unique constraint/index for `guard_intents.intent_id`; the API uses `upsert(..., { onConflict: "intent_id" })`.
3. Complete Supabase sign-in and operator authorization for private exchange views.
4. Implement an independent Guard policy service and authenticated Executor service.
5. Add short-lived, intent-bound approvals and replay protection.
6. Reconcile venue acknowledgements, partial fills, cancellations and final positions.
7. Persist source identity, event ID, timestamp and freshness for every telemetry record.
8. Complete authenticated end-to-end tests before enabling any order command.

**No live trading, profitability, 24/7 availability or autonomous operation is claimed by this repository.**
