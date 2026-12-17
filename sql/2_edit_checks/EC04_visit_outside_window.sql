-- EC04: Visit outside its window (Minor)
-- Visits can be 3 days early or late. Unscheduled visits have no window, so the join drops them.

SELECT sv.USUBJID, sv.VISIT,
       'Day ' || sv.SVSTDY || ', expected day ' || p.target_day || ' plus or minus ' || p.window_days AS finding
FROM sv
JOIN visit_schedule p ON p.VISITNUM = sv.VISITNUM
WHERE ABS(sv.SVSTDY - p.target_day) > p.window_days;
