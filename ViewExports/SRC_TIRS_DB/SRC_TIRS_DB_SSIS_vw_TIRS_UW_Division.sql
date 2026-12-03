




CREATE VIEW [SSIS].[vw_TIRS_UW_Division]
AS

SELECT DIV_CD,DIV_NAME


FROM
(
	SELECT 
	LTRIM(RTRIM(division_nm)) AS DIV_CD
	,ISNULL(NULLIF(LTRIM(RTRIM(division_nm)),''),'Uncoded') AS DIV_NAME
	,ROW_NUMBER()OVER (PARTITION BY division_nm ORDER BY uw_01general_id DESC) as ROW_NUM
	FROM SRC_TIRS_DB.dbo.EDW_UW_01General
	WHERE  LEN(ISNULL(division_nm,'')) <> 0
)v
WHERE ROW_NUM=1

UNION

SELECT '-9999' AS DIV_CD,'Uncoded' AS DIV_NAME---default values






