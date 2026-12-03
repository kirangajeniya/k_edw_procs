-- Database: EDW_Staging
-- Schema: dbo
-- Procedure: usp_load_STG_TDS_FINANCIALS_premium_HK


CREATE PROCEDURE dbo.usp_load_STG_TDS_FINANCIALS_premium_HK
AS ​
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
    DECLARE @GUID VARCHAR(50);
    SET @GUID = REPLACE(NEWID(), '-', '');
    SET @vn_error = 0;
    SET @vs_process_name = OBJECT_SCHEMA_NAME(@@PROCID) + '.'
        + OBJECT_NAME(@@PROCID);
    SET @vn_rows_processed = 0;
    SET @vdt_process_start_datetime = CURRENT_TIMESTAMP;

    BEGIN TRY 
        BEGIN TRANSACTION; 
		
		/*--Delta load - Number of days to stage--*/
        DECLARE @days_tostage INT;
        SELECT  @days_tostage = control_value_int
        FROM    EDW_PREPROD.edw2.build_control
        WHERE   control_name = 'premium_days_to_stage';

		--Create table to list the policy-rencnt master data and dates (of latest endorsement)--
        IF EXISTS ( SELECT  *
                    FROM    tempdb.dbo.sysobjects
                    WHERE   id = OBJECT_ID('tempdb.dbo.#current_endorsement') )
            DROP TABLE #current_endorsement;

        CREATE TABLE #current_endorsement
            (
              policy VARCHAR(64) NOT NULL ,
              rencnt INT NOT NULL ,
              endcnt INT ,
              agent VARCHAR(200) ,
              insref VARCHAR(200) ,
              ceded_percentage NUMERIC(17, 9) ,
              poltyp VARCHAR(10) ,
              inception_date DATE ,
              trndat DATE ,
              comdat DATE ,
              direct_flag VARCHAR(1)
            );

		--ALTER TABLE #current_endorsement ADD CONSTRAINT pk_clust PRIMARY KEY CLUSTERED(policy,rencnt);
		
        EXEC('ALTER TABLE #current_endorsement ADD CONSTRAINT pk_clust_@GUID  PRIMARY KEY CLUSTERED(policy,rencnt)');

        INSERT  INTO #current_endorsement
                SELECT  DISTINCT
                        a.policy ,
                        a.rencnt ,
                        a.endcnt ,
                        a.agent ,
                        a.insref ,
                        a.ceded_percentage ,
                        a.poltyp ,
                        CAST(CASE WHEN poltyp IN ( 'CCA', 'CCC', 'CCG', 'CCS' )
                                  THEN trndat
                                  ELSE comdat
                             END AS DATE) AS inception_date ,
                        a.trndat ,
                        a.comdat ,
                        a.direct_flag
                FROM    ( SELECT    p.policy ,
                                    p.rencnt ,
                                    p.endcnt ,
                                    RANK() OVER ( PARTITION BY p.policy,
                                                  p.rencnt ORDER BY p.endcnt DESC ) AS is_current ,
                                    CASE WHEN p.agent IS NULL
                                              OR p.agent = '' THEN '-9999'
                                         ELSE ( 'PHK' + p.agent )
                                    END AS agent ,
                                    CASE WHEN ISNULL(p.insref,'')='' AND ISNULL(p.name1,'')='' THEN '-9999' else
                                    'PHK' + LTRIM(RTRIM(p.insref)) + '_' + LTRIM(RTRIM(p.name1)) END AS insref ,
                                    p.co_per AS ceded_percentage ,
                                    p.curate AS siexch ,
									--inception date to derive Accounting dates--
                                    p.poltyp ,
                                    p.comdat AS comdat ,
                                    MIN(p.trndat) OVER ( PARTITION BY p.policy,
                                                         p.rencnt ) AS trndat ,
                                    ( CASE WHEN p.dir_ri = 1 THEN 1
                                           ELSE 0
                                      END ) AS direct_flag
                          FROM      AW_SRC.premium_hongkong.uwm100 p
                                    JOIN AW_SRC.premium_hongkong.xmm023 br ON br.branch = p.branch
                                                              AND dcntry = 'HK'
                          WHERE     1 = 1
                                    AND p.policy NOT IN (SELECT  policy FROM AW_SRC.premium_hongkong.excluded_policies) 
									AND ISNULL(p.deleted_flag, 0) != 1
									AND p.releas = 1
									AND --post acquisition--
									(dbo.IsNullOrBlank(p.comdat,p.trndat) >= '2015-04-01' OR 
									 p.trndat >= '2015-04-01' OR 
									 p.expdat >= '2015-04-01' OR 
									 EXISTS (SELECT 1 FROM AW_SRC.premium_hongkong.clm100 c 
									 WHERE c.entdat >= '2015-04-01' AND p.policy = c.policy AND c.rencnt = p.rencnt))
									 AND (p.trndat >= DATEADD(day,-@days_tostage, GETDATE()) OR p.reldat >= DATEADD(day,-@days_tostage, GETDATE()))
                        ) AS a
                WHERE   is_current = 1;
						
		
		DECLARE @max_available_rate_date VARCHAR(10); 
        SELECT  @max_available_rate_date = MAX(JoinMonth)
        FROM    EDW_PREPROD..LOOKUP_GENIUS_CURRENCYRATES;
		
		--Create table to list the policy-rencnt's endorsement specific Dates & Currency information --
        IF EXISTS ( SELECT  *
                    FROM    tempdb.dbo.sysobjects
                    WHERE   id = OBJECT_ID('tempdb.dbo.#current_endorsement_dates') )
            DROP TABLE #current_endorsement_dates;	
			
        WITH    d AS ( SELECT   sql_date ,
                                kalido_join_date ,
                                accounting_period_code
                       FROM     ETL.dbo.day
                     )
            SELECT  p.policy ,
                    p.rencnt ,
                    p.endcnt ,
					ISNULL(p.trndat,p.comdat) AS transaction_date ,
                    ISNULL(trn_d.kalido_join_date,com_d.kalido_join_date) AS trndat_formatted ,
                    CASE WHEN ISNULL(trn_d.accounting_period_code,com_d.accounting_period_code) > @max_available_rate_date
                         THEN @max_available_rate_date
                         ELSE ISNULL(trn_d.accounting_period_code,com_d.accounting_period_code)
                    END AS exchange_rate_joinmonth ,
                    LEFT(ISNULL(trn_d.kalido_join_date,com_d.kalido_join_date), 7) + 'D01' AS trndat_formatted_1stOM ,
                    com_d.kalido_join_date AS comdat_str ,
                    exp_d.kalido_join_date AS expdat_str ,
                    CASE WHEN p.poltyp IN ( 'CCA', 'CCC', 'CCG', 'CCS' )
                         THEN ISNULL(end_d.sql_date, trn_d.sql_date)
                         ELSE ISNULL(end_d.sql_date, com_d.sql_date)
                    END AS comdat_date ,
                    CASE WHEN p.poltyp IN ( 'CCA', 'CCC', 'CCG', 'CCS' )
                         THEN DATEADD(dd, 90,
                                      ISNULL(end_d.sql_date, trn_d.sql_date))
                         ELSE ISNULL(exp_d.sql_date,trn_d.sql_date)
                    END AS expdat_date ,
                    end_d.kalido_join_date AS enddat_str ,
                    ent_d.kalido_join_date AS entdat_str ,
                    end_d.sql_date AS enddat_date ,
                    ent_d.sql_date AS entdat_date ,
                    p.curbil ,
                    (CASE WHEN p.curbil = 'HKD' THEN 1 ELSE p.curate END) AS curate ,
                    CAST(NULL AS VARCHAR(6)) AS ri_curbil ,
                    (CASE WHEN p.curbil = 'HKD' THEN 1 ELSE p.curate END) AS ri_curate ,
                    0 AS ri_flag ,
                    CAST(NULL AS DATETIME) AS new_transaction_date ,
                    CAST(NULL AS VARCHAR(10)) AS new_accounting_period_code ,
					releas
            INTO    #current_endorsement_dates
            FROM    AW_SRC.premium_hongkong.uwm100 p
                    JOIN #current_endorsement ce ON ce.policy = p.policy
                                                    AND ce.rencnt = p.rencnt
                    JOIN AW_SRC.premium_hongkong.xmm023 br ON br.branch = p.branch
                                                              AND dcntry = 'HK'
                    LEFT JOIN d com_d ON CAST(p.comdat AS DATETIME2) = com_d.sql_date
                    LEFT JOIN d exp_d ON CAST(p.expdat AS DATETIME2) = exp_d.sql_date
                    LEFT JOIN d ent_d ON CAST(p.entdat AS DATETIME2) = ent_d.sql_date
                    LEFT JOIN d end_d ON CAST(p.enddat AS DATETIME2) = end_d.sql_date
                    LEFT JOIN d trn_d ON CAST(p.trndat AS DATETIME2) = trn_d.sql_date
            WHERE   p.policy NOT IN (SELECT  policy FROM    AW_SRC.premium_hongkong.excluded_policies )
					AND ISNULL(p.deleted_flag, 0) != 1
					AND p.releas = 1;
							
        CREATE INDEX temp ON #current_endorsement_dates (policy,rencnt,endcnt);
		
		--Update Earning EndDate for Cancellation endorsements--
		UPDATE #current_endorsement_dates
		SET expdat_date = comdat_date
		WHERE expdat_date < comdat_date;

		--update the ri policies in #current_endorsement_dates table for deriving the curate for ri policies --

        UPDATE  p
        SET     p.ri_curbil = r.curbil ,
                p.ri_flag = 1
        FROM    #current_endorsement_dates p
                INNER JOIN AW_SRC.premium_hongkong.uwm200 r ON r.policy = p.policy
                                                              AND r.rencnt = p.rencnt
                                                              AND r.endcnt = p.endcnt
		WHERE	ISNULL(r.deleted_flag, 0) != 1

		--95% ri policies have same curbil as direct policy, but few may have diff curbil --
		--get the curate for those using direct policy curate, based on bilcur and trndat --

        UPDATE  a
        SET     a.ri_curate = ref.curate
        FROM    #current_endorsement_dates a
                INNER JOIN ( SELECT curbil ,
                                    trndat_formatted_1stOM ,
                                    MIN(curate) AS curate
                             FROM   #current_endorsement_dates ref
                             WHERE  curbil IN (
                                    SELECT DISTINCT
                                            ri_curbil
                                    FROM    #current_endorsement_dates
                                    WHERE   ri_flag = 1
                                            AND curbil != ri_curbil )
                             GROUP BY curbil ,
                                    trndat_formatted_1stOM
                           ) ref ON ref.curbil = a.ri_curbil
                                    AND ref.trndat_formatted_1stOM = a.trndat_formatted_1stOM
        WHERE   a.ri_flag = 1
                AND a.curbil != a.ri_curbil;
		
		
		/*-------------------------------------------------------------------*/
		--Logic to handle/derive accounting dates for PRE & POST acquisition transactions--
		--for POST acquisition data--
        UPDATE  ced
        SET     ced.new_transaction_date = f.new_transaction_date ,
                ced.new_accounting_period_code = ap.kalido_join_date ,
                ced.comdat_str = com_d.kalido_join_date ,
                ced.expdat_str = exp_d.kalido_join_date
        FROM    #current_endorsement_dates ced
                INNER JOIN #current_endorsement ce ON ced.policy = ce.policy
                                                      AND ced.rencnt = ce.rencnt
                LEFT JOIN ETL.dbo.day com_d ON com_d.sql_date = ced.comdat_date
                LEFT JOIN ETL.dbo.day exp_d ON exp_d.sql_date = ced.expdat_date
                CROSS APPLY AW_STG.dbo.get_transaction_date(ced.transaction_date,
                                                            ce.inception_date) f -- function(transaction date, inception date)
                LEFT JOIN EDW_PREPROD.dbo.accounting_periods ap ON ap.accounting_period_key = f.accounting_period_key
        WHERE   ced.transaction_date >= '2015-04-01';

		--for PRE acquisition data (to be removed after 1st load or historical data load since it will not be applicable for delta loads)-- 

        UPDATE  ced
        SET     ced.new_transaction_date = d.sql_date ,
                ced.new_accounting_period_code = ap.kalido_join_date ,
                ced.comdat_str = com_d.kalido_join_date ,
                ced.expdat_str = exp_d.kalido_join_date
        FROM    #current_endorsement_dates ced
                LEFT JOIN ETL.dbo.day d ON d.sql_date = ced.transaction_date
                LEFT JOIN EDW_PREPROD.dbo.accounting_periods ap ON ap.accounting_period_key = d.premium_accounting_period_key
                LEFT JOIN ETL.dbo.day com_d ON com_d.sql_date = ced.comdat_date
                LEFT JOIN ETL.dbo.day exp_d ON exp_d.sql_date = ced.expdat_date
        WHERE   ced.transaction_date < '2015-04-01';
		/*-------------------------------------------------------------------*/
		
		
		--Create table to list the different riskgp,class,riskno,itemno associated for each policy-rencnt (irrespective of endorsement)--
        IF EXISTS ( SELECT  *
                    FROM    tempdb.dbo.sysobjects
                    WHERE   id = OBJECT_ID('tempdb.dbo.#current_itemno') )
            DROP TABLE #current_itemno;

        SELECT  DISTINCT
                policy ,
                rencnt ,
                riskgp ,
                class ,
                riskno ,
                itemno AS itemno ,
                RANK() OVER ( PARTITION BY policy, rencnt, riskgp, class,
                              riskno ORDER BY itemno ASC ) AS min_itemno
        INTO    #current_itemno
        FROM    ( SELECT    p.policy ,
                            p.rencnt ,
                            p.endcnt ,
                            bus_c.riskgp ,
                            bus_c.riskno ,
                            risk.itemno ,
                            bus_c.class ,
                            RANK() OVER ( PARTITION BY p.policy, p.rencnt,
                                          bus_c.riskgp, bus_c.class,
                                          bus_c.riskno ORDER BY p.endcnt DESC ) AS is_current
                  FROM      AW_SRC.premium_hongkong.uwm100 p
                            INNER JOIN #current_endorsement ce ON ce.policy = p.policy
                                                              AND ce.rencnt = p.rencnt
                            LEFT JOIN AW_SRC.premium_hongkong.uwm120 bus_c ON bus_c.policy = p.policy
                                                              AND bus_c.rencnt = p.rencnt
                                                              AND bus_c.endcnt = p.endcnt
                            LEFT JOIN AW_SRC.premium_hongkong.uwm130 risk ON risk.policy = bus_c.policy
                                                              AND risk.rencnt = bus_c.rencnt
                                                              AND risk.endcnt = bus_c.endcnt
                                                              AND risk.riskgp = bus_c.riskgp
                                                              AND risk.riskno = bus_c.riskno
                            LEFT JOIN DM_DataStandard.premium.CurrencyMap cy ON cy.PremiumCurrencyCode = bus_c.sicurr
                                                              AND cy.Active = 1
                            JOIN AW_SRC.premium_hongkong.xmm023 br ON br.branch = p.branch
                                                              AND dcntry = 'HK'
                  WHERE     p.policy NOT IN (
                            SELECT  policy
                            FROM    AW_SRC.premium_hongkong.excluded_policies )

				  AND ISNULL(p.deleted_flag, 0) != 1
				  AND ISNULL(bus_c.deleted_flag, 0) != 1
				  AND ISNULL(risk.deleted_flag, 0) != 1
				  AND p.releas = 1
                ) c
        WHERE   is_current = 1; 
		
        CREATE INDEX temp ON #current_itemno (policy,rencnt,riskgp,riskno);
		
				
		--Create table to calculate the rico percent split among the available rico for each policy-rencnt,use latest endorsement as reference--
        IF EXISTS ( SELECT  *
                    FROM    tempdb.dbo.sysobjects
                    WHERE   id = OBJECT_ID('tempdb.dbo.#rico_maxendorsement') )
            DROP TABLE #rico_maxendorsement;

        SELECT  m.policy ,
                m.rencnt ,
                m.rico ,
                m.ri_percent ,
                m.PolicyTypeCode ,
                ( CASE WHEN SUM(ri_percent) OVER ( PARTITION BY policy, rencnt,
                                                   PolicyTypeCode ) = 0 THEN 0
                       ELSE ri_percent
                            / SUM(ri_percent) OVER ( PARTITION BY policy,
                                                     rencnt, PolicyTypeCode )
                  END ) * 100 AS rico_percent_split
        INTO    #rico_maxendorsement
        FROM    ( SELECT	DISTINCT
                            ri.policy ,
                            ri.rencnt ,
                            ri.rico ,
                            CASE WHEN ri.csftq IN ( 'C', 'D', 'F', '' )
                                 THEN 'FNP'
                                 ELSE 'TTY'
                            END AS PolicyTypeCode ,
                            MAX(ri.risi_p) OVER ( PARTITION BY ri.policy,
                                               ri.rencnt, ri.endcnt, ri.rico ) AS ri_percent ,
                            RANK() OVER ( PARTITION BY ri.policy, ri.rencnt,
                                          ri.rico ORDER BY ri.endcnt DESC ) AS curr_endcnt
                  FROM      AW_SRC.premium_hongkong.uwd200 ri
                            INNER JOIN #current_endorsement_dates d ON d.policy = ri.policy
                                                              AND d.rencnt = ri.rencnt
															  AND d.endcnt = ri.endcnt

				  WHERE  ISNULL(ri.deleted_flag, 0) != 1
				         AND d.releas = 1
			 
                ) m
        WHERE   m.curr_endcnt = 1;
				
        CREATE INDEX temp ON #rico_maxendorsement (policy,rencnt,rico);

				
		-- Set Source Key --
        DECLARE @source_key TINYINT;
        SELECT  @source_key = source_key
        FROM    Insight.dbo.sources
        WHERE   source_name = 'PREMIUM HONG KONG';
        
        DELETE  EDW_Staging.dbo.STG_TDS_Financials_premium
        WHERE   source_key = @source_key; 
		
