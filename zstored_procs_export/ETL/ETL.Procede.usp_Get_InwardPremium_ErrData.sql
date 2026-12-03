-- Database: ETL
-- Schema: Procede
-- Procedure: usp_Get_InwardPremium_ErrData


CREATE Procedure Procede.usp_Get_InwardPremium_ErrData
	(
		@strSource Varchar(10),	
		@dtEDWStartDate DateTime,
		@dtEDWEndDate DateTime,
		@dtErrBusinessObjectIDS as Varchar(8000)
	)
AS
/*
*************************************************************************************************
* Database Name: ETL
* Procedure Name: Procede.usp_Get_InwardPremium_ErrData
* Description: Gets the EDW Data for Inward Premiums
* Input Parameters:	@strSource,@dtEDWStartDate,@dtEDWEndDate
* Output Parameters: None. Returns a Data Resultset

Execution:
	Exec Procede.usp_Get_InwardPremium_ErrData 'DRAGON','01-Mar-2010','05-Mar-2010'
	
* Version History:
* -----------------------------------------------------------------------------------------------------------
* Date		Name				Version			Comments
* -----------------------------------------------------------------------------------------------------------
* 01/20/10	Vikram Bade			1.00			Initial Script Development Derived from Procede.usp_Get_InwardPremium_Data
* 09/16/10	Vikram Bade			1.01			As LLYODS data is coming into EDW also, LLOYDS data starts with L. Added the below condition to GENIUS Query												
												And RDU.DIRECT_MSTR_PLCY_OID NOT Like 'L%'
* 11/18/10	Vikram Bade			3.03			CR6: Add Allocation Field to Bridges.													
* 11/19/10	Vikram Bade			3.04			CR10 - As the data is now available in EDW, we can use CONSTRUCTION column from ATT_PLCY_EDW
* 11/22/10	Vikram Bade			3.05			CR9, Added Policy Limit PSD.OCC_LIMIT  Underlying_Primary_Limit
* 02/10/11	Vikram Bade			3.50			As per new Update from Tom P, we need to send in the Dragon Premium at layer 0 irrespective of if there are any allocations in the view or not.
* 03/01/11	Vikram Bade			3.51			In the Query which gets the Allocations which do not have record in EDW, we were picking up the Transaction Type Code from STG_TRAN which does
												not have a mapping in the mapping table. Updated it to make a join to  EDW_PREPROD.dbo.MAP_TRANSACTION_TYPE_EDW MTT and pick the standard code.
* 05/06/11	Vikram Bade			4.00			The Following Updates were made:
												The Date Filter Logic has been updated to use ACCOUNTING_DAY__OID for Filtering and updated back the join to MT_TD use Entry Date
												New Logic put to map the Treaty/Layer Number as per advice from Tom P/Carolyn	
* 06/16/11	Vikram Bade			4.10			Added Public/Private Flag as UDF_1_Financial_Type to the Bridge		
* 06/23/11	Vikram Bade			4.11			Made the ASSRD ST Upper Case as this maps to Description in Mapping table and is causing rows to be errored out.
* 08/31/11	Vikram Bade			4.12			Put a RTRIM to RDU.TRANS_REF2 as new Process to load RDU is not trimming the column	
* 10/11/11	Vikram Bade			4.5				Update the accounting Period Dates to send in Inward Risk Effective Date and Expiration Date
												Changed the Date Filter back from MT to MT_TD as for Genius, the Accounting Day is always 1st Day of the month.
														This will not work if you want to run Genius Premiums on Weekly Basis.			
												Will Leave the Dragon Filter on Accounting Day as we only run Dragon Premiums Once a Month and it should be Fine
* 11/09/11	Vikram Bade			4.6				For Dragon Stage 3 of the final query to pick the data, we did not have any filter for Accounting Period from the Allocations table.
												Due to this, if any re-allocations happen in the future months, the query is picking the re-allocations and also the original allocations from history.
												Applied the Filter so that we only pick the allocations for a accounting period.			
* 11/15/11	Vikram Bade			4.7				Made the transaction Source in Upper Case as it will now be used in UDF20 for Attachment Criteria
* 11/21/11	Vikram Bade			4.8				Reconcilation of 2010 identified an issue for E&O and D&O. Dragon Stage 3 was not picking up the re-allocations correctly.
												Update the Coverage_Sub_Line_Code by using Replace in DRW STG 3 Query
* 11/29/11	Vikram Bade			4.9				For policies which ONLY have Re-Allocations, the Booking Period was being picked up from TRAN table instead of Accounting Period from Allocations.
												Updated the Query to pick up the Accounting Period from Allocations Table
* 12/05/11	Vikram Bade			5.0				Some of the re-allocations were missing as the Sub ID has a 0 at the start in EDW but not when we generate policy number in EDW.
												Update the code in the allocation pick and STG 3.
* 12/20/11	Vikram Bade			5.1				After major discussions with SunGard, it looks like we need to send the Policy Inception to Expiration date to Procede for Accounting Period Start and End Dates.
												Though these dates are at the transactional level, we cannot send the transaction level dates when we are sending AS AT as it will create multiple entries as at a particular date.
												So, it made sense to send the LATEST Inception and Expiration dates of the Policy from the MAP_POLICY_DIRECT rather than pullig it from the transactional table.
												But when we send the data on movement basis from 01-JAN-2010, we need to send the trasnactional dates from the Transactional table. This will help Endorsements.	
												The columns are STG_TRAN.POLICY_TRX_EFF_DATE and STG_TRAN.Policy_Earnings_End_Date	
* 02/10/12	Vikram Bade			5.2				Renamed Pass Thru Code as UDF_21_TransactionID as we will use this UDF for sending Unique Identifier.	
* 02/21/12	Vikram Bade			6.00			Formatted the Stored Procedure as per Procedure Coding Standards
* 05/01/12	Vikram Bade			6.01			Added RTRIM to the column MAP_POLICY_DIRECT.PLCY_LOB_CD as it was getting a space and throwing out data	
* 05/16/12	Vikram Bade			6.02			Changing MPD.PLCY_PROD_DEPT_CD  to STG_TRAN.AWLOBCODE and MPD.PLCY_LOB_CD  to STG_TRAN.EDWLOBCODE	
* 08/07/12	Vikram Bade			6.03			Started to pick the Reinsurance Designation from Transaction table RS_DIRECT_UNDERWRITING
												Only for Genius, put a case statement ,CASE WHEN MPD.RISK_LOC_ST_CD ='Not classified at this level' THEN '-9999' Else MPD.RISK_LOC_ST_CD END Risk_Location_State_Code
												to take care of 'Not classified at this level'
* 09/12/12	Vikram Bade			6.04			Added EDW Profit  Center MPD.BRANCH_CD to the Outward Bridge			
* 09/14/12	Vikram Bade			6.05			Changed the Date filters for Genius Query to Accounting Period
* 09/20/12	Vikram Bade			6.06			Changed the Join Condition for Dragon to handle multi Currency "And isNull(RDU.PREMIUMUSD,0) = STG_TRAN.PREMAMT"	
* 01/25/13	Vikram Bade			4.14			Switched Genius Filters from Accounting Date to Entry Date			
* 03/26/13	Vikram Bade			4.15			For Genius, changed the Insurer Code from Policy to Transactional Level
												MPD.INSRD_CD Inward_Risk_Corp_ID to Convert(Varchar(30),ATI.TRANSACTION_INSURER_CODE) Inward_Risk_Corp_ID				
* 04/11/13	Vikram Bade			5.00			Added the If Statement for OPENBOX											
* 05/10/13	Vikram Bade			5.01			Changed the Coverage Line from Policy to Transactional Level for Genius/OB
* 06/18/13  Masha Shtaveman     5.02            Modified allocations logic to process Policies with 7 digit Sub_ID	
* 07/27/13  Vikram Bade			5.03            Have a new logic to ensure & is not removed from Coverage for new coverage codes.
* 08/15/13  Vikram Bade			5.04            Updated the Genius Query to pick the Product Department (Product Line) from Transactional Level than Policy Level.
* 08/15/13  Vikram Bade			6.00            AWW Updates
* 09/19/13  Vikram Bade			6.10            Added the Asia Allocations to the Genius logic to pick the allocations ONLY during ME load linked to Dragon Premium load.
* 11/19/13  Vikram Bade			6.20            Added new Query for Genius to send Commission transactions as CM for Aviation Line of Business.
* 01/24/14  Vikram Bade			7.00            OB Logic Implemented and also RD2 logic for OB updated with RD values coming from OB+
* 02/03/14  Vikram Bade			7.01            Updated the OB RD Logic based on Priorities discussed
* 02/11/14  Vikram Bade			7.02            Updated the FX Logic to pick the Direct Entry date as the financials Exchange rate in RDU was not same as Genius.
* 02/19/14  Vikram Bade			7.03            Made the Commission logic Table Driven from new table [Procede].[Commission_ProdDept_List]
* 03/20/14  Vikram Bade			7.04            Updated the Commission logic to have hard Coding for C1 and Certain RD Codes.
* 06/20/14  Vikram Bade			7.05            Add Program Indicator and Middle Market Property
* 08/14/14  Vikram Bade			7.07            Also add Commission data for Arachas Casuality Policies (marked with LOB codes C1K and C1EC)
* 12/22/14  Masha Shtaveman     7.08            AWW - Stand Alone Affiliate
* -----------------------------------------------------------------------------------------------------------
NOTES:
The Below Queries may be used to check if there are any premium transactions in the source database for GENIUS:
Select MAMANU,MAMASE From SRC_GENIUS_DB.dbo.ZUMADF00_Master where MAPORF = 'P002773/001'
Select * From SRC_GENIUS_DB.dbo.ZSE5DF00_StatisticsPosting where E5MANU='508619' and E5MASE = '001'

TEST: 0305-4841/440389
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
					--Create a Temporary Table which will hold the Dragon EDW data
					Select 
						Convert(Varchar(50),RDU.AUDIT_NBR) Business_Object_ID
						,MPD.INSRD_CD Inward_Risk_Corp_ID
						,Convert(Varchar(24),MPD.PLCY_NBR) As Inward_Risk_ID
						,Convert(Numeric(4,0),Year(STG_TRAN.POLICY_EFF_DATE)) Inward_Risk_UW_Year
						,Convert(Numeric(8,0),Convert(Varchar(15),STG_TRAN.POLICY_EFF_DATE,112)) Inward_Risk_EffectiveDate				
						,Convert(Numeric(6,0),0) Inward_Risk_EffectiveTime
						,Convert(Varchar(50),MPD.PLCY_PROD_DEPT_CD) Product_Line_Code -- Updated from PROD_DEPT_CD to PLCY_PROD_DEPT_CD to match with Prod Line Hry Query
						,Convert(Varchar(50),isNull(RTrim(MPD.PLCY_LOB_CD),'NOMAP')) Coverage_Line_Code
						,Convert(Varchar(50),isNull(
								UPPER(CASE RDU.COVERAGE Collate SQL_Latin1_General_CP1_CI_AS
									WHEN 'D&O' THEN  'DO'
									WHEN 'E&O' THEN  'EO'
									WHEN 'K&R' THEN  'KR'
									WHEN '1STPARTY' THEN   'STPARTY'
									WHEN 'M&A' THEN  'MA'
									WHEN  'E&OPOLICEO' THEN 'EOPOLICEO'
									WHEN  'E&OPUBOFF' THEN 'EOPUBOFF'
									WHEN  'E&OPOLICEC' THEN 'EOPOLICEC'
								ELSE  RDU.COVERAGE Collate SQL_Latin1_General_CP1_CI_AS
								END),'NOMAP')
						) Coverage_Sub_Line_Code
						,Convert(Numeric(4,0),Year(MT.K2PERIOD_OF_TIME)) Booking_Period_Year
						,Convert(Numeric(2,0),
						CASE
							When Year(MT.K2PERIOD_OF_TIME) >= 2010 THEN
									Replicate('0',2-len(Month(MT.K2PERIOD_OF_TIME))) + Convert(Varchar(2),Month(MT.K2PERIOD_OF_TIME))
							Else
								CASE
									WHEN Month(MT.K2PERIOD_OF_TIME) IN (1,2,3) Then '03'
									WHEN Month(MT.K2PERIOD_OF_TIME) IN (4,5,6) Then '06'
									WHEN Month(MT.K2PERIOD_OF_TIME) IN (7,8,9) Then '09'
									WHEN Month(MT.K2PERIOD_OF_TIME) IN (10,11,12) Then '12'
								END
						End) Booking_Period_Period_Month
						,Convert(Numeric(2,0),Replicate('0',2-len(Month(MT.K2PERIOD_OF_TIME))) + Convert(Varchar(2),Month(MT.K2PERIOD_OF_TIME))) Orig_Booking_Period_Month
						,MT_TD.K2PERIOD_OF_TIME DirectEntryDate
						,Convert(Numeric(8,0),Convert(Varchar(15),MT_TD.K2PERIOD_OF_TIME,112)) Direct_Entry_Date
						,Convert(Numeric(6,0),Replace(Convert(Varchar(15),MT_TD.K2PERIOD_OF_TIME,108),':','')) Direct_Entry_Time
						,MTT.TXN_TYPE_CD Trasaction_Type_Code
						,RDU.PREMIUM Amount
						,ORGCUR.ORIG_CURR_CD Currency_Code
						,Convert(Varchar(10), 'DRAGON') Transaction_Source
						,Convert(Numeric(8,0),Convert(Varchar(15),MT.PERIOD_OF_TIME,112)) Accounting_Period_Start_Date
						,Convert(Numeric(6,0),Replace(Convert(Varchar(15),MT.PERIOD_OF_TIME,108),':','')) Accounting_Period_Start_Time
						,Convert(Numeric(8,0),Convert(Varchar(15),MT.PERIOD_OF_TIME_1,112)) Accounting_Period_End_Date
						,Convert(Numeric(6,0),Replace(Convert(Varchar(15),MT.PERIOD_OF_TIME_1,108),':','')) Accounting_Period_End_Time
						,MPD.MSTR_PLCY_CD
						,MPD.RISK_LOC_ST_NAME Risk_Location_State
						,MPD.RISK_LOC_ST_CD Risk_Location_State_Code
						,UPPER(MPD.ASSRD_ST) ASSRD_ST
						,Convert(Varchar(5),'0') UDF_2_Layer_No
						,1 UseFlag
						,0 DRW_Stg
						,'Error' DataSrc
						,Convert(Varchar(10),(Convert(Varchar(50),RDU.AUDIT_NBR) + Convert(Varchar(50),RDU.StatsSecSeq))) UDF_21_TransactionID
						,Convert(Varchar(255),NULL) EDW_UDF_6_Treaty_Alloc
						,Convert(Varchar(5),NULL) UDF_12_ConstructionInd
						,PSD.OCC_LIMIT  Inward_Risk_Limit_Amount
						,Convert(Varchar(100),RTRIM(RDU.REINSDESIGNATIONCODE1)) EDW_ReInsuranceDesig
						,Convert(Varchar(100),RTRIM(RDU.REINSDESIGNATIONCODE2)) EDW_ReInsuranceDesig2
						,Convert(Varchar(5),ATP.DR_PUBLICFLAG) UDF_1_Financial_Type
						,Convert(Varchar(30),ATB.TXN_BRCH_CD) EDW_Profit_Center_Code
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
										When ATP.MasterAffiliateFlag = 'M' Then ATB.TXN_BRCH_CD
										When ATP.MasterAffiliateFlag = 'A' Then APAE.Affiliate_Branch_CD
										When ATP.MasterAffiliateFlag = 'S' Then APAE.Affiliate_Branch_CD
									End
							Else
								--Not AWW Policy, continue to send Assumed/Direct Flag
								ATB.TXN_BRCH_CD
							END) as EDW_Affiliate_Branch,
							Convert(Varchar(100),UPPER(ATP.PGM_PROGRAM_MANAGER)) as EDW_Program_Indicator,
							Convert(Varchar(100),UPPER(ATP.DR_SUBPROGRAM)) as EDW_Other_Indicator															
						From EDW_PREPROD.dbo.MAP_POLICY_DIRECT MPD
							Left Outer Join EDW_PREPROD.WHSUSR.RS_DIRECT_UNDERWRITING RDU -- Get Premium Transactions
								on RDU.DIRECT_MSTR_PLCY_OID = MPD.BE_ID
							Left Outer Join EDW_PREPROD.dbo.MAP_TIME MT -- GEt Accounting Dates
								on MT.BE_ID = RDU.ACCOUNTING_DAY__OID
							Left Outer Join EDW_PREPROD.dbo.ATT_PLCY_SECT_DET_EDW PSD -- Get Occurance Limit
								on PSD.BE_ID = MPD.PLCY_SECT_DET 
							lEFT OUTER JOIN EDW_PREPROD.dbo.MAP_ORIGINAL_CURRENCY ORGCUR -- Get Original Currency
								on ORGCUR.BE_ID = RDU.ORIG_ORIG_CURR_OID
							Left Outer Join EDW_PREPROD.dbo.MAP_TRANSACTION_TYPE_EDW MTT -- Get Transaction Type
								on MTT.BE_ID = RDU.TXN_TYPE_OID
							Left Outer Join EDW_PREPROD.dbo.MAP_TIME MT_TD -- GEt Entry Date
								ON RDU.ENTRY_DATE_DAY__OID=MT_TD.BE_ID 
							Left Outer Join [SRC_DRW_DB].[dbo].V_EDW_TRANSACTIONS_FULL_WITH_CDC STG_TRAN -- Get Transaction Level Effective Dates
								on STG_TRAN.DARWIN_TRX_ID = RTRIM(RDU.TRANS_REF2) Collate Latin1_General_CI_AI
							Left Outer Join EDW_PREPROD.DBO.ATT_PLCY_EDW ATP -- Get ReInsurance Designation
								ON ATP.MSTR_PLCY_CD = MPD.MSTR_PLCY_CD	
						Left Outer Join EDW_PREPROD.dbo.ATT_TXN_BRCH ATB
							on ATB.BE_ID	= RDU.TXN_BRCH_OID
						--AWW Table
							Left Outer Join EDW_PREPROD.dbo.ATT_PLCY_AFFILIATE_EDW APAE
								on APAE.PLCY_NBR = ATP.PLCY_NBR Collate Latin1_General_CI_AI																					
					Where
						MT_TD.K2PERIOD_OF_TIME>=@dtEDWStartDate And MT_TD.K2PERIOD_OF_TIME<=@dtEDWEndDate
						And PSD.END_DATE = '12/31/9999'
						And isNull(RDU.PREMIUM,0) != 0
						And ATB.END_DATE = '12/31/9999'						
						And isNull(RDU.PREMIUM,0) = STG_TRAN.PREMAMT
						--And 
						--Convert(Varchar(50),REPLACE(SubString(RDU.TRANSACTION_REFERENCE,1,Len(RDU.TRANSACTION_REFERENCE)-1),'DT' + RTRIM(RDU.TRANS_REF2),'')) =
						--REPLACE(STG_TRAN.COVERAGE,'&','') Collate Latin1_General_CI_AI
						And RDU.COVERAGE = STG_TRAN.COVERAGE Collate SQL_Latin1_General_CP1_CI_AS
						AND STG_TRAN.DARWIN_TRX_ID is NOT NULL
						AND RDU.DIRECT_MSTR_PLCY_OID Like 'D%'
						And 1 = 2
						

			End
			Else If @strSource = 'DRAGON'
			Begin

				--Drop the Temporary Table if it already exists.
				IF  EXISTS 
					(Select Name from tempdb.dbo.sysobjects where ID = Object_ID('tempdb..#DRAGON_EDW_DATA') AND Type = 'U') 
				BEGIN
					DROP TABLE #DRAGON_EDW_DATA
				END
				
				--Drop the Temporary Table if it already exists.
				IF  EXISTS 
					(Select Name from tempdb.dbo.sysobjects where ID = Object_ID('tempdb..#DRAGON_LAYER_ALLOCATION') AND Type = 'U') 
				BEGIN
					DROP TABLE #DRAGON_LAYER_ALLOCATION
				END
				
				--Drop the Temporary Table if it already exists.
				IF  EXISTS 
					(Select Name from tempdb.dbo.sysobjects where ID = Object_ID('tempdb..#Dragon_Not_In_EDW') AND Type = 'U') 
				BEGIN
					DROP TABLE #Dragon_Not_In_EDW
				END
					
				--Create a Temporary Table which will hold the Dragon EDW data
					Select 
						Convert(Varchar(50),RDU.AUDIT_NBR) Business_Object_ID
						,STG_TRAN.CARRIER_ABBREV Inward_Risk_Corp_ID
						,Convert(Varchar(24),MPD.PLCY_NBR) As Inward_Risk_ID
						,Convert(Numeric(4,0),Year(STG_TRAN.POLICY_EFF_DATE)) Inward_Risk_UW_Year
						,Convert(Numeric(8,0),Convert(Varchar(15),STG_TRAN.POLICY_EFF_DATE,112)) Inward_Risk_EffectiveDate				
						,Convert(Numeric(6,0),0) Inward_Risk_EffectiveTime
						,Convert(Varchar(50),RDU.TXN_PROD_DEPT_CD) Product_Line_Code -- Updated from PROD_DEPT_CD to PLCY_PROD_DEPT_CD to match with Prod Line Hry Query
						,Convert(Varchar(50),isNull(RTrim(ATL.TRANSACTION_LINE_OF_BUSIN),'NOMAP')) Coverage_Line_Code
						--THIS APPLIES ONLY TO DRAGON PREMIUM TRANSACTIONS
						--,Convert(Varchar(50),isNull(Case
						--	When RDU.DIRECT_MSTR_PLCY_OID Like 'd%' Then
						--		Convert(Varchar(50),ETL.[dbo].[fn_Remove_Numbers] (SubString(RDU.TRANSACTION_REFERENCE,3,Len(RDU.TRANSACTION_REFERENCE))))
						--	Else NULL
						--End,'NOMAP')) Coverage_Sub_Line_Code
						,Convert(Varchar(50),isNull(
								UPPER(CASE RDU.COVERAGE Collate SQL_Latin1_General_CP1_CI_AS
									WHEN 'D&O' THEN  'DO'
									WHEN 'E&O' THEN  'EO'
									WHEN 'K&R' THEN  'KR'
									WHEN '1STPARTY' THEN   'STPARTY'
									WHEN 'M&A' THEN  'MA'
									WHEN  'E&OPOLICEO' THEN 'EOPOLICEO'
									WHEN  'E&OPUBOFF' THEN 'EOPUBOFF'
									WHEN  'E&OPOLICEC' THEN 'EOPOLICEC'
								ELSE  RDU.COVERAGE Collate SQL_Latin1_General_CP1_CI_AS
								END),'NOMAP')
						) Coverage_Sub_Line_Code	
												
						,Convert(Numeric(4,0),Year(STG_TRAN.POLICY_TRX_BOOKING_DATE)) Booking_Period_Year
						,Convert(Numeric(2,0),
						CASE
							When Year(STG_TRAN.POLICY_TRX_BOOKING_DATE) >= 2010 THEN
									Replicate('0',2-len(Month(STG_TRAN.POLICY_TRX_BOOKING_DATE))) + Convert(Varchar(2),Month(STG_TRAN.POLICY_TRX_BOOKING_DATE))
							Else
								CASE
									WHEN Month(STG_TRAN.POLICY_TRX_BOOKING_DATE) IN (1,2,3) Then '03'
									WHEN Month(STG_TRAN.POLICY_TRX_BOOKING_DATE) IN (4,5,6) Then '06'
									WHEN Month(STG_TRAN.POLICY_TRX_BOOKING_DATE) IN (7,8,9) Then '09'
									WHEN Month(STG_TRAN.POLICY_TRX_BOOKING_DATE) IN (10,11,12) Then '12'
								END
						End) Booking_Period_Period_Month
						,Convert(Numeric(2,0),Replicate('0',2-len(Month(STG_TRAN.POLICY_TRX_BOOKING_DATE))) + Convert(Varchar(2),Month(STG_TRAN.POLICY_TRX_BOOKING_DATE))) Orig_Booking_Period_Month
						,STG_TRAN.POLICY_TRX_PROCESS_DATE DirectEntryDate
						,Convert(Numeric(8,0),Convert(Varchar(15),STG_TRAN.POLICY_TRX_PROCESS_DATE,112)) Direct_Entry_Date
						,Convert(Numeric(6,0),Replace(Convert(Varchar(15),STG_TRAN.POLICY_TRX_PROCESS_DATE,108),':','')) Direct_Entry_Time
						,MTT.TXN_TYPE_CD Trasaction_Type_Code
						,RDU.PREMIUM Amount
						,ORGCUR.ORIG_CURR_CD Currency_Code
						,Convert(Varchar(10), 'DRAGON') Transaction_Source
						,Convert(Numeric(8,0),Convert(Varchar(15),STG_TRAN.POLICY_TRX_EFF_DATE,112)) Accounting_Period_Start_Date
						,Convert(Numeric(6,0),Replace(Convert(Varchar(15),0,108),':','')) Accounting_Period_Start_Time
						,Convert(Numeric(8,0),
						Case -- If the Year is greater than 2099, set the year to 2099 as Procede has a upper limit of 2099
								When Year(STG_TRAN.Policy_Earnings_End_Date) > 2099 Then Convert(Numeric(8,0),'2099' + SUBSTRING(Convert(Varchar(15),STG_TRAN.Policy_Earnings_End_Date,112),5,4))
								Else Convert(Numeric(8,0),Convert(Varchar(15),STG_TRAN.Policy_Earnings_End_Date,112))
						End) Accounting_Period_End_Date
						,Convert(Numeric(6,0),Replace(Convert(Varchar(15),0,108),':','')) Accounting_Period_End_Time
									
						,MPD.MSTR_PLCY_CD
						,MPD.RISK_LOC_ST_NAME Risk_Location_State
						,MPD.RISK_LOC_ST_CD Risk_Location_State_Code
						,UPPER(MPD.ASSRD_ST) ASSRD_ST
						,Convert(Varchar(5),'0') UDF_2_Layer_No
						,1 UseFlag
						,Convert(Varchar(10),RDU.DARWIN_TRX_ID) UDF_21_TransactionID
						,Convert(Varchar(255),ATP.SUBTREATYALLOC) EDW_UDF_6_Treaty_Alloc
						,Convert(Varchar(5),
							Case
								When UPPER(ATP.CONSTRUCTION) = 'YES' Then 'Yes'
								Else 'No'
							End
							) UDF_12_ConstructionInd	
						,PSD.OCC_LIMIT  Inward_Risk_Limit_Amount	
						,Convert(Varchar(100),RTRIM(RDU.REINSDESIGNATIONCODE1)) EDW_ReInsuranceDesig
						,Convert(Varchar(100),RTRIM(RDU.REINSDESIGNATIONCODE2)) EDW_ReInsuranceDesig2
						,Convert(Varchar(5),ATP.DR_PUBLICFLAG) UDF_1_Financial_Type
						,Convert(Varchar(30),ATB.TXN_BRCH_CD) EDW_Profit_Center_Code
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
										When ATP.MasterAffiliateFlag = 'M' Then ATB.TXN_BRCH_CD
										When ATP.MasterAffiliateFlag = 'A' Then APAE.Affiliate_Branch_CD
										When ATP.MasterAffiliateFlag = 'S' Then APAE.Affiliate_Branch_CD
									End
							Else
								--Not AWW Policy, continue to send Assumed/Direct Flag
								ATB.TXN_BRCH_CD
							END) as EDW_Affiliate_Branch,
							Convert(Varchar(100),UPPER(ATP.PGM_PROGRAM_MANAGER)) as EDW_Program_Indicator,
							Convert(Varchar(100),UPPER(ATP.DR_SUBPROGRAM)) as EDW_Other_Indicator																	
						INTO #DRAGON_EDW_DATA
						From EDW_PREPROD.dbo.MAP_POLICY_DIRECT MPD
							Left Outer Join EDW_PREPROD.WHSUSR.RS_DIRECT_UNDERWRITING RDU -- Get Premium Transactions
								on RDU.DIRECT_MSTR_PLCY_OID = MPD.BE_ID
							Left Outer Join EDW_PREPROD.dbo.MAP_TIME MT -- GEt Accounting Dates
								on MT.BE_ID = RDU.ACCOUNTING_DAY__OID
							Left Outer Join EDW_PREPROD.dbo.ATT_PLCY_SECT_DET_EDW PSD -- Get Occurance Limit
								on PSD.BE_ID = MPD.PLCY_SECT_DET 
							lEFT OUTER JOIN EDW_PREPROD.dbo.MAP_ORIGINAL_CURRENCY ORGCUR -- Get Original Currency
								on ORGCUR.BE_ID = RDU.ORIG_ORIG_CURR_OID
							Left Outer Join EDW_PREPROD.dbo.MAP_TRANSACTION_TYPE_EDW MTT -- Get Transaction Type
								on MTT.BE_ID = RDU.TXN_TYPE_OID
							Left Outer Join EDW_PREPROD.dbo.MAP_TIME MT_TD -- GEt Entry Date
								ON RDU.ENTRY_DATE_DAY__OID=MT_TD.BE_ID 
							Left Outer Join [SRC_DRW_DB].[dbo].V_EDW_TRANSACTIONS_FULL_WITH_CDC STG_TRAN -- Get Transaction Level Effective Dates
								on STG_TRAN.DARWIN_TRX_ID = RTRIM(RDU.TRANS_REF2) Collate Latin1_General_CI_AI
						Left Outer Join EDW_PREPROD.DBO.ATT_PLCY_EDW ATP -- Get ReInsurance Designation
							ON ATP.MSTR_PLCY_CD = MPD.MSTR_PLCY_CD
						Left Outer Join EDW_PREPROD.dbo.ATT_TXN_BRCH ATB
							on ATB.BE_ID	= RDU.TXN_BRCH_OID
						--AWW Table
							Left Outer Join EDW_PREPROD.dbo.ATT_PLCY_AFFILIATE_EDW APAE
								on APAE.PLCY_NBR = ATP.PLCY_NBR Collate Latin1_General_CI_AI
						Left Outer Join EDW_PREPROD.dbo.MAP_TRANSACTION_LOB_EDW ATL
								on ATL.BE_ID 	= RDU.TRANSACTION_LOB_OID
																																			
					Where
						MT.K2PERIOD_OF_TIME>=@dtEDWStartDate And MT.K2PERIOD_OF_TIME<=@dtEDWEndDate -- 05-May-2011 : Changed the Date Filter from MT_TD. to MT.
						And PSD.END_DATE = '12/31/9999'
						And isNull(RDU.PREMIUM,0) != 0
						And ATB.END_DATE = '12/31/9999'						
						And isNull(RDU.PREMIUMUSD,0) = STG_TRAN.PREMAMT
						--And 
						--Convert(Varchar(50),REPLACE(SubString(RDU.TRANSACTION_REFERENCE,1,Len(RDU.TRANSACTION_REFERENCE)-1),'DT' + RTRIM(RDU.TRANS_REF2),'')) =
						--REPLACE(STG_TRAN.COVERAGE,'&','') Collate Latin1_General_CI_AI
						And RDU.COVERAGE = STG_TRAN.COVERAGE Collate SQL_Latin1_General_CP1_CI_AS
						AND STG_TRAN.DARWIN_TRX_ID is NOT NULL
						AND RDU.DIRECT_MSTR_PLCY_OID Like 'D%'
						
			    
				--Now, get the Premium Allocations from Dragon View developed by Tom P
				Select 
						ROW_NUMBER() OVER (PARTITION BY 'DT' + DARWIN_TRX_ID + Upper(Replace(COVERAGE_CODE,'&','')) + '1' ORDER BY 'DT' + DARWIN_TRX_ID + Upper(Replace(COVERAGE_CODE,'&','')) + '1' Asc) as RowNumb
						,'DT' + DARWIN_TRX_ID + Upper(Replace(COVERAGE_CODE,'&','')) + '1' AUDIT_NBR
						,DARWIN_TRX_ID
						,POLICY_NUMBER + '/' + CASE LEN(POLICY_SUBID) WHEN 7 THEN POLICY_SUBID ELSE RIGHT('000000' + POLICY_SUBID,6) END Inward_Risk_ID
						--,Upper(Replace(COVERAGE_CODE,'&','')) Coverage
						,Upper(CASE COVERAGE_CODE Collate SQL_Latin1_General_CP1_CI_AS
									WHEN 'D&O' THEN  'DO'
									WHEN 'E&O' THEN  'EO'
									WHEN 'K&R' THEN  'KR'
									WHEN '1STPARTY' THEN   'STPARTY'
									WHEN 'M&A' THEN  'MA'
									WHEN  'E&OPOLICEO' THEN 'EOPOLICEO'
									WHEN  'E&OPUBOFF' THEN 'EOPUBOFF'
									WHEN  'E&OPOLICEC' THEN 'EOPOLICEC'
								ELSE  COVERAGE_CODE Collate SQL_Latin1_General_CP1_CI_AS
						END) Coverage
												
						,TREATY_ID
						,TREATYNAME
						,LAYER_NUMBER
						,LAYER_PREMIUM
						,Convert(Varchar(10),Convert(Varchar(50),DARWIN_TRX_ID)) UDF_21_TransactionID 
						INTO #DRAGON_LAYER_ALLOCATION
					From SRC_DRW_DB.DBO.V_EDW_PREMIUM_ALLOCATIONS_FULL --  Get the allocations from Tom P's allocation table
					--The Process Date has TIME Too, so, instead of using the last day of the month, we are using the first day of next month.
					WHERE ACCOUNTING_PERIOD >=@dtEDWStartDate And ACCOUNTING_PERIOD < DateAdd(DD,1,@dtEDWEndDate)
					
					
				--AS per the email received from Carolyn:
				/*
				Dragon logic                              Send ProCede Layer Code
				Treaty_ID 12 and Layer 3						10
				Treaty_ID 13 and Layer 3                        10
				Treaty_ID 19 and Layer 4                        10
				All other information for these treaties can be ignored.  For instance, treaty_id 19 may have data for layer 1, 2, or 3.  You can ignore that data and just pull the data for the examples above.
				*/
				--Delete All the Records from Allocations as per above
				Delete From #DRAGON_LAYER_ALLOCATION
					Where 
						(TREATY_ID = 12 And LAYER_NUMBER != 3)
						OR
						(TREATY_ID = 13 And LAYER_NUMBER != 3)
						OR
						(TREATY_ID = 19 And LAYER_NUMBER != 4)
				
				--Pick up the Policy Number and Darwin TRX ID of the records 
				--Tom P: This transaction has no direct premium and is just used top reallocate the auto carve out premium. The layer one and two premiums are entered when the submission is bound, and if they need to change what was originally entered and transaction with zero direct premium is created.
				Select DISTINCT DARWIN_TRX_ID,SQDLA.Inward_Risk_ID 
					Into #Dragon_Not_In_EDW
					From 
					#DRAGON_LAYER_ALLOCATION SQDLA
					Left Outer Join #DRAGON_EDW_DATA DED 
						on SQDLA.AUDIT_NBR = DED.Business_Object_ID Collate Latin1_General_CI_AI
						Where DED.BUSINESS_OBJECT_ID is NULL
								
				--Finally, UNION
				--Get all the Data from EDW Which do NOT have Allocations									
				Select 
					Business_Object_ID + '_' +  UDF_2_Layer_No Collate Latin1_General_CI_AI Business_Object_ID
					,Inward_Risk_Corp_ID
					,DED.Inward_Risk_ID
					,Inward_Risk_UW_Year
					,Inward_Risk_EffectiveDate
					,Inward_Risk_EffectiveTime
					,Product_Line_Code
					,Coverage_Line_Code
					,Coverage_Sub_Line_Code
					,Booking_Period_Year
					,Booking_Period_Period_Month
					,Orig_Booking_Period_Month
					,DirectEntryDate
					,Direct_Entry_Date
					,Direct_Entry_Time
					,Trasaction_Type_Code
					,Amount
					,Currency_Code
					,Transaction_Source
					,Accounting_Period_Start_Date
					,Accounting_Period_Start_Time
					,Accounting_Period_End_Date
					,Accounting_Period_End_Time
					,MSTR_PLCY_CD
					,Risk_Location_State
					,Risk_Location_State_Code
					,ASSRD_ST
					,UDF_2_Layer_No
					,UseFlag 
					,2 DRW_Stg
					,'Error' DataSrc
					,UDF_21_TransactionID --- Needs to be Fixed
					,DED.EDW_UDF_6_Treaty_Alloc		
					,DED.UDF_12_ConstructionInd	  
					,DED.Inward_Risk_Limit_Amount	
					,DED.EDW_ReInsuranceDesig
					,DED.EDW_ReInsuranceDesig2		
					,DED.UDF_1_Financial_Type
					,DED.EDW_Profit_Center_Code
					,UDF_15_Master_Indicator,EDW_Affiliate_Branch
					,EDW_Program_Indicator
					,EDW_Other_Indicator					
				--10-Feb-2011 : As per Discussion with Tom/Carolyn, we need to send from EDW irrespective of if we have Allocations or NOT
				--Remove the Where condition as we send Everything from EDW.		
				From #DRAGON_EDW_DATA DED --Where UseFlag = 1 -- 227614
				Where 
				Business_Object_ID + '_' +  UDF_2_Layer_No Collate Latin1_General_CI_AI
					IN (Select Items Collate Latin1_General_CI_AI From Procede.Split(@dtErrBusinessObjectIDS,','))
			--10-Feb-2011 : As per Discussion with Tom/Carolyn, we need to send from EDW irrespective of if we have Allocations or NOT
				--Write a New Select Statement which gets everything from the Allocations Table and send it to Procede
				UNION ALL
				Select
					Business_Object_ID + '_' + 
					Convert(Varchar(5),Case
						When DLA.TREATY_ID = 10 Then 9
						When DLA.TREATY_ID = 12 And DLA.LAYER_NUMBER = 3 Then 10
						When DLA.TREATY_ID = 13 And DLA.LAYER_NUMBER = 3 Then 10
						When DLA.TREATY_ID = 19 And DLA.LAYER_NUMBER = 4 Then 10			
						When DLA.TREATYNAME Like '%Auto Carve Out%' And DLA.LAYER_NUMBER = 1 Then 7
						When DLA.TREATYNAME Like '%Auto Carve Out%' And DLA.LAYER_NUMBER = 2 Then 8
						Else DLA.LAYER_NUMBER 
					End) + '_' + Convert(Varchar(5),RowNumb) Business_Object_ID
					,Inward_Risk_Corp_ID
					,DED.Inward_Risk_ID
					,Inward_Risk_UW_Year
					,Inward_Risk_EffectiveDate
					,Inward_Risk_EffectiveTime
					,Product_Line_Code
					,Coverage_Line_Code
					,Coverage_Sub_Line_Code
					,Booking_Period_Year
					,Booking_Period_Period_Month
					,Orig_Booking_Period_Month
					,DirectEntryDate
					,Direct_Entry_Date
					,Direct_Entry_Time
					,Trasaction_Type_Code
					,DLA.LAYER_PREMIUM Amount
					-- ALL Dragon allocations are USD ONLY. We were using "Currency_Code" which was sending allocations using the Original Currency of Layer 0. 
					--Gross may be CAD, allcations will be in USD. But we were using the column "Currency_Code" from Gross side which was sending the allocation as CAD instead of USD.
					--S0, Hard Coding the allocation as USD - 7/29/2014
					,'USD' Currency_Code 
					,Transaction_Source
					,Accounting_Period_Start_Date
					,Accounting_Period_Start_Time
					,Accounting_Period_End_Date
					,Accounting_Period_End_Time
					,MSTR_PLCY_CD
					,Risk_Location_State
					,Risk_Location_State_Code
					,ASSRD_ST
					,Case
						When DLA.TREATY_ID = 10 Then 9
						When DLA.TREATY_ID = 12 And DLA.LAYER_NUMBER = 3 Then 10
						When DLA.TREATY_ID = 13 And DLA.LAYER_NUMBER = 3 Then 10
						When DLA.TREATY_ID = 19 And DLA.LAYER_NUMBER = 4 Then 10		
						When DLA.TREATYNAME Like '%Auto Carve Out%' And DLA.LAYER_NUMBER = 1 Then 7
						When DLA.TREATYNAME Like '%Auto Carve Out%' And DLA.LAYER_NUMBER = 2 Then 8
						Else DLA.LAYER_NUMBER 
					End UDF_2_Layer_No
					,UseFlag
					,1 DRW_Stg
					,'Direct' DataSrc
					,DLA.UDF_21_TransactionID Collate Latin1_General_CI_AI --- Needs to be Fixed
					,DED.EDW_UDF_6_Treaty_Alloc
					,DED.UDF_12_ConstructionInd
					,DED.Inward_Risk_Limit_Amount
					,DED.EDW_ReInsuranceDesig
					,DED.EDW_ReInsuranceDesig2		
					,DED.UDF_1_Financial_Type
					,DED.EDW_Profit_Center_Code
					,UDF_15_Master_Indicator,EDW_Affiliate_Branch
					,EDW_Program_Indicator
					,EDW_Other_Indicator					
				From #DRAGON_EDW_DATA DED
					Inner Join #DRAGON_LAYER_ALLOCATION DLA 
						ON DLA.AUDIT_NBR = DED.Business_Object_ID Collate Latin1_General_CI_AI		
				Where
					Business_Object_ID + '_' + 
					Convert(Varchar(5),Case
						When DLA.TREATY_ID = 10 Then 9
						When DLA.TREATY_ID = 12 And DLA.LAYER_NUMBER = 3 Then 10
						When DLA.TREATY_ID = 13 And DLA.LAYER_NUMBER = 3 Then 10
						When DLA.TREATY_ID = 19 And DLA.LAYER_NUMBER = 4 Then 10		
						When DLA.TREATYNAME Like '%Auto Carve Out%' And DLA.LAYER_NUMBER = 1 Then 7
						When DLA.TREATYNAME Like '%Auto Carve Out%' And DLA.LAYER_NUMBER = 2 Then 8
						Else DLA.LAYER_NUMBER 
					End) + '_' + Convert(Varchar(5),RowNumb)
						IN (Select Items Collate Latin1_General_CI_AI From Procede.Split(@dtErrBusinessObjectIDS,','))
				UNION ALL
				--Get all the Data from Allocations where there is NO Data in EDW.
				Select DISTINCT
						Convert(Varchar(50),'DT' + PALL.DARWIN_TRX_ID + Upper(Replace(PALL.COVERAGE_CODE,'&','')) + '1') 
						+ '_' +
						Convert(Varchar(2),Case
							When PALL.TREATY_ID = 10 Then 9
							When PALL.TREATY_ID = 12 And PALL.LAYER_NUMBER = 3 Then 10
							When PALL.TREATY_ID = 13 And PALL.LAYER_NUMBER = 3 Then 10
							When PALL.TREATY_ID = 19 And PALL.LAYER_NUMBER = 4 Then 10			
							When PALL.TREATYNAME Like '%Auto Carve Out%' And PALL.LAYER_NUMBER = 1 Then 7
							When PALL.TREATYNAME Like '%Auto Carve Out%' And PALL.LAYER_NUMBER = 2 Then 8
							Else PALL.LAYER_NUMBER 
						End)
						Business_Object_ID
						,STG_TRAN.CARRIER_ABBREV Inward_Risk_Corp_ID
						,Convert(Varchar(24),MPD.PLCY_NBR) As Inward_Risk_ID
						,Convert(Numeric(4,0),Year(STG_TRAN.POLICY_EFF_DATE)) Inward_Risk_UW_Year
						,Convert(Numeric(8,0),Convert(Varchar(15),STG_TRAN.POLICY_EFF_DATE,112)) Inward_Risk_EffectiveDate				
						,Convert(Numeric(6,0),0) Inward_Risk_EffectiveTime
						,Convert(Varchar(50),STG_TRAN.AWLOBCODE) Product_Line_Code -- Updated from PROD_DEPT_CD to PLCY_PROD_DEPT_CD to match with Prod Line Hry Query
						,Convert(Varchar(50),isNull(RTrim(STG_TRAN.EDWLOBCODE),'NOMAP')) Coverage_Line_Code
						--,Upper(Convert(Varchar(50),isNull(ETL.[dbo].[fn_Remove_Numbers](Replace(STG_TRAN.COVERAGE,'&','')),isNUll(ETL.[dbo].[fn_Remove_Numbers](Replace(PALL.COVERAGE_CODE,'&','')),'NOMAP')))) Collate Latin1_General_CI_AI Coverage_Sub_Line_Code
					
						,Upper(Convert(Varchar(50),isNull(
						UPPER(CASE STG_TRAN.COVERAGE Collate SQL_Latin1_General_CP1_CI_AS
										WHEN 'D&O' THEN  'DO'
										WHEN 'E&O' THEN  'EO'
										WHEN 'K&R' THEN  'KR'
										WHEN '1STPARTY' THEN   'STPARTY'
										WHEN 'M&A' THEN  'MA'
										WHEN  'E&OPOLICEO' THEN 'EOPOLICEO'
										WHEN  'E&OPUBOFF' THEN 'EOPUBOFF'
										WHEN  'E&OPOLICEC' THEN 'EOPOLICEC'
									ELSE  STG_TRAN.COVERAGE Collate SQL_Latin1_General_CP1_CI_AS
									END)
						,isNUll(
						UPPER(CASE PALL.COVERAGE_CODE Collate SQL_Latin1_General_CP1_CI_AS
										WHEN 'D&O' THEN  'DO'
										WHEN 'E&O' THEN  'EO'
										WHEN 'K&R' THEN  'KR'
										WHEN '1STPARTY' THEN   'STPARTY'
										WHEN 'M&A' THEN  'MA'
										WHEN  'E&OPOLICEO' THEN 'EOPOLICEO'
										WHEN  'E&OPUBOFF' THEN 'EOPUBOFF'
										WHEN  'E&OPOLICEC' THEN 'EOPOLICEC'
									ELSE  PALL.COVERAGE_CODE Collate SQL_Latin1_General_CP1_CI_AS
									END)
						,'NOMAP')))) Coverage_Sub_Line_Code
											
						,Convert(Numeric(4,0),Year(PALL.ACCOUNTING_PERIOD)) Booking_Period_Year
						,Convert(Numeric(2,0),
						CASE
							When Year(PALL.ACCOUNTING_PERIOD) >= 2010 THEN
									Replicate('0',2-len(Month(PALL.ACCOUNTING_PERIOD))) + Convert(Varchar(2),Month(PALL.ACCOUNTING_PERIOD))
							Else
								CASE
									WHEN Month(PALL.ACCOUNTING_PERIOD) IN (1,2,3) Then '03'
									WHEN Month(PALL.ACCOUNTING_PERIOD) IN (4,5,6) Then '06'
									WHEN Month(PALL.ACCOUNTING_PERIOD) IN (7,8,9) Then '09'
									WHEN Month(PALL.ACCOUNTING_PERIOD) IN (10,11,12) Then '12'
								END
						End) Booking_Period_Period_Month
								
						,Convert(Numeric(2,0),Replicate('0',2-len(Month(STG_TRAN.POLICY_TRX_BOOKING_DATE))) + Convert(Varchar(2),Month(STG_TRAN.POLICY_TRX_BOOKING_DATE))) Orig_Booking_Period_Month
						,PALL.POLICY_TRX_PROCESS_DATE DirectEntryDate
						,Convert(Numeric(8,0),Convert(Varchar(15),PALL.POLICY_TRX_PROCESS_DATE,112)) Direct_Entry_Date
						,Convert(Numeric(6,0),Replace(Convert(Varchar(15),PALL.POLICY_TRX_PROCESS_DATE,108),':','')) Direct_Entry_Time
						--Updated the below to get the Code from Mapping table rather than directly from TRAN Table
						,MTT.TXN_TYPE_CD Trasaction_Type_Code
						,PALL.LAYER_PREMIUM Amount
						,'USD' Currency_Code
						,Convert(Varchar(10),'DRAGON') Transaction_Source
						,Convert(Numeric(8,0),Convert(Varchar(15),STG_TRAN.POLICY_TRX_EFF_DATE,112)) Accounting_Period_Start_Date
						,Convert(Numeric(6,0),0) Accounting_Period_Start_Time
						,Convert(Numeric(8,0),
						Case -- If the Year is greater than 2099, set the year to 2099 as Procede has a upper limit of 2099
								When Year(STG_TRAN.Policy_Earnings_End_Date) > 2099 Then Convert(Numeric(8,0),'2099' + SUBSTRING(Convert(Varchar(15),STG_TRAN.Policy_Earnings_End_Date,112),5,4))
								Else Convert(Numeric(8,0),Convert(Varchar(15),STG_TRAN.Policy_Earnings_End_Date,112))
						End) Accounting_Period_End_Date                        
						,Convert(Numeric(6,0),0) Accounting_Period_End_Time
						,MPD.MSTR_PLCY_CD
						,MPD.RISK_LOC_ST_NAME Risk_Location_State
						,MPD.RISK_LOC_ST_CD Risk_Location_State_Code
						,UPPER(MPD.ASSRD_ST) ASSRD_ST
						,Case
							When PALL.TREATY_ID = 10 Then 9
							When PALL.TREATY_ID = 12 And PALL.LAYER_NUMBER = 3 Then 10
							When PALL.TREATY_ID = 13 And PALL.LAYER_NUMBER = 3 Then 10
							When PALL.TREATY_ID = 19 And PALL.LAYER_NUMBER = 4 Then 10			
							When PALL.TREATYNAME Like '%Auto Carve Out%' And PALL.LAYER_NUMBER = 1 Then 7
							When PALL.TREATYNAME Like '%Auto Carve Out%' And PALL.LAYER_NUMBER = 2 Then 8
							Else PALL.LAYER_NUMBER 
						End UDF_2_Layer_No
						,1 UseFlag
						,3 DRW_Stg
						,'Error' DataSrc
						,Convert(Varchar(10),Convert(Varchar(50),PALL.DARWIN_TRX_ID)) UDF_21_TransactionID
						,Convert(Varchar(255),ATP.SUBTREATYALLOC) EDW_UDF_6_Treaty_Alloc
						,Convert(Varchar(5),
								Case
									When UPPER(ATP.CONSTRUCTION) = 'YES' Then 'Yes'
									Else 'No'
								End
								) UDF_12_ConstructionInd
						,PSD.OCC_LIMIT  Inward_Risk_Limit_Amount		
						,Convert(Varchar(100),ATP.FACULTATIVE_REINSURANCE) EDW_ReInsuranceDesig
						,Convert(Varchar(100),ATP.FACULTATIVE_REINSURANCE2) EDW_ReInsuranceDesig2	
						,Convert(Varchar(5),ATP.DR_PUBLICFLAG) UDF_1_Financial_Type
						,MPD.BRANCH_CD EDW_Profit_Center_Code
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
										When ATP.MasterAffiliateFlag = 'M' Then PALL.TRXBRANCHBUCODE Collate Latin1_General_CI_AI
										When ATP.MasterAffiliateFlag = 'A' Then APAE.Affiliate_Branch_CD Collate Latin1_General_CI_AI
										When ATP.MasterAffiliateFlag = 'S' Then APAE.Affiliate_Branch_CD Collate Latin1_General_CI_AI
									End
							Else
								--Not AWW Policy, continue to send Assumed/Direct Flag
								PALL.TRXBRANCHBUCODE Collate Latin1_General_CI_AI
							END) as EDW_Affiliate_Branch,
							Convert(Varchar(100),UPPER(ATP.PGM_PROGRAM_MANAGER)) as EDW_Program_Indicator,
							Convert(Varchar(100),UPPER(ATP.DR_SUBPROGRAM)) as EDW_Other_Indicator															
				From EDW_PREPROD.dbo.MAP_POLICY_DIRECT MPD
						Left Outer Join SRC_DRW_DB.DBO.V_EDW_PREMIUM_ALLOCATIONS_FULL PALL -- Join to Allocations even if no data in EDW.
							--On PALL.POLICY_NUMBER + '/' + RIGHT('000000' + PALL.POLICY_SUBID,6) = MPD.PLCY_NBR  Collate Latin1_General_CI_AI
							On PALL.POLICY_NUMBER + '/' + CASE LEN(PALL.POLICY_SUBID) WHEN 7 THEN PALL.POLICY_SUBID ELSE RIGHT('000000' + PALL.POLICY_SUBID,6) END = MPD.PLCY_NBR  Collate Latin1_General_CI_AI
							And PALL.POLICY_ACCOUNT_STATE = MPD.RISK_LOC_ST_CD  Collate Latin1_General_CI_AI
						Left Outer Join [SRC_DRW_DB].[dbo].V_EDW_TRANSACTIONS_FULL_WITH_CDC STG_TRAN -- Get Transaction Level Effective Dates
							on STG_TRAN.DARWIN_TRX_ID = PALL.DARWIN_TRX_ID Collate Latin1_General_CI_AI
						--NOT IN EDW
						Inner Join #Dragon_Not_In_EDW DNIE
							on DNIE.Inward_Risk_ID = MPD.PLCY_NBR Collate Latin1_General_CI_AI
								And DNIE.DARWIN_TRX_ID = PALL.DARWIN_TRX_ID Collate Latin1_General_CI_AI	
						Left Outer Join EDW_PREPROD.DBO.ATT_PLCY_EDW ATP -- Get ReInsurance Designation
							ON ATP.MSTR_PLCY_CD = MPD.MSTR_PLCY_CD	
						Left Outer Join EDW_PREPROD.dbo.ATT_PLCY_SECT_DET_EDW PSD -- Get Occurance Limit
							on PSD.BE_ID = MPD.PLCY_SECT_DET 
						Left Outer Join EDW_PREPROD.dbo.MAP_TRANSACTION_TYPE_EDW MTT -- Get Transaction Type
							on MTT.TXN_TYPE_NAME = STG_TRAN.POLICY_TRX_TYPE Collate Latin1_General_CI_AI
						--AWW Table
							Left Outer Join EDW_PREPROD.dbo.ATT_PLCY_AFFILIATE_EDW APAE
								on APAE.PLCY_NBR = ATP.PLCY_NBR Collate Latin1_General_CI_AI																					
				Where
						Convert(Varchar(50),'DT' + PALL.DARWIN_TRX_ID + Upper(Replace(PALL.COVERAGE_CODE,'&','')) + '1') 
						+ '_' +
						Convert(Varchar(2),Case
							When PALL.TREATY_ID = 10 Then 9
							When PALL.TREATYNAME Like '%Auto Carve Out%' And PALL.LAYER_NUMBER = 1 Then 7
							When PALL.TREATYNAME Like '%Auto Carve Out%' And PALL.LAYER_NUMBER = 2 Then 8
							Else PALL.LAYER_NUMBER 
						End)
							IN (Select Items Collate Latin1_General_CI_AI From Procede.Split(@dtErrBusinessObjectIDS,','))
						And PSD.BE_ID != '$NOOID'			
						--And Upper(Replace(COVERAGE_CODE,'&','')) = Convert(Varchar(50),isNull(Replace(STG_TRAN.COVERAGE,'&',''),isNUll(Replace(PALL.COVERAGE_CODE,'&',''),'NOMAP')))
						And Upper(COVERAGE_CODE) = Convert(Varchar(50),isNull(STG_TRAN.COVERAGE,isNUll(PALL.COVERAGE_CODE,'NOMAP')))						
						And PALL.ACCOUNTING_PERIOD >=@dtEDWStartDate And PALL.ACCOUNTING_PERIOD < DateAdd(DD,1,@dtEDWEndDate)

			End							  
			Else If @strSource = 'Genius'
			Begin
			
				Declare @strAccPeriod Varchar(25)
				Set @strAccPeriod = Convert(Varchar(4),YEAR(@dtEDWEndDate)) + '/' + Right('0' + Convert(Varchar(2),MONTH(@dtEDWEndDate)),2)
				
				--Drop the Temporary Table if it already exists.
				IF  EXISTS 
					(Select Name from tempdb.dbo.sysobjects where ID = Object_ID('tempdb..#GENIUS_Premium_Transactions') AND Type = 'U') 
				BEGIN
					DROP TABLE #GENIUS_Premium_Transactions
				END
				
				;With FX_CTE as 
				(
					select 
														ROW_NUMBER() OVER (PARTITION BY ISOCode,ExchangeRate ORDER BY JoinMonth Desc) as RowNumb
														,CONVERT(DateTime,Convert(Varchar(8),Replace(rTrim(GC.JoinMonth),'/','') + '01')) MonthStartDate
														,DATEADD(DD, -1, DATEADD(M, 1, CONVERT(DateTime,Convert(Varchar(8),Replace(rTrim(GC.JoinMonth),'/','') + '01')))) MonthEndDate
														,Convert(Varchar(3),GC.ISOCode) Currency_Code
														,Convert(Varchar(3),'USD') To_Currency_Code
														,ExchangeRate
													From EDW_PREPROD.dbo.LOOKUP_ISO_CURRENCYRATES GC
													Where JoinMonth is NOT NULL
													and GC.JoinMonth <= @strAccPeriod
				)
								
				Select
					Convert(Varchar(50),Right(Convert(Varchar(50),RDU.AUDIT_NBR) + '-' + Convert(Varchar(50),RDU.StatsAmtSeq) +  '-' + Convert(Varchar(50),RDU.StatsPostingSeq) +  '-' + Convert(Varchar(50),RDU.StatsHeaderSeq) +  '-' + Convert(Varchar(50),RDU.StatsSecSeq),40)) Business_Object_ID 
					--,MPD.INSRD_CD Inward_Risk_Corp_ID
					,Convert(Varchar(30),ATI.TRANSACTION_INSURER_CODE) Inward_Risk_Corp_ID
					,Convert(Varchar(24),MPD.PLCY_NBR) As Inward_Risk_ID
					,Convert(Numeric(4,0),Year(MPD.INCEPT__1)) Inward_Risk_UW_Year
					,Convert(Numeric(8,0),Convert(Varchar(15),MPD.INCEPT__1,112)) Inward_Risk_EffectiveDate
					,Convert(Numeric(6,0),Replace(Convert(Varchar(15),MPD.INCEPT__1,108),':','')) Inward_Risk_EffectiveTime
					--,Convert(Varchar(50),MPD.PLCY_PROD_DEPT_CD) Product_Line_Code -- Updated from PROD_DEPT_CD to PLCY_PROD_DEPT_CD to match with Prod Line Hry Query
					,Convert(Varchar(50),RDU.TXN_PROD_DEPT_CD) Product_Line_Code 
					--,Convert(Varchar(50),isNull(RTrim(MPD.PLCY_LOB_CD),'NOMAP')) Coverage_Line_Code
					,Convert(Varchar(50),isNull(RTrim(ATL.TRANSACTION_LINE_OF_BUSIN),'NOMAP')) Coverage_Line_Code
					--THIS APPLIES ONLY TO DRAGON PREMIUM TRANSACTIONS
					,Convert(Varchar(50),'NOMAP') Coverage_Sub_Line_Code
					,Convert(Numeric(4,0),Year(MT.K2PERIOD_OF_TIME)) Booking_Period_Year
					,Convert(Numeric(2,0),
					CASE
						When Year(MT.K2PERIOD_OF_TIME) >= 2010 THEN
								Replicate('0',2-len(Month(MT.K2PERIOD_OF_TIME))) + Convert(Varchar(2),Month(MT.K2PERIOD_OF_TIME))
						Else
							CASE
								WHEN Month(MT.K2PERIOD_OF_TIME) IN (1,2,3) Then '03'
								WHEN Month(MT.K2PERIOD_OF_TIME) IN (4,5,6) Then '06'
								WHEN Month(MT.K2PERIOD_OF_TIME) IN (7,8,9) Then '09'
								WHEN Month(MT.K2PERIOD_OF_TIME) IN (10,11,12) Then '12'
							END
					End) Booking_Period_Period_Month
					,Convert(Numeric(2,0),Replicate('0',2-len(Month(MT.K2PERIOD_OF_TIME))) + Convert(Varchar(2),Month(MT.K2PERIOD_OF_TIME))) Orig_Booking_Period_Month
					,MT_TD.K2PERIOD_OF_TIME DirectEntryDate
					,Convert(Numeric(8,0),Convert(Varchar(15),isNULL(SQ.MonthStartDate,MT_TD.K2PERIOD_OF_TIME),112)) Direct_Entry_Date
					,Convert(Numeric(6,0),Replace(Convert(Varchar(15),isNULL(SQ.MonthStartDate,MT_TD.K2PERIOD_OF_TIME),108),':','')) Direct_Entry_Time
					--,MTT.TXN_TYPE_CD Trasaction_Type_Code
					,CASE
						When MTT.TXN_TYPE_CD in ('CED','BRK','TAX') THEN 'PRM'
						Else MTT.TXN_TYPE_CD
					END Trasaction_Type_Code					
					,RDU.PREMIUM Amount
					,ORGCUR.ORIG_CURR_CD Currency_Code
					,Convert(Varchar(10), 'GENIUS') Transaction_Source
					,Convert(Numeric(8,0),Convert(Varchar(15),MPD.INCEPT__1,112)) Accounting_Period_Start_Date
					,Convert(Numeric(6,0),Replace(Convert(Varchar(15),0,108),':','')) Accounting_Period_Start_Time
					,Convert(Numeric(8,0),Case
						When MPD.PLCY_NBR = 'U003108710/001' Then 20030809 -- Both these Policies have Expiry Date of Year 1930. 
						When MPD.PLCY_NBR = 'U007472951/001' Then 20030815 -- After confirming with Tom, updating them as they should be.
						Else
							Case -- If the Year is greater than 2099, set the year to 2099 as Procede has a upper limit of 2099
								When Year(MPD.Exp__1) > 2099 Then Convert(Numeric(8,0),'2099' + SUBSTRING(Convert(Varchar(15),MPD.Exp__1,112),5,4))
								Else Convert(Numeric(8,0),Convert(Varchar(15),MPD.Exp__1,112))
							End 
					End) Accounting_Period_End_Date
					,Convert(Numeric(6,0),Replace(Convert(Varchar(15),0,108),':','')) Accounting_Period_End_Time
							
					,MPD.MSTR_PLCY_CD
					,MPD.RISK_LOC_ST_NAME Risk_Location_State
					,CASE WHEN MPD.RISK_LOC_ST_CD ='Not classified at this level' THEN '-9999' Else MPD.RISK_LOC_ST_CD END Risk_Location_State_Code
					,UPPER(MPD.ASSRD_ST) ASSRD_ST
					,Convert(Varchar(5),'0') UDF_2_Layer_No
					,1 UseFlag
					,0 DRW_Stg
					,'Error' DataSrc
					,Convert(Varchar(10),(Convert(Varchar(50),RDU.AUDIT_NBR) + Convert(Varchar(50),RDU.StatsSecSeq))) UDF_21_TransactionID
					,Convert(Varchar(255),ATP.SUBTREATYALLOC) EDW_UDF_6_Treaty_Alloc
					,Convert(Varchar(5),
							Case
								When UPPER(ATP.CONSTRUCTION) = 'YES' Then 'Yes'
								Else 'No'
							End
							) UDF_12_ConstructionInd		
					,PSD.OCC_LIMIT  Inward_Risk_Limit_Amount
						,Convert(Varchar(100),RTRIM(RDU.REINSDESIGNATIONCODE1)) EDW_ReInsuranceDesig
						,Convert(Varchar(100),RTRIM(CASE WHEN RDU.REINSDESIGNATIONCODE2 = '11 GPE' Then Replace(RDU.REINSDESIGNATIONCODE2,' ','') ELSE RDU.REINSDESIGNATIONCODE2 END)) EDW_ReInsuranceDesig2
					,Convert(Varchar(5),
					CASE
						When ATP.DR_PUBLICFLAG is NULL or ATP.DR_PUBLICFLAG = 'Uncoded' or ATP.DR_PUBLICFLAG = '' Then 'U'
						Else ATP.DR_PUBLICFLAG
					END
					) UDF_1_Financial_Type
					,Convert(Varchar(30),ATB.TXN_BRCH_CD) EDW_Profit_Center_Code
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
										When ATP.MasterAffiliateFlag = 'M' Then ATB.TXN_BRCH_CD
										When ATP.MasterAffiliateFlag = 'A' Then APAE.Affiliate_Branch_CD
										When ATP.MasterAffiliateFlag = 'S' Then APAE.Affiliate_Branch_CD
									End
							Else
								--Not AWW Policy, continue to send Assumed/Direct Flag
								ATB.TXN_BRCH_CD
							END) as EDW_Affiliate_Branch,
							Convert(Varchar(100),UPPER(ATP.PGM_PROGRAM_MANAGER)) as EDW_Program_Indicator,
							Convert(Varchar(100),UPPER(ATP.DR_SUBPROGRAM)) as EDW_Other_Indicator																					
					--******************Can be Converted to Permanent Table Later***********************
					INTO #GENIUS_Premium_Transactions
					--**********************************************************************************
					From EDW_PREPROD.dbo.MAP_POLICY_DIRECT MPD
						Left Outer Join EDW_PREPROD.WHSUSR.RS_DIRECT_UNDERWRITING RDU -- Get Premium Transactions
							on RDU.DIRECT_MSTR_PLCY_OID = MPD.BE_ID
						Left Outer Join EDW_PREPROD.dbo.MAP_TIME MT -- GEt Accounting Dates
							on MT.BE_ID = RDU.ACCOUNTING_DAY__OID
						Left Outer Join EDW_PREPROD.dbo.ATT_PLCY_SECT_DET_EDW PSD -- Get Occurance Limit
							on PSD.BE_ID = MPD.PLCY_SECT_DET 
						lEFT OUTER JOIN EDW_PREPROD.dbo.MAP_ORIGINAL_CURRENCY ORGCUR -- Get Original Currency
							on ORGCUR.BE_ID = RDU.ORIG_ORIG_CURR_OID
						Left Outer Join EDW_PREPROD.dbo.MAP_TRANSACTION_TYPE_EDW MTT -- Get Transaction Type
							on MTT.BE_ID = RDU.TXN_TYPE_OID
						Left Outer Join EDW_PREPROD.dbo.MAP_TIME MT_TD -- GEt Entry Date
							ON RDU.ENTRY_DATE_DAY__OID=MT_TD.BE_ID
						Left Outer Join EDW_PREPROD.DBO.ATT_PLCY_EDW ATP -- Get ReInsurance Designation
							ON ATP.MSTR_PLCY_CD = MPD.MSTR_PLCY_CD
						Left Outer Join EDW_PREPROD.dbo.ATT_TXN_BRCH ATB
							on ATB.BE_ID	= RDU.TXN_BRCH_OID
						Left Outer Join EDW_PREPROD.dbo.MAP_TRANSACTION_INSURER_EDW ATI
							on ATI.BE_ID = RDU.TRANSACTION_INSURER_OID
						Left Outer Join EDW_PREPROD.dbo.MAP_TRANSACTION_LOB_EDW ATL
								on ATL.BE_ID 	= RDU.TRANSACTION_LOB_OID
						--AWW Table
							Left Outer Join EDW_PREPROD.dbo.ATT_PLCY_AFFILIATE_EDW APAE
								on APAE.PLCY_NBR = ATP.PLCY_NBR Collate Latin1_General_CI_AI
						Left Outer Join
							(
								select * from FX_CTE where RowNumb = 1
							) SQ
						on SQ.Currency_Code = ORGCUR.ORIG_CURR_CD And RDU.FINANCIALS_EXCHANGE_RATE = SQ.ExchangeRate																																									
				Where
					-- 05-May-2011 : Changed the Date Filter from MT_TD. to MT.
					-- 11-Oct-2011 : Changed the Date Filter back from MT to MT_TD as for Genius, the Accounting Day is always 1st Day of the month.
					--This will not work if you want to run Genius Premiums on Weekly Basis.	
					--UnCommented on 01/25/2013 to switch from Accounting date to Transaction date
					MT_TD.K2PERIOD_OF_TIME>=@dtEDWStartDate And MT_TD.K2PERIOD_OF_TIME<=@dtEDWEndDate
					--Commented on 01/25/2013 to switch from reporting date to Transaction date
					--MT.K2PERIOD_OF_TIME>=@dtEDWStartDate And MT.K2PERIOD_OF_TIME<=@dtEDWEndDate
					And PSD.END_DATE = '12/31/9999'
					And isNull(RDU.PREMIUM,0) != 0
					And ATB.END_DATE = '12/31/9999'					
					AND RDU.DIRECT_MSTR_PLCY_OID NOT Like 'D%' And RDU.DIRECT_MSTR_PLCY_OID NOT Like 'L%'
					--And MTT.TXN_TYPE_CD != 'TAX' -- 23-Apr-2010, confirmed by Jim Paulhus to ignore by Procede Feed
					and ATI.END_DATE = '12/31/9999'
					And MTT.TXN_TYPE_CD != 'CED'
					And ATL.END_DATE = '12/31/9999'
					AND Convert(Varchar(50),Right(Convert(Varchar(50),RDU.AUDIT_NBR) + '-' + Convert(Varchar(50),RDU.StatsAmtSeq) +  '-' + Convert(Varchar(50),RDU.StatsPostingSeq) +  '-' + Convert(Varchar(50),RDU.StatsHeaderSeq) +  '-' + Convert(Varchar(50),RDU.StatsSecSeq),40))
						IN (Select Items Collate Latin1_General_CI_AI From Procede.Split(@dtErrBusinessObjectIDS,','))		
				
				
