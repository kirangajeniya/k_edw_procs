-- Database: EDW_Staging
-- Schema: dbo
-- Procedure: usp_load_stg_tds_financials_premium_lb_installment



CREATE   PROCEDURE [dbo].[usp_load_stg_tds_financials_premium_lb_installment]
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
		instot  NUMERIC(15,0),
		insno  NUMERIC(15,0),
		TransactionRef1_Installment VARCHAR(30)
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
				,CASE WHEN SUBSTRING(p.acno1,1,1) IN ('A','M','Y','Z') AND x.acno IS NOT NULL AND ISNULL(x.crper,0) != 90 THEN DATEADD(dd,60,CAST(a.trndat AS DATE) ) 
					  ELSE DATEADD(dd,90,CAST(a.trndat AS DATE) ) END AS settlementduedate
				,cy.CurrencyCode
				,com_d.sql_date AS EarningsStart
				,exp_d.sql_date AS EarningsEnd
				,DATEDIFF(DAY,com_d.sql_date, exp_d.sql_date) AS TotalEarningDays
				,lob.EDWSectionCode AS LineOfBusinessCode
				,lob.SectionName AS LineOfBusiness
				,p.curbil
				,p.curate
				,r.prem_r * ISNULL((a.prem/SUM(NULLIF(a.prem,0)) OVER(PARTITION BY a.policy,a.rencnt,a.endcnt,r.riskgp,r.riskno ) ),0)  AS prem_r 
				,r.com1_r * ISNULL((a.comm/SUM(NULLIF(a.comm,0)) OVER(PARTITION BY a.policy,a.rencnt,a.endcnt,r.riskgp,r.riskno ) ),0)  AS com1_r 
				,r.com2_r * ISNULL((a.comm/SUM(NULLIF(a.comm,0)) OVER(PARTITION BY a.policy,a.rencnt,a.endcnt,r.riskgp,r.riskno ) ),0)  AS com2_r 
				,r.com3_r * ISNULL((a.comm/SUM(NULLIF(a.comm,0)) OVER(PARTITION BY a.policy,a.rencnt,a.endcnt,r.riskgp,r.riskno ) ),0)  AS com3_r 
				,r.com4_r * ISNULL((a.comm/SUM(NULLIF(a.comm,0)) OVER(PARTITION BY a.policy,a.rencnt,a.endcnt,r.riskgp,r.riskno ) ),0)  AS com4_r 
				--,r.prem_r
				--,r.com1_r
				--,r.com2_r
				--,r.com3_r
				--,r.com4_r
				,p.poltyp
				,msl.ProductDepartmentCode
				,'PLB' + ISNULL(p2.agent ,'') AS agent
				,'PLB' + ISNULL(p2.insref ,'') + '_' + LTRIM(RTRIM(p2.name1)) AS insref 
				,p.dir_ri
				,ex.ExchangeRate
				,apd.kalido_join_date AS acc_kalido_join_date
				,apd.accounting_period_date
				,trn_d_ins.sql_date AS transaction_date,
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
				p.instot,
				a.insno,
				a.trnty1+'_'+a.docno+'_'+a.acno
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
				JOIN aw_src.premium_singapore.acm001 AS a ON a.policy = p.policy AND a.rencnt =p.rencnt AND a.endcnt = p.endcnt AND a.instot=p.instot AND a.acno=p.acno1 AND a.trnty1 = p.trty11
				LEFT JOIN etl.dbo.day trn_d_ins ON trn_d_ins.sql_date = a.trndat
		WHERE	p.branch = 'LB'
				AND ISNULL(p.deleted_flag,0)=0
				AND ISNULL(r.deleted_flag,0)=0
				AND p.releas = 1
				AND p.trndat >= DATEADD(dd,-@days_to_load,GETDATE())
				AND p.instot>1
		
				DELETE EDW_Staging.dbo.STG_TDS_Financials_premium WHERE source_key = @source_key AND StatsSecSeq<>'0' AND GrossRICode='1'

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
								,t.TransactionRef1_Installment AS StatsHeaderSeq
								,'-9999' AS PayeeCode
								,'-9999' AS ClaimsSectionCode
								,CONCAT(t.instot,'_',t.insno) AS StatsSecSeq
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
						WHERE	(CASE WHEN t.dir_ri = 1 THEN t.prem_r + t.com2_r ELSE t.prem_r END) != 0.00 ;

						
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
								,t.TransactionRef1_Installment AS StatsHeaderSeq
								,'-9999' AS PayeeCode
								,'-9999' AS ClaimsSectionCode
								,CONCAT(t.instot,'_',t.insno) AS StatsSecSeq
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
								,t.TransactionRef1_Installment AS StatsHeaderSeq
								,'-9999' AS PayeeCode
								,'-9999' AS ClaimsSectionCode
								,CONCAT(t.instot,'_',t.insno) AS StatsSecSeq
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
								,t.TransactionRef1_Installment AS StatsHeaderSeq
								,'-9999' AS PayeeCode
								,'-9999' AS ClaimsSectionCode
								,CONCAT(t.instot,'_',t.insno) AS StatsSecSeq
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
								,t.TransactionRef1_Installment AS StatsHeaderSeq
								,'-9999' AS PayeeCode
								,'-9999' AS ClaimsSectionCode
								,CONCAT(t.instot,'_',t.insno) AS StatsSecSeq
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
						WHERE	t.com4_r != 0.00;
 
		/*******************************************************************************************
		Update audit number & Pre-acquisition Accounting Period
		*******************************************************************************************/

		UPDATE	st
		SET		Time_AccountingPeriod = ap.kalido_join_date
        FROM    EDW_Staging.dbo.stg_tds_financials_premium st
                LEFT JOIN ETL.dbo.day d ON d.sql_date = st.Time_TransactionDate
                LEFT JOIN EDW_PREPROD.dbo.accounting_periods ap ON ap.accounting_period_key = d.premium_accounting_period_key
        WHERE   st.Time_TransactionDate < '2015-04-01'
		AND st.source_key = @source_key
		AND st.StatsSecSeq <>'0'
		AND GrossRICode='1'

        UPDATE  EDW_Staging..STG_TDS_Financials_premium
        SET     AuditNumber = CAST(HASHBYTES('MD5',
                                             CONCAT(PolicySectionDetailCode,
                                                    RIPolicySectionDetailCode,
                                                    Participant_MajorParticipantCode,
                                                    CONVERT(VARCHAR(20), TransactionAmount),
                                                    RevenueCode,
                                                    TransactionRef2,
                                                    Time_TransactionDate,
                                                    EarningsEnd,
													StatsSecSeq,
													StatsHeaderSeq)) AS VARCHAR(32)),
				concatenated_audit_string = CAST(CONCAT(PolicySectionDetailCode,
                                                    RIPolicySectionDetailCode,
                                                    Participant_MajorParticipantCode,
                                                    CONVERT(VARCHAR(20), TransactionAmount),
                                                    RevenueCode,
                                                    TransactionRef2,
                                                    Time_TransactionDate,
                                                    EarningsEnd,
													StatsSecSeq,
													StatsHeaderSeq) AS VARCHAR(500))
        WHERE   source_key = @source_key
		AND StatsSecSeq <>'0'
		AND GrossRICode='1'

	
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

