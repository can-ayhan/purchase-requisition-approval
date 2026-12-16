CLASS lhc_requisition DEFINITION INHERITING FROM cl_abap_behavior_handler.
  PRIVATE SECTION.
    CONSTANTS:
      co_area_header TYPE string VALUE 'VALIDATE_HEADER',
      co_area_budget TYPE string VALUE 'VALIDATE_BUDGET',
      co_area_status TYPE string VALUE 'VALIDATE_STATUS'.

    METHODS get_global_authorizations FOR GLOBAL AUTHORIZATION
      IMPORTING REQUEST requested_authorizations FOR Requisition RESULT result.

    METHODS get_instance_authorizations FOR INSTANCE AUTHORIZATION
      IMPORTING keys REQUEST requested_authorizations FOR Requisition RESULT result.

    METHODS get_instance_features FOR INSTANCE FEATURES
      IMPORTING keys REQUEST requested_features FOR Requisition RESULT result.

    METHODS submit FOR MODIFY
      IMPORTING keys FOR ACTION Requisition~submit RESULT result.

    METHODS approve FOR MODIFY
      IMPORTING keys FOR ACTION Requisition~approve RESULT result.

    METHODS reject FOR MODIFY
      IMPORTING keys FOR ACTION Requisition~reject RESULT result.

    METHODS recalculateTotal FOR MODIFY
      IMPORTING keys FOR ACTION Requisition~recalculateTotal.

    METHODS setInitialValues FOR DETERMINE ON MODIFY
      IMPORTING keys FOR Requisition~setInitialValues.

    METHODS syncCostCenter FOR DETERMINE ON MODIFY
      IMPORTING keys FOR Requisition~syncCostCenter.

    METHODS assignReqId FOR DETERMINE ON SAVE
      IMPORTING keys FOR Requisition~assignReqId.

    METHODS validateHeader FOR VALIDATE ON SAVE
      IMPORTING keys FOR Requisition~validateHeader.

    METHODS validateBudget FOR VALIDATE ON SAVE
      IMPORTING keys FOR Requisition~validateBudget.

    METHODS validateStatus FOR VALIDATE ON SAVE
      IMPORTING keys FOR Requisition~validateStatus.
ENDCLASS.


