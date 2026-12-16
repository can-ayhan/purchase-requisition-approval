CLASS ltc_pr_validator DEFINITION FINAL
  FOR TESTING
  DURATION SHORT
  RISK LEVEL HARMLESS.

  PRIVATE SECTION.
    METHODS budget_within_limit_passes     FOR TESTING.
    METHODS budget_at_exact_limit_passes   FOR TESTING.
    METHODS budget_exceeded_fails_msg003   FOR TESTING.
    METHODS zero_budget_blocks_positive_pr FOR TESTING.

    METHODS positive_quantity_passes       FOR TESTING.
    METHODS zero_quantity_fails_msg005     FOR TESTING.
    METHODS negative_quantity_fails_msg005 FOR TESTING.
    METHODS zero_unit_price_fails_msg006   FOR TESTING.
    METHODS negative_price_fails_msg006    FOR TESTING.
    METHODS past_delivery_date_fails_007   FOR TESTING.
    METHODS net_and_header_totals_sum      FOR TESTING.
    METHODS item_numbering_steps_by_ten    FOR TESTING.

    METHODS unknown_status_fails_msg008    FOR TESTING.
    METHODS submit_open_with_items_passes  FOR TESTING.
    METHODS submit_without_items_fails_004 FOR TESTING.
    METHODS submit_over_budget_fails_003   FOR TESTING.
    METHODS approve_pending_passes         FOR TESTING.
    METHODS approve_open_fails_msg009      FOR TESTING.
    METHODS approve_approved_fails_msg009  FOR TESTING.
    METHODS reject_without_note_fails_010  FOR TESTING.
    METHODS reject_with_note_passes        FOR TESTING.
    METHODS permissions_lock_final_states  FOR TESTING.
ENDCLASS.


