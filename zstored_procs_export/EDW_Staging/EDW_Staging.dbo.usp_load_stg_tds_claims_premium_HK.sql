-- Database: EDW_Staging
-- Schema: dbo
-- Procedure: usp_load_stg_tds_claims_premium_HK


CREATE PROCEDURE [dbo].[usp_load_stg_tds_claims_premium_HK]
AS
/*********************************************************************************************************************************
**		Date:		    Author:					Description:
**		----------	------------	---------------------------------------
**      12/23/2025  Vl.Savchuk	    EDW Optimization - partitioning applied
**********************************************************************************************************************************/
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

        SET ANSI_WARNINGS OFF;

        IF EXISTS ( SELECT  *
                    FROM    tempdb.dbo.sysobjects
                    WHERE   id = OBJECT_ID('TEMPDB.DBO.#CLMENTRY') )
            DROP TABLE #CLMENTRY;

        SELECT  claim ,
                clstat ,
                entdat ,
                entid ,
                enttim ,
                stcaus ,
                stdat
        INTO    #CLMENTRY
        FROM    ( SELECT    claim ,
                            clstat ,
                            entdat ,
                            entid ,
                            enttim ,
                            stcaus ,
                            stdat ,
                            RANK() OVER ( PARTITION BY claim ORDER BY CONVERT(VARCHAR(10), stdat, 120)
                                          + ' ' + CONVERT(VARCHAR(300), enttim) DESC ) AS RNK
                  FROM      AW_SRC.premium_hongkong.clm102
                ) A
        WHERE   A.RNK = 1;

        IF EXISTS ( SELECT  *
                    FROM    tempdb.dbo.sysobjects
                    WHERE   id = OBJECT_ID('TEMPDB.DBO.#CLMRESERVE') )
            DROP TABLE #CLMRESERVE;

        SELECT  claim ,
                clitem ,
                clmant ,
                cpc_cd ,
                entdat ,
                entid ,
                enttim ,
                RES ,
                RES_R ,
                trndat
        INTO    #CLMRESERVE
        FROM    ( SELECT    cr.claim ,
                            cr.clitem ,
                            cr.clmant ,
                            cr.cpc_cd ,
                            cr.entdat ,
                            cr.entid ,
                            cr.enttim ,
                            SUM(res) AS RES ,
                            SUM(res_r) AS RES_R ,
                            cr.trndat
                  FROM      AW_SRC.premium_hongkong.clm100 c
                            JOIN AW_SRC.premium_hongkong.clm120 cl ON c.claim = cl.claim
                            LEFT JOIN #CLMENTRY ce ON c.claim = ce.claim
                            JOIN AW_SRC.premium_hongkong.clm131 cr ON cl.claim = cr.claim
                                                              AND cl.clmant = cr.clmant
                                                              AND cl.clitem = cr.clitem
                            LEFT JOIN AW_SRC.premium_hongkong.clm130 cl3 ON cl.claim = cl3.claim
                                                              AND cl.clmant = cl3.clmant
                                                              AND cl.clitem = cl3.clitem
                  WHERE     c.entdat >= '2015-04-01'
                            OR cr.trndat >= '2015-04-01'
                            OR cl3.trndat >= '2015-04-01'
                            OR ce.clstat IN ( 'O', 'R' )
                  GROUP BY  cr.claim ,
                            cr.clitem ,
                            cr.clmant ,
                            cr.cpc_cd ,
                            cr.entdat ,
                            cr.entid ,
                            cr.enttim ,
                            cr.trndat
                ) x;

        IF EXISTS ( SELECT  *
                    FROM    tempdb.dbo.sysobjects
                    WHERE   id = OBJECT_ID('TEMPDB.DBO.#CLMSUB') )
            DROP TABLE #CLMSUB;

        SELECT  claim ,
                clmant ,
                loss ,
                loss2 ,
                clitem ,
                itemno
        INTO    #CLMSUB
        FROM    ( SELECT    cl.claim ,
                            cl.clmant ,
                            cl.loss ,
                            cl.loss2 ,
                            cl.clitem ,
                            cl.itemno ,
                            ROW_NUMBER() OVER ( PARTITION BY cl.claim ORDER BY cl.claim ) AS ROW_NUM
                  FROM      AW_SRC.premium_hongkong.clm100 c
                            JOIN AW_SRC.premium_hongkong.clm120 cl ON c.claim = cl.claim
                            LEFT JOIN #CLMENTRY ce ON c.claim = ce.claim
                            LEFT JOIN #CLMRESERVE cr ON cl.claim = cr.claim
                                                        AND cl.clmant = cr.clmant
                                                        AND cl.clitem = cr.clitem
                            LEFT JOIN AW_SRC.premium_hongkong.clm130 cl3 ON cl.claim = cl3.claim
                                                              AND cl.clmant = cl3.clmant
                                                              AND cl.clitem = cl3.clitem
                  WHERE     c.entdat >= '2015-04-01'
                            OR cr.trndat >= '2015-04-01'
                            OR cl3.trndat >= '2015-04-01'
                            OR ce.clstat IN ( 'O', 'R' )
                ) a
        WHERE   a.ROW_NUM = 1;

        DECLARE @source_key TINYINT;
        SELECT  @source_key = source_key
        FROM    Insight.dbo.sources
        WHERE   source_name = 'PREMIUM HONG KONG';
         
		TRUNCATE TABLE EDW_Staging.dbo.STG_CLM_TDS_Claims_premium WITH(PARTITIONS($PARTITION.pf_BySourceKey(@source_key)))

/*Santosh - 15/Sep/2016 - Modified the proc for better design for performance. Instead of one Insert with multiple Unions, amended the design with multiple Inserts and with No Union*/
--Following variable is created for storing the row count for each insert for audit purpose.

        DECLARE @vn_rows_processed_temp BIGINT;
        SET @vn_rows_processed_temp = 0;


------ Gross Payments --------

        INSERT  INTO dbo.STG_CLM_TDS_Claims_premium
                ( CLM_CD ,
                  SEC_CD ,
                  CLM_TRN_HDR_CD ,
                  CLM_TRN_AMT_CD ,
                  DIRECT_PLCY_CD ,
                  DIRECT_SECT_CD ,
                  DIRECT_SECT_DTL_CD ,
                  DIRECT_COV_CD ,
                  RI_PLCY_CD ,
                  RI_SECT_CD ,
                  RI_ATTCH_SQ ,
                  ORIG_CURR ,
                  OUTSNG_PAYMNT ,
                  OUTSNG_TYP ,
                  FGU_AMT ,
                  CLM_MVMT_TYP2 ,
                  STAT_HDR_SQ ,
                  STAT_SEC_SQ ,
                  PAYMNT_DT ,
                  ENTRY_DT ,
                  CLM_DT_PIAD_FROM ,
                  CLM_DT_PAID_TO ,
                  RPTNG_DT ,
                  POSTNG_DT ,
                  TRANS_DT ,
                  TRANS_AMT ,
                  MVMT_AMT ,
                  TRANS_AMT_USD ,
                  MVMT_AMT_USD ,
                  AUTH_STS ,
                  OS_STS ,
                  PAYEE_CD ,
                  CLM_USR_CD ,
                  AMT_RETAINED_FLAG ,
                  Genius_TRANS_DT ,
                  CLM_PMT_AUTH ,
                  CLM_PMT_AUTH_DATE ,
                  CLM_PMT_AUTH_TIME ,
                  CLM_TXN_ASLOB ,
                  ClaimTransactionFXRate ,
                  ICP ,
                  ICPFlag ,
                  policycode ,
                  loaded_by_sub_query ,
                  clm100_class ,
                  riskgp ,
                  transaction_date ,
                  source_key ,
                  reporting_currency_code_1 ,
                  reporting_currency_code_2 ,
                  reporting_currency_rate_1 ,
                  reporting_currency_rate_2
                )
                SELECT  CLM_CD ,
                        SEC_CD ,
                        CLM_TRN_HDR_CD ,
                        CLM_TRN_AMT_CD ,
                        LTRIM(RTRIM(UPPER(DIRECT_PLCY_CD))) AS DIRECT_PLCY_CD ,
                        DIRECT_SECT_CD ,
                        DIRECT_SECT_DTL_CD ,
                        DIRECT_COV_CD ,
                        RI_PLCY_CD ,
                        RI_SECT_CD ,
                        RI_ATTCH_SQ ,
                        ORIG_CURR ,
                        OUTSNG_PAYMNT ,
                        OUTSNG_TYP ,
                        FGU_AMT ,
                        CLM_MVMT_TYP2 ,
                        STAT_HDR_SQ ,
                        STAT_SEC_SQ ,
                        PAYMNT_DT ,
                        ENTRY_DT ,
                        CLM_DT_PIAD_FROM ,
                        CLM_DT_PAID_TO ,
                        RPTNG_DT ,
                        POSTNG_DT ,
                        TRANS_DT ,
                        TRANS_AMT ,
                        MVMT_AMT ,
                        TRANS_AMT_USD ,
                        MVMT_AMT_USD ,
                        AUTH_STS ,
                        OS_STS ,
                        LTRIM(RTRIM(UPPER(PAYEE_CD))) AS PAYEE_CD ,
                        CLM_USR_CD ,
                        AMT_RETAINED_FLAG ,
                        Genius_TRANS_DT ,
                        CLM_PMT_AUTH ,
                        CLM_PMT_AUTH_DATE ,
                        CLM_PMT_AUTH_TIME ,
                        CLM_TXN_ASLOB ,
                        ClaimTransactionFXRate ,
                        ICP ,
                        ICPFlag ,
                        policycode ,
                        loaded_by_sub_query ,
                        clm100_class ,
                        riskgp ,
                        transaction_date ,
                        @source_key ,
                        reporting_currency_code_1 ,
                        reporting_currency_code_2 ,
                        reporting_currency_rate_1 ,
                        reporting_currency_rate_2
                FROM    ( SELECT DISTINCT
                                    CASE WHEN ci.loss = ' '
                                         THEN CONVERT(VARCHAR(50), LTRIM(RTRIM(c.claim)))
                                              + '-'
                                              + CONVERT(VARCHAR(10), LTRIM(RTRIM(ci.clmant)))
                                              + '-' + 'X' + '-' + 'X'
                                         WHEN ci.loss2 = ' '
                                         THEN CONVERT(VARCHAR(50), LTRIM(RTRIM(c.claim)))
                                              + '-'
                                              + CONVERT(VARCHAR(10), LTRIM(RTRIM(ci.clmant)))
                                              + '-'
                                              + CONVERT(VARCHAR(10), LTRIM(RTRIM(ci.loss)))
                                              + '-' + 'X'
                                         ELSE CONVERT(VARCHAR(50), LTRIM(RTRIM(c.claim)))
                                              + '-'
                                              + CONVERT(VARCHAR(10), LTRIM(RTRIM(ci.clmant)))
                                              + '-'
                                              + CONVERT(VARCHAR(10), LTRIM(RTRIM(ci.loss)))
                                              + '-'
                                              + CONVERT(VARCHAR(10), LTRIM(RTRIM(ci.loss2)))
                                    END AS CLM_CD ,
                                    CASE WHEN ci.loss = ' '
                                         THEN CONVERT(VARCHAR(50), LTRIM(RTRIM(c.claim)))
                                              + '-'
                                              + CONVERT(VARCHAR(10), LTRIM(RTRIM(ci.clmant)))
                                              + '-' + 'X' + '-' + 'X' + '-'
                                              + CONVERT(VARCHAR(10), LTRIM(RTRIM(ci.clitem)))
                                         WHEN ci.loss2 = ' '
                                         THEN CONVERT(VARCHAR(50), LTRIM(RTRIM(c.claim)))
                                              + '-'
                                              + CONVERT(VARCHAR(10), LTRIM(RTRIM(ci.clmant)))
                                              + '-'
                                              + CONVERT(VARCHAR(10), LTRIM(RTRIM(ci.loss)))
                                              + '-' + 'X' + '-'
                                              + CONVERT(VARCHAR(10), LTRIM(RTRIM(ci.clitem)))
                                         ELSE CONVERT(VARCHAR(50), LTRIM(RTRIM(c.claim)))
                                              + '-'
                                              + CONVERT(VARCHAR(10), LTRIM(RTRIM(ci.clmant)))
                                              + '-'
                                              + CONVERT(VARCHAR(10), LTRIM(RTRIM(ci.loss)))
                                              + '-'
                                              + CONVERT(VARCHAR(10), LTRIM(RTRIM(ci.loss2)))
                                              + '-'
                                              + CONVERT(VARCHAR(10), LTRIM(RTRIM(ci.clitem)))
                                    END AS SEC_CD ,
                                    LTRIM(RTRIM(cl3.claim)) + '-' + 'P' + '-'
                                    + LTRIM(RTRIM(CONVERT(VARCHAR(10), cl3.clmant)))
                                    + '-'
                                    + LTRIM(RTRIM(CONVERT(VARCHAR(10), cl3.clitem)))
                                    + '-' + LTRIM(RTRIM(cl3.cpc_cd)) + '-'
                                    + LTRIM(RTRIM(cl3.trnty1)) + '-'
                                    + LTRIM(RTRIM(cl3.branch)) + '-'
                                    + LTRIM(RTRIM(cl3.docno)) AS CLM_TRN_HDR_CD ,
                                    '1' AS CLM_TRN_AMT_CD ,
                                    c.policy + '_'
                                    + CAST(c.rencnt AS VARCHAR(3)) AS DIRECT_PLCY_CD ,
                                    c.policy + '_'
                                    + CAST(c.rencnt AS VARCHAR(3)) + '_'
                                    + CAST(c.class AS VARCHAR(5)) AS DIRECT_SECT_CD ,
                                    c.policy + '_'
                                    + CAST(c.rencnt AS VARCHAR(3)) + '_'
                                    + ISNULL(CAST(c.class AS VARCHAR(5)), 0)
                                    + '_'
                                    + ISNULL(CAST(c.riskgp AS VARCHAR(5)), 0)
                                    --+ '_' + ISNULL(cur.CurrencyCode, 'Uncoded')
                                    + '_'
                                    + ISNULL(CAST(c.riskno AS VARCHAR(5)), 0) AS DIRECT_SECT_DTL_CD ,
                                    c.policy + '_'
                                    + CAST(c.rencnt AS VARCHAR(2)) + '_'
                                    + ISNULL(CAST(c.class AS VARCHAR(5)), 0)
                                    + '_'
                                    + ISNULL(CAST(c.riskgp AS VARCHAR(5)), 0)
                                    --+ '_' + ISNULL(cur.CurrencyCode, 'Uncoded')
                                    + '_'
                                    + ISNULL(CAST(c.riskno AS VARCHAR(5)), 0)
                                    + '_'
                                    + ISNULL(CAST(ci.itemno AS VARCHAR(5)), 0) AS DIRECT_COV_CD ,
                                    '-9999' AS RI_PLCY_CD ,
                                    '-9999' AS RI_SECT_CD ,
                                    '-9999' AS RI_ATTCH_SQ ,
                                    cur.CurrencyCode AS ORIG_CURR ,
                                    '1' AS OUTSNG_PAYMNT ,
                                    '-9999' AS OUTSNG_TYP ,
                                    '-9999' AS FGU_AMT ,
                                    ISNULL(mvt.MovementTypeCode, '-9999') AS CLM_MVMT_TYP2 ,
                                    LTRIM(RTRIM(cl3.claim)) + '-' + 'P' + '-'
                                    + LTRIM(RTRIM(CONVERT(VARCHAR(10), cl3.clmant)))
                                    + '-'
                                    + LTRIM(RTRIM(CONVERT(VARCHAR(10), cl3.clitem)))
                                    + '-' + LTRIM(RTRIM(cl3.cpc_cd)) + '-'
                                    + LTRIM(RTRIM(cl3.trnty1)) + '-'
                                    + LTRIM(RTRIM(cl3.branch)) + '-'
                                    + LTRIM(RTRIM(cl3.docno)) AS STAT_HDR_SQ ,
                                    '1' AS STAT_SEC_SQ ,
                                    SUBSTRING(CONVERT (VARCHAR(40), ISNULL(cl3.trndat,
                                                              cl3.entdat), 112),
                                              1, 4) + 'M'
                                    + SUBSTRING(CONVERT (VARCHAR(40), ISNULL(cl3.trndat,
                                                              cl3.entdat), 112),
                                                5, 2) + 'D'
                                    + SUBSTRING(CONVERT (VARCHAR(40), ISNULL(cl3.trndat,
                                                              cl3.entdat), 112),
                                                7, 2) AS PAYMNT_DT ,
                                    SUBSTRING(CONVERT (VARCHAR(40), cl3.entdat, 112),
                                              1, 4) + 'M'
                                    + SUBSTRING(CONVERT (VARCHAR(40), cl3.entdat, 112),
                                                5, 2) + 'D'
                                    + SUBSTRING(CONVERT (VARCHAR(40), cl3.entdat, 112),
                                                7, 2) AS ENTRY_DT ,
                                    SUBSTRING(CONVERT (VARCHAR(40), ISNULL(cl3.trndat,
                                                              cl3.entdat), 112),
                                              1, 4) + 'M'
                                    + SUBSTRING(CONVERT (VARCHAR(40), ISNULL(cl3.trndat,
                                                              cl3.entdat), 112),
                                                5, 2) + 'D'
                                    + SUBSTRING(CONVERT (VARCHAR(40), ISNULL(cl3.trndat,
                                                              cl3.entdat), 112),
                                                7, 2) AS CLM_DT_PIAD_FROM ,
                                    SUBSTRING(CONVERT (VARCHAR(40), ISNULL(cl3.trndat,
                                                              cl3.entdat), 112),
                                              1, 4) + 'M'
                                    + SUBSTRING(CONVERT (VARCHAR(40), ISNULL(cl3.trndat,
                                                              cl3.entdat), 112),
                                                5, 2) + 'D'
                                    + SUBSTRING(CONVERT (VARCHAR(40), ISNULL(cl3.trndat,
                                                              cl3.entdat), 112),
                                                7, 2) AS CLM_DT_PAID_TO ,
                                    SUBSTRING(CONVERT (VARCHAR(40), ISNULL(cl3.trndat,
                                                              cl3.entdat), 112),
                                              1, 4) + 'M'
                                    + SUBSTRING(CONVERT (VARCHAR(40), ISNULL(cl3.trndat,
                                                              cl3.entdat), 112),
                                                5, 2) + 'D'
                                    + SUBSTRING(CONVERT (VARCHAR(40), ISNULL(cl3.trndat,
                                                              cl3.entdat), 112),
                                                7, 2) AS RPTNG_DT ,
                                    SUBSTRING(CONVERT (VARCHAR(40), cl3.entdat, 112),
                                              1, 4) + 'M'
                                    + SUBSTRING(CONVERT (VARCHAR(40), cl3.entdat, 112),
                                                5, 2) + 'D'
                                    + SUBSTRING(CONVERT (VARCHAR(40), cl3.entdat, 112),
                                                7, 2) AS POSTNG_DT ,
                                    CONVERT (VARCHAR(40), ISNULL(cl3.trndat,
                                                              cl3.entdat), 101) AS TRANS_DT ,
                                    cl3.net_d AS TRANS_AMT ,
                                    '0' AS MVMT_AMT ,
                                    cl3.netl_d * ISNULL(ex.ExchangeRate, 0.00) AS TRANS_AMT_USD ,
                                    '0' AS MVMT_AMT_USD ,
                                    CASE WHEN releas = '0' THEN '0'
                                         WHEN releas = '1' THEN '1'
                                    END AS AUTH_STS ,
                                    '-9999' AS OS_STS ,
                                    ISNULL('PHK' + cl5.docno + cl5.trnty1
                                           + ISNULL(LTRIM(RTRIM(CONVERT(VARCHAR(40), cl5.trndat, 112))),
                                                    '') + cl5.dept,
                                           'PHK'
                                           + CONVERT(VARCHAR(50), LTRIM(RTRIM(ci.claim)))
                                           + CONVERT(VARCHAR(10), LTRIM(RTRIM(ci.clmant)))) AS PAYEE_CD ,
                                    LTRIM(RTRIM(ISNULL(u.login_id, '-9999'))) AS CLM_USR_CD ,
                                    '0' AS AMT_RETAINED_FLAG ,
                                    SUBSTRING(CONVERT (VARCHAR(40), ISNULL(cl3.trndat,
                                                              cl3.entdat), 112),
                                              1, 4) + 'M'
                                    + SUBSTRING(CONVERT (VARCHAR(40), ISNULL(cl3.trndat,
                                                              cl3.entdat), 112),
                                                5, 2) AS Genius_TRANS_DT ,
									--CASE WHEN cL3.relid = ' ' THEN   ISNULL(u.login_id, '-9999')
                                   -- ELSE ISNULL(u1.login_id, '-9999') END  AS CLM_PMT_AUTH ,
                                    LTRIM(RTRIM(ISNULL(u1.login_id, u.login_id))) AS CLM_PMT_AUTH ,
                                    '01/01/1900' AS CLM_PMT_AUTH_DATE ,
                                    '00:00:00' AS CLM_PMT_AUTH_TIME ,
                                    '0' AS CLM_TXN_ASLOB ,
                                    ISNULL(ex1.ExchangeRate, 0.00) AS ClaimTransactionFXRate ,
                                    CASE WHEN c.comdat < '2015-04-01' THEN 0
                                         ELSE 0.85
                                    END AS ICP ,
                                    '-9999' AS ICPFlag ,
                                    c.policy + '_'
                                    + CAST(c.rencnt AS VARCHAR(4)) AS policycode ,
                                    1 AS loaded_by_sub_query ,
                                    c.class AS clm100_class ,
                                    c.riskgp ,
                                    d.sql_date AS transaction_date ,
                                    'HKD' AS reporting_currency_code_1 ,
                                    NULL AS reporting_currency_code_2 ,
                                    ( CASE WHEN ISNULL(net_d, 0) = 0 THEN 0
                                           ELSE ISNULL(netl_d, 0) / net_d
                                      END ) AS reporting_currency_rate_1 ,
                                    NULL AS reporting_currency_rate_2
                          FROM      AW_SRC.premium_hongkong.clm100 c
                                    JOIN AW_SRC.premium_hongkong.clm120 ci ON c.claim = ci.claim
                                    LEFT JOIN AW_SRC.premium_hongkong.uwm130 risk ON c.policy = risk.policy
                                                              AND c.endcnt = risk.endcnt
                                                              AND c.riskgp = risk.riskgp
                                                              AND c.riskno = risk.riskno
                                                              AND ci.itemno = risk.itemno
                                    LEFT JOIN #CLMENTRY Claim_Entry ON c.claim = Claim_Entry.claim
                                    JOIN AW_SRC.premium_hongkong.clm130 cl3 ON ci.claim = cl3.claim
                                                              AND ci.clmant = cl3.clmant
                                                              AND ci.clitem = cl3.clitem
                                    LEFT JOIN ( SELECT  docno ,
                                                        trndat ,
                                                        trnty1 ,
                                                        relid ,
                                                        dept ,
                                                        syid ,
                                                        branch
                                                FROM    AW_SRC.premium_hongkong.Clm200
                                              ) cl5 ON cl3.docno = cl5.docno
                                                       AND cl3.syid = cl5.syid
                                                       AND cl3.trnty1 = cl5.trnty1
                                                       AND cl3.branch = cl5.branch
                                    LEFT JOIN DM_DataStandard.premium.ClaimStatusMap stmap ON Claim_Entry.clstat = stmap.PremiumClaimStatusCode
                                    LEFT JOIN DM_DataStandard.premium.MovementTypeMap mvt ON cl3.cpc_cd = mvt.PremiumMovementTypeCode
                                    LEFT JOIN DM_DataStandard.premium.CurrencyMap cur ON cl3.curcod = cur.PremiumCurrencyCode
                                    LEFT JOIN ETL.dbo.day d ON ISNULL(cl3.trndat,
                                                              cl3.entdat) = d.sql_date
                                    LEFT JOIN EDW_PREPROD.dbo.LOOKUP_GENIUS_CURRENCYRATES ex ON d.accounting_period_code = ex.JoinMonth
                                                              AND ex.CurrencyCode = 'HKD'
                                    LEFT JOIN EDW_PREPROD.dbo.LOOKUP_GENIUS_CURRENCYRATES ex1 ON d.accounting_period_code = ex1.JoinMonth
                                                              AND ex1.CurrencyCode = cur.CurrencyCode COLLATE Latin1_General_CI_AI
                                    LEFT JOIN DM_DataStandard.premium.LoginUserMap u ON cl3.entid = u.premium_user_id
                                    LEFT JOIN DM_DataStandard.premium.LoginUserMap u1 ON cl5.relid = u1.premium_user_id
                          WHERE     ( cl3.netl_d * ISNULL(ex.ExchangeRate,
                                                          0.00)
                                      / ex1.ExchangeRate ) != 0
                                    AND ISNULL(risk.deleted_flag, 0) != 1
                                    AND c.policy NOT IN (
                                    SELECT  policy
                                    FROM    AW_SRC.premium_hongkong.excluded_policies )
                                    AND cl3.trndat IS NOT NULL
                                    AND ( cl3.trndat >= '2015-04-01'
                                          OR Claim_Entry.clstat IN ( 'O', 'R' )
                                        )
                        ) AS a;

        SET @vn_rows_processed_temp = @vn_rows_processed_temp + ROWCOUNT_BIG();      

