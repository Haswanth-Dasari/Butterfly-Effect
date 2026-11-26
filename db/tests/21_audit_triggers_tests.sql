-- Test suite 21: Statement-level transition table trigger & DDL event trigger audit_log
\set ON_ERROR_STOP on

DO $$
DECLARE
    v_bulk_cnt INT;
    v_ddl_cnt INT;
BEGIN
    -- 1. Bulk insert into story_beat logs one summary row via REFERENCING NEW TABLE AS new_beats
    INSERT INTO scenario (scenario_key, title, protagonist_id, slice_end_day)
    VALUES ('test_audit_scen', 'Audit Test', 1, 3);

    INSERT INTO story_beat (beat_key, scenario_key, day, phase, title, body)
    VALUES
        ('ta_b1', 'test_audit_scen', 1, 'morning', 'Beat 1', 'Body 1'),
        ('ta_b2', 'test_audit_scen', 1, 'day', 'Beat 2', 'Body 2');

    SELECT row_count INTO v_bulk_cnt
    FROM audit_log
    WHERE event_kind = 'bulk_story_load'
    ORDER BY audit_id DESC
    LIMIT 1;

    IF v_bulk_cnt <> 2 THEN
        RAISE EXCEPTION 'FAIL: expected bulk_story_load row_count=2, got %', v_bulk_cnt;
    END IF;
    RAISE NOTICE 'PASS: statement-level transition table trigger logged row_count=2';

    -- 2. DDL event trigger logs CREATE TABLE
    CREATE TEMP TABLE tmp_audit_ddl_check (id INT);
    DROP TABLE tmp_audit_ddl_check;

    SELECT count(*) INTO v_ddl_cnt
    FROM audit_log
    WHERE event_kind = 'ddl' AND command_tag = 'CREATE TABLE';

    IF v_ddl_cnt < 1 THEN
        RAISE EXCEPTION 'FAIL: DDL event trigger did not record CREATE TABLE';
    END IF;
    RAISE NOTICE 'PASS: DDL event trigger recorded CREATE TABLE';
END
$$;
