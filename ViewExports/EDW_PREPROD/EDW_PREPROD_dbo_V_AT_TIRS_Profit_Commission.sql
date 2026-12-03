

CREATE VIEW V_AT_TIRS_Profit_Commission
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
		H.insurercode,
       reg_date, 
       H.UNDERWRITING_YEAR, 
       K1CURRENCY_CODE,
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
      H.RPT_OFC_NM AS Description,
	  icp.premiumICP,
                   'R' as Anal_T1,
                   isnull(aslob.aslobcode,'') AS ASLOB,
			H.AdjustmentType,
       SUM(COALESCE(Summable_Profit_Commission_Paid_USD,0)) as Profit_USD,
	   SUM(COALESCE(Summable_Profit_Commission_Paid,0)) AS Profit_OC,
Convert(Varchar(4),Year(REG_DATE)) + '0' + Convert(Varchar(2),RIGHT('0' + Convert(Varchar(2),Month(REG_DATE)),2)) as Period 
FROM EDW_PREPROD.dbo.RS_TIRS_UNDERWRITING H
--LEFT JOIN EDW_PREPROD.dbo.MAP_CONTRACT_EDW M on H.contracT_NBR=M.contract_NBR and M.cntrct_Sec='$NOOID'
LEFT JOIN (SELECT distinct TIRS_CURRENCY_CODE, K1CURRENCY_CODE FROM EDW_PREPROD.dbo.EDW_TIRS_ROE) R on H.TIRS_ORIG_CURR_CD=R.TIRS_CURRENCY_CODE
Left JOIN DM_DataStandard.SunGL.ASLOBMap aslob ON H.Aslob = aslob.edwASLOBCode COLLATE SQL_Latin1_General_CP1_CI_AS
  LEFT JOIN DM_DataStandard.tirs.LegalEntity L ON H.RPT_OFC_NM=L.rpt_ofc_nm AND H.Source='TIRS'
  outer APPLY GET_TIRS_ICP (IIF(source='openbox','AWAL',L.insurercode),H.RPT_OFC_NM,H.UNDERWRITING_YEAR, H.ICP_CEDED_FLG) ICP
WHERE 1=1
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
		H.RPT_OFC_NM,
		H.AdjustmentType,
		H.insurercode,
       reg_date, 
       H.UNDERWRITING_YEAR, 
       K1CURRENCY_CODE,
       H.FINANCIAL_LOB, 
	    H.T9_CODE, 
	   CASE WHEN H.insurercode IN ( 'LSL','AUR','ARL') THEN ''
			WHEN H.insurercode = 'LSS' AND T8_CODE = 'OFSG' THEN 'OFGTF'
			WHEN H.insurercode = 'ALB' AND T8_CODE = 'SGTF' THEN 'MYTF'
			WHEN H.insurercode = 'ALB' AND T8_CODE = 'OFSG' THEN 'OFGTF'
            WHEN H.insurercode = 'ASP' AND T8_CODE = 'OFSG' THEN 'OFGTF'
            WHEN T8_CODE = 'Uncoded' THEN ''
            ELSE isnull(T8_CODE ,'') 
         END , 
        H.T7_CODE ,
       isnull(aslob.aslobcode,'') ,
	   icp.premiumICP
having SUM(COALESCE(Summable_Profit_Commission_Paid_USD,0))  <> 0


--SELECT 
--insurercode,	reg_date,	UNDERWRITING_YEAR,	K1CURRENCY_CODE,	FINANCIAL_LOB,	T9_CODE,	T8_CODE,	SunBranchCode,	Description	,Anal_T1,	aslob,	Profit_OC,	Profit_USD,	Period
--FROM V_AT_TIRS_Profit_Commission
--WHERE 1=1
--and lloydsflag=0
--AND Period =  '2014008'
--order by insurercode ,reg_date ,UNDERWRITING_YEAR ,K1CURRENCY_CODE,FINANCIAL_LOB ,T9_CODE,SunBranchCode


--SELECT 
--insurercode,	reg_date,	UNDERWRITING_YEAR,	K1CURRENCY_CODE,	FINANCIAL_LOB,	T9_CODE,	T8_CODE,	SunBranchCode,	Description	,Anal_T1,	aslob,	Profit_OC,	Profit_USD,	Period
--FROM V_AT_TIRS_Profit_Commission
--WHERE 1=1
--and lloydsflag=1
--AND Period =  '2014008'
--order by insurercode ,reg_date ,UNDERWRITING_YEAR ,K1CURRENCY_CODE,FINANCIAL_LOB ,T9_CODE,SunBranchCode
 
