"! <p class="shorttext">Salary Master - Application Log (BAL) wrapper</p>
"! Thin, fail-safe wrapper around the Business Application Log.
"! If the log object ZHR_SALMST does not exist (SLG0 not yet maintained)
"! every call degrades to a no-op instead of dumping - the report and the
"! query provider keep working.
CLASS zcl_hr_salmst_log DEFINITION
  PUBLIC
  FINAL
  CREATE PRIVATE.

  PUBLIC SECTION.

    CONSTANTS c_object TYPE balobj_d VALUE 'ZHR_SALMST'.

    "! @parameter iv_subobject | e.g. 'REPORT' or 'QUERY' ( optional )
    CLASS-METHODS create
      IMPORTING
        !iv_subobject     TYPE balsubobj OPTIONAL
        !iv_extnumber     TYPE balnrext OPTIONAL
      RETURNING
        VALUE(ro_instance) TYPE REF TO zcl_hr_salmst_log.

    METHODS add
      IMPORTING
        !iv_type TYPE symsgty DEFAULT 'I'
        !iv_id   TYPE symsgid DEFAULT 'ZMSG_HR_SALMST'
        !iv_no   TYPE symsgno DEFAULT '001'
        !iv_v1   TYPE clike OPTIONAL
        !iv_v2   TYPE clike OPTIONAL
        !iv_v3   TYPE clike OPTIONAL
        !iv_v4   TYPE clike OPTIONAL.

    METHODS add_exception
      IMPORTING
        !io_exception TYPE REF TO cx_root
        !iv_type      TYPE symsgty DEFAULT 'E'.

    METHODS add_free_text
      IMPORTING
        !iv_text TYPE clike
        !iv_type TYPE symsgty DEFAULT 'I'.

    "! Persist the log. Safe to call in background.
    METHODS save.

    "! Display the log ( SAP GUI only - no-op in background / OData ).
    METHODS display.

    METHODS is_active
      RETURNING VALUE(rv_active) TYPE abap_bool.

  PRIVATE SECTION.
    DATA mv_active TYPE abap_bool.
    DATA mv_handle TYPE balloghndl.
ENDCLASS.



CLASS zcl_hr_salmst_log IMPLEMENTATION.

  METHOD create.
    ro_instance = NEW #( ).

    DATA(ls_header) = VALUE bal_s_log(
      object    = c_object
      subobject = iv_subobject
      extnumber = iv_extnumber
      aluser    = sy-uname
      alprog    = sy-cprog ).

    CALL FUNCTION 'BAL_LOG_CREATE'
      EXPORTING  i_s_log      = ls_header
      IMPORTING  e_log_handle = ro_instance->mv_handle
      EXCEPTIONS OTHERS       = 1.

    ro_instance->mv_active = xsdbool( sy-subrc = 0 AND ro_instance->mv_handle IS NOT INITIAL ).
  ENDMETHOD.

  METHOD is_active.
    rv_active = mv_active.
  ENDMETHOD.

  METHOD add.
    CHECK mv_active = abap_true.

    DATA(ls_msg) = VALUE bal_s_msg(
      msgty = iv_type
      msgid = iv_id
      msgno = iv_no
      msgv1 = iv_v1
      msgv2 = iv_v2
      msgv3 = iv_v3
      msgv4 = iv_v4 ).

    CALL FUNCTION 'BAL_LOG_MSG_ADD'
      EXPORTING  i_log_handle = mv_handle
                 i_s_msg      = ls_msg
      EXCEPTIONS OTHERS       = 1.
  ENDMETHOD.

  METHOD add_free_text.
    CHECK mv_active = abap_true.

    CALL FUNCTION 'BAL_LOG_MSG_ADD_FREE_TEXT'
      EXPORTING  i_log_handle = mv_handle
                 i_msgty      = iv_type
                 i_text       = CONV char200( iv_text )
      EXCEPTIONS OTHERS       = 1.
  ENDMETHOD.

  METHOD add_exception.
    CHECK mv_active = abap_true.

    CALL FUNCTION 'BAL_LOG_EXCEPTION_ADD'
      EXPORTING  i_log_handle = mv_handle
                 i_msgty      = iv_type
                 i_s_exc      = VALUE bal_s_exc( exception = io_exception )
      EXCEPTIONS OTHERS       = 1.
  ENDMETHOD.

  METHOD save.
    CHECK mv_active = abap_true.

    CALL FUNCTION 'BAL_DB_SAVE'
      EXPORTING  i_save_all       = abap_true
      EXCEPTIONS log_not_found    = 1
                 save_not_allowed = 2
                 numbering_error  = 3
                 OTHERS           = 4.
    IF sy-subrc = 0.
      COMMIT WORK.
    ENDIF.
  ENDMETHOD.

  METHOD display.
    CHECK mv_active = abap_true.
    IF sy-batch = abap_true.
      RETURN.
    ENDIF.

    CALL FUNCTION 'BAL_DSP_LOG_DISPLAY'
      EXCEPTIONS OTHERS = 1.
  ENDMETHOD.

ENDCLASS.
