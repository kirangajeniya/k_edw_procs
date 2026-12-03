-- Database: EDW_Staging
-- Schema: premium_hk
-- Procedure: usp_load_TDS_Account


CREATE PROCEDURE [premium_hk].[usp_load_TDS_Account] (@period DATETIME = NULL)
AS
    SET NOCOUNT ON;
	
    DECLARE
		@vs_process_name			VARCHAR(100) ,
        @vn_last_processed_event_id	BIGINT ,
        @vn_max_event_id			BIGINT ,
        @vdt_process_start_datetime	DATETIME ,
        @vdt_process_end_datetime	DATETIME ,
        @vn_rows_processed			BIGINT ,
        @vdt_data_datetime			DATETIME ,
        @vs_user_message			VARCHAR(8000) ,
        @vn_error					INT ,
        @vn_error_severity			INT ,
        @vn_error_state				INT ,
        @vs_object_name				VARCHAR(50);

    SET @vn_error					= 0;
    SET @vs_process_name			= OBJECT_SCHEMA_NAME(@@PROCID) + '.' + OBJECT_NAME(@@PROCID);
    SET @vn_rows_processed			= 0;
    SET @vdt_process_start_datetime = CURRENT_TIMESTAMP;

    BEGIN TRY
	/* ************Clean up staging table*********** */
	TRUNCATE TABLE EDW_Staging.premium_hk.TDS_Account ;

    BEGIN TRANSACTION;
		/*--set Source key --*/
        DECLARE @source_key TINYINT;
        SELECT  @source_key = source_key
        FROM    Insight.dbo.sources
        WHERE   source_name = 'PREMIUM HONG KONG';
		
		/* ************Get or Set start end dates of the current period*********** */
		DECLARE @currentperiod DATETIME ;
		SELECT TOP 1 @currentperiod = current_partition_date FROM EDW_PREPROD.dbo.partition_manager
		SET @period = ISNULL(@period,@currentperiod)

		DECLARE	@startdate	DATE,
				@enddate	DATE
		SELECT	@startdate	= CONVERT(DATE,pap.accounting_period_close_date + 1) ,
				@enddate	= CONVERT(DATE,ap.accounting_period_close_date) 
		FROM	EDW_PREPROD.dbo.accounting_periods				AS ap 
				LEFT JOIN EDW_PREPROD.dbo.accounting_periods	AS pap	ON pap.accounting_period_date = DATEADD(MONTH,-1,ap.accounting_period_date)
		WHERE	ap.accounting_period_date = @period ;


		/* ************stage all cash elements*********** */
		IF OBJECT_ID('tempdb.dbo.#cash_data') IS NOT NULL
		DROP TABLE #cash_data;

		SELECT  
				a.ac1,a.ac2,a.ac3,a.ac4,a.ac5,a.ac6,a.ac7,
				a.amtl1,a.amtl2,a.amtl3,a.amtl4,a.amtl5,a.amtl6,
				a.amt1,a.amt2,a.amt3,a.amt4,a.amt5,a.amt6,
				a.insno,
				a.instot,
				a.netloc,
				a.netamt,
				a.trndat,
				CASE WHEN a.trangp = '2'		THEN 'CLM'
					 WHEN a.trangp IN ('3','4') THEN 'CSH'
					 ELSE 'UW' 
				END			AS CashTransactionType,
				a.prog,
				ISNULL(a.docno,'') AS docno,
				ISNULL(a.acno,'') AS acno,
				ISNULL(a.branch,'') AS branch,
				ISNULL(a.rencnt,'') AS rencnt,
				ISNULL(a.endcnt,'') AS endcnt,
				ISNULL(a.recno,'') AS recno,
				ISNULL(a.syid,'') AS syid,
				ISNULL(a.policy,'') AS policy,
				ISNULL(a.trnty1,'') AS trnty1,
				ISNULL(a.trnty2,'') AS trnty2,
				sg.itmdes	AS tgroup,
				s.itmdes	AS ttype,
				a.curcod,
				ISNULL(a.ref,'') AS ref,
				CASE WHEN a.trnty1 IN ('M','O','R','T') THEN '1'
                     WHEN a.trnty1 IN ('P','U') THEN '0'
                     WHEN a.trnty1 IN ('X','W')  THEN
                                        CASE WHEN s1.Sun6_AccountCode = '50301' THEN '0' ELSE '1' END
                     WHEN a.trnty1 IN ('Y','Z') THEN
                                        CASE WHEN a.acno IS NULL or x.acccod NOT IN ('1T','2T')  THEN '1' ELSE '0' END
				ELSE '1' END AS gross_ri,
				CAST('' AS VARCHAR(30)) AS TransRef2,
				CASE WHEN SUBSTRING(ISNULL(x.acno,0),1,1) IN ('A','M','Y','Z') AND x.acno IS NOT NULL AND ISNULL(x.crper,0) != 90 THEN DATEADD(DAY,60,a.trndat) 
					 ELSE DATEADD(DAY,90,a.trndat) END AS SettlementDueDate
		INTO    #cash_data
		FROM    AW_SRC.premium_hongkong.acm001_delta		AS a
				LEFT JOIN AW_SRC.premium_hongkong.sym100	AS s	ON s.itmcod = a.trnty1 AND s.tabcod = 'U002'
				LEFT JOIN AW_SRC.premium_hongkong.sym100	AS sg	ON sg.itmcod = a.trangp AND sg.tabcod = 'U003'
				LEFT JOIN AW_SRC.premium_hongkong.xmm600_delta AS x ON x.acno = a.acno AND x.archived = 0
				--LEFT JOIN AW_SRC.premium_hongkong.xmm022	AS x2	ON x2.acccod = x.acccod
				LEFT JOIN DM_DataStandard.premium.map_sun6_glcodes AS s1 ON s1.Premium_AccountCode = a.ac2 AND s1.source_key=7
		WHERE   a.trndat BETWEEN @startdate AND @enddate
				AND a.archived = 0
				AND a.trnty1 IN ('M','O','R','T','X','W','Z','Y')

		CREATE INDEX IX_docno_trnty1 ON #cash_data(docno,trnty1);
		
		/*
		-- =============================================
		-- update payable/recoverable flag
		-- =============================================

		UPDATE	cd
		SET		cd.TransRef2 = 'RIRECOVERY'
		FROM	#cash_data AS cd
		WHERE	cd.gross_ri = 0
				AND EXISTS (SELECT 1 FROM AW_SRC.premium_hongkong.acd001_delta AS mat 
							WHERE mat.acno = cd.acno AND mat.cdocno = cd.docno AND mat.ctrty1 = cd.trnty1 AND mat.entdat >= @startdate AND mat.trnty1 IN ('W','X'));			

		UPDATE	cd
		SET		cd.TransRef2 = 'RIPAYABLES'
		FROM	#cash_data AS cd
		WHERE	cd.gross_ri = 0
				AND NOT EXISTS (SELECT 1 FROM AW_SRC.premium_hongkong.acd001_delta AS mat 
								WHERE mat.acno = cd.acno AND mat.cdocno = cd.docno AND mat.ctrty1 = cd.trnty1 AND mat.entdat >= @startdate AND mat.trnty1 IN ('W','X'));
		*/


		-- =============================================
		-- Description: HK claim Map TransDesc columns in the Journal Type =1 
		-- =============================================
		;WITH TransClaim_YZ AS 
		(
		SELECT	ISNULL(a.trnty1,'')+'_'+ISNULL(a.docno,'')+'_'+isnull(a.acno,'') AS TRANS_REF1,
				'_Claim' AS TransDesc
		  FROM	AW_SRC.premium_hongkong.acm001_delta AS a
		 WHERE	a.trnty1 IN ( 'Y', 'Z' )
		    AND a.archived = 0 
		    AND a.trndat BETWEEN @startdate AND @enddate
			AND a.recno != ''
			AND NOT EXISTS (SELECT 1 FROM AW_SRC.premium_hongkong.acd001_delta AS a2 WHERE a.docno = a2.docno AND a.trnty1 = a2.trnty1 AND a.acno = a2.acno AND a2.archived = 0)
			AND (recno = 'VARIOUS' OR EXISTS (SELECT 1 FROM AW_SRC.premium_hongkong.clm100_delta AS c WHERE c.claim = a.recno AND c.archived = 0) )
		  )   
		  UPDATE cd
		     SET cd.ttype = cd.ttype+cyz.TransDesc
		    FROM #cash_data AS cd		  
				INNER JOIN TransClaim_YZ AS cyz ON cyz.TRANS_REF1 =cd.trnty1+'_'+cd.docno+'_'+cd.acno
			WHERE trnty1 IN ( 'Y', 'Z' )
			AND cd.recno != '';
		
		/*

		the below rules are discarded as per requirement changes from HK Finance

		-- =============================================
		-- Description: HK cash mapping rules
		-- remap the claim transactions
		-- =============================================
		UPDATE  cd
		SET     cd.ac1 = x.glac
		FROM    #cash_data AS cd
				LEFT JOIN AW_SRC.premium_hongkong.xmm309 x ON x.trnty1 = cd.trnty1
		WHERE   LEFT(cd.prog,1) = 'C' ;  
    
		UPDATE  cd
		SET     cd.ac1 = x.eglac
		FROM    #cash_data AS cd
				LEFT JOIN AW_SRC.premium_hongkong.xmm309 x ON x.trnty1 = cd.trnty1
				LEFT JOIN AW_SRC.premium_hongkong.clm100_delta AS c ON c.claim = cd.recno AND c.archived=0
		WHERE   LEFT(cd.prog,1) = 'C'
				AND c.claim IS NOT NULL
				AND c.dept NOT IN ('A','C','M','P','S','T');
		*/
				
		-- =============================================
		-- stage additional calculation for instalment
		-- =============================================
		IF OBJECT_ID('tempdb.dbo.#payables_installment') IS NOT NULL
		DROP TABLE #payables_installment;
		
		SELECT p.*
		  INTO #payables_installment
		  FROM (
				SELECT	a.trnty1 as trnty1_mstr, a.docno as docno_mstr, a.acno as acno_mstr, a.policy as policy_mstr, a.rencnt as rencnt_mstr, a.endcnt as endcnt_mstr,
						ba.trndat,ba.insno,ba.instot,ba.docno,ba.acno,ba.trnty1,ba.trnty2,ba.branch,ba.rencnt,ba.endcnt,ba.syid,ba.policy,/*ba.trangp*/g.itmdes as tgroup,
						ba.ac1,ba.ac2,ba.ac3,ba.ac4,ba.ac5,ba.ac6,ba.ac7,ba.amtl1,ba.amtl2,ba.amtl3,ba.amtl4,ba.amtl5,ba.amtl6,ba.amt1,ba.amt2,ba.amt3,ba.amt4,ba.amt5,ba.amt6
				FROM (
					  SELECT a.trndat,insno,instot,a.docno,a.acno,a.trnty1,a.trnty2,a.branch,a.rencnt,a.endcnt,a.syid,a.policy
							,a.ac1,a.ac2,a.ac3,a.ac4,a.ac5,a.ac6,a.ac7,a.amtl1,a.amtl2,a.amtl3,a.amtl4,a.amtl5,a.amtl6,a.amt1,a.amt2,a.amt3,a.amt4,a.amt5,a.amt6
						FROM #cash_data a
					   WHERE a.tgroup = 'Premium & Commission'
							AND a.instot > 1
							AND a.insno <= 1
					  ) AS a
				INNER JOIN AW_SRC.premium_hongkong.acm001_delta AS ba	ON  ba.trnty1	= a.trnty1
																		AND ba.trnty2	= a.trnty2												
																		AND ba.branch	= a.branch
																		AND isnull(ba.syid,'') = a.syid
																		AND ba.acno		= a.acno
																		AND ba.policy	= a.policy
																		AND ba.rencnt	= a.rencnt
																		AND ba.endcnt	= a.endcnt
																		AND ba.docno	> a.docno 
																		AND ba.docno	= a.docno + ba.insno -1
				 LEFT JOIN AW_SRC.premium_hongkong.sym100		AS g	ON  g.itmcod = ba.trangp
				WHERE ba.archived = 0
				  AND g.tabcod = 'U003'
				) AS p
		;
				
		-- =============================================
		-- Stage Payments & Receipts, 10514 & 26419(gross losses)
		-- =============================================

		INSERT	INTO EDW_Staging.premium_hk.TDS_Account 
				(
				PolicySectionDetailCode	,
				RIPolicySectionDetailCode ,
				Time_TransactionDate	,
				Time_AccountingDate	,
				Time_ReportingDate	,
				Time_EntryDate	,
				Time_AccountedFromDate	,
				Time_AccountedToDate	,
				Time_AccountingPeriod	,
				Time_GeniusTransactionDate	,
				Participant_MinorParticipantCode	,
				JournalTypeCode	,
				TransactionTypeCode	,
				OrigCurrencyCode	,
				GrossRICode	,
				AccountMaster	,
				SettlementExchangeDifferenceUSD	,
				TotAllocAmtOrig	,
				TotAllocAmtUSD	,
				ClosedAmountOrig	,
				ClosedAmountUSD	,
				SettlementDueDate	,
				Trans_Origin	,
				PayeeCode	,
				TransDesc	,
				AllocationStatus	,
				TransactionBranchCode	,
				TransactionBrokerCode	,
				TransactionInsurerCode	,
				TransactionAssuredCode	,
				NarrativeGroupCode	,
				TransactionRef1	,
				TransactionRef2	,
				CashTransactionType	,
				source_key ,
				ExchangeRate ,
				transaction_reference ,
				loaded_by_subquery ,
				voucher_reference ,
				reporting_currency_code_1,
				reporting_currency_rate_1,
				reporting_currency_code_2,
				reporting_currency_rate_2
				)
		SELECT	
				'-9999'							AS PolicySectionDetailCode,
				'-9999'							AS RIPolicySectionDetailCode ,
				CONVERT(DATE,ce.trndat)			AS Time_TransactionDate ,
				(LEFT(d.kalido_join_date,7) + 'D01') AS Time_AccountingDate ,
				d.kalido_join_date				AS Time_ReportingDate ,
				d.kalido_join_date				AS Time_EntryDate ,
				'1900M01D01'					AS Time_AccountedFromDate ,
				'1900M01D01'					AS Time_AccountedToDate ,
				ap2.kalido_join_date			AS Time_AccountingPeriod ,
				CONVERT(DATETIME2,ce.trndat)	AS Time_GeniusTransactionDate ,
				'-9999'							AS Participant_MinorParticipantCode ,
				'1'								AS JournalTypeCode ,
				'CSH'							AS TransactionTypeCode ,
				cm.CurrencyCode					AS OrigCurrencyCode ,
				ce.gross_ri					    AS GrossRICode ,
				ISNULL('PHK'+s1.Sun6_AccountCode,'-9999')			AS AccountMaster ,
				NULL							AS [SettlementExchangeDifferenceUSD] ,
				
				CONVERT(MONEY, 0)				AS TotAllocAmtOrig ,
				CONVERT(MONEY, 0)				AS TotAllocAmtUSD ,
				
				CONVERT(MONEY,ce.netamt)		AS ClosedAmountOrig ,
				CASE WHEN s1.Sun6_AccountCode IN ('10514')
					 THEN CONVERT(MONEY,-ce.amt1)
					 --THEN CONVERT(MONEY, -ce.netamt * fx.ExchangeRate)
					 ELSE CONVERT(MONEY, ce.netloc * fxs.ExchangeRate)
				END								AS ClosedAmountUSD ,
				ce.SettlementDueDate			AS SettlementDueDate ,
				'Q'								AS Trans_Origin ,
				'-9999'							AS PayeeCode ,
				LEFT(ce.ttype, 30)				AS TransDesc ,
				'2'								AS AllocationStatus ,
				'HNGKAST'						AS TransactionBranchCode ,
				'-9999'/*ISNULL('PHK'+ce.acno,'-9999')*/			AS TransactionBrokerCode , 
				'AWAS'							AS TransactionInsuredCode ,
				'-9999'							AS TransactionAssuredCode ,
				'-9999'							AS NarrativeGroupCode ,
				CONCAT(ce.trnty1,'_',ce.docno,'_',ISNULL(ce.acno,''))			AS Transref1 ,
				TransRef2						AS Transref2 ,
				ce.CashTransactionType			AS CashTransactionType ,
				@source_key						AS source_key ,
				IIF(cm.CurrencyCode = 'USD', 1, fx.ExchangeRate)	AS ExchangeRate ,
				''								AS transaction_reference ,
				1								AS loaded_by_subquery ,
				ce.docno						AS voucher_reference ,
				'HKD'							AS reporting_currency_code_1,
				(CASE WHEN cm.CurrencyCode = 'HKD' THEN  1 ELSE ce.netloc/ce.netamt END ) AS reporting_currency_rate_1,
				NULL							AS reporting_currency_code_2,
				NULL							AS reporting_currency_rate_2
		FROM	#cash_data												AS ce
				INNER JOIN etl.dbo.day									AS d	ON d.sql_date = ce.trndat
				CROSS APPLY AW_STG.dbo.get_transaction_date_edw2 (ce.trndat,'1900-01-01')	AS ap
				LEFT JOIN EDW_PREPROD.dbo.accounting_periods			AS ap2	ON ap2.accounting_period_key = ap.accounting_period_key
				LEFT JOIN DM_DataStandard.premium.CurrencyMap			AS cm	ON cm.PremiumCurrencyCode = ce.curcod
				LEFT JOIN EDW_PREPROD.dbo.LOOKUP_GENIUS_CURRENCYRATES	AS fx	ON fx.CurrencyCode = cm.CurrencyCode COLLATE DATABASE_DEFAULT AND fx.JoinMonth = ap2.accounting_period_code
				LEFT JOIN EDW_PREPROD.dbo.LOOKUP_GENIUS_CURRENCYRATES	AS fxs	ON fxs.CurrencyCode = 'HKD' AND fxs.JoinMonth = ap2.accounting_period_code
				LEFT JOIN DM_DataStandard.premium.map_sun6_glcodes		AS s1	ON s1.Premium_AccountCode = ce.ac1 AND s1.source_key = @source_key
				LEFT JOIN DM_DataStandard.premium.map_sun6_glcodes		AS s2	ON s2.Premium_AccountCode = ce.ac2 AND s2.source_key = @source_key
		WHERE	ce.tgroup IN ('Payments','Receipts')
				AND (s1.Sun6_AccountCode = '10514'
					OR 
					(s1.Sun6_AccountCode IN ('10513','10516') AND s2.Sun6_AccountCode = '50101')) --claims

		UNION ALL		
        
		SELECT	
				'-9999'							AS PolicySectionDetailCode,
				'-9999'							AS RIPolicySectionDetailCode ,
				CONVERT(DATE,ce.trndat)			AS Time_TransactionDate ,
				(LEFT(d.kalido_join_date,7) + 'D01') AS Time_AccountingDate ,
				d.kalido_join_date				AS Time_ReportingDate ,
				d.kalido_join_date				AS Time_EntryDate ,
				'1900M01D01'					AS Time_AccountedFromDate ,
				'1900M01D01'					AS Time_AccountedToDate ,
				ap2.kalido_join_date			AS Time_AccountingPeriod ,
				CONVERT(DATETIME2,ce.trndat)	AS Time_GeniusTransactionDate ,
				'-9999'							AS Participant_MinorParticipantCode ,
				'1'								AS JournalTypeCode ,
				'CSH'							AS TransactionTypeCode ,
				cm.CurrencyCode					AS OrigCurrencyCode ,
				ce.gross_ri						AS GrossRICode ,
				ISNULL('PHK'+s1.Sun6_AccountCode,'-9999')			AS AccountMaster ,
				NULL							AS [SettlementExchangeDifferenceUSD] ,
				
				CONVERT(MONEY, 0)				AS TotAllocAmtOrig ,
				CONVERT(MONEY, 0)				AS TotAllocAmtUSD ,
				
				CONVERT(MONEY,ce.netamt)							AS ClosedAmountOrig ,
				CONVERT(MONEY,ce.netamt * fx.ExchangeRate)			AS ClosedAmountUSD ,
				ce.SettlementDueDate			AS SettlementDueDate ,
				'Q'								AS Trans_Origin ,
				'-9999'							AS PayeeCode ,
				LEFT(ce.ttype, 30)				AS TransDesc ,
				'2'								AS AllocationStatus ,
				'HNGKAST'						AS TransactionBranchCode ,
				'-9999'/*ISNULL('PHK'+ce.acno,'-9999')*/			AS TransactionBrokerCode , 
				'AWAS'							AS TransactionInsuredCode ,
				'-9999'							AS TransactionAssuredCode ,
				'-9999'							AS NarrativeGroupCode ,
				CONCAT(ce.trnty1,'_',ce.docno,'_',ISNULL(ce.acno,''))			AS Transref1 ,
				TransRef2						AS Transref2 ,
				ce.CashTransactionType			AS CashTransactionType ,
				@source_key						AS source_key ,
				IIF(cm.CurrencyCode = 'USD', 1, fx.ExchangeRate)	AS ExchangeRate ,
				''								AS transaction_reference ,
				2								AS loaded_by_subquery ,
				ce.docno						AS voucher_reference ,
				
				'HKD'							AS reporting_currency_code_1,
				(CASE WHEN cm.CurrencyCode = 'HKD' THEN  1 ELSE ce.netloc/ce.netamt END ) AS reporting_currency_rate_1,
				NULL							AS reporting_currency_code_2,
				NULL							AS reporting_currency_rate_2
		FROM	#cash_data												AS ce
				INNER JOIN etl.dbo.day									AS d	ON d.sql_date = ce.trndat
				CROSS APPLY AW_STG.dbo.get_transaction_date_edw2 (ce.trndat,'1900-01-01')	AS ap
				LEFT JOIN EDW_PREPROD.dbo.accounting_periods			AS ap2	ON ap2.accounting_period_key = ap.accounting_period_key
				LEFT JOIN DM_DataStandard.premium.CurrencyMap			AS cm	ON cm.PremiumCurrencyCode = ce.curcod
				LEFT JOIN EDW_PREPROD.dbo.LOOKUP_GENIUS_CURRENCYRATES	AS fx	ON fx.CurrencyCode = cm.CurrencyCode COLLATE DATABASE_DEFAULT AND fx.JoinMonth = ap2.accounting_period_code
				LEFT JOIN EDW_PREPROD.dbo.LOOKUP_GENIUS_CURRENCYRATES	AS fxs	ON fxs.CurrencyCode = 'HKD' AND fxs.JoinMonth = ap2.accounting_period_code
				LEFT JOIN DM_DataStandard.premium.map_sun6_glcodes		AS s1	ON s1.Premium_AccountCode = ce.ac1 AND s1.source_key = @source_key
				LEFT JOIN DM_DataStandard.premium.map_sun6_glcodes		AS s2	ON s2.Premium_AccountCode = ce.ac2 AND s2.source_key = @source_key
		WHERE	ce.tgroup IN ('Receipts','Payments')
				AND s1.Sun6_AccountCode IN ('10513','10516')
				AND s2.Sun6_AccountCode = '14001';

		
		-- =============================================
		-- Stage tax, fee & stamp, 26415
		-- =============================================
		;WITH	payables
		AS (
		SELECT  
				'26415' AS Sun6_AccountCode,
				a.trnty1, a.docno, a.acno, 
				a.trnty1 as trnty1_orig, a.docno as docno_orig, a.acno as acno_orig, a.insno,
				(CASE WHEN sun1.Sun6_AccountCode = '26415' THEN -a.amt1 ELSE 0 END +
				 CASE WHEN sun2.Sun6_AccountCode = '26415' THEN -a.amt2 ELSE 0 END +
				 CASE WHEN sun3.Sun6_AccountCode = '26415' THEN -a.amt3 ELSE 0 END +
				 CASE WHEN sun4.Sun6_AccountCode = '26415' THEN -a.amt4 ELSE 0 END +
				 CASE WHEN sun5.Sun6_AccountCode = '26415' THEN -a.amt5 ELSE 0 END + 
				 CASE WHEN sun6.Sun6_AccountCode = '26415' THEN -a.amt6 ELSE 0 END ) AS amt,
				(CASE WHEN sun1.Sun6_AccountCode = '26415' THEN -a.amtl1 ELSE 0 END +
				 CASE WHEN sun2.Sun6_AccountCode = '26415' THEN -a.amtl2 ELSE 0 END +
				 CASE WHEN sun3.Sun6_AccountCode = '26415' THEN -a.amtl3 ELSE 0 END +
				 CASE WHEN sun4.Sun6_AccountCode = '26415' THEN -a.amtl4 ELSE 0 END +
				 CASE WHEN sun5.Sun6_AccountCode = '26415' THEN -a.amtl5 ELSE 0 END + 
				 CASE WHEN sun6.Sun6_AccountCode = '26415' THEN -a.amtl6 ELSE 0 END ) AS amtl
		FROM    #cash_data AS a
				LEFT JOIN DM_DataStandard.premium.map_sun6_glcodes AS sun1 ON sun1.Premium_AccountCode = a.ac1 AND sun1.source_key = @source_key
				LEFT JOIN DM_DataStandard.premium.map_sun6_glcodes AS sun2 ON sun2.Premium_AccountCode = a.ac2 AND sun2.source_key = @source_key
				LEFT JOIN DM_DataStandard.premium.map_sun6_glcodes AS sun3 ON sun3.Premium_AccountCode = a.ac3 AND sun3.source_key = @source_key
				LEFT JOIN DM_DataStandard.premium.map_sun6_glcodes AS sun4 ON sun4.Premium_AccountCode = a.ac4 AND sun4.source_key = @source_key
				LEFT JOIN DM_DataStandard.premium.map_sun6_glcodes AS sun5 ON sun5.Premium_AccountCode = a.ac5 AND sun5.source_key = @source_key
				LEFT JOIN DM_DataStandard.premium.map_sun6_glcodes AS sun6 ON sun6.Premium_AccountCode = a.ac6 AND sun6.source_key = @source_key
		WHERE   a.tgroup = 'Premium & Commission' and insno <= 1
				AND (sun3.Sun6_AccountCode = '26415' OR sun4.Sun6_AccountCode = '26415' OR sun3.Sun6_AccountCode = '26415' 
					OR sun4.Sun6_AccountCode = '26415' OR sun5.Sun6_AccountCode = '26415' OR sun6.Sun6_AccountCode = '26415')
		
		UNION ALL
		
		SELECT  
				'26415' AS Sun6_AccountCode,
				/*a.trnty1,a.docno,a.acno,*/
				 a.trnty1_mstr,a.docno_mstr,a.acno_mstr, 
				 a.trnty1 as trnty1_orig, a.docno as docno_orig, a.acno as acno_orig, a.insno,
				(CASE WHEN sun1.Sun6_AccountCode = '26415' THEN -a.amt1 ELSE 0 END +
				 CASE WHEN sun2.Sun6_AccountCode = '26415' THEN -a.amt2 ELSE 0 END +
				 CASE WHEN sun3.Sun6_AccountCode = '26415' THEN -a.amt3 ELSE 0 END +
				 CASE WHEN sun4.Sun6_AccountCode = '26415' THEN -a.amt4 ELSE 0 END +
				 CASE WHEN sun5.Sun6_AccountCode = '26415' THEN -a.amt5 ELSE 0 END + 
				 CASE WHEN sun6.Sun6_AccountCode = '26415' THEN -a.amt6 ELSE 0 END ) AS amt,
				(CASE WHEN sun1.Sun6_AccountCode = '26415' THEN -a.amtl1 ELSE 0 END +
				 CASE WHEN sun2.Sun6_AccountCode = '26415' THEN -a.amtl2 ELSE 0 END +
				 CASE WHEN sun3.Sun6_AccountCode = '26415' THEN -a.amtl3 ELSE 0 END +
				 CASE WHEN sun4.Sun6_AccountCode = '26415' THEN -a.amtl4 ELSE 0 END +
				 CASE WHEN sun5.Sun6_AccountCode = '26415' THEN -a.amtl5 ELSE 0 END + 
				 CASE WHEN sun6.Sun6_AccountCode = '26415' THEN -a.amtl6 ELSE 0 END ) AS amtl
		FROM    #payables_installment AS a
				LEFT JOIN DM_DataStandard.premium.map_sun6_glcodes AS sun1 ON sun1.Premium_AccountCode = a.ac1 AND sun1.source_key = @source_key
				LEFT JOIN DM_DataStandard.premium.map_sun6_glcodes AS sun2 ON sun2.Premium_AccountCode = a.ac2 AND sun2.source_key = @source_key
				LEFT JOIN DM_DataStandard.premium.map_sun6_glcodes AS sun3 ON sun3.Premium_AccountCode = a.ac3 AND sun3.source_key = @source_key
				LEFT JOIN DM_DataStandard.premium.map_sun6_glcodes AS sun4 ON sun4.Premium_AccountCode = a.ac4 AND sun4.source_key = @source_key
				LEFT JOIN DM_DataStandard.premium.map_sun6_glcodes AS sun5 ON sun5.Premium_AccountCode = a.ac5 AND sun5.source_key = @source_key
				LEFT JOIN DM_DataStandard.premium.map_sun6_glcodes AS sun6 ON sun6.Premium_AccountCode = a.ac6 AND sun6.source_key = @source_key
		WHERE   a.tgroup = 'Premium & Commission'
				AND (sun3.Sun6_AccountCode = '26415' OR sun4.Sun6_AccountCode = '26415' OR sun3.Sun6_AccountCode = '26415' 
					OR sun4.Sun6_AccountCode = '26415' OR sun5.Sun6_AccountCode = '26415' OR sun6.Sun6_AccountCode = '26415')					
		)		
		INSERT	INTO EDW_Staging.premium_hk.TDS_Account 
				(
				PolicySectionDetailCode	,
				RIPolicySectionDetailCode ,
				Time_TransactionDate	,
				Time_AccountingDate	,
				Time_ReportingDate	,
				Time_EntryDate	,
				Time_AccountedFromDate	,
				Time_AccountedToDate	,
				Time_AccountingPeriod	,
				Time_GeniusTransactionDate	,
				Participant_MinorParticipantCode	,
				JournalTypeCode	,
				TransactionTypeCode	,
				OrigCurrencyCode	,
				GrossRICode	,
				AccountMaster	,
				SettlementExchangeDifferenceUSD	,
				TotAllocAmtOrig	,
				TotAllocAmtUSD	,
				ClosedAmountOrig	,
				ClosedAmountUSD	,
				SettlementDueDate	,
				Trans_Origin	,
				PayeeCode	,
				TransDesc	,
				AllocationStatus	,
				TransactionBranchCode	,
				TransactionBrokerCode	,
				TransactionInsurerCode	,
				TransactionAssuredCode	,
				NarrativeGroupCode	,
				TransactionRef1	,
				TransactionRef2	,
				CashTransactionType	,
				source_key ,
				ExchangeRate ,
				transaction_reference ,
				loaded_by_subquery ,
				voucher_reference ,
				reporting_currency_code_1,
				reporting_currency_rate_1,
				reporting_currency_code_2,
				reporting_currency_rate_2
				)
		SELECT	
				'-9999'							AS PolicySectionDetailCode,
				'-9999'							AS RIPolicySectionDetailCode ,
				CONVERT(DATE,ce.trndat)			AS Time_TransactionDate ,
				(LEFT(d.kalido_join_date,7) + 'D01') AS Time_AccountingDate ,
				d.kalido_join_date				AS Time_ReportingDate ,
				d.kalido_join_date				AS Time_EntryDate ,
				'1900M01D01'					AS Time_AccountedFromDate ,
				'1900M01D01'					AS Time_AccountedToDate ,
				ap2.kalido_join_date			AS Time_AccountingPeriod ,
				CONVERT(DATETIME2,ce.trndat)	AS Time_GeniusTransactionDate ,
				'-9999'							AS Participant_MinorParticipantCode ,
				'1'								AS JournalTypeCode ,
				'CSH'							AS TransactionTypeCode ,
				cm.CurrencyCode					AS OrigCurrencyCode ,
				ce.gross_ri						AS GrossRICode ,
				'PHK' + p.Sun6_AccountCode		AS AccountMaster ,
				NULL							AS [SettlementExchangeDifferenceUSD] ,
				
				CONVERT(MONEY, 0)				AS TotAllocAmtOrig ,
				CONVERT(MONEY, 0)				AS TotAllocAmtUSD ,
				
				CONVERT(MONEY,p.amt)								AS ClosedAmountOrig ,
				CONVERT(MONEY,p.amt * fx.ExchangeRate)				AS ClosedAmountUSD ,
				ce.SettlementDueDate			AS SettlementDueDate ,
				'Q'								AS Trans_Origin ,
				'-9999'							AS PayeeCode ,
				LEFT(ce.ttype, 30)				AS TransDesc ,
				'2'								AS AllocationStatus ,
				'HNGKAST'						AS TransactionBranchCode ,
				'-9999'/*ISNULL('PHK'+ce.acno,'-9999')*/			AS TransactionBrokerCode ,
				'AWAS'							AS TransactionInsuredCode ,
				'-9999'							AS TransactionAssuredCode ,
				'-9999'							AS NarrativeGroupCode ,
				CONCAT(ce.trnty1,'_',ce.docno,'_',ISNULL(ce.acno,''))			AS Transref1 ,
				TransRef2						AS Transref2 ,
				ce.CashTransactionType			AS CashTransactionType ,
				@source_key						AS source_key ,
				IIF(cm.CurrencyCode = 'USD', 1, fx.ExchangeRate)	AS ExchangeRate ,
				CAST(p.insno AS VARCHAR(3))		AS transaction_reference ,
				3								AS loaded_by_subquery ,
				ce.docno						AS voucher_reference ,
				
				'HKD'							AS reporting_currency_code_1,
				(CASE WHEN cm.CurrencyCode = 'HKD' THEN  1 ELSE ce.netloc/ce.netamt END ) AS reporting_currency_rate_1,
				
				NULL							AS reporting_currency_code_2,
				NULL							AS reporting_currency_rate_2
		FROM	#cash_data												AS ce
				INNER JOIN payables										AS p	ON p.trnty1 = ce.trnty1 AND p.docno = ce.docno AND p.acno = ce.acno
				INNER JOIN etl.dbo.day									AS d	ON d.sql_date = ce.trndat
				CROSS APPLY AW_STG.dbo.get_transaction_date_edw2 (ce.trndat,'1900-01-01')	AS ap
				LEFT JOIN EDW_PREPROD.dbo.accounting_periods			AS ap2	ON ap2.accounting_period_key = ap.accounting_period_key
				LEFT JOIN DM_DataStandard.premium.CurrencyMap			AS cm	ON cm.PremiumCurrencyCode = ce.curcod
				LEFT JOIN EDW_PREPROD.dbo.LOOKUP_GENIUS_CURRENCYRATES	AS fx	ON fx.CurrencyCode = cm.CurrencyCode COLLATE DATABASE_DEFAULT AND fx.JoinMonth = ap2.accounting_period_code
				LEFT JOIN DM_DataStandard.premium.map_sun6_glcodes		AS sun1 ON sun1.Premium_AccountCode = ce.ac1 AND sun1.source_key = @source_key
				LEFT JOIN DM_DataStandard.premium.map_sun6_glcodes		AS sun2 ON sun2.Premium_AccountCode = ce.ac2 AND sun2.source_key = @source_key
				LEFT JOIN DM_DataStandard.premium.map_sun6_glcodes		AS sun3 ON sun3.Premium_AccountCode = ce.ac3 AND sun3.source_key = @source_key
				LEFT JOIN DM_DataStandard.premium.map_sun6_glcodes		AS sun4 ON sun4.Premium_AccountCode = ce.ac4 AND sun4.source_key = @source_key
				LEFT JOIN DM_DataStandard.premium.map_sun6_glcodes		AS sun5 ON sun5.Premium_AccountCode = ce.ac5 AND sun5.source_key = @source_key
				LEFT JOIN DM_DataStandard.premium.map_sun6_glcodes		AS sun6 ON sun6.Premium_AccountCode = ce.ac6 AND sun6.source_key = @source_key
		WHERE	ce.tgroup = 'Premium & Commission'
				AND ce.insno <= 1;

		
		-- =============================================
		-- Stage allocation transactions, as Journals
		-- =============================================
		INSERT  INTO EDW_Staging.premium_hk.TDS_Account 
		(
				PolicySectionDetailCode ,
				RIPolicySectionDetailCode ,
				Time_TransactionDate    ,
				Time_AccountingDate ,
				Time_ReportingDate  ,
				Time_EntryDate  ,
				Time_AccountedFromDate  ,
				Time_AccountedToDate    ,
				Time_AccountingPeriod   ,
				Time_GeniusTransactionDate  ,
				Participant_MinorParticipantCode    ,
				JournalTypeCode ,
				TransactionTypeCode ,
				OrigCurrencyCode    ,
				GrossRICode ,
				AccountMaster   ,
				SettlementExchangeDifferenceUSD ,
				TotAllocAmtOrig ,
				TotAllocAmtUSD  ,
				ClosedAmountOrig    ,
				ClosedAmountUSD ,
				SettlementDueDate   ,
				Trans_Origin    ,
				PayeeCode   ,
				TransDesc   ,
				AllocationStatus    ,
				TransactionBranchCode   ,
				TransactionBrokerCode   ,
				TransactionInsurerCode  ,
				TransactionAssuredCode  ,
				NarrativeGroupCode  ,
				TransactionRef1 ,
				TransactionRef2 ,
				CashTransactionType ,
				source_key ,
				ExchangeRate ,
				transaction_reference ,
				loaded_by_subquery ,
				voucher_reference ,
				reporting_currency_code_1 ,
				reporting_currency_rate_1 ,
				reporting_currency_code_2 ,
				reporting_currency_rate_2
		)
		SELECT  
				'-9999'									AS PolicySectionDetailCode,
				'-9999'									AS RIPolicySectionDetailCode ,
				CONVERT(DATE,d.sql_date)				AS Time_TransactionDate ,
				(LEFT(d.kalido_join_date,7) + 'D01')	AS Time_AccountingDate ,
				d.kalido_join_date						AS Time_ReportingDate ,
				d.kalido_join_date						AS Time_EntryDate ,
				'1900M01D01'							AS Time_AccountedFromDate ,
				'1900M01D01'							AS Time_AccountedToDate ,
				ap2.kalido_join_date					AS Time_AccountingPeriod ,
				CONVERT(DATETIME2,d.sql_date)			AS Time_GeniusTransactionDate ,
				'-9999'									AS Participant_MinorParticipantCode ,
				'2'										AS JournalTypeCode ,
				'JNL'									AS TransactionTypeCode ,
				cm.CurrencyCode							AS OrigCurrencyCode ,
				CASE WHEN dt.trnty1 IN ('M','O','R','T') THEN '1'
                     WHEN dt.trnty1 IN ('P','U') THEN '0'
                     WHEN dt.trnty1 IN ('X','W')  THEN
                                        CASE WHEN s6.Sun6_AccountCode = '50301' THEN '0' ELSE '1' END
                     WHEN dt.trnty1 IN ('Y','Z','A','B') THEN
                                        CASE WHEN dt.acno IS NULL or x.acccod NOT IN ('1T','2T')  THEN '1' ELSE '0' END
				ELSE '1' END							AS GrossRICode ,
				ISNULL('PHK' + g.sun6_AccountCode,'-9999')	AS AccountMaster ,
				NULL									AS [SettlementExchangeDifferenceUSD] ,
				CAST( 0 AS MONEY)						AS TotAllocAmtOrig ,
				CAST( 0 AS MONEY)						AS TotAllocAmtUSD ,
				CAST( dt.netamt AS MONEY)				AS ClosedAmountOrig ,
				CAST( dt.netamt * fx.ExchangeRate AS MONEY)				AS ClosedAmountUSD ,
				dtm.trndat								AS SettlementDueDate ,
				'-9999'									AS Trans_Origin ,  
				'-9999'									AS PayeeCode ,
				LEFT('Match_' + cd_grp.itmdes,30)		AS TransDesc ,
				'2'										AS AllocationStatus ,
				'HNGKAST'								AS TransactionBranchCode ,
				'-9999'									AS TransactionBrokerCode ,
				'AWAS'									AS TransactionInsuredCode ,
				'-9999'									AS TransactionAssuredCode ,
				'-9999'									AS NarrativeGroupCode ,
				CONCAT(ISNULL(dt.ctrty1,''),'_', ISNULL(dt.cdocno,''),'_', ISNULL(dt.acno,''))	AS Transref1 ,
				CONCAT(ISNULL(dt.trnty1,''),'_', ISNULL(dt.docno,''),'_', ISNULL(dt.acno,''))	AS Transref2 ,
				'CSH'									AS CashTransactionType ,
				@source_key								AS source_key ,
				fx.ExchangeRate							AS ExchangeRate,
				CAST(dt.recseq AS VARCHAR(20)) + IIF(dtm.instot > 1,'_'+ CAST(dtm.insno AS VARCHAR(3)),'') AS transaction_reference ,
				4										AS loaded_by_subquery ,
				dt.cjono								AS voucher_reference ,

				'HKD'									AS reporting_currency_code_1,
				(CASE WHEN cm.CurrencyCode = 'HKD' THEN  1 ELSE dt.netloc/dt.netamt END ) AS reporting_currency_rate_1,
				
				NULL									AS reporting_currency_code_2,
				NULL									AS reporting_currency_rate_2
		FROM    AW_SRC.premium_hongkong.acd001_delta	AS dt

				LEFT JOIN AW_SRC.premium_hongkong.acm001_delta			AS m_prm	ON m_prm.docno = dt.cdocno AND ISNULL(m_prm.trnty1,'-1') = ISNULL(dt.ctrty1,'-1') AND ISNULL(m_prm.acno,-1) = ISNULL(dt.acno,-1) AND m_prm.archived = 0
				LEFT  JOIN DM_DataStandard.premium.map_sun6_glcodes		AS g		ON g.Premium_AccountCode = m_prm.ac1 AND g.source_key = @source_key

				INNER JOIN AW_SRC.premium_hongkong.acm001_delta			AS dtm		ON dtm.docno = dt.docno AND dtm.trnty1 = dt.trnty1 AND ISNULL(dtm.acno,'-1') = ISNULL(dt.acno,'-1') AND dtm.archived = 0
				LEFT  JOIN AW_SRC.premium_hongkong.sym100				AS cd_grp	ON cd_grp.tabcod = 'U003' AND cd_grp.itmcod=dtm.trangp
			    LEFT JOIN AW_SRC.premium_labuan.sym100                  AS cd_trn   ON cd_trn.tabcod = 'U002' AND cd_trn.itmcod=dtm.trnty1
				INNER JOIN etl.dbo.day									AS d		ON d.sql_date = dt.entdat
				CROSS APPLY AW_STG.dbo.get_transaction_date_edw2 (d.sql_date,'1900-01-01')	AS ap	
				LEFT  JOIN EDW_PREPROD.dbo.accounting_periods			AS ap2		ON ap2.accounting_period_key = ap.accounting_period_key		
				LEFT  JOIN DM_DataStandard.premium.CurrencyMap			AS cm		ON cm.PremiumCurrencyCode = dtm.curcod
				LEFT  JOIN EDW_PREPROD.dbo.LOOKUP_GENIUS_CURRENCYRATES	AS fx		ON fx.CurrencyCode = cm.CurrencyCode COLLATE   DATABASE_DEFAULT AND fx.JoinMonth = ap2.accounting_period_code
				LEFT JOIN AW_SRC.premium_hongkong.xmm600_delta          AS x		ON x.acno = dtm.acno AND x.archived = 0
				LEFT JOIN DM_DataStandard.premium.map_sun6_glcodes		AS s6		ON s6.source_key=7 AND s6.Premium_AccountCode = dtm.ac2 AND dtm.trnty1 IN ('X','W')
		WHERE   dt.entdat between @startdate and @enddate
				/*AND dt.bptr = 0*/
				AND dt.archived = 0
				AND dt.netamt <> 0

		
		--Gross Premiums
		--Update installment cases TRANS_REF2 values with master installment's reference
		;
		WITH	gross_installments
		AS
		(
		SELECT  am.policy,am.trnty1 +'_'+am.docno+'_'+am.acno AS trans_ref2,
				a.trnty1 +'_'+a.docno+'_'+a.acno AS trans_ref1
		FROM    AW_SRC.premium_hongkong.acm001_delta AS a
				INNER JOIN AW_SRC.premium_hongkong.acm001_delta AS am ON am.trnty1 IN ('M','O','R','T') AND am.policy = a.policy AND am.endcnt = a.endcnt AND am.acno = a.acno AND am.insno =1 AND am.instot >1 AND am.archived = 0
				INNER JOIN AW_SRC.premium_hongkong.acd001_delta AS ad ON ad.entdat BETWEEN @startdate AND @enddate AND ad.trnty1 IN ('M','O','R','T')
																		 AND ad.docno = a.docno AND ad.trnty1 = a.trnty1 AND ad.acno = a.acno AND ad.archived=0
		WHERE   a.trndat>= '2015-04-01'
				AND a.trnty1 IN ('M','O','R','T')
				AND a.instot > 1
				AND a.insno > 1
				AND a.archived = 0
		)
		UPDATE	stg
		SET		stg.TransactionRef2 = prem.trans_ref2
		FROM	EDW_Staging.premium_hk.tds_account AS stg
				INNER JOIN gross_installments AS prem ON stg.TransactionRef2 = prem.trans_ref1  COLLATE DATABASE_DEFAULT
		WHERE	stg.source_key = @source_key		
				AND stg.TransDesc = 'Match_Premium & Commission'
				AND stg.JournalTypeCode = '2'

		--Ceded Premiums
		--Update installment cases TRANS_REF2 values with master installment's reference
		;
		WITH	ceded_installments
		AS
		(
		SELECT  am.policy,am.trnty1 +'_'+am.docno+'_'+am.acno AS trans_ref2,
				a.trnty1 +'_'+a.docno+'_'+a.acno AS trans_ref1
		FROM    AW_SRC.premium_hongkong.acm001_delta AS a
				INNER JOIN AW_SRC.premium_hongkong.acm001_delta AS am ON am.trnty1 IN ('P','U') AND am.policy = a.policy AND am.endcnt = a.endcnt AND am.acno = a.acno AND am.insno =1 AND am.instot >1 AND am.archived = 0
				INNER JOIN AW_SRC.premium_hongkong.acd001_delta AS ad ON ad.entdat BETWEEN @startdate AND @enddate AND ad.trnty1 IN ('P','U')
																		 AND ad.docno = a.docno AND ad.trnty1 = a.trnty1 AND ad.acno = a.acno AND ad.archived=0
		WHERE   a.trndat>= '2015-04-01'
				AND a.trnty1 IN ('P','U')
				AND a.instot > 1
				AND a.insno > 1
				AND a.archived = 0
		)
		UPDATE	stg
		SET     stg.TransactionRef2 = prem.trans_ref2
		FROM	EDW_Staging.premium_hk.tds_account AS stg
				INNER join ceded_installments AS prem	ON stg.TransactionRef2 = prem.trans_ref1  COLLATE DATABASE_DEFAULT
		WHERE	stg.source_key = @source_key		
				AND stg.TransDesc = 'Match_Premium & Commission'
				AND stg.JournalTypeCode = '2'
		
		

		/* ************Update Codes*********** */
		UPDATE	EDW_Staging.premium_hk.TDS_Account
		SET		BankCode			= CASE WHEN CashTransactionType != 'CSH' THEN '-9999'	ELSE Bankcode END  ,
				BankName			= CASE WHEN CashTransactionType != 'CSH' THEN 'Uncoded'	ELSE Bankcode END ,
				Payment_type		= '-9999',
				TransactionASLOB	= '-9999',
				TransactionLineOfBusinessCode = ISNULL(TransactionLineOfBusinessCode,'-9999'),
				PreAllocationGroup	= '-9999',
				EntryUserCode		= '-9999'


		UPDATE  EDW_Staging.premium_hk.TDS_Account
        SET     AuditNumber = CAST(HASHBYTES('MD5',CONCAT(PolicySectionDetailCode,
											AccountMaster,
											JournalTypeCode,
											TransactionRef1,
											TransactionRef2,
											TransDesc,
											Time_AccountingPeriod,
											CAST(ClosedAmountOrig AS VARCHAR(15)),
											transaction_reference
											)) AS VARCHAR(20)),
				Concatenated_Unique_Identifier = CAST(CONCAT(PolicySectionDetailCode,'_',
											AccountMaster,'_',
											JournalTypeCode,'_',
											TransactionRef1,'_',
											TransactionRef2,'_',
											TransDesc,'_',
											Time_AccountingPeriod,'_',
											CAST(ClosedAmountOrig AS VARCHAR(15)),'_',
											transaction_reference
											)	AS VARCHAR(200))
        WHERE   source_key = @source_key;


		/*Gather info for etl_controller*/
        SET @vn_rows_processed			= ROWCOUNT_BIG();
        SET @vn_last_processed_event_id = SCOPE_IDENTITY();
        SET @vdt_process_end_datetime	= CURRENT_TIMESTAMP;
		
        SELECT  @vn_max_event_id		= ISNULL(@vn_last_processed_event_id, @vn_max_event_id);                                         
        SELECT  @vdt_data_datetime		= ( SELECT   sql_date
											FROM     ETL.dbo.day
											WHERE    today = 1
										  );
		/*Update etl_controller:*/                       
        EXEC ETL.dbo.update_etl_controller @ps_process_name	= @vs_process_name,
            @pn_rows_processed			= @vn_rows_processed,
            @pdt_data_datetime			= @vdt_data_datetime,
            @pdt_process_start_datetime = @vdt_process_start_datetime,
            @pdt_process_end_datetime	= @vdt_process_end_datetime,
            @pn_error_number			= @vn_error, 
			@ps_comment					= NULL,
            @pn_max_processed_event_id	= @vn_max_event_id;						
						
        COMMIT TRANSACTION; 
    END TRY


    BEGIN CATCH        
        IF @@TRANCOUNT > 0
            BEGIN
                ROLLBACK TRANSACTION;
            END;

        SET @vdt_process_end_datetime	= CURRENT_TIMESTAMP;

        SET @vs_user_message			= 'Error: Loading table_name between '
											+ CAST(@vn_last_processed_event_id + 1 AS VARCHAR) + ' and '
											+ CAST(@vn_max_event_id AS VARCHAR) + '.';

		/*Update etl_controller:*/
        EXEC ETL.dbo.update_etl_controller @ps_process_name = @vs_process_name,
            @pn_rows_processed			= @vn_rows_processed,
            @pdt_process_start_datetime	= @vdt_process_start_datetime,
            @pdt_data_datetime			= @vdt_data_datetime,
            @pdt_process_end_datetime	= @vdt_process_end_datetime,
            @pn_error_number			= @vn_error, 
			@ps_comment					= @vs_user_message,
            @pn_max_processed_event_id	= @vn_max_event_id;
  
		/*Log error in error_log table */
        EXEC ETL.dbo.insert_error_log @process_name = @vs_process_name,
            @object_name	= @vs_object_name, 
			@user_message	= @vs_user_message,
            @status			= 0, 
			@remedy			= 'Contact EDW team';

		/*Raise error to SQL Agent*/
        SET @vs_user_message	= ERROR_MESSAGE();
        SET @vn_error_severity	= ERROR_SEVERITY();
        SET @vn_error_state		= ERROR_STATE();

        RAISERROR ( @vs_user_message, @vn_error_severity, @vn_error_state );

    END CATCH;
