-- EC16: Left for an adverse event that is not recorded (Critical)
-- If someone left because of an adverse event, there should be one that says the drug was stopped.

SELECT ds.USUBJID, '' AS VISIT, 'Left on ' || ds.DSSTDTC AS finding
FROM ds
WHERE ds.DSDECOD = 'ADVERSE EVENT'
  AND NOT EXISTS (
      SELECT 1 FROM ae
      WHERE ae.USUBJID = ds.USUBJID
        AND ae.AEACN = 'DRUG WITHDRAWN');
