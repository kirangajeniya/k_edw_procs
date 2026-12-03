-- Database: EDW_Staging
-- Schema: dbo
-- Procedure: usp_load_stg_tds_claims_premium_LB


CREATE PROCEDURE dbo.usp_load_stg_tds_claims_premium_LB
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

		/***********************************Claims to load into EDW**********************************
		DECLARE @load_from_date DATE ;
		SELECT CAST(DATEADD(DD,-bc.control_value_int,GETDATE()) AS DATE) FROM EDW_PREPROD.edw2.build_control bc WHERE bc.control_name = 'premium_days_to_stage'
		PRINT @load_from_date
		
		IF OBJECT_ID('tempdb.dbo.#claims_to_load') IS NOT NULL		
		DROP TABLE #claims_to_load

		CREATE TABLE #claims_to_load 
		(claim VARCHAR(20) NOT NULL);

		INSERT INTO #claims_to_load
		(
		    claim
		)
		SELECT DISTINCT c.claim
		FROM	AW_SRC.premium_labuan.clm100 c
				LEFT JOIN AW_SRC.premium_labuan.Clm130 gp ON c.claim = gp.claim
				LEFT JOIN AW_SRC.premium_labuan.Clm131 gr ON c.claim = gr.claim
				LEFT JOIN AW_SRC.premium_labuan.clm301 cp ON c.claim = cp.claim
				LEFT JOIN AW_SRC.premium_labuan.Clm300 cr ON c.claim = cr.claim
				LEFT JOIN AW_SRC.premium_labuan.clm102 cs ON cs.claim = c.claim
		WHERE	(
				  CAST(c.entdat AS DATE) >= @load_from_date
				  OR CAST(ISNULL(gp.trndat, gp.entdat) AS DATE) >= @load_from_date
				  OR CAST(ISNULL(gr.trndat, gr.entdat) AS DATE) >= @load_from_date
				  OR CAST(ISNULL(cp.trndat, cp.entdat) AS DATE) >= @load_from_date
				  OR CAST(cr.entdat AS DATE) >= @load_from_date
				  OR cs.entdat >= @load_from_date
				);
		CREATE INDEX IX_claims_to_load ON #claims_to_load (claim);*/

		
		--dataset for Ceded reserves based on the Gross reserves and the participant allocation--
			IF EXISTS ( SELECT  *
                    FROM    tempdb.dbo.sysobjects
                    WHERE   id = OBJECT_ID('TEMPDB.DBO.#ceded_reserves'))
            DROP TABLE #ceded_reserves;

			SELECT * INTO #ceded_reserves FROM (
			SELECT  cr.claim ,
					cr.csftq ,
					cr.rico ,
					(cr.risi_p/100) AS risi_p ,
					CAST(0 AS NUMERIC(10,6)) AS w_risi_p ,
					cr.vcount ,
					cr.entdat ,
					cr.entdat AS start_date,
					CAST(NULL AS DATE) AS end_date,
					RANK() OVER ( PARTITION BY cr.claim, cr.csftq, cr.entdat ORDER BY cr.vcount DESC ) AS is_latest, --to consider latest vcount
					RANK() OVER ( PARTITION BY cr.claim, cr.csftq, cr.rico ORDER BY cr.entdat DESC ) AS is_current
			FROM    AW_SRC.premium_labuan.Clm300 cr
			) cr
			WHERE cr.is_latest =1;

            UPDATE  cr
            SET     cr.end_date = ISNULL(DATEADD(dd, -1, cr1.entdat),'9999-12-31')
            FROM    #ceded_reserves cr
                    LEFT JOIN #ceded_reserves cr1 ON cr1.claim = cr.claim
                                                     AND cr1.csftq = cr.csftq
                                                     AND cr.is_current = cr1.is_current-1
			
            UPDATE  cr
            SET     cr.w_risi_p = w.risi_p
            FROM    #ceded_reserves cr
                    INNER JOIN ( SELECT cr.claim ,
										cr.entdat ,
                                        SUM(cr1.risi_p) AS risi_p
                                 FROM   AW_SRC.premium_labuan.clm300 cr
                                        LEFT JOIN #ceded_reserves cr1 ON cr1.claim = cr.claim
                                                              AND cr1.rico = cr.rico
                                 WHERE  cr.csftq != 'W'
                                        AND cr.entdat BETWEEN cr1.start_date AND cr1.end_date
                                 GROUP BY cr.claim ,
										cr.entdat
                               ) w ON w.claim = cr.claim
                                      AND w.entdat BETWEEN start_date AND end_date
			WHERE	cr.csftq = 'W'
		--verified the logic ON claims SLE1500031 ,SLE1400026

        DECLARE @source_key TINYINT;
        SELECT  @source_key = source_key
        FROM    Insight.dbo.sources
        WHERE   source_name = 'PREMIUM LABUAN';
        
		TRUNCATE TABLE EDW_Staging.dbo.STG_CLM_TDS_Claims_premium WITH(PARTITIONS($PARTITION.pf_BySourceKey(@source_key)))

		--Following variable is created for storing the row count for each insert for audit purpose.

        DECLARE @vn_rows_processed_temp BIGINT;
        SET @vn_rows_processed_temp = 0;

		INSERT  INTO dbo.stg_clm_tds_claims_premium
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
                  reporting_currency_rate_2 ,
				  PARTICIPANT_CD ,
				  PARTICIPANTSHAREOFWHOLE,
				  PAYMENTMETHOD,
		          PAYMENTDELIVERYTYPE
                )
				
				--------------------------Gross Payments--------------------------
                SELECT              CASE WHEN ci.loss = ' '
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
                                    LTRIM(RTRIM(cl3.claim)) + '-' + 'GP' + '-'
                                    + LTRIM(RTRIM(CONVERT(VARCHAR(10), cl3.clmant))) + '-'
                                    + LTRIM(RTRIM(CONVERT(VARCHAR(10), cl3.clitem))) + '-' 
									+ LTRIM(RTRIM(cl3.cpc_cd)) + '-'
                                    + LTRIM(RTRIM(cl3.trnty1)) + '-'
                                    + LTRIM(RTRIM(cl3.branch)) + '-'
                                    + LTRIM(RTRIM(cl3.docno)) AS CLM_TRN_HDR_CD ,
                                    '1' AS CLM_TRN_AMT_CD ,
                                    c.policy + '_' + CAST(c.rencnt AS VARCHAR(3)) AS DIRECT_PLCY_CD ,
                                    c.policy + '_' + CAST(c.rencnt AS VARCHAR(3)) + '_' + CAST(c.class AS VARCHAR(5)) AS DIRECT_SECT_CD ,
                                    c.policy + '_' + CAST(c.rencnt AS VARCHAR(3)) + '_' + ISNULL(CAST(c.class AS VARCHAR(5)), 0) + '_' + c.prfcde AS DIRECT_SECT_DTL_CD ,
									'forcing join at PSD' DIRECT_COV_CD ,
                                    '-9999' AS RI_PLCY_CD ,
                                    '-9999' AS RI_SECT_CD ,
                                    '-9999' AS RI_ATTCH_SQ ,
                                    cur.CurrencyCode AS ORIG_CURR ,
                                    '1' AS OUTSNG_PAYMNT ,
                                    '-9999' AS OUTSNG_TYP ,
                                    '-9999' AS FGU_AMT ,
                                    ISNULL(mvt.MovementTypeCode, '-9999') AS CLM_MVMT_TYP2 ,

                                    LTRIM(RTRIM(cl3.claim)) + '-' + 'GP' + '-'
                                    + LTRIM(RTRIM(CONVERT(VARCHAR(10), cl3.clmant))) + '-'
                                    + LTRIM(RTRIM(CONVERT(VARCHAR(10), cl3.clitem))) + '-'
									+ LTRIM(RTRIM(cl3.cpc_cd)) + '-'
                                    + LTRIM(RTRIM(cl3.trnty1)) + '-'
                                    + LTRIM(RTRIM(cl3.branch)) + '-'
                                    + LTRIM(RTRIM(cl3.docno)) AS STAT_HDR_SQ ,
									'1' AS STAT_SEC_SQ ,
                                    d.kalido_join_date AS PAYMNT_DT ,
                                    e.kalido_join_date AS ENTRY_DT ,
                                    d.kalido_join_date AS CLM_DT_PIAD_FROM ,
                                    d.kalido_join_date AS CLM_DT_PAID_TO ,
                                    d.kalido_join_date AS RPTNG_DT ,
                                    e.kalido_join_date AS POSTNG_DT ,
                                    CONVERT (VARCHAR(40), cl3.trndat, 101) AS TRANS_DT ,
                                    cl3.net_d AS TRANS_AMT ,
									'0' AS MVMT_AMT ,
                                    cl3.net_d * (CASE WHEN cl3.curcod = 'USD' THEN 1 ELSE ex1.ExchangeRate END) AS TRANS_AMT_USD ,
                                    '0' AS MVMT_AMT_USD ,
                                    CASE WHEN cl3.releas = '0' THEN '0'
                                         WHEN cl3.releas = '1' THEN '1'
                                    END AS AUTH_STS ,
                                    '-9999' AS OS_STS ,
                                    'PLB' + cl5.docno + cl5.trnty1
                                    + ISNULL(LTRIM(RTRIM(CONVERT(VARCHAR(40), cl5.trndat, 112))),
                                             '') AS PAYEE_CD ,
                                    LTRIM(RTRIM(ISNULL(u.login_id, '-9999'))) AS CLM_USR_CD ,
                                    '0' AS AMT_RETAINED_FLAG ,
                                    LEFT(d.kalido_join_date,7) AS Genius_TRANS_DT ,
                                    CASE WHEN cl3.relid = ' '
                                         THEN LTRIM(RTRIM(ISNULL(u.login_id,
                                                              '-9999')))
                                         ELSE LTRIM(RTRIM(ISNULL(u1.login_id,
                                                              '-9999')))
                                    END AS CLM_PMT_AUTH ,
                                    '01/01/1900' AS CLM_PMT_AUTH_DATE ,
                                    '00:00:00' AS CLM_PMT_AUTH_TIME ,
                                    '0' AS CLM_TXN_ASLOB ,
                                    (CASE WHEN cl3.curcod = 'USD' THEN 1 ELSE ex1.ExchangeRate END) AS ClaimTransactionFXRate ,
                                    CASE WHEN c.comdat < '2015-04-01' THEN 0 ELSE 0.85 END AS ICP ,
                                    '-9999' AS ICPFlag ,
                                    c.policy + '_'
                                    + CAST(c.rencnt AS VARCHAR(4)) AS policycode ,
                                    1 AS loaded_by_sub_query ,
                                    c.class AS clm100_class ,
                                    c.riskgp ,
                                    d.sql_date AS transaction_date ,
									@source_key AS source_key ,
                                    NULL AS reporting_currency_code_1 ,
                                    NULL AS reporting_currency_code_2 ,
                                    NULL AS reporting_currency_rate_1 ,
                                    NULL AS reporting_currency_rate_2 ,
									'-9999' AS PARTICIPANT_CD ,
									NULL AS PARTICIPANTSHAREOFWHOLE,
									CASE WHEN cl5.chqgiro = 'C' THEN 'CHEQUE' 
										WHEN cl5.chqgiro = 'G' THEN 'GIRO' 
										WHEN cl5.chqgiro = 'I' THEN 'ID' 
										WHEN cl5.chqgiro = 'U' THEN 'UEN' 
										WHEN ISNULL(cl5.chqgiro,'') <> '' THEN cl5.chqgiro
										WHEN cl3.trnty1 = 'W' THEN 'DRN'
										WHEN cl3.trnty1 = 'X' THEN 'CRN'
										WHEN cl3.trnty1 = 'Y' AND cl3.cpc_cd NOT IN ('RE','RO','RP','RS','RW') THEN 'RECEIPT'
										WHEN cl3.trnty1 = 'Z' AND cl5.bankno NOT IN ('50','59','5C') THEN 'TT'		
										WHEN cl3.trnty1 = 'Z'  AND cl5.ref LIKE '%TT PAYMENT%' THEN 'TT'				
										WHEN cl3.trnty1 = 'Z'  AND cl5.bankno = '50' THEN 'CHEQUE'
										ELSE cl5.chqgiro
								   END AS PAYMENTMETHOD,
								   CASE WHEN cl5.chqgiro = 'C' THEN 'CHEQUE' 
										WHEN cl5.chqgiro = 'G' THEN 'GIRO' 
										WHEN cl5.chqgiro = 'I' THEN 'ID' 
										WHEN cl5.chqgiro = 'U' THEN 'UEN' 
										WHEN ISNULL(cl5.chqgiro,'') <> '' THEN cl5.chqgiro
										WHEN cl3.trnty1 = 'W' THEN 'DRN'
										WHEN cl3.trnty1 = 'X' THEN 'CRN'
										WHEN cl3.trnty1 = 'Y' AND cl3.cpc_cd NOT IN ('RE','RO','RP','RS','RW') THEN cl5.bankno
										WHEN cl3.trnty1 = 'Z' THEN cl5.bankno
										ELSE cl5.chqGIRO
								   END AS PAYMENTDELIVERYTYPE
                          FROM      
									AW_SRC.premium_labuan.clm130 cl3
									INNER JOIN AW_SRC.premium_labuan.clm100 c ON c.claim = cl3.claim
                                    INNER JOIN AW_SRC.premium_labuan.clm120 ci ON ci.claim = c.claim AND ci.clitem = cl3.clitem AND ci.clmant = cl3.clmant
                                    LEFT JOIN AW_SRC.premium_labuan.clm200 cl5 ON cl3.docno = cl5.docno AND cl3.trnty1 = cl5.trnty1
                                    LEFT JOIN DM_DataStandard.premium.MovementTypeMap mvt ON cl3.cpc_cd = mvt.PremiumMovementTypeCode
                                    LEFT JOIN DM_DataStandard.premium.CurrencyMap cur ON cl3.curcod = cur.PremiumCurrencyCode
                                    LEFT JOIN ETL.dbo.day d ON cl3.trndat = d.sql_date
									LEFT JOIN ETL.dbo.day e ON cl3.entdat = e.sql_date
                                    CROSS APPLY AW_STG.dbo.get_transaction_date_edw2 (d.sql_date,'1900-01-01') gap
									LEFT JOIN EDW_PREPROD.dbo.accounting_periods ap ON ap.accounting_period_key = gap.accounting_period_key
                                    LEFT JOIN EDW_PREPROD.dbo.lookup_genius_currencyrates ex1 ON ex1.JoinMonth = ap.accounting_period_code AND ex1.CurrencyCode = cur.CurrencyCode COLLATE Latin1_General_CI_AI
                                    LEFT JOIN DM_DataStandard.premium.LoginUserMap u ON cl3.entid = u.premium_user_id
                                    LEFT JOIN DM_DataStandard.premium.LoginUserMap u1 ON cl3.relid = u1.premium_user_id
                      WHERE			cl3.reldat IS NOT NULL
                                    AND cl3.net_d != 0.00
 
						UNION ALL
						-----------------------------------Gross Payments Reversals= O/S Gross Reserves-------------------------------------
						SELECT 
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
                                    LTRIM(RTRIM(cl3.claim)) + '-' + 'GPR' + '-'
                                    + LTRIM(RTRIM(CONVERT(VARCHAR(10), cl3.clmant))) + '-'
                                    + LTRIM(RTRIM(CONVERT(VARCHAR(10), cl3.clitem))) + '-' 
									+ LTRIM(RTRIM(cl3.cpc_cd)) + '-'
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
                                    + c.prfcde AS DIRECT_SECT_DTL_CD ,
                                    'forcing join at PSD' AS DIRECT_COV_CD ,
                                    '-9999' AS RI_PLCY_CD ,
                                    '-9999' AS RI_SECT_CD ,
                                    '-9999' AS RI_ATTCH_SQ ,
                                    cur.CurrencyCode AS ORIG_CURR , /*Changed to Reserve Currency Code*/
                                    '0' AS OUTSNG_PAYMNT ,
                                    '1' AS OUTSNG_TYP ,
                                    '-9999' AS FGU_AMT ,
                                    ISNULL(mvt.MovementTypeCode, '-9999') AS CLM_MVMT_TYP2 ,
                                    LTRIM(RTRIM(cl3.claim)) + '-' + 'GPR' + '-'
                                    + LTRIM(RTRIM(CONVERT(VARCHAR(10), cl3.clmant))) + '-'
                                    + LTRIM(RTRIM(CONVERT(VARCHAR(10), cl3.clitem))) + '-' 
									+ LTRIM(RTRIM(cl3.cpc_cd)) + '-'
                                    + LTRIM(RTRIM(cl3.trnty1)) + '-'
                                    + LTRIM(RTRIM(cl3.branch)) + '-'
                                    + LTRIM(RTRIM(cl3.docno)) AS STAT_HDR_SQ ,
                                    '1' AS STAT_SEC_SQ ,
                                    '1900M01D01' AS PAYMNT_DT ,
                                    e.kalido_join_date AS ENTRY_DT ,
                                    '1900M01D01' AS CLM_DT_PIAD_FROM ,
                                    '1900M01D01' AS CLM_DT_PAID_TO ,
									d.kalido_join_date AS RPTNG_DT ,
                                    e.kalido_join_date AS POSTNG_DT ,
                                    CONVERT (VARCHAR(40), cl3.trndat, 101) AS TRANS_DT ,
                                    '0' AS TRANS_AMT ,
                                    -1 * cl3.netr_d AS MVMT_AMT , /*changed to payment in reserve currency*/
                                    '0' AS TRANS_AMT_USD ,
                                    -1 * cl3.netr_d * (CASE WHEN c.rescur = 'USD' THEN 1.00 ELSE ex1.ExchangeRate END) AS MVMT_AMT_USD ,
                                    '1' AS AUTH_STS ,
                                    '1' AS OS_STS ,
                                    'PLB' + cl5.docno + cl5.trnty1
                                    + ISNULL(LTRIM(RTRIM(CONVERT(VARCHAR(40), cl5.trndat, 112))),
                                             '') AS PAYEE_CD ,
                                    LTRIM(RTRIM(ISNULL(u.login_id, '-9999'))) AS CLM_USR_CD ,
                                    '0' AS AMT_RETAINED_FLAG ,
                                    LEFT(d.kalido_join_date,7) AS Genius_TRANS_DT ,
                                    CASE WHEN cl3.relid = ' '
                                         THEN LTRIM(RTRIM(ISNULL(u.login_id,
                                                              '-9999')))
                                         ELSE LTRIM(RTRIM(ISNULL(u1.login_id,
                                                              '-9999')))
                                    END AS CLM_PMT_AUTH ,     /*default it to claim user code whenever applicable*/
                                    '01/01/1900' AS CLM_PMT_AUTH_DATE ,
                                    '00:00:00' AS CLM_PMT_AUTH_TIME ,
                                    '0' AS CLM_TXN_ASLOB ,
                                    (CASE WHEN c.rescur = 'USD' THEN 1.00 ELSE ex1.ExchangeRate END) AS ClaimTransactionFXRate ,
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
									@source_key AS source_key ,
                                    NULL AS reporting_currency_code_1 ,
                                    NULL AS reporting_currency_code_2 ,
                                    NULL AS reporting_currency_rate_1 ,
                                    NULL AS reporting_currency_rate_2 ,
									'-9999' AS PARTICIPANT_CD ,
									NULL AS PARTICIPANTSHAREOFWHOLE,
									NULL AS PAYMENTMETHOD,
									NULL AS PAYMENTDELIVERYTYPE
                          FROM      AW_SRC.premium_labuan.clm130 cl3
									INNER JOIN AW_SRC.premium_labuan.clm100 c	ON c.claim = cl3.claim
                                    INNER JOIN AW_SRC.premium_labuan.clm120 ci	ON c.claim = ci.claim
																				   AND ci.clmant = cl3.clmant
																				   AND ci.clitem = cl3.clitem
									LEFT JOIN AW_SRC.premium_labuan.clm200 cl5 ON cl3.docno = cl5.docno
																				  AND cl3.trnty1 = cl5.trnty1
                                    LEFT JOIN DM_DataStandard.premium.MovementTypeMap mvt ON cl3.cpc_cd = mvt.PremiumMovementTypeCode
                                    LEFT JOIN DM_DataStandard.premium.CurrencyMap cur ON c.rescur = cur.PremiumCurrencyCode
                                    LEFT JOIN ETL.dbo.day d ON cl3.trndat = d.sql_date
									LEFT JOIN ETL.dbo.day e ON cl3.entdat = e.sql_date
									CROSS APPLY AW_STG.dbo.get_transaction_date_edw2 (d.sql_date,'1900-01-01') gap
									LEFT JOIN EDW_PREPROD.dbo.accounting_periods ap ON ap.accounting_period_key = gap.accounting_period_key
                                    LEFT JOIN EDW_PREPROD.dbo.LOOKUP_GENIUS_CURRENCYRATES ex1 ON ap.accounting_period_code = ex1.JoinMonth AND ex1.CurrencyCode = cur.CurrencyCode COLLATE Latin1_General_CI_AI
                                    LEFT JOIN DM_DataStandard.premium.LoginUserMap u ON cl3.entid = u.premium_user_id
                                    LEFT JOIN DM_DataStandard.premium.LoginUserMap u1 ON cl3.relid = u1.premium_user_id
                          WHERE     cl3.reldat IS NOT NULL
									AND cl3.netr_d != 0.00
							
						  UNION ALL
						  -----------------------------------Gross Reserves-------------------------------------	
	            
						  SELECT		CASE WHEN ci.loss = ' '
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
                                    LTRIM(RTRIM(cr.claim)) + '-GR-' 
                                    + LTRIM(RTRIM(CONVERT(VARCHAR(10), cr.clmant))) + '-'
                                    + LTRIM(RTRIM(CONVERT(VARCHAR(10), cr.clitem))) + '-'
                                    + LTRIM(RTRIM(cr.cpc_cd)) + '-'
                                    + LTRIM(RTRIM(c.branch)) + '-'
                                    + LTRIM(RTRIM(CONVERT(VARCHAR(8),cr.trndat,112))) + '-'
                                    + LTRIM(RTRIM(CONVERT(VARCHAR(8),cr.entdat,112)))
									AS CLM_TRN_HDR_CD ,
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
                                    + c.prfcde AS DIRECT_SECT_DTL_CD ,
                                    'forcing join at PSD' AS DIRECT_COV_CD ,
                                    '-9999' AS RI_PLCY_CD ,
                                    '-9999' AS RI_SECT_CD ,
                                    '-9999' AS RI_ATTCH_SQ ,
                                    cur.CurrencyCode AS ORIG_CURR ,
                                    '0' AS OUTSNG_PAYMNT ,
                                    '1' AS OUTSNG_TYP ,
                                    '-9999' AS FGU_AMT ,
                                    ISNULL(mvt.MovementTypeCode, '-9999') AS CLM_MVMT_TYP2 ,
                                    LTRIM(RTRIM(cr.claim)) + '-GR-' 
                                    + LTRIM(RTRIM(CONVERT(VARCHAR(10), cr.clmant))) + '-'
                                    + LTRIM(RTRIM(CONVERT(VARCHAR(10), cr.clitem))) + '-'
                                    + LTRIM(RTRIM(cr.cpc_cd)) + '-'
                                    + LTRIM(RTRIM(c.branch)) + '-'
                                    + LTRIM(RTRIM(CONVERT(VARCHAR(8),cr.trndat,112))) + '-'
                                    + LTRIM(RTRIM(CONVERT(VARCHAR(8),cr.entdat,112))) 
									AS STAT_HDR_SQ ,
                                    '1' AS STAT_SEC_SQ ,
                                    '1900M01D01' AS PAYMNT_DT ,
                                    e.kalido_join_date AS ENTRY_DT ,
                                    '1900M01D01' AS CLM_DT_PIAD_FROM ,
                                    '1900M01D01' AS CLM_DT_PAID_TO ,
                                    ISNULL(d.kalido_join_date,e.kalido_join_date) AS RPTNG_DT ,
                                    e.kalido_join_date AS POSTNG_DT ,
                                    CASE WHEN cr.trndat IS NULL
                                         THEN CONVERT (VARCHAR(40), cr.entdat, 101)
                                         ELSE CONVERT (VARCHAR(40), cr.trndat, 101)
                                    END AS TRANS_DT ,
                                    '0' AS TRANS_AMT ,
									cr.res_r AS MVMT_AMT ,
									'0' AS TRANS_AMT_USD ,
                                    cr.res_r * (CASE WHEN cur.CurrencyCode = 'USD' THEN 1.00 ELSE ex1.ExchangeRate END) AS MVMT_AMT_USD ,
                                    '1' AS AUTH_STS ,
                                    '1' AS OS_STS ,
                                    CASE WHEN ci.claim IS NULL THEN '-9999'
                                         ELSE 'PLB'
                                              + CONVERT(VARCHAR(50), LTRIM(RTRIM(c.claim)))
                                              + CONVERT(VARCHAR(10), LTRIM(RTRIM(ci.clmant)))
                                    END AS PAYEE_CD ,
                                    LTRIM(RTRIM(ISNULL(u.login_id, '-9999'))) AS CLM_USR_CD ,
                                    '0' AS AMT_RETAINED_FLAG ,
                                    ISNULL(d.kalido_join_date,e.kalido_join_date) AS Genius_TRANS_DT ,
                                    CASE WHEN cr.relid = ' '
                                         THEN ISNULL(u.login_id, '-9999')
                                         ELSE ISNULL(u1.login_id, '-9999')
                                    END AS CLM_PMT_AUTH ,
                                    '01/01/1900' AS CLM_PMT_AUTH_DATE ,
                                    '00:00:00' AS CLM_PMT_AUTH_TIME ,
                                    '0' AS CLM_TXN_ASLOB ,
                                    (CASE WHEN cur.CurrencyCode = 'USD' THEN 1.00 ELSE ex1.ExchangeRate END) AS ClaimTransactionFXRate ,
                                    CASE WHEN c.comdat < '2015-04-01' THEN 0
                                         ELSE 0.85 END 
									AS ICP ,
                                    '-9999' AS ICPFlag ,
                                    c.policy + '_'
                                    + CAST(c.rencnt AS VARCHAR(4)) AS policycode ,
                                    3 AS loaded_by_sub_query ,
                                    c.class AS clm100_class ,
                                    c.riskgp ,
                                    d.sql_date AS transaction_date ,
									@source_key AS source_key ,
                                    NULL AS reporting_currency_code_1 ,
                                    NULL AS reporting_currency_code_2 ,
                                    NULL AS reporting_currency_rate_1 ,
                                    NULL AS reporting_currency_rate_2 ,
									'-9999' AS PARTICIPANT_CD ,
									NULL AS PARTICIPANTSHAREOFWHOLE,
									NULL AS PAYMENTMETHOD,
									NULL AS PAYMENTDELIVERYTYPE
                          FROM      AW_SRC.premium_labuan.clm131 cr
									INNER JOIN AW_SRC.premium_labuan.clm100 c ON c.claim = cr.claim
									INNER JOIN AW_SRC.premium_labuan.clm120 ci ON c.claim = ci.claim AND ci.clitem = cr.clitem AND ci.clmant = cr.clmant
                                    LEFT JOIN DM_DataStandard.premium.MovementTypeMap mvt ON cr.cpc_cd = mvt.PremiumMovementTypeCode
                                    LEFT JOIN DM_DataStandard.premium.CurrencyMap cur ON c.rescur = cur.PremiumCurrencyCode
                                    LEFT JOIN ETL.dbo.day d ON cr.trndat = d.sql_date
									LEFT JOIN ETL.dbo.day e ON cr.entdat = e.sql_date
                                    LEFT JOIN EDW_PREPROD.dbo.LOOKUP_GENIUS_CURRENCYRATES ex1 ON d.accounting_period_code = ex1.JoinMonth AND ex1.CurrencyCode = cur.CurrencyCode COLLATE Latin1_General_CI_AI
                                    LEFT JOIN DM_DataStandard.premium.LoginUserMap u ON cr.entid = u.premium_user_id
                                    LEFT JOIN DM_DataStandard.premium.LoginUserMap u1 ON cr.relid = u1.premium_user_id
                          
						  UNION ALL

						  -----------------------------------Ceded Payments-------------------------------------
						  SELECT 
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
                                    + c.prfcde AS DIRECT_SECT_DTL_CD ,
                                    /*c.policy + '_'
                                    + CAST(c.rencnt AS VARCHAR(2)) + '_'
                                    + ISNULL(CAST(c.class AS VARCHAR(5)), 0)
                                    + '_'
                                    + ISNULL(CAST(c.riskgp AS VARCHAR(5)), 0)
                                    --+ '_' + ISNULL(cur.CurrencyCode, 'Uncoded')
                                    + '_' + ISNULL(CAST(c.riskno AS VARCHAR(5)), 0) 
									+ '_' + ISNULL(CAST(ci.itemno AS VARCHAR(5)), 0)
									*/
                                    'forcing join at PSD' AS DIRECT_COV_CD ,
                                    CASE WHEN tty.treaty IS NOT NULL
                                         THEN 'PLB'
                                              + UPPER(CAST(cl3.rico AS VARCHAR(20)))
                                              + '01001'
                                         WHEN tty.treaty IS NULL
                                         THEN 'RI' + '_' + c.policy + '_'
                                              + CAST(c.rencnt AS VARCHAR(2))
                                              + '_'
                                              + ISNULL(CAST(c.class AS VARCHAR(5)),
                                                       0) + '_'
                                              + c.prfcde
									     ELSE '-9999'
                                    END AS RI_PLCY_CD ,
                                    CASE WHEN tty.treaty IS NOT NULL
                                         THEN 'PLB'
                                              + UPPER(CAST(cl3.rico AS VARCHAR(20)))
                                              + '01'
                                         WHEN tty.treaty IS NULL
                                         THEN 'RI' + '_' + c.policy + '_'
                                              + CAST(c.rencnt AS VARCHAR(3))
                                              + '_'
                                              + CAST(c.class AS VARCHAR(5))
                                         ELSE '-9999'
                                    END AS RI_SECT_CD ,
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
                                    d.kalido_join_date AS PAYMNT_DT ,
                                    e.kalido_join_date AS ENTRY_DT ,
                                    d.kalido_join_date AS CLM_DT_PIAD_FROM ,
                                    d.kalido_join_date AS CLM_DT_PAID_TO ,
                                    d.kalido_join_date AS RPTNG_DT ,
                                    e.kalido_join_date AS POSTNG_DT ,
                                    CONVERT (VARCHAR(40), cl3.trndat, 101) AS TRANS_DT ,
                                    -1 * cl3.ramt * (CASE WHEN tty.treaty IS NULL THEN 1 ELSE t.ParticipantShareOfWhole END) AS TRANS_AMT ,/* Changed the sign for Ceded Transactions */
                                    '0' AS MVMT_AMT ,
                                    -1 * cl3.ramtl * (CASE WHEN tty.treaty IS NULL THEN 1 ELSE t.ParticipantShareOfWhole END) AS TRANS_AMT_USD ,/* Changed the sign for Ceded Transactions */
                                    '0' AS MVMT_AMT_USD ,
                                    '1' AS AUTH_STS ,
									'-9999' AS OS_STS ,
                                    CASE WHEN ci.claim IS NULL THEN '-9999'
                                         ELSE 'PLB'
                                              + CONVERT(VARCHAR(50), LTRIM(RTRIM(c.claim)))
                                              + CONVERT(VARCHAR(10), LTRIM(RTRIM(ci.clmant)))
                                    END AS PAYEE_CD ,
                                    LTRIM(RTRIM(ISNULL(u.login_id, '-9999'))) AS CLM_USR_CD ,
                                    '0' AS AMT_RETAINED_FLAG ,
                                    LEFT(d.kalido_join_date,7) AS Genius_TRANS_DT ,
                                    LTRIM(RTRIM(ISNULL(u.login_id, '-9999'))) AS CLM_PMT_AUTH ,
                                    '01/01/1900' AS CLM_PMT_AUTH_DATE ,
                                    '00:00:00' AS CLM_PMT_AUTH_TIME ,
                                    '0' AS CLM_TXN_ASLOB ,
                                    ex1.ExchangeRate AS ClaimTransactionFXRate ,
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
									@source_key AS source_key ,
                                    NULL AS reporting_currency_code_1 ,
                                    NULL AS reporting_currency_code_2 ,
                                    NULL AS reporting_currency_rate_1 ,
                                    NULL AS reporting_currency_rate_2 ,
									CASE WHEN tty.treaty IS NULL THEN 'PLB'+rico ELSE t.ParticipantCode end AS PARTICIPANT_CD ,
									(CASE WHEN tty.treaty IS NULL THEN 1 ELSE t.ParticipantShareOfWhole END) AS PARTICIPANTSHAREOFWHOLE,
									NULL AS PAYMENTMETHOD,
									NULL AS PAYMENTDELIVERYTYPE
                          FROM      
									AW_SRC.premium_labuan.clm301 cl3
									INNER JOIN AW_SRC.premium_labuan.clm100 c ON c.claim = cl3.claim
                                    INNER JOIN AW_SRC.premium_labuan.clm120 ci ON ci.claim = c.claim
																				  AND ci.clmant = cl3.clmant
																				  AND ci.clitem = cl3.clitem
                                    LEFT JOIN AW_SRC.premium_labuan.xmm025 tty ON tty.treaty = cl3.rico
									LEFT JOIN DM_DataStandard.premium.TreatyParticipantMapStatic t ON t.TreatyCode = tty.treaty AND t.source_key= @source_key
                                    LEFT JOIN DM_DataStandard.premium.MovementTypeMap mvt ON cl3.cpc_cd = mvt.PremiumMovementTypeCode
                                    LEFT JOIN DM_DataStandard.premium.CurrencyMap cur ON cl3.currec = cur.PremiumCurrencyCode
                                    LEFT JOIN ETL.dbo.day d ON cl3.trndat = d.sql_date
									LEFT JOIN ETL.dbo.day e ON cl3.entdat = e.sql_date
                                    LEFT JOIN EDW_PREPROD.dbo.LOOKUP_GENIUS_CURRENCYRATES ex1 ON d.accounting_period_code = ex1.JoinMonth
                                                              AND ex1.CurrencyCode = cur.CurrencyCode COLLATE Latin1_General_CI_AI
                                    LEFT JOIN DM_DataStandard.premium.LoginUserMap u ON cl3.entid = u.premium_user_id
							WHERE
									cl3.ramtl != 0.00
							
							UNION ALL
							
							--------------------------Ceded Reserves(-ive Ceded payments for o/S reserves)--------------------------
							SELECT	CASE WHEN ci.loss = ' '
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
                                    LTRIM(RTRIM(cl3.claim)) + '-' + 'CR' + '-'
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
                                    + c.prfcde AS DIRECT_SECT_DTL_CD ,
                                    'forcing join at PSD' AS DIRECT_COV_CD ,
                                    CASE WHEN tty.treaty IS NOT NULL
                                         THEN 'PLB'
                                              + UPPER(CAST(cl3.rico AS VARCHAR(20)))
                                              + '01001'
                                         WHEN tty.treaty IS NULL
                                         THEN 'RI' + '_' + c.policy + '_'
                                              + CAST(c.rencnt AS VARCHAR(2))
                                              + '_'
                                              + ISNULL(CAST(c.class AS VARCHAR(5)),
                                                       0) + '_'
                                              + c.prfcde
                                         ELSE '-9999'
                                    END AS RI_PLCY_CD ,
                                    CASE WHEN tty.treaty IS NOT NULL
                                         THEN 'PLB'
                                              + UPPER(CAST(cl3.rico AS VARCHAR(20)))
                                              + '01'
                                         WHEN tty.treaty IS NULL
                                         THEN 'RI' + '_' + c.policy + '_'
                                              + CAST(c.rencnt AS VARCHAR(3))
                                              + '_'
                                              + CAST(c.class AS VARCHAR(5))
                                         ELSE '-9999'
                                    END AS RI_SECT_CD ,
                                    '0' AS RI_ATTCH_SQ ,
                                    cur.CurrencyCode AS ORIG_CURR , /* changed to currency of the reserve*/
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
                                    e.kalido_join_date AS ENTRY_DT ,
                                    '1900M01D01' AS CLM_DT_PIAD_FROM ,
                                    '1900M01D01' AS CLM_DT_PAID_TO ,
                                    d.kalido_join_date AS RPTNG_DT ,
                                    e.kalido_join_date AS POSTNG_DT ,
                                    CONVERT (VARCHAR(40), cl3.trndat, 101) AS TRANS_DT ,
                     '0' AS TRANS_AMT ,
                                    cl3.ramtr * (CASE WHEN tty.treaty IS NULL THEN 1 ELSE t.ParticipantShareOfWhole END) AS MVMT_AMT , /*changed to Payment in reserve Currency*/
                                    '0' AS TRANS_AMT_USD ,
                                    cl3.ramtl * (CASE WHEN tty.treaty IS NULL THEN 1 ELSE t.ParticipantShareOfWhole END) AS MVMT_AMT_USD ,/*Changed the sign of ceded transactions*/
                                    '1' AS AUTH_STS ,
                                    '1' AS OS_STS ,
                                    CASE WHEN ci.claim IS NULL THEN '-9999'
                                         ELSE 'PLB'
                                              + CONVERT(VARCHAR(50), LTRIM(RTRIM(c.claim)))
                                              + CONVERT(VARCHAR(10), LTRIM(RTRIM(ci.clmant)))
                                    END AS PAYEE_CD ,
                                    LTRIM(RTRIM(ISNULL(u.login_id, '-9999'))) AS CLM_USR_CD ,
                                    '0' AS AMT_RETAINED_FLAG ,
                                    LEFT(d.kalido_join_date,7) AS Genius_TRANS_DT ,
                                    LTRIM(RTRIM(ISNULL(u.login_id, '-9999'))) AS CLM_PMT_AUTH ,
                                    '01/01/1900' AS CLM_PMT_AUTH_DATE ,
                                    '00:00:00' AS CLM_PMT_AUTH_TIME ,
                                    '0' AS CLM_TXN_ASLOB ,
                                    ( CASE WHEN ISNULL(cl3.ramtr, 0) = 0 THEN 0 ELSE ISNULL(ramtl, 0) / cl3.ramtr END ) AS ClaimTransactionFXRate ,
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
									@source_key AS source_key ,
                                    NULL AS reporting_currency_code_1 ,
                                    NULL AS reporting_currency_code_2 ,
                                    NULL AS reporting_currency_rate_1 ,
                                    NULL AS reporting_currency_rate_2 ,
									CASE WHEN tty.treaty IS NULL THEN 'PLB'+rico ELSE t.ParticipantCode end AS PARTICIPANT_CD ,
									(CASE WHEN tty.treaty IS NULL THEN 1 ELSE t.ParticipantShareOfWhole END) AS PARTICIPANTSHAREOFWHOLE,
									NULL AS PAYMENTMETHOD,
									NULL AS PAYMENTDELIVERYTYPE
							FROM      
									AW_SRC.premium_labuan.clm301 cl3
									INNER JOIN AW_SRC.premium_labuan.clm100 c ON c.claim = cl3.claim
                                    INNER JOIN AW_SRC.premium_labuan.clm120 ci ON ci.claim = c.claim
																				  AND ci.clmant = cl3.clmant
																				  AND ci.clitem = cl3.clitem
                                    LEFT JOIN AW_SRC.premium_labuan.xmm025 tty ON tty.treaty = cl3.rico
									LEFT JOIN DM_DataStandard.premium.TreatyParticipantMapStatic t ON t.TreatyCode = tty.treaty AND t.source_key= @source_key
                                    LEFT JOIN DM_DataStandard.premium.MovementTypeMap mvt ON cl3.cpc_cd = mvt.PremiumMovementTypeCode
                                    LEFT JOIN DM_DataStandard.premium.CurrencyMap cur ON c.rescur = cur.PremiumCurrencyCode
                                    LEFT JOIN ETL.dbo.day d ON cl3.trndat = d.sql_date
									LEFT JOIN ETL.dbo.day e ON cl3.entdat = e.sql_date
                                    LEFT JOIN EDW_PREPROD.dbo.LOOKUP_GENIUS_CURRENCYRATES ex1 ON d.accounting_period_code = ex1.JoinMonth
                                                              AND ex1.CurrencyCode = cur.CurrencyCode COLLATE Latin1_General_CI_AI
                                    LEFT JOIN DM_DataStandard.premium.LoginUserMap u ON cl3.entid = u.premium_user_id
							WHERE
									cl3.ramtl != 0.00 
							
							UNION ALL
							------------------------------Ceded Reserves--------------------------------
        
							SELECT 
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
												LTRIM(RTRIM(gror.claim)) + '-' + 'CR' + '-'
												+ LTRIM(RTRIM(CONVERT(VARCHAR(10), gror.clmant)))
												+ '-'
												+ LTRIM(RTRIM(CONVERT(VARCHAR(10), gror.clitem)))
												+ '-' + LTRIM(RTRIM(gror.cpc_cd)) + '-'
												+ ISNULL(cedr.csftq,'C') + '-' + ISNULL(cedr.rico,'-9999') +'-'
												+ LTRIM(RTRIM(c.branch)) + '-'
												+ LTRIM(RTRIM(CONVERT(VARCHAR(40), gror.trndat, 112)))
												+ '-' + LTRIM(RTRIM(REPLACE(gror.reltim, ':',
																		  ''))) + '-'
												+ LTRIM(RTRIM(REPLACE(gror.enttim, ':', ''))) AS CLM_TRN_HDR_CD ,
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
												+ c.prfcde AS DIRECT_SECT_DTL_CD ,
												/*c.policy + '_'
												+ CAST(c.rencnt AS VARCHAR(2)) + '_'
												+ ISNULL(CAST(c.class AS VARCHAR(5)), 0)
												+ '_'
												+ ISNULL(CAST(c.riskgp AS VARCHAR(5)), 0)
												+ '_' + ISNULL(CAST(c.riskno AS VARCHAR(5)), 0) 
												+ '_' + ISNULL(CAST(ci.itemno AS VARCHAR(5)), 0)
												*/
												'forcing join at PSD' AS DIRECT_COV_CD ,
												CASE WHEN tty.treaty IS NULL THEN 
													 'RI' + '_' + c.policy + '_'
														  + CAST(c.rencnt AS VARCHAR(2)) + '_'
														  + ISNULL(CAST(c.class AS VARCHAR(5)), 0) + '_'
														  + c.prfcde
													 ELSE
													 'PLB' + UPPER(CAST(cedr.rico AS VARCHAR(20)))
														  + '01001'
													 END AS RI_PLCY_CD ,
												CASE WHEN tty.treaty IS NULL THEN 
													 'RI' + '_' + c.policy + '_'
														  + CAST(c.rencnt AS VARCHAR(2)) + '_'
														  + ISNULL(CAST(c.class AS VARCHAR(5)), 0) 
													 ELSE
													 'PLB' + UPPER(CAST(cedr.rico AS VARCHAR(20)))
														  + '01'
													 END AS RI_SECT_CD ,
												'0' AS RI_ATTCH_SQ ,
												cur.CurrencyCode AS ORIG_CURR ,
												'0' AS OUTSNG_PAYMNT ,
												'1' AS OUTSNG_TYP ,
												'-9999' AS FGU_AMT ,
												ISNULL(mvt.MovementTypeCode, '-9999') AS CLM_MVMT_TYP2 ,
												LTRIM(RTRIM(gror.claim)) + '-' + 'CR' + '-'
												+ LTRIM(RTRIM(CONVERT(VARCHAR(10), gror.clmant)))
												+ '-'
												+ LTRIM(RTRIM(CONVERT(VARCHAR(10), gror.clitem)))
												+ '-' + LTRIM(RTRIM(gror.cpc_cd)) + '-'
												+ LTRIM(RTRIM(c.branch)) + '-'
												+ LTRIM(RTRIM(CONVERT(VARCHAR(40), gror.trndat, 112)))
												+ '-' + LTRIM(RTRIM(REPLACE(gror.reltim, ':',
																		  ''))) + '-'
												+ LTRIM(RTRIM(REPLACE(gror.enttim, ':', ''))) AS STAT_HDR_SQ ,
												'1' AS STAT_SEC_SQ ,
												'1900M01D01' AS PAYMNT_DT ,
												e.kalido_join_date AS ENTRY_DT ,
												'1900M01D01' AS CLM_DT_PIAD_FROM ,
												'1900M01D01' AS CLM_DT_PAID_TO ,
												e.kalido_join_date AS RPTNG_DT ,
												e.kalido_join_date AS POSTNG_DT ,
												CONVERT (VARCHAR(40), cedr.entdat, 101) AS TRANS_DT ,
												'0' AS TRANS_AMT ,
												-1 * (CASE WHEN cedr.csftq ='W' THEN gror.res_r * (1 - cedr.w_risi_p)* cedr.risi_p ELSE res_r * cedr.risi_p END) 
												* (CASE WHEN tty.treaty IS NULL THEN 1 ELSE t.ParticipantShareOfWhole END)
												AS MVMT_AMT , 
												
												/*Changed the sign of Ceded Transactions*/
												'0' AS TRANS_AMT_USD ,
												-1 * (CASE WHEN cedr.csftq ='W' THEN gror.res * (1 - cedr.w_risi_p)*cedr.risi_p ELSE res * cedr.risi_p END)
												* (CASE WHEN tty.treaty IS NULL THEN 1 ELSE t.ParticipantShareOfWhole END) 
												AS MVMT_AMT_USD ,

												/*Changed the sign of Ceded Transactions*/
												'1' AS AUTH_STS ,
												'1' AS OS_STS ,
												CASE WHEN ci.claim IS NULL THEN '-9999'
													 ELSE 'PLB'
														  + CONVERT(VARCHAR(50), LTRIM(RTRIM(c.claim)))
														  + CONVERT(VARCHAR(10), LTRIM(RTRIM(ci.clmant)))
												END AS PAYEE_CD ,
												LTRIM(RTRIM(ISNULL(u.login_id, '-9999'))) AS CLM_USR_CD ,
												'0' AS AMT_RETAINED_FLAG ,
												LEFT(e.kalido_join_date,7) AS Genius_TRANS_DT ,
												CASE WHEN gror.relid = ' '
													 THEN LTRIM(RTRIM(ISNULL(u.login_id,
																		  '-9999')))
													 ELSE LTRIM(RTRIM(ISNULL(u1.login_id,
																		  '-9999')))
												END AS CLM_PMT_AUTH ,
												'01/01/1900' AS CLM_PMT_AUTH_DATE ,
												'00:00:00' AS CLM_PMT_AUTH_TIME ,
												'0' AS CLM_TXN_ASLOB ,
												CASE WHEN c.rescur = 'USD' THEN 1.00 
													 ELSE (CASE WHEN res_r =0.00 THEN 0 ELSE gror.res/gror.res_r END) END 
												AS ClaimTransactionFXRate ,
											    CASE WHEN c.comdat < '2015-04-01' THEN 0
													 ELSE 0.85
												END AS ICP ,
												'-9999' AS ICPFlag ,
												c.policy + '_' + CAST(c.rencnt AS VARCHAR(4)) AS policycode ,
												6 AS loaded_by_sub_query ,
												c.class AS clm100_class ,
												c.riskgp ,
												d.sql_date AS transaction_date ,
												@source_key as source_key ,
												NULL AS reporting_currency_code_1 ,
												NULL AS reporting_currency_code_2 ,
												NULL AS reporting_currency_rate_1 ,
												NULL AS reporting_currency_rate_2 ,
												CASE WHEN tty.treaty IS NULL THEN 'PLB'+rico ELSE t.ParticipantCode end AS PARTICIPANT_CD ,
												(CASE WHEN tty.treaty IS NULL THEN 1 ELSE t.ParticipantShareOfWhole END) AS PARTICIPANTSHAREOFWHOLE,
												NULL AS PAYMENTMETHOD,
												NULL AS PAYMENTDELIVERYTYPE
									  FROM      
												#ceded_reserves cedr
												LEFT JOIN AW_SRC.premium_labuan.clm131 gror ON gror.claim = cedr.claim AND gror.entdat BETWEEN cedr.start_date AND cedr.end_date
												INNER JOIN AW_SRC.premium_labuan.clm100 c ON c.claim = cedr.claim
												JOIN AW_SRC.premium_labuan.clm120 ci ON cedr.claim = ci.claim and ci.clitem = gror.clitem AND ci.clmant = gror.clmant
												LEFT JOIN DM_DataStandard.premium.MovementTypeMap mvt ON gror.cpc_cd = mvt.PremiumMovementTypeCode
												LEFT JOIN DM_DataStandard.premium.CurrencyMap cur ON c.rescur = cur.PremiumCurrencyCode
												LEFT JOIN ETL.dbo.day d ON gror.trndat = d.sql_date
												LEFT JOIN ETL.dbo.day e ON cedr.entdat = e.sql_date
												LEFT JOIN EDW_PREPROD.dbo.LOOKUP_GENIUS_CURRENCYRATES ex1 ON d.accounting_period_code = ex1.JoinMonth
																		  AND ex1.CurrencyCode = cur.CurrencyCode COLLATE Latin1_General_CI_AI
												LEFT JOIN DM_DataStandard.premium.LoginUserMap u ON gror.entid = u.premium_user_id
												LEFT JOIN DM_DataStandard.premium.LoginUserMap u1 ON gror.relid = u1.premium_user_id
												LEFT JOIN AW_SRC.premium_labuan.xmm025 tty ON tty.treaty = cedr.rico
												LEFT JOIN DM_DataStandard.premium.TreatyParticipantMapStatic t ON t.TreatyCode = tty.treaty AND t.source_key= @source_key
									  WHERE
												1=1

 SET @vn_rows_processed_temp = @vn_rows_processed_temp + ROWCOUNT_BIG(); 
   
