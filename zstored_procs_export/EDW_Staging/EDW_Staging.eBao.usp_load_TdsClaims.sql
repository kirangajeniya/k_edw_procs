-- Database: EDW_Staging
-- Schema: eBao
-- Procedure: usp_load_TdsClaims


CREATE PROCEDURE eBao.usp_load_TdsClaims
AS
/*************************************************************************************************
**		Date:		    Author:					Description:
**		----------	------------	---------------------------------------
**      02/2023  PR              CDP-69 Refactore eBao Tds claims
**      03/2023  PR              CDP-150 Day 2 Fields for Financial Transactions
**      03/2023  SP              CDP-32 Logic for populating RI_ATTACH_SEQ field
**      05/2023  PR              CDP-204 HK Claim Financials
**      07/2023  PR              CDP-317 PAYMNENTMETHOD & PAYMENTDELIVERYTYPE
**      07/2023  PR              CDP-317 PAYMENTDELIVERYTYPE - All HK Local Funds Transfer payment method will have the Payment Delivery Type as FPS
**      07/2023  PR              CDP-307 SG GST Automation
**      07/2023  PR              CDP-361 CDP-361 Fix for eBAo Reserve MVMT - uncheck lock_flag
**      08/2023  PR              CDP-372 GST Recoverable/Payable Payee Name and Claim Reports
**      09/2023  PR              CDP-398 Fix the UAT build failure issue because of new product code 20232000012
**      12/2023  SP              CDP-467 Updates to handle new payment methods
**      04/2024  SP              CDP-598 Updates to handle new payment methods, including for Australia launch
**      04/2024  PR              CDP-601 eBao-AU Financial Movements Fields
**      06/2024  PR              CDP-676 CDP-677 Stage AU GST payee name - ATO 
**      10/2024  PR              CDP-784 When sub claim Risk Details/ItemNumber are Modified Stage their Reserves
**      10/2024  PR              CDP-771 EDW Build - Attributes changes for Labuan
**		01/2025	CDA				 SD-324642 Duplicate Reserve Mvmts from Duplicate CLM_USR_CD 
**      02/2025  PR              CDPAPAC-1671 Correct CLM_USR_CD & CLM_PMT_AUTH as per the TX entry user and TX Auth
**      05/2025  PR              CDPAPAC-1811 Genius-launch-Claim-Transactions-Load-CDPAPAC-1705--CSD-364
**************************************************************************************************/
SET NOCOUNT ON;

DECLARE @vs_process_name            VARCHAR(100),
        @vn_last_processed_event_id BIGINT,
        @vn_max_event_id            BIGINT,
        @vdt_process_start_datetime DATETIME,
        @vdt_process_end_datetime   DATETIME,
        @vn_rows_processed          BIGINT,
        @vdt_data_datetime          DATETIME,
        @vs_user_message            VARCHAR(8000),
        @vn_error                   INT,
        @vn_error_severity          INT,
        @vn_error_state             INT,
        @vs_object_name             VARCHAR(50);

SET @vn_error = 0;
SET @vs_process_name = OBJECT_SCHEMA_NAME(@@PROCID) + '.' + OBJECT_NAME(@@PROCID);
SET @vn_rows_processed = 0;
SET @vdt_process_start_datetime = CURRENT_TIMESTAMP;

