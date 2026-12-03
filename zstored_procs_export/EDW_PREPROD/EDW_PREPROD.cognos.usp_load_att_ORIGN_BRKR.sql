-- Database: EDW_PREPROD
-- Schema: cognos
-- Procedure: usp_load_att_ORIGN_BRKR


CREATE PROCEDURE cognos.usp_load_att_ORIGN_BRKR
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
            FROM cognos.att_orign_brkr;

            INSERT INTO cognos.att_orign_brkr
            (
                be_id,
                orign_brkr_cd,
                be_name,
                orign_brkr_general_1,
                orign_brkr_general_2,
                orign_brkr_add_1,
                orign_brkr_add_2,
                orign_brkr_add_3,
                orign_brkr_add_4,
                orign_brkr_add_5,
                orign_brkr_reg,
                orign_brkr_ctry,
                orign_brkr_st,
                orign_brkr_naic,
                orign_brkr_legal_nm,
                orign_brkr_add_name,
                orign_brkr_add,
                orign_brkr_postal_cd,
                orign_brkr_fortune_500,
                orign_brkr_mkt_capital,
                orign_brkr_ann_rev,
                orign_brkr_d_and_b,
                orign_brkr_phone_nbr,
                orign_brkr_ticker,
                orign_brkr_am_best,
                orign_brkr_nfp_flg,
                orign_brkr_fax_nbr,
                orign_brkr_rpii_flg,
                orign_brkr_email,
                orign_brkr_zone,
                start_date,
                insert_batch_key,
                update_mpd,
                hash_value,
                old_be_id
            )
            SELECT be_id,
                orign_brkr_cd,
                be_name,
                orign_brkr_general_1,
                orign_brkr_general_2,
                orign_brkr_add_1,
                orign_brkr_add_2,
                orign_brkr_add_3,
                orign_brkr_add_4,
                orign_brkr_add_5,
                orign_brkr_reg,
                orign_brkr_ctry,
                orign_brkr_st,
                orign_brkr_naic,
                orign_brkr_legal_nm,
                orign_brkr_add_name,
                orign_brkr_add,
                orign_brkr_postal_cd,
                orign_brkr_fortune_500,
                orign_brkr_mkt_capital,
                orign_brkr_ann_rev,
                orign_brkr_d_and_b,
                orign_brkr_phone_nbr,
                orign_brkr_ticker,
                orign_brkr_am_best,
                orign_brkr_nfp_flg,
                orign_brkr_fax_nbr,
                orign_brkr_rpii_flg,
                orign_brkr_email,
                orign_brkr_zone,
                end_date,
                modify_batch_key,
                update_mpd,
                hash_value,
                old_be_id
            FROM(MERGE cognos.att_orign_brkr CM
                USING
            (
                SELECT be_id,
                    be_cd,
                    be_name,
                    ORIGN_BRKR_GENERAL_1,
                    ORIGN_BRKR_GENERAL_2,
                    ORIGN_BRKR_ADD_1,
                    ORIGN_BRKR_ADD_2,
                    ORIGN_BRKR_ADD_3,
                    ORIGN_BRKR_ADD_4,
                    ORIGN_BRKR_ADD_5,
                    ORIGN_BRKR_REG,
                    ORIGN_BRKR_CTRY,
                    ORIGN_BRKR_ST,
                    ORIGN_BRKR_NAIC,
                    ORIGN_BRKR_LEGAL_NM,
                    ORIGN_BRKR_ADD_NAME,
                    ORIGN_BRKR_ADD,
                    ORIGN_BRKR_POSTAL_CD,
                    ORIGN_BRKR_FORTUNE_500,
                    ORIGN_BRKR_MKT_CAPITAL,
                    ORIGN_BRKR_ANN_REV,
                    ORIGN_BRKR_D_AND_B,
                    ORIGN_BRKR_PHONE_NBR,
                    ORIGN_BRKR_TICKER,
                    ORIGN_BRKR_AM_BEST,
                    ORIGN_BRKR_NFP_FLG,
                    ORIGN_BRKR_FAX_NBR,
                    ORIGN_BRKR_RPII_FLG,
                    ORIGN_BRKR_EMAIL,
                    ORIGN_BRKR_ZONE,
                    hash_value
                FROM AW_STG.cognos.stage_att_ORIGN_BRKR
            ) CS
                ON (CM.orign_brkr_cd = CS.be_cd)
                WHEN NOT MATCHED THEN
                    INSERT
                    (
                        be_id,
                        orign_brkr_cd,
                        be_name,
                        orign_brkr_general_1,
                        orign_brkr_general_2,
                        orign_brkr_add_1,
                        orign_brkr_add_2,
                        orign_brkr_add_3,
                        orign_brkr_add_4,
                        orign_brkr_add_5,
                        orign_brkr_reg,
                        orign_brkr_ctry,
                        orign_brkr_st,
                        orign_brkr_naic,
                        orign_brkr_legal_nm,
                        orign_brkr_add_name,
                        orign_brkr_add,
                        orign_brkr_postal_cd,
                        orign_brkr_fortune_500,
                        orign_brkr_mkt_capital,
                        orign_brkr_ann_rev,
                        orign_brkr_d_and_b,
                        orign_brkr_phone_nbr,
                        orign_brkr_ticker,
                        orign_brkr_am_best,
                        orign_brkr_nfp_flg,
                        orign_brkr_fax_nbr,
                        orign_brkr_rpii_flg,
                        orign_brkr_email,
                        orign_brkr_zone,
                        insert_batch_key,
                        hash_value
                    )
                    VALUES
                    (CS.be_id + @vn_max_key,
                        CS.be_cd,
                        CS.be_name,
                        CS.ORIGN_BRKR_GENERAL_1,
                        CS.ORIGN_BRKR_GENERAL_2,
                        CS.ORIGN_BRKR_ADD_1,
                        CS.ORIGN_BRKR_ADD_2,
                        CS.ORIGN_BRKR_ADD_3,
                        CS.ORIGN_BRKR_ADD_4,
                        CS.ORIGN_BRKR_ADD_5,
                        CS.ORIGN_BRKR_REG,
                        CS.ORIGN_BRKR_CTRY,
                        CS.ORIGN_BRKR_ST,
                        CS.ORIGN_BRKR_NAIC,
                        CS.ORIGN_BRKR_LEGAL_NM,
                        CS.ORIGN_BRKR_ADD_NAME,
                        CS.ORIGN_BRKR_ADD,
                        CS.ORIGN_BRKR_POSTAL_CD,
                        CS.ORIGN_BRKR_FORTUNE_500,
                        CS.ORIGN_BRKR_MKT_CAPITAL,
                        CS.ORIGN_BRKR_ANN_REV,
                        CS.ORIGN_BRKR_D_AND_B,
                        CS.ORIGN_BRKR_PHONE_NBR,
                        CS.ORIGN_BRKR_TICKER,
                        CS.ORIGN_BRKR_AM_BEST,
                        CS.ORIGN_BRKR_NFP_FLG,
                        CS.ORIGN_BRKR_FAX_NBR,
                        CS.ORIGN_BRKR_RPII_FLG,
                        CS.ORIGN_BRKR_EMAIL,
                        CS.ORIGN_BRKR_ZONE,
                        @v_batch_key,
                        CS.hash_value
                    )
                WHEN MATCHED AND CM.end_date = '9999-12-31'
                                 AND (CM.hash_value <> CS.hash_value) THEN
                    UPDATE SET CM.modify_batch_key = @v_batch_key,
                        CM.end_date = GETDATE()
                OUTPUT $Action Action_Out,
                     INSERTED.orign_brkr_cd,
                     CS.be_name,
                     CS.ORIGN_BRKR_GENERAL_1,
                     CS.ORIGN_BRKR_GENERAL_2,
                     CS.ORIGN_BRKR_ADD_1,
                     CS.ORIGN_BRKR_ADD_2,
                     CS.ORIGN_BRKR_ADD_3,
                     CS.ORIGN_BRKR_ADD_4,
                     CS.ORIGN_BRKR_ADD_5,
                     CS.ORIGN_BRKR_REG,
                     CS.ORIGN_BRKR_CTRY,
                     CS.ORIGN_BRKR_ST,
                     CS.ORIGN_BRKR_NAIC,
                     CS.ORIGN_BRKR_LEGAL_NM,
                     CS.ORIGN_BRKR_ADD_NAME,
                     CS.ORIGN_BRKR_ADD,
                     CS.ORIGN_BRKR_POSTAL_CD,
                     CS.ORIGN_BRKR_FORTUNE_500,
                     CS.ORIGN_BRKR_MKT_CAPITAL,
                     CS.ORIGN_BRKR_ANN_REV,
                     CS.ORIGN_BRKR_D_AND_B,
                     CS.ORIGN_BRKR_PHONE_NBR,
                     CS.ORIGN_BRKR_TICKER,
                     CS.ORIGN_BRKR_AM_BEST,
                     CS.ORIGN_BRKR_NFP_FLG,
                     CS.ORIGN_BRKR_FAX_NBR,
                     CS.ORIGN_BRKR_RPII_FLG,
                     CS.ORIGN_BRKR_EMAIL,
                     CS.ORIGN_BRKR_ZONE,
                     CS.hash_value,
                     INSERTED.be_id,
                     INSERTED.old_be_id,
                     @v_batch_key AS modify_batch_key,
                     1 AS update_mpd,
                     INSERTED.end_date) AS MERGE_OUT
            WHERE MERGE_OUT.Action_Out = 'UPDATE';

            /*Gather info for etl_controller*/

            SELECT @v_rows_processed = COUNT(*)
            FROM EDW_PREPROD.cognos.att_orign_brkr (NOLOCK)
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
                = 'Error: Loading cognos.att_ORIGN_BRKR between ' + CAST(@v_last_processed_event_id + 1 AS VARCHAR)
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


