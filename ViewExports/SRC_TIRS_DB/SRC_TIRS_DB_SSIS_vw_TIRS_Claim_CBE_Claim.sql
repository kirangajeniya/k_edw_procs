


CREATE VIEW [SSIS].[vw_TIRS_Claim_CBE_Claim]

AS



SELECT DISTINCT 
CONVERT(VARCHAR(200),clm.clm_key) AS TIRS_CLM_CD,
CONVERT(VARCHAR(200),clm.clm_key) AS TIRS_CLM_NAME,
ISNULL(CONVERT(VARCHAR(200),trty_key),'-9999') AS TRTY,
CASE WHEN LEN(ISNULL(clm.claim_type_cd,''))=0 THEN '-9999' ELSE LTRIM(RTRIM(clm.claim_type_cd)) END  AS TIRS_CLM_TYP_CD,
--CASE WHEN LEN(REPLACE(LTRIM(RTRIM(ISNULL(clm.claimant,''))),',',' '))=0 THEN 'Uncoded' ELSE CONVERT(VARCHAR(200),REPLACE(LTRIM(RTRIM(clm.claimant)),',',' '))END AS CLMT,
CONVERT(VARCHAR(200),REPLACE(LTRIM(RTRIM(clm.claimant)),',',' ')) AS CLMT,

ISNULL(CONVERT(VARCHAR(20),clm.examiner),'-9999') AS EXMNR_CD,
CASE WHEN LEN(ISNULL(clm.ced_clm_ref,''))=0 THEN '-9999' ELSE LTRIM(RTRIM(clm.ced_clm_ref)) END  AS CEDNG_REF_NBR,
ISNULL(CONVERT(VARCHAR(20),clm.lob_key),'-9999') AS TIRS_LOB_CD,
CASE WHEN LEN(ISNULL(clm.brkr_clm_ref,''))=0 THEN '-9999' ELSE LTRIM(RTRIM(clm.brkr_clm_ref)) END  AS BRKR_REF_NBR,
ISNULL(CONVERT(VARCHAR(20),clm.clm_policy_cd),'-9999') AS CLM_PLCY_TYP_CD,
ISNULL(CONVERT(VARCHAR(200),clm.nature_cd),'-9999') AS CLM_NTR_CD,
ISNULL(CONVERT(VARCHAR(20),clm.injury_cd),'-9999') AS INJR_TYP_CD,
ISNULL(CONVERT(VARCHAR(20),clm.alae_cd),'-9999') AS ALAE_CD,
--CASE WHEN LEN(REPLACE(LTRIM(RTRIM(ISNULL(clm.underline_pol_lmt,''))),',',' '))=0 THEN '0' ELSE CONVERT(VARCHAR(200),REPLACE(LTRIM(RTRIM(clm.underline_pol_lmt)),',',' '))END AS PLCY_LMT,
CONVERT(VARCHAR(200),REPLACE(LTRIM(RTRIM(clm.underline_pol_lmt)),',',' ')) AS PLCY_LMT,
--CASE WHEN LEN(REPLACE(LTRIM(RTRIM(ISNULL(clm.loc,''))),',',' '))=0 THEN 'Uncoded' ELSE CONVERT(VARCHAR(200),REPLACE(LTRIM(RTRIM(clm.loc)),',',' '))END AS LOC,
CONVERT(VARCHAR(200),REPLACE(LTRIM(RTRIM(clm.loc)),',',' ')) AS LOC,

--CASE WHEN LEN(REPLACE(LTRIM(RTRIM(ISNULL(clm.city_nm,''))),',',' '))=0 THEN 'Uncoded' ELSE CONVERT(VARCHAR(200),REPLACE(LTRIM(RTRIM(clm.city_nm)),',',' '))END AS CITY,
CONVERT(VARCHAR(200),REPLACE(LTRIM(RTRIM(clm.city_nm)),',',' ')) AS CITY,