---- Bank charges -----


        INSERT  INTO dbo.STG_CLM_TDS_Claims_premium
                ( CLM_CD ,
                  SEC_CD ,
                  CLM_TRN_HDR_CD ,
                  CLM_TRN_AMT_CD ,
                  DIRECT_PLCY_CD ,
                  DIRECT_SECT_CD ,
                  DIRECT_SECT_DTL_CD ,
                  DIRECT_COV_CD ,
                  RI_PLCY_CD ,
                  RI_SECT_CD ,
                  RI_ATTCH_SQ ,
                  ORIG_CURR ,
                  OUTSNG_PAYMNT ,
                  OUTSNG_TYP ,
                  FGU_AMT ,
                  CLM_MVMT_TYP2 ,
                  STAT_HDR_SQ ,
                  STAT_SEC_SQ ,
                  PAYMNT_DT ,
                  ENTRY_DT ,
                  CLM_DT_PIAD_FROM ,
                  CLM_DT_PAID_TO ,
                  RPTNG_DT ,
                  POSTNG_DT ,
                  TRANS_DT ,
                  TRANS_AMT ,
                  MVMT_AMT ,
                  TRANS_AMT_USD ,
                  MVMT_AMT_USD ,
                  AUTH_STS ,
                  OS_STS ,
                  PAYEE_CD ,
                  CLM_USR_CD ,
                  AMT_RETAINED_FLAG ,
                  Genius_TRANS_DT ,
                  CLM_PMT_AUTH ,
                  CLM_PMT_AUTH_DATE ,
                  CLM_PMT_AUTH_TIME ,
                  CLM_TXN_ASLOB ,
                  ClaimTransactionFXRate ,
                  ICP ,
                  ICPFlag ,
                  policycode ,
                  loaded_by_sub_query ,
                  clm100_class ,
                  riskgp ,
                  transaction_date ,
                  source_key ,
                  reporting_currency_code_1 ,
                  reporting_currency_code_2 ,
                  reporting_currency_rate_1 ,
                  reporting_currency_rate_2
                )
                SELECT  CLM_CD ,
                        SEC_CD ,
                        CLM_TRN_HDR_CD ,
                        CLM_TRN_AMT_CD ,
                        LTRIM(RTRIM(UPPER(DIRECT_PLCY_CD))) AS DIRECT_PLCY_CD ,
                        DIRECT_SECT_CD ,
                        DIRECT_SECT_DTL_CD ,
                        DIRECT_COV_CD ,
                        RI_PLCY_CD ,
                        RI_SECT_CD ,
                        RI_ATTCH_SQ ,
                        ORIG_CURR ,
                        OUTSNG_PAYMNT ,
                        OUTSNG_TYP ,
                        FGU_AMT ,
                        CLM_MVMT_TYP2 ,
                        STAT_HDR_SQ ,
                        STAT_SEC_SQ ,
                        PAYMNT_DT ,
                        ENTRY_DT ,
                        CLM_DT_PIAD_FROM ,
                        CLM_DT_PAID_TO ,
                        RPTNG_DT ,
                        POSTNG_DT ,
                        TRANS_DT ,
                        TRANS_AMT ,
                        MVMT_AMT ,
                        TRANS_AMT_USD ,
                        MVMT_AMT_USD ,
                        AUTH_STS ,
                        OS_STS ,
                        LTRIM(RTRIM(UPPER(PAYEE_CD))) AS PAYEE_CD ,
                        CLM_USR_CD ,
                        AMT_RETAINED_FLAG ,
                        Genius_TRANS_DT ,
                        CLM_PMT_AUTH ,
                        CLM_PMT_AUTH_DATE ,
                        CLM_PMT_AUTH_TIME ,
                        CLM_TXN_ASLOB ,
                        ClaimTransactionFXRate ,
                        ICP ,
                        ICPFlag ,
                        policycode ,
                        loaded_by_sub_query ,
                        clm100_class ,
                        riskgp ,
                        transaction_date ,
                        @source_key ,
                        reporting_currency_code_1 ,
                        reporting_currency_code_2 ,
                        reporting_currency_rate_1 ,
                        reporting_currency_rate_2
                FROM    ( SELECT DISTINCT
                                    CASE WHEN ci.loss = ' '
                                         THEN CONVERT(VARCHAR(50), LTRIM(RTRIM(c.claim)))
                                              + '-'
                                              + CONVERT(VARCHAR(10), LTRIM(RTRIM(ci.clmant)))
                                              + '-' + 'X' + '-' + 'X'
                                         WHEN ci.loss2 = ' '
                                         THEN CONVERT(VARCHAR(50), LTRIM(RTRIM(c.claim)))
                                              + '-'
                                              + CONVERT(VARCHAR(10), LTRIM(RTRIM(ci.clmant)))
                                              + '-'
                                              + CONVERT(VARCHAR(10), LTRIM(RTRIM(ci.loss)))
                                              + '-' + 'X'
                                         ELSE CONVERT(VARCHAR(50), LTRIM(RTRIM(c.claim)))
                                              + '-'
                                              + CONVERT(VARCHAR(10), LTRIM(RTRIM(ci.clmant)))
                                              + '-'
                                              + CONVERT(VARCHAR(10), LTRIM(RTRIM(ci.loss)))
                                              + '-'
                                              + CONVERT(VARCHAR(10), LTRIM(RTRIM(ci.loss2)))
                                    END AS CLM_CD ,
                                    CASE WHEN ci.loss = ' '
                                         THEN CONVERT(VARCHAR(50), LTRIM(RTRIM(c.claim)))
                                              + '-'
                                              + CONVERT(VARCHAR(10), LTRIM(RTRIM(ci.clmant)))
                                              + '-' + 'X' + '-' + 'X' + '-'
                                              + CONVERT(VARCHAR(10), LTRIM(RTRIM(ci.clitem)))
                                         WHEN ci.loss2 = ' '
                                         THEN CONVERT(VARCHAR(50), LTRIM(RTRIM(c.claim)))
                                              + '-'
                                              + CONVERT(VARCHAR(10), LTRIM(RTRIM(ci.clmant)))
                                              + '-'
                                              + CONVERT(VARCHAR(10), LTRIM(RTRIM(ci.loss)))
                                              + '-' + 'X' + '-'
                                              + CONVERT(VARCHAR(10), LTRIM(RTRIM(ci.clitem)))
                                         ELSE CONVERT(VARCHAR(50), LTRIM(RTRIM(c.claim)))
                                              + '-'
                                              + CONVERT(VARCHAR(10), LTRIM(RTRIM(ci.clmant)))
                                              + '-'
                                              + CONVERT(VARCHAR(10), LTRIM(RTRIM(ci.loss)))
                                              + '-'
                                              + CONVERT(VARCHAR(10), LTRIM(RTRIM(ci.loss2)))
                                              + '-'
                                              + CONVERT(VARCHAR(10), LTRIM(RTRIM(ci.clitem)))
                                    END AS SEC_CD ,
                                    LTRIM(RTRIM(cl3.claim)) + '-' + 'B' + '-'
                                    + LTRIM(RTRIM(CONVERT(VARCHAR(10), cl3.clmant)))
                                    + '-'
                                    + LTRIM(RTRIM(CONVERT(VARCHAR(10), cl3.clitem)))
                                    + '-' + LTRIM(RTRIM(cl3.cpc_cd)) + '-'
                                    + LTRIM(RTRIM(cl3.trnty1)) + '-'
                                    + LTRIM(RTRIM(cl3.branch)) + '-'
                                    + LTRIM(RTRIM(cl3.docno)) AS CLM_TRN_HDR_CD ,
                                    '1' AS CLM_TRN_AMT_CD ,
                                    c.policy + '_'
                                    + CAST(c.rencnt AS VARCHAR(3)) AS DIRECT_PLCY_CD ,
                                    c.policy + '_'
                                    + CAST(c.rencnt AS VARCHAR(3)) + '_'
                                    + CAST(c.class AS VARCHAR(5)) AS DIRECT_SECT_CD ,
                                    c.policy + '_'
                                    + CAST(c.rencnt AS VARCHAR(3)) + '_'
                                    + ISNULL(CAST(c.class AS VARCHAR(5)), 0)
                                    + '_'
                                    + ISNULL(CAST(c.riskgp AS VARCHAR(5)), 0)
                                    --+ '_' + ISNULL(cur.CurrencyCode, 'Uncoded')
                                    + '_'
                                    + ISNULL(CAST(c.riskno AS VARCHAR(5)), 0) AS DIRECT_SECT_DTL_CD ,
                                    c.policy + '_'
                                    + CAST(c.rencnt AS VARCHAR(2)) + '_'
                                    + ISNULL(CAST(c.class AS VARCHAR(5)), 0)
                                    + '_'
                                    + ISNULL(CAST(c.riskgp AS VARCHAR(5)), 0)
                                    --+ '_' + ISNULL(cur.CurrencyCode, 'Uncoded')
                                    + '_'
                                    + ISNULL(CAST(c.riskno AS VARCHAR(5)), 0)
                                    + '_'
                                    + ISNULL(CAST(ci.itemno AS VARCHAR(5)), 0) AS DIRECT_COV_CD ,
                                    '-9999' AS RI_PLCY_CD ,
                                    '-9999' AS RI_SECT_CD ,
                                    '-9999' AS RI_ATTCH_SQ ,
                                    cur.CurrencyCode AS ORIG_CURR ,
                                    '1' AS OUTSNG_PAYMNT ,
                                    '-9999' AS OUTSNG_TYP ,
                                    '-9999' AS FGU_AMT ,
                                    'BAN' AS CLM_MVMT_TYP2 ,
                                    LTRIM(RTRIM(cl3.claim)) + '-' + 'P' + '-'
                                    + LTRIM(RTRIM(CONVERT(VARCHAR(10), cl3.clmant)))
                                    + '-'
                                    + LTRIM(RTRIM(CONVERT(VARCHAR(10), cl3.clitem)))
                                    + '-' + LTRIM(RTRIM(cl3.cpc_cd)) + '-'
                                    + LTRIM(RTRIM(cl3.trnty1)) + '-'
                                    + LTRIM(RTRIM(cl3.branch)) + '-'
                                    + LTRIM(RTRIM(cl3.docno)) AS STAT_HDR_SQ ,
                                    '1' AS STAT_SEC_SQ ,
                                    SUBSTRING(CONVERT (VARCHAR(40), ISNULL(cl3.trndat,
                                                              cl3.entdat), 112),
                                              1, 4) + 'M'
                                    + SUBSTRING(CONVERT (VARCHAR(40), ISNULL(cl3.trndat,
                                                              cl3.entdat), 112),
                                                5, 2) + 'D'
                                    + SUBSTRING(CONVERT (VARCHAR(40), ISNULL(cl3.trndat,
                                                              cl3.entdat), 112),
                                                7, 2) AS PAYMNT_DT ,
                                    SUBSTRING(CONVERT (VARCHAR(40), cl3.entdat, 112),
                                              1, 4) + 'M'
                                    + SUBSTRING(CONVERT (VARCHAR(40), cl3.entdat, 112),
                                                5, 2) + 'D'
                                    + SUBSTRING(CONVERT (VARCHAR(40), cl3.entdat, 112),
                                                7, 2) AS ENTRY_DT ,
                                    SUBSTRING(CONVERT (VARCHAR(40), ISNULL(cl3.trndat,
                                                              cl3.entdat), 112),
                                              1, 4) + 'M'
                                    + SUBSTRING(CONVERT (VARCHAR(40), ISNULL(cl3.trndat,
                                                              cl3.entdat), 112),
                                                5, 2) + 'D'
                                    + SUBSTRING(CONVERT (VARCHAR(40), ISNULL(cl3.trndat,
                                                              cl3.entdat), 112),
                                                7, 2) AS CLM_DT_PIAD_FROM ,
                                    SUBSTRING(CONVERT (VARCHAR(40), ISNULL(cl3.trndat,
                                                              cl3.entdat), 112),
                                              1, 4) + 'M'
                                    + SUBSTRING(CONVERT (VARCHAR(40), ISNULL(cl3.trndat,
                                                              cl3.entdat), 112),
                                                5, 2) + 'D'
                                    + SUBSTRING(CONVERT (VARCHAR(40), ISNULL(cl3.trndat,
                                                              cl3.entdat), 112),
                                                7, 2) AS CLM_DT_PAID_TO ,
                                    SUBSTRING(CONVERT (VARCHAR(40), ISNULL(cl3.trndat,
                                                              cl3.entdat), 112),
                                              1, 4) + 'M'
                                    + SUBSTRING(CONVERT (VARCHAR(40), ISNULL(cl3.trndat,
                                                              cl3.entdat), 112),
                                                5, 2) + 'D'
                                    + SUBSTRING(CONVERT (VARCHAR(40), ISNULL(cl3.trndat,
                                                              cl3.entdat), 112),
                                                7, 2) AS RPTNG_DT ,
                                    SUBSTRING(CONVERT (VARCHAR(40), cl3.entdat, 112),
                                              1, 4) + 'M'
                                    + SUBSTRING(CONVERT (VARCHAR(40), cl3.entdat, 112),
                                                5, 2) + 'D'
                                    + SUBSTRING(CONVERT (VARCHAR(40), cl3.entdat, 112),
                                                7, 2) AS POSTNG_DT ,
                                    CONVERT (VARCHAR(40), ISNULL(cl3.trndat,
                                                              cl3.entdat), 101) AS TRANS_DT ,
                                    cl3.bamt AS TRANS_AMT ,
                                    '0' AS MVMT_AMT ,
                                    cl3.bamtl * ISNULL(ex.ExchangeRate, 0.00) AS TRANS_AMT_USD ,
                                    '0' AS MVMT_AMT_USD ,
                                    CASE WHEN releas = '0' THEN '0'
                                         WHEN releas = '1' THEN '1'
                                    END AS AUTH_STS ,
                                    '-9999' AS OS_STS ,
                                    ISNULL('PHK' + cl5.docno + cl5.trnty1
                                           + ISNULL(LTRIM(RTRIM(CONVERT(VARCHAR(40), cl5.trndat, 112))),
                                                    '') + cl5.dept,
                                           'PHK'
                                           + CONVERT(VARCHAR(50), LTRIM(RTRIM(ci.claim)))
                                           + CONVERT(VARCHAR(10), LTRIM(RTRIM(ci.clmant)))) AS PAYEE_CD ,
                                    LTRIM(RTRIM(ISNULL(u.login_id, '-9999'))) AS CLM_USR_CD ,
                                    '0' AS AMT_RETAINED_FLAG ,
                                    SUBSTRING(CONVERT (VARCHAR(40), ISNULL(cl3.trndat,
                                                              cl3.entdat), 112),
                                              1, 4) + 'M'
                                    + SUBSTRING(CONVERT (VARCHAR(40), ISNULL(cl3.trndat,
                                                              cl3.entdat), 112),
                                                5, 2) AS Genius_TRANS_DT ,
									--CASE WHEN cL3.relid = ' ' THEN   ISNULL(u.login_id, '-9999')
                                   -- ELSE ISNULL(u1.login_id, '-9999') END  AS CLM_PMT_AUTH ,
                                    LTRIM(RTRIM(ISNULL(u1.login_id, u.login_id))) AS CLM_PMT_AUTH ,
                                    '01/01/1900' AS CLM_PMT_AUTH_DATE ,
                                    '00:00:00' AS CLM_PMT_AUTH_TIME ,
                                    '0' AS CLM_TXN_ASLOB ,
                                    ISNULL(ex1.ExchangeRate, 0.00) AS ClaimTransactionFXRate ,
                                    CASE WHEN c.comdat < '2015-04-01' THEN 0
                                         ELSE 0.85
                                    END AS ICP ,
                                    '-9999' AS ICPFlag ,
                                    c.policy + '_'
                                    + CAST(c.rencnt AS VARCHAR(4)) AS policycode ,
                                    1 AS loaded_by_sub_query ,
                                    c.class AS clm100_class ,
                                    c.riskgp ,
                                    d.sql_date AS transaction_date ,
                                    'HKD' AS reporting_currency_code_1 ,
                                    NULL AS reporting_currency_code_2 ,
                                    ( CASE WHEN ISNULL(net_d, 0) = 0 THEN 0
                                           ELSE ISNULL(netl_d, 0) / net_d
                                      END ) AS reporting_currency_rate_1 ,
                                    NULL AS reporting_currency_rate_2
                          FROM      AW_SRC.premium_hongkong.clm100 c
                                    JOIN AW_SRC.premium_hongkong.clm120 ci ON c.claim = ci.claim
                                    LEFT JOIN AW_SRC.premium_hongkong.uwm130 risk ON c.policy = risk.policy
                                                              AND c.endcnt = risk.endcnt
                                                              AND c.riskgp = risk.riskgp
                                                              AND c.riskno = risk.riskno
                                                              AND ci.itemno = risk.itemno
                                    LEFT JOIN #CLMENTRY Claim_Entry ON c.claim = Claim_Entry.claim
                                    JOIN AW_SRC.premium_hongkong.clm130 cl3 ON ci.claim = cl3.claim
                                                              AND ci.clmant = cl3.clmant
                                                              AND ci.clitem = cl3.clitem
                                    LEFT JOIN ( SELECT  docno ,
                                                        trndat ,
                                                        trnty1 ,
                                                        relid ,
                                                        dept ,
                                                        syid ,
                                                        branch
                                                FROM    AW_SRC.premium_hongkong.Clm200
                                              ) cl5 ON cl3.docno = cl5.docno
                                                       AND cl3.syid = cl5.syid
                                                       AND cl3.trnty1 = cl5.trnty1
                                                       AND cl3.branch = cl5.branch
                                    LEFT JOIN DM_DataStandard.premium.ClaimStatusMap stmap ON Claim_Entry.clstat = stmap.PremiumClaimStatusCode
                                    LEFT JOIN DM_DataStandard.premium.CurrencyMap cur ON cl3.curcod = cur.PremiumCurrencyCode
                                    LEFT JOIN ETL.dbo.day d ON ISNULL(cl3.trndat,
                                                              cl3.entdat) = d.sql_date
                                    LEFT JOIN EDW_PREPROD.dbo.LOOKUP_GENIUS_CURRENCYRATES ex ON d.accounting_period_code = ex.JoinMonth
                                                              AND ex.CurrencyCode = 'HKD'
                                    LEFT JOIN EDW_PREPROD.dbo.LOOKUP_GENIUS_CURRENCYRATES ex1 ON d.accounting_period_code = ex1.JoinMonth
                                                              AND ex1.CurrencyCode = cur.CurrencyCode COLLATE Latin1_General_CI_AI
                                    LEFT JOIN DM_DataStandard.premium.LoginUserMap u ON cl3.entid = u.premium_user_id
                                    LEFT JOIN DM_DataStandard.premium.LoginUserMap u1 ON cl5.relid = u1.premium_user_id
                          WHERE     ( cl3.netl_d * ISNULL(ex.ExchangeRate,
                                                          0.00)
                                      / ex1.ExchangeRate ) != 0
                                    AND ISNULL(risk.deleted_flag, 0) != 1
                                    AND c.policy NOT IN (
                                    SELECT  policy
                                    FROM    AW_SRC.premium_hongkong.excluded_policies )
                                    AND cl3.trndat IS NOT NULL
                                    AND ( cl3.trndat >= '2015-04-01'
                                          OR Claim_Entry.clstat IN ( 'O', 'R' )
                                        )
                        ) AS a;




