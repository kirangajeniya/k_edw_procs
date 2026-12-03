-- Database: EDW_PREPROD
-- Schema: cognos
-- Procedure: usp_load_att_PAYEE


CREATE PROCEDURE cognos.usp_load_att_PAYEE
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
            FROM cognos.att_payee;

            INSERT INTO cognos.att_payee
            (
                be_id,
                payee_cd,
                be_name,
                payee_legel_nm,
                payee_addr_nm,
                payee_addr,
                payee_addr_ln_1,
                payee_addr_ln_2,
                payee_addr_ln_3,
                payee_addr_ln_4,
                payee_addr_ln_5,
                payee_reg,
                payee_ctry,
                payee_st,
                payee_post_cd,
                payee_fort_500,
                payee_naic,
                payee_mkt_cap,
                payee_ann_rev,
                payee_d_and_b,
                payee_phone_nbr,
                payee_fax_nbr,
                payee_sic_cd,
                payee_ticker,
                payee_am_best_rating,
                start_date,
                insert_batch_key,
                update_mpd,
                hash_value,
                old_be_id
            )
            SELECT be_id,
                payee_cd,
                be_name,
                payee_legel_nm,
                payee_addr_nm,
                payee_addr,
                payee_addr_ln_1,
                payee_addr_ln_2,
                payee_addr_ln_3,
                payee_addr_ln_4,
                payee_addr_ln_5,
                payee_reg,
                payee_ctry,
                payee_st,
                payee_post_cd,
                payee_fort_500,
                payee_naic,
                payee_mkt_cap,
                payee_ann_rev,
                payee_d_and_b,
                payee_phone_nbr,
                payee_fax_nbr,
                payee_sic_cd,
                payee_ticker,
                payee_am_best_rating,
                end_date,
                modify_batch_key,
                update_mpd,
                hash_value,
                old_be_id
            FROM(MERGE cognos.att_payee CM
                USING
            (
                SELECT be_id,
                    be_cd,
                    be_name,
                    PAYEE_LEGEL_NM,
                    PAYEE_ADDR_NM,
                    PAYEE_ADDR,
                    PAYEE_ADDR_LN_1,
                    PAYEE_ADDR_LN_2,
                    PAYEE_ADDR_LN_3,
                    PAYEE_ADDR_LN_4,
                    PAYEE_ADDR_LN_5,
                    PAYEE_REG,
                    PAYEE_CTRY,
                    PAYEE_ST,
                    PAYEE_POST_CD,
                    PAYEE_FORT_500,
                    PAYEE_NAIC,
                    PAYEE_MKT_CAP,
                    PAYEE_ANN_REV,
                    PAYEE_D_AND_B,
                    PAYEE_PHONE_NBR,
                    PAYEE_FAX_NBR,
                    PAYEE_SIC_CD,
                    PAYEE_TICKER,
                    PAYEE_AM_BEST_RATING,
                    hash_value
                FROM AW_STG.cognos.stage_att_PAYEE
            ) CS
                ON (CM.payee_cd = CS.be_cd)
                WHEN NOT MATCHED THEN
                    INSERT
                    (
                        be_id,
                        payee_cd,
                        be_name,
                        payee_legel_nm,
                        payee_addr_nm,
                        payee_addr,
                        payee_addr_ln_1,
                        payee_addr_ln_2,
                        payee_addr_ln_3,
                        payee_addr_ln_4,
                        payee_addr_ln_5,
                        payee_reg,
                        payee_ctry,
                        payee_st,
                        payee_post_cd,
                        payee_fort_500,
                        payee_naic,
                        payee_mkt_cap,
                        payee_ann_rev,
                        payee_d_and_b,
                        payee_phone_nbr,
                        payee_fax_nbr,
                        payee_sic_cd,
                        payee_ticker,
                        payee_am_best_rating,
                        insert_batch_key,
                        hash_value
                    )
                    VALUES
                    (CS.be_id + @vn_max_key,
                        CS.be_cd,
                        CS.be_name,
                        CS.PAYEE_LEGEL_NM,
                        CS.PAYEE_ADDR_NM,
                        CS.PAYEE_ADDR,
                        CS.PAYEE_ADDR_LN_1,
                        CS.PAYEE_ADDR_LN_2,
                        CS.PAYEE_ADDR_LN_3,
                        CS.PAYEE_ADDR_LN_4,
                        CS.PAYEE_ADDR_LN_5,
                        CS.PAYEE_REG,
                        CS.PAYEE_CTRY,
                        CS.PAYEE_ST,
                        CS.PAYEE_POST_CD,
                        CS.PAYEE_FORT_500,
                        CS.PAYEE_NAIC,
                        CS.PAYEE_MKT_CAP,
                        CS.PAYEE_ANN_REV,
                        CS.PAYEE_D_AND_B,
                        CS.PAYEE_PHONE_NBR,
                        CS.PAYEE_FAX_NBR,
                        CS.PAYEE_SIC_CD,
                        CS.PAYEE_TICKER,
                        CS.PAYEE_AM_BEST_RATING,
                        @v_batch_key,
                        CS.hash_value
                    )
                WHEN MATCHED AND CM.end_date = '9999-12-31'
                                 AND (CM.hash_value <> CS.hash_value) THEN
                    UPDATE SET CM.modify_batch_key = @v_batch_key,
                        CM.end_date = GETDATE()
                OUTPUT $Action Action_Out,
                     INSERTED.payee_cd,
                     CS.be_name,
                     CS.PAYEE_LEGEL_NM,
                     CS.PAYEE_ADDR_NM,
                     CS.PAYEE_ADDR,
                     CS.PAYEE_ADDR_LN_1,
                     CS.PAYEE_ADDR_LN_2,
                     CS.PAYEE_ADDR_LN_3,
                     CS.PAYEE_ADDR_LN_4,
                     CS.PAYEE_ADDR_LN_5,
                     CS.PAYEE_REG,
                     CS.PAYEE_CTRY,
                     CS.PAYEE_ST,
                     CS.PAYEE_POST_CD,
                     CS.PAYEE_FORT_500,
                     CS.PAYEE_NAIC,
                     CS.PAYEE_MKT_CAP,
                     CS.PAYEE_ANN_REV,
                     CS.PAYEE_D_AND_B,
                     CS.PAYEE_PHONE_NBR,
                     CS.PAYEE_FAX_NBR,
                     CS.PAYEE_SIC_CD,
                     CS.PAYEE_TICKER,
                     CS.PAYEE_AM_BEST_RATING,
                     CS.hash_value,
                     INSERTED.be_id,
                     INSERTED.old_be_id,
                     @v_batch_key AS modify_batch_key,
                     1 AS update_mpd,
                     INSERTED.end_date) AS MERGE_OUT
            WHERE MERGE_OUT.Action_Out = 'UPDATE';

            /*Gather info for etl_controller*/

            SELECT @v_rows_processed = COUNT(*)
            FROM EDW_PREPROD.cognos.att_payee (NOLOCK)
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
                = 'Error: Loading cognos.att_PAYEE between ' + CAST(@v_last_processed_event_id + 1 AS VARCHAR)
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