-------------------------------------------- Premium (Direct) --------------------------------------------
        INSERT  INTO EDW_Staging..STG_TDS_Financials_premium
                ( PolicyCoverageCode ,
                  PolicySectionDetailCode ,
                  RIPolicySectionDetailCode ,
                  RIPolicyCoverageCode ,
                  Time_ReportingDate ,
                  Time_AccountingDate ,
                  Time_TransactionDate ,
                  Time_EntryDate ,
                  Time_AccountedFromDate ,
                  Time_AccountedToDate ,
                  EarningsStart ,
                  EarningsEnd ,
                  Time_AccountingPeriod ,
                  Time_AdjustedAccountingPeriod ,
                  Participant_MajorParticipantCode ,
                  Participant_MinorParticipantCode ,
                  JournalTypeCode ,
                  Time_GeniusTransactionDate ,
                  RevenueCode ,
                  TransactionAmount ,
                  TransactionAmountUSD ,
                  ExchangeRate ,
                  OrigCurrencyCode ,
                  GrossRICode ,
                  PremiumFlag ,
                  AccumulationSequence ,
                  AuditNumber ,
                  OrigBrkrCode ,
                  TransactionBranchCode ,
                  TransactionBrokerCode ,
                  TransactionInsurerCode ,
                  TransactionAssuredCode ,
                  NarrativeGroupCode ,
                  TransDesc ,
                  TransactionRef1 ,
                  TransactionRef2 ,
                  LineOfBusinessCode ,
                  LineOfBusiness ,
                  CededPremiumPercentage ,
                  Participant_ShareOfWhole ,
                  StatsHeaderSeq ,
                  StatsSecSeq ,
                  StatsAmtSeq ,
                  StatsPostingSeq ,
                  ClosedAmtOrig ,
                  ClosedAmtAcct ,
                  TotAllocAmtOrig ,
                  TotAllocAmtUSD ,
                  TotUnallocAmtOrig ,
                  TotUnallocAmtUSD ,
                  SettXDiffUSD ,
                  WriteOffOrig ,
                  WriteOffUSD ,
                  WriteOffSett ,
                  TransactionTypeCode ,
                  ClaimsSectionCode ,
                  PayeeCode ,
                  policy_code ,
                  loaded_by_subquery ,
                  TransactionASLOB ,
                  source_key ,
                  reporting_currency_code_1 ,
                  reporting_currency_code_2 ,
				  reporting_currency_rate_1 ,
                  reporting_currency_rate_2 ,
                  transaction_product_dept_code
				)
                SELECT  LTRIM(RTRIM(p.policy)) + '_'
                        + CAST(p.rencnt AS VARCHAR(3)) + '_'
                        + ISNULL(CAST(cl.class AS VARCHAR(5)), '0') + '_'
                        + ISNULL(CAST(cl.riskgp AS VARCHAR(5)), 0) + '_'
                        + ISNULL(CAST(cl.riskno AS VARCHAR(5)), 0) + '_'
                        + ISNULL(CAST(item.itemno AS VARCHAR(5)), 0) AS PolicyCoverageCode ,
                        LTRIM(RTRIM(p.policy)) + '_'
                        + CAST(p.rencnt AS VARCHAR(3)) + '_'
                        + ISNULL(CAST(cl.class AS VARCHAR(5)), '0') + '_'
                        + ISNULL(CAST(cl.riskgp AS VARCHAR(5)), 0) + '_'
                        + ISNULL(CAST(cl.riskno AS VARCHAR(5)), 0) AS PolicySectionDetailCode ,
                        '-9999' AS RIPolicySectionDetailCode ,
                        '-9999' AS RIPolicyCoverageCode ,
                        d.trndat_formatted_1stOM AS Time_ReportingDate ,
                        d.trndat_formatted_1stOM AS Time_AccountingDate ,
                        d.new_transaction_date AS Time_TransactionDate ,
                        d.trndat_formatted AS Time_EntryDate ,
                        d.comdat_str AS Time_AccountedFromDate ,
                        d.expdat_str AS Time_AccountedToDate ,
                        d.comdat_date AS EarningsStart ,
                        d.expdat_date AS EarningsEnd ,
                        d.new_accounting_period_code AS Time_AccountingPeriod ,
                        LEFT(d.trndat_formatted_1stOM, 7) AS Time_AdjustedAccountingPeriod ,
                        '-9999' AS Participant_MajorParticipantCode ,
                        '-9999' AS Participant_MinorParticipantCode ,
                        '3' AS JournalTypeCode ,
                        d.trndat_formatted AS Time_GeniusTransactionDate ,
                        'PRM' AS RevenueCode ,
                        ( CASE WHEN p.direct_flag = 1
                               THEN ( cl.prem_r + cl.com2_r )
                               ELSE cl.prem_r
                          END ) AS TransactionAmount ,
                        CASE WHEN d.curbil = 'USD'
                             THEN ( CASE WHEN p.direct_flag = 1
                                         THEN ( cl.prem_r + cl.com2_r )
                                         ELSE cl.prem_r
                                    END )
                             ELSE ( CASE WHEN p.direct_flag = 1
                                         THEN ( cl.prem_r + cl.com2_r )
                                         ELSE cl.prem_r
                                    END ) * d.curate * ex.ExchangeRate
                        END AS TransactionAmountUSD ,
                        CASE WHEN d.curbil = 'USD' THEN 1.00
                             ELSE ex.ExchangeRate * d.curate
                        END AS ExchangeRate ,
                        cur.CurrencyCode AS OrigCurrencyCode ,
                        1 AS GrossRICode ,
                        'Y' AS PremiumFlag ,
                        1 AS AccumulationSequence ,
                        NULL AS AuditNumber ,
                        '-9999' AS OrigBrkrCode ,
                        'HNGKAST' AS TransactionBranchCode ,
                        p.agent AS TransactionBrokerCode ,
                        'AWAS' AS TransactionInsurerCode ,
                        p.insref AS TransactionAssuredCode ,
                        '-9999' AS NarrativeGroupCode ,
                        'Premium' AS TransDesc ,
                        cl.policy + '_' + CAST(cl.rencnt AS VARCHAR(3)) AS TransactionRef1 ,
                        CAST(cl.endcnt AS VARCHAR(3)) AS TransactionRef2 ,
                        ISNULL(lob.EDWSectionCode, '-9999') AS LineOfBusinessCode ,
                        ISNULL(lob.SectionName, '-9999') AS LineOfBusiness ,
                        0.00 AS CededPremiumPercentage ,
                        0.00 AS Participant_ShareOfWhole ,
                        0 AS StatsHeaderSeq ,
                        0 AS StatsSecSeq ,
                        0 AS StatsAmtSeq ,
                        0 AS StatsPostingSeq ,
                        0.00 AS ClosedAmtOrig ,
                        0.00 AS ClosedAmtAcct ,
						   ( CASE WHEN p.direct_flag = 1
                               THEN ( cl.prem_r + cl.com2_r )
                               ELSE cl.prem_r
                          END ) AS TotAllocAmtOrig ,
                        CASE WHEN d.curbil = 'USD'
                             THEN ( CASE WHEN p.direct_flag = 1
                                         THEN ( cl.prem_r + cl.com2_r )
                                         ELSE cl.prem_r
                                    END )
                             ELSE ( CASE WHEN p.direct_flag = 1
                                         THEN ( cl.prem_r + cl.com2_r )
                                         ELSE cl.prem_r
                                    END ) * d.curate * ex.ExchangeRate
                        END AS TotAllocAmtUSD ,
						0.00 AS TotUnallocAmtOrig ,
                        0.00 AS TotUnallocAmtUSD ,
                        0.00 AS SettXDiffUSD ,
                        0.00 AS WriteOffOrig ,
                        0.00 AS WriteOffUSD ,
                        0.00 AS WriteOffSett ,
                        'PRM' AS TransactionTypeCode ,
                        '-9999' AS ClaimsSectionCode ,
                        '-9999' AS PayeeCode ,
                        LTRIM(RTRIM(p.policy)) + '_'
                        + CAST(p.rencnt AS VARCHAR(3)) AS policy_code ,
                        1 AS loaded_by_subquery ,
                        '-9999' AS TransactionASLOB ,
                        @source_key ,
                        'HKD' AS reporting_currency_code_1 ,
                        NULL AS reporting_currency_code_2 ,
						(CASE WHEN d.curbil = 'HKD' THEN 1 ELSE d.curate END) AS reporting_currency_rate_1 ,
						NULL AS reporting_currency_rate_2 ,
                        lob.ProductDepartmentCode
                FROM    #current_endorsement p
                        JOIN AW_SRC.premium_hongkong.uwm120 cl ON cl.policy = p.policy
                                                              AND cl.rencnt = p.rencnt
                        LEFT JOIN #current_itemno item ON item.policy = cl.policy
                                                          AND item.rencnt = cl.rencnt
														  AND item.class = cl.class
                                                          --AND item.endcnt = cl.endcnt
                                                          AND item.riskgp = cl.riskgp
                                                          AND item.riskno = cl.riskno
                                                          AND item.min_itemno = 1
                        LEFT JOIN DM_DataStandard.premium.MAP_PREMIUM_LOB lob ON lob.SectionCode = cl.class AND lob.source_key = @source_key
                        LEFT JOIN #current_endorsement_dates d ON d.policy = cl.policy
                                                              AND d.rencnt = cl.rencnt
                                                              AND d.endcnt = cl.endcnt
                        LEFT JOIN DM_DataStandard.premium.CurrencyMap cur ON d.curbil = cur.PremiumCurrencyCode
                                                              AND cur.Active = 1
                        LEFT JOIN EDW_PREPROD.dbo.LOOKUP_GENIUS_CURRENCYRATES
                        AS ex ON ex.CurrencyCode = 'HKD'
                                 AND ex.JoinMonth = d.exchange_rate_joinmonth COLLATE DATABASE_DEFAULT
                WHERE   1 = 1
                        AND ( cl.prem_r != 0
                              OR ( p.direct_flag = 1
                                   AND cl.prem_r = 0
                                   AND cl.com2_r != 0
                                 )
                            )
						AND ISNULL(cl.deleted_flag, 0) != 1
						AND d.releas = 1;



        SET @vn_rows_processed = @vn_rows_processed + ROWCOUNT_BIG();

