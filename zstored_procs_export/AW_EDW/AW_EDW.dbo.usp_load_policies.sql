-- Database: AW_EDW
-- Schema: dbo
-- Procedure: usp_load_policies


CREATE PROCEDURE dbo.usp_load_policies	
    (
      @ps_source_name VARCHAR(10)
    )
AS /*****************************************************************************
	**		Name:	dbo.usp_load_policies
	**		Desc:	add description herea
	**		Tables:  
	**			dbo.tablename
	**	 			describe why tables is used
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

        BEGIN TRANSACTION 
		       
        MERGE dbo.policies AS dest
            USING 
                ( 
 SELECT						pol.policy_mapping_key ,
                            pol.policy_key ,
		                    pol.source_key ,
                            pol.policy_name ,
                            pol.policy_reference ,
                            pol.UMR ,
                            ISNULL(bra.branch_key, -4) AS branch_key ,
                            ISNULL(polsat.policy_status_key, -4) AS policy_status_key ,
                            pol.active_date ,
                            pol.inception_date ,
                            pol.expiry_date ,
                            pol.written_date ,
                            pol.bound_date ,
                            pol.has_renewal ,
                            has_renewal AS is_renewal ,
                            underwriting_year ,
                            ISNULL(ass.assured_key, -4) AS assured_key ,
                            ISNULL(bro.broker_key, -4) AS broker_key ,
                            ISNULL(polter.policy_term_key, -4) AS policy_term_key ,
                            ISNULL(polfor.policy_form_key, -4) AS policy_form_key ,
                            ISNULL(pottyp.policy_type_key, -4) AS policy_type_key ,
                            ISNULL(und.underwriter_key, -4) AS underwriter_key ,
                            ISNULL(pol.business_type_key, -4) AS business_type_key ,
                            ISNULL(fil2.filcode_2_key, -4) AS filcode_2_key ,
                            ISNULL(fil4.filcode_4_key, -4) AS filcode_4_key ,
                            pol.is_valid ,
                            pol.start_day_key ,
                            pol.end_day_key ,
                            etl.dbo.get_sql_date(pol.start_day_key) AS start_datetime ,
                            ISNULL(etl.dbo.get_sql_date(pol.end_day_key),
                                   '9999-12-31') AS end_datetime
                  FROM      mapping.policies pol
                            LEFT JOIN mapping.branches bra ON pol.branch_mapping_key = bra.branch_mapping_key
                            LEFT JOIN mapping.policy_statuses polsat ON pol.policy_status_mapping_key = polsat.policy_status_mapping_key
                            LEFT JOIN mapping.assureds ass ON pol.assured_mapping_key = ass.assured_mapping_key
                            LEFT JOIN mapping.brokers bro ON pol.broker_mapping_key = bro.broker_mapping_key
		                    LEFT JOIN mapping.policy_terms polter ON pol.term_mapping_key = polter.policy_term_mapping_key
                            LEFT JOIN mapping.policy_types pottyp ON pol.policy_type_mapping_key = pottyp.policy_type_mapping_key
                            LEFT JOIN mapping.policy_forms polfor ON pol.form_mapping_key = polfor.policy_form_mapping_key
                            LEFT JOIN mapping.underwriters und ON pol.underwriter_mapping_key = und.underwriter_mapping_key
                            LEFT JOIN dbo.business_types bustyp ON pol.business_type_key = bustyp.business_type_key
                            LEFT JOIN mapping.filcodes_2 fil2 ON pol.filcode_2_mapping_key = fil2.filcode_2_mapping_key
                            LEFT JOIN mapping.filcodes_4 fil4 ON pol.filcode_4_mapping_key = fil4.filcode_4_mapping_key
                            INNER JOIN dbo.sources sou ON pol.source_key = sou.source_key
                  WHERE     pol.insert_datetime > GETDATE() - 1
                            OR pol.modify_datetime > GETDATE() - 1
							
                ) AS src
            ON dest.policy_mapping_key = src.policy_mapping_key
            WHEN MATCHED 
                THEN UPDATE
                    SET     policy_mapping_key = src.policy_mapping_key ,
                            policy_key = src.policy_key ,
                            source_key = src.source_key ,
                            policy_name = src.policy_name ,
                            policy_reference = src.policy_reference ,
                            UMR = src.UMR ,
                            branch_key = src.branch_key ,
                            policy_status_key = src.policy_status_key ,
                            active_date = src.active_date ,
                            inception_date = src.inception_date ,
                            expiry_date = src.expiry_date ,
                            written_date = src.written_date ,
                            bound_date = src.bound_date ,
                            has_renewal = src.has_renewal ,
                            is_renewal = src.is_renewal ,
                            underwriting_year = src.underwriting_year ,
                            assured_key = src.assured_key ,
                            --reassured_key = src.reassured_key ,
                            broker_key = src.broker_key ,
                            policy_term_key = src.policy_term_key ,
                            policy_form_key = src.policy_form_key ,
                            policy_type_key = src.policy_type_key ,
                            underwriter_key = src.underwriter_key ,
                            business_type_key = src.business_type_key ,
                            filcode_2_key = src.filcode_2_key ,
                            filcode_4_key = src.filcode_4_key ,
                            is_valid = src.is_valid ,
                            start_day_key = src.start_day_key ,
                            end_day_key = src.end_day_key ,
                            start_datetime = src.start_datetime ,
                            end_datetime = src.end_datetime
            WHEN NOT MATCHED BY TARGET 
                THEN INSERT (
                              policy_mapping_key ,
                              policy_key ,
                              source_key ,
                              policy_name ,
                              policy_reference ,
                              UMR ,
                              branch_key ,
                              policy_status_key ,
                              active_date ,
                              inception_date ,
                              expiry_date ,
                              written_date ,
                              bound_date ,
                              has_renewal ,
                              is_renewal ,
                              underwriting_year ,
                              assured_key ,
                              --reassured_key ,
                              broker_key ,
                              policy_term_key ,
                              policy_form_key ,
                              policy_type_key ,
                              underwriter_key ,
                              business_type_key ,
                              filcode_2_key ,
                              filcode_4_key ,
                              is_valid ,
                              start_day_key ,
                              end_day_key ,
                              start_datetime ,
                              end_datetime 
                            )
                    VALUES  ( src.policy_mapping_key ,
                              src.policy_key ,
                              src.source_key ,
                              src.policy_name ,
                              src.policy_reference ,
                              src.UMR ,
                              src.branch_key ,
                              src.policy_status_key ,
                              src.active_date ,
                              src.inception_date ,
                              src.expiry_date ,
                              src.written_date ,
                              src.bound_date ,
                              src.has_renewal ,
                              src.is_renewal ,
                              src.underwriting_year ,
                              src.assured_key ,
                              --src.reassured_key ,
                              src.broker_key ,
                              src.policy_term_key ,
                              src.policy_form_key ,
                              src.policy_type_key ,
                              src.underwriter_key ,
                              src.business_type_key ,
                              src.filcode_2_key ,
                              src.filcode_4_key ,
                              src.is_valid ,
                              src.start_day_key ,
                              src.end_day_key ,
                              src.start_datetime ,
                              src.end_datetime 
                            )
            WHEN NOT MATCHED BY SOURCE 
                THEN DELETE;
						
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
            @pn_max_processed_event_id = @v_max_event_id						
						
        COMMIT TRANSACTION 

    END TRY

    BEGIN CATCH
        
        IF @@TRANCOUNT > 0 
            BEGIN
                ROLLBACK TRANSACTION ;
            END

        SET @v_process_end_datetime = CURRENT_TIMESTAMP

        SET @v_user_message = 'Error: Loading policies between '
            + CAST(@v_last_processed_event_id + 1 AS VARCHAR) + ' and '
            + CAST(@v_max_event_id AS VARCHAR) + '.'

		/*Update etl_controller:*/

        EXEC etl.dbo.update_etl_controller @ps_process_name = @v_process_name,
            @pn_rows_processed = @v_rows_processed,
            @pdt_process_start_datetime = @v_process_start_datetime,
            @pdt_data_datetime = @v_data_datetime,
            @pdt_process_end_datetime = @v_process_end_datetime,
            @pn_error_number = @v_error, @ps_comment = @v_user_message,
            @pn_max_processed_event_id = @v_max_event_id
            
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
