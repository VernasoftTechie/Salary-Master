"! <p class="shorttext">Salary Master - HCM data source contract</p>
"! Every infotype / payroll-cluster read lives behind this interface so that
"! <ul>
"! <li>the RAP query provider and the executable report share one implementation, and</li>
"! <li>ABAP Unit tests can inject an in-memory double ( ZCL_HR_SALMST_DATA_SOURCE_MOCK ).</li>
"! </ul>
"! All methods are strictly read-only.
INTERFACE zif_hr_salmst_data_source
  PUBLIC.

  "! Employee salary snapshots for the given selection, valid on key_date.
  METHODS get_employees
    IMPORTING
      !is_selection      TYPE zif_hr_salmst_types=>ty_selection
    RETURNING
      VALUE(rt_employee) TYPE zif_hr_salmst_types=>ty_employee_t
    RAISING
      zcx_hr_salmst.

  "! Wage-type breakdown of one payroll result.
  "! iv_sequence_no initial -> latest actual result on/near key_date.
  METHODS get_wage_breakdown
    IMPORTING
      !iv_pernr       TYPE pernr_d
      !iv_key_date    TYPE dats
      !iv_sequence_no TYPE cdseq OPTIONAL
    RETURNING
      VALUE(rt_wage)  TYPE zif_hr_salmst_types=>ty_wage_t
    RAISING
      zcx_hr_salmst.

  "! Full IT0008 basic-pay history for one employee (newest first).
  METHODS get_basic_pay_timeline
    IMPORTING
      !iv_pernr          TYPE pernr_d
    RETURNING
      VALUE(rt_timeline) TYPE zif_hr_salmst_types=>ty_timeline_t
    RAISING
      zcx_hr_salmst.

  "! Last iv_periods actual payroll results for one employee (newest first).
  METHODS get_payroll_history
    IMPORTING
      !iv_pernr      TYPE pernr_d
      !iv_periods    TYPE i DEFAULT zif_hr_salmst_types=>c_default_history_periods
    RETURNING
      VALUE(rt_hist) TYPE zif_hr_salmst_types=>ty_payroll_hist_t
    RAISING
      zcx_hr_salmst.

ENDINTERFACE.