CLASS ltc_pr_validator IMPLEMENTATION.
  METHOD budget_within_limit_passes.
    DATA(ls_res) = zcl_pr_validator=>check_budget(
      iv_total_amount = '14500.00'
      iv_budget_limit = '25000.00'
      iv_currency     = 'EUR'
      iv_cost_center  = 'CC-1000' ).

    cl_abap_unit_assert=>assert_true( ls_res-is_valid ).
  ENDMETHOD.

  METHOD budget_at_exact_limit_passes.
    DATA(ls_res) = zcl_pr_validator=>check_budget(
      iv_total_amount = '25000.00'
      iv_budget_limit = '25000.00'
      iv_currency     = 'EUR'
      iv_cost_center  = 'CC-1000' ).

    cl_abap_unit_assert=>assert_true( ls_res-is_valid ).
  ENDMETHOD.

  METHOD budget_exceeded_fails_msg003.
    DATA(ls_res) = zcl_pr_validator=>check_budget(
      iv_total_amount = '28400.00'
      iv_budget_limit = '25000.00'
      iv_currency     = 'EUR'
      iv_cost_center  = 'CC-1000' ).

    cl_abap_unit_assert=>assert_false( ls_res-is_valid ).
    cl_abap_unit_assert=>assert_equals( exp = '003' act = ls_res-msgno ).
    cl_abap_unit_assert=>assert_equals( exp = 'CC-1000' act = ls_res-attr3 ).
  ENDMETHOD.

  METHOD zero_budget_blocks_positive_pr.
    DATA(ls_res) = zcl_pr_validator=>check_budget(
      iv_total_amount = '100.00'
      iv_budget_limit = '0.00'
      iv_currency     = 'EUR'
      iv_cost_center  = 'CC-9999' ).

    cl_abap_unit_assert=>assert_false( ls_res-is_valid ).
    cl_abap_unit_assert=>assert_equals( exp = '003' act = ls_res-msgno ).
  ENDMETHOD.

  METHOD positive_quantity_passes.
    DATA(ls_res) = zcl_pr_validator=>check_quantity(
      iv_item_no  = '0010'
      iv_quantity = '12.500' ).

    cl_abap_unit_assert=>assert_true( ls_res-is_valid ).
  ENDMETHOD.

  METHOD zero_quantity_fails_msg005.
    DATA(ls_res) = zcl_pr_validator=>check_quantity(
      iv_item_no  = '0010'
      iv_quantity = '0' ).

    cl_abap_unit_assert=>assert_false( ls_res-is_valid ).
    cl_abap_unit_assert=>assert_equals( exp = '005' act = ls_res-msgno ).
  ENDMETHOD.

  METHOD negative_quantity_fails_msg005.
    DATA(ls_res) = zcl_pr_validator=>check_quantity(
      iv_item_no  = '0020'
      iv_quantity = '-3.000' ).

    cl_abap_unit_assert=>assert_false( ls_res-is_valid ).
    cl_abap_unit_assert=>assert_equals( exp = '005' act = ls_res-msgno ).
  ENDMETHOD.

  METHOD zero_unit_price_fails_msg006.
    DATA(ls_res) = zcl_pr_validator=>check_unit_price(
      iv_item_no    = '0010'
      iv_unit_price = '0.00' ).

    cl_abap_unit_assert=>assert_false( ls_res-is_valid ).
    cl_abap_unit_assert=>assert_equals( exp = '006' act = ls_res-msgno ).
  ENDMETHOD.

  METHOD negative_price_fails_msg006.
    DATA(ls_res) = zcl_pr_validator=>check_unit_price(
      iv_item_no    = '0010'
      iv_unit_price = '-45.00' ).

    cl_abap_unit_assert=>assert_false( ls_res-is_valid ).
    cl_abap_unit_assert=>assert_equals( exp = '006' act = ls_res-msgno ).
  ENDMETHOD.

  METHOD past_delivery_date_fails_007.
    DATA(ls_res) = zcl_pr_validator=>check_delivery_date(
      iv_item_no        = '0010'
      iv_delivery_date  = '20260501'
      iv_reference_date = '20260515' ).

    cl_abap_unit_assert=>assert_false( ls_res-is_valid ).
    cl_abap_unit_assert=>assert_equals( exp = '007' act = ls_res-msgno ).
  ENDMETHOD.

  METHOD net_and_header_totals_sum.
    DATA(lv_line1) = zcl_pr_validator=>calculate_net_amount(
      iv_quantity   = '10.000'
      iv_unit_price = '420.00' ).
    DATA(lv_line2) = zcl_pr_validator=>calculate_net_amount(
      iv_quantity   = '5.000'
      iv_unit_price = '160.00' ).

    DATA(lv_total) = zcl_pr_validator=>calculate_header_total(
      VALUE #( ( lv_line1 ) ( lv_line2 ) ) ).

    cl_abap_unit_assert=>assert_equals( exp = CONV zpr_de_amount( '4200.00' ) act = lv_line1 ).
    cl_abap_unit_assert=>assert_equals( exp = CONV zpr_de_amount( '800.00' )  act = lv_line2 ).
    cl_abap_unit_assert=>assert_equals( exp = CONV zpr_de_amount( '5000.00' ) act = lv_total ).
  ENDMETHOD.

  METHOD item_numbering_steps_by_ten.
    cl_abap_unit_assert=>assert_equals(
      exp = CONV zpr_de_item_no( '0010' )
      act = zcl_pr_validator=>next_item_number( '0000' ) ).
    cl_abap_unit_assert=>assert_equals(
      exp = CONV zpr_de_item_no( '0030' )
      act = zcl_pr_validator=>next_item_number( '0020' ) ).
  ENDMETHOD.

  METHOD unknown_status_fails_msg008.
    DATA(ls_res) = zcl_pr_validator=>check_status(
      iv_req_id = 'PR-000101'
      iv_status = 'X' ).

    cl_abap_unit_assert=>assert_false( ls_res-is_valid ).
    cl_abap_unit_assert=>assert_equals( exp = '008' act = ls_res-msgno ).
  ENDMETHOD.

  METHOD submit_open_with_items_passes.
    DATA(ls_res) = zcl_pr_validator=>check_transition(
      iv_req_id         = 'PR-000101'
      iv_current_status = zcl_pr_validator=>co_status_open
      iv_action         = zcl_pr_validator=>co_action_submit
      iv_item_count     = 2
      iv_total_amount   = '6400.00'
      iv_budget_limit   = '25000.00'
      iv_currency       = 'EUR'
      iv_cost_center    = 'CC-1000' ).

    cl_abap_unit_assert=>assert_true( ls_res-is_valid ).
  ENDMETHOD.

  METHOD submit_without_items_fails_004.
    DATA(ls_res) = zcl_pr_validator=>check_transition(
      iv_req_id         = 'PR-000102'
      iv_current_status = zcl_pr_validator=>co_status_open
      iv_action         = zcl_pr_validator=>co_action_submit
      iv_item_count     = 0
      iv_total_amount   = '0.00'
      iv_budget_limit   = '25000.00'
      iv_currency       = 'EUR'
      iv_cost_center    = 'CC-1000' ).

    cl_abap_unit_assert=>assert_false( ls_res-is_valid ).
    cl_abap_unit_assert=>assert_equals( exp = '004' act = ls_res-msgno ).
  ENDMETHOD.

  METHOD submit_over_budget_fails_003.
    DATA(ls_res) = zcl_pr_validator=>check_transition(
      iv_req_id         = 'PR-000103'
      iv_current_status = zcl_pr_validator=>co_status_open
      iv_action         = zcl_pr_validator=>co_action_submit
      iv_item_count     = 3
      iv_total_amount   = '31200.00'
      iv_budget_limit   = '25000.00'
      iv_currency       = 'EUR'
      iv_cost_center    = 'CC-1000' ).

    cl_abap_unit_assert=>assert_false( ls_res-is_valid ).
    cl_abap_unit_assert=>assert_equals( exp = '003' act = ls_res-msgno ).
  ENDMETHOD.

  METHOD approve_pending_passes.
    DATA(ls_res) = zcl_pr_validator=>check_transition(
      iv_req_id         = 'PR-000104'
      iv_current_status = zcl_pr_validator=>co_status_pending
      iv_action         = zcl_pr_validator=>co_action_approve
      iv_item_count     = 2
      iv_total_amount   = '12800.00'
      iv_budget_limit   = '20000.00'
      iv_currency       = 'EUR'
      iv_cost_center    = 'CC-2000'
      iv_decision_note  = 'Approved within Q4 capex budget' ).

    cl_abap_unit_assert=>assert_true( ls_res-is_valid ).
  ENDMETHOD.

  METHOD approve_open_fails_msg009.
    DATA(ls_res) = zcl_pr_validator=>check_transition(
      iv_req_id         = 'PR-000105'
      iv_current_status = zcl_pr_validator=>co_status_open
      iv_action         = zcl_pr_validator=>co_action_approve
      iv_item_count     = 1
      iv_total_amount   = '1500.00'
      iv_budget_limit   = '20000.00'
      iv_currency       = 'EUR'
      iv_cost_center    = 'CC-2000' ).

    cl_abap_unit_assert=>assert_false( ls_res-is_valid ).
    cl_abap_unit_assert=>assert_equals( exp = '009' act = ls_res-msgno ).
  ENDMETHOD.

  METHOD approve_approved_fails_msg009.
    DATA(ls_res) = zcl_pr_validator=>check_transition(
      iv_req_id         = 'PR-000106'
      iv_current_status = zcl_pr_validator=>co_status_approved
      iv_action         = zcl_pr_validator=>co_action_approve
      iv_item_count     = 1
      iv_total_amount   = '1500.00'
      iv_budget_limit   = '20000.00'
      iv_currency       = 'EUR'
      iv_cost_center    = 'CC-2000' ).

    cl_abap_unit_assert=>assert_false( ls_res-is_valid ).
    cl_abap_unit_assert=>assert_equals( exp = '009' act = ls_res-msgno ).
  ENDMETHOD.

  METHOD reject_without_note_fails_010.
    DATA(ls_res) = zcl_pr_validator=>check_transition(
      iv_req_id         = 'PR-000107'
      iv_current_status = zcl_pr_validator=>co_status_pending
      iv_action         = zcl_pr_validator=>co_action_reject
      iv_item_count     = 1
      iv_total_amount   = '4200.00'
      iv_budget_limit   = '20000.00'
      iv_currency       = 'EUR'
      iv_cost_center    = 'CC-2000'
      iv_decision_note  = '   ' ).

    cl_abap_unit_assert=>assert_false( ls_res-is_valid ).
    cl_abap_unit_assert=>assert_equals( exp = '010' act = ls_res-msgno ).
  ENDMETHOD.

  METHOD reject_with_note_passes.
    DATA(ls_res) = zcl_pr_validator=>check_transition(
      iv_req_id         = 'PR-000107'
      iv_current_status = zcl_pr_validator=>co_status_pending
      iv_action         = zcl_pr_validator=>co_action_reject
      iv_item_count     = 1
      iv_total_amount   = '4200.00'
      iv_budget_limit   = '20000.00'
      iv_currency       = 'EUR'
      iv_cost_center    = 'CC-2000'
      iv_decision_note  = 'Use existing stock in Plant 1000 before ordering' ).

    cl_abap_unit_assert=>assert_true( ls_res-is_valid ).
  ENDMETHOD.

  METHOD permissions_lock_final_states.
    DATA(ls_open) = zcl_pr_validator=>get_permissions( zcl_pr_validator=>co_status_open ).
    DATA(ls_pend) = zcl_pr_validator=>get_permissions( zcl_pr_validator=>co_status_pending ).
    DATA(ls_appr) = zcl_pr_validator=>get_permissions( zcl_pr_validator=>co_status_approved ).
    DATA(ls_rejc) = zcl_pr_validator=>get_permissions( zcl_pr_validator=>co_status_rejected ).

    cl_abap_unit_assert=>assert_true( ls_open-can_edit ).
    cl_abap_unit_assert=>assert_true( ls_open-can_submit ).
    cl_abap_unit_assert=>assert_false( ls_open-can_approve ).

    cl_abap_unit_assert=>assert_false( ls_pend-can_edit ).
    cl_abap_unit_assert=>assert_true( ls_pend-can_approve ).
    cl_abap_unit_assert=>assert_true( ls_pend-can_reject ).

    cl_abap_unit_assert=>assert_false( ls_appr-can_edit ).
    cl_abap_unit_assert=>assert_false( ls_appr-can_approve ).
    cl_abap_unit_assert=>assert_false( ls_rejc-can_edit ).
    cl_abap_unit_assert=>assert_false( ls_rejc-can_reject ).
  ENDMETHOD.
ENDCLASS.
