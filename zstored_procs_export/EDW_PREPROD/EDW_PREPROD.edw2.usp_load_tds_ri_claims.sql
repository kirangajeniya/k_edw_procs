-- Database: EDW_PREPROD
-- Schema: edw2
-- Procedure: usp_load_tds_ri_claims


-- exec edw2.usp_load_tds_ri_claims 4

CREATE PROCEDURE edw2.usp_load_tds_ri_claims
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
                WHERE   id = OBJECT_ID('tempdb.dbo.#missing_audit_numbers') )
    DROP TABLE #missing_audit_numbers;

    --list the new audit numbers to load into the tds
    SELECT DISTINCT
           stg.audit_number
    INTO #missing_audit_numbers
    FROM aw_stg.cognos.stage_tds_ri_claims stg
        LEFT OUTER JOIN EDW_PREPROD.edw2.tds_ri_claims tds
            ON stg.audit_number COLLATE DATABASE_DEFAULT = tds.audit_number
               AND stg.source_key = tds.source_key
    WHERE stg.source_key = @source_key
          AND tds.audit_number IS NULL;

    --SELECT * FROM #missing_audit_numbers

    BEGIN TRY

        BEGIN TRANSACTION;

--TRUNCATE TABLE EDW_PREPROD.[edw2].[tds_ri_claims]

--TRANSACTION_DATE may be date transaction appeared in edw rather than a source field

INSERT INTO EDW_PREPROD.[edw2].[tds_ri_claims]
           ([CLM_TXN_OID]
           ,[CNTRCT_SEC_OID]
           ,[TIRS_CLM_ACCNT_YR_YEAR__O]
           ,[TIRS_CLM_CDNT_CLSD_DT_DAY]
           ,[TIRS_CLM_DSP_DT_DAY__OID]
           ,[TIRS_CLM_ENTR_DT_DAY_CODE]
           ,[TIRS_CLM_ENTR_DT_PERIOD_O]
           ,[PERIOD_OF_TIME_2]
           ,[TIRS_CLM_ENTR_DT_DAY__OID]
           ,[TIRS_CLM_LAST_MOD_TCH_DT_]
           ,[TIRS_CLM_LAST_MOD_DT_DAY_]
           ,[TIRS_CLM_LOSS_DT_DAY__OID]
           ,[TIRS_CLM_PYMNT_REQ_DT_DAY]
           ,[TIRS_CLM_PLCY_PRD_FRM_DAY]
           ,[TIRS_CLM_PLCY_PRD_TO_DAY_]
           ,[TIRS_CLM_REGT_DT_DAY__OID]
           ,[TIRS_CLM_RPRT_DT_DAY__OID]
           ,[TIRS_CLM_SUN_EXPRT_DT_DAY]
           ,[TIRS_ORIG_CURR_OID]
           ,[TIRS_ORIG_TIRS_ORIG_CURR_]
           ,[TRANSACTION_DATE]
           ,[TRANSACTION_REFERENCE]
           ,[CLM_CD]


           ,[AWAC_EXPNS_UNITS]
           ,[CHNG_AC_RES_UNITS]
           ,[CHNG_LAE_UNITS]
           ,[CHNG_RES_UNITS]
           ,[CHNG_RES_FGU_UNITS]
           ,[EXPNS_AMT_UNITS]
           ,[EXPNS_FGU_UNITS]
           ,[IDMNT_AMT_UNITS]
           ,[IDMNT_FGU_UNITS]
           ,[REC_AMT_UNITS]
           ,[RINST_PREM_UNITS]
           ,[STLMT_AMT_UNITS]
           ,[TAX_UNITS]
           ,[BRKRG_UNITS]
           ,[CHG_TOTAL_INCURRED_UNITS]
           ,[CLAIM_TOTAL_PAID_UNITS]

           ,[CLAIM_TOTAL_PAID]
           ,[CHANGE_IN_TOTAL_INCURRED]
           ,[AWAC_EXPNS]
           ,[CHNG_AC_RES]
           ,[CHNG_LAE]
           ,[CHNG_RES]
           ,[CHNG_RES_FGU]
           ,[EXPNS_AMT]
           ,[EXPNS_FGU]
           ,[IDMNT_AMT]
           ,[IDMNT_FGU]
           ,[REC_AMT]
           ,[RINST_PREM]
           ,[STLMT_AMT]
           ,[TAX]
           ,[BRKRG]
           ,[AWAC_EXP_1]
           ,[CHNG_AC_R_1]
           ,[CHNG_L_1]
           ,[CHNG_R_1]
           ,[CHNG_RES_F_1]
           ,[EXPNS_A_1]
           ,[EXPNS_F_1]
           ,[IDMNT_A_1]
           ,[IDMNT_F_1]
           ,[REC_A_1]
           ,[RINST_PR_1]
           ,[STLMT_A_1]
           ,[T_1]
           ,[BRK_1]
           ,[CHG_TOTAL_INCURR_1]
           ,[CLAIM_TOTAL_PA_1]

           ,[audit_number]
           ,[source_key]
           )
		   
