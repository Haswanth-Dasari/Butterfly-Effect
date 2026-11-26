-- Test suite 20: Rumour propagation recursive graph query & cycle protection
\set ON_ERROR_STOP on

DO $$
DECLARE
    v_maren INT;
    v_tobin INT;
    v_reached INT;
    v_ev BIGINT;
    v_wit INT;
BEGIN
    SELECT actor_id INTO v_maren FROM actor WHERE name = 'Maren';
    SELECT actor_id INTO v_tobin FROM actor WHERE name = 'Tobin';

    -- 1. Self-relationship must be rejected by CHECK (actor_a <> actor_b)
    BEGIN
        INSERT INTO relationship (actor_a, actor_b, kind, strength)
        VALUES (v_maren, v_maren, 'friend', 3);
        RAISE EXCEPTION 'FAIL: self-relationship was allowed';
    EXCEPTION
        WHEN check_violation THEN
            RAISE NOTICE 'PASS: self-relationship rejected';
    END;

    -- 2. Strength out of bounds (1..5) must be rejected
    BEGIN
        INSERT INTO relationship (actor_a, actor_b, kind, strength)
        VALUES (v_maren, v_tobin, 'friend', 9);
        RAISE EXCEPTION 'FAIL: invalid relationship strength was allowed';
    EXCEPTION
        WHEN check_violation THEN
            RAISE NOTICE 'PASS: invalid relationship strength rejected';
    END;

    -- 3. Recursive BFS handles cycles cleanly and respects depth limit
    SELECT count(*) INTO v_reached FROM propagate_rumor(v_maren, 3, 1);
    IF v_reached < 3 THEN
        RAISE EXCEPTION 'FAIL: propagate_rumor reached only % actors', v_reached;
    END IF;
    RAISE NOTICE 'PASS: propagate_rumor reached % actors with cycle protection', v_reached;

    -- 4. rumor action propagates witnesses through the relationship graph
    v_ev := apply_action(1, v_maren, 'rumor', jsonb_build_object('target_actor', v_tobin, 'rumor_kind', 'praise'));
    SELECT count(*) INTO v_wit FROM event_witness WHERE event_id = v_ev;
    IF v_wit <= 2 THEN
        RAISE EXCEPTION 'FAIL: rumor action did not propagate witnesses beyond actor+target (found %)', v_wit;
    END IF;
    RAISE NOTICE 'PASS: rumor action propagated to % witnesses', v_wit;
END
$$;
