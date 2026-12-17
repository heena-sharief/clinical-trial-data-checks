-- EC01: Screening done before consent (Critical)
-- No study procedure can happen before the subject signs consent.

SELECT dm.USUBJID, '' AS VISIT,
       'Screening ' || sv.SVSTDTC || ', consent ' || dm.RFICDTC AS finding
FROM dm
JOIN sv ON sv.USUBJID = dm.USUBJID AND sv.VISIT = 'SCREENING'
WHERE sv.SVSTDTC < dm.RFICDTC;
