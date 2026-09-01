*&---------------------------------------------------------------------*
*& Report  ZHR_SALMST_REPORT
*&---------------------------------------------------------------------*
*& HR Employee Salary Master - executable report
*&
*& Selection-screen driven employee salary summary. Renders an ALV in
*& dialog, writes the ALV list to the spool in background, and can
*& export a real .xlsx workbook to the presentation or application
*& server. Schedulable as a background job (SM36 / SJOBREPO).
*&
*& All data access is delegated to ZCL_HR_SALMST_REPORT ->
*& ZIF_HR_SALMST_DATA_SOURCE (the same live HCM reader used by the RAP
*& OData service ZUI_HR_SALMST_O4).
*&---------------------------------------------------------------------*
REPORT zhr_salmst_report.

TABLES: pa0001.

SELECTION-SCREEN BEGIN OF BLOCK b_sel WITH FRAME TITLE TEXT-b01.
  SELECT-OPTIONS: s_pernr FOR pa0001-pernr,
                  s_bukrs FOR pa0001-bukrs,
                  s_abkrs FOR pa0001-abkrs.
  PARAMETERS: p_keydt TYPE dats DEFAULT sy-datum,
              p_perd  TYPE i    DEFAULT 24.
SELECTION-SCREEN END OF BLOCK b_sel.

SELECTION-SCREEN BEGIN OF BLOCK b_out WITH FRAME TITLE TEXT-b02.
  PARAMETERS: p_alv  RADIOBUTTON GROUP g1 DEFAULT 'X',
              p_xls  RADIOBUTTON GROUP g1.
  PARAMETERS: p_front TYPE string LOWER CASE,
              p_apps  TYPE string LOWER CASE.
SELECTION-SCREEN END OF BLOCK b_out.


START-OF-SELECTION.

  DATA ls_selection TYPE zif_hr_salmst_types=>ty_selection.
  ls_selection-pernr           = s_pernr[].
  ls_selection-company_code    = s_bukrs[].
  ls_selection-payroll_area    = s_abkrs[].
  ls_selection-key_date        = p_keydt.
  ls_selection-history_periods = p_perd.

  DATA(lo_report) = NEW zcl_hr_salmst_report( ).
  DATA(lo_log)    = zcl_hr_salmst_log=>create( iv_subobject = 'REPORT' ).

  TRY.
      DATA(lt_output) = lo_report->run( ls_selection ).
      lo_log->add( iv_type = 'S' iv_id = 'ZMSG_HR_SALMST' iv_no = '001'
                   iv_v1 = |{ lines( lt_output ) }| iv_v2 = 'employees selected' ).

      IF p_xls = abap_true.
        DATA(lv_xlsx) = lo_report->build_xlsx( lt_output ).

        IF p_apps IS NOT INITIAL OR ( sy-batch = abap_true AND p_front IS INITIAL ).
          DATA(lv_path) = COND string( WHEN p_apps IS NOT INITIAL THEN p_apps
                                       ELSE |/tmp/zhr_salmst_{ sy-datum }_{ sy-uzeit }.xlsx| ).
          lo_report->save_to_appserver( iv_xlsx = lv_xlsx iv_path = lv_path ).
          WRITE: / 'Workbook written to application server:', lv_path.
        ELSE.
          lo_report->save_to_frontend(
            iv_xlsx = lv_xlsx
            iv_path = COND #( WHEN p_front IS NOT INITIAL THEN p_front
                              ELSE |C:\temp\zhr_salmst_{ sy-datum }.xlsx| ) ).
          MESSAGE 'Workbook downloaded' TYPE 'S'.
        ENDIF.

      ELSE.
        lo_report->display_alv( lt_output ).
      ENDIF.

    CATCH zcx_hr_salmst INTO DATA(lx).
      lo_log->add_exception( lx ).
      IF sy-batch = abap_true.
        MESSAGE lx TYPE 'E'.
      ELSE.
        MESSAGE lx TYPE 'S' DISPLAY LIKE 'E'.
      ENDIF.
  ENDTRY.

  lo_log->save( ).
