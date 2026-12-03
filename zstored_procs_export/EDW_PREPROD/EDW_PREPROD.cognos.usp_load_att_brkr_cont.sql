-- Database: EDW_PREPROD
-- Schema: cognos
-- Procedure: usp_load_att_brkr_cont


CREATE PROCEDURE cognos.usp_load_att_brkr_cont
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
            FROM cognos.att_brkr_cont;

            INSERT INTO cognos.att_brkr_cont
            (
                be_id,
                brkr_cont_cd,
                be_name,
                start_date,
                insert_batch_key,
                update_mpd,
                hash_value,
                brkr_cont_comp_cd,
                brkr_cont_comp_nm,
                broker_contact_first_name,
                broker_contact_last_name,
                broker_contact_title,
                broker_contact_phone,
                broker_contact_email,
                old_be_id
            )
            SELECT be_id,
                brkr_cont_cd,
                be_name,
                end_date,
                modify_batch_key,
                update_mpd,
                hash_value,
                brkr_cont_comp_cd,
                brkr_cont_comp_nm,
                broker_contact_first_name,
                broker_contact_last_name,
                broker_contact_title,
                broker_contact_phone,
                broker_contact_email,
                old_be_id
            FROM(MERGE cognos.att_brkr_cont CM
                USING
            (
                SELECT be_id,
                    be_CD,
                    be_name,
                    hash_value,
                    BRKR_CONT_COMP_CD,
                    BRKR_CONT_COMP_NM,
                    BROKER_CONTACT_FIRST_NAME,
                    BROKER_CONTACT_LAST_NAME,
                    BROKER_CONTACT_TITLE,
                    BROKER_CONTACT_PHONE,
                    BROKER_CONTACT_EMAIL
                FROM AW_STG.cognos.stage_att_brkr_cont
            ) CS
                ON (CM.brkr_cont_cd = CS.be_CD)
                WHEN NOT MATCHED THEN
                    INSERT
                    (
                        be_id,
                        brkr_cont_cd,
                        be_name,
                        insert_batch_key,
                        hash_value,
                        brkr_cont_comp_cd,
                        brkr_cont_comp_nm,
                        broker_contact_first_name,
                        broker_contact_last_name,
                        broker_contact_title,
                        broker_contact_phone,
                        broker_contact_email
                    )
                    VALUES
                    (CS.be_id + @vn_max_key,
                        CS.be_CD,
                        CS.be_name,
                        @v_batch_key,
                        CS.hash_value,
                        CS.BRKR_CONT_COMP_CD,
                        CS.BRKR_CONT_COMP_NM,
                        CS.BROKER_CONTACT_FIRST_NAME,
                        CS.BROKER_CONTACT_LAST_NAME,
                        CS.BROKER_CONTACT_TITLE,
                        CS.BROKER_CONTACT_PHONE,
                        CS.BROKER_CONTACT_EMAIL
                    )
                WHEN MATCHED AND CM.end_date = '9999-12-31'
                                 AND (CM.hash_value <> CS.hash_value) THEN
                    UPDATE SET CM.modify_batch_key = @v_batch_key,
                        CM.end_date = GETDATE()
                OUTPUT $Action Action_Out,
                     INSERTED.brkr_cont_cd,
                     CS.be_name,
                     CS.hash_value,
                     INSERTED.be_id,
                     INSERTED.old_be_id,
                     @v_batch_key AS modify_batch_key,
                     1 AS update_mpd,
                     INSERTED.end_date,
                     CS.BRKR_CONT_COMP_CD,
                     CS.BRKR_CONT_COMP_NM,
                     CS.BROKER_CONTACT_FIRST_NAME,
                     CS.BROKER_CONTACT_LAST_NAME,
                     CS.BROKER_CONTACT_TITLE,
                     CS.BROKER_CONTACT_PHONE,
                     CS.BROKER_CONTACT_EMAIL) AS MERGE_OUT
            WHERE MERGE_OUT.Action_Out = 'UPDATE';

            /*Gather info for etl_controller*/

            SELECT @v_rows_processed = COUNT(*)
            FROM EDW_PREPROD.cognos.att_brkr_cont (NOLOCK)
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
                = 'Error: Loading cognos.att_brkr_cont between ' + CAST(@v_last_processed_event_id + 1 AS VARCHAR)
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


