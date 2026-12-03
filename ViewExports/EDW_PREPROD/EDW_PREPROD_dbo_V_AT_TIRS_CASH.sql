

CREATE VIEW V_AT_TIRS_CASH
AS 
--114689
SELECT
		W.contract_NBR,
		W.L01,
		W.L02,
		W.L03,
		W.L04,
		W.L05,
		W.L06,
		W.L07,
		W.L08,
		W.L09,
		W.L10,
		W.MBU,
		W.GD1,
		iif (W.l01='ASC', 'OTHERS','') AS GD8,
		W.RPTCURR1_CD,
		W.RPTCURR2_CD,
		W.RPTCURR1,
		W.RPTCURR2,
		W.Bank_RPTCURR1,
		W.Bank_RPTCURR2,
		reg_date,       
	  V6.V6_AccountCode AS [account_number],
	  -- [account_number], 
       ISNULL(desc_txt,'') AS desc_txt,
       W.rpt_ofc_nm,
       W.Insurercode,  
       [Orig_Currency_Code],
	   [Bank_Currency_Code],
       COALESCE(und_yr,'') as Anal_t0,
       COALESCE(BM.BranchCode,'') AS SunBranchCode,
	   CASE WHEN W.insurercode IN ( 'LSL','AUR','ARL') THEN ''
			WHEN W.insurercode = 'LSS' AND SIF_OIF = 'OFSG' THEN 'OFGTF'
			WHEN W.insurercode = 'ALB' AND SIF_OIF = 'SGTF' THEN 'MYTF'
			WHEN W.insurercode = 'ALB' AND SIF_OIF = 'OFSG' THEN 'OFGTF'
            WHEN W.insurercode = 'ASP' AND SIF_OIF = 'OFSG' THEN 'OFGTF'
            WHEN SIF_OIF = 'Uncoded' THEN ''
            ELSE isnull(SIF_OIF ,'') 
         END AS T8_CODE,
       COALESCE(M.t9_code,'') AS t9_code,
       SUM(orig_applied_amt) as AMT_ORIG_CURR,
	   SUM([bank_applied_amt]) AS AMT_BANK_CURR,
       SUM([applied_amt_USD]) as AMT_USD,
       Convert(Varchar(4),Year(reg_date)) + '0' + Convert(Varchar(2),RIGHT('0' + Convert(Varchar(2),Month(reg_date)),2)) as Period,
 W.rpt_ofc_nm as [Description]      ,'R' as Anal_T1 ,
ICP.premiumICP
FROM edw_preprod.dbo.RS_TIRS_PAYMENTS W
left join edw_preprod.dbo.map_contract_EDW M  on M.contract_NBR=W.contract_NBR and M.cntrct_Sec='$NOOID'  
LEFT JOIN EDW_Staging.dbo.TIRS_BranchCodeMapping BM ON BM.rpt_ofc_nm=W.rpt_ofc_nm
LEFT JOIN Accounting.[dbo].[CASH_Accounts_Map_V6] V6 ON V6.V4_AccountCode COLLATE DATABASE_DEFAULT=[account_number]  COLLATE DATABASE_DEFAULT
 AND ISNULL(v6.L_01_Entity,'') COLLATE DATABASE_DEFAULT= IIF(V6.L_01_Entity IS NOT NULL, W.L01,'') COLLATE DATABASE_DEFAULT
   LEFT JOIN DM_DataStandard.tirs.LegalEntity L ON W.RPT_OFC_NM=L.rpt_ofc_nm
  outer APPLY GET_TIRS_ICP (L.insurercode,W.rpt_ofc_nm,M.UNDERWRITING_YEAR, M.ICPFLAG) ICP
--WHERE W.Insurercode ='AUR'
group BY
		W.contract_NBR,
		W.L01,
		W.L02,
		W.L03,
		W.L04,
		W.L05,
		W.L06,
		W.L07,
		W.L08,
		W.L09,
		W.L10,
		W.MBU,
		W.GD1,
		W.RPTCURR1_CD,
		W.RPTCURR2_CD,
		W.RPTCURR1,
		W.RPTCURR2,
			W.Bank_RPTCURR1,
		W.Bank_RPTCURR2,
 reg_date,  V6.V6_AccountCode, W.Insurercode,  [Orig_Currency_Code],[Bank_Currency_Code],W.rpt_ofc_nm,desc_txt,SIF_OIF,und_yr, Bm.BranchCode, M.t9_code
 ,ICP.premiumICP
having SUM(orig_applied_amt) <> 0 or SUM([applied_amt_USD]) <> 0 or  SUM([bank_applied_amt]) <> 0


--SELECT 
--reg_date,	account_number,	desc_txt,	rpt_ofc_nm,	Insurercode,	K1CURRENCY_CODE,	Anal_t0,	SunBranchCode,	T8_CODE,	t9_code,	OC,	USD,	Period,	DESCRIPTION,	Anal_T1
--FROM V_AT_TIRS_CASH
--WHERE 1=1
--AND Period =  '2014008'


