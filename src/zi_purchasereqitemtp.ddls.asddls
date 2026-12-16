@AccessControl.authorizationCheck: #NOT_REQUIRED
@EndUserText.label: 'Purchase Requisition Line Item'
define view entity ZI_PurchaseReqItemTP
  as select from zpr_req_itm
  association to parent ZI_PurchaseReqTP as _Requisition on $projection.ReqUuid = _Requisition.ReqUuid
{
  key item_uuid             as ItemUuid,
      req_uuid              as ReqUuid,
      item_no               as ItemNo,
      material              as Material,
      item_text             as ItemText,
      plant                 as Plant,

      @Semantics.quantity.unitOfMeasure: 'Uom'
      quantity              as Quantity,

      uom                   as Uom,

      @Semantics.amount.currencyCode: 'CurrencyCode'
      unit_price            as UnitPrice,

      @Semantics.amount.currencyCode: 'CurrencyCode'
      net_amount            as NetAmount,

      currency_code         as CurrencyCode,
      delivery_date         as DeliveryDate,

      @Semantics.systemDateTime.localInstanceLastChangedAt: true
      local_last_changed_at as LocalLastChangedAt,

      _Requisition
}
