-- Days 9-12: the arrest, Maren's confession, the second night, the ambush, the well, the hiding place,
-- and the Moot. Endings are DATA (story_ending rows) resolved by one function (story_resolve).
\set ON_ERROR_STOP on
\ir ../seed/_seed_story.sql

CREATE FUNCTION pg_temp.ff(p_branch INT, p_days INT) RETURNS VOID LANGUAGE plpgsql AS $$
BEGIN FOR i IN 1..p_days LOOP PERFORM advance_day(p_branch); END LOOP; END $$;
CREATE FUNCTION pg_temp.st(p_branch INT, p_actor INT DEFAULT 11) RETURNS JSONB LANGUAGE sql AS $$
    SELECT state FROM entity_state WHERE entity_id = p_actor AND branch_id = p_branch AND upper_inf(valid_ticks) $$;
CREATE FUNCTION pg_temp.avail(p_branch INT, p_beat TEXT) RETURNS BOOLEAN LANGUAGE sql AS $$
    SELECT story_beat_available(p_branch, 11, p_beat) $$;
CREATE FUNCTION pg_temp.new_story() RETURNS INT LANGUAGE sql AS $$
    SELECT (start_playthrough('mystery', 'kind', FALSE, 'they') ->> 'branch_id')::int $$;
CREATE FUNCTION pg_temp.clue(p_branch INT, p_clue TEXT) RETURNS VOID LANGUAGE sql AS $$
    INSERT INTO event (branch_id, tick, actor_id, action_type, payload)
    VALUES (p_branch, current_tick(p_branch), 11, 'discover', jsonb_build_object('clue', p_clue)) $$;
CREATE FUNCTION pg_temp.setst(p_branch INT, p_set JSONB) RETURNS VOID LANGUAGE sql AS $$
    INSERT INTO event (branch_id, tick, actor_id, action_type, payload)
    VALUES (p_branch, current_tick(p_branch), NULL, 'state_change', jsonb_build_object('entity_id', 11, 'set', p_set)) $$;
CREATE FUNCTION pg_temp.ending(p_branch INT) RETURNS TEXT LANGUAGE sql AS $$
    SELECT story_scene(p_branch, 11) -> 'ending' ->> 'key' $$;
CREATE FUNCTION pg_temp.victim(p_branch INT, p_night INT) RETURNS INT LANGUAGE sql AS $$
    SELECT (payload ->> 'victim')::int FROM event
    WHERE branch_id = p_branch AND action_type = 'story_event' AND payload ->> 'kind' = 'wick_night' AND (payload ->> 'night')::int = p_night $$;

-- Play a full Moot on day 12 with the given clues, state, pressed links and verdict. Returns the ending key.
CREATE FUNCTION pg_temp.moot(p_clues TEXT[], p_state JSONB, p_picks TEXT[], p_verdict TEXT) RETURNS TEXT LANGUAGE plpgsql AS $$
DECLARE b INT; c TEXT; k TEXT;
BEGIN
    b := pg_temp.new_story();
    PERFORM pg_temp.ff(b, 11);
    FOREACH c IN ARRAY p_clues LOOP PERFORM pg_temp.clue(b, c); END LOOP;
    PERFORM pg_temp.setst(b, p_state);
    PERFORM story_choose(b, 11, 'd12_reeve', 'calm');
    FOREACH k IN ARRAY p_picks LOOP PERFORM story_choose(b, 11, 'd12_present', k); END LOOP;
    PERFORM story_choose(b, 11, 'd12_verdict', p_verdict);
    RETURN pg_temp.ending(b);
END $$;

DO $$
DECLARE
    b INT; v_n INT; v_threw BOOLEAN; v_res JSONB; v_lines JSONB;
