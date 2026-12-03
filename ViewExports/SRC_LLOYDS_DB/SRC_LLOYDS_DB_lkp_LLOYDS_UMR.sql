

CREATE VIEW [lkp].[LLOYDS_UMR]
AS

SELECT
Branch_Name as BRANCH_NAME,
YOA_Code as YOA,
UMR_Code as UMR
FROM 
[MDS].[mdm].[Lloyds_Branch_UMR_YOA_Mapping]
WHERE 
[ValidationStatus] = 'Validation Succeeded'
