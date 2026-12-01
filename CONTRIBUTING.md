# Contributing to Healthcare Claims Analytics

Thank you for considering a contribution. This project is a small,
portfolio-grade demonstration of traceable clinical-programming style
work (SDTM-like → ADaM-like → TLF-style outputs) on synthetic data.
Contributions should keep it reviewable, reproducible, and safe.

## How to propose a change

1. **Open an issue first** for anything beyond a typo or a small
   documentation fix. Describe the problem, the proposed change, and
   what should change in the results (if anything).
2. **Fork the repository** and work on a short-lived branch named
   after the change, for example `fix/validate-paid-ratio` or
   `docs/runbook-clarify-prod`.
3. **Keep changes small and focused.** One pull request should do one
   thing: one derivation change, one new check, or one documentation
   improvement — not all three at once.
4. **Update the documentation with the code.** If you change a
   derivation, a check, or the run order, update `README.md` and
   `docs/RUNBOOK.md` in the same pull request.
5. **Run the checks before opening the pull request:**
   ```bash
   python3 tests/validate_sample_data.py
   ```
   The script must exit 0, printing `PASS` for every check. If you
   change the sample data or any expected total, say so explicitly in
   the pull request description and update the expected values in
   `tests/validate_sample_data.py`, `README.md`, and
   `.github/workflows/ci.yml` together — never in only one place.
6. **Describe the verification in the pull request:** what you ran,
   what the output was, and what you did not run (for example, the SAS
   program, which needs a licensed SAS environment).

## Derivation changes need a documented reason

Derivations are the heart of this project. Do not change one silently.

- Any change to a derived variable (`ADSL.NCLAIMS`, `ADSL.TOTCLAIM`,
  `ADSL.TOTPAID`, `ADSL.PAIDRATIO`, `ADCE.DAYSFROMENROL`,
  `ADCE.PAIDRATIO`, `ADCE.HIGHCOSTFL`) or to a TLF definition must
  state, in the issue and in the pull request:
  - **Why** the current definition is wrong or incomplete.
  - **What** the new definition is, in plain language and in code.
  - **What changes** in the verified results (for example, the
    high-cost flag count or a TLF total), with before/after numbers.
- The SQL version (`sql/`) and the SAS version (`sas/`) must stay in
  agreement. If a derivation changes in one, change it in the other
  in the same pull request, or explain why that is not possible yet.
- Comment the derivation in the code itself, as the existing SQL
  files do. A derivation that only exists in a pull request
  description is not documented.
- Do not change a derivation just to make a total look different.
  The sample totals (10 subjects, 20 claims, $20,875.00 claimed,
  $16,700.00 paid, paid ratio 0.80) are verified against the sample
  CSVs; if your change moves them, that is expected to be visible
  and explained.

## Data rules — no real patient data, no credentials

- **Synthetic data only.** Never add real patient data, real claims,
  real names, dates of birth, addresses, or any other identifiable
  health information, in any file, issue, or pull request — including
  in examples, test fixtures, screenshots, or logs.
- **Never commit credentials or access tokens** of any kind:
  database passwords, API keys, connection strings, private keys,
  or tokens. Use environment variables or your database client's
  own credential store locally, and never paste them into code,
  documentation, or issue comments.
- The sample CSVs (`data/sample_subjects.csv`,
  `data/sample_claims.csv`) contain only synthetic subjects
  `S001`–`S010` and synthetic claims `CL001`–`CL020`. Keep any new
  sample data in the same form: synthetic IDs, no real people.
- Do not add files that the `.gitignore` excludes for a reason
  (local outputs, credentials, `.env` files, `.pbix`/`.twbx`
  binaries). If a new file type needs ignoring, update
  `.gitignore` in the same pull request.

## Code and documentation style

- SQL: keep the existing style — one statement per block, a comment
  header naming the step, and the expected result of each check
  stated in a comment next to it.
- SAS: mirror the SQL definitions exactly; do not add variables
  that the SQL version does not define.
- Python (tests and CI helpers): standard library only, so the
  checks run anywhere Python 3 is installed with no extra installs.
- Write for a reviewer who has not seen the project before:
  short sentences, exact file paths, and expected outputs.

## What will not be accepted

- Changes that claim CDISC compliance or present this project as a
  CDISC submission. It is SDTM-like / ADaM-like in style only.
- Results from data that is not in the repository, or numbers that
  cannot be reproduced from the sample CSVs.
- Invented employers, metrics, certifications, or personal data.
- SAS log or output files presented as executed results, unless
  they come from a licensed SAS run that the contributor can describe.
