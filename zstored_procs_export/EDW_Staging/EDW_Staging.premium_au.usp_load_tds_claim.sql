-- Database: EDW_Staging
-- Schema: premium_au
-- Procedure: usp_load_tds_claim


CREATE PROCEDURE premium_au.usp_load_tds_claim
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

    --SG post acquisition claims to be loaded--
    IF EXISTS
    (
        SELECT *
        FROM tempdb.dbo.sysobjects
        WHERE id = OBJECT_ID('TEMPDB.DBO.#CLMENTRY')
    )
        DROP TABLE #CLMENTRY;

    CREATE TABLE #CLMENTRY
    (
        claim VARCHAR(24) NULL,
        policy VARCHAR(40) NULL,
        rencnt INT NULL
    );

    INSERT INTO #CLMENTRY
    SELECT DISTINCT
           c.claim,
           c.policy,
           c.rencnt
    FROM AW_SRC.premium_australia.clm100 c
        LEFT JOIN AW_SRC.premium_australia.Clm130 gp
            ON c.claim = gp.claim
        LEFT JOIN AW_SRC.premium_australia.Clm131 gr
            ON c.claim = gr.claim
        LEFT JOIN AW_SRC.premium_australia.clm301 cp
            ON c.claim = cp.claim
        LEFT JOIN AW_SRC.premium_australia.Clm300 cr
            ON c.claim = cr.claim
    WHERE (
              CAST(c.entdat AS DATE) >= '2015-04-01'
              OR CAST(ISNULL(gp.trndat, gp.entdat) AS DATE) >= '2015-04-01'
              OR CAST(ISNULL(gr.trndat, gr.entdat) AS DATE) >= '2015-04-01'
              OR CAST(ISNULL(cp.trndat, cp.entdat) AS DATE) >= '2015-04-01'
              OR CAST(cr.entdat AS DATE) >= '2015-04-01'
          );
    CREATE INDEX temp ON #CLMENTRY (claim);

    --dataset for Ceded reserves based on the Gross reserves and the participant allocation--
    IF EXISTS
    (
        SELECT *
        FROM tempdb.dbo.sysobjects
        WHERE id = OBJECT_ID('TEMPDB.DBO.#ceded_reserves')
    )
        DROP TABLE #ceded_reserves;

    CREATE TABLE #ceded_reserves
    (
        claim VARCHAR(24) NULL,
        csftq VARCHAR(2) NULL,
        rico VARCHAR(14) NULL,
        risi_p NUMERIC(10, 6) NULL,
        vcount INT NULL,
        entdat DATETIME NULL,
        start_date DATE NULL,
        end_date DATE NULL,
        accounting_period VARCHAR(6) NULL,
        is_current INT NULL,
        is_latest INT NULL
    );
    INSERT INTO #ceded_reserves
    SELECT cr.claim,
           cr.csftq,
           cr.rico,
           cr.risi_p,
           cr.vcount,
           cr.entdat,
           cr.start_date,
           cr.end_date,
           cr.accounting_period,
           cr.is_current,
           RANK() OVER (PARTITION BY cr.claim,
                                     cr.csftq,
                                     cr.rico,
                                     cr.accounting_period
                        ORDER BY cr.vcount DESC
                       ) AS is_latest --to consider latest vcount
    FROM
    (
        SELECT cr.claim,
               cr.csftq,
               cr.rico,
               (cr.risi_p / 100) AS risi_p,
               cr.vcount,
               CAST(cr.entdat AS DATE) AS entdat,
               CAST(cr.entdat AS DATE) AS start_date,
               CAST(NULL AS DATE) AS end_date,
               CONVERT(VARCHAR(6), ap.new_transaction_date, 112) AS accounting_period,
               RANK() OVER (PARTITION BY cr.claim, cr.csftq, cr.rico ORDER BY cr.entdat DESC) AS is_current
        FROM AW_SRC.premium_australia.Clm300 cr
            INNER JOIN #CLMENTRY c
                ON c.claim = cr.claim
            CROSS APPLY AW_STG.dbo.get_transaction_date(CAST(cr.entdat AS DATE), '1900-01-01') ap
    ) cr;

    UPDATE cr
    SET cr.end_date = ISNULL(DATEADD(dd, -1, cr1.entdat), '9999-12-31')
    FROM #ceded_reserves cr
        LEFT JOIN #ceded_reserves cr1
            ON cr1.claim = cr.claim
               AND cr1.csftq = cr.csftq
               AND cr1.rico = cr.rico
               AND cr1.is_current = cr.is_current - 1;

    --create gross reserve dataset to handle multiple/distinct txns with same attributes
    IF EXISTS
    (
        SELECT *
        FROM tempdb.dbo.sysobjects
        WHERE id = OBJECT_ID('TEMPDB.DBO.#gross_reserves')
    )
        DROP TABLE #gross_reserves;

    CREATE TABLE #gross_reserves
    (
        claim VARCHAR(24) NULL,
        clitem INT NULL,
        clmant INT NULL,
        cpc_cd VARCHAR(6) NULL,
        entdat DATE NULL,
        entid VARCHAR(12) NULL,
        enttim VARCHAR(16) NULL,
        res NUMERIC(17, 2) NULL,
        trndat DATETIME NULL,
        res_r NUMERIC(17, 2) NULL,
        relid VARCHAR(12) NULL,
        reldat DATE NULL,
        reltim VARCHAR(16) NULL
    );
	INSERT INTO #gross_reserves
	SELECT gr.claim,
           gr.clitem,
           gr.clmant,
           gr.cpc_cd,
           gr.entdat,
           gr.entid,
           gr.enttim,
           SUM(gr.res) AS res,
           gr.trndat,
           SUM(gr.res_r) AS res_r,
           gr.relid,
           gr.reldat,
           gr.reltim
    FROM AW_SRC.premium_australia.Clm131 gr
        INNER JOIN #CLMENTRY ce
            ON ce.claim = gr.claim
    GROUP BY gr.claim,
             gr.clitem,
             gr.clmant,
             gr.cpc_cd,
             gr.entdat,
             gr.entid,
             gr.enttim,
             gr.trndat,
             gr.relid,
             gr.reldat,
             gr.reltim;

    CREATE INDEX TMP_GROSS_RESERVES
    ON #gross_reserves (
                           claim,
                           clitem,
                           clmant
                       );

    DECLARE @source_key TINYINT;
    SELECT @source_key = source_key
    FROM Insight.dbo.sources
    WHERE source_name = 'PREMIUM AUSTRALIA';

    TRUNCATE TABLE EDW_Staging.premium_au.tds_claims ;

    --Insert the Payments & Reserve movements--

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
        PARTICIPANTSHAREOFWHOLE,
		PAYMENTMETHOD,
		PAYMENTDELIVERYTYPE
    )

    -----------------------------------Gross Payments-------------------------------------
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
           LTRIM(RTRIM(cl3.claim)) + '-' + 'GP' + '-' + LTRIM(RTRIM(CONVERT(VARCHAR(10), cl3.clmant))) + '-'
           + LTRIM(RTRIM(CONVERT(VARCHAR(10), cl3.clitem))) + '-' + LTRIM(RTRIM(cl3.cpc_cd)) + '-'
           + LTRIM(RTRIM(cl3.trnty1)) + '-' + LTRIM(RTRIM(cl3.branch)) + '-' + LTRIM(RTRIM(cl3.docno)) AS CLM_TRN_HDR_CD,
           '1' AS CLM_TRN_AMT_CD,
           UPPER(RTRIM(LTRIM(c.policy + '_' + CAST(c.rencnt AS VARCHAR(3))))) AS DIRECT_PLCY_CD,
           c.policy + '_' + CAST(c.rencnt AS VARCHAR(3)) + '_' + CAST(c.class AS VARCHAR(5)) AS DIRECT_SECT_CD,
           c.policy + '_' + CAST(c.rencnt AS VARCHAR(3)) + '_' + ISNULL(CAST(c.class AS VARCHAR(5)), 0) + '_'
           + ISNULL(CAST(c.prfcde AS VARCHAR(10)), 0) AS DIRECT_SECT_DTL_CD,
           'forcing join at PSD' AS DIRECT_COV_CD,
           '-9999' AS RI_PLCY_CD,
           '-9999' AS RI_SECT_CD,
           '-9999' AS RI_ATTCH_SQ,
           cur.CurrencyCode AS ORIG_CURR,
           '1' AS OUTSNG_PAYMNT,
           '-9999' AS OUTSNG_TYP,
           '-9999' AS FGU_AMT,
           ISNULL(mvt.MovementTypeCode, '-9999') AS CLM_MVMT_TYP2,
           LTRIM(RTRIM(cl3.claim)) + '-' + 'GP' + '-' + LTRIM(RTRIM(CONVERT(VARCHAR(10), cl3.clmant))) + '-'
           + LTRIM(RTRIM(CONVERT(VARCHAR(10), cl3.clitem))) + '-' + LTRIM(RTRIM(cl3.cpc_cd)) + '-'
           + LTRIM(RTRIM(cl3.trnty1)) + '-' + LTRIM(RTRIM(cl3.branch)) + '-' + LTRIM(RTRIM(cl3.docno)) AS STAT_HDR_SQ,
           '1' AS STAT_SEC_SQ,
           d.kalido_join_date AS PAYMNT_DT,
           e.kalido_join_date AS ENTRY_DT,
           d.kalido_join_date AS CLM_DT_PIAD_FROM,
           d.kalido_join_date AS CLM_DT_PAID_TO,
           d.kalido_join_date AS RPTNG_DT,
           e.kalido_join_date AS POSTNG_DT,
           CONVERT(VARCHAR(40), cl3.trndat, 101) AS TRANS_DT,
           cl3.net_d AS TRANS_AMT,
           0 AS MVMT_AMT,
           CASE
               WHEN cur.CurrencyCode = 'USD' THEN
                   net_d
               ELSE
                   cl3.netl_d * ex.ExchangeRate
           END AS TRANS_AMT_USD,
           0 AS MVMT_AMT_USD,
           CASE
               WHEN cl3.releas = '0' THEN
                   '0'
               WHEN cl3.releas = '1' THEN
                   '1'
           END AS AUTH_STS,
         '-9999' AS OS_STS,
           CASE
               WHEN cl5.docno IS NOT NULL THEN
                   ISNULL(
                             'PAU' + cl5.docno + cl5.trnty1 + LTRIM(RTRIM(CONVERT(VARCHAR(40), cl5.trndat, 112))),
                             'PAU' + cl5.docno + cl5.trnty1 + LTRIM(RTRIM(CONVERT(VARCHAR(40), cl5.reldat, 112)))
                         )
               ELSE
                   'PAU' + CONVERT(VARCHAR(50), LTRIM(RTRIM(c.claim))) + CONVERT(VARCHAR(10), LTRIM(RTRIM(ci.clmant)))
           END AS Payee_cd,
           LTRIM(RTRIM(ISNULL(u.login_id, '-9999'))) AS CLM_USR_CD,
           '0' AS AMT_RETAINED_FLAG,
           SUBSTRING(CONVERT(VARCHAR(40), cl3.trndat, 112), 1, 4) + 'M'
           + SUBSTRING(CONVERT(VARCHAR(40), cl3.trndat, 112), 5, 2) AS Genius_TRANS_DT,
           CASE
               WHEN cl3.relid = ' ' THEN
                   LTRIM(RTRIM(ISNULL(u.login_id, '-9999')))
               ELSE
                   LTRIM(RTRIM(ISNULL(u1.login_id, '-9999')))
           END AS CLM_PMT_AUTH,
           '01/01/1900' AS CLM_PMT_AUTH_DATE,
           '00:00:00' AS CLM_PMT_AUTH_TIME,
           '0' AS CLM_TXN_ASLOB,
           ISNULL(ex1.ExchangeRate, 0.00) AS ClaimTransactionFXRate,
           --CASE
           --    WHEN c.branch = 'SB'
           --         AND c.comdat < '2015-04-01' THEN
           --        0
           --    ELSE
           --        0.85
           --END AS ICP,
		   0.85 AS ICP,
           'Gross' AS ICPFlag,
           c.policy + '_' + CAST(c.rencnt AS VARCHAR(4)) AS policycode,
           1 AS loaded_by_sub_query,
           c.class AS clm100_class,
           c.riskgp,
           d.sql_date AS transaction_date,
           @source_key AS source_key,
           'AUD' AS reporting_currency_code_1,
           NULL AS reporting_currency_code_2,
           (CASE
                WHEN ISNULL(net_d, 0) = 0 THEN
                    0
                ELSE
                    ISNULL(netl_d, 0) / net_d
            END
           ) AS reporting_currency_rate_1,
           NULL AS reporting_currency_rate_2,
           '-9999' AS PARTICIPANT_CD,
           NULL AS PARTICIPANTSHAREOFWHOLE,
		   CASE WHEN cl5.chqgiro = 'C' THEN 'Cheque' 
				WHEN cl5.chqgiro = 'G' THEN 'GIRO' 
				WHEN cl5.chqgiro = 'I' THEN 'ID' 
				WHEN cl5.chqgiro = 'U' THEN 'UEN' 
				WHEN ISNULL(cl5.chqgiro,'') <> '' THEN cl5.chqgiro
				WHEN cl3.trnty1 = 'W' THEN 'Debit Note'
				WHEN cl3.trnty1 = 'X' THEN 'Credit Note'
				WHEN cl3.trnty1 = 'Y' THEN 'Receipt'
				WHEN cl3.trnty1 = 'Z' THEN 'TT Payment'				
		   END AS PAYMENTMETHOD,
		   CASE WHEN cl5.chqgiro = 'C' THEN cl4.deliver
				WHEN cl5.chqgiro = 'G' THEN 'GIRO' 
				WHEN cl5.chqgiro = 'I' THEN 'ID' 
				WHEN cl5.chqgiro = 'U' THEN 'UEN' 
				WHEN ISNULL(cl5.chqgiro,'') <> '' THEN cl5.chqgiro
				WHEN cl3.trnty1 = 'W' THEN 'Debit Note'
				WHEN cl3.trnty1 = 'X' THEN 'Credit Note'
				WHEN cl3.trnty1 = 'Y' THEN 'Receipt'
				WHEN cl3.trnty1 = 'Z' THEN 'TT Payment'								
		   END AS PAYMENTDELIVERYTYPE
    FROM AW_SRC.premium_australia.Clm130 cl3
        INNER JOIN AW_SRC.premium_australia.clm100 c
            ON c.claim = cl3.claim
        INNER JOIN #CLMENTRY ce
            ON ce.claim = c.claim
        INNER JOIN AW_SRC.premium_australia.Clm120 ci
            ON ci.clmant = cl3.clmant
               AND ci.clitem = cl3.clitem
               AND ci.claim = cl3.claim
        LEFT JOIN AW_SRC.premium_australia.Clm200 cl5
            ON cl3.docno = cl5.docno
               AND
               (
                   cl3.trndat = cl5.trndat
                   OR cl3.reldat = cl5.reldat
               )
               AND cl3.trnty1 = cl5.trnty1
        LEFT JOIN DM_DataStandard.premium.MovementTypeMap mvt
            ON cl3.cpc_cd = mvt.PremiumMovementTypeCode
        LEFT JOIN DM_DataStandard.premium.CurrencyMap cur
            ON cl3.curcod = cur.PremiumCurrencyCode
        LEFT JOIN ETL.dbo.day d
            ON cl3.trndat = d.sql_date
        LEFT JOIN ETL.dbo.day e
            ON cl3.entdat = e.sql_date
        LEFT JOIN EDW_PREPROD.dbo.LOOKUP_GENIUS_CURRENCYRATES ex
            ON d.accounting_period_code = ex.JoinMonth
               AND ex.CurrencyCode = 'AUD'
        LEFT JOIN EDW_PREPROD.dbo.LOOKUP_GENIUS_CURRENCYRATES ex1
            ON d.accounting_period_code = ex1.JoinMonth
               AND ex1.CurrencyCode = cur.CurrencyCode COLLATE Latin1_General_CI_AI
        LEFT JOIN DM_DataStandard.premium.LoginUserMap u
            ON cl3.entid = u.premium_user_id
        LEFT JOIN DM_DataStandard.premium.LoginUserMap u1
            ON cl3.relid = u1.premium_user_id
		LEFT JOIN AW_SRC.premium_australia.Clm014 cl4 
		   ON cl4.docno=cl5.docno 
		   AND cl4.trndat=cl5.trndat 
		   AND cl4.trnty1=cl5.trnty1 
		   AND cl4.chqgiro = cl5.chqgiro

    WHERE 1=1
		  --AND c.branch = 'SB'
          AND cl3.net_d <> 0.00
          AND ISNULL(cl3.releas, 0) = 1
    UNION ALL

    -----------------------------------Gross Payments Reversals= O/S Gross Reserves-------------------------------------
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
           LTRIM(RTRIM(cl3.claim)) + '-' + 'GPR' + '-' + LTRIM(RTRIM(CONVERT(VARCHAR(10), cl3.clmant))) + '-'
           + LTRIM(RTRIM(CONVERT(VARCHAR(10), cl3.clitem))) + '-' + LTRIM(RTRIM(cl3.cpc_cd)) + '-'
           + LTRIM(RTRIM(cl3.trnty1)) + '-' + LTRIM(RTRIM(cl3.branch)) + '-' + LTRIM(RTRIM(cl3.docno)) AS CLM_TRN_HDR_CD,
           '1' AS CLM_TRN_AMT_CD,
           c.policy + '_' + CAST(c.rencnt AS VARCHAR(3)) AS DIRECT_PLCY_CD,
           c.policy + '_' + CAST(c.rencnt AS VARCHAR(3)) + '_' + CAST(c.class AS VARCHAR(5)) AS DIRECT_SECT_CD,
           c.policy + '_' + CAST(c.rencnt AS VARCHAR(3)) + '_' + ISNULL(CAST(c.class AS VARCHAR(5)), 0) + '_'
           + ISNULL(CAST(c.prfcde AS VARCHAR(10)), 0) AS DIRECT_SECT_DTL_CD,
           'forcing join at PSD' DIRECT_COV_CD,
           '-9999' AS RI_PLCY_CD,
           '-9999' AS RI_SECT_CD,
           '-9999' AS RI_ATTCH_SQ,
           cur.CurrencyCode AS ORIG_CURR, /*Changed to Reserve Currency Code*/
           '0' AS OUTSNG_PAYMNT,
           '1' AS OUTSNG_TYP,
           '-9999' AS FGU_AMT,
           ISNULL(mvt.MovementTypeCode, '-9999') AS CLM_MVMT_TYP2,
           LTRIM(RTRIM(cl3.claim)) + '-' + 'GPR' + '-' + LTRIM(RTRIM(CONVERT(VARCHAR(10), cl3.clmant))) + '-'
           + LTRIM(RTRIM(CONVERT(VARCHAR(10), cl3.clitem))) + '-' + LTRIM(RTRIM(cl3.cpc_cd)) + '-'
           + LTRIM(RTRIM(cl3.trnty1)) + '-' + LTRIM(RTRIM(cl3.branch)) + '-' + LTRIM(RTRIM(cl3.docno)) AS STAT_HDR_SQ,
           '1' AS STAT_SEC_SQ,
           '1900M01D01' AS PAYMNT_DT,
           e.kalido_join_date AS ENTRY_DT,
           '1900M01D01' AS CLM_DT_PIAD_FROM,
           '1900M01D01' AS CLM_DT_PAID_TO,
           d.kalido_join_date AS RPTNG_DT,
           e.kalido_join_date AS POSTNG_DT,
           CONVERT(VARCHAR(40), cl3.trndat, 101) AS TRANS_DT,
           '0' AS TRANS_AMT,
           -1 * cl3.netr_d AS MVMT_AMT,   --Reserve CCY is used for exact outstandings
           '0' AS TRANS_AMT_USD,
           (CASE
                WHEN cur.CurrencyCode = 'USD' THEN
                    -1 * cl3.netr_d
                ELSE
                    -1 * cl3.netl_d * ex.ExchangeRate
            END
           ) AS MVMT_AMT_USD,            --AUD * USD ex rate
           '1' AS AUTH_STS,
           '1' AS OS_STS,
           CASE
               WHEN cl5.docno IS NOT NULL THEN
                   ISNULL(
                             'PAU' + cl5.docno + cl5.trnty1 + LTRIM(RTRIM(CONVERT(VARCHAR(40), cl5.trndat, 112))),
                             'PAU' + cl5.docno + cl5.trnty1 + LTRIM(RTRIM(CONVERT(VARCHAR(40), cl5.reldat, 112)))
                         )
               ELSE
                   'PAU' + CONVERT(VARCHAR(50), LTRIM(RTRIM(c.claim))) + CONVERT(VARCHAR(10), LTRIM(RTRIM(ci.clmant)))
           END AS Payee_cd,
           LTRIM(RTRIM(ISNULL(u.login_id, '-9999'))) AS CLM_USR_CD,
           '0' AS AMT_RETAINED_FLAG,
           SUBSTRING(CONVERT(VARCHAR(40), cl3.trndat, 112), 1, 4) + 'M'
           + SUBSTRING(CONVERT(VARCHAR(40), cl3.trndat, 112), 5, 2) AS Genius_TRANS_DT,
           CASE
               WHEN cl3.relid = ' ' THEN
                   LTRIM(RTRIM(ISNULL(u.login_id, '-9999')))
               ELSE
                   LTRIM(RTRIM(ISNULL(u1.login_id, '-9999')))
           END AS CLM_PMT_AUTH,           --default it to claim user code wherever you can 
           '01/01/1900' AS CLM_PMT_AUTH_DATE,
           '00:00:00' AS CLM_PMT_AUTH_TIME,
           '0' AS CLM_TXN_ASLOB,
           (CASE
                WHEN cl3.netr_d = 0 THEN
                    0
                ELSE
                    cl3.netl_d / cl3.netr_d
            END
           ) * ex.ExchangeRate AS ClaimTransactionFXRate,
           --CASE
           --    WHEN c.branch = 'SB'
           --         AND c.comdat < '2015-04-01' THEN
           --        0
           --    ELSE
           --        0.85
           --END AS ICP,                   
		   0.85 AS ICP,
           'Gross' AS ICPFlag,
           c.policy + '_' + CAST(c.rencnt AS VARCHAR(4)) AS policycode,
           2 AS loaded_by_sub_query,
           c.class AS clm100_class,
           c.riskgp,
           d.sql_date AS transaction_date,
           @source_key AS source_key,
           'AUD' AS reporting_currency_code_1,
           NULL AS reporting_currency_code_2,
           (CASE
                WHEN cl3.netr_d = 0 THEN
                    0
                ELSE
                    cl3.netl_d / cl3.netr_d
            END
           ) AS reporting_currency_rate_1,
           NULL AS reporting_currency_rate_2,
           '-9999' AS PARTICIPANT_CD,
           NULL AS PARTICIPANTSHAREOFWHOLE,
		   NULL AS PAYMENTMETHOD,
		   NULL AS PAYMENTDELIVERYTYPE
    FROM AW_SRC.premium_australia.Clm130 cl3
        INNER JOIN AW_SRC.premium_australia.clm100 c
            ON c.claim = cl3.claim
        INNER JOIN #CLMENTRY ce
            ON ce.claim = c.claim
        INNER JOIN AW_SRC.premium_australia.Clm120 ci
            ON ci.clmant = cl3.clmant
               AND ci.clitem = cl3.clitem
               AND ci.claim = cl3.claim
        LEFT JOIN AW_SRC.premium_australia.Clm200 cl5
            ON cl3.docno = cl5.docno
               AND
               (
                   cl3.trndat = cl5.trndat
                   OR cl3.reldat = cl5.reldat
               )
               AND cl3.trnty1 = cl5.trnty1
        LEFT JOIN DM_DataStandard.premium.MovementTypeMap mvt
            ON cl3.cpc_cd = mvt.PremiumMovementTypeCode
        LEFT JOIN DM_DataStandard.premium.CurrencyMap cur
            ON c.rescur = cur.PremiumCurrencyCode
        LEFT JOIN ETL.dbo.day d
            ON cl3.trndat = d.sql_date
        LEFT JOIN ETL.dbo.day e
            ON cl3.entdat = e.sql_date
        LEFT JOIN EDW_PREPROD.dbo.LOOKUP_GENIUS_CURRENCYRATES ex
            ON d.accounting_period_code = ex.JoinMonth
               AND ex.CurrencyCode = 'AUD'
        LEFT JOIN DM_DataStandard.premium.LoginUserMap u
            ON cl3.entid = u.premium_user_id
        LEFT JOIN DM_DataStandard.premium.LoginUserMap u1
            ON cl3.relid = u1.premium_user_id
    WHERE 1=1
		  --AND c.branch = 'SB'
          AND cl3.net_d <> 0.00
          AND ISNULL(cl3.releas, 0) = 1
    UNION ALL

    -----------------------------------Gross Reserves-------------------------------------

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
           CASE
               WHEN cr.trndat IS NULL THEN
                   '-9999'
               ELSE
                   LTRIM(RTRIM(cr.claim)) + '-' + 'GR' + '-' + LTRIM(RTRIM(CONVERT(VARCHAR(10), cr.clmant))) + '-'
                   + LTRIM(RTRIM(CONVERT(VARCHAR(10), cr.clitem))) + '-' + LTRIM(RTRIM(cr.cpc_cd)) + '-'
                   + LTRIM(RTRIM(c.branch)) + '-' + LTRIM(RTRIM(CONVERT(VARCHAR(40), cr.trndat, 112))) + '-'
                   + LTRIM(RTRIM(REPLACE(cr.reltim, ':', ''))) + '-' + LTRIM(RTRIM(REPLACE(cr.enttim, ':', '')))
           END AS CLM_TRN_HDR_CD,
           '1' AS CLM_TRN_AMT_CD,
           c.policy + '_' + CAST(c.rencnt AS VARCHAR(3)) AS DIRECT_PLCY_CD,
           c.policy + '_' + CAST(c.rencnt AS VARCHAR(3)) + '_' + CAST(c.class AS VARCHAR(5)) AS DIRECT_SECT_CD,
           c.policy + '_' + CAST(c.rencnt AS VARCHAR(3)) + '_' + ISNULL(CAST(c.class AS VARCHAR(5)), 0) + '_'
           + ISNULL(CAST(c.prfcde AS VARCHAR(10)), 0) AS DIRECT_SECT_DTL_CD,
           /*c.policy + '_'
                                    + CAST(c.rencnt AS VARCHAR(2)) + '_'
                                    + ISNULL(CAST(c.class AS VARCHAR(5)), 0)
                                    + '_'
                                    + ISNULL(CAST(c.riskgp AS VARCHAR(5)), 0)
                                    --+ '_' + ISNULL(cur.CurrencyCode, 'Uncoded')
                                    + '_'
                                    + ISNULL(CAST(c.riskno AS VARCHAR(5)), 0)
                                    + '_'
                                    + ISNULL(CAST(ci.itemno AS VARCHAR(5)), 0)*/
           'forcing join at PSD' AS DIRECT_COV_CD,
           '-9999' AS RI_PLCY_CD,
           '-9999' AS RI_SECT_CD,
           '-9999' AS RI_ATTCH_SQ,
           cur.CurrencyCode AS ORIG_CURR,
           '0' AS OUTSNG_PAYMNT,
           '1' AS OUTSNG_TYP,
           '-9999' AS FGU_AMT,
           ISNULL(mvt.MovementTypeCode, '-9999') AS CLM_MVMT_TYP2,
           CASE
               WHEN cr.trndat IS NULL THEN
                   '-9999'
               ELSE
                   LTRIM(RTRIM(cr.claim)) + '-' + 'GR' + '-' + LTRIM(RTRIM(CONVERT(VARCHAR(10), cr.clmant))) + '-'
                   + LTRIM(RTRIM(CONVERT(VARCHAR(10), cr.clitem))) + '-' + LTRIM(RTRIM(cr.cpc_cd)) + '-'
                   + LTRIM(RTRIM(c.branch)) + '-' + LTRIM(RTRIM(CONVERT(VARCHAR(40), cr.trndat, 112))) + '-'
                   + LTRIM(RTRIM(REPLACE(cr.reltim, ':', ''))) + '-' + LTRIM(RTRIM(REPLACE(cr.enttim, ':', '')))
           END AS STAT_HDR_SQ,
           '1' AS STAT_SEC_SQ,
           '1900M01D01' AS PAYMNT_DT,
           e.kalido_join_date AS ENTRY_DT,
           '1900M01D01' AS CLM_DT_PIAD_FROM,
           '1900M01D01' AS CLM_DT_PAID_TO,
           ISNULL(d.kalido_join_date, e.kalido_join_date) AS RPTNG_DT,
           e.kalido_join_date AS POSTNG_DT,
           CASE
               WHEN cr.trndat IS NULL THEN
                   CONVERT(VARCHAR(40), cr.entdat, 101)
               ELSE
                   CONVERT(VARCHAR(40), cr.trndat, 101)
           END AS TRANS_DT,
           0 AS TRANS_AMT,
           CAST(CASE
                    WHEN cr.res_r = 0
                         AND cr.res != 0 THEN
                        1
                    ELSE
                        cr.res_r
                END AS MONEY) AS MVMT_AMT,
           0 AS TRANS_AMT_USD,
           --to be verified--
           CAST(CASE
                    WHEN cr.res_r = 0
                         AND cr.res != 0 THEN
                        1 * ex1.ExchangeRate
                    ELSE
           (CASE
                WHEN cur.CurrencyCode = 'USD' THEN
                    res_r
                ELSE
                    cr.res * ex.ExchangeRate
            END
           )
                END AS MONEY) AS MVMT_AMT_USD,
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
           LEFT(ISNULL(d.kalido_join_date, e.kalido_join_date), 7) AS Genius_TRANS_DT,
           CASE
               WHEN cr.relid = ' ' THEN
                   LTRIM(RTRIM(ISNULL(u.login_id, '-9999')))
               ELSE
                   LTRIM(RTRIM(ISNULL(u1.login_id, '-9999')))
           END AS CLM_PMT_AUTH,
           '01/01/1900' AS CLM_PMT_AUTH_DATE,
           '00:00:00' AS CLM_PMT_AUTH_TIME,
           '0' AS CLM_TXN_ASLOB,
           (CASE
                WHEN c.rescur = 'USD' THEN
                    1
                WHEN
                (
                    cr.res_r = 0
                    OR cr.res = 0
                ) THEN
                    ex1.ExchangeRate
                ELSE
                    res / res_r * ex.ExchangeRate
            END
           ) AS ClaimTransactionFXRate,
           --CASE
           --    WHEN c.branch = 'SB'
           --         AND c.comdat < '2015-04-01' THEN
           --        0
           --    ELSE
           --        0.85
           --END AS ICP,           
		   0.85 AS ICP,
           '-9999' AS ICPFlag,
           c.policy + '_' + CAST(c.rencnt AS VARCHAR(4)) AS policycode,
           3 AS loaded_by_sub_query,
           c.class AS clm100_class,
           c.riskgp,
           d.sql_date AS transaction_date,
           @source_key AS source_key,
           'AUD' AS reporting_currency_code_1,
           NULL AS reporting_currency_code_2,
           CASE
               WHEN cr.res_r = 0
                    AND cr.res != 0 THEN
                   res * 1.0000000000
               ELSE
                   cr.res / cr.res_r
           END AS reporting_currency_rate_1,
           NULL AS reporting_currency_rate_2,
           '-9999' AS PARTICIPANT_CD,
           NULL AS PARTICIPANTSHAREOFWHOLE,
		   NULL AS PAYMENTMETHOD,
		   NULL AS PAYMENTDELIVERYTYPE
    FROM #gross_reserves cr
        INNER JOIN AW_SRC.premium_australia.clm100 c
   ON c.claim = cr.claim
        INNER JOIN #CLMENTRY Claim_Entry
            ON c.claim = Claim_Entry.claim
        INNER JOIN AW_SRC.premium_australia.Clm120 ci
            ON ci.claim = cr.claim
               AND ci.clmant = cr.clmant
               AND ci.clitem = cr.clitem
        LEFT JOIN DM_DataStandard.premium.MovementTypeMap mvt
            ON cr.cpc_cd = mvt.PremiumMovementTypeCode
        LEFT JOIN DM_DataStandard.premium.CurrencyMap cur
            ON c.rescur = cur.PremiumCurrencyCode
        LEFT JOIN ETL.dbo.day d
            ON cr.trndat = d.sql_date
        LEFT JOIN ETL.dbo.day e
            ON cr.entdat = e.sql_date
        LEFT JOIN EDW_PREPROD.dbo.LOOKUP_GENIUS_CURRENCYRATES ex
            ON d.accounting_period_code = ex.JoinMonth
               AND ex.CurrencyCode = 'AUD'
        LEFT JOIN EDW_PREPROD.dbo.LOOKUP_GENIUS_CURRENCYRATES ex1
            ON d.accounting_period_code = ex1.JoinMonth
               AND ex1.CurrencyCode = cur.CurrencyCode COLLATE DATABASE_DEFAULT
        LEFT JOIN DM_DataStandard.premium.LoginUserMap u
            ON cr.entid = u.premium_user_id
        LEFT JOIN DM_DataStandard.premium.LoginUserMap u1
            ON cr.relid = u1.premium_user_id
    WHERE 1=1
	--AND c.branch = 'SB'
          AND
          (
              cr.res_r != 0.00
              OR res != 0.00
          )
    UNION ALL

    -----------------------------------Ceded Payments-------------------------------------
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
           LTRIM(RTRIM(cl3.claim)) + '-' + 'CP' + '-' + LTRIM(RTRIM(CONVERT(VARCHAR(10), cl3.clmant))) + '-'
           + LTRIM(RTRIM(CONVERT(VARCHAR(10), cl3.clitem))) + '-' + LTRIM(RTRIM(cl3.cpc_cd)) + '-'
           + LTRIM(RTRIM(cl3.orgtrn)) + '-' + LTRIM(RTRIM(cl3.csftq)) + '-' + LTRIM(RTRIM(cl3.csftq)) + '-'
           + LTRIM(RTRIM(cl3.currec)) + '-' + LTRIM(RTRIM(cl3.trndoc)) + '-' + LTRIM(RTRIM(cl3.orgdoc)) AS CLM_TRN_HDR_CD,
           '2' AS CLM_TRN_AMT_CD,
           c.policy + '_' + CAST(c.rencnt AS VARCHAR(3)) AS DIRECT_PLCY_CD,
           c.policy + '_' + CAST(c.rencnt AS VARCHAR(3)) + '_' + CAST(c.class AS VARCHAR(5)) AS DIRECT_SECT_CD,
           c.policy + '_' + CAST(c.rencnt AS VARCHAR(3)) + '_' + ISNULL(CAST(c.class AS VARCHAR(5)), 0) + '_'
           + ISNULL(CAST(c.prfcde AS VARCHAR(10)), 0) AS DIRECT_SECT_DTL_CD,
           'forcing join at PSD' AS DIRECT_COV_CD,
           CASE
               WHEN tty.treaty IS NOT NULL THEN
                   'PAU' + UPPER(CAST(cl3.rico AS VARCHAR(20))) + '01001'
               WHEN tty.treaty IS NULL THEN
                   'RI' + '_' + c.policy + '_' + CAST(c.rencnt AS VARCHAR(2)) + '_'
                   + ISNULL(CAST(c.class AS VARCHAR(5)), 0) + '_' + ISNULL(CAST(c.prfcde AS VARCHAR(10)), 0)
               ELSE
                   '-9999'
           END AS RI_PLCY_CD,
           CASE
               WHEN tty.treaty IS NOT NULL THEN
                   'PAU' + UPPER(CAST(cl3.rico AS VARCHAR(20))) + '01'
               WHEN tty.treaty IS NULL THEN
                   'RI' + '_' + c.policy + '_' + CAST(c.rencnt AS VARCHAR(3)) + '_' + CAST(c.class AS VARCHAR(5))
               ELSE
                   '-9999'
           END AS RI_SECT_CD,
           '0' AS RI_ATTCH_SQ,
           cur.CurrencyCode AS ORIG_CURR,
           '1' AS OUTSNG_PAYMNT,
           '-9999' AS OUTSNG_TYP,
           '-9999' AS FGU_AMT,
           ISNULL(mvt.MovementTypeCode, '-9999') AS CLM_MVMT_TYP2,
           LTRIM(RTRIM(cl3.claim)) + '-' + 'CP' + '-' + LTRIM(RTRIM(CONVERT(VARCHAR(10), cl3.clmant))) + '-'
           + LTRIM(RTRIM(CONVERT(VARCHAR(10), cl3.clitem))) + '-' + LTRIM(RTRIM(cl3.cpc_cd)) + '-'
           + LTRIM(RTRIM(cl3.orgtrn)) + '-' + LTRIM(RTRIM(cl3.csftq)) + '-' + LTRIM(RTRIM(cl3.csftq)) + '-'
           + LTRIM(RTRIM(cl3.currec)) + '-' + LTRIM(RTRIM(cl3.trndoc)) + '-' + LTRIM(RTRIM(cl3.orgdoc)) AS STAT_HDR_SQ,
           '1' AS STAT_SEC_SQ,
           d.kalido_join_date AS PAYMNT_DT,
           e.kalido_join_date AS ENTRY_DT,
           d.kalido_join_date AS CLM_DT_PIAD_FROM,
           d.kalido_join_date AS CLM_DT_PAID_TO,
           d.kalido_join_date AS RPTNG_DT,
           e.kalido_join_date AS POSTNG_DT,
           CONVERT(VARCHAR(40), cl3.trndat, 101) AS TRANS_DT,
           -1 * cl3.ramt * (CASE
                                WHEN tty.treaty IS NULL THEN
                                    1
                                ELSE
                                    t.ParticipantShareOfWhole
                            END
                           ) AS TRANS_AMT, /*Changed the sign for Ceded Transactions*/
           '0' AS MVMT_AMT,
           (CASE
                WHEN cur.CurrencyCode = 'USD' THEN
                    -1 * cl3.ramt
                ELSE
                    -1 * cl3.ramtl * ex.ExchangeRate
            END
           ) * (CASE
                    WHEN tty.treaty IS NULL THEN
                        1
                    ELSE
                        t.ParticipantShareOfWhole
                END
               ) AS TRANS_AMT_USD,         /*Changed the sign for Ceded Transactions*/
           '0' AS MVMT_AMT_USD,
           '1' AS AUTH_STS,
           '-9999' AS OS_STS,
           CASE
               WHEN ci.claim IS NULL THEN
                   '-9999'
               ELSE
                   'PAU' + CONVERT(VARCHAR(50), LTRIM(RTRIM(c.claim))) + CONVERT(VARCHAR(10), LTRIM(RTRIM(ci.clmant)))
           END AS PAYEE_CD,
           LTRIM(RTRIM(ISNULL(u.login_id, '-9999'))) AS CLM_USR_CD,
           '0' AS AMT_RETAINED_FLAG,
           LEFT(d.kalido_join_date, 7) AS Genius_TRANS_DT,
           LTRIM(RTRIM(ISNULL(u.login_id, '-9999'))) AS CLM_PMT_AUTH,
           '01/01/1900' AS CLM_PMT_AUTH_DATE,
           '00:00:00' AS CLM_PMT_AUTH_TIME,
           '0' AS CLM_TXN_ASLOB,
           CASE
               WHEN cl3.ramt = 0.00 THEN
                   ex1.ExchangeRate
               ELSE
           (cl3.ramtl * ex.ExchangeRate) / cl3.ramt
           END AS ClaimTransactionFXRate,  --USD/orig
         --  CASE
         --      WHEN c.branch = 'SB'
         --           AND c.comdat < '2015-04-01' THEN
         --          0
         --      ELSE
         --          0.85
         --END AS ICP,           
		   0.85 AS ICP,
           '-9999' AS ICPFlag,
           c.policy + '_' + CAST(c.rencnt AS VARCHAR(4)) AS policycode,
           4 AS loaded_by_sub_query,
           c.class AS clm100_class,
           c.riskgp,
           d.sql_date AS transaction_date,
           @source_key AS source_key,
           'AUD' AS reporting_currency_code_1,
           NULL AS reporting_currency_code_2,
           (CASE
                WHEN cl3.ramt = 0 THEN
                    0
                ELSE
                    cl3.ramtl / cl3.ramt
            END
           ) AS reporting_currency_rate_1,
           NULL AS reporting_currency_rate_2,
           CASE
               WHEN tty.treaty IS NULL THEN
                   'PAU' + rico
               ELSE
                   t.ParticipantCode
           END AS PARTICIPANT_CD,
           (CASE
                WHEN tty.treaty IS NULL THEN
                    1
                ELSE
                    t.ParticipantShareOfWhole
            END
           ) AS PARTICIPANTSHAREOFWHOLE,
		   NULL AS PAYMENTMETHOD,
		   NULL AS PAYMENTDELIVERYTYPE
    FROM AW_SRC.premium_australia.clm301 cl3
        INNER JOIN AW_SRC.premium_australia.clm100 c
            ON c.claim = cl3.claim
        INNER JOIN #CLMENTRY Claim_Entry
            ON Claim_Entry.claim = c.claim
        INNER JOIN AW_SRC.premium_australia.Clm120 ci
            ON ci.claim = cl3.claim
               AND ci.clmant = cl3.clmant
               AND ci.clitem = cl3.clitem
        LEFT JOIN AW_SRC.premium_australia.xmm025 tty
            ON tty.treaty = cl3.rico
        LEFT JOIN DM_DataStandard.premium.TreatyParticipantMapStatic t
            ON t.TreatyCode = tty.treaty
               AND t.source_key = @source_key
        LEFT JOIN DM_DataStandard.premium.MovementTypeMap mvt
            ON cl3.cpc_cd = mvt.PremiumMovementTypeCode
        LEFT JOIN DM_DataStandard.premium.CurrencyMap cur
            ON cl3.currec = cur.PremiumCurrencyCode
        LEFT JOIN ETL.dbo.day d
            ON cl3.trndat = d.sql_date
        LEFT JOIN ETL.dbo.day e
            ON cl3.entdat = e.sql_date
        LEFT JOIN EDW_PREPROD.dbo.LOOKUP_GENIUS_CURRENCYRATES ex
            ON d.accounting_period_code = ex.JoinMonth
               AND ex.CurrencyCode = 'AUD'
        LEFT JOIN EDW_PREPROD.dbo.LOOKUP_GENIUS_CURRENCYRATES ex1
            ON d.accounting_period_code = ex1.JoinMonth
               AND ex1.CurrencyCode = cur.CurrencyCode COLLATE DATABASE_DEFAULT
        LEFT JOIN DM_DataStandard.premium.LoginUserMap u
            ON cl3.entid = u.premium_user_id
    WHERE 1=1
		  --AND c.branch = 'SB'
          AND cl3.ramt != 0.00
    UNION ALL

    -----------------------------------Ceded Payments reversal(Gross payment x RI% reversals) = O/S Ceded Reserves-------------------------------------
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
           LTRIM(RTRIM(cl3.claim)) + '-' + 'CPR' + '-' + LTRIM(RTRIM(CONVERT(VARCHAR(10), cl3.clmant))) + '-'
           + LTRIM(RTRIM(CONVERT(VARCHAR(10), cl3.clitem))) + '-' + LTRIM(RTRIM(cl3.cpc_cd)) + '-'
           + LTRIM(RTRIM(cl3.trnty1)) + '-' + LTRIM(RTRIM(cl3.branch)) + '-' + LTRIM(RTRIM(cl3.docno)) AS CLM_TRN_HDR_CD,
           '2' AS CLM_TRN_AMT_CD,
           c.policy + '_' + CAST(c.rencnt AS VARCHAR(3)) AS DIRECT_PLCY_CD,
           c.policy + '_' + CAST(c.rencnt AS VARCHAR(3)) + '_' + CAST(c.class AS VARCHAR(5)) AS DIRECT_SECT_CD,
           c.policy + '_' + CAST(c.rencnt AS VARCHAR(3)) + '_' + ISNULL(CAST(c.class AS VARCHAR(5)), 0) + '_'
           + ISNULL(CAST(c.prfcde AS VARCHAR(10)), 0) AS DIRECT_SECT_DTL_CD,
           'forcing join at PSD' AS DIRECT_COV_CD,
           CASE
               WHEN tty.treaty IS NOT NULL THEN
                   'PAU' + UPPER(CAST(cl3.rico AS VARCHAR(20))) + '01001'
               WHEN tty.treaty IS NULL THEN
                   'RI' + '_' + c.policy + '_' + CAST(c.rencnt AS VARCHAR(2)) + '_'
                   + ISNULL(CAST(c.class AS VARCHAR(5)), 0) + '_' + ISNULL(CAST(c.prfcde AS VARCHAR(10)), 0)
               ELSE
                   '-9999'
           END AS RI_PLCY_CD,
           CASE
               WHEN tty.treaty IS NOT NULL THEN
                   'PAU' + UPPER(CAST(cl3.rico AS VARCHAR(20))) + '01'
               WHEN tty.treaty IS NULL THEN
                   'RI' + '_' + c.policy + '_' + CAST(c.rencnt AS VARCHAR(3)) + '_' + CAST(c.class AS VARCHAR(5))
               ELSE
                   '-9999'
           END AS RI_SECT_CD,
           '0' AS RI_ATTCH_SQ,
           cur.CurrencyCode AS ORIG_CURR, /* changed to currency of the reserve*/
           '0' AS OUTSNG_PAYMNT,
           '1' AS OUTSNG_TYP,
           '-9999' AS FGU_AMT,
           ISNULL(mvt.MovementTypeCode, '-9999') AS CLM_MVMT_TYP2,
           LTRIM(RTRIM(cl3.claim)) + '-' + 'CPR' + '-' + LTRIM(RTRIM(CONVERT(VARCHAR(10), cl3.clmant))) + '-'
           + LTRIM(RTRIM(CONVERT(VARCHAR(10), cl3.clitem))) + '-' + LTRIM(RTRIM(cl3.cpc_cd)) + '-'
           + LTRIM(RTRIM(cl3.trnty1)) + '-' + LTRIM(RTRIM(cl3.branch)) + '-' + LTRIM(RTRIM(cl3.docno)) AS STAT_HDR_SQ,
           '1' AS STAT_SEC_SQ,
           '1900M01D01' AS PAYMNT_DT,
           e.kalido_join_date AS ENTRY_DT,
           '1900M01D01' AS CLM_DT_PIAD_FROM,
           '1900M01D01' AS CLM_DT_PAID_TO,
           d.kalido_join_date AS RPTNG_DT,
           e.kalido_join_date AS POSTNG_DT,
           CONVERT(VARCHAR(40), cl3.trndat, 101) AS TRANS_DT,
           '0' AS TRANS_AMT,
           cl3.netr_d * (CASE
                             WHEN tty.treaty IS NULL THEN
                                 1
                             ELSE
                                 t.ParticipantShareOfWhole
                         END
                        ) * (CASE
                                 WHEN cl3.csftq = 'W' THEN
           (1 - cl3.w_risi_p) * cl3.risi_p
                                 ELSE
                                     cl3.risi_p
                             END
                            ) AS MVMT_AMT,
           '0' AS TRANS_AMT_USD,
           (CASE
                WHEN cur.CurrencyCode = 'USD' THEN
                    cl3.netr_d
                ELSE
                    cl3.netr_d * ex1.ExchangeRate
            END
           ) * (CASE
                    WHEN tty.treaty IS NULL THEN
                        1
                    ELSE
                        t.ParticipantShareOfWhole
                END
               ) * (CASE
                        WHEN cl3.csftq = 'W' THEN
           (1 - cl3.w_risi_p) * cl3.risi_p
                        ELSE
                            cl3.risi_p
                    END
                   ) AS MVMT_AMT_USD,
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
           LTRIM(RTRIM(ISNULL(u.login_id, '-9999'))) AS CLM_PMT_AUTH,
           '01/01/1900' AS CLM_PMT_AUTH_DATE,
           '00:00:00' AS CLM_PMT_AUTH_TIME,
           '0' AS CLM_TXN_ASLOB,
           (CASE
                WHEN cur.CurrencyCode = 'USD' THEN
                    1.00000
                ELSE
                    ex1.ExchangeRate
            END
           ) AS ClaimTransactionFXRate,
           --CASE
           --    WHEN c.branch = 'SB'
           --         AND c.comdat < '2015-04-01' THEN
           --        0
           --    ELSE
           --        0.85
           --END AS ICP,           
		   0.85 AS ICP,
           '-9999' AS ICPFlag,
           c.policy + '_' + CAST(c.rencnt AS VARCHAR(4)) AS policycode,
           5 AS loaded_by_sub_query,
           c.class AS clm100_class,
           c.riskgp,
           d.sql_date AS transaction_date,
           @source_key AS source_key,
           'AUD' AS reporting_currency_code_1,
           NULL AS reporting_currency_code_2,
           (CASE
                WHEN cl3.netr_d = 0.00 THEN
                    0.00
                ELSE
                    cl3.netl_d / cl3.netr_d
            END
           ) AS reporting_currency_rate_1,
           NULL AS reporting_currency_rate_2,
           CASE
               WHEN tty.treaty IS NULL THEN
                   'PAU' + rico
               ELSE
                   t.ParticipantCode
           END AS PARTICIPANT_CD,
           (CASE
                WHEN tty.treaty IS NULL THEN
                    1
                ELSE
                    t.ParticipantShareOfWhole
            END
           ) AS PARTICIPANTSHAREOFWHOLE,
		   NULL AS PAYMENTMETHOD,
		   NULL AS PAYMENTDELIVERYTYPE
    FROM
    (
        SELECT gross.claim,
               gross.netl_d,
               gross.netr_d,
               gross.trndat,
               gross.entdat,
               gross.clitem,
               gross.clmant,
               gross.cpc_cd,
               gross.entid,
               gross.relid,
               gross.enttim,
               gross.curcod,
               gross.branch,
               gross.trnty1,
               gross.docno,
               ced.entdat AS ced_entdat,
               ced.csftq,
               ced.rico,
               ced.risi_p,
               SUM(   CASE
                          WHEN csftq = 'W' THEN
                              0
                          ELSE
                              risi_p
                      END
                  ) OVER (PARTITION BY gross.claim,
                                       gross.clmant,
                                       gross.clitem,
                                       gross.cpc_cd,
                                       gross.entdat
                         ) AS w_risi_p
        FROM AW_SRC.premium_australia.Clm130 gross
            LEFT JOIN #ceded_reserves ced
                ON gross.claim = ced.claim
                   AND gross.trndat
                   BETWEEN ced.start_date AND ced.end_date
            INNER JOIN #CLMENTRY Claim_Entry
                ON Claim_Entry.claim = gross.claim
        WHERE ced.is_latest = 1
              AND gross.releas = 1
              AND gross.netr_d != 0.00
    ) cl3
        INNER JOIN AW_SRC.premium_australia.clm100 c
            ON c.claim = cl3.claim
        INNER JOIN AW_SRC.premium_australia.Clm120 ci
            ON ci.claim = cl3.claim
               AND ci.clmant = cl3.clmant
               AND ci.clitem = cl3.clitem
        LEFT JOIN AW_SRC.premium_australia.xmm025 tty
            ON tty.treaty = cl3.rico
        LEFT JOIN DM_DataStandard.premium.TreatyParticipantMapStatic t
            ON t.TreatyCode = tty.treaty
               AND t.source_key = @source_key
        LEFT JOIN DM_DataStandard.premium.MovementTypeMap mvt
            ON cl3.cpc_cd = mvt.PremiumMovementTypeCode
        LEFT JOIN DM_DataStandard.premium.CurrencyMap cur
            ON c.rescur = cur.PremiumCurrencyCode
        LEFT JOIN ETL.dbo.day d
            ON cl3.trndat = d.sql_date
        LEFT JOIN ETL.dbo.day e
            ON cl3.entdat = e.sql_date
        LEFT JOIN EDW_PREPROD.dbo.LOOKUP_GENIUS_CURRENCYRATES ex
            ON d.accounting_period_code = ex.JoinMonth
               AND ex.CurrencyCode = 'AUD'
        LEFT JOIN EDW_PREPROD.dbo.LOOKUP_GENIUS_CURRENCYRATES ex1
            ON d.accounting_period_code = ex1.JoinMonth
               AND ex1.CurrencyCode = cur.CurrencyCode COLLATE DATABASE_DEFAULT
        LEFT JOIN DM_DataStandard.premium.LoginUserMap u
            ON cl3.entid = u.premium_user_id
    --WHERE c.branch = 'SB'
    UNION ALL
    -----------------------------------Ceded Reserves-------------------------------------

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
           LTRIM(RTRIM(cedr.claim)) + '-' + 'CR' + '-' + LTRIM(RTRIM(CONVERT(VARCHAR(10), cedr.clmant))) + '-'
           + LTRIM(RTRIM(CONVERT(VARCHAR(10), cedr.clitem))) + cedr.csftq + '-'
           + ISNULL(cedr.rico, '-9999') --new inclusion to header code
           + '-' + LTRIM(RTRIM(cedr.cpc_cd)) + '-' + LTRIM(RTRIM(c.branch)) + '-'
           + LTRIM(RTRIM(CONVERT(VARCHAR(40), cedr.trndat, 112))) + '-' + LTRIM(RTRIM(REPLACE(cedr.reltim, ':', '')))
           + '-' + LTRIM(RTRIM(REPLACE(cedr.enttim, ':', ''))) AS CLM_TRN_HDR_CD,
           '2' AS CLM_TRN_AMT_CD,
           c.policy + '_' + CAST(c.rencnt AS VARCHAR(3)) AS DIRECT_PLCY_CD,
