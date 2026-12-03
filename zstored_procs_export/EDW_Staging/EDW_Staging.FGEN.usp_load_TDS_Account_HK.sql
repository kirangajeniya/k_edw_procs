-- Database: EDW_Staging
-- Schema: FGEN
-- Procedure: usp_load_TDS_Account_HK



CREATE PROCEDURE FGEN.usp_load_TDS_Account_HK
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
		
		/*get source_key for the current load*/
		DECLARE @source_key TINYINT
		SELECT @source_key = source_key FROM insight.dbo.sources WHERE source_name = 'FGEN HONG KONG';

	
		/*Get the max available currency exchange rate date*/
		DECLARE @max_available_rate_date VARCHAR(10); 
		SELECT  @max_available_rate_date = MAX(JoinMonth)		FROM    EDW_PREPROD..LOOKUP_GENIUS_CURRENCYRATES;
		
		/*Extract individual C/D transactions at the lowest level and roll up*/

		IF EXISTS ( SELECT  *
							FROM    tempdb.dbo.sysobjects
							WHERE   id = OBJECT_ID('tempdb.dbo.#cr_dr_transactions') )
					DROP TABLE #cr_dr_transactions;
		
		SELECT  IAMRD_ACT_NO , 
				LEFT(IAMRD_BACKWARD_REF, 8) AS ACCOUNT_CD,
				SUBSTRING(IAMRD_BACKWARD_REF, 9, 4) AS TRAN_SRC,
				SUBSTRING(IAMRD_BACKWARD_REF, 13, 21) AS TRAN_REF,
				RIGHT(IAMRD_BACKWARD_REF,5) AS MOV_SL,
				IAMRD_SEQ ,
				IAMRD_BACKWARD_REF ,
				IAMRH_MODULE ,
				IAMRD_HOA ,
				typ.IAMPCTL_DESC AS HOA_DESC,
				IAMRD_ORG_CURR ,
				IAMRD_CURR_RT ,
				DATEADD(DAY,th.IAMRH_TRX_DATE,CONVERT(DATETIME,'31-12-1799' ,103)) AS TXN_DATE , --transaction date of the uw/vouchers
				SUM(CASE WHEN tr.IAMRD_DC_IND = 'C' THEN -1 * IAMRD_ORG_AMT ELSE IAMRD_ORG_AMT END) 
									OVER (PARTITION BY	SUBSTRING(IAMRD_BACKWARD_REF, 9, 4),
														SUBSTRING(IAMRD_BACKWARD_REF, 13, 21),
														LEFT(IAMRD_BACKWARD_REF, 8),
														IAMRD_ACT_NO,
														RIGHT(IAMRD_BACKWARD_REF,5),
														IAMRH_MODULE,
														IAMRD_HOA,
														typ.IAMPCTL_BANK_FLG) AS IAMRD_ORG_AMT ,
				IAMRD_DC_IND ,
				(CASE WHEN IAMRD_HOA IN ('WTF1','WTF2','WTF3','WRITE') THEN 1 ELSE 0 END) AS iswriteoff,
				CAST(NULL AS VARCHAR(10)) AS BANKCODE,
				RANK() 				OVER (PARTITION BY	SUBSTRING(IAMRD_BACKWARD_REF, 9, 4),
														SUBSTRING(IAMRD_BACKWARD_REF, 13, 21),
														LEFT(IAMRD_BACKWARD_REF, 8),
														IAMRD_ACT_NO,
														RIGHT(IAMRD_BACKWARD_REF,5),
														IAMRH_MODULE,
														IAMRD_HOA,
														typ.IAMPCTL_BANK_FLG ORDER BY IAMRD_SEQ ASC) AS aggregated_row,
				CASE WHEN th.IAMRH_MODULE = 'AC' THEN '1'
					 WHEN th.IAMRH_MODULE = 'UW' THEN '3'
					 WHEN th.IAMRH_MODULE = 'CL' THEN '4'
					 ELSE '-9999'
				END AS JournalType,
				CASE WHEN th.IAMRH_MODULE = 'AC' THEN 
					 (CASE WHEN tr.IAMRD_HOA = 'BANK' THEN j.EDW_TransactionTypeCode ELSE 'CSH' END)
					 ELSE j.EDW_TransactionTypeCode END AS TransactionType,
				CASE WHEN th.IAMRH_MODULE = 'AC' THEN 'Q'
					 ELSE j.EDW_TransactionOriginCode END AS OriginCode	

		INTO	#cr_dr_transactions 
		FROM    AW_SRC.FGEN_HK.IAMTRLD tr
				LEFT JOIN AW_SRC.FGEN_HK.IAMPCTL typ ON typ.IAMPCTL_HOA = tr.IAMRD_HOA
				LEFT JOIN AW_SRC.FGEN_HK.IAMTRLH th ON th.IAMRH_ACT_NO = tr.IAMRD_ACT_NO
				LEFT JOIN DM_DataStandard.fgen.JournalTypeMap j ON j.FGEN_HOACode = tr.IAMRD_HOA
		WHERE
				IAMRD_ORG_AMT != 0.00;

		--Keep only the aggregated row, delete the rest--
		DELETE FROM #cr_dr_transactions WHERE aggregated_row >1;
		
		CREATE INDEX temp_transactions ON #cr_dr_transactions (IAMRD_ACT_NO,ACCOUNT_CD,TRAN_SRC,TRAN_REF,MOV_SL);
		
		--Apply BankCodes to the UW module txns with reference to their respective Cash data--
        UPDATE  cd
        SET     cd.BANKCODE = CAST(IAMILNK_GL_AC_CD AS VARCHAR(5))
        FROM    #cr_dr_transactions cd
                INNER JOIN AW_SRC.FGEN_HK.IAMILNK h ON h.IAMILNK_HOA = cd.IAMRD_HOA
        WHERE   cd.IAMRH_MODULE != 'AC'
				AND h.IAMILNK_HOA != 'IUP'
				AND h.IAMILNK_CAT_CD = 'D';
		
		UPDATE  cd
        SET     cd.BANKCODE = CAST(IAMILNK_GL_AC_CD AS VARCHAR(5))
        FROM    #cr_dr_transactions cd
                INNER JOIN AW_SRC.FGEN_HK.IAMILNK h ON h.IAMILNK_HOA = cd.IAMRD_HOA AND (CASE	WHEN cd.TRAN_SRC = 'PREM' THEN 'CPRM'
																								WHEN cd.TRAN_SRC = 'COMM' THEN 'CBKR'
																								ELSE 'CPRM' END) = h.IAMILNK_COV_GP
		WHERE	cd.IAMRH_MODULE != 'AC'
				AND h.IAMILNK_HOA = 'IUP'
				AND h.IAMILNK_CAT_CD = 'D';
		
		
		--Extract Cash Movements attributes--
		IF EXISTS ( SELECT  *
							FROM    tempdb.dbo.sysobjects
							WHERE   id = OBJECT_ID('tempdb.dbo.#crdr_movement') )
					DROP TABLE #crdr_movement;
		
		SELECT	mv.ACMV_ACC_CD,
				mv.ACMV_TRANS_SRC,
				mv.ACMV_TRANS_REF,
				mv.ACMV_MV_SL,
				mv.ACMV_VOU_SRC,
				mv.ACMV_VOU_REF,
				mv.ACMV_TRANS_REF AS TRANS_REF,
				cd.ACDC_SOURCE,
				mv.ACMV_GL_EXTRACT_NO,
				DATEADD(DAY,mv.ACMV_GL_EXTRACT_DT,CONVERT(DATETIME,'31-12-1799' ,103)) AS TRN_DATE ,--ACMV_GL_EXTRACT_DT is same as ACMV_ENT_DT
				tr.ACTR_SETTLE_STATUS,
				tr.ACTR_INV_EXTR_FLAG,
				cd.ACDC_POL_NO,
				cd.ACDC_CLM_NO,
				icp_d.kalido_join_date AS INCEPTION_DT,
				exp_d.kalido_join_date AS EXPIRY_DT,
				pol.IUWP1_ACC_CD AS BROKER_CD,
				pol.IUWP1_CLI_CD AS ASSURED_CD,
				cd.ACDC_COINS_SHARE,
				DATEADD(DAY,mv.ACMV_MV_DT,CONVERT(DATETIME,'31-12-1799' ,103)) AS DUE_DATE,--ACMV_MV_DT is same as ACDC_DUE_DT
				CAST(NULL AS VARCHAR(10)) AS BANKCODE,
				re.ACRM_PAYMENT_TYPE AS payment_type,
				tr.ACTR_ALT_REF AS voucher_reference ,
				mv.ACMV_ENT_ID,
				ISNULL(icp_d.sql_date,DATEADD(DAY,mv.ACMV_MV_DT,CONVERT(DATETIME,'31-12-1799' ,103))) AS INCEPTION_DT_AP
		INTO	#crdr_movement
		FROM	
				AW_SRC.FGEN_HK.ACNT_M_MOVM mv 
				LEFT JOIN AW_SRC.FGEN_HK.ACNT_M_TRAN tr ON tr.ACTR_ACC_CD = mv.ACMV_ACC_CD
														   AND tr.ACTR_TRANS_SRC =  mv.ACMV_TRANS_SRC
														   AND tr.ACTR_TRANS_REF =mv.ACMV_TRANS_REF
														   AND tr.ACTR_LAST_MV_NO = mv.ACMV_MV_SL
				LEFT JOIN AW_SRC.FGEN_HK.ACNT_M_DRCR cd ON cd.ACDC_ACC_CD = mv.ACMV_ACC_CD
														   AND cd.ACDC_TRANS_SRC = mv.ACMV_TRANS_SRC
														   AND cd.ACDC_TRANS_REF = mv.ACMV_TRANS_REF
				LEFT JOIN AW_SRC.FGEN_HK.IUMPL1H pol 	ON pol.IUWP1_POL_NO = cd.ACDC_POL_NO
				LEFT JOIN etl.dbo.day icp_d ON icp_d.sql_date = DATEADD(DAY,pol.IUWP1_ICP_DT,CONVERT(DATETIME,'31-12-1799' ,103))
				LEFT JOIN etl.dbo.day exp_d ON exp_d.sql_date = DATEADD(DAY,pol.IUWP1_EXP_DT,CONVERT(DATETIME,'31-12-1799' ,103))
				LEFT JOIN AW_SRC.FGEN_HK.ACNT_M_REMT re ON	re.ACRM_TRANS_REF = ISNULL(mv.ACMV_VOU_REF,mv.ACMV_TRANS_REF)
															AND re.ACRM_TRANS_SRC = mv.ACMV_TRANS_SRC
															AND re.acrm_acc_cd = mv.ACMV_ACC_CD
															AND re.ACRM_PAYMENT_SEQ_NO = '001'
		
		CREATE INDEX temp_movement ON #crdr_movement (ACMV_GL_EXTRACT_NO,ACMV_ACC_CD,ACMV_TRANS_SRC,ACMV_TRANS_REF,ACMV_MV_SL);
		
		--Derive Banks code using VOUCHER reference & GL activity reference--
        UPDATE  m
        SET     m.BANKCODE = b.ACRM_VOU_BK_CD
        FROM    #crdr_movement m
                INNER JOIN ( SELECT m.ACMV_GL_EXTRACT_NO ,
                                    m.ACMV_TRANS_REF ,
                                    r.ACRM_VOU_BK_CD
                             FROM   AW_SRC.FGEN_HK.ACNT_M_MOVM m
                                    INNER JOIN AW_SRC.FGEN_HK.ACNT_M_REMT r ON r.ACRM_TRANS_SRC = m.ACMV_TRANS_SRC
                                                              AND r.ACRM_TRANS_REF = m.ACMV_TRANS_REF
                                               AND r.ACRM_PAYMENT_SEQ_NO = '001'
                             GROUP BY m.ACMV_GL_EXTRACT_NO ,
                                    m.ACMV_TRANS_REF ,
                                    r.ACRM_VOU_BK_CD
                           ) b ON b.ACMV_GL_EXTRACT_NO = m.ACMV_GL_EXTRACT_NO;
		
		--Apply Account master code to the Cash txns based on the Cr Dt note references--
        UPDATE  cd
        SET     cd.BANKCODE = m.BANKCODE
        FROM    #cr_dr_transactions cd
                LEFT JOIN #crdr_movement m ON m.ACMV_TRANS_SRC = cd.TRAN_SRC
                                               AND m.ACMV_TRANS_REF = cd.TRAN_REF
                                               AND m.ACMV_GL_EXTRACT_NO = cd.IAMRD_ACT_NO
        WHERE   cd.IAMRH_MODULE = 'AC';
		

