# Solution Architecture — HR Employee Salary Master

**Version:** 1.0 · **Status:** Built (phase 1), pending in-system syntax check & activation
**Governing rulebook:** Vernasoft ABAP & RAP Engineering Rulebook v1.0
**Repository:** https://github.com/VernasoftTechie/Salary-Master

---

## 1. Purpose

A single application to **analyse complete employee salary information** for HR
Managers, the Payroll team and Finance. Phase 1 delivers:

| Channel | Delivery |
|---|---|
| Fiori Elements (OData V4) | List Report + Object Page — search, smart filters, salary timeline, payroll history |
| Executable report `ZHR_SALMST_REPORT` | Selection screen, ALV, real `.xlsx` export, background-job capable |
| PDF Salary Statement | **Deferred** to a later phase (form technology not yet chosen) |

## 2. Locked decisions (from requirement clarification)

| # | Decision |
|---|---|
| D1 | **Live, read-only over standard HCM** — no Z persistence table. Data is read from infotypes + payroll cluster results at request time. |
| D2 | RAP **unmanaged query** implemented by a **CDS custom entity + `IF_RAP_QUERY_PROVIDER` class** (`ZCL_HR_SALMST_QUERY`). Payroll results (RT/CRT) cannot be read in CDS, so ABAP does the reading. |
| D3 | **OData V4**, service **binding only** (`ZUI_HR_SALMST_O4`). FLP tile / IAM app is wired up by the customer. |
| D4 | Authorization = **company code only**, object `ZHR_SALMST` (`ACTVT` + `BUKRS`). Enforced imperatively in `ZCL_HR_SALMST_QUERY` / `ZCL_HR_SALMST_AUTH` (DCL does not apply to custom-entity query providers). |
| D5 | Payroll **is** run productively — payroll clusters contain data. |
| D6 | Package `ZHR_UTIL` (assigned by the customer in abapGit on pull — this repo ships **no** `package.devc.xml`). |
| D7 | Object stem `HR_SALMST`. Message class `ZMSG_HR_SALMST`, exception `ZCX_HR_SALMST`, BAL log object `ZHR_SALMST`. |
| D8 | Solution is **self-contained** — own SALV, own `.xlsx`, own `AUTHORITY-CHECK`, own BAL wrapper. No dependency on `ZCL_ABAP_UTIL`. |

## 3. RAP layering (rulebook §3)

```
Standard HCM persistence         PA0000/0001/0002/0008/0014/0015, PCL2 (RGDIR + RT/CRT), T-tables
        │  (never exposed directly)
        ▼
ABAP data source                 ZIF_HR_SALMST_DATA_SOURCE  ◄── ZCL_HR_SALMST_DATA_SOURCE (live)
        │                                                   ◄── ZCL_HR_SALMST_DS_MOCK (tests)
        ▼
RAP query provider               ZCL_HR_SALMST_QUERY  (IF_RAP_QUERY_PROVIDER)
        ▼
Interface custom entities        ZI_HR_SALMST_EMP (root) ─┬─ ZI_HR_SALMST_WAGE
                                                          ├─ ZI_HR_SALMST_TL
                                                          └─ ZI_HR_SALMST_PYH
        ▼
Projection view entities         ZC_HR_SALMST_EMP ─┬─ ZC_HR_SALMST_WAGE
   (provider contract             (transactional_    ├─ ZC_HR_SALMST_TL
    transactional_query)           query)            └─ ZC_HR_SALMST_PYH
        ▼
Metadata extension               ZC_HR_SALMST_EMP  (headerInfo, facets, line items, selection fields)
        ▼
Service definition               ZUI_HR_SALMST_O4
        ▼
Service binding (OData V4 UI)     ZUI_HR_SALMST_O4
        ▼
Fiori Elements List Report + Object Page   (generated app — customer side)
```

There is **no Behavior Definition / Implementation** — the object is strictly
read-only (query only). This is the rulebook-compliant shape for an analytical
application with no transactional persistence.

## 4. Component inventory

