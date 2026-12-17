-- SV: Subject Visits. One row per visit that happened.

CREATE TABLE sv AS
SELECT v.STUDYID, 'SV' AS DOMAIN, dm.USUBJID, v.VISITNUM, v.VISIT,
       p.target_day AS VISITDY,
       c.iso AS SVSTDTC,
       c.iso AS SVENDTC,
       CAST(julianday(c.iso) - julianday(dm.RFSTDTC) + (c.iso >= dm.RFSTDTC) AS INTEGER) AS SVSTDY
FROM edc_sv v
JOIN dm                    ON dm.SUBJID = v.SUBJID
JOIN clean_dates c         ON c.typed = v.VISDAT
LEFT JOIN visit_schedule p ON p.VISITNUM = v.VISITNUM;
