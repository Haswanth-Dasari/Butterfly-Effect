CREATE TABLE stock (
    place_id INT NOT NULL REFERENCES place,
    item_id INT NOT NULL REFERENCES item,
    branch_id INT NOT NULL REFERENCES branch,
    qty INT NOT NULL CHECK (qty >= 0),
    price NUMERIC(10,2) NOT NULL CHECK (price >= 0),
    PRIMARY KEY (place_id, item_id, branch_id)
);

CREATE TABLE entity_state (
    entity_id INT NOT NULL,
    branch_id INT NOT NULL REFERENCES branch,
    valid_ticks INT4RANGE NOT NULL,
    recorded_at TIMESTAMPTZ NOT NULL DEFAULT now(),
    state JSONB NOT NULL,
    PRIMARY KEY (entity_id, branch_id, valid_ticks),
    EXCLUDE USING gist (entity_id WITH =, branch_id WITH =, valid_ticks WITH &&)
);

COMMENT ON COLUMN entity_state.entity_id IS 'Polymorphic entity identifier; intentionally has no foreign key.';

CREATE TABLE snapshot (
    snapshot_id SERIAL PRIMARY KEY,
    branch_id INT NOT NULL REFERENCES branch,
    tick INT NOT NULL CHECK (tick >= 0),
    last_event_id BIGINT NOT NULL,
    state JSONB NOT NULL,
    UNIQUE (branch_id, tick),
    FOREIGN KEY (branch_id, last_event_id) REFERENCES event(branch_id, event_id)
);

CREATE TABLE scheduled_effect (
    scheduled_id SERIAL PRIMARY KEY,
    branch_id INT NOT NULL REFERENCES branch,
    due_tick INT NOT NULL CHECK (due_tick >= 0),
    source_branch_id INT NOT NULL,
    source_event_id BIGINT NOT NULL,
    rule_id INT NOT NULL REFERENCES rule,
    payload JSONB NOT NULL,
    processed BOOLEAN NOT NULL DEFAULT FALSE,
    FOREIGN KEY (source_branch_id, source_event_id) REFERENCES event(branch_id, event_id)
);

CREATE OR REPLACE FUNCTION fill_scheduled_effect_source_branch()
RETURNS trigger
LANGUAGE plpgsql
AS $$
BEGIN
    IF NEW.source_branch_id IS NULL THEN
        SELECT branch_id INTO NEW.source_branch_id FROM event WHERE event_id = NEW.source_event_id;
    END IF;
    RETURN NEW;
END;
$$;

CREATE TRIGGER scheduled_effect_fill_source_branch
BEFORE INSERT ON scheduled_effect
FOR EACH ROW
EXECUTE FUNCTION fill_scheduled_effect_source_branch();
