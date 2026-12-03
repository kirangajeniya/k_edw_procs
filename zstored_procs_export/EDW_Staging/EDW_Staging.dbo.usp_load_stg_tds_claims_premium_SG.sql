-- Database: EDW_Staging
-- Schema: dbo
-- Procedure: usp_load_stg_tds_claims_premium_SG


CREATE PROCEDURE [dbo].[usp_load_stg_tds_claims_premium_SG]
AS
/*********************************************************************************************************************************
**		Date:		    Author:					Description:
**		----------	------------	---------------------------------------
**      02/23/2023  Sonal Pathak    SD-216743 Modifications to load only authorized gross payments and populate authorization date
**      12/23/2025  Vl.Savchuk	    EDW Optimization - partitioning applied
**********************************************************************************************************************************/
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


	DECLARE @days_tostage INT;
	SELECT @days_tostage=control_value_int	FROM EDW_PREPROD.edw2.build_control	WHERE control_name='premium_days_to_stage';

    /******************SG post acquisition claims to be loaded******************/
    IF EXISTS (SELECT 1 FROM tempdb.dbo.sysobjects WHERE id = OBJECT_ID('TEMPDB.DBO.#CLMENTRY'))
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
    FROM AW_SRC.premium_singapore.clm100 c
        LEFT JOIN AW_SRC.premium_singapore.Clm130 gp
            ON c.claim = gp.claim
        LEFT JOIN AW_SRC.premium_singapore.Clm131 gr
            ON c.claim = gr.claim
        LEFT JOIN AW_SRC.premium_singapore.clm301 cp
            ON c.claim = cp.claim
        LEFT JOIN AW_SRC.premium_singapore.Clm300 cr
            ON c.claim = cr.claim
    WHERE (
              CAST(c.entdat AS DATE) >= '2015-04-01'
              OR CAST(ISNULL(gp.trndat, gp.entdat) AS DATE) >= '2015-04-01'
              OR CAST(ISNULL(gr.trndat, gr.entdat) AS DATE) >= '2015-04-01'
              OR CAST(ISNULL(cp.trndat, cp.entdat) AS DATE) >= '2015-04-01'
              OR CAST(cr.entdat AS DATE) >= '2015-04-01'
          )
		  --AND c.claim = 'NSF1900054'
    CREATE INDEX IX_CLAIM ON #CLMENTRY (claim);


	/******************SG post acquisition claims to be loaded******************/
	;WITH open_claims AS 		
		(		
			SELECT	cs.claim, cs.clstat, cs.is_latest		
			FROM 		
					(		
					SELECT	c.claim,		
							c.clstat,		
							RANK() OVER (PARTITION BY c.claim ORDER BY c.entdat DESC, c.enttim DESC	) AS is_latest		
					FROM	AW_SRC.premium_singapore.Clm102 c		
							INNER JOIN AW_SRC.premium_singapore.clm100 c2 ON c2.claim = c.claim		
					WHERE	c2.branch = 'SB'		
							AND c2.polonf = 'Y'	
							AND c.entdat >= DATEADD(day,-@days_tostage, GETDATE())		
					) cs		
			WHERE	cs.is_latest=1		
					AND cs.clstat IN ('O','R')		
		)		
		INSERT INTO #CLMENTRY(claim, policy, rencnt)		
		SELECT  DISTINCT  		
				c.claim ,		
				c.policy ,  		
                c.rencnt 		
		FROM    AW_SRC.premium_singapore.clm100 c  		
				INNER JOIN open_claims oc ON oc.claim = c.claim		
		WHERE			
				NOT EXISTS (SELECT 1 FROM #CLMENTRY pa WHERE pa.claim = c.claim);


    /******************dataset for Ceded reserves based on the Gross reserves and derive propotional RI% change ******************/
	IF EXISTS (SELECT 1 FROM tempdb.dbo.sysobjects WHERE id=OBJECT_ID('TEMPDB.DBO.#ceded_reserves'))
    DROP TABLE #ceded_reserves;

    CREATE TABLE #ceded_reserves
    (
        claim VARCHAR(24) NULL,
        csftq VARCHAR(2) NULL,
        rico VARCHAR(14) NULL,
        risi_p NUMERIC(10,6) NULL,
        vcount INT NULL,
		risi_p_change NUMERIC(21,6) NULL,
        entdat DATETIME NULL,
        is_latest INT NULL,
		w_risi_p NUMERIC(10,6) NULL
    );

    INSERT INTO #ceded_reserves (claim,csftq,rico,risi_p,vcount,risi_p_change,entdat,is_latest,w_risi_p)
    SELECT cr.claim,
           cr.csftq,
           cr.rico,
           cr.risi_p/100 AS risi_p,
           cr.vcount,
           0 AS risi_p_change,
           cr.entdat,
		   RANK() OVER (PARTITION BY cr.claim,cr.csftq,cr.rico ORDER BY cr.vcount DESC) AS is_latest, --to consider latest vcount
		   0 AS w_risi_p
    FROM   AW_SRC.premium_singapore.Clm300 cr
		   INNER JOIN #CLMENTRY c ON c.claim = cr.claim

    UPDATE	c
	SET		risi_p_change = (CASE WHEN c.vcount = 0 THEN c.risi_p ELSE c.risi_p - prv.risi_p END)
    FROM	#ceded_reserves c
			LEFT JOIN #ceded_reserves prv ON prv.claim = c.claim AND prv.rico = c.rico AND prv.vcount = c.vcount-1
	
	--update total ri% for non W txns
	;WITH tot_risi_p AS 
	(SELECT cr.claim, SUM(cr.risi_p_change) AS tot_risi_p  	 FROM #ceded_reserves cr 	 WHERE csftq != 'W'	 GROUP BY cr.claim	)
	UPDATE cr
	SET		cr.w_risi_p = ISNULL(t.tot_risi_p,0)
	FROM	#ceded_reserves cr
			LEFT JOIN tot_risi_p t ON t.claim = cr.claim
	WHERE	cr.csftq = 'W';

    --create gross reserve dataset to handle multiple/distinct txns with same attributes
	IF EXISTS (SELECT 1 FROM tempdb.dbo.sysobjects WHERE id=OBJECT_ID('TEMPDB.DBO.#gross_reserves'))
    DROP TABLE #gross_reserves;

	CREATE TABLE #gross_reserves (claim VARCHAR(24) NULL,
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
	reltim VARCHAR(16) NULL);

	INSERT INTO #gross_reserves
	SELECT gr.claim, gr.clitem, gr.clmant, gr.cpc_cd, gr.entdat, gr.entid, gr.enttim, SUM(gr.res) AS res, gr.trndat, SUM(gr.res_r) AS res_r, gr.relid, gr.reldat, gr.reltim
	FROM AW_SRC.premium_singapore.Clm131 gr
		 INNER JOIN #CLMENTRY ce ON ce.claim=gr.claim
	GROUP BY gr.claim, gr.clitem, gr.clmant, gr.cpc_cd, gr.entdat, gr.entid, gr.enttim, gr.trndat, gr.relid, gr.reldat, gr.reltim;

	CREATE INDEX TMP_GROSS_RESERVES ON #gross_reserves(claim, clitem, clmant);

	/******************Clean up staging table & load data******************/
    DECLARE @source_key TINYINT;
    SELECT @source_key = source_key    FROM Insight.dbo.sources WHERE source_name = 'PREMIUM SINGAPORE';

	TRUNCATE TABLE EDW_Staging.dbo.STG_CLM_TDS_Claims_premium WITH(PARTITIONS($PARTITION.pf_BySourceKey(@source_key)))

    INSERT INTO EDW_Staging.dbo.STG_CLM_TDS_Claims_premium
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
           cl3.net_d * (CASE WHEN cur.CurrencyCode = 'USD' THEN 1.00 ELSE ex1.ExchangeRate END) AS TRANS_AMT_USD,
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
                             'PSG' + cl5.docno + cl5.trnty1 + LTRIM(RTRIM(CONVERT(VARCHAR(40), cl5.trndat, 112))),
                             'PSG' + cl5.docno + cl5.trnty1 + LTRIM(RTRIM(CONVERT(VARCHAR(40), cl5.reldat, 112)))
                         )
               ELSE
                   'PSG' + CONVERT(VARCHAR(50), LTRIM(RTRIM(c.claim))) + CONVERT(VARCHAR(10), LTRIM(RTRIM(ci.clmant)))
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
           CONVERT(VARCHAR, cl3.reldat, 101) AS CLM_PMT_AUTH_DATE,
           '00:00:00' AS CLM_PMT_AUTH_TIME,
           '0' AS CLM_TXN_ASLOB,
           (CASE WHEN cur.CurrencyCode = 'USD' THEN 1.00 ELSE ex1.ExchangeRate END) AS ClaimTransactionFXRate,
           CASE
               WHEN c.branch = 'SB'
                    AND c.comdat < '2015-04-01' THEN
                   0
               ELSE
                   0.85
           END AS ICP,
           'Gross' AS ICPFlag,
           c.policy + '_' + CAST(c.rencnt AS VARCHAR(4)) AS policycode,
           1 AS loaded_by_sub_query,
           c.class AS clm100_class,
           c.riskgp,
           d.sql_date AS transaction_date,
           @source_key AS source_key,
           'SGD' AS reporting_currency_code_1,
           NULL AS reporting_currency_code_2,
           --(CASE WHEN cur.CurrencyCode = 'SGD' THEN 1.00 ELSE IIF(cur.CurrencyCode = 'USD',1,ex1.ExchangeRate)/ex.ExchangeRate END) AS reporting_currency_rate_1,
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
		   CASE WHEN cl5.chqgiro = 'C' THEN ISNULL(cl4.deliver,'CHEQUE' )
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
		AW_SRC.premium_singapore.Clm130 cl3
		INNER JOIN AW_SRC.premium_singapore.clm100 c ON c.claim=cl3.claim
		INNER JOIN #CLMENTRY ce ON ce.claim=c.claim
		INNER JOIN AW_SRC.premium_singapore.Clm120 ci ON ci.clmant=cl3.clmant AND ci.clitem=cl3.clitem AND ci.claim=cl3.claim
		LEFT JOIN AW_SRC.premium_singapore.Clm200 cl5 ON cl3.docno=cl5.docno AND(cl3.trndat=cl5.trndat OR cl3.reldat=cl5.reldat)AND cl3.trnty1=cl5.trnty1
		LEFT JOIN DM_DataStandard.premium.MovementTypeMap mvt ON cl3.cpc_cd=mvt.PremiumMovementTypeCode
		LEFT JOIN DM_DataStandard.premium.CurrencyMap cur ON cl3.curcod=cur.PremiumCurrencyCode
		LEFT JOIN ETL.dbo.day d ON cl3.trndat=d.sql_date
		LEFT JOIN ETL.dbo.day e ON cl3.entdat=e.sql_date
		CROSS APPLY AW_STG.dbo.get_transaction_date_edw2 (d.sql_date,'1900-01-01') gap
		LEFT JOIN EDW_PREPROD.dbo.accounting_periods ap ON ap.accounting_period_key = gap.accounting_period_key
		LEFT JOIN EDW_PREPROD.dbo.LOOKUP_GENIUS_CURRENCYRATES ex ON d.accounting_period_code = ex.JoinMonth AND ex.CurrencyCode='SGD'
		LEFT JOIN EDW_PREPROD.dbo.LOOKUP_GENIUS_CURRENCYRATES ex1 ON d.accounting_period_code = ex1.JoinMonth AND ex1.CurrencyCode=cur.CurrencyCode COLLATE Latin1_General_CI_AI
		LEFT JOIN DM_DataStandard.premium.LoginUserMap u ON cl3.entid=u.premium_user_id
		LEFT JOIN DM_DataStandard.premium.LoginUserMap u1 ON cl3.relid=u1.premium_user_id
		LEFT JOIN AW_SRC.premium_singapore.Clm014 cl4 ON cl4.docno=cl5.docno AND cl4.trndat=cl5.trndat AND cl4.trnty1=cl5.trnty1 AND cl4.chqgiro = cl5.chqgiro
