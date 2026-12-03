-- Database: EDW_PREPROD
-- Schema: edw2
-- Procedure: usp_load_tds_ri_acct


CREATE PROCEDURE edw2.usp_load_tds_ri_acct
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

    BEGIN TRY

        BEGIN TRANSACTION;

  IF EXISTS ( SELECT  *
                FROM    tempdb.dbo.sysobjects
                WHERE   id = OBJECT_ID('tempdb.dbo.##missing_audit_numbers') )
    DROP TABLE ##missing_audit_numbers;

    --list the new audit numbers to load into the tds
    SELECT DISTINCT
           stg.audit_number
    INTO ##missing_audit_numbers
    FROM aw_stg.cognos.stage_tds_ri_acct stg
        LEFT OUTER JOIN EDW_PREPROD.edw2.tds_ri_acct tds
            ON stg.audit_number COLLATE DATABASE_DEFAULT = tds.audit_number
               AND stg.source_key = tds.source_key
    WHERE stg.source_key = @source_key
          AND tds.audit_number IS NULL;

--TRUNCATE TABLE EDW_PREPROD.[edw2].[tds_ri_acct]

INSERT INTO [edw2].[tds_ri_acct]
           ([CONTRACT_OID]
           ,[CRTD_TIRS_ACCT_USR_OID]
           ,[LST_MOD_TIRS_ACCT_USR_OID]
           ,[PERM_TIRS_ACCT_USR_OID]
           ,[TIRS_ACCT_DOC_TYP_OID]
           ,[TIRS_ACCT_ACCT_FRM_DAY__O]
           ,[MONTH_]
           ,[QUARTER]
           ,[YEAR_]
           ,[TIRS_ACCT_ACCT_TO_DAY__OI]
           ,[MONT_1]
           ,[QUART_1]
           ,[YEA_1]
           ,[TIRS_ACCT_CRTD_DAY__OID]
           ,[TIRS_ACCT_DUE_DAY__OID]
           ,[TIRS_ACCT_LAST_MOD_DAY__O]
           ,[TIRS_ACCT_PMNT_DAY__OID]
           ,[TIRS_ACCT_RCV_DAY__OID]
           ,[TIRS_ACCT_RGTN_DAY__OID]
           ,[TIRS_ORIG_TIRS_ORIG_CURR_]
           ,[TIRS_SETT_TIRS_ORIG_CURR_]
           ,[TRANSACTION_REFERENCE]
           ,[TRANSACTION_DATE]
           ,[DOCUMENT_NUMBER]
           ,[INVOICE_NUMBER]
           ,[BYLINE_KEY]
           ,[ANUT_RESRV]
           ,[ANUT_RESRV_USD]
           ,[BEGIN_IBNR]
           ,[BEGIN_IBNR_USD]
           ,[CASH_LOSS_ADV_AMT]
           ,[CASH_LOSS_ADV_AMT_USD]
           ,[CASH_LOSS_REFUND]
           ,[CASH_LOSS_REFUND_USD]
           ,[COM_ACCT_LOSS_REFUND]
           ,[COM_ACCT_LOSS_REFUND_USD]
           ,[COM_TOT]
           ,[COM_TOT_USD]
           ,[DAC_ASST]
           ,[DAC_ASST_USD]
           ,[DEFRD_COMM]
           ,[DEFRD_COMM_USD]
           ,[DEFRD_RLSD]
           ,[DEFRD_RLSD_USD]
           ,[DEFRD_WTHLD]
           ,[DEFRD_WTHLD_USD]
           ,[EARNED_PREM]
           ,[EARNED_PREM_USD]
           ,[END_IBNR]
           ,[END_IBNR_USD]
           ,[EXCH_DIFF]
           ,[EXCH_DIFF_USD]
           ,[FND_HELD_LOSS]
           ,[FND_HELD_LOSS_USD]
           ,[FND_HELD_PREM]
           ,[FND_HELD_PREM_USD]
           ,[FND_RLSD_LOSS]
           ,[FND_RLSD_LOSS_USD]
           ,[FND_RLSD_PREM]
           ,[FND_RLSD_PREM_USD]
           ,[INTR_FND_GRSS]
           ,[INTR_FND_GRSS_USD]
           ,[INTR_FND_NET]
           ,[INTR_FND_NET_USD]
           ,[LOB_TOT]
           ,[LOB_TOT_USD]
           ,[LOSS_EXP_PAID]
           ,[LOSS_EXP_PAID_USD]
           ,[LOSS_PAID]
           ,[LOSS_PAID_USD]
           ,[LOSS_PORT_IN]
           ,[LOSS_PORT_IN_USD]
           ,[LOSS_PORT_OUT]
           ,[LOSS_PORT_OUT_USD]
           ,[MATH_RESRV]
           ,[MATH_RESRV_USD]
           ,[NET_BAL_AMT_ORIG]
           ,[NET_BAL_AMT_USD]
           ,[NO_CLM_RBT]
           ,[NO_CLM_RBT_USD]
           ,[OS_LOSS]
           ,[OS_LOSS_USD]
           ,[OS_LOSS_EXP]
           ,[OS_LOSS_EXP_USD]
           ,[OTHR_EXPNS]
           ,[OTHR_EXPNS_USD]
           ,[OVR_COMM]
           ,[OVR_COMM_USD]
           ,[PREM_PORT_IN]
           ,[PREM_PORT_IN_USD]
           ,[PREM_PORT_OUT]
           ,[PREM_PORT_OUT_USD]
           ,[PREM_TAX]
           ,[PREM_TAX_USD]
           ,[PROFIT_COMM_PAID]
           ,[PROFIT_COMM_PAID_USD]
           ,[PROV_COMM]
           ,[PROV_COMM_USD]
           ,[RPRT_IBNR]
           ,[RPRT_IBNR_USD]
           ,[STLMT_BAL]
           ,[STLMT_BAL_USD]
           ,[SLDNG_SCL_COMM]
           ,[SLDNG_SCL_COMM_USD]
           ,[TAX_NON_REFUND]
           ,[TAX_NON_REFUND_USD]
           ,[TAX_REFUND]
           ,[TAX_REFUND_USD]
           ,[TIRS_ACCT_BRKRG]
           ,[TIRS_ACCT_BRKRG_USD]
           ,[COMM]
           ,[COMM_USD]
           ,[TIRS_LAE]
           ,[TIRS_LAE_USD]
           ,[ULTMT_PREM]
           ,[ULTMT_PREM_USD]
           ,[UNERND_PREM]
           ,[UNERND_PREM_USD]
           ,[UNPD_AMT_ORIG]
           ,[UNPD_AMT_USD]
           ,[WRTN_PREM]
           ,[WRTN_PREM_USD]
           ,[ZRCH_CONTG_FND]
           ,[ZRCH_CONTG_FND_USD]
           ,[ZRCH_IBNR]
           ,[ZRCH_IBNR_USD]
           ,[SIGN_LN_PCT]
           ,[ACTL_SGN_LN_PCT]
           ,[ACTL_SGN_ORDER_PCT]
           ,[NET_WRTN_PREM]
           ,[NET_WRTN_PREM_USD]
           ,[SECTION_STATUS]
           ,[PREMIUM_TYPE]
           ,[REV_CD]
           ,[LOB_NAME]
           ,[PremiumFlag]
           ,[ProRataFlag]
           ,[MainChildFlag]
           ,[BYLINE_KEY_ORIGINAL]
           ,[BLENDED_EXCH_RATE]
           ,[RISK_LOC_CNTRY]
           ,[EARNED_PREM_BLENDED_USD]
           ,[UNERND_PREM_BLENDED_USD]
           ,[WRTN_PREM_BLENDED_USD]
           ,[OTHR_EXPNS_BLENDED_USD]
           ,[TAX_NON_REFUND_BLENDED_USD]
           ,[TIRS_ACCT_BRKRG_BLENDED_USD]
           ,[COMM_BLENDED_USD]
           ,[DAC_ASST_BLENDED_USD]
           ,[UEPR_ORIG_VIEW]
           ,[DAC_ASST_ORIG_VIEW]
           ,[ACCT_PERIOD]
           ,[ACCT_RGTN_DAY]
           ,[ACCT_RGTN_DAY_NEW]
           ,ADJUSTED_TIRS_ACCT_RGTN_DAY__OID
           ,[solvency_II_regulatory_key]
           ,[audit_number]
           ,[insert_datetime]
           ,[source_key])
