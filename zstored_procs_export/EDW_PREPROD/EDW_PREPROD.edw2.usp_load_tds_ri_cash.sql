-- Database: EDW_PREPROD
-- Schema: edw2
-- Procedure: usp_load_tds_ri_cash


CREATE PROCEDURE edw2.usp_load_tds_ri_cash
    (
      @p_source_key TINYINT
    )
	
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
        @vs_object_name VARCHAR(50),
        @source_key TINYINT;

    SET @vn_error = 0;
    SET @vs_process_name = OBJECT_SCHEMA_NAME(@@PROCID) + '.' + OBJECT_NAME(@@PROCID);
    SET @vn_rows_processed = 0;
    SET @vdt_process_start_datetime = CURRENT_TIMESTAMP;
    SET @source_key = @p_source_key;  -- proc much faster when using local variable rather than parameter

  IF EXISTS ( SELECT  *
                FROM    tempdb.dbo.sysobjects
                WHERE   id = OBJECT_ID('tempdb.dbo.##missing_audit_numbers') )
    DROP TABLE ##missing_audit_numbers;

    --list the new audit numbers to load into the tds
    SELECT DISTINCT
           stg.audit_number
    INTO ##missing_audit_numbers
    FROM aw_stg.cognos.stage_tds_ri_cash stg
        LEFT OUTER JOIN EDW_PREPROD.edw2.tds_ri_cash tds
            ON stg.audit_number COLLATE DATABASE_DEFAULT = tds.audit_number
               AND stg.source_key = tds.source_key
    WHERE stg.source_key = @source_key
          --AND insert_datetime > GETDATE() - 15
          AND tds.audit_number IS NULL;

    BEGIN TRY

        BEGIN TRANSACTION;

--TRUNCATE TABLE EDW_PREPROD.[edw2].[tds_ri_cash]

--TRANSACTION_DATE may be date transaction appeared in edw rather than a source field

INSERT INTO EDW_PREPROD.[edw2].[tds_ri_cash]
           ([RECON_OID]
	         ,[CONTRACT_OID]
	         ,[TIRS_CASH_PRD_CLSD_DAY__O]
	         ,[TIRS_CASH_PRD_BOOK_ITEM_D]
	         ,[TIRS_CASH_RECON_CRTD_DT_D]
	         ,[TIRS_CASH_RECON_REV_DT_DA]
	         ,[TIRS_ORIG_TIRS_ORIG_CURR_]
	         ,[TIRS_SETT_TIRS_ORIG_CURR_]
	         ,[TRANSACTION_DATE]
	         ,[TRANSACTION_REFERENCE]
	         ,[CashRecvdCode]
	         ,[SettExchngRate]
	         ,[GRSS_APPL_AMT_UNITS]
	         ,[NET_APPL_AMT_UNITS]
	         ,[WRTOFF_AMT_UNITS]
	         ,[GRSS_APPL_AMT]
	         ,[NET_APPL_AMT]
	         ,[WRTOFF_AMT]
	         ,[GRSS_APPL_A_1]
	         ,[NET_APPL_A_1]
	         ,[WRTOFF_A_1]
	         ,[NET_APPLD_AMT_SETT]
           ,[audit_number]
           ,[source_key]
           )

--SELECT TOp 10 * FROM aw_stg.[cognos].[stage_tds_ri_cash] stg WHERE stg.source_key = 4
--SELECT TOP 10 * FROM edw_preprod.whsusr.rs_ri_cash WHERE source_key = 4

--SELECT TOP 10 * FROM [EDW_Staging].[phoenix].[tds_ri_cash] WHERE RECON_CD IS NOT NULL
--AND CNTRCT_NBR = '176702020'

--SELECT TOP 10 * FROM aw_stg.cognos.stage_tds_ri_cash WHERE RECON_CD IS NOT NULL
--AND CNTRCT_NBR = '176702020'

