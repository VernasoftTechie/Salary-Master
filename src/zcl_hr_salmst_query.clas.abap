"! <p class="shorttext">Salary Master - RAP query provider</p>
"! Implements the unmanaged query for the four custom entities
"! ZI_HR_SALMST_EMP / _WAGE / _TL / _PYH.
"! All data access is delegated to ZIF_HR_SALMST_DATA_SOURCE; this class
"! only translates the RAP request ( filter / paging / sorting / count )
"! and shapes the response.
CLASS zcl_hr_salmst_query DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.

    INTERFACES if_rap_query_provider.

    METHODS constructor
      IMPORTING io_data_source TYPE REF TO zif_hr_salmst_data_source OPTIONAL.

  PRIVATE SECTION.

    DATA mo_ds  TYPE REF TO zif_hr_salmst_data_source.
    DATA mo_ctc TYPE REF TO zcl_hr_salmst_ctc.

    METHODS build_selection
      IMPORTING io_request          TYPE REF TO if_rap_query_request
      RETURNING VALUE(rs_selection) TYPE zif_hr_salmst_types=>ty_selection
      RAISING   zcx_hr_salmst.

    METHODS select_employees
      IMPORTING io_request  TYPE REF TO if_rap_query_request
                io_response TYPE REF TO if_rap_query_response
      RAISING   zcx_hr_salmst.

    METHODS select_wages
      IMPORTING io_request  TYPE REF TO if_rap_query_request
                io_response TYPE REF TO if_rap_query_response
      RAISING   zcx_hr_salmst.

    METHODS select_timeline
      IMPORTING io_request  TYPE REF TO if_rap_query_request
                io_response TYPE REF TO if_rap_query_response
      RAISING   zcx_hr_salmst.

    METHODS select_payroll_history
      IMPORTING io_request  TYPE REF TO if_rap_query_request
                io_response TYPE REF TO if_rap_query_response
      RAISING   zcx_hr_salmst.

    METHODS pernr_range_from_request
      IMPORTING io_request      TYPE REF TO if_rap_query_request
      RETURNING VALUE(rt_range)  TYPE zif_hr_salmst_types=>ty_r_pernr
      RAISING   zcx_hr_salmst.

    METHODS sequence_from_request
      IMPORTING io_request     TYPE REF TO if_rap_query_request
      RETURNING VALUE(rv_seqnr) TYPE cdseq.

    METHODS finalize
      IMPORTING io_request  TYPE REF TO if_rap_query_request
                io_response TYPE REF TO if_rap_query_response
      CHANGING  ct_data     TYPE STANDARD TABLE.
ENDCLASS.



