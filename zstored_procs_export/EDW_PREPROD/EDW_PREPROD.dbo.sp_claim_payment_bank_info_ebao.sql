-- Database: EDW_PREPROD
-- Schema: dbo
-- Procedure: sp_claim_payment_bank_info_ebao



CREATE  PROCEDURE [dbo].[sp_claim_payment_bank_info_ebao] (@accounting_period_date DATE)
AS

/*****************************************************************************
**		Name:	dbo.sp_claim_payment_bank_info_ebao
**
**		Date:		Author:			Description:
**		----------	------------	---------------------------------------
**		2/18/2025	Ambati SivaSankar			Initial version

**********************************************************************************/

	SET NOCOUNT ON
	SET ANSI_WARNINGS OFF 
	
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
		@vs_object_name VARCHAR(50)

	SET @vn_error = 0
	SET @vs_process_name = OBJECT_SCHEMA_NAME(@@PROCID) + '.'
		+ OBJECT_NAME(@@PROCID)
	SET @vn_rows_processed = 0
	SET @vdt_process_start_datetime = CURRENT_TIMESTAMP
 
	-- Formatting accounting period
	DECLARE @accounting_period DATETIME
	SET @accounting_period=CAST(@accounting_period_date AS DATETIME)
	
	-- record process
	DECLARE @INSERT_DATETIME DATETIME
	SET @INSERT_DATETIME=GETDATE()

	BEGIN TRY 

	PRINT '***** Ebao Data loading started****'
