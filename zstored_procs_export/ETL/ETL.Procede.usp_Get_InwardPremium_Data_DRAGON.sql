-- Database: ETL
-- Schema: Procede
-- Procedure: usp_Get_InwardPremium_Data_DRAGON

 
CREATE Procedure [Procede].[usp_Get_InwardPremium_Data_DRAGON]
(
		@dtEDWStartDate DateTime,
		@dtEDWEndDate DateTime
	)
AS
/*
*************************************************************************************************
* Database Name: ETL
* Procedure Name: Procede.usp_Get_InwardPremium_Data_DRAGON
* Description: Gets the EDW Data for Inward Premiums
* Input Parameters:	@dtEDWStartDate,@dtEDWEndDate
* Output Parameters: None. Returns a Data Resultset

Execution:
	Exec Procede.usp_Get_InwardPremium_Data_DRAGON,'01-Mar-2010','31-Mar-2010'
	
* Version History:
* -----------------------------------------------------------------------------------------------------------
* Date		Name				Version			Comments
* -----------------------------------------------------------------------------------------------------------
* 08/04/17	MAS			1.00			Initial Script  -  separated from Procede.usp_Get_InwardPremium_Data
  02/21/2020 VIKCO Portfolio Transfer -  [UDF_1_Financial_Type] Update
  08/12/2021 REmove FFWW PREMIUM TAXES
  12/23 2022 include allocations for ACO premium correction transaction
  01/14/2023 Convert Cyber XOL treaty to  new EP process
  11/26/2024 Performance fix for Allocations
  11/11/2025 Chnages to make Allocation run weekly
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
	SELECT 	 @strAccPeriod = Convert(Varchar(4),YEAR(DateAdd( dd , 0, [AccountingPeriodEndDate]))) + '/' + Right('0' + Convert(Varchar(2),MONTH(DateAdd( dd , 0, [AccountingPeriodEndDate]))),2)		
	--SELECT 	@strAccPeriod = Convert(Varchar(4),YEAR([AccountingPeriodEndDate])) + '/' + Right('0' + Convert(Varchar(2),MONTH([AccountingPeriodEndDate])),2)		
	FROM CTE WHERE RowNumb=1

	/* Adding as a part of handling to filter out month earlyclose allocation insertions */
DECLARE @dtAllocStartDate DateTime 
SET @dtAllocStartDate = @dtEDWStartDate

IF EXISTS (
    SELECT 1 
    FROM Insight.dbo.accounting_periods 
    WHERE CAST(accounting_period_close_date AS DATE) = DATEADD(DAY, -1, @dtEDWStartDate)
)
BEGIN
    SET @dtAllocStartDate = DATEADD(DAY, 1, @dtEDWStartDate);
END

/* Adding as a part of handling to get the Nov and Dec month earlyclose Premium insertions */
DECLARE @dtPremEndDate DateTime
SET @dtPremEndDate = @dtEDWEndDate

IF EXISTS (
    SELECT 1 
    FROM Insight.dbo.accounting_periods 
    WHERE CAST(accounting_period_close_date AS DATE) =  @dtEDWEndDate
)
BEGIN
    SET @dtPremEndDate = EOMONTH(@dtEDWEndDate);
END
	
