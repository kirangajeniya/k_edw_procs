


CREATE   VIEW [dbo].[V_AT_TIRS_Loss_Paid]
AS   
  
SELECT  H.CONTRACT_NBR,  
    H.L01,  
  H.L02,  
  H.L03,  
  H.L04,  
  H.L05,  
  H.L06,  
  H.L07,  
  H.L08,  
  H.L09,  
  H.L10,  
  H.MBU,  
  H.GD1,  
  iif (h.l01='ASC', 'OTHERS','') AS GD8,  
  H.RPTCURR1_CD,  
  H.RPTCURR2_CD,  
  H.RPTCURR1,  
  H.RPTCURR2,  
  H.SETTL_CURR_CD,  
  H.SETTL_RPTCURR1,  
  H.SETTL_RPTCURR2,  
  H.insurercode,  
       reg_date,   
       H.UNDERWRITING_YEAR,   
       ISNULL(R.K1CURRENCY_CODE,H.TIRS_ORIG_CURR_CD ) K1CURRENCY_CODE ,  
       H.FINANCIAL_LOB,   
    CASE WHEN H.InsurerCode IN ('LSS','LSL') THEN 1 ELSE 0 END AS Lloydsflag,  
       H.T9_CODE,  
    CASE WHEN H.insurercode IN ( 'LSL','AUR','ARL') THEN ''  
   WHEN H.insurercode = 'LSS' AND T8_CODE = 'OFSG' THEN 'OFGTF'  
   WHEN H.insurercode = 'ALB' AND T8_CODE = 'SGTF' THEN 'MYTF'  
   WHEN H.insurercode = 'ALB' AND T8_CODE = 'OFSG' THEN 'OFGTF'  
            WHEN H.insurercode = 'ASP' AND T8_CODE = 'OFSG' THEN 'OFGTF'  
            WHEN T8_CODE = 'Uncoded' THEN ''  
            ELSE isnull(T8_CODE ,'')   
         END AS T8_CODE,   
       H.T7_CODE AS SunBranchCode,  
       H.RPT_OFC_NM AS [Description],  
        'R' as Anal_T1,  
  H.AdjustmentType,  
  CASE WHEN Year(H.UNDERWRITING_YEAR) >=2025 AND H.RPT_OFC_NM IN ('Swiss Operating Co.') AND H.L01='SOC' AND H.L02='RIN' AND L03 <> 'RPR0203' THEN CONVERT(NUMERIC(18,4), 0.0)  ELSE ISNULL(ICP.lossicp, 0.0) END lossicp,  
        COALESCE(aslob.aslobcode,'') AS ASLOB,  
       SUM(ISNULL(SUMMABLE_LOSS_PAID,0) + ISNULL(SUMMABLE_CASH_LOSS_ADV_AMT,0) - ISNULL(SUMMABLE_CASH_LOSS_REFUND,0)) as PAID_OC,  
       SUM(ISNULL(SUMMABLE_LOSS_PAID_USD,0) + ISNULL(SUMMABLE_CASH_LOSS_ADV_AMT_USD,0) - ISNULL(SUMMABLE_CASH_LOSS_REFUND_USD,0)) as PAID_USD,  
    SUM(ISNULL(Summable_SETTL_LOSS_PAID,0)) AS PAID_SETTL,  
                  Convert(Varchar(4),Year(REG_DATE)) + '0' + Convert(Varchar(2),RIGHT('0' + Convert(Varchar(2),Month(REG_DATE)),2)) as Period   
