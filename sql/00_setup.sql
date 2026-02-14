-- 00_setup.sql

-- 1) Create schemas
CREATE SCHEMA IF NOT EXISTS raw;
CREATE SCHEMA IF NOT EXISTS staging;
CREATE SCHEMA IF NOT EXISTS analytics;

-- 2) Move existing tables into staging (only if they currently live in public)
-- If your tables are already in public.* and you want them in staging.*
ALTER TABLE IF EXISTS public.patients    SET SCHEMA staging;
ALTER TABLE IF EXISTS public.encounters  SET SCHEMA staging;
ALTER TABLE IF EXISTS public.observations SET SCHEMA staging;
ALTER TABLE IF EXISTS public.conditions  SET SCHEMA staging;

-- If you already created diabetes_patients / patient_summary in public, move them too (optional)
ALTER TABLE IF EXISTS public.diabetes_patients SET SCHEMA analytics;
-- materialized views cannot be moved with ALTER TABLE; you typically recreate them in analytics
