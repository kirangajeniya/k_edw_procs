-- Database: EDW_Staging
-- Schema: premium_hk
-- Procedure: usp_load_tds_claims_bankcharges


CREATE PROCEDURE premium_hk.usp_load_tds_claims_bankcharges
AS
SET NOCOUNT ON;

DECLARE @vs_process_name            VARCHAR(100),
        @vn_last_processed_event_id BIGINT,
        @vn_max_event_id            BIGINT,
        @vdt_process_start_datetime DATETIME,
        @vdt_process_end_datetime   DATETIME,
        @vn_rows_processed          BIGINT,
        @vdt_data_datetime          DATETIME,
        @vs_user_message            VARCHAR(8000),
        @vn_error                   INT,
        @vn_error_severity          INT,
        @vn_error_state             INT,
        @vs_object_name             VARCHAR(50);

SET @vn_error = 0;
SET @vs_process_name = OBJECT_SCHEMA_NAME(@@PROCID) + '.' + OBJECT_NAME(@@PROCID);
SET @vn_rows_processed = 0;
SET @vdt_process_start_datetime = CURRENT_TIMESTAMP;

BEGIN TRY


    SET ANSI_WARNINGS OFF;

	DECLARE @vn_rows_processed_temp BIGINT;
    SET @vn_rows_processed_temp = 0;
    
	DECLARE @source_key TINYINT;
    SELECT @source_key = source_key FROM Insight.dbo.sources WHERE source_name = 'PREMIUM HONG KONG';

	/*--premium HK post acquisition claims to be loaded--*/
    IF OBJECT_ID('tempdb.dbo.#clmentry') IS NOT NULL
    DROP TABLE #clmentry;

    SELECT DISTINCT
           c.claim,
           c.policy,
           c.rencnt
    INTO   #clmentry
    FROM   AW_SRC.premium_hongkong.clm100_delta AS c
    WHERE  EXISTS	(
					SELECT 1 FROM EDW_Staging.premium_hk.policy_postacquisition AS pp
					WHERE pp.policy = c.policy
					AND pp.rencnt = c.rencnt
					)
	AND c.archived = 0	;
    CREATE INDEX temp ON #clmentry (claim);
	
	DELETE FROM EDW_Staging.premium_hk.tds_claims WHERE loaded_by_sub_query IN (10,11);

	BEGIN TRANSACTION;
	

	--Insert the Payments & Reserve movements--

    INSERT INTO EDW_Staging.premium_hk.tds_claims (CLM_CD,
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
							PARTICIPANT_CD,
							PARTICIPANTSHAREOFWHOLE,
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
							PAYMENTMETHOD,
							PAYMENTDELIVERYTYPE
							)
   
    -----------------------------------Gross Payments-------------------------------------
    SELECT CONVERT(VARCHAR(50), LTRIM(RTRIM(c.claim)))
                                  + '_'
                                  + CONVERT(VARCHAR(10), LTRIM(RTRIM(ci.clmant)))
                                  + '_'
                                  + ISNULL(NULLIF(CONVERT(VARCHAR(10), LTRIM(RTRIM(ci.loss))),' '),'X')
                                  + '_'
                                  + ISNULL(NULLIF(CONVERT(VARCHAR(10), LTRIM(RTRIM(ci.loss2))),' '),'X') AS CLM_CD,
           CONVERT(VARCHAR(50), LTRIM(RTRIM(c.claim)))
                                  + '_'
                                  + CONVERT(VARCHAR(10), LTRIM(RTRIM(ci.clmant)))
                                  + '_'
                                  + ISNULL(NULLIF(CONVERT(VARCHAR(10), LTRIM(RTRIM(ci.loss))),' '),'X')
                                  + '_'
                                  + ISNULL(NULLIF(CONVERT(VARCHAR(10), LTRIM(RTRIM(ci.loss2))),' '),'X')
								  + '_'+ CONVERT(VARCHAR(10), LTRIM(RTRIM(ci.clitem))) AS SEC_CD,
           LTRIM(RTRIM(cl3.claim)) + '_' + 'GP_BANK' + '_' + LTRIM(RTRIM(CONVERT(VARCHAR(10), cl3.clmant))) + '_'
           + LTRIM(RTRIM(CONVERT(VARCHAR(10), cl3.clitem))) + '_' + LTRIM(RTRIM(cl3.cpc_cd)) + '_'
           + LTRIM(RTRIM(cl3.trnty1)) + '_' + LTRIM(RTRIM(cl3.branch)) + '_' + LTRIM(RTRIM(cl3.docno)) AS CLM_TRN_HDR_CD,
           '1' AS CLM_TRN_AMT_CD,
           UPPER(RTRIM(LTRIM(c.policy + '_' + CAST(c.rencnt AS VARCHAR(3))))) AS DIRECT_PLCY_CD,
           c.policy + '_' + CAST(c.rencnt AS VARCHAR(3)) + '_' + CAST(c.class AS VARCHAR(5)) AS DIRECT_SECT_CD,
		   c.policy + '_' + CAST(c.rencnt AS VARCHAR(3)) + '_' + RTRIM(c.class) + '_' + ISNULL(lob.anlyc1,'0') AS DIRECT_SECT_DTL_CD,
		   'forcing join at PSD' AS  DIRECT_COV_CD,        
           '-9999' AS RI_PLCY_CD,
           '-9999' AS RI_SECT_CD,
           '-9999' AS RI_ATTCH_SQ,
           'HKD' AS ORIG_CURR,
           '1' AS OUTSNG_PAYMNT,
           '-9999' AS OUTSNG_TYP,
           '-9999' AS FGU_AMT,
           'ALA' AS CLM_MVMT_TYP2,
           LTRIM(RTRIM(cl3.claim)) + '_' + 'GP_BANK' + '_' + LTRIM(RTRIM(CONVERT(VARCHAR(10), cl3.clmant))) + '_'
           + LTRIM(RTRIM(CONVERT(VARCHAR(10), cl3.clitem))) + '_' + LTRIM(RTRIM(cl3.cpc_cd)) + '_'
           + LTRIM(RTRIM(cl3.trnty1)) + '_' + LTRIM(RTRIM(cl3.branch)) + '_' + ISNULL(LTRIM(RTRIM(cl3.docno)),'') AS STAT_HDR_SQ,
           '1' AS STAT_SEC_SQ,
           d.kalido_join_date AS PAYMNT_DT,
           e.kalido_join_date AS ENTRY_DT,
           d.kalido_join_date AS CLM_DT_PIAD_FROM,
           d.kalido_join_date AS CLM_DT_PAID_TO,
           d.kalido_join_date AS RPTNG_DT,
           e.kalido_join_date AS POSTNG_DT,
           CONVERT(VARCHAR(40), cl3.trndat, 101) AS TRANS_DT,
		   '-9999' AS PARTICIPANT_CD,
           NULL AS PARTICIPANTSHAREOFWHOLE,
           cl3.bamtl AS TRANS_AMT,
           0 AS MVMT_AMT,
           cl3.bamtl * ex.ExchangeRate AS TRANS_AMT_USD,
           0 AS MVMT_AMT_USD,
           CASE
               WHEN cl3.releas = '0' THEN
                   '0'
               WHEN cl3.releas = '1' THEN
                   '1'
           END AS AUTH_STS,
         '-9999' AS OS_STS,
           CASE
               WHEN cl5.docno IS NOT NULL THEN 'PHK' + ISNULL(cl5.docno, '') + ISNULL(cl5.trnty1, '')+ ISNULL(LTRIM(RTRIM(CONVERT(VARCHAR(40), cl5.trndat, 112))),'') + ISNULL(cl5.dept,'') 
               ELSE
                   'PHK' + CONVERT(VARCHAR(50), LTRIM(RTRIM(c.claim))) + CONVERT(VARCHAR(10), LTRIM(RTRIM(ci.clmant)))
           END AS Payee_cd,
		   CASE WHEN ISNULL(cl3.entid,'') = '' THEN '-9999'
		      ELSE 'PHK'+cl3.entid END AS CLM_USR_CD,
           '0' AS AMT_RETAINED_FLAG,
           LEFT(ISNULL(d.kalido_join_date, e.kalido_join_date), 7) AS Genius_TRANS_DT,
           CASE WHEN ISNULL(cl5.relid,'') = '' THEN '-9999'
		      ELSE 'PHK'+cl5.relid END AS CLM_PMT_AUTH,
           '01/01/1900' AS CLM_PMT_AUTH_DATE,
           '00:00:00' AS CLM_PMT_AUTH_TIME,
           '0' AS CLM_TXN_ASLOB,
           ex.ExchangeRate AS ClaimTransactionFXRate,
           0.85 AS ICP,
           'Gross' AS ICPFlag,
           c.policy + '_' + CAST(c.rencnt AS VARCHAR(4)) AS policycode,
           10 AS loaded_by_sub_query,
           c.class AS clm100_class,
           c.riskgp,
           d.sql_date AS transaction_date,
           @source_key AS source_key,
           'HKD' AS reporting_currency_code_1,
           NULL AS reporting_currency_code_2,
           1.00 AS reporting_currency_rate_1,
           NULL AS reporting_currency_rate_2,
		   CASE WHEN cl3.trnty1 = 'W' THEN 'DRN'
				WHEN cl3.trnty1 = 'X' THEN 'CRN'
				WHEN cl5.pom = '0001' THEN 'CHQ'
				WHEN cl5.pom = '0004' THEN 'TT'
				WHEN cl5.pom = '0007' THEN 'FPS'
				WHEN cl5.pom = '0099' THEN 'IAD'
				WHEN ISNULL(xa.pomdes  ,'') <> '' THEN xa.pomdes
				WHEN cl3.trnty1 = 'Y' THEN 'RECEIPT'
				ELSE  ''			
		   END AS PAYMENTMETHOD,
		   CASE WHEN cl3.trnty1 = 'W' THEN 'DRN'
				WHEN cl3.trnty1 = 'X' THEN 'CRN'
				WHEN cl5.pom = '0001' THEN  ISNULL(NULLIF(cl5.deliver,''),'CHQ')
				WHEN cl5.pom = '0004' THEN 'TT'
				WHEN cl5.pom = '0007' THEN 'FPS'
				WHEN cl5.pom = '0099' THEN 'IAD'
				WHEN ISNULL(cl5.deliver,'') <> '' THEN cl5.deliver
				WHEN cl3.trnty1 = 'Y' THEN 'RECEIPT'
				WHEN ISNULL(xa.pomdes  ,'') <> '' THEN xa.pomdes
				ELSE ''							
		   END AS PAYMENTDELIVERYTYPE
    FROM	AW_SRC.premium_hongkong.clm130_delta AS cl3
			INNER JOIN AW_SRC.premium_hongkong.clm100_delta AS c ON c.claim = cl3.claim    
			INNER JOIN AW_SRC.premium_hongkong.clm120_delta AS ci ON ci.clmant = cl3.clmant
												   AND ci.clitem = cl3.clitem
												   AND ci.claim = cl3.claim
			LEFT JOIN AW_SRC.premium_hongkong.clm200_delta AS cl5 ON cl3.docno = cl5.docno 
												   AND
												   (
													   cl3.trndat = cl5.trndat
													   OR cl3.entdat = cl5.reldat
												   )
												   AND cl3.trnty1 = cl5.trnty1
												   AND cl5.archived = 0

			--LEFT JOIN (SELECT claim,vcount,SUM(risi_p) AS coins_per FROM #coinsurance_reserves GROUP BY claim,vcount)AS co_ins ON co_ins.claim = cl3.claim 
			--								   AND c.class IN ('VCC','VCR','VCTL','VCTN','VCTU') 
			--LEFT JOIN DM_DataStandard.premium.MovementTypeMap mvt ON cl3.cpc_cd = mvt.PremiumMovementTypeCode
			LEFT JOIN DM_DataStandard.premium.CurrencyMap cur ON cl3.curcod = cur.PremiumCurrencyCode
			LEFT JOIN ETL.dbo.day d ON cl3.trndat = d.sql_date
			LEFT JOIN ETL.dbo.day e ON cl3.entdat = e.sql_date
			CROSS APPLY AW_STG.dbo.get_transaction_date_edw2 (d.sql_date,'1900-01-01') gap
			LEFT JOIN EDW_PREPROD.dbo.accounting_periods ap ON ap.accounting_period_key = gap.accounting_period_key
			LEFT JOIN EDW_PREPROD.dbo.LOOKUP_GENIUS_CURRENCYRATES ex ON ap.accounting_period_code = ex.JoinMonth AND ex.CurrencyCode = 'HKD'
			--LEFT JOIN EDW_PREPROD.dbo.LOOKUP_GENIUS_CURRENCYRATES ex1 ON ap.accounting_period_code = ex1.JoinMonth AND ex1.CurrencyCode = cur.CurrencyCode COLLATE Latin1_General_CI_AI
   			LEFT JOIN DM_DataStandard.premium.map_sectiondetail_lob_hk lob ON lob.class = c.class
			LEFT JOIN AW_SRC.premium_hongkong.xmma02 xa ON cl5.pom = xa.pom
    WHERE cl3.bamtl <> 0.00
          AND ISNULL(cl3.releas, 0) = 1		  
		  AND EXISTS (SELECT 1 FROM  #CLMENTRY ce WHERE  ce.claim = c.claim)
		  AND c.archived = 0
		  AND ci.archived = 0
		  AND cl3.archived = 0
		   
    UNION ALL

    -----------------------------------Gross Payments Reversals= O/S Gross Reserves-------------------------------------
    SELECT CONVERT(VARCHAR(50), LTRIM(RTRIM(c.claim)))
                                  + '_'
                                  + CONVERT(VARCHAR(10), LTRIM(RTRIM(ci.clmant)))
                                  + '_'
                                  + ISNULL(NULLIF(CONVERT(VARCHAR(10), LTRIM(RTRIM(ci.loss))),' '),'X')
                                  + '_'
                                  + ISNULL(NULLIF(CONVERT(VARCHAR(10), LTRIM(RTRIM(ci.loss2))),' '),'X') AS CLM_CD,
           CONVERT(VARCHAR(50), LTRIM(RTRIM(c.claim)))
                                  + '_'
                                  + CONVERT(VARCHAR(10), LTRIM(RTRIM(ci.clmant)))
                                  + '_'
                                  + ISNULL(NULLIF(CONVERT(VARCHAR(10), LTRIM(RTRIM(ci.loss))),' '),'X')
                                  + '_'
                                  + ISNULL(NULLIF(CONVERT(VARCHAR(10), LTRIM(RTRIM(ci.loss2))),' '),'X')
								  + '_'+ CONVERT(VARCHAR(10), LTRIM(RTRIM(ci.clitem))) AS SEC_CD,
           LTRIM(RTRIM(cl3.claim)) + '_' + 'GPR_BANK' + '_' + LTRIM(RTRIM(CONVERT(VARCHAR(10), cl3.clmant))) + '_'
           + LTRIM(RTRIM(CONVERT(VARCHAR(10), cl3.clitem))) + '_' + LTRIM(RTRIM(cl3.cpc_cd)) + '_'
           + LTRIM(RTRIM(cl3.trnty1)) + '_' + LTRIM(RTRIM(cl3.branch)) + '_' + ISNULL(LTRIM(RTRIM(cl3.docno)),'') AS CLM_TRN_HDR_CD,
           '1' AS CLM_TRN_AMT_CD,
           c.policy + '_' + CAST(c.rencnt AS VARCHAR(3)) AS DIRECT_PLCY_CD,
           c.policy + '_' + CAST(c.rencnt AS VARCHAR(3)) + '_' + CAST(c.class AS VARCHAR(5)) AS DIRECT_SECT_CD,
           c.policy + '_' + CAST(c.rencnt AS VARCHAR(3)) + '_' + RTRIM(c.class) + '_' + ISNULL(lob.anlyc1,'0') AS DIRECT_SECT_DTL_CD,
		   'forcing join at PSD' AS  DIRECT_COV_CD,        
           '-9999' AS RI_PLCY_CD,
           '-9999' AS RI_SECT_CD,
           '-9999' AS RI_ATTCH_SQ,
           'HKD' AS ORIG_CURR, /*Changed to Reserve Currency Code*/
           '0' AS OUTSNG_PAYMNT,
           '1' AS OUTSNG_TYP,
           '-9999' AS FGU_AMT,
           'ALA' AS CLM_MVMT_TYP2,
           LTRIM(RTRIM(cl3.claim)) + '_' + 'GPR_BANK' + '_' + LTRIM(RTRIM(CONVERT(VARCHAR(10), cl3.clmant))) + '_'
           + LTRIM(RTRIM(CONVERT(VARCHAR(10), cl3.clitem))) + '_' + LTRIM(RTRIM(cl3.cpc_cd)) + '_'
           + LTRIM(RTRIM(cl3.trnty1)) + '_' + LTRIM(RTRIM(cl3.branch)) + '_' + LTRIM(RTRIM(cl3.docno)) AS STAT_HDR_SQ,
           '1' AS STAT_SEC_SQ,
           '1900M01D01' AS PAYMNT_DT,
           e.kalido_join_date AS ENTRY_DT,
           '1900M01D01' AS CLM_DT_PIAD_FROM,
           '1900M01D01' AS CLM_DT_PAID_TO,
           d.kalido_join_date AS RPTNG_DT,
           e.kalido_join_date AS POSTNG_DT,
           CONVERT(VARCHAR(40), cl3.trndat, 101) AS TRANS_DT,
		          '-9999' AS PARTICIPANT_CD,
           NULL AS PARTICIPANTSHAREOFWHOLE,
           '0' AS TRANS_AMT,
           -1 * cl3.bamtl AS MVMT_AMT,   --Reserve CCY is used for exact outstandings
           '0' AS TRANS_AMT_USD,
           -1 * cl3.bamtl * ex.ExchangeRate AS MVMT_AMT_USD,            --SGD * USD ex rate
           '1' AS AUTH_STS,
           '1' AS OS_STS,
           CASE
		    WHEN cl5.docno IS NOT NULL THEN 'PHK' + ISNULL(cl5.docno, '') + ISNULL(cl5.trnty1, '')+ ISNULL(LTRIM(RTRIM(CONVERT(VARCHAR(40), cl5.trndat, 112))),'') + ISNULL(cl5.dept,'') 
               ELSE
                   'PHK' + CONVERT(VARCHAR(50), LTRIM(RTRIM(c.claim))) + CONVERT(VARCHAR(10), LTRIM(RTRIM(ci.clmant)))
           END AS Payee_cd,
		   CASE WHEN ISNULL(cl3.entid,'') = '' THEN '-9999'
		      ELSE 'PHK'+cl3.entid END AS CLM_USR_CD,
           '0' AS AMT_RETAINED_FLAG,
           LEFT(ISNULL(d.kalido_join_date, e.kalido_join_date), 7) AS Genius_TRANS_DT,
           CASE WHEN ISNULL(cl5.relid,'') = '' THEN '-9999'
		      ELSE 'PHK'+cl5.relid END AS CLM_PMT_AUTH,           --default it to claim user code wherever you can 
           '01/01/1900' AS CLM_PMT_AUTH_DATE,
           '00:00:00' AS CLM_PMT_AUTH_TIME,
           '0' AS CLM_TXN_ASLOB,
           ex.ExchangeRate AS ClaimTransactionFXRate,
           0.85 AS ICP,
           'Gross' AS ICPFlag,
           c.policy + '_' + CAST(c.rencnt AS VARCHAR(4)) AS policycode,
           11 AS loaded_by_sub_query,
           c.class AS clm100_class,
           c.riskgp,
           d.sql_date AS transaction_date,
           @source_key AS source_key,
           'HKD' AS reporting_currency_code_1,
           NULL AS reporting_currency_code_2,
           1.00 AS reporting_currency_rate_1,
           NULL AS reporting_currency_rate_2,
		   NULL AS PAYMENTMETHOD,
		   NULL AS PAYMENTDELIVERYTYPE
    FROM AW_SRC.premium_hongkong.clm130_delta AS cl3
        INNER JOIN AW_SRC.premium_hongkong.clm100_delta AS c ON c.claim = cl3.claim
        INNER JOIN AW_SRC.premium_hongkong.clm120_delta AS ci ON ci.clmant = cl3.clmant
													   AND ci.clitem = cl3.clitem
													   AND ci.claim = cl3.claim
        LEFT JOIN AW_SRC.premium_hongkong.clm200_delta AS cl5 ON cl3.docno = cl5.docno
													   AND
													   (
														   cl3.trndat = cl5.trndat
														   OR cl3.entdat = cl5.reldat
													   )
													   AND cl3.trnty1 = cl5.trnty1
													   AND cl5.archived = 0
        --LEFT JOIN (SELECT claim,vcount,SUM(risi_p) AS coins_per FROM #coinsurance_reserves GROUP BY claim,vcount) AS co_ins	ON co_ins.claim = cl3.claim 
		--								   AND c.class IN ('VCC','VCR','VCTL','VCTN','VCTU') 
        --LEFT JOIN DM_DataStandard.premium.MovementTypeMap mvt ON cl3.cpc_cd = mvt.PremiumMovementTypeCode
        --LEFT JOIN DM_DataStandard.premium.CurrencyMap cur ON c.rescur = cur.PremiumCurrencyCode
        LEFT JOIN ETL.dbo.day d ON cl3.trndat = d.sql_date
        LEFT JOIN ETL.dbo.day e ON cl3.entdat = e.sql_date
		CROSS APPLY AW_STG.dbo.get_transaction_date_edw2 (d.sql_date,'1900-01-01') gap
		LEFT JOIN EDW_PREPROD.dbo.accounting_periods ap ON ap.accounting_period_key = gap.accounting_period_key
        LEFT JOIN EDW_PREPROD.dbo.LOOKUP_GENIUS_CURRENCYRATES ex ON ap.accounting_period_code = ex.JoinMonth AND ex.CurrencyCode = 'HKD'
		--LEFT JOIN EDW_PREPROD.dbo.LOOKUP_GENIUS_CURRENCYRATES ex1 ON ap.accounting_period_code = ex1.JoinMonth AND ex1.CurrencyCode = cur.CurrencyCode COLLATE Latin1_General_CI_AI
        LEFT JOIN DM_DataStandard.premium.map_sectiondetail_lob_hk lob ON lob.class = c.class
    WHERE cl3.bamtl <> 0.00
          AND ISNULL(cl3.releas, 0) = 1
		  AND EXISTS (SELECT 1 FROM  #CLMENTRY ce WHERE  ce.claim = c.claim)
		  AND c.archived = 0
		  AND ci.archived = 0
		  AND cl3.archived = 0

    SET @vn_rows_processed_temp = @vn_rows_processed_temp + ROWCOUNT_BIG();
    SET @vn_rows_processed = @vn_rows_processed_temp;

	/*-------------------------------------------------------------------*/
    --Logic to handle/derive accounting dates for PRE & POST acquisition transactions--
    --for POST acquisition data--

    UPDATE	c
    SET		c.RPTNG_DT = rpt.kalido_join_date,
			c.Genius_TRANS_DT = ap.kalido_join_date
    FROM	EDW_Staging.premium_hk.tds_claims c
			CROSS APPLY AW_STG.dbo.get_transaction_date_edw2 (c.transaction_date, '1900-01-01') f --reporting date or transaction date
			LEFT JOIN EDW_PREPROD.dbo.accounting_periods ap ON ap.accounting_period_key = f.accounting_period_key
			LEFT JOIN ETL.dbo.day rpt ON rpt.sql_date = f.new_transaction_date
    WHERE	c.source_key = @source_key
			AND c.transaction_date >= '2015-04-01'
			AND c.loaded_by_sub_query IN (10,11);

   /* --for PRE acquisition data (to be removed after 1st load or historical data load since it will not be applicable for delta loads)-- */
    UPDATE c
    SET		c.Genius_TRANS_DT = ap.kalido_join_date, --accounting period code
			c.RPTNG_DT = rpt.kalido_join_date,
			c.TRANS_AMT_USD = CAST(c.TRANS_AMT AS MONEY) * ex1.ExchangeRate,
			c.MVMT_AMT_USD = CAST(c.MVMT_AMT AS MONEY) * ex1.ExchangeRate,
			c.ClaimTransactionFXRate = ex1.ExchangeRate,
			c.reporting_currency_rate_1 = (CASE WHEN c.ORIG_CURR = 'HKD' THEN 1.00 ELSE IIF(c.ORIG_CURR = 'USD',1,ex1.ExchangeRate)/ex.ExchangeRate END)
    FROM	EDW_Staging.premium_hk.tds_claims c
			LEFT JOIN ETL.dbo.day d ON d.sql_date = CAST(c.transaction_date AS DATETIME)
			LEFT JOIN EDW_PREPROD.dbo.accounting_periods ap ON ap.accounting_period_key = d.premium_accounting_period_key
			LEFT JOIN ETL.dbo.day rpt ON rpt.sql_date = ap.accounting_period_date
			LEFT JOIN EDW_PREPROD.dbo.LOOKUP_GENIUS_CURRENCYRATES AS ex ON ex.CurrencyCode = 'HKD' AND ex.JoinMonth = ap.accounting_period_code
			LEFT JOIN EDW_PREPROD.dbo.LOOKUP_GENIUS_CURRENCYRATES AS ex1 ON ex1.CurrencyCode = c.ORIG_CURR COLLATE DATABASE_DEFAULT AND ex1.JoinMonth = ap.accounting_period_code
    WHERE	c.source_key = @source_key
			AND c.transaction_date < '2015-04-01'
			AND c.loaded_by_sub_query IN (10,11);
     
    /*-------------------------------------------------------------------*/

    UPDATE EDW_Staging.premium_hk.tds_claims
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

    SELECT @vdt_data_datetime = (SELECT sql_date FROM ETL.dbo.day WHERE today = 1);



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