BEGIN TRY


    SET ANSI_WARNINGS OFF;

	 DECLARE @vn_rows_processed_temp BIGINT;
    SET @vn_rows_processed_temp = 0;
    
	DECLARE @source_key TINYINT;
    SELECT @source_key = source_key
      FROM Insight.dbo.sources
     WHERE source_name = 'EBAO';

	DECLARE @DaysToStage INT,@stagingdate DATETIME
	SELECT @DaysToStage=control_value_int FROM EDW_PREPROD.edw2.build_control WHERE  control_name='edw2_eBao_days_to_stage'
	SELECT @stagingdate=DATEADD(dd, DATEDIFF(dd, 0, DATEADD(DAY,-@DaysToStage,GETDATE())), 0)
	
	DECLARE @GST_PayeeID VARCHAR(30),@GST_PayeeID_AU VARCHAR(30);
	SELECT TOP (1) @GST_PayeeID  = ISNULL(PAYEE.settle_payee_id,PARTY.party_id) 
									FROM AW_SRC.ebao.claim_T_CLM_PARTY PARTY
									LEFT JOIN AW_SRC.ebao.claim_T_CLM_SETTLE_PAYEE AS PAYEE
									ON PAYEE.PAYEE_ID = PARTY.PARTY_ID
									AND PAYEE.region_source = PARTY.region_source
									WHERE (PARTY.party_name ='IRAS' OR PAYEE.payee_name LIKE '%IRAS%')
									AND PARTY.party_role = '10'--Government Agencies
									AND PARTY.region_source = 1
									ORDER BY PARTY.insert_time,PAYEE.insert_time;
	SELECT TOP (1) @GST_PayeeID_AU  = CAST(ISNULL(PAYEE.settle_payee_id,PARTY.party_id) AS VARCHAR(25))+'_03' 
									FROM AW_SRC.ebao.claim_T_CLM_PARTY PARTY
									LEFT JOIN AW_SRC.ebao.claim_T_CLM_SETTLE_PAYEE AS PAYEE
									ON PAYEE.PAYEE_ID = PARTY.PARTY_ID
									AND PAYEE.region_source = PARTY.region_source
									WHERE (PARTY.party_name ='ATO' OR PAYEE.payee_name LIKE '%ATO%')
									AND PARTY.party_role = '10'--Government Agencies
									AND PARTY.region_source = 03
									ORDER BY PARTY.insert_time,PAYEE.insert_time;

	TRUNCATE TABLE EDW_Staging.eBao.TdsClaims;

    BEGIN TRANSACTION;


  --Insert the Payments & Reserve movements--

    INSERT INTO EDW_Staging.eBao.TdsClaims (
							region_source,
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
							PARTICIPANT_CD,
							PARTICIPANTSHAREOFWHOLE,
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
							riskno,
							business_class,
                            transaction_date,
                            source_key, 
							reporting_currency_code_1,
							reporting_currency_code_2,
							reporting_currency_rate_1,
							reporting_currency_rate_2,
							settlement_currency_code,
							policy_source,  
                            transaction_type,
							PAYMENTMETHOD,
							PAYMENTDELIVERYTYPE
							)
   
    --------------------------Payments----------------------------------------------------------------
    SELECT	
							FORMAT(CLAIM.region_Source,'00') AS region_source,
							CONCAT_WS('-', CAST(CLAIM.claim_no AS VARCHAR), CAST(SUBCLAIM.seq_no AS VARCHAR)) AS CLM_CD,
                            CONCAT_WS('-',CAST(CLAIM.claim_no AS VARCHAR),CAST(SUBCLAIM.seq_no AS VARCHAR),CAST(SUBCLAIM.insured_id_two AS VARCHAR)) AS SEC_CD,
                            CONCAT_WS('-','SET',
										CAST(SETTLE_PAYEE.settle_payee_id AS VARCHAR),
										CAST(SUBCLAIM.object_id AS VARCHAR),
										CAST(CASE
												WHEN RESERVE_TYPE.CLAIM_TYPE_CODE IS NULL OR RESERVE_TYPE.EXPENSE_FLAG IS NULL
													THEN 'NULLVAL'
												WHEN RESERVE_TYPE.CLAIM_TYPE_CODE = 'SAL' AND RESERVE_TYPE.EXPENSE_FLAG = 'N'
													THEN 'SAL'
												WHEN RESERVE_TYPE.CLAIM_TYPE_CODE = 'SAL' AND RESERVE_TYPE.EXPENSE_FLAG = 'Y'
													THEN 'SALEXP'
												WHEN RESERVE_TYPE.CLAIM_TYPE_CODE = 'SUB' AND RESERVE_TYPE.EXPENSE_FLAG = 'N'
													THEN 'SUB'
												WHEN RESERVE_TYPE.CLAIM_TYPE_CODE = 'SUB' AND RESERVE_TYPE.EXPENSE_FLAG = 'Y'
													THEN 'SUBEXP'
												WHEN RESERVE_TYPE.CLAIM_TYPE_CODE = 'LOS' AND RESERVE_TYPE.EXPENSE_FLAG = 'N'
													THEN 'IND'
												WHEN RESERVE_TYPE.CLAIM_TYPE_CODE = 'LOS' AND RESERVE_TYPE.EXPENSE_FLAG = 'Y'
													THEN 'EXP'
												ELSE
													'NULLVAL'
												END AS VARCHAR),
										CAST(SETTLE_ITEM.settle_item_id AS VARCHAR),
										CAST(ITEM.item_id AS VARCHAR)
								) AS CLM_TRN_HDR_CD,
					   IIF(POLICY.direct_or_assumed_indicator ='A',2,1) AS CLM_TRN_AMT_CD,              ---DIRECT
					   POLICY.aw_policy_id AS DIRECT_PLCY_CD,
					   POLICY.aw_policy_id + '_' + CAST(SUBCLAIM.business_class AS VARCHAR(5)) DIRECT_SECT_CD,
					   '-9999' AS DIRECT_SECT_DTL_CD,
					   'forcing join at PSD' AS DIRECT_COV_CD,
					   '-9999' AS RI_PLCY_CD,
					   '-9999' AS RI_SECT_CD,
					   '-9999' AS RI_ATTACH_SEQ,
					   SETTLE_ITEM.settle_currency AS ORIG_CURR,
					   '1' AS OUTSNG_PAYMNT,
					   '-9999' AS OUTSNG_TYP,
					   '-9999' AS FGU_AMT,
					   CASE
						   WHEN PAYMENT_TYPE.payment_type_name IS NULL THEN '-9999'
						   WHEN PAYMENT_TYPE.payment_type_name IN ( 'GST Recoverable') THEN resmvt.EDWMovementTypeCode
						   ELSE ISNULL(mvt.EDWMovementTypeCode,'-9999')
					   END AS CLM_MVMT_TYP2,
					   CONCAT_WS('-','SET',
									CAST(SETTLE_PAYEE.settle_payee_id AS VARCHAR),
									CAST(SUBCLAIM.object_id AS VARCHAR),
									CAST(CASE
											 WHEN RESERVE_TYPE.claim_type_code IS NULL
												  OR RESERVE_TYPE.expense_flag IS NULL THEN
												 'NULLVAL'
											 WHEN RESERVE_TYPE.claim_type_code = 'SAL'
												  AND RESERVE_TYPE.expense_flag = 'N' THEN
												 'SAL'
											 WHEN RESERVE_TYPE.claim_type_code = 'SAL'
												  AND RESERVE_TYPE.expense_flag = 'Y' THEN
												 'SALEXP'
											 WHEN RESERVE_TYPE.claim_type_code = 'SUB'
												  AND RESERVE_TYPE.expense_flag = 'N' THEN
												 'SUB'
											 WHEN RESERVE_TYPE.claim_type_code = 'SUB'
												  AND RESERVE_TYPE.expense_flag = 'Y' THEN
												 'SUBEXP'
											 WHEN RESERVE_TYPE.claim_type_code = 'LOS'
												  AND RESERVE_TYPE.expense_flag = 'N' THEN
												 'IND'
											 WHEN RESERVE_TYPE.claim_type_code = 'LOS'
												  AND RESERVE_TYPE.expense_flag = 'Y' THEN
												 'EXP'
											 ELSE
												 'NULLVAL'
										 END AS VARCHAR),
									CAST(SETTLE_ITEM.settle_item_id AS VARCHAR),
									CAST(ITEM.item_id AS VARCHAR)
								) STAT_HDR_SQ,
					   '1' STAT_SEC_SQ,
					   d.kalido_join_date AS PAYMNT_DT,
					   e.kalido_join_date AS ENTRY_DT,
					   d.kalido_join_date AS CLM_DT_PIAD_FROM,
					   d.kalido_join_date AS CLM_DT_PAID_TO,
					   d.kalido_join_date AS RPTNG_DT,
					   e.kalido_join_date AS POSTNG_DT,
					   CONVERT(VARCHAR(40), COALESCE(SETTLE.approve_date, SETTLE.submit_date), 101) AS TRANS_DT,
					   '-9999' PARTICIPANT_CD,
					   NULL PARTICIPANTSHAREOFWHOLE,
					   SETTLE_ITEM.settle_amount AS TRANS_AMT,
					   0 AS MVMT_AMT,
					   SETTLE_ITEM.local_settle_amount AS TRANS_AMT_USD,
					   0 AS MVMT_AMT_USD,
					   '1' AS AUTH_STS,
					   '-9999' AS OS_STS,
					   IIF(SETTLE_PAYEE.region_source=1,CAST(SETTLE_PAYEE.settle_payee_id AS VARCHAR(30)),CAST(SETTLE_PAYEE.settle_payee_id AS VARCHAR(30))+'_'+FORMAT(SETTLE_PAYEE.region_source,'00','en-US'))  AS PAYEE_CD,
					   ISNULL(IIF(SUBCLAIM.region_source=1,CAST(SETTLE_PAYEE.insert_by AS VARCHAR(20)),CAST(SETTLE_PAYEE.insert_by AS VARCHAR(20))+'_'+FORMAT(SUBCLAIM.region_Source,'00')),'-9999') AS CLM_USR_CD, --addressing in Day 2
					   0 AS AMT_RETAINED_FLAG,
					   LEFT(ISNULL(d.kalido_join_date, e.kalido_join_date), 7) Genius_TRANS_DT,
					   CASE WHEN SETTLE.region_source=1 THEN CAST(COALESCE(SETTLE.approver, SETTLE.update_by, '-9999') AS VARCHAR)
					        ELSE ISNULL(CAST(ISNULL(SETTLE.approver, SETTLE.update_by) AS VARCHAR(20))+'_'+FORMAT(settle.region_Source,'00'),'-9999') 
					        END AS CLM_PMT_AUTH,
					   CAST(COALESCE(SETTLE.approve_date, SETTLE.submit_date) AS DATE) AS CLM_PMT_AUTH_DATE,
					   CAST(COALESCE(SETTLE.approve_date, SETTLE.submit_date) AS TIME) CLM_PMT_AUTH_TIME,
					   '0' AS CLM_TXN_ASLOB,
					   CASE
						   WHEN SETTLE_ITEM.settle_currency = 'USD' THEN
							   1.00
						   ELSE
							   SETTLE_ITEM.local_exchange_rate
					   END AS ClaimTransactionFXRate,
					   0.00 AS ICP,
					   'Gross' AS ICPFlag,
					   POLICY.aw_policy_id policycode,
					   '1' AS loaded_by_sub_query,
					   SUBCLAIM.business_class AS clm100_class,
					   TRY_CAST(INSURED.insured_name AS INT) AS riskgp,
					   SUBCLAIM.insured_id_one AS riskno,
					   SUBCLAIM.business_class AS business_class,
					   CAST(COALESCE(SETTLE.approve_date, SETTLE.submit_date) AS DATE) AS transaction_date,
					   @source_key AS source_key,
					   CASE WHEN settle.region_Source = 01 AND POLICY.organ_id = '370000004' THEN 'MYR'
					        WHEN settle.region_Source = 01 THEN 'SGD'
							WHEN settle.region_Source = 02 THEN 'HKD'
							WHEN settle.region_Source = 03 THEN 'AUD'
							ELSE 'USD'
					        END AS reporting_currency_code_1,
					   NULL AS reporting_currency_code_2,
					   1.0 AS reporting_currency_rate_1,
					   NULL AS reporting_currency_rate_2,
					   SETTLE_PAYEE.SETTLE_CURRENCY, 
					   ISNULL(POLICY.policy_system,'Premium') AS policy_source,
					   'SET' AS transaction_type,
					   CASE WHEN PAYMODE.pay_mode_code IN (N'CHEQUE',N'BANK_CHEQUE') THEN 'CHEQUE'					        
							WHEN PAYMODE.pay_mode_code = 'LOCAL_FUND_TRANSFER' THEN 'LFT'
							WHEN PAYMODE.pay_mode_code = 'WIRE_TRANSFER' THEN 'WIR'
							WHEN PAYMODE.pay_mode_code = 'PAPER_TRANSACTION' AND SETTLE_PAYEE.payee_name LIKE '%Central Provident Fund Board%' THEN 'GIRO'
							WHEN PAYMODE.pay_mode_code = 'PAPER_TRANSACTION' AND SETTLE.claim_type = 'LOS' THEN 'CHEQUE'							
							WHEN PAYMODE.pay_mode_code = 'PAPER_TRANSACTION' AND SETTLE.claim_type = 'SAL,SUB' AND RESERVE_TYPE.reserve_type_name IN (N'Subrogation',N'Salvage')  THEN 'RECEIPT'
							WHEN PAYMODE.pay_mode_code = 'PAPER_TRANSACTION' AND SETTLE.claim_type = 'LOS,SAL,SUB' THEN 'RECEIPT'
							WHEN PAYMODE.pay_mode_code = 'PAPER_TRANSACTION' THEN 'CHEQUE'							
							WHEN PAYMODE.pay_mode_code = 'PAY_NOW' AND LEN(ISNULL(SETTLE_PAYEE.uen, '')) > 0 THEN 'UEN'
							WHEN PAYMODE.pay_mode_code = 'PAY_NOW' AND LEN(ISNULL(SETTLE_PAYEE.nric, '')) > 0 THEN 'NRIC'
							WHEN PAYMODE.pay_mode_code = 'PAY_NOW' AND LEN(ISNULL(CONVERT(VARCHAR, SETTLE_PAYEE.mobile_number), '')) > 0 THEN 'MOBILE'
							WHEN PAYMODE.pay_mode_code = 'PAPER_TRANSACTION_INTERNAL_ADJUSTMENT' THEN 'IAD'
							WHEN PAYMODE.pay_mode_code = 'PAPER_TRANSACTION_MANUAL_CHEQUE' THEN 'CHEQUE'
							WHEN PAYMODE.pay_mode_code = 'PAPER_TRANSACTION_CREDIT_NOTE' THEN 'CRN'
							WHEN PAYMODE.pay_mode_code = 'PAPER_TRANSACTION_DEBIT_NOTE' THEN 'DRN'
							WHEN PAYMODE.pay_mode_code = 'PAPER_TRANSACTION_REFUND' THEN 'RECEIPT'
							WHEN PAYMODE.pay_mode_code = 'PAPER_TRANSACTION_BANK_TRANSFER' THEN 'LFT'
							WHEN PAYMODE.pay_mode_code = 'PAPER_TRANSACTION_CLAIM_FUND' THEN 'LFT'
							WHEN PAYMODE.pay_mode_code = 'PAPER_TRANSACTION_RECOVERY' AND SETTLE.claim_type = 'SAL,SUB' AND RESERVE_TYPE.reserve_type_name IN (N'Subrogation',N'Salvage')  THEN 'RECEIPT'
							ELSE LEFT(PAYMODE.pay_mode_code, 25)
                       END AS PAYMENTMETHOD,
				       CASE WHEN PAYMODE.pay_mode_code IN (N'CHEQUE',N'BANK_CHEQUE') THEN 'MAIL'
					        WHEN PAYMODE.pay_mode_code = 'LOCAL_FUND_TRANSFER' AND CLAIM.region_source = 2 THEN 'FPS'
							WHEN PAYMODE.pay_mode_code = 'LOCAL_FUND_TRANSFER' AND SETTLE_ITEM.settle_amount > 200000 THEN 'GIRO'
					        WHEN PAYMODE.pay_mode_code = 'LOCAL_FUND_TRANSFER' THEN 'FAST'
							WHEN PAYMODE.pay_mode_code = 'WIRE_TRANSFER' THEN 'WIR'
						    WHEN PAYMODE.pay_mode_code = 'PAPER_TRANSACTION' AND SETTLE_PAYEE.payee_name LIKE '%Central Provident Fund Board%' THEN 'GIRO'
							WHEN PAYMODE.pay_mode_code = 'PAPER_TRANSACTION' AND SETTLE.claim_type = 'LOS' THEN 'CHEQUE'							
							WHEN PAYMODE.pay_mode_code = 'PAPER_TRANSACTION' AND SETTLE.claim_type = 'SAL,SUB' AND RESERVE_TYPE.reserve_type_name IN (N'Subrogation',N'Salvage')  THEN 'RECEIPT'
							WHEN PAYMODE.pay_mode_code = 'PAPER_TRANSACTION' AND SETTLE.claim_type = 'LOS,SAL,SUB' THEN 'RECEIPT'
							WHEN PAYMODE.pay_mode_code = 'PAPER_TRANSACTION' THEN 'CHEQUE'							
							WHEN PAYMODE.pay_mode_code = 'PAY_NOW' AND LEN(ISNULL(SETTLE_PAYEE.uen, '')) > 0 THEN 'UEN'
							WHEN PAYMODE.pay_mode_code = 'PAY_NOW' AND LEN(ISNULL(SETTLE_PAYEE.nric, '')) > 0 THEN 'NRIC'
							WHEN PAYMODE.pay_mode_code = 'PAY_NOW' AND LEN(ISNULL(CONVERT(VARCHAR, SETTLE_PAYEE.mobile_number), '')) > 0 THEN 'MOBILE'
							WHEN PAYMODE.pay_mode_code = 'PAPER_TRANSACTION_INTERNAL_ADJUSTMENT' THEN 'IAD'
							WHEN PAYMODE.pay_mode_code = 'PAPER_TRANSACTION_MANUAL_CHEQUE' THEN 'CHEQUE'
							WHEN PAYMODE.pay_mode_code = 'PAPER_TRANSACTION_CREDIT_NOTE' THEN 'CRN'
							WHEN PAYMODE.pay_mode_code = 'PAPER_TRANSACTION_DEBIT_NOTE' THEN 'DRN'
							WHEN PAYMODE.pay_mode_code = 'PAPER_TRANSACTION_REFUND' THEN 'RECEIPT'
							WHEN PAYMODE.pay_mode_code = 'PAPER_TRANSACTION_BANK_TRANSFER' THEN 'LFT'
							WHEN PAYMODE.pay_mode_code = 'PAPER_TRANSACTION_CLAIM_FUND' THEN 'LFT'
							WHEN PAYMODE.pay_mode_code = 'PAPER_TRANSACTION_RECOVERY' AND SETTLE.claim_type = 'SAL,SUB' AND RESERVE_TYPE.reserve_type_name IN (N'Subrogation',N'Salvage')  THEN 'RECEIPT'
							ELSE PAYMODE.pay_mode_code 
                       END AS PAYMENTDELIVERYTYPE
					FROM AW_SRC.eBao.claim_t_clm_case AS CLAIM
						LEFT JOIN AW_SRC.ebao.claim_t_clm_object AS SUBCLAIM
							ON SUBCLAIM.case_id = CLAIM.case_id
							AND SUBCLAIM.region_source = CLAIM.region_source
						LEFT JOIN AW_SRC.ebao.claim_t_clm_item AS ITEM
							ON SUBCLAIM.object_id = ITEM.object_id
							AND SUBCLAIM.region_source = ITEM.region_source
						LEFT JOIN AW_SRC.ebao.claim_t_clm_settle AS SETTLE
							ON SETTLE.case_id = CLAIM.case_id
							AND SETTLE.region_source = CLAIM.region_source
						LEFT JOIN AW_SRC.ebao.claim_t_clm_settle_payee AS SETTLE_PAYEE
							ON SETTLE_PAYEE.settle_id = SETTLE.settle_id
							AND SETTLE_PAYEE.region_source = SETTLE.region_source
						LEFT JOIN AW_SRC.ebao.claim_t_clm_settle_item AS SETTLE_ITEM
							ON SETTLE_ITEM.settle_payee_id = SETTLE_PAYEE.settle_payee_id
							   AND ITEM.item_id = SETTLE_ITEM.item_id
							   AND ITEM.region_source = SETTLE_ITEM.region_source
						LEFT JOIN AW_SRC.ebao.claim_t_clm_reserve_type AS RESERVE_TYPE
							ON RESERVE_TYPE.reserve_type_code = SETTLE_ITEM.reserve_type
							AND RESERVE_TYPE.region_source = SETTLE_ITEM.region_source
						LEFT JOIN AW_SRC.ebao.claim_t_clm_payment_type AS PAYMENT_TYPE
							ON PAYMENT_TYPE.payment_type_code = SETTLE_ITEM.payment_type
							AND PAYMENT_TYPE.region_source = SETTLE_ITEM.region_source
						LEFT JOIN AW_SRC.ebao.claim_t_clm_pol_insured AS INSURED
							ON INSURED.insured_id = SUBCLAIM.insured_id
							AND Insured.region_source = SUBCLAIM.region_source
						LEFT JOIN AW_SRC.ebao.claim_t_clm_policy AS POLICY
							ON POLICY.case_id = CLAIM.case_id
							AND policy.region_source = CLAIM.region_source
							AND POLICY.update_time = (SELECT MAX(X.update_time) FROM AW_SRC.ebao.claim_t_clm_policy as X WHERE X.case_id = POLICY.case_id)
						LEFT JOIN DM_DataStandard.eBao.ClaimMovementType AS Mvt 
						     ON mvt.eBaoMovementTypeName = TRIM(PAYMENT_TYPE.payment_type_name) 
							 AND mvt.region_source = PAYMENT_TYPE.region_source 
							 AND mvt.TRANSACTION_TYPE = 'SET'
						LEFT JOIN DM_DataStandard.eBao.ClaimMovementType AS resMvt 
						     ON resmvt.eBaoMovementTypeName = TRIM(RESERVE_TYPE.reserve_type_name) 
							 AND resmvt.region_source = RESERVE_TYPE.region_source 
							 AND resmvt.TRANSACTION_TYPE = 'RES'
						LEFT JOIN ETL.dbo.day AS d
							ON d.sql_date = CAST(COALESCE(SETTLE.approve_date, SETTLE.submit_date) AS DATE)
						LEFT JOIN ETL.dbo.day AS e
							ON e.sql_date = CAST(SETTLE_ITEM.insert_time AS DATE)
						LEFT JOIN AW_SRC.ebao.claim_t_pub_pay_mode AS PAYMODE 
						    ON PAYMODE.pay_mode_id = SETTLE_PAYEE.pay_mode
							AND PAYMODE.region_source = SETTLE_PAYEE.region_source
					WHERE CAST(CLAIM.product_code as VARCHAR(20)) <> '2020401'--EXCLUDE GENERIC PRODUCT (PRODUCT_TYPE_CODE = 'GNRC')
						  AND SUBCLAIM.status_code IS NOT NULL
						  AND UPPER(SUBCLAIM.status_code) NOT IN ( 'FNOL', 'REJECT','REJECTED' )
						  AND item.item_id IS NOT NULL
						  AND SETTLE.settlement_no IS NOT NULL
						  AND SETTLE_ITEM.reserve_type IS NOT NULL
						  AND SETTLE_ITEM.payment_type IS NOT NULL
						  AND NOT (
									  SETTLE_ITEM.settle_amount = '0.00000000'
									  AND SETTLE_ITEM.local_settle_amount = '0.00000000'
								  )
						  AND
						  (
							  SETTLE.approve_date >= @stagingdate
							  OR SETTLE.submit_date >= @stagingdate
							  OR SETTLE_ITEM.update_time >= @stagingdate
						  )                  
                        
    UNION ALL
	--------------------------------------------------Reserves---------------------------------
		SELECT FORMAT(CLAIM.region_Source,'00') AS region_source,
				   CONCAT_WS('-', CAST(CLAIM.claim_no AS VARCHAR), CAST(SUBCLAIM.seq_no AS VARCHAR)) AS CLM_CD,
				   CONCAT_WS('-',CAST(CLAIM.claim_no AS VARCHAR),CAST(SUBCLAIM.seq_no AS VARCHAR),CAST(SUBCLAIM.insured_id_two AS VARCHAR)) AS SEC_CD,
				   CONCAT_WS('-',CAST('RES' AS VARCHAR),
								CAST(RESERVE.reserve_id AS VARCHAR),
								CAST(SUBCLAIM.object_id AS VARCHAR),
								CAST(CASE
										 WHEN RESERVE_TYPE.CLAIM_TYPE_CODE IS NULL
											  OR RESERVE_TYPE.EXPENSE_FLAG IS NULL THEN
											 'NULLVAL'
										 WHEN RESERVE_TYPE.CLAIM_TYPE_CODE = 'SAL'
											  AND RESERVE_TYPE.EXPENSE_FLAG = 'N' THEN
											 'SAL'
										 WHEN RESERVE_TYPE.CLAIM_TYPE_CODE = 'SAL'
											  AND RESERVE_TYPE.EXPENSE_FLAG = 'Y' THEN
											 'SALEXP'
										 WHEN RESERVE_TYPE.CLAIM_TYPE_CODE = 'SUB'
											  AND RESERVE_TYPE.EXPENSE_FLAG = 'N' THEN
											 'SUB'
										 WHEN RESERVE_TYPE.CLAIM_TYPE_CODE = 'SUB'
											  AND RESERVE_TYPE.EXPENSE_FLAG = 'Y' THEN
											 'SUBEXP'
										 WHEN RESERVE_TYPE.CLAIM_TYPE_CODE = 'LOS'
											  AND RESERVE_TYPE.EXPENSE_FLAG = 'N' THEN
											 'IND'
										 WHEN RESERVE_TYPE.CLAIM_TYPE_CODE = 'LOS'
											  AND RESERVE_TYPE.EXPENSE_FLAG = 'Y' THEN
											 'EXP'
										 ELSE
											 'NULLVAL'
									 END AS VARCHAR),
								CAST(RESERVE_HISTORY.his_id AS VARCHAR),
								CAST(ITEM.item_id AS VARCHAR)
							) AS CLM_TRN_HDR_CD,
				   IIF(POLICY.direct_or_assumed_indicator ='A',2,1) AS CLM_TRN_AMT_CD,              ---DIRECT
				   POLICY.aw_policy_id AS DIRECT_PLCY_CD,
				   POLICY.aw_policy_id + '_' + CAST(SUBCLAIM.business_class AS VARCHAR(5)) DIRECT_SECT_CD,
				   '-9999' AS DIRECT_SECT_DTL_CD,
				   'forcing join at PSD' AS DIRECT_COV_CD,
				   '-9999' AS RI_PLCY_CD,
				   '-9999' AS RI_SECT_CD,
				   '-9999' AS RI_ATTACH_SEQ,
				   RESERVE.currency_code AS ORIG_CURR,
				   '0' AS OUTSNG_PAYMNT,
				   '1' AS OUTSNG_TYP,
				   '-9999' AS FGU_AMT,
				   ISNULL(resMvt.EDWMovementTypeCode,'-9999')AS CLM_MVMT_TYP2,
				   CONCAT_WS('-',CAST('RES' AS VARCHAR),
								CAST(RESERVE.reserve_id AS VARCHAR),
								CAST(SUBCLAIM.object_id AS VARCHAR),
								CAST(CASE
										 WHEN RESERVE_TYPE.CLAIM_TYPE_CODE IS NULL
											  OR RESERVE_TYPE.EXPENSE_FLAG IS NULL THEN
											 'NULLVAL'
										 WHEN RESERVE_TYPE.CLAIM_TYPE_CODE = 'SAL'
											  AND RESERVE_TYPE.EXPENSE_FLAG = 'N' THEN
											 'SAL'
										 WHEN RESERVE_TYPE.CLAIM_TYPE_CODE = 'SAL'
											  AND RESERVE_TYPE.EXPENSE_FLAG = 'Y' THEN
											 'SALEXP'
										 WHEN RESERVE_TYPE.CLAIM_TYPE_CODE = 'SUB'
											  AND RESERVE_TYPE.EXPENSE_FLAG = 'N' THEN
											 'SUB'
										 WHEN RESERVE_TYPE.CLAIM_TYPE_CODE = 'SUB'
											  AND RESERVE_TYPE.EXPENSE_FLAG = 'Y' THEN
											 'SUBEXP'
										 WHEN RESERVE_TYPE.CLAIM_TYPE_CODE = 'LOS'
											  AND RESERVE_TYPE.EXPENSE_FLAG = 'N' THEN
											 'IND'
										 WHEN RESERVE_TYPE.CLAIM_TYPE_CODE = 'LOS'
											  AND RESERVE_TYPE.EXPENSE_FLAG = 'Y' THEN
											 'EXP'
										 ELSE
											 'NULLVAL'
									 END AS VARCHAR),
								CAST(RESERVE_HISTORY.his_id AS VARCHAR),
								CAST(ITEM.item_id AS VARCHAR)
							) AS STAT_HDR_SQ,
				   '1' STAT_SEC_SQ,
				   '1900M01D01' AS PAYMNT_DT,
				   e.kalido_join_date AS ENTRY_DT,
				   '1900M01D01' AS CLM_DT_PIAD_FROM,
				   '1900M01D01' AS CLM_DT_PAID_TO,
				   d.kalido_join_date AS RPTNG_DT,
				   e.kalido_join_date AS POSTNG_DT,
				   CONVERT(VARCHAR(40), RESERVE_HISTORY.update_time, 101) AS TRANS_DT,
				   '-9999' PARTICIPANT_CD,
				   NULL PARTICIPANTSHAREOFWHOLE,
				   0 AS TRANS_AMT,
				   CAST(RESERVE_HISTORY.outstanding_changed AS MONEY) AS MVMT_AMT,
				   0 AS TRANS_AMT_USD,
				   CAST(RESERVE_HISTORY.outstanding_changed * (CASE WHEN RESERVE.CURRENCY_CODE = 'USD' THEN 1.00 ELSE ISNULL(ex.ExchangeRate,CLAIM.reserve_exchange_rate) END) AS MONEY) AS MVMT_AMT_USD,
				   '1' AS AUTH_STS,
				   '1' AS OS_STS,
				   '-9999' AS PAYEE_CD,
				   ISNULL(IIF(SUBCLAIM.region_source=1,CAST(RESERVE.insert_by AS VARCHAR(20)),CAST(RESERVE.insert_by AS VARCHAR(20))+'_'+FORMAT(SUBCLAIM.region_Source,'00')),'-9999') AS CLM_USR_CD, --addressing in Day 2
				   0 AS AMT_RETAINED_FLAG,
				   LEFT(ISNULL(d.kalido_join_date, e.kalido_join_date), 7) Genius_TRANS_DT,
				   ISNULL(IIF(RESERVE.region_source=1,CAST(RESERVE_HISTORY.update_by AS VARCHAR(20)),CAST(RESERVE_HISTORY.update_by AS VARCHAR(20))+'_'+FORMAT(RESERVE.region_source,'00')), '-9999') AS CLM_PMT_AUTH,
				   '01/01/1900' AS CLM_PMT_AUTH_DATE,
				   '00:00:00' AS CLM_PMT_AUTH_TIME,
				   '0' AS CLM_TXN_ASLOB,
				   CASE
					   WHEN RESERVE.CURRENCY_CODE = 'USD' THEN
						   1.00
					   ELSE
						   ISNULL(ex.ExchangeRate,CLAIM.reserve_exchange_rate)
				   END AS ClaimTransactionFXRate,
				   0.00 AS ICP,
				   'Gross' AS ICPFlag,
				   POLICY.aw_policy_id policycode,
				   '2' AS loaded_by_sub_query,
				   SUBCLAIM.business_class AS clm100_class,
				   TRY_CAST(INSURED.insured_name AS INT)AS riskgp,
				   SUBCLAIM.insured_id_one AS riskno,
				   SUBCLAIM.business_class AS business_class,
				   CAST(RESERVE_HISTORY.update_time AS DATE) AS transaction_date,
				   @source_key AS source_key,
				   CASE WHEN RESERVE.region_Source = 01 AND POLICY.organ_id = '370000004' THEN 'MYR'
				        WHEN RESERVE.region_Source = 01 THEN 'SGD'
						WHEN RESERVE.region_Source = 02 THEN 'HKD'
						WHEN RESERVE.region_Source = 03 THEN 'AUD'
					    ELSE 'USD'
					END AS reporting_currency_code_1,
				   NULL AS reporting_currency_code_2,
				   1.0 AS reporting_currency_rate_1,
				   NULL AS reporting_currency_rate_2,
				   NULL AS SETTLEMENT_CURRENCY_CODE,
				   ISNULL(POLICY.policy_system,'Premium') AS policy_source,
				   'RES' AS transaction_type,
					NULL AS PAYMENTMETHOD,
				    NULL AS PAYMENTDELIVERYTYPE
		  FROM AW_SRC.ebao.claim_t_clm_case AS CLAIM
				LEFT JOIN AW_SRC.ebao.claim_t_clm_object AS SUBCLAIM
					ON SUBCLAIM.case_id = CLAIM.case_id
					AND SUBCLAIM.region_source = CLAIM.region_source
				LEFT JOIN AW_SRC.ebao.claim_t_clm_item AS ITEM
					ON SUBCLAIM.object_id = ITEM.object_id
					AND SUBCLAIM.region_source = ITEM.region_source
				LEFT JOIN AW_SRC.ebao.claim_t_clm_reserve AS RESERVE
					ON RESERVE.item_id = ITEM.item_id
					AND RESERVE.region_source = ITEM.region_source
				LEFT JOIN AW_SRC.ebao.claim_t_CLM_RESERVE_TYPE AS RESERVE_TYPE
					ON RESERVE_TYPE.RESERVE_TYPE_CODE = RESERVE.reserve_type
					AND RESERVE_TYPE.region_source = RESERVE.region_source
				LEFT JOIN AW_SRC.ebao.claim_t_clm_reserve_his AS RESERVE_HISTORY
					ON RESERVE_HISTORY.item_id = RESERVE.item_id
					   AND RESERVE_HISTORY.reserve_type = RESERVE.reserve_type
					   AND RESERVE_HISTORY.region_source = RESERVE.region_source
				LEFT JOIN AW_SRC.ebao.claim_T_CLM_POL_INSURED AS INSURED
					ON INSURED.insured_id = SUBCLAIM.insured_id
					AND INSURED.region_source = SUBCLAIM.region_source
				LEFT JOIN AW_SRC.ebao.claim_t_clm_policy AS POLICY
					ON POLICY.case_id = CLAIM.case_id
					AND POLICY.region_source = CLAIM.region_source
					AND POLICY.update_time = (SELECT MAX(X.update_time) FROM AW_SRC.ebao.claim_t_clm_policy as X WHERE X.case_id = POLICY.case_id)
				LEFT JOIN DM_DataStandard.eBao.ClaimMovementType AS resMvt 
						     ON resmvt.eBaoMovementTypeName = TRIM(RESERVE_TYPE.reserve_type_name) 
							 AND resmvt.region_source = RESERVE_TYPE.region_source 
							 AND resmvt.TRANSACTION_TYPE = 'RES'
				LEFT JOIN ETL.dbo.day AS d
					ON d.sql_date = CAST(RESERVE_HISTORY.update_time AS DATE)
				LEFT JOIN ETL.dbo.day AS e
					ON e.sql_date = CAST(RESERVE_HISTORY.insert_time AS DATE)
				CROSS APPLY AW_STG.dbo.get_transaction_date_edw2 (d.sql_date,'1900-01-01') gap
				LEFT JOIN EDW_PREPROD.dbo.accounting_periods ap ON ap.accounting_period_key = gap.accounting_period_key
				LEFT JOIN EDW_PREPROD.dbo.LOOKUP_GENIUS_CURRENCYRATES AS ex 
					ON ap.accounting_period_code = ex.JoinMonth AND ex.ISOCode= RESERVE.CURRENCY_CODE COLLATE Latin1_General_CI_AI
			WHERE CAST(CLAIM.product_code as VARCHAR(20)) <> '2020401'--EXCLUDE GENERIC PRODUCT (PRODUCT_TYPE_CODE = 'GNRC') 
				  AND SUBCLAIM.status_code IS NOT NULL
				  AND UPPER(SUBCLAIM.status_code) NOT IN ( 'FNOL', 'REJECT','REJECTED' )
				  AND item.item_id IS NOT NULL
			      --AND RESERVE.lock_flag = 'N' --CDP-361 
				  AND RESERVE.RESERVE_TYPE IS NOT NULL
				  AND RESERVE_HISTORY.outstanding_changed <> 0.00
				  AND (RESERVE_HISTORY.update_time >= @stagingdate
				       OR 
					   RESERVE_HISTORY.insert_time >= @stagingdate
					     OR
					   SUBCLAIM.update_time >= @stagingdate --riskno updates
					   )
    	          UNION ALL
					/*------------SG-GST Automation: Payables--------------------------------------------------------------------------*/
				    SELECT	
							FORMAT(CLAIM.region_Source,'00') AS region_source,
							CONCAT_WS('-', CAST(CLAIM.claim_no AS VARCHAR), CAST(SUBCLAIM.seq_no AS VARCHAR)) AS CLM_CD,
                            CONCAT_WS('-',CAST(CLAIM.claim_no AS VARCHAR),CAST(SUBCLAIM.seq_no AS VARCHAR),CAST(SUBCLAIM.insured_id_two AS VARCHAR)) AS SEC_CD,
                            CONCAT_WS('-','SET',
										CAST(SETTLE_PAYEE.settle_payee_id AS VARCHAR),
										CAST(SUBCLAIM.object_id AS VARCHAR),
										CAST(CASE
												WHEN RESERVE_TYPE.CLAIM_TYPE_CODE IS NULL OR RESERVE_TYPE.EXPENSE_FLAG IS NULL
													THEN 'NULLVAL'
												WHEN RESERVE_TYPE.CLAIM_TYPE_CODE = 'SAL' AND RESERVE_TYPE.EXPENSE_FLAG = 'N'
													THEN 'SAL'
												WHEN RESERVE_TYPE.CLAIM_TYPE_CODE = 'SAL' AND RESERVE_TYPE.EXPENSE_FLAG = 'Y'
													THEN 'SALEXP'
												WHEN RESERVE_TYPE.CLAIM_TYPE_CODE = 'SUB' AND RESERVE_TYPE.EXPENSE_FLAG = 'N'
													THEN 'SUB'
												WHEN RESERVE_TYPE.CLAIM_TYPE_CODE = 'SUB' AND RESERVE_TYPE.EXPENSE_FLAG = 'Y'
													THEN 'SUBEXP'
												WHEN RESERVE_TYPE.CLAIM_TYPE_CODE = 'LOS' AND RESERVE_TYPE.EXPENSE_FLAG = 'N'
													THEN 'IND'
												WHEN RESERVE_TYPE.CLAIM_TYPE_CODE = 'LOS' AND RESERVE_TYPE.EXPENSE_FLAG = 'Y'
													THEN 'EXP'
												ELSE
													'NULLVAL'
												END AS VARCHAR),
										CAST(SETTLE_ITEM.settle_item_id AS VARCHAR),
										CAST(ITEM.item_id AS VARCHAR),
										'GSTP'
								) AS CLM_TRN_HDR_CD,
					   IIF(POLICY.direct_or_assumed_indicator ='A',2,1) AS CLM_TRN_AMT_CD,              ---DIRECT
					   POLICY.aw_policy_id AS DIRECT_PLCY_CD,
					   POLICY.aw_policy_id + '_' + CAST(SUBCLAIM.business_class AS VARCHAR(5)) DIRECT_SECT_CD,
					   '-9999' AS DIRECT_SECT_DTL_CD,
					   'forcing join at PSD' AS DIRECT_COV_CD,
					   '-9999' AS RI_PLCY_CD,
					   '-9999' AS RI_SECT_CD,
					   '-9999' AS RI_ATTACH_SEQ,
					   SETTLE_ITEM.settle_currency AS ORIG_CURR,
					   '1' AS OUTSNG_PAYMNT,
					   '-9999' AS OUTSNG_TYP,
					   '-9999' AS FGU_AMT,
					   CASE
						   WHEN PAYMENT_TYPE.payment_type_name IS NULL THEN '-9999'
						   WHEN PAYMENT_TYPE.payment_type_name IN ( 'GST Recoverable') THEN resmvt.EDWMovementTypeCode
						   ELSE ISNULL(mvt.EDWMovementTypeCode,'-9999')
					   END AS CLM_MVMT_TYP2,
					   CONCAT_WS('-','SET',
									CAST(SETTLE_PAYEE.settle_payee_id AS VARCHAR),
									CAST(SUBCLAIM.object_id AS VARCHAR),
									CAST(CASE
											 WHEN RESERVE_TYPE.claim_type_code IS NULL
												  OR RESERVE_TYPE.expense_flag IS NULL THEN
												 'NULLVAL'
											 WHEN RESERVE_TYPE.claim_type_code = 'SAL'
												  AND RESERVE_TYPE.expense_flag = 'N' THEN
												 'SAL'
											 WHEN RESERVE_TYPE.claim_type_code = 'SAL'
												  AND RESERVE_TYPE.expense_flag = 'Y' THEN
												 'SALEXP'
											 WHEN RESERVE_TYPE.claim_type_code = 'SUB'
												  AND RESERVE_TYPE.expense_flag = 'N' THEN
												 'SUB'
											 WHEN RESERVE_TYPE.claim_type_code = 'SUB'
												  AND RESERVE_TYPE.expense_flag = 'Y' THEN
												 'SUBEXP'
											 WHEN RESERVE_TYPE.claim_type_code = 'LOS'
												  AND RESERVE_TYPE.expense_flag = 'N' THEN
												 'IND'
											 WHEN RESERVE_TYPE.claim_type_code = 'LOS'
												  AND RESERVE_TYPE.expense_flag = 'Y' THEN
												 'EXP'
											 ELSE
												 'NULLVAL'
										 END AS VARCHAR),
									CAST(SETTLE_ITEM.settle_item_id AS VARCHAR),
									CAST(ITEM.item_id AS VARCHAR),
									'GSTP'
								) STAT_HDR_SQ,
					   '1' STAT_SEC_SQ,
					   d.kalido_join_date AS PAYMNT_DT,
					   e.kalido_join_date AS ENTRY_DT,
					   d.kalido_join_date AS CLM_DT_PIAD_FROM,
					   d.kalido_join_date AS CLM_DT_PAID_TO,
					   d.kalido_join_date AS RPTNG_DT,
					   e.kalido_join_date AS POSTNG_DT,
					   CONVERT(VARCHAR(40), COALESCE(SETTLE.approve_date, SETTLE.submit_date), 101) AS TRANS_DT,
					   '-9999' PARTICIPANT_CD,
					   NULL PARTICIPANTSHAREOFWHOLE,
					   SETTLE_ITEM.gst_payable AS TRANS_AMT,
					   0 AS MVMT_AMT,
					   ROUND(SETTLE_ITEM.gst_payable*SETTLE_ITEM.local_exchange_rate,2) AS TRANS_AMT_USD,
					   0 AS MVMT_AMT_USD,
					   '1' AS AUTH_STS,
					   '-9999' AS OS_STS,
					   CASE WHEN POLICY.policy_system = 'GENIUS' THEN IIF(SETTLE_PAYEE.region_source=1,CAST(SETTLE_PAYEE.settle_payee_id AS VARCHAR(30)),CAST(SETTLE_PAYEE.settle_payee_id AS VARCHAR(30))+'_'+FORMAT(SETTLE_PAYEE.region_source,'00','en-US'))
					        WHEN [SETTLE_PAYEE].[region_source] = 1 THEN CAST(ISNULL(@GST_PayeeID,'-9999') AS VARCHAR(30))
					        ELSE CAST(ISNULL(@GST_PayeeID_AU,'-9999') AS VARCHAR(30)) END AS PAYEE_CD,
					   CASE WHEN [SUBCLAIM].[region_source] = 01 THEN ISNULL(CAST(SETTLE_PAYEE.insert_by AS VARCHAR(20)),'-9999') 
					        ELSE ISNULL(CAST(SETTLE_PAYEE.insert_by AS VARCHAR(20))+'_'+FORMAT(SUBCLAIM.region_Source,'00'),'-9999')  END AS CLM_USR_CD, --addressing in Day 2
					   0 AS AMT_RETAINED_FLAG,
					   LEFT(ISNULL(d.kalido_join_date, e.kalido_join_date), 7) Genius_TRANS_DT,
					   CASE WHEN [SETTLE].[region_source] = 01 THEN CAST(COALESCE(SETTLE.approver, SETTLE.update_by, '-9999') AS VARCHAR)
					        ELSE ISNULL(CAST(ISNULL(SETTLE.approver, SETTLE.update_by) AS VARCHAR(20))+'_'+FORMAT(settle.region_Source,'00'),'-9999') END AS CLM_PMT_AUTH,
					   CAST(COALESCE(SETTLE.approve_date, SETTLE.submit_date) AS DATE) AS CLM_PMT_AUTH_DATE,
					   CAST(COALESCE(SETTLE.approve_date, SETTLE.submit_date) AS TIME) CLM_PMT_AUTH_TIME,
					   '0' AS CLM_TXN_ASLOB,
					   CASE
						   WHEN SETTLE_ITEM.settle_currency = 'USD' THEN
							   1.00
						   ELSE
							   SETTLE_ITEM.local_exchange_rate
					   END AS ClaimTransactionFXRate,
					   0.00 AS ICP,
					   'Gross' AS ICPFlag,
					   POLICY.aw_policy_id policycode,
					   '3' AS loaded_by_sub_query,
					   SUBCLAIM.business_class AS clm100_class,
					   TRY_CAST(INSURED.insured_name AS INT) AS riskgp,
					   SUBCLAIM.insured_id_one AS riskno,
					   SUBCLAIM.business_class AS business_class,
					   CAST(COALESCE(SETTLE.approve_date, SETTLE.submit_date) AS DATE) AS transaction_date,
					   @source_key AS source_key,
					   CASE WHEN settle.region_Source = 01 THEN 'SGD'
							WHEN settle.region_Source = 03 THEN 'AUD'
							ELSE 'USD'
					        END AS reporting_currency_code_1,
					   NULL AS reporting_currency_code_2,
					   1.0 AS reporting_currency_rate_1,
					   NULL AS reporting_currency_rate_2,
					   SETTLE_PAYEE.SETTLE_CURRENCY, 
					   ISNULL(POLICY.policy_system,'Premium') AS policy_source,
					   'SET' AS transaction_type,
					   IIF (SETTLE_ITEM.gst_payable < 0, 'GST RECOVERABLE' ,'GST PAYABLE' )  AS PAYMENTMETHOD,
				       IIF (SETTLE_ITEM.gst_payable < 0, 'GST RECOVERABLE' ,'GST PAYABLE' ) AS PAYMENTDELIVERYTYPE
					FROM AW_SRC.eBao.claim_t_clm_case AS CLAIM
						LEFT JOIN AW_SRC.ebao.claim_t_clm_object AS SUBCLAIM
							ON SUBCLAIM.case_id = CLAIM.case_id
							AND SUBCLAIM.region_source = CLAIM.region_source
						LEFT JOIN AW_SRC.ebao.claim_t_clm_item AS ITEM
							ON SUBCLAIM.object_id = ITEM.object_id
							AND SUBCLAIM.region_source = ITEM.region_source
						LEFT JOIN AW_SRC.ebao.claim_t_clm_settle AS SETTLE
							ON SETTLE.case_id = CLAIM.case_id
							AND SETTLE.region_source = CLAIM.region_source
						LEFT JOIN AW_SRC.ebao.claim_t_clm_settle_payee AS SETTLE_PAYEE
							ON SETTLE_PAYEE.settle_id = SETTLE.settle_id
							AND SETTLE_PAYEE.region_source = SETTLE.region_source
						LEFT JOIN AW_SRC.ebao.claim_t_clm_settle_item AS SETTLE_ITEM
							ON SETTLE_ITEM.settle_payee_id = SETTLE_PAYEE.settle_payee_id
							   AND ITEM.item_id = SETTLE_ITEM.item_id
							   AND ITEM.region_source = SETTLE_ITEM.region_source
						LEFT JOIN AW_SRC.ebao.claim_t_clm_reserve_type AS RESERVE_TYPE
							ON RESERVE_TYPE.reserve_type_code = SETTLE_ITEM.reserve_type
							AND RESERVE_TYPE.region_source = SETTLE_ITEM.region_source
						LEFT JOIN AW_SRC.ebao.claim_t_clm_payment_type AS PAYMENT_TYPE
							ON PAYMENT_TYPE.payment_type_code = SETTLE_ITEM.payment_type
							AND PAYMENT_TYPE.region_source = SETTLE_ITEM.region_source
						LEFT JOIN AW_SRC.ebao.claim_t_clm_pol_insured AS INSURED
							ON INSURED.insured_id = SUBCLAIM.insured_id
							AND Insured.region_source = SUBCLAIM.region_source
						LEFT JOIN AW_SRC.ebao.claim_t_clm_policy AS POLICY
							ON POLICY.case_id = CLAIM.case_id
							AND policy.region_source = CLAIM.region_source
							AND POLICY.update_time = (SELECT MAX(X.update_time) FROM AW_SRC.ebao.claim_t_clm_policy as X WHERE X.case_id = POLICY.case_id)
						LEFT JOIN DM_DataStandard.eBao.ClaimMovementType AS Mvt 
						     ON mvt.eBaoMovementTypeName = TRIM(PAYMENT_TYPE.payment_type_name) 
							 AND mvt.region_source = PAYMENT_TYPE.region_source 
							 AND mvt.TRANSACTION_TYPE = 'SET'
						LEFT JOIN DM_DataStandard.eBao.ClaimMovementType AS resMvt 
						     ON resmvt.eBaoMovementTypeName = TRIM(RESERVE_TYPE.reserve_type_name) 
							 AND resmvt.region_source = RESERVE_TYPE.region_source 
							 AND resmvt.TRANSACTION_TYPE = 'RES'
						LEFT JOIN ETL.dbo.day AS d
							ON d.sql_date = CAST(COALESCE(SETTLE.approve_date, SETTLE.submit_date) AS DATE)
						LEFT JOIN ETL.dbo.day AS e
							ON e.sql_date = CAST(SETTLE_ITEM.insert_time AS DATE)
						LEFT JOIN AW_SRC.ebao.claim_t_pub_pay_mode AS PAYMODE 
						    ON PAYMODE.pay_mode_id = SETTLE_PAYEE.pay_mode
							AND PAYMODE.region_source = SETTLE_PAYEE.region_source
					WHERE claim.region_source IN(1,3) ---SG&AU ONLY
					AND CAST(CLAIM.product_code as VARCHAR(20)) <> '2020401'--EXCLUDE GENERIC PRODUCT (PRODUCT_TYPE_CODE = 'GNRC')
						  AND SUBCLAIM.status_code IS NOT NULL
						  AND UPPER(SUBCLAIM.status_code) NOT IN ( 'FNOL', 'REJECT','REJECTED' )
						  AND item.item_id IS NOT NULL
						  AND SETTLE.settlement_no IS NOT NULL
						  AND SETTLE_ITEM.reserve_type IS NOT NULL
						  AND SETTLE_ITEM.payment_type IS NOT NULL
						  AND SETTLE_ITEM.gst_payable <> '0.00000000'
						  AND 
						  (
							  SETTLE.approve_date >= @stagingdate
							  OR SETTLE.submit_date >= @stagingdate
							  OR SETTLE_ITEM.update_time >= @stagingdate
						  )
				UNION ALL
                         /*-------------SG-GST Automation: gst_recoverable---------------------------------------------------------------------*/
						    SELECT	
							FORMAT(CLAIM.region_Source,'00') AS region_source,
							CONCAT_WS('-', CAST(CLAIM.claim_no AS VARCHAR), CAST(SUBCLAIM.seq_no AS VARCHAR)) AS CLM_CD,
                            CONCAT_WS('-',CAST(CLAIM.claim_no AS VARCHAR),CAST(SUBCLAIM.seq_no AS VARCHAR),CAST(SUBCLAIM.insured_id_two AS VARCHAR)) AS SEC_CD,
                            CONCAT_WS('-','SET',
										CAST(SETTLE_PAYEE.settle_payee_id AS VARCHAR),
										CAST(SUBCLAIM.object_id AS VARCHAR),
										CAST(CASE
												WHEN RESERVE_TYPE.CLAIM_TYPE_CODE IS NULL OR RESERVE_TYPE.EXPENSE_FLAG IS NULL
													THEN 'NULLVAL'
												WHEN RESERVE_TYPE.CLAIM_TYPE_CODE = 'SAL' AND RESERVE_TYPE.EXPENSE_FLAG = 'N'
													THEN 'SAL'
												WHEN RESERVE_TYPE.CLAIM_TYPE_CODE = 'SAL' AND RESERVE_TYPE.EXPENSE_FLAG = 'Y'
													THEN 'SALEXP'
												WHEN RESERVE_TYPE.CLAIM_TYPE_CODE = 'SUB' AND RESERVE_TYPE.EXPENSE_FLAG = 'N'
													THEN 'SUB'
												WHEN RESERVE_TYPE.CLAIM_TYPE_CODE = 'SUB' AND RESERVE_TYPE.EXPENSE_FLAG = 'Y'
													THEN 'SUBEXP'
												WHEN RESERVE_TYPE.CLAIM_TYPE_CODE = 'LOS' AND RESERVE_TYPE.EXPENSE_FLAG = 'N'
													THEN 'IND'
												WHEN RESERVE_TYPE.CLAIM_TYPE_CODE = 'LOS' AND RESERVE_TYPE.EXPENSE_FLAG = 'Y'
													THEN 'EXP'
												ELSE
													'NULLVAL'
												END AS VARCHAR),
										CAST(SETTLE_ITEM.settle_item_id AS VARCHAR),
										CAST(ITEM.item_id AS VARCHAR),
										'GSTR'
								) AS CLM_TRN_HDR_CD,
					   IIF(POLICY.direct_or_assumed_indicator ='A',2,1) AS CLM_TRN_AMT_CD,              ---DIRECT
					   POLICY.aw_policy_id AS DIRECT_PLCY_CD,
					   POLICY.aw_policy_id + '_' + CAST(SUBCLAIM.business_class AS VARCHAR(5)) DIRECT_SECT_CD,
					   '-9999' AS DIRECT_SECT_DTL_CD,
					   'forcing join at PSD' AS DIRECT_COV_CD,
					   '-9999' AS RI_PLCY_CD,
					   '-9999' AS RI_SECT_CD,
					   '-9999' AS RI_ATTACH_SEQ,
					   SETTLE_ITEM.settle_currency AS ORIG_CURR,
					   '1' AS OUTSNG_PAYMNT,
					   '-9999' AS OUTSNG_TYP,
					   '-9999' AS FGU_AMT,
					   CASE
						   WHEN PAYMENT_TYPE.payment_type_name IS NULL THEN '-9999'
						   WHEN PAYMENT_TYPE.payment_type_name IN ( 'GST Recoverable') THEN resmvt.EDWMovementTypeCode
						   ELSE ISNULL(mvt.EDWMovementTypeCode,'-9999')
					   END AS CLM_MVMT_TYP2,
					   CONCAT_WS('-','SET',
									CAST(SETTLE_PAYEE.settle_payee_id AS VARCHAR),
									CAST(SUBCLAIM.object_id AS VARCHAR),
									CAST(CASE
											 WHEN RESERVE_TYPE.claim_type_code IS NULL
												  OR RESERVE_TYPE.expense_flag IS NULL THEN
												 'NULLVAL'
											 WHEN RESERVE_TYPE.claim_type_code = 'SAL'
												  AND RESERVE_TYPE.expense_flag = 'N' THEN
												 'SAL'
											 WHEN RESERVE_TYPE.claim_type_code = 'SAL'
												  AND RESERVE_TYPE.expense_flag = 'Y' THEN
												 'SALEXP'
											 WHEN RESERVE_TYPE.claim_type_code = 'SUB'
												  AND RESERVE_TYPE.expense_flag = 'N' THEN
												 'SUB'
											 WHEN RESERVE_TYPE.claim_type_code = 'SUB'
												  AND RESERVE_TYPE.expense_flag = 'Y' THEN
												 'SUBEXP'
											 WHEN RESERVE_TYPE.claim_type_code = 'LOS'
												  AND RESERVE_TYPE.expense_flag = 'N' THEN
												 'IND'
											 WHEN RESERVE_TYPE.claim_type_code = 'LOS'
												  AND RESERVE_TYPE.expense_flag = 'Y' THEN
												 'EXP'
											 ELSE
												 'NULLVAL'
										 END AS VARCHAR),
									CAST(SETTLE_ITEM.settle_item_id AS VARCHAR),
									CAST(ITEM.item_id AS VARCHAR),
									'GSTR'
								) STAT_HDR_SQ,
					   '1' STAT_SEC_SQ,
					   d.kalido_join_date AS PAYMNT_DT,
					   e.kalido_join_date AS ENTRY_DT,
					   d.kalido_join_date AS CLM_DT_PIAD_FROM,
					   d.kalido_join_date AS CLM_DT_PAID_TO,
					   d.kalido_join_date AS RPTNG_DT,
					   e.kalido_join_date AS POSTNG_DT,
					   CONVERT(VARCHAR(40), COALESCE(SETTLE.approve_date, SETTLE.submit_date), 101) AS TRANS_DT,
					   '-9999' PARTICIPANT_CD,
					   NULL PARTICIPANTSHAREOFWHOLE,
					   SETTLE_ITEM.gst_recoverable AS TRANS_AMT,
					   0 AS MVMT_AMT,
					   ROUND(SETTLE_ITEM.gst_recoverable*SETTLE_ITEM.local_exchange_rate,2) AS TRANS_AMT_USD,
					   0 AS MVMT_AMT_USD,
					   '1' AS AUTH_STS,
					   '-9999' AS OS_STS,
					   CASE WHEN POLICY.policy_system = 'GENIUS' THEN IIF(SETTLE_PAYEE.region_source=1,CAST(SETTLE_PAYEE.settle_payee_id AS VARCHAR(30)),CAST(SETTLE_PAYEE.settle_payee_id AS VARCHAR(30))+'_'+FORMAT(SETTLE_PAYEE.region_source,'00','en-US'))
					        WHEN [SETTLE_PAYEE].[region_source] = 01 THEN CAST(ISNULL(@GST_PayeeID,'-9999') AS VARCHAR(30)) 
					        ELSE CAST(ISNULL(@GST_PayeeID_AU,'-9999') AS VARCHAR(30)) END AS PAYEE_CD,
					   CASE WHEN [SUBCLAIM].[region_source] = 01 THEN ISNULL(CAST(SETTLE_PAYEE.insert_by AS VARCHAR(20)),'-9999')
					        ELSE ISNULL(CAST(SETTLE_PAYEE.insert_by AS VARCHAR(20))+'_'+FORMAT(SUBCLAIM.region_Source,'00'),'-9999') END AS CLM_USR_CD, --addressing in Day 2
					   0 AS AMT_RETAINED_FLAG,
					   LEFT(ISNULL(d.kalido_join_date, e.kalido_join_date), 7) Genius_TRANS_DT,
					   CASE WHEN [SETTLE].[region_source] = 01 THEN CAST(COALESCE(SETTLE.approver, SETTLE.update_by, '-9999') AS VARCHAR) 
					        ELSE ISNULL(CAST(ISNULL(SETTLE.approver, SETTLE.update_by) AS VARCHAR(20))+'_'+FORMAT(settle.region_Source,'00'),'-9999') END AS CLM_PMT_AUTH,
					   CAST(COALESCE(SETTLE.approve_date, SETTLE.submit_date) AS DATE) AS CLM_PMT_AUTH_DATE,
					   CAST(COALESCE(SETTLE.approve_date, SETTLE.submit_date) AS TIME) CLM_PMT_AUTH_TIME,
					   '0' AS CLM_TXN_ASLOB,
					   CASE
						   WHEN SETTLE_ITEM.settle_currency = 'USD' THEN
							   1.00
						   ELSE
							   SETTLE_ITEM.local_exchange_rate
					   END AS ClaimTransactionFXRate,
					   0.00 AS ICP,
					   'Gross' AS ICPFlag,
					   POLICY.aw_policy_id policycode,
					   '4' AS loaded_by_sub_query,
					   SUBCLAIM.business_class AS clm100_class,
					   TRY_CAST(INSURED.insured_name AS INT) AS riskgp,
					   SUBCLAIM.insured_id_one AS riskno,
					   SUBCLAIM.business_class AS business_class,
					   CAST(COALESCE(SETTLE.approve_date, SETTLE.submit_date) AS DATE) AS transaction_date,
					   @source_key AS source_key,
					   CASE WHEN settle.region_Source = 01 THEN 'SGD'
							WHEN settle.region_Source = 03 THEN 'AUD'
							ELSE 'USD'
					        END AS reporting_currency_code_1,
					   NULL AS reporting_currency_code_2,
					   1.0 AS reporting_currency_rate_1,
					   NULL AS reporting_currency_rate_2,
					   SETTLE_PAYEE.SETTLE_CURRENCY, 
					   ISNULL(POLICY.policy_system,'Premium') AS policy_source,
					   'SET' AS transaction_type,
					   IIF (SETTLE_ITEM.gst_recoverable < 0, 'GST RECOVERABLE' ,'GST PAYABLE' )  AS PAYMENTMETHOD,
				       IIF (SETTLE_ITEM.gst_recoverable < 0, 'GST RECOVERABLE' ,'GST PAYABLE' ) AS PAYMENTDELIVERYTYPE
					FROM AW_SRC.eBao.claim_t_clm_case AS CLAIM
						LEFT JOIN AW_SRC.ebao.claim_t_clm_object AS SUBCLAIM
							ON SUBCLAIM.case_id = CLAIM.case_id
							AND SUBCLAIM.region_source = CLAIM.region_source
						LEFT JOIN AW_SRC.ebao.claim_t_clm_item AS ITEM
							ON SUBCLAIM.object_id = ITEM.object_id
							AND SUBCLAIM.region_source = ITEM.region_source
						LEFT JOIN AW_SRC.ebao.claim_t_clm_settle AS SETTLE
							ON SETTLE.case_id = CLAIM.case_id
							AND SETTLE.region_source = CLAIM.region_source
						LEFT JOIN AW_SRC.ebao.claim_t_clm_settle_payee AS SETTLE_PAYEE
							ON SETTLE_PAYEE.settle_id = SETTLE.settle_id
							AND SETTLE_PAYEE.region_source = SETTLE.region_source
						LEFT JOIN AW_SRC.ebao.claim_t_clm_settle_item AS SETTLE_ITEM
							ON SETTLE_ITEM.settle_payee_id = SETTLE_PAYEE.settle_payee_id
							   AND ITEM.item_id = SETTLE_ITEM.item_id
							   AND ITEM.region_source = SETTLE_ITEM.region_source
						LEFT JOIN AW_SRC.ebao.claim_t_clm_reserve_type AS RESERVE_TYPE
							ON RESERVE_TYPE.reserve_type_code = SETTLE_ITEM.reserve_type
							AND RESERVE_TYPE.region_source = SETTLE_ITEM.region_source
						LEFT JOIN AW_SRC.ebao.claim_t_clm_payment_type AS PAYMENT_TYPE
							ON PAYMENT_TYPE.payment_type_code = SETTLE_ITEM.payment_type
							AND PAYMENT_TYPE.region_source = SETTLE_ITEM.region_source
						LEFT JOIN AW_SRC.ebao.claim_t_clm_pol_insured AS INSURED
							ON INSURED.insured_id = SUBCLAIM.insured_id
							AND Insured.region_source = SUBCLAIM.region_source
						LEFT JOIN AW_SRC.ebao.claim_t_clm_policy AS POLICY
							ON POLICY.case_id = CLAIM.case_id
							AND policy.region_source = CLAIM.region_source
							AND POLICY.update_time = (SELECT MAX(X.update_time) FROM AW_SRC.ebao.claim_t_clm_policy as X WHERE X.case_id = POLICY.case_id)
						LEFT JOIN DM_DataStandard.eBao.ClaimMovementType AS Mvt 
						     ON mvt.eBaoMovementTypeName = TRIM(PAYMENT_TYPE.payment_type_name) 
							 AND mvt.region_source = PAYMENT_TYPE.region_source 
							 AND mvt.TRANSACTION_TYPE = 'SET'
						LEFT JOIN DM_DataStandard.eBao.ClaimMovementType AS resMvt 
						     ON resmvt.eBaoMovementTypeName = TRIM(RESERVE_TYPE.reserve_type_name) 
							 AND resmvt.region_source = RESERVE_TYPE.region_source 
							 AND resmvt.TRANSACTION_TYPE = 'RES'
						LEFT JOIN ETL.dbo.day AS d
							ON d.sql_date = CAST(COALESCE(SETTLE.approve_date, SETTLE.submit_date) AS DATE)
						LEFT JOIN ETL.dbo.day AS e
							ON e.sql_date = CAST(SETTLE_ITEM.insert_time AS DATE)
						LEFT JOIN AW_SRC.ebao.claim_t_pub_pay_mode AS PAYMODE 
						    ON PAYMODE.pay_mode_id = SETTLE_PAYEE.pay_mode
							AND PAYMODE.region_source = SETTLE_PAYEE.region_source
					WHERE claim.region_source IN (1,3) ---SG&AU ONLY
					AND CAST(CLAIM.product_code as VARCHAR(20)) <> '2020401'--EXCLUDE GENERIC PRODUCT (PRODUCT_TYPE_CODE = 'GNRC')
						  AND SUBCLAIM.status_code IS NOT NULL
						  AND UPPER(SUBCLAIM.status_code) NOT IN ( 'FNOL', 'REJECT','REJECTED' )
						  AND item.item_id IS NOT NULL
						  AND SETTLE.settlement_no IS NOT NULL
						  AND SETTLE_ITEM.reserve_type IS NOT NULL
						  AND SETTLE_ITEM.payment_type IS NOT NULL
						  AND SETTLE_ITEM.gst_recoverable <> '0.00'
						  AND 
						  (
							  SETTLE.approve_date >= @stagingdate
							  OR SETTLE.submit_date >= @stagingdate
							  OR SETTLE_ITEM.update_time >= @stagingdate
						  )
