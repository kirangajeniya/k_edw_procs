




CREATE VIEW [SSIS].[vw_TIRS_UW_CurrentUnderwriter]
AS

SELECT CUR_UW_CD,CUR_UW_NAME



FROM
(
	SELECT 
	CONVERT(VARCHAR(200),und_id_current) AS CUR_UW_CD
	,ISNULL(NULLIF(LTRIM(RTRIM(curr_uw)),''),'Uncoded') AS CUR_UW_NAME
	,ROW_NUMBER()OVER (PARTITION BY und_id_current ORDER BY uw_01general_id DESC) as ROW_NUM
	FROM SRC_TIRS_DB.dbo.EDW_UW_01General
 
	WHERE  und_id_current IS NOT NULL
)v
WHERE ROW_NUM=1

UNION

SELECT '-9999' AS CUR_UW_CD,'Uncoded' AS CUR_UW_NAME---default values



