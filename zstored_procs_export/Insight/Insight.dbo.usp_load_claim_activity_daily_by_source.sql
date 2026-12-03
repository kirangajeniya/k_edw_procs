-- Database: Insight
-- Schema: dbo
-- Procedure: usp_load_claim_activity_daily_by_source


CREATE PROCEDURE dbo.usp_load_claim_activity_daily_by_source
    (
      @ps_source_name VARCHAR(10)
    )
AS

 /*****************************************************************************
	**		Name:	dbo.usp_load_claim_activity_daily_by_source
	**		Desc:	This procedure loads the dbo.claim_activity_daily table
	**          in the Insight database.
	**
	**		Tables:  
	**			dbo.claim_activity_daily - the table being loaded.
  **
	**
	**		Date:		    Author:			       Description:
	**		----------	-----------------  ---------------------------------------
	**		?	          ?                  Initial version.
	**		06/19/2014	Robert Mc Gonigle  Putting accounting_period_key and adjusted_accounting_period_key
	**                                   in, taking adjusted_transaction_day_key out.
	**                                   Kanban #1079. AccuRev 734. INC0158496, CCB #3655.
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
        @v_source_key INT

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

    IF ( @v_work_to_do = 1 )
        BEGIN
	

            BEGIN TRY 

                BEGIN TRANSACTION 		
				
                DECLARE @vn_max_key INT ,
                    @vn_source_key INT 

                SELECT  @vn_source_key = source_key
                FROM    INSIGHT..sources
                WHERE   source_name = 'openbox';
        
                DECLARE @rowcounts TABLE
                    (
                      mergeAction NVARCHAR(10)
                    );

                DECLARE @insertCount INT ,
                    @updateCount INT ,
                    @deleteCount INT;

                MERGE dbo.claim_activity_daily AS dest
                USING
                    ( SELECT    claim_transaction_key ,
                                ct.claim_key ,
                                ct.claim_mapping_key ,
                                etl.dbo.get_day_key(ap.accounting_period_start_date) AS transaction_day_key ,
                                ct.accounting_period_key ,
                                ct.adjusted_accounting_period_key ,
                                c.policy_key ,
                                c.policy_mapping_key ,
                                c.policy_section_key ,
                                c.policy_section_mapping_key ,
                                c.policy_section_detail_key ,
                                c.policy_section_detail_mapping_key ,
                                ct.source_key ,
                                account_year ,
                                movement_date ,
                                transaction_type_mapping_key ,
                                is_external ,
                                pt.claim_payment_type_mapping_key ,
                                settlement_exchange_rate ,
                                sett_c.iso_currency_key AS settlement_iso_currency_key ,
                                original_exchange_rate ,
                                orig_c.iso_currency_key AS original_iso_currency_key ,
                                reserve_in_original_currency ,
                                reserve_ac_in_original_currency ,
                                reserve_lae_in_original_currency ,
                                reserve_lae_fgu_in_original_currency ,
                                reserve_exchange_rate ,
                                resr_c.iso_currency_key AS reserve_iso_currency_key ,
                                reserve_in_settlement_currency ,
                                indemnity_in_original_currency ,
                                indemnity_fgu_in_original_currency ,
                                expense_in_original_currency ,
                                expense_fgu_in_original_currency ,
                                awac_expense_in_original_currency ,
                                recovery_amount_in_original_currency ,
                                reinstatement_premium_in_original_currency ,
                                brokerage_in_original_currency ,
                                tax_in_original_currency ,
                                incurred_in_original_currency ,
                                outstanding_losses_in_original_currency ,
                                outstanding_losses_in_USD ,
                                paid_in_settlement_currency ,
                                paid_in_original_currency ,
                                paid_in_USD ,
                                ct.start_day_key ,
                                ct.end_day_key ,
                                ct.insert_datetime ,
                                ct.modify_datetime ,
                                ct.insert_batch_key ,
                                ct.modify_batch_key ,
                                ct.start_datetime ,
                                ISNULL(ct.end_datetime,
                                       CONVERT(DATETIME, '9999-12-31')) AS end_datetime ,
                                reversal_of ,
                                reversal_date ,
                                is_original ,
                                is_reversal
                      FROM      insight.mapping.claim_transactions ct
                                INNER JOIN insight.mapping.claims c ON c.claim_mapping_key = ct.claim_mapping_key
                                INNER JOIN insight.mapping.claim_payment_types pt ON ct.payment_transaction_key = pt.external_key
                                                              AND pt.source_key = 1
                                INNER JOIN insight.dbo.accounting_periods ap ON ap.accounting_period_key = ct.accounting_period_key
                                INNER JOIN insight.mapping.currencies orig_c ON orig_c.currency_mapping_key = ct.original_currency_mapping_key
                                INNER JOIN insight.mapping.currencies sett_c ON sett_c.currency_mapping_key = ct.settlement_currency_mapping_key
                                INNER JOIN insight.mapping.currencies resr_c ON resr_c.currency_mapping_key = ct.reserve_currency_mapping_key
                      WHERE     ct.source_key = @vn_source_key
                    ) AS src
                ON dest.claim_transaction_key = src.claim_transaction_key
                WHEN MATCHED THEN
                    UPDATE SET claim_transaction_key = src.claim_transaction_key ,
                              claim_key = src.claim_key ,
                              claim_mapping_key = src.claim_mapping_key ,
                              transaction_day_key = src.transaction_day_key ,
                              accounting_period_key = src.accounting_period_key ,
                              adjusted_accounting_period_key = src.adjusted_accounting_period_key ,
                              policy_key = src.policy_key ,
                              policy_mapping_key = src.policy_mapping_key ,
                              policy_section_key = src.policy_section_key ,
                              policy_section_mapping_key = src.policy_section_mapping_key ,
                              policy_section_detail_key = src.policy_section_detail_key ,
                              policy_section_detail_mapping_key = src.policy_section_detail_mapping_key ,
                              source_key = src.source_key ,
                              account_year = src.account_year ,
                              movement_date = src.movement_date ,
                              transaction_type_mapping_key = src.transaction_type_mapping_key ,
                              is_external = src.is_external ,
                              claim_payment_type_mapping_key = src.claim_payment_type_mapping_key ,
                              settlement_exchange_rate = src.settlement_exchange_rate ,
                              settlement_iso_currency_key = src.settlement_iso_currency_key ,
                              original_exchange_rate = src.original_exchange_rate ,
                              original_iso_currency_key = src.original_iso_currency_key ,
                              reserve_in_original_currency = src.reserve_in_original_currency ,
                              reserve_ac_in_original_currency = src.reserve_ac_in_original_currency ,
                              reserve_lae_in_original_currency = src.reserve_lae_in_original_currency ,
                              reserve_lae_fgu_in_original_currency = src.reserve_lae_fgu_in_original_currency ,
                              reserve_exchange_rate = src.reserve_exchange_rate ,
                              reserve_iso_currency_key = src.reserve_iso_currency_key ,
                              reserve_in_settlement_currency = src.reserve_in_settlement_currency ,
                              indemnity_in_original_currency = src.indemnity_in_original_currency ,
                              indemnity_fgu_in_original_currency = src.indemnity_fgu_in_original_currency ,
                              expense_in_original_currency = src.expense_in_original_currency ,
                              expense_fgu_in_original_currency = src.expense_fgu_in_original_currency ,
                              awac_expense_in_original_currency = src.awac_expense_in_original_currency ,
                              recovery_amount_in_original_currency = src.recovery_amount_in_original_currency ,
                              reinstatement_premium_in_original_currency = src.reinstatement_premium_in_original_currency ,
                              brokerage_in_original_currency = src.brokerage_in_original_currency ,
                              tax_in_original_currency = src.tax_in_original_currency ,
                              incurred_in_original_currency = src.incurred_in_original_currency ,
                              outstanding_losses_in_original_currency = src.outstanding_losses_in_original_currency ,
                              outstanding_losses_in_USD = src.outstanding_losses_in_USD ,
                              paid_in_settlement_currency = src.paid_in_settlement_currency ,
                              paid_in_original_currency = src.paid_in_original_currency ,
                              paid_in_USD = src.paid_in_USD ,
                              start_day_key = src.start_day_key ,
                              end_day_key = src.end_day_key ,
                              insert_datetime = src.insert_datetime ,
                              modify_datetime = src.modify_datetime ,
                              insert_batch_key = src.insert_batch_key ,
                              modify_batch_key = src.modify_batch_key ,
                              start_datetime = src.start_datetime ,
                              end_datetime = src.end_datetime ,
                              reversal_of = src.reversal_of ,
                              reversal_date = src.reversal_date ,
                              is_original = src.is_original ,
                              is_reversal = src.is_reversal
                WHEN NOT MATCHED BY TARGET THEN
                    INSERT ( claim_transaction_key ,
                             claim_key ,
                             claim_mapping_key ,
                             transaction_day_key ,
                             accounting_period_key ,
                             adjusted_accounting_period_key ,
                             policy_key ,
                             policy_mapping_key ,
                             policy_section_key ,
                             policy_section_mapping_key ,
                             policy_section_detail_key ,
                             policy_section_detail_mapping_key ,
                             source_key ,
                             account_year ,
                             movement_date ,
                             transaction_type_mapping_key ,
                             is_external ,
                             claim_payment_type_mapping_key ,
                             settlement_exchange_rate ,
                             settlement_iso_currency_key ,
                             original_exchange_rate ,
                             original_iso_currency_key ,
                             reserve_in_original_currency ,
                             reserve_ac_in_original_currency ,
                             reserve_lae_in_original_currency ,
                             reserve_lae_fgu_in_original_currency ,
                             reserve_exchange_rate ,
                             reserve_iso_currency_key ,
                             reserve_in_settlement_currency ,
                             indemnity_in_original_currency ,
                             indemnity_fgu_in_original_currency ,
                             expense_in_original_currency ,
                             expense_fgu_in_original_currency ,
                             awac_expense_in_original_currency ,
                             recovery_amount_in_original_currency ,
                             reinstatement_premium_in_original_currency ,
                             brokerage_in_original_currency ,
                             tax_in_original_currency ,
                             incurred_in_original_currency ,
                             outstanding_losses_in_original_currency ,
                             outstanding_losses_in_USD ,
                             paid_in_settlement_currency ,
                             paid_in_original_currency ,
                             paid_in_USD ,
                             start_day_key ,
                             end_day_key ,
                             insert_datetime ,
                             modify_datetime ,
                             insert_batch_key ,
                             modify_batch_key ,
                             start_datetime ,
                             end_datetime ,
                             reversal_of ,
                             reversal_date ,
                             is_original ,
                             is_reversal
                           )
                    VALUES ( src.claim_transaction_key ,
                             src.claim_key ,
                             src.claim_mapping_key ,
                             src.transaction_day_key ,
                             src.accounting_period_key ,
                             src.adjusted_accounting_period_key ,
                             src.policy_key ,
                             src.policy_mapping_key ,
                             src.policy_section_key ,
                             src.policy_section_mapping_key ,
                             src.policy_section_detail_key ,
                             src.policy_section_detail_mapping_key ,
                             src.source_key ,
                             src.account_year ,
                             src.movement_date ,
                             src.transaction_type_mapping_key ,
                             src.is_external ,
                             src.claim_payment_type_mapping_key ,
                             src.settlement_exchange_rate ,
                             src.settlement_iso_currency_key ,
                             src.original_exchange_rate ,
                             src.original_iso_currency_key ,
                             src.reserve_in_original_currency ,
                             src.reserve_ac_in_original_currency ,
                             src.reserve_lae_in_original_currency ,
                             src.reserve_lae_fgu_in_original_currency ,
                             src.reserve_exchange_rate ,
                             src.reserve_iso_currency_key ,
                             src.reserve_in_settlement_currency ,
                             src.indemnity_in_original_currency ,
                             src.indemnity_fgu_in_original_currency ,
                             src.expense_in_original_currency ,
                             src.expense_fgu_in_original_currency ,
                             src.awac_expense_in_original_currency ,
                             src.recovery_amount_in_original_currency ,
                             src.reinstatement_premium_in_original_currency ,
                             src.brokerage_in_original_currency ,
                             src.tax_in_original_currency ,
                             src.incurred_in_original_currency ,
                             src.outstanding_losses_in_original_currency ,
                             src.outstanding_losses_in_USD ,
                             src.paid_in_settlement_currency ,
                             src.paid_in_original_currency ,
                             src.paid_in_USD ,
                             src.start_day_key ,
                             src.end_day_key ,
                             src.insert_datetime ,
                             src.modify_datetime ,
                             src.insert_batch_key ,
                             src.modify_batch_key ,
                             src.start_datetime ,
                             src.end_datetime ,
                             src.reversal_of ,
                             src.reversal_date ,
                             src.is_original ,
                             src.is_reversal
                           )
                WHEN NOT MATCHED BY SOURCE THEN
                    DELETE
                OUTPUT
                    $action
                    INTO @rowcounts;

                SELECT  @insertcount = [INSERT] ,
                        @updatecount = [UPDATE] ,
                        @deletecount = [DELETE]
                FROM    ( SELECT    mergeAction ,
                                    1 rows
                          FROM      @rowcounts
                        ) p PIVOT
			( COUNT(rows) FOR mergeAction IN ( [INSERT], [UPDATE], [DELETE] ) ) as pvt; 

						
		/*Gather info for etl_controller*/
			
                SELECT  @v_rows_processed = @insertcount + @updatecount
                        + @deletecount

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
                    @ps_parameter = @ps_source_name										
							

                COMMIT TRANSACTION 

            END TRY

            BEGIN CATCH
        
                IF @@TRANCOUNT > 0
                    BEGIN
                        ROLLBACK TRANSACTION;
                    END

                SET @v_process_end_datetime = CURRENT_TIMESTAMP

                SET @v_user_message = 'Error: Loading dbo.claim_activity_daily between '
                    + CAST(@v_last_processed_event_id + 1 AS VARCHAR)
                    + ' and ' + CAST(@v_max_event_id AS VARCHAR) + '.'

		/*Update etl_controller:*/

                EXEC etl.dbo.update_etl_controller @ps_process_name = @v_process_name,
                    @pn_rows_processed = @v_rows_processed,
                    @pdt_process_start_datetime = @v_process_start_datetime,
                    @pdt_data_datetime = @v_data_datetime,
                    @pdt_process_end_datetime = @v_process_end_datetime,
                    @pn_error_number = @v_error, @ps_comment = @v_user_message,
                    @pn_max_processed_event_id = @v_max_event_id,
                    @ps_parameter = @ps_source_name	
            
		/*Log error in error_log table */

                EXEC etl.dbo.insert_error_log @process_name = @v_process_name,
                    @object_name = @v_object_name,
                    @user_message = @v_user_message, @status = 0,
                    @remedy = 'Contact EDW team'

		/* Log failed batch group to [ETL].[dbo].[etl_group_batches] */
                EXEC [ETL].[dbo].[etl_batch_close] @ps_process_name = @v_process_name,
                    @ps_group_name = NULL, @ps_batch_group_name = NULL,
                    @ps_parameter = @ps_source_name
			
		/*Raise error to SQL Agent*/

                SET @v_user_message = ERROR_MESSAGE();
                SET @v_error_severity = ERROR_SEVERITY();
                SET @v_error_state = ERROR_STATE();

                RAISERROR ( @v_user_message, @v_error_severity, @v_error_state )

            END CATCH

        END
	

