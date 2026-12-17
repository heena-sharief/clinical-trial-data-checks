-- EC07: Adverse event ends before it starts (Major)
-- Some end dates only have a month, like 2026-03. Compared as they are, 2026-03 sorts
-- before 2026-03-10, so a correct record looks wrong. Comparing only the part both dates
-- share fixes that.

SELECT USUBJID, '' AS VISIT,
       AETERM || ': started ' || AESTDTC || ', ended ' || AEENDTC AS finding
FROM ae
WHERE substr(AEENDTC, 1, min(length(AESTDTC), length(AEENDTC)))
    < substr(AESTDTC, 1, min(length(AESTDTC), length(AEENDTC)));