;


--'Do Premium Related Updates'
IF EXISTS (SELECT 1 FROM EDW_Staging.eBao.TdsClaims tc(NOLOCK) WHERE region_source  = '01'   AND reporting_currency_code_1 = 'SGD' AND tc.policy_source = 'Premium')
BEGIN
--Region SG - SECT SECT_DET and reporting_currency
UPDATE tc
SET  tc.DIRECT_SECT_CD = tc.DIRECT_PLCY_CD + '_' + CAST(tc.business_class AS VARCHAR(5)),
     tc.DIRECT_SECT_DTL_CD = tc.DIRECT_PLCY_CD + '_' +ISNULL(CAST(tc.business_class AS VARCHAR(5)), 0) + '_'+ ISNULL(CAST(t.prfcde AS VARCHAR(10)), 0),
	 tc.REINSDESIGNATIONCODE1 = NULLIF(t.rd1, ''),
	 tc.REINSDESIGNATIONCODE2 = NULLIF(t.rd2, ''),
	 tc.reporting_currency_code_1 ='SGD',
     tc.reporting_currency_rate_1 = CASE WHEN ORIG_CURR = 'SGD' THEN  1.00 ELSE IIF(ORIG_CURR = 'USD', 1, ex1.ExchangeRate) / ex.ExchangeRate END,
	 tc.Genius_TRANS_DT = SUBSTRING(tc.RPTNG_DT,1,7)
