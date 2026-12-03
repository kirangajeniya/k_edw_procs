-- Database: Accounting
-- Schema: dbo
-- Procedure: usp_Get_CededCaseReserve_Data



CREATE Procedure [dbo].[usp_Get_CededCaseReserve_Data]
	(
		@intPeriodMonth Int,		
		@intPeriodYear Int,
		@strReserveType Varchar(25),
		@strDataSrc Varchar(10)  
	)
AS
/*
*************************************************************************************************
* Database Name: Accounting
* Procedure Name: dbo.usp_Get_CededCaseReserve_Data
* Description: Gets the Ceded Case Reserve Data for a Particular Period and Reserve Type which is passed to the Procedure.
* Input Parameters:	@intPeriodMonth,@intPeriodYear,@intReserveType
* Output Parameters: None. Returns a Data Resultset  

Execution:
	Exec dbo.usp_Get_CededCaseReserve_Data 1,2010,'IND'
	
* Version History:
* -----------------------------------------------------------------------------------------------------------
* Date		Name				Version			Comments
* -----------------------------------------------------------------------------------------------------------
* 09/25/10	Vikram Bade			1.00		Initial Script Development to get Ceded Case Reserves
* 12/07/10	D Blyden			1.01		Add SubjectToPooling logic
* 04/21/11	Vikram Bade						Added to Subversion
* 07/21/11	Vikram Bade						Added Subject to ICP Logic for AWU and NUI
* 08/02/11	Vikram Bade						During month-end, the procedure gave an error from SSIS package as No Row Set being returned. Need to add "SET NOCOUNT ON"
* 03/20/12	Vikram Bade						Updated the Query to get the Case Reserves to "RDC.CLM_TXN_HDR Like 'PROCEDE-RIR%'" as per Procede Data
* 07/30/12	Vikram Bade						Added Other Amount Columns
* 09/12/12	Vikram Bade						Big Change, Added Genius Block and also split IVOS to US and INT. Using @strDataSrc to check what to use.
* 10/26/12	Vikram Bade						Removed Procede Schema Tables to point to WHSUSR.
* 01/22/13	Vikram Bade						Fixed Line of Business Case Statement for GENIUS
* 02/25/13	Vikram Bade						Update Genius Logic to consider SUB/SAL as IND insteaad of LAE
* 05/10/13	Vikram Bade						Added AWW Logic to the MIX.
* 06/20/13	Vikram Bade						Added T8 logic for LSS
* 07/14/14	Darshan Patel					Changed the logic for AccidentYear
* 09/16/14  David Zhou                      Changed the join condition with LE_Map, replace MPD.INSRD_CD with RDC.TRANSACTION_INS_CD
* 03/13/15  Darshan Patel                   Changed the logic for LineOfBusiness for Canada Energy Project
* -----------------------------------------------------------------------------------------------------------
*************************************************************************************************
*/

SET NOCOUNT ON

 
 