--CASE WHEN LEN(ISNULL(clm.zip_cd,''))=0 THEN 'Uncoded' ELSE LTRIM(RTRIM(clm.zip_cd))END AS ZIP,
LTRIM(RTRIM(clm.zip_cd)) AS ZIP,
ISNULL(CONVERT(VARCHAR(20),clm.liab_assess_cd),'-9999') AS LIAB_ASSMNT_CD,
ISNULL(CONVERT(VARCHAR(20),clm.clm_final_disp_cd),'-9999') AS FNL_DSP_CD,
----ISNULL(clm.gross_settl_amt,0) AS GRSS_STLMT_AMT,
clm.gross_settl_amt AS GRSS_STLMT_AMT,
--ISNULL(clm.ced_settl_amt,0) AS CDNT_SHR_STLMT,
clm.ced_settl_amt AS CDNT_SHR_STLMT,
--ISNULL(CONVERT(VARCHAR(200),clm.plaintiff_age),'0') AS PLNTF_AGE,
clm.plaintiff_age AS PLNTF_AGE,
--ISNULL(CONVERT(VARCHAR(200),clm.trial_yr),'Uncoded') AS TRIAL_YR,
CONVERT(VARCHAR(200),clm.trial_yr) AS TRIAL_YR,
--ISNULL(clm.recovery_amt,0) AS PTNL_REC_AMT,
clm.recovery_amt AS PTNL_REC_AMT,
--ISNULL(CONVERT(VARCHAR(200),clm.claim_no_old),'-9999') AS OLD_CLM_NBR,
CONVERT(VARCHAR(200),clm.claim_no_old) AS OLD_CLM_NBR,
CASE WHEN LEN(ISNULL(clm.rpt_ofc_cd,''))=0 THEN '-9999' ELSE LTRIM(RTRIM(clm.rpt_ofc_cd))END AS RPRT_OFF_CD,
ISNULL(CONVERT(VARCHAR(20),clm.lastmod_id),'-9999') AS LAST_MOD_CD,
--ISNULL(clm.disputed_amt,0) AS DSP_TOT_AMT,
clm.disputed_amt AS DSP_TOT_AMT,
---ISNULL(clm.disputed_resol_amt,0) AS DSP_RES_AMT,
clm.disputed_resol_amt AS DSP_RES_AMT,
CASE WHEN LEN(ISNULL(clm.disputed_type,''))=0 THEN '-9999' ELSE LTRIM(RTRIM(clm.disputed_type))END AS RES_TYP_CD,
CASE WHEN LEN(ISNULL(clm.disputed_status,''))=0 THEN '-9999' ELSE LTRIM(RTRIM(clm.disputed_status))END AS RES_STATUS_CD,
ISNULL(CONVERT(VARCHAR(20),clm.disputed_reason_cd),'-9999') AS RES_RSN_CD,
ISNULL(CONVERT(VARCHAR(20),clm.disputed_resoln_cd),'-9999') AS CLM_RES_CD,
--ISNULL(CONVERT(VARCHAR(200),clm.payee_br_key),'-9999') AS NOTMAPPED,
--ISNULL(clm.reinstmt_amt,0) AS REINSTMT_AMT,
-- clm.reinstmt_amt AS REINSTMT_AMT,
ra.REINSTMT_AMT AS REINSTMT_AMT,
ISNULL(CONVERT(VARCHAR(200),clm.parent_clm_key),'-9999') AS PARENT_CLM_NBR,
ISNULL(CONVERT(VARCHAR(20),clm.county_cd),'-9999') AS CNTY_CD,
CASE WHEN LEN(ISNULL(clm.status_flg,''))=0 THEN '-9999' ELSE LTRIM(RTRIM(clm.status_flg))END AS TIRS_CLM_STATUS_CD,
--ISNULL(CONVERT(VARCHAR(200),clm.clm_group_key),'-9999') AS CRSS_REF_CLM_NBR,
CONVERT(VARCHAR(200),clm.clm_group_key) AS CRSS_REF_CLM_NBR,
ISNULL(CONVERT(VARCHAR(20),clm.cat_key),'-9999') AS CLM_CAT_CD,
--CONVERT(VARCHAR(200),CASE WHEN LEN(ISNULL(clm.insured,''))=0 THEN 'Uncoded' ELSE REPLACE(LTRIM(RTRIM(clm.insured)),',',' ')END) AS INSRD,
CONVERT(VARCHAR(200),REPLACE(LTRIM(RTRIM(clm.insured)),',',' ')) AS INSRD,
CONVERT(VARCHAR(20),LTRIM(RTRIM(CONVERT(VARCHAR,clm.clm_create_dt,120)))) AS CLM_CREATE_DT,---no default specified for this
CASE WHEN LEN(ISNULL(clm.CLM_CREATE_ID,''))=0 THEN '-9999' ELSE LTRIM(RTRIM(clm.CLM_CREATE_ID))END AS CLM_CREATE_ID,
--CASE WHEN LEN(ISNULL(prd.full_nm,''))=0 THEN 'Uncoded' ELSE LTRIM(RTRIM(prd.full_nm))END AS PAYEE,
LTRIM(RTRIM(prd.full_nm)) AS PAYEE,
CONVERT(DATETIME,diary.diary_due_dt) AS DIARY_DUE_DT,---no default specified for this
CONVERT(VARCHAR(10),diary.diary_freq) AS DIARY_FREQ,
CONVERT(VARCHAR(10),sec.full_name) AS DIARY_EMPLOYEE_NM,
clm.clm_key,--CDC

