-- Test suite 26: Book experience (bookshelf, chapters, 2nd scenario frost, journal, character sheet, NPC memory, turn-back, validator)
\set ON_ERROR_STOP on
\ir ../seed/05_story_mystery.sql
\ir ../seed/05_story_frost.sql

DO $$
DECLARE
    v_sc_cnt INT;
    v_ch_cnt INT;
    v_pt JSONB;
    v_b INT;
    v_a INT;
    v_res JSONB;
    v_j_cnt INT;
    v_sheet JSONB;
    v_mem_cnt INT;
    v_ed JSONB;
    v_ed_cnt INT;
    v_err_cnt INT;
BEGIN
    -- 1. Bookshelf lists both mystery and frost
    SELECT count(*) INTO v_sc_cnt FROM story_bookshelf();
    IF v_sc_cnt < 2 THEN
        RAISE EXCEPTION 'FAIL: expected >= 2 scenarios in bookshelf, got %', v_sc_cnt;
    END IF;
    RAISE NOTICE 'PASS: bookshelf lists % scenarios', v_sc_cnt;

    -- 2. Chapters for frost
    SELECT count(*) INTO v_ch_cnt FROM story_chapters('frost');
    IF v_ch_cnt <> 3 THEN
        RAISE EXCEPTION 'FAIL: expected 3 chapters for frost, got %', v_ch_cnt;
    END IF;
    RAISE NOTICE 'PASS: frost has 3 chapter cards';

    -- 3. Play frost scenario, make a choice, inspect journal, character sheet, NPC memory
    v_pt := start_playthrough('frost', 'kind', true, 'they');
    v_b := (v_pt->>'branch_id')::int;
    v_a := (v_pt->>'actor_id')::int;

    v_res := story_choose(v_b, v_a, 'fr_d1_mill', 'haul');
    SELECT count(*) INTO v_j_cnt FROM story_journal_entries(v_b, v_a);
    IF v_j_cnt < 2 THEN
        RAISE EXCEPTION 'FAIL: expected >= 2 journal entries (choice + clue), got %', v_j_cnt;
    END IF;
    RAISE NOTICE 'PASS: journal recorded % entries', v_j_cnt;

    v_sheet := story_character_sheet(v_b, v_a);
    IF v_sheet->>'trait' <> 'kind' OR v_sheet->>'scenario_key' <> 'frost' THEN
        RAISE EXCEPTION 'FAIL: unexpected character sheet %', v_sheet;
    END IF;
    RAISE NOTICE 'PASS: character sheet returned trait & state';

    SELECT count(*) INTO v_mem_cnt FROM npc_memory(v_b, v_a);
    IF v_mem_cnt < 1 THEN
        RAISE EXCEPTION 'FAIL: npc_memory returned 0 witnessed events';
    END IF;
    RAISE NOTICE 'PASS: npc_memory returned % witnessed event(s)', v_mem_cnt;

    -- 4. Turn back to page 0 and list editions
    v_ed := story_turn_back(v_b, 0, 'Frost Edition B');
    SELECT count(*) INTO v_ed_cnt FROM story_editions(v_b);
    IF v_ed_cnt < 2 THEN
        RAISE EXCEPTION 'FAIL: expected >= 2 editions after story_turn_back, got %', v_ed_cnt;
    END IF;
    RAISE NOTICE 'PASS: story_turn_back created alternate edition %', v_ed->>'branch_id';

    -- 5. Scenario validator: frost is valid (0 errors), broken scenario catches errors
    SELECT count(*) INTO v_err_cnt FROM validate_scenario('frost') WHERE severity = 'error';
    IF v_err_cnt <> 0 THEN
        RAISE EXCEPTION 'FAIL: frost had % validator errors', v_err_cnt;
    END IF;

    INSERT INTO scenario (scenario_key, title, protagonist_id, slice_end_day) VALUES ('broken_sc', 'Broken', 1, 2);
    INSERT INTO clue (clue_key, scenario_key, title, kind, day, journal) VALUES ('br_c1', 'broken_sc', 'Orphan', 'observation', 1, 'No link.');
    INSERT INTO story_beat (beat_key, scenario_key, day, phase, title, body, requires_beats)
    VALUES ('br_b1', 'broken_sc', 1, 'day', 'Bad Beat', 'Body', ARRAY['missing_beat']);
    INSERT INTO story_ending (scenario_key, ending_key, title, text, flag, min_proven)
    VALUES ('broken_sc', 'br_e1', 'Impossible', 'Text', 'end_imp', 5);

    SELECT count(*) INTO v_err_cnt FROM validate_scenario('broken_sc');
    IF v_err_cnt < 4 THEN
        RAISE EXCEPTION 'FAIL: validator expected >= 4 issues on broken_sc, got %', v_err_cnt;
    END IF;
    RAISE NOTICE 'PASS: validate_scenario detected % issues on broken_sc', v_err_cnt;
END
$$;