-- Reversal Reserves (Gross)----

        INSERT  INTO dbo.STG_CLM_TDS_Claims_premium
                ( CLM_CD ,
                  SEC_CD ,
                  CLM_TRN_HDR_CD ,
                  CLM_TRN_AMT_CD ,
                  DIRECT_PLCY_CD ,
                  DIRECT_SECT_CD ,
                  DIRECT_SECT_DTL_CD ,
                  DIRECT_COV_CD ,
                  RI_PLCY_CD ,
                  RI_SECT_CD ,
                  RI_ATTCH_SQ ,
                  ORIG_CURR ,
                  OUTSNG_PAYMNT ,
                  OUTSNG_TYP ,
                  FGU_AMT ,
                  CLM_MVMT_TYP2 ,
                  STAT_HDR_SQ ,
                  STAT_SEC_SQ ,
                  PAYMNT_DT ,
                  ENTRY_DT ,
                  CLM_DT_PIAD_FROM ,
                  CLM_DT_PAID_TO ,
                  RPTNG_DT ,
                  POSTNG_DT ,
                  TRANS_DT ,
                  TRANS_AMT ,
                  MVMT_AMT ,
                  TRANS_AMT_USD ,
                  MVMT_AMT_USD ,
                  AUTH_STS ,
                  OS_STS ,
                  PAYEE_CD ,
                  CLM_USR_CD ,
                  AMT_RETAINED_FLAG ,
                  Genius_TRANS_DT ,
                  CLM_PMT_AUTH ,
                  CLM_PMT_AUTH_DATE ,
                  CLM_PMT_AUTH_TIME ,
                  CLM_TXN_ASLOB ,
                  ClaimTransactionFXRate ,
                  ICP ,
                  ICPFlag ,
                  policycode ,
                  loaded_by_sub_query ,
                  clm100_class ,
                  riskgp ,
                  transaction_date ,
                  source_key ,
                  reporting_currency_code_1 ,
                  reporting_currency_code_2 ,
                  reporting_currency_rate_1 ,
                  reporting_currency_rate_2
                )
                SELECT  CLM_CD ,
                        SEC_CD ,
                        CLM_TRN_HDR_CD ,
                        CLM_TRN_AMT_CD ,
                        LTRIM(RTRIM(UPPER(DIRECT_PLCY_CD))) AS DIRECT_PLCY_CD ,
                        DIRECT_SECT_CD ,
                        DIRECT_SECT_DTL_CD ,
                        DIRECT_COV_CD ,
                        RI_PLCY_CD ,
                        RI_SECT_CD ,
                        RI_ATTCH_SQ ,
                        ORIG_CURR ,
                        OUTSNG_PAYMNT ,
                        OUTSNG_TYP ,
                        FGU_AMT ,
                        CLM_MVMT_TYP2 ,
                        STAT_HDR_SQ ,
                        STAT_SEC_SQ ,
                        PAYMNT_DT ,
                        ENTRY_DT ,
                        CLM_DT_PIAD_FROM ,
                        CLM_DT_PAID_TO ,
                        RPTNG_DT ,
                        POSTNG_DT ,
                        TRANS_DT ,
                        TRANS_AMT ,
                        MVMT_AMT ,
                        TRANS_AMT_USD ,
                        MVMT_AMT_USD ,
                        AUTH_STS ,
                        OS_STS ,
                        LTRIM(RTRIM(UPPER(PAYEE_CD))) AS PAYEE_CD ,
                        CLM_USR_CD ,
                        AMT_RETAINED_FLAG ,
                        Genius_TRANS_DT ,
                        CLM_PMT_AUTH ,
                        CLM_PMT_AUTH_DATE ,
                        CLM_PMT_AUTH_TIME ,
                        CLM_TXN_ASLOB ,
                        ClaimTransactionFXRate ,
                        ICP ,
                        ICPFlag ,
                        policycode ,
                        loaded_by_sub_query ,
                        clm100_class ,
                        riskgp ,
                        transaction_date ,
                        @source_key ,
                        reporting_currency_code_1 ,
                        reporting_currency_code_2 ,
                        reporting_currency_rate_1 ,
                        reporting_currency_rate_2
                FROM    ( SELECT DISTINCT
                                    CASE WHEN ci.loss = ' '
                                         THEN CONVERT(VARCHAR(50), LTRIM(RTRIM(c.claim)))
                                              + '-'
                                              + CONVERT(VARCHAR(10), LTRIM(RTRIM(ci.clmant)))
                                              + '-' + 'X' + '-' + 'X'
                                         WHEN ci.loss2 = ' '
                                         THEN CONVERT(VARCHAR(50), LTRIM(RTRIM(c.claim)))
                                              + '-'
                                              + CONVERT(VARCHAR(10), LTRIM(RTRIM(ci.clmant)))
                                              + '-'
                                              + CONVERT(VARCHAR(10), LTRIM(RTRIM(ci.loss)))
                                              + '-' + 'X'
                                         ELSE CONVERT(VARCHAR(50), LTRIM(RTRIM(c.claim)))
                                              + '-'
                                              + CONVERT(VARCHAR(10), LTRIM(RTRIM(ci.clmant)))
                                              + '-'
                                              + CONVERT(VARCHAR(10), LTRIM(RTRIM(ci.loss)))
                                              + '-'
                                              + CONVERT(VARCHAR(10), LTRIM(RTRIM(ci.loss2)))
                                    END AS CLM_CD ,
                                    CASE WHEN ci.loss = ' '
                                         THEN CONVERT(VARCHAR(50), LTRIM(RTRIM(c.claim)))
                                              + '-'
                                              + CONVERT(VARCHAR(10), LTRIM(RTRIM(ci.clmant)))
                                              + '-' + 'X' + '-' + 'X' + '-'
                                              + CONVERT(VARCHAR(10), LTRIM(RTRIM(ci.clitem)))
                                         WHEN ci.loss2 = ' '
                                         THEN CONVERT(VARCHAR(50), LTRIM(RTRIM(c.claim)))
                                              + '-'
                                              + CONVERT(VARCHAR(10), LTRIM(RTRIM(ci.clmant)))
                                              + '-'
                                              + CONVERT(VARCHAR(10), LTRIM(RTRIM(ci.loss)))
                                              + '-' + 'X' + '-'
                                              + CONVERT(VARCHAR(10), LTRIM(RTRIM(ci.clitem)))
                                         ELSE CONVERT(VARCHAR(50), LTRIM(RTRIM(c.claim)))
                                              + '-'
                                              + CONVERT(VARCHAR(10), LTRIM(RTRIM(ci.clmant)))
                                              + '-'
                                              + CONVERT(VARCHAR(10), LTRIM(RTRIM(ci.loss)))
                                              + '-'
                                              + CONVERT(VARCHAR(10), LTRIM(RTRIM(ci.loss2)))
                                              + '-'
                                              + CONVERT(VARCHAR(10), LTRIM(RTRIM(ci.clitem)))
                                    END AS SEC_CD ,
                                    LTRIM(RTRIM(cl3.claim)) + '-' + 'R' + '-'
                                    + LTRIM(RTRIM(CONVERT(VARCHAR(10), cl3.clmant)))
                                    + '-'
                                    + LTRIM(RTRIM(CONVERT(VARCHAR(10), cl3.clitem)))
                                    + '-' + LTRIM(RTRIM(cl3.cpc_cd)) + '-'
                                    + LTRIM(RTRIM(cl3.trnty1)) + '-'
                                    + LTRIM(RTRIM(cl3.branch)) + '-'
                                    + LTRIM(RTRIM(cl3.docno)) AS CLM_TRN_HDR_CD ,
                                    '1' AS CLM_TRN_AMT_CD ,
                                    c.policy + '_'
                                    + CAST(c.rencnt AS VARCHAR(3)) AS DIRECT_PLCY_CD ,
                                    c.policy + '_'
                                    + CAST(c.rencnt AS VARCHAR(3)) + '_'
                                    + CAST(c.class AS VARCHAR(5)) AS DIRECT_SECT_CD ,
                                    c.policy + '_'
                                    + CAST(c.rencnt AS VARCHAR(3)) + '_'
                                    + ISNULL(CAST(c.class AS VARCHAR(5)), 0)
                                    + '_'
                                    + ISNULL(CAST(c.riskgp AS VARCHAR(5)), 0)
                                  ---  + '_' + ISNULL(cur.CurrencyCode, 'Uncoded')
                                    + '_'
                                    + ISNULL(CAST(c.riskno AS VARCHAR(5)), 0) AS DIRECT_SECT_DTL_CD ,
                                    c.policy + '_'
                                    + CAST(c.rencnt AS VARCHAR(2)) + '_'
                                    + ISNULL(CAST(c.class AS VARCHAR(5)), 0)
                                    + '_'
                                    + ISNULL(CAST(c.riskgp AS VARCHAR(5)), 0)
                                 ---   + '_' + ISNULL(cur.CurrencyCode, 'Uncoded')
                                    + '_'
                                    + ISNULL(CAST(c.riskno AS VARCHAR(5)), 0)
                                    + '_'
                                    + ISNULL(CAST(ci.itemno AS VARCHAR(5)), 0) AS DIRECT_COV_CD ,
                                    '-9999' AS RI_PLCY_CD ,
                                    '-9999' AS RI_SECT_CD ,
                                    '-9999' AS RI_ATTCH_SQ ,
                                    cur.CurrencyCode AS ORIG_CURR , /*Changed to Reserve Currency Code*/
                                    '0' AS OUTSNG_PAYMNT ,
                                    '1' AS OUTSNG_TYP ,
                                    '-9999' AS FGU_AMT ,
                                    ISNULL(mvt.MovementTypeCode, '-9999') AS CLM_MVMT_TYP2 ,
                                    LTRIM(RTRIM(cl3.claim)) + '-' + 'R' + '-'
                                    + LTRIM(RTRIM(CONVERT(VARCHAR(10), cl3.clmant)))
                                    + '-'
                                    + LTRIM(RTRIM(CONVERT(VARCHAR(10), cl3.clitem)))
                                    + '-' + LTRIM(RTRIM(cl3.cpc_cd)) + '-'
                                    + LTRIM(RTRIM(cl3.trnty1)) + '-'
                                    + LTRIM(RTRIM(cl3.branch)) + '-'
                                    + LTRIM(RTRIM(cl3.docno)) AS STAT_HDR_SQ ,
                                    '1' AS STAT_SEC_SQ ,
                                    '1900M01D01' AS PAYMNT_DT ,
                                    SUBSTRING(CONVERT (VARCHAR(40), cl3.entdat, 112),
                                              1, 4) + 'M'
                                    + SUBSTRING(CONVERT (VARCHAR(40), cl3.entdat, 112),
                                                5, 2) + 'D'
                                    + SUBSTRING(CONVERT (VARCHAR(40), cl3.entdat, 112),
                                                7, 2) AS ENTRY_DT ,
                                    '1900M01D01' AS CLM_DT_PIAD_FROM ,
                                    '1900M01D01' AS CLM_DT_PAID_TO ,
                                    SUBSTRING(CONVERT (VARCHAR(40), ISNULL(cl3.trndat,
                                                              cl3.entdat), 112),
                                              1, 4) + 'M'
                                    + SUBSTRING(CONVERT (VARCHAR(40), ISNULL(cl3.trndat,
                                                              cl3.entdat), 112),
                                                5, 2) + 'D'
                                    + SUBSTRING(CONVERT (VARCHAR(40), ISNULL(cl3.trndat,
                                                              cl3.entdat), 112),
                                                7, 2) AS RPTNG_DT ,
                                    SUBSTRING(CONVERT (VARCHAR(40), cl3.entdat, 112),
                                              1, 4) + 'M'
                                    + SUBSTRING(CONVERT (VARCHAR(40), cl3.entdat, 112),
                                                5, 2) + 'D'
                                    + SUBSTRING(CONVERT (VARCHAR(40), cl3.entdat, 112),
                                                7, 2) AS POSTNG_DT ,
                                    CONVERT (VARCHAR(40), ISNULL(cl3.trndat,
                                                              cl3.entdat), 101) AS TRANS_DT ,
                                    '0' AS TRANS_AMT ,
                                    -1 * cl3.netr_d AS MVMT_AMT , /*changed to payment in reserve currency*/
                                    '0' AS TRANS_AMT_USD ,
                                    -1 * cl3.netl_d * ISNULL(ex.ExchangeRate,
                                                             0.00) AS MVMT_AMT_USD ,
                                    '1' AS AUTH_STS ,
                                    '1' AS OS_STS ,
                                    ISNULL('PHK' + cl5.docno + cl5.trnty1
                                           + ISNULL(LTRIM(RTRIM(CONVERT(VARCHAR(40), cl5.trndat, 112))),
                                                    '') + cl5.dept,
                                           'PHK'
                                           + CONVERT(VARCHAR(50), LTRIM(RTRIM(ci.claim)))
                                           + CONVERT(VARCHAR(10), LTRIM(RTRIM(ci.clmant)))) AS PAYEE_CD ,
                                    LTRIM(RTRIM(ISNULL(u.login_id, '-9999'))) AS CLM_USR_CD ,
                                    '0' AS AMT_RETAINED_FLAG ,
                                    SUBSTRING(CONVERT (VARCHAR(40), ISNULL(cl3.trndat,
                                                              cl3.entdat), 112),
                                              1, 4) + 'M'
                                    + SUBSTRING(CONVERT (VARCHAR(40), ISNULL(cl3.trndat,
                                                              cl3.entdat), 112),
                                                5, 2) AS Genius_TRANS_DT ,
                                    LTRIM(RTRIM(ISNULL(u.login_id, '-9999'))) AS CLM_PMT_AUTH ,
                                    '01/01/1900' AS CLM_PMT_AUTH_DATE ,
                                    '00:00:00' AS CLM_PMT_AUTH_TIME ,
                                    '0' AS CLM_TXN_ASLOB ,
                                    ISNULL(ex.ExchangeRate, 0.00) AS ClaimTransactionFXRate ,
                                    CASE WHEN c.comdat < '2015-04-01' THEN 0
                                         ELSE 0.85
                                    END AS ICP ,
                                    '-9999' AS ICPFlag ,
                                    c.policy + '_'
                                    + CAST(c.rencnt AS VARCHAR(4)) AS policycode ,
                                    2 AS loaded_by_sub_query ,
                                    c.class AS clm100_class ,
                                    c.riskgp ,
                                    d.sql_date AS transaction_date ,
                                    'HKD' AS reporting_currency_code_1 ,
                                    NULL AS reporting_currency_code_2 ,
                                    ( CASE WHEN ISNULL(net_d, 0) = 0 THEN 0
                                           ELSE ISNULL(netl_d, 0) / net_d
                                      END ) AS reporting_currency_rate_1 ,
                                    NULL AS reporting_currency_rate_2
                          FROM      AW_SRC.premium_hongkong.clm100 c
                                    JOIN AW_SRC.premium_hongkong.clm120 ci ON c.claim = ci.claim
                                    LEFT JOIN AW_SRC.premium_hongkong.uwm130 risk ON c.policy = risk.policy
                                                              AND c.endcnt = risk.endcnt
                                                              AND c.riskgp = risk.riskgp
                                                              AND c.riskno = risk.riskno
                                                              AND ci.itemno = risk.itemno
                                    LEFT JOIN #CLMENTRY Claim_Entry ON c.claim = Claim_Entry.claim
                                    JOIN AW_SRC.premium_hongkong.clm130 cl3 ON ci.claim = cl3.claim
                                                              AND ci.clmant = cl3.clmant
                                                              AND ci.clitem = cl3.clitem
                                    LEFT JOIN ( SELECT  docno ,
                                                        trndat ,
                                                        trnty1 ,
                                                        relid ,
                                                        dept ,
                                                        syid ,
                                                        branch
                                                FROM    AW_SRC.premium_hongkong.Clm200
                                              ) cl5 ON cl3.docno = cl5.docno
                                                       AND cl3.syid = cl5.syid
                                                       AND cl3.trnty1 = cl5.trnty1
                                                       AND cl3.branch = cl5.branch
                                    LEFT JOIN DM_DataStandard.premium.ClaimStatusMap stmap ON Claim_Entry.clstat = stmap.PremiumClaimStatusCode
                                    LEFT JOIN DM_DataStandard.premium.MovementTypeMap mvt ON cl3.cpc_cd = mvt.PremiumMovementTypeCode
                                    LEFT JOIN DM_DataStandard.premium.CurrencyMap cur ON c.rescur = cur.PremiumCurrencyCode
                                    LEFT JOIN ETL.dbo.day d ON ISNULL(cl3.trndat,
                                                              cl3.entdat) = d.sql_date
                                    LEFT JOIN EDW_PREPROD.dbo.LOOKUP_GENIUS_CURRENCYRATES ex ON d.accounting_period_code = ex.JoinMonth
                                                              AND ex.CurrencyCode = 'HKD'
                                    LEFT JOIN EDW_PREPROD.dbo.LOOKUP_GENIUS_CURRENCYRATES ex1 ON d.accounting_period_code = ex1.JoinMonth
                                                              AND ex1.CurrencyCode = cur.CurrencyCode COLLATE Latin1_General_CI_AI
                                    LEFT JOIN DM_DataStandard.premium.LoginUserMap u ON cl3.entid = u.premium_user_id
                                    LEFT JOIN DM_DataStandard.premium.LoginUserMap u1 ON cl5.relid = u1.premium_user_id
                          WHERE     ( cl3.netl_d * ISNULL(ex.ExchangeRate,
                                                          0.00)
                                      / ex1.ExchangeRate ) != 0
                                    AND ISNULL(risk.deleted_flag, 0) != 1
                                    AND c.policy NOT IN (
                                    SELECT  policy
                                    FROM    AW_SRC.premium_hongkong.excluded_policies )
                                    AND ( cl3.trndat >= '2015-04-01'
                                          OR Claim_Entry.clstat IN ( 'O', 'R' )
                                        )
                        ) AS a;

        SET @vn_rows_processed_temp = @vn_rows_processed_temp + ROWCOUNT_BIG();
						  			