### CDS
| Object | Type | Role |
|---|---|---|
| `ZI_HR_SALMST_EMP` | root custom entity | Query root — employee salary snapshot on a key date |
| `ZI_HR_SALMST_WAGE` | custom entity | Wage-type breakdown of the latest / selected payroll result |
| `ZI_HR_SALMST_TL` | custom entity | Basic-pay timeline (IT0008 history) |
| `ZI_HR_SALMST_PYH` | custom entity | Payroll history (one row per payroll result) |
| `ZC_HR_SALMST_EMP` … `_PYH` | projection view entities | `provider contract transactional_query` |
| `ZC_HR_SALMST_EMP` | metadata extension | Fiori Elements UI annotations |
| `ZI_HR_SALMST_VH_BUKRS` | view entity | Company code value help |
| `ZI_HR_SALMST_VH_ABKRS` | view entity | Payroll area value help |

### ABAP
| Object | Role |
|---|---|
| `ZIF_HR_SALMST_TYPES` | Central type + constant pool (no Z-table dependency) |
| `ZIF_HR_SALMST_DATA_SOURCE` | HCM read contract (test seam) |
| `ZCL_HR_SALMST_DATA_SOURCE` | Live implementation — infotype + payroll cluster reads |
| `ZCL_HR_SALMST_DS_MOCK` | In-memory double for ABAP Unit |
| `ZCL_HR_SALMST_QUERY` | RAP query provider (`IF_RAP_QUERY_PROVIDER`) — filter/paging/sort/count translation + dispatch |
| `ZCL_HR_SALMST_CTC` | Pure CTC + wage aggregation math (unit-tested) |
| `ZCL_HR_SALMST_AUTH` | Company-code `AUTHORITY-CHECK` (object `ZHR_SALMST`), buffered |
| `ZCL_HR_SALMST_LOG` | Fail-safe Application Log (BAL) wrapper, object `ZHR_SALMST` |
| `ZCL_HR_SALMST_REPORT` | Executable report engine — ALV / `.xlsx` / app-server |
| `ZHR_SALMST_REPORT` | Selection-screen program (background-job capable) |
| `ZCX_HR_SALMST` | Application exception (`if_t100_message`) |
| `ZMSG_HR_SALMST` | Message class |

## 5. Request flow — List Report

```
Fiori LR  ──GET EmployeeSalary?$filter=companyCode eq '1000'&$top=50&$count=true──►  OData V4
   └─► ZCL_HR_SALMST_QUERY~select( entity = ZI_HR_SALMST_EMP )
         ├─ build_selection()          filter ranges → ty_selection (+ key date, default today)
         ├─ ZCL_HR_SALMST_AUTH.authorized_company_codes()   → range push-down
         ├─ ZCL_HR_SALMST_DATA_SOURCE.get_employees()
         │     ├─ SELECT pa0001 (key date, ranges, auth range)  UP TO 10 000 rows
         │     ├─ SELECT pa0000 / pa0008  (status, basic pay)
         │     ├─ enrich_texts()   T001, T549T, HRP1000, status
         │     └─ enrich_payroll() per pernr:
         │           CU_READ_RGDIR → latest 'A' result
         │           PYXX_READ_PAYROLL_RESULT (read_only_international)
         │           build_wage_list() → categorise RT lines
         │           ZCL_HR_SALMST_CTC.summarize() / calculate_ctc()
         ├─ ZCL_HR_SALMST_AUTH.filter_authorized()   defence in depth
         └─ finalize()   dynamic SORT, set_total_number_of_records, paging, set_data
```

Object Page facets (`_WageType`, `_Timeline`, `_PayrollHistory`) are resolved by
Fiori Elements as **separate filtered OData reads** on the child entities; the
provider requires a `Pernr` filter for those and rejects an unbounded read.

## 6. Performance notes

* Root selection is capped at **10 000 employees** (`ZCL_HR_SALMST_DATA_SOURCE=>c_max_employees`).
* Payroll cluster is read **once per employee** for the list (latest result only);
  the Object Page reads history on demand, bounded to **24 periods**.
* Wage-type texts, payroll-area texts, MOLGA→RELID and MOLGA-per-pernr are buffered
  for the lifetime of the (stateless) request.
* Filtering / sorting / paging for custom entities happens **in ABAP** (no DB
  push-down) — this is the accepted trade-off of D2. Company-code and Pernr
  filters are pushed into the `PA0001` SELECT.

## 7. Out of scope (phase 1) / future

Salary comparison · increment history · promotion impact · analytics (cube/query)
· PDF salary statement · country-specific (`NAT`) wage types · employer-contribution
wage-type recognition (see `docs/12_adaptation_points.md`).
