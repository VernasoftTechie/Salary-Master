"! <p class="shorttext">Salary Master - in-memory data source double</p>
"! Deterministic ZIF_HR_SALMST_DATA_SOURCE implementation for ABAP Unit.
"! Seed it with SET_* helpers, then inject via
"! ZCL_HR_SALMST_QUERY=>create( io_data_source = ... ).
CLASS zcl_hr_salmst_ds_mock DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.

    INTERFACES zif_hr_salmst_data_source.

    METHODS set_employees
      IMPORTING it_employee TYPE zif_hr_salmst_types=>ty_employee_t.

    METHODS set_wages
      IMPORTING iv_pernr TYPE pernr_d
                it_wage  TYPE zif_hr_salmst_types=>ty_wage_t.

    METHODS set_timeline
      IMPORTING iv_pernr    TYPE pernr_d
                it_timeline TYPE zif_hr_salmst_types=>ty_timeline_t.

    METHODS set_payroll_history
      IMPORTING iv_pernr TYPE pernr_d
                it_hist  TYPE zif_hr_salmst_types=>ty_payroll_hist_t.

    "! Force get_employees to raise, to test error propagation.
    METHODS raise_on_employees.

  PRIVATE SECTION.
    DATA mt_employee TYPE zif_hr_salmst_types=>ty_employee_t.
    DATA mv_raise    TYPE abap_bool.

    TYPES:
      BEGIN OF ty_wage_by_pernr,
        pernr TYPE pernr_d,
        wages TYPE zif_hr_salmst_types=>ty_wage_t,
      END OF ty_wage_by_pernr,
      BEGIN OF ty_tl_by_pernr,
        pernr    TYPE pernr_d,
        timeline TYPE zif_hr_salmst_types=>ty_timeline_t,
      END OF ty_tl_by_pernr,
      BEGIN OF ty_ph_by_pernr,
        pernr TYPE pernr_d,
        hist  TYPE zif_hr_salmst_types=>ty_payroll_hist_t,
      END OF ty_ph_by_pernr.

    DATA mt_wage TYPE HASHED TABLE OF ty_wage_by_pernr WITH UNIQUE KEY pernr.
    DATA mt_tl   TYPE HASHED TABLE OF ty_tl_by_pernr WITH UNIQUE KEY pernr.
    DATA mt_ph   TYPE HASHED TABLE OF ty_ph_by_pernr WITH UNIQUE KEY pernr.
ENDCLASS.



CLASS zcl_hr_salmst_ds_mock IMPLEMENTATION.

  METHOD set_employees.
    mt_employee = it_employee.
  ENDMETHOD.

  METHOD set_wages.
    DELETE mt_wage WHERE pernr = iv_pernr.
    INSERT VALUE #( pernr = iv_pernr wages = it_wage ) INTO TABLE mt_wage.
  ENDMETHOD.

  METHOD set_timeline.
    DELETE mt_tl WHERE pernr = iv_pernr.
    INSERT VALUE #( pernr = iv_pernr timeline = it_timeline ) INTO TABLE mt_tl.
  ENDMETHOD.

  METHOD set_payroll_history.
    DELETE mt_ph WHERE pernr = iv_pernr.
    INSERT VALUE #( pernr = iv_pernr hist = it_hist ) INTO TABLE mt_ph.
  ENDMETHOD.

  METHOD raise_on_employees.
    mv_raise = abap_true.
  ENDMETHOD.

  METHOD zif_hr_salmst_data_source~get_employees.
    IF mv_raise = abap_true.
      zcx_hr_salmst=>raise_text( 'Mock: forced failure' ).
    ENDIF.

    rt_employee = mt_employee.

    IF is_selection-pernr IS NOT INITIAL.
      DELETE rt_employee WHERE pernr NOT IN is_selection-pernr.
    ENDIF.
    IF is_selection-company_code IS NOT INITIAL.
      DELETE rt_employee WHERE company_code NOT IN is_selection-company_code.
    ENDIF.
    IF is_selection-payroll_area IS NOT INITIAL.
      DELETE rt_employee WHERE payroll_area NOT IN is_selection-payroll_area.
    ENDIF.
  ENDMETHOD.

  METHOD zif_hr_salmst_data_source~get_wage_breakdown.
    ASSIGN mt_wage[ pernr = iv_pernr ] TO FIELD-SYMBOL(<w>).
    IF sy-subrc = 0.
      rt_wage = <w>-wages.
    ENDIF.
  ENDMETHOD.

  METHOD zif_hr_salmst_data_source~get_basic_pay_timeline.
    ASSIGN mt_tl[ pernr = iv_pernr ] TO FIELD-SYMBOL(<t>).
    IF sy-subrc = 0.
      rt_timeline = <t>-timeline.
    ENDIF.
  ENDMETHOD.

  METHOD zif_hr_salmst_data_source~get_payroll_history.
    ASSIGN mt_ph[ pernr = iv_pernr ] TO FIELD-SYMBOL(<p>).
    IF sy-subrc = 0.
      rt_hist = <p>-hist.
      IF iv_periods > 0 AND lines( rt_hist ) > iv_periods.
        DELETE rt_hist FROM iv_periods + 1.
      ENDIF.
    ENDIF.
  ENDMETHOD.

ENDCLASS.