--SELECT TOp 10 * FROM EDW_PREPROD.dbo.ATT_RECON WHERE END_DATE = '9999-12-31 00:00:00.000' ORDER BY START_DATE DESC
--SELECT TOp 10 * FROM EDW_PREPROD.cognos.ATT_RECON WHERE END_DATE = '9999-12-31 00:00:00.000' ORDER BY START_DATE DESC
--SELECT LEFT(RECON_CD,1) AS RECON, COUNT(*) FROM EDW_PREPROD.dbo.ATT_RECON WHERE END_DATE = '9999-12-31 00:00:00.000' GROUP BY LEFT(RECON_CD,1) ORDER BY LEFT(RECON_CD,1)
--SELECT * FROM EDW_PREPROD.dbo.ATT_RECON WHERE END_DATE = '9999-12-31 00:00:00.000' AND ISNUMERIC(LEFT(RECON_CD,1)) = 0 ORDER BY START_DATE DESC
--SELECT * FROM EDW_PREPROD.dbo.ATT_RECON WHERE END_DATE = '9999-12-31 00:00:00.000' AND LEFT(RECON_CD,1) = '-' ORDER BY START_DATE DESC
--SELECT TOp 10 * FROM EDW_PREPROD.cognos.ATT_RECON WHERE END_DATE = '9999-12-31 00:00:00.000' ORDER BY START_DATE DESC

--SELECT TOp 10 * FROM EDW_PREPROD.dbo.ATT_LEDGER WHERE END_DATE = '9999-12-31 00:00:00.000' ORDER BY START_DATE DESC
--SELECT LEFT(LEDGER_CD,1) AS RECON, COUNT(*) FROM EDW_PREPROD.dbo.ATT_LEDGER WHERE END_DATE = '9999-12-31 00:00:00.000' GROUP BY LEFT(LEDGER_CD,1) ORDER BY LEFT(LEDGER_CD,1)

--SELECT TOp 10 * FROM EDW_PREPROD.cognos.att_contract WHERE END_DATE = '9999-12-31 00:00:00.000' ORDER BY START_DATE DESC


--Kalido TDS query
/*
SELECT     NET_APPL_AMT, WRTOFF_AMT, GRSS_APPL_AMT, CNTRCT_NBR as CONTRACT, RECON_CD as RECON
, RECON_CRTD_DT as TIRS_CASH_RECON_CRTD_DT_DAY_, RECON_LAST_REV_DT as TIRS_CASH_RECON_REV_DT_DAY_
, PRD_BOOK_ITEM as TIRS_CASH_PRD_BOOK_ITEM_DAY_, CASH_PRD_CLSD as TIRS_CASH_PRD_CLSD_DAY_
, SETTL_CURR_CD,ORIG_CURR_CD,RT_TO_SETTL_CURR,NET_APPL_AMT_IN_SETTL_CURR as NET_APPL_AMT_SETT
,CASH_RD_CD,  CONVERT(varchar(255), newid()) as TRANSACTION_REF,  ORIG_CURR_CD_Kalido
, substring(RECON_CRTD_DT,6,2) + '/' + Substring(RECON_CRTD_DT,9,2) +'/' + substring(RECON_CRTD_DT,1,4) AS TRANSACTION_DATE
FROM EDW_staging.dbo.TIRS_CSH_STG_TDS_CASH
*/

--two problems:
--1 we need audit numbers assigned to the existing fact
--2 We need to apply exchange rates to incoming recorcds

--we want our final field names here to match rs_ri_cash
SELECT --stg.CLM_TXN_CD,
  ar.old_be_id AS [RECON_OID]
, ac.old_be_id AS [CONTRACT_OID]
, dy_CASH_PRD_CLSD.BE_ID AS [TIRS_CASH_PRD_CLSD_DAY__O]  -- CASH_PRD_CLSD
, dy_PRD_BOOK_ITEM.BE_ID AS [TIRS_CASH_PRD_BOOK_ITEM_D]  -- PRD_BOOK_ITEM  -- problem?
--, stg.RECON_CRTD_DT
, dy_RECON_CRTD_DT.BE_ID AS [TIRS_CASH_RECON_CRTD_DT_D]  -- RECON_CRTD_DT  -- problem?
, dy_RECON_LAST_REV_DT.BE_ID AS [TIRS_CASH_RECON_REV_DT_DA]  -- RECON_LAST_REV_DT
, stg.ORIG_CURR_CD AS [TIRS_ORIG_TIRS_ORIG_CURR_]
, stg.SETTL_CURR_CD AS [TIRS_SETT_TIRS_ORIG_CURR_]
--, @vdt_process_start_datetime AS [TRANSACTION_DATE]
, substring(stg.RECON_CRTD_DT,6,2) + '/' + Substring(stg.RECON_CRTD_DT,9,2) +'/' + substring(stg.RECON_CRTD_DT,1,4) AS TRANSACTION_DATE
, stg.audit_number AS [TRANSACTION_REFERENCE]
, stg.CASH_RD_CD AS [CashRecvdCode]
, stg.RT_TO_SETTL_CURR AS [SettExchngRate]
, stg.ORIG_CURR_CD AS [GRSS_APPL_AMT_UNITS]
, stg.ORIG_CURR_CD AS [NET_APPL_AMT_UNITS]
, stg.ORIG_CURR_CD AS [WRTOFF_AMT_UNITS]
, stg.GRSS_APPL_AMT AS [GRSS_APPL_AMT]  -- USD values
, stg.NET_APPL_AMT AS [NET_APPL_AMT]  -- USD values
, stg.WRTOFF_AMT AS [WRTOFF_AMT]  -- USD values
, stg.GRSS_APPL_AMT AS [GRSS_APPL_A_1]  -- original currency amounts
, stg.NET_APPL_AMT AS [NET_APPL_A_1]  -- original currency amounts
, stg.WRTOFF_AMT AS [WRTOFF_A_1]  -- original currency amounts
, stg.NET_APPL_AMT_IN_SETTL_CURR AS [NET_APPLD_AMT_SETT]


