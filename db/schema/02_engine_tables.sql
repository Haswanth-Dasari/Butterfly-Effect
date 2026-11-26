CREATE TABLE action_type (
    action_type TEXT PRIMARY KEY,
    description TEXT NOT NULL
);

CREATE TABLE rule (
    rule_id SERIAL PRIMARY KEY,
    trigger_action_type TEXT NOT NULL REFERENCES action_type,
    condition TEXT,
    effect_template TEXT NOT NULL,
    narrative_template TEXT,
    delay_ticks INT NOT NULL DEFAULT 0 CHECK (delay_ticks >= 0),
    is_active BOOLEAN NOT NULL DEFAULT TRUE
);

CREATE TABLE branch (
    branch_id SERIAL PRIMARY KEY,
    name TEXT NOT NULL,
    parent_id INT REFERENCES branch,
    fork_event BIGINT
);

CREATE TABLE event (
    event_id BIGINT GENERATED ALWAYS AS IDENTITY,
    branch_id INT NOT NULL REFERENCES branch,
    tick INT NOT NULL CHECK (tick >= 0),
    actor_id INT REFERENCES actor,
    action_type TEXT NOT NULL REFERENCES action_type,
    payload JSONB NOT NULL,
    prev_hash BYTEA,
    hash BYTEA NOT NULL,
    PRIMARY KEY (branch_id, event_id)
) PARTITION BY LIST (branch_id);

DO $$
DECLARE
    v_i INT;
BEGIN
    FOR v_i IN 1..24 LOOP
        EXECUTE format('CREATE TABLE event_b%s PARTITION OF event FOR VALUES IN (%s)', v_i, v_i);
    END LOOP;
END
$$;
CREATE TABLE event_default PARTITION OF event DEFAULT;

CREATE TABLE event_cause (
    effect_branch_id INT NOT NULL,
    effect_id BIGINT NOT NULL,
    cause_branch_id INT NOT NULL,
    cause_id BIGINT NOT NULL,
    rule_id INT REFERENCES rule,
    PRIMARY KEY (effect_id, cause_id),
    FOREIGN KEY (effect_branch_id, effect_id) REFERENCES event(branch_id, event_id),
    FOREIGN KEY (cause_branch_id, cause_id) REFERENCES event(branch_id, event_id),
    CHECK (cause_id < effect_id)
);

CREATE OR REPLACE FUNCTION fill_event_cause_branches()
RETURNS trigger
LANGUAGE plpgsql
AS $$
BEGIN
    IF NEW.effect_branch_id IS NULL THEN
        SELECT branch_id INTO NEW.effect_branch_id FROM event WHERE event_id = NEW.effect_id;
    END IF;
    IF NEW.cause_branch_id IS NULL THEN
        SELECT branch_id INTO NEW.cause_branch_id FROM event WHERE event_id = NEW.cause_id;
    END IF;
    RETURN NEW;
END;
$$;

CREATE TRIGGER event_cause_fill_branches
BEFORE INSERT ON event_cause
FOR EACH ROW
EXECUTE FUNCTION fill_event_cause_branches();

CREATE TABLE event_witness (
    branch_id INT NOT NULL,
    event_id BIGINT NOT NULL,
    actor_id INT NOT NULL REFERENCES actor,
    PRIMARY KEY (event_id, actor_id),
    FOREIGN KEY (branch_id, event_id) REFERENCES event(branch_id, event_id)
);

CREATE OR REPLACE FUNCTION fill_event_witness_branch()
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

CREATE TRIGGER event_witness_fill_branch
BEFORE INSERT ON event_witness
FOR EACH ROW
EXECUTE FUNCTION fill_event_witness_branch();
