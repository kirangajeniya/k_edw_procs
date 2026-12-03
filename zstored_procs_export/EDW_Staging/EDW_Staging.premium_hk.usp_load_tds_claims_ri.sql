-- Database: EDW_Staging
-- Schema: premium_hk
-- Procedure: usp_load_tds_claims_ri


CREATE PROCEDURE premium_hk.usp_load_tds_claims_ri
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
    SELECT @source_key = source_key
      FROM Insight.dbo.sources
     WHERE source_name = 'PREMIUM HONG KONG';

	/*--premium HK post acquisition claims to be loaded--*/
    IF OBJECT_ID('tempdb.dbo.#clmentry') IS NOT NULL
        DROP TABLE #clmentry;


    SELECT DISTINCT
           c.claim,
           c.policy,
           c.rencnt
    INTO #clmentry
    FROM AW_SRC.premium_hongkong.clm100_delta AS c     
    WHERE EXISTS(
            SELECT 1 FROM EDW_Staging.premium_hk.policy_postacquisition AS pp
			WHERE pp.policy = c.policy
			AND pp.rencnt = c.rencnt
          )
	AND c.archived = 0	;
    CREATE INDEX temp ON #clmentry (claim);


		IF OBJECT_ID('tempdb.dbo.#coinsurance_reserves') IS NOT NULL
	DROP TABLE #coinsurance_reserves;


	SELECT  cr.claim,
			csftq,
			cr.rico
	INTO #coinsurance_reserves 
	FROM    AW_SRC.premium_hongkong.clm300_delta AS cr
	INNER JOIN #clmentry AS C2 ON C2.claim = cr.claim
	INNER JOIN Aw_SRC.premium_hongkong.clm100_delta AS CD ON CD.claim = CR.claim
	INNER JOIN AW_SRC.premium_hongkong.xmm016 AS X ON X.class = cD.class
	WHERE cr.rico IN ('0137605','0434698','BR00388','BR00399','0300740','BR01039')---co ins
	AND CD.class In ('VCC','VCR','VCTL','VCTN','VCTU')
	AND CD.archived = 0
	AND CR.archived = 0
	AND ((ISNULL(CD.undyr,YEAR(CD.losdat)) <= 2004 AND cr.rico IN ( '0137605','0434698','BR00388','BR00399' ) )
			OR 
			(ISNULL(CD.undyr,YEAR(CD.losdat)) >= 2005 AND cr.rico IN (  '0137605','0300740','0434698','BR00388','BR00399' ) )
			OR 
		(ISNULL(CD.undyr,YEAR(CD.losdat)) >= 2005 AND cr.rico IN ( 'BR01039' ) AND X.anlyc1 <> '1281' )
		);

   --dataset for Ceded reserves based on the Gross reserves and the participant allocation--
    IF OBJECT_ID('tempdb.dbo.#ceded_reserves') IS NOT NULL
        DROP TABLE #ceded_reserves;

	   SELECT cr.claim,
			   csftq,
               cr.rico,
			   cr.vcount,
               (cr.risi_p / 100) AS risi_p,
			   (cr.risi_p / 100) AS ORIG_risi_p,
		        CAST(0.0 AS NUMERIC(18,6)) AS w_risi_p,               
               entdat,
   		       ROW_NUMBER() OVER (PARTITION BY cr.claim, cr.csftq, cr.rico ORDER BY cr.vcount ) AS rn
		INTO #ceded_reserves
        FROM AW_SRC.premium_hongkong.Clm300_delta cr
            INNER JOIN #clmentry c
                ON c.claim = cr.claim 
		WHERE cr.archived = 0;  



		--cumulative risi_p adjustments
		UPDATE CR
		SET cr.risi_p = cr.risi_p - prev.ORIG_risi_p
		FROM #ceded_reserves AS CR
		LEFT JOIN #ceded_reserves AS prev
		ON prev.claim = CR.claim
		AND prev.csftq = CR.csftq
		AND prev.rico = CR.rico
		AND prev.rn+1 = CR.rn
		WHERE prev.claim IS NOT NULL;


		  --quota share Adjustments
		 ;       WITH cte_w_risp_p AS
		(
		            SELECT  claim,SUM( risi_p ) AS sum_risi_p
					FROM #ceded_reserves
					WHERE csftq <> 'W'
					GROUP BY claim
		)
		UPDATE  cr
		SET		w_risi_p =  sum_risi_p 
		FROM #ceded_reserves AS cr 
		INNER JOIN cte_w_risp_p ON cr.claim = cte_w_risp_p.claim 
		WHERE cr.csftq  = 'W';

       	   	   	
	   CREATE INDEX tempcr ON #ceded_reserves (claim,csftq,rico);

	
	IF EXISTS (
		SELECT      1
  FROM      #ceded_reserves ceded
 INNER JOIN AW_SRC.premium_hongkong.xmm600_delta AS p
    ON ceded.rico = p.acno
 WHERE      (   p.name LIKE '%treaty%'
           OR   p.name LIKE '%quota%')
 AND p.archived = 0
 AND     ceded.csftq <> 'F'
   AND      NOT EXISTS (   SELECT 1
                             FROM DM_DataStandard.premium.TreatyParticipantMapStatic tms
                            WHERE tms.TreatyCode = ceded.rico
                              AND tms.source_key = 7)
		)
	BEGIN 
	  RAISERROR ('Treary participants missing for a Premium HK rico', -- Message text.
				16, -- Severity.
				1 -- State.
						 );
	END

    --create gross reserve dataset to handle multiple/distinct txns with same attributes
   IF OBJECT_ID('tempdb.dbo.#gross_reserves') IS NOT NULL
        DROP TABLE #gross_reserves;

   SELECT gr.claim,
           gr.clitem,
           gr.clmant,
           gr.cpc_cd,
           gr.entdat,
           gr.entid,
           ISNULL(gr.enttim,'00:00:00') AS enttim,
           SUM(gr.res) AS res,
           gr.trndat,
           SUM(gr.res_r) AS res_r
    INTO #gross_reserves
    FROM AW_SRC.premium_hongkong.clm131_delta AS gr
        INNER JOIN #clmentry ce
            ON ce.claim = gr.claim
	WHERE gr.archived = 0
    GROUP BY gr.claim,
             gr.clitem,
             gr.clmant,
             gr.cpc_cd,
             gr.entdat,
             gr.entid,
             gr.enttim,
             gr.trndat

    CREATE INDEX TMP_GROSS_RESERVES
    ON #gross_reserves (
                           claim,
                           clitem,
                           clmant
                       );
    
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
							reporting_currency_rate_2
							)
  
  
    -----------------------------------Ceded Payments-------------------------------------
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
			LTRIM(RTRIM(cl3.claim)) + '_' + 'CP' + '_' + LTRIM(RTRIM(CONVERT(VARCHAR(10), cl3.clmant))) + '_'
           + LTRIM(RTRIM(CONVERT(VARCHAR(10), cl3.clitem))) + '_' + LTRIM(RTRIM(cl3.cpc_cd)) + '_'
           + LTRIM(RTRIM(cl3.orgtrn)) + '_' + LTRIM(RTRIM(cl3.csftq)) + '_' 
           + LTRIM(RTRIM(cl3.currec)) + '_' + ISNULL(LTRIM(RTRIM(cl3.trndoc)),'') + '_' + LTRIM(RTRIM(cl3.orgdoc)) AS CLM_TRN_HDR_CD,
           '2' AS CLM_TRN_AMT_CD,
           c.policy + '_' + CAST(c.rencnt AS VARCHAR(3)) AS DIRECT_PLCY_CD,
           c.policy + '_' + CAST(c.rencnt AS VARCHAR(3)) + '_' + CAST(c.class AS VARCHAR(5)) AS DIRECT_SECT_CD,
             c.policy + '_' + CAST(c.rencnt AS VARCHAR(3)) + '_' + RTRIM(c.class) + '_' + ISNULL(lob.anlyc1,'0') AS DIRECT_SECT_DTL_CD,
		   'forcing join at PSD' AS  DIRECT_COV_CD,        
           CASE
               WHEN tty.TreatyCode IS NOT NULL THEN
                   'PHK' + UPPER(CAST(cl3.rico AS VARCHAR(20))) + '01001'
               WHEN tty.TreatyCode IS NULL THEN
                   'RI' + '_' + c.policy + '_' + CAST(c.rencnt AS VARCHAR(3)) + '_' + RTRIM(c.class) + '_' + ISNULL(lob.anlyc1,'0')
               ELSE
                   '-9999'
           END AS RI_PLCY_CD,
           CASE
               WHEN tty.TreatyCode IS NOT NULL THEN
                   'PHK' + UPPER(CAST(cl3.rico AS VARCHAR(20))) + '01'
               WHEN tty.TreatyCode IS NULL THEN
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
           LTRIM(RTRIM(cl3.claim)) + '_' + 'CP' + '_' + LTRIM(RTRIM(CONVERT(VARCHAR(10), cl3.clmant))) + '_'
           + LTRIM(RTRIM(CONVERT(VARCHAR(10), cl3.clitem))) + '_' + LTRIM(RTRIM(cl3.cpc_cd)) + '_'
           + LTRIM(RTRIM(cl3.orgtrn)) + '_' + LTRIM(RTRIM(cl3.csftq)) + '_' + LTRIM(RTRIM(cl3.csftq)) + '_'
           + LTRIM(RTRIM(cl3.currec)) + '_' + ISNULL(LTRIM(RTRIM(cl3.trndoc)),'') + '_' + LTRIM(RTRIM(cl3.orgdoc)) AS STAT_HDR_SQ,
           '1' AS STAT_SEC_SQ,
           d.kalido_join_date AS PAYMNT_DT,
           e.kalido_join_date AS ENTRY_DT,
           d.kalido_join_date AS CLM_DT_PIAD_FROM,
           d.kalido_join_date AS CLM_DT_PAID_TO,
           d.kalido_join_date AS RPTNG_DT,
           d.kalido_join_date AS POSTNG_DT,
           CONVERT(VARCHAR(40), cl3.trndat, 101) AS TRANS_DT,
           CASE
               WHEN tty.TreatyCode IS NULL THEN
                   'PHK' + cl3.rico
               ELSE
                   'PHK' +tty.ParticipantCode
           END AS PARTICIPANT_CD,
           CASE WHEN tty.TreatyCode IS NULL THEN 1
                ELSE tty.ParticipantShareOfWhole
            END AS PARTICIPANTSHAREOFWHOLE,
           -1 * cl3.ramt * (CASE WHEN tty.TreatyCode IS NULL THEN 1  ELSE tty.ParticipantShareOfWhole END) AS TRANS_AMT, /*Changed the sign for Ceded Transactions*/
           0 AS MVMT_AMT,
           -1 * cl3.ramt * (CASE WHEN cur.CurrencyCode = 'USD' THEN 1 ELSE ex1.ExchangeRate END) * 
		   (CASE WHEN tty.TreatyCode IS NULL THEN 1 ELSE tty.ParticipantShareOfWhole END ) AS TRANS_AMT_USD,         /*Changed the sign for Ceded Transactions*/
           0 AS MVMT_AMT_USD,
           '1' AS AUTH_STS,
           '-9999' AS OS_STS,
           CASE WHEN ci.claim IS NULL THEN '-9999' ELSE 'PHK' + CONVERT(VARCHAR(50), LTRIM(RTRIM(c.claim))) + CONVERT(VARCHAR(10), LTRIM(RTRIM(ci.clmant))) END AS PAYEE_CD,
           CASE WHEN ISNULL(cl3.entid,'') = '' THEN '-9999' ELSE 'PHK'+cl3.entid END AS CLM_USR_CD,
            '0' AS AMT_RETAINED_FLAG,
            LEFT(ISNULL(d.kalido_join_date, e.kalido_join_date), 7) AS Genius_TRANS_DT,
            CASE WHEN ISNULL(cl3.entid,'') = '' THEN '-9999' ELSE 'PHK'+cl3.entid END AS CLM_PMT_AUTH,
           '01/01/1900' AS CLM_PMT_AUTH_DATE,
           '00:00:00' AS CLM_PMT_AUTH_TIME,
           '0' AS CLM_TXN_ASLOB,
           CASE WHEN cur.CurrencyCode = 'USD' THEN 1 ELSE ex1.ExchangeRate END AS ClaimTransactionFXRate, 
           0.85 AS ICP,
           '-9999' AS ICPFlag,
           c.policy + '_' + CAST(c.rencnt AS VARCHAR(4)) AS policycode,
           4 AS loaded_by_sub_query,
           c.class AS clm100_class,
           c.riskgp,
           d.sql_date AS transaction_date,
           @source_key AS source_key,
           'HKD' AS reporting_currency_code_1,
           NULL AS reporting_currency_code_2,
           (CASE WHEN cur.CurrencyCode = 'HKD' THEN 1.00 ELSE cl3.ramtl/cl3.ramt END) AS reporting_currency_rate_1,
           NULL AS reporting_currency_rate_2
	    FROM	AW_SRC.premium_hongkong.clm301_delta AS cl3
				INNER JOIN AW_SRC.premium_hongkong.clm100_delta AS c ON c.claim = cl3.claim    
				INNER JOIN AW_SRC.premium_hongkong.clm120_delta AS ci ON ci.clmant = cl3.clmant AND ci.clitem = cl3.clitem AND ci.claim = cl3.claim
				LEFT JOIN DM_DataStandard.premium.TreatyParticipantMapStatic tty ON tty.TreatyCode = cl3.rico AND tty.source_key = @source_key
        LEFT JOIN DM_DataStandard.premium.MovementTypeMap mvt ON cl3.cpc_cd = mvt.PremiumMovementTypeCode
        LEFT JOIN DM_DataStandard.premium.CurrencyMap cur ON cl3.currec = cur.PremiumCurrencyCode
        LEFT JOIN ETL.dbo.day d ON cl3.trndat = d.sql_date
        LEFT JOIN ETL.dbo.day e ON cl3.entdat = e.sql_date
		CROSS APPLY AW_STG.dbo.get_transaction_date_edw2 (d.sql_date,'1900-01-01') gap
		LEFT JOIN EDW_PREPROD.dbo.accounting_periods ap ON ap.accounting_period_key = gap.accounting_period_key

        --LEFT JOIN EDW_PREPROD.dbo.LOOKUP_GENIUS_CURRENCYRATES ex ON ap.accounting_period_code = ex.JoinMonth AND ex.CurrencyCode = 'HKD'
        LEFT JOIN EDW_PREPROD.dbo.LOOKUP_GENIUS_CURRENCYRATES ex1 ON ap.accounting_period_code = ex1.JoinMonth AND ex1.CurrencyCode = cur.CurrencyCode COLLATE DATABASE_DEFAULT
   		LEFT JOIN DM_DataStandard.premium.map_sectiondetail_lob_hk lob ON lob.class = c.class
    WHERE	EXISTS (SELECT 1 FROM  #CLMENTRY ce WHERE  ce.claim = c.claim)
			AND NOT EXISTS (SELECT 1 FROM #coinsurance_reserves AS Coins WHERE Coins.claim = cl3.claim AND Coins.rico = cl3.rico)--Exclude Co Insurance claims
			AND c.archived = 0
			AND ci.archived = 0
			AND cl3.archived = 0
			AND cl3.ramt != 0.00

    
	 UNION ALL

    -----------------------------------Ceded Payments reversal(Gross payment x RI% reversals) = O/S Ceded Reserves-------------------------------------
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
           LTRIM(RTRIM(cl3.claim)) + '_' + 'CPR' + '_' + LTRIM(RTRIM(CONVERT(VARCHAR(10), cl3.clmant))) + '_'
           + LTRIM(RTRIM(CONVERT(VARCHAR(10), cl3.clitem))) + '_' + LTRIM(RTRIM(cl3.cpc_cd)) + '_'
           + LTRIM(RTRIM(cl3.orgtrn)) + '_' + LTRIM(RTRIM(cl3.csftq)) + '_' 
           + LTRIM(RTRIM(cl3.currec)) + '_' + ISNULL(LTRIM(RTRIM(cl3.trndoc)),'') + '_' + LTRIM(RTRIM(cl3.orgdoc)) AS CLM_TRN_HDR_CD,
           '2' AS CLM_TRN_AMT_CD,
           c.policy + '_' + CAST(c.rencnt AS VARCHAR(3)) AS DIRECT_PLCY_CD,
           c.policy + '_' + CAST(c.rencnt AS VARCHAR(3)) + '_' + CAST(c.class AS VARCHAR(5)) AS DIRECT_SECT_CD,
           c.policy + '_' + CAST(c.rencnt AS VARCHAR(3)) + '_' + RTRIM(c.class) + '_' + ISNULL(lob.anlyc1,'0') AS DIRECT_SECT_DTL_CD,
		   'forcing join at PSD' AS  DIRECT_COV_CD,        
           CASE
               WHEN tty.TreatyCode IS NOT NULL THEN
                   'PHK' + UPPER(CAST(cl3.rico AS VARCHAR(20))) + '01001'
               WHEN tty.TreatyCode IS NULL THEN
                   'RI' + '_' + c.policy + '_' + CAST(c.rencnt AS VARCHAR(3)) + '_' + RTRIM(c.class) + '_' + ISNULL(lob.anlyc1,'0')
               ELSE
                   '-9999'
           END AS RI_PLCY_CD,
           CASE
               WHEN tty.TreatyCode IS NOT NULL THEN
                   'PHK' + UPPER(CAST(cl3.rico AS VARCHAR(20))) + '01'
               WHEN tty.TreatyCode IS NULL THEN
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
           LTRIM(RTRIM(cl3.claim)) + '_' + 'CPR' + '_' + LTRIM(RTRIM(CONVERT(VARCHAR(10), cl3.clmant))) + '_'
           + LTRIM(RTRIM(CONVERT(VARCHAR(10), cl3.clitem))) + '_' + LTRIM(RTRIM(cl3.cpc_cd)) + '_'
           + LTRIM(RTRIM(cl3.orgtrn)) + '_' + LTRIM(RTRIM(cl3.csftq)) + '_' 
           + LTRIM(RTRIM(cl3.currec)) + '_' + ISNULL(LTRIM(RTRIM(cl3.trndoc)),'') + '_' + LTRIM(RTRIM(cl3.orgdoc)) AS STAT_HDR_SQ,
           '1' AS STAT_SEC_SQ,
           '1900M01D01' AS PAYMNT_DT,
           d.kalido_join_date AS ENTRY_DT,
           '1900M01D01' AS CLM_DT_PIAD_FROM,
           '1900M01D01' AS CLM_DT_PAID_TO,
           d.kalido_join_date AS RPTNG_DT,
           d.kalido_join_date AS POSTNG_DT,
           CONVERT(VARCHAR(40), CAST(d.sql_date AS DATE), 101) AS TRANS_DT,
           CASE
               WHEN tty.TreatyCode IS NULL THEN
                   'PHK' +cl3.rico
               ELSE
                   'PHK' +tty.ParticipantCode 
           END AS PARTICIPANT_CD,
           CASE
                WHEN tty.TreatyCode IS NULL THEN 1
                ELSE tty.ParticipantShareOfWhole
            END AS PARTICIPANTSHAREOFWHOLE,
           0 AS TRANS_AMT,
           cl3.ramtr * (CASE WHEN tty.TreatyCode IS NULL THEN 1  ELSE tty.ParticipantShareOfWhole END) AS MVMT_AMT,
           0 AS TRANS_AMT_USD,
           cl3.ramtr * (CASE WHEN cur.CurrencyCode = 'USD' THEN 1 ELSE ex1.ExchangeRate END)* (CASE WHEN tty.TreatyCode IS NULL THEN 1  ELSE tty.ParticipantShareOfWhole END) AS MVMT_AMT_USD,
           '1' AS AUTH_STS,
           '1' AS OS_STS,
           CASE
               WHEN ci.claim IS NULL THEN
                   '-9999'
               ELSE
                   'PHK' + CONVERT(VARCHAR(50), LTRIM(RTRIM(c.claim))) + CONVERT(VARCHAR(10), LTRIM(RTRIM(ci.clmant)))
           END AS PAYEE_CD,
           CASE WHEN ISNULL(cl3.entid,'') = '' THEN '-9999' ELSE 'PHK'+cl3.entid END AS CLM_USR_CD,
		   '0' AS AMT_RETAINED_FLAG,
           LEFT(ISNULL(d.kalido_join_date, e.kalido_join_date), 7) AS Genius_TRANS_DT,
           CASE WHEN ISNULL(cl3.entid,'') = '' THEN '-9999' ELSE 'PHK'+cl3.entid END AS CLM_PMT_AUTH,
           '01/01/1900' AS CLM_PMT_AUTH_DATE,
           '00:00:00' AS CLM_PMT_AUTH_TIME,
           '0' AS CLM_TXN_ASLOB,
           (CASE WHEN cur.CurrencyCode = 'USD' THEN 1 ELSE ex1.ExchangeRate END) AS ClaimTransactionFXRate,
           0.85 ICP,
           '-9999' AS ICPFlag,
           c.policy + '_' + CAST(c.rencnt AS VARCHAR(4)) AS policycode,
           5 AS loaded_by_sub_query,
           c.class AS clm100_class,
           c.riskgp,
           d.sql_date AS transaction_date,
           @source_key AS source_key,
           'HKD' AS reporting_currency_code_1,
           NULL AS reporting_currency_code_2,
           (CASE WHEN cur.CurrencyCode = 'HKD' THEN 1.00 ELSE cl3.ramtl/cl3.ramtr END) AS reporting_currency_rate_1,
           NULL AS reporting_currency_rate_2    
    FROM AW_SRC.premium_hongkong.clm301_delta AS cl3
        INNER JOIN AW_SRC.premium_hongkong.clm100_delta AS c ON c.claim = cl3.claim    
        INNER JOIN AW_SRC.premium_hongkong.clm120_delta AS ci ON ci.clmant = cl3.clmant
												   AND ci.clitem = cl3.clitem
												   AND ci.claim = cl3.claim
       LEFT JOIN DM_DataStandard.premium.TreatyParticipantMapStatic tty ON tty.TreatyCode = cl3.rico
																	  AND tty.source_key = @source_key
        LEFT JOIN DM_DataStandard.premium.MovementTypeMap mvt ON cl3.cpc_cd = mvt.PremiumMovementTypeCode
        LEFT JOIN DM_DataStandard.premium.CurrencyMap cur ON c.rescur = cur.PremiumCurrencyCode
        LEFT JOIN ETL.dbo.day d ON cl3.trndat = d.sql_date
        LEFT JOIN ETL.dbo.day e ON cl3.entdat = e.sql_date
		CROSS APPLY AW_STG.dbo.get_transaction_date_edw2 (d.sql_date,'1900-01-01') gap
		LEFT JOIN EDW_PREPROD.dbo.accounting_periods ap ON ap.accounting_period_key = gap.accounting_period_key

        --LEFT JOIN EDW_PREPROD.dbo.LOOKUP_GENIUS_CURRENCYRATES ex ON ap.accounting_period_code = ex.JoinMonth AND ex.CurrencyCode = 'HKD'
        LEFT JOIN EDW_PREPROD.dbo.LOOKUP_GENIUS_CURRENCYRATES ex1 ON ap.accounting_period_code = ex1.JoinMonth AND ex1.CurrencyCode = cur.CurrencyCode COLLATE DATABASE_DEFAULT
   		LEFT JOIN DM_DataStandard.premium.map_sectiondetail_lob_hk lob ON lob.class = c.class
    WHERE	EXISTS (SELECT 1 FROM  #CLMENTRY ce WHERE  ce.claim = c.claim)
			AND NOT EXISTS (SELECT 1 FROM #coinsurance_reserves AS Coins WHERE Coins.claim = cl3.claim AND Coins.rico = cl3.rico)--Exclude Co Insurance claims
			AND c.archived = 0
			AND ci.archived = 0
			AND cl3.archived = 0
			AND cl3.ramt != 0.00
		  
		  
		    UNION ALL
    -----------------------------------Ceded Reserves-------------------------------------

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
           
           LTRIM(RTRIM(cr.claim)) + '_' + 'CR' + '_' + LTRIM(RTRIM(CONVERT(VARCHAR(10), cr.clmant))) + '_'
           + LTRIM(RTRIM(CONVERT(VARCHAR(10), cr.clitem))) + '_'+ ced.csftq + '_'+ ISNULL(ced.rico, '-9999')+ '_'+ ISNULL(CAST(ced.vcount AS VARCHAR(3)), '-9999') 
           + '_' + LTRIM(RTRIM(cr.cpc_cd)) + '_' + LTRIM(RTRIM(c.branch)) + '_'
           + LTRIM(RTRIM(CONVERT(VARCHAR(40),cr.trndat, 112))) --+ '_' + LTRIM(RTRIM(REPLACE(cr.reltim, ':', '')))
           + '_' + LTRIM(RTRIM(REPLACE(cr.enttim, ':', '')))
		   + '_' + LTRIM(RTRIM(CONVERT(VARCHAR(40),ced.entdat, 112))) AS CLM_TRN_HDR_CD,
           '2' AS CLM_TRN_AMT_CD,
           c.policy + '_' + CAST(c.rencnt AS VARCHAR(3)) AS DIRECT_PLCY_CD,
           c.policy + '_' + CAST(c.rencnt AS VARCHAR(3)) + '_' + CAST(c.class AS VARCHAR(5)) AS DIRECT_SECT_CD,
           c.policy + '_' + CAST(c.rencnt AS VARCHAR(3)) + '_' + RTRIM(c.class) + '_' + ISNULL(lob.anlyc1,'0') AS DIRECT_SECT_DTL_CD,
	       'forcing join at PSD' AS  DIRECT_COV_CD,        
           CASE
               WHEN tty.TreatyCode IS NOT NULL THEN
                    'PHK' + UPPER(CAST(ced.rico AS VARCHAR(20))) + '01001'
               ELSE
                   'RI' + '_' + c.policy + '_' + CAST(c.rencnt AS VARCHAR(2))+ '_' + RTRIM(c.class) + '_' + ISNULL(lob.anlyc1,'0') 
           END AS RI_PLCY_CD,
           CASE
               WHEN tty.TreatyCode IS NOT NULL THEN
                   'PHK' + UPPER(CAST(ced.rico AS VARCHAR(20))) + '01'
               ELSE
                   'RI_' + c.policy + '_' + CAST(c.rencnt AS VARCHAR(2)) + '_' + ISNULL(CAST(c.class AS VARCHAR(5)), 0)
           END AS RI_SECT_CD,
           '0' AS RI_ATTCH_SQ,
           cur.CurrencyCode AS ORIG_CURR,
           '0' AS OUTSNG_PAYMNT,
           '1' AS OUTSNG_TYP,
           '-9999' AS FGU_AMT,
           ISNULL(mvt.MovementTypeCode, '-9999') AS CLM_MVMT_TYP2,
           LTRIM(RTRIM(cr.claim)) + '_' + 'CR' + '_' + LTRIM(RTRIM(CONVERT(VARCHAR(10), cr.clmant))) + '_'
           + LTRIM(RTRIM(CONVERT(VARCHAR(10), cr.clitem))) + '_'+ ced.csftq + '_'+ ISNULL(ced.rico, '-9999')+ '_'+ ISNULL(CAST(ced.vcount AS VARCHAR(3)), '-9999') 
           + '_' + LTRIM(RTRIM(cr.cpc_cd)) + '_' + LTRIM(RTRIM(c.branch)) + '_'
           + LTRIM(RTRIM(CONVERT(VARCHAR(40),cr.trndat, 112))) + '_' + LTRIM(RTRIM(REPLACE(cr.enttim, ':', '')))
		       + '_' + LTRIM(RTRIM(CONVERT(VARCHAR(40),ced.entdat, 112)))  AS STAT_HDR_SQ,
           '1' AS STAT_SEC_SQ,
           '1900M01D01' AS PAYMNT_DT,
           d.kalido_join_date AS ENTRY_DT,
           '1900M01D01' AS CLM_DT_PIAD_FROM,
           '1900M01D01' AS CLM_DT_PAID_TO,
           d.kalido_join_date AS RPTNG_DT,
           d.kalido_join_date AS POSTNG_DT,
           CONVERT(VARCHAR(40), CAST(d.sql_date AS DATE), 101) AS TRANS_DT,
           CASE
                WHEN tty.TreatyCode IS NULL THEN
                    'PHK' + ced.rico 
                ELSE
                  'PHK' +tty.ParticipantCode 
            END AS PARTICIPANT_CD,
           CASE
                WHEN tty.TreatyCode IS NULL THEN 1
                ELSE tty.ParticipantShareOfWhole
            END AS PARTICIPANTSHAREOFWHOLE,
           0 AS TRANS_AMT,
           -1 * CAST( ((1 - ced.w_risi_p) * ced.risi_p) * 
					(CASE
                              WHEN tty.TreatyCode IS NULL THEN 1.00
                              ELSE tty.ParticipantShareOfWhole
                          END
                     ) * cr.res_r AS MONEY) AS MVMT_AMT,
           0 AS TRANS_AMT_USD,
           -1 * CAST(((1 - ced.w_risi_p) * ced.risi_p) * 
						(CASE
                              WHEN tty.TreatyCode IS NULL THEN 1.00
                              ELSE tty.ParticipantShareOfWhole
                          END
                         ) * cr.res_r * (CASE WHEN cur.CurrencyCode = 'USD' THEN 1 ELSE ex1.ExchangeRate END)
                           AS MONEY) AS MVMT_AMT_USD,
           '1' AS AUTH_STS,
           '1' AS OS_STS,
           CASE
               WHEN ci.claim IS NULL THEN
                   '-9999'
               ELSE
                   'PHK' + CONVERT(VARCHAR(50), LTRIM(RTRIM(c.claim))) + CONVERT(VARCHAR(10), LTRIM(RTRIM(ci.clmant)))
           END AS PAYEE_CD,
           CASE WHEN ISNULL(cr.entid,'') = '' THEN '-9999'
		      ELSE 'PHK'+cr.entid END AS CLM_USR_CD,
           '0' AS AMT_RETAINED_FLAG,
           LEFT(ISNULL(d.kalido_join_date, e.kalido_join_date), 7) AS Genius_TRANS_DT,
           CASE WHEN ISNULL(cr.entid,'') = '' THEN '-9999'
		      ELSE 'PHK'+cr.entid END AS CLM_PMT_AUTH,
           '01/01/1900' AS CLM_PMT_AUTH_DATE,
           '00:00:00' AS CLM_PMT_AUTH_TIME,
           '0' AS CLM_TXN_ASLOB,
           (CASE WHEN cur.CurrencyCode = 'USD' THEN 1 ELSE ex1.ExchangeRate END) AS ClaimTransactionFXRate,
          0.85 AS ICP,
           '-9999' AS ICPFlag,
           c.policy + '_' + CAST(c.rencnt AS VARCHAR(4)) AS policycode,
           6 AS loaded_by_sub_query,
           c.class AS clm100_class,
           c.riskgp,
           d.sql_date AS transaction_date,
           @source_key AS source_key,
           'HKD' AS reporting_currency_code_1,
           NULL AS reporting_currency_code_2,
           CAST((CASE WHEN cur.CurrencyCode = 'HKD' THEN 1.00 ELSE iif(cur.CurrencyCode ='USD',1,ex1.ExchangeRate)/ex.ExchangeRate END) AS NUMERIC(38, 15)) AS reporting_currency_rate_1,
           NULL AS reporting_currency_rate_2
   FROM   #ceded_reserves ced 
		INNER JOIN #gross_reserves cr ON cr.claim = ced.claim 
        INNER JOIN AW_SRC.premium_hongkong.clm100_delta AS c ON c.claim = cr.claim
        INNER JOIN AW_SRC.premium_hongkong.clm120_delta AS ci ON ci.claim = cr.claim
												   AND ci.clmant = cr.clmant
												   AND ci.clitem = cr.clitem
		LEFT JOIN DM_DataStandard.premium.TreatyParticipantMapStatic tty ON tty.TreatyCode = ced.rico
										AND tty.source_key = 7
        LEFT JOIN DM_DataStandard.premium.MovementTypeMap mvt ON cr.cpc_cd = mvt.PremiumMovementTypeCode
        LEFT JOIN DM_DataStandard.premium.CurrencyMap cur ON c.rescur = cur.PremiumCurrencyCode
        LEFT JOIN ETL.dbo.day d ON  CASE WHEN cr.trndat > ced.entdat THEN cr.trndat 
										ELSE ced.entdat END = d.sql_date
        LEFT JOIN ETL.dbo.day e ON cr.entdat = e.sql_date
		CROSS APPLY AW_STG.dbo.get_transaction_date_edw2 (d.sql_date,'1900-01-01') gap
		LEFT JOIN EDW_PREPROD.dbo.accounting_periods ap ON ap.accounting_period_key = gap.accounting_period_key
        LEFT JOIN EDW_PREPROD.dbo.LOOKUP_GENIUS_CURRENCYRATES ex ON ap.accounting_period_code = ex.JoinMonth AND ex.CurrencyCode = 'HKD'
        LEFT JOIN EDW_PREPROD.dbo.LOOKUP_GENIUS_CURRENCYRATES ex1 ON ap.accounting_period_code = ex1.JoinMonth AND ex1.CurrencyCode = cur.CurrencyCode COLLATE DATABASE_DEFAULT
     	LEFT JOIN DM_DataStandard.premium.map_sectiondetail_lob_hk lob ON lob.class = c.class
    WHERE cr.res_r != 0
		AND c.archived = 0
		AND ci.archived = 0
		AND ced.risi_p <> 0.0
		AND NOT EXISTS (SELECT 1 FROM #coinsurance_reserves AS Coins WHERE Coins.claim = cr.claim AND Coins.rico = ced.rico)--Exclude Co Insurance claims
	 ;

		  
    SET @vn_rows_processed_temp = @vn_rows_processed_temp + ROWCOUNT_BIG();
    SET @vn_rows_processed = @vn_rows_processed_temp;


	UPDATE STATISTICS EDW_Staging.premium_hk.tds_claims ;
	DELETE FROM EDW_Staging.premium_hk.tds_claims WHERE CONVERT(MONEY,TRANS_AMT)=0 AND CONVERT(MONEY,MVMT_AMT)=0 ;

  /****************RD codes Update************/
	UPDATE t
	SET  t.REINSDESIGNATIONCODE1 = NULLIF(r.rd1, ''),
		 t.REINSDESIGNATIONCODE2 = NULLIF(r.rd2, '')
 FROM EDW_Staging.premium_hk.tds_claims t
	INNER JOIN  AW_SRC.premium_hongkong.clm100_delta c
	ON c.claim =  left(t.clm_CD,charindex('_', t.clm_CD ) - 1)
	AND c.policy + '_' + CAST(C.rencnt AS VARCHAR(4)) = t.policycode
	LEFT JOIN AW_SRC.premium_hongkong.uwm120_delta r
	ON c.policy = r.policy
	AND c.rencnt = r.rencnt
	and c.endcnt = r.endcnt
	and r.class = c.class
	and r.riskgp = c.riskgp
	and r.riskno = c.riskno	
	AND r.archived = 0
	WHERE t.source_key= @source_key
	AND t.loaded_by_sub_query IN (4,5,6)
	AND c.archived  = 0;

  /*-------------------------------------------------------------------*/
    --Logic to handle/derive accounting dates for PRE & POST 2015/04 acquisition transactions--
    --for POST acquisition data--

    UPDATE c
    SET c.RPTNG_DT = rpt.kalido_join_date,
        c.Genius_TRANS_DT = ap.kalido_join_date
    FROM EDW_Staging.premium_hk.tds_claims c
        CROSS APPLY AW_STG.dbo.get_transaction_date_edw2(c.transaction_date, '1900-01-01') f --reporting date or transaction date
        LEFT JOIN EDW_PREPROD.dbo.accounting_periods ap
            ON ap.accounting_period_key = f.accounting_period_key
        LEFT JOIN ETL.dbo.day rpt
            ON rpt.sql_date = f.new_transaction_date
    WHERE c.source_key = @source_key
	AND c.loaded_by_sub_query IN (4,5,6)
          AND c.transaction_date >= '2015-04-01';

   /* --for PRE acquisition data (to be removed after 1st load or historical data load since it will not be applicable for delta loads)-- */
    UPDATE  c
    SET		c.Genius_TRANS_DT = ap.kalido_join_date, --accounting period code
			c.RPTNG_DT = rpt.kalido_join_date,
			c.TRANS_AMT_USD = CAST(c.TRANS_AMT AS MONEY) * ex1.ExchangeRate,
			c.MVMT_AMT_USD = CAST(c.MVMT_AMT AS MONEY) * ex1.ExchangeRate,
			c.ClaimTransactionFXRate = CASE WHEN c.ORIG_CURR = 'USD' THEN 1 ELSE ex1.ExchangeRate END 
    FROM	EDW_Staging.premium_hk.tds_claims c
			LEFT JOIN ETL.dbo.day d ON d.sql_date = CAST(c.transaction_date AS DATETIME)
			LEFT JOIN EDW_PREPROD.dbo.accounting_periods ap ON ap.accounting_period_key = d.premium_accounting_period_key
			LEFT JOIN ETL.dbo.day rpt ON rpt.sql_date = ap.accounting_period_date
			LEFT JOIN EDW_PREPROD.dbo.LOOKUP_GENIUS_CURRENCYRATES AS ex1 ON ex1.CurrencyCode = c.ORIG_CURR COLLATE DATABASE_DEFAULT AND ex1.JoinMonth = ap.accounting_period_code
    WHERE	c.source_key = @source_key
			AND c.loaded_by_sub_query IN (4,5,6)
			AND c.transaction_date < '2015-04-01';
     

    /*-------------------------------------------------------------------*/

    UPDATE EDW_Staging.premium_hk.tds_claims
    SET hash_byte_audit_number = CAST(HASHBYTES(
                                                   'MD5',
                                                   CONCAT(
      CLM_TRN_HDR_CD,
                                                             SEC_CD,
                                                             TRANS_AMT,
                                                             MVMT_AMT,
                                                             ENTRY_DT,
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
                                              ENTRY_DT,
                                              '_',
                                              PAYEE_CD,
                                              '_',
                                              CLM_USR_CD,
                                              '_',
                                              RI_PLCY_CD,
                                              '_',
                                              PARTICIPANT_CD
                                          )
    WHERE source_key = @source_key
	AND loaded_by_sub_query IN (4,5,6);

	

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


