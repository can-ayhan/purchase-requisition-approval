@AccessControl.authorizationCheck: #NOT_REQUIRED
@EndUserText.label: 'Cost Center Budget and Approver'
@Search.searchable: true
define view entity ZI_PR_CostCenter
  as select from zpr_cost_ctr
{
      @ObjectModel.text.element: [ 'CostCenterName' ]
      @Search.defaultSearchElement: true
  key cost_center   as CostCenter,

      @Semantics.text: true
      @Search.defaultSearchElement: true
      @Search.fuzzinessThreshold: 0.8
      name          as CostCenterName,

      department    as Department,

      @Semantics.amount.currencyCode: 'CurrencyCode'
      budget_limit  as BudgetLimit,

      currency_code as CurrencyCode,
      approver      as Approver
}
