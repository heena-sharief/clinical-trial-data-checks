-- EC17: Dosing recorded after leaving the study (Major)
-- Nobody should be dosed after they leave the study.

SELECT ex.USUBJID, '' AS VISIT,
       'Last dose ' || ex.EXENDTC || ', left ' || dm.RFPENDTC AS finding
FROM ex
JOIN dm ON dm.USUBJID = ex.USUBJID
WHERE ex.EXENDTC > dm.RFPENDTC;
