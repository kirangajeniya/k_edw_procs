-- Database: AW_SRC
-- Schema: ebao
-- Procedure: usp_load_claim_t_pty_gdpr


--exec aw_Src.ebao.usp_load_claim_t_pty_gdpr

CREATE PROCEDURE ebao.usp_load_claim_t_pty_gdpr

AS 

	/*****************************************************************************
	**		Name:	ebao.usp_load_claim_t_pty_gdpr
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
         WHERE  ID = OBJECT_ID('tempdb.dbo.##temp_claim_t_pty_gdpr_merge_output'))  
      DROP TABLE ##temp_claim_t_pty_gdpr_merge_output
    
    CREATE TABLE ##temp_claim_t_pty_gdpr_merge_output 
	(
	MergeAction           VARCHAR (10)   NULL,
	[party_id] [numeric](19, 0) NOT NULL,
	[add_notes] [nvarchar](max) NULL,
	[declaration] [nvarchar](max) NULL,
	[dynamic_fields] [nvarchar](max) NULL,
	[business_object_id] [numeric](19, 0) NULL,
	[consent] [nvarchar](10) NULL,
	[send_email] [nvarchar](10) NULL,
	[send_sms] [nvarchar](10) NULL,
	[contact_marketing] [nvarchar](10) NULL,
	[is_minor] [nvarchar](10) NULL,
	[privacy_notice_send] [nvarchar](10) NULL,
	[privacy_notice_received] [nvarchar](10) NULL,
	[insert_by] [numeric](19, 0) NOT NULL,
	[update_by] [numeric](19, 0) NOT NULL,
	[insert_time] [datetime2](6) NOT NULL,
	[update_time] [datetime2](6) NOT NULL,
	[privacy_notice] [nvarchar](10) NULL,
	[region_source] [tinyint] NOT NULL
    )

    BEGIN TRY
  
      BEGIN TRANSACTION 

			MERGE aw_src.ebao.claim_t_pty_gdpr target
            USING 
            ( SELECT 
				[party_id],
				[add_notes],
				[declaration],
				[dynamic_fields],
				[business_object_id],
				[consent],
				[send_email],
				[send_sms],
				[contact_marketing],
				[is_minor],
				[privacy_notice_send],
				[privacy_notice_received],
				[insert_by],
				[update_by],
				[insert_time],
				[update_time],
				[privacy_notice],
				[region_source]
              FROM aw_stg.ebao.claim_t_pty_gdpr_Latest
			  --FROM aw_src.ebao.claim_t_pty_gdpr_Source
            ) src
            ON ( target.[party_id] = src.[party_id] and target.[region_source] = src.[region_source])
            WHEN NOT MATCHED 
              THEN INSERT ( [party_id],	[add_notes],	[declaration],	[dynamic_fields],	[business_object_id],	[consent],	[send_email],	[send_sms],	[contact_marketing],	[is_minor],	[privacy_notice_send],	[privacy_notice_received],	[insert_by],	[update_by],	[insert_time],	[update_time],	[privacy_notice],	[region_source]
			        )
             VALUES ( src.[party_id],	src.[add_notes],	src.[declaration],	src.[dynamic_fields],	src.[business_object_id],	src.[consent],	src.[send_email],	src.[send_sms],	src.[contact_marketing],	src.[is_minor],	src.[privacy_notice_send],	src.[privacy_notice_received],	src.[insert_by],	src.[update_by],	src.[insert_time],	src.[update_time],	src.[privacy_notice],	src.[region_source]
              )
            WHEN MATCHED
              THEN UPDATE SET
				target.[party_id] = src.[party_id],
				target.[add_notes] = src.[add_notes],
				target.[declaration] = src.[declaration],
				target.[dynamic_fields] = src.[dynamic_fields],
				target.[business_object_id] = src.[business_object_id],
				target.[consent] = src.[consent],
				target.[send_email] = src.[send_email],
				target.[send_sms] = src.[send_sms],
				target.[contact_marketing] = src.[contact_marketing],
				target.[is_minor] = src.[is_minor],
				target.[privacy_notice_send] = src.[privacy_notice_send],
				target.[privacy_notice_received] = src.[privacy_notice_received],
				target.[insert_by] = src.[insert_by],
				target.[update_by] = src.[update_by],
				target.[insert_time] = src.[insert_time],
				target.[update_time] = src.[update_time],
				target.[privacy_notice] = src.[privacy_notice],
				target.[region_source] = src.[region_source]

            OUTPUT $Action Action_Out, src.[party_id],	src.[add_notes],	src.[declaration],	src.[dynamic_fields],	src.[business_object_id],	src.[consent],	src.[send_email],	src.[send_sms],	src.[contact_marketing],	src.[is_minor],	src.[privacy_notice_send],	src.[privacy_notice_received],	src.[insert_by],	src.[update_by],	src.[insert_time],	src.[update_time],	src.[privacy_notice],	src.[region_source]
            INTO ##temp_claim_t_pty_gdpr_merge_output;
 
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
                      
