-- Database: EIOPA
-- Schema: amlg
-- Procedure: spLoadCurrency


CREATE PROCEDURE [amlg].[spLoadCurrency]
	(
		@intAuditKey INT,
		@dtPeriodStart DATETIME,
		@dtPeriodEnd DATETIME
	)
AS

	/*****************************************************************************
	**		Name:	[amlg].[spLoad*]
	**		Desc:	This proc loads data into
	**          EIOPA.amlg.*
	**
	**		Date:	      Author:            Description:
	**		----------	-----------------  ---------------------------------------
	**		2019-07-04	Max Hill			Adding to dbo.etl_controller
	******************************************************************************/

DECLARE @vs_process_name VARCHAR(100),
		@vn_last_processed_event_id BIGINT,
		@vn_max_event_id BIGINT,
		@vdt_process_start_datetime DATETIME,
		@vdt_process_end_datetime DATETIME,
		@vn_rows_processed BIGINT,
		@vdt_data_datetime DATETIME,
		@vs_user_message VARCHAR(8000),
		@vn_error INT,
		@vn_error_severity INT,
		@vn_error_state INT,
		@vs_object_name VARCHAR(50);
	
SELECT	@vn_error = 0,
		@vs_process_name = OBJECT_SCHEMA_NAME(@@PROCID) + '.' + OBJECT_NAME(@@PROCID),
		@vn_rows_processed = 0,
		@vdt_process_start_datetime = CURRENT_TIMESTAMP,
		@vdt_data_datetime = @dtPeriodEnd

BEGIN TRY 
	BEGIN TRANSACTION 
		--------------------------------------------------------------------------------------------

		INSERT INTO [amlg].[dimCurrency]
		(
			[InsertAuditKey],
			[IsCurrent],
			[src_Code],
			[Currency],
			[CurrencyCode],
			[HashValue]
		)
		SELECT	@intAuditKey,
				1,
				src.[src_Code],
				src.[Currency],
				src.[CurrencyCode],
				src.[HashValue]
		FROM
			(
			SELECT	CONVERT(VARCHAR(255), [BE_ID]) COLLATE DATABASE_DEFAULT [src_Code],
					CONVERT(VARCHAR(255), [ORIG_CURR_NAME]) COLLATE DATABASE_DEFAULT [Currency],
					CONVERT(VARCHAR(255), [ORIG_CURR_CD]) COLLATE DATABASE_DEFAULT [CurrencyCode],
					CONVERT(VARCHAR(36), HASHBYTES('SHA1',
						ISNULL(CONVERT(VARCHAR(255), [BE_ID]) COLLATE DATABASE_DEFAULT , '') + '|' +
						ISNULL(CONVERT(VARCHAR(255), [ORIG_CURR_NAME]) COLLATE DATABASE_DEFAULT , '') + '|' +
						ISNULL(CONVERT(VARCHAR(255), [ORIG_CURR_CD]) COLLATE DATABASE_DEFAULT, '') 
							)) [HashValue]
			FROM	[EDW_PREPROD].[dbo].[MAP_ORIGINAL_CURRENCY_KAL]
			WHERE	[END_DATE] = '9999-12-31'
			) src
		WHERE NOT EXISTS
		(
			SELECT	1
			FROM	[amlg].[dimCurrency] trg
			WHERE	trg.[src_Code] = src.[src_Code]
			AND		trg.[HashValue] = src.[HashValue]
			AND		trg.IsCurrent = 1
		)
		
		SET @vn_rows_processed = @vn_rows_processed + ROWCOUNT_BIG()

		UPDATE	old
		SET		IsCurrent = 0,
				UpdateAuditKey = @intAuditKey
		FROM	[amlg].[dimCurrency] old
		JOIN	[amlg].[dimCurrency] new ON old.[src_Code] = new.[src_Code] AND new.[InsertAuditKey] = @intAuditKey AND NOT old.[InsertAuditKey] = @intAuditKey
		
		--------------------------------------------------------------------------------------------
		
		SET @vn_last_processed_event_id = SCOPE_IDENTITY()
		SET @vdt_process_end_datetime = CURRENT_TIMESTAMP
		SELECT  @vn_max_event_id =  ETL.dbo.get_day_key(GETDATE()) --ISNULL(@vn_last_processed_event_id, @vn_max_event_id)
                                         
		SELECT @vdt_data_datetime = (SELECT sql_date FROM etl.dbo.DAY WHERE today = 1)    

		/*Update etl_controller:*/
                       
		EXEC etl.dbo.update_etl_controller @ps_process_name = @vs_process_name,
			@pn_rows_processed = @vn_rows_processed,
			@pdt_data_datetime = @vdt_data_datetime,
			@pdt_process_start_datetime = @vdt_process_start_datetime,
			@pdt_process_end_datetime = @vdt_process_end_datetime,
			@pn_error_number = @vn_error, @ps_comment = NULL,
			@pn_max_processed_event_id = @vn_max_event_id,
			@pn_max_external_event_id  = @vn_max_event_id	
						
    COMMIT TRANSACTION 

END TRY

BEGIN CATCH
        
    IF @@TRANCOUNT > 0 
        BEGIN
            ROLLBACK TRANSACTION ;
        END

    SET @vdt_process_end_datetime = CURRENT_TIMESTAMP
	SET @vs_user_message = ERROR_MESSAGE() ;
    SET @vn_error_severity = ERROR_SEVERITY() ;
    SET @vn_error_state = ERROR_STATE() ;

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
	RAISERROR ( @vs_user_message, @vn_error_severity, @vn_error_state )

END CATCH	

