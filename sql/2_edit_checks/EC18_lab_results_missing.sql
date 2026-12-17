-- EC18: Visit happened but no lab results (Major)
-- Every scheduled visit includes a blood draw. This starts from the visits and looks for labs that never arrived.

SELECT sv.USUBJID, sv.VISIT, 'Visit on ' || sv.SVSTDTC AS finding
FROM sv
JOIN visit_schedule p ON p.VISITNUM = sv.VISITNUM
LEFT JOIN lb ON lb.USUBJID = sv.USUBJID AND lb.VISITNUM = sv.VISITNUM
WHERE lb.USUBJID IS NULL;
