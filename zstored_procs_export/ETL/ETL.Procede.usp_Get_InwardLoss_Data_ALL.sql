-- Database: ETL
-- Schema: Procede
-- Procedure: usp_Get_InwardLoss_Data_ALL


CREATE Procedure Procede.usp_Get_InwardLoss_Data_ALL
	(
		@strSource Varchar(10),
		@dtEDWStartDate DateTime,
		@dtEDWEndDate DateTime
	)
AS
/*
*************************************************************************************************
* Database Name: ETL
* Procedure Name: Procede.usp_Get_InwardLoss_Data
* Description: Gets the EDW Data for Inward Losss based on the Source being Passed
* Input Parameters:	@strSource, @dtEDWStartDate,@dtEDWEndDate
* Output Parameters: None. Returns a Data Resultset

Execution:
	Exec Procede.usp_Get_InwardLoss_Data @strSource = 'Genius',@dtEDWStartDate = '01-Jan-2010',@dtEDWEndDate = '31-Jan-2010'
	
* Version History:
* -----------------------------------------------------------------------------------------------------------
* Date		Name				Version			Comments
* -----------------------------------------------------------------------------------------------------------
* 01/25/10	Vikram Bade			1.00			Initial Script Development
* 04/09/10	Vikram Bade			2.00			Changed to Stored Procedure
* 04/23/10	Vikram Bade			2.01			Updated from PROD_DEPT_CD to PLCY_PROD_DEPT_CD to match with Prod Line Hry Query
* 05/06/10	Vikram Bade			2.02			Based on SALVAGE/SUBRO Codes, the Transaction Code has been Updated to actual and derived codes
*												Derived Code is now used for Mapping Purpose
* 05/12/10	Vikram Bade			2.50			The Following Updates were made for GENIUS LOGIC:
*													1. There were Claims Rejected because Inward Risks Did not Exist. The Inward Risks were NOT sent as They did not have Premium Records 
*													2. Tom advised to apply the below Logic for such Scenarios: Do Not Send Claims IF
*														A. Policy does not have any premium transactions AND
*															i. Claim Does not have any Loss Transactions but only has a Claim record
*															ii. Claim Does have any Loss Transactions BUT THEY SUM UP TO 0
*													3. This is implemented using two additional Update Statements on the Temp Table #GENIUS_Claims
*													4. First Update Statement checks if the Policy has ANY Premium Records and sets the Flag
*													5. Second Update Statement checks if the Claims have any Loss Transactions and gets the Paid and Reserve Sums
* 05/19/10	Vikram Bade			2.51			Added Loss Location and Risk Location to the Query. As advised by TomQ, if Loss Area is not there, we send Assured Code. 
* 06/03/10	Vikram Bade			2.52			GENIUS: Instead of using CLM_RES_USD and CLM_PD_USD, we will use CLM_RES_ORIG and CLM_PD_ORIG
												DRAGON: Instead of using Tran_Amt_USD, we will use TRN_AMT column as we need to pass Original Currency to Procede.
* 06/09/10	Vikram Bade			2.51			Instead of sending %TBD%, just send TBD
* 07/16/10	Vikram Bade			2.61			The following tasks were performed:
*													1. Create a DUMMY block as even IVOS will use a Temporary Table to get Defense I/O
*													2. There were Claims Rejected because Inward Risks Did not Exist. The Inward Risks were NOT sent as They did not have Premium Records 
* 07/25/10	Vikram Bade			3.00			IMPORTANT UPDATE: Transaction  Code mapping has been modified. Dragon now uses the column ATP.DR_SUBDEFENSEIVO to decide on the
												Procede Transaction Code. Genius, the code map matrix has changed.
* 07/26/10	Vikram Bade			3.01			IMPORTANT UPDATE:
												GENIUS: After discussing with JIM, we will use the Latest Eff and Exp date from MPD for Genius Risk Bridge. Based on how Batch Calc Runs, this will be re-visited.
* 11/18/10	Vikram Bade			3.50			CR6: Add Allocation Field to Bridges.																							
* 11/19/10	Vikram Bade			3.04			CR10 - As the data is now available in EDW, we can use CONSTRUCTION column from ATT_PLCY_EDW
* 11/22/10	Vikram Bade			3.05			CR9, Added Policy Limit PSD.OCC_LIMIT  Underlying_Primary_Limit
* 11/23/10	Vikram Bade			3.06			CR11, Added ULL Logic
* 06/16/11	Vikram Bade			3.10			Added Public/Private Flag as UDF_1_Financial_Type to the Bridge
* 06/20/11	Vikram Bade			3.11			Added Primary Limit Amount as Primary_Limit_Amount to the Bridge
* 08/17/11	Vikram Bade			3.12			Changed the CASE Statement from PRODUCT to PRODUCTS
* 11/15/11	Vikram Bade			3.13			Changed the Transaction Source to send MCE.CLAIM_SOURCE instead of Hard Coding to Dragon or Genius
* 12/20/11	Vikram Bade			3.14			Further analysis and discussion with Gail identified that we may need to send the Claim Section Detail Code to Procede may be usign Pass Through Code
												or UDF. Updated the Query for GENIUS to include these columns. But the update to the STG tables and also for other source is yet to be done. comit the Code.
* 02/08/12	Vikram Bade			3.15			Updated the Logic to flip the Sign of the Amount for SUBRO/SALVAGE
* 02/21/12	Vikram Bade			3.16			We no longer need to pick the Primary Limit (Primary_Limit_Amount) from EDW as we will disable the UDF 10 along with Inward Transaction Code PRL from Inward Bridge
												Also Included (OR RDC.CLM_SAL_PD_ORIG != 0) to decide if its SUB/SAL Transaction
* 02/21/12	Vikram Bade			4.00			Formatted the Stored Procedure as per Procedure Coding Standards													
* 05/01/12	Vikram Bade			4.01			Added RTRIM to the column MAP_POLICY_DIRECT.PLCY_LOB_CD as it was getting a space and throwing out data
												Also added a Not Like statement to exclude Procede Ceded  Data from getting picked up.
* 05/17/12	Vikram Bade			4.02			Changed the value comparision for Clami Status MCE.CLM_STATUS_CD to Check for Character for Genius.	
												Added Claim Section UDF to all Queries: Convert(Varchar(10),MCE.CLM_SECT_CD) UDF_22_ClaimSection	
* 06/05/12	Vikram Bade			4.03			Added the logic to flip the sign of the Paid Amount for Genius if the Type = SUB.		
* 06/08/12	Vikram Bade			4.04			Added the logic to flip the sign of the Reserve Amount too for both Dragon and Genius if the Type = SUB or SAL.	
												Also fixed the code for Dragon to send SAL instead of forcing SUB for both SAL and SUB for Paids.																						
* 06/12/12	Vikram Bade			4.05			Found an issue while picking the reserve amount with SUB and SAL Logic. PD was being picked for RES, so, the RES amount was going as 0												
* 07/17/12	Vikram Bade			4.06			Added Audit Number Unique ID UDF to all Queries: Convert(Varchar(10),RDC.AUDIT_NBR) UDF_21_TransactionID
* 08/07/12	Vikram Bade			4.07			Started to pick the Reinsurance Designation from Transaction table RS_DIRECT_CLAIM
												Only for Genius, put a case statement ,CASE WHEN MPD.RISK_LOC_ST_CD ='Not classified at this level' THEN '-9999' Else MPD.RISK_LOC_ST_CD END Risk_Location_State_Code
												to take care of 'Not classified at this level'
* 09/12/12	Vikram Bade			4.08			Added EDW Profit  Center MPD.BRANCH_CD to the Outward Bridge			
* 09/14/12	Vikram Bade			4.09			Changed the Date Filter for Genius to Reporting Day OID			
* 09/25/12	Vikram Bade			4.10			Removed UDF_21_TransactionID as we no longer need it.			
* 09/25/12	Vikram Bade			4.11			Added CAT Code to the Bridge as UDF	and also ASLOB Code
* 11/27/12	Vikram Bade			4.12			AS part of moving dragon reserves from AS AT to movement basis, we need to pick the fake reserve transactions generated by edW.
* 01/22/13	Vikram Bade			4.13			Removed couple of update statments for Genius to check for Loss and Premium transactions.
* 01/25/13	Vikram Bade			4.14			Switched Genius Filters from Reporting Date to Entry Date
* 03/26/13	Vikram Bade			4.15			New Data for SME is coming in with ASLOB as NULL which is not there in Mapping and Failing. If it is NULL, we send to Procede as 000
* 05/11/13	Vikram Bade			6.00			Added the If Statement for OPENBOX
* 05/15/13  Masha Shtaveman		6.01			Exclude transactions marked as FGU Amounts for Genius
* 07/03/13  Vikram Bade			6.02			Update IVOS Filter to RDC.CLM_TXN_HDR Not Like '%PROCEDE%'
* 06/10/13  Masha Shtaveman     6.03            AWW
* 01/24/14  Vikram Bade			7.00            OB Logic Implemented and also RD2 logic for OB updated with RD values coming from OB+
* 05/01/14  MAS					7.01			Modified Claim Status for OPENBOX
* 06/20/14  Vikram Bade			7.02            Add Program Indicator and Middle Market Property
* 12/22/14  Masha Shtaveman     7.05            AWW - Stand Alone Affiliate
* 11/24/14	MAS					7.06			Remove SRC_DRW_DB.dbo.V_EDW_CLAIM_MASTER table from Join

* 03/07/17	MAS					8.00			FIRSTGEN Added to the GENIUS Loads
												WHERE clause is changed to use @strSource instead of hardcoding
												Added #IVOS_Loss_Trans,  added Policy Expiration Date to the iVos sele
* 01/03/18	MAS					8.01			Use audit_number column to generate Business_Object_ID
* 09/20/18  MAS					8.02			Replaced ActiveFlag with Added ActiveFlag_Claims to allow for only premium implementation
* 12/22/21  MAS							Added 'FCL_HK' to the June renewal for PREMIUM
* 08/10/22  MAS									EBAO
* 01/05/24	MAS									Increase days for Premium to remove gap
* 07/19/24	MAS									AH Ebao (policy source 18)
* 20241205  MAS							LOB Added for PREMIUM
* 20250901  RMG							DENG-192 Arrow APAC To Launch Genius Product(Marine) - Test Load In Procede. CCB-14197.
*                           Added temp table/union for ebao
* 10/01/25 Punna            Added temp table/union for ebao-NA CSD-699
* -----------------------------------------------------------------------------------------------------------
*************************************************************************************************
*/
	SET NOCOUNT ON
    SET ANSI_WARNINGS OFF 
	
    DECLARE @vs_process_name VARCHAR(100) ,
        @vn_last_processed_event_id BIGINT ,
        @vn_max_event_id BIGINT ,
        @vdt_process_start_datetime DATETIME ,
        @vdt_process_end_datetime DATETIME ,
        @vn_rows_processed BIGINT ,
        @vdt_data_datetime DATETIME ,
        @vs_user_message VARCHAR(8000) ,
        @vn_error INT ,
        @vn_error_severity INT ,
        @vn_error_state INT ,
        @vs_object_name VARCHAR(50)

    SET @vn_error = 0
    SET @vs_process_name = OBJECT_SCHEMA_NAME(@@PROCID)+'.'+OBJECT_NAME(@@PROCID)
    SET @vn_rows_processed = 0
    SET @vdt_process_start_datetime = CURRENT_TIMESTAMP

