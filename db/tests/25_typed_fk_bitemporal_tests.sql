-- Test suite 25: Hardened typed entity_state FKs & bitemporal queries
\set ON_ERROR_STOP on

DO $$
DECLARE
    v_t1 TIMESTAMPTZ;
    v_t2 TIMESTAMPTZ;
    v_s1 JSONB;
    v_s2 JSONB;
    v_cnt INT;
BEGIN
    -- 1. Typed actor_state / place_state / item_state enforce real Foreign Keys
    BEGIN
        INSERT INTO actor_state (actor_id, branch_id, valid_ticks, state)
        VALUES (999999, 1, '[0,)'::int4range, '{"trust": 50}'::jsonb);
        RAISE EXCEPTION 'FAIL: bogus actor_id allowed in actor_state';
    EXCEPTION
        WHEN foreign_key_violation THEN
            RAISE NOTICE 'PASS: actor_state FK rejected bogus actor_id';
    END;

    BEGIN
        INSERT INTO place_state (place_id, branch_id, valid_ticks, state)
        VALUES (999999, 1, '[0,)'::int4range, '{}'::jsonb);
        RAISE EXCEPTION 'FAIL: bogus place_id allowed in place_state';
    EXCEPTION
        WHEN foreign_key_violation THEN
            RAISE NOTICE 'PASS: place_state FK rejected bogus place_id';
    END;

    -- 2. Bitemporal queries distinguish valid_ticks vs recorded_at
    v_t1 := now() - interval '1 hour';
    v_t2 := now() + interval '1 hour';

    SELECT bitemporal_entity_state(1, 1, 0, v_t1) INTO v_s1;
    IF v_s1 IS NOT NULL THEN
        RAISE EXCEPTION 'FAIL: expected NULL before recorded_at, got %', v_s1;
    END IF;

    SELECT bitemporal_entity_state(1, 1, 0, v_t2) INTO v_s2;
    IF v_s2 IS NULL THEN
        RAISE EXCEPTION 'FAIL: expected entity_state at valid_tick=0 and as_of=v_t2';
    END IF;

    SELECT count(*) INTO v_cnt FROM village_belief_as_of(1, 0, v_t2);
    IF v_cnt < 1 THEN
        RAISE EXCEPTION 'FAIL: village_belief_as_of returned 0 rows';
    END IF;
    RAISE NOTICE 'PASS: bitemporal queries work across valid_ticks and recorded_at';
END
$$;
