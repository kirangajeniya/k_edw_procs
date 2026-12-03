

CREATE VIEW [lkp].[LLOYDS_COB_LOSS_RATIO]
AS

SELECT
[YOA_Name] as YOA,
[COB_Code] as COB_CODE,
[Product_Name] as PRODUCT_NAME,
[Department_Name] as DEPARTMENT_NAME,
[Line of Business_Name] AS LINE_OF_BUSINESS_NAME,
[Lloyds Planning Class_Name] as LLOYDS_PLANNING_CLASS_NAME,
[Gross_Gross_Loss_Ratio] as GROSS_GROSS_LOSS_RATIO,
[Gross_Net_Loss_Ratio] as GROSS_NET_LOSS_RATIO
FROM 
[MDS].[mdm].[Lloyds_COB_Loss_Ratio]
WHERE 
[ValidationStatus] = 'Validation Succeeded'



