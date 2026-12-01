-- Healthcare Claims Analytics — 01 SDTM-like tables (DM and CE)
-- Synthetic data only. No real patient data.
-- DM: one row per subject. CE: one row per claim event.

CREATE TABLE DM (
    usubjid VARCHAR(20) NOT NULL PRIMARY KEY,
    age INT,
    agegr1 VARCHAR(20),
    sex VARCHAR(10),
    enrol_date DATE
);

CREATE TABLE CE (
    usubjid VARCHAR(20) NOT NULL,
    claim_id VARCHAR(20) NOT NULL PRIMARY KEY,
    claim_date DATE NOT NULL,
    diag_group VARCHAR(50),
    proc_group VARCHAR(50),
    claim_amt NUMBER(10, 2),
    paid_amt NUMBER(10, 2)
);

-- Subjects: 10 synthetic subjects
INSERT INTO DM (usubjid, age, agegr1, sex, enrol_date) VALUES
('S001', 34, '18-44', 'F', DATE '2025-11-01'),
('S002', 52, '45-64', 'M', DATE '2025-11-03'),
('S003', 67, '65+', 'F', DATE '2025-11-05'),
('S004', 41, '18-44', 'M', DATE '2025-11-10'),
('S005', 58, '45-64', 'F', DATE '2025-11-12'),
('S006', 29, '18-44', 'F', DATE '2025-11-15'),
('S007', 73, '65+', 'M', DATE '2025-11-18'),
('S008', 47, '45-64', 'M', DATE '2025-11-20'),
('S009', 61, '45-64', 'F', DATE '2025-11-22'),
('S010', 38, '18-44', 'M', DATE '2025-11-25');

-- Claims: 20 synthetic claims
INSERT INTO CE (usubjid, claim_id, claim_date, diag_group, proc_group, claim_amt, paid_amt) VALUES
('S001', 'CL001', DATE '2026-01-05', 'Cardiology', 'Imaging', 850.00, 680.00),
('S001', 'CL002', DATE '2026-01-20', 'General', 'Laboratory', 120.00, 96.00),
('S002', 'CL003', DATE '2026-01-06', 'Orthopaedics', 'Surgery', 4200.00, 3360.00),
('S002', 'CL004', DATE '2026-01-28', 'Cardiology', 'Imaging', 950.00, 760.00),
('S003', 'CL005', DATE '2026-01-08', 'Cardiology', 'Laboratory', 300.00, 240.00),
('S003', 'CL006', DATE '2026-02-02', 'General', 'Consultation', 180.00, 144.00),
('S004', 'CL007', DATE '2026-01-10', 'Orthopaedics', 'Imaging', 1100.00, 880.00),
('S004', 'CL008', DATE '2026-02-05', 'General', 'Laboratory', 95.00, 76.00),
('S005', 'CL009', DATE '2026-01-12', 'Cardiology', 'Surgery', 3800.00, 3040.00),
('S005', 'CL010', DATE '2026-02-10', 'General', 'Consultation', 150.00, 120.00),
('S006', 'CL011', DATE '2026-01-15', 'General', 'Laboratory', 110.00, 88.00),
('S006', 'CL012', DATE '2026-02-12', 'Orthopaedics', 'Imaging', 720.00, 576.00),
('S007', 'CL013', DATE '2026-01-18', 'Cardiology', 'Imaging', 980.00, 784.00),
('S007', 'CL014', DATE '2026-02-15', 'General', 'Consultation', 160.00, 128.00),
('S008', 'CL015', DATE '2026-01-22', 'Orthopaedics', 'Surgery', 5100.00, 4080.00),
('S008', 'CL016', DATE '2026-02-18', 'Cardiology', 'Laboratory', 260.00, 208.00),
('S009', 'CL017', DATE '2026-01-25', 'General', 'Laboratory', 130.00, 104.00),
('S009', 'CL018', DATE '2026-02-20', 'Cardiology', 'Imaging', 890.00, 712.00),
('S010', 'CL019', DATE '2026-01-28', 'Orthopaedics', 'Imaging', 640.00, 512.00),
('S010', 'CL020', DATE '2026-02-22', 'General', 'Consultation', 140.00, 112.00);

-- Check: every claim has a subject in DM. Expected result: 0.
SELECT COUNT(*) AS claims_without_subject
FROM CE c
LEFT JOIN DM d ON d.usubjid = c.usubjid
WHERE d.usubjid IS NULL;

-- Check: claim amounts are not negative. Expected result: 0.
SELECT COUNT(*) AS negative_claim_amounts
FROM CE
WHERE claim_amt < 0 OR paid_amt < 0 OR paid_amt > claim_amt;
