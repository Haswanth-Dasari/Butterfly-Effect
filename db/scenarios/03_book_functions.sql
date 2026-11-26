-- Phase 2: Book experience, character depth, turn-back editions, and scenario validator.

CREATE OR REPLACE FUNCTION story_bookshelf()
RETURNS TABLE (
    scenario_key TEXT,
    title TEXT,
    tagline TEXT,
    genre TEXT,
    protagonist_id INT,
    slice_end_day INT,
    deadline_day INT
)
LANGUAGE sql
STABLE
AS $$
    SELECT scenario_key, title, tagline, genre, protagonist_id, slice_end_day, deadline_day
    FROM scenario
    ORDER BY scenario_key;
$$;

CREATE OR REPLACE FUNCTION story_chapters(p_scenario TEXT)
RETURNS TABLE (
    day INT,
    title TEXT,
    intro TEXT,
    outro TEXT
)
LANGUAGE sql
STABLE
AS $$
    SELECT day, title, intro, outro
    FROM story_day
    WHERE scenario_key = p_scenario
    ORDER BY day;
$$;

CREATE OR REPLACE FUNCTION story_journal_entries(p_branch INT, p_actor INT)
RETURNS TABLE (
    entry_kind TEXT,
    tick INT,
    entry_key TEXT,
    title TEXT,
    body TEXT
)
LANGUAGE sql
STABLE
AS $$
    SELECT
        'clue'::text AS entry_kind,
        e.tick,
        c.clue_key AS entry_key,
        c.title,
        c.journal AS body
    FROM event e
    JOIN clue c ON c.clue_key = e.payload->>'clue'
    WHERE e.branch_id = p_branch
      AND e.actor_id = p_actor
      AND e.action_type = 'discover'

    UNION ALL

    SELECT
        'choice'::text AS entry_kind,
        e.tick,
        b.beat_key || ':' || o.option_key AS entry_key,
        b.title || ' — ' || o.label AS title,
        o.result_text AS body
    FROM event e
    JOIN story_beat b ON b.beat_key = e.payload->>'beat'
    JOIN story_option o ON o.beat_key = b.beat_key AND o.option_key = e.payload->>'option'
    WHERE e.branch_id = p_branch
      AND e.actor_id = p_actor
      AND e.action_type = 'story_choice'

    ORDER BY tick ASC, entry_kind ASC, entry_key ASC;
$$;

CREATE OR REPLACE FUNCTION story_character_sheet(p_branch INT, p_actor INT)
RETURNS JSONB
LANGUAGE plpgsql
STABLE
SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
DECLARE
    v_pt playthrough;
    v_state JSONB;
BEGIN
    PERFORM story_actor_claim(p_actor);
    SELECT * INTO v_pt FROM playthrough WHERE branch_id = p_branch;
    IF NOT FOUND THEN
        RAISE EXCEPTION 'unknown playthrough branch %', p_branch;
    END IF;

    SELECT state INTO v_state
    FROM entity_state
    WHERE branch_id = p_branch AND entity_id = p_actor AND upper_inf(valid_ticks);

    RETURN jsonb_build_object(
        'branch_id', p_branch,
        'actor_id', p_actor,
        'scenario_key', v_pt.scenario_key,
        'trait', v_pt.trait,
        'pronouns', v_pt.pronouns,
        'guided', v_pt.guided,
        'state', COALESCE(v_state, '{}'::jsonb)
    );
END;
$$;

CREATE OR REPLACE FUNCTION npc_memory(p_branch INT, p_npc_id INT)
RETURNS TABLE (
    event_id BIGINT,
    tick INT,
    action_type TEXT,
    actor_id INT,
    actor_name TEXT,
    payload JSONB
)
LANGUAGE sql
STABLE
AS $$
    SELECT
        e.event_id,
        e.tick,
        e.action_type,
        e.actor_id,
        a.name AS actor_name,
        e.payload
    FROM event_witness w
    JOIN event e ON e.branch_id = w.branch_id AND e.event_id = w.event_id
    LEFT JOIN actor a ON a.actor_id = e.actor_id
    WHERE w.branch_id = p_branch
      AND w.actor_id = p_npc_id
      AND e.action_type <> 'world_start'
    ORDER BY e.tick DESC, e.event_id DESC
    LIMIT 30;
$$;

CREATE OR REPLACE FUNCTION story_turn_back(
    p_branch INT,
    p_tick INT,
    p_edition_name TEXT DEFAULT 'Alternate Edition'
)
RETURNS JSONB
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
DECLARE
    v_pt playthrough;
    v_ev BIGINT;
    v_child INT;
BEGIN
    SELECT * INTO v_pt FROM playthrough WHERE branch_id = p_branch;
    IF NOT FOUND THEN
        RAISE EXCEPTION 'unknown playthrough branch %', p_branch;
    END IF;

    SELECT max(event_id) INTO v_ev
    FROM event
    WHERE branch_id = p_branch AND tick <= p_tick;

    IF v_ev IS NULL THEN
        RAISE EXCEPTION 'no event on branch % at or before tick %', p_branch, p_tick;
    END IF;

    v_child := fork_branch(p_branch, v_ev, p_edition_name, 'snapshot_delta');

    INSERT INTO playthrough (branch_id, scenario_key, actor_id, guided, trait, pronouns, owner_id)
    VALUES (v_child, v_pt.scenario_key, v_pt.actor_id, v_pt.guided, v_pt.trait, v_pt.pronouns, v_pt.owner_id);

    RETURN jsonb_build_object(
        'branch_id', v_child,
        'parent_branch_id', p_branch,
        'fork_tick', p_tick,
        'fork_event', v_ev,
        'name', p_edition_name
    );
