

CREATE VIEW V_AT_TIRS_Write_Off
AS 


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
 W.rpt_ofc_nm,
 applied_period,     
          K1CURRENCY_CODE,
          COALESCE(T2_code,'') AS T2_code, 
          CASE WHEN TIM.insurercode IN ( 'LSL','AUR','ARL') THEN ''
			WHEN TIM.insurercode = 'LSS' AND T8_CODE = 'OFSG' THEN 'OFGTF'
			WHEN TIM.insurercode = 'ALB' AND T8_CODE = 'SGTF' THEN 'MYTF'
			WHEN TIM.insurercode = 'ALB' AND T8_CODE = 'OFSG' THEN 'OFGTF'
            WHEN TIM.insurercode = 'ASP' AND T8_CODE = 'OFSG' THEN 'OFGTF'
            WHEN T8_CODE = 'Uncoded' THEN ''
            ELSE isnull(T8_CODE ,'') 
         END AS T8_CODE,  
              TIM.Insurercode,
               W.rpt_ofc_nm AS [Description],
        'R' as Anal_T1,
             -- COALESCE(NULLIF(M.SunBranchCode,''),CASE WHEN W.rpt_ofc_nm = 'NY Treaty' THEN 'NEWYORK' END,'') AS SunBranchCode,
			  ISNULL(B.BranchCode,'')  AS SunBranchCode,
              ISNULL(W.ANAL_T0,'') AS ANAL_T0,
              ISNULL(W.T9_CODE,'') AS T9_CODE,
			  ICP.premiumICP,
              SUM(writeoff_amt) as writeoff_amt,
              SUM(writeoff_amt_USD) as writeoff_amt_USD,
              Convert(Varchar(4),Year(applied_period)) + '0' + Convert(Varchar(2),RIGHT('0' + Convert(Varchar(2),Month(applied_period)),2)) as Period
              
FROM edw_preprod.dbo.RS_TIRS_WRITEOFF W
left join edw_preprod.dbo.map_contract_EDW M  on M.contract_NBR=W.contract_NBR and M.cntrct_Sec='$NOOID'
left join edw_staging..[TIRS_InsurerCodeMapping] TIM on TIM.rpt_ofc_nm=W.rpt_ofc_nm
LEFT JOIN EDW_Staging..TIRS_BranchCodeMapping B ON  W.rpt_ofc_nm=B.rpt_ofc_nm
  LEFT JOIN DM_DataStandard.tirs.LegalEntity L ON W.RPT_OFC_NM=L.rpt_ofc_nm
  outer APPLY GET_TIRS_ICP (L.insurercode,W.rpt_ofc_nm,M.UNDERWRITING_YEAR, M.ICPFLAG) ICP
where applied_period is not null
       --AND SOURCE = 'TIRS'
	   --AND TIM.InsurerCode='AUR'
group BY W.contract_NBR,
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
  W.rpt_ofc_nm, 
applied_period,        
          curr_cd,      
          K1CURRENCY_CODE,T2_code,   
          T8_CODE,         
              TIM.Insurercode,
              B.BranchCode,
              W.ANAL_T0,
              W.T9_CODE,
			   ICP.premiumICP
having SUM(writeoff_amt) <> 0

--SELECT 
--applied_period,	K1CURRENCY_CODE,	T2_code,	T8_CODE,	Insurercode,	DESCRIPTION,	Anal_T1,	SunBranchCode,	ANAL_T0,	T9_CODE,	writeoff_amt,	writeoff_amt_USD,	Period
--FROM V_AT_TIRS_Write_Off
--WHERE 1=1
--AND Period =  '2014008'
--ORDER BY InsurerCode

