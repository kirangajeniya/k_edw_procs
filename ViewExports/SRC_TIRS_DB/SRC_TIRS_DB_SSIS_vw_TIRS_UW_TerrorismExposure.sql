






CREATE VIEW [SSIS].[vw_TIRS_UW_TerrorismExposure]
AS

SELECT TRROR_EXPOS_CD,TRROR_EXPOS_NAME

FROM
(
	SELECT 
	LTRIM(RTRIM(terror_expo_cd)) AS TRROR_EXPOS_CD
	--,CASE WHEN LEN(ISNULL(expo_text,''))=0 THEN 'Uncoded' ELSE expo_text END AS TRROR_EXPOS_NAME
	,ISNULL(NULLIF(LTRIM(RTRIM(expo_text)),''),'Uncoded') AS TRROR_EXPOS_NAME
	,ROW_NUMBER()OVER (PARTITION BY terror_expo_cd ORDER BY uw_01general_id DESC) as ROW_NUM
	FROM SRC_TIRS_DB.dbo.EDW_UW_01General
	WHERE  LEN(ISNULL(terror_expo_cd,'')) <> 0
)v
WHERE ROW_NUM=1

UNION

SELECT '-9999' AS TRROR_EXPOS_CD,'Uncoded' AS TRROR_EXPOS_NAME---default values









