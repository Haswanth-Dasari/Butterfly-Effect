-- Procedures with explicit transaction control (COMMIT per branch) and advisory locking.

CREATE OR REPLACE PROCEDURE batch_advance_days(
    p_branch_ids INT[],
    p_days INT DEFAULT 1
)
LANGUAGE plpgsql
AS $$
DECLARE
    v_b INT;
    v_d INT;
BEGIN
    IF p_days < 1 THEN
        RAISE EXCEPTION 'p_days must be >= 1';
    END IF;

    FOREACH v_b IN ARRAY p_branch_ids LOOP
        FOR v_d IN 1..p_days LOOP
            PERFORM pg_advisory_xact_lock(2001, v_b);
            PERFORM advance_day(v_b);
            COMMIT;
        END LOOP;
    END LOOP;
END;
$$;

CREATE OR REPLACE FUNCTION lock_advisory_demo(p_key BIGINT)
RETURNS BOOLEAN
LANGUAGE sql
AS $$
    SELECT pg_try_advisory_xact_lock(2002, p_key::INT);
$$;
