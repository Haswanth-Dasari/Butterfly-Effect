-- Rumour propagation as a recursive BFS over the villager relationship graph
-- with depth limit and cycle protection.

CREATE OR REPLACE FUNCTION propagate_rumor(
    p_origin INT,
    p_max_depth INT DEFAULT 3,
    p_min_strength INT DEFAULT 1
)
RETURNS TABLE (
    actor_id INT,
    depth INT,
    path INT[],
    reach_strength INT
)
LANGUAGE sql
STABLE
AS $$
    WITH RECURSIVE edges AS (
        SELECT actor_a AS src, actor_b AS dst, strength FROM relationship
        UNION
        SELECT actor_b AS src, actor_a AS dst, strength FROM relationship
    ),
    bfs AS (
        SELECT
            e.dst AS actor_id,
            1 AS depth,
            ARRAY[p_origin, e.dst] AS path,
            e.strength AS reach_strength
        FROM edges e
        WHERE e.src = p_origin
          AND e.strength >= p_min_strength

        UNION ALL

        SELECT
            e.dst AS actor_id,
            b.depth + 1 AS depth,
            b.path || e.dst AS path,
            LEAST(b.reach_strength, e.strength) AS reach_strength
        FROM bfs b
        JOIN edges e ON e.src = b.actor_id
        WHERE b.depth < GREATEST(1, LEAST(p_max_depth, 8))
          AND e.strength >= p_min_strength
          AND NOT (e.dst = ANY(b.path))
    ),
    best AS (
        SELECT DISTINCT ON (bfs.actor_id)
            bfs.actor_id,
            bfs.depth,
            bfs.path,
            bfs.reach_strength
        FROM bfs
        ORDER BY bfs.actor_id, bfs.depth ASC, bfs.reach_strength DESC
    )
    SELECT best.actor_id, best.depth, best.path, best.reach_strength
    FROM best
    ORDER BY best.depth ASC, best.actor_id ASC;
$$;
