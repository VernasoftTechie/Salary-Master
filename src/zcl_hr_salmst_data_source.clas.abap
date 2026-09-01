"! <p class="shorttext">Salary Master - live HCM data source</p>
"! The only place in the solution that reads HR infotypes and payroll
"! cluster results. Strictly read-only.
"!
"! <h2>Adaptation points</h2>
"! <ul>
"! <li>Payroll result is read with READ_ONLY_INTERNATIONAL = 'X', so the
"!     international part ( RT / CRT / VERSC / WPBP ) is filled for every
"!     country grouping. Country-specific ( NAT ) wage types are out of
"!     scope for phase 1.</li>
"! <li>Wage-type categorisation ( earning / deduction / employer
"!     contribution ) uses the sign of the payroll amount plus the
"!     technical-wage-type convention ( leading '/' ). Employer
"!     contributions require customer configuration - see
"!     is_employer_contribution( ).</li>
"! </ul>
CLASS zcl_hr_salmst_data_source DEFINITION
  PUBLIC
  FINAL
  CREATE PRIVATE.

  PUBLIC SECTION.

    INTERFACES zif_hr_salmst_data_source.

    CLASS-METHODS get_instance
      RETURNING VALUE(ro_instance) TYPE REF TO zif_hr_salmst_data_source.

  PRIVATE SECTION.

    CONSTANTS c_max_employees TYPE i VALUE 10000.

    TYPES:
      BEGIN OF ty_relid_buf,
        molga TYPE molga,
        relid TYPE relid_pcl,
      END OF ty_relid_buf,
      BEGIN OF ty_molga_buf,
        pernr TYPE pernr_d,
        molga TYPE molga,
      END OF ty_molga_buf,
      BEGIN OF ty_wt_text,
        lgart TYPE lgart,
        lgtxt TYPE lgtxt,
      END OF ty_wt_text,
      BEGIN OF ty_basic_pay,
        pernr           TYPE pernr_d,
        begda           TYPE begda,
        endda           TYPE endda,
        pay_scale_type  TYPE trfar,
        pay_scale_area  TYPE trfgb,
        pay_scale_group TYPE trfgr,
        pay_scale_level TYPE trfst,
        amount          TYPE maxbt,
        annual_salary   TYPE ansal,
        currency        TYPE waers,
        wage_detail     TYPE string,
        changed_on      TYPE dats,
        changed_by      TYPE uname,
      END OF ty_basic_pay,
      ty_basic_pay_t TYPE SORTED TABLE OF ty_basic_pay WITH NON-UNIQUE KEY pernr begda.

    CLASS-DATA go_instance TYPE REF TO zcl_hr_salmst_data_source.

    DATA mo_ctc         TYPE REF TO zcl_hr_salmst_ctc.
    DATA mt_relid_buf   TYPE HASHED TABLE OF ty_relid_buf WITH UNIQUE KEY molga.
    DATA mt_molga_buf   TYPE HASHED TABLE OF ty_molga_buf WITH UNIQUE KEY pernr.
    DATA mt_wt_text     TYPE HASHED TABLE OF ty_wt_text WITH UNIQUE KEY lgart.
    DATA mt_abkrs_text  TYPE HASHED TABLE OF t549t WITH UNIQUE KEY sprsl abkrs.
    DATA mv_abkrs_read  TYPE abap_bool.

    METHODS read_org_snapshot
      IMPORTING is_selection  TYPE zif_hr_salmst_types=>ty_selection
                it_auth_bukrs TYPE zif_hr_salmst_types=>ty_r_bukrs
      RETURNING VALUE(rt_emp) TYPE zif_hr_salmst_types=>ty_employee_t.

    METHODS read_basic_pay
      IMPORTING it_pernr        TYPE zif_hr_salmst_types=>ty_r_pernr
                iv_key_date     TYPE dats OPTIONAL
      RETURNING VALUE(rt_basic) TYPE ty_basic_pay_t.

    METHODS enrich_texts
      CHANGING ct_emp TYPE zif_hr_salmst_types=>ty_employee_t.

    METHODS enrich_payroll
      IMPORTING is_selection TYPE zif_hr_salmst_types=>ty_selection
      CHANGING  ct_emp       TYPE zif_hr_salmst_types=>ty_employee_t.

    METHODS read_rgdir
      IMPORTING iv_pernr        TYPE pernr_d
      RETURNING VALUE(rt_rgdir) TYPE STANDARD TABLE OF pc261.

    METHODS molga_for_pernr
      IMPORTING iv_pernr        TYPE pernr_d
      RETURNING VALUE(rv_molga) TYPE molga.

    METHODS relid_for_molga
      IMPORTING iv_molga        TYPE molga
      RETURNING VALUE(rv_relid) TYPE relid_pcl.

    METHODS read_result
      IMPORTING iv_pernr        TYPE pernr_d
                iv_seqnr        TYPE cdseq
                iv_relid        TYPE relid_pcl
      EXPORTING es_result       TYPE pay99_result
      RETURNING VALUE(rv_ok)    TYPE abap_bool.

    METHODS build_wage_list
      IMPORTING is_inter        TYPE any
                iv_pernr        TYPE pernr_d
                iv_period       TYPE fpper
                iv_seqnr        TYPE cdseq
      RETURNING VALUE(rt_wage)  TYPE zif_hr_salmst_types=>ty_wage_t.

    METHODS wage_text
      IMPORTING iv_lgart       TYPE lgart
      RETURNING VALUE(rv_text) TYPE lgtxt.

    METHODS categorize_wage
      IMPORTING iv_lgart          TYPE lgart
                iv_amount         TYPE maxbt
      RETURNING VALUE(rv_category) TYPE zhr_salmst_category.

    METHODS is_employer_contribution
      IMPORTING iv_lgart      TYPE lgart
      RETURNING VALUE(rv_flag) TYPE abap_bool.

    METHODS status_text
      IMPORTING iv_stat2       TYPE stat2
      RETURNING VALUE(rv_text) TYPE text40.

    METHODS category_text
      IMPORTING iv_category    TYPE zhr_salmst_category
      RETURNING VALUE(rv_text) TYPE text20.

    METHODS rt_value
      IMPORTING it_rt          TYPE ANY TABLE
                iv_lgart       TYPE lgart
      RETURNING VALUE(rv_amount) TYPE maxbt.
