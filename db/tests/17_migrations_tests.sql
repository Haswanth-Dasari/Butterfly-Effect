-- Test suite 17: Versioned migrations (schema_migrations & record_migration)
\set ON_ERROR_STOP on

DO $$
DECLARE
    v_count INT;
BEGIN
    -- 1. Record a new migration
    PERFORM record_migration('001_v2_baseline', 'v2 baseline', 'abc123');
    SELECT count(*) INTO v_count FROM schema_migrations WHERE version = '001_v2_baseline';
    IF v_count <> 1 THEN
        RAISE EXCEPTION 'FAIL: migration not recorded';
    END IF;
    RAISE NOTICE 'PASS: migration recorded';

    -- 2. Re-recording with same checksum is idempotent
    PERFORM record_migration('001_v2_baseline', 'v2 baseline', 'abc123');
    RAISE NOTICE 'PASS: idempotent migration re-record';

    -- 3. Re-recording with different checksum must fail
    BEGIN
        PERFORM record_migration('001_v2_baseline', 'v2 baseline', 'tampered');
        RAISE EXCEPTION 'FAIL: checksum mismatch was not rejected';
    EXCEPTION
        WHEN raise_exception THEN
            IF SQLERRM NOT LIKE '%checksum mismatch%' THEN
                RAISE;
            END IF;
            RAISE NOTICE 'PASS: checksum mismatch rejected';
    END;

    -- 4. Direct duplicate PK insert must fail
    BEGIN
        INSERT INTO schema_migrations (version, description, checksum)
        VALUES ('001_v2_baseline', 'dup', 'abc123');
        RAISE EXCEPTION 'FAIL: duplicate migration version allowed';
    EXCEPTION
        WHEN unique_violation THEN
            RAISE NOTICE 'PASS: duplicate migration version rejected';
    END;
END
$$;
