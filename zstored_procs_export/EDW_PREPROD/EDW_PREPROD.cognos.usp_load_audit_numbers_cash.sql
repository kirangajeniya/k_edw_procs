-- Database: EDW_PREPROD
-- Schema: cognos
-- Procedure: usp_load_audit_numbers_cash



CREATE PROCEDURE [cognos].[usp_load_audit_numbers_cash] (@source_key INT)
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

		--Premium Sinapore
		IF @source_key =5
        BEGIN

            INSERT  INTO EDW_PREPROD.cognos.audit_numbers
                    ( source_key ,
                      hash_byte_audit_number ,
                      datetime_inserted ,
                      fact_type ,
                      concatenated_source_value
                    )
                    SELECT  TDS.source_key ,
                            AuditNumber AS hash_byte_audit_number ,
                            GETDATE() AS datetime_inserted ,
                            'cash' AS fact_type ,
                            TDS.Concatenated_Unique_Identifier AS concatenated_source_value
                    FROM    EDW_Staging.premium_sg.TDS_Account TDS
                            LEFT OUTER JOIN EDW_PREPROD.cognos.audit_numbers ADT ON TDS.source_key = ADT.source_key
                                                              AND TDS.AuditNumber = ADT.hash_byte_audit_number
                                                              AND ADT.fact_type = 'cash'
                    WHERE   TDS.source_key = @source_key
                            AND ADT.hash_byte_audit_number IS NULL;

            SET @vn_rows_processed = @@ROWCOUNT;

            UPDATE  t
            SET     t.EDW_Audit_Number = s.edw_audit_number
            FROM    EDW_Staging.premium_sg.TDS_Account t
                    INNER JOIN EDW_PREPROD.cognos.audit_numbers s ON s.source_key = t.source_key
                                                              AND t.AuditNumber = s.hash_byte_audit_number
            WHERE   s.source_key = @source_key
                    AND s.fact_type = 'cash';


        END;

		--for firstgen--
        IF @source_key IN ( 9,10 )
        BEGIN

            INSERT  INTO EDW_PREPROD.cognos.audit_numbers
                    ( source_key ,
                      hash_byte_audit_number ,
                      datetime_inserted ,
                      fact_type ,
                      concatenated_source_value
                    )
                    SELECT  TDS.source_key ,
                            AuditNumber AS hash_byte_audit_number ,
                            GETDATE() AS datetime_inserted ,
                            'cash' AS fact_type ,
                            TDS.Concatenated_Unique_Identifier AS concatenated_source_value
                    FROM    EDW_Staging.FGEN.TDS_Account TDS
                            LEFT OUTER JOIN EDW_PREPROD.cognos.audit_numbers ADT ON TDS.source_key = ADT.source_key
                                                              AND TDS.AuditNumber = ADT.hash_byte_audit_number
                                                              AND ADT.fact_type = 'cash'
                    WHERE   TDS.source_key = @source_key
                            AND ADT.hash_byte_audit_number IS NULL;

            SET @vn_rows_processed = @@ROWCOUNT;

            UPDATE  t
            SET     EDW_Audit_Number = s.edw_audit_number
            FROM    EDW_Staging.FGEN.TDS_Account t
                    INNER JOIN EDW_PREPROD.cognos.audit_numbers s ON s.source_key = t.source_key
                                                              AND t.AuditNumber = s.hash_byte_audit_number
            WHERE   s.source_key = @source_key
                    AND s.fact_type = 'cash';


        END;
	
        --WEBSURE
        IF @source_key IN ( 11 )
        BEGIN

            INSERT  INTO EDW_PREPROD.cognos.audit_numbers
                    ( source_key ,
                      hash_byte_audit_number ,
                      datetime_inserted ,
                      fact_type ,
                      concatenated_source_value
                    )
                    SELECT  TDS.source_key ,
                            AuditNumber AS hash_byte_audit_number ,
                            GETDATE() AS datetime_inserted ,
                            'cash' AS fact_type ,
                            TDS.Concatenated_Unique_Identifier AS concatenated_source_value
                    FROM    EDW_Staging.websure.TDS_Account TDS
                            LEFT OUTER JOIN EDW_PREPROD.cognos.audit_numbers ADT ON TDS.source_key = ADT.source_key
                                                              AND TDS.AuditNumber = ADT.hash_byte_audit_number
                                                              AND ADT.fact_type = 'cash'
                    WHERE   TDS.source_key = @source_key
                            AND ADT.hash_byte_audit_number IS NULL;

            SET @vn_rows_processed = @@ROWCOUNT;

            UPDATE  t
            SET     EDW_Audit_Number = s.edw_audit_number
            FROM    EDW_Staging.websure.TDS_Account t
                    INNER JOIN EDW_PREPROD.cognos.audit_numbers s ON s.source_key = t.source_key
                                                              AND t.AuditNumber = s.hash_byte_audit_number
            WHERE   s.source_key = @source_key
                    AND s.fact_type = 'cash';


        END;

		IF @source_key IN ( 7 )
        BEGIN

            INSERT  INTO EDW_PREPROD.cognos.audit_numbers
                    ( source_key ,
                      hash_byte_audit_number ,
                      datetime_inserted ,
                      fact_type ,
                      concatenated_source_value
                    )
                    SELECT  TDS.source_key ,
                            AuditNumber AS hash_byte_audit_number ,
                            GETDATE() AS datetime_inserted ,
                            'cash' AS fact_type ,
                            TDS.Concatenated_Unique_Identifier AS concatenated_source_value
                    FROM    EDW_Staging.premium_hk.tds_account AS TDS
                            LEFT OUTER JOIN EDW_PREPROD.cognos.audit_numbers ADT ON TDS.source_key = ADT.source_key
                                                              AND TDS.AuditNumber = ADT.hash_byte_audit_number
                                                              AND ADT.fact_type = 'cash'
                    WHERE   TDS.source_key = @source_key
                            AND ADT.hash_byte_audit_number IS NULL;

            SET @vn_rows_processed = @@ROWCOUNT;

            UPDATE  t
            SET     EDW_Audit_Number = s.edw_audit_number
            FROM    EDW_Staging.premium_hk.tds_account AS t
                    INNER JOIN EDW_PREPROD.cognos.audit_numbers s ON s.source_key = t.source_key
                                                              AND t.AuditNumber = s.hash_byte_audit_number
            WHERE   s.source_key = @source_key
                    AND s.fact_type = 'cash';


        END;

		IF @source_key IN ( 6 )
        BEGIN

            INSERT  INTO EDW_PREPROD.cognos.audit_numbers
                    ( source_key ,
                      hash_byte_audit_number ,
                      datetime_inserted ,
                      fact_type ,
                      concatenated_source_value
                    )
                    SELECT  TDS.source_key ,
                            AuditNumber AS hash_byte_audit_number ,
                            GETDATE() AS datetime_inserted ,
                            'cash' AS fact_type ,
                            TDS.Concatenated_Unique_Identifier AS concatenated_source_value
                    FROM    EDW_Staging.premium_lb.tds_account AS TDS
                            LEFT OUTER JOIN EDW_PREPROD.cognos.audit_numbers ADT ON TDS.source_key = ADT.source_key
                                                              AND TDS.AuditNumber = ADT.hash_byte_audit_number
                                                              AND ADT.fact_type = 'cash'
                    WHERE   TDS.source_key = @source_key
                            AND ADT.hash_byte_audit_number IS NULL;

            SET @vn_rows_processed = @@ROWCOUNT;

            UPDATE  t
            SET     EDW_Audit_Number = s.edw_audit_number
            FROM    EDW_Staging.premium_lb.tds_account AS t
                    INNER JOIN EDW_PREPROD.cognos.audit_numbers s ON s.source_key = t.source_key
                                                              AND t.AuditNumber = s.hash_byte_audit_number
            WHERE   s.source_key = @source_key
                    AND s.fact_type = 'cash';


        END;

        --Genius
        IF @source_key IN ( 2 )
        BEGIN

            INSERT  INTO EDW_PREPROD.cognos.audit_numbers
                    ( source_key ,
                      hash_byte_audit_number ,
                      datetime_inserted ,
                      fact_type ,
                      concatenated_source_value
                    )
                    SELECT  TDS.source_key ,
                            CAST(tds.AuditNumber as varchar) AS hash_byte_audit_number ,
                            GETDATE() AS datetime_inserted ,
                            'cash' AS fact_type ,
                            TDS.concatenated_audit_string AS concatenated_source_value
                 FROM    EDW_Staging.genius.TDS_Account TDS
                            LEFT OUTER JOIN EDW_PREPROD.cognos.audit_numbers ADT ON TDS.source_key = ADT.source_key
                                                              AND CAST(tds.AuditNumber as varchar) = ADT.hash_byte_audit_number
                                                              AND ADT.fact_type = 'cash'
                    WHERE   TDS.source_key = @source_key
                            AND ADT.hash_byte_audit_number IS NULL;
                                    
            SET @vn_rows_processed = @@ROWCOUNT;

            UPDATE  t
            SET     EDW_Audit_Number = s.edw_audit_number
            FROM    EDW_Staging.genius.TDS_Account t
                    INNER JOIN EDW_PREPROD.cognos.audit_numbers s ON s.source_key = t.source_key
                                                              AND CAST(t.AuditNumber as varchar) = s.hash_byte_audit_number
            WHERE   s.source_key = @source_key
                    AND s.fact_type = 'cash';

        END;

        --Openbox
        IF @source_key IN ( 1 )
        BEGIN

            INSERT  INTO EDW_PREPROD.cognos.audit_numbers
                    ( source_key ,
                      hash_byte_audit_number ,
                      datetime_inserted ,
                      fact_type ,
                      concatenated_source_value
                    )
                    SELECT  TDS.source_key ,
                            CAST(tds.AuditNumber as varchar) AS hash_byte_audit_number ,
                            GETDATE() AS datetime_inserted ,
                            'cash' AS fact_type ,
                            TDS.concatenated_audit_string AS concatenated_source_value
                 FROM    EDW_Staging.openbox.TDS_Account TDS
                            LEFT OUTER JOIN EDW_PREPROD.cognos.audit_numbers ADT ON TDS.source_key = ADT.source_key
                                                              AND CAST(tds.AuditNumber as varchar) = ADT.hash_byte_audit_number
                                                              AND ADT.fact_type = 'cash'
                    WHERE   TDS.source_key = @source_key
                            AND ADT.hash_byte_audit_number IS NULL;
                                    
            SET @vn_rows_processed = @@ROWCOUNT;

            UPDATE  t
            SET     EDW_Audit_Number = s.edw_audit_number
            FROM    EDW_Staging.openbox.TDS_Account t
                    INNER JOIN EDW_PREPROD.cognos.audit_numbers s ON s.source_key = t.source_key
                                                              AND CAST(t.AuditNumber as varchar) = s.hash_byte_audit_number
            WHERE   s.source_key = @source_key
                    AND s.fact_type = 'cash';

        END;


		--Premium Australia
		IF @source_key =18
        BEGIN

            INSERT  INTO EDW_PREPROD.cognos.audit_numbers
                    ( source_key ,
                      hash_byte_audit_number ,
                      datetime_inserted ,
                      fact_type ,
                      concatenated_source_value
                    )
                    SELECT  TDS.source_key ,
                            AuditNumber AS hash_byte_audit_number ,
                            GETDATE() AS datetime_inserted ,
                            'cash' AS fact_type ,
                            TDS.Concatenated_Unique_Identifier AS concatenated_source_value
                    FROM    EDW_Staging.premium_au.TDS_Account TDS
                            LEFT OUTER JOIN EDW_PREPROD.cognos.audit_numbers ADT ON TDS.source_key = ADT.source_key
                                                              AND TDS.AuditNumber = ADT.hash_byte_audit_number
                                                              AND ADT.fact_type = 'cash'
                    WHERE   TDS.source_key = @source_key
                            AND ADT.hash_byte_audit_number IS NULL;

            SET @vn_rows_processed = @@ROWCOUNT;

            UPDATE  t
            SET     t.EDW_Audit_Number = s.edw_audit_number
            FROM    EDW_Staging.premium_au.TDS_Account t
                    INNER JOIN EDW_PREPROD.cognos.audit_numbers s ON s.source_key = t.source_key
                                                              AND t.AuditNumber = s.hash_byte_audit_number
            WHERE   s.source_key = @source_key
                    AND s.fact_type = 'cash';

        END;
		--eBao
		IF @source_key = 17
        BEGIN

            INSERT  INTO EDW_PREPROD.cognos.audit_numbers
                    ( source_key ,
                      hash_byte_audit_number ,
                      datetime_inserted ,
                      fact_type ,
                      concatenated_source_value
                    )
                    SELECT  TDS.source_key ,
                            AuditNumber AS hash_byte_audit_number ,
                            GETDATE() AS datetime_inserted ,
                            'cash' AS fact_type ,
                            TDS.Concatenated_Unique_Identifier AS concatenated_source_value
                    FROM    EDW_Staging.eBao.TDS_Account TDS
                            LEFT OUTER JOIN EDW_PREPROD.cognos.audit_numbers ADT ON TDS.source_key = ADT.source_key
                                                              AND TDS.AuditNumber = ADT.hash_byte_audit_number
                                                              AND ADT.fact_type = 'cash'
                    WHERE   TDS.source_key = @source_key
                            AND ADT.hash_byte_audit_number IS NULL;

            SET @vn_rows_processed = @@ROWCOUNT;

            UPDATE  t
            SET     t.EDW_Audit_Number = s.edw_audit_number
            FROM    EDW_Staging.eBao.TDS_Account t
                    INNER JOIN EDW_PREPROD.cognos.audit_numbers s ON s.source_key = t.source_key
                                                              AND t.AuditNumber = s.hash_byte_audit_number
            WHERE   s.source_key = @source_key
                    AND s.fact_type = 'cash';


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
            @pn_max_processed_event_id = @vn_max_event_id;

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
            @pn_max_processed_event_id = @vn_max_event_id;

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