Begin Try 
		Declare @ErrorMessage varchar(2000)
				  ,@ErrorSeverity 	int 
				  ,@ErrorState	    int
			  
		Set @ErrorMessage =  '  '  
		Set @ErrorSeverity = 0
		Set @ErrorState = 0	
	


		If @strReserveType = 'DUMMY'
		BEGIN

					SELECT			
						MPD.INSRD_CD as  LegalEntity,
						MPD.INSRD_CD as  EdwLegalEntityCode,
						Convert(Varchar(30),RTRIM(UPPER(CASE WHEN MPD.PLCY_PROD_DEPT_CD = 'P1' THEN MPD.PLCY_LOB_CD ELSE MPD.PLCY_PROD_DEPT_CD END))) as LineOfBusiness,
						Convert(Varchar(15),MCE.FINPRODGRP) FINPRODGRP,
						MPD.RISK_LOC_ST_CD AS STATECODE,
						MPD.RISK_LOC_ST_NAME AS STATENAME,
						RDC.ORIG_ORIG_CURR_OID,
						Convert(Varchar(5),ORGCUR.ORIG_CURR_CD) AS CONVERSIONCODE,
						convert(varchar, MCE.ACCIDENT_DATE, 112)AS DATEOFLOSS,
						CAST(CASE
							When Convert(Varchar(4),YEAR(MCE.ACCIDENT_DATE)) = YEAR(GETDATE())  Then ''
							Else Convert(Varchar(4),YEAR(MCE.ACCIDENT_DATE))
						END AS VARCHAR(4)) AS  ACCIDENTYEAR,
						--CAST (YEAR(MCE.ACCIDENT_DATE) AS VARCHAR(4)) AS ACCIDENTYEAR,
						UPPER(Left(RDC.CLM_TXN_ASLOB,15)) as ASLOB_CODE,
						MPD.BRANCH_CD,
						Convert(Varchar(15),MPD.ASSMD_DIRECT_CD) ASSMD_DIRECT_CD,
						CAST(ISNULL(RDC.CLM_PD_RI_USD,0) AS DECIMAL(15,3))  AS AMOUNT,
						CAST(ISNULL(RDC.CLM_PD_RI_ORIG,0) AS DECIMAL(15,3))  AS OTHERAMOUNT,
						MCE.CLMT_CODE as CLAIMNUMBER,
						AP.US_BUSINESS_TYPE ,
						ltrim(rtrim(Upper(MCE.CLAIM_SOURCE))) CLAIM_SOURCE,
						'' as T3 , 
						'' as T6,
						'' as T5,
						CONVERT(varchar(4),MT.YEAR__NAME)
						+ RIGHT('00' + CONVERT(varchar(2),MT.MONTH_OF_YEAR_CODE),2) 
						+ RIGHT('00' + CONVERT(varchar(2),MT.DAY_OF_MONTH_code),2) AS TransactionDate,
						RDC.PAYEE_OID AS PAYEE_ID,
						ACT2.BE_NAME Claim_Mvmt_Name,
						Convert(Varchar(25),MCE.CLM_MSTR_REF) CLAIMNO,--remove when invoice and 1099 data is in the RDC table
						MT.K2PERIOD_OF_TIME as ProcessedDate, --remove when invoice and 1099 data is in the RDC table
					   isnull(RDC.INVOICE_NUMBER,'') as INVOICE_NUMBER
					   ,'DUMMY' Type
					   	,CASE 
							WHEN MPD.INSRD_CD = 'DSI' and MPD.INCEPT__1 < '1/1/2010' THEN 1 
							ELSE 0 
						END SubjectToPooling
						,CASE
							WHEN MPD.INSRD_CD = 'DSI' and MPD.INCEPT__1 >= '1/1/2010' THEN 1
							WHEN MPD.INSRD_CD = 'DNA' and MPD.INCEPT__1 >= '10/20/2008' THEN 1
							WHEN MPD.INSRD_CD IN ('AWAU','AWTC','AWNAC','NUIC') and MPD.INCEPT__1 >= '1/1/2009' THEN 1
							ELSE 0 
						END SubjectToICP
						,CASE
							WHEN MPD.INSRD_CD = 'DSI' and MPD.INCEPT__1 between '10/20/2008' AND '12/31/2009' THEN 1 
							ELSE 0  
						END SubjectToICPAssumption
						,Convert(Varchar(10),'') as GEN_INT_T8
						,Convert(Varchar(4),YEAR(MPD.INCEPT__1)) GEN_INT_T1,UPPER(SubString(MPD.PLCY_TYPE_NAME,1,1)) GEN_INT_T9
				,Convert(Varchar(15),Case
							When isNULL(AP.AwwFlag,'N') = 'Y' Then
								--AWW Policy
								Case 
									When AP.MasterAffiliateFlag = 'M' Then
										BTM.BusinessTypeCode + 'M'
									When AP.MasterAffiliateFlag = 'A' Then
										--Need to know the Branch of Master Policy
										APAE.AFFILIATE_GL_T1CODE Collate Latin1_General_CI_AI
								End
							Else
								--Not AWW Policy
								--Do the Regular thing for T1
								BTM.BusinessTypeCode
						End)
				as USE_ANAL_T1
				,isNULL(AP.AwwFlag,'N') AWWFLAG
				,Convert(varchar(50), '') as Risk_CTY
				,RDC.TRANSACTIONICP	
					From EDW_PREPROD.dbo.MAP_POLICY_DIRECT MPD -- Get Policy Details
						Inner Join EDW_PREPROD.dbo.MAP_CLM_EDW MCE  -- Get Claim Details
								on MPD.BE_ID = MCE.MSTR_PLCY_PARENT
						Left Outer Join EDW_PREPROD.WHSUSR.RS_DIRECT_CLAIM RDC  -- Get Claim Transactions
								on RDC.CLM_SECT_OID = MCE.BE_ID		
						Inner Join	EDW_PREPROD.dbo.MAP_TIME MT	-- Get the Posting Date Details
								ON	MT.BE_ID = RDC.POSTING_DAY__OID
						Left Outer Join EDW_PREPROD.dbo.MAP_ORIGINAL_CURRENCY ORGCUR -- Get Original Currency Details
								on	ORGCUR.BE_ID = RDC.ORIG_ORIG_CURR_OID	
						Left Outer Join EDW_PREPROD.dbo.ATT_CLAIM_MVMT_TYPE_2 ACT2 -- Get Claim Movement Types
								on ACT2.BE_ID = RDC.CLAIM_MVMT_TYPE_2_OID
						--AWW Logic Tables
							Left Outer Join EDW_PREPROD.dbo.ATT_PLCY_EDW AP
								ON MPD.PLCY_NBR = AP.PLCY_NBR				
							Left Outer Join DM_DataStandard.SunGL.BusinessTypeMap BTM
								on BTM.EdwBusinessTypeCode = AP.US_BUSINESS_TYPE Collate Latin1_General_CI_AI
							Left Outer Join EDW_PREPROD.dbo.ATT_PLCY_AFFILIATE_EDW APAE
								on APAE.PLCY_NBR = AP.PLCY_NBR Collate Latin1_General_CI_AI	 
					WHERE
							MT.MONTH_OF_YEAR_CODE = CAST(@intPeriodMonth AS VARCHAR(6)) -- Month
							And MT.YEAR__NAME = CAST(@intPeriodYear AS VARCHAR(6)) -- Year
							And RDC.CLM_TXN_HDR Like 'DCPRI%' -- PAYMENTS
							And RDC.CLM_PD_RI_USD <> 0 -- Apply filter to only get RI Paid Transactions
							And MCE.CLAIM_SOURCE = 'iVOS'
							And MCE.CLM_MSTR_REF <> '-9999'
							And MCE.CLM_SECT <> '$NOOID'
							And ACT2.END_DATE = '12/31/9999' 
							And ACT2.CLM_MVMT_TYP2_CD <> '-9999'
							And ACT2.CLM_MVMT_TYP2_CD = @strReserveType --'IND'
							
		END
		ELSE
		BEGIN
			IF @strDataSrc = 'IVOSUS'
			BEGIN
					--Drop the Temporary Table if it already exists.
					IF  EXISTS 
						(Select Name from tempdb.dbo.sysobjects where ID = Object_ID('tempdb..#Monthly_Paids') AND Type = 'U') 
					BEGIN
						DROP TABLE #Monthly_Paids
					END
					
					--Drop the Temporary Table if it already exists.
					IF  EXISTS 
						(Select Name from tempdb.dbo.sysobjects where ID = Object_ID('tempdb..#Monthly_Reserves') AND Type = 'U') 
					BEGIN
						DROP TABLE #Monthly_Reserves
					END
					
					--Drop the Temporary Table if it already exists.
					IF  EXISTS 
						(Select Name from tempdb.dbo.sysobjects where ID = Object_ID('tempdb..#Monthly_Cons_Reserves') AND Type = 'U') 
					BEGIN
						DROP TABLE #Monthly_Cons_Reserves
					END

					--Drop the Temporary Table if it already exists.
					IF  EXISTS 
						(Select Name from tempdb.dbo.sysobjects where ID = Object_ID('tempdb..#Monthly_Cons_Paids') AND Type = 'U') 
					BEGIN
						DROP TABLE #Monthly_Cons_Paids
					END
					
					--Drop the Temporary Table if it already exists.
					IF  EXISTS 
						(Select Name from tempdb.dbo.sysobjects where ID = Object_ID('tempdb..#FINAL_Snapshot') AND Type = 'U') 
					BEGIN
						DROP TABLE #FINAL_Snapshot
					END

					--Get the Indemnity Reserves for the Said Period
					SELECT			
						Convert(Varchar(10),UPPER(LE_Map.LegalEntityCode)) AS LegalEntity,
						MPD.INSRD_CD as  EdwLegalEntityCode,
						Convert(Varchar(30),RTRIM(UPPER(CASE WHEN MPD.PLCY_PROD_DEPT_CD = 'P1' THEN MPD.PLCY_LOB_CD ELSE MPD.PLCY_PROD_DEPT_CD END))) as LineOfBusiness,
						Convert(Varchar(15),MCE.FINPRODGRP) FINPRODGRP,
						
						case when MPD.RISK_LOC_CTRY_NAME='CANADA' Then CPM.Province_CD
						Else MPD.RISK_LOC_ST_CD Collate Latin1_General_CI_AI End AS STATECODE,
						
						MPD.RISK_LOC_ST_NAME AS STATENAME,
						RDC.ORIG_ORIG_CURR_OID,
						Convert(Varchar(5),ORGCUR.ORIG_CURR_CD) AS CONVERSIONCODE,
						convert(varchar, MCE.ACCIDENT_DATE, 112)AS DATEOFLOSS,
						CAST(CASE
							When Convert(Varchar(4),YEAR(MCE.ACCIDENT_DATE)) = YEAR(GETDATE())  Then ''
							Else Convert(Varchar(4),YEAR(MCE.ACCIDENT_DATE))
						END AS VARCHAR(4)) AS  ACCIDENTYEAR,
						--CAST (YEAR(MCE.ACCIDENT_DATE) AS VARCHAR(4)) AS ACCIDENTYEAR,
						UPPER(Left(RDC.CLM_TXN_ASLOB,15)) as ASLOB_CODE,
						Convert(Varchar(30),Case
									When isNULL(AP.AwwFlag,'N') = 'Y' And AP.MasterAffiliateFlag = 'A' Then APAE.AFFILIATE_BRANCH_CD Collate Latin1_General_CI_AI
									Else MPD.BRANCH_CD
						END) as BRANCH_CD,
						Convert(Varchar(15),MPD.ASSMD_DIRECT_CD) ASSMD_DIRECT_CD,
   						CAST(ISNULL(RDC.CLM_RES_RI_USD,0) AS DECIMAL(15,3))  AS AMOUNT,
   						CAST(ISNULL(RDC.CLM_RES_RI_ORIG,0) AS DECIMAL(15,3))  AS OTHERAMOUNT,
						MCE.CLMT_CODE as CLAIMNUMBER,
						AP.US_BUSINESS_TYPE ,
						ltrim(rtrim(Upper(MCE.CLAIM_SOURCE))) CLAIM_SOURCE,
						'' as T3 , 
						'' as T6,
						'' as T5,
						CONVERT(varchar(4),MT.YEAR__NAME)
						+ RIGHT('00' + CONVERT(varchar(2),MT.MONTH_OF_YEAR_CODE),2) 
						+ RIGHT('00' + CONVERT(varchar(2),MT.DAY_OF_MONTH_code),2) AS TransactionDate,
						RDC.PAYEE_OID AS PAYEE_ID,
						CASE WHEN ACT2.BE_NAME in ('Subrogation','Salvage') THEN 'Indemnity'
						Else ACT2.BE_NAME
						END Claim_Mvmt_Name,
						--ACT2.BE_NAME Claim_Mvmt_Name,
						Convert(Varchar(25),MCE.CLM_MSTR_REF) CLAIMNO,--remove when invoice and 1099 data is in the RDC table
						MT.K2PERIOD_OF_TIME as ProcessedDate, --remove when invoice and 1099 data is in the RDC table
					   isnull(RDC.INVOICE_NUMBER,'') as INVOICE_NUMBER,
						CASE 
							WHEN MPD.INSRD_CD = 'DSI' and MPD.INCEPT__1 < '1/1/2010' THEN 1 
							ELSE 0 
						END SubjectToPooling
						,CASE
							WHEN MPD.INSRD_CD = 'DSI' and MPD.INCEPT__1 >= '1/1/2010' THEN 1
							WHEN MPD.INSRD_CD = 'DNA' and MPD.INCEPT__1 >= '10/20/2008' THEN 1
							WHEN MPD.INSRD_CD IN ('AWAU','AWTC','AWNAC','NUIC') and MPD.INCEPT__1 >= '1/1/2009' THEN 1
							ELSE 0 
						END SubjectToICP
						,CASE
							WHEN MPD.INSRD_CD = 'DSI' and MPD.INCEPT__1 between '10/20/2008' AND '12/31/2009' THEN 1 
							ELSE 0  
						END SubjectToICPAssumption
						,Convert(Varchar(10),'') as GEN_INT_T8
						,Convert(Varchar(4),YEAR(MPD.INCEPT__1)) GEN_INT_T1,UPPER(SubString(MPD.PLCY_TYPE_NAME,1,1)) GEN_INT_T9
						,Convert(Varchar(15),Case
									When isNULL(AP.AwwFlag,'N') = 'Y' Then
										--AWW Policy
										Case 
											When AP.MasterAffiliateFlag = 'M' Then
												BTM.BusinessTypeCode + 'M'
											When AP.MasterAffiliateFlag = 'A' Then
												--Need to know the Branch of Master Policy
												APAE.AFFILIATE_GL_T1CODE Collate Latin1_General_CI_AI
										End
									Else
										--Not AWW Policy
										--Do the Regular thing for T1
										BTM.BusinessTypeCode
								End)
						as USE_ANAL_T1
						,isNULL(AP.AwwFlag,'N') AWWFLAG	
						,ISNULL(MPD.RISK_LOC_CTRY_NAME, '') as Risk_CTY 
						,RDC.TRANSACTIONICP																
					Into #Monthly_Reserves
					From EDW_PREPROD.dbo.MAP_POLICY_DIRECT MPD -- Get Policy Details
				
						Inner Join EDW_PREPROD.dbo.MAP_CLM_EDW MCE  -- Get Claim Details
							on MPD.BE_ID = MCE.MSTR_PLCY_PARENT
						Left Outer Join EDW_PREPROD.WHSUSR.RS_DIRECT_CLAIM RDC -- Get Claim Transations
							on RDC.CLM_SECT_OID = MCE.BE_ID		
						Inner Join  DM_DataStandard.SunGL.LegalEntityMap LE_Map
								on LE_Map.EdwLegalEntityCode = RDC.TRANSACTION_INS_CD Collate Latin1_General_CI_AI	
						Inner Join	EDW_PREPROD.dbo.MAP_TIME MT	-- Get Posting Date Details to apply Filter
							ON	MT.BE_ID = RDC.POSTING_DAY__OID
						Left Outer Join EDW_PREPROD.dbo.MAP_ORIGINAL_CURRENCY ORGCUR -- Get Original Currency Code
							on	ORGCUR.BE_ID = RDC.ORIG_ORIG_CURR_OID	
						Left Outer Join EDW_PREPROD.dbo.ATT_CLAIM_MVMT_TYPE_2 ACT2 -- Get Movement Type
							on ACT2.BE_ID = RDC.CLAIM_MVMT_TYPE_2_OID
						--AWW Logic Tables
							Left Outer Join EDW_PREPROD.dbo.ATT_PLCY_EDW AP
								ON MPD.PLCY_NBR = AP.PLCY_NBR				
							Left Outer Join DM_DataStandard.SunGL.BusinessTypeMap BTM
								on BTM.EdwBusinessTypeCode = AP.US_BUSINESS_TYPE Collate Latin1_General_CI_AI
							Left Outer Join EDW_PREPROD.dbo.ATT_PLCY_AFFILIATE_EDW APAE
								on APAE.PLCY_NBR = AP.PLCY_NBR Collate Latin1_General_CI_AI	
								
						Left outer join  DM_DataStandard.SunGL.CanadaProvinceMap CPM 
						        on MPD.RISK_LOC_ST_CD Collate Latin1_General_CI_AI = CPM.EDWLocationCode
					WHERE
							MT.MONTH_OF_YEAR_CODE = CAST(@intPeriodMonth AS VARCHAR(6)) -- Period Month
							And MT.YEAR__NAME = CAST(@intPeriodYear AS VARCHAR(6)) -- Period Year
							--And RDC.CLM_TXN_HDR Like 'DCRRI%' -- RESERVES
							And RDC.CLM_TXN_HDR Like 'PROCEDE-RIR%'
							And RDC.CLM_RES_RI_USD <> 0 -- Get Only RI Reserve Transactions.
							And MCE.CLAIM_SOURCE = 'iVOS'
							And MCE.CLM_MSTR_REF <> '-9999'
							And MCE.CLM_SECT <> '$NOOID'
							And ACT2.END_DATE = '12/31/9999' 
							And ACT2.CLM_MVMT_TYP2_CD <> '-9999'
							And ACT2.CLM_MVMT_TYP2_CD = @strReserveType --'IND'
							AND LE_Map.LegalEntityCode IN ('DSI','DNA','AWU','NUI','AUR','ARM','DCS','DPR','DCI','DCT')
							--AND ACT2.BE_NAME in ('Subrogation','Salvage')

							
						--Consolidate the Reserves into Temporary Table by grouping by all the columns in the table:
						Select
								MR.LegalEntity
								,MR.EdwLegalEntityCode
								,MR.LineOfBusiness
								,MR.FINPRODGRP
								,MR.STATECODE
								,MR.STATENAME
								,MR.ORIG_ORIG_CURR_OID
								,MR.CONVERSIONCODE
								,MR.DATEOFLOSS
								,MR.ACCIDENTYEAR
								,MR.ASLOB_CODE
								,MR.Branch_CD
								,MR.ASSMD_DIRECT_CD
								,Sum(MR.Amount) Amount
								,Sum(MR.OtherAmount) OtherAmount
								,MR.CLAIMNUMBER
								,MR.US_Business_Type
								,MR.CLAIM_SOURCE
								,'' as T3
								,'' as T6
								,'' as T5
								,MR.TRANSACTIONDATE
								,MR.PAYEE_ID
								,MR.CLAIMNO
								,MR.PROCESSEDDATE
								,MR.INVOICE_NUMBER
								,MR.Claim_Mvmt_Name
								,MR.SubjectToPooling
								,MR.SubjectToICP
								,MR.SubjectToICPAssumption
								,MR.GEN_INT_T8
								,MR.GEN_INT_T1
								,MR.GEN_INT_T9
								,MR.USE_ANAL_T1
								,MR.AWWFLAG
								,MR.Risk_CTY
								,MR.TRANSACTIONICP
						Into #Monthly_Cons_Reserves
						FROM #Monthly_Reserves MR
						Group By
								MR.LegalEntity
								,MR.EdwLegalEntityCode
								,MR.LineOfBusiness
								,MR.FINPRODGRP
								,MR.STATECODE
								,MR.STATENAME
								,MR.ORIG_ORIG_CURR_OID
								,MR.CONVERSIONCODE
								,MR.DATEOFLOSS
								,MR.ACCIDENTYEAR
								,MR.ASLOB_CODE
								,MR.Branch_CD
								,MR.ASSMD_DIRECT_CD
								,MR.CLAIMNUMBER
								,MR.US_Business_Type
								,MR.CLAIM_SOURCE
								,MR.TRANSACTIONDATE
								,MR.PAYEE_ID
								,MR.CLAIMNO
								,MR.PROCESSEDDATE
								,MR.INVOICE_NUMBER
								,MR.Claim_Mvmt_Name
								,MR.SubjectToPooling
								,MR.SubjectToICP
								,MR.SubjectToICPAssumption
								,MR.GEN_INT_T8
								,MR.GEN_INT_T1
								,MR.GEN_INT_T9
								,MR.USE_ANAL_T1
								,MR.AWWFLAG	
								,MR.Risk_CTY
								,MR.TRANSACTIONICP												
							
						
						--Finally, get all the transactions into the Final Table
						
						Select
								MR.LegalEntity
								,MR.EdwLegalEntityCode
								,MR.LineOfBusiness
								,MR.FINPRODGRP
								,MR.STATECODE
								,MR.STATENAME
								,MR.ORIG_ORIG_CURR_OID
								,MR.CONVERSIONCODE
								,MR.DATEOFLOSS
								,MR.ACCIDENTYEAR
								,MR.ASLOB_CODE
								,MR.Branch_CD
								,MR.ASSMD_DIRECT_CD
								,(MR.Amount) Amount
								,(MR.OtherAmount) OtherAmount
								,MR.CLAIMNUMBER
								,MR.US_Business_Type
								,MR.CLAIM_SOURCE
								,'' as T3
								,'' as T6
								,'' as T5
								,MR.TRANSACTIONDATE
								,MR.PAYEE_ID
								,MR.Claim_Mvmt_Name
								,MR.CLAIMNO
								,MR.PROCESSEDDATE
								,MR.INVOICE_NUMBER
								,'Res' Type
								,MR.SubjectToPooling
								,MR.SubjectToICP
								,MR.SubjectToICPAssumption	
								,MR.GEN_INT_T8
								,MR.GEN_INT_T1
								,MR.GEN_INT_T9
								,MR.USE_ANAL_T1
								,MR.AWWFLAG
								,MR.Risk_CTY
								,MR.TRANSACTIONICP												
							Into #FINAL_Snapshot
							FROM #Monthly_Cons_Reserves MR
						
						
						--Finally, get the Reserve Data passed to the SSIS package						
						Select * From #FINAL_Snapshot
			End
			ELSE IF @strDataSrc = 'IVOSINT'
			BEGIN
					--Drop the Temporary Table if it already exists.
					IF  EXISTS 
						(Select Name from tempdb.dbo.sysobjects where ID = Object_ID('tempdb..#Monthly_Paids_INT') AND Type = 'U') 
					BEGIN
						DROP TABLE #Monthly_Paids_INT
					END
					
					--Drop the Temporary Table if it already exists.
					IF  EXISTS 
						(Select Name from tempdb.dbo.sysobjects where ID = Object_ID('tempdb..#Monthly_Reserves_INT') AND Type = 'U') 
					BEGIN
						DROP TABLE #Monthly_Reserves_INT
					END
					
					--Drop the Temporary Table if it already exists.
					IF  EXISTS 
						(Select Name from tempdb.dbo.sysobjects where ID = Object_ID('tempdb..#Monthly_Cons_Reserves_INT') AND Type = 'U') 
					BEGIN
						DROP TABLE #Monthly_Cons_Reserves_INT
					END

					--Drop the Temporary Table if it already exists.
					IF  EXISTS 
						(Select Name from tempdb.dbo.sysobjects where ID = Object_ID('tempdb..#Monthly_Cons_Paids_INT') AND Type = 'U') 
					BEGIN
						DROP TABLE #Monthly_Cons_Paids_INT
					END
					
					--Drop the Temporary Table if it already exists.
					IF  EXISTS 
						(Select Name from tempdb.dbo.sysobjects where ID = Object_ID('tempdb..#FINAL_Snapshot_INT') AND Type = 'U') 
					BEGIN
						DROP TABLE #FINAL_Snapshot_INT
					END

					--Get the Indemnity Reserves for the Said Period
					SELECT			
						Convert(Varchar(10),UPPER(LE_Map.SunGLLegalEntityCode)) as  LegalEntity,
						MPD.INSRD_CD as  EdwLegalEntityCode,
						Convert(Varchar(30),RTRIM(UPPER(CASE WHEN MPD.PLCY_PROD_DEPT_CD = 'P1' THEN MPD.PLCY_LOB_CD ELSE MPD.PLCY_PROD_DEPT_CD END))) as LineOfBusiness,
						Convert(Varchar(15),MCE.FINPRODGRP) FINPRODGRP,
						MPD.RISK_LOC_ST_CD AS STATECODE,
						MPD.RISK_LOC_ST_NAME AS STATENAME,
						RDC.ORIG_ORIG_CURR_OID,
						Convert(Varchar(5),ORGCUR.ORIG_CURR_CD) AS CONVERSIONCODE,
						convert(varchar, MCE.ACCIDENT_DATE, 112)AS DATEOFLOSS,
						CAST(CASE
							When Convert(Varchar(4),YEAR(MCE.ACCIDENT_DATE)) = YEAR(GETDATE())  Then ''
							Else Convert(Varchar(4),YEAR(MCE.ACCIDENT_DATE))
						END AS VARCHAR(4)) AS  ACCIDENTYEAR,
						--CAST (YEAR(MCE.ACCIDENT_DATE) AS VARCHAR(4)) AS ACCIDENTYEAR,
						UPPER(Left(RDC.CLM_TXN_ASLOB,15)) as ASLOB_CODE,
						Convert(Varchar(30),Case
									When isNULL(AP.AwwFlag,'N') = 'Y' And AP.MasterAffiliateFlag = 'A' Then APAE.AFFILIATE_BRANCH_CD Collate Latin1_General_CI_AI
									Else MPD.BRANCH_CD
						END) as BRANCH_CD,
						Convert(Varchar(15),MPD.ASSMD_DIRECT_CD) ASSMD_DIRECT_CD,
   						CAST(ISNULL(RDC.CLM_RES_RI_USD,0) AS DECIMAL(15,3))  AS AMOUNT,
   						CAST(ISNULL(RDC.CLM_RES_RI_ORIG,0) AS DECIMAL(15,3))  AS OTHERAMOUNT,
						MCE.CLMT_CODE as CLAIMNUMBER,
						AP.US_BUSINESS_TYPE ,
						ltrim(rtrim(Upper(MCE.CLAIM_SOURCE))) CLAIM_SOURCE,
						'' as T3 , 
						'' as T6,
						'' as T5,
						CONVERT(varchar(4),MT.YEAR__NAME)
						+ RIGHT('00' + CONVERT(varchar(2),MT.MONTH_OF_YEAR_CODE),2) 
						+ RIGHT('00' + CONVERT(varchar(2),MT.DAY_OF_MONTH_code),2) AS TransactionDate,
						RDC.PAYEE_OID AS PAYEE_ID,
						CASE WHEN ACT2.BE_NAME in ('Subrogation','Salvage') THEN 'Indemnity'
						Else ACT2.BE_NAME
						END Claim_Mvmt_Name,
						--ACT2.BE_NAME Claim_Mvmt_Name,
						Convert(Varchar(25),MCE.CLM_MSTR_REF) CLAIMNO,--remove when invoice and 1099 data is in the RDC table
						MT.K2PERIOD_OF_TIME as ProcessedDate, --remove when invoice and 1099 data is in the RDC table
					   isnull(RDC.INVOICE_NUMBER,'') as INVOICE_NUMBER,
						CASE 
							WHEN MPD.INSRD_CD = 'DSI' and MPD.INCEPT__1 < '1/1/2010' THEN 1 
							ELSE 0 
						END SubjectToPooling
						,CASE
							WHEN MPD.INSRD_CD = 'DSI' and MPD.INCEPT__1 >= '1/1/2010' THEN 1
							WHEN MPD.INSRD_CD = 'DNA' and MPD.INCEPT__1 >= '10/20/2008' THEN 1
							WHEN MPD.INSRD_CD IN ('AWAU','AWTC','AWNAC','NUIC') and MPD.INCEPT__1 >= '1/1/2009' THEN 1
							ELSE 0 
						END SubjectToICP
						,CASE
							WHEN MPD.INSRD_CD = 'DSI' and MPD.INCEPT__1 between '10/20/2008' AND '12/31/2009' THEN 1 
							ELSE 0  
						END SubjectToICPAssumption
						,Convert(Varchar(10),'') as GEN_INT_T8
						,Convert(Varchar(4),YEAR(MPD.INCEPT__1)) GEN_INT_T1,UPPER(SubString(MPD.PLCY_TYPE_NAME,1,1)) GEN_INT_T9
						,Convert(Varchar(15),Case
									When isNULL(AP.AwwFlag,'N') = 'Y' Then
										--AWW Policy
										Case 
											When AP.MasterAffiliateFlag = 'M' Then
												BTM.BusinessTypeCode + 'M'
											When AP.MasterAffiliateFlag = 'A' Then
												--Need to know the Branch of Master Policy
												APAE.AFFILIATE_GL_T1CODE Collate Latin1_General_CI_AI
										End
									Else
										--Not AWW Policy
										--Do the Regular thing for T1
										BTM.BusinessTypeCode
								End)
						as USE_ANAL_T1
						,isNULL(AP.AwwFlag,'N') AWWFLAG
						,'' as Risk_CTY
						,RDC.TRANSACTIONICP																	
					Into #Monthly_Reserves_INT
					From EDW_PREPROD.dbo.MAP_POLICY_DIRECT MPD -- Get Policy Details
						--Inner Join  [DM_DataStandard].[Genius].[LegalEntityMapSunGL] LE_Map
							--DM_DataStandard.SunGL.LegalEntityMap LE_Map
						--	on LE_Map.LegalEntityCode = MPD.INSRD_CD Collate Latin1_General_CI_AI
						--	And LE_Map.BranchCode = MPD.BRANCH_CD Collate Latin1_General_CI_AI						
						Inner Join EDW_PREPROD.dbo.MAP_CLM_EDW MCE  -- Get Claim Details
							on MPD.BE_ID = MCE.MSTR_PLCY_PARENT
						Left Outer Join EDW_PREPROD.WHSUSR.RS_DIRECT_CLAIM RDC -- Get Claim Transations
							on RDC.CLM_SECT_OID = MCE.BE_ID		
						Inner Join	EDW_PREPROD.dbo.MAP_TIME MT	-- Get Posting Date Details to apply Filter
							ON	MT.BE_ID = RDC.POSTING_DAY__OID
						Left Outer Join EDW_PREPROD.dbo.MAP_ORIGINAL_CURRENCY ORGCUR -- Get Original Currency Code
							on	ORGCUR.BE_ID = RDC.ORIG_ORIG_CURR_OID	
						Left Outer Join EDW_PREPROD.dbo.ATT_CLAIM_MVMT_TYPE_2 ACT2 -- Get Movement Type
							on ACT2.BE_ID = RDC.CLAIM_MVMT_TYPE_2_OID
						--AWW Logic Tables
							Left Outer Join EDW_PREPROD.dbo.ATT_PLCY_EDW AP
								ON MPD.PLCY_NBR = AP.PLCY_NBR				
							Left Outer Join DM_DataStandard.SunGL.BusinessTypeMap BTM
								on BTM.EdwBusinessTypeCode = AP.US_BUSINESS_TYPE Collate Latin1_General_CI_AI
							Left Outer Join EDW_PREPROD.dbo.ATT_PLCY_AFFILIATE_EDW APAE
								on APAE.PLCY_NBR = AP.PLCY_NBR Collate Latin1_General_CI_AI	 
					Inner Join  [DM_DataStandard].[Genius].[LegalEntityMapSunGL] LE_Map
					--DM_DataStandard.SunGL.LegalEntityMap LE_Map
						on LE_Map.LegalEntityCode = RDC.TRANSACTION_INS_CD Collate Latin1_General_CI_AI
						And LE_Map.BranchCode = Case
									When isNULL(AP.AwwFlag,'N') = 'Y' And AP.MasterAffiliateFlag = 'A' Then APAE.AFFILIATE_BRANCH_CD  
									Else MPD.BRANCH_CD 	
						END Collate Latin1_General_CI_AI													
					WHERE
							MT.MONTH_OF_YEAR_CODE = CAST(@intPeriodMonth AS VARCHAR(6)) -- Period Month
							And MT.YEAR__NAME = CAST(@intPeriodYear AS VARCHAR(6)) -- Period Year
							--And RDC.CLM_TXN_HDR Like 'DCRRI%' -- RESERVES
							And RDC.CLM_TXN_HDR Like 'PROCEDE-RIR%'
							And RDC.CLM_RES_RI_USD <> 0 -- Get Only RI Reserve Transactions.
							And MCE.CLAIM_SOURCE = 'iVOS'
							And MCE.CLM_MSTR_REF <> '-9999'
							And MCE.CLM_SECT <> '$NOOID'
							And ACT2.END_DATE = '12/31/9999' 
							And ACT2.CLM_MVMT_TYP2_CD <> '-9999'
							And ACT2.CLM_MVMT_TYP2_CD = @strReserveType --'IND'
							AND LE_Map.SunGLLegalEntityCode NOT IN ('DSI','DNA','AWU','NUI','AUR','ARM','DCS','DPR','DCI','DCT')
							--and ACT2.BE_NAME in ('Subrogation','Salvage')
							
						--Consolidate the Reserves into Temporary Table by grouping by all the columns in the table:
						Select
								MR.LegalEntity
								,MR.EdwLegalEntityCode
								,MR.LineOfBusiness
								,MR.FINPRODGRP
								,MR.STATECODE
								,MR.STATENAME
								,MR.ORIG_ORIG_CURR_OID
								,MR.CONVERSIONCODE
								,MR.DATEOFLOSS
								,MR.ACCIDENTYEAR
								,MR.ASLOB_CODE
								,MR.Branch_CD
								,MR.ASSMD_DIRECT_CD
								,Sum(MR.Amount) Amount
								,Sum(MR.OtherAmount) OtherAmount
								,MR.CLAIMNUMBER
								,MR.US_Business_Type
								,MR.CLAIM_SOURCE
								,'' as T3
								,'' as T6
								,'' as T5
								,MR.TRANSACTIONDATE
								,MR.PAYEE_ID
								,MR.CLAIMNO
								,MR.PROCESSEDDATE
								,MR.INVOICE_NUMBER
								,MR.Claim_Mvmt_Name
								,MR.SubjectToPooling
								,MR.SubjectToICP
								,MR.SubjectToICPAssumption
								,MR.GEN_INT_T8
								,MR.GEN_INT_T1
								,MR.GEN_INT_T9
								,MR.USE_ANAL_T1
								,MR.AWWFLAG
								,Mr.Risk_CTY
								,MR.TRANSACTIONICP							
						Into #Monthly_Cons_Reserves_INT
						FROM #Monthly_Reserves_INT MR
						Group By
								MR.LegalEntity
								,MR.EdwLegalEntityCode
								,MR.LineOfBusiness
								,MR.FINPRODGRP
								,MR.STATECODE
								,MR.STATENAME
								,MR.ORIG_ORIG_CURR_OID
								,MR.CONVERSIONCODE
								,MR.DATEOFLOSS
								,MR.ACCIDENTYEAR
								,MR.ASLOB_CODE
								,MR.Branch_CD
								,MR.ASSMD_DIRECT_CD
								,MR.CLAIMNUMBER
								,MR.US_Business_Type
								,MR.CLAIM_SOURCE
								,MR.TRANSACTIONDATE
								,MR.PAYEE_ID
								,MR.CLAIMNO
								,MR.PROCESSEDDATE
								,MR.INVOICE_NUMBER
								,MR.Claim_Mvmt_Name
								,MR.SubjectToPooling
								,MR.SubjectToICP
								,MR.SubjectToICPAssumption
								,MR.GEN_INT_T8
								,MR.GEN_INT_T1
								,MR.GEN_INT_T9
								,MR.USE_ANAL_T1
								,MR.AWWFLAG
								,MR.Risk_CTY
								,MR.TRANSACTIONICP												
							
						
						--Finally, get all the transactions into the Final Table
						
						Select
								MR.LegalEntity
								,MR.EdwLegalEntityCode
								,MR.LineOfBusiness
								,MR.FINPRODGRP
								,MR.STATECODE
								,MR.STATENAME
								,MR.ORIG_ORIG_CURR_OID
								,MR.CONVERSIONCODE
								,MR.DATEOFLOSS
								,MR.ACCIDENTYEAR
								,MR.ASLOB_CODE
								,MR.Branch_CD
								,MR.ASSMD_DIRECT_CD
								,(MR.Amount) Amount
								,(MR.OtherAmount) OtherAmount
								,MR.CLAIMNUMBER
								,MR.US_Business_Type
								,MR.CLAIM_SOURCE
								,'' as T3
								,'' as T6
								,'' as T5
								,MR.TRANSACTIONDATE
								,MR.PAYEE_ID
								,MR.Claim_Mvmt_Name
								,MR.CLAIMNO
								,MR.PROCESSEDDATE
								,MR.INVOICE_NUMBER
								,'Res' Type
								,MR.SubjectToPooling
								,MR.SubjectToICP
								,MR.SubjectToICPAssumption
								,MR.GEN_INT_T8
								,MR.GEN_INT_T1
								,MR.GEN_INT_T9
								,MR.USE_ANAL_T1
								,MR.AWWFLAG
								,MR.Risk_CTY	
								,MR.TRANSACTIONICP												
								Into #FINAL_Snapshot_INT
							FROM #Monthly_Cons_Reserves_INT MR
						
						
						--Finally, get the Reserve Data passed to the SSIS package						
						Select * From #FINAL_Snapshot_INT
			End
			ELSE IF @strDataSrc = 'GENIUS'
			BEGIN
						--Drop the Temporary Table if it already exists.
					IF  EXISTS 
						(Select Name from tempdb.dbo.sysobjects where ID = Object_ID('tempdb..#Monthly_Paids_GEN') AND Type = 'U') 
					BEGIN
						DROP TABLE #Monthly_Paids_GEN
					END
					
					--Drop the Temporary Table if it already exists.
					IF  EXISTS 
						(Select Name from tempdb.dbo.sysobjects where ID = Object_ID('tempdb..#Monthly_Reserves_GEN') AND Type = 'U') 
					BEGIN
						DROP TABLE #Monthly_Reserves_GEN
					END
					
					--Drop the Temporary Table if it already exists.
					IF  EXISTS 
						(Select Name from tempdb.dbo.sysobjects where ID = Object_ID('tempdb..#Monthly_Cons_Reserves_GEN') AND Type = 'U') 
					BEGIN
						DROP TABLE #Monthly_Cons_Reserves_GEN
					END

					--Drop the Temporary Table if it already exists.
					IF  EXISTS 
						(Select Name from tempdb.dbo.sysobjects where ID = Object_ID('tempdb..#Monthly_Cons_Paids_GEN') AND Type = 'U') 
					BEGIN
						DROP TABLE #Monthly_Cons_Paids_GEN
					END
					
					--Drop the Temporary Table if it already exists.
					IF  EXISTS 
						(Select Name from tempdb.dbo.sysobjects where ID = Object_ID('tempdb..#FINAL_Snapshot_GEN') AND Type = 'U') 
					BEGIN
						DROP TABLE #FINAL_Snapshot_GEN
					END
						
					--Get the Indemnity Paids for the said Period into Temporary Table
					--Get the Indemnity Reserves for the Said Period
					SELECT			
						Convert(Varchar(10),UPPER(LE_Map.SunGLLegalEntityCode)) as  LegalEntity,
						MPD.INSRD_CD as  EdwLegalEntityCode,
						--UPPER(MPD.PLCY_PROD_DEPT_CD) as LineOfBusiness,
						Convert(Varchar(30),RTRIM(UPPER(CASE WHEN MPD.PLCY_PROD_DEPT_CD = 'P1' THEN MPD.PLCY_LOB_CD ELSE MPD.PLCY_PROD_DEPT_CD END))) as  LineOfBusiness,
						Convert(Varchar(15),MCE.FINPRODGRP) FINPRODGRP,
						MPD.RISK_LOC_ST_CD AS STATECODE,
						MPD.RISK_LOC_ST_NAME AS STATENAME,
						RDC.ORIG_ORIG_CURR_OID,
						Convert(Varchar(5),ORGCUR.ORIG_CURR_CD) AS CONVERSIONCODE,
						convert(varchar, MCE.ACCIDENT_DATE, 112)AS DATEOFLOSS,
						CAST(CASE
							When Convert(Varchar(4),YEAR(MCE.ACCIDENT_DATE)) = YEAR(GETDATE())  Then ''
							Else Convert(Varchar(4),YEAR(MCE.ACCIDENT_DATE))
						END AS VARCHAR(4)) AS  ACCIDENTYEAR,
						--CAST (YEAR(MCE.ACCIDENT_DATE) AS VARCHAR(4)) AS ACCIDENTYEAR,
						UPPER(Left(RDC.CLM_TXN_ASLOB,15)) as ASLOB_CODE,
						Convert(Varchar(30),Case
									When isNULL(AP.AwwFlag,'N') = 'Y' And AP.MasterAffiliateFlag IN('A','S') Then APAE.AFFILIATE_BRANCH_CD Collate Latin1_General_CI_AI
									Else MPD.BRANCH_CD
						END) as BRANCH_CD,
						Convert(Varchar(15),MPD.ASSMD_DIRECT_CD) ASSMD_DIRECT_CD,

						--CAST(ISNULL(RDC.CLM_RES_RI_USD,0) AS DECIMAL(15,3))  AS AMOUNT,

						Case when LE_Map.SunGLLegalEntityCode = 'ASG' Then CAST(ISNULL(RDC.CLM_RES_RI_ORIG,0) * GC.ExchangeRate / GC_SG.ExchangeRate AS DECIMAL(15,3))
						     When LE_Map.SunGLLegalEntityCode = 'AHO' Then CAST(ISNULL(RDC.CLM_RES_RI_ORIG,0) * GC.ExchangeRate / GC_HK.ExchangeRate AS DECIMAL(15,3))
                             Else CAST(ISNULL(RDC.CLM_RES_RI_USD,0) AS DECIMAL(15,3)) 
						End as AMOUNT,

   						CAST(ISNULL(RDC.CLM_RES_RI_ORIG,0) AS DECIMAL(15,3))  AS OTHERAMOUNT,
						MCE.CLMT_CODE as CLAIMNUMBER,
						AP.US_BUSINESS_TYPE ,
						ltrim(rtrim(Upper(MCE.CLAIM_SOURCE))) CLAIM_SOURCE,
						'' as T3 , 
						'' as T6,
						'' as T5,
						CONVERT(varchar(4),MT.YEAR__NAME)
						+ RIGHT('00' + CONVERT(varchar(2),MT.MONTH_OF_YEAR_CODE),2) 
						+ RIGHT('00' + CONVERT(varchar(2),MT.DAY_OF_MONTH_code),2) AS TransactionDate,
						RDC.PAYEE_OID AS PAYEE_ID,
						--ACT2.BE_NAME Claim_Mvmt_Name,
						CASE
							WHEN ACT2.BE_NAME  in ('Legal Expenses','Defense Expenses','Litigation Expenses','Indemnity Expenses erode limit' )  THEN 'Allocated Loss Adj. Expenses'
							WHEN ACT2.BE_NAME  in ('Subrogation','Salvage')  THEN 'Indemnity'
							ELSE ACT2.BE_NAME 
						END  Claim_Mvmt_Name,						
						Convert(Varchar(25),MCE.CLM_MSTR_REF) CLAIMNO,--remove when invoice and 1099 data is in the RDC table
						MT.K2PERIOD_OF_TIME as ProcessedDate, --remove when invoice and 1099 data is in the RDC table
					   isnull(RDC.INVOICE_NUMBER,'') as INVOICE_NUMBER,
						0 SubjectToPooling
						,0 SubjectToICP
						,0 SubjectToICPAssumption
						,Convert(Varchar(10),CASE
							WHEN SIF_OIF = 'SIF' And LE_Map.SunGLLegalEntityCode = 'ASP' THEN 'SGTF'
							WHEN SIF_OIF = 'OIF' And LE_Map.SunGLLegalEntityCode = 'ASP' THEN 'OFGTF'
							WHEN SIF_OIF = 'SIF' And LE_Map.SunGLLegalEntityCode = 'ALB' THEN 'MYTF'
							WHEN SIF_OIF = 'OIF' And LE_Map.SunGLLegalEntityCode = 'ALB' THEN 'OFGTF'
							WHEN SIF_OIF = 'SIF' And LE_Map.SunGLLegalEntityCode = 'LSS' THEN 'SGTF'
							WHEN SIF_OIF = 'OIF' And LE_Map.SunGLLegalEntityCode = 'LSS' THEN 'OFGTF'	
							WHEN SIF_OIF = 'SIF' And LE_Map.SunGLLegalEntityCode = 'AHO' THEN 'SGTF'
							WHEN SIF_OIF = 'OIF' And LE_Map.SunGLLegalEntityCode = 'AHO' THEN 'OFGTF'
							WHEN SIF_OIF = 'SIF' And LE_Map.SunGLLegalEntityCode = 'ASG' THEN 'SGTF'
							WHEN SIF_OIF = 'OIF' And LE_Map.SunGLLegalEntityCode = 'ASG' THEN 'OFGTF'						
							ELSE ''
						END) as GEN_INT_T8
						,Convert(Varchar(4),YEAR(MPD.INCEPT__1)) GEN_INT_T1,UPPER(SubString(MPD.PLCY_TYPE_NAME,1,1)) GEN_INT_T9
						,Convert(Varchar(15),Case
									When isNULL(AP.AwwFlag,'N') = 'Y' Then
										--AWW Policy
										Case 
											When AP.MasterAffiliateFlag = 'M' Then
												BTM.BusinessTypeCode + 'M'
											When AP.MasterAffiliateFlag IN('A','S') Then
												--Need to know the Branch of Master Policy
												APAE.AFFILIATE_GL_T1CODE Collate Latin1_General_CI_AI
										End
									Else
										--Not AWW Policy
										--Do the Regular thing for T1
										BTM.BusinessTypeCode
								End)
						as USE_ANAL_T1
						,isNULL(AP.AwwFlag,'N') AWWFLAG
						,'' as Risk_CTY	
						,0.00 as TRANSACTIONICP 																	
					   Into #Monthly_Reserves_GEN
					From EDW_PREPROD.dbo.MAP_POLICY_DIRECT MPD -- Get Policy Details
					
						Inner Join EDW_PREPROD.dbo.MAP_CLM_EDW MCE  -- Get Claim Details
							on MPD.BE_ID = MCE.MSTR_PLCY_PARENT
						Left Outer Join EDW_PREPROD.WHSUSR.RS_DIRECT_CLAIM RDC -- Get Claim Transations
							on RDC.CLM_SECT_OID = MCE.BE_ID	
						Inner Join  [DM_DataStandard].[Genius].[LegalEntityMapSunGL] LE_Map
							--DM_DataStandard.SunGL.LegalEntityMap LE_Map
							on LE_Map.LegalEntityCode = RDC.TRANSACTION_INS_CD Collate Latin1_General_CI_AI
								And LE_Map.BranchCode = MPD.BRANCH_CD Collate Latin1_General_CI_AI		
						Inner Join	EDW_PREPROD.dbo.MAP_TIME MT	-- Get Posting Date Details to apply Filter
							ON	MT.BE_ID = RDC.REPORTING_DAY__OID
						Left Outer Join EDW_PREPROD.dbo.MAP_ORIGINAL_CURRENCY ORGCUR -- Get Original Currency Code
							on	ORGCUR.BE_ID = RDC.ORIG_ORIG_CURR_OID	
						Left Outer Join EDW_PREPROD.dbo.ATT_CLAIM_MVMT_TYPE_2 ACT2 -- Get Movement Type
							on ACT2.BE_ID = RDC.CLAIM_MVMT_TYPE_2_OID
						--AWW Logic Tables
							Left Outer Join EDW_PREPROD.dbo.ATT_PLCY_EDW AP
								ON MPD.PLCY_NBR = AP.PLCY_NBR				
							Left Outer Join DM_DataStandard.SunGL.BusinessTypeMap BTM
								on BTM.EdwBusinessTypeCode = AP.US_BUSINESS_TYPE Collate Latin1_General_CI_AI
							Left Outer Join EDW_PREPROD.dbo.ATT_PLCY_AFFILIATE_EDW APAE
								on APAE.PLCY_NBR = AP.PLCY_NBR Collate Latin1_General_CI_AI	
						Left Outer Join EDW_PREPROD.dbo.ATT_AMOUNT_RETAINED_FLAG ARF
							on ARF.BE_ID = RDC.AMOUNT_RETAINED_FLAG_OID	

	Inner join  EDW_PREPROD.dbo.LOOKUP_ISO_CURRENCYRATES GC on GC.ISOCode = ORGCUR.ORIG_CURR_CD	and REPLACE(GC.JoinMonth, '/', '0') =Convert(Varchar(4),Year(accounting_period_date)) + '0' + Convert(Varchar(2),RIGHT('0' + Convert(Varchar(2),Month(accounting_period_date)),2))				
	Inner join  EDW_PREPROD.dbo.LOOKUP_ISO_CURRENCYRATES GC_HK on GC_HK.ISOCode = 'HKD'	and REPLACE(GC_HK.JoinMonth, '/', '0') =Convert(Varchar(4),Year(accounting_period_date)) + '0' + Convert(Varchar(2),RIGHT('0' + Convert(Varchar(2),Month(accounting_period_date)),2))				
	Inner join  EDW_PREPROD.dbo.LOOKUP_ISO_CURRENCYRATES GC_SG on GC_SG.ISOCode = 'SGD'	and REPLACE(GC_SG.JoinMonth, '/', '0') =Convert(Varchar(4),Year(accounting_period_date)) + '0' + Convert(Varchar(2),RIGHT('0' + Convert(Varchar(2),Month(accounting_period_date)),2))				
								
					WHERE
							MT.MONTH_OF_YEAR_CODE = CAST(@intPeriodMonth AS VARCHAR(6)) -- Period Month
							And MT.YEAR__NAME = CAST(@intPeriodYear AS VARCHAR(6)) -- Period Year
							--And RDC.CLM_TXN_HDR Like 'DCRRI%' -- RESERVES
							And RDC.CLM_TXN_HDR Like 'PROCEDE-RIR%'
							And RDC.CLM_RES_RI_USD <> 0 -- Get Only RI Reserve Transactions.
							And MCE.CLAIM_SOURCE = 'GENIUS'
							And MCE.CLM_MSTR_REF <> '-9999'
							And MCE.CLM_SECT <> '$NOOID'
							And ACT2.END_DATE = '12/31/9999' 
							And ACT2.CLM_MVMT_TYP2_CD <> '-9999'
							AND ARF.BE_NAME = 'Not Retained'
							and ARF.END_DATE = '12/31/9999' 							
							--And ACT2.CLM_MVMT_TYP2_CD = @strReserveType --'IND'
							AND
								CASE
									WHEN ACT2.CLM_MVMT_TYP2_CD in ('DEF','LEG','LIT','EXP','ALA') THEN 'ALA'
									WHEN ACT2.CLM_MVMT_TYP2_CD in ('SUB','SAL') THEN 'IND'
									Else 'IND'
								END = @strReserveType --'IND'							


							
						--Consolidate the Reserves into Temporary Table by grouping by all the columns in the table:
						Select
								MR.LegalEntity
								,MR.EdwLegalEntityCode
								,MR.LineOfBusiness
								,MR.FINPRODGRP
								,MR.STATECODE
								,MR.STATENAME
								,MR.ORIG_ORIG_CURR_OID
								,MR.CONVERSIONCODE
								,MR.DATEOFLOSS
								,MR.ACCIDENTYEAR
								,MR.ASLOB_CODE
								,MR.Branch_CD
								,MR.ASSMD_DIRECT_CD
								,Sum(MR.Amount) Amount
								,Sum(MR.OtherAmount) OtherAmount
								,MR.CLAIMNUMBER
								,MR.US_Business_Type
								,MR.CLAIM_SOURCE
								,'' as T3
								,'' as T6
								,'' as T5
								,MR.TRANSACTIONDATE
								,MR.PAYEE_ID
								,MR.CLAIMNO
								,MR.PROCESSEDDATE
								,MR.INVOICE_NUMBER
								,MR.Claim_Mvmt_Name
								,MR.SubjectToPooling
								,MR.SubjectToICP
								,MR.SubjectToICPAssumption
								,MR.GEN_INT_T8
								,MR.GEN_INT_T1
								,MR.GEN_INT_T9
								,MR.USE_ANAL_T1
								,MR.AWWFLAG
								,MR.Risk_CTY
								,MR.TRANSACTIONICP								
								Into #Monthly_Cons_Reserves_GEN
							FROM #Monthly_Reserves_GEN MR
						Group By
								MR.LegalEntity
								,MR.EdwLegalEntityCode
								,MR.LineOfBusiness
								,MR.FINPRODGRP
								,MR.STATECODE
								,MR.STATENAME
								,MR.ORIG_ORIG_CURR_OID
								,MR.CONVERSIONCODE
								,MR.DATEOFLOSS
								,MR.ACCIDENTYEAR
								,MR.ASLOB_CODE
								,MR.Branch_CD
								,MR.ASSMD_DIRECT_CD
								,MR.CLAIMNUMBER
								,MR.US_Business_Type
								,MR.CLAIM_SOURCE
								,MR.TRANSACTIONDATE
								,MR.PAYEE_ID
								,MR.CLAIMNO
								,MR.PROCESSEDDATE
								,MR.INVOICE_NUMBER
								,MR.Claim_Mvmt_Name
								,MR.SubjectToPooling
								,MR.SubjectToICP
								,MR.SubjectToICPAssumption
								,MR.GEN_INT_T8
								,MR.GEN_INT_T1
								,MR.GEN_INT_T9
								,MR.USE_ANAL_T1
								,MR.AWWFLAG	
								,MR.Risk_CTY
								,MR.TRANSACTIONICP										
							
						Select
								MR.LegalEntity
								,MR.EdwLegalEntityCode
								,MR.LineOfBusiness
								,MR.FINPRODGRP
								,MR.STATECODE
								,MR.STATENAME
								,MR.ORIG_ORIG_CURR_OID
								,MR.CONVERSIONCODE
								,MR.DATEOFLOSS
								,MR.ACCIDENTYEAR
								,MR.ASLOB_CODE
								,MR.Branch_CD
								,MR.ASSMD_DIRECT_CD
								,(MR.Amount) Amount
								,(MR.OtherAmount) OtherAmount
								,MR.CLAIMNUMBER
								,MR.US_Business_Type
								,MR.CLAIM_SOURCE
								,'' as T3
								,'' as T6
								,'' as T5
								,MR.TRANSACTIONDATE
								,MR.PAYEE_ID
								,MR.Claim_Mvmt_Name
								,MR.CLAIMNO
								,MR.PROCESSEDDATE
								,MR.INVOICE_NUMBER
								,'Res' Type
								,MR.SubjectToPooling
								,MR.SubjectToICP
								,MR.SubjectToICPAssumption
								,MR.GEN_INT_T8
								,MR.GEN_INT_T1
								,MR.GEN_INT_T9
								,MR.USE_ANAL_T1
								,MR.AWWFLAG	
								,MR.Risk_CTY
								,MR.TRANSACTIONICP											
								Into #FINAL_Snapshot_GEN
							FROM #Monthly_Cons_Reserves_GEN MR
						
						--Finally, get the Reserve Data passed to the SSIS package						
						Select * From #FINAL_Snapshot_GEN
			End
		End
End Try
Begin Catch     
         EXEC etl.dbo.usp_SSIS_Raise_Error_Message @ErrorMessage 
End Catch



