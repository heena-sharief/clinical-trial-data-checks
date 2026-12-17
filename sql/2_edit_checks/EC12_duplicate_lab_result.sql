-- EC12: Two results for one lab test (Minor)
-- Each test should have one result per visit. This one goes to the lab, not the site.

SELECT USUBJID, VISIT,
       LBTESTCD || ': ' || GROUP_CONCAT(LBORRES, ' and ') AS finding
FROM lb
GROUP BY USUBJID, VISITNUM, VISIT, LBTESTCD
HAVING COUNT(*) > 1;
