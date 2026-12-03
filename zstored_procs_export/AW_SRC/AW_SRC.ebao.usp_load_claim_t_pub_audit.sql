-- Database: AW_SRC
-- Schema: ebao
-- Procedure: usp_load_claim_t_pub_audit


--exec aw_Src.ebao.usp_load_claim_t_pub_audit

CREATE PROCEDURE ebao.usp_load_claim_t_pub_audit

AS 

	/*****************************************************************************
	**		Name:	ebao.usp_load_claim_t_pub_audit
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
         WHERE  ID = OBJECT_ID('tempdb.dbo.##temp_claim_t_pub_audit_merge_output'))  
      DROP TABLE ##temp_claim_t_pub_audit_merge_output
    
    CREATE TABLE ##temp_claim_t_pub_audit_merge_output 
	(
	MergeAction           VARCHAR (10)   NULL,
	[audit_id] [numeric](19, 0) NOT NULL,
	[audit_event_type] [numeric](19, 0) NOT NULL,
	[object_id] [numeric](19, 0) NOT NULL,
	[client_ip] [nvarchar](30) NULL,
	[operator_id] [numeric](19, 0) NOT NULL,
	[org_id] [nvarchar](15) NOT NULL,
	[insert_time] [datetime2](6) NULL,
	[audit_time] [datetime2](6) NOT NULL,
	[insert_by] [numeric](19, 0) NOT NULL,
	[update_by] [numeric](19, 0) NOT NULL,
	[update_time] [datetime2](6) NULL,
	[transaction_id] [numeric](19, 0) NOT NULL,
	[change_data] [nvarchar](max) NULL,
	[region_source] [tinyint] NOT NULL
    )

    BEGIN TRY
  
      BEGIN TRANSACTION 

			MERGE aw_src.ebao.claim_t_pub_audit target
            USING 
            ( SELECT 
				[audit_id],
				[audit_event_type],
				[object_id],
				[client_ip],
				[operator_id],
				[org_id],
				[insert_time],
				[audit_time],
				[insert_by],
				[update_by],
				[update_time],
				[transaction_id],
				[change_data],
				[region_source]

              FROM aw_stg.ebao.claim_t_pub_audit_Latest
			  --FROM aw_src.ebao.claim_t_pub_audit_Source
            ) src
            ON ( target.[audit_id] = src.[audit_id] and target.[region_source] = src.[region_source])
            WHEN NOT MATCHED 
              THEN INSERT ( [audit_id],	[audit_event_type],	[object_id],	[client_ip],	[operator_id],	[org_id],	[insert_time],	[audit_time],	[insert_by],	[update_by],	[update_time],	[transaction_id],	[change_data],	[region_source]
			        )
             VALUES ( src.[audit_id],	src.[audit_event_type],	src.[object_id],	src.[client_ip],	src.[operator_id],	src.[org_id],	src.[insert_time],	src.[audit_time],	src.[insert_by],	src.[update_by],	src.[update_time],	src.[transaction_id],	src.[change_data],	src.[region_source]
              )
            WHEN MATCHED
              THEN UPDATE SET
					target.[audit_id] = src.[audit_id],
					target.[audit_event_type] = src.[audit_event_type],
					target.[object_id] = src.[object_id],
					target.[client_ip] = src.[client_ip],
					target.[operator_id] = src.[operator_id],
					target.[org_id] = src.[org_id],
					target.[insert_time] = src.[insert_time],
					target.[audit_time] = src.[audit_time],
					target.[insert_by] = src.[insert_by],
					target.[update_by] = src.[update_by],
					target.[update_time] = src.[update_time],
					target.[transaction_id] = src.[transaction_id],
					target.[change_data] = src.[change_data],
					target.[region_source] = src.[region_source]

            OUTPUT $Action Action_Out, src.[audit_id],	src.[audit_event_type],	src.[object_id],	src.[client_ip],	src.[operator_id],	src.[org_id],	src.[insert_time],	src.[audit_time],	src.[insert_by],	src.[update_by],	src.[update_time],	src.[transaction_id],	src.[change_data],	src.[region_source]
            INTO ##temp_claim_t_pub_audit_merge_output;
 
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
                      