;WITH source_query AS 
-- Extract Banking attributes from Source 
(
SELECT  SRC.*,
         CASE WHEN ISNULL(UEN,'') !='' AND LEN(UEN) >10
			       THEN LEFT(UEN,LEN(UEN)-3)
				   ELSE UEN END AS SAP_UEN	
FROM (	
 --------------------------Payments----------------------------------------------------------------
    SELECT	
      CONCAT_WS('-','SET',
		CAST(SETTLE_PAYEE.settle_payee_id AS VARCHAR),  ---SET-19988084-19980076-IND-19988085-19980077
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
		CONCAT_WS('-',CAST(CLAIM.claim_no AS VARCHAR),CAST(SUBCLAIM.seq_no AS VARCHAR),CAST(SUBCLAIM.insured_id_two AS VARCHAR)) AS SEC_CD,
		IIF(POLICY.direct_or_assumed_indicator ='A',2,1) AS CLM_TRN_AMT_CD, 
		PTACC.swift_code AS ABA_NUMBER,
		PTACC.account_holder_name AS ACCOUNT_NAME, -- Bank A/C Name
		PTACC.account_no AS ACCOUNT_NUMBER, --  Bank A/C No
		PTACC.account_type AS ACCOUNT_TYPE, -- NA for eBao
		SETTLE_PAYEE.ADDRESS AS ADDRESS,
		PTACC.approval_status AS APPROVAL_STATUS,
		SETTLE_PAYEE.payment_status AS APPROVAL_STATUS1,
		CAST(COALESCE(SETTLE.approver, SETTLE.update_by, '-9999') AS VARCHAR) AS AUTHORIZED_BY_ID,
		USR.REAL_NAME AS AUTHORIZED_BY,
		CAST(COALESCE(SETTLE.approve_date, SETTLE.submit_date) AS DATETIME) AS AUTHORIZED_ON,
	    PTACC.account_no AS BANK_ACCOUNT_NUMBER,
	    PTACC.bank_id AS BANK_NUM, -- Bank_id
		JSON_VALUE(PTACC.dynamic_fields, '$.BankName') AS BANK_NAME,
		JSON_VALUE(CLAIM.dynamic_fields, '$.PolicyBranch') AS BRANCH1, 
		CLAIM.claim_no AS CLAIM_NUMBER,
		CLAIM.ACCIDENT_DESC AS CLAIM_TRANSACTION_DESCRIPTION, --claim_t_clm_case.accident_desc
		SUBCLAIM.CLAIMANT_NAME AS CLAIMANT, -- claim_t_clm_object.claimant_name	
		TRIM(SETTLE_PAYEE.remark) AS COMMENT,
		CLAIM.CONTACT_NAME AS CONTACT ,
		ITEM.coverage_name AS COVERAGE,
		INSURED.registration_no AS COMPANY_REG_NUMBER ,
		SETTLE_PAYEE.settle_currency AS CURRENCY,		
		CLAIM.ACCIDENT_TIME AS DATE_OF_LOSS, 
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
             END AS PAYMENTDELIVERYTYPE,
		SETTLE_PAYEE.to_email AS Email,
		SETTLE_PAYEE.cc_email AS CC_EMAIL,
		SETTLE_PAYEE.insert_by AS ENTERED_BY_ID,
		USR1.real_name AS ENTERED_BY,
		SETTLE_ITEM.insert_time  AS ENTERED_ON,
	    SETTLE_ITEM. pay_final  AS PARTIAL_FINAL,
		JSON_VALUE(PTACC.dynamic_fields, '$.IBANNo') AS IBAN, 
		CLAIM.INSURED_NAME AS INSURER_NAME,
		UPPER(REPLACE(REPLACE(TRIM(ISNULL(PTACC.NRIC ,'')),'-',''),' ','')) AS NRIC,
		SETTLE_PAYEE.payee_name AS PAYEE,
		SETTLE_PAYEE.account_no AS PAYEE_BANK_DETAIL,
		IIF(SETTLE_PAYEE.region_source=1,CAST(SETTLE_PAYEE.settle_payee_id AS VARCHAR(30)),CAST(SETTLE_PAYEE.settle_payee_id AS VARCHAR(30))+'_'+FORMAT(SETTLE_PAYEE.region_source,'00','en-US'))  AS PAYEE_CODE,
		SETTLE_PAYEE.payee_name AS PAYEE_LEGAL_NAME,
		SETTLE_ITEM.settle_amount AS PAYEMENT_AMOUNT,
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
		PAYMODE.pay_mode_code AS PAYMENTMETHOD1,
		PAYMODE.Pay_mode_Id AS SRC_PAYMENTMETHOD,
		CAST(COALESCE(SETTLE.approve_date, SETTLE.submit_date) AS DATETIME) AS PAYMENT_PROCESS_DATE,
		PAYMENT_TYPE.Payment_type_name AS PAYMENT_TYPE,
		Claim.Policy_no AS POLICY_NUMBER,
		PTACC.is_primary_account      AS PRIMARY_ACCOUNT,
		RESERVE_TYPE.reserve_type_name AS RESERVE_CATEGORY,
		PAYMENT_TYPE.Payment_type_name AS SETTLEMENT_TYPE, -- NA for eBao
		'Subclaim ' + SUBCLAIM.SEQ_NO AS SUBCLAIM, -- NA for eBao
		PTACC.swift_code   AS SWIFT_CODE,
		PAYMODE.pay_mode_name AS TRANSACTION_TYPE,
		SETTLE_PAYEE.reference_no AS REF,
		UPPER(REPLACE(REPLACE(TRIM(ISNULL(PTACC.uen ,'')),'-',''),' ','')) AS UEN,
	    Pub_Adress.city AS city,
		Pub_Adress.country AS country,
		Pub_Adress.state AS state,
		Pub_Adress.post_code AS zip_code,
	    (CASE WHEN SETTLE.region_source=1 THEN
		       CASE WHEN Pay_mode IN (112, 115) THEN 
                    LEFT(SETTLE_PAYEE.remark, 16)
                ELSE 'S' + RIGHT(SETTLE_PAYEE.settle_payee_id, 11) END 
              WHEN SETTLE.region_source=1 then
                   CASE WHEN Pay_mode = 112 THEN LEFT(SETTLE_PAYEE.remark, 16)
                        ELSE 'H' + RIGHT( SETTLE_PAYEE.settle_payee_id, 11) End 
                ELSE NULL END) AS ORDER_ref
FROM
	AW_SRC.eBao.claim_t_clm_case AS CLAIM
	LEFT OUTER JOIN AW_SRC.ebao.claim_t_clm_object AS SUBCLAIM
		ON SUBCLAIM.case_id = CLAIM.case_id
		AND SUBCLAIM.region_source = CLAIM.region_source
	LEFT OUTER JOIN AW_SRC.ebao.claim_t_clm_item AS ITEM
		ON SUBCLAIM.object_id = ITEM.object_id
		AND SUBCLAIM.region_source = ITEM.region_source
	LEFT OUTER JOIN AW_SRC.ebao.claim_t_clm_settle AS SETTLE
		ON SETTLE.case_id = CLAIM.case_id
		AND SETTLE.region_source = CLAIM.region_source
	LEFT OUTER JOIN AW_SRC.ebao.claim_t_clm_settle_payee AS SETTLE_PAYEE
		ON SETTLE_PAYEE.settle_id = SETTLE.settle_id
		AND SETTLE_PAYEE.region_source = SETTLE.region_source
     LEFT OUTER JOIN AW_SRC.ebao.claim_t_pty_account PTACC 
		ON PTACC.account_id=SETTLE_PAYEE.pty_account_id
		AND PTACC.region_source = SETTLE_PAYEE.region_source
	LEFT OUTER JOIN AW_SRC.ebao.claim_t_clm_settle_item AS SETTLE_ITEM
		ON SETTLE_ITEM.settle_payee_id = SETTLE_PAYEE.settle_payee_id
		AND ITEM.item_id = SETTLE_ITEM.item_id
		AND ITEM.region_source = SETTLE_ITEM.region_source
	LEFT OUTER JOIN AW_SRC.ebao.claim_t_clm_reserve_type AS RESERVE_TYPE
		ON RESERVE_TYPE.reserve_type_code = SETTLE_ITEM.reserve_type
		AND RESERVE_TYPE.region_source = SETTLE_ITEM.region_source
	LEFT OUTER JOIN AW_SRC.ebao.claim_t_clm_payment_type AS PAYMENT_TYPE
		ON PAYMENT_TYPE.payment_type_code = SETTLE_ITEM.payment_type
		AND PAYMENT_TYPE.region_source = SETTLE_ITEM.region_source
	LEFT OUTER JOIN AW_SRC.ebao.claim_t_clm_pol_insured AS INSURED
		ON INSURED.insured_id = SUBCLAIM.insured_id
		AND Insured.region_source = SUBCLAIM.region_source
	LEFT OUTER JOIN AW_SRC.ebao.claim_t_clm_policy AS POLICY
		ON POLICY.case_id = CLAIM.case_id
		AND policy.region_source = CLAIM.region_source
		AND POLICY.update_time = (SELECT MAX(X.update_time) FROM AW_SRC.ebao.claim_t_clm_policy AS X WHERE X.case_id = POLICY.case_id)
	LEFT OUTER JOIN DM_DataStandard.eBao.ClaimMovementType AS Mvt 
		ON mvt.eBaoMovementTypeName = TRIM(PAYMENT_TYPE.payment_type_name) 
		AND mvt.region_source = PAYMENT_TYPE.region_source 
		AND mvt.TRANSACTION_TYPE = 'SET'
	LEFT OUTER JOIN ETL.dbo.day AS d
		ON d.sql_date = CAST(COALESCE(SETTLE.approve_date, SETTLE.submit_date) AS DATE)
	LEFT OUTER JOIN ETL.dbo.day AS e
		ON e.sql_date = CAST(SETTLE_ITEM.insert_time AS DATE)
	LEFT OUTER JOIN AW_SRC.ebao.claim_t_pub_pay_mode AS PAYMODE 
		ON PAYMODE.pay_mode_id = SETTLE_PAYEE.pay_mode
		AND PAYMODE.region_source = SETTLE_PAYEE.region_source
	LEFT OUTER JOIN AW_SRC.ebao.pub_t_pub_user USR 
		ON CAST(COALESCE(SETTLE.approver, SETTLE.update_by, '-9999') AS VARCHAR)= USR.user_id
		AND USR.region_source=CLAIM.region_source
	LEFT OUTER JOIN AW_SRC.ebao.pub_t_pub_user USR1 
		ON SETTLE_PAYEE.insert_by = USR1.user_id
		AND USR1.region_source=CLAIM.region_source
	 LEFT OUTER JOIN AW_SRC. [ebao].[address_t_pub_address] Pub_Adress
         ON Pub_Adress.address_id =SETTLE_PAYEE.pty_address_id
		 AND  PTACC.region_source = SETTLE_PAYEE.region_source
WHERE 
		1=1
		AND CAST(CLAIM.product_code AS VARCHAR(20)) <> '2020401'--EXCLUDE GENERIC PRODUCT (PRODUCT_TYPE_CODE = 'GNRC')
		AND SUBCLAIM.status_code IS NOT NULL
		AND UPPER(SUBCLAIM.status_code) NOT IN ( 'FNOL', 'REJECT','REJECTED' )
		AND item.item_id IS NOT NULL
		AND SETTLE.settlement_no IS NOT NULL
		AND SETTLE_ITEM.reserve_type IS NOT NULL
		AND SETTLE_ITEM.payment_type IS NOT NULL
	
	
UNION ALL

	/*------------SG-GST Automation: Payables--------------------------------------------------------------------------*/

  SELECT	
						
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
		CONCAT_WS('-',CAST(CLAIM.claim_no AS VARCHAR),CAST(SUBCLAIM.seq_no AS VARCHAR),CAST(SUBCLAIM.insured_id_two AS VARCHAR)) AS SEC_CD,
		IIF(POLICY.direct_or_assumed_indicator ='A',2,1) AS CLM_TRN_AMT_CD, 
	    PTACC.swift_code AS ABA_NUMBER,
		PTACC.account_holder_name AS ACCOUNT_NAME, -- Bank A/C Name
		PTACC.account_no AS ACCOUNT_NUMBER, --  Bank A/C No
		PTACC.account_type AS ACCOUNT_TYPE, -- NA for eBao
		SETTLE_PAYEE.ADDRESS AS ADDRESS,
		PTACC.approval_status AS APPROVAL_STATUS,
		SETTLE_PAYEE.payment_status AS APPROVAL_STATUS1,
		CAST(COALESCE(SETTLE.approver, SETTLE.update_by, '-9999') AS VARCHAR) AS AUTHORIZED_BY_ID,
		USR.REAL_NAME AS AUTHORIZED_BY,
		CAST(COALESCE(SETTLE.approve_date, SETTLE.submit_date) AS DATETIME) AS AUTHORIZED_ON,
	    PTACC.account_no AS BANK_ACCOUNT_NUMBER,
	    PTACC.bank_id AS BANK_NUM, -- Bank_id
		JSON_VALUE(PTACC.dynamic_fields, '$.BankName') AS BANK_NAME,
		JSON_VALUE(CLAIM.dynamic_fields, '$.PolicyBranch') AS BRANCH1, 
		CLAIM.claim_no AS CLAIM_NUMBER,
		CLAIM.ACCIDENT_DESC AS CLAIM_TRANSACTION_DESCRIPTION, --claim_t_clm_case.accident_desc
		SUBCLAIM.CLAIMANT_NAME AS CLAIMANT, -- claim_t_clm_object.claimant_name	
		TRIM(SETTLE_PAYEE.remark) AS COMMENT,
		CLAIM.CONTACT_NAME AS CONTACT,
		ITEM.coverage_name AS COVERAGE,
		INSURED.registration_no AS COMPANY_REG_NUMBER ,
		SETTLE_PAYEE.settle_currency AS CURRENCY,		
		CLAIM.ACCIDENT_TIME AS DATE_OF_LOSS, 
        IIF (SETTLE_ITEM.gst_payable < 0, 'GST RECOVERABLE' ,'GST PAYABLE' ) AS PAYMENTDELIVERYTYPE,
		SETTLE_PAYEE.to_email AS Email,
		SETTLE_PAYEE.cc_email AS CC_EMAIL,
		SETTLE_PAYEE.insert_by AS ENTERED_BY_ID,
		USR1.real_name AS ENTERED_BY,
		SETTLE_ITEM.insert_time  AS ENTERED_ON,
	    SETTLE_ITEM. pay_final  AS PARTIAL_FINAL,
		JSON_VALUE(PTACC.dynamic_fields, '$.IBANNo') AS IBAN, 
		CLAIM.INSURED_NAME AS INSURER_NAME,
		UPPER(REPLACE(REPLACE(TRIM(ISNULL(PTACC.NRIC ,'')),'-',''),' ','')) AS NRIC,
		SETTLE_PAYEE.payee_name AS PAYEE,
		SETTLE_PAYEE.account_no AS PAYEE_BANK_DETAIL,
		IIF(SETTLE_PAYEE.region_source=1,CAST(SETTLE_PAYEE.settle_payee_id AS VARCHAR(30)),CAST(SETTLE_PAYEE.settle_payee_id AS VARCHAR(30))+'_'+FORMAT(SETTLE_PAYEE.region_source,'00','en-US'))  AS PAYEE_CODE,
		SETTLE_PAYEE.payee_name AS PAYEE_LEGAL_NAME,
		SETTLE_ITEM.gst_payable AS PAYEMENT_AMOUNT,
		IIF (SETTLE_ITEM.gst_payable < 0, 'GST RECOVERABLE' ,'GST PAYABLE' )  AS PAYMENTMETHOD,
		PAYMODE.pay_mode_code AS PAYMENTMETHOD1,
		PAYMODE.Pay_mode_Id AS SRC_PAYMENTMETHOD,
		CAST(COALESCE(SETTLE.approve_date, SETTLE.submit_date) AS DATETIME) AS PAYMENT_PROCESS_DATE,
		PAYMENT_TYPE.Payment_type_name AS PAYMENT_TYPE,
		Claim.Policy_no AS POLICY_NUMBER,
		PTACC.is_primary_account      AS PRIMARY_ACCOUNT,
		RESERVE_TYPE.reserve_type_name AS RESERVE_CATEGORY,
		PAYMENT_TYPE.Payment_type_name AS SETTLEMENT_TYPE, -- NA for eBao
		'Subclaim ' + SUBCLAIM.SEQ_NO AS SUBCLAIM, -- NA for eBao
		PTACC.swift_code   AS SWIFT_CODE,
		PAYMODE.pay_mode_name AS TRANSACTION_TYPE,
		SETTLE_PAYEE.reference_no     AS REF,
		UPPER(REPLACE(REPLACE(TRIM(ISNULL(PTACC.uen ,'')),'-',''),' ','')) AS UEN,
	    Pub_Adress.city AS city,
		Pub_Adress.country AS country,
		Pub_Adress.state AS state,
		Pub_Adress.post_code AS zip_code,
	    (CASE WHEN SETTLE.region_source=1 THEN
		       CASE WHEN Pay_mode IN (112, 115) THEN LEFT(SETTLE_PAYEE.remark, 16)
                ELSE 'S' + RIGHT(SETTLE_PAYEE.settle_payee_id, 11) END 
                WHEN SETTLE.region_source=1 THEN 
                   CASE WHEN Pay_mode = 112 THEN LEFT(SETTLE_PAYEE.remark, 16)
                        ELSE 'H' + RIGHT( SETTLE_PAYEE.settle_payee_id, 11) END 
                ELSE NULL END) AS ORDER_ref

	FROM
	AW_SRC.eBao.claim_t_clm_case AS CLAIM
	LEFT OUTER JOIN AW_SRC.ebao.claim_t_clm_object AS SUBCLAIM
		ON SUBCLAIM.case_id = CLAIM.case_id
		AND SUBCLAIM.region_source = CLAIM.region_source
	LEFT OUTER JOIN AW_SRC.ebao.claim_t_clm_item AS ITEM
		ON SUBCLAIM.object_id = ITEM.object_id
		AND SUBCLAIM.region_source = ITEM.region_source
	LEFT OUTER JOIN AW_SRC.ebao.claim_t_clm_settle AS SETTLE
		ON SETTLE.case_id = CLAIM.case_id
		AND SETTLE.region_source = CLAIM.region_source
	LEFT OUTER JOIN AW_SRC.ebao.claim_t_clm_settle_payee AS SETTLE_PAYEE
		ON SETTLE_PAYEE.settle_id = SETTLE.settle_id
		AND SETTLE_PAYEE.region_source = SETTLE.region_source
     LEFT OUTER JOIN AW_SRC.ebao.claim_t_pty_account PTACC 
		ON PTACC.account_id=SETTLE_PAYEE.pty_account_id
		AND PTACC.region_source = SETTLE_PAYEE.region_source
	LEFT OUTER JOIN AW_SRC.ebao.claim_t_clm_settle_item AS SETTLE_ITEM
		ON SETTLE_ITEM.settle_payee_id = SETTLE_PAYEE.settle_payee_id
		AND ITEM.item_id = SETTLE_ITEM.item_id
		AND ITEM.region_source = SETTLE_ITEM.region_source
	LEFT OUTER JOIN AW_SRC.ebao.claim_t_clm_reserve_type AS RESERVE_TYPE
		ON RESERVE_TYPE.reserve_type_code = SETTLE_ITEM.reserve_type
		AND RESERVE_TYPE.region_source = SETTLE_ITEM.region_source
	LEFT OUTER JOIN AW_SRC.ebao.claim_t_clm_payment_type AS PAYMENT_TYPE
		ON PAYMENT_TYPE.payment_type_code = SETTLE_ITEM.payment_type
		AND PAYMENT_TYPE.region_source = SETTLE_ITEM.region_source
	LEFT OUTER JOIN AW_SRC.ebao.claim_t_clm_pol_insured AS INSURED
		ON INSURED.insured_id = SUBCLAIM.insured_id
		AND Insured.region_source = SUBCLAIM.region_source
	LEFT OUTER JOIN AW_SRC.ebao.claim_t_clm_policy AS POLICY
		ON POLICY.case_id = CLAIM.case_id
		AND policy.region_source = CLAIM.region_source
		AND POLICY.update_time = (SELECT MAX(X.update_time) FROM AW_SRC.ebao.claim_t_clm_policy AS X WHERE X.case_id = POLICY.case_id)
	LEFT OUTER JOIN DM_DataStandard.eBao.ClaimMovementType AS Mvt 
		ON mvt.eBaoMovementTypeName = TRIM(PAYMENT_TYPE.payment_type_name) 
		AND mvt.region_source = PAYMENT_TYPE.region_source 
		AND mvt.TRANSACTION_TYPE = 'SET'
	LEFT OUTER JOIN ETL.dbo.day AS d
		ON d.sql_date = CAST(COALESCE(SETTLE.approve_date, SETTLE.submit_date) AS DATE)
	LEFT OUTER JOIN ETL.dbo.day AS e
		ON e.sql_date = CAST(SETTLE_ITEM.insert_time AS DATE)
	LEFT OUTER JOIN AW_SRC.ebao.claim_t_pub_pay_mode AS PAYMODE 
		ON PAYMODE.pay_mode_id = SETTLE_PAYEE.pay_mode
		AND PAYMODE.region_source = SETTLE_PAYEE.region_source
	LEFT OUTER JOIN AW_SRC.ebao.pub_t_pub_user USR 
		ON CAST(COALESCE(SETTLE.approver, SETTLE.update_by, '-9999') AS VARCHAR)= USR.user_id
		AND USR.region_source=CLAIM.region_source
	LEFT OUTER JOIN AW_SRC.ebao.pub_t_pub_user USR1 
		ON SETTLE_PAYEE.insert_by = USR1.user_id
		AND USR1.region_source=CLAIM.region_source
	LEFT OUTER JOIN AW_SRC. [ebao].[address_t_pub_address] Pub_Adress
        ON Pub_Adress.address_id =SETTLE_PAYEE.PTY_address_id
		AND  PTACC.region_source = SETTLE_PAYEE.region_source
	WHERE claim.region_source IN(1,3) ---SG&AU ONLY
		AND CAST(CLAIM.product_code as VARCHAR(20)) <> '2020401'--EXCLUDE GENERIC PRODUCT (PRODUCT_TYPE_CODE = 'GNRC')
		AND SUBCLAIM.status_code IS NOT NULL
		AND UPPER(SUBCLAIM.status_code) NOT IN ( 'FNOL', 'REJECT','REJECTED' )
		AND item.item_id IS NOT NULL
		AND SETTLE.settlement_no IS NOT NULL
		AND SETTLE_ITEM.reserve_type IS NOT NULL
		AND SETTLE_ITEM.payment_type IS NOT NULL
		AND SETTLE_ITEM.gst_payable <> '0.00000000'

UNION ALL

 /*-------------SG-GST Automation: gst_recoverable---------------------------------------------------------------------*/


    SELECT	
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
							CAST(ITEM.item_id AS VARCHAR),'GSTR'
								) AS CLM_TRN_HDR_CD,
		CONCAT_WS('-',CAST(CLAIM.claim_no AS VARCHAR),CAST(SUBCLAIM.seq_no AS VARCHAR),CAST(SUBCLAIM.insured_id_two AS VARCHAR)) AS SEC_CD,
		IIF(POLICY.direct_or_assumed_indicator ='A',2,1) AS CLM_TRN_AMT_CD, 
		PTACC.swift_code AS ABA_NUMBER,
		PTACC.account_holder_name AS ACCOUNT_NAME, -- Bank A/C Name
		PTACC.account_no AS ACCOUNT_NUMBER, --  Bank A/C No
		PTACC.account_type AS ACCOUNT_TYPE, -- NA for eBao
		SETTLE_PAYEE.ADDRESS AS ADDRESS,
		PTACC.approval_status AS APPROVAL_STATUS,
		SETTLE_PAYEE.payment_status AS APPROVAL_STATUS1,
		CAST(COALESCE(SETTLE.approver, SETTLE.update_by, '-9999') AS VARCHAR) AS AUTHORIZED_BY_ID,
		USR.REAL_NAME AS AUTHORIZED_BY,
		CAST(COALESCE(SETTLE.approve_date, SETTLE.submit_date) AS DATETIME) AS AUTHORIZED_ON,
	    PTACC.account_no AS BANK_ACCOUNT_NUMBER,
	    PTACC.bank_id AS BANK_NUM, -- Bank_id
		JSON_VALUE(PTACC.dynamic_fields, '$.BankName') AS BANK_NAME,
		JSON_VALUE(CLAIM.dynamic_fields, '$.PolicyBranch') AS BRANCH1, 
		CLAIM.claim_no AS CLAIM_NUMBER,
		CLAIM.ACCIDENT_DESC AS CLAIM_TRANSACTION_DESCRIPTION, --claim_t_clm_case.accident_desc
		SUBCLAIM.CLAIMANT_NAME AS CLAIMANT, -- claim_t_clm_object.claimant_name	
		TRIM(SETTLE_PAYEE.remark) AS COMMENT,
		CLAIM.CONTACT_NAME AS CONTACT ,
		ITEM.coverage_name AS COVERAGE,
		INSURED.registration_no AS COMPANY_REG_NUMBER ,
		SETTLE_PAYEE.settle_currency AS CURRENCY,
		CLAIM.ACCIDENT_TIME AS DATE_OF_LOSS, 
        IIF (SETTLE_ITEM.gst_recoverable < 0, 'GST RECOVERABLE' ,'GST PAYABLE' ) AS PAYMENTDELIVERYTYPE,
		SETTLE_PAYEE.to_email AS Email,
		SETTLE_PAYEE.cc_email AS CC_EMAIL,
		SETTLE_PAYEE.insert_by AS ENTERED_BY_ID,
		USR1.real_name AS ENTERED_BY,
		SETTLE_ITEM.insert_time  AS ENTERED_ON,
	    SETTLE_ITEM. pay_final  AS PARTIAL_FINAL,
		JSON_VALUE(PTACC.dynamic_fields, '$.IBANNo') AS IBAN, 
		CLAIM.INSURED_NAME AS INSURER_NAME,
		UPPER(REPLACE(REPLACE(TRIM(ISNULL(PTACC.NRIC ,'')),'-',''),' ','')) AS NRIC,
		SETTLE_PAYEE.payee_name AS PAYEE,
		SETTLE_PAYEE.account_no AS PAYEE_BANK_DETAIL,
		IIF(SETTLE_PAYEE.region_source=1,CAST(SETTLE_PAYEE.settle_payee_id AS VARCHAR(30)),CAST(SETTLE_PAYEE.settle_payee_id AS VARCHAR(30))+'_'+FORMAT(SETTLE_PAYEE.region_source,'00','en-US'))  AS PAYEE_CODE,
		SETTLE_PAYEE.payee_name AS PAYEE_LEGAL_NAME,
		SETTLE_ITEM.gst_recoverable AS PAYEMENT_AMOUNT,
	    IIF (SETTLE_ITEM.gst_recoverable < 0, 'GST RECOVERABLE' ,'GST PAYABLE' )  AS PAYMENTMETHOD,
	    PAYMODE.pay_mode_code AS PAYMENTMETHOD1,
	    PAYMODE.Pay_mode_Id AS SRC_PAYMENTMETHOD,
		CAST(COALESCE(SETTLE.approve_date, SETTLE.submit_date) AS DATETIME) AS PAYMENT_PROCESS_DATE,
		PAYMENT_TYPE.Payment_type_name AS PAYMENT_TYPE,
		Claim.Policy_no AS POLICY_NUMBER,
		PTACC.is_primary_account      AS PRIMARY_ACCOUNT,
		RESERVE_TYPE.reserve_type_name AS RESERVE_CATEGORY,
		PAYMENT_TYPE.Payment_type_name AS SETTLEMENT_TYPE, -- NA for eBao
		'Subclaim ' + SUBCLAIM.SEQ_NO AS SUBCLAIM, -- NA for eBao
		PTACC.swift_code   AS SWIFT_CODE,
		PAYMODE.pay_mode_name AS TRANSACTION_TYPE,
		SETTLE_PAYEE.reference_no AS REF,
		UPPER(REPLACE(REPLACE(TRIM(ISNULL(PTACC.uen ,'')),'-',''),' ','')) AS UEN,
	    Pub_Adress.city AS city,
		Pub_Adress.country AS country,
		Pub_Adress.state AS state,
		Pub_Adress.post_code AS zip_code,
	(CASE WHEN SETTLE.region_source=1 THEN
		  CASE WHEN Pay_mode IN (112, 115) THEN LEFT(SETTLE_PAYEE.remark, 16)
                ELSE 'S' + RIGHT(SETTLE_PAYEE.settle_payee_id, 11) END 
               WHEN SETTLE.region_source=1 THEN 
	     		   CASE WHEN Pay_mode = 112 THEN LEFT(SETTLE_PAYEE.remark, 16)
                        ELSE 'H' + RIGHT( SETTLE_PAYEE.settle_payee_id, 11) END 
               ELSE NULL END) AS ORDER_ref
FROM
	AW_SRC.eBao.claim_t_clm_case AS CLAIM
	LEFT OUTER JOIN AW_SRC.ebao.claim_t_clm_object AS SUBCLAIM
		ON SUBCLAIM.case_id = CLAIM.case_id
		AND SUBCLAIM.region_source = CLAIM.region_source
	LEFT OUTER JOIN AW_SRC.ebao.claim_t_clm_item AS ITEM
		ON SUBCLAIM.object_id = ITEM.object_id
		AND SUBCLAIM.region_source = ITEM.region_source
	LEFT OUTER JOIN AW_SRC.ebao.claim_t_clm_settle AS SETTLE
		ON SETTLE.case_id = CLAIM.case_id
		AND SETTLE.region_source = CLAIM.region_source
	LEFT OUTER JOIN AW_SRC.ebao.claim_t_clm_settle_payee AS SETTLE_PAYEE
		ON SETTLE_PAYEE.settle_id = SETTLE.settle_id
		AND SETTLE_PAYEE.region_source = SETTLE.region_source
     LEFT OUTER JOIN AW_SRC.ebao.claim_t_pty_account PTACC 
		ON PTACC.account_id=SETTLE_PAYEE.pty_account_id
		AND PTACC.region_source = SETTLE_PAYEE.region_source
	LEFT OUTER JOIN AW_SRC.ebao.claim_t_clm_settle_item AS SETTLE_ITEM
		ON SETTLE_ITEM.settle_payee_id = SETTLE_PAYEE.settle_payee_id
		AND ITEM.item_id = SETTLE_ITEM.item_id
		AND ITEM.region_source = SETTLE_ITEM.region_source
	LEFT OUTER JOIN AW_SRC.ebao.claim_t_clm_reserve_type AS RESERVE_TYPE
		ON RESERVE_TYPE.reserve_type_code = SETTLE_ITEM.reserve_type
		AND RESERVE_TYPE.region_source = SETTLE_ITEM.region_source
	LEFT OUTER JOIN AW_SRC.ebao.claim_t_clm_payment_type AS PAYMENT_TYPE
		ON PAYMENT_TYPE.payment_type_code = SETTLE_ITEM.payment_type
		AND PAYMENT_TYPE.region_source = SETTLE_ITEM.region_source
	LEFT OUTER JOIN AW_SRC.ebao.claim_t_clm_pol_insured AS INSURED
		ON INSURED.insured_id = SUBCLAIM.insured_id
		AND Insured.region_source = SUBCLAIM.region_source
	LEFT OUTER JOIN AW_SRC.ebao.claim_t_clm_policy AS POLICY
		ON POLICY.case_id = CLAIM.case_id
		AND policy.region_source = CLAIM.region_source
		AND POLICY.update_time = (SELECT MAX(X.update_time) FROM AW_SRC.ebao.claim_t_clm_policy AS X WHERE X.case_id = POLICY.case_id)
	LEFT OUTER JOIN DM_DataStandard.eBao.ClaimMovementType AS Mvt 
		ON mvt.eBaoMovementTypeName = TRIM(PAYMENT_TYPE.payment_type_name) 
		AND mvt.region_source = PAYMENT_TYPE.region_source 
		AND mvt.TRANSACTION_TYPE = 'SET'
	LEFT OUTER JOIN ETL.dbo.day AS d
		ON d.sql_date = CAST(COALESCE(SETTLE.approve_date, SETTLE.submit_date) AS DATE)
	LEFT OUTER JOIN ETL.dbo.day AS e
		ON e.sql_date = CAST(SETTLE_ITEM.insert_time AS DATE)
	LEFT OUTER JOIN AW_SRC.ebao.claim_t_pub_pay_mode AS PAYMODE 
		ON PAYMODE.pay_mode_id = SETTLE_PAYEE.pay_mode
		AND PAYMODE.region_source = SETTLE_PAYEE.region_source
	LEFT OUTER JOIN AW_SRC.ebao.pub_t_pub_user USR 
		ON CAST(COALESCE(SETTLE.approver, SETTLE.update_by, '-9999') AS VARCHAR)= USR.user_id
		AND USR.region_source=CLAIM.region_source
	LEFT OUTER JOIN AW_SRC.ebao.pub_t_pub_user USR1 
		ON SETTLE_PAYEE.insert_by = USR1.user_id
		AND USR1.region_source=CLAIM.region_source
	 LEFT OUTER JOIN AW_SRC. [ebao].[address_t_pub_address] Pub_Adress
        ON Pub_Adress.address_id =SETTLE_PAYEE.PTY_address_id
		AND  PTACC.region_source = SETTLE_PAYEE.region_source
	WHERE claim.region_source IN (1,3) ---SG&AU ONLY
		AND CAST(CLAIM.product_code as VARCHAR(20)) <> '2020401'--EXCLUDE GENERIC PRODUCT (PRODUCT_TYPE_CODE = 'GNRC')
		AND SUBCLAIM.status_code IS NOT NULL
		AND UPPER(SUBCLAIM.status_code) NOT IN ( 'FNOL', 'REJECT','REJECTED' )
		AND item.item_id IS NOT NULL
		AND SETTLE.settlement_no IS NOT NULL
		AND SETTLE_ITEM.reserve_type IS NOT NULL
		AND SETTLE_ITEM.payment_type IS NOT NULL
		AND SETTLE_ITEM.gst_recoverable <> '0.00' 
		)	SRC
)
,
T_CLAIM_PAYMENT_FLAG AS 
-- Logic for Payment amount criteria on SAP PAYMENT METHOD Assigning to AU AND SG
(
SELECT DISTINCT SOURCE_SYSTEM_CODE,L01,PAYMENT_CURRENCY FROM [EDW_PREPROD].[DBO].[SAP_PAYMENT_CODES] WHERE SOURCE_KEY = '17' AND CLAIM_PAYMENT_FLAG != ''
AND L01 IN ('AOZ','ASC') AND PAYMENT_CURRENCY IN ('AUD','SGD')
),
tgt AS 
-- Extract Claim Payment attributes and augument it with Banking attributes from Source
(SELECT 	tgt.*,
        CASE WHEN ISNULL(tgt.SWIFT_CODE,'') = '' AND ISNULL(tgt.IBAN,'') != '' AND ISNULL(IB.BANK_COUNTRY,'') COLLATE DATABASE_DEFAULT != '' 
			 THEN SUBSTRING(TRIM(tgt.IBAN),IB.BANK_KEY_POS,IB.BANK_KEY_LEN) 
			 ELSE tgt.SAP_ABA1
			 END AS SAP_ABA2,
        CASE WHEN ISNULL(tgt.BANK_ACCOUNT_NUMBER,'') = '' AND ISNULL(tgt.IBAN,'') != '' AND ISNULL(IB.BANK_COUNTRY,'') COLLATE DATABASE_DEFAULT != '' 
			 THEN SUBSTRING(TRIM(tgt.IBAN),IB.BNK_ACC_POS,IB.BNK_ACC_LEN)  
			 ELSE ISNULL(tgt.BANK_ACCOUNT_NUMBER,'') 
			 END AS BANK_ACCOUNT_NUMBER_UPDT,
        CASE WHEN ISNULL(tgt.IBAN,'')!='' THEN tgt.BANK_COUNTRY_IBAN
		     WHEN ISNULL(tgt.SWIFT_CODE,'')!='' THEN SUBSTRING(ISNULL(tgt.SWIFT_CODE,''), 5, 2)
		      ELSE COUNTRY_CODE  COLLATE DATABASE_DEFAULT
			 END AS PAYEE_COUNTRY_CODE  
FROM 
(

  SELECT  
        COALESCE(NULLIF(s.SWIFT_CODE,''),NULLIF(CASE WHEN rs_direct_claim.PAYMENTMETHOD IN ('UEN','NRIC') THEN 'UENNRIC'END,'')) AS SAP_ABA1,
		NULL AS ABA_NUMBER,
		s.INSURER_NAME AS ACCOUNT_NAME, 
		NULL AS ACCOUNT_NUMBER,                         
		NULL AS ACCOUNT_TYPE,
		s.ADDRESS AS ADDRESS,
		NULL AS ALTERNATE_CLAIM,
		s.APPROVAL_STATUS1 AS APPROVAL_STATUS,
		rs_direct_claim.ATTORNEY_1099 AS ATTORNEY_1099,
		rs_direct_claim.audit_number AS AUDIT_NUMBER,
	    NULL AS AUDIT_NUMBER_SRC,
        COALESCE(NULLIF(s.AUTHORIZED_BY,''),TRIM(auth.be_name) COLLATE DATABASE_DEFAULT) AS AUTHORIZED_BY,
		coalesce(s.AUTHORIZED_ON,d.sql_date) AS AUTHORIZED_ON,
		s.BANK_NUM AS BANK_ID,
		s.BANK_NAME AS BANK_NAME, 
	    COALESCE (NUllIF(REPLACE(REPLACE(s.BANK_ACCOUNT_NUMBER,'-',''),' ',''),''),NULLIF(s.UEN,''),NULLIF(s.NRIC,'')) AS BANK_ACCOUNT_NUMBER,
	    s.ACCOUNT_NUMBER AS BANK_ACCOUNT_NUMBER_Original,
		s.BRANCH1  AS BANK_BRANCH,
	    NULL AS BANK_CODE,
	    NULL AS BANK_BRANCH_CODE,
	    map_plcy_direct.BRANCH_CD AS BRANCH,
	    map_plcy_direct.BRKR_CD AS Broker_code,
		NULL AS BSB,
		rs_direct_claim.TRANSACTION_INS_CD AS CARRIER,
		COALESCE(NULLIF(map_claim.CLM_MSTR_REF,''),s.CLAIM_NUMBER COLLATE DATABASE_DEFAULT) AS CLAIM_NUMBER,
		map_claim.CLM_NAME AS CLAIM_TRANSACTION_DESCRIPTION,
		map_claim.CLAIMANT_NAME AS CLAIMANT,
		rs_direct_claim.CLAIMANT_OTHER_INCOME_1099 AS Claimant_Other_Income_1099,
		TRIM(s.Comment) AS COMMENT, 
		s.COMPANY_REG_NUMBER AS COMPANY_REG_NUMBER, 
		s.CONTACT  AS CONTACT,
		NULL  AS CONTROL_KEY,
		s.COVERAGE AS COVERAGE, 
		COALESCE(NULLIF(map_orig_curr.ORIG_CURR_CD,''),s.CURRENCY COLLATE DATABASE_DEFAULT) AS CURRENCY,
		NULL AS CURRENCY_DATE,
		map_claim.DT_LOSS_FROM    AS DATE_OF_LOSS,
		rs_direct_claim.PAYMENTDELIVERYTYPE AS DELIVERY,
		CONCAT(s.EMAIL, ' ' ,s.CC_EMAIL) AS EMAIL_NOTIFICATION,
		s.ENTERED_BY AS ENTERED_BY,
		COALESCE (NULLIF(s.ENTERED_ON,''),map_claim.DT_LAST_UPDT ) AS ENTERED_ON,
		REPLACE(REPLACE(s.IBAN,' ',''),'-','') AS IBAN, 
		NULL AS IFSC_CODE,  
        COALESCE (NULLIF(s.INSURER_NAME,''),map_plcy_direct.ASSRD_NAME COLLATE DATABASE_DEFAULT) AS INSURER_NAME,
		NULL AS INVOICE_NUMBER,   
		rs_direct_claim.MEDICAL_1099 AS MEDICAL_1099,
		s.NRIC AS NRIC,
		CASE WHEN ISNULL(s.NRIC,'')='' THEN 0
			 WHEN LEN(s.NRIC) = 9 AND PATINDEX('%[^A-Z]%',SUBSTRING(s.NRIC,1,1)) = 0  
                  AND PATINDEX('%[^0-9]%',SUBSTRING(s.NRIC,2,7)) = 0 
				  AND PATINDEX('%[^A-Z]%',SUBSTRING(s.NRIC,9,1)) = 0  
                  THEN 0
			      ELSE 1 
		END AS NRIC_ISVALID,
	    s.ORDER_ref   AS Order_Party_ref,  
        (CASE WHEN s.PARTIAL_FINAL ='1' THEN   'Final'        
	          WHEN s.PARTIAL_FINAL ='2' THEN   'P-Advanced payments'  
              WHEN s.PARTIAL_FINAL ='3' THEN   'P-Others'  
              WHEN s.PARTIAL_FINAL ='4' THEN   'P-Rescue fee' 
	          END) AS PARTIAL_FINAL, 
		map_payee.be_NAME AS PAYEE,
		s.PAYEE_BANK_DETAIL AS PAYEE_BANK_DETAILS,
		NULL AS PAYEE_NAME_2,
		NULL AS PAYEE_NAME_3,
		s.city AS PAYEE_CITY,
		s.PAYEE_CODE AS PAYEE_CODE,	 
		map_payee.PAYEE_CTRY AS PAYEE_COUNTRY,
		map_payee.PAYEE_LEGEL_NM AS PAYEE_LEGAL_NAME,
		NULL AS PAYEE_LEGAL_NAME_2,
		map_payee.PAYEE_ST AS PAYEE_STATE,
		map_payee.PAYEE_POST_CD AS PAYEE_ZIP,
		rs_direct_claim.TRN_AMT AS PAYEMENT_AMOUNT,
		s.PAYMENTMETHOD AS PAYMENT_METHOD_SRC, -- com
		COALESCE (NULLIF(s.PAYMENTMETHOD,''),rs_direct_claim.PAYMENTMETHOD COLLATE DATABASE_DEFAULT) AS PAYMENT_METHOD,
		s.SRC_PAYMENTMETHOD AS SRC_PaymentMethod,
		rs_direct_claim.PAYMENT_AUTH_DATE AS PAYMENT_PROCESS_DATE,
		s.PAYMENT_TYPE AS PAYMENT_TYPE,
		map_plcy_direct.PLCY_NBR AS POLICY_NUMBER, 
		NULL AS PRIMARY_ACCOUNT,
	    NULL AS REFERENCE,
		s.RESERVE_CATEGORY AS RESERVECATEGORY,
		s.SETTLEMENT_TYPE AS SETTLEMENT_TYPE, 
		NULL AS SORT_CODE,
		map_claim.clm_cd AS SUBCLAIM,
		s.SWIFT_CODE AS SWIFT_CODE,
		map_payee.PAYEE_TAX_ID AS TAX_ID,
	    s.REF AS THEIR_REFERENCE,
		s.TRANSACTION_TYPE AS TRANSACTION_TYPE, 
	    s.UEN  AS UEN,
	    s.SAP_UEN AS SAP_UEN,
		CASE WHEN ISNULL(s.SAP_UEN,'') ='' AND rs_direct_claim.PAYMENTMETHOD != 'UEN' THEN 0   
			 WHEN ISNULL(s.SAP_UEN,'') !=''  
			 AND LEN(s.SAP_UEN) = 9  AND PATINDEX('%[^0-9]%',SUBSTRING(s.SAP_UEN,1,8)) = 0 
		     AND PATINDEX('%[^A-Z]%',SUBSTRING(s.SAP_UEN,9,1)) = 0 THEN 0
             WHEN ISNULL(s.SAP_UEN,'') !=''  
			 AND LEN(s.SAP_UEN) = 10 AND ISDATE(LEFT(s.SAP_UEN, 4) + '0101') = 1
		     AND PATINDEX('%[^0-9]%',SUBSTRING(s.SAP_UEN,5,5)) = 0 
		     AND PATINDEX('%[^A-Z]%',SUBSTRING(s.SAP_UEN,10,1)) = 0 THEN 0
		     WHEN ISNULL(s.SAP_UEN,'') !=''  
			 AND LEN(s.SAP_UEN) = 10 AND SUBSTRING(s.SAP_UEN,1,1) = 'T'
		     AND PATINDEX('%[^0-9]%',SUBSTRING(s.SAP_UEN,2,2)) = 0 
             AND PATINDEX('%[^A-Z]%',SUBSTRING(s.SAP_UEN,4,2)) = 0   
			 AND PATINDEX('%[^0-9]%',SUBSTRING(s.SAP_UEN,6,4)) = 0 
             AND PATINDEX('%[^A-Z]%',SUBSTRING(s.SAP_UEN,10,1)) = 0 THEN 0
			 WHEN ISNULL(s.SAP_UEN,'') !=''  
			 AND LEN(s.SAP_UEN) = 10 AND SUBSTRING(s.SAP_UEN,1,1) = 'S'
		     AND PATINDEX('%[^0-9]%',SUBSTRING(s.SAP_UEN,2,2)) = 0 
             AND PATINDEX('%[^A-Z]%',SUBSTRING(s.SAP_UEN,4,2)) = 0   
			 AND PATINDEX('%[^0-9]%',SUBSTRING(s.SAP_UEN,6,4)) = 0 
             AND PATINDEX('%[^A-Z]%',SUBSTRING(s.SAP_UEN,10,1)) = 0 THEN 0
	         ELSE 1 
        END AS UEN_ISVALID,
		NULL AS VENDOR_NO,
		map_payee.PAYEE_VENDOR_TYPE AS VENDOR_TYPE,
		-- Additional fields
		rs_direct_claim.source_key AS SOURCE_KEY,
		rs_direct_claim.TRANSACTION_REFERENCE AS TRANSACTION_REFERENCE,
		rs_direct_claim.FDR_AuditNumber AS FDR_AUDITNUMBER,
	    INSERT_DATETIME=@INSERT_DATETIME,
		rs_direct_claim.accounting_period_date AS ACCOUNTING_PERIOD_DATE,
		s.CLM_TRN_HDR_CD AS CLM_TXN_HDR,
	    S.SEC_CD AS clm_sect_cd,
		s.CLM_TRN_AMT_CD AS clm_trn_amt_cd,
		ISNULL(CC.Country_code,'') AS Country_code,--Payee country
		rs_direct_claim.L01 as L01,
		CASE WHEN LEN(TRIM(map_payee.PAYEE_LEGEL_NM))>70 THEN '1' ELSE '0' END AS PAYEE_LENGTH_FLAG,
		CASE WHEN UPPER(TRIM(COALESCE(NULLIF(map_orig_curr.ORIG_CURR_CD,''),s.Currency COLLATE DATABASE_DEFAULT)))='SGD' AND rs_direct_claim.TRN_AMT <= '200000' AND CP_FLAG.SOURCE_SYSTEM_CODE IS NOT NULL
		      AND BSC.SWIFT_CODE IS NOT NULL THEN '1'
		      WHEN UPPER(TRIM(COALESCE(NULLIF(map_orig_curr.ORIG_CURR_CD,''),s.Currency COLLATE DATABASE_DEFAULT)))='AUD' AND rs_direct_claim.TRN_AMT <= '1000000' AND CP_FLAG.SOURCE_SYSTEM_CODE IS NOT NULL THEN '2'
			  ELSE '0'
		END AS CLAIM_PAYMENT_FLAG,
	    CASE WHEN SUBSTRING(rs_direct_claim.TRANSACTION_REFERENCE,1,1)='R' OR SUBSTRING(rs_direct_claim.TRANSACTION_REFERENCE,1,1)='C'
		     THEN 'Y'
			 ELSE 'N' 
	    END AS REV_CORR_FLAG,
	    CASE WHEN ISNULL(S.IBAN,'')!='' THEN SUBSTRING(ISNULL(S.IBAN,''), 1, 2)
		     ELSE NULL 
	    END AS BANK_COUNTRY_IBAN
		,ISNULL(BSC.BANK_CODE,'') AS BSC_BANK_CODE
		 ,ISNULL(BSC.SWIFT_CODE,'') AS BSC_SWIFT_CODE
FROM	
		
		EDW_PREPROD.whsusr.RS_DIRECT_CLAIM rs_direct_claim WITH (NOLOCK)
		INNER JOIN EDW_PREPROD.DBO.MAP_POLICY_DIRECT map_plcy_direct ON map_plcy_direct.BE_ID = rs_direct_claim.DIRECT_MSTR_PLCY_OID 
		INNER JOIN EDW_PREPROD.dbo.map_claim_edw  map_claim ON rs_direct_claim.CLM_SECT_OID = map_claim.BE_ID
		INNER JOIN edw_preprod.dbo.ATT_PAYEE_EDW map_payee ON rs_direct_claim.payee_oid = map_payee.be_id 
		INNER JOIN EDW_PREPROD.dbo.MAP_ORIGINAL_CURRENCY map_orig_curr ON map_orig_curr.BE_ID = rs_direct_claim.ORIG_ORIG_CURR_OID
		LEFT OUTER JOIN ETL.dbo.day d ON rs_direct_claim.ENTRY_DATE_DAY__OID = d.be_id
		LEFT OUTER JOIN EDW_PREPROD.[cognos].[att_claim_payment_authori] auth ON rs_direct_claim.claim_payment_auth_oid = auth.old_be_id AND auth.end_date = '9999-12-31'
	    LEFT OUTER JOIN EDW_PREPROD.[cognos].[att_clm_sect] cs on cs.old_be_id = rs_direct_claim.CLM_SECT_OID AND cs.end_date = '9999-12-31' 
		LEFT OUTER JOIN source_query s ON s.CLM_TRN_HDR_CD = rs_direct_claim.TRANSACTION_REFERENCE COLLATE DATABASE_DEFAULT
	         AND cs.clm_sect_cd=S.SEC_CD COLLATE DATABASE_DEFAULT 
        LEFT OUTER JOIN EDW_PREPROD.DBO.Country_code CC
	         ON CC.Country = map_payee.PAYEE_CTRY COLLATE DATABASE_DEFAULT 
	    LEFT OUTER JOIN T_CLAIM_PAYMENT_FLAG CP_FLAG ON CP_FLAG.SOURCE_SYSTEM_CODE = s.SRC_PaymentMethod 
		AND rs_direct_claim.L01 = CP_FLAG.L01 AND COALESCE(NULLIF(map_orig_curr.ORIG_CURR_CD,''),s.CURRENCY COLLATE DATABASE_DEFAULT) = CP_FLAG.PAYMENT_CURRENCY
		LEFT OUTER JOIN [EDW_PREPROD].[DBO].BANKS_SWIFT_CODES BSC ON s.SWIFT_CODE = BSC.SWIFT_CODE COLLATE DATABASE_DEFAULT
		
WHERE  
		1 = 1 
		AND rs_direct_claim.source_key IN ('17') --AND map_plcy_direct.source_key IN ('6') 
		AND OUTSTANDING_PAYMENT_OID='508678' AND rs_direct_claim.RI_ATTACHMENT_SEQUENCE_OI='508699' --and map_plcy_direct.plcy_nbr='CHK24PVRA00503' 
		AND rs_direct_claim.is_procede IS NULL
		--AND rs_direct_claim.accounting_period_date=@accounting_period 
		AND rs_direct_claim.accounting_period_date >='2024-01-01 00:00:00.000' AND rs_direct_claim.accounting_period_date   <='2025-03-01 00:00:00.000'
	    --AND NOT EXISTS (
			--SELECT 1
			--FROM dbo.Claim_Payment_Bank_Info cp
			--WHERE cp.FDR_AuditNumber = rs_direct_claim.FDR_AuditNumber AND SOURCE_KEY='17')
)tgt
LEFT OUTER JOIN EDW_PREPROD.DBO.IBAN_RULES IB ON tgt.BANK_COUNTRY_IBAN=IB.BANK_COUNTRY COLLATE DATABASE_DEFAULT
)
,
wrk_bp AS
-- Join with Swift Ref on Bank Key and Swift Code to extract Bank Country
(
SELECT  tgt.AUDIT_NUMBER,
		TRIM(ISNULL(swift_ref.[Bank Country/Region],''))  AS BANK_COUNTRY,
		tgt.SWIFT_CODE AS SWIFT_CODE,
		CASE 	WHEN swift_ref.[Bank Key] IS NOT NULL THEN TRIM(tgt.SAP_ABA2) + REPLICATE('X', 11 - LEN(TRIM(tgt.SAP_ABA2) )) 
				ELSE tgt.SAP_ABA2 END AS SAP_ABA,
		swift_ref.[Bank key] AS Swift_Bank_key,
		tgt.SOURCE_KEY AS SOURCE_KEY,
		tgt.PAYEE_COUNTRY_CODE
FROM tgt 
LEFT OUTER JOIN [EDW_PREPROD].[dbo].[SwiftRef] swift_ref ON 
	 (TRIM(swift_ref.[Bank key]))= TRIM(tgt.SAP_ABA2) + REPLICATE('X', 11 - LEN(TRIM(tgt.SAP_ABA2) )) COLLATE DATABASE_DEFAULT
AND TRIM(swift_ref.[Swift/BIC]) = TRIM(tgt.SAP_ABA2) + REPLICATE('X', 11 - LEN(TRIM(tgt.SAP_ABA2) )) COLLATE DATABASE_DEFAULT
AND TRIM(ISNULL(swift_ref.[Bank Country/Region], '')) = tgt.PAYEE_COUNTRY_CODE
)
,
bp_dups AS 
-- Logic to check duplicates on Swift Ref
(
SELECT 	COUNT(*) AS CNT,ISNULL(AUDIT_NUMBER,'') AS AUDIT_NUMBER,
		ISNULL(wrk_bp.SWIFT_CODE,'') AS SWIFT_CODE
FROM wrk_bp
GROUP BY ISNULL(AUDIT_NUMBER,''),ISNULL(wrk_bp.SWIFT_CODE,'')  HAVING COUNT(*) > 1
)
,
tgt_final AS
-- Check for missing Bank key / duplicate Bank Country on Swift Ref
(  
SELECT tgt.*,
        bp.BANK_COUNTRY,
		CASE WHEN  bp_dups.Audit_Number IS NOT NULL AND bp_dups.CNT > 1   
			  THEN 'D' 
			  END AS  DUPLICATE_FLAG, 
        CASE WHEN  bp.SOURCE_KEY IS NOT NULL AND  ISNULL(bp.Swift_Bank_key,'') =''     
			  THEN 'M' 
			  END AS MISSING_FLAG,
		bp.SAP_ABA AS SAP_ABA	  
FROM tgt
LEFT OUTER JOIN wrk_bp bp ON  bp.AUDIT_NUMBER = tgt.AUDIT_NUMBER
LEFT OUTER JOIN bp_dups  ON bp_dups.AUDIT_NUMBER = tgt.AUDIT_NUMBER
)
,
T1 AS 
-- SAP Payment Method that do not have criteria for Bank Country 
(
SELECT *,'1' AS FLAG FROM [EDW_PREPROD].[DBO].[SAP_PAYMENT_CODES] WHERE SOURCE_KEY='17' AND RECIPIENT_BANK_COUNTRY_EXCLUSION='N' AND RECIPIENT_BANK_COUNTRY=''
)
,
T2 AS
-- SAP Payment Method that do have criteria for certain Bank Country
(
SELECT *,'2' AS FLAG FROM [EDW_PREPROD].[DBO].[SAP_PAYMENT_CODES] WHERE SOURCE_KEY='17' AND RECIPIENT_BANK_COUNTRY_EXCLUSION='N' AND RECIPIENT_BANK_COUNTRY!=''
)
,
T3 AS
-- SAP Payment Method that do have criteria except for certain Bank Country 
(
SELECT *,'3' AS FLAG FROM [EDW_PREPROD].[DBO].[SAP_PAYMENT_CODES] WHERE SOURCE_KEY='17' AND RECIPIENT_BANK_COUNTRY_EXCLUSION='Y'  
)