-------------------------------------------- Commission split COM1 (Direct) --------------------------------------------
        INSERT  INTO EDW_Staging..STG_TDS_Financials_premium
                ( PolicyCoverageCode ,
                  PolicySectionDetailCode ,
                  RIPolicySectionDetailCode ,
                  RIPolicyCoverageCode ,
                  Time_ReportingDate ,
                  Time_AccountingDate ,
                  Time_TransactionDate ,
                  Time_EntryDate ,
                  Time_AccountedFromDate ,
                  Time_AccountedToDate ,
                  EarningsStart ,
                  EarningsEnd ,
                  Time_AccountingPeriod ,
                  Time_AdjustedAccountingPeriod ,
                  Participant_MajorParticipantCode ,
                  Participant_MinorParticipantCode ,
                  JournalTypeCode ,
                  Time_GeniusTransactionDate ,
                  RevenueCode ,
                  TransactionAmount ,
                  TransactionAmountUSD ,
                  ExchangeRate ,
                  OrigCurrencyCode ,
                  GrossRICode ,
                  PremiumFlag ,
                  AccumulationSequence ,
                  AuditNumber ,
                  OrigBrkrCode ,
                  TransactionBranchCode ,
                  TransactionBrokerCode ,
                  TransactionInsurerCode ,
                  TransactionAssuredCode ,
                  NarrativeGroupCode ,
                  TransDesc ,
                  TransactionRef1 ,
                  TransactionRef2 ,
                  LineOfBusinessCode ,
                  LineOfBusiness ,
                  CededPremiumPercentage ,
                  Participant_ShareOfWhole ,
                  StatsHeaderSeq ,
                  StatsSecSeq ,
                  StatsAmtSeq ,
                  StatsPostingSeq ,
                  ClosedAmtOrig ,
                  ClosedAmtAcct ,
                  TotAllocAmtOrig ,
                  TotAllocAmtUSD ,
                  TotUnallocAmtOrig ,
                  TotUnallocAmtUSD ,
                  SettXDiffUSD ,
                  WriteOffOrig ,
                  WriteOffUSD ,
                  WriteOffSett ,
                  TransactionTypeCode ,
                  ClaimsSectionCode ,
                  PayeeCode ,
                  policy_code ,
                  loaded_by_subquery ,
                  TransactionASLOB ,
                  source_key ,
                  reporting_currency_code_1 ,
                  reporting_currency_code_2 ,
				  reporting_currency_rate_1 ,
                  reporting_currency_rate_2 ,
                  transaction_product_dept_code
				)
                SELECT  LTRIM(RTRIM(p.policy)) + '_'
                        + CAST(p.rencnt AS VARCHAR(3)) + '_'
                        + ISNULL(CAST(cl.class AS VARCHAR(5)), '0') + '_'
                        + ISNULL(CAST(cl.riskgp AS VARCHAR(5)), 0) + '_'
                        + ISNULL(CAST(cl.riskno AS VARCHAR(5)), 0) + '_'
                        + ISNULL(CAST(item.itemno AS VARCHAR(5)), 0) AS PolicyCoverageCode ,
                        LTRIM(RTRIM(p.policy)) + '_'
                        + CAST(p.rencnt AS VARCHAR(3)) + '_'
                        + ISNULL(CAST(cl.class AS VARCHAR(5)), '0') + '_'
                        + ISNULL(CAST(cl.riskgp AS VARCHAR(5)), 0) + '_'
                        + ISNULL(CAST(cl.riskno AS VARCHAR(5)), 0) AS PolicySectionDetailCode ,
                        '-9999' AS RIPolicySectionDetailCode ,
                        '-9999' AS RIPolicyCoverageCode ,
                        d.trndat_formatted_1stOM AS Time_ReportingDate ,
                        d.trndat_formatted_1stOM AS Time_AccountingDate ,
                        d.new_transaction_date AS Time_TransactionDate ,
                        d.trndat_formatted AS Time_EntryDate ,
                        d.comdat_str AS Time_AccountedFromDate ,
                        d.expdat_str AS Time_AccountedToDate ,
                        d.comdat_date AS EarningsStart ,
                        d.expdat_date AS EarningsEnd ,
                        d.new_accounting_period_code AS Time_AccountingPeriod ,
                        LEFT(d.trndat_formatted_1stOM, 7) AS Time_AdjustedAccountingPeriod ,
                        '-9999' AS Participant_MajorParticipantCode ,
                        '-9999' AS Participant_MinorParticipantCode ,
                        '3' AS JournalTypeCode ,
                        d.trndat_formatted AS Time_GeniusTransactionDate ,
                        'COM1' AS RevenueCode ,
                        cl.com1_r AS TransactionAmount ,
                        CASE WHEN d.curbil = 'USD' THEN cl.com1_r
                             ELSE cl.com1_r * d.curate * ex.ExchangeRate
                        END AS TransactionAmountUSD ,
                        CASE WHEN d.curbil = 'USD' THEN 1.00
                             ELSE ex.ExchangeRate * d.curate
                        END AS ExchangeRate ,
                        cur.CurrencyCode AS OrigCurrencyCode ,
                        1 AS GrossRICode ,
                        '-9999' AS PremiumFlag ,
                        2 AS AccumulationSequence ,
                        NULL AS AuditNumber ,
                        '-9999' AS OrigBrkrCode ,
                        'HNGKAST' AS TransactionBranchCode ,
                        p.agent AS TransactionBrokerCode ,
                        'AWAS' AS TransactionInsurerCode ,
                        p.insref AS TransactionAssuredCode ,
                        '-9999' AS NarrativeGroupCode ,
                        'Commission' AS TransDesc ,
                        cl.policy + '_' + CAST(cl.rencnt AS VARCHAR(3)) AS TransactionRef1 ,
                        CAST(cl.endcnt AS VARCHAR(3)) AS TransactionRef2 ,
                        ISNULL(lob.EDWSectionCode, '-9999') AS LineOfBusinessCode ,
                        ISNULL(lob.SectionName, '-9999') AS LineOfBusiness ,
                        0.00 AS CededPremiumPercentage ,
                        0.00 AS Participant_ShareOfWhole ,
                        0 AS StatsHeaderSeq ,
                        0 AS StatsSecSeq ,
                        0 AS StatsAmtSeq ,
                        0 AS StatsPostingSeq ,
                        0.00 AS ClosedAmtOrig ,
                        0.00 AS ClosedAmtAcct ,
                        cl.com1_r AS TotAllocAmtOrig ,
                        CASE WHEN d.curbil = 'USD' THEN ( cl.com1_r )
                             ELSE ( cl.com1_r ) * d.curate * ex.ExchangeRate
                        END AS TotAllocAmtUSD ,
                        0.00 AS TotUnallocAmtOrig ,
                        0.00 AS TotUnallocAmtUSD ,
                        0.00 AS SettXDiffUSD ,
                        0.00 AS WriteOffOrig ,
                        0.00 AS WriteOffUSD ,
                        0.00 AS WriteOffSett ,
                        'PRM' AS TransactionTypeCode ,
                        '-9999' AS ClaimsSectionCode ,
                        '-9999' AS PayeeCode ,
                        LTRIM(RTRIM(p.policy)) + '_'
                        + CAST(p.rencnt AS VARCHAR(3)) AS policy_code ,
                        2 AS loaded_by_subquery ,
                        '-9999' AS TransactionASLOB ,
                        @source_key ,
                        'HKD' AS reporting_currency_code_1 ,
                        NULL AS reporting_currency_code_2 ,
						(CASE WHEN d.curbil = 'HKD' THEN 1 ELSE d.curate END) AS reporting_currency_rate_1 ,
						NULL AS reporting_currency_rate_2 ,
                        lob.ProductDepartmentCode
                FROM    #current_endorsement p
                        JOIN AW_SRC.premium_hongkong.uwm120 cl ON cl.policy = p.policy
                                                              AND cl.rencnt = p.rencnt
                        LEFT JOIN #current_itemno item ON item.policy = cl.policy
                                                          AND item.rencnt = cl.rencnt
														  AND item.class = cl.class
                                                          --AND item.endcnt = cl.endcnt
                                                          AND item.riskgp = cl.riskgp
                                                          AND item.riskno = cl.riskno
                                                          AND item.min_itemno = 1
                        LEFT JOIN DM_DataStandard.premium.MAP_PREMIUM_LOB lob ON lob.SectionCode = cl.class AND lob.source_key = @source_key
                        LEFT JOIN #current_endorsement_dates d ON d.policy = cl.policy
                                                              AND d.rencnt = cl.rencnt
                                                              AND d.endcnt = cl.endcnt
                        LEFT JOIN DM_DataStandard.premium.CurrencyMap cur ON d.curbil = cur.PremiumCurrencyCode
                                                              AND cur.Active = 1
                        LEFT JOIN EDW_PREPROD.dbo.LOOKUP_GENIUS_CURRENCYRATES
                        AS ex ON ex.CurrencyCode = 'HKD'
                                 AND ex.JoinMonth = d.exchange_rate_joinmonth COLLATE DATABASE_DEFAULT
                WHERE   1 = 1
                        AND cl.com1_r != 0.00
					    AND ISNULL(cl.deleted_flag, 0) != 1	
						AND d.releas = 1;
						  
        SET @vn_rows_processed = @vn_rows_processed + ROWCOUNT_BIG();

