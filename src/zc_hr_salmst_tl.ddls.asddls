@EndUserText.label: 'Salary Master - Basic Pay Timeline (projection)'
@AccessControl.authorizationCheck: #NOT_REQUIRED // enforced imperatively in ZCL_HR_SALMST_QUERY (DCL does not apply to custom-entity query providers)
@Metadata.allowExtensions: true
define view entity ZC_HR_SALMST_TL
  as projection on ZI_HR_SALMST_TL
{
      @UI.lineItem: [ { position: 10 } ]
  key pernr,
      @UI.lineItem: [ { position: 20 } ]
  key validFrom,
      @UI.lineItem: [ { position: 30 } ]
      validTo,
      @UI.lineItem: [ { position: 40, label: 'Basic Amount' } ]
      basicAmount,
      currency,
      @UI.lineItem: [ { position: 50 } ]
      annualSalary,
      @UI.lineItem: [ { position: 60, label: 'PS Type' } ]
      payScaleType,
      payScaleArea,
      @UI.lineItem: [ { position: 70, label: 'PS Group' } ]
      payScaleGroup,
      @UI.lineItem: [ { position: 80, label: 'Level' } ]
      payScaleLevel,
      wageDetail,
      @UI.lineItem: [ { position: 90 } ]
      changedOn,
      changedBy
}