DELETE  EDW_Staging.FGEN.TDS_Account WHERE   source_key = @source_key ;
		
INSERT	INTO EDW_Staging.FGEN.TDS_Account 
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
		AuditNumber	,
		EDW_Audit_Number ,
		Concatenated_Unique_Identifier ,
		StatsLedgerSeq	,
		StatsHeaderSeq	,
		StatsPostingSeq	,
		StatsSectionSeq	,
		Participant_ShareOfWhole	,
		AccountMaster	,
		SettlementExchangeDifferenceUSD	,
		WriteOffSettlementCurrency	,
		WriteOffAmountSettlement	,
		WriteOffAmountOrig	,
		WriteOffAmountUSD	,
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
		CashTransactionType ,
		PreAllocationGroup	,
		TransactionLineOfBusinessCode	,
		TransactionASLOB	,
		BankCode	,
		BankName ,
		transaction_reference,
		cheque_number,
		payment_type,
		voucher_reference ,
		source_key	,
		EntryUserCode ,
		exchangerate ,
		reporting_currency_code_1 ,
		reporting_currency_rate_1 ,
		reporting_currency_code_2 ,
		reporting_currency_rate_2
		)
SELECT  
		dbo.IsNullOrBlank(m.ACDC_POL_NO,'-9999') AS PolicySectionDetailCode,
		'-9999' AS RIPolicySectionDetailCode ,
		CONVERT(DATE,trndate.new_transaction_date) AS Time_TransactionDate ,
		(LEFT(trn_ap.kalido_join_date,7)+'D01') AS Time_AccountingDate ,
		trn_ap.kalido_join_date AS Time_ReportingDate ,
		trn_d.kalido_join_date AS Time_EntryDate ,
		ISNULL(m.INCEPTION_DT,'1900M01D01') AS Time_AccountedFromDate ,
		ISNULL(m.EXPIRY_DT,'1900M01D01') AS Time_AccountedToDate ,
		LEFT(trn_ap.kalido_join_date,7) AS Time_AccountingPeriod ,
		CONVERT(DATETIME2,trndate.new_transaction_date) AS Time_GeniusTransactionDate ,
		'-9999' AS Participant_MinorParticipantCode ,
		--(CASE WHEN is_JRNL = 0 THEN '1' ELSE '2' END) 
		a.JournalType AS JournalTypeCode ,
		--(CASE WHEN is_JRNL = 0 THEN 'CSH' ELSE 'JNL' END) 
		a.TransactionType AS TransactionTypeCode ,
		a.IAMRD_ORG_CURR AS OrigCurrencyCode ,
		'1' AS GrossRICode ,
		CAST(HASHBYTES('MD5',CONCAT(ISNULL(a.IAMRD_ACT_NO,'-9999'),



									a.ACCOUNT_CD,
									a.TRAN_SRC,
									a.TRAN_REF,
									a.MOV_SL,
									a.IAMRD_HOA,
									CAST(a.IAMRD_ORG_AMT AS VARCHAR(20)),
									ent_d.kalido_join_date)) AS VARCHAR(20)) AS AuditNumber ,
		NULL AS EDW_Audit_Number ,
		CAST(CONCAT(ISNULL(a.IAMRD_ACT_NO,'-9999'),'_',

									a.ACCOUNT_CD,'_',
									a.TRAN_SRC,'_',

									a.TRAN_REF,'_',
									a.MOV_SL,'_',
									a.IAMRD_HOA,'_',
									CAST(a.IAMRD_ORG_AMT AS VARCHAR(20)),'_',
									ent_d.kalido_join_date)	AS VARCHAR(200))AS Concatenated_Unique_Identifier ,
		NULL AS StatsLedgerSeq ,
		NULL AS StatsHeaderSeq ,
		'1' AS StatsPostingSeq ,
		NULL AS StatsSectionSeq ,
		m.ACDC_COINS_SHARE AS Participant_ShareOfWhole ,
		CASE WHEN ISNULL(a.BANKCODE,m.BANKCODE) IS NULL THEN '-9999'
			 ELSE 'FHK'+ RTRIM(LTRIM(dbo.IsNullOrBlank(a.BANKCODE,m.BANKCODE))) END AS AccountMaster ,
		NULL AS [SettlementExchangeDifferenceUSD] ,
		CASE WHEN a.iswriteoff = 1 THEN a.IAMRD_ORG_CURR ELSE '-9999' END AS [WriteOffSettlementCurrency] ,
		NULL AS [WriteOffAmountSettlement] ,
		CAST(CASE	WHEN a.iswriteoff = 1 THEN a.IAMRD_ORG_AMT ELSE 0 END 		AS MONEY) AS [WriteOffAmountOrig] ,
		CAST(ex.ExchangeRate * (CASE	WHEN a.iswriteoff = 1 THEN a.IAMRD_ORG_AMT ELSE 0 END) 		AS MONEY) AS [WriteOffAmountUSD] ,
		CAST(CASE	WHEN a.iswriteoff = 0 THEN a.IAMRD_ORG_AMT ELSE 0 END		AS MONEY) AS TotAllocAmtOrig ,
		CAST(ex.ExchangeRate * (CASE	WHEN a.iswriteoff = 0 THEN a.IAMRD_ORG_AMT ELSE 0 END) 		AS MONEY) AS TotAllocAmtUSD ,
		CAST(CASE	WHEN a.iswriteoff = 0 THEN a.IAMRD_ORG_AMT ELSE 0 END 		AS MONEY) AS ClosedAmountOrig ,
		CAST(ex.ExchangeRate * (CASE	WHEN a.iswriteoff = 0 THEN a.IAMRD_ORG_AMT ELSE 0 END) 		AS MONEY) AS ClosedAmountUSD ,
		m.DUE_DATE AS SettlementDueDate ,
		a.OriginCode AS Trans_Origin ,
		(CASE WHEN ISNULL(m.ACDC_CLM_NO,'-1') = '-1' THEN '-9999' ELSE 'FHK' + m.ACMV_ACC_CD END) AS PayeeCode ,
		a.HOA_DESC AS TransDesc ,
		'2' AS AllocationStatus ,
		'HNGKNG' AS TransactionBranchCode ,
		(CASE WHEN m.BROKER_CD IS NULL THEN '-9999' ELSE 'FHK' + m.BROKER_CD END) AS TransactionBrokerCode ,
		'AWAS' AS TransactionInsuredCode ,
		(CASE WHEN m.ASSURED_CD IS NULL THEN '-9999' ELSE 'FHK' + m.ASSURED_CD END) AS TransactionAssuredCode ,
		'-9999' AS NarrativeGroupCode ,
		CASE WHEN	a.IAMRH_MODULE ='AC' THEN pr.ACMV_TRANS_REF ELSE m.ACDC_POL_NO END AS Transref1 ,
		a.IAMRH_MODULE AS Transref2 ,
		a.TRAN_SRC AS CashTransactionType ,
		'-9999' AS PreAllocationGroup ,
		'-9999' AS TransactionLineOfBusinessCode ,
		'-9999' AS TransactionASLOB ,
		CASE WHEN dbo.IsNullOrBlank(bk.IAXBK_DC,'Uncoded') = 'Uncoded' THEN '-9999'
			 ELSE 'FHK'+ dbo.IsNullOrBlank(a.BANKCODE,m.BANKCODE) END AS BankCode ,
		dbo.IsNullOrBlank(bk.IAXBK_DC,'Uncoded') AS BankName ,
		m.TRANS_REF AS transaction_reference,
		CASE WHEN chq.ACRM_CH_CHEQUE_NO IS NULL THEN 'Uncoded' ELSE chq.ACRM_CH_CHEQUE_NO END AS cheque_number,
		ISNULL(pt.edw_PaymentTypeCode,'-9999') AS payment_type,
		ISNULL(m.voucher_reference,'') AS voucher_reference,
		@source_key AS source_key,
		dbo.IsNullOrBlank(RTRIM(LTRIM(m.ACMV_ENT_ID)),'-9999') AS EntryUserCode ,
		ex.ExchangeRate AS exchangerate ,
		'HKD' AS reporting_currency_code_1 ,
		(CASE WHEN a.IAMRD_ORG_CURR= 'HKD' THEN 1.00 ELSE IAMRD_CURR_RT END) AS reporting_currency_rate_1 ,
		NULL AS reporting_currency_code_2 ,
		NULL AS reporting_currency_rate_2
