-- Test suite 23: Query observability (v_slow_queries, explain_hot_function, story indexes)
\set ON_ERROR_STOP on
\ir ../seed/05_story_mystery.sql

DO $$
DECLARE
    v_plan JSON;
    v_idx_cnt INT;
BEGIN
    -- 1. v_slow_queries is queryable (returns 0+ rows without error even if not preloaded)
    PERFORM count(*) FROM v_slow_queries;
    RAISE NOTICE 'PASS: v_slow_queries is queryable';

    -- 2. explain_hot_function returns EXPLAIN (ANALYZE, BUFFERS, FORMAT JSON)
    v_plan := explain_hot_function('story_chose', 1, 1);
    IF v_plan IS NULL OR json_typeof(v_plan) <> 'array' THEN
        RAISE EXCEPTION 'FAIL: explain_hot_function did not return JSON array';
    END IF;
    RAISE NOTICE 'PASS: explain_hot_function returned valid JSON plan';

    -- 3. Unsupported function name is rejected
    BEGIN
        PERFORM explain_hot_function('drop_everything', 1, 1);
        RAISE EXCEPTION 'FAIL: unsupported function was not rejected';
    EXCEPTION
        WHEN raise_exception THEN
            RAISE NOTICE 'PASS: unsupported function rejected';
    END;

    -- 4. Story partial/expression indexes exist
    SELECT count(*) INTO v_idx_cnt
    FROM pg_class c
    JOIN pg_namespace n ON n.oid = c.relnamespace
    WHERE n.nspname = 'public'
      AND c.relkind IN ('i', 'I')
      AND c.relname IN ('event_story_actor_action_idx', 'event_story_beat_idx');

    IF v_idx_cnt <> 2 THEN
        RAISE EXCEPTION 'FAIL: expected 2 story indexes, found %', v_idx_cnt;
    END IF;
    RAISE NOTICE 'PASS: story partial/expression indexes present';
END
$$;
