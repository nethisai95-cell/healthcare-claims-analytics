# Healthcare Claims Analytics — SDTM-like, ADaM-like, and TLF-style Outputs

## Research question

How can synthetic healthcare claims data be turned into traceable,
analysis-ready datasets and summary tables, with each step documented
well enough that a reviewer can follow a result back to its source row?

## Data

**Synthetic data only. No real patient data, no real claims, and no
employer or client data are used.**

- `data/sample_subjects.csv` — 10 synthetic subjects, with age group,
  sex, and enrolment date. Subject IDs are `S001`–`S010`.
- `data/sample_claims.csv` — 20 synthetic claims, with claim date,
  diagnosis group, procedure group, claim amount, and paid amount.
- The SQL scripts insert the same subjects and claims, so the CSV files
  and the SQL inserts agree.

The structure follows the *style* of CDISC SDTM and ADaM, as used in
clinical programming work. It is not a CDISC submission and does not
claim CDISC compliance.

- **SDTM-like:** `DM` (demographics) and `CE` (clinical events, here
  used for claims events). One row per subject in `DM`; one row per
  claim in `CE`.
- **ADaM-like:** `ADSL` (subject-level analysis dataset, one row per
  subject) and `ADCE` (claim-level analysis dataset, one row per claim,
  with derived variables).
- **TLF-style:** summary tables in `sql/03_tlf_summary.sql` — subject
  counts, claim counts, and amounts by diagnosis group and by age group.

## Methods

1. **SDTM-like tables** (`sql/01_create_sdtm_like.sql`): create `DM`
   and `CE`, load the 10 subjects and 20 claims, and check that every
   claim has a subject in `DM`.
2. **ADaM-like datasets** (`sql/02_create_adam_like.sql`): derive
   `ADSL` (age group, enrolment year, claim count, total claimed and
   total paid per subject) and `ADCE` (paid ratio, high-cost flag at
   a claim amount of 1,000 or more, and days from enrolment to claim).
   Derived variables are defined in the SQL comments, so the derivation
   is visible in the code.
3. **TLF-style summaries** (`sql/03_tlf_summary.sql`): Table 1 —
   subjects by age group and sex; Table 2 — claims and amounts by
   diagnosis group; Table 3 — paid ratio by age group.
4. **SAS version** (`sas/01_adam_analysis.sas`): the same ADaM
   derivation and TLF summaries in SAS / PROC SQL and PROC MEANS,
   for a licensed SAS environment. The SAS code mirrors the SQL
   definitions exactly; it does not add new variables.

## Reproducibility — how to run

SQL version (Snowflake or any standard-SQL database, in a development
database):

```sql
-- Run in order:
--   sql/01_create_sdtm_like.sql
--   sql/02_create_adam_like.sql
--   sql/03_tlf_summary.sql
```

SAS version (licensed SAS only):

```sas
/* Run sas/01_adam_analysis.sas after editing the LIBNAME path
   to point at the folder holding the CSV files in data/. */
```

Traceability: every ADaM row keeps its source subject ID and claim ID,
so a TLF cell can be traced back to `ADCE`, then to `CE`, then to the
CSV row.

## Results (on the sample data)

- Subjects: 10. Claims: 20. Every claim has a matching subject.
- Claim amount and paid amount are summed per subject in `ADSL`, and
  per diagnosis group in Table 2. On the sample data, total claimed
  is $20,875.00 and total paid is $16,700.00 (paid ratio 0.80).
  The values are computed from the sample data in the scripts;
  they are not real healthcare results.
- Paid ratio is defined as total paid / total claimed, where total
  claimed is greater than zero. It is reported in Table 3 by age group.
- High-cost claims are those with a claim amount of 1,000 or more;
  the flag is in `ADCE.HIGHCOSTFL`.

## Limitations

- Synthetic data with 10 subjects and 20 claims cannot support any
  clinical, cost, or policy conclusion.
- Diagnosis and procedure groups are coarse labels created for this
  project (`Cardiology`, `Orthopaedics`, `General`, and similar).
  They are not real ICD / CPT codes.
- No missing-data handling beyond the checks in the SQL is claimed.
  A real analysis would need a pre-specified handling plan for
  missing claim amounts and dates.
- SAS code is provided as code, not as executed output. No SAS log
  or listing is claimed.
- This project is not a CDISC submission and must not be presented
  as one.

## Future work

- Add a validation report comparing `DM` / `CE` counts to `ADSL` /
  `ADCE` counts after every load.
- Add a pre-specified analysis plan document before changing any
  derivation.
- Add a second TLF set with confidence intervals, once a larger
  synthetic dataset is generated with a stated simulation method.
- Add a data dictionary with variable type, length, and derivation
  for every ADaM variable.

## Skills demonstrated

SAS / PROC SQL, SDTM-like and ADaM-like dataset creation, TLF-style
summary tables, traceability from source to analysis to table,
SQL data quality checks.