FROM
EDW_Staging.eBao.TdsClaims tc
LEFT JOIN (SELECT u.policy,u.rencnt,u.endcnt,u.class,u.riskgp,u.riskno,u.prfcde,u.rd1,u.rd2,ROW_NUMBER() OVER(PARTITION BY u.policy,u.rencnt,u.class,u.riskgp,u.riskno ORDER BY u.endcnt DESC) AS latest_endcnt  
            FROM AW_SRC.premium_singapore.uwm120 AS u
            WHERE ISNULL(u.deleted_flag ,0) = 0
			)t
			ON tc.DIRECT_PLCY_CD = t.policy+'_'+CAST(t.rencnt AS VARCHAR(3))
			AND tc.business_class = t.class
			AND tc.riskgp = t.riskgp
			AND TRY_CONVERT(INT, tc.riskno) = t.riskno
			AND t.latest_endcnt =1
 LEFT JOIN ETL.dbo.day d ON d.sql_date = CAST(tc.transaction_date AS DATE)
 CROSS APPLY AW_STG.dbo.get_transaction_date_edw2 (d.sql_date,'1900-01-01') gap
LEFT JOIN EDW_PREPROD.dbo.accounting_periods ap ON ap.accounting_period_key = gap.accounting_period_key
 LEFT JOIN EDW_PREPROD.dbo.LOOKUP_GENIUS_CURRENCYRATES ex ON ap.accounting_period_code = ex.JoinMonth
														   AND ex.CurrencyCode = 'SGD'
  LEFT JOIN EDW_PREPROD.dbo.LOOKUP_GENIUS_CURRENCYRATES ex1 ON ap.accounting_period_code = ex1.JoinMonth AND ex1.ISOCode= tc.ORIG_CURR COLLATE Latin1_General_CI_AI
  WHERE tc.region_source  = '01'
  AND tc.reporting_currency_code_1 = 'SGD'
  AND tc.policy_source = 'Premium';
  END
  ---Labuan Updates
