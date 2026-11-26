CREATE TABLE place (
    place_id SERIAL PRIMARY KEY,
    name TEXT NOT NULL,
    kind TEXT NOT NULL,
    x DOUBLE PRECISION NOT NULL,
    y DOUBLE PRECISION NOT NULL
);

CREATE TABLE home (
    home_id SERIAL PRIMARY KEY,
    place_id INT NOT NULL UNIQUE REFERENCES place,
    family_name TEXT NOT NULL
);

CREATE TABLE actor (
    actor_id SERIAL PRIMARY KEY,
    name TEXT NOT NULL,
    kind TEXT NOT NULL CHECK (kind IN ('villager', 'player')),
    job TEXT,
    home_id INT REFERENCES home
);

CREATE TABLE item (
    item_id SERIAL PRIMARY KEY,
    name TEXT NOT NULL UNIQUE
);

CREATE INDEX actor_name_trgm_idx ON actor USING GIN (name gin_trgm_ops);

CREATE TABLE relationship (
    actor_a INT NOT NULL REFERENCES actor,
    actor_b INT NOT NULL REFERENCES actor,
    kind TEXT NOT NULL CHECK (kind IN ('kin', 'friend', 'neighbor', 'guild', 'rival')),
    strength INT NOT NULL DEFAULT 1 CHECK (strength BETWEEN 1 AND 5),
    PRIMARY KEY (actor_a, actor_b),
    CHECK (actor_a <> actor_b)
);
