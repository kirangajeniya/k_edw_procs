-- Database: AW_EDW
-- Schema: legacy
-- Procedure: usp_STG_EarnedPremium_Dragon_Ceded



CREATE PROCEDURE legacy.usp_STG_EarnedPremium_Dragon_Ceded
AS 

	/*****************************************************************************
	**		Name:	SP.  AW_EDW.legacy.usp_STG_EarnedPremium_Dragon_Ceded
	**		Desc:	Create Monthly Darwin Ceded Earned Premium
	**		Tables:  
	**			AW_EDW.legacy.darwin_earned_premiums
	**	 		
	**
	**		Date:		Author:			Description:
	**		----------	------------	---------------------------------------
	**		04/12/2012	Tom Pickrell		initial version
	**		05/03/2012	Tom Pickrell		add missing statistics creation for tables in edw_preprod
	**		05/14/2012	Tom Pickrell		Check ETL.Procede.OutwardBridge_EarningsControl table to determine if accounting
	**										period has been closed in Procede and determine if ceded earnings should run
	**		05/17/2012	Tom Pickrell		Add country and us business type to gross earnings table
	**		08/29/2012	Tom Pickrell		Update to load AW_EDW.legacy.darwin_earned_premiums table
	**		11/01/2012	Tom Pickrell		Add transaction_lob_code to AW_EDW.legacy.darwin_earned_premiums table
	**		11/14/2012	Tom Pickrell		increase STATSHEADERSEQ, and the three other stat columns to varchar(30)
	**		12/13/2012	Tom Pickrell		Add TransactionBranchGroup, TransactionLOBName and TransactionProdDeptName
	**		01/31/2013	Tom Pickrell		Performance tune
	**		02/25/2013	Tom Pickrell		Add solvency_II_regulatory_key
	**		04/18/2013	Tom Pickrell		Update earning pattern for M&A products
	**		05/30/2013	Tom Pickrell		Update proc to fully earn part code DRPT000002 - Allied World Assurance Corporation as commuted
	**		06/17/2013	Tom Pickrell		Update routine to use EDW_PREPROD.dbo.LOOKUP_MONTH_END table to determine if need to run
	**		05/02/2014	Tom Pickrell		Don't convert STAT code fields to VARCHAR(30) to aviod truncation of data
	**		10/10/2014	Tom Pickrell		Update earning pattern for M&A products - fully earned policies eff on or after 10/1/2014
	**		03/12/2015	Tom Pickrell		Update earning pattern to fully earn when EARN_FULLY_AT_INCEPTION = 'Yes' for a policy
	**		06/30/2015	Tom Pickrell		Update for new fields for the Sun upgrade
	**		11/11/2015	Tom Pickrell		Update for International US Business type
	**		11/19/2015	Tom Pickrell		change where clause to use rs.accounting_period_date to filter transactions
	**		04/06/2016	Edwin Ignaci		Three new columns added (REINSDESIGNATIONCODE1, REINSDESIGNATIONCODE2, ORIGN_BRKR_CD)
	**		09/13/2016	Tom Pickrell		Add TransactionREVCD
	**		11/22/2016	Tom Pickrell		Increase assrd_cd to 100 chars
	**		03/07/2017	Tom Pickrell		Add GD8
	**		07/19/2017	Tom Pickrell		Update earnings pattern for LOB Code C22LE - Legal Expense
	**		03/02/2020	Tom Pickrell		Update to use edw lookup tables
	**		09/30/2021	Tom Pickrell		Join to forcebatch table to force batch processing
	**		01/25/2022	Vladimir Savchuk	CededPolicyNumber's list added to calculation of ProrateFactor by TREATY_TYPE
	**		08/01/2022	Tom Pickrell		Update Legal Expense earnings pattern to handle leap year and not divide by 0
	**		09/30/2024	Tom Pickrell		Update to use MAP_TRANSACTION_ASLOB_EDW table
	***********************************************************************************************************************************/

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
        @vn_ceded_earnings_max_period  VARCHAR(10) ,
        @vsProcedeClosed INT=0 ,
        @vdtProcessFromDate AS DATETIME ,
        @vdtProcessToDate AS DATETIME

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

		SELECT top 1 @vdtCloseDate=Closedate,@vsAccountingPeriod=ReportingMonth
		FROM EDW_PREPROD.dbo.LOOKUP_MONTH_END
		where CloseDate < (SELECT sql_date FROM etl.dbo.DAY WHERE today = 1)
		order by CloseDate desc
		
		/******************************************************************************************************************
		Determine if ceded earnings have already been processed for the retrieved accounting period, if so do not run
		*******************************************************************************************************************/

		SELECT @vn_ceded_earnings_max_period=MAX(accounting_period)
		FROM AW_EDW.legacy.darwin_earned_premiums
		where ri_policy_section_detail_code <> 'Not classified at this level'

		IF @vn_ceded_earnings_max_period>=@vsAccountingPeriod
		BEGIN
			SET @vs_user_message = 'Dragon ceded earnings for ' + @vsAccountingPeriod + ' has already been loaded into darwin_earned_premiums table'
			GOTO ENDPROC----do not run the proc
		END

		/******************************************************************************************************************
		Determine if the accounting period in Procede has closed by checking for existence of record in ETL.Procede.OutwardBridge_EarningsControl table.
		If record found for accounting period, Procede has been closed for ceded premium, run the proc.
		If no record is found for accounting period, Procede has not closed for ceded premium, do not run the proc
		*******************************************************************************************************************/

		SELECT TOP 1 @vsProcedeClosed=1
		FROM ETL.Procede.OutwardBridge_EarningsControl
		WHERE BookingPeriod = @vsAccountingPeriod

		IF @vsProcedeClosed=0 
		BEGIN
			SET @vs_user_message = 'Procede has not been closed for accunting period ' + @vsAccountingPeriod + ' yet, ceded earnings not loaded'
			GOTO ENDPROC----do not run the proc
		END

		/******************************************************************************************************************
		We have determined that Procede has been closed for the prior month and earnings have not been processed yet, so run the proc
		Get @vdtProcessFromDate,@vdtProcessToDate
		*************************************/

		SELECT @vdtProcessFromDate=MIN(Date_time), @vdtProcessToDate=MAX(Date_time)FROM EARNINGS.dbo.STG_TDS_EP_TIME WHERE DT_ACCTPERIOD= @vsAccountingPeriod

		/********************************************
		Rename Tables
		********************************************/

		IF EXISTS (SELECT * FROM AW_EDW.dbo.sysobjects where name = '_EarnBase_Previous_Dragon_Ceded')
		BEGIN
			DROP TABLE AW_EDW.dbo._EarnBase_Previous_Dragon_Ceded
		END

		IF EXISTS (SELECT * FROM AW_EDW.dbo.sysobjects where name = '_EarnBase_Current_Dragon_Ceded')
		BEGIN
			EXEC AW_EDW.dbo.sp_rename '_EarnBase_Current_Dragon_Ceded',  '_EarnBase_Previous_Dragon_Ceded'
		END

		/*******************************************************************************
		Create _EarnBase_Current_Dragon_Ceded.
		*******************************************************************************/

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
			CONVERT(VARCHAR(30),MAP_POLICY.MSTR_PLCY_CD_2) AS PolicySectionDetailCode,
			CONVERT(VARCHAR(30),MAP_CEDED_POLICY.MSTR_PLCY_CD_1 + '001') as RIPolicySectionDetailCode,
			CONVERT(VARCHAR(50),MAP_CEDED_POLICY.PLCY_SECT_NAME) AS RIPolicySectionName,
			CONVERT(VARCHAR(20),TIME_ACCOUNT_PERIOD.MONTH_CODE) AS AcctPeriod,
			CONVERT(VARCHAR(20),PART_CD) AS ParticipantCode,
			CONVERT(VARCHAR(255),PART_NAME) AS ParticipantName,
			CONVERT(VARCHAR(25),ORIG_CURR_CD) as OriginalCurrencyCode,
			CONVERT(VARCHAR(30),MAP_POLICY.PLCY_NBR) as PolicyNumber,
			CONVERT(VARCHAR(100),coalesce(RITRTY.EDW_CededPolicyNumber,MAP_CEDED_POLICY.MSTR_PLCY_NAME_1)) as CededPolicyNumber,
			AUDIT_NBR,
			CONVERT(INT,0) AS MonthNoOfDays,---Days to earn for transaction this period
			CONVERT(INT,0) AS TotalEarningDays,---Total Days to earn transaction itd
			CONVERT(decimal(20,19),0) AS ProrateFactor,---Total earnings proration pct

			CONVERT(MONEY,0) AS PreviousEarnedAcctCededPremUSD,---Earned premium at the beginning of the month
			CONVERT(MONEY,0) AS CurrentEarnedAcctCededPremUSD,---Earned premium at the end of the month
			CONVERT(MONEY,0) AS MonthEarnedAcctCededPremUSD,	---Total premium earned for the month
			CAST(CEDEDPREMIUMUSD AS MONEY) AS AcctCededPremUSD,
			
			CONVERT(MONEY,0) AS PreviousEarnedCededAcquisitionCostUSD,---Earned premium at the beginning of the month
			CONVERT(MONEY,0) AS CurrentEarnedCededAcquisitionCostUSD,---Earned premium at the end of the month
			CONVERT(MONEY,0) AS MonthEarnedCededAcquisitionCostUSD,	---Total premium earned for the month
			CAST(CEDED_ACQUISITION_COST_US AS MONEY) AS CededAcquisitionCostUSD,
			
			CONVERT(MONEY,0) AS PreviousEarnedAcctSubjectPremUSD,---Earned premium at the beginning of the month
			CONVERT(MONEY,0) AS CurrentEarnedAcctSubjectPremUSD,---Earned premium at the end of the month
			CONVERT(MONEY,0) AS MonthEarnedAcctSubjectPremUSD,	---Total premium earned for the month
			CAST(DRW_SUBJECT_PREMIUM_USD AS MONEY) AS AcctSubjectPremUSD,
			
			CONVERT(MONEY,0) AS PreviousEarnedAcctCededPremOrig,---Earned premium at the beginning of the month
			CONVERT(MONEY,0) AS CurrentEarnedAcctCededPremOrig,---Earned premium at the end of the month
			CONVERT(MONEY,0) AS MonthEarnedAcctCededPremOrig,	---Total premium earned for the month
			CAST(CEDEDPREMIUM AS MONEY) AS AcctCededPremOrig,
			
			CONVERT(MONEY,0) AS PreviousEarnedCededAcquisitionCostOrig,---Earned premium at the beginning of the month
			CONVERT(MONEY,0) AS CurrentEarnedCededAcquisitionCostOrig,---Earned premium at the end of the month
			CONVERT(MONEY,0) AS MonthEarnedCededAcquisitionCostOrig,	---Total premium earned for the month
			CAST(CEDED_ACQUISITION_COST AS MONEY) AS CededAcquisitionCostOrig,
			
			CONVERT(MONEY,0) AS PreviousEarnedAcctSubjectPremOrig,---Earned premium at the beginning of the month
			CONVERT(MONEY,0) AS CurrentEarnedAcctSubjectPremOrig,---Earned premium at the end of the month
			CONVERT(MONEY,0) AS MonthEarnedAcctSubjectPremOrig,	---Total premium earned for the month
			CAST(DRW_SUBJECT_PREMIUM_ORIG AS MONEY) AS AcctSubjectPremOrig,
			
			CONVERT(VARCHAR(20),TRANSACTION_ASLOB_NAME) as TransactionASLOB,
			CONVERT(VARCHAR(25),TDS.FINPRODGROUP) as FinProdGroup,
			CONVERT(VARCHAR(50),TDS.RESERVEGROUP) as ReserveGroup,
			CONVERT(VARCHAR(10),MAP_TRX_BRCH.TXN_BRCH_CD) as TransactionBranchCode,
			CONVERT(VARCHAR(50),MAP_TRX_BRCH.TXN_BRCH_NAME) as TransactionBranchName,
			BrchGrp.BranchGroup as TransactionBranchGroup,
			CONVERT(VARCHAR(10),TRX_INSURER.TRANSACTION_INSURER_CODE) as TransactionInsurerCode,
			CONVERT(VARCHAR(255),TRX_INSURER.TRANSACTION_INSURER_NAME) as TransactionInsurerName,
			CONVERT(VARCHAR(100),MAP_POLICY.ASSRD_CD) as TransactionAssuredCode,
			CONVERT(VARCHAR(255),ASSRD.TRANSACTION_ASSURED_NAME) as TransactionAssuredName,
			CONVERT(VARCHAR(20),RTRIM(MAP_TRANS_LOB.TRANSACTION_LINE_OF_BUSIN)) as TransactionLOBCode,
			CONVERT(VARCHAR(100),RTRIM(MAP_TRANS_LOB.TRANSACTION_LOB_NAME)) as TransactionLOBName,
			TDS.TXN_PROD_DEPT_CD,
			TDS.TXN_PROD_DEPT_NM,
			CONVERT(VARCHAR(8),'') as AcctPeriodForEarning,
			CAST(NULL AS DATE) as AcctDateForEarning,
			CONVERT(VARCHAR(10),'') as AccountingDate_String,
			CAST(TRANSACTIONICPFLAG as VARCHAR(20)) as TransactionICPFlag,
			CAST(TRANSACTIONICP as VARCHAR(10)) as TransactionICP,
			CONVERT(bit,0) AS NewTransactionFlag,
			ENTRY_DATE_DAY.K2PERIOD_OF_TIME AS EntryDate,
			TDS.FINANCIALS_EXCHANGE_RATE AS ExchangeRate,
			TDS.DARWIN_TRX_ID,
			TDS.COVERAGE,
			MAP_POLICY.PLCY_STAT_CD,
			RITRTY.TREATY_TYPE,
			RITRTY.COMMUTEFLAG,
			RITRTY.COMMUTEDATE,
			CONVERT(VARCHAR(20),MAP_POLICY.ASSMD_DIRECT_NAME) as AssumedDirectFlag,
			TDS.solvency_II_regulatory_key,
			ATT_PLCY.EXP_DATE_GEN_WARRANTIES,
			CONVERT(INT,0) AS MAMonthNoOfDays,---Days to earn for transaction this period for M&A general warranty period
			CONVERT(INT,0) AS MATotalEarningDays,---Total Days to earn transaction itd for M&A general warranty period
			CONVERT(decimal(20,19),0) AS MAProrateFactor,---Total earnings proration pct for M&A general warranty period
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
			CONVERT(MONEY,0) AS PreviousEarnedAcctCededPremRPTCURR1,
			CONVERT(MONEY,0) AS CurrentEarnedAcctCededPremRPTCURR1,
			CONVERT(MONEY,0) AS MonthEarnedAcctCededPremRPTCURR1,
			CAST(ROUND(ISNULL(CEDEDPREMIUM,0)*ISNULL(RPTCURR1,0),2) AS MONEY) AS AcctCededPremRPTCURR1,
			CONVERT(MONEY,0) AS PreviousEarnedCededAcquisitionCostRPTCURR1,
			CONVERT(MONEY,0) AS CurrentEarnedCededAcquisitionCostRPTCURR1,
			CONVERT(MONEY,0) AS MonthEarnedCededAcquisitionCostRPTCURR1,
			CAST(ROUND(ISNULL(CEDED_ACQUISITION_COST,0)*ISNULL(RPTCURR1,0),2) AS MONEY) AS CededAcquisitionCostRPTCURR1,
			CONVERT(MONEY,0) AS PreviousEarnedAcctSubjectPremRPTCURR1,
			CONVERT(MONEY,0) AS CurrentEarnedAcctSubjectPremRPTCURR1,
			CONVERT(MONEY,0) AS MonthEarnedAcctSubjectPremRPTCURR1,
			CAST(ROUND(ISNULL(DRW_SUBJECT_PREMIUM_ORIG,0)*ISNULL(RPTCURR1,0),2) AS MONEY) AS AcctSubjectPremRPTCURR1,
			TDS.RPTCURR2_CD,
			TDS.RPTCURR2,
			CONVERT(MONEY,0) AS PreviousEarnedAcctCededPremRPTCURR2,
			CONVERT(MONEY,0) AS CurrentEarnedAcctCededPremRPTCURR2,
			CONVERT(MONEY,0) AS MonthEarnedAcctCededPremRPTCURR2,
			CAST(ROUND(ISNULL(CEDEDPREMIUM,0)*ISNULL(RPTCURR2,0),2) AS MONEY) AS AcctCededPremRPTCURR2,
			CONVERT(MONEY,0) AS PreviousEarnedCededAcquisitionCostRPTCURR2,
			CONVERT(MONEY,0) AS CurrentEarnedCededAcquisitionCostRPTCURR2,
			CONVERT(MONEY,0) AS MonthEarnedCededAcquisitionCostRPTCURR2,
			CAST(ROUND(ISNULL(CEDED_ACQUISITION_COST,0)*ISNULL(RPTCURR2,0),2) AS MONEY) AS CededAcquisitionCostRPTCURR2,
			CONVERT(MONEY,0) AS PreviousEarnedAcctSubjectPremRPTCURR2,
			CONVERT(MONEY,0) AS CurrentEarnedAcctSubjectPremRPTCURR2,
			CONVERT(MONEY,0) AS MonthEarnedAcctSubjectPremRPTCURR2,
			CAST(ROUND(ISNULL(DRW_SUBJECT_PREMIUM_ORIG,0)*ISNULL(RPTCURR2,0),2) AS MONEY) AS AcctSubjectPremRPTCURR2,
			TDS.REINSDESIGNATIONCODE1,
			TDS.REINSDESIGNATIONCODE2,
			CAST(ISNULL(OBRK.ORIGN_BRKR_CD,'-9999') as VARCHAR(10)) as ORIGN_BRKR_CD,
			CONVERT(VARCHAR(10), case when REV.REV_CD_CD in ('FSL','TRR') then REV.REV_CD_CD else 'PRM' end) as TransactionREVCD

		INTO AW_EDW.dbo._EarnBase_Current_Dragon_Ceded

		FROM         
			EDW_PREPROD.dbo.MAP_POLICY_DIRECT MAP_POLICY INNER JOIN
			EDW_PREPROD.dbo.ATT_PLCY_EDW ATT_PLCY ON MAP_POLICY.MSTR_PLCY_CD = ATT_PLCY.MSTR_PLCY_CD AND ATT_PLCY.END_DATE = '12/31/9999' INNER JOIN
			EDW_PREPROD.WHSUSR.RS_Direct_Underwriting TDS on MAP_POLICY.BE_ID = TDS.DIRECT_MSTR_PLCY_OID INNER JOIN
			EDW_PREPROD.dbo.MAP_POLICY_RI MAP_CEDED_POLICY ON TDS.CEDED_MSTR_PLCY_OID=MAP_CEDED_POLICY.BE_ID INNER JOIN
			EDW_PREPROD.dbo.MAP_TIME TIME_ACCOUNTED_DATE ON TDS.ACCOUNTING_DAY__OID = TIME_ACCOUNTED_DATE.BE_ID AND TIME_ACCOUNTED_DATE.END_DATE ='12/31/9999' INNER JOIN
			EDW_PREPROD.dbo.MAP_TIME TIME_ACCOUNTED_FROM_DATE ON TDS.ACCOUNTED_FROM_DAY__OID = TIME_ACCOUNTED_FROM_DATE.BE_ID AND TIME_ACCOUNTED_FROM_DATE.END_DATE ='12/31/9999' INNER JOIN
			EDW_PREPROD.dbo.MAP_TIME TIME_ACCOUNTED_TO_DATE ON TDS.ACCOUNTED_TO_DAY__OID = TIME_ACCOUNTED_TO_DATE.BE_ID AND TIME_ACCOUNTED_TO_DATE.END_DATE ='12/31/9999' INNER JOIN
			EDW_PREPROD.dbo.MAP_TRANSACTION_ASLOB_EDW MAP_TRANSACTION_ASLOB ON TDS.TRANSACTION_ASLOB_OID = MAP_TRANSACTION_ASLOB.BE_ID AND MAP_TRANSACTION_ASLOB.END_DATE ='12/31/9999' INNER JOIN
			EDW_PREPROD.dbo.MAP_TRX_BRCH MAP_TRX_BRCH ON TDS.TXN_BRCH_OID = MAP_TRX_BRCH.BE_ID AND MAP_TRX_BRCH.END_DATE ='12/31/9999' INNER JOIN
			EDW_PREPROD.dbo.MAP_TIME  TIME_ACCOUNT_PERIOD ON TDS.ACCOUNTING_PERIOD_MONTH__ = TIME_ACCOUNT_PERIOD.BE_ID AND TIME_ACCOUNT_PERIOD.END_DATE ='12/31/9999' INNER JOIN
			EDW_PREPROD.dbo.MAP_PARTICIPANT_EDW MAP_PARTICIPANT ON TDS.PART_OID=MAP_PARTICIPANT.BE_ID AND MAP_PARTICIPANT.END_DATE ='12/31/9999' INNER JOIN--not required
			EDW_PREPROD.dbo.MAP_ORIGINAL_CURRENCY MAP_ORIG_CURRENCY ON TDS.ORIG_ORIG_CURR_OID=MAP_ORIG_CURRENCY.BE_ID AND MAP_ORIG_CURRENCY.END_DATE ='12/31/9999' INNER JOIN
			EDW_PREPROD.dbo.MAP_TRANSACTION_INSURER_EDW TRX_INSURER ON TDS.TRANSACTION_INSURER_OID=TRX_INSURER.BE_ID AND TRX_INSURER.END_DATE ='12/31/9999' INNER JOIN
			EDW_PREPROD.cognos.att_rev_cd REV ON TDS.REV_CD_OID = REV.old_be_id AND REV.END_DATE = '12/31/9999' INNER JOIN
			EDW_PREPROD.dbo.MAP_TRANSACTION_ASSURED_EDW ASSRD ON MAP_POLICY.ASSRD_CD=ASSRD.TRANSACTION_ASSURED_CODE collate database_default AND ASSRD.END_DATE='12/31/9999' LEFT OUTER JOIN
			EDW_PREPROD.dbo.MAP_ORIG_BRKR OBRK ON TDS.ORIGN_BRKR_OID = OBRK.BE_ID AND OBRK.END_DATE ='12/31/9999' INNER JOIN
			EDW_PREPROD.dbo.MAP_TRANSACTION_LOB_EDW MAP_TRANS_LOB ON TDS.TRANSACTION_LOB_OID=MAP_TRANS_LOB.BE_ID AND MAP_TRANS_LOB.END_DATE ='12/31/9999' INNER JOIN
			EDW_PREPROD.dbo.MAP_TIME ENTRY_DATE_DAY ON TDS.ENTRY_DATE_DAY__OID = ENTRY_DATE_DAY.BE_ID AND ENTRY_DATE_DAY.END_DATE ='12/31/9999' LEFT OUTER JOIN
			EDW_PREPROD.dbo.LOOKUP_DRAGON_RI_TREATY RITRTY on MAP_CEDED_POLICY.MSTR_PLCY_CD_1 + '001' = RITRTY.RI_PLCY_SEC_DET_CODE LEFT OUTER JOIN
			EDW_STAGING.dbo.tmp_Branches BrchGrp ON MAP_TRX_BRCH.TXN_BRCH_CD COLLATE DATABASE_DEFAULT = BrchGrp.SUNBranch
			LEFT JOIN AW_EDW.dbo.forcebatch AS fb ON 1 = 0

		/*********************************************************************************************************
		Get all ceded transactions where accounting period is <= accounting period being processed and either
		the accounting period is the accouting period being processed or the earnings end date of the transaction
		is prior to the processed to date (this will only bring back the transactions that are not fully eanrned)
		**********************************************************************************************************/

		WHERE TDS.source_key = 3
		and TDS.accounting_period_date <= @vdtProcessToDate
		and (TIME_ACCOUNT_PERIOD.MONTH_CODE = replace(@vsAccountingPeriod,'/','M') or 
		     DATEADD(d,-1,DATEADD(mm, DATEDIFF(m,0,EARNINGS_END_DATE)+1,0)) >= @vdtProcessToDate or
		     DATEADD(d,-1,DATEADD(mm, DATEDIFF(m,0,ATT_PLCY.EXP_DATE_GEN_WARRANTIES)+1,0)) >= @vdtProcessToDate)
		and (CEDEDPREMIUMUSD <> 0 or CEDED_ACQUISITION_COST_US <> 0 or DRW_SUBJECT_PREMIUM_USD <> 0 or CEDEDPREMIUM <> 0 or CEDED_ACQUISITION_COST <> 0 or DRW_SUBJECT_PREMIUM_ORIG <> 0)
		option (recompile)

		CREATE UNIQUE CLUSTERED INDEX UCL__EarnBase_Current_Dragon_Ceded_TransactionID ON AW_EDW.dbo._EarnBase_Current_Dragon_Ceded(STATSHEADERSEQ,StatsSecSeq,StatsAmtSeq,StatsPostingSeq)

		/**************************************
		Get the Earned Premium at the start of the period.
		Update the _EarnBase_Current_Dragon_Ceded from _EarnBase_Previous_Dragon_Ceded
		***************************************/

		UPDATE _EarnBase_Current 
		SET PreviousEarnedAcctCededPremUSD=ISNULL(_EarnBase.CurrentEarnedAcctCededPremUSD,0),
			PreviousEarnedCededAcquisitionCostUSD=ISNULL(_EarnBase.CurrentEarnedCededAcquisitionCostUSD,0),
			PreviousEarnedAcctSubjectPremUSD=ISNULL(_EarnBase.CurrentEarnedAcctSubjectPremUSD,0),
			PreviousEarnedAcctCededPremOrig=ISNULL(_EarnBase.CurrentEarnedAcctCededPremOrig,0),
			PreviousEarnedCededAcquisitionCostOrig=ISNULL(_EarnBase.CurrentEarnedCededAcquisitionCostOrig,0),
			PreviousEarnedAcctSubjectPremOrig=ISNULL(_EarnBase.CurrentEarnedAcctSubjectPremOrig,0),
		    PreviousEarnedAcctCededPremRPTCURR1=ISNULL(_EarnBase.CurrentEarnedAcctCededPremRPTCURR1,0),
		    PreviousEarnedCededAcquisitionCostRPTCURR1=ISNULL(_EarnBase.CurrentEarnedCededAcquisitionCostRPTCURR1,0),
			PreviousEarnedAcctSubjectPremRPTCURR1=ISNULL(_EarnBase.CurrentEarnedAcctSubjectPremRPTCURR1,0),
		    PreviousEarnedAcctCededPremRPTCURR2=ISNULL(_EarnBase.CurrentEarnedAcctCededPremRPTCURR2,0),
		    PreviousEarnedCededAcquisitionCostRPTCURR2=ISNULL(_EarnBase.CurrentEarnedCededAcquisitionCostRPTCURR2,0),
			PreviousEarnedAcctSubjectPremRPTCURR2=ISNULL(_EarnBase.CurrentEarnedAcctSubjectPremRPTCURR2,0),
			NewTransactionFlag = CASE WHEN _EarnBase.STATSHEADERSEQ IS NULL THEN 1 ELSE 0 END----The transaction did not exist in the previous table

		FROM AW_EDW.dbo._EarnBase_Current_Dragon_Ceded _EarnBase_Current
		LEFT JOIN AW_EDW.dbo._EarnBase_Previous_Dragon_Ceded _EarnBase
		ON _EarnBase_Current.STATSHEADERSEQ =_EarnBase.STATSHEADERSEQ collate database_default
		AND _EarnBase_Current.StatsSecSeq =_EarnBase.StatsSecSeq collate database_default
		AND _EarnBase_Current.StatsAmtSeq =_EarnBase.StatsAmtSeq collate database_default
		AND _EarnBase_Current.StatsPostingSeq =_EarnBase.StatsPostingSeq collate database_default

		/*************************
		Update accounting dates current accounting period
		*************************/

		UPDATE
			AW_EDW.dbo._EarnBase_Current_Dragon_Ceded
		SET
			AcctPeriodForEarning=CAST(DATEPART(yy,@vdtProcessToDate) AS VARCHAR(4)) + '/' + CASE LEN(CAST(DATEPART(m,@vdtProcessToDate) AS VARCHAR(2))) 
				   WHEN 1 THEN ('0' + CAST(DATEPART(m,@vdtProcessToDate) AS VARCHAR(2))) 
				   WHEN 2 THEN CAST(DATEPART(m,@vdtProcessToDate) AS VARCHAR(2)) END,
			AcctDateForEarning=CAST(CAST(YEAR(@vdtProcessToDate) as VARCHAR(4)) + '-'+ CAST(MONTH(@vdtProcessToDate) as VARCHAR(2)) + '-01' as DATE),
			AccountingDate_String=CAST(YEAR(@vdtProcessToDate) as VARCHAR(4)) + '-'+ CAST(MONTH(@vdtProcessToDate) as VARCHAR(2)) + '-01'

		/****************************
		Update Earnings End Date. Adjust for the ProcessTo window, since the earnings after the
		processto date will be taken care of in the following accounting period
		****************************/

		UPDATE AW_EDW.dbo._EarnBase_Current_Dragon_Ceded
		SET EarningsEnd=EarningsStart
		WHERE EarningsEnd < EarningsStart

		UPDATE AW_EDW.dbo._EarnBase_Current_Dragon_Ceded
		SET EXP_DATE_GEN_WARRANTIES=EarningsStart
		WHERE EXP_DATE_GEN_WARRANTIES is not null and
		      EXP_DATE_GEN_WARRANTIES < EarningsStart

		/******************************************
		Compute the total earning days
		Total Earning days should never be 0
		******************************************/

		UPDATE AW_EDW.dbo._EarnBase_Current_Dragon_Ceded
		SET TotalEarningDays = CASE DATEDIFF(dd,EarningsStart,EarningsEnd) WHEN 0 THEN 1 ELSE DATEDIFF(dd,EarningsStart,EarningsEnd) END

		UPDATE AW_EDW.dbo._EarnBase_Current_Dragon_Ceded
		SET MATotalEarningDays = CASE DATEDIFF(dd,EarningsStart,EXP_DATE_GEN_WARRANTIES) WHEN 0 THEN 1 ELSE DATEDIFF(dd,EarningsStart,EXP_DATE_GEN_WARRANTIES) END
		WHERE EXP_DATE_GEN_WARRANTIES is not null

		UPDATE AW_EDW.dbo._EarnBase_Current_Dragon_Ceded
		SET TotalEarningDays = DATEDIFF(dd, EarningsStart, DATEADD(yy, 2, EarningsStart)),
		    MATotalEarningDays = DATEDIFF(dd, DATEADD(yy, 2, EarningsStart), EarningsEnd)
		WHERE TransactionLOBCode = 'C22LE' and DATEDIFF(dd, DATEADD(yy, 2, EarningsStart), EarningsEnd) > 0

		/****************************
		This ensures that the entire unearned premium is earned at the end of the month 
		if totalearningdays are less than the number of days in the month. Also all transactions
		that start after the processtodate need to display 0 earnings or have earned 0 days in the processfrom to processto interval
		****************************/

		UPDATE AW_EDW.dbo._EarnBase_Current_Dragon_Ceded
		SET MonthNoOfDays=CASE WHEN @vdtProcessToDate >= EarningsStart AND AccountingDate <=@vdtProcessToDate----for AcctPeriod > currentAcctPeriod, premium earned in this month is 0
		THEN CASE
		WHEN TotalEarningDays < (DATEDIFF("d",EarningsStart,@vdtProcessToDate) + 1) THEN TotalEarningDays ELSE DATEDIFF("d",EarningsStart,@vdtProcessToDate) + 1 END
		ELSE
		0----No earnings for startdate beyond @vdtProcessToDate 
		END

		UPDATE AW_EDW.dbo._EarnBase_Current_Dragon_Ceded
		SET MAMonthNoOfDays=CASE WHEN @vdtProcessToDate >= EarningsStart AND AccountingDate <=@vdtProcessToDate----for AcctPeriod > currentAcctPeriod, premium earned in this month is 0
		THEN CASE
		WHEN MATotalEarningDays < (DATEDIFF("d",EarningsStart,@vdtProcessToDate) + 1) THEN MATotalEarningDays ELSE DATEDIFF("d",EarningsStart,@vdtProcessToDate) + 1 END
		ELSE
		0----No earnings for startdate beyond @vdtProcessToDate 
		END
		WHERE EXP_DATE_GEN_WARRANTIES is not null

		UPDATE AW_EDW.dbo._EarnBase_Current_Dragon_Ceded
		SET MAMonthNoOfDays=CASE WHEN @vdtProcessToDate >= DATEADD(yy, 2, EarningsStart) AND AccountingDate <=@vdtProcessToDate----for AcctPeriod > currentAcctPeriod, premium earned in this month is 0
		THEN CASE
		WHEN MATotalEarningDays < (DATEDIFF("d",DATEADD(yy, 2, EarningsStart),@vdtProcessToDate) + 1) THEN MATotalEarningDays ELSE DATEDIFF("d",DATEADD(yy, 2, EarningsStart),@vdtProcessToDate) + 1 END
		ELSE
		0----No earnings for startdate beyond @vdtProcessToDate 
		END
		WHERE TransactionLOBCode = 'C22LE' and DATEDIFF(dd, DATEADD(yy, 2, EarningsStart), EarningsEnd) > 0

		/***********************************************************************************
		Compute the earnings proration factor
		If the policy status is Cancelled, Void or deleted then earn the entire premium
		If the policy is dba or fwvc then earn the entire premium
		If the treaty has been commuted then earn the entire premium
		Particpant code DRPT000002 - Allied World Assurance Corporation has been commuted - earn the entire premium
		If the policy is a M&A policy and policy effective date 10/1/14 and after then earn the entire premium
		If EARN_FULLY_AT_INCEPTION = 'Yes' then earn the entire premium
		************************************************************************************/

		UPDATE AW_EDW.dbo._EarnBase_Current_Dragon_Ceded
		SET ProrateFactor=case when PLCY_STAT_CD in ('CA','VOID','DELETED') then 1
							   when TREATY_TYPE in ('DBAFWVC','DBAFWVC2') 
									AND CededPolicyNumber NOT IN (	
										'20 ASA PRP X0L SR-01', '20 ASA PRP X0L SR-02', '20 ASA PRP X0L SR-03', '20 ASA PRP X0L SR-04',
										'20 ASAPRP XL CRC-01', '20 ASAPRP XL CRC-02', '20 ASAPRP XL CRC-03', '20 ASAPRP XL CRC-04',
										'20 ASIA PROP X0L-01', '20 ASIA PROP X0L-02', '20 ASIA PROP X0L-03', '20 ASIA PROP X0L-04') then 1
							   when TREATY_TYPE in ('DBAFWVC','DBAFWVC2') 
									AND CededPolicyNumber IN (	
										'20 ASA PRP X0L SR-01', '20 ASA PRP X0L SR-02', '20 ASA PRP X0L SR-03', '20 ASA PRP X0L SR-04',
										'20 ASAPRP XL CRC-01', '20 ASAPRP XL CRC-02', '20 ASAPRP XL CRC-03', '20 ASAPRP XL CRC-04',
										'20 ASIA PROP X0L-01', '20 ASIA PROP X0L-02', '20 ASIA PROP X0L-03', '20 ASIA PROP X0L-04')
									AND AccountingDate < '2022-01-01 00:00:00.000' then 1
							   when ParticipantCode = 'DRPT000002' then 1
							   when (ISNULL(COMMUTEFLAG,'N') = 'Y' and COMMUTEDATE is not null and @vdtProcessToDate > COMMUTEDATE) then 1
							   else convert(decimal,MonthNoOfDays) / convert(decimal,TotalEarningDays) end

		UPDATE AW_EDW.dbo._EarnBase_Current_Dragon_Ceded
		SET MAProrateFactor=case when PLCY_STAT_CD in ('CA','VOID','DELETED') then 1
							   when TREATY_TYPE in ('DBAFWVC','DBAFWVC2') 
									AND CededPolicyNumber NOT IN (	
										'20 ASA PRP X0L SR-01', '20 ASA PRP X0L SR-02', '20 ASA PRP X0L SR-03', '20 ASA PRP X0L SR-04',
										'20 ASAPRP XL CRC-01', '20 ASAPRP XL CRC-02', '20 ASAPRP XL CRC-03', '20 ASAPRP XL CRC-04',
										'20 ASIA PROP X0L-01', '20 ASIA PROP X0L-02', '20 ASIA PROP X0L-03', '20 ASIA PROP X0L-04') then 1
							   when TREATY_TYPE in ('DBAFWVC','DBAFWVC2') 
									AND CededPolicyNumber IN (	
										'20 ASA PRP X0L SR-01', '20 ASA PRP X0L SR-02', '20 ASA PRP X0L SR-03', '20 ASA PRP X0L SR-04',
										'20 ASAPRP XL CRC-01', '20 ASAPRP XL CRC-02', '20 ASAPRP XL CRC-03', '20 ASAPRP XL CRC-04',
										'20 ASIA PROP X0L-01', '20 ASIA PROP X0L-02', '20 ASIA PROP X0L-03', '20 ASIA PROP X0L-04')
									AND AccountingDate < '2022-01-01 00:00:00.000' then 1
							     when ParticipantCode = 'DRPT000002' then 1
							     when (ISNULL(COMMUTEFLAG,'N') = 'Y' and COMMUTEDATE is not null and @vdtProcessToDate > COMMUTEDATE) then 1
							     else convert(decimal,MAMonthNoOfDays) / convert(decimal,MATotalEarningDays) end
		WHERE EXP_DATE_GEN_WARRANTIES is not null

		UPDATE AW_EDW.dbo._EarnBase_Current_Dragon_Ceded
		SET MAProrateFactor=case when PLCY_STAT_CD in ('CA','VOID','DELETED') then 1
							   when TREATY_TYPE in ('DBAFWVC','DBAFWVC2') 
									AND CededPolicyNumber NOT IN (	
										'20 ASA PRP X0L SR-01', '20 ASA PRP X0L SR-02', '20 ASA PRP X0L SR-03', '20 ASA PRP X0L SR-04',
										'20 ASAPRP XL CRC-01', '20 ASAPRP XL CRC-02', '20 ASAPRP XL CRC-03', '20 ASAPRP XL CRC-04',
										'20 ASIA PROP X0L-01', '20 ASIA PROP X0L-02', '20 ASIA PROP X0L-03', '20 ASIA PROP X0L-04') then 1
							   when TREATY_TYPE in ('DBAFWVC','DBAFWVC2') 
									AND CededPolicyNumber IN (	
										'20 ASA PRP X0L SR-01', '20 ASA PRP X0L SR-02', '20 ASA PRP X0L SR-03', '20 ASA PRP X0L SR-04',
										'20 ASAPRP XL CRC-01', '20 ASAPRP XL CRC-02', '20 ASAPRP XL CRC-03', '20 ASAPRP XL CRC-04',
										'20 ASIA PROP X0L-01', '20 ASIA PROP X0L-02', '20 ASIA PROP X0L-03', '20 ASIA PROP X0L-04')
									AND AccountingDate < '2022-01-01 00:00:00.000' then 1
							     when ParticipantCode = 'DRPT000002' then 1
							     when (ISNULL(COMMUTEFLAG,'N') = 'Y' and COMMUTEDATE is not null and @vdtProcessToDate > COMMUTEDATE) then 1
							     else convert(decimal,MAMonthNoOfDays) / convert(decimal,MATotalEarningDays) end
		WHERE TransactionLOBCode = 'C22LE' and DATEDIFF(dd, DATEADD(yy, 2, EarningsStart), EarningsEnd) > 0

		UPDATE AW_EDW.dbo._EarnBase_Current_Dragon_Ceded
		SET ProrateFactor = 1,MAProrateFactor = 1
		WHERE TransactionLOBCode in ('C41','C4K') and INCEPT__1 >= '2014-10-01 00:00:00.000'

		UPDATE AW_EDW.dbo._EarnBase_Current_Dragon_Ceded
		SET ProrateFactor = 1,MAProrateFactor = 1
		WHERE EARN_FULLY_AT_INCEPTION = 'Yes'

		/******************************************************************
		Calculate the earned premium by the end of the period.
		The idea is to get the earned premium for every transaction at the end of the period.
		********************************************************************/

		UPDATE AW_EDW.dbo._EarnBase_Current_Dragon_Ceded
		SET CurrentEarnedAcctCededPremUSD=round(ProrateFactor * round(AcctCededPremUSD*.25,2),2) + round(MAProrateFactor * (AcctCededPremUSD-round(AcctCededPremUSD*.25,2)),2),
			CurrentEarnedCededAcquisitionCostUSD=round(ProrateFactor * round(CededAcquisitionCostUSD*.25,2),2) + round(MAProrateFactor * (CededAcquisitionCostUSD-round(CededAcquisitionCostUSD*.25,2)),2),
			CurrentEarnedAcctSubjectPremUSD=round(ProrateFactor * round(AcctSubjectPremUSD*.25,2),2) + round(MAProrateFactor * (AcctSubjectPremUSD-round(AcctSubjectPremUSD*.25,2)),2),
			CurrentEarnedAcctCededPremOrig=round(ProrateFactor * round(AcctCededPremOrig*.25,2),2) + round(MAProrateFactor * (AcctCededPremOrig-round(AcctCededPremOrig*.25,2)),2),
			CurrentEarnedCededAcquisitionCostOrig=round(ProrateFactor * round(CededAcquisitionCostOrig*.25,2),2) + round(MAProrateFactor * (CededAcquisitionCostOrig-round(CededAcquisitionCostOrig*.25,2)),2),
			CurrentEarnedAcctSubjectPremOrig=round(ProrateFactor * round(AcctSubjectPremOrig*.25,2),2) + round(MAProrateFactor * (AcctSubjectPremOrig-round(AcctSubjectPremOrig*.25,2)),2),
			CurrentEarnedAcctCededPremRPTCURR1=round(ProrateFactor * round(AcctCededPremRPTCURR1*.25,2),2) + round(MAProrateFactor * (AcctCededPremRPTCURR1-round(AcctCededPremRPTCURR1*.25,2)),2),
			CurrentEarnedCededAcquisitionCostRPTCURR1=round(ProrateFactor * round(CededAcquisitionCostRPTCURR1*.25,2),2) + round(MAProrateFactor * (CededAcquisitionCostRPTCURR1-round(CededAcquisitionCostRPTCURR1*.25,2)),2),
			CurrentEarnedAcctSubjectPremRPTCURR1=round(ProrateFactor * round(AcctSubjectPremRPTCURR1*.25,2),2) + round(MAProrateFactor * (AcctSubjectPremRPTCURR1-round(AcctSubjectPremRPTCURR1*.25,2)),2),
			CurrentEarnedAcctCededPremRPTCURR2=round(ProrateFactor * round(AcctCededPremRPTCURR2*.25,2),2) + round(MAProrateFactor * (AcctCededPremRPTCURR2-round(AcctCededPremRPTCURR2*.25,2)),2),
			CurrentEarnedCededAcquisitionCostRPTCURR2=round(ProrateFactor * round(CededAcquisitionCostRPTCURR2*.25,2),2) + round(MAProrateFactor * (CededAcquisitionCostRPTCURR2-round(CededAcquisitionCostRPTCURR2*.25,2)),2),
			CurrentEarnedAcctSubjectPremRPTCURR2=round(ProrateFactor * round(AcctSubjectPremRPTCURR2*.25,2),2) + round(MAProrateFactor * (AcctSubjectPremRPTCURR2-round(AcctSubjectPremRPTCURR2*.25,2)),2)
		WHERE TransactionLOBCode in ('C41','C4K') and EXP_DATE_GEN_WARRANTIES is not null

		UPDATE AW_EDW.dbo._EarnBase_Current_Dragon_Ceded
		SET CurrentEarnedAcctCededPremUSD=round(ProrateFactor * round(AcctCededPremUSD*.33,2),2) + round(MAProrateFactor * (AcctCededPremUSD-round(AcctCededPremUSD*.33,2)),2),
			CurrentEarnedCededAcquisitionCostUSD=round(ProrateFactor * round(CededAcquisitionCostUSD*.33,2),2) + round(MAProrateFactor * (CededAcquisitionCostUSD-round(CededAcquisitionCostUSD*.33,2)),2),
			CurrentEarnedAcctSubjectPremUSD=round(ProrateFactor * round(AcctSubjectPremUSD*.33,2),2) + round(MAProrateFactor * (AcctSubjectPremUSD-round(AcctSubjectPremUSD*.33,2)),2),
			CurrentEarnedAcctCededPremOrig=round(ProrateFactor * round(AcctCededPremOrig*.33,2),2) + round(MAProrateFactor * (AcctCededPremOrig-round(AcctCededPremOrig*.33,2)),2),
			CurrentEarnedCededAcquisitionCostOrig=round(ProrateFactor * round(CededAcquisitionCostOrig*.33,2),2) + round(MAProrateFactor * (CededAcquisitionCostOrig-round(CededAcquisitionCostOrig*.33,2)),2),
			CurrentEarnedAcctSubjectPremOrig=round(ProrateFactor * round(AcctSubjectPremOrig*.33,2),2) + round(MAProrateFactor * (AcctSubjectPremOrig-round(AcctSubjectPremOrig*.33,2)),2),
			CurrentEarnedAcctCededPremRPTCURR1=round(ProrateFactor * round(AcctCededPremRPTCURR1*.33,2),2) + round(MAProrateFactor * (AcctCededPremRPTCURR1-round(AcctCededPremRPTCURR1*.33,2)),2),
			CurrentEarnedCededAcquisitionCostRPTCURR1=round(ProrateFactor * round(CededAcquisitionCostRPTCURR1*.33,2),2) + round(MAProrateFactor * (CededAcquisitionCostRPTCURR1-round(CededAcquisitionCostRPTCURR1*.33,2)),2),
			CurrentEarnedAcctSubjectPremRPTCURR1=round(ProrateFactor * round(AcctSubjectPremRPTCURR1*.33,2),2) + round(MAProrateFactor * (AcctSubjectPremRPTCURR1-round(AcctSubjectPremRPTCURR1*.33,2)),2),
			CurrentEarnedAcctCededPremRPTCURR2=round(ProrateFactor * round(AcctCededPremRPTCURR2*.33,2),2) + round(MAProrateFactor * (AcctCededPremRPTCURR2-round(AcctCededPremRPTCURR2*.33,2)),2),
			CurrentEarnedCededAcquisitionCostRPTCURR2=round(ProrateFactor * round(CededAcquisitionCostRPTCURR2*.33,2),2) + round(MAProrateFactor * (CededAcquisitionCostRPTCURR2-round(CededAcquisitionCostRPTCURR2*.33,2)),2),
			CurrentEarnedAcctSubjectPremRPTCURR2=round(ProrateFactor * round(AcctSubjectPremRPTCURR2*.33,2),2) + round(MAProrateFactor * (AcctSubjectPremRPTCURR2-round(AcctSubjectPremRPTCURR2*.33,2)),2)
		WHERE TransactionLOBCode = 'C22LE' and DATEDIFF(dd, DATEADD(yy, 2, EarningsStart), EarningsEnd) > 0

		UPDATE AW_EDW.dbo._EarnBase_Current_Dragon_Ceded
		SET CurrentEarnedAcctCededPremUSD=round(ProrateFactor * AcctCededPremUSD,2),
			CurrentEarnedCededAcquisitionCostUSD=round(ProrateFactor * CededAcquisitionCostUSD,2),
			CurrentEarnedAcctSubjectPremUSD=round(ProrateFactor * AcctSubjectPremUSD,2),
			CurrentEarnedAcctCededPremOrig=round(ProrateFactor * AcctCededPremOrig,2),
			CurrentEarnedCededAcquisitionCostOrig=round(ProrateFactor * CededAcquisitionCostOrig,2),
			CurrentEarnedAcctSubjectPremOrig=round(ProrateFactor * AcctSubjectPremOrig,2),
		    CurrentEarnedAcctCededPremRPTCURR1=round(ProrateFactor * AcctCededPremRPTCURR1,2),
		    CurrentEarnedCededAcquisitionCostRPTCURR1=round(ProrateFactor * CededAcquisitionCostRPTCURR1,2),
			CurrentEarnedAcctSubjectPremRPTCURR1=round(ProrateFactor * AcctSubjectPremRPTCURR1,2),
		    CurrentEarnedAcctCededPremRPTCURR2=round(ProrateFactor * AcctCededPremRPTCURR2,2),
		    CurrentEarnedCededAcquisitionCostRPTCURR2=round(ProrateFactor * CededAcquisitionCostRPTCURR2,2),
			CurrentEarnedAcctSubjectPremRPTCURR2=round(ProrateFactor * AcctSubjectPremRPTCURR2,2)
		WHERE not ((TransactionLOBCode in ('C41','C4K') and EXP_DATE_GEN_WARRANTIES is not null) or
		      (TransactionLOBCode = 'C22LE' and DATEDIFF(dd, DATEADD(yy, 2, EarningsStart), EarningsEnd) > 0))

		UPDATE AW_EDW.dbo._EarnBase_Current_Dragon_Ceded
		SET MonthEarnedAcctCededPremUSD=CurrentEarnedAcctCededPremUSD - PreviousEarnedAcctCededPremUSD,
			MonthEarnedCededAcquisitionCostUSD=CurrentEarnedCededAcquisitionCostUSD - PreviousEarnedCededAcquisitionCostUSD,
			MonthEarnedAcctSubjectPremUSD=CurrentEarnedAcctSubjectPremUSD - PreviousEarnedAcctSubjectPremUSD,
			MonthEarnedAcctCededPremOrig=CurrentEarnedAcctCededPremOrig - PreviousEarnedAcctCededPremOrig,
			MonthEarnedCededAcquisitionCostOrig=CurrentEarnedCededAcquisitionCostOrig - PreviousEarnedCededAcquisitionCostOrig,
			MonthEarnedAcctSubjectPremOrig=CurrentEarnedAcctSubjectPremOrig - PreviousEarnedAcctSubjectPremOrig,
		    MonthEarnedAcctCededPremRPTCURR1=CurrentEarnedAcctCededPremRPTCURR1 - PreviousEarnedAcctCededPremRPTCURR1,
		    MonthEarnedCededAcquisitionCostRPTCURR1=CurrentEarnedCededAcquisitionCostRPTCURR1 - PreviousEarnedCededAcquisitionCostRPTCURR1,
			MonthEarnedAcctSubjectPremRPTCURR1=CurrentEarnedAcctSubjectPremRPTCURR1 - PreviousEarnedAcctSubjectPremRPTCURR1,
		    MonthEarnedAcctCededPremRPTCURR2=CurrentEarnedAcctCededPremRPTCURR2 - PreviousEarnedAcctCededPremRPTCURR2,
		    MonthEarnedCededAcquisitionCostRPTCURR2=CurrentEarnedCededAcquisitionCostRPTCURR2 - PreviousEarnedCededAcquisitionCostRPTCURR2,
			MonthEarnedAcctSubjectPremRPTCURR2=CurrentEarnedAcctSubjectPremRPTCURR2 - PreviousEarnedAcctSubjectPremRPTCURR2

		/************************************************************************************
		Add the calculated monthly ceded earned premium to the darwin_earned_premiums table
		*************************************************************************************/

		INSERT INTO AW_EDW.legacy.darwin_earned_premiums

				   (policy_section_detail_code
				   ,ri_policy_section_detail_code
				   ,original_currency_code
				   ,transaction_aslob
				   ,transaction_insurer_code
				   ,transaction_insurer_name
				   ,transaction_branch_code
				   ,transaction_branch_name
				   ,transaction_assured_code
				   ,transaction_assured_name 
				   ,participant_code
				   ,participant_name
				   ,accounting_period
				   ,accounting_date
				   ,accounting_date_string
				   ,earned_prem_usd
				   ,earned_prem_orig
				   ,earned_acquisition_cost_usd
				   ,earned_acquisition_cost_orig
				   ,earned_misc_fee_usd
				   ,earned_misc_fee_orig
				   ,earned_ceded_prem_usd
				   ,earned_ceded_prem_orig
				   ,earned_ceded_acquisition_cost_usd
				   ,earned_ceded_acquisition_cost_orig
				   ,subject_premium_earned_usd
				   ,subject_premium_earned_orig
				   ,adj_account_period 
				   ,icp
				   ,icp_flag
				   ,policy_number
				   ,ceded_policy_number
				   ,assumed_direct_flag
				   ,risk_location_state
				   ,risk_location_state_full
				   ,risk_location_country
				   ,ri_policy_section_name
				   ,transaction_icp
				   ,transaction_icp_flag
				   ,fin_prod_group
				   ,reserve_group
				   ,us_business_type
				   ,drg_reserve_mapping_key
				   ,drg_policy_product
				   ,drg_goal_product_grp
				   ,drg_plan_group
				   ,drg_line_of_business
				   ,drg_assumed_business
				   ,drg_type_of_org_id
				   ,drg_policy_inception_date
				   ,drg_policy_expiry_date
				   ,drg_txn_prod_dept_code
				   ,drg_coverage
				   ,transaction_lob_code
				   ,transaction_lob_name
				   ,drg_txn_prod_dept_name
				   ,transaction_branch_group
				   ,solvency_II_regulatory_key
				   ,MBU
				   ,L01
				   ,L02
				   ,L03
				   ,L04
				   ,L05
				   ,L06
				   ,L07
				   ,L08
				   ,L09
				   ,L10
				   ,GD1
				   ,GD8
				   ,RPTCURR1_CD
				   ,EarnedPremRPTCURR1
				   ,EarnedAcquisitionCostRPTCURR1
				   ,EarnedCededPremRPTCURR1
				   ,EarnedCededAcquisitionCostRPTCURR1
				   ,EarnedSubjectPremRPTCURR1
				   ,RPTCURR2_CD
				   ,EarnedPremRPTCURR2
				   ,EarnedAcquisitionCostRPTCURR2
				   ,EarnedCededPremRPTCURR2
				   ,EarnedCededAcquisitionCostRPTCURR2
				   ,EarnedSubjectPremRPTCURR2
				   ,REINSDESIGNATIONCODE1 
				   ,REINSDESIGNATIONCODE2 
				   ,ORIGN_BRKR_CD	   
				   ,TransactionREVCD	   
				   )

		select EPMON.PolicySectionDetailCode
			  ,EPMON.RIPolicySectionDetailCode
			  ,EPMON.OriginalCurrencyCode
			  ,EPMON.TransactionASLOB
			  ,EPMON.TransactionInsurerCode
			  ,EPMON.TransactionInsurerName
			  ,EPMON.TransactionBranchCode
			  ,EPMON.TransactionBranchName
			  ,EPMON.TransactionAssuredCode
			  ,EPMON.TransactionAssuredName
			  ,EPMON.ParticipantCode
			  ,EPMON.ParticipantName
			  ,EPMON.AcctPeriodForEarning
			  ,EPMON.AcctDateForEarning
			  ,EPMON.AccountingDate_String
			  ,0,0,0,0,0,0
			  ,EPMON.EarnedCededPremUSD
			  ,EPMON.EarnedCededPremOrig
			  ,EPMON.EarnedCededAcquisitionCostUSD
			  ,EPMON.EarnedCededAcquisitionCostOrig
			  ,EPMON.SubjectPremiumEarnedUSD
			  ,EPMON.SubjectPremiumEarnedOrig
			  ,EPMON.AcctPeriodForEarning
			  ,EPMON.ICP
			  ,EPMON.ICP_FLAG
			  ,EPMON.PolicyNumber
			  ,EPMON.CededPolicyNumber
			  ,EPMON.AssumedDirectFlag
			  ,EPMON.RiskLocationState
			  ,EPMON.RiskLocationStateFull
			  ,EPMON.risk_location_country
			  ,EPMON.RIPolicySectionName
			  ,EPMON.TransactionICP
			  ,EPMON.TransactionICPFlag
			  ,EPMON.FinProdGroup
			  ,EPMON.ReserveGroup
			  ,EPMON.US_BUSINESS_TYPE
			  ,EPMON.DRG_RESERVEMAPPINGKEY
			  ,EPMON.DRG_POLICY_PRODUCT
			  ,EPMON.DRG_GOAL_PRODUCT_GRP
			  ,EPMON.DRG_PLAN_GROUP
			  ,EPMON.DRG_LINE_OF_BUSINESS
			  ,EPMON.DRG_ASSUMEDBUSINESS
			  ,EPMON.DRG_v_type_of_org_id
			  ,EPMON.DRG_PolicyInceptionDate
			  ,EPMON.DRG_PolicyExpiryDate
			  ,EPMON.TXN_PROD_DEPT_CD
			  ,EPMON.DRG_COVERAGE
			  ,EPMON.TransactionLOBCode
			  ,EPMON.TransactionLOBName
			  ,EPMON.TXN_PROD_DEPT_NM
			  ,EPMON.TransactionBranchGroup
			  ,EPMON.solvency_II_regulatory_key
			  ,EPMON.MBU
			  ,EPMON.L01
			  ,EPMON.L02
			  ,EPMON.L03
			  ,EPMON.L04
			  ,EPMON.L05
			  ,EPMON.L06
			  ,EPMON.L07
			  ,EPMON.L08
			  ,EPMON.L09
			  ,EPMON.L10
			  ,EPMON.GD1
			  ,EPMON.GD8
			  ,EPMON.RPTCURR1_CD
			  ,0,0
			  ,EPMON.EarnedCededPremRPTCURR1
			  ,EPMON.EarnedCededAcquisitionCostRPTCURR1
			  ,EPMON.EarnedSubjectPremRPTCURR1
			  ,EPMON.RPTCURR2_CD
			  ,0,0
			  ,EPMON.EarnedCededPremRPTCURR2
			  ,EPMON.EarnedCededAcquisitionCostRPTCURR2
			  ,EPMON.EarnedSubjectPremRPTCURR2 
			  ,EPMON.REINSDESIGNATIONCODE1 
			  ,EPMON.REINSDESIGNATIONCODE2
			  ,EPMON.ORIGN_BRKR_CD
			  ,EPMON.TransactionREVCD
			  
		FROM (		      
		SELECT 
			EP.PolicySectionDetailCode,
			EP.RIPolicySectionDetailCode,
			EP.OriginalCurrencyCode,
			EP.TransactionASLOB, 
			EP.TransactionInsurerCode,
			EP.TransactionInsurerName,
			EP.TransactionBranchCode,
			EP.TransactionBranchName,
			EP.TransactionBranchGroup,
			EP.TransactionAssuredCode,
			EP.TransactionAssuredName,
			EP.ParticipantCode, 
			EP.ParticipantName,
			EP.AcctPeriodForEarning,
			EP.AcctDateForEarning,
			EP.AccountingDate_String,
			CAST(case when EP.TransactionICP = '0.00' then '0' else EP.TransactionICP end as VARCHAR(10)) as ICP,
			EP.TransactionICPFlag as ICP_FLAG,
			EP.PolicyNumber,
			EP.CededPolicyNumber,
			EP.AssumedDirectFlag,
			MP.RISK_LOC_ST_CD AS RiskLocationState,
			MP.RISK_LOC_ST_NAME AS RiskLocationStateFull,
			MP.RISK_LOC_CTRY_NAME as risk_location_country,
			EP.RIPolicySectionName,
			CONVERT(DECIMAL(7,5),EP.TransactionICP) as TransactionICP,
			EP.TransactionICPFlag,
			EP.FinProdGroup,
			EP.ReserveGroup,
			EP.TXN_PROD_DEPT_CD,
			EP.TXN_PROD_DEPT_NM,
			case when V_DARWIN_TRX.BUSINESSTYPECODE = 'B' then 'Brokerage'
			     when V_DARWIN_TRX.BUSINESSTYPECODE = 'S' then 'Specialty'
			     when V_DARWIN_TRX.BUSINESSTYPECODE = 'I' then 'International'
			     else null end AS US_BUSINESS_TYPE,
			V_DARWIN_TRX.RESERVEMAPPINGKEY as DRG_RESERVEMAPPINGKEY,
			V_DARWIN_TRX.POLICY_PRODUCT as DRG_POLICY_PRODUCT,
			V_DARWIN_TRX.GOAL_PRODUCT_GRP as DRG_GOAL_PRODUCT_GRP, 
			V_DARWIN_TRX.PLAN_GROUP as DRG_PLAN_GROUP,
			V_DARWIN_TRX.LINE_OF_BUSINESS as DRG_LINE_OF_BUSINESS,
			V_DARWIN_TRX.ASSUMEDBUSINESS as DRG_ASSUMEDBUSINESS ,
			V_DARWIN_TRX.v_type_of_org_id as DRG_v_type_of_org_id,
			V_DARWIN_TRX.POLICY_EFF_DATE as DRG_PolicyInceptionDate,
			V_DARWIN_TRX.POLICY_EXP_DATE as DRG_PolicyExpiryDate,
			EP.COVERAGE as DRG_COVERAGE,
			EP.TransactionLOBCode,
			EP.TransactionLOBName,
			EP.solvency_II_regulatory_key,
			EP.MBU,
			EP.L01,
			EP.L02,
			EP.L03,
			EP.L04,
			EP.L05,
			EP.L06,
			EP.L07,
			EP.L08,
			EP.L09,
			EP.L10,
			EP.GD1,
			EP.GD8,
			EP.RPTCURR1_CD,
			EP.RPTCURR2_CD,
			SUM(EP.MonthEarnedAcctCededPremUSD) AS EarnedCededPremUSD,
			SUM(EP.MonthEarnedAcctCededPremOrig) as EarnedCededPremOrig,
			SUM(EP.MonthEarnedAcctCededPremRPTCURR1) as EarnedCededPremRPTCURR1,
			SUM(EP.MonthEarnedAcctCededPremRPTCURR2) as EarnedCededPremRPTCURR2,
			SUM(EP.MonthEarnedCededAcquisitionCostUSD) as EarnedCededAcquisitionCostUSD,
			SUM(EP.MonthEarnedCededAcquisitionCostOrig) as EarnedCededAcquisitionCostOrig,
			SUM(EP.MonthEarnedCededAcquisitionCostRPTCURR1) as EarnedCededAcquisitionCostRPTCURR1,
			SUM(EP.MonthEarnedCededAcquisitionCostRPTCURR2) as EarnedCededAcquisitionCostRPTCURR2,
			SUM(EP.MonthEarnedAcctSubjectPremUSD) as SubjectPremiumEarnedUSD,
			SUM(EP.MonthEarnedAcctSubjectPremOrig) as SubjectPremiumEarnedOrig,
			SUM(EP.MonthEarnedAcctSubjectPremRPTCURR1) as EarnedSubjectPremRPTCURR1,
			SUM(EP.MonthEarnedAcctSubjectPremRPTCURR2) as EarnedSubjectPremRPTCURR2,
			EP.REINSDESIGNATIONCODE1,
			EP.REINSDESIGNATIONCODE2,
			EP.ORIGN_BRKR_CD,
			EP.TransactionREVCD

		FROM
			AW_EDW.dbo._EarnBase_Current_Dragon_Ceded EP INNER JOIN
			EDW_PREPROD.dbo.MAP_POLICY_DIRECT MP on EP.PolicySectionDetailCode = MP.BE_ID INNER JOIN
			src_drw_db.dbo.V_EDW_TRANSACTIONS_FULL_WITH_CDC V_DARWIN_TRX ON
				EP.DARWIN_TRX_ID=V_DARWIN_TRX.DARWIN_TRX_ID AND EP.COVERAGE=V_DARWIN_TRX.COVERAGE collate database_default
			LEFT JOIN AW_EDW.dbo.forcebatch AS fb ON 1 = 0

		GROUP BY 
			EP.PolicySectionDetailCode,
			EP.RIPolicySectionDetailCode,
			EP.OriginalCurrencyCode,
			EP.TransactionASLOB, 
			EP.TransactionInsurerCode,
			EP.TransactionInsurerName,
			EP.TransactionBranchCode,
			EP.TransactionBranchName,
			EP.TransactionBranchGroup,
			EP.TransactionAssuredCode,
			EP.TransactionAssuredName,
			EP.ParticipantCode, 
			EP.ParticipantName,
			EP.AcctPeriodForEarning,
			EP.AcctDateForEarning,
			EP.AccountingDate_String,
			CAST(case when EP.TransactionICP = '0.00' then '0' else EP.TransactionICP end as VARCHAR(10)),
			EP.TransactionICPFlag,
			EP.PolicyNumber,
			EP.CededPolicyNumber,
			EP.AssumedDirectFlag,
			MP.RISK_LOC_ST_CD,
			MP.RISK_LOC_ST_NAME,
			MP.RISK_LOC_CTRY_NAME,
			EP.RIPolicySectionName,
			CONVERT(DECIMAL(7,5),EP.TransactionICP),
			EP.FinProdGroup,
			EP.ReserveGroup,
			EP.TXN_PROD_DEPT_CD,
			EP.TXN_PROD_DEPT_NM,
			case when V_DARWIN_TRX.BUSINESSTYPECODE = 'B' then 'Brokerage'
			     when V_DARWIN_TRX.BUSINESSTYPECODE = 'S' then 'Specialty'
			     when V_DARWIN_TRX.BUSINESSTYPECODE = 'I' then 'International' else null end,
			V_DARWIN_TRX.RESERVEMAPPINGKEY,
			V_DARWIN_TRX.POLICY_PRODUCT,
			V_DARWIN_TRX.GOAL_PRODUCT_GRP, 
			V_DARWIN_TRX.PLAN_GROUP,
			V_DARWIN_TRX.LINE_OF_BUSINESS,
			V_DARWIN_TRX.ASSUMEDBUSINESS,
			V_DARWIN_TRX.v_type_of_org_id,
			V_DARWIN_TRX.POLICY_EFF_DATE,
			V_DARWIN_TRX.POLICY_EXP_DATE,
			EP.COVERAGE,
			EP.TransactionLOBCode,
			EP.TransactionLOBName,
			EP.solvency_II_regulatory_key,
			EP.MBU,
			EP.L01,
			EP.L02,
			EP.L03,
			EP.L04,
			EP.L05,
			EP.L06,
			EP.L07,
			EP.L08,
			EP.L09,
			EP.L10,
			EP.GD1,
			EP.GD8,
			EP.RPTCURR1_CD,
			EP.RPTCURR2_CD,
			EP.REINSDESIGNATIONCODE1,
			EP.REINSDESIGNATIONCODE2,
			EP.ORIGN_BRKR_CD,
			EP.TransactionREVCD
			
			) EPMON

		WHERE not (EPMON.EarnedCededPremUSD = 0 and 
				   EPMON.EarnedCededPremOrig = 0 and 
				   EPMON.EarnedCededPremRPTCURR1 = 0 and 
				   EPMON.EarnedCededPremRPTCURR2 = 0 and 
				   EPMON.EarnedCededAcquisitionCostUSD = 0 and 
				   EPMON.EarnedCededAcquisitionCostOrig = 0 and 
				   EPMON.EarnedCededAcquisitionCostRPTCURR1 = 0 and 
				   EPMON.EarnedCededAcquisitionCostRPTCURR2 = 0 and 
				   EPMON.SubjectPremiumEarnedUSD = 0 and 
				   EPMON.SubjectPremiumEarnedOrig = 0 and 
				   EPMON.EarnedSubjectPremRPTCURR1 = 0 and 
				   EPMON.EarnedSubjectPremRPTCURR2 = 0)

		SET @vn_rows_processed = ROWCOUNT_BIG()
						
		/****************************************************************************************
		Add the calculated monthly ceded earned premium to the dragon_ceded_earnings_detail table
		*****************************************************************************************/

		INSERT INTO AW_EDW.dbo.dragon_ceded_earnings_detail

		       (
				audit_number
				,accounting_period
				,accounting_period_date
				,earned_ceded_prem_usd
				,earned_ceded_prem_orig
				,earned_ceded_acquisition_cost_usd
				,earned_ceded_acquisition_cost_orig
				,earned_subject_premium_usd
				,earned_subject_premium_orig
				,earned_CededPrem_RPTCURR1
				,earned_CededAcquisitionCost_RPTCURR1
				,earned_SubjectPrem_RPTCURR1
				,earned_CededPrem_RPTCURR2
				,earned_CededAcquisitionCost_RPTCURR2
				,earned_SubjectPrem_RPTCURR2
				)
       
		SELECT AUDIT_NBR
				,AcctPeriodForEarning as accounting_period
				,AcctDateForEarning as accounting_period_date
				,MonthEarnedAcctCededPremUSD as earned_ceded_prem_usd
				,MonthEarnedAcctCededPremOrig as earned_ceded_prem_orig
				,MonthEarnedCededAcquisitionCostUSD as earned_ceded_acquisition_cost_usd
				,MonthEarnedCededAcquisitionCostOrig as earned_ceded_acquisition_cost_orig
				,MonthEarnedAcctSubjectPremUSD as earned_subject_premium_usd
				,MonthEarnedAcctSubjectPremOrig as earned_subject_premium_orig
				,MonthEarnedAcctCededPremRPTCURR1 as earned_CededPrem_RPTCURR1
				,MonthEarnedCededAcquisitionCostRPTCURR1 as earned_CededAcquisitionCost_RPTCURR1
				,MonthEarnedAcctSubjectPremRPTCURR1 as earned_SubjectPrem_RPTCURR1
				,MonthEarnedAcctCededPremRPTCURR2 as earned_CededPrem_RPTCURR2
				,MonthEarnedCededAcquisitionCostRPTCURR2 as earned_CededAcquisitionCost_RPTCURR2
				,MonthEarnedAcctSubjectPremRPTCURR2 as earned_SubjectPrem_RPTCURR2
			  
		FROM AW_EDW.dbo._EarnBase_Current_Dragon_Ceded
		
		where not (MonthEarnedAcctCededPremUSD = 0 and MonthEarnedCededAcquisitionCostUSD = 0 and MonthEarnedAcctSubjectPremUSD = 0 and
		           MonthEarnedAcctCededPremOrig = 0 and MonthEarnedCededAcquisitionCostOrig = 0 and MonthEarnedAcctSubjectPremOrig = 0 and
		           MonthEarnedAcctCededPremRPTCURR1 = 0 and MonthEarnedCededAcquisitionCostRPTCURR1 = 0 and MonthEarnedAcctSubjectPremRPTCURR1 = 0 and
		           MonthEarnedAcctCededPremRPTCURR2 = 0 and MonthEarnedCededAcquisitionCostRPTCURR2 = 0 and MonthEarnedAcctSubjectPremRPTCURR2 = 0)
		
		/*Gather info for etl_controller*/
			
		SET @vn_last_processed_event_id = SCOPE_IDENTITY()
		SELECT  @vn_max_event_id = ISNULL(@vn_last_processed_event_id,
		                                 @vn_max_event_id)
                                         
		SET @vs_user_message = 'Dragon ceded earnings for ' + @vsAccountingPeriod + ' has been loaded into darwin_earned_premiums table'

	ENDPROC:

		SET @vdt_process_end_datetime = CURRENT_TIMESTAMP
                       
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

