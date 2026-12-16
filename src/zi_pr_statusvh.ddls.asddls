@AccessControl.authorizationCheck: #NOT_REQUIRED
@EndUserText.label: 'Approval Status Value Help'
@ObjectModel.resultSet.sizeCategory: #XS
define view entity ZI_PR_StatusVH
  as select from DDCDS_CUSTOMER_DOMAIN_VALUE_T( p_domain_name: 'ZPR_STATUS' )
{
      @ObjectModel.text.element: [ 'StatusText' ]
  key value_low as Status,
      @Semantics.language: true
  key language  as Language,
      @Semantics.text: true
      text      as StatusText
}
where
  language = $session.system_language
