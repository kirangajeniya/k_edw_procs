-- Database: EDW_PREPROD
-- Schema: cognos
-- Procedure: usp_update_cognos_ri_att_old_be_id


CREATE PROCEDURE cognos.usp_update_cognos_ri_att_old_be_id
AS


    SET NOCOUNT ON;
    DECLARE @vs_process_name VARCHAR(100) ,
        @vn_last_processed_event_id BIGINT ,
        @vn_max_event_id BIGINT ,
        @vdt_process_start_datetime DATETIME ,
        @vdt_process_end_datetime DATETIME ,
        @vn_rows_processed BIGINT ,
        @vdt_data_datetime DATETIME ,
        @vs_user_message VARCHAR(8000) ,
        @vn_error INT ,
        @vn_error_severity INT ,
        @vn_error_state INT ,
        @vs_object_name VARCHAR(50);

    SET @vn_error = 0;
    SET @vs_process_name = OBJECT_SCHEMA_NAME(@@PROCID) + '.'
        + OBJECT_NAME(@@PROCID);
    SET @vn_rows_processed = 0;
    SET @vdt_process_start_datetime = CURRENT_TIMESTAMP;

    BEGIN TRY 
        
        BEGIN TRANSACTION; 


--Step 1: Update OLD_BE_ID for all cognos.att_* with the BE_ID of dbo.att_* tables for respective codes
        UPDATE  c
        SET     c.old_be_id = d.BE_ID
        FROM    cognos.att_contract AS c
                INNER JOIN dbo.att_contract AS d ON c.CONTRACT_NBR = d.CONTRACT_NBR COLLATE SQL_Latin1_General_CP1_CI_AS
                                                AND c.end_date = d.END_DATE
        WHERE   d.BE_ID <> ISNULL(c.old_be_id, '');

        UPDATE  c
        SET     c.old_be_id = d.BE_ID
        FROM    cognos.att_cntrct_sec AS c
                INNER JOIN dbo.att_cntrct_sec AS d ON c.CNTRCT_SEC_NBR = d.CNTRCT_SEC_NBR COLLATE SQL_Latin1_General_CP1_CI_AS
                                                AND c.end_date = d.END_DATE
        WHERE   d.BE_ID <> ISNULL(c.old_be_id, '');

        UPDATE  c
        SET     c.old_be_id = d.BE_ID
        FROM    cognos.att_tirs_clm AS c
                INNER JOIN dbo.att_tirs_clm AS d ON c.TIRS_CLM_CD = d.TIRS_CLM_CD COLLATE SQL_Latin1_General_CP1_CI_AS
                                                AND c.end_date = d.END_DATE
        WHERE   d.BE_ID <> ISNULL(c.old_be_id, '');

        UPDATE  c
        SET     c.old_be_id = d.BE_ID
        FROM    cognos.att_clm_txn AS c
                INNER JOIN dbo.att_clm_txn AS d ON c.CLM_TXN_CD = d.CLM_TXN_CD COLLATE SQL_Latin1_General_CP1_CI_AS
                                                AND c.end_date = d.END_DATE
        WHERE   d.BE_ID <> ISNULL(c.old_be_id, '');
	
		-- TIRS EDW2
		UPDATE  c
        SET     c.old_be_id = d.BE_ID
        FROM    cognos.att_fnl_dsp AS c
        INNER JOIN dbo.att_fnl_dsp AS d ON c.fnl_dsp_cd = d.fnl_dsp_CD COLLATE SQL_Latin1_General_CP1_CI_AS
        WHERE   d.BE_ID <> ISNULL(c.old_be_id, '');
		
        UPDATE  c
        SET     c.old_be_id = d.BE_ID
        FROM    cognos.att_liab_assmnt AS c
        INNER JOIN dbo.att_liab_assmnt AS d ON c.liab_assmnt_cd = d.liab_assmnt_CD COLLATE SQL_Latin1_General_CP1_CI_AS
        WHERE   d.BE_ID <> ISNULL(c.old_be_id, '');
		
        UPDATE  c
        SET     c.old_be_id = d.BE_ID
        FROM    cognos.att_sunst_clse AS c
        INNER JOIN dbo.att_sunst_clse AS d ON c.sunst_clse_cd = d.sunst_clse_CD COLLATE SQL_Latin1_General_CP1_CI_AS
        WHERE   d.BE_ID <> ISNULL(c.old_be_id, '');
		
        UPDATE  c
        SET     c.old_be_id = d.BE_ID
        FROM    cognos.att_sir AS c
        INNER JOIN dbo.att_sir AS d ON c.sir_cd = d.sir_CD COLLATE SQL_Latin1_General_CP1_CI_AS
        WHERE   d.BE_ID <> ISNULL(c.old_be_id, '');
		
        UPDATE  c
        SET     c.old_be_id = d.BE_ID
        FROM    cognos.att_LAST_UPDT_USER AS c
        INNER JOIN dbo.att_LAST_UPDT_USER AS d ON c.LAST_UPDT_USER_CD = d.LAST_UPDT_USER_CD COLLATE SQL_Latin1_General_CP1_CI_AS
        WHERE   d.BE_ID <> ISNULL(c.old_be_id, '');
		
        UPDATE  c
        SET     c.old_be_id = d.BE_ID
        FROM    cognos.att_DFND_ACT_EXPOS AS c
        INNER JOIN dbo.att_DFND_ACT_EXPOS AS d ON c.DFND_ACT_EXPOS_CD = d.DFND_ACT_EXPOS_CD COLLATE SQL_Latin1_General_CP1_CI_AS
        WHERE   d.BE_ID <> ISNULL(c.old_be_id, '');
		
        UPDATE  c
        SET     c.old_be_id = d.BE_ID
        FROM    cognos.att_CNTRCT_PRTY AS c
        INNER JOIN dbo.att_CNTRCT_PRTY AS d ON c.CNTRCT_PRTY_CD = d.CNTRCT_PRTY_CD COLLATE SQL_Latin1_General_CP1_CI_AS
        WHERE   d.BE_ID <> ISNULL(c.old_be_id, '');
		
        UPDATE  c
        SET     c.old_be_id = d.BE_ID
        FROM    cognos.att_BILL_COMPANY AS c
        INNER JOIN dbo.att_BILL_COMPANY AS d ON c.BILL_COMPANY_CD = d.BILL_COMPANY_CD COLLATE SQL_Latin1_General_CP1_CI_AS
        WHERE   d.BE_ID <> ISNULL(c.old_be_id, '');

        UPDATE  c
        SET     c.old_be_id = d.BE_ID
        FROM    cognos.att_BRKR_COMPANY AS c
        INNER JOIN dbo.att_BRKR_COMPANY AS d ON c.BRKR_COMPANY_CD = d.BRKR_COMPANY_CD COLLATE SQL_Latin1_General_CP1_CI_AS
        WHERE   d.BE_ID <> ISNULL(c.old_be_id, '');

        UPDATE  c
        SET     c.old_be_id = d.BE_ID
        FROM    cognos.att_MGA_COMPANY AS c
        INNER JOIN dbo.att_MGA_COMPANY AS d ON c.MGA_COMPANY_CD = d.MGA_COMPANY_CD COLLATE SQL_Latin1_General_CP1_CI_AS
        WHERE   d.BE_ID <> ISNULL(c.old_be_id, '');

        UPDATE  c
        SET     c.old_be_id = d.BE_ID
        FROM    cognos.att_SCHDL_COMPANY AS c
        INNER JOIN dbo.att_SCHDL_COMPANY AS d ON c.SCHDL_COMPANY_CD = d.SCHDL_COMPANY_CD COLLATE SQL_Latin1_General_CP1_CI_AS
        WHERE   d.BE_ID <> ISNULL(c.old_be_id, '');

        UPDATE  c
        SET     c.old_be_id = d.BE_ID
        FROM    cognos.att_COMPANY_DOMICILE AS c
        INNER JOIN dbo.att_COMPANY_DOMICILE AS d ON c.CTRY_CD = d.CTRY_CD COLLATE SQL_Latin1_General_CP1_CI_AS
        WHERE   d.BE_ID <> ISNULL(c.old_be_id, '');

        UPDATE  c
        SET     c.old_be_id = d.BE_ID
        FROM    cognos.att_cedng_company AS c
        INNER JOIN dbo.att_cedng_company AS d ON c.cedng_company_CD = d.cedng_company_CD COLLATE SQL_Latin1_General_CP1_CI_AS
        WHERE   d.BE_ID <> ISNULL(c.old_be_id, '');
		
        UPDATE  c
        SET     c.old_be_id = d.BE_ID
        FROM    cognos.att_last_mod AS c
        INNER JOIN dbo.att_last_mod AS d ON c.last_mod_CD = d.last_mod_CD COLLATE SQL_Latin1_General_CP1_CI_AS
        WHERE   d.BE_ID <> ISNULL(c.old_be_id, '');
		
        UPDATE  c
        SET     c.old_be_id = d.BE_ID
        FROM    cognos.att_clm_txn AS c
        INNER JOIN dbo.att_clm_txn AS d ON c.clm_txn_CD = d.clm_txn_CD COLLATE SQL_Latin1_General_CP1_CI_AS
        WHERE   d.BE_ID <> ISNULL(c.old_be_id, '');

		UPDATE  c
        SET     c.old_be_id = d.BE_ID
        FROM    cognos.ATT_SUB_DEPT AS c
        INNER JOIN dbo.ATT_SUB_DEPT AS d ON c.SUB_DEPT_CD = d.SUB_DEPT_CD COLLATE SQL_Latin1_General_CP1_CI_AS
        WHERE   d.BE_ID <> ISNULL(c.old_be_id, '');
		
		UPDATE  c
        SET     c.old_be_id = d.BE_ID
        FROM    cognos.ATT_DIV AS c
        INNER JOIN dbo.ATT_DIV AS d ON c.DIV_CD = d.DIV_CD COLLATE SQL_Latin1_General_CP1_CI_AS
        WHERE   d.BE_ID <> ISNULL(c.old_be_id, '');

		UPDATE  c
        SET     c.old_be_id = d.BE_ID
        FROM    cognos.ATT_BRKRGRP AS c
        INNER JOIN dbo.ATT_BRKRGRP AS d ON c.brkrgrp_cd = d.BRKRGRP_CD COLLATE SQL_Latin1_General_CP1_CI_AS
        WHERE   d.BE_ID <> ISNULL(c.old_be_id, '');
		

		-- end TIRS EDW2

