-- EC09: Serious event with no causality (Critical)
-- The investigator has to say whether a serious event was related to the drug. Safety reporting has deadlines, so this can't wait.

SELECT USUBJID, '' AS VISIT, AETERM || ' started ' || AESTDTC AS finding
FROM ae
WHERE AESER = 'Y'
  AND AEREL IS NULL;
