

CREATE VIEW V_AT_TIRS_Brokerage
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
	   	   CASE WHEN H.InsurerCode IN ('LSS','LSL') THEN 1 ELSE 0 END AS Lloydsflag,
       H.RPT_OFC_NM AS [Description],
    'R' as Anal_T1,
       isnull(aslob.aslobcode,'') AS ASLOB,
	   H.AdjustmentType,
       SUM(isnuLL(SUMMABLE_BROKERAGE,0)) + SUM(isnuLL([SUMMABLE_fire_prevent_fund],0)) + SUM(isnull([SUMMABLE_xch_diff],0)) as Brokerage_OC,
       SUM(isnuLL(SUMMABLE_BROKERAGE_USD,0))  + SUM(isnuLL([SUMMABLE_fire_prevent_fund_USD],0))  + SUM(isnuLL([SUMMABLE_xch_diff_USD],0))   as Brokerage_USD,
       Convert(Varchar(4),Year(REG_DATE)) + '0' + Convert(Varchar(2),RIGHT('0' + Convert(Varchar(2),Month(REG_DATE)),2)) as Period,
	   ICP.premiumICP
FROM EDW_PREPROD.dbo.RS_TIRS_UNDERWRITING H
LEFT JOIN (SELECT distinct TIRS_CURRENCY_CODE, K1CURRENCY_CODE FROM EDW_PREPROD.dbo.EDW_TIRS_ROE) R on H.TIRS_ORIG_CURR_CD=R.TIRS_CURRENCY_CODE
Left JOIN DM_DataStandard.SunGL.ASLOBMap aslob ON H.Aslob = aslob.edwASLOBCode COLLATE SQL_Latin1_General_CP1_CI_AS
  LEFT JOIN DM_DataStandard.tirs.LegalEntity L ON H.RPT_OFC_NM=L.rpt_ofc_nm AND H.Source='TIRS'
  outer APPLY GET_TIRS_ICP (IIF(source='openbox','AWAL',L.insurercode),H.RPT_OFC_NM,H.UNDERWRITING_YEAR, H.ICP_CEDED_FLG) ICP
WHERE 1=1 
    --and SOURCE = 'TIRS' 
	--AND H.InsurerCode='AUR'
     --  and Lloydsflag = 0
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
		H.RPT_OFC_NM ,
		H.AdjustmentType,
		H.insurercode,
       reg_date, 
       H.UNDERWRITING_YEAR, 
       K1CURRENCY_CODE,
       H.FINANCIAL_LOB, 
       H.T9_CODE,
	      ICP.premiumICP,
     CASE WHEN H.insurercode IN ( 'LSL','AUR','ARL') THEN ''
			WHEN H.insurercode = 'LSS' AND T8_CODE = 'OFSG' THEN 'OFGTF'
			WHEN H.insurercode = 'ALB' AND T8_CODE = 'SGTF' THEN 'MYTF'
			WHEN H.insurercode = 'ALB' AND T8_CODE = 'OFSG' THEN 'OFGTF'
            WHEN H.insurercode = 'ASP' AND T8_CODE = 'OFSG' THEN 'OFGTF'
            WHEN T8_CODE = 'Uncoded' THEN ''
            ELSE isnull(T8_CODE ,'') 
         END ,
       H.T7_CODE ,
       isnull(aslob.aslobcode,'')
having (SUM(isnuLL(SUMMABLE_BROKERAGE,0)) + SUM(isnuLL([SUMMABLE_fire_prevent_fund],0)) + SUM(isnull([SUMMABLE_xch_diff],0)) <> 0
	OR SUM(isnuLL(SUMMABLE_BROKERAGE_USD,0))  + SUM(isnuLL([SUMMABLE_fire_prevent_fund_USD],0))  + SUM(isnuLL([SUMMABLE_xch_diff_USD],0)) <> 0 )


UNION ALL 


