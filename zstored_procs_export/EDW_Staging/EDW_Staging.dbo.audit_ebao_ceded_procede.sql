-- Database: EDW_Staging
-- Schema: dbo
-- Procedure: audit_ebao_ceded_procede

CREATE PROCEDURE [dbo].[audit_ebao_ceded_procede]
AS /************************************************************************************************************
--	**		Name:	dbo.audit_ebao_ceded_procede
--	**		----------	------------	     ---------------------------------------
--  **	    07/20/2022  PUNNA REDDY         Create procedure with logic of procede numbers for ceded metrics in eBao 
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

	--EDW measures
    DECLARE @EDW_CededLossPaid		MONEY = 0;
    DECLARE @EDW_CededLossReserves	MONEY = 0;
	
    --Procede measures
	DECLARE @PCD_CededLossPaid		MONEY = 0;
	DECLARE @PCD_CededLossReserve	MONEY = 0;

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
				AND am.measure_name IN ( 'Procede Ceded Loss ALAE Paid eBao',
										 'Procede Ceded Loss ALAE Reserves eBao'
										 );

		--Fetch edw procede results---------------------------------

		SELECT  @EDW_CededLossPaid		= ISNULL(SUM(IIF(CLM.source_key = 17,clm.CLM_PD_RI_USD,0)),0),
				@EDW_CededLossReserves	= ISNULL(SUM(IIF(CLM.source_key = 17,clm.CLM_RES_RI_USD,0)),0)
		FROM	EDW_PREPROD.WHSUSR.RS_DIRECT_CLAIM			 AS CLM WITH(NOLOCK)
				INNER JOIN EDW_PREPROD.dbo.MAP_CLM_EDW		 AS MAP WITH(NOLOCK) ON CLM.CLM_SECT_OID = map.BE_ID
				INNER JOIN EDW_PREPROD.dbo.MAP_POLICY_DIRECT AS MPL WITH(NOLOCK) ON CLM.DIRECT_MSTR_PLCY_OID = MPL.BE_ID
				INNER JOIN EDW_PREPROD.dbo.MAP_POLICY_RI	 AS MRI WITH(NOLOCK) ON CLM.CEDED_MSTR_PLCY_OID = MRI.BE_ID
		WHERE	MPL.POLICY_SOURCE IN( 'PREMIUM','GENIUS')
		        AND MAP.CLAIM_SOURCE = 'eBao'
				AND CLM.source_key = 17
				AND CLM.accounting_period_date >= '2015-04-01'
				AND CLM.transaction_Date >= '2015-04-01'				
				AND ISNULL(CLM.is_procede,0) = 1 ;

		--Fetch source procede results---------------------------------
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
		   WHERE InRiskOriginCode = 'eBao'
		)
		SELECT  @PCD_CededLossPaid = ISNULL(SUM(IIF(PaidReserveFlag='P',ISNULL(TransactionAmountUSD,0),0)),0),
				@PCD_CededLossReserve = ISNULL(SUM(IIF(PaidReserveFlag='R',ISNULL(TransactionAmountUSD,0),0)),0)
		  FROM  CTE;

		--Write the values stored in variables to our temporary table in preparation to write to the audit results table
		--SG
        UPDATE  #MeasureResults SET edw_value = @EDW_CededLossPaid,		src_value = @PCD_CededLossPaid	 	WHERE measure_name = 'Procede Ceded Loss ALAE Paid eBao';
        UPDATE  #MeasureResults SET edw_value = @EDW_CededLossReserves,	src_value = @PCD_CededLossReserve 	WHERE measure_name = 'Procede Ceded Loss ALAE Reserves eBao';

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
