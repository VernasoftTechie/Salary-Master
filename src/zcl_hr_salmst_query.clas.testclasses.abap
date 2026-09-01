"! ABAP Unit - RAP query provider ( data source mocked, no HCM access ).
"!
"! Scope note: these tests exercise entity dispatch, the response contract
"! ( set_data / total count ) and the "Pernr required" guard on child
"! entities. Filter-driven paths ( company code / key date translation ) are
"! covered by the manual B-series in docs/08_test_scenarios.md, because
"! constructing RAP filter conditions in a unit test is release-specific.
"! If CL_RAP_QUERY_*_PROVIDER test helpers differ on your release, adjust
"! the RUN helper only - ltcl_ctc stays release-independent.
CLASS ltcl_query DEFINITION FINAL FOR TESTING
  DURATION SHORT
  RISK LEVEL HARMLESS.

  PRIVATE SECTION.
    DATA mo_mock TYPE REF TO zcl_hr_salmst_ds_mock.
    DATA mo_cut  TYPE REF TO zcl_hr_salmst_query.

    METHODS setup.
    METHODS emp
      IMPORTING iv_pernr      TYPE numc8
      RETURNING VALUE(rs_emp) TYPE zif_hr_salmst_types=>ty_employee.

    METHODS run
      IMPORTING iv_entity     TYPE string
                iv_want_count TYPE abap_bool DEFAULT abap_false
      EXPORTING et_data       TYPE STANDARD TABLE
                ev_count      TYPE i
      RAISING   cx_rap_query_provider.

    METHODS employee_dispatch_returns_rows FOR TESTING.
    METHODS employee_count_is_reported FOR TESTING.
    METHODS wage_without_pernr_raises FOR TESTING.
    METHODS unknown_entity_raises FOR TESTING.
ENDCLASS.


CLASS ltcl_query IMPLEMENTATION.

  METHOD setup.
    mo_mock = NEW #( ).
    mo_cut  = NEW #( io_data_source = mo_mock ).
  ENDMETHOD.

  METHOD emp.
    rs_emp = VALUE #( pernr         = iv_pernr
                      company_code  = '1000'
                      employee_name = |Employee { iv_pernr }|
                      currency      = 'INR'
                      basic_pay     = '5000.00' ).
  ENDMETHOD.

  METHOD run.
    DATA(lo_request) = cl_rap_query_request_provider=>create_request_for_tests(
      iv_entity_name                   = CONV #( iv_entity )
      iv_is_data_requested             = abap_true
      iv_is_total_num_of_rec_requested = iv_want_count ).

    DATA(lo_response) = cl_rap_query_response_provider=>create_response_for_tests( ).

    mo_cut->if_rap_query_provider~select( io_request  = lo_request
                                         io_response = lo_response ).

    lo_response->get_data_for_tests( IMPORTING et_data_rows = et_data ).
    ev_count = lo_response->get_total_number_of_records_for_tests( ).
  ENDMETHOD.

  METHOD employee_dispatch_returns_rows.
    mo_mock->set_employees( VALUE #( ( emp( '00000001' ) )
                                     ( emp( '00000002' ) ) ) ).

    DATA lt_data TYPE zif_hr_salmst_types=>ty_employee_t.
    run( EXPORTING iv_entity = zif_hr_salmst_types=>entity-employee
         IMPORTING et_data   = lt_data ).

    cl_abap_unit_assert=>assert_equals( act = lines( lt_data ) exp = 2 ).
  ENDMETHOD.

  METHOD employee_count_is_reported.
    mo_mock->set_employees( VALUE #( ( emp( '00000001' ) )
                                     ( emp( '00000002' ) )
                                     ( emp( '00000003' ) ) ) ).

    DATA lt_data TYPE zif_hr_salmst_types=>ty_employee_t.
    DATA lv_count TYPE i.
    run( EXPORTING iv_entity     = zif_hr_salmst_types=>entity-employee
                   iv_want_count = abap_true
         IMPORTING et_data       = lt_data
                   ev_count      = lv_count ).

    cl_abap_unit_assert=>assert_equals( act = lv_count exp = 3 ).
  ENDMETHOD.

  METHOD wage_without_pernr_raises.
    DATA lt_data TYPE zif_hr_salmst_types=>ty_wage_t.
    TRY.
        run( EXPORTING iv_entity = zif_hr_salmst_types=>entity-wage
             IMPORTING et_data   = lt_data ).
        cl_abap_unit_assert=>fail( 'Expected cx_rap_query_provider (Pernr required)' ).
      CATCH cx_rap_query_provider.
        " expected
    ENDTRY.
  ENDMETHOD.

  METHOD unknown_entity_raises.
    DATA lt_data TYPE zif_hr_salmst_types=>ty_employee_t.
    TRY.
        run( EXPORTING iv_entity = `ZI_SOMETHING_ELSE`
             IMPORTING et_data   = lt_data ).
        cl_abap_unit_assert=>fail( 'Expected cx_rap_query_provider (unknown entity)' ).
      CATCH cx_rap_query_provider.
        " expected
    ENDTRY.
  ENDMETHOD.

ENDCLASS.
