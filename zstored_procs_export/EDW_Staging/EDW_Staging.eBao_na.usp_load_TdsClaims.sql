-- Database: EDW_Staging
-- Schema: eBao_na
-- Procedure: usp_load_TdsClaims


CREATE PROCEDURE [eBao_na].[usp_load_TdsClaims]
AS
/*************************************************************************************************
**		Date:		    Author:					Description:
**		----------	------------	---------------------------------------
**      08/2024     Sonal Pathak    New
**      11/2025     Maheswaran Palanisamy    CSD-824 Add TransactionType ebaoNA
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
     WHERE source_name = 'EBAO NA';

	DECLARE @DaysToStage INT,@stagingdate DATETIME
	SELECT @DaysToStage=control_value_int FROM EDW_PREPROD.edw2.build_control WHERE  control_name='edw2_eBao_na_days_to_stage'
	SELECT @stagingdate=DATEADD(dd, DATEDIFF(dd, 0, DATEADD(DAY,-@DaysToStage,GETDATE())), 0)
	

	drop table if exists #tempDarwinTran;

	/*
		Each aw_policy_id matches to the subid in dragon. We need to lookup the FINPROD and associated fields from the Darwin transactions under the same subid and productcode combination
	*/
	;with cte_dragon AS
	(
	select POLICY_SUBID, PRODUCTCODE, max(FINANCIAL_PRODUCT_GRP) as FINANCIAL_PRODUCT_GRP, max(RESERVEGROUP) as RESERVEGROUP, 
		max(CARRIER_ABBREV) as CARRIER_ABBREV, max(ASLOB) as ASLOB
	FROM [SRC_DRW_DB].[dbo].[V_EDW_TRANSACTIONS_ALL]
	group by POLICY_SUBID, PRODUCTCODE
	)
	select DISTINCT PRODUCT.product_type_code, policy.aw_policy_id, drg.FINANCIAL_PRODUCT_GRP, drg.RESERVEGROUP, 
		drg.CARRIER_ABBREV, drg.ASLOB
	into #tempDarwinTran
	FROM AW_SRC.eBao_na.claim_t_clm_case AS CLAIM
	LEFT JOIN AW_SRC.eBao_na.claim_t_clm_object AS SUBCLAIM
		ON SUBCLAIM.case_id = CLAIM.case_id
		AND SUBCLAIM.region_source = CLAIM.region_source
	LEFT JOIN AW_SRC.eBao_na.claim_t_clm_policy AS POLICY
		ON POLICY.case_id = CLAIM.case_id
		AND policy.region_source = CLAIM.region_source
	LEFT JOIN AW_SRC.eBao_na.claim_T_CLM_PRODUCT AS PRODUCT
		ON PRODUCT.PRODUCT_CODE = CLAIM.PRODUCT_CODE AND product.region_source = claim.region_source
	INNER JOIN cte_dragon AS drg
	ON drg.POLICY_SUBID = policy.aw_policy_id and drg.PRODUCTCODE = PRODUCT.product_type_code
	where policy.aw_policy_id is not null

	-- Transaction insured code update
	UPDATE TDS
	SET CARRIER_ABBREV='NUIC'
	FROM  #tempDarwinTran TDS
	WHERE CARRIER_ABBREV='AWNAC'
	  
	UPDATE TDS
	SET CARRIER_ABBREV='DSI'
	FROM  #tempDarwinTran TDS
	WHERE CARRIER_ABBREV='AWSLIC'

	UPDATE TDS
	SET CARRIER_ABBREV='DNA'
	FROM  #tempDarwinTran TDS
	WHERE CARRIER_ABBREV='AWSIC'

	TRUNCATE TABLE EDW_Staging.eBao_na.TdsClaims;

    BEGIN TRANSACTION;


  --Insert the Payments & Reserve movements--

    INSERT INTO EDW_Staging.eBao_na.TdsClaims (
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
							PAYMENTDELIVERYTYPE,
							MEDICAL_1099,
							ATTORNEY_1099,
							CLAIMANT_OTHER_INCOME_1099,
							FINPRODGROUP,
							RESERVEGROUP,
							COVERAGE,
							TRANSACTION_INS_CD,
							INVOICE_NUMBER,
							PAYMENT_COMMENT,
							ROUTING_NUMBER,
							ACCOUNT_NUMBER,
							TRANSACTIONTYPE
							)
   
    --------------------------Payments----------------------------------------------------------------
    SELECT	DISTINCT 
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
					   cast(case when POLICY.aw_policy_id like 'DCLM-%' then POLICY.aw_policy_id else 'D'+ cast(POLICY.aw_policy_id as varchar(10)) end as varchar(20)) as [DIRECT_PLCY_CD],
					  case when POLICY.aw_policy_id like 'DCLM-%' then cast('DS'+ substring(POLICY.aw_policy_id,2,17) as varchar(20)) else 
													 case when (PRODUCT_LINE.product_line_name = 'Property' or PRODUCT_TYPE.product_type_desc in ('All Risk','DIC','Casualty Automobile') or TRIM(RESERVE_TYPE.reserve_type_name) LIKE '%-CAN') 
														AND [ADDRESS].[state] is not null THEN cast('DS'+ cast(POLICY.aw_policy_id as varchar(10)) + [ADDRESS].[state] as varchar(20)) ELSE 
													 cast('DS'+ cast(POLICY.aw_policy_id as varchar(10)) + ISNULL(INSURED.[state], '') as varchar(20)) end end as [DIRECT_SECT_CD],
					  case when POLICY.aw_policy_id like 'DCLM-%' then cast('DSD'+ substring(POLICY.aw_policy_id,2,17) as varchar(20)) else 
													 case when (PRODUCT_LINE.product_line_name = 'Property' or PRODUCT_TYPE.product_type_desc in ('All Risk','DIC','Casualty Automobile') or TRIM(RESERVE_TYPE.reserve_type_name) LIKE '%-CAN') AND [ADDRESS].[state] is not null THEN cast('DSD'+ cast(POLICY.aw_policy_id as varchar(10)) + [ADDRESS].[state] as varchar(20)) ELSE 
													 cast('DSD'+ cast(POLICY.aw_policy_id as varchar(10)) + ISNULL(INSURED.[state], '') as varchar(20)) end end as [DIRECT_SECT_DTL_CD],
					  case when POLICY.aw_policy_id like 'DCLM-%' then cast('DC'+ substring(POLICY.aw_policy_id,2,17) + '2' as varchar(20)) else 
													 case when (PRODUCT_LINE.product_line_name = 'Property' or PRODUCT_TYPE.product_type_desc in ('All Risk','DIC','Casualty Automobile') or TRIM(RESERVE_TYPE.reserve_type_name) LIKE '%-CAN') AND [ADDRESS].[state] is not null THEN cast('DC'+ cast(POLICY.aw_policy_id as varchar(10)) + [ADDRESS].[state] + '2' as varchar(20)) ELSE 
													 cast('DC'+ cast(POLICY.aw_policy_id as varchar(10)) + ISNULL(INSURED.[state], '') + '2' as varchar(20)) end end as [DIRECT_COV_CD],
					   '-9999' AS RI_PLCY_CD,
					   '-9999' AS RI_SECT_CD,
					   IIF(POLICY.direct_or_assumed_indicator ='A','1','-9999') AS RI_ATTACH_SEQ,
					   SETTLE_ITEM.settle_currency AS ORIG_CURR,
					   '1' AS OUTSNG_PAYMNT,
					   '-9999' AS OUTSNG_TYP,
					   '-9999' AS FGU_AMT,
						COALESCE(resmvt.EDWMovementTypeCode, mvt.EDWMovementTypeCode,'-9999') AS CLM_MVMT_TYP2,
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
					   CAST(SETTLE_PAYEE.settle_payee_id AS VARCHAR(30))+'_'+FORMAT(SETTLE_PAYEE.region_source,'00','en-US')  AS PAYEE_CD,
					   ISNULL(CAST(SUBCLAIM.insert_by AS VARCHAR(20))+'_'+FORMAT(SUBCLAIM.region_Source,'00'),'-9999') AS CLM_USR_CD, --addressing in Day 2
					   0 AS AMT_RETAINED_FLAG,
					   LEFT(ISNULL(d.kalido_join_date, e.kalido_join_date), 7) Genius_TRANS_DT,
					   ISNULL(CAST(ISNULL(SETTLE.approver, SETTLE.update_by) AS VARCHAR(20))+'_'+FORMAT(settle.region_Source,'00'),'-9999') AS CLM_PMT_AUTH,
					   CAST(COALESCE(SETTLE.approve_date, SETTLE.submit_date) AS DATE) AS CLM_PMT_AUTH_DATE,
					   CAST(COALESCE(SETTLE.approve_date, SETTLE.submit_date) AS TIME) CLM_PMT_AUTH_TIME,
					   ISNULL(DarwinTran.ASLOB, '0') AS CLM_TXN_ASLOB,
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
					   'USD' AS reporting_currency_code_1,
					   NULL AS reporting_currency_code_2,
					   1.0 AS reporting_currency_rate_1,
					   NULL AS reporting_currency_rate_2,
					   SETTLE_PAYEE.SETTLE_CURRENCY, 
					   'DRAGON' AS policy_source,
					   'SET' AS transaction_type,
					   LEFT(PAYMODE.pay_mode_code, 25) AS PAYMENTMETHOD,
				       UPPER(CASE SETTLE_PAYEE.delivery_type WHEN '1' THEN 'Mail'
					        WHEN '2' THEN 'Express Mail'
					        WHEN '3' THEN 'Return to Examiner'
					        WHEN '4' THEN 'Wire'
					        WHEN '5' THEN 'Fedwire'
					        WHEN '6' THEN 'ACH'
					        WHEN '7' THEN 'SWIFT'
					        WHEN '8' THEN 'Rush Wire'
							ELSE SETTLE_PAYEE.delivery_type 
                       END) AS PAYMENTDELIVERYTYPE,
					   CASE WHEN SETTLE_PAYEE.reportable_type_1099 LIKE '%Medi%' AND SETTLE_PAYEE.is_reportable_1099 = 'Y' THEN 1 ELSE 0 END AS MEDICAL_1099,
					   CASE WHEN SETTLE_PAYEE.reportable_type_1099 LIKE '%Atty%' AND SETTLE_PAYEE.is_reportable_1099 = 'Y' THEN 1 ELSE 0 END AS ATTORNEY_1099,
					   CASE WHEN SETTLE_PAYEE.reportable_type_1099 LIKE '%Othe%' AND SETTLE_PAYEE.is_reportable_1099 = 'Y' THEN 1 ELSE 0 END AS CLAIMANT_OTHER_INCOME_1099,
					   DarwinTran.FINANCIAL_PRODUCT_GRP,
					   DarwinTran.RESERVEGROUP,
					   LEFT(ITEM.coverage_name, 50) COVERAGE,
					   DarwinTran.CARRIER_ABBREV AS TRANSACTION_INS_CD,
					   SETTLE_PAYEE.invoice_number AS INVOICE_NUMBER,
						LEFT(SETTLE_PAYEE.check_comment, 4000) AS PAYMENT_COMMENT,
						CONVERT(VARCHAR(9), SETTLE_PAYEE.routing_number) AS ROUTING_NUMBER,
						LEFT(SETTLE_PAYEE.account_no, 20) AS ACCOUNT_NUMBER,
						CAST(PAYMENT_TYPE.payment_type_name as varchar(50)) as TRANSACTIONTYPE

					FROM AW_SRC.eBao_na.claim_t_clm_case AS CLAIM
						LEFT JOIN AW_SRC.eBao_na.claim_t_clm_object AS SUBCLAIM
							ON SUBCLAIM.case_id = CLAIM.case_id
							AND SUBCLAIM.region_source = CLAIM.region_source
						LEFT JOIN AW_SRC.eBao_na.claim_t_clm_item AS ITEM
							ON SUBCLAIM.object_id = ITEM.object_id
							AND SUBCLAIM.region_source = ITEM.region_source
						LEFT JOIN AW_SRC.eBao_na.claim_t_clm_settle AS SETTLE
							ON SETTLE.case_id = CLAIM.case_id
							AND SETTLE.region_source = CLAIM.region_source
						LEFT JOIN AW_SRC.eBao_na.claim_t_clm_settle_payee AS SETTLE_PAYEE
							ON SETTLE_PAYEE.settle_id = SETTLE.settle_id
							AND SETTLE_PAYEE.region_source = SETTLE.region_source
						LEFT JOIN AW_SRC.eBao_na.claim_t_clm_settle_item AS SETTLE_ITEM
							ON SETTLE_ITEM.settle_payee_id = SETTLE_PAYEE.settle_payee_id
							   AND ITEM.item_id = SETTLE_ITEM.item_id
							   AND ITEM.region_source = SETTLE_ITEM.region_source
						LEFT JOIN AW_SRC.eBao_na.claim_t_clm_reserve_type AS RESERVE_TYPE
							ON RESERVE_TYPE.reserve_type_code = SETTLE_ITEM.reserve_type
							AND RESERVE_TYPE.region_source = SETTLE_ITEM.region_source
						LEFT JOIN AW_SRC.eBao_na.claim_t_clm_payment_type AS PAYMENT_TYPE
							ON PAYMENT_TYPE.payment_type_code = SETTLE_ITEM.payment_type
							AND PAYMENT_TYPE.region_source = SETTLE_ITEM.region_source
						LEFT JOIN AW_SRC.eBao_na.claim_t_clm_pol_insured AS INSURED
							ON INSURED.insured_id = SUBCLAIM.insured_id
							AND Insured.region_source = SUBCLAIM.region_source
						LEFT JOIN AW_SRC.eBao_na.claim_t_clm_policy AS POLICY
							ON POLICY.case_id = CLAIM.case_id
							AND policy.region_source = CLAIM.region_source
						LEFT JOIN DM_DataStandard.eBao_na.ClaimMovementType AS Mvt 
						     ON mvt.eBaoMovementTypeName = TRIM(PAYMENT_TYPE.payment_type_name) 
							 AND mvt.region_source = PAYMENT_TYPE.region_source 
							 AND mvt.TRANSACTION_TYPE = 'SET'
						LEFT JOIN DM_DataStandard.eBao_na.ClaimMovementType AS resMvt 
						     ON resmvt.eBaoMovementTypeName = TRIM(RESERVE_TYPE.reserve_type_name) 
							 AND resmvt.region_source = RESERVE_TYPE.region_source 
							 AND resmvt.TRANSACTION_TYPE = 'RES'
						LEFT JOIN ETL.dbo.day AS d
							ON d.sql_date = CAST(COALESCE(SETTLE.approve_date, SETTLE.submit_date) AS DATE)
						LEFT JOIN ETL.dbo.day AS e
							ON e.sql_date = CAST(SETTLE_ITEM.insert_time AS DATE)
						LEFT JOIN AW_SRC.eBao_na.claim_t_pub_pay_mode AS PAYMODE 
						    ON PAYMODE.pay_mode_id = try_convert(numeric(10, 0), SETTLE_PAYEE.pay_mode)
							AND PAYMODE.region_source = SETTLE_PAYEE.region_source
						LEFT JOIN AW_SRC.eBao_na.claim_T_CLM_PRODUCT AS PRODUCT
							ON PRODUCT.PRODUCT_CODE = CLAIM.PRODUCT_CODE AND product.region_source = claim.region_source
						LEFT JOIN AW_SRC.eBao_na.claim_t_clm_product_type AS PRODUCT_TYPE
							ON PRODUCT.product_type_code = PRODUCT_TYPE.product_type_code AND product.region_source = PRODUCT_TYPE.region_source
						LEFT JOIN AW_SRC.eBao_na.claim_t_clm_product_line AS PRODUCT_LINE
							ON PRODUCT_LINE.product_line_code = PRODUCT_TYPE.product_line_code AND PRODUCT_LINE.region_source = PRODUCT_TYPE.region_source
						LEFT JOIN AW_SRC.ebao_na.claim_t_int_address AS ADDRESS_LOOKUP 
							ON ADDRESS_LOOKUP.SOURCE_ID = SUBCLAIM.CASE_ID AND ADDRESS_LOOKUP.region_source = SUBCLAIM.region_source
						LEFT JOIN AW_SRC.ebao_na.address_t_pub_address AS ADDRESS 
							ON ADDRESS.ADDRESS_ID = ADDRESS_LOOKUP.T_ADDRESS_ID AND ADDRESS.region_source = ADDRESS_LOOKUP.region_source
						LEFT JOIN #tempDarwinTran AS DarwinTran
						on POLICY.aw_policy_id = DarwinTran.aw_policy_id 
							and PRODUCT.product_type_code = DarwinTran.product_type_code 
					WHERE SUBCLAIM.status_code IS NOT NULL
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
		SELECT DISTINCT FORMAT(CLAIM.region_Source,'00') AS region_source,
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
					   cast(case when POLICY.aw_policy_id like 'DCLM-%' then POLICY.aw_policy_id else 'D'+ cast(POLICY.aw_policy_id as varchar(10)) end as varchar(20)) as [DIRECT_PLCY_CD],
					  case when POLICY.aw_policy_id like 'DCLM-%' then cast('DS'+ substring(POLICY.aw_policy_id,2,17) as varchar(20)) else 
													 case when (PRODUCT_LINE.product_line_name = 'Property' or PRODUCT_TYPE.product_type_desc in ('All Risk','DIC','Casualty Automobile')) 
														AND [ADDRESS].[state] is not null THEN cast('DS'+ cast(POLICY.aw_policy_id as varchar(10)) + [ADDRESS].[state] as varchar(20)) ELSE 
													 cast('DS'+ cast(POLICY.aw_policy_id as varchar(10)) + ISNULL(INSURED.[state], '') as varchar(20)) end end as [DIRECT_SECT_CD],
					  case when POLICY.aw_policy_id like 'DCLM-%' then cast('DSD'+ substring(POLICY.aw_policy_id,2,17) as varchar(20)) else 
													 case when (PRODUCT_LINE.product_line_name = 'Property' or PRODUCT_TYPE.product_type_desc in ('All Risk','DIC','Casualty Automobile')) AND [ADDRESS].[state] is not null THEN cast('DSD'+ cast(POLICY.aw_policy_id as varchar(10)) + [ADDRESS].[state] as varchar(20)) ELSE 
													 cast('DSD'+ cast(POLICY.aw_policy_id as varchar(10)) + ISNULL(INSURED.[state], '') as varchar(20)) end end as [DIRECT_SECT_DTL_CD],
					  case when POLICY.aw_policy_id like 'DCLM-%' then cast('DC'+ substring(POLICY.aw_policy_id,2,17) + '2' as varchar(20)) else 
													 case when (PRODUCT_LINE.product_line_name = 'Property' or PRODUCT_TYPE.product_type_desc in ('All Risk','DIC','Casualty Automobile')) AND [ADDRESS].[state] is not null THEN cast('DC'+ cast(POLICY.aw_policy_id as varchar(10)) + [ADDRESS].[state] + '2' as varchar(20)) ELSE 
													 cast('DC'+ cast(POLICY.aw_policy_id as varchar(10)) + ISNULL(INSURED.[state], '') + '2' as varchar(20)) end end as [DIRECT_COV_CD],
				   '-9999' AS RI_PLCY_CD,
				   '-9999' AS RI_SECT_CD,
				   IIF(POLICY.direct_or_assumed_indicator ='A','1','-9999') AS RI_ATTACH_SEQ,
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
				   ISNULL(CAST(SUBCLAIM.insert_by AS VARCHAR(20))+'_'+FORMAT(SUBCLAIM.region_Source,'00'),'-9999') AS CLM_USR_CD, --addressing in Day 2
				   0 AS AMT_RETAINED_FLAG,
				   LEFT(ISNULL(d.kalido_join_date, e.kalido_join_date), 7) Genius_TRANS_DT,
				   ISNULL(CAST(RESERVE.insert_by AS VARCHAR(20))+'_'+FORMAT(RESERVE.region_source,'00'), '-9999') AS CLM_PMT_AUTH,
				   '01/01/1900' AS CLM_PMT_AUTH_DATE,
				   '00:00:00' AS CLM_PMT_AUTH_TIME,
				   ISNULL(DarwinTran.ASLOB, '0') AS CLM_TXN_ASLOB,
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
				   'USD' AS reporting_currency_code_1,
				   NULL AS reporting_currency_code_2,
				   1.0 AS reporting_currency_rate_1,
				   NULL AS reporting_currency_rate_2,
				   NULL AS SETTLEMENT_CURRENCY_CODE,
				   'DRAGON' AS policy_source,
				   'RES' AS transaction_type,
					NULL AS PAYMENTMETHOD,
				    NULL AS PAYMENTDELIVERYTYPE,
				   0 AS MEDICAL_1099,
				   0 AS ATTORNEY_1099,
				   0 AS CLAIMANT_OTHER_INCOME_1099,
					   DarwinTran.FINANCIAL_PRODUCT_GRP,
					   DarwinTran.RESERVEGROUP,
				   LEFT(ITEM.coverage_name, 50) AS COVERAGE,
					   DarwinTran.CARRIER_ABBREV AS TRANSACTION_INS_CD,
					   NULL AS INVOICE_NUMBER,
					   NULL AS PAYMENT_COMMENT,
					   NULL AS ROUTING_NUMBER,
					   NULL AS ACCOUNT_NUMBER,
					   NULL AS TRANSACTIONTYPE
		  FROM AW_SRC.eBao_na.claim_t_clm_case AS CLAIM
				LEFT JOIN AW_SRC.eBao_na.claim_t_clm_object AS SUBCLAIM
					ON SUBCLAIM.case_id = CLAIM.case_id
					AND SUBCLAIM.region_source = CLAIM.region_source
				LEFT JOIN AW_SRC.eBao_na.claim_t_clm_item AS ITEM
					ON SUBCLAIM.object_id = ITEM.object_id
					AND SUBCLAIM.region_source = ITEM.region_source
				LEFT JOIN AW_SRC.eBao_na.claim_t_clm_reserve AS RESERVE
					ON RESERVE.item_id = ITEM.item_id
					AND RESERVE.region_source = ITEM.region_source
				LEFT JOIN AW_SRC.eBao_na.claim_t_CLM_RESERVE_TYPE AS RESERVE_TYPE
					ON RESERVE_TYPE.RESERVE_TYPE_CODE = RESERVE.reserve_type
					AND RESERVE_TYPE.region_source = RESERVE.region_source
				LEFT JOIN AW_SRC.eBao_na.claim_t_clm_reserve_his AS RESERVE_HISTORY
					ON RESERVE_HISTORY.item_id = RESERVE.item_id
					   AND RESERVE_HISTORY.reserve_type = RESERVE.reserve_type
					   AND RESERVE_HISTORY.region_source = RESERVE.region_source
				LEFT JOIN AW_SRC.eBao_na.claim_T_CLM_POL_INSURED AS INSURED
					ON INSURED.insured_id = SUBCLAIM.insured_id
					AND INSURED.region_source = SUBCLAIM.region_source
				LEFT JOIN AW_SRC.eBao_na.claim_t_clm_policy AS POLICY
					ON POLICY.case_id = CLAIM.case_id
					AND POLICY.region_source = CLAIM.region_source
				LEFT JOIN DM_DataStandard.eBao_na.ClaimMovementType AS resMvt 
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
				LEFT JOIN AW_SRC.eBao_na.claim_T_CLM_PRODUCT AS PRODUCT
					ON PRODUCT.PRODUCT_CODE = CLAIM.PRODUCT_CODE AND product.region_source = claim.region_source
				LEFT JOIN AW_SRC.eBao_na.claim_t_clm_product_type AS PRODUCT_TYPE
					ON PRODUCT.product_type_code = PRODUCT_TYPE.product_type_code AND product.region_source = PRODUCT_TYPE.region_source
				LEFT JOIN AW_SRC.eBao_na.claim_t_clm_product_line AS PRODUCT_LINE
					ON PRODUCT_LINE.product_line_code = PRODUCT_TYPE.product_line_code AND PRODUCT_LINE.region_source = PRODUCT_TYPE.region_source
				LEFT JOIN AW_SRC.ebao_na.claim_t_int_address AS ADDRESS_LOOKUP 
					ON ADDRESS_LOOKUP.SOURCE_ID = SUBCLAIM.CASE_ID AND ADDRESS_LOOKUP.region_source = SUBCLAIM.region_source
				LEFT JOIN AW_SRC.ebao_na.address_t_pub_address AS ADDRESS 
					ON ADDRESS.ADDRESS_ID = ADDRESS_LOOKUP.T_ADDRESS_ID AND ADDRESS.region_source = ADDRESS_LOOKUP.region_source
				LEFT JOIN #tempDarwinTran AS DarwinTran
				on POLICY.aw_policy_id = DarwinTran.aw_policy_id
					and PRODUCT.product_type_code = DarwinTran.product_type_code 
			WHERE SUBCLAIM.status_code IS NOT NULL
				  AND UPPER(SUBCLAIM.status_code) NOT IN ( 'FNOL', 'REJECT','REJECTED' )
				  AND item.item_id IS NOT NULL
			      --AND RESERVE.lock_flag = 'N' --CDP-361 
				  AND RESERVE.RESERVE_TYPE IS NOT NULL
				  AND RESERVE_HISTORY.outstanding_changed <> 0.00
				  AND (RESERVE_HISTORY.update_time >= @stagingdate
				       OR 
					   RESERVE_HISTORY.insert_time >= @stagingdate
					   )