INSERT INTO [EDW_PREPROD].[dbo].[CLAIM_PAYMENT_BANK_INFO]
		   ([ABA_NUMBER]
		   ,[ACCOUNT_NAME]
		   ,[ACCOUNT_NUMBER]
		   ,[ACCOUNT_TYPE]
		   ,[ADDRESS]
		   ,[ALTERNATE_CLAIM]
		   ,[APPROVAL_STATUS]
		   ,[ATTORNEY_1099]
		   ,[AUDIT_NUMBER]
		   ,[AUDIT_NUMBER_SRC]  
		   ,[AUTHORIZED_BY]
		   ,[AUTHORIZED_ON]
	       ,[BANK_COUNTRY]
		   ,[BANK_NAME]
		   ,[BANK_ACCOUNT_NUMBER]
	       ,[BANK_ACCOUNT_NUMBER_ORIGINAL]
		   ,[BANK_BRANCH]
		   ,[BANK_CODE]
		   ,[BANK_BRANCH_CODE]
		   ,[BRANCH]
		   ,[Broker_code]
		   ,[BSB]
		   ,[CARRIER]
		   ,[CLAIM_NUMBER]
		   ,[CLAIM_PAYMENT_FLAG]
		   ,[CLAIM_TRANS_DESCRIPTION]
		   ,[CLAIMANT]
		   ,[CLAIMANT_OTHER_INCOME_1099]
		   ,[COMMENT]
		   ,[COMPANY_REG_NUMBER]
		   ,[CONTACT]
		   ,[CONTROL_KEY]
		   ,[COVERAGE]
		   ,[CURRENCY]
		   ,[CURRENCY_DT]
		   ,[DATE_OF_LOSS]
		   ,[DELIVERY]
		   ,[EMAIL_NOTIFICATION]
		   ,[ENTERED_BY]
		   ,[ENTERED_ON]
	       ,[FLAG]
		   ,[IBAN]
		   ,[IFSC_CODE]
		   ,[INSURER_NAME]
		   ,[INVOICE_NUMBER]
		   ,[MEDICAL_1099]
		   ,[NRIC]
		   ,[ORDER_PARTY_REF]
		   ,[PARTIAL_FINAL]
		   ,[PAYEE]
		   ,[PAYEE_BANK_DETAILS]
		   ,[PAYEE_NAME_2]
		   ,[PAYEE_NAME_3]
		   ,[PAYEE_CITY]
		   ,[PAYEE_CODE]
		   ,[PAYEE_COUNTRY]
		   ,[PAYEE_LEGAL_NAME]
		   ,[PAYEE_LEGAL_NAME_2]
		   ,[PAYEE_STATE]
		   ,[PAYEE_ZIP]
		   ,[PAYMENT_AMOUNT]
		   ,[PAYMENT_METHOD]
		   ,[PAYMENT_PROCESS_DATE]
		   ,[PAYMENT_TYPE]
		   ,[POLICY_NUMBER]
		   ,[PRIMARY_ACCOUNT]
		   ,[REFERENCE]
		   ,[RESERVECATEGORY]
	       ,[SAP_ABA]
		   ,[SAP_PAYMENT_METHOD]
	       ,[SAP_UEN]
		   ,[SETTLEMENT_TYPE]
		   ,[SORT_CODE]
		   ,[SUBCLAIM]
		   ,[SWIFT_CODE]
		   ,[TAX_ID]
		   ,[THEIR_REFERENCE]
		   ,[TRANSACTION_TYPE]
		   ,[UEN]
		   ,[VENDOR_NO]
		   ,[VENDOR_TYPE]		   
		   ,[SOURCE_KEY]
		   ,[TRANSACTION_REFERENCE]
		   ,[FDR_AUDITNUMBER]
		   ,[INSERT_DATETIME]
		   ,[ACCOUNTING_PERIOD_DATE]
		   ,[CLM_TXN_HDR]
		   ,[CLM_SECT_CD] 
		   ,[CLM_TRN_AMT_CD]   
	       ,[L01]
		   ,[Error_code]
		   ,[Error_DESC]
	       ,[SRC_PAYMENT_METHOD]
	) 

 
