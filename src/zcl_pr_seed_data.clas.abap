CLASS zcl_pr_seed_data DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.
    INTERFACES if_oo_adt_classrun.
ENDCLASS.


CLASS zcl_pr_seed_data IMPLEMENTATION.
  METHOD if_oo_adt_classrun~main.
    DATA lv_now TYPE timestampl.
    GET TIME STAMP FIELD lv_now.

    DELETE FROM zpr_req_itm.
    DELETE FROM zpr_req_hdr.
    DELETE FROM zpr_req_itm_d.
    DELETE FROM zpr_req_hdr_d.
    DELETE FROM zpr_cost_ctr.

    DATA lt_cost_centers TYPE STANDARD TABLE OF zpr_cost_ctr WITH EMPTY KEY.
    lt_cost_centers = VALUE #(
      ( cost_center = 'CC-1000' name = 'Platform Engineering'   department = 'Engineering'
        budget_limit = '25000.00' currency_code = 'EUR' approver = 'M.KOWALSKI' )
      ( cost_center = 'CC-2000' name = 'Quality Laboratory'     department = 'Operations'
        budget_limit = '15000.00' currency_code = 'EUR' approver = 'A.NOWAK' )
      ( cost_center = 'CC-3100' name = 'Plant Maintenance'      department = 'Manufacturing'
        budget_limit = '40000.00' currency_code = 'EUR' approver = 'H.SCHMIDT' )
      ( cost_center = 'CC-4200' name = 'Network Infrastructure' department = 'IT'
        budget_limit = '30000.00' currency_code = 'EUR' approver = 'M.KOWALSKI' )
      ( cost_center = 'CC-5000' name = 'Warehouse Logistics'    department = 'Supply Chain'
        budget_limit = '12000.00' currency_code = 'EUR' approver = 'K.ZIELINSKA' ) ).

    INSERT zpr_cost_ctr FROM TABLE @lt_cost_centers.

    TRY.
        DATA(lv_req1) = cl_system_uuid=>create_uuid_x16_static( ).
        DATA(lv_req2) = cl_system_uuid=>create_uuid_x16_static( ).
        DATA(lv_req3) = cl_system_uuid=>create_uuid_x16_static( ).
        DATA(lv_req4) = cl_system_uuid=>create_uuid_x16_static( ).
        DATA(lv_req5) = cl_system_uuid=>create_uuid_x16_static( ).
        DATA(lv_req6) = cl_system_uuid=>create_uuid_x16_static( ).

        DATA lt_headers TYPE STANDARD TABLE OF zpr_req_hdr WITH EMPTY KEY.
        lt_headers = VALUE #(
          ( req_uuid = lv_req1 req_id = 'PR-000101' description = 'CI build server memory and NVMe upgrade'
            requester = 'T.AYHAN' cost_center = 'CC-1000' budget_limit = '25000.00' total_amount = '6480.00'
            currency_code = 'EUR' status = 'A' approver = 'M.KOWALSKI'
            decision_note = 'Approved under Q4 build infrastructure allocation.'
            decided_at = lv_now created_by = 'T.AYHAN' created_at = lv_now
            local_last_changed_by = 'M.KOWALSKI' local_last_changed_at = lv_now last_changed_at = lv_now )
          ( req_uuid = lv_req2 req_id = 'PR-000102' description = 'Torque sensor calibration fixtures - Line 2'
            requester = 'P.WISNIEWSKI' cost_center = 'CC-3100' budget_limit = '40000.00' total_amount = '18750.00'
            currency_code = 'EUR' status = 'P' approver = 'H.SCHMIDT'
            created_by = 'P.WISNIEWSKI' created_at = lv_now
            local_last_changed_by = 'P.WISNIEWSKI' local_last_changed_at = lv_now last_changed_at = lv_now )
          ( req_uuid = lv_req3 req_id = 'PR-000103' description = 'Core switch 25GbE optics and patch cabling'
            requester = 'T.AYHAN' cost_center = 'CC-4200' budget_limit = '30000.00' total_amount = '11320.00'
            currency_code = 'EUR' status = 'P' approver = 'M.KOWALSKI'
            created_by = 'T.AYHAN' created_at = lv_now
            local_last_changed_by = 'T.AYHAN' local_last_changed_at = lv_now last_changed_at = lv_now )
          ( req_uuid = lv_req4 req_id = 'PR-000104' description = 'Moisture analyzer and reference weights'
            requester = 'E.WOJCIK' cost_center = 'CC-2000' budget_limit = '15000.00' total_amount = '4890.00'
            currency_code = 'EUR' status = 'A' approver = 'A.NOWAK'
            decision_note = 'Required before ISO 17025 audit in November.'
            decided_at = lv_now created_by = 'E.WOJCIK' created_at = lv_now
            local_last_changed_by = 'A.NOWAK' local_last_changed_at = lv_now last_changed_at = lv_now )
          ( req_uuid = lv_req5 req_id = 'PR-000105' description = 'Handheld barcode terminals for receiving dock'
            requester = 'L.MAZUR' cost_center = 'CC-5000' budget_limit = '12000.00' total_amount = '8700.00'
            currency_code = 'EUR' status = 'R' approver = 'K.ZIELINSKA'
            decision_note = 'Four spare Zebra units available in Plant 1020; transfer those first.'
            decided_at = lv_now created_by = 'L.MAZUR' created_at = lv_now
            local_last_changed_by = 'K.ZIELINSKA' local_last_changed_at = lv_now last_changed_at = lv_now )
          ( req_uuid = lv_req6 req_id = 'PR-000106' description = 'Linux developer workstations (Q1 onboarding)'
            requester = 'T.AYHAN' cost_center = 'CC-1000' budget_limit = '25000.00' total_amount = '6960.00'
            currency_code = 'EUR' status = 'O' approver = 'M.KOWALSKI'
            created_by = 'T.AYHAN' created_at = lv_now
            local_last_changed_by = 'T.AYHAN' local_last_changed_at = lv_now last_changed_at = lv_now ) ).

        INSERT zpr_req_hdr FROM TABLE @lt_headers.

        DATA(lv_due) = cl_abap_context_info=>get_system_date( ) + 21.
        DATA lt_items TYPE STANDARD TABLE OF zpr_req_itm WITH EMPTY KEY.
        lt_items = VALUE #(
          ( item_uuid = cl_system_uuid=>create_uuid_x16_static( ) req_uuid = lv_req1 item_no = '0010'
            material = 'MEM-DDR5-64EC' item_text = '64GB DDR5 ECC Registered DIMM' plant = '1000'
            quantity = '12' uom = 'PC' unit_price = '340.00' net_amount = '4080.00'
            currency_code = 'EUR' delivery_date = lv_due local_last_changed_at = lv_now )
          ( item_uuid = cl_system_uuid=>create_uuid_x16_static( ) req_uuid = lv_req1 item_no = '0020'
            material = 'STO-NVME-384' item_text = '3.84TB Enterprise U.3 NVMe SSD' plant = '1000'
            quantity = '4' uom = 'PC' unit_price = '600.00' net_amount = '2400.00'
            currency_code = 'EUR' delivery_date = lv_due local_last_changed_at = lv_now )
          ( item_uuid = cl_system_uuid=>create_uuid_x16_static( ) req_uuid = lv_req2 item_no = '0010'
            material = 'MNT-TRQ-500N' item_text = 'Rotary torque transducer 500 Nm' plant = '1010'
            quantity = '3' uom = 'PC' unit_price = '4950.00' net_amount = '14850.00'
            currency_code = 'EUR' delivery_date = lv_due local_last_changed_at = lv_now )
          ( item_uuid = cl_system_uuid=>create_uuid_x16_static( ) req_uuid = lv_req2 item_no = '0020'
            material = 'MNT-FIX-AL20' item_text = 'Machined alignment bracket kit' plant = '1010'
            quantity = '3' uom = 'SET' unit_price = '1300.00' net_amount = '3900.00'
            currency_code = 'EUR' delivery_date = lv_due local_last_changed_at = lv_now )
          ( item_uuid = cl_system_uuid=>create_uuid_x16_static( ) req_uuid = lv_req3 item_no = '0010'
            material = 'NET-SW-48Y8C' item_text = '48-port 25GbE top-of-rack switch' plant = '1000'
            quantity = '1' uom = 'PC' unit_price = '8920.00' net_amount = '8920.00'
            currency_code = 'EUR' delivery_date = lv_due local_last_changed_at = lv_now )
          ( item_uuid = cl_system_uuid=>create_uuid_x16_static( ) req_uuid = lv_req3 item_no = '0020'
            material = 'NET-SFP28-SR' item_text = '25GBASE-SR SFP28 optical transceiver' plant = '1000'
            quantity = '16' uom = 'PC' unit_price = '150.00' net_amount = '2400.00'
            currency_code = 'EUR' delivery_date = lv_due local_last_changed_at = lv_now )
          ( item_uuid = cl_system_uuid=>create_uuid_x16_static( ) req_uuid = lv_req4 item_no = '0010'
            material = 'LAB-MA-200G' item_text = 'Halogen moisture analyzer 0.1 mg' plant = '1000'
            quantity = '1' uom = 'PC' unit_price = '4150.00' net_amount = '4150.00'
            currency_code = 'EUR' delivery_date = lv_due local_last_changed_at = lv_now )
          ( item_uuid = cl_system_uuid=>create_uuid_x16_static( ) req_uuid = lv_req4 item_no = '0020'
            material = 'LAB-WGT-E2' item_text = 'OIML E2 calibration weight set' plant = '1000'
            quantity = '1' uom = 'SET' unit_price = '740.00' net_amount = '740.00'
            currency_code = 'EUR' delivery_date = lv_due local_last_changed_at = lv_now )
          ( item_uuid = cl_system_uuid=>create_uuid_x16_static( ) req_uuid = lv_req5 item_no = '0010'
            material = 'LOG-SCN-TC58' item_text = 'Rugged mobile barcode scanner' plant = '1020'
            quantity = '6' uom = 'PC' unit_price = '1450.00' net_amount = '8700.00'
            currency_code = 'EUR' delivery_date = lv_due local_last_changed_at = lv_now )
          ( item_uuid = cl_system_uuid=>create_uuid_x16_static( ) req_uuid = lv_req6 item_no = '0010'
            material = 'IT-WS-P16G2' item_text = '16-inch mobile workstation 64GB' plant = '1000'
            quantity = '3' uom = 'PC' unit_price = '2120.00' net_amount = '6360.00'
            currency_code = 'EUR' delivery_date = lv_due local_last_changed_at = lv_now )
          ( item_uuid = cl_system_uuid=>create_uuid_x16_static( ) req_uuid = lv_req6 item_no = '0020'
            material = 'IT-DCK-TB4' item_text = 'Thunderbolt 4 workstation dock' plant = '1000'
            quantity = '3' uom = 'PC' unit_price = '200.00' net_amount = '600.00'
            currency_code = 'EUR' delivery_date = lv_due local_last_changed_at = lv_now ) ).

        INSERT zpr_req_itm FROM TABLE @lt_items.
        COMMIT WORK.

        out->write(
          |Seeded { lines( lt_cost_centers ) } cost centers, | &&
          |{ lines( lt_headers ) } purchase requisitions, and { lines( lt_items ) } line items.| ).
      CATCH cx_uuid_error INTO DATA(lx_uuid).
        out->write( lx_uuid->get_text( ) ).
    ENDTRY.
  ENDMETHOD.
ENDCLASS.