IF EXISTS (SELECT 1 FROM EDW_Staging.eBao.TdsClaims tc(NOLOCK) WHERE region_source  = '01'   AND reporting_currency_code_1 = 'MYR' AND tc.policy_source = 'Premium')
BEGIN
UPDATE tc
SET  tc.DIRECT_SECT_CD = tc.DIRECT_PLCY_CD + '_' + CAST(tc.business_class AS VARCHAR(5)),
     tc.DIRECT_SECT_DTL_CD = tc.DIRECT_PLCY_CD + '_' +ISNULL(CAST(tc.business_class AS VARCHAR(5)), 0) + '_'+ ISNULL(CAST(t.prfcde AS VARCHAR(10)), 0),
	 tc.REINSDESIGNATIONCODE1 = NULLIF(t.rd1, ''),
	 tc.REINSDESIGNATIONCODE2 = NULLIF(t.rd2, ''),
	 tc.reporting_currency_code_1 ='USD',--Labuan Base currency is USD
     --tc.reporting_currency_rate_1 = CASE WHEN ORIG_CURR = 'SGD' THEN  1.00 ELSE IIF(ORIG_CURR = 'USD', 1, ex1.ExchangeRate) / ex.ExchangeRate END,
	 tc.Genius_TRANS_DT = SUBSTRING(tc.RPTNG_DT,1,7)
