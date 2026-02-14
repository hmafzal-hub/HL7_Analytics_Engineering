-- How many encounters per patient (distribution)?
-- 		Write a query to calculate:
-- 		patient_id
-- 		count(encounters)
-- Then compute:
-- 		min
-- 		max
-- 		avg

-- Step 1 — Encounters Per Patient
SELECT
    patient_id,
    COUNT(*) AS encounter_count
FROM public.encounters
GROUP BY patient_id
ORDER BY encounter_count DESC;

-- Step 2 — Distribution Statistics (Min, Max, Avg)
SELECT
    MIN(encounter_count) AS min_encounters,
    MAX(encounter_count) AS max_encounters,
    AVG(encounter_count) AS avg_encounters
FROM (
    SELECT
        patient_id,
        COUNT(*) AS encounter_count
    FROM encounters
    GROUP BY patient_id
) t;


-- Step 3 — Patients With Zero Encounters
SELECT
    p.patient_id,
    COUNT(e.encounter_id) AS encounter_count
FROM public.patients p
LEFT JOIN public.encounters e
    ON p.patient_id = e.patient_id
GROUP BY p.patient_id;

SELECT
    MIN(encounter_count),
    MAX(encounter_count),
    AVG(encounter_count)
FROM (
    SELECT
        p.patient_id,
        COUNT(e.encounter_id) AS encounter_count
    FROM public.patients p
    LEFT JOIN public.encounters e
        ON p.patient_id = e.patient_id
    GROUP BY p.patient_id
) t;

-- Distribution Shape
SELECT
    encounter_count,
    COUNT(*) AS num_patients
FROM (
    SELECT
        p.patient_id,
        COUNT(e.encounter_id) AS encounter_count
    FROM public.patients p
    LEFT JOIN public.encounters e
        ON p.patient_id = e.patient_id
    GROUP BY p.patient_id
) t
GROUP BY encounter_count
ORDER BY encounter_count;



-- Materialized View (Encounters Per Patient)
CREATE MATERIALIZED VIEW public.mv_encounters_per_patient AS
SELECT
    p.patient_id,
    COUNT(e.encounter_id) AS encounter_count
FROM public.patients p
LEFT JOIN public.encounters e
    ON p.patient_id = e.patient_id
GROUP BY p.patient_id;

-- indexing mv
CREATE INDEX idx_mv_encounter_patient
ON public.mv_encounters_per_patient(patient_id);


-- refresh after reload data later
REFRESH MATERIALIZED VIEW public.mv_encounters_per_patient;

