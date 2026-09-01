# Functional Specification — HR Employee Salary Master

## 1. Business objective

Provide HR Managers, the Payroll team and Finance with a single application to
analyse complete employee salary information — contractual basic pay, the current
payroll picture (earnings, deductions, employer contributions, gross, net),
annual CTC, and salary/payroll history over time.

## 2. Users & access

| Role | Access |
|---|---|
| HR Manager | Company codes granted via `ZHR_SALMST` (`ACTVT 03`) |
| Payroll team | Company codes granted via `ZHR_SALMST` (`ACTVT 03`), `16` for export |
| Finance | Company codes granted via `ZHR_SALMST` (`ACTVT 03`) |

No employee sees their own or others' data unless the company code is in their
authorisation. There is **no self-service** view in this app.

## 3. Fiori application

### 3.1 List Report — *Employee Salaries*

* **Smart filters / selection fields:** Company Code (value help), Payroll Area
  (value help), Employment Status, Key Date.
* **Free-text search:** personnel number, employee name.
* **Columns:** Pernr, Name, Company Code, Payroll Area, Status, Basic Pay,
  Total Allowances, Total Deductions, Net Salary, Annual CTC, Payroll Period.
* **Key date** governs which infotype records and which payroll result are shown
  (default = today).

### 3.2 Object Page — *Employee Salary*

| Section | Content |
|---|---|
| Header | Net Salary, Annual CTC (data points) |
| General Information | Org assignment, cost center, org unit, status, currency, payroll period, pay date |
| Salary Summary | Basic pay, allowances, deductions, employer contribution, gross, net, CTC |
| Earnings & Deductions | Wage-type breakdown of the latest payroll result (`_WageType`) |
| Salary Timeline | Full IT0008 basic-pay history — validity, pay scale, amount, annual salary, changed-by (`_Timeline`) |
| Payroll History | One row per payroll result — period, pay date, gross, deductions, employer contribution, net (`_PayrollHistory`, last 24) |

## 4. Executable report — `ZHR_SALMST_REPORT`

### 4.1 Selection screen

| Field | Type | Notes |
|---|---|---|
| Personnel number | select-option | |
| Company code | select-option | authorisation still applies |
| Payroll area | select-option | |
| Key date | parameter | default today |
| Payroll history periods | parameter | default 24 (used by Object Page / future detail) |
| Display as ALV / Export to Excel | radio group | |
| Presentation server path | parameter | dialog `.xlsx` download target |
| Application server path | parameter | background `.xlsx` target (AL11) |

### 4.2 Behaviour

| Context | Output |
|---|---|
| Dialog, ALV | Full-screen SALV grid with totals on Net Salary and Annual CTC |
| Dialog, Excel | `.xlsx` downloaded to the presentation server |
| Background, ALV | SALV list to the **spool** |
| Background, Excel | `.xlsx` written to the application-server path (or `/tmp/zhr_salmst_<date>_<time>.xlsx`) |

Every run writes an Application Log (object `ZHR_SALMST`, subobject `REPORT`).

## 5. Salary figures — definitions

| Figure | Source / rule |
|---|---|
| Basic Pay | Σ of all `PA0008` amount fields (BET01…BET40) valid on the key date |
| Wage-type breakdown | `RT` table of the latest actual payroll result |
| Category | `/`-prefixed → *Statutory/Technical*; amount < 0 → *Deduction*; else *Earning*; *Employer Contribution* requires customer config (see adaptation points) |
| Gross Salary | `RT` wage type `/101` if present, else Σ earnings |
| Net Salary | `RT` wage type `/560` if present, else Gross − Deductions |
| Total Allowances | Σ earnings − Basic Pay (floored at 0) |
| Annual CTC | (monthly earnings + monthly employer contributions) × 12 |
| Currency | payroll result `VERSC-WAERS`, else IT0008 currency, else company-code currency |

> CTC and Employer Contribution are **approximations** in phase 1 — see
> `docs/12_adaptation_points.md`. They are correct once the customer configures
> employer-contribution wage types and (optionally) an annual-components input.

## 6. Error / empty behaviour

| Situation | Behaviour |
|---|---|
| No employee for the selection | Report: error message `ZMSG_HR_SALMST 003`. Fiori: empty list. |
| Employee has no payroll result | Row still shown; payroll figures blank; `hasPayrollResult = ' '` |
| Payroll cluster read fails (Object Page wage breakdown) | `cx_rap_query_provider` → OData error surfaced in the UI; logged |
| Child entity queried without a Pernr filter | `cx_rap_query_provider` (`ZMSG_HR_SALMST 008`) |
