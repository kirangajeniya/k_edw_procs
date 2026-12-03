-- Database: EDW_Staging
-- Schema: tirs
-- Procedure: usp_load_tds_ri_claims


-- exec [tirs].[usp_load_tds_ri_claims]
--SELECT top 1000 * FROM [tirs].[tds_ri_claims]
--

CREATE PROCEDURE [tirs].[usp_load_tds_ri_claims] -- runtime 9 secs
AS

SET NOCOUNT ON;

DECLARE @vs_process_name VARCHAR(100),
        @vn_last_processed_event_id BIGINT,
        @vn_max_event_id BIGINT,
        @vdt_process_start_datetime DATETIME,
        @vdt_process_end_datetime DATETIME,
        @vn_rows_processed BIGINT,
        @vdt_data_datetime DATETIME,
        @vs_user_message VARCHAR(8000),
        @vn_error INT,
        @vn_error_severity INT,
        @vn_error_state INT,
        @vs_object_name VARCHAR(50);

SET @vn_error = 0;
SET @vs_process_name = OBJECT_SCHEMA_NAME(@@PROCID) + '.' + OBJECT_NAME(@@PROCID);
SET @vn_rows_processed = 0;
SET @vdt_process_start_datetime = CURRENT_TIMESTAMP;

BEGIN TRY
  
  /*
		Declare @NumberOfdays int
		Set @NumberOfDays=(SELECT	control_value_int 
							FROM	EDW_PREPROD.EDW2.BUILD_CONTROL
							WHERE	control_name='edw2_tirs_days_to_stage');

		Declare @ri_att_date datetime
		Set @ri_att_date = (SELECT control_value_date 
							FROM EDW_PREPROD.EDW2.BUILD_CONTROL
							WHERE	control_name = 'ri_att_date');

	*/
	DECLARE @cdc_date DATE = (SELECT DATEADD(DAY, -2, CAST(etlData AS DATETIME)) FROM EDW_Staging.dbo._ETLControl WHERE etlKey = 'TIRS_CDC_Date' )

	BEGIN TRANSACTION;

    TRUNCATE TABLE [tirs].[tds_ri_claims]

    INSERT INTO [tirs].[tds_ri_claims]
               ([CLM_TXN_CD]
               ,[TXN_CURR_CD]
               ,[STLMT_CURR_CD]
               ,[CLM_CURR_CD]
               ,[CNTRCT_SEC_NBR]
               ,[ACCNT_YR]
               ,[REGT_DT]
               ,[PYMNT_REQ_DT]
               ,[LAST_MOD_TCH_DT]
               ,[SUN_EXPRT_DT]
               ,[ENTR_DT]
               ,[LOSS_DT]
               ,[RPRT_DT]
               ,[DSP_DT]
               ,[CDNT_CLSD_DT]
               ,[PLCY_PRD_FRM]
               ,[PLCY_PRD_TO]
               ,[LAST_MOD_DT]
               ,[TRANSACTION_DATE]
               ,[TRANSACTION_REFERENCE]
               ,[CLM_CD]
               --,[AWAC_EXPNS_UNITS]
               --,[CHNG_AC_RES_UNITS]
               --,[CHNG_LAE_UNITS]
               --,[CHNG_RES_UNITS]
               --,[CHNG_RES_FGU_UNITS]
               --,[EXPNS_AMT_UNITS]
               --,[EXPNS_FGU_UNITS]
               --,[IDMNT_AMT_UNITS]
               --,[IDMNT_FGU_UNITS]
               --,[REC_AMT_UNITS]
               --,[RINST_PREM_UNITS]
               --,[STLMT_AMT_UNITS]
               --,[TAX_UNITS]
               --,[BRKRG_UNITS]
               --,[CHG_TOTAL_INCURRED_UNITS]
               --,[CLAIM_TOTAL_PAID_UNITS]
               ,[TOT_PAID]
               ,[CHG_TOT_INCURRED]
               ,[AWAC_EXPNS]
               ,[CHNG_AC_RESRV]
               ,[CHNG_LAE]
               ,[CHNG_RESRV]
               ,[CHNG_RES_FGU]
               ,[EXPNS_AMT]
               ,[EXP_FGU]
               ,[IDMNT_AMT]
               ,[IDMNT_FGU]
               ,[REC_AMT]
               ,[RINST_PREM]
               ,[STLMT_AMT]
               ,[TAX]
               ,[BRKRG]
               ,[concatenated_audit_string]
               ,[hash_byte_audit_number]
               ,[audit_number]
               ,[edw_audit_number]
               ,[source_key])
    SELECT     tds.CLM_TXN_CD
               ,tds.TXN_CURR_CD
               ,tds.STLMT_CURR_CD
               ,tds.CLM_CURR_CD
               ,(tds.CNTRCT_SEC_NBR + COALESCE((CAST(sect.section_no as varchar)), '')) AS CNTRCT_SEC_NBR
               ,tds.ACCNT_YR
               ,tds.REGT_DT
               ,tds.PYMNT_REQ_DT
               ,tds.LAST_MOD_TCH_DT
               ,tds.SUN_EXPRT_DT
               ,tds.ENTR_DT
               ,tds.LOSS_DT
               ,tds.RPRT_DT
               ,tds.DSP_DT
               ,tds.CDNT_CLSD_DT
               ,tds.PLCY_PRD_FRM
               ,tds.PLCY_PRD_TO
               ,tds.LAST_MOD_DT
			   ,CAST(REPLACE(REPLACE(tds.ENTR_DT,'D','/'),'M','/') AS DATETIME) AS TRANSACTION_DATE
			   ,'' AS TRANSACTION_REFERENCE
               ,tds.CLM_CD
               --,[AWAC_EXPNS_UNITS]
               --,[CHNG_AC_RES_UNITS]
               --,[CHNG_LAE_UNITS]
               --,[CHNG_RES_UNITS]
               --,[CHNG_RES_FGU_UNITS]
               --,[EXPNS_AMT_UNITS]
               --,[EXPNS_FGU_UNITS]
               --,[IDMNT_AMT_UNITS]
               --,[IDMNT_FGU_UNITS]
               --,[REC_AMT_UNITS]
               --,[RINST_PREM_UNITS]
               --,[STLMT_AMT_UNITS]
               --,[TAX_UNITS]
               --,[BRKRG_UNITS]
               --,[CHG_TOTAL_INCURRED_UNITS]
               --,[CLAIM_TOTAL_PAID_UNITS]
               ,tds.TOT_PAID
               ,tds.CHG_TOT_INCURRED
               ,tds.AWAC_EXPNS
               ,tds.CHNG_AC_RESRV
               ,tds.CHNG_LAE
               ,tds.CHNG_RESRV
               ,tds.CHNG_RES_FGU
               ,tds.EXPNS_AMT
               ,tds.EXP_FGU
               ,tds.IDMNT_AMT
               ,tds.IDMNT_FGU
               ,tds.REC_AMT
               ,tds.RINST_PREM
               ,tds.STLMT_AMT
               ,tds.TAX
               ,tds.BRKRG,
      NULL AS concatenated_audit_string,
      NULL AS hash_byte_audit_number,
      NULL AS audit_number,
      NULL AS edw_audit_number,
      4 AS source_key
	FROM SRC_TIRS_DB.[SSIS].[vw_TIRS_Claim_TDS] tds
	LEFT JOIN (SELECT DISTINCT trty_key, section_key, section_no FROM SRC_TIRS_DB.dbo.EDW_UW_03SubjBus) sect
	--LEFT JOIN SRC_TIRS_DB.dbo.EDW_UW_03SubjBus sect  -- introduces duplicates
	ON tds.trty_key = sect.trty_key
	AND tds.section_key = sect.section_key
	WHERE (tds.touch_dt > @cdc_date OR tds.lastmod_dt > @cdc_date) 
	
	-- update from [SSIS].[usp_TIRS_PostCleanup] which is being deactivated
	UPDATE [tirs].[tds_ri_claims]
	SET PLCY_PRD_FRM = '1986M09D08'
	WHERE CLM_TXN_CD in ('8773','1187')

    /*-------------------------------------------------------------------*/
	-- select top 10 * from EDW_Staging.tirs.tds_ri_claims
    UPDATE EDW_Staging.tirs.tds_ri_claims
    SET hash_byte_audit_number = CAST(HASHBYTES(
                                                   'MD5',
                                                   CONCAT(
                                                             CLM_CD,
                                                             CLM_TXN_CD,
                                                             --CNTRCT_SEC_NBR
                                                             CAST(TRANSACTION_DATE AS date)
                                                         )
                                               ) AS VARCHAR(32)),
        concatenated_audit_string = CONCAT(
                                              CLM_CD,
                                              '_',
                                              CLM_TXN_CD,
                                              '_',
                                              --CNTRCT_SEC_NBR
                                              CAST(TRANSACTION_DATE AS date)
                                          ),
        TRANSACTION_REFERENCE = CONCAT(
                                              CLM_CD,
                                              '_',
                                              CLM_TXN_CD,
                                              '_',
                                              --CNTRCT_SEC_NBR
                                              CAST(TRANSACTION_DATE AS date)
                                          )
	WHERE 1=1

    --SELECT * FROM EDW_Staging.tirs.tds_ri_claims

    --TEMP/DEBUG CODE
    --EXCLUDE ALL CLAIMS THAT WE ALREADY HAVE FROM TIRS
    --DELETE FROM EDW_STAGING.tirs.tds_ri_claims
    --WHERE CLM_TXN_CD COLLATE DATABASE_DEFAULT IN (SELECT CLM_TXN_CD FROM EDW_preprod.dbo.map_tirs_clm WHERE END_DATE = '9999-12-31 00:00:00.000'
    --AND TIRS_CLM_CD NOT LIKE 'L%'
    --AND TIRS_CLM_CD NOT LIKE 'N%')

    --DELETE FROM EDW_STAGING.tirs.tds_ri_claims
    --WHERE CLM_TXN_CD NOT IN (SELECT CLM_TXN_CD FROM EDW_STAGING.tirs.claimTransaction)

    --rowcount for etl_controller record
    SELECT @vn_rows_processed = COUNT(*) FROM EDW_STAGING.tirs.tds_ri_claims

    /*Gather info for etl_controller*/

    SET @vn_last_processed_event_id = SCOPE_IDENTITY();
    SET @vdt_process_end_datetime = CURRENT_TIMESTAMP;
    SELECT @vn_max_event_id = ISNULL(@vn_last_processed_event_id, @vn_max_event_id);

    SELECT @vdt_data_datetime =
    (
        SELECT sql_date FROM ETL.dbo.day WHERE today = 1
    );

    /*Update etl_controller:*/

    EXEC ETL.dbo.update_etl_controller @ps_process_name = @vs_process_name,
                                       @pn_rows_processed = @vn_rows_processed,
                                       @pdt_data_datetime = @vdt_data_datetime,
                                       @pdt_process_start_datetime = @vdt_process_start_datetime,
                                       @pdt_process_end_datetime = @vdt_process_end_datetime,
                                       @pn_error_number = @vn_error,
                                       @ps_comment = NULL,
                                       @pn_max_processed_event_id = @vn_max_event_id;

    COMMIT TRANSACTION;

