-- Database: EDW_PREPROD
-- Schema: cognos
-- Procedure: usp_load_att_CLM


CREATE PROCEDURE cognos.usp_load_att_CLM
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
            FROM cognos.att_CLM;

            INSERT INTO cognos.att_CLM
            (
                be_id,
                clm_cd,
                be_name,
                CLAIM_CLOSED_DATE,
                CLM_MSTR_REF,
                DT_LOSS_FROM,
                DT_LOSS_TO,
                EVNT_DT,
                ADVSD_DT,
                ATTCH_DT,
                LOSS_BRKR_REF1,
                LOSS_BRKR_REF2,
                DT_LAST_MVMT,
                DT_LAST_SEEN,
                NEXT_RVW_DT,
                DT_LAST_UPDT,
                ADVISE_TYPE_QUALIFIER,
                CLM_STAT,
                CLM_TYP,
                LOSS_AREA,
                DT_LOSS_QUAL,
                MSTR_PLCY_PAREN4,
                LOSS_CAUSE,
                ORIGIN_BRCH,
                SBRGTN,
                DNL_RSN,
                ACTN,
                INTGRTD_OCC,
                NRTV_GRP,
                CLM_HNDLR,
                LOSS_ANAL2,
                LOSS_ANAL3,
                LOSS_ANAL4,
                LVL1_CAT,
                LVL2_CAT,
                LVL3_CAT,
                HNDL_BRNCH,
                ULU,
                CLAIMANT,
                CA,
                LB,
                ECH,
                start_date,
                insert_batch_key,
                hash_value,
                old_be_id,
                source_key
            )
            SELECT  be_id,
                clm_cd,
                be_name,
                CLAIM_CLOSED_DATE,
                CLM_MSTR_REF,
                DT_LOSS_FROM,
                DT_LOSS_TO,
                EVNT_DT,
                ADVSD_DT,
                ATTCH_DT,
                LOSS_BRKR_REF1,
                LOSS_BRKR_REF2,
                DT_LAST_MVMT,
                DT_LAST_SEEN,
                NEXT_RVW_DT,
                DT_LAST_UPDT,
                ADVISE_TYPE_QUALIFIER,
                CLM_STAT,
                CLM_TYP,
                LOSS_AREA,
                DT_LOSS_QUAL,
                MSTR_PLCY_PAREN4,
                LOSS_CAUSE,
                ORIGIN_BRCH,
                SBRGTN,
                DNL_RSN,
                ACTN,
                INTGRTD_OCC,
                NRTV_GRP,
                CLM_HNDLR,
                LOSS_ANAL2,
                LOSS_ANAL3,
                LOSS_ANAL4,
                LVL1_CAT,
                LVL2_CAT,
                LVL3_CAT,
                HNDL_BRNCH,
                ULU,
                CLAIMANT,
                CA,
                LB,
                ECH,
                end_date,
                modify_batch_key,
                hash_value,
                old_be_id,
                source_key
            FROM(MERGE cognos.att_CLM CM
                USING
            (
                SELECT be_id,
                    be_cd,
                    be_name,
                    CLAIM_CLOSED_DATE,
                    CLM_MSTR_REF,
                    DT_LOSS_FROM,
                    DT_LOSS_TO,
                    EVNT_DT,
                    ADVSD_DT,
                    ATTCH_DT,
                    LOSS_BRKR_REF1,
                    LOSS_BRKR_REF2,
                    DT_LAST_MVMT,
                    DT_LAST_SEEN,
                    NEXT_RVW_DT,
                    DT_LAST_UPDT,
                    ADVISE_TYPE_QUALIFIER,
                    CLM_STAT,
                    CLM_TYP,
                    LOSS_AREA,
                    DT_LOSS_QUAL,
                    MSTR_PLCY_PAREN4,
                    LOSS_CAUSE,
                    ORIGIN_BRCH,
                    SBRGTN,
                    DNL_RSN,
                    ACTN,
                    INTGRTD_OCC,
                    NRTV_GRP,
                    CLM_HNDLR,
                    LOSS_ANAL2,
                    LOSS_ANAL3,
                    LOSS_ANAL4,
                    LVL1_CAT,
                    LVL2_CAT,
                    LVL3_CAT,
                    HNDL_BRNCH,
                    ULU,
                    CLAIMANT,
                    CA,
                    LB,
                    ECH,
                    hash_value,
                    source_key
                FROM AW_STG.cognos.stage_att_CLM
            ) CS
                ON
                (
                    CM.clm_cd = CS.be_cd
                    AND CM.source_key = CS.source_key
                )
                WHEN NOT MATCHED THEN
                    INSERT
                    (
                        be_id,
                        clm_cd,
                        be_name,
                        CLAIM_CLOSED_DATE,
                        CLM_MSTR_REF,
                        DT_LOSS_FROM,
                        DT_LOSS_TO,
                        EVNT_DT,
                        ADVSD_DT,
                        ATTCH_DT,
                        LOSS_BRKR_REF1,
                        LOSS_BRKR_REF2,
                        DT_LAST_MVMT,
                        DT_LAST_SEEN,
                        NEXT_RVW_DT,
                        DT_LAST_UPDT,
                        ADVISE_TYPE_QUALIFIER,
                        CLM_STAT,
                        CLM_TYP,
                        LOSS_AREA,
                        DT_LOSS_QUAL,
                        MSTR_PLCY_PAREN4,
                        LOSS_CAUSE,
                        ORIGIN_BRCH,
                        SBRGTN,
                        DNL_RSN,
                        ACTN,
                        INTGRTD_OCC,
                        NRTV_GRP,
                        CLM_HNDLR,
                        LOSS_ANAL2,
                        LOSS_ANAL3,
                        LOSS_ANAL4,
                        LVL1_CAT,
                        LVL2_CAT,
                        LVL3_CAT,
                        HNDL_BRNCH,
                        ULU,
                        CLAIMANT,
                        CA,
                        LB,
                        ECH,
                        insert_batch_key,
                        hash_value,
                        source_key
                    )
                    VALUES
                    (CS.be_id + @vn_max_key,
                        CS.be_cd,
                        CS.be_name,
                        CS.CLAIM_CLOSED_DATE,
                        CS.CLM_MSTR_REF,
                        CS.DT_LOSS_FROM,
                        CS.DT_LOSS_TO,
                        CS.EVNT_DT,
                        CS.ADVSD_DT,
                        CS.ATTCH_DT,
                        CS.LOSS_BRKR_REF1,
                        CS.LOSS_BRKR_REF2,
                        CS.DT_LAST_MVMT,
                        CS.DT_LAST_SEEN,
                        CS.NEXT_RVW_DT,
                        CS.DT_LAST_UPDT,
                        CS.ADVISE_TYPE_QUALIFIER,
                        CS.CLM_STAT,
                        CS.CLM_TYP,
                        CS.LOSS_AREA,
                        CS.DT_LOSS_QUAL,
                        CS.MSTR_PLCY_PAREN4,
                        CS.LOSS_CAUSE,
                        CS.ORIGIN_BRCH,
                        CS.SBRGTN,
                        CS.DNL_RSN,
                        CS.ACTN,
                        CS.INTGRTD_OCC,
                        CS.NRTV_GRP,
                        CS.CLM_HNDLR,
                        CS.LOSS_ANAL2,
                        CS.LOSS_ANAL3,
                        CS.LOSS_ANAL4,
                        CS.LVL1_CAT,
                        CS.LVL2_CAT,
                        CS.LVL3_CAT,
                        CS.HNDL_BRNCH,
                        CS.ULU,
                        CS.CLAIMANT,
                        CS.CA,
                        CS.LB,
                        CS.ECH,
                        @v_batch_key,
                        CS.hash_value,
                        CS.source_key
                    )
                WHEN MATCHED AND CM.end_date = '9999-12-31'
                                 AND (CM.hash_value <> CS.hash_value) THEN
                    UPDATE SET CM.update_mpd = 1,
                        CM.modify_batch_key = @v_batch_key,
                        CM.end_date = GETDATE()
                OUTPUT $Action Action_Out,
                     INSERTED.clm_cd,
                     CS.be_name,
                     CS.CLAIM_CLOSED_DATE,
                     CS.CLM_MSTR_REF,
                     CS.DT_LOSS_FROM,
                     CS.DT_LOSS_TO,
                     CS.EVNT_DT,
                     CS.ADVSD_DT,
                     CS.ATTCH_DT,
                     CS.LOSS_BRKR_REF1,
                     CS.LOSS_BRKR_REF2,
                     CS.DT_LAST_MVMT,
                     CS.DT_LAST_SEEN,
                     CS.NEXT_RVW_DT,
                     CS.DT_LAST_UPDT,
                     CS.ADVISE_TYPE_QUALIFIER,
                     CS.CLM_STAT,
                     CS.CLM_TYP,
                     CS.LOSS_AREA,
                     CS.DT_LOSS_QUAL,
                     CS.MSTR_PLCY_PAREN4,
                     CS.LOSS_CAUSE,
                     CS.ORIGIN_BRCH,
                     CS.SBRGTN,
                     CS.DNL_RSN,
                     CS.ACTN,
                     CS.INTGRTD_OCC,
                     CS.NRTV_GRP,
                     CS.CLM_HNDLR,
                     CS.LOSS_ANAL2,
                     CS.LOSS_ANAL3,
                     CS.LOSS_ANAL4,
                     CS.LVL1_CAT,
                     CS.LVL2_CAT,
                     CS.LVL3_CAT,
                     CS.HNDL_BRNCH,
                     CS.ULU,
                     CS.CLAIMANT,
                     CS.CA,
                     CS.LB,
                     CS.ECH,
                     CS.hash_value,
                     CS.source_key,
                     INSERTED.be_id,
                     INSERTED.old_be_id,
                     @v_batch_key AS modify_batch_key,
                     INSERTED.end_date) AS MERGE_OUT
            WHERE MERGE_OUT.Action_Out = 'UPDATE'
        OPTION  ( MAXDOP 8 );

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
                = 'Error: Loading cognos.att_CLM between ' + CAST(@v_last_processed_event_id + 1 AS VARCHAR) + ' and '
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

