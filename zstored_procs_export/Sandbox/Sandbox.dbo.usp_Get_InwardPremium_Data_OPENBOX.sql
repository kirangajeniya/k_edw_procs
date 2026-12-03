-- Database: Sandbox
-- Schema: dbo
-- Procedure: usp_Get_InwardPremium_Data_OPENBOX

 
 
CREATE Procedure [dbo].[usp_Get_InwardPremium_Data_OPENBOX]
(
		@dtEDWStartDate DateTime,
		@dtEDWEndDate DateTime
	)
AS
/*
*************************************************************************************************
* Database Name: ETL
* Procedure Name: Procede.usp_Get_InwardPremium_Data_OPENBOX
* Description: Gets the EDW Data for Inward Premiums
* Input Parameters:	@dtEDWStartDate,@dtEDWEndDate
* Output Parameters: None. Returns a Data Resultset

Execution:
	Exec Procede.usp_Get_InwardPremium_Data_OPENBOX,'01-Mar-2010','05-Mar-2010'
	
* Version History:
* -----------------------------------------------------------------------------------------------------------
* Date		Name				Version			Comments
* -----------------------------------------------------------------------------------------------------------
* 08/04/17	MAS			1.00			Initial Script  -  separated from Procede.usp_Get_InwardPremium_Data
* 12/19/17  MAS         1.01            Compare to already loaded Audit Numbers 
* 20220324      Brent Dej                       Populate accounting period start/end dates from transaction (rather than policy period)
* 20250421	MAS							SD-337495 Use OLD_ORIG_CURR_CD to avoid IDR/INR mix up issue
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
	
BEGIN TRY
	BEGIN TRANSACTION

				--source_key =1  - V_RS_DIRECT_UNDERWRITING_OB_AGG only has Transaction_Source='OPENBOX'
				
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

				SELECT DISTINCT RDU.AUDIT_NBR AS audit_number
			    INTO #missing_rs_audit_numbers_prem
				FROM EDW_PREPROD.Procede.V_RS_DIRECT_UNDERWRITING_OB_AGG RDU
				LEFT OUTER JOIN Sandbox.dbo.ARCH_InwardPremiumData_Sandbox  ARCH ON 
					Convert(Varchar(50),Right(Convert(Varchar(50),RDU.AUDIT_NBR) + '-' + Convert(Varchar(50),RDU.StatsAmtSeq) +  '-' + Convert(Varchar(50),RDU.StatsPostingSeq) +  '-' + Convert(Varchar(50),RDU.StatsHeaderSeq) +  '-' + Convert(Varchar(50),RDU.StatsSecSeq),40)) 
					collate SQL_Latin1_General_CP1_CI_AS = ARCH.Business_Object_ID  
				Left Outer Join EDW_PREPROD.dbo.MAP_TIME MT_TD -- Entry Date
							ON RDU.ENTRY_DATE_DAY__OID=MT_TD.BE_ID
				WHERE 
				isNull(RDU.PREMIUM,0) != 0
				And MT_TD.K2PERIOD_OF_TIME <= @dtEDWEndDate
				and MT_TD.K2PERIOD_OF_TIME >= @dtEDWStartDate -15
				and ARCH.Business_Object_ID is NULL


				SELECT DISTINCT RDU.AUDIT_NBR AS audit_number
			    INTO #missing_rs_audit_numbers_Acq
				FROM EDW_PREPROD.Procede.V_RS_DIRECT_UNDERWRITING_OB_AGG RDU
				LEFT OUTER JOIN Sandbox.dbo.ARCH_InwardPremiumData_Sandbox  ARCH ON 
					Convert(Varchar(50),Right(Convert(Varchar(50),RDU.AUDIT_NBR) + '-' + Convert(Varchar(50),RDU.StatsAmtSeq) +  '-' + Convert(Varchar(50),RDU.StatsPostingSeq) +  '-' + Convert(Varchar(50),RDU.StatsHeaderSeq) +  '-' + Convert(Varchar(50),RDU.StatsSecSeq) + '_C',40)) 
					collate SQL_Latin1_General_CP1_CI_AS = ARCH.Business_Object_ID  
				Left Outer Join EDW_PREPROD.dbo.MAP_TIME MT_TD -- Entry Date
							ON RDU.ENTRY_DATE_DAY__OID=MT_TD.BE_ID
				WHERE 
				isNull(RDU.ACQUISITIONCOST,0) != 0
				and (
                                    Convert(Varchar(50),RDU.TXN_PROD_DEPT_CD) Collate SQL_Latin1_General_CP1_CI_AS in
                                    (
                                          Select [ProductDepartmentName] From [ETL].[Procede].[Commission_ProdDept_List] Where Active = 1
                                    )
                         OR 
						(RDU.REINSDESIGNATIONCODE2 IN ( 'ADRF', 'DFPRX', 'CYBER' )) --  CYBER added 08262019
				)
				And MT_TD.K2PERIOD_OF_TIME <= @dtEDWEndDate
				and MT_TD.K2PERIOD_OF_TIME >= @dtEDWStartDate -15
				and ARCH.Business_Object_ID is NULL

				SELECT DISTINCT RDU.AUDIT_NBR AS audit_number
			    INTO #missing_rs_audit_numbers_comm
				FROM EDW_PREPROD.Procede.V_RS_DIRECT_UNDERWRITING_OB_AGG RDU
				LEFT OUTER JOIN Sandbox.dbo.ARCH_InwardPremiumData_Sandbox  ARCH ON 
					Convert(Varchar(50),Right(Convert(Varchar(50),RDU.AUDIT_NBR) + '-' + Convert(Varchar(50),RDU.StatsAmtSeq) +  '-' + Convert(Varchar(50),RDU.StatsPostingSeq) +  '-' + Convert(Varchar(50),RDU.StatsHeaderSeq) +  '-' + Convert(Varchar(50),RDU.StatsSecSeq) + '_C',40))  
					collate SQL_Latin1_General_CP1_CI_AS = ARCH.Business_Object_ID  
				Left Outer Join EDW_PREPROD.dbo.MAP_TIME MT_TD -- Entry Date
							ON RDU.ENTRY_DATE_DAY__OID=MT_TD.BE_ID
				WHERE --source_key =1 --Transaction_Source='OPENBOX'
				isNull(RDU.COMMISION,0) != 0
				and (
					(RDU.TXN_PROD_DEPT_CD ='C1' AND RDU.REINSDESIGNATIONCODE2 IN ('CARQS' , 'CASXL'))
					)
				And MT_TD.K2PERIOD_OF_TIME <= @dtEDWEndDate
				and MT_TD.K2PERIOD_OF_TIME >= @dtEDWStartDate -15
				and ARCH.Business_Object_ID is NULL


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
							ROW_NUMBER() OVER (PARTITION BY ISOCode,Round(1/ExchangeRate, 7)  ORDER BY JoinMonth Desc) as RowNumb
							,CONVERT(DateTime,Convert(Varchar(8),Replace(rTrim(GC.JoinMonth),'/','') + '01')) MonthStartDate
							,DATEADD(DD, -1, DATEADD(M, 1, CONVERT(DateTime,Convert(Varchar(8),Replace(rTrim(GC.JoinMonth),'/','') + '01')))) MonthEndDate
							,Convert(Varchar(3),GC.ISOCode) Currency_Code
							,Convert(Varchar(3),'USD') To_Currency_Code
							,Round(1/ExchangeRate, 7) ExchangeRate
							INTO #FXRATES
						From EDW_PREPROD.dbo.LOOKUP_ISO_CURRENCYRATES GC
						Where JoinMonth is NOT NULL
						and GC.JoinMonth <= @strAccPeriod
										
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
						,RDU.PREMIUM Amount
						--,ORGCUR.ORIG_CURR_CD Currency_Code
						,ORGCUR.OLD_ORIG_CURR_CD Currency_Code --SD-337495
						,Convert(Varchar(10), 'OBOX') Transaction_Source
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
						Left Outer Join EDW_PREPROD.Procede.V_RS_DIRECT_UNDERWRITING_OB_AGG RDU -- Get Premium Transactions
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

                                                -- Accounting Period Start & End 
                                                LEFT JOIN EDW_PREPROD.dbo.MAP_TIME MT_FROM
                                                   ON RDU.ACCOUNTED_FROM_DAY__OID=MT_FROM.BE_ID
                                                LEFT JOIN EDW_PREPROD.dbo.MAP_TIME MT_TO
                                                   ON RDU.ACCOUNTED_TO_DAY__OID=MT_TO.BE_ID																																				
				Where --MT_TD.K2PERIOD_OF_TIME>=@dtEDWStartDate And MT_TD.K2PERIOD_OF_TIME<=@dtEDWEndDate -- Entry Date Filter
					PSD.END_DATE = '12/31/9999'
					And isNull(RDU.PREMIUM,0) != 0
					And ATB.END_DATE = '12/31/9999'
					And ATL.END_DATE = '12/31/9999'
					--AND RDU.DIRECT_MSTR_PLCY_OID Like 'L%' view only has OB transactions
					and ATI.END_DATE = '12/31/9999'
					--and MPD.PLCY_NBR !='P01862Q13A'
					AND RDU.AUDIT_NBR IN
                      (
                          SELECT audit_number FROM #missing_rs_audit_numbers_prem
                      )
					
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
						--,ORGCUR.ORIG_CURR_CD Currency_Code
						,ORGCUR.OLD_ORIG_CURR_CD Currency_Code --SD-337495
						,Convert(Varchar(10), 'OBOX') Transaction_Source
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
						Left Outer Join EDW_PREPROD.Procede.V_RS_DIRECT_UNDERWRITING_OB_AGG RDU -- Get Premium Transactions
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

                                                -- Accounting Period Start & End 
                                                LEFT JOIN EDW_PREPROD.dbo.MAP_TIME MT_FROM
                                                   ON RDU.ACCOUNTED_FROM_DAY__OID=MT_FROM.BE_ID
                                                LEFT JOIN EDW_PREPROD.dbo.MAP_TIME MT_TO
                                                   ON RDU.ACCOUNTED_TO_DAY__OID=MT_TO.BE_ID																																				
				Where --	MT_TD.K2PERIOD_OF_TIME>=@dtEDWStartDate And MT_TD.K2PERIOD_OF_TIME<=@dtEDWEndDate -- Entry Date Filter
					PSD.END_DATE = '12/31/9999'
					And isNull(RDU.ACQUISITIONCOST,0) != 0
					And ATB.END_DATE = '12/31/9999'
					And ATL.END_DATE = '12/31/9999'
				--	AND RDU.DIRECT_MSTR_PLCY_OID Like 'L%'
					and ATI.END_DATE = '12/31/9999'
					AND RDU.AUDIT_NBR IN
                      (
                          SELECT audit_number FROM #missing_rs_audit_numbers_acq
                      )
					--and 
     --                   (
     --                               Convert(Varchar(50),RDU.TXN_PROD_DEPT_CD) Collate SQL_Latin1_General_CP1_CI_AS in
     --                               (
     --                                     Select [ProductDepartmentName] From [ETL].[Procede].[Commission_ProdDept_List] Where Active = 1
     --                               )
     --                       --  OR
     --                        --       (RDU.TXN_PROD_DEPT_CD ='C1' AND RDU.REINSDESIGNATIONCODE2 IN ('CARQS' , 'CASXL'))
     --                   OR 
					--	(RDU.REINSDESIGNATIONCODE2 IN ( 'ADRF', 'DFPRX' ))
					--	)
				UNION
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
						,isNull(RDU.COMMISION,0) as Amount
						--,ORGCUR.ORIG_CURR_CD Currency_Code
						,ORGCUR.OLD_ORIG_CURR_CD Currency_Code --SD-337495
						,Convert(Varchar(10), 'OBOX') Transaction_Source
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
				--INTO #OPENBOX_Premium_Transactions_Comm
				--**********************************************************************************
				From EDW_PREPROD.dbo.MAP_POLICY_DIRECT MPD
						Left Outer JOIN EDW_PREPROD.Procede.V_RS_DIRECT_UNDERWRITING_OB_AGG RDU -- Get Premium Transactions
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

                                                -- Accounting Period Start & End 
                                                LEFT JOIN EDW_PREPROD.dbo.MAP_TIME MT_FROM
                                                   ON RDU.ACCOUNTED_FROM_DAY__OID=MT_FROM.BE_ID
                                                LEFT JOIN EDW_PREPROD.dbo.MAP_TIME MT_TO
                                                   ON RDU.ACCOUNTED_TO_DAY__OID=MT_TO.BE_ID																																				
				Where --MT_TD.K2PERIOD_OF_TIME>=@dtEDWStartDate And MT_TD.K2PERIOD_OF_TIME<=@dtEDWEndDate -- Entry Date Filter
					PSD.END_DATE = '12/31/9999'
					And isNull(RDU.COMMISION,0) != 0
					And ATB.END_DATE = '12/31/9999'
					And ATL.END_DATE = '12/31/9999'
					--AND RDU.DIRECT_MSTR_PLCY_OID Like 'L%'
					and ATI.END_DATE = '12/31/9999'
					AND RDU.AUDIT_NBR IN
                      (
                          SELECT audit_number FROM #missing_rs_audit_numbers_comm
                      )
					--and (
					--(RDU.TXN_PROD_DEPT_CD ='C1' AND RDU.REINSDESIGNATIONCODE2 IN ('CARQS' , 'CASXL'))
					--)
                   
				
				
				--Now, Process Asia Allocations but only on Monthly Basis and not on Weekly Basis
				--Check if this is the month-end Load. Only way to know is, if we are loading Dragon Premium, then we are running Monthly Load.
				
				--If @intMonthly > 0 --Commented as part of the change to make the Dragon process weekly
				--Begin

					--We are loading Dragon monthly, which means, this is month-end load.
					--We need to load Asia Allocations for Genius
					--Drop the Temporary Table if it already exists.
					IF  EXISTS 
						(Select Name from tempdb.dbo.sysobjects where ID = Object_ID('tempdb..#OPENBOX_Premium_Transactions_ALLO') AND Type = 'U') 
					BEGIN
						DROP TABLE #OPENBOX_Premium_Transactions_ALLO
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
						)
						
		
				Select
						Convert(Varchar(50),Right(Convert(Varchar(50),RDU.AUDIT_NBR) + '-' + Convert(Varchar(50),RDU.StatsAmtSeq) +  '-' + Convert(Varchar(50),RDU.StatsPostingSeq) +  '-' + Convert(Varchar(50),RDU.StatsHeaderSeq) +  '-' + Convert(Varchar(50),RDU.StatsSecSeq),40)) + Convert(Varchar(10),ALLOCATED_PREM_ID) + '-A' + CONVERT(Varchar(2),allo.layer_number) Business_Object_ID 
						--,MPD.INSRD_CD Inward_Risk_Corp_ID
						,Convert(Varchar(30),ALLO.TRANSACTION_INSURER_CODE) Inward_Risk_Corp_ID
						,Convert(Varchar(24),MPD.PLCY_NBR) As Inward_Risk_ID
						,Convert(Numeric(4,0),Year(MPD.INCEPT__1)) Inward_Risk_UW_Year
						,Convert(Numeric(8,0),Convert(Varchar(15),MPD.INCEPT__1,112)) Inward_Risk_EffectiveDate
						,Convert(Numeric(6,0),Replace(Convert(Varchar(15),MPD.INCEPT__1,108),':','')) Inward_Risk_EffectiveTime
						,Convert(Varchar(50),RDU.TXN_PROD_DEPT_CD) Product_Line_Code -- Updated from PROD_DEPT_CD to PLCY_PROD_DEPT_CD to match with Prod Line Hry Query
						--,Convert(Varchar(50),isNull(RTrim(MPD.PLCY_LOB_CD),'NOMAP')) Coverage_Line_Code
						,Convert(Varchar(50),isNull(RTrim(ATL.TRANSACTION_LINE_OF_BUSIN),'NOMAP')) Coverage_Line_Code
						--THIS APPLIES ONLY TO DRAGON PREMIUM TRANSACTIONS
						,Convert(Varchar(50),'NOMAP') Coverage_Sub_Line_Code
						,Convert(Numeric(4,0),SUBSTRING(ALLO.accountingperiod,1,4)) Booking_Period_Year
						,Convert(Numeric(2,0),SUBSTRING(ALLO.accountingperiod,6,2)) Booking_Period_Period_Month
						,Convert(Numeric(2,0),SUBSTRING(ALLO.accountingperiod,6,2)) Orig_Booking_Period_Month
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
						,ALLO.layer_premium_orig Amount
						,ALLO.originalCurrencyCode Currency_Code
						,Convert(Varchar(10), 'OBOX') Transaction_Source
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
				INTO #OPENBOX_Premium_Transactions_ALLO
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
					And ATL.END_DATE = '12/31/9999'
					AND RDU.DIRECT_MSTR_PLCY_OID Like 'L%'
					and ATI.END_DATE = '12/31/9999'
					and allo.accountingperiod = @strAccPeriod --Commented as part of the change to make the allocation process weekly
					AND allo.creation_date >= @dtEDWStartDate
					AND allo.creation_date < DateAdd(DD,1,@dtEDWEndDate) -- Added as part of the change to make the allocation process weekly
					and allo.creation_date >'4/2/2021'--CAC-35
			--END
				
				
				--correct EXCDO policies
				UPDATE #OPENBOX_Premium_Transactions
				SET EDW_ReInsuranceDesig2 = 'EXCDO'
				WHERE Inward_Risk_ID  collate SQL_Latin1_General_CP1_CI_AS IN
				( select Inward_Risk_ID from ETL.Procede.[EXCDO_Policy_List])
				AND Product_Line_Code IN ('C2' , 'C2E')
                AND Coverage_Line_Code ='C4A'

				IF  EXISTS 
						(Select Name from tempdb.dbo.sysobjects where ID = Object_ID('tempdb..#OPENBOX_Premium_Transactions_ALLO') AND Type = 'U') 
					BEGIN
						UPDATE #OPENBOX_Premium_Transactions_ALLO
						SET EDW_ReInsuranceDesig2 = 'EXCDO'
						WHERE Inward_Risk_ID  collate SQL_Latin1_General_CP1_CI_AS IN
						( select Inward_Risk_ID from ETL.Procede.[EXCDO_Policy_List])
						AND Product_Line_Code IN ('C2' , 'C2E')
						AND Coverage_Line_Code ='C4A'
				END


					IF  EXISTS 
						(Select Name from tempdb.dbo.sysobjects where ID = Object_ID('tempdb..#OPENBOX_Premium_Transactions_ALLO') AND Type = 'U') 
					BEGIN
						--Finally, Query the Temp Table which will be the Source for our Premium Genius Query
						Select * From #OPENBOX_Premium_Transactions
						UNION ALL
						Select A.* From #OPENBOX_Premium_Transactions_ALLO A 
						/*
						LEFT JOIN Sandbox.dbo.ARCH_InwardPremiumData_Sandbox B
					ON A.Inward_Risk_ID collate SQL_Latin1_General_CP1_CI_AS = B.Inward_Risk_ID collate SQL_Latin1_General_CP1_CI_AS
					AND A.Business_Object_ID collate SQL_Latin1_General_CP1_CI_AS =B.Business_Object_ID collate SQL_Latin1_General_CP1_CI_AS
					AND A.Transaction_Source=B.Transaction_Source
					WHERE B.Inward_Risk_ID IS NULL
					*/
						UNION ALL
						Select * From #OPENBOX_Premium_Transactions_Comm
					END
					Else
					Begin
						--Finally, Query the Temp Table which will be the Source for our Premium OPENBOX Query
						Select * From #OPENBOX_Premium_Transactions
						UNION ALL
						Select * From #OPENBOX_Premium_Transactions_Comm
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

