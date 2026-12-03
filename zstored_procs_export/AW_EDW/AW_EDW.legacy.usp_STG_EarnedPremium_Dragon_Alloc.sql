-- Database: AW_EDW
-- Schema: legacy
-- Procedure: usp_STG_EarnedPremium_Dragon_Alloc


CREATE PROCEDURE legacy.usp_STG_EarnedPremium_Dragon_Alloc
	@Period VARCHAR(10)
AS 


	/*************************************************************************************************************************************************************************
	**		Name:	SP.  AW_EDW.legacy.usp_STG_EarnedPremium_Dragon_Alloc
	**		Desc:	
	**
	**		Tables:  Base Table: SRC_DRW_DB.dbo.DW_REINSURANCE_PREMIUM & EDW_PREPROD.dbo.V_PREMIUM_ALLOCATIONS_FULL
	**	 		
	**		Date:		Author:			Description:
	**		----------	------------	---------------------------------------
	**	 		
	**		05/12/2016	Edwin Ignaci		initial version
	**      07/22/2022  Robert Chamberlain  Filtering out all non C2E transactions for SD-185795 
	**	 		
	*************************************************************************************************************************************************************************/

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
        @vdtPeriodDate AS DATETIME ,
        @vdtLastDateofMonth AS DATETIME ,
        @vsAccountingPeriod VARCHAR(10) , 
        @vn_alloc_earnings_max_period  VARCHAR(10) , 
        @vdtProcessFromDate AS DATETIME , 
        @vdtProcessToDate AS DATETIME

    SET @vn_error = 0
    SET @vs_process_name = OBJECT_SCHEMA_NAME(@@PROCID)+'.'+OBJECT_NAME(@@PROCID)
    SET @vn_rows_processed = 0
    SET @vdt_process_start_datetime = CURRENT_TIMESTAMP

    BEGIN TRY 

        BEGIN TRANSACTION 
					
		IF isdate(@Period) = 0 
		BEGIN
			SET @vs_user_message = 'Proc abort - Period date supplied is not a valid date: ' + @Period
			GOTO ENDPROC----do not run the proc
		END
		
		SET @vdtPeriodDate = @Period
		SET @vdtLastDateofMonth = DateAdd(Month, 1, @vdtPeriodDate - Day(@vdtPeriodDate) + 1) -1

		IF @vdtPeriodDate <> @vdtLastDateofMonth
		BEGIN
			SET @vs_user_message = 'Proc abort - Period date supplied must be the last date of the month: ' + @Period
			GOTO ENDPROC----do not run the proc
		END
		
		set @vsAccountingPeriod = convert(varchar(4),year(@vdtPeriodDate)) + '/' + case when month(@vdtPeriodDate) < 10 then '0' else '' end + convert(varchar(2),month(@vdtPeriodDate))

  		/******************************************************************************************************************
		Determine if allocations earnings have already been processed for the retrieved accounting period,  if so do not run
		*******************************************************************************************************************/

		SELECT @vn_alloc_earnings_max_period = MAX(accounting_period)
		FROM AW_EDW.dbo.dragon_alloc_earnings_detail

		IF @vn_alloc_earnings_max_period > @vsAccountingPeriod
		BEGIN
			SET @vs_user_message = 'Dragon allocation earnings for ' + @vsAccountingPeriod + ' has already been loaded into dragon_alloc_earnings_detail table'
			GOTO ENDPROC----do not run the proc
		END

		/******************************************************************************************************************
		We have determined that dragon alloc earnings have not been processed yet for last month,  so run the proc
		Get @vdtProcessFromDate, @vdtProcessToDate
		*************************************/

		SELECT @vdtProcessFromDate = MIN(Date_time),  @vdtProcessToDate = MAX(Date_time) FROM EARNINGS.dbo.STG_TDS_EP_TIME WHERE DT_ACCTPERIOD =  @vsAccountingPeriod

		/********************************************
		Rename Tables
		********************************************/

		IF EXISTS (SELECT * FROM AW_EDW.dbo.sysobjects where name = '_EarnBase_Previous_Dragon_Alloc')
		BEGIN
			DROP TABLE AW_EDW.dbo._EarnBase_Previous_Dragon_Alloc
		END

		IF EXISTS (SELECT * FROM AW_EDW.dbo.sysobjects where name = '_EarnBase_Current_Dragon_Alloc')
		BEGIN
			EXEC AW_EDW.dbo.sp_rename '_EarnBase_Current_Dragon_Alloc',   '_EarnBase_Previous_Dragon_Alloc'
		END

		/*******************************************************************************************
		Create _EarnBase_Current_Dragon_Alloc. 
		********************************************************************************************/

		SELECT 
			CONVERT(INT,alloc.DARWIN_TRX_ID) as DARWIN_TRX_ID,
			CONVERT(VARCHAR(10),alloc.COVERAGE_CODE) as COVERAGE_CODE,
			CONVERT(INT,alloc.REINSDATA_ID) as REINSDATA_ID,
			CONVERT(INT,alloc.TREATY_ID) as TREATY_ID,
			CONVERT(INT,alloc.LAYER_NUMBER) as LAYER_NUMBER,
			CONVERT(DATETIME,DATEADD(dd, DATEDIFF(dd, 0, alloc.POLICY_TRX_EFF_DATE), 0)) as EarningsStart,
			CONVERT(DATETIME,DATEADD(dd, DATEDIFF(dd, 0, alloc.POLICY_EARNINGS_END_DATE), 0)) as EarningsEnd,
			CONVERT(DATETIME,DATEADD(dd, DATEDIFF(dd, 0, alloc.ACCOUNTING_PERIOD), 0)) as AccountingDate,
			CONVERT(VARCHAR(75),att_plcy.PLCY_NBR) as PolicyNumber,	
			CONVERT(INT,0) AS MonthNoOfDays,---Days to earn for transaction this period
			CONVERT(INT,0) AS TotalEarningDays,---Total Days to earn transaction itd
			CONVERT(decimal(20,19),0) AS ProrateFactor,---Total earnings proration pct

			CONVERT(MONEY,0) AS PreviousEarnedLayerPrem,---Earned premium at the beginning of the month
			CONVERT(MONEY,0) AS CurrentEarnedLayerPrem,---Earned premium at the end of the month
			CONVERT(MONEY,0) AS MonthEarnedLayerPrem,	---Total premium earned for the month
			round(alloc.LAYER_PREMIUM,2) AS LayerPrem,
			
			CONVERT(VARCHAR(50),alloc.FINANCIAL_PRODUCT_GRP) as FinProdGroup,
			CONVERT(VARCHAR(255),alloc.TRXBRANCHBUCODE) as TransactionBranchCode,
			CONVERT(VARCHAR(255),alloc.CARRIER_ABBREV) as TransactionInsurerCode,
			CONVERT(VARCHAR(255),'DRA' + alloc.POLICY_ACCOUNT_NUMBER) as TransactionAssuredCode,
			CONVERT(VARCHAR(255),alloc.EDWLOBCODE) as TransactionLOBCode,
			CONVERT(VARCHAR(10),alloc.AWLOBCODE) as TXN_PROD_DEPT_CD,
			CONVERT(VARCHAR(8),'') as AcctPeriodForEarning,
			CAST(NULL AS DATE) as AcctDateForEarning,
			CONVERT(VARCHAR(10),'') as AccountingDate_String,
			mpd.PLCY_STAT_CD,
			att_plcy.EXP_DATE_GEN_WARRANTIES,
			CONVERT(INT,0) AS MAMonthNoOfDays,---Days to earn for transaction this period for M&A general warranty period
			CONVERT(INT,0) AS MATotalEarningDays,---Total Days to earn transaction itd for M&A general warranty period
			CONVERT(decimal(20,19),0) AS MAProrateFactor,---Total earnings proration pct for M&A general warranty period
			mpd.INCEPT__1,
			att_plcy.EARN_FULLY_AT_INCEPTION,
			CONVERT(VARCHAR(50),TREATYNAME) as TREATYNAME,	
			CONVERT(VARCHAR(100),TREATYLAYERDESC) as TREATYLAYERDESC
		
		INTO AW_EDW.dbo._EarnBase_Current_Dragon_Alloc

		FROM 
		  	SRC_DRW_DB.dbo.V_EDW_PREMIUM_ALLOCATIONS_FULL alloc
			INNER JOIN EDW_PREPROD.dbo.ATT_PLCY_EDW att_plcy on alloc.POLICY_SUBID = att_plcy.DR_SUBMISSIONID
			INNER JOIN EDW_PREPROD.dbo.MAP_POLICY_DIRECT mpd on att_plcy.BE_ID = mpd.BE_ID

		/*********************************************************************************************************
		Get all allocation transactions where accounting period is < =  accounting period being processed and either
		the accounting period is the accouting period being processed or the earnings end date of the transaction
		is prior to the processed to date (this will only bring back the transactions that are not fully eanrned)
		**********************************************************************************************************/

		WHERE DATEADD(d, -1, DATEADD(mm,  DATEDIFF(m, 0, alloc.ACCOUNTING_PERIOD)+1, 0)) <= @vdtProcessToDate
		and (DATEADD(d, -1, DATEADD(mm,  DATEDIFF(m, 0, alloc.ACCOUNTING_PERIOD)+1, 0)) = @vdtProcessToDate or 
		     DATEADD(d,-1,DATEADD(mm, DATEDIFF(m,0,alloc.POLICY_EARNINGS_END_DATE)+1,0)) >= @vdtProcessToDate or
		     DATEADD(d,-1,DATEADD(mm, DATEDIFF(m,0,att_plcy.EXP_DATE_GEN_WARRANTIES)+1,0)) >= @vdtProcessToDate)
			
		and alloc.AWLOBCODE = ('C2E')

		INSERT INTO AW_EDW.dbo._EarnBase_Current_Dragon_Alloc
				   (DARWIN_TRX_ID
				   ,COVERAGE_CODE
				   ,REINSDATA_ID
				   ,TREATY_ID
				   ,LAYER_NUMBER
				   ,EarningsStart
				   ,EarningsEnd
				   ,AccountingDate
				   ,PolicyNumber
				   ,MonthNoOfDays
				   ,TotalEarningDays
				   ,ProrateFactor
				   ,PreviousEarnedLayerPrem
				   ,CurrentEarnedLayerPrem
				   ,MonthEarnedLayerPrem
				   ,LayerPrem
				   ,FinProdGroup
				   ,TransactionBranchCode
				   ,TransactionInsurerCode
				   ,TransactionAssuredCode
				   ,TransactionLOBCode
				   ,TXN_PROD_DEPT_CD
				   ,PLCY_STAT_CD
				   ,EXP_DATE_GEN_WARRANTIES
				   ,MAMonthNoOfDays
				   ,MATotalEarningDays
				   ,MAProrateFactor
				   ,INCEPT__1
				   ,EARN_FULLY_AT_INCEPTION
				   ,TREATYNAME
				   ,TREATYLAYERDESC)

		SELECT 
			DARWIN_TRX_ID,
			COVERAGE,
			ALLOCATED_PREM_ID,
			TREATY_ID,
			LAYER_NUMBER,
			EARNINGS_START_DATE,
			EARNINGS_END_DATE,
			CONVERT(DATETIME,'' + substring(AccountingPeriod,1,4) + '-' +  substring(AccountingPeriod,6,2) + '-01') as AccountingDate,
			PLCY_NBR,
			0 AS MonthNoOfDays,
			0 AS TotalEarningDays,
			0 AS ProrateFactor,
			0 AS PreviousEarnedLayerPrem,
			0 AS CurrentEarnedLayerPrem,
			0 AS MonthEarnedLayerPrem,
			round(layer_premium_usd,2) as LayerPrem,
			FINPRODGROUP,
			TXN_BRCH_CD,
			TRANSACTION_INSURER_CODE,
			TRANSACTION_ASSURED_CODE,
			TRANSACTION_LINE_OF_BUSIN,
			TXN_PROD_DEPT_CD,
			PLCY_STAT_CD,
			EXP_DATE_GEN_WARRANTIES,
			0 AS MAMonthNoOfDays,
			0 AS MATotalEarningDays,
			0 AS MAProrateFactor,
			policyeffdate,
			EARN_FULLY_AT_INCEPTION,
			TREATY_NAME,	
			TREATYLAYERDESC
		
		FROM 
		  	EDW_PREPROD.dbo.V_PREMIUM_ALLOCATIONS_FULL

		/*********************************************************************************************************
		Get all allocation transactions where accounting period is < =  accounting period being processed and either
		the accounting period is the accouting period being processed or the earnings end date of the transaction
		is prior to the processed to date (this will only bring back the transactions that are not fully eanrned)
		**********************************************************************************************************/

		WHERE POLICY_SOURCE = 'DRAGON'
		
		and AccountingPeriod <= @vsAccountingPeriod
		and (AccountingPeriod = @vsAccountingPeriod or 
		     DATEADD(d,-1,DATEADD(mm, DATEDIFF(m,0,EARNINGS_END_DATE)+1,0)) >= @vdtProcessToDate or
		     DATEADD(d,-1,DATEADD(mm, DATEDIFF(m,0,EXP_DATE_GEN_WARRANTIES)+1,0)) >= @vdtProcessToDate)

		and TXN_PROD_DEPT_CD = ('C2E') 

		CREATE UNIQUE CLUSTERED INDEX UCL__EarnBase_Current_Dragon_Alloc_TransactionID ON AW_EDW.dbo._EarnBase_Current_Dragon_Alloc(DARWIN_TRX_ID,COVERAGE_CODE,REINSDATA_ID,TREATY_ID,LAYER_NUMBER)

		/**************************************
		Get the Earned Premium at the start of the period.
		Update the _EarnBase_Current_Dragon_Alloc from _EarnBase_Previous_Dragon_Alloc
		***************************************/

		UPDATE _EarnBase_Current 
		SET PreviousEarnedLayerPrem=ISNULL(_EarnBase.CurrentEarnedLayerPrem,0)

		FROM AW_EDW.dbo._EarnBase_Current_Dragon_Alloc _EarnBase_Current
		LEFT JOIN AW_EDW.dbo._EarnBase_Previous_Dragon_Alloc _EarnBase
		ON _EarnBase_Current.DARWIN_TRX_ID =_EarnBase.DARWIN_TRX_ID
		AND _EarnBase_Current.COVERAGE_CODE =_EarnBase.COVERAGE_CODE collate database_default
		AND _EarnBase_Current.REINSDATA_ID =_EarnBase.REINSDATA_ID
		AND _EarnBase_Current.TREATY_ID =_EarnBase.TREATY_ID
		AND _EarnBase_Current.LAYER_NUMBER =_EarnBase.LAYER_NUMBER

		/*************************
		Update accounting dates current accounting period
		*************************/

		UPDATE
			AW_EDW.dbo._EarnBase_Current_Dragon_Alloc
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

		UPDATE AW_EDW.dbo._EarnBase_Current_Dragon_Alloc
		SET EarningsEnd=EarningsStart
		WHERE EarningsEnd < EarningsStart

		UPDATE AW_EDW.dbo._EarnBase_Current_Dragon_Alloc
		SET EXP_DATE_GEN_WARRANTIES=EarningsStart
		WHERE EXP_DATE_GEN_WARRANTIES is not null and
		      EXP_DATE_GEN_WARRANTIES < EarningsStart

		/******************************************
		Compute the total earning days
		Total Earning days should never be 0
		******************************************/

		UPDATE AW_EDW.dbo._EarnBase_Current_Dragon_Alloc
		SET TotalEarningDays = CASE DATEDIFF(dd,EarningsStart,EarningsEnd) WHEN 0 THEN 1 ELSE DATEDIFF(dd,EarningsStart,EarningsEnd) END

		UPDATE AW_EDW.dbo._EarnBase_Current_Dragon_Alloc
		SET MATotalEarningDays = CASE DATEDIFF(dd,EarningsStart,EXP_DATE_GEN_WARRANTIES) WHEN 0 THEN 1 ELSE DATEDIFF(dd,EarningsStart,EXP_DATE_GEN_WARRANTIES) END
		WHERE EXP_DATE_GEN_WARRANTIES is not null

		/****************************
		This ensures that the entire unearned premium is earned at the end of the month 
		if totalearningdays are less than the number of days in the month. Also all transactions
		that start after the processtodate need to display 0 earnings or have earned 0 days in the processfrom to processto interval
		****************************/

		UPDATE AW_EDW.dbo._EarnBase_Current_Dragon_Alloc
		SET MonthNoOfDays=CASE WHEN @vdtProcessToDate >= EarningsStart AND AccountingDate <=@vdtProcessToDate----for AcctPeriod > currentAcctPeriod, premium earned in this month is 0
		THEN CASE
		WHEN TotalEarningDays < (DATEDIFF("d",EarningsStart,@vdtProcessToDate) + 1) THEN TotalEarningDays ELSE DATEDIFF("d",EarningsStart,@vdtProcessToDate) + 1 END
		ELSE
		0----No earnings for startdate beyond @vdtProcessToDate 
		END

		UPDATE AW_EDW.dbo._EarnBase_Current_Dragon_Alloc
		SET MAMonthNoOfDays=CASE WHEN @vdtProcessToDate >= EarningsStart AND AccountingDate <=@vdtProcessToDate----for AcctPeriod > currentAcctPeriod, premium earned in this month is 0
		THEN CASE
		WHEN MATotalEarningDays < (DATEDIFF("d",EarningsStart,@vdtProcessToDate) + 1) THEN MATotalEarningDays ELSE DATEDIFF("d",EarningsStart,@vdtProcessToDate) + 1 END
		ELSE
		0----No earnings for startdate beyond @vdtProcessToDate 
		END
		WHERE EXP_DATE_GEN_WARRANTIES is not null

		/******************************************
		Compute the earnings proration factor
		If the policy status is Cancelled, Void or deleted then earn the entire premium
		If the policy is a M&A policy and polciy effective date 10/1/14 and after then earn the entire premium
		If EARN_FULLY_AT_INCEPTION = 'Yes' then earn the entire premium
		******************************************/

		UPDATE AW_EDW.dbo._EarnBase_Current_Dragon_Alloc
		SET ProrateFactor=case when PLCY_STAT_CD in ('CA','VOID','DELETED') then 1 else convert(decimal,MonthNoOfDays) / convert(decimal,TotalEarningDays) end

		UPDATE AW_EDW.dbo._EarnBase_Current_Dragon_Alloc
		SET MAProrateFactor=case when PLCY_STAT_CD in ('CA','VOID','DELETED') then 1 else convert(decimal,MAMonthNoOfDays) / convert(decimal,MATotalEarningDays) end
		WHERE EXP_DATE_GEN_WARRANTIES is not null

		UPDATE AW_EDW.dbo._EarnBase_Current_Dragon_Alloc
		SET ProrateFactor = 1,MAProrateFactor = 1
		WHERE TransactionLOBCode in ('C41','C4K') and INCEPT__1 >= '2014-10-01 00:00:00.000'

		UPDATE AW_EDW.dbo._EarnBase_Current_Dragon_Alloc
		SET ProrateFactor = 1,MAProrateFactor = 1
		WHERE EARN_FULLY_AT_INCEPTION = 'Yes'

		/******************************************************************
		Calculate the earned premium by the end of the period.
		The idea is to get the earned premium for every transaction at the end of the period.
		********************************************************************/

		UPDATE AW_EDW.dbo._EarnBase_Current_Dragon_Alloc
		SET CurrentEarnedLayerPrem=round(ProrateFactor * round(LayerPrem*.25,2),2) + round(MAProrateFactor * (LayerPrem-round(LayerPrem*.25,2)),2)
		WHERE TransactionLOBCode in ('C41','C4K') and EXP_DATE_GEN_WARRANTIES is not null

		UPDATE AW_EDW.dbo._EarnBase_Current_Dragon_Alloc
		SET CurrentEarnedLayerPrem=round(ProrateFactor * LayerPrem,2)
		WHERE not (TransactionLOBCode in ('C41','C4K') and EXP_DATE_GEN_WARRANTIES is not null)

		UPDATE AW_EDW.dbo._EarnBase_Current_Dragon_Alloc
		SET MonthEarnedLayerPrem=CurrentEarnedLayerPrem - PreviousEarnedLayerPrem

		/****************************************************************************************
		Add the calculated monthly alloc earned premium to the dragon_alloc_earnings_detail table
		*****************************************************************************************/

		INSERT INTO AW_EDW.dbo.dragon_alloc_earnings_detail

		       (darwin_trx_id
		       ,coverage_code
		       ,reinsdata_id
		       ,treaty_id
		       ,layer_number
		       ,accounting_period
		       ,accounting_period_date
		       ,earned_layer_premium
			   )
       
		SELECT epdet.DARWIN_TRX_ID
		      ,epdet.COVERAGE_CODE
		      ,epdet.REINSDATA_ID
		      ,epdet.TREATY_ID
		      ,epdet.LAYER_NUMBER
		      ,epdet.accounting_period
		      ,epdet.accounting_period_date
		      ,epdet.earned_layer_premium
			  
			  from (

		SELECT DARWIN_TRX_ID
		      ,COVERAGE_CODE
		      ,REINSDATA_ID
		      ,TREATY_ID
		      ,LAYER_NUMBER
		      ,AcctPeriodForEarning as accounting_period
		      ,AcctDateForEarning as accounting_period_date
		      ,SUM(MonthEarnedLayerPrem) as earned_layer_premium


		FROM AW_EDW.dbo._EarnBase_Current_Dragon_Alloc
		group by DARWIN_TRX_ID,COVERAGE_CODE,REINSDATA_ID,TREATY_ID,LAYER_NUMBER,AcctPeriodForEarning,AcctDateForEarning) epdet
		
		where earned_layer_premium <> 0

		SET @vn_rows_processed = ROWCOUNT_BIG()

		SET @vs_user_message = 'Dragon allocation earnings for ' + @vsAccountingPeriod + ' has been loaded into darwin_earned_premiums table'

	ENDPROC:

			/*Gather info for etl_controller*/
			
        SET @vn_last_processed_event_id = SCOPE_IDENTITY()
        SET @vdt_process_end_datetime = CURRENT_TIMESTAMP
		SELECT  @vn_max_event_id = ISNULL(@vn_last_processed_event_id,
		                                 @vn_max_event_id)
            
        SELECT @vdt_data_datetime = (SELECT sql_date FROM etl.dbo.DAY WHERE today = 1)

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
	