END;
$$;

CREATE OR REPLACE FUNCTION story_editions(p_branch INT)
RETURNS TABLE (
    branch_id INT,
    name TEXT,
    parent_id INT,
    fork_event BIGINT,
    tick INT
)
LANGUAGE sql
STABLE
AS $$
    SELECT
        b.branch_id,
        b.name,
        b.parent_id,
        b.fork_event,
        current_tick(b.branch_id) AS tick
    FROM branch b
    JOIN playthrough p ON p.branch_id = b.branch_id
    WHERE b.branch_id = p_branch OR b.parent_id = p_branch
       OR b.parent_id = (SELECT parent_id FROM branch WHERE branch_id = p_branch)
    ORDER BY b.branch_id;
$$;

CREATE OR REPLACE FUNCTION validate_scenario(p_scenario TEXT)
RETURNS TABLE (
    severity TEXT,
    check_name TEXT,
    target_key TEXT,
    detail TEXT
)
LANGUAGE sql
STABLE
AS $$
    -- 1. Unreachable beats: requires_beats pointing to missing beat or beat:option
    SELECT
        'error'::text,
        'missing_required_beat'::text,
        b.beat_key,
        format('requires_beats references unknown "%s"', req)
    FROM story_beat b
    CROSS JOIN LATERAL unnest(b.requires_beats) AS req
    WHERE b.scenario_key = p_scenario
      AND NOT EXISTS (
          SELECT 1
          FROM story_beat b2
          WHERE b2.scenario_key = p_scenario
            AND b2.beat_key = split_part(req, ':', 1)
            AND (
                position(':' IN req) = 0
                OR EXISTS (
                    SELECT 1 FROM story_option o
                    WHERE o.beat_key = b2.beat_key AND o.option_key = split_part(req, ':', 2)
                )
            )
      )

    UNION ALL

    -- 2. Beats scheduled after slice_end_day
    SELECT
        'warning'::text,
        'beat_past_slice_end'::text,
        b.beat_key,
        format('day %s exceeds slice_end_day %s', b.day, s.slice_end_day)
    FROM story_beat b
    JOIN scenario s ON s.scenario_key = b.scenario_key
    WHERE b.scenario_key = p_scenario
      AND b.day > s.slice_end_day

    UNION ALL

    -- 3. Beats with zero options
    SELECT
        'error'::text,
        'beat_without_options'::text,
        b.beat_key,
        'beat has no story_option rows'
    FROM story_beat b
    WHERE b.scenario_key = p_scenario
      AND NOT EXISTS (SELECT 1 FROM story_option o WHERE o.beat_key = b.beat_key)

    UNION ALL

    -- 4. Endings requiring more proven links than exist in the scenario
    SELECT
        'error'::text,
        'impossible_min_proven'::text,
        e.ending_key,
        format('min_proven=%s exceeds total case_links=%s',
               e.min_proven,
               (SELECT count(*) FROM case_link l WHERE l.scenario_key = p_scenario))
    FROM story_ending e
    WHERE e.scenario_key = p_scenario
      AND e.min_proven > (SELECT count(*) FROM case_link l WHERE l.scenario_key = p_scenario)

    UNION ALL

    -- 5. Endings requiring unknown clues
    SELECT
        'error'::text,
        'ending_missing_clue'::text,
        e.ending_key,
        format('needs_clues references unknown clue "%s"', ck)
    FROM story_ending e
    CROSS JOIN LATERAL unnest(e.needs_clues) AS ck
    WHERE e.scenario_key = p_scenario
      AND NOT EXISTS (SELECT 1 FROM clue c WHERE c.scenario_key = p_scenario AND c.clue_key = ck)

    UNION ALL

    -- 6. Endings with contradictory needs_state > max_state
    SELECT
        'error'::text,
        'ending_contradictory_state'::text,
        e.ending_key,
        format('state key "%s" has needs_state=%s > max_state=%s', ns.key, ns.value, e.max_state->ns.key)
    FROM story_ending e
    CROSS JOIN LATERAL jsonb_each_text(e.needs_state) AS ns
    WHERE e.scenario_key = p_scenario
      AND e.max_state ? ns.key
      AND (ns.value)::int > (e.max_state->>ns.key)::int

    UNION ALL

    -- 7. Clues that bear on no case_link
    SELECT
        'warning'::text,
        'orphan_clue'::text,
        c.clue_key,
        'clue has no clue_link rows'
    FROM clue c
    WHERE c.scenario_key = p_scenario
      AND NOT EXISTS (SELECT 1 FROM clue_link cl WHERE cl.clue_key = c.clue_key);
$$;