;


--fix issue of bad data at the source for policy subid "3975171"
update EDW_Staging.ebao_na.TdsClaims set CLM_TXN_ASLOB = '172' where policycode = '3975171' and CLM_TXN_ASLOB = 0;
update EDW_Staging.ebao_na.TdsClaims set TRANSACTION_INS_CD = 'AWAU' where policycode = '3975171' and TRANSACTION_INS_CD is null;
update EDW_Staging.ebao_na.TdsClaims set RESERVEGROUP = 'Tech E&O' where policycode = '3975171' and RESERVEGROUP is null;
update EDW_Staging.ebao_na.TdsClaims set FINPRODGROUP = 'TECHE&O' where policycode = '3975171' and FINPRODGROUP is null;


 --reporting_dt (acct period dt) is set for early close. if we process a trx in early close, it should go to next period

UPDATE c
SET c.RPTNG_DT=rpt.kalido_join_date, c.Genius_TRANS_DT=ap.kalido_join_date
FROM EDW_Staging.eBao_na.TdsClaims  c
		CROSS APPLY AW_STG.dbo.get_transaction_date_edw2(c.transaction_date, '1900-01-01') f --reporting date or transaction date
		LEFT JOIN EDW_PREPROD.dbo.accounting_periods ap ON ap.accounting_period_key=f.accounting_period_key
		LEFT JOIN ETL.dbo.day rpt ON rpt.sql_date=f.new_transaction_date
WHERE c.source_key= @source_key;

UPDATE c
SET c.REINSDESIGNATIONCODE1 = att.REINSDESIGNATIONCODE1, 
	c.REINSDESIGNATIONCODE2 = att.REINSDESIGNATIONCODE2
FROM EDW_Staging.eBao_na.TdsClaims  c
INNER JOIN EDW_PREPROD.dbo.ATT_PLCY_EDW as att
on 'D' + c.policycode collate database_default = att.plcy_cd collate database_default

UPDATE EDW_Staging.eBao_na.TdsClaims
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

