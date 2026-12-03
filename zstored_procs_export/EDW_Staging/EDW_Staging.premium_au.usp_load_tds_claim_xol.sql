-- Database: EDW_Staging
-- Schema: premium_au
-- Procedure: usp_load_tds_claim_xol


CREATE PROCEDURE premium_au.usp_load_tds_claim_xol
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

    BEGIN TRANSACTION;

    SET ANSI_WARNINGS OFF;

    DECLARE @vn_rows_processed_temp BIGINT;
    SET @vn_rows_processed_temp = 0;
   

    DECLARE @source_key TINYINT;
    SELECT @source_key = source_key
    FROM Insight.dbo.sources
    WHERE source_name = 'PREMIUM AUSTRALIA';

    DELETE FROM EDW_Staging.premium_au.tds_claims WHERE source_key = @source_key AND loaded_by_sub_query = 7;

    --XOL reserve movements--

    INSERT INTO EDW_Staging.premium_au.tds_claims
    (
        CLM_CD,
        SEC_CD,
        CLM_TRN_HDR_CD,
        CLM_TRN_AMT_CD,
        DIRECT_PLCY_CD,
        DIRECT_SECT_CD,
        DIRECT_SECT_DTL_CD,
        DIRECT_COV_CD,
        RI_PLCY_CD,
        RI_SECT_CD,
        RI_ATTCH_SQ,
        ORIG_CURR,
        OUTSNG_PAYMNT,
        OUTSNG_TYP,
        FGU_AMT,
        CLM_MVMT_TYP2,
        STAT_HDR_SQ,
        STAT_SEC_SQ,
        PAYMNT_DT,
        ENTRY_DT,
        CLM_DT_PIAD_FROM,
        CLM_DT_PAID_TO,
        RPTNG_DT,
        POSTNG_DT,
        TRANS_DT,
        TRANS_AMT,
        MVMT_AMT,
        TRANS_AMT_USD,
        MVMT_AMT_USD,
        AUTH_STS,
        OS_STS,
        PAYEE_CD,
        CLM_USR_CD,
        AMT_RETAINED_FLAG,
        Genius_TRANS_DT,
        CLM_PMT_AUTH,
        CLM_PMT_AUTH_DATE,
        CLM_PMT_AUTH_TIME,
        CLM_TXN_ASLOB,
        ClaimTransactionFXRate,
        ICP,
        ICPFlag,
        policycode,
        loaded_by_sub_query,
        clm100_class,
        riskgp,
        transaction_date,
        source_key,
        reporting_currency_code_1,
        reporting_currency_code_2,
        reporting_currency_rate_1,
        reporting_currency_rate_2,
        PARTICIPANT_CD,
        PARTICIPANTSHAREOFWHOLE
    )

   

   

    
    -----------------------------------XOL reserves-------------------------------------

        SELECT CASE
               WHEN ci.loss = ' ' THEN
                   CONVERT(VARCHAR(50), LTRIM(RTRIM(c.claim))) + '-' + CONVERT(VARCHAR(10), LTRIM(RTRIM(ci.clmant)))
                   + '-' + 'X' + '-' + 'X'
               WHEN ci.loss2 = ' ' THEN
                   CONVERT(VARCHAR(50), LTRIM(RTRIM(c.claim))) + '-' + CONVERT(VARCHAR(10), LTRIM(RTRIM(ci.clmant)))
                   + '-' + CONVERT(VARCHAR(10), LTRIM(RTRIM(ci.loss))) + '-' + 'X'
               ELSE
                   CONVERT(VARCHAR(50), LTRIM(RTRIM(c.claim))) + '-' + CONVERT(VARCHAR(10), LTRIM(RTRIM(ci.clmant)))
                   + '-' + CONVERT(VARCHAR(10), LTRIM(RTRIM(ci.loss))) + '-'
                   + CONVERT(VARCHAR(10), LTRIM(RTRIM(ci.loss2)))
           END AS CLM_CD,
           CASE
               WHEN ci.loss = ' ' THEN
                   CONVERT(VARCHAR(50), LTRIM(RTRIM(c.claim))) + '-' + CONVERT(VARCHAR(10), LTRIM(RTRIM(ci.clmant)))
                   + '-' + 'X' + '-' + 'X' + '-' + CONVERT(VARCHAR(10), LTRIM(RTRIM(ci.clitem)))
               WHEN ci.loss2 = ' ' THEN
                   CONVERT(VARCHAR(50), LTRIM(RTRIM(c.claim))) + '-' + CONVERT(VARCHAR(10), LTRIM(RTRIM(ci.clmant)))
                   + '-' + CONVERT(VARCHAR(10), LTRIM(RTRIM(ci.loss))) + '-' + 'X' + '-'
                   + CONVERT(VARCHAR(10), LTRIM(RTRIM(ci.clitem)))
               ELSE
                   CONVERT(VARCHAR(50), LTRIM(RTRIM(c.claim))) + '-' + CONVERT(VARCHAR(10), LTRIM(RTRIM(ci.clmant)))
                   + '-' + CONVERT(VARCHAR(10), LTRIM(RTRIM(ci.loss))) + '-'
                   + CONVERT(VARCHAR(10), LTRIM(RTRIM(ci.loss2))) + '-' + CONVERT(VARCHAR(10), LTRIM(RTRIM(ci.clitem)))
           END AS SEC_CD,
           LTRIM(RTRIM(xol.claim)) + '-' + 'XR' + '-' + LTRIM(RTRIM(CONVERT(VARCHAR(10), ci.clmant))) + '-'
           + LTRIM(RTRIM(CONVERT(VARCHAR(10), ci.clitem))) + xol.csftq + '-'
           + ISNULL(xol.xolno, '-9999') --new inclusion to header code
           ---+ '-' + LTRIM(RTRIM(xol.cpc_cd)) + 
		   +'-' + LTRIM(RTRIM(c.branch)) + '-'
           + LTRIM(RTRIM(CONVERT(VARCHAR(40), xol.trndat, 112))) --+ '-' + LTRIM(RTRIM(REPLACE(xol.reltim, ':', '')))
           --+ '-' + LTRIM(RTRIM(REPLACE(xol.enttim, ':', '')))
		    AS CLM_TRN_HDR_CD,
           '2' AS CLM_TRN_AMT_CD,
           c.policy + '_' + CAST(c.rencnt AS VARCHAR(3)) AS DIRECT_PLCY_CD,
           c.policy + '_' + CAST(c.rencnt AS VARCHAR(3)) + '_' + CAST(c.class AS VARCHAR(5)) AS DIRECT_SECT_CD,
           c.policy + '_' + CAST(c.rencnt AS VARCHAR(3)) + '_' + ISNULL(CAST(c.class AS VARCHAR(5)), 0) + '_'
           + ISNULL(CAST(c.prfcde AS VARCHAR(10)), 0) AS DIRECT_SECT_DTL_CD,
           'forcing join at PSD' AS DIRECT_COV_CD,
           'PAU' + UPPER(CAST(xol.xolno AS VARCHAR(20))) + '01001' AS RI_PLCY_CD,
           'PAU' + UPPER(CAST(xol.xolno AS VARCHAR(20))) + '01'AS RI_SECT_CD,
           '0' AS RI_ATTCH_SQ,
           cur.CurrencyCode AS ORIG_CURR,
           '0' AS OUTSNG_PAYMNT,
           '1' AS OUTSNG_TYP,
           '-9999' AS FGU_AMT,
           'IND' AS CLM_MVMT_TYP2,
           LTRIM(RTRIM(xol.claim)) + '-' + 'XR' + '-' + LTRIM(RTRIM(CONVERT(VARCHAR(10), ci.clmant))) + '-'
           + LTRIM(RTRIM(CONVERT(VARCHAR(10), ci.clitem))) + xol.csftq + '-'
           + ISNULL(xol.xolno, '-9999') --new inclusion to header code
          --+ '-' + LTRIM(RTRIM(xol.cpc_cd)) + '-' 
		   + LTRIM(RTRIM(c.branch)) + '-'
           + LTRIM(RTRIM(CONVERT(VARCHAR(40), xol.trndat, 112))) --+ '-' + LTRIM(RTRIM(REPLACE(xol.reltim, ':', '')))
           --+ '-' + LTRIM(RTRIM(REPLACE(xol.enttim, ':', ''))) 
		   AS STAT_HDR_SQ,
           '1' AS STAT_SEC_SQ,
           '1900M01D01' AS PAYMNT_DT,
           d.kalido_join_date AS ENTRY_DT,
           '1900M01D01' AS CLM_DT_PIAD_FROM,
           '1900M01D01' AS CLM_DT_PAID_TO,
           d.kalido_join_date AS RPTNG_DT,
           d.kalido_join_date AS POSTNG_DT,
           CASE
               WHEN xol.trndat IS NULL THEN
                   CONVERT(VARCHAR(40), xol.entdat, 101)
               ELSE
                   CONVERT(VARCHAR(40), xol.trndat, 101)
           END AS TRANS_DT,
           0 AS TRANS_AMT,
           -1*t.ParticipantShareOfWhole *xol.xolto_r ----Reserve CCY is used for exact outstandings
		   AS MVMT_AMT,
           0 AS TRANS_AMT_USD,
		   -1*t.ParticipantShareOfWhole
                         * CASE WHEN cur.CurrencyCode = 'USD' THEN xol.xolto_r 
						        ELSE
								xol.xolto * (ex1.ExchangeRate)
								END
		   AS MVMT_AMT_USD,
           '1' AS AUTH_STS,
           '1' AS OS_STS,
           CASE
               WHEN ci.claim IS NULL THEN
                   '-9999'
               ELSE
                   'PAU' + CONVERT(VARCHAR(50), LTRIM(RTRIM(c.claim))) + CONVERT(VARCHAR(10), LTRIM(RTRIM(ci.clmant)))
           END AS PAYEE_CD,
           LTRIM(RTRIM(ISNULL(u.login_id, '-9999'))) AS CLM_USR_CD,
           '0' AS AMT_RETAINED_FLAG,
           LEFT(d.kalido_join_date, 7) AS Genius_TRANS_DT,
           '-9999' AS CLM_PMT_AUTH,
           '01/01/1900' AS CLM_PMT_AUTH_DATE,
           '00:00:00' AS CLM_PMT_AUTH_TIME,
           '0' AS CLM_TXN_ASLOB,
            (CASE WHEN cur.CurrencyCode = 'USD' THEN 1.00 ELSE ex1.ExchangeRate END) AS ClaimTransactionFXRate,
           --CASE
           --    WHEN c.branch = 'SB'
           --         AND c.comdat < '2015-04-01' THEN
           --        0
           --    ELSE
           --        0.85
           --END AS ICP,
			0.85 AS ICP,
           '-9999' AS ICPFlag,
           C.POLICY + '_' + CAST(C.rencnt AS VARCHAR(4)) AS policycode,
           7 AS loaded_by_sub_query,
           C.class AS clm100_class,
           C.riskgp,
           d.sql_date AS transaction_date,
           @source_key AS source_key,
           'AUD' AS reporting_currency_code_1,
           NULL AS reporting_currency_code_2,
		   CASE
               WHEN xol.xolto_r = 0
                    AND xol.xolto != 0 THEN
                   xol.xolto_r * 1.0000000000
               ELSE
                   xol.xolto / xol.xolto_r
           END AS reporting_currency_rate_1,
          NULL AS reporting_currency_rate_2,
           'PAU' +t.ParticipantCode AS PARTICIPANT_CD,
           t.ParticipantShareOfWhole AS PARTICIPANTSHAREOFWHOLE
    FROM
    AW_SRC.premium_australia.clm101 xol
        INNER JOIN AW_SRC.premium_australia.clm100 C
            ON C.claim = xol.claim
		INNER JOIN  DM_DataStandard.premium.TreatyParticipantMapStatic t
            ON t.TreatyCode = xol.xolno
               AND t.source_key = @source_key
	   INNER JOIN AW_SRC.premium_australia.clm110 c110
            ON C.claim = c110.claim
			AND c110.clmant = 1
        LEFT JOIN AW_SRC.premium_australia.Clm120 ci
            ON c110.claim = ci.claim
			AND c110.clmant = ci.clmant
               --AND ci.clitem = xol.clitem
               --AND ci.clmant = xol.clmant
        LEFT JOIN DM_DataStandard.premium.CurrencyMap cur
            ON C.rescur = cur.PremiumCurrencyCode
        LEFT JOIN ETL.dbo.DAY d
            ON xol.entdat = d.sql_date
        LEFT JOIN EDW_PREPROD.dbo.LOOKUP_GENIUS_CURRENCYRATES ex
            ON d.accounting_period_code = ex.JoinMonth
               AND ex.CurrencyCode = 'AUD'
        LEFT JOIN EDW_PREPROD.dbo.LOOKUP_GENIUS_CURRENCYRATES ex1
            ON d.accounting_period_code = ex1.JoinMonth
               AND ex1.CurrencyCode = cur.CurrencyCode COLLATE DATABASE_DEFAULT
        LEFT JOIN DM_DataStandard.premium.LoginUserMap u
            ON xol.entid = u.premium_user_id
    WHERE 1=1
	--AND C.branch = 'SB'
	AND t.is_xol = 1
	AND
          (
              xol.xolto_r != 0.00
              OR xol.xolto != 0.00
          );
	
   



    SET @vn_rows_processed_temp = @vn_rows_processed_temp + ROWCOUNT_BIG();
    SET @vn_rows_processed = @vn_rows_processed_temp;

    --exclude 0 xoltoerve rows and 0 payment records
    DELETE FROM EDW_Staging.premium_au.tds_claims
    WHERE source_key = @source_key
          AND MVMT_AMT = '0.00' and TRANS_AMT = '0.00' ;

    UPDATE EDW_Staging.premium_au.tds_claims
    SET policycode = REPLACE(UPPER(policycode), ' ', ''),
        DIRECT_PLCY_CD = REPLACE(UPPER(DIRECT_PLCY_CD), ' ', ''),
        DIRECT_SECT_CD = REPLACE(UPPER(DIRECT_SECT_CD), ' ', ''),
        DIRECT_SECT_DTL_CD = REPLACE(UPPER(DIRECT_SECT_DTL_CD), ' ', ''),
        DIRECT_COV_CD = REPLACE(UPPER(DIRECT_COV_CD), ' ', ''),
        PAYEE_CD = REPLACE(UPPER(PAYEE_CD), ' ', ''),
        ClaimTransactionFXRate = CASE
                                     WHEN ORIG_CURR = 'USD' THEN
                                         1
                                     ELSE
                                         ClaimTransactionFXRate
                                 END
    WHERE source_key = @source_key;

    /*-------------------------------------------------------------------*/
    --Logic to handle/derive accounting dates for PRE & POST acquisition transactions--
    --for POST acquisition data--

    UPDATE c
    SET c.RPTNG_DT = rpt.kalido_join_date,
        c.Genius_TRANS_DT = ap.kalido_join_date
    FROM EDW_Staging.premium_au.tds_claims c
        CROSS APPLY AW_STG.dbo.get_transaction_date(c.transaction_date, '1900-01-01') f --reporting date or transaction date
        LEFT JOIN EDW_PREPROD.dbo.accounting_periods ap
            ON ap.accounting_period_key = f.accounting_period_key
        LEFT JOIN ETL.dbo.day rpt
            ON rpt.sql_date = f.new_transaction_date
    WHERE c.source_key = 5
          AND c.transaction_date >= '2015-04-01';

    --for PRE acquisition data (to be removed after 1st load or historical data load since it will not be applicable for delta loads)-- 
    UPDATE c
    SET c.Genius_TRANS_DT = ap.kalido_join_date, --accounting period code
        c.RPTNG_DT = rpt.kalido_join_date
    FROM EDW_Staging.premium_au.tds_claims c
        LEFT JOIN ETL.dbo.day d
            ON d.sql_date = CAST(c.transaction_date AS DATETIME)
        LEFT JOIN EDW_PREPROD.dbo.accounting_periods ap
            ON ap.accounting_period_key = d.premium_accounting_period_key
        LEFT JOIN ETL.dbo.day rpt
            ON rpt.sql_date = ap.accounting_period_date
    WHERE c.source_key = @source_key
          AND c.transaction_date < '2015-04-01';

    /*-------------------------------------------------------------------*/

    UPDATE EDW_Staging.premium_au.tds_claims
    SET hash_byte_audit_number = CAST(HASHBYTES(
                                                   'MD5',
                                                   CONCAT(
      CLM_TRN_HDR_CD,
                                                             SEC_CD,
                                                             TRANS_AMT,
                                                             MVMT_AMT,
                                                             POSTNG_DT,
                                                             PAYEE_CD,
                                                             CLM_USR_CD,
                                                             RI_PLCY_CD,
                                                             PARTICIPANT_CD
                                                         )
                                               ) AS VARCHAR(32)),
        concatenated_audit_string = CONCAT(
                                              CLM_TRN_HDR_CD,
                                              '_',
                                              SEC_CD,
                                              '_',
                                              TRANS_AMT,
                                              '_',
                                              MVMT_AMT,
                                              '_',
                                              POSTNG_DT,
                                              '_',
                                              PAYEE_CD,
                                              '_',
                                              CLM_USR_CD,
                                              '_',
                                              RI_PLCY_CD,
                                              '_',
                                              PARTICIPANT_CD
                                          )
    WHERE source_key = @source_key;
	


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