-- Database: EDW_PREPROD
-- Schema: cognos
-- Procedure: usp_load_att_LB


CREATE PROCEDURE cognos.usp_load_att_LB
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
            FROM cognos.att_lb;

            INSERT INTO cognos.att_lb
            (
                be_id,
                lb_cd,
                be_name,
                LB_LGL_NM,
                LB_ADDR_NM,
                LB_ADDR,
                LB_ADDR_LINE1,
                LB_ADDR_LINE2,
                LB_ADDR_LINE3,
                LB_ADDR_LINE4,
                LB_ADDR_LINE5,
                LB_D_AND_B,
                LB_DOM_RGN_CD,
                LB_DOM_RGN_NM,
                LB_DOM_CTRY_CD,
                LB_DOM_CTRY_NM,
                LB_DOM_ST_CD,
                LB_DOM_ST_NM,
                LB_POSTAL_CD,
                LB_FORTUNE_500,
                LB_NAIC,
                LB_MKT_CAP,
                LB_ANN_REV,
                LB_PHONE_NBR,
                LB_FAX_NBR,
                LB_SIC_CD,
                start_date,
                insert_batch_key,
                update_mpd,
                hash_value,
                old_be_id
            )
            SELECT be_id,
                lb_cd,
                be_name,
                LB_LGL_NM,
                LB_ADDR_NM,
                LB_ADDR,
                LB_ADDR_LINE1,
                LB_ADDR_LINE2,
                LB_ADDR_LINE3,
                LB_ADDR_LINE4,
                LB_ADDR_LINE5,
                LB_D_AND_B,
                LB_DOM_RGN_CD,
                LB_DOM_RGN_NM,
                LB_DOM_CTRY_CD,
                LB_DOM_CTRY_NM,
                LB_DOM_ST_CD,
                LB_DOM_ST_NM,
                LB_POSTAL_CD,
                LB_FORTUNE_500,
                LB_NAIC,
                LB_MKT_CAP,
                LB_ANN_REV,
                LB_PHONE_NBR,
                LB_FAX_NBR,
                LB_SIC_CD,
                end_date,
                modify_batch_key,
                update_mpd,
                hash_value,
                old_be_id
            FROM(MERGE cognos.att_lb CM
                USING
            (
                SELECT be_id,
                    be_cd,
                    be_name,
                    LB_LGL_NM,
                    LB_ADDR_NM,
                    LB_ADDR,
                    LB_ADDR_LINE1,
                    LB_ADDR_LINE2,
                    LB_ADDR_LINE3,
                    LB_ADDR_LINE4,
                    LB_ADDR_LINE5,
                    LB_D_AND_B,
                    LB_DOM_RGN_CD,
                    LB_DOM_RGN_NM,
                    LB_DOM_CTRY_CD,
                    LB_DOM_CTRY_NM,
                    LB_DOM_ST_CD,
                    LB_DOM_ST_NM,
                    LB_POSTAL_CD,
                    LB_FORTUNE_500,
                    LB_NAIC,
                    LB_MKT_CAP,
                    LB_ANN_REV,
                    LB_PHONE_NBR,
                    LB_FAX_NBR,
                    LB_SIC_CD,
                    hash_value
                FROM AW_STG.cognos.stage_att_LB
            ) CS
                ON (CM.lb_cd = CS.be_cd)
                WHEN NOT MATCHED THEN
                    INSERT
                    (
                        be_id,
                        lb_cd,
                        be_name,
                        LB_LGL_NM,
                        LB_ADDR_NM,
                        LB_ADDR,
                        LB_ADDR_LINE1,
                        LB_ADDR_LINE2,
                        LB_ADDR_LINE3,
                        LB_ADDR_LINE4,
                        LB_ADDR_LINE5,
                        LB_D_AND_B,
                        LB_DOM_RGN_CD,
                        LB_DOM_RGN_NM,
                        LB_DOM_CTRY_CD,
                        LB_DOM_CTRY_NM,
                        LB_DOM_ST_CD,
                        LB_DOM_ST_NM,
                        LB_POSTAL_CD,
                        LB_FORTUNE_500,
                        LB_NAIC,
                        LB_MKT_CAP,
                        LB_ANN_REV,
                        LB_PHONE_NBR,
                        LB_FAX_NBR,
                        LB_SIC_CD,
                        insert_batch_key,
                        hash_value
                    )
                    VALUES
                    (CS.be_id + @vn_max_key,
                        CS.be_cd,
                        CS.be_name,
                        CS.LB_LGL_NM,
                        CS.LB_ADDR_NM,
                        CS.LB_ADDR,
                        CS.LB_ADDR_LINE1,
                        CS.LB_ADDR_LINE2,
                        CS.LB_ADDR_LINE3,
                        CS.LB_ADDR_LINE4,
                        CS.LB_ADDR_LINE5,
                        CS.LB_D_AND_B,
                        CS.LB_DOM_RGN_CD,
                        CS.LB_DOM_RGN_NM,
                        CS.LB_DOM_CTRY_CD,
                        CS.LB_DOM_CTRY_NM,
                        CS.LB_DOM_ST_CD,
                        CS.LB_DOM_ST_NM,
                        CS.LB_POSTAL_CD,
                        CS.LB_FORTUNE_500,
                        CS.LB_NAIC,
                        CS.LB_MKT_CAP,
                        CS.LB_ANN_REV,
                        CS.LB_PHONE_NBR,
                        CS.LB_FAX_NBR,
                        CS.LB_SIC_CD,
                        @v_batch_key,
                        CS.hash_value
                    )
                WHEN MATCHED AND CM.end_date = '9999-12-31'
                                 AND (CM.hash_value <> CS.hash_value) THEN
                    UPDATE SET CM.modify_batch_key = @v_batch_key,
                        CM.end_date = GETDATE()
                OUTPUT $Action Action_Out,
                     INSERTED.lb_cd,
                     CS.be_name,
                     CS.LB_LGL_NM,
                     CS.LB_ADDR_NM,
                     CS.LB_ADDR,
                     CS.LB_ADDR_LINE1,
                     CS.LB_ADDR_LINE2,
                     CS.LB_ADDR_LINE3,
                     CS.LB_ADDR_LINE4,
                     CS.LB_ADDR_LINE5,
                     CS.LB_D_AND_B,
                     CS.LB_DOM_RGN_CD,
                     CS.LB_DOM_RGN_NM,
                     CS.LB_DOM_CTRY_CD,
                     CS.LB_DOM_CTRY_NM,
                     CS.LB_DOM_ST_CD,
                     CS.LB_DOM_ST_NM,
                     CS.LB_POSTAL_CD,
                     CS.LB_FORTUNE_500,
                     CS.LB_NAIC,
                     CS.LB_MKT_CAP,
                     CS.LB_ANN_REV,
                     CS.LB_PHONE_NBR,
                     CS.LB_FAX_NBR,
                     CS.LB_SIC_CD,
                     CS.hash_value,
                     INSERTED.be_id,
                     INSERTED.old_be_id,
                     @v_batch_key AS modify_batch_key,
                     1 AS update_mpd,
                     INSERTED.end_date) AS MERGE_OUT
            WHERE MERGE_OUT.Action_Out = 'UPDATE';

            /*Gather info for etl_controller*/

            SELECT @v_rows_processed = COUNT(*)
            FROM EDW_PREPROD.cognos.att_lb (NOLOCK)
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
                = 'Error: Loading cognos.att_LB between ' + CAST(@v_last_processed_event_id + 1 AS VARCHAR) + ' and '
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


