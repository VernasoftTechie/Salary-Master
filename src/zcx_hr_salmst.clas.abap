CLASS zcx_hr_salmst DEFINITION
  PUBLIC
  INHERITING FROM cx_static_check
  CREATE PUBLIC.

  PUBLIC SECTION.

    INTERFACES if_t100_message.

    "! Generic free-text error: ZMSG_HR_SALMST 001
    CONSTANTS:
      BEGIN OF generic,
        msgid TYPE symsgid VALUE 'ZMSG_HR_SALMST',
        msgno TYPE symsgno VALUE '001',
        attr1 TYPE scx_attrname VALUE 'MV1',
        attr2 TYPE scx_attrname VALUE 'MV2',
        attr3 TYPE scx_attrname VALUE 'MV3',
        attr4 TYPE scx_attrname VALUE 'MV4',
      END OF generic.
    CONSTANTS:
      BEGIN OF no_authorization,
        msgid TYPE symsgid VALUE 'ZMSG_HR_SALMST',
        msgno TYPE symsgno VALUE '002',
        attr1 TYPE scx_attrname VALUE 'MV1',
        attr2 TYPE scx_attrname VALUE '',
        attr3 TYPE scx_attrname VALUE '',
        attr4 TYPE scx_attrname VALUE '',
      END OF no_authorization.
    CONSTANTS:
      BEGIN OF no_employee,
        msgid TYPE symsgid VALUE 'ZMSG_HR_SALMST',
        msgno TYPE symsgno VALUE '003',
        attr1 TYPE scx_attrname VALUE '',
        attr2 TYPE scx_attrname VALUE '',
        attr3 TYPE scx_attrname VALUE '',
        attr4 TYPE scx_attrname VALUE '',
      END OF no_employee.
    CONSTANTS:
      BEGIN OF cluster_read_failed,
        msgid TYPE symsgid VALUE 'ZMSG_HR_SALMST',
        msgno TYPE symsgno VALUE '005',
        attr1 TYPE scx_attrname VALUE 'MV1',
        attr2 TYPE scx_attrname VALUE 'MV2',
        attr3 TYPE scx_attrname VALUE '',
        attr4 TYPE scx_attrname VALUE '',
      END OF cluster_read_failed.
    CONSTANTS:
      BEGIN OF key_date_required,
        msgid TYPE symsgid VALUE 'ZMSG_HR_SALMST',
        msgno TYPE symsgno VALUE '007',
        attr1 TYPE scx_attrname VALUE '',
        attr2 TYPE scx_attrname VALUE '',
        attr3 TYPE scx_attrname VALUE '',
        attr4 TYPE scx_attrname VALUE '',
      END OF key_date_required.
    CONSTANTS:
      BEGIN OF pernr_required,
        msgid TYPE symsgid VALUE 'ZMSG_HR_SALMST',
        msgno TYPE symsgno VALUE '008',
        attr1 TYPE scx_attrname VALUE '',
        attr2 TYPE scx_attrname VALUE '',
        attr3 TYPE scx_attrname VALUE '',
        attr4 TYPE scx_attrname VALUE '',
      END OF pernr_required.
    CONSTANTS:
      BEGIN OF filter_not_supported,
        msgid TYPE symsgid VALUE 'ZMSG_HR_SALMST',
        msgno TYPE symsgno VALUE '009',
        attr1 TYPE scx_attrname VALUE 'MV1',
        attr2 TYPE scx_attrname VALUE '',
        attr3 TYPE scx_attrname VALUE '',
        attr4 TYPE scx_attrname VALUE '',
      END OF filter_not_supported.

    DATA mv1 TYPE string READ-ONLY.
    DATA mv2 TYPE string READ-ONLY.
    DATA mv3 TYPE string READ-ONLY.
    DATA mv4 TYPE string READ-ONLY.

    METHODS constructor
      IMPORTING
        !textid   LIKE if_t100_message=>t100key OPTIONAL
        !previous LIKE previous OPTIONAL
        !mv1      TYPE any OPTIONAL
        !mv2      TYPE any OPTIONAL
        !mv3      TYPE any OPTIONAL
        !mv4      TYPE any OPTIONAL.

    "! Convenience raiser - fills the generic free-text message.
    CLASS-METHODS raise_text
      IMPORTING
        !iv_text TYPE clike
      RAISING
        zcx_hr_salmst.

ENDCLASS.



CLASS zcx_hr_salmst IMPLEMENTATION.

  METHOD constructor.
    super->constructor( previous = previous ).
    me->mv1 = |{ mv1 }|.
    me->mv2 = |{ mv2 }|.
    me->mv3 = |{ mv3 }|.
    me->mv4 = |{ mv4 }|.
    CLEAR me->textid.
    IF textid IS INITIAL.
      if_t100_message~t100key = if_t100_message=>default_textid.
    ELSE.
      if_t100_message~t100key = textid.
    ENDIF.
  ENDMETHOD.

  METHOD raise_text.
    RAISE EXCEPTION TYPE zcx_hr_salmst
      EXPORTING
        textid = VALUE #( msgid = generic-msgid
                          msgno = generic-msgno
                          attr1 = generic-attr1
                          attr2 = generic-attr2
                          attr3 = generic-attr3
                          attr4 = generic-attr4 )
        mv1    = iv_text.
  ENDMETHOD.

ENDCLASS.
