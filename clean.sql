CREATE SCHEMA IF NOT EXISTS hospital_project;
USE hospital_project;

DROP TABLE IF EXISTS hospital_project.hospital_raw;

SHOW GLOBAL VARIABLES LIKE 'local_infile';

CREATE TABLE hospital_raw (
    source_row_id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    health_service_area TEXT,
    hospital_county TEXT,
    operating_certificate_number TEXT,
    permanent_facility_id TEXT,
    facility_name TEXT,
    age_group TEXT,
    zip_code TEXT,
    gender TEXT,
    race TEXT,
    ethnicity TEXT,
    length_of_stay TEXT,
    type_of_admission TEXT,
    patient_disposition TEXT,
    discharge_year TEXT,
    ccsr_diagnosis_code TEXT,
    ccsr_diagnosis_description TEXT,
    ccsr_procedure_code TEXT,
    ccsr_procedure_description TEXT,
    apr_drg_code TEXT,
    apr_drg_description TEXT,
    apr_mdc_code TEXT,
    apr_mdc_description TEXT,
    apr_severity_of_illness_code TEXT,
    apr_severity_of_illness_description TEXT,
    apr_risk_of_mortality TEXT,
    apr_medical_surgical_description TEXT,
    payment_typology_1 TEXT,
    payment_typology_2 TEXT,
    payment_typology_3 TEXT,
    birth_weight TEXT,
    emergency_department_indicator TEXT,
    total_charges TEXT,
    total_costs TEXT
);

LOAD DATA LOCAL INFILE
'/Users/zhangkewei/Desktop/IS 451/Group Project/Hospital_Inpatient_Discharges_(SPARCS_De-Identified)__2024_20261127.csv'
INTO TABLE hospital_raw
CHARACTER SET utf8mb4
FIELDS TERMINATED BY ','
OPTIONALLY ENCLOSED BY '"'
LINES TERMINATED BY '\n'
IGNORE 1 LINES
(
    health_service_area,
    hospital_county,
    operating_certificate_number,
    permanent_facility_id,
    facility_name,
    age_group,
    zip_code,
    gender,
    race,
    ethnicity,
    length_of_stay,
    type_of_admission,
    patient_disposition,
    discharge_year,
    ccsr_diagnosis_code,
    ccsr_diagnosis_description,
    ccsr_procedure_code,
    ccsr_procedure_description,
    apr_drg_code,
    apr_drg_description,
    apr_mdc_code,
    apr_mdc_description,
    apr_severity_of_illness_code,
    apr_severity_of_illness_description,
    apr_risk_of_mortality,
    apr_medical_surgical_description,
    payment_typology_1,
    payment_typology_2,
    payment_typology_3,
    birth_weight,
    emergency_department_indicator,
    total_charges,
    @total_costs
)
SET total_costs = TRIM(TRAILING '\r' FROM @total_costs);

SELECT COUNT(*) AS total_rows
FROM hospital_raw;

SELECT *
FROM hospital_raw
LIMIT 10;

DROP TABLE IF EXISTS diabetes_clean;

CREATE TABLE diabetes_clean AS
SELECT
    source_row_id,

    NULLIF(TRIM(health_service_area), '')
        AS health_service_area,

    NULLIF(TRIM(hospital_county), '')
        AS hospital_county,

    NULLIF(TRIM(permanent_facility_id), '')
        AS permanent_facility_id,

    NULLIF(TRIM(facility_name), '')
        AS facility_name,

    NULLIF(TRIM(age_group), '')
        AS age_group,

    NULLIF(TRIM(zip_code), '')
        AS zip_code,

    CASE
        WHEN TRIM(gender) IN ('', 'U') THEN NULL
        ELSE TRIM(gender)
    END AS gender,

    NULLIF(TRIM(race), '')
        AS race,

    CASE
        WHEN TRIM(ethnicity) IN ('', 'Unknown') THEN NULL
        ELSE TRIM(ethnicity)
    END AS ethnicity,

    CAST(TRIM(length_of_stay) AS UNSIGNED)
        AS length_of_stay_days,

    CASE
        WHEN TRIM(type_of_admission) IN ('', 'Not Available')
            THEN NULL
        ELSE TRIM(type_of_admission)
    END AS type_of_admission,

    NULLIF(TRIM(patient_disposition), '')
        AS patient_disposition,

    TRIM(ccsr_diagnosis_code)
        AS ccsr_diagnosis_code,

    NULLIF(TRIM(ccsr_diagnosis_description), '')
        AS ccsr_diagnosis_description,

    NULLIF(TRIM(ccsr_procedure_code), '')
        AS ccsr_procedure_code,

    NULLIF(TRIM(ccsr_procedure_description), '')
        AS ccsr_procedure_description,

    NULLIF(TRIM(apr_drg_code), '')
        AS apr_drg_code,

    NULLIF(TRIM(apr_drg_description), '')
        AS apr_drg_description,

    NULLIF(TRIM(apr_mdc_code), '')
        AS apr_mdc_code,

    NULLIF(TRIM(apr_mdc_description), '')
        AS apr_mdc_description,

    CAST(TRIM(apr_severity_of_illness_code) AS UNSIGNED)
        AS apr_severity_of_illness_code,

    NULLIF(TRIM(apr_severity_of_illness_description), '')
        AS apr_severity_of_illness_description,

    NULLIF(TRIM(apr_risk_of_mortality), '')
        AS apr_risk_of_mortality,

    NULLIF(TRIM(apr_medical_surgical_description), '')
        AS apr_medical_surgical_description,

    NULLIF(TRIM(emergency_department_indicator), '')
        AS emergency_department_indicator,

    CAST(TRIM(total_charges) AS DECIMAL(15, 2))
        AS total_charges,

    CAST(TRIM(total_costs) AS DECIMAL(15, 2))
        AS total_costs,

    CASE
        WHEN CAST(TRIM(length_of_stay) AS UNSIGNED) > 7
            THEN 1
        ELSE 0
    END AS long_stay,

    CAST(
        CAST(TRIM(total_costs) AS DECIMAL(15, 2))
        / NULLIF(CAST(TRIM(length_of_stay) AS UNSIGNED), 0)
        AS DECIMAL(15, 2)
    ) AS cost_per_day

FROM hospital_raw
WHERE TRIM(ccsr_diagnosis_code) IN ('END002', 'END003')
  AND TRIM(length_of_stay) <> '120+';

ALTER TABLE diabetes_clean
ADD PRIMARY KEY (source_row_id);


SELECT COUNT(*) AS total_rows
FROM diabetes_clean;

SELECT COUNT(*) AS total_columns
FROM information_schema.columns
WHERE table_schema = 'hospital_project'
  AND table_name = 'diabetes_clean';
  
ALTER TABLE diabetes_clean
DROP COLUMN long_stay,
ADD COLUMN above_mean_stay TINYINT;

UPDATE diabetes_clean
CROSS JOIN (
    SELECT AVG(length_of_stay_days) AS mean_stay
    FROM diabetes_clean
) AS average_stay
SET above_mean_stay =
    (length_of_stay_days > average_stay.mean_stay);