--------------------Ceded Payments---------------------

        INSERT  INTO dbo.STG_CLM_TDS_Claims_premium
                ( CLM_CD ,
                  SEC_CD ,
                  CLM_TRN_HDR_CD ,
                  CLM_TRN_AMT_CD ,
                  DIRECT_PLCY_CD ,
                  DIRECT_SECT_CD ,
                  DIRECT_SECT_DTL_CD ,
                  DIRECT_COV_CD ,
                  RI_PLCY_CD ,
                  RI_SECT_CD ,
                  RI_ATTCH_SQ ,
                  ORIG_CURR ,
                  OUTSNG_PAYMNT ,
                  OUTSNG_TYP ,
                  FGU_AMT ,
                  CLM_MVMT_TYP2 ,
                  STAT_HDR_SQ ,
                  STAT_SEC_SQ ,
                  PAYMNT_DT ,
                  ENTRY_DT ,
                  CLM_DT_PIAD_FROM ,
                  CLM_DT_PAID_TO ,
                  RPTNG_DT ,
                  POSTNG_DT ,
                  TRANS_DT ,
                  TRANS_AMT ,
                  MVMT_AMT ,
                  TRANS_AMT_USD ,
                  MVMT_AMT_USD ,
                  AUTH_STS ,
                  OS_STS ,
                  PAYEE_CD ,
                  CLM_USR_CD ,
                  AMT_RETAINED_FLAG ,
                  Genius_TRANS_DT ,
                  CLM_PMT_AUTH ,
                  CLM_PMT_AUTH_DATE ,
                  CLM_PMT_AUTH_TIME ,
                  CLM_TXN_ASLOB ,
                  ClaimTransactionFXRate ,
                  ICP ,
                  ICPFlag ,
                  policycode ,
                  loaded_by_sub_query ,
                  clm100_class ,
                  riskgp ,
                  transaction_date ,
                  source_key ,
                  reporting_currency_code_1 ,
                  reporting_currency_code_2 ,
                  reporting_currency_rate_1 ,
                  reporting_currency_rate_2
                )
                SELECT  CLM_CD ,
                        SEC_CD ,
                        CLM_TRN_HDR_CD ,
                        CLM_TRN_AMT_CD ,
                        LTRIM(RTRIM(UPPER(DIRECT_PLCY_CD))) AS DIRECT_PLCY_CD ,
                        DIRECT_SECT_CD ,
                        DIRECT_SECT_DTL_CD ,
                        DIRECT_COV_CD ,
                        RI_PLCY_CD ,
                        RI_SECT_CD ,
                        RI_ATTCH_SQ ,
                        ORIG_CURR ,
                        OUTSNG_PAYMNT ,
                        OUTSNG_TYP ,
                        FGU_AMT ,
                        CLM_MVMT_TYP2 ,
                        STAT_HDR_SQ ,
                        STAT_SEC_SQ ,
                        PAYMNT_DT ,
                        ENTRY_DT ,
                        CLM_DT_PIAD_FROM ,
                        CLM_DT_PAID_TO ,
                        RPTNG_DT ,
                        POSTNG_DT ,
                        TRANS_DT ,
                        TRANS_AMT ,
                        MVMT_AMT ,
                        TRANS_AMT_USD ,
                        MVMT_AMT_USD ,
                        AUTH_STS ,
                        OS_STS ,
                        LTRIM(RTRIM(UPPER(PAYEE_CD))) AS PAYEE_CD ,
                        CLM_USR_CD ,
                        AMT_RETAINED_FLAG ,
                        Genius_TRANS_DT ,
                        CLM_PMT_AUTH ,
                        CLM_PMT_AUTH_DATE ,
                        CLM_PMT_AUTH_TIME ,
                        CLM_TXN_ASLOB ,
                        ClaimTransactionFXRate ,
                        ICP ,
                        ICPFlag ,
                        policycode ,
                        loaded_by_sub_query ,
                        clm100_class ,
                        riskgp ,
                        transaction_date ,
                        @source_key ,
                        reporting_currency_code_1 ,
                        reporting_currency_code_2 ,
                        reporting_currency_rate_1 ,
                        reporting_currency_rate_2
                FROM    ( SELECT DISTINCT
                                    CASE WHEN ci.loss = ' '
                                         THEN CONVERT(VARCHAR(50), LTRIM(RTRIM(c.claim)))
                                              + '-'
                                              + CONVERT(VARCHAR(10), LTRIM(RTRIM(ci.clmant)))
                                              + '-' + 'X' + '-' + 'X'
                                         WHEN ci.loss2 = ' '
                                         THEN CONVERT(VARCHAR(50), LTRIM(RTRIM(c.claim)))
                                              + '-'
                                              + CONVERT(VARCHAR(10), LTRIM(RTRIM(ci.clmant)))
                                              + '-'
                                              + CONVERT(VARCHAR(10), LTRIM(RTRIM(ci.loss)))
                                              + '-' + 'X'
                                         ELSE CONVERT(VARCHAR(50), LTRIM(RTRIM(c.claim)))
                                              + '-'
                                              + CONVERT(VARCHAR(10), LTRIM(RTRIM(ci.clmant)))
                                              + '-'
                                              + CONVERT(VARCHAR(10), LTRIM(RTRIM(ci.loss)))
                                              + '-'
                                              + CONVERT(VARCHAR(10), LTRIM(RTRIM(ci.loss2)))
                                    END AS CLM_CD ,
                                    CASE WHEN ci.loss = ' '
                                         THEN CONVERT(VARCHAR(50), LTRIM(RTRIM(c.claim)))
                                              + '-'
                                              + CONVERT(VARCHAR(10), LTRIM(RTRIM(ci.clmant)))
                                              + '-' + 'X' + '-' + 'X' + '-'
                                              + CONVERT(VARCHAR(10), LTRIM(RTRIM(ci.clitem)))
                                         WHEN ci.loss2 = ' '
                                         THEN CONVERT(VARCHAR(50), LTRIM(RTRIM(c.claim)))
                                              + '-'
                                              + CONVERT(VARCHAR(10), LTRIM(RTRIM(ci.clmant)))
                                              + '-'
                                              + CONVERT(VARCHAR(10), LTRIM(RTRIM(ci.loss)))
                                              + '-' + 'X' + '-'
                                              + CONVERT(VARCHAR(10), LTRIM(RTRIM(ci.clitem)))
                                         ELSE CONVERT(VARCHAR(50), LTRIM(RTRIM(c.claim)))
                                              + '-'
                                              + CONVERT(VARCHAR(10), LTRIM(RTRIM(ci.clmant)))
                                              + '-'
                                              + CONVERT(VARCHAR(10), LTRIM(RTRIM(ci.loss)))
                                              + '-'
                                              + CONVERT(VARCHAR(10), LTRIM(RTRIM(ci.loss2)))
                                              + '-'
                                              + CONVERT(VARCHAR(10), LTRIM(RTRIM(ci.clitem)))
                                    END AS SEC_CD ,
                                    LTRIM(RTRIM(cl3.claim)) + '-' + 'CP' + '-'
                                    + LTRIM(RTRIM(CONVERT(VARCHAR(10), cl3.clmant)))
                                    + '-'
                                    + LTRIM(RTRIM(CONVERT(VARCHAR(10), cl3.clitem)))
                                    + '-' + LTRIM(RTRIM(cl3.cpc_cd)) + '-'
                                    + LTRIM(RTRIM(cl3.orgtrn)) + '-'
                                    + LTRIM(RTRIM(cl3.rico)) + '-'
                                    + LTRIM(RTRIM(cl3.csftq)) + '-'
                                    + LTRIM(RTRIM(cl3.currec)) + '-'
                                    + LTRIM(RTRIM(cl3.trndoc)) + '-'
                                    + LTRIM(RTRIM(cl3.orgdoc)) AS CLM_TRN_HDR_CD ,
                                    '2' AS CLM_TRN_AMT_CD ,
                                    c.policy + '_'
                                    + CAST(c.rencnt AS VARCHAR(3)) AS DIRECT_PLCY_CD ,
                                    c.policy + '_'
                                    + CAST(c.rencnt AS VARCHAR(3)) + '_'
                                    + CAST(c.class AS VARCHAR(5)) AS DIRECT_SECT_CD ,
                                    c.policy + '_'
                                    + CAST(c.rencnt AS VARCHAR(3)) + '_'
                                    + ISNULL(CAST(c.class AS VARCHAR(5)), 0)
                                    + '_'
                                    + ISNULL(CAST(c.riskgp AS VARCHAR(5)), 0)
                                  ---  + '_' + ISNULL(cur.CurrencyCode, 'Uncoded')
                                    + '_'
                                    + ISNULL(CAST(c.riskno AS VARCHAR(5)), 0) AS DIRECT_SECT_DTL_CD ,
                                    c.policy + '_'
                                    + CAST(c.rencnt AS VARCHAR(2)) + '_'
                                    + ISNULL(CAST(c.class AS VARCHAR(5)), 0)
                                    + '_'
                                    + ISNULL(CAST(c.riskgp AS VARCHAR(5)), 0)
                                    --+ '_' + ISNULL(cur.CurrencyCode, 'Uncoded')
                                    + '_'
                                    + ISNULL(CAST(c.riskno AS VARCHAR(5)), 0)
                                    + '_'
                                    + ISNULL(CAST(ci.itemno AS VARCHAR(5)), 0) AS DIRECT_COV_CD ,
                                    LTRIM(RTRIM(c.policy)) + '_'
                                    + CAST(LTRIM(RTRIM(c.rencnt)) AS VARCHAR(2)) AS RI_PLCY_CD ,
                                    LTRIM(RTRIM(c.policy)) + '_'
                                    + CAST(LTRIM(RTRIM(c.rencnt)) AS VARCHAR(2))
                                    + '_'
                                    + CAST(LTRIM(RTRIM(c.class)) AS VARCHAR(5)) AS RI_SECT_CD ,
                                    '0' AS RI_ATTCH_SQ ,
                                    cur.CurrencyCode AS ORIG_CURR ,
                                    '1' AS OUTSNG_PAYMNT ,
                                    '-9999' AS OUTSNG_TYP ,
                                    '-9999' AS FGU_AMT ,
                                    ISNULL(mvt.MovementTypeCode, '-9999') AS CLM_MVMT_TYP2 ,
                                    LTRIM(RTRIM(cl3.claim)) + '-' + 'CP' + '-'
                                    + LTRIM(RTRIM(CONVERT(VARCHAR(10), cl3.clmant)))
                                    + '-'
                                    + LTRIM(RTRIM(CONVERT(VARCHAR(10), cl3.clitem)))
                                    + '-' + LTRIM(RTRIM(cl3.cpc_cd)) + '-'
                                    + LTRIM(RTRIM(cl3.orgtrn)) + '-'
                                    + LTRIM(RTRIM(cl3.rico)) + '-'
                                    + LTRIM(RTRIM(cl3.csftq)) + '-'
                                    + LTRIM(RTRIM(cl3.currec)) + '-'
                                    + LTRIM(RTRIM(cl3.trndoc)) + '-'
                                    + LTRIM(RTRIM(cl3.orgdoc)) AS STAT_HDR_SQ ,
                                    '1' AS STAT_SEC_SQ ,
                                    SUBSTRING(CONVERT (VARCHAR(40), cl3.trndat, 112),
                                              1, 4) + 'M'
                                    + SUBSTRING(CONVERT (VARCHAR(40), cl3.trndat, 112),
                                                5, 2) + 'D'
                                    + SUBSTRING(CONVERT (VARCHAR(40), cl3.trndat, 112),
                                                7, 2) AS PAYMNT_DT ,
                                    SUBSTRING(CONVERT (VARCHAR(40), cl3.entdat, 112),
                                              1, 4) + 'M'
                                    + SUBSTRING(CONVERT (VARCHAR(40), cl3.entdat, 112),
                                                5, 2) + 'D'
                                    + SUBSTRING(CONVERT (VARCHAR(40), cl3.entdat, 112),
                                                7, 2) AS ENTRY_DT ,
                                    SUBSTRING(CONVERT (VARCHAR(40), cl3.trndat, 112),
                                              1, 4) + 'M'
                                    + SUBSTRING(CONVERT (VARCHAR(40), cl3.trndat, 112),
                                                5, 2) + 'D'
                                    + SUBSTRING(CONVERT (VARCHAR(40), cl3.trndat, 112),
                                                7, 2) AS CLM_DT_PIAD_FROM ,
                                    SUBSTRING(CONVERT (VARCHAR(40), cl3.trndat, 112),
                                              1, 4) + 'M'
                                    + SUBSTRING(CONVERT (VARCHAR(40), cl3.trndat, 112),
                                                5, 2) + 'D'
                                    + SUBSTRING(CONVERT (VARCHAR(40), cl3.trndat, 112),
                                                7, 2) AS CLM_DT_PAID_TO ,
                                    SUBSTRING(CONVERT (VARCHAR(40), cl3.trndat, 112),
                                              1, 4) + 'M'
                                    + SUBSTRING(CONVERT (VARCHAR(40), cl3.trndat, 112),
                                                5, 2) + 'D'
                                    + SUBSTRING(CONVERT (VARCHAR(40), cl3.trndat, 112),
                                                7, 2) AS RPTNG_DT ,
                                    SUBSTRING(CONVERT (VARCHAR(40), cl3.entdat, 112),
                                              1, 4) + 'M'
                                    + SUBSTRING(CONVERT (VARCHAR(40), cl3.entdat, 112),
                                                5, 2) + 'D'
                                    + SUBSTRING(CONVERT (VARCHAR(40), cl3.entdat, 112),
                                                7, 2) AS POSTNG_DT ,
                                    CONVERT (VARCHAR(40), cl3.trndat, 101) AS TRANS_DT ,
                                    -1* cl3.ramt AS TRANS_AMT , /*negative sign for Ceded Payments*/
                                    '0' AS MVMT_AMT ,
                                   -1*  cl3.ramtl * ISNULL(ex.ExchangeRate, 0.00) AS TRANS_AMT_USD ,/*negative sign for Ceded Payments*/
                                    '0' AS MVMT_AMT_USD ,
                                    '1' AS AUTH_STS ,
                                    '-9999' AS OS_STS ,
                                    CASE WHEN ci.claim IS NULL THEN '-9999'
                                         ELSE 'PHK'
                                              + CONVERT(VARCHAR(50), LTRIM(RTRIM(c.claim)))
                                              + CONVERT(VARCHAR(10), LTRIM(RTRIM(ci.clmant)))
                                    END AS PAYEE_CD ,
                                    LTRIM(RTRIM(ISNULL(u.login_id, '-9999'))) AS CLM_USR_CD ,
                                    '0' AS AMT_RETAINED_FLAG ,
                                    SUBSTRING(CONVERT (VARCHAR(40), cl3.trndat, 112),
                                              1, 4) + 'M'
                                    + SUBSTRING(CONVERT (VARCHAR(40), cl3.trndat, 112),
                                                5, 2) AS Genius_TRANS_DT ,
                                    LTRIM(RTRIM(ISNULL(u.login_id, '-9999'))) AS CLM_PMT_AUTH ,
                                    '01/01/1900' AS CLM_PMT_AUTH_DATE ,
                                    '00:00:00' AS CLM_PMT_AUTH_TIME ,
                                    '0' AS CLM_TXN_ASLOB ,
                                    ISNULL(ex.ExchangeRate, 0.00) AS ClaimTransactionFXRate ,
                                    CASE WHEN c.comdat < '2015-04-01' THEN 0
                                         ELSE 0.85
                                    END AS ICP ,
                                    '-9999' AS ICPFlag ,
                                    c.policy + '_'
                                    + CAST(c.rencnt AS VARCHAR(4)) AS policycode ,
                                    3 AS loaded_by_sub_query ,
                                    c.class AS clm100_class ,
                                    c.riskgp ,
                                    d.sql_date AS transaction_date ,
                                    'HKD' AS reporting_currency_code_1 ,
                                    NULL AS reporting_currency_code_2 ,
                                    ( CASE WHEN ISNULL(ramt, 0) = 0 THEN 0
                                           ELSE ISNULL(ramtl, 0) / ramt
                                      END ) AS reporting_currency_rate_1 ,
                                    NULL AS reporting_currency_rate_2
                          FROM      AW_SRC.premium_hongkong.clm100 c
                                    JOIN AW_SRC.premium_hongkong.clm120 ci ON c.claim = ci.claim
                                    LEFT JOIN AW_SRC.premium_hongkong.uwm130 risk ON c.policy = risk.policy
                                                              AND c.endcnt = risk.endcnt
                                                              AND c.riskgp = risk.riskgp
                                                              AND c.riskno = risk.riskno
                                                              AND ci.itemno = risk.itemno
                                    LEFT JOIN AW_SRC.premium_hongkong.uwm200 ri1 ON c.policy = ri1.policy
                                    LEFT JOIN #CLMENTRY Claim_Entry ON c.claim = Claim_Entry.claim
                                    JOIN AW_SRC.premium_hongkong.clm301 cl3 ON ci.claim = cl3.claim
                                                              AND ci.clmant = cl3.clmant
                                                              AND ci.clitem = cl3.clitem
                                    LEFT JOIN DM_DataStandard.premium.ClaimStatusMap stmap ON Claim_Entry.clstat = stmap.PremiumClaimStatusCode
                                    LEFT JOIN DM_DataStandard.premium.MovementTypeMap mvt ON cl3.cpc_cd = mvt.PremiumMovementTypeCode
                                    LEFT JOIN DM_DataStandard.premium.CurrencyMap cur ON cl3.currec = cur.PremiumCurrencyCode
                                    LEFT JOIN ETL.dbo.day d ON cl3.trndat = d.sql_date
                                    LEFT JOIN EDW_PREPROD.dbo.LOOKUP_GENIUS_CURRENCYRATES ex ON d.accounting_period_code = ex.JoinMonth
                                                              AND ex.CurrencyCode = 'HKD'
                                    LEFT JOIN DM_DataStandard.premium.LoginUserMap u ON cl3.entid = u.premium_user_id
                          WHERE     ISNULL(risk.deleted_flag, 0) != 1
                                    AND ISNULL(ri1.deleted_flag, 0) != 1
                                    AND c.policy NOT IN (
                                    SELECT  policy
                                    FROM    AW_SRC.premium_hongkong.excluded_policies )
                                    AND ( cl3.trndat >= '2015-04-01'
                                          OR Claim_Entry.clstat IN ( 'O', 'R' )
                                        )
                        ) AS a;

        SET @vn_rows_processed_temp = @vn_rows_processed_temp + ROWCOUNT_BIG();

