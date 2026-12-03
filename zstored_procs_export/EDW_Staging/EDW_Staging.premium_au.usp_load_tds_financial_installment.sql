-- Database: EDW_Staging
-- Schema: premium_au
-- Procedure: usp_load_tds_financial_installment



--exec EDW_Staging.premium_au.usp_load_tds_financial

CREATE   PROCEDURE [premium_au].[usp_load_tds_financial_installment]
AS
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

    -- Set Source key --
    DECLARE @source_key TINYINT;
    SELECT @source_key = source_key FROM Insight.dbo.sources WHERE source_name = 'PREMIUM AUSTRALIA';

	DECLARE @days_tostage INT;
    SELECT @days_tostage = control_value_int FROM EDW_PREPROD.edw2.build_control    WHERE control_name = 'premium_days_to_stage';
	
		--get only current accounting period
	DECLARE @acc_period_date VARCHAR(10) 
	SELECT TOP 1 @acc_period_date= ac.kalido_join_date 
	FROM EDW_PREPROD.dbo.accounting_periods AS ac
			JOIN EDW_PREPROD.dbo.partition_manager AS p 
						ON ac.accounting_period_date = p.current_partition_date

	IF OBJECT_ID('tempdb.dbo.#tds_financials') IS NOT NULL
	DROP TABLE #tds_financials

		CREATE TABLE #tds_financials
		(
		[policy] VARCHAR(30),
		[rencnt] INT,
		[endcnt] INT,
		[riskgp] INT,
		[riskno] INT,
		[class] VARCHAR(10),
		[anlyc1] VARCHAR(10),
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
		[new_transaction_date] DATETIME ,
		[rd1] varchar(10),
		[rd2] varchar(10),
		[TransactionRef1] varchar(30),
		[TransactionRef2] varchar(30),
		[TransactionRef3] varchar(30),
		TransactionBranchCode VARCHAR(20),
		stamp_duty NUMERIC(17,2),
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
				,p.policy + '_' + CAST(p.rencnt AS VARCHAR(10)) + '_'+ ISNULL(RTRIM(r.class),'0') + '_' + ISNULL(NULLIF(RTRIM(r.prfcde),''),'0') AS PolicySectionDetailCode
				,trn_d.kalido_join_date AS trn_kalido_join_date
				,trn_d.kalido_join_date AS ent_kalido_join_date
				,com_d.kalido_join_date AS com_kalido_join_date
				,exp_d.kalido_join_date AS exp_kalido_join_date
				,CAST(p.trndat AS DATE) AS trndat
				,CASE WHEN SUBSTRING(p.acno1,1,1) IN ('A','M','Y','Z') AND x.crper != 90 THEN DATEADD(dd,60,CAST(a.trndat AS DATE) ) 
					  ELSE DATEADD(dd,90,CAST(a.trndat AS DATE) ) END AS settlementduedate
				,cy.CurrencyCode
				,com_d.sql_date AS EarningsStart
				,exp_d.sql_date AS EarningsEnd
				,DATEDIFF(DAY,com_d.sql_date, exp_d.sql_date) AS TotalEarningDays
				,lob.SectionCode AS LineOfBusinessCode
				,lob.SectionName AS LineOfBusiness
				,p.curbil
				,p.curate
				,r.prem_r * isnull((a.prem/SUM(NULLIF(a.prem,0)) OVER(PARTITION BY a.policy,a.rencnt,a.endcnt,r.riskgp,r.riskno ) ),0)  AS prem_r 
				,r.com1_r * isnull((a.comm/SUM(NULLIF(a.comm,0)) OVER(PARTITION BY a.policy,a.rencnt,a.endcnt,r.riskgp,r.riskno ) ),0)  AS com1_r 
				,r.com2_r * isnull((a.comm/SUM(NULLIF(a.comm,0)) OVER(PARTITION BY a.policy,a.rencnt,a.endcnt,r.riskgp,r.riskno ) ),0)  AS com2_r 
				,r.com3_r * isnull((a.comm/SUM(NULLIF(a.comm,0)) OVER(PARTITION BY a.policy,a.rencnt,a.endcnt,r.riskgp,r.riskno ) ),0)  AS com3_r 
				,r.com4_r * isnull((a.comm/SUM(NULLIF(a.comm,0)) OVER(PARTITION BY a.policy,a.rencnt,a.endcnt,r.riskgp,r.riskno ) ),0)  AS com4_r 
				--,r.prem_r
				--,r.com1_r
				--,r.com2_r
				--,r.com3_r
				--,r.com4_r
				,p.poltyp
				,l3.ProductDepartmentCode
				,'PAU' + ISNULL(pa.agent ,'') AS agent
				,'PAU' + ISNULL(pa.insref ,'') + '_' + LTRIM(RTRIM(pa.name1)) AS insref 
				,p.dir_ri
				,ex.ExchangeRate
				,apd.kalido_join_date AS acc_kalido_join_date
				,apd.accounting_period_date
				,trn_d_ins.sql_date AS new_transaction_date
				,NULLIF(r.rd1,'') AS rd1
				,NULLIF(r.rd2,'') AS rd2
				,ISNULL(p.trty11,'') + '_' + ISNULL(p.docno1,'') + '_' + p.acno1 AS TransactionRef1
				,ISNULL(p.trty12,'') + '_' + ISNULL(p.docno2,'') + '_' + p.acno2 AS TransactionRef2
				,ISNULL(p.trty13,'') + '_' + ISNULL(p.docno3,'') + '_' + p.acno3 AS TransactionRef3
				,CASE WHEN p.branch = 'SY' THEN 'AUS'
					 --WHEN p.branch = '???' THEN 'BRISBANE'-- Brisbane branch not set up in Premium AU yet
					 ELSE '-9999'
				END AS TransactionBranchCode
				,r.rstp_r * ISNULL((a.stamp/SUM(NULLIF(a.stamp,0)) OVER(PARTITION BY a.policy,a.rencnt,a.endcnt) ),0)  AS stamp_duty 
				--,r.rstp_r AS stamp_duty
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
				a.insno 
				,a.trnty1+'_'+ a.docno+ '_' + a.acno 
		FROM
				AW_SRC.premium_australia.uwm100 AS p 
				INNER JOIN EDW_Staging.premium_au.policy_postacquisition pa		ON p.policy = pa.policy AND p.rencnt = pa.rencnt
				LEFT JOIN AW_SRC.premium_australia.uwm120 AS r					ON p.policy = r.policy AND p.rencnt = r.rencnt AND p.endcnt = r.endcnt
				LEFT JOIN AW_SRC.premium_australia.xmm016 c						ON c.class = r.class
				LEFT JOIN DM_DataStandard.premium.CurrencyMap cy				ON cy.PremiumCurrencyCode = p.curbil
				
				LEFT JOIN DM_DataStandard.premium.map_premium_lob lob			ON ISNULL(c.class,r.class)=lob.SectionCode AND lob.source_key = 18
				LEFT JOIN etl.dbo.day ent_d ON ent_d.sql_date = p.entdat
				LEFT JOIN etl.dbo.day trn_d ON trn_d.sql_date = p.trndat
				--handle date for 'CCA','CCC','CCS', where comdat and expdat are NULLs
				LEFT JOIN etl.dbo.day com_d ON com_d.sql_date = ISNULL((CASE WHEN p.endcnt=0 THEN p.comdat ELSE p.enddat end),p.trndat)
				LEFT JOIN etl.dbo.day exp_d ON exp_d.sql_date = (CASE WHEN comdat IS NULL THEN DATEADD(MONTH,3,p.trndat) ELSE p.expdat END)
				CROSS APPLY AW_STG.dbo.get_transaction_date_edw2 (trn_d.sql_date , '1900-01-01 00:00:00.000') ap
				LEFT JOIN EDW_PREPROD.dbo.accounting_periods apd				ON apd.accounting_period_key = ap.accounting_period_key
				LEFT JOIN EDW_PREPROD.dbo.LOOKUP_GENIUS_CURRENCYRATES ex		ON ex.CurrencyCode = 'AUD' AND ex.JoinMonth = apd.accounting_period_code
				LEFT JOIN DM_DataStandard.premium.map_sectiondetail_lob_au AS l3	ON l3.class = r.class
				LEFT JOIN AW_SRC.premium_australia.xmm600 AS x ON x.acno = p.acno1
				JOIN aw_src.premium_singapore.acm001 AS a ON a.policy = p.policy AND a.rencnt =p.rencnt AND a.endcnt = p.endcnt AND a.instot=p.instot AND a.acno=p.acno1 AND a.trnty1 = p.trty11
				LEFT JOIN etl.dbo.day trn_d_ins ON trn_d_ins.sql_date = a.trndat
		WHERE	1=1 
				--AND ISNULL(p.deleted_flag,0) = 0
				--AND ISNULL(r.deleted_flag,0) = 0
				AND p.releas = 1
				AND CAST(p.trndat AS DATE) >= GETDATE()-@days_tostage
				AND p.instot>1		


	DELETE FROM EDW_Staging.premium_au.tds_financials WHERE RevenueCode  NOT IN ('GSA','GBD') AND StatsSecSeq <>'0'

    -------------------------------------------- Premium (Direct) --------------------------------------------
    INSERT  INTO EDW_Staging.premium_au.tds_financials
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
					SELECT  				 
								 'dummy code' AS PolicyCoverageCode
								,'dummy code' AS RIPolicyCoverageCode
								,t.PolicySectionDetailCode AS PolicySectionDetailCode
								,'-9999' AS RIPolicySectionDetailCode
								,t.new_transaction_date  AS Time_TransactionDate --revised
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
								,TransactionBranchCode
								,t.agent  AS TransactionBrokerCode
								,'AWOZ' AS TransactionInsurerCode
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
								,0.85 AS ICP
								,'Gross' AS ICPFlag
								,LEFT(t.trn_kalido_join_date, 7) AS Time_AdjustedAccountingPeriod
								,t.policy + '_' + CAST(t.rencnt AS VARCHAR(3)) AS policy_code
								,1 AS loaded_by_subquery
								,@source_key AS source_key
								,ISNULL(t.ProductDepartmentCode,'-9999') AS transaction_product_dept_code								
								,'AUD' AS reporting_currency_code_1
								,NULL AS reporting_currency_code_2
								,CASE WHEN t.CurrencyCode = 'AUD' THEN 1 ELSE t.curate END AS reporting_currency_rate_1
								,NULL AS reporting_currency_rate_2
								,t.rd1 AS REINSDESIGNATIONCODE1
								,t.rd2 AS REINSDESIGNATIONCODE2
						FROM
								#tds_financials t
						WHERE	(CASE WHEN t.dir_ri = 1 THEN t.prem_r + t.com2_r ELSE t.prem_r END) != 0.00 

    SET @vn_rows_processed = @vn_rows_processed + ROWCOUNT_BIG();

	INSERT  INTO EDW_Staging.premium_au.tds_financials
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
								,t.new_transaction_date  AS Time_TransactionDate --revised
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
								,TransactionBranchCode
								,t.agent  AS TransactionBrokerCode
								,'AWOZ' AS TransactionInsurerCode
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
								,@source_key AS source_key
								,ISNULL(t.ProductDepartmentCode,'-9999') AS transaction_product_dept_code								
								,'AUD' AS reporting_currency_code_1
								,NULL AS reporting_currency_code_2
								,CASE WHEN t.CurrencyCode = 'AUD' THEN 1 ELSE t.curate END AS reporting_currency_rate_1
								,NULL AS reporting_currency_rate_2
								,t.rd1 AS REINSDESIGNATIONCODE1
								,t.rd2 AS REINSDESIGNATIONCODE2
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
								,t.new_transaction_date  AS Time_TransactionDate --revised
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
								,TransactionBranchCode
								,t.agent  AS TransactionBrokerCode
								,'AWOZ' AS TransactionInsurerCode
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
								,0.85 AS ICP
								,'Gross' AS ICPFlag
								,LEFT(t.trn_kalido_join_date, 7) AS Time_AdjustedAccountingPeriod
								,t.policy + '_' + CAST(t.rencnt AS VARCHAR(3)) AS policy_code
								,3 AS loaded_by_subquery
								,@source_key AS source_key
								,ISNULL(t.ProductDepartmentCode,'-9999') AS transaction_product_dept_code								
								,'AUD' AS reporting_currency_code_1
								,NULL AS reporting_currency_code_2
								,CASE WHEN t.CurrencyCode = 'AUD' THEN 1 ELSE t.curate END AS reporting_currency_rate_1
								,NULL AS reporting_currency_rate_2
								,t.rd1 AS REINSDESIGNATIONCODE1
								,t.rd2 AS REINSDESIGNATIONCODE2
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
								,t.new_transaction_date  AS Time_TransactionDate --revised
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
								,TransactionBranchCode
								,t.agent  AS TransactionBrokerCode
								,'AWOZ' AS TransactionInsurerCode
								,t.insref TransactionAssuredCode
								,'-9999' AS NarrativeGroupCode
								,'Commission' AS TransDesc
								,t.TransactionRef2 AS TransactionRef1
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
								,0.85 AS ICP
								,'Gross' AS ICPFlag
								,LEFT(t.trn_kalido_join_date, 7) AS Time_AdjustedAccountingPeriod
								,t.policy + '_' + CAST(t.rencnt AS VARCHAR(3)) AS policy_code
								,4 AS loaded_by_subquery
								,@source_key AS source_key
								,ISNULL(t.ProductDepartmentCode,'-9999') AS transaction_product_dept_code								
								,'AUD' AS reporting_currency_code_1
								,NULL AS reporting_currency_code_2
								,CASE WHEN t.CurrencyCode = 'AUD' THEN 1 ELSE t.curate END AS reporting_currency_rate_1
								,NULL AS reporting_currency_rate_2
								,t.rd1 AS REINSDESIGNATIONCODE1
								,t.rd2 AS REINSDESIGNATIONCODE2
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
								,t.new_transaction_date  AS Time_TransactionDate --revised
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
								,TransactionBranchCode
								,t.agent  AS TransactionBrokerCode
								,'AWOZ' AS TransactionInsurerCode
								,t.insref TransactionAssuredCode
								,'-9999' AS NarrativeGroupCode
								,'Commission' AS TransDesc
								,t.TransactionRef3 AS TransactionRef1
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
								,0.85 AS ICP
								,'Gross' AS ICPFlag
								,LEFT(t.trn_kalido_join_date, 7) AS Time_AdjustedAccountingPeriod
								,t.policy + '_' + CAST(t.rencnt AS VARCHAR(3)) AS policy_code
								,5 AS loaded_by_subquery
								,@source_key AS source_key
								,ISNULL(t.ProductDepartmentCode,'-9999') AS transaction_product_dept_code								
								,'AUD' AS reporting_currency_code_1
								,NULL AS reporting_currency_code_2
								,CASE WHEN t.CurrencyCode = 'AUD' THEN 1 ELSE t.curate END AS reporting_currency_rate_1
								,NULL AS reporting_currency_rate_2
								,t.rd1 AS REINSDESIGNATIONCODE1
								,t.rd2 AS REINSDESIGNATIONCODE2
						FROM
								#tds_financials t
						WHERE	t.com4_r != 0.00
						
						UNION ALL
                        
						--stamp duty rows--
						SELECT  				 
								 'dummy code' AS PolicyCoverageCode
								,'dummy code' AS RIPolicyCoverageCode
								,t.PolicySectionDetailCode AS PolicySectionDetailCode
								,'-9999' AS RIPolicySectionDetailCode
								,t.new_transaction_date  AS Time_TransactionDate --revised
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
								,'NSW' AS RevenueCode
								,t.CurrencyCode AS OrigCurrencyCode
								,'1' AS GrossRICode
								,'-9999' AS PremiumFlag
								,'3' AS AccumulationSequence
								,t.stamp_duty AS TransactionAmount
								,t.stamp_duty * (CASE WHEN t.CurrencyCode = 'USD' THEN 1 ELSE t.curate * t.ExchangeRate END)  AS TransactionAmountUSD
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
								,TransactionBranchCode
								,t.agent  AS TransactionBrokerCode
								,'AWOZ' AS TransactionInsurerCode
								,t.insref TransactionAssuredCode
								,'-9999' AS NarrativeGroupCode
								,'Stamp Duty' AS TransDesc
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
								,0.85 AS ICP
								,'Gross' AS ICPFlag
								,LEFT(t.trn_kalido_join_date, 7) AS Time_AdjustedAccountingPeriod
								,t.policy + '_' + CAST(t.rencnt AS VARCHAR(3)) AS policy_code
								,6 AS loaded_by_subquery
								,@source_key AS source_key
								,ISNULL(t.ProductDepartmentCode,'-9999') AS transaction_product_dept_code								
								,'AUD' AS reporting_currency_code_1
								,NULL AS reporting_currency_code_2
								,CASE WHEN t.CurrencyCode = 'AUD' THEN 1 ELSE t.curate END AS reporting_currency_rate_1
								,NULL AS reporting_currency_rate_2
								,t.rd1 AS REINSDESIGNATIONCODE1
								,t.rd2 AS REINSDESIGNATIONCODE2
						FROM	#tds_financials t
						WHERE	t.stamp_duty != 0.00    
    
	SET @vn_rows_processed = @vn_rows_processed + ROWCOUNT_BIG();
	
	--clean old data from staging
		DELETE FROM EDW_Staging.premium_au.tds_financials WHERE Time_AccountingPeriod <> @acc_period_date AND  RevenueCode  NOT IN ('GSA','GBD')
			AND StatsSecSeq <>'0'

    /* remove spaces if any in the codes */
    UPDATE	EDW_Staging.premium_au.tds_financials
	SET		PolicySectionDetailCode = REPLACE(PolicySectionDetailCode, ' ', ''),
			Policy_code = REPLACE(policy_code, ' ', ''),
			RIPolicySectionDetailCode = REPLACE(RIPolicySectionDetailCode, ' ', '')
	WHERE	source_key = @source_key
	AND RevenueCode  NOT IN ('GSA','GBD') AND StatsSecSeq <>'0'

	UPDATE STATISTICS EDW_Staging.premium_au.tds_financials;

    /*earnings start and end date clean up*/
    UPDATE	A
    SET		A.EarningsStart = ISNULL(A.EarningsStart,B.PolicyInceptionDate),
			A.EarningsEnd	= ISNULL(A.EarningsEnd, B.PolicyExpiryDate)
    FROM	EDW_Staging.premium_au.tds_financials A
			INNER JOIN EDW_Staging.premium_au.policy B ON B.source_key = A.source_key AND a.policy_code = b.PolicyCode
    WHERE	(A.EarningsStart IS NULL or A.EarningsEnd IS NULL)
			AND a.source_key = @source_key
	AND RevenueCode  NOT IN ('GSA','GBD') AND StatsSecSeq <>'0'		

    UPDATE	t 
    SET		TotalEarningDays = DATEDIFF(DAY, EarningsStart, EarningsEnd),
			t.ICP = CASE WHEN t.TransactionInsurerCode = 'AWOZ' 
						 THEN 0.85 
						 ELSE 0.00 
					END
	FROM	EDW_Staging.premium_au.tds_financials t 
			INNER JOIN EDW_Staging.premium_au.policy p ON p.PolicyCode = t.policy_code
    WHERE	t.source_key = @source_key
		AND RevenueCode  NOT IN ('GSA','GBD') AND StatsSecSeq <>'0'

    --Update Earning EndDate for Cancelled Policies, whose End date is less than Start Date
    UPDATE A
    SET A.EarningsEnd = A.EarningsStart,
        A.TotalEarningDays = 0
    FROM EDW_Staging.premium_au.tds_financials A
        INNER JOIN
        (
            SELECT PolicyCode
            FROM EDW_Staging.premium_au.policy
            WHERE PolicyStatusCode = 'CA'
        ) B
            ON A.policy_code = B.PolicyCode
    WHERE A.TotalEarningDays < 0
          AND source_key = @source_key
		  	AND RevenueCode  NOT IN ('GSA','GBD') AND StatsSecSeq <>'0'
		  

    UPDATE EDW_Staging.premium_au.tds_financials
    SET TotalEarningDays = -1
    WHERE TotalEarningDays = '*'
          AND source_key = @source_key
		  	AND RevenueCode  NOT IN ('GSA','GBD') AND StatsSecSeq <>'0'

   
    /* applying audit number logic */
    UPDATE	EDW_Staging.premium_au.tds_financials
    SET		AuditNumber = CAST(HASHBYTES(
                                        'MD5',
                                        CONCAT(
                                                  PolicySectionDetailCode,
                                                  RIPolicySectionDetailCode,
                                                  Participant_MajorParticipantCode,
                                                  CONVERT(VARCHAR(20), TransactionAmount),
                                                  RevenueCode,
                                                  TransactionRef2,
                                                  Time_EntryDate --Entry is the actual trndat in source
													,StatsSecSeq
												  ,StatsHeaderSeq
                                              )
                                    ) AS VARCHAR(32)),
			concatenated_audit_string = CAST(CONCAT(
                                                   PolicySectionDetailCode,'_',
                                                   RIPolicySectionDetailCode,'_',
                                                   Participant_MajorParticipantCode,'_',
                                                   CONVERT(VARCHAR(20), TransactionAmount),'_',
                                                   RevenueCode,'_',
                                                   TransactionRef2,'_',
                                                   Time_EntryDate,'_',
													StatsSecSeq,'_',
													StatsHeaderSeq
                                               ) AS VARCHAR(500))
    WHERE	source_key = @source_key
		AND RevenueCode  NOT IN ('GSA','GBD') AND StatsSecSeq <>'0'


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

