# Adaptation Points — verify / configure in the target system

The solution is written to be correct and upgrade-safe, but a few things depend
on the customer's release and payroll configuration and **must be checked when
the objects are activated**.

## 1. Payroll cluster API signatures  *(blocking — verify first)*

`ZCL_HR_SALMST_DATA_SOURCE`:

| Call | What to confirm |
|---|---|
| `CU_READ_RGDIR` | `PERSNR` importing + `IN_RGDIR` tables parameter, `PC261` line type |
| `PYXX_READ_PAYROLL_RESULT` | `CLUSTERID`, `EMPLOYEENUMBER`, `SEQUENCENUMBER`, `READ_ONLY_INTERNATIONAL`, `CHECK_READ_AUTHORITY`, `PAYROLL_RESULT` (changing, `PAY99_RESULT`); exception list |
| `PAY99_RESULT-INTER` | components `RT` (PC207), `CRT` (PC208), `VERSC` (PC202), `WPBP` (PC205) |

`build_wage_list` / `rt_value` use `ASSIGN COMPONENT 'LGART' / 'BETRG' / 'ANZHL' /
'BETPE'` so they tolerate row-type differences, but the outer structure names
above must exist.

If `PYXX_READ_PAYROLL_RESULT` is not the right API on this release, isolate the
change to `ZCL_HR_SALMST_DATA_SOURCE=>read_result` and `read_rgdir` only.

## 2. Technical wage types  *(configuration)*

`ZIF_HR_SALMST_TYPES=>tech_wagetype`:

```
gross      = '/101'
net_amount = '/560'
net_bank   = '/559'
```

Confirm these are the customer's cumulation wage types for gross and net paid
amount. Adjust the constants if the schema differs.

## 3. Employer-contribution wage types  *(configuration — currently unrecognised)*

`ZCL_HR_SALMST_DATA_SOURCE=>is_employer_contribution` returns `abap_false` for
every wage type. Until configured:

* `totalEmployerContribution` = 0
* `annualCtc` = (earnings) × 12 only

To activate, implement `is_employer_contribution` against a wage-type group, a
`T512W` processing class, or a small Z config table, returning `abap_true` for
employer-cost wage types.

## 4. CTC definition  *(business rule)*

`ZCL_HR_SALMST_CTC=>calculate_ctc` = `(earnings + employer contributions) × 12
+ annual_components`. `annual_components` is not currently supplied (one-time
annual payments). If the customer's CTC includes bonus / annual items, pass the
last-12-months one-time total from `enrich_payroll` into `calculate_ctc`.

## 5. MOLGA / cluster id fallback

`relid_for_molga` falls back to `'CD'` if `T500L` has no row for the MOLGA.
`molga_for_pernr` falls back to `'99'`. Confirm the productive country
grouping(s) resolve via `PA0001-WERKS → T500P-MOLGA → T500L-RELID`.

## 5b. RAP request accessor component names

`ZCL_HR_SALMST_QUERY=>finalize` reads `io_request->get_sort_elements( )` and
uses component `element_name`. Some releases name it `name`. If the class does
not compile, adjust that one `APPEND VALUE #( name = ... )` line.

## 6. RAP query test double API

`ZCL_HR_SALMST_QUERY` test class uses
`CL_RAP_QUERY_REQUEST_PROVIDER=>CREATE_REQUEST_FOR_TESTS` and
`CL_RAP_QUERY_RESPONSE_PROVIDER=>CREATE_RESPONSE_FOR_TESTS`. Parameter names vary
by release — adjust `ltcl_query=>run( )` if the test class does not compile.
`ltcl_ctc` is release-independent and should always pass.

## 7. Org unit text read

`enrich_texts` reads `HRP1000` with `PLVAR = '01'`, `ISTAT = '1'`. If the
customer uses a different active plan variant, parameterise it.

## 8. Search / fuzzy

`ZI_HR_SALMST_EMP` uses `@Search.fuzzinessThreshold` — requires HANA. On a
non-HANA DB remove the fuzziness annotation (exact search still works).
