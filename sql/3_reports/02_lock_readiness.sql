-- Which subjects are ready for database lock?
-- A subject is ready when they have finished the study and have no open queries.

SELECT dm.USUBJID,
       dm.SITEID AS site,
       CASE WHEN dm.RFPENDTC IS NULL AND dm.RFSTDTC IS NULL THEN 'In screening'
            WHEN dm.RFPENDTC IS NULL THEN 'On treatment'
            ELSE (SELECT DSDECOD FROM ds WHERE ds.USUBJID = dm.USUBJID AND ds.DSCAT = 'DISPOSITION EVENT') END AS study_status,
       (SELECT COUNT(*) FROM query_log q WHERE q.subject = dm.USUBJID) AS open_queries,
       CASE WHEN dm.RFPENDTC IS NULL THEN 'Still in study'
            WHEN EXISTS (SELECT 1 FROM query_log q WHERE q.subject = dm.USUBJID) THEN 'Waiting on queries'
            ELSE 'Ready to lock' END AS lock_status
FROM dm
ORDER BY dm.USUBJID;
