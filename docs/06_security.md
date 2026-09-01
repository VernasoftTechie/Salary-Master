# Security & Authorization — HR Employee Salary Master

## Authorization concept (customer decision D4: company code only)

| Aspect | Value |
|---|---|
| Object | `ZHR_SALMST` (customer creates in SU21 — see below) |
| Fields | `ACTVT` (`03` display, `16` export), `BUKRS` |
| Enforced in | `ZCL_HR_SALMST_AUTH` (used by `ZCL_HR_SALMST_QUERY` and `ZCL_HR_SALMST_REPORT`) |
| CDS DCL | **none** — DCL is not evaluated for custom-entity query providers |

### Enforcement points

1. **List query** (`ZCL_HR_SALMST_QUERY=>select_employees`)
   * `authorized_company_codes()` builds an `I EQ` range of the company codes the
     user may display and pushes it into the `PA0001` SELECT.
   * `filter_authorized()` re-checks every returned row (defence in depth).
2. **Object Page child reads** — filtered by `Pernr`; the employee's company code
   was already authorised to reach the Object Page.
3. **Report** (`ZCL_HR_SALMST_REPORT=>run`) — same `filter_authorized()` call.
4. Results are buffered per `(BUKRS, ACTVT)` for the request.

### Standard HR / payroll authorization

`PYXX_READ_PAYROLL_RESULT` is called with `check_read_authority = space`, i.e.
standard payroll structural authorization (`P_PERNR`, `P_ORGIN`,
`P_PCLAS`, `P_ABAP`) is **deliberately not applied** — the customer chose a
company-code-only model. If HR structural authorization must also apply, set
`check_read_authority = abap_true` in `ZCL_HR_SALMST_DATA_SOURCE=>read_result`
and grant the corresponding HR authorizations.

Direct `SELECT` on `PA0*` infotypes likewise bypasses infotype-level
authorization by design.

## Creating authorization object `ZHR_SALMST` (SU21)

1. SU21 → object class `HR` → *Create object*.
2. Object `ZHR_SALMST`, text *HR Salary Master — company code display*.
3. Authorization fields: `ACTVT`, `BUKRS`.
4. Permitted activities for `ACTVT`: `03` (Display), `16` (Execute/Export).
5. Save & assign to a transport.

Add `ZHR_SALMST` to the PFCG roles for HR Manager / Payroll / Finance with the
relevant company-code values (and `ACTVT 03`, plus `16` where export is allowed).

## Application Log object `ZHR_SALMST` (SLG0)

1. SLG0 → *New Entries*.
2. Object `ZHR_SALMST`, text *HR Employee Salary Master*.
3. Sub-objects: `REPORT` (executable report), `QUERY` (OData query — reserved).
4. Save to a transport.

Until this exists the log wrapper degrades to a no-op (no dump).

## Data protection

* No salary data is persisted by this application — every figure is read live.
* The executable report can write `.xlsx` files to AL11 / the presentation
  server; treat those as sensitive and govern the target paths.
* Application Log entries contain personnel numbers and counts, not amounts.