-------------------------------------------- Commission split COM2 (Direct) --------------------------------------------
        INSERT  INTO EDW_Staging..STG_TDS_Financials_premium
                ( PolicyCoverageCode ,
                  PolicySectionDetailCode ,
                  RIPolicySectionDetailCode ,
                  RIPolicyCoverageCode ,
                  Time_ReportingDate ,
                  Time_AccountingDate ,
                  Time_TransactionDate ,
                  Time_EntryDate ,
                  Time_AccountedFromDate ,
                  Time_AccountedToDate ,
                  EarningsStart ,
                  EarningsEnd ,
                  Time_AccountingPeriod ,
                  Time_AdjustedAccountingPeriod ,
                  Participant_MajorParticipantCode ,
                  Participant_MinorParticipantCode ,
                  JournalTypeCode ,
                  Time_GeniusTransactionDate ,
                  RevenueCode ,
                  TransactionAmount ,
                  TransactionAmountUSD ,
                  ExchangeRate ,
                  OrigCurrencyCode ,
                  GrossRICode ,
                  PremiumFlag ,
                  AccumulationSequence ,
                  AuditNumber ,
                  OrigBrkrCode ,
                  TransactionBranchCode ,
                  TransactionBrokerCode ,
                  TransactionInsurerCode ,
                  TransactionAssuredCode ,
                  NarrativeGroupCode ,
                  TransDesc ,
                  TransactionRef1 ,
                  TransactionRef2 ,
                  LineOfBusinessCode ,
                  LineOfBusiness ,
                  CededPremiumPercentage ,
                  Participant_ShareOfWhole ,
                  StatsHeaderSeq ,
                  StatsSecSeq ,
                  StatsAmtSeq ,
                  StatsPostingSeq ,
                  ClosedAmtOrig ,
                  ClosedAmtAcct ,
                  TotAllocAmtOrig ,
                  TotAllocAmtUSD ,
                  TotUnallocAmtOrig ,
                  TotUnallocAmtUSD ,
                  SettXDiffUSD ,
                  WriteOffOrig ,
                  WriteOffUSD ,
                  WriteOffSett ,
                  TransactionTypeCode ,
                  ClaimsSectionCode ,
                  PayeeCode ,
                  policy_code ,
                  loaded_by_subquery ,
                  TransactionASLOB ,
                  source_key ,
                  reporting_currency_code_1 ,
                  reporting_currency_code_2 ,
				  reporting_currency_rate_1 ,
                  reporting_currency_rate_2 ,
                  transaction_product_dept_code
				)
                SELECT  LTRIM(RTRIM(p.policy)) + '_'
                        + CAST(p.rencnt AS VARCHAR(3)) + '_'
                        + ISNULL(CAST(cl.class AS VARCHAR(5)), '0') + '_'
                        + ISNULL(CAST(cl.riskgp AS VARCHAR(5)), 0) + '_'
                        + ISNULL(CAST(cl.riskno AS VARCHAR(5)), 0) + '_'
                        + ISNULL(CAST(item.itemno AS VARCHAR(5)), 0) AS PolicyCoverageCode ,
                        LTRIM(RTRIM(p.policy)) + '_'
                        + CAST(p.rencnt AS VARCHAR(3)) + '_'
                        + ISNULL(CAST(cl.class AS VARCHAR(5)), '0') + '_'
                        + ISNULL(CAST(cl.riskgp AS VARCHAR(5)), 0) + '_'
                        + ISNULL(CAST(cl.riskno AS VARCHAR(5)), 0) AS PolicySectionDetailCode ,
                        '-9999' AS RIPolicySectionDetailCode ,
                        '-9999' AS RIPolicyCoverageCode ,
                        d.trndat_formatted_1stOM AS Time_ReportingDate ,
                        d.trndat_formatted_1stOM AS Time_AccountingDate ,
                        d.new_transaction_date AS Time_TransactionDate ,
                        d.trndat_formatted AS Time_EntryDate ,
                        d.comdat_str AS Time_AccountedFromDate ,
                        d.expdat_str AS Time_AccountedToDate ,
                        d.comdat_date AS EarningsStart ,
                        d.expdat_date AS EarningsEnd ,
                        d.new_accounting_period_code AS Time_AccountingPeriod ,
                        LEFT(d.trndat_formatted_1stOM, 7) AS Time_AdjustedAccountingPeriod ,
                        '-9999' AS Participant_MajorParticipantCode ,
                        '-9999' AS Participant_MinorParticipantCode ,
                        '3' AS JournalTypeCode ,
                        d.trndat_formatted AS Time_GeniusTransactionDate ,
                        'COM2' AS RevenueCode ,
                        ( CASE WHEN p.direct_flag = 1 THEN 0
                               ELSE cl.com2_r
                          END ) AS TransactionAmount ,
                        CASE WHEN d.curbil = 'USD'
                             THEN ( CASE WHEN p.direct_flag = 1 THEN 0
                                         ELSE cl.com2_r
                                    END )
                             ELSE ( CASE WHEN p.direct_flag = 1 THEN 0
                                         ELSE cl.com2_r
                                    END ) * d.curate * ex.ExchangeRate
                        END AS TransactionAmountUSD ,
                        CASE WHEN d.curbil = 'USD' THEN 1.00
                             ELSE ex.ExchangeRate * d.curate
                        END AS ExchangeRate ,
                        cur.CurrencyCode AS OrigCurrencyCode ,
                        1 AS GrossRICode ,
                        '-9999' AS PremiumFlag ,
                        2 AS AccumulationSequence ,
                        NULL AS AuditNumber ,
                        '-9999' AS OrigBrkrCode ,
                        'HNGKAST' AS TransactionBranchCode ,
                        p.agent AS TransactionBrokerCode ,
                        'AWAS' AS TransactionInsurerCode ,
                        p.insref AS TransactionAssuredCode ,
                        '-9999' AS NarrativeGroupCode ,
                        'Commission' AS TransDesc ,
                        cl.policy + '_' + CAST(cl.rencnt AS VARCHAR(3)) AS TransactionRef1 ,
                        CAST(cl.endcnt AS VARCHAR(3)) AS TransactionRef2 ,
                        ISNULL(lob.EDWSectionCode, '-9999') AS LineOfBusinessCode ,
                        ISNULL(lob.SectionName, '-9999') AS LineOfBusiness ,
                        0.00 AS CededPremiumPercentage ,
                        0.00 AS Participant_ShareOfWhole ,
                        0 AS StatsHeaderSeq ,
                        0 AS StatsSecSeq ,
                        0 AS StatsAmtSeq ,
                        0 AS StatsPostingSeq ,
                        0.00 AS ClosedAmtOrig ,
                        0.00 AS ClosedAmtAcct ,
                        ( CASE WHEN p.direct_flag = 1 THEN 0
                               ELSE cl.com2_r
                          END ) AS TotAllocAmtOrig ,
                        CASE WHEN d.curbil = 'USD'
                             THEN ( CASE WHEN p.direct_flag = 1 THEN 0
                                         ELSE cl.com2_r
                                    END )
                             ELSE ( CASE WHEN p.direct_flag = 1 THEN 0
                                         ELSE cl.com2_r
                                    END ) * d.curate * ex.ExchangeRate
                        END AS TotAllocAmtUSD ,
                        0.00 AS TotUnallocAmtOrig ,
                        0.00 AS TotUnallocAmtUSD ,
                        0.00 AS SettXDiffUSD ,
                        0.00 AS WriteOffOrig ,
                        0.00 AS WriteOffUSD ,
                        0.00 AS WriteOffSett ,
                        'PRM' AS TransactionTypeCode ,
                        '-9999' AS ClaimsSectionCode ,
                        '-9999' AS PayeeCode ,
                        LTRIM(RTRIM(p.policy)) + '_'
                        + CAST(p.rencnt AS VARCHAR(3)) AS policy_code ,
                        2 AS loaded_by_subquery ,
                        '-9999' AS TransactionASLOB ,
                        @source_key ,
                        'HKD' AS reporting_currency_code_1 ,
                        NULL AS reporting_currency_code_2 ,
						(CASE WHEN d.curbil = 'HKD' THEN 1 ELSE d.curate END) AS reporting_currency_rate_1 ,
						NULL AS reporting_currency_rate_2 ,
                        lob.ProductDepartmentCode
                FROM    #current_endorsement p
                        JOIN AW_SRC.premium_hongkong.uwm120 cl ON cl.policy = p.policy
                                                              AND cl.rencnt = p.rencnt
                        LEFT JOIN #current_itemno item ON item.policy = cl.policy
                                                          AND item.rencnt = cl.rencnt
														  AND item.class = cl.class
														  --AND item.endcnt = cl.endcnt
                                                          AND item.riskgp = cl.riskgp
                                                          AND item.riskno = cl.riskno
                                                          AND item.min_itemno = 1
                        LEFT JOIN DM_DataStandard.premium.MAP_PREMIUM_LOB lob ON lob.SectionCode = cl.class AND lob.source_key = @source_key
                        LEFT JOIN #current_endorsement_dates d ON d.policy = cl.policy
                                                              AND d.rencnt = cl.rencnt
                                                              AND d.endcnt = cl.endcnt
                        LEFT JOIN DM_DataStandard.premium.CurrencyMap cur ON d.curbil = cur.PremiumCurrencyCode
                                                              AND cur.Active = 1
                        LEFT JOIN EDW_PREPROD.dbo.LOOKUP_GENIUS_CURRENCYRATES
                        AS ex ON ex.CurrencyCode = 'HKD'
                                 AND ex.JoinMonth = d.exchange_rate_joinmonth COLLATE DATABASE_DEFAULT
                WHERE   1 = 1
                        AND ( p.direct_flag != 1
                              AND cl.com2_r != 0
                            )
						AND ISNULL(cl.deleted_flag, 0) != 1
						AND d.releas = 1;
							
        SET @vn_rows_processed = @vn_rows_processed + ROWCOUNT_BIG();

