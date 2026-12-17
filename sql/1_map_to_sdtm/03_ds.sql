-- DS: Disposition. Consent, randomization, and how each subject left the study.
-- Study day has no day 0. The first dose is day 1 and the day before it is day -1.

CREATE TABLE ds AS
SELECT d.STUDYID, 'DS' AS DOMAIN, dm.USUBJID,
       ROW_NUMBER() OVER (PARTITION BY dm.USUBJID ORDER BY c.iso, d.rowid) AS DSSEQ,
       d.DSDECOD AS DSTERM,
       d.DSDECOD,
       CASE WHEN d.DSDECOD IN ('INFORMED CONSENT OBTAINED', 'RANDOMIZED')
            THEN 'PROTOCOL MILESTONE' ELSE 'DISPOSITION EVENT' END AS DSCAT,
       c.iso AS DSSTDTC,
       CAST(julianday(c.iso) - julianday(dm.RFSTDTC) + (c.iso >= dm.RFSTDTC) AS INTEGER) AS DSSTDY
FROM edc_ds d
JOIN dm            ON dm.SUBJID = d.SUBJID
JOIN clean_dates c ON c.typed = d.DSSTDAT;
