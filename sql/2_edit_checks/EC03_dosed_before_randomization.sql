-- EC03: Dosed before randomization (Critical)
-- A subject can't get study drug until the randomization system assigns a dose.

SELECT dm.USUBJID, '' AS VISIT,
       'First dose ' || dm.RFSTDTC || ', randomized ' || ds.DSSTDTC AS finding
FROM dm
JOIN ds ON ds.USUBJID = dm.USUBJID AND ds.DSDECOD = 'RANDOMIZED'
WHERE dm.RFSTDTC < ds.DSSTDTC;
