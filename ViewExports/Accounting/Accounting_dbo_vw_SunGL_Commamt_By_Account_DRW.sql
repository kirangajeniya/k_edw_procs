



Create View [dbo].[vw_SunGL_Commamt_By_Account_DRW] 
as 
/**********************************************************************************
**     Name:  [dbo].[vw_SurCharge_By_Account_DRW] 
**     Desc:   This summarizes Surcharge Transactions            
**               
**                      
**		   
**
**     Date:         Author:              Description:
**     ----------    ------------         -------------------------------------
**     03/29/2010   CJ				          Initial Version
**
**********************************************************************************/
SELECT
       RIGHT(CONVERT(varchar,Policy_TRX_Booking_Date,101),4) + '0' + 
       LEFT(CONVERT(varchar,Policy_TRX_Booking_Date,101),2) as Accounting_Period,
       Financial_Product_Grp												as FinProdGrpCd,
       SunGLBranchCode														as BranchCD,
       ASLOB																		as ASLOB,
       POLICY_ACCOUNT_STATE											as PolicyState,
       pol.SUBBUSINESSTYPE												as BusinessType, 
       CASE pol.SUBREINSURANCEONLY
              WHEN 'Y' THEN 'A'
              ELSE 'D'
       END																		as AssumedDirect, 
       AWLOBCODE																as Line_Of_Business,
       Null																			as AccountNumber,
       legal.SunGLLegalEntityCode											as Company,
       --Cast(MISCFEEAMT as decimal(16,2))								as Amount
       --Cast(SURCHARGEAMT as decimal(16,2))                      as Amount
       --Cast(TAXAMT as decimal(16,2))                                as Amount
       Cast(COMMAMT as decimal(16,2))                             as Amount
       --Cast(Premamt as decimal(16,2))                                as Amount  
FROM
       SRC_DRW_DB.dbo.v_EDW_Transactions_All trans
LEFT JOIN
       SRC_DRW_DB.dbo.V_EDW_SUBMISSION_FULL_WITH_CDC pol
              on trans.POLICY_SUBID = pol.SUBID
LEFT JOIN
       DM_DataStandard.AR.LegalEntityMapSunGL legal
              on trans.CARRIER_ABBREV = legal.LegalEntityCode
LEFT JOIN
       DM_DataStandard.Genius.BranchMapSunGL bran
              on trans.BranchDesc = bran.BranchCode
WHERE
   -- Cast(MISCFeeAmt as  decimal(16,2))  <> 0
   -- Cast(SURCHARGEAMT as decimal(16,2))  <> 0	
   --  Cast(TAXAMT as decimal(16,2))  <> 0	
   Cast(CommAmt as decimal(16,2))  <> 0
   --or  Cast(PremAmt as decimal(16,2))  <> 0				
				
			
			


