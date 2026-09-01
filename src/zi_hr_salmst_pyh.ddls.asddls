@EndUserText.label: 'Salary Master - Payroll History'
@AccessControl.authorizationCheck: #NOT_REQUIRED // enforced imperatively in ZCL_HR_SALMST_QUERY (DCL does not apply to custom-entity query providers)
@ObjectModel.query.implementedBy: 'ABAP:ZCL_HR_SALMST_QUERY'
@Metadata.allowExtensions: true
define custom entity ZI_HR_SALMST_PYH
{
  key pernr                      : pernr_d;
  key sequenceNo                 : cdseq;
      payrollPeriod              : fpper;
      forPeriod                  : fpper;
      payDate                    : dats;
      runType                    : abap.char(1);
      currency                   : waers;
      @Semantics.amount.currencyCode: 'currency'
      grossSalary                : abap.curr(13,2);
      @Semantics.amount.currencyCode: 'currency'
      netSalary                  : abap.curr(13,2);
      @Semantics.amount.currencyCode: 'currency'
      totalDeductions            : abap.curr(13,2);
      @Semantics.amount.currencyCode: 'currency'
      totalEmployerContribution  : abap.curr(13,2);
}
