-- Database: EDW_PREPROD
-- Schema: cognos
-- Procedure: usp_load_att_RSC


CREATE PROCEDURE cognos.usp_load_att_RSC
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
            FROM cognos.att_rsc;

            INSERT INTO cognos.att_rsc
            (
                be_id,
                rsc_cd,
                be_name,
                rsc_legal_nm,
                rsc_addr_nm,
                rsc_addr,
                rsc_postal_cd,
                rsc__fortune_500,
                rsc_mkt_cap,
                rsc_ann_rev,
                rsc_d_and_b,
                rsc_phone_nbr,
                rsc_fax_nbr,
                rsc_ticker,
                rsc_am_best,
                rsc_reg,
                rsc_otry,
                rsc_st,
                rsc_naic,
                start_date,
                insert_batch_key,
                update_mpd,
                hash_value,
                old_be_id
            )
            SELECT be_id,
                rsc_cd,
                be_name,
                rsc_legal_nm,
                rsc_addr_nm,
                rsc_addr,
                rsc_postal_cd,
                rsc__fortune_500,
                rsc_mkt_cap,
                rsc_ann_rev,
                rsc_d_and_b,
                rsc_phone_nbr,
                rsc_fax_nbr,
                rsc_ticker,
                rsc_am_best,
                rsc_reg,
                rsc_otry,
                rsc_st,
                rsc_naic,
                end_date,
                modify_batch_key,
                update_mpd,
                hash_value,
                old_be_id
            FROM(MERGE cognos.att_rsc CM
                USING
            (
                SELECT be_id,
                    be_cd,
                    be_name,
                    RSC_LEGAL_NM,
                    RSC_ADDR_NM,
                    RSC_ADDR,
                    RSC_POSTAL_CD,
                    RSC__FORTUNE_500,
                    RSC_MKT_CAP,
                    RSC_ANN_REV,
                    RSC_D_AND_B,
                    RSC_PHONE_NBR,
                    RSC_FAX_NBR,
                    RSC_TICKER,
                    RSC_AM_BEST,
                    RSC_REG,
                    RSC_OTRY,
                    RSC_ST,
                    RSC_NAIC,
                    hash_value
                FROM AW_STG.cognos.stage_att_RSC
            ) CS
                ON (CM.rsc_cd = CS.be_cd)
                WHEN NOT MATCHED THEN
                    INSERT
                    (
                        be_id,
                        rsc_cd,
                        be_name,
                        rsc_legal_nm,
                        rsc_addr_nm,
                        rsc_addr,
                        rsc_postal_cd,
                        rsc__fortune_500,
                        rsc_mkt_cap,
                        rsc_ann_rev,
                        rsc_d_and_b,
                        rsc_phone_nbr,
                        rsc_fax_nbr,
                        rsc_ticker,
                        rsc_am_best,
                        rsc_reg,
                        rsc_otry,
                        rsc_st,
                        rsc_naic,
                        insert_batch_key,
                        hash_value
                    )
                    VALUES
                    (CS.be_id + @vn_max_key,
                        CS.be_cd,
                        CS.be_name,
                        CS.RSC_LEGAL_NM,
                        CS.RSC_ADDR_NM,
                        CS.RSC_ADDR,
                        CS.RSC_POSTAL_CD,
                        CS.RSC__FORTUNE_500,
                        CS.RSC_MKT_CAP,
                        CS.RSC_ANN_REV,
                        CS.RSC_D_AND_B,
                        CS.RSC_PHONE_NBR,
                        CS.RSC_FAX_NBR,
                        CS.RSC_TICKER,
                        CS.RSC_AM_BEST,
                        CS.RSC_REG,
                        CS.RSC_OTRY,
                        CS.RSC_ST,
                        CS.RSC_NAIC,
                        @v_batch_key,
                        CS.hash_value
                    )
                WHEN MATCHED AND CM.end_date = '9999-12-31'
                                 AND (CM.hash_value <> CS.hash_value) THEN
                    UPDATE SET CM.modify_batch_key = @v_batch_key,
                        CM.end_date = GETDATE()
                OUTPUT $Action Action_Out,
                     INSERTED.rsc_cd,
                     CS.be_name,
                     CS.RSC_LEGAL_NM,
                     CS.RSC_ADDR_NM,
                     CS.RSC_ADDR,
                     CS.RSC_POSTAL_CD,
                     CS.RSC__FORTUNE_500,
                     CS.RSC_MKT_CAP,
                     CS.RSC_ANN_REV,
                     CS.RSC_D_AND_B,
                     CS.RSC_PHONE_NBR,
                     CS.RSC_FAX_NBR,
                     CS.RSC_TICKER,
                     CS.RSC_AM_BEST,
                     CS.RSC_REG,
                     CS.RSC_OTRY,
                     CS.RSC_ST,
                     CS.RSC_NAIC,
                     CS.hash_value,
                     INSERTED.be_id,
                     INSERTED.old_be_id,
                     @v_batch_key AS modify_batch_key,
                     1 AS update_mpd,
                     INSERTED.end_date) AS MERGE_OUT
            WHERE MERGE_OUT.Action_Out = 'UPDATE';

            /*Gather info for etl_controller*/

            SELECT @v_rows_processed = COUNT(*)
            FROM EDW_PREPROD.cognos.att_rsc (NOLOCK)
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
                = 'Error: Loading cognos.att_RSC between ' + CAST(@v_last_processed_event_id + 1 AS VARCHAR) + ' and '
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


