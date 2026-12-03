-- Database: EDW_PREPROD
-- Schema: dbo
-- Procedure: sp_claim_payment_bank_info_premium_labuan


-- [dbo].[sp_claim_payment_bank_info_premium_labuan '2025-01-01'  
CREATE  PROCEDURE [dbo].[sp_claim_payment_bank_info_premium_labuan]
(@accounting_period_date Date  )
AS

/*****************************************************************************
**		Name:	dbo.sp_claim_payment_bank_info_premium_labuan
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
	set @accounting_period=cast(@accounting_period_date as DATETIME)

	-- record process
	DECLARE @INSERT_DATETIME DATETIME
	set @INSERT_DATETIME=GETDATE()
	
	BEGIN TRY 
		
Print '******************* Premium LABUAN Data loading started *******************'


;WITH source_query AS 
-- Extract Banking attributes from Source 
(
SELECT
		LTRIM(RTRIM(c13.claim)) + '-' + 'GP' + '-' + LTRIM(RTRIM(CONVERT(VARCHAR(10), c13.clmant))) + '-' 
		+ LTRIM(RTRIM(CONVERT(VARCHAR(10), c13.clitem))) + '-' + LTRIM(RTRIM(c13.cpc_cd)) + '-'
		+ LTRIM(RTRIM(c13.trnty1)) + '-' + LTRIM(RTRIM(c13.branch)) + '-' + LTRIM(RTRIM(c13.docno)) AS CLM_TRN_HDR_CD ,
	    CASE WHEN c12.loss = ' ' THEN CONVERT(VARCHAR(50), LTRIM(RTRIM(c10.claim))) + '-'
                 + CONVERT(VARCHAR(10), LTRIM(RTRIM(c12.clmant))) + '-' + 'X' + '-' + 'X' + '-'
                 + CONVERT(VARCHAR(10), LTRIM(RTRIM(c12.clitem)))
             WHEN c12.loss2 = ' ' THEN CONVERT(VARCHAR(50), LTRIM(RTRIM(c10.claim))) + '-'
                 + CONVERT(VARCHAR(10), LTRIM(RTRIM(c12.clmant))) + '-'
                 + CONVERT(VARCHAR(10), LTRIM(RTRIM(c12.loss))) + '-' + 'X' + '-'
                 + CONVERT(VARCHAR(10), LTRIM(RTRIM(c12.clitem)))
              ELSE CONVERT(VARCHAR(50), LTRIM(RTRIM(c10.claim))) + '-'
                   + CONVERT(VARCHAR(10), LTRIM(RTRIM(c12.clmant))) + '-'
                   + CONVERT(VARCHAR(10), LTRIM(RTRIM(c12.loss))) + '-'
                   + CONVERT(VARCHAR(10), LTRIM(RTRIM(c12.loss2))) + '-'
                   + CONVERT(VARCHAR(10), LTRIM(RTRIM(c12.clitem)))
              END AS SEC_CD,
		'1' AS CLM_TRN_AMT_CD , 
        c20.name AS ACCOUNT_NAME, 
		c20.acno AS ACCOUNT_NUMBER,  
		TRIM(COALESCE(TRIM(c20.addr1),'') + ' ' + COALESCE(TRIM(c20.addr2),'') + ' ' + COALESCE(TRIM(c20.addr3),'') + ' ' + COALESCE(TRIM(c20.addr4),'')) AS ADDRESS,
		c13.releas AS APPROVAL_STATUS_CD,
		CASE WHEN c13.releas = 1 THEN 'APPROVED' ELSE 'PENDING' END AS APPROVAL_STATUS,
		c20.relid AS AUTHORIZED_BY_ID,
		Auth.premium_user_name AS AUTHORIZED_BY_NAME,
		CAST(c20.reldat AS DATETIME) AS AUTHORIZED_ON,
		x81.fulbank AS AW_BANK_ACCOUNT_NUMBER,
		c20.bankno AS BANK_NUM, 
		x81.bankna AS BANK_NAME, 
		NULL AS BANK_ACCOUNT_NAME,  
		NULL AS BANK_ACCOUNT_NUMBER,   
		c13.branch AS BRANCH, 
		NULL AS BANK_CODE, 
		NULL AS BANK_CODE_DESC, 
		NULL AS BANK_BRANCH_CODE, 
		NULL AS BANK_CODE_BRANCH, 
		NULL AS BANK_CODE_DESC_BRANCH, 
		NULL AS BENEFICIARY_ADDRESS, 
		c10.claim AS CLAIM,
		TRIM(COALESCE(TRIM(c10.loss1),'') + ' ' + COALESCE(TRIM(c10.loss2),'') + ' ' + COALESCE(TRIM(c10.loss3),'')) AS CLAIM_TRANSACTION_DESCRIPTION, -- cause of loss
		c11.clname AS CLAIMANT,
		c11.icno AS COMPANY_REG_NUMBER,
		c10.icno AS COMPANY_REG_NUMBER1,
		c13.curcod AS CURRENCY,
		c10.losdat AS DATE_OF_LOSS,
		CASE WHEN c20.chqgiro = 'C' THEN 'CHEQUE' 
			 WHEN c20.chqgiro = 'G' THEN 'GIRO' 
			 WHEN c20.chqgiro = 'I' THEN 'ID' 
			 WHEN c20.chqgiro = 'U' THEN 'UEN' 
			 WHEN ISNULL(c20.chqgiro,'') <> '' THEN c20.chqgiro
			 WHEN c20.trnty1 = 'W' THEN 'DRN'
			 WHEN c20.trnty1 = 'X' THEN 'CRN'
			 WHEN c20.trnty1 = 'Y' AND c13.cpc_cd NOT IN ('RE','RO','RP','RS','RW') THEN c20.bankno
			 WHEN c20.trnty1 = 'Z' THEN c20.bankno
			 ELSE c20.chqGIRO
		     END AS PAYMENTDELIVERYTYPE,
		NULL AS EMAIL,  
		c13.entid AS ENTID,
		c13.relid AS RELID,
		c13.entid AS ENTERED_BY_ID,
		LTRIM(RTRIM(ISNULL(u.login_id, '-9999'))) AS ENTERED_BY_LOGIN,
		TRIM(RTRIM(ISNULL(u.premium_user_name, '-9999'))) AS ENTERED_BY_NAME,
		c13.entdat AS ENTERED_ON,
		c10.name1 AS INSURER_NAME,
		c13.trnty1 + c13.docno AS INVOICE_NUMBER,
		c20.name AS PAYEE,
		NULL AS PAYEE_BANK_CD, 
		NULL AS PAYEE_BANK_DESC, 
		NULL AS PAYEE_BANK_BRANCH, 
		NULL AS PAYEE_BANK_DETAIL, 
		NULL AS PAYEE_NAME2, 
		NULL AS PAYEE_NAME3, 
		NULL AS PAYEE_CITY, 
		NULL AS PAYEE_CODE, 
		NULL AS PAYEE_COUNTRY, 
		NULL AS PAYEE_LEGAL_NAME, 
		NULL AS PAYEE_LEGAL_NAME2, 
		NULL AS PAYEE_STATE, 
		NULL AS PAYEE_ZIP, 
		c13.net_d AS PAYEMENT_AMOUNT,
		c20.chqgiro AS CHQGIRO,
		CASE WHEN c20.chqgiro = 'C' THEN 'CHEQUE' 
			 WHEN c20.chqgiro = 'G' THEN 'GIRO' 
			 WHEN c20.chqgiro = 'I' THEN 'ID' 
			 WHEN c20.chqgiro = 'U' THEN 'UEN' 
			 WHEN ISNULL(c20.chqgiro,'') <> '' THEN c20.chqgiro
			 WHEN c13.trnty1 = 'W' THEN 'DRN'
			 WHEN c13.trnty1 = 'X' THEN 'CRN'
			 WHEN c13.trnty1 = 'Y' AND c13.cpc_cd NOT IN ('RE','RO','RP','RS','RW') THEN 'RECEIPT'
			 WHEN c13.trnty1 = 'Z' AND c20.bankno NOT IN ('50','59','5C') THEN 'TT'		
			 WHEN c13.trnty1 = 'Z'  AND c20.ref LIKE '%TT PAYMENT%' THEN 'TT'				
			 WHEN c13.trnty1 = 'Z'  AND c20.bankno = '50' THEN 'CHEQUE'
			 ELSE c20.chqgiro
		     END AS PAYMENTMETHOD,
		c20.trndat AS PAYMENT_PROCESS_DATE,
		c13.patycd AS PAYMENT_TYPE_CD,
		s10_1.itmdes AS PAYMENT_TYPE,
		c10.policy AS POLICY_NUMBER,
		x07.cpc_ld AS RESERVE_CATEGORY,
		c13.trnty1 AS TRANSACTION_TYPE_CD,
		s10_2.itmdes AS TRANSACTION_TYPE,
		c20.ref AS REF 
FROM 
		AW_SRC.premium_labuan.clm130 c13
		INNER JOIN AW_SRC.premium_labuan.clm100 c10 ON c10.claim = c13.claim
        INNER JOIN AW_SRC.premium_labuan.clm120 c12 ON c12.claim = c10.claim AND c12.clitem = c13.clitem AND c12.clmant = c13.clmant
		LEFT OUTER JOIN AW_SRC.premium_labuan.clm110 c11 ON c12.claim=c11.claim AND c12.clmant=c11.clmant  
        LEFT OUTER JOIN AW_SRC.premium_labuan.clm200 c20 ON c13.docno = c20.docno AND c13.trnty1 = c20.trnty1
		LEFT OUTER JOIN AW_SRC.premium_labuan.xmm081 x81 ON c20.bankno=x81.bankno
		LEFT OUTER JOIN DM_DataStandard.premium.LoginUserMap u ON c13.entid = u.premium_user_id
        LEFT OUTER JOIN DM_DataStandard.premium.LoginUserMap u1 ON c13.relid = u1.premium_user_id
		LEFT OUTER JOIN DM_DataStandard.premium.LoginUserMap Auth ON c20.relid=auth.premium_user_id
		LEFT OUTER JOIN AW_SRC.premium_labuan.sym100 s10_1 ON s10_1.itmcod=c13.patycd AND s10_1.tabcod='U078'
		LEFT OUTER JOIN AW_SRC.premium_labuan.sym100 s10_2 ON s10_2.itmcod=c13.trnty1 AND s10_2.tabcod='U002'
		LEFT OUTER JOIN AW_SRC.premium_labuan.xmm070 x07 ON x07.cpc_cd=c13.cpc_cd AND x07.class = c10.class

WHERE 
		1=1
)
,
tgt AS (
-- Extract Claim Payment attributes and augument it with Banking attributes from Source
  SELECT  
		NULL AS SAP_ABA,
		NULL AS ABA_NUMBER,
		s.ACCOUNT_NAME AS ACCOUNT_NAME, 
		s.ACCOUNT_NUMBER AS ACCOUNT_NUMBER,
		NULL AS ACCOUNT_TYPE, -- NA for SG
		s.ADDRESS AS ADDRESS,
		NULL AS ALTERNATE_CLAIM,
		s.APPROVAL_STATUS AS APPROVAL_STATUS,
		rs_direct_claim.ATTORNEY_1099 AS ATTORNEY_1099,
		rs_direct_claim.audit_number AS AUDIT_NUMBER,
	    NULL AS Audit_Number_SRC,
		UPPER(CASE WHEN TRIM(auth.be_name) != 'Uncoded' AND TRIM(auth.be_name) IS NOT NULL AND TRIM(auth.be_name) != ''
				   THEN TRIM(auth.be_name)
				   WHEN TRIM(s.AUTHORIZED_BY_NAME) IS NOT NULL AND TRIM(s.AUTHORIZED_BY_NAME) != ''
				   THEN TRIM(s.AUTHORIZED_BY_NAME)
		      ELSE	
		       CASE WHEN TRIM(auth.claim_payment_authori_cd) != '-9999' AND TRIM(auth.claim_payment_authori_cd) IS NOT NULL AND TRIM(auth.claim_payment_authori_cd) != ''
				  THEN TRIM(auth.claim_payment_authori_cd)
		       ELSE TRIM(s.AUTHORIZED_BY_ID) END
		      END) AS AUTHORIZED_BY,
		s.AUTHORIZED_ON AS AUTHORIZED_ON,
		s.BANK_NUM AS BANK_ID, 
		s.BANK_NAME AS BANK_NAME,
		s.BANK_ACCOUNT_NUMBER AS BANK_ACCOUNT_NUMBER,
	    CASE WHEN s.BANK_CODE_BRANCH = '/' THEN NULL ELSE s.BANK_CODE_BRANCH 
		     END AS BANK_BRANCH,
		s.BANK_CODE AS BANK_CODE,
		s.BANK_BRANCH_CODE AS BANK_BRANCH_CODE,
		map_plcy_direct.BRANCH_CD AS BRANCH,
	    map_plcy_direct.BRKR_CD AS BROKER_CODE,
		NULL AS BSB,
		rs_direct_claim.TRANSACTION_INS_CD AS CARRIER,
		map_claim.CLM_MSTR_REF AS CLAIM_NUMBER,
		map_claim.CLM_NAME AS  CLAIM_TRANSACTION_DESCRIPTION,
		map_claim.CLAIMANT_NAME AS CLAIMANT,
		rs_direct_claim.CLAIMANT_OTHER_INCOME_1099 AS CLAIMANT_OTHER_INCOME_1099,
		NULL AS COMMENT, 
		s.COMPANY_REG_NUMBER AS COMPANY_REG_NUMBER, 
		NULL AS CONTACT,
		NULL AS CONTROL_KEY,
		NULL AS COVERAGE, 
		map_orig_curr.ORIG_CURR_CD AS CURRENCY,
		NULL AS CURRENCY_DATE,
		map_claim.DT_LOSS_FROM AS DATE_OF_LOSS,
		rs_direct_claim.PAYMENTDELIVERYTYPE AS DELIVERY,
		s.EMAIL AS EMAIL_NOTIFICATION,
		UPPER(CASE WHEN TRIM(auth1.be_name) != 'Uncoded' AND TRIM(auth1.be_name) IS NOT NULL AND TRIM(auth1.be_name) != ''
				   THEN TRIM(auth1.be_name)
				   WHEN TRIM(s.ENTERED_BY_NAME) != '-9999' AND TRIM(s.ENTERED_BY_NAME) IS NOT NULL AND TRIM(s.ENTERED_BY_NAME) != ''
				   THEN TRIM(s.ENTERED_BY_NAME)
		   ELSE	
		   CASE	WHEN TRIM(auth1.claim_payment_authori_cd) != '-9999' AND TRIM(auth1.claim_payment_authori_cd) IS NOT NULL AND TRIM(auth1.claim_payment_authori_cd) != ''
				THEN TRIM(auth1.claim_payment_authori_cd)
		        ELSE	TRIM(s.ENTERED_BY_ID) END
		    END) AS ENTERED_BY,
		s.ENTERED_ON AS ENTERED_ON,
		NULL AS IBAN, 
	    NULL AS IFSC_Code,
		map_plcy_direct.ASSRD_NAME AS INSURER_NAME,
		s.INVOICE_NUMBER AS INVOICE_NUMBER,
		rs_direct_claim.MEDICAL_1099 AS MEDICAL_1099,
		NULL AS NRIC,
	    NULL AS Order_Party_ref,
	    NULL AS PARTIAL_FINAL, 
		map_payee.PAYEE_NAME AS PAYEE,
		s.PAYEE_BANK_DETAIL AS PAYEE_BANK_DETAILS,
		NULL AS PAYEE_NAME2,
		NULL AS PAYEE_NAME3,
		map_payee.PAYEE_ADDR_LN_3 AS PAYEE_CITY,
		map_payee.PAYEE_CD AS PAYEE_CODE,	 
		map_payee.PAYEE_CTRY AS PAYEE_COUNTRY,
		map_payee.PAYEE_LEGEL_NM AS PAYEE_LEGAL_NAME,
		NULL AS PAYEE_LEGAL_NAME2,
		map_payee.PAYEE_ST AS PAYEE_STATE,
		map_payee.PAYEE_POST_CD AS PAYEE_ZIP,
		rs_direct_claim.TRN_AMT AS PAYMENT_AMOUNT,
		rs_direct_claim.PAYMENTMETHOD AS PAYMENT_METHOD,
		rs_direct_claim.TRANSACTION_DATE AS PAYMENT_PROCESS_DATE, 
		s.RESERVE_CATEGORY AS PAYMENT_TYPE,
		s.POLICY_NUMBER AS POLICY_NUMBER,
		NULL AS PRIMARY_ACCOUNT,
	    s.REF AS REFERENCE,
		s.RESERVE_CATEGORY AS RESERVE_CATEGORY,
		NULL AS SETTLEMENT_TYPE,
	    NULL AS Sort_code,
		NULL AS SUBCLAIM,
		NULL AS SWIFT_CODE,
		map_payee.PAYEE_TAX_ID AS TAX_ID,
	    NULL AS THEIR_REFERENCE,
		s.TRANSACTION_TYPE AS TRANSACTION_TYPE, 
	    NULL AS UEN,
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
		---NULL AS BANK_COUNTRY,
		ISNULL(CC.Country_code,'') as BANK_COUNTRY,
	    rs_direct_claim.L01 AS L01,
	    '0'  AS PAYEE_LENGTH_FLAG
	   
FROM 
		EDW_PREPROD.whsusr.RS_DIRECT_CLAIM rs_direct_claim
		INNER JOIN EDW_PREPROD.DBO.MAP_POLICY_DIRECT map_plcy_direct ON map_plcy_direct.BE_ID = rs_direct_claim.DIRECT_MSTR_PLCY_OID 
		AND rs_direct_claim.source_key = map_plcy_direct.source_key
		INNER JOIN EDW_PREPROD.dbo.map_claim_edw  map_claim ON rs_direct_claim.CLM_SECT_OID = map_claim.BE_ID
		INNER JOIN edw_preprod.dbo.MAP_PAYEE_EDW map_payee ON rs_direct_claim.payee_oid = map_payee.be_id 
		INNER JOIN EDW_PREPROD.dbo.MAP_ORIGINAL_CURRENCY map_orig_curr ON map_orig_curr.BE_ID = rs_direct_claim.ORIG_ORIG_CURR_OID
		LEFT OUTER JOIN ETL.dbo.day d ON rs_direct_claim.ENTRY_DATE_DAY__OID = d.be_id
		LEFT OUTER JOIN EDW_PREPROD.[cognos].[att_claim_payment_authori] auth ON rs_direct_claim.claim_payment_auth_oid = auth.old_be_id AND auth.end_date = '9999-12-31'
	    LEFT OUTER JOIN EDW_PREPROD.[cognos].[att_clm_sect] cs on cs.old_be_id = rs_direct_claim.CLM_SECT_OID AND cs.end_date = '9999-12-31' 
		LEFT OUTER JOIN source_query s ON s.CLM_TRN_HDR_CD = rs_direct_claim.TRANSACTION_REFERENCE COLLATE DATABASE_DEFAULT
	    AND  cs.clm_sect_cd=S.SEC_CD COLLATE DATABASE_DEFAULT 
		LEFT OUTER JOIN EDW_PREPROD.[cognos].[att_claim_payment_authori] auth1 ON UPPER(TRIM(s.ENTERED_BY_ID))=UPPER(TRIM(auth1.claim_payment_authori_cd)) AND auth1.end_date = '9999-12-31'
		LEFT OUTER JOIN EDW_PREPROD.DBO.Country_code CC ON CC.Country = map_payee.PAYEE_CTRY
WHERE 
		1 = 1
		AND rs_direct_claim.source_key IN ('6') AND map_plcy_direct.source_key IN ('6') 
		AND OUTSTANDING_PAYMENT_OID='508678' AND rs_direct_claim.RI_ATTACHMENT_SEQUENCE_OI='508699'
		AND rs_direct_claim.is_procede IS NULL
		AND rs_direct_claim.accounting_period_date =@accounting_period 
		AND NOT EXISTS (
                SELECT 1
                FROM dbo.Claim_Payment_Bank_Info cp
                WHERE cp.FDR_AuditNumber = rs_direct_claim.FDR_AuditNumber)

) 
,
T1 AS
-- SAP Payment Method that do not have criteria for Bank Country
(
SELECT *,'1' AS FLAG FROM [EDW_PREPROD].[DBO].[SAP_PAYMENT_CODES] WHERE SOURCE_KEY = '6' AND RECIPIENT_BANK_COUNTRY_EXCLUSION = 'N' AND RECIPIENT_BANK_COUNTRY = ''
)
,
T2 AS
-- SAP Payment Method that do have criteria for certain Bank Country 
(
SELECT *,'2' AS FLAG FROM [EDW_PREPROD].[DBO].[SAP_PAYMENT_CODES] WHERE SOURCE_KEY = '6' AND RECIPIENT_BANK_COUNTRY_EXCLUSION = 'N' AND RECIPIENT_BANK_COUNTRY !=''
)
,
T3 AS
-- SAP Payment Method that do have criteria except for certain Bank Country 
(
SELECT *,'3' AS FLAG FROM [EDW_PREPROD].[DBO].[SAP_PAYMENT_CODES] WHERE SOURCE_KEY = '6' AND RECIPIENT_BANK_COUNTRY_EXCLUSION = 'Y' 
)


INSERT INTO [EDW_PREPROD].[DBO].[CLAIM_PAYMENT_BANK_INFO]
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
		   ,[BANK_BRANCH]
		   ,[BANK_CODE]
		   ,[BANK_BRANCH_CODE]
		   ,[BRANCH]
		   ,[BROKER_CODE]
		   ,[BSB]
		   ,[CARRIER]
		   ,[CLAIM_NUMBER]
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
 

SELECT 	tgt.ABA_NUMBER
		,tgt.ACCOUNT_NAME
		,tgt.ACCOUNT_NUMBER
		,tgt.ACCOUNT_TYPE
		,tgt.ADDRESS
		,tgt.ALTERNATE_CLAIM
		,tgt.APPROVAL_STATUS
		,tgt.ATTORNEY_1099
		,tgt.AUDIT_NUMBER
		,tgt.AUDIT_NUMBER_SRC
		,tgt.AUTHORIZED_BY
		,tgt.AUTHORIZED_ON
		,tgt.BANK_COUNTRY
		,tgt.BANK_NAME
		,tgt.Bank_Account_Number
		,tgt.BANK_BRANCH
		,tgt.BANK_CODE
		,tgt.BANK_BRANCH_CODE
		,tgt.BRANCH
		,tgt.Broker_code
		,tgt.BSB
		,tgt.CARRIER
		,tgt.CLAIM_NUMBER
		,tgt.CLAIM_TRANSACTION_DESCRIPTION
		,tgt.CLAIMANT
		,tgt.CLAIMANT_OTHER_INCOME_1099
		,tgt.COMMENT
		,tgt.COMPANY_REG_NUMBER
		,tgt.CONTACT
		,tgt.CONTROL_KEY
		,tgt.COVERAGE
		,tgt.CURRENCY
		,tgt.CURRENCY_DATE
		,tgt.DATE_OF_LOSS
		,tgt.DELIVERY
		,tgt.EMAIL_NOTIFICATION
		,tgt.ENTERED_BY
		,tgt.ENTERED_ON
		,tgt.IBAN
		,tgt.IFSC_CODE
		,tgt.INSURER_NAME
		,tgt.INVOICE_NUMBER
		,tgt.MEDICAL_1099
		,tgt.NRIC
		,tgt.ORDER_PARTY_REF
		,tgt.PARTIAL_FINAL
		,tgt.PAYEE
		,tgt.PAYEE_BANK_DETAILS
		,tgt.PAYEE_NAME2
		,tgt.PAYEE_NAME3
		,tgt.PAYEE_CITY
		,tgt.PAYEE_CODE
		,tgt.PAYEE_COUNTRY
		,tgt.PAYEE_LEGAL_NAME
		,tgt.PAYEE_LEGAL_NAME2
		,tgt.PAYEE_STATE
		,tgt.PAYEE_ZIP
		,tgt.PAYMENT_AMOUNT
		,tgt.PAYMENT_METHOD
		,tgt.PAYMENT_PROCESS_DATE
		,tgt.PAYMENT_TYPE
		,tgt.POLICY_NUMBER
		,tgt.PRIMARY_ACCOUNT
		,tgt.REFERENCE
		,tgt.RESERVE_CATEGORY
		,tgt.SAP_ABA
		,tgt.SAP_PAYMENT_METHOD_UPDT
		,tgt.SETTLEMENT_TYPE
		,tgt.SORT_CODE
		,tgt.SUBCLAIM
		,tgt.SWIFT_CODE
		,tgt.TAX_ID
		,tgt.THEIR_REFERENCE
		,tgt.TRANSACTION_TYPE
		,tgt.UEN
		,tgt.VENDOR_NO
		,tgt.VENDOR_TYPE	
		,tgt.SOURCE_KEY
		,tgt.TRANSACTION_REFERENCE
		,tgt.FDR_AUDITNUMBER
		,tgt.INSERT_DATETIME
		,tgt.ACCOUNTING_PERIOD_DATE
		,tgt.CLM_TXN_HDR
		,tgt.CLM_SECT_CD 
		,tgt.CLM_TRN_AMT_CD	
		,tgt.L01
		,NULL AS Error_code
		,NULL  AS Error_DESC
		,tgt.PAYMENT_METHOD AS SRC_PAYMENT_METHOD
FROM
	(   
		SELECT 	tgt.*,
				CASE 	WHEN tgt.SAP_PAYMENT_METHOD != 'Z' AND tgt.SAP_PAYMENT_METHOD != '' AND ISNULL(tgt.BANK_COUNTRY,'') COLLATE DATABASE_DEFAULT = '' THEN 'Z' 
						ELSE tgt.SAP_PAYMENT_METHOD   
						END AS SAP_PAYMENT_METHOD_UPDT 

		FROM	
			(	-- Extract SAP Payment method and Bank country
				SELECT  
						tgt.*
						,CASE 	WHEN CAST(tgt.PAYMENT_AMOUNT AS DECIMAL(30,2)) < 0 THEN ''
								WHEN T1.SOURCE_KEY IS NOT NULL THEN T1.PAYMENT_METHOD -- where country is not needed for PM
								WHEN T2.SOURCE_KEY IS NOT NULL THEN T2.PAYMENT_METHOD -- where country is needed and we have country
								WHEN T3.SOURCE_KEY IS NOT NULL AND ISNULL(tgt.BANK_COUNTRY,'')!='' THEN T3.PAYMENT_METHOD -- where country is needed and we have non country
								ELSE 'Z' -- which are not paid by SAP
								END AS SAP_PAYMENT_METHOD
						,CASE 	WHEN CAST(tgt.PAYMENT_AMOUNT AS DECIMAL(30,2)) < 0 THEN '0'
								WHEN T1.SOURCE_KEY IS NOT NULL THEN '0' -- where country is not needed for PM
								WHEN T2.SOURCE_KEY IS NOT NULL THEN '0' -- where country is needed and we have country
								WHEN T3.SOURCE_KEY IS NOT NULL AND ISNULL(tgt.BANK_COUNTRY,'')!='' THEN '0'  -- where country is needed and we have non country
								ELSE '13' -- which are not paid by SAP
								END AS Error_Code
						 
				FROM  tgt 
				LEFT OUTER JOIN T1 	ON UPPER(TRIM(ISNULL(tgt.L01,''))) = UPPER(TRIM(ISNULL(T1.L01,'')))
									AND CAST(tgt.SOURCE_KEY AS VARCHAR) = CAST(T1.SOURCE_KEY AS VARCHAR)
									AND UPPER(TRIM(ISNULL(tgt.PAYMENT_METHOD,''))) = UPPER(TRIM(ISNULL(T1.SOURCE_SYSTEM_CODE,'')))
									AND UPPER(TRIM(ISNULL(tgt.CURRENCY,''))) = UPPER(COALESCE(TRIM(NULLIF(T1.PAYMENT_CURRENCY,'')),TRIM(ISNULL(tgt.CURRENCY,''))))
									AND ISNULL(NULLIF(tgt.PAYEE_LENGTH_FLAG,''),0) = UPPER(TRIM(ISNULL(NULLIF(T1.PAYEE_LENGTH_FLAG,''),0)))
				LEFT OUTER JOIN T2 	ON UPPER(TRIM(ISNULL(tgt.L01,''))) = UPPER(TRIM(ISNULL(T2.L01,'')))
									AND CAST(tgt.SOURCE_KEY AS VARCHAR) = CAST(T2.SOURCE_KEY AS VARCHAR)
									AND UPPER(TRIM(ISNULL(tgt.PAYMENT_METHOD,''))) = UPPER(TRIM(ISNULL(T2.SOURCE_SYSTEM_CODE,'')))
									AND UPPER(TRIM(ISNULL(tgt.CURRENCY,''))) = UPPER(COALESCE(TRIM(NULLIF(T2.PAYMENT_CURRENCY,'')),TRIM(ISNULL(tgt.CURRENCY,''))))
									AND ISNULL(NULLIF(tgt.PAYEE_LENGTH_FLAG,''),0) = UPPER(TRIM(ISNULL(NULLIF(T2.PAYEE_LENGTH_FLAG,''),0)))
									AND UPPER(TRIM(ISNULL(tgt.BANK_COUNTRY,''))) = UPPER(TRIM(ISNULL(T2.RECIPIENT_BANK_COUNTRY,'')))
				LEFT OUTER JOIN T3 	ON UPPER(TRIM(ISNULL(tgt.L01,''))) = UPPER(TRIM(ISNULL(T3.L01,'')))
									AND CAST(tgt.SOURCE_KEY AS VARCHAR) = CAST(T3.SOURCE_KEY AS VARCHAR)
									AND UPPER(TRIM(ISNULL(tgt.PAYMENT_METHOD,''))) = UPPER(TRIM(ISNULL(T3.SOURCE_SYSTEM_CODE,'')))
									AND UPPER(TRIM(ISNULL(tgt.CURRENCY,''))) = UPPER(COALESCE(TRIM(NULLIF(T3.PAYMENT_CURRENCY,'')),TRIM(ISNULL(tgt.CURRENCY,''))))
									AND ISNULL(NULLIF(tgt.PAYEE_LENGTH_FLAG,''),0) = UPPER(TRIM(ISNULL(NULLIF(T3.PAYEE_LENGTH_FLAG,''),0)))
			) tgt
	) tgt

 
Print '****Premium LABUAN Data loading completed****'
						
		/*Gather info for etl_controller*/
			
		--SET @vn_rows_processed = ROWCOUNT_BIG()
		SELECT  @vn_rows_processed = COUNT(*)
		FROM [EDW_PREPROD].[dbo].[Claim_Payment_Bank_Info] (NOLOCK)
		WHERE Insert_Datetime >=@vdt_process_start_datetime
		SET @vn_last_processed_event_id = SCOPE_IDENTITY()
		SET @vdt_process_end_datetime = CURRENT_TIMESTAMP
		SELECT  @vn_max_event_id = ISNULL(@vn_last_processed_event_id,
										  @vn_max_event_id)
										 
		SELECT  @vdt_data_datetime = ( SELECT sql_date
									   FROM ETL.dbo.day
									   WHERE today = 1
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

