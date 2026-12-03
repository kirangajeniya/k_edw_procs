-- Database: SRC_LLOYDS_DB
-- Schema: SSIS
-- Procedure: usp_LLYDS_Clm_Claims_Trx_Data




--ALTER TABLE EDW_Staging.dbo.STG_CLM_CBE_ClaimsSection_LLYDS
--ADD lTransactionTypeKey INT
------[SSIS].[usp_LLYDS_Clm_Claims_Trx_Data]
--exec [SSIS].[usp_LLYDS_Clm_Claims_Trx_Data]
--select * from EDW_STAGING.dbo.TDS_CLAIM_LLYDS


CREATE PROCEDURE [SSIS].[usp_LLYDS_Clm_Claims_Trx_Data]



AS

BEGIN


SET NOCOUNT ON

DECLARE

@vsPrintMessage NVARCHAR(2000)=''

BEGIN TRY

EXEC etl.audit.log_isql_etl_start  @ps_table_name = 'SSIS.usp_LLYDS_Clm_Claims_Trx_Data'



TRUNCATE TABLE EDW_STAGING.dbo.TDS_CLAIM_LLYDS


-- CLAIM PAYMENTS
INSERT INTO
	EDW_STAGING.dbo.TDS_CLAIM_LLYDS
SELECT 
	AD_ID					= cast('6010967' as varchar(10)), 
	BATCH_ID				= 'LR' + convert(varchar(32),getdate()-1,112) ,
	TRANSACTION_ID			= convert(varchar(50),'LCLM' + cast(CM.lClaimMovementKey as varchar(10))),
	TRANSACTION_DATE		= cast(cm.dtMovementDate as datetime ),
	TRANSACTION_REF			= cast(cm.sMovementReference as varchar(255)) ,
	TRANSACTION_NOTE		= cast(cm.sPaymentReference as varchar(2000)) ,
	SUB_BATCH_ID			= cast('LR99999' as varchar(10)) ,						  	 
	Direct_Master_Policy	= SD.SectionDetailCode,
	(
	case  cast(upper(tr.stransactioncode) as varchar(10)) 
	      when 'IND' 
	         then (case CM.lPaymentTypeKey
	                when '20' then '614226' -- PAYMENT
	                when '16' then '614230' -- SALVAGE RECOVERY
	                when '17' then '614234' -- SUBROGATION RECOVERY
	                when '15' then '614218' -- RECOVERY
	               END)
	       when 'FEE'
	         then (case CM.lPaymentTypeKey
	                when '20' then '614218' 
	                when '16' then '614230' 
	                when '17' then '614234' 
	                when '15' then '614218'           
	               END)	                
	end) as  CLAIM_MVMT_TYPE_2,     
	AUTHORISATION_STATUS	= cast('7203567' as varchar(10)),
	FGU_AMOUNT				= cast('508664' as varchar(10)) , 
	GGN_OUTSTANDING_TYPE	= cast('7203509' as varchar(10)) , 
	OS_STATUS				= cast('7203529' as varchar(10)) , 
	OUTSTANDING_PAYMENT		= cast('508678' as varchar(10)) ,
	ORIG_ORIGINAL_CURRENCY	= cast(curr.BE_ID as varchar(10)) ,	
	PAYEE					= '', -- Through below updates
	PAYEE_cd				= 'LR'+ convert(varchar(14), CM.lPayeeContactKey), 
	RI_ATTACHMENT_SEQUENCE	= cast('508699' as varchar(10)),
	ENTRY_DATE_DAY			= '', -- Through below updates
	dtMovementDate_cd       = RIGHT(CONVERT(VARCHAR,cm.dtMovementDate,101),4) + 'M' + LEFT(CONVERT(VARCHAR,cm.dtMovementDate,101),2) + 'D' + SUBSTRING(CONVERT(VARCHAR,cm.dtMovementDate,101),4,2),
	CLAIM_USER				= cast('7203604' as nvarchar(44)) ,
	MVMT_AMT				= cast(cm.dPaidThisTimeOrigShare as decimal(38, 15)) ,
	MVMT_AMT_UOM			= cast('$M_100903' as varchar(10)) ,
	MVMT_AMT_USD			= cast(cm.dPaidThisTimeOrigShare/CM.dPaidROEOrig as decimal(38, 15)) ,
	MVMT_AMT_USD_UOM		= cast('$M_100903' as varchar(10)) ,
	TRAN_AMT				= cast(cm.dPaidToDateOrigShare as decimal(38, 15)) ,
	TRAN_AMT_UOM			= cast('$M_100903' as varchar(10))  ,
	TRAN_AMT_USD			= cast(cm.dPaidToDateOrigShare/CM.dPaidROEOrig as decimal(38, 15)) ,
	TRAN_AMT_USD_UOM		= cast('$M_100903' as varchar(10))  ,
	CEDED_MASTER_POLICY		= cast('9033237' as varchar(30)) ,
	CLAIM_SECTION			= cast(CS.SECT_CD as varchar(20)),
	PAYMENT_DAY				= '', -- Through below updates
	CLM_PAID_FROM_DAY		= '',
	CLM_PAID_TO_DAY			= '',
	REPORTING_DAY			= '',
	POSTING_DAY				= '',
	TRANSACTION_DATE_DAY	= '',
	STATSHEADERSEQ			= CAST('LCC' + CAST(CM.lClaimMovementKey AS VARCHAR(25)) AS VARCHAR(255)) , -- only for payment
	STATSSECTIONSEQ			= CAST('LCC' + CAST(CM.lClaimMovementKey AS VARCHAR(25)) AS VARCHAR(255)),
	CLM_TXN_HDR				= CAST('LCP' + CAST(CM.lClaimMovementKey AS VARCHAR(25)) AS VARCHAR(255)),  -- "P" - indication of payment
	CLM_TXN_AMT             = CAST('LCP' + CAST(CM.lClaimMovementKey AS VARCHAR(25)) AS VARCHAR(255)),
	--CLM_TXN_AMT				= cast(CM.nSequence as varchar(255)) ,
	AMOUNT_RETAINED_FLAG	= cast('28598837' as varchar(10)),
	CLAIM_PAYMENT_AUTHORISER = cast('48014236' as varchar(44)),
	 --PAYMENT_AUTH_DATE		= cast('01/01/1900' as datetime ),
	PAYMENT_AUTH_DATE		= cast(cm.dtMovementDate as datetime ), --only for payment
	PAYMENT_AUTH_TIME		= cast('00:00:00' as varchar(255)) ,
	CLM_TXN_ASLOB			= cast('29210111' as varchar(10)) ,
	CLAIMTRANSACTIONFXRATE	= cast(CM.dPaidROEOrig as decimal(38, 15)) ,
	TRANSACTIONICPFLAG		= cast('-9999' as varchar(5)),
	TRANSACTIONICP			= cast('' as varchar(4)),
	TRANSACTIONTYPE			= cast(ISNULL(tr.sTransaction+' '+ pt.sPaymentType,'Uncoded') as VARCHAR(100)),
	PARTICIPANT				= cast('Uncoded' as VARCHAR(50)),
	TRANSACTION_INS_CD		= cast('48071511' AS VARCHAR(50)),
	EDW_TRAN_CHECK			= cast('' as varchar(10)),
	case CM.lPaymentTypeKey  --only for payment
	  when '15' then 'RECOVERED'
	  else  'PAID' end as REC_PAY_FLAG,
	--FINPRODGRP				= CAST('7085464' as VARCHAR(25)),--att_prod_grp
	FINPRODGRP				= CAST('-9999' as VARCHAR(25)),
	RESERVEGROUP			= CAST('-9999' as VARCHAR(50)),
	COVERAGE				= '', -- Through below updates
	INVOICE_NUMBER			= 'LCLM' + cast(CM.lClaimMovementKey as VARCHAR(35)) ,
	MEDICAL_1099			= cast('' as VARCHAR(2))	,
	ATTORNEY_1099			= cast(''as VARCHAR(2))	,
	CLAIMANT_OTHER_INCOME_1099	= cast('' as VARCHAR(2))


	FROM EDW_Staging.dbo.STG_CLM_CBE_Claim_LLYDS CL 
	JOIN SRC_LLOYDS_DB.dbo.PolicySection PS
	ON CL.lPolicySectionKey=PS.lPolicySectionKey
	JOIN EDW_Staging.dbo.STG_CBE_SectionDetail_LLYDS SD
	ON SD.lOriginalPolicySectionKey=PS.lOriginalPolicySectionKey
    INNER JOIN EDW_Staging.dbo.STG_CLM_CBE_ClaimsSection_LLYDS CS 
    ON CS.lClaimKey = CL.lClaimKey 
    INNER JOIN SRC_LLOYDS_DB.dbo.ClaimMovement CM 
    ON CM.lClaimSectionKey = CS.lClaimSectionKey  and (CM.dPaidThisTimeOrigShare <> 0 or lPaymentTypeKey not in (10,18))
	LEFT JOIN SRC_LLOYDS_DB.dbo.TRANSACTIONTYPE tr 
	ON tr.lTransactionTypeKey = CM.lTransactionTypeKey 
	LEFT JOIN SRC_LLOYDS_DB.dbo.Currency c 
	ON c.LCURRENCYKEY = cm.lPaidCcyOrigKey
	LEFT JOIN EDW_PREPROD.dbo.ATT_CURRENCY curr 
	ON curr.CURRENCY_CODE collate database_default = c.SCCY and curr.END_DATE ='12/31/9999' 
	left join [SRC_LLOYDS_DB].[dbo].[PaymentType] pt
    on pt.lPaymentTypeKey = cm.lPaymentTypeKey
	