--Drop the Temporary Table if it already exists.
				IF  EXISTS 
					(Select Name from tempdb.dbo.sysobjects where ID = Object_ID('tempdb..#GENIUS_Premium_Transactions_Comm') AND Type = 'U') 
				BEGIN
					DROP TABLE #GENIUS_Premium_Transactions_Comm
				END
				
				;With FX_CTE as 
				(
					select 
														ROW_NUMBER() OVER (PARTITION BY ISOCode,ExchangeRate ORDER BY JoinMonth Desc) as RowNumb
														,CONVERT(DateTime,Convert(Varchar(8),Replace(rTrim(GC.JoinMonth),'/','') + '01')) MonthStartDate
														,DATEADD(DD, -1, DATEADD(M, 1, CONVERT(DateTime,Convert(Varchar(8),Replace(rTrim(GC.JoinMonth),'/','') + '01')))) MonthEndDate
														,Convert(Varchar(3),GC.ISOCode) Currency_Code
														,Convert(Varchar(3),'USD') To_Currency_Code
														,ExchangeRate
													From EDW_PREPROD.dbo.LOOKUP_ISO_CURRENCYRATES GC
													Where JoinMonth is NOT NULL
													and GC.JoinMonth <= @strAccPeriod
				)
								
				Select
					Convert(Varchar(50),Right(Convert(Varchar(50),RDU.AUDIT_NBR) + '-' + Convert(Varchar(50),RDU.StatsAmtSeq) +  '-' + Convert(Varchar(50),RDU.StatsPostingSeq) +  '-' + Convert(Varchar(50),RDU.StatsHeaderSeq) +  '-' + Convert(Varchar(50),RDU.StatsSecSeq),40)+ '_C') Business_Object_ID 
					--,MPD.INSRD_CD Inward_Risk_Corp_ID
					,Convert(Varchar(30),ATI.TRANSACTION_INSURER_CODE) Inward_Risk_Corp_ID
					,Convert(Varchar(24),MPD.PLCY_NBR) As Inward_Risk_ID
					,Convert(Numeric(4,0),Year(MPD.INCEPT__1)) Inward_Risk_UW_Year
					,Convert(Numeric(8,0),Convert(Varchar(15),MPD.INCEPT__1,112)) Inward_Risk_EffectiveDate
					,Convert(Numeric(6,0),Replace(Convert(Varchar(15),MPD.INCEPT__1,108),':','')) Inward_Risk_EffectiveTime
					--,Convert(Varchar(50),MPD.PLCY_PROD_DEPT_CD) Product_Line_Code -- Updated from PROD_DEPT_CD to PLCY_PROD_DEPT_CD to match with Prod Line Hry Query
					,Convert(Varchar(50),RDU.TXN_PROD_DEPT_CD) Product_Line_Code 
					--,Convert(Varchar(50),isNull(RTrim(MPD.PLCY_LOB_CD),'NOMAP')) Coverage_Line_Code
					,Convert(Varchar(50),isNull(RTrim(ATL.TRANSACTION_LINE_OF_BUSIN),'NOMAP')) Coverage_Line_Code
					--THIS APPLIES ONLY TO DRAGON PREMIUM TRANSACTIONS
					,Convert(Varchar(50),'NOMAP') Coverage_Sub_Line_Code
					,Convert(Numeric(4,0),Year(MT.K2PERIOD_OF_TIME)) Booking_Period_Year
					,Convert(Numeric(2,0),
					CASE
						When Year(MT.K2PERIOD_OF_TIME) >= 2010 THEN
								Replicate('0',2-len(Month(MT.K2PERIOD_OF_TIME))) + Convert(Varchar(2),Month(MT.K2PERIOD_OF_TIME))
						Else
							CASE
								WHEN Month(MT.K2PERIOD_OF_TIME) IN (1,2,3) Then '03'
								WHEN Month(MT.K2PERIOD_OF_TIME) IN (4,5,6) Then '06'
								WHEN Month(MT.K2PERIOD_OF_TIME) IN (7,8,9) Then '09'
								WHEN Month(MT.K2PERIOD_OF_TIME) IN (10,11,12) Then '12'
							END
					End) Booking_Period_Period_Month
					,Convert(Numeric(2,0),Replicate('0',2-len(Month(MT.K2PERIOD_OF_TIME))) + Convert(Varchar(2),Month(MT.K2PERIOD_OF_TIME))) Orig_Booking_Period_Month
					,MT_TD.K2PERIOD_OF_TIME DirectEntryDate
					,Convert(Numeric(8,0),Convert(Varchar(15),isNULL(SQ.MonthStartDate,MT_TD.K2PERIOD_OF_TIME),112)) Direct_Entry_Date
					,Convert(Numeric(6,0),Replace(Convert(Varchar(15),isNULL(SQ.MonthStartDate,MT_TD.K2PERIOD_OF_TIME),108),':','')) Direct_Entry_Time
					--,MTT.TXN_TYPE_CD Trasaction_Type_Code
					,CASE
						When MTT.TXN_TYPE_CD in ('CED','BRK','TAX') THEN 'PRM'
						Else MTT.TXN_TYPE_CD
					END Trasaction_Type_Code					
					,RDU.ACQUISITIONCOST Amount
					,ORGCUR.ORIG_CURR_CD Currency_Code
					,Convert(Varchar(10), 'GENIUS') Transaction_Source
					,Convert(Numeric(8,0),Convert(Varchar(15),MPD.INCEPT__1,112)) Accounting_Period_Start_Date
					,Convert(Numeric(6,0),Replace(Convert(Varchar(15),0,108),':','')) Accounting_Period_Start_Time
					,Convert(Numeric(8,0),Case
						When MPD.PLCY_NBR = 'U003108710/001' Then 20030809 -- Both these Policies have Expiry Date of Year 1930. 
						When MPD.PLCY_NBR = 'U007472951/001' Then 20030815 -- After confirming with Tom, updating them as they should be.
						Else
							Case -- If the Year is greater than 2099, set the year to 2099 as Procede has a upper limit of 2099
								When Year(MPD.Exp__1) > 2099 Then Convert(Numeric(8,0),'2099' + SUBSTRING(Convert(Varchar(15),MPD.Exp__1,112),5,4))
								Else Convert(Numeric(8,0),Convert(Varchar(15),MPD.Exp__1,112))
							End 
					End) Accounting_Period_End_Date
					,Convert(Numeric(6,0),Replace(Convert(Varchar(15),0,108),':','')) Accounting_Period_End_Time
							
					,MPD.MSTR_PLCY_CD
					,MPD.RISK_LOC_ST_NAME Risk_Location_State
					,CASE WHEN MPD.RISK_LOC_ST_CD ='Not classified at this level' THEN '-9999' Else MPD.RISK_LOC_ST_CD END Risk_Location_State_Code
					,UPPER(MPD.ASSRD_ST) ASSRD_ST
					,Convert(Varchar(5),'0') UDF_2_Layer_No
					,1 UseFlag
					,0 DRW_Stg
					,'Error' DataSrc
					,Convert(Varchar(10),(Convert(Varchar(50),RDU.AUDIT_NBR) + Convert(Varchar(50),RDU.StatsSecSeq))) UDF_21_TransactionID
					,Convert(Varchar(255),ATP.SUBTREATYALLOC) EDW_UDF_6_Treaty_Alloc
					,Convert(Varchar(5),
							Case
								When UPPER(ATP.CONSTRUCTION) = 'YES' Then 'Yes'
								Else 'No'
							End
							) UDF_12_ConstructionInd		
					,PSD.OCC_LIMIT  Inward_Risk_Limit_Amount
						,Convert(Varchar(100),RTRIM(RDU.REINSDESIGNATIONCODE1)) EDW_ReInsuranceDesig
						,Convert(Varchar(100),RTRIM(CASE WHEN RDU.REINSDESIGNATIONCODE2 = '11 GPE' Then Replace(RDU.REINSDESIGNATIONCODE2,' ','') ELSE RDU.REINSDESIGNATIONCODE2 END)) EDW_ReInsuranceDesig2
					,Convert(Varchar(5),
					CASE
						When ATP.DR_PUBLICFLAG is NULL or ATP.DR_PUBLICFLAG = 'Uncoded' or ATP.DR_PUBLICFLAG = '' Then 'U'
						Else ATP.DR_PUBLICFLAG
					END
					) UDF_1_Financial_Type
					,Convert(Varchar(30),ATB.TXN_BRCH_CD) EDW_Profit_Center_Code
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
										When ATP.MasterAffiliateFlag = 'M' Then ATB.TXN_BRCH_CD
										When ATP.MasterAffiliateFlag = 'A' Then APAE.Affiliate_Branch_CD
										When ATP.MasterAffiliateFlag = 'S' Then APAE.Affiliate_Branch_CD
									End
							Else
								--Not AWW Policy, continue to send Assumed/Direct Flag
								ATB.TXN_BRCH_CD
							END) as EDW_Affiliate_Branch,
							Convert(Varchar(100),UPPER(ATP.PGM_PROGRAM_MANAGER)) as EDW_Program_Indicator,
							Convert(Varchar(100),UPPER(ATP.DR_SUBPROGRAM)) as EDW_Other_Indicator																					
					--******************Can be Converted to Permanent Table Later***********************
					INTO #GENIUS_Premium_Transactions_Comm
					--**********************************************************************************
					From EDW_PREPROD.dbo.MAP_POLICY_DIRECT MPD
						Left Outer Join EDW_PREPROD.WHSUSR.RS_DIRECT_UNDERWRITING RDU -- Get Premium Transactions
							on RDU.DIRECT_MSTR_PLCY_OID = MPD.BE_ID
						Left Outer Join EDW_PREPROD.dbo.MAP_TIME MT -- GEt Accounting Dates
							on MT.BE_ID = RDU.ACCOUNTING_DAY__OID
						Left Outer Join EDW_PREPROD.dbo.ATT_PLCY_SECT_DET_EDW PSD -- Get Occurance Limit
							on PSD.BE_ID = MPD.PLCY_SECT_DET 
						lEFT OUTER JOIN EDW_PREPROD.dbo.MAP_ORIGINAL_CURRENCY ORGCUR -- Get Original Currency
							on ORGCUR.BE_ID = RDU.ORIG_ORIG_CURR_OID
						Left Outer Join EDW_PREPROD.dbo.MAP_TRANSACTION_TYPE_EDW MTT -- Get Transaction Type
							on MTT.BE_ID = RDU.TXN_TYPE_OID
						Left Outer Join EDW_PREPROD.dbo.MAP_TIME MT_TD -- GEt Entry Date
							ON RDU.ENTRY_DATE_DAY__OID=MT_TD.BE_ID
						Left Outer Join EDW_PREPROD.DBO.ATT_PLCY_EDW ATP -- Get ReInsurance Designation
							ON ATP.MSTR_PLCY_CD = MPD.MSTR_PLCY_CD
						Left Outer Join EDW_PREPROD.dbo.ATT_TXN_BRCH ATB
							on ATB.BE_ID	= RDU.TXN_BRCH_OID
						Left Outer Join EDW_PREPROD.dbo.MAP_TRANSACTION_INSURER_EDW ATI
							on ATI.BE_ID = RDU.TRANSACTION_INSURER_OID
						Left Outer Join EDW_PREPROD.dbo.MAP_TRANSACTION_LOB_EDW ATL
								on ATL.BE_ID 	= RDU.TRANSACTION_LOB_OID
						--AWW Table
							Left Outer Join EDW_PREPROD.dbo.ATT_PLCY_AFFILIATE_EDW APAE
								on APAE.PLCY_NBR = ATP.PLCY_NBR Collate Latin1_General_CI_AI
						Left Outer Join
							(
								select * from FX_CTE where RowNumb = 1
							) SQ
						on SQ.Currency_Code = ORGCUR.ORIG_CURR_CD And RDU.FINANCIALS_EXCHANGE_RATE = SQ.ExchangeRate																																									
				Where
					-- 05-May-2011 : Changed the Date Filter from MT_TD. to MT.
					-- 11-Oct-2011 : Changed the Date Filter back from MT to MT_TD as for Genius, the Accounting Day is always 1st Day of the month.
					--This will not work if you want to run Genius Premiums on Weekly Basis.	
					--UnCommented on 01/25/2013 to switch from Accounting date to Transaction date
					MT_TD.K2PERIOD_OF_TIME>=@dtEDWStartDate And MT_TD.K2PERIOD_OF_TIME<=@dtEDWEndDate
					--Commented on 01/25/2013 to switch from reporting date to Transaction date
					--MT.K2PERIOD_OF_TIME>=@dtEDWStartDate And MT.K2PERIOD_OF_TIME<=@dtEDWEndDate
					And PSD.END_DATE = '12/31/9999'
					And isNull(RDU.ACQUISITIONCOST,0) != 0
					And ATB.END_DATE = '12/31/9999'					
					AND RDU.DIRECT_MSTR_PLCY_OID NOT Like 'D%' And RDU.DIRECT_MSTR_PLCY_OID NOT Like 'L%'
					--And MTT.TXN_TYPE_CD != 'TAX' -- 23-Apr-2010, confirmed by Jim Paulhus to ignore by Procede Feed
					and ATI.END_DATE = '12/31/9999'
					And MTT.TXN_TYPE_CD != 'CED'
					And ATL.END_DATE = '12/31/9999'
					AND Convert(Varchar(50),Right(Convert(Varchar(50),RDU.AUDIT_NBR) + '-' + Convert(Varchar(50),RDU.StatsAmtSeq) +  '-' + Convert(Varchar(50),RDU.StatsPostingSeq) +  '-' + Convert(Varchar(50),RDU.StatsHeaderSeq) +  '-' + Convert(Varchar(50),RDU.StatsSecSeq),40) + '_C')
						IN (Select Items Collate Latin1_General_CI_AI From Procede.Split(@dtErrBusinessObjectIDS,','))
					--We send COMM Transactions ONLY for the below Product Lines for Aviation.
					and 
                        (
                                    Convert(Varchar(50),RDU.TXN_PROD_DEPT_CD) Collate SQL_Latin1_General_CP1_CI_AS in
                                    (
                                          Select [ProductDepartmentName] From [Procede].[Commission_ProdDept_List] Where Active = 1
                                    )
                              OR
                                    (RDU.TXN_PROD_DEPT_CD ='C1' AND RDU.REINSDESIGNATIONCODE2 IN ('CARQS' , 'CASXL'))
                                    
                              OR
                                    (SUBSTRING(ASSRD_CD,1,4) = 'ARAC' AND LOB_CD in ('C1K' ,'C1EC'))                                    
                        )
						
				--Now, Process Asia Allocations but only on Monthly Basis and not on Weekly Basis
				--Check if this is the month-end Load. Only way to know is, if we are loading Dragon Premium, then we are running Monthly Load.
					--Drop the Temporary Table if it already exists.
					IF  EXISTS 
						(Select Name from tempdb.dbo.sysobjects where ID = Object_ID('tempdb..#GENIUS_Premium_Transactions_ALLO') AND Type = 'U') 
					BEGIN
						DROP TABLE #GENIUS_Premium_Transactions_ALLO
					END
				
					;With FX_CTE as 
					(
						select 
								ROW_NUMBER() OVER (PARTITION BY ISOCode,ExchangeRate ORDER BY JoinMonth Desc) as RowNumb
								,CONVERT(DateTime,Convert(Varchar(8),Replace(rTrim(GC.JoinMonth),'/','') + '01')) MonthStartDate
								,DATEADD(DD, -1, DATEADD(M, 1, CONVERT(DateTime,Convert(Varchar(8),Replace(rTrim(GC.JoinMonth),'/','') + '01')))) MonthEndDate
								,Convert(Varchar(3),GC.ISOCode) Currency_Code
								,Convert(Varchar(3),'USD') To_Currency_Code
								,ExchangeRate
							From EDW_PREPROD.dbo.LOOKUP_ISO_CURRENCYRATES GC
							Where JoinMonth is NOT NULL 
					)
					
					Select
						Convert(Varchar(50),Right(Convert(Varchar(50),RDU.AUDIT_NBR) + '-' + Convert(Varchar(50),RDU.StatsAmtSeq) +  '-' + Convert(Varchar(50),RDU.StatsPostingSeq) +  '-' + Convert(Varchar(50),RDU.StatsHeaderSeq) +  '-' + Convert(Varchar(50),RDU.StatsSecSeq),40)) + '-A' + CONVERT(Varchar(2),allo.layer_number) Business_Object_ID 
						--,MPD.INSRD_CD Inward_Risk_Corp_ID
						,Convert(Varchar(30),ALLO.TRANSACTION_INSURER_CODE) Inward_Risk_Corp_ID
						,Convert(Varchar(24),MPD.PLCY_NBR) As Inward_Risk_ID
						,Convert(Numeric(4,0),Year(MPD.INCEPT__1)) Inward_Risk_UW_Year
						,Convert(Numeric(8,0),Convert(Varchar(15),MPD.INCEPT__1,112)) Inward_Risk_EffectiveDate
						,Convert(Numeric(6,0),Replace(Convert(Varchar(15),MPD.INCEPT__1,108),':','')) Inward_Risk_EffectiveTime
						--,Convert(Varchar(50),MPD.PLCY_PROD_DEPT_CD) Product_Line_Code -- Updated from PROD_DEPT_CD to PLCY_PROD_DEPT_CD to match with Prod Line Hry Query
						,Convert(Varchar(50),RDU.TXN_PROD_DEPT_CD) Product_Line_Code 
						--,Convert(Varchar(50),isNull(RTrim(MPD.PLCY_LOB_CD),'NOMAP')) Coverage_Line_Code
						,Convert(Varchar(50),isNull(RTrim(ATL.TRANSACTION_LINE_OF_BUSIN),'NOMAP')) Coverage_Line_Code
						--THIS APPLIES ONLY TO DRAGON PREMIUM TRANSACTIONS
						,Convert(Varchar(50),'NOMAP') Coverage_Sub_Line_Code
						,Convert(Numeric(4,0),SUBSTRING(ALLO.accountingperiod,1,4)) Booking_Period_Year
						,Convert(Numeric(2,0),SUBSTRING(ALLO.accountingperiod,6,2)) Booking_Period_Period_Month
						,Convert(Numeric(2,0),SUBSTRING(ALLO.accountingperiod,6,2)) Orig_Booking_Period_Month
						,MT_TD.K2PERIOD_OF_TIME DirectEntryDate
						,Convert(Numeric(8,0),Convert(Varchar(15),isNULL(SQ.MonthStartDate,MT_TD.K2PERIOD_OF_TIME),112)) Direct_Entry_Date
						,Convert(Numeric(6,0),Replace(Convert(Varchar(15),isNULL(SQ.MonthStartDate,MT_TD.K2PERIOD_OF_TIME),108),':','')) Direct_Entry_Time
						--,MTT.TXN_TYPE_CD Trasaction_Type_Code
						,CASE
							When MTT.TXN_TYPE_CD in ('CED','BRK','TAX') THEN 'PRM'
							Else MTT.TXN_TYPE_CD
						END Trasaction_Type_Code
						,ALLO.layer_premium_orig Amount
						,ALLO.originalCurrencyCode Currency_Code
						,Convert(Varchar(10), 'GENIUS') Transaction_Source
						,Convert(Numeric(8,0),Convert(Varchar(15),allo.policyeffdate,112)) Accounting_Period_Start_Date
						,Convert(Numeric(6,0),Replace(Convert(Varchar(15),0,108),':','')) Accounting_Period_Start_Time
						,Convert(Numeric(8,0),Case
							When MPD.PLCY_NBR = 'U003108710/001' Then 20030809 -- Both these Policies have Expiry Date of Year 1930. 
							When MPD.PLCY_NBR = 'U007472951/001' Then 20030815 -- After confirming with Tom, updating them as they should be.
							Else
								Case -- If the Year is greater than 2099, set the year to 2099 as Procede has a upper limit of 2099
									When Year(allo.policyexpdate) > 2099 Then Convert(Numeric(8,0),'2099' + SUBSTRING(Convert(Varchar(15),allo.policyexpdate,112),5,4))
									Else Convert(Numeric(8,0),Convert(Varchar(15),allo.policyexpdate,112))
								End 
						End) Accounting_Period_End_Date
						,Convert(Numeric(6,0),Replace(Convert(Varchar(15),0,108),':','')) Accounting_Period_End_Time
								
						,MPD.MSTR_PLCY_CD
						,MPD.RISK_LOC_ST_NAME Risk_Location_State
						,CASE WHEN MPD.RISK_LOC_ST_CD ='Not classified at this level' THEN '-9999' Else MPD.RISK_LOC_ST_CD END Risk_Location_State_Code
						,UPPER(MPD.ASSRD_ST) ASSRD_ST
						,Convert(Varchar(5),allo.layer_number) UDF_2_Layer_No
						,1 UseFlag
						,0 DRW_Stg
						,'Direct' DataSrc
						,Convert(Varchar(10),(Convert(Varchar(50),RDU.AUDIT_NBR) + Convert(Varchar(50),RDU.StatsSecSeq))) UDF_21_TransactionID
						,Convert(Varchar(255),ATP.SUBTREATYALLOC) EDW_UDF_6_Treaty_Alloc
						,Convert(Varchar(5),
								Case
									When UPPER(ATP.CONSTRUCTION) = 'YES' Then 'Yes'
									Else 'No'
								End
								) UDF_12_ConstructionInd	
						,PSD.OCC_LIMIT  Inward_Risk_Limit_Amount	
						,Convert(Varchar(100),RTRIM(RDU.REINSDESIGNATIONCODE1)) EDW_ReInsuranceDesig
						,Convert(Varchar(100),RTRIM(CASE WHEN RDU.REINSDESIGNATIONCODE2 = '11 GPE' Then Replace(RDU.REINSDESIGNATIONCODE2,' ','') ELSE RDU.REINSDESIGNATIONCODE2 END)) EDW_ReInsuranceDesig2
						,Convert(Varchar(5),
						CASE
							When ATP.DR_PUBLICFLAG is NULL or ATP.DR_PUBLICFLAG = 'Uncoded' or ATP.DR_PUBLICFLAG = '' Then 'U'
							Else ATP.DR_PUBLICFLAG
						END
						) UDF_1_Financial_Type
						,Convert(Varchar(30),ATB.TXN_BRCH_CD) EDW_Profit_Center_Code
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
										When ATP.MasterAffiliateFlag = 'M' Then ATB.TXN_BRCH_CD
										When ATP.MasterAffiliateFlag = 'A' Then APAE.Affiliate_Branch_CD
										When ATP.MasterAffiliateFlag = 'S' Then APAE.Affiliate_Branch_CD
									End
							Else
								--Not AWW Policy, continue to send Assumed/Direct Flag
								ATB.TXN_BRCH_CD
							END) as EDW_Affiliate_Branch,
							Convert(Varchar(100),UPPER(ATP.PGM_PROGRAM_MANAGER)) as EDW_Program_Indicator,
							Convert(Varchar(100),UPPER(ATP.DR_SUBPROGRAM)) as EDW_Other_Indicator								
				--******************Can be Converted to Permanent Table Later***********************
				INTO #GENIUS_Premium_Transactions_ALLO
				--**********************************************************************************
				From EDW_PREPROD.dbo.MAP_POLICY_DIRECT MPD
						Left Outer Join EDW_PREPROD.WHSUSR.RS_DIRECT_UNDERWRITING RDU -- Get Premium Transactions
							on RDU.DIRECT_MSTR_PLCY_OID = MPD.BE_ID
						Left Outer Join EDW_PREPROD.dbo.MAP_TIME MT -- GEt Accounting Dates
							on MT.BE_ID = RDU.ACCOUNTING_DAY__OID
						Left Outer Join EDW_PREPROD.dbo.ATT_PLCY_SECT_DET_EDW PSD -- Get Occurance Limit
							on PSD.BE_ID = MPD.PLCY_SECT_DET 
						lEFT OUTER JOIN EDW_PREPROD.dbo.MAP_ORIGINAL_CURRENCY ORGCUR -- Get Original Currency
							on ORGCUR.BE_ID = RDU.ORIG_ORIG_CURR_OID
						Left Outer Join EDW_PREPROD.dbo.MAP_TRANSACTION_TYPE_EDW MTT -- Get Transaction Type
							on MTT.BE_ID = RDU.TXN_TYPE_OID
						Left Outer Join EDW_PREPROD.dbo.MAP_TIME MT_TD -- GEt Entry Date
							ON RDU.ENTRY_DATE_DAY__OID=MT_TD.BE_ID
						Left Outer Join EDW_PREPROD.DBO.ATT_PLCY_EDW ATP -- Get ReInsurance Designation
							ON ATP.MSTR_PLCY_CD = MPD.MSTR_PLCY_CD
						Left Outer Join EDW_PREPROD.dbo.ATT_TXN_BRCH ATB
							on ATB.BE_ID	= RDU.TXN_BRCH_OID
						Left Outer Join EDW_PREPROD.dbo.MAP_TRANSACTION_LOB_EDW ATL
								on ATL.BE_ID 	= RDU.TRANSACTION_LOB_OID
						--AWW Table
							Left Outer Join EDW_PREPROD.dbo.ATT_PLCY_AFFILIATE_EDW APAE
								on APAE.PLCY_NBR = ATP.PLCY_NBR Collate Latin1_General_CI_AI
						Left Outer Join
							(
								select * from FX_CTE where RowNumb = 1
							) SQ
						on SQ.Currency_Code = ORGCUR.ORIG_CURR_CD And RDU.FINANCIALS_EXCHANGE_RATE = SQ.ExchangeRate
						INNER Join [EDW_PREPROD].[dbo].[V_PREMIUM_ALLOCATIONS_FULL] ALLO
							on RDU.audit_nbr = ALLO.audit_nbr
							and RDU.statsheaderseq = ALLO.statsheaderseq
							and RDU.statssecseq = ALLO.statssecseq
							and RDU.statsamtseq = ALLO.statsamtseq
							and RDU.statspostingseq = ALLO.statspostingseq
				Where
					PSD.END_DATE = '12/31/9999'
					And isNull(RDU.PREMIUM,0) != 0
					And ATB.END_DATE = '12/31/9999'
					AND RDU.DIRECT_MSTR_PLCY_OID NOT Like 'D%' AND RDU.DIRECT_MSTR_PLCY_OID NOT Like 'L%'
					And ATL.END_DATE = '12/31/9999'
					and allo.accountingperiod = @strAccPeriod
					AND Convert(Varchar(50),Right(Convert(Varchar(50),RDU.AUDIT_NBR) + '-' + Convert(Varchar(50),RDU.StatsAmtSeq) +  '-' + Convert(Varchar(50),RDU.StatsPostingSeq) +  '-' + Convert(Varchar(50),RDU.StatsHeaderSeq) +  '-' + Convert(Varchar(50),RDU.StatsSecSeq),40)) + '-A' + CONVERT(Varchar(2),allo.layer_number)
						IN (Select Items Collate Latin1_General_CI_AI From Procede.Split(@dtErrBusinessObjectIDS,','))		
				
				IF  EXISTS 
					(Select Name from tempdb.dbo.sysobjects where ID = Object_ID('tempdb..#GENIUS_Premium_Transactions_ALLO') AND Type = 'U') 
				BEGIN
					--Finally, Query the Temp Table which will be the Source for our Premium Genius Query
					Select * From #GENIUS_Premium_Transactions
					UNION ALL
					Select * From #GENIUS_Premium_Transactions_ALLO
					UNION ALL
					Select * From #GENIUS_Premium_Transactions_Comm
				END
				Else
				Begin
					--Finally, Query the Temp Table which will be the Source for our Premium Genius Query
					Select * From #GENIUS_Premium_Transactions
					UNION ALL
					Select * From #GENIUS_Premium_Transactions_Comm
				End
					
				--Finally, Query the Temp Table which will be the Source for our Premium Genius Query
				--Select * From #GENIUS_Premium_Transactions
			End
