@EndUserText.label: 'Salary Master - Payroll History (projection)'
@AccessControl.authorizationCheck: #NOT_REQUIRED // enforced imperatively in ZCL_HR_SALMST_QUERY (DCL does not apply to custom-entity query providers)
@Metadata.allowExtensions: true
define view entity ZC_HR_SALMST_PYH
  as projection on ZI_HR_SALMST_PYH
{
      @UI.lineItem: [ { position: 10 } ]
  key pernr,
      @UI.lineItem: [ { position: 20 } ]
  key sequenceNo,
      @UI.lineItem: [ { position: 15, label: 'Period' } ]
      payrollPeriod,
      @UI.lineItem: [ { position: 25, label: 'For Period' } ]
      forPeriod,
      @UI.lineItem: [ { position: 30 } ]
      payDate,
      @UI.lineItem: [ { position: 35, label: 'Type' } ]
      runType,
      @UI.lineItem: [ { position: 40 } ]
      grossSalary,
      @UI.lineItem: [ { position: 50 } ]
      totalDeductions,
      @UI.lineItem: [ { position: 60, label: 'Employer Contrib.' } ]
      totalEmployerContribution,
      @UI.lineItem: [ { position: 70 } ]
      netSalary,
      currency
}