WHERE	c.branch='SB' 
		AND cl3.net_d != 0.00 
		AND ISNULL(cl3.releas, 0)=1
		AND cl3.reldat IS NOT NULL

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
           c.policy + '_' + CAST(c.rencnt AS VARCHAR(3)) + '_' + ISNULL(CAST(c.class AS VARCHAR(5)), 0) + '_' + ISNULL(CAST(c.prfcde AS VARCHAR(10)), 0) AS DIRECT_SECT_DTL_CD,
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
           -1 * cl3.netr_d * (CASE WHEN cur.CurrencyCode = 'USD' THEN 1 ELSE ex1.ExchangeRate END) AS MVMT_AMT_USD,            --SGD * USD ex rate
		   '1' AS AUTH_STS,
           '1' AS OS_STS,
           CASE
               WHEN cl5.docno IS NOT NULL THEN
                   ISNULL(
                             'PSG' + cl5.docno + cl5.trnty1 + LTRIM(RTRIM(CONVERT(VARCHAR(40), cl5.trndat, 112))),
                             'PSG' + cl5.docno + cl5.trnty1 + LTRIM(RTRIM(CONVERT(VARCHAR(40), cl5.reldat, 112)))
                         )
               ELSE
                   'PSG' + CONVERT(VARCHAR(50), LTRIM(RTRIM(c.claim))) + CONVERT(VARCHAR(10), LTRIM(RTRIM(ci.clmant)))
           END AS Payee_cd,
           LTRIM(RTRIM(ISNULL(u.login_id, '-9999'))) AS CLM_USR_CD,
           '0' AS AMT_RETAINED_FLAG,
           SUBSTRING(CONVERT(VARCHAR(40), cl3.trndat, 112), 1, 4) + 'M'
           + SUBSTRING(CONVERT(VARCHAR(40), cl3.trndat, 112), 5, 2) AS Genius_TRANS_DT,
           CASE WHEN cl3.relid = ' ' THEN LTRIM(RTRIM(ISNULL(u.login_id, '-9999'))) ELSE LTRIM(RTRIM(ISNULL(u1.login_id, '-9999'))) END AS CLM_PMT_AUTH,
           ISNULL(CONVERT(VARCHAR, cl3.reldat, 101), '01/01/1900') AS CLM_PMT_AUTH_DATE,
           '00:00:00' AS CLM_PMT_AUTH_TIME,
           '0' AS CLM_TXN_ASLOB,
           (CASE WHEN cur.CurrencyCode = 'USD' THEN 1 ELSE ex1.ExchangeRate END) AS ClaimTransactionFXRate,
           CASE
               WHEN c.branch = 'SB'
                    AND c.comdat < '2015-04-01' THEN
                   0
               ELSE
                   0.85
           END AS ICP,
           'Gross' AS ICPFlag,
           c.policy + '_' + CAST(c.rencnt AS VARCHAR(4)) AS policycode,
           2 AS loaded_by_sub_query,
           c.class AS clm100_class,
           c.riskgp,
           d.sql_date AS transaction_date,
           @source_key AS source_key,
           'SGD' AS reporting_currency_code_1,
           NULL AS reporting_currency_code_2,
           (CASE WHEN cur.CurrencyCode = 'SGD' THEN 1.00 ELSE IIF(cur.CurrencyCode = 'USD',1,ex1.ExchangeRate)/ex.ExchangeRate END) AS reporting_currency_rate_1,
           NULL AS reporting_currency_rate_2,
           '-9999' AS PARTICIPANT_CD,
           NULL AS PARTICIPANTSHAREOFWHOLE,
		   NULL AS PAYMENTMETHOD,
		   NULL AS PAYMENTDELIVERYTYPE
    FROM AW_SRC.premium_singapore.Clm130 cl3
		 INNER JOIN AW_SRC.premium_singapore.clm100 c ON c.claim=cl3.claim
		 INNER JOIN #CLMENTRY ce ON ce.claim=c.claim
		 INNER JOIN AW_SRC.premium_singapore.Clm120 ci ON ci.claim=cl3.claim AND ci.clmant=cl3.clmant AND ci.clitem=cl3.clitem
		 LEFT JOIN AW_SRC.premium_singapore.Clm200 cl5 ON cl3.docno=cl5.docno AND cl3.trnty1=cl5.trnty1 AND(cl3.trndat=cl5.trndat OR cl3.reldat=cl5.reldat)
		 LEFT JOIN DM_DataStandard.premium.MovementTypeMap mvt ON cl3.cpc_cd=mvt.PremiumMovementTypeCode
		 LEFT JOIN DM_DataStandard.premium.CurrencyMap cur ON c.rescur=cur.PremiumCurrencyCode
		 LEFT JOIN ETL.dbo.day d ON cl3.trndat=d.sql_date
		 LEFT JOIN ETL.dbo.day e ON cl3.entdat=e.sql_date
		 CROSS APPLY AW_STG.dbo.get_transaction_date_edw2 (d.sql_date,'1900-01-01') gap
		 LEFT JOIN EDW_PREPROD.dbo.accounting_periods ap ON ap.accounting_period_key = gap.accounting_period_key
		 LEFT JOIN EDW_PREPROD.dbo.LOOKUP_GENIUS_CURRENCYRATES ex ON ap.accounting_period_code = ex.JoinMonth AND ex.CurrencyCode='SGD'
		 LEFT JOIN EDW_PREPROD.dbo.LOOKUP_GENIUS_CURRENCYRATES ex1 ON ap.accounting_period_code = ex1.JoinMonth AND ex1.CurrencyCode=cur.CurrencyCode COLLATE Latin1_General_CI_AI
		 LEFT JOIN DM_DataStandard.premium.LoginUserMap u ON cl3.entid=u.premium_user_id
		 LEFT JOIN DM_DataStandard.premium.LoginUserMap u1 ON cl3.relid=u1.premium_user_id