/*
SELECT * FROM [EDW_PREPROD].dbo.att_TIRS_ACCT_DOC_TYP ORDER BY TIRS_ACCT_DOC_TYP_CD

SELECT * FROM aw_src.phoenix.accounting_transaction_types ORDER BY id


SELECT TOP 10 * FROM EDW_Staging.[phoenix].tds_ri_acct
WHERE DOC_NBR = 275837

SELECT * FROM [EDW_PREPROD].edw2.tds_ri_acct WHERE source_key = 4
AND audit_number = '4.38703997'

SELECT TOP 10 * FROM [EDW_PREPROD].whsusr.rs_ri_acct WHERE source_key = 4
AND DOCUMENT_NUMBER = '275837'

--tirs currency

--SELECT TOP 10 K2PERIOD_OF_TIME, * FROM EDW_PREPROD.dbo.map_time ACCNT_DT_FROM-- WHERE K2PERIOD_OF_TIME IS NOT NULL
--WHERE ACCNT_DT_FROM.DAY_CODE = '2013M01D01'

--SELECT * FROM  aw_stg.[cognos].[stage_tds_ri_underwriting] TDS
SELECT * FROM EDW_PREPROD.dbo.ATT_TIRS_ORIG_CURR ATT_TIRS_ORIG_CURR
WHERE TIRS_ORIG_CURR_CD IN ('USD', '001', '215')

          AND ATT_TIRS_ORIG_CURR.END_DATE='12/31/9999'
*/

