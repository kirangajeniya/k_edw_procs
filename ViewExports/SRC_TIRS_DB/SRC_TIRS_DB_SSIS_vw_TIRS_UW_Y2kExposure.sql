






CREATE VIEW [SSIS].[vw_TIRS_UW_Y2kExposure]
AS

SELECT Y2K_EXPOS_CD,Y2K_EXPOS_NAME






FROM
(
	SELECT 
	LTRIM(RTRIM(y2k_expo_cd)) AS Y2K_EXPOS_CD
	---,CASE WHEN LEN(ISNULL(y2k_expo_text,''))=0 THEN 'Uncoded' ELSE y2k_expo_text END AS Y2K_EXPOS_NAME
	,ISNULL(NULLIF(LTRIM(RTRIM(y2k_expo_text)),''),'Uncoded') AS Y2K_EXPOS_NAME
	,ROW_NUMBER()OVER (PARTITION BY y2k_expo_cd ORDER BY uw_01general_id DESC) as ROW_NUM
	FROM SRC_TIRS_DB.dbo.EDW_UW_01General
	WHERE  LEN(ISNULL(y2k_expo_cd,'')) <> 0
)v
WHERE ROW_NUM=1

UNION

SELECT '-9999' AS Y2K_EXPOS_CD,'Uncoded' AS Y2K_EXPOS_NAME---default values








