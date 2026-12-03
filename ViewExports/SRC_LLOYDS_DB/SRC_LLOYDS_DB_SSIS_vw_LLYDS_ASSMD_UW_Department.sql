CREATE VIEW SSIS.vw_LLYDS_ASSMD_UW_Department

AS

SELECT
CONVERT(VARCHAR(200),LTRIM(RTRIM(sCode)) ) AS DEPT_CD,
CONVERT(VARCHAR(200),COALESCE(NULLIF(LTRIM(RTRIM(sSubDivision
)),''),'Uncoded')) AS DEPT_NAME

FROM
SRC_LLOYDS_DB.dbo.SubDivision
WHERE NULLIF(LTRIM(RTRIM(sCode)),'') IS NOT NULL
AND ISNUMERIC(scode)=1---This will change when Richard adds a filter 
---note the not exists on name as name is the code in staging table
AND NOT EXISTS (
						SELECT 1 FROM Edw_Staging.dbo.TIRS_STG_CBE_Department stg
						WHERE stg.DEPT_NAME=CONVERT(VARCHAR(200),COALESCE(NULLIF(LTRIM(RTRIM(sSubDivision)),''),'Uncoded'))
					)
