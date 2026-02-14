-- ==========================================
-- rebuild_pipeline.sql
-- Purpose: Rebuild analytics layer from staging
-- ==========================================

BEGIN;

-- ==========================================
-- 1) Drop analytics objects safely
-- ==========================================

DROP TABLE IF EXISTS analytics.risk_scores CASCADE;
DROP MATERIALIZED VIEW IF EXISTS analytics.patient_summary CASCADE;
DROP TABLE IF EXISTS analytics.diabetes_patients CASCADE;

-- ==========================================
-- 2) Create Diabetes Cohort
-- ==========================================

CREATE TABLE analytics.diabetes_patients AS
SELECT
    patient_id,
    MIN(onset_date) AS first_diagnosis_date
FROM staging.conditions
WHERE description ILIKE '%diabetes%'
GROUP BY patient_id;

CREATE INDEX idx_diabetes_patients_patient_id
    ON analytics.diabetes_patients(patient_id);

CREATE INDEX idx_diabetes_patients_first_dx
    ON analytics.diabetes_patients(first_diagnosis_date);

-- ==========================================
-- 3) Create Patient Summary (Feature Table)
--    Aggregate first, then join
-- ==========================================

CREATE MATERIALIZED VIEW analytics.patient_summary AS

WITH encounter_agg AS (
    SELECT
        patient_id,
        COUNT(*) AS total_encounters
    FROM staging.encounters
    GROUP BY patient_id
),

condition_agg AS (
    SELECT
        patient_id,
        COUNT(*) AS total_conditions
    FROM staging.conditions
    GROUP BY patient_id
),

observation_agg AS (
    SELECT
        patient_id,
        COUNT(*) AS total_observations,
        AVG(CASE WHEN loinc_code = '39156-5' THEN value END) AS avg_bmi,
        AVG(CASE WHEN description ILIKE '%glucose%' THEN value END) AS avg_glucose
    FROM staging.observations
    GROUP BY patient_id
)

SELECT
    p.patient_id,

    EXTRACT(YEAR FROM AGE(CURRENT_DATE, p.birth_date))::int AS age,

    COALESCE(e.total_encounters, 0) AS total_encounters,
    COALESCE(c.total_conditions, 0) AS total_conditions,
    COALESCE(o.total_observations, 0) AS total_observations,

    CASE WHEN d.patient_id IS NOT NULL THEN 1 ELSE 0 END AS has_diabetes,

    o.avg_bmi,
    o.avg_glucose

FROM staging.patients p
LEFT JOIN encounter_agg e ON p.patient_id = e.patient_id
LEFT JOIN condition_agg c ON p.patient_id = c.patient_id
LEFT JOIN observation_agg o ON p.patient_id = o.patient_id
LEFT JOIN analytics.diabetes_patients d ON p.patient_id = d.patient_id;

CREATE INDEX idx_patient_summary_patient_id
    ON analytics.patient_summary(patient_id);

CREATE INDEX idx_patient_summary_helpers
    ON analytics.patient_summary(has_diabetes, age, total_encounters, total_conditions);

-- ==========================================
-- 4) Create Risk Scores Table
-- ==========================================

CREATE TABLE analytics.risk_scores AS
SELECT
    patient_id,

    (
        -- Age score
        CASE
            WHEN age >= 65 THEN 2
            WHEN age BETWEEN 45 AND 64 THEN 1
            ELSE 0
        END

        +

        -- Chronic condition score
        CASE
            WHEN total_conditions >= 5 THEN 2
            WHEN total_conditions BETWEEN 3 AND 4 THEN 1
            ELSE 0
        END

        +

        -- Encounter score
        CASE
            WHEN total_encounters >= 50 THEN 2
            WHEN total_encounters BETWEEN 25 AND 49 THEN 1
            ELSE 0
        END

        +

        -- Diabetes score
        CASE
            WHEN has_diabetes = 1 THEN 2
            ELSE 0
        END

        +

        -- High glucose score
        CASE
            WHEN avg_glucose IS NOT NULL AND avg_glucose > 140 THEN 2
            ELSE 0
        END

    ) AS risk_score

FROM analytics.patient_summary;

-- Add risk_level column
ALTER TABLE analytics.risk_scores
ADD COLUMN risk_level TEXT;

UPDATE analytics.risk_scores
SET risk_level =
    CASE
        WHEN risk_score >= 6 THEN 'High Risk'
        WHEN risk_score BETWEEN 3 AND 5 THEN 'Medium Risk'
        ELSE 'Low Risk'
    END;

CREATE INDEX idx_risk_scores_patient_id
    ON analytics.risk_scores(patient_id);

CREATE INDEX idx_risk_scores_level
    ON analytics.risk_scores(risk_level);

COMMIT;

-- ==========================================
-- End of rebuild_pipeline.sql
-- ==========================================


SELECT COUNT(*) FROM analytics.diabetes_patients;

SELECT COUNT(*) FROM analytics.patient_summary;

SELECT COUNT(*) FROM analytics.risk_scores;

SELECT risk_level, COUNT(*)
FROM analytics.risk_scores
GROUP BY risk_level
ORDER BY risk_level;