--SELECT ACCNT_YR, * FROM edw_staging.dbo.TIRS_STG_CLM_TDS_Claim_LLYDS
--SELECT ACCNT_YR, * FROM edw_staging.dbo.TIRS_STG_CLM_TDS_Claim
--SELECT ACCNT_YR, * FROM aw_stg.[cognos].[stage_tds_ri_claims] stg WHERE stg.source_key = 1
--SELECT TOP 10 * FROM edw_preprod.whsusr.rs_ri_claims

--we want our final field names here to match rs_ri_claims
SELECT --stg.CLM_TXN_CD,
  act.old_be_id AS CLM_TXN_OID

, acs.old_be_id AS CNTRCT_SEC_OID
, mtap.YEAR_ AS TIRS_CLM_ACCNT_YR_YEAR__O
, dy_CDNT_CLSD_DT.BE_ID AS TIRS_CLM_CDNT_CLSD_DT_DAY
, dy_DSP_DT.BE_ID AS TIRS_CLM_DSP_DT_DAY__OID
, stg.ENTR_DT AS TIRS_CLM_ENTR_DT_DAY_CODE
, mtap_ENTR_DT.K2PERIOD_OF_TIME AS TIRS_CLM_ENTR_DT_PERIOD_O
, mtap_ENTR_DT.K2PERIOD_OF_TIME_1 AS PERIOD_OF_TIME_2
, mtap_ENTR_DT.BE_ID AS TIRS_CLM_ENTR_DT_DAY__OID
, dy_LAST_MOD_TCH_DT.BE_ID AS TIRS_CLM_LAST_MOD_TCH_DT_  -- this is LAST_MOD_TCH_DT - from claim_trans
, dy_LAST_MOD_DT.BE_ID AS TIRS_CLM_LAST_MOD_DT_DAY_  -- this is LAST_MOD_DT - from claim
, dy_LOSS_DT.BE_ID AS TIRS_CLM_LOSS_DT_DAY__OID
, dy_PYMNT_REQ_DT.BE_ID AS TIRS_CLM_PYMNT_REQ_DT_DAY
, dy_PLCY_PRD_FRM.BE_ID AS TIRS_CLM_PLCY_PRD_FRM_DAY
, dy_PLCY_PRD_TO.BE_ID AS TIRS_CLM_PLCY_PRD_TO_DAY_
, dy_REGT_DT.BE_ID AS TIRS_CLM_REGT_DT_DAY__OID
, dy_RPRT_DT.BE_ID AS TIRS_CLM_RPRT_DT_DAY__OID
, dy_SUN_EXPRT_DT.BE_ID AS TIRS_CLM_SUN_EXPRT_DT_DAY
, oc_TXN_CURR_CD.old_be_id AS TIRS_ORIG_CURR_OID
, stg.TXN_CURR_CD AS TIRS_ORIG_TIRS_ORIG_CURR_
, CAST((DATEADD(dd, 1, CAST(stg.TRANSACTION_DATE AS date))) AS datetime) AS TRANSACTION_DATE
--, mtap_ENTR_DT.K2PERIOD_OF_TIME AS TRANSACTION_DATE
--, @vdt_process_start_datetime AS TRANSACTION_DATE  -- this is important - should be the date the transaction arrived in EDW I think
, stg.concatenated_audit_string AS TRANSACTION_REFERENCE
, stg.CLM_CD

