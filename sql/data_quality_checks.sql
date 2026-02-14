-- ==========================================
-- data_quality_checks.sql
-- Purpose: Basic Data Quality Checks
-- Layer: staging
-- ==========================================

-- 1️⃣ Are there any NULL patient IDs in patients table?

SELECT
    'patients_null_patient_id' AS check_name,
    COUNT(*) AS issue_count
FROM staging.patients
WHERE patient_id IS NULL;


-- 2️⃣ Are there encounters with missing patient_id?

SELECT
    'encounters_missing_patient_id' AS check_name,
    COUNT(*) AS issue_count
FROM staging.encounters
WHERE patient_id IS NULL;


-- 3️⃣ Are there encounters referencing non-existent patients? (orphan check)

SELECT
    'encounters_orphan_patient' AS check_name,
    COUNT(*) AS issue_count
FROM staging.encounters e
LEFT JOIN staging.patients p
    ON e.patient_id = p.patient_id
WHERE e.patient_id IS NOT NULL
  AND p.patient_id IS NULL;


-- 4️⃣ Are there observations with missing observation_date?

SELECT
    'observations_missing_date' AS check_name,
    COUNT(*) AS issue_count
FROM staging.observations
WHERE observation_date IS NULL;


-- 5️⃣ Any duplicate patient IDs?

SELECT
    'duplicate_patient_ids' AS check_name,
    COUNT(*) AS issue_count
FROM (
    SELECT patient_id
    FROM staging.patients
    GROUP BY patient_id
    HAVING COUNT(*) > 1
) dup;


-- 6️⃣ Any duplicate encounter IDs?

SELECT
    'duplicate_encounter_ids' AS check_name,
    COUNT(*) AS issue_count
FROM (
    SELECT encounter_id
    FROM staging.encounters
    GROUP BY encounter_id
    HAVING COUNT(*) > 1
) dup;


-- 7️⃣ Any duplicate observation IDs?

SELECT
    'duplicate_observation_ids' AS check_name,
    COUNT(*) AS issue_count
FROM (
    SELECT observation_id
    FROM staging.observations
    GROUP BY observation_id
    HAVING COUNT(*) > 1
) dup;


-- 8️⃣ Row count sanity check

SELECT 'patients_rowcount' AS metric, COUNT(*) AS value
FROM staging.patients

UNION ALL
SELECT 'encounters_rowcount', COUNT(*)
FROM staging.encounters

UNION ALL
SELECT 'observations_rowcount', COUNT(*)
FROM staging.observations

UNION ALL
SELECT 'conditions_rowcount', COUNT(*)
FROM staging.conditions;
