# Version History — HR Employee Salary Master

| Version | Date | Author | Change |
|---|---|---|---|
| 1.0 | 2026-09-01 | Vernasoft AI | Phase 1 build. RAP read-only query (custom entity + `IF_RAP_QUERY_PROVIDER`) over live HCM infotypes + payroll cluster; OData V4 service binding `ZUI_HR_SALMST_O4`; List Report + Object Page metadata (search, smart filters, salary timeline, payroll history); executable report `ZHR_SALMST_REPORT` (ALV / `.xlsx` / background job); company-code authorization (`ZHR_SALMST`); BAL logging; ABAP Unit for CTC math and query dispatch. PDF salary statement deferred. |

## Planned

| Version | Scope |
|---|---|
| 1.1 | Employer-contribution wage-type configuration; CTC annual-components input; confirm `/101` `/560` per customer schema |
| 1.2 | PDF Salary Statement (form technology TBD — Adobe Forms vs SmartForms) |
| 2.0 | Salary comparison · increment history · promotion impact |
| 2.x | Analytics dashboard (CDS analytical cube/query) |