, oc_TXN_CURR_CD.be_name AS AWAC_EXPNS_UNITS
, oc_TXN_CURR_CD.be_name AS CHNG_AC_RES_UNITS
, oc_TXN_CURR_CD.be_name AS CHNG_LAE_UNITS
, oc_TXN_CURR_CD.be_name AS CHNG_RES_UNITS
, oc_TXN_CURR_CD.be_name AS CHNG_RES_FGU_UNITS
, oc_TXN_CURR_CD.be_name AS EXPNS_AMT_UNITS
, oc_TXN_CURR_CD.be_name AS EXPNS_FGU_UNITS
, oc_TXN_CURR_CD.be_name AS IDMNT_AMT_UNITS
, oc_TXN_CURR_CD.be_name AS IDMNT_FGU_UNITS
, oc_TXN_CURR_CD.be_name AS REC_AMT_UNITS
, oc_TXN_CURR_CD.be_name AS RINST_PREM_UNITS
, oc_TXN_CURR_CD.be_name AS STLMT_AMT_UNITS
, oc_TXN_CURR_CD.be_name AS TAX_UNITS
, oc_TXN_CURR_CD.be_name AS BRKRG_UNITS
, oc_TXN_CURR_CD.be_name AS CHG_TOTAL_INCURRED_UNITS
, oc_TXN_CURR_CD.be_name AS CLAIM_TOTAL_PAID_UNITS

--, CAST(stg.TOT_PAID AS [decimal](38, 15)) AS TOT_PAID
--, '.' + (try_convert([decimal](38, 15), act.US_EXCH_RATE)) + '.'
--, CAST((try_convert([decimal](38, 15), act.US_EXCH_RATE)) AS [decimal](38, 15)) AS con  -- fails
--, try_convert([decimal](38, 15), (try_convert([decimal](38, 15), act.US_EXCH_RATE))) AS con  -- fails

, SUM(CAST(stg.TOT_PAID AS [decimal](38, 15)) * (try_convert([decimal](38, 15), (try_convert([decimal](38, 15), act.US_EXCH_RATE))))) AS CLAIM_TOTAL_PAID
, SUM(CAST(stg.CHG_TOT_INCURRED  AS [decimal](38, 15)) * (try_convert([decimal](38, 15), act.US_EXCH_RATE))) AS CHANGE_IN_TOTAL_INCURRED
, SUM(CAST(stg.AWAC_EXPNS  AS [decimal](38, 15)) * (try_convert([decimal](38, 15), act.US_EXCH_RATE))) AS AWAC_EXPNS
, SUM(CAST(stg.CHNG_AC_RESRV  AS [decimal](38, 15)) * (try_convert([decimal](38, 15), act.US_EXCH_RATE))) AS CHNG_AC_RES
, SUM(CAST(stg.CHNG_LAE  AS [decimal](38, 15)) * (try_convert([decimal](38, 15), act.US_EXCH_RATE))) AS CHNG_LAE
, SUM(CAST(stg.CHNG_RESRV  AS [decimal](38, 15)) * (try_convert([decimal](38, 15), act.US_EXCH_RATE))) AS CHNG_RES
, SUM(CAST(stg.CHNG_RES_FGU  AS [decimal](38, 15)) * (try_convert([decimal](38, 15), act.US_EXCH_RATE))) AS CHNG_RES_FGU
, SUM(CAST(stg.EXPNS_AMT  AS [decimal](38, 15)) * (try_convert([decimal](38, 15), act.US_EXCH_RATE))) AS EXPNS_AMT
, SUM(CAST(stg.EXP_FGU  AS [decimal](38, 15)) * (try_convert([decimal](38, 15), act.US_EXCH_RATE))) AS EXPNS_FGU
, SUM(CAST(stg.IDMNT_AMT  AS [decimal](38, 15)) * (try_convert([decimal](38, 15), act.US_EXCH_RATE))) AS IDMNT_AMT
, SUM(CAST(stg.IDMNT_FGU  AS [decimal](38, 15)) * (try_convert([decimal](38, 15), act.US_EXCH_RATE))) AS IDMNT_FGU
, SUM(CAST(stg.REC_AMT  AS [decimal](38, 15)) * (try_convert([decimal](38, 15), act.US_EXCH_RATE))) AS REC_AMT
, SUM(CAST(stg.RINST_PREM  AS [decimal](38, 15)) * (try_convert([decimal](38, 15), act.US_EXCH_RATE))) AS RINST_PREM
, SUM(CAST(stg.STLMT_AMT  AS [decimal](38, 15)) * (try_convert([decimal](38, 15), act.US_EXCH_RATE))) AS STLMT_AMT
, SUM(CAST(stg.TAX  AS [decimal](38, 15)) * (try_convert([decimal](38, 15), act.US_EXCH_RATE))) AS TAX
, SUM(CAST(stg.BRKRG  AS [decimal](38, 15)) * (try_convert([decimal](38, 15), act.US_EXCH_RATE))) AS BRKRG
, SUM(CAST(stg.AWAC_EXPNS  AS [decimal](38, 15))) AS AWAC_EXP_1
, SUM(CAST(stg.CHNG_AC_RESRV  AS [decimal](38, 15))) AS CHNG_AC_R_1
, SUM(CAST(stg.CHNG_LAE  AS [decimal](38, 15))) AS CHNG_L_1
, SUM(CAST(stg.CHNG_RESRV  AS [decimal](38, 15))) AS CHNG_R_1
, SUM(CAST(ISNULL(stg.CHNG_RES_FGU, 0.00) AS [decimal](38, 15))) AS CHNG_RES_F_1
, SUM(CAST(stg.EXPNS_AMT  AS [decimal](38, 15))) AS EXPNS_A_1
, SUM(CAST(ISNULL(stg.EXP_FGU, 0.00) AS [decimal](38, 15))) AS EXPNS_F_1
, SUM(CAST(stg.IDMNT_AMT  AS [decimal](38, 15))) AS IDMNT_A_1
, SUM(CAST(ISNULL(stg.IDMNT_FGU, 0.00) AS [decimal](38, 15))) AS IDMNT_F_1
, SUM(CAST(stg.REC_AMT  AS [decimal](38, 15))) AS REC_A_1
, SUM(CAST(ISNULL(stg.RINST_PREM, 0.00) AS [decimal](38, 15))) AS RINST_PR_1
, SUM(CAST(stg.STLMT_AMT  AS [decimal](38, 15))) AS STLMT_A_1
, SUM(CAST(ISNULL(stg.TAX, 0.00) AS [decimal](38, 15))) AS T_1
, SUM(CAST(ISNULL(stg.BRKRG, 0.00) AS [decimal](38, 15))) AS BRK_1
, SUM(CAST(stg.CHG_TOT_INCURRED  AS [decimal](38, 15))) AS CHG_TOTAL_INCURR_1
, SUM(CAST(stg.TOT_PAID  AS [decimal](38, 15))) AS CLAIM_TOTAL_PA_1

