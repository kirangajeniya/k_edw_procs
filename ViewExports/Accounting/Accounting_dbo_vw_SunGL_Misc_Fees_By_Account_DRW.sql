CREATE View [dbo].[vw_SunGL_Misc_Fees_By_Account_DRW] 
as 
/**********************************************************************************
**     Name:  [dbo].[vw_Misc_Fees_By_Account_DRW] 
**     Desc:   This summarizes Misc Fees Transactions using the 
**                 Bill Payment Amount from the Bill Payment table as a source for the totals.
**               
**     Views:	
**					dbo.vw_Misc_Fees_By_Account_DRW   -- Debit Transactions
**                      
**		Used By the usp_Insert_Subledger_DRW to insert summarized Cash AR Treatments to the SubLedger Table    
**
**     Date:         Author:              Description:
**     ----------    ------------         -------------------------------------
**     03/29/2010   CJ				          Initial Version
**     05/14/2012   VB				          Changed the view to pick data from [SRC_DRW_DB].[dbo].[V_EDW_TRANSACTIONS_FULL_WITH_CDC] instead of SRC_DRW_DB.dbo.v_EDW_Transactions_All trans
**     06/14/2012   VB				          Changed Business Type and AssumedDirect to use Transactional data rather than Policy Data
**     07/02/2012   VB				          Typo in AssumedDirect Column Name
**     07/19/2012   VB				          Added the Original Currency Columns ORIGINALMISCFEECURRENCY and ORIGINAL_CURRENCY_CODE to the View.
**     05/06/2013   VB				          Added AWW Logic and also updated T7 Branch to consider Affiliate
**     03/04/2013   VB				          Qualified the column "ORIGINAL_CURRENCY_CODE" to have the table alias.
**
**********************************************************************************/
SELECT
       RIGHT(CONVERT(varchar,Policy_TRX_Booking_Date,101),4) + '0' + 
       LEFT(CONVERT(varchar,Policy_TRX_Booking_Date,101),2) as Accounting_Period,
       Financial_Product_Grp												as FinProdGrpCd,
       Case
				When isNULL(AP.AwwFlag,'N') = 'Y' And AP.MasterAffiliateFlag = 'A' Then branAff.BranchCode Collate Latin1_General_CI_AI
				ELSE bran.BranchCode
		END as BranchCD,
       --SunGLBranchCode														as BranchCD,
       ASLOB																		as ASLOB,
       POLICY_ACCOUNT_STATE											as PolicyState,
       --pol.SUBBUSINESSTYPE as BusinessType, 
       trans.BUSINESSTYPECODE as BusinessType,
       --CASE pol.SUBREINSURANCEONLY WHEN 'Y' THEN 'A' ELSE 'D' END as AssumedDirect, 
       CASE trans.AssumedBusiness WHEN 'Y' THEN 'A' ELSE 'D' END as AssumedDirect,
       AWLOBCODE																as Line_Of_Business,
       Null																			as AccountNumber,
       legal.SunGLLegalEntityCode											as Company,
       Cast(MISCFEEAMT as decimal(16,2))								as Amount,
       Cast(ORIGINALMISCFEECURRENCY as decimal(16,2))								as OtherAmount,
       trans.ORIGINAL_CURRENCY_CODE ConversionCode
       --Cast(SURCHARGEAMT as decimal(16,2))                      as Amount,
       --Cast(TAXAMT as decimal(16,2))                                as Amount,
       --Cast(COMMAMT as decimal(16,2))                             as Amount,
       --Cast(Premamt as decimal(16,2))                                as Amount 
       ,Convert(Varchar(15),Case
					When isNULL(AP.AwwFlag,'N') = 'Y' Then
						--AWW Policy
						Case 
							When AP.MasterAffiliateFlag = 'M' Then
								trans.BUSINESSTYPECODE + 'M'
							When AP.MasterAffiliateFlag = 'A' Then
								--Need to know the Branch of Master Policy
								APAE.AFFILIATE_GL_T1CODE Collate Latin1_General_CI_AI
						End
					Else
						--Not AWW Policy
						--Do the Regular thing for T1
						trans.BUSINESSTYPECODE
				End)
				as USE_ANAL_T1
				,isNULL(AP.AwwFlag,'N') as AWWFLAG        
FROM
       [SRC_DRW_DB].[dbo].[V_EDW_TRANSACTIONS_FULL_WITH_CDC] trans
LEFT JOIN
       SRC_DRW_DB.dbo.V_EDW_SUBMISSION_FULL_WITH_CDC pol
              on trans.POLICY_SUBID = pol.SUBID
LEFT JOIN
       DM_DataStandard.AR.LegalEntityMapSunGL legal
              on trans.CARRIER_ABBREV = legal.LegalEntityCode
LEFT JOIN -- New Join Updated 07/15/2013
       DM_DataStandard.SunGL.BranchMap bran
              on trans.TRXBRANCHBUCODE = bran.EDWBranchCode
              And
				Case
					When trans.BUSINESSTYPECODE = 'S' Then 'Specialty'
					When trans.BUSINESSTYPECODE = 'B' Then 'Brokerage'
				End = bran.EdwBusinessType
--AWW Logic Tables
	Left Outer Join EDW_PREPROD.dbo.ATT_PLCY_EDW AP
		ON trans.POLICY_NUMBER + '/' + trans.POLICY_SUBID = AP.PLCY_NBR	Collate SQL_Latin1_General_CP1_CI_AS		
	Left Outer Join DM_DataStandard.SunGL.BusinessTypeMap BTM
		on BTM.EdwBusinessTypeCode = AP.US_BUSINESS_TYPE Collate Latin1_General_CI_AI
	Left Outer Join EDW_PREPROD.dbo.ATT_PLCY_AFFILIATE_EDW APAE
		on APAE.PLCY_NBR = AP.PLCY_NBR Collate Latin1_General_CI_AI  
LEFT JOIN
       DM_DataStandard.SunGL.BranchMap branAff
              on APAE.AFFILIATE_BRANCH_CD Collate Latin1_General_CI_AI = branAff.EDWBranchCode
				And APAE.AFFILIATE_BUSINESSTYPE_NAME Collate Latin1_General_CI_AI = branAff.EdwBusinessType            
WHERE
       Cast(MISCFeeAmt as  decimal(16,2))  <> 0
   --or  Cast(SURCHARGEAMT decimal(16,2))  <> 0	
   --or  Cast(TAXAMT decimal(16,2))  <> 0	
   --or  Cast(CommAmt decimal(16,2))  <> 0
   --or  Cast(PremAmt decimal(16,2))  <> 0

