
CREATE VIEW [lloyds].[LLOYDS_PERMITTED_RISK_CODES]
AS

SELECT
[Year Of Account_Code] AS YOA,
[Lloyds Risk Code_Code] AS LLOYDS_RISK_CODE,
[Lloyds Risk Code_Name] AS LLOYDS_RISK_CODE_NAME,
[Permitted Flag_Name] AS PERMITTED_FLAG
FROM 
	[MDS].[mdm].[LLOYDS_PERMITTED_RISK_CODES]
WHERE 
[ValidationStatus] = 'Validation Succeeded'



