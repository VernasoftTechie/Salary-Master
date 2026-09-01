# Technical Specification — HR Employee Salary Master

## 1. Naming (rulebook §4, stem `HR_SALMST`)

| Object | Name |
|---|---|
| Interface custom entities | `ZI_HR_SALMST_EMP` / `_WAGE` / `_TL` / `_PYH` |
| Projections | `ZC_HR_SALMST_EMP` / `_WAGE` / `_TL` / `_PYH` |
| Metadata extension | `ZC_HR_SALMST_EMP` |
| Value help | `ZI_HR_SALMST_VH_BUKRS`, `ZI_HR_SALMST_VH_ABKRS` |
| Service definition / binding | `ZUI_HR_SALMST_O4` |
| Query provider | `ZCL_HR_SALMST_QUERY` |
| Data source (contract / live / mock) | `ZIF_HR_SALMST_DATA_SOURCE` / `ZCL_HR_SALMST_DATA_SOURCE` / `ZCL_HR_SALMST_DS_MOCK` |
| CTC math | `ZCL_HR_SALMST_CTC` |
| Authorization / Log | `ZCL_HR_SALMST_AUTH` / `ZCL_HR_SALMST_LOG` |
| Report engine / program | `ZCL_HR_SALMST_REPORT` / `ZHR_SALMST_REPORT` |
| Types / exception / messages | `ZIF_HR_SALMST_TYPES` / `ZCX_HR_SALMST` / `ZMSG_HR_SALMST` |
| Authorization object (customer-created, SU21) | `ZHR_SALMST` |
| BAL log object (customer-created, SLG0) | `ZHR_SALMST` |

Package: **`ZHR_UTIL`** (assigned in abapGit on pull; no `package.devc.xml` shipped).

## 2. Standard sources read

| Data | Source | FM / access |
|---|---|---|
| Org assignment | `PA0001` | OpenSQL SELECT, key-date split |
| Employment status | `PA0000` | OpenSQL SELECT |
| Basic pay + pay scale | `PA0008` (BET01–40 / LGA01–40) | OpenSQL SELECT, `ASSIGN COMPONENT` loop |
| Company code text / currency | `T001` | OpenSQL SELECT |
| Payroll area text | `T549T` / `T549A` | OpenSQL SELECT |
| Org unit text | `HRP1000` | OpenSQL SELECT |
| Country grouping | `PA0001-WERKS` → `T500P-MOLGA` | OpenSQL SELECT (buffered per pernr) |
| Cluster id | `T500L` by MOLGA | OpenSQL SELECT (buffered per MOLGA), fallback `'CD'` |
| Payroll directory | PCL2 | `CU_READ_RGDIR` |
| Payroll result (international part) | PCL2 | `PYXX_READ_PAYROLL_RESULT` (`read_only_international = 'X'`) |
| Wage-type text | `T512T` | OpenSQL SELECT (buffered per wage type) |

No native SQL. No `SELECT` inside a `LOOP` over a result set except the
unavoidable **one cluster read per employee** (SAP payroll API is per-pernr).

## 3. `ZCL_HR_SALMST_DATA_SOURCE` internals

* `read_org_snapshot` — single `PA0001` SELECT (`UP TO c_max_employees ROWS`) with
  all ranges + authorised company-code range pushed down; then `PA0000`, `PA0008`.
* `enrich_texts` — `T001` / `T549T` / `HRP1000` set reads, buffered payroll-area
  texts.
* `enrich_payroll` — per employee: `CU_READ_RGDIR` → newest `SRTZA = 'A'` →
  `PYXX_READ_PAYROLL_RESULT` → `build_wage_list` → `ZCL_HR_SALMST_CTC`.
* `build_wage_list` — generic `ASSIGN COMPONENT` over `INTER-RT` so the code is
  independent of the country cluster's row type.
* All singletons (`get_instance`) — safe because the class is stateless between
  requests apart from read-only buffers.

## 4. CTC & aggregation — `ZCL_HR_SALMST_CTC`

```
summarize( it_wage, iv_gross_override, iv_net_override ) -> ty_summary
    total_earnings / total_deductions / total_employer_contribution / gross / net / currency

calculate_ctc( is_summary, iv_annual_components, iv_periods_per_year = 12 ) -> maxbt
    ( total_earnings + total_employer_contribution ) * periods_per_year + annual_components
```

Pure, no I/O, fully unit-tested (`ltcl_ctc`, 7 tests).

## 5. Amount typing

Custom entities use `abap.curr(13,2)` with `@Semantics.amount.currencyCode: 'currency'`.
Internal types use `MAXBT` (CURR 13,2). Report ALV totals via
`CL_SALV_AGGREGATIONS`.

## 6. Excel export

`CL_SALV_TABLE=>TO_XML( xml_type = if_salv_bs_xml=>c_type_xlsx )` → `xstring`
→ `CL_BCS_CONVERT=>XSTRING_TO_SOLIX` + `CL_GUI_FRONTEND_SERVICES=>GUI_DOWNLOAD`
(dialog) **or** `OPEN DATASET … IN BINARY MODE` + `TRANSFER` (background).
This produces a genuine `.xlsx` and needs no ADS / no `xco_cp_xlsx` release gate.

## 7. Application Log

`ZCL_HR_SALMST_LOG` wraps `BAL_LOG_CREATE` / `BAL_LOG_MSG_ADD` /
`BAL_LOG_EXCEPTION_ADD` / `BAL_DB_SAVE`. If object `ZHR_SALMST` is not yet
maintained in SLG0 every method is a **no-op** — nothing dumps.

## 8. Clean ABAP / rulebook §5 compliance

Inline declarations · `VALUE` / `COND` / `SWITCH` / `CORRESPONDING` · constructor
operators · OO only · no header lines · no `OCCURS` · no `TABLES` work areas
(only the `TABLES: pa0001` selection-screen anchor in the report, which is
required for `SELECT-OPTIONS`) · no `SELECT` in loop (bar the payroll API) · no
native SQL.

## 9. Known items requiring an in-system check

See `docs/12_adaptation_points.md`. Summary: verify `PYXX_READ_PAYROLL_RESULT`
and `CU_READ_RGDIR` parameter interfaces on the target release; verify the RAP
test double API (`CL_RAP_QUERY_REQUEST_PROVIDER`); confirm `/101` `/560` are the
right technical wage types for the customer's schema; configure
employer-contribution wage types.