--Step 2: Update null OLD_BE_ID of cognos.att_ tables with 'P.'+ be_id

        UPDATE  c
        SET     c.old_be_id = 'P' + CAST(c.be_id AS VARCHAR(10))
        FROM    cognos.att_contract AS c
        WHERE   NOT EXISTS ( SELECT 1
                             FROM   dbo.att_contract AS d
                             WHERE  c.CONTRACT_NBR = d.CONTRACT_NBR COLLATE SQL_Latin1_General_CP1_CI_AS
                                    AND c.end_date = d.END_DATE 
									)
                --AND c.be_id > 1;

        UPDATE  c
        SET     c.old_be_id = 'P' + CAST(c.be_id AS VARCHAR(10))
        FROM    cognos.att_cntrct_sec AS c
        WHERE   NOT EXISTS ( SELECT 1
                             FROM   dbo.att_cntrct_sec AS d
                             WHERE  c.CNTRCT_SEC_NBR = d.CNTRCT_SEC_NBR COLLATE SQL_Latin1_General_CP1_CI_AS
                                    AND c.end_date = d.END_DATE 
									)
                --AND c.be_id > 1;

        UPDATE  c
        SET     c.old_be_id = 'P' + CAST(c.be_id AS VARCHAR(10))
        FROM    cognos.att_tirs_clm AS c
        WHERE   NOT EXISTS ( SELECT 1
                             FROM   dbo.att_tirs_clm AS d
                             WHERE  c.TIRS_CLM_CD = d.TIRS_CLM_CD COLLATE SQL_Latin1_General_CP1_CI_AS
                                    AND c.end_date = d.END_DATE 
									)
                --AND c.be_id > 1;

        UPDATE  c
        SET     c.old_be_id = 'P' + CAST(c.be_id AS VARCHAR(10))
        FROM    cognos.att_clm_txn AS c
        WHERE   NOT EXISTS ( SELECT 1
                             FROM   dbo.att_clm_txn AS d
                             WHERE  c.CLM_TXN_CD = d.CLM_TXN_CD COLLATE SQL_Latin1_General_CP1_CI_AS
                                    AND c.end_date = d.END_DATE 
									)
                --AND c.be_id > 1;

