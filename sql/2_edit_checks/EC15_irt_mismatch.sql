-- EC15: Randomization system does not match the site (Critical)
-- Two systems hold the randomization. The date should match, and the dose given should be the dose assigned.
-- EC03 already covers dosing before randomization.

SELECT dm.USUBJID, '' AS VISIT,
       CASE WHEN i.RANDDT <> ds.DSSTDTC
            THEN 'Randomized ' || i.RANDDT || ' in IRT, ' || ds.DSSTDTC || ' at site'
            ELSE 'Assigned ' || dm.ARM || ', given ' || dm.ACTARM END AS finding
FROM irt_randomization i
JOIN dm      ON dm.SUBJID = i.SUBJID
LEFT JOIN ds ON ds.USUBJID = dm.USUBJID AND ds.DSDECOD = 'RANDOMIZED'
WHERE i.RANDDT <> ds.DSSTDTC
   OR dm.ARMCD <> dm.ACTARMCD;
