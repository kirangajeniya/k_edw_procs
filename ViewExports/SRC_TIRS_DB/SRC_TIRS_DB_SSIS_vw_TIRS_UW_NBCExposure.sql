





CREATE VIEW [SSIS].[vw_TIRS_UW_NBCExposure]
AS

SELECT NBC_EXPOS_CD,NBC_EXPOS_NAME



FROM
(
	SELECT 
	LTRIM(RTRIM(nbc_exposure_cd)) AS NBC_EXPOS_CD
	,ISNULL(NULLIF(LTRIM(RTRIM(nbc_text)),''),'Uncoded') AS NBC_EXPOS_NAME
	,ROW_NUMBER()OVER (PARTITION BY nbc_exposure_cd ORDER BY uw_01general_id DESC) as ROW_NUM
	FROM SRC_TIRS_DB.dbo.EDW_UW_01General
	WHERE  LEN(ISNULL(nbc_exposure_cd,'')) <> 0
)v
WHERE ROW_NUM=1

UNION

SELECT '-9999' AS NBC_EXPOS_CD,'Uncoded' AS NBC_EXPOS_NAME---default values







