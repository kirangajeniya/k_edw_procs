

CREATE VIEW [SSIS].[vw_TIRS_Claim_CBE_ClaimTransaction]

AS

/******************************************
Modified by:
rmotiani 12/23/2009: Added Partition by function to avoid duplicates
causing PK violation

******************************************/

SELECT TIRS_CLM_CD,ASSM_CEDED_FLG,CLM_TXN_NAME,RECON_KEY,OFFST_TRANS_NBR,US_EXCH_RATE,
LMT_EXCH_RATE,CEDED_TRTY,CRTD_ID,TOUCH_ID,CLM_TXN_CD,SUN_EXPRT_FLG,SYS_SRC_TXT,touch_dt,lastmod_dt,
-- added for TIRS EDW2 - EDW_Staging.[tirs].[claimSection] 
v.STT_CD,v.TRTY,v.ALAE_CD
FROM

(

SELECT

ISNULL(CONVERT(VARCHAR(200),clm.clm_key),'-9999') AS TIRS_CLM_CD,
ISNULL(NULLIF(LTRIM(RTRIM(clm.assumed_ceded_flg)),''),'-9999') AS ASSM_CEDED_FLG,
---CASE WHEN LEN(ISNULL(clm.assumed_ceded_flg,''))=0 THEN '-9999' ELSE LTRIM(RTRIM(clm.assumed_ceded_flg))END AS ASSM_CEDED_FLG,
CASE WHEN LEN(ISNULL(clm.trans_text,''))=0 THEN 'Uncoded' ELSE LTRIM(RTRIM(clm.trans_text))END AS CLM_TXN_NAME,
ISNULL(CONVERT(VARCHAR(200),clm.recon_key),'-9999') AS RECON_KEY,
ISNULL(CONVERT(VARCHAR,clm.offset_trans_no),'-9999') AS OFFST_TRANS_NBR,
ISNULL(CONVERT(VARCHAR,clm.curnt_xch_us_rt),'Uncoded') AS US_EXCH_RATE,
ISNULL(CONVERT(VARCHAR(200),clm.lmt_xch_rt),'Uncoded') AS LMT_EXCH_RATE,
ISNULL(CONVERT(VARCHAR(200),clm.ceded_trty_key),'-9999') AS CEDED_TRTY,
ISNULL(CONVERT(VARCHAR(200),clm.create_id),'-9999') AS CRTD_ID,
ISNULL(CONVERT(VARCHAR(200),clm.touch_id),'-9999') AS TOUCH_ID,
ISNULL(CONVERT(VARCHAR(200),clm.trans_key),'-9999') AS CLM_TXN_CD,
ISNULL(NULLIF(LTRIM(RTRIM(clm.gl_export_flg)),''),'Uncoded') AS SUN_EXPRT_FLG,
ISNULL(NULLIF(LTRIM(RTRIM(clm.system_source_txt)),''),'Uncoded') AS SYS_SRC_TXT,
touch_dt,---for cdc
lastmod_dt,
-- added for TIRS EDW2 - EDW_Staging.[tirs].[claimSection] 
ISNULL(CONVERT(VARCHAR(20),clm.state_cd),'-9999') AS STT_CD,
ISNULL(CONVERT(VARCHAR(20),clm.trty_key),'-9999') AS TRTY,
ISNULL(CONVERT(VARCHAR(20),clm.alae_cd),'-9999') AS ALAE_CD,

ROW_NUMBER() OVER(PARTITION BY clm.trans_key ORDER BY touch_id DESC) AS ROW_NUM
---CASE WHEN LEN(ISNULL(clm.gl_export_flg,''))=0 THEN 'Uncoded' ELSE LTRIM(RTRIM(clm.gl_export_flg))END AS SUN_EXPRT_FLG,
---CASE WHEN LEN(ISNULL(clm.system_source_txt,''))=0 THEN 'Uncoded' ELSE LTRIM(RTRIM(clm.system_source_txt))END AS SYS_SRC_TXT

FROM dbo.EDW_CLM_Master clm WHERE trans_key is not NULL

)v

WHERE ROW_NUM=1

UNION

SELECT
'-9999' AS TIRS_CLM_CD,
'-9999' AS ASSM_CEDED_FLG,
'Uncoded' AS CLM_TXN_NAME,
'-9999' AS RECON_KEY,
'-9999' AS OFFST_TRANS_NBR,
'Uncoded' AS US_EXCH_RATE, 
'Uncoded'AS LMT_EXCH_RATE,
'-9999' AS CEDED_TRTY,
'-9999' AS CRTD_ID,
'-9999' AS TOUCH_ID,
'-9999' AS CLM_TXN_CD,
'Uncoded' AS SUN_EXPRT_FLG,
'Uncoded' AS SYS_SRC_TXT,
GETDATE() AS touch_dt, ---default that will not be used
GETDATE() AS lastmod_dt, ---default that will not be used
'-9999' AS STT_CD,
'-9999' AS TRTY,
'-9999' AS ALAE_CD               





