-- Schema evolution tracking table for versioned migrations (db/migrations/*.sql).
CREATE TABLE IF NOT EXISTS schema_migrations (
    version TEXT PRIMARY KEY,
    description TEXT NOT NULL,
    checksum TEXT NOT NULL,
    applied_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

CREATE OR REPLACE FUNCTION record_migration(
    p_version TEXT,
    p_description TEXT,
    p_checksum TEXT
) RETURNS VOID
LANGUAGE plpgsql
AS $$
DECLARE
    v_existing TEXT;
BEGIN
    SELECT checksum INTO v_existing
    FROM schema_migrations
    WHERE version = p_version;

    IF v_existing IS NOT NULL THEN
        IF v_existing <> p_checksum THEN
            RAISE EXCEPTION 'migration % checksum mismatch (recorded %, got %)',
                p_version, v_existing, p_checksum;
        END IF;
        RETURN;
    END IF;

    INSERT INTO schema_migrations (version, description, checksum)
    VALUES (p_version, p_description, p_checksum);
END;
$$;
