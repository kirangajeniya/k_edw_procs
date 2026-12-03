-- Database: AW_EDW
-- Schema: legacy
-- Procedure: usp_STG_EarnedPremium_Dragon_Gross


CREATE PROCEDURE legacy.usp_STG_EarnedPremium_Dragon_Gross
AS 

	/*****************************************************************************
	**		Name:	SP.  AW_EDW.legacy.usp_STG_EarnedPremium_Dragon_Gross
	**		Desc:	Create Monthly Darwin Gross Earned Premium
	**		Tables:  
	**			AW_EDW.legacy.darwin_earned_premiums
	**	 		
	**
	**		Date:		Author:			Description:
	**		----------	------------	---------------------------------------
	**		03/07/2012	Tom Pickrell		initial version
	**		05/17/2012	Tom Pickrell		Add country and us business type to gross earnings table
	**		08/29/2012	Tom Pickrell		Update to load AW_EDW.legacy.darwin_earned_premiums table
	**		11/01/2012	Tom Pickrell		Add transaction_lob_code to AW_EDW.legacy.darwin_earned_premiums table
	**		11/14/2012	Tom Pickrell		increase STATSHEADERSEQ, and the three other stat columns to varchar(30)
	**		12/13/2012	Tom Pickrell		Add TransactionBranchGroup, TransactionLOBName and TransactionProdDeptName
	**		01/31/2013	Tom Pickrell		performance tune
	**		02/25/2013	Tom Pickrell		Add solvency_II_regulatory_key
	**		04/18/2013	Tom Pickrell		Update earning pattern for M&A products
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
	**		07/30/2022	Brent Dej		Handle divide by zero errors
	**		08/01/2022	Tom Pickrell		Update Legal Expense earnings pattern to handle leap year and not divide by 0
	**		09/30/2024	Tom Pickrell		Update to use MAP_TRANSACTION_ASLOB_EDW table
	********************************************************************************************************************************/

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
        @vn_gross_earnings_max_period  VARCHAR(10) ,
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
		Determine if gross earnings have already been processed for the retrieved accounting period, if so do not run
		*******************************************************************************************************************/

		SELECT @vn_gross_earnings_max_period=MAX(accounting_period)
		FROM AW_EDW.legacy.darwin_earned_premiums
		where ri_policy_section_detail_code = 'Not classified at this level'

		IF @vn_gross_earnings_max_period>=@vsAccountingPeriod
		BEGIN
			SET @vs_user_message = 'Dragon gross earnings for ' + @vsAccountingPeriod + ' has already been loaded into darwin_earned_premiums table'
			GOTO ENDPROC----do not run the proc
		END

		/******************************************************************************************************************
		We have determined that dragon gross earnings have not been processed yet for last month, so run the proc
		Get @vdtProcessFromDate,@vdtProcessToDate
		*************************************/

		SELECT @vdtProcessFromDate=MIN(Date_time), @vdtProcessToDate=MAX(Date_time) FROM EARNINGS.dbo.STG_TDS_EP_TIME WHERE DT_ACCTPERIOD= @vsAccountingPeriod

		/********************************************
		Rename Tables
		********************************************/

		IF EXISTS (SELECT * FROM AW_EDW.dbo.sysobjects where name = '_EarnBase_Previous_Dragon_Gross')
		BEGIN
			DROP TABLE AW_EDW.dbo._EarnBase_Previous_Dragon_Gross
		END

		IF EXISTS (SELECT * FROM AW_EDW.dbo.sysobjects where name = '_EarnBase_Current_Dragon_Gross')
		BEGIN
			EXEC AW_EDW.dbo.sp_rename '_EarnBase_Current_Dragon_Gross',  '_EarnBase_Previous_Dragon_Gross'
		END

		/*******************************************************************************************
		Create _EarnBase_Current_Dragon_Gross. 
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
			CONVERT(VARCHAR(50),MAP_POLICY.MSTR_PLCY_CD_2) AS PolicySectionDetailCode,
			CONVERT(VARCHAR(20),TIME_ACCOUNT_PERIOD.MONTH_CODE) AS AcctPeriod,
			CONVERT(VARCHAR(25),ORIG_CURR_CD) as OriginalCurrencyCode,
			CONVERT(VARCHAR(30),MAP_POLICY.PLCY_NBR) as PolicyNumber,	
			AUDIT_NBR,
			CONVERT(INT,0) AS MonthNoOfDays,---Days to earn for transaction this period
			CONVERT(INT,0) AS TotalEarningDays,---Total Days to earn transaction itd
			CONVERT(decimal(20,19),0) AS ProrateFactor,---Total earnings proration pct

			CONVERT(MONEY,0) AS PreviousEarnedAcctPremUSD,---Earned premium at the beginning of the month
			CONVERT(MONEY,0) AS CurrentEarnedAcctPremUSD,---Earned premium at the end of the month
			CONVERT(MONEY,0) AS MonthEarnedAcctPremUSD,	---Total premium earned for the month
			CAST(PREMIUMUSD AS MONEY) AS AcctPremUSD,
			
			CONVERT(MONEY,0) AS PreviousEarnedAcquisitionCostUSD,---Earned premium at the beginning of the month
			CONVERT(MONEY,0) AS CurrentEarnedAcquisitionCostUSD,---Earned premium at the end of the month
			CONVERT(MONEY,0) AS MonthEarnedAcquisitionCostUSD,	---Total premium earned for the month
			CAST(ACQUISITION_COST_USD AS MONEY) AS AcquisitionCostUSD,
			
			CONVERT(MONEY,0) AS PreviousEarnedAcctPremOrig,---Earned premium at the beginning of the month
			CONVERT(MONEY,0) AS CurrentEarnedAcctPremOrig,---Earned premium at the end of the month
			CONVERT(MONEY,0) AS MonthEarnedAcctPremOrig,	---Total premium earned for the month
			CAST(PREMIUM AS MONEY) AS AcctPremOrig,
			
			CONVERT(MONEY,0) AS PreviousEarnedAcquisitionCostOrig,---Earned premium at the beginning of the month
			CONVERT(MONEY,0) AS CurrentEarnedAcquisitionCostOrig,---Earned premium at the end of the month
			CONVERT(MONEY,0) AS MonthEarnedAcquisitionCostOrig,	---Total premium earned for the month
			CAST(ACQUISITIONCOST AS MONEY) AS AcquisitionCostOrig,
			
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
			TDS.RPTCURR1,
			CONVERT(MONEY,0) AS PreviousEarnedAcctPremRPTCURR1,
			CONVERT(MONEY,0) AS CurrentEarnedAcctPremRPTCURR1,
			CONVERT(MONEY,0) AS MonthEarnedAcctPremRPTCURR1,
			CAST(ROUND(ISNULL(PREMIUM,0)*ISNULL(RPTCURR1,0),2) AS MONEY) AS AcctPremRPTCURR1,
			CONVERT(MONEY,0) AS PreviousEarnedAcquisitionCostRPTCURR1,
			CONVERT(MONEY,0) AS CurrentEarnedAcquisitionCostRPTCURR1,
			CONVERT(MONEY,0) AS MonthEarnedAcquisitionCostRPTCURR1,
			CAST(ROUND(ISNULL(ACQUISITIONCOST,0)*ISNULL(RPTCURR1,0),2) AS MONEY) AS AcquisitionCostRPTCURR1,
			TDS.RPTCURR2_CD,
			TDS.RPTCURR2,
			CONVERT(MONEY,0) AS PreviousEarnedAcctPremRPTCURR2,
			CONVERT(MONEY,0) AS CurrentEarnedAcctPremRPTCURR2,
			CONVERT(MONEY,0) AS MonthEarnedAcctPremRPTCURR2,
			CAST(ROUND(ISNULL(PREMIUM,0)*ISNULL(RPTCURR2,0),2) AS MONEY) AS AcctPremRPTCURR2,
			CONVERT(MONEY,0) AS PreviousEarnedAcquisitionCostRPTCURR2,
			CONVERT(MONEY,0) AS CurrentEarnedAcquisitionCostRPTCURR2,
			CONVERT(MONEY,0) AS MonthEarnedAcquisitionCostRPTCURR2,
			CAST(ROUND(ISNULL(ACQUISITIONCOST,0)*ISNULL(RPTCURR2,0),2) AS MONEY) AS AcquisitionCostRPTCURR2,
			TDS.REINSDESIGNATIONCODE1,
			TDS.REINSDESIGNATIONCODE2,
			CAST(ISNULL(OBRK.ORIGN_BRKR_CD,'-9999') as VARCHAR(10)) as ORIGN_BRKR_CD,
			CONVERT(VARCHAR(10), case when REV.REV_CD_CD in ('FSL','TRR') then REV.REV_CD_CD else 'PRM' end) as TransactionREVCD
			 
		INTO AW_EDW.dbo._EarnBase_Current_Dragon_Gross

		FROM    
			EDW_PREPROD.dbo.MAP_POLICY_DIRECT MAP_POLICY INNER JOIN
			EDW_PREPROD.dbo.ATT_PLCY_EDW ATT_PLCY ON MAP_POLICY.MSTR_PLCY_CD = ATT_PLCY.MSTR_PLCY_CD AND ATT_PLCY.END_DATE = '12/31/9999' INNER JOIN
			EDW_PREPROD.WHSUSR.RS_Direct_Underwriting TDS on MAP_POLICY.BE_ID = TDS.DIRECT_MSTR_PLCY_OID INNER JOIN
			EDW_PREPROD.dbo.MAP_TIME TIME_ACCOUNTED_DATE ON TDS.ACCOUNTING_DAY__OID = TIME_ACCOUNTED_DATE.BE_ID AND TIME_ACCOUNTED_DATE.END_DATE ='12/31/9999' INNER JOIN
			EDW_PREPROD.dbo.MAP_TIME TIME_ACCOUNTED_FROM_DATE ON TDS.ACCOUNTED_FROM_DAY__OID = TIME_ACCOUNTED_FROM_DATE.BE_ID AND TIME_ACCOUNTED_FROM_DATE.END_DATE ='12/31/9999' INNER JOIN
			EDW_PREPROD.dbo.MAP_TIME TIME_ACCOUNTED_TO_DATE ON TDS.ACCOUNTED_TO_DAY__OID = TIME_ACCOUNTED_TO_DATE.BE_ID AND TIME_ACCOUNTED_TO_DATE.END_DATE ='12/31/9999' INNER JOIN
			EDW_PREPROD.dbo.MAP_TRANSACTION_ASLOB_EDW MAP_TRANSACTION_ASLOB ON TDS.TRANSACTION_ASLOB_OID = MAP_TRANSACTION_ASLOB.BE_ID AND MAP_TRANSACTION_ASLOB.END_DATE ='12/31/9999' INNER JOIN
			EDW_PREPROD.dbo.MAP_TRX_BRCH MAP_TRX_BRCH ON TDS.TXN_BRCH_OID = MAP_TRX_BRCH.BE_ID AND MAP_TRX_BRCH.END_DATE ='12/31/9999' INNER JOIN
			EDW_PREPROD.dbo.MAP_TIME  TIME_ACCOUNT_PERIOD ON TDS.ACCOUNTING_PERIOD_MONTH__ = TIME_ACCOUNT_PERIOD.BE_ID AND TIME_ACCOUNT_PERIOD.END_DATE ='12/31/9999' INNER JOIN
			EDW_PREPROD.dbo.MAP_ORIGINAL_CURRENCY MAP_ORIG_CURRENCY ON TDS.ORIG_ORIG_CURR_OID=MAP_ORIG_CURRENCY.BE_ID AND MAP_ORIG_CURRENCY.END_DATE ='12/31/9999' INNER JOIN
			EDW_PREPROD.dbo.MAP_TRANSACTION_INSURER_EDW TRX_INSURER ON TDS.TRANSACTION_INSURER_OID=TRX_INSURER.BE_ID AND TRX_INSURER.END_DATE ='12/31/9999' INNER JOIN
			EDW_PREPROD.cognos.att_rev_cd REV ON TDS.REV_CD_OID = REV.old_be_id AND REV.END_DATE = '12/31/9999' INNER JOIN
			EDW_PREPROD.dbo.MAP_TRANSACTION_ASSURED_EDW ASSRD ON MAP_POLICY.ASSRD_CD=ASSRD.TRANSACTION_ASSURED_CODE collate database_default AND ASSRD.END_DATE='12/31/9999' LEFT OUTER JOIN
			EDW_PREPROD.dbo.MAP_ORIG_BRKR OBRK ON TDS.ORIGN_BRKR_OID = OBRK.BE_ID AND OBRK.END_DATE ='12/31/9999' INNER JOIN
			EDW_PREPROD.dbo.MAP_TRANSACTION_LOB_EDW MAP_TRANS_LOB ON TDS.TRANSACTION_LOB_OID=MAP_TRANS_LOB.BE_ID AND MAP_TRANS_LOB.END_DATE ='12/31/9999' INNER JOIN
			EDW_PREPROD.dbo.MAP_TIME ENTRY_DATE_DAY ON TDS.ENTRY_DATE_DAY__OID = ENTRY_DATE_DAY.BE_ID AND ENTRY_DATE_DAY.END_DATE ='12/31/9999' LEFT OUTER JOIN
			EDW_STAGING.dbo.tmp_Branches BrchGrp ON MAP_TRX_BRCH.TXN_BRCH_CD COLLATE DATABASE_DEFAULT = BrchGrp.SUNBranch
			LEFT JOIN AW_EDW.dbo.forcebatch AS fb ON 1 = 0

		/*********************************************************************************************************
		Get all gross transactions where accounting period is <= accounting period being processed and either
		the accounting period is the accouting period being processed or the earnings end date of the transaction
		is prior to the processed to date (this will only bring back the transactions that are not fully eanrned)
		**********************************************************************************************************/

		WHERE TDS.source_key = 3
		and TDS.accounting_period_date <= @vdtProcessToDate
		and (TIME_ACCOUNT_PERIOD.MONTH_CODE = replace(@vsAccountingPeriod,'/','M') or 
		     DATEADD(d,-1,DATEADD(mm, DATEDIFF(m,0,EARNINGS_END_DATE)+1,0)) >= @vdtProcessToDate or
		     DATEADD(d,-1,DATEADD(mm, DATEDIFF(m,0,ATT_PLCY.EXP_DATE_GEN_WARRANTIES)+1,0)) >= @vdtProcessToDate)
		and (PREMIUMUSD <> 0 or ACQUISITION_COST_USD <> 0 or PREMIUM <> 0 or ACQUISITIONCOST <> 0)
		option (recompile)
		
		CREATE UNIQUE CLUSTERED INDEX UCL__EarnBase_Current_Dragon_Gross_TransactionID ON AW_EDW.dbo._EarnBase_Current_Dragon_Gross(STATSHEADERSEQ,StatsSecSeq,StatsAmtSeq,StatsPostingSeq)

		/**************************************
		Get the Earned Premium at the start of the period.
		Update the _EarnBase_Current_Dragon_Gross from _EarnBase_Previous_Dragon_Gross
		***************************************/

		UPDATE _EarnBase_Current 
		SET PreviousEarnedAcctPremUSD=ISNULL(_EarnBase.CurrentEarnedAcctPremUSD,0),
		    PreviousEarnedAcquisitionCostUSD=ISNULL(_EarnBase.CurrentEarnedAcquisitionCostUSD,0),
		    PreviousEarnedAcctPremOrig=ISNULL(_EarnBase.CurrentEarnedAcctPremOrig,0),
		    PreviousEarnedAcquisitionCostOrig=ISNULL(_EarnBase.CurrentEarnedAcquisitionCostOrig,0),
		    PreviousEarnedAcctPremRPTCURR1=ISNULL(_EarnBase.CurrentEarnedAcctPremRPTCURR1,0),
		    PreviousEarnedAcquisitionCostRPTCURR1=ISNULL(_EarnBase.CurrentEarnedAcquisitionCostRPTCURR1,0),
		    PreviousEarnedAcctPremRPTCURR2=ISNULL(_EarnBase.CurrentEarnedAcctPremRPTCURR2,0),
		    PreviousEarnedAcquisitionCostRPTCURR2=ISNULL(_EarnBase.CurrentEarnedAcquisitionCostRPTCURR2,0),
			NewTransactionFlag = CASE WHEN _EarnBase.STATSHEADERSEQ IS NULL THEN 1 ELSE 0 END----The transaction did not exist in the previous table

		FROM AW_EDW.dbo._EarnBase_Current_Dragon_Gross _EarnBase_Current
		LEFT JOIN AW_EDW.dbo._EarnBase_Previous_Dragon_Gross _EarnBase
		ON _EarnBase_Current.STATSHEADERSEQ =_EarnBase.STATSHEADERSEQ collate database_default
		AND _EarnBase_Current.StatsSecSeq =_EarnBase.StatsSecSeq collate database_default
		AND _EarnBase_Current.StatsAmtSeq =_EarnBase.StatsAmtSeq collate database_default
		AND _EarnBase_Current.StatsPostingSeq =_EarnBase.StatsPostingSeq collate database_default

		/*************************
		Update accounting dates current accounting period
		*************************/

		UPDATE
			AW_EDW.dbo._EarnBase_Current_Dragon_Gross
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

		UPDATE AW_EDW.dbo._EarnBase_Current_Dragon_Gross
		SET EarningsEnd=EarningsStart
		WHERE EarningsEnd < EarningsStart

		UPDATE AW_EDW.dbo._EarnBase_Current_Dragon_Gross
		SET EXP_DATE_GEN_WARRANTIES=EarningsStart
		WHERE EXP_DATE_GEN_WARRANTIES is not null and
		      EXP_DATE_GEN_WARRANTIES < EarningsStart

		/******************************************
		Compute the total earning days
		Total Earning days should never be 0
		******************************************/

		UPDATE AW_EDW.dbo._EarnBase_Current_Dragon_Gross
		SET TotalEarningDays = CASE DATEDIFF(dd,EarningsStart,EarningsEnd) WHEN 0 THEN 1 ELSE DATEDIFF(dd,EarningsStart,EarningsEnd) END

		UPDATE AW_EDW.dbo._EarnBase_Current_Dragon_Gross
		SET MATotalEarningDays = CASE DATEDIFF(dd,EarningsStart,EXP_DATE_GEN_WARRANTIES) WHEN 0 THEN 1 ELSE DATEDIFF(dd,EarningsStart,EXP_DATE_GEN_WARRANTIES) END
		WHERE EXP_DATE_GEN_WARRANTIES is not null

		UPDATE AW_EDW.dbo._EarnBase_Current_Dragon_Gross
		SET TotalEarningDays = DATEDIFF(dd, EarningsStart, DATEADD(yy, 2, EarningsStart)),
		    MATotalEarningDays = DATEDIFF(dd, DATEADD(yy, 2, EarningsStart), EarningsEnd)
		WHERE TransactionLOBCode = 'C22LE' and DATEDIFF(dd, DATEADD(yy, 2, EarningsStart), EarningsEnd) > 0

		/****************************
		This ensures that the entire unearned premium is earned at the end of the month 
		if totalearningdays are less than the number of days in the month. Also all transactions
		that start after the processtodate need to display 0 earnings or have earned 0 days in the processfrom to processto interval
		****************************/

		UPDATE AW_EDW.dbo._EarnBase_Current_Dragon_Gross
		SET MonthNoOfDays=CASE WHEN @vdtProcessToDate >= EarningsStart AND AccountingDate <=@vdtProcessToDate----for AcctPeriod > currentAcctPeriod, premium earned in this month is 0
		THEN CASE
		WHEN TotalEarningDays < (DATEDIFF("d",EarningsStart,@vdtProcessToDate) + 1) THEN TotalEarningDays ELSE DATEDIFF("d",EarningsStart,@vdtProcessToDate) + 1 END
		ELSE
		0----No earnings for startdate beyond @vdtProcessToDate 
		END

		UPDATE AW_EDW.dbo._EarnBase_Current_Dragon_Gross
		SET MAMonthNoOfDays=CASE WHEN @vdtProcessToDate >= EarningsStart AND AccountingDate <=@vdtProcessToDate----for AcctPeriod > currentAcctPeriod, premium earned in this month is 0
		THEN CASE
		WHEN MATotalEarningDays < (DATEDIFF("d",EarningsStart,@vdtProcessToDate) + 1) THEN MATotalEarningDays ELSE DATEDIFF("d",EarningsStart,@vdtProcessToDate) + 1 END
		ELSE
		0----No earnings for startdate beyond @vdtProcessToDate 
		END
		WHERE EXP_DATE_GEN_WARRANTIES is not null

		UPDATE AW_EDW.dbo._EarnBase_Current_Dragon_Gross
		SET MAMonthNoOfDays=CASE WHEN @vdtProcessToDate >= DATEADD(yy, 2, EarningsStart) AND AccountingDate <=@vdtProcessToDate----for AcctPeriod > currentAcctPeriod, premium earned in this month is 0
		THEN CASE
		WHEN MATotalEarningDays < (DATEDIFF("d",DATEADD(yy, 2, EarningsStart),@vdtProcessToDate) + 1) THEN MATotalEarningDays ELSE DATEDIFF("d",DATEADD(yy, 2, EarningsStart),@vdtProcessToDate) + 1 END
		ELSE
		0----No earnings for startdate beyond @vdtProcessToDate 
		END
		WHERE TransactionLOBCode = 'C22LE' and DATEDIFF(dd, DATEADD(yy, 2, EarningsStart), EarningsEnd) > 0

		/******************************************
		Compute the earnings proration factor
		If the policy status is Cancelled, Void or deleted then earn the entire premium
		If the policy is a M&A policy and policy effective date 10/1/14 and after then earn the entire premium
		If EARN_FULLY_AT_INCEPTION = 'Yes' then earn the entire premium
		******************************************/

		UPDATE AW_EDW.dbo._EarnBase_Current_Dragon_Gross
		SET ProrateFactor=case when PLCY_STAT_CD in ('CA','VOID','DELETED') then 1 else convert(decimal,MonthNoOfDays) / convert(decimal,TotalEarningDays) end

		UPDATE AW_EDW.dbo._EarnBase_Current_Dragon_Gross
		SET MAProrateFactor=case when PLCY_STAT_CD in ('CA','VOID','DELETED') then 1 else convert(decimal,MAMonthNoOfDays) / convert(decimal,MATotalEarningDays) end
		WHERE EXP_DATE_GEN_WARRANTIES is not null

		UPDATE AW_EDW.dbo._EarnBase_Current_Dragon_Gross
		SET MAProrateFactor=case when PLCY_STAT_CD in ('CA','VOID','DELETED') then 1 else convert(decimal,MAMonthNoOfDays) / convert(decimal,MATotalEarningDays) end
		WHERE TransactionLOBCode = 'C22LE' and DATEDIFF(dd, DATEADD(yy, 2, EarningsStart), EarningsEnd) > 0

		UPDATE AW_EDW.dbo._EarnBase_Current_Dragon_Gross
		SET ProrateFactor = 1,MAProrateFactor = 1
		WHERE TransactionLOBCode in ('C41','C4K') and INCEPT__1 >= '2014-10-01 00:00:00.000'

		UPDATE AW_EDW.dbo._EarnBase_Current_Dragon_Gross
		SET ProrateFactor = 1,MAProrateFactor = 1
		WHERE EARN_FULLY_AT_INCEPTION = 'Yes'

		/******************************************************************
		Calculate the earned premium by the end of the period.
		The idea is to get the earned premium for every transaction at the end of the period.
		********************************************************************/

		UPDATE AW_EDW.dbo._EarnBase_Current_Dragon_Gross
		SET CurrentEarnedAcctPremUSD=round(ProrateFactor * round(AcctPremUSD*.25,2),2) + round(MAProrateFactor * (AcctPremUSD-round(AcctPremUSD*.25,2)),2),
			CurrentEarnedAcquisitionCostUSD=round(ProrateFactor * round(AcquisitionCostUSD*.25,2),2) + round(MAProrateFactor * (AcquisitionCostUSD-round(AcquisitionCostUSD*.25,2)),2),
			CurrentEarnedAcctPremOrig=round(ProrateFactor * round(AcctPremOrig*.25,2),2) + round(MAProrateFactor * (AcctPremOrig-round(AcctPremOrig*.25,2)),2),
			CurrentEarnedAcquisitionCostOrig=round(ProrateFactor * round(AcquisitionCostOrig*.25,2),2) + round(MAProrateFactor * (AcquisitionCostOrig-round(AcquisitionCostOrig*.25,2)),2),
			CurrentEarnedAcctPremRPTCURR1=round(ProrateFactor * round(AcctPremRPTCURR1*.25,2),2) + round(MAProrateFactor * (AcctPremRPTCURR1-round(AcctPremRPTCURR1*.25,2)),2),
			CurrentEarnedAcquisitionCostRPTCURR1=round(ProrateFactor * round(AcquisitionCostRPTCURR1*.25,2),2) + round(MAProrateFactor * (AcquisitionCostRPTCURR1-round(AcquisitionCostRPTCURR1*.25,2)),2),
			CurrentEarnedAcctPremRPTCURR2=round(ProrateFactor * round(AcctPremRPTCURR2*.25,2),2) + round(MAProrateFactor * (AcctPremRPTCURR2-round(AcctPremRPTCURR2*.25,2)),2),
			CurrentEarnedAcquisitionCostRPTCURR2=round(ProrateFactor * round(AcquisitionCostRPTCURR2*.25,2),2) + round(MAProrateFactor * (AcquisitionCostRPTCURR2-round(AcquisitionCostRPTCURR2*.25,2)),2)
		WHERE TransactionLOBCode in ('C41','C4K') and EXP_DATE_GEN_WARRANTIES is not null

		UPDATE AW_EDW.dbo._EarnBase_Current_Dragon_Gross
		SET CurrentEarnedAcctPremUSD = round(ProrateFactor * round(AcctPremUSD * .33, 2), 2) + round(MAProrateFactor * (AcctPremUSD-round(AcctPremUSD * .33, 2)), 2), 
			CurrentEarnedAcquisitionCostUSD = round(ProrateFactor * round(AcquisitionCostUSD * .33, 2), 2) + round(MAProrateFactor * (AcquisitionCostUSD-round(AcquisitionCostUSD * .33, 2)), 2), 
			CurrentEarnedAcctPremOrig = round(ProrateFactor * round(AcctPremOrig * .33, 2), 2) + round(MAProrateFactor * (AcctPremOrig-round(AcctPremOrig * .33, 2)), 2), 
			CurrentEarnedAcquisitionCostOrig = round(ProrateFactor * round(AcquisitionCostOrig * .33, 2), 2) + round(MAProrateFactor * (AcquisitionCostOrig-round(AcquisitionCostOrig * .33, 2)), 2), 
			CurrentEarnedAcctPremRPTCURR1 = round(ProrateFactor * round(AcctPremRPTCURR1 * .33, 2), 2) + round(MAProrateFactor * (AcctPremRPTCURR1-round(AcctPremRPTCURR1 * .33, 2)), 2), 
			CurrentEarnedAcquisitionCostRPTCURR1 = round(ProrateFactor * round(AcquisitionCostRPTCURR1 * .33, 2), 2) + round(MAProrateFactor * (AcquisitionCostRPTCURR1-round(AcquisitionCostRPTCURR1 * .33, 2)), 2), 
			CurrentEarnedAcctPremRPTCURR2 = round(ProrateFactor * round(AcctPremRPTCURR2 * .33, 2), 2) + round(MAProrateFactor * (AcctPremRPTCURR2-round(AcctPremRPTCURR2 * .33, 2)), 2), 
			CurrentEarnedAcquisitionCostRPTCURR2 = round(ProrateFactor * round(AcquisitionCostRPTCURR2 * .33, 2), 2) + round(MAProrateFactor * (AcquisitionCostRPTCURR2-round(AcquisitionCostRPTCURR2 * .33, 2)), 2)
		WHERE TransactionLOBCode = 'C22LE' and DATEDIFF(dd, DATEADD(yy, 2, EarningsStart), EarningsEnd) > 0

		UPDATE AW_EDW.dbo._EarnBase_Current_Dragon_Gross
		SET CurrentEarnedAcctPremUSD=round(ProrateFactor * AcctPremUSD,2),
			CurrentEarnedAcquisitionCostUSD=round(ProrateFactor * AcquisitionCostUSD,2),
			CurrentEarnedAcctPremOrig=round(ProrateFactor * AcctPremOrig,2),
			CurrentEarnedAcquisitionCostOrig=round(ProrateFactor * AcquisitionCostOrig,2),
		    CurrentEarnedAcctPremRPTCURR1=round(ProrateFactor * AcctPremRPTCURR1,2),
		    CurrentEarnedAcquisitionCostRPTCURR1=round(ProrateFactor * AcquisitionCostRPTCURR1,2),
		    CurrentEarnedAcctPremRPTCURR2=round(ProrateFactor * AcctPremRPTCURR2,2),
		    CurrentEarnedAcquisitionCostRPTCURR2=round(ProrateFactor * AcquisitionCostRPTCURR2,2)
		WHERE not ((TransactionLOBCode in ('C41','C4K') and EXP_DATE_GEN_WARRANTIES is not null) or
		      (TransactionLOBCode = 'C22LE' and DATEDIFF(dd, DATEADD(yy, 2, EarningsStart), EarningsEnd) > 0))

		UPDATE AW_EDW.dbo._EarnBase_Current_Dragon_Gross
		SET MonthEarnedAcctPremUSD=CurrentEarnedAcctPremUSD - PreviousEarnedAcctPremUSD,
			MonthEarnedAcquisitionCostUSD=CurrentEarnedAcquisitionCostUSD - PreviousEarnedAcquisitionCostUSD,
			MonthEarnedAcctPremOrig=CurrentEarnedAcctPremOrig - PreviousEarnedAcctPremOrig,
			MonthEarnedAcquisitionCostOrig=CurrentEarnedAcquisitionCostOrig - PreviousEarnedAcquisitionCostOrig,
		    MonthEarnedAcctPremRPTCURR1=CurrentEarnedAcctPremRPTCURR1 - PreviousEarnedAcctPremRPTCURR1,
		    MonthEarnedAcquisitionCostRPTCURR1=CurrentEarnedAcquisitionCostRPTCURR1 - PreviousEarnedAcquisitionCostRPTCURR1,
		    MonthEarnedAcctPremRPTCURR2=CurrentEarnedAcctPremRPTCURR2 - PreviousEarnedAcctPremRPTCURR2,
		    MonthEarnedAcquisitionCostRPTCURR2=CurrentEarnedAcquisitionCostRPTCURR2 - PreviousEarnedAcquisitionCostRPTCURR2

		/************************************************************************************
		Add the calculated monthly gross earned premium to the darwin_earned_premiums table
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
			  ,'Not classified at this level'
			  ,EPMON.OriginalCurrencyCode
			  ,EPMON.TransactionASLOB
			  ,EPMON.TransactionInsurerCode
			  ,EPMON.TransactionInsurerName
			  ,EPMON.TransactionBranchCode
			  ,EPMON.TransactionBranchName
			  ,EPMON.TransactionAssuredCode
			  ,EPMON.TransactionAssuredName
			  ,'-9999'
			  ,'Uncoded'
			  ,EPMON.AcctPeriodForEarning
			  ,EPMON.AcctDateForEarning
			  ,EPMON.AccountingDate_String
			  ,EPMON.EarnedPremUSD
			  ,EPMON.EarnedPremOrig
			  ,EPMON.EarnedAcquisitionCostUSD
			  ,EPMON.EarnedAcquisitionCostOrig
			  ,0,0,0,0,0,0,0,0
			  ,EPMON.AcctPeriodForEarning
			  ,EPMON.ICP
			  ,EPMON.ICP_FLAG
			  ,EPMON.PolicyNumber
			  ,'Uncoded'
			  ,EPMON.AssumedDirectFlag
			  ,EPMON.RiskLocationState
			  ,EPMON.RiskLocationStateFull
			  ,EPMON.risk_location_country
			  ,'Not classified at this level'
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
			  ,EPMON.EarnedPremRPTCURR1
			  ,EPMON.EarnedAcquisitionCostRPTCURR1
			  ,0,0,0
			  ,EPMON.RPTCURR2_CD
			  ,EPMON.EarnedPremRPTCURR2
			  ,EPMON.EarnedAcquisitionCostRPTCURR2
			  ,0,0,0  
			  ,EPMON.REINSDESIGNATIONCODE1 
			  ,EPMON.REINSDESIGNATIONCODE2 
			  ,EPMON.ORIGN_BRKR_CD
			  ,EPMON.TransactionREVCD
			  
			  from (
		      
		SELECT 
			EP.PolicySectionDetailCode,
			EP.OriginalCurrencyCode,
			EP.TransactionASLOB, 
			EP.TransactionInsurerCode,
			EP.TransactionInsurerName,
			EP.TransactionBranchCode,
			EP.TransactionBranchName,
			EP.TransactionBranchGroup,
			EP.TransactionAssuredCode,
			EP.TransactionAssuredName,
			EP.AcctPeriodForEarning,
			EP.AcctDateForEarning,
			EP.AccountingDate_String,
			CAST(case when EP.TransactionICP = '0.00' then '0' else EP.TransactionICP end as VARCHAR(10)) as ICP,
			EP.TransactionICPFlag as ICP_FLAG,
			EP.PolicyNumber,
			EP.AssumedDirectFlag,
			MP.RISK_LOC_ST_CD AS RiskLocationState,
			MP.RISK_LOC_ST_NAME AS RiskLocationStateFull,
			MP.RISK_LOC_CTRY_NAME as risk_location_country,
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
			SUM(EP.MonthEarnedAcctPremUSD) AS EarnedPremUSD,
			SUM(EP.MonthEarnedAcctPremOrig) as EarnedPremOrig,
			SUM(EP.MonthEarnedAcctPremRPTCURR1) AS EarnedPremRPTCURR1,
			SUM(EP.MonthEarnedAcctPremRPTCURR2) as EarnedPremRPTCURR2,
			SUM(EP.MonthEarnedAcquisitionCostUSD) as EarnedAcquisitionCostUSD,
			SUM(EP.MonthEarnedAcquisitionCostOrig) as EarnedAcquisitionCostOrig,
			SUM(EP.MonthEarnedAcquisitionCostRPTCURR1) as EarnedAcquisitionCostRPTCURR1,
			SUM(EP.MonthEarnedAcquisitionCostRPTCURR2) as EarnedAcquisitionCostRPTCURR2, 
			EP.REINSDESIGNATIONCODE1, 
			EP.REINSDESIGNATIONCODE2, 
			EP.ORIGN_BRKR_CD,
			EP.TransactionREVCD

		FROM
			AW_EDW.dbo._EarnBase_Current_Dragon_Gross EP INNER JOIN
			EDW_PREPROD.dbo.MAP_POLICY_DIRECT MP on EP.PolicySectionDetailCode = MP.BE_ID INNER JOIN
			src_drw_db.dbo.V_EDW_TRANSACTIONS_FULL_WITH_CDC V_DARWIN_TRX ON
				EP.DARWIN_TRX_ID=V_DARWIN_TRX.DARWIN_TRX_ID AND EP.COVERAGE=V_DARWIN_TRX.COVERAGE collate database_default
			LEFT JOIN AW_EDW.dbo.forcebatch AS fb ON 1 = 0

		GROUP BY 
			EP.PolicySectionDetailCode,
			EP.OriginalCurrencyCode,
			EP.TransactionASLOB, 
			EP.TransactionInsurerCode,
			EP.TransactionInsurerName,
			EP.TransactionBranchCode,
			EP.TransactionBranchName,
			EP.TransactionBranchGroup,
			EP.TransactionAssuredCode,
			EP.TransactionAssuredName,
			EP.AcctPeriodForEarning,
			EP.AcctDateForEarning,
			EP.AccountingDate_String,
			CAST(case when EP.TransactionICP = '0.00' then '0' else EP.TransactionICP end as VARCHAR(10)),
			EP.TransactionICPFlag,
			EP.PolicyNumber,
			EP.AssumedDirectFlag,
			MP.RISK_LOC_ST_CD,
			MP.RISK_LOC_ST_NAME,
			MP.RISK_LOC_CTRY_NAME,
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
			
		WHERE not (EPMON.EarnedPremUSD = 0 and EPMON.EarnedPremOrig = 0 and EPMON.EarnedAcquisitionCostUSD = 0 and EPMON.EarnedAcquisitionCostOrig = 0 and
		           EPMON.EarnedPremRPTCURR1 = 0 and EPMON.EarnedAcquisitionCostRPTCURR1 = 0 and EPMON.EarnedPremRPTCURR2 = 0 and EPMON.EarnedAcquisitionCostRPTCURR2 = 0)
		
		SET @vn_rows_processed = ROWCOUNT_BIG()

		/****************************************************************************************
		Add the calculated monthly gross earned premium to the dragon_gross_earnings_detail table
		*****************************************************************************************/

		INSERT INTO AW_EDW.dbo.dragon_gross_earnings_detail

		       (darwin_trx_id
		       ,coverage_code
		       ,accounting_period
		       ,accounting_period_date
		       ,earned_prem_usd
		       ,earned_prem_orig
		       ,earned_acquisition_cost_usd
		       ,earned_acquisition_cost_orig
		       ,earned_misc_fee_usd
		       ,earned_misc_fee_orig
		       ,earned_Prem_RPTCURR1
		       ,earned_AcquisitionCost_RPTCURR1
		       ,earned_Prem_RPTCURR2
		       ,earned_AcquisitionCost_RPTCURR2
			   )
       
		SELECT epdet.darwin_trx_id
		      ,epdet.coverage_code
		      ,epdet.accounting_period
		      ,epdet.accounting_period_date
		      ,epdet.earned_prem_usd
			  ,epdet.earned_prem_orig
			  ,epdet.earned_acquisition_cost_usd
			  ,epdet.earned_acquisition_cost_orig
			  ,epdet.earned_misc_fee_usd
			  ,epdet.earned_misc_fee_orig
			  ,epdet.earned_Prem_RPTCURR1
			  ,epdet.earned_AcquisitionCost_RPTCURR1
			  ,epdet.earned_Prem_RPTCURR2
			  ,epdet.earned_AcquisitionCost_RPTCURR2 
			  
			  from (

		SELECT darwin_trx_id
		      ,coverage as coverage_code
		      ,AcctPeriodForEarning as accounting_period
		      ,AcctDateForEarning as accounting_period_date
		      ,SUM(MonthEarnedAcctPremUSD) as earned_prem_usd
			  ,SUM(MonthEarnedAcctPremOrig) as earned_prem_orig
			  ,SUM(MonthEarnedAcquisitionCostUSD) as earned_acquisition_cost_usd
			  ,SUM(MonthEarnedAcquisitionCostOrig) as earned_acquisition_cost_orig
			  ,0 as earned_misc_fee_usd
			  ,0 as earned_misc_fee_orig
		      ,SUM(MonthEarnedAcctPremRPTCURR1) as earned_Prem_RPTCURR1
			  ,SUM(MonthEarnedAcquisitionCostRPTCURR1) as earned_AcquisitionCost_RPTCURR1
			  ,SUM(MonthEarnedAcctPremRPTCURR2) as earned_Prem_RPTCURR2
			  ,SUM(MonthEarnedAcquisitionCostRPTCURR2) as earned_AcquisitionCost_RPTCURR2 


		FROM AW_EDW.dbo._EarnBase_Current_Dragon_Gross
		group by darwin_trx_id,coverage,AcctPeriodForEarning,AcctDateForEarning) epdet
		
		where not (epdet.earned_prem_usd = 0 and epdet.earned_prem_orig = 0 and epdet.earned_acquisition_cost_usd = 0 and epdet.earned_acquisition_cost_orig = 0 and
		           epdet.earned_Prem_RPTCURR1 = 0 and epdet.earned_AcquisitionCost_RPTCURR1 = 0 and epdet.earned_Prem_RPTCURR2 = 0 and epdet.earned_AcquisitionCost_RPTCURR2 = 0)
		
		/*Gather info for etl_controller*/
			
		SET @vn_last_processed_event_id = SCOPE_IDENTITY()
		SELECT  @vn_max_event_id = ISNULL(@vn_last_processed_event_id,
		                                 @vn_max_event_id)
                                         
		SET @vs_user_message = 'Dragon gross earnings for ' + @vsAccountingPeriod + ' has been loaded into darwin_earned_premiums table'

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

