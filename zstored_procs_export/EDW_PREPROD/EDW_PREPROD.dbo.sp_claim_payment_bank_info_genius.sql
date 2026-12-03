-- Database: EDW_PREPROD
-- Schema: dbo
-- Procedure: sp_claim_payment_bank_info_genius


-- [dbo].[sp_claim_payment_bank_info_genius] '2025-02-01' '2'
CREATE  PROCEDURE [dbo].[sp_claim_payment_bank_info_genius]
(@accounting_period_date Date )
AS

/*****************************************************************************
**		Name:	dbo.sp_claim_payment_bank_info_genius_test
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

Print '******************* Genius Data loading started *******************'


;WITH SRC_QUERY AS 
-- Extract Parsed Banking attributes from Source 
( 
 SELECT PP.Policy_Number
        ,PP.Claim_Number
	    ,PP.Branch
	    ,PP.Carrier
	    ,PP.Payee
	    ,PP.PayeeCode
	    ,PP.Payment_Currency
	    ,PP.Payment_Type
	    ,PP.Entered_On
	    ,PP.Entered_By
	    ,PP.Insured
	    ,PP.AccountName
	    ,PP.PayeeLegalName2
	    ,PP.Account_Number_original
	    ,PP.ABA_Number_original
	    ,PP.Swift_Code_original
	    ,PP.AuditNumber
	    ,REPLACE(REPLACE(ISNULL(PP.DerivedIBAN,''),' ',''),'_','') AS DerivedIBAN
		,PP.DerivedIBAN AS DerivedIBAN_1
	    ,REPLACE(REPLACE(ISNULL(PP.DerivedAccountNumber,''),' ',''),'-','') AS DerivedAccountNumber
	    ,PP.DerivedABA
	    ,PP.DerivedSwift
	    ,PP.DerivedBSB
	    ,PP.DerivedSortCode
	    ,PP.DerivedIFSC
	    ,PP.DerivedBank
	    ,PP.DerivedBranch
	    ,PP.DerivedBankName
	    ,REPLACE(REPLACE(REPLACE(ISNULL(PP.UnidentifiedAccount,''),' ',''),'-',''),'HKDC/A#','') AS UnidentifiedAccount
	    ,REPLACE(PP.UnidentifiedABA,'Branch Number(BSB) : ','') AS UnidentifiedABA
	    ,PP.UnidentifiedSwift
	    ,PP.Excludereason
	    ,PP.Authorized_By
	    ,PP.Authorized_On
	    ,PP.DateOfLoss
	    ,PP.Email_Notification
	    ,PP.Claim_Trans_Description
	    ,PP.Their_Reference
	    ,PP.CLM_CD
	    ,PP.SEC_CD
	    ,PP.CLM_TRN_HDR_CD
	    ,PP.CLM_TRN_AMT_CD 
	    ,CASE WHEN PP.Excludereason IS NOT NULL THEN 'E' 
              ELSE 'P' 
			  END AS FLAG
FROM EDW_PREPROD.dbo.BANK_ATT_CHECK_PROCESSED_GENIUS PP
)
 ,
T_PAYEE_LENGTH_FLAG AS 
-- Logic to check Payee Name Length criteria on SAP PAYMENT METHOD
(
SELECT DISTINCT SOURCE_SYSTEM_CODE FROM [EDW_PREPROD].[DBO].[SAP_PAYMENT_CODES] WHERE SOURCE_KEY = '2' AND PAYEE_LENGTH_FLAG != ''
)
,
T_CLAIM_PAYMENT_FLAG AS --Logic for Payment amount criteria on SAP PAYMENT METHOD Assigning to AU AND SG    
(
SELECT DISTINCT SOURCE_SYSTEM_CODE,L01,PAYMENT_CURRENCY FROM [EDW_PREPROD].[DBO].[SAP_PAYMENT_CODES] WHERE SOURCE_KEY = '2' AND CLAIM_PAYMENT_FLAG != ''
AND L01 IN ('AOZ','ASC') AND PAYMENT_CURRENCY IN ('AUD','SGD')
)
,		
tgt AS
-- Extract Claim Payment attributes AND augument it with Banking attributes from Source
(
SELECT 	tgt.*,
		CASE 	WHEN ISNULL(ABA_NUMBER,'')='' AND ISNULL(IBAN,'')!='' AND ISNULL(IB.BANK_COUNTRY,'') COLLATE DATABASE_DEFAULT !='' 
				THEN SUBSTRING(TRIM(tgt.IBAN),IB.BANK_KEY_POS,IB.BANK_KEY_LEN)
				ELSE 	
				COALESCE(NULLIF(ABA_NUMBER, ''), NULLIF(BSB, ''),NULLIF(SORT_CODE, ''),NULLIF(IFSC_CODE, ''),
				NULLIF(CONCAT(BANK_CODE,(CASE WHEN (LEN(BANK_BRANCH_CODE) < 3 AND ISNULL(BANK_BRANCH_CODE,'') != '') THEN RIGHT(REPLICATE('0', 3) + CAST(BANK_BRANCH_CODE AS VARCHAR), 3)
				ELSE BANK_BRANCH_CODE END)),'')) 
				END AS SAP_ABA1,
		CASE 	WHEN ISNULL(tgt.BANK_ACCOUNT_NUMBER,'')='' AND ISNULL(tgt.IBAN,'')!='' AND ISNULL(IB.BANK_COUNTRY,'') COLLATE DATABASE_DEFAULT !='' 
				THEN SUBSTRING(TRIM(tgt.IBAN),IB.BNK_ACC_POS,IB.BNK_ACC_LEN)
				ELSE ISNULL(tgt.BANK_ACCOUNT_NUMBER,'') END AS BANK_ACCOUNT_NUMBER_UPDT,
	   COALESCE(NULLIF(tgt.BANK_COUNTRY_IBAN,''), NULLIF( SUBSTRING(SWIFT_CODE,5,2),''),ISNULL(tgt.PAYEE_CTRY_CODE,'')) AS PAYEE_COUNTRY_CODE  --,NULLIF(tgt.PAYEE_CTRY_CODE,'')

FROM 
	(
		SELECT  REPLACE(REPLACE(s.DerivedABA,' ',''),'-','')  AS ABA_NUMBER,
				s.ABA_Number_original AS ABA_Number_original,
				s.AccountName AS ACCOUNT_NAME, 
				NULL AS ACCOUNT_NUMBER ,
				NULL AS ACCOUNT_TYPE,  
				map_payee.Payee_Addr AS ADDRESS,
				NULL AS ALTERNATE_CLAIM,
				NULL AS APPROVAL_STATUS,
				rs_direct_claim.ATTORNEY_1099 AS ATTORNEY_1099,
				rs_direct_claim.audit_number AS AUDIT_NUMBER,
				S.AuditNumber AS AUDIT_NUMBER_SRC,
				COALESCE(NULLIF(map_claim.AUTH_BY_NAME,''),s.Authorized_By COLLATE DATABASE_DEFAULT) AS AUTHORIZED_BY,
				COALESCE(NULLIF(d.sql_date,''),s.Authorized_On) AS AUTHORIZED_ON,
				NULL AS BANK_ID,
				s.DerivedBankName AS BANK_NAME,   
				s.DerivedAccountNumber AS BANK_ACCOUNT_NUMBER1,
				CASE WHEN s.DerivedAccountNumber!='' THEN s.DerivedAccountNumber
					 WHEN PATINDEX('%[0-9][0-9][0-9][0-9][0-9][0-9][A-Z][A-Z][A-Z][0-9][0-9][0-9][0-9][0-9]%',s.UnidentifiedAccount) > 0 OR ISNUMERIC(s.UnidentifiedAccount)=1
					 THEN s.UnidentifiedAccount
					 END AS BANK_ACCOUNT_NUMBER,
				s.Account_Number_original AS BANK_ACCOUNT_NUMBER_ORIGINAL,
				s.UnidentifiedAccount AS UnidentifiedAccount,
				NULL AS BANK_BRANCH,
				REPLACE(REPLACE(ISNULL(DerivedBank, ''), ' ', ''), '-', '') AS BANK_CODE,
				REPLACE(REPLACE(ISNULL(DerivedBranch, ''), ' ', ''), '-', '') AS BANK_BRANCH_CODE,
				COALESCE(NULLIF(map_plcy_direct.BRANCH_CD,''),s.Branch COLLATE DATABASE_DEFAULT) AS BRANCH,
				ISNULL(map_plcy_direct.BRKR_CD,'') AS BRKR_CD,
				CASE WHEN ISNULL(DerivedBSB,'')!='' THEN REPLACE(REPLACE(ISNULL(DerivedBSB, ''), ' ', ''), '-', '') 
					 END AS BSB,	
				COALESCE(rs_direct_claim.TRANSACTION_INS_CD,s.carrier COLLATE DATABASE_DEFAULT) AS CARRIER,
				COALESCE(NULLIF(map_claim.CLM_MSTR_REF,''),s.Claim_Number) AS CLAIM_NUMBER,
				COALESCE(NULLIF(map_claim.CLM_NAME,''),s.Claim_Trans_Description COLLATE DATABASE_DEFAULT) AS  CLAIM_TRANSACTION_DESCRIPTION,
				map_claim.CLAIMANT_NAME AS CLAIMANT,
				rs_direct_claim.CLAIMANT_OTHER_INCOME_1099 AS CLAIMANT_OTHER_INCOME_1099,
				NULL AS COMMENT, 
				NULL AS COMPANY_REG_NUMBER, 
				NULL AS CONTACT, 
				NULL AS CONTROL_KEY,
				rs_direct_claim.coverage AS COVERAGE, 
				COALESCE(NULLIF(map_orig_curr.ORIG_CURR_CD,''),s.Payment_Currency COLLATE DATABASE_DEFAULT) AS CURRENCY,
				NULL AS CURRENCY_DATE,
				COALESCE(NULLIF(map_claim.DT_LOSS_FROM,''),s.DateOfLoss) AS DATE_OF_LOSS,
				rs_direct_claim.PAYMENTDELIVERYTYPE AS DELIVERY,
				s.Email_Notification AS EMAIL_NOTIFICATION,
				COALESCE(NULLIF(s.Entered_By,''),map_claim.ULU_NAME) AS ENTERED_BY, 
				COALESCE(NULLIF(s.Entered_On,''),d.sql_date) AS ENTERED_ON,
				s.DerivedIBAN AS IBAN1,
				REPLACE(REPLACE(ISNULL(s.DerivedIBAN, ''), ' ', ''), '-', '') AS IBAN,
				CASE WHEN ISNULL(s.DerivedIBAN,'')!='' THEN SUBSTRING(ISNULL(s.DerivedIBAN,''),1,2)
					 ELSE NULL 
					 END AS BANK_COUNTRY_IBAN,
				REPLACE(REPLACE(ISNULL(s.DerivedIFSC, ''), ' ', ''), '-', '') AS IFSC_CODE,
				COALESCE(NULLIF(map_plcy_direct.ASSRD_NAME,''),s.Insured COLLATE DATABASE_DEFAULT) AS INSURER_NAME,
				rs_direct_claim.INVOICE_NUMBER AS INVOICE_NUMBER,
				rs_direct_claim.MEDICAL_1099 AS MEDICAL_1099,
				NULL AS NRIC,
				NULL AS ORDER_PARTY_REF,
				NULL AS PARTIAL_FINAL, 
				LTRIM(dbo.RegexReplace(dbo.RegexReplace(dbo.RegexReplace(dbo.RegexReplace(dbo.RegexReplace(dbo.RegexReplace(dbo.RegexReplace(
				COALESCE(map_payee.PAYEE_NAME,s.payee COLLATE DATABASE_DEFAULT), '[ ]{2,}', ' ', 0), '^(CUI - |\*S\* )', '', 0),'[\&\+]', 'AND', 0),
				'([- \(]+(CUI|NEW|' + c.CurrencyCodes + ')|[- ]*\((NEW|CUI|' + c.CurrencyCodes + ')\))+$', '', 0),'/{2,}', '/', 0), '(?:[^a-zA-Z0-9])',  ' ', 0),' {2,}', ' ', 0)) AS PAYEE_UPDT, 
				COALESCE(NULLIF(map_payee.PAYEE_NAME,''),s.payee COLLATE DATABASE_DEFAULT) AS PAYEE,
				NULL AS PAYEE_BANK_DETAILS,
				NULL AS PAYEE_NAME2,
				NULL AS PAYEE_NAME3,
				map_payee.PAYEE_ADDR_LN_3 AS PAYEE_CITY,
				ISNULL(map_payee.payee_cd,'') AS PAYEE_CODE,	 
				map_payee.PAYEE_CTRY AS PAYEE_COUNTRY,
				map_payee.PAYEE_LEGEL_NM AS PAYEE_LEGAL_NAME,
				s.PayeeLegalName2 AS PAYEE_LEGAL_NAME2,
				map_payee.PAYEE_ST AS PAYEE_STATE,
				map_payee.PAYEE_POST_CD AS PAYEE_ZIP,
				rs_direct_claim.TRN_AMT AS PAYMENT_AMOUNT,
				COALESCE(NULLIF(rs_direct_claim.PAYMENTMETHOD,''),s.Payment_Type  COLLATE DATABASE_DEFAULT) AS PAYMENT_METHOD,
				rs_direct_claim.PAYMENT_AUTH_DATE AS PAYMENT_PROCESS_DATE,
				s.Payment_Type AS PAYMENT_TYPE, 
				map_plcy_direct.PLCY_NBR  AS POLICY_NUMBER, 
				NULL AS PRIMARY_ACCOUNT,
				NULL AS  REFERENCE,
				mvmt2.CLAIM_MVMT_TYPE_2_NAME AS RESERVE_CATEGORY,
				NULL AS SETTLEMENT_TYPE,
				REPLACE(REPLACE(ISNULL(DerivedSortCode, ''), ' ', ''), '-', '') AS SORT_CODE,
				NULL AS SUBCLAIM,
				s.DerivedSwift AS SWIFT_CODE,
				s.Swift_Code_original AS Swift_Code_original,
				map_payee.PAYEE_TAX_ID AS TAX_ID,
				s.their_reference AS THEIR_REFERENCE, 
				NULL AS TRANSACTION_TYPE,
				NULL AS UEN,
				NULL AS VENDOR_NO,
				map_payee.PAYEE_VENDOR_TYPE AS VENDOR_TYPE,

				-- Additional fields
				rs_direct_claim.source_key AS SOURCE_KEY,
				rs_direct_claim.TRANSACTION_REFERENCE AS TRANSACTION_REFERENCE,
				rs_direct_claim.FDR_AuditNumber AS FDR_AUDITNUMBER,
				INSERT_DATETIME=@INSERT_DATETIME,
				rs_direct_claim.accounting_period_date AS ACCOUNTING_PERIOD_DATE,
				s.clm_trn_hdr_cd AS CLM_TXN_HDR,
				s.SEC_CD    AS  CLM_SECT_CD,
				s.clm_trn_amt_cd AS CLM_TRN_AMT_CD,
				rs_direct_claim.L01 AS L01,
				CASE WHEN LEN(TRIM(map_payee.PAYEE_LEGEL_NM))>70 AND PL_FLAG.SOURCE_SYSTEM_CODE IS NOT NULL THEN '1' ELSE '0' END AS PAYEE_LENGTH_FLAG,
				CASE WHEN UPPER(TRIM(COALESCE(NULLIF(map_orig_curr.ORIG_CURR_CD,''),s.Payment_Currency COLLATE DATABASE_DEFAULT))) = 'SGD' AND rs_direct_claim.TRN_AMT <= '200000' AND CP_FLAG.SOURCE_SYSTEM_CODE IS NOT NULL
					  AND BSC.SWIFT_CODE IS NOT NULL THEN '1'
					  WHEN UPPER(TRIM(COALESCE(NULLIF(map_orig_curr.ORIG_CURR_CD,''),s.Payment_Currency COLLATE DATABASE_DEFAULT))) = 'AUD' AND rs_direct_claim.TRN_AMT <= '1000000' AND CP_FLAG.SOURCE_SYSTEM_CODE IS NOT NULL
					  AND BSC.SWIFT_CODE IS NOT NULL THEN '2'
					  ELSE '0'
				 END AS CLAIM_PAYMENT_FLAG,
				ISNULL(CC.COUNTRY_CODE,'') AS PAYEE_CTRY_CODE,
				s.Flag AS EXCLUSION_FLAG,
				PL_FLAG.SOURCE_SYSTEM_CODE,
				s.UnidentifiedABA,
				s.UnidentifiedSwift
				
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
				LEFT OUTER JOIN SRC_QUERY  s  
					ON s.clm_trn_hdr_cd COLLATE DATABASE_DEFAULT = rs_direct_claim.CLM_TXN_HDR COLLATE DATABASE_DEFAULT 
					AND cs.clm_sect_cd COLLATE DATABASE_DEFAULT = s.SEC_CD COLLATE DATABASE_DEFAULT
					AND s.clm_trn_amt_cd COLLATE DATABASE_DEFAULT = rs_direct_claim.CLM_TXN_AMT COLLATE DATABASE_DEFAULT
				LEFT OUTER JOIN EDW_PREPROD.dbo.Country_code CC ON CC.Country = map_payee .PAYEE_CTRY
				LEFT OUTER JOIN T_PAYEE_LENGTH_FLAG PL_FLAG ON PL_FLAG.SOURCE_SYSTEM_CODE=rs_direct_claim.PAYMENTMETHOD
				LEFT OUTER JOIN T_CLAIM_PAYMENT_FLAG CP_FLAG ON CP_FLAG.SOURCE_SYSTEM_CODE=rs_direct_claim.PAYMENTMETHOD
				AND rs_direct_claim.L01 = CP_FLAG.L01 AND COALESCE(map_orig_curr.ORIG_CURR_CD,s.Payment_Currency COLLATE DATABASE_DEFAULT) = CP_FLAG.PAYMENT_CURRENCY
				CROSS JOIN (
							SELECT CurrencyCodes = EDW_PREPROD.dbo.UniqueAgg(x.CurrencyCode,'|')
							FROM EDW_PREPROD.[dbo].[DQ_CurrencyCode]  x
							) c
				LEFT OUTER JOIN [EDW_PREPROD].[DBO].BANKS_SWIFT_CODES BSC ON s.DerivedSwift = BSC.SWIFT_CODE COLLATE DATABASE_DEFAULT
				WHERE rs_direct_claim.source_key = '2'
				AND map_plcy_direct.source_key = '2'
				AND rs_direct_claim.OUTSTANDING_PAYMENT_OID = '508678'
				AND rs_direct_claim.RI_ATTACHMENT_SEQUENCE_OI = '508699'         
				AND is_procede IS NULL 
				AND rs_direct_claim.accounting_period_date >= '2025-06-01 00:00:00.000' AND rs_direct_claim.accounting_period_date <= '2025-08-01 00:00:00.000'
				--AND audit_number='2.40198043'
				--AND rs_direct_claim.accounting_period_date=@accounting_period 
				    --     AND NOT EXISTS (
				     --            SELECT 1
				     --            FROM EDW_PREPROD.dbo.Claim_Payment_Bank_Info cp
				       --          WHERE cp.FDR_AuditNumber = rs_direct_claim.FDR_AuditNumber AND cp.source_key='2')
    ) tgt
	LEFT OUTER JOIN EDW_PREPROD.DBO.IBAN_RULES IB ON TGT.BANK_COUNTRY_IBAN=IB.BANK_COUNTRY COLLATE DATABASE_DEFAULT
)
,
temp1 AS 
-- Join with Swift Ref on Bank Key and Swift Code to extract Bank Country
(	
SELECT         
		tgt.FDR_AUDITNUMBER,
		TRIM(ISNULL(swift_ref.[Bank Country/Region],''))  AS BANK_COUNTRY,
		tgt.PAYEE_COUNTRY_CODE,
		tgt.SAP_ABA1 AS SAP_ABA,
		tgt.SWIFT_CODE,
		Swift_ref.[Bank key] AS Swift_Bank_key,
		tgt.SOURCE_KEY,
		TRIM(swift_ref.[Swift/BIC]) AS SWIFTREF_SWIFT_CODE
FROM tgt 
LEFT OUTER JOIN [EDW_PREPROD].[dbo].[SwiftRef] swift_ref 
ON TRIM(swift_ref.[Bank Key])= TRIM(tgt.SAP_ABA1)
AND swift_ref.[Swift/BIC] = TRIM(tgt.SWIFT_CODE) + REPLICATE('X', 11 - LEN(TRIM(tgt.SWIFT_CODE) ))
AND TRIM(ISNULL(swift_ref.[Bank Country/Region],'')) = tgt.PAYEE_COUNTRY_CODE
)
,
temp2 AS 
-- Join with Swift Ref on Bank Key to extract Bank Country where it is not derived from above logic (from temp1)
( 	
SELECT         
		temp1.FDR_AUDITNUMBER,
		TRIM(ISNULL(swift_ref.[Bank Country/Region],''))  AS BANK_COUNTRY,
		temp1.PAYEE_COUNTRY_CODE,
		temp1.SAP_ABA AS SAP_ABA,
		temp1.SWIFT_CODE,
		swift_ref.[Bank key] AS Swift_Bank_key,
		temp1.SOURCE_KEY,
		CASE WHEN TRIM(swift_ref.[Bank Key]) IS NOT NULL THEN TRIM(swift_ref.[Swift/BIC]) 
		     ELSE temp1.SWIFT_CODE END AS SWIFTREF_SWIFT_CODE
FROM temp1 
LEFT OUTER JOIN [EDW_PREPROD].[dbo].[SwiftRef] swift_ref 
		ON TRIM(swift_ref.[Bank Key])= TRIM(temp1.SAP_ABA) COLLATE DATABASE_DEFAULT
		AND TRIM(ISNULL(swift_ref.[Bank Country/Region],'')) = temp1.PAYEE_COUNTRY_CODE
WHERE ISNULL(temp1.BANK_COUNTRY,'') = ''
)
,
temp3 AS 
-- Join with Swift Ref on Swift Code to extract Bank Country where it is not derived from above logic (from temp2)
( 	
SELECT         
		temp2.FDR_AUDITNUMBER,
		TRIM(ISNULL(swift_ref.[Bank Country/Region],''))  AS BANK_COUNTRY,
		temp2.PAYEE_COUNTRY_CODE,
		CASE WHEN swift_ref.[Bank Key] IS NOT NULL THEN TRIM(temp2.SWIFT_CODE) + REPLICATE('X', 11 - LEN(TRIM(temp2.SWIFT_CODE) ))
		     ELSE temp2.SAP_ABA COLLATE DATABASE_DEFAULT END AS SAP_ABA,
		temp2.SWIFT_CODE,
		swift_ref.[Bank key] AS Swift_Bank_key,
		temp2.SOURCE_KEY,
		TRIM(swift_ref.[Swift/BIC]) AS SWIFTREF_SWIFT_CODE
FROM temp2
LEFT OUTER JOIN [EDW_PREPROD].[dbo].[SwiftRef] swift_ref 
		ON swift_ref.[Swift/BIC] = TRIM(temp2.SWIFT_CODE) + REPLICATE('X', 11 - LEN(TRIM(temp2.SWIFT_CODE) ))
		AND swift_ref.[Bank Key] = TRIM(temp2.SWIFT_CODE) + REPLICATE('X', 11 - LEN(TRIM(temp2.SWIFT_CODE) ))
		AND TRIM(ISNULL(swift_ref.[Bank Country/Region],'')) = temp2.PAYEE_COUNTRY_CODE
WHERE ISNULL(temp2.BANK_COUNTRY,'') = ''
)
,
wrk_bp AS 
-- Combine data from temp1 + temp2 + temp3
(	
SELECT    
		FDR_AUDITNUMBER,
		BANK_COUNTRY,
		SAP_ABA,
		SWIFT_CODE,
		Swift_Bank_key,
		SOURCE_KEY,
		NULL AS SWIFTREF_SWIFT_CODE
FROM temp1
WHERE BANK_COUNTRY <> ''
UNION ALL
SELECT 
		FDR_AUDITNUMBER,
		BANK_COUNTRY,
		SAP_ABA,
		SWIFT_CODE,
		Swift_Bank_key,
		SOURCE_KEY,
		SWIFTREF_SWIFT_CODE            --Populate swift code from swift-ref where only bank key is present on Swift-Ref
FROM temp2 		
WHERE BANK_COUNTRY <> ''
UNION ALL
SELECT 
		FDR_AUDITNUMBER,
		BANK_COUNTRY,
		SAP_ABA,
		SWIFT_CODE,
		Swift_Bank_key,
		SOURCE_KEY,
		NULL AS SWIFTREF_SWIFT_CODE
FROM temp3
)
,
bp_dups AS 
-- Logic to check duplicates on Swift Ref
(
SELECT 
		COUNT(*) AS CNT,
        ISNULL(SAP_ABA,'') AS SAP_ABA,
        ISNULL(SWIFT_CODE,'') AS SWIFT_CODE,
		ISNULL(FDR_AUDITNUMBER,'') AS FDR_AUDITNUMBER
FROM wrk_bp
GROUP BY ISNULL(SAP_ABA,''),ISNULL(SWIFT_CODE,''),ISNULL(FDR_AUDITNUMBER,'') HAVING COUNT(*) > 1
)
,
tgt_final AS 
-- Check for missing Bank key / duplicate Bank Country on Swift Ref
(
SELECT 
		tgt.*,
		BP.BANK_COUNTRY AS BANK_COUNTRY,
		CASE 	WHEN bp_dups.SAP_ABA IS NOT NULL AND bp_dups.CNT > 1  AND UPPER(TRIM(tgt.PAYMENT_METHOD)) IN ('WIR')
				THEN 'D' END AS  DUPLICATE_FLAG,
		CASE 	WHEN bp.SOURCE_KEY IS NOT NULL AND ISNULL(bp.BANK_COUNTRY,'') = '' AND UPPER(TRIM(tgt.PAYMENT_METHOD)) IN ('WIR')
				THEN 'M' END AS MISSING_FLAG,
	    SUBSTRING(tgt.BANK_ACCOUNT_NUMBER_UPDT, PATINDEX('%[^0]%', tgt.BANK_ACCOUNT_NUMBER_UPDT), LEN(tgt.BANK_ACCOUNT_NUMBER_UPDT)) AS BANK_ACCOUNT_NUMBER_UPDT_1,
		CASE WHEN ISNULL(bp.swiftref_swift_code,'')!='' AND ISNULL(tgt.SWIFT_CODE,'')=''  THEN bp.swiftref_swift_code 
		       ELSE tgt.SWIFT_CODE
			   END AS SWIFT_CODE1,
		bp.SAP_ABA AS SAP_ABA

FROM tgt
LEFT OUTER JOIN (SELECT *,DENSE_RANK() OVER (PARTITION BY FDR_AUDITNUMBER ORDER BY BANK_COUNTRY DESC) AS rnk FROM wrk_bp)bp
	ON	ISNULL(bp.FDR_AUDITNUMBER,'') = ISNULL(tgt.FDR_AUDITNUMBER,'') AND rnk = 1
LEFT OUTER JOIN bp_dups 
	ON ISNULL(bp_dups.FDR_AUDITNUMBER,'') = ISNULL(tgt.FDR_AUDITNUMBER,'')
)
,
T1 AS
-- SAP Payment Method that do not have criteria for Bank Country 
(
SELECT *,'1' AS FLAG FROM [EDW_PREPROD].[DBO].[SAP_PAYMENT_CODES] WHERE SOURCE_KEY = '2' AND RECIPIENT_BANK_COUNTRY_EXCLUSION = 'N' AND RECIPIENT_BANK_COUNTRY = ''
)
,
T2 AS
-- SAP Payment Method that do have criteria for certain Bank Country
(
SELECT *,'2' AS FLAG FROM [EDW_PREPROD].[DBO].[SAP_PAYMENT_CODES] WHERE SOURCE_KEY = '2' AND RECIPIENT_BANK_COUNTRY_EXCLUSION = 'N' AND RECIPIENT_BANK_COUNTRY != ''
)
,
T3 AS
-- SAP Payment Method that do have criteria except for certain Bank Country 
(
SELECT *,'3' AS FLAG FROM [EDW_PREPROD].[DBO].[SAP_PAYMENT_CODES] WHERE SOURCE_KEY = '2' AND RECIPIENT_BANK_COUNTRY_EXCLUSION = 'Y'  
)

INSERT INTO [EDW_PREPROD].[DBO].[CLAIM_PAYMENT_BANK_INFO]
		   ([ABA_NUMBER]
	       ,[ABA_NUMBER_ORIGINAL]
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
	       ,[EXCLUSION_FLAG]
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
	       ,[SWIFT_CODE_ORIGINAL]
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
	       ,[SRC_PAYMENT_METHOD]
		   ,[IBAN_BANK_KEY]
	       ,[UNIDENTIFIED_ACCOUNT]
	       ,[UNIDENTIFIED_ABA]
	       ,[UNIDENTIFIED_SWIFT]
			 )
 
SELECT   
        tgt.ABA_NUMBER
	   ,tgt.ABA_NUMBER_ORIGINAL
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
	   ,tgt.BANK_COUNTRY1
       ,tgt.BANK_NAME
       ,tgt.BANK_ACCOUNT_NUMBER_UPDT_P
	   ,tgt.BANK_ACCOUNT_NUMBER_ORIGINAL
       ,tgt.BANK_BRANCH
       ,tgt.BANK_CODE
       ,tgt.BANK_BRANCH_CODE
       ,tgt.BRANCH
       ,tgt.BRKR_CD
       ,tgt.BSB
       ,tgt.CARRIER
       ,tgt.CLAIM_NUMBER
	   ,tgt.CLAIM_PAYMENT_FLAG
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
	   ,tgt.EXCLUSION_FLAG
	   ,tgt.FLAG
       ,tgt.IBAN
       ,tgt.IFSC_CODE
       ,tgt.INSURER_NAME
       ,tgt.INVOICE_NUMBER
       ,tgt.MEDICAL_1099
       ,tgt.NRIC
       ,tgt.ORDER_PARTY_REF
       ,tgt.PARTIAL_FINAL
       ,tgt.PAYEE_UPDT
       ,tgt.PAYEE_BANK_DETAILS
	   ,tgt.PAYEE_NAME2
	   ,tgt.PAYEE_NAME3
	   ,tgt.PAYEE_CITY
	   ,tgt.PAYEE_CODE
	   ,tgt.PAYEE_COUNTRY
	   ,tgt.PAYEE_LEGAL_NAME
	   ,tgt.PAYEE_LEGAL_NAME2
	   ,tgt.PAYEE_LENGTH_FLAG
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
	   ,tgt.SAP_ABA_UPDT AS SAP_ABA
	   ,CASE WHEN (tgt.BANK_ACCT_ERROR_CODE != 0 ) THEN 'Z'
			 ELSE tgt.SAP_PAYMENT_METHOD_UPDT_NEW
		END AS SAP_PAYMENT_METHOD
	   ,tgt.SETTLEMENT_TYPE
	   ,tgt.SORT_CODE
	   ,tgt.SUBCLAIM
	   ,tgt.SWIFT_CODE1
	   ,tgt.SWIFT_CODE_ORIGINAL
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
	   ,CASE WHEN tgt.BANK_ACCT_ERROR_CODE != 0 THEN tgt.BANK_ACCT_ERROR_CODE
			 ELSE tgt.Error_Code_UPDT_NEW 
		END AS ERROR_CODE
       ,CASE WHEN tgt.BANK_ACCT_ERROR_CODE != 0 THEN 'BANK_ACCOUNT_NUMBER'+' '+ VR_BANK_ACC.[DESC] 
			 ELSE VR.[DESC]  
		END AS ERROR_DESC
	   ,tgt.PAYMENT_METHOD AS SRC_PAYMENT_METHOD
	   ,tgt.IBAN_BANK_KEY
	   ,tgt.UnidentifiedAccount
	   ,tgt.UnidentifiedABA
	   ,tgt.UnidentifiedSwift
	
FROM 
	(
		SELECT 
				tgt.*,
		
				/* SAP Bank Account Number validation logic*/

				CASE 	WHEN tgt.LNBKN <> 0 AND ISNULL(tgt.BANK_ACCOUNT_NUMBER_UPDT_P,'')!='' AND tgt.EXCLUSION_FLAG !='E' 
						THEN EDW_PREPROD.dbo.BANK_ATT_VALIDATIONS (tgt.LNBKN,tgt.BANK_COUNTRY1,tgt.PRBKN,tgt.BANK_ACCOUNT_NUMBER_UPDT_P) 
						ELSE 0 
						END AS BANK_ACCT_Error_Code,
				CASE 	WHEN ISNULL(tgt.IBAN,'')!='' THEN tgt.SAP_ABA_UPDT
						ELSE NULL END AS IBAN_BANK_KEY,

				/*	  
				Derive updated SAP payment method and error code based on business rules:
				1. If SAP_PAYMENT_METHOD is blank, both SAP_ABA and Bank Account Number are present and Bank key is neither missing / duplicate on swift ref, then set SAP payment method to 'T' and error code to '0'.
				2. If SAP_PAYMENT_METHOD is blank, both SAP_ABA and Bank Account Number are present, and Bank key is missing on swiftref, then set error code to '12'.
				3. If SAP_PAYMENT_METHOD is blank, both SAP_ABA and Bank Account Number are present, and Bank key is duplicate on swiftref, then set error code to '18'.
				4. Otherwise, retain previous values.	
				*/	
	 
				CASE 	WHEN ISNULL(tgt.SAP_PAYMENT_METHOD_UPDT,'') = '' AND ISNULL(tgt.BANK_ACCOUNT_NUMBER_UPDT_P,'') != '' 
						AND ISNULL(tgt.SAP_ABA_UPDT,'') != ''  AND  ISNULL(tgt.MISSING_FLAG,'') != 'M' AND ISNULL(tgt.DUPLICATE_FLAG,'') != 'D' THEN 'T'
						ELSE tgt.SAP_PAYMENT_METHOD_UPDT 
						END AS SAP_PAYMENT_METHOD_UPDT_NEW,
				CASE 	WHEN ISNULL(tgt.SAP_PAYMENT_METHOD_UPDT,'') = '' AND ISNULL(tgt.BANK_ACCOUNT_NUMBER_UPDT_P,'') != '' 
						AND ISNULL(tgt.SAP_ABA_UPDT,'') != ''   AND  ISNULL(tgt.MISSING_FLAG,'') != 'M' AND ISNULL(tgt.DUPLICATE_FLAG,'') != 'D' THEN  '0'
						WHEN ISNULL(tgt.SAP_PAYMENT_METHOD_UPDT,'') = '' AND ISNULL(tgt.BANK_ACCOUNT_NUMBER_UPDT_P,'') != '' 
						AND ISNULL(tgt.SAP_ABA_UPDT,'') != ''  AND  ISNULL(tgt.MISSING_FLAG,'') = 'M' THEN '12'
						WHEN ISNULL(tgt.SAP_PAYMENT_METHOD_UPDT,'') = '' AND ISNULL(tgt.BANK_ACCOUNT_NUMBER_UPDT_P,'') != '' 
						AND ISNULL(tgt.SAP_ABA_UPDT,'') != ''  AND  ISNULL(tgt.DUPLICATE_FLAG,'') = 'D' THEN '18'
						ELSE tgt.Error_Code_UPDT 
						END AS Error_Code_UPDT_NEW
		FROM 
			(
				SELECT  
						tgt.*,
						VC.PRBKN,
						VC.LNBKS,
						VC.LNBKN,
						tgt.SAP_ABA AS SAP_ABA_UPDT,
	
						/* zeros Padding to Bank Account Number for those countries which having rule for exact length */
			 
						CASE 	WHEN VC.LNBKN <>0 AND ISNULL(tgt.BANK_ACCOUNT_NUMBER_UPDT_1,'')!= '' AND LEN(tgt.BANK_ACCOUNT_NUMBER_UPDT_1) <= VC.LNBKN AND ISNULL(BANK_COUNTRY1,'')!='' AND VC.PRBKN  IN ('3','4','7','8')
								THEN RIGHT(REPLICATE('0', VC.LNBKN ) + tgt.BANK_ACCOUNT_NUMBER_UPDT_1, VC.LNBKN) 			     
								ELSE tgt.BANK_ACCOUNT_NUMBER_UPDT_1
								END AS BANK_ACCOUNT_NUMBER_UPDT_P,
						CASE 	WHEN tgt.SAP_PAYMENT_METHOD != 'Z' AND tgt.SAP_PAYMENT_METHOD != ''  AND ISNULL(tgt.BANK_COUNTRY1,'') COLLATE DATABASE_DEFAULT = '' THEN 'Z' 
								ELSE tgt.SAP_PAYMENT_METHOD END AS SAP_PAYMENT_METHOD_UPDT,
						CASE 	WHEN tgt.SAP_PAYMENT_METHOD != 'Z' AND  tgt.SAP_PAYMENT_METHOD != ''  AND ISNULL(tgt.BANK_COUNTRY1,'') COLLATE DATABASE_DEFAULT = '' THEN '17' 
								ELSE tgt.Error_Code 
								END AS Error_Code_UPDT
				FROM 
					(	-- Extract SAP Payment method and Bank country
						SELECT  
								tgt.*,
								tgt.BANK_COUNTRY_UPDT AS BANK_COUNTRY1,
							
								CASE 	WHEN CAST(tgt.PAYMENT_AMOUNT AS DECIMAL(30,2)) < 0 THEN ''
										WHEN EXCLUSION_FLAG ='E' THEN ''
										WHEN (ISNULL(tgt.BANK_ACCOUNT_NUMBER_UPDT_1,'')='' AND UPPER(TRIM(tgt.PAYMENT_METHOD)) IN ('WIR')) THEN 'Z' -- where bank account# is missing for wire
										WHEN T1.SOURCE_KEY IS NOT NULL THEN T1.PAYMENT_METHOD -- where country is not needed for PM
										WHEN T2.SOURCE_KEY IS NOT NULL THEN T2.PAYMENT_METHOD  -- where country is needed AND we have country
										WHEN T3.SOURCE_KEY IS NOT NULL AND ISNULL(tgt.BANK_COUNTRY_UPDT,'')!='' THEN T3.PAYMENT_METHOD  -- where country is needed AND we have non country
										WHEN MISSING_FLAG = 'M' THEN 'Z' -- Missing on Swift Ref
										WHEN DUPLICATE_FLAG = 'D' THEN 'Z' -- Duplicate on Swift Ref
										WHEN ISNULL(tgt.BANK_COUNTRY_UPDT,'')='' THEN 'Z'
										ELSE 'Z'  -- which are not paid by SAP
										END AS SAP_PAYMENT_METHOD,
								CASE 	WHEN CAST(tgt.PAYMENT_AMOUNT AS DECIMAL(30,2)) < 0 THEN '0'
										WHEN EXCLUSION_FLAG ='E' THEN '0'
										WHEN (ISNULL(tgt.BANK_ACCOUNT_NUMBER_UPDT_1,'') ='' AND UPPER(TRIM(tgt.PAYMENT_METHOD)) IN ('WIR')) THEN '11'   -- where bank account# is missing for wire
										WHEN T1.SOURCE_KEY IS NOT NULL THEN '0' -- where country is not needed for PM
										WHEN T2.SOURCE_KEY IS NOT NULL   THEN '0'  -- where country is needed AND we have country
										WHEN T3.SOURCE_KEY IS NOT NULL AND ISNULL(tgt.BANK_COUNTRY_UPDT,'')!='' THEN '0'  -- where country is needed AND we have non country
										WHEN MISSING_FLAG = 'M' THEN '12' -- Missing on Swift Ref
										WHEN DUPLICATE_FLAG = 'D'  THEN '18' -- Duplicate on Swift Ref
										WHEN ISNULL(tgt.BANK_COUNTRY_UPDT,'')='' THEN '17'
										ELSE '13' -- which are not paid by SAP
										END AS ERROR_CODE,
								COALESCE(T1.FLAG,T2.FLAG,T3.FLAG) AS FLAG,
								COALESCE(T1.CLAIM_PAYMENT_FLAG,T2.CLAIM_PAYMENT_FLAG,T3.CLAIM_PAYMENT_FLAG) AS Claim_FLAG
							FROM 
							(
							SELECT tgt .*,
							CASE 	WHEN ISNULL(BANK_COUNTRY ,'') = '' AND PAYMENT_METHOD NOT IN ('WIR') THEN PAYEE_COUNTRY_CODE
									--WHEN L01 IN  ('UAI','UAN','UAW','UDV','URM','USL','USP','USU') AND PAYMENT_METHOD IN ('ACE') AND ISNULL(BP_BANK_COUNTRY ,'') = '' THEN PAYEE_COUNTRY_CODE
									ELSE BANK_COUNTRY
									END AS BANK_COUNTRY_UPDT 
									FROM 
							tgt_final tgt
							)tgt
							LEFT OUTER JOIN T1 	ON UPPER(TRIM(ISNULL(tgt.L01,''))) = UPPER(TRIM(ISNULL(T1.L01,'')))
											AND CAST(tgt.SOURCE_KEY AS VARCHAR) = CAST(T1.SOURCE_KEY AS VARCHAR)
											AND UPPER(TRIM(ISNULL(tgt.PAYMENT_METHOD,''))) = UPPER(TRIM(ISNULL(T1.SOURCE_SYSTEM_CODE,'')))
											AND UPPER(TRIM(ISNULL(tgt.CURRENCY,''))) = UPPER(COALESCE(TRIM(NULLIF(T1.PAYMENT_CURRENCY,'')),TRIM(ISNULL(tgt.CURRENCY,''))))
											AND ISNULL(tgt.PAYEE_LENGTH_FLAG,'0') = ISNULL(NULLIF(T1.PAYEE_LENGTH_FLAG,''),'0')
							LEFT OUTER JOIN T2 	ON UPPER(TRIM(ISNULL(tgt.L01,''))) = UPPER(TRIM(ISNULL(T2.L01,'')))
											AND CAST(tgt.SOURCE_KEY AS VARCHAR) = CAST(T2.SOURCE_KEY AS VARCHAR)
											AND UPPER(TRIM(ISNULL(tgt.PAYMENT_METHOD,''))) = UPPER(TRIM(ISNULL(T2.SOURCE_SYSTEM_CODE,'')))
											AND UPPER(TRIM(ISNULL(tgt.CURRENCY,'')))= UPPER(COALESCE(TRIM(NULLIF(T2.PAYMENT_CURRENCY,'')),TRIM(ISNULL(tgt.CURRENCY,''))))
											AND UPPER(TRIM(ISNULL(tgt.BANK_COUNTRY_UPDT,''))) = UPPER(TRIM(ISNULL(T2.RECIPIENT_BANK_COUNTRY,'')))
											AND ISNULL(tgt.PAYEE_LENGTH_FLAG,'0') = ISNULL(NULLIF(T2.PAYEE_LENGTH_FLAG,''),'0')
											AND ISNULL(tgt.CLAIM_PAYMENT_FLAG,'0') = ISNULL(NULLIF(T2.CLAIM_PAYMENT_FLAG,''),'0')
							LEFT OUTER JOIN T3 	ON UPPER(TRIM(ISNULL(tgt.L01,''))) = UPPER(TRIM(ISNULL(T3.L01,'')))
											AND CAST(tgt.SOURCE_KEY AS VARCHAR) = CAST(T3.SOURCE_KEY AS VARCHAR)
											AND UPPER(TRIM(ISNULL(tgt.PAYMENT_METHOD,''))) = UPPER(TRIM(ISNULL(T3.SOURCE_SYSTEM_CODE,'')))
											AND UPPER(TRIM(ISNULL(tgt.CURRENCY,''))) = UPPER(COALESCE(TRIM(NULLIF(T3.PAYMENT_CURRENCY,'')),TRIM(ISNULL(tgt.CURRENCY,''))))
											AND ISNULL(tgt.PAYEE_LENGTH_FLAG,'0') = ISNULL(NULLIF(T3.PAYEE_LENGTH_FLAG,''),'0')
					)tgt
					LEFT OUTER JOIN EDW_PREPROD.dbo.CLAIM_PAYMENT_VALIDATION_CODES VC
						ON ISNULL(TRIM(tgt.BANK_COUNTRY_UPDT),'') = ISNULL(TRIM(VC.LAND1),'')   
			)tgt
	)tgt
	LEFT OUTER JOIN EDW_PREPROD.DBO.CLAIM_PAYMENT_VALIDATION_Rules VR
        ON  tgt.Error_Code_UPDT_NEW = VR.rule_no 
	LEFT OUTER JOIN EDW_PREPROD.DBO.CLAIM_PAYMENT_VALIDATION_Rules VR_BANK_ACC
        ON  tgt.BANK_ACCT_ERROR_CODE = VR_BANK_ACC.rule_no
		
Print '**** Genius Data loading completed****'				 
				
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
