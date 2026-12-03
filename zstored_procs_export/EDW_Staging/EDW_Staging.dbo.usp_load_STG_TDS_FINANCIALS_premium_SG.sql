-- Database: EDW_Staging
-- Schema: dbo
-- Procedure: usp_load_STG_TDS_FINANCIALS_premium_SG


 

CREATE   PROCEDURE [dbo].[usp_load_STG_TDS_FINANCIALS_premium_SG]
AS
SET NOCOUNT ON;
/********************************
2020-09-24  Punna Reddy EDW-5285 Updating Transaction_ref1 for cash linking
*********************************************/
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

    -- Set Source key --
    DECLARE @source_key TINYINT;
    SELECT @source_key = source_key
    FROM Insight.dbo.sources
    WHERE source_name = 'PREMIUM SINGAPORE';

    DELETE EDW_Staging.dbo.STG_TDS_Financials_premium
    WHERE source_key = @source_key
	AND StatsSecSeq ='0'


    /*Create dataset to list policies for still open/reopen claims which were raised prior to acquisition*/
	IF EXISTS (SELECT 1 FROM tempdb.dbo.sysobjects WHERE id = OBJECT_ID('TEMPDB.DBO.#CLMENTRY'))
    DROP TABLE #CLMENTRY;

    CREATE TABLE #CLMENTRY
    (   policy VARCHAR(40) NULL,
        rencnt INT NULL
    );

    INSERT INTO #CLMENTRY
	SELECT	DISTINCT
			c.policy,
			c.rencnt
	FROM	AW_SRC.premium_singapore.clm100 c
	WHERE	(
			  EXISTS
			(
				SELECT 1
				FROM AW_SRC.premium_singapore.Clm130 gp
				WHERE c.claim = gp.claim
					  AND CAST(ISNULL(gp.trndat, gp.entdat) AS DATE) >= '2015-04-01'
			)
					  OR EXISTS
			(
				SELECT 1
				FROM AW_SRC.premium_singapore.Clm131 gr
				WHERE c.claim = gr.claim
					  AND CAST(ISNULL(gr.trndat, gr.entdat) AS DATE) >= '2015-04-01'
			)
					  OR EXISTS
			(
				SELECT 1
				FROM AW_SRC.premium_singapore.clm301 cp
				WHERE c.claim = cp.claim
					  AND CAST(ISNULL(cp.trndat, cp.entdat) AS DATE) >= '2015-04-01'
			)
					  OR EXISTS
			(
				SELECT 1
				FROM AW_SRC.premium_singapore.Clm300 cr
				WHERE c.claim = cr.claim
					  AND CAST(cr.entdat AS DATE) >= '2015-04-01'
			)
			  OR CAST(c.entdat AS DATE) >= '2015-04-01'
			);

    --Create table to list the policy-rencnt master data and dates (latest endorsement)--
    --post acquisition data--
    IF EXISTS ( SELECT 1 FROM tempdb.dbo.sysobjects WHERE id = OBJECT_ID('tempdb.dbo.#current_endorsement') )
    DROP TABLE #current_endorsement;

    CREATE TABLE #current_endorsement
    (
        policy VARCHAR(40) NULL,
        rencnt INT NULL,
        endcnt INT NULL,
        agent VARCHAR(100) NULL,
        insref VARCHAR(100) NULL,
        ceded_percentage NUMERIC(17, 2) NULL,
        poltyp VARCHAR(100) NULL,
        inception_date DATE NULL,
        trndat DATE NULL,
        comdat DATE NULL,
        expdat DATE NULL,
        direct_flag INT NULL,
		[trty11] VARCHAR(2) null,
		[docno1] VARCHAR(14)NULL,
		 [acno1] VARCHAR(14) NULL,
		 instot NUMERIC(17, 0)
    );

    /*--Delta load - Number of days to stage--*/
    DECLARE @days_tostage INT;
    SELECT @days_tostage = control_value_int    FROM EDW_PREPROD.edw2.build_control    WHERE control_name = 'premium_days_to_stage';

    INSERT INTO #current_endorsement
    SELECT DISTINCT
           a.policy,
           a.rencnt,
           a.endcnt,
           a.agent,
           a.insref,
           a.ceded_percentage,
           a.poltyp,
           CAST(CASE
                    WHEN poltyp = 'CSV' THEN
                        trndat
                    ELSE
                        comdat
                END AS DATE) AS inception_date,
           a.trndat,
           a.comdat,
           ISNULL(a.expdat, a.trndat) AS expdat,
           a.direct_flag,
		   	  a.trty11,
		      a.docno1,
		      a.acno1,a.instot
    FROM
    (
        SELECT p.policy,
               p.rencnt,
               p.endcnt,
               RANK() OVER (PARTITION BY p.policy, p.rencnt ORDER BY p.endcnt DESC) AS is_current,
               CASE
                   WHEN p.agent IS NULL
                        OR p.agent = '' THEN
                       '-9999'
                   ELSE
               ('PSG' + p.agent)
               END AS agent,
               CASE
                   WHEN (
                            p.insref IS NULL
                            OR p.insref = ''
                        )
                        AND trndat < '2016-06-01' THEN
                       'PA_ALL_01'
                   WHEN p.insref IS NULL
                        OR p.insref = '' THEN
                       '-9999'
                   ELSE
               ('PSG' + LTRIM(RTRIM(p.insref)) + '_' + RTRIM(LTRIM(p.name1)))
               END AS insref,
               p.co_per AS ceded_percentage,
               --inception date to derive Accounting dates--
               p.poltyp,
               p.expdat,
               MIN(p.trndat) OVER (PARTITION BY p.policy, p.rencnt) AS trndat,
               MIN(p.comdat) OVER (PARTITION BY p.policy, p.rencnt) AS comdat,
               CASE
                   WHEN p.dir_ri = 1 THEN
                       1
                   ELSE
                       0
               END AS direct_flag,
			   p.trty11,
		      p.docno1,
		      p.acno1
			  ,p.instot
        FROM AW_SRC.premium_singapore.uwm100 p
        WHERE p.branch = 'SB'
              AND ISNULL(p.deleted_flag, 0) != 1
              AND p.releas = 1
			 -- AND p.instot<=1
              AND --post acquisition--
              (
                  ISNULL(p.comdat, p.trndat) >= '2015-04-01'
                  OR p.trndat >= '2015-04-01'
                  OR p.expdat >= '2015-04-01'
                  OR EXISTS (
								SELECT policy
								FROM #CLMENTRY c
								WHERE c.policy = p.policy
									  AND c.rencnt = p.rencnt
							)
              )
              AND
              (
                  p.trndat >= DATEADD(DAY, -@days_tostage, GETDATE())
                  OR p.reldat >= DATEADD(DAY, -@days_tostage, GETDATE())
              )
    ) AS a
    WHERE is_current = 1;

    CREATE INDEX temp ON #current_endorsement (policy, rencnt);

    DECLARE @max_available_rate_date VARCHAR(10);
    SELECT	@max_available_rate_date = MAX(JoinMonth)	FROM EDW_PREPROD..LOOKUP_GENIUS_CURRENCYRATES;

    --Create table for the endorsement specific Dates & Currency --
    IF EXISTS
    (
        SELECT *
        FROM tempdb.dbo.sysobjects
        WHERE id = OBJECT_ID('tempdb.dbo.#current_endorsement_dates')
    )
        DROP TABLE #current_endorsement_dates;

    CREATE TABLE [#current_endorsement_dates]
    (
        [policy] VARCHAR(32),
        [rencnt] INT,
        [endcnt] INT,
        [transaction_date] DATE,
        [trndat_formatted] VARCHAR(10),
        [exchange_rate_joinmonth] VARCHAR(12),
        [trndat_formatted_1stOM] VARCHAR(12),
        [comdat_str] VARCHAR(10),
        [expdat_str] VARCHAR(10),
        [comdat_date] DATETIME,
        [expdat_date] DATETIME,
        [enddat_str] VARCHAR(10),
        [entdat_str] VARCHAR(10),
        [enddat_date] DATETIME,
        [entdat_date] DATETIME,
        [curbil] VARCHAR(6),
        [curate] NUMERIC(22, 7),
        [ri_curbil] VARCHAR(6),
        [ri_curate] NUMERIC(22, 7),
        [ri_flag] INT,
        [new_transaction_date] DATETIME,
        [new_accounting_period_code] VARCHAR(12),
        [releas] BIT,
        [inception_date] DATE,
		[trty11] VARCHAR(2) NULL,
		[docno1] VARCHAR(14)NULL,
		[acno1] VARCHAR(14) NULL,
		[settlementduedate] VARCHAR(10),
		[TransactionType] VARCHAR(30),
		[prem_t] [NUMERIC] (17, 2) NULL, 
		[com1_t] [NUMERIC] (17, 2),
		tranty VARCHAR(2),
		instot  [NUMERIC] (17, 0)
    );

    WITH d
    AS (SELECT sql_date,kalido_join_date,accounting_period_code FROM ETL.dbo.day)

    INSERT INTO #current_endorsement_dates
    SELECT p.policy,
           p.rencnt,
           p.endcnt,
           p.trndat AS transaction_date,
           trn_d.kalido_join_date AS trndat_formatted,
           CASE
               WHEN trn_d.accounting_period_code > @max_available_rate_date THEN
                   @max_available_rate_date
               ELSE
                   trn_d.accounting_period_code
           END AS exchange_rate_joinmonth,
           LEFT(trn_d.kalido_join_date, 7) + 'D01' AS trndat_formatted_1stOM,
           com_d.kalido_join_date AS comdat_str,
           exp_d.kalido_join_date AS expdat_str,
           CASE
               WHEN p.poltyp = 'CSV' THEN
                   ISNULL(end_d.sql_date, trn_d.sql_date)
               ELSE
                   ISNULL(end_d.sql_date, com_d.sql_date)
           END AS comdat_date,
           CASE
               WHEN p.poltyp = 'CSV' THEN
                   DATEADD(dd, 90, ISNULL(end_d.sql_date, trn_d.sql_date))
               ELSE
                   ISNULL(exp_d.sql_date, trn_d.sql_date)
           END AS expdat_date,
           end_d.kalido_join_date AS enddat_str,
           ent_d.kalido_join_date AS entdat_str,
           end_d.sql_date AS enddat_date,
           ent_d.sql_date AS entdat_date,
           p.curbil,
           (CASE
                WHEN p.curbil = 'SGD' THEN
                    1
                ELSE
                    p.curate
            END
           ) AS curate,
           CAST(NULL AS VARCHAR(6)) AS ri_curbil,
           (CASE
                WHEN p.curbil = 'SGD' THEN
                    1
                ELSE
                    p.curate
            END
           ) AS ri_curate,
           0 AS ri_flag,
           CAST(NULL AS DATETIME) AS new_transaction_date,
           CAST(NULL AS VARCHAR(10)) AS new_accounting_period_code,
           releas,
           inception_date,
		   	  p.trty11,
		      p.docno1,
		      p.acno1,
		   CASE WHEN SUBSTRING(p.acno1,1,1) IN ('A','M','Y','Z') AND x.acno IS NOT NULL AND ISNULL(x.crper,0) != 90 THEN DATEADD(dd,60,CAST(p.trndat AS DATE) ) 
					 ELSE DATEADD(dd,90,CAST(p.trndat AS DATE) ) END AS settlementduedate,
					 ISNULL(p.trty11+p.tranty,'PRM') AS TransactionType,p.prem_t,p.com1_t,p.tranty,p.instot
    FROM AW_SRC.premium_singapore.uwm100 p
        INNER JOIN #current_endorsement ce
            ON p.policy = ce.policy
               AND p.rencnt = ce.rencnt
        LEFT JOIN d com_d
            ON CAST(p.comdat AS DATETIME2) = com_d.sql_date
        LEFT JOIN d exp_d
            ON CAST(p.expdat AS DATETIME2) = exp_d.sql_date
        LEFT JOIN d ent_d
            ON CAST(p.entdat AS DATETIME2) = ent_d.sql_date
        LEFT JOIN d end_d
            ON CAST(p.enddat AS DATETIME2) = end_d.sql_date
        LEFT JOIN d trn_d
            ON CAST(p.trndat AS DATETIME2) = trn_d.sql_date
		LEFT JOIN AW_SRC.premium_singapore.xmm600 x ON x.acno = p.acno1
    WHERE p.branch = 'SB'
          AND ISNULL(p.deleted_flag, 0) != 1
          AND p.releas = 1
		  --AND p.instot<=1

    CREATE INDEX temp ON #current_endorsement_dates (policy, rencnt, endcnt);

    --Update Earning EndDate for Cancellation endorsements--
    UPDATE #current_endorsement_dates
    SET expdat_date = comdat_date
    WHERE expdat_date < comdat_date;

    --update the ri policies in #current_endorsement_dates table for deriving the curate for ri policies --

    UPDATE p
    SET p.ri_curbil = r.curbil,
        p.ri_flag = 1
    FROM #current_endorsement_dates p
        INNER JOIN AW_SRC.premium_singapore.uwm200 r
            ON r.policy = p.policy
               AND r.rencnt = p.rencnt
               AND r.endcnt = p.endcnt
    WHERE ISNULL(r.deleted_flag, 0) != 1;

    --90% ri policies have same bilcur as direct policy, but few may have diff bilcur --
    --get the curate for those using direct policy curate, based on bilcur and trndat --

    UPDATE a
    SET a.ri_curate = (CASE
                           WHEN a.ri_curbil = 'SGD' THEN
                               1
                           ELSE
                               ref.curate
                       END
                      )
    FROM #current_endorsement_dates a
        INNER JOIN
        (
            SELECT curbil,
                   trndat_formatted_1stOM,
                   MIN(curate) AS curate
            FROM #current_endorsement_dates ref
            WHERE curbil IN
                  (
                      SELECT DISTINCT
                             ri_curbil
                      FROM #current_endorsement_dates
                      WHERE ri_flag = 1
                            AND curbil != ri_curbil
                  )
            GROUP BY curbil,
                     trndat_formatted_1stOM
        ) ref
            ON ref.curbil = a.ri_curbil
               AND ref.trndat_formatted_1stOM = a.trndat_formatted_1stOM
 WHERE a.ri_flag = 1
          AND a.curbil != a.ri_curbil;

    /*-------------------------------------------------------------------*/
    --Logic to handle/derive accounting dates for PRE & POST acquisition transactions--
    --for POST acquisition data--
    UPDATE ced
    SET ced.new_transaction_date = ced.transaction_date, --f.new_transaction_date,
        ced.new_accounting_period_code = ap.kalido_join_date,
        ced.comdat_str = com_d.kalido_join_date,
        ced.expdat_str = exp_d.kalido_join_date
    FROM #current_endorsement_dates ced
        CROSS APPLY AW_STG.dbo.get_transaction_date(ced.transaction_date, ced.transaction_date) f -- function(transaction date, inception date)
        LEFT JOIN EDW_PREPROD.dbo.accounting_periods ap ON ap.accounting_period_key = f.accounting_period_key
        LEFT JOIN ETL.dbo.day com_d ON com_d.sql_date = ced.comdat_date
        LEFT JOIN ETL.dbo.day exp_d ON exp_d.sql_date = ced.expdat_date
    WHERE ced.transaction_date >= '2015-04-01';


    --for PRE acquisition data (to be removed after 1st load or historical data load since it will not be applicable for delta loads)-- 
	UPDATE ced
    SET ced.new_transaction_date = d.sql_date,
        ced.new_accounting_period_code = ap.kalido_join_date,
        ced.comdat_str = com_d.kalido_join_date,
        ced.expdat_str = exp_d.kalido_join_date
    FROM #current_endorsement_dates ced
        LEFT JOIN ETL.dbo.day d ON d.sql_date = ced.transaction_date
        LEFT JOIN EDW_PREPROD.dbo.accounting_periods ap ON ap.accounting_period_key = d.premium_accounting_period_key
        LEFT JOIN ETL.dbo.day com_d ON com_d.sql_date = ced.comdat_date
        LEFT JOIN ETL.dbo.day exp_d ON exp_d.sql_date = ced.expdat_date
    WHERE ced.transaction_date < '2015-04-01';
    /*-------------------------------------------------------------------*/


    --Create table to list the different riskgp,class,riskno,itemno associated for each policy-rencnt (irrespective of endorsement)--
    IF EXISTS
    (
        SELECT *
        FROM tempdb.dbo.sysobjects
        WHERE id = OBJECT_ID('tempdb.dbo.#current_itemno')
    )
        DROP TABLE #current_itemno;

    CREATE TABLE #current_itemno
    (
        policy VARCHAR(50),
        rencnt INT,
        riskgp INT,
        class VARCHAR(10),
        riskno INT,
        itemno INT,
        min_itemno INT
    );

    INSERT INTO #current_itemno
    SELECT DISTINCT
           policy,
           rencnt,
           riskgp,
           class,
           riskno,
           itemno AS itemno,
           RANK() OVER (PARTITION BY policy,
                                     rencnt,
                                     riskgp,
                                     class,
                                     riskno
                        ORDER BY itemno ASC
                       ) AS min_itemno
    FROM
    (
        SELECT p.policy,
               p.rencnt,
               p.endcnt,
               bus_c.riskgp,
               bus_c.riskno,
               risk.itemno,
               bus_c.class,
               RANK() OVER (PARTITION BY p.policy,
                                         p.rencnt,
                                         bus_c.riskgp,
                                         bus_c.class,
                                         bus_c.riskno
                            ORDER BY p.endcnt DESC
                           ) AS is_current
        FROM AW_SRC.premium_singapore.uwm100 p
            LEFT JOIN AW_SRC.premium_singapore.uwm120 bus_c
                ON bus_c.policy = p.policy
                   AND bus_c.rencnt = p.rencnt
                   AND bus_c.endcnt = p.endcnt
            LEFT JOIN AW_SRC.premium_singapore.uwm130 risk
                ON risk.policy = bus_c.policy
                   AND risk.rencnt = bus_c.rencnt
                   AND risk.endcnt = bus_c.endcnt
                   AND risk.riskgp = bus_c.riskgp
                   AND risk.riskno = bus_c.riskno
        WHERE p.branch = 'SB'
              AND ISNULL(p.deleted_flag, 0) != 1
              AND ISNULL(bus_c.deleted_flag, 0) != 1
              AND ISNULL(risk.deleted_flag, 0) != 1
              AND p.releas = 1
    ) c
    WHERE is_current = 1;

    CREATE INDEX temp ON #current_itemno (policy, rencnt, riskgp, riskno);

    --Create table to calculate the rico percent split among the available rico for each policy-rencnt,use latest endorsement as reference--
    IF EXISTS
    (
        SELECT *
        FROM tempdb.dbo.sysobjects
        WHERE id = OBJECT_ID('tempdb.dbo.#rico_maxendorsement')
    )
        DROP TABLE #rico_maxendorsement;

    CREATE TABLE #rico_maxendorsement
    (
        policy VARCHAR(50),
        rencnt INT,
        rico VARCHAR(50),
        participant VARCHAR(50),
        ri_percent NUMERIC(21, 6),
        policyTypeCode VARCHAR(20),
        rico_percent_split NUMERIC(21, 6)
    );

    INSERT INTO #rico_maxendorsement
    SELECT m.policy,
           m.rencnt,
           m.rico,
           CASE
               WHEN PolicyTypeCode = 'FNP' THEN
                   m.rico
               ELSE
                   m.acno
           END AS participant,
           m.ri_percent,
           m.PolicyTypeCode,
           (CASE
                WHEN SUM(ri_percent) OVER (PARTITION BY policy, rencnt, PolicyTypeCode) = 0 THEN
                    0
                ELSE
                    ri_percent / SUM(ri_percent) OVER (PARTITION BY policy, rencnt, PolicyTypeCode)
            END
           ) * 100 AS rico_percent_split
    FROM
    (
        SELECT DISTINCT
               r.policy,
               r.rencnt,
               r.rico,
               tty.acno,
               CASE
                   WHEN tty.treaty IS NULL
               --WHEN r.csftq IN ( 'C', 'D', 'F', '' )
               THEN
                       'FNP'
                   ELSE
                       'TTY'
               END AS PolicyTypeCode,
               MAX(r.risi_p) OVER (PARTITION BY r.policy, r.rencnt, r.endcnt, r.rico) AS ri_percent,
               RANK() OVER (PARTITION BY r.policy, r.rencnt, r.rico ORDER BY r.endcnt DESC) AS curr_endcnt
        FROM AW_SRC.premium_singapore.uwd200 r
            INNER JOIN AW_SRC.premium_singapore.uwm100 p
                ON p.policy = r.policy
                   AND p.rencnt = r.rencnt
                   AND p.endcnt = r.endcnt
            LEFT JOIN AW_SRC.premium_singapore.xmm025 tty
                ON tty.treaty = r.rico
        WHERE ISNULL(r.deleted_flag, 0) != 1
              AND ISNULL(p.deleted_flag, 0) != 1
              AND p.releas = 1
    ) m
    WHERE m.curr_endcnt = 1;

    CREATE INDEX temp ON #rico_maxendorsement (policy, rencnt, rico);

    -------------------------------------------- Premium (Direct) --------------------------------------------
    INSERT INTO EDW_Staging..STG_TDS_Financials_premium
    (
        PolicyCoverageCode,
        PolicySectionDetailCode,
        RIPolicySectionDetailCode,
        RIPolicyCoverageCode,
        Time_ReportingDate,
        Time_AccountingDate,
        Time_TransactionDate,
        Time_EntryDate,
        Time_AccountedFromDate,
        Time_AccountedToDate,
        EarningsStart,
        EarningsEnd,
        Time_AccountingPeriod,
        Time_AdjustedAccountingPeriod,
        Participant_MajorParticipantCode,
        Participant_MinorParticipantCode,
        JournalTypeCode,
        Time_GeniusTransactionDate,
        RevenueCode,
        TransactionAmount,
        TransactionAmountUSD,
        ExchangeRate,
        OrigCurrencyCode,
        GrossRICode,
        PremiumFlag,
        AccumulationSequence,
        AuditNumber,
        OrigBrkrCode,
        TransactionBranchCode,
        TransactionBrokerCode,
        TransactionInsurerCode,
        TransactionAssuredCode,
        NarrativeGroupCode,
        TransDesc,
        TransactionRef1,
        TransactionRef2,
        LineOfBusinessCode,
        LineOfBusiness,
        CededPremiumPercentage,
        Participant_ShareOfWhole,
        StatsHeaderSeq,
        StatsSecSeq,
        StatsAmtSeq,
        StatsPostingSeq,
        ClosedAmtOrig,
        ClosedAmtAcct,
        TotAllocAmtOrig,
        TotAllocAmtUSD,
        TotUnallocAmtOrig,
        TotUnallocAmtUSD,
        SettXDiffUSD,
        WriteOffOrig,
        WriteOffUSD,
        WriteOffSett,
        TransactionTypeCode,
        ClaimsSectionCode,
        PayeeCode,
        policy_code,
        loaded_by_subquery,
        TransactionASLOB,
        source_key,
        reporting_currency_code_1,
        reporting_currency_rate_1,
        reporting_currency_code_2,
        reporting_currency_rate_2,
        transaction_product_dept_code,
        AllocationStatus,
		REINSDESIGNATIONCODE1,
		REINSDESIGNATIONCODE2,
		SettlementDueDate
    )
    SELECT 'forcing join at PSD' AS PolicyCoverageCode,
           LTRIM(RTRIM(p.policy)) + '_' + CAST(p.rencnt AS VARCHAR(3)) + '_'
           + ISNULL(CAST(cl.class AS VARCHAR(5)), '0') + '_' + ISNULL(CAST(cl.prfcde AS VARCHAR(10)), '0') AS PolicySectionDetailCode,
           '-9999' AS RIPolicySectionDetailCode,
           '-9999' AS RIPolicyCoverageCode,
           d.new_accounting_period_code + 'D01' AS Time_ReportingDate,
           d.new_accounting_period_code + 'D01' AS Time_AccountingDate,
           d.new_transaction_date AS Time_TransactionDate,
           d.trndat_formatted AS Time_EntryDate,
           d.comdat_str AS Time_AccountedFromDate,
           d.expdat_str AS Time_AccountedToDate,
           d.comdat_date AS EarningsStart,
           d.expdat_date AS EarningsEnd,
           d.new_accounting_period_code AS Time_AccountingPeriod,
           LEFT(d.trndat_formatted_1stOM, 7) AS Time_AdjustedAccountingPeriod,
           '-9999' AS Participant_MajorParticipantCode,
           '-9999' AS Participant_MinorParticipantCode,
           '3' AS JournalTypeCode,
           d.trndat_formatted AS Time_GeniusTransactionDate,
           'PRM' AS RevenueCode,
           (CASE
                WHEN p.direct_flag = 1 THEN
           (cl.prem_r + cl.com2_r)
                ELSE
                    cl.prem_r
            END
           ) AS TransactionAmount,
           CASE
               WHEN d.curbil = 'USD' THEN
           (CASE
                WHEN p.direct_flag = 1 THEN
           (cl.prem_r + cl.com2_r)
                ELSE
                    cl.prem_r
            END
           )
               ELSE
           (CASE
                WHEN p.direct_flag = 1 THEN
           (cl.prem_r + cl.com2_r)
                ELSE
                    cl.prem_r
            END
           ) * d.curate * ex.ExchangeRate
           END AS TransactionAmountUSD,
           CASE
               WHEN d.curbil = 'USD' THEN
                   1.00
               ELSE
                   ex.ExchangeRate * d.curate
           END AS ExchangeRate,
           cur.CurrencyCode AS OrigCurrencyCode,
           1 AS GrossRICode,
           'Y' AS PremiumFlag,
           1 AS AccumulationSequence,
           NULL AS AuditNumber,
           '-9999' AS OrigBrkrCode,
           'SINGAST' AS TransactionBranchCode,
           p.agent AS TransactionBrokerCode,
           'AWSP' AS TransactionInsurerCode,
           p.insref AS TransactionAssuredCode,
           '-9999' AS NarrativeGroupCode,
           'Premium' AS TransDesc,
           d.trty11 + '_' + d.docno1 + '_' + d.acno1 AS TransactionRef1,
           CAST(cl.endcnt AS VARCHAR(3)) + '_' + CAST(cl.riskgp AS VARCHAR(3)) + '_' + CAST(cl.riskno AS VARCHAR(3)) AS TransactionRef2,
           ISNULL(lob.EDWSectionCode, '-9999') AS LineOfBusinessCode,
           ISNULL(lob.SectionName, '-9999') AS LineOfBusiness,
           0.00 AS CededPremiumPercentage,
           0.00 AS Participant_ShareOfWhole,
           0 AS StatsHeaderSeq,
           0 AS StatsSecSeq,
           0 AS StatsAmtSeq,
           0 AS StatsPostingSeq,
           0.00 AS ClosedAmtOrig,
           0.00 AS ClosedAmtAcct,
           (CASE
                WHEN p.direct_flag = 1 THEN
           (cl.prem_r + cl.com2_r)
                ELSE
                    cl.prem_r
            END
           ) AS TotAllocAmtOrig,
           (CASE
                WHEN d.curbil = 'USD' THEN
           (CASE
                WHEN p.direct_flag = 1 THEN
           (cl.prem_r + cl.com2_r)
                ELSE
                    cl.prem_r
            END
           )
                ELSE
           (CASE
                WHEN p.direct_flag = 1 THEN
           (cl.prem_r + cl.com2_r)
                ELSE
                    cl.prem_r
            END
           ) * d.curate * ex.ExchangeRate
            END
           ) AS TotAllocAmtUSD,
           0.00 AS TotUnallocAmtOrig,
           0.00 AS TotUnallocAmtUSD,
           0.00 AS SettXDiffUSD,
           0.00 AS WriteOffOrig,
           0.00 AS WriteOffUSD,
           0.00 AS WriteOffSett,
           CASE WHEN d.trty11<>'' THEN ISNULL(d.trty11+d.tranty,'PRM') 
						WHEN d.trty11='' AND ( d.prem_t+d.com1_t=0) AND (cl.prem_r>0) AND p.direct_flag='1'
						THEN ISNULL('M'+d.tranty,'PRM')
						WHEN d.trty11='' AND ( d.prem_t+d.com1_t=0) AND (cl.prem_r<0) AND p.direct_flag='1'
						THEN ISNULL('R'+d.tranty,'PRM')
						WHEN d.trty11='' AND ( d.prem_t+d.com1_t=0) AND (cl.prem_r>0) AND p.direct_flag='0'
						THEN ISNULL('O'+d.tranty,'PRM')
						WHEN d.trty11='' AND ( d.prem_t+d.com1_t=0) AND (cl.prem_r<0) AND p.direct_flag='0'
						THEN ISNULL('T'+d.tranty,'PRM')
						ELSE 
						'PRM' END
					AS TransactionTypeCode,
           '-9999' AS ClaimsSectionCode,
           '-9999' AS PayeeCode,
           LTRIM(RTRIM(p.policy)) + '_' + CAST(p.rencnt AS VARCHAR(3)) AS policy_code,
           1 AS loaded_by_subquery,
           '-9999' AS TransactionASLOB,
           @source_key,
           'SGD' AS reporting_currency_code_1,
           d.curate AS reporting_currency_rate_1,
           'SGD' AS reporting_currency_rate_2,
           d.curate AS reporting_currency_code_2,
           sd_lob.productdepartmentcode AS transaction_product_dept_code,
           1 AS AllocationStatus, 
		   NULLIF(cl.rd1, '') AS REINSDESIGNATIONCODE1,
		   NULLIF(cl.rd2, '') AS REINSDESIGNATIONCODE2,
		   d.settlementduedate AS SettlementDueDate
    FROM AW_SRC.premium_singapore.uwm120 cl
        JOIN #current_endorsement p
            ON cl.policy = p.policy
               AND cl.rencnt = p.rencnt
        LEFT JOIN DM_DataStandard.premium.MAP_PREMIUM_LOB lob
            ON lob.SectionCode = cl.class
               AND lob.source_key = @source_key
        LEFT JOIN DM_DataStandard.premium.map_sectiondetail_lob sd_lob
            ON sd_lob.class = cl.class
               AND sd_lob.profitcenter = cl.prfcde
        LEFT JOIN #current_endorsement_dates d
            ON d.policy = cl.policy
               AND d.rencnt = cl.rencnt
               AND d.endcnt = cl.endcnt
			   AND d.instot=1
        LEFT JOIN DM_DataStandard.premium.CurrencyMap cur
            ON d.curbil = cur.PremiumCurrencyCode
               AND cur.Active = 1
        LEFT JOIN EDW_PREPROD.dbo.LOOKUP_GENIUS_CURRENCYRATES AS ex
            ON ex.CurrencyCode = 'SGD'
               AND ex.JoinMonth = d.exchange_rate_joinmonth COLLATE DATABASE_DEFAULT
    WHERE 1 = 1
          AND
          (
              cl.prem_r != 0
              OR
              (
                  p.direct_flag = 1
                  AND cl.prem_r = 0
                  AND cl.com2_r != 0
              )
          )
          AND ISNULL(cl.deleted_flag, 0) != 1
          AND d.releas = 1
		  AND p.instot=1 

    SET @vn_rows_processed = @vn_rows_processed + ROWCOUNT_BIG();

    --------------------------------------------Commission split-COM1 (Direct)/Brokerage --------------------------------------------
    INSERT INTO EDW_Staging..STG_TDS_Financials_premium
    (
        PolicyCoverageCode,
        PolicySectionDetailCode,
        RIPolicySectionDetailCode,
        RIPolicyCoverageCode,
        Time_ReportingDate,
        Time_AccountingDate,
        Time_TransactionDate,
        Time_EntryDate,
        Time_AccountedFromDate,
        Time_AccountedToDate,
        EarningsStart,
        EarningsEnd,
        Time_AccountingPeriod,
        Time_AdjustedAccountingPeriod,
        Participant_MajorParticipantCode,
        Participant_MinorParticipantCode,
        JournalTypeCode,
        Time_GeniusTransactionDate,
        RevenueCode,
        TransactionAmount,
        TransactionAmountUSD,
        ExchangeRate,
        OrigCurrencyCode,
        GrossRICode,
        PremiumFlag,
        AccumulationSequence,
        AuditNumber,
        OrigBrkrCode,
        TransactionBranchCode,
        TransactionBrokerCode,
        TransactionInsurerCode,
        TransactionAssuredCode,
        NarrativeGroupCode,
        TransDesc,
        TransactionRef1,
        TransactionRef2,
        LineOfBusinessCode,
        LineOfBusiness,
        CededPremiumPercentage,
        Participant_ShareOfWhole,
        StatsHeaderSeq,
        StatsSecSeq,
        StatsAmtSeq,
        StatsPostingSeq,
        ClosedAmtOrig,
        ClosedAmtAcct,
        TotAllocAmtOrig,
        TotAllocAmtUSD,
        TotUnallocAmtOrig,
        TotUnallocAmtUSD,
        SettXDiffUSD,
        WriteOffOrig,
        WriteOffUSD,
        WriteOffSett,
        TransactionTypeCode,
        ClaimsSectionCode,
        PayeeCode,
        policy_code,
        loaded_by_subquery,
        TransactionASLOB,
        source_key,
        reporting_currency_code_1,
        reporting_currency_rate_1,
        reporting_currency_code_2,
        reporting_currency_rate_2,
        transaction_product_dept_code,
        AllocationStatus,
		REINSDESIGNATIONCODE1,
		REINSDESIGNATIONCODE2,
		SettlementDueDate

    )
    SELECT 'forcing join at PSD' AS PolicyCoverageCode,
           LTRIM(RTRIM(p.policy)) + '_' + CAST(p.rencnt AS VARCHAR(3)) + '_'
           + ISNULL(CAST(cl.class AS VARCHAR(5)), '0') + '_' + ISNULL(CAST(cl.prfcde AS VARCHAR(10)), '0') AS PolicySectionDetailCode,
           '-9999' AS RIPolicySectionDetailCode,
           '-9999' AS RIPolicyCoverageCode,
           d.new_accounting_period_code + 'D01' AS Time_ReportingDate,
           d.new_accounting_period_code + 'D01' AS Time_AccountingDate,
           d.new_transaction_date AS Time_TransactionDate,
           d.trndat_formatted AS Time_EntryDate,
           d.comdat_str AS Time_AccountedFromDate,
           d.expdat_str AS Time_AccountedToDate,
           d.comdat_date AS EarningsStart,
           d.expdat_date AS EarningsEnd,
           d.new_accounting_period_code AS Time_AccountingPeriod,
           LEFT(d.trndat_formatted_1stOM, 7) AS Time_AdjustedAccountingPeriod,
           '-9999' AS Participant_MajorParticipantCode,
           '-9999' AS Participant_MinorParticipantCode,
           '3' AS JournalTypeCode,
           d.trndat_formatted AS Time_GeniusTransactionDate,
           'BRK' AS RevenueCode,
           cl.com1_r AS TransactionAmount,
           CASE
               WHEN d.curbil = 'USD' THEN
                   cl.com1_r
               ELSE
                   cl.com1_r * d.curate * ex.ExchangeRate
           END AS TransactionAmountUSD,
           CASE
               WHEN d.curbil = 'USD' THEN
                   1.00
               ELSE
                   ex.ExchangeRate * d.curate
           END AS ExchangeRate,
           cur.CurrencyCode AS OrigCurrencyCode,
           1 AS GrossRICode,
           '-9999' AS PremiumFlag,
           2 AS AccumulationSequence,
           NULL AS AuditNumber,
           '-9999' AS OrigBrkrCode,
           'SINGAST' AS TransactionBranchCode,
           p.agent AS TransactionBrokerCode,
           'AWSP' AS TransactionInsurerCode,
           p.insref AS TransactionAssuredCode,
           '-9999' AS NarrativeGroupCode,
           'Brokerage' AS TransDesc,
           d.trty11 + '_' + d.docno1 + '_' + d.acno1  AS TransactionRef1,
           CAST(cl.endcnt AS VARCHAR(3)) + '_' + CAST(cl.riskgp AS VARCHAR(3)) + '_' + CAST(cl.riskno AS VARCHAR(3)) AS TransactionRef2,
           ISNULL(lob.EDWSectionCode, '-9999') AS LineOfBusinessCode,
           ISNULL(lob.SectionName, '-9999') AS LineOfBusiness,
           0.00 AS CededPremiumPercentage,
           0.00 AS Participant_ShareOfWhole,
           0 AS StatsHeaderSeq,
           0 AS StatsSecSeq,
           0 AS StatsAmtSeq,
           0 AS StatsPostingSeq,
           0.00 AS ClosedAmtOrig,
           0.00 AS ClosedAmtAcct,
           cl.com1_r AS TotAllocAmtOrig,
           CASE
               WHEN d.curbil = 'USD' THEN
                   cl.com1_r
               ELSE
                   cl.com1_r * d.curate * ex.ExchangeRate
           END AS TotAllocAmtUSD,
           0.00 AS TotUnallocAmtOrig,
           0.00 AS TotUnallocAmtUSD,
           0.00 AS SettXDiffUSD,
           0.00 AS WriteOffOrig,
           0.00 AS WriteOffUSD,
           0.00 AS WriteOffSett,
         CASE WHEN d.trty11<>'' THEN ISNULL(d.trty11+d.tranty,'PRM') 
						WHEN d.trty11='' AND ( d.prem_t+d.com1_t=0) AND (cl.prem_r>0) AND p.direct_flag='1'
						THEN ISNULL('M'+d.tranty,'PRM')
						WHEN d.trty11='' AND ( d.prem_t+d.com1_t=0) AND (cl.prem_r<0) AND p.direct_flag='1'
						THEN ISNULL('R'+d.tranty,'PRM')
						WHEN d.trty11='' AND ( d.prem_t+d.com1_t=0) AND (cl.prem_r>0) AND p.direct_flag='0'
						THEN ISNULL('O'+d.tranty,'PRM')
						WHEN d.trty11='' AND ( d.prem_t+d.com1_t=0) AND (cl.prem_r<0) AND p.direct_flag='0'
						THEN ISNULL('T'+d.tranty,'PRM')
						ELSE 
						'PRM' END
					AS TransactionTypeCode,
           '-9999' AS ClaimsSectionCode,
           '-9999' AS PayeeCode,
           LTRIM(RTRIM(p.policy)) + '_' + CAST(p.rencnt AS VARCHAR(3)) AS policy_code,
           2 AS loaded_by_subquery,
           '-9999' AS TransactionASLOB,
           @source_key,
           'SGD' AS reporting_currency_code_1,
           d.curate AS reporting_currency_rate_1,
           'SGD' AS reporting_currency_rate_2,
           d.curate AS reporting_currency_code_2,
           sd_lob.productdepartmentcode,
           1 AS AllocationStatus,
		   NULLIF(cl.rd1, '') AS REINSDESIGNATIONCODE1,
		   NULLIF(cl.rd2, '') AS REINSDESIGNATIONCODE2,
		   d.settlementduedate AS SettlementDueDate
    FROM AW_SRC.premium_singapore.uwm120 cl
        JOIN #current_endorsement p
            ON cl.policy = p.policy
               AND cl.rencnt = p.rencnt
        LEFT JOIN DM_DataStandard.premium.MAP_PREMIUM_LOB lob
            ON lob.SectionCode = cl.class
               AND lob.source_key = @source_key
        LEFT JOIN DM_DataStandard.premium.map_sectiondetail_lob sd_lob
            ON sd_lob.class = cl.class
               AND sd_lob.profitcenter = cl.prfcde
        LEFT JOIN #current_endorsement_dates d
            ON d.policy = cl.policy
               AND d.rencnt = cl.rencnt
               AND d.endcnt = cl.endcnt
			   AND d.instot=1
        LEFT JOIN DM_DataStandard.premium.CurrencyMap cur
            ON d.curbil = cur.PremiumCurrencyCode
               AND cur.Active = 1
        LEFT JOIN EDW_PREPROD.dbo.LOOKUP_GENIUS_CURRENCYRATES AS ex
            ON ex.CurrencyCode = 'SGD'
               AND ex.JoinMonth = d.exchange_rate_joinmonth COLLATE DATABASE_DEFAULT
    WHERE 1 = 1
          AND cl.com1_r != 0.00
          AND ISNULL(cl.deleted_flag, 0) != 1
          AND d.releas = 1
		  AND p.instot=1

    SET @vn_rows_processed = @vn_rows_processed + ROWCOUNT_BIG();

    --------------------------------------------Commission split-COM2 (Direct) --------------------------------------------
    INSERT INTO EDW_Staging..STG_TDS_Financials_premium
    (
        PolicyCoverageCode,
        PolicySectionDetailCode,
        RIPolicySectionDetailCode,
        RIPolicyCoverageCode,
        Time_ReportingDate,
        Time_AccountingDate,
        Time_TransactionDate,
        Time_EntryDate,
        Time_AccountedFromDate,
        Time_AccountedToDate,
        EarningsStart,
        EarningsEnd,
        Time_AccountingPeriod,
        Time_AdjustedAccountingPeriod,
        Participant_MajorParticipantCode,
        Participant_MinorParticipantCode,
        JournalTypeCode,
        Time_GeniusTransactionDate,
        RevenueCode,
        TransactionAmount,
        TransactionAmountUSD,
        ExchangeRate,
        OrigCurrencyCode,
        GrossRICode,
        PremiumFlag,
        AccumulationSequence,
        AuditNumber,
        OrigBrkrCode,
        TransactionBranchCode,
        TransactionBrokerCode,
        TransactionInsurerCode,
        TransactionAssuredCode,
        NarrativeGroupCode,
        TransDesc,
        TransactionRef1,
        TransactionRef2,
        LineOfBusinessCode,
        LineOfBusiness,
        CededPremiumPercentage,
        Participant_ShareOfWhole,
        StatsHeaderSeq,
        StatsSecSeq,
        StatsAmtSeq,
        StatsPostingSeq,
        ClosedAmtOrig,
        ClosedAmtAcct,
        TotAllocAmtOrig,
        TotAllocAmtUSD,
        TotUnallocAmtOrig,
        TotUnallocAmtUSD,
        SettXDiffUSD,
        WriteOffOrig,
        WriteOffUSD,
        WriteOffSett,
        TransactionTypeCode,
        ClaimsSectionCode,
        PayeeCode,
        policy_code,
        loaded_by_subquery,
        TransactionASLOB,
        source_key,
        reporting_currency_code_1,
        reporting_currency_rate_1,
        reporting_currency_code_2,
        reporting_currency_rate_2,
        transaction_product_dept_code,
        AllocationStatus,
		REINSDESIGNATIONCODE1,
		REINSDESIGNATIONCODE2,
		SettlementDueDate
    )
    SELECT 'forcing join at PSD' AS PolicyCoverageCode,
           LTRIM(RTRIM(p.policy)) + '_' + CAST(p.rencnt AS VARCHAR(3)) + '_'
           + ISNULL(CAST(cl.class AS VARCHAR(5)), '0') + '_' + ISNULL(CAST(cl.prfcde AS VARCHAR(10)), '0') AS PolicySectionDetailCode,
           '-9999' AS RIPolicySectionDetailCode,
           '-9999' AS RIPolicyCoverageCode,
           d.new_accounting_period_code + 'D01' AS Time_ReportingDate,
           d.new_accounting_period_code + 'D01' AS Time_AccountingDate,
           d.new_transaction_date AS Time_TransactionDate,
           d.trndat_formatted AS Time_EntryDate,
           d.comdat_str AS Time_AccountedFromDate,
           d.expdat_str AS Time_AccountedToDate,
           d.comdat_date AS EarningsStart,
           d.expdat_date AS EarningsEnd,
           d.new_accounting_period_code AS Time_AccountingPeriod,
           LEFT(d.trndat_formatted_1stOM, 7) AS Time_AdjustedAccountingPeriod,
           '-9999' AS Participant_MajorParticipantCode,
           '-9999' AS Participant_MinorParticipantCode,
           '3' AS JournalTypeCode,
           d.trndat_formatted AS Time_GeniusTransactionDate,
           'COM2' AS RevenueCode,
           CASE
               WHEN p.direct_flag = 1 THEN
                   0
               ELSE
                   cl.com2_r
           END AS TransactionAmount,
           CASE
               WHEN d.curbil = 'USD' THEN
           (CASE
                WHEN p.direct_flag = 1 THEN
                    0
                ELSE
                    cl.com2_r
            END
           )
               ELSE
           (CASE
                WHEN p.direct_flag = 1 THEN
                    0
                ELSE
                    cl.com2_r
            END
           ) * d.curate * ex.ExchangeRate
           END AS TransactionAmountUSD,
           CASE
               WHEN d.curbil = 'USD' THEN
                   1.00
               ELSE
                   ex.ExchangeRate * d.curate
           END AS ExchangeRate,
           cur.CurrencyCode AS OrigCurrencyCode,
           1 AS GrossRICode,
           '-9999' AS PremiumFlag,
           2 AS AccumulationSequence,
           NULL AS AuditNumber,
           '-9999' AS OrigBrkrCode,
           'SINGAST' AS TransactionBranchCode,
           p.agent AS TransactionBrokerCode,
           'AWSP' AS TransactionInsurerCode,
           p.insref AS TransactionAssuredCode,
           '-9999' AS NarrativeGroupCode,
           'Commission' AS TransDesc,
           d.trty11 + '_' + d.docno1 + '_' + d.acno1 AS TransactionRef1,
           CAST(cl.endcnt AS VARCHAR(3)) + '_' + CAST(cl.riskgp AS VARCHAR(3)) + '_' + CAST(cl.riskno AS VARCHAR(3)) AS TransactionRef2,
           ISNULL(lob.EDWSectionCode, '-9999') AS LineOfBusinessCode,
           ISNULL(lob.SectionName, '-9999') AS LineOfBusiness,
           0.00 AS CededPremiumPercentage,
           0.00 AS Participant_ShareOfWhole,
           0 AS StatsHeaderSeq,
           0 AS StatsSecSeq,
           0 AS StatsAmtSeq,
           0 AS StatsPostingSeq,
           0.00 AS ClosedAmtOrig,
           0.00 AS ClosedAmtAcct,
           CASE
               WHEN p.direct_flag = 1 THEN
                   0
               ELSE
                   cl.com2_r
        END AS TotAllocAmtOrig,
           CASE
               WHEN d.curbil = 'USD' THEN
           (CASE
                WHEN p.direct_flag = 1 THEN
                    0
                ELSE
                    cl.com2_r
            END
           )
               ELSE
           (CASE
                WHEN p.direct_flag = 1 THEN
                    0
                ELSE
         cl.com2_r
            END
           ) * d.curate * ex.ExchangeRate
           END AS TotAllocAmtUSD,
           0.00 AS TotUnallocAmtOrig,
           0.00 AS TotUnallocAmtUSD,
           0.00 AS SettXDiffUSD,
           0.00 AS WriteOffOrig,
           0.00 AS WriteOffUSD,
           0.00 AS WriteOffSett,
           CASE WHEN d.trty11<>'' THEN ISNULL(d.trty11+d.tranty,'PRM') 
						WHEN d.trty11='' AND ( d.prem_t+d.com1_t=0) AND (cl.prem_r>0) AND p.direct_flag='1'
						THEN ISNULL('M'+d.tranty,'PRM')
						WHEN d.trty11='' AND ( d.prem_t+d.com1_t=0) AND (cl.prem_r<0) AND p.direct_flag='1'
						THEN ISNULL('R'+d.tranty,'PRM')
						WHEN d.trty11='' AND ( d.prem_t+d.com1_t=0) AND (cl.prem_r>0) AND p.direct_flag='0'
						THEN ISNULL('O'+d.tranty,'PRM')
						WHEN d.trty11='' AND ( d.prem_t+d.com1_t=0) AND (cl.prem_r<0) AND p.direct_flag='0'
						THEN ISNULL('T'+d.tranty,'PRM')
						ELSE 
						'PRM' END
					AS TransactionTypeCode,
           '-9999' AS ClaimsSectionCode,
           '-9999' AS PayeeCode,
           LTRIM(RTRIM(p.policy)) + '_' + CAST(p.rencnt AS VARCHAR(3)) AS policy_code,
           2 AS loaded_by_subquery,
           '-9999' AS TransactionASLOB,
           @source_key,
           'SGD' AS reporting_currency_code_1,
           d.curate AS reporting_currency_rate_1,
           'SGD' AS reporting_currency_rate_2,
           d.curate AS reporting_currency_code_2,
           sd_lob.productdepartmentcode,
           1 AS AllocationStatus,
		   NULLIF(cl.rd1, '') AS REINSDESIGNATIONCODE1,
		   NULLIF(cl.rd2, '') AS REINSDESIGNATIONCODE2,
		   d.settlementduedate AS SettlementDueDate
    FROM AW_SRC.premium_singapore.uwm120 cl
        JOIN #current_endorsement p
            ON cl.policy = p.policy
               AND cl.rencnt = p.rencnt
        LEFT JOIN DM_DataStandard.premium.MAP_PREMIUM_LOB lob
            ON lob.SectionCode = cl.class
               AND lob.source_key = @source_key
        LEFT JOIN DM_DataStandard.premium.map_sectiondetail_lob sd_lob
            ON sd_lob.class = cl.class
               AND sd_lob.profitcenter = cl.prfcde
        LEFT JOIN #current_endorsement_dates d
            ON d.policy = cl.policy
               AND d.rencnt = cl.rencnt
               AND d.endcnt = cl.endcnt
			   AND d.instot=1
        LEFT JOIN DM_DataStandard.premium.CurrencyMap cur
            ON d.curbil = cur.PremiumCurrencyCode
               AND cur.Active = 1
        LEFT JOIN EDW_PREPROD.dbo.LOOKUP_GENIUS_CURRENCYRATES AS ex
            ON ex.CurrencyCode = 'SGD'
               AND ex.JoinMonth = d.exchange_rate_joinmonth COLLATE DATABASE_DEFAULT
    WHERE 1 = 1
          AND
          (
              p.direct_flag != 1
              AND cl.com2_r != 0
          )
          AND ISNULL(cl.deleted_flag, 0) != 1
          AND d.releas = 1
		  AND p.instot=1

    SET @vn_rows_processed = @vn_rows_processed + ROWCOUNT_BIG();

    --------------------------------------------Commission split-COM3 (Direct) --------------------------------------------
    INSERT INTO EDW_Staging..STG_TDS_Financials_premium
    (
        PolicyCoverageCode,
        PolicySectionDetailCode,
        RIPolicySectionDetailCode,
        RIPolicyCoverageCode,
        Time_ReportingDate,
        Time_AccountingDate,
        Time_TransactionDate,
        Time_EntryDate,
        Time_AccountedFromDate,
        Time_AccountedToDate,
        EarningsStart,
        EarningsEnd,
        Time_AccountingPeriod,
        Time_AdjustedAccountingPeriod,
        Participant_MajorParticipantCode,
        Participant_MinorParticipantCode,
        JournalTypeCode,
        Time_GeniusTransactionDate,
        RevenueCode,
        TransactionAmount,
        TransactionAmountUSD,
        ExchangeRate,
        OrigCurrencyCode,
        GrossRICode,
        PremiumFlag,
        AccumulationSequence,
        AuditNumber,
        OrigBrkrCode,
        TransactionBranchCode,
        TransactionBrokerCode,
        TransactionInsurerCode,
        TransactionAssuredCode,
        NarrativeGroupCode,
        TransDesc,
        TransactionRef1,
        TransactionRef2,
        LineOfBusinessCode,
        LineOfBusiness,
        CededPremiumPercentage,
        Participant_ShareOfWhole,
        StatsHeaderSeq,
        StatsSecSeq,
        StatsAmtSeq,
        StatsPostingSeq,
        ClosedAmtOrig,
        ClosedAmtAcct,
        TotAllocAmtOrig,
        TotAllocAmtUSD,
        TotUnallocAmtOrig,
        TotUnallocAmtUSD,
        SettXDiffUSD,
        WriteOffOrig,
        WriteOffUSD,
        WriteOffSett,
        TransactionTypeCode,
        ClaimsSectionCode,
        PayeeCode,
        policy_code,
        loaded_by_subquery,
        TransactionASLOB,
        source_key,
        reporting_currency_code_1,
        reporting_currency_rate_1,
        reporting_currency_code_2,
        reporting_currency_rate_2,
        transaction_product_dept_code,
        AllocationStatus,
		REINSDESIGNATIONCODE1,
		REINSDESIGNATIONCODE2,
		SettlementDueDate
    )
    SELECT 'forcing join at PSD' AS PolicyCoverageCode,
           LTRIM(RTRIM(p.policy)) + '_' + CAST(p.rencnt AS VARCHAR(3)) + '_'
           + ISNULL(CAST(cl.class AS VARCHAR(5)), '0') + '_' + ISNULL(CAST(cl.prfcde AS VARCHAR(10)), '0') AS PolicySectionDetailCode,
           '-9999' AS RIPolicySectionDetailCode,
           '-9999' AS RIPolicyCoverageCode,
           d.new_accounting_period_code + 'D01' AS Time_ReportingDate,
           d.new_accounting_period_code + 'D01' AS Time_AccountingDate,
           d.new_transaction_date AS Time_TransactionDate,
           d.trndat_formatted AS Time_EntryDate,
           d.comdat_str AS Time_AccountedFromDate,
           d.expdat_str AS Time_AccountedToDate,
           d.comdat_date AS EarningsStart,
           d.expdat_date AS EarningsEnd,
           d.new_accounting_period_code AS Time_AccountingPeriod,
           LEFT(d.trndat_formatted_1stOM, 7) AS Time_AdjustedAccountingPeriod,
           '-9999' AS Participant_MajorParticipantCode,
           '-9999' AS Participant_MinorParticipantCode,
           '3' AS JournalTypeCode,
           d.trndat_formatted AS Time_GeniusTransactionDate,
           'COM3' AS RevenueCode,
           cl.com3_r AS TransactionAmount,
           CASE
               WHEN d.curbil = 'USD' THEN
                   cl.com3_r
               ELSE
                   cl.com3_r * d.curate * ex.ExchangeRate
           END AS TransactionAmountUSD,
           CASE
               WHEN d.curbil = 'USD' THEN
                   1.00
               ELSE
                   ex.ExchangeRate * d.curate
           END AS ExchangeRate,
           cur.CurrencyCode AS OrigCurrencyCode,
           1 AS GrossRICode,
           '-9999' AS PremiumFlag,
           2 AS AccumulationSequence,
           NULL AS AuditNumber,
           '-9999' AS OrigBrkrCode,
           'SINGAST' AS TransactionBranchCode,
           p.agent AS TransactionBrokerCode,
           'AWSP' AS TransactionInsurerCode,
           p.insref AS TransactionAssuredCode,
           '-9999' AS NarrativeGroupCode,
           'Commission' AS TransDesc,
           d.trty11 + '_' + d.docno1 + '_' + d.acno1 AS TransactionRef1,
           CAST(cl.endcnt AS VARCHAR(3)) + '_' + CAST(cl.riskgp AS VARCHAR(3)) + '_' + CAST(cl.riskno AS VARCHAR(3)) AS TransactionRef2,
           ISNULL(lob.EDWSectionCode, '-9999') AS LineOfBusinessCode,
           ISNULL(lob.SectionName, '-9999') AS LineOfBusiness,
           0.00 AS CededPremiumPercentage,
           0.00 AS Participant_ShareOfWhole,
           0 AS StatsHeaderSeq,
           0 AS StatsSecSeq,
           0 AS StatsAmtSeq,
           0 AS StatsPostingSeq,
           0.00 AS ClosedAmtOrig,
           0.00 AS ClosedAmtAcct,
           cl.com3_r AS TotAllocAmtOrig,
           CASE
               WHEN d.curbil = 'USD' THEN
                   cl.com3_r
               ELSE
                   cl.com3_r * d.curate * ex.ExchangeRate
           END AS TotAllocAmtUSD,
           0.00 AS TotUnallocAmtOrig,
           0.00 AS TotUnallocAmtUSD,
           0.00 AS SettXDiffUSD,
           0.00 AS WriteOffOrig,
           0.00 AS WriteOffUSD,
           0.00 AS WriteOffSett,
           CASE WHEN d.trty11<>'' THEN ISNULL(d.trty11+d.tranty,'PRM') 
						WHEN d.trty11='' AND ( d.prem_t+d.com1_t=0) AND (cl.prem_r>0) AND p.direct_flag='1'
						THEN ISNULL('M'+d.tranty,'PRM')
						WHEN d.trty11='' AND ( d.prem_t+d.com1_t=0) AND (cl.prem_r<0) AND p.direct_flag='1'
						THEN ISNULL('R'+d.tranty,'PRM')
						WHEN d.trty11='' AND ( d.prem_t+d.com1_t=0) AND (cl.prem_r>0) AND p.direct_flag='0'
						THEN ISNULL('O'+d.tranty,'PRM')
						WHEN d.trty11='' AND ( d.prem_t+d.com1_t=0) AND (cl.prem_r<0) AND p.direct_flag='0'
						THEN ISNULL('T'+d.tranty,'PRM')
						ELSE 
						'PRM' END
					AS TransactionTypeCode,
           '-9999' AS ClaimsSectionCode,
           '-9999' AS PayeeCode,
           LTRIM(RTRIM(p.policy)) + '_' + CAST(p.rencnt AS VARCHAR(3)) AS policy_code,
           2 AS loaded_by_subquery,
           '-9999' AS TransactionASLOB,
           @source_key,
           'SGD' AS reporting_currency_code_1,
           d.curate AS reporting_currency_rate_1,
           'SGD' AS reporting_currency_rate_2,
           d.curate AS reporting_currency_code_2,
		   sd_lob.productdepartmentcode,
           1 AS AllocationStatus,
		   NULLIF(cl.rd1, '') AS REINSDESIGNATIONCODE1,
		   NULLIF(cl.rd2, '') AS REINSDESIGNATIONCODE2,
		   d.settlementduedate AS SettlementDueDate
    FROM AW_SRC.premium_singapore.uwm120 cl
        JOIN #current_endorsement p
            ON cl.policy = p.policy
               AND cl.rencnt = p.rencnt
        LEFT JOIN DM_DataStandard.premium.MAP_PREMIUM_LOB lob
            ON lob.SectionCode = cl.class
               AND lob.source_key = @source_key
        LEFT JOIN DM_DataStandard.premium.map_sectiondetail_lob sd_lob
            ON sd_lob.class = cl.class
               AND sd_lob.profitcenter = cl.prfcde
        LEFT JOIN #current_endorsement_dates d
            ON d.policy = cl.policy
               AND d.rencnt = cl.rencnt
               AND d.endcnt = cl.endcnt
			   AND d.instot=1
        LEFT JOIN DM_DataStandard.premium.CurrencyMap cur
            ON d.curbil = cur.PremiumCurrencyCode
               AND cur.Active = 1
        LEFT JOIN EDW_PREPROD.dbo.LOOKUP_GENIUS_CURRENCYRATES AS ex
            ON ex.CurrencyCode = 'SGD'
               AND ex.JoinMonth = d.exchange_rate_joinmonth COLLATE DATABASE_DEFAULT
    WHERE 1 = 1
          AND cl.com3_r != 0.00
          AND ISNULL(cl.deleted_flag, 0) != 1
          AND d.releas = 1
		  AND p.instot=1

    SET @vn_rows_processed = @vn_rows_processed + ROWCOUNT_BIG();

    --------------------------------------------Commission split-COM4 (Direct) --------------------------------------------
    INSERT INTO EDW_Staging..STG_TDS_Financials_premium
    (
        PolicyCoverageCode,
        PolicySectionDetailCode,
        RIPolicySectionDetailCode,
        RIPolicyCoverageCode,
        Time_ReportingDate,
        Time_AccountingDate,
        Time_TransactionDate,
        Time_EntryDate,
        Time_AccountedFromDate,
        Time_AccountedToDate,
        EarningsStart,
        EarningsEnd,
        Time_AccountingPeriod,
        Time_AdjustedAccountingPeriod,
        Participant_MajorParticipantCode,
        Participant_MinorParticipantCode,
        JournalTypeCode,
        Time_GeniusTransactionDate,
        RevenueCode,
        TransactionAmount,
        TransactionAmountUSD,
        ExchangeRate,
        OrigCurrencyCode,
        GrossRICode,
        PremiumFlag,
        AccumulationSequence,
        AuditNumber,
        OrigBrkrCode,
        TransactionBranchCode,
        TransactionBrokerCode,
        TransactionInsurerCode,
        TransactionAssuredCode,
        NarrativeGroupCode,
        TransDesc,
        TransactionRef1,
        TransactionRef2,
        LineOfBusinessCode,
        LineOfBusiness,
        CededPremiumPercentage,
        Participant_ShareOfWhole,
        StatsHeaderSeq,
        StatsSecSeq,
        StatsAmtSeq,
        StatsPostingSeq,
        ClosedAmtOrig,
        ClosedAmtAcct,
        TotAllocAmtOrig,
        TotAllocAmtUSD,
        TotUnallocAmtOrig,
        TotUnallocAmtUSD,
        SettXDiffUSD,
        WriteOffOrig,
        WriteOffUSD,
        WriteOffSett,
        TransactionTypeCode,
        ClaimsSectionCode,
        PayeeCode,
        policy_code,
        loaded_by_subquery,
        TransactionASLOB,
        source_key,
        reporting_currency_code_1,
        reporting_currency_rate_1,
        reporting_currency_code_2,
        reporting_currency_rate_2,
        transaction_product_dept_code,
        AllocationStatus,
		REINSDESIGNATIONCODE1,
		REINSDESIGNATIONCODE2,
		SettlementDueDate
    )
    SELECT 'forcing join at PSD' AS PolicyCoverageCode,
           LTRIM(RTRIM(p.policy)) + '_' + CAST(p.rencnt AS VARCHAR(3)) + '_'
           + ISNULL(CAST(cl.class AS VARCHAR(5)), '0') + '_' + ISNULL(CAST(cl.prfcde AS VARCHAR(10)), '0') AS PolicySectionDetailCode,
           '-9999' AS RIPolicySectionDetailCode,
           '-9999' AS RIPolicyCoverageCode,
           d.new_accounting_period_code + 'D01' AS Time_ReportingDate,
           d.new_accounting_period_code + 'D01' AS Time_AccountingDate,
           d.new_transaction_date AS Time_TransactionDate,
           d.trndat_formatted AS Time_EntryDate,
           d.comdat_str AS Time_AccountedFromDate,
           d.expdat_str AS Time_AccountedToDate,
           d.comdat_date AS EarningsStart,
           d.expdat_date AS EarningsEnd,
           d.new_accounting_period_code AS Time_AccountingPeriod,
           LEFT(d.trndat_formatted_1stOM, 7) AS Time_AdjustedAccountingPeriod,
           '-9999' AS Participant_MajorParticipantCode,
           '-9999' AS Participant_MinorParticipantCode,
           '3' AS JournalTypeCode,
           d.trndat_formatted AS Time_GeniusTransactionDate,
           'COM4' AS RevenueCode,
           cl.com4_r AS TransactionAmount,
           CASE
               WHEN d.curbil = 'USD' THEN
                   cl.com4_r
               ELSE
                   cl.com4_r * d.curate * ex.ExchangeRate
           END AS TransactionAmountUSD,
           CASE
               WHEN d.curbil = 'USD' THEN
                   1.00
               ELSE
                   ex.ExchangeRate * d.curate
           END AS ExchangeRate,
           cur.CurrencyCode AS OrigCurrencyCode,
           1 AS GrossRICode,
           '-9999' AS PremiumFlag,
           2 AS AccumulationSequence,
           NULL AS AuditNumber,
           '-9999' AS OrigBrkrCode,
           'SINGAST' AS TransactionBranchCode,
           p.agent AS TransactionBrokerCode,
           'AWSP' AS TransactionInsurerCode,
           p.insref AS TransactionAssuredCode,
           '-9999' AS NarrativeGroupCode,
           'Commission' AS TransDesc,
           d.trty11 + '_' + d.docno1 + '_' + d.acno1 AS TransactionRef1,
           CAST(cl.endcnt AS VARCHAR(3)) + '_' + CAST(cl.riskgp AS VARCHAR(3)) + '_' + CAST(cl.riskno AS VARCHAR(3)) AS TransactionRef2,
           ISNULL(lob.EDWSectionCode, '-9999') AS LineOfBusinessCode,
           ISNULL(lob.SectionName, '-9999') AS LineOfBusiness,
           0.00 AS CededPremiumPercentage,
           0.00 AS Participant_ShareOfWhole,
           0 AS StatsHeaderSeq,
           0 AS StatsSecSeq,
           0 AS StatsAmtSeq,
           0 AS StatsPostingSeq,
           0.00 AS ClosedAmtOrig,
           0.00 AS ClosedAmtAcct,
           cl.com4_r AS TotAllocAmtOrig,
           CASE
               WHEN d.curbil = 'USD' THEN
                   cl.com4_r
               ELSE
                   cl.com4_r * d.curate * ex.ExchangeRate
           END AS TotAllocAmtUSD,
           0.00 AS TotUnallocAmtOrig,
           0.00 AS TotUnallocAmtUSD,
           0.00 AS SettXDiffUSD,
           0.00 AS WriteOffOrig,
           0.00 AS WriteOffUSD,
           0.00 AS WriteOffSett,
          CASE WHEN d.trty11<>'' THEN ISNULL(d.trty11+d.tranty,'PRM') 
						WHEN d.trty11='' AND ( d.prem_t+d.com1_t=0) AND (cl.prem_r>0) AND p.direct_flag='1'
						THEN ISNULL('M'+d.tranty,'PRM')
						WHEN d.trty11='' AND ( d.prem_t+d.com1_t=0) AND (cl.prem_r<0) AND p.direct_flag='1'
						THEN ISNULL('R'+d.tranty,'PRM')
						WHEN d.trty11='' AND ( d.prem_t+d.com1_t=0) AND (cl.prem_r>0) AND p.direct_flag='0'
						THEN ISNULL('O'+d.tranty,'PRM')
						WHEN d.trty11='' AND ( d.prem_t+d.com1_t=0) AND (cl.prem_r<0) AND p.direct_flag='0'
						THEN ISNULL('T'+d.tranty,'PRM')
						ELSE 
						'PRM' END
					AS TransactionTypeCode,
           '-9999' AS ClaimsSectionCode,
           '-9999' AS PayeeCode,
           LTRIM(RTRIM(p.policy)) + '_' + CAST(p.rencnt AS VARCHAR(3)) AS policy_code,
           2 AS loaded_by_subquery,
           '-9999' AS TransactionASLOB,
           @source_key,
           'SGD' AS reporting_currency_code_1,
           d.curate AS reporting_currency_rate_1,
           'SGD' AS reporting_currency_rate_2,
           d.curate AS reporting_currency_code_2,
           sd_lob.productdepartmentcode,
           1 AS AllocationStatus,
		   NULLIF(cl.rd1, '') AS REINSDESIGNATIONCODE1,
		   NULLIF(cl.rd2, '') AS REINSDESIGNATIONCODE2,
		   d.settlementduedate AS SettlementDueDate
    FROM AW_SRC.premium_singapore.uwm120 cl
        JOIN #current_endorsement p
            ON cl.policy = p.policy
               AND cl.rencnt = p.rencnt
        LEFT JOIN DM_DataStandard.premium.MAP_PREMIUM_LOB lob
            ON lob.SectionCode = cl.class
               AND lob.source_key = @source_key
        LEFT JOIN DM_DataStandard.premium.map_sectiondetail_lob sd_lob
            ON sd_lob.class = cl.class
               AND sd_lob.profitcenter = cl.prfcde
        LEFT JOIN #current_endorsement_dates d
            ON d.policy = cl.policy
               AND d.rencnt = cl.rencnt
               AND d.endcnt = cl.endcnt
			   AND d.instot=1
        LEFT JOIN DM_DataStandard.premium.CurrencyMap cur
            ON d.curbil = cur.PremiumCurrencyCode
               AND cur.Active = 1
        LEFT JOIN EDW_PREPROD.dbo.LOOKUP_GENIUS_CURRENCYRATES AS ex
            ON ex.CurrencyCode = 'SGD'
               AND ex.JoinMonth = d.exchange_rate_joinmonth COLLATE DATABASE_DEFAULT
    WHERE 1 = 1
          AND cl.com4_r != 0.00
          AND ISNULL(cl.deleted_flag, 0) != 1
          AND d.releas = 1
		  AND p.instot=1

    SET @vn_rows_processed = @vn_rows_processed + ROWCOUNT_BIG();

    -------------------------------------------- Premium (Ceded) --------------------------------------------
    INSERT INTO EDW_Staging..STG_TDS_Financials_premium
    (
        PolicyCoverageCode,
        PolicySectionDetailCode,
        RIPolicySectionDetailCode,
        RIPolicyCoverageCode,
        Time_ReportingDate,
        Time_AccountingDate,
        Time_TransactionDate,
        Time_EntryDate,
        Time_AccountedFromDate,
        Time_AccountedToDate,
        EarningsStart,
        EarningsEnd,
        Time_AccountingPeriod,
        Time_AdjustedAccountingPeriod,
        Participant_MajorParticipantCode,
        Participant_MinorParticipantCode,
        JournalTypeCode,
        Time_GeniusTransactionDate,
        RevenueCode,
        TransactionAmount,
        TransactionAmountUSD,
        ExchangeRate,
        OrigCurrencyCode,
        GrossRICode,
        PremiumFlag,
        AccumulationSequence,
        AuditNumber,
        OrigBrkrCode,
        TransactionBranchCode,
        TransactionBrokerCode,
        TransactionInsurerCode,
        TransactionAssuredCode,
        NarrativeGroupCode,
        TransDesc,
        TransactionRef1,
        TransactionRef2,
        LineOfBusinessCode,
        LineOfBusiness,
        CededPremiumPercentage,
        Participant_ShareOfWhole,
        StatsHeaderSeq,
        StatsSecSeq,
        StatsAmtSeq,
        StatsPostingSeq,
        ClosedAmtOrig,
        ClosedAmtAcct,
        TotAllocAmtOrig,
        TotAllocAmtUSD,
        TotUnallocAmtOrig,
        TotUnallocAmtUSD,
        SettXDiffUSD,
        WriteOffOrig,
        WriteOffUSD,
        WriteOffSett,
        TransactionTypeCode,
        ClaimsSectionCode,
        PayeeCode,
        policy_code,
        loaded_by_subquery,
        TransactionASLOB,
        source_key,
        reporting_currency_code_1,
        reporting_currency_rate_1,
        reporting_currency_code_2,
        reporting_currency_rate_2,
        transaction_product_dept_code,
        AllocationStatus,
		REINSDESIGNATIONCODE1,
		REINSDESIGNATIONCODE2,
		SettlementDueDate
    )
    SELECT 'forcing join at PSD' AS PolicyCoverageCode,
           LTRIM(RTRIM(p.policy)) + '_' + CAST(p.rencnt AS VARCHAR(3)) + '_'
           + ISNULL(CAST(cl.class AS VARCHAR(5)), '0') + '_' + ISNULL(CAST(cl.prfcde AS VARCHAR(10)), '0') AS PolicySectionDetailCode,
           (CASE
                WHEN tty.treaty IS NULL THEN
                    'RI_' + LTRIM(RTRIM(p.policy)) + '_' + CAST(p.rencnt AS VARCHAR(3)) + '_'
                    + ISNULL(CAST(cl.class AS VARCHAR(5)), '0') + '_' + ISNULL(CAST(cl.prfcde AS VARCHAR(10)), 0)
                ELSE
                    'PSG' + UPPER(CAST(ri.rico AS VARCHAR(20))) + '01001'
            END
           ) AS RIPolicySectionDetailCode,
           'forcing join at PSD' RIPolicyCoverageCode,
           d.new_accounting_period_code + 'D01' AS Time_ReportingDate,
           d.new_accounting_period_code + 'D01'AS Time_AccountingDate,
           d.new_transaction_date AS Time_TransactionDate,
           d.trndat_formatted AS Time_EntryDate,
           d.comdat_str AS Time_AccountedFromDate,
           d.expdat_str AS Time_AccountedToDate,
           d.comdat_date AS EarningsStart,
           d.expdat_date AS EarningsEnd,
           d.new_accounting_period_code AS Time_AccountingPeriod,
           LEFT(d.trndat_formatted_1stOM, 7) AS Time_AdjustedAccountingPeriod,
           CASE
               WHEN tty.treaty IS NULL THEN
                   'PSG' + ri.rico
               ELSE
                   part.ParticipantCode
           END AS Participant_MajorParticipantCode,
           '-9999' AS Participant_MinorParticipantCode,
           '3' AS JournalTypeCode,
           d.trndat_formatted AS Time_GeniusTransactionDate,
           'PRM' AS RevenueCode,
           (CASE
                WHEN tty.treaty IS NULL THEN
                    1
                ELSE
                    part.ParticipantShareOfWhole
            END
           ) * ri.ripr AS TransactionAmount,
           (CASE
                WHEN tty.treaty IS NULL THEN
                    1
                ELSE
                    part.ParticipantShareOfWhole
            END
           ) * CASE
                   WHEN d.ri_curbil = 'USD' THEN
                       ri.ripr
                   ELSE
                       ri.ripr * d.ri_curate * ex.ExchangeRate
               END AS TransactionAmountUSD,
           CASE
               WHEN d.ri_curbil = 'USD' THEN
                   1.00
               ELSE
                   ex.ExchangeRate * d.ri_curate
           END AS ExchangeRate,
           cur.CurrencyCode AS OrigCurrencyCode,
           0 AS GrossRICode,
           'Y' AS PremiumFlag,
           '-9999' AS AccumulationSequence,
           NULL AS AuditNumber,
           '-9999' AS OrigBrkrCode,
           'SINGAST' AS TransactionBranchCode,
           p.agent AS TransactionBrokerCode,
           'AWSP' AS TransactionInsurerCode,
           p.insref AS TransactionAssuredCode,
           '-9999' AS NarrativeGroupCode,
           'Premium' AS TransDesc,
           u.trtyri +'_' + u.docri +'_' + IIF(u.acno='',u.rico,u.acno) AS TransactionRef1,
           CAST(cl.endcnt AS VARCHAR(3)) + '_' + CAST(cl.riskgp AS VARCHAR(3)) + '_' + CAST(cl.riskno AS VARCHAR(3))
           + '_' + CAST(ri.c_enct AS VARCHAR(3)) + '_' + ri.csftq AS TransactionRef2,
           ISNULL(lob.EDWSectionCode, '-9999') AS LineOfBusinessCode,
           ISNULL(lob.SectionName, '-9999') AS LineOfBusiness,
           p.ceded_percentage AS CededPremiumPercentage,
           (CASE
                WHEN tty.treaty IS NULL THEN
                    1
                ELSE
                    part.ParticipantShareOfWhole
            END
           ) * 100 AS Participant_ShareOfWhole,
           0 AS StatsHeaderSeq,
           0 AS StatsSecSeq,
           0 AS StatsAmtSeq,
           0 AS StatsPostingSeq,
           0.00 AS ClosedAmtOrig,
           0.00 AS ClosedAmtAcct,
           (CASE
                WHEN tty.treaty IS NULL THEN
                    1
                ELSE
                    part.ParticipantShareOfWhole
            END
           ) * ri.ripr AS TotAllocAmtOrig,
           (CASE
                WHEN tty.treaty IS NULL THEN
                    1
                ELSE
                    part.ParticipantShareOfWhole
            END
           ) * CASE
                   WHEN d.ri_curbil = 'USD' THEN
                       ri.ripr
                   ELSE
                       ri.ripr * d.ri_curate * ex.ExchangeRate
               END AS TotAllocAmtUSD,
           0.00 AS TotUnallocAmtOrig,
           0.00 AS TotUnallocAmtUSD,
           0.00 AS SettXDiffUSD,
           0.00 AS WriteOffOrig,
           0.00 AS WriteOffUSD,
           0.00 AS WriteOffSett,
           'CED' AS TransactionTypeCode,
           '-9999' AS ClaimsSectionCode,
           '-9999' AS PayeeCode,
           CASE
               WHEN tty.treaty IS NULL THEN
                   ri.rico
               ELSE
                   LTRIM(RTRIM(p.policy)) + '_' + CAST(p.rencnt AS VARCHAR(3))
           END AS policy_code,
           3 AS loaded_by_subquery,
   '-9999' AS TransactionASLOB,
           @source_key,
           'SGD' AS reporting_currency_code_1,
           d.ri_curate AS reporting_currency_rate_1,
           'SGD' AS reporting_currency_rate_2,
           d.ri_curate AS reporting_currency_code_2,
           sd_lob.productdepartmentcode,
           1 AS AllocationStatus,
		   NULLIF(cl.rd1, '') AS REINSDESIGNATIONCODE1,
		   NULLIF(cl.rd2, '') AS REINSDESIGNATIONCODE2,
		   d.settlementduedate AS SettlementDueDate
    FROM AW_SRC.premium_singapore.uwd200 ri
	    INNER JOIN AW_SRC.premium_singapore.uwm200 u
	         ON ri.policy = u.policy 
			  AND ri.rencnt = u.rencnt 
			  AND ri.endcnt = u.endcnt 
			  AND ri.rico = u.rico 
			  AND ri.csftq = u.csftq
        JOIN #current_endorsement p
            ON ri.policy = p.policy
               AND ri.rencnt = p.rencnt
        LEFT JOIN AW_SRC.premium_singapore.uwm120 cl
            ON (
                   cl.policy = ri.policy
                   AND cl.rencnt = ri.rencnt
                   AND cl.endcnt = ri.endcnt
                   AND cl.riskgp = ri.riskgp
                   AND cl.riskno = ri.riskno
               )
        LEFT JOIN AW_SRC.premium_singapore.xmm025 tty
            ON tty.treaty = ri.rico
        LEFT JOIN DM_DataStandard.premium.TreatyParticipantMapStatic part
            ON part.TreatyCode = ri.rico
               AND part.source_key = @source_key
        LEFT JOIN DM_DataStandard.premium.MAP_PREMIUM_LOB lob
            ON lob.SectionCode = cl.class
               AND lob.source_key = @source_key
        LEFT JOIN DM_DataStandard.premium.map_sectiondetail_lob sd_lob
            ON sd_lob.class = cl.class
               AND sd_lob.profitcenter = cl.prfcde
        LEFT JOIN #current_endorsement_dates d
            ON d.policy = ri.policy
               AND d.rencnt = ri.rencnt
               AND d.endcnt = ri.endcnt
        LEFT JOIN DM_DataStandard.premium.CurrencyMap cur
            ON d.ri_curbil = cur.PremiumCurrencyCode
               AND cur.Active = 1
        LEFT JOIN EDW_PREPROD.dbo.LOOKUP_GENIUS_CURRENCYRATES AS ex
            ON ex.CurrencyCode = 'SGD'
               AND ex.JoinMonth = d.exchange_rate_joinmonth COLLATE DATABASE_DEFAULT
    WHERE 1 = 1
          AND ri.ripr != 0.00
          AND ISNULL(ri.deleted_flag, 0) != 1
          AND ISNULL(cl.deleted_flag, 0) != 1
		  AND ISNULL(u.deleted_flag,0) != 1
          AND d.releas = 1
          AND ri.rico != 'RPQS10';

    SET @vn_rows_processed = @vn_rows_processed + ROWCOUNT_BIG();

    -------------------------------------------- Commission (Ceded) --------------------------------------------
    INSERT INTO EDW_Staging..STG_TDS_Financials_premium
    (
        PolicyCoverageCode,
        PolicySectionDetailCode,
        RIPolicySectionDetailCode,
        RIPolicyCoverageCode,
        Time_ReportingDate,
        Time_AccountingDate,
        Time_TransactionDate,
        Time_EntryDate,
        Time_AccountedFromDate,
        Time_AccountedToDate,
        EarningsStart,
        EarningsEnd,
        Time_AccountingPeriod,
        Time_AdjustedAccountingPeriod,
        Participant_MajorParticipantCode,
        Participant_MinorParticipantCode,
        JournalTypeCode,
        Time_GeniusTransactionDate,
        RevenueCode,
        TransactionAmount,
        TransactionAmountUSD,
        ExchangeRate,
        OrigCurrencyCode,
        GrossRICode,
        PremiumFlag,
        AccumulationSequence,
        AuditNumber,
        OrigBrkrCode,
        TransactionBranchCode,
        TransactionBrokerCode,
        TransactionInsurerCode,
        TransactionAssuredCode,
        NarrativeGroupCode,
        TransDesc,
        TransactionRef1,
        TransactionRef2,
        LineOfBusinessCode,
        LineOfBusiness,
        CededPremiumPercentage,
        Participant_ShareOfWhole,
        StatsHeaderSeq,
        StatsSecSeq,
        StatsAmtSeq,
        StatsPostingSeq,
        ClosedAmtOrig,
        ClosedAmtAcct,
        TotAllocAmtOrig,
        TotAllocAmtUSD,
        TotUnallocAmtOrig,
        TotUnallocAmtUSD,
        SettXDiffUSD,
        WriteOffOrig,
        WriteOffUSD,
        WriteOffSett,
        TransactionTypeCode,
        ClaimsSectionCode,
        PayeeCode,
        policy_code,
        loaded_by_subquery,
        TransactionASLOB,
        source_key,
        reporting_currency_code_1,
        reporting_currency_rate_1,
        reporting_currency_code_2,
        reporting_currency_rate_2,
        transaction_product_dept_code,
        AllocationStatus,
		REINSDESIGNATIONCODE1,
		REINSDESIGNATIONCODE2,
		SettlementDueDate
    )
    SELECT 'forcing join at PSD' AS PolicyCoverageCode,
           LTRIM(RTRIM(p.policy)) + '_' + CAST(p.rencnt AS VARCHAR(3)) + '_'
      + ISNULL(CAST(cl.class AS VARCHAR(5)), '0') + '_' + ISNULL(CAST(cl.prfcde AS VARCHAR(10)), '0') AS PolicySectionDetailCode,
           (CASE
                WHEN tty.treaty IS NULL THEN
                    'RI_' + LTRIM(RTRIM(p.policy)) + '_' + CAST(p.rencnt AS VARCHAR(3)) + '_'
                    + ISNULL(CAST(cl.class AS VARCHAR(5)), '0') + '_' + ISNULL(CAST(cl.prfcde AS VARCHAR(10)), 0)
                ELSE
                    'PSG' + UPPER(CAST(ri.rico AS VARCHAR(20))) + '01001'
            END
           ) AS RIPolicySectionDetailCode,
           'forcing join at PSD' AS RIPolicyCoverageCode,
           d.new_accounting_period_code + 'D01' AS Time_ReportingDate,
           d.new_accounting_period_code + 'D01' AS Time_AccountingDate,
           d.new_transaction_date AS Time_TransactionDate,
           d.trndat_formatted AS Time_EntryDate,
           d.comdat_str AS Time_AccountedFromDate,
           d.expdat_str AS Time_AccountedToDate,
           d.comdat_date AS EarningsStart,
           d.expdat_date AS EarningsEnd,
           d.new_accounting_period_code AS Time_AccountingPeriod,
           LEFT(d.trndat_formatted_1stOM, 7) AS Time_AdjustedAccountingPeriod,
           CASE
               WHEN tty.treaty IS NULL THEN
                   'PSG' + ri.rico
               ELSE
                   part.ParticipantCode
           END AS Participant_MajorParticipantCode,
           '-9999' AS Participant_MinorParticipantCode,
           '3' AS JournalTypeCode,
           d.trndat_formatted AS Time_GeniusTransactionDate,
           'CED' AS RevenueCode,
           (CASE
                WHEN tty.treaty IS NULL THEN
                    1
                ELSE
                    part.ParticipantShareOfWhole
            END
           ) * (ri.ric1 + ri.ric2) AS TransactionAmount,
           (CASE
                WHEN tty.treaty IS NULL THEN
                    1
                ELSE
                    part.ParticipantShareOfWhole
            END
           ) * CASE
                   WHEN d.ri_curbil = 'USD' THEN
           (ri.ric1 + ri.ric2)
                   ELSE
           (ri.ric1 + ri.ric2) * d.ri_curate * ex.ExchangeRate
               END AS TransactionAmountUSD,
           CASE
               WHEN d.ri_curbil = 'USD' THEN
                   1.00
               ELSE
                   ex.ExchangeRate * d.ri_curate
           END AS ExchangeRate,
           cur.CurrencyCode AS OrigCurrencyCode,
           0 AS GrossRICode,
           '-9999' AS PremiumFlag,
           '2' AS AccumulationSequence,
           NULL AS AuditNumber,
           '-9999' AS OrigBrkrCode,
           'SINGAST' AS TransactionBranchCode,
           p.agent AS TransactionBrokerCode,
           'AWSP' AS TransactionInsurerCode,
           p.insref AS TransactionAssuredCode,
           '-9999' AS NarrativeGroupCode,
           'Commission' AS TransDesc,
           u.trtyri +'_' + u.docri +'_' + IIF(u.acno='',u.rico,u.acno) AS TransactionRef1,
           CAST(cl.endcnt AS VARCHAR(3)) + '_' + CAST(cl.riskgp AS VARCHAR(3)) + '_' + CAST(cl.riskno AS VARCHAR(3))
           + '_' + CAST(ri.c_enct AS VARCHAR(3)) + '_' + ri.csftq AS TransactionRef2,
           ISNULL(lob.EDWSectionCode, '-9999') AS LineOfBusinessCode,
           ISNULL(lob.SectionName, '-9999') AS LineOfBusiness,
           p.ceded_percentage AS CededPremiumPercentage,
           (CASE
                WHEN tty.treaty IS NULL THEN
                    1
                ELSE
                    part.ParticipantShareOfWhole
            END
  ) * 100 AS Participant_ShareOfWhole,
           0 AS StatsHeaderSeq,
           0 AS StatsSecSeq,
           0 AS StatsAmtSeq,
           0 AS StatsPostingSeq,
           0.00 AS ClosedAmtOrig,
           0.00 AS ClosedAmtAcct,
           (CASE
                WHEN tty.treaty IS NULL THEN
                    1
                ELSE
                    part.ParticipantShareOfWhole
            END
    ) * (ri.ric1 + ri.ric2) AS TotAllocAmtOrig,
           (CASE
                WHEN tty.treaty IS NULL THEN
                    1
                ELSE
                    part.ParticipantShareOfWhole
            END
           ) * CASE
                   WHEN d.ri_curbil = 'USD' THEN
           (ri.ric1 + ri.ric2)
                   ELSE
           (ri.ric1 + ri.ric2) * d.ri_curate * ex.ExchangeRate
               END AS TotAllocAmtUSD,
           0.00 AS TotUnallocAmtOrig,
           0.00 AS TotUnallocAmtUSD,
           0.00 AS SettXDiffUSD,
           0.00 AS WriteOffOrig,
           0.00 AS WriteOffUSD,
           0.00 AS WriteOffSett,
           'CED' AS TransactionTypeCode,
           '-9999' AS ClaimsSectionCode,
           '-9999' AS PayeeCode,
           CASE
               WHEN tty.treaty IS NOT NULL THEN
                   ri.rico
               ELSE
                   LTRIM(RTRIM(p.policy)) + '_' + CAST(p.rencnt AS VARCHAR(3))
           END AS policy_code,
           4 AS loaded_by_subquery,
           '-9999' AS TransactionASLOB,
           @source_key,
           'SGD' AS reporting_currency_code_1,
           d.ri_curate AS reporting_currency_rate_1,
           'SGD' AS reporting_currency_rate_2,
           d.ri_curate AS reporting_currency_code_2,
           sd_lob.productdepartmentcode,
           1 AS AllocationStatus,
		   NULLIF(cl.rd1, '') AS REINSDESIGNATIONCODE1,
		   NULLIF(cl.rd2, '') AS REINSDESIGNATIONCODE2,
		   d.settlementduedate AS SettlementDueDate
    FROM AW_SRC.premium_singapore.uwd200 ri
	    INNER JOIN AW_SRC.premium_singapore.uwm200 u
	      ON ri.policy = u.policy 
		  AND ri.rencnt = u.rencnt 
		  AND ri.endcnt = u.endcnt 
		  AND ri.rico = u.rico 
		  AND ri.csftq = u.csftq
        JOIN #current_endorsement p
            ON ri.policy = p.policy
               AND ri.rencnt = p.rencnt
        LEFT JOIN AW_SRC.premium_singapore.uwm120 cl
            ON (
                   cl.policy = ri.policy
                   AND cl.rencnt = ri.rencnt
                   AND cl.endcnt = ri.endcnt
                   AND cl.riskgp = ri.riskgp
                   AND cl.riskno = ri.riskno
               )
        LEFT JOIN AW_SRC.premium_singapore.xmm025 tty
            ON tty.treaty = ri.rico
        LEFT JOIN DM_DataStandard.premium.TreatyParticipantMapStatic part
            ON part.TreatyCode = ri.rico
               AND part.source_key = @source_key
        LEFT JOIN DM_DataStandard.premium.MAP_PREMIUM_LOB lob
            ON lob.SectionCode = cl.class
               AND lob.source_key = @source_key
        LEFT JOIN DM_DataStandard.premium.map_sectiondetail_lob sd_lob
            ON sd_lob.class = cl.class
               AND sd_lob.profitcenter = cl.prfcde
        LEFT JOIN #current_endorsement_dates d
            ON d.policy = ri.policy
               AND d.rencnt = ri.rencnt
               AND d.endcnt = ri.endcnt
        LEFT JOIN DM_DataStandard.premium.CurrencyMap cur
            ON d.ri_curbil = cur.PremiumCurrencyCode
               AND cur.Active = 1
        LEFT JOIN EDW_PREPROD.dbo.LOOKUP_GENIUS_CURRENCYRATES AS ex
            ON ex.CurrencyCode = 'SGD'
               AND ex.JoinMonth = d.exchange_rate_joinmonth COLLATE DATABASE_DEFAULT
    WHERE 1 = 1
          AND (ri.ric1 + ri.ric2) != 0.00
          AND ISNULL(ri.deleted_flag, 0) != 1
          AND ISNULL(cl.deleted_flag, 0) != 1
		  AND ISNULL(u.deleted_flag,0) != 1
          AND d.releas = 1
          AND ri.rico != 'RPQS10';

    SET @vn_rows_processed = @vn_rows_processed + ROWCOUNT_BIG();

    /* remove spaces if any in the codes */
    UPDATE	EDW_Staging..STG_TDS_Financials_premium
	SET		PolicySectionDetailCode = REPLACE(PolicySectionDetailCode, ' ', ''),
			Policy_code = REPLACE(policy_code, ' ', ''),
			RIPolicySectionDetailCode = REPLACE(RIPolicySectionDetailCode, ' ', '')
	WHERE	source_key = @source_key
	AND StatsSecSeq ='0'

	UPDATE STATISTICS EDW_Staging..STG_TDS_Financials_premium;

    --EMB risk class for policies incepted before 2016 will be mapped under C&E LOB--
    UPDATE	t
    SET		t.transaction_product_dept_code = 'CEAR'
    FROM	EDW_Staging.dbo.STG_TDS_Financials_premium t
			INNER JOIN EDW_Staging.dbo.STG_CBE_Policy_premium p ON p.source_key = t.source_key AND p.PolicyCode = t.policy_code
			INNER JOIN EDW_Staging.dbo.STG_CBE_SectionDetail_premium sd ON sd.source_key = p.source_key AND sd.PolicyCode = p.PolicyCode
																			AND t.PolicySectionDetailCode = sd.SectionDetailCode
	WHERE	t.source_key = @source_key
			AND p.PolicyInceptionDate < '2016-01-01'
			AND sd.LOBCode IN ( 'EMB_CENG', 'EMBR_CENG', 'EMBS_CENG' )
			AND StatsSecSeq ='0'

    /*earnings start and end date clean up*/

    UPDATE	A
    SET		A.EarningsStart = ISNULL(A.EarningsStart,B.PolicyInceptionDate),
			A.EarningsEnd = ISNULL(A.EarningsEnd, B.PolicyExpiryDate)
    FROM	EDW_Staging.dbo.STG_TDS_Financials_premium A
			INNER JOIN EDW_Staging..STG_CBE_Policy_premium B ON B.source_key = A.source_key AND a.policy_code = b.PolicyCode
    WHERE	(A.EarningsStart IS NULL or A.EarningsEnd IS NULL)
			AND a.source_key = @source_key
			AND StatsSecSeq ='0'

    UPDATE EDW_Staging..STG_TDS_Financials_premium
    SET TotalEarningDays = DATEDIFF(DAY, EarningsStart, EarningsEnd)
    WHERE source_key = @source_key
	AND StatsSecSeq ='0'

    --Update Earning EndDate for Cancelled Policies, whose End date is less than Start Date
    UPDATE A
    SET A.EarningsEnd = A.EarningsStart,
        A.TotalEarningDays = 0
    FROM EDW_Staging.dbo.STG_TDS_Financials_premium A
        INNER JOIN
        (
            SELECT PolicyCode
            FROM EDW_Staging..STG_CBE_Policy_premium
            WHERE PolicyStatusCode = 'CA'
        ) B
            ON A.policy_code = B.PolicyCode
    WHERE A.TotalEarningDays < 0
          AND source_key = @source_key
		  AND StatsSecSeq ='0'

    UPDATE EDW_Staging..STG_TDS_Financials_premium
    SET TotalEarningDays = -1
    WHERE TotalEarningDays = '*'
          AND source_key = @source_key
		 AND StatsSecSeq ='0'

    /*ICP update*/
    UPDATE stg
    SET ICP = CASE
                  WHEN TransactionInsurerCode IN ( 'AWLB' ) THEN
                      0.00 -- labuan
                  WHEN TransactionInsurerCode IN ( 'AWAS', 'AWLL', 'AWAL' ) THEN
                      0.00 -- hk
                  WHEN TransactionInsurerCode = 'AWSP' THEN -- singapore
                      CASE
                          WHEN CAST(p.PolicyInceptionDate AS DATETIME) >= '2015-04-01 00:00:00.000' THEN
                              0.85
                          ELSE
                              0.00
                      END
              END,
        ICPFlag = 'Gross'
    FROM EDW_Staging..STG_TDS_Financials_premium stg
        LEFT JOIN EDW_Staging..STG_CBE_Policy_premium p
            ON p.PolicyCode = stg.policy_code
    WHERE stg.source_key = @source_key
	AND StatsSecSeq ='0'

    /* applying audit number logic */
    UPDATE EDW_Staging..STG_TDS_Financials_premium
    SET AuditNumber = CAST(HASHBYTES(
                                        'MD5',
                                        CONCAT(
                                                  PolicySectionDetailCode,
                                                  RIPolicySectionDetailCode,
                                                  Participant_MajorParticipantCode,
                                                  CONVERT(VARCHAR(20), TransactionAmount),
                                                  RevenueCode,
                                                  TransactionRef2,
                                                  Time_EntryDate --Entry is the actual trndat in source
                                              --EarningsEnd
                                              )
                                    ) AS VARCHAR(32)),
        concatenated_audit_string = CAST(CONCAT(
                                                   PolicySectionDetailCode,
                                                   '_',
                                                   RIPolicySectionDetailCode,
                                                   '_',
                                                   Participant_MajorParticipantCode,
                                                   '_',
                                                   CONVERT(VARCHAR(20), TransactionAmount),
                                                   '_',
                                                   RevenueCode,
                                                   '_',
                                                   TransactionRef2,
                                                   '_',
                                                   Time_EntryDate --Entry is the actual trndat in source
                                               --EarningsEnd
                                               ) AS VARCHAR(500))
    WHERE source_key = @source_key
	AND StatsSecSeq ='0'


    --End of Code--	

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
