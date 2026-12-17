-- EC06: Visits out of order (Major)
-- A later visit can't have an earlier date. This is usually a typo in the month or day.

WITH ordered AS (
    SELECT USUBJID, VISIT, SVSTDTC,
           LAG(VISIT)   OVER (PARTITION BY USUBJID ORDER BY VISITNUM) AS last_visit,
           LAG(SVSTDTC) OVER (PARTITION BY USUBJID ORDER BY VISITNUM) AS last_date
    FROM sv
)
SELECT USUBJID, VISIT,
       SVSTDTC || ' is before ' || last_visit || ' on ' || last_date AS finding
FROM ordered
WHERE SVSTDTC < last_date;
