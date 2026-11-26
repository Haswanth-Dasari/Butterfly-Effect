-- Test suite 22: Procedures with COMMIT, advisory locks, CONCURRENTLY MV refresh & staleness
\set ON_ERROR_STOP on

-- 1. CALL batch_advance_days commits each branch/day independently (must run outside explicit tx)
CALL batch_advance_days(ARRAY[1], 1);

DO $$
DECLARE
    v_tick INT;
    v_stale BOOLEAN;
    v_locked BOOLEAN;
BEGIN
    SELECT current_tick(1) INTO v_tick;
    IF v_tick < 1 THEN
        RAISE EXCEPTION 'FAIL: batch_advance_days did not advance branch 1';
    END IF;
    RAISE NOTICE 'PASS: batch_advance_days advanced branch 1 to tick %', v_tick;

    -- 2. Advisory lock demo returns true
    v_locked := lock_advisory_demo(42);
    IF v_locked IS DISTINCT FROM TRUE THEN
        RAISE EXCEPTION 'FAIL: lock_advisory_demo returned %', v_locked;
    END IF;
    RAISE NOTICE 'PASS: lock_advisory_demo acquired advisory lock';

    -- 3. Before refresh, mv_staleness reports stale
    SELECT bool_or(is_stale) INTO v_stale FROM mv_staleness();
    IF v_stale IS NOT TRUE THEN
        RAISE EXCEPTION 'FAIL: expected mv_staleness to report stale before refresh';
    END IF;
    RAISE NOTICE 'PASS: mv_staleness detected stale materialized views';
END
$$;

-- 4. refresh_daily_views() uses CONCURRENTLY (cannot run inside a transaction block with prior reads)
SELECT refresh_daily_views();

DO $$
DECLARE
    v_stale BOOLEAN;
BEGIN
    SELECT bool_or(is_stale) INTO v_stale FROM mv_staleness();
    IF v_stale IS DISTINCT FROM FALSE THEN
        RAISE EXCEPTION 'FAIL: expected mv_staleness to report fresh after refresh_daily_views';
    END IF;
    RAISE NOTICE 'PASS: refresh_daily_views refreshed CONCURRENTLY and cleared staleness';
END
$$;
