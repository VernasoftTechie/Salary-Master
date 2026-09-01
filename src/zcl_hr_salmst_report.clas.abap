"! <p class="shorttext">Salary Master - executable report engine</p>
"! Reuses ZIF_HR_SALMST_DATA_SOURCE ( the same live HCM reader used by the
"! RAP query ). Renders the employee salary summary as:
"! <ul><li>ALV ( SAP GUI / spool in background )</li>
"! <li>a real .xlsx workbook ( CL_SALV_TABLE-&gt;TO_XML )</li></ul>
"! and can be scheduled as a background job ( see program ZHR_SALMST_REPORT ).
CLASS zcl_hr_salmst_report DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.

    TYPES ty_output_t TYPE zif_hr_salmst_types=>ty_employee_t.

    METHODS constructor
      IMPORTING io_data_source TYPE REF TO zif_hr_salmst_data_source OPTIONAL.

    "! Collect the employee salary summary for the given selection.
    METHODS run
      IMPORTING is_selection    TYPE zif_hr_salmst_types=>ty_selection
      RETURNING VALUE(rt_output) TYPE ty_output_t
      RAISING   zcx_hr_salmst.

    "! Present as ALV ( full screen in GUI, list in background -> spool ).
    METHODS display_alv
      IMPORTING it_output TYPE ty_output_t.

    "! Build an .xlsx workbook as an xstring.
    METHODS build_xlsx
      IMPORTING it_output       TYPE ty_output_t
      RETURNING VALUE(rv_xlsx)  TYPE xstring
      RAISING   zcx_hr_salmst.

    "! Save the workbook to the presentation server ( GUI only ).
    METHODS save_to_frontend
      IMPORTING iv_xlsx TYPE xstring
                iv_path TYPE string
      RAISING   zcx_hr_salmst.

    "! Save the workbook to the application server ( background jobs ).
    METHODS save_to_appserver
      IMPORTING iv_xlsx TYPE xstring
                iv_path TYPE string
      RAISING   zcx_hr_salmst.

  PRIVATE SECTION.
    DATA mo_ds TYPE REF TO zif_hr_salmst_data_source.

    METHODS build_salv
      IMPORTING it_output      TYPE ty_output_t
      EXPORTING eo_salv        TYPE REF TO cl_salv_table
      CHANGING  ct_output      TYPE ty_output_t.
ENDCLASS.



