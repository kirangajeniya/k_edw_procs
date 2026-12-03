-- Database: EDW_Staging
-- Schema: dbo
-- Procedure: usp_load_STG_TDS_FINANCIALS_premium_LB



CREATE   PROCEDURE [dbo].[usp_load_STG_TDS_FINANCIALS_premium_LB]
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

		DECLARE @source_key INT = 6;

		DECLARE @days_to_load INT;
		SELECT @days_to_load = ISNULL(bc.control_value_int,30) FROM EDW_PREPROD.edw2.build_control AS bc WHERE bc.control_name = 'premium_days_to_stage';
		
		IF object_id('tempdb..#policydates') IS NOT NULL
		DROP TABLE #policydates;
				
		SELECT	policy,
				rencnt,
				endcnt,
				agent,
				insref,
				name1,
				RANK() OVER (PARTITION BY policy,rencnt ORDER BY endcnt DESC) AS is_latest,
				poltyp 
		INTO	#policydates
		FROM	AW_SRC.premium_labuan.uwm100
		WHERE	branch = 'LB'
				AND releas = 1
		
		DELETE FROM #policydates WHERE is_latest >1;

		CREATE INDEX tmp_policydates ON #policydates(policy,rencnt);

		IF object_id('tempdb..#tds_financials') IS NOT NULL
		DROP TABLE #tds_financials;

		CREATE TABLE #tds_financials
		(
		[policy] VARCHAR(30),
		[rencnt] INT,
		[endcnt] INT,
		[riskgp] INT,
		[riskno] INT,
		[class] VARCHAR(10),
		[prfcde] VARCHAR(10),
		[PolicySectionDetailCode] VARCHAR(50),
		[trn_kalido_join_date] VARCHAR(10),
		[ent_kalido_join_date] VARCHAR(10),
		[com_kalido_join_date] VARCHAR(10),
		[exp_kalido_join_date] VARCHAR(10),
		[trndat] DATE,
		[settlementduedate] DATE,
		[CurrencyCode] VARCHAR(10) NOT NULL,
		[EarningsStart] DATETIME,
		[EarningsEnd] DATETIME,
		[TotalEarningDays] INT NULL,
		[LineOfBusinessCode] VARCHAR(200) NOT NULL,
		[LineOfBusiness] VARCHAR(200),
		[curbil] VARCHAR(10),
		[curate] NUMERIC(22, 7),
		[prem_r] NUMERIC(17, 2),
		[com1_r] NUMERIC(17, 2),
		[com2_r] NUMERIC(17, 2),
		[com3_r] NUMERIC(17, 2),
		[com4_r] NUMERIC(17, 2),
		[poltyp] VARCHAR(10),
		[ProductDepartmentCode] VARCHAR(50) NOT NULL,
		[agent] VARCHAR(30),
		[insref] VARCHAR(100),
		[dir_ri] BIT,
		[ExchangeRate] NUMERIC(15,8),
		[acc_kalido_join_date] VARCHAR(10),
		[accounting_period_date] DATETIME ,
		[transaction_date] DATETIME ,
		[rd1] varchar(10),
		[rd2] varchar(10),
		TransactionRef1 varchar(30),
		[TransactionType] varchar(30),
		instot  NUMERIC(15,0) 
		)
		CREATE INDEX tmp_tds_financials ON #tds_financials(policy,rencnt);

		INSERT INTO #tds_financials
		SELECT   p.policy
				,p.rencnt
				,p.endcnt
				,r.riskgp
				,r.riskno
				,r.class
				,r.prfcde
				,p.policy + '_' + CAST(p.rencnt AS VARCHAR(10)) + '_'+ r.class + '_' + r.prfcde AS PolicySectionDetailCode
				,trn_d.kalido_join_date AS trn_kalido_join_date
				,trn_d.kalido_join_date AS ent_kalido_join_date
				,com_d.kalido_join_date AS com_kalido_join_date
				,exp_d.kalido_join_date AS exp_kalido_join_date
				,CAST(p.trndat AS DATE) AS trndat
				,CASE WHEN SUBSTRING(p.acno1,1,1) IN ('A','M','Y','Z') AND x.acno IS NOT NULL AND ISNULL(x.crper,0) != 90 THEN DATEADD(dd,60,CAST(p.trndat AS DATE) ) 
					  ELSE DATEADD(dd,90,CAST(p.trndat AS DATE) ) END AS settlementduedate
				,cy.CurrencyCode
				,com_d.sql_date AS EarningsStart
				,exp_d.sql_date AS EarningsEnd
				,DATEDIFF(DAY,com_d.sql_date, exp_d.sql_date) AS TotalEarningDays
				,lob.EDWSectionCode AS LineOfBusinessCode
				,lob.SectionName AS LineOfBusiness
				,p.curbil
				,p.curate
				,r.prem_r
				,r.com1_r
				,r.com2_r
				,r.com3_r
				,r.com4_r
				,p.poltyp
				,msl.ProductDepartmentCode
				,'PLB' + ISNULL(p2.agent ,'') AS agent
				,'PLB' + ISNULL(p2.insref ,'') + '_' + LTRIM(RTRIM(p2.name1)) AS insref 
				,p.dir_ri
				,ex.ExchangeRate
				,apd.kalido_join_date AS acc_kalido_join_date
				,apd.accounting_period_date
				,trn_d.sql_date AS transaction_date,
				NULLIF(r.rd1,'') AS rd1,
				NULLIF(r.rd2,'') AS rd2,
				p.trty11 + '_' + p.docno1 + '_' + p.acno1 AS TransactionRef1
				,CASE WHEN p.trty11<>'' THEN ISNULL(p.trty11+p.tranty,'PRM') 
						WHEN p.trty11='' AND ( p.prem_t+p.com1_t=0) AND (r.prem_r>0) AND p.dir_ri='1'
						THEN ISNULL('M'+p.tranty,'PRM')
						WHEN p.trty11='' AND ( p.prem_t+p.com1_t=0) AND (r.prem_r<0) AND p.dir_ri='1'
						THEN ISNULL('R'+p.tranty,'PRM')
						WHEN p.trty11='' AND ( p.prem_t+p.com1_t=0) AND (r.prem_r>0) AND p.dir_ri='0'
						THEN ISNULL('O'+p.tranty,'PRM')
						WHEN p.trty11='' AND ( p.prem_t+p.com1_t=0) AND (r.prem_r<0) AND p.dir_ri='0'
						THEN ISNULL('T'+p.tranty,'PRM')
						ELSE 
						'PRM' END
					AS TransactionType,
				instot
		FROM
				AW_SRC.premium_labuan.uwm100 AS p 
				LEFT JOIN AW_SRC.premium_labuan.uwm120 AS r ON p.policy = r.policy AND p.rencnt = r.rencnt AND p.endcnt = r.endcnt
				LEFT JOIN AW_SRC.premium_labuan.xmm016 c ON c.class = r.class
				LEFT JOIN DM_DataStandard.premium.CurrencyMap cy ON cy.PremiumCurrencyCode = p.curbil
				LEFT JOIN DM_DataStandard.premium.map_premium_lob lob ON lob.source_key = 6 AND c.class=lob.SectionCode
				LEFT JOIN #policydates p2 ON p2.policy = p.policy AND p2.rencnt = p.rencnt
				LEFT JOIN etl.dbo.day ent_d ON ent_d.sql_date = p.entdat
				LEFT JOIN etl.dbo.day trn_d ON trn_d.sql_date = p.trndat
				LEFT JOIN etl.dbo.day com_d ON com_d.sql_date = (CASE WHEN p.endcnt > 0 THEN p.enddat ELSE ISNULL(p.comdat,p.trndat) END) 
				LEFT JOIN etl.dbo.day exp_d ON exp_d.sql_date = ISNULL(p.expdat,DATEADD(DAY,90,p.trndat)) 
				CROSS APPLY AW_STG.dbo.get_transaction_date_edw2 (trn_d.sql_date , trn_d.sql_date ) ap
				LEFT JOIN EDW_PREPROD.dbo.accounting_periods apd ON apd.accounting_period_key = ap.accounting_period_key
				LEFT JOIN EDW_PREPROD.dbo.LOOKUP_GENIUS_CURRENCYRATES ex ON ex.CurrencyCode = 'USD' COLLATE DATABASE_DEFAULT AND ex.JoinMonth = apd.accounting_period_code
				LEFT JOIN DM_DataStandard.premium.map_sectiondetail_lob msl ON msl.class = r.class AND msl.profitcenter = r.prfcde
				LEFT JOIN AW_SRC.premium_labuan.xmm600 AS x ON x.acno = p.acno1
		WHERE	p.branch = 'LB'
				AND ISNULL(p.deleted_flag,0)=0
				AND ISNULL(r.deleted_flag,0)=0
				AND p.releas = 1
				AND p.trndat >= DATEADD(dd,-@days_to_load,GETDATE())
				AND p.instot=1
		
				DELETE EDW_Staging.dbo.STG_TDS_Financials_premium WHERE source_key = @source_key AND StatsSecSeq='0'

				/*******************************************************************************************
				Gross Transactions
				*******************************************************************************************/
				INSERT  INTO EDW_Staging.dbo.STG_TDS_Financials_premium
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
						--premium rows--
						SELECT  				 
								 'dummy code' AS PolicyCoverageCode
								,'dummy code' AS RIPolicyCoverageCode
								,t.PolicySectionDetailCode AS PolicySectionDetailCode
								,'-9999' AS RIPolicySectionDetailCode
								,t.transaction_date  AS Time_TransactionDate --revised
								,t.acc_kalido_join_date + 'D01' AS Time_AccountingDate
								,t.trn_kalido_join_date  AS Time_ReportingDate
								,t.ent_kalido_join_date AS Time_EntryDate
								,t.com_kalido_join_date AS Time_AccountedFromDate
								,t.exp_kalido_join_date AS Time_AccountedToDate
								,t.acc_kalido_join_date AS Time_AccountingPeriod
								,t.trn_kalido_join_date AS Time_GeniusTransactionDate
								,'-9999' AS Participant_MajorParticipantCode
								,'-9999' AS Participant_MinorParticipantCode
								,'3' AS JournalTypeCode
								,TransactionType AS TransactionTypeCode
								,'PRM' AS RevenueCode
								,t.CurrencyCode AS OrigCurrencyCode
								,'1' AS GrossRICode
								,'Y' AS PremiumFlag
								,'1' AS AccumulationSequence
								,(CASE WHEN t.dir_ri = 1 THEN t.prem_r + t.com2_r ELSE t.prem_r END)  AS TransactionAmount
								,(CASE WHEN t.dir_ri = 1 THEN t.prem_r + t.com2_r ELSE t.prem_r END) * (CASE WHEN t.CurrencyCode = 'USD' THEN 1 ELSE t.curate * t.ExchangeRate END)  AS TransactionAmountUSD
								,(CASE WHEN t.CurrencyCode = 'USD' THEN 1 ELSE t.curate * t.ExchangeRate END) AS ExchangeRate
								,NULL AS AuditNumber
								,0.00 AS CededPremiumPercentage
								,NULL AS StatsLedgerSeq
								,t.EarningsStart AS EarningsStart
								,t.EarningsEnd AS EarningsEnd
								,t.TotalEarningDays AS TotalEarningDays
								,0.00 AS Participant_ShareOfWhole
								,0 AS StatsHeaderSeq
								,'-9999' AS PayeeCode
								,'-9999' AS ClaimsSectionCode
								,0 AS StatsSecSeq
								,0 AS StatsAmtSeq
								,0 AS StatsPostingSeq
								,'-9999' AS OrigBrkrCode
								,'LABUAN' AS TransactionBranchCode
								,t.agent  AS TransactionBrokerCode
								,'AWLB' AS TransactionInsurerCode
								,t.insref TransactionAssuredCode
								,'-9999' AS NarrativeGroupCode
								,'Premium' AS TransDesc
								,t.TransactionRef1 AS TransactionRef1
								,CAST(t.endcnt AS VARCHAR(3)) + '_' + CAST(t.riskgp AS VARCHAR(3)) + '_' + CAST(t.riskno AS VARCHAR(3)) AS TransactionRef2
								,0.00 AS ClosedAmtOrig
								,0.00 AS ClosedAmtAcct
								,(CASE WHEN t.dir_ri = 1 THEN t.prem_r + t.com2_r ELSE t.prem_r END) AS TotAllocAmtOrig
								,(CASE WHEN t.dir_ri = 1 THEN t.prem_r + t.com2_r ELSE t.prem_r END) * (CASE WHEN t.CurrencyCode = 'USD' THEN 1 ELSE t.curate * t.ExchangeRate END) AS TotAllocAmtUSD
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
								,1 AS loaded_by_subquery
								,6 AS source_key
								,ISNULL(t.ProductDepartmentCode,'-9999') AS transaction_product_dept_code								
								,NULL AS reporting_currency_code_1
								,NULL AS reporting_currency_code_2
								,NULL AS reporting_currency_rate_1
								,NULL AS reporting_currency_rate_2
								,t.rd1  AS REINSDESIGNATIONCODE1
								,t.rd2  AS REINSDESIGNATIONCODE2
						FROM
								#tds_financials t
						WHERE	(CASE WHEN t.dir_ri = 1 THEN t.prem_r + t.com2_r ELSE t.prem_r END) != 0.00 
						AND t.instot=1

						
				INSERT  INTO EDW_Staging.dbo.STG_TDS_Financials_premium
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
						--com1 rows--
						SELECT  				 
								 'dummy code' AS PolicyCoverageCode
								,'dummy code' AS RIPolicyCoverageCode
								,t.PolicySectionDetailCode AS PolicySectionDetailCode
								,'-9999' AS RIPolicySectionDetailCode
								,t.transaction_date  AS Time_TransactionDate --revised
								,t.acc_kalido_join_date + 'D01' AS Time_AccountingDate
								,t.trn_kalido_join_date  AS Time_ReportingDate
								,t.ent_kalido_join_date AS Time_EntryDate
								,t.com_kalido_join_date AS Time_AccountedFromDate
								,t.exp_kalido_join_date AS Time_AccountedToDate
								,t.acc_kalido_join_date AS Time_AccountingPeriod
								,t.trn_kalido_join_date AS Time_GeniusTransactionDate
								,'-9999' AS Participant_MajorParticipantCode
								,'-9999' AS Participant_MinorParticipantCode
								,'3' AS JournalTypeCode
								,TransactionType AS TransactionTypeCode
								,'BRK' AS RevenueCode
								,t.CurrencyCode AS OrigCurrencyCode
								,'1' AS GrossRICode
								,'-9999' AS PremiumFlag
								,'2' AS AccumulationSequence
								,t.com1_r AS TransactionAmount
								,t.com1_r * (CASE WHEN t.CurrencyCode = 'USD' THEN 1 ELSE t.curate * t.ExchangeRate END)  AS TransactionAmountUSD
								,CASE WHEN t.CurrencyCode = 'USD' THEN 1 ELSE t.curate * t.ExchangeRate END AS ExchangeRate
								,NULL AS AuditNumber
								,0.00 AS CededPremiumPercentage
								,NULL AS StatsLedgerSeq
								,t.EarningsStart AS EarningsStart
								,t.EarningsEnd AS EarningsEnd
								,t.TotalEarningDays AS TotalEarningDays
								,0.00 AS Participant_ShareOfWhole
								,0 AS StatsHeaderSeq
								,'-9999' AS PayeeCode
								,'-9999' AS ClaimsSectionCode
								,0 AS StatsSecSeq
								,0 AS StatsAmtSeq
								,0 AS StatsPostingSeq
								,'-9999' AS OrigBrkrCode
								,'LABUAN' AS TransactionBranchCode
								,t.agent  AS TransactionBrokerCode
								,'AWLB' AS TransactionInsurerCode
								,t.insref TransactionAssuredCode
								,'-9999' AS NarrativeGroupCode
								,'Brokerage' AS TransDesc
								,t.TransactionRef1 AS TransactionRef1
								,CAST(t.endcnt AS VARCHAR(3)) + '_' + CAST(t.riskgp AS VARCHAR(3)) + '_' + CAST(t.riskno AS VARCHAR(3)) AS TransactionRef2
								,0.00 AS ClosedAmtOrig
								,0.00 AS ClosedAmtAcct
								,t.com1_r AS TotAllocAmtOrig
								,t.com1_r * (CASE WHEN t.CurrencyCode = 'USD' THEN 1 ELSE t.curate * t.ExchangeRate END) AS TotAllocAmtUSD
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
								,2 AS loaded_by_subquery
								,6 AS source_key
								,ISNULL(t.ProductDepartmentCode,'-9999') AS transaction_product_dept_code								
								,NULL AS reporting_currency_code_1
								,NULL AS reporting_currency_code_2
								,NULL AS reporting_currency_rate_1
								,NULL AS reporting_currency_rate_2
								,t.rd1  AS REINSDESIGNATIONCODE1
								,t.rd2  AS REINSDESIGNATIONCODE2
						FROM
								#tds_financials t
						WHERE	t.com1_r != 0.00
						AND t.instot=1

						UNION ALL

                        --com2_r rows
						SELECT  				 
								 'dummy code' AS PolicyCoverageCode
								,'dummy code' AS RIPolicyCoverageCode
								,t.PolicySectionDetailCode AS PolicySectionDetailCode
								,'-9999' AS RIPolicySectionDetailCode
								,t.transaction_date  AS Time_TransactionDate --revised
								,t.acc_kalido_join_date + 'D01' AS Time_AccountingDate
								,t.trn_kalido_join_date  AS Time_ReportingDate
								,t.ent_kalido_join_date AS Time_EntryDate
								,t.com_kalido_join_date AS Time_AccountedFromDate
								,t.exp_kalido_join_date AS Time_AccountedToDate
								,t.acc_kalido_join_date AS Time_AccountingPeriod
								,t.trn_kalido_join_date AS Time_GeniusTransactionDate
								,'-9999' AS Participant_MajorParticipantCode
								,'-9999' AS Participant_MinorParticipantCode
								,'3' AS JournalTypeCode
								,TransactionType AS TransactionTypeCode
								,'COM2' AS RevenueCode
								,t.CurrencyCode AS OrigCurrencyCode
								,'1' AS GrossRICode
								,'-9999' AS PremiumFlag
								,'2' AS AccumulationSequence
								,CASE WHEN t.dir_ri = 1 THEN 0 ELSE t.com2_r END AS TransactionAmount
								,(CASE WHEN t.dir_ri = 1 THEN 0 ELSE t.com2_r END) * (CASE WHEN t.CurrencyCode = 'USD' THEN 1 ELSE t.curate * t.ExchangeRate END)  AS TransactionAmountUSD
								,CASE WHEN t.CurrencyCode = 'USD' THEN 1 ELSE t.curate * t.ExchangeRate END AS ExchangeRate
								,NULL AS AuditNumber
								,0.00 AS CededPremiumPercentage
								,NULL AS StatsLedgerSeq
								,t.EarningsStart AS EarningsStart
								,t.EarningsEnd AS EarningsEnd
								,t.TotalEarningDays AS TotalEarningDays
								,0.00 AS Participant_ShareOfWhole
								,0 AS StatsHeaderSeq
								,'-9999' AS PayeeCode
								,'-9999' AS ClaimsSectionCode
								,0 AS StatsSecSeq
								,0 AS StatsAmtSeq
								,0 AS StatsPostingSeq
								,'-9999' AS OrigBrkrCode
								,'LABUAN' AS TransactionBranchCode
								,t.agent  AS TransactionBrokerCode
								,'AWLB' AS TransactionInsurerCode
								,t.insref TransactionAssuredCode
								,'-9999' AS NarrativeGroupCode
								,'Commission' AS TransDesc
								,t.TransactionRef1 AS TransactionRef1
								,CAST(t.endcnt AS VARCHAR(3)) + '_' + CAST(t.riskgp AS VARCHAR(3)) + '_' + CAST(t.riskno AS VARCHAR(3)) AS TransactionRef2
								,0.00 AS ClosedAmtOrig
								,0.00 AS ClosedAmtAcct
								,CASE WHEN t.dir_ri = 1 THEN 0 ELSE t.com2_r END AS TotAllocAmtOrig
								,(CASE WHEN t.dir_ri = 1 THEN 0 ELSE t.com2_r END) * (CASE WHEN t.CurrencyCode = 'USD' THEN 1 ELSE t.curate * t.ExchangeRate END) AS TotAllocAmtUSD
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
								,3 AS loaded_by_subquery
								,6 AS source_key
								,ISNULL(t.ProductDepartmentCode,'-9999') AS transaction_product_dept_code								
								,NULL AS reporting_currency_code_1
								,NULL AS reporting_currency_code_2
								,NULL AS reporting_currency_rate_1
								,NULL AS reporting_currency_rate_2
								,t.rd1  AS REINSDESIGNATIONCODE1
								,t.rd2  AS REINSDESIGNATIONCODE2
						FROM
								#tds_financials t
						WHERE	t.dir_ri = 0 
								AND com2_r != 0.00
								AND t.instot=1
						
						UNION ALL
                        
						--com3_r rows--
						SELECT  				 
								 'dummy code' AS PolicyCoverageCode
								,'dummy code' AS RIPolicyCoverageCode
								,t.PolicySectionDetailCode AS PolicySectionDetailCode
								,'-9999' AS RIPolicySectionDetailCode
								,t.transaction_date  AS Time_TransactionDate --revised
								,t.acc_kalido_join_date + 'D01' AS Time_AccountingDate
								,t.trn_kalido_join_date  AS Time_ReportingDate
								,t.ent_kalido_join_date AS Time_EntryDate
								,t.com_kalido_join_date AS Time_AccountedFromDate
								,t.exp_kalido_join_date AS Time_AccountedToDate
								,t.acc_kalido_join_date AS Time_AccountingPeriod
								,t.trn_kalido_join_date AS Time_GeniusTransactionDate
								,'-9999' AS Participant_MajorParticipantCode
								,'-9999' AS Participant_MinorParticipantCode
								,'3' AS JournalTypeCode
								,TransactionType AS TransactionTypeCode
								,'COM3' AS RevenueCode
								,t.CurrencyCode AS OrigCurrencyCode
								,'1' AS GrossRICode
								,'-9999' AS PremiumFlag
								,'2' AS AccumulationSequence
								,t.com3_r AS TransactionAmount
								,t.com3_r * (CASE WHEN t.CurrencyCode = 'USD' THEN 1 ELSE t.curate * t.ExchangeRate END)  AS TransactionAmountUSD
								,CASE WHEN t.CurrencyCode = 'USD' THEN 1 ELSE t.curate * t.ExchangeRate END AS ExchangeRate
								,NULL AS AuditNumber
								,0.00 AS CededPremiumPercentage
								,NULL AS StatsLedgerSeq
								,t.EarningsStart AS EarningsStart
								,t.EarningsEnd AS EarningsEnd
								,t.TotalEarningDays AS TotalEarningDays
								,0.00 AS Participant_ShareOfWhole
								,0 AS StatsHeaderSeq
								,'-9999' AS PayeeCode
								,'-9999' AS ClaimsSectionCode
								,0 AS StatsSecSeq
								,0 AS StatsAmtSeq
								,0 AS StatsPostingSeq
								,'-9999' AS OrigBrkrCode
								,'LABUAN' AS TransactionBranchCode
								,t.agent  AS TransactionBrokerCode
								,'AWLB' AS TransactionInsurerCode
								,t.insref TransactionAssuredCode
								,'-9999' AS NarrativeGroupCode
								,'Commission' AS TransDesc
								,t.TransactionRef1 AS TransactionRef1
								,CAST(t.endcnt AS VARCHAR(3)) + '_' + CAST(t.riskgp AS VARCHAR(3)) + '_' + CAST(t.riskno AS VARCHAR(3)) AS TransactionRef2
								,0.00 AS ClosedAmtOrig
								,0.00 AS ClosedAmtAcct
								,t.com3_r AS TotAllocAmtOrig
								,t.com3_r * (CASE WHEN t.CurrencyCode = 'USD' THEN 1 ELSE t.curate * t.ExchangeRate END) AS TotAllocAmtUSD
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
								,4 AS loaded_by_subquery
								,6 AS source_key
								,ISNULL(t.ProductDepartmentCode,'-9999') AS transaction_product_dept_code								
								,NULL AS reporting_currency_code_1
								,NULL AS reporting_currency_code_2
								,NULL AS reporting_currency_rate_1
								,NULL AS reporting_currency_rate_2
								,t.rd1  AS REINSDESIGNATIONCODE1
								,t.rd2  AS REINSDESIGNATIONCODE2
						FROM
								#tds_financials t
						WHERE	t.com3_r != 0.00
						AND t.instot=1

						UNION ALL
                        
						--com4_r rows--
						SELECT  				 
								 'dummy code' AS PolicyCoverageCode
								,'dummy code' AS RIPolicyCoverageCode
								,t.PolicySectionDetailCode AS PolicySectionDetailCode
								,'-9999' AS RIPolicySectionDetailCode
								,t.transaction_date  AS Time_TransactionDate --revised
								,t.acc_kalido_join_date + 'D01' AS Time_AccountingDate
								,t.trn_kalido_join_date  AS Time_ReportingDate
								,t.ent_kalido_join_date AS Time_EntryDate
								,t.com_kalido_join_date AS Time_AccountedFromDate
								,t.exp_kalido_join_date AS Time_AccountedToDate
								,t.acc_kalido_join_date AS Time_AccountingPeriod
								,t.trn_kalido_join_date AS Time_GeniusTransactionDate
								,'-9999' AS Participant_MajorParticipantCode
								,'-9999' AS Participant_MinorParticipantCode
								,'3' AS JournalTypeCode
								,TransactionType AS TransactionTypeCode
								,'COM4' AS RevenueCode
								,t.CurrencyCode AS OrigCurrencyCode
								,'1' AS GrossRICode
								,'-9999' AS PremiumFlag
								,'2' AS AccumulationSequence
								,t.com4_r AS TransactionAmount
								,t.com4_r * (CASE WHEN t.CurrencyCode = 'USD' THEN 1 ELSE t.curate * t.ExchangeRate END)  AS TransactionAmountUSD
								,CASE WHEN t.CurrencyCode = 'USD' THEN 1 ELSE t.curate * t.ExchangeRate END AS ExchangeRate
								,NULL AS AuditNumber
								,0.00 AS CededPremiumPercentage
								,NULL AS StatsLedgerSeq
								,t.EarningsStart AS EarningsStart
								,t.EarningsEnd AS EarningsEnd
								,t.TotalEarningDays AS TotalEarningDays
								,0.00 AS Participant_ShareOfWhole
								,0 AS StatsHeaderSeq
								,'-9999' AS PayeeCode
								,'-9999' AS ClaimsSectionCode
								,0 AS StatsSecSeq
								,0 AS StatsAmtSeq
								,0 AS StatsPostingSeq
								,'-9999' AS OrigBrkrCode
								,'LABUAN' AS TransactionBranchCode
								,t.agent  AS TransactionBrokerCode
								,'AWLB' AS TransactionInsurerCode
								,t.insref TransactionAssuredCode
								,'-9999' AS NarrativeGroupCode
								,'Commission' AS TransDesc
								,t.TransactionRef1 AS TransactionRef1
								,CAST(t.endcnt AS VARCHAR(3)) + '_' + CAST(t.riskgp AS VARCHAR(3)) + '_' + CAST(t.riskno AS VARCHAR(3)) AS TransactionRef2
								,0.00 AS ClosedAmtOrig
								,0.00 AS ClosedAmtAcct
								,t.com4_r AS TotAllocAmtOrig
								,t.com4_r * (CASE WHEN t.CurrencyCode = 'USD' THEN 1 ELSE t.curate * 1 END) AS TotAllocAmtUSD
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
								,5 AS loaded_by_subquery
								,6 AS source_key
								,ISNULL(t.ProductDepartmentCode,'-9999') AS transaction_product_dept_code								
								,NULL AS reporting_currency_code_1
								,NULL AS reporting_currency_code_2
								,NULL AS reporting_currency_rate_1
								,NULL AS reporting_currency_rate_2
								,t.rd1  AS REINSDESIGNATIONCODE1
								,t.rd2  AS REINSDESIGNATIONCODE2
						FROM
								#tds_financials t
						WHERE	t.com4_r != 0.00
						AND t.instot=1

		
		/*******************************************************************************************
		Ceded Transactions
		*******************************************************************************************/
		IF object_id('tempdb..#tds_financials_ri') IS NOT NULL
		DROP TABLE #tds_financials_ri;

		CREATE TABLE #tds_financials_ri
		(
		[policy] VARCHAR(30),
		[rencnt] INT,
		[endcnt] INT,
		[riskgp] INT,
		[riskno] INT,
		[rico] VARCHAR(10),
		[csftq] VARCHAR(10),
		[c_ent] INT ,
		[class] VARCHAR(10),
		[prfcde] VARCHAR(10),
		[PolicySectionDetailCode] VARCHAR(50),
		[trndat] DATETIME,
		[settlementduedate] DATE,
		[ripr] NUMERIC(17, 2),
		[ric] NUMERIC(17, 2),
		[trn_kalido_join_date] VARCHAR(10),
		[ent_kalido_join_date] VARCHAR(10),
		[com_kalido_join_date] VARCHAR(10),
		[exp_kalido_join_date] VARCHAR(10),		
		[CurrencyCode] VARCHAR(10) ,
		[ExchangeRate] NUMERIC(15,8),
		[EarningsStart] DATETIME,
		[EarningsEnd] DATETIME,
		[TotalEarningDays] INT NULL,
		[ProductDepartmentCode] VARCHAR(50) ,
		[LineOfBusinessCode] VARCHAR(200) ,
		[LineOfBusiness] VARCHAR(200),
		[agent] VARCHAR(30),
		[insref] VARCHAR(300),
		[acc_kalido_join_date] VARCHAR(10),
		[rd1] varchar(10),
		[rd2] varchar(10),
		[TransactionRef1] VARCHAR(30)
		);

		INSERT INTO #tds_financials_ri
		SELECT	u.policy,
				u.rencnt,
				u.endcnt,
				u2.riskgp,
				u2.riskno,
				u.rico,
				u.csftq,
				u.c_enct,
				u3.class,
				u3.prfcde,
				u.policy + '_' + CAST(u.rencnt AS VARCHAR(10)) + '_'+ u3.class + '_' + u3.prfcde AS PolicySectionDetailCode ,
				trn_d.sql_date AS trndat,
				CASE WHEN SUBSTRING(u.acno,1,1) IN ('A','M','Y','Z') AND x.acno IS NOT NULL AND x.crper != 90 THEN DATEADD(dd,60,CAST(u.trndat AS DATE) ) 
					  ELSE DATEADD(dd,90,CAST(u.trndat AS DATE) ) END AS settlementduedate,
				u2.ripr,
				(u2.ric1 + u2.ric2) AS ric
				--MIN(u.ricomm) OVER (PARTITION BY u.policy,u.rencnt) AS comdat,
				--MAX(u.riexp) OVER (PARTITION BY u.policy,u.rencnt) AS expdat,
				--MIN(u.trndat) OVER (PARTITION BY u.policy,u.rencnt) AS min_trndat
				,trn_d.kalido_join_date AS trn_kalido_join_date
				,trn_d.kalido_join_date AS ent_kalido_join_date
				,com_d.kalido_join_date AS com_kalido_join_date
				,exp_d.kalido_join_date AS exp_kalido_join_date
				,cm.CurrencyCode
				,tf.curate * ex.ExchangeRate AS ExchangeRate
				,com_d.sql_date AS EarningsStart
				,exp_d.sql_date AS EarningsEnd
				,DATEDIFF(DAY,com_d.sql_date, exp_d.sql_date) AS TotalEarningDays
				,msl.ProductDepartmentCode
				,lob.EDWSectionCode AS LineOfBusinessCode
				,lob.SectionName AS LineOfBusiness
				,'PLB' + ISNULL(p.agent ,'') AS agent
				,tf.insref AS insref
				,apd.kalido_join_date AS acc_kalido_join_date
				,NULLIF(u3.rd1,'')  AS rd1
				,NULLIF(u3.rd2,'')  AS rd2
				,u.trtyri +'_' + u.docri +'_' + IIF(u.acno='',u.rico,u.acno) AS TransactionRef1
		FROM	AW_SRC.premium_labuan.uwm200 u
				INNER JOIN AW_SRC.premium_labuan.uwm100 p ON p.policy = u.policy AND p.rencnt = u.rencnt AND p.endcnt = u.endcnt
				INNER JOIN AW_SRC.premium_labuan.uwd200 u2 ON u2.policy = u.policy AND u2.rencnt = u.rencnt AND u2.endcnt = u.endcnt AND u2.rico = u.rico AND u2.csftq = u.csftq
				LEFT JOIN AW_SRC.premium_labuan.uwm120 u3 ON u3.policy = u.policy AND u3.rencnt = u.rencnt AND u3.endcnt = u.endcnt AND u3.riskgp = u2.riskgp AND u3.riskno = u2.riskno
				LEFT JOIN DM_DataStandard.premium.map_premium_lob lob ON lob.source_key = 6 AND u3.class=lob.SectionCode
				LEFT JOIN etl.dbo.day ent_d ON ent_d.sql_date = u.entdat
				LEFT JOIN etl.dbo.day trn_d ON trn_d.sql_date = u.trndat
				LEFT JOIN etl.dbo.day com_d ON com_d.sql_date = u.ricomm
				LEFT JOIN etl.dbo.day exp_d ON exp_d.sql_date = u.riexp 
				CROSS APPLY AW_STG.dbo.get_transaction_date_edw2 (trn_d.sql_date , trn_d.sql_date ) ap
				LEFT JOIN EDW_PREPROD.dbo.accounting_periods apd ON apd.accounting_period_key = ap.accounting_period_key
				LEFT JOIN DM_DataStandard.premium.CurrencyMap cm ON cm.PremiumCurrencyCode = u.curbil
				LEFT JOIN EDW_PREPROD.dbo.LOOKUP_GENIUS_CURRENCYRATES ex ON ex.CurrencyCode = 'USD' COLLATE DATABASE_DEFAULT AND ex.JoinMonth = apd.accounting_period_code
				LEFT JOIN DM_DataStandard.premium.map_sectiondetail_lob msl ON msl.class = u3.class AND msl.profitcenter = u3.prfcde
				LEFT JOIN #tds_financials tf ON tf.policy = u.policy AND tf.rencnt = u.rencnt AND tf.endcnt = u.endcnt AND tf.riskgp = u2.riskgp AND tf.riskno = u2.riskno
				LEFT JOIN AW_SRC.premium_labuan.xmm600 AS x ON x.acno = u.acno
		WHERE
				ISNULL(u.deleted_flag,0) = 0
				AND ISNULL(u2.deleted_flag,0) = 0
				AND ISNULL(u3.deleted_flag,0) = 0
				AND ISNULL(p.deleted_flag,0) = 0
				AND p.releas = 1
				AND u.releas = 1
				AND p.trndat >= DATEADD(dd,-@days_to_load,GETDATE())

		--SELECT * FROM #tds_financials_ri tfr WHERE tfr.policy = 'FECALB0000531400'

		CREATE INDEX tmp_tds_financials_ri ON #tds_financials_ri(policy,rencnt,endcnt,rico);

				INSERT  INTO EDW_Staging.dbo.STG_TDS_Financials_premium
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
						--Ceded Premium rows--
						SELECT  				 
								 'dummy code' AS PolicyCoverageCode
								,'dummy code' AS RIPolicyCoverageCode
								, PolicySectionDetailCode AS PolicySectionDetailCode
								,CASE WHEN tty.treaty IS NULL THEN 'RI_' + t.PolicySectionDetailCode
										ELSE 'PLB' + UPPER(CAST(t.rico AS VARCHAR(20))) + '01001' END AS RIPolicySectionDetailCode
								,t.trndat  AS Time_TransactionDate --revised
								,t.acc_kalido_join_date + 'D01' AS Time_AccountingDate
								,t.trn_kalido_join_date  AS Time_ReportingDate
								,t.ent_kalido_join_date AS Time_EntryDate
								,t.com_kalido_join_date AS Time_AccountedFromDate
								,t.exp_kalido_join_date AS Time_AccountedToDate
								,t.acc_kalido_join_date AS Time_AccountingPeriod
								,t.trn_kalido_join_date AS Time_GeniusTransactionDate
								,(CASE WHEN tty.treaty IS NULL THEN 'PLB' + t.rico ELSE tpms.ParticipantCode END) AS Participant_MajorParticipantCode
								,'-9999' AS Participant_MinorParticipantCode
								,'3' AS JournalTypeCode
								,'CED' AS TransactionTypeCode
								,'PRM' AS RevenueCode
								,t.CurrencyCode AS OrigCurrencyCode
								,'0' AS GrossRICode
								,'Y' AS PremiumFlag
								,'-9999' AS AccumulationSequence
								,(CASE WHEN tty.treaty IS NULL THEN 1 ELSE tpms.ParticipantShareOfWhole END) * t.ripr  AS TransactionAmount
								,(CASE WHEN tty.treaty IS NULL THEN 1 ELSE tpms.ParticipantShareofwhole END) * t.ripr * (CASE WHEN t.CurrencyCode = 'USD' THEN 1 ELSE t.ExchangeRate END)  AS TransactionAmountUSD
								,(CASE WHEN t.CurrencyCode = 'USD' THEN 1 ELSE t.ExchangeRate END) AS ExchangeRate
								,NULL AS AuditNumber
								,0 AS CededPremiumPercentage
								,NULL AS StatsLedgerSeq
								,t.EarningsStart AS EarningsStart
								,t.EarningsEnd AS EarningsEnd
								,t.TotalEarningDays AS TotalEarningDays
								,(CASE WHEN tty.treaty IS NULL THEN 1 ELSE tpms.ParticipantShareofwhole END)*100 AS Participant_ShareOfWhole
								,0 AS StatsHeaderSeq
								,'-9999' AS PayeeCode
								,'-9999' AS ClaimsSectionCode
								,0 AS StatsSecSeq
								,0 AS StatsAmtSeq
								,0 AS StatsPostingSeq
								,'-9999' AS OrigBrkrCode
								,'LABUAN' AS TransactionBranchCode
								,t.agent  AS TransactionBrokerCode
								,'AWLB' AS TransactionInsurerCode
								,t.insref TransactionAssuredCode
								,'-9999' AS NarrativeGroupCode
								,'Premium' AS TransDesc
								,t.TransactionRef1 AS TransactionRef1
								,CAST(t.endcnt AS VARCHAR(3)) + '_' + CAST(t.riskgp AS VARCHAR(3)) + '_' + CAST(t.riskno AS VARCHAR(3)) +
								CAST(t.endcnt AS VARCHAR(3)) + '_' + CAST(t.c_ent AS VARCHAR(3)) + '_' + t.csftq AS TransactionRef2
								,0.00 AS ClosedAmtOrig
								,0.00 AS ClosedAmtAcct
								,(CASE WHEN tty.treaty IS NULL THEN 1 ELSE tpms.ParticipantShareofwhole END) * t.ripr  AS TotAllocAmtOrig
								,(CASE WHEN tty.treaty IS NULL THEN 1 ELSE tpms.ParticipantShareofwhole END) * t.ripr * (CASE WHEN t.CurrencyCode = 'USD' THEN 1 ELSE t.ExchangeRate END) AS TotAllocAmtUSD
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
								,6 AS source_key
								,ISNULL(t.ProductDepartmentCode,'-9999') AS transaction_product_dept_code								
								,NULL AS reporting_currency_code_1
								,NULL AS reporting_currency_code_2
								,NULL AS reporting_currency_rate_1
								,NULL AS reporting_currency_rate_2
								,t.rd1 AS REINSDESIGNATIONCODE1
								,t.rd2 AS REINSDESIGNATIONCODE2
						FROM	
								#tds_financials_ri t
								LEFT JOIN AW_SRC.premium_labuan.xmm025 tty ON tty.treaty = t.rico
								LEFT JOIN DM_DataStandard.premium.TreatyParticipantMapStatic tpms ON tpms.source_key=6 AND tpms.TreatyCode = t.rico
						WHERE	t.ripr != 0.00
								--AND t.policy ='FECALB0000531400'
								

						UNION ALL
                       
						--Ceded Commission rows--
						SELECT  				 
								 'dummy code' AS PolicyCoverageCode
								,'dummy code' AS RIPolicyCoverageCode
								,t.PolicySectionDetailCode AS PolicySectionDetailCode
								,CASE WHEN tty.treaty IS NULL THEN 'RI_' + t.PolicySectionDetailCode
										ELSE 'PLB' + UPPER(CAST(t.rico AS VARCHAR(20))) + '01001' END AS RIPolicySectionDetailCode
								,t.trndat  AS Time_TransactionDate --revised
								,t.acc_kalido_join_date + 'D01' AS Time_AccountingDate
								,t.trn_kalido_join_date  AS Time_ReportingDate
								,t.ent_kalido_join_date AS Time_EntryDate
								,t.com_kalido_join_date AS Time_AccountedFromDate
								,t.exp_kalido_join_date AS Time_AccountedToDate
								,t.acc_kalido_join_date AS Time_AccountingPeriod
								,t.trn_kalido_join_date AS Time_GeniusTransactionDate
								,(CASE WHEN tty.treaty IS NULL THEN 'PLB' + t.rico ELSE tpms.ParticipantCode END) AS Participant_MajorParticipantCode
								,'-9999' AS Participant_MinorParticipantCode
								,'3' AS JournalTypeCode
								,'CED' AS TransactionTypeCode
								,'CED' AS RevenueCode
								,t.CurrencyCode AS OrigCurrencyCode
								,'0' AS GrossRICode
								,'-9999' AS PremiumFlag
								,'2' AS AccumulationSequence
								,(CASE WHEN tty.treaty IS NULL THEN 1 ELSE tpms.ParticipantShareOfWhole END) * t.ric  AS TransactionAmount
								,(CASE WHEN tty.treaty IS NULL THEN 1 ELSE tpms.ParticipantShareofwhole END) * t.ric * (CASE WHEN t.CurrencyCode = 'USD' THEN 1 ELSE t.ExchangeRate END)  AS TransactionAmountUSD
								,(CASE WHEN t.CurrencyCode = 'USD' THEN 1 ELSE t.ExchangeRate END) AS ExchangeRate
								,NULL AS AuditNumber
								,0 AS CededPremiumPercentage
								,NULL AS StatsLedgerSeq
								,t.EarningsStart AS EarningsStart
								,t.EarningsEnd AS EarningsEnd
								,t.TotalEarningDays AS TotalEarningDays
								,(CASE WHEN tty.treaty IS NULL THEN 1 ELSE tpms.ParticipantShareofwhole END)*100 AS Participant_ShareOfWhole
								,0 AS StatsHeaderSeq
								,'-9999' AS PayeeCode
								,'-9999' AS ClaimsSectionCode
								,0 AS StatsSecSeq
								,0 AS StatsAmtSeq
								,0 AS StatsPostingSeq
								,'-9999' AS OrigBrkrCode
								,'LABUAN' AS TransactionBranchCode
								,t.agent  AS TransactionBrokerCode
								,'AWLB' AS TransactionInsurerCode
								,t.insref TransactionAssuredCode
								,'-9999' AS NarrativeGroupCode
								,'Ceded Commission' AS TransDesc
								,t.TransactionRef1 AS TransactionRef1
								,CAST(t.endcnt AS VARCHAR(3)) + '_' + CAST(t.riskgp AS VARCHAR(3)) + '_' + CAST(t.riskno AS VARCHAR(3)) +
								CAST(t.endcnt AS VARCHAR(3)) + '_' + CAST(t.c_ent AS VARCHAR(3)) + '_' + t.csftq AS TransactionRef2
								,0.00 AS ClosedAmtOrig
								,0.00 AS ClosedAmtAcct
								,(CASE WHEN tty.treaty IS NULL THEN 1 ELSE tpms.ParticipantShareofwhole END) * t.ric  AS TotAllocAmtOrig
								,(CASE WHEN tty.treaty IS NULL THEN 1 ELSE tpms.ParticipantShareofwhole END) * t.ric * (CASE WHEN t.CurrencyCode = 'USD' THEN 1 ELSE t.ExchangeRate END) AS TotAllocAmtUSD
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
								,7 AS loaded_by_subquery
								,6 AS source_key
								,ISNULL(t.ProductDepartmentCode,'-9999') AS transaction_product_dept_code								
								,NULL AS reporting_currency_code_1
								,NULL AS reporting_currency_code_2
								,NULL AS reporting_currency_rate_1
								,NULL AS reporting_currency_rate_2
								,t.rd1 AS REINSDESIGNATIONCODE1
								,t.rd2 AS REINSDESIGNATIONCODE2
						FROM	
								#tds_financials_ri t
								LEFT JOIN AW_SRC.premium_labuan.xmm025 tty ON tty.treaty = t.rico
								LEFT JOIN DM_DataStandard.premium.TreatyParticipantMapStatic tpms ON tpms.source_key=6 AND tpms.TreatyCode = t.rico
						WHERE	t.ric != 0.00;

		/*******************************************************************************************
		Update audit number & Pre-acquisition Accounting Period
		*******************************************************************************************/

		UPDATE	st
		SET		Time_AccountingPeriod = ap.kalido_join_date
        FROM    EDW_Staging.dbo.stg_tds_financials_premium st
                LEFT JOIN ETL.dbo.day d ON d.sql_date = st.Time_TransactionDate
                LEFT JOIN EDW_PREPROD.dbo.accounting_periods ap ON ap.accounting_period_key = d.premium_accounting_period_key
        WHERE   st.Time_TransactionDate < '2015-04-01'
		AND StatsSecSeq='0'

        UPDATE  EDW_Staging..STG_TDS_Financials_premium
        SET     AuditNumber = CAST(HASHBYTES('MD5',
                                             CONCAT(PolicySectionDetailCode,
                                                    RIPolicySectionDetailCode,
                                                    Participant_MajorParticipantCode,
                                                    CONVERT(VARCHAR(20), TransactionAmount),
                                                    RevenueCode,
                                                    TransactionRef2,
                                                    Time_TransactionDate,
                                                    EarningsEnd)) AS VARCHAR(32)),
				concatenated_audit_string = CAST(CONCAT(PolicySectionDetailCode,
                                                    RIPolicySectionDetailCode,
                                                    Participant_MajorParticipantCode,
                                                    CONVERT(VARCHAR(20), TransactionAmount),
                                                    RevenueCode,
                                                    TransactionRef2,
                                                    Time_TransactionDate,
                                                    EarningsEnd) AS VARCHAR(500))
        WHERE   source_key = @source_key 
		AND StatsSecSeq='0'

	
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

