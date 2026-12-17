-- EC10: Blood pressure values swapped (Major)
-- Systolic is always the higher number.

SELECT s.USUBJID, s.VISIT,
       'Systolic ' || s.VSORRES || ', diastolic ' || d.VSORRES AS finding
FROM vs s
JOIN vs d ON d.USUBJID = s.USUBJID AND d.VISITNUM = s.VISITNUM AND d.VSTESTCD = 'DIABP'
WHERE s.VSTESTCD = 'SYSBP'
  AND s.VSSTRESN <= d.VSSTRESN;