Else If @strSource = 'OPENBOX'
			Begin
				--Drop the Temporary Table if it already exists.
				IF  EXISTS 
					(Select Name from tempdb.dbo.sysobjects where ID = Object_ID('tempdb..#OPENBOX_Premium_Transactions') AND Type = 'U') 
				BEGIN
					DROP TABLE #OPENBOX_Premium_Transactions
				END
				
				--Drop the Temporary Table if it already exists.
				IF  EXISTS 
					(Select Name from tempdb.dbo.sysobjects where ID = Object_ID('tempdb..#FXRATES') AND Type = 'U') 
				BEGIN
					DROP TABLE #FXRATES
				END	
						
					select 
							ROW_NUMBER() OVER (PARTITION BY ISOCode,ExchangeRate ORDER BY JoinMonth Desc) as RowNumb
							,CONVERT(DateTime,Convert(Varchar(8),Replace(rTrim(GC.JoinMonth),'/','') + '01')) MonthStartDate
							,DATEADD(DD, -1, DATEADD(M, 1, CONVERT(DateTime,Convert(Varchar(8),Replace(rTrim(GC.JoinMonth),'/','') + '01')))) MonthEndDate
							,Convert(Varchar(3),GC.ISOCode) Currency_Code
							,Convert(Varchar(3),'USD') To_Currency_Code
							,Round(1/ExchangeRate, 7) ExchangeRate
							INTO #FXRATES
						From EDW_PREPROD.dbo.LOOKUP_ISO_CURRENCYRATES GC
						Where JoinMonth is NOT NULL
														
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
						--And MPD.PLCY_NBR !='P01862Q13A'
						Group by MPD.PLCY_NBR 
						,MPRI.PLCY_NBR 
						,MAP.RD2_Code
						--Having SUM(RDU.CededPREMIUMUSD) <> 0
				)
							
								
				Select
					Convert(Varchar(50),Right(Convert(Varchar(50),RDU.AUDIT_NBR) + '-' + Convert(Varchar(50),RDU.StatsAmtSeq) +  '-' + Convert(Varchar(50),RDU.StatsPostingSeq) +  '-' + Convert(Varchar(50),RDU.StatsHeaderSeq) +  '-' + Convert(Varchar(50),RDU.StatsSecSeq),40)) Business_Object_ID 
					--,MPD.INSRD_CD Inward_Risk_Corp_ID
					,Convert(Varchar(30),ATI.TRANSACTION_INSURER_CODE) Inward_Risk_Corp_ID
					,Convert(Varchar(24),MPD.PLCY_NBR) As Inward_Risk_ID
					,Convert(Numeric(4,0),Year(MPD.INCEPT__1)) Inward_Risk_UW_Year
					,Convert(Numeric(8,0),Convert(Varchar(15),MPD.INCEPT__1,112)) Inward_Risk_EffectiveDate
					,Convert(Numeric(6,0),Replace(Convert(Varchar(15),MPD.INCEPT__1,108),':','')) Inward_Risk_EffectiveTime
					,Convert(Varchar(50),RDU.TXN_PROD_DEPT_CD) Product_Line_Code
					--,Convert(Varchar(50),isNull(RTrim(MPD.PLCY_LOB_CD),'NOMAP')) Coverage_Line_Code
					,Convert(Varchar(50),isNull(RTrim(ATL.TRANSACTION_LINE_OF_BUSIN),'NOMAP')) Coverage_Line_Code
					--THIS APPLIES ONLY TO DRAGON PREMIUM TRANSACTIONS
					,Convert(Varchar(50),'NOMAP') Coverage_Sub_Line_Code
					,Convert(Numeric(4,0),Year(MT.K2PERIOD_OF_TIME)) Booking_Period_Year
					,Convert(Numeric(2,0),
					CASE
						When Year(MT.K2PERIOD_OF_TIME) >= 2010 THEN
								Replicate('0',2-len(Month(MT.K2PERIOD_OF_TIME))) + Convert(Varchar(2),Month(MT.K2PERIOD_OF_TIME))
						Else
							CASE
								WHEN Month(MT.K2PERIOD_OF_TIME) IN (1,2,3) Then '03'
								WHEN Month(MT.K2PERIOD_OF_TIME) IN (4,5,6) Then '06'
								WHEN Month(MT.K2PERIOD_OF_TIME) IN (7,8,9) Then '09'
								WHEN Month(MT.K2PERIOD_OF_TIME) IN (10,11,12) Then '12'
							END
					End) Booking_Period_Period_Month
					,Convert(Numeric(2,0),Replicate('0',2-len(Month(MT.K2PERIOD_OF_TIME))) + Convert(Varchar(2),Month(MT.K2PERIOD_OF_TIME))) Orig_Booking_Period_Month
					,MT_TD.K2PERIOD_OF_TIME DirectEntryDate
						,Convert(Numeric(8,0),Convert(Varchar(15),isNULL(SQ.MonthStartDate,MT_TD.K2PERIOD_OF_TIME),112)) Direct_Entry_Date
						,Convert(Numeric(6,0),Replace(Convert(Varchar(15),isNULL(SQ.MonthStartDate,MT_TD.K2PERIOD_OF_TIME),108),':','')) Direct_Entry_Time	
					--,MTT.TXN_TYPE_CD Trasaction_Type_Code
					,CASE
						When MTT.TXN_TYPE_CD in ('CED','BRK','TAX') THEN 'PRM'
						Else MTT.TXN_TYPE_CD
					END Trasaction_Type_Code					
					,RDU.PREMIUM Amount
					,ORGCUR.ORIG_CURR_CD Currency_Code
					,Convert(Varchar(10), 'OBOX') Transaction_Source
					,Convert(Numeric(8,0),Convert(Varchar(15),MPD.INCEPT__1,112)) Accounting_Period_Start_Date
					,Convert(Numeric(6,0),Replace(Convert(Varchar(15),0,108),':','')) Accounting_Period_Start_Time
					,Convert(Numeric(8,0),Case
						When MPD.PLCY_NBR = 'U003108710/001' Then 20030809 -- Both these Policies have Expiry Date of Year 1930. 
						When MPD.PLCY_NBR = 'U007472951/001' Then 20030815 -- After confirming with Tom, updating them as they should be.
						Else
							Case -- If the Year is greater than 2099, set the year to 2099 as Procede has a upper limit of 2099
								When Year(MPD.Exp__1) > 2099 Then Convert(Numeric(8,0),'2099' + SUBSTRING(Convert(Varchar(15),MPD.Exp__1,112),5,4))
								Else Convert(Numeric(8,0),Convert(Varchar(15),MPD.Exp__1,112))
							End 
					End) Accounting_Period_End_Date
					,Convert(Numeric(6,0),Replace(Convert(Varchar(15),0,108),':','')) Accounting_Period_End_Time
							
					,MPD.MSTR_PLCY_CD
					,MPD.RISK_LOC_ST_NAME Risk_Location_State
					,CASE WHEN MPD.RISK_LOC_ST_CD ='Not classified at this level' THEN '-9999' Else MPD.RISK_LOC_ST_CD END Risk_Location_State_Code
					,UPPER(MPD.ASSRD_ST) ASSRD_ST
					,Convert(Varchar(5),'0') UDF_2_Layer_No
					,1 UseFlag
					,0 DRW_Stg
					,'Error' DataSrc
					,Convert(Varchar(10),(Convert(Varchar(50),RDU.AUDIT_NBR) + Convert(Varchar(50),RDU.StatsSecSeq))) UDF_21_TransactionID
					,Convert(Varchar(255),ATP.SUBTREATYALLOC) EDW_UDF_6_Treaty_Alloc
					,Convert(Varchar(5),
							Case
								When UPPER(ATP.CONSTRUCTION) = 'YES' Then 'Yes'
								Else 'No'
							End
							) UDF_12_ConstructionInd		
					,PSD.OCC_LIMIT  Inward_Risk_Limit_Amount
						,Convert(Varchar(100),RTRIM(RDU.REINSDESIGNATIONCODE1)) EDW_ReInsuranceDesig
						--,Convert(Varchar(100),RTRIM(CASE WHEN isNULL(RDCTE.RD2_Code,RDU.REINSDESIGNATIONCODE2) = '11 GPE' Then Replace(isNULL(RDCTE.RD2_Code,RDU.REINSDESIGNATIONCODE2),' ','') ELSE isNULL(RDCTE.RD2_Code,RDU.REINSDESIGNATIONCODE2) END)) EDW_ReInsuranceDesig2
						,Convert(Varchar(100),
							CASE 
								WHEN RDCTE.DirectPolicyNumber IN ('P02125D13A','P00316Q13A','P01066D13A','P02078E13A','P02103S13A','P01862Q13A') THEN RDCTE.RD2_Code
							ELSE
								Convert(Varchar(100),isNULL(RDU.REINSDESIGNATIONCODE2,RDCTE.RD2_Code)) Collate Database_Default
							END
						) EDW_ReInsuranceDesig2							
					,Convert(Varchar(5),
					CASE
						When ATP.DR_PUBLICFLAG is NULL or ATP.DR_PUBLICFLAG = 'Uncoded' or ATP.DR_PUBLICFLAG = '' Then 'U'
						Else ATP.DR_PUBLICFLAG
					END
					) UDF_1_Financial_Type
					,Convert(Varchar(30),ATB.TXN_BRCH_CD) EDW_Profit_Center_Code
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
										When ATP.MasterAffiliateFlag = 'M' Then ATB.TXN_BRCH_CD
										When ATP.MasterAffiliateFlag = 'A' Then APAE.Affiliate_Branch_CD
										When ATP.MasterAffiliateFlag = 'S' Then APAE.Affiliate_Branch_CD
									End
							Else
								--Not AWW Policy, continue to send Assumed/Direct Flag
								ATB.TXN_BRCH_CD
							END) as EDW_Affiliate_Branch,
							Convert(Varchar(100),UPPER(ATP.PGM_PROGRAM_MANAGER)) as EDW_Program_Indicator,
							Convert(Varchar(100),UPPER(ATP.DR_SUBPROGRAM)) as EDW_Other_Indicator																					
					--******************Can be Converted to Permanent Table Later***********************
					INTO #OPENBOX_Premium_Transactions
					--**********************************************************************************
					From EDW_PREPROD.dbo.MAP_POLICY_DIRECT MPD
						Left Outer Join EDW_PREPROD.WHSUSR.RS_DIRECT_UNDERWRITING RDU -- Get Premium Transactions
							on RDU.DIRECT_MSTR_PLCY_OID = MPD.BE_ID
						Left Outer Join EDW_PREPROD.dbo.MAP_TIME MT -- GEt Accounting Dates
							on MT.BE_ID = RDU.ACCOUNTING_DAY__OID
						Left Outer Join EDW_PREPROD.dbo.ATT_PLCY_SECT_DET_EDW PSD -- Get Occurance Limit
							on PSD.BE_ID = MPD.PLCY_SECT_DET 
						lEFT OUTER JOIN EDW_PREPROD.dbo.MAP_ORIGINAL_CURRENCY ORGCUR -- Get Original Currency
							on ORGCUR.BE_ID = RDU.ORIG_ORIG_CURR_OID
						Left Outer Join EDW_PREPROD.dbo.MAP_TRANSACTION_TYPE_EDW MTT -- Get Transaction Type
							on MTT.BE_ID = RDU.TXN_TYPE_OID
						Left Outer Join EDW_PREPROD.dbo.MAP_TIME MT_TD -- GEt Entry Date
							ON RDU.ENTRY_DATE_DAY__OID=MT_TD.BE_ID
						Left Outer Join EDW_PREPROD.DBO.ATT_PLCY_EDW ATP -- Get ReInsurance Designation
							ON ATP.MSTR_PLCY_CD = MPD.MSTR_PLCY_CD
						Left Outer Join EDW_PREPROD.dbo.ATT_TXN_BRCH ATB
							on ATB.BE_ID	= RDU.TXN_BRCH_OID
						Left Outer Join EDW_PREPROD.dbo.MAP_TRANSACTION_INSURER_EDW ATI
							on ATI.BE_ID = RDU.TRANSACTION_INSURER_OID
						Left Outer Join EDW_PREPROD.dbo.MAP_TRANSACTION_LOB_EDW ATL
								on ATL.BE_ID 	= RDU.TRANSACTION_LOB_OID
						--AWW Table
							Left Outer Join EDW_PREPROD.dbo.ATT_PLCY_AFFILIATE_EDW APAE
								on APAE.PLCY_NBR = ATP.PLCY_NBR Collate Latin1_General_CI_AI
						--RD2 Mapping Table
							Left Outer Join RD2_CTE RDCTE
								on RDCTE.DirectPolicyNumber = MPD.PLCY_NBR	
						Left Outer Join
							(
								select * from #FXRATES where RowNumb = 1
							) SQ
						on SQ.Currency_Code = ORGCUR.ORIG_CURR_CD And RDU.FINANCIALS_EXCHANGE_RATE = SQ.ExchangeRate
																																																					
				Where
					-- 05-May-2011 : Changed the Date Filter from MT_TD. to MT.
					-- 11-Oct-2011 : Changed the Date Filter back from MT to MT_TD as for OPENBOX, the Accounting Day is always 1st Day of the month.
					--This will not work if you want to run OPENBOX Premiums on Weekly Basis.	
					--UnCommented on 01/25/2013 to switch from Accounting date to Transaction date
					MT_TD.K2PERIOD_OF_TIME>=@dtEDWStartDate And MT_TD.K2PERIOD_OF_TIME<=@dtEDWEndDate
					--Commented on 01/25/2013 to switch from reporting date to Transaction date
					--MT.K2PERIOD_OF_TIME>=@dtEDWStartDate And MT.K2PERIOD_OF_TIME<=@dtEDWEndDate
					And PSD.END_DATE = '12/31/9999'
					And isNull(RDU.PREMIUM,0) != 0
					And ATB.END_DATE = '12/31/9999'					
					And RDU.DIRECT_MSTR_PLCY_OID Like 'L%'
					--And MTT.TXN_TYPE_CD != 'TAX' -- 23-Apr-2010, confirmed by Jim Paulhus to ignore by Procede Feed
					and ATI.END_DATE = '12/31/9999'
					And ATL.END_DATE = '12/31/9999'
					And MTT.TXN_TYPE_CD != 'CED'
					AND Convert(Varchar(50),Right(Convert(Varchar(50),RDU.AUDIT_NBR) + '-' + Convert(Varchar(50),RDU.StatsAmtSeq) +  '-' + Convert(Varchar(50),RDU.StatsPostingSeq) +  '-' + Convert(Varchar(50),RDU.StatsHeaderSeq) +  '-' + Convert(Varchar(50),RDU.StatsSecSeq),40))
						IN (Select Items Collate Latin1_General_CI_AI From Procede.Split(@dtErrBusinessObjectIDS,','))		
					
					
