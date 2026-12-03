-- Database: EDW_Staging
-- Schema: premium_hk
-- Procedure: usp_load_tds_financials_ri


CREATE PROCEDURE premium_hk.usp_load_tds_financials_ri
AS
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

		-- Set Source key --
        DECLARE @source_key TINYINT;

        SELECT  @source_key = source_key
        FROM    Insight.dbo.sources
        WHERE   source_name = 'PREMIUM HONG KONG';
		
		/*Get the max available currency exchange rate date*/
		DECLARE @max_available_rate_date VARCHAR(10); 
		SELECT  @max_available_rate_date = MAX(JoinMonth)
		FROM    EDW_PREPROD..LOOKUP_GENIUS_CURRENCYRATES;

		--list treaty data
		IF OBJECT_ID('tempdb.dbo.#treaty_participant_share') IS NOT NULL
		DROP TABLE #treaty_participant_share

		SELECT	DISTINCT 
				p.acno AS treaty,
				p.name AS treaty_name,
				tms.ParticipantCode,
				tms.ParticipantShareOfWhole
		INTO	#treaty_participant_share
		FROM    AW_SRC.premium_hongkong.xmm600_delta AS p
				LEFT JOIN AW_SRC.premium_hongkong.uwm200_delta AS ri ON ri.rico = p.acno
				LEFT JOIN EDW_Staging.premium_hk.policy_postacquisition pa ON pa.policy = ri.policy AND pa.rencnt = ri.rencnt
				LEFT JOIN DM_DataStandard.premium.TreatyParticipantMapStatic tms ON tms.TreatyCode = p.acno AND tms.source_key = 7
		WHERE    (p.name LIKE '%treaty%' OR p.name LIKE '%quota%')
				AND pa.policy IS NOT NULL
		
		CREATE INDEX IX_tmp_treaty ON #treaty_participant_share(treaty) ;

		IF OBJECT_ID('tempdb.dbo.#tds_financials') IS NOT NULL
		DROP TABLE #tds_financials

		--stage transactions data--
		CREATE TABLE #tds_financials
		(
		[policy] VARCHAR(30),
		[rencnt] INT,
		[endcnt] INT,
		[riskgp] INT,
		[riskno] INT,
		[class] VARCHAR(10),
		[anlyc1] VARCHAR(10),
		[rico] VARCHAR(20),
		[csftq] VARCHAR(5),
		[PolicySectionDetailCode] VARCHAR(50),
		[trn_kalido_join_date] VARCHAR(10),
		[ent_kalido_join_date] VARCHAR(10),
		[com_kalido_join_date] VARCHAR(10),
		[exp_kalido_join_date] VARCHAR(10),
		[trndat] DATE,
		[CurrencyCode] VARCHAR(10) NOT NULL,
		[EarningsStart] DATETIME,
		[EarningsEnd] DATETIME,
		[TotalEarningDays] INT NULL,
		[LineOfBusinessCode] VARCHAR(200) NOT NULL,
		[LineOfBusiness] VARCHAR(200),
		[curbil] VARCHAR(10),
		[curate] NUMERIC(22, 7),
		[ripr] NUMERIC(17, 2),
		[ric1] NUMERIC(17, 2),
		[ric2] NUMERIC(17, 2),
		[poltyp] VARCHAR(10),
		[ProductDepartmentCode] VARCHAR(50) NOT NULL,
		[agent] VARCHAR(30),
		[insref] VARCHAR(100),
		[dir_ri] BIT,
		[ExchangeRate] NUMERIC(15,8),
		[acc_kalido_join_date] VARCHAR(10),
		[accounting_period_date] DATETIME ,
		[new_transaction_date] DATETIME ,
		[rd1] varchar(10),
		[rd2] varchar(10),
		[TransactionRef1] varchar(30),
		[settlementduedate] VARCHAR(10)
		)

		CREATE INDEX tmp_tds_financials ON #tds_financials(policy,rencnt);

		--TRUNCATE TABLE #tds_financials
		INSERT INTO #tds_financials
		SELECT   p.policy
				,p.rencnt
				,p.endcnt
				,r.riskgp
				,r.riskno
				,d.class
				,c.anlyc1	
				,p.rico
				,p.csftq		 
				,p.policy + '_' + CAST(p.rencnt AS VARCHAR(10)) + '_'+ d.class + '_' + c.anlyc1 AS PolicySectionDetailCode
				,trn_d.kalido_join_date AS trn_kalido_join_date
				,trn_d.kalido_join_date AS ent_kalido_join_date
				,com_d.kalido_join_date AS com_kalido_join_date
				,exp_d.kalido_join_date AS exp_kalido_join_date
				,CAST(p.trndat AS DATE) AS trndat
				,cy.CurrencyCode
				,com_d.sql_date AS EarningsStart
				,exp_d.sql_date AS EarningsEnd
				,DATEDIFF(DAY,com_d.sql_date, exp_d.sql_date) AS TotalEarningDays
				,lob.EDWSectionCode AS LineOfBusinessCode
				,lob.SectionName AS LineOfBusiness
				,p.curbil
				,mp.curate
				,r.ripr
				,r.ric1
				,r.ric2
				,l3.poltyp
				,l3.ProductDepartmentCode
				,'PHK' + ISNULL(pa.agent ,'') AS agent
				,'PHK' + ISNULL(pa.insref ,'') + '_' + LTRIM(RTRIM(pa.name1)) AS insref 
				,mp.dir_ri
				,ex.ExchangeRate
				,apd.kalido_join_date AS acc_kalido_join_date
				,apd.accounting_period_date
				,trn_d.sql_date AS new_transaction_date
				,NULLIF(d.rd1, '') AS rd1
				,NULLIF(d.rd2, '') AS rd2
				,ISNULL(p.trtyri,'') + '_' + ISNULL(p.docri,'') + '_' + ISNULL(p.rico,'') AS TransactionRef1
				,CASE	WHEN SUBSTRING(ISNULL(p.rico,0),1,1) IN ('A','M','Y','Z') AND x.acno IS NOT NULL AND ISNULL(x.crper,0) != 90 THEN DATEADD(DAY,60,p.trndat) 
						ELSE DATEADD(DAY,90,p.trndat) END AS settlementduedate
		FROM
				AW_SRC.premium_hongkong.uwm200_delta AS p 
				INNER JOIN EDW_Staging.premium_hk.policy_postacquisition pa ON p.policy = pa.policy AND p.rencnt = pa.rencnt
				LEFT JOIN AW_SRC.premium_hongkong.uwd200_delta AS r ON p.policy = r.policy AND p.rencnt = r.rencnt AND p.endcnt = r.endcnt AND r.csftq = p.csftq AND r.rico = p.rico
				LEFT JOIN AW_SRC.premium_hongkong.uwm120_delta AS d ON d.policy = r.policy AND d.rencnt = r.rencnt AND d.endcnt = r.endcnt AND d.riskgp = r.riskgp AND d.riskno = r.riskno
				LEFT JOIN AW_SRC.premium_hongkong.uwm100_delta AS mp ON mp.policy = p.policy AND mp.rencnt = p.rencnt AND mp.endcnt = p.endcnt
				LEFT JOIN AW_SRC.premium_hongkong.xmm016 c ON c.class = d.class
				LEFT JOIN DM_DataStandard.premium.CurrencyMap cy ON cy.PremiumCurrencyCode = p.curbil
				LEFT JOIN DM_DataStandard.premium.map_premium_lob lob ON lob.source_key = 7 AND c.class=lob.SectionCode
				--LEFT JOIN etl.dbo.day ent_d ON ent_d.sql_date = p.entdat
				LEFT JOIN etl.dbo.day trn_d ON trn_d.sql_date = p.trndat
				LEFT JOIN etl.dbo.day com_d ON com_d.sql_date = ISNULL(CASE WHEN p.endcnt = 0 THEN p.ricomm ELSE ISNULL(p.riendt, mp.enddat) END,pa.min_comdat)
				LEFT JOIN etl.dbo.day exp_d ON exp_d.sql_date = ISNULL(p.riexp ,pa.expdat)
				CROSS APPLY AW_STG.dbo.get_transaction_date_edw2 (trn_d.sql_date , '1900-01-01 00:00:00.000' ) ap
				LEFT JOIN EDW_PREPROD.dbo.accounting_periods apd ON apd.accounting_period_key = ap.accounting_period_key
				LEFT JOIN EDW_PREPROD.dbo.LOOKUP_GENIUS_CURRENCYRATES ex ON ex.CurrencyCode = 'HKD' AND ex.JoinMonth = apd.accounting_period_code
				CROSS APPLY EDW_Staging.premium_hk.get_L03_premium_hk( mp.poltyp,d.class,mp.bs_cd,pa.min_comdat,p.trndat,mp.acno1) l3
				LEFT JOIN AW_SRC.premium_hongkong.xmm600_delta x ON x.acno = p.rico AND x.archived = 0
		WHERE	p.archived = 0
				AND r.archived = 0
				AND d.archived = 0
				AND mp.archived = 0
				AND mp.releas = 1
				AND p.rico NOT IN ('0377430','0377431','0377432','0377433','0377713','0377714','0377715','0377716','0435350','0435351','0469100','0469101','0504106','0504108','0505258','0505259','0541162','0541164','0563391','0563392','0578093','0578095','0628793','0628794','0680537','0680539');-- Exclude treaties EDW-4741--EDW-5289
				               
				
				--update rows that have bad exp dates in source
				--tb investigated
				
				UPDATE	t
				SET		t.EarningsStart = EarningsEnd,
						t.TotalEarningDays = 0
				FROM	#tds_financials t
				WHERE	EarningsEnd < EarningsStart;
			
				UPDATE	t
				SET		t.exp_kalido_join_date = '2020M01D01'
				FROM	#tds_financials t
						INNER JOIN EDW_Staging.premium_hk.policy_postacquisition pa ON pa.policy = t.policy AND pa.rencnt = t.rencnt
				WHERE
						t.exp_kalido_join_date IS NULL
						AND pa.expdat > '2028-01-01' ;
					
				--Apply RSA accounting periods for Pre-acquisition data	
				UPDATE	tf
				SET		tf.ExchangeRate = old_ex.ExchangeRate,
						tf.accounting_period_date = ap.accounting_period_date,
						tf.acc_kalido_join_date = ap.kalido_join_date
				FROM	#tds_financials AS tf
						INNER JOIN etl.dbo.day AS d ON d.sql_date = CAST(tf.trndat AS DATETIME)
						INNER JOIN EDW_PREPROD.dbo.accounting_periods AS ap ON ap.accounting_period_key = d.premium_accounting_period_key
						INNER JOIN EDW_PREPROD.dbo.LOOKUP_GENIUS_CURRENCYRATES AS old_ex ON old_ex.CurrencyCode = 'HKD' AND old_ex.JoinMonth = ap.accounting_period_code
				WHERE	tf.trndat < '2015-04-01';

				--clean up previous builds data--	        
				DELETE FROM EDW_Staging.premium_hk.tds_financials WHERE GrossRICode = 0;
		
				INSERT  INTO EDW_Staging.premium_hk.tds_financials
                ( 
					 PolicyCoverageCode
					,RIPolicyCoverageCode
					,PolicySectionDetailCode
					,RIPolicySectionDetailCode
					,Time_TransactionDate
					,Time_AccountingDate
					,Time_ReportingDate
					,Time_EntryDate
					,Time_AccountedFromDate
					,Time_AccountedToDate
					,Time_AccountingPeriod
					,Time_GeniusTransactionDate
					,Participant_MajorParticipantCode
					,Participant_MinorParticipantCode
					,JournalTypeCode
					,TransactionTypeCode
					,RevenueCode
					,OrigCurrencyCode
					,GrossRICode
					,PremiumFlag
					,AccumulationSequence
					,TransactionAmount
					,TransactionAmountUSD
					,ExchangeRate
					,AuditNumber
					,CededPremiumPercentage
					,StatsLedgerSeq
					,EarningsStart
					,EarningsEnd
					,TotalEarningDays
					,Participant_ShareOfWhole
					,StatsHeaderSeq
					,PayeeCode
					,ClaimsSectionCode
					,StatsSecSeq
					,StatsAmtSeq
					,StatsPostingSeq
					,OrigBrkrCode
					,TransactionBranchCode
					,TransactionBrokerCode
					,TransactionInsurerCode
					,TransactionAssuredCode
					,NarrativeGroupCode
					,TransDesc
					,TransactionRef1
					,TransactionRef2
					,ClosedAmtOrig
					,ClosedAmtAcct
					,TotAllocAmtOrig
					,TotAllocAmtUSD
					,SettXDiffUSD
					,WriteOffOrig
					,WriteOffUSD
					,WriteOffSett
					,WriteOffSettCurr
					,SettlementDueDate
					,AllocationStatus
					,TotUnallocAmtOrig
					,TotUnallocAmtUSD
					,PreAllocationGroup
					,LineOfBusinessCode
					,LineOfBusiness
					,TransactionASLOB
					,ICP
					,ICPFlag
					,Time_AdjustedAccountingPeriod
					,policy_code
					,loaded_by_subquery
					,source_key
					,transaction_product_dept_code
					,reporting_currency_code_1
					,reporting_currency_code_2
					,reporting_currency_rate_1
					,reporting_currency_rate_2
					,REINSDESIGNATIONCODE1
					,REINSDESIGNATIONCODE2

				)
						--Ceded premium rows--
						SELECT  				 
								 'dummy code' AS PolicyCoverageCode
								,'dummy code' AS RIPolicyCoverageCode
								,t.PolicySectionDetailCode AS PolicySectionDetailCode
								,CASE	WHEN tp.treaty IS NULL THEN 'RI_' + t.PolicySectionDetailCode
										ELSE 'PHK' + tp.treaty + '01001' END AS RIPolicySectionDetailCode
								,t.new_transaction_date  AS Time_TransactionDate --revised
								,t.acc_kalido_join_date + 'D01' AS Time_AccountingDate
								,t.trn_kalido_join_date  AS Time_ReportingDate
								,t.trn_kalido_join_date AS Time_EntryDate
								,t.com_kalido_join_date AS Time_AccountedFromDate
								,t.exp_kalido_join_date AS Time_AccountedToDate
								,t.acc_kalido_join_date AS Time_AccountingPeriod
								,t.trn_kalido_join_date AS Time_GeniusTransactionDate
								,CASE	WHEN tp.treaty IS NULL THEN 'PHK'+ t.rico
										ELSE 'PHK' + tp.ParticipantCode END AS Participant_MajorParticipantCode
								,'-9999' AS Participant_MinorParticipantCode
								,'3' AS JournalTypeCode
								,'CED' AS TransactionTypeCode
								,'PRM' AS RevenueCode
								,t.CurrencyCode AS OrigCurrencyCode
								,'0' AS GrossRICode
								,'Y' AS PremiumFlag
								,'-9999' AS AccumulationSequence
								,t.ripr * (CASE	WHEN tp.treaty IS NULL THEN 1 ELSE tp.ParticipantShareOfWhole END) AS TransactionAmount
								,t.ripr * (CASE	WHEN tp.treaty IS NULL THEN 1 ELSE tp.ParticipantShareOfWhole END) * (CASE WHEN t.CurrencyCode = 'USD' THEN 1 ELSE t.curate * t.ExchangeRate END)  AS TransactionAmountUSD
								,(CASE WHEN t.CurrencyCode = 'USD' THEN 1 ELSE t.curate * t.ExchangeRate END) AS ExchangeRate
								,NULL AS AuditNumber
								,0.00 AS CededPremiumPercentage
								,NULL AS StatsLedgerSeq
								,t.EarningsStart AS EarningsStart
								,t.EarningsEnd AS EarningsEnd
								,t.TotalEarningDays AS TotalEarningDays
								,(CASE	WHEN tp.treaty IS NULL THEN 1 ELSE tp.ParticipantShareOfWhole END) * 100 AS Participant_ShareOfWhole
								,0 AS StatsHeaderSeq
								,'-9999' AS PayeeCode
								,'-9999' AS ClaimsSectionCode
								,0 AS StatsSecSeq
								,0 AS StatsAmtSeq
								,0 AS StatsPostingSeq
								,'-9999' AS OrigBrkrCode
								,'HNGKAST' AS TransactionBranchCode
								,t.agent  AS TransactionBrokerCode
								,'AWAS' AS TransactionInsurerCode
								,t.insref TransactionAssuredCode
								,'-9999' AS NarrativeGroupCode
								,'Premium' AS TransDesc
								,t.TransactionRef1 AS TransactionRef1
								,CAST(t.endcnt AS VARCHAR(3)) + '_' + CAST(t.riskgp AS VARCHAR(3)) + '_' + CAST(t.riskno AS VARCHAR(3)) + '_' + t.rico + '_' + t.csftq AS TransactionRef2
								,0.00 AS ClosedAmtOrig
								,0.00 AS ClosedAmtAcct
								,t.ripr * (CASE	WHEN tp.treaty IS NULL THEN 1 ELSE tp.ParticipantShareOfWhole END) AS TotAllocAmtOrig
								,t.ripr * (CASE	WHEN tp.treaty IS NULL THEN 1 ELSE tp.ParticipantShareOfWhole END)*(CASE WHEN t.CurrencyCode = 'USD' THEN 1 ELSE t.curate * t.ExchangeRate END) AS TotAllocAmtUSD
								,0.00 AS SettXDiffUSD
								,0.00 AS WriteOffOrig
								,0.00 AS WriteOffUSD
								,0.00 AS WriteOffSett
								,0.00 AS WriteOffSettCurr
								,t.settlementduedate AS SettlementDueDate
								,1 AS AllocationStatus
								,0.00 AS TotUnallocAmtOrig
								,0.00 AS TotUnallocAmtUSD
								,NULL AS PreAllocationGroup
								,t.LineOfBusinessCode AS LineOfBusinessCode
								,t.LineOfBusiness AS LineOfBusiness
								,'-9999' AS TransactionASLOB
								,0.00 AS ICP
								,'Gross' AS ICPFlag
								,LEFT(t.trn_kalido_join_date, 7) AS Time_AdjustedAccountingPeriod
								,t.policy + '_' + CAST(t.rencnt AS VARCHAR(3)) AS policy_code
								,6 AS loaded_by_subquery
								,7 AS source_key
								,ISNULL(t.ProductDepartmentCode,'-9999') AS transaction_product_dept_code								
								,'HKD' AS reporting_currency_code_1
								,NULL AS reporting_currency_code_2
								,CASE WHEN t.CurrencyCode = 'HKD' THEN 1 ELSE t.curate END AS reporting_currency_rate_1
								,NULL AS reporting_currency_rate_2
								,t.rd1 AS REINSDESIGNATIONCODE1
								,t.rd2 AS REINSDESIGNATIONCODE2
						FROM
								#tds_financials t
								LEFT JOIN #treaty_participant_share tp ON t.rico = tp.treaty
						WHERE	t.ripr != 0.00 

						UNION ALL

						--Ceded Commission rows--
						SELECT  				 
								 'dummy code' AS PolicyCoverageCode
								,'dummy code' AS RIPolicyCoverageCode
								,t.PolicySectionDetailCode AS PolicySectionDetailCode
								,CASE	WHEN tp.treaty IS NULL THEN 'RI_' + t.PolicySectionDetailCode
										ELSE 'PHK' + tp.treaty + '01001' END AS RIPolicySectionDetailCode
								,t.new_transaction_date  AS Time_TransactionDate --revised
								,t.acc_kalido_join_date + 'D01' AS Time_AccountingDate
								,t.trn_kalido_join_date  AS Time_ReportingDate
								,t.trn_kalido_join_date AS Time_EntryDate
								,t.com_kalido_join_date AS Time_AccountedFromDate
								,t.exp_kalido_join_date AS Time_AccountedToDate
								,t.acc_kalido_join_date AS Time_AccountingPeriod
								,t.trn_kalido_join_date AS Time_GeniusTransactionDate
								,CASE	WHEN tp.treaty IS NULL THEN 'PHK'+ t.rico
										ELSE 'PHK' + tp.ParticipantCode END AS Participant_MajorParticipantCode
								,'-9999' AS Participant_MinorParticipantCode
								,'3' AS JournalTypeCode
								,'CED' AS TransactionTypeCode
								,'CED' AS RevenueCode
								,t.CurrencyCode AS OrigCurrencyCode
								,'0' AS GrossRICode
								,'-9999' AS PremiumFlag
								,'2' AS AccumulationSequence
								,(t.ric1 + t.ric2) * (CASE	WHEN tp.treaty IS NULL THEN 1 ELSE tp.ParticipantShareOfWhole END) AS TransactionAmount
								,(t.ric1 + t.ric2) * (CASE	WHEN tp.treaty IS NULL THEN 1 ELSE tp.ParticipantShareOfWhole END) * (CASE WHEN t.CurrencyCode = 'USD' THEN 1 ELSE t.curate * t.ExchangeRate END)  AS TransactionAmountUSD
								,(CASE WHEN t.CurrencyCode = 'USD' THEN 1 ELSE t.curate * t.ExchangeRate END) AS ExchangeRate
								,NULL AS AuditNumber
								,0.00 AS CededPremiumPercentage
								,NULL AS StatsLedgerSeq
								,t.EarningsStart AS EarningsStart
								,t.EarningsEnd AS EarningsEnd
								,t.TotalEarningDays AS TotalEarningDays
								,(CASE	WHEN tp.treaty IS NULL THEN 1 ELSE tp.ParticipantShareOfWhole END) * 100 AS Participant_ShareOfWhole
								,0 AS StatsHeaderSeq
								,'-9999' AS PayeeCode
								,'-9999' AS ClaimsSectionCode
								,0 AS StatsSecSeq
								,0 AS StatsAmtSeq
								,0 AS StatsPostingSeq
								,'-9999' AS OrigBrkrCode
								,'HNGKAST' AS TransactionBranchCode
								,t.agent  AS TransactionBrokerCode
								,'AWAS' AS TransactionInsurerCode
								,t.insref TransactionAssuredCode
								,'-9999' AS NarrativeGroupCode
								,'Commission' AS TransDesc
								,t.TransactionRef1 AS TransactionRef1
								,CAST(t.endcnt AS VARCHAR(3)) + '_' + CAST(t.riskgp AS VARCHAR(3)) + '_' + CAST(t.riskno AS VARCHAR(3)) + '_' + t.rico + '_' + t.csftq AS TransactionRef2
								,0.00 AS ClosedAmtOrig
								,0.00 AS ClosedAmtAcct
								,(t.ric1 + t.ric2) * (CASE	WHEN tp.treaty IS NULL THEN 1 ELSE tp.ParticipantShareOfWhole END) AS TotAllocAmtOrig
								,(t.ric1 + t.ric2) * (CASE	WHEN tp.treaty IS NULL THEN 1 ELSE tp.ParticipantShareOfWhole END)*(CASE WHEN t.CurrencyCode = 'USD' THEN 1 ELSE t.curate * t.ExchangeRate END) AS TotAllocAmtUSD
								,0.00 AS SettXDiffUSD
								,0.00 AS WriteOffOrig
								,0.00 AS WriteOffUSD
								,0.00 AS WriteOffSett
								,0.00 AS WriteOffSettCurr
								,t.settlementduedate AS SettlementDueDate
								,1 AS AllocationStatus
								,0.00 AS TotUnallocAmtOrig
								,0.00 AS TotUnallocAmtUSD
								,NULL AS PreAllocationGroup
								,t.LineOfBusinessCode AS LineOfBusinessCode
								,t.LineOfBusiness AS LineOfBusiness
								,'-9999' AS TransactionASLOB
								,0.00 AS ICP
								,'Gross' AS ICPFlag
								,LEFT(t.trn_kalido_join_date, 7) AS Time_AdjustedAccountingPeriod
								,t.policy + '_' + CAST(t.rencnt AS VARCHAR(3)) AS policy_code
								,6 AS loaded_by_subquery
								,7 AS source_key
								,ISNULL(t.ProductDepartmentCode,'-9999') AS transaction_product_dept_code								
								,'HKD' AS reporting_currency_code_1
								,NULL AS reporting_currency_code_2
								,CASE WHEN t.CurrencyCode = 'HKD' THEN 1 ELSE t.curate END AS reporting_currency_rate_1
								,NULL AS reporting_currency_rate_2
								,t.rd1 AS REINSDESIGNATIONCODE1
								,t.rd2 AS REINSDESIGNATIONCODE2
						FROM
								#tds_financials t
								LEFT JOIN #treaty_participant_share tp ON t.rico = tp.treaty
						WHERE	(t.ric1 + t.ric2) != 0.00 ;

				

		--Generate Audit numbers--
        UPDATE  EDW_Staging.premium_hk.tds_financials
        SET     AuditNumber = CAST(HASHBYTES('MD5',
                                             CONCAT(PolicySectionDetailCode,
                                                    RIPolicySectionDetailCode,
                                                    Participant_MajorParticipantCode,
                                                    TransactionAmount,
                                                    RevenueCode,
                                                    TransactionRef2,
                                                    Time_EntryDate)) AS VARCHAR(32)),
				concatenated_audit_string = CONCAT(PolicySectionDetailCode,'_',
                                                    RIPolicySectionDetailCode,'_',
                                                    Participant_MajorParticipantCode,'_',
                                                    TransactionAmount,'_',
                                                    RevenueCode,'_',
                                                    TransactionRef2,'_',
                                                    Time_EntryDate);
		
		SET @vn_rows_processed = @vn_rows_processed + ROWCOUNT_BIG();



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
