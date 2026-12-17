-- Is the SDTM output built correctly?
-- The edit checks look for problems in the data. These look for problems in my own mapping.
-- Every count should be 0.

SELECT 'Form rows lost or added in mapping' AS test,
       ABS((SELECT COUNT(*) FROM dm) - (SELECT COUNT(*) FROM edc_dm))
     + ABS((SELECT COUNT(*) FROM ds) - (SELECT COUNT(*) FROM edc_ds))
     + ABS((SELECT COUNT(*) FROM sv) - (SELECT COUNT(*) FROM edc_sv))
     + ABS((SELECT COUNT(*) FROM lb) - (SELECT COUNT(*) FROM lab_results))
     + ABS((SELECT COUNT(*) FROM ex) - (SELECT COUNT(*) FROM edc_ex))
     + ABS((SELECT COUNT(*) FROM ae) - (SELECT COUNT(*) FROM edc_ae))
     + ABS((SELECT COUNT(*) FROM vs) - (SELECT COUNT(SYSBP) + COUNT(DIABP) + COUNT(PULSE) + COUNT(TEMP) + COUNT(WEIGHT) + COUNT(HEIGHT) FROM edc_vs)) AS problems
UNION ALL SELECT 'Subject appears twice in DM',
       (SELECT COUNT(*) - COUNT(DISTINCT USUBJID) FROM dm)
UNION ALL SELECT 'Sequence number repeated within a subject',
       (SELECT COUNT(*) - COUNT(DISTINCT USUBJID || '/' || VSSEQ) FROM vs)
     + (SELECT COUNT(*) - COUNT(DISTINCT USUBJID || '/' || LBSEQ) FROM lb)
     + (SELECT COUNT(*) - COUNT(DISTINCT USUBJID || '/' || AESEQ) FROM ae)
     + (SELECT COUNT(*) - COUNT(DISTINCT USUBJID || '/' || EXSEQ) FROM ex)
     + (SELECT COUNT(*) - COUNT(DISTINCT USUBJID || '/' || DSSEQ) FROM ds)
UNION ALL SELECT 'Study day of 0',
       (SELECT COUNT(*) FROM sv WHERE SVSTDY = 0) + (SELECT COUNT(*) FROM vs WHERE VSDY = 0)
     + (SELECT COUNT(*) FROM lb WHERE LBDY = 0) + (SELECT COUNT(*) FROM ds WHERE DSSTDY = 0)
     + (SELECT COUNT(*) FROM ae WHERE AESTDY = 0) + (SELECT COUNT(*) FROM ex WHERE EXSTDY = 0)
UNION ALL SELECT 'Date that could not be read',
       (SELECT COUNT(*) FROM clean_dates
        WHERE iso IS NULL OR NOT (iso GLOB '[0-9][0-9][0-9][0-9]-[0-1][0-9]'
                               OR iso GLOB '[0-9][0-9][0-9][0-9]-[0-1][0-9]-[0-3][0-9]'))
UNION ALL SELECT 'Adverse event term with no standard term',
       (SELECT COUNT(*) FROM ae WHERE AEDECOD IS NULL)
UNION ALL SELECT 'Randomized subject with no arm, or no reason for a blank arm',
       (SELECT COUNT(*) FROM dm WHERE (ARMCD IS NULL) = (ARMNRS IS NULL))
UNION ALL SELECT 'More than one baseline value for a vital sign',
       (SELECT COUNT(*) FROM (SELECT 1 FROM vs WHERE VSLOBXFL = 'Y' GROUP BY USUBJID, VSTESTCD HAVING COUNT(*) > 1));