-- End of update cognos att table(s)

--update build_control ri_att_date value here?
-- SELECT * FROM edw_preprod.edw2.build_control  -- 2022-03-06 00:00:00.000


        SET @vn_rows_processed = ROWCOUNT_BIG();
        SET @vn_last_processed_event_id = SCOPE_IDENTITY();
        SET @vdt_process_end_datetime = CURRENT_TIMESTAMP;
        SELECT  @vn_max_event_id = ISNULL(@vn_last_processed_event_id,
                                          @vn_max_event_id);
        SELECT  @vdt_data_datetime = ( SELECT   sql_date
                                       FROM     ETL.dbo.day
                                       WHERE    today = 1
                                     );    

		/*Update etl_controller:*/
        EXEC ETL.dbo.update_etl_controller @ps_process_name = @vs_process_name,
            @pn_rows_processed = @vn_rows_processed,
            @pdt_data_datetime = @vdt_data_datetime,
            @pdt_process_start_datetime = @vdt_process_start_datetime,
            @pdt_process_end_datetime = @vdt_process_end_datetime,
            @pn_error_number = @vn_error, @ps_comment = NULL,
            @pn_max_processed_event_id = @vn_max_event_id;						
        COMMIT TRANSACTION; 

    END TRY

    BEGIN CATCH
        IF @@TRANCOUNT > 0
            BEGIN
                ROLLBACK TRANSACTION;
            END;

        SET @vdt_process_end_datetime = CURRENT_TIMESTAMP;

        SET @vs_user_message = 'Error: Loading table_name between '
            + CAST(@vn_last_processed_event_id + 1 AS VARCHAR) + ' and '
            + CAST(@vn_max_event_id AS VARCHAR) + '.';

		/*Update etl_controller:*/

        EXEC ETL.dbo.update_etl_controller @ps_process_name = @vs_process_name,
            @pn_rows_processed = @vn_rows_processed,
            @pdt_process_start_datetime = @vdt_process_start_datetime,
            @pdt_data_datetime = @vdt_data_datetime,
            @pdt_process_end_datetime = @vdt_process_end_datetime,
            @pn_error_number = @vn_error, @ps_comment = @vs_user_message,
            @pn_max_processed_event_id = @vn_max_event_id;
            		/*Log error in error_log table */

        EXEC ETL.dbo.insert_error_log @process_name = @vs_process_name,
            @object_name = @vs_object_name, @user_message = @vs_user_message,
            @status = 0, @remedy = 'Contact EDW team';

		/*Raise error to SQL Agent*/

        SET @vs_user_message = ERROR_MESSAGE();
        SET @vn_error_severity = ERROR_SEVERITY();
        SET @vn_error_state = ERROR_STATE();

        RAISERROR ( @vs_user_message, @vn_error_severity, @vn_error_state );

    END CATCH;	


