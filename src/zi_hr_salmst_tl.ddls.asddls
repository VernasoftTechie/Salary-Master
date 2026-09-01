@EndUserText.label: 'Salary Master - Basic Pay Timeline'
@AccessControl.authorizationCheck: #NOT_REQUIRED // enforced imperatively in ZCL_HR_SALMST_QUERY (DCL does not apply to custom-entity query providers)
@ObjectModel.query.implementedBy: 'ABAP:ZCL_HR_SALMST_QUERY'
@Metadata.allowExtensions: true
define custom entity ZI_HR_SALMST_TL
{
  key pernr          : pernr_d;
  key validFrom      : begda;
      validTo        : endda;
      payScaleType   : trfar;
      payScaleArea   : trfgb;
      payScaleGroup  : trfgr;
      payScaleLevel  : trfst;
      currency       : waers;
      @Semantics.amount.currencyCode: 'currency'
      basicAmount    : abap.curr(13,2);
      @Semantics.amount.currencyCode: 'currency'
      annualSalary   : abap.curr(13,2);
      wageDetail     : abap.string(1333);
      changedOn      : dats;
      changedBy      : abap.char(12);
}
