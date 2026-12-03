-- Database: Sandbox
-- Schema: dbo
-- Procedure: usp_Get_InwardPremium_Data_Genius

 
CREATE PROCEDURE [dbo].[usp_Get_InwardPremium_Data_Genius]
(
	@dtEDWStartDate DateTime,
	@dtEDWEndDate DateTime
	)
AS
/*
*************************************************************************************************
* Database Name: ETL
* Procedure Name: Procede.usp_Get_InwardPremium_Data_GENIUS
* Description: Gets the EDW Data for Inward Premiums
* Input Parameters:	@dtEDWStartDate,@dtEDWEndDate
* Output Parameters: None. Returns a Data Resultset

Execution:
	Exec Procede.usp_Get_InwardPremium_Data_GENIUS '01-Mar-2010','05-Mar-2010'
	
* Version History:
* -----------------------------------------------------------------------------------------------------------
* Date		Name				Version			Comments
* -----------------------------------------------------------------------------------------------------------
* 08/04/17	MAS			1.00			Initial Script  -  separated from Procede.usp_Get_InwardPremium_Data
* 11/22/19  MAS							Replaced 'CM' with 'U' for UDF_1_Financial_Type
* 12/03/19  MAS							Asia Fire Policies UDF_1_Financial_Type update
* 10/08/20	MAS							FFWW changes
* 08/12/21	MAS							FFWW changes commented
* 12/082021 MAS							Update proc to use _EDW tables instead of kaido att_ tables
* 20220324      Brent Dej                       Populate accounting period start/end dates from transaction (rather than policy period)
* 12/2/2022 Robert Chamberlain          Added Coverage_Sub_Line logic for bermuda C2E policies effective 1/1/2023 onwards
* 04/27/23  MAS							Added C2 and C2CY for Coverage_Sub_Line logic 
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

	/* Commented as part of the change to make the Dragon process weekly
	Declare @intMonthly Int
	Select @intMonthly = COUNT(*) From ETL.Procede.InwardBridge_Control Where SourceSystem='Dragon' and BridgeType_ID=2 and ProcedeLoadFlag = 0
	*/
	
	Declare @intCatchUp Int
	;with CTE as
	( Select  EDWDataBeginDate, EDWDataEndDate , 
	ROW_NUMBER() OVER (PARTITION BY 1  ORDER BY EDWDataEndDate desc ) as RowNumb 
	From ETL.Procede.InwardBridge_Control Where SourceSystem='Dragon' and BridgeType_ID=2 AND Is_Monthly=1) -- Added Is_Monthly filter as part of the change to make the Dragon process weekly	

	Select @intCatchUp = COUNT(*) 
	From ETL.Procede.InwardBridge_Control 
	Where SourceSystem='Genius' and BridgeType_ID=2 and ProcedeLoadFlag = 0
	and EDWDataEndDate = (select EDWDataEndDate from CTE where RowNumb = 1)

	Declare @dtEDWCatchUpDate DateTime
	SELECT 	 @dtEDWCatchUpDate = DateAdd( dd , -1, @dtEDWStartDate)

