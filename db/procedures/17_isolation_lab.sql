-- Live isolation lab helpers (used by the "Under the hood" API to demonstrate
-- READ COMMITTED lost-update anomaly vs SERIALIZABLE protection).

CREATE TABLE IF NOT EXISTS lab_loaf (
    id INT PRIMARY KEY,
    qty INT NOT NULL CHECK (qty >= 0)
);

CREATE OR REPLACE FUNCTION lab_reset_loaves(p_qty INT DEFAULT 1)
RETURNS VOID
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
BEGIN
    INSERT INTO lab_loaf (id, qty)
    VALUES (1, p_qty)
    ON CONFLICT (id) DO UPDATE SET qty = EXCLUDED.qty;
END;
$$;

-- Naive read-then-write purchase: reads qty, sleeps briefly to widen the race window,
-- then sets qty = v_qty - 1 (vulnerable to lost updates under READ COMMITTED).
CREATE OR REPLACE FUNCTION lab_buy_loaf_naive(p_sleep_sec DOUBLE PRECISION DEFAULT 0.05)
RETURNS BOOLEAN
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
DECLARE
    v_qty INT;
BEGIN
    SELECT qty INTO v_qty FROM lab_loaf WHERE id = 1;
    IF v_qty IS NULL OR v_qty <= 0 THEN
        RETURN FALSE;
    END IF;

    IF p_sleep_sec > 0 THEN
        PERFORM pg_sleep(p_sleep_sec);
    END IF;

    UPDATE lab_loaf SET qty = v_qty - 1 WHERE id = 1;
    RETURN TRUE;
END;
$$;