------------------------------------------------------------------------Reversal Reserves(Ceded)---------------------------------------------------------------------------------------------

        INSERT  INTO dbo.STG_CLM_TDS_Claims_premium
                ( CLM_CD ,
                  SEC_CD ,
                  CLM_TRN_HDR_CD ,
                  CLM_TRN_AMT_CD ,
                  DIRECT_PLCY_CD ,
                  DIRECT_SECT_CD ,
                  DIRECT_SECT_DTL_CD ,
                  DIRECT_COV_CD ,
                  RI_PLCY_CD ,
                  RI_SECT_CD ,
                  RI_ATTCH_SQ ,
                  ORIG_CURR ,
                  OUTSNG_PAYMNT ,
                  OUTSNG_TYP ,
                  FGU_AMT ,
                  CLM_MVMT_TYP2 ,
                  STAT_HDR_SQ ,
                  STAT_SEC_SQ ,
                  PAYMNT_DT ,
                  ENTRY_DT ,
                  CLM_DT_PIAD_FROM ,
                  CLM_DT_PAID_TO ,
                  RPTNG_DT ,
                  POSTNG_DT ,
                  TRANS_DT ,
                  TRANS_AMT ,
                  MVMT_AMT ,
                  TRANS_AMT_USD ,
                  MVMT_AMT_USD ,
                  AUTH_STS ,
                  OS_STS ,
                  PAYEE_CD ,
                  CLM_USR_CD ,
                  AMT_RETAINED_FLAG ,
                  Genius_TRANS_DT ,
                  CLM_PMT_AUTH ,
                  CLM_PMT_AUTH_DATE ,
                  CLM_PMT_AUTH_TIME ,
                  CLM_TXN_ASLOB ,
                  ClaimTransactionFXRate ,
                  ICP ,
                  ICPFlag ,
                  policycode ,
                  loaded_by_sub_query ,
                  clm100_class ,
                  riskgp ,
                  transaction_date ,
                  source_key ,
                  reporting_currency_code_1 ,
                  reporting_currency_code_2 ,
                  reporting_currency_rate_1 ,
                  reporting_currency_rate_2
                )
                SELECT  CLM_CD ,
                        SEC_CD ,
                        CLM_TRN_HDR_CD ,
                        CLM_TRN_AMT_CD ,
                        LTRIM(RTRIM(UPPER(DIRECT_PLCY_CD))) AS DIRECT_PLCY_CD ,
                        DIRECT_SECT_CD ,
                        DIRECT_SECT_DTL_CD ,
                        DIRECT_COV_CD ,
                        RI_PLCY_CD ,
                        RI_SECT_CD ,
                        RI_ATTCH_SQ ,
                        ORIG_CURR ,
                        OUTSNG_PAYMNT ,
                        OUTSNG_TYP ,
                        FGU_AMT ,
                        CLM_MVMT_TYP2 ,
                        STAT_HDR_SQ ,
                        STAT_SEC_SQ ,
                        PAYMNT_DT ,
                        ENTRY_DT ,
                        CLM_DT_PIAD_FROM ,
                        CLM_DT_PAID_TO ,
                        RPTNG_DT ,
                        POSTNG_DT ,
                        TRANS_DT ,
                        TRANS_AMT ,
                        MVMT_AMT ,
                        TRANS_AMT_USD ,
                        MVMT_AMT_USD ,
                        AUTH_STS ,
                        OS_STS ,
                        LTRIM(RTRIM(UPPER(PAYEE_CD))) AS PAYEE_CD ,
                        CLM_USR_CD ,
                        AMT_RETAINED_FLAG ,
                        Genius_TRANS_DT ,
                        CLM_PMT_AUTH ,
                        CLM_PMT_AUTH_DATE ,
                        CLM_PMT_AUTH_TIME ,
                        CLM_TXN_ASLOB ,
                        ClaimTransactionFXRate ,
                        ICP ,
                        ICPFlag ,
                        policycode ,
                        loaded_by_sub_query ,
                        clm100_class ,
                        riskgp ,
                        transaction_date ,
                        @source_key ,
                        reporting_currency_code_1 ,
                        reporting_currency_code_2 ,
                        reporting_currency_rate_1 ,
                        reporting_currency_rate_2
                FROM    ( SELECT DISTINCT
                                    CASE WHEN ci.loss = ' '
                                         THEN CONVERT(VARCHAR(50), LTRIM(RTRIM(c.claim)))
                                              + '-'
                                              + CONVERT(VARCHAR(10), LTRIM(RTRIM(ci.clmant)))
                                              + '-' + 'X' + '-' + 'X'
                                         WHEN ci.loss2 = ' '
                                         THEN CONVERT(VARCHAR(50), LTRIM(RTRIM(c.claim)))
                                              + '-'
                                              + CONVERT(VARCHAR(10), LTRIM(RTRIM(ci.clmant)))
                                              + '-'
                                              + CONVERT(VARCHAR(10), LTRIM(RTRIM(ci.loss)))
                                              + '-' + 'X'
                                         ELSE CONVERT(VARCHAR(50), LTRIM(RTRIM(c.claim)))
                                              + '-'
                                              + CONVERT(VARCHAR(10), LTRIM(RTRIM(ci.clmant)))
                                              + '-'
                                              + CONVERT(VARCHAR(10), LTRIM(RTRIM(ci.loss)))
                                              + '-'
                                              + CONVERT(VARCHAR(10), LTRIM(RTRIM(ci.loss2)))
                                    END AS CLM_CD ,
                                    CASE WHEN ci.loss = ' '
                                         THEN CONVERT(VARCHAR(50), LTRIM(RTRIM(c.claim)))
                                              + '-'
                                              + CONVERT(VARCHAR(10), LTRIM(RTRIM(ci.clmant)))
                                              + '-' + 'X' + '-' + 'X' + '-'
                                              + CONVERT(VARCHAR(10), LTRIM(RTRIM(ci.clitem)))
                                         WHEN ci.loss2 = ' '
                                         THEN CONVERT(VARCHAR(50), LTRIM(RTRIM(c.claim)))
                                              + '-'
                                              + CONVERT(VARCHAR(10), LTRIM(RTRIM(ci.clmant)))
                                              + '-'
                                              + CONVERT(VARCHAR(10), LTRIM(RTRIM(ci.loss)))
                                              + '-' + 'X' + '-'
                                              + CONVERT(VARCHAR(10), LTRIM(RTRIM(ci.clitem)))
                                         ELSE CONVERT(VARCHAR(50), LTRIM(RTRIM(c.claim)))
                                              + '-'
                                              + CONVERT(VARCHAR(10), LTRIM(RTRIM(ci.clmant)))
                                              + '-'
                                              + CONVERT(VARCHAR(10), LTRIM(RTRIM(ci.loss)))
                                              + '-'
                                              + CONVERT(VARCHAR(10), LTRIM(RTRIM(ci.loss2)))
                                              + '-'
                                              + CONVERT(VARCHAR(10), LTRIM(RTRIM(ci.clitem)))
                                    END AS SEC_CD ,
                                    LTRIM(RTRIM(cl3.claim)) + '-' + 'R' + '-'
                                    + LTRIM(RTRIM(CONVERT(VARCHAR(10), cl3.clmant)))
                                    + '-'
                                    + LTRIM(RTRIM(CONVERT(VARCHAR(10), cl3.clitem)))
                                    + '-' + LTRIM(RTRIM(cl3.cpc_cd)) + '-'
                                    + LTRIM(RTRIM(cl3.orgtrn)) + '-'
                                    + LTRIM(RTRIM(cl3.rico)) + '-'
                                    + LTRIM(RTRIM(cl3.csftq)) + '-'
                                    + LTRIM(RTRIM(cl3.currec)) + '-'
                                    + LTRIM(RTRIM(cl3.trndoc)) + '-'
                                    + LTRIM(RTRIM(cl3.orgdoc)) AS CLM_TRN_HDR_CD ,
                                    '2' AS CLM_TRN_AMT_CD ,
                                    c.policy + '_'
                                    + CAST(c.rencnt AS VARCHAR(3)) AS DIRECT_PLCY_CD ,
                                    c.policy + '_'
                                    + CAST(c.rencnt AS VARCHAR(3)) + '_'
                                    + CAST(c.class AS VARCHAR(5)) AS DIRECT_SECT_CD ,
                                    c.policy + '_'
                                    + CAST(c.rencnt AS VARCHAR(3)) + '_'
                                    + ISNULL(CAST(c.class AS VARCHAR(5)), 0)
                                    + '_'
                                    + ISNULL(CAST(c.riskgp AS VARCHAR(5)), 0)
                                 ---   + '_' + ISNULL(cur.CurrencyCode, 'Uncoded')
                                    + '_'
                                    + ISNULL(CAST(c.riskno AS VARCHAR(5)), 0) AS DIRECT_SECT_DTL_CD ,
                                    c.policy + '_'
                                    + CAST(c.rencnt AS VARCHAR(2)) + '_'
                                    + ISNULL(CAST(c.class AS VARCHAR(5)), 0)
                                    + '_'
                                    + ISNULL(CAST(c.riskgp AS VARCHAR(5)), 0)
                                --    + '_' + ISNULL(cur.CurrencyCode, 'Uncoded')
                                    + '_'
                                    + ISNULL(CAST(c.riskno AS VARCHAR(5)), 0)
                                    + '_'
                                    + ISNULL(CAST(ci.itemno AS VARCHAR(5)), 0) AS DIRECT_COV_CD ,
                                    LTRIM(RTRIM(c.policy)) + '_'
                                    + CAST(LTRIM(RTRIM(c.rencnt)) AS VARCHAR(2)) AS RI_PLCY_CD ,
                                    LTRIM(RTRIM(c.policy)) + '_'
                                    + CAST(LTRIM(RTRIM(c.rencnt)) AS VARCHAR(2))
                                    + '_'
                                    + CAST(LTRIM(RTRIM(c.class)) AS VARCHAR(5)) AS RI_SECT_CD ,
                                    '0' AS RI_ATTCH_SQ ,
                                    cur.CurrencyCode AS ORIG_CURR ,   /* changed to currency of the reserve*/
                                    '0' AS OUTSNG_PAYMNT ,
                                    '1' AS OUTSNG_TYP ,
                                    '-9999' AS FGU_AMT ,
                                    ISNULL(mvt.MovementTypeCode, '-9999') AS CLM_MVMT_TYP2 ,
                                    LTRIM(RTRIM(cl3.claim)) + '-' + 'R' + '-'
                                    + LTRIM(RTRIM(CONVERT(VARCHAR(10), cl3.clmant)))
                                    + '-'
                                    + LTRIM(RTRIM(CONVERT(VARCHAR(10), cl3.clitem)))
                                    + '-' + LTRIM(RTRIM(cl3.cpc_cd)) + '-'
                                    + LTRIM(RTRIM(cl3.orgtrn)) + '-'
                                    + LTRIM(RTRIM(cl3.rico)) + '-'
                                    + LTRIM(RTRIM(cl3.csftq)) + '-'
                                    + LTRIM(RTRIM(cl3.currec)) + '-'
                                    + LTRIM(RTRIM(cl3.trndoc)) + '-'
                                    + LTRIM(RTRIM(cl3.orgdoc)) AS STAT_HDR_SQ ,
                                    '1' AS STAT_SEC_SQ ,
                                    '1900M01D01' AS PAYMNT_DT ,
                                    SUBSTRING(CONVERT (VARCHAR(40), cl3.entdat, 112),
                                              1, 4) + 'M'
                                    + SUBSTRING(CONVERT (VARCHAR(40), cl3.entdat, 112),
                                                5, 2) + 'D'
                                    + SUBSTRING(CONVERT (VARCHAR(40), cl3.entdat, 112),
                                                7, 2) AS ENTRY_DT ,
                                    '1900M01D01' AS CLM_DT_PIAD_FROM ,
                                    '1900M01D01' AS CLM_DT_PAID_TO ,
                                    SUBSTRING(CONVERT (VARCHAR(40), cl3.trndat, 112),
                                              1, 4) + 'M'
                                    + SUBSTRING(CONVERT (VARCHAR(40), cl3.trndat, 112),
                                                5, 2) + 'D'
                                    + SUBSTRING(CONVERT (VARCHAR(40), cl3.trndat, 112),
                                                7, 2) AS RPTNG_DT ,
                                    SUBSTRING(CONVERT (VARCHAR(40), cl3.entdat, 112),
                                              1, 4) + 'M'
                                    + SUBSTRING(CONVERT (VARCHAR(40), cl3.entdat, 112),
                                                5, 2) + 'D'
                                    + SUBSTRING(CONVERT (VARCHAR(40), cl3.entdat, 112),
                                                7, 2) AS POSTNG_DT ,
                                    CONVERT (VARCHAR(40), cl3.trndat, 101) AS TRANS_DT ,
                                    '0' AS TRANS_AMT ,
                                    cl3.ramtr AS MVMT_AMT ,   /*changed to Payment in reserve Currency*/ /*Negative sign for Ceded Payments*/
                                    '0' AS TRANS_AMT_USD ,
                                    cl3.ramtl * ISNULL(ex.ExchangeRate,                      /*Negative sign for Ceded Payments*/
                                                            0.00) AS MVMT_AMT_USD ,
                                    '1' AS AUTH_STS ,
                                    '1' AS OS_STS ,
                                    CASE WHEN ci.claim IS NULL THEN '-9999'
                                         ELSE 'PHK'
                                              + CONVERT(VARCHAR(50), LTRIM(RTRIM(c.claim)))
                                              + CONVERT(VARCHAR(10), LTRIM(RTRIM(ci.clmant)))
                                    END AS PAYEE_CD ,
                                    LTRIM(RTRIM(ISNULL(u.login_id, '-9999'))) AS CLM_USR_CD ,
                                    '0' AS AMT_RETAINED_FLAG ,
                                    SUBSTRING(CONVERT (VARCHAR(40), cl3.trndat, 112),
                                              1, 4) + 'M'
                                    + SUBSTRING(CONVERT (VARCHAR(40), cl3.trndat, 112),
                                                5, 2) AS Genius_TRANS_DT ,
                                    LTRIM(RTRIM(ISNULL(u.login_id, '-9999'))) AS CLM_PMT_AUTH ,
                                    '01/01/1900' AS CLM_PMT_AUTH_DATE ,
                                    '00:00:00' AS CLM_PMT_AUTH_TIME ,
                                    '0' AS CLM_TXN_ASLOB ,
                                    ISNULL(ex.ExchangeRate, 0.00) AS ClaimTransactionFXRate ,
                                    CASE WHEN c.comdat < '2015-04-01' THEN 0
                                         ELSE 0.85
                                    END AS ICP ,
                                    '-9999' AS ICPFlag ,
                                    c.policy + '_'
                                    + CAST(c.rencnt AS VARCHAR(4)) AS policycode ,
                                    4 AS loaded_by_sub_query ,
                                    c.class AS clm100_class ,
                                    c.riskgp ,
                                    d.sql_date AS transaction_date ,
                                    'HKD' AS reporting_currency_code_1 ,
                                    NULL AS reporting_currency_code_2 ,
                                    ( CASE WHEN ISNULL(ramt, 0) = 0 THEN 0
                                           ELSE ISNULL(ramtl, 0) / ramt
                                      END ) AS reporting_currency_rate_1 ,
                                    NULL AS reporting_currency_rate_2
                          FROM      AW_SRC.premium_hongkong.clm100 c
                                    JOIN AW_SRC.premium_hongkong.clm120 ci ON c.claim = ci.claim
                                    LEFT JOIN AW_SRC.premium_hongkong.uwm130 risk ON c.policy = risk.policy
                                                              AND c.endcnt = risk.endcnt
                                                              AND c.riskgp = risk.riskgp
                                                              AND c.riskno = risk.riskno
                                                              AND ci.itemno = risk.itemno
                                    LEFT JOIN AW_SRC.premium_hongkong.uwm200 ri1 ON c.policy = ri1.policy
                                    LEFT JOIN #CLMENTRY Claim_Entry ON c.claim = Claim_Entry.claim
                                    JOIN AW_SRC.premium_hongkong.clm301 cl3 ON ci.claim = cl3.claim
                                                              AND ci.clmant = cl3.clmant
                                                              AND ci.clitem = cl3.clitem
                                    LEFT JOIN DM_DataStandard.premium.ClaimStatusMap stmap ON Claim_Entry.clstat = stmap.PremiumClaimStatusCode
                                    LEFT JOIN DM_DataStandard.premium.MovementTypeMap mvt ON cl3.cpc_cd = mvt.PremiumMovementTypeCode
                                    LEFT JOIN DM_DataStandard.premium.CurrencyMap cur ON c.rescur = cur.PremiumCurrencyCode
                                    LEFT JOIN ETL.dbo.day d ON cl3.trndat = d.sql_date
                                    LEFT JOIN EDW_PREPROD.dbo.LOOKUP_GENIUS_CURRENCYRATES ex ON d.accounting_period_code = ex.JoinMonth
                                                              AND ex.CurrencyCode = 'HKD'
                                    LEFT JOIN DM_DataStandard.premium.LoginUserMap u ON cl3.entid = u.premium_user_id
                          WHERE     ISNULL(risk.deleted_flag, 0) != 1
                                    AND ISNULL(ri1.deleted_flag, 0) != 1
                                    AND c.policy NOT IN (
                                    SELECT  policy
                                    FROM    AW_SRC.premium_hongkong.excluded_policies )
                                    AND ( cl3.trndat >= '2015-04-01'
                                          OR Claim_Entry.clstat IN ( 'O', 'R' )
                                        )
                        ) AS a;

        SET @vn_rows_processed_temp = @vn_rows_processed_temp + ROWCOUNT_BIG();

-------------------------------------- Gross Reserves------------------------------

        INSERT  INTO dbo.STG_CLM_TDS_Claims_premium
                ( CLM_CD ,
                  SEC_CD ,
                  CLM_TRN_HDR_CD ,
                  CLM_TRN_AMT_CD ,
                  DIRECT_PLCY_CD ,
                  DIRECT_SECT_CD ,
                  DIRECT_SECT_DTL_CD ,
                  DIRECT_COV_CD ,
                  RI_PLCY_CD ,
                  RI_SECT_CD ,
                  RI_ATTCH_SQ ,
                  ORIG_CURR ,
                  OUTSNG_PAYMNT ,
                  OUTSNG_TYP ,
                  FGU_AMT ,
                  CLM_MVMT_TYP2 ,
                  STAT_HDR_SQ ,
                  STAT_SEC_SQ ,
                  PAYMNT_DT ,
                  ENTRY_DT ,
                  CLM_DT_PIAD_FROM ,
                  CLM_DT_PAID_TO ,
                  RPTNG_DT ,
                  POSTNG_DT ,
                  TRANS_DT ,
                  TRANS_AMT ,
                  MVMT_AMT ,
                  TRANS_AMT_USD ,
                  MVMT_AMT_USD ,
                  AUTH_STS ,
                  OS_STS ,
                  PAYEE_CD ,
                  CLM_USR_CD ,
                  AMT_RETAINED_FLAG ,
                  Genius_TRANS_DT ,
                  CLM_PMT_AUTH ,
                  CLM_PMT_AUTH_DATE ,
                  CLM_PMT_AUTH_TIME ,
                  CLM_TXN_ASLOB ,
                  ClaimTransactionFXRate ,
                  ICP ,
                  ICPFlag ,
                  policycode ,
                  loaded_by_sub_query ,
                  clm100_class ,
                  riskgp ,
                  transaction_date ,
                  source_key ,
                  reporting_currency_code_1 ,
                  reporting_currency_code_2 ,
                  reporting_currency_rate_1 ,
                  reporting_currency_rate_2
                )
                SELECT  CLM_CD ,
                        SEC_CD ,
                        CLM_TRN_HDR_CD ,
                        CLM_TRN_AMT_CD ,
                        LTRIM(RTRIM(UPPER(DIRECT_PLCY_CD))) AS DIRECT_PLCY_CD ,
                        DIRECT_SECT_CD ,
                        DIRECT_SECT_DTL_CD ,
                        DIRECT_COV_CD ,
                        RI_PLCY_CD ,
                        RI_SECT_CD ,
                        RI_ATTCH_SQ ,
                        ORIG_CURR ,
                        OUTSNG_PAYMNT ,
                        OUTSNG_TYP ,
                        FGU_AMT ,
                        CLM_MVMT_TYP2 ,
                        STAT_HDR_SQ ,
                        STAT_SEC_SQ ,
                        PAYMNT_DT ,
                        ENTRY_DT ,
                        CLM_DT_PIAD_FROM ,
                        CLM_DT_PAID_TO ,
                        RPTNG_DT ,
                        POSTNG_DT ,
                        TRANS_DT ,
                        TRANS_AMT ,
                        MVMT_AMT ,
                        TRANS_AMT_USD ,
                        MVMT_AMT_USD ,
                        AUTH_STS ,
                        OS_STS ,
                        LTRIM(RTRIM(UPPER(PAYEE_CD))) AS PAYEE_CD ,
                        CLM_USR_CD ,
                        AMT_RETAINED_FLAG ,
                        Genius_TRANS_DT ,
                        CLM_PMT_AUTH ,
                        CLM_PMT_AUTH_DATE ,
                        CLM_PMT_AUTH_TIME ,
                        CLM_TXN_ASLOB ,
                        ClaimTransactionFXRate ,
                        ICP ,
                        ICPFlag ,
                        policycode ,
                        loaded_by_sub_query ,
                        clm100_class ,
                        riskgp ,
                        transaction_date ,
                        @source_key ,
                        reporting_currency_code_1 ,
                        reporting_currency_code_2 ,
                        reporting_currency_rate_1 ,
                        reporting_currency_rate_2
                FROM    ( SELECT DISTINCT
                                    CASE WHEN ci.loss = ' '
                                         THEN CONVERT(VARCHAR(50), LTRIM(RTRIM(c.claim)))
                                              + '-'
                                              + CONVERT(VARCHAR(10), LTRIM(RTRIM(ci.clmant)))
                                              + '-' + 'X' + '-' + 'X'
                                         WHEN ci.loss2 = ' '
                                         THEN CONVERT(VARCHAR(50), LTRIM(RTRIM(c.claim)))
                                              + '-'
                                              + CONVERT(VARCHAR(10), LTRIM(RTRIM(ci.clmant)))
                                              + '-'
                                              + CONVERT(VARCHAR(10), LTRIM(RTRIM(ci.loss)))
                                              + '-' + 'X'
                                         ELSE CONVERT(VARCHAR(50), LTRIM(RTRIM(c.claim)))
                                              + '-'
                                              + CONVERT(VARCHAR(10), LTRIM(RTRIM(ci.clmant)))
                                              + '-'
                                              + CONVERT(VARCHAR(10), LTRIM(RTRIM(ci.loss)))
                                              + '-'
                                              + CONVERT(VARCHAR(10), LTRIM(RTRIM(ci.loss2)))
                                    END AS CLM_CD ,
                                    CASE WHEN ci.loss = ' '
                                         THEN CONVERT(VARCHAR(50), LTRIM(RTRIM(c.claim)))
                                              + '-'
                                              + CONVERT(VARCHAR(10), LTRIM(RTRIM(ci.clmant)))
                                              + '-' + 'X' + '-' + 'X' + '-'
                                              + CONVERT(VARCHAR(10), LTRIM(RTRIM(ci.clitem)))
                                         WHEN ci.loss2 = ' '
                                         THEN CONVERT(VARCHAR(50), LTRIM(RTRIM(c.claim)))
                                              + '-'
                                              + CONVERT(VARCHAR(10), LTRIM(RTRIM(ci.clmant)))
                                              + '-'
                                              + CONVERT(VARCHAR(10), LTRIM(RTRIM(ci.loss)))
                                              + '-' + 'X' + '-'
                                              + CONVERT(VARCHAR(10), LTRIM(RTRIM(ci.clitem)))
                                         ELSE CONVERT(VARCHAR(50), LTRIM(RTRIM(c.claim)))
                                              + '-'
                                              + CONVERT(VARCHAR(10), LTRIM(RTRIM(ci.clmant)))
                                              + '-'
                                              + CONVERT(VARCHAR(10), LTRIM(RTRIM(ci.loss)))
                                              + '-'
                                              + CONVERT(VARCHAR(10), LTRIM(RTRIM(ci.loss2)))
                                              + '-'
                                              + CONVERT(VARCHAR(10), LTRIM(RTRIM(ci.clitem)))
                                    END AS SEC_CD ,
                                    CASE WHEN cr.trndat IS NULL THEN '-9999'
                                         WHEN cr.enttim = ''
                                         THEN LTRIM(RTRIM(cr.claim)) + '-'
                                              + 'R' + '-'
                                              + LTRIM(RTRIM(CONVERT(VARCHAR(10), cr.clmant)))
                                              + '-'
                                              + LTRIM(RTRIM(CONVERT(VARCHAR(10), cr.clitem)))
                                              + '-' + LTRIM(RTRIM(cr.cpc_cd))
                                              + '-' + LTRIM(RTRIM(c.branch))
                                              + '-' + LTRIM(RTRIM(cr.entid))
                                              + '-'
                                              + LTRIM(RTRIM(CONVERT(VARCHAR(40), cr.trndat, 112)))
                                         ELSE LTRIM(RTRIM(cr.claim)) + '-'
                                              + 'R' + '-'
                                              + LTRIM(RTRIM(CONVERT(VARCHAR(10), cr.clmant)))
                                              + '-'
                                              + LTRIM(RTRIM(CONVERT(VARCHAR(10), cr.clitem)))
                                              + '-' + LTRIM(RTRIM(cr.cpc_cd))
                                              + '-' + LTRIM(RTRIM(c.branch))
                                              + '-'
                                              + LTRIM(RTRIM(CONVERT(VARCHAR(40), cr.trndat, 112)))
                                              + '-'
                                              + LTRIM(RTRIM(REPLACE(cr.enttim,
                                                              ':', '')))
                                    END AS CLM_TRN_HDR_CD ,
                                    '1' AS CLM_TRN_AMT_CD ,
                                    c.policy + '_'
                                    + CAST(c.rencnt AS VARCHAR(3)) AS DIRECT_PLCY_CD ,
                                    c.policy + '_'
                                    + CAST(c.rencnt AS VARCHAR(3)) + '_'
                                    + CAST(c.class AS VARCHAR(5)) AS DIRECT_SECT_CD ,
                                    c.policy + '_'
                                    + CAST(c.rencnt AS VARCHAR(3)) + '_'
                                    + ISNULL(CAST(c.class AS VARCHAR(5)), 0)
                                    + '_'
                                    + ISNULL(CAST(c.riskgp AS VARCHAR(5)), 0)
                                  --  + '_' + ISNULL(cur.CurrencyCode, 'Uncoded')
                                    + '_'
                                    + ISNULL(CAST(c.riskno AS VARCHAR(5)), 0) AS DIRECT_SECT_DTL_CD ,
                                    c.policy + '_'
                                    + CAST(c.rencnt AS VARCHAR(2)) + '_'
                                    + ISNULL(CAST(c.class AS VARCHAR(5)), 0)
                                    + '_'
                                    + ISNULL(CAST(c.riskgp AS VARCHAR(5)), 0)
                                 --   + '_' + ISNULL(cur.CurrencyCode, 'Uncoded')
                                    + '_'
                                    + ISNULL(CAST(c.riskno AS VARCHAR(5)), 0)
                                    + '_'
                                    + ISNULL(CAST(ci.itemno AS VARCHAR(5)), 0) AS DIRECT_COV_CD ,
                                    '-9999' AS RI_PLCY_CD ,
                                    '-9999' AS RI_SECT_CD ,
                                    '-9999' AS RI_ATTCH_SQ ,
                                    cur.CurrencyCode AS ORIG_CURR ,
                                    '0' AS OUTSNG_PAYMNT ,
                                    '1' AS OUTSNG_TYP ,
                                    '-9999' AS FGU_AMT ,
                                    ISNULL(mvt.MovementTypeCode, '-9999') AS CLM_MVMT_TYP2 ,
                                    CASE WHEN cr.trndat IS NULL THEN '-9999'
                                         WHEN cr.enttim = ''
                                         THEN LTRIM(RTRIM(cr.claim)) + '-'
                                              + 'R' + '-'
                                              + LTRIM(RTRIM(CONVERT(VARCHAR(10), cr.clmant)))
                                              + '-'
                                              + LTRIM(RTRIM(CONVERT(VARCHAR(10), cr.clitem)))
                                              + '-' + LTRIM(RTRIM(cr.cpc_cd))
                                              + '-' + LTRIM(RTRIM(c.branch))
                                              + '-' + LTRIM(RTRIM(cr.entid))
                                              + '-'
                                              + LTRIM(RTRIM(CONVERT(VARCHAR(40), cr.trndat, 112)))
                                         ELSE LTRIM(RTRIM(cr.claim)) + '-'
                                              + 'R' + '-'
                                              + LTRIM(RTRIM(CONVERT(VARCHAR(10), cr.clmant)))
                                              + '-'
                                              + LTRIM(RTRIM(CONVERT(VARCHAR(10), cr.clitem)))
                                              + '-' + LTRIM(RTRIM(cr.cpc_cd))
                                              + '-' + LTRIM(RTRIM(c.branch))
                                              + '-'
                                              + LTRIM(RTRIM(CONVERT(VARCHAR(40), cr.trndat, 112)))
                                              + '-'
                                              + LTRIM(RTRIM(REPLACE(cr.enttim,
                                                              ':', '')))
                                    END AS STAT_HDR_SQ ,
                                    '1' AS STAT_SEC_SQ ,
                                    '1900M01D01' AS PAYMNT_DT ,
                                    SUBSTRING(CONVERT (VARCHAR(40), cr.entdat, 112),
                                              1, 4) + 'M'
                                    + SUBSTRING(CONVERT (VARCHAR(40), cr.entdat, 112),
                                                5, 2) + 'D'
                                    + SUBSTRING(CONVERT (VARCHAR(40), cr.entdat, 112),
                                                7, 2) AS ENTRY_DT ,
                                    '1900M01D01' AS CLM_DT_PIAD_FROM ,
                                    '1900M01D01' AS CLM_DT_PAID_TO ,
                                    CASE WHEN cr.trndat IS NULL
                                         THEN SUBSTRING(CONVERT (VARCHAR(40), cr.entdat, 112),
                                                        1, 4) + 'M'
                                              + SUBSTRING(CONVERT (VARCHAR(40), cr.entdat, 112),
                                                          5, 2) + 'D'
                                              + SUBSTRING(CONVERT (VARCHAR(40), cr.entdat, 112),
                                                          7, 2)
                                         ELSE SUBSTRING(CONVERT (VARCHAR(40), cr.trndat, 112),
                                                        1, 4) + 'M'
                                              + SUBSTRING(CONVERT (VARCHAR(40), cr.trndat, 112),
                                                          5, 2) + 'D'
                                              + SUBSTRING(CONVERT (VARCHAR(40), cr.trndat, 112),
                                                          7, 2)
                                    END AS RPTNG_DT ,
                                    SUBSTRING(CONVERT (VARCHAR(40), cr.entdat, 112),
                                              1, 4) + 'M'
                                    + SUBSTRING(CONVERT (VARCHAR(40), cr.entdat, 112),
                                                5, 2) + 'D'
                                    + SUBSTRING(CONVERT (VARCHAR(40), cr.entdat, 112),
                                                7, 2) AS POSTNG_DT ,
                                    CASE WHEN cr.trndat IS NULL
                                         THEN CONVERT (VARCHAR(40), cr.entdat, 101)
                                         ELSE CONVERT (VARCHAR(40), cr.trndat, 101)
                                    END AS TRANS_DT ,
                                    '0' AS TRANS_AMT ,
                                    ISNULL(cr.RES_R, 0) AS MVMT_AMT ,
                                    '0' AS TRANS_AMT_USD ,
                                    cr.RES * ISNULL(ex.ExchangeRate, 0.00) AS MVMT_AMT_USD ,
                                    '1' AS AUTH_STS ,
                                    '1' AS OS_STS ,
                                    CASE WHEN ci.claim IS NULL THEN '-9999'
                                         ELSE 'PHK'
                                              + CONVERT(VARCHAR(50), LTRIM(RTRIM(c.claim)))
                                              + CONVERT(VARCHAR(10), LTRIM(RTRIM(ci.clmant)))
                                    END AS PAYEE_CD ,
                                    LTRIM(RTRIM(ISNULL(u.login_id, '-9999'))) AS CLM_USR_CD ,
                                    '0' AS AMT_RETAINED_FLAG ,
                                    CASE WHEN cr.trndat IS NULL
                                         THEN SUBSTRING(CONVERT (VARCHAR(40), cr.entdat, 112),
                                                        1, 4) + 'M'
                                              + SUBSTRING(CONVERT (VARCHAR(40), cr.entdat, 112),
                                                          5, 2)
                                         ELSE SUBSTRING(CONVERT (VARCHAR(40), cr.trndat, 112),
                                                        1, 4) + 'M'
                                              + SUBSTRING(CONVERT (VARCHAR(40), cr.trndat, 112),
                                                          5, 2)
                                    END AS Genius_TRANS_DT ,
                                    LTRIM(RTRIM(ISNULL(u.login_id, '-9999'))) AS CLM_PMT_AUTH ,
                                    '01/01/1900' AS CLM_PMT_AUTH_DATE ,
                                    '00:00:00' AS CLM_PMT_AUTH_TIME ,
                                    '0' AS CLM_TXN_ASLOB ,
                                    ISNULL(ex.ExchangeRate, 0.00) AS ClaimTransactionFXRate ,
                                    CASE WHEN c.comdat < '2015-04-01' THEN 0
                                         ELSE 0.85
                                    END AS ICP ,
                                    '-9999' AS ICPFlag ,
                                    c.policy + '_'
                                    + CAST(c.rencnt AS VARCHAR(4)) AS policycode ,
                                    5 AS loaded_by_sub_query ,
                                    c.class AS clm100_class ,
                                    c.riskgp ,
                                    d.sql_date AS transaction_date ,
                                    'HKD' AS reporting_currency_code_1 ,
                                    NULL AS reporting_currency_code_2 ,
                                    ( CASE WHEN ISNULL(RES_R, 0) = 0 THEN 0
                                           ELSE ISNULL(RES, 0) / RES_R
                                      END ) AS reporting_currency_rate_1 ,
                                    NULL AS reporting_currency_rate_2
                          FROM      AW_SRC.premium_hongkong.clm100 c
                                    JOIN AW_SRC.premium_hongkong.clm120 ci ON c.claim = ci.claim
                                    LEFT JOIN AW_SRC.premium_hongkong.uwm130 risk ON c.policy = risk.policy
                                                              AND c.endcnt = risk.endcnt
                                                              AND c.riskgp = risk.riskgp
                                                              AND c.riskno = risk.riskno
                                                              AND ci.itemno = risk.itemno
                                    LEFT JOIN #CLMENTRY Claim_Entry ON c.claim = Claim_Entry.claim
                                    JOIN AW_SRC.premium_hongkong.#CLMRESERVE cr ON ci.claim = cr.claim
                                                              AND ci.clmant = cr.clmant
                                                              AND ci.clitem = cr.clitem
                                    LEFT JOIN DM_DataStandard.premium.ClaimStatusMap stmap ON Claim_Entry.clstat = stmap.PremiumClaimStatusCode
                                    LEFT JOIN DM_DataStandard.premium.MovementTypeMap mvt ON cr.cpc_cd = mvt.PremiumMovementTypeCode
                                    LEFT JOIN DM_DataStandard.premium.CurrencyMap cur ON c.rescur = cur.PremiumCurrencyCode
                                    LEFT JOIN ETL.dbo.day d ON cr.trndat = d.sql_date
                                    LEFT JOIN EDW_PREPROD.dbo.LOOKUP_GENIUS_CURRENCYRATES ex ON d.accounting_period_code = ex.JoinMonth
                                                              AND ex.CurrencyCode = 'HKD'
                                    LEFT JOIN DM_DataStandard.premium.LoginUserMap u ON cr.entid = u.premium_user_id
                                   --- LEFT JOIN DM_DataStandard.premium.LoginUserMap u1 ON cr.relid = u1.premium_user_id
                          WHERE     cr.trndat IS NOT NULL
                                    AND ISNULL(risk.deleted_flag, 0) != 1
                                    AND c.policy NOT IN (
                                    SELECT  policy
                                    FROM    AW_SRC.premium_hongkong.excluded_policies )
									--AND (cr.trndat >= '2015-04-01'  OR Claim_Entry.clstat  IN ('O' , 'R'))
                        ) AS a; 

        SET @vn_rows_processed_temp = @vn_rows_processed_temp + ROWCOUNT_BIG();
						  
