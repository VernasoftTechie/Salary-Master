"! <p class="shorttext">Salary Master - central type &amp; constant pool</p>
"! DDIC-independent contract shared by the RAP query provider
"! ( ZCL_HR_SALMST_QUERY ) and the executable report ( ZCL_HR_SALMST_REPORT ).
"! No dependency on any Z persistence table - data is sourced live from
"! standard HCM infotypes and payroll cluster results.
INTERFACE zif_hr_salmst_types
  PUBLIC.

  "--------------------------------------------------------------------
  " Wage type categories (mirrors domain ZHR_SALMST_CATEGORY)
  "--------------------------------------------------------------------
  CONSTANTS:
    BEGIN OF category,
      earning              TYPE zhr_salmst_category VALUE 'E',
      deduction            TYPE zhr_salmst_category VALUE 'D',
      employer_contribution TYPE zhr_salmst_category VALUE 'C',
      statutory            TYPE zhr_salmst_category VALUE 'S',
    END OF category.

  "! Technical wage types read from the international payroll result.
  "! Adaptation point: adjust to the customer's schema if different.
  CONSTANTS:
    BEGIN OF tech_wagetype,
      gross      TYPE lgart VALUE '/101',
      net_amount TYPE lgart VALUE '/560',
      net_bank   TYPE lgart VALUE '/559',
    END OF tech_wagetype.

  CONSTANTS:
    c_default_history_periods TYPE i VALUE 24.

  "--------------------------------------------------------------------
  " Entity ids handled by the RAP query provider
  "--------------------------------------------------------------------
  CONSTANTS:
    BEGIN OF entity,
      employee        TYPE string VALUE 'ZI_HR_SALMST_EMP',
      wage            TYPE string VALUE 'ZI_HR_SALMST_WAGE',
      timeline        TYPE string VALUE 'ZI_HR_SALMST_TL',
      payroll_history TYPE string VALUE 'ZI_HR_SALMST_PYH',
    END OF entity.

  "--------------------------------------------------------------------
  " Ranges
  "--------------------------------------------------------------------
  TYPES:
    ty_r_pernr  TYPE RANGE OF pernr_d,
    ty_r_bukrs  TYPE RANGE OF bukrs,
    ty_r_abkrs  TYPE RANGE OF abkrs,
    ty_r_lgart  TYPE RANGE OF lgart,
    ty_r_kostl  TYPE RANGE OF kostl,
    ty_r_orgeh  TYPE RANGE OF orgeh.

  "! Normalised selection passed into the data source.
  TYPES:
    BEGIN OF ty_selection,
      pernr           TYPE ty_r_pernr,
      company_code    TYPE ty_r_bukrs,
      payroll_area    TYPE ty_r_abkrs,
      cost_center     TYPE ty_r_kostl,
      org_unit        TYPE ty_r_orgeh,
      wage_type       TYPE ty_r_lgart,
      key_date        TYPE dats,
      history_periods TYPE i,
    END OF ty_selection.

  "--------------------------------------------------------------------
  " Employee salary snapshot (query root / report line)
  "--------------------------------------------------------------------
  TYPES:
    BEGIN OF ty_employee,
      pernr                       TYPE pernr_d,
      employee_name               TYPE emnam,
      company_code                TYPE bukrs,
      company_code_name           TYPE butxt,
      payroll_area                TYPE abkrs,
      payroll_area_name           TYPE text40,
      cost_center                 TYPE kostl,
      org_unit                    TYPE orgeh,
      org_unit_name               TYPE text40,
      employment_status           TYPE stat2,
      employment_status_text      TYPE text40,
      currency                    TYPE waers,
      basic_pay                   TYPE maxbt,
      total_allowances            TYPE maxbt,
      total_deductions            TYPE maxbt,
      total_employer_contribution TYPE maxbt,
      gross_salary                TYPE maxbt,
      net_salary                  TYPE maxbt,
      annual_ctc                  TYPE maxbt,
      payroll_period              TYPE fpper,
      pay_date                    TYPE dats,
      key_date                    TYPE dats,
      has_payroll_result          TYPE abap_bool,
    END OF ty_employee,
    ty_employee_t TYPE STANDARD TABLE OF ty_employee WITH EMPTY KEY.

  "--------------------------------------------------------------------
  " Wage type breakdown (latest / requested payroll result)
  "--------------------------------------------------------------------
  TYPES:
    BEGIN OF ty_wage,
      pernr           TYPE pernr_d,
      payroll_period  TYPE fpper,
      sequence_no     TYPE cdseq,
      wage_type       TYPE lgart,
      wage_type_text  TYPE lgtxt,
      category        TYPE zhr_salmst_category,
      category_text   TYPE text20,
      amount          TYPE maxbt,
      number          TYPE pranz,
      rate            TYPE maxbt,
      currency        TYPE waers,
    END OF ty_wage,
    ty_wage_t TYPE STANDARD TABLE OF ty_wage WITH EMPTY KEY.

  "--------------------------------------------------------------------
  " Basic pay timeline (IT0008 history)
  "--------------------------------------------------------------------
  TYPES:
    BEGIN OF ty_timeline,
      pernr           TYPE pernr_d,
      valid_from      TYPE begda,
      valid_to        TYPE endda,
      pay_scale_type  TYPE trfar,
      pay_scale_area  TYPE trfgb,
      pay_scale_group TYPE trfgr,
      pay_scale_level TYPE trfst,
      basic_amount    TYPE maxbt,
      annual_salary   TYPE ansal,
      currency        TYPE waers,
      wage_detail     TYPE string,
      changed_on      TYPE dats,
      changed_by      TYPE uname,
    END OF ty_timeline,
    ty_timeline_t TYPE STANDARD TABLE OF ty_timeline WITH EMPTY KEY.

  "--------------------------------------------------------------------
  " Payroll history (one row per payroll result)
  "--------------------------------------------------------------------
  TYPES:
    BEGIN OF ty_payroll_hist,
      pernr                       TYPE pernr_d,
      sequence_no                 TYPE cdseq,
      payroll_period              TYPE fpper,
      for_period                  TYPE fpper,
      pay_date                    TYPE dats,
      run_type                    TYPE char1,
      gross_salary                TYPE maxbt,
      net_salary                  TYPE maxbt,
      total_deductions            TYPE maxbt,
      total_employer_contribution TYPE maxbt,
      currency                    TYPE waers,
    END OF ty_payroll_hist,
    ty_payroll_hist_t TYPE STANDARD TABLE OF ty_payroll_hist WITH EMPTY KEY.

ENDINTERFACE.
