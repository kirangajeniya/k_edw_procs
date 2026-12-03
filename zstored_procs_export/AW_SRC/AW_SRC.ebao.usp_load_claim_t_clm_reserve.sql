-- Database: AW_SRC
-- Schema: ebao
-- Procedure: usp_load_claim_t_clm_reserve


--exec aw_Src.ebao.usp_load_claim_t_clm_reserve

CREATE PROCEDURE ebao.usp_load_claim_t_clm_reserve

AS 

	/*****************************************************************************
	**		Name:	ebao.usp_load_claim_t_clm_reserve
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
         WHERE  ID = OBJECT_ID('tempdb.dbo.##temp_claim_t_clm_reserve_merge_output'))  
      DROP TABLE ##temp_claim_t_clm_reserve_merge_output
    
    CREATE TABLE ##temp_claim_t_clm_reserve_merge_output 
	(
	MergeAction           VARCHAR (10)   NULL,
	[reserve_id] [numeric](19, 0) NOT NULL,
	[item_id] [numeric](19, 0) NOT NULL,
	[reserve_type] [nvarchar](30) NOT NULL,
	[outstanding_amount] [numeric](20, 2) NOT NULL,
	[settle_amount] [numeric](20, 2) NOT NULL,
	[status_code] [nvarchar](10) NOT NULL,
	[lock_flag] [nvarchar](1) NULL,
	[lock_remark] [nvarchar](max) NULL,
	[currency_code] [nvarchar](3) NULL,
	[dynamic_fields] [nvarchar](max) NULL,
	[business_object_id] [numeric](10, 0) NULL,
	[insert_by] [numeric](19, 0) NOT NULL,
	[insert_time] [datetime2](6) NULL,
	[update_by] [numeric](19, 0) NOT NULL,
	[update_time] [datetime2](6) NULL,
	[outstanding_amount_in_local_currency] [numeric](20, 2) NULL,
	[settle_amount_in_local_currency] [numeric](20, 2) NULL,
	[reserve_update_trigger_from] [nvarchar](100) NULL,
	[closure_reason] [nvarchar](max) NULL,
	[closure_remarks] [nvarchar](max) NULL,
	[region_source] [tinyint] NOT NULL
    )

    BEGIN TRY
  
      BEGIN TRANSACTION 

			MERGE aw_src.ebao.claim_t_clm_reserve target
            USING 
            ( SELECT 
				[reserve_id],
				[item_id],
				[reserve_type],
				[outstanding_amount],
				[settle_amount],
				[status_code],
				[lock_flag],
				[lock_remark],
				[currency_code],
				[dynamic_fields],
				[business_object_id],
				[insert_by],
				[insert_time],
				[update_by],
				[update_time],
				[outstanding_amount_in_local_currency],
				[settle_amount_in_local_currency],
				[reserve_update_trigger_from],
				[closure_reason],
				[closure_remarks],
				[region_source]
              FROM aw_stg.ebao.claim_t_clm_reserve_Latest
			  --FROM aw_src.ebao.claim_t_clm_reserve_Source
            ) src
            ON ( target.[reserve_id] = src.[reserve_id] and target.[region_source] = src.[region_source])
            WHEN NOT MATCHED 
              THEN INSERT ( [reserve_id],	[item_id],	[reserve_type],	[outstanding_amount],	[settle_amount],	[status_code],	[lock_flag],	[lock_remark],	[currency_code],	[dynamic_fields],	[business_object_id],	[insert_by],	[insert_time],	[update_by],	[update_time],	[outstanding_amount_in_local_currency],	[settle_amount_in_local_currency],	[reserve_update_trigger_from],	[closure_reason],	[closure_remarks],	[region_source]
			        )
             VALUES ( src.[reserve_id],	src.[item_id],	src.[reserve_type],	src.[outstanding_amount],	src.[settle_amount],	src.[status_code],	src.[lock_flag],	src.[lock_remark],	src.[currency_code],	src.[dynamic_fields],	src.[business_object_id],	src.[insert_by],	src.[insert_time],	src.[update_by],	src.[update_time],	src.[outstanding_amount_in_local_currency],	src.[settle_amount_in_local_currency],	src.[reserve_update_trigger_from],	src.[closure_reason],	src.[closure_remarks],	src.[region_source]
              )
            WHEN MATCHED
              THEN UPDATE SET
				target.[reserve_id] = src.[reserve_id],
				target.[item_id] = src.[item_id],
				target.[reserve_type] = src.[reserve_type],
				target.[outstanding_amount] = src.[outstanding_amount],
				target.[settle_amount] = src.[settle_amount],
				target.[status_code] = src.[status_code],
				target.[lock_flag] = src.[lock_flag],
				target.[lock_remark] = src.[lock_remark],
				target.[currency_code] = src.[currency_code],
				target.[dynamic_fields] = src.[dynamic_fields],
				target.[business_object_id] = src.[business_object_id],
				target.[insert_by] = src.[insert_by],
				target.[insert_time] = src.[insert_time],
				target.[update_by] = src.[update_by],
				target.[update_time] = src.[update_time],
				target.[outstanding_amount_in_local_currency] = src.[outstanding_amount_in_local_currency],
				target.[settle_amount_in_local_currency] = src.[settle_amount_in_local_currency],
				target.[reserve_update_trigger_from] = src.[reserve_update_trigger_from],
				target.[closure_reason] = src.[closure_reason],
				target.[closure_remarks] = src.[closure_remarks],
				target.[region_source] = src.[region_source]

            OUTPUT $Action Action_Out, src.[reserve_id],	src.[item_id],	src.[reserve_type],	src.[outstanding_amount],	src.[settle_amount],	src.[status_code],	src.[lock_flag],	src.[lock_remark],	src.[currency_code],	src.[dynamic_fields],	src.[business_object_id],	src.[insert_by],	src.[insert_time],	src.[update_by],	src.[update_time],	src.[outstanding_amount_in_local_currency],	src.[settle_amount_in_local_currency],	src.[reserve_update_trigger_from],	src.[closure_reason],	src.[closure_remarks],	src.[region_source]
            INTO ##temp_claim_t_clm_reserve_merge_output;
 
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
                      
