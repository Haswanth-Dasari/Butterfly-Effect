-- Query observability: pg_stat_statements wrapper, v_slow_queries, and EXPLAIN (ANALYZE, BUFFERS, FORMAT JSON) helper.

CREATE EXTENSION IF NOT EXISTS pg_stat_statements;

CREATE OR REPLACE FUNCTION get_slow_queries(p_limit INT DEFAULT 20)
RETURNS TABLE (
    queryid BIGINT,
    calls BIGINT,
    total_exec_time DOUBLE PRECISION,
    mean_exec_time DOUBLE PRECISION,
    rows BIGINT,
    query TEXT
)
LANGUAGE plpgsql
STABLE
SECURITY DEFINER
AS $$
BEGIN
    RETURN QUERY
    SELECT
        s.queryid,
        s.calls,
        s.total_exec_time,
        s.mean_exec_time,
        s.rows,
        s.query
    FROM pg_stat_statements s
    ORDER BY s.total_exec_time DESC
    LIMIT GREATEST(1, LEAST(p_limit, 100));
EXCEPTION
    WHEN object_not_in_prerequisite_state OR undefined_table THEN
        -- pg_stat_statements is not in shared_preload_libraries on this instance.
        RETURN;
END;
$$;

CREATE OR REPLACE VIEW v_slow_queries AS
SELECT * FROM get_slow_queries(20);

CREATE OR REPLACE FUNCTION explain_hot_function(
    p_fn TEXT,
    p_branch INT DEFAULT 1,
    p_actor INT DEFAULT 1
)
RETURNS JSON
LANGUAGE plpgsql
AS $$
DECLARE
    v_sql TEXT;
    v_plan JSON;
BEGIN
    CASE p_fn
        WHEN 'story_chose' THEN
            v_sql := format('SELECT story_chose(%s, %s, %L)', p_branch, p_actor, 'd1_morning:help');
        WHEN 'story_link_strength' THEN
            v_sql := format('SELECT * FROM story_link_strength(%s, %s, 12)', p_branch, p_actor);
        WHEN 'story_board' THEN
            v_sql := format('SELECT story_board(%s, %s)', p_branch, p_actor);
        WHEN 'story_scene' THEN
            v_sql := format('SELECT story_scene(%s, %s)', p_branch, p_actor);
        WHEN 'story_compass' THEN
            v_sql := format('SELECT story_compass(%s, %s)', p_branch, p_actor);
        WHEN 'ask_why' THEN
            v_sql := format('SELECT * FROM ask_why(1)');
        WHEN 'why_ids_cte' THEN
            v_sql := format('SELECT * FROM why_ids_cte(1)');
        WHEN 'why_ids_closure' THEN
            v_sql := format('SELECT * FROM why_ids_closure(1)');
        WHEN 'why_ids_path' THEN
            v_sql := format('SELECT * FROM why_ids_path(1)');
        WHEN 'propagate_rumor' THEN
            v_sql := format('SELECT * FROM propagate_rumor(%s, 3, 1)', p_actor);
        ELSE
            RAISE EXCEPTION 'unsupported function for explain: %', p_fn;
    END CASE;

    EXECUTE 'EXPLAIN (ANALYZE, BUFFERS, FORMAT JSON) ' || v_sql INTO v_plan;
    RETURN v_plan;
END;
$$;
