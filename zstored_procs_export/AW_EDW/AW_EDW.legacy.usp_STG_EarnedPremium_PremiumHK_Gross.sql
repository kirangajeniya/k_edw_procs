-- Database: AW_EDW
-- Schema: legacy
-- Procedure: usp_STG_EarnedPremium_PremiumHK_Gross


CREATE PROCEDURE [legacy].[usp_STG_EarnedPremium_PremiumHK_Gross]
AS 

/*********************************************************************************************************************************
	**		Date:		Author:				Description:
	**		----------	------------		---------------------------------------
	**		2019-03-29	Satyamurthy N		Initial version - Earnings procs Premium Hongkong
	**		2020-02-28	Satyamurthy N		CEC or CEAR policy handling for HK
	*************************************************************************************************************************************/

  SET NOCOUNT ON
  --SET ANSI_WARNINGS OFF 
	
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
    @vs_object_name VARCHAR(50) , 
    @vdtCloseDate DATETIME , 
    @vsAccountingPeriod VARCHAR(10) , 
    @vn_earnings_max_period VARCHAR(10) , 
    @vdtProcessFromDate AS DATETIME , 
    @vdtProcessToDate AS DATETIME , 
    @vnEarnedBaseCheck INT = 0, 
    @vnEarnedPremCheck INT = 0, 
    @vnTransactionASLOBCheck INT = 0, 
    @vnTransactionICPCheck INT = 0, 
    @vsAuditBody VARCHAR(4000)

  SET @vn_error = 0
  SET @vs_process_name = OBJECT_SCHEMA_NAME(@@PROCID)+'.'+OBJECT_NAME(@@PROCID)
  SET @vn_rows_processed = 0
  SET @vdt_process_start_datetime = CURRENT_TIMESTAMP

  BEGIN TRY 

    BEGIN TRANSACTION 
					
		/***********************************
		Get current data date
		************************************/
		SELECT @vdt_data_datetime = (SELECT sql_date FROM etl.dbo.DAY WHERE today = 1)

		/***********************************************************
		Get CloseDate and accounting period info for date prior to todays date
		************************************************************/

		SELECT top 1 @vdtCloseDate = Closedate, @vsAccountingPeriod = ReportingMonth
		FROM EDW_PREPROD.dbo.LOOKUP_MONTH_END
		where CloseDate < (SELECT sql_date FROM etl.dbo.DAY WHERE today = 1)
		order by CloseDate DESC
        
	
 		/******************************************************************************************************************
		Determine if gross earnings have already been processed for the retrieved accounting period, if so do not run
		*******************************************************************************************************************/

		SELECT @vn_earnings_max_period = MAX(AccountingPeriod)
		FROM EARNINGS.dbo.TBL_EP_MONTHLY_PREMIUMHK
		where RIPolicySectionDetailCode = 'Not classified at this level'

		IF @vn_earnings_max_period >= @vsAccountingPeriod
		BEGIN
			SET @vs_user_message = 'PremiumHK gross earnings for ' + @vsAccountingPeriod + ' has already been loaded into EARNINGS.dbo.TBL_EP_MONTHLY_PREMIUMHK'
			GOTO ENDPROC----do not run the proc
		END

		/*************************************
		Get @vdtProcessFromDate, @vdtProcessToDate
		*************************************/

		SELECT @vdtProcessFromDate = MIN(Date_time), @vdtProcessToDate = MAX(Date_time) FROM EARNINGS.dbo.STG_TDS_EP_TIME WHERE DT_ACCTPERIOD = @vsAccountingPeriod

		/**************************************************************
		Get the as at Policy Expiry dates & Status for historical runs only
		**************************************************************/
		EXEC edw_staging.premium_hk.usp_load_policy_asat @vdtProcessFromDate;

		/********************************************
		Rename Tables
		********************************************/

		IF EXISTS (SELECT * FROM AW_EDW.dbo.sysobjects where name = '_EarnBase_Previous_PremiumHK_Gross')
		BEGIN
			DROP TABLE AW_EDW.dbo._EarnBase_Previous_PremiumHK_Gross
		END

		IF EXISTS (SELECT * FROM AW_EDW.dbo.sysobjects where name = '_EarnBase_Current_PremiumHK_Gross')
		BEGIN
			EXEC AW_EDW.dbo.sp_rename '_EarnBase_Current_PremiumHK_Gross',  '_EarnBase_Previous_PremiumHK_Gross'
		END


		/*******************************************************************************************
		Create _EarnBase_Current_PremiumHK_Gross. 
		********************************************************************************************/

		SELECT
			EARNINGS_START_DATE as EarningsStart, 
			EARNINGS_END_DATE as EarningsEnd, 
			TIME_ACCOUNTED_TO_DATE.K2PERIOD_OF_TIME AS AcctToDate, 
			TIME_ACCOUNTED_FROM_DATE.K2PERIOD_OF_TIME AS AcctFromDate, 
			TIME_ACCOUNTED_DATE.K2PERIOD_OF_TIME as AccountingDate, 
			CONVERT(VARCHAR(40), MAP_POLICY.MSTR_PLCY_CD_2) AS PolicySectionDetailCode, 
			CONVERT(VARCHAR(20), TIME_ACCOUNT_PERIOD.MONTH_CODE) AS AcctPeriod, 
			CONVERT(VARCHAR(25), ORIG_CURR_CD) as OriginalCurrencyCode, 
			CONVERT(VARCHAR(20), MAP_POLICY.PLCY_NBR) as PolicyNumber, 
			AUDIT_NBR, 
			CONVERT(INT, 0) AS MonthNoOfDays, ---Days to earn for transaction this period
			CONVERT(INT, 0) AS TotalEarningDays, ---Total Days to earn transaction itd
			CONVERT(decimal(20, 19), 0) AS ProrateFactor, ---Total earnings proration pct

			CONVERT(MONEY, 0) AS PreviousEarnedAcctPremUSD, ---Earned premium at the beginning of the month
			CONVERT(MONEY, 0) AS CurrentEarnedAcctPremUSD, ---Earned premium at the end of the month
			CONVERT(MONEY, 0) AS MonthEarnedAcctPremUSD, 	---Total premium earned for the month
			CAST(PREMIUMUSD AS MONEY) AS AcctPremUSD, 
			
			CONVERT(MONEY, 0) AS PreviousEarnedAcquisitionCostUSD, ---Earned premium at the beginning of the month
			CONVERT(MONEY, 0) AS CurrentEarnedAcquisitionCostUSD, ---Earned premium at the end of the month
			CONVERT(MONEY, 0) AS MonthEarnedAcquisitionCostUSD, 	---Total premium earned for the month
			CAST(ACQUISITION_COST_USD AS MONEY) AS AcquisitionCostUSD, 
			
			CONVERT(MONEY, 0) AS PreviousEarnedAcctPremOrig, ---Earned premium at the beginning of the month
			CONVERT(MONEY, 0) AS CurrentEarnedAcctPremOrig, ---Earned premium at the end of the month
			CONVERT(MONEY, 0) AS MonthEarnedAcctPremOrig, 	---Total premium earned for the month
			CAST(PREMIUM AS MONEY) AS AcctPremOrig, 
			
			CONVERT(MONEY, 0) AS PreviousEarnedAcquisitionCostOrig, ---Earned premium at the beginning of the month
			CONVERT(MONEY, 0) AS CurrentEarnedAcquisitionCostOrig, ---Earned premium at the end of the month
			CONVERT(MONEY, 0) AS MonthEarnedAcquisitionCostOrig, 	---Total premium earned for the month
			CAST(ACQUISITIONCOST AS MONEY) AS AcquisitionCostOrig, 
			
			CONVERT(VARCHAR(20), TRANSACTION_ASLOB_NAME) as TransactionASLOB, 
			CONVERT(VARCHAR(10), MAP_TRX_BRCH.TXN_BRCH_CD) as TransactionBranchCode, 
			CONVERT(VARCHAR(10), TRX_INSURER.TRANSACTION_INSURER_CODE) as TransactionInsurerCode, 
			CONVERT(VARCHAR(100), TRANSACTION_ASSURED_CODE) as TransactionAssuredCode, 
			CONVERT(VARCHAR(20), MAP_TRANS_LOB.TRANSACTION_LINE_OF_BUSIN) as TransactionLOBCode, 
			TDS.TXN_PROD_DEPT_CD , 
			CONVERT(VARCHAR(8), '') as AcctPeriodForEarning, 
			CAST(NULL AS DATE) as AcctDateForEarning, 
			CAST(TRANSACTIONICPFLAG as VARCHAR(20)) as TransactionICPFlag, 
			CAST(TRANSACTIONICP as VARCHAR(10)) as TransactionICP, 
			CONVERT(bit, 0) AS NewTransactionFlag, 
			ENTRY_DATE_DAY.K2PERIOD_OF_TIME AS EntryDate, 
			TDS.FINANCIALS_EXCHANGE_RATE AS ExchangeRate, 
			TDS.solvency_II_regulatory_key, 
			ATT_PLCY.EXP_DATE_GEN_WARRANTIES, 
			CONVERT(INT, 0) AS MAMonthNoOfDays, ---Days to earn for transaction this period for M&A general warranty period
			CONVERT(INT, 0) AS MATotalEarningDays, ---Total Days to earn transaction itd for M&A general warranty period
			CONVERT(decimal(20, 19), 1) AS MAProrateFactor, ---Total earnings proration pct for M&A general warranty period
			ISNULL(asat.policystatuscode,MAP_POLICY.PLCY_STAT_CD) AS PLCY_STAT_CD,
			MAP_POLICY.INCEPT__1, 
			ISNULL(asat.expdat,MAP_POLICY.EXP__1) AS EXP__1, 
			ATT_PLCY.EARN_FULLY_AT_INCEPTION, 
			TDS.MBU, 
			TDS.L01, 
			TDS.L02, 
			TDS.L03, 
			TDS.L04, 
			TDS.L05, 
			TDS.L06, 
			TDS.L07, 
			TDS.L08, 
			TDS.L09, 
			TDS.L10, 
			TDS.GD1, 
			TDS.GD8, 
			isnull(TDS.RPTCURR1_CD,'') as RPTCURR1_CD, 
			TDS.RPTCURR1, 
			CONVERT(MONEY, 0) AS PreviousEarnedAcctPremRPTCURR1, 
			CONVERT(MONEY, 0) AS CurrentEarnedAcctPremRPTCURR1, 
			CONVERT(MONEY, 0) AS MonthEarnedAcctPremRPTCURR1, 
			CAST(ROUND(ISNULL(PREMIUM, 0)*ISNULL(RPTCURR1, 0), 2) AS MONEY) AS AcctPremRPTCURR1, 
			CONVERT(MONEY, 0) AS PreviousEarnedAcquisitionCostRPTCURR1, 
			CONVERT(MONEY, 0) AS CurrentEarnedAcquisitionCostRPTCURR1, 
			CONVERT(MONEY, 0) AS MonthEarnedAcquisitionCostRPTCURR1, 
			CAST(ROUND(ISNULL(ACQUISITIONCOST, 0)*ISNULL(RPTCURR1, 0), 2) AS MONEY) AS AcquisitionCostRPTCURR1, 
			isnull(TDS.RPTCURR2_CD,'') as RPTCURR2_CD, 
			TDS.RPTCURR2, 
			CONVERT(MONEY, 0) AS PreviousEarnedAcctPremRPTCURR2, 
			CONVERT(MONEY, 0) AS CurrentEarnedAcctPremRPTCURR2, 
			CONVERT(MONEY, 0) AS MonthEarnedAcctPremRPTCURR2, 
			CAST(ROUND(ISNULL(PREMIUM, 0)*ISNULL(RPTCURR2, 0), 2) AS MONEY) AS AcctPremRPTCURR2, 
			CONVERT(MONEY, 0) AS PreviousEarnedAcquisitionCostRPTCURR2, 
			CONVERT(MONEY, 0) AS CurrentEarnedAcquisitionCostRPTCURR2, 
			CONVERT(MONEY, 0) AS MonthEarnedAcquisitionCostRPTCURR2, 
			CAST(ROUND(ISNULL(ACQUISITIONCOST, 0)*ISNULL(RPTCURR2, 0), 2) AS MONEY) AS AcquisitionCostRPTCURR2, 
			TDS.REINSDESIGNATIONCODE1, 
			TDS.REINSDESIGNATIONCODE2, 
			CAST(ISNULL(OBRK.ORIGN_BRKR_CD, '-9999') as VARCHAR(10)) as ORIGN_BRKR_CD, 
			CONVERT(FLOAT, 0) AS CEAR_SPLIT_PCT,
			CONVERT(VARCHAR(10), case when REV.REV_CD_CD in ('FSL','TRR') then REV.REV_CD_CD else 'PRM' end) as TransactionREVCD,
			isnull(ATT_PLCY.TestingPeriod,0) as TestingPeriod,
			isnull(ATT_PLCY.MaintenancePeriod,0) as MaintenancePeriod,
			CAST(NULL AS DATE) as CEARTPInceptDate, 
			CONVERT(INT, 0) AS CEARTPMonthNoOfDays, ---Days to earn for transaction this period for CEAR testing period
			CONVERT(INT, 0) AS CEARTPTotalEarningDays, ---Total Days to earn transaction itd for CEAR testing period
			CONVERT(decimal(20, 19), 1) AS CEARTPProrateFactor, ---Total earnings proration pct for CEAR testing period
			CAST(NULL AS DATE) as CEARMPInceptDate, 
			CONVERT(INT, 0) AS CEARMPMonthNoOfDays, ---Days to earn for transaction this period for CEAR maintenance period
			CONVERT(INT, 0) AS CEARMPTotalEarningDays, ---Total Days to earn transaction itd for CEAR maintenance period
			CONVERT(decimal(20, 19), 1) AS CEARMPProrateFactor, ---Total earnings proration pct for CEAR maintenance period
			MAP_POLICY.PROD_CD
		INTO AW_EDW.dbo._EarnBase_Current_PremiumHK_Gross
			
		FROM  
			EDW_PREPROD.dbo.MAP_POLICY_DIRECT MAP_POLICY INNER JOIN
			EDW_PREPROD.dbo.ATT_PLCY_EDW ATT_PLCY ON MAP_POLICY.MSTR_PLCY_CD = ATT_PLCY.MSTR_PLCY_CD AND ATT_PLCY.END_DATE = '12/31/9999' INNER JOIN
			EDW_PREPROD.WHSUSR.RS_Direct_Underwriting TDS on MAP_POLICY.BE_ID = TDS.DIRECT_MSTR_PLCY_OID INNER JOIN
			EDW_PREPROD.dbo.MAP_POLICY_RI MAP_CEDED_POLICY ON TDS.CEDED_MSTR_PLCY_OID = MAP_CEDED_POLICY.BE_ID INNER JOIN
			EDW_PREPROD.dbo.MAP_TIME TIME_ACCOUNTED_DATE ON TDS.ACCOUNTING_DAY__OID = TIME_ACCOUNTED_DATE.BE_ID AND TIME_ACCOUNTED_DATE.END_DATE = '12/31/9999' INNER JOIN
			EDW_PREPROD.dbo.MAP_TIME TIME_ACCOUNTED_FROM_DATE ON TDS.ACCOUNTED_FROM_DAY__OID = TIME_ACCOUNTED_FROM_DATE.BE_ID AND TIME_ACCOUNTED_FROM_DATE.END_DATE = '12/31/9999' INNER JOIN
			EDW_PREPROD.dbo.MAP_TIME TIME_ACCOUNTED_TO_DATE ON TDS.ACCOUNTED_TO_DAY__OID = TIME_ACCOUNTED_TO_DATE.BE_ID AND TIME_ACCOUNTED_TO_DATE.END_DATE = '12/31/9999' INNER JOIN
			EDW_PREPROD.dbo.MAP_TRANSACTION_ASLOB MAP_TRANSACTION_ASLOB ON TDS.TRANSACTION_ASLOB_OID = MAP_TRANSACTION_ASLOB.BE_ID AND MAP_TRANSACTION_ASLOB.END_DATE = '12/31/9999' INNER JOIN
			EDW_PREPROD.dbo.MAP_TRX_BRCH MAP_TRX_BRCH ON TDS.TXN_BRCH_OID = MAP_TRX_BRCH.BE_ID AND MAP_TRX_BRCH.END_DATE = '12/31/9999' INNER JOIN
			EDW_PREPROD.dbo.MAP_TIME TIME_ACCOUNT_PERIOD ON TDS.ACCOUNTING_PERIOD_MONTH__ = TIME_ACCOUNT_PERIOD.BE_ID AND TIME_ACCOUNT_PERIOD.END_DATE = '12/31/9999' INNER JOIN
			EDW_PREPROD.dbo.MAP_ORIGINAL_CURRENCY MAP_ORIG_CURRENCY ON TDS.ORIG_ORIG_CURR_OID = MAP_ORIG_CURRENCY.BE_ID AND MAP_ORIG_CURRENCY.END_DATE = '12/31/9999' INNER JOIN
			EDW_PREPROD.dbo.ATT_TRANSACTION_INSURER TRX_INSURER ON TDS.TRANSACTION_INSURER_OID = TRX_INSURER.BE_ID AND TRX_INSURER.END_DATE = '12/31/9999' INNER JOIN
			EDW_PREPROD.dbo.ATT_REV_CD_EDW REV ON TDS.REV_CD_OID = REV.BE_ID AND REV.END_DATE = '12/31/9999' INNER JOIN
			EDW_PREPROD.dbo.MAP_TRANSACTION_ASSURED_EDW TRX_ASSURED ON TDS.TRANSACTION_ASSURED_OID = TRX_ASSURED.BE_ID AND TRX_ASSURED.END_DATE = '12/31/9999' LEFT OUTER JOIN
			EDW_PREPROD.dbo.MAP_ORIG_BRKR OBRK ON TDS.ORIGN_BRKR_OID = OBRK.BE_ID AND OBRK.END_DATE = '12/31/9999' INNER JOIN
			EDW_PREPROD.dbo.MAP_TRANSACTION_LOB_EDW MAP_TRANS_LOB ON TDS.TRANSACTION_LOB_OID = MAP_TRANS_LOB.BE_ID AND MAP_TRANS_LOB.END_DATE = '12/31/9999' INNER JOIN
			EDW_PREPROD.dbo.MAP_TIME ENTRY_DATE_DAY ON TDS.ENTRY_DATE_DAY__OID = ENTRY_DATE_DAY.BE_ID AND ENTRY_DATE_DAY.END_DATE = '12/31/9999' LEFT JOIN
			EDW_Staging.premium_hk.policy_asat asat ON policy_code = ATT_PLCY.PLCY_CD COLLATE SQL_Latin1_General_CP1_CI_AS

		/*********************************************************************************************************
		Get all gross transactions where accounting period is < = accounting period being processed
		**********************************************************************************************************/

		WHERE TDS.source_key = 7
		and TDS.accounting_period_date <= @vdtProcessToDate
		and MAP_CEDED_POLICY.MSTR_PLCY_CD_2 = 'Not classified at this level'
		--AND MAP_POLICY.PLCY_CD IN ('BRCEC13000392_0','BRCEC13000411_0')
				

		CREATE UNIQUE CLUSTERED INDEX UCL__EarnBase_Current_PremiumHK_Gross_TransactionID ON AW_EDW.dbo._EarnBase_Current_PremiumHK_Gross(AUDIT_NBR)

		/**************************************
		Get the Earned Premium at the start of the period.
		Update the _EarnBase_Current_PremiumHK_Gross from _EarnBase_Previous_Premium_Gross
		***************************************/

		UPDATE _EarnBase_Current
		SET PreviousEarnedAcctPremUSD = ISNULL(_EarnBase.CurrentEarnedAcctPremUSD, 0), 
		  PreviousEarnedAcquisitionCostUSD = ISNULL(_EarnBase.CurrentEarnedAcquisitionCostUSD, 0), 
		  PreviousEarnedAcctPremOrig = ISNULL(_EarnBase.CurrentEarnedAcctPremOrig, 0), 
		  PreviousEarnedAcquisitionCostOrig = ISNULL(_EarnBase.CurrentEarnedAcquisitionCostOrig, 0), 
		  PreviousEarnedAcctPremRPTCURR1 = ISNULL(_EarnBase.CurrentEarnedAcctPremRPTCURR1, 0), 
		  PreviousEarnedAcquisitionCostRPTCURR1 = ISNULL(_EarnBase.CurrentEarnedAcquisitionCostRPTCURR1, 0), 
		  PreviousEarnedAcctPremRPTCURR2 = ISNULL(_EarnBase.CurrentEarnedAcctPremRPTCURR2, 0), 
		  PreviousEarnedAcquisitionCostRPTCURR2 = ISNULL(_EarnBase.CurrentEarnedAcquisitionCostRPTCURR2, 0), 
		  NewTransactionFlag = CASE WHEN _EarnBase.AUDIT_NBR IS NULL THEN 1 ELSE 0 END----The transaction did not exist in the previous table

		FROM AW_EDW.dbo._EarnBase_Current_PremiumHK_Gross _EarnBase_Current
		LEFT JOIN AW_EDW.dbo._EarnBase_Previous_PremiumHK_Gross _EarnBase
		ON _EarnBase_Current.AUDIT_NBR = _EarnBase.AUDIT_NBR

		/*********************************************************************************************************
		Delete transactions from AW_EDW.dbo._EarnBase_Current_PremiumHK_Gross where amounts = 0 and no prior earnings
		**********************************************************************************************************/

		DELETE FROM AW_EDW.dbo._EarnBase_Current_PremiumHK_Gross
		WHERE AcctPremUSD = 0 and PreviousEarnedAcctPremUSD = 0 and
		   AcquisitionCostUSD = 0 and PreviousEarnedAcquisitionCostUSD = 0 and
		   AcctPremOrig = 0 and PreviousEarnedAcctPremOrig = 0 and 
		   AcquisitionCostOrig = 0 and PreviousEarnedAcquisitionCostOrig = 0 and
		   AcctPremRPTCURR1 = 0 and PreviousEarnedAcctPremRPTCURR1 = 0 and 
		   AcquisitionCostRPTCURR1 = 0 and PreviousEarnedAcquisitionCostRPTCURR1 = 0 and
		   AcctPremRPTCURR2 = 0 and PreviousEarnedAcctPremRPTCURR2 = 0 and 
		   AcquisitionCostRPTCURR2 = 0 and PreviousEarnedAcquisitionCostRPTCURR2 = 0

		/***********************
		From the current logic
		************************/

		UPDATE AW_EDW.dbo._EarnBase_Current_PremiumHK_Gross
			SET AcctFromDate = AcctToDate 
			WHERE AcctFromDate > AcctToDate

		/*************************
		Update accounting date for new transaction that were have previous AccountingDate
		*************************/

		UPDATE AW_EDW.dbo._EarnBase_Current_PremiumHK_Gross
		SET AccountingDate = @vdtProcessFromDate---This is essentially the current AccountingDate
		WHERE NewTransactionFlag = 1 AND AccountingDate < @vdtProcessFromDate
	
		UPDATE
			AW_EDW.dbo._EarnBase_Current_PremiumHK_Gross
		SET
			AcctDateForEarning = CONVERT(DATETIME, CAST(YEAR(AccountingDate) AS char(4)) + '-' + CAST(MONTH(AccountingDate) AS char(2)) + '-01'), 
			AcctPeriodForEarning = CAST(DATEPART(yy, AccountingDate) AS VARCHAR(4)) + '/' + CASE LEN(CAST(DATEPART(m, AccountingDate) AS VARCHAR(2))) 
				  WHEN 1 THEN ('0' + CAST(DATEPART(m, AccountingDate) AS VARCHAR(2))) 
				  WHEN 2 THEN CAST(DATEPART(m, AccountingDate) AS VARCHAR(2)) END

		/****************************
		Update Earnings End Date. Adjust for the ProcessTo window, since the earnings after the
		processto date will be taken care of in the following accounting period
		****************************/

		UPDATE AW_EDW.dbo._EarnBase_Current_PremiumHK_Gross
		SET EarningsEnd = EarningsStart
		WHERE EarningsEnd < EarningsStart

		UPDATE AW_EDW.dbo._EarnBase_Current_PremiumHK_Gross
		SET EXP_DATE_GEN_WARRANTIES = EarningsStart
		WHERE EXP_DATE_GEN_WARRANTIES is not null and
		   EXP_DATE_GEN_WARRANTIES < EarningsStart

		UPDATE AW_EDW.dbo._EarnBase_Current_PremiumHK_Gross
		set TestingPeriod = 0
		WHERE TXN_PROD_DEPT_CD = 'CEAR' and MaintenancePeriod <> 0 and TransactionLOBCode not in ('EEA','EEAR','EEAS','ERE') --Erection All Risks

		UPDATE AW_EDW.dbo._EarnBase_Current_PremiumHK_Gross
		set CEARMPInceptDate = DATEADD(dd, 1, EarningsEnd) --CEAR change
		WHERE TXN_PROD_DEPT_CD = 'CEAR'

		/* 
		--No testing period in HK
		UPDATE AW_EDW.dbo._EarnBase_Current_PremiumHK_Gross
		set CEARTPInceptDate = DATEADD(mm, TestingPeriod*-1, CEARMPInceptDate)
		WHERE TXN_PROD_DEPT_CD = 'CEAR' */

		/******************************************
		Compute the total earning days
		Total Earning days should never be 0
		If M&A product, 75% earned during general warranty period, 25% earned during entire policy period
		If Onshore Construction, different patterns depending on inception date
		******************************************/
		
		UPDATE AW_EDW.dbo._EarnBase_Current_PremiumHK_Gross
		SET TotalEarningDays = DATEDIFF(dd, EarningsStart, EarningsEnd),
		    CEARTPTotalEarningDays = 0, --DATEDIFF(dd, CEARTPInceptDate, CEARMPInceptDate),
		    CEARMPTotalEarningDays = DATEDIFF(dd, CEARMPInceptDate, DATEADD(mm,MaintenancePeriod,CEARMPInceptDate) )
		WHERE TXN_PROD_DEPT_CD = 'CEAR' and MaintenancePeriod <> 0 --and AccountingDate < '2015-04-01 00:00:00.000'

		/*UPDATE AW_EDW.dbo._EarnBase_Current_PremiumHK_Gross
		SET TotalEarningDays = DATEDIFF(dd, EarningsStart, EarningsEnd),
			CEARTPTotalEarningDays = 0,
		    CEARMPTotalEarningDays = DATEDIFF(dd, CEARMPInceptDate, DATEADD(mm,MaintenancePeriod,CEARMPInceptDate) )
		WHERE TXN_PROD_DEPT_CD = 'CEAR' and MaintenancePeriod <> 0 and AccountingDate >= '2015-04-01 00:00:00.000' */

		UPDATE AW_EDW.dbo._EarnBase_Current_PremiumHK_Gross
		SET TotalEarningDays = CASE DATEDIFF(dd, EarningsStart, EarningsEnd) WHEN 0 THEN 1 ELSE DATEDIFF(dd, EarningsStart, EarningsEnd) END
		WHERE NOT (TXN_PROD_DEPT_CD = 'CEAR' and MaintenancePeriod <> 0)

		UPDATE AW_EDW.dbo._EarnBase_Current_PremiumHK_Gross
		SET MATotalEarningDays = CASE DATEDIFF(dd, EarningsStart, EXP_DATE_GEN_WARRANTIES) WHEN 0 THEN 1 ELSE DATEDIFF(dd, EarningsStart, EXP_DATE_GEN_WARRANTIES) END
		WHERE (TransactionLOBCode in ('C41', 'C4K') and EXP_DATE_GEN_WARRANTIES is not null) and not (TXN_PROD_DEPT_CD = 'CEAR' and MaintenancePeriod <> 0)

		/****************************
		This ensures that the entire unearned premium is earned at the end of the month 
		if totalearningdays are less than the number of days in the month. Also all transactions
		that start after the processtodate need to display 0 earnings or have earned 0 days in the processfrom to processto interval
		****************************/
		
		UPDATE AW_EDW.dbo._EarnBase_Current_PremiumHK_Gross
		SET MonthNoOfDays = CASE WHEN @vdtProcessToDate >= EarningsStart AND AccountingDate <= @vdtProcessToDate----for AcctPeriod > currentAcctPeriod, premium earned in this month is 0
		THEN CASE
		WHEN TotalEarningDays < (DATEDIFF("d", EarningsStart, @vdtProcessToDate) + 1) THEN TotalEarningDays ELSE DATEDIFF("d", EarningsStart, @vdtProcessToDate) + 1 END
		ELSE
		0----No earnings for startdate beyond @vdtProcessToDate 
		END
		WHERE TXN_PROD_DEPT_CD = 'CEAR' and MaintenancePeriod <> 0

		UPDATE AW_EDW.dbo._EarnBase_Current_PremiumHK_Gross
		SET CEARMPMonthNoOfDays = CASE WHEN @vdtProcessToDate >= CEARMPInceptDate AND AccountingDate <= @vdtProcessToDate----for AcctPeriod > currentAcctPeriod, premium earned in this month is 0
		THEN CASE
		WHEN CEARMPTotalEarningDays < (DATEDIFF("d", CEARMPInceptDate, @vdtProcessToDate) + 1) THEN CEARMPTotalEarningDays ELSE DATEDIFF("d", CEARMPInceptDate, @vdtProcessToDate) + 1 END
		ELSE
		0----No earnings for startdate beyond @vdtProcessToDate 
		END
		WHERE TXN_PROD_DEPT_CD = 'CEAR' and MaintenancePeriod <> 0

		UPDATE AW_EDW.dbo._EarnBase_Current_PremiumHK_Gross
		SET MonthNoOfDays = CASE WHEN @vdtProcessToDate >= EarningsStart AND AccountingDate <= @vdtProcessToDate----for AcctPeriod > currentAcctPeriod, premium earned in this month is 0
		THEN CASE
		WHEN TotalEarningDays < (DATEDIFF("d", EarningsStart, @vdtProcessToDate) + 1) THEN TotalEarningDays ELSE DATEDIFF("d", EarningsStart, @vdtProcessToDate) + 1 END
		ELSE
		0----No earnings for startdate beyond @vdtProcessToDate 
		END
		WHERE NOT (TXN_PROD_DEPT_CD = 'CEAR' and MaintenancePeriod <> 0)

		UPDATE AW_EDW.dbo._EarnBase_Current_PremiumHK_Gross
		SET MAMonthNoOfDays = CASE WHEN @vdtProcessToDate >= EarningsStart AND AccountingDate <= @vdtProcessToDate----for AcctPeriod > currentAcctPeriod, premium earned in this month is 0
		THEN CASE
		WHEN MATotalEarningDays < (DATEDIFF("d", EarningsStart, @vdtProcessToDate) + 1) THEN MATotalEarningDays ELSE DATEDIFF("d", EarningsStart, @vdtProcessToDate) + 1 END
		ELSE
		0----No earnings for startdate beyond @vdtProcessToDate 
		END
		WHERE (TransactionLOBCode in ('C41', 'C4K') and EXP_DATE_GEN_WARRANTIES is not null) and not (TXN_PROD_DEPT_CD = 'CEAR' and MaintenancePeriod <> 0) 


		/******************************************
		Compute the earnings proration factor
		If the policy status is Cancelled, Void or deleted then earn the entire premium
		If the TransactionLOBCode = 'C4C4' then earn the entire premium
		If the policy is a M&A policy and polciy effective date 10/1/14 and after then earn the entire premium
		If EARN_FULLY_AT_INCEPTION = 'Yes' then earn the entire premium
		******************************************/
		
		UPDATE AW_EDW.dbo._EarnBase_Current_PremiumHK_Gross
		SET ProrateFactor = case when PLCY_STAT_CD in ('CA','VOID','DELETED') or EXP__1 <= @vdtProcessToDate or TransactionLOBCode = 'C4C4' then 1 else iif(TotalEarningDays = 0,1,convert(decimal, MonthNoOfDays) / convert(decimal, TotalEarningDays)) end

		/***CEAR***/
		UPDATE AW_EDW.dbo._EarnBase_Current_PremiumHK_Gross
		SET ProrateFactor = case when PLCY_STAT_CD in ('CA','VOID','DELETED') or EXP__1 <= @vdtProcessToDate or TransactionLOBCode = 'C4C4' then 1 else iif(TotalEarningDays = 0,1,convert(decimal, MonthNoOfDays) / convert(decimal, TotalEarningDays)) END
        WHERE TXN_PROD_DEPT_CD = 'CEAR' AND MaintenancePeriod = 0

		UPDATE AW_EDW.dbo._EarnBase_Current_PremiumHK_Gross
		SET CEARMPProrateFactor = case when PLCY_STAT_CD in ('CA','VOID','DELETED') or DATEADD(MONTH,MaintenancePeriod,CEARMPInceptDate) <= @vdtProcessToDate then 1 else (CONVERT(decimal, CEARMPMonthNoOfDays) / convert(decimal, CEARMPTotalEarningDays)) end
		WHERE TXN_PROD_DEPT_CD = 'CEAR' and MaintenancePeriod <> 0 --and CEARMPTotalEarningDays <> 0

		--UPDATE AW_EDW.dbo._EarnBase_Current_PremiumHK_Gross
		--SET CEARMPProrateFactor = case when PLCY_STAT_CD in ('CA','VOID','DELETED') or EXP__1 <= @vdtProcessToDate then 1 else convert(decimal, CEARMPMonthNoOfDays) / convert(decimal, CEARMPTotalEarningDays) end
		--WHERE TXN_PROD_DEPT_CD = 'CEAR' and MaintenancePeriod <> 0 and CEARMPTotalEarningDays <> 0
		        

		UPDATE AW_EDW.dbo._EarnBase_Current_PremiumHK_Gross
		SET MAProrateFactor = case when PLCY_STAT_CD in ('CA','VOID','DELETED') or EXP__1 <= @vdtProcessToDate then 1 else convert(decimal, MAMonthNoOfDays) / convert(decimal, MATotalEarningDays) end
		WHERE TransactionLOBCode in ('C41', 'C4K') and EXP_DATE_GEN_WARRANTIES is not null

		UPDATE AW_EDW.dbo._EarnBase_Current_PremiumHK_Gross
		SET ProrateFactor = 1, MAProrateFactor = 1
		WHERE TransactionLOBCode in ('C41', 'C4K') and INCEPT__1 > = '2014-10-01 00:00:00.000'

		UPDATE AW_EDW.dbo._EarnBase_Current_PremiumHK_Gross
		SET ProrateFactor = 1, MAProrateFactor = 1, CEARTPProrateFactor = 1,CEARMPProrateFactor = 1
		WHERE EARN_FULLY_AT_INCEPTION = 'Yes'

		/******************************************
		If marine cargo and policy incepting before merger on 4/1/2015 earn using 1/6 method
		******************************************/

		UPDATE AW_EDW.dbo._EarnBase_Current_PremiumHK_Gross
		SET ProrateFactor = CASE when DATEDIFF(month, INCEPT__1, @vdtProcessToDate) < 0 then 0
								 when DATEDIFF(month, INCEPT__1, @vdtProcessToDate) = 0 then 0.1666666666666667
								 when DATEDIFF(month, INCEPT__1, @vdtProcessToDate) = 1 then .5
								 when DATEDIFF(month, INCEPT__1, @vdtProcessToDate) = 2 then 0.8333333333333333
								 else 1 end
		WHERE TXN_PROD_DEPT_CD = 'C8' and INCEPT__1 < '2015-04-01 00:00:00.000'


		/******************************************************************
		Calculate the earned premium by the end of the period.
		The idea is to get the earned premium for every transaction at the end of the period.
		********************************************************************/
		/* Testing period is not in scope for HK
		UPDATE AW_EDW.dbo._EarnBase_Current_PremiumHK_Gross
		SET CurrentEarnedAcctPremUSD = round(ProrateFactor * round(AcctPremUSD * .67, 2), 2) + round(CEARTPProrateFactor * round(AcctPremUSD * .30, 2), 2) + 
					round(CEARMPProrateFactor * (AcctPremUSD-round(AcctPremUSD * .67, 2)-round(AcctPremUSD * .30, 2)), 2),
			CurrentEarnedAcquisitionCostUSD = round(ProrateFactor * round(AcquisitionCostUSD * .67, 2), 2) + round(CEARTPProrateFactor * round(AcquisitionCostUSD * .30, 2), 2) + 
					round(CEARMPProrateFactor * (AcquisitionCostUSD-round(AcquisitionCostUSD * .67, 2)-round(AcquisitionCostUSD * .30, 2)), 2),
			CurrentEarnedAcctPremOrig = round(ProrateFactor * round(AcctPremOrig * .67, 2), 2) + round(CEARTPProrateFactor * round(AcctPremOrig * .30, 2), 2) + 
					round(CEARMPProrateFactor * (AcctPremOrig-round(AcctPremOrig * .67, 2)-round(AcctPremOrig * .30, 2)), 2),
			CurrentEarnedAcquisitionCostOrig = round(ProrateFactor * round(AcquisitionCostOrig * .67, 2), 2) + round(CEARTPProrateFactor * round(AcquisitionCostOrig * .30, 2), 2) + 
					round(CEARMPProrateFactor * (AcquisitionCostOrig-round(AcquisitionCostOrig * .67, 2)-round(AcquisitionCostOrig * .30, 2)), 2),
			CurrentEarnedAcctPremRPTCURR1 = round(ProrateFactor * round(AcctPremRPTCURR1 * .67, 2), 2) + round(CEARTPProrateFactor * round(AcctPremRPTCURR1 * .30, 2), 2) + 
					round(CEARMPProrateFactor * (AcctPremRPTCURR1-round(AcctPremRPTCURR1 * .67, 2)-round(AcctPremRPTCURR1 * .30, 2)), 2),
			CurrentEarnedAcquisitionCostRPTCURR1 = round(ProrateFactor * round(AcquisitionCostRPTCURR1 * .67, 2), 2) + round(CEARTPProrateFactor * round(AcquisitionCostRPTCURR1 * .30, 2), 2) + 
					round(CEARMPProrateFactor * (AcquisitionCostRPTCURR1-round(AcquisitionCostRPTCURR1 * .67, 2)-round(AcquisitionCostRPTCURR1 * .30, 2)), 2),
			CurrentEarnedAcctPremRPTCURR2 = round(ProrateFactor * round(AcctPremRPTCURR2 * .67, 2), 2) + round(CEARTPProrateFactor * round(AcctPremRPTCURR2 * .30, 2), 2) + 
					round(CEARMPProrateFactor * (AcctPremRPTCURR2-round(AcctPremRPTCURR2 * .67, 2)-round(AcctPremRPTCURR2 * .30, 2)), 2),
			CurrentEarnedAcquisitionCostRPTCURR2 = round(ProrateFactor * round(AcquisitionCostRPTCURR2 * .67, 2), 2) + round(CEARTPProrateFactor * round(AcquisitionCostRPTCURR2 * .30, 2), 2) + 
					round(CEARMPProrateFactor * (AcquisitionCostRPTCURR2-round(AcquisitionCostRPTCURR2 * .67, 2)-round(AcquisitionCostRPTCURR2 * .30, 2)), 2)
		WHERE TXN_PROD_DEPT_CD = 'CEAR' and MaintenancePeriod <> 0 AND INCEPT__1 < '2015-04-01 00:00:00.000' and TransactionLOBCode in ('EEA','EEAR','EEAS') and TestingPeriod <> 0
		*/

		UPDATE AW_EDW.dbo._EarnBase_Current_PremiumHK_Gross
		SET CurrentEarnedAcctPremUSD = round(ProrateFactor * round(AcctPremUSD * .97, 2), 2) + round(CEARMPProrateFactor * (AcctPremUSD-round(AcctPremUSD * .97, 2)), 2), 
			CurrentEarnedAcquisitionCostUSD = round(ProrateFactor * round(AcquisitionCostUSD * .97, 2), 2) + round(CEARMPProrateFactor * (AcquisitionCostUSD-round(AcquisitionCostUSD * .97, 2)), 2), 
			CurrentEarnedAcctPremOrig = round(ProrateFactor * round(AcctPremOrig * .97, 2), 2) + round(CEARMPProrateFactor * (AcctPremOrig-round(AcctPremOrig * .97, 2)), 2), 
			CurrentEarnedAcquisitionCostOrig = round(ProrateFactor * round(AcquisitionCostOrig * .97, 2), 2) + round(CEARMPProrateFactor * (AcquisitionCostOrig-round(AcquisitionCostOrig * .97, 2)), 2), 
			CurrentEarnedAcctPremRPTCURR1 = round(ProrateFactor * round(AcctPremRPTCURR1 * .97, 2), 2) + round(CEARMPProrateFactor * (AcctPremRPTCURR1-round(AcctPremRPTCURR1 * .97, 2)), 2), 
			CurrentEarnedAcquisitionCostRPTCURR1 = round(ProrateFactor * round(AcquisitionCostRPTCURR1 * .97, 2), 2) + round(CEARMPProrateFactor * (AcquisitionCostRPTCURR1-round(AcquisitionCostRPTCURR1 * .97, 2)), 2), 
			CurrentEarnedAcctPremRPTCURR2 = round(ProrateFactor * round(AcctPremRPTCURR2 * .97, 2), 2) + round(CEARMPProrateFactor * (AcctPremRPTCURR2-round(AcctPremRPTCURR2 * .97, 2)), 2), 
			CurrentEarnedAcquisitionCostRPTCURR2 = round(ProrateFactor * round(AcquisitionCostRPTCURR2 * .97, 2), 2) + round(CEARMPProrateFactor * (AcquisitionCostRPTCURR2-round(AcquisitionCostRPTCURR2 * .97, 2)), 2)
		WHERE TXN_PROD_DEPT_CD = 'CEAR' and MaintenancePeriod <> 0 and AccountingDate < '2015-04-01 00:00:00.000' and TransactionLOBCode in ('EEA','EEAR','EEAS') and TestingPeriod = 0

		UPDATE AW_EDW.dbo._EarnBase_Current_PremiumHK_Gross
		SET CurrentEarnedAcctPremUSD = round(ProrateFactor * round(AcctPremUSD * .97, 2), 2) + round(CEARMPProrateFactor * (AcctPremUSD-round(AcctPremUSD * .97, 2)), 2), 
			CurrentEarnedAcquisitionCostUSD = round(ProrateFactor * round(AcquisitionCostUSD * .97, 2), 2) + round(CEARMPProrateFactor * (AcquisitionCostUSD-round(AcquisitionCostUSD * .97, 2)), 2), 
			CurrentEarnedAcctPremOrig = round(ProrateFactor * round(AcctPremOrig * .97, 2), 2) + round(CEARMPProrateFactor * (AcctPremOrig-round(AcctPremOrig * .97, 2)), 2), 
			CurrentEarnedAcquisitionCostOrig = round(ProrateFactor * round(AcquisitionCostOrig * .97, 2), 2) + round(CEARMPProrateFactor * (AcquisitionCostOrig-round(AcquisitionCostOrig * .97, 2)), 2), 
			CurrentEarnedAcctPremRPTCURR1 = round(ProrateFactor * round(AcctPremRPTCURR1 * .97, 2), 2) + round(CEARMPProrateFactor * (AcctPremRPTCURR1-round(AcctPremRPTCURR1 * .97, 2)), 2), 
			CurrentEarnedAcquisitionCostRPTCURR1 = round(ProrateFactor * round(AcquisitionCostRPTCURR1 * .97, 2), 2) + round(CEARMPProrateFactor * (AcquisitionCostRPTCURR1-round(AcquisitionCostRPTCURR1 * .97, 2)), 2), 
			CurrentEarnedAcctPremRPTCURR2 = round(ProrateFactor * round(AcctPremRPTCURR2 * .97, 2), 2) + round(CEARMPProrateFactor * (AcctPremRPTCURR2-round(AcctPremRPTCURR2 * .97, 2)), 2), 
			CurrentEarnedAcquisitionCostRPTCURR2 = round(ProrateFactor * round(AcquisitionCostRPTCURR2 * .97, 2), 2) + round(CEARMPProrateFactor * (AcquisitionCostRPTCURR2-round(AcquisitionCostRPTCURR2 * .97, 2)), 2)
		WHERE TXN_PROD_DEPT_CD = 'CEAR' and MaintenancePeriod <> 0 and AccountingDate < '2015-04-01 00:00:00.000' and TransactionLOBCode not in ('EEA','EEAR','EEAS')

		UPDATE AW_EDW.dbo._EarnBase_Current_PremiumHK_Gross
		SET CurrentEarnedAcctPremUSD = round(ProrateFactor * round(AcctPremUSD * .8, 2), 2) + round(CEARMPProrateFactor * (AcctPremUSD-round(AcctPremUSD * .8, 2)), 2), 
			CurrentEarnedAcquisitionCostUSD = round(ProrateFactor * round(AcquisitionCostUSD * .8, 2), 2) + round(CEARMPProrateFactor * (AcquisitionCostUSD-round(AcquisitionCostUSD * .8, 2)), 2), 
			CurrentEarnedAcctPremOrig = round(ProrateFactor * round(AcctPremOrig * .8, 2), 2) + round(CEARMPProrateFactor * (AcctPremOrig-round(AcctPremOrig * .8, 2)), 2), 
			CurrentEarnedAcquisitionCostOrig = round(ProrateFactor * round(AcquisitionCostOrig * .8, 2), 2) + round(CEARMPProrateFactor * (AcquisitionCostOrig-round(AcquisitionCostOrig * .8, 2)), 2), 
			CurrentEarnedAcctPremRPTCURR1 = round(ProrateFactor * round(AcctPremRPTCURR1 * .8, 2), 2) + round(CEARMPProrateFactor * (AcctPremRPTCURR1-round(AcctPremRPTCURR1 * .8, 2)), 2), 
			CurrentEarnedAcquisitionCostRPTCURR1 = round(ProrateFactor * round(AcquisitionCostRPTCURR1 * .8, 2), 2) + round(CEARMPProrateFactor * (AcquisitionCostRPTCURR1-round(AcquisitionCostRPTCURR1 * .8, 2)), 2), 
			CurrentEarnedAcctPremRPTCURR2 = round(ProrateFactor * round(AcctPremRPTCURR2 * .8, 2), 2) + round(CEARMPProrateFactor * (AcctPremRPTCURR2-round(AcctPremRPTCURR2 * .8, 2)), 2), 
			CurrentEarnedAcquisitionCostRPTCURR2 = round(ProrateFactor * round(AcquisitionCostRPTCURR2 * .8, 2), 2) + round(CEARMPProrateFactor * (AcquisitionCostRPTCURR2-round(AcquisitionCostRPTCURR2 * .8, 2)), 2)
		WHERE TXN_PROD_DEPT_CD = 'CEAR' and MaintenancePeriod <> 0 and AccountingDate >= '2015-04-01 00:00:00.000'

		UPDATE AW_EDW.dbo._EarnBase_Current_PremiumHK_Gross
		SET CurrentEarnedAcctPremUSD = round(ProrateFactor * round(AcctPremUSD * .25, 2), 2) + round(MAProrateFactor * (AcctPremUSD-round(AcctPremUSD * .25, 2)), 2), 
			CurrentEarnedAcquisitionCostUSD = round(ProrateFactor * round(AcquisitionCostUSD * .25, 2), 2) + round(MAProrateFactor * (AcquisitionCostUSD-round(AcquisitionCostUSD * .25, 2)), 2), 
			CurrentEarnedAcctPremOrig = round(ProrateFactor * round(AcctPremOrig * .25, 2), 2) + round(MAProrateFactor * (AcctPremOrig-round(AcctPremOrig * .25, 2)), 2), 
			CurrentEarnedAcquisitionCostOrig = round(ProrateFactor * round(AcquisitionCostOrig * .25, 2), 2) + round(MAProrateFactor * (AcquisitionCostOrig-round(AcquisitionCostOrig * .25, 2)), 2), 
			CurrentEarnedAcctPremRPTCURR1 = round(ProrateFactor * round(AcctPremRPTCURR1 * .25, 2), 2) + round(MAProrateFactor * (AcctPremRPTCURR1-round(AcctPremRPTCURR1 * .25, 2)), 2), 
			CurrentEarnedAcquisitionCostRPTCURR1 = round(ProrateFactor * round(AcquisitionCostRPTCURR1 * .25, 2), 2) + round(MAProrateFactor * (AcquisitionCostRPTCURR1-round(AcquisitionCostRPTCURR1 * .25, 2)), 2), 
			CurrentEarnedAcctPremRPTCURR2 = round(ProrateFactor * round(AcctPremRPTCURR2 * .25, 2), 2) + round(MAProrateFactor * (AcctPremRPTCURR2-round(AcctPremRPTCURR2 * .25, 2)), 2), 
			CurrentEarnedAcquisitionCostRPTCURR2 = round(ProrateFactor * round(AcquisitionCostRPTCURR2 * .25, 2), 2) + round(MAProrateFactor * (AcquisitionCostRPTCURR2-round(AcquisitionCostRPTCURR2 * .25, 2)), 2)
		WHERE (TransactionLOBCode in ('C41', 'C4K') and EXP_DATE_GEN_WARRANTIES is not null) and not (TXN_PROD_DEPT_CD = 'CEAR' and MaintenancePeriod <> 0) 

		UPDATE AW_EDW.dbo._EarnBase_Current_PremiumHK_Gross
		SET CurrentEarnedAcctPremUSD = round(ProrateFactor * AcctPremUSD, 2), 
		  CurrentEarnedAcquisitionCostUSD = round(ProrateFactor * AcquisitionCostUSD, 2), 
		  CurrentEarnedAcctPremOrig = round(ProrateFactor * AcctPremOrig, 2), 
		  CurrentEarnedAcquisitionCostOrig = round(ProrateFactor * AcquisitionCostOrig, 2), 
		  CurrentEarnedAcctPremRPTCURR1 = round(ProrateFactor * AcctPremRPTCURR1, 2), 
		  CurrentEarnedAcquisitionCostRPTCURR1 = round(ProrateFactor * AcquisitionCostRPTCURR1, 2), 
		  CurrentEarnedAcctPremRPTCURR2 = round(ProrateFactor * AcctPremRPTCURR2, 2), 
		  CurrentEarnedAcquisitionCostRPTCURR2 = round(ProrateFactor * AcquisitionCostRPTCURR2, 2)
		WHERE not ((TXN_PROD_DEPT_CD = 'CEAR' and MaintenancePeriod <> 0) or
		      (TransactionLOBCode in ('C41', 'C4K') and EXP_DATE_GEN_WARRANTIES is not null))


		UPDATE AW_EDW.dbo._EarnBase_Current_PremiumHK_Gross
		SET MonthEarnedAcctPremUSD = CurrentEarnedAcctPremUSD - PreviousEarnedAcctPremUSD, 
		  MonthEarnedAcquisitionCostUSD = CurrentEarnedAcquisitionCostUSD - PreviousEarnedAcquisitionCostUSD, 
		  MonthEarnedAcctPremOrig = CurrentEarnedAcctPremOrig - PreviousEarnedAcctPremOrig, 
		  MonthEarnedAcquisitionCostOrig = CurrentEarnedAcquisitionCostOrig - PreviousEarnedAcquisitionCostOrig, 
		  MonthEarnedAcctPremRPTCURR1 = CurrentEarnedAcctPremRPTCURR1 - PreviousEarnedAcctPremRPTCURR1, 
		  MonthEarnedAcquisitionCostRPTCURR1 = CurrentEarnedAcquisitionCostRPTCURR1 - PreviousEarnedAcquisitionCostRPTCURR1, 
		  MonthEarnedAcctPremRPTCURR2 = CurrentEarnedAcctPremRPTCURR2 - PreviousEarnedAcctPremRPTCURR2, 
		  MonthEarnedAcquisitionCostRPTCURR2 = CurrentEarnedAcquisitionCostRPTCURR2 - PreviousEarnedAcquisitionCostRPTCURR2

		/************************************************************************************
		Add the calculated monthly gross earned premium to the EARNINGS.dbo.TBL_EP_MONTHLY_PREMIUMHK table
		*************************************************************************************/

		INSERT INTO EARNINGS.dbo.TBL_EP_MONTHLY_PREMIUMHK

		(
			PolicySectionDetailCode, 
			RIPolicySectionDetailCode, 
			PolicyNumber, 
			ParticipantNameCode, 
			OriginalCurrencyCode, 
			TransactionASLOB, 
			TransactionBranchCode, 
			TransactionInsurerCode, 
			TransactionAssuredCode, 
			TransactionLOBCode, 
			TransactionICPFlag, 
			TransactionICP, 
			AccountingDate, 
			EarnedPremUSD, 
			EarnedPremOrig, 
			EarnedCededPremUSD, 
			EarnedCededPremOrig, 
			EarnedAcquisitionCostUSD, 
			EarnedCededAcquisitionCostUSD, 
			AccountingPeriod, 
			ActualAcctPeriod, 
			EarnedAcquisitionCostOrig, 
			EarnedCededAcquisitionCostOrig, 
			TXN_PROD_DEPT_CD, 
			solvency_II_regulatory_key, 
			MBU, 
			L01, 
			L02, 
			L03, 
			L04, 
			L05, 
			L06, 
			L07, 
			L08, 
			L09, 
			L10, 
			GD1, 
			GD8, 
			RPTCURR1_CD, 
			EarnedPremRPTCURR1, 
			EarnedAcquisitionCostRPTCURR1, 
			EarnedCededPremRPTCURR1, 
			EarnedCededAcquisitionCostRPTCURR1, 
			RPTCURR2_CD, 
			EarnedPremRPTCURR2, 
			EarnedAcquisitionCostRPTCURR2, 
			EarnedCededPremRPTCURR2, 
			EarnedCededAcquisitionCostRPTCURR2, 
			REINSDESIGNATIONCODE1, 
			REINSDESIGNATIONCODE2, 
			ORIGN_BRKR_CD,
			TransactionREVCD
		)

		SELECT 
			PolicySectionDetailCode, 
			'Not classified at this level', 
			PolicyNumber, 
			'-9999        ', 
			OriginalCurrencyCode, 
			TransactionASLOB, 
			TransactionBranchCode, 
			TransactionInsurerCode, 
			TransactionAssuredCode, 
			TransactionLOBCode, 
			TransactionICPFlag, 
			CONVERT(DECIMAL(7, 5), TransactionICP) as TransactionICP, 
			@vdtProcessFromDate as AccountingDate, 
			SUM(MonthEarnedAcctPremUSD) as EarnedPremUSD, 
			SUM(MonthEarnedAcctPremOrig) as EarnedPremOrig, 
			0, 
			0, 
			SUM(MonthEarnedAcquisitionCostUSD) as EarnedAcquisitionCostUSD, 
			0, 
			@vsAccountingPeriod as AccountingPeriod, 
			CASE WHEN AcctPeriodForEarning = @vsAccountingPeriod THEN AcctPeriod ELSE NULL END as ActualAcctPeriod, 
			SUM(MonthEarnedAcquisitionCostOrig) as EarnedAcquisitionCostOrig, 
			0, 
			RTRIM(TXN_PROD_DEPT_CD) as TXN_PROD_DEPT_CD, 
			solvency_II_regulatory_key, 
			MBU, 
			L01, 
			L02, 
			L03, 
			L04, 
			L05, 
			L06, 
			L07, 
			L08, 
			L09, 
			L10, 
			GD1, 
			GD8, 
			RPTCURR1_CD, 
			SUM(MonthEarnedAcctPremRPTCURR1) as EarnedPremRPTCURR1, 
			SUM(MonthEarnedAcquisitionCostRPTCURR1) as EarnedAcquisitionCostRPTCURR1, 
			0, 
			0, 
			RPTCURR2_CD, 
			SUM(MonthEarnedAcctPremRPTCURR2) as EarnedPremRPTCURR2, 
			SUM(MonthEarnedAcquisitionCostRPTCURR2) as EarnedAcquisitionCostRPTCURR2, 
			0, 
			0, 
			REINSDESIGNATIONCODE1, 
			REINSDESIGNATIONCODE2, 
			ORIGN_BRKR_CD,
			TransactionREVCD
		FROM
			AW_EDW.dbo._EarnBase_Current_PremiumHK_Gross

		GROUP BY
			PolicySectionDetailCode , 
			PolicyNumber , 
			OriginalCurrencyCode , 
			TransactionASLOB , 
			TransactionBranchCode , 
			TransactionInsurerCode , 
			TransactionAssuredCode , 
			TransactionLOBCode , 
			TransactionICPFlag , 
			TransactionICP , 
			CASE WHEN AcctPeriodForEarning = @vsAccountingPeriod THEN AcctPeriod ELSE NULL END, 
			RTRIM(TXN_PROD_DEPT_CD) , 
			solvency_II_regulatory_key , 
			MBU , 
			L01 , 
			L02 , 
			L03 , 
			L04 , 
			L05 , 
			L06 , 
			L07 , 
			L08 , 
			L09 , 
			L10 , 
			GD1 , 
			GD8 , 
			RPTCURR1_CD , 
			RPTCURR2_CD, 
			REINSDESIGNATIONCODE1, 
			REINSDESIGNATIONCODE2,
			ORIGN_BRKR_CD,
			TransactionREVCD

		having SUM(MonthEarnedAcctPremUSD) <> 0 or
		    SUM(MonthEarnedAcctPremOrig) <> 0 or
		    SUM(MonthEarnedAcctPremRPTCURR1) <> 0 or
		    SUM(MonthEarnedAcctPremRPTCURR2) <> 0 or
		    SUM(MonthEarnedAcquisitionCostUSD) <> 0 or
		    SUM(MonthEarnedAcquisitionCostOrig) <> 0 or
		    SUM(MonthEarnedAcquisitionCostRPTCURR1) <> 0 or
		    SUM(MonthEarnedAcquisitionCostRPTCURR2) <> 0 
        	  
		SET @vn_rows_processed = ROWCOUNT_BIG()

		INSERT INTO legacy.premiumhk_earned_premiums

				  ( [PolicySectionDetailCode]
				  , [RIPolicySectionDetailCode]
				  , [PolicyNumber]
				  , [ParticipantCode]
				  , [OriginalCurrencyCode]
				  , [TransactionASLOB]
				  , [TransactionBranchCode]
				  , [TransactionBranchName]
				  , [TransactionBranchGroup]
				  , [TransactionInsurerCode]
				  , [TransactionAssuredCode]
				  , [TransactionLOBCode]
				  , [TransactionICPFlag]
				  , [TransactionICP]
				  , [TransactionProdDeptCode]
				  , [solvency_II_regulatory_key]
				  , [AccountingPeriod]
				  , [AccountingDate]
				  , [AdjAccountPeriod]
				  , [EarnedPremUSD]
				  , [EarnedCededPremUSD]
				  , [EarnedPremOrig]
				  , [EarnedCededPremOrig]
				  , [EarnedAcquisitionCostUSD]
				  , [EarnedCededAcquisitionCostUSD]
				  , [EarnedAcquisitionCostOrig]
				  , [EarnedCededAcquisitionCostOrig]
				  , [MBU]
				  , [L01]
				  , [L02]
				  , [L03]
				  , [L04]
				  , [L05]
				  , [L06]
				  , [L07]
				  , [L08]
				  , [L09]
				  , [L10]
				  , [GD1]
				  , [GD8]
				  , [RPTCURR1_CD]
				  , [EarnedPremRPTCURR1]
				  , [EarnedAcquisitionCostRPTCURR1]
				  , [EarnedCededPremRPTCURR1]
				  , [EarnedCededAcquisitionCostRPTCURR1]
				  , [RPTCURR2_CD]
				  , [EarnedPremRPTCURR2]
				  , [EarnedAcquisitionCostRPTCURR2]
				  , [EarnedCededPremRPTCURR2]
				  , [EarnedCededAcquisitionCostRPTCURR2]
				  , REINSDESIGNATIONCODE1 
				  , REINSDESIGNATIONCODE2 
				  , ORIGN_BRKR_CD		
				  , TransactionREVCD		
				  )

    SELECT PolicySectionDetailCode , 
        RIPolicySectionDetailCode , 
        CAST(PolicyNumber AS VARCHAR(75)) AS PolicyNumber , 
        CAST(RTRIM(ParticipantNameCode) AS VARCHAR(25)) AS ParticipantCode , 
        CAST(OriginalCurrencyCode AS VARCHAR(10)) AS OriginalCurrencyCode , 
        TransactionASLOB , 
        TransactionBranchCode , 
        CAST(MAP_TRX_BRCH.TXN_BRCH_NAME AS VARCHAR(100)) COLLATE database_default AS TransactionBranchName , 
        BrchGrp.BranchGroup COLLATE database_default AS TransactionBranchGroup , 
        TransactionInsurerCode , 
        TransactionAssuredCode , 
        CAST(TransactionLOBCode AS VARCHAR(30)) AS TransactionLOBCode , 
        TransactionICPFlag , 
        TransactionICP , 
        CAST(TXN_PROD_DEPT_CD AS VARCHAR(30)) AS TransactionProdDeptCode , 
        solvency_II_regulatory_key , 
        AccountingPeriod , 
        AccountingDate , 
        AccountingPeriod AS AdjAccountPeriod , 
        SUM(EarnedPremUSD) AS EarnedPremUSD , 
        SUM(EarnedCededPremUSD) AS EarnedCededPremUSD , 
        SUM(EarnedPremOrig) AS EarnedPremOrig , 
        SUM(EarnedCededPremOrig) AS EarnedCededPremOrig , 
        SUM(EarnedAcquisitionCostUSD) AS EarnedAcquisitionCostUSD , 
        SUM(EarnedCededAcquisitionCostUSD) AS EarnedCededAcquisitionCostUSD , 
        SUM(EarnedAcquisitionCostOrig) AS EarnedAcquisitionCostOrig , 
        SUM(EarnedCededAcquisitionCostOrig) AS EarnedCededAcquisitionCostOrig , 
        MBU , 
        L01 , 
        L02 , 
        L03 , 
        L04 , 
        L05 , 
        L06 , 
        L07 , 
        L08 , 
        L09 , 
        L10 , 
        GD1 , 
        GD8 , 
        RPTCURR1_CD , 
        sum(EarnedPremRPTCURR1) AS EarnedPremRPTCURR1 , 
        sum(EarnedAcquisitionCostRPTCURR1) AS EarnedAcquisitionCostRPTCURR1 , 
        sum(EarnedCededPremRPTCURR1) AS EarnedCededPremRPTCURR1 , 
        sum(EarnedCededAcquisitionCostRPTCURR1) AS EarnedCededAcquisitionCostRPTCURR1 , 
        RPTCURR2_CD , 
        sum(EarnedPremRPTCURR2) AS EarnedPremRPTCURR2 , 
        sum(EarnedAcquisitionCostRPTCURR2) AS EarnedAcquisitionCostRPTCURR2 , 
        sum(EarnedCededPremRPTCURR2) AS EarnedCededPremRPTCURR2 , 
        sum(EarnedCededAcquisitionCostRPTCURR2) AS EarnedCededAcquisitionCostRPTCURR2, 
        REINSDESIGNATIONCODE1, 
        REINSDESIGNATIONCODE2, 
        ORIGN_BRKR_CD,
        TransactionREVCD
        
    FROM EARNINGS.dbo.TBL_EP_MONTHLY_PREMIUMHK EP
      LEFT OUTER JOIN EDW_PREPROD.dbo.MAP_TRX_BRCH MAP_TRX_BRCH ON ep.TransactionBranchCode collate database_default = MAP_TRX_BRCH.TXN_BRCH_CD AND MAP_TRX_BRCH.END_DATE = '12/31/9999'
      LEFT OUTER JOIN EDW_STAGING.dbo.tmp_Branches BrchGrp ON ep.TransactionBranchCode COLLATE DATABASE_DEFAULT = BrchGrp.SUNBranch
    
    where AccountingPeriod = @vsAccountingPeriod
		and RIPolicySectionDetailCode = 'Not classified at this level'

    GROUP BY PolicySectionDetailCode , 
         RIPolicySectionDetailCode , 
         PolicyNumber , 
         ParticipantNameCode , 
         OriginalCurrencyCode , 
         TransactionASLOB , 
         TransactionBranchCode , 
         MAP_TRX_BRCH.TXN_BRCH_NAME , 
         BrchGrp.BranchGroup , 
         TransactionInsurerCode , 
         TransactionAssuredCode , 
         TransactionLOBCode , 
         TransactionICPFlag , 
         TransactionICP , 
         TXN_PROD_DEPT_CD , 
         solvency_II_regulatory_key , 
         AccountingPeriod , 
         AccountingDate , 
         MBU , 
         L01 , 
         L02 , 
         L03 , 
         L04 , 
         L05 , 
         L06 , 
         L07 , 
         L08 , 
         L09 , 
         L10 , 
         GD1 , 
         GD8 , 
         RPTCURR1_CD , 
         RPTCURR2_CD , 
         REINSDESIGNATIONCODE1, 
         REINSDESIGNATIONCODE2, 
         ORIGN_BRKR_CD,
         TransactionREVCD		 

		/****************Validation checks********************

		**********************************************/

		/***************************
		Earned Base MONTHLY check
		*****************************/

		SELECT @vnEarnedBaseCheck = COUNT(*)
		FROM
		(
			SELECT PolicySectionDetailCode, 
		      SUM(CurrentEarnedAcctPremUSD) as v1, 
		      SUM(CurrentEarnedAcquisitionCostUSD) as v2, 
		      SUM(CurrentEarnedAcctPremOrig) as v3, 
		      SUM(CurrentEarnedAcquisitionCostOrig) as v4, 
		      SUM(CurrentEarnedAcctPremRPTCURR1) as v5, 
		      SUM(CurrentEarnedAcquisitionCostRPTCURR1) as v6, 
		      SUM(CurrentEarnedAcctPremRPTCURR2) as v7, 
		      SUM(CurrentEarnedAcquisitionCostRPTCURR2) as v8
		  from AW_EDW.dbo._EarnBase_Current_PremiumHK_Gross
			GROUP BY PolicySectionDetailCode
		) v

		LEFT JOIN

		(
			SELECT PolicySectionDetailCode, 
		      SUM(EarnedPremUSD) AS u1, 
		      SUM(EarnedAcquisitionCostUSD) AS u2, 
		      SUM(EarnedPremOrig) AS u3, 
		      SUM(EarnedAcquisitionCostOrig) AS u4, 
		      SUM(EarnedPremRPTCURR1) AS u5, 
		      SUM(EarnedAcquisitionCostRPTCURR1) AS u6, 
		      SUM(EarnedPremRPTCURR2) AS u7, 
		      SUM(EarnedAcquisitionCostRPTCURR2) AS u8
		  FROM EARNINGS.dbo.TBL_EP_MONTHLY_PREMIUMHK
			where RIPolicySectionDetailCode = 'Not classified at this level'
			GROUP BY PolicySectionDetailCode
		) u
		ON u.PolicySectionDetailCode = v.PolicySectionDetailCode collate database_default
		WHERE v1 <> isnull(u1, 0) or
		   v2 <> isnull(u2, 0) or
		   v3 <> isnull(u3, 0) or
		   v4 <> isnull(u4, 0) or
		   v5 <> isnull(u5, 0) or
		   v6 <> isnull(u6, 0) or
		   v7 <> isnull(u7, 0) or
		   v8 <> isnull(u8, 0)

		/*********************
		EARNED PREMIUM CHECK
		*********************/

		SELECT @vnEarnedPremCheck = COUNT(*)
		FROM
		(
			SELECT PolicySectionDetailCode, 
		      SUM(AcctPremUSD) as v1, 
		      SUM(AcquisitionCostUSD) as v2, 
		      SUM(AcctPremOrig) as v3, 
		      SUM(AcquisitionCostOrig) as v4, 
		      SUM(AcctPremRPTCURR1) as v5, 
		      SUM(AcquisitionCostRPTCURR1) as v6, 
		      SUM(AcctPremRPTCURR2) as v7, 
		      SUM(AcquisitionCostRPTCURR2) as v8
		  from AW_EDW.dbo._EarnBase_Current_PremiumHK_Gross
			GROUP BY PolicySectionDetailCode
			having min(ProrateFactor) = 1 and min(MAProrateFactor) = 1 and min(CEARTPProrateFactor) = 1 and min(CEARMPProrateFactor) = 1
		) v

		LEFT JOIN

		(
			SELECT PolicySectionDetailCode, 
		      SUM(EarnedPremUSD) AS u1, 
		      SUM(EarnedAcquisitionCostUSD) AS u2, 
		      SUM(EarnedPremOrig) AS u3, 
		      SUM(EarnedAcquisitionCostOrig) AS u4, 
		      SUM(EarnedPremRPTCURR1) AS u5, 
		      SUM(EarnedAcquisitionCostRPTCURR1) AS u6, 
		      SUM(EarnedPremRPTCURR2) AS u7, 
		      SUM(EarnedAcquisitionCostRPTCURR2) AS u8
		  FROM EARNINGS.dbo.TBL_EP_MONTHLY_PREMIUMHK
			where RIPolicySectionDetailCode = 'Not classified at this level'
			GROUP BY PolicySectionDetailCode
		) u
		ON u.PolicySectionDetailCode = v.PolicySectionDetailCode collate database_default
		WHERE v1 <> isnull(u1, 0) or
		   v2 <> isnull(u2, 0) or
		   v3 <> isnull(u3, 0) or
		   v4 <> isnull(u4, 0) or
		   v5 <> isnull(u5, 0) or
		   v6 <> isnull(u6, 0) or
		   v7 <> isnull(u7, 0) or
		   v8 <> isnull(u8, 0)

		---CHECK AUDIT

		/*IF @vnEarnedBaseCheck <> 0 OR @vnEarnedPremCheck <> 0

		BEGIN

		---AUDIT RESULTS

		SET @vsAuditBody = 'Earned base validation failure count = ' + CONVERT(VARCHAR, @vnEarnedBaseCheck) + ';' + CHAR(10)
		+ 'Total Earned premium validation count = ' + CONVERT(VARCHAR, @vnEarnedPremCheck) + ';' + CHAR(10)

		---SEND EMAILS
		EXEC msdb.dbo.sp_send_dbmail 
						@recipients = 'Gray.Eastaugh@awacservices.com;Thomas.Pickrell@awacservices.com;satyamurthy.nambikani@awac.com', 
						@subject = 'PremiumHK Gross Earnings Monthly Audit Results', 
						@body = @vsAuditBody, 
						@body_format = 'HTML'
		END
		*/
		
		/*Gather info for etl_controller*/
			
		SET @vn_last_processed_event_id = SCOPE_IDENTITY()
		SELECT @vn_max_event_id = ISNULL(@vn_last_processed_event_id, 
		                 @vn_max_event_id)
                     
		SET @vs_user_message = 'PremiumHK gross earnings for ' + @vsAccountingPeriod + ' has been loaded into EARNINGS.dbo.TBL_EP_MONTHLY_PREMIUMHK'

	ENDPROC:

		SET @vdt_process_end_datetime = CURRENT_TIMESTAMP
                     
		/*Update etl_controller:*/
            
		EXEC etl.dbo.update_etl_controller @ps_process_name = @vs_process_name, 
		  @pn_rows_processed = @vn_rows_processed, 
		  @pdt_data_datetime = @vdt_data_datetime, 
		  @pdt_process_start_datetime = @vdt_process_start_datetime, 
		  @pdt_process_end_datetime = @vdt_process_end_datetime, 
		  @pn_error_number = @vn_error, @ps_comment = @vs_user_message, 
		  @pn_max_processed_event_id = @vn_max_event_id						
						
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

