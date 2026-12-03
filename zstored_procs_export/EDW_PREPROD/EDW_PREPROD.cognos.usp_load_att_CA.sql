-- Database: EDW_PREPROD
-- Schema: cognos
-- Procedure: usp_load_att_CA


CREATE PROCEDURE cognos.usp_load_att_CA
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
            FROM cognos.att_CA;

            INSERT INTO cognos.att_CA
            (
                be_id,
                CA_cd,
                be_name,
                CA_LGL_NM,
                CA_ADDR_NM,
                CA_ADDR,
                CA_ADDR_LINE1,
                CA_ADDR_LINE2,
                CA_ADDR_LINE3,
                CA_ADDR_LINE4,
                CA_ADDR_LINE5,
                CA_D_AND_B,
                CA_DOM_RGN_CD,
                CA_DOM_RGN_NM,
                CA_DOM_CTRY_CD,
                CA_DOM_CTRY_NM,
                CA_DOM_ST_CD,
                CA_DOM_ST_NM,
                CA_POSTAL_CD,
                CA_FORTUNE_500,
                CA_NAIC,
                CA_MKT_CAP,
                CA_ANN_REV,
                CA_PHONE_NBR,
                CA_FAX_NBR,
                CA_SIC_CD,
                start_date,
                insert_batch_key,
                update_mpd,
                hash_value,
                old_be_id
            )
            SELECT be_id,
                CA_cd,
                be_name,
                CA_LGL_NM,
                CA_ADDR_NM,
                CA_ADDR,
                CA_ADDR_LINE1,
                CA_ADDR_LINE2,
                CA_ADDR_LINE3,
                CA_ADDR_LINE4,
                CA_ADDR_LINE5,
                CA_D_AND_B,
                CA_DOM_RGN_CD,
                CA_DOM_RGN_NM,
                CA_DOM_CTRY_CD,
                CA_DOM_CTRY_NM,
                CA_DOM_ST_CD,
                CA_DOM_ST_NM,
                CA_POSTAL_CD,
                CA_FORTUNE_500,
                CA_NAIC,
                CA_MKT_CAP,
                CA_ANN_REV,
                CA_PHONE_NBR,
                CA_FAX_NBR,
                CA_SIC_CD,
                end_date,
                modify_batch_key,
                update_mpd,
                hash_value,
                old_be_id
            FROM(MERGE cognos.att_CA CM
                USING
            (
                SELECT be_id,
                    be_cd,
                    be_name,
                    CA_LGL_NM,
                    CA_ADDR_NM,
                    CA_ADDR,
                    CA_ADDR_LINE1,
                    CA_ADDR_LINE2,
                    CA_ADDR_LINE3,
                    CA_ADDR_LINE4,
                    CA_ADDR_LINE5,
                    CA_D_AND_B,
                    CA_DOM_RGN_CD,
                    CA_DOM_RGN_NM,
                    CA_DOM_CTRY_CD,
                    CA_DOM_CTRY_NM,
                    CA_DOM_ST_CD,
                    CA_DOM_ST_NM,
                    CA_POSTAL_CD,
                    CA_FORTUNE_500,
                    CA_NAIC,
                    CA_MKT_CAP,
                    CA_ANN_REV,
                    CA_PHONE_NBR,
                    CA_FAX_NBR,
                    CA_SIC_CD,
                    hash_value
                FROM AW_STG.cognos.stage_att_CA
            ) CS
                ON (CM.CA_cd = CS.be_cd)
                WHEN NOT MATCHED THEN
                    INSERT
                    (
                        be_id,
                        CA_cd,
                        be_name,
                        CA_LGL_NM,
                        CA_ADDR_NM,
                        CA_ADDR,
                        CA_ADDR_LINE1,
                        CA_ADDR_LINE2,
                        CA_ADDR_LINE3,
                        CA_ADDR_LINE4,
                        CA_ADDR_LINE5,
                        CA_D_AND_B,
                        CA_DOM_RGN_CD,
                        CA_DOM_RGN_NM,
                        CA_DOM_CTRY_CD,
                        CA_DOM_CTRY_NM,
                        CA_DOM_ST_CD,
                        CA_DOM_ST_NM,
                        CA_POSTAL_CD,
                        CA_FORTUNE_500,
                        CA_NAIC,
                        CA_MKT_CAP,
                        CA_ANN_REV,
                        CA_PHONE_NBR,
                        CA_FAX_NBR,
                        CA_SIC_CD,
                        insert_batch_key,
                        hash_value
                    )
                    VALUES
                    (CS.be_id + @vn_max_key,
                        CS.be_cd,
                        CS.be_name,
                        CS.CA_LGL_NM,
                        CS.CA_ADDR_NM,
                        CS.CA_ADDR,
                        CS.CA_ADDR_LINE1,
                        CS.CA_ADDR_LINE2,
                        CS.CA_ADDR_LINE3,
                        CS.CA_ADDR_LINE4,
                        CS.CA_ADDR_LINE5,
                        CS.CA_D_AND_B,
                        CS.CA_DOM_RGN_CD,
                        CS.CA_DOM_RGN_NM,
                        CS.CA_DOM_CTRY_CD,
                        CS.CA_DOM_CTRY_NM,
                        CS.CA_DOM_ST_CD,
                        CS.CA_DOM_ST_NM,
                        CS.CA_POSTAL_CD,
                        CS.CA_FORTUNE_500,
                        CS.CA_NAIC,
                        CS.CA_MKT_CAP,
                        CS.CA_ANN_REV,
                        CS.CA_PHONE_NBR,
                        CS.CA_FAX_NBR,
                        CS.CA_SIC_CD,
                        @v_batch_key,
                        CS.hash_value
                    )
                WHEN MATCHED AND CM.end_date = '9999-12-31'
                                 AND (CM.hash_value <> CS.hash_value) THEN
                    UPDATE SET CM.modify_batch_key = @v_batch_key,
                        CM.end_date = GETDATE()
                OUTPUT $Action Action_Out,
                     INSERTED.CA_cd,
                     CS.be_name,
                     CS.CA_LGL_NM,
                     CS.CA_ADDR_NM,
                     CS.CA_ADDR,
                     CS.CA_ADDR_LINE1,
                     CS.CA_ADDR_LINE2,
                     CS.CA_ADDR_LINE3,
                     CS.CA_ADDR_LINE4,
                     CS.CA_ADDR_LINE5,
                     CS.CA_D_AND_B,
                     CS.CA_DOM_RGN_CD,
                     CS.CA_DOM_RGN_NM,
                     CS.CA_DOM_CTRY_CD,
                     CS.CA_DOM_CTRY_NM,
                     CS.CA_DOM_ST_CD,
                     CS.CA_DOM_ST_NM,
                     CS.CA_POSTAL_CD,
                     CS.CA_FORTUNE_500,
                     CS.CA_NAIC,
                     CS.CA_MKT_CAP,
                     CS.CA_ANN_REV,
                     CS.CA_PHONE_NBR,
                     CS.CA_FAX_NBR,
                     CS.CA_SIC_CD,
                     CS.hash_value,
                     INSERTED.be_id,
                     INSERTED.old_be_id,
                     @v_batch_key AS modify_batch_key,
                     1 AS update_mpd,
                     INSERTED.end_date) AS MERGE_OUT
            WHERE MERGE_OUT.Action_Out = 'UPDATE';

            /*Gather info for etl_controller*/

            SELECT @v_rows_processed = COUNT(*)
            FROM EDW_PREPROD.cognos.att_brkr (NOLOCK)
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
                = 'Error: Loading cognos.att_CA between ' + CAST(@v_last_processed_event_id + 1 AS VARCHAR) + ' and '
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


