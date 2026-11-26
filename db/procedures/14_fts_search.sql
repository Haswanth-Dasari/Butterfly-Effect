-- Full-text search over held clues / journal + fuzzy NPC lookup via pg_trgm.

CREATE OR REPLACE FUNCTION search_journal(p_branch INT, p_query TEXT)
RETURNS TABLE (
    clue_key TEXT,
    title TEXT,
    kind TEXT,
    day INT,
    rank REAL,
    headline TEXT
)
LANGUAGE sql
STABLE
AS $$
    WITH held AS (
        SELECT jsonb_object_keys(es.state->'clues') AS clue_key
        FROM playthrough p
        JOIN scenario s ON s.scenario_key = p.scenario_key
        JOIN entity_state es
          ON es.entity_id = s.protagonist_id
         AND es.branch_id = p.branch_id
         AND upper_inf(es.valid_ticks)
        WHERE p.branch_id = p_branch
    ),
    q AS (
        SELECT websearch_to_tsquery('english', p_query) AS tsq
    )
    SELECT
        c.clue_key,
        c.title,
        c.kind,
        c.day,
        ts_rank_cd(c.search_vec, q.tsq) AS rank,
        ts_headline('english', c.journal, q.tsq, 'StartSel=**, StopSel=**, MaxWords=24, MinWords=8') AS headline
    FROM clue c
    JOIN held h ON h.clue_key = c.clue_key
    CROSS JOIN q
    WHERE c.search_vec @@ q.tsq
    ORDER BY rank DESC, c.day ASC, c.clue_key ASC;
$$;

CREATE OR REPLACE FUNCTION search_actors_fuzzy(p_query TEXT, p_limit INT DEFAULT 10)
RETURNS TABLE (
    actor_id INT,
    name TEXT,
    kind TEXT,
    job TEXT,
    sim REAL
)
LANGUAGE sql
STABLE
AS $$
    SELECT
        a.actor_id,
        a.name,
        a.kind,
        a.job,
        similarity(a.name, p_query) AS sim
    FROM actor a
    WHERE a.name % p_query
       OR a.name ILIKE '%' || p_query || '%'
    ORDER BY sim DESC, a.name ASC
    LIMIT GREATEST(1, LEAST(p_limit, 50));
$$;