-- CLAIM RESERVES
INSERT INTO
	EDW_STAGING.dbo.TDS_CLAIM_LLYDS
SELECT 
	AD_ID					= cast('6010967' as varchar(10)), 
	BATCH_ID				= 'LR' + convert(varchar(32),getdate()-1,112) ,
	TRANSACTION_ID			= convert(varchar(50),'LCLM' + cast(CM.lClaimMovementKey as varchar(10))),
	TRANSACTION_DATE		= cast(cm.dtMovementDate as datetime ),
	TRANSACTION_REF			= cast(cm.sMovementReference as varchar(255)) ,
	TRANSACTION_NOTE		= cast(cm.sPaymentReference as varchar(2000)) ,
	SUB_BATCH_ID			= cast('LR99999' as varchar(10)) ,							  	 
	Direct_Master_Policy	= SD.SectionDetailCode,
	(
	case  cast(upper(tr.stransactioncode) as varchar(10)) 
	      when 'IND' 
	         then (case CM.lPaymentTypeKey
	                when '10' then '614226' -- RESERVE AMENDMENT ONLY
	                when '18' then '614226' -- INITIAL RESERVE
	               END)
	       when 'FEE'
	         then (case CM.lPaymentTypeKey
	                when '10' then '614218' 
	                when '16' then '614218' 
	               END)	                
	end) as  CLAIM_MVMT_TYPE_2, 
	AUTHORISATION_STATUS	= cast('7203567' as varchar(10)),
	FGU_AMOUNT				= cast('508664' as varchar(10)) , 
	GGN_OUTSTANDING_TYPE	= cast('508685' as varchar(10)) , 
	OS_STATUS				= cast('7203533' as varchar(10)) ,  
	OUTSTANDING_PAYMENT		= cast('508671' as varchar(10)) ,
	ORIG_ORIGINAL_CURRENCY	= cast(curr.BE_ID as varchar(10)) ,	
	PAYEE					= '', -- Through below updates
	PAYEE_cd				= 'LR'+ convert(varchar(14), CM.lPayeeContactKey), 
	RI_ATTACHMENT_SEQUENCE	= cast('508699' as varchar(10)),
	ENTRY_DATE_DAY			= '', -- Through below updates
	dtMovementDate_cd       = RIGHT(CONVERT(VARCHAR,cm.dtMovementDate,101),4) + 'M' + LEFT(CONVERT(VARCHAR,cm.dtMovementDate,101),2) + 'D' + SUBSTRING(CONVERT(VARCHAR,cm.dtMovementDate,101),4,2),
	CLAIM_USER				= cast('7203604' as nvarchar(44)) ,
	MVMT_AMT				= cast(cm.dTotalReserveMovementOrigShare as decimal(38, 15)) ,
	MVMT_AMT_UOM			= cast('$M_100903' as varchar(10)) ,
	MVMT_AMT_USD			= cast(cm.dTotalReserveMovementOrigShare/CM.dReserveROEOrig as decimal(38, 15)) ,
	MVMT_AMT_USD_UOM		= cast('$M_100903' as varchar(10)) ,
	TRAN_AMT				= cast(cm.dTotalReserveOrigShare as decimal(38, 15)) ,
	TRAN_AMT_UOM			= cast('$M_100903' as varchar(10))  ,
	TRAN_AMT_USD			= cast(cm.dTotalReserveOrigShare/CM.dReserveROEOrig as decimal(38, 15)) ,
	TRAN_AMT_USD_UOM		= cast('$M_100903' as varchar(10))  ,
	CEDED_MASTER_POLICY		= cast('9033237' as varchar(30)) ,
	CLAIM_SECTION			= cast(CS.SECT_CD as varchar(20)),
	PAYMENT_DAY				= '', -- Through below updates
	CLM_PAID_FROM_DAY		= '',
	CLM_PAID_TO_DAY			= '',
	REPORTING_DAY			= '',
	POSTING_DAY				= '',
	TRANSACTION_DATE_DAY	= '',
	STATSHEADERSEQ			= cast(null as varchar(255)) , -- only for reserve
	STATSSECTIONSEQ			= cast(null as varchar(255)) ,
	CLM_TXN_HDR				= CAST('LCR' + CAST(CM.lClaimMovementKey AS VARCHAR(25)) AS VARCHAR(255)),-- "R"-indication of reserve
	CLM_TXN_AMT				= CAST('LCR' + CAST(CM.lClaimMovementKey AS VARCHAR(25)) AS VARCHAR(255)),
	--CLM_TXN_AMT				= cast(CM.nSequence as varchar(255)) ,
	AMOUNT_RETAINED_FLAG	= cast('28598837' as varchar(10)),
	CLAIM_PAYMENT_AUTHORISER = cast('48014236' as varchar(44)),
	PAYMENT_AUTH_DATE		= cast('01/01/1900' as datetime ),
	PAYMENT_AUTH_TIME		= cast('00:00:00' as varchar(255)) ,
	CLM_TXN_ASLOB			= cast('29210111' as varchar(10)) ,
	CLAIMTRANSACTIONFXRATE	= cast(CM.dReserveROEOrig as decimal(38, 15)) ,
	TRANSACTIONICPFLAG		= cast('-9999' as varchar(5)),
	TRANSACTIONICP			= cast('' as varchar(4)),
	TRANSACTIONTYPE			= cast(ISNULL(tr.sTransaction+' '+ pt.sPaymentType,'Uncoded') as VARCHAR(100)),
	PARTICIPANT				= cast('7061534' as VARCHAR(50)),
	TRANSACTION_INS_CD		= cast('48071511' AS VARCHAR(50)),
	EDW_TRAN_CHECK			= cast('' as varchar(10)),
	REC_PAY_FLAG			= '',
	FINPRODGRP				= CAST('-9999' as VARCHAR(25)),
	RESERVEGROUP			= CAST('-9999' as VARCHAR(50)), 
	--RESERVEGROUP			= CAST('7085464' as VARCHAR(50)),  --att_prod_grp
	COVERAGE				= '',  -- Through below updates
	INVOICE_NUMBER			= 'LCLM' + cast(CM.lClaimMovementKey as VARCHAR(35)) ,
	MEDICAL_1099			= cast('' as VARCHAR(2))	,
	ATTORNEY_1099			= cast(''as VARCHAR(2))	,
	CLAIMANT_OTHER_INCOME_1099	= cast('' as VARCHAR(2))

	FROM 
	EDW_Staging.dbo.STG_CLM_CBE_Claim_LLYDS CL 
	JOIN SRC_LLOYDS_DB.dbo.PolicySection PS
	ON CL.lPolicySectionKey=PS.lPolicySectionKey
	JOIN EDW_Staging.dbo.STG_CBE_SectionDetail_LLYDS SD
	ON SD.lOriginalPolicySectionKey=PS.lOriginalPolicySectionKey
    INNER JOIN EDW_Staging.dbo.STG_CLM_CBE_ClaimsSection_LLYDS CS 
    ON CS.lClaimKey = CL.lClaimKey 
    INNER JOIN SRC_LLOYDS_DB.dbo.ClaimMovement CM 
    ON CM.lClaimSectionKey = CS.lClaimSectionKey and (cm.dTotalReserveMovementOrigShare <>0 or lPaymentTypeKey in (10,18))
	LEFT JOIN SRC_LLOYDS_DB.dbo.TRANSACTIONTYPE tr 
	ON tr.lTransactionTypeKey = CM.lTransactionTypeKey 
	LEFT JOIN SRC_LLOYDS_DB.dbo.Currency c 
	ON c.LCURRENCYKEY = cm.lPaidCcyOrigKey
	LEFT JOIN EDW_PREPROD.dbo.ATT_CURRENCY curr 
	ON curr.CURRENCY_CODE collate database_default = c.SCCY and curr.END_DATE ='12/31/9999'
    left join [SRC_LLOYDS_DB].[dbo].[PaymentType] pt
    on pt.lPaymentTypeKey = cm.lPaymentTypeKey