-------------------------------------------- Commission split COM3 (Direct) --------------------------------------------
        INSERT  INTO EDW_Staging..STG_TDS_Financials_premium
                ( PolicyCoverageCode ,
                  PolicySectionDetailCode ,
                  RIPolicySectionDetailCode ,
                  RIPolicyCoverageCode ,
                  Time_ReportingDate ,
                  Time_AccountingDate ,
                  Time_TransactionDate ,
                  Time_EntryDate ,
                  Time_AccountedFromDate ,
                  Time_AccountedToDate ,
                  EarningsStart ,
                  EarningsEnd ,
                  Time_AccountingPeriod ,
                  Time_AdjustedAccountingPeriod ,
                  Participant_MajorParticipantCode ,
                  Participant_MinorParticipantCode ,
                  JournalTypeCode ,
                  Time_GeniusTransactionDate ,
                  RevenueCode ,
                  TransactionAmount ,
                  TransactionAmountUSD ,
                  ExchangeRate ,
                  OrigCurrencyCode ,
                  GrossRICode ,
                  PremiumFlag ,
                  AccumulationSequence ,
                  AuditNumber ,
                  OrigBrkrCode ,
                  TransactionBranchCode ,
                  TransactionBrokerCode ,
                  TransactionInsurerCode ,
                  TransactionAssuredCode ,
                  NarrativeGroupCode ,
                  TransDesc ,
                  TransactionRef1 ,
                  TransactionRef2 ,
                  LineOfBusinessCode ,
                  LineOfBusiness ,
                  CededPremiumPercentage ,
                  Participant_ShareOfWhole ,
                  StatsHeaderSeq ,
                  StatsSecSeq ,
                  StatsAmtSeq ,
                  StatsPostingSeq ,
                  ClosedAmtOrig ,
                  ClosedAmtAcct ,
                  TotAllocAmtOrig ,
                  TotAllocAmtUSD ,
                  TotUnallocAmtOrig ,
                  TotUnallocAmtUSD ,
                  SettXDiffUSD ,
                  WriteOffOrig ,
                  WriteOffUSD ,
                  WriteOffSett ,
                  TransactionTypeCode ,
                  ClaimsSectionCode ,
                  PayeeCode ,
                  policy_code ,
                  loaded_by_subquery ,
                  TransactionASLOB ,
                  source_key ,
                  reporting_currency_code_1 ,
                  reporting_currency_code_2 ,
				  reporting_currency_rate_1 ,
                  reporting_currency_rate_2 ,
                  transaction_product_dept_code
				)
                SELECT  LTRIM(RTRIM(p.policy)) + '_'
                        + CAST(p.rencnt AS VARCHAR(3)) + '_'
                        + ISNULL(CAST(cl.class AS VARCHAR(5)), '0') + '_'
                        + ISNULL(CAST(cl.riskgp AS VARCHAR(5)), 0) + '_'
                        + ISNULL(CAST(cl.riskno AS VARCHAR(5)), 0) + '_'
                        + ISNULL(CAST(item.itemno AS VARCHAR(5)), 0) AS PolicyCoverageCode ,
                        LTRIM(RTRIM(p.policy)) + '_'
                        + CAST(p.rencnt AS VARCHAR(3)) + '_'
                        + ISNULL(CAST(cl.class AS VARCHAR(5)), '0') + '_'
                        + ISNULL(CAST(cl.riskgp AS VARCHAR(5)), 0) + '_'
                        + ISNULL(CAST(cl.riskno AS VARCHAR(5)), 0) AS PolicySectionDetailCode ,
                        '-9999' AS RIPolicySectionDetailCode ,
                        '-9999' AS RIPolicyCoverageCode ,
                        d.trndat_formatted_1stOM AS Time_ReportingDate ,
                        d.trndat_formatted_1stOM AS Time_AccountingDate ,
                        d.new_transaction_date AS Time_TransactionDate ,
                        d.trndat_formatted AS Time_EntryDate ,
                        d.comdat_str AS Time_AccountedFromDate ,
                        d.expdat_str AS Time_AccountedToDate ,
                        d.comdat_date AS EarningsStart ,
                        d.expdat_date AS EarningsEnd ,
                        d.new_accounting_period_code AS Time_AccountingPeriod ,
                        LEFT(d.trndat_formatted_1stOM, 7) AS Time_AdjustedAccountingPeriod ,
                        '-9999' AS Participant_MajorParticipantCode ,
                        '-9999' AS Participant_MinorParticipantCode ,
                        '3' AS JournalTypeCode ,
                        d.trndat_formatted AS Time_GeniusTransactionDate ,
                        'COM3' AS RevenueCode ,
                        cl.com3_r AS TransactionAmount ,
                        CASE WHEN d.curbil = 'USD' THEN cl.com3_r
                             ELSE cl.com3_r * d.curate * ex.ExchangeRate
                        END AS TransactionAmountUSD ,
                        CASE WHEN d.curbil = 'USD' THEN 1.00
                             ELSE ex.ExchangeRate * d.curate
                        END AS ExchangeRate ,
                        cur.CurrencyCode AS OrigCurrencyCode ,
                        1 AS GrossRICode ,
                        '-9999' AS PremiumFlag ,
                        2 AS AccumulationSequence ,
                        NULL AS AuditNumber ,
                        '-9999' AS OrigBrkrCode ,
                        'HNGKAST' AS TransactionBranchCode ,
                        p.agent AS TransactionBrokerCode ,
                        'AWAS' AS TransactionInsurerCode ,
                        p.insref AS TransactionAssuredCode ,
                        '-9999' AS NarrativeGroupCode ,
                        'Commission' AS TransDesc ,
                        cl.policy + '_' + CAST(cl.rencnt AS VARCHAR(3)) AS TransactionRef1 ,
                        CAST(cl.endcnt AS VARCHAR(3)) AS TransactionRef2 ,
                        ISNULL(lob.EDWSectionCode, '-9999') AS LineOfBusinessCode ,
                        ISNULL(lob.SectionName, '-9999') AS LineOfBusiness ,
                        0.00 AS CededPremiumPercentage ,
                        0.00 AS Participant_ShareOfWhole ,
                        0 AS StatsHeaderSeq ,
                        0 AS StatsSecSeq ,
                        0 AS StatsAmtSeq ,
                        0 AS StatsPostingSeq ,
                        0.00 AS ClosedAmtOrig ,
                        0.00 AS ClosedAmtAcct ,
                        cl.com3_r AS TotAllocAmtOrig ,
                        CASE WHEN d.curbil = 'USD' THEN ( cl.com3_r )
                             ELSE ( cl.com3_r ) * d.curate * ex.ExchangeRate
                        END AS TotAllocAmtUSD ,
                        0.00 AS TotUnallocAmtOrig ,
                        0.00 AS TotUnallocAmtUSD ,
                        0.00 AS SettXDiffUSD ,
                        0.00 AS WriteOffOrig ,
                        0.00 AS WriteOffUSD ,
                        0.00 AS WriteOffSett ,
                        'PRM' AS TransactionTypeCode ,
                        '-9999' AS ClaimsSectionCode ,
                        '-9999' AS PayeeCode ,
                        LTRIM(RTRIM(p.policy)) + '_'
                        + CAST(p.rencnt AS VARCHAR(3)) AS policy_code ,
                        2 AS loaded_by_subquery ,
                        '-9999' AS TransactionASLOB ,
                        @source_key ,
                        'HKD' AS reporting_currency_code_1 ,
                        NULL AS reporting_currency_code_2 ,
						(CASE WHEN d.curbil = 'HKD' THEN 1 ELSE d.curate END) AS reporting_currency_rate_1 ,
						NULL AS reporting_currency_rate_2 ,
                        lob.ProductDepartmentCode
                FROM    #current_endorsement p
                        JOIN AW_SRC.premium_hongkong.uwm120 cl ON cl.policy = p.policy
                                                              AND cl.rencnt = p.rencnt
                        LEFT JOIN #current_itemno item ON item.policy = cl.policy
                                                          AND item.rencnt = cl.rencnt
														  AND item.class = cl.class
                                                          --AND item.endcnt = cl.endcnt
                                                          AND item.riskgp = cl.riskgp
                                                          AND item.riskno = cl.riskno
                                                          AND item.min_itemno = 1
                        LEFT JOIN DM_DataStandard.premium.MAP_PREMIUM_LOB lob ON lob.SectionCode = cl.class AND lob.source_key = @source_key
                        LEFT JOIN #current_endorsement_dates d ON d.policy = cl.policy
                                                              AND d.rencnt = cl.rencnt
                                                              AND d.endcnt = cl.endcnt
                        LEFT JOIN DM_DataStandard.premium.CurrencyMap cur ON d.curbil = cur.PremiumCurrencyCode
                                                              AND cur.Active = 1
                        LEFT JOIN EDW_PREPROD.dbo.LOOKUP_GENIUS_CURRENCYRATES
                        AS ex ON ex.CurrencyCode = 'HKD'
                                 AND ex.JoinMonth = d.exchange_rate_joinmonth COLLATE DATABASE_DEFAULT
                WHERE   1 = 1
                        AND cl.com3_r != 0.00
						AND ISNULL(cl.deleted_flag, 0) != 1
						AND d.releas = 1;
						  
        SET @vn_rows_processed = @vn_rows_processed + ROWCOUNT_BIG();

