-- Database: EDW_Staging
-- Schema: Websure
-- Procedure: usp_load_TransactionType


--exec Websure.usp_load_TransactionType
--SELECT * FROM Websure.TransactionType

CREATE PROCEDURE Websure.usp_load_TransactionType
AS
    SET NOCOUNT ON;
	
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
        @vs_object_name VARCHAR(50);

    SET @vn_error = 0;
    SET @vs_process_name = OBJECT_SCHEMA_NAME(@@PROCID) + '.'
        + OBJECT_NAME(@@PROCID);
    SET @vn_rows_processed = 0;
    SET @vdt_process_start_datetime = CURRENT_TIMESTAMP;

    BEGIN TRY 

        BEGIN TRANSACTION; 
        
			TRUNCATE TABLE EDW_Staging.Websure.TransactionType	 ;
			
			INSERT INTO EDW_Staging.Websure.TransactionType
					(
					  TransactionTypeCode ,
					  TransactionTypeName
					)
			SELECT DISTINCT
					ISNULL(NULLIF(EDW_TransactionTypeCode, ''), '-9999') AS EDW_TransactionTypeCode,
					ISNULL(NULLIF(EDW_TransactionTypeDescription, ''), 'Uncoded') AS EDW_TransactionTypeDescription					
			FROM	AW_STG.websure.qryEDW_TransType et
					JOIN DM_DataStandard.websure.TransactionTypeMap mt ON et.TransType = mt.websure_TransactionTypeCode

/*
					SELECT TransType, TransTypeName
					FROM	AW_STG.websure.qryEDW_TransType w
					ORDER BY w.TransType

					SELECT * FROM DM_DataStandard.websure.TransactionTypeMap

					SELECT * FROM DM_DataStandard.fgen.TransactionTypeMap
					SELECT * FROM	AW_SRC.FGEN_sg.IAXMMCCD et WHERE et.IAXMC_TP = 'POET'
					
					SELECT 'INSERT INTO websure.TransactionTypeMap (websure_TransactionTypeCode, websure_TransactionTypeDescription ,EDW_TransactionTypeCode ,EDW_TransactionTypeDescription) VALUES ( ''' + ISNULL(TransType, '') + 
					 + ''',''' + ISNULL(TransTypeName, '') + ''', ''' + ISNULL(e.TXN_TYPE_CD, '') COllate database_default + ''', ''' + ISNULL(e.BE_NAME, '') COllate database_default + ''')'
					FROM	AW_STG.websure.qryEDW_TransType w
					LEFT JOIN [EDW_PREPROD].[dbo].ATT_TXN_TYPE e
					ON w.TransTypeName = e.BE_NAME COllate database_default
					AND e.END_DATE = '9999-12-31 00:00:00.000'
					ORDER BY w.TransType


					SELECT TransType, TransTypeName
					FROM	AW_STG.websure.qryEDW_TransType w
					ORDER BY w.TransType


					SELECT BE_NAME AS EDW_TransactionTypeDescription, TXN_TYPE_CD AS EDW_TransactionTypeCode
  FROM [EDW_PREPROD].[dbo].ATT_TXN_TYPE
  WHERE END_DATE = '9999-12-31 00:00:00.000'
--AND SECT_CD = 'AAX'
ORDER BY TXN_TYPE_CD

SELECT DISTINCT TransType FROM aw_stg.websure.qryEDW_NLTransactions ORDER BY TransType
SELECT TOP 1000 * FROM aw_stg.websure.
SELECT TOP 1000 * FROM aw_stg.websure.qryEDW_NLEntry
                   
			SELECT	DISTINCT
					EDW_TransactionTypeCode ,
					EDW_TransactionTypeDescription
			FROM	AW_SRC.FGEN_sg.IAXMMCCD et
					INNER JOIN DM_DataStandard.fgen.TransactionTypeMap mt ON et.IAXMC_CD = mt.FGEN_TransactionTypeCode
			WHERE
					et.IAXMC_TP = 'POET';
*/
        SET @vn_rows_processed = ROWCOUNT_BIG();
        		

		/*Gather info for etl_controller*/
			
        SET @vn_last_processed_event_id = SCOPE_IDENTITY();
        SET @vdt_process_end_datetime = CURRENT_TIMESTAMP;
        SELECT  @vn_max_event_id = ISNULL(@vn_last_processed_event_id,
                                          @vn_max_event_id);
                                         
        SELECT  @vdt_data_datetime = ( SELECT   sql_date
                                       FROM     ETL.dbo.day
                                       WHERE    today = 1
                                     );    

		/*Update etl_controller:*/
                       
        EXEC ETL.dbo.update_etl_controller @ps_process_name = @vs_process_name,
            @pn_rows_processed = @vn_rows_processed,
            @pdt_data_datetime = @vdt_data_datetime,
            @pdt_process_start_datetime = @vdt_process_start_datetime,
            @pdt_process_end_datetime = @vdt_process_end_datetime,
            @pn_error_number = @vn_error, @ps_comment = NULL,
            @pn_max_processed_event_id = @vn_max_event_id;						
						
        COMMIT TRANSACTION; 

    END TRY

    BEGIN CATCH
        
        IF @@TRANCOUNT > 0
            BEGIN
                ROLLBACK TRANSACTION;
            END;

        SET @vdt_process_end_datetime = CURRENT_TIMESTAMP;

        SET @vs_user_message = 'Error: Loading table_name between '
            + CAST(@vn_last_processed_event_id + 1 AS VARCHAR) + ' and '
            + CAST(@vn_max_event_id AS VARCHAR) + '.';

		/*Update etl_controller:*/

        EXEC ETL.dbo.update_etl_controller @ps_process_name = @vs_process_name,
            @pn_rows_processed = @vn_rows_processed,
            @pdt_process_start_datetime = @vdt_process_start_datetime,
            @pdt_data_datetime = @vdt_data_datetime,
            @pdt_process_end_datetime = @vdt_process_end_datetime,
            @pn_error_number = @vn_error, @ps_comment = @vs_user_message,
            @pn_max_processed_event_id = @vn_max_event_id;
            
		/*Log error in error_log table */

        EXEC ETL.dbo.insert_error_log @process_name = @vs_process_name,
            @object_name = @vs_object_name, @user_message = @vs_user_message,
            @status = 0, @remedy = 'Contact EDW team';

		/*Raise error to SQL Agent*/

        SET @vs_user_message = ERROR_MESSAGE();
        SET @vn_error_severity = ERROR_SEVERITY();
        SET @vn_error_state = ERROR_STATE();

        RAISERROR ( @vs_user_message, @vn_error_severity, @vn_error_state );

    END CATCH;	


