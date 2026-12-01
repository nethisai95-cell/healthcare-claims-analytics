# Runbook — Healthcare Claims Analytics

How to run this project end to end, in each environment, and what to
do when a check fails. This project uses **synthetic data only**.
No real patient data and no protected health information (PHI) may be
used in any environment — DEV, TEST, or PROD.

## 1. Prerequisites

| Requirement | Notes |
|---|---|
| SQL database | Snowflake or any standard-SQL database. The scripts use `CREATE TABLE`, `INSERT`, `SELECT`, `COALESCE`, `ROUND`, and date subtraction; adjust the date syntax for your platform if needed. |
| Python 3.8+ | Standard library only. Needed for `tests/validate_sample_data.py`. No packages to install. |
| Git | To clone the repository. |
| Licensed SAS (optional) | Only if running `sas/01_adam_analysis.sas`. A SAS licence is required; the SAS code has not been executed as part of this repository and no SAS log/output is claimed. |

No other software is required. There is no application server, no
scheduler, and no external service to configure.

## 2. Environment setup — DEV / TEST / PROD

Use **separate databases (or schemas) per environment**. Never run
the scripts against a shared or production clinical database, and
never point any environment at real patient data.

| Environment | Purpose | Database / schema |
|---|---|---|
| DEV | Local development and trying out changes | Your own database, e.g. `CLAIMS_DEV` (or a personal schema) |
| TEST | Verifying a change before it is merged | A clean database, e.g. `CLAIMS_TEST`, loaded from scratch |
| PROD | The reference run whose results are reported | A clean database, e.g. `CLAIMS_PROD`, loaded from scratch |

Setup steps (same for each environment, in its own database/schema):

1. Clone the repository and check out the exact commit you intend
   to run. Record the commit hash in the run log (see §6).
2. Create the environment database/schema if it does not exist.
   Grant the running user only `CREATE TABLE`, `INSERT`, and
   `SELECT` on that database/schema — no access to any other
   database, and no access to real patient data.
3. Connect with your database client's normal credential store.
   **Never put a password, token, or connection string in a script,
   a file in this repository, or a run log.** Credentials are not
   part of this project.
4. Confirm the environment is empty before loading: the tables
   `DM`, `CE`, `ADSL`, and `ADCE` must not already exist from a
   previous run, or must be dropped first. Re-running the `CREATE
   TABLE` scripts against existing tables will fail; that is
   intentional — a clean load is the only supported path.
5. **No PHI in any environment.** Only the synthetic sample data in
   `data/` (subjects `S001`–`S010`, claims `CL001`–`CL020`) may be
   loaded. If a file contains real identifiers, stop and do not load
   it; see §5.

## 3. Execution order

Run the SQL scripts **in this order, in the same session/database**.
Each step depends on the previous one.

| Step | Script | What it does |
|---|---|---|
| 1 | `sql/01_create_sdtm_like.sql` | Creates SDTM-like `DM` (one row per subject) and `CE` (one row per claim), loads the 10 subjects and 20 claims, and runs the orphan and negative-amount checks. |
| 2 | `sql/02_create_adam_like.sql` | Derives ADaM-like `ADSL` (one row per subject) and `ADCE` (one row per claim, with `DAYSFROMENROL`, `PAIDRATIO`, `HIGHCOSTFL`), and runs the traceability count checks. |
| 3 | `sql/03_tlf_summary.sql` | Produces the TLF-style summary tables: Table 1 (subjects by age group and sex), Table 2 (claims and amounts by diagnosis group), Table 3 (paid ratio by age group), Table 4 (high-cost claims). |

SAS mirror (optional, licensed SAS only):

- Edit the `LIBNAME` path in `sas/01_adam_analysis.sas` to point
  at the folder holding the CSV files in `data/`, then run the
  program once. It performs the ADaM derivation and the TLF
  summaries in one program, mirroring the SQL definitions exactly.
  It does not replace the SQL run, and its output is not part of
  the verified results unless it is produced in a licensed SAS
  environment and its log is kept with the run.

Before running the SQL, validate the sample data locally:

```bash
python3 tests/validate_sample_data.py
```

It must exit 0 with `PASS` on every check before you load the data.
If it fails, do not proceed to Step 1 — fix the data or the
expectation first (see §5).

## 4. Traceability checks

Run these after each load, and record the results in the validation
report (§7). Expected values are for the sample data.

**After Step 1 (SDTM-like):**

```sql
-- Every claim has a subject in DM. Expected: 0.
SELECT COUNT(*) AS claims_without_subject
FROM CE c LEFT JOIN DM d ON d.usubjid = c.usubjid
WHERE d.usubjid IS NULL;

-- Row counts. Expected: DM 10, CE 20.
SELECT COUNT(*) AS dm_rows FROM DM;
SELECT COUNT(*) AS ce_rows FROM CE;
```

**After Step 2 (ADaM-like):**

```sql
-- Expected: ADSL 10 rows, ADCE 20 rows.
SELECT COUNT(*) AS adsl_rows FROM ADSL;
SELECT COUNT(*) AS adce_rows FROM ADCE;

-- Every ADCE row has an ADSL row. Expected: 0.
SELECT COUNT(*) AS adce_without_adsl
FROM ADCE a LEFT JOIN ADSL s ON s.usubjid = a.usubjid
WHERE s.usubjid IS NULL;
```

