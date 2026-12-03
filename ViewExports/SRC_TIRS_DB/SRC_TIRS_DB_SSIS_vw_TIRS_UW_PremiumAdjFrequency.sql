





CREATE VIEW [SSIS].[vw_TIRS_UW_PremiumAdjFrequency]
AS

SELECT PREM_ADJ_FREQ_CD,PREM_ADJ_FREQ_NAME




FROM
(
	SELECT 
	LTRIM(RTRIM(prem_adj_freq_cd)) AS PREM_ADJ_FREQ_CD
	,ISNULL(NULLIF(LTRIM(RTRIM(prem_adj_freq_text)),''),'Uncoded') AS PREM_ADJ_FREQ_NAME
	,ROW_NUMBER()OVER (PARTITION BY prem_adj_freq_cd ORDER BY uw_03SubjBus_id DESC) as ROW_NUM
	FROM SRC_TIRS_DB.dbo.EDW_UW_03SubjBus
	WHERE  LEN(ISNULL(prem_adj_freq_cd,'')) <> 0
)v
WHERE ROW_NUM=1

UNION

SELECT '-9999' AS PREM_ADJ_FREQ_CD,'Uncoded' AS PREM_ADJ_FREQ_NAME---default values







