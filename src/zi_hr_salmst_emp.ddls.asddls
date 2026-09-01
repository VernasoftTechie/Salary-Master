@EndUserText.label: 'Salary Master - Employee (query root)'
@AccessControl.authorizationCheck: #NOT_REQUIRED // enforced imperatively in ZCL_HR_SALMST_QUERY (DCL does not apply to custom-entity query providers)
@ObjectModel.query.implementedBy: 'ABAP:ZCL_HR_SALMST_QUERY'
@Metadata.allowExtensions: true
@Search.searchable: true
define root custom entity ZI_HR_SALMST_EMP
{
      @Search.defaultSearchElement: true
      @Search.fuzzinessThreshold: 0.8
  key pernr                        : pernr_d;
      @Search.defaultSearchElement: true
      employeeName                 : emnam;
      companyCode                  : bukrs;
      companyCodeName              : butxt;
      payrollArea                  : abkrs;
      payrollAreaName              : abap.char(40);
      costCenter                   : kostl;
      orgUnit                      : orgeh;
      orgUnitName                  : abap.char(40);
      employmentStatus             : stat2;
      employmentStatusText         : abap.char(40);
      currency                     : waers;
      @Semantics.amount.currencyCode: 'currency'
      basicPay                     : abap.curr(13,2);
      @Semantics.amount.currencyCode: 'currency'
      totalAllowances              : abap.curr(13,2);
      @Semantics.amount.currencyCode: 'currency'
      totalDeductions              : abap.curr(13,2);
      @Semantics.amount.currencyCode: 'currency'
      totalEmployerContribution    : abap.curr(13,2);
      @Semantics.amount.currencyCode: 'currency'
      grossSalary                  : abap.curr(13,2);
      @Semantics.amount.currencyCode: 'currency'
      netSalary                    : abap.curr(13,2);
      @Semantics.amount.currencyCode: 'currency'
      annualCtc                    : abap.curr(13,2);
      payrollPeriod                : fpper;
      payDate                      : dats;
      keyDate                      : dats;
      hasPayrollResult             : abap_boolean;

      _WageType       : association [0..*] to ZI_HR_SALMST_WAGE on _WageType.pernr = ZI_HR_SALMST_EMP.pernr;
      _Timeline       : association [0..*] to ZI_HR_SALMST_TL   on _Timeline.pernr = ZI_HR_SALMST_EMP.pernr;
      _PayrollHistory : association [0..*] to ZI_HR_SALMST_PYH  on _PayrollHistory.pernr = ZI_HR_SALMST_EMP.pernr;
}
