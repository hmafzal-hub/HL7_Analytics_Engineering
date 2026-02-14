CREATE TABLE public.patients (
    patient_id TEXT PRIMARY KEY,
    gender TEXT,
    birth_date DATE,
    race TEXT,
    ethnicity TEXT,
    created_at TIMESTAMP DEFAULT NOW()
);


CREATE TABLE public.encounters (
    encounter_id TEXT PRIMARY KEY,
    patient_id TEXT REFERENCES patients(patient_id),
    encounter_class TEXT,
    start_date TIMESTAMP,
    end_date TIMESTAMP,
    created_at TIMESTAMP DEFAULT NOW()
);


CREATE TABLE public.observations (
    observation_id TEXT PRIMARY KEY,
    patient_id TEXT REFERENCES patients(patient_id),
    encounter_id TEXT REFERENCES encounters(encounter_id),
    loinc_code TEXT,
    description TEXT,
    value NUMERIC,
    unit TEXT,
    observation_date TIMESTAMP,
    created_at TIMESTAMP DEFAULT NOW()
);

CREATE TABLE public.conditions (
    condition_id TEXT PRIMARY KEY,
    patient_id TEXT REFERENCES patients(patient_id),
    icd_code TEXT,
    description TEXT,
    onset_date TIMESTAMP,
    created_at TIMESTAMP DEFAULT NOW()
);

TRUNCATE TABLE public.observations, public.encounters, public.conditions, public.patients CASCADE;

select count(*) from public.patients;
select count(*) from public.conditions;
select count(*) from public.encounters;
select count(*) from public.observations;
















