-- Derived from event_cause and maintained by a trigger.
-- Stored explicitly because event is immutable.
-- No secondary indexes on purpose (the benchmark checkpoint adds them).

CREATE TABLE causal_closure (
    ancestor_branch_id INT NOT NULL,
    ancestor_id BIGINT NOT NULL,
    descendant_branch_id INT NOT NULL,
    descendant_id BIGINT NOT NULL,
    depth INT NOT NULL CHECK (depth >= 0),
    PRIMARY KEY (ancestor_id, descendant_id),
    FOREIGN KEY (ancestor_branch_id, ancestor_id) REFERENCES event(branch_id, event_id),
    FOREIGN KEY (descendant_branch_id, descendant_id) REFERENCES event(branch_id, event_id)
);

CREATE TABLE causal_path (
    branch_id INT NOT NULL,
    event_id BIGINT PRIMARY KEY,
    path TEXT NOT NULL,
    FOREIGN KEY (branch_id, event_id) REFERENCES event(branch_id, event_id)
);

CREATE OR REPLACE FUNCTION fill_causal_closure_branches()
RETURNS trigger
LANGUAGE plpgsql
AS $$
BEGIN
    IF NEW.ancestor_branch_id IS NULL THEN
        SELECT branch_id INTO NEW.ancestor_branch_id FROM event WHERE event_id = NEW.ancestor_id;
    END IF;
    IF NEW.descendant_branch_id IS NULL THEN
        SELECT branch_id INTO NEW.descendant_branch_id FROM event WHERE event_id = NEW.descendant_id;
    END IF;
    RETURN NEW;
END;
$$;

CREATE TRIGGER causal_closure_fill_branches
BEFORE INSERT ON causal_closure
FOR EACH ROW
EXECUTE FUNCTION fill_causal_closure_branches();

CREATE OR REPLACE FUNCTION fill_causal_path_branch()
RETURNS trigger
LANGUAGE plpgsql
AS $$
BEGIN
    IF NEW.branch_id IS NULL THEN
        SELECT branch_id INTO NEW.branch_id FROM event WHERE event_id = NEW.event_id;
    END IF;
    RETURN NEW;
END;
$$;

CREATE TRIGGER causal_path_fill_branch
BEFORE INSERT ON causal_path
FOR EACH ROW
EXECUTE FUNCTION fill_causal_path_branch();
