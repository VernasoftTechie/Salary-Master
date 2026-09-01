"! <p class="shorttext">Salary Master - CTC &amp; wage aggregation math</p>
"! Pure, side-effect-free calculations. Isolated here so the numbers are
"! unit-tested independently of any HCM read. See docs/03_technical_spec.md
"! for the CTC definition and its known limitations.
CLASS zcl_hr_salmst_ctc DEFINITION
  PUBLIC
  FINAL
  CREATE PRIVATE.

  PUBLIC SECTION.

    TYPES:
      BEGIN OF ty_summary,
        total_earnings              TYPE maxbt,
        total_deductions            TYPE maxbt,
        total_employer_contribution TYPE maxbt,
        gross_salary                TYPE maxbt,
        net_salary                  TYPE maxbt,
        currency                    TYPE waers,
      END OF ty_summary.

    CONSTANTS c_periods_per_year TYPE i VALUE 12.

    CLASS-METHODS get_instance
      RETURNING VALUE(ro_instance) TYPE REF TO zcl_hr_salmst_ctc.

    "! Aggregate a categorised wage-type list into earning / deduction /
    "! employer-contribution totals. Deductions are returned as a positive
    "! magnitude regardless of the sign carried in the payroll result.
    METHODS summarize
      IMPORTING
        !it_wage          TYPE zif_hr_salmst_types=>ty_wage_t
        !iv_gross_override TYPE maxbt OPTIONAL
        !iv_net_override   TYPE maxbt OPTIONAL
      RETURNING
        VALUE(rs_summary) TYPE ty_summary.

    "! Annualised cost to company.
    "! CTC = ( monthly recurring earnings + monthly employer contributions )
    "!       x periods_per_year  +  iv_annual_components.
    METHODS calculate_ctc
      IMPORTING
        !is_summary          TYPE ty_summary
        !iv_annual_components TYPE maxbt OPTIONAL
        !iv_periods_per_year TYPE i DEFAULT c_periods_per_year
      RETURNING
        VALUE(rv_ctc)        TYPE maxbt.

  PRIVATE SECTION.
    CLASS-DATA go_instance TYPE REF TO zcl_hr_salmst_ctc.
ENDCLASS.



CLASS zcl_hr_salmst_ctc IMPLEMENTATION.

  METHOD get_instance.
    IF go_instance IS NOT BOUND.
      go_instance = NEW #( ).
    ENDIF.
    ro_instance = go_instance.
  ENDMETHOD.

  METHOD summarize.
    LOOP AT it_wage ASSIGNING FIELD-SYMBOL(<wage>).
      IF rs_summary-currency IS INITIAL AND <wage>-currency IS NOT INITIAL.
        rs_summary-currency = <wage>-currency.
      ENDIF.
      CASE <wage>-category.
        WHEN zif_hr_salmst_types=>category-earning.
          rs_summary-total_earnings = rs_summary-total_earnings + abs( <wage>-amount ).
        WHEN zif_hr_salmst_types=>category-deduction.
          rs_summary-total_deductions = rs_summary-total_deductions + abs( <wage>-amount ).
        WHEN zif_hr_salmst_types=>category-employer_contribution.
          rs_summary-total_employer_contribution
            = rs_summary-total_employer_contribution + abs( <wage>-amount ).
        WHEN OTHERS.
          " statutory / technical wage types are not summed
      ENDCASE.
    ENDLOOP.

    rs_summary-gross_salary = COND #( WHEN iv_gross_override IS SUPPLIED AND iv_gross_override <> 0
                                      THEN iv_gross_override
                                      ELSE rs_summary-total_earnings ).

    rs_summary-net_salary = COND #( WHEN iv_net_override IS SUPPLIED AND iv_net_override <> 0
                                    THEN iv_net_override
                                    ELSE rs_summary-gross_salary - rs_summary-total_deductions ).
  ENDMETHOD.

  METHOD calculate_ctc.
    DATA(lv_factor) = COND i( WHEN iv_periods_per_year > 0 THEN iv_periods_per_year ELSE c_periods_per_year ).
    rv_ctc = ( is_summary-total_earnings + is_summary-total_employer_contribution ) * lv_factor
             + iv_annual_components.
  ENDMETHOD.

ENDCLASS.
