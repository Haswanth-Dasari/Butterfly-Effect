-- Test suite 18: Partitioned event store (BY LIST on branch_id) & retire_branch
\set ON_ERROR_STOP on

DO $$
DECLARE
    v_relkind CHAR;
    v_fork_ev BIGINT;
    v_child INT;
    v_part_name TEXT;
    v_is_part BOOLEAN;
    v_plan TEXT;
BEGIN
    -- 1. event is a partitioned table
    SELECT relkind INTO v_relkind FROM pg_class WHERE relname = 'event';
    IF v_relkind <> 'p' THEN
        RAISE EXCEPTION 'FAIL: event is not partitioned (relkind=%)', v_relkind;
    END IF;
    RAISE NOTICE 'PASS: event is a partitioned table';

    -- 2. fork_branch creates a dedicated partition
    SELECT max(event_id) INTO v_fork_ev FROM event WHERE branch_id = 1;
    v_child := fork_branch(1, v_fork_ev, 'test_part_branch', 'cow');
    v_part_name := format('event_b%s', v_child);

    SELECT relispartition INTO v_is_part FROM pg_class WHERE relname = v_part_name;
    IF v_is_part IS DISTINCT FROM TRUE THEN
        RAISE EXCEPTION 'FAIL: dedicated partition % not created', v_part_name;
    END IF;
    RAISE NOTICE 'PASS: fork_branch created partition %', v_part_name;

    -- 3. Partition pruning touches only the target branch partition
    FOR v_plan IN
        EXECUTE format('EXPLAIN (COSTS OFF) SELECT count(*) FROM event WHERE branch_id = %s', v_child)
    LOOP
        IF v_plan LIKE '%event_b1%' OR v_plan LIKE '%event_default%' THEN
            RAISE EXCEPTION 'FAIL: partition pruning failed: %', v_plan;
        END IF;
    END LOOP;
    RAISE NOTICE 'PASS: partition pruning excludes other partitions';

    -- 4. Cannot retire root branch 1
    BEGIN
        PERFORM retire_branch(1);
        RAISE EXCEPTION 'FAIL: retire_branch(1) was allowed';
    EXCEPTION
        WHEN raise_exception THEN
            IF SQLERRM NOT LIKE '%cannot retire root branch 1%' THEN
                RAISE;
            END IF;
            RAISE NOTICE 'PASS: retire_branch(1) rejected';
    END;

    -- 5. retire_branch detaches and drops the child partition
    PERFORM retire_branch(v_child);
    IF to_regclass(v_part_name) IS NOT NULL THEN
        RAISE EXCEPTION 'FAIL: partition % still exists after retire_branch', v_part_name;
    END IF;
    IF EXISTS (SELECT 1 FROM branch WHERE branch_id = v_child) THEN
        RAISE EXCEPTION 'FAIL: branch % still exists after retire_branch', v_child;
    END IF;
    RAISE NOTICE 'PASS: retire_branch detached and dropped %', v_part_name;
END
$$;
