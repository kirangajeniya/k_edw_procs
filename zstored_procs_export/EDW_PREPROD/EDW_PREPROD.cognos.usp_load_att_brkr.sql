-- Database: EDW_PREPROD
-- Schema: cognos
-- Procedure: usp_load_att_brkr


CREATE PROCEDURE cognos.usp_load_att_brkr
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
            FROM cognos.att_brkr;

            INSERT INTO cognos.att_brkr
            (
                be_id,
                brkr_cd,
                be_name,
                start_date,
                insert_batch_key,
                update_mpd,
                hash_value,
                broker_general_1,
                broker_general_2,
                broker_total_revenue,
                brkr_addr_ln_5,
                brkr_addr_ln_1,
                brkr_rpii_flg,
                brkr_addr_ln_2,
                brkr_addr_ln_3,
                brkr_addr_ln_4,
                brkr_reg,
                brkr_ctry,
                brkr_naic,
                brkr_legal_nm,
                brkr_addr,
                brkr_postal_cd,
                brkr_phone_nbr,
                brkr_fax_nbr,
                brkr_am_best,
                brkr_fortune_500,
                brkr_mkt_cap,
                brkr_ann_rev,
                brkr_ticker,
                brkr_d_and_b,
                brkr_st,
                brkr_addr_nm,
                broker_email,
                broker_zone,
                drbrokertype,
                drbrokerdesignation,
                drpartnertype,
				broker_group_code,
				broker_group,
				broker_type_code,
				broker_type,
				role,
				role_description,
                old_be_id
            )
            SELECT be_id,
                brkr_cd,
                be_name,
                end_date,
                modify_batch_key,
                update_mpd,
                hash_value,
                broker_general_1,
                broker_general_2,
                broker_total_revenue,
                brkr_addr_ln_5,
                brkr_addr_ln_1,
                brkr_rpii_flg,
                brkr_addr_ln_2,
                brkr_addr_ln_3,
                brkr_addr_ln_4,
                brkr_reg,
                brkr_ctry,
                brkr_naic,
                brkr_legal_nm,
                brkr_addr,
                brkr_postal_cd,
                brkr_phone_nbr,
                brkr_fax_nbr,
                brkr_am_best,
                brkr_fortune_500,
                brkr_mkt_cap,
                brkr_ann_rev,
                brkr_ticker,
                brkr_d_and_b,
                brkr_st,
                brkr_addr_nm,
                broker_email,
                broker_zone,
                drbrokertype,
                drbrokerdesignation,
                drpartnertype,
				broker_group_code,
				broker_group,
				broker_type_code,
				broker_type,
				role,
				role_description,
                old_be_id
            FROM(MERGE cognos.att_brkr CM
                USING
            (
                SELECT be_id,
                    be_cd,
                    be_name,
                    hash_value,
                    BROKER_GENERAL_1,
                    BROKER_GENERAL_2,
                    BROKER_TOTAL_REVENUE,
                    BRKR_ADDR_LN_5,
                    BRKR_ADDR_LN_1,
                    BRKR_RPII_FLG,
                    BRKR_ADDR_LN_2,
                    BRKR_ADDR_LN_3,
                    BRKR_ADDR_LN_4,
                    BRKR_REG,
                    BRKR_CTRY,
                    BRKR_NAIC,
                    BRKR_LEGAL_NM,
                    BRKR_ADDR,
                    BRKR_POSTAL_CD,
                    BRKR_PHONE_NBR,
                    BRKR_FAX_NBR,
                    BRKR_AM_BEST,
                    BRKR_FORTUNE_500,
                    BRKR_MKT_CAP,
                    BRKR_ANN_REV,
                    BRKR_TICKER,
                    BRKR_D_AND_B,
                    BRKR_ST,
                    BRKR_ADDR_NM,
                    BROKER_EMAIL,
                    BROKER_ZONE,
                    DRBROKERTYPE,
                    DRBROKERDESIGNATION,
                    DRPARTNERTYPE,
					broker_group_code,
				    broker_group,
					broker_type_code,
					broker_type,
					role,
					role_description
                FROM AW_STG.cognos.stage_att_brkr
            ) CS
                ON (CM.brkr_cd = CS.be_cd)
                WHEN NOT MATCHED THEN
                    INSERT
                    (
                        be_id,
                        brkr_cd,
                        be_name,
                        insert_batch_key,
                        hash_value,
                        broker_general_1,
                        broker_general_2,
                        broker_total_revenue,
                        brkr_addr_ln_5,
                        brkr_addr_ln_1,
                        brkr_rpii_flg,
                        brkr_addr_ln_2,
                        brkr_addr_ln_3,
                        brkr_addr_ln_4,
                        brkr_reg,
                        brkr_ctry,
                        brkr_naic,
                        brkr_legal_nm,
                        brkr_addr,
                        brkr_postal_cd,
                        brkr_phone_nbr,
                        brkr_fax_nbr,
                        brkr_am_best,
                        brkr_fortune_500,
                        brkr_mkt_cap,
                        brkr_ann_rev,
                        brkr_ticker,
                        brkr_d_and_b,
                        brkr_st,
                        brkr_addr_nm,
                        broker_email,
                        broker_zone,
                        drbrokertype,
                        drbrokerdesignation,
                        drpartnertype,
						broker_group_code,
				        broker_group,
						broker_type_code,
						broker_type,
						role,
						role_description
                    )
                    VALUES
                    (CS.be_id + @vn_max_key,
                        CS.be_cd,
                        CS.be_name,
                        @v_batch_key,
                        CS.hash_value,
                        CS.BROKER_GENERAL_1,
                        CS.BROKER_GENERAL_2,
                        CS.BROKER_TOTAL_REVENUE,
                        CS.BRKR_ADDR_LN_5,
                        CS.BRKR_ADDR_LN_1,
                        CS.BRKR_RPII_FLG,
                        CS.BRKR_ADDR_LN_2,
                        CS.BRKR_ADDR_LN_3,
                        CS.BRKR_ADDR_LN_4,
                        CS.BRKR_REG,
                        CS.BRKR_CTRY,
                        CS.BRKR_NAIC,
                        CS.BRKR_LEGAL_NM,
                        CS.BRKR_ADDR,
                        CS.BRKR_POSTAL_CD,
                        CS.BRKR_PHONE_NBR,
                        CS.BRKR_FAX_NBR,
                        CS.BRKR_AM_BEST,
                        CS.BRKR_FORTUNE_500,
                        CS.BRKR_MKT_CAP,
                        CS.BRKR_ANN_REV,
                        CS.BRKR_TICKER,
                        CS.BRKR_D_AND_B,
                        CS.BRKR_ST,
                        CS.BRKR_ADDR_NM,
                        CS.BROKER_EMAIL,
                        CS.BROKER_ZONE,
                        CS.DRBROKERTYPE,
                        CS.DRBROKERDESIGNATION,
                        CS.DRPARTNERTYPE,
						CS.broker_group_code,
				        CS.broker_group,
						CS.broker_type_code,
						CS.broker_type,
						CS.role,
						CS.role_description
                    )
                WHEN MATCHED AND CM.end_date = '9999-12-31'
                                 AND (CM.hash_value <> CS.hash_value) THEN
                    UPDATE SET CM.modify_batch_key = @v_batch_key,
                        CM.end_date = GETDATE()
                OUTPUT $Action Action_Out,
                     INSERTED.brkr_cd,
                     CS.be_name,
                     CS.hash_value,
                     INSERTED.be_id,
                     INSERTED.old_be_id,
                     @v_batch_key AS modify_batch_key,
                     1 AS update_mpd,
                     INSERTED.end_date,
                     CS.BROKER_GENERAL_1,
                     CS.BROKER_GENERAL_2,
                     CS.BROKER_TOTAL_REVENUE,
                     CS.BRKR_ADDR_LN_5,
                     CS.BRKR_ADDR_LN_1,
                     CS.BRKR_RPII_FLG,
                     CS.BRKR_ADDR_LN_2,
                     CS.BRKR_ADDR_LN_3,
                     CS.BRKR_ADDR_LN_4,
                     CS.BRKR_REG,
                     CS.BRKR_CTRY,
                     CS.BRKR_NAIC,
                     CS.BRKR_LEGAL_NM,
                     CS.BRKR_ADDR,
                     CS.BRKR_POSTAL_CD,
                     CS.BRKR_PHONE_NBR,
                     CS.BRKR_FAX_NBR,
                     CS.BRKR_AM_BEST,
                     CS.BRKR_FORTUNE_500,
                     CS.BRKR_MKT_CAP,
                     CS.BRKR_ANN_REV,
                     CS.BRKR_TICKER,
                     CS.BRKR_D_AND_B,
                     CS.BRKR_ST,
                     CS.BRKR_ADDR_NM,
                     CS.BROKER_EMAIL,
                     CS.BROKER_ZONE,
                     CS.DRBROKERTYPE,
                     CS.DRBROKERDESIGNATION,
                     CS.DRPARTNERTYPE,
					 CS.broker_group_code,
				     CS.broker_group,
					 CS.broker_type_code,
					 CS.broker_type,
					 CS.role,
					 CS.role_description
					 ) AS MERGE_OUT
            WHERE MERGE_OUT.Action_Out = 'UPDATE';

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
                = 'Error: Loading cognos.att_brkr between ' + CAST(@v_last_processed_event_id + 1 AS VARCHAR) + ' and '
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


