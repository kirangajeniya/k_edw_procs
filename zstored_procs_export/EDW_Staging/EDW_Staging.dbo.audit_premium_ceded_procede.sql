-- Database: EDW_Staging
-- Schema: dbo
-- Procedure: audit_premium_ceded_procede

CREATE PROCEDURE [dbo].[audit_premium_ceded_procede]
AS /************************************************************************************************************
--	**		Name:	dbo.audit_premium_ceded_procede
--	**		Desc:	Writes the edw and premium (AAO source system) premium values to edw_staging.dbo.audit_results.
--	**              Called by
--	**
--	**
--	**		Date:	     	Author:			       Description:
--	**		----------	------------	     ---------------------------------------
--  **	    12/12/2020  Iryna Deina          Create procedure with logic of procede numbers for ceded metrics in SRC+EDW audits SG\LB\HK	  
--  **	    14/02/2024  Colin Daley          Add premium australia	
--  **	    06/08/2024  Colin Daley          Correcting Premium AU company and source codes logic
--  **		11/01/2024  Masha Shtaveman		 Exclude Procede Cash Write-Off from ceded loss numbers
--	*************************************************************************************************************/
	SET NOCOUNT ON;
	
    DECLARE 
		@vs_process_name	VARCHAR(100) ,
        @vn_max_event_id	BIGINT ,
        @vdt_process_start_datetime	DATETIME = GETDATE() ,
        @vdt_process_end_datetime	DATETIME ,
        @vn_rows_processed	BIGINT ,
        @vs_user_message	VARCHAR(8000) ,
        @vs_user_message2	VARCHAR(8000) ,
        @vn_error			INT ,
        @vn_error_severity	INT ,
        @vn_error_state		INT ,
        @vs_object_name		VARCHAR(50);	

	--EDW measures SG
    DECLARE @EDW_CededPremium_SG		MONEY = 0;
    DECLARE @EDW_CededCommission_SG		MONEY = 0;
    DECLARE @EDW_CededLossPaid_SG		MONEY = 0;
    DECLARE @EDW_CededLossReserves_SG	MONEY = 0;	
	--EDW measures LB  
    DECLARE @EDW_CededPremium_LB		MONEY = 0;
    DECLARE @EDW_CededCommission_LB		MONEY = 0;
    DECLARE @EDW_CededLossPaid_LB		MONEY = 0;
    DECLARE @EDW_CededLossReserves_LB	MONEY = 0;
	--EDW measures HK  
    DECLARE @EDW_CededPremium_HK		MONEY = 0;
    DECLARE @EDW_CededCommission_HK		MONEY = 0;
    DECLARE @EDW_CededLossPaid_HK		MONEY = 0;
    DECLARE @EDW_CededLossReserves_HK	MONEY = 0;		
	--EDW measures AU  
    DECLARE @EDW_CededPremium_AU		MONEY = 0;
    DECLARE @EDW_CededCommission_AU		MONEY = 0;
    DECLARE @EDW_CededLossPaid_AU		MONEY = 0;
    DECLARE @EDW_CededLossReserves_AU	MONEY = 0;	

    --Procede measures SG
	DECLARE @PCD_CededPremium_SG		MONEY = 0;
	DECLARE @PCD_CededCommission_SG		MONEY = 0;
	DECLARE @PCD_CededLossPaid_SG		MONEY = 0;
	DECLARE @PCD_CededLossReserve_SG	MONEY = 0;
    --Procede measures LB
    DECLARE @PCD_CededPremium_LB		MONEY = 0;
	DECLARE @PCD_CededCommission_LB		MONEY = 0;
	DECLARE @PCD_CededLossPaid_LB		MONEY = 0;
	DECLARE @PCD_CededLossReserve_LB	MONEY = 0;
    --Procede measures HK
    DECLARE @PCD_CededPremium_HK		MONEY = 0;
	DECLARE @PCD_CededCommission_HK		MONEY = 0;
	DECLARE @PCD_CededLossPaid_HK		MONEY = 0;
	DECLARE @PCD_CededLossReserve_HK	MONEY = 0;
    --Procede measures AU
    DECLARE @PCD_CededPremium_AU		MONEY = 0;
	DECLARE @PCD_CededCommission_AU		MONEY = 0;
	DECLARE @PCD_CededLossPaid_AU		MONEY = 0;
	DECLARE @PCD_CededLossReserve_AU	MONEY = 0;

    --GET the name of this proc
    SET @vs_process_name = OBJECT_SCHEMA_NAME(@@PROCID) + '.' + OBJECT_NAME(@@PROCID);
	  
    IF EXISTS ( SELECT * FROM tempdb.dbo.sysobjects WHERE id = OBJECT_ID('tempdb.dbo.#MeasureResults') )
    DROP TABLE #MeasureResults;

    CREATE TABLE #MeasureResults
        (
		  measure_key		INT NOT NULL ,
          measure_name		NVARCHAR(100) NOT NULL ,
          known_variance	MONEY NULL ,
          edw_value			MONEY NULL ,
          src_value			MONEY NULL ,
          diff_between_edw_and_src	MONEY NULL
        );
    
    BEGIN TRY
		--Set the error message to describe the next step
		SET @vs_user_message = 'Error getting measure details.';
		
		INSERT INTO #MeasureResults
		SELECT DISTINCT
				measure_key		= am.measure_key,
				measure_name	= am.measure_name,
				known_variance	= ISNULL(akv.known_variance, 0),
				edw_value		= 0,
				src_value		= 0 ,
				diff_between_edw_and_src = 0
		FROM    dbo.audit_measure	AS am
				LEFT JOIN dbo.audit_known_variance	AS akv	ON am.measure_key = akv.measure_key
															AND GETDATE() BETWEEN akv.start_datetime AND akv.end_datetime
															AND akv.is_active = 1
		WHERE   GETDATE() BETWEEN am.start_datetime AND am.end_datetime
				AND am.is_active = 1
				AND am.measure_name IN ( 'Procede Ceded Premium Singapore',
										 'Procede Ceded Commission Singapore',
										 'Procede Ceded Loss ALAE Paid Singapore',
										 'Procede Ceded Loss ALAE Reserves Singapore',
										  ----
										 'Procede Ceded Premium Labuan',
										 'Procede Ceded Commission Labuan',
										 'Procede Ceded Loss ALAE Paid Labuan',
										 'Procede Ceded Loss ALAE Reserves Labuan',
										  -----
										 'Procede Ceded Premium Hong Kong',
										 'Procede Ceded Commission Hong Kong',
										 'Procede Ceded Loss ALAE Paid Hong Kong',
										 'Procede Ceded Loss ALAE Reserves Hong Kong',
										  -----
										 'Procede Ceded Premium Australia',
										 'Procede Ceded Commission Australia',
										 'Procede Ceded Loss ALAE Paid Australia',
										 'Procede Ceded Loss ALAE Reserves Australia'
										 );

		--SG\LB\HK\AU - Fetch edw procede results---------------------------------
		SELECT  @EDW_CededPremium_SG	= ISNULL(SUM(IIF(RSU.source_key = 5,CEDEDPREMIUMUSD,0)),0),
				@EDW_CededCommission_SG	= ISNULL(SUM(IIF(RSU.source_key = 5,CEDING_COMMISSION_USD,0)),0),

				@EDW_CededPremium_LB	= ISNULL(SUM(IIF(RSU.source_key = 6,CEDEDPREMIUMUSD,0)),0),
				@EDW_CededCommission_LB	= ISNULL(SUM(IIF(RSU.source_key = 6,CEDING_COMMISSION_USD,0)),0),

				@EDW_CededPremium_HK	= ISNULL(SUM(IIF(RSU.source_key = 7,CEDEDPREMIUMUSD,0)),0),
				@EDW_CededCommission_HK	= ISNULL(SUM(IIF(RSU.source_key = 7,CEDING_COMMISSION_USD,0)),0),
				
				@EDW_CededPremium_AU	= ISNULL(SUM(IIF(RSU.source_key = 18,CEDEDPREMIUMUSD,0)),0),
				@EDW_CededCommission_AU	= ISNULL(SUM(IIF(RSU.source_key = 18,CEDING_COMMISSION_USD,0)),0)

		FROM	EDW_PREPROD.WHSUSR.RS_DIRECT_UNDERWRITING		AS RSU WITH(NOLOCK)
				INNER JOIN EDW_PREPROD.dbo.MAP_POLICY_DIRECT	AS MPL WITH(NOLOCK) ON RSU.DIRECT_MSTR_PLCY_OID = MPL.BE_ID
				INNER JOIN EDW_PREPROD.dbo.MAP_POLICY_RI		AS MRI WITH(NOLOCK) ON RSU.CEDED_MSTR_PLCY_OID = MRI.BE_ID
		WHERE	MPL.POLICY_SOURCE = 'PREMIUM'
				AND RSU.source_key IN (5,6,7,18)
				AND RSU.accounting_period_date >= '2015-04-01' 
				AND RSU.transaction_Date >= '2015-04-01'
				AND ISNULL(RSU.is_procede,0) = 1 ;

		
		SELECT  @EDW_CededLossPaid_SG		= ISNULL(SUM(IIF(CLM.source_key = 5,clm.CLM_PD_RI_USD,0)),0),
				@EDW_CededLossReserves_SG	= ISNULL(SUM(IIF(CLM.source_key = 5,clm.CLM_RES_RI_USD,0)),0),

				@EDW_CededLossPaid_LB		= ISNULL(SUM(IIF(CLM.source_key = 6,clm.CLM_PD_RI_USD,0)),0),
				@EDW_CededLossReserves_LB	= ISNULL(SUM(IIF(CLM.source_key = 6,clm.CLM_RES_RI_USD,0)),0),

				@EDW_CededLossPaid_HK		= ISNULL(SUM(IIF(CLM.source_key = 7,clm.CLM_PD_RI_USD,0)),0),
				@EDW_CededLossReserves_HK	= ISNULL(SUM(IIF(CLM.source_key = 7,clm.CLM_RES_RI_USD,0)),0),

				@EDW_CededLossPaid_AU		= ISNULL(SUM(IIF(CLM.source_key = 18,clm.CLM_PD_RI_USD,0)),0),
				@EDW_CededLossReserves_AU	= ISNULL(SUM(IIF(CLM.source_key = 18,clm.CLM_RES_RI_USD,0)),0)

		FROM	EDW_PREPROD.WHSUSR.RS_DIRECT_CLAIM			 AS CLM WITH(NOLOCK)
				INNER JOIN EDW_PREPROD.dbo.MAP_CLM_EDW		 AS MAP WITH(NOLOCK) ON CLM.CLM_SECT_OID = map.BE_ID
				INNER JOIN EDW_PREPROD.dbo.MAP_POLICY_DIRECT AS MPL WITH(NOLOCK) ON CLM.DIRECT_MSTR_PLCY_OID = MPL.BE_ID
				INNER JOIN EDW_PREPROD.dbo.MAP_POLICY_RI	 AS MRI WITH(NOLOCK) ON CLM.CEDED_MSTR_PLCY_OID = MRI.BE_ID
		WHERE	MPL.POLICY_SOURCE = 'PREMIUM'
				AND CLM.source_key IN (5,6,7,18)
				AND CLM.accounting_period_date >= '2015-04-01'
				AND CLM.transaction_Date >= '2015-04-01'				
				AND ISNULL(CLM.is_procede,0) = 1
				AND [CLM_TXN_HDR]  NOT LIKE   'WO-PROCEDE%' --Exclude Procede Cash Write-Off 
				;

		--SG\LB\HK\AU - Fetch source procede results---------------------------------
		;WITH CTE AS (
			SELECT CAST(ROUND(  CASE CurrencyCode 
								WHEN 'USD' 
								THEN TransactionAmount
								ELSE TransactionAmount/ForeignExchangeRate END, 2) AS MONEY
							) AS TransactionAmountUSD, CededTransactionCode, CompanyCode, SourceCode
			  FROM SRC_Procede_DB.dbo.V_Procede_RI_Premium_TRX WITH(NOLOCK) 
			 WHERE InRiskOriginCode = 'PRMIUM'
		)
		SELECT  @PCD_CededPremium_SG = ISNULL(SUM(IIF(CededTransactionCode IN ('WP','EPR') AND CompanyCode = 'AWSP' AND SourceCode = 'SINAST',ISNULL(TransactionAmountUSD,0),0)),0)*-1,
				@PCD_CededPremium_LB = ISNULL(SUM(IIF(CededTransactionCode IN ('WP','EPR') AND CompanyCode = 'AWLB' AND SourceCode = 'LABUAN',ISNULL(TransactionAmountUSD,0),0)),0)*-1,
				@PCD_CededPremium_HK = ISNULL(SUM(IIF(CededTransactionCode IN ('WP','EPR') AND CompanyCode = 'AWAS' AND SourceCode = 'HNKAST',ISNULL(TransactionAmountUSD,0),0)),0)*-1,
				@PCD_CededPremium_AU = ISNULL(SUM(IIF(CededTransactionCode IN ('WP','EPR') AND CompanyCode = 'AWOZ' AND SourceCode = 'AUS',ISNULL(TransactionAmountUSD,0),0)),0)*-1,

				@PCD_CededCommission_SG = ISNULL(SUM(IIF(CededTransactionCode IN ('COM') AND CompanyCode = 'AWSP' AND SourceCode = 'SINAST',ISNULL(TransactionAmountUSD,0),0)),0),
				@PCD_CededCommission_LB = ISNULL(SUM(IIF(CededTransactionCode IN ('COM') AND CompanyCode = 'AWLB' AND SourceCode = 'LABUAN',ISNULL(TransactionAmountUSD,0),0)),0),
				@PCD_CededCommission_HK = ISNULL(SUM(IIF(CededTransactionCode IN ('COM') AND CompanyCode = 'AWAS' AND SourceCode = 'HNKAST',ISNULL(TransactionAmountUSD,0),0)),0),
				@PCD_CededCommission_AU = ISNULL(SUM(IIF(CededTransactionCode IN ('COM') AND CompanyCode = 'AWOZ' AND SourceCode = 'AUS',ISNULL(TransactionAmountUSD,0),0)),0)
		  FROM CTE;
					
		WITH CTE AS (
			SELECT CAST(ROUND(  CASE CurrencyCode 
								WHEN 'USD' 
								THEN TransactionAmount
								ELSE TransactionAmount/ForeignExchangeRate END
							* ( CASE TransactionSubTypeCode 
								WHEN 'IND' 
								THEN  -1 
								WHEN 'LAE' 
								THEN -1 
								ELSE 1 END ) , 2)   AS MONEY
						) AS TransactionAmountUSD, PaidReserveFlag, CompanyCode, SourceCode
			FROM SRC_Procede_DB.dbo.V_Procede_RI_Claim_TRX  WITH(NOLOCK)
		   WHERE InRiskOriginCode = 'PRMIUM'
		)
		SELECT  @PCD_CededLossPaid_SG = ISNULL(SUM(IIF(PaidReserveFlag='P' AND CompanyCode = 'AWSP' AND SourceCode = 'SINAST',ISNULL(TransactionAmountUSD,0),0)),0),
				@PCD_CededLossPaid_LB = ISNULL(SUM(IIF(PaidReserveFlag='P' AND CompanyCode = 'AWLB' AND SourceCode = 'LABUAN',ISNULL(TransactionAmountUSD,0),0)),0),
				@PCD_CededLossPaid_HK = ISNULL(SUM(IIF(PaidReserveFlag='P' AND CompanyCode = 'AWAS' AND SourceCode = 'HNKAST',ISNULL(TransactionAmountUSD,0),0)),0),
				@PCD_CededLossPaid_AU = ISNULL(SUM(IIF(PaidReserveFlag='P' AND CompanyCode = 'AWOZ' AND SourceCode = 'AUS',ISNULL(TransactionAmountUSD,0),0)),0),

				@PCD_CededLossReserve_SG = ISNULL(SUM(IIF(PaidReserveFlag='R' AND CompanyCode = 'AWSP' AND SourceCode = 'SINAST',ISNULL(TransactionAmountUSD,0),0)),0),
				@PCD_CededLossReserve_LB = ISNULL(SUM(IIF(PaidReserveFlag='R' AND CompanyCode = 'AWLB' AND SourceCode = 'LABUAN',ISNULL(TransactionAmountUSD,0),0)),0),
				@PCD_CededLossReserve_HK = ISNULL(SUM(IIF(PaidReserveFlag='R' AND CompanyCode = 'AWAS' AND SourceCode = 'HNKAST',ISNULL(TransactionAmountUSD,0),0)),0),
				@PCD_CededLossReserve_AU = ISNULL(SUM(IIF(PaidReserveFlag='R' AND CompanyCode = 'AWOZ' AND SourceCode = 'AUS',ISNULL(TransactionAmountUSD,0),0)),0)
		  FROM  CTE;

		--Write the values stored in variables to our temporary table in preparation to write to the audit results table
		--SG
        UPDATE  #MeasureResults	SET edw_value = @EDW_CededPremium_SG,		src_value = @PCD_CededPremium_SG		WHERE measure_name = 'Procede Ceded Premium Singapore';
        UPDATE  #MeasureResults	SET edw_value = @EDW_CededCommission_SG,	src_value = @PCD_CededCommission_SG		WHERE measure_name = 'Procede Ceded Commission Singapore';
        UPDATE  #MeasureResults SET edw_value = @EDW_CededLossPaid_SG,		src_value = @PCD_CededLossPaid_SG	 	WHERE measure_name = 'Procede Ceded Loss ALAE Paid Singapore';
        UPDATE  #MeasureResults SET edw_value = @EDW_CededLossReserves_SG,	src_value = @PCD_CededLossReserve_SG 	WHERE measure_name = 'Procede Ceded Loss ALAE Reserves Singapore';
		--LG
		UPDATE  #MeasureResults	SET edw_value = @EDW_CededPremium_LB,		src_value = @PCD_CededPremium_LB		WHERE measure_name = 'Procede Ceded Premium Labuan';
        UPDATE  #MeasureResults	SET edw_value = @EDW_CededCommission_LB,	src_value = @PCD_CededCommission_LB		WHERE measure_name = 'Procede Ceded Commission Labuan';
        UPDATE  #MeasureResults SET edw_value = @EDW_CededLossPaid_LB,		src_value = @PCD_CededLossPaid_LB	 	WHERE measure_name = 'Procede Ceded Loss ALAE Paid Labuan';
        UPDATE  #MeasureResults SET edw_value = @EDW_CededLossReserves_LB,	src_value = @PCD_CededLossReserve_LB 	WHERE measure_name = 'Procede Ceded Loss ALAE Reserves Labuan';
		--HK
		UPDATE  #MeasureResults	SET edw_value = @EDW_CededPremium_HK,		src_value = @PCD_CededPremium_HK		WHERE measure_name = 'Procede Ceded Premium Hong Kong';
        UPDATE  #MeasureResults	SET edw_value = @EDW_CededCommission_HK,	src_value = @PCD_CededCommission_HK		WHERE measure_name = 'Procede Ceded Commission Hong Kong';
        UPDATE  #MeasureResults SET edw_value = @EDW_CededLossPaid_HK,		src_value = @PCD_CededLossPaid_HK	 	WHERE measure_name = 'Procede Ceded Loss ALAE Paid Hong Kong';
        UPDATE  #MeasureResults SET edw_value = @EDW_CededLossReserves_HK,	src_value = @PCD_CededLossReserve_HK 	WHERE measure_name = 'Procede Ceded Loss ALAE Reserves Hong Kong';
		--AU
		UPDATE  #MeasureResults	SET edw_value = @EDW_CededPremium_AU,		src_value = @PCD_CededPremium_AU		WHERE measure_name = 'Procede Ceded Premium Australia';
        UPDATE  #MeasureResults	SET edw_value = @EDW_CededCommission_AU,	src_value = @PCD_CededCommission_AU		WHERE measure_name = 'Procede Ceded Commission Australia';
        UPDATE  #MeasureResults SET edw_value = @EDW_CededLossPaid_AU,		src_value = @PCD_CededLossPaid_AU	 	WHERE measure_name = 'Procede Ceded Loss ALAE Paid Australia';
        UPDATE  #MeasureResults SET edw_value = @EDW_CededLossReserves_AU,	src_value = @PCD_CededLossReserve_AU 	WHERE measure_name = 'Procede Ceded Loss ALAE Reserves Australia';

		-- Calculate the difference between the sources
        UPDATE  #MeasureResults SET diff_between_edw_and_src = ( ( edw_value - src_value ) - known_variance );
   
	--Write to the audit results table inside a transaction to ensure the existing audit values are marked as old
	--and the new values inserted as part of the same task.
	BEGIN TRANSACTION; 
		--Set the error message to describe the next step
		SET @vs_user_message = 'Error inserting audit values in EDW_Staging.dbo.audit_result.';
		
		--Mark any old results for these measures as expired
        UPDATE ar
           SET ar.is_current = 0
          FROM dbo.audit_result	AS ar
		  JOIN #MeasureResults	AS mr	ON ar.measure_key = mr.measure_key
         WHERE ar.is_current = 1;

        INSERT INTO dbo.audit_result
        (
            measure_key,
            audit_datetime,
            edw_value,
            src_value,
            known_variance,
            diff_between_edw_and_src,
            is_current
        )
        SELECT DISTINCT
            measure_key,
            @vdt_process_start_datetime AS audit_datetime,
            edw_value,
            src_value,
            known_variance,
            diff_between_edw_and_src,
            1 AS is_current
        FROM #MeasureResults;

		/*Gather info for etl_controller*/
        SET @vn_rows_processed			= ROWCOUNT_BIG();
        SET @vdt_process_end_datetime	= CURRENT_TIMESTAMP;

		/*Update etl_controller:*/                   
        EXEC ETL.dbo.update_etl_controller 
			@ps_process_name			= @vs_process_name,
            @pn_rows_processed			= @vn_rows_processed,
            @pdt_process_start_datetime = @vdt_process_start_datetime,
            @pdt_data_datetime			= @vdt_process_start_datetime,
            @pdt_process_end_datetime	= @vdt_process_end_datetime,
            @pn_error_number			= @vn_error, 
			@ps_comment					= @vs_user_message2,
            @pn_max_processed_event_id	= @vn_max_event_id;

        COMMIT TRANSACTION;
    END TRY

    BEGIN CATCH        
        IF @@TRANCOUNT > 0
            BEGIN
                ROLLBACK TRANSACTION;
            END;
        SET @vdt_process_end_datetime = CURRENT_TIMESTAMP;

		/*Update etl_controller:*/
        EXEC ETL.dbo.update_etl_controller 
			@ps_process_name			= @vs_process_name,
            @pn_rows_processed			= @vn_rows_processed,
            @pdt_process_start_datetime = @vdt_process_start_datetime,
            @pdt_data_datetime			= @vdt_process_start_datetime,
            @pdt_process_end_datetime	= @vdt_process_end_datetime,
            @pn_error_number			= @vn_error, 
			@ps_comment					= @vs_user_message,
            @pn_max_processed_event_id	= @vn_max_event_id;
            
		/*Log error in error_log table */
        EXEC ETL.dbo.insert_error_log 
			@process_name	= @vs_process_name,
            @object_name	= @vs_object_name, 
			@user_message	= @vs_user_message,
            @status			= 0, 
			@remedy			= 'Contact EDW team';

		/*Raise error to SQL Agent*/
        SET @vs_user_message	= ERROR_MESSAGE();
        SET @vn_error_severity	= ERROR_SEVERITY();
        SET @vn_error_state		= ERROR_STATE();

        RAISERROR ( @vs_user_message, @vn_error_severity, @vn_error_state );
    END CATCH;
