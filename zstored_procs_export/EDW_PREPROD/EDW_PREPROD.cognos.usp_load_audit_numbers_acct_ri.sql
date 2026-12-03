-- Database: EDW_PREPROD
-- Schema: cognos
-- Procedure: usp_load_audit_numbers_acct_ri


CREATE PROCEDURE cognos.usp_load_audit_numbers_acct_ri (@source_key INT)
AS
    SET NOCOUNT ON;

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

    SET @vn_error = 0;
    SET @vs_process_name = OBJECT_SCHEMA_NAME(@@PROCID) + '.' + OBJECT_NAME(@@PROCID);
    SET @vn_rows_processed = 0;
    SET @vdt_process_start_datetime = CURRENT_TIMESTAMP;

    BEGIN TRY

        BEGIN TRANSACTION;       

		--Openbox acct_ri not loaded by edw2 so don't need this bit
    /*
		 IF @source_key IN ( 1 )
			BEGIN

            INSERT INTO EDW_PREPROD.cognos.audit_numbers
				(
					source_key,
					hash_byte_audit_number,
					datetime_inserted,
					fact_type,
					concatenated_source_value
				)
            SELECT  1 AS source_key ,
                    TDS.hash_byte_audit_number AS hash_byte_audit_number ,
                    GETDATE() AS datetime_inserted ,
                    'acct_ri' ,
                    TDS.concatenated_audit_string AS concatenated_source_value
            FROM    edw_staging.dbo.TIRS_STG_CLM_TDS_acct_LLYDS AS TDS
                    LEFT OUTER JOIN EDW_PREPROD.cognos.audit_numbers ADT 
						ON TDS.hash_byte_audit_number = ADT.hash_byte_audit_number
                        AND ADT.fact_type = 'acct_ri'
            WHERE   --ADT.source_key = @source_key  					AND 
				ADT.hash_byte_audit_number IS NULL;


            SET @vn_rows_processed = @@ROWCOUNT;

            UPDATE  t
            SET     audit_number = s.edw_audit_number ,
                    edw_audit_number = s.edw_audit_number
            FROM    edw_staging.dbo.TIRS_STG_CLM_TDS_acct_LLYDS AS t
                    JOIN EDW_PREPROD.cognos.audit_numbers s 
						ON  t.hash_byte_audit_number = s.hash_byte_audit_number
            WHERE   s.source_key = @source_key
                    AND s.fact_type = 'acct_ri';

            SET @vn_rows_processed = @@ROWCOUNT;

        END;
   */

		--TIRS
		 IF @source_key IN ( 4 )
			BEGIN

            INSERT INTO EDW_PREPROD.cognos.audit_numbers
				(
					source_key,
					hash_byte_audit_number,
					datetime_inserted,
					fact_type,
					concatenated_source_value
				)
            SELECT  4 AS source_key ,
                    TDS.hash_byte_audit_number AS hash_byte_audit_number ,
                    GETDATE() AS datetime_inserted ,
                    'acct_ri' ,
                    TDS.concatenated_audit_string AS concatenated_source_value
            FROM    edw_staging.tirs.tds_ri_acct AS TDS
                    LEFT OUTER JOIN EDW_PREPROD.cognos.audit_numbers ADT 
						ON TDS.hash_byte_audit_number = ADT.hash_byte_audit_number
                        AND ADT.fact_type = 'acct_ri'
            WHERE   --ADT.source_key = @source_key  					AND 
				ADT.hash_byte_audit_number IS NULL;


            SET @vn_rows_processed = @@ROWCOUNT;

            UPDATE  t
            SET     audit_number = s.edw_audit_number ,
                    edw_audit_number = s.edw_audit_number
            FROM    edw_staging.tirs.tds_ri_acct AS t
                    JOIN EDW_PREPROD.cognos.audit_numbers s 
						ON  t.hash_byte_audit_number = s.hash_byte_audit_number
            WHERE   s.source_key = @source_key
                    AND s.fact_type = 'acct_ri';

            SET @vn_rows_processed = @@ROWCOUNT;

        END;


        /*Gather info for etl_controller*/

        SET @vn_last_processed_event_id = SCOPE_IDENTITY();
        SET @vdt_process_end_datetime = CURRENT_TIMESTAMP;
        SELECT @vn_max_event_id = ISNULL(@vn_last_processed_event_id,
                                            @vn_max_event_id
                                        );

        SELECT @vdt_data_datetime =
        (
            SELECT sql_date FROM ETL.dbo.day WHERE today = 1
        );

        /*Update etl_controller:*/

        EXEC ETL.dbo.update_etl_controller @ps_process_name = @vs_process_name,
            @pn_rows_processed = @vn_rows_processed,
            @pdt_data_datetime = @vdt_data_datetime,
            @pdt_process_start_datetime = @vdt_process_start_datetime,
            @pdt_process_end_datetime = @vdt_process_end_datetime,
            @pn_error_number = @vn_error,
            @ps_comment = NULL,
            @pn_max_processed_event_id = @vn_max_event_id,
            @ps_parameter = @source_key;

        COMMIT TRANSACTION;

    END TRY
    BEGIN CATCH

        IF @@TRANCOUNT > 0
        BEGIN
            ROLLBACK TRANSACTION;
        END;

        SET @vdt_process_end_datetime = CURRENT_TIMESTAMP;

        SET @vs_user_message
            = 'Error: Loading table_name between ' + CAST(@vn_last_processed_event_id + 1 AS VARCHAR) + ' and '
              + CAST(@vn_max_event_id AS VARCHAR) + '.';

        /*Update etl_controller:*/

        EXEC ETL.dbo.update_etl_controller @ps_process_name = @vs_process_name,
            @pn_rows_processed = @vn_rows_processed,
            @pdt_process_start_datetime = @vdt_process_start_datetime,
            @pdt_data_datetime = @vdt_data_datetime,
            @pdt_process_end_datetime = @vdt_process_end_datetime,
            @pn_error_number = @vn_error,
            @ps_comment = @vs_user_message,
            @pn_max_processed_event_id = @vn_max_event_id,
            @ps_parameter = @source_key;

        /*Log error in error_log table */

        EXEC ETL.dbo.insert_error_log @process_name = @vs_process_name,
            @object_name = @vs_object_name,
            @user_message = @vs_user_message,
            @status = 0,
            @remedy = 'Contact EDW team';

        /*Raise error to SQL Agent*/

        SET @vs_user_message = ERROR_MESSAGE();
        SET @vn_error_severity = ERROR_SEVERITY();
        SET @vn_error_state = ERROR_STATE();

        RAISERROR(@vs_user_message, @vn_error_severity, @vn_error_state);

    END CATCH;