/*	
------------------------------------------------------------------XOl amounts------------------------------------------------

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
                                    + LTRIM(RTRIM(cl1.csftq)) + '-'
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
                                    --+ '_' + ISNULL(cur.CurrencyCode, 'Uncoded')
                                    + '_'
                                    + ISNULL(CAST(c.riskno AS VARCHAR(5)), 0) AS DIRECT_SECT_DTL_CD ,
  /*c.policy + '_'
                                    + CAST(c.rencnt AS VARCHAR(2)) + '_'
                                    + ISNULL(CAST(c.class AS VARCHAR(5)), 0)
                                    + '_'
                                    + ISNULL(CAST(c.riskgp AS VARCHAR(5)), 0)
                                    --+ '_' + ISNULL(cur.CurrencyCode, 'Uncoded')
                                    + '_' + ISNULL(CAST(c.riskno AS VARCHAR(5)), 0) 
									+ '_' + '1'
									*/
                                    'forcing join at PSD' AS DIRECT_COV_CD ,
                                    CASE WHEN ri.PolicyCodeType = 'TTY'
                                         THEN 'PLB'
                                              + UPPER(CAST(ri.rico AS VARCHAR(20)))
                                              + '01001'
                                         WHEN ri.PolicyCodeType = 'FNP'
                                              OR ri.PolicyCodeType IS NULL
                                         THEN 'RI' + '_' + c.policy + '_'
                                              + CAST(c.rencnt AS VARCHAR(2))
                                              + '_'
                                              + ISNULL(CAST(c.class AS VARCHAR(5)),
                                                       0) + '_'
                                              + ISNULL(CAST(c.riskgp AS VARCHAR(5)),
                                                       0)
                                    --+ '_' + ISNULL(cur.CurrencyCode, 'Uncoded')
                                              + '_'
                                              + ISNULL(CAST(c.riskno AS VARCHAR(5)),
                                                       0)
                                         ELSE '-9999'
                                    END AS RI_PLCY_CD ,
                                    CASE WHEN ri.PolicyCodeType = 'TTY'
                                         THEN 'PLB'
                                              + UPPER(CAST(ri.rico AS VARCHAR(20)))
                                              + '01'
                                         WHEN ri.PolicyCodeType = 'FNP'
                                              OR ri.PolicyCodeType IS NULL
                                         THEN 'RI' + '_' + c.policy + '_'
                                              + CAST(c.rencnt AS VARCHAR(3))
                                              + '_'
                                              + CAST(c.class AS VARCHAR(5))
                                         ELSE '-9999'
                                    END AS RI_SECT_CD ,
                                    '001' AS RI_ATTCH_SQ ,
                                    'USD' AS ORIG_CURR ,
                                    '1' AS OUTSNG_PAYMNT ,
                                    '-9999' AS OUTSNG_TYP ,
                                    '-9999' AS FGU_AMT ,
                                    'XOL' AS CLM_MVMT_TYP2 ,
                                    LTRIM(RTRIM(cl1.claim)) + '-' + 'X' + '-'
                                    + LTRIM(RTRIM(cl1.csftq)) + '-'
                                    + LTRIM(RTRIM(cl1.xolno)) + '-'
                                    + LTRIM(RTRIM(CONVERT(VARCHAR(40), cl1.trndat, 112))) AS STAT_HDR_SQ ,
                                    '1' AS STAT_SEC_SQ , --- to be decided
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
                                    -1 * cl1.xoled AS TRANS_AMT , /*Changed the sign as these are Ceded Transactions*/
                                    '0' AS MVMT_AMT ,
                                    -1 * cl1.xoled AS TRANS_AMT_USD ,/*Changed the sign as these are Ceded Transactions*/
                                    '0' AS MVMT_AMT_USD ,
                                    '1' AS AUTH_STS ,
                                    '-9999' AS OS_STS ,
                                    'PLB'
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
                                    '1.00000000' AS ClaimTransactionFXRate ,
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
                                   NULL AS reporting_currency_code_1 ,
                                    NULL AS reporting_currency_code_2 ,
                                    NULL AS reporting_currency_rate_1 ,
                                    NULL AS reporting_currency_rate_2
                          FROM      AW_SRC.premium_labuan.clm100 c --JOIN AW_SRC.premium_labuan.Clm120 ci ON c.claim = ci.claim
                                    LEFT JOIN AW_SRC.premium_labuan.uwm130 risk ON c.policy = risk.policy
                                                              AND c.endcnt = risk.endcnt
                                                              AND c.riskgp = risk.riskgp
                                                              AND c.riskno = risk.riskno
                                                              AND c.itemno = risk.itemno
                                    LEFT JOIN AW_SRC.premium_labuan.uwm200 ri1 ON c.policy = ri1.policy
                                    LEFT JOIN #CLM_RI_TYPE ri ON c.policy = ri.policy
                                                              AND c.rencnt = ri.rencnt
                                    LEFT JOIN #CLMENTRY Claim_Entry ON c.claim = Claim_Entry.claim
                                    JOIN AW_SRC.premium_labuan.clm101 cl1 ON c.claim = cl1.claim
                                    LEFT JOIN DM_DataStandard.premium.ClaimStatusMap stmap ON Claim_Entry.clstat = stmap.PremiumClaimStatusCode
                                    LEFT JOIN DM_DataStandard.premium.CurrencyMap cur ON c.sicurr = cur.PremiumCurrencyCode
                                    LEFT JOIN ETL.dbo.day d ON cl1.trndat = d.sql_date
                                    LEFT JOIN EDW_PREPROD.dbo.LOOKUP_GENIUS_CURRENCYRATES ex1 ON d.accounting_period_code = ex1.JoinMonth
                                                              AND ex1.CurrencyCode = cur.CurrencyCode COLLATE Latin1_General_CI_AI
                                    LEFT JOIN DM_DataStandard.premium.LoginUserMap u ON cl1.entid = u.premium_user_id
                          WHERE     cl1.xoled <> '0.00'
                                    AND ISNULL(risk.deleted_flag, 0) != 1
                                    AND ISNULL(ri1.deleted_flag, 0) != 1
                        ) AS a;

        SET @vn_rows_processed_temp = @vn_rows_processed_temp + ROWCOUNT_BIG();     
 
