-- Database: AW_EDW
-- Schema: mapping
-- Procedure: usp_load_raw_underwriting_transactions


CREATE PROCEDURE mapping.usp_load_raw_underwriting_transactions
    (
      @ps_source_name VARCHAR(10) = NULL 
    )
AS /*****************************************************************************
	**		Name:	mapping.usp_load_raw_underwriting_transactions
	**		Desc:	add description herea
	**		Tables:  
	**			dbo.tablename
	**	 			describe why tables is used
	**
	**		Date:		Author:			Description:
	**		----------	------------	---------------------------------------
	**		MM/DD/YYYY	First Last		Describe change or say initial verstion
	**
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
        @v_object_name VARCHAR(50)

    SET @v_error = 0
    SET @v_process_name = OBJECT_SCHEMA_NAME(@@PROCID) + '.'
        + OBJECT_NAME(@@PROCID)
    SET @v_rows_processed = 0
    SET @v_process_start_datetime = CURRENT_TIMESTAMP

    BEGIN TRY 

   CREATE TABLE #update_reversal_dates
            (
              reversal_of INT ,
              transaction_day_key INT
            )

        SELECT  raw_underwriting_transaction_key ,
                external_key ,
                deduction_external_key ,
                action_type ,
                transaction_day_key
        INTO    #transaction_load
        FROM    ( SELECT    d.raw_underwriting_transaction_key ,
                            s.external_key ,
                            s.deduction_external_key ,
                            s.transaction_day_key ,
                            CASE WHEN d.external_key IS NULL THEN 'new'
                                 WHEN d.EXTERNAL_key IS NOT NULL THEN 'exists'
                            END AS action_type
                  FROM      aw_stg.lloyds.raw_underwriting_transactions s
                            LEFT JOIN mapping.raw_underwriting_transactions d ON d.external_key = s.external_key
                                                              AND d.deduction_external_key = s.deduction_external_key
                                                              AND d.hash_value = s.hash_value
                ) a
        WHERE   a.action_type = 'new'
        UNION ALL
        SELECT  raw_underwriting_transaction_key ,
                external_key ,
                deduction_external_key ,
                action_type ,
                transaction_day_key
        FROM    ( SELECT    d.raw_underwriting_transaction_key ,
                            CASE WHEN s.external_key IS NULL THEN 'remove'
                                 WHEN s.EXTERNAL_key IS NOT NULL THEN 'exists'
                            END AS action_type ,
                            d.external_key ,
                            d.deduction_external_key ,
                            etl.dbo.get_day_key(GETDATE()) AS transaction_day_key
                  FROM      aw_stg.lloyds.raw_underwriting_transactions s
                            RIGHT JOIN mapping.raw_underwriting_transactions d ON d.external_key = s.external_key
                                                              AND d.deduction_external_key = s.deduction_external_key
                                                              AND d.hash_value = s.hash_value
                                                              AND d.is_original = 1
                                                              AND d.is_reversal = 0
                                                              --AND d.reversal_date IS NOT NULL
                  
                ) a
        WHERE   a.action_type = 'remove'
        ORDER BY external_key ,
                action_type

--SELECT * FROM #transaction_load where external_key = 1028
--DELETE #transaction_load where external_key != 180

        INSERT  INTO mapping.raw_underwriting_transactions
                ( transaction_day_key ,
                  external_key ,
                  deduction_external_key ,
                  policy_mapping_key ,
                  policy_section_mapping_key ,
                  policy_section_detail_mapping_key ,
                  transaction_amount ,
                  estimated_transaction_amount ,
                  iso_currency_key ,
                  exchange_rate ,
                  is_actual ,
                  transaction_type_key ,
                  signed_line_percentage ,
                  estimated_signed_line_percentage ,
                  section_status_key ,
                  transaction_type_group ,
                  include_in_rs ,
                  is_original ,
                  reversal_of ,
                  is_reversal ,
                  hash_value
                )
        OUTPUT  INSERTED.reversal_of ,
                INSERTED.transaction_day_key
                INTO #update_reversal_dates
                SELECT  s.transaction_day_key ,
                        s.external_key ,
                        s.deduction_external_key ,
                        s.policy_section_mapping_key ,
                        s.policy_mapping_key ,
                        s.policy_section_detail_mapping_key ,
                        CASE WHEN d.raw_underwriting_transaction_key IS NULL
                             THEN s.transaction_amount
                             ELSE -1 * d.transaction_amount
                        END AS transaction_amount ,
                        CASE WHEN d.raw_underwriting_transaction_key IS NULL
                             THEN s.estimated_transaction_amount
                             ELSE -1 * d.estimated_transaction_amount
                        END AS estimated_transaction_amount ,
                        s.iso_currency_key ,
                        s.exchange_rate ,
                        s.is_actual ,
                        s.transaction_type_key ,
                        s.actual_signed_line_percentage ,
                        s.estimated_signed_line_percentage ,
                        s.section_status_key ,
                        s.transaction_type_group ,
                        s.include_in_rs ,
                        CASE WHEN d.raw_underwriting_transaction_key IS NULL
                             THEN 1
                             ELSE 0
                        END AS is_original ,
                        CASE WHEN d.raw_underwriting_transaction_key IS NULL
                             THEN 0
                             ELSE d.raw_underwriting_transaction_key
                        END AS reversal_of ,
                        CASE WHEN d.raw_underwriting_transaction_key IS NULL
                             THEN 0
                             ELSE 1
                        END AS is_reversal ,
                        s.hash_value
                --SELECT *
                FROM    #transaction_load t
                        INNER JOIN aw_stg.lloyds.raw_underwriting_transactions s ON t.deduction_external_key = s.deduction_external_key
                                                              AND t.external_key = s.external_key
                                                              AND t.action_type = 'new'
                        LEFT JOIN mapping.raw_underwriting_transactions d ON d.external_key = s.external_key
                                                              AND d.deduction_external_key = s.deduction_external_key
                                                             -- AND d.hash_value != s.hash_value
                                                              AND d.hash_value = s.hash_value;
        
        UPDATE  mapping.raw_underwriting_transactions
        SET     reversal_date = x.reversal_date
        FROM    mapping.raw_underwriting_transactions
                INNER JOIN ( SELECT reversal_of ,
                                    etl.dbo.get_sql_date(transaction_day_key) AS reversal_date
                             FROM   #update_reversal_dates
                             WHERE  reversal_of != 0
                           ) AS x ON raw_underwriting_transaction_key = x.reversal_of;
					
				--WHERE d.raw_underwriting_transaction_key IS NOT null
   
        INSERT  INTO mapping.raw_underwriting_transactions
                ( transaction_day_key ,
                  external_key ,
                  deduction_external_key ,
                  policy_mapping_key ,
                  policy_section_mapping_key ,
                  policy_section_detail_mapping_key ,
                  transaction_amount ,
                  estimated_transaction_amount ,
                  iso_currency_key ,
                  exchange_rate ,
                  is_actual ,
                  transaction_type_key ,
                  signed_line_percentage ,
                  estimated_signed_line_percentage ,
                  section_status_key ,
                  transaction_type_group ,
                  include_in_rs ,
          --reversal_date ,
          --requires_reversal ,
          --requires_new ,
          --requires_final_estimate ,
          --is_original ,
                  is_reversal ,
                  reversal_of ,
                  hash_value
                )
        OUTPUT  INSERTED.reversal_of ,
                INSERTED.transaction_day_key
                INTO #update_reversal_dates
                SELECT  t.transaction_day_key ,
                        s.external_key ,
                        s.deduction_external_key ,
                        s.policy_mapping_key ,
                        s.policy_section_mapping_key ,
                        s.policy_section_detail_mapping_key ,
                        -1 * s.transaction_amount AS transaction_amount ,
                        -1 * s.estimated_transaction_amount AS estimated_transaction_amount ,
                        s.iso_currency_key ,
                        s.exchange_rate ,
                        s.is_actual ,
                        s.transaction_type_key ,
                        s.signed_line_percentage ,
                        s.estimated_signed_line_percentage ,
                        s.section_status_key ,
                        s.transaction_type_group ,
                        s.include_in_rs ,
				--GETDATE() AS reversal_date ,
        --s.is_original ,
                        1 AS is_reversal ,
                        t.raw_underwriting_transaction_key AS reversal_of ,
                        s.hash_value
                --SELECT *
                FROM    #transaction_load t
                        INNER JOIN mapping.raw_underwriting_transactions s ON t.raw_underwriting_transaction_key = s.raw_underwriting_transaction_key
                                                              AND t.action_type = 'remove'
                                                              AND s.is_reversal = 0
                                                              AND s.reversal_date IS NULL;

                                                                                                                            
        UPDATE  mapping.raw_underwriting_transactions
        SET     reversal_date = x.reversal_date
        FROM    mapping.raw_underwriting_transactions
                INNER JOIN ( SELECT reversal_of ,
                                    etl.dbo.get_sql_date(transaction_day_key) AS reversal_date
                             FROM   #update_reversal_dates
                             WHERE  reversal_of != 0
                           ) AS x ON raw_underwriting_transaction_key = x.reversal_of;
						   


        DROP TABLE #update_reversal_dates


         
        DROP TABLE #transaction_load

						
		/*Gather info for etl_controller*/
			
        SET @v_rows_processed = ROWCOUNT_BIG()
        SET @v_last_processed_event_id = SCOPE_IDENTITY()
        SET @v_process_end_datetime = CURRENT_TIMESTAMP
        SELECT  @v_max_event_id = ISNULL(@v_last_processed_event_id,
                                         @v_max_event_id)
        SELECT  @v_data_datetime = GETDATE()                                        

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
                ROLLBACK TRANSACTION ;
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

        SET @v_user_message = ERROR_MESSAGE() ;
        SET @v_error_severity = ERROR_SEVERITY() ;
        SET @v_error_state = ERROR_STATE() ;

        RAISERROR ( @v_user_message, @v_error_severity, @v_error_state )

    END CATCH	

