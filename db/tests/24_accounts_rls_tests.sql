-- Test suite 24: Accounts (pgcrypto crypt()) and playthrough ownership RLS
\set ON_ERROR_STOP on
\ir ../seed/05_story_mystery.sql

DO $$
DECLARE
    v_u1 INT;
    v_u2 INT;
    v_auth INT;
    v_pt1 JSONB;
    v_pt2 JSONB;
    v_b1 INT;
    v_b2 INT;
    v_seen INT;
BEGIN
    -- 1. Register users with pgcrypto bcrypt hashing
    v_u1 := register_user('alice_reader', 'secret123');
    v_u2 := register_user('bob_reader', 'secret456');

    -- Short password rejected
    BEGIN
        PERFORM register_user('carol', '123');
        RAISE EXCEPTION 'FAIL: short password was allowed';
    EXCEPTION
        WHEN raise_exception THEN
            RAISE NOTICE 'PASS: short password rejected';
    END;

    -- 2. Authenticate valid vs invalid password
    v_auth := authenticate_user('alice_reader', 'secret123');
    IF v_auth IS DISTINCT FROM v_u1 THEN
        RAISE EXCEPTION 'FAIL: valid login failed';
    END IF;
    IF authenticate_user('alice_reader', 'wrongpass') IS NOT NULL THEN
        RAISE EXCEPTION 'FAIL: invalid password succeeded';
    END IF;
    RAISE NOTICE 'PASS: pgcrypto authentication verified';

    -- 3. Assign playthroughs to owners and verify RLS isolation on auth.playthrough_save
    v_pt1 := start_playthrough('mystery', 'kind', true, 'they');
    v_pt2 := start_playthrough('mystery', 'sharp', true, 'she');
    v_b1 := (v_pt1->>'branch_id')::int;
    v_b2 := (v_pt2->>'branch_id')::int;

    UPDATE playthrough SET owner_id = v_u1 WHERE branch_id = v_b1;
    UPDATE playthrough SET owner_id = v_u2 WHERE branch_id = v_b2;

    INSERT INTO auth.playthrough_save (branch_id, owner_id, save_name)
    VALUES (v_b1, v_u1, 'Alice Save'), (v_b2, v_u2, 'Bob Save');

    SET LOCAL ROLE player_role;
    PERFORM set_config('app.user_id', v_u1::text, true);

    SELECT count(*) INTO v_seen FROM auth.playthrough_save WHERE branch_id = v_b2;
    IF v_seen <> 0 THEN
        RAISE EXCEPTION 'FAIL: RLS allowed alice to see bob playthrough';
    END IF;
    SELECT count(*) INTO v_seen FROM auth.playthrough_save WHERE branch_id = v_b1;
    IF v_seen <> 1 THEN
        RAISE EXCEPTION 'FAIL: RLS hid alice own playthrough';
    END IF;
    RESET ROLE;
    RAISE NOTICE 'PASS: playthrough ownership RLS isolates users';
END
$$;