c.policy + '_' + CAST(c.rencnt AS VARCHAR(3)) + '_' + CAST(c.class AS VARCHAR(5)) AS DIRECT_SECT_CD,
           c.policy + '_' + CAST(c.rencnt AS VARCHAR(3)) + '_' + ISNULL(CAST(c.class AS VARCHAR(5)), 0) + '_'
           + ISNULL(CAST(c.prfcde AS VARCHAR(10)), 0) AS DIRECT_SECT_DTL_CD,
           'forcing join at PSD' AS DIRECT_COV_CD,
           CASE
               WHEN tty.treaty IS NOT NULL THEN
                   'PAU' + UPPER(CAST(cedr.rico AS VARCHAR(20))) + '01001'
               ELSE
                   'RI' + '_' + c.policy + '_' + CAST(c.rencnt AS VARCHAR(2)) + '_'
                   + ISNULL(CAST(c.class AS VARCHAR(5)), 0) + '_' + ISNULL(CAST(c.prfcde AS VARCHAR(10)), 0)
           END AS RI_PLCY_CD,
           CASE
               WHEN tty.treaty IS NOT NULL THEN
                   'PAU' + UPPER(CAST(cedr.rico AS VARCHAR(20))) + '01'
               ELSE
                   'RI_' + c.policy + '_' + CAST(c.rencnt AS VARCHAR(2)) + '_' + ISNULL(CAST(c.class AS VARCHAR(5)), 0)
           END AS RI_SECT_CD,
           '0' AS RI_ATTCH_SQ,
           cur.CurrencyCode AS ORIG_CURR,
           '0' AS OUTSNG_PAYMNT,
           '1' AS OUTSNG_TYP,
           '-9999' AS FGU_AMT,
           ISNULL(mvt.MovementTypeCode, '-9999') AS CLM_MVMT_TYP2,
           LTRIM(RTRIM(cedr.claim)) + '-' + 'CR' + '-' + LTRIM(RTRIM(CONVERT(VARCHAR(10), cedr.clmant))) + '-'
           + LTRIM(RTRIM(CONVERT(VARCHAR(10), cedr.clitem))) + cedr.csftq + '-'
           + ISNULL(cedr.rico, '-9999') --new inclusion to header code
           + '-' + LTRIM(RTRIM(cedr.cpc_cd)) + '-' + LTRIM(RTRIM(c.branch)) + '-'
           + LTRIM(RTRIM(CONVERT(VARCHAR(40), cedr.trndat, 112))) + '-' + LTRIM(RTRIM(REPLACE(cedr.reltim, ':', '')))
           + '-' + LTRIM(RTRIM(REPLACE(cedr.enttim, ':', ''))) AS STAT_HDR_SQ,
           '1' AS STAT_SEC_SQ,
           '1900M01D01' AS PAYMNT_DT,
           d.kalido_join_date AS ENTRY_DT,
           '1900M01D01' AS CLM_DT_PIAD_FROM,
           '1900M01D01' AS CLM_DT_PAID_TO,
           d.kalido_join_date AS RPTNG_DT,
           d.kalido_join_date AS POSTNG_DT,
           CASE
               WHEN cedr.trndat IS NULL THEN
                   CONVERT(VARCHAR(40), cedr.entdat, 101)
               ELSE
                   CONVERT(VARCHAR(40), cedr.trndat, 101)
           END AS TRANS_DT,
           '0' AS TRANS_AMT,
           CAST(-1 * (CASE
                          WHEN cedr.csftq = 'W' THEN
           (1 - cedr.w_risi_p) * cedr.risi_p
                          ELSE
                              cedr.risi_p
                      END
                     ) * (CASE
                              WHEN tty.treaty IS NULL THEN
                                  1.00
                              ELSE
                                  t.ParticipantShareOfWhole
                          END
                         ) * (CASE
                                  WHEN cedr.res_r = 0
                                       AND cedr.res != 0 THEN
                                      1
                                  ELSE
                                      cedr.res_r
                              END
                             ) AS MONEY) AS MVMT_AMT,
           '0' AS TRANS_AMT_USD,
           CAST(-1 * (CASE
                          WHEN cedr.csftq = 'W' THEN
           (1 - cedr.w_risi_p) * cedr.risi_p
                          ELSE
                              cedr.risi_p
                      END
                     ) * (CASE
                              WHEN tty.treaty IS NULL THEN
                                  1.00
                              ELSE
                                  t.ParticipantShareOfWhole
                          END
                         ) * (CASE
                                  WHEN
                                  (
                                      cedr.res_r = 0
                                      AND cedr.res != 0
                                  ) THEN
                                      1 * ex1.ExchangeRate
                                  WHEN cur.CurrencyCode = 'USD' THEN
                                      cedr.res_r
                                  ELSE
                                      cedr.res * ex.ExchangeRate
                              END
                             ) AS MONEY) AS MVMT_AMT_USD,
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
           CASE
               WHEN cedr.relid = ' ' THEN
                   LTRIM(RTRIM(ISNULL(u.login_id, '-9999')))
               ELSE
                   LTRIM(RTRIM(ISNULL(u1.login_id, '-9999')))
           END AS CLM_PMT_AUTH,
           '01/01/1900' AS CLM_PMT_AUTH_DATE,
           '00:00:00' AS CLM_PMT_AUTH_TIME,
           '0' AS CLM_TXN_ASLOB,
           (CASE
                                  WHEN
                                  (
                                      cedr.res_r = 0
                                      AND cedr.res != 0
                                  ) THEN ex1.ExchangeRate
                                  WHEN cur.CurrencyCode = 'USD' THEN 1.00000
                                  WHEN cedr.res_r != 0 THEN cedr.res / cedr.res_r * ex.ExchangeRate
                              END
           ) AS ClaimTransactionFXRate,
           --CASE
           --    WHEN c.branch = 'SB'
           --         AND c.comdat < '2015-04-01' THEN
           --        0
           --    ELSE
           --        0.85
           --END AS ICP,           
		   0.85 AS ICP,
           '-9999' AS ICPFlag,
           c.policy + '_' + CAST(c.rencnt AS VARCHAR(4)) AS policycode,
           6 AS loaded_by_sub_query,
           c.class AS clm100_class,
           c.riskgp,
           d.sql_date AS transaction_date,
           @source_key AS source_key,
           'AUD' AS reporting_currency_code_1,
           NULL AS reporting_currency_code_2,
           CAST(CASE
                    WHEN
                    (cedr.res_r = 0
                     AND cedr.res != 0
                    ) THEN cedr.res * 1.0000000000
                    WHEN cedr.res_r != 0
                      THEN cedr.res/cedr.res_r
                END AS NUMERIC(38, 15)) AS reporting_currency_rate_1,
           NULL AS reporting_currency_rate_2,
           (CASE
                WHEN tty.treaty IS NULL THEN
                    'PAU' + rico
                ELSE
                    t.ParticipantCode
            END
           ) AS PARTICIPANT_CD,
           (CASE
                WHEN tty.treaty IS NULL THEN
                    1
                ELSE
                    t.ParticipantShareOfWhole
            END
           ) AS PARTICIPANTSHAREOFWHOLE,
		   NULL AS PAYMENTMETHOD,
		   NULL AS PAYMENTDELIVERYTYPE
    FROM
    (
        SELECT gross.claim,
               gross.res,
               gross.res_r,
               gross.trndat,
               gross.entdat,
               gross.clitem,
               gross.clmant,
               gross.cpc_cd,
               gross.entid,
               gross.relid,
               gross.enttim,
               gross.reltim,
               ced.entdat AS ced_entdat,
               ced.csftq,
               ced.rico,
               ced.risi_p,
               SUM(   CASE
                          WHEN csftq = 'W' THEN
                              0
                          ELSE
                              risi_p
                      END
                  ) OVER (PARTITION BY gross.claim,
                                       gross.clmant,
                                       gross.clitem,
          gross.cpc_cd,
                                       gross.entdat
                         ) AS w_risi_p
        FROM #gross_reserves gross
            LEFT JOIN #ceded_reserves ced
                ON gross.claim = ced.claim
                   AND gross.trndat
                   BETWEEN ced.start_date AND ced.end_date
        WHERE ced.is_latest = 1
    ) cedr
        INNER JOIN AW_SRC.premium_australia.clm100 c
            ON c.claim = cedr.claim
        LEFT JOIN AW_SRC.premium_australia.Clm120 ci
            ON cedr.claim = ci.claim
               AND ci.clitem = cedr.clitem
               AND ci.clmant = cedr.clmant
        LEFT JOIN DM_DataStandard.premium.MovementTypeMap mvt
            ON cedr.cpc_cd = mvt.PremiumMovementTypeCode
        LEFT JOIN DM_DataStandard.premium.CurrencyMap cur
            ON c.rescur = cur.PremiumCurrencyCode
        LEFT JOIN ETL.dbo.day d
            ON cedr.entdat = d.sql_date
        LEFT JOIN EDW_PREPROD.dbo.LOOKUP_GENIUS_CURRENCYRATES ex
            ON d.accounting_period_code = ex.JoinMonth
               AND ex.CurrencyCode = 'AUD'
        LEFT JOIN EDW_PREPROD.dbo.LOOKUP_GENIUS_CURRENCYRATES ex1
            ON d.accounting_period_code = ex1.JoinMonth
               AND ex1.CurrencyCode = cur.CurrencyCode COLLATE DATABASE_DEFAULT
        LEFT JOIN DM_DataStandard.premium.LoginUserMap u
            ON cedr.entid = u.premium_user_id
        LEFT JOIN DM_DataStandard.premium.LoginUserMap u1
            ON cedr.relid = u1.premium_user_id
        LEFT JOIN AW_SRC.premium_australia.xmm025 tty
            ON tty.treaty = cedr.rico
        LEFT JOIN DM_DataStandard.premium.TreatyParticipantMapStatic t
            ON t.TreatyCode = tty.treaty
               AND t.source_key = @source_key
    --WHERE c.branch = 'SB'
	
    UNION ALL


    -----------------------------------Patching Gross Reserve rows to arrive at appropriate AUD values-------------------------------------
    -----------------------------------for cases where res!=0.00 but res_r != 0.00					  -------------------------------------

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
           CASE
               WHEN cr.trndat IS NULL THEN
             '-9999'
               ELSE
                   LTRIM(RTRIM(cr.claim)) + '-' + 'GRP' + '-' + LTRIM(RTRIM(CONVERT(VARCHAR(10), cr.clmant))) + '-'
                   + LTRIM(RTRIM(CONVERT(VARCHAR(10), cr.clitem))) + '-' + LTRIM(RTRIM(cr.cpc_cd)) + '-'
                   + LTRIM(RTRIM(c.branch)) + '-' + LTRIM(RTRIM(CONVERT(VARCHAR(40), cr.trndat, 112))) + '-'
                   + LTRIM(RTRIM(REPLACE(cr.reltim, ':', ''))) + '-' + LTRIM(RTRIM(REPLACE(cr.enttim, ':', '')))
           END AS CLM_TRN_HDR_CD,
           '1' AS CLM_TRN_AMT_CD,
           c.policy + '_' + CAST(c.rencnt AS VARCHAR(3)) AS DIRECT_PLCY_CD,
           c.policy + '_' + CAST(c.rencnt AS VARCHAR(3)) + '_' + CAST(c.class AS VARCHAR(5)) AS DIRECT_SECT_CD,
           c.policy + '_' + CAST(c.rencnt AS VARCHAR(3)) + '_' + ISNULL(CAST(c.class AS VARCHAR(5)), 0) + '_'
           + ISNULL(CAST(c.prfcde AS VARCHAR(10)), 0) AS DIRECT_SECT_DTL_CD,
                                           /*c.policy + '_'
                                    + CAST(c.rencnt AS VARCHAR(2)) + '_'
                                    + ISNULL(CAST(c.class AS VARCHAR(5)), 0)
                                    + '_'
                                    + ISNULL(CAST(c.riskgp AS VARCHAR(5)), 0)
                                    --+ '_' + ISNULL(cur.CurrencyCode, 'Uncoded')
                                    + '_'
                                    + ISNULL(CAST(c.riskno AS VARCHAR(5)), 0)
                                    + '_'
                                    + ISNULL(CAST(ci.itemno AS VARCHAR(5)), 0)*/
           'forcing join at PSD' AS DIRECT_COV_CD,
           '-9999' AS RI_PLCY_CD,
           '-9999' AS RI_SECT_CD,
           '-9999' AS RI_ATTCH_SQ,
           cur.CurrencyCode AS ORIG_CURR,
           '0' AS OUTSNG_PAYMNT,
           '1' AS OUTSNG_TYP,
           '-9999' AS FGU_AMT,
           ISNULL(mvt.MovementTypeCode, '-9999') AS CLM_MVMT_TYP2,
           CASE
               WHEN cr.trndat IS NULL THEN
                   '-9999'
               ELSE
                   LTRIM(RTRIM(cr.claim)) + '-' + 'GRP' + '-' + LTRIM(RTRIM(CONVERT(VARCHAR(10), cr.clmant))) + '-'
                   + LTRIM(RTRIM(CONVERT(VARCHAR(10), cr.clitem))) + '-' + LTRIM(RTRIM(cr.cpc_cd)) + '-'
                   + LTRIM(RTRIM(c.branch)) + '-' + LTRIM(RTRIM(CONVERT(VARCHAR(40), cr.trndat, 112))) + '-'
                   + LTRIM(RTRIM(REPLACE(cr.reltim, ':', ''))) + '-' + LTRIM(RTRIM(REPLACE(cr.enttim, ':', '')))
           END AS STAT_HDR_SQ,
           '1' AS STAT_SEC_SQ,
           '1900M01D01' AS PAYMNT_DT,
           e.kalido_join_date AS ENTRY_DT,
           '1900M01D01' AS CLM_DT_PIAD_FROM,
           '1900M01D01' AS CLM_DT_PAID_TO,
           ISNULL(d.kalido_join_date, e.kalido_join_date) AS RPTNG_DT,
           e.kalido_join_date AS POSTNG_DT,
           CASE
               WHEN cr.trndat IS NULL THEN
                   CONVERT(VARCHAR(40), cr.entdat, 101)
               ELSE
                   CONVERT(VARCHAR(40), cr.trndat, 101)
           END AS TRANS_DT,
           '0' AS TRANS_AMT,
           -1 AS MVMT_AMT,
           '0' AS TRANS_AMT_USD,
           -1 * ex1.ExchangeRate AS MVMT_AMT_USD,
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
           LEFT(ISNULL(d.kalido_join_date, e.kalido_join_date), 7) AS Genius_TRANS_DT,
           CASE
               WHEN cr.relid = ' ' THEN
                   LTRIM(RTRIM(ISNULL(u.login_id, '-9999')))
               ELSE
                   LTRIM(RTRIM(ISNULL(u1.login_id, '-9999')))
           END AS CLM_PMT_AUTH,
      '01/01/1900' AS CLM_PMT_AUTH_DATE,
           '00:00:00' AS CLM_PMT_AUTH_TIME,
           '0' AS CLM_TXN_ASLOB,
           ex1.ExchangeRate AS ClaimTransactionFXRate,
           --CASE
           --    WHEN c.branch = 'SB'
           --         AND c.comdat < '2015-04-01' THEN
           --        0
           --    ELSE
           --        0.85
           --END AS ICP,           
		   0.85 AS ICP,
           '-9999' AS ICPFlag,
           c.policy + '_' + CAST(c.rencnt AS VARCHAR(4)) AS policycode,
           9 AS loaded_by_sub_query,
           c.class AS clm100_class,
           c.riskgp,
           d.sql_date AS transaction_date,
           @source_key AS source_key,
           'AUD' AS reporting_currency_code_1,
           NULL AS reporting_currency_code_2,
           0 AS reporting_currency_rate_1, --intentionally set to 0.00
           NULL AS reporting_currency_rate_2,
           '-9999' AS PARTICIPANT_CD,
           NULL AS PARTICIPANTSHAREOFWHOLE,
		   NULL AS PAYMENTMETHOD,
		   NULL AS PAYMENTDELIVERYTYPE
    FROM #gross_reserves cr
        INNER JOIN AW_SRC.premium_australia.clm100 c
            ON c.claim = cr.claim
        INNER JOIN #CLMENTRY Claim_Entry
            ON c.claim = Claim_Entry.claim
        INNER JOIN AW_SRC.premium_australia.Clm120 ci
            ON ci.claim = cr.claim
               AND ci.clmant = cr.clmant
               AND ci.clitem = cr.clitem
        LEFT JOIN DM_DataStandard.premium.MovementTypeMap mvt
            ON cr.cpc_cd = mvt.PremiumMovementTypeCode
        LEFT JOIN DM_DataStandard.premium.CurrencyMap cur
            ON c.rescur = cur.PremiumCurrencyCode
        LEFT JOIN ETL.dbo.day d
            ON cr.trndat = d.sql_date
        LEFT JOIN ETL.dbo.day e
            ON cr.entdat = e.sql_date
        LEFT JOIN EDW_PREPROD.dbo.LOOKUP_GENIUS_CURRENCYRATES ex
            ON d.accounting_period_code = ex.JoinMonth
               AND ex.CurrencyCode = 'AUD'
        LEFT JOIN EDW_PREPROD.dbo.LOOKUP_GENIUS_CURRENCYRATES ex1
            ON d.accounting_period_code = ex1.JoinMonth
               AND ex1.CurrencyCode = cur.CurrencyCode COLLATE DATABASE_DEFAULT
        LEFT JOIN DM_DataStandard.premium.LoginUserMap u
            ON cr.entid = u.premium_user_id
        LEFT JOIN DM_DataStandard.premium.LoginUserMap u1
            ON cr.relid = u1.premium_user_id
    WHERE 1=1
			--AND c.branch = 'SB'
          AND
          (
              cr.res != 0.00
              AND res_r = 0.00
          )
    UNION ALL

    -----------------------------------Patching Ceded Reserve rows to arrive at appropriate AUD values-------------------------------------
    -----------------------------------for cases where res!=0.00 but res_r != 0.00					  -------------------------------------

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
           LTRIM(RTRIM(cedr.claim)) + '-' + 'CRP' + '-' + LTRIM(RTRIM(CONVERT(VARCHAR(10), cedr.clmant))) + '-'
           + LTRIM(RTRIM(CONVERT(VARCHAR(10), cedr.clitem))) + cedr.csftq + '-'
           + ISNULL(cedr.rico, '-9999') --new inclusion to header code
           + '-' + LTRIM(RTRIM(cedr.cpc_cd)) + '-' + LTRIM(RTRIM(c.branch)) + '-'
           + LTRIM(RTRIM(CONVERT(VARCHAR(40), cedr.trndat, 112))) + '-' + LTRIM(RTRIM(REPLACE(cedr.reltim, ':', '')))
           + '-' + LTRIM(RTRIM(REPLACE(cedr.enttim, ':', ''))) AS CLM_TRN_HDR_CD,
           '2' AS CLM_TRN_AMT_CD,
           c.policy + '_' + CAST(c.rencnt AS VARCHAR(3)) AS DIRECT_PLCY_CD,
           c.policy + '_' + CAST(c.rencnt AS VARCHAR(3)) + '_' + CAST(c.class AS VARCHAR(5)) AS DIRECT_SECT_CD,
           c.policy + '_' + CAST(c.rencnt AS VARCHAR(3)) + '_' + ISNULL(CAST(c.class AS VARCHAR(5)), 0) + '_'
           + ISNULL(CAST(c.prfcde AS VARCHAR(10)), 0) AS DIRECT_SECT_DTL_CD,
           'forcing join at PSD' AS DIRECT_COV_CD,
           CASE
               WHEN tty.treaty IS NOT NULL THEN
                   'PAU' + UPPER(CAST(cedr.rico AS VARCHAR(20))) + '01001'
               ELSE
                   'RI' + '_' + c.policy + '_' + CAST(c.rencnt AS VARCHAR(2)) + '_'
                   + ISNULL(CAST(c.class AS VARCHAR(5)), 0) + '_' + ISNULL(CAST(c.prfcde AS VARCHAR(10)), 0)
           END AS RI_PLCY_CD,
           CASE
               WHEN tty.treaty IS NOT NULL THEN
                   'PAU' + UPPER(CAST(cedr.rico AS VARCHAR(20))) + '01'
               ELSE
                   'RI_' + c.policy + '_' + CAST(c.rencnt AS VARCHAR(2)) + '_' + ISNULL(CAST(c.class AS VARCHAR(5)), 0)
           END AS RI_SECT_CD,
           '0' AS RI_ATTCH_SQ,
           cur.CurrencyCode AS ORIG_CURR,
           '0' AS OUTSNG_PAYMNT,
           '1' AS OUTSNG_TYP,
           '-9999' AS FGU_AMT,
           ISNULL(mvt.MovementTypeCode, '-9999') AS CLM_MVMT_TYP2,
           LTRIM(RTRIM(cedr.claim)) + '-' + 'CRP' + '-' + LTRIM(RTRIM(CONVERT(VARCHAR(10), cedr.clmant))) + '-'
           + LTRIM(RTRIM(CONVERT(VARCHAR(10), cedr.clitem))) + cedr.csftq + '-'
           + ISNULL(cedr.rico, '-9999') --new inclusion to header code
           + '-' + LTRIM(RTRIM(cedr.cpc_cd)) + '-' + LTRIM(RTRIM(c.branch)) + '-'
           + LTRIM(RTRIM(CONVERT(VARCHAR(40), cedr.trndat, 112))) + '-' + LTRIM(RTRIM(REPLACE(cedr.reltim, ':', '')))
           + '-' + LTRIM(RTRIM(REPLACE(cedr.enttim, ':', ''))) AS STAT_HDR_SQ,
           '1' AS STAT_SEC_SQ,
           '1900M01D01' AS PAYMNT_DT,
           d.kalido_join_date AS ENTRY_DT,
           '1900M01D01' AS CLM_DT_PIAD_FROM,
           '1900M01D01' AS CLM_DT_PAID_TO,
           d.kalido_join_date AS RPTNG_DT,
           d.kalido_join_date AS POSTNG_DT,
           CASE
               WHEN cedr.trndat IS NULL THEN
                   CONVERT(VARCHAR(40), cedr.entdat, 101)
               ELSE
                   CONVERT(VARCHAR(40), cedr.trndat, 101)
           END AS TRANS_DT,
           '0' AS TRANS_AMT,
           CAST(1 * (CASE
                          WHEN cedr.csftq = 'W' THEN
           (1 - cedr.w_risi_p) * cedr.risi_p
                          ELSE
                              cedr.risi_p
                      END
                     ) * (CASE
                              WHEN tty.treaty IS NULL THEN
                                  1.00
                              ELSE
                                  t.ParticipantShareOfWhole
                          END
                         ) AS MONEY) AS MVMT_AMT,
           '0' AS TRANS_AMT_USD,
           CAST(1 * (CASE
                          WHEN cedr.csftq = 'W' THEN
           (1 - cedr.w_risi_p) * cedr.risi_p
                          ELSE
                              cedr.risi_p
                      END
                     ) * (CASE
                              WHEN tty.treaty IS NULL THEN
                                  1.00
                              ELSE
                                  t.ParticipantShareOfWhole
                          END
                         ) * (CASE
                                  WHEN cur.CurrencyCode = 'USD' THEN 1.00000
                                  ELSE ex1.Exchangerate 
                              END
                             ) AS MONEY) AS MVMT_AMT_USD,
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
           CASE
               WHEN cedr.relid = ' ' THEN
                   LTRIM(RTRIM(ISNULL(u.login_id, '-9999')))
               ELSE
                   LTRIM(RTRIM(ISNULL(u1.login_id, '-9999')))
           END AS CLM_PMT_AUTH,
           '01/01/1900' AS CLM_PMT_AUTH_DATE,
           '00:00:00' AS CLM_PMT_AUTH_TIME,
           '0' AS CLM_TXN_ASLOB,
           (CASE
                                  WHEN cur.CurrencyCode = 'USD' THEN 1.00000
                                  ELSE ex1.Exchangerate 
                              END
                             ) AS ClaimTransactionFXRate,
           --CASE
           --    WHEN c.branch = 'SB'
           --         AND c.comdat < '2015-04-01' THEN
           --        0
           --    ELSE
           --        0.85
           --END AS ICP,           
		   0.85 AS ICP,
           '-9999' AS ICPFlag,
           c.policy + '_' + CAST(c.rencnt AS VARCHAR(4)) AS policycode,
           10 AS loaded_by_sub_query,
           c.class AS clm100_class,
           c.riskgp,
           d.sql_date AS transaction_date,
           @source_key AS source_key,
           'AUD' AS reporting_currency_code_1,
           NULL AS reporting_currency_code_2,
           0 AS reporting_currency_rate_1, -- this is intentional
           NULL AS reporting_currency_rate_2,
           (CASE
                WHEN tty.treaty IS NULL THEN
                    'PAU' + rico
                ELSE
                    t.ParticipantCode
            END
           ) AS PARTICIPANT_CD,
           (CASE
                WHEN tty.treaty IS NULL THEN
                    1
                ELSE
                    t.ParticipantShareOfWhole
            END
           ) AS PARTICIPANTSHAREOFWHOLE,
		   NULL AS PAYMENTMETHOD,
		   NULL AS PAYMENTDELIVERYTYPE
    FROM
    (
        SELECT gross.claim,
               gross.res,
               gross.res_r,
               gross.trndat,
               gross.entdat,
               gross.clitem,
               gross.clmant,
               gross.cpc_cd,
               gross.entid,
               gross.relid,
               gross.enttim,
               gross.reltim,
               ced.entdat AS ced_entdat,
               ced.csftq,
               ced.rico,
               ced.risi_p,
               SUM(   CASE
                          WHEN csftq = 'W' THEN
                              0
                          ELSE
                              risi_p
                      END
                  ) OVER (PARTITION BY gross.claim,
                                       gross.clmant,
                                       gross.clitem,
                                       gross.cpc_cd,
                                       gross.entdat
                         ) AS w_risi_p
        FROM #gross_reserves gross
            LEFT JOIN #ceded_reserves ced
                ON gross.claim = ced.claim
                   AND gross.trndat
                   BETWEEN ced.start_date AND ced.end_date
        WHERE ced.is_latest = 1
    ) cedr
        INNER JOIN AW_SRC.premium_australia.clm100 c
            ON c.claim = cedr.claim
        LEFT JOIN AW_SRC.premium_australia.Clm120 ci
            ON cedr.claim = ci.claim
               AND ci.clitem = cedr.clitem
               AND ci.clmant = cedr.clmant
        LEFT JOIN DM_DataStandard.premium.MovementTypeMap mvt
            ON cedr.cpc_cd = mvt.PremiumMovementTypeCode
        LEFT JOIN DM_DataStandard.premium.CurrencyMap cur
            ON c.rescur = cur.PremiumCurrencyCode
        LEFT JOIN ETL.dbo.day d
            ON cedr.entdat = d.sql_date
        LEFT JOIN EDW_PREPROD.dbo.LOOKUP_GENIUS_CURRENCYRATES ex
            ON d.accounting_period_code = ex.JoinMonth
               AND ex.CurrencyCode = 'AUD'
        LEFT JOIN EDW_PREPROD.dbo.LOOKUP_GENIUS_CURRENCYRATES ex1
            ON d.accounting_period_code = ex1.JoinMonth
               AND ex1.CurrencyCode = cur.CurrencyCode COLLATE DATABASE_DEFAULT
        LEFT JOIN DM_DataStandard.premium.LoginUserMap u
            ON cedr.entid = u.premium_user_id
        LEFT JOIN DM_DataStandard.premium.LoginUserMap u1
            ON cedr.relid = u1.premium_user_id
        LEFT JOIN AW_SRC.premium_australia.xmm025 tty
            ON tty.treaty = cedr.rico
        LEFT JOIN DM_DataStandard.premium.TreatyParticipantMapStatic t
            ON t.TreatyCode = tty.treaty
               AND t.source_key = @source_key
    WHERE 1=1
		  --AND c.branch = 'SB'
          AND
          (
              cedr.res_r = 0
              AND cedr.res != 0
          );




    SET @vn_rows_processed_temp = @vn_rows_processed_temp + ROWCOUNT_BIG();
    SET @vn_rows_processed = @vn_rows_processed_temp;

    --exclude 0 reserve rows and 0 payment records
    DELETE FROM EDW_Staging.premium_au.tds_claims
    WHERE source_key = @source_key
          AND MVMT_AMT = 0.00 and TRANS_AMT = 0.00 ;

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

	/****************RD codes Update************/
	UPDATE t
	SET  t.REINSDESIGNATIONCODE1 = NULLIF(r.rd1, ''),
		 t.REINSDESIGNATIONCODE2 = NULLIF(r.rd2, '')
 FROM EDW_Staging.premium_au.tds_claims t
	LEFT JOIN  AW_SRC.premium_australia.clm100 c
	ON c.claim =  left(t.clm_CD,charindex('-', t.clm_CD ) - 1)
	AND c.policy + '_' + CAST(C.rencnt AS VARCHAR(4)) = t.policycode
	LEFT JOIN AW_SRC.premium_australia.uwm120 r
	ON c.policy = r.policy
	AND c.rencnt = r.rencnt
	and c.endcnt = r.endcnt
	and r.class = c.class
	and r.riskgp = c.riskgp
	and r.riskno = c.riskno
	--and r.prfcde = c.prfcde
	--AND ISNULL(r.deleted_flag,0) = 0
	WHERE t.source_key= @source_key;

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