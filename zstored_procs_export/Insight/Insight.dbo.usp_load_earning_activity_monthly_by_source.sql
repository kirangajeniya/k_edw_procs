-- Database: Insight
-- Schema: dbo
-- Procedure: usp_load_earning_activity_monthly_by_source


CREATE PROCEDURE dbo.usp_load_earning_activity_monthly_by_source
    (
      @ps_source_name VARCHAR(10)
      , @pi_accounting_period_key INT = NULL
    )
AS /*****************************************************************************
	**		Name:	dbo.usp_load_earning_activity_monthly_by_source
	**		Desc:	add description herea
	**		Tables:  
	**			dbo.tablename
	**	 			describe why tables is used
	**
	**		Date:		Author:			Description:
	**		----------	------------	---------------------------------------
	**		11/04/2014	Kevin Broderick	Initial Version
	**		23/05/2014	Kevin Broderick	Refactored to include
	**
	******************************************************************************/

    SET NOCOUNT ON
    SET ANSI_WARNINGS OFF 
	
    DECLARE @v_process_name VARCHAR(100) ,
        @v_last_processed_event_id BIGINT ,
        @v_max_event_id BIGINT ,
        @v_process_start_datetime DATETIME ,
        @v_process_end_datetime DATETIME ,
        @v_data_datetime DATETIME ,
        @v_rows_processed BIGINT ,
        @v_user_message VARCHAR(8000) ,
        @v_error INT ,
        @v_error_severity INT ,
        @v_error_state INT ,
        @v_object_name VARCHAR(50) ,
        @v_work_to_do BIT = 0 ,
        @v_batch_key INT ,
		@v_source_key INT,
		@v_current_accounting_period INT,
		@v_last_run_accounting_period INT

    SET @v_error = 0
    SET @v_process_name = OBJECT_SCHEMA_NAME(@@PROCID) + '.'
        + OBJECT_NAME(@@PROCID)
    SET @v_rows_processed = 0
    SET @v_process_start_datetime = CURRENT_TIMESTAMP

    SELECT  @v_work_to_do = work_to_do ,
            @v_data_datetime = data_datetime
    FROM    etl.dbo.check_dependencies(@v_process_name, @ps_source_name)

    EXEC etl.dbo.get_batch_key @v_process_name, @ps_source_name,
        @ps_batch_key = @v_batch_key OUTPUT	
        
	IF @pi_accounting_period_key IS NULL OR @pi_accounting_period_key = 0
	BEGIN
		-- SELECT @pi_accounting_period_key = dbo.get_accounting_period_key_from_date(GETDATE())
		DECLARE @vs_current_ap_query NVARCHAR(MAX) = 'SELECT @x = accounting_period_key     
													  FROM Insight.dbo.accounting_periods
													  WHERE is_current_' + @ps_source_name + '_period = 1'
		
		EXEC sp_executesql @vs_current_ap_query, N'@x int out', @pi_accounting_period_key OUT						
		
	END         
	
	-- Only run earnings for period before the current period
	SET @pi_accounting_period_key = @pi_accounting_period_key - 1
	
	SELECT @v_last_run_accounting_period = ISNULL(max_processed_event_id, 0)
	FROM etl.dbo.etl_controller
	WHERE process_name = @v_process_name
	
    -- Evaluate if the proc should run	
	-- Accounting period to run earnings for should be last run accounting period + 1
    IF ( @v_work_to_do = 1 AND @pi_accounting_period_key = (@v_last_run_accounting_period+1)) 
    --IF ( 1 = 1 AND @pi_accounting_period_key = (@v_last_run_accounting_period+1)) 
        BEGIN
	

            BEGIN TRY 

                BEGIN TRANSACTION 		
				
                DECLARE @vn_max_key INT ,
                    @vn_source_key INT 

                SELECT  @vn_source_key = source_key
                FROM    INSIGHT..sources
                WHERE   source_name = @ps_source_name;

				DECLARE @dt_insert_datetime DATETIME = GETDATE()
				DECLARE @int_accounting_period_start_day_key INT
				DECLARE @int_max_accounting_period_start_day_key INT
				DECLARE @dt_accounting_period_end_date DATETIME
				
				SELECT @int_accounting_period_start_day_key = day_key			
				FROM Insight.dbo.day				
				WHERE is_accounting_period_start = 1		
				AND accounting_period_key = @pi_accounting_period_key
				
				SELECT @int_max_accounting_period_start_day_key = MAX([accounting_period_start_day_key])
				FROM Insight.dbo.earning_activity_monthly
				
				SELECT @dt_accounting_period_end_date = sql_date			
				FROM Insight.dbo.day				
				WHERE is_accounting_period_end = 1		
				AND accounting_period_key = @pi_accounting_period_key
				
				-- UPDATE MODIFIED DATES
				UPDATE e
					SET e.modified_datetime = @dt_insert_datetime
				FROM Insight.dbo.earning_activity_monthly e
					INNER JOIN Insight.dbo.day d
						ON e.accounting_period_start_day_key = d.day_key
				WHERE d.accounting_period_key >= @pi_accounting_period_key - 1
				AND e.modified_datetime IS NULL
				

				-- START REVERSALS OF PREVIOUS PERIOD
				
				INSERT INTO Insight.dbo.earning_activity_monthly (
					[accounting_period_start_day_key],
					[policy_key],
					[policy_mapping_key],
					[policy_section_key],
					[policy_section_mapping_key],
					[policy_section_detail_key],
					[policy_section_detail_mapping_key],
					[business_type_key],
					policy_form_mapping_key,
					[iso_currency_key],
					[uepr],
					gross_written_premium_ORIG_earned,
					gross_written_premium_ORIG_unearned,
					total_deductions_ORIG_incurred	,
					total_deductions_ORIG_deferred	,
					net_written_premium_ORIG_earned	,
					net_written_premium_ORIG_unearned,
					gross_written_premium_USD_earned,
					gross_written_premium_USD_unearned,
					total_deductions_USD_incurred	,
					total_deductions_USD_deferred	,
					net_written_premium_USD_earned	,
					net_written_premium_USD_unearned,
					is_original	,
					is_reversal	,
					[insert_datetime],
					[source_key])
				SELECT @int_accounting_period_start_day_key,
					[policy_key] ,
					[policy_mapping_key],
					[policy_section_key],
					[policy_section_mapping_key],
					[policy_section_detail_key],
					[policy_section_detail_mapping_key],
					[business_type_key],
					[policy_form_mapping_key],
					[iso_currency_key],
					[uepr],
					gross_written_premium_ORIG_earned * -1,
					gross_written_premium_ORIG_unearned * -1,
					total_deductions_ORIG_incurred * -1,
					total_deductions_ORIG_deferred * -1,
					net_written_premium_ORIG_earned * -1,
					net_written_premium_ORIG_unearned * -1,
					gross_written_premium_USD_earned * -1,
					gross_written_premium_USD_unearned * -1,
					total_deductions_USD_incurred * -1,
					total_deductions_USD_deferred * -1,	
					net_written_premium_USD_earned * -1,
					net_written_premium_USD_unearned * -1,
					0 AS is_original	,
					1 AS is_reversal	,
					@dt_insert_datetime AS [insert_datetime],
					[source_key]
				  FROM Insight.dbo.earning_activity_monthly e
					INNER JOIN Insight.dbo.day d
						ON e.accounting_period_start_day_key = d.day_key
				  WHERE (d.accounting_period_key = @pi_accounting_period_key - 1
						AND @int_accounting_period_start_day_key != @int_max_accounting_period_start_day_key
						AND e.source_key = @vn_source_key
						AND e.is_original = 1)
					OR (d.accounting_period_key = @pi_accounting_period_key
						AND e.source_key = @vn_source_key
						AND e.is_original = 1)
				
				-- END REVERSALS OF PREVIOUS PERIOD

                SELECT  @vn_max_key = ISNULL(MAX(policy_key), 0)
                FROM    dbo.policies;
        
				DECLARE @rowcounts TABLE
				(
					mergeAction nvarchar(10)
				);

				DECLARE @insertCount int , 
					@updateCount int , 
					@deleteCount int;
								
				-- CTE START
				
				;WITH totals AS (

					SELECT iso_currency_key
						, @int_accounting_period_start_day_key AS accounting_period_start_day_key
						, business_type_key
						, policy_form_mapping_key
						, policy_key
						, policy_mapping_key		
						, policy_section_key
						, policy_section_mapping_key
						, policy_section_detail_key
						, policy_section_detail_mapping_key
						, earnings_start_date
						, earnings_end_date		
						, uepr
						, currency_mapping_key
						, SUM(ISNULL([PREMIUM],0)) premium_ORIG		
						, SUM((ISNULL([TAX],0) + ISNULL([BROKERAGE],0) + ISNULL([COMMISSION],0) + ISNULL([MISCELLANEOUS],0))) DAC_ORIG
						, SUM(ISNULL([PREMIUM],0)/exchange_rate) premium_USD
						, SUM((ISNULL([TAX],0) + ISNULL([BROKERAGE],0) + ISNULL([COMMISSION],0) + ISNULL([MISCELLANEOUS],0))/exchange_rate) DAC_USD
						, SUM((ISNULL([PREMIUM],0) + ISNULL([TAX],0) + ISNULL([BROKERAGE],0) + ISNULL([COMMISSION],0) + ISNULL([MISCELLANEOUS],0))/exchange_rate) net_premium_USD		
						, source_key
					FROM 
					(SELECT p.policy_reference
						, p.inception_date
						, p.expiry_date
						, c.iso_currency_key
						, ds.day_key accounting_period_start_day_key
						, p.form_mapping_key AS policy_form_mapping_key
						, p.business_type_key
						, p.policy_key
						, t.policy_mapping_key
						, ps.policy_section_key
						, t.policy_section_mapping_key
						, t.policy_section_detail_key
						, t.policy_section_detail_mapping_key
						, t.earnings_start_date
						, t.earnings_end_date
						, CASE
							WHEN UPPER(bt.business_type_name) = 'ASSUMED'
								THEN 
									dbo.get_risk_attaching_uepr (DATEDIFF(d, t.earnings_start_date, t.earnings_end_date) + 1,  DATEDIFF(d, t.earnings_start_date, @dt_accounting_period_end_date) + 1)
							WHEN UPPER(bt.business_type_name) = 'DIRECT' AND DATEDIFF(d, t.earnings_start_date, t.earnings_end_date) = 0
								THEN 
									dbo.get_nonrisk_attaching_uepr (1,  DATEDIFF(d, t.earnings_start_date, @dt_accounting_period_end_date) + 1)
							WHEN UPPER(bt.business_type_name) = 'DIRECT'
								THEN
									dbo.get_nonrisk_attaching_uepr (DATEDIFF(d, t.earnings_start_date, t.earnings_end_date),  DATEDIFF(d, t.earnings_start_date, @dt_accounting_period_end_date) + 1)
						   END AS UEPR
						, t.currency_mapping_key
						, t.exchange_rate
						, t.transaction_amount
						, t.transaction_amount/t.exchange_rate transaction_amount_USD
						, tt.transaction_type_group
						, t.is_original
						, t.is_reversal
						, t.insert_batch_key
						, t.source_key
					FROM mapping.openbox_underwriting_transactions t
						INNER JOIN mapping.policies p
							ON p.policy_mapping_key = t.policy_mapping_key
						INNER JOIN mapping.transaction_types tt
							ON t.transaction_type_mapping_key = tt.transaction_type_mapping_key									
						INNER JOIN mapping.currencies c
							ON t.currency_mapping_key = c.currency_mapping_key
						INNER JOIN dbo.business_types bt
							ON p.business_type_key = bt.business_type_key
						INNER JOIN Insight.mapping.policy_statuses polstat
							ON p.policy_status_mapping_key = polstat.policy_status_mapping_key
						INNER JOIN [mapping].policy_sections ps
							ON t.policy_section_mapping_key = ps.policy_section_mapping_key			
						INNER JOIN [mapping].[section_statuses] s
							ON ps.section_status_mapping_key = s.section_status_mapping_key	
						INNER JOIN Insight.dbo.day ds
							ON t.accounting_period_key = ds.accounting_period_key
							AND ds.is_accounting_period_start = 1						
					WHERE 1 = 1
					AND t.insert_batch_key != 4
					AND NOT (t.insert_batch_key = 8 AND t.is_reversal = 1)
					AND t.accounting_period_key <= @pi_accounting_period_key
					AND s.section_status_name IN ('Cancelled','Current','Endorsement Data Entry','Written')
					AND polstat.status_name IN  ('Booked','Cancelled','Endorsement Data Entry','Expired','Renewed','Written')
					--AND p.policy_reference = 'P00007X10A'
					AND t.source_key = @vn_source_key
					) as s
					PIVOT
					(SUM (transaction_amount) FOR transaction_type_group IN ([PREMIUM], [TAX], [BROKERAGE], [COMMISSION], [MISCELLANEOUS])) AS t

					GROUP BY policy_reference
							, iso_currency_key
							, accounting_period_start_day_key
							, policy_form_mapping_key
							, business_type_key
							, policy_key
							, policy_mapping_key		
							, policy_section_key
							, policy_section_mapping_key
							, policy_section_detail_key
							, policy_section_detail_mapping_key
							, earnings_start_date
							, earnings_end_date				
							, uepr
							, currency_mapping_key	
							, source_key) 				
				-- CTE END
				
				INSERT INTO [dbo].[earning_activity_monthly]
					(accounting_period_start_day_key,
					[policy_key],
					[policy_mapping_key],
					[policy_section_key],
					[policy_section_mapping_key],
					[policy_section_detail_key],
					[policy_section_detail_mapping_key],
					[business_type_key],
					policy_form_mapping_key,
					[iso_currency_key],
					[uepr],
					gross_written_premium_ORIG_earned,
					gross_written_premium_ORIG_unearned,
					total_deductions_ORIG_incurred	,
					total_deductions_ORIG_deferred	,
					net_written_premium_ORIG_earned	,
					net_written_premium_ORIG_unearned,
					gross_written_premium_USD_earned,
					gross_written_premium_USD_unearned,
					total_deductions_USD_incurred	,
					total_deductions_USD_deferred	,
					net_written_premium_USD_earned	,
					net_written_premium_USD_unearned,
					is_original	,
					is_reversal	,
					[insert_datetime],
					[source_key])
					
					SELECT accounting_period_start_day_key,
						[policy_key] ,
						[policy_mapping_key],
						[policy_section_key],
						[policy_section_mapping_key],
						[policy_section_detail_key],
						[policy_section_detail_mapping_key],
						ISNULL([business_type_key], -2) AS [business_type_key],
						ISNULL([policy_form_mapping_key], -2) AS [policy_form_mapping_key],
						ISNULL([iso_currency_key], -2) AS [iso_currency_key],
						[uepr],
						premium_ORIG * (1-uepr) AS gross_written_premium_ORIG_earned,
						premium_ORIG * uepr AS gross_written_premium_ORIG_unearned,
						DAC_ORIG * (1-uepr) AS total_deductions_ORIG_incurred,
						DAC_ORIG * uepr AS total_deductions_ORIG_deferred,		
						(premium_ORIG * (1-uepr)) -  (DAC_ORIG * (1-uepr)) AS net_written_premium_ORIG_earned	,
						(premium_ORIG * (uepr)) -  (DAC_ORIG * (uepr)) AS net_written_premium_ORIG_unearned,
						premium_USD * (1-uepr) AS gross_written_premium_USD_earned,
						premium_USD * uepr AS gross_written_premium_USD_unearned,
						DAC_USD * (1-uepr) AS total_deductions_USD_incurred,
						DAC_USD * uepr AS total_deductions_USD_deferred,		
						(premium_USD * (1-uepr)) -  (DAC_USD * (1-uepr)) AS net_written_premium_USD_earned	,
						(premium_USD * (uepr)) -  (DAC_USD * (uepr)) AS net_written_premium_USD_unearned,
						1 AS is_original	,
						0 AS is_reversal	,
						@dt_insert_datetime AS [insert_datetime],
						@vn_source_key AS [source_key]
					FROM totals

						
		/*Gather info for etl_controller*/
			
				SELECT  @v_rows_processed = @insertcount + @updatecount + @deletecount

                SET @v_last_processed_event_id = SCOPE_IDENTITY()
                SET @v_process_end_datetime = CURRENT_TIMESTAMP
                SELECT  @v_max_event_id = ISNULL(@pi_accounting_period_key,
                                                 @v_max_event_id)
                                                

		/*Update etl_controller:*/
                       
                EXEC etl.dbo.update_etl_controller @ps_process_name = @v_process_name,
                    @pn_rows_processed = @v_rows_processed,
                    @pdt_data_datetime = @v_data_datetime,
                    @pdt_process_start_datetime = @v_process_start_datetime,
                    @pdt_process_end_datetime = @v_process_end_datetime,
                    @pn_error_number = @v_error, @ps_comment = NULL,
                    @pn_max_processed_event_id = @v_max_event_id,
                    @ps_parameter = @ps_source_name										
							

                COMMIT TRANSACTION 

            END TRY

            BEGIN CATCH
        
                IF @@TRANCOUNT > 0 
                    BEGIN
                        ROLLBACK TRANSACTION;
                    END

                SET @v_process_end_datetime = CURRENT_TIMESTAMP

                SET @v_user_message = 'Error: Loading dbo.earning_activity_monthly between '
                    + CAST(@v_last_processed_event_id + 1 AS VARCHAR)
                    + ' and ' + CAST(@v_max_event_id AS VARCHAR) + '.'

		--/*Update etl_controller:*/

                EXEC etl.dbo.update_etl_controller @ps_process_name = @v_process_name,
                    @pn_rows_processed = @v_rows_processed,
                    @pdt_process_start_datetime = @v_process_start_datetime,
                    @pdt_data_datetime = @v_data_datetime,
                    @pdt_process_end_datetime = @v_process_end_datetime,
                    @pn_error_number = @v_error, @ps_comment = @v_user_message,
                    @pn_max_processed_event_id = @v_max_event_id,
                    @ps_parameter = @ps_source_name	
            
		--/*Log error in error_log table */

                EXEC etl.dbo.insert_error_log @process_name = @v_process_name,
                    @object_name = @v_object_name,
                    @user_message = @v_user_message, @status = 0,
                    @remedy = 'Contact EDW team'

		--/* Log failed batch group to ETL.dbo.etl_group_batches */
                EXEC ETL.dbo.etl_batch_close @ps_process_name = @v_process_name,
                    @ps_group_name = 'underwriting_fact_load', 
					@ps_batch_group_name = 'INSIGHT', 
					@ps_parameter = @ps_source_name
			
		--/*Raise error to SQL Agent*/

                SET @v_user_message = ERROR_MESSAGE();
                SET @v_error_severity = ERROR_SEVERITY();
                SET @v_error_state = ERROR_STATE();

                RAISERROR ( @v_user_message, @v_error_severity, @v_error_state )

            END CATCH

        END
	

