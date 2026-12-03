

/*
EDW_PREPROD.[dbo].[V_AT_TIRS_FundsHeld_Premium_Details_Testing_Final_LATEST] 


select *--sum(funds_withheld_premium+funds_released_premium+funds_released_losses+funds_withheld_losses+deferred_withheld+deferred_released )  
from [dbo].[V_AT_TIRS_FundsHeld_Premium_Details_Testing_Final_LATEST]  where --(FundHeld_Premium_OC !=0 or FundHeld_Premium_USD!=0) and 
reg_date <='11/1/2022'
order by reg_date desc 

select sum(funds_withheld_premium+funds_released_premium+funds_released_losses+funds_withheld_losses+deferred_withheld+deferred_released )  from [dbo].[V_AT_TIRS_FundsHeld_Premium_Details_Testing_Final_LATEST]  where --(FundHeld_Premium_OC !=0 or FundHeld_Premium_USD!=0) and 
reg_date <='9/1/2022'



-- select * from [dbo].[V_AT_TIRS_FundsHeld_Premium_Details_Testing_Final_LATEST]  where --(FundHeld_Premium_OC !=0 or FundHeld_Premium_USD!=0) and 
reg_date <='9/1/2022' order by reg_date desc

*/

cREATE   VIEW [dbo].[V_AT_TIRS_FundsHeld_Premium_Details_Testing_Final_LATEST]
AS 

/*
 
Updated  to add RIP  - Pamodem - 9/23
 
 
*/
/*
With ReleaseLosses
AS ( select reg_date,CONTRACT_NBR, 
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
		H.GD1 ,
		SUM(ISNULL(SUMMABLE_funds_released_losses,0)) SUMMABLE_funds_released_losses,SUM(ISNULL(SUMMABLE_funds_released_losses_USD,0)) SUMMABLE_funds_released_losses_USD
 from EDW_PREPROD.dbo.RS_TIRS_CLAIMS H
group by reg_date,CONTRACT_NBR, H.L01,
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
		H.GD1 
having (SUM(ISNULL(SUMMABLE_funds_released_losses,0))  !=0 or SUM(ISNULL(SUMMABLE_funds_released_losses_USD,0)) != 0)) 
*/

 SELECT  
 H.CONTRACT_NBR,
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
		CASE WHEN Year(H.reg_date) >=2018 AND H.RPT_OFC_NM IN ('Miami','Miami Lloyds Coverholder','NY Fac','NY Treaty') THEN CONVERT(NUMERIC(18,4), 0) ELSE ICP.premiumICP END premiumICP,
		COMMISSIONICP.CommissionICP,
		COMMISSIONICP.FetICP,
		 'R' as Anal_T1,
		Convert(Varchar(4),Year(H.REG_DATE)) + '0' + Convert(Varchar(2),RIGHT('0' + Convert(Varchar(2),Month(H.REG_DATE)),2)) as Period ,
 H.insurercode,H.RPT_OFC_NM AS Description,
   H.reg_date, H.UNDERWRITING_YEAR, K1CURRENCY_CODE,H.FINANCIAL_LOB, H.T9_CODE,H.T7_CODE AS SunBranchCode , H.aslob, 	   CASE WHEN H.InsurerCode IN ('LSS','LSL') THEN 1 ELSE 0 END AS Lloydsflag,
H.AdjustmentType,

	   CASE WHEN H.insurercode IN ( 'LSL','AUR','ARL') THEN ''
			WHEN H.insurercode = 'LSS' AND T8_CODE = 'OFSG' THEN 'OFGTF'
			WHEN H.insurercode = 'ALB' AND T8_CODE = 'SGTF' THEN 'MYTF'
			WHEN H.insurercode = 'ALB' AND T8_CODE = 'OFSG' THEN 'OFGTF'
            WHEN H.insurercode = 'ASP' AND T8_CODE = 'OFSG' THEN 'OFGTF'
            WHEN T8_CODE = 'Uncoded' THEN ''
            ELSE isnull(T8_CODE ,'') 
         END AS T8_CODE,
/*-----*/
		     0.00  funds_withheld_premium,
			  0.00   funds_released_premium, 
			   SUM(ISNULL(SUMMABLE_funds_released_losses,0))   funds_released_losses, 
			    0.00 funds_withheld_losses, 
				 0.00 deferred_withheld,
				  0.00      deferred_released,    --SUMMABLE_deferred_released changed to +
    0.00   funds_withheld_premium_USD,  
    0.00 funds_released_premium_USD,
	 SUM(ISNULL(SUMMABLE_funds_released_losses_USD,0))  funds_released_losses_USD,
	  0.00 funds_withheld_losses_USD,
	   0.00  deferred_withheld_USD,
	    0.00 deferred_released_USD, -- as FundHeld_Premium_USD, -- SUMMABLE_deferred_released_USD changed to +

