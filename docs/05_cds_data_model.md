# CDS Data Model — HR Employee Salary Master

All four query entities are **CDS custom entities** (no SQL view) served by
`ZCL_HR_SALMST_QUERY`.

## ZI_HR_SALMST_EMP (root)

| Element | Type | Notes |
|---|---|---|
| `pernr` *(key)* | `pernr_d` | default search element |
| `employeeName` | `emnam` | search element |
| `companyCode` / `companyCodeName` | `bukrs` / `butxt` | VH `ZI_HR_SALMST_VH_BUKRS` |
| `payrollArea` / `payrollAreaName` | `abkrs` / char40 | VH `ZI_HR_SALMST_VH_ABKRS` |
| `costCenter` / `orgUnit` / `orgUnitName` | `kostl` / `orgeh` / char40 | |
| `employmentStatus` / `employmentStatusText` | `stat2` / char40 | |
| `currency` | `waers` | |
| `basicPay`, `totalAllowances`, `totalDeductions`, `totalEmployerContribution`, `grossSalary`, `netSalary`, `annualCtc` | `curr(13,2)` | `@Semantics.amount.currencyCode: 'currency'` |
| `payrollPeriod` / `payDate` / `keyDate` | `fpper` / `dats` / `dats` | `keyDate` is a selection field |
| `hasPayrollResult` | `abap_boolean` | |

Associations: `_WageType [0..*]`, `_Timeline [0..*]`, `_PayrollHistory [0..*]`
(all on `pernr`).

## ZI_HR_SALMST_WAGE

Key `pernr, payrollPeriod, sequenceNo, wageType, category`.
`wageTypeText`, `categoryText`, `amount`, `number`, `rate`, `currency`.

## ZI_HR_SALMST_TL

Key `pernr, validFrom`. `validTo`, `payScaleType/Area/Group/Level`, `basicAmount`,
`annualSalary`, `currency`, `wageDetail` (LGA/BET pairs), `changedOn`, `changedBy`.

## ZI_HR_SALMST_PYH

Key `pernr, sequenceNo`. `payrollPeriod`, `forPeriod`, `payDate`, `runType`,
`grossSalary`, `netSalary`, `totalDeductions`, `totalEmployerContribution`,
`currency`.

## Projections (`ZC_HR_SALMST_*`)

`provider contract transactional_query`. Root `@Metadata.allowExtensions: true`
+ `@Search.searchable: true` + `@ObjectModel.semanticKey: ['pernr']`. Children
carry inline `@UI.lineItem`. Root associations `redirected to` child projections.

## Metadata extension `ZC_HR_SALMST_EMP`

* `headerInfo` — Employee Salary / Employee Salaries, title = `employeeName`,
  description = `pernr`.
* Header facets — `netSalary` (`NetSalary` data point), `annualCtc` (`AnnualCtc`).
* Facets — General Information (identification), Salary Summary (field group
  `Summary`), Earnings & Deductions (`_WageType`), Salary Timeline (`_Timeline`),
  Payroll History (`_PayrollHistory`).
* Selection fields — `companyCode`, `payrollArea`, `employmentStatusText`,
  `keyDate`.
* Value help — `companyCode` → `ZI_HR_SALMST_VH_BUKRS`, `payrollArea` →
  `ZI_HR_SALMST_VH_ABKRS`.

## Service `ZUI_HR_SALMST_O4`

| Exposed | As |
|---|---|
| `ZC_HR_SALMST_EMP` | `EmployeeSalary` |
| `ZC_HR_SALMST_WAGE` | `WageBreakdown` |
| `ZC_HR_SALMST_TL` | `SalaryTimeline` |
| `ZC_HR_SALMST_PYH` | `PayrollHistory` |
| `ZI_HR_SALMST_VH_BUKRS` | `CompanyCodeVH` |
| `ZI_HR_SALMST_VH_ABKRS` | `PayrollAreaVH` |

Binding: OData **V4**, UI, contract C1, not released.