-------------------------------------------- Commission split COM4 (Direct) --------------------------------------------
        INSERT  INTO EDW_Staging..STG_TDS_Financials_premium
                ( PolicyCoverageCode ,
                  PolicySectionDetailCode ,
                  RIPolicySectionDetailCode ,
                  RIPolicyCoverageCode ,
                  Time_ReportingDate ,
                  Time_AccountingDate ,
                  Time_TransactionDate ,
                  Time_EntryDate ,
                  Time_AccountedFromDate ,
                  Time_AccountedToDate ,
                  EarningsStart ,
                  EarningsEnd ,
                  Time_AccountingPeriod ,
                  Time_AdjustedAccountingPeriod ,
                  Participant_MajorParticipantCode ,
                  Participant_MinorParticipantCode ,
                  JournalTypeCode ,
                  Time_GeniusTransactionDate ,
                  RevenueCode ,
                  TransactionAmount ,
                  TransactionAmountUSD ,
                  ExchangeRate ,
                  OrigCurrencyCode ,
                  GrossRICode ,
                  PremiumFlag ,
                  AccumulationSequence ,
                  AuditNumber ,
                  OrigBrkrCode ,
                  TransactionBranchCode ,
                  TransactionBrokerCode ,
                  TransactionInsurerCode ,
                  TransactionAssuredCode ,
                  NarrativeGroupCode ,
                  TransDesc ,
                  TransactionRef1 ,
                  TransactionRef2 ,
                  LineOfBusinessCode ,
                  LineOfBusiness ,
                  CededPremiumPercentage ,
                  Participant_ShareOfWhole ,
                  StatsHeaderSeq ,
                  StatsSecSeq ,
                  StatsAmtSeq ,
                  StatsPostingSeq ,
                  ClosedAmtOrig ,
                  ClosedAmtAcct ,
                  TotAllocAmtOrig ,
                  TotAllocAmtUSD ,
                  TotUnallocAmtOrig ,
                  TotUnallocAmtUSD ,
                  SettXDiffUSD ,
                  WriteOffOrig ,
                  WriteOffUSD ,
                  WriteOffSett ,
                  TransactionTypeCode ,
                  ClaimsSectionCode ,
                  PayeeCode ,
                  policy_code ,
                  loaded_by_subquery ,
                  TransactionASLOB ,
                  source_key ,
                  reporting_currency_code_1 ,
                  reporting_currency_code_2 ,
				  reporting_currency_rate_1 ,
                  reporting_currency_rate_2 ,
                  transaction_product_dept_code
				)
                SELECT  LTRIM(RTRIM(p.policy)) + '_'
                        + CAST(p.rencnt AS VARCHAR(3)) + '_'
                        + ISNULL(CAST(cl.class AS VARCHAR(5)), '0') + '_'
                        + ISNULL(CAST(cl.riskgp AS VARCHAR(5)), 0) + '_'
                        + ISNULL(CAST(cl.riskno AS VARCHAR(5)), 0) + '_'
                        + ISNULL(CAST(item.itemno AS VARCHAR(5)), 0) AS PolicyCoverageCode ,
                        LTRIM(RTRIM(p.policy)) + '_'
                        + CAST(p.rencnt AS VARCHAR(3)) + '_'
                        + ISNULL(CAST(cl.class AS VARCHAR(5)), '0') + '_'
                        + ISNULL(CAST(cl.riskgp AS VARCHAR(5)), 0) + '_'
                        + ISNULL(CAST(cl.riskno AS VARCHAR(5)), 0) AS PolicySectionDetailCode ,
                        '-9999' AS RIPolicySectionDetailCode ,
                        '-9999' AS RIPolicyCoverageCode ,
                        d.trndat_formatted_1stOM AS Time_ReportingDate ,
                        d.trndat_formatted_1stOM AS Time_AccountingDate ,
                        d.new_transaction_date AS Time_TransactionDate ,
                        d.trndat_formatted AS Time_EntryDate ,
                        d.comdat_str AS Time_AccountedFromDate ,
                        d.expdat_str AS Time_AccountedToDate ,
                        d.comdat_date AS EarningsStart ,
                        d.expdat_date AS EarningsEnd ,
                        d.new_accounting_period_code AS Time_AccountingPeriod ,
                        LEFT(d.trndat_formatted_1stOM, 7) AS Time_AdjustedAccountingPeriod ,
                        '-9999' AS Participant_MajorParticipantCode ,
                        '-9999' AS Participant_MinorParticipantCode ,
                        '3' AS JournalTypeCode ,
                        d.trndat_formatted AS Time_GeniusTransactionDate ,
                        'COM4' AS RevenueCode ,
                        cl.com4_r AS TransactionAmount ,
                        CASE WHEN d.curbil = 'USD' THEN cl.com4_r
                             ELSE cl.com4_r * d.curate * ex.ExchangeRate
                        END AS TransactionAmountUSD ,
                        CASE WHEN d.curbil = 'USD' THEN 1.00
                             ELSE ex.ExchangeRate * d.curate
                        END AS ExchangeRate ,
                        cur.CurrencyCode AS OrigCurrencyCode ,
                        1 AS GrossRICode ,
                        '-9999' AS PremiumFlag ,
                        2 AS AccumulationSequence ,
                        NULL AS AuditNumber ,
                        '-9999' AS OrigBrkrCode ,
                        'HNGKAST' AS TransactionBranchCode ,
                        p.agent AS TransactionBrokerCode ,
                        'AWAS' AS TransactionInsurerCode ,
                        p.insref AS TransactionAssuredCode ,
                        '-9999' AS NarrativeGroupCode ,
                        'Commission' AS TransDesc ,
                        cl.policy + '_' + CAST(cl.rencnt AS VARCHAR(3)) AS TransactionRef1 ,
                        CAST(cl.endcnt AS VARCHAR(3)) AS TransactionRef2 ,
                        ISNULL(lob.EDWSectionCode, '-9999') AS LineOfBusinessCode ,
                        ISNULL(lob.SectionName, '-9999') AS LineOfBusiness ,
                        0.00 AS CededPremiumPercentage ,
                        0.00 AS Participant_ShareOfWhole ,
                        0 AS StatsHeaderSeq ,
                        0 AS StatsSecSeq ,
                        0 AS StatsAmtSeq ,
                        0 AS StatsPostingSeq ,
                        0.00 AS ClosedAmtOrig ,
                        0.00 AS ClosedAmtAcct ,
                        cl.com4_r AS TotAllocAmtOrig ,
                        CASE WHEN d.curbil = 'USD' THEN ( cl.com4_r )
                             ELSE ( cl.com4_r ) * d.curate * ex.ExchangeRate
                        END AS TotAllocAmtUSD ,
                        0.00 AS TotUnallocAmtOrig ,
                        0.00 AS TotUnallocAmtUSD ,
                        0.00 AS SettXDiffUSD ,
                        0.00 AS WriteOffOrig ,
                        0.00 AS WriteOffUSD ,
                        0.00 AS WriteOffSett ,
                        'PRM' AS TransactionTypeCode ,
                        '-9999' AS ClaimsSectionCode ,
                        '-9999' AS PayeeCode ,
                        LTRIM(RTRIM(p.policy)) + '_'
                        + CAST(p.rencnt AS VARCHAR(3)) AS policy_code ,
                        2 AS loaded_by_subquery ,
                        '-9999' AS TransactionASLOB ,
                        @source_key ,
                        'HKD' AS reporting_currency_code_1 ,
                        NULL AS reporting_currency_code_2 ,
						(CASE WHEN d.curbil = 'HKD' THEN 1 ELSE d.curate END) AS reporting_currency_rate_1 ,
						NULL AS reporting_currency_rate_2 ,
                        lob.ProductDepartmentCode
                FROM    #current_endorsement p
                        JOIN AW_SRC.premium_hongkong.uwm120 cl ON cl.policy = p.policy
                                                              AND cl.rencnt = p.rencnt
                        LEFT JOIN #current_itemno item ON item.policy = cl.policy
                                                          AND item.rencnt = cl.rencnt
														  AND item.class = cl.class
                                                          --AND item.endcnt = cl.endcnt
                                                          AND item.riskgp = cl.riskgp
                                                          AND item.riskno = cl.riskno
                                                          AND item.min_itemno = 1
                        LEFT JOIN DM_DataStandard.premium.MAP_PREMIUM_LOB lob ON lob.SectionCode = cl.class AND lob.source_key = @source_key
                        LEFT JOIN #current_endorsement_dates d ON d.policy = cl.policy
                                                              AND d.rencnt = cl.rencnt
                                                              AND d.endcnt = cl.endcnt
                        LEFT JOIN DM_DataStandard.premium.CurrencyMap cur ON d.curbil = cur.PremiumCurrencyCode
                                                              AND cur.Active = 1
                        LEFT JOIN EDW_PREPROD.dbo.LOOKUP_GENIUS_CURRENCYRATES
                        AS ex ON ex.CurrencyCode = 'HKD'
                                 AND ex.JoinMonth = d.exchange_rate_joinmonth COLLATE DATABASE_DEFAULT
                WHERE   1 = 1
                        AND cl.com4_r != 0.00
						AND ISNULL(cl.deleted_flag, 0) != 1
						AND d.releas = 1;
									
        SET @vn_rows_processed = @vn_rows_processed + ROWCOUNT_BIG();

-------------------------------------------- Premium (Ceded) --------------------------------------------
        INSERT  INTO EDW_Staging..STG_TDS_Financials_premium
                ( PolicyCoverageCode ,
                  PolicySectionDetailCode ,
                  RIPolicySectionDetailCode ,
                  RIPolicyCoverageCode ,
                  Time_ReportingDate ,
                  Time_AccountingDate ,
                  Time_TransactionDate ,
                  Time_EntryDate ,
                  Time_AccountedFromDate ,
                  Time_AccountedToDate ,
                  EarningsStart ,
                  EarningsEnd ,
                  Time_AccountingPeriod ,
                  Time_AdjustedAccountingPeriod ,
                  Participant_MajorParticipantCode ,
                  Participant_MinorParticipantCode ,
                  JournalTypeCode ,
                  Time_GeniusTransactionDate ,
                  RevenueCode ,
                  TransactionAmount ,
                  TransactionAmountUSD ,
                  ExchangeRate ,
                  OrigCurrencyCode ,
                  GrossRICode ,
                  PremiumFlag ,
                  AccumulationSequence ,
                  AuditNumber ,
                  OrigBrkrCode ,
                  TransactionBranchCode ,
                  TransactionBrokerCode ,
                  TransactionInsurerCode ,
                  TransactionAssuredCode ,
                  NarrativeGroupCode ,
                  TransDesc ,
                  TransactionRef1 ,
                  TransactionRef2 ,
                  LineOfBusinessCode ,
                  LineOfBusiness ,
                  CededPremiumPercentage ,
                  Participant_ShareOfWhole ,
                  StatsHeaderSeq ,
                  StatsSecSeq ,
                  StatsAmtSeq ,
                  StatsPostingSeq ,
                  ClosedAmtOrig ,
                  ClosedAmtAcct ,
                  TotAllocAmtOrig ,
                  TotAllocAmtUSD ,
                  TotUnallocAmtOrig ,
                  TotUnallocAmtUSD ,
                  SettXDiffUSD ,
                  WriteOffOrig ,
                  WriteOffUSD ,
                  WriteOffSett ,
                  TransactionTypeCode ,
                  ClaimsSectionCode ,
                  PayeeCode ,
                  policy_code ,
                  loaded_by_subquery ,
                  TransactionASLOB ,
                  source_key ,
                  reporting_currency_code_1 ,
                  reporting_currency_code_2 ,
				  reporting_currency_rate_1 ,
                  reporting_currency_rate_2 ,
                  transaction_product_dept_code
				)
                SELECT  LTRIM(RTRIM(p.policy)) + '_'
                        + CAST(p.rencnt AS VARCHAR(3)) + '_'
                        + ISNULL(CAST(item.class AS VARCHAR(5)), '0') + '_'
                        + ISNULL(CAST(item.riskgp AS VARCHAR(5)), 0) + '_'
                        + ISNULL(CAST(item.riskno AS VARCHAR(5)), 0) + '_'
                        + ISNULL(CAST(item.itemno AS VARCHAR(5)), 0) AS PolicyCoverageCode ,
                        LTRIM(RTRIM(p.policy)) + '_'
                        + CAST(p.rencnt AS VARCHAR(3)) + '_'
                        + ISNULL(CAST(item.class AS VARCHAR(5)), '0') + '_'
                        + ISNULL(CAST(item.riskgp AS VARCHAR(5)), 0) + '_'
                        + ISNULL(CAST(item.riskno AS VARCHAR(5)), 0) AS PolicySectionDetailCode ,
                        ( CASE WHEN rico.PolicyTypeCode = 'FNP' THEN 'RI_'
                               ELSE 'RI_TTY_'
                          END ) + LTRIM(RTRIM(p.policy)) + '_'
                        + CAST(p.rencnt AS VARCHAR(3)) + '_'
                        + ISNULL(CAST(item.class AS VARCHAR(5)), '0') + '_'
                        + ISNULL(CAST(item.riskgp AS VARCHAR(5)), 0) + '_'
                        + ISNULL(CAST(item.riskno AS VARCHAR(5)), 0) AS RIPolicySectionDetailCode ,
                        ( CASE WHEN rico.PolicyTypeCode = 'FNP' THEN 'RI_'
                               ELSE 'RI_TTY_'
                          END ) + LTRIM(RTRIM(p.policy)) + '_'
                        + CAST(p.rencnt AS VARCHAR(3)) + '_'
                        + ISNULL(CAST(item.class AS VARCHAR(5)), '0') + '_'
                        + ISNULL(CAST(item.riskgp AS VARCHAR(5)), 0) + '_'
                        + ISNULL(CAST(item.riskno AS VARCHAR(5)), 0) + '_'
                        + ISNULL(CAST(item.itemno AS VARCHAR(5)), 0) AS RIPolicyCoverageCode ,
                        d.trndat_formatted_1stOM AS Time_ReportingDate ,
                        d.trndat_formatted_1stOM AS Time_AccountingDate ,
                        d.new_transaction_date AS Time_TransactionDate ,
                        d.trndat_formatted AS Time_EntryDate ,
                        d.comdat_str AS Time_AccountedFromDate ,
                        d.expdat_str AS Time_AccountedToDate ,
                        d.comdat_date AS EarningsStart ,
                        d.expdat_date AS EarningsEnd ,
                        d.new_accounting_period_code AS Time_AccountingPeriod ,
                        LEFT(d.trndat_formatted_1stOM, 7) AS Time_AdjustedAccountingPeriod ,
                        'PHK' + RTRIM(LTRIM(CAST(ri.rico AS VARCHAR(10)))) AS Participant_MajorParticipantCode ,
                        '-9999' AS Participant_MinorParticipantCode ,
                        '3' AS JournalTypeCode ,
                        d.trndat_formatted AS Time_GeniusTransactionDate ,
                        'PRM' AS RevenueCode ,
                        ri.ripr AS TransactionAmount ,
                        CASE WHEN d.ri_curbil = 'USD' THEN ri.ripr
                             ELSE ri.ripr * d.ri_curate * ex.ExchangeRate
                        END AS TransactionAmountUSD ,
                        CASE WHEN d.ri_curbil = 'USD' THEN 1.00
                             ELSE ex.ExchangeRate * d.ri_curate
                        END AS ExchangeRate ,
                        cur.CurrencyCode AS OrigCurrencyCode ,
                        0 AS GrossRICode ,
                        'Y' AS PremiumFlag ,
                        '-9999' AS AccumulationSequence ,
                        NULL AS AuditNumber ,
                        '-9999' AS OrigBrkrCode ,
                        'HNGKAST' AS TransactionBranchCode ,
                        p.agent AS TransactionBrokerCode ,
                        'AWAS' AS TransactionInsurerCode ,
                        p.insref AS TransactionAssuredCode ,
                        '-9999' AS NarrativeGroupCode ,
                        'Premium' AS TransDesc ,
                        ri.policy + '_' + CAST(ri.rencnt AS VARCHAR(3)) AS TransactionRef1 ,
                        CAST(ri.endcnt AS VARCHAR(3)) + '_'
                        + CAST(ri.c_enct AS VARCHAR(3)) + '_' + csftq AS TransactionRef2 ,
                        ISNULL(lob.EDWSectionCode, '-9999') AS LineOfBusinessCode ,
                        ISNULL(lob.SectionName, '-9999') AS LineOfBusiness ,
                        p.ceded_percentage AS CededPremiumPercentage ,
                        rico.rico_percent_split AS Participant_ShareOfWhole ,
                        0 AS StatsHeaderSeq ,
                        0 AS StatsSecSeq ,
                        0 AS StatsAmtSeq ,
                        0 AS StatsPostingSeq ,
                        0.00 AS ClosedAmtOrig ,
                        0.00 AS ClosedAmtAcct ,
                        ri.ripr AS TotAllocAmtOrig ,
                        CASE WHEN d.ri_curbil = 'USD' THEN ri.ripr
                             ELSE ri.ripr * d.ri_curate * ex.ExchangeRate
                        END AS TotAllocAmtUSD ,
                        0.00 AS TotUnallocAmtOrig ,
                        0.00 AS TotUnallocAmtUSD ,
                        0.00 AS SettXDiffUSD ,
                        0.00 AS WriteOffOrig ,
                        0.00 AS WriteOffUSD ,
                        0.00 AS WriteOffSett ,
                        'CED' AS TransactionTypeCode ,
                        '-9999' AS ClaimsSectionCode ,
                        '-9999' AS PayeeCode ,
                        LTRIM(RTRIM(p.policy)) + '_'
                        + CAST(p.rencnt AS VARCHAR(3)) AS policy_code ,
                        3 AS loaded_by_subquery ,
                        '-9999' AS TransactionASLOB ,
                        @source_key ,
                        'HKD' AS reporting_currency_code_1 ,
                        NULL AS reporting_currency_code_2 ,
						(CASE WHEN d.ri_curbil = 'HKD' THEN 1 ELSE d.ri_curate END) AS reporting_currency_rate_1 ,
						NULL AS reporting_currency_rate_2 ,
                        lob.ProductDepartmentCode
                FROM    #current_endorsement p
                        JOIN AW_SRC.premium_hongkong.uwd200 ri ON ri.policy = p.policy
                                                              AND ri.rencnt = p.rencnt
                        LEFT JOIN AW_SRC.premium_hongkong.uwm120 cl ON ( cl.policy = ri.policy
                                                              AND cl.rencnt = ri.rencnt
                                                              AND cl.endcnt = ri.endcnt
                                                              AND cl.riskgp = ri.riskgp
                                                              AND cl.riskno = ri.riskno
                                                              )
                        LEFT JOIN #current_itemno item ON ( item.policy = ri.policy
                                                            AND item.rencnt = ri.rencnt
															AND item.class = cl.class
                                                            --AND item.endcnt = ri.endcnt
                                                            AND item.riskgp = ri.riskgp
                                                            AND item.riskno = ri.riskno
                                                            AND item.min_itemno = 1
                                                          )
                        LEFT JOIN DM_DataStandard.premium.MAP_PREMIUM_LOB lob ON lob.SectionCode = cl.class AND lob.source_key = @source_key
                        LEFT JOIN #rico_maxendorsement rico ON rico.policy = ri.policy
                                                              AND rico.rencnt = ri.rencnt
                                                              AND rico.rico = ri.rico
                        LEFT JOIN #current_endorsement_dates d ON d.policy = ri.policy
                                                              AND d.rencnt = ri.rencnt
                                                              AND d.endcnt = ri.endcnt
                        LEFT JOIN DM_DataStandard.premium.CurrencyMap cur ON d.ri_curbil = cur.PremiumCurrencyCode
                                                              AND cur.Active = 1
                        LEFT JOIN EDW_PREPROD.dbo.LOOKUP_GENIUS_CURRENCYRATES
                        AS ex ON ex.CurrencyCode = 'HKD'
                                 AND ex.JoinMonth = d.exchange_rate_joinmonth COLLATE DATABASE_DEFAULT
                WHERE   1 = 1
                        AND ri.ripr != 0.00
						AND ISNULL(ri.deleted_flag, 0) != 1
						AND ISNULL(cl.deleted_flag, 0) != 1
						AND d.releas = 1;
						
        SET @vn_rows_processed = @vn_rows_processed + ROWCOUNT_BIG();

