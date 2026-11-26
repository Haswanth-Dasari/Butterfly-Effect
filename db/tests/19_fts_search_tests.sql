-- Test suite 19: Full-text search (tsvector + GIN) and fuzzy NPC search (pg_trgm)
\set ON_ERROR_STOP on
\ir ../seed/05_story_mystery.sql

DO $$
DECLARE
    v_pt JSONB;
    v_branch INT;
    v_actor INT;
    v_cnt INT;
    v_name TEXT;
BEGIN
    -- 1. clue.search_vec is populated and indexed via GIN
    SELECT count(*) INTO v_cnt FROM clue WHERE search_vec IS NULL;
    IF v_cnt > 0 THEN
        RAISE EXCEPTION 'FAIL: % clue rows have NULL search_vec', v_cnt;
    END IF;
    RAISE NOTICE 'PASS: clue.search_vec populated for all clues';

    -- 2. Start a playthrough, give Rowan a clue, and search journal
    v_pt := start_playthrough('mystery', 'kind', true, 'they');
    v_branch := (v_pt->>'branch_id')::int;
    v_actor := (v_pt->>'actor_id')::int;
    PERFORM patch_entity_state(v_actor, v_branch, 1, jsonb_build_object('clues', jsonb_build_object('C01', true)));

    SELECT count(*) INTO v_cnt FROM search_journal(v_branch, 'walnut');
    IF v_cnt < 1 THEN
        RAISE EXCEPTION 'FAIL: search_journal did not find held clue C01';
    END IF;
    RAISE NOTICE 'PASS: search_journal returned % match(es)', v_cnt;

    -- 3. Unheld clue should not appear in search_journal
    SELECT count(*) INTO v_cnt FROM search_journal(v_branch, 'saddle');
    IF v_cnt <> 0 THEN
        RAISE EXCEPTION 'FAIL: unheld clue appeared in search_journal';
    END IF;
    RAISE NOTICE 'PASS: search_journal scopes to held clues only';

    -- 4. Fuzzy NPC name search via pg_trgm handles typos
    SELECT name INTO v_name FROM search_actors_fuzzy('Mareen', 3) LIMIT 1;
    IF v_name IS DISTINCT FROM 'Maren' THEN
        RAISE EXCEPTION 'FAIL: fuzzy search expected Maren, got %', v_name;
    END IF;
    RAISE NOTICE 'PASS: search_actors_fuzzy matched Maren for Mareen';
END
$$;
