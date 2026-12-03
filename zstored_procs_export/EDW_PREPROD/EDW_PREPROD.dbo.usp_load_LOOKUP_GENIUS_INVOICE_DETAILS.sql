-- Database: EDW_PREPROD
-- Schema: dbo
-- Procedure: usp_load_LOOKUP_GENIUS_INVOICE_DETAILS


CREATE PROCEDURE dbo.usp_load_LOOKUP_GENIUS_INVOICE_DETAILS
AS

 /*****************************************************************************
	**		Name:	dbo.usp_load_LOOKUP_GENIUS_INVOICE_DETAILS
	**		Desc:	This proc loads data into
	**          EDW_PREPROD.dbo.LOOKUP_GENIUS_INVOICE_DETAILS.
	**
	**		Date:	      Author:            Description:
	**		----------	-----------------  ---------------------------------------
	**		03/06/2019	Tom Pickrell       Initial version.
	**
	******************************************************************************/
	
    SET TRANSACTION ISOLATION LEVEL READ UNCOMMITTED;
    SET NOCOUNT ON;
    SET ANSI_WARNINGS OFF;
	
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

        TRUNCATE TABLE EDW_PREPROD.dbo.LOOKUP_GENIUS_INVOICE_DETAILS;

        INSERT  INTO EDW_PREPROD.dbo.LOOKUP_GENIUS_INVOICE_DETAILS
                ( StatsLedgerSequence ,
                  StatementLineAmount1 ,
                  StatementLineAmount2 ,
                  StatementPeriod ,
                  StatementDate ,
                  StatementNumber ,
                  InvoiceNumber ,
                  OriginalCurrencyCode
                )
                SELECT  CONVERT(VARCHAR(15), HJMINB) COLLATE Latin1_General_CI_AI StatsLedgerSequence ,
                        HJBIVA StatementLineAmount1 ,
                        HJBJVA StatementLineAmount2 ,
                        '20' + SUBSTRING(CONVERT(VARCHAR(10), NSTITX), 2, 2)
                        + '/' + RIGHT(CONVERT(VARCHAR(10), NSTITX), 2) StatementPeriod ,
                        MAX(EDW_Staging.dbo.udfOconv(NSAIDT)) AS StatementDate ,
                        MAX(LMNONB) AS StatementNumber ,
                        MAX(LMSDRT) AS InvoiceNumber ,
                        mocc.ORIG_CURR_CD OriginalCurrencyCode
                FROM    SRC_GENIUS_DB.dbo.ZSHJDF00_StatementLines zshj
                        INNER JOIN SRC_GENIUS_DB.dbo.ZSNSDF00_Statement zsns ON zsns.NSNONB = zshj.HJNONB
                                                              AND zsns.NSCUCD = zshj.HJCUCD
                                                              AND zsns.NSCNCD = zshj.HJCNCD
                                                              AND zsns.NSMPNB = zshj.HJMPNB
                        INNER JOIN SRC_GENIUS_DB.dbo.ZALMDF00_InvoiceLink zalm ON zsns.NSNONB = zalm.LMNONB
                                                              AND zsns.NSCUCD = zalm.LMCUCD
                                                              AND zsns.NSCNCD = zalm.LMCNCD
                                                              AND zsns.NSMPNB = zalm.LMMPNB
                        INNER JOIN EDW_PREPROD.dbo.MAP_ORIGINAL_CURRENCY mocc ON mocc.OLD_ORIG_CURR_CD = LMCUCD COLLATE Latin1_General_CI_AI
                        GROUP BY CONVERT(VARCHAR(15), HJMINB) COLLATE Latin1_General_CI_AI ,
                        HJBIVA ,
                        HJBJVA ,
                        '20' + SUBSTRING(CONVERT(VARCHAR(10), NSTITX), 2, 2)
                        + '/' + RIGHT(CONVERT(VARCHAR(10), NSTITX), 2) , mocc.ORIG_CURR_CD
        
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

        SET @vs_user_message = 'Error: Loading destination_table_name between '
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

