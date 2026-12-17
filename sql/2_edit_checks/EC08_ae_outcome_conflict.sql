-- EC08: Adverse event outcome and end date conflict (Major)
-- Recovered needs an end date. Not recovered can't have one.

SELECT USUBJID, '' AS VISIT,
       AETERM || ': ' || AEOUT || ', end date ' || COALESCE(AEENDTC, 'blank') AS finding
FROM ae
WHERE (AEOUT = 'RECOVERED/RESOLVED' AND AEENDTC IS NULL)
   OR (AEOUT = 'NOT RECOVERED/NOT RESOLVED' AND AEENDTC IS NOT NULL);