FROM
EDW_Staging.eBao.TdsClaims tc
LEFT JOIN (SELECT u.policy,u.rencnt,u.endcnt,u.class,u.riskgp,u.riskno,u.prfcde,u.rd1,u.rd2,ROW_NUMBER() OVER(PARTITION BY u.policy,u.rencnt,u.class,u.riskgp,u.riskno ORDER BY u.endcnt DESC) AS latest_endcnt  
            FROM AW_SRC.premium_labuan.uwm120 AS u
            WHERE ISNULL(u.deleted_flag ,0) = 0
			)t
			ON tc.DIRECT_PLCY_CD = t.policy+'_'+CAST(t.rencnt AS VARCHAR(3))
			AND tc.business_class = t.class
			AND tc.riskgp = t.riskgp
			AND TRY_CONVERT(INT, tc.riskno) = t.riskno
			AND t.latest_endcnt =1
 LEFT JOIN ETL.dbo.day d ON d.sql_date = CAST(tc.transaction_date AS DATE)
 CROSS APPLY AW_STG.dbo.get_transaction_date_edw2 (d.sql_date,'1900-01-01') gap
LEFT JOIN EDW_PREPROD.dbo.accounting_periods ap ON ap.accounting_period_key = gap.accounting_period_key
  WHERE tc.region_source  = '01'
  AND tc.reporting_currency_code_1 = 'MYR'
  AND tc.loaded_by_sub_query IN (1,2)
  AND tc.policy_source = 'Premium';

 END
 --HK