SELECT H.CONTRACT_NBR,
  		H.L01,
		H.L02,
		H.L03,
		'' AS l04,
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
	   	   CASE WHEN H.InsurerCode IN ('LSS','LSL') THEN 1 ELSE 0 END AS Lloydsflag,
        H.RPT_OFC_NM  AS [Description],
    'R' as Anal_T1,
       isnull(aslob.aslobcode,'') AS ASLOB,
	   H.AdjustmentType,
       SUM(isnuLL(SUMMABLE_LOSS_EXP_PAID,0)) as Brokerage_OC,
       SUM(isnuLL(SUMMABLE_LOSS_EXP_PAID_USD,0))  as Brokerage_USD,
       Convert(Varchar(4),Year(REG_DATE)) + '0' + Convert(Varchar(2),RIGHT('0' + Convert(Varchar(2),Month(REG_DATE)),2)) as Period,
	   icp.premiumICP
FROM EDW_PREPROD.dbo.RS_TIRS_CLAIMS H
LEFT JOIN (SELECT distinct TIRS_CURRENCY_CODE, K1CURRENCY_CODE FROM EDW_PREPROD.dbo.EDW_TIRS_ROE) R on H.TIRS_ORIG_CURR_CD=R.TIRS_CURRENCY_CODE
Left JOIN DM_DataStandard.SunGL.ASLOBMap aslob ON H.Aslob = aslob.edwASLOBCode COLLATE SQL_Latin1_General_CP1_CI_AS
 LEFT JOIN DM_DataStandard.tirs.LegalEntity L ON H.RPT_OFC_NM=L.rpt_ofc_nm AND H.Source='TIRS'
  outer APPLY GET_TIRS_ICP (IIF(source='openbox','AWLL',L.insurercode),H.RPT_OFC_NM,H.UNDERWRITING_YEAR, H.ICP_CEDED_FLG) ICP
WHERE 1=1 
    --and SOURCE = 'TIRS' 
	--AND H.InsurerCode='AUR'
     --  and Lloydsflag = 0
group BY H.CONTRACT_NBR,
  		H.L01,
		H.L02,
		H.L03,
		--H.L04,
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
  H.RPT_OFC_NM ,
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
       isnull(aslob.aslobcode,''),
	   	   icp.premiumICP
having SUM(isnuLL(SUMMABLE_LOSS_EXP_PAID,0)) <> 0


	--SELECT 
	--insurercode,	reg_date,	UNDERWRITING_YEAR,	K1CURRENCY_CODE,	FINANCIAL_LOB,	T9_CODE,	T8_CODE,	SunBranchCode,	Description	,Anal_T1,	aslob,	Brokerage_OC,	Brokerage_USD,	Period
	-- FROM V_AT_TIRS_Brokerage
 --  WHERE 1=1
 --  and lloydsflag=1
 --  AND Convert(Varchar(4),Year(REG_DATE)) + '0' + Convert(Varchar(2),RIGHT('0' + Convert(Varchar(2),Month(REG_DATE)),2)) =  ?
 --  order by insurercode ,reg_date ,UNDERWRITING_YEAR ,K1CURRENCY_CODE,FINANCIAL_LOB ,T9_CODE,SunBranchCode


   
	--SELECT 
	--insurercode,	reg_date,	UNDERWRITING_YEAR,	K1CURRENCY_CODE,	FINANCIAL_LOB,	T9_CODE,	T8_CODE,	SunBranchCode,	Description	,Anal_T1,	aslob,	Brokerage_OC,	Brokerage_USD,	Period
	-- FROM V_AT_TIRS_Brokerage
 --  WHERE 1=1
 --  and lloydsflag=0
 --  AND Convert(Varchar(4),Year(REG_DATE)) + '0' + Convert(Varchar(2),RIGHT('0' + Convert(Varchar(2),Month(REG_DATE)),2)) = ?
 --  order by insurercode ,reg_date ,UNDERWRITING_YEAR ,K1CURRENCY_CODE,FINANCIAL_LOB ,T9_CODE,SunBranchCode

