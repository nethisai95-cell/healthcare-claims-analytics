-- Healthcare Claims Analytics — 03 TLF-style summary tables
-- Synthetic data only. These are summary tables in the style of
-- Tables, Listings, and Figures (TLFs); they are not a submission.

-- Table 1: Subjects by age group and sex (from ADSL)
SELECT
    agegr1 AS age_group,
    sex,
    COUNT(*) AS subjects,
    ROUND(AVG(age), 1) AS mean_age
FROM ADSL
GROUP BY agegr1, sex
ORDER BY agegr1, sex;

-- Table 2: Claims and amounts by diagnosis group (from ADCE)
SELECT
    diag_group,
    COUNT(*) AS claims,
    COUNT(DISTINCT usubjid) AS subjects_with_claims,
    ROUND(SUM(claim_amt), 2) AS total_claimed,
    ROUND(SUM(paid_amt), 2) AS total_paid,
    ROUND(SUM(paid_amt) / NULLIF(SUM(claim_amt), 0), 4) AS paid_ratio
FROM ADCE
GROUP BY diag_group
ORDER BY total_claimed DESC;

-- Table 3: Paid ratio by age group (from ADSL)
SELECT
    agegr1 AS age_group,
    COUNT(*) AS subjects,
    SUM(nclaims) AS claims,
    ROUND(SUM(totclaim), 2) AS total_claimed,
    ROUND(SUM(totpaid), 2) AS total_paid,
    ROUND(SUM(totpaid) / NULLIF(SUM(totclaim), 0), 4) AS paid_ratio
FROM ADSL
GROUP BY agegr1
ORDER BY agegr1;

-- Table 4: High-cost claims (claim_amt >= 1000)
SELECT
    highcostfl AS high_cost_flag,
    COUNT(*) AS claims,
    ROUND(SUM(claim_amt), 2) AS total_claimed,
    ROUND(SUM(paid_amt), 2) AS total_paid
FROM ADCE
GROUP BY highcostfl
ORDER BY highcostfl;
