-- Bitemporal query helpers: valid_ticks (story/valid time) x recorded_at (transaction time).

CREATE OR REPLACE FUNCTION bitemporal_entity_state(
    p_branch INT,
    p_entity_id INT,
    p_valid_tick INT,
    p_as_of TIMESTAMPTZ
)
RETURNS JSONB
LANGUAGE sql
STABLE
AS $$
    SELECT state
    FROM entity_state
    WHERE branch_id = p_branch
      AND entity_id = p_entity_id
      AND valid_ticks @> p_valid_tick
      AND recorded_at <= p_as_of
    ORDER BY recorded_at DESC
    LIMIT 1;
$$;

CREATE OR REPLACE FUNCTION village_belief_as_of(
    p_branch INT,
    p_valid_tick INT,
    p_as_of TIMESTAMPTZ
)
RETURNS TABLE (
    entity_id INT,
    actor_name TEXT,
    valid_ticks INT4RANGE,
    recorded_at TIMESTAMPTZ,
    state JSONB
)
LANGUAGE sql
STABLE
AS $$
    SELECT DISTINCT ON (es.entity_id)
        es.entity_id,
        a.name AS actor_name,
        es.valid_ticks,
        es.recorded_at,
        es.state
    FROM entity_state es
    LEFT JOIN actor a ON a.actor_id = es.entity_id
    WHERE es.branch_id = p_branch
      AND es.valid_ticks @> p_valid_tick
      AND es.recorded_at <= p_as_of
    ORDER BY es.entity_id, es.recorded_at DESC;
$$;
