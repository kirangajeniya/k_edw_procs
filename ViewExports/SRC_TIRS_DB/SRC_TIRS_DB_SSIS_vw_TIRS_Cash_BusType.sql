CREATE VIEW [SSIS].[vw_TIRS_Cash_BusType]
AS

SELECT BUS_TYP_CD,BUS_TYP_NAME

FROM
(
	SELECT 
	LTRIM(RTRIM(trty_or_fac_flg)) AS BUS_TYP_CD
	,CASE LTRIM(RTRIM(trty_or_fac_flg)) WHEN 'T' THEN 'Treaty' WHEN 'F' THEN 'Facultative' ELSE 'Uncoded' END AS BUS_TYP_NAME
	,ROW_NUMBER()OVER (PARTITION BY trty_or_fac_flg ORDER BY cash_master_id DESC) as ROW_NUM
	FROM SRC_TIRS_DB.dbo.EDW_CASH_MASTER 
	WHERE  LEN(ISNULL(trty_or_fac_flg,'')) <> 0
)v
WHERE ROW_NUM=1

UNION

SELECT '-9999' AS BUS_TYP_CD,'Uncoded' AS BUS_TYP_NAME---default values

