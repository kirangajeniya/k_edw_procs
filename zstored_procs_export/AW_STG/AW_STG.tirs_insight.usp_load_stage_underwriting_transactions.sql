-- Database: AW_STG
-- Schema: tirs_insight
-- Procedure: usp_load_stage_underwriting_transactions


CREATE PROCEDURE [tirs_insight].[usp_load_stage_underwriting_transactions]
AS 
    SET NOCOUNT ON
    SET ANSI_WARNINGS ON 
	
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
        @v_batch_key INT 

    SET @v_error = 0
    SET @v_process_name = OBJECT_SCHEMA_NAME(@@PROCID) + '.'
        + OBJECT_NAME(@@PROCID)
    SET @v_rows_processed = 0
    SET @v_process_start_datetime = CURRENT_TIMESTAMP

    SELECT  @v_work_to_do = work_to_do ,
            @v_data_datetime = data_datetime
    FROM    etl.dbo.check_dependencies(@v_process_name, 'TIRS')

    EXEC etl.dbo.get_batch_key @v_process_name, 'TIRS',
        @ps_batch_key = @v_batch_key OUTPUT

    BEGIN TRY 

        BEGIN TRANSACTION 
		
        TRUNCATE TABLE tirs_insight.stage_underwriting_transactions
		
        INSERT  INTO tirs_insight.stage_underwriting_transactions
                ( source_key ,
                  policy_key ,
                  policy_mapping_key ,
                  policy_section_key ,
                  policy_section_mapping_key ,
                  policy_section_detail_key ,
                  policy_section_detail_mapping_key ,
                  external_transaction_key ,
                  external_transaction_deduction_key ,
                  transaction_type_mapping_key ,
                  transaction_amount ,
                  actual_signed_line_percentage ,
                  estimated_signed_line_percentage ,
                  exchange_rate ,
                  currency_mapping_key ,
                  risk_code_mapping_key ,
                  risk_code_split_percentage ,
                  accounting_period_key ,
                  transaction_day_key ,
                  start_datetime ,
				  earnings_start_date,
				  earnings_end_date,
                  hash_value 
                )
                SELECT  t.source_key ,
                        p.policy_key ,
                        p.policy_mapping_key ,
                        0 AS policy_section_key ,
                        0 AS policy_section_mapping_key ,
                        0 AS policy_section_detail_key ,
                        0 AS policy_section_detail_mapping_key ,
                        t.byline_key AS external_transaction_key ,
                        t.transaction_type_key AS external_transaction_deduction_key ,
                        transaction_type_mapping_key ,
                        t.transaction_amount ,
                        t.estim_sign_ln_pct AS estimated_signed_line_percentage,
                        t.actual_sign_pct AS actual_signed_line_percentage,
                        t.xch_rt AS exchange_rate ,
                        c.currency_mapping_key ,
                        NULL AS risk_code_mapping_key ,
                        100 AS risk_code_split_percentage ,
                        ap.accounting_period_key ,
                        etl.dbo.get_day_key(create_dt) AS transaction_day_key,
                        create_dt AS start_datetime ,
						NULL AS earnings_start_date,
						NULL AS earnings_end_date,
                        SUBSTRING(master.dbo.fn_varbintohexstr(HASHBYTES('SHA1',
                                                              ( CAST(ISNULL(policy_mapping_key,
                                                              0) AS VARCHAR(30))
                                                              + CAST(ISNULL(transaction_type_mapping_key,
                                                              0) AS VARCHAR(30))
                                                              + CAST(ISNULL(transaction_amount,
                                                              0) AS VARCHAR(30))
                                                              + CAST(ISNULL(xch_rt,
                                                              0) AS VARCHAR(30))
                                                              + CAST(ISNULL(currency_mapping_key,
                                                              0) AS VARCHAR(30)) ))),
                                       3, 32)	AS hash_value
                        FROM    tirs_insight.raw_underwriting_transaction t
                                LEFT JOIN insight.mapping.policies p ON t.trty_key = p.external_key
                                                              AND t.und_yr = p.underwriting_year
                                                              AND t.source_key = p.source_key
                                                              AND p.end_day_key IS NULL 
                                INNER JOIN INSIGHT.mapping.currencies c ON t.curr_cd = c.currency_code
                                                              AND t.source_key = c.source_key
                        --INNER JOIN INSIGHT.mapping.policy_section_details psd ON t.source_key = psd.source_key
                        --                                      AND t.lpolicysectionkey = psd.external_key
                        --                                      AND rc.risk_code_mapping_key = psd.risk_code_mapping_key
															  --AND psd.currency_mapping_key = c.currency_mapping_key
                                                              --AND end_day_key IS NULL
                                LEFT JOIN INSIGHT.mapping.transaction_types tt ON t.transaction_type_key = tt.external_key
                                                              AND t.source_key = tt.source_key
								LEFT JOIN Insight.dbo.accounting_periods ap ON t.reg_dt = ap.accounting_period_start_date
											

															
		/*Gather info for etl_controller*/
			
        SET @v_rows_processed = ROWCOUNT_BIG()
        SET @v_last_processed_event_id = SCOPE_IDENTITY()
        SET @v_process_end_datetime = CURRENT_TIMESTAMP
        SELECT  @v_max_event_id = ISNULL(@v_last_processed_event_id,
                                         @v_max_event_id)                                   

		/*Update etl_controller:*/
                       
        EXEC etl.dbo.update_etl_controller @ps_process_name = @v_process_name,
            @pn_rows_processed = @v_rows_processed,
            @pdt_data_datetime = @v_data_datetime,
            @pdt_process_start_datetime = @v_process_start_datetime,
            @pdt_process_end_datetime = @v_process_end_datetime,
            @pn_error_number = @v_error, @ps_comment = NULL,
            @pn_max_processed_event_id = @v_max_event_id,
            @ps_parameter = 'TIRS'										
						
        COMMIT TRANSACTION 

    END TRY

    BEGIN CATCH
        
        IF @@TRANCOUNT > 0 
            BEGIN
                ROLLBACK TRANSACTION;
            END

        SET @v_process_end_datetime = CURRENT_TIMESTAMP

        SET @v_user_message = 'Error: Loading tirs_insight.stage_underwriting_transactions between '
            + CAST(@v_last_processed_event_id + 1 AS VARCHAR) + ' and '
            + CAST(@v_max_event_id AS VARCHAR) + '.'

		/*Update etl_controller:*/

        EXEC etl.dbo.update_etl_controller @ps_process_name = @v_process_name,
            @pn_rows_processed = @v_rows_processed,
            @pdt_process_start_datetime = @v_process_start_datetime,
            @pdt_data_datetime = @v_data_datetime,
            @pdt_process_end_datetime = @v_process_end_datetime,
            @pn_error_number = @v_error, @ps_comment = @v_user_message,
            @pn_max_processed_event_id = @v_max_event_id,
            @ps_parameter = 'TIRS'				
            
		/*Log error in error_log table */

        EXEC etl.dbo.insert_error_log @process_name = @v_process_name,
            @object_name = @v_object_name, @user_message = @v_user_message,
            @status = 0, @remedy = 'Contact EDW team'

		/*Raise error to SQL Agent*/

        SET @v_user_message = ERROR_MESSAGE();
        SET @v_error_severity = ERROR_SEVERITY();
        SET @v_error_state = ERROR_STATE();

        RAISERROR ( @v_user_message, @v_error_severity, @v_error_state )

    END CATCH	