The traceability chain is: a TLF cell → `ADCE`/`ADSL` row (by
`claim_id` / `usubjid`) → `CE`/`DM` row (same IDs) → the source CSV
row (same IDs). Every ADaM row keeps its source `usubjid` and
`claim_id`, so any result can be followed back to its source row.

## 5. Data quality gates — stop conditions

**Stop the run if any gate fails.** Do not continue to the next
step, do not produce TLFs from a failed load, and do not work around
a failure by editing the data by hand. Investigate, fix the cause,
reload from scratch, and re-run from Step 1.

| Gate | Check | Expected | On failure |
|---|---|---|---|
| Orphan claims | Claims in `CE` with no matching subject in `DM` | 0 | Stop. Find the `usubjid` values with no `DM` row; either the subject row is missing from the load or the claim's subject ID is wrong. Correct the source and reload. |
| Missing subject | Subjects expected but absent from `DM` (sample: 10) | 10 rows | Stop. Re-check the load; do not proceed with a partial `DM`. |
| Negative amounts | `claim_amt < 0` or `paid_amt < 0` in `CE` | 0 rows | Stop. Negative amounts are not valid in this dataset; find the source row and correct it. |
| Paid exceeds claimed | `paid_amt > claim_amt` on any claim | 0 rows | Stop. In the sample data paid is 80% of claimed on every claim; a paid amount above the claim amount needs a documented explanation before the run can continue. |
| Row counts | `DM` 10 / `CE` 20 / `ADSL` 10 / `ADCE` 20 | As shown | Stop. A count mismatch means the load or the derivation dropped or duplicated rows. Compare counts step by step (§4) to find where they diverged. |
| Totals | Total claimed $20,875.00, total paid $16,700.00, paid ratio 0.80 | As shown | Stop. Recompute from the CSVs with `tests/validate_sample_data.py`; if the script passes but the database totals differ, the load does not match the CSVs. |
| High-cost flag | `HIGHCOSTFL = 'Y'` where `claim_amt >= 1000` | 4 claims | Stop if the count differs. The threshold is $1,000 (see `sql/02_create_adam_like.sql`); do not change the threshold to make the count match. |

## 6. Failure and recovery

| Failure | Recovery |
|---|---|
| A script fails part-way (e.g. `CREATE TABLE` fails because the table already exists) | Drop `ADCE`, `ADSL`, `CE`, and `DM` (in that order, if they exist), verify the database/schema is empty, and re-run from Step 1. Never re-run Step 2 or 3 on top of a partial Step 1. |
| A data quality gate fails (§5) | Stop. Do not produce TLFs. Record the failing check and its actual value in the run log, fix the cause in the source (CSV or script), reload from scratch, and re-run from Step 1. |
| The Python validation fails | Read which check failed in the script output, fix the data or the expectation (and update `README.md` and CI in the same change if the expectation legitimately changed), and re-run the script until it exits 0. |
| The SAS program fails | Check the `LIBNAME` path first, then read the SAS log for the first error. SAS errors are not covered by the SQL checks; do not present SQL results as SAS results. |
| You suspect real patient data was loaded | Stop immediately. Do not copy, export, or share the data. Remove the loaded tables, tell the person responsible for the environment, and follow your organisation's data-handling procedure. Do not commit anything related to it. |
| You are unsure whether a result is correct | Re-run the traceability checks (§4) and the Python validation, and compare the TLF totals with the CSV totals by hand. If they still disagree, treat the run as failed and investigate before reporting any number. |

## 7. Logging expectations

Keep a short run log for every PROD (reference) run, and keep it
with the run's outputs. A run log should record:

- Date and time of the run, and who ran it.
- Environment (DEV / TEST / PROD) and database/schema name.
- Repository commit hash that was run.
- Each script run, in order, with its outcome (success / failure).
- The result of every traceability check (§4) and data quality
  gate (§5): the check name, the expected value, and the actual
  value. A check that was not run must be recorded as not run,
  never as passed.
- The TLF outputs (or where they were saved).
- Any failure and the recovery step taken (§6).

Do not put credentials, connection strings, or real patient data
in a run log. Logs contain only counts, totals, and check results.

## 8. Validation report expectations

After a PROD run, produce a short validation report (a page or a
section of the run log) containing:

1. **Scope** — what was run (commit hash, environment, scripts
   in order) and what data was loaded (the synthetic sample CSVs).
2. **Traceability results** — `DM` 10, `CE` 20, `ADSL` 10,
   `ADCE` 20, orphan claims 0, `ADCE` rows without `ADSL` 0.
3. **Data quality results** — each gate in §5 with its expected
   and actual value, and a pass/fail for each.
4. **Results** — total claimed $20,875.00, total paid $16,700.00,
   paid ratio 0.80, high-cost claims 4 (claim amount ≥ $1,000),
   and the four TLF tables.
5. **Limitations** — synthetic data only (10 subjects, 20 claims);
   not a CDISC submission; SAS code not executed unless a licensed
   SAS run and its log are attached.
6. **Sign-off** — who reviewed the report and the date. A report
   with a failing gate is not signed off; the run is re-done
   after the fix.