-- Percentiles (Median + 95th
SELECT
    MIN(encounter_count) AS min_encounters,
    MAX(encounter_count) AS max_encounters,
    AVG(encounter_count) AS avg_encounters,
    PERCENTILE_CONT(0.5) WITHIN GROUP (ORDER BY encounter_count) AS median_encounters,
    PERCENTILE_CONT(0.95) WITHIN GROUP (ORDER BY encounter_count) AS p95_encounters
FROM public.mv_encounters_per_patient;

-- Most Frequent LOINC Codes
SELECT
    loinc_code,
    description,
    COUNT(*) AS observation_count
FROM public.observations
GROUP BY loinc_code, description
ORDER BY observation_count DESC
LIMIT 100;

-- LOINC for BMI: 39156-5
SELECT AVG(value)
FROM public.observations
WHERE loinc_code = '39156-5';

-- Systolic BP LOINC: 8480-6
SELECT
    DATE(observation_date) AS obs_date,
    AVG(value) AS avg_systolic
FROM public.observations
WHERE loinc_code = '39156-5'
GROUP BY DATE(observation_date)
ORDER BY obs_date;

-- LOINC codes
SELECT DISTINCT loinc_code
FROM public.observations
ORDER BY loinc_code;

-- loic-code with respect to description
SELECT DISTINCT loinc_code, description
FROM observations
WHERE description ILIKE '%blood%';

SELECT COUNT(*) FROM public.observations WHERE description ILIKE '%pressure%';

-- Group by Condition Name
SELECT
    description AS condition_name,
    COUNT(*) AS condition_count
FROM public.conditions
GROUP BY description
ORDER BY condition_count DESC;

-- Include ICD Code
SELECT
    icd_code,
    description,
    COUNT(*) AS condition_count
FROM public.conditions
GROUP BY icd_code, description
ORDER BY condition_count DESC;


-- Distinct Patients Per Condition
SELECT
    icd_code,
    description,
    COUNT(DISTINCT patient_id) AS patient_count
FROM public.conditions
GROUP BY icd_code, description
ORDER BY patient_count DESC
LIMIT 10;

-- Diabetes Patients
SELECT
    icd_code,
    description,
    COUNT(*) AS condition_count
FROM public.conditions
WHERE description ILIKE '%diabetes%'
GROUP BY icd_code, description
ORDER BY condition_count DESC;

-- Count Unique Patients with Diabetes
SELECT
    COUNT(DISTINCT patient_id) AS diabetes_patient_count
FROM public.conditions
WHERE description ILIKE '%diabetes%';

-- Diabetes Cohort Table
CREATE TABLE public.diabetes_patients AS
SELECT
    patient_id,
    MIN(onset_date) AS first_diagnosis_date
FROM public.conditions
WHERE description ILIKE '%diabetes%'
GROUP BY patient_id;

CREATE INDEX idx_diabetes_patient
ON public.diabetes_patients(patient_id);

-- Compare Encounters (Diabetic vs Non-Diabetic)

-- Encounters per diabetic patient
SELECT
    AVG(encounter_count) AS avg_encounters_diabetic
FROM (
    SELECT
        p.patient_id,
        COUNT(e.encounter_id) AS encounter_count
    FROM public.diabetes_patients p
    LEFT JOIN public.encounters e
        ON p.patient_id = e.patient_id
    GROUP BY p.patient_id
) t;

-- Encounters per non-diabetic patient
SELECT
    AVG(encounter_count) AS avg_encounters_non_diabetic
FROM (
    SELECT
        p.patient_id,
        COUNT(e.encounter_id) AS encounter_count
    FROM public.patients p
    LEFT JOIN public.diabetes_patients d
        ON p.patient_id = d.patient_id
    LEFT JOIN public.encounters e
        ON p.patient_id = e.patient_id
    WHERE d.patient_id IS NULL
    GROUP BY p.patient_id
) t;


-- Diabetic BMI, LOINC for BMI = 39156-5
SELECT AVG(o.value) AS avg_bmi_diabetic
FROM public.observations o
JOIN diabetes_patients d
    ON o.patient_id = d.patient_id
WHERE o.loinc_code = '39156-5';

-- Non-Diabetic BMI
SELECT AVG(o.value) AS avg_bmi_non_diabetic
FROM public.observations o
LEFT JOIN diabetes_patients d
    ON o.patient_id = d.patient_id
WHERE d.patient_id IS NULL
AND o.loinc_code = '39156-5';

-- Compare Glucose
SELECT DISTINCT loinc_code, description
FROM public.observations
WHERE description ILIKE '%glucose%';

-- Cohort Summary Query (Single View)
SELECT
    'diabetic' AS group_type,
    COUNT(DISTINCT p.patient_id) AS patient_count,
    AVG(enc_count) AS avg_encounters
FROM (
    SELECT
        p.patient_id,
        COUNT(e.encounter_id) AS enc_count
    FROM public.diabetes_patients p
    LEFT JOIN encounters e
        ON p.patient_id = e.patient_id
    GROUP BY p.patient_id
) p

UNION ALL

SELECT
    'non_diabetic' AS group_type,
    COUNT(DISTINCT p.patient_id),
    AVG(enc_count)
FROM (
    SELECT
        p.patient_id,
        COUNT(e.encounter_id) AS enc_count
    FROM public.patients p
    LEFT JOIN diabetes_patients d
        ON p.patient_id = d.patient_id
    LEFT JOIN public.encounters e
        ON p.patient_id = e.patient_id
    WHERE d.patient_id IS NULL
    GROUP BY p.patient_id
) p;

-- Time-Based Filtering (Encounters After Diagnosis Only)
SELECT
    AVG(encounter_count) AS avg_encounters_after_dx
FROM (
    SELECT
        d.patient_id,
        COUNT(e.encounter_id) AS encounter_count
    FROM public.diabetes_patients d
    LEFT JOIN public.encounters e
        ON d.patient_id = e.patient_id
        AND e.start_date >= d.first_diagnosis_date
    GROUP BY d.patient_id
) t;

-- Age Stratification
SELECT
    patient_id,
    EXTRACT(YEAR FROM AGE(CURRENT_DATE, birth_date)) AS age
FROM public.patients;

-- age buckets
SELECT
    CASE
        WHEN age < 40 THEN 'Under 40'
        WHEN age BETWEEN 40 AND 59 THEN '40-59'
        WHEN age BETWEEN 60 AND 79 THEN '60-79'
        ELSE '80+'
    END AS age_group,
    COUNT(*) AS patient_count
FROM (
    SELECT
        patient_id,
        EXTRACT(YEAR FROM AGE(CURRENT_DATE, birth_date)) AS age
    FROM public.patients
) t
GROUP BY age_group
ORDER BY age_group;

-- diabetes prevalence by age group
SELECT
    age_group,
    COUNT(DISTINCT d.patient_id) AS diabetic_patients
FROM (
    SELECT
        p.patient_id,
        CASE
            WHEN EXTRACT(YEAR FROM AGE(CURRENT_DATE, p.birth_date)) < 40 THEN 'Under 40'
            WHEN EXTRACT(YEAR FROM AGE(CURRENT_DATE, p.birth_date)) BETWEEN 40 AND 59 THEN '40-59'
            WHEN EXTRACT(YEAR FROM AGE(CURRENT_DATE, p.birth_date)) BETWEEN 60 AND 79 THEN '60-79'
            ELSE '80+'
        END AS age_group
    FROM public.patients p
) p
JOIN public.diabetes_patients d
    ON p.patient_id = d.patient_id
GROUP BY age_group;

-- Readmission Rate
WITH ordered_encounters AS (
    SELECT
        patient_id,
        start_date,
        LEAD(start_date) OVER (
            PARTITION BY patient_id
            ORDER BY start_date
        ) AS next_encounter
    FROM public.encounters
)

SELECT
    COUNT(*) FILTER (
        WHERE next_encounter IS NOT NULL
        AND next_encounter - start_date <= INTERVAL '30 days'
    )::float
    /
    COUNT(*) AS readmission_rate
FROM ordered_encounters;

-- joined diabetes patients
WITH ordered_encounters AS (
    SELECT
        patient_id,
        start_date,
        LEAD(start_date) OVER (
            PARTITION BY patient_id
            ORDER BY start_date
        ) AS next_encounter
    FROM public.encounters
)

SELECT
    COUNT(*) FILTER (
        WHERE next_encounter IS NOT NULL
        AND next_encounter - start_date <= INTERVAL '30 days'
    )::float
    /
    COUNT(*) AS readmission_rate
FROM ordered_encounters
JOIN public.diabetes_patients d
ON ordered_encounters.patient_id = d.patient_id;

-- Risk Score
SELECT
    p.patient_id,
    (
        CASE WHEN d.patient_id IS NOT NULL THEN 1 ELSE 0 END +
        CASE WHEN bmi.avg_bmi > 30 THEN 1 ELSE 0 END +
        CASE WHEN EXTRACT(YEAR FROM AGE(CURRENT_DATE, p.birth_date)) > 65 THEN 1 ELSE 0 END +
        CASE WHEN enc.enc_count > 40 THEN 1 ELSE 0 END
    ) AS risk_score
FROM public.patients p

LEFT JOIN public.diabetes_patients d
    ON p.patient_id = d.patient_id

LEFT JOIN (
    SELECT patient_id, AVG(value) AS avg_bmi
    FROM public.observations
    WHERE loinc_code = '39156-5'
    GROUP BY patient_id
) bmi
    ON p.patient_id = bmi.patient_id

LEFT JOIN (
    SELECT patient_id, COUNT(*) AS enc_count
    FROM public.encounters
    GROUP BY patient_id
) enc
    ON p.patient_id = enc.patient_id;

-- Risk score ranges 0–4
SELECT
    risk_score,
	CASE
	    WHEN risk_score >= 3 THEN 'High Risk'
	    WHEN risk_score = 2 THEN 'Moderate Risk'
	    ELSE 'Low Risk'
	END as Risk_desc,
    COUNT(*) AS patients
FROM ( 
	SELECT
    p.patient_id,
    (
        CASE WHEN d.patient_id IS NOT NULL THEN 1 ELSE 0 END +
        CASE WHEN bmi.avg_bmi > 30 THEN 1 ELSE 0 END +
        CASE WHEN EXTRACT(YEAR FROM AGE(CURRENT_DATE, p.birth_date)) > 65 THEN 1 ELSE 0 END +
        CASE WHEN enc.enc_count > 40 THEN 1 ELSE 0 END
    ) AS risk_score
FROM public.patients p

LEFT JOIN public.diabetes_patients d
    ON p.patient_id = d.patient_id

LEFT JOIN (
    SELECT patient_id, AVG(value) AS avg_bmi
    FROM public.observations
    WHERE loinc_code = '39156-5'
    GROUP BY patient_id
) bmi
    ON p.patient_id = bmi.patient_id

LEFT JOIN (
    SELECT patient_id, COUNT(*) AS enc_count
    FROM public.encounters
    GROUP BY patient_id
) enc
    ON p.patient_id = enc.patient_id
) t
GROUP BY risk_score
ORDER BY risk_score DESC;

-- Patient Summary Feature Table
CREATE MATERIALIZED VIEW public.patient_summary AS
SELECT
    p.patient_id,

    -- Age
    EXTRACT(YEAR FROM AGE(CURRENT_DATE, p.birth_date)) AS age,

    -- Total encounters
    COUNT(DISTINCT e.encounter_id) AS total_encounters,

    -- Total conditions
    COUNT(DISTINCT c.condition_id) AS total_conditions,

    -- Total observations
    COUNT(DISTINCT o.observation_id) AS total_observations,

    -- Diabetes flag
    CASE WHEN d.patient_id IS NOT NULL THEN 1 ELSE 0 END AS has_diabetes,

    -- Average BMI
    AVG(CASE WHEN o.loinc_code = '39156-5' THEN o.value END) AS avg_bmi,

    -- Average glucose (adjust code if needed)
    AVG(CASE WHEN o.description ILIKE '%glucose%' THEN o.value END) AS avg_glucose

FROM public.patients p

LEFT JOIN public.encounters e
    ON p.patient_id = e.patient_id

LEFT JOIN public.conditions c
    ON p.patient_id = c.patient_id

LEFT JOIN public.observations o
    ON p.patient_id = o.patient_id

LEFT JOIN public.diabetes_patients d
    ON p.patient_id = d.patient_id

GROUP BY
    p.patient_id,
    p.birth_date,
    d.patient_id;

-- indexing
CREATE INDEX idx_patient_summary_id
ON public.patient_summary(patient_id);

-- does it exist
SELECT table_schema, table_name
FROM information_schema.tables
WHERE table_name ILIKE '%patient_summary%';

DROP MATERIALIZED VIEW IF EXISTS public.patient_summary;

-- creation of patient summary
CREATE MATERIALIZED VIEW public.patient_summary AS

WITH encounter_agg AS (
    SELECT
        patient_id,
        COUNT(*) AS total_encounters
    FROM public.encounters
    GROUP BY patient_id
),

condition_agg AS (
    SELECT
        patient_id,
        COUNT(*) AS total_conditions
    FROM public.conditions
    GROUP BY patient_id
),

observation_agg AS (
    SELECT
        patient_id,
        COUNT(*) AS total_observations,
        AVG(CASE WHEN loinc_code = '39156-5' THEN value END) AS avg_bmi,
        AVG(CASE WHEN description ILIKE '%glucose%' THEN value END) AS avg_glucose
    FROM public.observations
    GROUP BY patient_id
)

SELECT
    p.patient_id,
    EXTRACT(YEAR FROM AGE(CURRENT_DATE, p.birth_date)) AS age,

    COALESCE(e.total_encounters, 0) AS total_encounters,
    COALESCE(c.total_conditions, 0) AS total_conditions,
    COALESCE(o.total_observations, 0) AS total_observations,

    CASE WHEN d.patient_id IS NOT NULL THEN 1 ELSE 0 END AS has_diabetes,

    o.avg_bmi,
    o.avg_glucose

FROM public.patients p

LEFT JOIN encounter_agg e
    ON p.patient_id = e.patient_id

LEFT JOIN condition_agg c
    ON p.patient_id = c.patient_id

LEFT JOIN observation_agg o
    ON p.patient_id = o.patient_id

LEFT JOIN public.diabetes_patients d
    ON p.patient_id = d.patient_id;


SELECT COUNT(*) FROM public.patient_summary;


-- Risk Score Building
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

        -- Chronic conditions
        CASE
            WHEN total_conditions >= 5 THEN 2
            WHEN total_conditions BETWEEN 3 AND 4 THEN 1
            ELSE 0
        END

        +

        -- Encounter frequency
        CASE
            WHEN total_encounters >= 50 THEN 2
            WHEN total_encounters BETWEEN 25 AND 49 THEN 1
            ELSE 0
        END

        +

        -- Diabetes
        CASE
            WHEN has_diabetes = 1 THEN 2
            ELSE 0
        END

        +

        -- High glucose
        CASE
            WHEN avg_glucose > 140 THEN 2
            ELSE 0
        END

    ) AS risk_score