SELECT 	tgt.ABA_NUMBER,
		tgt.ACCOUNT_NAME, 
		tgt.ACCOUNT_NUMBER,                          
	    tgt.ACCOUNT_TYPE,
		tgt.ADDRESS,
		tgt.ALTERNATE_CLAIM,
		tgt.APPROVAL_STATUS,
		tgt.ATTORNEY_1099,
		tgt.AUDIT_NUMBER,
	    tgt.AUDIT_NUMBER_SRC,
		tgt.AUTHORIZED_BY,
		tgt.AUTHORIZED_ON,
	    tgt.BANK_COUNTRY_UPDT,
		tgt.BANK_NAME, 
		tgt.BANK_ACCOUNT_NUMBER_UPDT_P, 
		tgt.BANK_ACCOUNT_NUMBER_Original,
		tgt.BANK_BRANCH,
	    tgt.BSC_BANK_CODE AS BANK_CODE,
	    tgt.BANK_BRANCH_CODE,
	    tgt.BRANCH,
	    tgt.Broker_code,
		tgt.BSB,
		tgt.CARRIER,
		tgt.CLAIM_NUMBER,
		tgt.CLAIM_PAYMENT_FLAG,
		tgt.CLAIM_TRANSACTION_DESCRIPTION,
		tgt.CLAIMANT,
		tgt.Claimant_Other_Income_1099,
		tgt.COMMENT, 
		tgt.COMPANY_REG_NUMBER, 
		tgt.CONTACT,
		tgt.CONTROL_KEY,
		tgt.COVERAGE, 
		tgt.CURRENCY,
		tgt.CURRENCY_DATE,
		tgt.DATE_OF_LOSS,
		tgt.DELIVERY,
		tgt.EMAIL_NOTIFICATION,
		tgt.ENTERED_BY,
		tgt.ENTERED_ON,
		tgt.FLAG,
	    tgt.IBAN, 
		tgt.IFSC_CODE,  
		tgt.INSURER_NAME,
	    tgt.INVOICE_NUMBER,   
		tgt.MEDICAL_1099,
		tgt.NRIC,
	    tgt.Order_Party_ref,
	    tgt.PARTIAL_FINAL, 
		tgt.PAYEE,
		tgt.PAYEE_BANK_DETAILS,
		tgt.PAYEE_NAME_2,
		tgt.PAYEE_NAME_3,
		tgt.PAYEE_CITY,
		tgt.PAYEE_CODE,	 
		tgt.PAYEE_COUNTRY,
		tgt.PAYEE_LEGAL_NAME,
		tgt.PAYEE_LEGAL_NAME_2,
		tgt.PAYEE_STATE,
		tgt.PAYEE_ZIP,
		tgt.PAYEMENT_AMOUNT,
		tgt.PAYMENT_METHOD,
		tgt.PAYMENT_PROCESS_DATE,
		tgt.PAYMENT_TYPE,
		tgt.POLICY_NUMBER, 
		tgt.PRIMARY_ACCOUNT,
	    tgt.REFERENCE,
		tgt.RESERVECATEGORY,
	    tgt.SAP_ABA_UPDT,
	    CASE WHEN (tgt.BANK_ACCT_Error_Code !=0 ) THEN 'Z'
             ELSE tgt.SAP_PAYMENT_METHOD_UPDT_NEW
		END AS SAP_PAYMENT_METHOD,
	    tgt.SAP_UEN,
		tgt.SETTLEMENT_TYPE,  
	    tgt.SORT_CODE,
		tgt.SUBCLAIM,
		tgt.SWIFT_CODE,
		tgt.TAX_ID,
	    tgt.THEIR_REFERENCE,
		tgt.TRANSACTION_TYPE, 
	    tgt.UEN,
		tgt.VENDOR_NO,
		tgt.VENDOR_TYPE,
		-- Additional fields
		tgt.SOURCE_KEY,
		tgt.TRANSACTION_REFERENCE,
		tgt.FDR_AUDITNUMBER,
	    INSERT_DATETIME ,
		tgt.ACCOUNTING_PERIOD_DATE,
		tgt.CLM_TXN_HDR,
	    tgt.clm_sect_cd,
		tgt.clm_trn_amt_cd,
	    tgt.L01,
        CASE WHEN tgt.BANK_ACCT_Error_Code !=0 THEN tgt.BANK_ACCT_Error_Code
                  ELSE tgt.Error_Code_UPDT_NEW 
	    END AS Error_code,
        CASE WHEN tgt.BANK_ACCT_Error_Code !=0 THEN 'BANK_ACCOUNT_NUMBER'+' '+vr_bank_acc.[DESC] 
				  ELSE vr.[DESC]  
		END AS Error_DESC,
	    tgt.SRC_PaymentMethod AS SRC_PAYMENT_METHOD
