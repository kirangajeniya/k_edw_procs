

CREATE VIEW [lkp].[LLOYDS_FINANCE_CODE]
AS
select
[Year of Account_Code] as YOA,
[Product_Name] as PRODUCT_NAME,
[Department_Name] as DEPARTMENT_NAME,
[Line of Business_Name] as LINE_OF_BUSINESS_NAME,
[Class of Business_Code] as COB_CODE,
[Class of Business_Name] as COB_NAME,
[T2 Line Of Business_Code] as T2_CODE,
[T2 Line Of Business_Name] as T2_CODE_NAME,
[T9 Property Casualty Split_Code] as T9_CODE,
[T9 Property Casualty Split_Name] as T9_CODE_NAME
FROM 
[MDS].[mdm].[lloyds_finance_code_mapping]
WHERE 
[ValidationStatus] = 'Validation Succeeded'
