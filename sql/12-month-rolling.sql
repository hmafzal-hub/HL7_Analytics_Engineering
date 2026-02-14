DROP MATERIALIZED VIEW IF EXISTS analytics.patient_summary_12m CASCADE;

CREATE MATERIALIZED VIEW analytics.patient_summary_12m AS
WITH params AS (
  SELECT (CURRENT_DATE - INTERVAL '12 months') AS start_dt
),
enc_12m AS (
  SELECT e.patient_id, COUNT(*) AS encounters_12m
  FROM staging.encounters e, params p
  WHERE e.start_date >= p.start_dt
  GROUP BY e.patient_id
),
obs_12m AS (
  SELECT
    o.patient_id,
    COUNT(*) AS observations_12m,
    AVG(CASE WHEN o.loinc_code = '39156-5' THEN o.value END) AS bmi_avg_12m,
    AVG(CASE WHEN o.description ILIKE '%glucose%' THEN o.value END) AS glucose_avg_12m
  FROM staging.observations o, params p
  WHERE o.observation_date >= p.start_dt
  GROUP BY o.patient_id
),
cond_ever AS (
  SELECT c.patient_id, COUNT(*) AS total_conditions
  FROM staging.conditions c
  GROUP BY c.patient_id
)
SELECT
  p.patient_id,
  EXTRACT(YEAR FROM AGE(CURRENT_DATE, p.birth_date))::int AS age,
  COALESCE(e.encounters_12m, 0) AS encounters_12m,
  COALESCE(o.observations_12m, 0) AS observations_12m,
  COALESCE(c.total_conditions, 0) AS total_conditions,
  (CASE WHEN d.patient_id IS NOT NULL THEN 1 ELSE 0 END) AS has_diabetes,
  o.bmi_avg_12m,
  o.glucose_avg_12m
FROM staging.patients p
LEFT JOIN enc_12m e ON p.patient_id = e.patient_id
LEFT JOIN obs_12m o ON p.patient_id = o.patient_id
LEFT JOIN cond_ever c ON p.patient_id = c.patient_id
LEFT JOIN analytics.diabetes_patients d ON p.patient_id = d.patient_id;

CREATE INDEX IF NOT EXISTS idx_patient_summary_12m_patient
ON analytics.patient_summary_12m(patient_id);