WHERE	 c.branch = 'SB'
         AND cl3.netr_d != 0.00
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
           c.policy + '_' + CAST(c.rencnt AS VARCHAR(3)) + '_' + ISNULL(CAST(c.class AS VARCHAR(5)), 0) + '_' + ISNULL(CAST(c.prfcde AS VARCHAR(10)), 0) AS DIRECT_SECT_DTL_CD,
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
           CAST(cr.res_r AS MONEY) AS MVMT_AMT,
           0 AS TRANS_AMT_USD,
           --to be verified--
           CAST(cr.res_r * (CASE WHEN cur.CurrencyCode = 'USD' THEN 1.00 ELSE ex1.ExchangeRate END) AS MONEY) AS MVMT_AMT_USD,
           '1' AS AUTH_STS,
           '1' AS OS_STS,
           CASE
               WHEN ci.claim IS NULL THEN
                   '-9999'
               ELSE
                   'PSG' + CONVERT(VARCHAR(50), LTRIM(RTRIM(c.claim))) + CONVERT(VARCHAR(10), LTRIM(RTRIM(ci.clmant)))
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
           ISNULL(CONVERT(VARCHAR, cr.reldat, 101), '01/01/1900') AS CLM_PMT_AUTH_DATE,
           '00:00:00' AS CLM_PMT_AUTH_TIME,
           '0' AS CLM_TXN_ASLOB,
           (CASE WHEN cur.CurrencyCode = 'USD' THEN 1.00 ELSE ex1.ExchangeRate END) AS ClaimTransactionFXRate,
           CASE
               WHEN c.branch = 'SB'
                    AND c.comdat < '2015-04-01' THEN
                   0
               ELSE
                   0.85
           END AS ICP,
           '-9999' AS ICPFlag,
           c.policy + '_' + CAST(c.rencnt AS VARCHAR(4)) AS policycode,
           3 AS loaded_by_sub_query,
           c.class AS clm100_class,
           c.riskgp,
           d.sql_date AS transaction_date,
           @source_key AS source_key,
           'SGD' AS reporting_currency_code_1,
           NULL AS reporting_currency_code_2,
           (CASE WHEN cur.CurrencyCode = 'SGD' THEN 1.00 ELSE IIF(cur.CurrencyCode = 'USD',1,ex1.ExchangeRate)/ex.ExchangeRate END) AS reporting_currency_rate_1,
           NULL AS reporting_currency_rate_2,
           '-9999' AS PARTICIPANT_CD,
           NULL AS PARTICIPANTSHAREOFWHOLE,
		   NULL AS PAYMENTMETHOD,
		   NULL AS PAYMENTDELIVERYTYPE
    FROM 	 #gross_reserves cr
			 INNER JOIN AW_SRC.premium_singapore.clm100 c ON c.claim=cr.claim
			 INNER JOIN #CLMENTRY Claim_Entry ON c.claim=Claim_Entry.claim
			 INNER JOIN AW_SRC.premium_singapore.Clm120 ci ON ci.claim=cr.claim AND ci.clmant=cr.clmant AND ci.clitem=cr.clitem
			 LEFT JOIN DM_DataStandard.premium.MovementTypeMap mvt ON cr.cpc_cd=mvt.PremiumMovementTypeCode
			 LEFT JOIN DM_DataStandard.premium.CurrencyMap cur ON c.rescur=cur.PremiumCurrencyCode
			 LEFT JOIN ETL.dbo.day d ON cr.trndat=d.sql_date
			 LEFT JOIN ETL.dbo.day e ON cr.entdat=e.sql_date
			 LEFT JOIN EDW_PREPROD.dbo.LOOKUP_GENIUS_CURRENCYRATES ex ON d.accounting_period_code=ex.JoinMonth AND ex.CurrencyCode='SGD'
			 LEFT JOIN EDW_PREPROD.dbo.LOOKUP_GENIUS_CURRENCYRATES ex1 ON d.accounting_period_code=ex1.JoinMonth AND ex1.CurrencyCode=cur.CurrencyCode COLLATE DATABASE_DEFAULT
			 LEFT JOIN DM_DataStandard.premium.LoginUserMap u ON cr.entid=u.premium_user_id
			 LEFT JOIN DM_DataStandard.premium.LoginUserMap u1 ON cr.relid=u1.premium_user_id
    WHERE	 c.branch = 'SB'
			 AND cr.res_r != 0.00
		            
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
           + LTRIM(RTRIM(cl3.orgtrn)) + '-' + LTRIM(RTRIM(cl3.csftq)) + '-'
           + LTRIM(RTRIM(cl3.currec)) + '-' + LTRIM(RTRIM(cl3.trndoc)) + '-' + LTRIM(RTRIM(cl3.orgdoc)) AS CLM_TRN_HDR_CD,
           '2' AS CLM_TRN_AMT_CD,
           c.policy + '_' + CAST(c.rencnt AS VARCHAR(3)) AS DIRECT_PLCY_CD,
           c.policy + '_' + CAST(c.rencnt AS VARCHAR(3)) + '_' + CAST(c.class AS VARCHAR(5)) AS DIRECT_SECT_CD,
           c.policy + '_' + CAST(c.rencnt AS VARCHAR(3)) + '_' + ISNULL(CAST(c.class AS VARCHAR(5)), 0) + '_'
           + ISNULL(CAST(c.prfcde AS VARCHAR(10)), 0) AS DIRECT_SECT_DTL_CD,
           'forcing join at PSD' AS DIRECT_COV_CD,
           CASE
               WHEN tty.treaty IS NOT NULL THEN
                   'PSG' + UPPER(CAST(cl3.rico AS VARCHAR(20))) + '01001'
               WHEN tty.treaty IS NULL THEN
                   'RI' + '_' + c.policy + '_' + CAST(c.rencnt AS VARCHAR(2)) + '_'
                   + ISNULL(CAST(c.class AS VARCHAR(5)), 0) + '_' + ISNULL(CAST(c.prfcde AS VARCHAR(10)), 0)
               ELSE
                   '-9999'
           END AS RI_PLCY_CD,
           CASE
               WHEN tty.treaty IS NOT NULL THEN
                   'PSG' + UPPER(CAST(cl3.rico AS VARCHAR(20))) + '01'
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
           + LTRIM(RTRIM(cl3.orgtrn)) + '-' + LTRIM(RTRIM(cl3.csftq)) + '-'
           + LTRIM(RTRIM(cl3.currec)) + '-' + LTRIM(RTRIM(cl3.trndoc)) + '-' + LTRIM(RTRIM(cl3.orgdoc)) AS STAT_HDR_SQ,
           '1' AS STAT_SEC_SQ,
           d.kalido_join_date AS PAYMNT_DT,
           e.kalido_join_date AS ENTRY_DT,
           d.kalido_join_date AS CLM_DT_PIAD_FROM,
           d.kalido_join_date AS CLM_DT_PAID_TO,
           d.kalido_join_date AS RPTNG_DT,
           e.kalido_join_date AS POSTNG_DT,
           CONVERT(VARCHAR(40), cl3.trndat, 101) AS TRANS_DT,
           -1 * cl3.ramt * (CASE WHEN tty.treaty IS NULL THEN 1 ELSE t.ParticipantShareOfWhole END) AS TRANS_AMT, /*Changed the sign for Ceded Transactions*/
           '0' AS MVMT_AMT,
           -1 * cl3.ramt * (CASE WHEN tty.treaty IS NULL THEN 1 ELSE t.ParticipantShareOfWhole END) *
		    (CASE WHEN cur.CurrencyCode = 'USD' THEN 1.00 ELSE ex1.ExchangeRate END ) AS TRANS_AMT_USD,         /*Changed the sign for Ceded Transactions*/
           '0' AS MVMT_AMT_USD,
           '1' AS AUTH_STS,
           '-9999' AS OS_STS,
           CASE
               WHEN ci.claim IS NULL THEN
                   '-9999'
               ELSE
                   'PSG' + CONVERT(VARCHAR(50), LTRIM(RTRIM(c.claim))) + CONVERT(VARCHAR(10), LTRIM(RTRIM(ci.clmant)))
           END AS PAYEE_CD,
           LTRIM(RTRIM(ISNULL(u.login_id, '-9999'))) AS CLM_USR_CD,
           '0' AS AMT_RETAINED_FLAG,
           LEFT(d.kalido_join_date, 7) AS Genius_TRANS_DT,
           LTRIM(RTRIM(ISNULL(u.login_id, '-9999'))) AS CLM_PMT_AUTH,
           ISNULL(CONVERT(VARCHAR, cl3.entdat, 101), '01/01/1900') AS CLM_PMT_AUTH_DATE,
           '00:00:00' AS CLM_PMT_AUTH_TIME,
           '0' AS CLM_TXN_ASLOB,
           (CASE WHEN cur.CurrencyCode = 'USD' THEN 1.00 ELSE ex1.ExchangeRate END) AS ClaimTransactionFXRate,  --USD/orig
           CASE WHEN c.branch = 'SB' AND c.comdat < '2015-04-01' THEN 0 ELSE 0.85 END AS ICP,
           '-9999' AS ICPFlag,
           c.policy + '_' + CAST(c.rencnt AS VARCHAR(4)) AS policycode,
           4 AS loaded_by_sub_query,
           c.class AS clm100_class,
           c.riskgp,
           d.sql_date AS transaction_date,
           @source_key AS source_key,
           'SGD' AS reporting_currency_code_1,
           NULL AS reporting_currency_code_2,
           (CASE WHEN cur.CurrencyCode = 'SGD' THEN 1.00 ELSE (IIF(cur.CurrencyCode='USD',1,ex1.ExchangeRate)/ex.ExchangeRate) END) AS reporting_currency_rate_1,
           NULL AS reporting_currency_rate_2,
           CASE WHEN tty.treaty IS NULL THEN 'PSG' + rico ELSE t.ParticipantCode END AS PARTICIPANT_CD,
           (CASE WHEN tty.treaty IS NULL THEN 1 ELSE t.ParticipantShareOfWhole END) AS PARTICIPANTSHAREOFWHOLE,
		   NULL AS PAYMENTMETHOD,
		   NULL AS PAYMENTDELIVERYTYPE
    FROM 
			 AW_SRC.premium_singapore.clm301 cl3
			 INNER JOIN AW_SRC.premium_singapore.clm100 c ON c.claim=cl3.claim
			 INNER JOIN #CLMENTRY Claim_Entry ON Claim_Entry.claim=c.claim
			 INNER JOIN AW_SRC.premium_singapore.Clm120 ci ON ci.claim=cl3.claim AND ci.clmant=cl3.clmant AND ci.clitem=cl3.clitem
			 LEFT JOIN AW_SRC.premium_singapore.xmm025 tty ON tty.treaty=cl3.rico
			 LEFT JOIN DM_DataStandard.premium.TreatyParticipantMapStatic t ON t.TreatyCode=tty.treaty AND t.source_key=@source_key
			 LEFT JOIN DM_DataStandard.premium.MovementTypeMap mvt ON cl3.cpc_cd=mvt.PremiumMovementTypeCode
			 LEFT JOIN DM_DataStandard.premium.CurrencyMap cur ON cl3.currec = cur.PremiumCurrencyCode
			 LEFT JOIN ETL.dbo.day d ON cl3.trndat=d.sql_date
			 LEFT JOIN ETL.dbo.day e ON cl3.entdat=e.sql_date
			 LEFT JOIN EDW_PREPROD.dbo.LOOKUP_GENIUS_CURRENCYRATES ex ON d.accounting_period_code=ex.JoinMonth AND ex.CurrencyCode='SGD'
			 LEFT JOIN EDW_PREPROD.dbo.LOOKUP_GENIUS_CURRENCYRATES ex1 ON d.accounting_period_code=ex1.JoinMonth AND ex1.CurrencyCode=cur.CurrencyCode COLLATE DATABASE_DEFAULT
			 LEFT JOIN DM_DataStandard.premium.LoginUserMap u ON cl3.entid=u.premium_user_id
    WHERE	 c.branch = 'SB'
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
           + LTRIM(RTRIM(cl3.orgtrn)) + '-' + LTRIM(RTRIM(cl3.csftq)) + '-' 
           + LTRIM(RTRIM(cl3.currec)) + '-' + LTRIM(RTRIM(cl3.trndoc)) + '-' + LTRIM(RTRIM(cl3.orgdoc)) AS CLM_TRN_HDR_CD,
           '2' AS CLM_TRN_AMT_CD,
           c.policy + '_' + CAST(c.rencnt AS VARCHAR(3)) AS DIRECT_PLCY_CD,
           c.policy + '_' + CAST(c.rencnt AS VARCHAR(3)) + '_' + CAST(c.class AS VARCHAR(5)) AS DIRECT_SECT_CD,
           c.policy + '_' + CAST(c.rencnt AS VARCHAR(3)) + '_' + ISNULL(CAST(c.class AS VARCHAR(5)), 0) + '_'
           + ISNULL(CAST(c.prfcde AS VARCHAR(10)), 0) AS DIRECT_SECT_DTL_CD,
           'forcing join at PSD' AS DIRECT_COV_CD,
           CASE
               WHEN tty.treaty IS NOT NULL THEN
                   'PSG' + UPPER(CAST(cl3.rico AS VARCHAR(20))) + '01001'
               WHEN tty.treaty IS NULL THEN
                   'RI' + '_' + c.policy + '_' + CAST(c.rencnt AS VARCHAR(2)) + '_'
                   + ISNULL(CAST(c.class AS VARCHAR(5)), 0) + '_' + ISNULL(CAST(c.prfcde AS VARCHAR(10)), 0)
               ELSE
                   '-9999'
           END AS RI_PLCY_CD,
           CASE
               WHEN tty.treaty IS NOT NULL THEN
                   'PSG' + UPPER(CAST(cl3.rico AS VARCHAR(20))) + '01'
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
           + LTRIM(RTRIM(cl3.orgtrn)) + '-' + LTRIM(RTRIM(cl3.csftq)) + '-'
           + LTRIM(RTRIM(cl3.currec)) + '-' + LTRIM(RTRIM(cl3.trndoc)) + '-' + LTRIM(RTRIM(cl3.orgdoc)) AS STAT_HDR_SQ,
           '1' AS STAT_SEC_SQ,
           '1900M01D01' AS PAYMNT_DT,
           e.kalido_join_date AS ENTRY_DT,
           '1900M01D01' AS CLM_DT_PIAD_FROM,
           '1900M01D01' AS CLM_DT_PAID_TO,
           d.kalido_join_date AS RPTNG_DT,
           e.kalido_join_date AS POSTNG_DT,
           CONVERT(VARCHAR(40), cl3.trndat, 101) AS TRANS_DT,
           '0' AS TRANS_AMT,
           cl3.ramtr * (CASE WHEN tty.treaty IS NULL THEN 1 ELSE t.ParticipantShareOfWhole END) AS MVMT_AMT,
           '0' AS TRANS_AMT_USD,
           cl3.ramtr * (CASE WHEN tty.treaty IS NULL THEN 1 ELSE t.ParticipantShareOfWhole END)
		   * (CASE WHEN cur.CurrencyCode = 'USD' THEN 1.00 ELSE ex1.ExchangeRate END) AS MVMT_AMT_USD,
           '1' AS AUTH_STS,
           '1' AS OS_STS,
           CASE WHEN ci.claim IS NULL THEN '-9999' ELSE
           'PSG' + CONVERT(VARCHAR(50), LTRIM(RTRIM(c.claim))) + CONVERT(VARCHAR(10), LTRIM(RTRIM(ci.clmant))) END AS PAYEE_CD,
           LTRIM(RTRIM(ISNULL(u.login_id, '-9999'))) AS CLM_USR_CD,
           '0' AS AMT_RETAINED_FLAG,
           LEFT(d.kalido_join_date, 7) AS Genius_TRANS_DT,
           LTRIM(RTRIM(ISNULL(u.login_id, '-9999'))) AS CLM_PMT_AUTH,
           ISNULL(CONVERT(VARCHAR, cl3.entdat, 101), '01/01/1900') AS CLM_PMT_AUTH_DATE,
           '00:00:00' AS CLM_PMT_AUTH_TIME,
           '0' AS CLM_TXN_ASLOB,
           (CASE WHEN cur.CurrencyCode = 'USD' THEN 1.00 ELSE ex1.ExchangeRate END) AS ClaimTransactionFXRate,
           CASE
               WHEN c.branch = 'SB'
                    AND c.comdat < '2015-04-01' THEN
                   0
               ELSE
                   0.85
           END AS ICP,
           '-9999' AS ICPFlag,
           c.policy + '_' + CAST(c.rencnt AS VARCHAR(4)) AS policycode,
           5 AS loaded_by_sub_query,
           c.class AS clm100_class,
           c.riskgp,
           d.sql_date AS transaction_date,
           @source_key AS source_key,
           'SGD' AS reporting_currency_code_1,
           NULL AS reporting_currency_code_2,
           (CASE WHEN cur.CurrencyCode = 'SGD' THEN 1.00 ELSE (IIF(cur.CurrencyCode = 'USD',1.00,ex1.ExchangeRate)/ex.ExchangeRate) END) AS reporting_currency_rate_1,
           NULL AS reporting_currency_rate_2,
           CASE WHEN tty.treaty IS NULL THEN 'PSG' + rico ELSE t.ParticipantCode END AS PARTICIPANT_CD,
           CASE WHEN tty.treaty IS NULL THEN 1 ELSE t.ParticipantShareOfWhole END AS PARTICIPANTSHAREOFWHOLE,
		   NULL AS PAYMENTMETHOD,
		   NULL AS PAYMENTDELIVERYTYPE
    FROM 
			 AW_SRC.premium_singapore.clm301 cl3
			 INNER JOIN AW_SRC.premium_singapore.clm100 c ON c.claim=cl3.claim
			 INNER JOIN #CLMENTRY Claim_Entry ON Claim_Entry.claim=c.claim
			 INNER JOIN AW_SRC.premium_singapore.Clm120 ci ON ci.claim=cl3.claim AND ci.clmant=cl3.clmant AND ci.clitem=cl3.clitem
			 LEFT JOIN AW_SRC.premium_singapore.xmm025 tty ON tty.treaty=cl3.rico
			 LEFT JOIN DM_DataStandard.premium.TreatyParticipantMapStatic t ON t.TreatyCode=tty.treaty AND t.source_key=@source_key
			 LEFT JOIN DM_DataStandard.premium.MovementTypeMap mvt ON cl3.cpc_cd=mvt.PremiumMovementTypeCode
			 LEFT JOIN DM_DataStandard.premium.CurrencyMap cur ON c.rescur = cur.PremiumCurrencyCode
			 LEFT JOIN ETL.dbo.day d ON cl3.trndat=d.sql_date
			 LEFT JOIN ETL.dbo.day e ON cl3.entdat=e.sql_date
			 LEFT JOIN EDW_PREPROD.dbo.LOOKUP_GENIUS_CURRENCYRATES ex ON d.accounting_period_code=ex.JoinMonth AND ex.CurrencyCode='SGD'
			 LEFT JOIN EDW_PREPROD.dbo.LOOKUP_GENIUS_CURRENCYRATES ex1 ON d.accounting_period_code=ex1.JoinMonth AND ex1.CurrencyCode=cur.CurrencyCode COLLATE DATABASE_DEFAULT
			 LEFT JOIN DM_DataStandard.premium.LoginUserMap u ON cl3.entid=u.premium_user_id
    WHERE	 c.branch = 'SB'
			 AND cl3.ramt != 0.00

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
           LTRIM(RTRIM(gross.claim)) + '-' + 'CR' + '-' + LTRIM(RTRIM(CONVERT(VARCHAR(10), gross.clmant))) + '-' + LTRIM(RTRIM(CONVERT(VARCHAR(10), gross.clitem))) + 
		   cedr.csftq + '-' + ISNULL(cedr.rico, '-9999') + '-' + ISNULL(CAST(cedr.vcount AS VARCHAR(2)),'-9999') --new inclusion to header code
           + '-' + LTRIM(RTRIM(gross.cpc_cd)) + '-' + LTRIM(RTRIM(c.branch)) + '-'
           + LTRIM(RTRIM(CONVERT(VARCHAR(40), gross.trndat, 112))) + '-' + LTRIM(RTRIM(REPLACE(gross.reltim, ':', '')))
           + '-' + LTRIM(RTRIM(REPLACE(gross.enttim, ':', ''))) AS CLM_TRN_HDR_CD,
           '2' AS CLM_TRN_AMT_CD,
           c.policy + '_' + CAST(c.rencnt AS VARCHAR(3)) AS DIRECT_PLCY_CD,
		   c.policy + '_' + CAST(c.rencnt AS VARCHAR(3)) + '_' + CAST(c.class AS VARCHAR(5)) AS DIRECT_SECT_CD,
           c.policy + '_' + CAST(c.rencnt AS VARCHAR(3)) + '_' + ISNULL(CAST(c.class AS VARCHAR(5)), 0) + '_'
           + ISNULL(CAST(c.prfcde AS VARCHAR(10)), 0) AS DIRECT_SECT_DTL_CD,
           'forcing join at PSD' AS DIRECT_COV_CD,
           CASE
               WHEN tty.treaty IS NOT NULL THEN
                   'PSG' + UPPER(CAST(cedr.rico AS VARCHAR(20))) + '01001'
               ELSE
                   'RI' + '_' + c.policy + '_' + CAST(c.rencnt AS VARCHAR(2)) + '_'
                   + ISNULL(CAST(c.class AS VARCHAR(5)), 0) + '_' + ISNULL(CAST(c.prfcde AS VARCHAR(10)), 0)
           END AS RI_PLCY_CD,
           CASE
               WHEN tty.treaty IS NOT NULL THEN
                   'PSG' + UPPER(CAST(cedr.rico AS VARCHAR(20))) + '01'
               ELSE
                   'RI_' + c.policy + '_' + CAST(c.rencnt AS VARCHAR(2)) + '_' + ISNULL(CAST(c.class AS VARCHAR(5)), 0)
           END AS RI_SECT_CD,
           '0' AS RI_ATTCH_SQ,
           cur.CurrencyCode AS ORIG_CURR,
           '0' AS OUTSNG_PAYMNT,
           '1' AS OUTSNG_TYP,
           '-9999' AS FGU_AMT,
           ISNULL(mvt.MovementTypeCode, '-9999') AS CLM_MVMT_TYP2,

           LTRIM(RTRIM(gross.claim)) + '-' + 'CR' + '-' + LTRIM(RTRIM(CONVERT(VARCHAR(10), gross.clmant))) + '-' + LTRIM(RTRIM(CONVERT(VARCHAR(10), gross.clitem))) + 
		   cedr.csftq + '-' + ISNULL(cedr.rico, '-9999') + '-' +ISNULL(CAST(cedr.vcount AS VARCHAR(2)),'-9999') --new inclusion to header code
           + '-' + LTRIM(RTRIM(gross.cpc_cd)) + '-' + LTRIM(RTRIM(c.branch)) + '-'
           + LTRIM(RTRIM(CONVERT(VARCHAR(40), gross.trndat, 112))) + '-' + LTRIM(RTRIM(REPLACE(gross.reltim, ':', '')))
           + '-' + LTRIM(RTRIM(REPLACE(gross.enttim, ':', ''))) AS STAT_HDR_SQ,
           '1' AS STAT_SEC_SQ,
           '1900M01D01' AS PAYMNT_DT,
           d.kalido_join_date AS ENTRY_DT,
           '1900M01D01' AS CLM_DT_PIAD_FROM,
           '1900M01D01' AS CLM_DT_PAID_TO,
           d.kalido_join_date AS RPTNG_DT,
           d.kalido_join_date AS POSTNG_DT,
           CONVERT(VARCHAR(40), d.sql_date, 101) AS TRANS_DT,
           '0' AS TRANS_AMT,
           CAST(-1 * (1- cedr.w_risi_p) * cedr.risi_p_change * gross.res_r
               * (CASE WHEN tty.treaty IS NULL THEN 1.00 ELSE t.ParticipantShareOfWhole END ) 
			   AS MONEY) AS MVMT_AMT,
           '0' AS TRANS_AMT_USD,
           CAST(-1 * (1- cedr.w_risi_p) * cedr.risi_p_change * gross.res_r
               * (CASE WHEN tty.treaty IS NULL THEN 1.00 ELSE t.ParticipantShareOfWhole END ) 
			   * (CASE WHEN cur.CurrencyCode = 'USD' THEN 1.00000 ELSE ex1.ExchangeRate END)
			   AS MONEY) AS MVMT_AMT_USD,
           '1' AS AUTH_STS,
           '1' AS OS_STS,
           CASE
               WHEN ci.claim IS NULL THEN
                   '-9999'
               ELSE
                   'PSG' + CONVERT(VARCHAR(50), LTRIM(RTRIM(ci.claim))) + CONVERT(VARCHAR(10), LTRIM(RTRIM(ci.clmant)))
           END AS PAYEE_CD,
           LTRIM(RTRIM(ISNULL(u.login_id, '-9999'))) AS CLM_USR_CD,
           '0' AS AMT_RETAINED_FLAG,
           LEFT(d.kalido_join_date, 7) AS Genius_TRANS_DT,
           CASE
               WHEN gross.relid = ' ' THEN
                   LTRIM(RTRIM(ISNULL(u.login_id, '-9999')))
               ELSE
                   LTRIM(RTRIM(ISNULL(u1.login_id, '-9999')))
           END AS CLM_PMT_AUTH,
           ISNULL(CONVERT(VARCHAR, gross.reldat, 101), '01/01/1900') AS CLM_PMT_AUTH_DATE,
           '00:00:00' AS CLM_PMT_AUTH_TIME,
           '0' AS CLM_TXN_ASLOB,
           (CASE WHEN cur.CurrencyCode = 'USD' THEN 1.00000 ELSE ex1.ExchangeRate END) AS ClaimTransactionFXRate,
           CASE
               WHEN c.branch = 'SB'
                    AND c.comdat < '2015-04-01' THEN
                   0
               ELSE
                   0.85
           END AS ICP,
           '-9999' AS ICPFlag,
           c.policy + '_' + CAST(c.rencnt AS VARCHAR(4)) AS policycode,
           6 AS loaded_by_sub_query,
           c.class AS clm100_class,
           c.riskgp,
           d.sql_date AS transaction_date,
           @source_key AS source_key,
           'SGD' AS reporting_currency_code_1,
           NULL AS reporting_currency_code_2,
           CAST(CASE WHEN cur.CurrencyCode = 'SGD' THEN 1 ELSE IIF(cur.CurrencyCode = 'USD',1,ex1.ExchangeRate)/ex.ExchangeRate END AS NUMERIC(38, 15)) AS reporting_currency_rate_1,
           NULL AS reporting_currency_rate_2,
           (CASE WHEN tty.treaty IS NULL THEN 'PSG' + rico ELSE t.ParticipantCode END) AS PARTICIPANT_CD,
           (CASE WHEN tty.treaty IS NULL THEN 1 ELSE t.ParticipantShareOfWhole END) AS PARTICIPANTSHAREOFWHOLE,
		   NULL AS PAYMENTMETHOD,
		   NULL AS PAYMENTDELIVERYTYPE
    FROM	#gross_reserves gross
			 INNER JOIN #ceded_reserves cedr ON gross.claim=cedr.claim
			 INNER JOIN AW_SRC.premium_singapore.clm100 c ON c.claim=gross.claim
			 LEFT JOIN AW_SRC.premium_singapore.Clm120 ci ON ci.claim=gross.claim AND ci.clitem=gross.clitem AND ci.clmant=gross.clmant
			 LEFT JOIN DM_DataStandard.premium.MovementTypeMap mvt ON gross.cpc_cd=mvt.PremiumMovementTypeCode
			 LEFT JOIN DM_DataStandard.premium.CurrencyMap cur ON c.rescur=cur.PremiumCurrencyCode
			 LEFT JOIN ETL.dbo.day d ON iif(gross.trndat >= cedr.entdat, gross.trndat, cedr.entdat) = d.sql_date
			 LEFT JOIN EDW_PREPROD.dbo.LOOKUP_GENIUS_CURRENCYRATES ex ON d.accounting_period_code=ex.JoinMonth AND ex.CurrencyCode='SGD'
			 LEFT JOIN EDW_PREPROD.dbo.LOOKUP_GENIUS_CURRENCYRATES ex1 ON d.accounting_period_code=ex1.JoinMonth AND ex1.CurrencyCode=cur.CurrencyCode COLLATE DATABASE_DEFAULT
			 LEFT JOIN DM_DataStandard.premium.LoginUserMap u ON gross.entid=u.premium_user_id
			 LEFT JOIN DM_DataStandard.premium.LoginUserMap u1 ON gross.relid=u1.premium_user_id
			 LEFT JOIN AW_SRC.premium_singapore.xmm025 tty ON tty.treaty=cedr.rico
			 LEFT JOIN DM_DataStandard.premium.TreatyParticipantMapStatic t ON t.TreatyCode=tty.treaty AND t.source_key=@source_key
	WHERE	c.branch='SB' AND gross.res_r !=0.00;
	
    SET @vn_rows_processed_temp = @vn_rows_processed_temp + ROWCOUNT_BIG();
    SET @vn_rows_processed = @vn_rows_processed_temp;


	/****************RD codes Update************/
	UPDATE t
	SET  t.REINSDESIGNATIONCODE1 = NULLIF(r.rd1, ''),
		 t.REINSDESIGNATIONCODE2 = NULLIF(r.rd2, '')
 FROM EDW_Staging.dbo.STG_CLM_TDS_Claims_premium t
	LEFT JOIN  AW_SRC.premium_singapore.clm100 c
	ON c.claim =  left(t.clm_CD,charindex('-', t.clm_CD ) - 1)
	AND c.policy + '_' + CAST(C.rencnt AS VARCHAR(4)) = t.policycode
	LEFT JOIN AW_SRC.premium_singapore.uwm120 r
	ON c.policy = r.policy
	AND c.rencnt = r.rencnt
	and c.endcnt = r.endcnt
	and r.class = c.class
	and r.riskgp = c.riskgp
	and r.riskno = c.riskno
	--and r.prfcde = c.prfcde
	AND ISNULL(r.deleted_flag,0) = 0
	WHERE t.source_key= @source_key;

    /******************Clean up transactions & codes******************/
    DELETE FROM EDW_Staging.dbo.STG_CLM_TDS_Claims_premium WHERE source_key = @source_key AND MVMT_AMT = 0.00 and TRANS_AMT = 0.00 ;

    UPDATE dbo.STG_CLM_TDS_Claims_premium
    SET 
		policycode = REPLACE(UPPER(policycode), ' ', ''),
        DIRECT_PLCY_CD = REPLACE(UPPER(DIRECT_PLCY_CD), ' ', ''),
        DIRECT_SECT_CD = REPLACE(UPPER(DIRECT_SECT_CD), ' ', ''),
        DIRECT_SECT_DTL_CD = REPLACE(UPPER(DIRECT_SECT_DTL_CD), ' ', ''),
        DIRECT_COV_CD = REPLACE(UPPER(DIRECT_COV_CD), ' ', ''),
        PAYEE_CD = REPLACE(UPPER(PAYEE_CD), ' ', ''),
        ClaimTransactionFXRate = CASE WHEN ORIG_CURR = 'USD' THEN 1 ELSE ClaimTransactionFXRate END
    WHERE source_key = @source_key;

    /****************** Update Accounting Period & Audit numbers ******************/
    --for POST acquisition data--

	UPDATE c
	SET c.RPTNG_DT=rpt.kalido_join_date, c.Genius_TRANS_DT=ap.kalido_join_date
	FROM EDW_Staging.dbo.STG_CLM_TDS_Claims_premium c
		 CROSS APPLY AW_STG.dbo.get_transaction_date_edw2(c.transaction_date, '1900-01-01') f --reporting date or transaction date
		 LEFT JOIN EDW_PREPROD.dbo.accounting_periods ap ON ap.accounting_period_key=f.accounting_period_key
		 LEFT JOIN ETL.dbo.day rpt ON rpt.sql_date=f.new_transaction_date
	WHERE c.source_key= @source_key AND c.transaction_date>='2015-04-01';

	--for PRE acquisition data (to be removed after 1st load or historical data load since it will not be applicable for delta loads)-- 
	UPDATE c
	SET c.Genius_TRANS_DT=ap.kalido_join_date, --accounting period code
		c.RPTNG_DT=rpt.kalido_join_date
	FROM EDW_Staging.dbo.STG_CLM_TDS_Claims_premium c
		 LEFT JOIN ETL.dbo.day d ON d.sql_date=CAST(c.transaction_date AS DATETIME)
		 LEFT JOIN EDW_PREPROD.dbo.accounting_periods ap ON ap.accounting_period_key=d.premium_accounting_period_key
		 LEFT JOIN ETL.dbo.day rpt ON rpt.sql_date=ap.accounting_period_date
	WHERE c.source_key=@source_key AND c.transaction_date<'2015-04-01';

    UPDATE	EDW_Staging.dbo.STG_CLM_TDS_Claims_premium
	SET		hash_byte_audit_number = CAST(HASHBYTES('MD5', CONCAT(CLM_TRN_HDR_CD, SEC_CD,TRANS_AMT, MVMT_AMT, POSTNG_DT, PAYEE_CD, CLM_USR_CD, RI_PLCY_CD, PARTICIPANT_CD)) AS VARCHAR(32)), 
			concatenated_audit_string = CONCAT(CLM_TRN_HDR_CD, '_', SEC_CD, '_', TRANS_AMT, '_', MVMT_AMT, '_', POSTNG_DT, '_', PAYEE_CD, '_', CLM_USR_CD, '_', RI_PLCY_CD, '_', PARTICIPANT_CD)
	WHERE	source_key=@source_key;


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
