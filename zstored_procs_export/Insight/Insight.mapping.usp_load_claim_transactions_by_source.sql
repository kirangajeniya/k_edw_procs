-- Database: Insight
-- Schema: mapping
-- Procedure: usp_load_claim_transactions_by_source


CREATE PROCEDURE [mapping].[usp_load_claim_transactions_by_source]
    (
      @ps_source_name VARCHAR(10)
    )
AS /*****************************************************************************
	**		Name:	dbo.usp_load_claim_transactions_by_source
	**		Desc:	Loads the fact tables for claims
	**		Views:  
	**			AW_STG.dbo.claim_transaction
	**	 			Staged version of the claim transaction table
	**
	**		Date:		Author:			Description:
	**		----------	------------	---------------------------------------
	**		04/25/2012	Jeff Devine		Initial version
	**      05/02/2012  Jeff Devine     Updated to use new fields
	**
	**
	******************************************************************************/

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
        @v_object_name VARCHAR(50),
        @v_work_to_do BIT = 0 ,
        @v_batch_key INT 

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

    --IF ( @v_work_to_do = 1 ) 
        BEGIN
	
    BEGIN TRY 
	
        BEGIN TRANSACTION 
		
        DECLARE @vn_source_key INT 

        SELECT  @vn_source_key = source_key
        FROM    INSIGHT..sources
        WHERE   source_name = @ps_source_name;

        INSERT  INTO mapping.claim_transactions
                ( claim_key ,
                  source_key ,
                  external_key ,
                  claim_mapping_key ,
                  accounting_period_key ,
                  account_year ,
                  adjusted_accounting_period_key ,
                  movement_date ,
                  transaction_type_mapping_key ,
				  transaction_reference,
                  is_external ,
                  payment_transaction_key ,
                  payment_type ,
                  settlement_exchange_rate ,
                  settlement_currency_mapping_key ,
                  original_exchange_rate ,
                  original_currency_mapping_key ,
                  reserve_in_original_currency ,
                  reserve_ac_in_original_currency ,
                  reserve_lae_in_original_currency ,
                  reserve_lae_fgu_in_original_currency ,
                  reserve_exchange_rate ,
                  reserve_currency_mapping_key ,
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
                  hash_value,
				  insert_batch_key,
				  is_original
		        )
                SELECT  claim_key ,
                        source_key ,
                        external_key ,
                        claim_mapping_key ,
                        accounting_period_key ,
                        account_year ,
                        adjusted_accounting_period_key ,
                        movement_date ,
                        transaction_type_mapping_key ,
						transaction_reference,
                        is_external ,
                        payment_transaction_key ,
                        payment_type ,
                        settlement_exchange_rate ,
                        settlement_currency_mapping_key ,
                        original_exchange_rate ,
                        original_currency_mapping_key ,
                        reserve_in_original_currency ,
                        reserve_ac_in_original_currency ,
                        reserve_lae_in_original_currency ,
                        reserve_lae_fgu_in_original_currency ,
                        reserve_exchange_rate ,
                        reserve_currency_mapping_key ,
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
                        etl.dbo.get_day_key(GETDATE()) AS start_day_key ,
                        hash_value,
						insert_batch_key,
						is_original
                FROM    (
			MERGE mapping.claim_transactions dest
                USING 
                    ( SELECT    claim_key ,
                                source_key ,
                                external_key ,
                                claim_mapping_key ,
                                accounting_period_key ,
                                account_year ,
                                adjusted_accounting_period_key ,
                                movement_date ,
                                transaction_type_mapping_key ,
								transaction_reference,
                                is_external ,
                                payment_transaction_key ,
                                payment_type ,
                                settlement_exchange_rate ,
                                settlement_currency_mapping_key ,
                                original_exchange_rate ,
                                original_currency_mapping_key ,
                                reserve_in_original_currency ,
                                reserve_ac_in_original_currency ,
                                reserve_lae_in_original_currency ,
                                reserve_lae_fgu_in_original_currency ,
                                reserve_exchange_rate ,
                                reserve_currency_mapping_key ,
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
                                hash_value,
								@v_batch_key AS insert_batch_key,
								1 AS is_original
                      FROM      AW_STG.dbo.claim_transaction
                      WHERE     source_key = @vn_source_key
                      --AND external_key IN (402998, 402999)
                        --AND accounting_period_key = 294
                        --AND payment_type = 'Fee'
                    ) src
                ON ( dest.external_key = src.external_key
                     AND dest.source_key = src.source_key
                     AND dest.is_external = src.is_external
                   )
                WHEN NOT MATCHED 
                    THEN INSERT (
                                  claim_key ,
                                  source_key ,
                                  external_key ,
                                  claim_mapping_key ,
                                  accounting_period_key ,
                                  account_year ,
                                  adjusted_accounting_period_key ,
                                  movement_date ,
                                  transaction_type_mapping_key ,
								  transaction_reference,
                                  is_external ,
                                  payment_transaction_key ,
                                  payment_type ,
                                  settlement_exchange_rate ,
                                  settlement_currency_mapping_key ,
                                  original_exchange_rate ,
                                  original_currency_mapping_key ,
                                  reserve_in_original_currency ,
                                  reserve_ac_in_original_currency ,
                                  reserve_lae_in_original_currency ,
                                  reserve_lae_fgu_in_original_currency ,
                                  reserve_exchange_rate ,
                                  reserve_currency_mapping_key ,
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
                                  hash_value,
								  insert_batch_key,
								  is_original
			                    )
                         VALUES ( src.claim_key ,
                                  src.source_key ,
                                  src.external_key ,
                                  src.claim_mapping_key ,
                                  src.accounting_period_key ,
                                  src.account_year ,
                                  src.adjusted_accounting_period_key ,
                                  src.movement_date ,
                                  src.transaction_type_mapping_key ,
								  src.transaction_reference,
                                  src.is_external ,
                                  src.payment_transaction_key ,
                                  src.payment_type ,
                                  src.settlement_exchange_rate ,
                                  src.settlement_currency_mapping_key ,
                                  src.original_exchange_rate ,
                                  src.original_currency_mapping_key ,
                                  src.reserve_in_original_currency ,
                                  src.reserve_ac_in_original_currency ,
                                  src.reserve_lae_in_original_currency ,
                                  src.reserve_lae_fgu_in_original_currency ,
                                  src.reserve_exchange_rate ,
                                  src.reserve_currency_mapping_key ,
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
                                  etl.dbo.get_day_key(GETDATE()) ,
                                  src.hash_value,
								  src.insert_batch_key,
								  1 -- is_original
			                    )
                WHEN MATCHED AND dest.end_day_key IS NULL
        AND ( dest.hash_value <> src.hash_value )
        THEN 
  UPDATE  SET
            dest.end_day_key = etl.dbo.get_day_key(GETDATE()) ,
            dest.modify_datetime = GETDATE() ,
            dest.modify_batch_key = @v_batch_key
    WHEN NOT MATCHED BY SOURCE AND dest.modify_datetime is NULL AND dest.source_key = @vn_source_key
        THEN UPDATE
          SET       dest.end_day_key = etl.dbo.get_day_key(GETDATE()) ,
                    dest.modify_datetime = GETDATE() ,
                    dest.modify_batch_key = @v_batch_key
                OUTPUT
                    $Action Action_Out ,
                    INSERTED.claim_transaction_key ,
                    src.claim_key ,
                    src.source_key ,
                    src.external_key ,
                    src.claim_mapping_key ,
                    src.accounting_period_key ,
                    src.account_year ,
                    src.adjusted_accounting_period_key ,
                    src.movement_date ,
                    src.transaction_type_mapping_key ,
					src.transaction_reference,
                    src.is_external ,
                    src.payment_transaction_key ,
                    src.payment_type ,
                    src.settlement_exchange_rate ,
                    src.settlement_currency_mapping_key ,
                    src.original_exchange_rate ,
                    src.original_currency_mapping_key ,
                    src.reserve_in_original_currency ,
                    src.reserve_ac_in_original_currency ,
                    src.reserve_lae_in_original_currency ,
                    src.reserve_lae_fgu_in_original_currency ,
                    src.reserve_exchange_rate ,
                    src.reserve_currency_mapping_key ,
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
                    src.hash_value,
					src.insert_batch_key,
					1 AS is_original
			) AS MERGE_OUT
                WHERE   MERGE_OUT.Action_Out = 'UPDATE'; 
	        
	    /*Gather info for etl_controller*/
			
        SELECT  @v_rows_processed = COUNT(*)
        FROM    INSIGHT.mapping.claim_transactions (NOLOCK)
        WHERE   insert_datetime >= @v_process_start_datetime
        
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

        SET @v_user_message = 'Error: Loading destination_table_name between '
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
            @ps_parameter = @ps_source_name				
                  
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

END 