IF EXISTS (SELECT 1 FROM EDW_Staging.eBao.TdsClaims tc(NOLOCK) WHERE region_source  = '02' AND tc.policy_source = 'Premium')
BEGIN
UPDATE tc
SET  tc.DIRECT_SECT_CD = tc.DIRECT_PLCY_CD + '_' + CAST(tc.business_class AS VARCHAR(5)),
     tc.DIRECT_SECT_DTL_CD = tc.DIRECT_PLCY_CD + '_' +ISNULL(CAST(tc.business_class AS VARCHAR(5)), 0) + '_'+ ISNULL(CAST(t.anlyc1 AS VARCHAR(10)), 0),
	 tc.REINSDESIGNATIONCODE1 = NULLIF(t.rd1, ''),
	 tc.REINSDESIGNATIONCODE2 = NULLIF(t.rd2, ''),
	 tc.reporting_currency_code_1 ='HKD',
     tc.reporting_currency_rate_1 = CASE WHEN ORIG_CURR = 'HKD' THEN  1.00 ELSE IIF(ORIG_CURR = 'USD', 1, ex1.ExchangeRate) / ex.ExchangeRate END,
	 tc.Genius_TRANS_DT = SUBSTRING(tc.RPTNG_DT,1,7)
FROM
EDW_Staging.eBao.TdsClaims tc
LEFT JOIN (SELECT u.policy,u.rencnt,u.endcnt,u.class,u.riskgp,u.riskno,lob.anlyc1,u.rd1,u.rd2,ROW_NUMBER() OVER(PARTITION BY u.policy,u.rencnt,u.class,u.riskgp,u.riskno ORDER BY u.endcnt DESC) AS latest_endcnt  
            FROM AW_SRC.premium_hongkong.uwm120_delta AS u
			LEFT JOIN AW_SRC.Premium_hongkong.xmm016 AS lob ON lob.class = u.class 
            WHERE u.archived = 0
			)t
			ON tc.DIRECT_PLCY_CD = t.policy+'_'+CAST(t.rencnt AS VARCHAR(3))
			AND tc.business_class = t.class
			AND tc.riskgp = t.riskgp
			AND TRY_CONVERT(INT, tc.riskno)  = t.riskno
			AND t.latest_endcnt =1
 LEFT JOIN ETL.dbo.day d ON d.sql_date = CAST(tc.transaction_date AS DATE)
 CROSS APPLY AW_STG.dbo.get_transaction_date_edw2 (d.sql_date,'1900-01-01') gap
LEFT JOIN EDW_PREPROD.dbo.accounting_periods ap ON ap.accounting_period_key = gap.accounting_period_key
 LEFT JOIN EDW_PREPROD.dbo.LOOKUP_GENIUS_CURRENCYRATES ex ON ap.accounting_period_code = ex.JoinMonth
														   AND ex.CurrencyCode = 'HKD'
  LEFT JOIN EDW_PREPROD.dbo.LOOKUP_GENIUS_CURRENCYRATES ex1 ON ap.accounting_period_code = ex1.JoinMonth AND ex1.ISOCode= tc.ORIG_CURR COLLATE Latin1_General_CI_AI
  WHERE tc.region_source  = '02'
  AND tc.policy_source = 'Premium';

 END
IF EXISTS (SELECT 1 FROM EDW_Staging.eBao.TdsClaims tc(NOLOCK) WHERE region_source  = '03' AND tc.policy_source = 'Premium')
BEGIN
--Region AU - SECT SECT_DET and reporting_currency
UPDATE tc
SET  tc.DIRECT_SECT_CD = tc.DIRECT_PLCY_CD + '_' + CAST(tc.business_class AS VARCHAR(5)),
     tc.DIRECT_SECT_DTL_CD = tc.DIRECT_PLCY_CD + '_' +ISNULL(CAST(tc.business_class AS VARCHAR(5)), 0) + '_'+ ISNULL(CAST(t.prfcde AS VARCHAR(10)), 0),
	 tc.REINSDESIGNATIONCODE1 = NULLIF(t.rd1, ''),
	 tc.REINSDESIGNATIONCODE2 = NULLIF(t.rd2, ''),
	 tc.reporting_currency_code_1 ='AUD',
     tc.reporting_currency_rate_1 = CASE WHEN ORIG_CURR = 'AUD' THEN  1.00 ELSE IIF(ORIG_CURR = 'USD', 1, ex1.ExchangeRate) / ex.ExchangeRate END,
	 tc.Genius_TRANS_DT = SUBSTRING(tc.RPTNG_DT,1,7)
FROM
EDW_Staging.eBao.TdsClaims tc
LEFT JOIN (SELECT u.policy,u.rencnt,u.endcnt,u.class,u.riskgp,u.riskno,u.prfcde,u.rd1,u.rd2,ROW_NUMBER() OVER(PARTITION BY u.policy,u.rencnt,u.class,u.riskgp,u.riskno ORDER BY u.endcnt DESC) AS latest_endcnt  
            FROM AW_SRC.[premium_australia].uwm120 AS u
			)t
			ON tc.DIRECT_PLCY_CD = t.policy+'_'+CAST(t.rencnt AS VARCHAR(3))
			AND tc.business_class = t.class
			AND tc.riskgp = t.riskgp
			AND TRY_CONVERT(INT, tc.riskno) = t.riskno
			AND t.latest_endcnt =1
 LEFT JOIN ETL.dbo.day d ON d.sql_date = CAST(tc.transaction_date AS DATE)
 CROSS APPLY AW_STG.dbo.get_transaction_date_edw2 (d.sql_date,'1900-01-01') gap
