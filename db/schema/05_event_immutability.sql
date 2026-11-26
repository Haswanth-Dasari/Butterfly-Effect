-- The superuser bypasses REVOKE but not triggers; REVOKE is demonstrated later with a player role.
CREATE FUNCTION forbid_event_change()
RETURNS trigger
LANGUAGE plpgsql
AS $$
BEGIN
    RAISE EXCEPTION 'events are immutable';
END;
$$;

CREATE TRIGGER event_immutable
BEFORE UPDATE OR DELETE ON event
FOR EACH ROW
EXECUTE FUNCTION forbid_event_change();

-- Partitioned tables do not support statement-level TRUNCATE triggers on the parent;
-- attach the truncate guard to every leaf partition instead.
CREATE TRIGGER event_no_truncate_b1
BEFORE TRUNCATE ON event_b1
FOR EACH STATEMENT
EXECUTE FUNCTION forbid_event_change();

CREATE TRIGGER event_no_truncate_default
BEFORE TRUNCATE ON event_default
FOR EACH STATEMENT
EXECUTE FUNCTION forbid_event_change();

REVOKE UPDATE, DELETE, TRUNCATE ON event FROM PUBLIC;
REVOKE UPDATE, DELETE, TRUNCATE ON event_b1 FROM PUBLIC;
REVOKE UPDATE, DELETE, TRUNCATE ON event_default FROM PUBLIC;