CLASS zcl_hr_salmst_query IMPLEMENTATION.

  METHOD constructor.
    mo_ds  = COND #( WHEN io_data_source IS BOUND
                     THEN io_data_source
                     ELSE zcl_hr_salmst_data_source=>get_instance( ) ).
    mo_ctc = zcl_hr_salmst_ctc=>get_instance( ).
  ENDMETHOD.

  "==================================================================
  METHOD if_rap_query_provider~select.
    TRY.
        DATA(lv_entity) = to_upper( io_request->get_entity_id( ) ).
        IF lv_entity CS 'SALMST_WAGE'.
          select_wages( io_request = io_request io_response = io_response ).
        ELSEIF lv_entity CS 'SALMST_TL'.
          select_timeline( io_request = io_request io_response = io_response ).
        ELSEIF lv_entity CS 'SALMST_PYH'.
          select_payroll_history( io_request = io_request io_response = io_response ).
        ELSEIF lv_entity CS 'SALMST_EMP'.
          select_employees( io_request = io_request io_response = io_response ).
        ELSE.
          RAISE EXCEPTION TYPE cx_rap_query_provider
            MESSAGE e001(zmsg_hr_salmst)
            WITH 'Unsupported entity' lv_entity space space.
        ENDIF.

      CATCH zcx_hr_salmst INTO DATA(lx_app).
        RAISE EXCEPTION TYPE cx_rap_query_provider
          MESSAGE e001(zmsg_hr_salmst)
          WITH lx_app->get_text( ) space space space.
    ENDTRY.
  ENDMETHOD.

  "==================================================================
  METHOD build_selection.
    rs_selection-key_date        = sy-datum.
    rs_selection-history_periods = zif_hr_salmst_types=>c_default_history_periods.

    DATA(lt_pairs) = io_request->get_filter( )->get_as_ranges( ).

    LOOP AT lt_pairs INTO DATA(ls_pair).
      ASSIGN ls_pair-range->* TO FIELD-SYMBOL(<range>).
      IF <range> IS NOT ASSIGNED.
        CONTINUE.
      ENDIF.

      CASE to_upper( ls_pair-name ).
        WHEN 'PERNR'.        rs_selection-pernr        = CORRESPONDING #( <range> ).
        WHEN 'COMPANYCODE'.  rs_selection-company_code = CORRESPONDING #( <range> ).
        WHEN 'PAYROLLAREA'.  rs_selection-payroll_area = CORRESPONDING #( <range> ).
        WHEN 'COSTCENTER'.   rs_selection-cost_center  = CORRESPONDING #( <range> ).
        WHEN 'ORGUNIT'.      rs_selection-org_unit     = CORRESPONDING #( <range> ).
        WHEN 'WAGETYPE'.     rs_selection-wage_type    = CORRESPONDING #( <range> ).
        WHEN 'KEYDATE'.
          IF lines( <range> ) > 0.
            ASSIGN COMPONENT 'LOW' OF STRUCTURE <range>[ 1 ] TO FIELD-SYMBOL(<low>).
            IF sy-subrc = 0 AND <low> IS NOT INITIAL.
              rs_selection-key_date = <low>.
            ENDIF.
          ENDIF.
        WHEN OTHERS.
          " element not part of the selection contract - ignored
      ENDCASE.
    ENDLOOP.
  ENDMETHOD.

  "==================================================================
  METHOD select_employees.
    DATA(ls_sel) = build_selection( io_request ).

    DATA(lt_emp) = mo_ds->get_employees( ls_sel ).
    zcl_hr_salmst_auth=>get_instance( )->filter_authorized( CHANGING ct_employee = lt_emp ).

    finalize( EXPORTING io_request  = io_request
                        io_response = io_response
              CHANGING  ct_data     = lt_emp ).
  ENDMETHOD.

  "==================================================================
  METHOD select_wages.
    DATA lt_wage TYPE zif_hr_salmst_types=>ty_wage_t.

    DATA(lt_pernr) = pernr_range_from_request( io_request ).
    DATA(lv_seqnr) = sequence_from_request( io_request ).

    LOOP AT lt_pernr INTO DATA(ls_pernr).
      APPEND LINES OF mo_ds->get_wage_breakdown( iv_pernr       = CONV pernr_d( ls_pernr-low )
                                                 iv_key_date    = sy-datum
                                                 iv_sequence_no = lv_seqnr ) TO lt_wage.
    ENDLOOP.

    finalize( EXPORTING io_request  = io_request
                        io_response = io_response
              CHANGING  ct_data     = lt_wage ).
  ENDMETHOD.

  "==================================================================
  METHOD select_timeline.
    DATA lt_tl TYPE zif_hr_salmst_types=>ty_timeline_t.

    LOOP AT pernr_range_from_request( io_request ) INTO DATA(ls_pernr).
      APPEND LINES OF mo_ds->get_basic_pay_timeline( CONV pernr_d( ls_pernr-low ) ) TO lt_tl.
    ENDLOOP.

    finalize( EXPORTING io_request  = io_request
                        io_response = io_response
              CHANGING  ct_data     = lt_tl ).
  ENDMETHOD.

  "==================================================================
  METHOD select_payroll_history.
    DATA lt_hist TYPE zif_hr_salmst_types=>ty_payroll_hist_t.

    LOOP AT pernr_range_from_request( io_request ) INTO DATA(ls_pernr).
      APPEND LINES OF mo_ds->get_payroll_history(
        iv_pernr   = CONV pernr_d( ls_pernr-low )
        iv_periods = zif_hr_salmst_types=>c_default_history_periods ) TO lt_hist.
    ENDLOOP.

    finalize( EXPORTING io_request  = io_request
                        io_response = io_response
              CHANGING  ct_data     = lt_hist ).
  ENDMETHOD.

  "==================================================================
  METHOD pernr_range_from_request.
    LOOP AT io_request->get_filter( )->get_as_ranges( ) INTO DATA(ls_pair).
      CHECK to_upper( ls_pair-name ) = 'PERNR'.
      ASSIGN ls_pair-range->* TO FIELD-SYMBOL(<range>).
      IF <range> IS ASSIGNED.
        rt_range = CORRESPONDING #( <range> ).
      ENDIF.
    ENDLOOP.

    IF rt_range IS INITIAL.
      RAISE EXCEPTION TYPE zcx_hr_salmst
        EXPORTING textid = VALUE #( msgid = zcx_hr_salmst=>pernr_required-msgid
                                    msgno = zcx_hr_salmst=>pernr_required-msgno ).
    ENDIF.
  ENDMETHOD.

  "==================================================================
  METHOD sequence_from_request.
    LOOP AT io_request->get_filter( )->get_as_ranges( ) INTO DATA(ls_pair).
      CHECK to_upper( ls_pair-name ) = 'SEQUENCENO'.
      ASSIGN ls_pair-range->* TO FIELD-SYMBOL(<range>).
      CHECK <range> IS ASSIGNED AND lines( <range> ) > 0.
      ASSIGN COMPONENT 'LOW' OF STRUCTURE <range>[ 1 ] TO FIELD-SYMBOL(<low>).
      IF sy-subrc = 0.
        rv_seqnr = <low>.
      ENDIF.
    ENDLOOP.
  ENDMETHOD.

  "==================================================================
  METHOD finalize.
    " --- sorting -------------------------------------------------
    DATA(lt_sort) = io_request->get_sort_elements( ).
    IF lt_sort IS NOT INITIAL.
      DATA lt_sortorder TYPE abap_sortorder_tab.
      LOOP AT lt_sort INTO DATA(ls_sort).
        APPEND VALUE #( name       = to_upper( ls_sort-element_name )
                        descending = ls_sort-descending ) TO lt_sortorder.
      ENDLOOP.
      SORT ct_data BY (lt_sortorder).
    ENDIF.

    " --- total count --------------------------------------------
    IF io_request->is_total_numb_of_rec_requested( ) = abap_true.
      io_response->set_total_number_of_records( lines( ct_data ) ).
    ENDIF.

    " --- paging -------------------------------------------------
    DATA(lo_paging)   = io_request->get_paging( ).
    DATA(lv_offset)   = lo_paging->get_offset( ).
    DATA(lv_pagesize) = lo_paging->get_page_size( ).

    IF lv_offset > 0.
      IF lv_offset >= lines( ct_data ).
        CLEAR ct_data.
      ELSE.
        DELETE ct_data FROM 1 TO lv_offset.
      ENDIF.
    ENDIF.

    IF lv_pagesize > 0
       AND lv_pagesize <> if_rap_query_paging=>page_size_unlimited
       AND lines( ct_data ) > lv_pagesize.
      DELETE ct_data FROM lv_pagesize + 1.
    ENDIF.

    io_response->set_data( ct_data ).
  ENDMETHOD.

ENDCLASS.
