-- VS: Vital Signs.
-- The form has one wide row per visit. SDTM wants one row per measurement.
-- VSORRES keeps what the site typed. VSSTRESN holds the same result in one standard unit,
-- because some sites record pounds and Fahrenheit and others record kilograms and Celsius.

CREATE TABLE vs AS
WITH long AS (
    SELECT SUBJID, VISITNUM, VISIT, VSDAT, 1 AS ord, 'SYSBP' AS code, 'Systolic Blood Pressure' AS test, SYSBP AS result, 'mmHg' AS unit FROM edc_vs
    UNION ALL SELECT SUBJID, VISITNUM, VISIT, VSDAT, 2, 'DIABP',  'Diastolic Blood Pressure', DIABP,  'mmHg'      FROM edc_vs
    UNION ALL SELECT SUBJID, VISITNUM, VISIT, VSDAT, 3, 'PULSE',  'Pulse Rate',               PULSE,  'beats/min' FROM edc_vs
    UNION ALL SELECT SUBJID, VISITNUM, VISIT, VSDAT, 4, 'TEMP',   'Temperature',              TEMP,   TEMPU       FROM edc_vs
    UNION ALL SELECT SUBJID, VISITNUM, VISIT, VSDAT, 5, 'WEIGHT', 'Weight',                   WEIGHT, WEIGHTU     FROM edc_vs
    UNION ALL SELECT SUBJID, VISITNUM, VISIT, VSDAT, 6, 'HEIGHT', 'Height',                   HEIGHT, HEIGHTU     FROM edc_vs
),
standard AS (
    SELECT l.*, dm.STUDYID, dm.USUBJID, dm.RFSTDTC, c.iso,
           CASE unit WHEN 'F'  THEN ROUND((result - 32) * 5 / 9.0, 1)
                     WHEN 'lb' THEN ROUND(result * 0.45359237, 1)
                     WHEN 'in' THEN ROUND(result * 2.54, 1)
                     ELSE result END AS std_result,
           CASE unit WHEN 'F' THEN 'C' WHEN 'lb' THEN 'kg' WHEN 'in' THEN 'cm' ELSE unit END AS std_unit
    FROM long l
    JOIN dm            ON dm.SUBJID = l.SUBJID
    JOIN clean_dates c ON c.typed = l.VSDAT
    WHERE l.result IS NOT NULL
),
baseline AS (
    -- The baseline value is the last one on or before the first dose.
    SELECT USUBJID, code, MAX(iso) AS iso
    FROM standard
    WHERE iso <= RFSTDTC
    GROUP BY USUBJID, code
)
SELECT s.STUDYID, 'VS' AS DOMAIN, s.USUBJID,
       ROW_NUMBER() OVER (PARTITION BY s.USUBJID ORDER BY s.VISITNUM, s.ord) AS VSSEQ,
       s.code AS VSTESTCD, s.test AS VSTEST,
       CAST(s.result AS TEXT) AS VSORRES, s.unit AS VSORRESU,
       CAST(s.std_result AS TEXT) AS VSSTRESC, s.std_result AS VSSTRESN, s.std_unit AS VSSTRESU,
       CASE WHEN b.iso IS NOT NULL THEN 'Y' END AS VSLOBXFL,
       s.VISITNUM, s.VISIT, s.iso AS VSDTC,
       CAST(julianday(s.iso) - julianday(s.RFSTDTC) + (s.iso >= s.RFSTDTC) AS INTEGER) AS VSDY
FROM standard s
LEFT JOIN baseline b ON b.USUBJID = s.USUBJID AND b.code = s.code AND b.iso = s.iso;
