"! <p class="shorttext">Salary Master - company-code authorization</p>
"! Central enforcement point for authorization object ZHR_SALMST
"! ( fields ACTVT + BUKRS - see docs/06_security.md ).
"! Used by the RAP query provider ( defence in depth alongside the DCL )
"! and by the executable report.
CLASS zcl_hr_salmst_auth DEFINITION
  PUBLIC
  FINAL
  CREATE PRIVATE.

  PUBLIC SECTION.

    CONSTANTS c_auth_object TYPE xuobject VALUE 'ZHR_SALMST'.
    CONSTANTS:
      BEGIN OF activity,
        display TYPE activ_auth VALUE '03',
        export  TYPE activ_auth VALUE '16',
      END OF activity.

    CLASS-METHODS get_instance
      RETURNING VALUE(ro_instance) TYPE REF TO zcl_hr_salmst_auth.

    "! Hard check - raises if the user may not display the company code.
    METHODS check_company_code
      IMPORTING
        !iv_bukrs TYPE bukrs
        !iv_actvt TYPE activ_auth DEFAULT activity-display
      RAISING
        zcx_hr_salmst.

    "! Soft check - buffered, no exception.
    METHODS is_company_code_allowed
      IMPORTING
        !iv_bukrs         TYPE bukrs
        !iv_actvt         TYPE activ_auth DEFAULT activity-display
      RETURNING
        VALUE(rv_allowed) TYPE abap_bool.

    "! Drop unauthorised rows from an employee result set.
    METHODS filter_authorized
      CHANGING
        !ct_employee TYPE zif_hr_salmst_types=>ty_employee_t.

    "! Range of company codes the user may display - for SELECT push-down.
    METHODS authorized_company_codes
      RETURNING VALUE(rt_range) TYPE zif_hr_salmst_types=>ty_r_bukrs.

  PRIVATE SECTION.
    TYPES:
      BEGIN OF ty_buffer,
        bukrs   TYPE bukrs,
        actvt   TYPE activ_auth,
        allowed TYPE abap_bool,
      END OF ty_buffer.
    CLASS-DATA go_instance TYPE REF TO zcl_hr_salmst_auth.
    DATA mt_buffer TYPE HASHED TABLE OF ty_buffer WITH UNIQUE KEY bukrs actvt.
ENDCLASS.



CLASS zcl_hr_salmst_auth IMPLEMENTATION.

  METHOD get_instance.
    IF go_instance IS NOT BOUND.
      go_instance = NEW #( ).
    ENDIF.
    ro_instance = go_instance.
  ENDMETHOD.

  METHOD is_company_code_allowed.
    ASSIGN mt_buffer[ bukrs = iv_bukrs actvt = iv_actvt ] TO FIELD-SYMBOL(<buf>).
    IF sy-subrc = 0.
      rv_allowed = <buf>-allowed.
      RETURN.
    ENDIF.

    AUTHORITY-CHECK OBJECT c_auth_object
      ID 'BUKRS' FIELD iv_bukrs
      ID 'ACTVT' FIELD iv_actvt.
    rv_allowed = xsdbool( sy-subrc = 0 ).

    INSERT VALUE #( bukrs = iv_bukrs actvt = iv_actvt allowed = rv_allowed ) INTO TABLE mt_buffer.
  ENDMETHOD.

  METHOD check_company_code.
    IF is_company_code_allowed( iv_bukrs = iv_bukrs iv_actvt = iv_actvt ) = abap_false.
      RAISE EXCEPTION TYPE zcx_hr_salmst
        EXPORTING
          textid = VALUE #( msgid = zcx_hr_salmst=>no_authorization-msgid
                            msgno = zcx_hr_salmst=>no_authorization-msgno
                            attr1 = zcx_hr_salmst=>no_authorization-attr1 )
          mv1    = iv_bukrs.
    ENDIF.
  ENDMETHOD.

  METHOD filter_authorized.
    DATA(lt_allowed) = authorized_company_codes( ).
    DELETE ct_employee WHERE company_code NOT IN lt_allowed.
  ENDMETHOD.

  METHOD authorized_company_codes.
    SELECT bukrs FROM t001 INTO TABLE @DATA(lt_bukrs) ORDER BY bukrs.
    LOOP AT lt_bukrs INTO DATA(ls_bukrs).
      IF is_company_code_allowed( ls_bukrs-bukrs ) = abap_true.
        rt_range = VALUE #( BASE rt_range ( sign = 'I' option = 'EQ' low = ls_bukrs-bukrs ) ).
      ENDIF.
    ENDLOOP.
  ENDMETHOD.

ENDCLASS.
