CLASS zcl_pr_validator DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.
    CONSTANTS:
      co_status_open     TYPE zpr_de_status VALUE 'O',
      co_status_pending  TYPE zpr_de_status VALUE 'P',
      co_status_approved TYPE zpr_de_status VALUE 'A',
      co_status_rejected TYPE zpr_de_status VALUE 'R',

      co_action_submit   TYPE string VALUE 'SUBMIT',
      co_action_approve  TYPE string VALUE 'APPROVE',
      co_action_reject   TYPE string VALUE 'REJECT'.

    TYPES:
      tt_amounts TYPE STANDARD TABLE OF zpr_de_amount WITH EMPTY KEY,

      BEGIN OF ty_check_result,
        is_valid TYPE abap_bool,
        msgno    TYPE symsgno,
        attr1    TYPE string,
        attr2    TYPE string,
        attr3    TYPE string,
        attr4    TYPE string,
      END OF ty_check_result,

      BEGIN OF ty_permissions,
        can_edit    TYPE abap_bool,
        can_delete  TYPE abap_bool,
        can_submit  TYPE abap_bool,
        can_approve TYPE abap_bool,
        can_reject  TYPE abap_bool,
      END OF ty_permissions.

    CLASS-METHODS calculate_net_amount
      IMPORTING
        iv_quantity          TYPE zpr_de_qty
        iv_unit_price        TYPE zpr_de_price
      RETURNING
        VALUE(rv_net_amount) TYPE zpr_de_amount.

    CLASS-METHODS calculate_header_total
      IMPORTING
        it_net_amounts         TYPE tt_amounts
      RETURNING
        VALUE(rv_total_amount) TYPE zpr_de_amount.

    CLASS-METHODS next_item_number
      IMPORTING
        iv_current_max    TYPE zpr_de_item_no
      RETURNING
        VALUE(rv_item_no) TYPE zpr_de_item_no.

    CLASS-METHODS format_req_id
      IMPORTING
        iv_number        TYPE i
      RETURNING
        VALUE(rv_req_id) TYPE zpr_de_req_id.

    CLASS-METHODS check_quantity
      IMPORTING
        iv_item_no       TYPE zpr_de_item_no
        iv_quantity      TYPE zpr_de_qty
      RETURNING
        VALUE(rs_result) TYPE ty_check_result.

    CLASS-METHODS check_unit_price
      IMPORTING
        iv_item_no       TYPE zpr_de_item_no
        iv_unit_price    TYPE zpr_de_price
      RETURNING
        VALUE(rs_result) TYPE ty_check_result.

    CLASS-METHODS check_delivery_date
      IMPORTING
        iv_item_no        TYPE zpr_de_item_no
        iv_delivery_date  TYPE d
        iv_reference_date TYPE d
      RETURNING
        VALUE(rs_result)  TYPE ty_check_result.

    CLASS-METHODS check_budget
      IMPORTING
        iv_total_amount  TYPE zpr_de_amount
        iv_budget_limit  TYPE zpr_de_amount
        iv_currency      TYPE waers
        iv_cost_center   TYPE zpr_de_cost_ctr
      RETURNING
        VALUE(rs_result) TYPE ty_check_result.

    CLASS-METHODS check_status
      IMPORTING
        iv_req_id        TYPE zpr_de_req_id
        iv_status        TYPE zpr_de_status
      RETURNING
        VALUE(rs_result) TYPE ty_check_result.

    CLASS-METHODS check_transition
      IMPORTING
        iv_req_id         TYPE zpr_de_req_id
        iv_current_status TYPE zpr_de_status
        iv_action         TYPE string
        iv_item_count     TYPE i
        iv_total_amount   TYPE zpr_de_amount
        iv_budget_limit   TYPE zpr_de_amount
        iv_currency       TYPE waers
        iv_cost_center    TYPE zpr_de_cost_ctr
        iv_decision_note  TYPE csequence OPTIONAL
      RETURNING
        VALUE(rs_result)  TYPE ty_check_result.

    CLASS-METHODS get_permissions
      IMPORTING
        iv_status             TYPE zpr_de_status
      RETURNING
        VALUE(rs_permissions) TYPE ty_permissions.

    CLASS-METHODS status_label
      IMPORTING
        iv_status       TYPE zpr_de_status
      RETURNING
        VALUE(rv_label) TYPE string.
