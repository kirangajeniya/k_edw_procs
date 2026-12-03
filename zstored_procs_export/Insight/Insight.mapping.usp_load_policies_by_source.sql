-- Database: Insight
-- Schema: mapping
-- Procedure: usp_load_policies_by_source


CREATE PROCEDURE [mapping].[usp_load_policies_by_source]
    (
      @ps_source_name VARCHAR(10)
    )
AS /*****************************************************************************
	**		Name:	mapping.usp_load_policies_by_source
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

                SELECT  @vn_max_key = ISNULL(MAX(policy_key), 0)
                FROM    mapping.policies;
        
                INSERT  INTO mapping.policies
                        ( policy_key ,
                          source_key ,
                          external_key ,
                          policy_name ,
                          policy_reference ,
                          UMR ,
                  --PUC_key ,
                  --department_key ,
                          branch_mapping_key ,
                  --product_key ,
                          policy_type_mapping_key ,
                          policy_status_mapping_key ,
                          inception_date ,
                          expiry_date ,
                          written_date ,
                          bound_date ,
                          assured_mapping_key ,
                  --is_renewal ,
                          business_type_key ,
                          underwriting_year ,
                          reassured_mapping_key ,
                          broker_mapping_key ,
                          form_mapping_key ,
                          term_mapping_key ,
                          primary_leader_key ,
                          secondary_leader_key ,
                          underwriter_mapping_key ,
                          filcode_2_mapping_key ,
                          filcode_4_mapping_key ,
                          start_day_key ,
                          general_warranty_period_expiration_date ,
                          dtCancel ,
                          hash_value ,
                          insert_batch_key                  
                        )
                        SELECT  policy_key ,
                                source_key ,
                                external_key ,
                                policy_name ,
                                policy_reference ,
                                UMR ,
                        --PUC_key ,
                        --department_key ,
                                branch_mapping_key ,
                        --product_key ,
                                policy_type_mapping_key ,
                                policy_status_mapping_key ,
                                inception_date ,
                                expiry_date ,
                                written_date ,
                                bound_date ,
                                assured_mapping_key ,
                        --is_renewal ,
                                business_type_key ,
                                underwriting_year ,
                                reassured_mapping_key ,
                                broker_mapping_key ,
                                policy_form_mapping_key ,
                                policy_term_mapping_key ,
                                primary_leader_key ,
                                secondary_leader_key ,
                                underwriter_mapping_key ,
                                filcode_2_mapping_key ,
                                filcode_4_mapping_key ,
                                start_day_key ,
                                dtGeneralWarrantyExpiryDate ,
                                dtCancel ,
                                hash_value ,
                                insert_batch_key
                        FROM    ( 
MERGE mapping.policies CM
    USING 
        ( SELECT    policy_key ,
                    source_key ,
                    external_key ,
                    policy_name ,
                    policy_reference ,
                    UMR ,
                    --PUC_key ,
                    --department_key ,
                    branch_mapping_key ,
                    --product_key ,
                    policy_type_mapping_key ,
                    policy_status_mapping_key ,
                    inception_date ,
                    expiry_date ,
                    written_date ,
                    bound_date ,
                    assured_mapping_key ,
                    --is_renewal ,
                    business_type_key ,
                    underwriting_year ,
                    reassured_mapping_key ,
                    broker_mapping_key ,
                    policy_form_mapping_key ,
                    policy_term_mapping_key ,
                    primary_leader_key ,
                    secondary_leader_key ,
                    underwriter_mapping_key ,
                    filcode_2_mapping_key ,
                    filcode_4_mapping_key ,
                    dtGeneralWarrantyExpiryDate ,
                    dtCancel ,
                    hash_value
          FROM      AW_STG..policy
          WHERE     source_system = @ps_source_name
        ) CS
    ON ( CM.external_key = CS.external_key
         AND cm.source_key = cs.source_key
       )
    WHEN NOT MATCHED 
        THEN  
INSERT  (
          policy_key ,
          source_key ,
          external_key ,
          policy_name ,
          policy_reference ,
          UMR ,
          --PUC_key ,
          --department_key ,
          branch_mapping_key ,
          --product_key ,
          policy_type_mapping_key ,
          policy_status_mapping_key ,
          inception_date ,
          expiry_date ,
          written_date ,
          bound_date ,
          assured_mapping_key ,
          --is_renewal ,
          business_type_key ,
          underwriting_year ,
          reassured_mapping_key ,
          broker_mapping_key ,
          form_mapping_key ,
          term_mapping_key ,
          primary_leader_key ,
          secondary_leader_key ,
          underwriter_mapping_key ,
          filcode_2_mapping_key ,
          filcode_4_mapping_key ,
          start_day_key ,
          general_warranty_period_expiration_date ,
          dtCancel ,
          hash_value ,
          insert_batch_key
        ) VALUES
        ( policy_key + @vn_max_key ,
          CS.source_key ,
          CS.external_key ,
          CS.policy_name ,
          CS.policy_reference ,
          CS.UMR ,
          --CS.PUC_key ,
          --CS.department_key ,
          CS.branch_mapping_key ,
          --CS.product_key ,
          CS.policy_type_mapping_key ,
          CS.policy_status_mapping_key ,
          CS.inception_date ,
          CS.expiry_date ,
          CS.written_date ,
          CS.bound_date ,
          CS.assured_mapping_key ,
          --CS.is_renewal ,
          CS.business_type_key ,
          CS.underwriting_year ,
          CS.reassured_mapping_key ,
          CS.broker_mapping_key ,
          CS.policy_form_mapping_key ,
          CS.policy_term_mapping_key ,
          CS.primary_leader_key ,
          CS.secondary_leader_key ,
          CS.underwriter_mapping_key ,
          CS.filcode_2_mapping_key ,
          CS.filcode_4_mapping_key ,
          etl.dbo.get_day_key(GETDATE()) ,
          CS.dtGeneralWarrantyExpiryDate ,
          CS.dtCancel ,
          CS.hash_value ,
          @v_batch_key
        )
    WHEN MATCHED AND CM.end_day_key IS NULL
        AND ( CM.hash_value <> CS.hash_value )
        THEN 
  UPDATE  SET
            CM.end_day_key = etl.dbo.get_day_key(GETDATE()) ,
            CM.modify_datetime = GETDATE() ,
            cm.modify_batch_key = @v_batch_key
    --WHEN NOT MATCHED BY SOURCE AND CM.modify_datetime is NULL AND cm.source_key = @vn_source_key 
    --    THEN UPDATE
    --      SET       CM.end_day_key = etl.dbo.get_day_key(GETDATE()) ,
    --                CM.modify_datetime = GETDATE() ,
    --                cm.modify_batch_key = @v_batch_key
    OUTPUT
        $Action Action_Out ,
        CS.source_key ,
        CS.external_key ,
        CS.policy_name ,
        CS.policy_reference ,
        CS.UMR ,
        --CS.PUC_key ,
        --CS.department_key ,
        CS.branch_mapping_key ,
        --CS.product_key ,
        CS.policy_type_mapping_key ,
        CS.policy_status_mapping_key ,
        CS.inception_date ,
        CS.expiry_date ,
        CS.written_date ,
        CS.bound_date ,
        CS.assured_mapping_key ,
        --CS.is_renewal ,
        cs.business_type_key ,
        CS.underwriting_year ,
        CS.reassured_mapping_key ,
        CS.broker_mapping_key ,
        CS.policy_form_mapping_key ,
        CS.policy_term_mapping_key ,
        CS.primary_leader_key ,
        CS.secondary_leader_key ,
        CS.underwriter_mapping_key ,
        CS.filcode_2_mapping_key ,
        CS.filcode_4_mapping_key ,
        CS.dtGeneralWarrantyExpiryDate ,
        CS.dtCancel ,
        CS.hash_value ,
        INSERTED.policy_key ,
        etl.dbo.get_day_key(GETDATE()) AS start_day_key ,
        @v_batch_key AS insert_batch_key

) AS MERGE_OUT
                        WHERE   MERGE_OUT.Action_Out = 'UPDATE'
                                AND source_key IS NOT NULL;

						
		/*Gather info for etl_controller*/
			
                SELECT  @v_rows_processed = COUNT(*)
                FROM    INSIGHT.mapping.policies (NOLOCK)
                WHERE   insert_datetime >= @v_process_start_datetime
                        OR modify_datetime >= @v_process_start_datetime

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

                SET @v_user_message = 'Error: Loading mapping.policies between '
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
                    @ps_group_name = NULL, @ps_batch_group_name = NULL,@ps_parameter = @ps_source_name
			
		/*Raise error to SQL Agent*/

                SET @v_user_message = ERROR_MESSAGE();
                SET @v_error_severity = ERROR_SEVERITY();
                SET @v_error_state = ERROR_STATE();

                RAISERROR ( @v_user_message, @v_error_severity, @v_error_state )

            END CATCH

        END
	

