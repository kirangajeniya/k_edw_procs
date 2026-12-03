-- Database: ETL
-- Schema: Procede
-- Procedure: usp_Get_InwardLoss_Data


CREATE Procedure Procede.usp_Get_InwardLoss_Data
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

* 03/07/17 MAS					8.00			FIRSTGEN Added to the GENIUS Loads
												WHERE clause is changed to use @strSource instead of hardcoding
												Added #IVOS_Loss_Trans,  added Policy Expiration Date to the iVos select 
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
			ELSE If @strSource = 'iVos'
			Begin

			--Drop the Temporary Table if it already exists.
				IF  EXISTS 
					(Select Name from tempdb.dbo.sysobjects where ID = Object_ID('tempdb..#IVOS_Loss_Trans') AND Type = 'U') 
				BEGIN
					DROP TABLE #IVOS_Loss_Trans
				END
						Select   
							Convert(Varchar(50),Convert(Varchar(50),MCE.BE_ID) + Convert(Varchar(50),RDC.CLM_TXN_HDR)) as Business_Object_ID
							,MPD.INSRD_CD as  Inward_Risk_Corp_Code
							,Convert(Varchar(24),MPD.PLCY_NBR) Inward_Risk_ID
							--,Year(VECM.POLICY_EFFECTIVE_DATE) Inward_Risk_Year -- Updated on 04/26/2010 to use this date.
							--,Convert(Varchar(15),VECM.POLICY_EFFECTIVE_DATE,112) Inward_Risk_EffectiveDate
							--,Convert(Varchar(15),0) Inward_Risk_EffectiveTime
							,Year(MPD.INCEPT__1) Inward_Risk_Year 
							,Convert(Varchar(15),MPD.INCEPT__1,112) Inward_Risk_EffectiveDate
							,Replace(Convert(Varchar(15),MPD.INCEPT__1,108),':','') Inward_Risk_EffectiveTime
							,MCE.CLM_MSTR_REF as        Claim_ID
							,MPD.INSRD_CD           Claim_Corp
							,Convert(Varchar(50),MPD.PLCY_PROD_DEPT_CD) Product_Line -- Updated from PROD_DEPT_CD to PLCY_PROD_DEPT_CD to match with Prod Line Hry Query
							,Convert(Varchar(50),isNull(RTrim(MPD.PLCY_LOB_CD),'NOMAP')) Coverage_Line_Code
							--,Convert(Varchar(50),isNull(REPLACE(UPPER(RDC.Coverage),'&',''),'NOMAP')) Coverage_Sub_Line_Code
							,Convert(Varchar(50),isNull(UPPER(
							CASE RDC.COVERAGE Collate SQL_Latin1_General_CP1_CI_AS
									WHEN 'D&O' THEN  'DO'
									WHEN 'E&O' THEN  'EO'
									WHEN 'K&R' THEN  'KR'
									WHEN '1STPARTY' THEN   'STPARTY'
									WHEN 'M&A' THEN  'MA'
									WHEN  'E&OPOLICEO' THEN 'EOPOLICEO'
									WHEN  'E&OPUBOFF' THEN 'EOPUBOFF'
									WHEN  'E&OPOLICEC' THEN 'EOPOLICEC'
								ELSE  RDC.COVERAGE Collate SQL_Latin1_General_CP1_CI_AS
								END
							),'NOMAP')) Coverage_Sub_Line_Code
							,Year(MT.K2PERIOD_OF_TIME) Booking_Period_Year
							,Convert(numeric(2,0),Replicate('0',2-len(Month(MT.K2PERIOD_OF_TIME))) + Convert(Varchar(2),Month(MT.K2PERIOD_OF_TIME))) Booking_Period_Month
							,Convert(numeric(8,0),Convert(Varchar(15),MT.K2PERIOD_OF_TIME,112)) Direct_Entry_Date
							,Convert(numeric(6,0),Replace(Convert(Varchar(15),MT.K2PERIOD_OF_TIME,108),':','')) Direct_Entry_Time
							,ACT2.CLM_MVMT_TYP2_CD as Actual_Transaction_Code
							,CASE
								When RDC.CLM_SUB_PD_ORIG != 0 OR RDC.CLM_SUB_RES_ORIG != 0 Then 'SUB'
								When RDC.CLM_SAL_PD_ORIG != 0 OR RDC.CLM_SAL_RES_ORIG != 0 Then 'SAL'
								Else ACT2.CLM_MVMT_TYP2_CD
							  END Derived_Transaction_Code
							,Case
									  When RDC.CLM_TXN_HDR Like 'DCP%' Then 'Paid'
									  When RDC.CLM_TXN_HDR Like 'DCR%' Then 'Reserve'
							  END as Tran_Type
							,Case
									When RDC.CLM_TXN_HDR Like 'DCP%' And (RDC.CLM_SUB_PD_ORIG != 0 OR RDC.CLM_SAL_PD_ORIG != 0) Then RDC.TRN_AMT * -1
									When RDC.CLM_TXN_HDR Like 'DCP%' Then RDC.TRN_AMT
									Else 0
							  END as PaidAmount
							,Case
								When RDC.CLM_TXN_HDR Like 'DCR%' And (RDC.CLM_SUB_RES_ORIG != 0 OR RDC.CLM_SAL_RES_ORIG != 0) Then RDC.TRN_AMT * -1
								When RDC.CLM_TXN_HDR Like 'DCR%' Then RDC.TRN_AMT 
								Else 0
							   END as ReserveAmount 
							  ,Case
								  When RDC.CLM_TXN_HDR Like 'DCP%' And (RDC.CLM_SUB_PD_ORIG != 0 OR RDC.CLM_SAL_PD_ORIG != 0) Then RDC.TRN_AMT * -1
								  When RDC.CLM_TXN_HDR Like 'DCP%' Then RDC.TRN_AMT 
								  When RDC.CLM_TXN_HDR Like 'DCR%' And (RDC.CLM_SUB_RES_ORIG != 0 OR RDC.CLM_SAL_RES_ORIG != 0) Then RDC.TRN_AMT * -1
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
							,lTrim(rTrim(ATP.DR_SUBDEFENSEIVO)) DR_DefenseIO  		   
							,lTrim(rTrim(
								  Case
									When 
										CASE
											When RDC.CLM_SUB_PD_ORIG != 0 OR RDC.CLM_SAL_PD_ORIG != 0 Then 'SUB'
											Else ACT2.CLM_MVMT_TYP2_CD
										END = 'DEF' Then ATP.DR_SUBDEFENSEIVO
									Else '-9999'
								End)) Derived_DR_DefenseIO
							,CASE 
								WHEN MCE.CLM_STATUS_CD = 1 THEN 'OPEN'
								WHEN MCE.CLM_STATUS_CD = 2 THEN 'REOPEN'
								WHEN MCE.CLM_STATUS_CD = 4 THEN 'CLOSE'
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
							,Convert(Numeric(16,2),CASE
								When MPD.PLCY_PROD_DEPT_CD = 'C1' Then
									CASE
										When isNull(UPPER(RDC.Coverage),'NOMAP') = 'AUTO' Then DR_AUTO_ATTACH
										When isNull(UPPER(RDC.Coverage),'NOMAP') = 'PREMOPS' Then DR_PREMOPS_ATTACH
										When isNull(UPPER(RDC.Coverage),'NOMAP') = 'PRODUCTS' Then DR_PRODUCT_ATTACH
										Else NULL								
									End
								Else NULL
							End) Underlying_Limit_Amount
							,Convert(Varchar(100),RTRIM(RDC.REINSDESIGNATIONCODE1)) EDW_ReInsuranceDesig
							,Convert(Varchar(100),RTRIM(RDC.REINSDESIGNATIONCODE2)) EDW_ReInsuranceDesig2				
							,Convert(Varchar(5),ATP.DR_PUBLICFLAG) UDF_1_Financial_Type
							,Convert(Varchar(10),RDC.CLM_SECT_OID) UDF_22_ClaimSection
							--,Convert(Varchar(10),Convert(Varchar(10),RDC.CLM_TXN_HDR) + Convert(Varchar(10),RDC.CLM_TXN_AMT)) UDF_21_TransactionID
							,MPD.BRANCH_CD EDW_Profit_Center_Code
							,Convert(Varchar(255),Case
								When Replace(Replace(Replace(MCE.LVL1_CAT_CD + ',' + MCE.LVL2_CAT_CD + ',' + MCE.LVL3_CAT_CD,'-9999',''),',,',''),',','') = '' Then '-9999'
								Else Replace(Replace(Replace(MCE.LVL1_CAT_CD + ',' + MCE.LVL2_CAT_CD + ',' + MCE.LVL3_CAT_CD,'-9999',''),',,',''),',','')
							End)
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
							Convert(Varchar(100),UPPER(ATP.DR_SUBPROGRAM)) as EDW_Other_Indicator,
							Convert(Numeric(8,0),Convert(Varchar(8),Case 
							When Year(MPD.Exp__1) > 2099 Then Convert(Numeric(8,0),'2099' + SUBSTRING(Convert(Varchar(15),MPD.Exp__1,112),5,4))
							Else Convert(Numeric(8,0),Convert(Varchar(15),MPD.Exp__1,112))
																End) ) Inward_Risk_ExpDate													
						INTO #IVOS_Loss_Trans
						From  EDW_PREPROD.dbo.MAP_POLICY_DIRECT MPD
							Left Outer Join EDW_PREPROD.WHSUSR.RS_DIRECT_CLAIM RDC -- Join to get monetary transactions
								   on RDC.DIRECT_MSTR_PLCY_OID = MPD.BE_ID 
							Inner Join  EDW_PREPROD.dbo.MAP_CLM_EDW MCE -- Get Claim Information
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
							--		on VECM.CLAIMNO = MCE.CLM_MSTR_REF collate SQL_Latin1_General_CP1_CI_AS		
							Left Outer Join EDW_PREPROD.dbo.ATT_PLCY_EDW ATP  -- Get allocation information and Type of Orig 
									on MPD.MSTR_PLCY_CD = ATP.MSTR_PLCY_CD Collate SQL_Latin1_General_CP1_CI_AS	 											   						   
							Left Outer Join EDW_PREPROD.dbo.ATT_PLCY_SECT_DET_EDW PSD -- Get Occurance Limit
									on PSD.BE_ID = MPD.PLCY_SECT_DET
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
								And RDC.CLM_TXN_HDR Not Like '%PROCEDE%' -- Removes CLAIM CEDED Transactions from Procede which are not required into Procede
								AND (MTT.K2PERIOD_oF_TIME>=@dtEDWStartDate And MTT.K2PERIOD_oF_TIME<= @dtEDWEndDate) -- Date when a new Dollar Transaction has come into iVos for a Claim
				
				--INLAND MARINE - Portfolio Transfer UPDATE
				UPDATE #IVOS_Loss_Trans
				SET UDF_1_Financial_Type = 'IM PT' 
				WHERE Product_Line = 'IM'
				and Coverage_Line_Code ='IMBLRS'
				and Inward_Risk_EffectiveDate < '20160901' AND Inward_Risk_ExpDate > '20160901'

			
				--Finally return the result set.													
						SELECT  
							Business_Object_ID
							,Inward_Risk_Corp_Code
							,Inward_Risk_ID
							,Inward_Risk_Year 
							,Inward_Risk_EffectiveDate
							,Inward_Risk_EffectiveTime
							,Claim_ID
							,Claim_Corp
							,Product_Line -- Updated from PROD_DEPT_CD to PLCY_PROD_DEPT_CD to match with Prod Line Hry Query
							,Coverage_Line_Code
							,Coverage_Sub_Line_Code
							,Booking_Period_Year
							,Booking_Period_Month
							,Direct_Entry_Date
							,Direct_Entry_Time
							,Actual_Transaction_Code
							,Derived_Transaction_Code
							,Tran_Type
							,PaidAmount
							,ReserveAmount 
							,Amount							   
							,Currency_Code	
							,Transaction_Source
							,Disposition
							,Claim_Feature
							,Claim_Attch_Entry_Date -- Claim Entry or Attach Date
							,MSTR_PLCY_CD
							,PLCY_COV_TYPE_CD
							,MPD_BE_ID --  To Use it with EDW_PREPROD.WHSUSR.RS_DIRECT_UNDERWRITING RDU in Next Step
							,PREM_FLAG
							,Loss_Count
							,RES_AMT
							,PD_AMT			
							,Risk_Location_State
							,Risk_Location_State_Code
							,ASSRD_ST
							,Loss_Location			
							,DR_DefenseIO  		   
							,Derived_DR_DefenseIO
							,CLAIM_STATUS		
							,DataSrc			
							,EDW_UDF_6_Treaty_Alloc
							,UDF_12_ConstructionInd	
							,Inward_Risk_Limit_Amount	
							,Underlying_Limit_Amount
							,EDW_ReInsuranceDesig
							,EDW_ReInsuranceDesig2				
							,UDF_1_Financial_Type
							,UDF_22_ClaimSection
							,EDW_Profit_Center_Code
							,EDW_Catastrophe_Code
							,ASLOB_Code	
							,UDF_15_Master_Indicator		
							,EDW_Affiliate_Branch
							,EDW_Program_Indicator
							,EDW_Other_Indicator													
				From #IVOS_Loss_Trans	
			
			
			End						  
			Else If ( @strSource = 'Genius' OR @strSource = 'FIRSTGEN')
			Begin

				--Drop the Temporary Table if it already exists.
				IF  EXISTS 
					(Select Name from tempdb.dbo.sysobjects where ID = Object_ID('tempdb..#GENIUS_Loss_Trans') AND Type = 'U') 
				BEGIN
					DROP TABLE #GENIUS_Loss_Trans
				END
						Select   
							Convert(Varchar(50),Case
									When RDC.CLM_PD_ORIG <> 0 and RDC.CLM_RES_ORIG  = 0 Then 
											Convert(Varchar(50),RDC.TRANSACTION_REFERENCE+'P')
									When RDC.CLM_RES_ORIG  <> 0 and RDC.CLM_PD_ORIG = 0 Then
										Convert(Varchar(50),RDC.TRANSACTION_REFERENCE+'R')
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
						INTO #GENIUS_Loss_Trans
						--Updated the Below Query Block to get the Correct Claim Section.
					From  EDW_PREPROD.dbo.MAP_POLICY_DIRECT MPD
					INNER JOIN ETL.Procede.InwardBridgeSource InwSource 
						ON MPD.POLICY_SOURCE collate SQL_Latin1_General_CP1_CI_AS = InwSource.InwardBridgeSource_EDW AND InwSource.[ActiveFlag] =1 
									Left Outer Join EDW_PREPROD.WHSUSR.RS_DIRECT_CLAIM RDC -- Join to get monetary transactions
										   on RDC.DIRECT_MSTR_PLCY_OID = MPD.BE_ID
									Inner Join  EDW_PREPROD.dbo.MAP_CLM_EDW MCE -- Get Claim Information
										   on RDC.CLM_SECT_OID = MCE.BE_ID
									Left Outer Join  EDW_PREPROD.dbo.MAP_TIME MT
										   on MT.BE_ID=RDC.REPORTING_DAY__OID -- Get Reporting Date
									Left Outer Join  EDW_PREPROD.dbo.ATT_CLAIM_MVMT_TYPE_2 ACT2 -- Get Movement Type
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
								--And MCE.CLAIM_SOURCE = 'GENIUS'
								And isNull(fgu.FGU_AMT_CD,'0') <> '1' -- exclude transactions marked as FGU Amounts
								And (isNull(RDC.CLM_PD_ORIG,0) <> 0 OR isNull(RDC.CLM_RES_ORIG,0) <> 0)
								
								--UnCommented on 01/25/2013 to switch from reporting date to Transaction date
								AND (MTT.K2PERIOD_oF_TIME>=@dtEDWStartDate And MTT.K2PERIOD_oF_TIME<= @dtEDWEndDate) -- Date when a new Dollar Transaction has come into iVos for a Claim
								--Commented on 01/25/2013 to switch from reporting date to Transaction date
								--AND (MT.K2PERIOD_oF_TIME>=@dtEDWStartDate And MT.K2PERIOD_oF_TIME<= @dtEDWEndDate) -- Date when a new Dollar Transaction has come into iVos for a Claim
											
			--Check if the Inward Risk has ANY Premium Transactions and Enable the PREM_FLAG: Implemented On 11-May-2010
			/*	Update #GENIUS_Loss_Trans
						Set PREM_FLAG = 
							Case
								When SQ.PLCY_NBR IS NOT NULL Then 1
								Else 0
							End		
					From #GENIUS_Loss_Trans GC
					Left Outer Join (Select MPD.PLCY_NBR From EDW_PREPROD.DBO.MAP_POLICY_DIRECT MPD
								Left Outer Join EDW_PREPROD.WHSUSR.RS_DIRECT_UNDERWRITING RDU
									on RDU.DIRECT_MSTR_PLCY_OID = MPD.BE_ID Where isNull(RDU.PREMIUM,0) != 0 And RDU.DIRECT_MSTR_PLCY_OID NOT LIKE 'D%'
								) SQ
								ON	SQ.PLCY_NBR = GC.Inward_Risk_ID

				--Check if the Claim has any Loss Transaction and Update the Loss Count,SUM RES AMT and SUM PD AMT: Implemented On 11-May-2010
				Update #GENIUS_Loss_Trans
						Set Loss_Count = isNull(SQ.LOSS_COUNT,0),RES_AMT = isNull(SQ.RESAMT,0),PD_AMT = isNull(SQ.PDAMT,0)
					From #GENIUS_Loss_Trans GC
					Left Outer Join
						(Select CLM_SECT_OID,COUNT(*) LOSS_COUNT,SUM(isNull(RDC.CLM_PD_ORIG,0)) PDAMT,SUM(isNull(RDC.CLM_RES_ORIG,0)) RESAMT
							From EDW_PREPROD.WHSUSR.RS_DIRECT_CLAIM RDC Where (isNull(RDC.CLM_PD_ORIG,0) <> 0 OR isNull(RDC.CLM_RES_ORIG,0) <> 0) 
							Group by CLM_SECT_OID) SQ
						on SQ.CLM_SECT_OID =  GC.Business_Object_ID
				Where PREM_FLAG = 0	
			*/
			
				--Finally return the result set.													
				Select * From #GENIUS_Loss_Trans								
			End
Else If @strSource = 'OPENBOX'
			Begin

				--Drop the Temporary Table if it already exists.
				IF  EXISTS 
					(Select Name from tempdb.dbo.sysobjects where ID = Object_ID('tempdb..#OPENBOX_Loss_Trans') AND Type = 'U') 
				BEGIN
					DROP TABLE #OPENBOX_Loss_Trans
				END
						
				;With RD2_CTE as 
				(
					Select
						distinct MPD.PLCY_NBR DirectPolicyNumber
						,CASE MPD.PLCY_NBR 
						WHEN 'P02125D13A' THEN 'P20139006603' 
						WHEN 'P00316Q13A' THEN 'P20139006603' 
						WHEN 'P01066D13A' THEN 'P20139006603' 
						WHEN 'P02078E13A' THEN 'P20139006603' 
						WHEN 'P02103S13A' THEN 'P20139006603' 
						WHEN 'P01862Q13A' THEN 'P20139006601' 
						ELSE  MPRI.PLCY_NBR END CededPolicyNumber
						,CASE MPD.PLCY_NBR 
						WHEN 'P02125D13A' THEN 'SECAX' 
						WHEN 'P00316Q13A' THEN 'SECAX' 
						WHEN 'P01066D13A' THEN 'SECAX' 
						WHEN 'P02078E13A' THEN 'SECAX' 
						WHEN 'P02103S13A' THEN 'SECAX' 
						WHEN 'P01862Q13A' THEN 'EURPR' 
						ELSE  MAP.RD2_Code END RD2_Code
						From EDW_PREPROD.dbo.MAP_POLICY_DIRECT MPD
							Inner Join EDW_PREPROD.WHSUSR.RS_DIRECT_UNDERWRITING RDU
								on RDU.DIRECT_MSTR_PLCY_OID = MPD.BE_ID
							Inner Join EDW_PREPROD.dbo.MAP_POLICY_RI MPRI
								on MPRI.BE_ID = RDU.CEDED_MSTR_PLCY_OID
							Inner Join ETL.Procede.OpenBox_CededPolicy_RD_Map MAP
								on MAP.Ceded_Policy_Number = MPRI.PLCY_NBR Collate Latin1_General_CI_AI
					Where
						isNull(RDU.CededPREMIUMUSD,0) != 0
						AND RDU.DIRECT_MSTR_PLCY_OID Like 'L%'
				)
										
						Select   
							Convert(Varchar(50),Case
									When RDC.CLM_PD_ORIG <> 0 and RDC.CLM_RES_ORIG  = 0 Then 
											Convert(Varchar(50),RDC.TRANSACTION_REFERENCE + '_' + RDC.CLM_TXN_HDR)
									When RDC.CLM_RES_ORIG  <> 0 and RDC.CLM_PD_ORIG = 0 Then
										Convert(Varchar(50),RDC.TRANSACTION_REFERENCE + '_' + RDC.CLM_TXN_HDR)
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
							,Convert(Varchar(10),UPPER('OBOX')) Transaction_Source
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
								--When CLM_STAT.BE_NAME = 'Finalised' Then 'OPEN'
								--When CLM_STAT.BE_NAME = 'Payment of Claims' Then 'OPEN'
								--When CLM_STAT.BE_NAME = 'Litigation Against Insurer' Then 'OPEN'
								--When CLM_STAT.BE_NAME = 'Settlement' Then 'CLOSE'
								WHEN CLM_STAT.BE_NAME = 'Finalised'  Then 'CLOSE'
								ELSE 'OPEN' 
							End CLAIM_STATUS							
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
							--,Convert(Varchar(100),RTRIM(CASE WHEN isNULL(RDCTE.RD2_Code,RDC.REINSDESIGNATIONCODE2) = '11 GPE' Then Replace(isNULL(RDCTE.RD2_Code,RDC.REINSDESIGNATIONCODE2),' ','') ELSE isNULL(RDCTE.RD2_Code,RDC.REINSDESIGNATIONCODE2) END)) EDW_ReInsuranceDesig2		
							,Convert(Varchar(100),
								CASE 
									WHEN RDCTE.DirectPolicyNumber IN ('P02125D13A','P00316Q13A','P01066D13A','P02078E13A','P02103S13A','P01862Q13A') THEN RDCTE.RD2_Code
								ELSE
									Convert(Varchar(100),isNULL(RDC.REINSDESIGNATIONCODE2,RDCTE.RD2_Code)) Collate Database_Default
								END
							) EDW_ReInsuranceDesig2								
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
						INTO #OPENBOX_Loss_Trans
						--Updated the Below Query Block to get the Correct Claim Section.
					From  EDW_PREPROD.dbo.MAP_POLICY_DIRECT MPD
									Left Outer Join EDW_PREPROD.WHSUSR.RS_DIRECT_CLAIM RDC -- Join to get monetary transactions
										   on RDC.DIRECT_MSTR_PLCY_OID = MPD.BE_ID
									Inner Join  EDW_PREPROD.dbo.MAP_CLM_EDW MCE -- Get Claim Information
										   on RDC.CLM_SECT_OID = MCE.BE_ID
									Left Outer Join  EDW_PREPROD.dbo.MAP_TIME MT
										   on MT.BE_ID=RDC.REPORTING_DAY__OID -- Get Reporting Date
									Left Outer Join  EDW_PREPROD.dbo.ATT_CLAIM_MVMT_TYPE_2 ACT2 -- Get Movement Type
										   on ACT2.BE_ID = RDC.CLAIM_MVMT_TYPE_2_OID
									Left Outer Join  EDW_PREPROD.dbo.MAP_ORIGINAL_CURRENCY ORGCUR -- Get Original Currency
										  on ORGCUR.BE_ID = RDC.ORIG_ORIG_CURR_OID
									Left Outer Join  EDW_PREPROD.dbo.MAP_TIME MTT -- Get Transaction Date
										  on MTT.BE_ID=RDC.ENTRY_DATE_DAY__OID
									Left Outer Join EDW_PREPROD.DBO.ATT_PLCY_EDW ATP -- Get allocation information and Type of Orig
										  ON ATP.MSTR_PLCY_CD = MPD.MSTR_PLCY_CD	 
									Left Outer Join EDW_PREPROD.dbo.ATT_PLCY_SECT_DET_EDW PSD -- Get Occurance Limit
										 on PSD.BE_ID = MPD.PLCY_SECT_DET
									Left Outer Join EDW_PREPROD.DBO.ATT_CLM_STAT CLM_STAT
										on CLM_STAT.CLM_STATUS_CD = MCE.CLM_STATUS_CD	
									--AWW Table
									Left Outer Join EDW_PREPROD.dbo.ATT_PLCY_AFFILIATE_EDW APAE
										on APAE.PLCY_NBR = ATP.PLCY_NBR Collate Latin1_General_CI_AI	
						--RD2 Mapping Table
							Left Outer Join RD2_CTE RDCTE
								on RDCTE.DirectPolicyNumber = MPD.PLCY_NBR																			 
						Where 
								ACT2.END_DATE = '12/31/9999' 
								And ACT2.CLM_MVMT_TYP2_CD <> '-9999'
								And MCE.CLM_MSTR_REF <> '-9999'
								And MCE.CLM_SECT <> '$NOOID'
								And MCE.CLAIM_SOURCE = 'OPENBOX'
								And (isNull(RDC.CLM_PD_ORIG,0) <> 0 OR isNull(RDC.CLM_RES_ORIG,0) <> 0)
								and CLM_STAT.END_DATE = '12/31/9999' 
								
							And Case
								When RDC.CLM_PD_ORIG <> 0 and RDC.CLM_RES_ORIG  = 0  Then 'Paid'
								When RDC.CLM_RES_ORIG  <> 0 and RDC.CLM_PD_ORIG = 0 Then 'Reserve'
							END is NOT NULL
							--UnCommented on 01/25/2013 to switch from reporting date to Transaction date
							AND (MTT.K2PERIOD_oF_TIME>=@dtEDWStartDate And MTT.K2PERIOD_oF_TIME<= @dtEDWEndDate) -- Date when a new Dollar Transaction has come into iVos for a Claim
							--Commented on 01/25/2013 to switch from reporting date to Transaction date
							--AND (MT.K2PERIOD_oF_TIME>=@dtEDWStartDate And MT.K2PERIOD_oF_TIME<= @dtEDWEndDate)
UNION ALL
Select   
							Convert(Varchar(50),Convert(Varchar(50),RDC.TRANSACTION_REFERENCE + '_' + RDC.CLM_TXN_HDR + 'P')) as Business_Object_ID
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
							,'Paid' as Tran_Type 
							,CASE
								When ACT2.CLM_MVMT_TYP2_CD ='SUB'  OR ACT2.CLM_MVMT_TYP2_CD ='SAL' Then RDC.CLM_PD_ORIG * -1
								Else RDC.CLM_PD_ORIG  
							END PaidAmount
							,0 ReserveAmount									
							,Case 
								   	When ACT2.CLM_MVMT_TYP2_CD ='SUB' OR ACT2.CLM_MVMT_TYP2_CD ='SAL' Then RDC.CLM_PD_ORIG * -1
									ELSE RDC.CLM_PD_ORIG
							 END as Amount
							,ORGCUR.ORIG_CURR_CD AS Currency_Code	
							,Convert(Varchar(10),UPPER('OBOX')) Transaction_Source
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
								--When CLM_STAT.BE_NAME = 'Finalised' Then 'OPEN'
								--When CLM_STAT.BE_NAME = 'Payment of Claims' Then 'OPEN'
								--When CLM_STAT.BE_NAME = 'Litigation Against Insurer' Then 'OPEN'
								--When CLM_STAT.BE_NAME = 'Settlement' Then 'CLOSE'
								WHEN CLM_STAT.BE_NAME = 'Finalised'  Then 'CLOSE'
								ELSE 'OPEN'
							 End CLAIM_STATUS							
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
							--,Convert(Varchar(100),RTRIM(CASE WHEN isNULL(RDCTE.RD2_Code,RDC.REINSDESIGNATIONCODE2) = '11 GPE' Then Replace(isNULL(RDCTE.RD2_Code,RDC.REINSDESIGNATIONCODE2),' ','') ELSE isNULL(RDCTE.RD2_Code,RDC.REINSDESIGNATIONCODE2) END)) EDW_ReInsuranceDesig2		
							,Convert(Varchar(100),
								CASE 
									WHEN RDCTE.DirectPolicyNumber IN ('P02125D13A','P00316Q13A','P01066D13A','P02078E13A','P02103S13A','P01862Q13A') THEN RDCTE.RD2_Code
								ELSE
									Convert(Varchar(100),isNULL(RDC.REINSDESIGNATIONCODE2,RDCTE.RD2_Code)) Collate Database_Default
								END
							) EDW_ReInsuranceDesig2							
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
						--INTO #OPENBOX_Loss_Trans
						--Updated the Below Query Block to get the Correct Claim Section.
					From  EDW_PREPROD.dbo.MAP_POLICY_DIRECT MPD
									Left Outer Join EDW_PREPROD.WHSUSR.RS_DIRECT_CLAIM RDC -- Join to get monetary transactions
										   on RDC.DIRECT_MSTR_PLCY_OID = MPD.BE_ID
									Inner Join  EDW_PREPROD.dbo.MAP_CLM_EDW MCE -- Get Claim Information
										   on RDC.CLM_SECT_OID = MCE.BE_ID
									Left Outer Join  EDW_PREPROD.dbo.MAP_TIME MT
										   on MT.BE_ID=RDC.REPORTING_DAY__OID -- Get Reporting Date
									Left Outer Join  EDW_PREPROD.dbo.ATT_CLAIM_MVMT_TYPE_2 ACT2 -- Get Movement Type
										   on ACT2.BE_ID = RDC.CLAIM_MVMT_TYPE_2_OID
									Left Outer Join  EDW_PREPROD.dbo.MAP_ORIGINAL_CURRENCY ORGCUR -- Get Original Currency
										  on ORGCUR.BE_ID = RDC.ORIG_ORIG_CURR_OID
									Left Outer Join  EDW_PREPROD.dbo.MAP_TIME MTT -- Get Transaction Date
										  on MTT.BE_ID=RDC.ENTRY_DATE_DAY__OID
									Left Outer Join EDW_PREPROD.DBO.ATT_PLCY_EDW ATP -- Get allocation information and Type of Orig
										  ON ATP.MSTR_PLCY_CD = MPD.MSTR_PLCY_CD	 
									Left Outer Join EDW_PREPROD.dbo.ATT_PLCY_SECT_DET_EDW PSD -- Get Occurance Limit
										 on PSD.BE_ID = MPD.PLCY_SECT_DET
									Left Outer Join EDW_PREPROD.DBO.ATT_CLM_STAT CLM_STAT
										on CLM_STAT.CLM_STATUS_CD = MCE.CLM_STATUS_CD
									--AWW Table
									Left Outer Join EDW_PREPROD.dbo.ATT_PLCY_AFFILIATE_EDW APAE
										on APAE.PLCY_NBR = ATP.PLCY_NBR Collate Latin1_General_CI_AI	
						--RD2 Mapping Table
							Left Outer Join RD2_CTE RDCTE
								on RDCTE.DirectPolicyNumber = MPD.PLCY_NBR																				 
						Where 
								ACT2.END_DATE = '12/31/9999' 
								And ACT2.CLM_MVMT_TYP2_CD <> '-9999'
								And MCE.CLM_MSTR_REF <> '-9999'
								And MCE.CLM_SECT <> '$NOOID'
								And MCE.CLAIM_SOURCE = 'OPENBOX'
								And (isNull(RDC.CLM_PD_ORIG,0) <> 0 OR isNull(RDC.CLM_RES_ORIG,0) <> 0)
								and CLM_STAT.END_DATE = '12/31/9999' 
							And Case
								When RDC.CLM_PD_ORIG <> 0 and RDC.CLM_RES_ORIG  = 0  Then 'Paid'
								When RDC.CLM_RES_ORIG  <> 0 and RDC.CLM_PD_ORIG = 0 Then 'Reserve'
							END is NULL
							--UnCommented on 01/25/2013 to switch from reporting date to Transaction date
							AND (MTT.K2PERIOD_oF_TIME>=@dtEDWStartDate And MTT.K2PERIOD_oF_TIME<= @dtEDWEndDate) -- Date when a new Dollar Transaction has come into iVos for a Claim
UNION ALL
Select   
							Convert(Varchar(50),Convert(Varchar(50),RDC.TRANSACTION_REFERENCE + '_' + RDC.CLM_TXN_HDR + 'R')) as Business_Object_ID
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
							,'Reserve' as Tran_Type 
							,0 PaidAmount
							,CASE
								When ACT2.CLM_MVMT_TYP2_CD ='SUB'  OR ACT2.CLM_MVMT_TYP2_CD ='SAL' Then RDC.CLM_RES_ORIG * -1
								Else RDC.CLM_RES_ORIG  
							END ReserveAmount									
							,CASE
											When ACT2.CLM_MVMT_TYP2_CD ='SUB' OR ACT2.CLM_MVMT_TYP2_CD ='SAL' Then RDC.CLM_RES_ORIG * -1
											ELSE RDC.CLM_RES_ORIG
										END	
							 as Amount
							,ORGCUR.ORIG_CURR_CD AS Currency_Code	
							,Convert(Varchar(10),UPPER('OBOX')) Transaction_Source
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
								--When CLM_STAT.BE_NAME = 'Finalised' Then 'OPEN'
								--When CLM_STAT.BE_NAME = 'Payment of Claims' Then 'OPEN'
								--When CLM_STAT.BE_NAME = 'Litigation Against Insurer' Then 'OPEN'
								--When CLM_STAT.BE_NAME = 'Settlement' Then 'CLOSE'
								WHEN CLM_STAT.BE_NAME = 'Finalised'  Then 'CLOSE'
								ELSE 'OPEN'
							 End CLAIM_STATUS							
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
							--,Convert(Varchar(100),RTRIM(CASE WHEN isNULL(RDCTE.RD2_Code,RDC.REINSDESIGNATIONCODE2) = '11 GPE' Then Replace(isNULL(RDCTE.RD2_Code,RDC.REINSDESIGNATIONCODE2),' ','') ELSE isNULL(RDCTE.RD2_Code,RDC.REINSDESIGNATIONCODE2) END)) EDW_ReInsuranceDesig2		
							,Convert(Varchar(100),
								CASE 
									WHEN RDCTE.DirectPolicyNumber IN ('P02125D13A','P00316Q13A','P01066D13A','P02078E13A','P02103S13A','P01862Q13A') THEN RDCTE.RD2_Code
								ELSE
									Convert(Varchar(100),isNULL(RDC.REINSDESIGNATIONCODE2,RDCTE.RD2_Code)) Collate Database_Default
								END
							) EDW_ReInsuranceDesig2							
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
						--INTO #OPENBOX_Loss_Trans
						--Updated the Below Query Block to get the Correct Claim Section.
					From  EDW_PREPROD.dbo.MAP_POLICY_DIRECT MPD
									Left Outer Join EDW_PREPROD.WHSUSR.RS_DIRECT_CLAIM RDC -- Join to get monetary transactions
										   on RDC.DIRECT_MSTR_PLCY_OID = MPD.BE_ID
									Inner Join  EDW_PREPROD.dbo.MAP_CLM_EDW MCE -- Get Claim Information
										   on RDC.CLM_SECT_OID = MCE.BE_ID
									Left Outer Join  EDW_PREPROD.dbo.MAP_TIME MT
										   on MT.BE_ID=RDC.REPORTING_DAY__OID -- Get Reporting Date
									Left Outer Join  EDW_PREPROD.dbo.ATT_CLAIM_MVMT_TYPE_2 ACT2 -- Get Movement Type
										   on ACT2.BE_ID = RDC.CLAIM_MVMT_TYPE_2_OID
									Left Outer Join  EDW_PREPROD.dbo.MAP_ORIGINAL_CURRENCY ORGCUR -- Get Original Currency
										  on ORGCUR.BE_ID = RDC.ORIG_ORIG_CURR_OID
									Left Outer Join  EDW_PREPROD.dbo.MAP_TIME MTT -- Get Transaction Date
										  on MTT.BE_ID=RDC.ENTRY_DATE_DAY__OID
									Left Outer Join EDW_PREPROD.DBO.ATT_PLCY_EDW ATP -- Get allocation information and Type of Orig
										  ON ATP.MSTR_PLCY_CD = MPD.MSTR_PLCY_CD	 
									Left Outer Join EDW_PREPROD.dbo.ATT_PLCY_SECT_DET_EDW PSD -- Get Occurance Limit
										 on PSD.BE_ID = MPD.PLCY_SECT_DET
									Left Outer Join EDW_PREPROD.DBO.ATT_CLM_STAT CLM_STAT
										on CLM_STAT.CLM_STATUS_CD = MCE.CLM_STATUS_CD	
									--AWW Table
									Left Outer Join EDW_PREPROD.dbo.ATT_PLCY_AFFILIATE_EDW APAE
										on APAE.PLCY_NBR = ATP.PLCY_NBR Collate Latin1_General_CI_AI
						--RD2 Mapping Table
							Left Outer Join RD2_CTE RDCTE
								on RDCTE.DirectPolicyNumber = MPD.PLCY_NBR											
																	 
						Where 
								ACT2.END_DATE = '12/31/9999' 
								And ACT2.CLM_MVMT_TYP2_CD <> '-9999'
								And MCE.CLM_MSTR_REF <> '-9999'
								And MCE.CLM_SECT <> '$NOOID'
								And MCE.CLAIM_SOURCE = 'OPENBOX'
								And (isNull(RDC.CLM_PD_ORIG,0) <> 0 OR isNull(RDC.CLM_RES_ORIG,0) <> 0)
								and CLM_STAT.END_DATE = '12/31/9999' 
							And Case
								When RDC.CLM_PD_ORIG <> 0 and RDC.CLM_RES_ORIG  = 0  Then 'Paid'
								When RDC.CLM_RES_ORIG  <> 0 and RDC.CLM_PD_ORIG = 0 Then 'Reserve'
							END is NULL
							--UnCommented on 01/25/2013 to switch from reporting date to Transaction date
							AND (MTT.K2PERIOD_oF_TIME>=@dtEDWStartDate	 And MTT.K2PERIOD_oF_TIME<= @dtEDWEndDate) -- Date when a new Dollar Transaction has come into iVos for a Claim
												
				--Finally return the result set.													
				Select * From #OPENBOX_Loss_Trans								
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
