-- Database: EDW_PREPROD
-- Schema: dbo
-- Procedure: usp_load_rs_direct_ul_edw_2


CREATE PROCEDURE [dbo].[usp_load_rs_direct_ul_edw_2]

AS
    SET NOCOUNT ON;  
    SET XACT_ABORT ON;  
  
    DECLARE @vs_process_name VARCHAR(100) , -- sproc/process doing the work  
        @vn_last_processed_event_id BIGINT ,
        @vn_max_processed_event_id BIGINT ,
        @vn_max_external_event_id BIGINT ,
        @vdt_process_start_datetime DATETIME , -- run start time  
        @vdt_process_end_datetime DATETIME , -- run end time  
        @vn_rows_processed BIGINT , -- rows inserted  
        @vdt_data_datetime DATETIME , -- data processed up to  
        @vs_user_message VARCHAR(8000) ,
        @vn_error INT ,
        @vn_error_severity INT ,
        @vn_error_state INT;   
  
    SET @vn_error = 0;  

    SET @vs_process_name = OBJECT_SCHEMA_NAME(@@PROCID) + '.'
        + OBJECT_NAME(@@PROCID);
        
    SET @vn_rows_processed = 0;  
    SET @vdt_process_start_datetime = CURRENT_TIMESTAMP;  
  
    SELECT  @vn_max_processed_event_id = max_processed_event_id
    FROM    ETL.dbo.etl_controller
    WHERE   process_name = @vs_process_name;  

    BEGIN TRY  
        BEGIN TRANSACTION;  
				
        TRUNCATE TABLE EDW_PREPROD.WHSUSR.RS_DIRECT_UL			
		
		INSERT  INTO EDW_PREPROD.[WHSUSR].[RS_DIRECT_UL]
				  ([DIRECT_MSTR_PLCY_OID]
				  ,[UL_CARRIER_OID]
				  ,[TRANSACTION_DATE]
				  ,[TRANSACTION_REFERENCE]
				  ,[UL_CD]
				  ,[LIMIT]
				  ,[PER_OCC]
				  ,[ATTACHMENT]
				  ,[COMP_OPS_AGG]
				  ,[EFF_DATE]
				  ,[EXPIRY_DATE]
				  ,[LIMIT_PER_LOC]
				  ,[DEFENSE_IN_OUT]
				  ,[GN]
				  ,[UL_POL_NBR]
				  ,[DESCRIPTION]
				  ,[POL_CURR]
				  ,[FF]
				  ,[POLICY_FORM]
				  ,[PART_OF1]
				  ,[ANNUAL_AGGREGATE]
				  ,[AGGREGATE_LIMIT]
				  ,[OTHER_AGGREGATE]
				  ,[UL_VERSION]
				  ,[UL_START_DATE]
				  ,[UL_END_DATE]
				  ,[UL_PREMIUM]
				  ,[UL_RATE_PER_MILLION]
				  ,AUDIT_NUMBER
				  ,SOURCE_KEY
				)
