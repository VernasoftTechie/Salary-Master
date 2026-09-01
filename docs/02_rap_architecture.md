# RAP Architecture — HR Employee Salary Master

**Pattern:** Unmanaged **query** over CDS **custom entities**, implemented by an
`IF_RAP_QUERY_PROVIDER` class. Read-only — no BDEF, no draft, no actions.

## Why custom entity + query class

The requirement fields *Net Salary*, *Employer Contribution*, *CTC*, *Payroll
History* only exist in the payroll results cluster (PCL2 — tables `RGDIR`, `RT`,
`CRT`). These **cannot be read from an SQL CDS view**. Options considered:

| Option | Verdict |
|---|---|
| Interface CDS on infotypes only | Rejected — drops half the required fields |
| Z snapshot table + loader | Rejected by customer (D1 — live only) |
| **Custom entity + `IF_RAP_QUERY_PROVIDER`** | **Chosen** — ABAP reads infotypes *and* cluster; full field scope |

## Entities

| Entity | Kind | Key | Query-implemented-by |
|---|---|---|---|
| `ZI_HR_SALMST_EMP` | `define root custom entity` | `pernr` | `ZCL_HR_SALMST_QUERY` |
| `ZI_HR_SALMST_WAGE` | `define custom entity` | `pernr, payrollPeriod, sequenceNo, wageType, category` | `ZCL_HR_SALMST_QUERY` |
| `ZI_HR_SALMST_TL` | `define custom entity` | `pernr, validFrom` | `ZCL_HR_SALMST_QUERY` |
| `ZI_HR_SALMST_PYH` | `define custom entity` | `pernr, sequenceNo` | `ZCL_HR_SALMST_QUERY` |

Associations on the root (`_WageType`, `_Timeline`, `_PayrollHistory`) exist for
`$expand` and Object-Page navigation. Fiori Elements resolves them as independent
OData reads on the child entities filtered by `pernr`.

## Projections

`ZC_HR_SALMST_*` — `provider contract transactional_query`, `@Metadata.allowExtensions: true`
on the root, inline `@UI.lineItem` on the children. Root associations
`redirected to` the child projections.

## Query provider — `ZCL_HR_SALMST_QUERY`

```
if_rap_query_provider~select( io_request, io_response )
  CASE io_request->get_entity_id( )
    ZI_HR_SALMST_EMP  -> select_employees
    ZI_HR_SALMST_WAGE -> select_wages          (requires Pernr filter)
    ZI_HR_SALMST_TL   -> select_timeline       (requires Pernr filter)
    ZI_HR_SALMST_PYH  -> select_payroll_history(requires Pernr filter)
  CATCH zcx_hr_salmst -> RAISE cx_rap_query_provider MESSAGE e001(zmsg_hr_salmst)
```

Request translation:

| RAP request | Handling |
|---|---|
| `get_filter( )->get_as_ranges( )` | mapped to `ty_selection` (Pernr, CompanyCode, PayrollArea, CostCenter, OrgUnit, WageType, KeyDate) |
| `get_paging( )` offset / page size | applied in ABAP after sort; `page_size_unlimited` respected |
| `get_sort_elements( )` | dynamic `SORT ct_data BY (abap_sortorder_tab)` |
| `is_total_numb_of_rec_requested( )` | `set_total_number_of_records( lines( ) )` before paging |

`ZCL_HR_SALMST_QUERY` is `CREATE PUBLIC` with an **optional** constructor
parameter `io_data_source` — RAP instantiates it parameterless (live data
source); ABAP Unit injects the mock.

## Testability

`cl_rap_query_request_provider=>create_request_for_tests` /
`cl_rap_query_response_provider=>create_response_for_tests` drive the provider in
`ZCL_HR_SALMST_QUERY` test class with `ZCL_HR_SALMST_DS_MOCK` — no HCM access.
See `docs/08_test_scenarios.md`.

## Authorization in RAP

DCL is **not** evaluated for custom-entity query providers, so authorization is
enforced imperatively:

* `select_employees` pushes the authorised company-code range into the `PA0001`
  SELECT **and** calls `filter_authorized()` on the result (defence in depth).
* `ZCL_HR_SALMST_DATA_SOURCE` passes `check_read_authority = space` to
  `PYXX_READ_PAYROLL_RESULT` — standard HR/payroll structural authorization is
  **not** applied (customer decision D4). See `docs/06_security.md`.
