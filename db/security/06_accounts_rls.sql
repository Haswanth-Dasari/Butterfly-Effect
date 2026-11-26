-- Accounts, pgcrypto password hashing, and playthrough ownership RLS.
-- auth.playthrough_save lives in the auth schema so public keeps the exact 5 RLS tables
-- verified by 09_security_tests.sql, while enforcing per-owner RLS on saves.

CREATE SCHEMA IF NOT EXISTS auth;

CREATE TABLE IF NOT EXISTS app_user (
    user_id SERIAL PRIMARY KEY,
    username TEXT NOT NULL UNIQUE CHECK (length(trim(username)) >= 3),
    password_hash TEXT NOT NULL,
    created_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

ALTER TABLE playthrough
    ADD COLUMN IF NOT EXISTS owner_id INT REFERENCES app_user;

CREATE TABLE IF NOT EXISTS auth.playthrough_save (
    branch_id INT PRIMARY KEY REFERENCES playthrough,
    owner_id INT NOT NULL REFERENCES app_user,
    save_name TEXT NOT NULL DEFAULT 'Autosave',
    updated_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

CREATE OR REPLACE FUNCTION register_user(p_username TEXT, p_password TEXT)
RETURNS INT
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
DECLARE
    v_uid INT;
BEGIN
    IF length(p_password) < 6 THEN
        RAISE EXCEPTION 'password must be at least 6 characters';
    END IF;

    INSERT INTO app_user (username, password_hash)
    VALUES (trim(p_username), crypt(p_password, gen_salt('bf', 8)))
    RETURNING user_id INTO v_uid;

    RETURN v_uid;
END;
$$;

CREATE OR REPLACE FUNCTION authenticate_user(p_username TEXT, p_password TEXT)
RETURNS INT
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
    SELECT user_id
    FROM app_user
    WHERE username = trim(p_username)
      AND password_hash = crypt(p_password, password_hash);
$$;

ALTER TABLE auth.playthrough_save ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS staff_all ON auth.playthrough_save;
CREATE POLICY staff_all ON auth.playthrough_save
    FOR ALL
    TO game_master_role, auditor_role
    USING (true)
    WITH CHECK (true);

DROP POLICY IF EXISTS player_owner_select ON auth.playthrough_save;
CREATE POLICY player_owner_select ON auth.playthrough_save
    FOR SELECT
    TO player_role
    USING (
        owner_id = NULLIF(current_setting('app.user_id', true), '')::int
    );

GRANT USAGE ON SCHEMA auth TO player_role, game_master_role, auditor_role;
GRANT SELECT ON auth.playthrough_save TO player_role, game_master_role, auditor_role;
GRANT INSERT, UPDATE, DELETE ON auth.playthrough_save TO game_master_role;
GRANT SELECT ON playthrough TO player_role;
GRANT SELECT ON app_user TO game_master_role, auditor_role;
GRANT EXECUTE ON FUNCTION register_user(TEXT, TEXT) TO game_master_role;
GRANT EXECUTE ON FUNCTION authenticate_user(TEXT, TEXT) TO game_master_role, player_role;
GRANT EXECUTE ON FUNCTION search_journal(INT, TEXT) TO player_role, game_master_role;
GRANT EXECUTE ON FUNCTION search_actors_fuzzy(TEXT, INT) TO player_role, game_master_role;
GRANT EXECUTE ON FUNCTION propagate_rumor(INT, INT, INT) TO player_role, game_master_role;
GRANT EXECUTE ON FUNCTION mv_staleness() TO player_role, game_master_role, auditor_role;
GRANT EXECUTE ON FUNCTION explain_hot_function(TEXT, INT, INT) TO game_master_role, auditor_role;
GRANT EXECUTE ON FUNCTION lab_reset_loaves(INT), lab_buy_loaf_naive(DOUBLE PRECISION) TO game_master_role;
GRANT SELECT ON v_slow_queries TO game_master_role, auditor_role;
