



CREATE VIEW [SSIS].[vw_TIRS_UW_NewRenewal]
AS

SELECT NEW_RENW_CD,NEW_RENW_NAME


FROM
(
	SELECT 
	LTRIM(RTRIM(new_renew_flg)) AS NEW_RENW_CD
	,CASE LTRIM(RTRIM(new_renew_flg)) WHEN 'N' THEN 'New' WHEN 'R' THEN 'Renewal' Else 'Uncoded' END AS NEW_RENW_NAME
	,ROW_NUMBER()OVER (PARTITION BY new_renew_flg ORDER BY uw_01general_id DESC) as ROW_NUM
	FROM SRC_TIRS_DB.dbo.EDW_UW_01General
	WHERE LEN(ISNULL(new_renew_flg,'')) <> 0
)v
WHERE ROW_NUM=1

UNION

SELECT '-9999' AS NEW_RENW_CD,'Uncoded' AS NEW_RENW_NAME---default values






