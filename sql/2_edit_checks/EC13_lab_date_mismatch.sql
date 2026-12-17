-- EC13: Lab date does not match the visit (Minor)
-- The visit date comes from the site and the sample date comes from the lab. They should agree.

SELECT DISTINCT lb.USUBJID, lb.VISIT,
       'Lab ' || lb.LBDTC || ', visit ' || sv.SVSTDTC AS finding
FROM lb
JOIN sv ON sv.USUBJID = lb.USUBJID AND sv.VISITNUM = lb.VISITNUM
WHERE lb.LBDTC <> sv.SVSTDTC;