-------------------------------------------- Commission (Ceded) --------------------------------------------
        INSERT  INTO EDW_Staging..STG_TDS_Financials_premium
                ( PolicyCoverageCode ,
                  PolicySectionDetailCode ,
                  RIPolicySectionDetailCode ,
                  RIPolicyCoverageCode ,
                  Time_ReportingDate ,
                  Time_AccountingDate ,
                  Time_TransactionDate ,
                  Time_EntryDate ,
                  Time_AccountedFromDate ,
                  Time_AccountedToDate ,
                  EarningsStart ,
                  EarningsEnd ,
                  Time_AccountingPeriod ,
                  Time_AdjustedAccountingPeriod ,
                  Participant_MajorParticipantCode ,
                  Participant_MinorParticipantCode ,
                  JournalTypeCode ,
                  Time_GeniusTransactionDate ,
                  RevenueCode ,
                  TransactionAmount ,
                  TransactionAmountUSD ,
                  ExchangeRate ,
                  OrigCurrencyCode ,
                  GrossRICode ,
                  PremiumFlag ,
                  AccumulationSequence ,
                  AuditNumber ,
                  OrigBrkrCode ,
                  TransactionBranchCode ,
                  TransactionBrokerCode ,
                  TransactionInsurerCode ,
                  TransactionAssuredCode ,
                  NarrativeGroupCode ,
                  TransDesc ,
                  TransactionRef1 ,
                  TransactionRef2 ,
                  LineOfBusinessCode ,
                  LineOfBusiness ,
                  CededPremiumPercentage ,
                  Participant_ShareOfWhole ,
                  StatsHeaderSeq ,
                  StatsSecSeq ,
                  StatsAmtSeq ,
                  StatsPostingSeq ,
                  ClosedAmtOrig ,
                  ClosedAmtAcct ,
                  TotAllocAmtOrig ,
                  TotAllocAmtUSD ,
                  TotUnallocAmtOrig ,
                  TotUnallocAmtUSD ,
                  SettXDiffUSD ,
                  WriteOffOrig ,
                  WriteOffUSD ,
                  WriteOffSett ,
                  TransactionTypeCode ,
                  ClaimsSectionCode ,
                  PayeeCode ,
                  policy_code ,
                  loaded_by_subquery ,
                  TransactionASLOB ,
                  source_key ,
                  reporting_currency_code_1 ,
                  reporting_currency_code_2 ,
				  reporting_currency_rate_1 ,
                  reporting_currency_rate_2 ,
                  transaction_product_dept_code
				)
                SELECT  LTRIM(RTRIM(p.policy)) + '_'
                        + CAST(p.rencnt AS VARCHAR(3)) + '_'
                        + ISNULL(CAST(item.class AS VARCHAR(5)), '0') + '_'
                        + ISNULL(CAST(item.riskgp AS VARCHAR(5)), 0) + '_'
                        + ISNULL(CAST(item.riskno AS VARCHAR(5)), 0) + '_'
                        + ISNULL(CAST(item.itemno AS VARCHAR(5)), 0) AS PolicyCoverageCode ,
                        LTRIM(RTRIM(p.policy)) + '_'
                        + CAST(p.rencnt AS VARCHAR(3)) + '_'
                        + ISNULL(CAST(item.class AS VARCHAR(5)), '0') + '_'
                        + ISNULL(CAST(item.riskgp AS VARCHAR(5)), 0) + '_'
                        + ISNULL(CAST(item.riskno AS VARCHAR(5)), 0) AS PolicySectionDetailCode ,
                        ( CASE WHEN rico.PolicyTypeCode = 'FNP' THEN 'RI_'
                               ELSE 'RI_TTY_'
                          END ) + LTRIM(RTRIM(p.policy)) + '_'
                        + CAST(p.rencnt AS VARCHAR(3)) + '_'
                        + ISNULL(CAST(item.class AS VARCHAR(5)), '0') + '_'
                        + ISNULL(CAST(item.riskgp AS VARCHAR(5)), 0) + '_'
                        + ISNULL(CAST(item.riskno AS VARCHAR(5)), 0) AS RIPolicySectionDetailCode ,
                        ( CASE WHEN rico.PolicyTypeCode = 'FNP' THEN 'RI_'
                               ELSE 'RI_TTY_'
                          END ) + LTRIM(RTRIM(p.policy)) + '_'
                        + CAST(p.rencnt AS VARCHAR(3)) + '_'
                        + ISNULL(CAST(item.class AS VARCHAR(5)), '0') + '_'
                        + ISNULL(CAST(item.riskgp AS VARCHAR(5)), 0) + '_'
                        + ISNULL(CAST(item.riskno AS VARCHAR(5)), 0) + '_'
                        + ISNULL(CAST(item.itemno AS VARCHAR(5)), 0) AS RIPolicyCoverageCode ,
                        d.trndat_formatted_1stOM AS Time_ReportingDate ,
                        d.trndat_formatted_1stOM AS Time_AccountingDate ,
                        d.new_transaction_date AS Time_TransactionDate ,
                        d.trndat_formatted AS Time_EntryDate ,
                        d.comdat_str AS Time_AccountedFromDate ,
                        d.expdat_str AS Time_AccountedToDate ,
                        d.comdat_date AS EarningsStart ,
                        d.expdat_date AS EarningsEnd ,
                        d.new_accounting_period_code AS Time_AccountingPeriod ,
                        LEFT(d.trndat_formatted_1stOM, 7) AS Time_AdjustedAccountingPeriod ,
                        'PHK' + LTRIM(RTRIM(ri.rico)) AS Participant_MajorParticipantCode ,
                        '-9999' AS Participant_MinorParticipantCode ,
                        '3' AS JournalTypeCode ,
                        d.trndat_formatted AS Time_GeniusTransactionDate ,
                        'CED' AS RevenueCode ,
                        ( ri.ric1 + ri.ric2 ) AS TransactionAmount ,
                        CASE WHEN d.ri_curbil = 'USD'
                             THEN ( ri.ric1 + ri.ric2 )
                             ELSE ( ri.ric1 + ri.ric2 ) * d.ri_curate
                                  * ex.ExchangeRate
                        END AS TransactionAmountUSD ,
                        CASE WHEN d.ri_curbil = 'USD' THEN 1.00
                             ELSE ex.ExchangeRate * d.ri_curate
                        END AS ExchangeRate ,
                        cur.CurrencyCode AS OrigCurrencyCode ,
                        0 AS GrossRICode ,
                        '-9999' AS PremiumFlag ,
                        '-9999' AS AccumulationSequence ,
                        NULL AS AuditNumber ,
                        '-9999' AS OrigBrkrCode ,
                        'HNGKAST' AS TransactionBranchCode ,
                        p.agent AS TransactionBrokerCode ,
                        'AWAS' AS TransactionInsurerCode ,
                        p.insref AS TransactionAssuredCode ,
                        '-9999' AS NarrativeGroupCode ,
                        'Commission' AS TransDesc ,
                        ri.policy + '_' + CAST(ri.rencnt AS VARCHAR(3)) AS TransactionRef1 ,
                        CAST(ri.endcnt AS VARCHAR(3)) + '_'
                        + CAST(ri.c_enct AS VARCHAR(3)) + '_' + csftq AS TransactionRef2 ,
                        ISNULL(lob.EDWSectionCode, '-9999') AS LineOfBusinessCode ,
                        ISNULL(lob.SectionName, '-9999') AS LineOfBusiness ,
                        p.ceded_percentage AS CededPremiumPercentage ,
                        rico.rico_percent_split AS Participant_ShareOfWhole ,
                        0 AS StatsHeaderSeq ,
                        0 AS StatsSecSeq ,
                        0 AS StatsAmtSeq ,
                        0 AS StatsPostingSeq ,
                        0.00 AS ClosedAmtOrig ,
                        0.00 AS ClosedAmtAcct ,
                        ( ri.ric1 + ri.ric2 ) AS TotAllocAmtOrig ,
                        CASE WHEN d.ri_curbil = 'USD'
                             THEN ( ISNULL(ri.ric1, 0.00) + ISNULL(ri.ric2,
                                                              0.00) )
                             ELSE ( ISNULL(ri.ric1, 0.00) + ISNULL(ri.ric2,
                                                              0.00) )
                                  * d.ri_curate * ex.ExchangeRate
                        END AS TotAllocAmtUSD ,
                        0.00 AS TotUnallocAmtOrig ,
                        0.00 AS TotUnallocAmtUSD ,
                        0.00 AS SettXDiffUSD ,
                        0.00 AS WriteOffOrig ,
                        0.00 AS WriteOffUSD ,
                        0.00 AS WriteOffSett ,
                        'CED' AS TransactionTypeCode ,
                        '-9999' AS ClaimsSectionCode ,
                        '-9999' AS PayeeCode ,
                        LTRIM(RTRIM(p.policy)) + '_'
                        + CAST(p.rencnt AS VARCHAR(3)) AS policy_code ,
                        4 AS loaded_by_subquery ,
                        '-9999' AS TransactionASLOB ,
                        @source_key ,
                        'HKD' AS reporting_currency_code_1 ,
                        NULL AS reporting_currency_code_2 ,
						(CASE WHEN d.ri_curbil = 'HKD' THEN 1 ELSE d.ri_curate END) AS reporting_currency_rate_1 ,
						NULL AS reporting_currency_rate_2 ,
                        lob.ProductDepartmentCode
                FROM    #current_endorsement p
                        JOIN AW_SRC.premium_hongkong.uwd200 ri ON ri.policy = p.policy
                                                              AND ri.rencnt = p.rencnt
                        LEFT JOIN AW_SRC.premium_hongkong.uwm120 cl ON ( cl.policy = ri.policy
                                                              AND cl.rencnt = ri.rencnt
                                                              AND cl.endcnt = ri.endcnt
                                                              AND cl.riskgp = ri.riskgp
                                                              AND cl.riskno = ri.riskno
                                                              )
                        LEFT JOIN #current_itemno item ON ( item.policy = ri.policy
                                                            AND item.rencnt = ri.rencnt
															AND item.class = cl.class
                                                            --AND item.endcnt = ri.endcnt
                                                            AND item.riskgp = ri.riskgp
                                                            AND item.riskno = ri.riskno
                                                            AND item.min_itemno = 1
                                                          )
                        LEFT JOIN DM_DataStandard.premium.MAP_PREMIUM_LOB lob ON lob.SectionCode = cl.class AND lob.source_key = @source_key
                        LEFT JOIN #rico_maxendorsement rico ON rico.policy = ri.policy
                                                              AND rico.rencnt = ri.rencnt
                                                              AND rico.rico = ri.rico
                        LEFT JOIN #current_endorsement_dates d ON d.policy = ri.policy
                                                              AND d.rencnt = ri.rencnt
                                                              AND d.endcnt = ri.endcnt
                        LEFT JOIN DM_DataStandard.premium.CurrencyMap cur ON d.ri_curbil = cur.PremiumCurrencyCode
                                                              AND cur.Active = 1
                        LEFT JOIN EDW_PREPROD.dbo.LOOKUP_GENIUS_CURRENCYRATES
                        AS ex ON ex.CurrencyCode = 'HKD'
                                 AND ex.JoinMonth = d.exchange_rate_joinmonth COLLATE DATABASE_DEFAULT
                WHERE   1 = 1
                        AND ( ri.ric1 + ri.ric2 ) != 0.00
						AND ISNULL(ri.deleted_flag, 0) != 1
						AND ISNULL(cl.deleted_flag, 0) != 1
						AND d.releas = 1;


        SET @vn_rows_processed = @vn_rows_processed + ROWCOUNT_BIG();
		
        UPDATE STATISTICS EDW_Staging..STG_TDS_Financials_premium;	

        UPDATE  EDW_Staging..STG_TDS_Financials_premium
        SET     PolicyCoverageCode = REPLACE(PolicyCoverageCode, ' ', '') ,
                PolicySectionDetailCode = REPLACE(PolicySectionDetailCode, ' ',
                                                  '') ,
                policy_code = REPLACE(policy_code, ' ', '') ,
                RIPolicyCoverageCode = REPLACE(RIPolicyCoverageCode, ' ', '') ,
                RIPolicySectionDetailCode = REPLACE(RIPolicySectionDetailCode,
                                                    ' ', '')
        WHERE   source_key = @source_key;
		
		
		/* applying audit number logic */
        UPDATE  EDW_Staging..STG_TDS_Financials_premium
        SET     AuditNumber = CAST(HASHBYTES('MD5',
                                             CONCAT(PolicyCoverageCode,
                                                    RIPolicyCoverageCode,
                                                    Participant_MajorParticipantCode,
                                                    CONVERT(VARCHAR(20), TransactionAmount),
                                                    RevenueCode,
                                                    TransactionRef2,
                                                    Time_TransactionDate)) AS VARCHAR(32))
        WHERE   source_key = @source_key;

			/*WITH    CTE
					  AS ( SELECT   * ,
									ROW_NUMBER() OVER ( PARTITION BY AuditNumber ORDER BY EarningsEnd DESC ) AS row_num
						   FROM     dbo.STG_TDS_Financials_premium
						   WHERE   source_key = @source_key AND  AuditNumber IN ( SELECT AuditNumber
													 FROM   dbo.STG_TDS_Financials_premium
													 GROUP BY AuditNumber
													 HAVING COUNT(*) > 1 )
						 )
				DELETE  FROM CTE
				WHERE   CTE.row_num > 1 ;  */
  
		
		/*earnings start and end date clean up*/
				
        UPDATE  A
        SET     A.EarningsStart = B.PolicyInceptionDate
        FROM    EDW_Staging.dbo.STG_TDS_Financials_premium A
                INNER JOIN ( SELECT PolicyCode ,
                                    PolicyInceptionDate
                             FROM   EDW_Staging..STG_CBE_Policy_premium
                           ) B ON A.policy_code = B.PolicyCode
        WHERE   A.EarningsStart IS NULL
                AND source_key = @source_key; 
				
        UPDATE  A
        SET     A.EarningsEnd = B.PolicyExpiryDate
        FROM    EDW_Staging.dbo.STG_TDS_Financials_premium A
                INNER JOIN ( SELECT PolicyCode ,
                                    PolicyExpiryDate
                             FROM   EDW_Staging..STG_CBE_Policy_premium
                           ) B ON A.policy_code = B.PolicyCode
        WHERE   A.EarningsEnd IS NULL
                AND source_key = @source_key; 
		
        UPDATE  EDW_Staging..STG_TDS_Financials_premium
        SET     TotalEarningDays = DATEDIFF(DAY, EarningsStart, EarningsEnd)
        WHERE   source_key = @source_key;
		
		--Update Earning EndDate for Cancelled Policies, whose End date is less than Start Date
        UPDATE  A
        SET     A.EarningsEnd = A.EarningsStart ,
                A.TotalEarningDays = 0
        FROM    EDW_Staging.dbo.STG_TDS_Financials_premium A
                INNER JOIN ( SELECT PolicyCode
                             FROM   EDW_Staging..STG_CBE_Policy_premium
                             WHERE  PolicyStatusCode = 'CA'
                           ) B ON A.policy_code = B.PolicyCode
        WHERE   A.TotalEarningDays < 0
                AND source_key = @source_key;
				
        UPDATE  EDW_Staging..STG_TDS_Financials_premium
        SET     TotalEarningDays = -1
        WHERE   TotalEarningDays = '*'
                AND source_key = @source_key;

		/*ICP update*/

        UPDATE  stg
        SET     ICP = CASE WHEN TransactionInsurerCode IN ( 'AWLB' ) THEN 0.00 -- Labuan
                           WHEN TransactionInsurerCode IN ( 'AWAS', 'AWLL',
                                                            'AWAL' ) THEN 0.00 -- Hongkong
                           WHEN TransactionInsurerCode = 'AWSP'
                           THEN	-- Singapore
                                CASE WHEN CAST(p.PolicyInceptionDate AS DATETIME) >= '2015-04-01 00:00:00.000'
                                     THEN 0.85
                                     ELSE 0.00
                                END
                      END ,
                ICPFlag = 'Gross'
        FROM    EDW_Staging..STG_TDS_Financials_premium stg
                LEFT JOIN EDW_Staging..STG_CBE_Policy_premium p ON p.PolicyCode = stg.policy_code
        WHERE   stg.source_key = @source_key;

		UPDATE EDW_Staging..STG_TDS_Financials_premium
		SET PolicyCoverageCode = 'forcing join at PSD'
		WHERE @source_key = @source_key;


        --End of Code--
		
        SET @vn_last_processed_event_id = SCOPE_IDENTITY();
        SET @vdt_process_end_datetime = CURRENT_TIMESTAMP;
        SELECT  @vn_max_event_id = ISNULL(@vn_last_processed_event_id,
                                          @vn_max_event_id);
        SELECT  @vdt_data_datetime = ( SELECT   sql_date
                                       FROM     ETL.dbo.day
                                       WHERE    today = 1
                                     );    