LEFT JOIN EDW_PREPROD.dbo.accounting_periods ap ON ap.accounting_period_key = gap.accounting_period_key
 LEFT JOIN EDW_PREPROD.dbo.LOOKUP_GENIUS_CURRENCYRATES ex ON ap.accounting_period_code = ex.JoinMonth
														   AND ex.CurrencyCode = 'AUD'
  LEFT JOIN EDW_PREPROD.dbo.LOOKUP_GENIUS_CURRENCYRATES ex1 ON ap.accounting_period_code = ex1.JoinMonth AND ex1.ISOCode= tc.ORIG_CURR COLLATE Latin1_General_CI_AI
  WHERE tc.region_source  = '03'
  AND tc.policy_source = 'Premium';

 END
--'GENIUS Related Updates'
IF EXISTS (SELECT 1 FROM EDW_Staging.eBao.TdsClaims tc(NOLOCK) WHERE tc.policy_source = 'GENIUS')
BEGIN
UPDATE tc
SET  tc.DIRECT_PLCY_CD = GT.policycode,
     tc.DIRECT_SECT_CD = GT.sectioncode,
     tc.DIRECT_SECT_DTL_CD = GT.SectionDetailCode,
	 tc.REINSDESIGNATIONCODE1 = NULLIF(GT.[E/D_Reference_1], ''),
	 tc.REINSDESIGNATIONCODE2 = NULLIF(GT.[E/D_Reference_2], ''),
	 tc.reporting_currency_code_1 = CASE WHEN tc.region_source = 01 THEN 'SGD' WHEN tc.region_source = 02 THEN 'HKD' WHEN tc.region_source = 03 THEN 'AUD' END, 
     tc.reporting_currency_rate_1 = CASE WHEN ORIG_CURR = 'SGD' AND tc.region_source = 01 THEN 1.00 
	                                     WHEN ORIG_CURR = 'HKD' AND tc.region_source = 02 THEN 1.00 
										 WHEN ORIG_CURR = 'AUD' AND tc.region_source = 03 THEN 1.00 
	                                     ELSE IIF(ORIG_CURR = 'USD', 1, ex1.ExchangeRate) / ex.ExchangeRate END,
	 tc.Genius_TRANS_DT = SUBSTRING(tc.RPTNG_DT,1,7)
FROM
EDW_Staging.eBao.TdsClaims tc
LEFT JOIN (  SELECT 
				LTRIM(RTRIM(zuma.MAMANU)) + LTRIM(RTRIM(zuma.MAMASE)) policycode,
				RTRIM(CASE WHEN sec.SKSXCD <> '*BK' THEN sec.SKMANU + sec.SKMASE + sec.SKRKRS+ sec.SKSXCD
									ELSE sec.SKMANU + sec.SKMASE + sec.SKRKRS
								END) AS sectioncode,
				RTRIM(CASE WHEN sec.SKSXCD <> '*BK' THEN secd.SFMANU + secd.SFMASE + secd.SFRKRS + sec.SKSXCD + secd.SFSDSQ
					ELSE secd.SFMANU + secd.SFMASE + secd.SFRKRS + secd.SFSDSQ END) AS SectionDetailCode,
				zuma.MAMABN AS  [Branch Name Code], 
				zuma.MAPORF AS [Master Reference],
				zuma.MAMAPC AS [Master Product Code],
				sec.SKRKRS AS [Section Sequence],
				sec.SKSEPD AS [Section Product Code],
				secd.SFPRCO AS [Section Deatil Product Code],
				secd.SFSDSQ AS [Section Detail Sequence],
				secd.SFSFTL AS [Section Detail Title],
				ext.MYEDR1 AS [E/D_Reference_1],  
				ext.MYEDR2 AS [E/D_Reference_2],
				secd.SFC2CD AS LOB,
				ROW_NUMBER() OVER(PARTITION BY zuma.MAMANU,zuma.MAMASE, secd.SFC2CD,secd.SFSDSQ ORDER BY sec.SKRKRS DESC,cov.COCVSQ ASC ) AS rn
			FROM 
			SRC_GENIUS_DB.dbo.ZUMADF00_Master AS zuma
			LEFT OUTER JOIN src_genius_db.dbo.ZUSKDF00_Section AS sec 
				ON zuma.MAMANU = sec.SKMANU 
				AND zuma.MAMASE = sec.SKMASE

			LEFT OUTER JOIN src_genius_db.dbo.ZUSFDF00_SectionDetail AS secd
				ON sec.SKMANU = secd.SFMANU AND sec.SKMASE = secd.SFMASE AND sec.SKRKRS = secd.SFRKRS

			LEFT OUTER JOIN src_genius_db.dbo.ZUCODF00_Coverage AS cov
				ON secd.SFMANU = cov.COMANU 
				AND secd.SFMASE = cov.COMASE 
				AND secd.SFRKRS = cov.CORKRS 
				AND secd.SFSDSQ = cov.COSDSQ
				AND COCTCO = 'PREM'  --PREM Coverage
			LEFT JOIN SRC_GENIUS_DB.dbo.ZUM0DF00 AS ced --"Extension Detail
					  ON cov.COMANU = ced.M0MANU
						AND cov.COMASE = ced.M0MASE
						AND cov.CORKRS = ced.M0RKRS
						AND cov.COSDSQ = ced.M0SDSQ
						AND cov.COCVSQ = ced.M0CVSQ
			LEFT JOIN SRC_GENIUS_DB.dbo.ZUMYDF00 AS ext ON ced.M0EDSG = ext.MYEDSG --E/D Surrogate
			AND MYEDDC = 'PRMDTL'-- .. Extension Detail File PRMDTL
			WHERE 
			TRIM(zuma.MAMABN) IN ('SINGAST','SNGLYD','SNGPOR','HNGKNG','HNGKAST','LABUAN','BRISBANE','AUSTRAL','LLYSING','MELBOURN') 
			--AND COCVSQ IS NOT NULL

				)AS GT ON tc.DIRECT_PLCY_CD = Gt.[Master Reference] 
				  AND tc.business_class = GT.LOB
				  AND TRY_CAST(tc.riskgp AS INT) = GT.[Section Detail Sequence]
				  AND GT.rn= 1
LEFT JOIN ETL.dbo.day d ON d.sql_date = CAST(tc.transaction_date AS DATE)
CROSS APPLY AW_STG.dbo.get_transaction_date_edw2 (d.sql_date,'1900-01-01') gap
LEFT JOIN EDW_PREPROD.dbo.accounting_periods ap ON ap.accounting_period_key = gap.accounting_period_key
LEFT JOIN EDW_PREPROD.dbo.LOOKUP_GENIUS_CURRENCYRATES ex ON ap.accounting_period_code = ex.JoinMonth
												   AND ex.CurrencyCode = CASE WHEN tc.region_source = 01 THEN 'SGD' WHEN tc.region_source = 02 THEN 'HKD' WHEN tc.region_source = 03 THEN 'AUD' END
 LEFT JOIN EDW_PREPROD.dbo.LOOKUP_GENIUS_CURRENCYRATES ex1 ON ap.accounting_period_code = ex1.JoinMonth AND ex1.ISOCode= tc.ORIG_CURR COLLATE Latin1_General_CI_AI
  WHERE tc.policy_source = 'GENIUS'  ;
  END
 --reporting_dt (acct period dt) is set for early close. if we process a trx in early close, it should go to next period

UPDATE c
SET c.RPTNG_DT=rpt.kalido_join_date, c.Genius_TRANS_DT=ap.kalido_join_date
FROM EDW_Staging.eBao.TdsClaims  c
		CROSS APPLY AW_STG.dbo.get_transaction_date_edw2(c.transaction_date, '1900-01-01') f --reporting date or transaction date
		LEFT JOIN EDW_PREPROD.dbo.accounting_periods ap ON ap.accounting_period_key=f.accounting_period_key
		LEFT JOIN ETL.dbo.day rpt ON rpt.sql_date=f.new_transaction_date
WHERE c.source_key= @source_key;

--SD-324642
UPDATE tc SET tc.CLM_USR_CD = cu.clm_usr_cd
FROM EDW_Staging.ebao.TdsClaims tc
LEFT JOIN 		EDW_PREPROD.whsusr.RS_DIRECT_CLAIM	AS RSC
ON RSC.TRANSACTION_REFERENCE = tc.CLM_TRN_HDR_CD COLLATE DATABASE_DEFAULT 
LEFT JOIN EDW_PREPROD.cognos.att_clm_usr cu ON cu.old_be_id = RSC.CLM_USR_OID AND cu.end_date = '9999-12-31'
WHERE RSC.source_key = @source_key
AND ISNULL(RSC.is_procede,0) = 0
AND OUTSTANDING_PAYMENT_OID = '508671'
AND tc.TRANSACTION_TYPE = 'RES'
AND tc.region_source = 1 --sg
--AND tc.business_class = 'WWC'
AND RSC.accounting_period_date >= (SELECT  current_partition_date FROM    EDW_PREPROD.dbo.partition_manager WHERE   table_name = 'ALL')
AND  tc.CLM_USR_CD <>cu.clm_usr_cd
AND tc.policy_source = 'PREMIUM';

--SD-324642
UPDATE tc SET tc.CLM_USR_CD = cu.clm_usr_cd
FROM EDW_Staging.ebao.TdsClaims tc
LEFT JOIN 		EDW_PREPROD.whsusr.RS_DIRECT_CLAIM	AS RSC
ON RSC.TRANSACTION_REFERENCE = tc.CLM_TRN_HDR_CD COLLATE DATABASE_DEFAULT 
LEFT JOIN "EDW_PREPROD"."dbo"."MAP_CLAIM_USER_EDW" AS cu ON cu.BE_ID = RSC.CLM_USR_OID AND cu.end_date = '9999-12-31'
WHERE RSC.source_key = @source_key
AND ISNULL(RSC.is_procede,0) = 0
--AND OUTSTANDING_PAYMENT_OID = '508671'
--AND tc.TRANSACTION_TYPE = 'RES'
AND tc.region_source = 1 --sg
--AND tc.business_class = 'WWC'
AND RSC.accounting_period_date  >= (SELECT  current_partition_date FROM    EDW_PREPROD.dbo.partition_manager WHERE   table_name = 'ALL')
AND  tc.CLM_USR_CD <>cu.clm_usr_cd COLLATE DATABASE_DEFAULT
AND  tc.policy_source = 'PREMIUM';

UPDATE EDW_Staging.eBao.TdsClaims
    SET hash_byte_audit_number = CAST(HASHBYTES(
                                                   'MD5',
                                                   CONCAT(
                                                             CLM_TRN_HDR_CD,
                                                             SEC_CD,
                                                             TRANS_AMT,
                                                             MVMT_AMT,
                                                             ENTRY_DT, --POSTNG_DT
                                                             PAYEE_CD,
                                                             CLM_USR_CD,
                                                             RI_PLCY_CD,
                                                             PARTICIPANT_CD
                                                         )
                                               ) AS VARCHAR(32)),
        concatenated_audit_string = CONCAT(
                                              CLM_TRN_HDR_CD,
                                              '_',
                                              SEC_CD,
                                              '_',
                                              TRANS_AMT,
                                              '_',
                                              MVMT_AMT,
                                              '_',
                                              ENTRY_DT, --POSTNG_DT
                                              '_',
                                              PAYEE_CD,
                                              '_',
                                              CLM_USR_CD,
                                              '_',
                                              RI_PLCY_CD,
                                              '_',
                                              PARTICIPANT_CD
                                          )
    WHERE source_key = @source_key;

	

    /*Gather info for etl_controller*/

    SET @vn_last_processed_event_id = SCOPE_IDENTITY();
    SET @vdt_process_end_datetime = CURRENT_TIMESTAMP;
    SELECT @vn_max_event_id = ISNULL(@vn_last_processed_event_id, @vn_max_event_id);

    SELECT @vdt_data_datetime = (SELECT sql_date FROM ETL.dbo.day WHERE today = 1);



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

