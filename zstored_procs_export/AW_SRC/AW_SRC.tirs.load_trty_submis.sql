-- Database: AW_SRC
-- Schema: tirs
-- Procedure: load_trty_submis


CREATE PROC tirs.load_trty_submis

/*
-- Author: 			N Reilly
-- Date:			Mar 15 2011 
-- Description: 	Loads AW_SRC.tirs.trty_submis
--
-- 12/08/2014	Robert Mc Gonigle  Added actrl_id and group_key fields.
--                               AccuRev 1094. INC0180999, CCB #4500.
-- 03/27/2015	Robert Mc Gonigle  Added decline_cd field.
--                               AccuRev 1351. INC0197249, CCB #4960.*/

AS
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    DECLARE @v_process_name VARCHAR(100),
        @v_source_name VARCHAR(75),
        @v_last_processed_event_id BIGINT,
        @v_max_event_id BIGINT,
        @v_checkpoint BIGINT,
        @v_process_start_datetime DATETIME,
        @v_process_end_datetime DATETIME,
        @v_rows_processed BIGINT,
        @v_data_datetime DATETIME,
        @v_user_message VARCHAR(8000),
        @v_error INT,
        @v_error_severity INT,
        @v_error_state INT;

    SET @v_error = 0;
    SET @v_process_name = 'load_trty_submis';
    SET @v_source_name = 'AW_STG.tirs.trty_submis';

    SET @v_rows_processed = 0;
    SET @v_process_start_datetime = CURRENT_TIMESTAMP;

    SELECT @v_max_event_id = max_processed_event_id
    FROM ETL.dbo.etl_controller
    WHERE process_name = @v_process_name;

    SELECT @v_data_datetime = data_datetime
    FROM ETL.dbo.etl_controller
    WHERE destination_table = @v_source_name;

    BEGIN TRY
        BEGIN TRANSACTION;

        MERGE AW_SRC.tirs.trty_submis dest
        USING
        (
            SELECT action_no,
                assign_trty_key,
                brkr_br_key,
                brkr_contact_nm,
                ced_br_key,
                contract_nm,
                eff_dt,
                est_prem,
                new_renewal_flg,
                pro_xol_flg,
                recvd_dt,
                retention_amt,
                rpt_ofc_cd,
                sub_dept_key,
                submis_key,
                trty_lmt,
                trty_or_fac_flg,
                renew_trty_no,
                renew_und_yr,
                und_id,
                actrl_id,
                group_key,
                decline_cd,
                status_no,
                status_dt,
                SUBSTRING(
                             master.dbo.fn_varbintohexstr(HASHBYTES(
                                                                       'SHA1',
                                                                       (ISNULL(brkr_contact_nm,
                                                                                  'NULL'
                                                                              )
                                                                        + ISNULL(
                                                                                    CAST(assign_trty_key AS VARCHAR(20)),
                                                                                    'NULL'
                                                                                )
                                                                        + ISNULL(CAST(action_no AS VARCHAR(20)),
                                                                                    'NULL'
                                                                                )
                                                                        + ISNULL(
                                                                                    CAST(brkr_br_key AS VARCHAR(20)),
                                                                                    'NULL'
                                                                                )
                                                                        + ISNULL(
                                                                                    CAST(ced_br_key AS VARCHAR(20)),
                                                                                    'NULL'
                                                                                ) + ISNULL(contract_nm,
                                                                                              'NULL'
                                                                                          )
                                                                        + ISNULL(CAST(eff_dt AS VARCHAR(20)),
                                                                                    'NULL'
                                                                                )
                                                                        + ISNULL(CAST(est_prem AS VARCHAR(20)),
                                                                                    'NULL'
                                                                                )
                                                                        + ISNULL(new_renewal_flg,
                                                                                    'NULL'
                                                                                )
                                                                        + ISNULL(pro_xol_flg,
                                                                                    'NULL'
                                                                                )
                                                                        + ISNULL(CAST(recvd_dt AS VARCHAR(20)),
                                                                                    'NULL'
                                                                                )
                                                                        + ISNULL(
                                                                                    CAST(retention_amt AS VARCHAR(20)),
                                                                                    'NULL'
                                                                                ) + ISNULL(rpt_ofc_cd,
                                                                                              'NULL'
                                                                                          )
                                                                        + ISNULL(
                                                                                    CAST(sub_dept_key AS VARCHAR(20)),
                                                                                    'NULL'
                                                                                )
                                                                        + ISNULL(CAST(trty_lmt AS VARCHAR(20)),
                                                                                    'NULL'
                                                                                )
                                                                        + ISNULL(trty_or_fac_flg,
                                                                                    'NULL'
                                                                                )
                                                                        + ISNULL(
                                                                                    CAST(renew_trty_no AS VARCHAR(20)),
                                                                                    'NULL'
                                                                                )
                                                                        + ISNULL(
                                                                                    CAST(renew_und_yr AS VARCHAR(20)),
                                                                                    'NULL'
                                                                                )
                                                                        + ISNULL(CAST(actrl_id AS VARCHAR(20)),
                                                                                    'NULL'
                                                                                )
                                                                        + ISNULL(CAST(group_key AS VARCHAR(20)),
                                                                                    'NULL'
                                                                                )
                                                                        + ISNULL(
                                                                                    CAST(decline_cd AS VARCHAR(20)),
                                                                                    'NULL'
                                                                                )
                                                                        + ISNULL(CAST(status_no AS VARCHAR(20)),
                                                                                    'NULL'
                                                                                )
                                                                        + ISNULL(CAST(status_dt AS VARCHAR(20)),
                                                                                    'NULL'
                                                                                )
                                                                        + ISNULL(CAST(und_id AS VARCHAR(20)),
                                                                                    'NULL'
                                                                                )
                                                                       )
                                                                   )
                                                         ),
                             3,
                             32
                         ) AS hash_value
            FROM AW_STG.tirs.trty_submis
        ) AS src
        ON dest.submis_key = src.submis_key
        WHEN NOT MATCHED THEN
            INSERT
            (
                action_no,
                assign_trty_key,
                brkr_br_key,
                brkr_contact_nm,
                ced_br_key,
                contract_nm,
                eff_dt,
                est_prem,
                new_renewal_flg,
                pro_xol_flg,
                recvd_dt,
                retention_amt,
                rpt_ofc_cd,
                sub_dept_key,
                submis_key,
                trty_lmt,
                trty_or_fac_flg,
                renew_trty_no,
                renew_und_yr,
                und_id,
                actrl_id,
                group_key,
                decline_cd,
                status_no,
                status_dt,
                hash_value
            )
            VALUES
            (action_no,
                assign_trty_key,
                brkr_br_key,
                brkr_contact_nm,
                ced_br_key,
                contract_nm,
                eff_dt,
                est_prem,
                new_renewal_flg,
                pro_xol_flg,
                recvd_dt,
                retention_amt,
                rpt_ofc_cd,
                sub_dept_key,
                submis_key,
                trty_lmt,
                trty_or_fac_flg,
                renew_trty_no,
                renew_und_yr,
                und_id,
                actrl_id,
                group_key,
                decline_cd,
                status_no,
                status_dt,
                hash_value
            )
        WHEN MATCHED AND dest.hash_value != src.hash_value THEN
            UPDATE SET action_no = src.action_no,
                assign_trty_key = src.assign_trty_key,
                brkr_br_key = src.brkr_br_key,
                brkr_contact_nm = src.brkr_contact_nm,
                ced_br_key = src.ced_br_key,
                contract_nm = src.contract_nm,
                eff_dt = src.eff_dt,
                est_prem = src.est_prem,
                new_renewal_flg = src.new_renewal_flg,
                pro_xol_flg = src.pro_xol_flg,
                recvd_dt = src.recvd_dt,
                retention_amt = src.retention_amt,
                rpt_ofc_cd = src.rpt_ofc_cd,
                sub_dept_key = src.sub_dept_key,
                trty_lmt = src.trty_lmt,
                trty_or_fac_flg = src.trty_or_fac_flg,
                renew_trty_no = src.renew_trty_no,
                renew_und_yr = src.renew_und_yr,
                und_id = src.und_id,
                actrl_id = src.actrl_id,
                group_key = src.group_key,
                decline_cd = src.decline_cd,
                status_no = src.status_no,
                status_dt = src.status_dt,
                hash_value = src.hash_value
        WHEN NOT MATCHED BY SOURCE THEN
            DELETE;

        /*Collect values for the etl_contoller:*/
        SET @v_rows_processed = ROWCOUNT_BIG();
        SET @v_last_processed_event_id = ISNULL(SCOPE_IDENTITY(), @v_last_processed_event_id);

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
            ROLLBACK TRANSACTION;

        /*Update etl_controller:*/
        SET @v_process_end_datetime = CURRENT_TIMESTAMP;
        SET @v_error = ERROR_NUMBER();
        SET @v_error_severity = ERROR_SEVERITY();
        SET @v_error_state = ERROR_STATE();

        SET @v_user_message
            = 'Error: Loading ' + @v_process_name + ' data between event range '
              + ISNULL(CAST(@v_data_datetime AS VARCHAR), 'NULL') + ' and '
              + ISNULL(CAST(@v_process_end_datetime AS VARCHAR), 'NULL') + ' .';

        EXEC ETL.dbo.update_etl_controller @ps_process_name = @v_process_name,
            @pn_rows_processed = @v_rows_processed,
            @pdt_process_start_datetime = @v_process_start_datetime,
            @pdt_data_datetime = @v_data_datetime,
            @pdt_process_end_datetime = @v_process_end_datetime,
            @pn_error_number = @v_error,
            @ps_comment = @v_user_message,
            @pn_max_processed_event_id = @v_max_event_id;

        /*Log error in error_log table */
        EXEC ETL.dbo.insert_error_log @v_process_name = @v_process_name,
            @user_message = @v_user_message,
            @status = 0,
            @remedy = 'Contact DB-DW';

        /*Raise error to SQL Agent*/
        SET @v_user_message = @v_user_message + ERROR_MESSAGE();
        RAISERROR(@v_user_message, @v_error_severity, @v_error_state);

    END CATCH;


