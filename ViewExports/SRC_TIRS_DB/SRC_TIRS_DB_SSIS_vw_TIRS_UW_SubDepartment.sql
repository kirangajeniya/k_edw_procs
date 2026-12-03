









CREATE VIEW [SSIS].[vw_TIRS_UW_SubDepartment]
AS

SELECT SUB_DEPT_CD,SUB_DEPT_NAME,DEPT_CD






FROM
(
	SELECT 
	CONVERT(VARCHAR(200),sub_dept_key) AS SUB_DEPT_CD
	--,CASE WHEN LEN(ISNULL(sub_dept_nm,''))=0 THEN 'Uncoded' ELSE sub_dept_nm END AS SUB_DEPT_NAME
	,ISNULL(NULLIF(LTRIM(RTRIM(sub_dept_nm)),''),'Uncoded') AS SUB_DEPT_NAME
	,ISNULL(NULLIF((LTRIM(RTRIM((division_nm))) + ' ' + LTRIM(RTRIM(dept_nm))),''),'-9999') AS DEPT_CD
	,ROW_NUMBER()OVER (PARTITION BY sub_dept_key ORDER BY uw_01general_id DESC) as ROW_NUM
	FROM SRC_TIRS_DB.dbo.EDW_UW_01General
 
	WHERE  sub_dept_key IS NOT NULL
)v
WHERE ROW_NUM=1

UNION

SELECT '-9999' AS SUB_DEPT_CD,'Uncoded' AS SUB_DEPT_NAME, '-9999' AS DEPT_CD---default values








