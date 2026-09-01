# Deployment — abapGit

## Repo layout

```
/.abapgit.xml         STARTING_FOLDER = /src/ , FOLDER_LOGIC = PREFIX , MASTER_LANGUAGE = E
/src/                 all repository objects (flat, PREFIX logic)
/docs/                specifications (ignored by abapGit)
/README.md            ignored by abapGit
```

No `package.devc.xml` is shipped — **you assign the package on pull**.

## Pull procedure

1. abapGit → *New Online* → URL `https://github.com/VernasoftTechie/Salary-Master.git`.
2. Package: **`ZHR_UTIL`** — **every** object in `/src/` (message class, domain +
   data element, interfaces, classes, custom entities, projections, metadata
   extension, value helps, service definition + binding, program) is assigned to
   this one package. Folder logic: **PREFIX**.
3. Pull. abapGit will report missing DDIC/Basis prerequisites — create these
   **first**, then pull again:
   * Message class `ZMSG_HR_SALMST` — comes from the repo (`zmsg_hr_salmst.msag.xml`).
   * Domain/data element `ZHR_SALMST_CATEGORY` — from the repo.
   * Authorization object `ZHR_SALMST` — **SU21, manual** (`docs/06_security.md`).
   * Application Log object `ZHR_SALMST` — **SLG0, manual** (`docs/06_security.md`).

## Activation order (if abapGit's mass activation struggles)

1. `ZMSG_HR_SALMST`, `ZHR_SALMST_CATEGORY` (domain + data element)
2. `ZIF_HR_SALMST_TYPES`, `ZCX_HR_SALMST`
3. `ZCL_HR_SALMST_CTC`, `ZCL_HR_SALMST_LOG`, `ZCL_HR_SALMST_AUTH`
4. `ZIF_HR_SALMST_DATA_SOURCE` → `ZCL_HR_SALMST_DATA_SOURCE`, `ZCL_HR_SALMST_DS_MOCK`
5. `ZI_HR_SALMST_EMP` / `_WAGE` / `_TL` / `_PYH` (custom entities)
6. `ZCL_HR_SALMST_QUERY`
7. `ZI_HR_SALMST_VH_BUKRS`, `ZI_HR_SALMST_VH_ABKRS`
8. `ZC_HR_SALMST_EMP` / `_WAGE` / `_TL` / `_PYH` (projections)
9. `ZC_HR_SALMST_EMP` (metadata extension)
10. `ZUI_HR_SALMST_O4` (service definition → binding); activate & publish the binding
11. `ZCL_HR_SALMST_REPORT`, `ZHR_SALMST_REPORT`

## Post-deploy checklist

- [ ] ATC run over the `ZHR_UTIL` object set — clean
- [ ] `ZCL_HR_SALMST_CTC` / `ZCL_HR_SALMST_QUERY` unit tests green
- [ ] Service binding `ZUI_HR_SALMST_O4` published; `/IWFND/MAINT_SERVICE` not
      needed (V4 local)
- [ ] SU21 `ZHR_SALMST` + PFCG role values
- [ ] SLG0 `ZHR_SALMST`
- [ ] Review `docs/12_adaptation_points.md` and apply the customer-specific bits
