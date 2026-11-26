-- Audit log, statement-level trigger with transition tables, and DDL event trigger.

CREATE TABLE audit_log (
    audit_id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    occurred_at TIMESTAMPTZ NOT NULL DEFAULT now(),
    actor_role TEXT NOT NULL DEFAULT current_user,
    event_kind TEXT NOT NULL CHECK (event_kind IN ('bulk_story_load', 'ddl')),
    object_type TEXT,
    object_identity TEXT,
    command_tag TEXT,
    row_count INT,
    details JSONB
);

CREATE OR REPLACE FUNCTION audit_bulk_story_load()
RETURNS trigger
LANGUAGE plpgsql
AS $$
DECLARE
    v_cnt INT;
    v_sample TEXT[];
BEGIN
    SELECT count(*), (array_agg(beat_key ORDER BY beat_key))[1:5]
    INTO v_cnt, v_sample
    FROM new_beats;

    IF v_cnt > 0 THEN
        INSERT INTO audit_log (event_kind, object_type, object_identity, command_tag, row_count, details)
        VALUES (
            'bulk_story_load',
            'table',
            'public.story_beat',
            'INSERT',
            v_cnt,
            jsonb_build_object('sample_keys', COALESCE(to_jsonb(v_sample), '[]'::jsonb))
        );
    END IF;
    RETURN NULL;
END;
$$;

CREATE TRIGGER story_beat_bulk_audit
AFTER INSERT ON story_beat
REFERENCING NEW TABLE AS new_beats
FOR EACH STATEMENT
EXECUTE FUNCTION audit_bulk_story_load();

CREATE OR REPLACE FUNCTION audit_ddl_command()
RETURNS event_trigger
LANGUAGE plpgsql
AS $$
DECLARE
    r RECORD;
BEGIN
    IF to_regclass('public.audit_log') IS NULL THEN
        RETURN;
    END IF;

    FOR r IN SELECT * FROM pg_event_trigger_ddl_commands() LOOP
        INSERT INTO audit_log (event_kind, object_type, object_identity, command_tag, details)
        VALUES (
            'ddl',
            r.object_type,
            r.object_identity,
            tg_tag,
            jsonb_build_object('schema', r.schema_name)
        );
    END LOOP;
END;
$$;

DROP EVENT TRIGGER IF EXISTS audit_ddl_events;
CREATE EVENT TRIGGER audit_ddl_events
ON ddl_command_end
EXECUTE FUNCTION audit_ddl_command();
