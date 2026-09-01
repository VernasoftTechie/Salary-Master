@EndUserText.label: 'Salary Master - Payroll Area Value Help'
@AccessControl.authorizationCheck: #NOT_REQUIRED
@ObjectModel.resultSet.sizeCategory: #XS
@Search.searchable: true
define view entity ZI_HR_SALMST_VH_ABKRS
  as select from t549a as area
    left outer join t549t as txt on  txt.abkrs = area.abkrs
                                 and txt.sprsl = $session.system_language
{
      @Search.defaultSearchElement: true
      @ObjectModel.text.element: [ 'payrollAreaName' ]
  key area.abkrs as payrollArea,
      @Search.defaultSearchElement: true
      txt.atext   as payrollAreaName
}
