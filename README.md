# Salary-Master

**HR Employee Salary Master** — a read-only RAP + Fiori application and executable
report to analyse complete employee salary information (basic pay, allowances,
deductions, employer contribution, gross, net, CTC, wage types), plus a salary
timeline and payroll history, sourced **live** from standard SAP HCM infotypes
and payroll cluster results (no Z persistence).

Built to the **Vernasoft ABAP & RAP Engineering Rulebook v1.0**.

| | |
|---|---|
| Platform | SAP S/4HANA on-premise, ABAP, RAP, CDS, Fiori Elements |
| RAP pattern | Unmanaged **query** — CDS custom entity + `IF_RAP_QUERY_PROVIDER` |
| OData | V4, service binding `ZUI_HR_SALMST_O4` (binding only; FLP wired customer-side) |
| Package | `ZHR_UTIL` (assigned in abapGit on pull — no `package.devc.xml` shipped) |
| Authorization | Company code — object `ZHR_SALMST` (`ACTVT` + `BUKRS`) |
| Phase 1 scope | List Report · Object Page · search · smart filters · salary timeline · payroll history · executable report (ALV / `.xlsx` / background job) |
| Deferred | PDF salary statement · salary comparison · increment history · analytics dashboard |

## Repository layout

```
src/     abapGit objects (flat, PREFIX folder logic, STARTING_FOLDER=/src/)
docs/    specifications (see below) — ignored by abapGit
```

## Documentation

| File | Content |
|---|---|
| [docs/01_solution_architecture.md](docs/01_solution_architecture.md) | Architecture, locked decisions, component inventory, request flow |
| [docs/02_rap_architecture.md](docs/02_rap_architecture.md) | RAP layering, custom entities, query provider |
| [docs/03_functional_spec.md](docs/03_functional_spec.md) | Users, Fiori app, report, salary-figure definitions |
| [docs/04_technical_spec.md](docs/04_technical_spec.md) | Naming, sources read, class internals, clean-ABAP compliance |
| [docs/05_cds_data_model.md](docs/05_cds_data_model.md) | Entity-by-entity field model, metadata extension, service |
| [docs/06_security.md](docs/06_security.md) | Authorization concept, SU21 / SLG0 setup |
| [docs/08_test_scenarios.md](docs/08_test_scenarios.md) | ABAP Unit + manual/integration test matrix |
| [docs/09_demo_guide.md](docs/09_demo_guide.md) | Step-by-step demo script |
| [docs/10_version_history.md](docs/10_version_history.md) | Version history + roadmap |
| [docs/11_deployment_abapgit.md](docs/11_deployment_abapgit.md) | Pull procedure, activation order, checklist |
| [docs/12_adaptation_points.md](docs/12_adaptation_points.md) | **Read before activating** — release / config items to verify |

## Status

Phase 1 built. Pending in-system syntax check, ATC run, and activation in the
target system — see `docs/12_adaptation_points.md` for the items that depend on
the target release and payroll configuration.