---------------------------------------------------Ceded Reserves---------------------------------------------------------------------------------

        INSERT  INTO dbo.STG_CLM_TDS_Claims_premium
                ( CLM_CD ,
                  SEC_CD ,
                  CLM_TRN_HDR_CD ,
                  CLM_TRN_AMT_CD ,
                  DIRECT_PLCY_CD ,
                  DIRECT_SECT_CD ,
                  DIRECT_SECT_DTL_CD ,
                  DIRECT_COV_CD ,
                  RI_PLCY_CD ,
                  RI_SECT_CD ,
                  RI_ATTCH_SQ ,
                  ORIG_CURR ,
                  OUTSNG_PAYMNT ,
                  OUTSNG_TYP ,
                  FGU_AMT ,
                  CLM_MVMT_TYP2 ,
                  STAT_HDR_SQ ,
                  STAT_SEC_SQ ,
                  PAYMNT_DT ,
                  ENTRY_DT ,
                  CLM_DT_PIAD_FROM ,
                  CLM_DT_PAID_TO ,
                  RPTNG_DT ,
                  POSTNG_DT ,
                  TRANS_DT ,
                  TRANS_AMT ,
                  MVMT_AMT ,
                  TRANS_AMT_USD ,
                  MVMT_AMT_USD ,
                  AUTH_STS ,
                  OS_STS ,
                  PAYEE_CD ,
                  CLM_USR_CD ,
                  AMT_RETAINED_FLAG ,
                  Genius_TRANS_DT ,
                  CLM_PMT_AUTH ,
                  CLM_PMT_AUTH_DATE ,
                  CLM_PMT_AUTH_TIME ,
                  CLM_TXN_ASLOB ,
                  ClaimTransactionFXRate ,
                  ICP ,
                  ICPFlag ,
                  policycode ,
                  loaded_by_sub_query ,
                  clm100_class ,
                  riskgp ,
                  transaction_date ,
                  source_key ,
                  reporting_currency_code_1 ,
                  reporting_currency_code_2 ,
                  reporting_currency_rate_1 ,
                  reporting_currency_rate_2
                )
                SELECT  CLM_CD ,
                        SEC_CD ,
                        CLM_TRN_HDR_CD ,
                        CLM_TRN_AMT_CD ,
                        LTRIM(RTRIM(UPPER(DIRECT_PLCY_CD))) AS DIRECT_PLCY_CD ,
                        DIRECT_SECT_CD ,
                        DIRECT_SECT_DTL_CD ,
                        DIRECT_COV_CD ,
                        RI_PLCY_CD ,
                        RI_SECT_CD ,
                        RI_ATTCH_SQ ,
                        ORIG_CURR ,
                        OUTSNG_PAYMNT ,
                        OUTSNG_TYP ,
                        FGU_AMT ,
                        CLM_MVMT_TYP2 ,
                        STAT_HDR_SQ ,
                        STAT_SEC_SQ ,
                        PAYMNT_DT ,
                        ENTRY_DT ,
                        CLM_DT_PIAD_FROM ,
                        CLM_DT_PAID_TO ,
                        RPTNG_DT ,
                        POSTNG_DT ,
                        TRANS_DT ,
                        TRANS_AMT ,
                        MVMT_AMT ,
                        TRANS_AMT_USD ,
                        MVMT_AMT_USD ,
                        AUTH_STS ,
                        OS_STS ,
                        LTRIM(RTRIM(UPPER(PAYEE_CD))) AS PAYEE_CD ,
                        CLM_USR_CD ,
                        AMT_RETAINED_FLAG ,
                        Genius_TRANS_DT ,
                        CLM_PMT_AUTH ,
                        CLM_PMT_AUTH_DATE ,
                        CLM_PMT_AUTH_TIME ,
                        CLM_TXN_ASLOB ,
                        ClaimTransactionFXRate ,
                        ICP ,
                        ICPFlag ,
                        policycode ,
                        loaded_by_sub_query ,
                        clm100_class ,
                        riskgp ,
                        transaction_date ,
                        @source_key ,
                        reporting_currency_code_1 ,
                        reporting_currency_code_2 ,
                        reporting_currency_rate_1 ,
                        reporting_currency_rate_2
                FROM    ( SELECT DISTINCT
                                    CASE WHEN ci.loss = ' '
                                         THEN CONVERT(VARCHAR(50), LTRIM(RTRIM(c.claim)))
                                              + '-'
                                              + CONVERT(VARCHAR(10), LTRIM(RTRIM(ci.clmant)))
                                              + '-' + 'X' + '-' + 'X'
                                         WHEN ci.loss2 = ' '
                                         THEN CONVERT(VARCHAR(50), LTRIM(RTRIM(c.claim)))
                                              + '-'
                                              + CONVERT(VARCHAR(10), LTRIM(RTRIM(ci.clmant)))
                                              + '-'
                                              + CONVERT(VARCHAR(10), LTRIM(RTRIM(ci.loss)))
                                              + '-' + 'X'
                                         ELSE CONVERT(VARCHAR(50), LTRIM(RTRIM(c.claim)))
                                              + '-'
                                              + CONVERT(VARCHAR(10), LTRIM(RTRIM(ci.clmant)))
                                              + '-'
                                              + CONVERT(VARCHAR(10), LTRIM(RTRIM(ci.loss)))
                                              + '-'
                                              + CONVERT(VARCHAR(10), LTRIM(RTRIM(ci.loss2)))
                                    END AS CLM_CD ,
                                    CASE WHEN ci.loss = ' '
                                         THEN CONVERT(VARCHAR(50), LTRIM(RTRIM(c.claim)))
                                              + '-'
                                              + CONVERT(VARCHAR(10), LTRIM(RTRIM(ci.clmant)))
                                              + '-' + 'X' + '-' + 'X' + '-'
                                              + CONVERT(VARCHAR(10), LTRIM(RTRIM(ci.clitem)))
                                         WHEN ci.loss2 = ' '
                                         THEN CONVERT(VARCHAR(50), LTRIM(RTRIM(c.claim)))
                                              + '-'
                                              + CONVERT(VARCHAR(10), LTRIM(RTRIM(ci.clmant)))
                                              + '-'
                                              + CONVERT(VARCHAR(10), LTRIM(RTRIM(ci.loss)))
                                              + '-' + 'X' + '-'
                                              + CONVERT(VARCHAR(10), LTRIM(RTRIM(ci.clitem)))
                                         ELSE CONVERT(VARCHAR(50), LTRIM(RTRIM(c.claim)))
                                              + '-'
                                              + CONVERT(VARCHAR(10), LTRIM(RTRIM(ci.clmant)))
                                              + '-'
                                              + CONVERT(VARCHAR(10), LTRIM(RTRIM(ci.loss)))
                                              + '-'
                                              + CONVERT(VARCHAR(10), LTRIM(RTRIM(ci.loss2)))
                                              + '-'
                                              + CONVERT(VARCHAR(10), LTRIM(RTRIM(ci.clitem)))
                                    END AS SEC_CD ,
                                    CASE WHEN cr.trndat IS NULL THEN '-9999'
                                         WHEN cr.enttim = ''
                                         THEN LTRIM(RTRIM(cr.claim)) + '-'
                                              + 'CR' + '-'
                                              + LTRIM(RTRIM(CONVERT(VARCHAR(10), cr.clmant)))
                                              + '-'
                                              + LTRIM(RTRIM(CONVERT(VARCHAR(10), cr.clitem)))
                                              + '-' + LTRIM(RTRIM(cr.cpc_cd))
                                              + '-' + LTRIM(RTRIM(c.branch))
                                              + '-' + LTRIM(RTRIM(cr.entid))
                                              + '-'
                                              + LTRIM(RTRIM(CONVERT(VARCHAR(40), cr.trndat, 112)))
                                         ELSE LTRIM(RTRIM(cr.claim)) + '-'
                                              + 'CR' + '-'
                                              + LTRIM(RTRIM(CONVERT(VARCHAR(10), cr.clmant)))
                                              + '-'
                                              + LTRIM(RTRIM(CONVERT(VARCHAR(10), cr.clitem)))
                                              + '-' + LTRIM(RTRIM(cr.cpc_cd))
                                              + '-' + LTRIM(RTRIM(c.branch))
                                              + '-'
                                              + LTRIM(RTRIM(CONVERT(VARCHAR(40), cr.trndat, 112)))
                                              + '-'
                                              + LTRIM(RTRIM(REPLACE(cr.enttim,
                                                              ':', '')))
                                    END AS CLM_TRN_HDR_CD ,
                                    '2' AS CLM_TRN_AMT_CD ,
                                    c.policy + '_'
                                    + CAST(c.rencnt AS VARCHAR(3)) AS DIRECT_PLCY_CD ,
                                    c.policy + '_'
                                    + CAST(c.rencnt AS VARCHAR(3)) + '_'
                                    + CAST(c.class AS VARCHAR(5)) AS DIRECT_SECT_CD ,
                                    c.policy + '_'
                                    + CAST(c.rencnt AS VARCHAR(3)) + '_'
                                    + ISNULL(CAST(c.class AS VARCHAR(5)), 0)
                                    + '_'
                                    + ISNULL(CAST(c.riskgp AS VARCHAR(5)), 0)
                                  --  + '_' + ISNULL(cur.CurrencyCode, 'Uncoded')
                                    + '_'
                                    + ISNULL(CAST(c.riskno AS VARCHAR(5)), 0) AS DIRECT_SECT_DTL_CD ,
                                    c.policy + '_'
                                    + CAST(c.rencnt AS VARCHAR(2)) + '_'
                                    + ISNULL(CAST(c.class AS VARCHAR(5)), 0)
                                    + '_'
                                    + ISNULL(CAST(c.riskgp AS VARCHAR(5)), 0)
                               --     + '_' + ISNULL(cur.CurrencyCode, 'Uncoded')
                                    + '_'
                                    + ISNULL(CAST(c.riskno AS VARCHAR(5)), 0)
                                    + '_'
                                    + ISNULL(CAST(ci.itemno AS VARCHAR(5)), 0) AS DIRECT_COV_CD ,
                                    LTRIM(RTRIM(c.policy)) + '_'
                                    + CAST(LTRIM(RTRIM(c.rencnt)) AS VARCHAR(2)) AS RI_PLCY_CD ,
                                    LTRIM(RTRIM(c.policy)) + '_'
                                    + CAST(LTRIM(RTRIM(c.rencnt)) AS VARCHAR(2))
                                    + '_'
                                    + CAST(LTRIM(RTRIM(c.class)) AS VARCHAR(5)) AS RI_SECT_CD ,
                                    '0' AS RI_ATTCH_SQ ,
                                    cur.CurrencyCode AS ORIG_CURR ,
                                    '0' AS OUTSNG_PAYMNT ,
                                    '1' AS OUTSNG_TYP ,
                                    '-9999' AS FGU_AMT ,
                                    ISNULL(mvt.MovementTypeCode, '-9999') AS CLM_MVMT_TYP2 ,
                                    CASE WHEN cr.trndat IS NULL THEN '-9999'
                                         WHEN cr.enttim = ''
                                         THEN LTRIM(RTRIM(cr.claim)) + '-'
                                              + 'CR' + '-'
                                              + LTRIM(RTRIM(CONVERT(VARCHAR(10), cr.clmant)))
                                              + '-'
                                              + LTRIM(RTRIM(CONVERT(VARCHAR(10), cr.clitem)))
                                              + '-' + LTRIM(RTRIM(cr.cpc_cd))
                                              + '-' + LTRIM(RTRIM(c.branch))
                                              + '-' + LTRIM(RTRIM(cr.entid))
                                              + '-'
                                              + LTRIM(RTRIM(CONVERT(VARCHAR(40), cr.trndat, 112)))
                                         ELSE LTRIM(RTRIM(cr.claim)) + '-'
                                              + 'CR' + '-'
                                              + LTRIM(RTRIM(CONVERT(VARCHAR(10), cr.clmant)))
                                              + '-'
                                              + LTRIM(RTRIM(CONVERT(VARCHAR(10), cr.clitem)))
                                              + '-' + LTRIM(RTRIM(cr.cpc_cd))
                                              + '-' + LTRIM(RTRIM(c.branch))
                                              + '-'
                                              + LTRIM(RTRIM(CONVERT(VARCHAR(40), cr.trndat, 112)))
                                              + '-'
                                              + LTRIM(RTRIM(REPLACE(cr.enttim,
                                                              ':', '')))
                                    END AS STAT_HDR_SQ ,
                                    '1' AS STAT_SEC_SQ ,
                                    '1900M01D01' AS PAYMNT_DT ,
                                    SUBSTRING(CONVERT (VARCHAR(40), cr.entdat, 112),
                                              1, 4) + 'M'
                                    + SUBSTRING(CONVERT (VARCHAR(40), cr.entdat, 112),
                                                5, 2) + 'D'
                                    + SUBSTRING(CONVERT (VARCHAR(40), cr.entdat, 112),
                                                7, 2) AS ENTRY_DT ,
                                    '1900M01D01' AS CLM_DT_PIAD_FROM ,
                                    '1900M01D01' AS CLM_DT_PAID_TO ,
                                    CASE WHEN cr.trndat IS NULL THEN '-9999'
                                         ELSE SUBSTRING(CONVERT (VARCHAR(40), cr.trndat, 112),
                                                        1, 4) + 'M'
                                              + SUBSTRING(CONVERT (VARCHAR(40), cr.trndat, 112),
                                                          5, 2) + 'D'
                                              + SUBSTRING(CONVERT (VARCHAR(40), cr.trndat, 112),
                                                          7, 2)
                                    END AS RPTNG_DT ,
                                    SUBSTRING(CONVERT (VARCHAR(40), cr.entdat, 112),
                                              1, 4) + 'M'
                                    + SUBSTRING(CONVERT (VARCHAR(40), cr.entdat, 112),
                                                5, 2) + 'D'
                                    + SUBSTRING(CONVERT (VARCHAR(40), cr.entdat, 112),
                                                7, 2) AS POSTNG_DT ,
                                    CASE WHEN cr.trndat IS NULL
                                         THEN CONVERT (VARCHAR(40), cr.entdat, 101)
                                         ELSE CONVERT (VARCHAR(40), cr.trndat, 101)
                                    END AS TRANS_DT ,
                                    '0' AS TRANS_AMT ,
                                    ISNULL(cr.RES_R * rs.ri_per * 0.01*-1, 0) AS MVMT_AMT , /*Negative Sign for Ceded Reserves*/
                                    '0' AS TRANS_AMT_USD ,
                                    cr.RES * rs.ri_per
                                    * ISNULL(ex.ExchangeRate, 0.00) * 0.01*-1 AS MVMT_AMT_USD ,/*Negative sign for Ceded Reserves*/
                                    '1' AS AUTH_STS ,
                                    '1' AS OS_STS ,
                                    CASE WHEN ci.claim IS NULL THEN '-9999'
                                         ELSE 'PHK'
                                              + CONVERT(VARCHAR(50), LTRIM(RTRIM(c.claim)))
                                              + CONVERT(VARCHAR(10), LTRIM(RTRIM(ci.clmant)))
                                    END AS PAYEE_CD ,
                                    LTRIM(RTRIM(ISNULL(u.login_id, '-9999'))) AS CLM_USR_CD ,
                                    '0' AS AMT_RETAINED_FLAG ,
                                    CASE WHEN cr.trndat IS NULL
                                         THEN SUBSTRING(CONVERT (VARCHAR(40), cr.entdat, 112),
                                                        1, 4) + 'M'
                                              + SUBSTRING(CONVERT (VARCHAR(40), cr.entdat, 112),
                                                          5, 2)
                                         ELSE SUBSTRING(CONVERT (VARCHAR(40), cr.trndat, 112),
                                                        1, 4) + 'M'
                                              + SUBSTRING(CONVERT (VARCHAR(40), cr.trndat, 112),
                                                          5, 2)
                                    END AS Genius_TRANS_DT ,
                                    LTRIM(RTRIM(ISNULL(u.login_id, '-9999'))) AS CLM_PMT_AUTH ,
                                    '01/01/1900' AS CLM_PMT_AUTH_DATE ,
                                    '00:00:00' AS CLM_PMT_AUTH_TIME ,
                                    '0' AS CLM_TXN_ASLOB ,
                                    ISNULL(ex.ExchangeRate, 0.00) AS ClaimTransactionFXRate ,
                                    CASE WHEN c.comdat < '2015-04-01' THEN 0
                                         ELSE 0.85
                                    END AS ICP ,
                                    '-9999' AS ICPFlag ,
                                    c.policy + '_'
                                    + CAST(c.rencnt AS VARCHAR(4)) AS policycode ,
                                    6 AS loaded_by_sub_query ,
                                    c.class AS clm100_class ,
                                    c.riskgp ,
                                    d.sql_date AS transaction_date ,
                                    'HKD' AS reporting_currency_code_1 ,
                                    NULL AS reporting_currency_code_2 ,
                                    ( CASE WHEN ISNULL(RES_R, 0) = 0 THEN 0
                                           ELSE ISNULL(RES, 0) / RES_R
                                      END ) AS reporting_currency_rate_1 ,
                                    NULL AS reporting_currency_rate_2
                          FROM      AW_SRC.premium_hongkong.clm100 c
                                    JOIN AW_SRC.premium_hongkong.clm120 ci ON c.claim = ci.claim
                                    LEFT JOIN AW_SRC.premium_hongkong.uwm130 risk ON c.policy = risk.policy
                                                              AND c.endcnt = risk.endcnt
                                                              AND c.riskgp = risk.riskgp
                                                              AND c.riskno = risk.riskno
                                                              AND ci.itemno = risk.itemno
                                    LEFT JOIN AW_SRC.premium_hongkong.uwm200 ri1 ON c.policy = ri1.policy
                                    LEFT JOIN #CLMENTRY Claim_Entry ON c.claim = Claim_Entry.claim
                                    JOIN AW_SRC.premium_hongkong.#CLMRESERVE cr ON ci.claim = cr.claim
                                                              AND ci.clmant = cr.clmant
                                                              AND ci.clitem = cr.clitem
                                    JOIN AW_SRC.premium_hongkong.RI_res rs ON c.claim = rs.claim
                                    LEFT JOIN DM_DataStandard.premium.ClaimStatusMap stmap ON Claim_Entry.clstat = stmap.PremiumClaimStatusCode
                                    LEFT JOIN DM_DataStandard.premium.MovementTypeMap mvt ON cr.cpc_cd = mvt.PremiumMovementTypeCode
                                    LEFT JOIN DM_DataStandard.premium.CurrencyMap cur ON c.rescur = cur.PremiumCurrencyCode
                                    LEFT JOIN ETL.dbo.day d ON cr.trndat = d.sql_date
                                    LEFT JOIN EDW_PREPROD.dbo.LOOKUP_GENIUS_CURRENCYRATES ex ON d.accounting_period_code = ex.JoinMonth
                                                              AND ex.CurrencyCode = 'HKD'
                                    LEFT JOIN DM_DataStandard.premium.LoginUserMap u ON cr.entid = u.premium_user_id
                                    --LEFT JOIN DM_DataStandard.premium.LoginUserMap u1 ON cr.relid = u1.premium_user_id
                          WHERE     cr.trndat IS NOT NULL
                                    AND ISNULL(risk.deleted_flag, 0) != 1
                                    AND ISNULL(ri1.deleted_flag, 0) != 1
                                    AND c.policy NOT IN (
                                    SELECT  policy
                                    FROM    AW_SRC.premium_hongkong.excluded_policies )
                                    AND ( cr.trndat >= '2015-04-01'
                                          OR Claim_Entry.clstat IN ( 'O', 'R' )
                                        )
                        ) AS a;
        SET @vn_rows_processed_temp = @vn_rows_processed_temp + ROWCOUNT_BIG();
 