FROM 
	(
		SELECT 
				tgt.*,

				/* SAP Bank Account Number validation logic*/			
		
	  
	             CASE 	WHEN tgt.LNBKN <> 0 AND ISNULL(tgt.BANK_ACCOUNT_NUMBER_UPDT_P,'')!='' AND ISNULL(TGT.SAP_PAYMENT_METHOD,'')!=''
						THEN dbo.BANK_ATT_VALIDATIONS (tgt.LNBKN,tgt.BANK_COUNTRY_UPDT,tgt.PRBKN,tgt.BANK_ACCOUNT_NUMBER_UPDT_P) 
						ELSE 0 END AS BANK_ACCT_Error_Code,

				/*	  
				Derive updated SAP payment method and error code based on business rules:
				1. If SAP_PAYMENT_METHOD is blank, both SAP_ABA and Bank Account Number are present and Bank key is neither missing / duplicate on swift ref, then set SAP payment method to 'T' and error code to '0'.
				2. If SAP_PAYMENT_METHOD is blank, both SAP_ABA and Bank Account Number are present, and Bank key is missing on swiftref, then set error code to '12'.
				3. If SAP_PAYMENT_METHOD is blank, both SAP_ABA and Bank Account Number are present, and Bank key is duplicate on swiftref, then set error code to '18'.
				4. Otherwise, retain previous values.	
				*/
				
	    		
				CASE 	WHEN ISNULL(tgt.SAP_PAYMENT_METHOD_UPDT,'') ='' AND ISNULL(tgt.BANK_ACCOUNT_NUMBER_UPDT_P,'') != '' 
						AND  ISNULL(tgt.SAP_ABA_UPDT,'') != '' AND  ISNULL(tgt.MISSING_FLAG,'') != 'M' and ISNULL(tgt.DUPLICATE_FLAG,'') != 'D' THEN 'T'
						ELSE tgt.SAP_PAYMENT_METHOD_UPDT 
				END AS SAP_PAYMENT_METHOD_UPDT_NEW
				,CASE 	WHEN ISNULL(tgt.SAP_PAYMENT_METHOD_UPDT,'') ='' AND ISNULL(tgt.BANK_ACCOUNT_NUMBER_UPDT_P,'') !='' 
						AND  ISNULL(tgt.SAP_ABA_UPDT,'') != ''  AND  ISNULL(tgt.MISSING_FLAG,'') != 'M' and ISNULL(tgt.DUPLICATE_FLAG,'') != 'D' THEN '0'
						WHEN ISNULL(tgt.SAP_PAYMENT_METHOD_UPDT,'') ='' AND ISNULL(tgt.BANK_ACCOUNT_NUMBER_UPDT_P,'') != '' 
						AND  ISNULL(tgt.SAP_ABA_UPDT,'') != ''  AND  ISNULL(tgt.MISSING_FLAG,'') = 'M' THEN '12'
						WHEN ISNULL(tgt.SAP_PAYMENT_METHOD_UPDT,'') ='' AND ISNULL(tgt.BANK_ACCOUNT_NUMBER_UPDT_P,'') != '' 
						AND  ISNULL(tgt.SAP_ABA_UPDT,'') != ''  AND ISNULL(tgt.DUPLICATE_FLAG,'') = 'D' THEN '18'
						ELSE tgt.Error_Code_UPDT 
				END AS Error_Code_UPDT_NEW
		FROM 
			(
                SELECT   
						tgt.*,
                        VC.PRBLZ,
		                VC.PRBKN,
		                VC.PRBKS,
		                VC.LNBKS,
		                VC.LNBLZ,
			            VC.LNBKN,
		                tgt.SAP_ABA AS SAP_ABA_UPDT,
			   
						/* zeros Padding to Bank Account Number for those countries which having rule for exact length */
	 
			            CASE 	WHEN VC.LNBKN <>0 AND ISNULL(tgt.BANK_ACCOUNT_NUMBER_UPDT_1,'') != '' AND LEN(tgt.BANK_ACCOUNT_NUMBER_UPDT_1) <= VC.LNBKN AND VC.PRBKN  IN ('3','4','7','8')
								THEN RIGHT(REPLICATE('0', VC.LNBKN ) + tgt.BANK_ACCOUNT_NUMBER_UPDT_1, VC.LNBKN) 			     
								ELSE tgt.BANK_ACCOUNT_NUMBER_UPDT_1
								END AS BANK_ACCOUNT_NUMBER_UPDT_P, 
                        CASE 	WHEN tgt.SAP_PAYMENT_METHOD !='Z' AND tgt.SAP_PAYMENT_METHOD != ''  AND ISNULL(tgt.BANK_COUNTRY_UPDT,'') COLLATE DATABASE_DEFAULT = '' THEN 'Z' 
								ELSE tgt.SAP_PAYMENT_METHOD   
								END AS SAP_PAYMENT_METHOD_UPDT ,
                        CASE 	WHEN tgt.SAP_PAYMENT_METHOD !='Z' AND  tgt.SAP_PAYMENT_METHOD != ''  AND ISNULL(tgt.BANK_COUNTRY_UPDT,'') COLLATE DATABASE_DEFAULT = '' THEN '17' 
								ELSE tgt.Error_Code 
								END AS Error_Code_UPDT
 
                FROM 
					(	-- Extract SAP Payment method and Bank country
                        SELECT  
		                        tgt.*,
		                        CASE 	WHEN CAST(tgt.PAYEMENT_AMOUNT AS DECIMAL(30,2)) < 0 THEN ''
										WHEN REV_CORR_FLAG='Y' THEN ''
										WHEN tgt.PAYMENT_METHOD IN ('GST PAYABLE','GST RECOVERABLE') THEN ''
										WHEN tgt.BANK_ACCOUNT_NUMBER IS NULL AND UPPER(tgt.SRC_PaymentMethod) IN ('112','114')  THEN 'Z' COLLATE DATABASE_DEFAULT  -- where bank account# is missing for wire
										WHEN tgt.NRIC_ISVALID = 1 THEN 'Z'
										WHEN tgt.UEN_ISVALID  = 1 THEN 'Z'
										WHEN T1.SOURCE_KEY IS NOT NULL THEN T1.PAYMENT_METHOD COLLATE DATABASE_DEFAULT   -- where country is not needed for PM
										WHEN T2.SOURCE_KEY IS NOT NULL THEN T2.PAYMENT_METHOD COLLATE DATABASE_DEFAULT   -- where country is needed and we have country
										WHEN T3.SOURCE_KEY IS NOT NULL AND ISNULL(tgt.BANK_COUNTRY_UPDT,'') COLLATE DATABASE_DEFAULT  !='' THEN  T3.PAYMENT_METHOD COLLATE DATABASE_DEFAULT  -- where country is needed and we have non country
										WHEN ISNULL(tgt.BANK_COUNTRY_UPDT,'') COLLATE DATABASE_DEFAULT ='' THEN 'Z'
										ELSE 'Z' -- which are not paid by SAP
										END AS SAP_PAYMENT_METHOD, 
		                        CASE 	WHEN CAST(tgt.PAYEMENT_AMOUNT AS DECIMAL(30,2)) < 0 THEN '0'
										WHEN REV_CORR_FLAG='Y' THEN '0'
										WHEN tgt.PAYMENT_METHOD IN ('GST PAYABLE','GST RECOVERABLE') THEN '0'
										WHEN tgt.BANK_ACCOUNT_NUMBER IS NULL AND UPPER(tgt.SRC_PaymentMethod) IN ('112','114')  THEN '11' COLLATE DATABASE_DEFAULT  -- where bank account# is missing for wire
										WHEN tgt.NRIC_ISVALID = 1 THEN '15'
										WHEN tgt.UEN_ISVALID  = 1 THEN '16'
										WHEN T1.SOURCE_KEY IS NOT NULL THEN '0'
										WHEN T2.SOURCE_KEY IS NOT NULL THEN  '0'
										WHEN T3.SOURCE_KEY IS NOT NULL AND ISNULL(tgt.BANK_COUNTRY_UPDT,'')COLLATE DATABASE_DEFAULT !='' THEN  '0'
										WHEN ISNULL(tgt.BANK_COUNTRY_UPDT,'') COLLATE DATABASE_DEFAULT ='' THEN '17'
										ELSE '13' -- which are not paid by SAP
										END AS Error_code
		                        ,COALESCE(T1.FLAG,T2.FLAG,T3.FLAG) AS FLAG
		                        ,COALESCE(T1.CLAIM_PAYMENT_FLAG,T2.CLAIM_PAYMENT_FLAG,T3.CLAIM_PAYMENT_FLAG) AS CLAIM_FLAG
		                        ,SUBSTRING(tgt.BANK_ACCOUNT_NUMBER_UPDT, PATINDEX('%[^0]%', tgt.BANK_ACCOUNT_NUMBER_UPDT), LEN(tgt.BANK_ACCOUNT_NUMBER_UPDT)) AS BANK_ACCOUNT_NUMBER_UPDT_1
		                        
	                    FROM 
							(
	                            SELECT 
										tgt.*, 
	                                    CASE 	WHEN (ISNULL(tgt.NRIC,'') != '' OR ISNULL(tgt.UEN,'') != '') THEN 'SG'
										        WHEN ISNULL(tgt.BANK_COUNTRY,'') = '' --AND ISNULL(tgt.SAP_ABA,'')='' AND SRC_PaymentMethod IN ('111','116','115','122','113') 
										             AND SRC_PaymentMethod NOT IN ('112','114') 
												THEN PAYEE_COUNTRY_CODE COLLATE DATABASE_DEFAULT
												ELSE tgt.BANK_COUNTRY 
												END AS BANK_COUNTRY_UPDT
		                        FROM tgt_final tgt 
		                       
	                        ) AS tgt

	                        LEFT OUTER JOIN T1 	ON UPPER(TRIM(ISNULL(tgt.L01,''))) = UPPER(TRIM(ISNULL(T1.L01,''))) 
											AND CAST(tgt.SOURCE_KEY AS VARCHAR) = CAST(T1.SOURCE_KEY AS VARCHAR)
											AND UPPER(ISNULL(CAST(tgt.SRC_PaymentMethod AS VARCHAR),''))COLLATE DATABASE_DEFAULT = UPPER(TRIM(ISNULL(T1.SOURCE_SYSTEM_CODE,''))) COLLATE DATABASE_DEFAULT  
											AND UPPER(TRIM(ISNULL(tgt.CURRENCY,'')))COLLATE DATABASE_DEFAULT = UPPER(COALESCE(TRIM(NULLIF(T1.PAYMENT_CURRENCY,'')),TRIM(ISNULL(tgt.CURRENCY,''))))COLLATE DATABASE_DEFAULT
	                        LEFT OUTER JOIN T2 	ON UPPER(TRIM(ISNULL(tgt.L01,''))) = UPPER(TRIM(ISNULL(T2.L01,'')))
											AND CAST(tgt.SOURCE_KEY AS VARCHAR) = CAST(T2.SOURCE_KEY AS VARCHAR)
											AND UPPER(ISNULL(CAST(tgt.SRC_PaymentMethod AS VARCHAR),''))= UPPER(TRIM(ISNULL(T2.SOURCE_SYSTEM_CODE,'')))
											AND UPPER(TRIM(ISNULL(tgt.CURRENCY,''))) = UPPER(COALESCE(TRIM(NULLIF(T2.PAYMENT_CURRENCY,'')),TRIM(ISNULL(tgt.CURRENCY,''))))
											AND ISNULL(tgt.BANK_COUNTRY_UPDT,'')  = ISNULL(T2.RECIPIENT_BANK_COUNTRY,'') COLLATE DATABASE_DEFAULT 
											AND ISNULL(tgt.CLAIM_PAYMENT_FLAG,'0') = ISNULL(NULLIF(T2.CLAIM_PAYMENT_FLAG,''),'0')
	                        LEFT OUTER JOIN T3 	ON UPPER(TRIM(ISNULL(tgt.L01,'')))= UPPER(TRIM(ISNULL(T3.L01,'')))
											AND CAST(tgt.SOURCE_KEY AS VARCHAR) = CAST(T3.SOURCE_KEY AS VARCHAR)
											AND UPPER(ISNULL(CAST(tgt.SRC_PaymentMethod AS VARCHAR),'')) = UPPER(TRIM(ISNULL(T3.SOURCE_SYSTEM_CODE,'')))
											AND UPPER(TRIM(ISNULL(tgt.CURRENCY,''))) = UPPER(COALESCE(TRIM(NULLIF(T3.PAYMENT_CURRENCY,'')),TRIM(ISNULL(tgt.CURRENCY,''))))
	                ) tgt 
	                LEFT OUTER JOIN EDW_PREPROD.dbo.CLAIM_PAYMENT_VALIDATION_CODES VC
                    ON ISNULL(tgt.BANK_COUNTRY,'') = ISNULL(VC.LAND1,'') COLLATE DATABASE_DEFAULT
	        )tgt
    ) tgt 
    LEFT OUTER JOIN EDW_PREPROD.DBO.CLAIM_PAYMENT_VALIDATION_Rules vr
         ON tgt.Error_Code_UPDT_NEW = vr.rule_no 
    LEFT OUTER JOIN EDW_PREPROD.DBO.CLAIM_PAYMENT_VALIDATION_Rules vr_bank_acc
         ON tgt.PRBKN = vr_bank_acc.rule_no


