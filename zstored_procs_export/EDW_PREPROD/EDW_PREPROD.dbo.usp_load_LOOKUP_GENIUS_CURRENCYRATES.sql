-- Database: EDW_PREPROD
-- Schema: dbo
-- Procedure: usp_load_LOOKUP_GENIUS_CURRENCYRATES


CREATE PROCEDURE dbo.usp_load_LOOKUP_GENIUS_CURRENCYRATES
AS

 /*****************************************************************************
	**		Name:	dbo.usp_load_LOOKUP_GENIUS_CURRENCYRATES
	**		Desc:	This proc loads data into
	**          EDW_PREPROD.dbo.LOOKUP_GENIUS_CURRENCYRATES.
	**
	**		Date:	      Author:            Description:
	**		----------	-----------------  ---------------------------------------
	**		2025-09-17	Vlad Savchuk       Initial version.
	**
	******************************************************************************/
	
    SET TRANSACTION ISOLATION LEVEL READ UNCOMMITTED
	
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


		MERGE INTO dbo.LOOKUP_GENIUS_CURRENCYRATES AS TARGET
		USING
		(
			SELECT 
				TRIM(ExchangeRateDate) ExchangeRateDate,
				CurrencyCode,
				ExchangeRate,
				CurrencyDescription,
				ISOCode,
				CASE 
					WHEN ExchangeRateDate <> '*CURRENT' 
						THEN LEFT(CONVERT(VARCHAR(10) , DATEADD(mm, 1, ExchangeRateDate + '/01'), 111), 7)
					ELSE JoinMonth
				END JoinMonth 
			FROM 
			(
				SELECT DISTINCT
					CONVERT(VARCHAR(255) , CASE ZACJ.CJD5E9
												WHEN '*CURRENT' THEN ZACJ.CJD5E9
												ELSE LEFT(ZACJ.CJD5E9 , 4) + '/' + RIGHT(LEFT(ZACJ.CJD5E9,7) , 2)
											END) COLLATE DATABASE_DEFAULT AS ExchangeRateDate,
					CONVERT(VARCHAR(255) , ZACJ.CJCUCD) COLLATE DATABASE_DEFAULT AS CurrencyCode,
					ZACJ.CJD5FF AS ExchangeRate,
					CONVERT(VARCHAR(255) , ZACA.CAT8TX) COLLATE DATABASE_DEFAULT AS CurrencyDescription,
					CONVERT(VARCHAR(255) , ZACA.CAPGCD) COLLATE DATABASE_DEFAULT AS ISOCode,
					NULL AS JoinMonth
				FROM SRC_GENIUS_DB.dbo.ZACJDF00_CurrencyRateTable ZACJ
					INNER JOIN SRC_GENIUS_DB.dbo.ZACADF00_CurrencyCode ZACA ON ZACJ.CJCNCD = ZACA.CACNCD AND ZACJ.CJCUCD = ZACA.CACUCD
				WHERE CACNCD = 'AWAC'
						
				UNION ALL
						
				SELECT 
					ExchangeRateDate,
					CurrencyCode,
					ExchangeRate,
					CurrencyDescription,
					ISOCode,
					JoinMonth
				FROM AW_SRC.static_data.lookup_genius_currencyrates
						
			) AS rates
		) AS SOURCE
		ON SOURCE.CurrencyCode = TARGET.CurrencyCode AND ISNULL(SOURCE.ExchangeRateDate, '') = ISNULL(TARGET.ExchangeRateDate, '') COLLATE DATABASE_DEFAULT
		WHEN MATCHED 
			AND SOURCE.ExchangeRate != TARGET.ExchangeRate
		THEN
			UPDATE
				SET 
					TARGET.ExchangeRate = SOURCE.ExchangeRate,
					TARGET.CurrencyDescription = SOURCE.CurrencyDescription
		WHEN NOT MATCHED BY TARGET
		THEN
			INSERT
			(
				ExchangeRateDate,
				CurrencyCode,
				ExchangeRate,
				CurrencyDescription,
				ISOCode,
				JoinMonth
			)
			VALUES
			(
				SOURCE.ExchangeRateDate,
				SOURCE.CurrencyCode,
				SOURCE.ExchangeRate,
				SOURCE.CurrencyDescription,
				SOURCE.ISOCode,
				SOURCE.JoinMonth
			);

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

