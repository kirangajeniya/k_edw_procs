-- Database: AW_SRC
-- Schema: ebao
-- Procedure: usp_load_claim_t_clm_item_audit


--exec aw_Src.ebao.usp_load_claim_t_clm_item_audit

CREATE PROCEDURE ebao.usp_load_claim_t_clm_item_audit

AS 

	/*****************************************************************************
	**		Name:	ebao.usp_load_claim_t_clm_item_audit
	**		Desc:	MERGES AW_STG AAO delta data into AW_SRC tables.
 	******************************************************************************/

    SET NOCOUNT ON
	
    DECLARE @vs_process_name VARCHAR(100) ,
        @vn_last_processed_event_id BIGINT ,
        @vn_max_event_id BIGINT ,
        @vdt_process_start_datetime DATETIME = GetDate() ,
        @vdt_process_end_datetime DATETIME ,
        @vn_rows_processed BIGINT ,
        @vdt_data_datetime DATETIME ,
        @vs_user_message VARCHAR(8000) ,
        @vn_error INT ,
        @vn_error_severity INT ,
        @vn_error_state INT ,
        @vs_object_name VARCHAR(50)
    
    SET @vn_error = 0
    SET @vs_process_name = OBJECT_SCHEMA_NAME(@@PROCID) + '.'
        + OBJECT_NAME(@@PROCID)
    SET @vn_rows_processed = 0
    SET @vdt_process_start_datetime = CURRENT_TIMESTAMP


	  -- Create a global (##) temporary table to hold the output of the merge
    IF EXISTS (SELECT *  
         FROM   TEMPDB.DBO.SYSOBJECTS  
         WHERE  ID = OBJECT_ID('tempdb.dbo.##temp_claim_t_clm_item_audit_merge_output'))  
      DROP TABLE ##temp_claim_t_clm_item_audit_merge_output
    
    CREATE TABLE ##temp_claim_t_clm_item_audit_merge_output 
	(
	MergeAction           VARCHAR (10)   NULL,
	[audit_id] [numeric](19, 0) NOT NULL,
	[item_id] [numeric](19, 0) NULL,
	[object_id] [numeric](19, 0) NULL,
	[product_code] [nvarchar](30) NULL,
	[coverage_code] [nvarchar](30) NULL,
	[coverage_name] [nvarchar](max) NULL,
	[sum_insured] [numeric](20, 2) NULL,
	[status_code] [nvarchar](10) NULL,
	[seq_no] [nvarchar](10) NULL,
	[upper_coverage_code] [nvarchar](30) NULL,
	[upper_coverage_name] [nvarchar](max) NULL,
	[pol_coverage_id] [numeric](19, 0) NULL,
	[loss_status] [nvarchar](60) NULL,
	[salvage_status] [nvarchar](60) NULL,
	[subrogation_status] [nvarchar](60) NULL,
	[init_loss_indemnity] [numeric](20, 2) NULL,
	[currency_code] [nvarchar](3) NULL,
	[dynamic_fields] [nvarchar](max) NULL,
	[business_object_id] [numeric](10, 0) NULL,
	[insert_by] [numeric](19, 0) NULL,
	[update_by] [numeric](19, 0) NULL,
	[is_show] [nvarchar](1) NULL,
	[insert_time] [datetime2](0) NULL,
	[update_time] [datetime2](0) NULL,
	[add_cause_of_loss_on_coverage] [nvarchar](100) NULL,
	[closure_reason] [nvarchar](max) NULL,
	[closure_remarks] [nvarchar](max) NULL,
	[los_closure_reason] [nvarchar](max) NULL,
	[sal_closure_reason] [nvarchar](max) NULL,
	[sub_closure_reason] [nvarchar](max) NULL,
	[los_closure_remarks] [nvarchar](max) NULL,
	[sal_closure_remarks] [nvarchar](max) NULL,
	[sub_closure_remarks] [nvarchar](max) NULL,
	[region_source] [tinyint] NOT NULL
    )

    BEGIN TRY
  
      BEGIN TRANSACTION 

			MERGE aw_src.ebao.claim_t_clm_item_audit target
            USING 
            ( SELECT 
				[audit_id],
				[item_id],
				[object_id],
				[product_code],
				[coverage_code],
				[coverage_name],
				[sum_insured],
				[status_code],
				[seq_no],
				[upper_coverage_code],
				[upper_coverage_name],
				[pol_coverage_id],
				[loss_status],
				[salvage_status],
				[subrogation_status],
				[init_loss_indemnity],
				[currency_code],
				[dynamic_fields],
				[business_object_id],
				[insert_by],
				[update_by],
				[is_show],
				[insert_time],
				[update_time],
				[add_cause_of_loss_on_coverage],
				[closure_reason],
				[closure_remarks],
				[los_closure_reason],
				[sal_closure_reason],
				[sub_closure_reason],
				[los_closure_remarks],
				[sal_closure_remarks],
				[sub_closure_remarks],
				[region_source]
              FROM aw_stg.ebao.claim_t_clm_item_audit_Latest
			  --FROM aw_src.ebao.claim_t_clm_item_audit_Source
            ) src
            ON ( target.[audit_id] = src.[audit_id] and target.[region_source] = src.[region_source])
            WHEN NOT MATCHED 
              THEN INSERT ( [audit_id],	[item_id],	[object_id],	[product_code],	[coverage_code],	[coverage_name],	[sum_insured],	[status_code],	[seq_no],	[upper_coverage_code],	[upper_coverage_name],	[pol_coverage_id],	[loss_status],	[salvage_status],	[subrogation_status],	[init_loss_indemnity],	[currency_code],	[dynamic_fields],	[business_object_id],	[insert_by],	[update_by],	[is_show],	[insert_time],	[update_time],	[add_cause_of_loss_on_coverage],	[closure_reason],	[closure_remarks],	[los_closure_reason],	[sal_closure_reason],	[sub_closure_reason],	[los_closure_remarks],	[sal_closure_remarks],	[sub_closure_remarks],	[region_source]
			        )
             VALUES ( src.[audit_id],	src.[item_id],	src.[object_id],	src.[product_code],	src.[coverage_code],	src.[coverage_name],	src.[sum_insured],	src.[status_code],	src.[seq_no],	src.[upper_coverage_code],	src.[upper_coverage_name],	src.[pol_coverage_id],	src.[loss_status],	src.[salvage_status],	src.[subrogation_status],	src.[init_loss_indemnity],	src.[currency_code],	src.[dynamic_fields],	src.[business_object_id],	src.[insert_by],	src.[update_by],	src.[is_show],	src.[insert_time],	src.[update_time],	src.[add_cause_of_loss_on_coverage],	src.[closure_reason],	src.[closure_remarks],	src.[los_closure_reason],	src.[sal_closure_reason],	src.[sub_closure_reason],	src.[los_closure_remarks],	src.[sal_closure_remarks],	src.[sub_closure_remarks],	src.[region_source]
              )
            WHEN MATCHED
              THEN UPDATE SET
					target.[audit_id] = src.[audit_id],
					target.[item_id] = src.[item_id],
					target.[object_id] = src.[object_id],
					target.[product_code] = src.[product_code],
					target.[coverage_code] = src.[coverage_code],
					target.[coverage_name] = src.[coverage_name],
					target.[sum_insured] = src.[sum_insured],
					target.[status_code] = src.[status_code],
					target.[seq_no] = src.[seq_no],
					target.[upper_coverage_code] = src.[upper_coverage_code],
					target.[upper_coverage_name] = src.[upper_coverage_name],
					target.[pol_coverage_id] = src.[pol_coverage_id],
					target.[loss_status] = src.[loss_status],
					target.[salvage_status] = src.[salvage_status],
					target.[subrogation_status] = src.[subrogation_status],
					target.[init_loss_indemnity] = src.[init_loss_indemnity],
					target.[currency_code] = src.[currency_code],
					target.[dynamic_fields] = src.[dynamic_fields],
					target.[business_object_id] = src.[business_object_id],
					target.[insert_by] = src.[insert_by],
					target.[update_by] = src.[update_by],
					target.[is_show] = src.[is_show],
					target.[insert_time] = src.[insert_time],
					target.[update_time] = src.[update_time],
					target.[add_cause_of_loss_on_coverage] = src.[add_cause_of_loss_on_coverage],
					target.[closure_reason] = src.[closure_reason],
					target.[closure_remarks] = src.[closure_remarks],
					target.[los_closure_reason] = src.[los_closure_reason],
					target.[sal_closure_reason] = src.[sal_closure_reason],
					target.[sub_closure_reason] = src.[sub_closure_reason],
					target.[los_closure_remarks] = src.[los_closure_remarks],
					target.[sal_closure_remarks] = src.[sal_closure_remarks],
					target.[sub_closure_remarks] = src.[sub_closure_remarks],
					target.[region_source] = src.[region_source]

            OUTPUT $Action Action_Out, src.[audit_id],	src.[item_id],	src.[object_id],	src.[product_code],	src.[coverage_code],	src.[coverage_name],	src.[sum_insured],	src.[status_code],	src.[seq_no],	src.[upper_coverage_code],	src.[upper_coverage_name],	src.[pol_coverage_id],	src.[loss_status],	src.[salvage_status],	src.[subrogation_status],	src.[init_loss_indemnity],	src.[currency_code],	src.[dynamic_fields],	src.[business_object_id],	src.[insert_by],	src.[update_by],	src.[is_show],	src.[insert_time],	src.[update_time],	src.[add_cause_of_loss_on_coverage],	src.[closure_reason],	src.[closure_remarks],	src.[los_closure_reason],	src.[sal_closure_reason],	src.[sub_closure_reason],	src.[los_closure_remarks],	src.[sal_closure_remarks],	src.[sub_closure_remarks],	src.[region_source]
            INTO ##temp_claim_t_clm_item_audit_merge_output;
 
        /*Gather info for etl_controller*/
                
        SET @vn_rows_processed = ROWCOUNT_BIG()
        SET @vn_last_processed_event_id = SCOPE_IDENTITY()
        SET @vdt_process_end_datetime = CURRENT_TIMESTAMP
        SELECT  @vn_max_event_id = ISNULL(@vn_last_processed_event_id,
                                          @vn_max_event_id)
                         
        SELECT  @vdt_data_datetime = ( SELECT   sql_date
                                       FROM     etl.dbo.DAY
                                       WHERE    today = 1
                                     )
			/*Update etl_controller:*/
       
        EXEC etl.dbo.update_etl_controller @ps_process_name = @vs_process_name,
            @pn_rows_processed = @vn_rows_processed,
            @pdt_data_datetime = @vdt_data_datetime,
            @pdt_process_start_datetime = @vdt_process_start_datetime,
            @pdt_process_end_datetime = @vdt_process_end_datetime,
            @pn_error_number = @vn_error, @ps_comment = NULL,
            @pn_max_processed_event_id = @vn_max_event_id  
                    
      COMMIT TRANSACTION 
            
    END TRY

    BEGIN CATCH
        
        IF @@TRANCOUNT > 0 
            BEGIN
                ROLLBACK TRANSACTION ;
            END
        SET @vdt_process_end_datetime = CURRENT_TIMESTAMP
        

		/*Update etl_controller:*/

         EXEC etl.dbo.update_etl_controller @ps_process_name = @vs_process_name,
            @pn_rows_processed = @vn_rows_processed,
            @pdt_process_start_datetime = @vdt_process_start_datetime,
            @pdt_data_datetime = @vdt_process_start_datetime,
            @pdt_process_end_datetime = @vdt_process_end_datetime,
            @pn_error_number = @vn_error, @ps_comment = @vs_user_message,
            @pn_max_processed_event_id = @vn_max_event_id
            
		/*Log error in error_log table */

        EXEC etl.dbo.insert_error_log @process_name = @vs_process_name,
            @object_name = @vs_object_name, @user_message = @vs_user_message,
            @status = 0, @remedy = 'Contact EDW team'

		/*Raise error to SQL Agent*/

        SET @vs_user_message = ERROR_MESSAGE() ;
        SET @vn_error_severity = ERROR_SEVERITY() ;
        SET @vn_error_state = ERROR_STATE() ;

        RAISERROR ( @vs_user_message, @vn_error_severity, @vn_error_state )

    END CATCH	
                      
