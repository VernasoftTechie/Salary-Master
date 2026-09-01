"! ABAP Unit - CTC & aggregation math ( no HCM access )
CLASS ltcl_ctc DEFINITION FINAL FOR TESTING
  DURATION SHORT
  RISK LEVEL HARMLESS.

  PRIVATE SECTION.
    DATA mo_cut TYPE REF TO zcl_hr_salmst_ctc.

    METHODS setup.
    METHODS wage
      IMPORTING iv_cat         TYPE zhr_salmst_category
                iv_amount      TYPE maxbt
      RETURNING VALUE(rs_wage) TYPE zif_hr_salmst_types=>ty_wage.

    METHODS summarize_splits_by_category FOR TESTING.
    METHODS deductions_returned_positive FOR TESTING.
    METHODS net_defaults_to_gross_minus_ded FOR TESTING.
    METHODS overrides_win FOR TESTING.
    METHODS ctc_annualises_recurring FOR TESTING.
    METHODS ctc_adds_annual_components FOR TESTING.
    METHODS ctc_guards_zero_factor FOR TESTING.
ENDCLASS.


CLASS ltcl_ctc IMPLEMENTATION.

  METHOD setup.
    mo_cut = zcl_hr_salmst_ctc=>get_instance( ).
  ENDMETHOD.

  METHOD wage.
    rs_wage = VALUE #( category = iv_cat amount = iv_amount currency = 'INR' ).
  ENDMETHOD.

  METHOD summarize_splits_by_category.
    DATA(lt_wage) = VALUE zif_hr_salmst_types=>ty_wage_t(
      ( wage( iv_cat = zif_hr_salmst_types=>category-earning              iv_amount = '5000.00' ) )
      ( wage( iv_cat = zif_hr_salmst_types=>category-earning              iv_amount = '1500.00' ) )
      ( wage( iv_cat = zif_hr_salmst_types=>category-deduction            iv_amount = '800.00'  ) )
      ( wage( iv_cat = zif_hr_salmst_types=>category-employer_contribution iv_amount = '650.00'  ) )
      ( wage( iv_cat = zif_hr_salmst_types=>category-statutory            iv_amount = '999.00'  ) ) ).

    DATA(ls) = mo_cut->summarize( lt_wage ).

    cl_abap_unit_assert=>assert_equals( act = ls-total_earnings              exp = '6500.00' ).
    cl_abap_unit_assert=>assert_equals( act = ls-total_deductions            exp = '800.00' ).
    cl_abap_unit_assert=>assert_equals( act = ls-total_employer_contribution exp = '650.00' ).
    cl_abap_unit_assert=>assert_equals( act = ls-currency                    exp = 'INR' ).
  ENDMETHOD.

  METHOD deductions_returned_positive.
    DATA(lt_wage) = VALUE zif_hr_salmst_types=>ty_wage_t(
      ( wage( iv_cat = zif_hr_salmst_types=>category-deduction iv_amount = '-1200.00' ) ) ).

    cl_abap_unit_assert=>assert_equals(
      act = mo_cut->summarize( lt_wage )-total_deductions
      exp = '1200.00' ).
  ENDMETHOD.

  METHOD net_defaults_to_gross_minus_ded.
    DATA(lt_wage) = VALUE zif_hr_salmst_types=>ty_wage_t(
      ( wage( iv_cat = zif_hr_salmst_types=>category-earning   iv_amount = '4000.00' ) )
      ( wage( iv_cat = zif_hr_salmst_types=>category-deduction iv_amount = '500.00'  ) ) ).

    DATA(ls) = mo_cut->summarize( lt_wage ).

    cl_abap_unit_assert=>assert_equals( act = ls-gross_salary exp = '4000.00' ).
    cl_abap_unit_assert=>assert_equals( act = ls-net_salary   exp = '3500.00' ).
  ENDMETHOD.

  METHOD overrides_win.
    DATA(lt_wage) = VALUE zif_hr_salmst_types=>ty_wage_t(
      ( wage( iv_cat = zif_hr_salmst_types=>category-earning iv_amount = '4000.00' ) ) ).

    DATA(ls) = mo_cut->summarize( it_wage          = lt_wage
                                  iv_gross_override = '9999.00'
                                  iv_net_override   = '7777.00' ).

    cl_abap_unit_assert=>assert_equals( act = ls-gross_salary exp = '9999.00' ).
    cl_abap_unit_assert=>assert_equals( act = ls-net_salary   exp = '7777.00' ).
  ENDMETHOD.

  METHOD ctc_annualises_recurring.
    DATA(ls_summary) = VALUE zcl_hr_salmst_ctc=>ty_summary(
      total_earnings              = '5000.00'
      total_employer_contribution = '600.00' ).

    cl_abap_unit_assert=>assert_equals(
      act = mo_cut->calculate_ctc( ls_summary )
      exp = '67200.00' ).                       " ( 5000 + 600 ) * 12
  ENDMETHOD.

  METHOD ctc_adds_annual_components.
    DATA(ls_summary) = VALUE zcl_hr_salmst_ctc=>ty_summary( total_earnings = '1000.00' ).

    cl_abap_unit_assert=>assert_equals(
      act = mo_cut->calculate_ctc( is_summary           = ls_summary
                                   iv_annual_components = '5000.00' )
      exp = '17000.00' ).                        " 1000 * 12 + 5000
  ENDMETHOD.

  METHOD ctc_guards_zero_factor.
    DATA(ls_summary) = VALUE zcl_hr_salmst_ctc=>ty_summary( total_earnings = '1000.00' ).

    cl_abap_unit_assert=>assert_equals(
      act = mo_cut->calculate_ctc( is_summary          = ls_summary
                                   iv_periods_per_year = 0 )
      exp = '12000.00' ).
  ENDMETHOD.

ENDCLASS.
