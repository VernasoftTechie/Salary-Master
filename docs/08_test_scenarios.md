# Test Scenarios — HR Employee Salary Master

## A. ABAP Unit (shipped)

### `ZCL_HR_SALMST_CTC` → `ltcl_ctc` (7 tests, no HCM access)

| Test | Asserts |
|---|---|
| `summarize_splits_by_category` | earnings / deductions / employer-contribution totals + currency |
| `deductions_returned_positive` | negative RT amount → positive magnitude |
| `net_defaults_to_gross_minus_ded` | net = gross − deductions when no override |
| `overrides_win` | `/101` gross and `/560` net overrides applied |
| `ctc_annualises_recurring` | (5000 + 600) × 12 = 67 200 |
| `ctc_adds_annual_components` | 1000 × 12 + 5000 = 17 000 |
| `ctc_guards_zero_factor` | `periods_per_year = 0` → falls back to 12 |

### `ZCL_HR_SALMST_QUERY` → `ltcl_query` (6 tests, data source mocked)

| Test | Asserts |
|---|---|
| `employee_query_returns_rows` | dispatch to `select_employees`, rows returned |
| `company_filter_is_pushed` | `Pernr` filter range reaches the data source |
| `count_is_reported` | `set_total_number_of_records` = full count |
| `page_size_limits_rows` | page size caps returned rows |
| `wage_without_pernr_raises` | child entity without `Pernr` filter → `cx_rap_query_provider` |
| `wage_with_pernr_returns_rows` | wage breakdown returned for a `Pernr` |

> `ltcl_query` uses `CL_RAP_QUERY_REQUEST_PROVIDER=>CREATE_REQUEST_FOR_TESTS` /
> `CL_RAP_QUERY_RESPONSE_PROVIDER=>CREATE_RESPONSE_FOR_TESTS`. Confirm the
> parameter names against the target release — adjust the `run( )` helper if the
> signature differs. The CTC tests are release-independent.

## B. Manual / integration (target system)

| # | Scenario | Expected |
|---|---|---|
| B1 | List Report, filter Company Code = authorised value | Employees of that company code, salary columns populated |
| B2 | List Report, Company Code = **not** authorised | Empty list, no dump |
| B3 | Free-text search by name / pernr | Matching employee(s) |
| B4 | Key date = a past date | Basic pay + payroll result as of that date |
| B5 | Object Page → Earnings & Deductions | RT wage types, categorised, amounts sum to gross/net |
| B6 | Object Page → Salary Timeline | All IT0008 records, newest first, pay scale + amount |
| B7 | Object Page → Payroll History | ≤ 24 rows, one per payroll result, gross/net/deductions |
| B8 | Employee with no payroll result | Row visible, payroll figures blank, `hasPayrollResult` off |
| B9 | Report, ALV, dialog | SALV grid, totals on Net Salary & Annual CTC |
| B10 | Report, Excel, dialog | `.xlsx` downloads, opens in Excel, all columns |
| B11 | Report in background (SM37), ALV | List in spool |
| B12 | Report in background, Excel + app-server path | `.xlsx` at AL11 path |
| B13 | Report run → SLG1 object `ZHR_SALMST` | Log with employee count |
| B14 | International vs country payroll area | International (`INTER`) wage types read for both |
| B15 | Performance: company code with ~5 000 employees | Completes; capped at 10 000 |

## C. Regression checklist after any change to `ZCL_HR_SALMST_DATA_SOURCE`

- [ ] `ltcl_ctc` + `ltcl_query` green
- [ ] ATC clean (`ZMSG_HR_SALMST` / `ZHR_UTIL` object set)
- [ ] B1, B5, B7, B10 re-run
- [ ] SLG1 log still written