--, stg.audit_number
, stg.audit_number AS audit_number
, stg.source_key
FROM aw_stg.[cognos].[stage_tds_ri_claims] stg


--LEFT JOIN EDW_PREPROD.cognos.att_clm_txn act
JOIN EDW_PREPROD.cognos.att_clm_txn act  
ON stg.CLM_TXN_CD = act.CLM_TXN_CD
AND act.END_DATE = '9999-12-31 00:00:00.000'
LEFT JOIN EDW_PREPROD.cognos.att_cntrct_sec acs
ON stg.CNTRCT_SEC_NBR = acs.CNTRCT_SEC_NBR
AND acs.END_DATE = '9999-12-31 00:00:00.000'
LEFT JOIN etl.dbo.day dy_REGT_DT
ON stg.REGT_DT = dy_REGT_DT.kalido_join_date-- = '2016M02D02'

--LEFT JOIN EDW_PREPROD.[cognos].[att_orig_curr] oc_TXN_CURR_CD  -- using cognos.att_orig_curr rather than dbo.ATT_TIRS_ORIG_CURR for this... problematic?
--ON stg.CLM_CURR_CD = oc_TXN_CURR_CD.orig_curr_cd
--AND oc_TXN_CURR_CD.END_DATE = '9999-12-31 00:00:00.000'

LEFT JOIN EDW_PREPROD.cognos.ATT_TIRS_ORIG_CURR oc_TXN_CURR_CD
--ON stg.CLM_CURR_CD COLLATE DATABASE_DEFAULT = oc_TXN_CURR_CD.TIRS_ORIG_CURR_CD
ON stg.TXN_CURR_CD COLLATE DATABASE_DEFAULT = oc_TXN_CURR_CD.TIRS_ORIG_CURR_CD
AND oc_TXN_CURR_CD.END_DATE = '9999-12-31 00:00:00.000'

LEFT JOIN (SELECT DISTINCT YEAR_, YEAR__NAME FROM EDW_PREPROD..MAP_TIME) mtap
ON stg.ACCNT_YR COLLATE DATABASE_DEFAULT = mtap.YEAR__NAME

LEFT JOIN etl.dbo.day dy_CDNT_CLSD_DT
ON stg.CDNT_CLSD_DT = dy_CDNT_CLSD_DT.kalido_join_date

