@EndUserText.label: 'Salary Master - Wage Breakdown (projection)'
@AccessControl.authorizationCheck: #NOT_REQUIRED // enforced imperatively in ZCL_HR_SALMST_QUERY (DCL does not apply to custom-entity query providers)
@Metadata.allowExtensions: true
define view entity ZC_HR_SALMST_WAGE
  as projection on ZI_HR_SALMST_WAGE
{
      @UI.lineItem: [ { position: 10, label: 'Wage Type' } ]
  key pernr,
  key payrollPeriod,
  key sequenceNo,
      @UI.lineItem: [ { position: 20 } ]
  key wageType,
      @UI.lineItem: [ { position: 30 } ]
  key category,
      @UI.lineItem: [ { position: 25, label: 'Description' } ]
      wageTypeText,
      @UI.lineItem: [ { position: 35, label: 'Category' } ]
      categoryText,
      @UI.lineItem: [ { position: 40 } ]
      amount,
      number,
      rate,
      currency
}