FROM public.patient_summary;


-- Classify Risk Levels
WITH scored AS (
    SELECT
        patient_id,
        (
            CASE WHEN age >= 65 THEN 2
                 WHEN age >= 45 THEN 1
                 ELSE 0 END
            +
            CASE WHEN total_conditions >= 5 THEN 2
                 WHEN total_conditions >= 3 THEN 1
                 ELSE 0 END
            +
            CASE WHEN total_encounters >= 50 THEN 2
                 WHEN total_encounters >= 25 THEN 1
                 ELSE 0 END
            +
            CASE WHEN has_diabetes = 1 THEN 2 ELSE 0 END
            +
            CASE WHEN avg_glucose > 140 THEN 2 ELSE 0 END
        ) AS risk_score
    FROM public.patient_summary
)

SELECT
    patient_id,
    risk_score,
    CASE
        WHEN risk_score >= 6 THEN 'High Risk'
        WHEN risk_score >= 3 THEN 'Medium Risk'
        ELSE 'Low Risk'
    END AS risk_level
FROM scored;

-- Population Breakdown (high rish)
SELECT
    risk_level,
    COUNT(*) AS patient_count,
    ROUND(100.0 * COUNT(*) / SUM(COUNT(*)) OVER (), 2) AS percent_of_population
FROM (
    WITH scored AS (
    SELECT
        patient_id,
        (
            CASE WHEN age >= 65 THEN 2
                 WHEN age >= 45 THEN 1
                 ELSE 0 END
            +
            CASE WHEN total_conditions >= 5 THEN 2
                 WHEN total_conditions >= 3 THEN 1
                 ELSE 0 END
            +
            CASE WHEN total_encounters >= 50 THEN 2
                 WHEN total_encounters >= 25 THEN 1
                 ELSE 0 END
            +
            CASE WHEN has_diabetes = 1 THEN 2 ELSE 0 END
            +
            CASE WHEN avg_glucose > 140 THEN 2 ELSE 0 END
        ) AS risk_score
    FROM public.patient_summary
)

SELECT
    patient_id,
    risk_score,
    CASE
        WHEN risk_score >= 6 THEN 'High Risk'
        WHEN risk_score >= 3 THEN 'Medium Risk'
        ELSE 'Low Risk'
    END AS risk_level
FROM scored
) t
GROUP BY risk_level
ORDER BY risk_level;