CLASS lhc_requisition IMPLEMENTATION.
  METHOD get_global_authorizations.
    IF requested_authorizations-%create = if_abap_behv=>mk-on.
      result-%create = if_abap_behv=>auth-allowed.
    ENDIF.
    IF requested_authorizations-%update = if_abap_behv=>mk-on.
      result-%update = if_abap_behv=>auth-allowed.
    ENDIF.
    IF requested_authorizations-%delete = if_abap_behv=>mk-on.
      result-%delete = if_abap_behv=>auth-allowed.
    ENDIF.
  ENDMETHOD.

  METHOD get_instance_authorizations.
    LOOP AT keys INTO DATA(ls_key).
      APPEND VALUE #(
        %tky    = ls_key-%tky
        %update = if_abap_behv=>auth-allowed
        %delete = if_abap_behv=>auth-allowed ) TO result.
    ENDLOOP.
  ENDMETHOD.

  METHOD get_instance_features.
    READ ENTITIES OF zi_purchasereqtp IN LOCAL MODE
      ENTITY Requisition
        FIELDS ( Status )
        WITH CORRESPONDING #( keys )
      RESULT DATA(lt_reqs).

    LOOP AT lt_reqs INTO DATA(ls_req).
      DATA(ls_perm) = zcl_pr_validator=>get_permissions( ls_req-Status ).

      DATA(lv_edit_fc) = COND #(
        WHEN ls_perm-can_edit = abap_true
        THEN if_abap_behv=>fc-o-enabled
        ELSE if_abap_behv=>fc-o-disabled ).

      APPEND VALUE #(
        %tky           = ls_req-%tky
        %update        = lv_edit_fc
        %delete        = COND #( WHEN ls_perm-can_delete  = abap_true THEN if_abap_behv=>fc-o-enabled ELSE if_abap_behv=>fc-o-disabled )
        %assoc-_Item   = lv_edit_fc
        %action-Edit   = lv_edit_fc
        %action-submit = COND #( WHEN ls_perm-can_submit  = abap_true THEN if_abap_behv=>fc-o-enabled ELSE if_abap_behv=>fc-o-disabled )
        %action-approve = COND #( WHEN ls_perm-can_approve = abap_true THEN if_abap_behv=>fc-o-enabled ELSE if_abap_behv=>fc-o-disabled )
        %action-reject = COND #( WHEN ls_perm-can_reject  = abap_true THEN if_abap_behv=>fc-o-enabled ELSE if_abap_behv=>fc-o-disabled )
      ) TO result.
    ENDLOOP.
  ENDMETHOD.

  METHOD submit.
    READ ENTITIES OF zi_purchasereqtp IN LOCAL MODE
      ENTITY Requisition
        ALL FIELDS WITH CORRESPONDING #( keys )
      RESULT DATA(lt_reqs)
      ENTITY Requisition BY \_Item
        FIELDS ( ItemUuid ) WITH CORRESPONDING #( keys )
      LINK DATA(lt_item_links).

    LOOP AT lt_reqs INTO DATA(ls_req).
      DATA(lv_item_count) = REDUCE i(
        INIT n = 0
        FOR ls_link IN lt_item_links WHERE ( source-%tky = ls_req-%tky )
        NEXT n = n + 1 ).

      DATA(ls_check) = zcl_pr_validator=>check_transition(
        iv_req_id         = ls_req-ReqId
        iv_current_status = ls_req-Status
        iv_action         = zcl_pr_validator=>co_action_submit
        iv_item_count     = lv_item_count
        iv_total_amount   = ls_req-TotalAmount
        iv_budget_limit   = ls_req-BudgetLimit
        iv_currency       = ls_req-CurrencyCode
        iv_cost_center    = ls_req-CostCenter ).

      IF ls_check-is_valid = abap_false.
        APPEND VALUE #( %tky = ls_req-%tky ) TO failed-requisition.
        APPEND VALUE #(
          %tky = ls_req-%tky
          %msg = NEW zcm_pr_messages(
            textid   = VALUE #( msgid = zcm_pr_messages=>co_msgid msgno = ls_check-msgno
                                attr1 = 'MV_ATTR1' attr2 = 'MV_ATTR2' attr3 = 'MV_ATTR3' attr4 = 'MV_ATTR4' )
            severity = if_abap_behv_message=>severity-error
            attr1    = ls_check-attr1
            attr2    = ls_check-attr2
            attr3    = ls_check-attr3
            attr4    = ls_check-attr4 ) ) TO reported-requisition.
        CONTINUE.
      ENDIF.

      MODIFY ENTITIES OF zi_purchasereqtp IN LOCAL MODE
        ENTITY Requisition
          UPDATE FIELDS ( Status )
          WITH VALUE #( (
            %tky   = ls_req-%tky
            Status = zcl_pr_validator=>co_status_pending ) ).

      APPEND VALUE #(
        %tky = ls_req-%tky
        %msg = NEW zcm_pr_messages(
          textid   = zcm_pr_messages=>submitted_for_approval
          severity = if_abap_behv_message=>severity-success
          attr1    = ls_req-ReqId
          attr2    = ls_req-Approver ) ) TO reported-requisition.
    ENDLOOP.

    READ ENTITIES OF zi_purchasereqtp IN LOCAL MODE
      ENTITY Requisition
        ALL FIELDS WITH CORRESPONDING #( keys )
      RESULT DATA(lt_updated).

    result = VALUE #( FOR ls_upd IN lt_updated ( %tky = ls_upd-%tky %param = ls_upd ) ).
  ENDMETHOD.

  METHOD approve.
    DATA lv_now TYPE timestampl.
    GET TIME STAMP FIELD lv_now.
    DATA(lv_actor) = cl_abap_context_info=>get_user_technical_name( ).

    READ ENTITIES OF zi_purchasereqtp IN LOCAL MODE
      ENTITY Requisition
        ALL FIELDS WITH CORRESPONDING #( keys )
      RESULT DATA(lt_reqs)
      ENTITY Requisition BY \_Item
        FIELDS ( ItemUuid ) WITH CORRESPONDING #( keys )
      LINK DATA(lt_item_links).

    LOOP AT lt_reqs INTO DATA(ls_req).
      DATA(ls_input) = keys[ KEY id %tky = ls_req-%tky ].
      DATA(lv_note)  = ls_input-%param-decision_note.

      DATA(lv_item_count) = REDUCE i(
        INIT n = 0
        FOR ls_link IN lt_item_links WHERE ( source-%tky = ls_req-%tky )
        NEXT n = n + 1 ).

      DATA(ls_check) = zcl_pr_validator=>check_transition(
        iv_req_id         = ls_req-ReqId
        iv_current_status = ls_req-Status
        iv_action         = zcl_pr_validator=>co_action_approve
        iv_item_count     = lv_item_count
        iv_total_amount   = ls_req-TotalAmount
        iv_budget_limit   = ls_req-BudgetLimit
        iv_currency       = ls_req-CurrencyCode
        iv_cost_center    = ls_req-CostCenter
        iv_decision_note  = lv_note ).

      IF ls_check-is_valid = abap_false.
        APPEND VALUE #( %tky = ls_req-%tky ) TO failed-requisition.
        APPEND VALUE #(
          %tky = ls_req-%tky
          %msg = NEW zcm_pr_messages(
            textid   = VALUE #( msgid = zcm_pr_messages=>co_msgid msgno = ls_check-msgno
                                attr1 = 'MV_ATTR1' attr2 = 'MV_ATTR2' attr3 = 'MV_ATTR3' attr4 = 'MV_ATTR4' )
            severity = if_abap_behv_message=>severity-error
            attr1    = ls_check-attr1
            attr2    = ls_check-attr2
            attr3    = ls_check-attr3
            attr4    = ls_check-attr4 ) ) TO reported-requisition.
        CONTINUE.
      ENDIF.

      DATA(lv_approver) = COND zpr_de_user(
        WHEN ls_req-Approver IS NOT INITIAL THEN ls_req-Approver
        ELSE lv_actor ).

      MODIFY ENTITIES OF zi_purchasereqtp IN LOCAL MODE
        ENTITY Requisition
          UPDATE FIELDS ( Status Approver DecisionNote DecidedAt )
          WITH VALUE #( (
            %tky         = ls_req-%tky
            Status       = zcl_pr_validator=>co_status_approved
            Approver     = lv_approver
            DecisionNote = lv_note
            DecidedAt    = lv_now ) ).

      APPEND VALUE #(
        %tky = ls_req-%tky
        %msg = NEW zcm_pr_messages(
          textid   = zcm_pr_messages=>decision_recorded
          severity = if_abap_behv_message=>severity-success
          attr1    = ls_req-ReqId
          attr2    = 'approved' ) ) TO reported-requisition.
    ENDLOOP.

    READ ENTITIES OF zi_purchasereqtp IN LOCAL MODE
      ENTITY Requisition
        ALL FIELDS WITH CORRESPONDING #( keys )
      RESULT DATA(lt_updated).

    result = VALUE #( FOR ls_upd IN lt_updated ( %tky = ls_upd-%tky %param = ls_upd ) ).
  ENDMETHOD.

  METHOD reject.
    DATA lv_now TYPE timestampl.
    GET TIME STAMP FIELD lv_now.
    DATA(lv_actor) = cl_abap_context_info=>get_user_technical_name( ).

    READ ENTITIES OF zi_purchasereqtp IN LOCAL MODE
      ENTITY Requisition
        ALL FIELDS WITH CORRESPONDING #( keys )
      RESULT DATA(lt_reqs)
      ENTITY Requisition BY \_Item
        FIELDS ( ItemUuid ) WITH CORRESPONDING #( keys )
      LINK DATA(lt_item_links).

    LOOP AT lt_reqs INTO DATA(ls_req).
      DATA(ls_input) = keys[ KEY id %tky = ls_req-%tky ].
      DATA(lv_note)  = ls_input-%param-decision_note.

      DATA(lv_item_count) = REDUCE i(
        INIT n = 0
        FOR ls_link IN lt_item_links WHERE ( source-%tky = ls_req-%tky )
        NEXT n = n + 1 ).

      DATA(ls_check) = zcl_pr_validator=>check_transition(
        iv_req_id         = ls_req-ReqId
        iv_current_status = ls_req-Status
        iv_action         = zcl_pr_validator=>co_action_reject
        iv_item_count     = lv_item_count
        iv_total_amount   = ls_req-TotalAmount
        iv_budget_limit   = ls_req-BudgetLimit
        iv_currency       = ls_req-CurrencyCode
        iv_cost_center    = ls_req-CostCenter
        iv_decision_note  = lv_note ).

      IF ls_check-is_valid = abap_false.
        APPEND VALUE #( %tky = ls_req-%tky ) TO failed-requisition.
        APPEND VALUE #(
          %tky = ls_req-%tky
          %msg = NEW zcm_pr_messages(
            textid   = VALUE #( msgid = zcm_pr_messages=>co_msgid msgno = ls_check-msgno
                                attr1 = 'MV_ATTR1' attr2 = 'MV_ATTR2' attr3 = 'MV_ATTR3' attr4 = 'MV_ATTR4' )
            severity = if_abap_behv_message=>severity-error
            attr1    = ls_check-attr1
            attr2    = ls_check-attr2
            attr3    = ls_check-attr3
            attr4    = ls_check-attr4 ) ) TO reported-requisition.
        CONTINUE.
      ENDIF.

      DATA(lv_approver) = COND zpr_de_user(
        WHEN ls_req-Approver IS NOT INITIAL THEN ls_req-Approver
        ELSE lv_actor ).

      MODIFY ENTITIES OF zi_purchasereqtp IN LOCAL MODE
        ENTITY Requisition
          UPDATE FIELDS ( Status Approver DecisionNote DecidedAt )
          WITH VALUE #( (
            %tky         = ls_req-%tky
            Status       = zcl_pr_validator=>co_status_rejected
            Approver     = lv_approver
            DecisionNote = lv_note
            DecidedAt    = lv_now ) ).

      APPEND VALUE #(
        %tky = ls_req-%tky
        %msg = NEW zcm_pr_messages(
          textid   = zcm_pr_messages=>decision_recorded
          severity = if_abap_behv_message=>severity-information
          attr1    = ls_req-ReqId
          attr2    = 'rejected' ) ) TO reported-requisition.
    ENDLOOP.

    READ ENTITIES OF zi_purchasereqtp IN LOCAL MODE
      ENTITY Requisition
        ALL FIELDS WITH CORRESPONDING #( keys )
      RESULT DATA(lt_updated).

    result = VALUE #( FOR ls_upd IN lt_updated ( %tky = ls_upd-%tky %param = ls_upd ) ).
  ENDMETHOD.

  METHOD recalculateTotal.
    READ ENTITIES OF zi_purchasereqtp IN LOCAL MODE
      ENTITY Requisition
        FIELDS ( ReqUuid CurrencyCode ) WITH CORRESPONDING #( keys )
      RESULT DATA(lt_reqs)
      ENTITY Requisition BY \_Item
        FIELDS ( ReqUuid NetAmount ) WITH CORRESPONDING #( keys )
      RESULT DATA(lt_items).

    DATA lt_updates TYPE TABLE FOR UPDATE zi_purchasereqtp.

    LOOP AT lt_reqs INTO DATA(ls_req).
      DATA lt_amounts TYPE zcl_pr_validator=>tt_amounts.
      CLEAR lt_amounts.

      LOOP AT lt_items INTO DATA(ls_item) WHERE ReqUuid = ls_req-ReqUuid AND %is_draft = ls_req-%is_draft.
        APPEND ls_item-NetAmount TO lt_amounts.
      ENDLOOP.

      APPEND VALUE #(
        %tky        = ls_req-%tky
        TotalAmount = zcl_pr_validator=>calculate_header_total( lt_amounts )
      ) TO lt_updates.
    ENDLOOP.

    IF lt_updates IS NOT INITIAL.
      MODIFY ENTITIES OF zi_purchasereqtp IN LOCAL MODE
        ENTITY Requisition
          UPDATE FIELDS ( TotalAmount )
          WITH lt_updates.
    ENDIF.
  ENDMETHOD.

  METHOD setInitialValues.
    READ ENTITIES OF zi_purchasereqtp IN LOCAL MODE
      ENTITY Requisition
        FIELDS ( Status Requester CurrencyCode )
        WITH CORRESPONDING #( keys )
      RESULT DATA(lt_reqs).

    DATA(lv_user) = cl_abap_context_info=>get_user_technical_name( ).
    DATA lt_updates TYPE TABLE FOR UPDATE zi_purchasereqtp.

    LOOP AT lt_reqs INTO DATA(ls_req).
      APPEND VALUE #(
        %tky         = ls_req-%tky
        Status       = COND #( WHEN ls_req-Status IS INITIAL THEN zcl_pr_validator=>co_status_open ELSE ls_req-Status )
        Requester    = COND #( WHEN ls_req-Requester IS INITIAL THEN lv_user ELSE ls_req-Requester )
        CurrencyCode = COND #( WHEN ls_req-CurrencyCode IS INITIAL THEN 'EUR' ELSE ls_req-CurrencyCode )
      ) TO lt_updates.
    ENDLOOP.

    IF lt_updates IS NOT INITIAL.
      MODIFY ENTITIES OF zi_purchasereqtp IN LOCAL MODE
        ENTITY Requisition
          UPDATE FIELDS ( Status Requester CurrencyCode )
          WITH lt_updates.
    ENDIF.
  ENDMETHOD.

  METHOD syncCostCenter.
    READ ENTITIES OF zi_purchasereqtp IN LOCAL MODE
      ENTITY Requisition
        FIELDS ( CostCenter CurrencyCode )
        WITH CORRESPONDING #( keys )
      RESULT DATA(lt_reqs).

    DELETE lt_reqs WHERE CostCenter IS INITIAL.
    IF lt_reqs IS INITIAL.
      RETURN.
    ENDIF.

    SELECT cost_center, budget_limit, currency_code, approver
      FROM zpr_cost_ctr
      FOR ALL ENTRIES IN @lt_reqs
      WHERE cost_center = @lt_reqs-CostCenter
      INTO TABLE @DATA(lt_cost_centers).

    DATA lt_updates TYPE TABLE FOR UPDATE zi_purchasereqtp.

    LOOP AT lt_reqs INTO DATA(ls_req).
      READ TABLE lt_cost_centers INTO DATA(ls_cc)
        WITH KEY cost_center = ls_req-CostCenter.
      IF sy-subrc = 0.
        APPEND VALUE #(
          %tky         = ls_req-%tky
          BudgetLimit  = ls_cc-budget_limit
          CurrencyCode = ls_cc-currency_code
          Approver     = ls_cc-approver
        ) TO lt_updates.
      ENDIF.
    ENDLOOP.

    IF lt_updates IS NOT INITIAL.
      MODIFY ENTITIES OF zi_purchasereqtp IN LOCAL MODE
        ENTITY Requisition
          UPDATE FIELDS ( BudgetLimit CurrencyCode Approver )
          WITH lt_updates.
    ENDIF.
  ENDMETHOD.

  METHOD assignReqId.
    READ ENTITIES OF zi_purchasereqtp IN LOCAL MODE
      ENTITY Requisition
        FIELDS ( ReqId )
        WITH CORRESPONDING #( keys )
      RESULT DATA(lt_reqs).

    DELETE lt_reqs WHERE ReqId IS NOT INITIAL.
    IF lt_reqs IS INITIAL.
      RETURN.
    ENDIF.

    SELECT MAX( req_id ) FROM zpr_req_hdr INTO @DATA(lv_max_id).

    DATA lv_next TYPE i VALUE 100.
    IF lv_max_id IS NOT INITIAL AND strlen( lv_max_id ) >= 9.
      lv_next = CONV i( lv_max_id+3(6) ).
    ENDIF.

    DATA lt_updates TYPE TABLE FOR UPDATE zi_purchasereqtp.
    LOOP AT lt_reqs INTO DATA(ls_req).
      lv_next = lv_next + 1.
      APPEND VALUE #(
        %tky  = ls_req-%tky
        ReqId = zcl_pr_validator=>format_req_id( lv_next )
      ) TO lt_updates.
    ENDLOOP.

    MODIFY ENTITIES OF zi_purchasereqtp IN LOCAL MODE
      ENTITY Requisition
        UPDATE FIELDS ( ReqId )
        WITH lt_updates.
  ENDMETHOD.

  METHOD validateHeader.
    READ ENTITIES OF zi_purchasereqtp IN LOCAL MODE
      ENTITY Requisition
        FIELDS ( Description CostCenter )
        WITH CORRESPONDING #( keys )
      RESULT DATA(lt_reqs).

    IF lt_reqs IS INITIAL.
      RETURN.
    ENDIF.

    SELECT cost_center
      FROM zpr_cost_ctr
      FOR ALL ENTRIES IN @lt_reqs
      WHERE cost_center = @lt_reqs-CostCenter
      INTO TABLE @DATA(lt_valid_cc).

    LOOP AT lt_reqs INTO DATA(ls_req).
      APPEND VALUE #( %tky = ls_req-%tky %state_area = co_area_header ) TO reported-requisition.

      DATA(lv_desc_trimmed) = condense( CONV string( ls_req-Description ) ).
      IF lv_desc_trimmed IS INITIAL.
        APPEND VALUE #( %tky = ls_req-%tky ) TO failed-requisition.
        APPEND VALUE #(
          %tky                 = ls_req-%tky
          %state_area          = co_area_header
          %element-Description = if_abap_behv=>mk-on
          %msg                 = NEW zcm_pr_messages( textid = zcm_pr_messages=>description_required )
        ) TO reported-requisition.
      ENDIF.

      IF ls_req-CostCenter IS INITIAL
         OR NOT line_exists( lt_valid_cc[ cost_center = ls_req-CostCenter ] ).
        APPEND VALUE #( %tky = ls_req-%tky ) TO failed-requisition.
        APPEND VALUE #(
          %tky                = ls_req-%tky
          %state_area         = co_area_header
          %element-CostCenter = if_abap_behv=>mk-on
          %msg                = NEW zcm_pr_messages(
            textid = zcm_pr_messages=>invalid_cost_center
            attr1  = ls_req-CostCenter )
        ) TO reported-requisition.
      ENDIF.
    ENDLOOP.
  ENDMETHOD.

  METHOD validateBudget.
    READ ENTITIES OF zi_purchasereqtp IN LOCAL MODE
      ENTITY Requisition
        FIELDS ( ReqId CostCenter TotalAmount BudgetLimit CurrencyCode Status )
        WITH CORRESPONDING #( keys )
      RESULT DATA(lt_reqs)
      ENTITY Requisition BY \_Item
        FIELDS ( ItemUuid ) WITH CORRESPONDING #( keys )
      LINK DATA(lt_item_links).

    LOOP AT lt_reqs INTO DATA(ls_req).
      APPEND VALUE #( %tky = ls_req-%tky %state_area = co_area_budget ) TO reported-requisition.

      DATA(ls_budget) = zcl_pr_validator=>check_budget(
        iv_total_amount = ls_req-TotalAmount
        iv_budget_limit = ls_req-BudgetLimit
        iv_currency     = ls_req-CurrencyCode
        iv_cost_center  = ls_req-CostCenter ).

      IF ls_budget-is_valid = abap_false.
        APPEND VALUE #( %tky = ls_req-%tky ) TO failed-requisition.
        APPEND VALUE #(
          %tky                 = ls_req-%tky
          %state_area          = co_area_budget
          %element-TotalAmount = if_abap_behv=>mk-on
          %msg                 = NEW zcm_pr_messages(
            textid = zcm_pr_messages=>budget_exceeded
            attr1  = ls_budget-attr1
            attr2  = ls_budget-attr2
            attr3  = ls_budget-attr3
            attr4  = ls_budget-attr4 )
        ) TO reported-requisition.
      ENDIF.

      IF ls_req-Status = zcl_pr_validator=>co_status_pending
         OR ls_req-Status = zcl_pr_validator=>co_status_approved.
        DATA(lv_items) = REDUCE i(
          INIT n = 0
          FOR ls_link IN lt_item_links WHERE ( source-%tky = ls_req-%tky )
          NEXT n = n + 1 ).

        IF lv_items <= 0.
          APPEND VALUE #( %tky = ls_req-%tky ) TO failed-requisition.
          APPEND VALUE #(
            %tky        = ls_req-%tky
            %state_area = co_area_budget
            %msg        = NEW zcm_pr_messages(
              textid = zcm_pr_messages=>items_required
              attr1  = ls_req-ReqId )
          ) TO reported-requisition.
        ENDIF.
      ENDIF.
    ENDLOOP.
  ENDMETHOD.

  METHOD validateStatus.
    READ ENTITIES OF zi_purchasereqtp IN LOCAL MODE
      ENTITY Requisition
        FIELDS ( ReqId Status )
        WITH CORRESPONDING #( keys )
      RESULT DATA(lt_reqs).

    LOOP AT lt_reqs INTO DATA(ls_req).
      APPEND VALUE #( %tky = ls_req-%tky %state_area = co_area_status ) TO reported-requisition.

      DATA(ls_status) = zcl_pr_validator=>check_status(
        iv_req_id = ls_req-ReqId
        iv_status = ls_req-Status ).

      IF ls_status-is_valid = abap_false.
        APPEND VALUE #( %tky = ls_req-%tky ) TO failed-requisition.
        APPEND VALUE #(
          %tky            = ls_req-%tky
          %state_area     = co_area_status
          %element-Status = if_abap_behv=>mk-on
          %msg            = NEW zcm_pr_messages(
            textid = zcm_pr_messages=>unknown_status
            attr1  = ls_status-attr1
            attr2  = ls_status-attr2 )
        ) TO reported-requisition.
      ENDIF.
    ENDLOOP.
  ENDMETHOD.