SELECT
            act.OLD_BE_ID AS [CONTRACT_OID]
           ,atau.OLD_BE_ID AS [CRTD_TIRS_ACCT_USR_OID]
		   ,ltau.OLD_BE_ID AS [LST_MOD_TIRS_ACCT_USR_OID]
		   ,ptau.OLD_BE_ID AS [PERM_TIRS_ACCT_USR_OID]          
		   ,atadt.OLD_BE_ID AS [TIRS_ACCT_DOC_TYP_OID]
           ,ACCNT_DT_FROM.BE_ID AS [TIRS_ACCT_ACCT_FRM_DAY__O]
           ,ACCNT_DT_FROM.MONTH_CODE AS [MONTH_]
           ,ACCNT_DT_FROM.QUARTER_CODE AS [QUARTER]
           ,ACCNT_DT_FROM.YEAR_CODE AS [YEAR_]
           ,ACCNT_DT_TO.BE_ID AS [TIRS_ACCT_ACCT_TO_DAY__OI]
           ,ACCNT_DT_TO.MONTH_CODE AS [MONT_1]
           ,ACCNT_DT_TO.QUARTER_CODE AS [QUART_1]
           ,ACCNT_DT_TO.YEAR_CODE AS [YEA_1]
           
           ,CRTD_DT.BE_ID AS [TIRS_ACCT_CRTD_DAY__OID]
           ,DUE_DT.BE_ID AS [TIRS_ACCT_DUE_DAY__OID]
           ,LAST_MOD_DT.BE_ID AS [TIRS_ACCT_LAST_MOD_DAY__O]  -- uses phoenix updated_at field from accounting_transactions so differs from prod
           ,PERM_DT.BE_ID AS [TIRS_ACCT_PMNT_DAY__OID]
           ,RECV_DT.BE_ID AS [TIRS_ACCT_RCV_DAY__OID]
           ,REGT_DT.BE_ID AS [TIRS_ACCT_RGTN_DAY__OID]  

           ,ISNULL(ATT_TIRS_ORIG_CURR.OLD_BE_ID, '-9999') AS [TIRS_ORIG_TIRS_ORIG_CURR_]
           --,'-9999' /*stg.stlmt_curr_cd*/ AS [TIRS_SETT_TIRS_ORIG_CURR_]  -- src_tirs_db.dbo.acct_doc.settl_curr_cd
		   ,ISNULL(STLMT_CURR_CD.OLD_BE_ID, '-9999') AS TIRS_SETT_TIRS_ORIG_CURR_
           ,stg.concatenated_audit_string AS TRANSACTION_REFERENCE
           --,@vdt_process_start_datetime AS TRANSACTION_DATE
		   ,CONVERT(DATE,REPLACE(REPLACE(stg.REGT_DT,'M',''),'D',''))
           ,[DOCUMENT_NUMBER]
           ,[INVOICE_NUMBER]
           ,[BYLINE_KEY]
           ,[ANUT_RESRV]
           ,[ANUT_RESRV_USD]
           ,[BEGIN_IBNR]
           ,[BEGIN_IBNR_USD]
           ,[CASH_LOSS_ADV_AMT]
           ,[CASH_LOSS_ADV_AMT_USD]
           ,[CASH_LOSS_REFUND]
           ,[CASH_LOSS_REFUND_USD]
           ,[COM_ACCT_LOSS_REFUND]
           ,[COM_ACCT_LOSS_REFUND_USD]
           ,[COM_TOT]
           ,[COM_TOT_USD]
           ,[DAC_ASST]
           ,[DAC_ASST_USD]
           ,[DEFRD_COMM]
           ,[DEFRD_COMM_USD]
           ,[DEFRD_RLSD]
           ,[DEFRD_RLSD_USD]
           ,[DEFRD_WTHLD]
           ,[DEFRD_WTHLD_USD]
           ,[EARNED_PREM]
           ,[EARNED_PREM_USD]
           ,[END_IBNR]
           ,[END_IBNR_USD]
           ,[EXCH_DIFF]
           ,[EXCH_DIFF_USD]
           ,[FND_HELD_LOSS]
           ,[FND_HELD_LOSS_USD]
           ,[FND_HELD_PREM]
           ,[FND_HELD_PREM_USD]
           ,[FND_RLSD_LOSS]
           ,[FND_RLSD_LOSS_USD]
           ,[FND_RLSD_PREM]
           ,[FND_RLSD_PREM_USD]
           ,[INTR_FND_GRSS]
           ,[INTR_FND_GRSS_USD]
           ,[INTR_FND_NET]
           ,[INTR_FND_NET_USD]
           ,[LOB_TOT]
           ,[LOB_TOT_USD]
           ,[LOSS_EXP_PAID]
           ,[LOSS_EXP_PAID_USD]
           ,[LOSS_PAID]
           ,[LOSS_PAID_USD]
           ,[LOSS_PORT_IN]
           ,[LOSS_PORT_IN_USD]
           ,[LOSS_PORT_OUT]
           ,[LOSS_PORT_OUT_USD]
           ,[MATH_RESRV]
           ,[MATH_RESRV_USD]
           ,[NET_BAL_AMT_ORIG]
           ,[NET_BAL_AMT_USD]
           ,[NO_CLM_RBT]
           ,[NO_CLM_RBT_USD]
           ,[OS_LOSS]
           ,[OS_LOSS_USD]
           ,[OS_LOSS_EXP]
           ,[OS_LOSS_EXP_USD]
           ,[OTHR_EXPNS]
           ,[OTHR_EXPNS_USD]
           ,[OVR_COMM]
           ,[OVR_COMM_USD]
           ,[PREM_PORT_IN]
           ,[PREM_PORT_IN_USD]
           ,[PREM_PORT_OUT]
           ,[PREM_PORT_OUT_USD]
           ,[PREM_TAX]
           ,[PREM_TAX_USD]
           ,[PROFIT_COMM_PAID]
           ,[PROFIT_COMM_PAID_USD]
           ,[PROV_COMM]
           ,[PROV_COMM_USD]
           ,[RPRT_IBNR]
           ,[RPRT_IBNR_USD]
           ,[STLMT_BAL]
           ,[STLMT_BAL_USD]
           ,[SLDNG_SCL_COMM]
           ,[SLDNG_SCL_COMM_USD]
           ,[TAX_NON_REFUND]
           ,[TAX_NON_REFUND_USD]
           ,[TAX_REFUND]
           ,[TAX_REFUND_USD]
           ,[TIRS_ACCT_BRKRG]
           ,[TIRS_ACCT_BRKRG_USD]
           ,[COMM]
           ,[COMM_USD]
           ,[TIRS_LAE]
           ,[TIRS_LAE_USD]
           ,[ULTMT_PREM]
           ,[ULTMT_PREM_USD]
           ,[UNERND_PREM]
           ,[UNERND_PREM_USD]
           ,[UNPD_AMT_ORIG]
           ,[UNPD_AMT_USD]
           ,[WRTN_PREM]
           ,[WRTN_PREM_USD]
           ,[ZRCH_CONTG_FND]
           ,[ZRCH_CONTG_FND_USD]
           ,[ZRCH_IBNR]
           ,[ZRCH_IBNR_USD]
           ,[SIGN_LN_PCT]
           ,[ACTL_SGN_LN_PCT]
           ,[ACTL_SGN_ORDER_PCT]
           ,[NET_WRTN_PREM]
           ,[NET_WRTN_PREM_USD]
           ,[SECTION_STATUS]
           ,[PREMIUM_TYPE]
           ,[REV_CD]
           ,[LOB_NAME]
           ,[PremiumFlag]
           ,[ProRataFlag]
           ,[MainChildFlag]
           ,[BYLINE_KEY_ORIGINAL]
           ,[BLENDED_EXCH_RATE]
           ,[RISK_LOC_CNTRY]
           ,[EARNED_PREM_BLENDED_USD]
           ,[UNERND_PREM_BLENDED_USD]
           ,[WRTN_PREM_BLENDED_USD]
           ,[OTHR_EXPNS_BLENDED_USD]
           ,[TAX_NON_REFUND_BLENDED_USD]
           ,[TIRS_ACCT_BRKRG_BLENDED_USD]
           ,[COMM_BLENDED_USD]
           ,[DAC_ASST_BLENDED_USD]
           ,[UEPR_ORIG_VIEW]
           ,[DAC_ASST_ORIG_VIEW]
           ,[ACCT_PERIOD]
           ,[ACCT_RGTN_DAY]
           ,[ACCT_RGTN_DAY_NEW]
           ,NULL AS ADJUSTED_TIRS_ACCT_RGTN_DAY__OID
           ,NULL AS [solvency_II_regulatory_key]
           ,[audit_number]
           ,@vdt_process_start_datetime AS [insert_datetime]
           ,stg.[source_key]           
