-- EC05: Expected visit missing (Major)
-- A visit only counts as missing if its window had closed before the data was pulled
-- and before the subject left the study. Otherwise people who left look like they skipped visits.

SELECT dm.USUBJID, p.VISIT,
       'Due ' || date(dm.RFSTDTC, '+' || (p.target_day - 1) || ' days') AS finding
FROM dm
CROSS JOIN visit_schedule p
CROSS JOIN study_info i
LEFT JOIN sv ON sv.USUBJID = dm.USUBJID AND sv.VISITNUM = p.VISITNUM
WHERE dm.RFSTDTC IS NOT NULL
  AND p.target_day > 1
  AND sv.USUBJID IS NULL
  AND date(dm.RFSTDTC, '+' || (p.target_day - 1 + p.window_days) || ' days') <= i.cutoff_date
  AND (dm.RFPENDTC IS NULL
       OR date(dm.RFSTDTC, '+' || (p.target_day - 1 + p.window_days) || ' days') < dm.RFPENDTC);
