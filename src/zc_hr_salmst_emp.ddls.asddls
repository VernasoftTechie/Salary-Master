@EndUserText.label: 'Salary Master - Employee (projection)'
@AccessControl.authorizationCheck: #NOT_REQUIRED // enforced imperatively in ZCL_HR_SALMST_QUERY (DCL does not apply to custom-entity query providers)
@Metadata.allowExtensions: true
@Search.searchable: true
@ObjectModel.semanticKey: [ 'pernr' ]
define root view entity ZC_HR_SALMST_EMP
  provider contract transactional_query
  as projection on ZI_HR_SALMST_EMP
{
      @Search.defaultSearchElement: true
  key pernr,
      @Search.defaultSearchElement: true
      employeeName,
      companyCode,
      companyCodeName,
      payrollArea,
      payrollAreaName,
      costCenter,
      orgUnit,
      orgUnitName,
      employmentStatus,
      employmentStatusText,
      currency,
      basicPay,
      totalAllowances,
      totalDeductions,
      totalEmployerContribution,
      grossSalary,
      netSalary,
      annualCtc,
      payrollPeriod,
      payDate,
      keyDate,
      hasPayrollResult,

      _WageType       : redirected to ZC_HR_SALMST_WAGE,
      _Timeline       : redirected to ZC_HR_SALMST_TL,
      _PayrollHistory : redirected to ZC_HR_SALMST_PYH
}
