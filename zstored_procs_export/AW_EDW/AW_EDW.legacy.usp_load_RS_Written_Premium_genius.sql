-- Database: AW_EDW
-- Schema: legacy
-- Procedure: usp_load_RS_Written_Premium_genius



CREATE PROC [legacy].[usp_load_RS_Written_Premium_genius]
----------------------------------------------------------------------------  
-- Author:    Sikander Hadi
-- Date:   March 07 2013
-- Description:  Loads records into EDW_PREPROD.WHSUSR.RS_Written_Premium
-- TAP 03/07/2013 - Change to truncate table and insert into for RS_Written_Premium


----------------------------------------------------------------------------'  
AS 
    SET NOCOUNT ON  
    SET XACT_ABORT ON  
  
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
        @vn_error_state INT   
  
    SET @vn_error = 0  
    SET @vs_process_name = 'legacy.usp_load_RS_Written_Premium_genius'   
  
    SET @vn_rows_processed = 0  
    SET @vdt_process_start_datetime = CURRENT_TIMESTAMP  
  
    SELECT  @vn_max_processed_event_id = max_processed_event_id
    FROM    etl.dbo.etl_controller
    WHERE   process_name = @vs_process_name  

    ALTER DATABASE AW_EDW SET RECOVERY BULK_LOGGED WITH NO_WAIT

    ALTER INDEX ALL ON EDW_PREPROD.WHSUSR.RS_Written_Premium DISABLE
	
    BEGIN TRY  

        BEGIN TRANSACTION  
  
        TRUNCATE TABLE EDW_PREPROD.WHSUSR.RS_Written_Premium

        INSERT  INTO EDW_PREPROD.WHSUSR.RS_Written_Premium
                ( DIRECT_MSTR_PLCY_OID ,
                  ORIG_ORIG_CURR_OID ,
                  WRITTEN_PREMIUM_UPDATE_DA ,
                  TRANSACTION_REFERENCE ,
                  TRANSACTION_DATE ,
                  CovEndNum ,
                  FINANCIALS_EXCHANGE_RATE ,
                  WRITTEN_PREMIUM_ORIG ,
                  WRITTEN_PREMIUM_USD
			    )
                SELECT  K0.DIRECT_MSTR_PLCY_OID AS DIRECT_MSTR_PLCY_OID ,
                        K0.ORIG_ORIG_CURR_OID AS ORIG_ORIG_CURR_OID ,
                        K0.WRITTEN_PREMIUM_UPDATE_DA AS WRITTEN_PREMIUM_UPDATE_DA ,
                        K0.TRANSACTION_REFERENCE AS TRANSACTION_REFERENCE ,
                        K0.TRANSACTION_DATE AS TRANSACTION_DATE ,
                        K0.CovEndNum AS CovEndNum ,
                        SUM(K0.FINANCIALS_EXCHANGE_RATE) AS FINANCIALS_EXCHANGE_RATE ,
                        SUM(K0.WRITTEN_PREMIUM_ORIG) AS WRITTEN_PREMIUM_ORIG ,
                        SUM(K0.WRITTEN_PREMIUM_USD) AS WRITTEN_PREMIUM_USD
                FROM    ( SELECT    ISNULL(CASE K1.MSTR_PLCY_2
                                             WHEN '$NOOID' THEN NULL
                                             ELSE K1.MSTR_PLCY_2
                                           END,
                                           ISNULL(CASE K1.MSTR_PLCY_1
                                                    WHEN '$NOOID' THEN NULL
                                                    ELSE K1.MSTR_PLCY_1
                                                  END, K1.MSTR_PLCY)) AS DIRECT_MSTR_PLCY_OID ,
                                    K0.ORIG_ORIGINAL_CURRENCY AS ORIG_ORIG_CURR_OID ,
                                    K0.WRITTEN_PREMIUM_UPDATE_DA AS WRITTEN_PREMIUM_UPDATE_DA ,
                                    K0.TRANSACTION_REF AS TRANSACTION_REFERENCE ,
                                    K0.TRANSACTION_DATE AS TRANSACTION_DATE ,
                                    K0.CovEndNum AS CovEndNum ,
                                    SUM(K0.FINANCIALS_EXCHANGE_RATE) AS FINANCIALS_EXCHANGE_RATE ,
                                    SUM(K0.WRITTEN_PREMIUM__ORIGINAL) AS WRITTEN_PREMIUM_ORIG ,
                                    SUM(K0.WRITTEN_PREMIUM__USD_) AS WRITTEN_PREMIUM_USD
                          FROM      EDW_PREPROD.dbo.TDS_WRITTENPREMIUM AS K0
                                    JOIN EDW_PREPROD.dbo.MAP_POLICY AS K1 ON K0.DIRECT_MASTER_POLICY = K1.BE_ID
                          WHERE     K0.AD_ID = '6829405'
                                    AND K1.START_DATE <= GETDATE()
                                    AND K1.END_DATE > GETDATE()
                          GROUP BY  ISNULL(CASE K1.MSTR_PLCY_2
                                             WHEN '$NOOID' THEN NULL
                                             ELSE K1.MSTR_PLCY_2
                                           END,
                                           ISNULL(CASE K1.MSTR_PLCY_1
                                                    WHEN '$NOOID' THEN NULL
                                                    ELSE K1.MSTR_PLCY_1
                                                  END, K1.MSTR_PLCY)) ,
                                    K0.ORIG_ORIGINAL_CURRENCY ,
                                    K0.WRITTEN_PREMIUM_UPDATE_DA ,
                                    K0.TRANSACTION_REF ,
                                    K0.TRANSACTION_DATE ,
                                    K0.CovEndNum
                        ) K0
                GROUP BY K0.DIRECT_MSTR_PLCY_OID ,
                        K0.ORIG_ORIG_CURR_OID ,
                        K0.WRITTEN_PREMIUM_UPDATE_DA ,
                        K0.TRANSACTION_REFERENCE ,
                        K0.TRANSACTION_DATE ,
                        K0.CovEndNum
        OPTION  ( MAXDOP 8 );
  
 /*Collect values for the etl_contoller:*/  
        SET @vn_rows_processed = ROWCOUNT_BIG()  
        SET @vn_last_processed_event_id = SCOPE_IDENTITY()  
  
 /*Log the process to the etl_controller table:*/  
        SET @vdt_process_end_datetime = CURRENT_TIMESTAMP  
	    
        SET @vn_max_external_event_id = etl.dbo.get_day_key(GETDATE() - 1)
	    
        SET @vdt_data_datetime = etl.dbo.get_sql_date(@vn_max_external_event_id)
  
        EXEC etl.dbo.update_etl_controller @ps_process_name = @vs_process_name,
            @pn_rows_processed = @vn_rows_processed,
            @pdt_data_datetime = @vdt_data_datetime,
            @pn_max_external_event_id = @vn_max_external_event_id,
            @pdt_process_start_datetime = @vdt_process_start_datetime,
            @pdt_process_end_datetime = @vdt_process_end_datetime,
            @pn_error_number = @vn_error, @ps_comment = NULL,
            @pn_max_processed_event_id = @vn_max_processed_event_id    

        COMMIT TRANSACTION  
        
        ALTER DATABASE AW_EDW SET RECOVERY FULL WITH NO_WAIT
                
    END TRY  
    BEGIN CATCH  
        IF @@TRANCOUNT > 0 
            ROLLBACK TRANSACTION;  
  
 /*Log the process to the etl_controller table:*/  
        SET @vdt_process_end_datetime = CURRENT_TIMESTAMP  
        SET @vn_error = ERROR_NUMBER()  
        SET @vn_error_severity = ERROR_SEVERITY();  
        SET @vn_error_state = ERROR_STATE();  
  
        SET @vs_user_message = 'Error: Loading ' + @vs_process_name
            + ' data between event range '
            + ISNULL(CAST(@vn_max_processed_event_id AS VARCHAR), '0')
            + ' and ' + ISNULL(CAST(GETDATE() AS VARCHAR), 'NULL') + ' .'  
  
        EXEC etl.dbo.update_etl_controller @ps_process_name = @vs_process_name,
            @pn_rows_processed = @vn_rows_processed,
            @pdt_process_start_datetime = @vdt_process_start_datetime,
            @pdt_data_datetime = @vdt_data_datetime,
            @pdt_process_end_datetime = @vdt_process_end_datetime,
            @pn_error_number = @vn_error, @ps_comment = @vs_user_message,
            @pn_max_processed_event_id = @vn_max_processed_event_id  
  
 /*Log the error into the error_log table */  
        EXEC etl.dbo.insert_error_log @process_name = @vs_process_name,
            @user_message = @vs_user_message, @status = 0,
            @remedy = 'Contact DB-DW'  
  
        ALTER DATABASE AW_EDW SET RECOVERY FULL WITH NO_WAIT
  
 /*Still need to raise the Error back to SQL Agent*/  
        SET @vs_user_message = @vs_user_message + ERROR_MESSAGE();  
        RAISERROR ( @vs_user_message, @vn_error_severity, @vn_error_state )  
  
    END CATCH