--  SUM(ISNULL(SUMMABLE_funds_withheld_premium,0)   ) as FundHeld_Premium_OC,   -- Added RIP to deduct
--  SUM(ISNULL(SUMMABLE_funds_withheld_premium_USD,0) ) as FundHeld_Premium_USD,  -- -- Added RIP USD to deduct
--    SUM(ISNULL(SUMMABLE_funds_withheld_premium,0) + ISNULL(SUMMABLE_funds_released_premium,0) - ISNULL(SUMMABLE_funds_released_losses,0) + ISNULL(SUMMABLE_funds_withheld_losses,0) + ISNULL(SUMMABLE_deferred_withheld,0) + ISNULL(SUMMABLE_deferred_released,0)  ) as FundHeld_Premium_OC,    --SUMMABLE_deferred_released changed to +
--  SUM(ISNULL(SUMMABLE_funds_withheld_premium_USD,0)  + ISNULL(SUMMABLE_funds_released_premium_USD,0) - ISNULL(SUMMABLE_funds_released_losses_USD,0) + ISNULL(SUMMABLE_funds_withheld_losses_USD,0) + ISNULL(SUMMABLE_deferred_withheld_USD,0) + ISNULL(SUMMABLE_deferred_released_USD,0) ) as FundHeld_Premium_USD, -- SUMMABLE_deferred_released_USD changed to +
0.00 as FundHeld_Premium_OC,
0.00 as FundHeld_Premium_USD,
  --SUM(ISNULL(SUMMABLE_funds_withheld_premium_USD,0))/ SUM(ISNULL(SUMMABLE_funds_withheld_premium,1)  )
  0.00 as conv_rate
  FROM EDW_PREPROD.dbo.RS_TIRS_CLAIMS H

  left join EDW_PREPROD.dbo.MAP_CONTRACT_EDW M on H.contracT_NBR=M.contract_NBR and M.cntrct_Sec='$NOOID'
  LEFT JOIN (SELECT distinct TIRS_CURRENCY_CODE, K1CURRENCY_CODE FROM EDW_PREPROD.dbo.EDW_TIRS_ROE) R on H.TIRS_ORIG_CURR_CD=  R.TIRS_CURRENCY_CODE
  --LEFT JOIN (SELECT contract_NBR, premiumICP FROM EDW_PREPROD..MAP_CONTRACT_EDW WHERE cntrct_SEC ='$NOOID') ICP ON H.CONTRACT_NBR=ICP.CONTRACT_NBR
  LEFT JOIN DM_DataStandard.tirs.LegalEntity L ON H.RPT_OFC_NM=L.rpt_ofc_nm AND H.Source='TIRS'
  outer APPLY EDW_PREPROD.dbo.GET_TIRS_ICP (IIF(source='openbox','AWAL',L.insurercode),H.RPT_OFC_NM,H.UNDERWRITING_YEAR, H.ICP_CEDED_FLG) ICP
  outer APPLY EDW_PREPROD.dbo.GET_COMMISSION_ICP(IIF(source='openbox','AWAL',L.insurercode),H.Source,'' ,H.UNDERWRITING_YEAR , M.EFF_DT) COMMISSIONICP
  where 1=1 
--  and (SUMMABLE_WRTN_PREM_Reinstatement_Premium =0 or  SUMMABLE_WRTN_PREM_Reinstatement_Premium_USD =0)

  --and reg_Date between '6/1/2014' and '6/1/2014'
  --and M.insurercode in ('LSL','LSS')
  --and SOURCE='TIRS'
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
		ICP.premiumICP,
    H.reg_date, H.UNDERWRITING_YEAR, K1CURRENCY_CODE,H.FINANCIAL_LOB, H.T8_CODE, H.T9_CODE, H.T7_CODE ,H.aslob, H.insurercode 
 ,H.AdjustmentType,H.RPT_OFC_NM
 ,		COMMISSIONICP.CommissionICP,
		COMMISSIONICP.FetICP
