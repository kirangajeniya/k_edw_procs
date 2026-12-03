-- Database: EDW_PREPROD
-- Schema: dbo
-- Procedure: sp_claim_payment_bank_info_ivos


-- [dbo].[sp_claim_payment_bank_info_ivos] '2025-01-01'  
CREATE  PROCEDURE [dbo].[sp_claim_payment_bank_info_ivos]
(@accounting_period_date Date  )
AS

/*****************************************************************************
**		Name:	dbo.sp_claim_payment_bank_info_ivos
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
	set @accounting_period=cast(@accounting_period_date AS DATETIME)
	
	-- record process
	DECLARE @INSERT_DATETIME DATETIME
	set @INSERT_DATETIME=GETDATE()


	BEGIN TRY 
		
Print '******************* IVOS Data loading started *******************'

;WITH Spec_delivery_src AS 
-- Extract Special Delivery Data for Draft
(
    SELECT  'D' + LTRIM(RTRIM(src.CLAIMID)) + LTRIM(RTRIM(src.CLAIMANT_ID)) AS [CLM_CD],
			'D' + LTRIM(RTRIM(src.CLAIMID)) + LTRIM(RTRIM(src.CLAIMANT_ID)) AS [SEC_CD],
			CAST('DCP' + CAST(PAYMENT_ID AS VARCHAR(25)) AS varchar(255)) AS [CLM_TRN_HDR_CD],
			CAST('DCP' + CAST(PAYMENT_ID AS VARCHAR(25)) AS varchar(255)) AS [CLM_TRN_AMT_CD],
			src.PMT_CONTACT_COMPANY AS PMT_CONTACT_COMPANY, 
			src.PMT_CONTACT_NAME AS PMT_CONTACT_NAME, 
			src.PMT_CONTACT_PHONE AS PMT_CONTACT_PHONE,
			src.PMT_CONTACT_ADD1 AS PMT_CONTACT_ADD1,
			src.PMT_CONTACT_ADD2 AS PMT_CONTACT_ADD2,
			src.PMT_CONTACT_CITY AS PMT_CONTACT_CITY,
			src.PMT_CONTACT_STATE AS PMT_CONTACT_STATE,
			src.PMT_CONTACT_ZIP AS PMT_CONTACT_ZIP,
			src.PMT_CONTACT_COUNTRY AS PMT_CONTACT_COUNTRY,
			src.PMT_SPEC_DELIVERY AS PMT_SPEC_DELIVERY,
			src.PMT_SPEC_DELIVERY_CODE AS PMT_SPEC_DELIVERY_CODE
	FROM  AW_SRC.darwin.MVI_V_CHEQUE_PAYMENTS src 
	WHERE UPPER(TRIM(src.PAYMENTMETHOD))='DRAFT'  
)
,
T_PAYEE_LENGTH_FLAG AS 
(
     SELECT DISTINCT SOURCE_SYSTEM_CODE FROM [EDW_PREPROD].[DBO].[SAP_PAYMENT_CODES] WHERE SOURCE_KEY='3' AND PAYEE_LENGTH_FLAG!=''
),
tgt AS 
-- Extract Claim Payment attributes and Banking attributes 
(  
    SELECT   
		REPLACE(REPLACE(rs_direct_claim.ROUTING_NUMBER,'-',''),' ','') AS ABA_NUMBER,
		NULL AS ACCOUNT_NAME, -- NA for IVOS
		NULL AS ACCOUNT_NUMBER,
		NULL AS ACCOUNT_TYPE, -- NA for IVOS
		map_payee.PAYEE_ADDR AS ADDRESS,
		NULL AS ALTERNATE_CLAIM,
		NULL AS APPROVAL_STATUS,
		rs_direct_claim.ATTORNEY_1099 AS ATTORNEY_1099,
		rs_direct_claim.AUDIT_NUMBER AS AUDIT_NUMBER,
	    NULL AS AUDIT_NUMBER_SRC,
		map_claim.AUTH_BY_NAME AS AUTHORIZED_BY,
		d.SQL_DATE AS AUTHORIZED_ON ,
		NULL AS BANK_NAME, 
		rs_direct_claim.ACCOUNT_NUMBER AS BANK_ACCOUNT_NUMBER_ORIGINAL,
		REPLACE(REPLACE(rs_direct_claim.ACCOUNT_NUMBER,'-',''),' ','') AS BANK_ACCOUNT_NUMBER,
		NULL AS BANK_BRANCH,
	    NULl AS BANK_CODE,
		NULL AS BANK_BRANCH_CODE,
		map_plcy_direct.BRANCH_CD AS BRANCH,
        map_plcy_direct.BRKR_CD AS BRKR_CD,
		NULL AS BSB,
		rs_direct_claim.TRANSACTION_INS_CD AS CARRIER,
		map_claim.CLM_MSTR_REF AS CLAIM_NUMBER,
		map_claim.CLM_NAME AS  CLAIM_TRANSACTION_DESCRIPTION,
		map_claim.CLAIMANT_NAME AS CLAIMANT ,
		rs_direct_claim.CLAIMANT_OTHER_INCOME_1099 AS CLAIMANT_OTHER_INCOME_1099,
		NULL AS COMMENT, 
		NULL AS COMPANY_REG_NUMBER, 
		NULL AS CONTACT, 
		NULL AS CONTROL_KEY,
		rs_direct_claim.COVERAGE AS COVERAGE, 
		map_orig_curr.ORIG_CURR_CD AS CURRENCY,
		NULL AS CURRENCY_DATE,
		map_claim.DT_LOSS_FROM AS DATE_OF_LOSS,
		rs_direct_claim.PAYMENTDELIVERYTYPE AS DELIVERY,
		dcv.contact_email AS EMAIL_NOTIFICATION,
		NULL AS ENTERED_BY,
		d.SQL_DATE AS ENTERED_ON,
	    NULL AS IBAN, 
		NULl AS IFSC_CODE, 
		map_plcy_direct.ASSRD_NAME AS INSURER_NAME,
		rs_direct_claim.INVOICE_NUMBER AS INVOICE_NUMBER,
		rs_direct_claim.MEDICAL_1099 AS MEDICAL_1099,
		NUll AS NRIC,
	    NULL AS ORDER_PARTY_REF,
		NULL AS PARTIAL_FINAL,
		map_payee.PAYEE_NAME AS PAYEE,
		NULL AS PAYEE_BANK_DETAILS,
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
		rs_direct_claim.PAYMENT_AUTH_DATE AS PAYMENT_PROCESS_DATE,
		NULL AS PAYMENT_TYPE, 
		map_plcy_direct.PLCY_NBR  AS POLICY_NUMBER,
		NULL AS PRIMARY_ACCOUNT,
	    NULL AS  REFERENCE,
		mvmt2.CLAIM_MVMT_TYPE_2_NAME AS RESERVECATEGORY,
		NULL AS SETTLEMENT_TYPE,
	    NULL AS SORT_CODE,
		NULL AS SUBCLAIM,
		NULL AS SWIFT_CODE,
		map_payee.PAYEE_TAX_ID AS TAX_ID,
	    rs_direct_claim.INVOICE_NUMBER AS THEIR_REFERENCE,
		NULL AS TRANSACTION_TYPE,
	    NULL AS UEN,
		dcv.VENDOR_ID AS VENDOR_NO,
		map_payee.PAYEE_VENDOR_TYPE AS VENDOR_TYPE,	
		rs_direct_claim.SOURCE_KEY AS SOURCE_KEY,
		rs_direct_claim.TRANSACTION_REFERENCE AS TRANSACTION_REFERENCE,
		rs_direct_claim.FDR_AuditNumber AS FDR_AUDITNUMBER,
		@INSERT_DATETIME AS INSERT_DATETIME,
		rs_direct_claim.ACCOUNTING_PERIOD_DATE AS ACCOUNTING_PERIOD_DATE,
		rs_direct_claim.CLM_TXN_HDR AS CLM_TXN_HDR,
	    cs.clm_sect_cd  AS CLM_SECT_CD,  
        rs_direct_claim.CLM_TXN_AMT AS CLM_TRN_AMT_CD,
		--NULL AS BANK_COUNTRY,
		ISNULL(CC.Country_code,'') AS PAYEE_COUNTRY_CODE,
		rs_direct_claim.L01 AS L01,
		CASE WHEN LEN(TRIM(map_payee.PAYEE_LEGEL_NM))>70 AND PL_FLAG.SOURCE_SYSTEM_CODE IS NOT NULL THEN '1' ELSE '0' END AS PAYEE_LENGTH_FLAG,
		src.PMT_CONTACT_COMPANY AS PMT_CONTACT_COMPANY, 
		src.PMT_CONTACT_NAME AS PMT_CONTACT_NAME, 
		src.PMT_CONTACT_PHONE AS PMT_CONTACT_PHONE,
		src.PMT_CONTACT_ADD1 AS PMT_CONTACT_ADD1,
		src.PMT_CONTACT_ADD2 AS PMT_CONTACT_ADD2,
		src.PMT_CONTACT_CITY AS PMT_CONTACT_CITY,
		src.PMT_CONTACT_STATE AS PMT_CONTACT_STATE,
		src.PMT_CONTACT_ZIP AS PMT_CONTACT_ZIP,
		src.PMT_CONTACT_COUNTRY AS PMT_CONTACT_COUNTRY,
		src.PMT_SPEC_DELIVERY AS PMT_SPEC_DELIVERY,
		src.PMT_SPEC_DELIVERY_CODE AS PMT_SPEC_DELIVERY_CODE		
 
FROM 
		EDW_PREPROD.whsusr.RS_DIRECT_CLAIM rs_direct_claim
		INNER JOIN EDW_PREPROD.DBO.MAP_POLICY_DIRECT map_plcy_direct ON map_plcy_direct.BE_ID = rs_direct_claim.DIRECT_MSTR_PLCY_OID 
		AND rs_direct_claim.SOURCE_KEY = map_plcy_direct.SOURCE_KEY
		INNER JOIN EDW_PREPROD.DBO.MAP_CLAIM_EDW  map_claim ON rs_direct_claim.CLM_SECT_OID = map_claim.BE_ID
		INNER JOIN edw_preprod.DBO.MAP_PAYEE_EDW map_payee ON rs_direct_claim.PAYEE_OID =map_payee.BE_ID 
		INNER JOIN EDW_PREPROD.DBO.MAP_ORIGINAL_CURRENCY map_orig_curr ON map_orig_curr.BE_ID = rs_direct_claim.ORIG_ORIG_CURR_OID
		LEFT OUTER JOIN ETL.DBO.DAY d ON rs_direct_claim.ENTRY_DATE_DAY__OID = d.BE_ID
		LEFT OUTER JOIN EDW_PREPROD.[COGNOS].[ATT_CLAIM_PAYMENT_AUTHORI] auth ON rs_direct_claim.CLAIM_PAYMENT_AUTH_OID=auth.OLD_BE_ID AND auth.END_DATE = '9999-12-31'
        LEFT OUTER JOIN EDW_PREPROD.DBO.MAP_CLAIM_MVMT_TYPE2  mvmt2 ON mvmt2.BE_ID=rs_direct_claim.CLAIM_MVMT_TYPE_2_OID 
        LEFT OUTER JOIN [EDW_PREPROD].[DBO].[LOOKUP_DRAGON_CLAIM_VENDOR] DCV ON DCV.PAYEE_CD = map_payee.PAYEE_CD
	    LEFT OUTER JOIN EDW_PREPROD.[COGNOS].[ATT_CLM_SECT] cs ON cs.OLD_BE_ID= rs_direct_claim.CLM_SECT_OID AND cs.END_DATE = '9999-12-31' 
		LEFT OUTER JOIN EDW_PREPROD.DBO.Country_code CC ON CC.Country=map_payee.PAYEE_CTRY		
		LEFT OUTER JOIN  spec_delivery_src  src 
		    ON src.clm_trn_hdr_cd COLLATE DATABASE_DEFAULT = rs_direct_claim.CLM_TXN_HDR COLLATE DATABASE_DEFAULT 
			AND cs.clm_sect_cd COLLATE DATABASE_DEFAULT = src.SEC_CD COLLATE DATABASE_DEFAULT
			AND src.clm_trn_amt_cd COLLATE DATABASE_DEFAULT = rs_direct_claim.CLM_TXN_AMT COLLATE DATABASE_DEFAULT	
	    LEFT OUTER JOIN T_PAYEE_LENGTH_FLAG PL_FLAG ON PL_FLAG.SOURCE_SYSTEM_CODE=rs_direct_claim.PAYMENTMETHOD
WHERE	rs_direct_claim.SOURCE_KEY='3' 
		AND map_plcy_direct.SOURCE_KEY='3'
		AND rs_direct_claim.OUTSTANDING_PAYMENT_OID='508678' AND rs_direct_claim.RI_ATTACHMENT_SEQUENCE_OI='508699'-- claim payment
        AND IS_PROCEDE IS NULL 
		AND rs_direct_claim.is_procede IS NULL
		AND rs_direct_claim.accounting_period_date >= '2024-01-01 00:00:00.000' AND rs_direct_claim.accounting_period_date  <= '2025-08-01 00:00:00.000'
		-- AND rs_direct_claim.accounting_period_date=@accounting_period
		-- AND NOT EXISTS (
  --              SELECT 1
  --              FROM [EDW_PREPROD].[dbo].[CLAIM_PAYMENT_BANK_INFO] cp
  --              WHERE cp.FDR_AuditNumber = rs_direct_claim.FDR_AuditNumber AND cp.source_key='3') 
),
wrk_bp AS
	-- Join with Swift Ref on Bank Key to extract Bank Country
(
SELECT   tgt.AUDIT_NUMBER,
		 TRIM(ISNULL(swift_ref.[Bank Country/Region],'')) AS BANK_COUNTRY,
		 tgt.PAYEE_COUNTRY_CODE,
		 tgt.PAYMENT_METHOD,
		 TRIM(swift_ref.[Bank Key]) AS BANK_KEY,
		 tgt.ABA_NUMBER,
		 tgt.SOURCE_KEY AS SOURCE_KEY
FROM tgt 
LEFT OUTER JOIN [EDW_PREPROD].[DBO].[SwiftRef] swift_ref 
           ON TRIM(swift_ref.[Bank Key])= tgt.ABA_NUMBER COLLATE DATABASE_DEFAULT
		   AND TRIM(swift_ref.[Bank Country/Region])= tgt.PAYEE_COUNTRY_CODE COLLATE DATABASE_DEFAULT
),
bp_dups AS 
	-- Logic to check duplicates on Swift Ref
(
   SELECT COUNT( BANK_COUNTRY) AS CNT,ISNULL(AUDIT_NUMBER,'') AS AUDIT_NUMBER 
   FROM wrk_bp WHERE SOURCE_KEY = 3
   GROUP BY ISNULL(AUDIT_NUMBER,'')  HAVING COUNT( BANK_COUNTRY) > 1
)
,
bp AS
	-- Prioritize Bank Country = HK in case of multiple countries on Swift ref
(   
    SELECT SOURCE_KEY,AUDIT_NUMBER,MAX(BANK_COUNTRY) AS BANK_COUNTRY 
    FROM wrk_bp 
	GROUP BY SOURCE_KEY,AUDIT_NUMBER
)
,
tgt_final AS 
	-- Check for missing Bank key / duplicate Bank Country on Swift Ref
(
    SELECT 	tgt.*
			,bp.BANK_COUNTRY AS BANK_COUNTRY
			,CASE 	WHEN  BP_DUPS.AUDIT_NUMBER  IS NOT NULL AND BP_DUPS.CNT > 1  AND UPPER(TRIM(tgt.PAYMENT_METHOD)) IN ('ACH','RUSH WIRE')
					THEN 'D' END AS  DUPLICATE_FLAG 
			,CASE 	WHEN  bp.SOURCE_KEY IS NOT NULL AND bp.BANK_COUNTRY=''  AND UPPER(TRIM(tgt.PAYMENT_METHOD)) IN ('ACH','RUSH WIRE')
					THEN 'M' END AS MISSING_FLAG 
			,CASE 	WHEN  BP_DUPS.AUDIT_NUMBER  IS NOT NULL AND BP_DUPS.CNT > 1  
					THEN 'D' END AS PM_DUPLICATE_FLAG 
			,CASE 	WHEN  bp.SOURCE_KEY IS NOT NULL AND bp.BANK_COUNTRY='' 
					THEN 'M' END AS PM_MISSING_FLAG 
    FROM tgt
    LEFT OUTER JOIN wrk_bp bp ON	tgt.AUDIT_NUMBER = bp.AUDIT_NUMBER
    LEFT OUTER JOIN bp_dups ON tgt.AUDIT_NUMBER = bp_dups.AUDIT_NUMBER
)
,
T1 AS
	-- SAP Payment Method that do not have criteria for Bank Country 
(
SELECT *,'1' AS FLAG FROM [EDW_PREPROD].[DBO].[SAP_PAYMENT_CODES] WHERE SOURCE_KEY='3' AND RECIPIENT_BANK_COUNTRY_EXCLUSION='N' AND RECIPIENT_BANK_COUNTRY='' AND ISNULL(SPEC_DELIVERY_CODE,'')='' 
)
,
T2 AS
	-- SAP Payment Method that do have criteria for certain Bank Country
(
SELECT *,'2' AS FLAG FROM [EDW_PREPROD].[DBO].[SAP_PAYMENT_CODES] WHERE SOURCE_KEY='3' AND RECIPIENT_BANK_COUNTRY_EXCLUSION='N' AND RECIPIENT_BANK_COUNTRY!='' AND ISNULL(SPEC_DELIVERY_CODE,'')='' 
)
,
T3 AS
	-- SAP Payment Method that do have criteria except for certain Bank Country
(
SELECT *,'3' AS FLAG FROM [EDW_PREPROD].[DBO].[SAP_PAYMENT_CODES] WHERE SOURCE_KEY='3' AND RECIPIENT_BANK_COUNTRY_EXCLUSION='Y' AND ISNULL(SPEC_DELIVERY_CODE,'')='' 
),
T4 AS
	-- SAP Payment Method that do have criteria for special delivery
(
SELECT *,'4' AS FLAG FROM [EDW_PREPROD].[DBO].[SAP_PAYMENT_CODES] WHERE SOURCE_KEY='3' AND ISNULL(SPEC_DELIVERY_CODE,'')!='' 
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
	       ,[PAYEE_LENGTH_FLAG]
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
	       ,[ERROR_CODE]
		   ,[ERROR_DESC]
		   ,[PMT_CONTACT_COMPANY]
		   ,[PMT_CONTACT_NAME]
		   ,[PMT_CONTACT_PHONE]
		   ,[PMT_CONTACT_ADD1]
		   ,[PMT_CONTACT_ADD2]
		   ,[PMT_CONTACT_CITY]
		   ,[PMT_CONTACT_STATE]
		   ,[PMT_CONTACT_ZIP]
		   ,[PMT_CONTACT_COUNTRY]
		   ,[PMT_SPEC_DELIVERY]
		   ,[SRC_PAYMENT_METHOD]
		 )
SELECT  tgt.ABA_NUMBER,
		tgt.ACCOUNT_NAME, -- NA for IVOS
		tgt.ACCOUNT_NUMBER,
		tgt.ACCOUNT_TYPE, -- NA for IVOS
		tgt.ADDRESS,
		tgt.ALTERNATE_CLAIM,
		tgt.APPROVAL_STATUS,
		tgt.ATTORNEY_1099,
		tgt.AUDIT_NUMBER,
	    tgt.AUDIT_NUMBER_SRC,
		tgt.AUTHORIZED_BY,
		tgt.AUTHORIZED_ON ,
	    tgt.BANK_COUNTRY1, -- derived
		--tgt.BANK_COUNTRY_UPDT, -- swift ref country
		--tgt.PAYEE_COUNTRY_CODE, -- payee country 
		--tgt.BANK_COUNTRY2, -- derived
		tgt.BANK_NAME, 
		tgt.BANK_ACCOUNT_NUMBER_UPDT_P,
		tgt.BANK_ACCOUNT_NUMBER_ORIGINAL,
		tgt.BANK_BRANCH,
	    tgt.BANK_CODE,
		tgt.BANK_BRANCH_CODE,
		tgt.BRANCH,
        tgt.BRKR_CD,
		tgt.BSB,
		tgt.CARRIER,
		tgt.CLAIM_NUMBER,
		tgt.CLAIM_TRANSACTION_DESCRIPTION,
		tgt.CLAIMANT ,
		tgt.CLAIMANT_OTHER_INCOME_1099,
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
	    tgt.ORDER_PARTY_REF,
		tgt.PARTIAL_FINAL,
		tgt.PAYEE,
		tgt.PAYEE_BANK_DETAILS,
		tgt.PAYEE_NAME2,
		tgt.PAYEE_NAME3,
		tgt.PAYEE_CITY,
		tgt.PAYEE_CODE,
		tgt.PAYEE_COUNTRY,
		tgt.PAYEE_LEGAL_NAME,
		tgt.PAYEE_LEGAL_NAME2,
	    tgt.PAYEE_LENGTH_FLAG,
		tgt.PAYEE_STATE,
		tgt.PAYEE_ZIP,
		tgt.PAYMENT_AMOUNT,
		tgt.PAYMENT_METHOD,
		tgt.PAYMENT_PROCESS_DATE,
		tgt.PAYMENT_TYPE, 
		tgt.POLICY_NUMBER,
		tgt.PRIMARY_ACCOUNT,
	    tgt.REFERENCE,
		tgt.RESERVECATEGORY,
	    tgt.SAP_ABA_UPDT,
	    CASE WHEN ( /*tgt.ABA_Error_Code !=0 OR*/ tgt.BANK_ACCT_Error_Code !=0 ) THEN 'Z'
             ELSE tgt.SAP_PAYMENT_METHOD_UPDT_NEW 
	    END AS SAP_PAYMENT_METHOD,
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
		tgt.INSERT_DATETIME,
		tgt.ACCOUNTING_PERIOD_DATE,
		tgt.CLM_TXN_HDR,
	    tgt.CLM_SECT_CD,  
        tgt.CLM_TRN_AMT_CD,
		
	    tgt.L01,
        CASE WHEN tgt.BANK_ACCT_Error_Code !=0 THEN tgt.BANK_ACCT_Error_Code
             ELSE tgt.Error_Code_UPDT_NEW 
	    END AS Error_code,
        CASE WHEN tgt.BANK_ACCT_Error_Code !=0	
			 THEN 'BANK_ACCOUNT_NUMBER'+' '+vr_bank_acc.[DESC] 
			 ELSE vr.[DESC] 
	    END AS Error_DESC,		  
	    tgt.PMT_CONTACT_COMPANY, 
		tgt.PMT_CONTACT_NAME, 
		tgt.PMT_CONTACT_PHONE,
		tgt.PMT_CONTACT_ADD1,
		tgt.PMT_CONTACT_ADD2,
		tgt.PMT_CONTACT_CITY,
		tgt.PMT_CONTACT_STATE,
		tgt.PMT_CONTACT_ZIP,
		tgt.PMT_CONTACT_COUNTRY,
		tgt.PMT_SPEC_DELIVERY,
		tgt.PAYMENT_METHOD AS SRC_PAYMENT_METHOD
		
