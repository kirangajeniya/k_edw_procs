








CREATE VIEW [SSIS].[vw_TIRS_UW_Department]
AS

SELECT DEPT_CD,DEPT_NAME,DIV_CD






FROM
(
	SELECT
	ISNULL(NULLIF(LTRIM(RTRIM((division_nm + ' ' + dept_nm))),''),'-9999') AS DEPT_CD
	,ISNULL(NULLIF(LTRIM(RTRIM(dept_nm)),''),'-Uncoded')AS DEPT_NAME 
	,ISNULL(NULLIF(LTRIM(RTRIM(division_nm)),''),'-9999')AS DIV_CD
	,ROW_NUMBER()OVER (PARTITION BY ISNULL(NULLIF((LTRIM(RTRIM((division_nm))) + LTRIM(RTRIM(dept_nm))),''),'-9999') ORDER BY uw_01general_id DESC) as ROW_NUM
	FROM SRC_TIRS_DB.dbo.EDW_UW_01General
	WHERE  division_nm IS NOT NULL and dept_nm IS NOT NULL
)v
WHERE ROW_NUM=1

UNION

SELECT '-9999' AS DEPT_CD,'Uncoded' AS DEPT_NAME, '-9999' AS DIV_CD---default values