SELECT
					isnull(case K1.MSTR_PLCY_3 when '$NOOID' then NULL else K1.MSTR_PLCY_3 end, 
					isnull(case K1.MSTR_PLCY_2 when '$NOOID' then NULL else K1.MSTR_PLCY_2 end, 
					isnull(case K1.MSTR_PLCY_1 when '$NOOID' then NULL else K1.MSTR_PLCY_1 end, K1.MSTR_PLCY))) AS DIRECT_MASTER_POLICY
				  ,K0.[UL_CARRIER]
				  ,K0.[TRANSACTION_DATE]
				  ,K0.[TRANSACTION_REF]
				  ,K0.[UL_CD]
				  ,K0.[LIMIT]
				  ,K0.[PER_OCC]
				  ,K0.[ATTACHMENT]
				  ,K0.[COMP_OPS_AGG]
				  ,K0.[EFF_DATE]
				  ,K0.[EXPIRY_DATE]
				  ,K0.[LIMIT_PER_LOC]
				  ,K0.[DEFENSE_IN_OUT]
				  ,K0.[GN]
				  ,K0.[UL_POL_NBR]
				  ,K0.[DESCRIPTION]
				  ,K0.[POL_CURR]
				  ,K0.[FF]
				  ,K0.[POLICY_FORM]
				  ,K0.[PART_OF1]
				  ,K0.[ANNUAL_AGGREGATE]
				  ,K0.[AGGREGATE_LIMIT]
				  ,K0.[OTHER_AGGREGATE]
				  ,K0.[UL_VERSION]
				  ,K0.[UL_START_DATE]
				  ,K0.[UL_END_DATE]
				  ,K0.[UL_PREMIUM]
				  ,K0.[UL_RATE_PER_MILLION]
				  ,K0.AUDIT_NUMBER
				  ,K0.SOURCE_KEY
					--FROM      EDW_STAGING.[genius].[TDS_DIRECT_UL] K0
					FROM      EDW_PREPROD.[edw2].[TDS_DIRECT_UL] K0
					JOIN EDW_PREPROD.dbo.MAP_POLICY_DIRECT AS K1 ON K0.DIRECT_MASTER_POLICY = K1.BE_ID 
                    WHERE     1 = 1
					Group BY
                    isnull(case K1.MSTR_PLCY_3 when '$NOOID' then NULL else K1.MSTR_PLCY_3 end, isnull(case K1.MSTR_PLCY_2 when '$NOOID' then NULL else K1.MSTR_PLCY_2 end, isnull(case K1.MSTR_PLCY_1 when '$NOOID' then NULL else K1.MSTR_PLCY_1 end, K1.MSTR_PLCY)))
				   --K0.[DIRECT_MASTER_POLICY]
				  ,K0.[UL_CARRIER]
				  ,K0.[TRANSACTION_DATE]
				  ,K0.[TRANSACTION_REF]
				  ,K0.[UL_CD]
				  ,K0.[LIMIT]
				  ,K0.[PER_OCC]
				  ,K0.[ATTACHMENT]
				  ,K0.[COMP_OPS_AGG]
				  ,K0.[EFF_DATE]
				  ,K0.[EXPIRY_DATE]
				  ,K0.[LIMIT_PER_LOC]
				  ,K0.[DEFENSE_IN_OUT]
				  ,K0.[GN]
				  ,K0.[UL_POL_NBR]
				  ,K0.[DESCRIPTION]
				  ,K0.[POL_CURR]
				  ,K0.[FF]
				  ,K0.[POLICY_FORM]
				  ,K0.[PART_OF1]
				  ,K0.[ANNUAL_AGGREGATE]
				  ,K0.[AGGREGATE_LIMIT]
				  ,K0.[OTHER_AGGREGATE]
				  ,K0.[UL_VERSION]
				  ,K0.[UL_START_DATE]
				  ,K0.[UL_END_DATE]
				  ,K0.[UL_PREMIUM]
				  ,K0.[UL_RATE_PER_MILLION]
				  ,K0.AUDIT_NUMBER
				  ,K0.SOURCE_KEY
					OPTION  ( MAXDOP 8 );
		
 /*Collect values for the etl_contoller:*/  
        SET @vn_rows_processed = ROWCOUNT_BIG();  
        SET @vn_last_processed_event_id = SCOPE_IDENTITY();  
  
 /*Log the process to the etl_controller table:*/  
        SET @vdt_process_end_datetime = CURRENT_TIMESTAMP;  
	    
        SET @vn_max_external_event_id = ETL.dbo.get_day_key(GETDATE() - 1);
	    
        SET @vdt_data_datetime = ETL.dbo.get_sql_date(@vn_max_external_event_id);
  
        EXEC ETL.dbo.update_etl_controller @ps_process_name = @vs_process_name,
            @pn_rows_processed = @vn_rows_processed,
            @pdt_data_datetime = @vdt_data_datetime,
            @pn_max_external_event_id = @vn_max_external_event_id,
            @pdt_process_start_datetime = @vdt_process_start_datetime,
            @pdt_process_end_datetime = @vdt_process_end_datetime,
            @pn_error_number = @vn_error, @ps_comment = NULL,
            @pn_max_processed_event_id = @vn_max_processed_event_id;    
  
        COMMIT TRANSACTION;

    END TRY  
    BEGIN CATCH  
        IF @@TRANCOUNT > 0
            ROLLBACK TRANSACTION;  
  
 /*Log the process to the etl_controller table:*/  
        SET @vdt_process_end_datetime = CURRENT_TIMESTAMP;  
        SET @vn_error = ERROR_NUMBER();  
        SET @vn_error_severity = ERROR_SEVERITY();  
        SET @vn_error_state = ERROR_STATE();  
  
        SET @vs_user_message = 'Error: Loading ' + @vs_process_name
            + ' data between event range '
            + ISNULL(CAST(@vn_max_processed_event_id AS VARCHAR), '0')
            + ' and ' + ISNULL(CAST(GETDATE() AS VARCHAR), 'NULL') + ' .';  
  
        EXEC ETL.dbo.update_etl_controller @ps_process_name = @vs_process_name,
            @pn_rows_processed = @vn_rows_processed,
            @pdt_process_start_datetime = @vdt_process_start_datetime,
            @pdt_data_datetime = @vdt_data_datetime,
            @pdt_process_end_datetime = @vdt_process_end_datetime,
            @pn_error_number = @vn_error, @ps_comment = @vs_user_message,
            @pn_max_processed_event_id = @vn_max_processed_event_id;  
  
 /*Log the error into the error_log table */  
        EXEC ETL.dbo.insert_error_log @process_name = @vs_process_name,
            @user_message = @vs_user_message, @status = 0,
            @remedy = 'Contact DB-DW';  
  
 /*Still need to raise the Error back to SQL Agent*/  
        SET @vs_user_message = @vs_user_message + ERROR_MESSAGE();  
        RAISERROR ( @vs_user_message, @vn_error_severity, @vn_error_state );  
  
    END CATCH;

