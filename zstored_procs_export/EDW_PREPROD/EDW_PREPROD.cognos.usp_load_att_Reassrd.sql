-- Database: EDW_PREPROD
-- Schema: cognos
-- Procedure: usp_load_att_Reassrd


CREATE PROCEDURE cognos.usp_load_att_Reassrd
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
            FROM cognos.att_reassrd;

            INSERT INTO cognos.att_reassrd
            (
                be_id,
                reassrd_code,
                be_name,
                reassrd_legal_nm,
                reassrd_addr_nm,
                reassrd_addr,
                reassrd_postal_cd,
                reassrd_fortune_500,
                reassrd_mkt_cap,
                reassrd_ann_rev,
                reassrd_d_and_b,
                reassrd_phone_nbr,
                reassrd_fax_nbr,
                reassrd_ticker,
                reassrd_am_best,
                reassrd_reg,
                reassrd_ctry,
                reassrd_st,
                reassrd_naic,
                reassured_rpii_flag,
                --SL_Licence_No ,
                --SLA_Number ,
                reassured_general_1,
                reassured_general_2,
                reassured_total_revenue,
                --,  REASSRD_NFP_FLG ,
                start_date,
                insert_batch_key,
                update_mpd,
                hash_value,
                old_be_id
            )
            SELECT be_id,
                reassrd_code,
                be_name,
                reassrd_legal_nm,
                reassrd_addr_nm,
                reassrd_addr,
                reassrd_postal_cd,
                reassrd_fortune_500,
                reassrd_mkt_cap,
                reassrd_ann_rev,
                reassrd_d_and_b,
                reassrd_phone_nbr,
                reassrd_fax_nbr,
                reassrd_ticker,
                reassrd_am_best,
                reassrd_reg,
                reassrd_ctry,
                reassrd_st,
                reassrd_naic,
                reassured_rpii_flag,
                --SL_Licence_No ,
                --SLA_Number ,
                reassured_general_1,
                reassured_general_2,
                reassured_total_revenue,
                end_date,
                modify_batch_key,
                update_mpd,
                hash_value,
                old_be_id
            FROM(MERGE cognos.att_reassrd CM
                USING
            (
                SELECT be_id,
                    be_cd,
                    be_name,
                    REASSRD_LEGAL_NM,
                    REASSRD_ADDR_NM,
                    REASSRD_ADDR,
                    REASSRD_POSTAL_CD,
                    REASSRD_FORTUNE_500,
                    REASSRD_MKT_CAP,
                    REASSRD_ANN_REV,
                    REASSRD_D_AND_B,
                    REASSRD_PHONE_NBR,
                    REASSRD_FAX_NBR,
                    REASSRD_TICKER,
                    REASSRD_AM_BEST,
                    REASSRD_REG,
                    REASSRD_CTRY,
                    REASSRD_ST,
                    REASSRD_NAIC,
                    REASSURED_RPII_FLAG,
                    --SL_Licence_No ,
                    --SLA_Number ,
                    REASSURED_GENERAL_1,
                    REASSURED_GENERAL_2,
                    REASSURED_TOTAL_REVENUE,
                    hash_value
                FROM AW_STG.cognos.stage_att_REASSRD
            ) CS
                ON (CM.reassrd_code = CS.be_cd)
                WHEN NOT MATCHED THEN
                    INSERT
                    (
                        be_id,
                        reassrd_code,
                        be_name,
                        reassrd_legal_nm,
                        reassrd_addr_nm,
                        reassrd_addr,
                        reassrd_postal_cd,
                        reassrd_fortune_500,
                        reassrd_mkt_cap,
                        reassrd_ann_rev,
                        reassrd_d_and_b,
                        reassrd_phone_nbr,
                        reassrd_fax_nbr,
                        reassrd_ticker,
                        reassrd_am_best,
                        reassrd_reg,
                        reassrd_ctry,
                        reassrd_st,
                        reassrd_naic,
                        reassured_rpii_flag,
                        --SL_Licence_No ,
                        --SLA_Number ,
                        reassured_general_1,
                        reassured_general_2,
                        reassured_total_revenue,
                        insert_batch_key,
                        hash_value
                    )
                    VALUES
                    (   CS.be_id+@vn_max_key,
                        CS.be_cd,
                        CS.be_name,
                        CS.REASSRD_LEGAL_NM,
                        CS.REASSRD_ADDR_NM,
                        CS.REASSRD_ADDR,
                        CS.REASSRD_POSTAL_CD,
                        CS.REASSRD_FORTUNE_500,
                        CS.REASSRD_MKT_CAP,
                        CS.REASSRD_ANN_REV,
                        CS.REASSRD_D_AND_B,
                        CS.REASSRD_PHONE_NBR,
                        CS.REASSRD_FAX_NBR,
                        CS.REASSRD_TICKER,
                        CS.REASSRD_AM_BEST,
                        CS.REASSRD_REG,
                        CS.REASSRD_CTRY,
                        CS.REASSRD_ST,
                        CS.REASSRD_NAIC,
                        CS.REASSURED_RPII_FLAG,
                        --CS.SL_Licence_No ,
                        --CS.SLA_Number ,
                        CS.REASSURED_GENERAL_1,
                        CS.REASSURED_GENERAL_2,
                        CS.REASSURED_TOTAL_REVENUE,
                        @v_batch_key,
                        CS.hash_value
                    )
                WHEN MATCHED AND CM.end_date = '9999-12-31'
                                 AND (CM.hash_value <> CS.hash_value) THEN
                    UPDATE SET CM.modify_batch_key = @v_batch_key,
                        CM.end_date = GETDATE()
                OUTPUT $Action Action_Out,
                     INSERTED.reassrd_code,
                     CS.be_name,
                     CS.REASSRD_LEGAL_NM,
                     CS.REASSRD_ADDR_NM,
                     CS.REASSRD_ADDR,
                     CS.REASSRD_POSTAL_CD,
                     CS.REASSRD_FORTUNE_500,
                     CS.REASSRD_MKT_CAP,
                     CS.REASSRD_ANN_REV,
                     CS.REASSRD_D_AND_B,
                     CS.REASSRD_PHONE_NBR,
                     CS.REASSRD_FAX_NBR,
                     CS.REASSRD_TICKER,
                     CS.REASSRD_AM_BEST,
                     CS.REASSRD_REG,
                     CS.REASSRD_CTRY,
                     CS.REASSRD_ST,
                     CS.REASSRD_NAIC,
                     CS.REASSURED_RPII_FLAG,
                     --CS.SL_Licence_No ,
                     --CS.SLA_Number ,
                     CS.REASSURED_GENERAL_1,
                     CS.REASSURED_GENERAL_2,
                     CS.REASSURED_TOTAL_REVENUE,
                     CS.hash_value,
                     INSERTED.be_id,
                     INSERTED.old_be_id,
                     @v_batch_key AS modify_batch_key,
                     1 AS update_mpd,
                     INSERTED.end_date) AS MERGE_OUT
            WHERE MERGE_OUT.Action_Out = 'UPDATE';

            /*Gather info for etl_controller*/

            SELECT @v_rows_processed = COUNT(*)
            FROM EDW_PREPROD.cognos.att_reassrd (NOLOCK)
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
                = 'Error: Loading cognos.att_Reassrd between ' + CAST(@v_last_processed_event_id + 1 AS VARCHAR)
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