FROM aw_stg.[cognos].[stage_tds_ri_acct] stg
LEFT JOIN EDW_PREPROD.cognos.att_contract act
ON stg.CONTRACT_NBR = act.CONTRACT_NBR
AND act.END_DATE = '9999-12-31 00:00:00.000'

/*
SELECT TOP 10 * FROM EDW_PREPROD.cognos.att_tirs_acct_usr atau WHERE old_be_id = '397706182'
SELECT TOP 10 * FROM EDW_PREPROD.cognos.att_tirs_acct_usr atau WHERE old_be_id = '11824109'
SELECT org_curr_cd, COUNT(*) FROM aw_stg.[cognos].[stage_tds_ri_acct] stg GROUP BY org_curr_cd ORDER BY org_curr_cd
SELECT creator_id, COUNT(*) FROM aw_src.phoenix.accounting_transactions GROUP BY creator_id ORDER BY creator_id

SELECT TOP 10 * FROM EDW_PREPROD.cognos.ATT_TIRS_ORIG_CURR WHERE old_be_id = '13625626'
SELECT TOP 10 * FROM EDW_PREPROD.cognos.ATT_TIRS_ORIG_CURR WHERE old_be_id = '116157760'
*/

LEFT JOIN EDW_PREPROD.cognos.att_tirs_acct_usr atau
ON stg.CRTD_USR_ID = atau.TIRS_ACCT_USR_CD
AND atau.END_DATE = '9999-12-31 00:00:00.000'