FROM 
		#cr_dr_transactions a
		LEFT JOIN #crdr_movement m ON	m.ACMV_ACC_CD = a.ACCOUNT_CD
										AND m.ACMV_TRANS_SRC = a.TRAN_SRC
										AND m.ACMV_TRANS_REF = a.TRAN_REF
										AND m.ACMV_MV_SL = a.MOV_SL
										--AND m.ACMV_GL_EXTRACT_NO = a.IAMRD_ACT_NO 
										
		CROSS APPLY AW_STG.dbo.get_transaction_date (ISNULL(a.TXN_DATE,m.TRN_DATE) ,ISNULL(INCEPTION_DT_AP,'1900-01-01')) trndate									
		LEFT JOIN etl.dbo.day trn_ap	ON trn_ap.sql_date = trndate.new_transaction_date
		LEFT JOIN etl.dbo.day trn_d	ON trn_d.sql_date = ISNULL(a.TXN_DATE,m.TRN_DATE)
		LEFT JOIN etl.dbo.day ent_d		ON ent_d.sql_date = CONVERT(DATETIME2,m.TRN_DATE) --only for the hashbyte key
		LEFT JOIN EDW_PREPROD.dbo.LOOKUP_GENIUS_CURRENCYRATES AS ex ON a.IAMRD_ORG_CURR = ex.CurrencyCode COLLATE DATABASE_DEFAULT
													AND ex.JoinMonth = 
													(CASE WHEN trn_ap.accounting_period_code > @max_available_rate_date THEN @max_available_rate_date ELSE trn_ap.accounting_period_code END )
		LEFT JOIN DM_Datastandard.FGEN.JournalTypeMap j ON j.FGEN_HOACode = a.IAMRD_HOA 
		LEFT JOIN AW_SRC.FGEN_HK.IAXMBKCD bk ON bk.IAXBK_ID = dbo.IsNullOrBlank(m.BANKCODE,a.BANKCODE)
		LEFT OUTER JOIN AW_SRC.FGEN_HK.ACNT_M_REMT_CHQE AS chq WITH (NOLOCK) ON chq.ACRM_CH_TRANS_REF = m.TRANS_REF AND chq.ACRM_CH_TRANS_SRC = 'PYMT'
		LEFT OUTER JOIN #crdr_movement pr ON pr.ACMV_GL_EXTRACT_NO = a.IAMRD_ACT_NO AND pr.ACMV_MV_SL = '00001'	--map the voucher refs--
		LEFT OUTER JOIN DM_DataStandard.fgen.PaymentType pt ON pt.fgen_PaymentTypeCode = m.payment_type

		
		--Updates the policy level payment/receipt split records with the bank txn information
		UPDATE	cash
		SET		cash.cheque_number = bank.cheque_number,
				cash.payment_type = ISNULL(bank.payment_type,'-9999'),
				cash.voucher_reference = bank.voucher_reference,
				cash.BankCode = bank.BankCode,
				cash.BankName = bank.BankName
		FROM	EDW_Staging.FGEN.TDS_Account cash
				INNER JOIN EDW_Staging.FGEN.TDS_Account bank 	ON  bank.transaction_reference = cash.TransactionRef1
																AND bank.source_key = cash.source_key
																AND bank.TransactionTypeCode = cash.TransactionTypeCode
		WHERE	cash.source_key= @source_key
				AND cash.TransactionTypeCode = 'CSH'
				AND cash.TransDesc != 'BANK'
				AND bank.TransDesc = 'BANK'
		
		--USD Settlement difference due to Ex rates
		UPDATE	ca
		SET		ca.SettlementExchangeDifferenceUSD = (ABS(pr.ClosedAmountUSD) - ABS(ca.ClosedAmountUSD))
		
		FROM	EDW_Staging.FGEN.TDS_Account ca
				INNER JOIN EDW_Staging.FGEN.TDS_Account pr ON	pr.transaction_reference = ca.transaction_reference
																AND pr.CashTransactionType = ca.CashTransactionType
																AND pr.TransactionRef2 != 'AC'
																AND pr.source_key = ca.source_key
																AND pr.TransDesc = ca.TransDesc
		WHERE	
				ABS(ca.ClosedAmountOrig) = ABS(pr.ClosedAmountOrig)
				AND ca.ExchangeRate != pr.ExchangeRate
				AND ca.TransactionRef2 = 'AC'
				AND ca.source_key = @source_key;

		--update acc
		UPDATE	EDW_Staging.FGEN.TDS_Account 
		SET		AccountMaster = 'FHK10510'
		WHERE	source_key = @source_key
				AND TransactionRef2= 'AC' 
				AND AccountMaster = '-9999'
				AND ClosedAmountOrig != '0.00';
				
		/*Gather info for etl_controller*/
			
        SET @vn_rows_processed = ROWCOUNT_BIG();
		
		
		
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
