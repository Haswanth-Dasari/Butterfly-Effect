-- DEVELOPMENT ONLY. Destroys all data.
DROP FUNCTION IF EXISTS village_belief_as_of CASCADE;
DROP FUNCTION IF EXISTS bitemporal_entity_state CASCADE;
DROP TABLE IF EXISTS item_state, place_state, actor_state CASCADE;
DROP FUNCTION IF EXISTS validate_scenario CASCADE;
DROP FUNCTION IF EXISTS story_editions CASCADE;
DROP FUNCTION IF EXISTS story_turn_back CASCADE;
DROP FUNCTION IF EXISTS npc_memory CASCADE;
DROP FUNCTION IF EXISTS story_character_sheet CASCADE;
DROP FUNCTION IF EXISTS story_journal_entries CASCADE;
DROP FUNCTION IF EXISTS story_chapters CASCADE;
DROP FUNCTION IF EXISTS story_bookshelf CASCADE;
DROP TABLE IF EXISTS auth.playthrough_save CASCADE;
DROP SCHEMA IF EXISTS auth CASCADE;
DROP FUNCTION IF EXISTS authenticate_user CASCADE;
DROP FUNCTION IF EXISTS register_user CASCADE;
DROP TABLE IF EXISTS app_user CASCADE;
DROP FUNCTION IF EXISTS lab_buy_loaf_naive CASCADE;
DROP FUNCTION IF EXISTS lab_reset_loaves CASCADE;
DROP TABLE IF EXISTS lab_loaf CASCADE;
DROP FUNCTION IF EXISTS explain_hot_function CASCADE;
DROP VIEW IF EXISTS v_slow_queries CASCADE;
DROP FUNCTION IF EXISTS get_slow_queries CASCADE;
DROP FUNCTION IF EXISTS mv_staleness CASCADE;
DROP TABLE IF EXISTS mv_refresh_log CASCADE;
DROP FUNCTION IF EXISTS lock_advisory_demo CASCADE;
DROP PROCEDURE IF EXISTS batch_advance_days CASCADE;
DROP EVENT TRIGGER IF EXISTS audit_ddl_events;
DROP FUNCTION IF EXISTS audit_ddl_command CASCADE;
DROP FUNCTION IF EXISTS audit_bulk_story_load CASCADE;
DROP TABLE IF EXISTS audit_log CASCADE;
DROP FUNCTION IF EXISTS propagate_rumor CASCADE;
DROP FUNCTION IF EXISTS search_actors_fuzzy CASCADE;
DROP FUNCTION IF EXISTS search_journal CASCADE;
DROP FUNCTION IF EXISTS retire_branch CASCADE;
DROP FUNCTION IF EXISTS create_branch_partition CASCADE;
DROP FUNCTION IF EXISTS fill_causal_path_branch CASCADE;
DROP FUNCTION IF EXISTS fill_causal_closure_branches CASCADE;
DROP FUNCTION IF EXISTS fill_scheduled_effect_source_branch CASCADE;
DROP FUNCTION IF EXISTS fill_event_witness_branch CASCADE;
DROP FUNCTION IF EXISTS fill_event_cause_branches CASCADE;
DROP FUNCTION IF EXISTS record_migration CASCADE;
DROP TABLE IF EXISTS schema_migrations CASCADE;
DROP FUNCTION IF EXISTS story_reckoning CASCADE;
DROP FUNCTION IF EXISTS story_resolve CASCADE;
DROP FUNCTION IF EXISTS story_on_day_start CASCADE;
DROP FUNCTION IF EXISTS wick_pick_target CASCADE;
DROP FUNCTION IF EXISTS start_playthrough CASCADE;
DROP FUNCTION IF EXISTS story_compass CASCADE;
DROP FUNCTION IF EXISTS story_board CASCADE;
DROP FUNCTION IF EXISTS story_scene CASCADE;
DROP FUNCTION IF EXISTS story_choose CASCADE;
DROP FUNCTION IF EXISTS story_progress CASCADE;
DROP FUNCTION IF EXISTS story_link_strength CASCADE;
DROP FUNCTION IF EXISTS story_beat_available CASCADE;
DROP FUNCTION IF EXISTS story_chose CASCADE;
DROP FUNCTION IF EXISTS story_actions_used CASCADE;
DROP FUNCTION IF EXISTS story_actor_claim CASCADE;
DROP TABLE IF EXISTS playthrough, story_night, story_witness_factor, story_witness, story_ending, story_option, story_beat, story_day, clue_link, clue, case_link, scenario CASCADE;
DROP FUNCTION IF EXISTS rebuild_world CASCADE;
DROP FUNCTION IF EXISTS rebuild_all_projections CASCADE;
DROP FUNCTION IF EXISTS rebuild_projections CASCADE;
DROP FUNCTION IF EXISTS branch_projection_digest CASCADE;
DROP FUNCTION IF EXISTS branch_diff CASCADE;
DROP FUNCTION IF EXISTS fork_branch CASCADE;
DROP FUNCTION IF EXISTS create_snapshot CASCADE;
DROP FUNCTION IF EXISTS restore_branch_state CASCADE;
DROP FUNCTION IF EXISTS branch_state_digest CASCADE;
DROP FUNCTION IF EXISTS serialize_branch_state CASCADE;
DROP FUNCTION IF EXISTS lineage_events CASCADE;
DROP FUNCTION IF EXISTS lineage_branches CASCADE;
DROP FUNCTION IF EXISTS refresh_daily_views CASCADE;
DROP FUNCTION IF EXISTS butterfly_score CASCADE;
DROP FUNCTION IF EXISTS ask_why CASCADE;
DROP FUNCTION IF EXISTS why_ids_path CASCADE;
DROP FUNCTION IF EXISTS why_ids_closure CASCADE;
DROP FUNCTION IF EXISTS why_ids_cte CASCADE;
DROP FUNCTION IF EXISTS verify_causal_structures CASCADE;
DROP FUNCTION IF EXISTS rebuild_causal_structures CASCADE;
DROP FUNCTION IF EXISTS causal_maintain CASCADE;
DROP FUNCTION IF EXISTS advance_day CASCADE;
DROP FUNCTION IF EXISTS process_event_rules CASCADE;
DROP FUNCTION IF EXISTS emit_effect CASCADE;
DROP FUNCTION IF EXISTS rule_matches CASCADE;
DROP FUNCTION IF EXISTS resolve_template CASCADE;
DROP FUNCTION IF EXISTS cascade_max_depth CASCADE;
DROP FUNCTION IF EXISTS apply_action CASCADE;
DROP FUNCTION IF EXISTS join_village CASCADE;
DROP FUNCTION IF EXISTS add_witnesses CASCADE;
DROP FUNCTION IF EXISTS default_visibility CASCADE;
DROP FUNCTION IF EXISTS current_tick CASCADE;
DROP FUNCTION IF EXISTS event_project_trg CASCADE;
DROP FUNCTION IF EXISTS project_event CASCADE;
DROP FUNCTION IF EXISTS adjust_stock CASCADE;
DROP FUNCTION IF EXISTS adjust_coins CASCADE;
DROP FUNCTION IF EXISTS adjust_inventory CASCADE;
DROP FUNCTION IF EXISTS patch_entity_state CASCADE;
DROP FUNCTION IF EXISTS entity_state_at CASCADE;
DROP FUNCTION IF EXISTS verify_event_chain(INT) CASCADE;
DROP FUNCTION IF EXISTS event_hash_chain() CASCADE;
DROP FUNCTION IF EXISTS event_hash(BYTEA, BIGINT, INT, INT, INT, TEXT, JSONB) CASCADE;
DROP FUNCTION IF EXISTS forbid_event_change() CASCADE;

DROP MATERIALIZED VIEW IF EXISTS mv_evening_bell, mv_leaderboard;
DROP VIEW IF EXISTS v_village_mood, v_player_butterfly, v_action_scores;
DROP TABLE IF EXISTS causal_closure, causal_path CASCADE;

DROP TABLE IF EXISTS
    relationship,
    scheduled_effect,
    snapshot,
    entity_state,
    stock,
    event_witness,
    event_cause,
    event,
    branch,
    rule,
    action_type,
    item,
    actor,
    home,
    place
CASCADE;