BEGIN TRY
	BEGIN TRANSACTION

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

					--Drop the Temporary Table if it already exists.
					IF  EXISTS 
						(Select Name from tempdb.dbo.sysobjects where ID = Object_ID('tempdb..#DRAGON_REG_PREM_AND_ALLO') AND Type = 'U') 
					BEGIN
						DROP TABLE #DRAGON_REG_PREM_AND_ALLO
					END
				
					--Drop the Temporary Table if it already exists.
					IF  EXISTS 
						(Select Name from tempdb.dbo.sysobjects where ID = Object_ID('tempdb..#DRAGON_AWW_ALLO') AND Type = 'U') 
					BEGIN
						DROP TABLE #DRAGON_AWW_ALLO
					END				
									
							--Drop the Temporary Table if it already exists.
					IF  EXISTS 
						(Select Name from tempdb.dbo.sysobjects where ID = Object_ID('tempdb..#PALL') AND Type = 'U') 
					BEGIN
						DROP TABLE #PALL
					END				
					
					--allocations temp table 11/26/2024
					SELECT  POLICY_NUMBER + '/' + CASE LEN(POLICY_SUBID) WHEN 7 THEN POLICY_SUBID ELSE RIGHT('000000' + POLICY_SUBID,6) END as plcy_nbr,*
					into #PALL
					from SRC_DRW_DB.DBO.V_EDW_PREMIUM_ALLOCATIONS_FULL
					where CREATION_DATE >=@dtAllocStartDate And CREATION_DATE < DateAdd(DD,1,@dtEDWEndDate) --11/11/2025 changed from accounting period to create date
					AND FORMAT(ACCOUNTING_PERIOD,'yyyy/MM')=@strAccPeriod; --24/11/2025 Added filter for accounting period also
					
					CREATE NONCLUSTERED INDEX ix_pall ON #PALL (plcy_nbr,POLICY_ACCOUNT_STATE);
					
					
					--Create a Temporary Table which will hold the Dragon EDW data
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
														Where JoinMonth is NOT NULL AND GC.ISOCode <> 'USD'
														and GC.JoinMonth <= @strAccPeriod
					)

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
							--,Convert(Numeric(8,0),Convert(Varchar(15),STG_TRAN.POLICY_TRX_PROCESS_DATE,112)) Direct_Entry_Date
							--,Convert(Numeric(6,0),Replace(Convert(Varchar(15),STG_TRAN.POLICY_TRX_PROCESS_DATE,108),':','')) Direct_Entry_Time
							,Convert(Numeric(8,0),Convert(Varchar(15),isNULL(SQ.MonthStartDate,STG_TRAN.POLICY_TRX_PROCESS_DATE),112)) Direct_Entry_Date
							,Convert(Numeric(6,0),Replace(Convert(Varchar(15),isNULL(SQ.MonthStartDate,STG_TRAN.POLICY_TRX_PROCESS_DATE),108),':','')) Direct_Entry_Time

							,MTT.TXN_TYPE_CD Trasaction_Type_Code
							,RDU.PREMIUM Amount
							,ORGCUR.ORIG_CURR_CD Currency_Code
							,Convert(Varchar(10),'DRAGON') Transaction_Source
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
							,Convert(Varchar(5),
							CASE ISNULL(RDU.FairFax_Worldwide,'0')
								WHEN '0' THEN --Not FairFax_Worldwide policy
									ATP.DR_PUBLICFLAG
								ELSE -- FFWW policy
									CASE TXN_TYPE_CD
									 WHEN 'RET' THEN 'SRP' ELSE 'SWP' 
									END
							END) UDF_1_Financial_Type
							,Convert(Varchar(30),ATB.TXN_BRCH_CD) EDW_Profit_Center_Code
							,Convert(Varchar(5),
								CASE ISNULL(RDU.FairFax_Worldwide,'0')
								WHEN '0' THEN --Not FairFax_Worldwide policy
									Case
									When ATP.AwwFlag = 'Y' Then ATP.MasterAffiliateFlag
									Else ''
									End
								ELSE -- FFWW policy
									'FFWW' + LEFT(RDU.FairFax_Worldwide,1)
								END							
							) as UDF_15_Master_Indicator	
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
								Convert(Varchar(100),UPPER(ATP.DR_SUBPROGRAM)) as EDW_Other_Indicator,
								Convert(Numeric(8,0),Convert(Varchar(8),Case 
								When Year(MPD.Exp__1) > 2099 Then Convert(Numeric(8,0),'2099' + SUBSTRING(Convert(Varchar(15),MPD.Exp__1,112),5,4))
								Else Convert(Numeric(8,0),Convert(Varchar(15),MPD.Exp__1,112))
																	End) ) Inward_Risk_ExpDate								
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
								--Left Outer Join EDW_PREPROD.dbo.MAP_TIME MT_TD -- GEt Entry Date
								--	ON RDU.ENTRY_DATE_DAY__OID=MT_TD.BE_ID 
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
							Left Outer Join
								(
									select * from FX_CTE where RowNumb = 1
								) SQ
							on SQ.Currency_Code = ORGCUR.ORIG_CURR_CD And RDU.FINANCIALS_EXCHANGE_RATE = SQ.ExchangeRate

																															
						Where
							MT.K2PERIOD_OF_TIME>=@dtEDWStartDate And MT.K2PERIOD_OF_TIME<=@dtPremEndDate -- 05-May-2011 : Changed the Date Filter from MT_TD. to MT.
							And PSD.END_DATE = '12/31/9999'
							And isNull(RDU.PREMIUM,0) != 0
							And ATB.END_DATE = '12/31/9999'
							And ATL.END_DATE = '12/31/9999'
							And isNull(RDU.PREMIUMUSD,0) = STG_TRAN.PREMAMT
							--And 
							--Convert(Varchar(50),REPLACE(SubString(RDU.TRANSACTION_REFERENCE,1,Len(RDU.TRANSACTION_REFERENCE)-1),'DT' + RTRIM(RDU.TRANS_REF2),'')) =
							--REPLACE(STG_TRAN.COVERAGE,'&','') Collate Latin1_General_CI_AI
							And RDU.COVERAGE = STG_TRAN.COVERAGE Collate SQL_Latin1_General_CP1_CI_AS
								
							AND STG_TRAN.DARWIN_TRX_ID is NOT NULL
							AND RDU.DIRECT_MSTR_PLCY_OID Like 'D%' 
							AND MPD.policy_source ='Dragon' 
							AND RDU.source_key = 3
			    
					--FFWW PREMIUM TAXES
						--UNION ALL
						--						Select 
						--	Convert(Varchar(50),RDU.AUDIT_NBR) Business_Object_ID
						--	,STG_TRAN.CARRIER_ABBREV Inward_Risk_Corp_ID
						--	,Convert(Varchar(24),MPD.PLCY_NBR) As Inward_Risk_ID
						--	,Convert(Numeric(4,0),Year(STG_TRAN.POLICY_EFF_DATE)) Inward_Risk_UW_Year
						--	,Convert(Numeric(8,0),Convert(Varchar(15),STG_TRAN.POLICY_EFF_DATE,112)) Inward_Risk_EffectiveDate				
						--	,Convert(Numeric(6,0),0) Inward_Risk_EffectiveTime
						--	,Convert(Varchar(50),RDU.TXN_PROD_DEPT_CD) Product_Line_Code -- Updated from PROD_DEPT_CD to PLCY_PROD_DEPT_CD to match with Prod Line Hry Query
						--	,Convert(Varchar(50),isNull(RTrim(ATL.TRANSACTION_LINE_OF_BUSIN),'NOMAP')) Coverage_Line_Code
						--	--THIS APPLIES ONLY TO DRAGON PREMIUM TRANSACTIONS
						--	--,Convert(Varchar(50),isNull(Case
						--	--	When RDU.DIRECT_MSTR_PLCY_OID Like 'd%' Then
						--	--		Convert(Varchar(50),ETL.[dbo].[fn_Remove_Numbers] (SubString(RDU.TRANSACTION_REFERENCE,3,Len(RDU.TRANSACTION_REFERENCE))))
						--	--	Else NULL
						--	--End,'NOMAP')) Coverage_Sub_Line_Code
						
						--	,Convert(Varchar(50),isNull(
						--			UPPER(CASE RDU.COVERAGE Collate SQL_Latin1_General_CP1_CI_AS
						--				WHEN 'D&O' THEN  'DO'
						--				WHEN 'E&O' THEN  'EO'
						--				WHEN 'K&R' THEN  'KR'
						--				WHEN '1STPARTY' THEN   'STPARTY'
						--				WHEN 'M&A' THEN  'MA'
						--				WHEN  'E&OPOLICEO' THEN 'EOPOLICEO'
						--				WHEN  'E&OPUBOFF' THEN 'EOPUBOFF'
						--				WHEN  'E&OPOLICEC' THEN 'EOPOLICEC'
						--			ELSE  RDU.COVERAGE Collate SQL_Latin1_General_CP1_CI_AS
						--			END),'NOMAP')
						--	) Coverage_Sub_Line_Code				
						--	,Convert(Numeric(4,0),Year(STG_TRAN.POLICY_TRX_BOOKING_DATE)) Booking_Period_Year
						--	,Convert(Numeric(2,0),
						--	CASE
						--		When Year(STG_TRAN.POLICY_TRX_BOOKING_DATE) >= 2010 THEN
						--				Replicate('0',2-len(Month(STG_TRAN.POLICY_TRX_BOOKING_DATE))) + Convert(Varchar(2),Month(STG_TRAN.POLICY_TRX_BOOKING_DATE))
						--		Else
						--			CASE
						--				WHEN Month(STG_TRAN.POLICY_TRX_BOOKING_DATE) IN (1,2,3) Then '03'
						--				WHEN Month(STG_TRAN.POLICY_TRX_BOOKING_DATE) IN (4,5,6) Then '06'
						--				WHEN Month(STG_TRAN.POLICY_TRX_BOOKING_DATE) IN (7,8,9) Then '09'
						--				WHEN Month(STG_TRAN.POLICY_TRX_BOOKING_DATE) IN (10,11,12) Then '12'
						--			END
						--	End) Booking_Period_Period_Month
						--	,Convert(Numeric(2,0),Replicate('0',2-len(Month(STG_TRAN.POLICY_TRX_BOOKING_DATE))) + Convert(Varchar(2),Month(STG_TRAN.POLICY_TRX_BOOKING_DATE))) Orig_Booking_Period_Month
						--	,STG_TRAN.POLICY_TRX_PROCESS_DATE DirectEntryDate
						--	--,Convert(Numeric(8,0),Convert(Varchar(15),STG_TRAN.POLICY_TRX_PROCESS_DATE,112)) Direct_Entry_Date
						--	--,Convert(Numeric(6,0),Replace(Convert(Varchar(15),STG_TRAN.POLICY_TRX_PROCESS_DATE,108),':','')) Direct_Entry_Time
						--	,Convert(Numeric(8,0),Convert(Varchar(15),isNULL(SQ.MonthStartDate,STG_TRAN.POLICY_TRX_PROCESS_DATE),112)) Direct_Entry_Date
						--	,Convert(Numeric(6,0),Replace(Convert(Varchar(15),isNULL(SQ.MonthStartDate,STG_TRAN.POLICY_TRX_PROCESS_DATE),108),':','')) Direct_Entry_Time

						--	,MTT.TXN_TYPE_CD Trasaction_Type_Code
						--	,RDU.PREMIUM_TAX Amount
						--	,ORGCUR.ORIG_CURR_CD Currency_Code
						--	,Convert(Varchar(10),'DRAGON') Transaction_Source
						--	,Convert(Numeric(8,0),Convert(Varchar(15),STG_TRAN.POLICY_TRX_EFF_DATE,112)) Accounting_Period_Start_Date
						--	,Convert(Numeric(6,0),Replace(Convert(Varchar(15),0,108),':','')) Accounting_Period_Start_Time
						--	,Convert(Numeric(8,0),
						--	Case -- If the Year is greater than 2099, set the year to 2099 as Procede has a upper limit of 2099
						--			When Year(STG_TRAN.Policy_Earnings_End_Date) > 2099 Then Convert(Numeric(8,0),'2099' + SUBSTRING(Convert(Varchar(15),STG_TRAN.Policy_Earnings_End_Date,112),5,4))
						--			Else Convert(Numeric(8,0),Convert(Varchar(15),STG_TRAN.Policy_Earnings_End_Date,112))
						--	End) Accounting_Period_End_Date
						--	,Convert(Numeric(6,0),Replace(Convert(Varchar(15),0,108),':','')) Accounting_Period_End_Time
						--	,MPD.MSTR_PLCY_CD
						--	,MPD.RISK_LOC_ST_NAME Risk_Location_State
						--	,MPD.RISK_LOC_ST_CD Risk_Location_State_Code
						--	,UPPER(MPD.ASSRD_ST) ASSRD_ST
						--	,Convert(Varchar(5),'0') UDF_2_Layer_No
						--	,1 UseFlag
						--	,Convert(Varchar(10),RDU.DARWIN_TRX_ID) UDF_21_TransactionID
						--	,Convert(Varchar(255),ATP.SUBTREATYALLOC) EDW_UDF_6_Treaty_Alloc
						--	,Convert(Varchar(5),
						--		Case
						--			When UPPER(ATP.CONSTRUCTION) = 'YES' Then 'Yes'
						--			Else 'No'
						--		End
						--		) UDF_12_ConstructionInd			
						--	,PSD.OCC_LIMIT  Inward_Risk_Limit_Amount	
						--	,Convert(Varchar(100),RTRIM(RDU.REINSDESIGNATIONCODE1)) EDW_ReInsuranceDesig
						--	,Convert(Varchar(100),RTRIM(RDU.REINSDESIGNATIONCODE2)) EDW_ReInsuranceDesig2		
						--	--,Convert(Varchar(5),ATP.DR_PUBLICFLAG) UDF_1_Financial_Type
						--	,Convert(Varchar(5),'SPT') UDF_1_Financial_Type
						--	,Convert(Varchar(30),ATB.TXN_BRCH_CD) EDW_Profit_Center_Code
						--	,Convert(Varchar(5),'FFWW' + LEFT(RDU.FairFax_Worldwide,1)) as UDF_15_Master_Indicator	
						--	,Convert(Varchar(30),
						--		Case
						--			When ATP.AwwFlag = 'Y' Then
						--			--AWW Policy
						--				Case 
						--					When ATP.MasterAffiliateFlag = 'M' Then ATB.TXN_BRCH_CD
						--					When ATP.MasterAffiliateFlag = 'A' Then APAE.Affiliate_Branch_CD
						--					When ATP.MasterAffiliateFlag = 'S' Then APAE.Affiliate_Branch_CD
						--				End
						--		Else
						--			--Not AWW Policy, continue to send Assumed/Direct Flag
						--			ATB.TXN_BRCH_CD
						--		END) as EDW_Affiliate_Branch,
						--		Convert(Varchar(100),UPPER(ATP.PGM_PROGRAM_MANAGER)) as EDW_Program_Indicator,
						--		Convert(Varchar(100),UPPER(ATP.DR_SUBPROGRAM)) as EDW_Other_Indicator,
						--		Convert(Numeric(8,0),Convert(Varchar(8),Case 
						--		When Year(MPD.Exp__1) > 2099 Then Convert(Numeric(8,0),'2099' + SUBSTRING(Convert(Varchar(15),MPD.Exp__1,112),5,4))
						--		Else Convert(Numeric(8,0),Convert(Varchar(15),MPD.Exp__1,112))
						--											End) ) Inward_Risk_ExpDate								
						--	From EDW_PREPROD.dbo.MAP_POLICY_DIRECT MPD
						--		Left Outer Join EDW_PREPROD.WHSUSR.RS_DIRECT_UNDERWRITING RDU -- Get Premium Transactions
						--			on RDU.DIRECT_MSTR_PLCY_OID = MPD.BE_ID
						--		Left Outer Join EDW_PREPROD.dbo.MAP_TIME MT -- GEt Accounting Dates
						--			on MT.BE_ID = RDU.ACCOUNTING_DAY__OID
						--		Left Outer Join EDW_PREPROD.dbo.ATT_PLCY_SECT_DET_EDW PSD -- Get Occurance Limit
						--			on PSD.BE_ID = MPD.PLCY_SECT_DET 
						--		lEFT OUTER JOIN EDW_PREPROD.dbo.MAP_ORIGINAL_CURRENCY ORGCUR -- Get Original Currency
						--			on ORGCUR.BE_ID = RDU.ORIG_ORIG_CURR_OID
						--		Left Outer Join EDW_PREPROD.dbo.MAP_TRANSACTION_TYPE_EDW MTT -- Get Transaction Type
						--			on MTT.BE_ID = RDU.TXN_TYPE_OID
						--		--Left Outer Join EDW_PREPROD.dbo.MAP_TIME MT_TD -- GEt Entry Date
						--		--	ON RDU.ENTRY_DATE_DAY__OID=MT_TD.BE_ID 
						--		Left Outer Join [SRC_DRW_DB].[dbo].V_EDW_TRANSACTIONS_FULL_WITH_CDC STG_TRAN -- Get Transaction Level Effective Dates
						--			on STG_TRAN.DARWIN_TRX_ID = RTRIM(RDU.TRANS_REF2) Collate Latin1_General_CI_AI
						--		Left Outer Join EDW_PREPROD.DBO.ATT_PLCY_EDW ATP -- Get ReInsurance Designation
						--			ON ATP.MSTR_PLCY_CD = MPD.MSTR_PLCY_CD
						--	Left Outer Join EDW_PREPROD.dbo.ATT_TXN_BRCH ATB
						--		on ATB.BE_ID	= RDU.TXN_BRCH_OID	
						--	--AWW Table
						--		Left Outer Join EDW_PREPROD.dbo.ATT_PLCY_AFFILIATE_EDW APAE
						--			on APAE.PLCY_NBR = ATP.PLCY_NBR Collate Latin1_General_CI_AI
						--	Left Outer Join EDW_PREPROD.dbo.MAP_TRANSACTION_LOB_EDW ATL
						--			on ATL.BE_ID 	= RDU.TRANSACTION_LOB_OID
						--	Left Outer Join
						--		(
						--			select * from FX_CTE where RowNumb = 1
						--		) SQ
						--	on SQ.Currency_Code = ORGCUR.ORIG_CURR_CD And RDU.FINANCIALS_EXCHANGE_RATE = SQ.ExchangeRate

																															
						--Where
						--	MT.K2PERIOD_OF_TIME>=@dtEDWStartDate And MT.K2PERIOD_OF_TIME<=@dtEDWEndDate -- 05-May-2011 : Changed the Date Filter from MT_TD. to MT.
						--	And PSD.END_DATE = '12/31/9999'
						--	And isNull(RDU.PREMIUM,0) != 0 AND  isNull(RDU.PREMIUM_TAX,0) != 0
						--	And ATB.END_DATE = '12/31/9999'
						--	And ATL.END_DATE = '12/31/9999'
						--	--And isNull(RDU.PREMIUMUSD,0) = STG_TRAN.PREMAMT
						--	And RDU.COVERAGE = STG_TRAN.COVERAGE Collate SQL_Latin1_General_CP1_CI_AS
						--	AND STG_TRAN.DARWIN_TRX_ID is NOT NULL
						--	AND RDU.DIRECT_MSTR_PLCY_OID Like 'D%'
						--	AND RDU.FairFax_Worldwide IS NOT NULL
						--	AND LEFT(ISNULL(RDU.FairFax_Worldwide,'0'),1)='S'
							
									    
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
						WHERE CREATION_DATE >=@dtAllocStartDate And CREATION_DATE < DateAdd(DD,1,@dtEDWEndDate) --11/11/2025 changed from accounting period to create date
						AND FORMAT(ACCOUNTING_PERIOD,'yyyy/MM')=@strAccPeriod --24/11/2025 Added filter for accounting period also

					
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
						Business_Object_ID + '_' +  UDF_2_Layer_No Collate Database_Default Business_Object_ID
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
						,'Direct' DataSrc
						,UDF_21_TransactionID Collate Database_Default UDF_21_TransactionID --- Needs to be Fixed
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
						,Inward_Risk_ExpDate
					--10-Feb-2011 : As per Discussion with Tom/Carolyn, we need to send from EDW irrespective of if we have Allocations or NOT
					--Remove the Where condition as we send Everything from EDW.
					INTO #DRAGON_REG_PREM_AND_ALLO
					From #DRAGON_EDW_DATA DED --Where UseFlag = 1 -- 227614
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
						--Use 'CAD' for First Nations
						,CASE When DLA.TREATYNAME Like '%First Nations Property%'  THEN 'CAD' ELSE 'USD' END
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
						,DLA.UDF_21_TransactionID Collate Database_Default UDF_21_TransactionID --- Needs to be Fixed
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
						,Inward_Risk_ExpDate
					From #DRAGON_EDW_DATA DED
						Inner Join #DRAGON_LAYER_ALLOCATION DLA 
							ON DLA.AUDIT_NBR = DED.Business_Object_ID Collate Latin1_General_CI_AI
					UNION ALL
					--Get all the Data from Allocations where there is NO Data in EDW.
					Select DISTINCT
						Convert(Varchar(50),'DT' + PALL.DARWIN_TRX_ID + Upper(Replace(PALL.COVERAGE_CODE,'&','')) + '1') 
							+ '_' + Convert(Varchar(25),REINSDATA_ID) + '_' +
							Convert(Varchar(2),Case
							When PALL.TREATY_ID = 10 Then 9
							When PALL.TREATY_ID = 12 And PALL.LAYER_NUMBER = 3 Then 10
							When PALL.TREATY_ID = 13 And PALL.LAYER_NUMBER = 3 Then 10
							When PALL.TREATY_ID = 19 And PALL.LAYER_NUMBER = 4 Then 10			
							When PALL.TREATYNAME Like '%Auto Carve Out%' And PALL.LAYER_NUMBER = 1 Then 7
							When PALL.TREATYNAME Like '%Auto Carve Out%' And PALL.LAYER_NUMBER = 2 Then 8
							Else PALL.LAYER_NUMBER 
						End) Collate Database_Default
						Business_Object_ID
						,STG_TRAN.CARRIER_ABBREV Collate Database_Default Inward_Risk_Corp_ID
						,Convert(Varchar(24),MPD.PLCY_NBR) As Inward_Risk_ID
						,Convert(Numeric(4,0),Year(STG_TRAN.POLICY_EFF_DATE)) Inward_Risk_UW_Year
						,Convert(Numeric(8,0),Convert(Varchar(15),STG_TRAN.POLICY_EFF_DATE,112)) Inward_Risk_EffectiveDate				
						,Convert(Numeric(6,0),0) Inward_Risk_EffectiveTime
						,Convert(Varchar(50),STG_TRAN.AWLOBCODE) Collate Database_Default Product_Line_Code -- Updated from PROD_DEPT_CD to PLCY_PROD_DEPT_CD to match with Prod Line Hry Query
						,Convert(Varchar(50),isNull(RTrim(STG_TRAN.EDWLOBCODE),'NOMAP')) Collate Database_Default Coverage_Line_Code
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
						--Use 'CAD' for First Nations
						,CASE When PALL.TREATYNAME Like '%First Nations Property%'  THEN 'CAD' ELSE 'USD' END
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
						,'Direct' DataSrc
						,Convert(Varchar(10),Convert(Varchar(50),PALL.DARWIN_TRX_ID)) Collate Database_Default UDF_21_TransactionID
						,Convert(Varchar(255),ATP.SUBTREATYALLOC) EDW_UDF_6_Treaty_Alloc
						,Convert(Varchar(5),
								Case
									When UPPER(ATP.CONSTRUCTION) = 'YES' Then 'Yes'
									Else 'No'
								End
								) UDF_12_ConstructionInd	
						,PSD.OCC_LIMIT  Inward_Risk_Limit_Amount 		
						--,Convert(Varchar(100),ATP.FACULTATIVE_REINSURANCE) EDW_ReInsuranceDesig
						--,Convert(Varchar(100),ATP.FACULTATIVE_REINSURANCE2) EDW_ReInsuranceDesig2	
						,Convert(Varchar(100),STG_TRAN.REINSURANCE_DESIGNATION) Collate Latin1_General_CI_AI EDW_ReInsuranceDesig
						,Convert(Varchar(100),STG_TRAN.REINSURANCE_DESIGNATION_2) Collate Latin1_General_CI_AI EDW_ReInsuranceDesig2	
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
								Convert(Varchar(100),UPPER(ATP.DR_SUBPROGRAM)) as EDW_Other_Indicator,
								Convert(Numeric(8,0),Convert(Varchar(8),Case -- If the Year is greater than 2099, set the year to 2099 as Procede has a upper limit of 2099
								When Year(MPD.Exp__1) > 2099 Then Convert(Numeric(8,0),'2099' + SUBSTRING(Convert(Varchar(15),MPD.Exp__1,112),5,4))
								Else Convert(Numeric(8,0),Convert(Varchar(15),MPD.Exp__1,112))
								End) )			Inward_Risk_ExpDate														
				From EDW_PREPROD.dbo.MAP_POLICY_DIRECT MPD
						--	Left Outer Join SRC_DRW_DB.DBO.V_EDW_PREMIUM_ALLOCATIONS_FULL PALL -- Join to Allocations even if no data in EDW.
						Left Outer Join #PALL PALL -- Join to Allocations even if no data in EDW.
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
				Where PSD.BE_ID != '$NOOID'
						--Picked up the below Condition from Monthly Proc -- 10-Feb-2011
						--And Upper(Replace(COVERAGE_CODE,'&','')) = Convert(Varchar(50),isNull(STG_TRAN.COVERAGE,isNUll(PALL.COVERAGE_CODE,'NOMAP')))
						--Commented the above code and put in the below on 21-NOV-2011 after reconcilation of 2010 identified an issue for E&O and D&O
						And Upper(COVERAGE_CODE) = Convert(Varchar(50),isNull(STG_TRAN.COVERAGE,isNUll(PALL.COVERAGE_CODE,'NOMAP')))
						And PALL.CREATION_DATE >=@dtAllocStartDate And PALL.CREATION_DATE < DateAdd(DD,1,@dtEDWEndDate) --11/11/2025 changed from accounting period to create date
						AND FORMAT(PALL.ACCOUNTING_PERIOD,'yyyy/MM')=@strAccPeriod --24/11/2025 Added filter for accounting period also
				
				
					--INLAND MARINE - Portfolio Transfer UPDATE
					UPDATE #DRAGON_REG_PREM_AND_ALLO
					SET UDF_1_Financial_Type = 'IM PT' 
					WHERE Product_Line_Code = 'IM'
					and Coverage_Line_Code ='IMBLRS'
					and UDF_2_Layer_No = 0
					and Inward_Risk_EffectiveDate < '20160901' AND Inward_Risk_ExpDate > '20160901'

					--02212020 VIKCO Portfolio Transfer -  [UDF_1_Financial_Type] Update
					UPDATE TRX
					SET [UDF_1_Financial_Type] = [USR01]
					FROM #DRAGON_REG_PREM_AND_ALLO TRX
					JOIN [ETL].[Procede].[AsiaFire_Policy_List] ON Inward_Risk_ID collate SQL_Latin1_General_CP1_CI_AS  = [InwardRiskID]

				
					--Pick up any AWW or Water and Wine Allocations from new Allocation Table being developed by Tom P -- 26-Dec-2013
					Select 
							Convert(Varchar(50),'DT' + Convert(Varchar(25),ALLO.DARWIN_TRX_ID) + Upper(Replace(ALLO.COVERAGE,'&','')) + '1') + Convert(Varchar(10),ALLOCATED_PREM_ID) + '_' + Convert(Varchar(2),ALLO.LAYER_NUMBER) Collate Latin1_General_CI_AI Business_Object_ID
							,ALLO.TRANSACTION_INSURER_CODE Collate Database_Default Inward_Risk_Corp_ID
							,Convert(Varchar(24),MPD.PLCY_NBR) As Inward_Risk_ID
							,Convert(Numeric(4,0),Year(allo.policyeffdate)) Inward_Risk_UW_Year
							,Convert(Numeric(8,0),Convert(Varchar(15),allo.policyeffdate,112)) Inward_Risk_EffectiveDate				
							,Convert(Numeric(6,0),0) Inward_Risk_EffectiveTime
							,Convert(Varchar(50),allo.TXN_PROD_DEPT_CD) Collate Database_Default Product_Line_Code -- Updated from PROD_DEPT_CD to PLCY_PROD_DEPT_CD to match with Prod Line Hry Query
							,Convert(Varchar(50),isNull(RTrim(ALLO.TRANSACTION_LINE_OF_BUSIN),'NOMAP')) Collate Database_Default Coverage_Line_Code
							,Convert(Varchar(50),isNull(
									UPPER(CASE allo.COVERAGE Collate SQL_Latin1_General_CP1_CI_AS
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
							,Convert(Numeric(4,0),SUBSTRING(ALLO.accountingperiod,1,4)) Booking_Period_Year
							,Convert(Numeric(2,0),SUBSTRING(ALLO.accountingperiod,6,2)) Booking_Period_Period_Month
							,Convert(Numeric(2,0),SUBSTRING(ALLO.accountingperiod,6,2)) Orig_Booking_Period_Month
							,MT_TD.K2PERIOD_OF_TIME DirectEntryDate
							,Convert(Numeric(8,0),Convert(Varchar(15),MT_TD.K2PERIOD_OF_TIME,112)) Direct_Entry_Date
							,Convert(Numeric(6,0),Replace(Convert(Varchar(15),MT_TD.K2PERIOD_OF_TIME,108),':','')) Direct_Entry_Time
							,MTT.TXN_TYPE_CD Trasaction_Type_Code
							,ALLO.layer_premium_orig Amount
							,ORGCUR.ORIG_CURR_CD Currency_Code
							,Convert(Varchar(10),'DRAGON') Transaction_Source
							,Convert(Numeric(8,0),Convert(Varchar(15),allo.policyeffdate,112)) Accounting_Period_Start_Date
							,Convert(Numeric(6,0),Replace(Convert(Varchar(15),0,108),':','')) Accounting_Period_Start_Time
							,Convert(Numeric(8,0),
							Case -- If the Year is greater than 2099, set the year to 2099 as Procede has a upper limit of 2099
									When Year(allo.policyexpdate) > 2099 Then Convert(Numeric(8,0),'2099' + SUBSTRING(Convert(Varchar(15),allo.policyexpdate,112),5,4))
									Else Convert(Numeric(8,0),Convert(Varchar(15),allo.policyexpdate,112))
							End) Accounting_Period_End_Date
							,Convert(Numeric(6,0),Replace(Convert(Varchar(15),0,108),':','')) Accounting_Period_End_Time
							,MPD.MSTR_PLCY_CD
							,MPD.RISK_LOC_ST_NAME Risk_Location_State
							,MPD.RISK_LOC_ST_CD Risk_Location_State_Code
							,UPPER(MPD.ASSRD_ST) ASSRD_ST
							--,Convert(Varchar(5),allo.layer_number) UDF_2_Layer_No 07/18 
							,Convert(Varchar(5), 
								Case 
								WHEN allo.TREATY_NAME ='17 NA PROPERTY XOL' and allo.layer_number =2 then 4
								WHEN allo.TREATY_NAME ='17 NA PROPERTY XOL' and allo.layer_number =3 then 5
								WHEN allo.TREATY_NAME ='18 NA PROPERTY XOL' and allo.layer_number =2 then 4
								WHEN allo.TREATY_NAME ='18 NA PROPERTY XOL' and allo.layer_number =3 then 5
								Else allo.layer_number END ) UDF_2_Layer_No
							,1 UseFlag
							,4 DRW_Stg
							,'AWWALL' Collate Database_Default DataSrc						
							,Convert(Varchar(10),RDU.DARWIN_TRX_ID) Collate Latin1_General_CI_AI UDF_21_TransactionID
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
					INTO #DRAGON_AWW_ALLO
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
							--AWW Table
								Left Outer Join EDW_PREPROD.dbo.ATT_PLCY_AFFILIATE_EDW APAE
									on APAE.PLCY_NBR = ATP.PLCY_NBR Collate Latin1_General_CI_AI
							INNER Join [EDW_PREPROD].[dbo].[V_PREMIUM_ALLOCATIONS_FULL] ALLO
								on 'DT' + Convert(Varchar(25),ALLO.DARWIN_TRX_ID) + Upper(Replace(ALLO.COVERAGE,'&','')) + '1'	= RDU.AUDIT_NBR														
						Where
							allo.accountingperiod = @strAccPeriod --Commented as part of the change to make the allocation process weekly
							AND allo.creation_date >= @dtAllocStartDate
							AND allo.creation_date < DateAdd(DD,1,@dtEDWEndDate) --11/11/2025 changed from accounting period to create date
							And PSD.END_DATE = '12/31/9999'
							--include allocations for ACO premium correction transaction
							--And isNull(RDU.PREMIUM,0) != 0
							And ATB.END_DATE = '12/31/9999'						
							AND RDU.DIRECT_MSTR_PLCY_OID Like 'D%' 
							AND MPD.policy_source ='Dragon' 
							AND RDU.source_key = 3 				
			
				
				
					--Finally Select from Temp Table
					Select 
							Business_Object_ID Collate Database_Default
							,Inward_Risk_Corp_ID
							,Inward_Risk_ID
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
							,DRW_Stg
							,DataSrc						
							,UDF_21_TransactionID  Collate Database_Default
							,EDW_UDF_6_Treaty_Alloc
							,UDF_12_ConstructionInd			
							,Inward_Risk_Limit_Amount	
							,EDW_ReInsuranceDesig
							,EDW_ReInsuranceDesig2		
							,UDF_1_Financial_Type
							,EDW_Profit_Center_Code
							,UDF_15_Master_Indicator		
							,EDW_Affiliate_Branch
							,EDW_Program_Indicator
							,EDW_Other_Indicator						
					From #DRAGON_REG_PREM_AND_ALLO
					UNION ALL
					Select 
						Business_Object_ID Collate Database_Default
							,Inward_Risk_Corp_ID
							,Inward_Risk_ID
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
							,DRW_Stg
							,DataSrc						
							,UDF_21_TransactionID  Collate Database_Default
							,EDW_UDF_6_Treaty_Alloc
							,UDF_12_ConstructionInd			
							,Inward_Risk_Limit_Amount	
							,EDW_ReInsuranceDesig
							,EDW_ReInsuranceDesig2		
							,UDF_1_Financial_Type
							,EDW_Profit_Center_Code
							,UDF_15_Master_Indicator		
							,EDW_Affiliate_Branch
							,EDW_Program_Indicator
							,EDW_Other_Indicator						
					From #DRAGON_AWW_ALLO
					--INLAND MARINE 
					UNION ALL
					Select 
							Business_Object_ID Collate Database_Default +'_98' 
							,Inward_Risk_Corp_ID
							,Inward_Risk_ID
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
							,Amount *(-1)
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
							,98 as UDF_2_Layer_No
							,UseFlag
							,DRW_Stg
							,DataSrc						
							,UDF_21_TransactionID  Collate Database_Default
							,EDW_UDF_6_Treaty_Alloc
							,UDF_12_ConstructionInd			
							,Inward_Risk_Limit_Amount	
							,EDW_ReInsuranceDesig
							,EDW_ReInsuranceDesig2		
							,UDF_1_Financial_Type
							,EDW_Profit_Center_Code
							,UDF_15_Master_Indicator		
							,EDW_Affiliate_Branch
							,EDW_Program_Indicator
							,EDW_Other_Indicator						
					From #DRAGON_REG_PREM_AND_ALLO
					where Product_Line_Code = 'IM'
					and Coverage_Line_Code ='IMBLRS'
					and UDF_2_Layer_No <> 0
					and Inward_Risk_EffectiveDate > '20160831'
					--INLAND MARINE - Portfolio Transfer
					UNION ALL
					Select 
							Business_Object_ID Collate Database_Default +'_98' 
							,Inward_Risk_Corp_ID
							,Inward_Risk_ID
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
							,Amount *(-1)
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
							,98 as UDF_2_Layer_No
							,UseFlag
							,DRW_Stg
							,DataSrc						
							,UDF_21_TransactionID  Collate Database_Default
							,EDW_UDF_6_Treaty_Alloc
							,UDF_12_ConstructionInd			
							,Inward_Risk_Limit_Amount	
							,EDW_ReInsuranceDesig
							,EDW_ReInsuranceDesig2		
							,'IM PT' as UDF_1_Financial_Type
							,EDW_Profit_Center_Code
							,UDF_15_Master_Indicator		
							,EDW_Affiliate_Branch
							,EDW_Program_Indicator
							,EDW_Other_Indicator						
					From #DRAGON_REG_PREM_AND_ALLO
					where Product_Line_Code = 'IM'
					and Coverage_Line_Code ='IMBLRS'
					and UDF_2_Layer_No <> 0
					and Inward_Risk_EffectiveDate < '20160901' AND Inward_Risk_ExpDate > '20160901'
				
				--INLAND MARINE - from AWW alloactions
				UNION ALL
					Select 
							Business_Object_ID Collate Database_Default +'_98' 
							,Inward_Risk_Corp_ID
							,Inward_Risk_ID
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
							,Amount *(-1)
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
							,98 as UDF_2_Layer_No
							,UseFlag
							,DRW_Stg
							,DataSrc						
							,UDF_21_TransactionID  Collate Database_Default
							,EDW_UDF_6_Treaty_Alloc
							,UDF_12_ConstructionInd			
							,Inward_Risk_Limit_Amount	
							,EDW_ReInsuranceDesig
							,EDW_ReInsuranceDesig2		
							,UDF_1_Financial_Type
							,EDW_Profit_Center_Code
							,UDF_15_Master_Indicator		
							,EDW_Affiliate_Branch
							,EDW_Program_Indicator
							,EDW_Other_Indicator						
					From #DRAGON_AWW_ALLO
					where Product_Line_Code = 'IM'
					and Coverage_Line_Code ='IMBLRS'
					and UDF_2_Layer_No <> 0
					and Inward_Risk_EffectiveDate > '20160831'

				--First Nations (FN) Program 05/06/2022
					UNION ALL
					Select 
							Business_Object_ID Collate Database_Default +'_99' 
							,Inward_Risk_Corp_ID
							,Inward_Risk_ID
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
							,Amount *(-1)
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
							,99 as UDF_2_Layer_No
							,UseFlag
							,DRW_Stg
							,DataSrc						
							,UDF_21_TransactionID  Collate Database_Default
							,EDW_UDF_6_Treaty_Alloc
							,UDF_12_ConstructionInd			
							,Inward_Risk_Limit_Amount	
							,EDW_ReInsuranceDesig
							,EDW_ReInsuranceDesig2		
							,UDF_1_Financial_Type
							,EDW_Profit_Center_Code
							,UDF_15_Master_Indicator		
							,EDW_Affiliate_Branch
							,EDW_Program_Indicator
							,EDW_Other_Indicator						
					From #DRAGON_REG_PREM_AND_ALLO
					where Product_Line_Code = 'P1'
					and UDF_2_Layer_No <> 0
					And EDW_Other_Indicator like 'FIRST NATION%'
					AND Inward_Risk_ExpDate > '20220228'
					AND EDW_Affiliate_Branch ='TORONTO'

					--01/14/2023 Convert Cyber XOL treaty to  new EP process
					
					UNION ALL
					Select 
							Business_Object_ID Collate Database_Default + CASE UDF_2_Layer_No WHEN 2 THEN '_92' WHEN 3 THEN '_93' END 
							,Inward_Risk_Corp_ID
							,Inward_Risk_ID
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
							,Amount *(-1)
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
							,CASE UDF_2_Layer_No WHEN 2 THEN 92 WHEN 3 THEN 93 END
							,UseFlag
							,DRW_Stg
							,DataSrc						
							,UDF_21_TransactionID  Collate Database_Default
							,EDW_UDF_6_Treaty_Alloc
							,UDF_12_ConstructionInd			
							,Inward_Risk_Limit_Amount	
							,EDW_ReInsuranceDesig
							,EDW_ReInsuranceDesig2		
							,UDF_1_Financial_Type
							,EDW_Profit_Center_Code
							,UDF_15_Master_Indicator		
							,EDW_Affiliate_Branch
							,EDW_Program_Indicator
							,EDW_Other_Indicator						
					From #DRAGON_REG_PREM_AND_ALLO
					where Product_Line_Code = 'C2E'
					and Coverage_Line_Code ='C2ECYB'
					and UDF_2_Layer_No <> 0
					AND Accounting_Period_End_Date > '20221231'
					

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