-- updates

update c
set c.ENTRY_DATE_DAY = time.be_id,
    c.PAYMENT_DAY = time.be_id,
    c.CLM_PAID_FROM_DAY = time.be_id,
    c.CLM_PAID_TO_DAY = time.be_id,
    c.REPORTING_DAY = time.be_id,
    c.POSTING_DAY = time.be_id,
    c.TRANSACTION_DATE_DAY = time.be_id
from  EDW_STAGING.dbo.TDS_CLAIM_LLYDS c join  
EDW_PREPROD.dbo.MAP_TIME time 
on  time.DAY_CODE collate database_default = c.dtMovementDate_cd

update  c
set c.PAYEE = p.be_id
from EDW_STAGING.dbo.TDS_CLAIM_LLYDS c
join [EDW_PREPROD].[dbo].[ATT_PAYEE] p
on c.PAYEE_cd = p.PAYEE_CD collate database_default

--update  c
--set c.COVERAGE = cov.be_id
--from EDW_STAGING.dbo.TDS_CLAIM_LLYDS c
--join [EDW_PREPROD].[dbo].[ATT_COV_LLYDS] cov
--on c.Direct_Master_Policy = cov.[PLCY_SECT_DET_CD] collate database_default

EXEC etl.audit.log_isql_etl_end  @ps_table_name = 'SSIS.usp_LLYDS_Clm_Claims_Trx_Data' 

    
END TRY

BEGIN CATCH
EXEC etl.dbo.usp_SSIS_Raise_Error_Message @vsPrintMessage
END CATCH

SET NOCOUNT OFF

END




















