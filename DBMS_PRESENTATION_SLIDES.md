# Butterfly Effect: A Relational Event-Sourced Narrative Engine
## DBMS Project Evaluation & Presentation Guide

> **Project Presentation Document**  
> **Topic:** Advanced PostgreSQL Architecture, Event Sourcing, Causal Graph Traversal (Recursive CTEs), Temporal Modeling, and Relational Forking.  
> **Course:** Database Management Systems (DBMS)

---

## Table of Contents
1. [Slide 1: Title Slide](#slide-1-title-slide)
2. [Slide 2: The Premise — "Living Inside the Book"](#slide-2-the-premise--living-inside-the-book)
3. [Slide 3: Where Does DBMS Come In? (Why a Database?)](#slide-3-where-does-dbms-come-in-why-a-database)
4. [Slide 4: The Physical World Schema — Places & Homes](#slide-4-the-physical-world-schema--places--homes)
5. [Slide 5: The Inhabitants & Economy — Actors, Items & Stock](#slide-5-the-inhabitants--economy--actors-items--stock)
6. [Slide 6: The Story & The Reader's Role](#slide-6-the-story--the-readers-role)
7. [Slide 7: What Happens When an Action is Selected? (The Write Path)](#slide-7-what-happens-when-an-action-is-selected-the-write-path)
8. [Slide 8: Cascading Consequences — Rules Engine & Triggers](#slide-8-cascading-consequences--rules-engine--triggers)
9. [Slide 9: Ending the Day — The Evening Bell (`advance_day`)](#slide-9-ending-the-day--the-evening-bell-advance_day)
10. [Slide 10: Feature 1 — "Ask Why?" (Causal Provenance)](#slide-10-feature-1--ask-why-causal-provenance)
11. [Slide 11: Under the Hood of "Ask Why?" — Recursive CTEs](#slide-11-under-the-hood-of-ask-why--recursive-ctes)
12. [Slide 12: Feature 2 — "Parallel Villages" (Time Travel & Forking)](#slide-12-feature-2--parallel-villages-time-travel--forking)
13. [Slide 13: How Forking Actually Works Under the Hood](#slide-13-how-forking-actually-works-under-the-hood)
14. [Slide 14: Comparing Realities — `branch_diff`](#slide-14-comparing-realities--branch_diff)
15. [Slide 15: Advanced DBMS Concepts Employed (Technical Deep Dive)](#slide-15-advanced-dbms-concepts-employed-technical-deep-dive)
16. [Slide 16: Summary & Conclusion](#slide-16-summary--conclusion)
17. [Defense & Q&A Preparation for Professors](#defense--qa-preparation-for-professors)

---

### Slide 1: Title Slide
* **Slide Title:** **Butterfly Effect: A Relational Event-Sourced Narrative Engine**
* **Subtitle:** *How Advanced PostgreSQL Internals Power Emergent Storytelling, Causal Provenance, and Temporal Branching*
* **Presenters:** [Your Names / Roll Numbers]
* **Course:** Database Management Systems (DBMS)

#### Visual Layout:
* Clean, minimal cover design with a dark slate background.
* Highlighting the core DBMS pillars: *Event Sourcing*, *Recursive CTEs*, *Temporal GiST Constraints*, and *Row-Level Security (RLS)*.

#### Speaker Script:
> *"Good morning professors. Today we present 'Butterfly Effect'. At its core, this project demonstrates how advanced relational database engineering—including event sourcing, recursive graph traversals, temporal range constraints, and branch lineage—can turn a database into a living, reactive world where small player choices ripple into major systemic consequences."*

---

### Slide 2: The Premise — "Living Inside the Book"
* **Slide Goal:** Hook the professors in under 60 seconds without getting lost in game mechanics.

#### Key Points:
* **The Problem with Traditional Reading:**
  * Books are static and immutable; the reader is a passive observer with no agency.
  * Interactive storytelling systems typically rely on ad-hoc application code and tangled `if/else` logic trees.
* **Our Idea:**
  * Cast the reader *as an active protagonist* inside the narrative world of Alderbrook.
  * The reader's micro-choices (sharing a loaf of bread, stealing a coin, spreading a rumor) propagate through the village economy and social relationships.
* **The Butterfly Effect Mystery:**
  * The player is Rowan Hollis, the mill helper. In 3 days, the mill burns down and the miller is dead. Everything points to you.
  * The player has 12 days before the Reeve arrives to uncover the truth, defend themselves, and solve the murder.

#### Speaker Script:
> *"Everyone loves reading good stories, but books are static. We asked: what if reading a story meant actually living inside it? As a character in the village, every choice you make alters the economy, the relationships, and the timeline. But doing this without hardcoded game scripts requires a robust, data-driven architecture. That brings us to where the DBMS comes in."*

---

### Slide 3: Where Does DBMS Come In? (Why a Database?)
* **Slide Goal:** Explicitly justify why this project requires a Relational DBMS rather than typical application-layer variables.

#### The Architectural Challenge:
| Requirement | Why Application Memory (JS/Python) Fails | How PostgreSQL Enforces It |
| :--- | :--- | :--- |
| **ACID Causal Cascades** | Crashes mid-cascade corrupt world state | Atomic multi-table stored procedures and rollbacks |
| **Historical Provenance** | Tracking why event X happened 3 days later is brittle | Relational DAGs and recursive SQL queries |
| **Time Travel / Forking** | Cloning entire worlds in memory is $O(N)$ wasteful | Git-like branch lineage and delta snapshots |
| **Fog of Knowledge** | App filters easily leak secrets via API payloads | Kernel-enforced Row-Level Security (RLS) policies |

#### Core Takeaway:
> **"The database is not just a passive storage bucket—PostgreSQL IS the simulation engine."**

#### Speaker Script:
> *"Why did we build this inside PostgreSQL rather than regular application code? Because interactive narratives require ACID transactions for complex causal cascades, historical auditability for time travel, and strict access control for hidden secrets. Instead of writing application-layer state machines, all world rules, time advances, provenance tracking, and branching run directly inside PostgreSQL stored procedures and triggers."*

---

### Slide 4: The Physical World Schema — Places & Homes
* **Slide Goal:** Introduce the database schema incrementally, as if guiding a stranger into the village.

#### Schema Definition:
```sql
CREATE TABLE place (
    place_id SERIAL PRIMARY KEY,
    name TEXT NOT NULL,
    kind TEXT NOT NULL,          -- 'bakery', 'mill', 'inn', 'farm', 'home', 'market'
    x DOUBLE PRECISION NOT NULL,
    y DOUBLE PRECISION NOT NULL
);

CREATE TABLE home (
    home_id SERIAL PRIMARY KEY,
    place_id INT NOT NULL UNIQUE REFERENCES place,  -- Enforces 1:1 at DB level
    family_name TEXT NOT NULL
);
```

#### Relational Diagram:
```
[ place ] (1) <─────── (1:1 UNIQUE FK) ─────── [ home ] (N) <── [ actor ]
```

#### Schema Highlights:
* `place`: Stores geographic coordinates (`x, y`) and functional establishment types (`kind`).
* **Strict 1:1 Integrity:** `home.place_id` is declared `UNIQUE REFERENCES place`, guaranteeing at the schema level that no two families can ever inhabit the exact same physical home record.

#### Speaker Script:
> *"To understand how the system works, imagine stepping into the village of Alderbrook for the first time. The foundation begins with our physical schema. Every coordinate, shop, and house is stored in `place`. The `home` table enforces a strict 1-to-1 relationship with `place` using a UNIQUE foreign key constraint so no two families can share the exact same house record."*

---

### Slide 5: The Inhabitants & Economy — Actors, Items & Stock
* **Slide Goal:** Explain how dynamic state and multi-timeline commodities are isolated.

#### Schema Definition:
```sql
CREATE TABLE actor (
    actor_id SERIAL PRIMARY KEY,
    name TEXT NOT NULL,
    kind TEXT NOT NULL CHECK (kind IN ('villager', 'player')),
    job TEXT,
    home_id INT REFERENCES home
);

CREATE TABLE item (
    item_id SERIAL PRIMARY KEY,
    name TEXT NOT NULL UNIQUE
);

CREATE TABLE stock (
    place_id INT NOT NULL REFERENCES place,
    item_id INT NOT NULL REFERENCES item,
    branch_id INT NOT NULL REFERENCES branch,
    qty INT NOT NULL CHECK (qty >= 0),
    price NUMERIC(10,2) NOT NULL CHECK (price >= 0),
    PRIMARY KEY (place_id, item_id, branch_id)
);
```

#### Strategic Schema Design:
* **Composite Primary Key:** `PRIMARY KEY (place_id, item_id, branch_id)`.
  * Allows Maren’s Bakery to carry 20 loaves of bread at 1.50c in timeline A, but 10 loaves at 2.50c in parallel timeline B.
* **Integrity Invariants:** Check constraints `CHECK (qty >= 0)` and `CHECK (price >= 0)` prevent negative inventory or price corruption directly in the storage engine.

#### Speaker Script:
> *"Next, we populate the village with villagers and goods. In `actor`, villagers have occupations like baker or miller, and a player character enters as a newcomer. The economy is tracked in `stock`. Notice the composite primary key: `place_id`, `item_id`, and `branch_id`. This allows the exact same bakery shelf to have different quantities and prices across different parallel timelines, while database CHECK constraints guarantee stock and prices never drop below zero."*

---

### Slide 6: The Story & The Reader's Role
* **Slide Goal:** Connect the mystery structure to database tables and explain player action limits.

#### Narrative Schema:
* `scenario`: Holds global metadata, protagonist identity, deadline (`deadline_day = 12`), and cold open narrative.
* `case_link`: The "Chain of Seven" questions every case must answer (*Motive*, *Means*, *Opportunity*, *Weapon*, etc.).
* `clue` & `clue_link`: Clues found in the world contribute integer weights (1–3) to links until a question is **Proven**.
* `playthrough`: Maps the player character and branch to chosen traits (`kind`, `sharp`, `quiet`) and guidance settings.

#### Enforced Action Economy:
* The reader is granted a strict budget of **3 actions per day**.
* Enforced directly in SQL before any action or story choice executes:
```sql
SELECT count(*) INTO v_action_count
FROM lineage_events(p_branch, 9223372036854775807)
WHERE actor_id = p_actor
  AND tick = v_tick
  AND (action_type IN ('gift','trade','steal','rumor','build','hire','set_price','help_harvest','sabotage','feast')
       OR (action_type = 'story_choice' AND payload @> '{"cost":1}'::jsonb));

IF v_action_count >= 3 THEN
    RAISE EXCEPTION 'no actions left today';
END IF;
```

#### Speaker Script:
> *"The reader plays Rowan Hollis, the mill helper. The scenario schema manages the narrative: `case_link` holds the seven mystery questions, while `clue` records physical evidence, testimonies, and rumors. Every day, the player is granted exactly 3 actions to interact with villagers or inspect locations. This budget is strictly verified inside SQL before any event can be processed."*

---

### Slide 7: What Happens When an Action is Selected? (The Write Path)
* **Slide Goal:** Demystify how a user click turns into relational records without raw `UPDATE` queries.

#### Execution Pipeline:
```
[Player Action / UI Click]
           │
           ▼
[Stored Procedure: apply_action(...)]
           │
           ├──> Step 1: Validate Daily Action Budget (< 3 actions)
           ├──> Step 2: Append to immutable `event` table
           ├──> Step 3: Compute SHA-256 Hash Chain (prev_hash -> hash)
           ├──> Step 4: add_witnesses(...) -> Inserts to `event_witness`
           └──> Step 5: process_event_rules(...) -> Executes rule cascade
```

#### The Immutable Event Log:
```sql
CREATE TABLE event (
    event_id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    branch_id INT NOT NULL REFERENCES branch,
    tick INT NOT NULL CHECK (tick >= 0),
    actor_id INT REFERENCES actor,
    action_type TEXT NOT NULL REFERENCES action_type,
    payload JSONB NOT NULL,
    prev_hash BYTEA,
    hash BYTEA NOT NULL
);
```

#### Information Privacy via `add_witnesses`:
* Visibility is categorized as `secret`, `private`, or `public`.
* An action like `steal` is marked **secret**: only the perpetrator is added to `event_witness`.
* Due to **PostgreSQL Row-Level Security (RLS)**, other villagers physically cannot see what they did not witness!

#### Speaker Script:
> *"When a player performs an action—say, stealing bread from the bakery—what happens in the database? It calls the `apply_action` stored procedure. First, it verifies the player has actions left for today. Then, instead of just running an UPDATE on stock, it implements Event Sourcing: it appends an immutable record into the `event` table with a SHA-256 hash. Then `add_witnesses` inserts permissions into `event_witness`. Because stealing is secret, only Rowan sees it—preventing other villagers from magically knowing what happened."*

---

### Slide 8: Cascading Consequences — Rules Engine & Triggers
* **Slide Goal:** Show how actions trigger systemic ripples across tables with a clear storyboard.

#### Data-Driven Rule Table:
```sql
CREATE TABLE rule (
    rule_id SERIAL PRIMARY KEY,
    trigger_action_type TEXT NOT NULL REFERENCES action_type,
    condition TEXT,
    effect_template TEXT NOT NULL,
    narrative_template TEXT,
    delay_ticks INT NOT NULL DEFAULT 0 CHECK (delay_ticks >= 0)
);
```

#### Step-by-Step Table Storyboard:
1. **Immediate Projection (`project_event`):**
   * Action: Steal 1 bread.
   * `stock` Table at Maren's Bakery: `qty` decrements from `20` $\rightarrow$ `19`.
2. **Rule Evaluation (`process_event_rules`):**
   * System evaluates `rule` rows matching trigger action `steal`.
   * Condition detects low stock $\rightarrow$ effect template specifies `raise_price`.
   * Because `delay_ticks = 1`, the reaction cannot happen immediately.
3. **Scheduled Future Ripple:**
   * Procedure inserts a pending row into `scheduled_effect`:
   ```sql
   INSERT INTO scheduled_effect (branch_id, due_tick, source_event_id, rule_id, payload)
   VALUES (1, 2, 15, 14, '{"place_id": 2, "delta_price": 0.50}');
   ```

#### Speaker Script:
> *"How do consequences happen? We built an in-database rules engine. The `rule` table stores triggers, conditions, and templates. When `process_event_rules` fires, it checks if any rule matches the event. Immediate effects update current entity state or stock, while delayed consequences are scheduled into the `scheduled_effect` table to arrive on future days."*

---

### Slide 9: Ending the Day — The Evening Bell (`advance_day`)
* **Slide Goal:** Explain how scheduled ripples trigger and causality is etched into the database.

#### The Transactional Workflow of `advance_day(branch_id)`:
```
[advance_day(p_branch)]
         │
         ├──> 1. Insert 'day_start' event (tick = current_tick + 1)
         ├──> 2. Simulate Village Economy (produce, deliver, consume)
         ├──> 3. Lock & Process due effects from `scheduled_effect`:
         │         FOR s IN SELECT * FROM scheduled_effect
         │         WHERE due_tick <= new_tick AND NOT processed
         │         FOR UPDATE SKIP LOCKED LOOP ...
         └──> 4. Record Causality into `event_cause`:
                   INSERT INTO event_cause (effect_id, cause_id, rule_id)
                   VALUES (new_event, source_event, rule_id);
```

#### Database-Enforced Arrow of Time:
* Table definition:
```sql
CREATE TABLE event_cause (
    effect_id BIGINT NOT NULL REFERENCES event,
    cause_id BIGINT NOT NULL REFERENCES event,
    rule_id INT REFERENCES rule,
    PRIMARY KEY (effect_id, cause_id),
    CHECK (cause_id < effect_id)  -- Enforces strict DAG causality
);
```
* The check constraint `CHECK (cause_id < effect_id)` mathematically guarantees that a consequence can never precede its cause, preventing temporal causality cycles.

#### Speaker Script:
> *"When the player clicks 'End Day', the `advance_day` procedure runs inside a single atomic transaction. It advances the day counter, simulates the village economy, and queries `scheduled_effect` for effects due today. When a scheduled consequence triggers, it automatically logs a record into `event_cause`, linking the new effect to the past event that caused it. The CHECK constraint ensures cause_id is strictly less than effect_id, mathematically guaranteeing a Directed Acyclic Graph."*

---

### Slide 10: Feature 1 — "Ask Why?" (Causal Provenance)
* **Slide Goal:** Introduce Feature 1 and show the user problem it solves.

#### The Problem:
* On Day 3, the player sees an event in the square:
  * *"Tobin shouts at the baker in the market square."*
* The player asks: *"Why is Tobin angry? Did something I do cause this?"*

#### The Multi-Day Narrative Trail:
```
[Day 1] Event #15: Player stole bread at bakery
   │
   ▼ (caused via Rule #14: price hike)
[Day 2] Event #28: Baker raised bread prices to 2.50c
   │
   ▼ (caused via Rule #22: poverty dispute)
[Day 3] Event #42: Tobin cannot feed workers -> Public quarrel!
```

#### The Technical Challenge:
* How does PostgreSQL reconstruct this multi-day, multi-hop causal chain on demand?

#### Speaker Script:
> *"This brings us to Feature 1: 'Ask Why?'. Whenever something happens in the village, the player can inspect the Chronicle and ask why. The system reveals the exact chain of events that led to that moment, even if the root cause was something the player did three days ago. How does the database compute this chain?"*

---

### Slide 11: Under the Hood of "Ask Why?" — Recursive CTEs
* **Slide Goal:** Showcase the SQL recursive query that walks the graph.

#### The SQL Implementation (`why_ids_cte`):
```sql
CREATE OR REPLACE FUNCTION why_ids_cte(p_event BIGINT)
RETURNS TABLE (event_id BIGINT, depth INT)
LANGUAGE sql STABLE AS $$
    WITH RECURSIVE up AS (
        -- Anchor Member: find direct parent causes of the effect
        SELECT ec.cause_id AS event_id, 1 AS depth
        FROM event_cause ec
        WHERE ec.effect_id = p_event

        UNION ALL

        -- Recursive Member: walk up the ancestor chain
        SELECT ec.cause_id, up.depth + 1
        FROM up
        JOIN event_cause ec ON ec.effect_id = up.event_id
    )
    SELECT up.event_id, MIN(up.depth)::INT AS depth
    FROM up
    GROUP BY up.event_id
    ORDER BY depth, up.event_id;
$$;
```

#### Execution Iteration Trace:
| Iteration | Query Member | `ec.effect_id` | Result `event_id` (`cause_id`) | Depth | Meaning |
| :--- | :--- | :--- | :--- | :--- | :--- |
| **Input** | Function param | — | **42** | 0 | Tobin's Quarrel |
| **Pass 1** | Anchor member | `42` | **28** | 1 | Price Hike |
| **Pass 2** | Recursive member | `28` | **15** | 2 | Stolen Bread (Root) |
| **Pass 3** | Recursive member | `15` | *(empty set)* | — | Traversal terminates |

#### Narrative Generation:
* `ask_why(event_id)` joins the resulting IDs with `rule.narrative_template` and returns a chronological, step-by-step human explanation from root cause to final effect.

#### Speaker Script:
> *"To walk this causal tree, we implemented `why_ids_cte` using a Recursive Common Table Expression (CTE). The anchor query grabs the immediate cause from `event_cause`. The recursive query joins the previous results back onto `event_cause` to walk upward through the lineage until it hits the root event. We then join each step against the `rule` table to pull narrative templates, generating the complete explanation in milliseconds."*

---

### Slide 12: Feature 2 — "Parallel Villages" (Time Travel & Forking)
* **Slide Goal:** Introduce Feature 2 and clarify common misconceptions about how time travel works in databases.

#### The User Experience:
* A reader reaches Day 4, but took 3 moves in the fire $\rightarrow$ `smoke` kills Rowan.
* The reader opens **Worlds**, chooses **Back to day: 2**, names the village `"What if I defended myself"`, and clicks **Create parallel village**.
* The player is now at the start of Day 2 in a new branch, with all 3 actions intact, while the original Day 4 village remains preserved.

#### Common Misconception vs. Reality:
* **Misconception 1:** *"Did you duplicate the whole database?"*
  * **No.** Duplicating tables across branches is $O(N)$ storage waste.
* **Misconception 2:** *"Did you use a Materialized View?"*
  * **No.** Materialized views in PostgreSQL are read-only; players must actively execute new actions in the parallel world.
* **The Reality:** **Git-like Branch Lineage (Copy-on-Write & Delta Replay).**

#### Speaker Script:
> *"Feature 2 is Parallel Villages—our time travel mechanism. If the player makes a disastrous mistake on Day 4, they can rewind back to Day 1 and fork a new branch called 'What if'. You might wonder: did we duplicate the whole database? Or use materialized views? Materialized views are read-only and full table duplication is O(N) wasteful. Instead, we implemented a Git-like branch lineage engine directly inside PostgreSQL."*

---

### Slide 13: How Forking Actually Works Under the Hood
* **Slide Goal:** Explain delta snapshots and lineage event inheritance.

#### The Branch Table:
```sql
CREATE TABLE branch (
    branch_id SERIAL PRIMARY KEY,
    name TEXT NOT NULL,
    parent_id INT REFERENCES branch,
    fork_event BIGINT
);
```

#### The Step-by-Step Fork Mechanics:
1. **Delta Snapshot Restoration:**
   * The `snapshot` table stores serialized JSON baselines:
   ```sql
   CREATE TABLE snapshot (
       snapshot_id SERIAL PRIMARY KEY,
       branch_id INT NOT NULL REFERENCES branch,
       tick INT NOT NULL,
       last_event_id BIGINT NOT NULL REFERENCES event,
       state JSONB NOT NULL,
       UNIQUE (branch_id, tick)
   );
   ```
   * When forking, `restore_branch_state()` restores stock and entity states up to the target tick.
2. **Recursive History Inheritance (`lineage_events`):**
   * The child branch **only stores events created after the fork**!
   * Past events are queried dynamically by traversing up the `parent_id` hierarchy:
   ```sql
   CREATE FUNCTION lineage_events(p_branch INT, p_upto BIGINT)
   RETURNS SETOF event LANGUAGE sql STABLE AS $$
       WITH RECURSIVE lin AS (
           SELECT p_branch AS branch_id, p_upto AS upto
           UNION ALL
           SELECT b.parent_id, b.fork_event
           FROM lin l
           JOIN branch b ON b.branch_id = l.branch_id
           WHERE b.parent_id IS NOT NULL
       )
       SELECT e.* FROM event e
       JOIN lin l ON e.branch_id = l.branch_id AND e.event_id <= l.upto
       ORDER BY e.event_id;
   $$;
   ```

#### Speaker Script:
> *"Here is how forking works under the hood. In the `branch` table, every child branch records its `parent_id` and `fork_event`. The child branch restores a state snapshot at the fork point, and appends a `world_start` marker. Notice the efficiency: the child branch does NOT copy past history! Instead, our `lineage_events` recursive query walks up the parent lineage on the fly. When the player takes new actions in the child branch, events are tagged with the child's branch_id. Both branches remain completely independent and queryable."*

---

### Slide 14: Comparing Realities — `branch_diff`
* **Slide Goal:** Show how relational operators compare two divergent realities.

#### Relational Set Comparison via `FULL OUTER JOIN`:
```sql
CREATE FUNCTION branch_diff(p_a INT, p_b INT)
RETURNS TABLE (kind TEXT, key TEXT, a_value TEXT, b_value TEXT)
LANGUAGE sql STABLE AS $$
    WITH stock_diff AS (
        SELECT
            'stock'::TEXT AS kind,
            COALESCE(p.name, p2.name) || ' / ' || COALESCE(i.name, i2.name) AS key,
            CASE WHEN a.place_id IS NOT NULL THEN 'qty=' || a.qty || ' price=' || a.price ELSE NULL END AS a_value,
            CASE WHEN b.place_id IS NOT NULL THEN 'qty=' || b.qty || ' price=' || b.price ELSE NULL END AS b_value
        FROM (SELECT * FROM stock WHERE branch_id = p_a) a
        FULL JOIN (SELECT * FROM stock WHERE branch_id = p_b) b
          ON a.place_id = b.place_id AND a.item_id = b.item_id
        LEFT JOIN place p ON p.place_id = a.place_id
        LEFT JOIN item i ON i.item_id = a.item_id
        LEFT JOIN place p2 ON p2.place_id = b.place_id
        LEFT JOIN item i2 ON i2.item_id = b.item_id
        WHERE a.qty IS DISTINCT FROM b.qty
           OR a.price IS DISTINCT FROM b.price
    )
    SELECT * FROM stock_diff;
$$;
```

#### What the User Sees:
* Bread price in Village 1: `2.50c` vs Village 2: `1.50c`.
* Baker's mood in Village 1: `angry` vs Village 2: `content`.

#### Speaker Script:
> *"Once two parallel villages exist, how do we compare them? We built `branch_diff` using SQL FULL OUTER JOINs. It compares the `stock` and `entity_state` tables of branch A and branch B, filtering with IS DISTINCT FROM. In one query, the UI can show the user exactly how their choices in the past changed bread prices and villagers' moods across both worlds."*

---

### Slide 15: Advanced DBMS Concepts Employed (Technical Deep Dive)
* **Slide Goal:** The "Professors Love This" slide — highlight advanced PostgreSQL features.

#### 1. Bi-Temporal State Modeling with GiST Exclusion:
```sql
CREATE TABLE entity_state (
    entity_id INT NOT NULL,
    branch_id INT NOT NULL REFERENCES branch,
    valid_ticks INT4RANGE NOT NULL,
    state JSONB NOT NULL,
    PRIMARY KEY (entity_id, branch_id, valid_ticks),
    EXCLUDE USING gist (entity_id WITH =, branch_id WITH =, valid_ticks WITH &&)
);
```
* **Significance:** Uses PostgreSQL integer range intervals (`valid_ticks INT4RANGE`). The GiST exclusion constraint mathematically guarantees that no entity can have overlapping state intervals in the same branch.

#### 2. Kernel-Level Row-Level Security (RLS) for Fog of Knowledge:
```sql
ALTER TABLE event ENABLE ROW LEVEL SECURITY;

CREATE POLICY player_witnessed ON event
FOR SELECT TO player_role
USING (
    EXISTS (
        SELECT 1 FROM event_witness w
        WHERE w.event_id = event.event_id
          AND w.actor_id = NULLIF(current_setting('app.actor_id', true), '')::int
    )
);
```
* **Significance:** Players cannot cheat or inspect villain secrets by inspecting network responses or executing raw queries. The DB kernel enforces visibility.

#### 3. Cryptographic Event Integrity:
* Every event computes a SHA-256 digest: `hash = digest(prev_hash || payload, 'sha256')`.
* Function `verify_event_chain(p_branch)` walks the chain to verify that history has never been tampered with.

#### Speaker Script:
> *"To ensure academic and architectural rigor, we utilized several advanced PostgreSQL features:
> First, temporal range modeling: `entity_state` uses PostgreSQL integer ranges with GiST exclusion constraints to guarantee no villager has overlapping valid states during any tick.
> Second, Row-Level Security: the application logs in as a restricted role, and PostgreSQL RLS policies block players from inspecting events they didn't witness.
> Third, cryptographic hash chaining: every event hashes its payload and previous hash using pgcrypto, making the timeline tamper-evident.
> And fourth, deterministic state serialization for instantaneous integrity checks."*

---

### Slide 16: Summary & Conclusion
* **Slide Goal:** Deliver a strong academic recap of the system.

#### Comprehensive Architecture Matrix:
| Narrative System Need | Relational Database Solution | Academic Value |
| :--- | :--- | :--- |
| **World Geography & Housing** | Foreign Keys, Unique Constraints | Relational Data Modeling |
| **Timeline Mutation** | Event Sourcing, Append-Only Log | Auditability & Immutability |
| **Consequences & Delay** | Rules Table + `scheduled_effect` | Active Database Systems |
| **Causal Provenance ("Ask Why?")** | `WITH RECURSIVE` CTEs on DAG | Graph Traversal in SQL |
| **Time Travel / Forking** | Delta Snapshots + Recursive Lineage | Temporal Data & Multi-Tenancy |
| **Secrets & Fog of War** | Row-Level Security (RLS) | Security & Access Control |
| **State Validity** | `INT4RANGE` + GiST Exclusion | Temporal Integrity |

#### Closing Statement:
> **"Butterfly Effect demonstrates that a modern relational database is capable of acting as an entire stateful, reactive, and branching simulation engine—far beyond a simple CRUD datastore."**

#### Speaker Script:
> *"In summary, Butterfly Effect proves that a database is far more than a passive repository for web apps. By leveraging stored procedures, recursive CTEs, event sourcing, GiST exclusion constraints, and RLS, PostgreSQL acts as an active, consistent simulation engine. Thank you for your time, and we are ready for your questions."*

---

## Defense & Q&A Preparation for Professors

### Q1: "Why not use MongoDB or a Document Store for this?"
* **Answer:** *"Document stores lack multi-table atomic transactions across cascading events without massive overhead. More importantly, document databases do not support Recursive CTEs for graph traversals like `why_ids_cte`, nor do they support GiST exclusion constraints to guarantee non-overlapping temporal ranges."*

### Q2: "Doesn't time travel and branching duplicate enormous amounts of data?"
* **Answer:** *"No, because of our delta-branching design. When a child branch is created, it only restores a baseline snapshot at the fork point. Historical events are never copied—they are dynamically resolved through our recursive `lineage_events` query. Only new divergent actions are written to the child branch."*

### Q3: "Why did you put the rules engine in SQL instead of backend JavaScript/Python?"
* **Answer:** *"Putting rules in stored procedures ensures ACID atomicity. If an action triggers a price change, a quarrel, and a mood shift, either all three state changes and event links succeed together, or the entire transaction rolls back. In application code, a crash between step 2 and step 3 would corrupt the village state."*

### Q4: "How does Row-Level Security help here?"
* **Answer:** *"In our game, villagers have private plans (like the villain stealing a key at night). By setting `app.actor_id` in the database session via `SET LOCAL`, PostgreSQL RLS policies automatically filter out any events that the player's character did not witness. The backend doesn't need custom filtering logic—the database enforces information fog by design."*