--  having SUM(ISNULL(SUMMABLE_WRTN_PREM_ALL_DOC_TYPES_USD,0) - ISNULL(H.SUMMABLE_NO_CLM_RBT_USD,0)) <> 0  and SUM(ISNULL(SUMMABLE_WRTN_PREM_ALL_DOC_TYPES,0) - ISNULL(H.SUMMABLE_NO_CLM_RBT,0) ) <> 0
  --order by Period,insurercode ,reg_date ,UNDERWRITING_YEAR ,K1CURRENCY_CODE,FINANCIAL_LOB ,T9_CODE,SunBranchCode

  having (SUM(ISNULL(SUMMABLE_funds_released_losses,0))  !=0 or SUM(ISNULL(SUMMABLE_funds_released_losses_USD,0)) != 0) 




UNION ALL

 SELECT  
 H.CONTRACT_NBR,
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
		CASE WHEN Year(H.reg_date) >=2018 AND H.RPT_OFC_NM IN ('Miami','Miami Lloyds Coverholder','NY Fac','NY Treaty') THEN CONVERT(NUMERIC(18,4), 0) ELSE ICP.premiumICP END premiumICP,
		COMMISSIONICP.CommissionICP,
		COMMISSIONICP.FetICP,
		 'R' as Anal_T1,
		Convert(Varchar(4),Year(H.REG_DATE)) + '0' + Convert(Varchar(2),RIGHT('0' + Convert(Varchar(2),Month(H.REG_DATE)),2)) as Period ,
 H.insurercode,H.RPT_OFC_NM AS Description,
   H.reg_date, H.UNDERWRITING_YEAR, K1CURRENCY_CODE,H.FINANCIAL_LOB, H.T9_CODE,H.T7_CODE AS SunBranchCode , H.aslob, 	   CASE WHEN H.InsurerCode IN ('LSS','LSL') THEN 1 ELSE 0 END AS Lloydsflag,
H.AdjustmentType,

	   CASE WHEN H.insurercode IN ( 'LSL','AUR','ARL') THEN ''
			WHEN H.insurercode = 'LSS' AND T8_CODE = 'OFSG' THEN 'OFGTF'
			WHEN H.insurercode = 'ALB' AND T8_CODE = 'SGTF' THEN 'MYTF'
			WHEN H.insurercode = 'ALB' AND T8_CODE = 'OFSG' THEN 'OFGTF'
            WHEN H.insurercode = 'ASP' AND T8_CODE = 'OFSG' THEN 'OFGTF'
            WHEN T8_CODE = 'Uncoded' THEN ''
            ELSE isnull(T8_CODE ,'') 
         END AS T8_CODE,
/*-----*/
		     SUM(ISNULL(SUMMABLE_funds_withheld_premium,0))  funds_withheld_premium,
			  SUM(ISNULL(SUMMABLE_funds_released_premium,0))   funds_released_premium, 
			   0.00   funds_released_losses, 
			    SUM(ISNULL(SUMMABLE_funds_withheld_losses,0)) funds_withheld_losses, 
				 SUM(ISNULL(SUMMABLE_deferred_withheld,0)) deferred_withheld,
				  SUM(ISNULL(SUMMABLE_deferred_released,0))      deferred_released,    --SUMMABLE_deferred_released changed to +
   SUM(ISNULL(SUMMABLE_funds_withheld_premium_USD,0))   funds_withheld_premium_USD,  
    SUM(ISNULL(SUMMABLE_funds_released_premium_USD,0)) funds_released_premium_USD,
	 0.00  funds_released_losses_USD,
	  SUM(ISNULL(SUMMABLE_funds_withheld_losses_USD,0)) funds_withheld_losses_USD,
	   SUM(ISNULL(SUMMABLE_deferred_withheld_USD,0))  deferred_withheld_USD,
	    SUM(ISNULL(SUMMABLE_deferred_released_USD,0)) deferred_released_USD, -- as FundHeld_Premium_USD, -- SUMMABLE_deferred_released_USD changed to +

