@AccessControl.authorizationCheck: #NOT_REQUIRED
@EndUserText.label: 'Purchase Requisition Projection'
@Metadata.allowExtensions: true
@Search.searchable: true
@ObjectModel.semanticKey: [ 'ReqId' ]
define root view entity ZC_PurchaseReqTP
  provider contract transactional_query
  as projection on ZI_PurchaseReqTP
{
  key ReqUuid,

      @Search.defaultSearchElement: true
      @Search.fuzzinessThreshold: 0.9
      ReqId,

      @Search.defaultSearchElement: true
      @Search.fuzzinessThreshold: 0.8
      Description,

      @Search.defaultSearchElement: true
      Requester,

      @Consumption.valueHelpDefinition: [{
        entity: { name: 'ZI_PR_CostCenter', element: 'CostCenter' },
        additionalBinding: [
          { localElement: 'BudgetLimit',  element: 'BudgetLimit',  usage: #RESULT },
          { localElement: 'CurrencyCode', element: 'CurrencyCode', usage: #RESULT },
          { localElement: 'Approver',     element: 'Approver',     usage: #RESULT }
        ]
      }]
      @ObjectModel.text.element: [ 'CostCenterName' ]
      CostCenter,
      _CostCenter.CostCenterName as CostCenterName,

      @Semantics.amount.currencyCode: 'CurrencyCode'
      BudgetLimit,

      @Semantics.amount.currencyCode: 'CurrencyCode'
      TotalAmount,

      @Consumption.valueHelpDefinition: [{ entity: { name: 'I_CurrencyStdVH', element: 'Currency' } }]
      CurrencyCode,

      @Consumption.valueHelpDefinition: [{ entity: { name: 'ZI_PR_StatusVH', element: 'Status' } }]
      @ObjectModel.text.element: [ 'StatusText' ]
      Status,
      _Status.StatusText         as StatusText,
      StatusCriticality,

      Approver,
      DecisionNote,
      DecidedAt,
      CreatedBy,
      CreatedAt,
      LocalLastChangedBy,
      LocalLastChangedAt,
      LastChangedAt,

      _Item : redirected to composition child ZC_PurchaseReqItemTP,
      _CostCenter,
      _Status
}
