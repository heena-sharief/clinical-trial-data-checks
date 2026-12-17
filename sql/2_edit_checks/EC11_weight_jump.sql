-- EC11: Weight changed more than 15% (Major)
-- Catches pounds entered as kilograms. 170 is a believable weight in either unit, so a simple
-- range check misses it. This compares each weight to the subject's own middle value instead.
-- The 1.0 matters. Without it SQLite does whole number division, so 77 / 79 becomes 0
-- and a normal weight gets flagged.

WITH ranked AS (
    SELECT USUBJID, VSSTRESN,
           ROW_NUMBER() OVER (PARTITION BY USUBJID ORDER BY VSSTRESN) AS position,
           COUNT(*)     OVER (PARTITION BY USUBJID) AS total
    FROM vs
    WHERE VSTESTCD = 'WEIGHT'
),
usual AS (
    SELECT USUBJID, VSSTRESN AS usual_weight
    FROM ranked
    WHERE position = (total + 1) / 2
)
SELECT vs.USUBJID, vs.VISIT,
       vs.VSORRES || ' ' || vs.VSORRESU || ', usually about ' || ROUND(u.usual_weight, 1) || ' kg' AS finding
FROM vs
JOIN usual u ON u.USUBJID = vs.USUBJID
WHERE vs.VSTESTCD = 'WEIGHT'
  AND ABS(1.0 * vs.VSSTRESN / u.usual_weight - 1) > 0.15;