FROM EDW_PREPROD.dbo.RS_TIRS_CLAIMS H  
--LEFT JOIN EDW_PREPROD.dbo.MAP_CONTRACT_EDW M on H.contracT_NBR=M.contract_NBR and M.cntrct_Sec='$NOOID'  
LEFT JOIN (SELECT distinct TIRS_CURRENCY_CODE, K1CURRENCY_CODE FROM EDW_PREPROD.dbo.EDW_TIRS_ROE) R on H.TIRS_ORIG_CURR_CD=R.TIRS_CURRENCY_CODE AND H.Source='TIRS'  
Left JOIN DM_DataStandard.SunGL.ASLOBMap aslob ON H.Aslob = aslob.edwASLOBCode COLLATE SQL_Latin1_General_CP1_CI_AS  
LEFT JOIN DM_DataStandard.tirs.LegalEntity L ON H.RPT_OFC_NM=L.rpt_ofc_nm AND H.Source='TIRS' 
--08/11/2022 Added by Robert Chamberlain to exclude Trans_cd 13 from Loss Paid(Moved to LAE) SD-177374 
LEFT JOIN src_tirs_db.dbo.claim_trans src_claim
ON CAST(src_claim.trans_key AS VARCHAR(30)) = CAST(H.TIRS_CLM_CD AS VARCHAR(30))
outer APPLY GET_TIRS_ICP (IIF(source='openbox','AWAL',L.insurercode),H.RPT_OFC_NM,H.UNDERWRITING_YEAR, H.ICP_CEDED_FLG) ICP  
WHERE 1=1  
AND ISNULL(src_claim.trans_cd,0) <> 13
        --AND SOURCE = 'TIRS'     
  --AND H.InsurerCode='AUR'  
group BY H.CONTRACT_NBR,  
    H.L01,  
  H.L02,  
  H.L03,  
  H.L04,  
  H.L05,  
  H.L06,  
  H.L07,  
  H.L08,  
  H.L09,  
  H.L10,  
  H.MBU,  
  H.GD1,  
  H.RPTCURR1_CD,  
  H.RPTCURR2_CD,  
  H.RPTCURR1,  
  H.RPTCURR2,  
  H.RPT_OFC_NM, H.AdjustmentType,  
  H.SETTL_CURR_CD,  
  H.SETTL_RPTCURR1,  
  H.SETTL_RPTCURR2,  
  H.insurercode,  
       reg_date,   
       H.UNDERWRITING_YEAR,   
        ISNULL(K1CURRENCY_CODE,H.TIRS_ORIG_CURR_CD ),  
       H.FINANCIAL_LOB,   
       H.T9_CODE,   
   CASE WHEN H.insurercode IN ( 'LSL','AUR','ARL') THEN ''  
   WHEN H.insurercode = 'LSS' AND T8_CODE = 'OFSG' THEN 'OFGTF'  
   WHEN H.insurercode = 'ALB' AND T8_CODE = 'SGTF' THEN 'MYTF'  
   WHEN H.insurercode = 'ALB' AND T8_CODE = 'OFSG' THEN 'OFGTF'  
            WHEN H.insurercode = 'ASP' AND T8_CODE = 'OFSG' THEN 'OFGTF'  
            WHEN T8_CODE = 'Uncoded' THEN ''  
            ELSE isnull(T8_CODE ,'')   
         END,  
       H.t7_Code ,  
       COALESCE(aslob.aslobcode,'') ,  ICP.lossicp  
 having SUM(ISNULL(SUMMABLE_LOSS_PAID_USD,0) + ISNULL(SUMMABLE_CASH_LOSS_ADV_AMT_USD,0) - ISNULL(SUMMABLE_CASH_LOSS_REFUND_USD,0)) <> 0  
  
  
--SELECT   
--insurercode, reg_date, UNDERWRITING_YEAR, K1CURRENCY_CODE, FINANCIAL_LOB, T9_CODE, T8_CODE, SunBranchCode, Description ,Anal_T1, aslob, PAID_OC, PAID_USD, Period  
--FROM V_AT_TIRS_Loss_Paid  
--WHERE 1=1  
--and lloydsflag=0  
--AND Period = '2014008'  
--order by insurercode ,reg_date ,UNDERWRITING_YEAR ,K1CURRENCY_CODE,FINANCIAL_LOB ,T9_CODE,SunBranchCode  
  
  
--SELECT   
--insurercode, reg_date, UNDERWRITING_YEAR, K1CURRENCY_CODE, FINANCIAL_LOB, T9_CODE, T8_CODE, SunBranchCode, Description ,Anal_T1, aslob, PAID_OC, PAID_USD, Period  
--FROM V_AT_TIRS_Loss_Paid  
--WHERE 1=1  
--and lloydsflag=1  
--AND Period = '2014008'  
--order by insurercode ,reg_date ,UNDERWRITING_YEAR ,K1CURRENCY_CODE,FINANCIAL_LOB ,T9_CODE,SunBranchCode  
  