/* should be chaned as below?
LEFT JOIN EDW_PREPROD.cognos.att_last_mod alm
ON stg.LAST_MOD_USR_ID = alm.LAST_MOD_CD
AND alm.END_DATE = '9999-12-31 00:00:00.000'
*/

LEFT JOIN EDW_PREPROD.cognos.att_tirs_acct_usr ltau
ON stg.LAST_MOD_USR_ID = ltau.TIRS_ACCT_USR_CD
AND ltau.END_DATE = '9999-12-31 00:00:00.000'

LEFT JOIN EDW_PREPROD.cognos.att_tirs_acct_usr ptau
ON stg.PERM_USR_ID = ptau.TIRS_ACCT_USR_CD
AND ptau.END_DATE = '9999-12-31 00:00:00.000'

LEFT JOIN EDW_PREPROD.cognos.att_tirs_acct_doc_typ atadt
ON stg.DOC_TYP_CD = atadt.TIRS_ACCT_DOC_TYP_CD
AND atadt.END_DATE = '9999-12-31 00:00:00.000'

JOIN EDW_PREPROD.dbo.map_time ACCNT_DT_FROM
ON stg.ACCNT_FRM_DT COLLATE DATABASE_DEFAULT = ACCNT_DT_FROM.DAY_CODE
          
