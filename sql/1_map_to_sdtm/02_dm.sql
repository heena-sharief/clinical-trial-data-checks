-- DM: Demographics. One row per subject.
-- Joins three sources: the site's forms, the dosing log and the randomization system (IRT).
-- ARM is the dose they were assigned. ACTARM is the dose they were actually given.

CREATE TABLE dm AS
WITH dosing AS (
    SELECT x.SUBJID, MIN(s.iso) AS first_dose, MAX(e.iso) AS last_dose, MAX(x.EXDSTXT) AS dose
    FROM edc_ex x
    LEFT JOIN clean_dates s ON s.typed = x.EXSTDAT
    LEFT JOIN clean_dates e ON e.typed = x.EXENDAT
    GROUP BY x.SUBJID
),
status AS (
    SELECT d.SUBJID,
           MAX(CASE WHEN d.DSDECOD = 'INFORMED CONSENT OBTAINED' THEN c.iso END) AS consent,
           MAX(CASE WHEN d.DSDECOD NOT IN ('INFORMED CONSENT OBTAINED', 'RANDOMIZED') THEN c.iso END) AS left_study,
           MAX(d.DSDECOD = 'SCREEN FAILURE') AS screen_fail
    FROM edc_ds d
    JOIN clean_dates c ON c.typed = d.DSSTDAT
    GROUP BY d.SUBJID
)
SELECT m.STUDYID,
       'DM'                            AS DOMAIN,
       m.STUDYID || '-' || m.SUBJID    AS USUBJID,
       m.SUBJID,
       x.first_dose                    AS RFSTDTC,
       CASE WHEN t.left_study IS NOT NULL THEN x.last_dose END AS RFENDTC,
       x.first_dose                    AS RFXSTDTC,
       CASE WHEN t.left_study IS NOT NULL THEN x.last_dose END AS RFXENDTC,
       t.consent                       AS RFICDTC,
       t.left_study                    AS RFPENDTC,
       m.SITEID,
       m.AGE,
       'YEARS'                         AS AGEU,
       m.SEX,
       m.RACE,
       m.ETHNIC,
       i.ARMCD,
       CASE i.ARMCD WHEN 'LOW' THEN 'Study Drug 15 mg' WHEN 'HIGH' THEN 'Study Drug 30 mg' END AS ARM,
       CASE x.dose WHEN 15 THEN 'LOW' WHEN 30 THEN 'HIGH' END AS ACTARMCD,
       CASE x.dose WHEN 15 THEN 'Study Drug 15 mg' WHEN 30 THEN 'Study Drug 30 mg' END AS ACTARM,
       CASE WHEN i.ARMCD IS NOT NULL THEN NULL
            WHEN t.screen_fail = 1 THEN 'SCREEN FAILURE'
            ELSE 'NOT ASSIGNED' END    AS ARMNRS,
       'USA'                           AS COUNTRY
FROM edc_dm m
LEFT JOIN dosing x            ON x.SUBJID = m.SUBJID
LEFT JOIN status t            ON t.SUBJID = m.SUBJID
LEFT JOIN irt_randomization i ON i.SUBJID = m.SUBJID;