BEGIN TRY
	BEGIN TRANSACTION

				IF  EXISTS 
					(Select Name from tempdb.dbo.sysobjects where ID = Object_ID('tempdb..#missing_rs_audit_numbers_prem') AND Type = 'U') 
				BEGIN
					DROP TABLE #missing_rs_audit_numbers_prem
				END
				
				IF  EXISTS 
					(Select Name from tempdb.dbo.sysobjects where ID = Object_ID('tempdb..#missing_rs_audit_numbers_Acq') AND Type = 'U') 
				BEGIN
					DROP TABLE #missing_rs_audit_numbers_Acq
				END

				IF  EXISTS 
					(Select Name from tempdb.dbo.sysobjects where ID = Object_ID('tempdb..#missing_rs_audit_numbers_comm') AND Type = 'U') 
				BEGIN
					DROP TABLE #missing_rs_audit_numbers_comm
				END

				IF  EXISTS 
					(Select Name from tempdb.dbo.sysobjects where ID = Object_ID('tempdb..#missing_rs_audit_numbers_tpafee') AND Type = 'U') 
				BEGIN
					DROP TABLE #missing_rs_audit_numbers_tpafee
				END

				--IF  EXISTS 
				--	(Select Name from tempdb.dbo.sysobjects where ID = Object_ID('tempdb..#missing_rs_audit_numbers_ffww') AND Type = 'U') 
				--BEGIN
				--	DROP TABLE #missing_rs_audit_numbers_ffww
				--END

				--Premium
				SELECT DISTINCT RDU.AUDIT_NBR AS audit_number
			    INTO #missing_rs_audit_numbers_prem
				FROM EDW_PREPROD.WHSUSR.RS_DIRECT_UNDERWRITING RDU
				LEFT OUTER JOIN Sandbox.dbo.ARCH_InwardPremiumData_Sandbox  ARCH ON 
					Convert(Varchar(50),Right(Convert(Varchar(50),RDU.AUDIT_NBR) + '-' + Convert(Varchar(50),RDU.StatsAmtSeq) +  '-' + Convert(Varchar(50),RDU.StatsPostingSeq) +  '-' + Convert(Varchar(50),RDU.StatsHeaderSeq) +  '-' + Convert(Varchar(50),RDU.StatsSecSeq),40)) 
					collate SQL_Latin1_General_CP1_CI_AS = ARCH.Business_Object_ID  
				Left Outer Join EDW_PREPROD.dbo.MAP_TIME MT_TD -- Entry Date
							ON RDU.ENTRY_DATE_DAY__OID=MT_TD.BE_ID
				Left Outer Join	[EDW_PREPROD].[dbo].[ATT_REV_CD_EDW] REV
							ON RDU.REV_CD_OID=REV.BE_ID
				WHERE 
				source_key = 2--Transaction_Source='GENIUS'
				And isNull(RDU.PREMIUM,0) != 0
				And MT_TD.K2PERIOD_OF_TIME <= @dtEDWEndDate
				and MT_TD.K2PERIOD_OF_TIME >= @dtEDWStartDate -15
				And REV.REV_CD_CD NOT IN ( 'FSL', 'TRR')
				and ARCH.Business_Object_ID is NULL

				--ACQUISITIONCOST
				SELECT DISTINCT RDU.AUDIT_NBR AS audit_number
			    INTO #missing_rs_audit_numbers_Acq
				FROM EDW_PREPROD.WHSUSR.RS_DIRECT_UNDERWRITING RDU
				LEFT OUTER JOIN EDW_PREPROD.dbo.MAP_POLICY_DIRECT MPD
					on RDU.DIRECT_MSTR_PLCY_OID = MPD.BE_ID
				LEFT OUTER JOIN Sandbox.dbo.ARCH_InwardPremiumData_Sandbox  ARCH ON 
					Convert(Varchar(50),Right(Convert(Varchar(50),RDU.AUDIT_NBR) + '-' + Convert(Varchar(50),RDU.StatsAmtSeq) +  '-' + Convert(Varchar(50),RDU.StatsPostingSeq) +  '-' + Convert(Varchar(50),RDU.StatsHeaderSeq) +  '-' + Convert(Varchar(50),RDU.StatsSecSeq) + '_C',40)) 
					collate SQL_Latin1_General_CP1_CI_AS = ARCH.Business_Object_ID  
				Left Outer Join EDW_PREPROD.dbo.MAP_TIME MT_TD -- Entry Date
							ON RDU.ENTRY_DATE_DAY__OID=MT_TD.BE_ID
				WHERE
				RDU.source_key = 2--Transaction_Source='GENIUS' 
				and isNull(RDU.ACQUISITIONCOST,0) != 0
				and (
                                    Convert(Varchar(50),RDU.TXN_PROD_DEPT_CD) Collate SQL_Latin1_General_CP1_CI_AS in
                                    (
                                          Select [ProductDepartmentName] From ETL.[Procede].[Commission_ProdDept_List] Where Active = 1
                                    )
                         OR 
						(RDU.REINSDESIGNATIONCODE2 IN ( 'ADRF', 'DFPRX', 'CYBER' )) --  CYBER added 08262019
						OR 
						(RDU.TXN_PROD_DEPT_CD = 'C4' AND  LOB_CD = 'C4H2') -- Added along with TPA Fee
						
				)
				And MT_TD.K2PERIOD_OF_TIME <= @dtEDWEndDate
				and MT_TD.K2PERIOD_OF_TIME >= @dtEDWStartDate -15
				and ARCH.Business_Object_ID is NULL


				--COMMISION
				SELECT DISTINCT RDU.AUDIT_NBR AS audit_number
			    INTO #missing_rs_audit_numbers_comm
				FROM EDW_PREPROD.WHSUSR.RS_DIRECT_UNDERWRITING RDU
				LEFT OUTER JOIN EDW_PREPROD.dbo.MAP_POLICY_DIRECT MPD
					on RDU.DIRECT_MSTR_PLCY_OID = MPD.BE_ID
				LEFT OUTER JOIN Sandbox.dbo.ARCH_InwardPremiumData_Sandbox  ARCH ON 
					Convert(Varchar(50),Right(Convert(Varchar(50),RDU.AUDIT_NBR) + '-' + Convert(Varchar(50),RDU.StatsAmtSeq) +  '-' + Convert(Varchar(50),RDU.StatsPostingSeq) +  '-' + Convert(Varchar(50),RDU.StatsHeaderSeq) +  '-' + Convert(Varchar(50),RDU.StatsSecSeq) + '_C',40))  
					collate SQL_Latin1_General_CP1_CI_AS = ARCH.Business_Object_ID  
				Left Outer Join EDW_PREPROD.dbo.MAP_TIME MT_TD -- Entry Date
							ON RDU.ENTRY_DATE_DAY__OID=MT_TD.BE_ID
				WHERE 
				RDU.source_key = 2--Transaction_Source='GENIUS'
				and isNull(RDU.COMMISION,0) != 0
				and ( 
					(SUBSTRING(ASSRD_CD,1,4) = 'ARAC' AND LOB_CD in ('C1K' ,'C1EC'))
					OR
					(RDU.TXN_PROD_DEPT_CD ='C1' AND RDU.REINSDESIGNATIONCODE2 IN ('CARQS' , 'CASXL'))
					 )    
				And MT_TD.K2PERIOD_OF_TIME <= @dtEDWEndDate
				and MT_TD.K2PERIOD_OF_TIME >= @dtEDWStartDate -15
				and ARCH.Business_Object_ID is NULL

				
				--TPA FEE 07/17/2019
				SELECT DISTINCT RDU.AUDIT_NBR AS audit_number
			    INTO #missing_rs_audit_numbers_tpafee
				FROM EDW_PREPROD.WHSUSR.RS_DIRECT_UNDERWRITING RDU
				LEFT OUTER JOIN EDW_PREPROD.dbo.MAP_POLICY_DIRECT MPD
					on RDU.DIRECT_MSTR_PLCY_OID = MPD.BE_ID
				LEFT OUTER JOIN Sandbox.dbo.ARCH_InwardPremiumData_Sandbox  ARCH ON 
					Convert(Varchar(50),Right(Convert(Varchar(50),RDU.AUDIT_NBR) + '-' + Convert(Varchar(50),RDU.StatsAmtSeq) +  '-' + Convert(Varchar(50),RDU.StatsPostingSeq) +  '-' + Convert(Varchar(50),RDU.StatsHeaderSeq) +  '-' + Convert(Varchar(50),RDU.StatsSecSeq),40) + '_C')
					collate SQL_Latin1_General_CP1_CI_AS = ARCH.Business_Object_ID  
				Left Outer Join EDW_PREPROD.dbo.MAP_TIME MT_TD -- Entry Date
							ON RDU.ENTRY_DATE_DAY__OID=MT_TD.BE_ID
				Left Outer Join	[EDW_PREPROD].[dbo].[ATT_REV_CD_EDW] REV
							ON RDU.REV_CD_OID=REV.BE_ID
				WHERE 
				RDU.source_key = 2--Transaction_Source='GENIUS'
				And isNull(RDU.TRANSACTION_Amount,0) != 0
				And MT_TD.K2PERIOD_OF_TIME <= @dtEDWEndDate
				and MT_TD.K2PERIOD_OF_TIME >= @dtEDWStartDate -15
				And REV.REV_CD_CD = 'TPA'
				AND (RDU.TXN_PROD_DEPT_CD = 'C4' AND  LOB_CD = 'C4H2')
				and ARCH.Business_Object_ID is NULL


				--FFWW
				--SELECT DISTINCT RDU.AUDIT_NBR AS audit_number
			 --   INTO #missing_rs_audit_numbers_ffww
				--FROM EDW_PREPROD.WHSUSR.RS_DIRECT_UNDERWRITING RDU
				--LEFT OUTER JOIN EDW_PREPROD.dbo.MAP_POLICY_DIRECT MPD
				--	on RDU.DIRECT_MSTR_PLCY_OID = MPD.BE_ID
				--LEFT OUTER JOIN [ETL].[Procede].[ARCH_InwardPremiumData]  ARCH ON 
				--	Convert(Varchar(50),Right(Convert(Varchar(50),RDU.AUDIT_NBR) + '-' + Convert(Varchar(50),RDU.StatsAmtSeq) +  '-' + Convert(Varchar(50),RDU.StatsPostingSeq) +  '-' + Convert(Varchar(50),RDU.StatsHeaderSeq) +  '-' + Convert(Varchar(50),RDU.StatsSecSeq),40) + '_F')
				--	collate SQL_Latin1_General_CP1_CI_AS = ARCH.Business_Object_ID  
				--Left Outer Join EDW_PREPROD.dbo.MAP_TIME MT_TD -- Entry Date
				--			ON RDU.ENTRY_DATE_DAY__OID=MT_TD.BE_ID
				--Left Outer Join	EDW_PREPROD.dbo.MAP_REVENUE_CODE_EDW REV
				--			ON RDU.REV_CD_OID=REV.BE_ID
				--WHERE 
				--RDU.source_key = 2--Transaction_Source='GENIUS'
				--And isNull(RDU.TRANSACTION_Amount,0) != 0
				--And MT_TD.K2PERIOD_OF_TIME <= @dtEDWEndDate
				--and MT_TD.K2PERIOD_OF_TIME >= @dtEDWStartDate -15
				--And REV.REV_CD_CD IN ( 'BRK','IPD')
				--AND RDU.FairFax_Worldwide IS NOT NULL
				--and ARCH.Business_Object_ID is NULL
				
					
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

						--Changed by Robert Chamberlain to map values for Bermuda C2E policies
						,Convert(Varchar(50),UPPER(CASE WHEN MPD.BRANCH_NAME IN('AWAC Bermuda Branch','AWAC Bermuda Lloyds')
												  AND Convert(Varchar(50),RDU.TXN_PROD_DEPT_CD) IN ( 'C2E','C2', 'C2CY')
												  AND Convert(Numeric(8,0),Convert(Varchar(15),MPD.INCEPT__1,112)) >= '20230101'
												  THEN CASE PSD.BE_NAME 
													   WHEN 'D&O' THEN  'DO'
													   WHEN 'E&O' THEN  'EO'
													   ELSE PSD.BE_NAME 
													   END
												  ELSE 'NOMAP'
												  END)) Coverage_Sub_Line_Code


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
						,Convert(Varchar(10),InwardBridgeSource_Procede) Transaction_Source
						--,Convert(Varchar(10), 'GENIUS') Transaction_Source
						,Convert(Numeric(8,0),Convert(Varchar(15),MT_FROM.K2PERIOD_OF_TIME,112)) Accounting_Period_Start_Date
						,Convert(Numeric(6,0),Replace(Convert(Varchar(15),0,108),':','')) Accounting_Period_Start_Time
						,Convert(Numeric(8,0),Case
							When MPD.PLCY_NBR = 'U003108710/001' Then 20030809 -- Both these Policies have Expiry Date of Year 1930. 
							When MPD.PLCY_NBR = 'U007472951/001' Then 20030815 -- After confirming with Tom, updating them as they should be.
							Else
								Case -- If the Year is greater than 2099, set the year to 2099 as Procede has a upper limit of 2099
									When Year(MT_TO.K2PERIOD_OF_TIME) > 2099 Then Convert(Numeric(8,0),'2099' + SUBSTRING(Convert(Varchar(15),MT_TO.K2PERIOD_OF_TIME,112),5,4))
									Else Convert(Numeric(8,0),Convert(Varchar(15),MT_TO.K2PERIOD_OF_TIME,112))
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
						,'Direct' DataSrc
						,Convert(Varchar(10),(Convert(Varchar(50),Replace(RDU.AUDIT_NBR,'.','')) + CASE MPD.POLICY_SOURCE WHEN 'GENIUS' THEN Convert(Varchar(50),RDU.StatsSecSeq) ELSE '' END)) UDF_21_TransactionID
						,Convert(Varchar(255),ATP.SUBTREATYALLOC) EDW_UDF_6_Treaty_Alloc
						,Convert(Varchar(5),
								Case
									When UPPER(ATP.CONSTRUCTION) = 'YES' Then 'Yes'
									Else 'No'
								End
								) UDF_12_ConstructionInd	
						,PSD.OCC_LIMIT  Inward_Risk_Limit_Amount	
						,Convert(Varchar(100),RTRIM(RDU.REINSDESIGNATIONCODE1)) EDW_ReInsuranceDesig
						,Convert(Varchar(100),RTRIM(CASE WHEN RDU.REINSDESIGNATIONCODE2 = '11 GPE' Then Replace(RDU.REINSDESIGNATIONCODE2,' ','') ELSE LEFT(RDU.REINSDESIGNATIONCODE2,5) END)) EDW_ReInsuranceDesig2
						,Convert(Varchar(5),
						CASE ISNULL(RDU.FairFax_Worldwide,'0')
							WHEN '0' THEN --Not FairFax_Worldwide policy
								CASE
									When ATP.DR_PUBLICFLAG is NULL or ATP.DR_PUBLICFLAG = 'Uncoded' or ATP.DR_PUBLICFLAG = '' Then 'U'
									Else ATP.DR_PUBLICFLAG
								END
						ELSE -- FFWW policy
							CASE TXN_TYPE_CD
								WHEN 'RET' THEN 'SRP' ELSE 'SWP' 
							END
						END
						) UDF_1_Financial_Type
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
							Convert(Varchar(100),UPPER(ATP.DR_SUBPROGRAM)) as EDW_Other_Indicator																		
				--******************Can be Converted to Permanent Table Later***********************
				INTO #GENIUS_Premium_Transactions
				--**********************************************************************************
				From EDW_PREPROD.dbo.MAP_POLICY_DIRECT MPD
					INNER JOIN ETL.Procede.InwardBridgeSource InwSource 
						ON MPD.POLICY_SOURCE collate SQL_Latin1_General_CP1_CI_AS = InwSource.InwardBridgeSource_EDW AND InwSource.[ActiveFlag] =1 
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
						--Left Outer Join EDW_PREPROD.dbo.MAP_TRANSACTION_INSURER_EDW ATI
						Left Outer Join  [EDW_PREPROD].[dbo].MAP_TRANSACTION_INSURER_EDW ATI
							on ATI.BE_ID = RDU.TRANSACTION_INSURER_OID
						--Left Outer Join EDW_PREPROD.dbo.MAP_TRANSACTION_LOB_EDW ATL
						LEFT Outer JOIN EDW_PREPROD.dbo.MAP_TRANSACTION_LOB_EDW ATL
								on ATL.BE_ID 	= RDU.TRANSACTION_LOB_OID
						Left Outer Join	[EDW_PREPROD].[dbo].[ATT_REV_CD_EDW] REV
								ON RDU.REV_CD_OID=REV.BE_ID
						--AWW Table
							Left Outer Join EDW_PREPROD.dbo.ATT_PLCY_AFFILIATE_EDW APAE
								on APAE.PLCY_NBR = ATP.PLCY_NBR Collate Latin1_General_CI_AI
						Left Outer Join
							(
								select * from FX_CTE where RowNumb = 1
							) SQ
						on SQ.Currency_Code = ORGCUR.ORIG_CURR_CD And RDU.FINANCIALS_EXCHANGE_RATE = SQ.ExchangeRate

                                                -- Accounting Period Start & End 
                                                LEFT JOIN EDW_PREPROD.dbo.MAP_TIME MT_FROM
                                                   ON RDU.ACCOUNTED_FROM_DAY__OID=MT_FROM.BE_ID
                                                LEFT JOIN EDW_PREPROD.dbo.MAP_TIME MT_TO
                                                   ON RDU.ACCOUNTED_TO_DAY__OID=MT_TO.BE_ID

																																													
				Where MPD.POLICY_SOURCE= 'GENIUS' 
					-- 05-May-2011 : Changed the Date Filter from MT_TD. to MT.
					-- 11-Oct-2011 : Changed the Date Filter back from MT to MT_TD as for Genius, the Accounting Day is always 1st Day of the month.
					--This will not work if you want to run Genius Premiums on Weekly Basis.
					--UnCommented on 01/25/2013 to switch from Accounting date to Transaction date
					--AND MT_TD.K2PERIOD_OF_TIME>=@dtEDWStartDate And MT_TD.K2PERIOD_OF_TIME<=@dtEDWEndDate -- Entry Date Filter
					--Commented on 01/25/2013 to switch from reporting date to Transaction date
					--MT.K2PERIOD_OF_TIME>=@dtEDWStartDate And MT.K2PERIOD_OF_TIME<=@dtEDWEndDate 
					AND RDU.AUDIT_NBR IN
                      (
                          SELECT audit_number FROM #missing_rs_audit_numbers_prem
                      )
					And PSD.END_DATE = '12/31/9999'
					And ATL.END_DATE = '12/31/9999'
					And isNull(RDU.PREMIUM,0) != 0
					And ATB.END_DATE = '12/31/9999'
					--AND RDU.DIRECT_MSTR_PLCY_OID NOT Like 'D%' AND RDU.DIRECT_MSTR_PLCY_OID NOT Like 'L%'
					--AND ATP.POLICY_SOURCE='GENIUS'
					and ATI.END_DATE = '12/31/9999'
					And ATL.END_DATE = '12/31/9999'
					--And MTT.TXN_TYPE_CD != 'TAX' -- 23-Apr-2010, confirmed by Jim Paulhus to ignore by Procede Feed
					And MTT.TXN_TYPE_CD != 'CED'
					And REV.REV_CD_CD NOT IN ( 'FSL', 'TRR')
					
			

				-- Commissions and Allocations are only for Genius
				--New Code to handle Commissions for Aviation Business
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
							Convert(Varchar(50),Right(Convert(Varchar(50),RDU.AUDIT_NBR) + '-' + Convert(Varchar(50),RDU.StatsAmtSeq) +  '-' + Convert(Varchar(50),RDU.StatsPostingSeq) +  '-' + Convert(Varchar(50),RDU.StatsHeaderSeq) +  '-' + Convert(Varchar(50),RDU.StatsSecSeq),40) + '_C')  Business_Object_ID 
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

						--Changed by Robert Chamberlain to map values for Bermuda C2E policies
						,Convert(Varchar(50),UPPER(CASE WHEN MPD.BRANCH_NAME IN('AWAC Bermuda Branch','AWAC Bermuda Lloyds')
												  AND Convert(Varchar(50),RDU.TXN_PROD_DEPT_CD) IN ( 'C2E','C2', 'C2CY')
												  AND Convert(Numeric(8,0),Convert(Varchar(15),MPD.INCEPT__1,112)) >= '20230101'
												  THEN CASE PSD.BE_NAME 
													   WHEN 'D&O' THEN  'DO'
													   WHEN 'E&O' THEN  'EO'
													   ELSE PSD.BE_NAME 
													   END
												  ELSE 'NOMAP'
												  END)) Coverage_Sub_Line_Code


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
							,Convert(Numeric(8,0),Convert(Varchar(15),MT_FROM.K2PERIOD_OF_TIME,112)) Accounting_Period_Start_Date
							,Convert(Numeric(6,0),Replace(Convert(Varchar(15),0,108),':','')) Accounting_Period_Start_Time
							,Convert(Numeric(8,0),Case
								When MPD.PLCY_NBR = 'U003108710/001' Then 20030809 -- Both these Policies have Expiry Date of Year 1930. 
								When MPD.PLCY_NBR = 'U007472951/001' Then 20030815 -- After confirming with Tom, updating them as they should be.
								Else
									Case -- If the Year is greater than 2099, set the year to 2099 as Procede has a upper limit of 2099
										When Year(MT_TO.K2PERIOD_OF_TIME) > 2099 Then Convert(Numeric(8,0),'2099' + SUBSTRING(Convert(Varchar(15),MT_TO.K2PERIOD_OF_TIME,112),5,4))
										Else Convert(Numeric(8,0),Convert(Varchar(15),MT_TO.K2PERIOD_OF_TIME,112))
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
							,Convert(Varchar(100),RTRIM(CASE WHEN RDU.REINSDESIGNATIONCODE2 = '11 GPE' Then Replace(RDU.REINSDESIGNATIONCODE2,' ','') ELSE LEFT(RDU.REINSDESIGNATIONCODE2,5) END)) EDW_ReInsuranceDesig2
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

                                                        -- Accounting Period Start & End 
                                                        LEFT JOIN EDW_PREPROD.dbo.MAP_TIME MT_FROM
                                                           ON RDU.ACCOUNTED_FROM_DAY__OID=MT_FROM.BE_ID
                                                        LEFT JOIN EDW_PREPROD.dbo.MAP_TIME MT_TO
                                                           ON RDU.ACCOUNTED_TO_DAY__OID=MT_TO.BE_ID

																																													
					Where
						-- 05-May-2011 : Changed the Date Filter from MT_TD. to MT.
						-- 11-Oct-2011 : Changed the Date Filter back from MT to MT_TD as for Genius, the Accounting Day is always 1st Day of the month.
						--This will not work if you want to run Genius Premiums on Weekly Basis.
						--UnCommented on 01/25/2013 to switch from Accounting date to Transaction date
						--MT_TD.K2PERIOD_OF_TIME>=@dtEDWStartDate And MT_TD.K2PERIOD_OF_TIME<=@dtEDWEndDate -- Entry Date Filter
						--Commented on 01/25/2013 to switch from reporting date to Transaction date
						--MT.K2PERIOD_OF_TIME>=@dtEDWStartDate And MT.K2PERIOD_OF_TIME<=@dtEDWEndDate 
					 RDU.AUDIT_NBR IN
                      (
                          SELECT audit_number FROM #missing_rs_audit_numbers_acq
                      )
						And PSD.END_DATE = '12/31/9999'
						And isNull(RDU.ACQUISITIONCOST,0) != 0
						And ATB.END_DATE = '12/31/9999'
						AND MPD.POLICY_SOURCE='GENIUS'
						--AND RDU.DIRECT_MSTR_PLCY_OID NOT Like 'D%' AND RDU.DIRECT_MSTR_PLCY_OID NOT Like 'L%'
						and ATI.END_DATE = '12/31/9999'
						And ATL.END_DATE = '12/31/9999'
						--And MTT.TXN_TYPE_CD != 'TAX' -- 23-Apr-2010, confirmed by Jim Paulhus to ignore by Procede Feed
						And MTT.TXN_TYPE_CD != 'CED'
						--We send COMM Transactions ONLY for the below Product Lines for Aviation.
						--and 
						--	(
						--				Convert(Varchar(50),RDU.TXN_PROD_DEPT_CD) Collate SQL_Latin1_General_CP1_CI_AS in
						--				(
						--					  Select [ProductDepartmentName] From [ETL].[Procede].[Commission_ProdDept_List] Where Active = 1
						--				)
						--	 OR 
						--(RDU.REINSDESIGNATIONCODE2 IN ( 'ADRF', 'DFPRX' ))
						
						--)

					UNION
					--For Arachas policies only include commissions
					--02/25/15  -  the same rule applies for 'CARQS'/'CASXL'
					--05/03/2016   for DFPRX Include ACQUISITIONCOST
       
					Select
							Convert(Varchar(50),Right(Convert(Varchar(50),RDU.AUDIT_NBR) + '-' + Convert(Varchar(50),RDU.StatsAmtSeq) +  '-' + Convert(Varchar(50),RDU.StatsPostingSeq) +  '-' + Convert(Varchar(50),RDU.StatsHeaderSeq) +  '-' + Convert(Varchar(50),RDU.StatsSecSeq),40) + '_C')  Business_Object_ID 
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

						--Changed by Robert Chamberlain to map values for Bermuda C2E policies
						,Convert(Varchar(50),UPPER(CASE WHEN MPD.BRANCH_NAME IN('AWAC Bermuda Branch','AWAC Bermuda Lloyds')
												  AND Convert(Varchar(50),RDU.TXN_PROD_DEPT_CD) IN ( 'C2E','C2', 'C2CY')
												  AND Convert(Numeric(8,0),Convert(Varchar(15),MPD.INCEPT__1,112)) >= '20230101'
												  THEN CASE PSD.BE_NAME 
													   WHEN 'D&O' THEN  'DO'
													   WHEN 'E&O' THEN  'EO'
													   ELSE PSD.BE_NAME 
													   END
												  ELSE 'NOMAP'
												  END)) Coverage_Sub_Line_Code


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
							,Convert(Numeric(8,0),Convert(Varchar(15),MT_FROM.K2PERIOD_OF_TIME,112)) Accounting_Period_Start_Date
							,Convert(Numeric(6,0),Replace(Convert(Varchar(15),0,108),':','')) Accounting_Period_Start_Time
							,Convert(Numeric(8,0),Case
								When MPD.PLCY_NBR = 'U003108710/001' Then 20030809 -- Both these Policies have Expiry Date of Year 1930. 
								When MPD.PLCY_NBR = 'U007472951/001' Then 20030815 -- After confirming with Tom, updating them as they should be.
								Else
									Case -- If the Year is greater than 2099, set the year to 2099 as Procede has a upper limit of 2099
										When Year(MT_TO.K2PERIOD_OF_TIME) > 2099 Then Convert(Numeric(8,0),'2099' + SUBSTRING(Convert(Varchar(15),MT_TO.K2PERIOD_OF_TIME,112),5,4))
										Else Convert(Numeric(8,0),Convert(Varchar(15),MT_TO.K2PERIOD_OF_TIME,112))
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
							,Convert(Varchar(100),RTRIM(CASE WHEN RDU.REINSDESIGNATIONCODE2 = '11 GPE' Then Replace(RDU.REINSDESIGNATIONCODE2,' ','') ELSE LEFT(RDU.REINSDESIGNATIONCODE2,5) END)) EDW_ReInsuranceDesig2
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
					--INTO #GENIUS_Premium_Transactions_Comm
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

                                                        -- Accounting Period Start & End 
                                                        LEFT JOIN EDW_PREPROD.dbo.MAP_TIME MT_FROM
                                                           ON RDU.ACCOUNTED_FROM_DAY__OID=MT_FROM.BE_ID
                                                        LEFT JOIN EDW_PREPROD.dbo.MAP_TIME MT_TO
                                                           ON RDU.ACCOUNTED_TO_DAY__OID=MT_TO.BE_ID
																																													
					Where
						-- 05-May-2011 : Changed the Date Filter from MT_TD. to MT.
						-- 11-Oct-2011 : Changed the Date Filter back from MT to MT_TD as for Genius, the Accounting Day is always 1st Day of the month.
						--This will not work if you want to run Genius Premiums on Weekly Basis.
						--UnCommented on 01/25/2013 to switch from Accounting date to Transaction date
					----	MT_TD.K2PERIOD_OF_TIME>=@dtEDWStartDate And MT_TD.K2PERIOD_OF_TIME<=@dtEDWEndDate -- Entry Date Filter
						--Commented on 01/25/2013 to switch from reporting date to Transaction date
						--MT.K2PERIOD_OF_TIME>=@dtEDWStartDate And MT.K2PERIOD_OF_TIME<=@dtEDWEndDate 
						 PSD.END_DATE = '12/31/9999'
						And isNull(RDU.COMMISION,0) != 0
						And ATB.END_DATE = '12/31/9999'
						--AND RDU.DIRECT_MSTR_PLCY_OID NOT Like 'D%' AND RDU.DIRECT_MSTR_PLCY_OID NOT Like 'L%'
						AND MPD.POLICY_SOURCE='GENIUS'
						and ATI.END_DATE = '12/31/9999'
						And ATL.END_DATE = '12/31/9999'
						--And MTT.TXN_TYPE_CD != 'TAX' -- 23-Apr-2010, confirmed by Jim Paulhus to ignore by Procede Feed
						And MTT.TXN_TYPE_CD != 'CED'
						AND RDU.AUDIT_NBR IN
                      (
                          SELECT audit_number FROM #missing_rs_audit_numbers_comm
                      )
						--Send COMM Transactions ONLY for the below Product Lines 
						--and 
						--( 
						--	(SUBSTRING(ASSRD_CD,1,4) = 'ARAC' AND LOB_CD in ('C1K' ,'C1EC'))
						--OR
						--	(RDU.TXN_PROD_DEPT_CD ='C1' AND RDU.REINSDESIGNATIONCODE2 IN ('CARQS' , 'CASXL'))
						-- )    
                       --TPA FEES
					  UNION
					      
					Select
							Convert(Varchar(50),Right(Convert(Varchar(50),RDU.AUDIT_NBR) + '-' + Convert(Varchar(50),RDU.StatsAmtSeq) +  '-' + Convert(Varchar(50),RDU.StatsPostingSeq) +  '-' + Convert(Varchar(50),RDU.StatsHeaderSeq) +  '-' + Convert(Varchar(50),RDU.StatsSecSeq),40) + '_C')  Business_Object_ID 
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

						--Changed by Robert Chamberlain to map values for Bermuda C2E policies
						,Convert(Varchar(50),UPPER(CASE WHEN MPD.BRANCH_NAME IN('AWAC Bermuda Branch','AWAC Bermuda Lloyds')
												  AND Convert(Varchar(50),RDU.TXN_PROD_DEPT_CD) IN ( 'C2E','C2', 'C2CY')
												  AND Convert(Numeric(8,0),Convert(Varchar(15),MPD.INCEPT__1,112)) >= '20230101'
												  THEN CASE PSD.BE_NAME 
													   WHEN 'D&O' THEN  'DO'
													   WHEN 'E&O' THEN  'EO'
													   ELSE PSD.BE_NAME 
													   END
												  ELSE 'NOMAP'
												  END)) Coverage_Sub_Line_Code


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
							,RDU.TRANSACTION_Amount Amount
							,ORGCUR.ORIG_CURR_CD Currency_Code
							,Convert(Varchar(10), 'GENIUS') Transaction_Source
							,Convert(Numeric(8,0),Convert(Varchar(15),MT_FROM.K2PERIOD_OF_TIME,112)) Accounting_Period_Start_Date
							,Convert(Numeric(6,0),Replace(Convert(Varchar(15),0,108),':','')) Accounting_Period_Start_Time
							,Convert(Numeric(8,0),Case
								When MPD.PLCY_NBR = 'U003108710/001' Then 20030809 -- Both these Policies have Expiry Date of Year 1930. 
								When MPD.PLCY_NBR = 'U007472951/001' Then 20030815 -- After confirming with Tom, updating them as they should be.
								Else
									Case -- If the Year is greater than 2099, set the year to 2099 as Procede has a upper limit of 2099
										When Year(MT_TO.K2PERIOD_OF_TIME) > 2099 Then Convert(Numeric(8,0),'2099' + SUBSTRING(Convert(Varchar(15),MT_TO.K2PERIOD_OF_TIME,112),5,4))
										Else Convert(Numeric(8,0),Convert(Varchar(15),MT_TO.K2PERIOD_OF_TIME,112))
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
							,Convert(Varchar(100),RTRIM(CASE WHEN RDU.REINSDESIGNATIONCODE2 = '11 GPE' Then Replace(RDU.REINSDESIGNATIONCODE2,' ','') ELSE LEFT(RDU.REINSDESIGNATIONCODE2,5) END)) EDW_ReInsuranceDesig2
							,Convert(Varchar(5), 'U' ) UDF_1_Financial_Type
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
					--INTO #GENIUS_Premium_Transactions_Comm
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
							Left Outer Join	[EDW_PREPROD].[dbo].[ATT_REV_CD_EDW] REV
								ON RDU.REV_CD_OID=REV.BE_ID
							--AWW Table
								Left Outer Join EDW_PREPROD.dbo.ATT_PLCY_AFFILIATE_EDW APAE
									on APAE.PLCY_NBR = ATP.PLCY_NBR Collate Latin1_General_CI_AI
							Left Outer Join
								(
									select * from FX_CTE where RowNumb = 1
								) SQ
							on SQ.Currency_Code = ORGCUR.ORIG_CURR_CD And RDU.FINANCIALS_EXCHANGE_RATE = SQ.ExchangeRate

                                                        -- Accounting Period Start & End 
                                                        LEFT JOIN EDW_PREPROD.dbo.MAP_TIME MT_FROM
                                                           ON RDU.ACCOUNTED_FROM_DAY__OID=MT_FROM.BE_ID
                                                        LEFT JOIN EDW_PREPROD.dbo.MAP_TIME MT_TO
                                                           ON RDU.ACCOUNTED_TO_DAY__OID=MT_TO.BE_ID
																																	
					Where isNull(RDU.TRANSACTION_Amount,0) != 0
						And	PSD.END_DATE = '12/31/9999'
						And ATB.END_DATE = '12/31/9999'
						AND MPD.POLICY_SOURCE='GENIUS'
						and ATI.END_DATE = '12/31/9999'
						And ATL.END_DATE = '12/31/9999'
						And MTT.TXN_TYPE_CD != 'CED'
						And REV.REV_CD_CD = 'TPA'
						AND RDU.AUDIT_NBR IN
                      (
                          SELECT audit_number FROM #missing_rs_audit_numbers_tpafee
                      )
						
                     
					--  UNION 
					--  --FFWW - Brokerage and Taxes
					--  Select
					--		Convert(Varchar(50),Right(Convert(Varchar(50),RDU.AUDIT_NBR) + '-' + Convert(Varchar(50),RDU.StatsAmtSeq) +  '-' + Convert(Varchar(50),RDU.StatsPostingSeq) +  '-' + Convert(Varchar(50),RDU.StatsHeaderSeq) +  '-' + Convert(Varchar(50),RDU.StatsSecSeq),40) + '_F')  Business_Object_ID 
					--		--,MPD.INSRD_CD Inward_Risk_Corp_ID
					--		,Convert(Varchar(30),ATI.TRANSACTION_INSURER_CODE) Inward_Risk_Corp_ID
					--		,Convert(Varchar(24),MPD.PLCY_NBR) As Inward_Risk_ID
					--		,Convert(Numeric(4,0),Year(MPD.INCEPT__1)) Inward_Risk_UW_Year
					--		,Convert(Numeric(8,0),Convert(Varchar(15),MPD.INCEPT__1,112)) Inward_Risk_EffectiveDate
					--		,Convert(Numeric(6,0),Replace(Convert(Varchar(15),MPD.INCEPT__1,108),':','')) Inward_Risk_EffectiveTime
					--		--,Convert(Varchar(50),MPD.PLCY_PROD_DEPT_CD) Product_Line_Code -- Updated from PROD_DEPT_CD to PLCY_PROD_DEPT_CD to match with Prod Line Hry Query
					--		,Convert(Varchar(50),RDU.TXN_PROD_DEPT_CD) Product_Line_Code 
					--		--,Convert(Varchar(50),isNull(RTrim(MPD.PLCY_LOB_CD),'NOMAP')) Coverage_Line_Code
					--		,Convert(Varchar(50),isNull(RTrim(ATL.TRANSACTION_LINE_OF_BUSIN),'NOMAP')) Coverage_Line_Code
					--		--THIS APPLIES ONLY TO DRAGON PREMIUM TRANSACTIONS
					--		,Convert(Varchar(50),'NOMAP') Coverage_Sub_Line_Code
					--		,Convert(Numeric(4,0),Year(MT.K2PERIOD_OF_TIME)) Booking_Period_Year
					--		,Convert(Numeric(2,0),
					--		CASE
					--			When Year(MT.K2PERIOD_OF_TIME) >= 2010 THEN
					--					Replicate('0',2-len(Month(MT.K2PERIOD_OF_TIME))) + Convert(Varchar(2),Month(MT.K2PERIOD_OF_TIME))
					--			Else
					--				CASE
					--					WHEN Month(MT.K2PERIOD_OF_TIME) IN (1,2,3) Then '03'
					--					WHEN Month(MT.K2PERIOD_OF_TIME) IN (4,5,6) Then '06'
					--					WHEN Month(MT.K2PERIOD_OF_TIME) IN (7,8,9) Then '09'
					--					WHEN Month(MT.K2PERIOD_OF_TIME) IN (10,11,12) Then '12'
					--				END
					--		End) Booking_Period_Period_Month
					--		,Convert(Numeric(2,0),Replicate('0',2-len(Month(MT.K2PERIOD_OF_TIME))) + Convert(Varchar(2),Month(MT.K2PERIOD_OF_TIME))) Orig_Booking_Period_Month
					--		,MT_TD.K2PERIOD_OF_TIME DirectEntryDate
					--		,Convert(Numeric(8,0),Convert(Varchar(15),isNULL(SQ.MonthStartDate,MT_TD.K2PERIOD_OF_TIME),112)) Direct_Entry_Date
					--		,Convert(Numeric(6,0),Replace(Convert(Varchar(15),isNULL(SQ.MonthStartDate,MT_TD.K2PERIOD_OF_TIME),108),':','')) Direct_Entry_Time
					--		--,MTT.TXN_TYPE_CD Trasaction_Type_Code
					--		,CASE
					--			When MTT.TXN_TYPE_CD in ('CED','BRK','TAX') THEN 'PRM'
					--			Else MTT.TXN_TYPE_CD
					--		END Trasaction_Type_Code
					--		,RDU.TRANSACTION_Amount Amount
					--		,ORGCUR.ORIG_CURR_CD Currency_Code
					--		,Convert(Varchar(10), 'GENIUS') Transaction_Source
					--		,Convert(Numeric(8,0),Convert(Varchar(15),MPD.INCEPT__1,112)) Accounting_Period_Start_Date
					--		,Convert(Numeric(6,0),Replace(Convert(Varchar(15),0,108),':','')) Accounting_Period_Start_Time
					--		,Convert(Numeric(8,0),Case
					--			When MPD.PLCY_NBR = 'U003108710/001' Then 20030809 -- Both these Policies have Expiry Date of Year 1930. 
					--			When MPD.PLCY_NBR = 'U007472951/001' Then 20030815 -- After confirming with Tom, updating them as they should be.
					--			Else
					--				Case -- If the Year is greater than 2099, set the year to 2099 as Procede has a upper limit of 2099
					--					When Year(MPD.Exp__1) > 2099 Then Convert(Numeric(8,0),'2099' + SUBSTRING(Convert(Varchar(15),MPD.Exp__1,112),5,4))
					--					Else Convert(Numeric(8,0),Convert(Varchar(15),MPD.Exp__1,112))
					--				End 
					--		End) Accounting_Period_End_Date
					--		,Convert(Numeric(6,0),Replace(Convert(Varchar(15),0,108),':','')) Accounting_Period_End_Time
								
					--		,MPD.MSTR_PLCY_CD
					--		,MPD.RISK_LOC_ST_NAME Risk_Location_State
					--		,CASE WHEN MPD.RISK_LOC_ST_CD ='Not classified at this level' THEN '-9999' Else MPD.RISK_LOC_ST_CD END Risk_Location_State_Code
					--		,UPPER(MPD.ASSRD_ST) ASSRD_ST
					--		,Convert(Varchar(5),'0') UDF_2_Layer_No
					--		,1 UseFlag
					--		,0 DRW_Stg
					--		,'Direct' DataSrc
					--		,Convert(Varchar(10),(Convert(Varchar(50),RDU.AUDIT_NBR) + Convert(Varchar(50),RDU.StatsSecSeq))) UDF_21_TransactionID
					--		,Convert(Varchar(255),ATP.SUBTREATYALLOC) EDW_UDF_6_Treaty_Alloc
					--		,Convert(Varchar(5),
					--				Case
					--					When UPPER(ATP.CONSTRUCTION) = 'YES' Then 'Yes'
					--					Else 'No'
					--				End
					--				) UDF_12_ConstructionInd	
					--		,PSD.OCC_LIMIT  Inward_Risk_Limit_Amount	
					--		,Convert(Varchar(100),RTRIM(RDU.REINSDESIGNATIONCODE1)) EDW_ReInsuranceDesig
					--		,Convert(Varchar(100),RTRIM(CASE WHEN RDU.REINSDESIGNATIONCODE2 = '11 GPE' Then Replace(RDU.REINSDESIGNATIONCODE2,' ','') ELSE LEFT(RDU.REINSDESIGNATIONCODE2,5) END)) EDW_ReInsuranceDesig2
					--			,Convert(Varchar(5),
					--	CASE ISNULL(FairFax_Worldwide,'0')
					--		WHEN '0' THEN --Not FairFax_Worldwide policy
					--			CASE
					--				When ATP.DR_PUBLICFLAG is NULL or ATP.DR_PUBLICFLAG = 'Uncoded' or ATP.DR_PUBLICFLAG = '' Then 'U'
					--				Else ATP.DR_PUBLICFLAG
					--			END
					--	ELSE -- FFWW policy
					--		CASE REV_CD_CD
					--			WHEN 'BRK'THEN 'SLB' WHEN 'IPD' THEN 'SIT' 
					--		END
							
					--	END
					--	) UDF_1_Financial_Type
					--	,Convert(Varchar(30),ATB.TXN_BRCH_CD) EDW_Profit_Center_Code
					--	,Convert(Varchar(5),
					--			CASE ISNULL(RDU.FairFax_Worldwide,'0')
					--			WHEN '0' THEN --Not FairFax_Worldwide policy
					--				Case
					--				When ATP.AwwFlag = 'Y' Then ATP.MasterAffiliateFlag
					--				Else ''
					--				End
					--			ELSE -- FFWW policy
					--				'FFWW' + LEFT(RDU.FairFax_Worldwide,1)
					--			END							
					--		) as UDF_15_Master_Indicator		
					--	,Convert(Varchar(30),
					--			Case
					--				When ATP.AwwFlag = 'Y' Then
					--				--AWW Policy
					--					Case 
					--						When ATP.MasterAffiliateFlag = 'M' Then ATB.TXN_BRCH_CD
					--						When ATP.MasterAffiliateFlag = 'A' Then APAE.Affiliate_Branch_CD
					--						When ATP.MasterAffiliateFlag = 'S' Then APAE.Affiliate_Branch_CD
					--					End
					--			Else
					--				--Not AWW Policy, continue to send Assumed/Direct Flag
					--				ATB.TXN_BRCH_CD
					--			END) as EDW_Affiliate_Branch,
					--			Convert(Varchar(100),UPPER(ATP.PGM_PROGRAM_MANAGER)) as EDW_Program_Indicator,
					--			Convert(Varchar(100),UPPER(ATP.DR_SUBPROGRAM)) as EDW_Other_Indicator																		
					----INTO #GENIUS_Premium_Transactions_Comm
					--From EDW_PREPROD.dbo.MAP_POLICY_DIRECT MPD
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
					--		Left Outer Join EDW_PREPROD.dbo.MAP_TIME MT_TD -- GEt Entry Date
					--			ON RDU.ENTRY_DATE_DAY__OID=MT_TD.BE_ID
					--		Left Outer Join EDW_PREPROD.DBO.ATT_PLCY_EDW ATP -- Get ReInsurance Designation
					--			ON ATP.MSTR_PLCY_CD = MPD.MSTR_PLCY_CD
					--		Left Outer Join EDW_PREPROD.dbo.ATT_TXN_BRCH ATB
					--			on ATB.BE_ID	= RDU.TXN_BRCH_OID
					--		Left Outer Join EDW_PREPROD.dbo.MAP_TRANSACTION_INSURER_EDW ATI
					--			on ATI.BE_ID = RDU.TRANSACTION_INSURER_OID
					--		Left Outer Join EDW_PREPROD.dbo.MAP_TRANSACTION_LOB_EDW ATL
					--				on ATL.BE_ID 	= RDU.TRANSACTION_LOB_OID
					--		Left Outer Join	[EDW_PREPROD].[dbo].[ATT_REV_CD_EDW] REV
					--			ON RDU.REV_CD_OID=REV.BE_ID
					--		--AWW Table
					--			Left Outer Join EDW_PREPROD.dbo.ATT_PLCY_AFFILIATE_EDW APAE
					--				on APAE.PLCY_NBR = ATP.PLCY_NBR Collate Latin1_General_CI_AI
					--		Left Outer Join
					--			(
					--				select * from FX_CTE where RowNumb = 1
					--			) SQ
					--		on SQ.Currency_Code = ORGCUR.ORIG_CURR_CD And RDU.FINANCIALS_EXCHANGE_RATE = SQ.ExchangeRate
																																													
					--Where isNull(RDU.TRANSACTION_Amount,0) != 0
					--	And	PSD.END_DATE = '12/31/9999'
					--	And ATB.END_DATE = '12/31/9999'
					--	AND MPD.POLICY_SOURCE='GENIUS'
					--	and ATI.END_DATE = '12/31/9999'
					--	And ATL.END_DATE = '12/31/9999'
					--	And MTT.TXN_TYPE_CD != 'CED'
					--	And REV.REV_CD_CD IN ( 'BRK','IPD')
					--	AND LEFT(RDU.FairFax_Worldwide,1)='S' -- only for the servicing company
					--	AND RDU.AUDIT_NBR IN
     --                 (
     --                     SELECT audit_number FROM #missing_rs_audit_numbers_ffww
     --                 )
					
					 
				
					  
				
									
					--Now, Process Asia Allocations but only on Monthly Basis and not on Weekly Basis
					--Check if this is the month-end Load. Only way to know is, if we are loading Dragon Premium, then we are running Monthly Load.

					--If @intMonthly > 0 -- Commented as part of the change to make the Dragon process weekly
					--Begin

						--We are loading Dragon monthly, which means, this is month-end load.
						--We need to load Asia Allocations for Genius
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
								and GC.JoinMonth <= @strAccPeriod
						)
					
						Select
							Convert(Varchar(50),Right(Convert(Varchar(50),RDU.AUDIT_NBR) + '-' + Convert(Varchar(50),RDU.StatsAmtSeq) +  '-' + Convert(Varchar(50),RDU.StatsPostingSeq) +  '-' + Convert(Varchar(50),RDU.StatsHeaderSeq) +  '-' + Convert(Varchar(50),RDU.StatsSecSeq),40)) + Convert(Varchar(10),ALLOCATED_PREM_ID) + '-A' + CONVERT(Varchar(2),allo.layer_number) Business_Object_ID 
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

						--Changed by Robert Chamberlain to map values for Bermuda C2E policies
						,Convert(Varchar(50),UPPER(CASE WHEN MPD.BRANCH_NAME IN('AWAC Bermuda Branch','AWAC Bermuda Lloyds')
												  AND Convert(Varchar(50),RDU.TXN_PROD_DEPT_CD) IN ( 'C2E','C2', 'C2CY')
												  AND Convert(Numeric(8,0),Convert(Varchar(15),MPD.INCEPT__1,112)) >= '20230101'
												  THEN CASE PSD.BE_NAME 
													   WHEN 'D&O' THEN  'DO'
													   WHEN 'E&O' THEN  'EO'
													   ELSE PSD.BE_NAME 
													   END
												  ELSE 'NOMAP'
												  END)) Coverage_Sub_Line_Code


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
						--	,Convert(Varchar(5),allo.layer_number) UDF_2_Layer_No 07/18
							,Convert(Varchar(5), 
							Case 
							WHEN allo.TREATY_NAME ='17 NA PROPERTY XOL' and allo.layer_number =2 then 4
							WHEN allo.TREATY_NAME ='17 NA PROPERTY XOL' and allo.layer_number =3 then 5
							WHEN allo.TREATY_NAME ='18 NA PROPERTY XOL' and allo.layer_number =2 then 4
							WHEN allo.TREATY_NAME ='18 NA PROPERTY XOL' and allo.layer_number =3 then 5
							Else allo.layer_number END ) UDF_2_Layer_No
							,1 UseFlag
							,4 DRW_Stg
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
						--AND RDU.DIRECT_MSTR_PLCY_OID NOT Like 'D%' AND RDU.DIRECT_MSTR_PLCY_OID NOT Like 'L%'
 						AND MPD.POLICY_SOURCE='GENIUS'
						And ATL.END_DATE = '12/31/9999'
						and allo.accountingperiod = @strAccPeriod --Commented as part of the change to make the allocation process weekly
						AND allo.creation_date >= @dtEDWStartDate
						AND allo.creation_date < DateAdd(DD,1,@dtEDWEndDate) -- Added as part of the change to make the allocation process weekly
						
				
					--End --If @intMonthly

				
				
				--correct EXCDO policies
				UPDATE #GENIUS_Premium_Transactions
				SET EDW_ReInsuranceDesig2 = 'EXCDO'
				WHERE Inward_Risk_ID  collate SQL_Latin1_General_CP1_CI_AS IN
				( select Inward_Risk_ID from ETL.Procede.[EXCDO_Policy_List])
				AND Product_Line_Code IN ('C2' , 'C2E')
                AND Coverage_Line_Code ='C4A'

				--Asia Fire [UDF_1_Financial_Type] Update
				UPDATE TRX
				SET [UDF_1_Financial_Type] = [USR01]
				FROM #GENIUS_Premium_Transactions TRX
				JOIN [ETL].[Procede].[AsiaFire_Policy_List] ON Inward_Risk_ID collate SQL_Latin1_General_CP1_CI_AS  = [InwardRiskID]

				
				IF  EXISTS 
						(Select Name from tempdb.dbo.sysobjects where ID = Object_ID('tempdb..#GENIUS_Premium_Transactions_ALLO') AND Type = 'U') 
					BEGIN
						UPDATE #GENIUS_Premium_Transactions_ALLO
						SET EDW_ReInsuranceDesig2 = 'EXCDO'
						WHERE Inward_Risk_ID collate SQL_Latin1_General_CP1_CI_AS IN
						( select Inward_Risk_ID from ETL.Procede.[EXCDO_Policy_List])
						AND Product_Line_Code IN ('C2' , 'C2E')
						AND Coverage_Line_Code ='C4A'
				END


					IF  EXISTS 
						(Select Name from tempdb.dbo.sysobjects where ID = Object_ID('tempdb..#GENIUS_Premium_Transactions_ALLO') AND Type = 'U') 
					BEGIN
						--Finally, Query the Temp Table which will be the Source for our Premium Genius Query
						Select * From #GENIUS_Premium_Transactions
						UNION ALL
						Select A.* From #GENIUS_Premium_Transactions_ALLO A 
						/*
						LEFT JOIN Sandbox.dbo.ARCH_InwardPremiumData_Sandbox B
					ON A.Inward_Risk_ID collate SQL_Latin1_General_CP1_CI_AS = B.Inward_Risk_ID collate SQL_Latin1_General_CP1_CI_AS
					AND A.Business_Object_ID collate SQL_Latin1_General_CP1_CI_AS =B.Business_Object_ID collate SQL_Latin1_General_CP1_CI_AS
					AND A.Transaction_Source=B.Transaction_Source
					WHERE B.Inward_Risk_ID IS NULL
					*/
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

  --       EXEC etl.dbo.update_etl_controller @ps_process_name = @vs_process_name,
  --          @pn_rows_processed = @vn_rows_processed,
  --          @pdt_process_start_datetime = @vdt_process_start_datetime,
  --          @pdt_data_datetime = @vdt_data_datetime,
  --          @pdt_process_end_datetime = @vdt_process_end_datetime,
  --          @pn_error_number = @vn_error, @ps_comment = @vs_user_message,
  --          @pn_max_processed_event_id = @vn_max_event_id
            
		--/*Log error in error_log table */

  --      EXEC etl.dbo.insert_error_log @process_name = @vs_process_name,
  --          @object_name = @vs_object_name, @user_message = @vs_user_message,
  --          @status = 0, @remedy = 'Contact EDW team'

		/*Raise error to SQL Agent*/

        SET @vs_user_message = ERROR_MESSAGE() ;
        SET @vn_error_severity = ERROR_SEVERITY() ;
        SET @vn_error_state = ERROR_STATE() ;

        RAISERROR ( @vs_user_message, @vn_error_severity, @vn_error_state )

END CATCH

