# Healthcare Claims Analytics — SDTM-like, ADaM-like, and TLF-style Outputs

Synthetic healthcare claims turned into traceable, analysis-ready
datasets and summary tables — in the style of clinical programming
work, with every result traceable back to its source row.

> **Synthetic data only.** No real patient data, no real claims, and
> no employer or client data are used. This project is **not a CDISC
> submission** and does not claim CDISC compliance.

## Problem

Claims data arrives as flat files: one row per subject, one row per
claim, with no link between a summary number and the records behind
it. When a reviewer asks "where did this total come from?", a
spreadsheet total is not an answer.

This project shows the disciplined alternative used in clinical
programming: load source data into standardised, SDTM-like tables,
derive analysis-ready, ADaM-like datasets with every derivation
written down in the code, and then build summary tables (TLFs) only
from those derived datasets — so any number in a table can be traced
back through the analysis dataset, to the source table, to the
original CSV row.

## Real-world use case

In clinical programming and healthcare analytics, the same pattern
applies wherever a regulated or audited result is produced:

- **Traceability:** a TLF cell must be explainable — which subjects,
  which claims, which derivation produced it. Here, `ADSL`/`ADCE`
  keep their source `usubjid` and `claim_id`, so the chain
  TLF → ADaM-like → SDTM-like → CSV is unbroken.
- **Pre-specified derivations:** derived variables are defined in
  the code before the tables are built (`PAIDRATIO`,
  `HIGHCOSTFL`, `DAYSFROMENROL`), not invented while formatting a
  table. Changing a derivation requires a documented reason — see
  [CONTRIBUTING.md](CONTRIBUTING.md).
- **Quality gates before reporting:** orphan records, negative
  amounts, and paid amounts above claimed amounts stop the run
  before any table is produced. See
  [docs/RUNBOOK.md](docs/RUNBOOK.md) for the full gate list and
  the failure/recovery steps.
- **Two independent implementations of the same definitions:**
  the SQL pipeline and the SAS program mirror each other exactly,
  so a definition can be checked in either language.

The dataset here is deliberately tiny (10 subjects, 20 claims) so
the whole chain can be checked by hand. The structure, not the
size, is the point.

## Architecture

```mermaid
flowchart LR
    CSV["CSV source files<br/>sample_subjects.csv (10)<br/>sample_claims.csv (20)"]
    DM["SDTM-like<br/>DM — 1 row / subject<br/>CE — 1 row / claim"]
    ADAM["ADaM-like<br/>ADSL — 1 row / subject<br/>ADCE — 1 row / claim"]
    TLF["TLF-style tables<br/>Table 1 · Table 2<br/>Table 3 · Table 4"]
    SAS["SAS mirror<br/>01_adam_analysis.sas<br/>same derivations"]

    CSV --> DM
    DM --> ADAM
    ADAM --> TLF
    CSV -.-> SAS
    SAS -.-> TLF
```

| Stage | Files | Output |
|---|---|---|
| Source | `data/sample_subjects.csv`, `data/sample_claims.csv` | 10 synthetic subjects (`S001`–`S010`), 20 synthetic claims (`CL001`–`CL020`) |
| SDTM-like | `sql/01_create_sdtm_like.sql` | `DM` (demographics, one row per subject), `CE` (claim events, one row per claim) |
| ADaM-like | `sql/02_create_adam_like.sql` | `ADSL` (one row per subject, with claim count and totals), `ADCE` (one row per claim, with derived variables) |
| TLF-style | `sql/03_tlf_summary.sql` | Table 1 — subjects by age group and sex; Table 2 — claims and amounts by diagnosis group; Table 3 — paid ratio by age group; Table 4 — high-cost claims |
| SAS mirror | `sas/01_adam_analysis.sas` | Same ADaM derivation and TLF summaries in SAS / PROC SQL and PROC MEANS |

### Derived variables

Defined in `sql/02_create_adam_like.sql` (and mirrored in the SAS
program):

- **ADSL** — `NCLAIMS` = count of claims in `CE` for the subject;
  `TOTCLAIM` = sum of `claim_amt` (0 if no claims); `TOTPAID` =
  sum of `paid_amt` (0 if no claims); `PAIDRATIO` = `TOTPAID` /
  `TOTCLAIM` when `TOTCLAIM > 0`, otherwise NULL.
- **ADCE** — `DAYSFROMENROL` = `claim_date - enrol_date`, in days;
  `PAIDRATIO` = `paid_amt / claim_amt` when `claim_amt > 0`,
  otherwise NULL; `HIGHCOSTFL` = `'Y'` when `claim_amt >= 1000`,
  otherwise `'N'`.

## Tech stack

- **SQL** — standard SQL (`CREATE TABLE`, `INSERT`, `SELECT`,
  `COALESCE`, `ROUND`); written for Snowflake, portable to any
  standard-SQL database with minor date-syntax adjustments.
- **SAS** — SAS / PROC SQL, PROC FREQ, PROC MEANS (`sas/01_adam_analysis.sas`).
  Requires a licensed SAS environment; the SAS code in this
  repository has **not** been executed, and no SAS log or output is
  claimed.
- **Python 3 (standard library only)** — `tests/validate_sample_data.py`
  validates the sample CSVs with no third-party packages, so it runs
  anywhere Python 3 is installed.
- **GitHub Actions** — `.github/workflows/ci.yml` runs the file,
  data, totals, secret/PHI-pattern, and structure checks on every
  push and pull request.

## How to run end to end

Full instructions, including DEV/TEST/PROD setup, are in
[docs/RUNBOOK.md](docs/RUNBOOK.md). The short version:

### 1. Validate the sample data first

```bash
python3 tests/validate_sample_data.py
```

