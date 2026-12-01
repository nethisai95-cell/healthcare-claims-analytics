#!/usr/bin/env python3
"""Validate the synthetic sample data for healthcare-claims-analytics.

Standard library only — no third-party packages required.

Reads data/sample_subjects.csv and data/sample_claims.csv (relative to
the repository root, resolved from this file's location) and checks
them against the verified results documented in README.md:

  * 10 subjects (S001-S010), 20 claims (CL001-CL020)
  * every claim has a matching subject (orphan claims = 0)
  * no negative amounts; paid <= claimed on every claim
  * total claimed $20,875.00, total paid $16,700.00, paid ratio 0.80
  * high-cost flag (claim_amt >= $1,000, the ADCE definition in
    sql/02_create_adam_like.sql) applies to 4 claims

Prints PASS/FAIL per check and exits 0 only if every check passes.

Usage:
    python3 tests/validate_sample_data.py
"""

import csv
import sys
from decimal import Decimal
from pathlib import Path

# --- Expected values (verified against the sample CSVs) -------------------
EXPECTED_SUBJECTS = 10
EXPECTED_CLAIMS = 20
EXPECTED_TOTAL_CLAIMED = Decimal("20875.00")
EXPECTED_TOTAL_PAID = Decimal("16700.00")
EXPECTED_PAID_RATIO = Decimal("0.80")
EXPECTED_HIGH_COST_COUNT = 4  # claim_amt >= 1000: CL003, CL007, CL009, CL015
HIGH_COST_THRESHOLD = Decimal("1000")

ROOT = Path(__file__).resolve().parent.parent
SUBJECTS_CSV = ROOT / "data" / "sample_subjects.csv"
CLAIMS_CSV = ROOT / "data" / "sample_claims.csv"


def read_csv(path):
    with open(path, newline="", encoding="utf-8") as f:
        return list(csv.DictReader(f))


def main():
    results = []  # (name, passed, detail)

    def check(name, passed, detail=""):
        results.append((name, passed, detail))
        print(f"{'PASS' if passed else 'FAIL'}: {name}"
              + (f" — {detail}" if detail else ""))

    subjects = read_csv(SUBJECTS_CSV)
    claims = read_csv(CLAIMS_CSV)

    subject_ids = {row["usubjid"] for row in subjects}
    claim_ids = [row["claim_id"] for row in claims]

    # 1. Row counts.
    check("10 subjects", len(subjects) == EXPECTED_SUBJECTS,
          f"found {len(subjects)}")
    check("20 claims", len(claims) == EXPECTED_CLAIMS,
          f"found {len(claims)}")

    # 2. Unique keys, no missing IDs.
    check("subject IDs are unique (S001-S010)",
          len(subject_ids) == len(subjects) and len(subject_ids) == EXPECTED_SUBJECTS,
          f"{len(subject_ids)} distinct IDs")
    check("claim IDs are unique (CL001-CL020)",
          len(set(claim_ids)) == len(claims),
          f"{len(set(claim_ids))} distinct IDs")
    check("no missing subject or claim IDs",
          all(row["usubjid"] for row in subjects)
          and all(row["usubjid"] and row["claim_id"] for row in claims),
          "all usubjid / claim_id values present")

    # 3. Referential integrity: every claim has a matching subject.
    orphans = [row["claim_id"] for row in claims
               if row["usubjid"] not in subject_ids]
    check("every claim has a matching subject (orphan claims = 0)",
          not orphans,
          f"orphans: {orphans}" if orphans else "0 orphans")

    # 4. Amounts: present, numeric, non-negative.
    def amount(row, field):
        try:
            return Decimal(row[field])
        except Exception:
            return None

    bad_amounts = [row["claim_id"] for row in claims
                   if amount(row, "claim_amt") is None
                   or amount(row, "paid_amt") is None]
    check("all claim and paid amounts are numeric",
          not bad_amounts,
          f"non-numeric: {bad_amounts}" if bad_amounts else "all numeric")

    negatives = [row["claim_id"] for row in claims
                 if (amount(row, "claim_amt") or Decimal("0")) < 0
                 or (amount(row, "paid_amt") or Decimal("0")) < 0]
    check("no negative amounts",
          not negatives,
          f"negative: {negatives}" if negatives else "none negative")

    # 5. Paid <= claimed on every claim (verified true in the sample:
    #    paid is 80% of claimed on every claim).
    overpaid = [row["claim_id"] for row in claims
                if amount(row, "paid_amt") is not None
                and amount(row, "claim_amt") is not None
                and amount(row, "paid_amt") > amount(row, "claim_amt")]
    check("paid <= claimed on every claim",
          not overpaid,
          f"paid > claimed: {overpaid}" if overpaid else "holds for all 20 claims")

    # 6. Totals and paid ratio.
    total_claimed = sum((amount(row, "claim_amt") for row in claims),
                        Decimal("0"))
    total_paid = sum((amount(row, "paid_amt") for row in claims),
                     Decimal("0"))
    check("total claimed = $20,875.00",
          total_claimed == EXPECTED_TOTAL_CLAIMED,
          f"found ${total_claimed:.2f}")
    check("total paid = $16,700.00",
          total_paid == EXPECTED_TOTAL_PAID,
          f"found ${total_paid:.2f}")
    ratio = (total_paid / total_claimed) if total_claimed > 0 else None
    check("paid ratio = 0.80 (total paid / total claimed)",
          ratio is not None and ratio == EXPECTED_PAID_RATIO,
          f"found {ratio}" if ratio is not None else "total claimed is 0")

    # 7. High-cost flag: claim_amt >= $1,000, per the ADCE definition
    #    (HIGHCOSTFL in sql/02_create_adam_like.sql).
    high_cost = [row["claim_id"] for row in claims
                 if amount(row, "claim_amt") is not None
                 and amount(row, "claim_amt") >= HIGH_COST_THRESHOLD]
    check("high-cost claims (claim_amt >= $1,000) = 4",
          len(high_cost) == EXPECTED_HIGH_COST_COUNT,
          f"found {len(high_cost)}: {high_cost}")

    failed = [name for name, passed, _ in results if not passed]
    print()
    if failed:
        print(f"RESULT: FAIL — {len(failed)} of {len(results)} checks failed")
        return 1
    print(f"RESULT: PASS — all {len(results)} checks passed")
    return 0


if __name__ == "__main__":
    sys.exit(main())
