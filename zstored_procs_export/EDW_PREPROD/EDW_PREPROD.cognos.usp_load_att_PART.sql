-- Database: EDW_PREPROD
-- Schema: cognos
-- Procedure: usp_load_att_PART


CREATE PROCEDURE cognos.usp_load_att_PART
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
            FROM cognos.att_part;

            INSERT INTO cognos.att_part
            (
                be_id,
                part_cd,
                be_name,
                part_legal_nm,
                part_addr_nm,
                part_addr,
                part_postal_cd,
                part_fortune_500,
                part_mkt_cap,
                part_ann_rev,
                part_d_and_b,
                part_phone_ner,
                partt_fax_nbr,
                part_ticker,
                part_am_best,
                part_reg,
                part_ctry,
                part_st,
                part_naic,
                start_date,
                insert_batch_key,
                update_mpd,
                hash_value,
                old_be_id
            )
            SELECT be_id,
                part_cd,
                be_name,
                part_legal_nm,
                part_addr_nm,
                part_addr,
                part_postal_cd,
                part_fortune_500,
                part_mkt_cap,
                part_ann_rev,
                part_d_and_b,
                part_phone_ner,
                partt_fax_nbr,
                part_ticker,
                part_am_best,
                part_reg,
                part_ctry,
                part_st,
                part_naic,
                end_date,
                modify_batch_key,
                update_mpd,
                hash_value,
                old_be_id
            FROM(MERGE cognos.att_part CM
                USING
            (
                SELECT be_id,
                    be_cd,
                    be_name,
                    PART_LEGAL_NM,
                    PART_ADDR_NM,
                    PART_ADDR,
                    PART_POSTAL_CD,
                    PART_FORTUNE_500,
                    PART_MKT_CAP,
                    PART_ANN_REV,
                    PART_D_AND_B,
                    PART_PHONE_NER,
                    PARTT_FAX_NBR,
                    PART_TICKER,
                    PART_AM_BEST,
                    PART_REG,
                    PART_CTRY,
                    PART_ST,
                    PART_NAIC,
                    hash_value
                FROM AW_STG.cognos.stage_att_PART
            ) CS
                ON (CM.part_cd = CS.be_cd)
                WHEN NOT MATCHED THEN
                    INSERT
                    (
                        be_id,
                        part_cd,
                        be_name,
                        part_legal_nm,
                        part_addr_nm,
                        part_addr,
                        part_postal_cd,
                        part_fortune_500,
                        part_mkt_cap,
                        part_ann_rev,
                        part_d_and_b,
                        part_phone_ner,
                        partt_fax_nbr,
                        part_ticker,
                        part_am_best,
                        part_reg,
                        part_ctry,
                        part_st,
                        part_naic,
                        insert_batch_key,
                        hash_value
                    )
                    VALUES
                    (CS.be_id + @vn_max_key,
                        CS.be_cd,
                        CS.be_name,
                        CS.PART_LEGAL_NM,
                        CS.PART_ADDR_NM,
                        CS.PART_ADDR,
                        CS.PART_POSTAL_CD,
                        CS.PART_FORTUNE_500,
                        CS.PART_MKT_CAP,
                        CS.PART_ANN_REV,
                        CS.PART_D_AND_B,
                        CS.PART_PHONE_NER,
                        CS.PARTT_FAX_NBR,
                        CS.PART_TICKER,
                        CS.PART_AM_BEST,
                        CS.PART_REG,
                        CS.PART_CTRY,
                        CS.PART_ST,
                        CS.PART_NAIC,
                        @v_batch_key,
                        CS.hash_value
                    )
                WHEN MATCHED AND CM.end_date = '9999-12-31'
                                 AND (CM.hash_value <> CS.hash_value) THEN
                    UPDATE SET CM.modify_batch_key = @v_batch_key,
                        CM.end_date = GETDATE()
                OUTPUT $Action Action_Out,
                     INSERTED.part_cd,
                     CS.be_name,
                     CS.PART_LEGAL_NM,
                     CS.PART_ADDR_NM,
                     CS.PART_ADDR,
                     CS.PART_POSTAL_CD,
                     CS.PART_FORTUNE_500,
                     CS.PART_MKT_CAP,
                     CS.PART_ANN_REV,
                     CS.PART_D_AND_B,
                     CS.PART_PHONE_NER,
                     CS.PARTT_FAX_NBR,
                     CS.PART_TICKER,
                     CS.PART_AM_BEST,
                     CS.PART_REG,
                     CS.PART_CTRY,
                     CS.PART_ST,
                     CS.PART_NAIC,
                     CS.hash_value,
                     INSERTED.be_id,
                     INSERTED.old_be_id,
                     @v_batch_key AS modify_batch_key,
                     1 AS update_mpd,
                     INSERTED.end_date) AS MERGE_OUT
            WHERE MERGE_OUT.Action_Out = 'UPDATE';

            /*Gather info for etl_controller*/

            SELECT @v_rows_processed = COUNT(*)
            FROM EDW_PREPROD.cognos.att_part (NOLOCK)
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
                = 'Error: Loading cognos.att_PART between ' + CAST(@v_last_processed_event_id + 1 AS VARCHAR) + ' and '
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


