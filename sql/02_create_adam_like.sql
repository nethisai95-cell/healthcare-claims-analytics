-- Healthcare Claims Analytics — 02 ADaM-like datasets (ADSL and ADCE)
-- Synthetic data only.
-- Derived variables are defined here, in the code, so they can be reviewed.
--
-- ADSL (one row per subject):
--   NCLAIMS   = count of claims in CE for the subject
--   TOTCLAIM  = sum of claim_amt in CE for the subject (0 if no claims)
--   TOTPAID   = sum of paid_amt in CE for the subject (0 if no claims)
--   PAIDRATIO = TOTPAID / TOTCLAIM when TOTCLAIM > 0, otherwise NULL
--
-- ADCE (one row per claim):
--   DAYSFROMENROL = claim_date - enrol_date, in days
--   PAIDRATIO     = paid_amt / claim_amt when claim_amt > 0, otherwise NULL
--   HIGHCOSTFL    = 'Y' when claim_amt >= 1000, otherwise 'N'

CREATE TABLE ADSL AS
SELECT
    d.usubjid,
    d.age,
    d.agegr1,
    d.sex,
    d.enrol_date,
    COUNT(c.claim_id) AS nclaims,
    COALESCE(SUM(c.claim_amt), 0) AS totclaim,
    COALESCE(SUM(c.paid_amt), 0) AS totpaid,
    CASE
        WHEN COALESCE(SUM(c.claim_amt), 0) > 0
        THEN ROUND(COALESCE(SUM(c.paid_amt), 0) / SUM(c.claim_amt), 4)
        ELSE NULL
    END AS paidratio
FROM DM d
LEFT JOIN CE c ON c.usubjid = d.usubjid
GROUP BY d.usubjid, d.age, d.agegr1, d.sex, d.enrol_date;

CREATE TABLE ADCE AS
SELECT
    c.claim_id,
    c.usubjid,
    d.agegr1,
    d.sex,
    c.claim_date,
    d.enrol_date,
    c.claim_date - d.enrol_date AS daysfromenrol,
    c.diag_group,
    c.proc_group,
    c.claim_amt,
    c.paid_amt,
    CASE
        WHEN c.claim_amt > 0 THEN ROUND(c.paid_amt / c.claim_amt, 4)
        ELSE NULL
    END AS paidratio,
    CASE WHEN c.claim_amt >= 1000 THEN 'Y' ELSE 'N' END AS highcostfl
FROM CE c
JOIN DM d ON d.usubjid = c.usubjid;

-- Traceability checks. Expected results: ADSL 10 rows, ADCE 20 rows.
SELECT COUNT(*) AS adsl_rows FROM ADSL;
SELECT COUNT(*) AS adce_rows FROM ADCE;
SELECT COUNT(*) AS adce_without_adsl
FROM ADCE a
LEFT JOIN ADSL s ON s.usubjid = a.usubjid
WHERE s.usubjid IS NULL;