Print '**** Ebao Data loading completed****'	
	 				
		/*Gather info for etl_controller*/
			
		--SET @vn_rows_processed = ROWCOUNT_BIG()
		SELECT @vn_rows_processed = COUNT(*)
		FROM [EDW_PREPROD].[dbo].[Claim_Payment_Bank_Info] (NOLOCK)
		WHERE Insert_Datetime >=@vdt_process_start_datetime
		SET @vn_last_processed_event_id = SCOPE_IDENTITY()
		SET @vdt_process_end_datetime = CURRENT_TIMESTAMP
		SELECT  @vn_max_event_id = ISNULL(@vn_last_processed_event_id,@vn_max_event_id)
										 
		SELECT  @vdt_data_datetime = ( SELECT sql_date
									   FROM   ETL.dbo.day
									   WHERE  today = 1
									 )    

		/*Update etl_controller:*/
					   
		EXEC ETL.dbo.update_etl_controller @ps_process_name = @vs_process_name,
			@pn_rows_processed = @vn_rows_processed,
			@pdt_data_datetime = @vdt_data_datetime,
			@pdt_process_start_datetime = @vdt_process_start_datetime,
			@pdt_process_end_datetime = @vdt_process_end_datetime,
			@pn_error_number = @vn_error, @ps_comment = NULL,
			@pn_max_processed_event_id = @vn_max_event_id						
						

	END TRY

	BEGIN CATCH
		
		IF @@TRANCOUNT > 0
			BEGIN
				ROLLBACK TRANSACTION;
			END

		SET @vdt_process_end_datetime = CURRENT_TIMESTAMP

		SET @vs_user_message = 'Error: Loading destination_table_name between '
			+ CAST(@vn_last_processed_event_id + 1 AS VARCHAR) + ' and '
			+ CAST(@vn_max_event_id AS VARCHAR) + '.'

		/*Update etl_controller:*/

		EXEC ETL.dbo.update_etl_controller @ps_process_name = @vs_process_name,
			@pn_rows_processed = @vn_rows_processed,
			@pdt_process_start_datetime = @vdt_process_start_datetime,
			@pdt_data_datetime = @vdt_data_datetime,
			@pdt_process_end_datetime = @vdt_process_end_datetime,
			@pn_error_number = @vn_error, @ps_comment = @vs_user_message,
			@pn_max_processed_event_id = @vn_max_event_id
			
		/*Log error in error_log table */

		EXEC ETL.dbo.insert_error_log @process_name = @vs_process_name,
			@object_name = @vs_object_name, @user_message = @vs_user_message,
			@status = 0, @remedy = 'Contact EDW team'

		/*Raise error to SQL Agent*/

		SET @vs_user_message = ERROR_MESSAGE();
		SET @vn_error_severity = ERROR_SEVERITY();
		SET @vn_error_state = ERROR_STATE();

		RAISERROR ( @vs_user_message, @vn_error_severity, @vn_error_state )

	END CATCH	