--Drop the Temporary Table if it already exists.
				IF  EXISTS 
					(Select Name from tempdb.dbo.sysobjects where ID = Object_ID('tempdb..#OPENBOX_Premium_Transactions_Comm') AND Type = 'U') 
				BEGIN
					DROP TABLE #OPENBOX_Premium_Transactions_Comm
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
						--And MPD.PLCY_NBR !='P01862Q13A'
						Group by MPD.PLCY_NBR 
						,MPRI.PLCY_NBR 
						,MAP.RD2_Code
						--Having SUM(RDU.CededPREMIUMUSD) <> 0
				)
				
				Select
						Convert(Varchar(50),Right(Convert(Varchar(50),RDU.AUDIT_NBR) + '-' + Convert(Varchar(50),RDU.StatsAmtSeq) +  '-' + Convert(Varchar(50),RDU.StatsPostingSeq) +  '-' + Convert(Varchar(50),RDU.StatsHeaderSeq) +  '-' + Convert(Varchar(50),RDU.StatsSecSeq) + '_C',40)) Business_Object_ID 
						--,MPD.INSRD_CD Inward_Risk_Corp_ID
						,Convert(Varchar(30),ATI.TRANSACTION_INSURER_CODE) Inward_Risk_Corp_ID
						,Convert(Varchar(24),MPD.PLCY_NBR) As Inward_Risk_ID
						,Convert(Numeric(4,0),Year(MPD.INCEPT__1)) Inward_Risk_UW_Year
						,Convert(Numeric(8,0),Convert(Varchar(15),MPD.INCEPT__1,112)) Inward_Risk_EffectiveDate
						,Convert(Numeric(6,0),Replace(Convert(Varchar(15),MPD.INCEPT__1,108),':','')) Inward_Risk_EffectiveTime
						,Convert(Varchar(50),RDU.TXN_PROD_DEPT_CD) Product_Line_Code -- Updated from PROD_DEPT_CD to PLCY_PROD_DEPT_CD to match with Prod Line Hry Query
						--,Convert(Varchar(50),isNull(RTrim(MPD.PLCY_LOB_CD),'NOMAP')) Coverage_Line_Code
						,Convert(Varchar(50),isNull(RTrim(ATL.TRANSACTION_LINE_OF_BUSIN),'NOMAP')) Coverage_Line_Code
						
						--THIS APPLIES ONLY TO DRAGON PREMIUM TRANSACTIONS
						,Convert(Varchar(50),'NOMAP') Coverage_Sub_Line_Code
						,Convert(Numeric(4,0),Year(MT.K2PERIOD_OF_TIME)) Booking_Period_Year
						,Convert(Numeric(2,0),
						CASE
							When Year(MT.K2PERIOD_OF_TIME) >= 2010 THEN
									Replicate('0',2-len(Month(MT.K2PERIOD_OF_TIME))) + Convert(Varchar(2),Month(MT.K2PERIOD_OF_TIME))
							Else
								CASE
									WHEN Month(MT.K2PERIOD_OF_TIME) IN (1,2,3) Then '03'
									WHEN Month(MT.K2PERIOD_OF_TIME) IN (4,5,6) Then '06'
									WHEN Month(MT.K2PERIOD_OF_TIME) IN (7,8,9) Then '09'
									WHEN Month(MT.K2PERIOD_OF_TIME) IN (10,11,12) Then '12'
								END
						End) Booking_Period_Period_Month
						,Convert(Numeric(2,0),Replicate('0',2-len(Month(MT.K2PERIOD_OF_TIME))) + Convert(Varchar(2),Month(MT.K2PERIOD_OF_TIME))) Orig_Booking_Period_Month
						,MT_TD.K2PERIOD_OF_TIME DirectEntryDate
						--,Convert(Numeric(8,0),Convert(Varchar(15),MT_TD.K2PERIOD_OF_TIME,112)) Direct_Entry_Date
						--,Convert(Numeric(6,0),Replace(Convert(Varchar(15),MT_TD.K2PERIOD_OF_TIME,108),':','')) Direct_Entry_Time
						--MAS 09/12/13 -Always use Direct_Entry_Date for 'USD'
						--,Convert(Numeric(8,0),Convert(Varchar(15),isNULL(SQ.MonthStartDate,MT_TD.K2PERIOD_OF_TIME),112)) Direct_Entry_Date
						--,Convert(Numeric(6,0),Replace(Convert(Varchar(15),isNULL(SQ.MonthStartDate,MT_TD.K2PERIOD_OF_TIME),108),':','')) Direct_Entry_Time	
						,CASE ORGCUR.ORIG_CURR_CD WHEN  'USD' THEN Convert(Numeric(8,0),Convert(Varchar(15),MT_TD.K2PERIOD_OF_TIME,112)) ELSE Convert(Numeric(8,0),Convert(Varchar(15),isNULL(SQ.MonthStartDate,MT_TD.K2PERIOD_OF_TIME),112)) END Direct_Entry_Date
						,CASE ORGCUR.ORIG_CURR_CD WHEN  'USD' THEN Convert(Numeric(6,0),Replace(Convert(Varchar(15),MT_TD.K2PERIOD_OF_TIME,108),':','')) ELSE Convert(Numeric(6,0),Replace(Convert(Varchar(15),isNULL(SQ.MonthStartDate,MT_TD.K2PERIOD_OF_TIME),108),':','')) END Direct_Entry_Time						
					
						--,MTT.TXN_TYPE_CD Trasaction_Type_Code
						,CASE
							When MTT.TXN_TYPE_CD in ('CED','BRK','TAX') THEN 'PRM'
							Else MTT.TXN_TYPE_CD
						END Trasaction_Type_Code
						,RDU.ACQUISITIONCOST Amount
						,ORGCUR.ORIG_CURR_CD Currency_Code
						,Convert(Varchar(10), 'OBOX') Transaction_Source
						,Convert(Numeric(8,0),Convert(Varchar(15),MPD.INCEPT__1,112)) Accounting_Period_Start_Date
						,Convert(Numeric(6,0),Replace(Convert(Varchar(15),0,108),':','')) Accounting_Period_Start_Time
						,Convert(Numeric(8,0),Case
							When MPD.PLCY_NBR = 'U003108710/001' Then 20030809 -- Both these Policies have Expiry Date of Year 1930. 
							When MPD.PLCY_NBR = 'U007472951/001' Then 20030815 -- After confirming with Tom, updating them as they should be.
							Else
								Case -- If the Year is greater than 2099, set the year to 2099 as Procede has a upper limit of 2099
									When Year(MPD.Exp__1) > 2099 Then Convert(Numeric(8,0),'2099' + SUBSTRING(Convert(Varchar(15),MPD.Exp__1,112),5,4))
									Else Convert(Numeric(8,0),Convert(Varchar(15),MPD.Exp__1,112))
								End 
						End) Accounting_Period_End_Date
						,Convert(Numeric(6,0),Replace(Convert(Varchar(15),0,108),':','')) Accounting_Period_End_Time
								
						,MPD.MSTR_PLCY_CD
						,MPD.RISK_LOC_ST_NAME Risk_Location_State
						,CASE WHEN MPD.RISK_LOC_ST_CD ='Not classified at this level' THEN '-9999' Else MPD.RISK_LOC_ST_CD END Risk_Location_State_Code
						,UPPER(MPD.ASSRD_ST) ASSRD_ST
						,Convert(Varchar(5),'0') UDF_2_Layer_No
						,1 UseFlag
						,9 DRW_Stg
						,'Direct' DataSrc
						,Convert(Varchar(10),(Convert(Varchar(50),RDU.AUDIT_NBR) + Convert(Varchar(50),RDU.StatsSecSeq))) UDF_21_TransactionID
						,Convert(Varchar(255),ATP.SUBTREATYALLOC) EDW_UDF_6_Treaty_Alloc
						,Convert(Varchar(5),
								Case
									When UPPER(ATP.CONSTRUCTION) = 'YES' Then 'Yes'
									Else 'No'
								End
								) UDF_12_ConstructionInd	
						,PSD.OCC_LIMIT  Inward_Risk_Limit_Amount	
						,Convert(Varchar(100),RTRIM(RDU.REINSDESIGNATIONCODE1)) EDW_ReInsuranceDesig
						--,Convert(Varchar(100),RTRIM(CASE WHEN isNULL(RDCTE.RD2_Code,RDU.REINSDESIGNATIONCODE2) = '11 GPE' Then Replace(isNULL(RDCTE.RD2_Code,RDU.REINSDESIGNATIONCODE2),' ','') ELSE isNULL(RDCTE.RD2_Code,RDU.REINSDESIGNATIONCODE2) END)) EDW_ReInsuranceDesig2
						,Convert(Varchar(100),
							CASE 
								WHEN RDCTE.DirectPolicyNumber IN ('P02125D13A','P00316Q13A','P01066D13A','P02078E13A','P02103S13A','P01862Q13A') THEN RDCTE.RD2_Code
							ELSE
								Convert(Varchar(100),isNULL(RDU.REINSDESIGNATIONCODE2,RDCTE.RD2_Code)) Collate Database_Default
							END
						) EDW_ReInsuranceDesig2							
						,Convert(Varchar(5),
						CASE
							When ATP.DR_PUBLICFLAG is NULL or ATP.DR_PUBLICFLAG = 'Uncoded' or ATP.DR_PUBLICFLAG = '' Then 'U'
							Else ATP.DR_PUBLICFLAG
						END
						) UDF_1_Financial_Type
						,Convert(Varchar(30),ATB.TXN_BRCH_CD) EDW_Profit_Center_Code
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
										When ATP.MasterAffiliateFlag = 'M' Then ATB.TXN_BRCH_CD
										When ATP.MasterAffiliateFlag = 'A' Then APAE.Affiliate_Branch_CD
										When ATP.MasterAffiliateFlag = 'S' Then APAE.Affiliate_Branch_CD
									End
							Else
								--Not AWW Policy, continue to send Assumed/Direct Flag
								ATB.TXN_BRCH_CD
							END) as EDW_Affiliate_Branch,
							Convert(Varchar(100),UPPER(ATP.PGM_PROGRAM_MANAGER)) as EDW_Program_Indicator,
							Convert(Varchar(100),UPPER(ATP.DR_SUBPROGRAM)) as EDW_Other_Indicator																	
				--******************Can be Converted to Permanent Table Later***********************
				INTO #OPENBOX_Premium_Transactions_Comm
				--**********************************************************************************
				From EDW_PREPROD.dbo.MAP_POLICY_DIRECT MPD
						Left Outer Join EDW_PREPROD.WHSUSR.RS_DIRECT_UNDERWRITING RDU -- Get Premium Transactions
							on RDU.DIRECT_MSTR_PLCY_OID = MPD.BE_ID
						Left Outer Join EDW_PREPROD.dbo.MAP_TIME MT -- GEt Accounting Dates
							on MT.BE_ID = RDU.ACCOUNTING_DAY__OID
						Left Outer Join EDW_PREPROD.dbo.ATT_PLCY_SECT_DET_EDW PSD -- Get Occurance Limit
							on PSD.BE_ID = MPD.PLCY_SECT_DET 
						lEFT OUTER JOIN EDW_PREPROD.dbo.MAP_ORIGINAL_CURRENCY ORGCUR -- Get Original Currency
							on ORGCUR.BE_ID = RDU.ORIG_ORIG_CURR_OID
						Left Outer Join EDW_PREPROD.dbo.MAP_TRANSACTION_TYPE_EDW MTT -- Get Transaction Type
							on MTT.BE_ID = RDU.TXN_TYPE_OID
						Left Outer Join EDW_PREPROD.dbo.MAP_TIME MT_TD -- GEt Entry Date
							ON RDU.ENTRY_DATE_DAY__OID=MT_TD.BE_ID
						Left Outer Join EDW_PREPROD.DBO.ATT_PLCY_EDW ATP -- Get ReInsurance Designation
							ON ATP.MSTR_PLCY_CD = MPD.MSTR_PLCY_CD
						Left Outer Join EDW_PREPROD.dbo.ATT_TXN_BRCH ATB
							on ATB.BE_ID	= RDU.TXN_BRCH_OID
						Left Outer Join EDW_PREPROD.dbo.MAP_TRANSACTION_INSURER_EDW ATI
							on ATI.BE_ID = RDU.TRANSACTION_INSURER_OID
						Left Outer Join EDW_PREPROD.dbo.MAP_TRANSACTION_LOB_EDW ATL
								on ATL.BE_ID 	= RDU.TRANSACTION_LOB_OID
						--AWW Table
							Left Outer Join EDW_PREPROD.dbo.ATT_PLCY_AFFILIATE_EDW APAE
								on APAE.PLCY_NBR = ATP.PLCY_NBR Collate Latin1_General_CI_AI							
							Left Outer Join RD2_CTE RDCTE
								on RDCTE.DirectPolicyNumber = MPD.PLCY_NBR
						Left Outer Join
							(
								select * from #FXRATES where RowNumb = 1
							) SQ
						on SQ.Currency_Code = ORGCUR.ORIG_CURR_CD And RDU.FINANCIALS_EXCHANGE_RATE = SQ.ExchangeRate																																					
				Where
					MT_TD.K2PERIOD_OF_TIME>=@dtEDWStartDate And MT_TD.K2PERIOD_OF_TIME<=@dtEDWEndDate -- Entry Date Filter
					And PSD.END_DATE = '12/31/9999'
					And isNull(RDU.ACQUISITIONCOST,0) != 0
					And ATB.END_DATE = '12/31/9999'
					And ATL.END_DATE = '12/31/9999'
					AND RDU.DIRECT_MSTR_PLCY_OID Like 'L%'
					and ATI.END_DATE = '12/31/9999'
					AND Convert(Varchar(50),Right(Convert(Varchar(50),RDU.AUDIT_NBR) + '-' + Convert(Varchar(50),RDU.StatsAmtSeq) +  '-' + Convert(Varchar(50),RDU.StatsPostingSeq) +  '-' + Convert(Varchar(50),RDU.StatsHeaderSeq) +  '-' + Convert(Varchar(50),RDU.StatsSecSeq) + '_C',40))
						IN (Select Items Collate Latin1_General_CI_AI From Procede.Split(@dtErrBusinessObjectIDS,','))
					and 
                        (
                                    Convert(Varchar(50),RDU.TXN_PROD_DEPT_CD) Collate SQL_Latin1_General_CP1_CI_AS in
                                    (
                                          Select [ProductDepartmentName] From [Procede].[Commission_ProdDept_List] Where Active = 1
                                    )
                              OR
                                    (RDU.TXN_PROD_DEPT_CD ='C1' AND RDU.REINSDESIGNATIONCODE2 IN ('CARQS' , 'CASXL'))
                        )
						
				--Finally, Query the Temp Table which will be the Source for our Premium OPENBOX Query
				Select * From #OPENBOX_Premium_Transactions
				UNION ALL
				Select * From #OPENBOX_Premium_Transactions_Comm
								
				--Finally, Query the Temp Table which will be the Source for our Premium OPENBOX Query
				--Select * From #OPENBOX_Premium_Transactions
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

