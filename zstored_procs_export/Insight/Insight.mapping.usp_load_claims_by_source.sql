-- Database: Insight
-- Schema: mapping
-- Procedure: usp_load_claims_by_source


CREATE PROCEDURE mapping.usp_load_claims_by_source
    (
      @ps_source_name VARCHAR(10)
    )
AS /*****************************************************************************
	**		Name:	dbo.usp_load_claims_by_source
	**		Desc:	Loads the fact tables for claims
	**		Views:  
	**			AW_STG.dbo.claims
	**	 			Staged version of the claim fact table
	**
	**		Date:		Author:			Description:
	**		----------	------------	---------------------------------------
	**		04/02/2012	Jeff Devine		Initial version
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
                WHERE   source_name = @ps_source_name;

                SELECT  @vn_max_key = ISNULL(MAX(claim_key), 0)
                FROM    mapping.claims; 

                INSERT  INTO mapping.claims
                        ( claim_key ,
                          source_key ,
                          external_key ,
                          claim_section_key ,
                          policy_key ,
                          policy_mapping_key ,
                          policy_section_key ,
                          policy_section_mapping_key ,
                          policy_section_detail_key ,
                          policy_section_detail_mapping_key ,
                          coverage_key ,
                          coverage_mapping_key ,
                          claim_reference ,
                          loss_description ,
						  UMR ,
                          advised_date ,
                          closed_date ,
                          date_of_loss ,
                          last_update_date ,
                          assured_mapping_key ,
                          broker_mapping_key ,
                          catastrophe_type_mapping_key ,
                          claimant_mapping_key ,
                          claim_event_mapping_key ,
                          claim_handler_mapping_key ,
                          loss_area_mapping_key ,
                          claim_status_mapping_key ,
                          loss_cause_mapping_key ,
                          branch_mapping_key ,
                          risk_code_mapping_key ,
                          start_day_key ,
                          start_datetime ,
                          hash_value ,
                          insert_batch_key
		                )
                        SELECT  claim_key ,
                                source_key ,
                                external_key ,
                                claim_section_key ,
                                policy_key ,
                                policy_mapping_key ,
                                policy_section_key ,
                                policy_section_mapping_key ,
                                policy_section_detail_key ,
                                policy_section_detail_mapping_key ,
                                coverage_key ,
                                coverage_mapping_key ,
                                claim_reference ,
                                loss_description ,
								UMR ,
                                advised_date ,
                                closed_date ,
                                date_of_loss ,
                                last_update_date ,
                                assured_mapping_key ,
                                broker_mapping_key ,
                                catastrophe_type_mapping_key ,
                                claimant_mapping_key ,
                                claim_event_mapping_key ,
                                claim_handler_mapping_key ,
                                loss_area_mapping_key ,
                                claim_status_mapping_key ,
                                loss_cause_mapping_key ,
                                branch_mapping_key ,
                                risk_code_mapping_key ,
                                etl.dbo.get_day_key(GETDATE()) AS start_day_key ,
                                GETDATE() AS start_datetime ,
                                hash_value ,
                                insert_batch_key
                        FROM    (
			MERGE mapping.claims cl
            USING
                ( SELECT    claim_key ,
                            source_key ,
                            external_key ,
                            claim_section_key ,
                            policy_key ,
                            policy_mapping_key ,
                            policy_section_key ,
                            policy_section_mapping_key ,
                            policy_section_detail_key ,
                            policy_section_detail_mapping_key ,
                            coverage_key ,
                            coverage_mapping_key ,
                            claim_reference ,
                            loss_description ,
							UMR ,
                            advised_date ,
                            closed_date ,
                            date_of_loss ,
                            last_update_date ,
                            assured_mapping_key ,
                            broker_mapping_key ,
                            catastrophe_type_mapping_key ,
                            claimant_mapping_key ,
                            claim_event_mapping_key ,
                            claim_handler_mapping_key ,
                            loss_area_mapping_key ,
                            claim_status_mapping_key ,
                            loss_cause_mapping_key ,
                            branch_mapping_key ,
                            risk_code_mapping_key ,
                            GETDATE() AS start_datetime ,
                            hash_value
                  FROM      AW_STG.dbo.claim
                  WHERE     source_system = @ps_source_name
				  AND		policy_key <> 13847259
                ) cs
            ON ( cl.external_key = cs.external_key
                 AND cl.source_key = cs.source_key
				 AND cl.claim_key = cs.claim_key
               )
            WHEN NOT MATCHED THEN
                INSERT ( claim_key ,
                         source_key ,
                         external_key ,
                         claim_section_key ,
                         policy_key ,
                         policy_mapping_key ,
                         policy_section_key ,
                         policy_section_mapping_key ,
                         policy_section_detail_key ,
                         policy_section_detail_mapping_key ,
                         coverage_key ,
                         coverage_mapping_key ,
                         claim_reference ,
                         loss_description ,
						 UMR ,
                         advised_date ,
                         closed_date ,
                         date_of_loss ,
                         last_update_date ,
                         assured_mapping_key ,
                         broker_mapping_key ,
                         catastrophe_type_mapping_key ,
                         claimant_mapping_key ,
                         claim_event_mapping_key ,
                         claim_handler_mapping_key ,
                         loss_area_mapping_key ,
                         claim_status_mapping_key ,
                         loss_cause_mapping_key ,
                         branch_mapping_key ,
                         risk_code_mapping_key ,
                         start_day_key ,
                         start_datetime ,
                         hash_value ,
                         insert_batch_key
			           )
                VALUES ( claim_key + @vn_max_key ,
                         cs.source_key ,
                         cs.external_key ,
                         cs.claim_section_key ,
                         cs.policy_key ,
                         cs.policy_mapping_key ,
                         cs.policy_section_key ,
                         cs.policy_section_mapping_key ,
                         cs.policy_section_detail_key ,
                         cs.policy_section_detail_mapping_key ,
                         cs.coverage_key ,
                         cs.coverage_mapping_key ,
                         cs.claim_reference ,
                         cs.loss_description ,
						 cs.UMR ,
                         cs.advised_date ,
                         cs.closed_date ,
                         cs.date_of_loss ,
                         cs.last_update_date ,
                         cs.assured_mapping_key ,
                         cs.broker_mapping_key ,
                         cs.catastrophe_type_mapping_key ,
                         cs.claimant_mapping_key ,
                         cs.claim_event_mapping_key ,
                         cs.claim_handler_mapping_key ,
                         cs.loss_area_mapping_key ,
                         cs.claim_status_mapping_key ,
                         cs.loss_cause_mapping_key ,
                         cs.branch_mapping_key ,
                         cs.risk_code_mapping_key ,
                         etl.dbo.get_day_key(GETDATE()) ,
                         cs.start_datetime ,
                         cs.hash_value ,
                         @v_batch_key
			           )
            WHEN MATCHED AND cl.end_day_key IS NULL
                AND ( cl.hash_value <> cs.hash_value ) THEN
                UPDATE SET
                         cl.end_day_key = etl.dbo.get_day_key(GETDATE()) ,
                         cl.end_datetime = cs.start_datetime ,
                         cl.modify_datetime = GETDATE() ,
                         cl.modify_batch_key = @v_batch_key
            OUTPUT
                $Action Action_Out ,
                INSERTED.claim_key ,
                cs.source_key ,
                cs.external_key ,
                cs.claim_section_key ,
                cs.policy_key ,
                cs.policy_mapping_key ,
                cs.policy_section_key ,
                cs.policy_section_mapping_key ,
                cs.policy_section_detail_key ,
                cs.policy_section_detail_mapping_key ,
                cs.coverage_key ,
                cs.coverage_mapping_key ,
                cs.claim_reference ,
                cs.loss_description ,
				cs.UMR ,
                cs.advised_date ,
                cs.closed_date ,
                cs.date_of_loss ,
                cs.last_update_date ,
                cs.assured_mapping_key ,
                cs.broker_mapping_key ,
                cs.catastrophe_type_mapping_key ,
                cs.claimant_mapping_key ,
                cs.claim_event_mapping_key ,
                cs.claim_handler_mapping_key ,
                cs.loss_area_mapping_key ,
                cs.claim_status_mapping_key ,
                cs.loss_cause_mapping_key ,
                cs.branch_mapping_key ,
                cs.risk_code_mapping_key ,
                cs.start_datetime ,
                cs.hash_value ,
                @v_batch_key AS insert_batch_key
			) AS MERGE_OUT
                        WHERE   MERGE_OUT.Action_Out = 'UPDATE'
                OPTION  ( MAXDOP 1 ); 
	        
	    /*Gather info for etl_controller*/
			
                SELECT  @v_rows_processed = COUNT(*)
                FROM    INSIGHT.mapping.claims (NOLOCK)
                WHERE   --insert_datetime 
                        start_datetime >= @v_process_start_datetime
                        AND source_key = @vn_source_key
				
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

		/*Raise error to SQL Agent*/

                SET @v_user_message = ERROR_MESSAGE();
                SET @v_error_severity = ERROR_SEVERITY();
                SET @v_error_state = ERROR_STATE();

                RAISERROR ( @v_user_message, @v_error_severity, @v_error_state )

            END CATCH	
	
        END 
