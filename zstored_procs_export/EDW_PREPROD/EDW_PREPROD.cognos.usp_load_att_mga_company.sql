-- Database: EDW_PREPROD
-- Schema: cognos
-- Procedure: usp_load_att_mga_company



CREATE PROCEDURE cognos.usp_load_att_mga_company
AS
    SET NOCOUNT ON;
    SET ANSI_WARNINGS OFF;

    DECLARE @v_process_name VARCHAR(100),
        @v_last_processed_event_id BIGINT,
        @v_max_event_id BIGINT,
        @v_process_start_datetime DATETIME,
        @v_process_end_datetime DATETIME,
        @v_data_datetime DATETIME,
        @v_rows_processed BIGINT,
        @v_user_message VARCHAR(8000),
        @v_error INT,
        @v_error_severity INT,
        @v_error_state INT,
        @v_object_name VARCHAR(50);

    SET @v_error = 0;
    SET @v_process_name = OBJECT_SCHEMA_NAME(@@PROCID) + '.' + OBJECT_NAME(@@PROCID);
    SET @v_rows_processed = 0;
    SET @v_process_start_datetime = CURRENT_TIMESTAMP;

    BEGIN

        BEGIN TRY

            BEGIN TRANSACTION;

            DECLARE @vn_max_key INT,
                @v_batch_key INT = 0;

            SELECT @vn_max_key = ISNULL(MAX(be_id), 0)
            FROM cognos.att_mga_company;

            INSERT INTO cognos.att_mga_company
            (
                be_id,
                BE_NAME, 
                MGA_COMPANY_CD,
                --MGA_COUNTRY,
                --MGA_STATE,
                MGA_ADDR_1,
                MGA_ADDR_2,
                MGA_ADDR_3,
                MGA_CITY,
                MGA_NAIC,
                MGA_PARENT_KEY,
                MGA_PROD_KEY,
                MGA_PROD_NBR,
                MGA_STATUS_FLG,
                MGA_TAX_ID,
                MGA_PHONE,
                MGA_ZIP,
                --source_key, 
                start_date, 
                insert_batch_key, 
                update_mc, 
                hash_value, 
                old_be_id
            )
            SELECT be_id,
                BE_NAME, 
                MGA_COMPANY_CD,
                --MGA_COUNTRY,
                --MGA_STATE,
                MGA_ADDR_1,
                MGA_ADDR_2,
                MGA_ADDR_3,
                MGA_CITY,
                MGA_NAIC,
                MGA_PARENT_KEY,
                MGA_PROD_KEY,
                MGA_PROD_NBR,
                MGA_STATUS_FLG,
                MGA_TAX_ID,
                MGA_PHONE,
                MGA_ZIP,
                --source_key, 
                end_date, 
                modify_batch_key,
                update_mc, 
                hash_value, 
                old_be_id
            FROM(MERGE cognos.att_mga_company CM
                USING
            (
                SELECT be_id,
                    be_cd AS MGA_COMPANY_CD,
                    --MGA_COUNTRY,
                    --MGA_STATE,
                    MGA_ADDR_1,
                    MGA_ADDR_2,
                    MGA_ADDR_3,
                    MGA_CITY,
                    MGA_NAIC,
                    MGA_PARENT_KEY,
                    MGA_PROD_KEY,
                    MGA_PROD_NBR,
                    MGA_STATUS_FLG,
                    MGA_TAX_ID,
                    MGA_PHONE,
                    MGA_ZIP,
                    BE_NAME, 
                    hash_value
                FROM AW_STG.cognos.stage_att_mga_company
				WHERE be_cd IS NOT null
            ) CS
                ON
                (
                    CM.MGA_COMPANY_CD = CS.MGA_COMPANY_CD
                    --AND CM.source_key = CS.source_key
                )
                WHEN NOT MATCHED THEN
                    INSERT
                    (
                        be_id,
                        --be_cd,
                        be_name,
                        MGA_COMPANY_CD,
                        --MGA_COUNTRY,
                        --MGA_STATE,
                        MGA_ADDR_1,
                        MGA_ADDR_2,
                        MGA_ADDR_3,
                        MGA_CITY,
                        MGA_NAIC,
                        MGA_PARENT_KEY,
                        MGA_PROD_KEY,
                        MGA_PROD_NBR,
                        MGA_STATUS_FLG,
                        MGA_TAX_ID,
                        MGA_PHONE,
                        MGA_ZIP,
                        insert_batch_key,
                        hash_value,
                        old_be_id--,
                        --source_key
                    )
                    VALUES
                    (CS.be_id + @vn_max_key,
                        --CS.be_cd,
                        CS.BE_NAME,
                        MGA_COMPANY_CD,
                        --MGA_COUNTRY,
                        --MGA_STATE,
                        MGA_ADDR_1,
                        MGA_ADDR_2,
                        MGA_ADDR_3,
                        MGA_CITY,
                        MGA_NAIC,
                        MGA_PARENT_KEY,
                        MGA_PROD_KEY,
                        MGA_PROD_NBR,
                        MGA_STATUS_FLG,
                        MGA_TAX_ID,
                        MGA_PHONE,
                        MGA_ZIP,
                        @v_batch_key,
                        CS.hash_value,
                        --'P' + CAST(CS.be_id as varchar) -- old_be_id
                        'P' + CAST((CS.be_id + @vn_max_key) as varchar)--,
                        --CS.source_key
                    )
                WHEN MATCHED AND CM.end_date = '9999-12-31'
                                 AND (CM.hash_value <> CS.hash_value) THEN
                    UPDATE SET CM.modify_batch_key = @v_batch_key,
                        CM.end_date = GETDATE()
                OUTPUT $Action Action_Out,
                     INSERTED.MGA_COMPANY_CD,
                     CS.BE_NAME,
                     --CS.MGA_COUNTRY,
                     --CS.MGA_STATE,
                     CS.MGA_ADDR_1,
                     CS.MGA_ADDR_2,
                     CS.MGA_ADDR_3,
                     CS.MGA_CITY,
    --               CS.MGA_COMPANY_NAME,
                     CS.MGA_NAIC,
                     CS.MGA_PARENT_KEY,
                     CS.MGA_PROD_KEY,
                     CS.MGA_PROD_NBR,
                     CS.MGA_STATUS_FLG,
                     CS.MGA_TAX_ID,
                     CS.MGA_PHONE,
                     CS.MGA_ZIP,
                     CS.hash_value,
                     INSERTED.be_id,
                     --INSERTED.old_be_id,
                     @v_batch_key AS modify_batch_key,
                     1 AS update_mc,
                     INSERTED.end_date--,
                     --CS.source_key
                     ,INSERTED.old_be_id
                     ) AS MERGE_OUT
            WHERE MERGE_OUT.Action_Out = 'UPDATE'
        OPTION  ( MAXDOP 8 );

            /*Gather info for etl_controller*/

            SELECT @v_rows_processed = COUNT(*)
            FROM EDW_PREPROD.cognos.att_mga_company (NOLOCK)
            WHERE start_date >= @v_process_start_datetime
                  OR end_date >= @v_process_start_datetime;

            SET @v_last_processed_event_id = SCOPE_IDENTITY();
            SET @v_process_end_datetime = CURRENT_TIMESTAMP;
            SELECT @v_max_event_id = ISNULL(@v_last_processed_event_id,
                                               @v_max_event_id
                                           );

            /*Update etl_controller:*/

            EXEC ETL.dbo.update_etl_controller @ps_process_name = @v_process_name,
                @pn_rows_processed = @v_rows_processed,
                @pdt_data_datetime = @v_data_datetime,
                @pdt_process_start_datetime = @v_process_start_datetime,
                @pdt_process_end_datetime = @v_process_end_datetime,
                @pn_error_number = @v_error,
                @ps_comment = NULL,
                @pn_max_processed_event_id = @v_max_event_id;


            COMMIT TRANSACTION;

        END TRY
        BEGIN CATCH

            IF @@TRANCOUNT > 0
            BEGIN
                ROLLBACK TRANSACTION;
            END;

            SET @v_process_end_datetime = CURRENT_TIMESTAMP;

            SET @v_user_message
                = 'Error: Loading cognos.att_mga_company between ' + CAST(@v_last_processed_event_id + 1 AS VARCHAR) + ' and '
                  + CAST(@v_max_event_id AS VARCHAR) + '.';

            /*Update etl_controller:*/

            EXEC ETL.dbo.update_etl_controller @ps_process_name = @v_process_name,
                @pn_rows_processed = @v_rows_processed,
                @pdt_process_start_datetime = @v_process_start_datetime,
                @pdt_data_datetime = @v_data_datetime,
                @pdt_process_end_datetime = @v_process_end_datetime,
                @pn_error_number = @v_error,
                @ps_comment = @v_user_message,
                @pn_max_processed_event_id = @v_max_event_id;

            /*Log error in error_log table */

            EXEC ETL.dbo.insert_error_log @process_name = @v_process_name,
                @object_name = @v_object_name,
                @user_message = @v_user_message,
                @status = 0,
                @remedy = 'Contact EDW team';

            /*Raise error to SQL Agent*/

            SET @v_user_message = ERROR_MESSAGE();
            SET @v_error_severity = ERROR_SEVERITY();
            SET @v_error_state = ERROR_STATE();

            RAISERROR(@v_user_message, @v_error_severity, @v_error_state);

        END CATCH;

    END;

