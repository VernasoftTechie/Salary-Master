@EndUserText.label: 'Salary Master - Wage Type Breakdown'
@AccessControl.authorizationCheck: #NOT_REQUIRED // enforced imperatively in ZCL_HR_SALMST_QUERY (DCL does not apply to custom-entity query providers)
@ObjectModel.query.implementedBy: 'ABAP:ZCL_HR_SALMST_QUERY'
@Metadata.allowExtensions: true
define custom entity ZI_HR_SALMST_WAGE
{
  key pernr          : pernr_d;
  key payrollPeriod  : fpper;
  key sequenceNo     : cdseq;
  key wageType       : lgart;
  key category       : abap.char(1);
      wageTypeText   : abap.char(25);
      categoryText   : abap.char(20);
      currency       : waers;
      @Semantics.amount.currencyCode: 'currency'
      amount         : abap.curr(13,2);
      number         : abap.quan(7,2);
      @Semantics.amount.currencyCode: 'currency'
      rate           : abap.curr(13,2);
}
