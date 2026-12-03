-- Database: EDW_PREPROD
-- Schema: dbo
-- Procedure: sp_claim_payment_bank_info_premium_singapore


-- [dbo].[sp_claim_payment_bank_info_premium_hong_kong '2025-01-01'  
CREATE  PROCEDURE [dbo].[sp_claim_payment_bank_info_premium_singapore]
(@accounting_period_date Date  )
AS

/*****************************************************************************
**		Name:	dbo.sp_claim_payment_bank_info_premium_singapore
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
		
Print '******************* Premium Singapore Data loading started *******************'


;WITH source_query AS 
-- Extract Banking attributes from Source
( SELECT SRC.*,
	     CASE WHEN ISNULL(UEN,'') !='' AND LEN(UEN) >10 THEN LEFT(UEN,LEN(UEN)-3)
			  ELSE UEN 
			  END AS SAP_UEN
			  
	FROM ( 
       SELECT
		LTRIM(RTRIM(c13.claim)) + '-' + 'GP' + '-' + LTRIM(RTRIM(CONVERT(VARCHAR(10), c13.clmant))) + '-'
        + LTRIM(RTRIM(CONVERT(VARCHAR(10), c13.clitem))) + '-' + LTRIM(RTRIM(c13.cpc_cd)) + '-'
        + LTRIM(RTRIM(c13.trnty1)) + '-' + LTRIM(RTRIM(c13.branch)) + '-' + LTRIM(RTRIM(c13.docno)) AS CLM_TRN_HDR_CD,
	    CASE WHEN c12.loss = ' ' THEN
                   CONVERT(VARCHAR(50), LTRIM(RTRIM(c10.claim))) + '-' + CONVERT(VARCHAR(10), LTRIM(RTRIM(c12.clmant)))
                   + '-' + 'X' + '-' + 'X' + '-' + CONVERT(VARCHAR(10), LTRIM(RTRIM(c12.clitem)))
             WHEN c12.loss2 = ' ' THEN
                   CONVERT(VARCHAR(50), LTRIM(RTRIM(c10.claim))) + '-' + CONVERT(VARCHAR(10), LTRIM(RTRIM(c12.clmant)))
                   + '-' + CONVERT(VARCHAR(10), LTRIM(RTRIM(c12.loss))) + '-' + 'X' + '-'
                   + CONVERT(VARCHAR(10), LTRIM(RTRIM(c12.clitem)))
             ELSE
                   CONVERT(VARCHAR(50), LTRIM(RTRIM(c10.claim))) + '-' + CONVERT(VARCHAR(10), LTRIM(RTRIM(c12.clmant)))
                   + '-' + CONVERT(VARCHAR(10), LTRIM(RTRIM(c12.loss))) + '-'
                   + CONVERT(VARCHAR(10), LTRIM(RTRIM(c12.loss2))) + '-' + CONVERT(VARCHAR(10), LTRIM(RTRIM(c12.clitem)))
           END AS SEC_CD,
          '1' AS CLM_TRN_AMT_CD,
	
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
		c14.bankna AS BANK_ACCOUNT_NAME, -- GIRO Bank A/C Name
		c14.bankac AS BANK_ACCOUNT_NUMBER, -- -- GIRO Bank A/C No
		c13.branch AS BRANCH, 
		c14.bankab AS BANK_CODE, -- GIRO Bank Code
		c14.bankab + '-' + s10.itmdes AS BANK_CODE_DESC,
		c14.bankbr AS BANK_BRANCH_CODE, -- GIRO Branch
		TRIM(COALESCE(c14.bankab,'') + '/' + COALESCE(c14.bankbr,'')) AS BANK_CODE_BRANCH,
		c14.bankab + '-' + s10.itmdes + '/' + c14.bankbr AS BANK_CODE_DESC_BRANCH, -- GIRO Bank + GIRO Branch
		TRIM(COALESCE(TRIM(c14.baddr1),'') + ' ' + COALESCE(TRIM(c14.baddr2),'') + ' ' + COALESCE(TRIM(c14.baddr3),'') + ' ' + COALESCE(TRIM(c14.baddr2),'')) AS BENEFICIARY_ADDRESS,
		c10.claim AS CLAIM,
		TRIM(COALESCE(TRIM(c10.loss1),'') + ' ' + COALESCE(TRIM(c10.loss2),'') + ' ' + COALESCE(TRIM(c10.loss3),'')) AS CLAIM_TRANSACTION_DESCRIPTION, -- cause of loss
		c11.clname AS CLAIMANT,
		c11.icno AS COMPANY_REG_NUMBER,
		c10.icno AS COMPANY_REG_NUMBER1,
		c13.curcod AS CURRENCY,
		c10.losdat AS DATE_OF_LOSS,
		CASE WHEN c20.chqgiro = 'C' THEN ISNULL(c14.deliver,'CHEQUE' )
			 WHEN c20.chqgiro = 'G' THEN 'GIRO' 
			 WHEN c20.chqgiro = 'I' THEN 'ID' 
			 WHEN c20.chqgiro = 'U' THEN 'UEN' 
			 WHEN ISNULL(c20.chqgiro,'') <> '' THEN c20.chqgiro
			 WHEN c13.trnty1 = 'W' THEN 'DRN'
			 WHEN c13.trnty1 = 'X' THEN 'CRN'
			 WHEN c13.trnty1 = 'Y' AND c13.cpc_cd NOT IN ('RE','RO','RP','RS','RW') THEN c20.bankno
			 WHEN c13.trnty1 = 'Z' THEN c20.bankno
			 ELSE c20.chqGIRO
		END AS PAYMENTDELIVERYTYPE,
		c14.email AS EMAIL,
		c13.entid AS ENTID,
		c13.relid AS RELID,
		c13.entid AS ENTERED_BY_ID,
		LTRIM(RTRIM(ISNULL(u.login_id, '-9999'))) AS ENTERED_BY_LOGIN,
		LTRIM(RTRIM(ISNULL(u.premium_user_name, '-9999'))) AS ENTERED_BY_NAME,
		c13.entdat AS ENTERED_ON,
		c10.name1 AS INSURER_NAME,
		c13.trnty1 + c13.docno AS INVOICE_NUMBER,
		CASE WHEN c20.chqgiro = 'I' THEN UPPER(REPLACE(REPLACE(TRIM(ISNULL(c14.pnacno,'')),'-',''),' ','')) ELSE '' END AS NRIC,
		c20.name AS PAYEE,
		c14.bankab AS PAYEE_BANK_CD, -- GIRO Bank
		s10.itmdes AS PAYEE_BANK_DESC,
		c14.bankbr AS PAYEE_BANK_BRANCH, -- GIRO Branch 
		c14.bankab + s10.itmdes + c14.bankbr AS PAYEE_BANK_DETAIL,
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
		c20.ref AS REF, 
		CASE WHEN c20.chqgiro = 'U' THEN UPPER(REPLACE(REPLACE(TRIM(ISNULL(c14.pnacno,'')),'-',''),' ','')) ELSE '' END AS UEN
FROM 
		AW_SRC.premium_singapore.Clm130 c13
		INNER JOIN AW_SRC.premium_singapore.clm100 c10 ON c10.claim = c13.claim
		INNER JOIN AW_SRC.premium_singapore.Clm120 c12 ON c12.clmant = c13.clmant AND c12.clitem = c13.clitem AND c12.claim = c13.claim
		LEFT OUTER JOIN AW_SRC.premium_singapore.clm110 c11 ON c12.claim = c11.claim AND c12.clmant = c11.clmant  
		LEFT OUTER JOIN AW_SRC.premium_singapore.Clm200 c20 ON c13.docno = c20.docno AND(c13.trndat = c20.trndat OR c13.reldat = c20.reldat)AND c13.trnty1 = c20.trnty1
		LEFT OUTER JOIN AW_SRC.premium_singapore.xmm081 x81 ON c20.bankno = x81.bankno
		LEFT OUTER JOIN DM_DataStandard.premium.LoginUserMap u ON c13.entid = u.premium_user_id
		LEFT OUTER JOIN DM_DataStandard.premium.LoginUserMap Auth ON c20.relid = auth.premium_user_id
		LEFT OUTER JOIN AW_SRC.premium_singapore.Clm014 c14 ON c14.docno = c20.docno AND c14.trndat = c20.trndat AND c14.trnty1 = c20.trnty1 AND c14.chqgiro = c20.chqgiro
		LEFT OUTER JOIN AW_SRC.premium_singapore.sym100 s10 ON s10.itmcod = c14.bankab AND s10.tabcod = 'U080'
		LEFT OUTER JOIN AW_SRC.premium_singapore.sym100 s10_1 ON s10_1.itmcod = c13.patycd AND s10_1.tabcod = 'U078'
		LEFT OUTER JOIN AW_SRC.premium_singapore.sym100 s10_2 ON s10_2.itmcod = c13.trnty1 AND s10_2.tabcod = 'U002'
		LEFT OUTER JOIN AW_SRC.premium_singapore.xmm070 x07 ON x07.cpc_cd = c13.cpc_cd AND x07.class = c10.class
WHERE	
		1 = 1
    ) SRC
)	 
,
T_PAYEE_LENGTH_FLAG AS  
-- Logic to check Payee Name Length criteria on SAP PAYMENT METHOD 
(
SELECT DISTINCT SOURCE_SYSTEM_CODE FROM [EDW_PREPROD].[DBO].[SAP_PAYMENT_CODES] WHERE SOURCE_KEY='5' AND PAYEE_LENGTH_FLAG!=''
)
,
tgt AS
-- Extract Claim Payment attributes and augument it with Banking attributes from Source
(
SELECT  
		COALESCE(NULLIF(CONCAT(s.BANK_CODE,s.BANK_BRANCH_CODE),''),
		         NULLIF(CASE WHEN rs_direct_claim.PAYMENTMETHOD IN ('UEN','ID') THEN 'UENNRIC' ELSE NULL END,'')) AS SAP_ABA1,
		NULL AS ABA_NUMBER,
		s.ACCOUNT_NAME AS ACCOUNT_NAME, 
		s.ACCOUNT_NUMBER AS ACCOUNT_NUMBER,
		NULL AS ACCOUNT_TYPE, 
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
		           ELSE TRIM(s.AUTHORIZED_BY_ID) 
		           END
		       END) AS AUTHORIZED_BY,
		s.AUTHORIZED_ON AS AUTHORIZED_ON,
		s.BANK_NUM AS BANK_ID,
		s.BANK_NAME AS BANK_NAME, 
		s.BANK_ACCOUNT_NUMBER AS BANK_ACCOUNT_NUMBER_ORIGINAL,
		COALESCE (NUllIF(REPLACE(REPLACE(s.BANK_ACCOUNT_NUMBER,'-',''),' ',''),''),NULLIF(s.UEN,''),NULLIF(s.NRIC,'')) AS BANK_ACCOUNT_NUMBER,
		CASE WHEN s.BANK_CODE_BRANCH = '/' THEN NULL ELSE s.BANK_CODE_BRANCH END AS BANK_BRANCH,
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
		      CASE WHEN TRIM(auth1.claim_payment_authori_cd) != '-9999' AND TRIM(auth1.claim_payment_authori_cd) IS NOT NULL AND TRIM(auth1.claim_payment_authori_cd) != ''
				   THEN TRIM(auth1.claim_payment_authori_cd)
		           ELSE TRIM(s.ENTERED_BY_ID) 
		           END
		      END) AS ENTERED_BY,
		s.ENTERED_ON AS ENTERED_ON,
		NULL AS IBAN, 
	    NULL AS IFSC_Code,
		map_plcy_direct.ASSRD_NAME AS INSURER_NAME,
		s.INVOICE_NUMBER AS INVOICE_NUMBER,
		rs_direct_claim.MEDICAL_1099 AS MEDICAL_1099,
		s.NRIC AS NRIC,
	 	CASE WHEN ISNULL(s.NRIC,'')='' THEN 0
			 WHEN LEN(s.NRIC) = 9 AND PATINDEX('%[^A-Z]%',SUBSTRING(s.NRIC,1,1)) = 0  
                  AND PATINDEX('%[^0-9]%',SUBSTRING(s.NRIC,2,7)) = 0 
			      AND PATINDEX('%[^A-Z]%',SUBSTRING(s.NRIC,9,1)) = 0   THEN 0
			      ELSE 1 
		END AS NRIC_ISVALID,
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
		rs_direct_claim.TRN_AMT AS PAYEMENT_AMOUNT,
		rs_direct_claim.PAYMENTMETHOD AS PAYMENT_METHOD,
		rs_direct_claim.PAYMENT_AUTH_DATE AS PAYMENT_PROCESS_DATE,
		s.RESERVE_CATEGORY AS PAYMENT_TYPE,
		s.POLICY_NUMBER AS POLICY_NUMBER,
		NULL AS PRIMARY_ACCOUNT,
	    NULL AS REFERENCE,
		s.RESERVE_CATEGORY AS RESERVE_CATEGORY,
		NULL AS SETTLEMENT_TYPE,
	    NULL AS Sort_Code,
		NULL AS SUBCLAIM,
		NULL AS SWIFT_CODE,
		map_payee.PAYEE_TAX_ID AS TAX_ID,
	    s.REF AS THEIR_REFERENCE,
		s.TRANSACTION_TYPE AS TRANSACTION_TYPE, 
	    s.UEN AS UEN,
        s.sap_uen AS SAP_UEN,
        CASE WHEN ISNULL(s.SAP_UEN,'')='' 
		     AND rs_direct_claim.PAYMENTMETHOD != 'UEN' THEN 0   
			 WHEN ISNULL(s.SAP_UEN,'')!='' 
			 AND LEN(s.SAP_UEN) = 9  AND PATINDEX('%[^0-9]%',SUBSTRING(s.SAP_UEN,1,8)) = 0 
			 AND PATINDEX('%[^A-Z]%',SUBSTRING(s.SAP_UEN,9,1)) = 0   THEN 0
			 WHEN ISNULL(s.SAP_UEN,'')!='' 
			 AND LEN(s.SAP_UEN) = 10 AND ISDATE(LEFT(s.SAP_UEN, 4) + '0101') = 1
			 AND PATINDEX('%[^0-9]%',SUBSTRING(s.SAP_UEN,5,5)) = 0 
			 AND PATINDEX('%[^A-Z]%',SUBSTRING(s.SAP_UEN,10,1)) = 0  THEN 0
			 WHEN ISNULL(s.SAP_UEN,'')!='' 
			 AND LEN(s.SAP_UEN) = 10 AND SUBSTRING(s.SAP_UEN,1,1) = 'T'
			 AND PATINDEX('%[^0-9]%',SUBSTRING(s.SAP_UEN,2,2)) = 0 
			 AND PATINDEX('%[^A-Z]%',SUBSTRING(s.SAP_UEN,4,2)) = 0   
			 AND PATINDEX('%[^0-9]%',SUBSTRING(s.SAP_UEN,6,4)) = 0 
			 AND PATINDEX('%[^A-Z]%',SUBSTRING(s.SAP_UEN,10,1)) = 0  THEN 0
			 WHEN ISNULL(s.SAP_UEN,'')!='' 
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
	    s.SEC_CD AS clm_sect_cd,
		s.clm_trn_amt_cd AS clm_trn_amt_cd,
		--CC.Country_code AS BANK_COUNTRY_CODE,
		--CC.Country_code AS PAYEE_COUNTRY_CODE,
		rs_direct_claim.L01 AS L01,
		CASE WHEN LEN(TRIM(map_payee.PAYEE_LEGEL_NM))>70 AND PL_FLAG.SOURCE_SYSTEM_CODE IS NOT NULL THEN '1' ELSE '0' END AS PAYEE_LENGTH_FLAG,
		BSC.BANK_CODE AS BSC_BANK_CODE,
	    BSC.SWIFT_CODE AS BSC_SWIFT_CODE,
		CASE WHEN ISNULL(BSC.SWIFT_CODE,'')!='' THEN SUBSTRING(ISNULL(BSC.SWIFT_CODE,''), 5, 2)
		     ELSE ISNULL(CC.Country_code,'')
		END AS PAYEE_COUNTRY_CODE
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
	    AND cs.clm_sect_cd COLLATE DATABASE_DEFAULT = s.SEC_CD COLLATE DATABASE_DEFAULT
		LEFT OUTER JOIN EDW_PREPROD.[cognos].[att_claim_payment_authori] auth1 ON UPPER(TRIM(s.ENTERED_BY_ID))= UPPER(TRIM(auth1.claim_payment_authori_cd)) AND auth1.end_date = '9999-12-31'
		LEFT OUTER JOIN EDW_PREPROD.DBO.Country_code CC ON CC.Country = map_payee.PAYEE_CTRY
		LEFT OUTER JOIN T_PAYEE_LENGTH_FLAG PL_FLAG ON PL_FLAG.SOURCE_SYSTEM_CODE = rs_direct_claim.PAYMENTMETHOD
		LEFT OUTER JOIN [EDW_PREPROD].[DBO].BANKS_SWIFT_CODES BSC ON S.BANK_CODE = BSC.BANK_CODE COLLATE DATABASE_DEFAULT
WHERE  
		1 = 1 
		AND rs_direct_claim.source_key IN ('5') AND map_plcy_direct.source_key IN ('5') 
		AND rs_direct_claim.OUTSTANDING_PAYMENT_OID='508678' AND rs_direct_claim.RI_ATTACHMENT_SEQUENCE_OI='508699' 
		AND rs_direct_claim.is_procede IS NULL
	    AND rs_direct_claim.accounting_period_date=@accounting_period
		AND NOT EXISTS (
                SELECT 1
                FROM [EDW_PREPROD].[dbo].[CLAIM_PAYMENT_BANK_INFO] cp
                WHERE cp.FDR_AuditNumber = rs_direct_claim.FDR_AuditNumber AND cp.source_key='5') 

)
,
temp1 AS
-- Join with Swift Ref on Bank Key and Swift Code to extract Bank Country
(
SELECT  tgt.AUDIT_NUMBER,
		CASE WHEN (ISNULL(tgt.NRIC,'')!='' OR ISNULL(tgt.UEN,'')!='') THEN 'SG'
			 ELSE TRIM(ISNULL(swift_ref.[Bank Country/Region],'')) 
		END AS BANK_COUNTRY,
		tgt.SOURCE_KEY AS SOURCE_KEY,
		tgt.SAP_ABA1 AS SAP_ABA,
		tgt.PAYEE_COUNTRY_CODE AS PAYEE_COUNTRY_CODE,
		tgt.BSC_SWIFT_CODE AS SWIFT_CODE,
		TRIM(ISNULL(swift_ref.[Swift/BIC],'')) AS SWIFT_ref_SC
FROM tgt 
LEFT OUTER JOIN [EDW_PREPROD].[DBO].[SwiftRef] swift_ref ON TRIM(ISNULL(swift_ref.[Bank Key],''))= tgt.SAP_ABA1 COLLATE DATABASE_DEFAULT
AND	TRIM(ISNULL(swift_ref.[Swift/BIC],''))= TRIM(tgt.BSC_SWIFT_CODE) + REPLICATE('X', 11 - LEN(TRIM(tgt.BSC_SWIFT_CODE) )) COLLATE DATABASE_DEFAULT
AND TRIM(ISNULL(swift_ref.[Bank Country/Region],'')) = tgt.PAYEE_COUNTRY_CODE
)
,
temp2 AS
-- Join with Swift Ref on Bank Key to extract Bank Country where it is not derived from above logic (from temp1)
(
SELECT  temp1.AUDIT_NUMBER,
		TRIM(ISNULL(swift_ref.[Bank Country/Region],'')) AS BANK_COUNTRY,
		temp1.SOURCE_KEY AS SOURCE_KEY,
		temp1.SAP_ABA AS SAP_ABA,
		temp1.swift_Code,
		temp1.PAYEE_COUNTRY_CODE
FROM temp1 
LEFT OUTER JOIN [EDW_PREPROD].[DBO].[SwiftRef] swift_ref 
ON  TRIM(ISNULL(swift_ref.[Bank Key],''))=temp1.SAP_ABA COLLATE DATABASE_DEFAULT
AND TRIM(ISNULL(swift_ref.[Bank Country/Region],'')) = temp1.PAYEE_COUNTRY_CODE
WHERE ISNULL(temp1.BANK_COUNTRY,'') ='' 
)
,
temp3 AS
-- Join with Swift Ref on Swift Code to extract Bank Country where it is not derived from above logic (from temp2)
(
SELECT  temp2.AUDIT_NUMBER,
		TRIM(ISNULL(swift_ref.[Bank Country/Region],'')) AS BANK_COUNTRY,
		temp2.SOURCE_KEY AS SOURCE_KEY,
		--temp2.SAP_ABA,
		temp2.swift_Code,
		CASE WHEN swift_ref.[Bank Key] IS NOT NULL THEN TRIM(temp2.SWIFT_CODE) + REPLICATE('X', 11 - LEN(TRIM(temp2.SWIFT_CODE) ))
		     ELSE temp2.SAP_ABA COLLATE DATABASE_DEFAULT END AS SAP_ABA 

FROM temp2 
LEFT OUTER JOIN [EDW_PREPROD].[DBO].[SwiftRef] swift_ref 
ON TRIM(ISNULL(swift_ref.[Bank Key],''))= TRIM(temp2.SWIFT_CODE) + REPLICATE('X', 11 - LEN(TRIM(temp2.SWIFT_CODE) )) COLLATE DATABASE_DEFAULT        
AND swift_ref.[Swift/BIC] = TRIM(SWIFT_CODE) + REPLICATE('X', 11 - LEN(TRIM(SWIFT_CODE) ))
AND TRIM(ISNULL(swift_ref.[Bank Country/Region],'')) = temp2.PAYEE_COUNTRY_CODE
WHERE  ISNULL(temp2.BANK_COUNTRY,'') =''  
)
,
wrk_bp AS
-- Combine data from temp1 + temp2 + temp3
(
SELECT    
		AUDIT_NUMBER,
		BANK_COUNTRY,
		SAP_ABA,
		SOURCE_KEY
FROM temp1
WHERE BANK_COUNTRY <> ''
UNION ALL
SELECT 
		AUDIT_NUMBER,
		BANK_COUNTRY,
		SAP_ABA,
		SOURCE_KEY
FROM temp2 	WHERE BANK_COUNTRY <> ''
UNION ALL 
SELECT    
		AUDIT_NUMBER,
		BANK_COUNTRY,
		SAP_ABA,
		SOURCE_KEY
FROM temp3
)
,
bp_dups AS 
-- Logic to check duplicates on Swift Ref
(
SELECT COUNT(*) AS CNT,ISNULL(AUDIT_NUMBER,'') AS AUDIT_NUMBER
FROM wrk_bp
GROUP BY ISNULL(AUDIT_NUMBER,'')  HAVING COUNT(*) > 1
)
,
bp AS 
-- Prioritize Bank Country = SG in case of multiple countries on Swift ref
( 
SELECT SOURCE_KEY,AUDIT_NUMBER,MAX(BANK_COUNTRY) AS BANK_COUNTRY FROM wrk_bp
GROUP BY SOURCE_KEY,AUDIT_NUMBER
)
,
tgt_final AS
-- Check for missing Bank key / duplicate Bank Country on Swift Ref
(
SELECT tgt.*,
		bp.BANK_COUNTRY AS BANK_COUNTRY,
	    CASE WHEN  bp_dups.AUDIT_NUMBER  IS NOT NULL AND bp_dups.CNT > 1 AND UPPER(TRIM(tgt.PAYMENT_METHOD)) IN ('GIRO')
			 THEN 'D' END AS  DUPLICATE_FLAG,
        CASE When  bp.SOURCE_KEY IS NOT NULL AND bp.BANK_COUNTRY='' AND UPPER(TRIM(tgt.PAYMENT_METHOD)) IN ('GIRO')
			 THEN 'M' END AS MISSING_FLAG, 
	    bp.SAP_ABA AS SAP_ABA
FROM tgt
LEFT OUTER JOIN wrk_bp bp ON  bp.AUDIT_NUMBER=tgt.AUDIT_NUMBER
LEFT OUTER JOIN bp_dups  ON bp_dups.AUDIT_NUMBER = tgt.AUDIT_NUMBER
)  
,
T1 AS
-- SAP Payment Method that do not have criteria for Bank Country 
(
SELECT *,'1' AS FLAG FROM [EDW_PREPROD].[DBO].[SAP_PAYMENT_CODES] WHERE SOURCE_KEY = '5' AND RECIPIENT_BANK_COUNTRY_EXCLUSION = 'N' AND RECIPIENT_BANK_COUNTRY = ''
)
,
T2 AS
-- SAP Payment Method that do have criteria for certain Bank Country 
(
SELECT *,'2' AS FLAG FROM [EDW_PREPROD].[DBO].[SAP_PAYMENT_CODES] WHERE SOURCE_KEY = '5' AND RECIPIENT_BANK_COUNTRY_EXCLUSION = 'N' AND RECIPIENT_BANK_COUNTRY != ''
)
,
T3 AS
-- SAP Payment Method that do have criteria except for certain Bank Country 
(
SELECT *,'3' AS FLAG FROM [EDW_PREPROD].[DBO].[SAP_PAYMENT_CODES] WHERE SOURCE_KEY = '5' AND RECIPIENT_BANK_COUNTRY_EXCLUSION = 'Y' 
)

INSERT INTO [EDW_PREPROD].[dbo].[CLAIM_PAYMENT_BANK_INFO]
		   ([ABA_Number]
		   ,[Account_Name]
		   ,[Account_Number]
		   ,[Account_Type]
		   ,[Address]
		   ,[Alternate_Claim]
		   ,[Approval_Status]
		   ,[Attorney_1099]
		   ,[Audit_Number]
		   ,[Audit_Number_SRC]   
		   ,[Authorized_By]
		   ,[Authorized_On]
	       ,[BANK_COUNTRY]
		   ,[Bank_ID]
		   ,[Bank_Name]
		   ,[Bank_Account_Number]
	       ,[Bank_Account_Number_Original]
		   ,[Bank_Branch]
		   ,[Bank_code]
		   ,[Bank_Branch_code]
		   ,[Branch]
		   ,[Broker_code]
		   ,[BSB]
		   ,[carrier]
		   ,[claim_number]
	       ,[Claim_trans_description]
		   ,[Claimant]
		   ,[Claimant_Other_Income_1099]
		   ,[comment]
		   ,[Company_Reg_Number]
		   ,[Contact]
		   ,[Control_key]
		   ,[coverage]
		   ,[currency]
		   ,[Currency_Dt]
		   ,[Date_Of_Loss]
		   ,[Delivery]
		   ,[Email_Notification]
		   ,[Entered_By]
		   ,[Entered_on]
		   ,[IBAN]
	       ,[FLAG]
		   ,[IFSC_Code ] 
		   ,[Insurer_Name]
		   ,[Invoice_Number]
		   ,[Medical_1099]
		   ,[NRIC]
		   ,[Order_Party_ref] 
		   ,[Partial_Final] 
		   ,[payee]
		   ,[Payee_Bank_Details]
		   ,[Payee_Name_2]
		   ,[Payee_Name_3]
		   ,[payee_city]
		   ,[Payee_Code]
		   ,[payee_country]
		   ,[Payee_Legal_Name]
		   ,[Payee_Legal_Name_2]
	       ,[PAYEE_LENGTH_FLAG]
		   ,[payee_state]
		   ,[payee_Zip]
		   ,[Payment_Amount]
		   ,[Payment_Method]
		   ,[Payment_Process_Date]
		   ,[Payment_Type]
		   ,[policy_Number]
		   ,[Primary_Account]
		   ,[Reference] 
		   ,[ReserveCategory]
	       ,[SAP_ABA]
		   ,[SAP_PAYMENT_METHOD]
		   ,[SAP_UEN]
		   ,[Settlement_Type]
		   ,[Sort_Code] 
		   ,[Subclaim]
		   ,[Swift_Code]
		   ,[Tax_Id]
		   ,[THEIR_REFERENCE] 
		   ,[Transaction_Type]
		   ,[UEN] 
		   ,[Vendor_No]
		   ,[Vendor_Type]		   
		   ,[source_key]
		   ,[Transaction_Reference]
		   ,[FDR_AuditNumber]
		   ,[Insert_Datetime]
		   ,[Accounting_Period_Date]
		   ,[Clm_Txn_Hdr]
		   ,[clm_sect_cd]   
		   ,[clm_trn_amt_cd]  
		   ,[L01]
		   ,[Error_code]
		   ,[Error_DESC]
	       ,[SRC_PAYMENT_METHOD]   
		    )

SELECT  
		tgt.ABA_NUMBER,
		tgt.ACCOUNT_NAME, 
		tgt.ACCOUNT_NUMBER,
		tgt.ACCOUNT_TYPE, 
		tgt.ADDRESS,
		tgt.ALTERNATE_CLAIM,
		tgt.APPROVAL_STATUS,
		tgt.ATTORNEY_1099,
		tgt.AUDIT_NUMBER,
	    tgt.Audit_Number_SRC,
		tgt.AUTHORIZED_BY,
		tgt.AUTHORIZED_ON,
		tgt.BANK_COUNTRY1,
		tgt.BANK_ID,
		tgt.BANK_NAME, 
		tgt.BANK_ACCOUNT_NUMBER_UPDT_P,
	    tgt.BANK_ACCOUNT_NUMBER_ORIGINAL,
		tgt.BANK_BRANCH,
		tgt.BANK_CODE,
		tgt.BANK_BRANCH_CODE,
		tgt.BRANCH,
	    tgt.BROKER_CODE,
		tgt.BSB,
		tgt.CARRIER,
		tgt.CLAIM_NUMBER,
		tgt.CLAIM_TRANSACTION_DESCRIPTION,
		tgt.CLAIMANT,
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
		tgt.IBAN, 
		tgt.flag,
	    tgt.IFSC_Code,
		tgt.INSURER_NAME,
		tgt.INVOICE_NUMBER,
		tgt.MEDICAL_1099,
		tgt.NRIC,
	    tgt.Order_Party_ref,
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
		tgt.PAYEMENT_AMOUNT,
		tgt.PAYMENT_METHOD,
		tgt.PAYMENT_PROCESS_DATE,
		tgt.PAYMENT_TYPE,
		tgt.POLICY_NUMBER,
		tgt.PRIMARY_ACCOUNT,
	    tgt.REFERENCE,
		tgt.RESERVE_CATEGORY,
		tgt.SAP_ABA_UPDT,
		CASE WHEN ( tgt.BANK_ACCT_Error_Code != 0 ) THEN 'Z'
			 ELSE tgt.SAP_PAYMENT_METHOD_UPDT_NEW 
		END AS SAP_PAYMENT_METHOD,
		tgt.SAP_UEN,
		tgt.SETTLEMENT_TYPE,
	    tgt.Sort_Code,
		tgt.SUBCLAIM,
		tgt.BSC_SWIFT_CODE,
		tgt.TAX_ID,
	    tgt.THEIR_REFERENCE,
		tgt.TRANSACTION_TYPE, 
	    tgt.UEN,
		tgt.VENDOR_NO,
		tgt.VENDOR_TYPE,
		tgt.SOURCE_KEY,
		tgt.TRANSACTION_REFERENCE,
		tgt.FDR_AUDITNUMBER,
		@INSERT_DATETIME AS INSERT_DATETIME,
		tgt.ACCOUNTING_PERIOD_DATE,
		tgt.CLM_TXN_HDR,
	    tgt.clm_sect_cd,
		tgt.clm_trn_amt_cd,
		tgt.L01,
		CASE WHEN tgt.BANK_ACCT_Error_Code != 0 THEN tgt.BANK_ACCT_Error_Code
			 ELSE tgt.Error_Code_UPDT_NEW 
		END AS Error_code,
        CASE WHEN tgt.BANK_ACCT_Error_Code != 0	
			 THEN 'BANK_ACCOUNT_NUMBER'+' '+vr_bank_acc.[DESC] 
			 ELSE vr.[DESC]  
		END AS Error_DESC,
	    tgt.PAYMENT_METHOD AS SRC_PAYMENT_METHOD
FROM 
	(
		SELECT 
				tgt.*,

				/* SAP Bank Account Number validation logic*/
		  
				CASE 	WHEN tgt.LNBKN <> 0 AND ISNULL(tgt.BANK_ACCOUNT_NUMBER,'') != ''  
						THEN EDW_PREPROD.dbo.BANK_ATT_VALIDATIONS (tgt.LNBKN,tgt.BANK_COUNTRY1,tgt.PRBKN,tgt.BANK_ACCOUNT_NUMBER_UPDT_P) 
						ELSE 0 END AS BANK_ACCT_Error_Code
					  
				/*	  
				Derive updated SAP payment method and error code based on business rules:
				1. If SAP_PAYMENT_METHOD is blank, both SAP_ABA and Bank Account Number are present and Bank key is neither missing / duplicate on swift ref, then set SAP payment method to 'T' and error code to '0'.
				2. If SAP_PAYMENT_METHOD is blank, both SAP_ABA and Bank Account Number are present, and Bank key is missing on swiftref, then set error code to '12'.
				3. If SAP_PAYMENT_METHOD is blank, both SAP_ABA and Bank Account Number are present, and Bank key is duplicate on swiftref, then set error code to '18'.
				4. Otherwise, retain previous values.	
				*/				  
					
				,CASE 	WHEN ISNULL(tgt.SAP_PAYMENT_METHOD_UPDT,'') = '' AND ISNULL(tgt.BANK_ACCOUNT_NUMBER_UPDT_P,'') != '' 
						AND ISNULL(tgt.SAP_ABA_UPDT,'') != '' AND  ISNULL(tgt.MISSING_FLAG,'')!='M' and ISNULL(tgt.DUPLICATE_FLAG,'')!='D' THEN 'T'
						ELSE tgt.SAP_PAYMENT_METHOD_UPDT 
						END AS SAP_PAYMENT_METHOD_UPDT_NEW
				,CASE 	WHEN ISNULL(tgt.SAP_PAYMENT_METHOD_UPDT,'') ='' AND ISNULL(tgt.BANK_ACCOUNT_NUMBER_UPDT_P,'') != '' 
						AND ISNULL(tgt.SAP_ABA_UPDT,'') != '' AND  ISNULL(tgt.MISSING_FLAG,'')!='M' and ISNULL(tgt.DUPLICATE_FLAG,'')!='D' THEN '0'
						WHEN ISNULL(tgt.SAP_PAYMENT_METHOD_UPDT,'') ='' AND ISNULL(tgt.BANK_ACCOUNT_NUMBER_UPDT_P,'') != '' 
						AND ISNULL(tgt.SAP_ABA_UPDT,'') != '' AND ISNULL(tgt.MISSING_FLAG,'') = 'M' THEN '12'
						WHEN ISNULL(tgt.SAP_PAYMENT_METHOD_UPDT,'') ='' AND ISNULL(tgt.BANK_ACCOUNT_NUMBER_UPDT_P,'') != '' 
						AND ISNULL(tgt.SAP_ABA_UPDT,'') != '' AND ISNULL(tgt.DUPLICATE_FLAG,'') = 'D' THEN '18'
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
	 
							CASE	WHEN VC.LNBKN <>0 AND ISNULL(tgt.BANK_ACCOUNT_NUMBER_UPDT,'')!= '' AND LEN(tgt.BANK_ACCOUNT_NUMBER_UPDT) <= VC.LNBKN
									AND VC.PRBKN IN ('3','4','7','8')
									THEN RIGHT(REPLICATE('0', VC.LNBKN ) + tgt.BANK_ACCOUNT_NUMBER_UPDT, VC.LNBKN) 			     
									ELSE tgt.BANK_ACCOUNT_NUMBER_UPDT
									END AS BANK_ACCOUNT_NUMBER_UPDT_P, 
							CASE 	WHEN tgt.SAP_PAYMENT_METHOD != 'Z' AND tgt.SAP_PAYMENT_METHOD != '' AND ISNULL(tgt.BANK_COUNTRY1,'') COLLATE DATABASE_DEFAULT ='' THEN 'Z' 
									ELSE tgt.SAP_PAYMENT_METHOD   
									END AS SAP_PAYMENT_METHOD_UPDT ,
							CASE 	WHEN tgt.SAP_PAYMENT_METHOD != 'Z' AND  tgt.SAP_PAYMENT_METHOD != '' AND ISNULL(tgt.BANK_COUNTRY1,'') COLLATE DATABASE_DEFAULT ='' THEN '17' 
									ELSE tgt.Error_Code 
									END AS Error_Code_UPDT
					FROM 
						(	-- Extract SAP Payment method and Bank country
							SELECT  
									tgt.*,
									tgt.BANK_COUNTRY_UPDT AS BANK_COUNTRY1,
									--CASE 	WHEN T1.SOURCE_KEY IS NOT NULL AND ISNULL(tgt.PAYEE_COUNTRY_CODE,'') != '' AND ISNULL(tgt.BANK_COUNTRY_UPDT,'') = '' 
									--THEN tgt.PAYEE_COUNTRY_CODE--Payee country
									--ELSE tgt.BANK_COUNTRY_UPDT 
									--END AS BANK_COUNTRY1,
									CASE 	WHEN CAST(tgt.PAYEMENT_AMOUNT AS DECIMAL(30,2)) < 0 THEN ''
											WHEN ISNULL(tgt.BANK_ACCOUNT_NUMBER_UPDT,'')='' AND UPPER(TRIM(tgt.PAYMENT_METHOD)) IN ('GIRO') THEN 'Z' -- where bank account# is missing for wire
											WHEN tgt.PAYMENT_METHOD='' THEN ''
											WHEN tgt.NRIC_ISVALID = 1 THEN 'Z'
											WHEN tgt.UEN_ISVALID  = 1 THEN 'Z'
											WHEN T1.SOURCE_KEY IS NOT NULL THEN T1.PAYMENT_METHOD -- where country is not needed for PM
											WHEN T2.SOURCE_KEY IS NOT NULL THEN T2.PAYMENT_METHOD  -- where country is needed and we have country
											WHEN T3.SOURCE_KEY IS NOT NULL AND ISNULL(tgt.BANK_COUNTRY_UPDT,'')!='' THEN  T3.PAYMENT_METHOD  -- where country is needed and we have non country
											WHEN MISSING_FLAG = 'M' THEN 'Z' -- Missing on Swift Ref
											WHEN DUPLICATE_FLAG = 'D' THEN 'Z' -- Duplicate on Swift Ref
											WHEN ISNULL(tgt.BANK_COUNTRY_UPDT,'') = '' THEN 'Z'
											ELSE 'Z' -- which are not paid by SAP
											END AS SAP_PAYMENT_METHOD,
									CASE 	WHEN CAST(tgt.PAYEMENT_AMOUNT AS DECIMAL(30,2)) < 0 THEN '0'
											WHEN ISNULL(tgt.BANK_ACCOUNT_NUMBER_UPDT,'')='' AND UPPER(TRIM(tgt.PAYMENT_METHOD)) IN ('GIRO') THEN '11' -- where bank account# is missing for wire
											WHEN tgt.PAYMENT_METHOD='' THEN '0'
											WHEN tgt.NRIC_ISVALID = 1 THEN '15'
											WHEN tgt.UEN_ISVALID  = 1 THEN '16'
											WHEN T1.SOURCE_KEY IS NOT NULL THEN '0'-- where country is not needed for PM
											WHEN T2.SOURCE_KEY IS NOT NULL THEN '0' -- where country is needed and we have country
											WHEN T3.SOURCE_KEY IS NOT NULL AND ISNULL(tgt.BANK_COUNTRY_UPDT,'')!='' THEN  '0'  -- where country is needed and we have non country
											WHEN MISSING_FLAG = 'M' THEN '12' -- Missing on Swift Ref
											WHEN DUPLICATE_FLAG = 'D' THEN '18' -- Duplicate on Swift Ref
											WHEN ISNULL(tgt.BANK_COUNTRY_UPDT,'') = '' THEN '17'
											ELSE '13' -- which are not paid by SAP
											END AS Error_Code
									,COALESCE(T1.FLAG,T2.FLAG,T3.FLAG) AS FLAG
									,COALESCE(T1.CLAIM_PAYMENT_FLAG,T2.CLAIM_PAYMENT_FLAG,T3.CLAIM_PAYMENT_FLAG) AS CLAIM_FLAG

							FROM 
								(
									SELECT	
											*, 
											CASE WHEN ISNULL(BANK_COUNTRY,'') = '' AND PAYMENT_METHOD != 'GIRO' THEN PAYEE_COUNTRY_CODE
												 ELSE BANK_COUNTRY 
												 END AS BANK_COUNTRY_UPDT
											,SUBSTRING(tgt.BANK_ACCOUNT_NUMBER, PATINDEX('%[^0]%', tgt.BANK_ACCOUNT_NUMBER), LEN(tgt.BANK_ACCOUNT_NUMBER)) AS BANK_ACCOUNT_NUMBER_UPDT
									  FROM tgt_final tgt
								)tgt

								LEFT OUTER JOIN  T1 ON UPPER(TRIM(ISNULL(tgt.L01,''))) = UPPER(TRIM(ISNULL(T1.L01,'')))
													AND CAST(tgt.SOURCE_KEY AS VARCHAR) = CAST(T1.SOURCE_KEY AS VARCHAR)
													AND UPPER(TRIM(ISNULL(tgt.PAYMENT_METHOD,''))) = UPPER(TRIM(ISNULL(T1.SOURCE_SYSTEM_CODE,'')))
													AND UPPER(TRIM(ISNULL(tgt.CURRENCY,''))) = UPPER(COALESCE(TRIM(NULLIF(T1.PAYMENT_CURRENCY,'')),TRIM(ISNULL(tgt.CURRENCY,''))))
													AND ISNULL(tgt.PAYEE_LENGTH_FLAG,'0') = ISNULL(NULLIF(T1.PAYEE_LENGTH_FLAG,''),'0')
								LEFT OUTER JOIN  T2 ON UPPER(TRIM(ISNULL(tgt.L01,''))) = UPPER(TRIM(ISNULL(T2.L01,'')))
													AND CAST(tgt.SOURCE_KEY AS VARCHAR) = CAST(T2.SOURCE_KEY AS VARCHAR)
													AND UPPER(TRIM(ISNULL(tgt.PAYMENT_METHOD,''))) = UPPER(TRIM(ISNULL(T2.SOURCE_SYSTEM_CODE,'')))
													AND UPPER(TRIM(ISNULL(tgt.CURRENCY,''))) = UPPER(COALESCE(TRIM(NULLIF(T2.PAYMENT_CURRENCY,'')),TRIM(ISNULL(tgt.CURRENCY,''))))
													AND UPPER(TRIM(ISNULL(tgt.BANK_COUNTRY_UPDT,''))) = UPPER(TRIM(ISNULL(T2.RECIPIENT_BANK_COUNTRY,'')))
													AND ISNULL(tgt.PAYEE_LENGTH_FLAG,'0') = ISNULL(NULLIF(T1.PAYEE_LENGTH_FLAG,''),'0')
								LEFT OUTER JOIN  T3 ON UPPER(TRIM(ISNULL(tgt.L01,''))) = UPPER(TRIM(ISNULL(T3.L01,'')))
													AND CAST(tgt.SOURCE_KEY AS VARCHAR) = CAST(T3.SOURCE_KEY AS VARCHAR)
													AND UPPER(TRIM(ISNULL(tgt.PAYMENT_METHOD,''))) = UPPER(TRIM(ISNULL(T3.SOURCE_SYSTEM_CODE,'')))
													AND UPPER(TRIM(ISNULL(tgt.CURRENCY,''))) = UPPER(COALESCE(TRIM(NULLIF(T3.PAYMENT_CURRENCY,'')),TRIM(ISNULL(tgt.CURRENCY,''))))
													AND ISNULL(tgt.PAYEE_LENGTH_FLAG,'0') = ISNULL(NULLIF(T3.PAYEE_LENGTH_FLAG,''),'0')
						) tgt
						LEFT OUTER JOIN EDW_PREPROD.dbo.CLAIM_PAYMENT_VALIDATION_CODES VC
							ON ISNULL(tgt.BANK_COUNTRY1,'') = ISNULL(VC.LAND1,'')
				)tgt
		   
    ) tgt
       	  
	LEFT OUTER JOIN EDW_PREPROD.DBO.CLAIM_PAYMENT_VALIDATION_Rules vr
		ON  tgt.Error_Code_UPDT_NEW = vr.rule_no 
	LEFT OUTER JOIN EDW_PREPROD.DBO.CLAIM_PAYMENT_VALIDATION_Rules vr_bank_acc
		ON  tgt.PRBKN = vr_bank_acc.rule_no
 

Print '****Premium Singapore Data loading completed****'
						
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
									   FROM  ETL.dbo.day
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