ENDCLASS.


CLASS lhc_item DEFINITION INHERITING FROM cl_abap_behavior_handler.
  PRIVATE SECTION.
    CONSTANTS:
      co_area_item_qty  TYPE string VALUE 'VALIDATE_ITEM_QTY',
      co_area_item_date TYPE string VALUE 'VALIDATE_ITEM_DATE'.

    METHODS get_instance_features FOR INSTANCE FEATURES
      IMPORTING keys REQUEST requested_features FOR Item RESULT result.

    METHODS setItemDefaults FOR DETERMINE ON MODIFY
      IMPORTING keys FOR Item~setItemDefaults.

    METHODS calculateAmounts FOR DETERMINE ON MODIFY
      IMPORTING keys FOR Item~calculateAmounts.

    METHODS validateQuantityAndPrice FOR VALIDATE ON SAVE
      IMPORTING keys FOR Item~validateQuantityAndPrice.

    METHODS validateDeliveryDate FOR VALIDATE ON SAVE
      IMPORTING keys FOR Item~validateDeliveryDate.
ENDCLASS.


CLASS lhc_item IMPLEMENTATION.
  METHOD get_instance_features.
    READ ENTITIES OF zi_purchasereqtp IN LOCAL MODE
      ENTITY Item
        FIELDS ( ReqUuid ) WITH CORRESPONDING #( keys )
      RESULT DATA(lt_items)
      ENTITY Item BY \_Requisition
        FIELDS ( ReqUuid Status ) WITH CORRESPONDING #( keys )
      RESULT DATA(lt_parents).

    LOOP AT lt_items INTO DATA(ls_item).
      DATA(lv_status) = VALUE zpr_de_status(
        lt_parents[ ReqUuid = ls_item-ReqUuid %is_draft = ls_item-%is_draft ]-Status OPTIONAL ).
      DATA(ls_perm) = zcl_pr_validator=>get_permissions( lv_status ).

      DATA(lv_fc) = COND #(
        WHEN ls_perm-can_edit = abap_true
        THEN if_abap_behv=>fc-o-enabled
        ELSE if_abap_behv=>fc-o-disabled ).

      APPEND VALUE #(
        %tky    = ls_item-%tky
        %update = lv_fc
        %delete = lv_fc
      ) TO result.
    ENDLOOP.
  ENDMETHOD.

  METHOD setItemDefaults.
    READ ENTITIES OF zi_purchasereqtp IN LOCAL MODE
      ENTITY Item
        FIELDS ( ReqUuid ItemNo CurrencyCode ) WITH CORRESPONDING #( keys )
      RESULT DATA(lt_new_items)
      ENTITY Item BY \_Requisition
        FIELDS ( ReqUuid CurrencyCode ) WITH CORRESPONDING #( keys )
      RESULT DATA(lt_headers).

    IF lt_headers IS INITIAL.
      RETURN.
    ENDIF.

    READ ENTITIES OF zi_purchasereqtp IN LOCAL MODE
      ENTITY Requisition BY \_Item
        FIELDS ( ReqUuid ItemUuid ItemNo )
        WITH CORRESPONDING #( lt_headers )
      RESULT DATA(lt_all_items).

    DATA lt_updates TYPE TABLE FOR UPDATE zi_purchasereqitemtp.

    LOOP AT lt_headers INTO DATA(ls_hdr).
      DATA lv_max_no TYPE zpr_de_item_no VALUE '0000'.
      LOOP AT lt_all_items INTO DATA(ls_existing)
        WHERE ReqUuid = ls_hdr-ReqUuid AND %is_draft = ls_hdr-%is_draft.
        IF ls_existing-ItemNo > lv_max_no.
          lv_max_no = ls_existing-ItemNo.
        ENDIF.
      ENDLOOP.

      LOOP AT lt_new_items INTO DATA(ls_new)
        WHERE ReqUuid = ls_hdr-ReqUuid AND %is_draft = ls_hdr-%is_draft.
        DATA(lv_item_no) = ls_new-ItemNo.
        IF lv_item_no IS INITIAL.
          lv_max_no  = zcl_pr_validator=>next_item_number( lv_max_no ).
          lv_item_no = lv_max_no.
        ENDIF.

        APPEND VALUE #(
          %tky         = ls_new-%tky
          ItemNo       = lv_item_no
          CurrencyCode = COND #( WHEN ls_new-CurrencyCode IS INITIAL THEN ls_hdr-CurrencyCode ELSE ls_new-CurrencyCode )
        ) TO lt_updates.
      ENDLOOP.
    ENDLOOP.

    IF lt_updates IS NOT INITIAL.
      MODIFY ENTITIES OF zi_purchasereqtp IN LOCAL MODE
        ENTITY Item
          UPDATE FIELDS ( ItemNo CurrencyCode )
          WITH lt_updates.
    ENDIF.
  ENDMETHOD.

  METHOD calculateAmounts.
    READ ENTITIES OF zi_purchasereqtp IN LOCAL MODE
      ENTITY Item
        FIELDS ( ReqUuid Quantity UnitPrice ) WITH CORRESPONDING #( keys )
      RESULT DATA(lt_items)
      ENTITY Item BY \_Requisition
        FIELDS ( ReqUuid ) WITH CORRESPONDING #( keys )
      RESULT DATA(lt_headers).

    DATA lt_item_updates TYPE TABLE FOR UPDATE zi_purchasereqitemtp.

    LOOP AT lt_items INTO DATA(ls_item).
      APPEND VALUE #(
        %tky      = ls_item-%tky
        NetAmount = zcl_pr_validator=>calculate_net_amount(
          iv_quantity   = ls_item-Quantity
          iv_unit_price = ls_item-UnitPrice )
      ) TO lt_item_updates.
    ENDLOOP.

    IF lt_item_updates IS NOT INITIAL.
      MODIFY ENTITIES OF zi_purchasereqtp IN LOCAL MODE
        ENTITY Item
          UPDATE FIELDS ( NetAmount )
          WITH lt_item_updates.
    ENDIF.

    IF lt_headers IS NOT INITIAL.
      MODIFY ENTITIES OF zi_purchasereqtp IN LOCAL MODE
        ENTITY Requisition
          EXECUTE recalculateTotal
          FROM CORRESPONDING #( lt_headers ).
    ENDIF.
  ENDMETHOD.

  METHOD validateQuantityAndPrice.
    READ ENTITIES OF zi_purchasereqtp IN LOCAL MODE
      ENTITY Item
        FIELDS ( ReqUuid ItemNo Quantity UnitPrice )
        WITH CORRESPONDING #( keys )
      RESULT DATA(lt_items).

    LOOP AT lt_items INTO DATA(ls_item).
      APPEND VALUE #(
        %tky        = ls_item-%tky
        %state_area = co_area_item_qty
        %path       = VALUE #( requisition-%is_draft = ls_item-%is_draft
                               requisition-ReqUuid   = ls_item-ReqUuid )
      ) TO reported-item.

      DATA(ls_qty) = zcl_pr_validator=>check_quantity(
        iv_item_no  = ls_item-ItemNo
        iv_quantity = ls_item-Quantity ).

      IF ls_qty-is_valid = abap_false.
        APPEND VALUE #( %tky = ls_item-%tky ) TO failed-item.
        APPEND VALUE #(
          %tky              = ls_item-%tky
          %state_area       = co_area_item_qty
          %element-Quantity = if_abap_behv=>mk-on
          %path             = VALUE #( requisition-%is_draft = ls_item-%is_draft
                                       requisition-ReqUuid   = ls_item-ReqUuid )
          %msg              = NEW zcm_pr_messages(
            textid = zcm_pr_messages=>invalid_quantity
            attr1  = ls_qty-attr1 )
        ) TO reported-item.
      ENDIF.

      DATA(ls_price) = zcl_pr_validator=>check_unit_price(
        iv_item_no    = ls_item-ItemNo
        iv_unit_price = ls_item-UnitPrice ).

      IF ls_price-is_valid = abap_false.
        APPEND VALUE #( %tky = ls_item-%tky ) TO failed-item.
        APPEND VALUE #(
          %tky               = ls_item-%tky
          %state_area        = co_area_item_qty
          %element-UnitPrice = if_abap_behv=>mk-on
          %path              = VALUE #( requisition-%is_draft = ls_item-%is_draft
                                        requisition-ReqUuid   = ls_item-ReqUuid )
          %msg               = NEW zcm_pr_messages(
            textid = zcm_pr_messages=>invalid_unit_price
            attr1  = ls_price-attr1 )
        ) TO reported-item.
      ENDIF.
    ENDLOOP.
  ENDMETHOD.

  METHOD validateDeliveryDate.
    READ ENTITIES OF zi_purchasereqtp IN LOCAL MODE
      ENTITY Item
        FIELDS ( ReqUuid ItemNo DeliveryDate ) WITH CORRESPONDING #( keys )
      RESULT DATA(lt_items)
      ENTITY Item BY \_Requisition
        FIELDS ( ReqUuid Status ) WITH CORRESPONDING #( keys )
      RESULT DATA(lt_headers).

    DATA(lv_today) = cl_abap_context_info=>get_system_date( ).

    LOOP AT lt_items INTO DATA(ls_item).
      APPEND VALUE #(
        %tky        = ls_item-%tky
        %state_area = co_area_item_date
        %path       = VALUE #( requisition-%is_draft = ls_item-%is_draft
                               requisition-ReqUuid   = ls_item-ReqUuid )
      ) TO reported-item.

      DATA(lv_status) = VALUE zpr_de_status(
        lt_headers[ ReqUuid = ls_item-ReqUuid %is_draft = ls_item-%is_draft ]-Status OPTIONAL ).

      IF lv_status = zcl_pr_validator=>co_status_open OR lv_status IS INITIAL.
        DATA(ls_date) = zcl_pr_validator=>check_delivery_date(
          iv_item_no        = ls_item-ItemNo
          iv_delivery_date  = ls_item-DeliveryDate
          iv_reference_date = lv_today ).

        IF ls_date-is_valid = abap_false.
          APPEND VALUE #( %tky = ls_item-%tky ) TO failed-item.
          APPEND VALUE #(
            %tky                  = ls_item-%tky
            %state_area           = co_area_item_date
            %element-DeliveryDate = if_abap_behv=>mk-on
            %path                 = VALUE #( requisition-%is_draft = ls_item-%is_draft
                                             requisition-ReqUuid   = ls_item-ReqUuid )
            %msg                  = NEW zcm_pr_messages(
              textid = zcm_pr_messages=>past_delivery_date
              attr1  = ls_date-attr1
              attr2  = ls_date-attr2
              attr3  = ls_date-attr3 )
          ) TO reported-item.
        ENDIF.
      ENDIF.
    ENDLOOP.
  ENDMETHOD.
ENDCLASS.
