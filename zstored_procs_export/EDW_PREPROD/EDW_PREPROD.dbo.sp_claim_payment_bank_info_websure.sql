-- Database: EDW_PREPROD
-- Schema: dbo
-- Procedure: sp_claim_payment_bank_info_websure


-- [dbo].[sp_claim_payment_bank_info_websure] '2025-01-01' 
CREATE  PROCEDURE [dbo].[sp_claim_payment_bank_info_websure]
(@accounting_period_date Date  )
AS

/*****************************************************************************
**		Name:	dbo.sp_claim_payment_bank_info_websure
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

Print '***** WEBSURE Data loading started****'


;WITH SOURCE_QUERY AS 
-- Extract Banking attributes from Source 
(
	SELECT 	ct.TransRef
			,CAST(CAST(ct.ClaimCode AS VARCHAR(20)) + '_' + CAST(ISNULL(ct.InsuredID, '-9999') AS VARCHAR(20)) + '_' + ISNULL(CAST(ct.SettlementID AS VARCHAR(20)), 'Uncoded') AS VARCHAR(200)) AS CLM_TRN_HDR_CD
			,CAST(CAST(ct.ClaimCode AS VARCHAR(20)) + '_' + CAST(ISNULL(ct.InsuredID, '-9999') AS VARCHAR(20)) + '_' + ISNULL((CAST(ISNULL(ct.LocationCode, 99999) AS VARCHAR(20))), '99999') AS VARCHAR(50)) AS SEC_CD
			,'1' AS CLM_TRN_AMT_CD		
			,CAST(ISNULL(qa_payee.AccountID, '') AS VARCHAR(30)) AS Payee_Code_SRC
			,CAST(ISNULL(mpe.PAYEE_CD, 'Not classified at this level') AS VARCHAR(30)) AS Payee_Code
			,CAST(qa_payee.AccountName AS VARCHAR(200)) AS Payee
			,CAST(ct.SettlementCurrency AS VARCHAR(6)) AS Payment_Currency
			,CAST((LTRIM(RTRIM((CAST(ISNULL((NULLIF(pol.CertificateNumber, '')), '-9999') AS  VARCHAR(15)) + '/' + CAST(ISNULL(pol.PolicyCode, '-9999') AS  VARCHAR(10)))))) AS VARCHAR(50)) AS Policy_Number
			,CAST(ct.ClaimCode AS VARCHAR(50)) AS Claim_Number
			,CAST('AWAE' AS VARCHAR(20)) AS Carrier  -- hardcoded in EDW
			,CASE 	WHEN ct.DepartmentCode IN ('MAN') THEN 'MANCHESTER'
					WHEN ct.DepartmentCode IN ('DUB') THEN 'DUBLIN'
					ELSE 'LONDON'
					END AS Branch  -- proposed
			,CAST(DL3M.L3_Name AS VARCHAR(50)) AS Product_Department_Name  -- not in genius table
			,CAST(DL3M.L3 AS VARCHAR(15)) AS Product_Department_Code  -- not in genius table
			,CAST(ISNULL(qa_broker.AccountName, '') AS VARCHAR(200)) AS Broker
			,CAST(ISNULL(qa_broker.AccountID, '') AS VARCHAR(10)) AS AccountCode
			,CAST(ISNULL(qa_broker.AccountName, '') AS VARCHAR(50)) AS AccountName
			,CAST(ISNULL(qa_client.AccountName, '') AS VARCHAR(200)) AS Insured
			,CAST(ISNULL(sett.Name, '') AS VARCHAR(50)) AS Movement_Type
			,ct.SettlementDate AS Transaction_Date
			,CAST(ISNULL(payn.Name, '') AS VARCHAR(50)) AS Payment_Type
			,CAST(ct.TransRef AS VARCHAR(20)) AS AuditNumber
			,CAST(ct.AmountSCY AS DECIMAL(18,2)) AS Payment_Amount
			,CAST(ISNULL(qa_payee.BankAccNumber, '') AS VARCHAR(100)) AS Account_Number
			,CAST(REPLACE(REPLACE(ISNULL(qa_payee.BankIBAN, ''), ' ', ''), '-', '')AS VARCHAR(100) ) AS ABA_Number
			,CAST(ISNULL(qa_payee.SortCode, '') AS VARCHAR(100)) AS Sort_Code
			,CAST((ISNULL(qa_payee.Address1, '') + ', ' + ISNULL(qa_payee.Address2, '') + ', ' + ISNULL(qa_payee.Address3, '') + ', ' + ISNULL(qa_payee.Address4, '') + ', ' + ISNULL(qa_payee.PostCode, '')) AS VARCHAR(250)) AS ADDRESS
			,CAST(ISNULL(ch_auth.CLM_HNDLR_NAME, '') AS VARCHAR(50)) AS Authorized_By
			,ct.SettlementDate AS Authorized_On
			,CAST(ISNULL(ch_ent.CLM_HNDLR_NAME, '') AS VARCHAR(100)) AS Entered_By
			,ct.SettlementDate AS Entered_On
			,CAST((ISNULL(tcs.TheirRef, '') + ISNULL(tcs.Notes, '')) AS VARCHAR(50)) AS Their_Reference
			,CAST(ISNULL(qa_payee.Telephone, '') AS VARCHAR(100)) AS Contact_Phone
			,CAST((CASE WHEN CHARINDEX('@', ISNULL(qa_payee.Email, '')) = 0 THEN '' ELSE qa_payee.Email END) AS VARCHAR(250)) AS Email_Notification
			,ct.SettlementType AS SettlementType
			,CAST(ISNULL(payn.Name, '') AS VARCHAR(25))  AS PAYMENTMETHOD
			,CAST(ISNULL(payn.Name, '') AS VARCHAR(30)) AS PAYMENTDELIVERYTYPE
	FROM 
		aw_stg.websure.qryEDW_ClaimTransactions ct
		LEFT OUTER JOIN aw_stg.websure.qryEDW_Policy pol
		ON ct.PolicyCode = pol.PolicyCode
		LEFT OUTER JOIN AW_STG.websure.tblAccount qa_client
		ON ct.ClientCode = qa_client.AccountID
		LEFT OUTER JOIN aw_stg.websure.qryEDW_NLTransactions nlt
		ON CAST(ct.TransRef AS VARCHAR(20)) = nlt.PaymentRef  -- need to join on something else?
		AND nlt.ClaimCode=ct.ClaimCode
		AND nlt.AccountCode NOT IN ('AW','UWACC1')
		LEFT OUTER JOIN AW_STG.websure.tblAccount qa_payee
		ON nlt.AccountCode = qa_payee.AccountID
		LEFT OUTER JOIN AW_STG.websure.tblAccount qa_broker
		ON ct.AgentCode = qa_broker.AccountID
		LEFT OUTER JOIN EDW_Staging.Websure.ClaimHandler ch_auth
		ON ct.HandlerCode = ch_auth.CLM_HNDLR_CD
		LEFT OUTER JOIN EDW_Staging.Websure.ClaimHandler ch_ent
		ON ct.UserID = ch_ent.CLM_HNDLR_CD
		LEFT OUTER JOIN AW_STG.websure.qryEDW_PolicyInsuredItem i ON ct.PolicyCode = i.PolicyCode
		AND ct.InsuredID = i.InsuredID
		LEFT OUTER JOIN DM_DataStandard.websure.PolicyLOB LOB ON LOB.websureSectioncode = SUBSTRING(LEFT(i.PremiumID, 4), 1, CASE WHEN (CHARINDEX(' ', i.PremiumID) - 1) <= 0 THEN 4 ELSE (CHARINDEX(' ', i.PremiumID) - 1) END)
		LEFT OUTER JOIN DM_DataStandard.dbo.DirectL3Mapping DL3M
		ON LOB.ProductDepartmentCode COLLATE DATABASE_DEFAULT = DL3M.PROD_DEPT_CD
		LEFT OUTER JOIN AW_STG.websure.tblClaimSettlement tcs
		ON ct.ClaimCode = tcs.ClaimID
		AND ct.TransRef = tcs.TransRef
		LEFT OUTER JOIN aw_stg.websure.qryEDW_Lookup sett
		ON ct.SettlementType = sett.Code
		AND sett.ListID = 'CLMSETTYPE'
		LEFT OUTER JOIN aw_stg.websure.qryEDW_Lookup payn
		ON tcs.PayMethod = payn.Code
		AND payn.ListID = 'PayMClmSet'
 		LEFT OUTER JOIN EDW_PREPROD.dbo.MAP_PAYEE_EDW mpe
		ON CASE	WHEN qa_payee.AccountID IS NULL THEN 'Not classified at this level'
				WHEN qa_payee.AccountID = '' THEN 'Not classified at this level'
				WHEN LEN(qa_payee.AccountID) > 7 THEN LEFT(qa_payee.AccountID, 10)
				ELSE 'WEB' + qa_payee.AccountID 
				END COLLATE DATABASE_DEFAULT = mpe.Payee_CD
        AND mpe.END_DATE = '9999-12-31 00:00:00.000'
        LEFT OUTER JOIN AW_STG.websure.tblClaim Clm
		ON Clm.ClaimID = ct.ClaimCode
		WHERE 1 = 1
		AND ct.SchemeCode IN (612, 672, 692)
		AND pol.CoverFrom >= '2017-12-16'
		AND ct.AmountOCY != 0
		AND Clm.LossDate BETWEEN Clm.CoverFrom AND Clm.CoverTo  -- new
		AND Clm.CoverFrom >= '2017-12-16'
)
,
tgt AS 
-- Extract Claim Payment attributes and augument it with Banking attributes from Source
(
SELECT 	tgt.*,
        CASE WHEN ISNULL(tgt.SORT_CODE,'') = '' AND ISNULL(tgt.IBAN,'') != '' AND ISNULL(IB.BANK_COUNTRY,'') COLLATE DATABASE_DEFAULT != '' 
			 THEN SUBSTRING(TRIM(tgt.IBAN),IB.BANK_KEY_POS,IB.BANK_KEY_LEN) 
			 ELSE ISNULL(tgt.Sort_Code,'')	
			 END AS SAP_ABA,
        CASE WHEN ISNULL(tgt.BANK_ACCOUNT_NUMBER,'') = '' AND ISNULL(tgt.IBAN,'') != '' AND ISNULL(IB.BANK_COUNTRY,'') COLLATE DATABASE_DEFAULT != '' 
			 THEN SUBSTRING(TRIM(tgt.IBAN),IB.BNK_ACC_POS,IB.BNK_ACC_LEN)  
			 ELSE ISNULL(tgt.BANK_ACCOUNT_NUMBER,'') 
			 END AS BANK_ACCOUNT_NUMBER_UPDT,
        CASE WHEN ISNULL(tgt.IBAN,'')!='' THEN SUBSTRING(ISNULL(tgt.IBAN,''), 1, 2)
		     ELSE COUNTRY_CODE  COLLATE DATABASE_DEFAULT
			 END AS PAYEE_COUNTRY_CODE  
			 
FROM 
	(       
	SELECT   
		NULL AS ABA_NUMBER,
		S.AccountName AS ACCOUNT_NAME, 
		NULL AS ACCOUNT_NUMBER, 
		NULL AS ACCOUNT_TYPE, 
		COALESCE(S.ADDRESS,map_payee.Payee_Addr  COLLATE DATABASE_DEFAULT  ) AS ADDRESS,
		NULL AS ALTERNATE_CLAIM,
		NULL AS APPROVAL_STATUS,
		rs_direct_claim.ATTORNEY_1099 AS ATTORNEY_1099,
		rs_direct_claim.audit_number AS AUDIT_NUMBER,
	    s.AuditNumber AS Audit_Number_SRC,
		COALESCE(S.Authorized_By,map_claim.AUTH_BY_NAME COLLATE DATABASE_DEFAULT  ) AS AUTHORIZED_BY,
		COALESCE(S.Authorized_On,d.sql_date) AS AUTHORIZED_ON,
		NULL AS BANK_ID,
		NULL AS BANK_NAME, 
		s.Account_Number AS BANK_ACCOUNT_NUMBER_ORIGINAL,
		REPLACE(REPLACE(REPLACE(ISNULL(s.Account_Number,''),'-',''),' ',''),CHAR(160),'') COLLATE DATABASE_DEFAULT AS BANK_ACCOUNT_NUMBER,
		NULL AS Bank_Branch,
	    NULL AS Bank_code,
	    CASE WHEN ISNULL(S.ABA_Number,'')!='' THEN SUBSTRING(ISNULL(S.ABA_Number,''), 1, 2)
		     ELSE NULL 
		END AS BANK_COUNTRY_IBAN,
		NULL AS Bank_Branch_code,
		COALESCE(S.Branch,map_plcy_direct.BRANCH_CD COLLATE DATABASE_DEFAULT  ) AS BRANCH,
		map_plcy_direct.BRKR_CD AS Brkr_cd,
	    NULL AS BSB,
		COALESCE(S.carrier ,map_plcy_direct.insrd_cd  COLLATE DATABASE_DEFAULT  ) AS CARRIER,
		COALESCE(S.Claim_Number,map_claim.CLM_MSTR_REF COLLATE DATABASE_DEFAULT  ) AS CLAIM_NUMBER,
		map_claim.CLM_NAME  AS  CLAIM_TRANSACTION_DESCRIPTION,
		map_claim.CLAIMANT_NAME AS CLAIMANT,
		rs_direct_claim.CLAIMANT_OTHER_INCOME_1099 AS CLAIMANT_OTHER_INCOME_1099, 
		NULL AS COMMENT, 
		NULL AS COMPANY_REG_NUMBER, 
		NULL AS CONTACT, 
		NULL AS CONTROL_KEY,
		rs_direct_claim.coverage AS COVERAGE, 
		map_orig_curr.ORIG_CURR_CD   AS CURRENCY,
		NULL AS CURRENCY_DATE,
		map_claim.DT_LOSS_FROM AS DATE_OF_LOSS,
		NULL AS DELIVERY, 
		S.Email_Notification AS EMAIL_NOTIFICATION,
		COALESCE(S.entered_by,map_claim.ULU_CD  COLLATE DATABASE_DEFAULT  ) AS ENTERED_BY,
		COALESCE(S.Entered_On ,d.sql_date) AS ENTERED_ON,
		S.ABA_Number AS IBAN,
	    NULL AS IFSC_Code,
		COALESCE(S.Insured,map_plcy_direct.ASSRD_NAME  COLLATE DATABASE_DEFAULT  ) AS INSURER_NAME,
		rs_direct_claim.INVOICE_NUMBER AS INVOICE_NUMBER,
		rs_direct_claim.MEDICAL_1099 AS MEDICAL_1099, 
		NULL AS NRIC,
	    NULL AS Order_Party_ref, 
		NULL AS PARTIAL_FINAL,
		COALESCE(S.payee,map_payee.PAYEE_NAME COLLATE DATABASE_DEFAULT  ) AS PAYEE,
		NULL AS PAYEE_BANK_DETAILS,
		NULL AS PAYEE_NAME2,
		NULL AS PAYEE_NAME3,
		map_payee.PAYEE_ADDR_LN_3 AS PAYEE_CITY,
		COALESCE(S.Payee_Code,map_payee.PAYEE_CD COLLATE DATABASE_DEFAULT  ) AS PAYEE_CODE,
		map_payee.PAYEE_CTRY AS PAYEE_COUNTRY,
		map_payee.PAYEE_LEGEL_NM AS PAYEE_LEGAL_NAME,
		NULL AS PAYEE_LEGAL_NAME2,
		map_payee.PAYEE_ST AS PAYEE_STATE,
		map_payee.PAYEE_POST_CD AS PAYEE_ZIP,
		rs_direct_claim.TRN_AMT AS PAYMENT_AMOUNT,
		COALESCE(S.PAYMENTMETHOD,rs_direct_claim.PAYMENTMETHOD  COLLATE DATABASE_DEFAULT  ) AS PAYMENT_METHOD,
		rs_direct_claim.PAYMENT_AUTH_DATE AS PAYMENT_PROCESS_DATE,
		COALESCE(S.PAYMENTDELIVERYTYPE,rs_direct_claim.PAYMENTDELIVERYTYPE COLLATE DATABASE_DEFAULT  ) AS PAYMENT_TYPE,  
		map_plcy_direct.PLCY_NBR AS POLICY_NUMBER, 
		NULL AS PRIMARY_ACCOUNT,
	    NULL AS REFERENCE,
		mvmt2.CLAIM_MVMT_TYPE_2_NAME AS RESERVE_CATEGORY,
		S.SettlementType AS SETTLEMENT_TYPE,
		REPLACE(REPLACE(REPLACE(REPLACE(ISNULL(S.Sort_Code, ''), ' ', ''), '-', ''),NCHAR(160), ''),NCHAR(8211),'')  AS Sort_Code, 
		NULL AS SUBCLAIM,
		NULL AS SWIFT_CODE,
		map_payee.PAYEE_TAX_ID AS TAX_ID,
	    S.Their_Reference AS Their_Reference,
		NULL AS TRANSACTION_TYPE, 
		NULL AS UEN,
		NULL AS VENDOR_NO,
		map_payee.PAYEE_VENDOR_TYPE AS VENDOR_TYPE,
		
		-- Additional fields
		rs_direct_claim.source_key AS SOURCE_KEY,
		rs_direct_claim.TRANSACTION_REFERENCE AS TRANSACTION_REFERENCE,
		rs_direct_claim.FDR_AuditNumber AS FDR_AUDITNUMBER,
		INSERT_DATETIME =@INSERT_DATETIME,
		rs_direct_claim.accounting_period_date AS ACCOUNTING_PERIOD_DATE,
		S.CLM_TRN_HDR_CD AS CLM_TXN_HDR,
	    s.SEC_CD AS clm_sect_cd,
		s.clm_trn_amt_cd AS clm_trn_amt_cd,
		rs_direct_claim.L01 AS L01,
		'0'  AS PAYEE_LENGTH_FLAG,
		ISNULL(CC.Country_code,'') AS COUNTRY_CODE,
		CASE WHEN SUBSTRING(rs_direct_claim.TRANSACTION_REFERENCE,1,1)='R' OR SUBSTRING(rs_direct_claim.TRANSACTION_REFERENCE,1,1)='C' THEN 'Y'
			 ELSE 'N' 
		END AS REV_CORR_FLAG

	FROM 
		EDW_PREPROD.whsusr.RS_DIRECT_CLAIM rs_direct_claim WITH (NOLOCK)
		INNER JOIN EDW_PREPROD.DBO.MAP_POLICY_DIRECT map_plcy_direct ON map_plcy_direct.BE_ID = rs_direct_claim.DIRECT_MSTR_PLCY_OID 
		AND rs_direct_claim.source_key = map_plcy_direct.source_key
		INNER JOIN EDW_PREPROD.dbo.map_claim_edw  map_claim ON rs_direct_claim.CLM_SECT_OID = map_claim.BE_ID
		INNER JOIN edw_preprod.dbo.MAP_PAYEE_EDW map_payee ON rs_direct_claim.payee_oid = map_payee.be_id 
		INNER JOIN EDW_PREPROD.dbo.MAP_ORIGINAL_CURRENCY map_orig_curr ON map_orig_curr.BE_ID = rs_direct_claim.ORIG_ORIG_CURR_OID
		LEFT OUTER JOIN ETL.dbo.day d ON rs_direct_claim.ENTRY_DATE_DAY__OID = d.be_id
		LEFT OUTER JOIN EDW_PREPROD.[cognos].[att_claim_payment_authori] auth ON rs_direct_claim.claim_payment_auth_oid=auth.old_be_id AND auth.end_date = '9999-12-31'
		LEFT OUTER JOIN EDW_PREPROD.dbo.MAP_CLAIM_MVMT_TYPE2  mvmt2 ON mvmt2.be_id = rs_direct_claim.CLAIM_MVMT_TYPE_2_OID 
	    LEFT OUTER JOIN EDW_PREPROD.[cognos].[att_clm_sect] cs ON cs.old_be_id = rs_direct_claim.CLM_SECT_OID AND cs.end_date = '9999-12-31'
		LEFT OUTER JOIN Source_Query AS S ON  S.CLM_TRN_HDR_CD = rs_direct_claim.TRANSACTION_REFERENCE COLLATE DATABASE_DEFAULT 
	    AND cs.clm_sect_cd COLLATE DATABASE_DEFAULT = s.SEC_CD COLLATE DATABASE_DEFAULT
        LEFT OUTER JOIN EDW_PREPROD.DBO.Country_code CC ON CC.Country = map_payee.PAYEE_CTRY
    	WHERE rs_direct_claim.source_key='11'
		AND map_plcy_direct.source_key='11'
		AND OUTSTANDING_PAYMENT_OID='508678' AND rs_direct_claim.RI_ATTACHMENT_SEQUENCE_OI='508699'                        
		AND is_procede IS NULL
	    AND rs_direct_claim.accounting_period_date >= '2024-01-01 00:00:00.000' AND rs_direct_claim.accounting_period_date <= '2025-08-01 00:00:00.000'
		--AND rs_direct_claim.accounting_period_date=@accounting_period
	    --AND NOT EXISTS (
		--SELECT 1
		--FROM dbo.Claim_Payment_Bank_Info cp
		--WHERE cp.FDR_AuditNumber = rs_direct_claim.FDR_AuditNumber AND cp.SOURCE_KEY='11')
	)tgt
	LEFT OUTER JOIN EDW_PREPROD.DBO.IBAN_RULES IB ON tgt.BANK_COUNTRY_IBAN=IB.BANK_COUNTRY COLLATE DATABASE_DEFAULT
)
,
wrk_bp AS
-- Join with Swift Ref on Bank Key to extract Bank Country
(
SELECT  tgt.AUDIT_NUMBER,
tgt.SAP_ABA,
		TRIM(ISNULL(swift_ref.[Bank Country/Region],''))  AS BANK_COUNTRY,
		tgt.SOURCE_KEY AS SOURCE_KEY
FROM tgt 
LEFT OUTER JOIN [EDW_PREPROD].[DBO].[SwiftRef] swift_ref ON TRIM(ISNULL(swift_ref.[Bank Key],'')) = tgt.SAP_ABA COLLATE DATABASE_DEFAULT
AND TRIM(ISNULL(swift_ref.[Bank Country/Region],''))=tgt.PAYEE_COUNTRY_CODE COLLATE DATABASE_DEFAULT
)   
,
bp_dups AS
-- Logic to check duplicates on Swift Ref
(
SELECT COUNT(*) AS CNT,ISNULL(AUDIT_NUMBER,'') AS AUDIT_NUMBER
FROM wrk_bp
GROUP BY ISNULL(AUDIT_NUMBER,'') HAVING COUNT(*) > 1
)
,
bp AS 
-- Prioritize Bank Country = GB in case of multiple countries on Swift ref
( 
SELECT SOURCE_KEY,AUDIT_NUMBER,MAX(BANK_COUNTRY) AS BANK_COUNTRY FROM wrk_bp
GROUP BY SOURCE_KEY,AUDIT_NUMBER   
)  
,
tgt_final AS 
-- -- Check for missing Bank key / duplicate Bank Country on Swift Ref
( 
SELECT 
		tgt.*
		,bp.BANK_COUNTRY AS BANK_COUNTRY
		,CASE WHEN  BP_DUPS.AUDIT_NUMBER IS NOT NULL AND BP_DUPS.CNT > 1 AND UPPER(TRIM(tgt.PAYMENT_METHOD)) IN ('BACS','ACCOUNT') 
		THEN 'D' END AS DUPLICATE_FLAG 
		,CASE WHEN bp.SOURCE_KEY IS NOT NULL AND bp.BANK_COUNTRY='' AND UPPER(TRIM(tgt.PAYMENT_METHOD)) IN ('BACS','ACCOUNT')
		THEN 'M' END AS MISSING_FLAG
	    
FROM tgt
LEFT OUTER JOIN (SELECT *, DENSE_RANK() OVER(PARTITION BY AUDIT_NUMBER ORDER BY BANK_COUNTRY DESC) AS RNK FROM bp) bp ON  ISNULL(bp.AUDIT_NUMBER,'') = ISNULL(tgt.AUDIT_NUMBER,'')
AND RNK = 1 
LEFT OUTER JOIN BP_DUPS ON TRIM(ISNULL(BP_DUPS.AUDIT_NUMBER,''))= TRIM(ISNULL(tgt.AUDIT_NUMBER ,'')) 
)
,
T1 AS
-- SAP Payment Method that do not have criteria for Bank Country 
(
SELECT *,'1' AS FLAG FROM [EDW_PREPROD].[DBO].[SAP_PAYMENT_CODES] WHERE SOURCE_KEY = '11' AND RECIPIENT_BANK_COUNTRY_EXCLUSION = 'N' AND RECIPIENT_BANK_COUNTRY = ''
),
T2 AS
-- SAP Payment Method that do have criteria for certain Bank Country 
(
SELECT *,'2' AS FLAG FROM [EDW_PREPROD].[DBO].[SAP_PAYMENT_CODES] WHERE SOURCE_KEY = '11' AND RECIPIENT_BANK_COUNTRY_EXCLUSION = 'N' AND RECIPIENT_BANK_COUNTRY != ''
),
T3 AS
-- SAP Payment Method that do have criteria except for certain Bank Country 
(
SELECT *,'3' AS FLAG FROM [EDW_PREPROD].[DBO].[SAP_PAYMENT_CODES] WHERE SOURCE_KEY = '11' AND RECIPIENT_BANK_COUNTRY_EXCLUSION = 'Y' 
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
	       ,[FLAG]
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


SELECT  
		tgt.ABA_NUMBER  
		,tgt.ACCOUNT_NAME  
		,tgt.ACCOUNT_NUMBER
		,tgt.ACCOUNT_TYPE
		,tgt.ADDRESS
		,tgt.ALTERNATE_CLAIM
		,tgt.APPROVAL_STATUS
		,tgt.ATTORNEY_1099
		,tgt.AUDIT_NUMBER
		,tgt.Audit_Number_SRC
		,tgt.AUTHORIZED_BY
		,tgt.AUTHORIZED_ON
		,tgt.BANK_COUNTRY1
		,tgt.BANK_NAME
		,tgt.BANK_ACCOUNT_NUMBER_UPDT_P
		,tgt.BANK_ACCOUNT_NUMBER_ORIGINAL
		,tgt.BANK_BRANCH
		,tgt.BANK_CODE
		,tgt.BANK_BRANCH_CODE
		,tgt.BRANCH
		,tgt.Brkr_cd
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
		,tgt.flag
		,tgt.IFSC_Code
		,tgt.INSURER_NAME
		,tgt.INVOICE_NUMBER
		,tgt.MEDICAL_1099
		,tgt.NRIC
		,tgt.Order_Party_ref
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
		,tgt.SAP_ABA_UPDT
		,CASE WHEN (tgt.BANK_ACCT_Error_Code != 0 ) THEN 'Z'
			ELSE tgt.SAP_PAYMENT_METHOD_UPDT_NEW 
		 END AS SAP_PAYMENT_METHOD
		,tgt.SETTLEMENT_TYPE
		,tgt.Sort_code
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
		,tgt.clm_sect_cd
		,tgt.clm_trn_amt_cd 
		,tgt.L01
		,CASE WHEN tgt.BANK_ACCT_Error_Code != 0 THEN tgt.BANK_ACCT_Error_Code
			ELSE tgt.Error_Code_UPDT_NEW 
		 END AS Error_code
		,CASE WHEN tgt.BANK_ACCT_Error_Code != 0 THEN 'BANK_ACCOUNT_NUMBER'+' '+VR_BANK_ACC.[DESC] 
			ELSE VR.[DESC]  
		 END AS Error_DESC
		,tgt.PAYMENT_METHOD AS SRC_PAYMENT_METHOD
		
FROM 
	(
		SELECT 
				tgt.*,
				/* SAP Bank Account Number validation logic*/

				CASE 	WHEN tgt.LNBKN <> 0 AND ISNULL(tgt.BANK_ACCOUNT_NUMBER_UPDT_1,'')!=''  
						THEN EDW_PREPROD.dbo.BANK_ATT_VALIDATIONS(tgt.LNBKN,tgt.BANK_COUNTRY1,tgt.PRBKN,tgt.BANK_ACCOUNT_NUMBER_UPDT_P) 
						ELSE 0 
						END AS BANK_ACCT_Error_Code	
				/*	  
				Derive updated SAP payment method and error code based on business rules:
				1. If SAP_PAYMENT_METHOD is blank, both SAP_ABA and Bank Account Number are present and Bank key is neither missing / duplicate on swift ref, then set SAP payment method to 'T' and error code to '0'.
				2. If SAP_PAYMENT_METHOD is blank, both SAP_ABA and Bank Account Number are present, and Bank key is missing on swiftref, then set error code to '12'.
				3. If SAP_PAYMENT_METHOD is blank, both SAP_ABA and Bank Account Number are present, and Bank key is duplicate on swiftref, then set error code to '18'.
				4. Otherwise, retain previous values.	
				*/					  
				  
				,CASE 	WHEN ISNULL(tgt.SAP_PAYMENT_METHOD_UPDT,'') ='' AND ISNULL(tgt.BANK_ACCOUNT_NUMBER_UPDT_P,'') != '' 
						AND ISNULL(tgt.SAP_ABA_UPDT,'') != ''  AND ISNULL(tgt.MISSING_FLAG,'') != 'M' 
						and ISNULL(tgt.DUPLICATE_FLAG,'') != 'D' THEN 'T'
						ELSE tgt.SAP_PAYMENT_METHOD_UPDT 
						END AS SAP_PAYMENT_METHOD_UPDT_NEW
				,CASE 	WHEN ISNULL(tgt.SAP_PAYMENT_METHOD_UPDT,'') = '' AND ISNULL(tgt.BANK_ACCOUNT_NUMBER_UPDT_P,'') != '' 
						AND ISNULL(tgt.SAP_ABA_UPDT,'') != ''  AND  ISNULL(tgt.MISSING_FLAG,'') != 'M' and ISNULL(tgt.DUPLICATE_FLAG,'') != 'D' THEN '0'
						WHEN ISNULL(tgt.SAP_PAYMENT_METHOD_UPDT,'') ='' AND ISNULL(tgt.BANK_ACCOUNT_NUMBER_UPDT_P,'') != '' 
						AND ISNULL(tgt.SAP_ABA_UPDT,'') != ''  AND  ISNULL(tgt.MISSING_FLAG,'') = 'M' THEN '12'
						WHEN ISNULL(tgt.SAP_PAYMENT_METHOD_UPDT,'') ='' AND ISNULL(tgt.BANK_ACCOUNT_NUMBER_UPDT_P,'') != '' 
						AND ISNULL(tgt.SAP_ABA_UPDT,'') != ''  AND  ISNULL(tgt.DUPLICATE_FLAG,'') = 'D' THEN '18'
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
						tgt.SAP_ABA  AS SAP_ABA_UPDT,
						
						/* zeros Padding to Bank Account Number for those countries which having rule for exact length */
			 
						CASE 	WHEN VC.LNBKN <>0 AND ISNULL(tgt.BANK_ACCOUNT_NUMBER_UPDT_1,'') != '' AND LEN(tgt.BANK_ACCOUNT_NUMBER_UPDT_1) <= VC.LNBKN AND VC.PRBKN  IN ('3','4','7','8')
								THEN RIGHT(REPLICATE('0', VC.LNBKN ) + tgt.BANK_ACCOUNT_NUMBER_UPDT_1, VC.LNBKN) 			     
								ELSE tgt.BANK_ACCOUNT_NUMBER_UPDT_1
								END AS BANK_ACCOUNT_NUMBER_UPDT_P,
						CASE 	WHEN tgt.SAP_PAYMENT_METHOD != 'Z' AND tgt.SAP_PAYMENT_METHOD != ''  AND ISNULL(tgt.BANK_COUNTRY1,'') COLLATE DATABASE_DEFAULT = '' THEN 'Z' 
								ELSE tgt.SAP_PAYMENT_METHOD   END AS SAP_PAYMENT_METHOD_UPDT ,
						CASE 	WHEN tgt.SAP_PAYMENT_METHOD != 'Z' AND  tgt.SAP_PAYMENT_METHOD != ''  AND ISNULL(tgt.BANK_COUNTRY1,'') COLLATE DATABASE_DEFAULT = '' THEN '17' 
								ELSE tgt.Error_Code 
								END AS Error_Code_UPDT
				FROM 
					(	-- Extract SAP Payment method and Bank country
						SELECT   	
								tgt.*,
								BANK_COUNTRY_UPDT AS BANK_COUNTRY1,
								CASE 	WHEN CAST(tgt.PAYMENT_AMOUNT AS DECIMAL(30,2)) < 0 THEN '' 
										WHEN REV_CORR_FLAG = 'Y' THEN ''
										WHEN (ISNULL(tgt.BANK_ACCOUNT_NUMBER_UPDT_1,'')='' AND UPPER(TRIM(tgt.PAYMENT_METHOD)) IN ('BACS','ACCOUNT'))THEN 'Z' -- where bank account# is missing for wire
										WHEN T1.SOURCE_KEY IS NOT NULL THEN T1.PAYMENT_METHOD -- where country is not needed for PM
										WHEN T2.SOURCE_KEY IS NOT NULL THEN  T2.PAYMENT_METHOD  -- where country is needed and we have country
										WHEN T3.SOURCE_KEY IS NOT NULL AND ISNULL(tgt.BANK_COUNTRY_UPDT,'')!='' THEN  T3.PAYMENT_METHOD  -- where country is needed and we have non country
										WHEN MISSING_FLAG = 'M' THEN 'Z' -- Missing on Swift Ref
										WHEN DUPLICATE_FLAG = 'D' THEN 'Z' -- Duplicate on Swift Ref
										WHEN ISNULL(tgt.BANK_COUNTRY_UPDT,'') = ''  THEN 'Z'
										ELSE 'Z' -- which are not paid by SAP
										END AS SAP_PAYMENT_METHOD,
								CASE 	WHEN CAST(tgt.PAYMENT_AMOUNT AS DECIMAL(30,2)) < 0 THEN '0' 
										WHEN REV_CORR_FLAG = 'Y' THEN '0'
										WHEN (ISNULL(tgt.BANK_ACCOUNT_NUMBER_UPDT_1,'')='' AND UPPER(TRIM(tgt.PAYMENT_METHOD)) IN ('BACS','ACCOUNT')) THEN '11' -- where bank account# is missing for wire
										WHEN T1.SOURCE_KEY IS NOT NULL THEN '0'-- where country is not needed for PM
										WHEN T2.SOURCE_KEY IS NOT NULL THEN '0' -- where country is needed and we have country
										WHEN T3.SOURCE_KEY IS NOT NULL AND ISNULL(tgt.BANK_COUNTRY_UPDT,'')!='' THEN  '0'  -- where country is needed and we have non country
										WHEN MISSING_FLAG = 'M' THEN '12' -- Missing on Swift Ref
										WHEN DUPLICATE_FLAG = 'D' THEN '18' -- Duplicate on Swift Ref
										WHEN ISNULL(tgt.BANK_COUNTRY_UPDT,'') = '' THEN '17'
										ELSE '13' -- which are not paid by SAP
										END AS Error_Code
								,COALESCE(T1.FLAG,T2.FLAG,T3.FLAG) AS FLAG
						FROM (
									SELECT	
											tgt.*, 
											CASE WHEN ISNULL(tgt.BANK_COUNTRY,'') = ''  AND tgt.PAYMENT_METHOD NOT IN ('BACS','ACCOUNT') THEN PAYEE_COUNTRY_CODE
												 ELSE tgt.BANK_COUNTRY 
													END AS BANK_COUNTRY_UPDT
											,SUBSTRING(tgt.BANK_ACCOUNT_NUMBER_UPDT, PATINDEX('%[^0]%', tgt.BANK_ACCOUNT_NUMBER_UPDT), LEN(tgt.BANK_ACCOUNT_NUMBER_UPDT)) AS BANK_ACCOUNT_NUMBER_UPDT_1
									  FROM tgt_final tgt
								) tgt

						LEFT OUTER JOIN T1 ON UPPER(TRIM(ISNULL(tgt.L01,''))) = UPPER(TRIM(ISNULL(T1.L01,'')))
									 AND CAST(tgt.SOURCE_KEY AS VARCHAR) = CAST(T1.SOURCE_KEY AS VARCHAR)
									 AND UPPER(TRIM(ISNULL(tgt.PAYMENT_METHOD,''))) = UPPER(TRIM(ISNULL(T1.SOURCE_SYSTEM_CODE,'')))
									 AND UPPER(TRIM(ISNULL(tgt.CURRENCY,''))) = UPPER(COALESCE(TRIM(NULLIF(T1.PAYMENT_CURRENCY,'')),TRIM(ISNULL(tgt.CURRENCY,''))))
						LEFT OUTER JOIN T2 ON UPPER(TRIM(ISNULL(tgt.L01,''))) = UPPER(TRIM(ISNULL(T2.L01,'')))
									 AND CAST(tgt.SOURCE_KEY AS VARCHAR) = CAST(T2.SOURCE_KEY AS VARCHAR)
									 AND UPPER(TRIM(ISNULL(tgt.PAYMENT_METHOD,''))) = UPPER(TRIM(ISNULL(T2.SOURCE_SYSTEM_CODE,'')))
									 AND UPPER(TRIM(ISNULL(tgt.CURRENCY,''))) = UPPER(COALESCE(TRIM(NULLIF(T2.PAYMENT_CURRENCY,'')),TRIM(ISNULL(tgt.CURRENCY,''))))
									 AND UPPER(TRIM(ISNULL(tgt.BANK_COUNTRY_UPDT,''))) = UPPER(TRIM(ISNULL(T2.RECIPIENT_BANK_COUNTRY,'')))
						LEFT OUTER JOIN T3 ON UPPER(TRIM(ISNULL(tgt.L01,'')))= UPPER(TRIM(ISNULL(T3.L01,'')))
									 AND CAST(tgt.SOURCE_KEY AS VARCHAR) = CAST(T3.SOURCE_KEY AS VARCHAR)
									 AND UPPER(TRIM(ISNULL(tgt.PAYMENT_METHOD,''))) = UPPER(TRIM(ISNULL(T3.SOURCE_SYSTEM_CODE,'')))
									 AND UPPER(TRIM(ISNULL(tgt.CURRENCY,''))) = UPPER(COALESCE(TRIM(NULLIF(T3.PAYMENT_CURRENCY,'')),TRIM(ISNULL(tgt.CURRENCY,''))))

					) tgt 
					LEFT OUTER JOIN EDW_PREPROD.dbo.CLAIM_PAYMENT_VALIDATION_CODES VC ON ISNULL(tgt.BANK_COUNTRY,'') =ISNULL(VC.LAND1,'')
			) tgt

	) tgt 
	LEFT OUTER JOIN EDW_PREPROD.DBO.CLAIM_PAYMENT_VALIDATION_Rules VR 
		ON  TRIM(tgt.Error_Code_UPDT_NEW) = TRIM(VR.rule_no)
	LEFT OUTER JOIN EDW_PREPROD.DBO.CLAIM_PAYMENT_VALIDATION_Rules VR_BANK_ACC
		ON  tgt.PRBKN =VR_BANK_ACC.rule_no
   
Print '**** WEBSURE Data loading completed****'	
	 
						
		/*Gather info for etl_controller*/
			
		--SET @vn_rows_processed = ROWCOUNT_BIG()
		SELECT  @vn_rows_processed = COUNT(*)
		FROM [EDW_PREPROD].[dbo].[Claim_Payment_Bank_Info] (NOLOCK)
		WHERE  Insert_Datetime >=@vdt_process_start_datetime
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

