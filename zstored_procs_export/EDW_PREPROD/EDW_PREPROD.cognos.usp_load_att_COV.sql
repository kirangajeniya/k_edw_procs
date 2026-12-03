-- Database: EDW_PREPROD
-- Schema: cognos
-- Procedure: usp_load_att_COV


CREATE PROCEDURE cognos.usp_load_att_COV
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
            FROM cognos.att_cov;

            INSERT INTO cognos.att_cov
            (
                be_id,
                cov_cd,
                be_name,
                mstr_plcy_cd,
                cov_endrsmt_num,
                cov_type,
                cov_cat,
                cov_start_dt,
                cov_end_dt,
                cov_limit_amt,
                cov_ded1,
                cov_ded2,
                cov_prem,
                cov_orig_curr,
                ded1_curr,
                ded2_curr,
                cov_limit_usd,
                cov_ded1_usd,
                cov_ded2_usd,
                cov_prem_usd,
                cov_prem_rt,
                cov_exch_rt,
                cov_rtng_basis_amt,
                cov_flg_1,
                cov_flg_2,
                cov_flg_3,
                cov_nbr_1,
                cov_ext_cd_1,
                cov_ext_cd_2,
                cov_ext_dt_1,
                cov_ext_dt_2,
                cov_ext_dt_3,
                cov_ext_dt_4,
                cov_ext_nbr_1,
                cov_ext_nbr_2,
                cov_ext_nbr_3,
                cov_ext_nbr_4,
                cov_ext_nbr_5,
                cov_ext_nbr_6,
                cov_ext_ref_1,
                cov_ext_ref_2,
                cov_nartve,
                nj_surplus,
                auditable,
                admitted,
                exempt,
                subprod_commission_pct,
                start_date,
                insert_batch_key,
                update_mpd,
                hash_value,
                old_be_id,
                source_key,
                PLCY_CD
            )
            SELECT be_id,
                cov_cd,
                be_name,
                mstr_plcy_cd,
                cov_endrsmt_num,
                cov_type,
                cov_cat,
                cov_start_dt,
                cov_end_dt,
                cov_limit_amt,
                cov_ded1,
                cov_ded2,
                cov_prem,
                cov_orig_curr,
                ded1_curr,
                ded2_curr,
                cov_limit_usd,
                cov_ded1_usd,
                cov_ded2_usd,
                cov_prem_usd,
                cov_prem_rt,
                cov_exch_rt,
                cov_rtng_basis_amt,
                cov_flg_1,
                cov_flg_2,
                cov_flg_3,
                cov_nbr_1,
                cov_ext_cd_1,
                cov_ext_cd_2,
                cov_ext_dt_1,
                cov_ext_dt_2,
                cov_ext_dt_3,
                cov_ext_dt_4,
                cov_ext_nbr_1,
                cov_ext_nbr_2,
                cov_ext_nbr_3,
                cov_ext_nbr_4,
                cov_ext_nbr_5,
                cov_ext_nbr_6,
                cov_ext_ref_1,
                cov_ext_ref_2,
                cov_nartve,
                nj_surplus,
                auditable,
                admitted,
                exempt,
                subprod_commission_pct,
                end_date,
                modify_batch_key,
                update_mpd,
                hash_value,
                old_be_id,
                source_key,
                PLCY_CD
            FROM(MERGE cognos.att_cov CM
                USING
            (
                SELECT be_id,
                    be_cd,
                    BE_NAME,
                    MSTR_PLCY_CD,
                    COV_ENDRSMT_NUM,
                    COV_TYPE,
                    COV_CAT,
                    COV_START_DT,
                    COV_END_DT,
                    COV_LIMIT_AMT,
                    COV_DED1,
                    COV_DED2,
                    COV_PREM,
                    COV_ORIG_CURR,
                    DED1_CURR,
                    DED2_CURR,
                    COV_LIMIT_USD,
                    COV_DED1_USD,
                    COV_DED2_USD,
                    COV_PREM_USD,
                    COV_PREM_RT,
                    COV_EXCH_RT,
                    COV_RTNG_BASIS_AMT,
                    COV_FLG_1,
                    COV_FLG_2,
                    COV_FLG_3,
                    COV_NBR_1,
                    COV_EXT_CD_1,
                    COV_EXT_CD_2,
                    COV_EXT_DT_1,
                    COV_EXT_DT_2,
                    COV_EXT_DT_3,
                    COV_EXT_DT_4,
                    COV_EXT_NBR_1,
                    COV_EXT_NBR_2,
                    COV_EXT_NBR_3,
                    COV_EXT_NBR_4,
                    COV_EXT_NBR_5,
                    COV_EXT_NBR_6,
                    COV_EXT_REF_1,
                    COV_EXT_REF_2,
                    COV_NARTVE,
                    NJ_SURPLUS,
                    AUDITABLE,
                    ADMITTED,
                    EXEMPT,
                    SUBPROD_COMMISSION_PCT,
                    hash_value,
                    source_key,
                    case when source_key IN (1,2,3) then PolicyCode else null end as PLCY_CD
                FROM AW_STG.cognos.stage_att_COV
				WHERE be_cd IS NOT null
            ) CS
                ON
                (
                    CM.cov_cd = CS.be_cd
                    --AND CM.cov_endrsmt_num = CS.COV_ENDRSMT_NUM  -- this was causing duplicates RMG 03/11/2020
                    AND CM.source_key = CS.source_key
                )
                WHEN NOT MATCHED THEN
                    INSERT
                    (
                        be_id,
                        cov_cd,
                        be_name,
                        mstr_plcy_cd,
                        cov_endrsmt_num,
                        cov_type,
                        cov_cat,
                        cov_start_dt,
                        cov_end_dt,
                        cov_limit_amt,
                        cov_ded1,
                        cov_ded2,
                        cov_prem,
                        cov_orig_curr,
                        ded1_curr,
                        ded2_curr,
                        cov_limit_usd,
                        cov_ded1_usd,
                        cov_ded2_usd,
                        cov_prem_usd,
                        cov_prem_rt,
                        cov_exch_rt,
                        cov_rtng_basis_amt,
                        cov_flg_1,
                        cov_flg_2,
                        cov_flg_3,
                        cov_nbr_1,
                        cov_ext_cd_1,
                        cov_ext_cd_2,
                        cov_ext_dt_1,
                        cov_ext_dt_2,
                        cov_ext_dt_3,
                        cov_ext_dt_4,
                        cov_ext_nbr_1,
                        cov_ext_nbr_2,
                        cov_ext_nbr_3,
                        cov_ext_nbr_4,
                        cov_ext_nbr_5,
                        cov_ext_nbr_6,
                        cov_ext_ref_1,
                        cov_ext_ref_2,
                        cov_nartve,
                        nj_surplus,
                        auditable,
                        admitted,
                        exempt,
                        subprod_commission_pct,
                        insert_batch_key,
                        hash_value,
                        source_key,
                        PLCY_CD
                    )
                    VALUES
                    (CS.be_id + @vn_max_key,
                        CS.be_cd,
                        CS.BE_NAME,
                        CS.MSTR_PLCY_CD,
                        CS.COV_ENDRSMT_NUM,
                        CS.COV_TYPE,
                        CS.COV_CAT,
                        CS.COV_START_DT,
                        CS.COV_END_DT,
                        CS.COV_LIMIT_AMT,
                        CS.COV_DED1,
                        CS.COV_DED2,
                        CS.COV_PREM,
                        CS.COV_ORIG_CURR,
                        CS.DED1_CURR,
                        CS.DED2_CURR,
                        CS.COV_LIMIT_USD,
                        CS.COV_DED1_USD,
                        CS.COV_DED2_USD,
                        CS.COV_PREM_USD,
                        CS.COV_PREM_RT,
                        CS.COV_EXCH_RT,
                        CS.COV_RTNG_BASIS_AMT,
                        CS.COV_FLG_1,
                        CS.COV_FLG_2,
                        CS.COV_FLG_3,
                        CS.COV_NBR_1,
                        CS.COV_EXT_CD_1,
                        CS.COV_EXT_CD_2,
                        CS.COV_EXT_DT_1,
                        CS.COV_EXT_DT_2,
                        CS.COV_EXT_DT_3,
                        CS.COV_EXT_DT_4,
                        CS.COV_EXT_NBR_1,
                        CS.COV_EXT_NBR_2,
                        CS.COV_EXT_NBR_3,
                        CS.COV_EXT_NBR_4,
                        CS.COV_EXT_NBR_5,
                        CS.COV_EXT_NBR_6,
                        CS.COV_EXT_REF_1,
                        CS.COV_EXT_REF_2,
                        CS.COV_NARTVE,
                        CS.NJ_SURPLUS,
                        CS.AUDITABLE,
                        CS.ADMITTED,
                        CS.EXEMPT,
                        CS.SUBPROD_COMMISSION_PCT,
                        @v_batch_key,
                        CS.hash_value,
                        CS.source_key,
                        CS.PLCY_CD
                    )
                WHEN MATCHED AND CM.end_date = '9999-12-31'
                                 AND (CM.hash_value <> CS.hash_value) THEN
                    UPDATE SET CM.modify_batch_key = @v_batch_key,
                        CM.end_date = GETDATE()
                OUTPUT $Action Action_Out,
                     INSERTED.cov_cd,
                     CS.BE_NAME,
                     CS.MSTR_PLCY_CD,
                     CS.COV_ENDRSMT_NUM,
                     CS.COV_TYPE,
                     CS.COV_CAT,
                     CS.COV_START_DT,
                     CS.COV_END_DT,
                     CS.COV_LIMIT_AMT,
                     CS.COV_DED1,
                     CS.COV_DED2,
                     CS.COV_PREM,
                     CS.COV_ORIG_CURR,
                     CS.DED1_CURR,
                     CS.DED2_CURR,
                     CS.COV_LIMIT_USD,
                     CS.COV_DED1_USD,
                     CS.COV_DED2_USD,
                     CS.COV_PREM_USD,
                     CS.COV_PREM_RT,
                     CS.COV_EXCH_RT,
                     CS.COV_RTNG_BASIS_AMT,
                     CS.COV_FLG_1,
                     CS.COV_FLG_2,
                     CS.COV_FLG_3,
                     CS.COV_NBR_1,
                     CS.COV_EXT_CD_1,
                     CS.COV_EXT_CD_2,
                     CS.COV_EXT_DT_1,
                     CS.COV_EXT_DT_2,
                     CS.COV_EXT_DT_3,
                     CS.COV_EXT_DT_4,
                     CS.COV_EXT_NBR_1,
                     CS.COV_EXT_NBR_2,
                     CS.COV_EXT_NBR_3,
                     CS.COV_EXT_NBR_4,
                     CS.COV_EXT_NBR_5,
                     CS.COV_EXT_NBR_6,
                     CS.COV_EXT_REF_1,
                     CS.COV_EXT_REF_2,
                     CS.COV_NARTVE,
                     CS.NJ_SURPLUS,
                     CS.AUDITABLE,
                     CS.ADMITTED,
                     CS.EXEMPT,
                     CS.SUBPROD_COMMISSION_PCT,
                     CS.hash_value,
                     INSERTED.be_id,
                     INSERTED.old_be_id,
                     @v_batch_key AS modify_batch_key,
                     1 AS update_mpd,
                     INSERTED.end_date,
                     CS.source_key,
                     CS.PLCY_CD) AS MERGE_OUT
            WHERE MERGE_OUT.Action_Out = 'UPDATE'
        OPTION  ( MAXDOP 8 );

            /*Gather info for etl_controller*/

            SELECT @v_rows_processed = COUNT(*)
            FROM EDW_PREPROD.cognos.att_cov (NOLOCK)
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
                = 'Error: Loading cognos.att_COV between ' + CAST(@v_last_processed_event_id + 1 AS VARCHAR) + ' and '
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

