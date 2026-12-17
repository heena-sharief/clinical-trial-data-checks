-- EX: Exposure. One row for each stretch of dosing between visits.

CREATE TABLE ex AS
SELECT x.STUDYID, 'EX' AS DOMAIN, dm.USUBJID,
       ROW_NUMBER() OVER (PARTITION BY dm.USUBJID ORDER BY s.iso) AS EXSEQ,
       x.EXTRT, x.EXDSTXT AS EXDOSE, x.EXDOSU, 'TABLET' AS EXDOSFRM, 'QD' AS EXDOSFRQ, 'ORAL' AS EXROUTE,
       s.iso AS EXSTDTC, e.iso AS EXENDTC,
       CAST(julianday(s.iso) - julianday(dm.RFSTDTC) + (s.iso >= dm.RFSTDTC) AS INTEGER) AS EXSTDY,
       CAST(julianday(e.iso) - julianday(dm.RFSTDTC) + (e.iso >= dm.RFSTDTC) AS INTEGER) AS EXENDY
FROM edc_ex x
JOIN dm                 ON dm.SUBJID = x.SUBJID
JOIN clean_dates s      ON s.typed = x.EXSTDAT
LEFT JOIN clean_dates e ON e.typed = x.EXENDAT;
