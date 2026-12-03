-- Database: EDW_Staging
-- Schema: premium_sg
-- Procedure: usp_load_tds_financial_gst_installment





CREATE   PROCEDURE [premium_sg].[usp_load_tds_financial_gst_installment]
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
        WHERE   source_name = 'PREMIUM SINGAPORE';
		
		/*Get the max available currency exchange rate date*/
		DECLARE @max_available_rate_date VARCHAR(10); 
		SELECT  @max_available_rate_date = MAX(JoinMonth)
		FROM    EDW_PREPROD..LOOKUP_GENIUS_CURRENCYRATES;
		
		--get maximum available rate --This is to avoid NULL entries in FX due to genius 1st day missing rates
		DECLARE @max_available_rate [DECIMAL] (15, 8)
		SELECT @max_available_rate = ExchangeRate
		FROM EDW_PREPROD.dbo.LOOKUP_GENIUS_CURRENCYRATES 
		WHERE CurrencyCode ='SGD' 
		AND JoinMonth = @max_available_rate_date

		--get only current accounting period
		DECLARE @acc_period_date VARCHAR(10) 
		SELECT TOP 1 @acc_period_date= ac.kalido_join_date 
		FROM EDW_PREPROD.dbo.accounting_periods AS ac
				JOIN EDW_PREPROD.dbo.partition_manager AS p 
							ON ac.accounting_period_date = p.current_partition_date
							 

		IF OBJECT_ID('tempdb..#tds_financials') IS NOT NULL
		DROP TABLE #tds_financials

		CREATE TABLE #tds_financials
		(
		[policy] VARCHAR(30),
		[rencnt] INT,
		[endcnt] INT,
		--[riskgp] INT,
		--[riskno] INT,
		--[class] VARCHAR(10),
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
		[prem_g] NUMERIC(17, 2),
		[com_g] NUMERIC(17, 2),
		[gstrat] NUMERIC(17, 8),
		[poltyp] VARCHAR(10),
		[ProductDepartmentCode] VARCHAR(50) NOT NULL,
		[agent] VARCHAR(30),
		[insref] VARCHAR(100),
		[dir_ri] BIT,
		[ExchangeRate] NUMERIC(15,8),
		[acc_kalido_join_date] VARCHAR(10),
		[accounting_period_date] DATETIME ,
		[new_transaction_date] DATETIME ,
		[REINSDESIGNATIONCODE1] VARCHAR(20),
		[REINSDESIGNATIONCODE2] VARCHAR(20),
		TransactionRef1 VARCHAR(30),
		SettlementDueDate VARCHAR(10),
		[TransactionType] VARCHAR(30),
		instot  NUMERIC(15,0),
		insno  NUMERIC(15,0),
		TransactionRef1_Installment VARCHAR(30)
		)

		CREATE INDEX tmp_tds_financials ON #tds_financials(policy,rencnt);

		INSERT INTO #tds_financials
		--Prem & Commission GST 
		SELECT   p.policy
				,p.rencnt
				,p.endcnt
				--,r.riskgp
				--,r.riskno
				--,r.class
				,p.policy + '_' + CAST(p.rencnt AS VARCHAR(10))+'_'+ISNULL(sect_det.class,'')+'_'+ISNULL(sect_det.profitcenter,'') AS PolicySectionDetailCode
				,trn_d.kalido_join_date AS trn_kalido_join_date
				,trn_d.kalido_join_date AS ent_kalido_join_date
				,com_d.kalido_join_date AS com_kalido_join_date
				,exp_d.kalido_join_date AS exp_kalido_join_date
				,CAST(p.trndat AS DATE) AS trndat
				,cy.CurrencyCode
				,com_d.sql_date AS EarningsStart
				,exp_d.sql_date AS EarningsEnd
				,DATEDIFF(DAY,com_d.sql_date, exp_d.sql_date) AS TotalEarningDays
				,ISNULL(lob.EDWSectionCode,'-9999') AS LineOfBusinessCode
				,lob.SectionName AS LineOfBusiness
				,p.curbil
                ,p.curate
				,p.prem_g * ISNULL((a.prem_g/SUM(NULLIF(a.prem_g,0)) OVER(PARTITION BY a.policy,a.rencnt,a.endcnt ) ),0)  AS prem_g 
				,(p.com1_g + p.com3_g + p.com4_g) * ISNULL((a.comm_g/SUM(NULLIF(a.comm_g,0)) OVER(PARTITION BY a.policy,a.rencnt,a.endcnt ) ),0)  AS com_g
                --,p.prem_g
                --,(p.com1_g + p.com3_g + p.com4_g) AS com_g
				,p.gstrat
				,p.poltyp
				,ISNULL(sect_det.ProductDepartmentCode,'-9999') AS ProductDepartmentCode
				,'PSG' + ISNULL(pa.agent ,'') AS agent
				,'PSG' + ISNULL(pa.insref ,'') + '_' + LTRIM(RTRIM(pa.name1)) AS insref 
				,p.dir_ri
				,ISNULL(ex.ExchangeRate,@max_available_rate) AS ExchangeRate
				,apd.kalido_join_date AS acc_kalido_join_date
				,apd.accounting_period_date
				,trn_d_ins.sql_date AS new_transaction_date
				,NULL AS REINSDESIGNATIONCODE1
				,NULL AS REINSDESIGNATIONCODE2
				,p.trty11 +'_'+ p.docno1 + '_' + p.acno1 AS TransactionRef1
				,CASE WHEN LEFT(p.acno1,1) IN ('A','M','Y','Z') AND x.acno IS NOT NULL AND ISNULL(x.crper,0) != 90 THEN DATEADD(DAY,60,a.trndat) 
					  ELSE DATEADD(DAY,90,a.trndat) END AS SettlementDueDate
				,ISNULL(p.trty11+p.tranty,'PRM') AS TransactionType
				,p.instot
				,a.insno
				,a.trnty1+'_'+ a.docno+ '_' + a.acno
		FROM
				AW_SRC.premium_singapore.uwm100 AS p 
				INNER JOIN EDW_Staging.premium_sg.policy_postacquisition pa ON p.policy = pa.policy AND p.rencnt = pa.rencnt 
				LEFT JOIN DM_DataStandard.premium.CurrencyMap cy ON cy.PremiumCurrencyCode = p.curbil
				LEFT JOIN etl.dbo.day ent_d ON ent_d.sql_date = p.entdat
				LEFT JOIN etl.dbo.day trn_d ON trn_d.sql_date = p.trndat
				--handle date for 'CCA','CCC','CCS', where comdat and expdat are NULLs
				LEFT JOIN etl.dbo.day com_d ON com_d.sql_date = ISNULL(pa.min_comdat,p.trndat)
				LEFT JOIN etl.dbo.day exp_d ON exp_d.sql_date = ISNULL(p.expdat,DATEADD(MONTH,12,p.trndat))
				CROSS APPLY AW_STG.dbo.get_transaction_date_edw2 (trn_d.sql_date , '1900-01-01 00:00:00.000') ap
				LEFT JOIN EDW_PREPROD.dbo.accounting_periods apd ON apd.accounting_period_key = ap.accounting_period_key
				LEFT JOIN EDW_PREPROD.dbo.LOOKUP_GENIUS_CURRENCYRATES ex ON ex.CurrencyCode = 'SGD' AND ex.JoinMonth = apd.accounting_period_code
				LEFT JOIN AW_SRC.premium_singapore.xmm600 x ON x.acno = p.acno1
				JOIN aw_src.premium_singapore.acm001 AS A ON A.policy = p.policy AND A.rencnt =p.rencnt AND A.endcnt = p.endcnt AND A.instot=p.instot AND a.acno=p.acno1 AND a.trnty1 = p.trty11
				LEFT JOIN etl.dbo.day trn_d_ins ON trn_d_ins.sql_date = a.trndat
				LEFT JOIN premium_sg.gst_section_detail AS g ON g.policy = p.policy + '_' + CAST(p.rencnt AS VARCHAR(10))
				LEFT JOIN DM_DataStandard.premium.map_premium_lob lob ON lob.source_key = 5 AND g.class=lob.SectionCode
				LEFT JOIN DM_DataStandard.premium.map_sectiondetail_lob sect_det ON lob.source_key = 5 AND g.class=sect_det.class AND g.prfcde=sect_det.profitcenter				
		WHERE	ISNULL(p.deleted_flag,0) = 0
				AND p.releas = 1
				AND (p.prem_g != 0 OR (p.com1_g + p.com3_g + p.com4_g) != 0)
				AND p.instot>1

				--clean up previous builds data--	        
				DELETE FROM EDW_Staging.premium_sg.tds_financials 
				WHERE RevenueCode  IN ('GSA','GBD')
				AND StatsSecSeq <>'0' AND GrossRICode ='1'
		
				INSERT  INTO EDW_Staging.premium_sg.tds_financials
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
				
						--GSA rows--
						SELECT  				 
								'forcing join at PSD' AS PolicyCoverageCode
								,'forcing join at PSD' AS RIPolicyCoverageCode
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
								,'GSA' AS RevenueCode
								,t.CurrencyCode AS OrigCurrencyCode
								,'1' AS GrossRICode
								,'-9999' AS PremiumFlag
								,'1' AS AccumulationSequence
								,t.prem_g  AS TransactionAmount
								,t.prem_g * (CASE WHEN t.CurrencyCode = 'USD' THEN 1 ELSE t.curate * t.ExchangeRate END)  AS TransactionAmountUSD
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
								,'SINGAST' AS TransactionBranchCode
								,t.agent  AS TransactionBrokerCode
								,'AWSP' AS TransactionInsurerCode
								,t.insref TransactionAssuredCode
								,'-9999' AS NarrativeGroupCode
								,'GST Premium' AS TransDesc
								,t.TransactionRef1 AS TransactionRef1
								,CAST(t.endcnt AS VARCHAR(3))  AS TransactionRef2
								,0.00 AS ClosedAmtOrig
								,0.00 AS ClosedAmtAcct
								,t.prem_g AS TotAllocAmtOrig
								,t.prem_g * (CASE WHEN t.CurrencyCode = 'USD' THEN 1 ELSE t.curate * t.ExchangeRate END) AS TotAllocAmtUSD
								,0.00 AS SettXDiffUSD
								,0.00 AS WriteOffOrig
								,0.00 AS WriteOffUSD
								,0.00 AS WriteOffSett
								,0.00 AS WriteOffSettCurr
								,t.SettlementDueDate AS SettlementDueDate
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
								,20 AS loaded_by_subquery
								,@source_key AS source_key
								,ISNULL(t.ProductDepartmentCode,'-9999') AS transaction_product_dept_code								
								,'SGD' AS reporting_currency_code_1
								,NULL AS reporting_currency_code_2
								,CASE WHEN t.CurrencyCode = 'SGD' THEN 1 ELSE t.curate END AS reporting_currency_rate_1
								,NULL AS reporting_currency_rate_2
								,REINSDESIGNATIONCODE1
								,REINSDESIGNATIONCODE2
						FROM
								#tds_financials t
						WHERE	t.prem_g <> 0.0 ;

						
				INSERT  INTO EDW_Staging.premium_sg.tds_financials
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
								'forcing join at PSD' AS PolicyCoverageCode
								,'forcing join at PSD' AS RIPolicyCoverageCode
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
								,'GBD' AS RevenueCode
								,t.CurrencyCode AS OrigCurrencyCode
								,'1' AS GrossRICode
								,'-9999' AS PremiumFlag
								,'2' AS AccumulationSequence
								,t.com_g AS TransactionAmount
								,t.com_g * (CASE WHEN t.CurrencyCode = 'USD' THEN 1 ELSE t.curate * t.ExchangeRate END)  AS TransactionAmountUSD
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
								--,CAST(t.instot AS VARCHAR(20))+'_'+CAST(t.insno AS VARCHAR(20)) AS StatsSecSeq
								,CONCAT(t.instot,'_',t.insno) AS StatsSecSeq
								,0 AS StatsAmtSeq
								,0 AS StatsPostingSeq
								,'-9999' AS OrigBrkrCode
								,'SINGAST' AS TransactionBranchCode
								,t.agent  AS TransactionBrokerCode
								,'AWSP' AS TransactionInsurerCode
								,t.insref TransactionAssuredCode
								,'-9999' AS NarrativeGroupCode
								,'GST Brokerage' AS TransDesc
								,t.TransactionRef1 AS TransactionRef1
								,CAST(t.endcnt AS VARCHAR(3))  AS TransactionRef2
								,0.00 AS ClosedAmtOrig
								,0.00 AS ClosedAmtAcct
								,t.com_g AS TotAllocAmtOrig
								,t.com_g * (CASE WHEN t.CurrencyCode = 'USD' THEN 1 ELSE t.curate * t.ExchangeRate END) AS TotAllocAmtUSD
								,0.00 AS SettXDiffUSD
								,0.00 AS WriteOffOrig
								,0.00 AS WriteOffUSD
								,0.00 AS WriteOffSett
								,0.00 AS WriteOffSettCurr
								,t.SettlementDueDate AS SettlementDueDate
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
								,20 AS loaded_by_subquery
								,@source_key AS source_key
								,ISNULL(t.ProductDepartmentCode,'-9999') AS transaction_product_dept_code								
								,'SGD' AS reporting_currency_code_1
								,NULL AS reporting_currency_code_2
								,CASE WHEN t.CurrencyCode = 'SGD' THEN 1 ELSE t.curate END AS reporting_currency_rate_1
								,NULL AS reporting_currency_rate_2
								,REINSDESIGNATIONCODE1
								,REINSDESIGNATIONCODE2
						FROM
								#tds_financials t
						WHERE	 t.com_g <> 0.0;

		
		DELETE FROM EDW_Staging.premium_sg.tds_financials WHERE TransactionAmount = 0.00 AND  RevenueCode  IN ('GSA','GBD')
				AND StatsSecSeq <>'0' AND GrossRICode ='1'

		--clean old data from staging
		DELETE FROM EDW_Staging.premium_sg.tds_financials WHERE Time_AccountingPeriod <> @acc_period_date AND  RevenueCode  IN ('GSA','GBD')
			AND StatsSecSeq <>'0' AND GrossRICode ='1' 

		--Generate Audit numbers--
        UPDATE  EDW_Staging.premium_sg.tds_financials
        SET     AuditNumber = CAST(HASHBYTES('MD5',
                                             CONCAT(PolicySectionDetailCode,
                                                    RIPolicySectionDetailCode,
                                                    Participant_MajorParticipantCode,
                                                    TransactionAmount,
                                                    RevenueCode,
                                                    TransactionRef2,
                                                    Time_EntryDate,
													StatsSecSeq,
													StatsHeaderSeq)) AS VARCHAR(32)),
				concatenated_audit_string = CONCAT(PolicySectionDetailCode,'_',
                                                    RIPolicySectionDetailCode,'_',
                                                    Participant_MajorParticipantCode,'_',
                                                    TransactionAmount,'_',
                                                    RevenueCode,'_',
                                                    TransactionRef2,'_',
                                                    Time_EntryDate,'_',
													StatsSecSeq,'_',
													StatsHeaderSeq)
		WHERE RevenueCode  IN ('GSA','GBD')
				AND StatsSecSeq <>'0' AND GrossRICode ='1'
		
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

