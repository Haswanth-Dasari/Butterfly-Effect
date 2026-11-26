# Butterfly Effect

> A living village where every action leaves a trace. A DBMS course project.

You arrive in **Alderbrook**, a village of about thirty villagers, and do ordinary things: buy bread, lend a coin, steal a loaf, spread a rumor. The village quietly reacts, and days later something happens that you never saw coming. Then you can ask the village one question — **"Why did this happen?"** — and it walks you back, step by step, to the small thing you did.

The game is only the story on top. **PostgreSQL is the engine and the source of truth**: an append-only, hash-chained event store, a causal graph queried with recursive CTEs, rules stored as data, row-level security, branching timelines, time travel, and full recovery from the event log.

## New: story mode, *Who Burned the Mill?*

You are Rowan, a mill helper with a burned past. Three quiet days, then the mill burns and the miller is dead, and everything points at you. Investigate with three actions a day; the village is a real database that remembers every choice. Choose your temperament, and choose **Bold** (no hints) or **Guided** (a Compass that tells you whether you are getting closer, never who). The **Almanac** (press H) explains every rule. This release is the **complete story**, all twelve days: the quiet days, the fire, the arrival of the law, a villain who chooses a victim at night depending on what you did, the well, the Moot, twelve endings and a Reckoning that shows what you never saw, with a cold open, a first-day coach, a countdown to the Reeve's arrival, an end-of-day hook and on-map reactions; see `docs/story/` for the full story bible and `docs/story/02_slice_as_built.md` for how it runs on the engine.

![Story mode](docs/screenshots/s03_day1.png)

![The village](docs/screenshots/02_village.png)

| Ask Why (Chronicle) | Look Back + Parallel villages |
|---|---|
| ![](docs/screenshots/07_chronicle_ask_why.png) | ![](docs/screenshots/08_look_back.png) |

## Quick start

### Option A — full game with PostgreSQL

Requirements: PostgreSQL 16+, Node.js 20+.

```powershell
# Windows PowerShell
$env:PGPASSWORD = "your_postgres_password"
powershell -ExecutionPolicy Bypass -File scripts/setup.ps1
cd backend; npm start          # http://localhost:4000
```
```bash
# Linux / macOS / WSL
PGPASSWORD=... ./scripts/setup.sh
cd backend && npm start
```
No local PostgreSQL? `docker compose up -d db`, then `cd backend && cp .env.example .env && npm install && npm start`.

### Option B — UI demo without a database

```bash
cd backend && npm install && npm run mock      # http://localhost:4100
```
An in-memory server that speaks the same API (simplified rules) so you can try or present the interface anywhere. It is **not** the game engine; the real logic is in `db/`.

## What is where

| Folder | Contents |
|---|---|
| `db/schema`, `db/procedures`, `db/views`, `db/security`, `db/seed` | The database: DDL, engine, views, roles and RLS, seed village |
| `db/tests` | 26 SQL test suites (`scripts/run_tests.ps1` / `.sh` run each on a fresh database) |
| `db/demo` | Seven narrated SQL demos (first evening, ripple, Ask Why, parallel villages, tamper, rebuild) |
| `backend/` | Node/Express API + WebSocket relay (`npm start`), plus `dev/mock-server.mjs` |
| `frontend/` | Plain-JS single-page UI with an SVG village map (no build step) |
| `experiments/` | Eight experiments with scripts, raw CSVs and logs |
| `docs/` | Report (`docs/report`), slides (`docs/slides`), ER diagram and normalization proof (`docs/er`), concept matrix, demo script, screenshots |

## The eight experiments

| # | Experiment | Headline result |
|---|---|---|
| 1 | Last loaf, many players | Naive read-then-write sells 900 loaves that do not exist; row locks, atomic UPDATE, optimistic and SERIALIZABLE are correct |
| 2 | Deadlock | Opposite lock order aborts 64 of 100 transfers; consistent order aborts 0 |
| 3 | Ask Why at scale | Recursive CTE vs closure table vs materialized path: read/write trade-off |
| 4 | Time travel / branching | Fork cost: replay grows with history, snapshot+delta ~40 ms, copy-on-write cheapest |
| 5 | Index impact | Engine write path 146 s → 0.19 s at 1M events |
| 6 | Tamper and peek | Hash-chain verifier catches an edited row; RLS hides unwitnessed events (tests 02, 09) |
| 7 | Crash and rebuild | Crash recovery, point-in-time recovery, and a full rebuild all reproduce the same state digest |
| 8 | Partitioning | Partition pruning and cheap retirement of a village (`experiments/partitioning`) |

## Playing

Each day you have **three actions**: gift, trade, steal, rumor, build, hire, set price, help harvest, sabotage, feast. Click **End day** and the Evening Bell tells you what changed. Use **Chronicle** to ask why, **Look back** to slide through time, **Worlds** to fork a parallel village and compare it. Play with friends by opening the same server in another browser.

## Verified status (honest notes)

- **SQL test suites (01–26):** All 26 SQL test suites (`01_constraint_tests.sql` through `26_book_experience_tests.sql`, including the second Survival scenario `frost` and book experience) were run on a freshly rebuilt and seeded PostgreSQL 18.6 database via `scripts/run_tests.ps1` and passed (`26 passed, 0 failed`).
- **Experiments:** Experiments 1–8 were run (`experiments/results/`). Experiments 3 (`-Quick`), 4 (`-Quick`), and 5 (`10000, 100000`) were re-run on the live partitioned `event` table (`*_before_partitioning.csv` preserved alongside updated CSVs).
- **Database objects:** 37 tables in `public` (+ `auth.playthrough_save`), 12 triggers (+ 1 DDL event trigger), 85 functions/procedures, 6 views, and 2 materialized views.
- **Backend and UI:** All backend and frontend JS files pass `node --check`, and the `node:test` + `supertest` integration suite (`cd backend && npm test`) passes against live PostgreSQL 18.6 (`5/5` suites). The UI includes book typography (drop caps, reader text-size control), keyboard/ARIA accessibility, `prefers-reduced-motion`, PWA manifest + offline shell (`sw.js`), `i18n.js` scaffold, and an "Under the hood" DBMS drawer (`U` key). `backend/dev/mock-server.mjs` remains a UI-only demo.