---------------------------------------------------Subrogation Recovery Amounts----------------------------------------------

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
									--  + LTRIM(RTRIM(CONVERT(VARCHAR(40), cl4.loddat, 112))) AS CLM_TRN_HDR_CD ,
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
                                    --+ '_' + ISNULL(cur.CurrencyCode, 'Uncoded')
                                    + '_'
                                    + ISNULL(CAST(c.riskno AS VARCHAR(5)), 0) AS DIRECT_SECT_DTL_CD ,
                                    /*c.policy + '_'
                                    + CAST(c.rencnt AS VARCHAR(2)) + '_'
                                    + ISNULL(CAST(c.class AS VARCHAR(5)), 0)
                                    + '_'
                                    + ISNULL(CAST(c.riskgp AS VARCHAR(5)), 0)
                                    --+ '_' + ISNULL(cur.CurrencyCode, 'Uncoded')
                                    + '_' + ISNULL(CAST(c.riskno AS VARCHAR(5)), 0) 
									+ '_' + ISNULL(CAST(ci.itemno AS VARCHAR(5)), 0)
									*/
                                    'forcing join at PSD' AS DIRECT_COV_CD ,
                                    CASE WHEN ri.PolicyCodeType = 'TTY'
                                         THEN 'PLB'
                                              + UPPER(CAST(ri.rico AS VARCHAR(20)))
                                              + '01001'
                                         WHEN ri.PolicyCodeType = 'FNP'
                                              OR ri.PolicyCodeType IS NULL
                                         THEN 'RI' + '_' + c.policy + '_'
                                              + CAST(c.rencnt AS VARCHAR(2))
                                              + '_'
                                              + ISNULL(CAST(c.class AS VARCHAR(5)),
                                                       0) + '_'
                                              + ISNULL(CAST(c.riskgp AS VARCHAR(5)),
                                                       0)
                                    --+ '_' + ISNULL(cur.CurrencyCode, 'Uncoded')
                                              + '_'
                                              + ISNULL(CAST(c.riskno AS VARCHAR(5)),
                                                       0)
                                         ELSE '-9999'
                                    END AS RI_PLCY_CD ,
                                    CASE WHEN ri.PolicyCodeType = 'TTY'
                                         THEN 'PLB'
                                              + UPPER(CAST(ri.rico AS VARCHAR(20)))
                                              + '01'
                                         WHEN ri.PolicyCodeType = 'FNP'
                                              OR ri.PolicyCodeType IS NULL
                                         THEN 'RI' + '_' + c.policy + '_'
                                              + CAST(c.rencnt AS VARCHAR(3))
                                              + '_'
                                              + CAST(c.class AS VARCHAR(5))
                                         ELSE '-9999'
                                    END AS RI_SECT_CD ,
                                    '001' AS RI_ATTCH_SQ ,
                                    'USD' AS ORIG_CURR ,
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
                                    CASE WHEN Set_date IS NULL
                                         THEN '01/01/1900'
                                         ELSE SUBSTRING(CONVERT (VARCHAR(40), cl4.Set_date, 112),
                                                        1, 4) + 'M'
                           + SUBSTRING(CONVERT (VARCHAR(40), cl4.Set_date, 112),
                                                          5, 2) + 'D'
                                              + SUBSTRING(CONVERT (VARCHAR(40), cl4.Set_date, 112),
                                                          7, 2)
                                    END AS PAYMNT_DT ,
                                    SUBSTRING(CONVERT (VARCHAR(40), cl4.entdat, 112),
                                              1, 4) + 'M'
                                    + SUBSTRING(CONVERT (VARCHAR(40), cl4.entdat, 112),
                                                5, 2) + 'D'
                                    + SUBSTRING(CONVERT (VARCHAR(40), cl4.entdat, 112),
                                                7, 2) AS ENTRY_DT ,
                                    CASE WHEN Set_date IS NULL
                                         THEN '01/01/1900'
                                         ELSE SUBSTRING(CONVERT (VARCHAR(40), cl4.Set_date, 112),
                                                        1, 4) + 'M'
                                              + SUBSTRING(CONVERT (VARCHAR(40), cl4.Set_date, 112),
                                                          5, 2) + 'D'
                                              + SUBSTRING(CONVERT (VARCHAR(40), cl4.Set_date, 112),
                                                          7, 2)
                                    END AS CLM_DT_PIAD_FROM ,
                                    CASE WHEN Set_date IS NULL
                                         THEN '01/01/1900'
                                         ELSE SUBSTRING(CONVERT (VARCHAR(40), cl4.Set_date, 112),
                                                        1, 4) + 'M'
                                              + SUBSTRING(CONVERT (VARCHAR(40), cl4.Set_date, 112),
                                                          5, 2) + 'D'
                                              + SUBSTRING(CONVERT (VARCHAR(40), cl4.Set_date, 112),
                                                          7, 2)
                                    END AS CLM_DT_PAID_TO ,
                                    CASE WHEN Set_date IS NULL
                                         THEN '01/01/1900'
                                         ELSE SUBSTRING(CONVERT (VARCHAR(40), cl4.Set_date, 112),
                                                        1, 4) + 'M'
                                              + SUBSTRING(CONVERT (VARCHAR(40), cl4.Set_date, 112),
                                                          5, 2) + 'D'
                                              + SUBSTRING(CONVERT (VARCHAR(40), cl4.Set_date, 112),
                                                          7, 2)
                                    END AS RPTNG_DT ,
                                    SUBSTRING(CONVERT (VARCHAR(40), cl4.entdat, 112),
                                              1, 4) + 'M'
                                    + SUBSTRING(CONVERT (VARCHAR(40), cl4.entdat, 112),
                                                5, 2) + 'D'
                                    + SUBSTRING(CONVERT (VARCHAR(40), cl4.entdat, 112),
                                                7, 2) AS POSTNG_DT ,
                                    CASE WHEN Set_date IS NULL
                                         THEN '01/01/1900'
                                         ELSE CONVERT (VARCHAR(40), cl4.Set_date, 101)
                                    END AS TRANS_DT ,
                                    -1 * cl4.recamtl AS TRANS_AMT ,     /*Changed the sign as these are Ceded Transactions*/
                                    '0' AS MVMT_AMT ,
                                    -1 * cl4.recamtl AS TRANS_AMT_USD ,/*Changed the sign as these are Ceded Transactions*/
                                    '0' AS MVMT_AMT_USD ,
                     '1' AS AUTH_STS ,
                                    '-9999' AS OS_STS ,
                                    CASE WHEN ci.claim IS NULL THEN '-9999'
                                         ELSE 'PLB'
                                              + CONVERT(VARCHAR(50), LTRIM(RTRIM(c.claim)))
                                              + CONVERT(VARCHAR(10), LTRIM(RTRIM(ci.clmant)))
                                    END AS PAYEE_CD ,
                                    LTRIM(RTRIM(ISNULL(u.login_id, '-9999'))) AS CLM_USR_CD ,
                                    '0' AS AMT_RETAINED_FLAG ,
                                    CASE WHEN Set_date IS NULL
                                         THEN '01/01/1900'
                                         ELSE SUBSTRING(CONVERT (VARCHAR(40), cl4.Set_date, 112),
                                                        1, 4) + 'M'
                                              + SUBSTRING(CONVERT (VARCHAR(40), cl4.Set_date, 112),
                                                          5, 2)
                                    END AS Genius_TRANS_DT ,
                                    LTRIM(RTRIM(ISNULL(u.login_id, '-9999'))) AS CLM_PMT_AUTH ,
                                    '01/01/1900' AS CLM_PMT_AUTH_DATE ,
                                    '00:00:00' AS CLM_PMT_AUTH_TIME ,
                                    '0' AS CLM_TXN_ASLOB ,
                                    '1.00000000' AS ClaimTransactionFXRate ,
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
                                    NULL AS reporting_currency_code_1 ,
                                    NULL AS reporting_currency_code_2 ,
                                    NULL AS reporting_currency_rate_1 ,
                                    NULL AS reporting_currency_rate_2
                          FROM      AW_SRC.premium_labuan.clm100 c
                                    JOIN #CLMSUB ci ON c.claim = ci.claim
                                    LEFT JOIN AW_SRC.premium_labuan.uwm130 risk ON c.policy = risk.policy
                                                              AND c.endcnt = risk.endcnt
                                                              AND c.riskgp = risk.riskgp
                                                              AND c.riskno = risk.riskno
                                                              AND ci.itemno = risk.itemno
                                    LEFT JOIN AW_SRC.premium_labuan.uwm200 ri1 ON c.policy = ri1.policy
                                    LEFT JOIN #CLM_RI_TYPE ri ON c.policy = ri.policy
                                                              AND c.rencnt = ri.rencnt
                                    LEFT JOIN #CLMENTRY Claim_Entry ON c.claim = Claim_Entry.claim
                                    JOIN AW_SRC.premium_labuan.clm140 cl4 ON c.claim = cl4.claim
                                    LEFT JOIN DM_DataStandard.premium.ClaimStatusMap stmap ON Claim_Entry.clstat = stmap.PremiumClaimStatusCode
                                    LEFT JOIN DM_DataStandard.premium.CurrencyMap cur ON c.sicurr = cur.PremiumCurrencyCode
                                    LEFT JOIN ETL.dbo.day d ON cl4.Set_date = d.sql_date
                                    LEFT JOIN EDW_PREPROD.dbo.LOOKUP_GENIUS_CURRENCYRATES ex1 ON d.accounting_period_code = ex1.JoinMonth
                                                              AND ex1.CurrencyCode = cur.CurrencyCode COLLATE Latin1_General_CI_AI
                                    LEFT JOIN DM_DataStandard.premium.LoginUserMap u ON cl4.usrid = u.premium_user_id
                          WHERE     cl4.recamtl <> '0.00'
                                    AND ISNULL(risk.deleted_flag, 0) != 1
                                    AND ISNULL(ri1.deleted_flag, 0) != 1
                        ) AS a;					
									
        

