-- Database: SRC_DRW_DB
-- Schema: dbo
-- Procedure: usp_clean_RS_claim_darwin


CREATE PROCEDURE dbo.usp_clean_RS_claim_darwin
AS /*****************************************************************************
	**		Name:	dbo.usp_clean_RS_claim_darwin
	**		Desc:	RS_direct_claim related alters
	**		Tables:  
	**			
	**
	**		Date:		Author:			Description:
	**		----------	------------	---------------------------------------
	**		09/06/2012	Neil Reilly		Initial version
	**		01/30/2013	Tom Pickrell	Performance tune
	**		02/15/2013	Tom Pickrell	Remove stat creation on MAP_CLM_TXN_STATE table
	**
	**
	******************************************************************************/

    SET NOCOUNT ON
   -- SET ANSI_WARNINGS OFF 
	
    DECLARE @vs_process_name VARCHAR(100) ,
        @vn_last_processed_event_id BIGINT ,
        @vn_max_event_id BIGINT ,
        @vdt_process_start_datetime DATETIME ,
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

    BEGIN TRY 

        BEGIN TRANSACTION 

			IF NOT EXISTS ( SELECT  *
							FROM    EDW_PREPROD.sys.stats
							WHERE   name = 'missing_stats_rs_insert_claim'
									AND object_id = OBJECT_ID('edw_preprod.dbo.MAP_TRANSACTION_ASSURED') ) 
				CREATE STATISTICS missing_stats_rs_insert_claim ON EDW_PREPROD.dbo.MAP_TRANSACTION_ASSURED (TRANSACTION_ASSURED_CODE)

			IF NOT EXISTS ( SELECT  *
							FROM    EDW_PREPROD.sys.stats
							WHERE   name = 'missing_stats_BE_ID' AND object_id = OBJECT_ID('EDW_PREPROD.dbo.MAP_TRANSACTION_ASSURED') ) 
				CREATE STATISTICS missing_stats_BE_ID ON EDW_PREPROD.dbo.MAP_TRANSACTION_ASSURED (BE_ID)

			IF NOT EXISTS ( SELECT  *
							FROM    EDW_PREPROD.sys.stats
							WHERE   name = 'missing_stats_END_DATE' AND object_id = OBJECT_ID('EDW_PREPROD.dbo.MAP_TRANSACTION_ASSURED') ) 
				CREATE STATISTICS missing_stats_END_DATE ON EDW_PREPROD.dbo.MAP_TRANSACTION_ASSURED (END_DATE)

			IF NOT EXISTS ( SELECT  *
							FROM    EDW_PREPROD.sys.stats
							WHERE   name = 'missing_stats_ASSURED_NAME' AND object_id = OBJECT_ID('EDW_PREPROD.dbo.MAP_TRANSACTION_ASSURED') ) 
				CREATE STATISTICS missing_stats_ASSURED_NAME ON EDW_PREPROD.dbo.MAP_TRANSACTION_ASSURED (TRANSACTION_ASSURED_NAME)

			IF NOT EXISTS ( SELECT  *
							FROM    EDW_PREPROD.sys.indexes
							WHERE   name = 'idx_load_gross_premiums' AND object_id = OBJECT_ID('EDW_PREPROD.dbo.MAP_TRANSACTION_ASSURED') ) 
				CREATE NONCLUSTERED INDEX idx_load_gross_premiums ON EDW_PREPROD.dbo.MAP_TRANSACTION_ASSURED (BE_ID,END_DATE)
				INCLUDE (TRANSACTION_ASSURED_CODE,TRANSACTION_ASSURED_NAME)
				WITH (PAD_INDEX  = OFF, MAXDOP=8  , SORT_IN_TEMPDB = ON, IGNORE_DUP_KEY = OFF, DROP_EXISTING = OFF, ONLINE = OFF, ALLOW_ROW_LOCKS  = ON, ALLOW_PAGE_LOCKS  = ON, FILLFACTOR = 100)  on [indexes]

			IF NOT EXISTS ( SELECT  *
							FROM    EDW_PREPROD.sys.stats
							WHERE   name = 'missing_stats_rs_insert_claim'
									AND object_id = OBJECT_ID('EDW_PREPROD.dbo.MAP_TRANSACTION_BROKER') ) 
				CREATE STATISTICS missing_stats_rs_insert_claim ON EDW_PREPROD.dbo.MAP_TRANSACTION_BROKER (TRANSACTION_BROKER_CODE)
						
			IF NOT EXISTS ( SELECT  *
							FROM    EDW_PREPROD.sys.stats
							WHERE   name = 'missing_stats_END_DATE' AND object_id = OBJECT_ID('EDW_PREPROD.dbo.MAP_TRANSACTION_INSURER') ) 
				CREATE STATISTICS missing_stats_END_DATE ON EDW_PREPROD.dbo.MAP_TRANSACTION_INSURER (END_DATE)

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
                ROLLBACK TRANSACTION;
            END

        SET @vdt_process_end_datetime = CURRENT_TIMESTAMP

        SET @vs_user_message = 'Error: Altering DRW claim related tables between '
            + CAST(@vn_last_processed_event_id + 1 AS VARCHAR) + ' and '
            + CAST(@vn_max_event_id AS VARCHAR) + '.'

		/*Update etl_controller:*/

        EXEC etl.dbo.update_etl_controller @ps_process_name = @vs_process_name,
            @pn_rows_processed = @vn_rows_processed,
            @pdt_process_start_datetime = @vdt_process_start_datetime,
            @pdt_data_datetime = @vdt_data_datetime,
            @pdt_process_end_datetime = @vdt_process_end_datetime,
            @pn_error_number = @vn_error, @ps_comment = @vs_user_message,
            @pn_max_processed_event_id = @vn_max_event_id
            
		/*Log error in error_log table */

        EXEC etl.dbo.insert_error_log @process_name = @vs_process_name,
            @object_name = @vs_object_name, @user_message = @vs_user_message,
            @status = 0, @remedy = 'Contact EDW team'

		/*Raise error to SQL Agent*/

        SET @vs_user_message = ERROR_MESSAGE();
        SET @vn_error_severity = ERROR_SEVERITY();
        SET @vn_error_state = ERROR_STATE();

        RAISERROR ( @vs_user_message, @vn_error_severity, @vn_error_state )

    END CATCH	