--  SUM(ISNULL(SUMMABLE_funds_withheld_premium,0)   ) as FundHeld_Premium_OC,   -- Added RIP to deduct
--  SUM(ISNULL(SUMMABLE_funds_withheld_premium_USD,0) ) as FundHeld_Premium_USD,  -- -- Added RIP USD to deduct
    SUM(ISNULL(SUMMABLE_funds_withheld_premium,0) + ISNULL(SUMMABLE_funds_released_premium,0)  + ISNULL(SUMMABLE_funds_withheld_losses,0) + ISNULL(SUMMABLE_deferred_withheld,0) + ISNULL(SUMMABLE_deferred_released,0)  ) as FundHeld_Premium_OC,    --SUMMABLE_deferred_released changed to +
  SUM(ISNULL(SUMMABLE_funds_withheld_premium_USD,0)  + ISNULL(SUMMABLE_funds_released_premium_USD,0)  + ISNULL(SUMMABLE_funds_withheld_losses_USD,0) + ISNULL(SUMMABLE_deferred_withheld_USD,0) + ISNULL(SUMMABLE_deferred_released_USD,0) ) as FundHeld_Premium_USD, -- SUMMABLE_deferred_released_USD changed to +

  -- - ISNULL(SUMMABLE_funds_released_losses,0)
  --  - ISNULL(SUMMABLE_funds_released_losses_USD,0)

  --SUM(ISNULL(SUMMABLE_funds_withheld_premium_USD,0))/ SUM(ISNULL(SUMMABLE_funds_withheld_premium,1)  )
  0.00 as conv_rate
  FROM EDW_PREPROD.dbo.RS_TIRS_UNDERWRITING H
  left join EDW_PREPROD.dbo.MAP_CONTRACT_EDW M on H.contracT_NBR=M.contract_NBR and M.cntrct_Sec='$NOOID'
  LEFT JOIN (SELECT distinct TIRS_CURRENCY_CODE, K1CURRENCY_CODE FROM EDW_PREPROD.dbo.EDW_TIRS_ROE) R on H.TIRS_ORIG_CURR_CD=  R.TIRS_CURRENCY_CODE
  --LEFT JOIN (SELECT contract_NBR, premiumICP FROM EDW_PREPROD..MAP_CONTRACT_EDW WHERE cntrct_SEC ='$NOOID') ICP ON H.CONTRACT_NBR=ICP.CONTRACT_NBR
  LEFT JOIN DM_DataStandard.tirs.LegalEntity L ON H.RPT_OFC_NM=L.rpt_ofc_nm AND H.Source='TIRS'
  outer APPLY EDW_PREPROD.dbo.GET_TIRS_ICP (IIF(source='openbox','AWAL',L.insurercode),H.RPT_OFC_NM,H.UNDERWRITING_YEAR, H.ICP_CEDED_FLG) ICP
  outer APPLY EDW_PREPROD.dbo.GET_COMMISSION_ICP(IIF(source='openbox','AWAL',L.insurercode),H.Source,'' ,H.UNDERWRITING_YEAR , M.EFF_DT) COMMISSIONICP
  where 1=1 
--  and (SUMMABLE_WRTN_PREM_Reinstatement_Premium =0 or  SUMMABLE_WRTN_PREM_Reinstatement_Premium_USD =0)

  --and reg_Date between '6/1/2014' and '6/1/2014'
  --and M.insurercode in ('LSL','LSS')
  --and SOURCE='TIRS'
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
		ICP.premiumICP,
    H.reg_date, H.UNDERWRITING_YEAR, K1CURRENCY_CODE,H.FINANCIAL_LOB, H.T8_CODE, H.T9_CODE, H.T7_CODE ,H.aslob, H.insurercode 
 ,H.AdjustmentType,H.RPT_OFC_NM
 ,		COMMISSIONICP.CommissionICP,
		COMMISSIONICP.FetICP

		having (SUM(ISNULL(SUMMABLE_funds_withheld_premium,0))  !=0 or 
			  SUM(ISNULL(SUMMABLE_funds_released_premium,0))   !=0 or  
 			    SUM(ISNULL(SUMMABLE_funds_withheld_losses,0)) !=0 or  
				 SUM(ISNULL(SUMMABLE_deferred_withheld,0)) !=0 or 
				  SUM(ISNULL(SUMMABLE_deferred_released,0)) !=0     or 
   SUM(ISNULL(SUMMABLE_funds_withheld_premium_USD,0))   !=0 or 
    SUM(ISNULL(SUMMABLE_funds_released_premium_USD,0)) !=0  or 
		  SUM(ISNULL(SUMMABLE_funds_withheld_losses_USD,0)) !=0 or
	   SUM(ISNULL(SUMMABLE_deferred_withheld_USD,0))  !=0 or 
	    SUM(ISNULL(SUMMABLE_deferred_released_USD,0)) !=0  )
--  having SUM(ISNULL(SUMMABLE_WRTN_PREM_ALL_DOC_TYPES_USD,0) - ISNULL(H.SUMMABLE_NO_CLM_RBT_USD,0)) <> 0  and SUM(ISNULL(SUMMABLE_WRTN_PREM_ALL_DOC_TYPES,0) - ISNULL(H.SUMMABLE_NO_CLM_RBT,0) ) <> 0
  --order by Period,insurercode ,reg_date ,UNDERWRITING_YEAR ,K1CURRENCY_CODE,FINANCIAL_LOB ,T9_CODE,SunBranchCode

  








