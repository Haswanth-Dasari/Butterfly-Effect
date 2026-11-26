-- Hardened typed entity_state tables with real declarative Foreign Keys per entity kind.
-- Kept alongside polymorphic entity_state so existing tests and functions remain compatible,
-- while enforcing referential integrity for typed actor/place/item state rows.

CREATE TABLE IF NOT EXISTS actor_state (
    actor_id INT NOT NULL REFERENCES actor,
    branch_id INT NOT NULL REFERENCES branch,
    valid_ticks INT4RANGE NOT NULL,
    recorded_at TIMESTAMPTZ NOT NULL DEFAULT now(),
    state JSONB NOT NULL,
    PRIMARY KEY (actor_id, branch_id, valid_ticks),
    EXCLUDE USING gist (actor_id WITH =, branch_id WITH =, valid_ticks WITH &&)
);

CREATE TABLE IF NOT EXISTS place_state (
    place_id INT NOT NULL REFERENCES place,
    branch_id INT NOT NULL REFERENCES branch,
    valid_ticks INT4RANGE NOT NULL,
    recorded_at TIMESTAMPTZ NOT NULL DEFAULT now(),
    state JSONB NOT NULL,
    PRIMARY KEY (place_id, branch_id, valid_ticks),
    EXCLUDE USING gist (place_id WITH =, branch_id WITH =, valid_ticks WITH &&)
);

CREATE TABLE IF NOT EXISTS item_state (
    item_id INT NOT NULL REFERENCES item,
    branch_id INT NOT NULL REFERENCES branch,
    valid_ticks INT4RANGE NOT NULL,
    recorded_at TIMESTAMPTZ NOT NULL DEFAULT now(),
    state JSONB NOT NULL,
    PRIMARY KEY (item_id, branch_id, valid_ticks),
    EXCLUDE USING gist (item_id WITH =, branch_id WITH =, valid_ticks WITH &&)
);
