-- Database: EDW_PREPROD
-- Schema: cognos
-- Procedure: usp_load_att_assrd


CREATE PROCEDURE cognos.usp_load_att_assrd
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
            FROM cognos.att_assrd;

            INSERT INTO cognos.att_assrd
            (
                be_id,
                assrd_cd,
                be_name,
                start_date,
                insert_batch_key,
                update_mpd,
                hash_value,
                ASSRD_ADDR_1,
                ASSRD_ADDR_2,
                ASSRD_ADDR_3,
                ASSRD_ADDR_4,
                ASSRD_ADDR_5,
                ASSRD_REG,
                ASSRD_CTRY,
                ASSRD_ST,
                ASSRD_NAIC,
                ASSRD_LEGAL_NM,
                ASSRD_ADDR_NM,
                ASSRD_ADDR,
                ASSRD_POSTAL_CD,
                ASSRD_FORTUNE_500,
                ASSRD_MKT_CAP,
                ASSRD_ANN_REV,
                ASSRD_D_AND_B,
                ASSRD_PHONE_NBR,
                ASSRD_TICKER,
                ASSRD_AM_BEST,
                ASSRD_NFP_FLG,
                ASSRD_FAX_NBR,
                ASSURED_GENERAL_1,
                ASSURED_GENERAL_2,
                ASSURED_TOTAL_REVENUE,
                ASSR_RPII_FLG,
                old_be_id
            )
            SELECT be_id,
                assrd_cd,
                be_name,
                end_date,
                modify_batch_key,
                update_mpd,
                hash_value,
                ASSRD_ADDR_1,
                ASSRD_ADDR_2,
                ASSRD_ADDR_3,
                ASSRD_ADDR_4,
                ASSRD_ADDR_5,
                ASSRD_REG,
                ASSRD_CTRY,
                ASSRD_ST,
                ASSRD_NAIC,
                ASSRD_LEGAL_NM,
                ASSRD_ADDR_NM,
                ASSRD_ADDR,
                ASSRD_POSTAL_CD,
                ASSRD_FORTUNE_500,
                ASSRD_MKT_CAP,
                ASSRD_ANN_REV,
                ASSRD_D_AND_B,
                ASSRD_PHONE_NBR,
                ASSRD_TICKER,
                ASSRD_AM_BEST,
                ASSRD_NFP_FLG,
                ASSRD_FAX_NBR,
                ASSURED_GENERAL_1,
                ASSURED_GENERAL_2,
                ASSURED_TOTAL_REVENUE,
                ASSR_RPII_FLG,
                old_be_id
            FROM(MERGE cognos.att_assrd CM
                USING
            (
                SELECT be_id,
                    be_cd,
                    be_name,
                    hash_value,
                    ASSRD_ADDR_1,
                    ASSRD_ADDR_2,
                    ASSRD_ADDR_3,
                    ASSRD_ADDR_4,
                    ASSRD_ADDR_5,
                    ASSRD_REG,
                    ASSRD_CTRY,
                    ASSRD_ST,
                    ASSRD_NAIC,
                    ASSRD_LEGAL_NM,
                    ASSRD_ADDR_NM,
                    ASSRD_ADDR,
                    ASSRD_POSTAL_CD,
                    ASSRD_FORTUNE_500,
                    ASSRD_MKT_CAP,
                    ASSRD_ANN_REV,
                    ASSRD_D_AND_B,
                    ASSRD_PHONE_NBR,
                    ASSRD_TICKER,
                    ASSRD_AM_BEST,
                    ASSRD_NFP_FLG,
                    ASSRD_FAX_NBR,
                    ASSURED_GENERAL_1,
                    ASSURED_GENERAL_2,
                    ASSURED_TOTAL_REVENUE,
                    ASSR_RPII_FLG
                FROM AW_STG.cognos.stage_att_assrd
            ) CS
                ON (CM.assrd_cd = CS.be_cd)
                WHEN NOT MATCHED THEN
                    INSERT
                    (
                        be_id,
                        assrd_cd,
                        be_name,
                        insert_batch_key,
                        hash_value,
                        ASSRD_ADDR_1,
                        ASSRD_ADDR_2,
                        ASSRD_ADDR_3,
                        ASSRD_ADDR_4,
                        ASSRD_ADDR_5,
                        ASSRD_REG,
                        ASSRD_CTRY,
                        ASSRD_ST,
                        ASSRD_NAIC,
                        ASSRD_LEGAL_NM,
                        ASSRD_ADDR_NM,
                        ASSRD_ADDR,
                        ASSRD_POSTAL_CD,
                        ASSRD_FORTUNE_500,
                        ASSRD_MKT_CAP,
                        ASSRD_ANN_REV,
                        ASSRD_D_AND_B,
                        ASSRD_PHONE_NBR,
                        ASSRD_TICKER,
                        ASSRD_AM_BEST,
                        ASSRD_NFP_FLG,
                        ASSRD_FAX_NBR,
                        ASSURED_GENERAL_1,
                        ASSURED_GENERAL_2,
                        ASSURED_TOTAL_REVENUE,
                        ASSR_RPII_FLG
                    )
                    VALUES
                    (CS.be_id + @vn_max_key,
                        CS.be_cd,
                        CS.be_name,
                        @v_batch_key,
                        CS.hash_value,
                        CS.ASSRD_ADDR_1,
                        CS.ASSRD_ADDR_2,
                        CS.ASSRD_ADDR_3,
                        CS.ASSRD_ADDR_4,
                        CS.ASSRD_ADDR_5,
                        CS.ASSRD_REG,
                        CS.ASSRD_CTRY,
                        CS.ASSRD_ST,
                        CS.ASSRD_NAIC,
                        CS.ASSRD_LEGAL_NM,
                        CS.ASSRD_ADDR_NM,
                        CS.ASSRD_ADDR,
                        CS.ASSRD_POSTAL_CD,
                        CS.ASSRD_FORTUNE_500,
                        CS.ASSRD_MKT_CAP,
                        CS.ASSRD_ANN_REV,
                        CS.ASSRD_D_AND_B,
                        CS.ASSRD_PHONE_NBR,
                        CS.ASSRD_TICKER,
                        CS.ASSRD_AM_BEST,
                        CS.ASSRD_NFP_FLG,
                        CS.ASSRD_FAX_NBR,
                        CS.ASSURED_GENERAL_1,
                        CS.ASSURED_GENERAL_2,
                        CS.ASSURED_TOTAL_REVENUE,
                        CS.ASSR_RPII_FLG
                    )
                WHEN MATCHED AND CM.end_date = '9999-12-31'
                                 AND (CM.hash_value <> CS.hash_value) THEN
                    UPDATE SET CM.modify_batch_key = @v_batch_key,
                        CM.end_date = GETDATE()
                OUTPUT $Action Action_Out,
                     INSERTED.assrd_cd,
                     CS.be_name,
                     CS.hash_value,
                     INSERTED.be_id,
                     @v_batch_key AS modify_batch_key,
                     1 AS update_mpd,
                     INSERTED.end_date,
                     Inserted.old_be_id,
                     CS.ASSRD_ADDR_1,
                     CS.ASSRD_ADDR_2,
                     CS.ASSRD_ADDR_3,
                     CS.ASSRD_ADDR_4,
                     CS.ASSRD_ADDR_5,
                     CS.ASSRD_REG,
                     CS.ASSRD_CTRY,
                     CS.ASSRD_ST,
                     CS.ASSRD_NAIC,
                     CS.ASSRD_LEGAL_NM,
                     CS.ASSRD_ADDR_NM,
                     CS.ASSRD_ADDR,
                     CS.ASSRD_POSTAL_CD,
                     CS.ASSRD_FORTUNE_500,
                     CS.ASSRD_MKT_CAP,
                     CS.ASSRD_ANN_REV,
                     CS.ASSRD_D_AND_B,
                     CS.ASSRD_PHONE_NBR,
                     CS.ASSRD_TICKER,
                     CS.ASSRD_AM_BEST,
                     CS.ASSRD_NFP_FLG,
                     CS.ASSRD_FAX_NBR,
                     CS.ASSURED_GENERAL_1,
                     CS.ASSURED_GENERAL_2,
                     CS.ASSURED_TOTAL_REVENUE,
                     CS.ASSR_RPII_FLG) AS MERGE_OUT
            WHERE MERGE_OUT.Action_Out = 'UPDATE';

            /*Gather info for etl_controller*/

            SELECT @v_rows_processed = COUNT(*)
            FROM EDW_PREPROD.cognos.att_assrd (NOLOCK)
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
                = 'Error: Loading cognos.att_assrd between ' + CAST(@v_last_processed_event_id + 1 AS VARCHAR)
                  + ' and ' + CAST(@v_max_event_id AS VARCHAR) + '.';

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

