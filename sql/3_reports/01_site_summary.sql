-- Which sites need help?
-- Raw query counts make big sites look bad, so this divides by the number of visits.

SELECT dm.SITEID AS site,
       COUNT(DISTINCT dm.USUBJID) AS screened,
       COUNT(DISTINCT CASE WHEN dm.ARMCD IS NOT NULL THEN dm.USUBJID END) AS randomized,
       (SELECT COUNT(*) FROM sv JOIN dm d ON d.USUBJID = sv.USUBJID WHERE d.SITEID = dm.SITEID) AS visits,
       (SELECT COUNT(*) FROM query_log q WHERE q.site = dm.SITEID) AS open_queries,
       (SELECT COUNT(*) FROM query_log q WHERE q.site = dm.SITEID AND q.severity = 'Critical') AS critical,
       ROUND(100.0 * (SELECT COUNT(*) FROM query_log q WHERE q.site = dm.SITEID)
             / (SELECT COUNT(*) FROM sv JOIN dm d ON d.USUBJID = sv.USUBJID WHERE d.SITEID = dm.SITEID), 1) AS queries_per_100_visits
FROM dm
GROUP BY dm.SITEID
ORDER BY queries_per_100_visits DESC;
