-- ==========================================
-- check_and_fail.sql
-- Purpose: Stop pipeline if data quality issues exist
-- ==========================================

DO $$
DECLARE
    v_count INT;
BEGIN

    -- 1️⃣ Null patient_id in patients
    SELECT COUNT(*) INTO v_count
    FROM staging.patients
    WHERE patient_id IS NULL;

    IF v_count > 0 THEN
        RAISE EXCEPTION 'Data Quality Failed: % null patient_id(s) in staging.patients', v_count;
    END IF;


    -- 2️⃣ Encounters missing patient_id
    SELECT COUNT(*) INTO v_count
    FROM staging.encounters
    WHERE patient_id IS NULL;

    IF v_count > 0 THEN
        RAISE EXCEPTION 'Data Quality Failed: % encounters missing patient_id', v_count;
    END IF;


    -- 3️⃣ Orphan encounters
    SELECT COUNT(*) INTO v_count
    FROM staging.encounters e
    LEFT JOIN staging.patients p
        ON e.patient_id = p.patient_id
    WHERE e.patient_id IS NOT NULL
      AND p.patient_id IS NULL;

    IF v_count > 0 THEN
        RAISE EXCEPTION 'Data Quality Failed: % orphan encounters found', v_count;
    END IF;


    -- 4️⃣ Observations missing date
    SELECT COUNT(*) INTO v_count
    FROM staging.observations
    WHERE observation_date IS NULL;

    IF v_count > 0 THEN
        RAISE EXCEPTION 'Data Quality Failed: % observations missing date', v_count;
    END IF;


    -- 5️⃣ Duplicate patient IDs
    SELECT COUNT(*) INTO v_count
    FROM (
        SELECT patient_id
        FROM staging.patients
        GROUP BY patient_id
        HAVING COUNT(*) > 1
    ) t;

    IF v_count > 0 THEN
        RAISE EXCEPTION 'Data Quality Failed: % duplicate patient_id(s)', v_count;
    END IF;


    RAISE NOTICE 'Data Quality Checks Passed Successfully';

END $$;