​
		/*Update etl_controller:*/
        EXEC ETL.dbo.update_etl_controller @ps_process_name = @vs_process_name,
            @pn_rows_processed = @vn_rows_processed,
            @pdt_data_datetime = @vdt_data_datetime,
            @pdt_process_start_datetime = @vdt_process_start_datetime,
            @pdt_process_end_datetime = @vdt_process_end_datetime,
            @pn_error_number = @vn_error, @ps_comment = NULL,
            @pn_max_processed_event_id = @vn_max_event_id;						
        COMMIT TRANSACTION; 
​
    END TRY
​
    BEGIN CATCH
        IF @@TRANCOUNT > 0
            BEGIN
                ROLLBACK TRANSACTION;
            END;
​
        SET @vdt_process_end_datetime = CURRENT_TIMESTAMP;
​
        SET @vs_user_message = 'Error: Loading table_name between '
            + CAST(@vn_last_processed_event_id + 1 AS VARCHAR) + ' and '
            + CAST(@vn_max_event_id AS VARCHAR) + '.';
​
		/*Update etl_controller:*/
​
        EXEC ETL.dbo.update_etl_controller @ps_process_name = @vs_process_name,
            @pn_rows_processed = @vn_rows_processed,
            @pdt_process_start_datetime = @vdt_process_start_datetime,
            @pdt_data_datetime = @vdt_data_datetime,
            @pdt_process_end_datetime = @vdt_process_end_datetime,
            @pn_error_number = @vn_error, @ps_comment = @vs_user_message,
            @pn_max_processed_event_id = @vn_max_event_id;
            		/*Log error in error_log table */
​
        EXEC ETL.dbo.insert_error_log @process_name = @vs_process_name,
            @object_name = @vs_object_name, @user_message = @vs_user_message,
            @status = 0, @remedy = 'Contact EDW team';
​
		/*Raise error to SQL Agent*/
​
        SET @vs_user_message = ERROR_MESSAGE();
        SET @vn_error_severity = ERROR_SEVERITY();
        SET @vn_error_state = ERROR_STATE();
​
        RAISERROR ( @vs_user_message, @vn_error_severity, @vn_error_state );
​
    END CATCH;