-- Do High-Risk Patients Drive Utilization?
WITH scored AS (
    SELECT
        patient_id,
        total_encounters,
        (
            CASE WHEN age >= 65 THEN 2
                 WHEN age >= 45 THEN 1
                 ELSE 0 END
            +
            CASE WHEN total_conditions >= 5 THEN 2
                 WHEN total_conditions >= 3 THEN 1
                 ELSE 0 END
            +
            CASE WHEN total_encounters >= 50 THEN 2
                 WHEN total_encounters >= 25 THEN 1
                 ELSE 0 END
            +
            CASE WHEN has_diabetes = 1 THEN 2 ELSE 0 END
            +
            CASE WHEN avg_glucose > 140 THEN 2 ELSE 0 END
        ) AS risk_score
    FROM public.patient_summary
),

classified AS (
    SELECT
        patient_id,
        total_encounters,
        CASE
            WHEN risk_score >= 6 THEN 'High Risk'
            WHEN risk_score >= 3 THEN 'Medium Risk'
            ELSE 'Low Risk'
        END AS risk_level
    FROM scored
)

SELECT
    risk_level,
    COUNT(*) AS patient_count,
    SUM(total_encounters) AS total_encounters,
    AVG(total_encounters) AS avg_encounters_per_patient,
    ROUND(
        100.0 * SUM(total_encounters) /
        SUM(SUM(total_encounters)) OVER (),
        2
    ) AS pct_of_total_utilization
FROM classified
GROUP BY risk_level
ORDER BY
    CASE risk_level
        WHEN 'High Risk' THEN 1
        WHEN 'Medium Risk' THEN 2
        ELSE 3
    END;