-- new columns to move to EDW2
clm.state_cd AS STT_CD,
CONVERT(VARCHAR(MAX),clm.loss_desc) AS LOSS_DESC,
clm.country_cd AS CTRY_CD,
diary.diary_due_dt AS DIARY_DUE_DATE,
diary.diary_freq AS DIARY_FREQUENCY,
users.full_name AS DIARY_EMPLOYEE_NAME,
clm.assumed_ceded_flg AS ASSM_CEDED_FLG_CD
FROM SRC_TIRS_DB.dbo.EDW_CLM_Master clm
INNER JOIN
SRC_TIRS_DB.dbo.VW_PRODUCER prd 
ON clm.payee_br_key = prd.prod_br_key
LEFT OUTER JOIN (SELECT clm_key, MAX(diary_key) AS diary_key FROM SRC_TIRS_DB.dbo.claim_diary diary GROUP BY clm_key) md ON clm.clm_key = md.clm_key
      LEFT OUTER JOIN SRC_TIRS_DB.dbo.claim_diary diary ON md.clm_key = diary.clm_key AND md.diary_key = diary.diary_key
LEFT OUTER JOIN dbo.sec_users sec
ON sec.employee_key = diary.employee_key
LEFT OUTER JOIN (SELECT clm_key, SUM(CASE WHEN [REINSTMT_AMT] IS NULL THEN 0 ELSE CONVERT(MONEY,[REINSTMT_AMT]) END) AS [REINSTMT_AMT] FROM SRC_TIRS_DB.dbo.EDW_CLM_Master GROUP BY clm_key) ra
ON ra.clm_key = clm.clm_key
LEFT JOIN src_tirs_db.dbo.sec_users users ON diary.employee_key = users.employee_key
WHERE     (clm.clm_key IS NOT NULL)

/***

UNION

SELECT
'-9999'AS TIRS_CLM_CD, 
'Uncoded' AS TIRS_CLM_NAME, 
'-9999' AS TRTY,
'-9999' AS TIRS_CLM_TYP_CD,  
'Uncoded' AS CLMT,
'-9999' AS EXMNR_CD,   
'-9999' AS CEDNG_REF_NBR,
'-9999' AS TIRS_LOB_CD, 
'-9999' AS BRKR_REF_NBR,
'-9999' AS CLM_PLCY_TYP_CD,  
'-9999' AS CLM_NTR_CD,
'-9999' AS INJR_TYP_CD, 
'-9999' AS ALAE_CD, 
'0' AS PLCY_LMT, 
'Uncoded' AS LOC, 
'Uncoded' AS CITY, 
'Uncoded' AS ZIP, 
'-9999' AS LIAB_ASSMNT_CD, 
'-9999' AS FNL_DSP_CD, 
'0' AS GRSS_STLMT_AMT, 
'0' AS CDNT_SHR_STLMT, 
'0'AS PLNTF_AGE, 
'Uncoded' AS TRIAL_YR, 
'0' AS PTNL_REC_AMT, 
'-9999' AS OLD_CLM_NBR, 
'-9999' AS RPRT_OFF_CD, 
'-9999' AS LAST_MOD_CD,
'0' AS DSP_TOT_AMT,
'0' AS DSP_RES_AMT,
'-9999' AS RES_TYP_CD,
'-9999' AS RES_STATUS_CD, 
'-9999' AS RES_RSN_CD, 
'-9999' AS CLM_RES_CD,
'0' AS REINSTMT_AMT,   
'-9999' AS PARENT_CLM_NBR, 
'-9999' AS CNTY_CD, 
'-9999' AS TIRS_CLM_STATUS_CD, 
'-9999' AS CRSS_REF_CLM_NBR, 
'-9999' AS CLM_CAT_CD, 
'Uncoded' AS INSRD,
'1900-01-01' AS CLM_CREATE_DT,
'-9999' AS CLM_CREATE_ID, 
'Uncoded'AS PAYEE,
-9999 AS clm_key

***/