----------------------------------------------------------------XOl amounts------------------------------------------------
        INSERT  INTO dbo.STG_CLM_TDS_Claims_premium
                ( CLM_CD ,
                  SEC_CD ,
                  CLM_TRN_HDR_CD ,
                  CLM_TRN_AMT_CD ,
                  DIRECT_PLCY_CD ,
                  DIRECT_SECT_CD ,
                  DIRECT_SECT_DTL_CD ,
                  DIRECT_COV_CD ,
                  RI_PLCY_CD ,
                  RI_SECT_CD ,
                  RI_ATTCH_SQ ,
                  ORIG_CURR ,
                  OUTSNG_PAYMNT ,
                  OUTSNG_TYP ,
                  FGU_AMT ,
                  CLM_MVMT_TYP2 ,
                  STAT_HDR_SQ ,
                  STAT_SEC_SQ ,
                  PAYMNT_DT ,
                  ENTRY_DT ,
                  CLM_DT_PIAD_FROM ,
                  CLM_DT_PAID_TO ,
                  RPTNG_DT ,
                  POSTNG_DT ,
                  TRANS_DT ,
                  TRANS_AMT ,
                  MVMT_AMT ,
                  TRANS_AMT_USD ,
                  MVMT_AMT_USD ,
                  AUTH_STS ,
                  OS_STS ,
                  PAYEE_CD ,
                  CLM_USR_CD ,
                  AMT_RETAINED_FLAG ,
                  Genius_TRANS_DT ,
                  CLM_PMT_AUTH ,
                  CLM_PMT_AUTH_DATE ,
                  CLM_PMT_AUTH_TIME ,
                  CLM_TXN_ASLOB ,
                  ClaimTransactionFXRate ,
                  ICP ,
                  ICPFlag ,
                  policycode ,
                  loaded_by_sub_query ,
                  clm100_class ,
                  riskgp ,
                  transaction_date ,
                  source_key ,
                  reporting_currency_code_1 ,
                  reporting_currency_code_2 ,
                  reporting_currency_rate_1 ,
                  reporting_currency_rate_2
                )
                SELECT  CLM_CD ,
                        SEC_CD ,
                        CLM_TRN_HDR_CD ,
                        CLM_TRN_AMT_CD ,
                        LTRIM(RTRIM(UPPER(DIRECT_PLCY_CD))) AS DIRECT_PLCY_CD ,
                        DIRECT_SECT_CD ,
                        DIRECT_SECT_DTL_CD ,
                        DIRECT_COV_CD ,
                        RI_PLCY_CD ,
                        RI_SECT_CD ,
                        RI_ATTCH_SQ ,
                        ORIG_CURR ,
                        OUTSNG_PAYMNT ,
                        OUTSNG_TYP ,
                        FGU_AMT ,
                        CLM_MVMT_TYP2 ,
                        STAT_HDR_SQ ,
                        STAT_SEC_SQ ,
                        PAYMNT_DT ,
                        ENTRY_DT ,
                        CLM_DT_PIAD_FROM ,
                        CLM_DT_PAID_TO ,
                        RPTNG_DT ,
                        POSTNG_DT ,
                        TRANS_DT ,
                        TRANS_AMT ,
                        MVMT_AMT ,
                        TRANS_AMT_USD ,
                        MVMT_AMT_USD ,
                        AUTH_STS ,
                        OS_STS ,
                        LTRIM(RTRIM(UPPER(PAYEE_CD))) AS PAYEE_CD ,
                        CLM_USR_CD ,
                        AMT_RETAINED_FLAG ,
                        Genius_TRANS_DT ,
                        CLM_PMT_AUTH ,
                        CLM_PMT_AUTH_DATE ,
                        CLM_PMT_AUTH_TIME ,
                        CLM_TXN_ASLOB ,
                        ClaimTransactionFXRate ,
                        ICP ,
                        ICPFlag ,
                        policycode ,
                        loaded_by_sub_query ,
                        clm100_class ,
                        riskgp ,
                        transaction_date ,
                        @source_key ,
                        reporting_currency_code_1 ,
                        reporting_currency_code_2 ,
                        reporting_currency_rate_1 ,
                        reporting_currency_rate_2
                FROM    ( SELECT DISTINCT
                                    CONVERT(VARCHAR(50), LTRIM(RTRIM(c.claim)))
                                    + '-' + 'X' + '-' + 'X' + '-' + 'X' AS CLM_CD ,
                                    CONVERT(VARCHAR(50), LTRIM(RTRIM(c.claim)))
                                    + '-' + 'X' + '-' + 'X' + '-' + 'X' + '-'
                                    + '1' AS SEC_CD ,
                                    LTRIM(RTRIM(cl1.claim)) + '-' + 'X' + '-'
                                    + LTRIM(RTRIM(cl1.xolno)) + '-'
                                    + LTRIM(RTRIM(CONVERT(VARCHAR(40), cl1.trndat, 112))) AS CLM_TRN_HDR_CD ,
                                    '2' AS CLM_TRN_AMT_CD ,
                                    c.policy + '_'
                                    + CAST(c.rencnt AS VARCHAR(3)) AS DIRECT_PLCY_CD ,
                                    c.policy + '_'
                                    + CAST(c.rencnt AS VARCHAR(3)) + '_'
                                    + CAST(c.class AS VARCHAR(5)) AS DIRECT_SECT_CD ,
                                    c.policy + '_'
                                    + CAST(c.rencnt AS VARCHAR(3)) + '_'
                                    + ISNULL(CAST(c.class AS VARCHAR(5)), 0)
                                    + '_'
                                    + ISNULL(CAST(c.riskgp AS VARCHAR(5)), 0)
                                  --  + '_' + ISNULL(cur.CurrencyCode, 'Uncoded')
                                    + '_'
                                    + ISNULL(CAST(c.riskno AS VARCHAR(5)), 0) AS DIRECT_SECT_DTL_CD ,
                                    c.policy + '_'
                                    + CAST(c.rencnt AS VARCHAR(2)) + '_'
                                    + ISNULL(CAST(c.class AS VARCHAR(5)), 0)
                                    + '_'
                                    + ISNULL(CAST(c.riskgp AS VARCHAR(5)), 0)
                                  --  + '_' + ISNULL(cur.CurrencyCode, 'Uncoded')
                                    + '_'
                                    + ISNULL(CAST(c.riskno AS VARCHAR(5)), 0)
                                    + '_' + '1' AS DIRECT_COV_CD ,
                                    LTRIM(RTRIM(c.policy)) + '_'
                                    + CAST(LTRIM(RTRIM(c.rencnt)) AS VARCHAR(2)) AS RI_PLCY_CD ,
                                    LTRIM(RTRIM(c.policy)) + '_'
                                    + CAST(LTRIM(RTRIM(c.rencnt)) AS VARCHAR(2))
                                    + '_'
                                    + CAST(LTRIM(RTRIM(c.class)) AS VARCHAR(5)) AS RI_SECT_CD ,
                                    '001' AS RI_ATTCH_SQ ,
                                    'HKD' AS ORIG_CURR ,
                                    '1' AS OUTSNG_PAYMNT ,
                                    '-9999' AS OUTSNG_TYP ,
                                    '-9999' AS FGU_AMT ,
                                    'XOL' AS CLM_MVMT_TYP2 ,
                                    LTRIM(RTRIM(cl1.claim)) + '-' + 'X' + '-'
                                    + LTRIM(RTRIM(cl1.xolno)) + '-'
                                    + LTRIM(RTRIM(CONVERT(VARCHAR(40), cl1.trndat, 112))) AS STAT_HDR_SQ ,
                                    '1' AS STAT_SEC_SQ ,
                                    SUBSTRING(CONVERT (VARCHAR(40), cl1.trndat, 112),
                                              1, 4) + 'M'
                                    + SUBSTRING(CONVERT (VARCHAR(40), cl1.trndat, 112),
                                                5, 2) + 'D'
                                    + SUBSTRING(CONVERT (VARCHAR(40), cl1.trndat, 112),
                                                7, 2) AS PAYMNT_DT ,
                                    SUBSTRING(CONVERT (VARCHAR(40), cl1.entdat, 112),
                                              1, 4) + 'M'
                                    + SUBSTRING(CONVERT (VARCHAR(40), cl1.entdat, 112),
                                                5, 2) + 'D'
                                    + SUBSTRING(CONVERT (VARCHAR(40), cl1.entdat, 112),
                                                7, 2) AS ENTRY_DT ,
                                    SUBSTRING(CONVERT (VARCHAR(40), cl1.trndat, 112),
                                              1, 4) + 'M'
                                    + SUBSTRING(CONVERT (VARCHAR(40), cl1.trndat, 112),
                                                5, 2) + 'D'
                                    + SUBSTRING(CONVERT (VARCHAR(40), cl1.trndat, 112),
                                                7, 2) AS CLM_DT_PIAD_FROM ,
                                    SUBSTRING(CONVERT (VARCHAR(40), cl1.trndat, 112),
                                              1, 4) + 'M'
                                    + SUBSTRING(CONVERT (VARCHAR(40), cl1.trndat, 112),
                                                5, 2) + 'D'
                                    + SUBSTRING(CONVERT (VARCHAR(40), cl1.trndat, 112),
                                                7, 2) AS CLM_DT_PAID_TO ,
                                    SUBSTRING(CONVERT (VARCHAR(40), cl1.trndat, 112),
                                              1, 4) + 'M'
                                    + SUBSTRING(CONVERT (VARCHAR(40), cl1.trndat, 112),
                                                5, 2) + 'D'
                                    + SUBSTRING(CONVERT (VARCHAR(40), cl1.trndat, 112),
                                                7, 2) AS RPTNG_DT ,
                                    SUBSTRING(CONVERT (VARCHAR(40), cl1.entdat, 112),
                                              1, 4) + 'M'
                                    + SUBSTRING(CONVERT (VARCHAR(40), cl1.entdat, 112),
                                                5, 2) + 'D'
                                    + SUBSTRING(CONVERT (VARCHAR(40), cl1.entdat, 112),
                                                7, 2) AS POSTNG_DT ,
                                    CONVERT (VARCHAR(40), cl1.trndat, 101) AS TRANS_DT ,
                                   -1*  cl1.xoled AS TRANS_AMT , /*Introduced negative sign as these amounts are part of Ceded Transactions*/
                                    '0' AS MVMT_AMT ,
                                   -1* cl1.xoled * ISNULL(ex.ExchangeRate, 0.00) AS TRANS_AMT_USD ,/*Introduced negative sign as these amounts are part of Ceded Transactions*/
                                    '0' AS MVMT_AMT_USD ,
                                    '1' AS AUTH_STS ,
                                    '-9999' AS OS_STS ,
                                    'PHK'
                                    + CONVERT(VARCHAR(50), LTRIM(RTRIM(c.claim)))
                                    + '1' AS PAYEE_CD ,
                                    LTRIM(RTRIM(ISNULL(u.login_id, '-9999'))) AS CLM_USR_CD ,
                                    '0' AS AMT_RETAINED_FLAG ,
                                    SUBSTRING(CONVERT (VARCHAR(40), cl1.trndat, 112),
                                              1, 4) + 'M'
                                    + SUBSTRING(CONVERT (VARCHAR(40), cl1.trndat, 112),
                                                5, 2) AS Genius_TRANS_DT ,
                                    LTRIM(RTRIM(ISNULL(u.login_id, '-9999'))) AS CLM_PMT_AUTH ,
                                    '01/01/1900' AS CLM_PMT_AUTH_DATE ,
                                    '00:00:00' AS CLM_PMT_AUTH_TIME ,
                                    '0' AS CLM_TXN_ASLOB ,
                                    ISNULL(ex.ExchangeRate, 0.00) AS ClaimTransactionFXRate ,
                                    CASE WHEN c.comdat < '2015-04-01' THEN 0
                                         ELSE 0.85
                                    END AS ICP ,
                                    '-9999' AS ICPFlag ,
                                    c.policy + '_'
                                    + CAST(c.rencnt AS VARCHAR(4)) AS policycode ,
                                    7 AS loaded_by_sub_query ,
                                    c.class AS clm100_class ,
                                    c.riskgp ,
                                    d.sql_date AS transaction_date ,
                                    'HKD' AS reporting_currency_code_1 ,
                                    NULL AS reporting_currency_code_2 ,
                                    1.00000 AS reporting_currency_rate_1 ,
                                    NULL AS reporting_currency_rate_2
                          FROM      AW_SRC.premium_hongkong.clm100 c -- JOIN AW_SRC.premium_hongkong.clm120 ci ON c.claim = ci.claim
                                    LEFT JOIN AW_SRC.premium_hongkong.uwm130 risk ON c.policy = risk.policy
                                                              AND c.endcnt = risk.endcnt
                                                              AND c.riskgp = risk.riskgp
                                                              AND c.riskno = risk.riskno
                                                              AND c.itemno = risk.itemno
                                    LEFT JOIN AW_SRC.premium_hongkong.uwm200 ri1 ON c.policy = ri1.policy
                                    LEFT JOIN #CLMENTRY Claim_Entry ON c.claim = Claim_Entry.claim
                                    JOIN AW_SRC.premium_hongkong.clm101 cl1 ON c.claim = cl1.claim
                                    LEFT JOIN DM_DataStandard.premium.ClaimStatusMap stmap ON Claim_Entry.clstat = stmap.PremiumClaimStatusCode
                                    LEFT JOIN DM_DataStandard.premium.CurrencyMap cur ON c.sicurr = cur.PremiumCurrencyCode
                                    LEFT JOIN ETL.dbo.day d ON cl1.trndat = d.sql_date
                                    LEFT JOIN EDW_PREPROD.dbo.LOOKUP_GENIUS_CURRENCYRATES ex ON ex.CurrencyCode = 'HKD'
                                                              AND d.accounting_period_code = ex.JoinMonth
                                    LEFT JOIN DM_DataStandard.premium.LoginUserMap u ON cl1.entid = u.premium_user_id
                          WHERE     cl1.xoled <> '0.00'
                                    AND ISNULL(risk.deleted_flag, 0) != 1
                                    AND ISNULL(ri1.deleted_flag, 0) != 1
                                    AND c.policy NOT IN (
                                    SELECT  policy
                                    FROM    AW_SRC.premium_hongkong.excluded_policies )
                                    AND ( cl1.trndat >= '2015-04-01'
                                          OR Claim_Entry.clstat IN ( 'O', 'R' )
                                        )
                        ) AS a;

        SET @vn_rows_processed_temp = @vn_rows_processed_temp + ROWCOUNT_BIG();
						    
