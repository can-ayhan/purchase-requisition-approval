CLASS zcm_pr_messages DEFINITION
  PUBLIC
  INHERITING FROM cx_static_check
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.
    INTERFACES if_abap_behv_message.
    INTERFACES if_t100_message.
    INTERFACES if_t100_dyn_msg.

    CONSTANTS:
      co_msgid TYPE symsgid VALUE 'ZPR_MSG',

      BEGIN OF description_required,
        msgid TYPE symsgid VALUE 'ZPR_MSG',
        msgno TYPE symsgno VALUE '001',
        attr1 TYPE scx_attrname VALUE '',
        attr2 TYPE scx_attrname VALUE '',
        attr3 TYPE scx_attrname VALUE '',
        attr4 TYPE scx_attrname VALUE '',
      END OF description_required,

      BEGIN OF invalid_cost_center,
        msgid TYPE symsgid VALUE 'ZPR_MSG',
        msgno TYPE symsgno VALUE '002',
        attr1 TYPE scx_attrname VALUE 'MV_ATTR1',
        attr2 TYPE scx_attrname VALUE '',
        attr3 TYPE scx_attrname VALUE '',
        attr4 TYPE scx_attrname VALUE '',
      END OF invalid_cost_center,

      BEGIN OF budget_exceeded,
        msgid TYPE symsgid VALUE 'ZPR_MSG',
        msgno TYPE symsgno VALUE '003',
        attr1 TYPE scx_attrname VALUE 'MV_ATTR1',
        attr2 TYPE scx_attrname VALUE 'MV_ATTR2',
        attr3 TYPE scx_attrname VALUE 'MV_ATTR3',
        attr4 TYPE scx_attrname VALUE 'MV_ATTR4',
      END OF budget_exceeded,

      BEGIN OF items_required,
        msgid TYPE symsgid VALUE 'ZPR_MSG',
        msgno TYPE symsgno VALUE '004',
        attr1 TYPE scx_attrname VALUE 'MV_ATTR1',
        attr2 TYPE scx_attrname VALUE '',
        attr3 TYPE scx_attrname VALUE '',
        attr4 TYPE scx_attrname VALUE '',
      END OF items_required,

      BEGIN OF invalid_quantity,
        msgid TYPE symsgid VALUE 'ZPR_MSG',
        msgno TYPE symsgno VALUE '005',
        attr1 TYPE scx_attrname VALUE 'MV_ATTR1',
        attr2 TYPE scx_attrname VALUE '',
        attr3 TYPE scx_attrname VALUE '',
        attr4 TYPE scx_attrname VALUE '',
      END OF invalid_quantity,

      BEGIN OF invalid_unit_price,
        msgid TYPE symsgid VALUE 'ZPR_MSG',
        msgno TYPE symsgno VALUE '006',
        attr1 TYPE scx_attrname VALUE 'MV_ATTR1',
        attr2 TYPE scx_attrname VALUE '',
        attr3 TYPE scx_attrname VALUE '',
        attr4 TYPE scx_attrname VALUE '',
      END OF invalid_unit_price,

      BEGIN OF past_delivery_date,
        msgid TYPE symsgid VALUE 'ZPR_MSG',
        msgno TYPE symsgno VALUE '007',
        attr1 TYPE scx_attrname VALUE 'MV_ATTR1',
        attr2 TYPE scx_attrname VALUE 'MV_ATTR2',
        attr3 TYPE scx_attrname VALUE 'MV_ATTR3',
        attr4 TYPE scx_attrname VALUE '',
      END OF past_delivery_date,

      BEGIN OF unknown_status,
        msgid TYPE symsgid VALUE 'ZPR_MSG',
        msgno TYPE symsgno VALUE '008',
        attr1 TYPE scx_attrname VALUE 'MV_ATTR1',
        attr2 TYPE scx_attrname VALUE 'MV_ATTR2',
        attr3 TYPE scx_attrname VALUE '',
        attr4 TYPE scx_attrname VALUE '',
      END OF unknown_status,

      BEGIN OF invalid_transition,
        msgid TYPE symsgid VALUE 'ZPR_MSG',
        msgno TYPE symsgno VALUE '009',
        attr1 TYPE scx_attrname VALUE 'MV_ATTR1',
        attr2 TYPE scx_attrname VALUE 'MV_ATTR2',
        attr3 TYPE scx_attrname VALUE 'MV_ATTR3',
        attr4 TYPE scx_attrname VALUE '',
      END OF invalid_transition,

      BEGIN OF rejection_note_required,
        msgid TYPE symsgid VALUE 'ZPR_MSG',
        msgno TYPE symsgno VALUE '010',
        attr1 TYPE scx_attrname VALUE 'MV_ATTR1',
        attr2 TYPE scx_attrname VALUE '',
        attr3 TYPE scx_attrname VALUE '',
        attr4 TYPE scx_attrname VALUE '',
      END OF rejection_note_required,

      BEGIN OF submitted_for_approval,
        msgid TYPE symsgid VALUE 'ZPR_MSG',
        msgno TYPE symsgno VALUE '011',
        attr1 TYPE scx_attrname VALUE 'MV_ATTR1',
        attr2 TYPE scx_attrname VALUE 'MV_ATTR2',
        attr3 TYPE scx_attrname VALUE '',
        attr4 TYPE scx_attrname VALUE '',
      END OF submitted_for_approval,

      BEGIN OF decision_recorded,
        msgid TYPE symsgid VALUE 'ZPR_MSG',
        msgno TYPE symsgno VALUE '012',
        attr1 TYPE scx_attrname VALUE 'MV_ATTR1',
        attr2 TYPE scx_attrname VALUE 'MV_ATTR2',
        attr3 TYPE scx_attrname VALUE '',
        attr4 TYPE scx_attrname VALUE '',
      END OF decision_recorded.

    DATA mv_attr1 TYPE string READ-ONLY.
    DATA mv_attr2 TYPE string READ-ONLY.
    DATA mv_attr3 TYPE string READ-ONLY.
    DATA mv_attr4 TYPE string READ-ONLY.

    METHODS constructor
      IMPORTING
        textid   LIKE if_t100_message=>t100key
        severity TYPE if_abap_behv_message=>t_severity DEFAULT if_abap_behv_message=>severity-error
        attr1    TYPE simple OPTIONAL
        attr2    TYPE simple OPTIONAL
        attr3    TYPE simple OPTIONAL
        attr4    TYPE simple OPTIONAL
        previous LIKE previous OPTIONAL.
ENDCLASS.


CLASS zcm_pr_messages IMPLEMENTATION.
  METHOD constructor ##ADT_SUPPRESS_GENERATION.
    super->constructor( previous = previous ).

    if_t100_message~t100key = textid.
    if_abap_behv_message~m_severity = severity.

    mv_attr1 = condense( CONV string( attr1 ) ).
    mv_attr2 = condense( CONV string( attr2 ) ).
    mv_attr3 = condense( CONV string( attr3 ) ).
    mv_attr4 = condense( CONV string( attr4 ) ).
  ENDMETHOD.
ENDCLASS.