FROM 
	(
		SELECT 
				tgt.*,
				/* SAP Bank Account Number validation logic*/
	  
				CASE 	WHEN tgt.LNBKN <> 0 AND ISNULL(tgt.BANK_ACCOUNT_NUMBER_UPDT_P,'')!=''  
						THEN EDW_PREPROD.dbo.BANK_ATT_VALIDATIONS (tgt.LNBKN,tgt.BANK_COUNTRY1,tgt.PRBKN,tgt.BANK_ACCOUNT_NUMBER_UPDT_P) 
						ELSE 0 
				END AS BANK_ACCT_Error_Code	
				/*	  
				Derive updated SAP payment method and error code based on business rules:
				1. If SAP_PAYMENT_METHOD is blank, both SAP_ABA and Bank Account Number are present and Bank key is neither missing / duplicate on swift ref, then set SAP payment method to 'T' and error code to '0'.
				2. If SAP_PAYMENT_METHOD is blank, both SAP_ABA and Bank Account Number are present, and Bank key is missing on swiftref, then set error code to '12'.
				3. If SAP_PAYMENT_METHOD is blank, both SAP_ABA and Bank Account Number are present, and Bank key is duplicate on swiftref, then set error code to '18'.
				4. Otherwise, retain previous values.	
				*/

				,CASE 	WHEN ISNULL(tgt.SAP_PAYMENT_METHOD_UPDT,'') ='' AND ISNULL(tgt.BANK_ACCOUNT_NUMBER_UPDT_P,'') !='' 
						AND ISNULL(tgt.SAP_ABA_UPDT,'')!=''  AND  ISNULL(tgt.PM_MISSING_FLAG,'')!='M' and ISNULL(tgt.PM_DUPLICATE_FLAG,'')!='D' THEN 'T'
						ELSE tgt.SAP_PAYMENT_METHOD_UPDT 
				END AS SAP_PAYMENT_METHOD_UPDT_NEW
				,CASE 	WHEN ISNULL(tgt.SAP_PAYMENT_METHOD_UPDT,'') ='' AND ISNULL(tgt.BANK_ACCOUNT_NUMBER_UPDT_P,'') !='' 
						AND ISNULL(tgt.SAP_ABA_UPDT,'')!=''  AND  ISNULL(tgt.PM_MISSING_FLAG,'')!='M' and ISNULL(tgt.PM_DUPLICATE_FLAG,'')!='D' THEN '0'
						WHEN ISNULL(tgt.SAP_PAYMENT_METHOD_UPDT,'') ='' AND ISNULL(tgt.BANK_ACCOUNT_NUMBER_UPDT_P,'') !='' 
						AND ISNULL(tgt.SAP_ABA_UPDT,'')!=''  AND  ISNULL(tgt.PM_MISSING_FLAG,'')='M' THEN '12'
						WHEN ISNULL(tgt.SAP_PAYMENT_METHOD_UPDT,'') ='' AND ISNULL(tgt.BANK_ACCOUNT_NUMBER_UPDT_P,'') !='' 
						AND ISNULL(tgt.SAP_ABA_UPDT,'')!=''  AND  ISNULL(tgt.PM_DUPLICATE_FLAG,'')='D' THEN '18'
						ELSE tgt.Error_Code_UPDT 
				END AS Error_Code_UPDT_NEW

		FROM 
			(
				SELECT 		
						tgt.*,
						VC.PRBLZ AS PRBLZ,
						VC.PRBKN AS PRBKN,
						VC.PRBKS AS PRBKS,
						VC.LNBKS AS LNBKS,
						VC.LNBLZ AS LNBLZ,
						VC.LNBKN AS LNBKN,
						tgt.SAP_ABA   AS SAP_ABA_UPDT,
						CASE 	WHEN tgt.SAP_PAYMENT_METHOD !='Z' AND tgt.SAP_PAYMENT_METHOD !='' AND ISNULL(tgt.BANK_COUNTRY1,'')='' THEN 'Z'
								ELSE tgt.SAP_PAYMENT_METHOD 
						END AS SAP_PAYMENT_METHOD_UPDT,
						CASE 	WHEN tgt.SAP_PAYMENT_METHOD !='Z' AND  tgt.SAP_PAYMENT_METHOD !='' AND ISNULL(tgt.BANK_COUNTRY1,'')='' THEN '17'
								ELSE tgt.Error_Code 
						END AS Error_Code_UPDT,
							 
						/* zeros Padding to Bank Account Number for those countries which having rule for exact length */

						CASE 	WHEN VC.LNBKN <>0 AND ISNULL(tgt.BANK_ACCOUNT_NUMBER_UPDT,'')!='' AND LEN(tgt.BANK_ACCOUNT_NUMBER_UPDT) <= VC.LNBKN  AND VC.PRBKN  IN ('3','4','7','8')
								THEN RIGHT(REPLICATE('0', VC.LNBKN ) + tgt.BANK_ACCOUNT_NUMBER_UPDT, VC.LNBKN) 			     
								ELSE tgt.BANK_ACCOUNT_NUMBER_UPDT 
								END AS BANK_ACCOUNT_NUMBER_UPDT_P 
				FROM 
					(	-- Extract SAP Payment method and Bank country
						SELECT 	
								tgt.*,
								tgt.BANK_COUNTRY_UPDT AS BANK_COUNTRY1,
						--CASE	WHEN T1.SOURCE_KEY IS NOT NULL AND ISNULL(tgt.PAYEE_COUNTRY_CODE,'')!='' AND ISNULL(tgt.BANK_COUNTRY_UPDT,'')=''  THEN tgt.PAYEE_COUNTRY_CODE --Payee country
						--		ELSE tgt.BANK_COUNTRY_UPDT
						--		END AS BANK_COUNTRY1,

								CASE	WHEN CAST(tgt.PAYMENT_AMOUNT AS DECIMAL(30,2)) < 0 THEN ''
										WHEN tgt.BANK_ACCOUNT_NUMBER_UPDT IS NULL AND UPPER(TRIM(tgt.PAYMENT_METHOD)) IN ('ACH','RUSH WIRE') THEN 'Z' -- where bank account# is missing for wire
										WHEN T4.SOURCE_KEY IS NOT NULL THEN T4.PAYMENT_METHOD
										WHEN T1.SOURCE_KEY IS NOT NULL THEN T1.PAYMENT_METHOD -- where country is not needed for PM
										WHEN T2.SOURCE_KEY IS NOT NULL THEN T2.PAYMENT_METHOD  -- where country is needed and we have country
										WHEN T3.SOURCE_KEY IS NOT NULL AND ISNULL(tgt.BANK_COUNTRY_UPDT,'')!='' THEN  T3.PAYMENT_METHOD  -- where country is needed and we have non country
										WHEN MISSING_FLAG='M' THEN 'Z'
										WHEN DUPLICATE_FLAG='D' THEN 'Z'
										WHEN ISNULL(tgt.BANK_COUNTRY_UPDT,'')='' THEN 'Z'
										ELSE 'Z' -- which are not paid by SAP
										END AS SAP_PAYMENT_METHOD,
								CASE 	WHEN CAST(tgt.PAYMENT_AMOUNT AS DECIMAL(30,2)) < 0 THEN '0'
										WHEN tgt.BANK_ACCOUNT_NUMBER_UPDT IS NULL AND UPPER(TRIM(tgt.PAYMENT_METHOD)) IN ('ACH','RUSH WIRE') THEN '11' -- where bank account# is missing for wire
										WHEN T4.SOURCE_KEY IS NOT NULL THEN '0'
										WHEN T1.SOURCE_KEY IS NOT NULL THEN '0' -- where country is not needed for PM
										WHEN T2.SOURCE_KEY IS NOT NULL THEN '0'  -- where country is needed and we have country
										WHEN T3.SOURCE_KEY IS NOT NULL AND ISNULL(tgt.BANK_COUNTRY_UPDT,'')!='' THEN '0'  -- where country is needed and we have non country
										WHEN MISSING_FLAG='M' THEN '12'
										WHEN DUPLICATE_FLAG='D' THEN '18'
										WHEN ISNULL(tgt.BANK_COUNTRY_UPDT,'')='' THEN '17'
										ELSE '13' -- which are not paid by SAP
										END AS Error_Code,
										tgt.ABA_NUMBER AS SAP_ABA,
								COALESCE(T1.FLAG,T2.FLAG,T3.FLAG,T4.FLAG) AS FLAG

						FROM 
							(	
								SELECT 
										tgt.*,
										SUBSTRING(tgt.BANK_ACCOUNT_NUMBER, PATINDEX('%[^0]%', tgt.BANK_ACCOUNT_NUMBER), LEN(tgt.BANK_ACCOUNT_NUMBER)) AS BANK_ACCOUNT_NUMBER_UPDT,
										--BANK_COUNTRY AS BANK_COUNTRY_UPDT,
										CASE WHEN ISNULL(BANK_COUNTRY,'') = '' AND PAYMENT_METHOD NOT IN ('ACH','RUSH WIRE') THEN PAYEE_COUNTRY_CODE
											 ELSE BANK_COUNTRY 
											 END AS BANK_COUNTRY_UPDT
								FROM tgt_final tgt
							) tgt	
							LEFT OUTER JOIN T1 ON UPPER(TRIM(ISNULL(tgt.L01,'')))= UPPER(TRIM(ISNULL(T1.L01,'')))
									AND CAST(tgt.SOURCE_KEY AS VARCHAR)= CAST(T1.SOURCE_KEY AS VARCHAR)
									AND UPPER(TRIM(ISNULL(tgt.PAYMENT_METHOD,'')))= UPPER(TRIM(ISNULL(T1.SOURCE_SYSTEM_CODE,'')))
									AND UPPER(TRIM(ISNULL(tgt.CURRENCY,'')))= UPPER(COALESCE(TRIM(NULLIF(T1.PAYMENT_CURRENCY,'')),TRIM(ISNULL(tgt.CURRENCY,''))))
									AND ISNULL(tgt.PAYEE_LENGTH_FLAG,0) = UPPER(TRIM(ISNULL(NULLIF(T1.PAYEE_LENGTH_FLAG,''),0)))
							LEFT OUTER JOIN T2 ON UPPER(TRIM(ISNULL(tgt.L01,'')))= UPPER(TRIM(ISNULL(T2.L01,'')))
									AND CAST(tgt.SOURCE_KEY AS VARCHAR)=CAST(T2.SOURCE_KEY AS VARCHAR)
									AND UPPER(TRIM(ISNULL(tgt.PAYMENT_METHOD,'')))= UPPER(TRIM(ISNULL(T2.SOURCE_SYSTEM_CODE,'')))
									AND UPPER(TRIM(ISNULL(tgt.CURRENCY,'')))= UPPER(COALESCE(TRIM(NULLIF(T2.PAYMENT_CURRENCY,'')),TRIM(ISNULL(tgt.CURRENCY,''))))
									AND ISNULL(tgt.PAYEE_LENGTH_FLAG,0) = UPPER(TRIM(ISNULL(NULLIF(T2.PAYEE_LENGTH_FLAG,''),0)))
									AND UPPER(TRIM(ISNULL(tgt.BANK_COUNTRY_UPDT,''))) = UPPER(TRIM(ISNULL(T2.RECIPIENT_BANK_COUNTRY,'')))
							LEFT OUTER JOIN  T3 ON UPPER(TRIM(ISNULL(tgt.L01,'')))= UPPER(TRIM(ISNULL(T3.L01,'')))
									AND CAST(tgt.SOURCE_KEY AS VARCHAR) = CAST(T3.SOURCE_KEY AS VARCHAR)
									AND UPPER(TRIM(ISNULL(tgt.PAYMENT_METHOD,'')))= UPPER(TRIM(ISNULL(T3.SOURCE_SYSTEM_CODE,'')))
									AND UPPER(TRIM(ISNULL(tgt.CURRENCY,'')))= UPPER(COALESCE(TRIM(NULLIF(T3.PAYMENT_CURRENCY,'')),TRIM(ISNULL(tgt.CURRENCY,''))))
									AND ISNULL(NULLIF(tgt.PAYEE_LENGTH_FLAG,''),0) = UPPER(TRIM(ISNULL(NULLIF(T3.PAYEE_LENGTH_FLAG,''),0)))
							LEFT OUTER JOIN  T4 ON UPPER(TRIM(ISNULL(tgt.L01,'')))= UPPER(TRIM(ISNULL(T4.L01,'')))
									AND CAST(tgt.SOURCE_KEY AS VARCHAR)=CAST(T4.SOURCE_KEY AS VARCHAR)
									AND UPPER(TRIM(ISNULL(tgt.PAYMENT_METHOD,'')))= UPPER(TRIM(ISNULL(T4.SOURCE_SYSTEM_CODE,'')))
									AND UPPER(TRIM(ISNULL(tgt.CURRENCY,'')))= UPPER(COALESCE(TRIM(NULLIF(T4.PAYMENT_CURRENCY,'')),TRIM(ISNULL(tgt.CURRENCY,''))))
									AND ISNULL(tgt.PAYEE_LENGTH_FLAG,0) = UPPER(TRIM(ISNULL(NULLIF(T4.PAYEE_LENGTH_FLAG,''),0)))
									AND UPPER(TRIM(ISNULL(tgt.PMT_SPEC_DELIVERY_CODE,''))) COLLATE DATABASE_DEFAULT = UPPER(TRIM(ISNULL(T4.SPEC_DELIVERY_CODE,''))) COLLATE DATABASE_DEFAULT

					) tgt
					LEFT OUTER JOIN EDW_PREPROD.dbo.CLAIM_PAYMENT_VALIDATION_CODES VC
						ON ISNULL(tgt.BANK_COUNTRY1,'')=ISNULL(VC.LAND1,'')
			)tgt

	) tgt 
	LEFT OUTER JOIN EDW_PREPROD.DBO.CLAIM_PAYMENT_VALIDATION_Rules vr 
		ON TRIM(tgt.Error_Code_UPDT_NEW) = TRIM(vr.rule_no)
	LEFT OUTER JOIN EDW_PREPROD.DBO.CLAIM_PAYMENT_VALIDATION_Rules vr_bank_acc
		ON tgt.PRBKN = vr_bank_acc.rule_no
 
Print '**** IVOS Data loading completed****'
						
		/*Gather info for etl_controller*/
			
		--SET @vn_rows_processed = ROWCOUNT_BIG()
		SELECT  @vn_rows_processed = COUNT(*)
        FROM [EDW_PREPROD].[dbo].[Claim_Payment_Bank_Info] (NOLOCK)
        WHERE Insert_Datetime >=@vdt_process_start_datetime
		SET @vn_last_processed_event_id = SCOPE_IDENTITY()
		SET @vdt_process_end_datetime = CURRENT_TIMESTAMP
		SELECT  @vn_max_event_id = ISNULL(@vn_last_processed_event_id,@vn_max_event_id)
										 
		SELECT  @vdt_data_datetime = ( SELECT   sql_date
									   FROM     ETL.dbo.day
									   WHERE    today = 1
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

