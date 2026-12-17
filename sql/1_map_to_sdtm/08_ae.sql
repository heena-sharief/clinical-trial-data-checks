-- AE: Adverse Events.
-- AETERM keeps the site's exact words. AEDECOD groups words that mean the same thing.
-- A real study codes these with MedDRA, which needs a license, so ae_terms is a small stand-in I made up.
-- Study day is left blank when the day of the month is unknown.

CREATE TABLE ae AS
SELECT a.STUDYID, 'AE' AS DOMAIN, dm.USUBJID,
       ROW_NUMBER() OVER (PARTITION BY dm.USUBJID ORDER BY s.iso, a.AESPID) AS AESEQ,
       CAST(a.AESPID AS TEXT) AS AESPID,
       a.AETERM, t.AEDECOD, a.AESEV, a.AESER, a.AEACN, a.AEREL, a.AEOUT,
       s.iso AS AESTDTC, e.iso AS AEENDTC,
       CASE WHEN length(s.iso) = 10 THEN
            CAST(julianday(s.iso) - julianday(dm.RFSTDTC) + (s.iso >= dm.RFSTDTC) AS INTEGER) END AS AESTDY,
       CASE WHEN length(e.iso) = 10 THEN
            CAST(julianday(e.iso) - julianday(dm.RFSTDTC) + (e.iso >= dm.RFSTDTC) AS INTEGER) END AS AEENDY
FROM edc_ae a
JOIN dm                 ON dm.SUBJID = a.SUBJID
JOIN clean_dates s      ON s.typed = a.AESTDAT
LEFT JOIN clean_dates e ON e.typed = a.AEENDAT
LEFT JOIN ae_terms t    ON t.AETERM = lower(a.AETERM);