ENDCLASS.



CLASS zcl_hr_salmst_data_source IMPLEMENTATION.

  METHOD get_instance.
    IF go_instance IS NOT BOUND.
      go_instance = NEW #( ).
      go_instance->mo_ctc = zcl_hr_salmst_ctc=>get_instance( ).
    ENDIF.
    ro_instance = go_instance.
  ENDMETHOD.

  "==================================================================
  METHOD zif_hr_salmst_data_source~get_employees.
    DATA(ls_sel) = is_selection.
    IF ls_sel-key_date IS INITIAL.
      ls_sel-key_date = sy-datum.
    ENDIF.

    DATA(lt_auth_bukrs) = zcl_hr_salmst_auth=>get_instance( )->authorized_company_codes( ).

    rt_employee = read_org_snapshot( is_selection  = ls_sel
                                     it_auth_bukrs = lt_auth_bukrs ).
    IF rt_employee IS INITIAL.
      RETURN.
    ENDIF.

    enrich_texts( CHANGING ct_emp = rt_employee ).
    enrich_payroll( EXPORTING is_selection = ls_sel
                    CHANGING  ct_emp       = rt_employee ).

    SORT rt_employee BY pernr.
  ENDMETHOD.

  "==================================================================
  METHOD zif_hr_salmst_data_source~get_wage_breakdown.
    DATA(lt_rgdir) = read_rgdir( iv_pernr ).
    DELETE lt_rgdir WHERE srtza <> 'A'.
    IF lt_rgdir IS INITIAL.
      RETURN.
    ENDIF.
    SORT lt_rgdir BY fpper DESCENDING seqnr DESCENDING.

    DATA(lv_seqnr) = iv_sequence_no.
    IF lv_seqnr IS INITIAL.
      lv_seqnr = lt_rgdir[ 1 ]-seqnr.
    ENDIF.
    ASSIGN lt_rgdir[ seqnr = lv_seqnr ] TO FIELD-SYMBOL(<dir>).
    IF sy-subrc <> 0.
      ASSIGN lt_rgdir[ 1 ] TO <dir>.
    ENDIF.

    DATA ls_result TYPE pay99_result.
    IF read_result( EXPORTING iv_pernr  = iv_pernr
                              iv_seqnr  = <dir>-seqnr
                              iv_relid  = relid_for_molga( molga_for_pernr( iv_pernr ) )
                    IMPORTING es_result = ls_result ) = abap_false.
      RAISE EXCEPTION TYPE zcx_hr_salmst
        EXPORTING textid = VALUE #( msgid = zcx_hr_salmst=>cluster_read_failed-msgid
                                    msgno = zcx_hr_salmst=>cluster_read_failed-msgno
                                    attr1 = zcx_hr_salmst=>cluster_read_failed-attr1
                                    attr2 = zcx_hr_salmst=>cluster_read_failed-attr2 )
                  mv1    = |{ iv_pernr ALPHA = OUT }|
                  mv2    = |{ <dir>-seqnr }|.
    ENDIF.

    rt_wage = build_wage_list( is_inter  = ls_result-inter
                               iv_pernr  = iv_pernr
                               iv_period = <dir>-fpper
                               iv_seqnr  = <dir>-seqnr ).
  ENDMETHOD.

  "==================================================================
  METHOD zif_hr_salmst_data_source~get_basic_pay_timeline.
    DATA(lt_basic) = read_basic_pay( it_pernr = VALUE #( ( sign = 'I' option = 'EQ' low = iv_pernr ) ) ).

    LOOP AT lt_basic ASSIGNING FIELD-SYMBOL(<b>).
      INSERT VALUE #( pernr           = <b>-pernr
                      valid_from      = <b>-begda
                      valid_to        = <b>-endda
                      pay_scale_type  = <b>-pay_scale_type
                      pay_scale_area  = <b>-pay_scale_area
                      pay_scale_group = <b>-pay_scale_group
                      pay_scale_level = <b>-pay_scale_level
                      basic_amount    = <b>-amount
                      annual_salary   = <b>-annual_salary
                      currency        = <b>-currency
                      wage_detail     = <b>-wage_detail
                      changed_on      = <b>-changed_on
                      changed_by      = <b>-changed_by ) INTO TABLE rt_timeline.
    ENDLOOP.

    SORT rt_timeline BY valid_from DESCENDING.
  ENDMETHOD.

  "==================================================================
  METHOD zif_hr_salmst_data_source~get_payroll_history.
    DATA(lv_periods) = COND i( WHEN iv_periods > 0 THEN iv_periods
                               ELSE zif_hr_salmst_types=>c_default_history_periods ).

    DATA(lt_rgdir) = read_rgdir( iv_pernr ).
    DELETE lt_rgdir WHERE srtza <> 'A'.
    SORT lt_rgdir BY fpper DESCENDING seqnr DESCENDING.
    IF lines( lt_rgdir ) > lv_periods.
      DELETE lt_rgdir FROM lv_periods + 1.
    ENDIF.

    DATA(lv_relid) = relid_for_molga( molga_for_pernr( iv_pernr ) ).

    LOOP AT lt_rgdir ASSIGNING FIELD-SYMBOL(<dir>).
      DATA ls_result TYPE pay99_result.
      CLEAR ls_result.
      IF read_result( EXPORTING iv_pernr  = iv_pernr
                                iv_seqnr  = <dir>-seqnr
                                iv_relid  = lv_relid
                      IMPORTING es_result = ls_result ) = abap_false.
        CONTINUE.
      ENDIF.

      DATA(lt_wage) = build_wage_list( is_inter  = ls_result-inter
                                       iv_pernr  = iv_pernr
                                       iv_period = <dir>-fpper
                                       iv_seqnr  = <dir>-seqnr ).
      DATA(ls_sum) = mo_ctc->summarize(
        it_wage           = lt_wage
        iv_gross_override = rt_value( it_rt = ls_result-inter-rt iv_lgart = zif_hr_salmst_types=>tech_wagetype-gross )
        iv_net_override   = rt_value( it_rt = ls_result-inter-rt iv_lgart = zif_hr_salmst_types=>tech_wagetype-net_amount ) ).

      INSERT VALUE #(
        pernr                       = iv_pernr
        sequence_no                 = <dir>-seqnr
        payroll_period              = <dir>-fpper
        for_period                  = <dir>-fpper
        pay_date                    = <dir>-paydt
        run_type                    = <dir>-payty
        gross_salary                = ls_sum-gross_salary
        net_salary                  = ls_sum-net_salary
        total_deductions            = ls_sum-total_deductions
        total_employer_contribution = ls_sum-total_employer_contribution
        currency                    = ls_sum-currency ) INTO TABLE rt_hist.
    ENDLOOP.

    SORT rt_hist BY payroll_period DESCENDING sequence_no DESCENDING.
  ENDMETHOD.

  "==================================================================
  METHOD read_org_snapshot.
    DATA(lv_key) = is_selection-key_date.

    SELECT FROM pa0001
      FIELDS pernr, bukrs, werks, persg, persk, kostl, orgeh, abkrs, ename
      WHERE begda <= @lv_key
        AND endda >= @lv_key
        AND pernr IN @is_selection-pernr
        AND bukrs IN @is_selection-company_code
        AND bukrs IN @it_auth_bukrs
        AND abkrs IN @is_selection-payroll_area
        AND kostl IN @is_selection-cost_center
        AND orgeh IN @is_selection-org_unit
      ORDER BY pernr
      INTO TABLE @DATA(lt_p0001)
      UP TO @c_max_employees ROWS.

    IF lt_p0001 IS INITIAL.
      RETURN.
    ENDIF.

    SELECT pernr, stat2 FROM pa0000
      FOR ALL ENTRIES IN @lt_p0001
      WHERE pernr = @lt_p0001-pernr
        AND begda <= @lv_key
        AND endda >= @lv_key
      INTO TABLE @DATA(lt_p0000).

    DATA(lt_pernr_range) = VALUE zif_hr_salmst_types=>ty_r_pernr(
      FOR ls IN lt_p0001 ( sign = 'I' option = 'EQ' low = ls-pernr ) ).
    DATA(lt_basic) = read_basic_pay( it_pernr = lt_pernr_range iv_key_date = lv_key ).

    LOOP AT lt_p0001 ASSIGNING FIELD-SYMBOL(<p1>).
      DATA(ls_emp) = VALUE zif_hr_salmst_types=>ty_employee(
        pernr         = <p1>-pernr
        employee_name = <p1>-ename
        company_code  = <p1>-bukrs
        payroll_area  = <p1>-abkrs
        cost_center   = <p1>-kostl
        org_unit      = <p1>-orgeh
        key_date      = lv_key ).

      ASSIGN lt_p0000[ pernr = <p1>-pernr ] TO FIELD-SYMBOL(<p0>).
      IF sy-subrc = 0.
        ls_emp-employment_status = <p0>-stat2.
      ENDIF.

      ASSIGN lt_basic[ pernr = <p1>-pernr ] TO FIELD-SYMBOL(<b>).
      IF sy-subrc = 0.
        ls_emp-basic_pay     = <b>-amount.
        ls_emp-currency      = <b>-currency.
        ls_emp-gross_salary  = <b>-amount.
        ls_emp-net_salary    = <b>-amount.
      ENDIF.

      APPEND ls_emp TO rt_emp.
    ENDLOOP.
  ENDMETHOD.

  "==================================================================
  METHOD read_basic_pay.
    IF it_pernr IS INITIAL.
      RETURN.
    ENDIF.

    DATA(lt_range) = it_pernr.

    SELECT * FROM pa0008
      WHERE pernr IN @lt_range
        AND ( @iv_key_date = '00000000'
           OR ( begda <= @iv_key_date AND endda >= @iv_key_date ) )
      INTO TABLE @DATA(lt_p0008).

    LOOP AT lt_p0008 ASSIGNING FIELD-SYMBOL(<p8>).
      DATA(ls_basic) = VALUE ty_basic_pay(
        pernr           = <p8>-pernr
        begda           = <p8>-begda
        endda           = <p8>-endda
        pay_scale_type  = <p8>-trfar
        pay_scale_area  = <p8>-trfgb
        pay_scale_group = <p8>-trfgr
        pay_scale_level = <p8>-trfst
        annual_salary   = <p8>-ansal
        currency        = <p8>-waers
        changed_on      = <p8>-aedtm
        changed_by      = <p8>-uname ).

      DO 40 TIMES.
        DATA(lv_idx) = |{ sy-index WIDTH = 2 PAD = '0' ALIGN = RIGHT }|.
        ASSIGN COMPONENT |LGA{ lv_idx }| OF STRUCTURE <p8> TO FIELD-SYMBOL(<lga>).
        CHECK sy-subrc = 0 AND <lga> IS NOT INITIAL.
        ASSIGN COMPONENT |BET{ lv_idx }| OF STRUCTURE <p8> TO FIELD-SYMBOL(<bet>).
        CHECK sy-subrc = 0.
        ls_basic-amount = ls_basic-amount + <bet>.
        ls_basic-wage_detail = COND string(
          WHEN ls_basic-wage_detail IS INITIAL
          THEN |{ <lga> }: { <bet> }|
          ELSE |{ ls_basic-wage_detail }, { <lga> }: { <bet> }| ).
      ENDDO.

      INSERT ls_basic INTO TABLE rt_basic.
    ENDLOOP.
  ENDMETHOD.

  "==================================================================
  METHOD enrich_texts.
    IF ct_emp IS INITIAL.
      RETURN.
    ENDIF.

    SELECT bukrs, butxt, waers FROM t001
      FOR ALL ENTRIES IN @ct_emp
      WHERE bukrs = @ct_emp-company_code
      INTO TABLE @DATA(lt_t001).

    IF mv_abkrs_read = abap_false.
      SELECT * FROM t549t WHERE sprsl = @sy-langu INTO TABLE @DATA(lt_t549t).
      LOOP AT lt_t549t INTO DATA(ls_t549t).
        INSERT ls_t549t INTO TABLE mt_abkrs_text.
      ENDLOOP.
      mv_abkrs_read = abap_true.
    ENDIF.

    SELECT objid, stext FROM hrp1000
      FOR ALL ENTRIES IN @ct_emp
      WHERE plvar = '01'
        AND otype = 'O'
        AND objid = @ct_emp-org_unit
        AND langu = @sy-langu
        AND istat = '1'
      INTO TABLE @DATA(lt_org).

    LOOP AT ct_emp ASSIGNING FIELD-SYMBOL(<emp>).
      ASSIGN lt_t001[ bukrs = <emp>-company_code ] TO FIELD-SYMBOL(<cc>).
      IF sy-subrc = 0.
        <emp>-company_code_name = <cc>-butxt.
        IF <emp>-currency IS INITIAL.
          <emp>-currency = <cc>-waers.
        ENDIF.
      ENDIF.

      ASSIGN mt_abkrs_text[ sprsl = sy-langu abkrs = <emp>-payroll_area ] TO FIELD-SYMBOL(<pa>).
      IF sy-subrc = 0.
        <emp>-payroll_area_name = <pa>-atext.
      ENDIF.

      ASSIGN lt_org[ objid = CONV hrobjid( <emp>-org_unit ) ] TO FIELD-SYMBOL(<org>).
      IF sy-subrc = 0.
        <emp>-org_unit_name = <org>-stext.
      ENDIF.

      <emp>-employment_status_text = status_text( <emp>-employment_status ).
    ENDLOOP.
  ENDMETHOD.

  "==================================================================
  METHOD enrich_payroll.
    LOOP AT ct_emp ASSIGNING FIELD-SYMBOL(<emp>).
      DATA(lt_rgdir) = read_rgdir( <emp>-pernr ).
      DELETE lt_rgdir WHERE srtza <> 'A'.
      IF lt_rgdir IS INITIAL.
        <emp>-has_payroll_result = abap_false.
        CONTINUE.
      ENDIF.
      SORT lt_rgdir BY fpper DESCENDING seqnr DESCENDING.
      DATA(ls_dir) = lt_rgdir[ 1 ].

      DATA ls_result TYPE pay99_result.
      CLEAR ls_result.
      IF read_result( EXPORTING iv_pernr  = <emp>-pernr
                                iv_seqnr  = ls_dir-seqnr
                                iv_relid  = relid_for_molga( molga_for_pernr( <emp>-pernr ) )
                      IMPORTING es_result = ls_result ) = abap_false.
        <emp>-has_payroll_result = abap_false.
        CONTINUE.
      ENDIF.

      DATA(lt_wage) = build_wage_list( is_inter  = ls_result-inter
                                       iv_pernr  = <emp>-pernr
                                       iv_period = ls_dir-fpper
                                       iv_seqnr  = ls_dir-seqnr ).

      DATA(ls_sum) = mo_ctc->summarize(
        it_wage           = lt_wage
        iv_gross_override = rt_value( it_rt = ls_result-inter-rt iv_lgart = zif_hr_salmst_types=>tech_wagetype-gross )
        iv_net_override   = rt_value( it_rt = ls_result-inter-rt iv_lgart = zif_hr_salmst_types=>tech_wagetype-net_amount ) ).

      <emp>-has_payroll_result          = abap_true.
      <emp>-gross_salary                = ls_sum-gross_salary.
      <emp>-net_salary                  = ls_sum-net_salary.
      <emp>-total_deductions            = ls_sum-total_deductions.
      <emp>-total_employer_contribution = ls_sum-total_employer_contribution.
      <emp>-total_allowances            = COND #( WHEN ls_sum-total_earnings > <emp>-basic_pay
                                                  THEN ls_sum-total_earnings - <emp>-basic_pay
                                                  ELSE 0 ).
      <emp>-annual_ctc                  = mo_ctc->calculate_ctc( ls_sum ).
      IF ls_sum-currency IS NOT INITIAL.
        <emp>-currency = ls_sum-currency.
      ENDIF.
      <emp>-payroll_period = ls_dir-fpper.
      <emp>-pay_date       = ls_dir-paydt.
    ENDLOOP.
  ENDMETHOD.

  "==================================================================
  METHOD read_rgdir.
    CALL FUNCTION 'CU_READ_RGDIR'
      EXPORTING
        persnr          = iv_pernr
      TABLES
        in_rgdir        = rt_rgdir
      EXCEPTIONS
        no_record_found = 1
        OTHERS          = 2.
    IF sy-subrc <> 0.
      CLEAR rt_rgdir.
    ENDIF.
  ENDMETHOD.

  "==================================================================
  METHOD molga_for_pernr.
    ASSIGN mt_molga_buf[ pernr = iv_pernr ] TO FIELD-SYMBOL(<buf>).
    IF sy-subrc = 0.
      rv_molga = <buf>-molga.
      RETURN.
    ENDIF.

    DATA lv_werks TYPE persa.
    SELECT werks FROM pa0001
      WHERE pernr = @iv_pernr
      ORDER BY endda DESCENDING
      INTO @lv_werks
      UP TO 1 ROWS.
    ENDSELECT.
    IF sy-subrc = 0 AND lv_werks IS NOT INITIAL.
      SELECT SINGLE molga FROM t500p WHERE persa = @lv_werks INTO @rv_molga.
    ENDIF.
    IF rv_molga IS INITIAL.
      rv_molga = '99'.
    ENDIF.
    INSERT VALUE #( pernr = iv_pernr molga = rv_molga ) INTO TABLE mt_molga_buf.
  ENDMETHOD.

  "==================================================================
  METHOD relid_for_molga.
    ASSIGN mt_relid_buf[ molga = iv_molga ] TO FIELD-SYMBOL(<buf>).
    IF sy-subrc = 0.
      rv_relid = <buf>-relid.
      RETURN.
    ENDIF.

    SELECT SINGLE relid FROM t500l WHERE molga = @iv_molga INTO @rv_relid.
    IF sy-subrc <> 0 OR rv_relid IS INITIAL.
      rv_relid = 'CD'.                       " international fallback
    ENDIF.
    INSERT VALUE #( molga = iv_molga relid = rv_relid ) INTO TABLE mt_relid_buf.
  ENDMETHOD.

  "==================================================================
  METHOD read_result.
    rv_ok = abap_false.
    CLEAR es_result.

    CALL FUNCTION 'PYXX_READ_PAYROLL_RESULT'
      EXPORTING
        clusterid                    = iv_relid
        employeenumber               = iv_pernr
        sequencenumber               = iv_seqnr
        read_only_international       = abap_true
        check_read_authority         = space
      CHANGING
        payroll_result               = es_result
      EXCEPTIONS
        illegal_isocode_or_clusterid = 1
        error_generating_import      = 2
        import_mismatch_error        = 3
        subpool_dir_full             = 4
        no_read_authority            = 5
        no_record_found              = 6
        different_currencies         = 7
        OTHERS                       = 8.

    rv_ok = xsdbool( sy-subrc = 0 ).
  ENDMETHOD.

  "==================================================================
  METHOD build_wage_list.
    FIELD-SYMBOLS <rt> TYPE ANY TABLE.
    ASSIGN COMPONENT 'RT' OF STRUCTURE is_inter TO <rt>.
    IF sy-subrc <> 0.
      RETURN.
    ENDIF.

    DATA lv_currency TYPE waers.
    ASSIGN COMPONENT 'VERSC' OF STRUCTURE is_inter TO FIELD-SYMBOL(<versc>).
    IF sy-subrc = 0.
      ASSIGN COMPONENT 'WAERS' OF STRUCTURE <versc> TO FIELD-SYMBOL(<w>).
      IF sy-subrc = 0.
        lv_currency = <w>.
      ENDIF.
    ENDIF.

    LOOP AT <rt> ASSIGNING FIELD-SYMBOL(<line>).
      ASSIGN COMPONENT 'LGART' OF STRUCTURE <line> TO FIELD-SYMBOL(<lgart>).
      CHECK sy-subrc = 0 AND <lgart> IS NOT INITIAL.
      ASSIGN COMPONENT 'BETRG' OF STRUCTURE <line> TO FIELD-SYMBOL(<betrg>).
      CHECK sy-subrc = 0.
      ASSIGN COMPONENT 'ANZHL' OF STRUCTURE <line> TO FIELD-SYMBOL(<anzhl>).
      ASSIGN COMPONENT 'BETPE' OF STRUCTURE <line> TO FIELD-SYMBOL(<betpe>).

      DATA(lv_cat) = categorize_wage( iv_lgart  = <lgart>
                                      iv_amount = <betrg> ).

      INSERT VALUE #(
        pernr          = iv_pernr
        payroll_period = iv_period
        sequence_no    = iv_seqnr
        wage_type      = <lgart>
        wage_type_text = wage_text( CONV lgart( <lgart> ) )
        category       = lv_cat
        category_text  = category_text( lv_cat )
        amount         = <betrg>
        number         = COND #( WHEN <anzhl> IS ASSIGNED THEN <anzhl> ELSE 0 )
        rate           = COND #( WHEN <betpe> IS ASSIGNED THEN <betpe> ELSE 0 )
        currency       = lv_currency ) INTO TABLE rt_wage.
    ENDLOOP.
  ENDMETHOD.

  "==================================================================
  METHOD rt_value.
    LOOP AT it_rt ASSIGNING FIELD-SYMBOL(<line>).
      ASSIGN COMPONENT 'LGART' OF STRUCTURE <line> TO FIELD-SYMBOL(<lgart>).
      CHECK sy-subrc = 0 AND <lgart> = iv_lgart.
      ASSIGN COMPONENT 'BETRG' OF STRUCTURE <line> TO FIELD-SYMBOL(<betrg>).
      CHECK sy-subrc = 0.
      rv_amount = rv_amount + <betrg>.
    ENDLOOP.
  ENDMETHOD.

  "==================================================================
  METHOD wage_text.
    ASSIGN mt_wt_text[ lgart = iv_lgart ] TO FIELD-SYMBOL(<t>).
    IF sy-subrc = 0.
      rv_text = <t>-lgtxt.
      RETURN.
    ENDIF.

    SELECT SINGLE lgtxt FROM t512t
      WHERE sprsl = @sy-langu
        AND molga IN ( SELECT molga FROM t500l )
        AND lgart = @iv_lgart
      INTO @rv_text.
    IF sy-subrc <> 0.
      rv_text = iv_lgart.
    ENDIF.
    INSERT VALUE #( lgart = iv_lgart lgtxt = rv_text ) INTO TABLE mt_wt_text.
  ENDMETHOD.

  "==================================================================
  METHOD categorize_wage.
    IF iv_lgart(1) = '/'.
      rv_category = zif_hr_salmst_types=>category-statutory.
      RETURN.
    ENDIF.
    IF is_employer_contribution( iv_lgart ) = abap_true.
      rv_category = zif_hr_salmst_types=>category-employer_contribution.
      RETURN.
    ENDIF.
    rv_category = COND #( WHEN iv_amount < 0 THEN zif_hr_salmst_types=>category-deduction
                         ELSE zif_hr_salmst_types=>category-earning ).
  ENDMETHOD.

  "==================================================================
  METHOD is_employer_contribution.
    "! Adaptation point: return abap_true for the customer's employer-cost
    "! wage types ( e.g. from a Z config table or a wage-type group ).
    "! Phase 1 ships with no employer-contribution wage types recognised.
    rv_flag = abap_false.
  ENDMETHOD.

  "==================================================================
  METHOD status_text.
    rv_text = SWITCH #( iv_stat2
                        WHEN '0' THEN 'Withdrawn'
                        WHEN '1' THEN 'Inactive'
                        WHEN '2' THEN 'Retiree'
                        WHEN '3' THEN 'Active'
                        ELSE '' ).
  ENDMETHOD.

  "==================================================================
  METHOD category_text.
    rv_text = SWITCH #( iv_category
                        WHEN zif_hr_salmst_types=>category-earning              THEN 'Earning'
                        WHEN zif_hr_salmst_types=>category-deduction            THEN 'Deduction'
                        WHEN zif_hr_salmst_types=>category-employer_contribution THEN 'Employer Contribution'
                        WHEN zif_hr_salmst_types=>category-statutory            THEN 'Statutory / Technical'
                        ELSE '' ).
  ENDMETHOD.

ENDCLASS.