ENDCLASS.


CLASS zcl_pr_validator IMPLEMENTATION.
  METHOD calculate_net_amount.
    IF iv_quantity <= 0 OR iv_unit_price <= 0.
      rv_net_amount = 0.
      RETURN.
    ENDIF.
    rv_net_amount = iv_quantity * iv_unit_price.
  ENDMETHOD.

  METHOD calculate_header_total.
    rv_total_amount = 0.
    LOOP AT it_net_amounts INTO DATA(lv_line_amount).
      rv_total_amount = rv_total_amount + lv_line_amount.
    ENDLOOP.
  ENDMETHOD.

  METHOD next_item_number.
    DATA lv_num TYPE i.
    lv_num = iv_current_max.
    lv_num = ( ( lv_num / 10 ) + 1 ) * 10.
    rv_item_no = lv_num.
  ENDMETHOD.

  METHOD format_req_id.
    DATA lv_digits TYPE n LENGTH 6.
    lv_digits = iv_number.
    rv_req_id = |PR-{ lv_digits }|.
  ENDMETHOD.

  METHOD check_quantity.
    IF iv_quantity <= 0.
      rs_result = VALUE #(
        is_valid = abap_false
        msgno    = '005'
        attr1    = condense( CONV string( iv_item_no ) ) ).
      RETURN.
    ENDIF.

    rs_result-is_valid = abap_true.
  ENDMETHOD.

  METHOD check_unit_price.
    IF iv_unit_price <= 0.
      rs_result = VALUE #(
        is_valid = abap_false
        msgno    = '006'
        attr1    = condense( CONV string( iv_item_no ) ) ).
      RETURN.
    ENDIF.

    rs_result-is_valid = abap_true.
  ENDMETHOD.

  METHOD check_delivery_date.
    IF iv_delivery_date IS INITIAL OR iv_delivery_date < iv_reference_date.
      rs_result = VALUE #(
        is_valid = abap_false
        msgno    = '007'
        attr1    = condense( CONV string( iv_item_no ) )
        attr2    = |{ iv_delivery_date DATE = ISO }|
        attr3    = |{ iv_reference_date DATE = ISO }| ).
      RETURN.
    ENDIF.

    rs_result-is_valid = abap_true.
  ENDMETHOD.

  METHOD check_budget.
    IF iv_cost_center IS NOT INITIAL AND iv_total_amount > iv_budget_limit.
      rs_result = VALUE #(
        is_valid = abap_false
        msgno    = '003'
        attr1    = condense( |{ iv_total_amount NUMBER = USER }| )
        attr2    = condense( CONV string( iv_currency ) )
        attr3    = condense( CONV string( iv_cost_center ) )
        attr4    = condense( |{ iv_budget_limit NUMBER = USER } { iv_currency }| ) ).
      RETURN.
    ENDIF.

    rs_result-is_valid = abap_true.
  ENDMETHOD.

  METHOD check_status.
    IF iv_status <> co_status_open
       AND iv_status <> co_status_pending
       AND iv_status <> co_status_approved
       AND iv_status <> co_status_rejected.
      rs_result = VALUE #(
        is_valid = abap_false
        msgno    = '008'
        attr1    = condense( CONV string( iv_status ) )
        attr2    = condense( CONV string( iv_req_id ) ) ).
      RETURN.
    ENDIF.

    rs_result-is_valid = abap_true.
  ENDMETHOD.

  METHOD check_transition.
    DATA(lv_req_label) = COND string(
      WHEN iv_req_id IS NOT INITIAL THEN condense( CONV string( iv_req_id ) )
      ELSE 'DRAFT' ).

    CASE to_upper( iv_action ).
      WHEN co_action_submit.
        IF iv_current_status <> co_status_open.
          rs_result = VALUE #(
            is_valid = abap_false
            msgno    = '009'
            attr1    = 'Submit'
            attr2    = lv_req_label
            attr3    = status_label( iv_current_status ) ).
          RETURN.
        ENDIF.

        IF iv_item_count <= 0.
          rs_result = VALUE #(
            is_valid = abap_false
            msgno    = '004'
            attr1    = lv_req_label ).
          RETURN.
        ENDIF.

        rs_result = check_budget(
          iv_total_amount = iv_total_amount
          iv_budget_limit = iv_budget_limit
          iv_currency     = iv_currency
          iv_cost_center  = iv_cost_center ).
        RETURN.

      WHEN co_action_approve.
        IF iv_current_status <> co_status_pending.
          rs_result = VALUE #(
            is_valid = abap_false
            msgno    = '009'
            attr1    = 'Approve'
            attr2    = lv_req_label
            attr3    = status_label( iv_current_status ) ).
          RETURN.
        ENDIF.

        IF iv_item_count <= 0.
          rs_result = VALUE #(
            is_valid = abap_false
            msgno    = '004'
            attr1    = lv_req_label ).
          RETURN.
        ENDIF.

        rs_result = check_budget(
          iv_total_amount = iv_total_amount
          iv_budget_limit = iv_budget_limit
          iv_currency     = iv_currency
          iv_cost_center  = iv_cost_center ).
        RETURN.

      WHEN co_action_reject.
        IF iv_current_status <> co_status_pending.
          rs_result = VALUE #(
            is_valid = abap_false
            msgno    = '009'
            attr1    = 'Reject'
            attr2    = lv_req_label
            attr3    = status_label( iv_current_status ) ).
          RETURN.
        ENDIF.

        DATA(lv_note_trimmed) = condense( CONV string( iv_decision_note ) ).
        IF lv_note_trimmed IS INITIAL.
          rs_result = VALUE #(
            is_valid = abap_false
            msgno    = '010'
            attr1    = lv_req_label ).
          RETURN.
        ENDIF.

        rs_result-is_valid = abap_true.
        RETURN.

      WHEN OTHERS.
        rs_result = VALUE #(
          is_valid = abap_false
          msgno    = '009'
          attr1    = iv_action
          attr2    = lv_req_label
          attr3    = status_label( iv_current_status ) ).
    ENDCASE.
  ENDMETHOD.

  METHOD get_permissions.
    CASE iv_status.
      WHEN co_status_open OR ''.
        rs_permissions = VALUE #(
          can_edit    = abap_true
          can_delete  = abap_true
          can_submit  = abap_true
          can_approve = abap_false
          can_reject  = abap_false ).

      WHEN co_status_pending.
        rs_permissions = VALUE #(
          can_edit    = abap_false
          can_delete  = abap_false
          can_submit  = abap_false
          can_approve = abap_true
          can_reject  = abap_true ).

      WHEN OTHERS.
        rs_permissions = VALUE #(
          can_edit    = abap_false
          can_delete  = abap_false
          can_submit  = abap_false
          can_approve = abap_false
          can_reject  = abap_false ).
    ENDCASE.
  ENDMETHOD.

  METHOD status_label.
    rv_label = SWITCH string( iv_status
      WHEN co_status_open     THEN 'Open'
      WHEN co_status_pending  THEN 'Pending Approval'
      WHEN co_status_approved THEN 'Approved'
      WHEN co_status_rejected THEN 'Rejected'
      ELSE iv_status ).
  ENDMETHOD.
ENDCLASS.
