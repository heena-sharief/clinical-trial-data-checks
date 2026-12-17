-- EC14: High liver test with no adverse event (Critical)
-- ALT or AST over 3 times the upper limit can be a sign of liver injury.
-- The check looks for a liver event within 14 days, so sites that reported it are left alone.

SELECT lb.USUBJID, lb.VISIT,
       lb.LBTESTCD || ' ' || lb.LBORRES || ', ' || ROUND(1.0 * lb.LBSTRESN / lb.LBSTNRHI, 1) || ' times the upper limit' AS finding
FROM lb
WHERE lb.LBTESTCD IN ('ALT', 'AST')
  AND lb.LBSTRESN > 3 * lb.LBSTNRHI
  AND lb.LBDY > 1
  AND NOT EXISTS (
      SELECT 1 FROM ae
      WHERE ae.USUBJID = lb.USUBJID
        AND ae.AEDECOD = 'Hepatic enzyme increased'
        AND ABS(julianday(ae.AESTDTC) - julianday(lb.LBDTC)) <= 14);
