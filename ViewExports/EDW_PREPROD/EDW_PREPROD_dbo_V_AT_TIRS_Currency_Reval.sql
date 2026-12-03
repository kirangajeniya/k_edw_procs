

CREATE VIEW V_AT_TIRS_Currency_Reval
AS 

SELECT 
		W.contract_nbr,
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
W.applied_period,     
          W.K1CURRENCY_CODE,
		  M.FINANCIAL_LOB,
         CASE WHEN W.insurercode IN ( 'LSL','AUR','ARL') THEN ''
			WHEN W.insurercode = 'LSS' AND sif_OIF = 'OFSG' THEN 'OFGTF'
			WHEN W.insurercode = 'ALB' AND SIF_OIF = 'SGTF' THEN 'MYTF'
			WHEN W.insurercode = 'ALB' AND SIF_OIF = 'OFSG' THEN 'OFGTF'
            WHEN W.insurercode = 'ASP' AND SIF_OIF = 'OFSG' THEN 'OFGTF'
            WHEN SIF_OIF = 'Uncoded' THEN ''
            ELSE isnull(sif_oif ,'') 
         END AS T8_CODE,  
              W.Insurercode,
              W.rpt_ofc_nm AS [Description],
			 'R' AS Anal_T1,
              W.YearofAccount,
			  	  ICP.premiumICP,
              COALESCE(BM.BranchCode, M.SunBranchCode,'') AS SunBranchCode,
              SUM(Currency_Reval_Amt_USD) as FX_USD,
              Convert(Varchar(4),Year(applied_period)) + '0' + Convert(Varchar(2),RIGHT('0' + Convert(Varchar(2),Month(applied_period)),2)) as Period             
FROM edw_preprod.dbo.RS_TIRS_CURRENCY_REVAL W
left join edw_preprod.dbo.map_contract_EDW M  on M.contract_NBR=W.contract_NBR and M.cntrct_Sec='$NOOID'
LEFT JOIN EDW_Staging..TIRS_BranchCodeMapping BM ON BM.rpt_ofc_nm=W.rpt_ofc_nm
  LEFT JOIN DM_DataStandard.tirs.LegalEntity L ON W.RPT_OFC_NM=L.rpt_ofc_nm
  outer APPLY GET_TIRS_ICP (L.insurercode,w.rpt_ofc_nm,M.UNDERWRITING_YEAR, M.ICPFLAG) ICP
where applied_period is not NULL
--AND   W.Insurercode='AUR'
group BY 
	W.contract_nbr,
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
 W.rpt_ofc_nm, applied_period,     
          K1CURRENCY_CODE,  
		  	  M.FINANCIAL_LOB,         
              W.Insurercode,
              COALESCE(BM.BranchCode, M.SunBranchCode,''),
              W.YearofAccount,
              M.SIF_OIF,
			  	  ICP.premiumICP
having SUM(Currency_Reval_Amt_USD) <> 0


--SELECT 
--applied_period,	K1CURRENCY_CODE,	T8_CODE,	Insurercode,	DESCRIPTION,	Anal_T1,	YearofAccount,	SunBranchCode,	FX_USD,	Period
--FROM V_AT_TIRS_Currency_Reval
--WHERE 1=1
-- and Period = ?
--order by applied_period,  insurercode,FX_USD

