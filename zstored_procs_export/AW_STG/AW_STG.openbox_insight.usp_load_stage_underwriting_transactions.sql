-- Database: AW_STG
-- Schema: openbox_insight
-- Procedure: usp_load_stage_underwriting_transactions


CREATE PROCEDURE [openbox_insight].[usp_load_stage_underwriting_transactions]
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
    FROM    ETL.dbo.check_dependencies(@v_process_name, 'OPENBOX')

    EXEC ETL.dbo.get_batch_key @v_process_name, 'OPENBOX',
        @ps_batch_key = @v_batch_key OUTPUT

    BEGIN TRY 

        BEGIN TRANSACTION 
		
        TRUNCATE TABLE openbox_insight.stage_underwriting_transactions
		
        INSERT  INTO openbox_insight.stage_underwriting_transactions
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
                  country_key ,
                  accounting_period_key ,
                  transaction_day_key ,
                  start_datetime ,
                  earnings_start_date ,
                  earnings_end_date ,
                  hash_value 
                )
                SELECT  t.source_key ,
                        psd.policy_key ,
                        psd.policy_mapping_key ,
                        psd.policy_section_key ,
                        psd.policy_section_mapping_key ,
                        psd.policy_section_detail_key ,
                        psd.policy_section_detail_mapping_key ,
                        t.lPolicyLiabilityKey AS external_transaction_key ,
                        ISNULL(t.lPolicyLiabilityDeductionKey, 0) AS external_transaction_deduction_key ,
                        ISNULL(tt_1.transaction_type_mapping_key,
                               tt_2.transaction_type_mapping_key) AS transaction_type_mapping_key ,
                        ( CASE ISNULL(t.bAddition, -1)
                            WHEN -1 THEN 1
                            ELSE -1
                          END )
                        * ( CASE WHEN tt_1.transaction_type_mapping_key IS NOT NULL
                                 THEN ISNULL(t.dVersionGrossPremiumShareS,
                                             t.dVersionGrossPremiumShareW)
                                      * ( risk_split_percentage * 0.01 )
                                 WHEN tt_2.transaction_type_mapping_key IS NOT NULL
                                      AND psd.actual_signed_line_percentage IS NOT NULL
                                 THEN t.dDeductionAmountS
                                      * ( risk_split_percentage * 0.01 )
                                 WHEN tt_2.transaction_type_mapping_key IS NOT NULL
                                      AND psd.actual_signed_line_percentage IS NULL
                                 THEN t.dDeductionAmountW
                                      * ( risk_split_percentage * 0.01 )
                            END ) AS transaction_amount ,
                        psd.actual_signed_line_percentage ,
                        psd.estimated_signed_line_percentage ,
                        t.dLiabilityPremiumROE AS exchange_rate ,
                        c.currency_mapping_key ,
                        rc.risk_code_mapping_key ,
                        t.dSplitPC AS risk_code_split_percentage ,
                        t.lCountryKey ,
                        NULL ,--d.accounting_period_key ,
                        NULL ,--d.new_transaction_day_key ,
                        GETDATE() AS start_datetime ,
                        dtPeriodFrom AS earnings_start_date ,
                        ISNULL(dtCancel, dtPeriodTo) AS earnings_end_date ,
                        0
                FROM    openbox_insight.raw_underwriting_transaction t --CROSS APPLY dbo.get_transaction_date(GETDATE(),dtperiodfrom) AS d
                        LEFT JOIN Insight.mapping.risk_codes rc ON t.lTypeOfRCCKey = rc.external_key
                                                              AND t.source_key = rc.source_key
                        INNER JOIN Insight.mapping.currencies c ON t.lLiabilityPremiumCcyKey = c.external_key
                                                              AND t.source_key = c.source_key
															  AND c.modify_datetime IS NULL
                        INNER JOIN Insight.mapping.policy_section_details psd ON t.source_key = psd.source_key
                                                              AND t.lPolicySectionKey = psd.external_key
                                                              AND rc.risk_code_mapping_key = psd.risk_code_mapping_key
                                                              AND end_day_key IS NULL
                        LEFT JOIN Insight.mapping.transaction_types tt_1 ON tt_1.external_key = 1
                                                              AND tt_1.external_group = 'premiums'
                                                              AND t.lTypeOfDeductionKey IS NULL
                                                              AND t.source_key = tt_1.source_key
                        LEFT JOIN Insight.mapping.transaction_types tt_2 ON tt_2.external_key = t.lTypeOfDeductionKey
                                                              AND tt_2.external_group = 'deductions'
                                                              AND t.lTypeOfDeductionKey IS NOT NULL
                                                              AND t.source_key = tt_2.source_key
                WHERE   NOT ( psd.policy_section_detail_reference LIKE 'P15165G16A%'
                              AND c.currency_code = 'CSK'
                            )															      

        UPDATE  t
        SET     accounting_period_key = d.accounting_period_key ,
                transaction_day_key = d.new_transaction_day_key
        FROM    openbox_insight.stage_underwriting_transactions t
                CROSS APPLY dbo.get_transaction_date(GETDATE(),
                                                     earnings_start_date) AS d

        UPDATE  openbox_insight.stage_underwriting_transactions
        SET     hash_value = SUBSTRING(master.dbo.fn_varbintohexstr(HASHBYTES('SHA1',
                                                              ( CAST(ISNULL(policy_section_detail_mapping_key,
                                                              0) AS VARCHAR(30))
                                                              + CAST(ISNULL(transaction_type_mapping_key,
                                                              0) AS VARCHAR(30))
                                                              + CAST(ISNULL(transaction_amount,
                                                              0) AS VARCHAR(30))
                                                              + CAST(ISNULL(exchange_rate,
                                                              0) AS VARCHAR(30))
                                                              + CAST(ISNULL(currency_mapping_key,
                                                              0) AS VARCHAR(30)) ))),
                                       3, 32) 
															
		/*Gather info for etl_controller*/
			
        SET @v_rows_processed = ROWCOUNT_BIG()
        SET @v_last_processed_event_id = SCOPE_IDENTITY()
        SET @v_process_end_datetime = CURRENT_TIMESTAMP
        SELECT  @v_max_event_id = ISNULL(@v_last_processed_event_id,
                                         @v_max_event_id)                                   

		/*Update etl_controller:*/
                       
        EXEC ETL.dbo.update_etl_controller @ps_process_name = @v_process_name,
            @pn_rows_processed = @v_rows_processed,
            @pdt_data_datetime = @v_data_datetime,
            @pdt_process_start_datetime = @v_process_start_datetime,
            @pdt_process_end_datetime = @v_process_end_datetime,
            @pn_error_number = @v_error, @ps_comment = NULL,
            @pn_max_processed_event_id = @v_max_event_id,
            @ps_parameter = 'OPENBOX'										
						
        COMMIT TRANSACTION 

    END TRY

    BEGIN CATCH
        
        IF @@TRANCOUNT > 0
            BEGIN
                ROLLBACK TRANSACTION;
            END

        SET @v_process_end_datetime = CURRENT_TIMESTAMP

        SET @v_user_message = 'Error: Loading openbox_insight.stage_underwriting_transactions between '
            + CAST(@v_last_processed_event_id + 1 AS VARCHAR) + ' and '
            + CAST(@v_max_event_id AS VARCHAR) + '.'

		/*Update etl_controller:*/

        EXEC ETL.dbo.update_etl_controller @ps_process_name = @v_process_name,
            @pn_rows_processed = @v_rows_processed,
            @pdt_process_start_datetime = @v_process_start_datetime,
            @pdt_data_datetime = @v_data_datetime,
            @pdt_process_end_datetime = @v_process_end_datetime,
            @pn_error_number = @v_error, @ps_comment = @v_user_message,
            @pn_max_processed_event_id = @v_max_event_id,
            @ps_parameter = 'OPENBOX'				
            
		/*Log error in error_log table */

        EXEC ETL.dbo.insert_error_log @process_name = @v_process_name,
            @object_name = @v_object_name, @user_message = @v_user_message,
            @status = 0, @remedy = 'Contact EDW team'

		/*Raise error to SQL Agent*/

        SET @v_user_message = ERROR_MESSAGE();
        SET @v_error_severity = ERROR_SEVERITY();
        SET @v_error_state = ERROR_STATE();

        RAISERROR ( @v_user_message, @v_error_severity, @v_error_state )

    END CATCH	