BEGIN TRY
	BEGIN TRANSACTION

			If @strSource = 'DUMMY'
			Begin
						Select   
								Convert(Varchar(50),Convert(Varchar(50),MCE.BE_ID) + Convert(Varchar(50),RDC.CLM_TXN_HDR)) as Business_Object_ID
								,MPD.INSRD_CD as  Inward_Risk_Corp_Code
								,Convert(Varchar(24),MPD.PLCY_NBR) Inward_Risk_ID
								--,Year(VECM.POLICY_EFFECTIVE_DATE) Inward_Risk_Year -- Updated on 04/26/2010 to use this date.
								--,Convert(Varchar(15),VECM.POLICY_EFFECTIVE_DATE,112) Inward_Risk_EffectiveDate
								,Year(MPD.INCEPT__1) Inward_Risk_Year 
								,Convert(Varchar(15),MPD.INCEPT__1,112) Inward_Risk_EffectiveDate
								,Convert(Varchar(15),0) Inward_Risk_EffectiveTime
								,MCE.CLM_MSTR_REF as        Claim_ID
								,MPD.INSRD_CD           Claim_Corp
								,Convert(Varchar(50),MPD.PLCY_PROD_DEPT_CD) Product_Line -- Updated from PROD_DEPT_CD to PLCY_PROD_DEPT_CD to match with Prod Line Hry Query
								,Convert(Varchar(50),isNull(RTrim(MPD.PLCY_LOB_CD),'NOMAP')) Coverage_Line_Code
								,Convert(Varchar(50),isNull(RDC.Coverage,'NOMAP')) Coverage_Sub_Line_Code
								,Year(MT.K2PERIOD_OF_TIME) Booking_Period_Year
								,Convert(numeric(2,0),Replicate('0',2-len(Month(MT.K2PERIOD_OF_TIME))) + Convert(Varchar(2),Month(MT.K2PERIOD_OF_TIME))) Booking_Period_Month
								,Convert(numeric(8,0),Convert(Varchar(15),MT.K2PERIOD_OF_TIME,112)) Direct_Entry_Date
								,Convert(numeric(6,0),Replace(Convert(Varchar(15),MT.K2PERIOD_OF_TIME,108),':','')) Direct_Entry_Time
								,ACT2.CLM_MVMT_TYP2_CD as Actual_Transaction_Code
								,CASE
									When RDC.CLM_SUB_PD_ORIG != 0 OR RDC.CLM_SAL_PD_ORIG != 0 Then 'SUB'
									Else ACT2.CLM_MVMT_TYP2_CD
								  END Derived_Transaction_Code
								,Case
										  When RDC.CLM_TXN_HDR Like 'DCP%' Then 'Paid'
										  When RDC.CLM_TXN_HDR Like 'DCR%' Then 'Reserve'
								  END as Tran_Type
								,Case
										When RDC.CLM_TXN_HDR Like 'DCP%' Then RDC.TRN_AMT
										Else 0
								  END as PaidAmount
								,Case
									When RDC.CLM_TXN_HDR Like 'DCR%' Then RDC.TRN_AMT  
									Else 0
								   END as ReserveAmount 
								,Case 
									  When RDC.CLM_TXN_HDR Like 'DCP%' Then RDC.TRN_AMT 
									  When RDC.CLM_TXN_HDR Like 'DCR%' Then RDC.TRN_AMT 
								  End  as Amount
								,ORGCUR.ORIG_CURR_CD AS Currency_Code	
								,Convert(Varchar(10),UPPER(MCE.CLAIM_SOURCE)) Transaction_Source
								,Convert(Varchar(1),'U') as Disposition
								,Convert(Varchar(5),'TBD') Claim_Feature
								,isNull(MTT.K2PERIOD_oF_TIME,MCE.ATTCH_DT) Claim_Attch_Entry_Date -- Claim Entry or Attach Date
								,MPD.MSTR_PLCY_CD
								,MPD.PLCY_COV_TYPE_CD
								,MPD.BE_ID MPD_BE_ID --  To Use it with EDW_PREPROD.WHSUSR.RS_DIRECT_UNDERWRITING RDU in Next Step
								,0 PREM_FLAG
								,0 Loss_Count
								,0 RES_AMT
								,0 PD_AMT			
								,MPD.RISK_LOC_ST_NAME Risk_Location_State
								,MPD.RISK_LOC_ST_CD Risk_Location_State_Code
								,MPD.ASSRD_ST
								,MCE.LOSS_AREA_CD Loss_Location				  		
								,Convert(Varchar(255),'') DR_DefenseIO   
								,Convert(Varchar(255),'') Derived_DR_DefenseIO
								,Convert(Varchar(6),'') CLAIM_STATUS
								,'Direct' DataSrc
								,Convert(Varchar(255),NULL) EDW_UDF_6_Treaty_Alloc
								,Convert(Varchar(5),NULL) UDF_12_ConstructionInd	
								,PSD.OCC_LIMIT  Inward_Risk_Limit_Amount				
								,Convert(Numeric(16,2),NULL) Underlying_Limit_Amount
								,Convert(Varchar(100),RTRIM(RDC.REINSDESIGNATIONCODE1)) EDW_ReInsuranceDesig
								,Convert(Varchar(100),RTRIM(RDC.REINSDESIGNATIONCODE2)) EDW_ReInsuranceDesig2								
								,Convert(Varchar(5),ATP.DR_PUBLICFLAG) UDF_1_Financial_Type																		
								,Convert(Varchar(10),RDC.CLM_SECT_OID) UDF_22_ClaimSection
								--,Convert(Varchar(10),Convert(Varchar(10),RDC.CLM_TXN_HDR) + Convert(Varchar(10),RDC.CLM_TXN_AMT)) UDF_21_TransactionID
								,MPD.BRANCH_CD EDW_Profit_Center_Code
								,Convert(Varchar(255),Case
									When Replace(Replace(MCE.LVL1_CAT_CD + ',' + MCE.LVL2_CAT_CD + ',' + MCE.LVL3_CAT_CD,'-9999',''),',,','') = '' Then '-9999'
									Else Replace(Replace(MCE.LVL1_CAT_CD + ',' + MCE.LVL2_CAT_CD + ',' + MCE.LVL3_CAT_CD,'-9999',''),',,','')
								End)
								EDW_Catastrophe_Code
								,UPPER(Left(RDC.CLM_TXN_ASLOB,6)) as ASLOB_Code	
								,Convert(Varchar(5),
								Case
									When ATP.AwwFlag = 'Y' Then ATP.MasterAffiliateFlag
								Else
								--Not AWW Policy, continue to send Assumed/Direct Flag
									''
								END) as UDF_15_Master_Indicator		
								,Convert(Varchar(30),
								Case
									When ATP.AwwFlag = 'Y' Then
									--AWW Policy
									Case 
										When ATP.MasterAffiliateFlag = 'M' Then MPD.BRANCH_CD
										When ATP.MasterAffiliateFlag = 'A' Then APAE.Affiliate_Branch_CD
										When ATP.MasterAffiliateFlag = 'S' Then APAE.Affiliate_Branch_CD
									End
								Else
									--Not AWW Policy, continue to send Assumed/Direct Flag
									MPD.BRANCH_CD
								END) as EDW_Affiliate_Branch,
								Convert(Varchar(100),UPPER(ATP.PGM_PROGRAM_MANAGER)) as EDW_Program_Indicator,
								Convert(Varchar(100),UPPER(ATP.DR_SUBPROGRAM)) as EDW_Other_Indicator															
						From  EDW_PREPROD.dbo.MAP_POLICY_DIRECT MPD
							Inner Join  EDW_PREPROD.dbo.MAP_CLM_EDW MCE -- Get Claim Information
							   on MPD.BE_ID = MCE.MSTR_PLCY_PARENT
							Left Outer Join EDW_PREPROD.WHSUSR.RS_DIRECT_CLAIM RDC -- Join to get monetary transactions
							   on RDC.CLM_SECT_OID = MCE.BE_ID
							Left Outer Join  EDW_PREPROD.dbo.MAP_TIME MT -- Get Reporting Date
							   on MT.BE_ID=RDC.REPORTING_DAY__OID
							Left Outer Join  EDW_PREPROD.dbo.ATT_CLAIM_MVMT_TYPE_2 ACT2 -- Get Movement Type
							   on ACT2.BE_ID = RDC.CLAIM_MVMT_TYPE_2_OID
						    Left Outer Join  EDW_PREPROD.dbo.MAP_ORIGINAL_CURRENCY ORGCUR -- Get Original Currency
							   on ORGCUR.BE_ID = RDC.ORIG_ORIG_CURR_OID
							Left Outer Join  EDW_PREPROD.dbo.MAP_TIME MTT -- Get Transaction Date
							   on MTT.BE_ID=RDC.TRANSACTION_DATE_DAY__OID
							--Left Outer Join SRC_DRW_DB.dbo.V_EDW_CLAIM_MASTER VECM  -- Get transaction level effective dates
							--   on VECM.CLAIMNO = MCE.CLM_MSTR_REF collate SQL_Latin1_General_CP1_CI_AS	
							Left Outer Join EDW_PREPROD.dbo.ATT_PLCY_SECT_DET_EDW PSD -- Get Occurance Limit
							   on PSD.BE_ID = MPD.PLCY_SECT_DET 	 				
							Left Outer Join EDW_PREPROD.DBO.ATT_PLCY_EDW ATP -- Get allocation information and Type of Orig
							   ON ATP.MSTR_PLCY_CD = MPD.MSTR_PLCY_CD	
							--AWW Table
							Left Outer Join EDW_PREPROD.dbo.ATT_PLCY_AFFILIATE_EDW APAE
								on APAE.PLCY_NBR = ATP.PLCY_NBR Collate Latin1_General_CI_AI														   
						  Where 
										ACT2.END_DATE = '12/31/9999' 
										And ACT2.CLM_MVMT_TYP2_CD <> '-9999'
										And MCE.CLM_MSTR_REF <> '-9999'
										And MCE.CLM_SECT <> '$NOOID'
										And MCE.CLAIM_SOURCE = 'iVOS'
										--And RDC.CLM_TXN_HDR  Not Like 'DCRA%'  -- Removes FAKE TRANSACTIONS TO EMULATE GENIUS RESERVE ACTIVITY WITH iVOS PAYMENTS
										And RDC.CLM_TXN_HDR Not Like 'DCRRI%' -- Removes CLAIM CEDED RESERVES which are not required into Procede
										And RDC.CLM_TXN_HDR Not Like 'DCPRI%' -- Removes CLAIM CEDED PAYMENTS which are not required into Procede
										And RDC.CLM_TXN_HDR Not Like 'DCPRR%' -- Removes CLAIM CEDED PAYMENTS which are not required into Procede
										AND (MTT.K2PERIOD_oF_TIME>=@dtEDWStartDate And MTT.K2PERIOD_oF_TIME<= @dtEDWEndDate) -- Date when a new Dollar Transaction has come into iVos for a Claim
										And 1 = 2
						
			End		
			Else If  @strSource = 'ALL'
			Begin

				--Drop the Temporary Table if it already exists.
				IF  EXISTS 
					(Select Name from tempdb.dbo.sysobjects where ID = Object_ID('tempdb..#All_Loss_Trans') AND Type = 'U') 
				BEGIN
					DROP TABLE #All_Loss_Trans
				END

				--Get missed audit_number
				IF  EXISTS 
					(Select Name from tempdb.dbo.sysobjects where ID = Object_ID('tempdb..#missing_rs_audit_numbers') AND Type = 'U') 
				BEGIN
					DROP TABLE #missing_rs_audit_numbers
				END

				--PREMIUM 04/10/2020
					IF  EXISTS 
						(Select Name from tempdb.dbo.sysobjects where ID = Object_ID('tempdb..#missing_rs_audit_numbers_premium') AND Type = 'U') 
					BEGIN
						DROP TABLE #missing_rs_audit_numbers_premium
					END
				
					IF  EXISTS 
						(Select Name from tempdb.dbo.sysobjects where ID = Object_ID('tempdb..#missing_rs_audit_numbers_genius_ebao') AND Type = 'U') 
					BEGIN
						DROP TABLE #missing_rs_audit_numbers_genius_ebao
					END
					
					IF  EXISTS 
						(SELECT Name FROM tempdb.dbo.sysobjects WHERE ID = OBJECT_ID('tempdb..#missing_rs_audit_numbers_ebao_na') AND Type = 'U') 
					BEGIN
						DROP TABLE #missing_rs_audit_numbers_ebao_na
					END

				-- all - PREMIUM is excluded
				SELECT DISTINCT RDC.audit_number AS audit_number
			    INTO #missing_rs_audit_numbers
				FROM EDW_PREPROD.WHSUSR.RS_DIRECT_CLAIM RDC
				LEFT OUTER JOIN [ETL].[Procede].[ARCH_InwardLossData]  ARCH ON 
					Convert(Varchar(50),Case
									When RDC.CLM_PD_ORIG <> 0 and RDC.CLM_RES_ORIG  = 0 Then 
											Convert(Varchar(50),RDC.audit_number+'P')
									When RDC.CLM_RES_ORIG  <> 0 and RDC.CLM_PD_ORIG = 0 Then
										Convert(Varchar(50),RDC.audit_number+'R')
							END) 	collate SQL_Latin1_General_CP1_CI_AS = ARCH.Business_Object_ID  
				Left Outer Join  EDW_PREPROD.dbo.MAP_TIME MTT -- Get Loss Transaction Date
						on MTT.BE_ID=RDC.ENTRY_DATE_DAY__OID
				WHERE source_key  IN ( select source_key  from Insight.dbo.sources
						INNER JOIN ETL.Procede.InwardBridgeSource InwSource 
						ON CASE LEFT(source_name,4) WHEN 'FGEN' THEN 'FIRSTGEN' ELSE source_name END = InwSource.InwardBridgeSource_EDW AND InwSource.ActiveFlag_Claims =1
						and source_key not IN (1,2,3,17) ) -- 09/18/2023 exclude EBAO - EBAO claims included in PREMIUM section
				And (isNull(RDC.CLM_PD_ORIG,0) <> 0 OR isNull(RDC.CLM_RES_ORIG,0) <> 0)
				And MTT.K2PERIOD_OF_TIME <= @dtEDWEndDate
				and MTT.K2PERIOD_OF_TIME >= @dtEDWStartDate -15
				and ARCH.Business_Object_ID is NULL
				

				-- ebao
        SELECT DISTINCT RDC.audit_number AS audit_number
			    INTO #missing_rs_audit_numbers_genius_ebao
				FROM EDW_PREPROD.WHSUSR.RS_DIRECT_CLAIM RDC
				JOIN EDW_PREPROD.dbo.MAP_POLICY_DIRECT MPD
						on RDC.DIRECT_MSTR_PLCY_OID = MPD.BE_ID
				LEFT OUTER JOIN [ETL].[Procede].[ARCH_InwardLossData]  ARCH ON 
					Convert(Varchar(50),Case
									When RDC.CLM_PD_ORIG <> 0 and RDC.CLM_RES_ORIG  = 0 Then 
											Convert(Varchar(50),RDC.audit_number+'P')
									When RDC.CLM_RES_ORIG  <> 0 and RDC.CLM_PD_ORIG = 0 Then
										Convert(Varchar(50),RDC.audit_number+'R')
							END) 	collate SQL_Latin1_General_CP1_CI_AS = ARCH.Business_Object_ID  
				Left Outer Join  EDW_PREPROD.dbo.MAP_TIME MTT -- Get Loss Transaction Date
						on MTT.BE_ID=RDC.ENTRY_DATE_DAY__OID
				WHERE RDC.source_key  = 17   --EBAO
				AND MPD.source_key = 2 --Genius
				And (isNull(RDC.CLM_PD_ORIG,0) <> 0 OR isNull(RDC.CLM_RES_ORIG,0) <> 0)
				And MTT.K2PERIOD_OF_TIME <= @dtEDWEndDate
				and MTT.K2PERIOD_OF_TIME >= @dtEDWStartDate -25
				and ARCH.Business_Object_ID is NULL

                -- ebao-NA
                SELECT DISTINCT RDC.audit_number AS audit_number
			    INTO #missing_rs_audit_numbers_ebao_na
				FROM EDW_PREPROD.WHSUSR.RS_DIRECT_CLAIM RDC
				JOIN EDW_PREPROD.dbo.MAP_POLICY_DIRECT MPD
						ON RDC.DIRECT_MSTR_PLCY_OID = MPD.BE_ID
				LEFT OUTER JOIN [ETL].[Procede].[ARCH_InwardLossData]  ARCH ON 
					CONVERT(VARCHAR(50),CASE
									WHEN RDC.CLM_PD_ORIG <> 0 AND RDC.CLM_RES_ORIG  = 0 THEN 
											CONVERT(VARCHAR(50),RDC.audit_number+'P')
									WHEN RDC.CLM_RES_ORIG  <> 0 AND RDC.CLM_PD_ORIG = 0 THEN
										CONVERT(VARCHAR(50),RDC.audit_number+'R')
							END) 	COLLATE SQL_Latin1_General_CP1_CI_AS = ARCH.Business_Object_ID  
				LEFT OUTER JOIN  EDW_PREPROD.dbo.MAP_TIME MTT -- Get Loss Transaction Date
						ON MTT.BE_ID=RDC.ENTRY_DATE_DAY__OID
				WHERE RDC.source_key  = 19   --EBAO NA
				AND MPD.source_key = 3 --Dragon
				AND (ISNULL(RDC.CLM_PD_ORIG,0) <> 0 OR ISNULL(RDC.CLM_RES_ORIG,0) <> 0)
				AND MTT.K2PERIOD_OF_TIME <= @dtEDWEndDate
				and MTT.K2PERIOD_OF_TIME >= @dtEDWStartDate -25
				and ARCH.Business_Object_ID is NULL


				-- PREMIUM Only
				SELECT DISTINCT RDC.audit_number AS audit_number
			    INTO #missing_rs_audit_numbers_premium
				FROM EDW_PREPROD.WHSUSR.RS_DIRECT_CLAIM RDC
				JOIN EDW_PREPROD.dbo.MAP_POLICY_DIRECT MPD
						on RDC.DIRECT_MSTR_PLCY_OID = MPD.BE_ID
				LEFT OUTER JOIN [ETL].[Procede].[ARCH_InwardLossData]  ARCH ON 
					Convert(Varchar(50),Case
									When RDC.CLM_PD_ORIG <> 0 and RDC.CLM_RES_ORIG  = 0 Then 
											Convert(Varchar(50),RDC.audit_number+'P')
									When RDC.CLM_RES_ORIG  <> 0 and RDC.CLM_PD_ORIG = 0 Then
										Convert(Varchar(50),RDC.audit_number+'R')
							END) 	collate SQL_Latin1_General_CP1_CI_AS = ARCH.Business_Object_ID  
				Left Outer Join  EDW_PREPROD.dbo.MAP_TIME MTT -- Get Loss Transaction Date
						on MTT.BE_ID=RDC.ENTRY_DATE_DAY__OID
				--WHERE RDC.source_key  IN (5,6,7)  --PREMIUM 
				WHERE MPD.source_key  IN (5,6,7,18)  --PREMIUM 
				And (isNull(RDC.CLM_PD_ORIG,0) <> 0 OR isNull(RDC.CLM_RES_ORIG,0) <> 0)
				And (MPD.INCEPT__1 >= '04/01/2020' ) 
				AND (
					(MPD.PLCY_PROD_DEPT_CD IN ('C8', 'C8H', 'CMOT', 'CWC','C8FAS','C8L') )
					OR
					(MPD.PLCY_PROD_DEPT_CD IN ('CP1','PP2') AND MPD.PLCY_LOB_CD IN ('CAP','CIT','CSV','WWC','CMCS_HK','CMCC_HK','CMC_HK','AEC_HK','PWW'))
					)
				And MTT.K2PERIOD_OF_TIME <= @dtEDWEndDate
				and MTT.K2PERIOD_OF_TIME >= @dtEDWStartDate -25
				and ARCH.Business_Object_ID is NULL

				--May
				UNION
				SELECT DISTINCT RDC.audit_number AS audit_number
			    FROM EDW_PREPROD.WHSUSR.RS_DIRECT_CLAIM RDC
				JOIN EDW_PREPROD.dbo.MAP_POLICY_DIRECT MPD
						on RDC.DIRECT_MSTR_PLCY_OID = MPD.BE_ID
				LEFT OUTER JOIN [ETL].[Procede].[ARCH_InwardLossData]  ARCH ON 
					Convert(Varchar(50),Case
									When RDC.CLM_PD_ORIG <> 0 and RDC.CLM_RES_ORIG  = 0 Then 
											Convert(Varchar(50),RDC.audit_number+'P')
									When RDC.CLM_RES_ORIG  <> 0 and RDC.CLM_PD_ORIG = 0 Then
										Convert(Varchar(50),RDC.audit_number+'R')
							END) 	collate SQL_Latin1_General_CP1_CI_AS = ARCH.Business_Object_ID  
				Left Outer Join  EDW_PREPROD.dbo.MAP_TIME MTT -- Get Loss Transaction Date
						on MTT.BE_ID=RDC.ENTRY_DATE_DAY__OID
				--WHERE RDC.source_key  IN (5,6,7)  --PREMIUM 
				WHERE MPD.source_key  IN (5,6,7,18)  --PREMIUM 
				And (isNull(RDC.CLM_PD_ORIG,0) <> 0 OR isNull(RDC.CLM_RES_ORIG,0) <> 0)
				And (MPD.INCEPT__1 >= '05/01/2020' ) 
				AND (
						(MPD.PLCY_PROD_DEPT_CD IN ('C2','C4PA'))
						OR
						(MPD.PLCY_PROD_DEPT_CD='CP1' AND MPD.PLCY_LOB_CD IN 
						('APAG','APAI','ADOR','AEOA','AFG','AFG_HK','APF','APB','ASD_HK','ASI_HK','ASIB_HK','PBE'))
						OR
						(MPD.PLCY_PROD_DEPT_CD='PP2' AND MPD.PLCY_LOB_CD IN ('APA_HK','APAG'))
						OR
						(MPD.PLCY_PROD_DEPT_CD='CP2' AND MPD.PLCY_LOB_CD ='APAG')
						)
				And MTT.K2PERIOD_OF_TIME <= @dtEDWEndDate
				and MTT.K2PERIOD_OF_TIME >= @dtEDWStartDate -25
				and ARCH.Business_Object_ID is NULL

				--June
				UNION
				SELECT DISTINCT RDC.audit_number AS audit_number
			    FROM EDW_PREPROD.WHSUSR.RS_DIRECT_CLAIM RDC
				JOIN EDW_PREPROD.dbo.MAP_POLICY_DIRECT MPD
						on RDC.DIRECT_MSTR_PLCY_OID = MPD.BE_ID
				LEFT OUTER JOIN [ETL].[Procede].[ARCH_InwardLossData]  ARCH ON 
					Convert(Varchar(50),Case
									When RDC.CLM_PD_ORIG <> 0 and RDC.CLM_RES_ORIG  = 0 Then 
											Convert(Varchar(50),RDC.audit_number+'P')
									When RDC.CLM_RES_ORIG  <> 0 and RDC.CLM_PD_ORIG = 0 Then
										Convert(Varchar(50),RDC.audit_number+'R')
							END) 	collate SQL_Latin1_General_CP1_CI_AS = ARCH.Business_Object_ID  
				Left Outer Join  EDW_PREPROD.dbo.MAP_TIME MTT -- Get Loss Transaction Date
						on MTT.BE_ID=RDC.ENTRY_DATE_DAY__OID
				--WHERE RDC.source_key  IN (5,6,7)  --PREMIUM 
				WHERE MPD.source_key  IN (5,6,7,18)  --PREMIUM 
				And (isNull(RDC.CLM_PD_ORIG,0) <> 0 OR isNull(RDC.CLM_RES_ORIG,0) <> 0)
				And (MPD.INCEPT__1 >= '06/01/2020' ) 
				AND (
						(MPD.PLCY_PROD_DEPT_CD IN ('CEAR','P1'))
						OR
						(
						(MPD.PLCY_PROD_DEPT_CD IN ( 'CP1','PP1','PP2','CP2')) 
						AND (MPD.PLCY_LOB_CD IN (
						'EBP' ,
						'ECL',
						'ECLA',
						'ECM' ,
						'EDM_HK',
						'EDS',
						'EFCL',
						'EFFI',
						'EPA',
						'ESP_HK',
						'FCA',
						'FCA1',
						'FCA2',
						'FCL',
						'FECL',
						'FFF', 
						'FFFR',
						'FFFS',
						'FFI_HK',
						'FHH_HK',
						'FHH', 
						'FIA', 
						'FIAR',
						'FIAS',
						'FLP' ,
						'FLPR',
						'FLPS',
						'PFF',
						'PFH',
						'PHCM',
						'PHCO',
						'PHRM',
						'PHRO',
						'PRPM',
						'PRPO',
						--04/12/2021
						'ECA', 
						'ECL' ,
						'ECLR',
						'ECLS',
						'EEA' ,
						'EPL',
						'EPL_HK',
						'EMD',
						'EMD_HK',
						'FCL_HK'
						--12/05/2024
						,'APD', 'APL', 'APL_HK', 'APPSG'))
						)
						) 
				And MTT.K2PERIOD_OF_TIME <= @dtEDWEndDate
				and MTT.K2PERIOD_OF_TIME >= @dtEDWStartDate -25
				and ARCH.Business_Object_ID is NULL

				--November
				UNION
							SELECT DISTINCT RDC.audit_number AS audit_number
			    FROM EDW_PREPROD.WHSUSR.RS_DIRECT_CLAIM RDC
				JOIN EDW_PREPROD.dbo.MAP_POLICY_DIRECT MPD
						on RDC.DIRECT_MSTR_PLCY_OID = MPD.BE_ID
				LEFT OUTER JOIN [ETL].[Procede].[ARCH_InwardLossData]  ARCH ON 
					Convert(Varchar(50),Case
									When RDC.CLM_PD_ORIG <> 0 and RDC.CLM_RES_ORIG  = 0 Then 
											Convert(Varchar(50),RDC.audit_number+'P')
									When RDC.CLM_RES_ORIG  <> 0 and RDC.CLM_PD_ORIG = 0 Then
										Convert(Varchar(50),RDC.audit_number+'R')
							END) 	collate SQL_Latin1_General_CP1_CI_AS = ARCH.Business_Object_ID  
				Left Outer Join  EDW_PREPROD.dbo.MAP_TIME MTT -- Get Loss Transaction Date
						on MTT.BE_ID=RDC.ENTRY_DATE_DAY__OID
				--WHERE RDC.source_key  IN (5,6,7)  --PREMIUM 
				WHERE MPD.source_key  IN (5,6,7,18)  --PREMIUM 
				And (isNull(RDC.CLM_PD_ORIG,0) <> 0 OR isNull(RDC.CLM_RES_ORIG,0) <> 0)
				And (MPD.INCEPT__1 >= '11/01/2020' ) 
				AND (MPD.PLCY_PROD_DEPT_CD IN ( 'C1','C3','MIP'))
				
				And MTT.K2PERIOD_OF_TIME <= @dtEDWEndDate
				and MTT.K2PERIOD_OF_TIME >= @dtEDWStartDate -25
				and ARCH.Business_Object_ID is NULL

				
					Select   
							Convert(Varchar(50),Case
									When RDC.CLM_PD_ORIG <> 0 and RDC.CLM_RES_ORIG  = 0 Then 
											Convert(Varchar(50),RDC.audit_number+'P')
									When RDC.CLM_RES_ORIG  <> 0 and RDC.CLM_PD_ORIG = 0 Then
										Convert(Varchar(50),RDC.audit_number+'R')
							END) as Business_Object_ID
							,MPD.INSRD_CD as  Inward_Risk_Corp_Code
							,Convert(Varchar(24),MPD.PLCY_NBR) Inward_Risk_ID
							,Year(MPD.INCEPT__1) Inward_Risk_Year 
							,Convert(Varchar(15),MPD.INCEPT__1,112) Inward_Risk_EffectiveDate
							,Replace(Convert(Varchar(15),MPD.INCEPT__1,108),':','') Inward_Risk_EffectiveTime
							,MCE.CLM_MSTR_REF as        Claim_ID
							,MPD.INSRD_CD           Claim_Corp
							,Convert(Varchar(50),MPD.PLCY_PROD_DEPT_CD) Product_Line -- Updated from PROD_DEPT_CD to PLCY_PROD_DEPT_CD to match with Prod Line Hry Query
							,Convert(Varchar(50),isNull(RTrim(MPD.PLCY_LOB_CD),'NOMAP')) Coverage_Line_Code
							,Convert(Varchar(50),isNull(CASE WHEN MCE.CLAIM_SOURCE = 'EBAO NA' THEN UPPER(
																				CASE RDC.COVERAGE COLLATE SQL_Latin1_General_CP1_CI_AS
																						WHEN 'D&O' THEN  'DO'
																						WHEN 'E&O' THEN  'EO'
																						WHEN 'K&R' THEN  'KR'
																						WHEN '1STPARTY' THEN   'STPARTY'
																						WHEN 'M&A' THEN  'MA'
																						WHEN  'E&OPOLICEO' THEN 'EOPOLICEO'
																						WHEN  'E&OPUBOFF' THEN 'EOPUBOFF'
																						WHEN  'E&OPOLICEC' THEN 'EOPOLICEC'
																					ELSE  RDC.COVERAGE COLLATE SQL_Latin1_General_CP1_CI_AS
																					END)
							ELSE RDC.Coverage END,'NOMAP')) Coverage_Sub_Line_Code
							,Year(MT.K2PERIOD_OF_TIME) Booking_Period_Year
							,Convert(numeric(2,0),Replicate('0',2-len(Month(MT.K2PERIOD_OF_TIME))) + Convert(Varchar(2),Month(MT.K2PERIOD_OF_TIME))) Booking_Period_Month
							,Convert(numeric(8,0),Convert(Varchar(15),MTT.K2PERIOD_OF_TIME,112)) Direct_Entry_Date
							,Convert(numeric(6,0),Replace(Convert(Varchar(15),MTT.K2PERIOD_OF_TIME,108),':','')) Direct_Entry_Time
							,ACT2.CLM_MVMT_TYP2_CD as Actual_Transaction_Code
							,ACT2.CLM_MVMT_TYP2_CD as Derived_Transaction_Code
							,Case
								When RDC.CLM_PD_ORIG <> 0 and RDC.CLM_RES_ORIG  = 0  Then 'Paid'
								When RDC.CLM_RES_ORIG  <> 0 and RDC.CLM_PD_ORIG = 0 Then 'Reserve'
							END as Tran_Type 
							,CASE
								When ACT2.CLM_MVMT_TYP2_CD ='SUB'  OR ACT2.CLM_MVMT_TYP2_CD ='SAL' Then RDC.CLM_PD_ORIG * -1
								Else RDC.CLM_PD_ORIG  
							END PaidAmount
							,CASE
								When ACT2.CLM_MVMT_TYP2_CD ='SUB'  OR ACT2.CLM_MVMT_TYP2_CD ='SAL' Then RDC.CLM_RES_ORIG * -1
								Else RDC.CLM_RES_ORIG  
							END ReserveAmount									
							,Case 
								   When RDC.CLM_PD_ORIG <> 0 and RDC.CLM_RES_ORIG  = 0 Then 
									CASE
										When ACT2.CLM_MVMT_TYP2_CD ='SUB' OR ACT2.CLM_MVMT_TYP2_CD ='SAL' Then RDC.CLM_PD_ORIG * -1
										ELSE RDC.CLM_PD_ORIG
									END
								   When RDC.CLM_RES_ORIG  <> 0 and RDC.CLM_PD_ORIG = 0 Then
										CASE
											When ACT2.CLM_MVMT_TYP2_CD ='SUB' OR ACT2.CLM_MVMT_TYP2_CD ='SAL' Then RDC.CLM_RES_ORIG * -1
											ELSE RDC.CLM_RES_ORIG
										END										   
							 END as Amount
							,ORGCUR.ORIG_CURR_CD AS Currency_Code	
							,Convert(Varchar(10),CASE MCE.CLAIM_SOURCE WHEN 'eBao' THEN 'EBAO' WHEN 'EBAO NA' THEN 'EBAONA' ELSE InwardBridgeSource_Procede END) Transaction_Source
							--,Convert(Varchar(10),InwardBridgeSource_Procede) Transaction_Source
							--,Convert(Varchar(10),UPPER(MCE.CLAIM_SOURCE)) Transaction_Source
							,Convert(Varchar(1),'U') as Disposition
							,Convert(Varchar(5),'TBD') Claim_Feature
							,isNull(MTT.K2PERIOD_oF_TIME,MCE.ATTCH_DT) Claim_Attch_Entry_Date -- Claim Entry or Attach Date
							,MPD.MSTR_PLCY_CD
							,MPD.PLCY_COV_TYPE_CD
							,MPD.BE_ID MPD_BE_ID --  To Use it with EDW_PREPROD.WHSUSR.RS_DIRECT_UNDERWRITING RDU in Next Step
							,0 PREM_FLAG
							,0 Loss_Count
							,0 RES_AMT
							,0 PD_AMT		
							,IsNull(MPD.RISK_LOC_ST_NAME, 'XXX') Risk_Location_State
							,CASE WHEN ISNULL(MPD.RISK_LOC_ST_CD,'XXX') ='Not classified at this level' THEN '-9999' Else ISNULL(MPD.RISK_LOC_ST_CD,'XXX') END Risk_Location_State_Code
							,MPD.ASSRD_ST
							,ISNULL(MCE.LOSS_AREA_CD,'XXX')  Loss_Location		
							,Convert(Varchar(255),'') DR_DefenseIO		  	
							,Convert(Varchar(255),'-9999') Derived_DR_DefenseIO		
							,CASE 
								  WHEN MCE.CLM_STATUS_CD = '1' OR MCE.CLM_STATUS_CD = '0' THEN 'OPEN'
								  WHEN MCE.CLM_STATUS_CD = '2' THEN 'REOPEN'
								  WHEN MCE.CLM_STATUS_CD = '4' THEN 'CLOSE'
								   WHEN MCE.CLM_STATUS_CD = 'Closed' THEN 'CLOSE'
						  ELSE CLM_STATUS_CD-- ELSE 'CLOSE'
							END CLAIM_STATUS
							,'Direct' DataSrc
							,Convert(Varchar(255),ATP.SUBTREATYALLOC) EDW_UDF_6_Treaty_Alloc
							,Convert(Varchar(5),
								Case
									When UPPER(ATP.CONSTRUCTION) = 'YES' Then 'Yes'
									Else 'No'
								End
								) UDF_12_ConstructionInd	
							,PSD.OCC_LIMIT  Inward_Risk_Limit_Amount	
							,Convert(Numeric(16,2),CASE WHEN MCE.CLAIM_SOURCE = 'EBAO NA' THEN CASE
																						When MPD.PLCY_PROD_DEPT_CD = 'C1' Then
																						  --CASE WHEN MPD.INCEPT__1 < '05/01/2018' THEN
																							CASE WHEN MPD.INCEPT__1 < '04/01/2017' THEN
																								CASE
																									When isNull(UPPER(RDC.Coverage),'NOMAP') = 'AUTO' Then DR_AUTO_ATTACH
																									When isNull(UPPER(RDC.Coverage),'NOMAP') = 'PREMOPS' Then DR_PREMOPS_ATTACH
																									When isNull(UPPER(RDC.Coverage),'NOMAP') = 'PRODUCTS' Then DR_PRODUCT_ATTACH
																									Else NULL								
																								End
																							ELSE --MPD.INCEPT__1 >= '05/01/2018'
																							CASE
																									When isNull(UPPER(RDC.Coverage),'NOMAP') = 'AUTO' Then Convert(Numeric(16,2),IsNull(DR_AUTO_ATTACH, 0))  + Convert(Numeric(16,2),IsNull(DR_AUTO_PRIMARY_LIMIT, 0))
																									When isNull(UPPER(RDC.Coverage),'NOMAP') = 'PREMOPS' Then Convert(Numeric(16,2),IsNull(DR_PREMOPS_ATTACH, 0)) + Convert(Numeric(16,2),IsNull(DR_PREMOPS_PRIMARY_LIMIT, 0))
																									When isNull(UPPER(RDC.Coverage),'NOMAP') = 'PRODUCTS' Then Convert(Numeric(16,2),IsNull(DR_PRODUCT_ATTACH, 0)) + Convert(Numeric(16,2),IsNull(DR_PRODUCT_PRIMARY_LIMIT, 0))
																									Else NULL								
																								End
																							END
																						Else NULL
																					End
							                            ELSE NULL END) Underlying_Limit_Amount	
							,Convert(Varchar(100),RTRIM(RDC.REINSDESIGNATIONCODE1)) EDW_ReInsuranceDesig
							,Convert(Varchar(100),RTRIM(CASE WHEN RDC.REINSDESIGNATIONCODE2 = '11 GPE' Then Replace(RDC.REINSDESIGNATIONCODE2,' ','') ELSE RDC.REINSDESIGNATIONCODE2 END)) EDW_ReInsuranceDesig2		
							,Convert(Varchar(5),
							CASE
								When ATP.DR_PUBLICFLAG is NULL or ATP.DR_PUBLICFLAG = 'Uncoded' or ATP.DR_PUBLICFLAG = '' Then 'U'
								Else ATP.DR_PUBLICFLAG
							END
							) UDF_1_Financial_Type			
							--,PSD.BE_NAME Claim_Section_Name
							--,PSD.BE_ID Claim_Section_ID
							,Convert(Varchar(10),RDC.CLM_SECT_OID) UDF_22_ClaimSection
							--,Convert(Varchar(10),Convert(Varchar(10),RDC.CLM_TXN_HDR) + Convert(Varchar(10),RDC.CLM_TXN_AMT)) UDF_21_TransactionID
							,MPD.BRANCH_CD EDW_Profit_Center_Code
							,Convert(Varchar(255),
							Case
								When MPD.PLCY_PROD_DEPT_CD = 'C1' Then -- General Casuality Claims
								Case
									When Replace(Replace(MCE.LVL2_CAT_CD + ',' + MCE.LVL3_CAT_CD,'-9999',''),',','') = '' Then '-9999'
									Else Replace(Replace(MCE.LVL2_CAT_CD + ',' + MCE.LVL3_CAT_CD,'-9999',''),',','')
								End
								
							Else
								Case
									When Replace(Replace(Replace(MCE.LVL1_CAT_CD + ',' + MCE.LVL2_CAT_CD + ',' + MCE.LVL3_CAT_CD,'-9999',''),',,',''),',','') = '' Then '-9999'
									Else Replace(Replace(Replace(MCE.LVL1_CAT_CD + ',' + MCE.LVL2_CAT_CD + ',' + MCE.LVL3_CAT_CD,'-9999',''),',,',''),',','')
								End
							End
							)
							EDW_Catastrophe_Code
							,UPPER(Left(isNull(RDC.CLM_TXN_ASLOB,'0'),6)) as ASLOB_Code
							,Convert(Varchar(5),
							Case
								When ATP.AwwFlag = 'Y' Then ATP.MasterAffiliateFlag
							Else
								--Not AWW Policy, continue to send Assumed/Direct Flag
								''
							END) as UDF_15_Master_Indicator		
							,Convert(Varchar(30),
							Case
								When ATP.AwwFlag = 'Y' Then
								--AWW Policy
									Case 
										When ATP.MasterAffiliateFlag = 'M' Then MPD.BRANCH_CD
										When ATP.MasterAffiliateFlag = 'A' Then APAE.Affiliate_Branch_CD
										When ATP.MasterAffiliateFlag = 'S' Then APAE.Affiliate_Branch_CD
									End
							Else
								--Not AWW Policy, continue to send Assumed/Direct Flag
								MPD.BRANCH_CD
							END) as EDW_Affiliate_Branch,
							Convert(Varchar(100),UPPER(ATP.PGM_PROGRAM_MANAGER)) as EDW_Program_Indicator,
							Convert(Varchar(100),UPPER(ATP.DR_SUBPROGRAM)) as EDW_Other_Indicator							
						INTO #All_Loss_Trans
						--Updated the Below Query Block to get the Correct Claim Section.
					From  EDW_PREPROD.dbo.MAP_POLICY_DIRECT MPD
					INNER JOIN ETL.Procede.InwardBridgeSource InwSource 
						ON MPD.POLICY_SOURCE collate SQL_Latin1_General_CP1_CI_AS = InwSource.InwardBridgeSource_EDW AND InwSource.ActiveFlag_Claims =1 
									Left Outer Join EDW_PREPROD.WHSUSR.RS_DIRECT_CLAIM RDC -- Join to get monetary transactions
										   on RDC.DIRECT_MSTR_PLCY_OID = MPD.BE_ID
									Inner Join  EDW_PREPROD.dbo.MAP_CLM_EDW MCE -- Get Claim Information
										   on RDC.CLM_SECT_OID = MCE.BE_ID
									Left Outer Join  EDW_PREPROD.dbo.MAP_TIME MT
										   on MT.BE_ID=RDC.REPORTING_DAY__OID -- Get Reporting Date
									Left Outer Join  EDW_PREPROD.dbo.ATT_CLAIM_MVMT_TYPE_2_EDW ACT2 -- Get Movement Type
										   on ACT2.BE_ID = RDC.CLAIM_MVMT_TYPE_2_OID
									Left Outer Join  EDW_PREPROD.dbo.MAP_ORIGINAL_CURRENCY ORGCUR -- Get Original Currency
										  on ORGCUR.BE_ID = RDC.ORIG_ORIG_CURR_OID
									Left Outer Join  EDW_PREPROD.dbo.MAP_TIME MTT -- Get Transaction Date
										  on MTT.BE_ID=RDC.ENTRY_DATE_DAY__OID
									Left Outer Join EDW_PREPROD.DBO.ATT_PLCY_EDW ATP -- Get allocation information and Type of Orig
										  ON ATP.MSTR_PLCY_CD = MPD.MSTR_PLCY_CD	 
									Left Outer Join EDW_PREPROD.dbo.ATT_PLCY_SECT_DET_EDW PSD -- Get Occurance Limit
										 on PSD.BE_ID = MPD.PLCY_SECT_DET 
									Left Outer join EDW_PREPROD.dbo.MAP_FGU_AMOUNT fgu -- mas 05/15/2013 
										on fgu.BE_ID = RDC.FGU_AMOUNT_OID and fgu.END_DATE='12/31/9999'
									--AWW Table
									Left Outer Join EDW_PREPROD.dbo.ATT_PLCY_AFFILIATE_EDW APAE
										on APAE.PLCY_NBR = ATP.PLCY_NBR Collate Latin1_General_CI_AI
						Where	--MPD.POLICY_SOURCE IN ( 'FIRSTGEN', 'WEBSURE') And 
								ACT2.END_DATE = '12/31/9999' 
								And ACT2.CLM_MVMT_TYP2_CD <> '-9999'
								And MCE.CLM_MSTR_REF <> '-9999'
								And MCE.CLM_SECT <> '$NOOID'
								And isNull(fgu.FGU_AMT_CD,'0') <> '1' -- exclude transactions marked as FGU Amounts
								And (isNull(RDC.CLM_PD_ORIG,0) <> 0 OR isNull(RDC.CLM_RES_ORIG,0) <> 0)
								--AND (MTT.K2PERIOD_oF_TIME>=@dtEDWStartDate And MTT.K2PERIOD_oF_TIME<= @dtEDWEndDate) -- Date when a new Dollar Transaction has come into iVos for a Claim
								AND RDC.audit_number IN
									(
										SELECT audit_number FROM #missing_rs_audit_numbers
										UNION
										SELECT audit_number FROM #missing_rs_audit_numbers_premium
										UNION
										SELECT audit_number FROM #missing_rs_audit_numbers_genius_ebao
										UNION
										SELECT audit_number FROM #missing_rs_audit_numbers_ebao_na
									)			
				
				--Finally return the result set.													
				Select * From #All_Loss_Trans								
			End	
	

			ELSE If @strSource = 'PREMIUM'
			--special handling for Premium
			BEGIN
			--Drop the Temporary Table if it already exists.
				IF  EXISTS 
					(Select Name from tempdb.dbo.sysobjects where ID = Object_ID('tempdb..#Src_Loss_Trans_prm') AND Type = 'U') 
				BEGIN
					DROP TABLE #Src_Loss_Trans_prm
				END

				--Get missed audit_number
				IF  EXISTS 
					(Select Name from tempdb.dbo.sysobjects where ID = Object_ID('tempdb..#missing_rs_audit_numbers_src_prm') AND Type = 'U') 
				BEGIN
					DROP TABLE #missing_rs_audit_numbers_scr_prm
				END

				-- PREMIUM Only
				SELECT DISTINCT RDC.audit_number AS audit_number
			    INTO #missing_rs_audit_numbers_scr_prm
				FROM EDW_PREPROD.WHSUSR.RS_DIRECT_CLAIM RDC
				JOIN EDW_PREPROD.dbo.MAP_POLICY_DIRECT MPD
						on RDC.DIRECT_MSTR_PLCY_OID = MPD.BE_ID
				LEFT OUTER JOIN [ETL].[Procede].[ARCH_InwardLossData]  ARCH ON 
					Convert(Varchar(50),Case
									When RDC.CLM_PD_ORIG <> 0 and RDC.CLM_RES_ORIG  = 0 Then 
											Convert(Varchar(50),RDC.audit_number+'P')
									When RDC.CLM_RES_ORIG  <> 0 and RDC.CLM_PD_ORIG = 0 Then
										Convert(Varchar(50),RDC.audit_number+'R')
							END) 	collate SQL_Latin1_General_CP1_CI_AS = ARCH.Business_Object_ID  
				Left Outer Join  EDW_PREPROD.dbo.MAP_TIME MTT -- Get Loss Transaction Date
						on MTT.BE_ID=RDC.ENTRY_DATE_DAY__OID
				WHERE RDC.source_key  IN (5,6,7)  --PREMIUM 
				And (isNull(RDC.CLM_PD_ORIG,0) <> 0 OR isNull(RDC.CLM_RES_ORIG,0) <> 0)
				And (MPD.INCEPT__1 >= '04/01/2020' ) 
				AND (
					(MPD.PLCY_PROD_DEPT_CD IN ('C8', 'C8H', 'CMOT', 'CWC','C8FAS','C8L') )
					OR
					(MPD.PLCY_PROD_DEPT_CD IN ('CP1','PP2') AND MPD.PLCY_LOB_CD IN ('CAP','CIT','CSV','WWC','CMCS_HK','CMCC_HK','CMC_HK','AEC_HK','PWW'))
					)
				And MTT.K2PERIOD_OF_TIME <= @dtEDWEndDate
				and MTT.K2PERIOD_OF_TIME >= @dtEDWStartDate -15
				and ARCH.Business_Object_ID is NULL


				
						Select   
							Convert(Varchar(50),Case
									When RDC.CLM_PD_ORIG <> 0 and RDC.CLM_RES_ORIG  = 0 Then 
											Convert(Varchar(50),RDC.audit_number+'P')
									When RDC.CLM_RES_ORIG  <> 0 and RDC.CLM_PD_ORIG = 0 Then
										Convert(Varchar(50),RDC.audit_number+'R')
							END) as Business_Object_ID
							,MPD.INSRD_CD as  Inward_Risk_Corp_Code
							,Convert(Varchar(24),MPD.PLCY_NBR) Inward_Risk_ID
							,Year(MPD.INCEPT__1) Inward_Risk_Year 
							,Convert(Varchar(15),MPD.INCEPT__1,112) Inward_Risk_EffectiveDate
							,Replace(Convert(Varchar(15),MPD.INCEPT__1,108),':','') Inward_Risk_EffectiveTime
							,MCE.CLM_MSTR_REF as        Claim_ID
							,MPD.INSRD_CD           Claim_Corp
							,Convert(Varchar(50),MPD.PLCY_PROD_DEPT_CD) Product_Line -- Updated from PROD_DEPT_CD to PLCY_PROD_DEPT_CD to match with Prod Line Hry Query
							,Convert(Varchar(50),isNull(RTrim(MPD.PLCY_LOB_CD),'NOMAP')) Coverage_Line_Code
							,Convert(Varchar(50),isNull(RDC.Coverage,'NOMAP')) Coverage_Sub_Line_Code
							,Year(MT.K2PERIOD_OF_TIME) Booking_Period_Year
							,Convert(numeric(2,0),Replicate('0',2-len(Month(MT.K2PERIOD_OF_TIME))) + Convert(Varchar(2),Month(MT.K2PERIOD_OF_TIME))) Booking_Period_Month
							,Convert(numeric(8,0),Convert(Varchar(15),MTT.K2PERIOD_OF_TIME,112)) Direct_Entry_Date
							,Convert(numeric(6,0),Replace(Convert(Varchar(15),MTT.K2PERIOD_OF_TIME,108),':','')) Direct_Entry_Time
							,ACT2.CLM_MVMT_TYP2_CD as Actual_Transaction_Code
							,ACT2.CLM_MVMT_TYP2_CD as Derived_Transaction_Code
							,Case
								When RDC.CLM_PD_ORIG <> 0 and RDC.CLM_RES_ORIG  = 0  Then 'Paid'
								When RDC.CLM_RES_ORIG  <> 0 and RDC.CLM_PD_ORIG = 0 Then 'Reserve'
							END as Tran_Type 
							,CASE
								When ACT2.CLM_MVMT_TYP2_CD ='SUB'  OR ACT2.CLM_MVMT_TYP2_CD ='SAL' Then RDC.CLM_PD_ORIG * -1
								Else RDC.CLM_PD_ORIG  
							END PaidAmount
							,CASE
								When ACT2.CLM_MVMT_TYP2_CD ='SUB'  OR ACT2.CLM_MVMT_TYP2_CD ='SAL' Then RDC.CLM_RES_ORIG * -1
								Else RDC.CLM_RES_ORIG  
							END ReserveAmount									
							,Case 
								   When RDC.CLM_PD_ORIG <> 0 and RDC.CLM_RES_ORIG  = 0 Then 
									CASE
										When ACT2.CLM_MVMT_TYP2_CD ='SUB' OR ACT2.CLM_MVMT_TYP2_CD ='SAL' Then RDC.CLM_PD_ORIG * -1
										ELSE RDC.CLM_PD_ORIG
									END
								   When RDC.CLM_RES_ORIG  <> 0 and RDC.CLM_PD_ORIG = 0 Then
										CASE
											When ACT2.CLM_MVMT_TYP2_CD ='SUB' OR ACT2.CLM_MVMT_TYP2_CD ='SAL' Then RDC.CLM_RES_ORIG * -1
											ELSE RDC.CLM_RES_ORIG
										END										   
							 END as Amount
							,ORGCUR.ORIG_CURR_CD AS Currency_Code	
							,Convert(Varchar(10),'PRMIUM') Transaction_Source
							--,Convert(Varchar(10),UPPER(MCE.CLAIM_SOURCE)) Transaction_Source
							,Convert(Varchar(1),'U') as Disposition
							,Convert(Varchar(5),'TBD') Claim_Feature
							,isNull(MTT.K2PERIOD_oF_TIME,MCE.ATTCH_DT) Claim_Attch_Entry_Date -- Claim Entry or Attach Date
							,MPD.MSTR_PLCY_CD
							,MPD.PLCY_COV_TYPE_CD
							,MPD.BE_ID MPD_BE_ID --  To Use it with EDW_PREPROD.WHSUSR.RS_DIRECT_UNDERWRITING RDU in Next Step
							,0 PREM_FLAG
							,0 Loss_Count
							,0 RES_AMT
							,0 PD_AMT		
							,IsNull(MPD.RISK_LOC_ST_NAME, 'XXX') Risk_Location_State
							,CASE WHEN ISNULL(MPD.RISK_LOC_ST_CD,'XXX') ='Not classified at this level' THEN '-9999' Else ISNULL(MPD.RISK_LOC_ST_CD,'XXX') END Risk_Location_State_Code
							,MPD.ASSRD_ST
							,ISNULL(MCE.LOSS_AREA_CD,'XXX')  Loss_Location		
							,Convert(Varchar(255),'') DR_DefenseIO		  	
							,Convert(Varchar(255),'-9999') Derived_DR_DefenseIO		
							,CASE 
								  WHEN MCE.CLM_STATUS_CD = '1' OR MCE.CLM_STATUS_CD = '0' THEN 'OPEN'
								  WHEN MCE.CLM_STATUS_CD = '2' THEN 'REOPEN'
								  WHEN MCE.CLM_STATUS_CD = '4' THEN 'CLOSE'
								  ELSE 'CLOSE'
							END CLAIM_STATUS
							,'Direct' DataSrc
							,Convert(Varchar(255),ATP.SUBTREATYALLOC) EDW_UDF_6_Treaty_Alloc
							,Convert(Varchar(5),
								Case
									When UPPER(ATP.CONSTRUCTION) = 'YES' Then 'Yes'
									Else 'No'
								End
								) UDF_12_ConstructionInd	
							,PSD.OCC_LIMIT  Inward_Risk_Limit_Amount	
							,Convert(Numeric(16,2),NULL) Underlying_Limit_Amount	
							,Convert(Varchar(100),RTRIM(RDC.REINSDESIGNATIONCODE1)) EDW_ReInsuranceDesig
							,Convert(Varchar(100),RTRIM(CASE WHEN RDC.REINSDESIGNATIONCODE2 = '11 GPE' Then Replace(RDC.REINSDESIGNATIONCODE2,' ','') ELSE RDC.REINSDESIGNATIONCODE2 END)) EDW_ReInsuranceDesig2		
							,Convert(Varchar(5),
							CASE
                                When ATP.DR_PUBLICFLAG is NULL or ATP.DR_PUBLICFLAG = 'Uncoded' or ATP.DR_PUBLICFLAG = '' Then 'U'
								Else ATP.DR_PUBLICFLAG
							END
							) UDF_1_Financial_Type			
							--,PSD.BE_NAME Claim_Section_Name
							--,PSD.BE_ID Claim_Section_ID
							,Convert(Varchar(10),RDC.CLM_SECT_OID) UDF_22_ClaimSection
							--,Convert(Varchar(10),Convert(Varchar(10),RDC.CLM_TXN_HDR) + Convert(Varchar(10),RDC.CLM_TXN_AMT)) UDF_21_TransactionID
							,MPD.BRANCH_CD EDW_Profit_Center_Code
							,Convert(Varchar(255),
							Case
								When MPD.PLCY_PROD_DEPT_CD = 'C1' Then -- General Casuality Claims
								Case
									When Replace(Replace(MCE.LVL2_CAT_CD + ',' + MCE.LVL3_CAT_CD,'-9999',''),',','') = '' Then '-9999'
									Else Replace(Replace(MCE.LVL2_CAT_CD + ',' + MCE.LVL3_CAT_CD,'-9999',''),',','')
								End
								
							Else
								Case
									When Replace(Replace(Replace(MCE.LVL1_CAT_CD + ',' + MCE.LVL2_CAT_CD + ',' + MCE.LVL3_CAT_CD,'-9999',''),',,',''),',','') = '' Then '-9999'
									Else Replace(Replace(Replace(MCE.LVL1_CAT_CD + ',' + MCE.LVL2_CAT_CD + ',' + MCE.LVL3_CAT_CD,'-9999',''),',,',''),',','')
								End
							End
							)
							EDW_Catastrophe_Code
							,UPPER(Left(isNull(RDC.CLM_TXN_ASLOB,'0'),6)) as ASLOB_Code
							,Convert(Varchar(5),'') as UDF_15_Master_Indicator	--Not AWW Policy
							,Convert(Varchar(30),MPD.BRANCH_CD) as EDW_Affiliate_Branch, --Not AWW Policy
							Convert(Varchar(100),UPPER(ATP.PGM_PROGRAM_MANAGER)) as EDW_Program_Indicator,
							Convert(Varchar(100),UPPER(ATP.DR_SUBPROGRAM)) as EDW_Other_Indicator							
						INTO #Src_Loss_Trans_prm
						--Updated the Below Query Block to get the Correct Claim Section.
					From  EDW_PREPROD.dbo.MAP_POLICY_DIRECT MPD
						Left Outer Join EDW_PREPROD.WHSUSR.RS_DIRECT_CLAIM RDC -- Join to get monetary transactions
										   on RDC.DIRECT_MSTR_PLCY_OID = MPD.BE_ID
									Inner Join  EDW_PREPROD.dbo.MAP_CLM_EDW MCE -- Get Claim Information
										   on RDC.CLM_SECT_OID = MCE.BE_ID
									Left Outer Join  EDW_PREPROD.dbo.MAP_TIME MT
										   on MT.BE_ID=RDC.REPORTING_DAY__OID -- Get Reporting Date
									Left Outer Join  EDW_PREPROD.dbo.ATT_CLAIM_MVMT_TYPE_2_EDW ACT2 -- Get Movement Type
										   on ACT2.BE_ID = RDC.CLAIM_MVMT_TYPE_2_OID
									Left Outer Join  EDW_PREPROD.dbo.MAP_ORIGINAL_CURRENCY ORGCUR -- Get Original Currency
										  on ORGCUR.BE_ID = RDC.ORIG_ORIG_CURR_OID
									Left Outer Join  EDW_PREPROD.dbo.MAP_TIME MTT -- Get Transaction Date
										  on MTT.BE_ID=RDC.ENTRY_DATE_DAY__OID
									Left Outer Join EDW_PREPROD.DBO.ATT_PLCY_EDW ATP -- Get allocation information and Type of Orig
										  ON ATP.MSTR_PLCY_CD = MPD.MSTR_PLCY_CD	 
									Left Outer Join EDW_PREPROD.dbo.ATT_PLCY_SECT_DET_EDW PSD -- Get Occurance Limit
										 on PSD.BE_ID = MPD.PLCY_SECT_DET 
						WHERE RDC.source_key  IN (5,6,7)  --PREMIUM 
								And ACT2.END_DATE = '12/31/9999' 
								And ACT2.CLM_MVMT_TYP2_CD <> '-9999'
								And MCE.CLM_MSTR_REF <> '-9999'
								And MCE.CLM_SECT <> '$NOOID'
								And (isNull(RDC.CLM_PD_ORIG,0) <> 0 OR isNull(RDC.CLM_RES_ORIG,0) <> 0)
								--AND (MTT.K2PERIOD_oF_TIME>=@dtEDWStartDate And MTT.K2PERIOD_oF_TIME<= @dtEDWEndDate) -- Date when a new Dollar Transaction has come into iVos for a Claim
								AND RDC.audit_number IN
									(SELECT audit_number FROM #missing_rs_audit_numbers_scr_prm	)	
				
			--Finally return the result set.													
				Select * From #Src_Loss_Trans_prm	
			
			END
			
			Else -- All other sources - by source
			Begin

				--Drop the Temporary Table if it already exists.
				IF  EXISTS 
					(Select Name from tempdb.dbo.sysobjects where ID = Object_ID('tempdb..#Src_Loss_Trans') AND Type = 'U') 
				BEGIN
					DROP TABLE #Src_Loss_Trans
				END

				--Get missed audit_number
				IF  EXISTS 
					(Select Name from tempdb.dbo.sysobjects where ID = Object_ID('tempdb..#missing_rs_audit_numbers_src') AND Type = 'U') 
				BEGIN
					DROP TABLE #missing_rs_audit_numbers_scr
				END
				
				SELECT DISTINCT RDC.audit_number AS audit_number
			    INTO #missing_rs_audit_numbers_src
				FROM EDW_PREPROD.WHSUSR.RS_DIRECT_CLAIM RDC
				LEFT OUTER JOIN [ETL].[Procede].[ARCH_InwardLossData]  ARCH ON 
					Convert(Varchar(50),Case
									When RDC.CLM_PD_ORIG <> 0 and RDC.CLM_RES_ORIG  = 0 Then 
											Convert(Varchar(50),RDC.audit_number+'P')
									When RDC.CLM_RES_ORIG  <> 0 and RDC.CLM_PD_ORIG = 0 Then
										Convert(Varchar(50),RDC.audit_number+'R')
							END) 	collate SQL_Latin1_General_CP1_CI_AS = ARCH.Business_Object_ID  
				Left Outer Join  EDW_PREPROD.dbo.MAP_TIME MTT -- Get Loss Transaction Date
						on MTT.BE_ID=RDC.ENTRY_DATE_DAY__OID
				WHERE source_key  IN --in (9,10,11) --Transaction_Source='FIRSTG', 'WEBSURE'
					( select source_key  from Insight.dbo.sources
						INNER JOIN ETL.Procede.InwardBridgeSource InwSource 
						ON CASE LEFT(source_name,4) WHEN 'FGEN' THEN 'FIRSTGEN' ELSE source_name END = InwSource.InwardBridgeSource_EDW AND InwSource.ActiveFlag_Claims =1
						and source_key not IN (1,2,3) 
						WHERE InwSource.InwardBridgeSource_EDW = @strSource )
				And (isNull(RDC.CLM_PD_ORIG,0) <> 0 OR isNull(RDC.CLM_RES_ORIG,0) <> 0)
				And MTT.K2PERIOD_OF_TIME <= @dtEDWEndDate
				and MTT.K2PERIOD_OF_TIME >= @dtEDWStartDate -30
				and ARCH.Business_Object_ID is NULL
				

						Select   
							Convert(Varchar(50),Case
									When RDC.CLM_PD_ORIG <> 0 and RDC.CLM_RES_ORIG  = 0 Then 
											Convert(Varchar(50),RDC.audit_number+'P')
									When RDC.CLM_RES_ORIG  <> 0 and RDC.CLM_PD_ORIG = 0 Then
										Convert(Varchar(50),RDC.audit_number+'R')
							END) as Business_Object_ID
							,MPD.INSRD_CD as  Inward_Risk_Corp_Code
							,Convert(Varchar(24),MPD.PLCY_NBR) Inward_Risk_ID
							,Year(MPD.INCEPT__1) Inward_Risk_Year 
							,Convert(Varchar(15),MPD.INCEPT__1,112) Inward_Risk_EffectiveDate
							,Replace(Convert(Varchar(15),MPD.INCEPT__1,108),':','') Inward_Risk_EffectiveTime
							,MCE.CLM_MSTR_REF as        Claim_ID
							,MPD.INSRD_CD           Claim_Corp
							,Convert(Varchar(50),MPD.PLCY_PROD_DEPT_CD) Product_Line -- Updated from PROD_DEPT_CD to PLCY_PROD_DEPT_CD to match with Prod Line Hry Query
							,Convert(Varchar(50),isNull(RTrim(MPD.PLCY_LOB_CD),'NOMAP')) Coverage_Line_Code
							,Convert(Varchar(50),isNull(RDC.Coverage,'NOMAP')) Coverage_Sub_Line_Code
							,Year(MT.K2PERIOD_OF_TIME) Booking_Period_Year
							,Convert(numeric(2,0),Replicate('0',2-len(Month(MT.K2PERIOD_OF_TIME))) + Convert(Varchar(2),Month(MT.K2PERIOD_OF_TIME))) Booking_Period_Month
							,Convert(numeric(8,0),Convert(Varchar(15),MTT.K2PERIOD_OF_TIME,112)) Direct_Entry_Date
							,Convert(numeric(6,0),Replace(Convert(Varchar(15),MTT.K2PERIOD_OF_TIME,108),':','')) Direct_Entry_Time
							,ACT2.CLM_MVMT_TYP2_CD as Actual_Transaction_Code
							,ACT2.CLM_MVMT_TYP2_CD as Derived_Transaction_Code
							,Case
								When RDC.CLM_PD_ORIG <> 0 and RDC.CLM_RES_ORIG  = 0  Then 'Paid'
								When RDC.CLM_RES_ORIG  <> 0 and RDC.CLM_PD_ORIG = 0 Then 'Reserve'
							END as Tran_Type 
							,CASE
								When ACT2.CLM_MVMT_TYP2_CD ='SUB'  OR ACT2.CLM_MVMT_TYP2_CD ='SAL' Then RDC.CLM_PD_ORIG * -1
								Else RDC.CLM_PD_ORIG  
							END PaidAmount
							,CASE
								When ACT2.CLM_MVMT_TYP2_CD ='SUB'  OR ACT2.CLM_MVMT_TYP2_CD ='SAL' Then RDC.CLM_RES_ORIG * -1
								Else RDC.CLM_RES_ORIG  
							END ReserveAmount									
							,Case 
								   When RDC.CLM_PD_ORIG <> 0 and RDC.CLM_RES_ORIG  = 0 Then 
									CASE
										When ACT2.CLM_MVMT_TYP2_CD ='SUB' OR ACT2.CLM_MVMT_TYP2_CD ='SAL' Then RDC.CLM_PD_ORIG * -1
										ELSE RDC.CLM_PD_ORIG
									END
								   When RDC.CLM_RES_ORIG  <> 0 and RDC.CLM_PD_ORIG = 0 Then
										CASE
											When ACT2.CLM_MVMT_TYP2_CD ='SUB' OR ACT2.CLM_MVMT_TYP2_CD ='SAL' Then RDC.CLM_RES_ORIG * -1
											ELSE RDC.CLM_RES_ORIG
										END										   
							 END as Amount
							,ORGCUR.ORIG_CURR_CD AS Currency_Code	
							,Convert(Varchar(10),InwardBridgeSource_Procede) Transaction_Source
							--,Convert(Varchar(10),UPPER(MCE.CLAIM_SOURCE)) Transaction_Source
							,Convert(Varchar(1),'U') as Disposition
							,Convert(Varchar(5),'TBD') Claim_Feature
							,isNull(MTT.K2PERIOD_oF_TIME,MCE.ATTCH_DT) Claim_Attch_Entry_Date -- Claim Entry or Attach Date
							,MPD.MSTR_PLCY_CD
							,MPD.PLCY_COV_TYPE_CD
							,MPD.BE_ID MPD_BE_ID --  To Use it with EDW_PREPROD.WHSUSR.RS_DIRECT_UNDERWRITING RDU in Next Step
							,0 PREM_FLAG
							,0 Loss_Count
							,0 RES_AMT
							,0 PD_AMT		
							,MPD.RISK_LOC_ST_NAME Risk_Location_State
							,CASE WHEN MPD.RISK_LOC_ST_CD ='Not classified at this level' THEN '-9999' Else MPD.RISK_LOC_ST_CD END Risk_Location_State_Code
							,MPD.ASSRD_ST
							,MCE.LOSS_AREA_CD Loss_Location		
							,Convert(Varchar(255),'') DR_DefenseIO		  	
							,Convert(Varchar(255),'-9999') Derived_DR_DefenseIO		
							,CASE 
								  WHEN MCE.CLM_STATUS_CD = '1' OR MCE.CLM_STATUS_CD = '0' THEN 'OPEN'
								  WHEN MCE.CLM_STATUS_CD = '2' THEN 'REOPEN'
								  WHEN MCE.CLM_STATUS_CD = '4' THEN 'CLOSE'
								  ELSE 'CLOSE'
							END CLAIM_STATUS
							,'Direct' DataSrc
							,Convert(Varchar(255),ATP.SUBTREATYALLOC) EDW_UDF_6_Treaty_Alloc
							,Convert(Varchar(5),
								Case
									When UPPER(ATP.CONSTRUCTION) = 'YES' Then 'Yes'
									Else 'No'
								End
								) UDF_12_ConstructionInd	
							,PSD.OCC_LIMIT  Inward_Risk_Limit_Amount	
							,Convert(Numeric(16,2),NULL) Underlying_Limit_Amount	
							,Convert(Varchar(100),RTRIM(RDC.REINSDESIGNATIONCODE1)) EDW_ReInsuranceDesig
							,Convert(Varchar(100),RTRIM(CASE WHEN RDC.REINSDESIGNATIONCODE2 = '11 GPE' Then Replace(RDC.REINSDESIGNATIONCODE2,' ','') ELSE RDC.REINSDESIGNATIONCODE2 END)) EDW_ReInsuranceDesig2		
							,Convert(Varchar(5),
							CASE
								When ATP.DR_PUBLICFLAG is NULL or ATP.DR_PUBLICFLAG = 'Uncoded' or ATP.DR_PUBLICFLAG = '' Then 'U'
								Else ATP.DR_PUBLICFLAG
							END
							) UDF_1_Financial_Type			
							--,PSD.BE_NAME Claim_Section_Name
							--,PSD.BE_ID Claim_Section_ID
							,Convert(Varchar(10),RDC.CLM_SECT_OID) UDF_22_ClaimSection
							--,Convert(Varchar(10),Convert(Varchar(10),RDC.CLM_TXN_HDR) + Convert(Varchar(10),RDC.CLM_TXN_AMT)) UDF_21_TransactionID
							,MPD.BRANCH_CD EDW_Profit_Center_Code
							,Convert(Varchar(255),
							Case
								When MPD.PLCY_PROD_DEPT_CD = 'C1' Then -- General Casuality Claims
								Case
									When Replace(Replace(MCE.LVL2_CAT_CD + ',' + MCE.LVL3_CAT_CD,'-9999',''),',','') = '' Then '-9999'
									Else Replace(Replace(MCE.LVL2_CAT_CD + ',' + MCE.LVL3_CAT_CD,'-9999',''),',','')
								End
								
							Else
								Case
									When Replace(Replace(Replace(MCE.LVL1_CAT_CD + ',' + MCE.LVL2_CAT_CD + ',' + MCE.LVL3_CAT_CD,'-9999',''),',,',''),',','') = '' Then '-9999'
									Else Replace(Replace(Replace(MCE.LVL1_CAT_CD + ',' + MCE.LVL2_CAT_CD + ',' + MCE.LVL3_CAT_CD,'-9999',''),',,',''),',','')
								End
							End
							)
							EDW_Catastrophe_Code
							,UPPER(Left(isNull(RDC.CLM_TXN_ASLOB,'0'),6)) as ASLOB_Code
							,Convert(Varchar(5),
							Case
								When ATP.AwwFlag = 'Y' Then ATP.MasterAffiliateFlag
							Else
								--Not AWW Policy, continue to send Assumed/Direct Flag
								''
							END) as UDF_15_Master_Indicator		
							,Convert(Varchar(30),
							Case
								When ATP.AwwFlag = 'Y' Then
								--AWW Policy
									Case 
										When ATP.MasterAffiliateFlag = 'M' Then MPD.BRANCH_CD
										When ATP.MasterAffiliateFlag = 'A' Then APAE.Affiliate_Branch_CD
										When ATP.MasterAffiliateFlag = 'S' Then APAE.Affiliate_Branch_CD
									End
							Else
								--Not AWW Policy, continue to send Assumed/Direct Flag
								MPD.BRANCH_CD
							END) as EDW_Affiliate_Branch,
							Convert(Varchar(100),UPPER(ATP.PGM_PROGRAM_MANAGER)) as EDW_Program_Indicator,
							Convert(Varchar(100),UPPER(ATP.DR_SUBPROGRAM)) as EDW_Other_Indicator							
						INTO #Src_Loss_Trans
						--Updated the Below Query Block to get the Correct Claim Section.
					From  EDW_PREPROD.dbo.MAP_POLICY_DIRECT MPD
					INNER JOIN ETL.Procede.InwardBridgeSource InwSource 
						ON MPD.POLICY_SOURCE collate SQL_Latin1_General_CP1_CI_AS = InwSource.InwardBridgeSource_EDW AND InwSource.ActiveFlag_Claims =1 
									Left Outer Join EDW_PREPROD.WHSUSR.RS_DIRECT_CLAIM RDC -- Join to get monetary transactions
										   on RDC.DIRECT_MSTR_PLCY_OID = MPD.BE_ID
									Inner Join  EDW_PREPROD.dbo.MAP_CLM_EDW MCE -- Get Claim Information
										   on RDC.CLM_SECT_OID = MCE.BE_ID
									Left Outer Join  EDW_PREPROD.dbo.MAP_TIME MT
										   on MT.BE_ID=RDC.REPORTING_DAY__OID -- Get Reporting Date
									Left Outer Join  EDW_PREPROD.dbo.ATT_CLAIM_MVMT_TYPE_2_EDW ACT2 -- Get Movement Type
										   on ACT2.BE_ID = RDC.CLAIM_MVMT_TYPE_2_OID
									Left Outer Join  EDW_PREPROD.dbo.MAP_ORIGINAL_CURRENCY ORGCUR -- Get Original Currency
										  on ORGCUR.BE_ID = RDC.ORIG_ORIG_CURR_OID
									Left Outer Join  EDW_PREPROD.dbo.MAP_TIME MTT -- Get Transaction Date
										  on MTT.BE_ID=RDC.ENTRY_DATE_DAY__OID
									Left Outer Join EDW_PREPROD.DBO.ATT_PLCY_EDW ATP -- Get allocation information and Type of Orig
										  ON ATP.MSTR_PLCY_CD = MPD.MSTR_PLCY_CD	 
									Left Outer Join EDW_PREPROD.dbo.ATT_PLCY_SECT_DET_EDW PSD -- Get Occurance Limit
										 on PSD.BE_ID = MPD.PLCY_SECT_DET 
									Left Outer join EDW_PREPROD.dbo.MAP_FGU_AMOUNT fgu -- mas 05/15/2013 
										on fgu.BE_ID = RDC.FGU_AMOUNT_OID and fgu.END_DATE='12/31/9999'
									--AWW Table
									Left Outer Join EDW_PREPROD.dbo.ATT_PLCY_AFFILIATE_EDW APAE
										on APAE.PLCY_NBR = ATP.PLCY_NBR Collate Latin1_General_CI_AI
						Where	MPD.POLICY_SOURCE= UPPER(@strSource) 
								And ACT2.END_DATE = '12/31/9999' 
								And ACT2.CLM_MVMT_TYP2_CD <> '-9999'
								And MCE.CLM_MSTR_REF <> '-9999'
								And MCE.CLM_SECT <> '$NOOID'
								And isNull(fgu.FGU_AMT_CD,'0') <> '1' -- exclude transactions marked as FGU Amounts
								And (isNull(RDC.CLM_PD_ORIG,0) <> 0 OR isNull(RDC.CLM_RES_ORIG,0) <> 0)
								--AND (MTT.K2PERIOD_oF_TIME>=@dtEDWStartDate And MTT.K2PERIOD_oF_TIME<= @dtEDWEndDate) -- Date when a new Dollar Transaction has come into iVos for a Claim
								AND RDC.audit_number IN
									(
										SELECT audit_number FROM #missing_rs_audit_numbers_src
									)			
				
				--Finally return the result set.													
				Select * From #Src_Loss_Trans								
			End

	COMMIT TRANSACTION 
END TRY
BEGIN CATCH
        
        IF @@TRANCOUNT > 0 
            BEGIN
                ROLLBACK TRANSACTION ;
            END

        SET @vdt_process_end_datetime = CURRENT_TIMESTAMP

        SET @vs_user_message = 'Error: Loading destination_table_name between '
            + CAST(@vn_last_processed_event_id + 1 AS VARCHAR) + ' and '
            + CAST(@vn_max_event_id AS VARCHAR) + '.'

		/*Update etl_controller:*/

         EXEC etl.dbo.update_etl_controller @ps_process_name = @vs_process_name,
            @pn_rows_processed = @vn_rows_processed,
            @pdt_process_start_datetime = @vdt_process_start_datetime,
            @pdt_data_datetime = @vdt_data_datetime,
            @pdt_process_end_datetime = @vdt_process_end_datetime,
            @pn_error_number = @vn_error, @ps_comment = @vs_user_message,
            @pn_max_processed_event_id = @vn_max_event_id
            
		/*Log error in error_log table */

        EXEC etl.dbo.insert_error_log @process_name = @vs_process_name,
            @object_name = @vs_object_name, @user_message = @vs_user_message,
            @status = 0, @remedy = 'Contact EDW team'

		/*Raise error to SQL Agent*/

        SET @vs_user_message = ERROR_MESSAGE() ;
        SET @vn_error_severity = ERROR_SEVERITY() ;
        SET @vn_error_state = ERROR_STATE() ;

        RAISERROR ( @vs_user_message, @vn_error_severity, @vn_error_state )

END CATCH