*/
        SET @vn_rows_processed = @vn_rows_processed_temp;
				
        UPDATE  dbo.STG_CLM_TDS_Claims_premium
        SET     policycode = REPLACE(policycode, ' ', '') ,
                DIRECT_PLCY_CD = REPLACE(DIRECT_PLCY_CD, ' ', '') ,
                DIRECT_SECT_CD = REPLACE(DIRECT_SECT_CD, ' ', '') ,
                DIRECT_SECT_DTL_CD = REPLACE(DIRECT_SECT_DTL_CD, ' ', '') ,
                DIRECT_COV_CD = REPLACE(DIRECT_COV_CD, ' ', '')
        WHERE   source_key = @source_key;

	/****************RD codes Update************/
	UPDATE t
	SET  t.REINSDESIGNATIONCODE1 = NULLIF(r.rd1, ''),
		 t.REINSDESIGNATIONCODE2 = NULLIF(r.rd2, '')
 FROM EDW_Staging.dbo.STG_CLM_TDS_Claims_premium t
	LEFT JOIN  AW_SRC.premium_labuan.clm100 c
	ON c.claim =  left(t.clm_CD,charindex('-', t.clm_CD ) - 1)
	AND c.policy + '_' + CAST(C.rencnt AS VARCHAR(4)) = t.policycode
	LEFT JOIN AW_SRC.premium_labuan.uwm120 r
	ON c.policy = r.policy
	AND c.rencnt = r.rencnt
	and c.endcnt = r.endcnt
	and r.class = c.class
	and r.riskgp = c.riskgp
	and r.riskno = c.riskno	
	AND ISNULL(r.deleted_flag,0) = 0
	WHERE t.source_key= @source_key;

				
		/***********************************************************************************************
		Logic to handle/derive accounting dates for PRE & POST acquisition transactions
		***********************************************************************************************/
        --for POST acquisition data--
		UPDATE  c
        SET     c.TRANS_DT = CONVERT(VARCHAR(10), f.new_transaction_date, 101) ,--transaction date
                c.Genius_TRANS_DT = ap.kalido_join_date , --accounting period code
                c.RPTNG_DT = ap.kalido_join_date + 'D' + '01' ,
                c.ENTRY_DT = d.kalido_join_date
        FROM    EDW_Staging.dbo.STG_CLM_TDS_Claims_premium c
                LEFT JOIN ETL.dbo.day d ON d.sql_date = c.transaction_date
                CROSS APPLY AW_STG.dbo.get_transaction_date(c.transaction_date,'1900-01-01') f
                LEFT JOIN EDW_PREPROD.dbo.accounting_periods ap ON ap.accounting_period_key = f.accounting_period_key
        WHERE   c.source_key = @source_key
                AND c.transaction_date >= '2015-04-01';
				
		--for PRE acquisition data
        UPDATE  c
        SET     c.Genius_TRANS_DT = ap.kalido_join_date , --accounting period code
                c.ENTRY_DT = d.kalido_join_date
        FROM    EDW_Staging.dbo.STG_CLM_TDS_Claims_premium c
                LEFT JOIN ETL.dbo.day d ON d.sql_date = CAST(c.TRANS_DT AS DATETIME)
                LEFT JOIN EDW_PREPROD.dbo.accounting_periods ap ON ap.accounting_period_key = d.premium_accounting_period_key
        WHERE   c.source_key = @source_key
                AND c.transaction_date < '2015-04-01';
	  
		/***********************************************************************************************
		Logic to update TDS record hashvalue for EDW audit number
		***********************************************************************************************/
        UPDATE  EDW_Staging.dbo.STG_CLM_TDS_Claims_premium
        SET     hash_byte_audit_number = CAST(HASHBYTES('MD5',
                                                        CONCAT(CLM_TRN_HDR_CD,
                                                              SEC_CD, 
															  TRANS_DT,
                                                              TRANS_AMT,
                                                              MVMT_AMT,
                                                              POSTNG_DT,
                                                              PAYEE_CD,
                                                              CLM_USR_CD,
															  RI_PLCY_CD,
															  PARTICIPANT_CD)) AS VARCHAR(32)) ,
                concatenated_audit_string = CONCAT(CLM_TRN_HDR_CD, '_',
												   SEC_CD, '_',
                                                   TRANS_DT, '_',
												   TRANS_AMT, '_',
												   MVMT_AMT, '_',
												   POSTNG_DT, '_',
                                                   PAYEE_CD, '_',
												   CLM_USR_CD, '_',
												   RI_PLCY_CD, '_',
												   PARTICIPANT_CD)
        WHERE   source_key = @source_key;

		--delete claims from 2012,2013 whose source data do not align with the Ceded reserves logic
        DELETE  FROM EDW_Staging.dbo.STG_CLM_TDS_Claims_premium
        WHERE   source_key = @source_key
                AND loaded_by_sub_query = 6
                AND LEFT(CLM_TRN_HDR_CD, 10) IN ( 'SLE1300002', 'SLE1300003',
                                                  'SLE1300004', 'SLE1300005',
                                                  'SLE1200002' );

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