CLASS zcl_hr_salmst_report IMPLEMENTATION.

  METHOD constructor.
    mo_ds = COND #( WHEN io_data_source IS BOUND
                    THEN io_data_source
                    ELSE zcl_hr_salmst_data_source=>get_instance( ) ).
  ENDMETHOD.

  METHOD run.
    DATA(ls_sel) = is_selection.
    IF ls_sel-key_date IS INITIAL.
      ls_sel-key_date = sy-datum.
    ENDIF.

    rt_output = mo_ds->get_employees( ls_sel ).
    zcl_hr_salmst_auth=>get_instance( )->filter_authorized( CHANGING ct_employee = rt_output ).

    IF ls_sel-wage_type IS NOT INITIAL.
      " a wage-type filter only makes sense with the detailed breakdown;
      " for the summary report it is informational and left to the caller.
    ENDIF.

    IF rt_output IS INITIAL.
      RAISE EXCEPTION TYPE zcx_hr_salmst
        EXPORTING textid = VALUE #( msgid = zcx_hr_salmst=>no_employee-msgid
                                    msgno = zcx_hr_salmst=>no_employee-msgno ).
    ENDIF.

    SORT rt_output BY company_code pernr.
  ENDMETHOD.

  METHOD build_salv.
    ct_output = it_output.
    TRY.
        cl_salv_table=>factory( IMPORTING r_salv_table = eo_salv
                                CHANGING  t_table      = ct_output ).

        eo_salv->get_functions( )->set_all( abap_true ).
        eo_salv->get_columns( )->set_optimize( abap_true ).
        eo_salv->get_display_settings( )->set_list_header( 'HR Employee Salary Master' ).

        DATA(lo_cols) = eo_salv->get_columns( ).
        lo_cols->set_column_position( columnname = 'PERNR'        position = 1 ).
        lo_cols->set_column_position( columnname = 'EMPLOYEE_NAME' position = 2 ).

        DATA(lo_agg) = eo_salv->get_aggregations( ).
        TRY.
            lo_agg->add_aggregation( columnname = 'NET_SALARY' ).
            lo_agg->add_aggregation( columnname = 'ANNUAL_CTC' ).
          CATCH cx_salv_data_error cx_salv_not_found cx_salv_existing.
        ENDTRY.
      CATCH cx_salv_msg INTO DATA(lx).
        MESSAGE lx TYPE 'S' DISPLAY LIKE 'E'.
    ENDTRY.
  ENDMETHOD.

  METHOD display_alv.
    DATA lt_out TYPE ty_output_t.
    DATA lo_salv TYPE REF TO cl_salv_table.

    build_salv( EXPORTING it_output = it_output
                IMPORTING eo_salv   = lo_salv
                CHANGING  ct_output = lt_out ).
    IF lo_salv IS BOUND.
      lo_salv->display( ).
    ENDIF.
  ENDMETHOD.

  METHOD build_xlsx.
    DATA lt_out TYPE ty_output_t.
    DATA lo_salv TYPE REF TO cl_salv_table.

    build_salv( EXPORTING it_output = it_output
                IMPORTING eo_salv   = lo_salv
                CHANGING  ct_output = lt_out ).
    IF lo_salv IS NOT BOUND.
      zcx_hr_salmst=>raise_text( 'ALV model for Excel export could not be built' ).
    ENDIF.

    TRY.
        rv_xlsx = lo_salv->to_xml( xml_type = if_salv_bs_xml=>c_type_xlsx ).
      CATCH cx_root INTO DATA(lx).
        RAISE EXCEPTION TYPE zcx_hr_salmst
          EXPORTING textid = VALUE #( msgid = 'ZMSG_HR_SALMST' msgno = '010' attr1 = 'MV1' )
                    mv1    = lx->get_text( ).
    ENDTRY.

    IF rv_xlsx IS INITIAL.
      RAISE EXCEPTION TYPE zcx_hr_salmst
        EXPORTING textid = VALUE #( msgid = 'ZMSG_HR_SALMST' msgno = '010' attr1 = 'MV1' )
                  mv1    = 'empty workbook'.
    ENDIF.
  ENDMETHOD.

  METHOD save_to_frontend.
    DATA(lv_len) = xstrlen( iv_xlsx ).
    DATA(lt_bin) = cl_bcs_convert=>xstring_to_solix( iv_xstring = iv_xlsx ).

    cl_gui_frontend_services=>gui_download(
      EXPORTING
        bin_filesize            = lv_len
        filename                = |{ iv_path }|
        filetype                = 'BIN'
      CHANGING
        data_tab                = lt_bin
      EXCEPTIONS
        file_write_error        = 1
        no_batch                = 2
        gui_refuse_filetransfer = 3
        OTHERS                  = 4 ).
    IF sy-subrc <> 0.
      RAISE EXCEPTION TYPE zcx_hr_salmst
        EXPORTING textid = VALUE #( msgid = 'ZMSG_HR_SALMST' msgno = '011' attr1 = 'MV1' )
                  mv1    = iv_path.
    ENDIF.
  ENDMETHOD.

  METHOD save_to_appserver.
    OPEN DATASET iv_path FOR OUTPUT IN BINARY MODE.
    IF sy-subrc <> 0.
      RAISE EXCEPTION TYPE zcx_hr_salmst
        EXPORTING textid = VALUE #( msgid = 'ZMSG_HR_SALMST' msgno = '011' attr1 = 'MV1' )
                  mv1    = iv_path.
    ENDIF.
    TRANSFER iv_xlsx TO iv_path.
    CLOSE DATASET iv_path.
  ENDMETHOD.

ENDCLASS.