--, stg.audit_number
, stg.audit_number AS audit_number
, stg.source_key
--SELECT * 
FROM --edw_staging.dbo.TIRS_STG_CLM_TDS_Claim_LLYDS stg

aw_stg.[cognos].[stage_tds_ri_cash] stg


LEFT JOIN EDW_PREPROD.cognos.att_recon ar
--ON CAST(stg.RECON_CD AS varchar) = ar.RECON_CD
ON stg.RECON_CD = ar.RECON_CD
AND ar.END_DATE = '9999-12-31 00:00:00.000'

LEFT JOIN EDW_PREPROD.cognos.att_contract ac
ON stg.CNTRCT_NBR = ac.CONTRACT_NBR
AND ac.END_DATE = '9999-12-31 00:00:00.000'

LEFT JOIN etl.dbo.day dy_CASH_PRD_CLSD
ON stg.CASH_PRD_CLSD = dy_CASH_PRD_CLSD.kalido_join_date-- = '2016M02D02'

LEFT JOIN etl.dbo.day dy_PRD_BOOK_ITEM
ON stg.PRD_BOOK_ITEM = dy_PRD_BOOK_ITEM.kalido_join_date-- = '2016M02D02'

LEFT JOIN etl.dbo.day dy_RECON_CRTD_DT
ON stg.RECON_CRTD_DT = dy_RECON_CRTD_DT.kalido_join_date-- = '2016M02D02'

LEFT JOIN etl.dbo.day dy_RECON_LAST_REV_DT
ON stg.RECON_LAST_REV_DT = dy_RECON_LAST_REV_DT.kalido_join_date-- = '2016M02D02'


--LEFT JOIN EDW_PREPROD.[cognos].[att_orig_curr] oc_CLM_CURR_CD  -- using cognos.att_orig_curr rather than dbo.ATT_TIRS_ORIG_CURR for this... problematic?
--ON stg.CLM_CURR_CD = oc_CLM_CURR_CD.orig_curr_cd
--AND oc_CLM_CURR_CD.END_DATE = '9999-12-31 00:00:00.000'

WHERE stg.RECON_CD IS NOT NULL
--AND stg.CNTRCT_NBR = '176702020'

--AND stg.CNTRCT_NBR = 159892013
--AND stg.CASH_RD_CD IN (102728, 102730, 102730)

AND stg.audit_number IN (SELECT DISTINCT audit_number FROM ##missing_audit_numbers)

 
        /*Gather info for etl_controller*/

        SET @vn_last_processed_event_id = SCOPE_IDENTITY();
        SET @vdt_process_end_datetime = CURRENT_TIMESTAMP;
        SELECT @vn_max_event_id = ISNULL(@vn_last_processed_event_id,
                                            @vn_max_event_id
                                        );

        SELECT @vdt_data_datetime =
        (
            SELECT sql_date FROM ETL.dbo.day WHERE today = 1
        );

		ENDPROC:
			SET @vdt_process_end_datetime  =  CURRENT_TIMESTAMP

        /*Update etl_controller:*/

        EXEC ETL.dbo.update_etl_controller @ps_process_name = @vs_process_name,
            @pn_rows_processed = @vn_rows_processed,
            @pdt_data_datetime = @vdt_data_datetime,
            @pdt_process_start_datetime = @vdt_process_start_datetime,
            @pdt_process_end_datetime = @vdt_process_end_datetime,
            @pn_error_number = @vn_error,
            @ps_comment = NULL,
            @pn_max_processed_event_id = @vn_max_event_id,
            @ps_parameter = @source_key;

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
            @pn_max_processed_event_id = @vn_max_event_id,
            @ps_parameter = @source_key;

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

