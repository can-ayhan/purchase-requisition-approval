@AccessControl.authorizationCheck: #NOT_REQUIRED
@EndUserText.label: 'Purchase Requisition'
define root view entity ZI_PurchaseReqTP
  as select from zpr_req_hdr
  composition [0..*] of ZI_PurchaseReqItemTP as _Item
  association [0..1] to ZI_PR_CostCenter     as _CostCenter on $projection.CostCenter = _CostCenter.CostCenter
  association [0..1] to ZI_PR_StatusVH       as _Status     on $projection.Status = _Status.Status
{
  key req_uuid              as ReqUuid,
      req_id                as ReqId,
      description           as Description,
      requester             as Requester,
      cost_center           as CostCenter,

      @Semantics.amount.currencyCode: 'CurrencyCode'
      budget_limit          as BudgetLimit,

      @Semantics.amount.currencyCode: 'CurrencyCode'
      total_amount          as TotalAmount,

      currency_code         as CurrencyCode,
      status                as Status,

      case status
        when 'A' then cast( 3 as abap.int1 )
        when 'R' then cast( 1 as abap.int1 )
        when 'P' then cast( 2 as abap.int1 )
        else          cast( 0 as abap.int1 )
      end                   as StatusCriticality,

      approver              as Approver,
      decision_note         as DecisionNote,
      decided_at            as DecidedAt,

      @Semantics.user.createdBy: true
      created_by            as CreatedBy,

      @Semantics.systemDateTime.createdAt: true
      created_at            as CreatedAt,

      @Semantics.user.localInstanceLastChangedBy: true
      local_last_changed_by as LocalLastChangedBy,

      @Semantics.systemDateTime.localInstanceLastChangedAt: true
      local_last_changed_at as LocalLastChangedAt,

      @Semantics.systemDateTime.lastChangedAt: true
      last_changed_at       as LastChangedAt,

      _Item,
      _CostCenter,
      _Status
}