LEFT JOIN etl.dbo.day dy_DSP_DT
ON stg.DSP_DT = dy_DSP_DT.kalido_join_date

LEFT JOIN EDW_PREPROD..MAP_TIME mtap_ENTR_DT
ON stg.ENTR_DT COLLATE DATABASE_DEFAULT = mtap_ENTR_DT.DAY__NAME

LEFT JOIN etl.dbo.day dy_LAST_MOD_TCH_DT
ON stg.LAST_MOD_TCH_DT = dy_LAST_MOD_TCH_DT.kalido_join_date

LEFT JOIN etl.dbo.day dy_LAST_MOD_DT
ON stg.LAST_MOD_DT = dy_LAST_MOD_DT.kalido_join_date

LEFT JOIN etl.dbo.day dy_LOSS_DT
ON stg.LOSS_DT = dy_LOSS_DT.kalido_join_date

LEFT JOIN etl.dbo.day dy_PYMNT_REQ_DT
ON stg.PYMNT_REQ_DT = dy_PYMNT_REQ_DT.kalido_join_date

LEFT JOIN etl.dbo.day dy_PLCY_PRD_FRM
ON stg.PLCY_PRD_FRM = dy_PLCY_PRD_FRM.kalido_join_date

LEFT JOIN etl.dbo.day dy_PLCY_PRD_TO
ON stg.PLCY_PRD_TO = dy_PLCY_PRD_TO.kalido_join_date

LEFT JOIN etl.dbo.day dy_RPRT_DT
ON stg.RPRT_DT = dy_RPRT_DT.kalido_join_date

LEFT JOIN etl.dbo.day dy_SUN_EXPRT_DT
ON stg.SUN_EXPRT_DT = dy_SUN_EXPRT_DT.kalido_join_date

WHERE stg.source_key = @source_key
--AND stg.CLM_CD = '102808'
--AND stg.concatenated_audit_string COLLATE DATABASE_DEFAULT NOT IN (SELECT DISTINCT TRANSACTION_REFERENCE FROM EDW_PREPROD.[edw2].[tds_ri_claims] WHERE source_key = 1)
--AND stg.audit_number COLLATE DATABASE_DEFAULT NOT IN (SELECT DISTINCT audit_number FROM EDW_PREPROD.[edw2].[tds_ri_claims] WHERE source_key = @source_key)
AND stg.audit_number IN (SELECT DISTINCT audit_number FROM #missing_audit_numbers) 
GROUP BY 
  act.old_be_id
, acs.old_be_id
, mtap.YEAR_
, dy_CDNT_CLSD_DT.BE_ID
, dy_DSP_DT.BE_ID
, stg.ENTR_DT
, mtap_ENTR_DT.K2PERIOD_OF_TIME
, mtap_ENTR_DT.K2PERIOD_OF_TIME_1
, mtap_ENTR_DT.BE_ID
, dy_LAST_MOD_TCH_DT.BE_ID
, dy_LAST_MOD_DT.BE_ID
, dy_LOSS_DT.BE_ID
, dy_PYMNT_REQ_DT.BE_ID
, dy_PLCY_PRD_FRM.BE_ID
, dy_PLCY_PRD_TO.BE_ID
, dy_REGT_DT.BE_ID
, dy_RPRT_DT.BE_ID
, dy_SUN_EXPRT_DT.BE_ID
, oc_TXN_CURR_CD.old_be_id
, oc_TXN_CURR_CD.be_name
, stg.CLM_CURR_CD
, stg.TRANSACTION_DATE
, stg.concatenated_audit_string
, stg.CLM_CD
, stg.AWAC_EXPNS_UNITS
, stg.CHNG_AC_RES_UNITS
, stg.CHNG_LAE_UNITS
, stg.CHNG_RES_UNITS
, stg.CHNG_RES_FGU_UNITS
, stg.EXPNS_AMT_UNITS
, stg.EXPNS_FGU_UNITS
, stg.IDMNT_AMT_UNITS
, stg.IDMNT_FGU_UNITS
, stg.REC_AMT_UNITS
, stg.RINST_PREM_UNITS
, stg.STLMT_AMT_UNITS
, stg.TAX_UNITS
, stg.BRKRG_UNITS
, stg.CHG_TOTAL_INCURRED_UNITS
, stg.CLAIM_TOTAL_PAID_UNITS
,stg.TXN_CURR_CD
, stg.audit_number
, stg.source_key
 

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

