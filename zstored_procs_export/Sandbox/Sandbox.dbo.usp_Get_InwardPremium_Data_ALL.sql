-- Database: Sandbox
-- Schema: dbo
-- Procedure: usp_Get_InwardPremium_Data_ALL

 
 
CREATE Procedure [dbo].[usp_Get_InwardPremium_Data_ALL]
(		@strSource Varchar(10),	
		@dtEDWStartDate DateTime,
		@dtEDWEndDate DateTime
	)
AS
/*
*************************************************************************************************
* Database Name: ETL
* Procedure Name: Procede.usp_Get_InwardPremium_Data
* Description: Gets the EDW Data for Inward Premiums
* Input Parameters:	@dtEDWStartDate,@dtEDWEndDate
* Output Parameters: None. Returns a Data Resultset

Execution:
	Exec Procede.usp_Get_InwardPremium_Data_FIRSTGEN '01-Mar-2010','05-Mar-2010'
	
* Version History:
* -----------------------------------------------------------------------------------------------------------
* Date		Name				Version			Comments
* -----------------------------------------------------------------------------------------------------------
* 08/04/17	MAS			1.00			Initial Script  -  separated from Procede.usp_Get_InwardPremium_Data
* 11/01/18  MAS			1.01			VAULT added, ATT_TXN_TYPE_EDW table  is being used
* 12/04/19  MAS			1.02			Drop the '-' from Transaction ID to reduce the length of the column
* 12/082021 MAS							Update proc to use _EDW tables instead of kaido att_ tables
* 12/22/21  MAS							Added 'FCL_HK' to the June renewal for PREMIUM
* 20220324      Brent Dej                       Populate accounting period start/end dates from transaction (rather than policy period)
* 20240523  MAS							Added new source 18 for PREMIUM AUC
* 20241205  MAS							LOB Added for PREMIUM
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


	
	Declare @dtEDWCatchUpDate DateTime
	SELECT 	 @dtEDWCatchUpDate = DateAdd( dd , -1, @dtEDWStartDate)

	Declare @intMonthly Int
	Select @intMonthly = COUNT(*) From ETL.Procede.InwardBridge_Control Where SourceSystem='Dragon' and BridgeType_ID=2 and ProcedeLoadFlag = 0


BEGIN TRY
	BEGIN TRANSACTION



				IF @strSource = 'ALL'
				BEGIN

					--Drop the Temporary Table if it already exists.
					IF  EXISTS 
						(Select Name from tempdb.dbo.sysobjects where ID = Object_ID('tempdb..#Premium_Transactions') AND Type = 'U') 
					BEGIN
						DROP TABLE #Premium_Transactions
					END

							
					IF  EXISTS 
						(Select Name from tempdb.dbo.sysobjects where ID = Object_ID('tempdb..#missing_rs_audit_numbers') AND Type = 'U') 
					BEGIN
						DROP TABLE #missing_rs_audit_numbers
					END


					--Vault rev codes 03/10/2020
					--IF  EXISTS 
					--	(Select Name from tempdb.dbo.sysobjects where ID = Object_ID('tempdb..#missing_rs_audit_numbers_vault_rev') AND Type = 'U') 
					--BEGIN
					--	DROP TABLE #missing_rs_audit_numbers_vault_rev
					--END

				
					--PREMIUM 03/10/2020
					IF  EXISTS 
						(Select Name from tempdb.dbo.sysobjects where ID = Object_ID('tempdb..#missing_rs_audit_numbers_premium') AND Type = 'U') 
					BEGIN
						DROP TABLE #missing_rs_audit_numbers_premium
					END

						
					-- Missing Audits - all - Premium is excluded
					SELECT DISTINCT RDU.AUDIT_NBR AS audit_number
					INTO #missing_rs_audit_numbers
					FROM EDW_PREPROD.WHSUSR.RS_DIRECT_UNDERWRITING RDU
					LEFT OUTER JOIN Sandbox.dbo.ARCH_InwardPremiumData_Sandbox  ARCH ON 
						Convert(Varchar(50),Right(Convert(Varchar(50),RDU.AUDIT_NBR) + '-' + Convert(Varchar(50),RDU.StatsAmtSeq) +  '-' + Convert(Varchar(50),RDU.StatsPostingSeq) +  '-' + Convert(Varchar(50),RDU.StatsHeaderSeq) +  '-' + Convert(Varchar(50),RDU.StatsSecSeq),40)) 
						collate SQL_Latin1_General_CP1_CI_AS = ARCH.Business_Object_ID  
					Left Outer Join EDW_PREPROD.dbo.MAP_TIME MT_TD -- Entry Date
								ON RDU.ENTRY_DATE_DAY__OID=MT_TD.BE_ID
					WHERE source_key  IN --in (9,10,11) --Transaction_Source='FIRSTG', 'WEBSURE'
					( select source_key  from Insight.dbo.sources
						INNER JOIN ETL.Procede.InwardBridgeSource InwSource 
						ON CASE LEFT(source_name,4) WHEN 'FGEN' THEN 'FIRSTGEN' ELSE source_name END = InwSource.InwardBridgeSource_EDW AND InwSource.[ActiveFlag] =1
						and source_key not IN (1,2,3) )
					And isNull(RDU.PREMIUM,0) != 0
					And MT_TD.K2PERIOD_OF_TIME <= @dtEDWEndDate
					and MT_TD.K2PERIOD_OF_TIME >= @dtEDWStartDate -25
					and ARCH.Business_Object_ID is NULL
					

					-- Missing Audits - PREMIUM only
					SELECT DISTINCT RDU.AUDIT_NBR AS audit_number
					INTO #missing_rs_audit_numbers_premium
					FROM EDW_PREPROD.WHSUSR.RS_DIRECT_UNDERWRITING RDU
					JOIN EDW_PREPROD.dbo.MAP_POLICY_DIRECT MPD
						on RDU.DIRECT_MSTR_PLCY_OID = MPD.BE_ID
					JOIN EDW_PREPROD.dbo.MAP_TRANSACTION_LOB_EDW ATL ON RDU.TRANSACTION_LOB_OID = ATL.BE_ID AND ATL.END_DATE ='12/31/9999'
					LEFT OUTER JOIN Sandbox.dbo.ARCH_InwardPremiumData_Sandbox  ARCH ON 
						Convert(Varchar(50),Right(Convert(Varchar(50),RDU.AUDIT_NBR) + '-' + Convert(Varchar(50),RDU.StatsAmtSeq) +  '-' + Convert(Varchar(50),RDU.StatsPostingSeq) +  '-' + Convert(Varchar(50),RDU.StatsHeaderSeq) +  '-' + Convert(Varchar(50),RDU.StatsSecSeq),40)) 
						collate SQL_Latin1_General_CP1_CI_AS = ARCH.Business_Object_ID  
					Left Outer Join EDW_PREPROD.dbo.MAP_TIME MT_TD -- Entry Date
								ON RDU.ENTRY_DATE_DAY__OID=MT_TD.BE_ID
					WHERE RDU.source_key  IN (5,6,7,18)  --PREMIUM 
					And (MPD.INCEPT__1 >= '04/01/2020' )  
					And ( 
						(RDU.TXN_PROD_DEPT_CD IN ('C8', 'C8H', 'CMOT', 'CWC','C8FAS','C8L') )
						OR
						(RDU.TXN_PROD_DEPT_CD IN ('CP1' ,'PP2')
						AND 
						ATL.TRANSACTION_LINE_OF_BUSIN IN ('CAP','CIT','CSV','WWC','CMCS_HK','CMCC_HK','CMC_HK','AEC_HK','PWW'))
						)
					And isNull(RDU.PREMIUM,0) != 0
					And MT_TD.K2PERIOD_OF_TIME <= @dtEDWEndDate
					and MT_TD.K2PERIOD_OF_TIME >= @dtEDWStartDate -25
					and ARCH.Business_Object_ID is NULL
					
					UNION
					--May 2020 Renewals
					SELECT DISTINCT RDU.AUDIT_NBR AS audit_number
					--INTO #missing_rs_audit_numbers_premium2
					FROM EDW_PREPROD.WHSUSR.RS_DIRECT_UNDERWRITING RDU
					JOIN EDW_PREPROD.dbo.MAP_POLICY_DIRECT MPD
						on RDU.DIRECT_MSTR_PLCY_OID = MPD.BE_ID
					JOIN EDW_PREPROD.dbo.MAP_TRANSACTION_LOB_EDW ATL ON RDU.TRANSACTION_LOB_OID = ATL.BE_ID AND ATL.END_DATE ='12/31/9999'
					LEFT OUTER JOIN Sandbox.dbo.ARCH_InwardPremiumData_Sandbox  ARCH ON 
						Convert(Varchar(50),Right(Convert(Varchar(50),RDU.AUDIT_NBR) + '-' + Convert(Varchar(50),RDU.StatsAmtSeq) +  '-' + Convert(Varchar(50),RDU.StatsPostingSeq) +  '-' + Convert(Varchar(50),RDU.StatsHeaderSeq) +  '-' + Convert(Varchar(50),RDU.StatsSecSeq),40)) 
						collate SQL_Latin1_General_CP1_CI_AS = ARCH.Business_Object_ID  
					Left Outer Join EDW_PREPROD.dbo.MAP_TIME MT_TD -- Entry Date
								ON RDU.ENTRY_DATE_DAY__OID=MT_TD.BE_ID
					WHERE RDU.source_key  IN (5,6,7,18)  --PREMIUM 
					And (MPD.INCEPT__1 >= '05/01/2020' )  
					AND (
						(RDU.TXN_PROD_DEPT_CD IN ('C2','C4PA'))
						OR
						(RDU.TXN_PROD_DEPT_CD='CP1' AND ATL.TRANSACTION_LINE_OF_BUSIN IN 
						('APAG','APAI','ADOR','AEOA','AFG','AFG_HK','APF','APB','ASD_HK','ASI_HK','ASIB_HK','PBE'))
						OR
						(RDU.TXN_PROD_DEPT_CD='PP2' AND ATL.TRANSACTION_LINE_OF_BUSIN IN ('APA_HK','APAG'))
						OR
						(RDU.TXN_PROD_DEPT_CD='CP2' AND ATL.TRANSACTION_LINE_OF_BUSIN ='APAG')
						)
					And isNull(RDU.PREMIUM,0) != 0
					And MT_TD.K2PERIOD_OF_TIME <= @dtEDWEndDate
					and MT_TD.K2PERIOD_OF_TIME >= @dtEDWStartDate -25
					and ARCH.Business_Object_ID is NULL
					
					UNION
					--June 2020 Renewals
					SELECT DISTINCT RDU.AUDIT_NBR AS audit_number
					--INTO #missing_rs_audit_numbers_premium2
					FROM EDW_PREPROD.WHSUSR.RS_DIRECT_UNDERWRITING RDU
					JOIN EDW_PREPROD.dbo.MAP_POLICY_DIRECT MPD
						on RDU.DIRECT_MSTR_PLCY_OID = MPD.BE_ID
					JOIN EDW_PREPROD.dbo.MAP_TRANSACTION_LOB_EDW ATL ON RDU.TRANSACTION_LOB_OID = ATL.BE_ID AND ATL.END_DATE ='12/31/9999'
					LEFT OUTER JOIN Sandbox.dbo.ARCH_InwardPremiumData_Sandbox  ARCH ON 
						Convert(Varchar(50),Right(Convert(Varchar(50),RDU.AUDIT_NBR) + '-' + Convert(Varchar(50),RDU.StatsAmtSeq) +  '-' + Convert(Varchar(50),RDU.StatsPostingSeq) +  '-' + Convert(Varchar(50),RDU.StatsHeaderSeq) +  '-' + Convert(Varchar(50),RDU.StatsSecSeq),40)) 
						collate SQL_Latin1_General_CP1_CI_AS = ARCH.Business_Object_ID  
					Left Outer Join EDW_PREPROD.dbo.MAP_TIME MT_TD -- Entry Date
								ON RDU.ENTRY_DATE_DAY__OID=MT_TD.BE_ID
					WHERE RDU.source_key  IN (5,6,7,18)  --PREMIUM 
					And (MPD.INCEPT__1 >= '06/01/2020' ) 
					AND (
						(RDU.TXN_PROD_DEPT_CD IN ('CEAR','P1'))
						OR
						(
						(RDU.TXN_PROD_DEPT_CD IN ( 'CP1','PP1','PP2','CP2')) 
						AND (ATL.TRANSACTION_LINE_OF_BUSIN IN (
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
					And isNull(RDU.PREMIUM,0) != 0
					And MT_TD.K2PERIOD_OF_TIME <= @dtEDWEndDate
					and MT_TD.K2PERIOD_OF_TIME >= @dtEDWStartDate -25
					and ARCH.Business_Object_ID is NULL

					UNION
					--November 2020 Renewals
					SELECT DISTINCT RDU.AUDIT_NBR AS audit_number
					--INTO #missing_rs_audit_numbers_premium2
					FROM EDW_PREPROD.WHSUSR.RS_DIRECT_UNDERWRITING RDU
					JOIN EDW_PREPROD.dbo.MAP_POLICY_DIRECT MPD
						on RDU.DIRECT_MSTR_PLCY_OID = MPD.BE_ID
					JOIN EDW_PREPROD.dbo.MAP_TRANSACTION_LOB_EDW ATL ON RDU.TRANSACTION_LOB_OID = ATL.BE_ID AND ATL.END_DATE ='12/31/9999'
					LEFT OUTER JOIN Sandbox.dbo.ARCH_InwardPremiumData_Sandbox  ARCH ON 
						Convert(Varchar(50),Right(Convert(Varchar(50),RDU.AUDIT_NBR) + '-' + Convert(Varchar(50),RDU.StatsAmtSeq) +  '-' + Convert(Varchar(50),RDU.StatsPostingSeq) +  '-' + Convert(Varchar(50),RDU.StatsHeaderSeq) +  '-' + Convert(Varchar(50),RDU.StatsSecSeq),40)) 
						collate SQL_Latin1_General_CP1_CI_AS = ARCH.Business_Object_ID  
					Left Outer Join EDW_PREPROD.dbo.MAP_TIME MT_TD -- Entry Date
								ON RDU.ENTRY_DATE_DAY__OID=MT_TD.BE_ID
					WHERE RDU.source_key  IN (5,6,7,18)  --PREMIUM 
					And (MPD.INCEPT__1 >= '11/01/2020' )  
					AND (RDU.TXN_PROD_DEPT_CD IN ( 'C1','C3','MIP')) 
					And isNull(RDU.PREMIUM,0) != 0
					And MT_TD.K2PERIOD_OF_TIME <= @dtEDWEndDate
					and MT_TD.K2PERIOD_OF_TIME >= @dtEDWStartDate -25
					and ARCH.Business_Object_ID is NULL
					
					--VAULT REV code 03/10/2020
					--SELECT DISTINCT RDU.AUDIT_NBR AS audit_number
					--INTO #missing_rs_audit_numbers_vault_rev
					--FROM EDW_PREPROD.WHSUSR.RS_DIRECT_UNDERWRITING RDU
					----LEFT OUTER JOIN EDW_PREPROD.dbo.MAP_POLICY_DIRECT MPD
					----	on RDU.DIRECT_MSTR_PLCY_OID = MPD.BE_ID
					--LEFT OUTER JOIN [ETL].[Procede].[ARCH_InwardPremiumData]  ARCH ON 
					--Convert(Varchar(50),Right(Convert(Varchar(50),RDU.AUDIT_NBR) + '-' + Convert(Varchar(50),RDU.StatsAmtSeq) +  '-' + Convert(Varchar(50),RDU.StatsPostingSeq) +  '-' + Convert(Varchar(50),RDU.StatsHeaderSeq) +  '-' + Convert(Varchar(50),RDU.StatsSecSeq),40)+ '_V') 
					--	collate SQL_Latin1_General_CP1_CI_AS = ARCH.Business_Object_ID  
					--Left Outer Join EDW_PREPROD.dbo.MAP_TIME MT_TD -- Entry Date
					--			ON RDU.ENTRY_DATE_DAY__OID=MT_TD.BE_ID
					--Left Outer Join	[EDW_PREPROD].[dbo].[ATT_REV_CD_EDW] REV
					--			ON RDU.REV_CD_OID=REV.BE_ID
					--WHERE 
					--RDU.source_key = 12 --Transaction_Source='VAULT'
					--And isNull(RDU.TRANSACTION_Amount,0) != 0
					--And MT_TD.K2PERIOD_OF_TIME <= @dtEDWEndDate
					--and MT_TD.K2PERIOD_OF_TIME >= @dtEDWStartDate -25
					--And REV.REV_CD_CD IN ( 'VLT_HSB_HSP_FEE', 'VLT_HSB_SLP_FEE', 'VLT_HSB_CP_FEE')
					--and ARCH.Business_Object_ID is NULL
				
				
					;With FX_CTE as 
					(
						SELECT 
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

					SELECT
							Convert(Varchar(50),Right(Convert(Varchar(50),RDU.AUDIT_NBR) + '-' + Convert(Varchar(50),RDU.StatsAmtSeq) +  '-' + Convert(Varchar(50),RDU.StatsPostingSeq) +  '-' + Convert(Varchar(50),RDU.StatsHeaderSeq) +  '-' + Convert(Varchar(50),RDU.StatsSecSeq),40)) Business_Object_ID 
							--,MPD.INSRD_CD Inward_Risk_Corp_ID
							,Convert(Varchar(30),ATI.TRANSACTION_INSURER_CODE) Inward_Risk_Corp_ID
							,Convert(Varchar(24),MPD.PLCY_NBR) As Inward_Risk_ID
							,Convert(Numeric(4,0),Year(MPD.INCEPT__1)) Inward_Risk_UW_Year
							,Convert(Numeric(8,0),Convert(Varchar(15),MPD.INCEPT__1,112)) Inward_Risk_EffectiveDate
							,0 Inward_Risk_EffectiveTime
							--,Convert(Numeric(6,0),Replace(Convert(Varchar(15),MPD.INCEPT__1,108),':','')) Inward_Risk_EffectiveTime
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
							,Convert(Varchar(10),InwardBridgeSource_Procede) Transaction_Source
							--,Convert(Varchar(10), 'GENIUS') Transaction_Source
							,Convert(Numeric(8,0),Convert(Varchar(15),MT_FROM.K2PERIOD_OF_TIME,112)) Accounting_Period_Start_Date
							,Convert(Numeric(6,0),Replace(Convert(Varchar(15),0,108),':','')) Accounting_Period_Start_Time
							,Convert(Numeric(8,0),Case -- If the Year is greater than 2099, set the year to 2099 as Procede has a upper limit of 2099
										When Year(MT_TO.K2PERIOD_OF_TIME) > 2099 Then Convert(Numeric(8,0),'2099' + SUBSTRING(Convert(Varchar(15),MT_TO.K2PERIOD_OF_TIME,112),5,4))
										Else Convert(Numeric(8,0),Convert(Varchar(15),MT_TO.K2PERIOD_OF_TIME,112))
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
							,Convert(Varchar(10),(Convert(Varchar(50),REPLACE(Replace(RDU.AUDIT_NBR,'.',''), '-','')) + CASE MPD.POLICY_SOURCE WHEN 'GENIUS' THEN Convert(Varchar(50),RDU.StatsSecSeq) ELSE '' END)) UDF_21_TransactionID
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
							,Convert(Varchar(5),'') as UDF_15_Master_Indicator	--Not AWW Policy
							,Convert(Varchar(30),ATB.TXN_BRCH_CD) as EDW_Affiliate_Branch, --Not AWW Policy
								Convert(Varchar(100),UPPER(ATP.PGM_PROGRAM_MANAGER)) as EDW_Program_Indicator,
								Convert(Varchar(100),UPPER(ATP.DR_SUBPROGRAM)) as EDW_Other_Indicator																		
					--******************Can be Converted to Permanent Table Later***********************
					INTO #Premium_Transactions
					--**********************************************************************************
					From EDW_PREPROD.dbo.MAP_POLICY_DIRECT MPD
						INNER JOIN ETL.Procede.InwardBridgeSource InwSource 
							ON MPD.POLICY_SOURCE collate SQL_Latin1_General_CP1_CI_AS = InwSource.InwardBridgeSource_EDW AND InwSource.[ActiveFlag] =1 
							Left Outer Join EDW_PREPROD.WHSUSR.RS_DIRECT_UNDERWRITING RDU -- Get Premium Transactions
								on RDU.DIRECT_MSTR_PLCY_OID = MPD.BE_ID
							Left Outer Join EDW_PREPROD.dbo.MAP_TIME MT -- GEt Accounting Dates
								on MT.BE_ID = RDU.ACCOUNTING_DAY__OID
							Left Outer Join EDW_PREPROD.dbo.ATT_PLCY_SECT_DET_EDW PSD -- Get Occurance Limit
								on PSD.BE_ID = MPD.PLCY_SECT_DET And PSD.END_DATE = '12/31/9999'
							lEFT OUTER JOIN EDW_PREPROD.dbo.MAP_ORIGINAL_CURRENCY ORGCUR -- Get Original Currency
								on ORGCUR.BE_ID = RDU.ORIG_ORIG_CURR_OID
							Left Outer Join EDW_PREPROD.dbo.ATT_TXN_TYPE_EDW MTT -- Get Transaction Type
								on MTT.BE_ID = RDU.TXN_TYPE_OID
							Left Outer Join EDW_PREPROD.dbo.MAP_TIME MT_TD -- GEt Entry Date
								ON RDU.ENTRY_DATE_DAY__OID=MT_TD.BE_ID
							Left Outer Join EDW_PREPROD.DBO.ATT_PLCY_EDW ATP -- Get ReInsurance Designation
								ON ATP.MSTR_PLCY_CD = MPD.MSTR_PLCY_CD
							Left Outer Join EDW_PREPROD.dbo.ATT_TXN_BRCH ATB
								on ATB.BE_ID	= RDU.TXN_BRCH_OID And ATB.END_DATE = '12/31/9999'
							--Left Outer Join EDW_PREPROD.dbo.ATT_TRANSACTION_INSURER ATI
							Left Outer Join  [EDW_PREPROD].[dbo].MAP_TRANSACTION_INSURER_EDW ATI
								on ATI.BE_ID = RDU.TRANSACTION_INSURER_OID and ATI.END_DATE = '12/31/9999'
							--Left Outer Join EDW_PREPROD.dbo.ATT_TRANSACTION_LOB ATL
							--		on ATL.BE_ID 	= RDU.TRANSACTION_LOB_OID
							LEFT Outer JOIN EDW_PREPROD.dbo.MAP_TRANSACTION_LOB_EDW ATL ON RDU.TRANSACTION_LOB_OID = ATL.BE_ID AND ATL.END_DATE ='12/31/9999'
							LEFT Outer Join	[EDW_PREPROD].[dbo].[ATT_REV_CD_EDW] REV
									ON RDU.REV_CD_OID=REV.BE_ID
							--AWW Table - no need
							--	Left Outer Join EDW_PREPROD.dbo.ATT_PLCY_AFFILIATE_EDW APAE
							--		on APAE.PLCY_NBR = ATP.PLCY_NBR Collate Latin1_General_CI_AI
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

																																													
					Where --MPD.POLICY_SOURCE IN ( 'FIRSTGEN', 'WEBSURE','STEADFAST') 
						--use Transaction date
						--AND MT_TD.K2PERIOD_OF_TIME>=@dtEDWStartDate And MT_TD.K2PERIOD_OF_TIME<=@dtEDWEndDate -- Entry Date Filter
						--#missing_rs_audit_numbers is being used instead 
						
						isNull(RDU.PREMIUM,0) != 0
						And MTT.TXN_TYPE_CD != 'CED'
						And REV.REV_CD_CD NOT IN ( 'FSL', 'TRR')
						AND RDU.AUDIT_NBR IN
						  (
							  SELECT audit_number FROM #missing_rs_audit_numbers
							  UNION
							  SELECT audit_number FROM #missing_rs_audit_numbers_premium
						  )
			
				-- VAULT specific REV codes
				--IF  EXISTS 
				--	(Select Name from tempdb.dbo.sysobjects where ID = Object_ID('tempdb..#Vault_rev_Transactions') AND Type = 'U') 
				--BEGIN
				--	DROP TABLE #Vault_rev_Transactions
				--END

				--;With FX_CTE as 
				--	(
				--			SELECT 
				--					ROW_NUMBER() OVER (PARTITION BY ISOCode,ExchangeRate ORDER BY JoinMonth Desc) as RowNumb
				--					,CONVERT(DateTime,Convert(Varchar(8),Replace(rTrim(GC.JoinMonth),'/','') + '01')) MonthStartDate
				--					,DATEADD(DD, -1, DATEADD(M, 1, CONVERT(DateTime,Convert(Varchar(8),Replace(rTrim(GC.JoinMonth),'/','') + '01')))) MonthEndDate
				--					,Convert(Varchar(3),GC.ISOCode) Currency_Code
				--					,Convert(Varchar(3),'USD') To_Currency_Code
				--					,ExchangeRate
				--				From EDW_PREPROD.dbo.LOOKUP_ISO_CURRENCYRATES GC
				--				Where JoinMonth is NOT NULL
				--				and GC.JoinMonth <= @strAccPeriod
				--	)

				
				--	SELECT
				--			Convert(Varchar(50),Right(Convert(Varchar(50),RDU.AUDIT_NBR) + '-' + Convert(Varchar(50),RDU.StatsAmtSeq) +  '-' + Convert(Varchar(50),RDU.StatsPostingSeq) +  '-' + Convert(Varchar(50),RDU.StatsHeaderSeq) +  '-' + Convert(Varchar(50),RDU.StatsSecSeq),40)+ '_V') Business_Object_ID 
				--			--,MPD.INSRD_CD Inward_Risk_Corp_ID
				--			,Convert(Varchar(30),ATI.TRANSACTION_INSURER_CODE) Inward_Risk_Corp_ID
				--			,Convert(Varchar(24),MPD.PLCY_NBR) As Inward_Risk_ID
				--			,Convert(Numeric(4,0),Year(MPD.INCEPT__1)) Inward_Risk_UW_Year
				--			,Convert(Numeric(8,0),Convert(Varchar(15),MPD.INCEPT__1,112)) Inward_Risk_EffectiveDate
				--			,0 Inward_Risk_EffectiveTime
				--			--,Convert(Numeric(6,0),Replace(Convert(Varchar(15),MPD.INCEPT__1,108),':','')) Inward_Risk_EffectiveTime
				--			--,Convert(Varchar(50),MPD.PLCY_PROD_DEPT_CD) Product_Line_Code -- Updated from PROD_DEPT_CD to PLCY_PROD_DEPT_CD to match with Prod Line Hry Query
				--			,Convert(Varchar(50),RDU.TXN_PROD_DEPT_CD) Product_Line_Code 
				--			--,Convert(Varchar(50),isNull(RTrim(MPD.PLCY_LOB_CD),'NOMAP')) Coverage_Line_Code
				--			,Convert(Varchar(50),isNull(RTrim(ATL.TRANSACTION_LINE_OF_BUSIN),'NOMAP')) Coverage_Line_Code
				--			--THIS APPLIES ONLY TO DRAGON PREMIUM TRANSACTIONS
				--			,Convert(Varchar(50),'NOMAP') Coverage_Sub_Line_Code
				--			,Convert(Numeric(4,0),Year(MT.K2PERIOD_OF_TIME)) Booking_Period_Year
				--			,Convert(Numeric(2,0),
				--			CASE
				--				When Year(MT.K2PERIOD_OF_TIME) >= 2010 THEN
				--						Replicate('0',2-len(Month(MT.K2PERIOD_OF_TIME))) + Convert(Varchar(2),Month(MT.K2PERIOD_OF_TIME))
				--				Else
				--					CASE
				--						WHEN Month(MT.K2PERIOD_OF_TIME) IN (1,2,3) Then '03'
				--						WHEN Month(MT.K2PERIOD_OF_TIME) IN (4,5,6) Then '06'
				--						WHEN Month(MT.K2PERIOD_OF_TIME) IN (7,8,9) Then '09'
				--						WHEN Month(MT.K2PERIOD_OF_TIME) IN (10,11,12) Then '12'
				--					END
				--			End) Booking_Period_Period_Month
				--			,Convert(Numeric(2,0),Replicate('0',2-len(Month(MT.K2PERIOD_OF_TIME))) + Convert(Varchar(2),Month(MT.K2PERIOD_OF_TIME))) Orig_Booking_Period_Month
				--			,MT_TD.K2PERIOD_OF_TIME DirectEntryDate
				--			,Convert(Numeric(8,0),Convert(Varchar(15),isNULL(SQ.MonthStartDate,MT_TD.K2PERIOD_OF_TIME),112)) Direct_Entry_Date
				--			,Convert(Numeric(6,0),Replace(Convert(Varchar(15),isNULL(SQ.MonthStartDate,MT_TD.K2PERIOD_OF_TIME),108),':','')) Direct_Entry_Time
				--			--,MTT.TXN_TYPE_CD Trasaction_Type_Code
				--			,CASE
				--				When MTT.TXN_TYPE_CD = 'XYZ' THEN MTT.TXN_TYPE_CD
				--				Else 'PRM'
				--			END   Trasaction_Type_Code
				--			,RDU.TRANSACTION_Amount Amount
				--			,ORGCUR.ORIG_CURR_CD Currency_Code
				--			,Convert(Varchar(10), 'VAULT') Transaction_Source
				--			,Convert(Numeric(8,0),Convert(Varchar(15),MPD.INCEPT__1,112)) Accounting_Period_Start_Date
				--			,Convert(Numeric(6,0),Replace(Convert(Varchar(15),0,108),':','')) Accounting_Period_Start_Time
				--			,Convert(Numeric(8,0),
				--					Case -- If the Year is greater than 2099, set the year to 2099 as Procede has a upper limit of 2099
				--						When Year(MPD.Exp__1) > 2099 Then Convert(Numeric(8,0),'2099' + SUBSTRING(Convert(Varchar(15),MPD.Exp__1,112),5,4))
				--						Else Convert(Numeric(8,0),Convert(Varchar(15),MPD.Exp__1,112))
				--					End ) Accounting_Period_End_Date
				--			,Convert(Numeric(6,0),Replace(Convert(Varchar(15),0,108),':','')) Accounting_Period_End_Time
				--			,MPD.MSTR_PLCY_CD
				--			,MPD.RISK_LOC_ST_NAME Risk_Location_State
				--			,CASE WHEN MPD.RISK_LOC_ST_CD ='Not classified at this level' THEN '-9999' Else MPD.RISK_LOC_ST_CD END Risk_Location_State_Code
				--			,UPPER(MPD.ASSRD_ST) ASSRD_ST
				--			,Convert(Varchar(5),'0') UDF_2_Layer_No
				--			,1 UseFlag
				--			,9 DRW_Stg
				--			,'Direct' DataSrc
				--			,Convert(Varchar(10),(Convert(Varchar(50),REPLACE(Replace(RDU.AUDIT_NBR,'.',''), '-','')) + CASE MPD.POLICY_SOURCE WHEN 'GENIUS' THEN Convert(Varchar(50),RDU.StatsSecSeq) ELSE '' END)) UDF_21_TransactionID
				--			,Convert(Varchar(255),ATP.SUBTREATYALLOC) EDW_UDF_6_Treaty_Alloc
				--			,Convert(Varchar(5),
				--					Case
				--						When UPPER(ATP.CONSTRUCTION) = 'YES' Then 'Yes'
				--						Else 'No'
				--					End
				--					) UDF_12_ConstructionInd	
				--			,PSD.OCC_LIMIT  Inward_Risk_Limit_Amount	
				--			,Convert(Varchar(100),RTRIM(RDU.REINSDESIGNATIONCODE1)) EDW_ReInsuranceDesig
				--			,Convert(Varchar(100),RTRIM(CASE WHEN RDU.REINSDESIGNATIONCODE2 = '11 GPE' Then Replace(RDU.REINSDESIGNATIONCODE2,' ','') ELSE LEFT(RDU.REINSDESIGNATIONCODE2,5) END)) EDW_ReInsuranceDesig2
				--			,Convert(Varchar(5),
				--			CASE
				--				When ATP.DR_PUBLICFLAG is NULL or ATP.DR_PUBLICFLAG = 'Uncoded' or ATP.DR_PUBLICFLAG = '' Then 'U'
				--				Else ATP.DR_PUBLICFLAG
				--			END
				--			) UDF_1_Financial_Type
				--			,Convert(Varchar(30),ATB.TXN_BRCH_CD) EDW_Profit_Center_Code
				--			,Convert(Varchar(5),'') as UDF_15_Master_Indicator	--Not AWW Policy
				--			,Convert(Varchar(30),ATB.TXN_BRCH_CD) as EDW_Affiliate_Branch, --Not AWW Policy
				--				Convert(Varchar(100),UPPER(ATP.PGM_PROGRAM_MANAGER)) as EDW_Program_Indicator,
				--				Convert(Varchar(100),UPPER(ATP.DR_SUBPROGRAM)) as EDW_Other_Indicator																		
				--	INTO #Vault_rev_Transactions
				--	From EDW_PREPROD.dbo.MAP_POLICY_DIRECT MPD
				--		INNER JOIN ETL.Procede.InwardBridgeSource InwSource 
				--			ON MPD.POLICY_SOURCE collate SQL_Latin1_General_CP1_CI_AS = InwSource.InwardBridgeSource_EDW AND InwSource.[ActiveFlag] =1 
				--			Left Outer Join EDW_PREPROD.WHSUSR.RS_DIRECT_UNDERWRITING RDU -- Get Premium Transactions
				--				on RDU.DIRECT_MSTR_PLCY_OID = MPD.BE_ID
				--			Left Outer Join EDW_PREPROD.dbo.MAP_TIME MT -- GEt Accounting Dates
				--				on MT.BE_ID = RDU.ACCOUNTING_DAY__OID
				--			Left Outer Join EDW_PREPROD.dbo.ATT_PLCY_SECT_DET_EDW PSD -- Get Occurance Limit
				--				on PSD.BE_ID = MPD.PLCY_SECT_DET And PSD.END_DATE = '12/31/9999'
				--			lEFT OUTER JOIN EDW_PREPROD.dbo.MAP_ORIGINAL_CURRENCY ORGCUR -- Get Original Currency
				--				on ORGCUR.BE_ID = RDU.ORIG_ORIG_CURR_OID
				--			Left Outer Join EDW_PREPROD.dbo.ATT_TXN_TYPE_EDW MTT -- Get Transaction Type
				--				on MTT.BE_ID = RDU.TXN_TYPE_OID
				--			Left Outer Join EDW_PREPROD.dbo.MAP_TIME MT_TD -- GEt Entry Date
				--				ON RDU.ENTRY_DATE_DAY__OID=MT_TD.BE_ID
				--			Left Outer Join EDW_PREPROD.DBO.ATT_PLCY_EDW ATP -- Get ReInsurance Designation
				--				ON ATP.MSTR_PLCY_CD = MPD.MSTR_PLCY_CD
				--			Left Outer Join EDW_PREPROD.dbo.ATT_TXN_BRCH ATB
				--				on ATB.BE_ID	= RDU.TXN_BRCH_OID And ATB.END_DATE = '12/31/9999'
				--			--Left Outer Join EDW_PREPROD.dbo.ATT_TRANSACTION_INSURER ATI
				--			Left Outer Join  [EDW_PREPROD].[dbo].MAP_TRANSACTION_INSURER_EDW ATI
				--				on ATI.BE_ID = RDU.TRANSACTION_INSURER_OID and ATI.END_DATE = '12/31/9999'
				--			--Left Outer Join EDW_PREPROD.dbo.ATT_TRANSACTION_LOB ATL
				--			--		on ATL.BE_ID 	= RDU.TRANSACTION_LOB_OID
				--			LEFT Outer JOIN EDW_PREPROD.dbo.MAP_TRANSACTION_LOB_EDW ATL ON RDU.TRANSACTION_LOB_OID = ATL.BE_ID AND ATL.END_DATE ='12/31/9999'
				--			Left Outer Join	[EDW_PREPROD].[dbo].[ATT_REV_CD_EDW] REV
				--				ON RDU.REV_CD_OID=REV.BE_ID
				--			Left Outer Join
				--				(
				--					select * from FX_CTE where RowNumb = 1
				--				) SQ
				--			on SQ.Currency_Code = ORGCUR.ORIG_CURR_CD And RDU.FINANCIALS_EXCHANGE_RATE = SQ.ExchangeRate
																																													
				--	Where isNull(RDU.TRANSACTION_Amount,0) != 0
				--		And	PSD.END_DATE = '12/31/9999'
				--		And ATB.END_DATE = '12/31/9999'
				--		AND MPD.POLICY_SOURCE='VAULT'
				--		and ATI.END_DATE = '12/31/9999'
				--		And ATL.END_DATE = '12/31/9999'
				--		And MTT.TXN_TYPE_CD != 'CED'
				--		And REV.REV_CD_CD IN  ( 'VLT_HSB_HSP_FEE', 'VLT_HSB_SLP_FEE', 'VLT_HSB_CP_FEE')
				--		AND RDU.AUDIT_NBR IN
    --                  (
    --                      SELECT audit_number FROM #missing_rs_audit_numbers_vault_rev
    --                  )
					
			
	
			END
			
			ELSE If @strSource = 'PREMIUM'
			--special handling for Premium
			BEGIN
				IF  EXISTS 
					(Select Name from tempdb.dbo.sysobjects where ID = Object_ID('tempdb..#missing_rs_audit_numbers_premium_src') AND Type = 'U') 
					BEGIN
						DROP TABLE #missing_rs_audit_numbers_premium_src
					END

					IF  EXISTS 
					(Select Name from tempdb.dbo.sysobjects where ID = Object_ID('tempdb..#Premium_Transactions_src_prm') AND Type = 'U') 
					BEGIN
						DROP TABLE #Premium_Transactions_src_prm
					END

					-- Missing Audits - PREMIUM only - by source
					SELECT DISTINCT RDU.AUDIT_NBR AS audit_number
					INTO #missing_rs_audit_numbers_premium_src
					FROM EDW_PREPROD.WHSUSR.RS_DIRECT_UNDERWRITING RDU
					JOIN EDW_PREPROD.dbo.MAP_POLICY_DIRECT MPD
						on RDU.DIRECT_MSTR_PLCY_OID = MPD.BE_ID
					JOIN EDW_PREPROD.dbo.MAP_TRANSACTION_LOB_EDW ATL ON RDU.TRANSACTION_LOB_OID = ATL.BE_ID AND ATL.END_DATE ='12/31/9999'
					LEFT OUTER JOIN Sandbox.dbo.ARCH_InwardPremiumData_Sandbox  ARCH ON 
						Convert(Varchar(50),Right(Convert(Varchar(50),RDU.AUDIT_NBR) + '-' + Convert(Varchar(50),RDU.StatsAmtSeq) +  '-' + Convert(Varchar(50),RDU.StatsPostingSeq) +  '-' + Convert(Varchar(50),RDU.StatsHeaderSeq) +  '-' + Convert(Varchar(50),RDU.StatsSecSeq),40)) 
						collate SQL_Latin1_General_CP1_CI_AS = ARCH.Business_Object_ID  
					Left Outer Join EDW_PREPROD.dbo.MAP_TIME MT_TD -- Entry Date
								ON RDU.ENTRY_DATE_DAY__OID=MT_TD.BE_ID
					WHERE RDU.source_key  IN (5,6,7)  --PREMIUM 
					And (MPD.INCEPT__1 >= '04/01/2020' )  
					And ( 
						(RDU.TXN_PROD_DEPT_CD IN ('C8', 'C8H', 'CMOT', 'CWC','C8FAS','C8L') )
						OR
						(RDU.TXN_PROD_DEPT_CD IN ('CP1' ,'PP2')
						AND 
						ATL.TRANSACTION_LINE_OF_BUSIN IN ('CAP','CIT','CSV','WWC','CMCS_HK','CMCC_HK','CMC_HK','AEC_HK','PWW'))
											)
					And isNull(RDU.PREMIUM,0) != 0
					And MT_TD.K2PERIOD_OF_TIME <= @dtEDWEndDate
					and MT_TD.K2PERIOD_OF_TIME >= @dtEDWStartDate -25
					and ARCH.Business_Object_ID is NULL
					
					UNION
					--May 2020 Renewals
					SELECT DISTINCT RDU.AUDIT_NBR AS audit_number
					--INTO #missing_rs_audit_numbers_premium2
					FROM EDW_PREPROD.WHSUSR.RS_DIRECT_UNDERWRITING RDU
					JOIN EDW_PREPROD.dbo.MAP_POLICY_DIRECT MPD
						on RDU.DIRECT_MSTR_PLCY_OID = MPD.BE_ID
					JOIN EDW_PREPROD.dbo.MAP_TRANSACTION_LOB_EDW ATL ON RDU.TRANSACTION_LOB_OID = ATL.BE_ID AND ATL.END_DATE ='12/31/9999'
					LEFT OUTER JOIN Sandbox.dbo.ARCH_InwardPremiumData_Sandbox  ARCH ON 
						Convert(Varchar(50),Right(Convert(Varchar(50),RDU.AUDIT_NBR) + '-' + Convert(Varchar(50),RDU.StatsAmtSeq) +  '-' + Convert(Varchar(50),RDU.StatsPostingSeq) +  '-' + Convert(Varchar(50),RDU.StatsHeaderSeq) +  '-' + Convert(Varchar(50),RDU.StatsSecSeq),40)) 
						collate SQL_Latin1_General_CP1_CI_AS = ARCH.Business_Object_ID  
					Left Outer Join EDW_PREPROD.dbo.MAP_TIME MT_TD -- Entry Date
								ON RDU.ENTRY_DATE_DAY__OID=MT_TD.BE_ID
					WHERE RDU.source_key  IN (5,6,7)  --PREMIUM 
					And (MPD.INCEPT__1 >= '05/01/2020' )  
					AND (
						(RDU.TXN_PROD_DEPT_CD IN ('C2','C4PA'))
						OR
						(RDU.TXN_PROD_DEPT_CD='CP1' AND ATL.TRANSACTION_LINE_OF_BUSIN IN 
						('APAG','APAI','ADOR','AEOA','AFG','AFG_HK','APF','APB','ASD_HK','ASI_HK','ASIB_HK','PBE'))
						OR
						(RDU.TXN_PROD_DEPT_CD='PP2' AND ATL.TRANSACTION_LINE_OF_BUSIN IN ('APA_HK','APAG'))
						OR
						(RDU.TXN_PROD_DEPT_CD='CP2' AND ATL.TRANSACTION_LINE_OF_BUSIN ='APAG')
						)
					And isNull(RDU.PREMIUM,0) != 0
					And MT_TD.K2PERIOD_OF_TIME <= @dtEDWEndDate
					and MT_TD.K2PERIOD_OF_TIME >= @dtEDWStartDate -25
					and ARCH.Business_Object_ID is NULL
					
					UNION
					--June 2020 Renewals
					SELECT DISTINCT RDU.AUDIT_NBR AS audit_number
					--INTO #missing_rs_audit_numbers_premium2
					FROM EDW_PREPROD.WHSUSR.RS_DIRECT_UNDERWRITING RDU
					JOIN EDW_PREPROD.dbo.MAP_POLICY_DIRECT MPD
						on RDU.DIRECT_MSTR_PLCY_OID = MPD.BE_ID
					JOIN EDW_PREPROD.dbo.MAP_TRANSACTION_LOB_EDW ATL ON RDU.TRANSACTION_LOB_OID = ATL.BE_ID AND ATL.END_DATE ='12/31/9999'
					LEFT OUTER JOIN Sandbox.dbo.ARCH_InwardPremiumData_Sandbox  ARCH ON 
						Convert(Varchar(50),Right(Convert(Varchar(50),RDU.AUDIT_NBR) + '-' + Convert(Varchar(50),RDU.StatsAmtSeq) +  '-' + Convert(Varchar(50),RDU.StatsPostingSeq) +  '-' + Convert(Varchar(50),RDU.StatsHeaderSeq) +  '-' + Convert(Varchar(50),RDU.StatsSecSeq),40)) 
						collate SQL_Latin1_General_CP1_CI_AS = ARCH.Business_Object_ID  
					Left Outer Join EDW_PREPROD.dbo.MAP_TIME MT_TD -- Entry Date
								ON RDU.ENTRY_DATE_DAY__OID=MT_TD.BE_ID
					WHERE RDU.source_key  IN (5,6,7)  --PREMIUM 
					And isNull(RDU.PREMIUM,0) != 0
					And (MPD.INCEPT__1 >= '06/01/2020' ) 
					AND (
						(RDU.TXN_PROD_DEPT_CD IN ('CEAR','P1'))
						--OR
						--(RDU.TXN_PROD_DEPT_CD='PP2' AND ATL.TRANSACTION_LINE_OF_BUSIN IN ('FHH','FHH_HK','PFF','PHRM','PHRO'))
						) 
					And MT_TD.K2PERIOD_OF_TIME <= @dtEDWEndDate
					and MT_TD.K2PERIOD_OF_TIME >= @dtEDWStartDate -25
					and ARCH.Business_Object_ID is NULL

					UNION
					--November 2020 Renewals
					SELECT DISTINCT RDU.AUDIT_NBR AS audit_number
					--INTO #missing_rs_audit_numbers_premium2
					FROM EDW_PREPROD.WHSUSR.RS_DIRECT_UNDERWRITING RDU
					JOIN EDW_PREPROD.dbo.MAP_POLICY_DIRECT MPD
						on RDU.DIRECT_MSTR_PLCY_OID = MPD.BE_ID
					JOIN EDW_PREPROD.dbo.MAP_TRANSACTION_LOB_EDW ATL ON RDU.TRANSACTION_LOB_OID = ATL.BE_ID AND ATL.END_DATE ='12/31/9999'
					LEFT OUTER JOIN Sandbox.dbo.ARCH_InwardPremiumData_Sandbox  ARCH ON 
						Convert(Varchar(50),Right(Convert(Varchar(50),RDU.AUDIT_NBR) + '-' + Convert(Varchar(50),RDU.StatsAmtSeq) +  '-' + Convert(Varchar(50),RDU.StatsPostingSeq) +  '-' + Convert(Varchar(50),RDU.StatsHeaderSeq) +  '-' + Convert(Varchar(50),RDU.StatsSecSeq),40)) 
						collate SQL_Latin1_General_CP1_CI_AS = ARCH.Business_Object_ID  
					Left Outer Join EDW_PREPROD.dbo.MAP_TIME MT_TD -- Entry Date
								ON RDU.ENTRY_DATE_DAY__OID=MT_TD.BE_ID
					WHERE RDU.source_key  IN (5,6,7)  --PREMIUM 
					And (MPD.INCEPT__1 >= '11/01/2020' )  
					AND (RDU.TXN_PROD_DEPT_CD IN ( 'C1','C3')) 
					And isNull(RDU.PREMIUM,0) != 0
					And MT_TD.K2PERIOD_OF_TIME <= @dtEDWEndDate
					and MT_TD.K2PERIOD_OF_TIME >= @dtEDWStartDate -25
					and ARCH.Business_Object_ID is NULL
					
									
					
					;With FX_CTE as 
					(
						SELECT 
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

					SELECT
							Convert(Varchar(50),Right(Convert(Varchar(50),RDU.AUDIT_NBR) + '-' + Convert(Varchar(50),RDU.StatsAmtSeq) +  '-' + Convert(Varchar(50),RDU.StatsPostingSeq) +  '-' + Convert(Varchar(50),RDU.StatsHeaderSeq) +  '-' + Convert(Varchar(50),RDU.StatsSecSeq),40)) Business_Object_ID 
							--,MPD.INSRD_CD Inward_Risk_Corp_ID
							,Convert(Varchar(30),ATI.TRANSACTION_INSURER_CODE) Inward_Risk_Corp_ID
							,Convert(Varchar(24),MPD.PLCY_NBR) As Inward_Risk_ID
							,Convert(Numeric(4,0),Year(MPD.INCEPT__1)) Inward_Risk_UW_Year
							,Convert(Numeric(8,0),Convert(Varchar(15),MPD.INCEPT__1,112)) Inward_Risk_EffectiveDate
							,0 Inward_Risk_EffectiveTime
							--,Convert(Numeric(6,0),Replace(Convert(Varchar(15),MPD.INCEPT__1,108),':','')) Inward_Risk_EffectiveTime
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
							,Convert(Varchar(10),'PRMIUM') Transaction_Source
							--,Convert(Varchar(10), 'GENIUS') Transaction_Source
							,Convert(Numeric(8,0),Convert(Varchar(15),MT_FROM.K2PERIOD_OF_TIME,112)) Accounting_Period_Start_Date
							,Convert(Numeric(6,0),Replace(Convert(Varchar(15),0,108),':','')) Accounting_Period_Start_Time
							,Convert(Numeric(8,0),Case -- If the Year is greater than 2099, set the year to 2099 as Procede has a upper limit of 2099
										When Year(MT_TO.K2PERIOD_OF_TIME) > 2099 Then Convert(Numeric(8,0),'2099' + SUBSTRING(Convert(Varchar(15),MT_TO.K2PERIOD_OF_TIME,112),5,4))
										Else Convert(Numeric(8,0),Convert(Varchar(15),MT_TO.K2PERIOD_OF_TIME,112))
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
							,Convert(Varchar(10),(Convert(Varchar(50),REPLACE(Replace(RDU.AUDIT_NBR,'.',''), '-','')) + CASE MPD.POLICY_SOURCE WHEN 'GENIUS' THEN Convert(Varchar(50),RDU.StatsSecSeq) ELSE '' END)) UDF_21_TransactionID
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
							,Convert(Varchar(5),'') as UDF_15_Master_Indicator	--Not AWW Policy
							,Convert(Varchar(30),ATB.TXN_BRCH_CD) as EDW_Affiliate_Branch, --Not AWW Policy
								Convert(Varchar(100),UPPER(ATP.PGM_PROGRAM_MANAGER)) as EDW_Program_Indicator,
								Convert(Varchar(100),UPPER(ATP.DR_SUBPROGRAM)) as EDW_Other_Indicator																		
					--******************Can be Converted to Permanent Table Later***********************
					INTO #Premium_Transactions_src_prm
					--**********************************************************************************
					From EDW_PREPROD.dbo.MAP_POLICY_DIRECT MPD
							Left Outer Join EDW_PREPROD.WHSUSR.RS_DIRECT_UNDERWRITING RDU -- Get Premium Transactions
								on RDU.DIRECT_MSTR_PLCY_OID = MPD.BE_ID
							Left Outer Join EDW_PREPROD.dbo.MAP_TIME MT -- GEt Accounting Dates
								on MT.BE_ID = RDU.ACCOUNTING_DAY__OID
							Left Outer Join EDW_PREPROD.dbo.ATT_PLCY_SECT_DET_EDW PSD -- Get Occurance Limit
								on PSD.BE_ID = MPD.PLCY_SECT_DET And PSD.END_DATE = '12/31/9999'
							lEFT OUTER JOIN EDW_PREPROD.dbo.MAP_ORIGINAL_CURRENCY ORGCUR -- Get Original Currency
								on ORGCUR.BE_ID = RDU.ORIG_ORIG_CURR_OID
							Left Outer Join EDW_PREPROD.dbo.ATT_TXN_TYPE_EDW MTT -- Get Transaction Type
								on MTT.BE_ID = RDU.TXN_TYPE_OID
							Left Outer Join EDW_PREPROD.dbo.MAP_TIME MT_TD -- GEt Entry Date
								ON RDU.ENTRY_DATE_DAY__OID=MT_TD.BE_ID
							Left Outer Join EDW_PREPROD.DBO.ATT_PLCY_EDW ATP -- Get ReInsurance Designation
								ON ATP.MSTR_PLCY_CD = MPD.MSTR_PLCY_CD
							Left Outer Join EDW_PREPROD.dbo.ATT_TXN_BRCH ATB
								on ATB.BE_ID	= RDU.TXN_BRCH_OID And ATB.END_DATE = '12/31/9999'
							--Left Outer Join EDW_PREPROD.dbo.ATT_TRANSACTION_INSURER ATI
							Left Outer Join  [EDW_PREPROD].[dbo].MAP_TRANSACTION_INSURER_EDW ATI
								on ATI.BE_ID = RDU.TRANSACTION_INSURER_OID and ATI.END_DATE = '12/31/9999'
							--Left Outer Join EDW_PREPROD.dbo.ATT_TRANSACTION_LOB ATL
							--		on ATL.BE_ID 	= RDU.TRANSACTION_LOB_OID
							LEFT Outer JOIN EDW_PREPROD.dbo.MAP_TRANSACTION_LOB_EDW ATL ON RDU.TRANSACTION_LOB_OID = ATL.BE_ID AND ATL.END_DATE ='12/31/9999'
							LEFT Outer Join	[EDW_PREPROD].[dbo].[ATT_REV_CD_EDW] REV
									ON RDU.REV_CD_OID=REV.BE_ID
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
																																													
					Where RDU.source_key  IN (5,6,7) AND
						isNull(RDU.PREMIUM,0) != 0
						And MTT.TXN_TYPE_CD != 'CED'
						And REV.REV_CD_CD NOT IN ( 'FSL', 'TRR')
						AND RDU.AUDIT_NBR IN
						  ( SELECT audit_number FROM #missing_rs_audit_numbers_premium_src )
					
			END

			ELSE -- by source non-PREMIUM
			BEGIN
					IF  EXISTS 
					(Select Name from tempdb.dbo.sysobjects where ID = Object_ID('tempdb..#missing_rs_audit_numbers_src') AND Type = 'U') 
					BEGIN
						DROP TABLE #missing_rs_audit_numbers_src
					END

					IF  EXISTS 
					(Select Name from tempdb.dbo.sysobjects where ID = Object_ID('tempdb..#Premium_Transactions_src') AND Type = 'U') 
					BEGIN
						DROP TABLE #Premium_Transactions_src
					END
			
					SELECT DISTINCT RDU.AUDIT_NBR AS audit_number
					INTO #missing_rs_audit_numbers_src
					FROM EDW_PREPROD.WHSUSR.RS_DIRECT_UNDERWRITING RDU
					LEFT OUTER JOIN Sandbox.dbo.ARCH_InwardPremiumData_Sandbox  ARCH ON 
						Convert(Varchar(50),Right(Convert(Varchar(50),RDU.AUDIT_NBR) + '-' + Convert(Varchar(50),RDU.StatsAmtSeq) +  '-' + Convert(Varchar(50),RDU.StatsPostingSeq) +  '-' + Convert(Varchar(50),RDU.StatsHeaderSeq) +  '-' + Convert(Varchar(50),RDU.StatsSecSeq),40)) 
						collate SQL_Latin1_General_CP1_CI_AS = ARCH.Business_Object_ID  
					Left Outer Join EDW_PREPROD.dbo.MAP_TIME MT_TD -- Entry Date
								ON RDU.ENTRY_DATE_DAY__OID=MT_TD.BE_ID
					WHERE source_key  IN --in (9,10,11) --Transaction_Source='FIRSTG', 'WEBSURE'
					( select source_key  from Insight.dbo.sources
						INNER JOIN ETL.Procede.InwardBridgeSource InwSource 
						ON CASE LEFT(source_name,4) WHEN 'FGEN' THEN 'FIRSTGEN' ELSE source_name END = InwSource.InwardBridgeSource_EDW AND InwSource.[ActiveFlag] =1
						and source_key not IN (1,2,3) 
						WHERE InwSource.InwardBridgeSource_EDW = @strSource )
					And isNull(RDU.PREMIUM,0) != 0
					And MT_TD.K2PERIOD_OF_TIME <= @dtEDWEndDate
					and MT_TD.K2PERIOD_OF_TIME >= @dtEDWStartDate -25
					and ARCH.Business_Object_ID is NULL
					
					
				
				
					;With FX_CTE as 
					(
						SELECT 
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

					SELECT
							Convert(Varchar(50),Right(Convert(Varchar(50),RDU.AUDIT_NBR) + '-' + Convert(Varchar(50),RDU.StatsAmtSeq) +  '-' + Convert(Varchar(50),RDU.StatsPostingSeq) +  '-' + Convert(Varchar(50),RDU.StatsHeaderSeq) +  '-' + Convert(Varchar(50),RDU.StatsSecSeq),40)) Business_Object_ID 
							--,MPD.INSRD_CD Inward_Risk_Corp_ID
							,Convert(Varchar(30),ATI.TRANSACTION_INSURER_CODE) Inward_Risk_Corp_ID
							,Convert(Varchar(24),MPD.PLCY_NBR) As Inward_Risk_ID
							,Convert(Numeric(4,0),Year(MPD.INCEPT__1)) Inward_Risk_UW_Year
							,Convert(Numeric(8,0),Convert(Varchar(15),MPD.INCEPT__1,112)) Inward_Risk_EffectiveDate
							,0 Inward_Risk_EffectiveTime
							--,Convert(Numeric(6,0),Replace(Convert(Varchar(15),MPD.INCEPT__1,108),':','')) Inward_Risk_EffectiveTime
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
							,Convert(Varchar(10),InwardBridgeSource_Procede) Transaction_Source
							--,Convert(Varchar(10), 'GENIUS') Transaction_Source
							,Convert(Numeric(8,0),Convert(Varchar(15),MT_FROM.K2PERIOD_OF_TIME,112)) Accounting_Period_Start_Date
							,Convert(Numeric(6,0),Replace(Convert(Varchar(15),0,108),':','')) Accounting_Period_Start_Time
							,Convert(Numeric(8,0),
									Case -- If the Year is greater than 2099, set the year to 2099 as Procede has a upper limit of 2099
										When Year(MT_TO.K2PERIOD_OF_TIME) > 2099 Then Convert(Numeric(8,0),'2099' + SUBSTRING(Convert(Varchar(15),MT_TO.K2PERIOD_OF_TIME,112),5,4))
										Else Convert(Numeric(8,0),Convert(Varchar(15),MT_TO.K2PERIOD_OF_TIME,112))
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
							,Convert(Varchar(10),(Convert(Varchar(50),REPLACE(Replace(RDU.AUDIT_NBR,'.',''), '-','')) + CASE MPD.POLICY_SOURCE WHEN 'GENIUS' THEN Convert(Varchar(50),RDU.StatsSecSeq) ELSE '' END)) UDF_21_TransactionID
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
							,Convert(Varchar(5),'') as UDF_15_Master_Indicator	--Not AWW Policy
							,Convert(Varchar(30),ATB.TXN_BRCH_CD) as EDW_Affiliate_Branch, --Not AWW Policy
							Convert(Varchar(100),UPPER(ATP.PGM_PROGRAM_MANAGER)) as EDW_Program_Indicator,
							Convert(Varchar(100),UPPER(ATP.DR_SUBPROGRAM)) as EDW_Other_Indicator																		
					--******************Can be Converted to Permanent Table Later***********************
					INTO #Premium_Transactions_src
					--**********************************************************************************
					From EDW_PREPROD.dbo.MAP_POLICY_DIRECT MPD
						INNER JOIN ETL.Procede.InwardBridgeSource InwSource 
							ON MPD.POLICY_SOURCE collate SQL_Latin1_General_CP1_CI_AS = InwSource.InwardBridgeSource_EDW AND InwSource.[ActiveFlag] =1 
							Left Outer Join EDW_PREPROD.WHSUSR.RS_DIRECT_UNDERWRITING RDU -- Get Premium Transactions
								on RDU.DIRECT_MSTR_PLCY_OID = MPD.BE_ID
							Left Outer Join EDW_PREPROD.dbo.MAP_TIME MT -- GEt Accounting Dates
								on MT.BE_ID = RDU.ACCOUNTING_DAY__OID
							Left Outer Join EDW_PREPROD.dbo.ATT_PLCY_SECT_DET_EDW PSD -- Get Occurance Limit
								on PSD.BE_ID = MPD.PLCY_SECT_DET And PSD.END_DATE = '12/31/9999'
							lEFT OUTER JOIN EDW_PREPROD.dbo.MAP_ORIGINAL_CURRENCY ORGCUR -- Get Original Currency
								on ORGCUR.BE_ID = RDU.ORIG_ORIG_CURR_OID
							Left Outer Join EDW_PREPROD.dbo.ATT_TXN_TYPE_EDW MTT -- Get Transaction Type
								on MTT.BE_ID = RDU.TXN_TYPE_OID
							Left Outer Join EDW_PREPROD.dbo.MAP_TIME MT_TD -- GEt Entry Date
								ON RDU.ENTRY_DATE_DAY__OID=MT_TD.BE_ID
							Left Outer Join EDW_PREPROD.DBO.ATT_PLCY_EDW ATP -- Get ReInsurance Designation
								ON ATP.MSTR_PLCY_CD = MPD.MSTR_PLCY_CD
							Left Outer Join EDW_PREPROD.dbo.ATT_TXN_BRCH ATB
								on ATB.BE_ID	= RDU.TXN_BRCH_OID And ATB.END_DATE = '12/31/9999'
							--Left Outer Join EDW_PREPROD.dbo.ATT_TRANSACTION_INSURER ATI
							Left Outer Join  [EDW_PREPROD].[dbo].MAP_TRANSACTION_INSURER_EDW ATI
								on ATI.BE_ID = RDU.TRANSACTION_INSURER_OID and ATI.END_DATE = '12/31/9999'
							--Left Outer Join EDW_PREPROD.dbo.ATT_TRANSACTION_LOB ATL
							--		on ATL.BE_ID 	= RDU.TRANSACTION_LOB_OID
							LEFT Outer JOIN EDW_PREPROD.dbo.MAP_TRANSACTION_LOB_EDW ATL ON RDU.TRANSACTION_LOB_OID = ATL.BE_ID AND ATL.END_DATE ='12/31/9999'
							--Left Outer Join	[EDW_PREPROD].[dbo].[ATT_REV_CD_EDW] REV
							--		ON RDU.REV_CD_OID=REV.BE_ID
							--AWW Table - no need
							--	Left Outer Join EDW_PREPROD.dbo.ATT_PLCY_AFFILIATE_EDW APAE
							--		on APAE.PLCY_NBR = ATP.PLCY_NBR Collate Latin1_General_CI_AI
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
																																													
					Where MPD.POLICY_SOURCE= @strSource
						--use Transaction date
						--AND MT_TD.K2PERIOD_OF_TIME>=@dtEDWStartDate And MT_TD.K2PERIOD_OF_TIME<=@dtEDWEndDate -- Entry Date Filter
						--#missing_rs_audit_numbers is being used instead 
						And isNull(RDU.PREMIUM,0) != 0
						And MTT.TXN_TYPE_CD != 'CED'
						--And REV.REV_CD_CD NOT IN ( 'FSL', 'TRR')
						AND RDU.AUDIT_NBR IN
						  (
							  SELECT audit_number FROM #missing_rs_audit_numbers_src
						  )
			

			END
				
			--Now, Process Asia Allocations but only on Monthly Basis and not on Weekly Basis
			--Check if this is the month-end Load. Only way to know is, if we are loading Dragon Premium, then we are running Monthly Load.
				
			--If @intMonthly > 0
			--Begin
				--Drop the Temporary Table if it already exists.
				IF  EXISTS 
					(Select Name from tempdb.dbo.sysobjects where ID = Object_ID('tempdb..#Websure_Premium_Transactions_ALLO') AND Type = 'U') 
				BEGIN
					DROP TABLE #Websure_Premium_Transactions_ALLO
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
						,Convert(Varchar(50),RDU.TXN_PROD_DEPT_CD) Product_Line_Code -- Updated from PROD_DEPT_CD to PLCY_PROD_DEPT_CD to match with Prod Line Hry Query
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
						,CASE
							When MTT.TXN_TYPE_CD in ('CED','BRK','TAX') THEN 'PRM'
							Else MTT.TXN_TYPE_CD
						END Trasaction_Type_Code
						,ALLO.layer_premium_orig Amount
						,ALLO.originalCurrencyCode Currency_Code
						,Convert(Varchar(10), 'WEBSUR') Transaction_Source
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
						,CASE WHEN MPD.RISK_LOC_ST_CD ='Not classified at this level' THEN '-9999' Else MPD.RISK_LOC_ST_CD END Risk_Location_State_Code
						,UPPER(MPD.ASSRD_ST) ASSRD_ST
						,Convert(Varchar(5),allo.layer_number) UDF_2_Layer_No
						,1 UseFlag
						,4 DRW_Stg
						,'Direct' DataSrc
						--,Convert(Varchar(10),(Convert(Varchar(50),RDU.AUDIT_NBR) + Convert(Varchar(50),RDU.StatsSecSeq))) UDF_21_TransactionID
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
						,Convert(Varchar(100),RTRIM(RDU.REINSDESIGNATIONCODE2)) EDW_ReInsuranceDesig2
						,Convert(Varchar(5),
						CASE
							When ATP.DR_PUBLICFLAG is NULL or ATP.DR_PUBLICFLAG = 'Uncoded' or ATP.DR_PUBLICFLAG = '' Then 'U'
							Else ATP.DR_PUBLICFLAG
						END
						) UDF_1_Financial_Type
						,Convert(Varchar(30),ATB.TXN_BRCH_CD) EDW_Profit_Center_Code
						,Convert(Varchar(5),'') as UDF_15_Master_Indicator	--Not AWW Policy
						,Convert(Varchar(30),ATB.TXN_BRCH_CD) as EDW_Affiliate_Branch, --Not AWW Policy	
							Convert(Varchar(100),UPPER(ATP.PGM_PROGRAM_MANAGER)) as EDW_Program_Indicator,
							Convert(Varchar(100),UPPER(ATP.DR_SUBPROGRAM)) as EDW_Other_Indicator																	
				--******************Can be Converted to Permanent Table Later***********************
				INTO #Websure_Premium_Transactions_ALLO
				--**********************************************************************************
				From EDW_PREPROD.dbo.MAP_POLICY_DIRECT MPD
						Left Outer Join EDW_PREPROD.WHSUSR.RS_DIRECT_UNDERWRITING RDU -- Get Premium Transactions
							on RDU.DIRECT_MSTR_PLCY_OID = MPD.BE_ID
						Left Outer Join EDW_PREPROD.dbo.MAP_TIME MT -- GEt Accounting Dates
							on MT.BE_ID = RDU.ACCOUNTING_DAY__OID
						Left Outer Join EDW_PREPROD.dbo.ATT_PLCY_SECT_DET_EDW PSD -- Get Occurance Limit
							on PSD.BE_ID = MPD.PLCY_SECT_DET And PSD.END_DATE = '12/31/9999'
						lEFT OUTER JOIN EDW_PREPROD.dbo.MAP_ORIGINAL_CURRENCY ORGCUR -- Get Original Currency
							on ORGCUR.BE_ID = RDU.ORIG_ORIG_CURR_OID
						Left Outer Join EDW_PREPROD.dbo.MAP_TRANSACTION_TYPE_EDW MTT -- Get Transaction Type
							on MTT.BE_ID = RDU.TXN_TYPE_OID
						Left Outer Join EDW_PREPROD.dbo.MAP_TIME MT_TD -- GEt Entry Date
							ON RDU.ENTRY_DATE_DAY__OID=MT_TD.BE_ID
						Left Outer Join EDW_PREPROD.DBO.ATT_PLCY_EDW ATP -- Get ReInsurance Designation
							ON ATP.MSTR_PLCY_CD = MPD.MSTR_PLCY_CD
						Left Outer Join EDW_PREPROD.dbo.ATT_TXN_BRCH ATB
							on ATB.BE_ID	= RDU.TXN_BRCH_OID And ATB.END_DATE = '12/31/9999'
						--Left Outer Join EDW_PREPROD.dbo.ATT_TRANSACTION_LOB ATL
						--		on ATL.BE_ID 	= RDU.TRANSACTION_LOB_OID
						LEFT Outer JOIN EDW_PREPROD.dbo.MAP_TRANSACTION_LOB_EDW ATL 
							ON RDU.TRANSACTION_LOB_OID = ATL.BE_ID AND ATL.END_DATE ='12/31/9999'

						--AWW Table - no need
						--	Left Outer Join EDW_PREPROD.dbo.ATT_PLCY_AFFILIATE_EDW APAE
						--		on APAE.PLCY_NBR = ATP.PLCY_NBR Collate Latin1_General_CI_AI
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
				Where	 MPD.POLICY_SOURCE='WEBSURE'		
					And isNull(RDU.PREMIUM,0) != 0
					and allo.accountingperiod = @strAccPeriod --Commented as part of the change to make the Dragon process weekly
					AND allo.creation_date >= @dtEDWStartDate -- Added as part of the change to make the Dragon process weekly
					AND allo.creation_date < DateAdd(DD,1,@dtEDWEndDate)
			--END						
				
			
			IF @strSource = 'ALL'
			BEGIN
				IF  EXISTS 
						(Select Name from tempdb.dbo.sysobjects where ID = Object_ID('tempdb..#Websure_Premium_Transactions_ALLO') AND Type = 'U') 
					BEGIN
						Select * From #Premium_Transactions
						UNION ALL
						Select A.* From #Websure_Premium_Transactions_ALLO A 
					/*
						LEFT JOIN Sandbox.dbo.ARCH_InwardPremiumData_Sandbox B
					ON A.Inward_Risk_ID collate SQL_Latin1_General_CP1_CI_AS = B.Inward_Risk_ID collate SQL_Latin1_General_CP1_CI_AS
					AND A.Business_Object_ID collate SQL_Latin1_General_CP1_CI_AS =B.Business_Object_ID collate SQL_Latin1_General_CP1_CI_AS
					AND A.Transaction_Source=B.Transaction_Source
					WHERE B.Inward_Risk_ID IS NULL
					*/
						--UNION ALL
						--SELECT * FROM #Vault_rev_Transactions
					END
				ELSE
					BEGIN
						Select * From #Premium_Transactions
						--UNION ALL
						--SELECT * FROM #Vault_rev_Transactions
					END
			END
			ELSE IF @strSource = 'PREMIUM' -- by source
			BEGIN
			IF  EXISTS 
						(Select Name from tempdb.dbo.sysobjects where ID = Object_ID('tempdb..#Websure_Premium_Transactions_ALLO') AND Type = 'U') 
					BEGIN
						Select * From #Premium_Transactions_src_prm
						UNION ALL
						Select A.* From #Websure_Premium_Transactions_ALLO A 
						/*
						LEFT JOIN Sandbox.dbo.ARCH_InwardPremiumData_Sandbox B
					ON A.Inward_Risk_ID collate SQL_Latin1_General_CP1_CI_AS = B.Inward_Risk_ID collate SQL_Latin1_General_CP1_CI_AS
					AND A.Business_Object_ID collate SQL_Latin1_General_CP1_CI_AS =B.Business_Object_ID collate SQL_Latin1_General_CP1_CI_AS
					AND A.Transaction_Source=B.Transaction_Source
					WHERE B.Inward_Risk_ID IS NULL
					*/
					END
					ELSE
					BEGIN
					Select * From #Premium_Transactions_src_prm
					END
			
			END
			ELSE -- by source - not vault, not premium
			BEGIN
				IF  EXISTS 
						(Select Name from tempdb.dbo.sysobjects where ID = Object_ID('tempdb..#Websure_Premium_Transactions_ALLO') AND Type = 'U') 
					BEGIN
						Select * From #Premium_Transactions_src
						UNION ALL
						Select A.* From #Websure_Premium_Transactions_ALLO A 
						/*
						LEFT JOIN Sandbox.dbo.ARCH_InwardPremiumData_Sandbox B
					ON A.Inward_Risk_ID collate SQL_Latin1_General_CP1_CI_AS = B.Inward_Risk_ID collate SQL_Latin1_General_CP1_CI_AS
					AND A.Business_Object_ID collate SQL_Latin1_General_CP1_CI_AS =B.Business_Object_ID collate SQL_Latin1_General_CP1_CI_AS
					AND A.Transaction_Source=B.Transaction_Source
					WHERE B.Inward_Risk_ID IS NULL
					*/
					END
					ELSE
					BEGIN
					Select * From #Premium_Transactions_src
					END
			END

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

