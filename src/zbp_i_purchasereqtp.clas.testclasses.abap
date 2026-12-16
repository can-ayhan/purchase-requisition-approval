*"* use this source file for your ABAP unit test classes
CLASS ltc_purchasereq_rap DEFINITION FINAL
  FOR TESTING
  DURATION SHORT
  RISK LEVEL HARMLESS.

  PRIVATE SECTION.
    CLASS-DATA go_sql_env TYPE REF TO if_osql_test_environment.

    CLASS-METHODS class_setup.
    CLASS-METHODS class_teardown.
    METHODS setup.
    METHODS teardown.

    METHODS create_and_roll_up_totals     FOR TESTING.
    METHODS block_over_budget_on_save     FOR TESTING.
    METHODS block_zero_quantity_on_save   FOR TESTING.
    METHODS submit_and_approve_requisition FOR TESTING.
    METHODS reject_requires_note_then_sets FOR TESTING.
ENDCLASS.


CLASS ltc_purchasereq_rap IMPLEMENTATION.
  METHOD class_setup.
    go_sql_env = cl_osql_test_environment=>create(
      i_dependency_list = VALUE #(
        ( 'ZPR_COST_CTR' )
        ( 'ZPR_REQ_HDR' )
        ( 'ZPR_REQ_ITM' )
        ( 'ZPR_REQ_HDR_D' )
        ( 'ZPR_REQ_ITM_D' ) ) ).
  ENDMETHOD.

  METHOD class_teardown.
    go_sql_env->destroy( ).
  ENDMETHOD.

  METHOD setup.
    go_sql_env->clear_doubles( ).

    DATA lt_cost_centers TYPE STANDARD TABLE OF zpr_cost_ctr WITH EMPTY KEY.
    lt_cost_centers = VALUE #(
      ( cost_center   = 'CC-1000'
        name          = 'Platform Engineering'
        department    = 'Engineering'
        budget_limit  = '25000.00'
        currency_code = 'EUR'
        approver      = 'M.KOWALSKI' )
      ( cost_center   = 'CC-2000'
        name          = 'Quality Laboratory'
        department    = 'Operations'
        budget_limit  = '5000.00'
        currency_code = 'EUR'
        approver      = 'A.NOWAK' ) ).

    go_sql_env->insert_test_data( i_data = lt_cost_centers ).
  ENDMETHOD.

  METHOD teardown.
    ROLLBACK ENTITIES.
  ENDMETHOD.

  METHOD create_and_roll_up_totals.
    DATA(lv_delivery) = cl_abap_context_info=>get_system_date( ) + 14.

    MODIFY ENTITIES OF zi_purchasereqtp
      ENTITY Requisition
        CREATE FIELDS ( Description CostCenter CurrencyCode )
        WITH VALUE #( (
          %cid         = 'REQ1'
          Description  = 'Build server replacement'
          CostCenter   = 'CC-1000'
          CurrencyCode = 'EUR' ) )
        CREATE BY \_Item
          FIELDS ( Material ItemText Plant Quantity Uom UnitPrice DeliveryDate )
          WITH VALUE #( (
            %cid_ref = 'REQ1'
            %target  = VALUE #(
              ( %cid         = 'ITM1'
                Material     = 'SRV-R660'
                ItemText     = 'Rack server 64GB RAM'
                Plant        = '1000'
                Quantity     = '2'
                Uom          = 'PC'
                UnitPrice    = '4200.00'
                DeliveryDate = lv_delivery )
              ( %cid         = 'ITM2'
                Material     = 'NET-SFP28'
                ItemText     = '25GbE SFP28 transceiver'
                Plant        = '1000'
                Quantity     = '4'
                Uom          = 'PC'
                UnitPrice    = '150.00'
                DeliveryDate = lv_delivery ) ) ) )
      MAPPED DATA(ls_mapped)
      FAILED DATA(ls_failed)
      REPORTED DATA(ls_reported).

    cl_abap_unit_assert=>assert_initial( ls_failed-requisition ).
    cl_abap_unit_assert=>assert_initial( ls_failed-item ).

    COMMIT ENTITIES
      RESPONSE OF zi_purchasereqtp
      FAILED DATA(ls_commit_failed)
      REPORTED DATA(ls_commit_reported).

    cl_abap_unit_assert=>assert_initial( ls_commit_failed-requisition ).

    DATA(lv_uuid) = ls_mapped-requisition[ 1 ]-ReqUuid.

    READ ENTITIES OF zi_purchasereqtp
      ENTITY Requisition
        ALL FIELDS WITH VALUE #( ( ReqUuid = lv_uuid ) )
      RESULT DATA(lt_reqs).

    cl_abap_unit_assert=>assert_equals( exp = 1 act = lines( lt_reqs ) ).
    cl_abap_unit_assert=>assert_equals( exp = CONV zpr_de_amount( '9000.00' ) act = lt_reqs[ 1 ]-TotalAmount ).
    cl_abap_unit_assert=>assert_equals( exp = CONV zpr_de_amount( '25000.00' ) act = lt_reqs[ 1 ]-BudgetLimit ).
    cl_abap_unit_assert=>assert_equals( exp = zcl_pr_validator=>co_status_open act = lt_reqs[ 1 ]-Status ).
  ENDMETHOD.

  METHOD block_over_budget_on_save.
    DATA(lv_delivery) = cl_abap_context_info=>get_system_date( ) + 10.

    MODIFY ENTITIES OF zi_purchasereqtp
      ENTITY Requisition
        CREATE FIELDS ( Description CostCenter CurrencyCode )
        WITH VALUE #( (
          %cid         = 'REQ_OVER'
          Description  = 'Spectrometer calibration bench'
          CostCenter   = 'CC-2000'
          CurrencyCode = 'EUR' ) )
        CREATE BY \_Item
          FIELDS ( Material ItemText Plant Quantity Uom UnitPrice DeliveryDate )
          WITH VALUE #( (
            %cid_ref = 'REQ_OVER'
            %target  = VALUE #( (
              %cid         = 'ITM_OVER'
              Material     = 'LAB-SPEC01'
              ItemText     = 'Optical bench unit'
              Plant        = '1000'
              Quantity     = '1'
              Uom          = 'PC'
              UnitPrice    = '6800.00'
              DeliveryDate = lv_delivery ) ) ) )
      FAILED DATA(ls_failed).

    cl_abap_unit_assert=>assert_initial( ls_failed-requisition ).

    COMMIT ENTITIES
      RESPONSE OF zi_purchasereqtp
      FAILED DATA(ls_commit_failed)
      REPORTED DATA(ls_commit_reported).

    cl_abap_unit_assert=>assert_not_initial( ls_commit_failed-requisition ).
  ENDMETHOD.

  METHOD block_zero_quantity_on_save.
    DATA(lv_delivery) = cl_abap_context_info=>get_system_date( ) + 10.

    MODIFY ENTITIES OF zi_purchasereqtp
      ENTITY Requisition
        CREATE FIELDS ( Description CostCenter CurrencyCode )
        WITH VALUE #( (
          %cid         = 'REQ_QTY'
          Description  = 'Test consumables'
          CostCenter   = 'CC-2000'
          CurrencyCode = 'EUR' ) )
        CREATE BY \_Item
          FIELDS ( Material ItemText Plant Quantity Uom UnitPrice DeliveryDate )
          WITH VALUE #( (
            %cid_ref = 'REQ_QTY'
            %target  = VALUE #( (
              %cid         = 'ITM_ZERO'
              Material     = 'CON-GLOVE'
              ItemText     = 'Nitrile gloves box'
              Plant        = '1000'
              Quantity     = '0'
              Uom          = 'BOX'
              UnitPrice    = '25.00'
              DeliveryDate = lv_delivery ) ) ) )
      MAPPED DATA(ls_mapped).

    COMMIT ENTITIES
      RESPONSE OF zi_purchasereqtp
      FAILED DATA(ls_commit_failed)
      REPORTED DATA(ls_commit_reported).

    cl_abap_unit_assert=>assert_not_initial( ls_commit_failed-item ).
  ENDMETHOD.

  METHOD submit_and_approve_requisition.
    DATA(lv_delivery) = cl_abap_context_info=>get_system_date( ) + 21.

    MODIFY ENTITIES OF zi_purchasereqtp
      ENTITY Requisition
        CREATE FIELDS ( Description CostCenter CurrencyCode )
        WITH VALUE #( (
          %cid         = 'REQ_FLOW'
          Description  = 'Developer workstations'
          CostCenter   = 'CC-1000'
          CurrencyCode = 'EUR' ) )
        CREATE BY \_Item
          FIELDS ( Material ItemText Plant Quantity Uom UnitPrice DeliveryDate )
          WITH VALUE #( (
            %cid_ref = 'REQ_FLOW'
            %target  = VALUE #( (
              %cid         = 'ITM_WS'
              Material     = 'IT-LAP16'
              ItemText     = '16-inch Linux workstation'
              Plant        = '1000'
              Quantity     = '3'
              Uom          = 'PC'
              UnitPrice    = '2100.00'
              DeliveryDate = lv_delivery ) ) ) )
      MAPPED DATA(ls_mapped).

    COMMIT ENTITIES RESPONSE OF zi_purchasereqtp FAILED DATA(ls_save_fail).
    cl_abap_unit_assert=>assert_initial( ls_save_fail-requisition ).

    DATA(lv_uuid) = ls_mapped-requisition[ 1 ]-ReqUuid.

    MODIFY ENTITIES OF zi_purchasereqtp
      ENTITY Requisition
        EXECUTE submit
        FROM VALUE #( ( ReqUuid = lv_uuid ) )
      FAILED DATA(ls_sub_fail).

    cl_abap_unit_assert=>assert_initial( ls_sub_fail-requisition ).
    COMMIT ENTITIES RESPONSE OF zi_purchasereqtp FAILED ls_save_fail.

    MODIFY ENTITIES OF zi_purchasereqtp
      ENTITY Requisition
        EXECUTE approve
        FROM VALUE #( (
          ReqUuid = lv_uuid
          %param-decision_note = 'Approved for Q1 engineering hires' ) )
      FAILED DATA(ls_app_fail).

    cl_abap_unit_assert=>assert_initial( ls_app_fail-requisition ).
    COMMIT ENTITIES RESPONSE OF zi_purchasereqtp FAILED ls_save_fail.

    READ ENTITIES OF zi_purchasereqtp
      ENTITY Requisition
        FIELDS ( Status DecisionNote DecidedAt )
        WITH VALUE #( ( ReqUuid = lv_uuid ) )
      RESULT DATA(lt_after).

    cl_abap_unit_assert=>assert_equals( exp = zcl_pr_validator=>co_status_approved act = lt_after[ 1 ]-Status ).
    cl_abap_unit_assert=>assert_not_initial( lt_after[ 1 ]-DecidedAt ).
  ENDMETHOD.

  METHOD reject_requires_note_then_sets.
    DATA(lv_delivery) = cl_abap_context_info=>get_system_date( ) + 15.

    MODIFY ENTITIES OF zi_purchasereqtp
      ENTITY Requisition
        CREATE FIELDS ( Description CostCenter CurrencyCode )
        WITH VALUE #( (
          %cid         = 'REQ_REJ'
          Description  = 'Spare lab monitors'
          CostCenter   = 'CC-2000'
          CurrencyCode = 'EUR' ) )
        CREATE BY \_Item
          FIELDS ( Material ItemText Plant Quantity Uom UnitPrice DeliveryDate )
          WITH VALUE #( (
            %cid_ref = 'REQ_REJ'
            %target  = VALUE #( (
              %cid         = 'ITM_MON'
              Material     = 'IT-MON27'
              ItemText     = '27-inch 4K monitor'
              Plant        = '1000'
              Quantity     = '2'
              Uom          = 'PC'
              UnitPrice    = '480.00'
              DeliveryDate = lv_delivery ) ) ) )
      MAPPED DATA(ls_mapped).

    COMMIT ENTITIES RESPONSE OF zi_purchasereqtp FAILED DATA(ls_fail).
    DATA(lv_uuid) = ls_mapped-requisition[ 1 ]-ReqUuid.

    MODIFY ENTITIES OF zi_purchasereqtp
      ENTITY Requisition
        EXECUTE submit FROM VALUE #( ( ReqUuid = lv_uuid ) ).
    COMMIT ENTITIES RESPONSE OF zi_purchasereqtp FAILED ls_fail.

    MODIFY ENTITIES OF zi_purchasereqtp
      ENTITY Requisition
        EXECUTE reject
        FROM VALUE #( ( ReqUuid = lv_uuid %param-decision_note = '' ) )
      FAILED DATA(ls_empty_note_fail).

    cl_abap_unit_assert=>assert_not_initial( ls_empty_note_fail-requisition ).

    MODIFY ENTITIES OF zi_purchasereqtp
      ENTITY Requisition
        EXECUTE reject
        FROM VALUE #( (
          ReqUuid              = lv_uuid
          %param-decision_note = 'Reallocate monitors from room B2 first' ) )
      FAILED DATA(ls_valid_rej_fail).

    cl_abap_unit_assert=>assert_initial( ls_valid_rej_fail-requisition ).
    COMMIT ENTITIES RESPONSE OF zi_purchasereqtp FAILED ls_fail.

    READ ENTITIES OF zi_purchasereqtp
      ENTITY Requisition
        FIELDS ( Status DecisionNote )
        WITH VALUE #( ( ReqUuid = lv_uuid ) )
      RESULT DATA(lt_after).

    cl_abap_unit_assert=>assert_equals( exp = zcl_pr_validator=>co_status_rejected act = lt_after[ 1 ]-Status ).
  ENDMETHOD.
ENDCLASS.
