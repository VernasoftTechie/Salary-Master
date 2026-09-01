@EndUserText.label: 'Salary Master - Company Code Value Help'
@AccessControl.authorizationCheck: #NOT_REQUIRED
@ObjectModel.resultSet.sizeCategory: #XS
@Search.searchable: true
define view entity ZI_HR_SALMST_VH_BUKRS
  as select from t001
{
      @Search.defaultSearchElement: true
      @ObjectModel.text.element: [ 'companyCodeName' ]
  key bukrs  as companyCode,
      @Search.defaultSearchElement: true
      butxt  as companyCodeName,
      waers  as currency,
      land1  as country
}