It must exit 0 with `PASS` on every check before you load anything.
It checks the counts, the totals, referential integrity, and the
data quality gates against the CSVs.

### 2. SQL version

Run the scripts **in this order**, in the same database/schema
(a development database; see the runbook for DEV/TEST/PROD
separation):

```sql
-- Step 1: SDTM-like tables DM and CE, plus orphan/negative checks
--   sql/01_create_sdtm_like.sql
-- Step 2: ADaM-like datasets ADSL and ADCE, plus traceability checks
--   sql/02_create_adam_like.sql
-- Step 3: TLF-style summary tables
--   sql/03_tlf_summary.sql
```

### 3. SAS version (licensed SAS only)

```sas
/* 1. Edit the LIBNAME path in sas/01_adam_analysis.sas to point at
      the folder holding the CSV files in data/.
   2. Run sas/01_adam_analysis.sas once. */
```

It performs the same ADaM derivation and TLF summaries as the SQL
pipeline. It does not add new variables and does not replace the
SQL run.

## Traceability

Every ADaM row keeps its source identifiers, so any TLF cell can
be followed back:

```
TLF cell  →  ADSL / ADCE row (usubjid, claim_id)
          →  DM / CE row (same usubjid, claim_id)
          →  source CSV row (same usubjid, claim_id)
```

Checks run after each load (also in the runbook and in CI):

- `DM` 10 rows, `CE` 20 rows, `ADSL` 10 rows, `ADCE` 20 rows.
- Claims without a matching subject in `DM`: **0**.
- `ADCE` rows without a matching `ADSL` row: **0**.

## Results from sample data

Verified against the sample CSVs by `tests/validate_sample_data.py`
(all 13 checks pass) and by the SQL checks in the scripts:

| Measure | Value |
|---|---|
| Subjects | 10 |
| Claims | 20 |
| Total claimed | $20,875.00 |
| Total paid | $16,700.00 |
| Paid ratio (total paid / total claimed) | 0.80 |
| Claims with a matching subject | 20 of 20 (orphan claims: 0) |
| High-cost claims (`claim_amt >= $1,000`) | 4 — `CL003`, `CL007`, `CL009`, `CL015` |

Paid ratio is defined as total paid / total claimed, where total
claimed is greater than zero. On this sample, paid is 80% of claimed
on every individual claim as well as in total. These values are
computed from the synthetic sample data in the scripts; they are not
real healthcare results.

## Data quality gates

The run **stops** if any gate fails — no TLFs are produced from a
failed load. Full details and recovery steps are in
[docs/RUNBOOK.md](docs/RUNBOOK.md).

| Gate | Expected |
|---|---|
| Orphan claims (claim with no subject in `DM`) | 0 |
| Missing subjects | `DM` has 10 rows |
| Negative amounts (`claim_amt < 0` or `paid_amt < 0`) | 0 rows |
| Paid exceeds claimed (`paid_amt > claim_amt`) | 0 rows |
| Row counts | `DM` 10 / `CE` 20 / `ADSL` 10 / `ADCE` 20 |
| Totals | Claimed $20,875.00, paid $16,700.00, ratio 0.80 |
| High-cost flag count (`claim_amt >= $1,000`) | 4 claims |

## Project structure

```
healthcare-claims-analytics/
├── README.md                    # This file
├── LICENSE                      # MIT
├── CONTRIBUTING.md              # How to propose changes
├── .gitignore
├── .github/workflows/ci.yml     # CI: files, data, totals, secrets, structure
├── docs/
│   └── RUNBOOK.md               # Environments, run order, gates, recovery
├── sql/
│   ├── 01_create_sdtm_like.sql  # DM and CE
│   ├── 02_create_adam_like.sql  # ADSL and ADCE
│   └── 03_tlf_summary.sql       # TLF-style Tables 1–4
├── sas/
│   └── 01_adam_analysis.sas    # SAS mirror of the SQL derivation
├── data/
│   ├── sample_subjects.csv      # 10 synthetic subjects
│   └── sample_claims.csv        # 20 synthetic claims
└── tests/
    └── validate_sample_data.py  # Stdlib-only validation harness
```

## Limitations

- **Synthetic data only.** 10 subjects and 20 claims cannot support
  any clinical, cost, or policy conclusion.
- **Not a CDISC submission.** The structure follows the *style* of
  CDISC SDTM and ADaM as used in clinical programming work. It does
  not claim CDISC compliance and must not be presented as a submission.
- Diagnosis and procedure groups are coarse labels created for this
  project (`Cardiology`, `Orthopaedics`, `General`, and similar).
  They are not real ICD / CPT codes.
- No missing-data handling beyond the checks in the SQL is claimed.
  A real analysis would need a pre-specified handling plan for
  missing claim amounts and dates.
- **SAS code is provided as code, not as executed output.** No SAS
  log or listing is claimed; running it requires a licensed SAS
  environment.
- This project is a portfolio demonstration. It is not a production
  deployment, and no production deployment is claimed.

## Future work

- Add a validation report comparing `DM` / `CE` counts to `ADSL` /
  `ADCE` counts after every load (partially done: the checks now
  exist in the SQL scripts, the runbook, and CI — a formal report
  template is still to be added).
- Add a pre-specified analysis plan document before changing any
  derivation.
- Add a second TLF set with confidence intervals, once a larger
  synthetic dataset is generated with a stated simulation method.
- Add a data dictionary with variable type, length, and derivation
  for every ADaM variable.

## Skills demonstrated

SAS / PROC SQL, SDTM-like and ADaM-like dataset creation, TLF-style
summary tables, traceability from source to analysis to table,
SQL data quality checks, Python test harness (standard library),
GitHub Actions CI.