JOIN EDW_PREPROD.dbo.map_time ACCNT_DT_TO
ON stg.ACCNT_TO_DT COLLATE DATABASE_DEFAULT = ACCNT_DT_TO.DAY_CODE 

JOIN EDW_PREPROD.dbo.map_time CRTD_DT
ON stg.CRTD_DT COLLATE DATABASE_DEFAULT = CRTD_DT.DAY_CODE 

JOIN EDW_PREPROD.dbo.map_time DUE_DT
ON stg.DUE_DT COLLATE DATABASE_DEFAULT = DUE_DT.DAY_CODE 

JOIN EDW_PREPROD.dbo.map_time LAST_MOD_DT
ON stg.LAST_MOD_DT COLLATE DATABASE_DEFAULT = LAST_MOD_DT.DAY_CODE 

JOIN EDW_PREPROD.dbo.map_time PERM_DT
ON stg.PERM_DT COLLATE DATABASE_DEFAULT = PERM_DT.DAY_CODE 

JOIN EDW_PREPROD.dbo.map_time RECV_DT
ON stg.RECV_DT COLLATE DATABASE_DEFAULT = RECV_DT.DAY_CODE 

JOIN EDW_PREPROD.dbo.map_time REGT_DT
ON stg.REGT_DT COLLATE DATABASE_DEFAULT = REGT_DT.DAY_CODE 

JOIN EDW_PREPROD.cognos.ATT_TIRS_ORIG_CURR ATT_TIRS_ORIG_CURR
ON stg.org_curr_cd COLLATE database_default = ATT_TIRS_ORIG_CURR.TIRS_ORIG_CURR_CD
AND ATT_TIRS_ORIG_CURR.END_DATE='12/31/9999'

JOIN EDW_PREPROD.cognos.ATT_TIRS_ORIG_CURR STLMT_CURR_CD
ON stg.STLMT_CURR_CD COLLATE database_default = STLMT_CURR_CD.TIRS_ORIG_CURR_CD
AND STLMT_CURR_CD.END_DATE='12/31/9999'

WHERE stg.source_key = @source_key
AND stg.audit_number IN (SELECT DISTINCT audit_number FROM ##missing_audit_numbers)

--SELECT * FROM EDW_PREPROD.cognos.att_tirs_acct_usr WHERE old_be_id = '115655606'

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