BEGIN
    -- ===== 1. Day 9: distrusted by the law, you are arrested and lose the day; the cell can be a breakthrough =====
    b := pg_temp.new_story();
    PERFORM pg_temp.ff(b, 4);
    PERFORM story_choose(b, 11, 'd5_pike', 'resist');
    PERFORM pg_temp.ff(b, 4);
    IF current_tick(b) <> 9 THEN RAISE EXCEPTION 'expected day 9'; END IF;
    IF NOT story_chose(b, 11, '_arrest:yes') THEN RAISE EXCEPTION 'Pike should have arrested you (trust < 15)'; END IF;
    IF (story_scene(b, 11)->>'actions_left')::int <> 0 THEN RAISE EXCEPTION 'an arrest costs the whole day'; END IF;
    IF NOT pg_temp.avail(b, 'd9_cell') THEN RAISE EXCEPTION 'the cell scene should be on offer'; END IF;
    PERFORM story_choose(b, 11, 'd9_cell', 'tell_all');
    IF (pg_temp.st(b)->>'trust_pike')::numeric < 30 THEN RAISE EXCEPTION 'honesty in the cell should win Pike over'; END IF;
    IF NOT EXISTS (SELECT 1 FROM jsonb_array_elements(story_board(b, 11)->'clues') c WHERE c->>'key' = 'C24') THEN RAISE EXCEPTION 'Pike''s file should be yours'; END IF;
    RAISE NOTICE 'PASS 1 arrest, and the cell as a breakthrough';

    -- ===== 2. Maren breaks only if she trusts you; unprotected, she is silenced that night =====
    b := pg_temp.new_story();
    PERFORM pg_temp.ff(b, 1);  PERFORM story_choose(b, 11, 'd2_maren', 'confide');
    PERFORM pg_temp.ff(b, 3);  PERFORM story_choose(b, 11, 'd5_pike', 'cooperate');
    PERFORM pg_temp.ff(b, 2);  PERFORM story_choose(b, 11, 'd7_maren', 'gentle');
    PERFORM pg_temp.ff(b, 2);
    IF NOT story_chose(b, 11, '_maren:breaks') OR NOT pg_temp.avail(b, 'd9_maren') THEN RAISE EXCEPTION 'Maren should be ready to break (trust >= 55)'; END IF;
    PERFORM story_choose(b, 11, 'd9_maren', 'listen');
    IF NOT EXISTS (SELECT 1 FROM jsonb_array_elements(story_board(b, 11)->'clues') c WHERE c->>'key' = 'C19') THEN RAISE EXCEPTION 'Maren''s confession should be a clue'; END IF;
    PERFORM pg_temp.ff(b, 1);
    IF pg_temp.victim(b, 9) <> 2 THEN RAISE EXCEPTION 'unprotected, Maren should be the night-9 victim, got %', pg_temp.victim(b, 9); END IF;
    IF (pg_temp.st(b, 2)->>'dead')::numeric <> 1 THEN RAISE EXCEPTION 'Maren should be dead'; END IF;
    RAISE NOTICE 'PASS 2 Maren confesses, and is silenced if you do not protect her';

    -- ===== 3. Protect Maren, and Wick (with nobody else worth the risk) turns the village on you =====
    b := pg_temp.new_story();
    PERFORM pg_temp.ff(b, 1);  PERFORM story_choose(b, 11, 'd2_maren', 'confide');
    PERFORM pg_temp.ff(b, 3);  PERFORM story_choose(b, 11, 'd5_pike', 'cooperate');
    PERFORM pg_temp.ff(b, 2);  PERFORM story_choose(b, 11, 'd7_maren', 'gentle');
    PERFORM pg_temp.ff(b, 2);
    PERFORM story_choose(b, 11, 'd9_maren', 'listen');
    PERFORM story_choose(b, 11, 'd9_protect_maren', 'watch');
    PERFORM pg_temp.ff(b, 1);
    IF pg_temp.victim(b, 9) <> 0 THEN RAISE EXCEPTION 'with Maren protected nobody is left: victim %', pg_temp.victim(b, 9); END IF;
    IF (pg_temp.st(b, 2)->>'dead') IS NOT NULL THEN RAISE EXCEPTION 'Maren must survive'; END IF;
    IF NOT story_chose(b, 11, '_night9:you') THEN RAISE EXCEPTION 'the mob should come for you'; END IF;
    RAISE NOTICE 'PASS 3 protecting Maren redirects the night onto you';

    -- ===== 4. The ambush: walk home alone while Wick is close, and you wake in the millrace =====
    b := pg_temp.new_story();
    PERFORM story_choose(b, 11, 'd1_packet', 'peek');
    PERFORM pg_temp.ff(b, 1);  PERFORM story_choose(b, 11, 'd2_night', 'watch_wellhouse');
    PERFORM pg_temp.ff(b, 1);  PERFORM story_choose(b, 11, 'd3_night', 'go_to_mill');
    PERFORM pg_temp.ff(b, 2);  PERFORM story_choose(b, 11, 'd5_pike', 'cooperate');
    PERFORM pg_temp.ff(b, 4);
    PERFORM story_choose(b, 11, 'd9_night', 'alone');
    IF (pg_temp.st(b)->>'ambush_pending')::numeric <> 1 THEN RAISE EXCEPTION 'danger is high, so walking alone should invite an ambush: %', pg_temp.st(b); END IF;
    PERFORM pg_temp.ff(b, 1);
    IF NOT EXISTS (SELECT 1 FROM event e WHERE e.branch_id = b AND e.payload ->> 'kind' = 'ambush') THEN RAISE EXCEPTION 'the ambush should have happened'; END IF;
    IF NOT EXISTS (SELECT 1 FROM jsonb_array_elements(story_board(b, 11)->'clues') c WHERE c->>'key' = 'C18') THEN RAISE EXCEPTION 'you should remember the drover''s boots'; END IF;
    IF (story_scene(b, 11)->>'actions_left')::int <> 1 THEN RAISE EXCEPTION 'the ambush should cost two actions, got %', story_scene(b, 11)->>'actions_left'; END IF;
    RAISE NOTICE 'PASS 4 the ambush costs you two actions and gives you a clue';

    -- ===== 5. The well: who holds the rope depends on whom you earned; the cache gives the proof =====
    b := pg_temp.new_story();
    PERFORM pg_temp.ff(b, 2);  PERFORM story_choose(b, 11, 'd3_page', 'read_now');
    PERFORM pg_temp.ff(b, 2);  PERFORM story_choose(b, 11, 'd5_pike', 'cooperate'); PERFORM story_choose(b, 11, 'd5_page', 'show');
    PERFORM pg_temp.ff(b, 5);
    IF current_tick(b) <> 10 THEN RAISE EXCEPTION 'expected day 10'; END IF;
    IF NOT story_chose(b, 11, '_help:pike') OR NOT pg_temp.avail(b, 'd10_descend_pike') THEN RAISE EXCEPTION 'Pike should hold the rope (trust >= 35)'; END IF;
    IF pg_temp.avail(b, 'd10_descend_alone') THEN RAISE EXCEPTION 'you are not alone, so the solo descent should be unavailable'; END IF;
    PERFORM story_choose(b, 11, 'd10_descend_pike', 'down');
    IF NOT pg_temp.avail(b, 'd10_cache') THEN RAISE EXCEPTION 'the reveal scene should follow the descent'; END IF;
    PERFORM story_choose(b, 11, 'd10_cache', 'take_all');
    IF (pg_temp.st(b)->>'has_deed')::numeric <> 1 THEN RAISE EXCEPTION 'you should be holding the Deed'; END IF;
    IF (SELECT count(*) FROM jsonb_array_elements(story_board(b, 11)->'clues') c WHERE c->>'key' IN ('C22', 'C27', 'C23')) <> 3 THEN RAISE EXCEPTION 'the cache should give three clues'; END IF;
    RAISE NOTICE 'PASS 5 the descent with Pike, and the cache';

    -- ===== 5b. Trusted by no one: you go down alone, and it costs more =====
    b := pg_temp.new_story();
    PERFORM pg_temp.ff(b, 9);
    IF NOT pg_temp.avail(b, 'd10_descend_alone') OR pg_temp.avail(b, 'd10_descend_pike') THEN RAISE EXCEPTION 'with no helpers the only way down is alone'; END IF;
    PERFORM story_choose(b, 11, 'd10_descend_alone', 'down');
    RAISE NOTICE 'PASS 5b no helper means a solo descent';

    -- ===== 6. Where you hide the evidence decides whether it survives night 11 =====
    b := pg_temp.new_story();
    PERFORM pg_temp.ff(b, 10);
    PERFORM pg_temp.setst(b, '{"has_deed":1,"has_letters":1}'::jsonb);
    PERFORM story_choose(b, 11, 'd11_hide', 'in_the_house');
    PERFORM pg_temp.ff(b, 1);
    IF (pg_temp.st(b)->>'has_deed')::numeric <> 0 THEN RAISE EXCEPTION 'evidence in the house should be stolen'; END IF;
    IF NOT EXISTS (SELECT 1 FROM event e WHERE e.branch_id = b AND e.payload ->> 'kind' = 'ransack') THEN RAISE EXCEPTION 'the house should have been ransacked'; END IF;
    b := pg_temp.new_story();
    PERFORM pg_temp.ff(b, 10);
    PERFORM pg_temp.setst(b, '{"has_deed":1,"has_letters":1}'::jsonb);
    PERFORM story_choose(b, 11, 'd11_hide', 'with_pike');
    PERFORM pg_temp.ff(b, 1);
    IF (pg_temp.st(b)->>'has_deed')::numeric <> 1 THEN RAISE EXCEPTION 'evidence with Pike should survive'; END IF;
    RAISE NOTICE 'PASS 6 hiding the evidence with a person you trust saves it';

    -- ===== 7. Wick''s offer: accepting is an ending =====
    b := pg_temp.new_story();
    PERFORM pg_temp.ff(b, 10);
    PERFORM story_choose(b, 11, 'd11_wick', 'accept');
    IF pg_temp.ending(b) <> 'wicks_heir' THEN RAISE EXCEPTION 'accepting Wick''s offer should end the story as his heir'; END IF;
    RAISE NOTICE 'PASS 7 accepting Wick''s offer';

    -- ===== 8. The Moot: endings are decided by data (verdict, proven links you pressed, evidence, allies, deaths) =====
    IF pg_temp.moot(ARRAY['C09','C05','C22','C02','C27','C24','C06'], '{"trust_pike":40,"allies":2,"has_deed":1}'::jsonb, ARRAY['motive','means','master'], 'accuse_wick') <> 'village_remembers' THEN
        RAISE EXCEPTION 'full proof, allies, evidence and at most one death should be The Village Remembers'; END IF;
    IF pg_temp.moot(ARRAY['C09','C05','C22','C02','C27','C24','C06'], '{"trust_pike":40,"allies":2,"has_deed":1,"deaths":2}'::jsonb, ARRAY['motive','means','master'], 'accuse_wick') <> 'hard_truth' THEN
        RAISE EXCEPTION 'the same proof with too many deaths should be The Hard Truth'; END IF;
    IF pg_temp.moot(ARRAY['C09','C05','C22','C02','C06'], '{"trust_pike":10}'::jsonb, ARRAY['motive','means'], 'accuse_wick') <> 'ashes_and_law' THEN
        RAISE EXCEPTION 'proving Wick but not the Reeve should be Ashes and Law'; END IF;
    IF pg_temp.moot(ARRAY[]::TEXT[], '{"trust_pike":10}'::jsonb, ARRAY['master'], 'accuse_wick') <> 'the_rope' THEN
        RAISE EXCEPTION 'naming Wick with no proof is the rope'; END IF;
    IF pg_temp.moot(ARRAY['C09','C05','C22','C02','C27','C24','C06'], '{}'::jsonb, ARRAY['motive','means','master'], 'accuse_maren') <> 'wrong_rope_maren' THEN
        RAISE EXCEPTION 'naming the wrong person should be a wrong rope'; END IF;
    IF pg_temp.moot(ARRAY[]::TEXT[], '{}'::jsonb, ARRAY['motive'], 'keep_silent') <> 'mercy' THEN RAISE EXCEPTION 'silence should be Mercy'; END IF;
    IF pg_temp.moot(ARRAY[]::TEXT[], '{}'::jsonb, ARRAY['motive'], 'flee') <> 'flight' THEN RAISE EXCEPTION 'running should be Flight'; END IF;
    RAISE NOTICE 'PASS 8 the Moot resolves every ending from data';

    -- ===== 9. Pressing a link: the village reacts according to how strong it is =====
    b := pg_temp.new_story();
    PERFORM pg_temp.ff(b, 11);
    PERFORM pg_temp.clue(b, 'C09'); PERFORM pg_temp.clue(b, 'C05'); PERFORM pg_temp.clue(b, 'C22');
    PERFORM story_choose(b, 11, 'd12_reeve', 'calm');
    v_res := story_choose(b, 11, 'd12_present', 'motive');
    IF v_res->>'result' NOT LIKE '%Founding Deed%' THEN RAISE EXCEPTION 'a Proven link should land like a hammer: %', v_res->>'result'; END IF;
    v_res := story_choose(b, 11, 'd12_present', 'master');
    IF v_res->>'result' NOT LIKE '%cannot name the proof%' THEN RAISE EXCEPTION 'an unsupported link should be laughed at: %', v_res->>'result'; END IF;
    RAISE NOTICE 'PASS 9 the crowd reacts to the strength of what you press';

    -- ===== 10. The Reckoning: only after the story ends; it includes what you never saw =====
    b := pg_temp.new_story();
    PERFORM pg_temp.ff(b, 11);
    v_threw := FALSE;
    BEGIN PERFORM story_reckoning(b, 11); EXCEPTION WHEN OTHERS THEN v_threw := (SQLERRM = 'the story is not over yet'); END;
    IF NOT v_threw THEN RAISE EXCEPTION 'the Reckoning must not be available mid-story'; END IF;
    PERFORM story_choose(b, 11, 'd12_reeve', 'calm');
    PERFORM story_choose(b, 11, 'd12_present', 'motive');
    PERFORM story_choose(b, 11, 'd12_verdict', 'flee');
    v_lines := story_reckoning(b, 11);
    IF jsonb_array_length(v_lines) < 4 THEN RAISE EXCEPTION 'the Reckoning should list the chain: %', v_lines; END IF;
    IF NOT EXISTS (SELECT 1 FROM jsonb_array_elements(v_lines) l WHERE l->>'text' LIKE 'Old Wick had whispered to Maren%') THEN
        RAISE EXCEPTION 'the Reckoning should reveal the hidden whisper that began the quarrel';
    END IF;
    RAISE NOTICE 'PASS 10 the Reckoning reveals the hidden chain once the story is over';

    -- ===== 11. The whole run is still tamper-evident =====
    SELECT count(*) INTO v_n FROM verify_event_chain(b);
    IF v_n <> 0 THEN RAISE EXCEPTION 'hash chain broken (% problems)', v_n; END IF;
    RAISE NOTICE 'PASS 11 hash chain verifies after the climax';
END $$;
