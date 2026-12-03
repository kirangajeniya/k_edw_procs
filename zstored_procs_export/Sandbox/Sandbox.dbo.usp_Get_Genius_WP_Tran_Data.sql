-- Database: Sandbox
-- Schema: dbo
-- Procedure: usp_Get_Genius_WP_Tran_Data



CREATE Procedure [dbo].[usp_Get_Genius_WP_Tran_Data]

AS
/*
*************************************************************************************************
* Database Name: ETL
* Procedure Name: usp_Get_Genius_WP_Tran_Data
* Description: Gets the UnEarned Premium 
* Input Parameters:	None. Uses Earning Control Table to get current booking period
* Output Parameters: None. Returns a Data Resultset

Execution:
	Exec Procede.usp_Get_Genius_WP_Tran_Data 
	
* Version History:
* -----------------------------------------------------------------------------------------------------------
* Date		Name				Version			Comments
* -----------------------------------------------------------------------------------------------------------
* 04/06/16	MAS					1.00			Initial Script
* 07/13/16  Masha Shtaveman     1.01			Add SWSBDA to the list of included profit centers for NA QS
* 07/21/16  Masha Shtaveman		1.02            Add [Inward_Risk_Limit_Amount]
* 05/05/2017 MAS				1.03			All P1 and IM UPR will stop after 5/1/2017 - Inward Risk Effective date criteria added
* 11/15/2017 MAS				2.01			2017 Global Market's Property XOL Renewal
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
	--Declare Variables
	Declare @AsAtDateDt DateTime
	Declare @PrevDate Int
	Declare @AsAtDatestr Varchar(8)
	Declare @Acc_Date_Str Varchar(8)
	Declare @Acc_Date_Dt DateTime
	Declare @Acc_Date DateTime
	Declare @Acc_Date_Filter Varchar(6)
	Declare @AsAtDate Int

    SET @vn_error = 0
    SET @vs_process_name = OBJECT_SCHEMA_NAME(@@PROCID)+'.'+OBJECT_NAME(@@PROCID)
    SET @vn_rows_processed = 0
    SET @vdt_process_start_datetime = CURRENT_TIMESTAMP

	--use Earning Control Table to get current booking period
	--same logic used to pick up allocations
	;
With CTE as
		( SELECT [BookingPeriod],
			[AccountingPeriodStartDate],
			[AccountingPeriodEndDate],
			ROW_NUMBER() OVER (PARTITION BY 1  ORDER BY [AccountingPeriodStartDate] DeSc ) as RowNumb
		FROM 	ETL.[Procede].[OutwardBridge_EarningsControl]
		 )
	SELECT @AsAtDate = Convert([numeric](8, 0),	Convert(Varchar(4),YEAR(DateAdd( dd , 1, [AccountingPeriodEndDate]))) +  Right('0' + Convert(Varchar(2),MONTH(DateAdd( dd , 1, [AccountingPeriodEndDate]))),2)	)	
	FROM CTE WHERE RowNumb=1

BEGIN TRY
	BEGIN TRANSACTION
	-- commented 02/19/2020
			--SELECT 
			--	Convert( Varchar(30),ATI.TRANSACTION_INSURER_CODE) Inward_Risk_Corp_ID
			--	,Convert(Varchar(24),MPD.PLCY_NBR) As Inward_Risk_ID
			--	,Convert(Numeric(4,0),Year(MPD.INCEPT__1)) Inward_Risk_UW_Year
			--	,Convert(Numeric(8,0),Convert(Varchar(15),MPD.INCEPT__1,112)) Inward_Risk_EffectiveDate				
			--	,Convert(Varchar(8),Case -- If the Year is greater than 2099, set the year to 2099 as Procede has a upper limit of 2099
			--		When Year(MPD.Exp__1) > 2099 Then Convert(Numeric(8,0),'2099' + SUBSTRING(Convert(Varchar(15),MPD.Exp__1,112),5,4))
			--		Else Convert(Numeric(8,0),Convert(Varchar(15),MPD.Exp__1,112))
			--	End) Inward_Risk_ExpDate
			--	,Convert(Varchar(50),RDU.TXN_PROD_DEPT_CD) Product_Line_Code 
			--	,Convert(Varchar(50),isNull(RTrim(ATL.TRANSACTION_LINE_OF_BUSIN),'NOMAP')) Coverage_Line_Code
			--	,Convert(Varchar(50),'NOMAP') Coverage_Sub_Line_Code
			--	,Convert(varchar(10),ORGCUR.ORIG_CURR_CD) Currency_Code
			--	,Convert(varchar(50),MPD.RISK_LOC_ST_NAME) Risk_Location_State
			--	,Convert(varchar(30),CASE WHEN MPD.RISK_LOC_ST_CD ='Not classified at this level' THEN '-9999' Else MPD.RISK_LOC_ST_CD END ) Risk_Location_State_Code
			--	,Convert(varchar(50),UPPER(MPD.ASSRD_ST)) ASSRD_ST	
			--	,Convert(Varchar(10), 'GENIUS') Transaction_Source
			--	,Sum(RDU.PREMIUM) Amount
			--	--for Genius Load PolicySectionDetailCode into Transaction ID field to pass into Procede
			--	,Convert(Varchar(10), 'U-'+ RIGHT(PSD.PLCY_SECT_DET_CD,4) )PLCY_SECT_DET
			--	--,RDU.DARWIN_TRX_ID Darwin_Trx_ID
			--	,Convert(Numeric(8,0),Convert(Varchar(15),MPD.INCEPT__1,112)) Accounting_Period_Start_Date
			--	,Convert(Numeric(8,0),Case -- If the Year is greater than 2099, set the year to 2099 as Procede has a upper limit of 2099
			--						When Year(MPD.Exp__1) > 2099 Then Convert(Numeric(8,0),'2099' + SUBSTRING(Convert(Varchar(15),MPD.Exp__1,112),5,4))
			--						Else Convert(Numeric(8,0),Convert(Varchar(15),MPD.Exp__1,112))
			--						End) Accounting_Period_End_Date
			--	,Convert(Varchar(7),Convert(Varchar(4),Year(MT.K2PERIOD_OF_TIME)) + '/' + Right('00' + Convert(Varchar(2),MONTH(MT.K2PERIOD_OF_TIME)),2)) AccountingPeriod
			--	,Convert(Varchar(100),RTRIM(RDU.REINSDESIGNATIONCODE1)) EDW_ReInsuranceDesig
			--	,Convert(Varchar(100),RTRIM(CASE WHEN RDU.REINSDESIGNATIONCODE2 = '11 GPE' Then Replace(RDU.REINSDESIGNATIONCODE2,' ','') ELSE RDU.REINSDESIGNATIONCODE2 END)) EDW_ReInsuranceDesig2
			--	,Convert(Varchar(30),ATB.TXN_BRCH_CD) EDW_Profit_Center_Code
				
			--	,Convert(Varchar(5),
			--				Case
			--					When ATP.AwwFlag = 'Y' Then ATP.MasterAffiliateFlag
			--				Else
			--					--Not AWW Policy, continue to send Assumed/Direct Flag
			--					''
			--				END) as UDF_15_Master_Indicator		
			--			,Convert(Varchar(30),
			--				Case
			--					When ATP.AwwFlag = 'Y' Then
			--					--AWW Policy
			--						Case 
			--							When ATP.MasterAffiliateFlag = 'M' Then ATB.TXN_BRCH_CD
			--							When ATP.MasterAffiliateFlag = 'A' Then APAE.Affiliate_Branch_CD
			--							When ATP.MasterAffiliateFlag = 'S' Then APAE.Affiliate_Branch_CD
			--						End
			--				Else
			--					--Not AWW Policy, continue to send Assumed/Direct Flag
			--					ATB.TXN_BRCH_CD
			--				END) as EDW_Affiliate_Branch,
			--				Convert(Varchar(100),UPPER(ATP.PGM_PROGRAM_MANAGER)) as EDW_Program_Indicator,
			--				Convert(Varchar(100),UPPER(ATP.DR_SUBPROGRAM)) as EDW_Other_Indicator	
			--				,PSD.OCC_LIMIT  Inward_Risk_Limit_Amount									
			--			From EDW_PREPROD.dbo.MAP_POLICY_DIRECT MPD
			--			Left Outer Join EDW_PREPROD.WHSUSR.RS_DIRECT_UNDERWRITING RDU -- Get Premium Transactions
			--				on RDU.DIRECT_MSTR_PLCY_OID = MPD.BE_ID
			--			Left Outer Join EDW_PREPROD.dbo.MAP_TIME MT -- GEt Accounting Dates
			--				on MT.BE_ID = RDU.ACCOUNTING_DAY__OID
			--			lEFT OUTER JOIN EDW_PREPROD.dbo.MAP_ORIGINAL_CURRENCY ORGCUR 
			--				on ORGCUR.BE_ID = RDU.ORIG_ORIG_CURR_OID
			--			Left Outer Join EDW_PREPROD.DBO.ATT_PLCY_EDW ATP 
			--				ON ATP.MSTR_PLCY_CD = MPD.MSTR_PLCY_CD
			--			Left Outer Join EDW_PREPROD.dbo.ATT_PLCY_SECT_DET_EDW PSD 
			--				on PSD.BE_ID = MPD.PLCY_SECT_DET 
			--			Left Outer Join EDW_PREPROD.dbo.ATT_TXN_BRCH ATB
			--				on ATB.BE_ID	= RDU.TXN_BRCH_OID
			--			Left Outer Join EDW_PREPROD.dbo.MAP_TRANSACTION_INSURER_EDW ATI
			--				on ATI.BE_ID = RDU.TRANSACTION_INSURER_OID
			--			Left Outer Join EDW_PREPROD.dbo.MAP_TRANSACTION_LOB_EDW ATL
			--					on ATL.BE_ID 	= RDU.TRANSACTION_LOB_OID
			--			--AWW Table
			--				Left Outer Join EDW_PREPROD.dbo.ATT_PLCY_AFFILIATE_EDW APAE
			--					on APAE.PLCY_NBR = ATP.PLCY_NBR Collate Latin1_General_CI_AI
			--			--Get Original Broker
			--			--LEFT OUTER JOIN  [EDW_PREPROD].[dbo].[ATT_ORIGN_BRKR] AOB on AOB.BE_ID = RDU.ORIGN_BRKR_OID
											
			--	Where
			--		--
			--		Convert(Int,Convert(Varchar(4),Year(MT.K2PERIOD_OF_TIME)) + Right('00' + Convert(Varchar(2),MONTH(MT.K2PERIOD_OF_TIME)),2)) <= @AsAtDate
					
			--		And 
			--		isNull(RDU.PREMIUM,0) != 0
			--		AND ATP.POLICY_SOURCE='GENIUS'
			--		And ATL.END_DATE = '12/31/9999'
			--		And isNull(RDU.PREMIUM,0) != 0
			--		And ATB.END_DATE = '12/31/9999'
			--		and ATI.END_DATE = '12/31/9999'
			--		And ATL.END_DATE = '12/31/9999'
			--		And PSD.END_DATE = '12/31/9999'
			--		--Inward_Risk_Expiration_Date
			--		and Case -- If the Year is greater than 2099, set the year to 2099 as Procede has a upper limit of 2099
			--		When Year(MPD.Exp__1) > 2099 Then Convert(Numeric(8,0),'2099' + SUBSTRING(Convert(Varchar(15),MPD.Exp__1,112),5,4))
			--		Else Convert(Numeric(8,0),Convert(Varchar(15),MPD.Exp__1,112))	End  >'20160131'
			--		--[Product_Line]
			--		AND RDU.TXN_PROD_DEPT_CD = 'P1' 
			--		--[Coverage_Line]
			--		and    isNull(RTrim(ATL.TRANSACTION_LINE_OF_BUSIN),'NOMAP')IN ('GEN', 'INT')
			--		--Profit_Center_Code 
			--		and ATB.TXN_BRCH_CD IN 
			--		 ('BDA',
			--		'ATLANTA',
			--		'BERMUDA',
			--		'BOSTON',
			--		'CHICAGO',
			--		'DALLAS',
			--		'FARMGTN',
			--		'NEWYORK',
			--		'SANFRAN',
			--		'SOCAL',
			--		'PHILA',
			--		'MIAMI',
			--		'TORONTO',
			--		'SWSBDA')
			--		--REINSDESIGNATIONCODE1
			--		AND 	isNull(RTrim(RDU.REINSDESIGNATIONCODE1),'NULL') NOT IN ( 'RD104', 'RD105')
			--		--	All P1 and IM UPR will stop after 5/1
			--		AND Convert(Numeric(8,0),Convert(Varchar(15),MPD.INCEPT__1,112))  <'20170501' --Inward_Risk_Effective_Date
			--	Group by
			--			Convert(Varchar(24),MPD.PLCY_NBR) 
			--			,ATI.TRANSACTION_INSURER_CODE
			--			,Convert(Numeric(4,0),Year(MPD.INCEPT__1)) 
			--			,Convert(Numeric(8,0),Convert(Varchar(15),MPD.INCEPT__1,112)) 				
			--			,ATL.TRANSACTION_LINE_OF_BUSIN
			--			,Convert(Varchar(50),RDU.TXN_PROD_DEPT_CD) 
			--			,ORGCUR.ORIG_CURR_CD 
			--			,MPD.RISK_LOC_ST_NAME 
			--			,Convert([varchar](30),MPD.RISK_LOC_ST_CD)
			--			,UPPER(MPD.ASSRD_ST) 	
			--			,RDU.DARWIN_TRX_ID 
			--			,Convert(Numeric(8,0),Convert(Varchar(15),MPD.INCEPT__1,112)) 
			--			,Convert(Varchar(4),Year(MT.K2PERIOD_OF_TIME)) + '/' + Right('00' + Convert(Varchar(2),MONTH(MT.K2PERIOD_OF_TIME)),2) 	
			--			,Convert(Varchar(8),Case -- If the Year is greater than 2099, set the year to 2099 as Procede has a upper limit of 2099
			--				When Year(MPD.Exp__1) > 2099 Then Convert(Numeric(8,0),'2099' + SUBSTRING(Convert(Varchar(15),MPD.Exp__1,112),5,4))
			--				Else Convert(Numeric(8,0),Convert(Varchar(15),MPD.Exp__1,112))
			--			End)
			--			,Convert(Numeric(8,0),
			--			Case -- If the Year is greater than 2099, set the year to 2099 as Procede has a upper limit of 2099
			--					When Year(MPD.Exp__1) > 2099 Then Convert(Numeric(8,0),'2099' + SUBSTRING(Convert(Varchar(15),MPD.Exp__1,112),5,4))
			--					Else Convert(Numeric(8,0),Convert(Varchar(15),MPD.Exp__1,112))
			--			End)
			--			,ATB.TXN_BRCH_CD
			--			,ATP.AwwFlag,ATP.MasterAffiliateFlag,APAE.Affiliate_Branch_CD
			--			,Convert(Varchar(100),UPPER(ATP.PGM_PROGRAM_MANAGER))
			--			,Convert(Varchar(100),UPPER(ATP.DR_SUBPROGRAM))
			--			,Convert(Varchar(100),RTRIM(RDU.REINSDESIGNATIONCODE1)) 
			--			,Convert(Varchar(100),RTRIM(CASE WHEN RDU.REINSDESIGNATIONCODE2 = '11 GPE' Then Replace(RDU.REINSDESIGNATIONCODE2,' ','') ELSE RDU.REINSDESIGNATIONCODE2 END)) 
			--			,Case -- If the Year is greater than 2099, set the year to 2099 as Procede has a upper limit of 2099
			--						When Year(MPD.Exp__1) > 2099 Then Convert(Numeric(8,0),'2099' + SUBSTRING(Convert(Varchar(15),MPD.Exp__1,112),5,4))
			--						Else Convert(Numeric(8,0),Convert(Varchar(15),MPD.Exp__1,112))
			--					End 
			--			,Convert(Int,Convert(Varchar(4),Year(MT.K2PERIOD_OF_TIME)) + Right('00' + Convert(Varchar(2),MONTH(MT.K2PERIOD_OF_TIME)),2))
			--			,Convert(Varchar(10), 'U-'+ RIGHT(PSD.PLCY_SECT_DET_CD,4))
			--			,PSD.OCC_LIMIT  
			--UNION
		 --2017 Global Market's Property XOL Renewal
		 SELECT 
				Convert( Varchar(30),ATI.TRANSACTION_INSURER_CODE) Inward_Risk_Corp_ID
				,Convert(Varchar(24),MPD.PLCY_NBR) As Inward_Risk_ID
				,Convert(Numeric(4,0),Year(MPD.INCEPT__1)) Inward_Risk_UW_Year
				,Convert(Numeric(8,0),Convert(Varchar(15),MPD.INCEPT__1,112)) Inward_Risk_EffectiveDate				
				,Convert(Varchar(8),Case -- If the Year is greater than 2099, set the year to 2099 as Procede has a upper limit of 2099
					When Year(MPD.Exp__1) > 2099 Then Convert(Numeric(8,0),'2099' + SUBSTRING(Convert(Varchar(15),MPD.Exp__1,112),5,4))
					Else Convert(Numeric(8,0),Convert(Varchar(15),MPD.Exp__1,112))
				End) Inward_Risk_ExpDate
				,Convert(Varchar(50),RDU.TXN_PROD_DEPT_CD) Product_Line_Code 
				,Convert(Varchar(50),isNull(RTrim(ATL.TRANSACTION_LINE_OF_BUSIN),'NOMAP')) Coverage_Line_Code
				,Convert(Varchar(50),'NOMAP') Coverage_Sub_Line_Code
				,Convert(varchar(10),ORGCUR.ORIG_CURR_CD) Currency_Code
				,Convert(varchar(50),MPD.RISK_LOC_ST_NAME) Risk_Location_State
				,Convert(varchar(30),CASE WHEN MPD.RISK_LOC_ST_CD ='Not classified at this level' THEN '-9999' Else MPD.RISK_LOC_ST_CD END ) Risk_Location_State_Code
				,Convert(varchar(50),UPPER(MPD.ASSRD_ST)) ASSRD_ST	
				,Convert(Varchar(10), MPD.POLICY_SOURCE) Transaction_Source
				,Sum(RDU.PREMIUM) Amount
				--for Genius Load PolicySectionDetailCode into Transaction ID field to pass into Procede
				,Convert(Varchar(10), 'U-'+ RIGHT(PSD.PLCY_SECT_DET_CD,4) )PLCY_SECT_DET
				--,RDU.DARWIN_TRX_ID Darwin_Trx_ID
				,Convert(Numeric(8,0),Convert(Varchar(15),MPD.INCEPT__1,112)) Accounting_Period_Start_Date
				,Convert(Numeric(8,0),Case -- If the Year is greater than 2099, set the year to 2099 as Procede has a upper limit of 2099
									When Year(MPD.Exp__1) > 2099 Then Convert(Numeric(8,0),'2099' + SUBSTRING(Convert(Varchar(15),MPD.Exp__1,112),5,4))
									Else Convert(Numeric(8,0),Convert(Varchar(15),MPD.Exp__1,112))
									End) Accounting_Period_End_Date
				,Convert(Varchar(7),Convert(Varchar(4),Year(MT.K2PERIOD_OF_TIME)) + '/' + Right('00' + Convert(Varchar(2),MONTH(MT.K2PERIOD_OF_TIME)),2)) AccountingPeriod
				,Convert(Varchar(100),RTRIM(RDU.REINSDESIGNATIONCODE1)) EDW_ReInsuranceDesig
				,Convert(Varchar(100),RTRIM(CASE WHEN RDU.REINSDESIGNATIONCODE2 = '11 GPE' Then Replace(RDU.REINSDESIGNATIONCODE2,' ','') ELSE RDU.REINSDESIGNATIONCODE2 END)) EDW_ReInsuranceDesig2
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
							,PSD.OCC_LIMIT  Inward_Risk_Limit_Amount									
						From EDW_PREPROD.dbo.MAP_POLICY_DIRECT MPD
						Left Outer Join EDW_PREPROD.WHSUSR.RS_DIRECT_UNDERWRITING RDU -- Get Premium Transactions
							on RDU.DIRECT_MSTR_PLCY_OID = MPD.BE_ID
						Left Outer Join EDW_PREPROD.dbo.MAP_TIME MT -- GEt Accounting Dates
							on MT.BE_ID = RDU.ACCOUNTING_DAY__OID
						lEFT OUTER JOIN EDW_PREPROD.dbo.MAP_ORIGINAL_CURRENCY ORGCUR 
							on ORGCUR.BE_ID = RDU.ORIG_ORIG_CURR_OID
						Left Outer Join EDW_PREPROD.DBO.ATT_PLCY_EDW ATP 
							ON ATP.MSTR_PLCY_CD = MPD.MSTR_PLCY_CD
						Left Outer Join EDW_PREPROD.dbo.ATT_PLCY_SECT_DET_EDW PSD 
							on PSD.BE_ID = MPD.PLCY_SECT_DET 
						Left Outer Join EDW_PREPROD.dbo.ATT_TXN_BRCH ATB
							on ATB.BE_ID	= RDU.TXN_BRCH_OID
						Left Outer Join EDW_PREPROD.dbo.MAP_TRANSACTION_INSURER_EDW ATI
							on ATI.BE_ID = RDU.TRANSACTION_INSURER_OID
						Left Outer Join EDW_PREPROD.dbo.MAP_TRANSACTION_LOB_EDW ATL
								on ATL.BE_ID 	= RDU.TRANSACTION_LOB_OID
						Left Outer Join EDW_PREPROD.dbo.ATT_PLCY_AFFILIATE_EDW APAE
								on APAE.PLCY_NBR = ATP.PLCY_NBR Collate Latin1_General_CI_AI
						Left Outer Join [DM_DataStandard].[Procede].[BranchMap] BM
							ON   BM.BranchCode collate database_default = ATB.TXN_BRCH_CD											
				Where 1=2 AND -- temp supress the code 09/30/2020
					--
					Convert(Int,Convert(Varchar(4),Year(MT.K2PERIOD_OF_TIME)) + Right('00' + Convert(Varchar(2),MONTH(MT.K2PERIOD_OF_TIME)),2)) <= @AsAtDate
					AND
					isNull(RDU.PREMIUM,0) != 0
					AND MPD.POLICY_SOURCE IN ('GENIUS','OPENBOX')
					And ATL.END_DATE = '12/31/9999'
					And isNull(RDU.PREMIUM,0) != 0
					And ATB.END_DATE = '12/31/9999'
					and ATI.END_DATE = '12/31/9999'
					And ATL.END_DATE = '12/31/9999'
					And PSD.END_DATE = '12/31/9999'
					--Inward_Risk_Effective_Date
					--AND Convert(Numeric(8,0),Convert(Varchar(15),MPD.INCEPT__1,112))  >= '20171101' 
					--Replace Inward Risk Effective Date with Expiration Date
					AND Convert(Numeric(8,0),Convert(Varchar(15),MPD.Exp__1,112)) >= '20171101'
					--[Product_Line]/[Coverage_Line]
					AND (
					( RDU.TXN_PROD_DEPT_CD = 'P1' 
					
					and    isNull(RTrim(ATL.TRANSACTION_LINE_OF_BUSIN),'NOMAP') IN ('GEN', 'INT','RET'))
					OR RDU.TXN_PROD_DEPT_CD = 'CEAR'
					)
					--Profit_Center_Code 
					and BM.ProcedeBranchCode IN 
					 (	'AUS',
						'LLYSIN',
						'HNKAST',
						'LLY',
						'SINAST',
						'LABUAN',
						'SNGLYD',
						'SWITZE',
						'DUBLIN',
						'DUBLRI',
						'HNGKNG',
						'LONDON',
						'LONDRI',
						'LLYMIA',
						'SNGPOR',
						'ZURICH'
						)
					--REINSDESIGNATIONCODE1
					AND 	isNull(RTrim(RDU.REINSDESIGNATIONCODE1),'NULL') NOT IN ( 'RD104', 'RD105')
					--REINSDESIGNATIONCODE2
					AND 	isNull(RTrim(RDU.REINSDESIGNATIONCODE2),'NULL') NOT IN ( 
					'14CP',
					'16ENE',
					'16MM',
					'17ENE',
					'17MM',
					'OBNT',
					'DFPRX',
					'15ENE',
					'15MM', 
					'18EMM')
					Group by
						Convert(Varchar(24),MPD.PLCY_NBR) 
						,ATI.TRANSACTION_INSURER_CODE
						,Convert(Numeric(4,0),Year(MPD.INCEPT__1)) 
						,Convert(Numeric(8,0),Convert(Varchar(15),MPD.INCEPT__1,112)) 				
						,ATL.TRANSACTION_LINE_OF_BUSIN
						,Convert(Varchar(50),RDU.TXN_PROD_DEPT_CD) 
						,ORGCUR.ORIG_CURR_CD 
						,MPD.RISK_LOC_ST_NAME 
						,Convert([varchar](30),MPD.RISK_LOC_ST_CD)
						,UPPER(MPD.ASSRD_ST) 	
						,RDU.DARWIN_TRX_ID 
						,Convert(Numeric(8,0),Convert(Varchar(15),MPD.INCEPT__1,112)) 
						,Convert(Varchar(4),Year(MT.K2PERIOD_OF_TIME)) + '/' + Right('00' + Convert(Varchar(2),MONTH(MT.K2PERIOD_OF_TIME)),2) 	
						,Convert(Varchar(8),Case -- If the Year is greater than 2099, set the year to 2099 as Procede has a upper limit of 2099
							When Year(MPD.Exp__1) > 2099 Then Convert(Numeric(8,0),'2099' + SUBSTRING(Convert(Varchar(15),MPD.Exp__1,112),5,4))
							Else Convert(Numeric(8,0),Convert(Varchar(15),MPD.Exp__1,112))
						End)
						,Convert(Numeric(8,0),
						Case -- If the Year is greater than 2099, set the year to 2099 as Procede has a upper limit of 2099
								When Year(MPD.Exp__1) > 2099 Then Convert(Numeric(8,0),'2099' + SUBSTRING(Convert(Varchar(15),MPD.Exp__1,112),5,4))
								Else Convert(Numeric(8,0),Convert(Varchar(15),MPD.Exp__1,112))
						End)
						,ATB.TXN_BRCH_CD
						,ATP.AwwFlag,ATP.MasterAffiliateFlag,APAE.Affiliate_Branch_CD
						,Convert(Varchar(100),UPPER(ATP.PGM_PROGRAM_MANAGER))
						,Convert(Varchar(100),UPPER(ATP.DR_SUBPROGRAM))
						,Convert(Varchar(100),RTRIM(RDU.REINSDESIGNATIONCODE1)) 
						,Convert(Varchar(100),RTRIM(CASE WHEN RDU.REINSDESIGNATIONCODE2 = '11 GPE' Then Replace(RDU.REINSDESIGNATIONCODE2,' ','') ELSE RDU.REINSDESIGNATIONCODE2 END)) 
						,Case -- If the Year is greater than 2099, set the year to 2099 as Procede has a upper limit of 2099
									When Year(MPD.Exp__1) > 2099 Then Convert(Numeric(8,0),'2099' + SUBSTRING(Convert(Varchar(15),MPD.Exp__1,112),5,4))
									Else Convert(Numeric(8,0),Convert(Varchar(15),MPD.Exp__1,112))
								End 
						,Convert(Int,Convert(Varchar(4),Year(MT.K2PERIOD_OF_TIME)) + Right('00' + Convert(Varchar(2),MONTH(MT.K2PERIOD_OF_TIME)),2))
						,Convert(Varchar(10), 'U-'+ RIGHT(PSD.PLCY_SECT_DET_CD,4))
						,PSD.OCC_LIMIT
						,MPD.POLICY_SOURCE  
			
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

