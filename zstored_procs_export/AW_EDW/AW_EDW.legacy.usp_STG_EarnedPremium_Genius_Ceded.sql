-- Database: AW_EDW
-- Schema: legacy
-- Procedure: usp_STG_EarnedPremium_Genius_Ceded

CREATE PROCEDURE legacy.usp_STG_EarnedPremium_Genius_Ceded
AS 

	/********************************************************************************************************************************************************
	**		Name:	SP. AW_EDW.legacy.usp_STG_EarnedPremium_Genius_Ceded
	**		Desc:	Create Monthly Genius Ceded Earned Premium
	**		Tables: 
	**			EARNINGS.dbo.TBL_EP_MONTHLY
	**	 		
	**
	**		Date:		Author:			Description:
	**		----------	------------	---------------------------------------
	**		09/12/2012	Tom Pickrell		initial version
	**		11/14/2012	Tom Pickrell		increase STATSHEADERSEQ,  and the three other stat columns to varchar(30)
	**		01/31/2013	Tom Pickrell		performance tune
	**		02/25/2013	Tom Pickrell		Add solvency_II_regulatory_key
	**		04/23/2013	Tom Pickrell		Update earning pattern for M&A products
	**		06/17/2013	Tom Pickrell		Update routine to use EDW_PREPROD.dbo.LOOKUP_MONTH_END table to determine if need to run
	**		09/04/2013	Tom Pickrell		Update routine so expired policy U003259052/001 is fully earned by moving update statement in proc
	**		05/02/2014	Tom Pickrell		Don't convert STAT code fields to VARCHAR(30) to aviod truncation of data
	**		09/25/2014	Tom Pickrell		Update earning pattern for Onshore Construction products
	**		10/10/2014	Tom Pickrell		Update earning pattern for M&A products - fully earned policies eff on or after 10/1/2014
	**		03/12/2015	Tom Pickrell		Update earning pattern to fully earn when EARN_FULLY_AT_INCEPTION = 'Yes' for a policy
	**		05/07/2015	Tom Pickrell		Insert data into genius_earned_premiums from TBL_EP_MONTHLY
	**		06/30/2015	Tom Pickrell		Update for new fields for the Sun upgrade
	**		11/19/2015	Tom Pickrell		change where clause to use rs.accounting_period_date to filter transactions
	**		04/06/2016	Edwin Ignaci		Three new columns added (REINSDESIGNATIONCODE1,  REINSDESIGNATIONCODE2,  ORIGN_BRKR_CD)
	**		05/19/2016	Edwin Ignaci		CEAR_SPLIT_PCT Column added to Current and Previous Genius_Ceded tables
	**										Updated CEAR_SPLIT_PCT based on INCEPT__1 > = '2016-06-01 00:00:00.000' THEN .9 ELSE .8 for TXN_PROD_DEPT_CD = 'CEAR'
	**										Calcuated CurrentEarnedAcctCeded based on CEAR_SPLIT_PCT Column value
	**		07/20/2016	Tom Pickrell		Update code for earned premium treaties to fully earn ceded premium
	**		09/13/2016	Tom Pickrell		Add TransactionREVCD
	**		11/22/2016	Tom Pickrell		Increase assrd_cd to 100 chars
	**		03/07/2017	Tom Pickrell		Add GD8
	**		07/19/2017	Tom Pickrell		change query to use ATT_REV_CD_EDW table instead of ATT_REV_CD
	**		01/04/2021	Tom Pickrell		Update to use edw lookup tables
	**		09/30/2021	Tom Pickrell		Join to forcebatch table to force batch processing
	**		01/25/2022	Vladimir Savchuk	CededPolicyNumber's list added to calculation of ProrateFactor by TREATY_TYPE	
	**		07/19/2023	Tom Pickrell		For Bespoke London policies effective on or after 3/1/2023 earn over a 3 year staright line prorata pattern regardless of policy length 
	**		09/30/2024	Tom Pickrell		Update to use MAP_TRANSACTION_ASLOB_EDW table
	*****************************************************************************************************************************************************************/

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
    @vn_ceded_earnings_max_period VARCHAR(10) , 
    @vsProcedeClosed INT = 0 , 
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
		order by CloseDate desc
		
		/******************************************************************************************************************
		Determine if ceded earnings have already been processed for the retrieved accounting period,  if so do not run
		*******************************************************************************************************************/

		SELECT @vn_ceded_earnings_max_period = MAX(AccountingPeriod)
		FROM EARNINGS.dbo.TBL_EP_MONTHLY
		where RIPolicySectionDetailCode <> 'Not classified at this level'
		and PolicySectionDetailCode not like 'L%'

		IF @vn_ceded_earnings_max_period> = @vsAccountingPeriod
		BEGIN
			SET @vs_user_message = 'Genius ceded earnings for ' + @vsAccountingPeriod + ' has already been loaded into EARNINGS.dbo.TBL_EP_MONTHLY'
			GOTO ENDPROC----do not run the proc
		END

		/******************************************************************************************************************
		Determine if the accounting period in Procede has closed by checking for existence of record in ETL.Procede.OutwardBridge_EarningsControl table.
		If record found for accounting period,  Procede has been closed for ceded premium,  run the proc.
		If no record is found for accounting period,  Procede has not closed for ceded premium,  do not run the proc
		*******************************************************************************************************************/

		SELECT TOP 1 @vsProcedeClosed = 1
		FROM ETL.Procede.OutwardBridge_EarningsControl
		WHERE BookingPeriod = @vsAccountingPeriod

		IF @vsProcedeClosed = 0 
		BEGIN
			SET @vs_user_message = 'Procede has not been closed for accunting period ' + @vsAccountingPeriod + ' yet,  ceded earnings not loaded'
			GOTO ENDPROC----do not run the proc
		END

		/*************************************
		Get @vdtProcessFromDate, @vdtProcessToDate
		*************************************/

		SELECT @vdtProcessFromDate = MIN(Date_time),  @vdtProcessToDate = MAX(Date_time) FROM EARNINGS.dbo.STG_TDS_EP_TIME WHERE DT_ACCTPERIOD = @vsAccountingPeriod

		/********************************************
		Rename Tables
		********************************************/

		IF EXISTS (SELECT * FROM AW_EDW.dbo.sysobjects where name = '_EarnBase_Previous_Genius_Ceded')
		BEGIN
			DROP TABLE AW_EDW.dbo._EarnBase_Previous_Genius_Ceded
		END

		IF EXISTS (SELECT * FROM AW_EDW.dbo.sysobjects where name = '_EarnBase_Current_Genius_Ceded')
		BEGIN
			EXEC AW_EDW.dbo.sp_rename '_EarnBase_Current_Genius_Ceded',  '_EarnBase_Previous_Genius_Ceded'
		END

		/*******************************************************************************************
		Create _EarnBase_Current_Genius_Ceded. 
		********************************************************************************************/

		SELECT
			STATSHEADERSEQ, 
			StatsSecSeq, 
			StatsAmtSeq, 
			StatsPostingSeq, 
			EARNINGS_START_DATE as EarningsStart, 
			EARNINGS_END_DATE as EarningsEnd, 
			TIME_ACCOUNTED_TO_DATE.K2PERIOD_OF_TIME AS AcctToDate,  
			TIME_ACCOUNTED_FROM_DATE.K2PERIOD_OF_TIME AS AcctFromDate,  
			TIME_ACCOUNTED_DATE.K2PERIOD_OF_TIME as AccountingDate, 
			CONVERT(VARCHAR(30), MAP_POLICY.MSTR_PLCY_CD_2) AS PolicySectionDetailCode, 
			CONVERT(VARCHAR(30), MAP_CEDED_POLICY.MSTR_PLCY_CD_2) as RIPolicySectionDetailCode, 
			CONVERT(VARCHAR(50), MAP_CEDED_POLICY.PLCY_SECT_NAME) AS RIPolicySectionName, 
			CONVERT(VARCHAR(20), TIME_ACCOUNT_PERIOD.MONTH_CODE) AS AcctPeriod, 
			CONVERT(VARCHAR(20), PART_CD) AS ParticipantCode, 
			CONVERT(VARCHAR(255), PART_NAME) AS ParticipantName, 
			CONVERT(VARCHAR(25), ORIG_CURR_CD) as OriginalCurrencyCode, 
			CONVERT(VARCHAR(20), MAP_POLICY.PLCY_NBR) as PolicyNumber, 
			CONVERT(VARCHAR(100), MAP_CEDED_POLICY.MSTR_PLCY_NAME_1) as CededPolicyNumber, 
			AUDIT_NBR, 
			CONVERT(INT, 0) AS MonthNoOfDays, ---Days to earn for transaction this period
			CONVERT(INT, 0) AS TotalEarningDays, ---Total Days to earn transaction itd
			CONVERT(decimal(20, 19), 0) AS ProrateFactor, ---Total earnings proration pct

			CONVERT(MONEY, 0) AS PreviousEarnedAcctCededPremUSD, ---Earned premium at the beginning of the month
			CONVERT(MONEY, 0) AS CurrentEarnedAcctCededPremUSD, ---Earned premium at the end of the month
			CONVERT(MONEY, 0) AS MonthEarnedAcctCededPremUSD, 	---Total premium earned for the month
			CAST(CEDEDPREMIUMUSD AS MONEY) AS AcctCededPremUSD, 
			
			CONVERT(MONEY, 0) AS PreviousEarnedCededAcquisitionCostUSD, ---Earned premium at the beginning of the month
			CONVERT(MONEY, 0) AS CurrentEarnedCededAcquisitionCostUSD, ---Earned premium at the end of the month
			CONVERT(MONEY, 0) AS MonthEarnedCededAcquisitionCostUSD, 	---Total premium earned for the month
			CAST(CEDED_ACQUISITION_COST_US AS MONEY) AS CededAcquisitionCostUSD, 
			
			CONVERT(MONEY, 0) AS PreviousEarnedAcctCededPremOrig, ---Earned premium at the beginning of the month
			CONVERT(MONEY, 0) AS CurrentEarnedAcctCededPremOrig, ---Earned premium at the end of the month
			CONVERT(MONEY, 0) AS MonthEarnedAcctCededPremOrig, 	---Total premium earned for the month
			CAST(CEDEDPREMIUM AS MONEY) AS AcctCededPremOrig, 
			
			CONVERT(MONEY, 0) AS PreviousEarnedCededAcquisitionCostOrig, ---Earned premium at the beginning of the month
			CONVERT(MONEY, 0) AS CurrentEarnedCededAcquisitionCostOrig, ---Earned premium at the end of the month
			CONVERT(MONEY, 0) AS MonthEarnedCededAcquisitionCostOrig, 	---Total premium earned for the month
			CAST(CEDED_ACQUISITION_COST AS MONEY) AS CededAcquisitionCostOrig, 
			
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
			MAP_POLICY.INCEPT__1, 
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
			TDS.RPTCURR1_CD, 
			TDS.RPTCURR1 , 
			CONVERT(MONEY, 0) AS PreviousEarnedAcctCededPremRPTCURR1, 
			CONVERT(MONEY, 0) AS CurrentEarnedAcctCededPremRPTCURR1, 
			CONVERT(MONEY, 0) AS MonthEarnedAcctCededPremRPTCURR1, 
			CAST(ROUND(ISNULL(CEDEDPREMIUM, 0)*ISNULL(RPTCURR1, 0), 2) AS MONEY) AS AcctCededPremRPTCURR1, 
			CONVERT(MONEY, 0) AS PreviousEarnedCededAcquisitionCostRPTCURR1, 
			CONVERT(MONEY, 0) AS CurrentEarnedCededAcquisitionCostRPTCURR1, 
			CONVERT(MONEY, 0) AS MonthEarnedCededAcquisitionCostRPTCURR1, 
			CAST(ROUND(ISNULL(CEDED_ACQUISITION_COST, 0)*ISNULL(RPTCURR1, 0), 2) AS MONEY) AS CededAcquisitionCostRPTCURR1, 
			TDS.RPTCURR2_CD, 
			TDS.RPTCURR2, 
			CONVERT(MONEY, 0) AS PreviousEarnedAcctCededPremRPTCURR2, 
			CONVERT(MONEY, 0) AS CurrentEarnedAcctCededPremRPTCURR2, 
			CONVERT(MONEY, 0) AS MonthEarnedAcctCededPremRPTCURR2, 
			CAST(ROUND(ISNULL(CEDEDPREMIUM, 0)*ISNULL(RPTCURR2, 0), 2) AS MONEY) AS AcctCededPremRPTCURR2, 
			CONVERT(MONEY, 0) AS PreviousEarnedCededAcquisitionCostRPTCURR2, 
			CONVERT(MONEY, 0) AS CurrentEarnedCededAcquisitionCostRPTCURR2, 
			CONVERT(MONEY, 0) AS MonthEarnedCededAcquisitionCostRPTCURR2, 
			CAST(ROUND(ISNULL(CEDED_ACQUISITION_COST, 0)*ISNULL(RPTCURR2, 0), 2) AS MONEY) AS CededAcquisitionCostRPTCURR2, 
			TDS.REINSDESIGNATIONCODE1,  
			TDS.REINSDESIGNATIONCODE2,  
			CAST(ISNULL(OBRK.ORIGN_BRKR_CD, '-9999') as VARCHAR(10)) as ORIGN_BRKR_CD, 
			CONVERT(FLOAT, 0) AS CEAR_SPLIT_PCT,
			isnull(RITRTY.TREATY_TYPE,'Uncoded') as TREATY_TYPE,
			CONVERT(VARCHAR(10), case when REV.REV_CD_CD in ('FSL','TRR') then REV.REV_CD_CD else 'PRM' end) as TransactionREVCD
			
		INTO AW_EDW.dbo._EarnBase_Current_Genius_Ceded

		FROM  
			EDW_PREPROD.dbo.MAP_POLICY_DIRECT MAP_POLICY INNER JOIN
			EDW_PREPROD.dbo.ATT_PLCY_EDW ATT_PLCY ON MAP_POLICY.MSTR_PLCY_CD = ATT_PLCY.MSTR_PLCY_CD AND ATT_PLCY.END_DATE = '12/31/9999' INNER JOIN
			EDW_PREPROD.WHSUSR.RS_Direct_Underwriting TDS on MAP_POLICY.BE_ID = TDS.DIRECT_MSTR_PLCY_OID INNER JOIN
			EDW_PREPROD.dbo.MAP_POLICY_RI MAP_CEDED_POLICY ON TDS.CEDED_MSTR_PLCY_OID = MAP_CEDED_POLICY.BE_ID INNER JOIN
			EDW_PREPROD.dbo.MAP_TIME TIME_ACCOUNTED_DATE ON TDS.ACCOUNTING_DAY__OID = TIME_ACCOUNTED_DATE.BE_ID AND TIME_ACCOUNTED_DATE.END_DATE = '12/31/9999' INNER JOIN
			EDW_PREPROD.dbo.MAP_TIME TIME_ACCOUNTED_FROM_DATE ON TDS.ACCOUNTED_FROM_DAY__OID = TIME_ACCOUNTED_FROM_DATE.BE_ID AND TIME_ACCOUNTED_FROM_DATE.END_DATE = '12/31/9999' INNER JOIN
			EDW_PREPROD.dbo.MAP_TIME TIME_ACCOUNTED_TO_DATE ON TDS.ACCOUNTED_TO_DAY__OID = TIME_ACCOUNTED_TO_DATE.BE_ID AND TIME_ACCOUNTED_TO_DATE.END_DATE = '12/31/9999' INNER JOIN
			EDW_PREPROD.dbo.MAP_TRANSACTION_ASLOB_EDW MAP_TRANSACTION_ASLOB ON TDS.TRANSACTION_ASLOB_OID = MAP_TRANSACTION_ASLOB.BE_ID AND MAP_TRANSACTION_ASLOB.END_DATE = '12/31/9999' INNER JOIN
			EDW_PREPROD.dbo.MAP_TRX_BRCH MAP_TRX_BRCH ON TDS.TXN_BRCH_OID = MAP_TRX_BRCH.BE_ID AND MAP_TRX_BRCH.END_DATE = '12/31/9999' INNER JOIN
			EDW_PREPROD.dbo.MAP_TIME TIME_ACCOUNT_PERIOD ON TDS.ACCOUNTING_PERIOD_MONTH__ = TIME_ACCOUNT_PERIOD.BE_ID AND TIME_ACCOUNT_PERIOD.END_DATE = '12/31/9999' INNER JOIN
			EDW_PREPROD.dbo.MAP_PARTICIPANT_EDW MAP_PARTICIPANT ON TDS.PART_OID = MAP_PARTICIPANT.BE_ID AND MAP_PARTICIPANT.END_DATE = '12/31/9999' INNER JOIN --not required
			EDW_PREPROD.dbo.MAP_ORIGINAL_CURRENCY MAP_ORIG_CURRENCY ON TDS.ORIG_ORIG_CURR_OID = MAP_ORIG_CURRENCY.BE_ID AND MAP_ORIG_CURRENCY.END_DATE = '12/31/9999' INNER JOIN
			EDW_PREPROD.dbo.MAP_TRANSACTION_INSURER_EDW TRX_INSURER ON TDS.TRANSACTION_INSURER_OID=TRX_INSURER.BE_ID AND TRX_INSURER.END_DATE ='12/31/9999' INNER JOIN
			EDW_PREPROD.cognos.att_rev_cd REV ON TDS.REV_CD_OID = REV.old_be_id AND REV.END_DATE = '12/31/9999' INNER JOIN
			EDW_PREPROD.dbo.MAP_TRANSACTION_ASSURED_EDW TRX_ASSURED ON TDS.TRANSACTION_ASSURED_OID = TRX_ASSURED.BE_ID AND TRX_ASSURED.END_DATE = '12/31/9999' LEFT OUTER JOIN
			EDW_PREPROD.dbo.MAP_ORIG_BRKR OBRK ON TDS.ORIGN_BRKR_OID = OBRK.BE_ID AND OBRK.END_DATE = '12/31/9999' INNER JOIN
			EDW_PREPROD.dbo.MAP_TRANSACTION_LOB_EDW MAP_TRANS_LOB ON TDS.TRANSACTION_LOB_OID = MAP_TRANS_LOB.BE_ID AND MAP_TRANS_LOB.END_DATE = '12/31/9999' INNER JOIN
			EDW_PREPROD.dbo.MAP_TIME ENTRY_DATE_DAY ON TDS.ENTRY_DATE_DAY__OID = ENTRY_DATE_DAY.BE_ID AND ENTRY_DATE_DAY.END_DATE = '12/31/9999' LEFT OUTER JOIN
			EDW_PREPROD.dbo.LOOKUP_DRAGON_RI_TREATY RITRTY on TDS.CEDED_MSTR_PLCY_OID = RITRTY.RI_PLCY_SEC_DET_CODE
			LEFT JOIN AW_EDW.dbo.forcebatch AS fb ON 1 = 0

		/*********************************************************************************************************
		Get all ceded transactions where accounting period is < = accounting period being processed
		**********************************************************************************************************/

		WHERE TDS.source_key = 2
		and TDS.accounting_period_date <= @vdtProcessToDate
		and MAP_CEDED_POLICY.MSTR_PLCY_CD_2 <> 'Not classified at this level'
		option (recompile)

		CREATE UNIQUE CLUSTERED INDEX UCL__EarnBase_Current_Genius_Ceded_TransactionID ON AW_EDW.dbo._EarnBase_Current_Genius_Ceded(STATSHEADERSEQ, StatsSecSeq, StatsAmtSeq, StatsPostingSeq)

		/**************************************
		Get the Earned Premium at the start of the period.
		Update the _EarnBase_Current_Genius_Ceded from _EarnBase_Previous_Genius_Ceded
		***************************************/

		UPDATE _EarnBase_Current
		SET PreviousEarnedAcctCededPremUSD = ISNULL(_EarnBase.CurrentEarnedAcctCededPremUSD, 0), 
		  PreviousEarnedCededAcquisitionCostUSD = ISNULL(_EarnBase.CurrentEarnedCededAcquisitionCostUSD, 0), 
		  PreviousEarnedAcctCededPremOrig = ISNULL(_EarnBase.CurrentEarnedAcctCededPremOrig, 0), 
		  PreviousEarnedCededAcquisitionCostOrig = ISNULL(_EarnBase.CurrentEarnedCededAcquisitionCostOrig, 0), 
		  PreviousEarnedAcctCededPremRPTCURR1 = ISNULL(_EarnBase.CurrentEarnedAcctCededPremRPTCURR1, 0), 
		  PreviousEarnedCededAcquisitionCostRPTCURR1 = ISNULL(_EarnBase.CurrentEarnedCededAcquisitionCostRPTCURR1, 0), 
		  PreviousEarnedAcctCededPremRPTCURR2 = ISNULL(_EarnBase.CurrentEarnedAcctCededPremRPTCURR2, 0), 
		  PreviousEarnedCededAcquisitionCostRPTCURR2 = ISNULL(_EarnBase.CurrentEarnedCededAcquisitionCostRPTCURR2, 0), 
		  NewTransactionFlag = CASE WHEN _EarnBase.STATSHEADERSEQ IS NULL THEN 1 ELSE 0 END----The transaction did not exist in the previous table

		FROM AW_EDW.dbo._EarnBase_Current_Genius_Ceded _EarnBase_Current
		LEFT JOIN AW_EDW.dbo._EarnBase_Previous_Genius_Ceded _EarnBase
		ON _EarnBase_Current.STATSHEADERSEQ = _EarnBase.STATSHEADERSEQ
		AND _EarnBase_Current.StatsSecSeq = _EarnBase.StatsSecSeq
		AND _EarnBase_Current.StatsAmtSeq = _EarnBase.StatsAmtSeq
		AND _EarnBase_Current.StatsPostingSeq = _EarnBase.StatsPostingSeq

		/*********************************************************************************************************
		Delete transactions from AW_EDW.dbo._EarnBase_Current_Genius_Ceded where amounts = 0 and no prior earnings
		**********************************************************************************************************/

		DELETE FROM AW_EDW.dbo._EarnBase_Current_Genius_Ceded
		WHERE AcctCededPremUSD = 0 and PreviousEarnedAcctCededPremUSD = 0 and
		   CededAcquisitionCostUSD = 0 and PreviousEarnedCededAcquisitionCostUSD = 0 and
		   AcctCededPremOrig = 0 and PreviousEarnedAcctCededPremOrig = 0 and
		   CededAcquisitionCostOrig = 0 and PreviousEarnedCededAcquisitionCostOrig = 0 and
		   AcctCededPremRPTCURR1 = 0 and PreviousEarnedAcctCededPremRPTCURR1 = 0 and
		   CededAcquisitionCostRPTCURR1 = 0 and PreviousEarnedCededAcquisitionCostRPTCURR1 = 0 and
		   AcctCededPremRPTCURR2 = 0 and PreviousEarnedAcctCededPremRPTCURR2 = 0 and
		   CededAcquisitionCostRPTCURR2 = 0 and PreviousEarnedCededAcquisitionCostRPTCURR2 = 0

		/***********************
		From the current logic
		************************/

		UPDATE AW_EDW.dbo._EarnBase_Current_Genius_Ceded
			SET AcctFromDate = AcctToDate
			WHERE AcctFromDate > AcctToDate

		UPDATE 
			AW_EDW.dbo._EarnBase_Current_Genius_Ceded
		SET
			EarningsStart = AcctFromDate, 
			EarningsEnd = AcctToDate
		WHERE
			PolicyNumber IN ('C000727', 'P000275', 'P000321', 'P001684/001', 'U002950989/001', 'U005820388/001', 'U001977979/001', 'U003259052/001') or
			(EarningsStart < '01/01/1980' or EarningsEnd <'01/01/1980')

		/***********************
		From the current logic
		************************/

		UPDATE 
			_EarnBase
		SET EarningsStart = CASE WHEN (Policy.PolicyStatus = 'CA' AND PolicyEndorse.LastUpdatedDate > = Policy.ExpiryDate) AND
		                PolicyEndorse.LastUpdatedDate < AcctFromDate THEN PolicyEndorse.LastUpdatedDate ELSE AcctFromDate END, 
		  EarningsEnd  = CASE WHEN Policy.PolicyStatus = 'CA' AND PolicyEndorse.LastUpdatedDate > = Policy.ExpiryDate THEN
		            CASE WHEN PolicyEndorse.LastUpdatedDate < AcctFromDate THEN PolicyEndorse.LastUpdatedDate
		               WHEN AcctToDate < PolicyEndorse.LastUpdatedDate THEN AcctToDate
		               ELSE PolicyEndorse.LastUpdatedDate END
		            ELSE CASE WHEN Policy.ExpiryDate < AcctToDate THEN Policy.ExpiryDate ELSE AcctToDate END END 
		FROM   
			AW_EDW.dbo._EarnBase_Current_Genius_Ceded _EarnBase INNER JOIN
			EDW_Staging.dbo.MAP_POLICY_ZUMA Policy ON _EarnBase.PolicyNumber collate database_default = Policy.PolicyNumber collate database_default INNER JOIN
			EDW_STAGING.dbo.MAP_STG_CBE_Policy_EP PolicyEndorse ON Policy.PolicyNumber = PolicyEndorse.PolicyReferenceID AND 
			Policy.EndorsementNumber = PolicyEndorse.PolicyEndorsementNumber

		/***********************
		From the current logic
		************************/

		UPDATE 
			_EarnBase 
		SET
			AccountingDate = EarningsStart
		FROM
			AW_EDW.dbo._EarnBase_Current_Genius_Ceded _EarnBase INNER JOIN
			EDW_STAGING.dbo.STG_ADJUSTED_ACCOUNTING_PERIOD ON AUDIT_NBR COLLATE DATABASE_DEFAULT = AuditNumber

		/*************************
		Update accounting date for new transaction that were have previous AccountingDate
		*************************/

		UPDATE AW_EDW.dbo._EarnBase_Current_Genius_Ceded
		SET AccountingDate = @vdtProcessFromDate---This is essentially the current AccountingDate
		WHERE NewTransactionFlag = 1 AND AccountingDate < @vdtProcessFromDate
	
		UPDATE
			AW_EDW.dbo._EarnBase_Current_Genius_Ceded
		SET
			AcctDateForEarning = CONVERT(DATETIME, CAST(YEAR(AccountingDate) AS char(4)) + '-' + CAST(MONTH(AccountingDate) AS char(2)) + '-01'), 
			AcctPeriodForEarning = CAST(DATEPART(yy, AccountingDate) AS VARCHAR(4)) + '/' + CASE LEN(CAST(DATEPART(m, AccountingDate) AS VARCHAR(2))) 
				  WHEN 1 THEN ('0' + CAST(DATEPART(m, AccountingDate) AS VARCHAR(2))) 
				  WHEN 2 THEN CAST(DATEPART(m, AccountingDate) AS VARCHAR(2)) END

		/***********************
		From the current logic
		************************/
		-- Changes made 29-Dec-2008
		-- by Tom Quinn
		-- to factor in month end close dates pushing earnings into incorrect month
		-- 2008/04 issues
		UPDATE AW_EDW.dbo._EarnBase_Current_Genius_Ceded
		SET AcctPeriodForEarning = '2008/04', 
		AcctDateForEarning = '04/01/2008 00:00:00'
		WHERE AcctPeriodForEarning collate database_default <> replace(AcctPeriod, 'M', '/')
		AND AcctFromDate in ('3/29/2008',  '3/30/2008', '3/31/2008')
		and AcctPeriod = '2008M04'

		-- 2008/10 issues
		UPDATE AW_EDW.dbo._EarnBase_Current_Genius_Ceded
		SET AcctPeriodForEarning = '2008/10', 
		AcctDateForEarning = '10/01/2008 00:00:00'
		WHERE AcctPeriodForEarning collate database_default <> replace(AcctPeriod, 'M', '/')
		AND AcctFromDate in ('9/27/2008',  '9/28/2008', '9/29/2008',  '9/30/2008')
		AND Acctperiod = '2008M10'

		/****************************
		Update Earnings End Date. Adjust for the ProcessTo window,  since the earnings after the
		processto date will be taken care of in the following accounting period
		****************************/

		UPDATE AW_EDW.dbo._EarnBase_Current_Genius_Ceded
		SET EarningsEnd = EarningsStart
		WHERE EarningsEnd < EarningsStart

		UPDATE AW_EDW.dbo._EarnBase_Current_Genius_Ceded
		SET EXP_DATE_GEN_WARRANTIES = EarningsStart
		WHERE EXP_DATE_GEN_WARRANTIES is not null and
		   EXP_DATE_GEN_WARRANTIES < EarningsStart

		/******************************************
		For Bespoke London policies effective on or after 3/1/2023 earn over a 3 year staright line prorata pattern regardless of policy length 
		TXN_PROD_DEPT_CD = 'CB', TransactionBranchCode = 'LONDON', TransactionLOBCode = 'CB2', TransactionAssuredCode = 'STAT0634' (Comprehensive Auto Res.)
		******************************************/
		
		UPDATE AW_EDW.dbo._EarnBase_Current_Genius_Ceded
		SET EarningsEnd = DATEADD(year, 3, EarningsStart)
		WHERE TXN_PROD_DEPT_CD = 'CB'
		and TransactionBranchCode = 'LONDON'
		and TransactionLOBCode = 'CB2'
		and TransactionAssuredCode = 'STAT0634'
		and INCEPT__1 >= '3/1/2023'

		/******************************************
		Compute the total earning days
		Total Earning days should never be 0
		If Onshore Construction,  80% earned during project period,  20% earned during maintenance period
		If M&A product,  75% earned during general warranty period,  25% earned during entire policy period
		******************************************/

		UPDATE AW_EDW.dbo._EarnBase_Current_Genius_Ceded
		SET TotalEarningDays = CASE DATEDIFF(dd, EarningsStart, EXP_DATE_GEN_WARRANTIES) WHEN 0 THEN 1 ELSE DATEDIFF(dd, EarningsStart, EXP_DATE_GEN_WARRANTIES) END
		WHERE TXN_PROD_DEPT_CD = 'CEAR' and EXP_DATE_GEN_WARRANTIES is not null and EarningsStart < EXP_DATE_GEN_WARRANTIES and EXP_DATE_GEN_WARRANTIES < EarningsEnd

		UPDATE AW_EDW.dbo._EarnBase_Current_Genius_Ceded
		SET MATotalEarningDays = CASE DATEDIFF(dd, EXP_DATE_GEN_WARRANTIES, EarningsEnd) WHEN 0 THEN 1 ELSE DATEDIFF(dd, EXP_DATE_GEN_WARRANTIES, EarningsEnd) END
		WHERE TXN_PROD_DEPT_CD = 'CEAR' and EXP_DATE_GEN_WARRANTIES is not null and EarningsStart < EXP_DATE_GEN_WARRANTIES and EXP_DATE_GEN_WARRANTIES < EarningsEnd

		UPDATE AW_EDW.dbo._EarnBase_Current_Genius_Ceded
		SET TotalEarningDays = CASE DATEDIFF(dd, EarningsStart, EarningsEnd) WHEN 0 THEN 1 ELSE DATEDIFF(dd, EarningsStart, EarningsEnd) END
		WHERE not (TXN_PROD_DEPT_CD = 'CEAR' and EXP_DATE_GEN_WARRANTIES is not null and EarningsStart < EXP_DATE_GEN_WARRANTIES and EXP_DATE_GEN_WARRANTIES < EarningsEnd)

		UPDATE AW_EDW.dbo._EarnBase_Current_Genius_Ceded
		SET MATotalEarningDays = CASE DATEDIFF(dd, EarningsStart, EXP_DATE_GEN_WARRANTIES) WHEN 0 THEN 1 ELSE DATEDIFF(dd, EarningsStart, EXP_DATE_GEN_WARRANTIES) END
		WHERE (TransactionLOBCode in ('C41', 'C4K') and EXP_DATE_GEN_WARRANTIES is not null) and not (TXN_PROD_DEPT_CD = 'CEAR' and EXP_DATE_GEN_WARRANTIES is not null and EarningsStart < EXP_DATE_GEN_WARRANTIES and EXP_DATE_GEN_WARRANTIES < EarningsEnd) 

		/****************************
		This ensures that the entire unearned premium is earned at the end of the month 
		if totalearningdays are less than the number of days in the month. Also all transactions
		that start after the processtodate need to display 0 earnings or have earned 0 days in the processfrom to processto interval
		****************************/

		UPDATE AW_EDW.dbo._EarnBase_Current_Genius_Ceded
		SET MonthNoOfDays = CASE WHEN @vdtProcessToDate > = EarningsStart AND AccountingDate < = @vdtProcessToDate----for AcctPeriod > currentAcctPeriod,  premium earned in this month is 0
		THEN CASE
		WHEN TotalEarningDays < (DATEDIFF("d", EarningsStart, @vdtProcessToDate) + 1) THEN TotalEarningDays ELSE DATEDIFF("d", EarningsStart, @vdtProcessToDate) + 1 END
		ELSE
		0----No earnings for startdate beyond @vdtProcessToDate 
		END
		WHERE TXN_PROD_DEPT_CD = 'CEAR' and EXP_DATE_GEN_WARRANTIES is not null and EarningsStart < EXP_DATE_GEN_WARRANTIES and EXP_DATE_GEN_WARRANTIES < EarningsEnd

		UPDATE AW_EDW.dbo._EarnBase_Current_Genius_Ceded
		SET MAMonthNoOfDays = CASE WHEN @vdtProcessToDate > = EXP_DATE_GEN_WARRANTIES AND AccountingDate < = @vdtProcessToDate----for AcctPeriod > currentAcctPeriod,  premium earned in this month is 0
		THEN CASE
		WHEN MATotalEarningDays < (DATEDIFF("d", EXP_DATE_GEN_WARRANTIES, @vdtProcessToDate) + 1) THEN MATotalEarningDays ELSE DATEDIFF("d", EXP_DATE_GEN_WARRANTIES, @vdtProcessToDate) + 1 END
		ELSE
		0----No earnings for startdate beyond @vdtProcessToDate 
		END
		WHERE TXN_PROD_DEPT_CD = 'CEAR' and EXP_DATE_GEN_WARRANTIES is not null and EarningsStart < EXP_DATE_GEN_WARRANTIES and EXP_DATE_GEN_WARRANTIES < EarningsEnd

		UPDATE AW_EDW.dbo._EarnBase_Current_Genius_Ceded
		SET MonthNoOfDays = CASE WHEN @vdtProcessToDate > = EarningsStart AND AccountingDate < = @vdtProcessToDate----for AcctPeriod > currentAcctPeriod,  premium earned in this month is 0
		THEN CASE
		WHEN TotalEarningDays < (DATEDIFF("d", EarningsStart, @vdtProcessToDate) + 1) THEN TotalEarningDays ELSE DATEDIFF("d", EarningsStart, @vdtProcessToDate) + 1 END
		ELSE
		0----No earnings for startdate beyond @vdtProcessToDate 
		END
		WHERE not (TXN_PROD_DEPT_CD = 'CEAR' and EXP_DATE_GEN_WARRANTIES is not null and EarningsStart < EXP_DATE_GEN_WARRANTIES and EXP_DATE_GEN_WARRANTIES < EarningsEnd)

		UPDATE AW_EDW.dbo._EarnBase_Current_Genius_Ceded
		SET MAMonthNoOfDays = CASE WHEN @vdtProcessToDate > = EarningsStart AND AccountingDate < = @vdtProcessToDate----for AcctPeriod > currentAcctPeriod,  premium earned in this month is 0
		THEN CASE
		WHEN MATotalEarningDays < (DATEDIFF("d", EarningsStart, @vdtProcessToDate) + 1) THEN MATotalEarningDays ELSE DATEDIFF("d", EarningsStart, @vdtProcessToDate) + 1 END
		ELSE
		0----No earnings for startdate beyond @vdtProcessToDate 
		END
		WHERE (TransactionLOBCode in ('C41', 'C4K') and EXP_DATE_GEN_WARRANTIES is not null) and not (TXN_PROD_DEPT_CD = 'CEAR' and EXP_DATE_GEN_WARRANTIES is not null and EarningsStart < EXP_DATE_GEN_WARRANTIES and EXP_DATE_GEN_WARRANTIES < EarningsEnd) 

		/******************************************
		Compute the earnings proration factor
		If the TransactionLOBCode = 'C4C4' then earn the entire premium
		If the policy is a M&A policy and polciy effective date 10/1/14 and after then earn the entire premium
		If EARN_FULLY_AT_INCEPTION = 'Yes' then earn the entire premium
		******************************************/

		UPDATE AW_EDW.dbo._EarnBase_Current_Genius_Ceded
		SET ProrateFactor = case when TransactionLOBCode = 'C4C4' then 1 else convert(decimal, MonthNoOfDays) / convert(decimal, TotalEarningDays) end

		UPDATE AW_EDW.dbo._EarnBase_Current_Genius_Ceded
		SET MAProrateFactor = convert(decimal, MAMonthNoOfDays) / convert(decimal, MATotalEarningDays)
		WHERE (TransactionLOBCode in ('C41', 'C4K') and EXP_DATE_GEN_WARRANTIES is not null) or (TXN_PROD_DEPT_CD = 'CEAR' and EXP_DATE_GEN_WARRANTIES is not null and EarningsStart < EXP_DATE_GEN_WARRANTIES and EXP_DATE_GEN_WARRANTIES < EarningsEnd) 

		UPDATE AW_EDW.dbo._EarnBase_Current_Genius_Ceded
		SET ProrateFactor = 1, MAProrateFactor = 1
		WHERE TransactionLOBCode in ('C41', 'C4K') and INCEPT__1 > = '2014-10-01 00:00:00.000'

		UPDATE AW_EDW.dbo._EarnBase_Current_Genius_Ceded
		SET ProrateFactor = 1, MAProrateFactor = 1
		WHERE EARN_FULLY_AT_INCEPTION = 'Yes'

		UPDATE AW_EDW.dbo._EarnBase_Current_Genius_Ceded
		SET ProrateFactor = 1, MAProrateFactor = 1
		WHERE TREATY_TYPE in ('DBAFWVC','DBAFWVC2') 
			AND CededPolicyNumber NOT IN (	
				'20 ASA PRP X0L SR-01', '20 ASA PRP X0L SR-02', '20 ASA PRP X0L SR-03', '20 ASA PRP X0L SR-04',
				'20 ASAPRP XL CRC-01', '20 ASAPRP XL CRC-02', '20 ASAPRP XL CRC-03', '20 ASAPRP XL CRC-04',
				'20 ASIA PROP X0L-01', '20 ASIA PROP X0L-02', '20 ASIA PROP X0L-03', '20 ASIA PROP X0L-04')

		UPDATE AW_EDW.dbo._EarnBase_Current_Genius_Ceded
		SET ProrateFactor = 1, MAProrateFactor = 1
		WHERE TREATY_TYPE in ('DBAFWVC','DBAFWVC2') 
			AND CededPolicyNumber IN (	
				'20 ASA PRP X0L SR-01', '20 ASA PRP X0L SR-02', '20 ASA PRP X0L SR-03', '20 ASA PRP X0L SR-04',
				'20 ASAPRP XL CRC-01', '20 ASAPRP XL CRC-02', '20 ASAPRP XL CRC-03', '20 ASAPRP XL CRC-04',
				'20 ASIA PROP X0L-01', '20 ASIA PROP X0L-02', '20 ASIA PROP X0L-03', '20 ASIA PROP X0L-04')
			AND AccountingDate < '2022-01-01 00:00:00.000'

		/********************************************************************************************************
		Populate CEAR_SPLIT_PCT column based on  INCEPT__1 period 
		Rate changed based on request from Onshore Construction- Earnings Pattern Change Project -- on 05/18/2016
		**********************************************************************************************************/

		UPDATE AW_EDW.dbo._EarnBase_Current_Genius_Ceded 
		SET CEAR_SPLIT_PCT = CASE WHEN INCEPT__1 >= '2016-06-01 00:00:00.000' THEN .9 ELSE .8 END
		WHERE TXN_PROD_DEPT_CD = 'CEAR'


		/******************************************************************
		Calculate the earned premium by the end of the period.
		The idea is to get the earned premium for every transaction at the end of the period.
		********************************************************************/

		UPDATE AW_EDW.dbo._EarnBase_Current_Genius_Ceded
		SET CurrentEarnedAcctCededPremUSD = round(ProrateFactor * round(AcctCededPremUSD * CEAR_SPLIT_PCT, 2), 2) + round(MAProrateFactor * (AcctCededPremUSD-round(AcctCededPremUSD * CEAR_SPLIT_PCT, 2)), 2), 
			CurrentEarnedCededAcquisitionCostUSD = round(ProrateFactor * round(CededAcquisitionCostUSD * CEAR_SPLIT_PCT, 2), 2) + round(MAProrateFactor * (CededAcquisitionCostUSD-round(CededAcquisitionCostUSD * CEAR_SPLIT_PCT, 2)), 2), 
			CurrentEarnedAcctCededPremOrig = round(ProrateFactor * round(AcctCededPremOrig * CEAR_SPLIT_PCT, 2), 2) + round(MAProrateFactor * (AcctCededPremOrig-round(AcctCededPremOrig * CEAR_SPLIT_PCT, 2)), 2), 
			CurrentEarnedCededAcquisitionCostOrig = round(ProrateFactor * round(CededAcquisitionCostOrig * CEAR_SPLIT_PCT, 2), 2) + round(MAProrateFactor * (CededAcquisitionCostOrig-round(CededAcquisitionCostOrig * CEAR_SPLIT_PCT, 2)), 2), 
			CurrentEarnedAcctCededPremRPTCURR1 = round(ProrateFactor * round(AcctCededPremRPTCURR1 * CEAR_SPLIT_PCT, 2), 2) + round(MAProrateFactor * (AcctCededPremRPTCURR1-round(AcctCededPremRPTCURR1 * CEAR_SPLIT_PCT, 2)), 2), 
			CurrentEarnedCededAcquisitionCostRPTCURR1 = round(ProrateFactor * round(CededAcquisitionCostRPTCURR1 * CEAR_SPLIT_PCT, 2), 2) + round(MAProrateFactor * (CededAcquisitionCostRPTCURR1-round(CededAcquisitionCostRPTCURR1 * CEAR_SPLIT_PCT, 2)), 2), 
			CurrentEarnedAcctCededPremRPTCURR2 = round(ProrateFactor * round(AcctCededPremRPTCURR2 * CEAR_SPLIT_PCT, 2), 2) + round(MAProrateFactor * (AcctCededPremRPTCURR2-round(AcctCededPremRPTCURR2 * CEAR_SPLIT_PCT, 2)), 2), 
			CurrentEarnedCededAcquisitionCostRPTCURR2 = round(ProrateFactor * round(CededAcquisitionCostRPTCURR2 * CEAR_SPLIT_PCT, 2), 2) + round(MAProrateFactor * (CededAcquisitionCostRPTCURR2-round(CededAcquisitionCostRPTCURR2 * CEAR_SPLIT_PCT, 2)), 2)
		WHERE TXN_PROD_DEPT_CD = 'CEAR' and EXP_DATE_GEN_WARRANTIES is not null and EarningsStart < EXP_DATE_GEN_WARRANTIES and EXP_DATE_GEN_WARRANTIES < EarningsEnd

		UPDATE AW_EDW.dbo._EarnBase_Current_Genius_Ceded
		SET CurrentEarnedAcctCededPremUSD = round(ProrateFactor * round(AcctCededPremUSD * .25, 2), 2) + round(MAProrateFactor * (AcctCededPremUSD-round(AcctCededPremUSD * .25, 2)), 2), 
			CurrentEarnedCededAcquisitionCostUSD = round(ProrateFactor * round(CededAcquisitionCostUSD * .25, 2), 2) + round(MAProrateFactor * (CededAcquisitionCostUSD-round(CededAcquisitionCostUSD * .25, 2)), 2), 
			CurrentEarnedAcctCededPremOrig = round(ProrateFactor * round(AcctCededPremOrig * .25, 2), 2) + round(MAProrateFactor * (AcctCededPremOrig-round(AcctCededPremOrig * .25, 2)), 2), 
			CurrentEarnedCededAcquisitionCostOrig = round(ProrateFactor * round(CededAcquisitionCostOrig * .25, 2), 2) + round(MAProrateFactor * (CededAcquisitionCostOrig-round(CededAcquisitionCostOrig * .25, 2)), 2), 
			CurrentEarnedAcctCededPremRPTCURR1 = round(ProrateFactor * round(AcctCededPremRPTCURR1 * .25, 2), 2) + round(MAProrateFactor * (AcctCededPremRPTCURR1-round(AcctCededPremRPTCURR1 * .25, 2)), 2), 
			CurrentEarnedCededAcquisitionCostRPTCURR1 = round(ProrateFactor * round(CededAcquisitionCostRPTCURR1 * .25, 2), 2) + round(MAProrateFactor * (CededAcquisitionCostRPTCURR1-round(CededAcquisitionCostRPTCURR1 * .25, 2)), 2), 
			CurrentEarnedAcctCededPremRPTCURR2 = round(ProrateFactor * round(AcctCededPremRPTCURR2 * .25, 2), 2) + round(MAProrateFactor * (AcctCededPremRPTCURR2-round(AcctCededPremRPTCURR2 * .25, 2)), 2), 
			CurrentEarnedCededAcquisitionCostRPTCURR2 = round(ProrateFactor * round(CededAcquisitionCostRPTCURR2 * .25, 2), 2) + round(MAProrateFactor * (CededAcquisitionCostRPTCURR2-round(CededAcquisitionCostRPTCURR2 * .25, 2)), 2)
		WHERE (TransactionLOBCode in ('C41', 'C4K') and EXP_DATE_GEN_WARRANTIES is not null) and not (TXN_PROD_DEPT_CD = 'CEAR' and EXP_DATE_GEN_WARRANTIES is not null and EarningsStart < EXP_DATE_GEN_WARRANTIES and EXP_DATE_GEN_WARRANTIES < EarningsEnd) 

		UPDATE AW_EDW.dbo._EarnBase_Current_Genius_Ceded
		SET CurrentEarnedAcctCededPremUSD = round(ProrateFactor * AcctCededPremUSD, 2), 
		  CurrentEarnedCededAcquisitionCostUSD = round(ProrateFactor * CededAcquisitionCostUSD, 2), 
		  CurrentEarnedAcctCededPremOrig = round(ProrateFactor * AcctCededPremOrig, 2), 
		  CurrentEarnedCededAcquisitionCostOrig = round(ProrateFactor * CededAcquisitionCostOrig, 2), 
		  CurrentEarnedAcctCededPremRPTCURR1 = round(ProrateFactor * AcctCededPremRPTCURR1, 2), 
		  CurrentEarnedCededAcquisitionCostRPTCURR1 = round(ProrateFactor * CededAcquisitionCostRPTCURR1, 2), 
		  CurrentEarnedAcctCededPremRPTCURR2 = round(ProrateFactor * AcctCededPremRPTCURR2, 2), 
		  CurrentEarnedCededAcquisitionCostRPTCURR2 = round(ProrateFactor * CededAcquisitionCostRPTCURR2, 2)
		WHERE not ((TXN_PROD_DEPT_CD = 'CEAR' and EXP_DATE_GEN_WARRANTIES is not null and EarningsStart < EXP_DATE_GEN_WARRANTIES and EXP_DATE_GEN_WARRANTIES < EarningsEnd) or
		      (TransactionLOBCode in ('C41', 'C4K') and EXP_DATE_GEN_WARRANTIES is not null))

		UPDATE AW_EDW.dbo._EarnBase_Current_Genius_Ceded
		SET MonthEarnedAcctCededPremUSD = CurrentEarnedAcctCededPremUSD - PreviousEarnedAcctCededPremUSD, 
		  MonthEarnedCededAcquisitionCostUSD = CurrentEarnedCededAcquisitionCostUSD - PreviousEarnedCededAcquisitionCostUSD, 
		  MonthEarnedAcctCededPremOrig = CurrentEarnedAcctCededPremOrig - PreviousEarnedAcctCededPremOrig, 
		  MonthEarnedCededAcquisitionCostOrig = CurrentEarnedCededAcquisitionCostOrig - PreviousEarnedCededAcquisitionCostOrig, 
		  MonthEarnedAcctCededPremRPTCURR1 = CurrentEarnedAcctCededPremRPTCURR1 - PreviousEarnedAcctCededPremRPTCURR1, 
		  MonthEarnedCededAcquisitionCostRPTCURR1 = CurrentEarnedCededAcquisitionCostRPTCURR1 - PreviousEarnedCededAcquisitionCostRPTCURR1, 
		  MonthEarnedAcctCededPremRPTCURR2 = CurrentEarnedAcctCededPremRPTCURR2 - PreviousEarnedAcctCededPremRPTCURR2, 
		  MonthEarnedCededAcquisitionCostRPTCURR2 = CurrentEarnedCededAcquisitionCostRPTCURR2 - PreviousEarnedCededAcquisitionCostRPTCURR2

		/************************************************************************************
		Add the calculated monthly ceded earned premium to the EARNINGS.dbo.TBL_EP_MONTHLY table
		*************************************************************************************/

		INSERT INTO EARNINGS.dbo.TBL_EP_MONTHLY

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
			RIPolicySectionDetailCode, 
			PolicyNumber, 
			ParticipantCode, 
			OriginalCurrencyCode, 
			TransactionASLOB, 
			TransactionBranchCode, 
			TransactionInsurerCode, 
			TransactionAssuredCode, 
			TransactionLOBCode, 
			TransactionICPFlag, 
			CONVERT(DECIMAL(7, 5), TransactionICP) as TransactionICP, 
			@vdtProcessFromDate as AccountingDate, 
			0, 
			0, 
			SUM(MonthEarnedAcctCededPremUSD) as EarnedCededPremUSD, 
			SUM(MonthEarnedAcctCededPremOrig) as EarnedCededPremOrig, 
			0, 
			SUM(MonthEarnedCededAcquisitionCostUSD) as EarnedCededAcquisitionCostUSD, 
			@vsAccountingPeriod as AccountingPeriod, 
			CASE WHEN AcctPeriodForEarning = @vsAccountingPeriod THEN AcctPeriod ELSE NULL END as ActualAcctPeriod, 
			0, 
			SUM(MonthEarnedCededAcquisitionCostOrig) as EarnedCededAcquisitionCostOrig, 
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
			0, 
			0, 
			SUM(MonthEarnedAcctCededPremRPTCURR1) as EarnedCededPremRPTCURR1, 
			SUM(MonthEarnedCededAcquisitionCostRPTCURR1) as EarnedCededAcquisitionCostRPTCURR1, 
			RPTCURR2_CD, 
			0, 
			0, 
			SUM(MonthEarnedAcctCededPremRPTCURR2) as EarnedCededPremRPTCURR2, 
			SUM(MonthEarnedCededAcquisitionCostRPTCURR2) as EarnedCededAcquisitionCostRPTCURR2, 
			REINSDESIGNATIONCODE1,  
			REINSDESIGNATIONCODE2,  
			ORIGN_BRKR_CD,
			TransactionREVCD
		FROM
			AW_EDW.dbo._EarnBase_Current_Genius_Ceded

		GROUP BY
			PolicySectionDetailCode , 
			RIPolicySectionDetailCode , 
			PolicyNumber , 
			ParticipantCode , 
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

		having SUM(MonthEarnedAcctCededPremUSD) <> 0 or
		    SUM(MonthEarnedAcctCededPremOrig) <> 0 or
		    SUM(MonthEarnedAcctCededPremRPTCURR1) <> 0 or
		    SUM(MonthEarnedAcctCededPremRPTCURR2) <> 0 or
		    SUM(MonthEarnedCededAcquisitionCostUSD) <> 0 or
		    SUM(MonthEarnedCededAcquisitionCostOrig) <> 0 or
		    SUM(MonthEarnedCededAcquisitionCostRPTCURR1) <> 0 or
		    SUM(MonthEarnedCededAcquisitionCostRPTCURR2) <> 0
        	  
		SET @vn_rows_processed = ROWCOUNT_BIG()

		INSERT INTO legacy.genius_earned_premiums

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
        
    FROM EARNINGS.dbo.TBL_EP_MONTHLY EP
      LEFT OUTER JOIN EDW_PREPROD.dbo.MAP_TRX_BRCH MAP_TRX_BRCH ON ep.TransactionBranchCode collate database_default = MAP_TRX_BRCH.TXN_BRCH_CD AND MAP_TRX_BRCH.END_DATE = '12/31/9999'
      LEFT OUTER JOIN EDW_STAGING.dbo.tmp_Branches BrchGrp ON ep.TransactionBranchCode COLLATE DATABASE_DEFAULT = BrchGrp.SUNBranch
    
    where AccountingPeriod = @vsAccountingPeriod
		and RIPolicySectionDetailCode <> 'Not classified at this level'
		and PolicySectionDetailCode not like 'L%'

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
		      SUM(CurrentEarnedAcctCededPremUSD) as v1, 
		      SUM(CurrentEarnedCededAcquisitionCostUSD) as v2, 
		      SUM(CurrentEarnedAcctCededPremOrig) as v3, 
		      SUM(CurrentEarnedCededAcquisitionCostOrig) as v4, 
		      SUM(CurrentEarnedAcctCededPremRPTCURR1) as v5, 
		      SUM(CurrentEarnedCededAcquisitionCostRPTCURR1) as v6, 
		      SUM(CurrentEarnedAcctCededPremRPTCURR2) as v7, 
		      SUM(CurrentEarnedCededAcquisitionCostRPTCURR2) as v8
		  from AW_EDW.dbo._EarnBase_Current_Genius_Ceded
			GROUP BY PolicySectionDetailCode
		) v

		LEFT JOIN

		(
			SELECT PolicySectionDetailCode, 
		      SUM(EarnedCededPremUSD) AS u1, 
		      SUM(EarnedCededAcquisitionCostUSD) AS u2, 
		      SUM(EarnedCededPremOrig) AS u3, 
		      SUM(EarnedCededAcquisitionCostOrig) AS u4, 
		      SUM(EarnedCededPremRPTCURR1) AS u5, 
		      SUM(EarnedCededAcquisitionCostRPTCURR1) AS u6, 
		      SUM(EarnedCededPremRPTCURR2) AS u7, 
		      SUM(EarnedCededAcquisitionCostRPTCURR2) AS u8
		  FROM EARNINGS.dbo.TBL_EP_MONTHLY
			where RIPolicySectionDetailCode <> 'Not classified at this level'
			and PolicySectionDetailCode not like 'L%'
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
		      SUM(AcctCededPremUSD) as v1, 
		      SUM(CededAcquisitionCostUSD) as v2, 
		      SUM(AcctCededPremOrig) as v3, 
		      SUM(CededAcquisitionCostOrig) as v4, 
		      SUM(AcctCededPremRPTCURR1) as v5, 
		      SUM(CededAcquisitionCostRPTCURR1) as v6, 
		      SUM(AcctCededPremRPTCURR2) as v7, 
		      SUM(CededAcquisitionCostRPTCURR2) as v8
		  from AW_EDW.dbo._EarnBase_Current_Genius_Ceded
			GROUP BY PolicySectionDetailCode
			having min(ProrateFactor) = 1 and min(MAProrateFactor) = 1
		) v

		LEFT JOIN

		(
			SELECT PolicySectionDetailCode, 
		      SUM(EarnedCededPremUSD) AS u1, 
		      SUM(EarnedCededAcquisitionCostUSD) AS u2, 
		      SUM(EarnedCededPremOrig) AS u3, 
		      SUM(EarnedCededAcquisitionCostOrig) AS u4, 
		      SUM(EarnedCededPremRPTCURR1) AS u5, 
		      SUM(EarnedCededAcquisitionCostRPTCURR1) AS u6, 
		      SUM(EarnedCededPremRPTCURR2) AS u7, 
		      SUM(EarnedCededAcquisitionCostRPTCURR2) AS u8
		  FROM EARNINGS.dbo.TBL_EP_MONTHLY
			where RIPolicySectionDetailCode <> 'Not classified at this level'
			and PolicySectionDetailCode not like 'L%'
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

		/************************
		Uncoded ASLOB Check
		*************************/

		SELECT @vnTransactionASLOBCheck = COUNT(*)
		FROM earnings.dbo.TBL_EP_MONTHLY
		where TransactionASLOB = 'Uncoded'
		and RIPolicySectionDetailCode <> 'Not classified at this level'
		and PolicySectionDetailCode not like 'L%'

		/************************
		Uncoded ICP Check
		*************************/

		SELECT @vnTransactionICPCheck = COUNT(*)
		FROM earnings.dbo.TBL_EP_MONTHLY
		where TransactionICPFlag = 'Uncoded'
		and RIPolicySectionDetailCode <> 'Not classified at this level'
		and PolicySectionDetailCode not like 'L%'

		---CHECK AUDIT

		IF @vnEarnedBaseCheck <> 0 OR @vnEarnedPremCheck <> 0 OR @vnTransactionASLOBCheck <> 0 OR @vnTransactionICPCheck <> 0

		BEGIN

		---AUDIT RESULTS

		SET @vsAuditBody = 'Earned base validation failure count = ' + CONVERT(VARCHAR, @vnEarnedBaseCheck) + ';' + CHAR(10)
		+ 'Total Earned premium validation count = ' + CONVERT(VARCHAR, @vnEarnedPremCheck) + ';' + CHAR(10)
		+ 'Total Uncoded TransactionASLOB = ' + CONVERT(VARCHAR, @vnTransactionASLOBCheck) + ';' + CHAR(10)
		+ 'Total Uncoded TransactionICP = ' + CONVERT(VARCHAR, @vnTransactionICPCheck) + CHAR(10)

		---SEND EMAILS
		EXEC msdb.dbo.sp_send_dbmail 
						@recipients = 'Gray.Eastaugh@awacservices.com;Thomas.Pickrell@awacservices.com', 
						@subject = 'Genius Ceded Earnings Monthly Audit Results', 
						@body = @vsAuditBody, 
						@body_format = 'HTML'
		END

		/*Gather info for etl_controller*/
			
		SET @vn_last_processed_event_id = SCOPE_IDENTITY()
		SELECT @vn_max_event_id = ISNULL(@vn_last_processed_event_id, 
		                 @vn_max_event_id)
                     
		SET @vs_user_message = 'Genius ceded earnings for ' + @vsAccountingPeriod + ' has been loaded into EARNINGS.dbo.TBL_EP_MONTHLY'

	ENDPROC:

		SET @vdt_process_end_datetime = CURRENT_TIMESTAMP
                     
		/*Update etl_controller:*/
            
		EXEC etl.dbo.update_etl_controller @ps_process_name = @vs_process_name, 
		  @pn_rows_processed = @vn_rows_processed, 
		  @pdt_data_datetime = @vdt_data_datetime, 
		  @pdt_process_start_datetime = @vdt_process_start_datetime, 
		  @pdt_process_end_datetime = @vdt_process_end_datetime, 
		  @pn_error_number = @vn_error,  @ps_comment = @vs_user_message, 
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
      @pn_error_number = @vn_error,  @ps_comment = @vs_user_message, 
      @pn_max_processed_event_id = @vn_max_event_id
      
		/*Log error in error_log table */

    EXEC etl.dbo.insert_error_log @process_name = @vs_process_name, 
      @object_name = @vs_object_name,  @user_message = @vs_user_message, 
      @status = 0,  @remedy = 'Contact EDW team'

		/*Raise error to SQL Agent*/

    SET @vs_user_message = ERROR_MESSAGE() ;
    SET @vn_error_severity = ERROR_SEVERITY() ;
    SET @vn_error_state = ERROR_STATE() ;

    RAISERROR ( @vs_user_message,  @vn_error_severity,  @vn_error_state )

  END CATCH	

