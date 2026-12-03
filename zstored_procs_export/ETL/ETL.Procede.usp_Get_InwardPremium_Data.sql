-- Database: ETL
-- Schema: Procede
-- Procedure: usp_Get_InwardPremium_Data

 
 
CREATE Procedure [Procede].[usp_Get_InwardPremium_Data]
(
		@strSource Varchar(10),	
		@dtEDWStartDate DateTime,
		@dtEDWEndDate DateTime
	)
AS
/*
*************************************************************************************************
* Database Name: ETL
* Procedure Name: Procede.usp_Get_InwardPremium_Data
* Description: Gets the EDW Data for Inward Premiums
* Input Parameters:	@strSource,@dtEDWStartDate,@dtEDWEndDate
* Output Parameters: None. Returns a Data Resultset

Execution:
	Exec Procede.usp_Get_InwardPremium_Data 'DRAGON','01-Mar-2010','05-Mar-2010'
	
* Version History:
* -----------------------------------------------------------------------------------------------------------
* Date		Name				Version			Comments
* -----------------------------------------------------------------------------------------------------------
* 01/25/10	Vikram Bade			1.00			Initial Script Development
* 04/07/10	Vikram Bade			2.00			Changed to Stored Procedure
* 04/19/10	Vikram Bade			2.01			Added a new parameter for Source and updated the Query to have seperate query blocks for Genius and dragon.
* 04/21/10	Vikram Bade			2.02			Defaulted the Inward Risk Effective Time to 0 for DRAGON as this is not a significant and majority of them do not have a Time.
* 04/23/10	Vikram Bade			2.03			Updated from PROD_DEPT_CD to PLCY_PROD_DEPT_CD to match with Prod Line Hry Query
*												Added a Where condition to exclude TAX transactions in GENIUS
* 04/30/10	Vikram Bade			2.04			Added Risk State Name and Code. This is the Layer when it comes to Genius. Can be used as Layer.
* 05/14/10	Vikram Bade							But for Dragon, we may have to query another table for actual Contract Layers being worked on by Tom P.
* 05/17/10	Vikram Bade			2.05			For Genius, if Risk State is missing, we can use ASSRD Code. If both are UnCoded, we just pass -999 
*												as confirmed by TomQ and Carolyn
*												The Business Object ID is UPDATED to take right 40 characters
* 05/19/10	Vikram Bade			2.06			Added Risk Location to the Query
* 05/20/10	Vikram Bade			2.07			Added User Defined Layer 2 to the Query
* 06/03/10	Vikram Bade			2.08			Instead of usign PREMIUMUSD, we will use PREMIUM column as we need to pass Original Currency to Procede.
* 06/22/10	Vikram Bade			2.10			Following Updates:
*												a. Coverage_Sub_Line_Code: Instead of using [fn_Remove_Numbers] which was not returning 1STPARTY, we will use 
													Convert(Varchar(50),REPLACE(SubString(RDU.TRANSACTION_REFERENCE,1,Len(RDU.TRANSACTION_REFERENCE)-1),'DT' + RTRIM(RDU.TRANS_REF2),''))
*													This will also be used in the Join Condition to STG_TRAN.COVERAGE
*												The Business Object ID is UPDATED to take right 40 characters
* 06/24/10	Vikram Bade			2.50			Following Updates:
*												a. Integrated the Premium Allocation View developed by Tom P to get the Allocated Premium transactions
*												b. Created a DUMMY Block for "If @strSource = 'DUMMY'" as we need to access a Physical Table to get the Column Information in ETL
*												c. Incorporate the logic where we do not have the transactions in EDW where Premium is 0. Here, build alternative logic to get data
*												d. UNION the three stages of DATA
* 06/29/10	Vikram Bade			2.51			MTT.TXN_TYPE_CD != 'TAX' is removed as we would like these records to ERROR out if they come in the Future
* 07/16/10	Vikram Bade			2.52			ONLY APPLIES TO DRAGON, the Carrier varies at Transaction level than what it is at Policy Level.  
*												As per meeting with Aimee and TomP, they asked me to send carrier from TRANS LEVEL
* 07/26/10	Vikram Bade			3.00			IMPORTANT UPDATE:
												GENIUS: After discussing with JIM, we will use the Latest Eff and Exp date from MPD for Genius Risk Bridge. Based on how Batch Calc Runs, this will be re-visited.
* 09/16/10	Vikram Bade			3.01			As LLYODS data is coming into EDW also, LLOYDS data starts with L. Added the below condition to GENIUS Query												
												RDU.DIRECT_MSTR_PLCY_OID NOT Like 'L%'
* 09/28/10	Vikram Bade			3.02			Updated the UNIQUE Key for DRW STG 3 Query. Also added the Map to STATE In the Join Condition	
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
* 05/11/13	Vikram Bade			5.00			Added the If Statement for OPENBOX
* 05/10/13	Vikram Bade			5.01			Changed the Coverage Line from Policy to Transactional Level for Genius/OB	
* 06/18/13  Masha Shtaveman     5.02            Modified allocations logic to process Policies with 7 digit Sub_ID								
* 07/27/13  Vikram Bade			5.03            Have a new logic to ensure & is not removed from Coverage for new coverage codes.
* 08/15/13  Vikram Bade			5.04            Updated the Genius Query to pick the Product Department (Product Line) from Transactional Level than Policy Level.
* 08/15/13  Vikram Bade			6.00            AWW Updates
* 09/19/13  Vikram Bade			6.10            Added the Asia Allocations to the Genius logic to pick the allocations ONLY during ME load linked to Dragon Premium load.
* 11/19/13  Vikram Bade			6.20            Added new Query for Genius to send Commission transactions as CM for Aviation Line of Business.
* 12/26/13  Vikram Bade			6.30            Added Query to include AWW Allocations to Dragon and OB. AS of now, there are none except for Genius. 
* 01/24/14  Vikram Bade			7.00            OB Logic Implemented and also RD2 logic for OB updated with RD values coming from OB+
* 02/03/14  Vikram Bade			7.01            Updated the OB RD Logic based on Priorities discussed
* 02/11/14  Vikram Bade			7.02            Updated the FX Logic to pick the Direct Entry date as the financials Exchange rate in RDU was not same as Genius.
* 02/19/14  Vikram Bade			7.03            Made the Commission logic Table Driven from new table [Procede].[Commission_ProdDept_List]
* 03/20/14  Vikram Bade			7.04            Updated the Commission logic to have hard Coding for C1 and Certain RD Codes.
* 07/29/14  Vikram Bade			7.05            Updated the Currency Code column for Dragon Allocations DRW STG 1 to send it as USD instead of Original Currency
* 06/20/14  Vikram Bade			7.06            Add Program Indicator and Middle Market Property
* 08/14/14  Vikram Bade			7.07            Also add Commission data for Arachas Casuality Policies (marked with LOB codes C1K and C1EC)
* 08/28/14  Masha Shtaveman		7.08			Use earliest open Booking Period from Procede for currency lookup
* 11/17/14  Masha Shtaveman     7.09            Modified query for earliest open Booking Period.
* 12/04/14  Masha Shtaveman     7.10            For Arachas policies only include commissions for subject premium
* 12/20/14  Masha Shtaveman     7.11            Dragon Wine and Water allocations
* 12/22/14  Masha Shtaveman     7.12            AWW - Stand Alone Affiliate
* 02/25/15  Masha Shtaveman     7.12            For Non-Aviation policies only include commissions for subject premium - same as Arachas
* 06/25/15  Masha Shtaveman     7.13			Use CAD currency for First Nations Dragon Allocations
* 10/22/15  Masha Shtaveman     7.14            Add commission transactions for ADR QS treaty for subject premium
* 11/20/15  Masha Shtaveman     7.15            Add commission transactions for Property XOL Treaties for subject premium
* 12/23/15  Masha Shtaveman     7.16            Change to collect all of the AcquistionCost transactions for ADR QS treaty for subject premium
* 02/25/16  Masha Shtaveman     7.17            Get RD codes from transaction instead of policy for allocations not in STG table.
* 03/02/16  Masha Shtaveman     7.18            Modify logic for commission transactions for Property XOL Treaties to use DFPRX code
* 04/07/16	MAS					7.19			For Genius extract replace -- RDU.DIRECT_MSTR_PLCY_OID NOT Like 'D%' AND RDU.DIRECT_MSTR_PLCY_OID NOT Like 'L%'
												With ATP.POLICY_SOURCE='GENIUS'
* 05/03/16  MAS					7.20			Change to collect all of the AcquistionCosts transactions for DFPRX
* 07/07/15 SM                   7.21            Adding Aggregation for OB
* 09/09/16 MAS					7.22            Exclude TRR and FSL premium transactions for Genius
* 09/14/16 MAS					7.23            Pick up late Genius transactions during the Catch Up
* 11/17/16 MAS					7.24			Added Inland Marine logic to the Dragon load

* 03/03/17  MAS					8.00			FIRSTGEN Added to the GENIUS Loads
												WHERE clause is changed to use @strSource instead of hardcoding
* 03/09/17	MAS					8.00			Use LOOKUP_ISO_CURRENCYRATES to get Processing Date for DRAGON
* 07/18/17	MAS					9.01			Modified layer_number for EDW '17 NA PROPERTY XOL' allocations for Dragon and Genius
* 11/11/25  Narayana-T          9.01            Changes required to make the Procede Allocation run weekly 
* -----------------------------------------------------------------------------------------------------------
NOTES:
The Below Queries may be used to check if there are any premium transactions in the source database for GENIUS:
Select MAMANU,MAMASE From SRC_GENIUS_DB.dbo.ZUMADF00_Master where MAPORF = 'P002773/001'
Select * From SRC_GENIUS_DB.dbo.ZSE5DF00_StatisticsPosting where E5MANU='508619' and E5MASE = '001'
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

	Declare @strAccPeriod Varchar(25)
	--Set @strAccPeriod = Convert(Varchar(4),YEAR(@dtEDWEndDate)) + '/' + Right('0' + Convert(Varchar(2),MONTH(@dtEDWEndDate)),2)
	--Use earliest open Booking Period from Procede -use Earning Control Table to get latest closed Procede booking period
	;
	With CTE as
		( SELECT [BookingPeriod],
			[AccountingPeriodStartDate],
			[AccountingPeriodEndDate],
			ROW_NUMBER() OVER (PARTITION BY 1  ORDER BY [AccountingPeriodStartDate] DeSc ) as RowNumb
		FROM 	ETL.[Procede].[OutwardBridge_EarningsControl]
		 )
	SELECT 	 @strAccPeriod = Convert(Varchar(4),YEAR(DateAdd( dd , 1, [AccountingPeriodEndDate]))) + '/' + Right('0' + Convert(Varchar(2),MONTH(DateAdd( dd , 1, [AccountingPeriodEndDate]))),2)		
	--SELECT 	@strAccPeriod = Convert(Varchar(4),YEAR([AccountingPeriodEndDate])) + '/' + Right('0' + Convert(Varchar(2),MONTH([AccountingPeriodEndDate])),2)		
	FROM CTE WHERE RowNumb=1


	Declare @intMonthly Int
	Select @intMonthly = COUNT(*) From ETL.Procede.InwardBridge_Control 	Where SourceSystem='Dragon' and BridgeType_ID=2 and ProcedeLoadFlag = 0 
	                             And Is_Monthly=1 -- 11/11/25- Added filter as part of the change to make the Dragon process weekly
				
	Declare @intCatchUp Int
	;with CTE as
	( Select  EDWDataBeginDate, EDWDataEndDate , 
	ROW_NUMBER() OVER (PARTITION BY 1  ORDER BY EDWDataEndDate desc ) as RowNumb 
	From ETL.Procede.InwardBridge_Control Where SourceSystem='Dragon' and BridgeType_ID=2 )
	

	Select @intCatchUp = COUNT(*) 
	From ETL.Procede.InwardBridge_Control 
	Where SourceSystem='Genius' and BridgeType_ID=2 and ProcedeLoadFlag = 0
	and EDWDataEndDate = (select EDWDataEndDate from CTE where RowNumb = 1)

	Declare @dtEDWCatchUpDate DateTime
	SELECT 	 @dtEDWCatchUpDate = DateAdd( dd , -1, @dtEDWStartDate)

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
						,Convert(Varchar(10),'DRAGON') Transaction_Source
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
						,'Direct' DataSrc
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

				EXEC etl.Procede.[usp_Get_InwardPremium_Data_DRAGON] @dtEDWStartDate, @dtEDWEndDate 
			End							  
			Else If  @strSource = 'Genius' 
			Begin
				EXEC etl.Procede.[usp_Get_InwardPremium_Data_GENIUS] @dtEDWStartDate, @dtEDWEndDate
			END
			Else If @strSource = 'FIRSTGEN'
			Begin
				EXEC etl.Procede.[usp_Get_InwardPremium_Data_FIRSTGEN] @dtEDWStartDate, @dtEDWEndDate
			END
			Else If @strSource = 'OPENBOX'
			Begin
				EXEC etl.Procede.[usp_Get_InwardPremium_Data_OPENBOX] @dtEDWStartDate, @dtEDWEndDate
			End		
			Else 
			Begin
				EXEC etl.Procede.[usp_Get_InwardPremium_Data_ALL] @strSource,@dtEDWStartDate, @dtEDWEndDate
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

