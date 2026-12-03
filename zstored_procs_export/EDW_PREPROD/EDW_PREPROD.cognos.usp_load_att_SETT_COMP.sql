-- Database: EDW_PREPROD
-- Schema: cognos
-- Procedure: usp_load_att_SETT_COMP


CREATE PROCEDURE cognos.usp_load_att_SETT_COMP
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
            FROM cognos.att_sett_comp;

            INSERT INTO cognos.att_sett_comp
            (
                be_id,
                sett_comp_cd,
                be_name,
                sett_legal_nm,
                sett_addr_nm,
                sett_addr,
                sett_postal_cd,
                sett_fortune_500,
                sett_mkt_cap,
                sett_ann_rev,
                sett_d_and_b,
                sett_phone_nbr,
                sett_fax_nbr,
                sett_ticker,
                sett_am_best,
                sett_reg,
                sett_ctry,
                sett_st,
                start_date,
                insert_batch_key,
                update_mpd,
                hash_value,
                old_be_id
            )
            SELECT be_id,
                sett_comp_cd,
                be_name,
                sett_legal_nm,
                sett_addr_nm,
                sett_addr,
                sett_postal_cd,
                sett_fortune_500,
                sett_mkt_cap,
                sett_ann_rev,
                sett_d_and_b,
                sett_phone_nbr,
                sett_fax_nbr,
                sett_ticker,
                sett_am_best,
                sett_reg,
                sett_ctry,
                sett_st,
                end_date,
                modify_batch_key,
                update_mpd,
                hash_value,
                old_be_id
            FROM(MERGE cognos.att_sett_comp CM
                USING
            (
                SELECT be_id,
                    be_cd,
                    be_name,
                    SETT_LEGAL_NM,
                    SETT_ADDR_NM,
                    SETT_ADDR,
                    SETT_POSTAL_CD,
                    SETT_FORTUNE_500,
                    SETT_MKT_CAP,
                    SETT_ANN_REV,
                    SETT_D_AND_B,
                    SETT_PHONE_NBR,
                    SETT_FAX_NBR,
                    SETT_TICKER,
                    SETT_AM_BEST,
                    SETT_REG,
                    SETT_CTRY,
                    SETT_ST,
                    hash_value
                FROM AW_STG.cognos.stage_att_SETT_COMP
            ) CS
                ON (CM.sett_comp_cd = CS.be_cd)
                WHEN NOT MATCHED THEN
                    INSERT
                    (
                        be_id,
                        sett_comp_cd,
                        be_name,
                        sett_legal_nm,
                        sett_addr_nm,
                        sett_addr,
                        sett_postal_cd,
                        sett_fortune_500,
                        sett_mkt_cap,
                        sett_ann_rev,
                        sett_d_and_b,
                        sett_phone_nbr,
                        sett_fax_nbr,
                        sett_ticker,
                        sett_am_best,
                        sett_reg,
                        sett_ctry,
                        sett_st,
                        insert_batch_key,
                        hash_value
                    )
                    VALUES
                    (CS.be_id + @vn_max_key,
                        CS.be_cd,
                        CS.be_name,
                        CS.SETT_LEGAL_NM,
                        CS.SETT_ADDR_NM,
                        CS.SETT_ADDR,
                        CS.SETT_POSTAL_CD,
                        CS.SETT_FORTUNE_500,
                        CS.SETT_MKT_CAP,
                        CS.SETT_ANN_REV,
                        CS.SETT_D_AND_B,
                        CS.SETT_PHONE_NBR,
                        CS.SETT_FAX_NBR,
                        CS.SETT_TICKER,
                        CS.SETT_AM_BEST,
                        CS.SETT_REG,
                        CS.SETT_CTRY,
                        CS.SETT_ST,
                        @v_batch_key,
                        CS.hash_value
                    )
                WHEN MATCHED AND CM.end_date = '9999-12-31'
                                 AND (CM.hash_value <> CS.hash_value) THEN
                    UPDATE SET CM.modify_batch_key = @v_batch_key,
                        CM.end_date = GETDATE()
                OUTPUT $Action Action_Out,
                     INSERTED.sett_comp_cd,
                     CS.be_name,
                     CS.SETT_LEGAL_NM,
                     CS.SETT_ADDR_NM,
                     CS.SETT_ADDR,
                     CS.SETT_POSTAL_CD,
                     CS.SETT_FORTUNE_500,
                     CS.SETT_MKT_CAP,
                     CS.SETT_ANN_REV,
                     CS.SETT_D_AND_B,
                     CS.SETT_PHONE_NBR,
                     CS.SETT_FAX_NBR,
                     CS.SETT_TICKER,
                     CS.SETT_AM_BEST,
                     CS.SETT_REG,
                     CS.SETT_CTRY,
                     CS.SETT_ST,
                     CS.hash_value,
                     INSERTED.be_id,
                     INSERTED.old_be_id,
                     @v_batch_key AS modify_batch_key,
                     1 AS update_mpd,
                     INSERTED.end_date) AS MERGE_OUT
            WHERE MERGE_OUT.Action_Out = 'UPDATE';

            /*Gather info for etl_controller*/

            SELECT @v_rows_processed = COUNT(*)
            FROM EDW_PREPROD.cognos.att_sett_comp (NOLOCK)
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
                = 'Error: Loading cognos.att_SETT_COMP between ' + CAST(@v_last_processed_event_id + 1 AS VARCHAR)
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


