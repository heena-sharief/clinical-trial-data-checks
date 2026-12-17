-- Sites type dates like 14-FEB-2026. SDTM needs 2026-02-14.
-- If the day is unknown (UN-FEB-2026), SDTM keeps only what is known: 2026-02.
-- Doing this once in a lookup table keeps every other query short.

CREATE TABLE clean_dates AS
WITH all_dates AS (
    SELECT VISDAT AS typed FROM edc_sv
    UNION SELECT VSDAT   FROM edc_vs
    UNION SELECT DSSTDAT FROM edc_ds
    UNION SELECT EXSTDAT FROM edc_ex
    UNION SELECT EXENDAT FROM edc_ex
    UNION SELECT AESTDAT FROM edc_ae
    UNION SELECT AEENDAT FROM edc_ae
),
split AS (
    SELECT typed,
           substr(typed, 1, 2) AS dd,
           substr(typed, 8, 4) AS yyyy,
           CASE substr(typed, 4, 3)
               WHEN 'JAN' THEN '01' WHEN 'FEB' THEN '02' WHEN 'MAR' THEN '03' WHEN 'APR' THEN '04'
               WHEN 'MAY' THEN '05' WHEN 'JUN' THEN '06' WHEN 'JUL' THEN '07' WHEN 'AUG' THEN '08'
               WHEN 'SEP' THEN '09' WHEN 'OCT' THEN '10' WHEN 'NOV' THEN '11' WHEN 'DEC' THEN '12'
           END AS mm
    FROM all_dates
    WHERE typed IS NOT NULL
)
SELECT typed,
       CASE WHEN dd = 'UN' THEN yyyy || '-' || mm
            ELSE yyyy || '-' || mm || '-' || dd END AS iso
FROM split;