-------------------------------------------------Subrogation Recovery Amounts----------------------------------------------
        INSERT  INTO dbo.STG_CLM_TDS_Claims_premium
                ( CLM_CD ,
                  SEC_CD ,
                  CLM_TRN_HDR_CD ,
                  CLM_TRN_AMT_CD ,
                  DIRECT_PLCY_CD ,
                  DIRECT_SECT_CD ,
                  DIRECT_SECT_DTL_CD ,
                  DIRECT_COV_CD ,
                  RI_PLCY_CD ,
                  RI_SECT_CD ,
                  RI_ATTCH_SQ ,
                  ORIG_CURR ,
                  OUTSNG_PAYMNT ,
                  OUTSNG_TYP ,
                  FGU_AMT ,
                  CLM_MVMT_TYP2 ,
                  STAT_HDR_SQ ,
                  STAT_SEC_SQ ,
                  PAYMNT_DT ,
                  ENTRY_DT ,
                  CLM_DT_PIAD_FROM ,
                  CLM_DT_PAID_TO ,
                  RPTNG_DT ,
                  POSTNG_DT ,
                  TRANS_DT ,
                  TRANS_AMT ,
                  MVMT_AMT ,
                  TRANS_AMT_USD ,
                  MVMT_AMT_USD ,
                  AUTH_STS ,
                  OS_STS ,
                  PAYEE_CD ,
                  CLM_USR_CD ,
                  AMT_RETAINED_FLAG ,
                  Genius_TRANS_DT ,
                  CLM_PMT_AUTH ,
                  CLM_PMT_AUTH_DATE ,
                  CLM_PMT_AUTH_TIME ,
                  CLM_TXN_ASLOB ,
                  ClaimTransactionFXRate ,
                  ICP ,
                  ICPFlag ,
                  policycode ,
                  loaded_by_sub_query ,
                  clm100_class ,
                  riskgp ,
                  transaction_date ,
                  source_key ,
                  reporting_currency_code_1 ,
                  reporting_currency_code_2 ,
                  reporting_currency_rate_1 ,
                  reporting_currency_rate_2
                )
                SELECT  CLM_CD ,
                        SEC_CD ,
                        CLM_TRN_HDR_CD ,
                        CLM_TRN_AMT_CD ,
                        LTRIM(RTRIM(UPPER(DIRECT_PLCY_CD))) AS DIRECT_PLCY_CD ,
                        DIRECT_SECT_CD ,
                        DIRECT_SECT_DTL_CD ,
                        DIRECT_COV_CD ,
                        RI_PLCY_CD ,
                        RI_SECT_CD ,
                        RI_ATTCH_SQ ,
                        ORIG_CURR ,
                        OUTSNG_PAYMNT ,
                        OUTSNG_TYP ,
                        FGU_AMT ,
                        CLM_MVMT_TYP2 ,
                        STAT_HDR_SQ ,
                        STAT_SEC_SQ ,
                        PAYMNT_DT ,
                        ENTRY_DT ,
                        CLM_DT_PIAD_FROM ,
                        CLM_DT_PAID_TO ,
                        RPTNG_DT ,
                        POSTNG_DT ,
                        TRANS_DT ,
                        TRANS_AMT ,
                        MVMT_AMT ,
                        TRANS_AMT_USD ,
                        MVMT_AMT_USD ,
                        AUTH_STS ,
                        OS_STS ,
                        LTRIM(RTRIM(UPPER(PAYEE_CD))) AS PAYEE_CD ,
                        CLM_USR_CD ,
                        AMT_RETAINED_FLAG ,
                        Genius_TRANS_DT ,
                        CLM_PMT_AUTH ,
                        CLM_PMT_AUTH_DATE ,
                        CLM_PMT_AUTH_TIME ,
                        CLM_TXN_ASLOB ,
                        ClaimTransactionFXRate ,
                        ICP ,
                        ICPFlag ,
                        policycode ,
                        loaded_by_sub_query ,
                        clm100_class ,
                        riskgp ,
                        transaction_date ,
                        @source_key ,
                        reporting_currency_code_1 ,
                        reporting_currency_code_2 ,
                        reporting_currency_rate_1 ,
                        reporting_currency_rate_2
                FROM    ( SELECT DISTINCT
                                    CASE WHEN ci.loss = ' '
                                         THEN CONVERT(VARCHAR(50), LTRIM(RTRIM(c.claim)))
                                              + '-'
                                              + CONVERT(VARCHAR(10), LTRIM(RTRIM(ci.clmant)))
                                              + '-' + 'X' + '-' + 'X'
                                         WHEN ci.loss2 = ' '
                                         THEN CONVERT(VARCHAR(50), LTRIM(RTRIM(c.claim)))
                                              + '-'
                                              + CONVERT(VARCHAR(10), LTRIM(RTRIM(ci.clmant)))
                                              + '-'
                                              + CONVERT(VARCHAR(10), LTRIM(RTRIM(ci.loss)))
                                              + '-' + 'X'
                                         ELSE CONVERT(VARCHAR(50), LTRIM(RTRIM(c.claim)))
                                              + '-'
                                              + CONVERT(VARCHAR(10), LTRIM(RTRIM(ci.clmant)))
                                              + '-'
                                              + CONVERT(VARCHAR(10), LTRIM(RTRIM(ci.loss)))
                                              + '-'
                                              + CONVERT(VARCHAR(10), LTRIM(RTRIM(ci.loss2)))
                                    END AS CLM_CD ,
                                    CASE WHEN ci.loss = ' '
                                         THEN CONVERT(VARCHAR(50), LTRIM(RTRIM(c.claim)))
                                              + '-'
                                              + CONVERT(VARCHAR(10), LTRIM(RTRIM(ci.clmant)))
                                              + '-' + 'X' + '-' + 'X' + '-'
                                              + CONVERT(VARCHAR(10), LTRIM(RTRIM(ci.clitem)))
                                         WHEN ci.loss2 = ' '
                                         THEN CONVERT(VARCHAR(50), LTRIM(RTRIM(c.claim)))
                                              + '-'
                                              + CONVERT(VARCHAR(10), LTRIM(RTRIM(ci.clmant)))
                                              + '-'
                                              + CONVERT(VARCHAR(10), LTRIM(RTRIM(ci.loss)))
                                              + '-' + 'X' + '-'
                                              + CONVERT(VARCHAR(10), LTRIM(RTRIM(ci.clitem)))
                                         ELSE CONVERT(VARCHAR(50), LTRIM(RTRIM(c.claim)))
                                              + '-'
                                              + CONVERT(VARCHAR(10), LTRIM(RTRIM(ci.clmant)))
                                              + '-'
                                              + CONVERT(VARCHAR(10), LTRIM(RTRIM(ci.loss)))
                                              + '-'
                                              + CONVERT(VARCHAR(10), LTRIM(RTRIM(ci.loss2)))
                                              + '-'
                                              + CONVERT(VARCHAR(10), LTRIM(RTRIM(ci.clitem)))
                                    END AS SEC_CD ,
                                    CASE WHEN cl4.insref = ' '
                                         THEN LTRIM(RTRIM(cl4.claim)) + '-'
                                              + 'X' + '-'
                                              + LTRIM(RTRIM(cl4.Name))
                                         ELSE LTRIM(RTRIM(cl4.claim)) + '-'
                                              + LTRIM(RTRIM(cl4.insref)) + '-'
                                              + LTRIM(RTRIM(cl4.Name))
                                    END AS CLM_TRN_HDR_CD ,
                                    '2' AS CLM_TRN_AMT_CD ,
                                    c.policy + '_'
                                    + CAST(c.rencnt AS VARCHAR(3)) AS DIRECT_PLCY_CD ,
                                    c.policy + '_'
                                    + CAST(c.rencnt AS VARCHAR(3)) + '_'
                                    + CAST(c.class AS VARCHAR(5)) AS DIRECT_SECT_CD ,
                                    c.policy + '_'
                                    + CAST(c.rencnt AS VARCHAR(3)) + '_'
                                    + ISNULL(CAST(c.class AS VARCHAR(5)), 0)
                                    + '_'
                                    + ISNULL(CAST(c.riskgp AS VARCHAR(5)), 0)
                                --    + '_' + ISNULL(cur.CurrencyCode, 'Uncoded')
                                    + '_'
                                    + ISNULL(CAST(c.riskno AS VARCHAR(5)), 0) AS DIRECT_SECT_DTL_CD ,
                                    c.policy + '_'
                                    + CAST(c.rencnt AS VARCHAR(2)) + '_'
                                    + ISNULL(CAST(c.class AS VARCHAR(5)), 0)
                                    + '_'
                                    + ISNULL(CAST(c.riskgp AS VARCHAR(5)), 0)
                                 --   + '_' + ISNULL(cur.CurrencyCode, 'Uncoded')
                                    + '_'
                                    + ISNULL(CAST(c.riskno AS VARCHAR(5)), 0)
                                    + '_'
                                    + ISNULL(CAST(ci.itemno AS VARCHAR(5)), 0) AS DIRECT_COV_CD ,
                                    LTRIM(RTRIM(c.policy)) + '_'
                                    + CAST(LTRIM(RTRIM(c.rencnt)) AS VARCHAR(2)) AS RI_PLCY_CD ,
                                    LTRIM(RTRIM(c.policy)) + '_'
                                    + CAST(LTRIM(RTRIM(c.rencnt)) AS VARCHAR(2))
                                    + '_'
                                    + CAST(LTRIM(RTRIM(c.class)) AS VARCHAR(5)) AS RI_SECT_CD ,
                                    '001' AS RI_ATTCH_SQ ,
                                    'HKD' AS ORIG_CURR ,
                                    '1' AS OUTSNG_PAYMNT ,
                                    '-9999' AS OUTSNG_TYP ,
                                    '-9999' AS FGU_AMT ,
                                    'SUB' AS CLM_MVMT_TYP2 ,
                                    CASE WHEN cl4.insref = ' '
                                         THEN LTRIM(RTRIM(cl4.claim)) + '-'
                                              + 'X' + '-'
                                              + LTRIM(RTRIM(cl4.Name))
                                         ELSE LTRIM(RTRIM(cl4.claim)) + '-'
                                              + LTRIM(RTRIM(cl4.insref)) + '-'
                                              + LTRIM(RTRIM(cl4.Name))
                                    END AS STAT_HDR_SQ ,
                                    '1' AS STAT_SEC_SQ ,
                                    CASE WHEN cl4.entdat IS NULL
                                         THEN '1900M01D01'
                                         ELSE SUBSTRING(CONVERT (VARCHAR(40), cl4.entdat, 112),
                                                        1, 4) + 'M'
                                              + SUBSTRING(CONVERT (VARCHAR(40), cl4.entdat, 112),
                                                          5, 2) + 'D'
                                              + SUBSTRING(CONVERT (VARCHAR(40), cl4.entdat, 112),
                                                          7, 2)
                                    END AS PAYMNT_DT ,
                                    SUBSTRING(CONVERT (VARCHAR(40), cl4.entdat, 112),
                                              1, 4) + 'M'
                                    + SUBSTRING(CONVERT (VARCHAR(40), cl4.entdat, 112),
                                                5, 2) + 'D'
                                    + SUBSTRING(CONVERT (VARCHAR(40), cl4.entdat, 112),
                                                7, 2) AS ENTRY_DT ,
                                    CASE WHEN cl4.entdat IS NULL
                                         THEN '1900M01D01'
                                         ELSE SUBSTRING(CONVERT (VARCHAR(40), cl4.entdat, 112),
                                                        1, 4) + 'M'
                                              + SUBSTRING(CONVERT (VARCHAR(40), cl4.entdat, 112),
                                                          5, 2) + 'D'
                                              + SUBSTRING(CONVERT (VARCHAR(40), cl4.entdat, 112),
                                                          7, 2)
                                    END AS CLM_DT_PIAD_FROM ,
                                    CASE WHEN cl4.entdat IS NULL
                                         THEN '1900M01D01'
                                         ELSE SUBSTRING(CONVERT (VARCHAR(40), cl4.entdat, 112),
                                                        1, 4) + 'M'
                                              + SUBSTRING(CONVERT (VARCHAR(40), cl4.entdat, 112),
                                                          5, 2) + 'D'
                                              + SUBSTRING(CONVERT (VARCHAR(40), cl4.entdat, 112),
                                                          7, 2)
                                    END AS CLM_DT_PAID_TO ,
                                    CASE WHEN cl4.entdat IS NULL
                                         THEN '1900M01D01'
                                         ELSE SUBSTRING(CONVERT (VARCHAR(40), cl4.entdat, 112),
                                                        1, 4) + 'M'
                                              + SUBSTRING(CONVERT (VARCHAR(40), cl4.entdat, 112),
                                                          5, 2) + 'D'
                                              + SUBSTRING(CONVERT (VARCHAR(40), cl4.entdat, 112),
                                                          7, 2)
                                    END AS RPTNG_DT ,
                                    SUBSTRING(CONVERT (VARCHAR(40), cl4.entdat, 112),
                                              1, 4) + 'M'
                                    + SUBSTRING(CONVERT (VARCHAR(40), cl4.entdat, 112),
                                                5, 2) + 'D'
                                    + SUBSTRING(CONVERT (VARCHAR(40), cl4.entdat, 112),
                                                7, 2) AS POSTNG_DT ,
                                    CASE WHEN cl4.entdat IS NULL
                                         THEN CONVERT (VARCHAR(40), cl4.entdat, 101)
                                         ELSE CONVERT (VARCHAR(40), cl4.entdat, 101)
                                    END AS TRANS_DT ,
                                    -1* cl4.Recover AS TRANS_AMT , /*Introduced negative sign as these amounts are part of Ceded Transactions*/
                                    '0' AS MVMT_AMT ,
                                    -1* cl4.Recover * ISNULL(ex.ExchangeRate, 0.00) AS TRANS_AMT_USD , /*Introduced negative sign as these amounts are part of Ceded Transactions*/
                                    '0' AS MVMT_AMT_USD ,
                                    '1' AS AUTH_STS ,
                                    '-9999' AS OS_STS ,
                                    CASE WHEN ci.claim IS NULL THEN '-9999'
                                         ELSE 'PHK'
                                              + CONVERT(VARCHAR(50), LTRIM(RTRIM(c.claim)))
                                              + CONVERT(VARCHAR(10), LTRIM(RTRIM(ci.clmant)))
                                    END AS PAYEE_CD ,
                                    LTRIM(RTRIM(ISNULL(u.login_id, '-9999'))) AS CLM_USR_CD ,
                                    '0' AS AMT_RETAINED_FLAG ,
                                    CASE WHEN cl4.entdat IS NULL
                                         THEN SUBSTRING(CONVERT (VARCHAR(40), cl4.entdat, 112),
                                                        1, 4) + 'M'
                                              + SUBSTRING(CONVERT (VARCHAR(40), cl4.entdat, 112),
                                                          5, 2)
                                         ELSE SUBSTRING(CONVERT (VARCHAR(40), cl4.entdat, 112),
                                                        1, 4) + 'M'
                                              + SUBSTRING(CONVERT (VARCHAR(40), cl4.entdat, 112),
                                                          5, 2)
                                    END AS Genius_TRANS_DT ,
                                    LTRIM(RTRIM(ISNULL(u.login_id, '-9999'))) AS CLM_PMT_AUTH ,
                                    '01/01/1900' AS CLM_PMT_AUTH_DATE ,
                                    '00:00:00' AS CLM_PMT_AUTH_TIME ,
                                    '0' AS CLM_TXN_ASLOB ,
                                    ISNULL(ex.ExchangeRate, 0.00) AS ClaimTransactionFXRate ,
                                    CASE WHEN c.comdat < '2015-04-01' THEN 0
                                         ELSE 0.85
                                    END AS ICP ,
                                    '-9999' AS ICPFlag ,
                                    c.policy + '_'
                                    + CAST(c.rencnt AS VARCHAR(4)) AS policycode ,
                                    8 AS loaded_by_sub_query ,
                                    c.class AS clm100_class ,
                                    c.riskgp ,
                                    d.sql_date AS transaction_date ,
                                    'HKD' AS reporting_currency_code_1 ,
                                    NULL AS reporting_currency_code_2 ,
                                    1.00000 AS reporting_currency_rate_1 ,
                                    NULL AS reporting_currency_rate_2
                          FROM      AW_SRC.premium_hongkong.clm100 c
                                    JOIN #CLMSUB ci ON c.claim = ci.claim
                                    LEFT JOIN AW_SRC.premium_hongkong.uwm130 risk ON c.policy = risk.policy
                                                              AND c.endcnt = risk.endcnt
                                                              AND c.riskgp = risk.riskgp
                                                              AND c.riskno = risk.riskno
                                                              AND ci.itemno = risk.itemno
                                    LEFT JOIN AW_SRC.premium_hongkong.uwm200 ri1 ON c.policy = ri1.policy
                                    LEFT JOIN #CLMENTRY Claim_Entry ON c.claim = Claim_Entry.claim
                                    JOIN AW_SRC.premium_hongkong.clm140 cl4 ON c.claim = cl4.claim
                                    LEFT JOIN DM_DataStandard.premium.ClaimStatusMap stmap ON Claim_Entry.clstat = stmap.PremiumClaimStatusCode
                                    LEFT JOIN DM_DataStandard.premium.CurrencyMap cur ON c.sicurr = cur.PremiumCurrencyCode
                                    LEFT JOIN ETL.dbo.day d ON cl4.entdat = d.sql_date
                                    LEFT JOIN EDW_PREPROD.dbo.LOOKUP_GENIUS_CURRENCYRATES ex ON ex.CurrencyCode = 'HKD'
                                                              AND d.accounting_period_code = ex.JoinMonth
                                    LEFT JOIN DM_DataStandard.premium.LoginUserMap u ON cl4.usrid = u.premium_user_id
                          WHERE     cl4.Recover <> '0.00'
                                    AND ISNULL(risk.deleted_flag, 0) != 1
                                    AND ISNULL(ri1.deleted_flag, 0) != 1
                                    AND c.policy NOT IN (
                                    SELECT  policy
                                    FROM    AW_SRC.premium_hongkong.excluded_policies )
                                    AND ( cl4.entdat > = '2015-04-01'
                                          OR Claim_Entry.clstat IN ( 'O', 'R' )
                                        )
                        ) AS a;	
										
        SET @vn_rows_processed_temp = @vn_rows_processed_temp + ROWCOUNT_BIG();
								

--Santosh - Following assignment will take care of all the row count for each inserts which are updated in the @vn_rows_processed_temp variable.
--SET @vn_rows_processed = ROWCOUNT_BIG();
        SET @vn_rows_processed = @vn_rows_processed_temp;
				
        UPDATE  dbo.STG_CLM_TDS_Claims_premium
        SET     policycode = REPLACE(policycode, ' ', '') ,
                DIRECT_PLCY_CD = REPLACE(DIRECT_PLCY_CD, ' ', '') ,
                DIRECT_SECT_CD = REPLACE(DIRECT_SECT_CD, ' ', '') ,
                DIRECT_SECT_DTL_CD = REPLACE(DIRECT_SECT_DTL_CD, ' ', '') ,
                DIRECT_COV_CD = REPLACE(DIRECT_COV_CD, ' ', ''); 					
		
		/*-------------------------------------------------------------------*/
								--Logic to handle/derive accounting dates for PRE & POST acquisition transactions--
				--for POST acquisition data--
        UPDATE  c
        SET     c.TRANS_DT = CONVERT(VARCHAR(10), f.new_transaction_date, 101) ,--transaction date
                c.Genius_TRANS_DT = ap.kalido_join_date , --accounting period code
                c.ENTRY_DT = d.kalido_join_date
        FROM    EDW_Staging.dbo.STG_CLM_TDS_Claims_premium c
                LEFT JOIN ETL.dbo.day d ON d.sql_date = c.transaction_date
                CROSS APPLY AW_STG.dbo.get_transaction_date(c.transaction_date,'1900-01-01') f
                LEFT JOIN EDW_PREPROD.dbo.accounting_periods ap ON ap.accounting_period_key = f.accounting_period_key
        WHERE   c.source_key = @source_key
                AND c.transaction_date >= '2015-04-01';
				
				--for PRE acquisition data (to be removed after 1st load or historical data load since it will not be applicable for delta loads)-- 
        UPDATE  c
        SET     c.Genius_TRANS_DT = ap.kalido_join_date , --accounting period code
                c.ENTRY_DT = d.kalido_join_date
        FROM    EDW_Staging.dbo.STG_CLM_TDS_Claims_premium c
                LEFT JOIN ETL.dbo.day d ON d.sql_date = CAST(c.TRANS_DT AS DATETIME)
                LEFT JOIN EDW_PREPROD.dbo.accounting_periods ap ON ap.accounting_period_key = d.premium_accounting_period_key
        WHERE   c.source_key = @source_key
                AND c.transaction_date < '2015-04-01';

        UPDATE  EDW_Staging.dbo.STG_CLM_TDS_Claims_premium
        SET     hash_byte_audit_number = CAST(HASHBYTES('MD5',
                                                        CONCAT(CLM_TRN_HDR_CD,
                                                              SEC_CD, TRANS_DT,
                                                              TRANS_AMT,
                                                              MVMT_AMT,
                                                              POSTNG_DT,
                                                              PAYEE_CD,
                                                              CLM_USR_CD)) AS VARCHAR(32)),
				concatenated_audit_string=CONCAT(CLM_TRN_HDR_CD,
                                                              SEC_CD, TRANS_DT,
                                                              TRANS_AMT,
                                                              MVMT_AMT,
                                                              POSTNG_DT,
                                                              PAYEE_CD,
                                                              CLM_USR_CD)

        WHERE   source_key = @source_key;


	
		/*Gather info for etl_controller*/
			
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

