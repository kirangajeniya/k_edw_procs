



CREATE VIEW [SSIS].[vw_TIRS_UW_LossPeriod]
AS

SELECT LOSS_PRD_CD,LOSS_PRD_NAME



FROM
(
	SELECT 
	CONVERT(VARCHAR(200),loss_period_cd) AS LOSS_PRD_CD
	,ISNULL(NULLIF(loss_period_text,''),'Uncoded') AS LOSS_PRD_NAME
	,ROW_NUMBER()OVER (PARTITION BY loss_period_cd ORDER BY uw_03subjbus_id DESC) as ROW_NUM
	FROM SRC_TIRS_DB.dbo.EDW_UW_03SubjBus
 
	WHERE  loss_period_cd IS NOT NULL
)v
WHERE ROW_NUM=1

UNION

SELECT '-9999' AS LOSS_PRD_CD,'Uncoded' AS LOSS_PRD_NAME---default values