END TRY
BEGIN CATCH

    IF @@TRANCOUNT > 0
    BEGIN
        ROLLBACK TRANSACTION;
    END;

    SET @vdt_process_end_datetime = CURRENT_TIMESTAMP;

    SET @vs_user_message
        = 'Error: Loading table_name between ' + CAST(@vn_last_processed_event_id + 1 AS VARCHAR) + ' and '
          + CAST(@vn_max_event_id AS VARCHAR) + '.';

    /*Update etl_controller:*/

    EXEC ETL.dbo.update_etl_controller @ps_process_name = @vs_process_name,
                                       @pn_rows_processed = @vn_rows_processed,
                                       @pdt_process_start_datetime = @vdt_process_start_datetime,
                                       @pdt_data_datetime = @vdt_data_datetime,
                                       @pdt_process_end_datetime = @vdt_process_end_datetime,
                                       @pn_error_number = @vn_error,
                                       @ps_comment = @vs_user_message,
                                       @pn_max_processed_event_id = @vn_max_event_id;

    /*Log error in error_log table */

    EXEC ETL.dbo.insert_error_log @process_name = @vs_process_name,
                                  @object_name = @vs_object_name,
                                  @user_message = @vs_user_message,
                                  @status = 0,
                                  @remedy = 'Contact EDW team';

    /*Raise error to SQL Agent*/

    SET @vs_user_message = ERROR_MESSAGE();
    SET @vn_error_severity = ERROR_SEVERITY();
    SET @vn_error_state = ERROR_STATE();

    RAISERROR(@vs_user_message, @vn_error_severity, @vn_error_state);

END CATCH;
