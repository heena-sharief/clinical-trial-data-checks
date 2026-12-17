-- EC02: Randomized outside the age limits (Critical)
-- The protocol allows ages 18 to 75. Screen failures are fine, so only randomized subjects count.

SELECT dm.USUBJID, '' AS VISIT, 'Age ' || dm.AGE AS finding
FROM dm
WHERE dm.ARMCD IS NOT NULL
  AND dm.AGE NOT BETWEEN 18 AND 75;
