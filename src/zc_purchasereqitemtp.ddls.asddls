@AccessControl.authorizationCheck: #NOT_REQUIRED
@EndUserText.label: 'Purchase Requisition Line Item Projection'
@Metadata.allowExtensions: true
@Search.searchable: true
@ObjectModel.semanticKey: [ 'ItemNo' ]
define view entity ZC_PurchaseReqItemTP
  as projection on ZI_PurchaseReqItemTP
{
  key ItemUuid,
      ReqUuid,
      ItemNo,

      @Search.defaultSearchElement: true
      Material,

      @Search.defaultSearchElement: true
      @Search.fuzzinessThreshold: 0.8
      ItemText,

      Plant,

      @Semantics.quantity.unitOfMeasure: 'Uom'
      Quantity,

      @Consumption.valueHelpDefinition: [{ entity: { name: 'I_UnitOfMeasureStdVH', element: 'UnitOfMeasure' } }]
      Uom,

      @Semantics.amount.currencyCode: 'CurrencyCode'
      UnitPrice,

      @Semantics.amount.currencyCode: 'CurrencyCode'
      NetAmount,

      CurrencyCode,
      DeliveryDate,
      LocalLastChangedAt,

      _Requisition : redirected to parent ZC_PurchaseReqTP
}
