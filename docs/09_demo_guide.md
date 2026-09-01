# Demo Guide — HR Employee Salary Master

## Prerequisites

1. abapGit pull of this repo into package **`ZHR_UTIL`** (all objects assigned to `ZHR_UTIL`).
2. SU21: authorization object `ZHR_SALMST` created (`docs/06_security.md`).
3. SLG0: log object `ZHR_SALMST` created.
4. Current user's role contains `ZHR_SALMST` with `ACTVT 03`/`16` and the demo
   company code(s).
5. At least one employee with a maintained IT0008 and one released payroll result.
6. Service binding `ZUI_HR_SALMST_O4` activated & published (local service
   endpoint).

## Part 1 — Fiori Elements (5 min)

1. Open the preview of service binding `ZUI_HR_SALMST_O4` → entity
   `EmployeeSalary` (or the generated Fiori app once the tile is wired up).
2. **Smart filter** on Company Code → *Go*. Show the salary columns: Basic Pay,
   Allowances, Deductions, Net Salary, Annual CTC.
3. **Search** the employee by name — show fuzzy match.
4. Open an employee → **Object Page**:
   * Header shows **Net Salary** and **Annual CTC**.
   * *Salary Summary* — the full breakdown.
   * *Earnings & Deductions* — wage-type level, categorised.
   * *Salary Timeline* — every IT0008 change, newest first.
   * *Payroll History* — the last 24 payroll results.
5. Change the **Key Date** filter to a past date and reopen — figures shift to
   that point in time.

## Part 2 — Executable report (5 min)

1. `SA38` → `ZHR_SALMST_REPORT`.
2. Company Code = demo value, Key Date = today, **Display as ALV** → Execute.
   * Show ALV: sorting, filtering, **totals** on Net Salary / Annual CTC,
     layout save.
3. Back → choose **Export to Excel**, leave paths blank → Execute → `.xlsx`
   downloads; open it.
4. Back → **Export to Excel**, Application server path `=/tmp/salmst_demo.xlsx`
   → Execute → check `AL11` → `/tmp`.
5. `SM36` → schedule `ZHR_SALMST_REPORT` with a variant (ALV, background) → after
   it runs show the list in `SM37` spool.
6. `SLG1` → object `ZHR_SALMST` → show the run log.

## Talking points

* **No data is stored** — every number is read live from infotypes and payroll
  clusters at request time. Nothing to reconcile, nothing to refresh.
* **One reader, two channels** — the Fiori service and the report share
  `ZIF_HR_SALMST_DATA_SOURCE`; a change to the salary logic changes both.
* **Clean Core** — no standard object modified, no Z persistence, RAP-compliant
  layering, ATC-clean, upgrade-safe.
* **Phase 2 candidates** — PDF salary statement, salary comparison, increment
  history, analytics dashboard.
