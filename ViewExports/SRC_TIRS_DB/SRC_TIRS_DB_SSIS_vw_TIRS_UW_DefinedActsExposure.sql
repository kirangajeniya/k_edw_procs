




CREATE VIEW [SSIS].[vw_TIRS_UW_DefinedActsExposure]
AS

SELECT DFND_ACT_EXPOS_CD,DFND_ACT_EXPOS_NAME







FROM
(
	SELECT 
	LTRIM(RTRIM(defined_acts_cd)) AS DFND_ACT_EXPOS_CD
	,ISNULL(NULLIF(LTRIM(RTRIM(defined_acts_text)),''),'Uncoded') AS DFND_ACT_EXPOS_NAME
	,ROW_NUMBER()OVER (PARTITION BY defined_acts_cd ORDER BY uw_01general_id DESC) as ROW_NUM
	FROM SRC_TIRS_DB.dbo.EDW_UW_01General
	WHERE  LEN(ISNULL(defined_acts_cd,'')) <> 0
)v
WHERE ROW_NUM=1

UNION

SELECT '-9999' AS DFND_ACT_EXPOS_CD,'Uncoded' AS DFND_ACT_EXPOS_NAME---default values






