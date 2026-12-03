-- Database: Sandbox
-- Schema: dbo
-- Procedure: usp_load_rs_direct_claim_procede





CREATE PROCEDURE [dbo].[usp_load_rs_direct_claim_procede]
AS /*****************************************************************************
	**		Name:	schemaname.sproc_name
	**		Desc:	add description here
	**		Tables:  
	**			dbo.tablename
	**	 			describe why tables is used
	**
	**		Date:		Author:			Description:
	**		----------	------------	---------------------------------------
	**		MM/DD/YYYY	First Last		Describe change or say initial verstion
	**
	**
	******************************************************************************/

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

	
    BEGIN TRY 

        BEGIN TRANSACTION 
		--DELETE TRX 
  --      FROM EDW_PREPROD.WHSUSR.RS_DIRECT_CLAIM TRX 
		--INNER JOIN  Sandbox.procede.TDS_CLAIM_PROCEDE_RI TCPR 
		--ON TCPR.CLM_TXN_HDR = TRX.CLM_TXN_HDR collate database_default
		--where  [CLM_TXN_HDR]  LIKE  'PROCEDE%'
		
		
       

        INSERT  INTO EDW_PREPROD.WHSUSR.RS_DIRECT_CLAIM
		(				DIRECT_MSTR_PLCY_OID ,
						CEDED_MSTR_PLCY_OID ,
						CLAIM_MVMT_TYPE_2_OID,
						CLM_SECT_OID  ,
						CLM_PAID_FROM_DAY__OID ,
						CLM_PAID_TO_DAY__OID  ,
						ENTRY_DATE_DAY__OID ,
						FGU_AMOUNT_OID  ,
						GGN_OUTSTANDING_TYPE_OID ,
						ORIG_ORIG_CURR_OID  ,
						OUTSTANDING_PAYMENT_OID  ,
						RI_ATTACHMENT_SEQUENCE_OI  ,
						PAYMENT_DAY__OID ,
						PAYEE_OID  ,
						OS_STATUS_OID  ,
						POSTING_DAY__OID  ,
						REPORTING_DAY__OID  ,
						TRANSACTION_DATE_DAY__OID  ,
						AUTH_STATUS_OID ,
						CLM_USR_OID  ,
						AMOUNT_RETAINED_FLAG_OID  ,
						CLAIM_PAYMENT_AUTH_OID  ,
						TRANSACTION_REFERENCE ,
						TRANSACTION_DATE  ,
						PAYMENT_AUTH_DATE  ,
						PAYMENT_AUTH_TIME ,
						CLM_TXN_ASLOB  ,
						STATSHEADERSEQ  ,
						STATSSECTIONSEQ  ,
						CLM_TXN_HDR  ,
						CLM_TXN_AMT  ,
						CLAIMTRANSACTIONFXRATE,
						TRANSACTIONICPFLAG  ,
						TRANSACTIONICP  ,
						CLM_INC_TOT_USD ,
						CLM_IND_PD_RI_ORIG  ,
						CLM_IND_RES_FGU_ORIG  ,
						CLM_IND_RES_RI_USD  ,
						CLM_PD_RI_ORIG ,
						CLM_PD_RI_USD  ,
						CLM_PD_USD  ,
						CLM_RES_FGU_ORIG  ,
						CLM_RES_FGU_USD ,
						CLM_IND_PD_ORIG  ,
						CLM_IND_PD_RI_USD  ,
						CLM_IND_RES_FGU_USD  ,
						CLM_IND_RES_ORIG  ,
						CLM_IND_RES_RI_ORIG  ,
						CLM_RES_RI_ORIG,
						CLM_RES_RI_USD,
						CLM_RES_ORIG ,
						CLM_IND_RES_USD  ,
						CLM_PD_GR_USD ,
						CLM_PD_GR_ORIG ,
						CLM_PD_ORIG  ,
						CLM_SAL_RES_USD ,
						CLM_SUB_PD_ORIG  ,
						CLM_SUB_PD_RI_ORIG  ,
						CLM_EXP_PD_RI_USD ,
						CLM_EXP_PD_RI_ORIG ,
						CLM_EXP_PD_ORIG ,
						CLM_EXP_PD_USD , 
						CLM_INC_TOT_ORIG ,
						CLM_INC_TOT_RI_ORIG  ,
						CLM_INC_TOT_RI_USD ,
						CLM_IND_PD_USD ,
						CLM_SUB_PD_RI_USD ,
						CLM_SAL_PD_ORIG  ,
						CLM_LEG_RES_FGU_ORIG ,
						CLM_LEG_RES_FGU_USD  ,
						CLM_LEG_RES_ORIG ,
						CLM_ALAE_PD_RI_USD ,
						CLM_ALAE_PD_USD  ,
						CLM_ALAE_RES_FGU_ORIG ,
						CLM_EXP_RES_FGU_ORIG ,
						CLM_EXP_RES_FGU_USD ,
						CLM_EXP_RES_ORIG ,
						CLM_SUB_RES_RI_ORIG ,
						CLM_LEG_RES_RI_ORIG  ,
						CLM_LEG_RES_RI_USD  ,
						CLM_EXP_RES_RI_ORIG  ,
						CLM_EXP_RES_RI_USD  ,
						CLM_EXP_RES_USD,
						CLM_LEG_PD_ORIG ,
						CLM_LEG_PD_RI_ORIG ,
						CLM_LEG_RES_USD  ,
						CLM_LEG_PD_RI_USD  ,
						CLM_LIT_PD_ORIG ,
						CLM_LEG_PD_USD ,
						CLM_LIT_PD_RI_ORIG  ,
						CLM_LIT_PD_RI_USD  ,
						CLM_LIT_PD_USD ,
						CLM_LIT_RES_FGU_ORIG  ,
						CLM_LIT_RES_FGU_USD  ,
						CLM_LIT_RES_ORIG  ,
						CLM_LIT_RES_RI_ORIG,
						CLM_SAL_PD_RI_ORIG  ,
						CLM_SAL_PD_USD  ,
						CLM_SAL_RES_FGU_ORIG  ,
						CLM_SAL_RES_FGU_USD ,
						CLM_SAL_RES_RI_ORIG ,
						CLM_SAL_RES_RI_USD,
						MVMT_AMT_USD  ,
						CLM_LIT_RES_RI_USD  ,
						CLM_LIT_RES_USD  ,
						CLM_SUB_PD_USD ,
						CLM_SUB_RES_FGU_USD,
						CLM_DEF_RES_USD  ,
						CLM_ALAE_RES_FGU_USD ,
						CLM_ALAE_RES_ORIG ,
						CLM_ALAE_RES_RI_ORIG ,
						CLM_SUB_RES_ORIG ,
						CLM_INC_TOT_GRS_ORIG ,
						CLM_INC_TOT_GRS_USD  ,
						CLM_ALAE_RES_RI_USD  ,
						CLM_SUB_RES_RI_USD,
						CLM_ALAE_RES_USD  ,
						CLM_SUB_RES_USD ,
						CLM_DEF_PD_ORIG ,
						MVMT_AMT  ,
						CLM_DEF_PD_RI_ORIG  ,
						CLM_DEF_PD_RI_USD ,
						CLM_DEF_PD_USD  ,
						CLM_DEF_RES_FGU_ORIG,
						CLM_DEF_RES_FGU_USD ,
						CLM_DEF_RES_ORIG ,
						CLM_SUB_RES_FGU_ORIG  ,
						CLM_DEF_RES_RI_ORIG ,
						CLM_DEF_RES_RI_USD ,
						TRN_AMT ,
						CLM_RES_USD,
						TRAN_AMT_USD ,
						CLM_SAL_PD_RI_USD ,
						CLM_SAL_RES_ORIG  ,
						CLM_ALAE_PD_ORIG  ,
						CLM_ALAE_PD_RI_ORIG ,
						DEF_DED_PD ,
						IND_DED_PD, 
						DEF_DED_RES ,
						IND_DED_RES,
						IND_DED_RECOVERED,
						DEF_DED_RECOVERED,
						LAE_RECOVERED,
						IND_OTHER_RECOVERED,
						TRANSACTION_INS_CD,
						FINPRODGROUP,
						RESERVEGROUP,
						COVERAGE,
						INVOICE_NUMBER,
						MEDICAL_1099,
						ATTORNEY_1099,
						CLAIMANT_OTHER_INCOME_1099,
						PART_OID,
						[REINSDESIGNATIONCODE1],
						[REINSDESIGNATIONCODE2],
						SettCurrCode,
						accounting_period_date ,
						source_key ,
						is_procede 
									)
							   SELECT 
						CAST(Direct_Master_Policy as varchar(20)) as DIRECT_MSTR_PLCY_OID ,
						CAST(CEDED_MASTER_POLICY as varchar(20)) as CEDED_MSTR_PLCY_OID ,
						CAST(CLAIM_MVMT_TYPE_2 as varchar(10)) as CLAIM_MVMT_TYPE_2_OID,
						CAST(CLAIM_SECTION as varchar(20)) as CLM_SECT_OID  ,
						CAST(CLM_PAID_FROM_DAY as varchar(10)) as CLM_PAID_FROM_DAY__OID ,
						CAST(CLM_PAID_TO_DAY as varchar(10)) as CLM_PAID_TO_DAY__OID  ,
						CAST(ENTRY_DATE_DAY as varchar(10)) as ENTRY_DATE_DAY__OID ,
						CAST(FGU_AMOUNT as varchar(10)) as FGU_AMOUNT_OID  ,
						CAST(GGN_OUTSTANDING_TYPE as varchar(10)) as GGN_OUTSTANDING_TYPE_OID ,
						CAST(ORIG_ORIGINAL_CURRENCY as varchar(10)) as ORIG_ORIG_CURR_OID  ,
						CAST(OUTSTANDING_PAYMENT as varchar(10)) as OUTSTANDING_PAYMENT_OID  ,
						CAST(RI_ATTACHMENT_SEQUENCE as varchar(10)) as RI_ATTACHMENT_SEQUENCE_OI  ,
						CAST(PAYMENT_DAY as varchar(10)) as PAYMENT_DAY__OID ,
						CAST(PAYEE as varchar(10)) as PAYEE_OID  ,
						CAST(OS_STATUS as varchar(10)) as OS_STATUS_OID  ,
						CAST(POSTING_DAY as varchar(10)) as POSTING_DAY__OID  ,
						CAST(REPORTING_DAY as varchar(10)) as REPORTING_DAY__OID  ,
						CAST(TRANSACTION_DATE_DAY as varchar(10)) as TRANSACTION_DATE_DAY__OID  ,
						CAST(AUTHORISATION_STATUS as varchar(10)) as AUTH_STATUS_OID ,
						CAST(CLAIM_USER as varchar(10)) as CLM_USR_OID  ,
						CAST(AMOUNT_RETAINED_FLAG as varchar(10)) as AMOUNT_RETAINED_FLAG_OID  ,
						CAST(CLAIM_PAYMENT_AUTHORISER as varchar(10)) as CLAIM_PAYMENT_AUTH_OID  ,
						CAST(TRANSACTION_REF as varchar(35)) as TRANSACTION_ID ,
						CAST(TRANSACTION_DATE as datetime) as TRANSACTION_DATE  ,
						CAST(PAYMENT_AUTH_DATE as datetime) as PAYMENT_AUTH_DATE  ,
						CAST(PAYMENT_AUTH_TIME as varchar(255)) as PAYMENT_AUTH_TIME ,
						CAST(CLM_TXN_ASLOB as varchar(255)) as CLM_TXN_ASLOB  ,
						CAST(STATSHEADERSEQ as varchar(35)) as STATSHEADERSEQ  ,
						CAST(STATSSECTIONSEQ as varchar(255)) as STATSSECTIONSEQ  ,
						CAST(CLM_TXN_HDR as varchar(255)) as CLM_TXN_HDR  ,
						CAST(CLM_TXN_AMT as varchar(255)) as CLM_TXN_AMT  ,
						--CAST(1/CLAIMTRANSACTIONFXRATE as decimal(18, 5)) as CLAIMTRANSACTIONFXRATE  , --06/18 - use 1/procede FXR
						--08/11/2014 - do not invert OB rate only  
						CASE IRSourceCode WHEN 'OBOX' THEN CAST(CLAIMTRANSACTIONFXRATE as decimal(18, 5)) ELSE CAST(1/CLAIMTRANSACTIONFXRATE as decimal(18, 5))   END as CLAIMTRANSACTIONFXRATE,
						CAST(TRANSACTIONICPFLAG as varchar(5)) as TRANSACTIONICPFLAG  ,
						CAST(TRANSACTIONICP as decimal(18, 5)) as TRANSACTIONICP  ,
						CAST(0 as decimal(20, 2)) as CLM_INC_TOT_USD ,
						CAST((CASE WHEN OUTSTANDING_PAYMENT='508678' AND CLAIM_MVMT_TYPE_2='614226' THEN TRAN_AMT *-1 ELSE 0 END )as decimal(20, 2)) as CLM_IND_PD_RI_ORIG  ,
						CAST( 0 as decimal(20, 2)) as CLM_IND_RES_FGU_ORIG  ,
						CAST((CASE WHEN OS_STATUS NOT IN ('4500534','4500538') AND OUTSTANDING_PAYMENT='508671' AND GGN_OUTSTANDING_TYPE='508685' AND CLAIM_MVMT_TYPE_2='614226' THEN TRAN_AMT_USD *-1 ELSE 0 END )as decimal(20, 2)) as CLM_IND_RES_RI_USD  ,

						CAST((CASE WHEN OUTSTANDING_PAYMENT='508678'  THEN
								CASE 
								WHEN CLAIM_MVMT_TYPE_2='614218' THEN TRAN_AMT *-1	--ALAE
								WHEN CLAIM_MVMT_TYPE_2='614226' THEN TRAN_AMT *-1	--IND
								WHEN CLAIM_MVMT_TYPE_2='614234' THEN TRAN_AMT		--SUB
								WHEN CLAIM_MVMT_TYPE_2='614230' THEN TRAN_AMT		--SAL
								WHEN CLAIM_MVMT_TYPE_2='69270416' THEN TRAN_AMT		--EXP
								WHEN CLAIM_MVMT_TYPE_2='614222' THEN TRAN_AMT		--DEF
								WHEN CLAIM_MVMT_TYPE_2='69053169' THEN TRAN_AMT		--LEG
								WHEN CLAIM_MVMT_TYPE_2='69134134' THEN TRAN_AMT		--LIT
								ELSE TRAN_AMT END 
							ELSE 0 	END )as decimal(20, 2)) as CLM_PD_RI_ORIG ,
						CAST((CASE WHEN OUTSTANDING_PAYMENT='508678'  THEN
								CASE 
								WHEN CLAIM_MVMT_TYPE_2='614218' THEN TRAN_AMT_USD *-1	--ALAE
								WHEN CLAIM_MVMT_TYPE_2='614226' THEN TRAN_AMT_USD *-1	--IND
								WHEN CLAIM_MVMT_TYPE_2='614234' THEN TRAN_AMT_USD		--SUB
								WHEN CLAIM_MVMT_TYPE_2='614230' THEN TRAN_AMT_USD		--SAL
								WHEN CLAIM_MVMT_TYPE_2='69270416' THEN TRAN_AMT_USD		--EXP
								WHEN CLAIM_MVMT_TYPE_2='614222' THEN TRAN_AMT_USD		--DEF
								WHEN CLAIM_MVMT_TYPE_2='69053169' THEN TRAN_AMT_USD		--LEG
								WHEN CLAIM_MVMT_TYPE_2='69134134' THEN TRAN_AMT_USD		--LIT
								ELSE TRAN_AMT_USD END 
							ELSE 0 	END )as decimal(20, 2)) as CLM_PD_RI_USD  ,
	
						CAST( 0 as decimal(20, 2)) as CLM_PD_USD  ,
						CAST( 0 as decimal(20, 2)) as CLM_RES_FGU_ORIG  ,
						CAST( 0 as decimal(20, 2)) as CLM_RES_FGU_USD ,
						CAST( 0 as decimal(20, 2)) as CLM_IND_PD_ORIG  ,
						CAST((CASE WHEN OUTSTANDING_PAYMENT='508678' AND CLAIM_MVMT_TYPE_2='614226' THEN TRAN_AMT_USD * -1 ELSE 0 END )as decimal(20, 2)) as CLM_IND_PD_RI_USD  ,
						CAST( 0 as decimal(20, 2)) as CLM_IND_RES_FGU_USD  ,
						CAST( 0 as decimal(20, 2)) as CLM_IND_RES_ORIG  ,
						CAST((CASE WHEN OS_STATUS NOT IN ('4500534','4500538') AND OUTSTANDING_PAYMENT='508671' AND GGN_OUTSTANDING_TYPE='508685' AND CLAIM_MVMT_TYPE_2='614226'  THEN MVMT_AMT *-1 ELSE 0 END )as decimal(20, 2)) as CLM_IND_RES_RI_ORIG  ,

						CAST((CASE WHEN OUTSTANDING_PAYMENT='508671' AND GGN_OUTSTANDING_TYPE='508685' AND OS_STATUS NOT IN ('4500534','4500538')  THEN 
						CASE 
								WHEN CLAIM_MVMT_TYPE_2='614218' THEN MVMT_AMT *-1	--ALAE
								WHEN CLAIM_MVMT_TYPE_2='614226' THEN MVMT_AMT *-1	--IND
								WHEN CLAIM_MVMT_TYPE_2='614234' THEN MVMT_AMT		--SUB
								WHEN CLAIM_MVMT_TYPE_2='614230' THEN MVMT_AMT		--SAL
								WHEN CLAIM_MVMT_TYPE_2='69270416' THEN MVMT_AMT		--EXP
								WHEN CLAIM_MVMT_TYPE_2='614222' THEN MVMT_AMT		--DEF
								WHEN CLAIM_MVMT_TYPE_2='69053169' THEN MVMT_AMT		--LEG
								WHEN CLAIM_MVMT_TYPE_2='69134134' THEN MVMT_AMT		--LIT
								ELSE MVMT_AMT END 	
						  ELSE 0 END )as decimal(20, 2)) as CLM_RES_RI_ORIG,
						  CAST((CASE WHEN OUTSTANDING_PAYMENT='508671' AND GGN_OUTSTANDING_TYPE='508685' AND OS_STATUS NOT IN ('4500534','4500538')  THEN 
							CASE 
								WHEN CLAIM_MVMT_TYPE_2='614218' THEN MVMT_AMT_USD *-1	--ALAE
								WHEN CLAIM_MVMT_TYPE_2='614226' THEN MVMT_AMT_USD *-1	--IND
								WHEN CLAIM_MVMT_TYPE_2='614234' THEN MVMT_AMT_USD		--SUB
								WHEN CLAIM_MVMT_TYPE_2='614230' THEN MVMT_AMT_USD		--SAL
								WHEN CLAIM_MVMT_TYPE_2='69270416' THEN MVMT_AMT_USD		--EXP
								WHEN CLAIM_MVMT_TYPE_2='614222' THEN MVMT_AMT_USD		--DEF
								WHEN CLAIM_MVMT_TYPE_2='69053169' THEN MVMT_AMT_USD		--LEG
								WHEN CLAIM_MVMT_TYPE_2='69134134' THEN MVMT_AMT_USD		--LIT
								ELSE MVMT_AMT_USD END 	
							ELSE 0 END )as decimal(20, 2)) as CLM_RES_RI_USD,
	
						CAST( 0 as decimal(20, 2)) as CLM_RES_ORIG ,
						CAST( 0 as decimal(20, 2)) as CLM_IND_RES_USD  ,
						CAST(0 as decimal(20, 2)) as CLM_PD_GR_USD ,
						CAST(0 as decimal(20, 2)) as CLM_PD_GR_ORIG ,
						CAST(0 as decimal(20, 2)) as CLM_PD_ORIG  ,
						CAST(0 as decimal(20, 2)) as CLM_SAL_RES_USD ,
						CAST( 0 as decimal(20, 2))  as CLM_SUB_PD_ORIG  ,
						CAST((CASE WHEN OUTSTANDING_PAYMENT='508678' AND CLAIM_MVMT_TYPE_2='614234'  THEN TRAN_AMT ELSE 0 END )as decimal(20, 2)) as CLM_SUB_PD_RI_ORIG  ,
						CAST((CASE WHEN OUTSTANDING_PAYMENT='508678' AND CLAIM_MVMT_TYPE_2='69270416'  THEN TRAN_AMT_USD  ELSE 0 END )as decimal(20, 2)) as CLM_EXP_PD_RI_USD ,
						CAST((CASE WHEN OUTSTANDING_PAYMENT='508678' AND CLAIM_MVMT_TYPE_2='69270416'  THEN TRAN_AMT  ELSE 0 END )as decimal(20, 2)) as CLM_EXP_PD_RI_ORIG ,
						CAST( 0 as decimal(20, 2)) as CLM_EXP_PD_ORIG ,
						CAST( 0 as decimal(20, 2)) as CLM_EXP_PD_USD , 
						CAST(0 as decimal(20, 2)) as CLM_INC_TOT_ORIG ,
						CAST(0 as decimal(20, 2)) as CLM_INC_TOT_RI_ORIG  ,
						CAST(0 as decimal(20, 2)) as CLM_INC_TOT_RI_USD ,
						CAST(0 as decimal(20, 2)) as CLM_IND_PD_USD ,
						CAST((CASE WHEN OUTSTANDING_PAYMENT='508678' AND CLAIM_MVMT_TYPE_2='614234' THEN TRAN_AMT_USD ELSE 0 END )as decimal(20, 2)) as CLM_SUB_PD_RI_USD ,
						CAST( 0 as decimal(20, 2)) as CLM_SAL_PD_ORIG  ,
						CAST( 0 as decimal(20, 2)) as CLM_LEG_RES_FGU_ORIG ,
						CAST( 0 as decimal(20, 2)) as CLM_LEG_RES_FGU_USD  ,
						CAST( 0 as decimal(20, 2)) as CLM_LEG_RES_ORIG ,
						CAST((CASE WHEN OUTSTANDING_PAYMENT='508678' AND CLAIM_MVMT_TYPE_2='614218'  THEN TRAN_AMT_USD *-1  ELSE 0 END )as decimal(20, 2)) as CLM_ALAE_PD_RI_USD ,
						CAST(0 as decimal(20, 2)) as CLM_ALAE_PD_USD  ,
						CAST(0 as decimal(20, 2)) as CLM_ALAE_RES_FGU_ORIG ,
						CAST(0 as decimal(20, 2)) as CLM_EXP_RES_FGU_ORIG ,
						CAST( 0 as decimal(20, 2)) as CLM_EXP_RES_FGU_USD ,
						CAST( 0 as decimal(20, 2)) as CLM_EXP_RES_ORIG ,
						CAST((CASE WHEN OUTSTANDING_PAYMENT='508671' AND GGN_OUTSTANDING_TYPE='508685' AND CLAIM_MVMT_TYPE_2='614234'   THEN MVMT_AMT  ELSE 0 END ) as decimal(20, 2)) as CLM_SUB_RES_RI_ORIG ,
						CAST((CASE WHEN OUTSTANDING_PAYMENT='508671' AND GGN_OUTSTANDING_TYPE='508685' AND CLAIM_MVMT_TYPE_2='69053169'  THEN MVMT_AMT  ELSE 0 END ) as decimal(20, 2)) as CLM_LEG_RES_RI_ORIG  ,
						CAST((CASE WHEN OUTSTANDING_PAYMENT='508671' AND GGN_OUTSTANDING_TYPE='508685' AND CLAIM_MVMT_TYPE_2='69053169'  THEN MVMT_AMT_USD  ELSE 0 END ) as decimal(20, 2)) as CLM_LEG_RES_RI_USD  ,
						CAST((CASE WHEN OUTSTANDING_PAYMENT='508671' AND GGN_OUTSTANDING_TYPE='508685' AND CLAIM_MVMT_TYPE_2='69270416'  THEN MVMT_AMT  ELSE 0 END ) as decimal(20, 2)) as CLM_EXP_RES_RI_ORIG  ,
						CAST((CASE WHEN OUTSTANDING_PAYMENT='508671' AND GGN_OUTSTANDING_TYPE='508685' AND CLAIM_MVMT_TYPE_2='69270416'  THEN MVMT_AMT_USD  ELSE 0 END ) as decimal(20, 2)) as CLM_EXP_RES_RI_USD  ,
						CAST( 0 as decimal(20, 2)) as CLM_EXP_RES_USD,
						CAST( 0 as decimal(20, 2)) as CLM_LEG_PD_ORIG ,
						CAST((CASE WHEN OUTSTANDING_PAYMENT='508678' AND CLAIM_MVMT_TYPE_2='69053169'  THEN TRAN_AMT  ELSE 0 END )as decimal(20, 2)) as CLM_LEG_PD_RI_ORIG ,
						CAST( 0 as decimal(20, 2)) as CLM_LEG_RES_USD  ,
						CAST((CASE WHEN OUTSTANDING_PAYMENT='508678' AND CLAIM_MVMT_TYPE_2='69053169'  THEN TRAN_AMT_USD  ELSE 0 END )as decimal(20, 2)) as CLM_LEG_PD_RI_USD  ,
						CAST( 0 as decimal(20, 2)) as CLM_LIT_PD_ORIG ,
						CAST( 0 as decimal(20, 2)) as CLM_LEG_PD_USD ,
						CAST((CASE WHEN OUTSTANDING_PAYMENT='508678' AND CLAIM_MVMT_TYPE_2='69134134'  THEN TRAN_AMT  ELSE 0 END )as decimal(20, 2)) as CLM_LIT_PD_RI_ORIG  ,
						CAST((CASE WHEN OUTSTANDING_PAYMENT='508678' AND CLAIM_MVMT_TYPE_2='69134134'  THEN TRAN_AMT_USD  ELSE 0 END )as decimal(20, 2)) as CLM_LIT_PD_RI_USD  ,
						CAST( 0 as decimal(20, 2)) as CLM_LIT_PD_USD ,
						CAST( 0 as decimal(20, 2)) as CLM_LIT_RES_FGU_ORIG  ,
						CAST( 0  as decimal(20, 2)) as CLM_LIT_RES_FGU_USD  ,
						CAST( 0 as decimal(20, 2)) as CLM_LIT_RES_ORIG  ,
						CAST((CASE WHEN OUTSTANDING_PAYMENT='508671' AND GGN_OUTSTANDING_TYPE='508685' AND CLAIM_MVMT_TYPE_2='69134134'  THEN MVMT_AMT  ELSE 0 END ) as decimal(20, 2)) as CLM_LIT_RES_RI_ORIG,
						CAST((CASE WHEN OUTSTANDING_PAYMENT='508678' AND CLAIM_MVMT_TYPE_2='614230'  THEN TRAN_AMT ELSE 0 END )as decimal(20, 2)) as CLM_SAL_PD_RI_ORIG  ,
						CAST(0 as decimal(20, 2)) as CLM_SAL_PD_USD  ,
						CAST(0 as decimal(20, 2)) as CLM_SAL_RES_FGU_ORIG  ,
						CAST(0 as decimal(20, 2)) as CLM_SAL_RES_FGU_USD ,
						CAST((CASE WHEN OUTSTANDING_PAYMENT='508671' AND GGN_OUTSTANDING_TYPE='508685' AND CLAIM_MVMT_TYPE_2='614230'   THEN MVMT_AMT  ELSE 0 END ) as decimal(20, 2)) as CLM_SAL_RES_RI_ORIG ,
						CAST((CASE WHEN OUTSTANDING_PAYMENT='508671' AND GGN_OUTSTANDING_TYPE='508685' AND CLAIM_MVMT_TYPE_2='614230' THEN MVMT_AMT_USD  ELSE 0 END ) as decimal(20, 2)) as CLM_SAL_RES_RI_USD,
						CAST(MVMT_AMT_USD as decimal(20, 2)) as MVMT_AMT_USD  ,
						CAST((CASE WHEN OUTSTANDING_PAYMENT='508671' AND GGN_OUTSTANDING_TYPE='508685' AND CLAIM_MVMT_TYPE_2='69134134'  THEN MVMT_AMT_USD  ELSE 0 END ) as decimal(20, 2)) as CLM_LIT_RES_RI_USD  ,
						CAST( 0 as decimal(20, 2)) as CLM_LIT_RES_USD  ,
						CAST( 0 as decimal(20, 2))  as CLM_SUB_PD_USD ,
						CAST( 0 as decimal(20, 2)) as CLM_SUB_RES_FGU_USD,
						CAST( 0 as decimal(20, 2)) as CLM_DEF_RES_USD  ,
						CAST( 0 as decimal(20, 2))  as CLM_ALAE_RES_FGU_USD ,
						CAST( 0 as decimal(20, 2)) as CLM_ALAE_RES_ORIG ,
						CAST((CASE WHEN OUTSTANDING_PAYMENT='508671' AND GGN_OUTSTANDING_TYPE='508685' AND CLAIM_MVMT_TYPE_2='614218' THEN MVMT_AMT *-1  ELSE 0 END ) as decimal(20, 2)) as CLM_ALAE_RES_RI_ORIG ,
						CAST( 0 as decimal(20, 2)) as CLM_SUB_RES_ORIG ,
						CAST(0 as decimal(20, 2)) as CLM_INC_TOT_GRS_ORIG ,
						CAST(0 as decimal(20, 2)) as CLM_INC_TOT_GRS_USD  ,
						CAST((CASE WHEN OUTSTANDING_PAYMENT='508671' AND GGN_OUTSTANDING_TYPE='508685' AND CLAIM_MVMT_TYPE_2='614218' THEN MVMT_AMT_USD *-1 ELSE 0 END ) as decimal(20, 2)) as CLM_ALAE_RES_RI_USD  ,
						CAST((CASE WHEN OUTSTANDING_PAYMENT='508671' AND GGN_OUTSTANDING_TYPE='508685' AND CLAIM_MVMT_TYPE_2='614234' THEN MVMT_AMT_USD  ELSE 0 END ) as decimal(20, 2)) as CLM_SUB_RES_RI_USD,
						CAST( 0 as decimal(20, 2)) as CLM_ALAE_RES_USD  ,
						CAST( 0 as decimal(20, 2)) as CLM_SUB_RES_USD ,
						CAST( 0 as decimal(20, 2)) as CLM_DEF_PD_ORIG ,
						CAST(MVMT_AMT as decimal(20, 2)) as MVMT_AMT  ,
						CAST((CASE WHEN OUTSTANDING_PAYMENT='508678' AND CLAIM_MVMT_TYPE_2='614222' THEN TRAN_AMT  ELSE 0 END )as decimal(20, 2)) as CLM_DEF_PD_RI_ORIG  ,
						CAST((CASE WHEN OUTSTANDING_PAYMENT='508678' AND CLAIM_MVMT_TYPE_2='614222' THEN TRAN_AMT_USD  ELSE 0 END )as decimal(20, 2)) as CLM_DEF_PD_RI_USD ,
						CAST(0 as decimal(20, 2)) as CLM_DEF_PD_USD  ,
						CAST( 0 as decimal(20, 2)) as CLM_DEF_RES_FGU_ORIG,
						CAST( 0 as decimal(20, 2)) as	CLM_DEF_RES_FGU_USD ,
						CAST( 0 as decimal(20, 2)) as CLM_DEF_RES_ORIG ,
						CAST( 0 as decimal(20, 2)) as CLM_SUB_RES_FGU_ORIG  ,
						CAST((CASE WHEN OUTSTANDING_PAYMENT='508671' AND GGN_OUTSTANDING_TYPE='508685' AND CLAIM_MVMT_TYPE_2='614222'  THEN MVMT_AMT  ELSE 0 END ) as decimal(20, 2)) as CLM_DEF_RES_RI_ORIG ,
						CAST((CASE WHEN OUTSTANDING_PAYMENT='508671' AND GGN_OUTSTANDING_TYPE='508685' AND CLAIM_MVMT_TYPE_2='614222'  THEN MVMT_AMT_USD  ELSE 0 END ) as decimal(20, 2)) as CLM_DEF_RES_RI_USD ,
						CAST(TRAN_AMT as decimal(20, 2)) as TRN_AMT ,
						CAST(0 as decimal(20, 2)) as CLM_RES_USD,
						CAST(TRAN_AMT_USD as decimal(20, 2)) as TRAN_AMT_USD ,
						CAST((CASE WHEN OUTSTANDING_PAYMENT='508678' AND CLAIM_MVMT_TYPE_2='614230' THEN TRAN_AMT_USD ELSE 0 END )as decimal(20, 2)) as CLM_SAL_PD_RI_USD ,
						CAST(0 as decimal(20, 2)) as CLM_SAL_RES_ORIG  ,
						CAST( 0 as decimal(20, 2)) as CLM_ALAE_PD_ORIG  ,
						CAST((CASE WHEN OUTSTANDING_PAYMENT='508678' AND CLAIM_MVMT_TYPE_2='614218' THEN TRAN_AMT *-1 ELSE 0 END )as decimal(20, 2)) as CLM_ALAE_PD_RI_ORIG ,
						CAST( 0 as decimal(20, 2)) as DEF_DED_PD ,
						CAST( 0 as decimal(20, 2)) as IND_DED_PD, 
						CAST( 0 as decimal(20, 2)) as DEF_DED_RES ,
						CAST( 0 as decimal(20, 2)) as IND_DED_RES,
						CAST( 0 as decimal(20, 2)) as IND_DED_RECOVERED,
						CAST( 0 as decimal(20, 2)) as DEF_DED_RECOVERED,
						CAST( 0 as decimal(20, 2)) as LAE_RECOVERED,
						CAST( 0 as decimal(20, 2)) as IND_OTHER_RECOVERED,
						CAST(TRANSACTION_INS_CD as VARCHAR(50)) as TRANSACTION_INS_CD,
						CAST(FINPRODGRP as VARCHAR(50)) as FINPRODGROUP,
						RESERVEGROUP,
						cast(COVERAGE as varchar(10) ) as COVERAGE,
						cast(INVOICE_NUMBER as VARCHAR(35)) as INVOICE_NUMBER,
						cast(MEDICAL_1099 as VARCHAR(2))	as MEDICAL_1099,
						cast(ATTORNEY_1099 as VARCHAR(2))	as ATTORNEY_1099,
						cast(CLAIMANT_OTHER_INCOME_1099 as VARCHAR(2)) as CLAIMANT_OTHER_INCOME_1099,
						cast( PARTICIPANT as varchar(30) ) as PART_OID,
						[REINSDESIGNATIONCODE1] = [REINSDESIGNATIONCODE1] ,
						[REINSDESIGNATIONCODE2]=[REINSDESIGNATIONCODE2],
						SettCurrCode,
						accounting_period_date = MTAP.K1PERIOD_OF_TIME,
						 0 ,
						 1	
						FROM Sandbox.procede.TDS_CLAIM_PROCEDE_RI  TRX
						INNER JOIN EDW_PREPROD.dbo.MAP_TIME MTAP ON TRX.REPORTING_DAY = MTAP.BE_ID collate database_default
						AND MTAP.END_DATE = '12/31/9999'                  
					
			
        /*Update*/
		UPDATE 	TRX
		SET
			CLM_INC_TOT_USD= CLM_PD_USD + CLM_RES_USD ,
			CLM_PD_GR_USD= CLM_PD_USD + CLM_PD_RI_USD,
			CLM_PD_GR_ORIG= CLM_PD_ORIG + CLM_PD_RI_ORIG,
			CLM_INC_TOT_ORIG= CLM_PD_ORIG +  CLM_RES_ORIG,
			CLM_INC_TOT_RI_ORIG = CLM_PD_RI_ORIG + CLM_RES_RI_ORIG,
			CLM_INC_TOT_RI_USD = CLM_PD_RI_USD + CLM_RES_RI_USD,
			CLM_INC_TOT_GRS_ORIG= CLM_PD_ORIG+ CLM_RES_ORIG+ CLM_RES_RI_ORIG+ CLM_PD_RI_ORIG ,
			CLM_INC_TOT_GRS_USD= CLM_PD_USD+ CLM_RES_USD+ CLM_RES_RI_USD+ CLM_PD_RI_USD
		FROM EDW_PREPROD.WHSUSR.RS_DIRECT_CLAIM TRX 
		INNER JOIN  Sandbox.procede.TDS_CLAIM_PROCEDE_RI TCPR 
		ON TCPR.CLM_TXN_HDR = TRX.CLM_TXN_HDR collate database_default 

		--RDU
		INSERT  INTO EDW_PREPROD.WHSUSR.RS_DIRECT_UNDERWRITING_IN
                ( DIRECT_MSTR_PLCY_OID ,
                  CEDED_MSTR_PLCY_OID ,
                  ACCOUNTED_FROM_DAY__OID ,
                  ACCOUNTED_TO_DAY__OID ,
                  ACCOUNTING_DAY__OID ,
                  ACCOUNTING_PERIOD_MONTH__ ,
                  ACC_SEQ_OID ,
                  ENTRY_DATE_DAY__OID ,
                  GROSS_RI_OID ,
                  JRNL_OID ,
                  ORIG_ORIG_CURR_OID ,
                  PART_OID ,
                  PAYEE_OID ,
                  PREM_FLG_OID ,
                  REPORTING_DAY__OID ,
                  REV_CD_OID ,
                  TRANSACTION_DATE_DAY__OID ,
                  TXN_TYPE_OID ,
                  ORIGN_BRKR_OID ,
                  CLM_SECT_OID ,
                  TXN_BRCH_OID ,
                  TRANSACTION_ASSURED_OID ,
                  TRANSACTION_BROKER_OID ,
                  TRANSACTION_INSURER_OID ,
                  NARRATIVE_OID ,
                  ALLOC_STATUS_OID ,
                  SETTLEMENT_ORIG_CURR_OID ,
                  TRANSACTION_LOB_OID ,
                  TRANSACTION_ASLOB_OID ,
                  PREALLOCATION_GROUP_OID ,
                  ADJ_ACCT_PERIOD_MONTH__OI ,
                  TRANSACTION_DATE ,
                  TRANSACTION_REFERENCE ,
                  AUDIT_NBR ,
                  TOTAL_EARNINGS_DAYS ,
                  EARNINGS_START_DATE ,
                  EARNINGS_END_DATE ,
                  STATSHEADERSEQ ,
                  StatsSecSeq ,
                  StatsAmtSeq ,
                  StatsLedgerSeq ,
                  StatsPostingSeq ,
                  TRANS_DESC ,
                  TRANS_REF1 ,
                  TRANS_REF2 ,
                  SETTL_DUE_DT ,
                  TRANSACTIONICPFLAG ,
                  TRANSACTIONICP ,
                  MISC_EXP ,
                  MISC_EXP_USD ,
                  DIRECT_TAX ,
                  CLSD_AMT_ORIG ,
                  WRITE_OFF_AMT_ORIG ,
                  WRITEOFFAMTSETT ,
                  WRITE_OFF_AMT_USD ,
                  CLSD_AMT_USD ,
                  SETTLE_EXC_DIFF_USD ,
                  TOT_ALLOC_AMT_ORIG ,
                  TOT_ALLOC_AMT_USD ,
                  TOT_UNALLOCATED_ORIG_CALC ,
                  TOT_UNALLOCATED_USD_CALC ,
                  DIRECT_TAX_USD ,
                  CEDING_FUNDS_WH ,
                  CEDING_FUNDS_WH_USD ,
                  CEDING_RNDNG_ERR ,
                  ACQUISITIONCOST ,
                  ACQUISITION_COST_USD ,
                  AWAC_RI_OVERRIDE ,
                  AWAC_RI_OVERRIDE_USD ,
                  BROKERAGEUSD ,
                  CEDED_ACQUISITION_COST ,
                  CEDED_ACQUISITION_COST_US ,
                  CEDED_AWAC_RI_OVERRIDE ,
                  CEDED_AWAC_RI_OVERRRIDE_U ,
                  CEDED_BROKERAGE ,
                  CEDED_BROKERAGE_USD ,
                  CEDED_COMMISSION ,
                  CEDED_COMMISSION_USD ,
                  AUTH_CLM_PD ,
                  AUTH_CLM_PD_RI ,
                  AUTH_CLM_PD_RIUSD ,
                  AUTH_CLM_PD_USD ,
                  CEDING_COMMISSION ,
                  CEDING_COMMISSION_USD ,
                  CEDED_INSURANCE_TAX ,
                  CEDED_INSURANCE_TAX__USD_ ,
                  PREMIUM_TAX ,
                  PREMIUM_TAX_USD ,
                  RNDNG_ERR ,
                  RNDNG_ERR_USD ,
                  CEDED_FEE_INCOME ,
                  CEDED_FEE_INCOME_USD ,
                  CEDED_FET_DED ,
                  CEDED_FET_DED_USD ,
                  CEDED_MISC_EXP ,
                  CEDED_MISC_EXP_USD ,
                  CEDED_PREM_TAX_AS_DED ,
                  CEDED_PREM_TAX_DED_USD ,
                  TOT_UNALLOCATED_ORIG ,
                  TOT_UNALLOCATED_USD ,
                  BROKERAGE ,
                  CEDING_RNDNG_ERR_USD ,
                  CEDEDPREMIUM ,
                  CEDEDPREMIUMUSD ,
                  COMMISION ,
                  COMMISSIONUSD ,
                  FINANCIALS_EXCHANGE_RATE ,
                  INSURANCE_PREMIUM_TAX ,
                  INSURANCE_PREMIUM_TAX_USD ,
                  INSURANCE_TAX ,
                  INS_TX_ADD_ORIG ,
                  INS_TX_ADD_USD ,
                  INS_TX_DED_ORIG ,
                  INS_TX_DED_USD ,
                  INSURANCE_TAX_USD ,
                  LAE ,
                  LAE_USD ,
                  NETPREMIUM ,
                  NETPREMIUMUSD ,
                  PREMIUM ,
                  PREMIUMUSD ,
                  SHARE_OF_WHOLE_PCT ,
                  TRANSACTION_AMOUNT ,
                  TRANSACTION_AMOUNT__USD_ ,
                  CEDED_TAX_USD ,
                  CEDED_INS_TAX_ADD_ORIG ,
                  CEDED_INS_TAX_ADD_USD ,
                  CEDED_INS_TAX_DEDUCT_ORIG ,
                  CEDED_INS_TAX_DEDUCT_USD ,
                  CEDED_TAX ,
                  FEE_INCOME ,
                  FEE_INCOME_USD ,
                  FET_DEDUTION ,
                  CEDEDNETPREMIUM ,
                  CEDEDNETPREMIUMUSD ,
                  FET_DEDUTION_USD ,
                  FUNDS_WH ,
                  FUNDS_WH_USD ,
                  CEDED_LAE ,
                  CEDED_LAE_USD ,
                  CEDED_PREMIUM_PERCENTAGE ,
                  FINPRODGROUP ,
                  RESERVEGROUP ,
                  REINSDESIGNATIONCODE1 ,
                  REINSDESIGNATIONCODE2 ,
				  [TXN_PROD_DEPT_CD],
				  [TXN_PROD_DEPT_NM],
                  accounting_period_date ,
                  source_key ,
                  is_procede 
                )
                SELECT  DIRECT_MSTR_PLCY_OID ,
                        CEDED_MSTR_PLCY_OID ,
                        ACCOUNTED_FROM_DAY__OID ,
                        ACCOUNTED_TO_DAY__OID ,
                        ACCOUNTING_DAY__OID ,
                        ACCOUNTING_PERIOD_MONTH__ ,
                        ACC_SEQ_OID ,
                        ENTRY_DATE_DAY__OID ,
                        GROSS_RI_OID ,
                        JRNL_OID ,
                        ORIG_ORIG_CURR_OID ,
                        PART_OID ,
                        PAYEE_OID ,
                        PREM_FLG_OID ,
                        REPORTING_DAY__OID ,
                        REV_CD_OID ,
                        TRANSACTION_DATE_DAY__OID ,
                        TXN_TYPE_OID ,
                        ORIGN_BRKR_OID ,
                        CLM_SECT_OID ,
                        TXN_BRCH_OID ,
                        TRANSACTION_ASSURED_OID ,
                        TRANSACTION_BROKER_OID ,
                        TRANSACTION_INSURER_OID ,
                        NARRATIVE_OID ,
                        ALLOC_STATUS_OID ,
                        SETTLEMENT_ORIG_CURR_OID ,
                        TRANSACTION_LOB_OID ,
                        TRANSACTION_ASLOB_OID ,
                        PREALLOCATION_GROUP_OID ,
                        ADJ_ACCT_PERIOD_MONTH__OI ,
                        TRANSACTION_DATE ,
                        TRANSACTION_REFERENCE ,
                        AUDIT_NBR ,
                        TOTAL_EARNINGS_DAYS ,
                        EARNINGS_START_DATE ,
                        EARNINGS_END_DATE ,
                        STATSHEADERSEQ ,
                        StatsSecSeq ,
                        StatsAmtSeq ,
                        StatsLedgerSeq ,
                        StatsPostingSeq ,
                        TRANS_DESC ,
                        TRANS_REF1 ,
                        TRANS_REF2 ,
                        SETTL_DUE_DT ,
                        TRANSACTIONICPFLAG ,
                        TRANSACTIONICP ,
                        MISC_EXP ,
                        MISC_EXP_USD ,
                        DIRECT_TAX ,
                        CLSD_AMT_ORIG ,
                        WRITE_OFF_AMT_ORIG ,
                        WRITEOFFAMTSETT ,
                        WRITE_OFF_AMT_USD ,
                        CLSD_AMT_USD ,
                        SETTLE_EXC_DIFF_USD ,
                        TOT_ALLOC_AMT_ORIG ,
                        TOT_ALLOC_AMT_USD ,
                        TOT_UNALLOCATED_ORIG_CALC ,
                        TOT_UNALLOCATED_USD_CALC ,
                        DIRECT_TAX_USD ,
                        CEDING_FUNDS_WH ,
                        CEDING_FUNDS_WH_USD ,
                        CEDING_RNDNG_ERR ,
                        ACQUISITIONCOST ,
                        ACQUISITION_COST_USD ,
                        AWAC_RI_OVERRIDE ,
                        AWAC_RI_OVERRIDE_USD ,
                        BROKERAGEUSD ,
                        CEDED_ACQUISITION_COST ,
                        CEDED_ACQUISITION_COST_US ,
                        CEDED_AWAC_RI_OVERRIDE ,
                        CEDED_AWAC_RI_OVERRRIDE_U ,
                        CEDED_BROKERAGE ,
                        CEDED_BROKERAGE_USD ,
                        CEDED_COMMISSION ,
                        CEDED_COMMISSION_USD ,
                        AUTH_CLM_PD ,
                        AUTH_CLM_PD_RI ,
                        AUTH_CLM_PD_RIUSD ,
                        AUTH_CLM_PD_USD ,
                        CEDING_COMMISSION ,
                        CEDING_COMMISSION_USD ,
                        CEDED_INSURANCE_TAX ,
                        CEDED_INSURANCE_TAX__USD_ ,
                        PREMIUM_TAX ,
                        PREMIUM_TAX_USD ,
                        RNDNG_ERR ,
                        RNDNG_ERR_USD ,
                        CEDED_FEE_INCOME ,
                        CEDED_FEE_INCOME_USD ,
                        CEDED_FET_DED ,
                        CEDED_FET_DED_USD ,
                        CEDED_MISC_EXP ,
                        CEDED_MISC_EXP_USD ,
                        CEDED_PREM_TAX_AS_DED ,
                        CEDED_PREM_TAX_DED_USD ,
                        TOT_UNALLOCATED_ORIG ,
                        TOT_UNALLOCATED_USD ,
                        BROKERAGE ,
                        CEDING_RNDNG_ERR_USD ,
                        CEDEDPREMIUM ,
                        CEDEDPREMIUMUSD ,
                        COMMISION ,
                        COMMISSIONUSD ,
                        FINANCIALS_EXCHANGE_RATE ,
                        INSURANCE_PREMIUM_TAX ,
                        INSURANCE_PREMIUM_TAX_USD ,
                        INSURANCE_TAX ,
                        INS_TX_ADD_ORIG ,
                        INS_TX_ADD_USD ,
                        INS_TX_DED_ORIG ,
                        INS_TX_DED_USD ,
                        INSURANCE_TAX_USD ,
                        LAE ,
                        LAE_USD ,
                        NETPREMIUM ,
                        NETPREMIUMUSD ,
                        PREMIUM ,
                        PREMIUMUSD ,
                        SHARE_OF_WHOLE_PCT ,
                        TRANSACTION_AMOUNT ,
                        TRANSACTION_AMOUNT__USD_ ,
                        CEDED_TAX_USD ,
                        CEDED_INS_TAX_ADD_ORIG ,
                        CEDED_INS_TAX_ADD_USD ,
                        CEDED_INS_TAX_DEDUCT_ORIG ,
                        CEDED_INS_TAX_DEDUCT_USD ,
                        CEDED_TAX ,
                        FEE_INCOME ,
                        FEE_INCOME_USD ,
                        FET_DEDUTION ,
                        CEDEDNETPREMIUM ,
                        CEDEDNETPREMIUMUSD ,
                        FET_DEDUTION_USD ,
                        FUNDS_WH ,
                        FUNDS_WH_USD ,
                        CEDED_LAE ,
                        CEDED_LAE_USD ,
                        CEDED_PREMIUM_PERCENTAGE ,
                        FINPRODGROUP ,
                        RESERVEGROUP ,
                        REINSDESIGNATIONCODE1 ,
                        REINSDESIGNATIONCODE2 ,
						PLCY_PROD_DEPT_CD ,
						PLCY_PROD_DEPT_NAME ,
                        accounting_period_date ,
                        0 ,
                        1
                FROM    ( SELECT    [DIRECT_MSTR_PLCY_OID] = DIRECT_MSTR_PLCY_OID , --
                                    [CEDED_MSTR_PLCY_OID] = CEDED_MSTR_PLCY_OID
                                    + '001' ,
                                    [ACCOUNTED_FROM_DAY__OID] = CLM_PAID_FROM_DAY__OID ,
                                    [ACCOUNTED_TO_DAY__OID] = CLM_PAID_TO_DAY__OID ,
                                    [ACCOUNTING_DAY__OID] = REPORTING_DAY__OID ,
                                    [ACCOUNTING_PERIOD_MONTH__] = MTAP.MONTH_ ,
                                    [ACC_SEQ_OID] = '6829444' ,
                                    [ENTRY_DATE_DAY__OID] = ENTRY_DATE_DAY__OID ,
                                    [GROSS_RI_OID] = '486618' , --RI
                                    [JRNL_OID] = '486660' , --CLM
                                    [ORIG_ORIG_CURR_OID] = ORIG_ORIG_CURR_OID ,
                                    [PART_OID] = CAST(PARTICIPANT AS VARCHAR(30)) ,
--[PAYEE_OID]	= PAYEE_OID,
                                    [PAYEE_OID] = CAST(CASE PART_BROKER
                                                         WHEN '22963066'
                                                         THEN [PARTICIPANT]
                                                         ELSE PART_BROKER
                                                       END AS VARCHAR(10)) , --06/14/2012
                                    [PREM_FLG_OID] = '7061474' , --Uncoded
                                    [REPORTING_DAY__OID] = REPORTING_DAY__OID ,
                                    [REV_CD_OID] = CASE WHEN MVT2.CLM_MVMT_TYP2_CD IN (
                                                             'ALA', 'DEF',
                                                             'LIT', 'LEG',
                                                             'EXP' )
                                                        THEN '613361'
                                                        WHEN MVT2.CLM_MVMT_TYP2_CD IN (
                                                             'IND', 'SUB',
                                                             'SAL' )
                                                        THEN '613361'
                                                   END ,
                                    [TRANSACTION_DATE_DAY__OID] = TRANSACTION_DATE_DAY__OID ,
                                    [TXN_TYPE_OID] = CASE WHEN MVT2.CLM_MVMT_TYP2_CD IN (
                                                              'ALA', 'DEF',
                                                              'LIT', 'LEG',
                                                              'EXP' )
                                                          THEN '7061404'
                                                          WHEN MVT2.CLM_MVMT_TYP2_CD IN (
                                                              'IND', 'SUB',
                                                              'SAL' )
                                                          THEN '7061388'
                                                          ELSE '7061364'
                                                     END ,
                                    [ORIGN_BRKR_OID] = POL.ORIG_BRKR ,
                                    [CLM_SECT_OID] = CLM_SECT_OID ,
                                    [TXN_BRCH_OID] = TRXBRANCH.BE_ID ,
                                    [TRANSACTION_ASSURED_OID] = TRXASSRD.BE_ID ,
                                    [TRANSACTION_BROKER_OID] = CAST(PART_BROKER AS VARCHAR(10)) ,
                                    [TRANSACTION_INSURER_OID] = TRXINS.BE_ID ,
                                    [NARRATIVE_OID] = NULL ,
--[ALLOC_STATUS_OID]			= '7203979',--Uncoded --03/27
                                    [ALLOC_STATUS_OID] = CASE TCPR.UnallocatedTranAmount
                                                           WHEN TCPR.TRAN_AMT
                                                           THEN '7203983'
                                                           WHEN 0.00
                                                           THEN '7203987'
                                                           ELSE '7203991'
                                                         END ,  --  03/27 1/7203983 Fully Unallocated, 2/7203987 Fully Allocated, 3/7203991 Partially Allocated,
                                    [SETTLEMENT_ORIG_CURR_OID] = ORIG_ORIG_CURR_OID ,
                                    [TRANSACTION_LOB_OID] = TRXLOB.BE_ID ,
                                    [TRANSACTION_ASLOB_OID] = ata.BE_ID , --05/11/12
--[TRANSACTION_ASLOB_OID]		= '42668111', --uncoded,
                                    [PREALLOCATION_GROUP_OID] = '27907336' ,  --???
                                    [ADJ_ACCT_PERIOD_MONTH__OI] = MTAP.MONTH_ ,
                                    [TRANSACTION_DATE] = TRXDATE.K2PERIOD_OF_TIME ,
                                    [TRANSACTION_REFERENCE] = TCPR.TRANSACTION_ID ,
--[AUDIT_NBR]				= CAST ( 'TRIP-' + TRANSACTION_REFERENCE as varchar(255) ) ,
                                    [AUDIT_NBR] = CAST ('T' + TRANSACTION_ID AS VARCHAR(255)) , -- 03/06/2013 Create unique audit number
                                    [TOTAL_EARNINGS_DAYS] = 0 ,
                                    [EARNINGS_START_DATE] = TRXDATE.K2PERIOD_OF_TIME ,
                                    [EARNINGS_END_DATE] = TRXDATE.K2PERIOD_OF_TIME ,
                                    [STATSHEADERSEQ] = TRX.STATSHEADERSEQ ,
                                    [StatsSecSeq] = TRX.STATSSECTIONSEQ ,
                                    [StatsAmtSeq] = '1' ,
--[StatsLedgerSeq]			= '0',
--03/12/13 - Make StatsLedgerSeq unique and equal to AUDIT_NBR
                                    [StatsLedgerSeq] = CAST ('T'
                                    + TRANSACTION_ID AS VARCHAR(255)) ,
                                    [StatsPostingSeq] = '1' ,
                                    [TRANS_DESC] = 'Procede Ceded Claim Transaction' ,
                                    [TRANS_REF1] = POL.PLCY_NBR ,
                                    [TRANS_REF2] = CAST (CLAIMID AS VARCHAR(255)) ,
                                    [SETTL_DUE_DT] = SettlementDueDate ,
                                    [TRANSACTIONICPFLAG] = TRX.TRANSACTIONICPFLAG ,
                                    [TRANSACTIONICP] = TRX.TRANSACTIONICP ,
                                    [MISC_EXP] = 0 ,
                                    [MISC_EXP_USD] = 0 ,
                                    [DIRECT_TAX] = 0 , 
--[CLSD_AMT_ORIG]				= 0,
                                    [CLSD_AMT_ORIG] = CASE WHEN MVT2.CLM_MVMT_TYP2_CD IN (
                                                              'SUB', 'SAL' )
                                                           THEN ( -1 )
                                                           ELSE 1
                                                      END
                                    * CAST(TRX.TRN_AMT - UnallocatedTranAmount AS MONEY) ,
                                    [WRITE_OFF_AMT_ORIG] = 0 ,
                                    [WRITEOFFAMTSETT] = 0 ,
                                    [WRITE_OFF_AMT_USD] = 0 ,
--[CLSD_AMT_USD]				=0,
                                    [CLSD_AMT_USD] = CASE WHEN MVT2.CLM_MVMT_TYP2_CD IN (
                                                              'SUB', 'SAL' )
                                                          THEN ( -1 )
                                                          ELSE 1
                                                     END
                                    * CAST(TRX.TRAN_AMT_USD
                                    - UnallocatedTranAmountUSD AS MONEY) ,
                                    [SETTLE_EXC_DIFF_USD] = 0 ,
--[TOT_ALLOC_AMT_ORIG]		= 0,
--[TOT_ALLOC_AMT_USD]			= 0,
                                    [TOT_ALLOC_AMT_ORIG] = CASE
                                                              WHEN MVT2.CLM_MVMT_TYP2_CD IN (
                                                              'SUB', 'SAL' )
                                                              THEN ( -1 )
                                                              ELSE 1
                                                           END
                                    * CAST(TRX.TRN_AMT - UnallocatedTranAmount AS MONEY) ,
                                    [TOT_ALLOC_AMT_USD] = CASE
                                                              WHEN MVT2.CLM_MVMT_TYP2_CD IN (
                                                              'SUB', 'SAL' )
                                                              THEN ( -1 )
                                                              ELSE 1
                                                          END
                                    * CAST(TRX.TRAN_AMT_USD
                                    - UnallocatedTranAmountUSD AS MONEY) ,
                                    [TOT_UNALLOCATED_ORIG_CALC] = 0 ,
                                    [TOT_UNALLOCATED_USD_CALC] = 0 ,
                                    [DIRECT_TAX_USD] = 0 ,
                                    [CEDING_FUNDS_WH] = 0 ,
                                    [CEDING_FUNDS_WH_USD] = 0 ,
                                    [CEDING_RNDNG_ERR] = 0 ,
                                    [ACQUISITIONCOST] = 0 , -- comm
                                    [ACQUISITION_COST_USD] = 0 ,
                                    [AWAC_RI_OVERRIDE] = 0 ,
                                    [AWAC_RI_OVERRIDE_USD] = 0 ,
                                    [BROKERAGEUSD] = 0 ,
                                    [CEDED_ACQUISITION_COST] = 0 ,
                                    [CEDED_ACQUISITION_COST_US] = 0 ,
                                    [CEDED_AWAC_RI_OVERRIDE] = 0 ,
                                    [CEDED_AWAC_RI_OVERRRIDE_U] = 0 ,
                                    [CEDED_BROKERAGE] = 0 ,
                                    [CEDED_BROKERAGE_USD] = 0 ,
                                    [CEDED_COMMISSION] = 0 ,
                                    [CEDED_COMMISSION_USD] = 0 ,
                                    [AUTH_CLM_PD] = 0 ,
                                    [AUTH_CLM_PD_RI] = ( CLM_IND_PD_RI_ORIG
                                                         * -1 ) + ( -1
                                                              * ( CLM_DEF_PD_RI_ORIG
                                                              + CLM_LIT_PD_RI_ORIG
                                                              + CLM_LEG_PD_RI_ORIG
                                                              + CLM_EXP_PD_RI_ORIG
                                                              + CLM_ALAE_PD_RI_ORIG
                                                              + CLM_SUB_PD_RI_ORIG
                                                              + CLM_SAL_PD_RI_ORIG ) ) , --06/12/2013 changed SAL/SUB  sign
                                    [AUTH_CLM_PD_RIUSD] = ( CLM_IND_PD_RI_USD
                                                            * -1 ) + ( -1
                                                              * ( CLM_DEF_PD_RI_USD
                                                              + CLM_LIT_PD_RI_USD
                                                              + CLM_LEG_PD_RI_USD
                                                              + CLM_EXP_PD_RI_USD
                                                              + CLM_ALAE_PD_RI_USD
                                                              + CLM_SUB_PD_RI_USD
                                                              + CLM_SAL_PD_RI_USD ) ) ,--06/12/2013 changed SAL/SUB sign
                                    [AUTH_CLM_PD_USD] = 0 ,
                                    [CEDING_COMMISSION] = 0 ,
                                    [CEDING_COMMISSION_USD] = 0 ,
                                    [CEDED_INSURANCE_TAX] = 0 ,
                                    [CEDED_INSURANCE_TAX__USD_] = 0 ,
                                    [PREMIUM_TAX] = 0 ,
                                    [PREMIUM_TAX_USD] = 0 ,
                                    [RNDNG_ERR] = 0 ,
                                    [RNDNG_ERR_USD] = 0 ,
                                    [CEDED_FEE_INCOME] = 0 ,
                                    [CEDED_FEE_INCOME_USD] = 0 ,
                                    [CEDED_FET_DED] = 0 ,
                                    [CEDED_FET_DED_USD] = 0 ,
                                    [CEDED_MISC_EXP] = 0 ,
                                    [CEDED_MISC_EXP_USD] = 0 ,
                                    [CEDED_PREM_TAX_AS_DED] = 0 ,
                                    [CEDED_PREM_TAX_DED_USD] = 0 ,
--[TOT_UNALLOCATED_ORIG]		= 0,
--[TOT_UNALLOCATED_USD]		= 0,
                                    TOT_UNALLOCATED_ORIG = CASE
                                                              WHEN MVT2.CLM_MVMT_TYP2_CD IN (
                                                              'SUB', 'SAL' )
                                                              THEN ( -1 )
                                                              ELSE 1
                                                           END
                                    * UnallocatedTranAmount ,
                                    TOT_UNALLOCATED_USD = CASE
                                                              WHEN MVT2.CLM_MVMT_TYP2_CD IN (
                                                              'SUB', 'SAL' )
                                                              THEN ( -1 )
                                                              ELSE 1
                                                          END
                                    * UnallocatedTranAmountUSD ,
                                    [BROKERAGE] = 0 ,
                                    [CEDING_RNDNG_ERR_USD] = 0 ,
                                    [CEDEDPREMIUM] = 0 ,
                                    [CEDEDPREMIUMUSD] = 0 ,
                                    [COMMISION] = 0 ,
                                    [COMMISSIONUSD] = 0 ,
                                    [FINANCIALS_EXCHANGE_RATE] = TRX.CLAIMTRANSACTIONFXRATE ,
                                    [INSURANCE_PREMIUM_TAX] = 0 ,
                                    [INSURANCE_PREMIUM_TAX_USD] = 0 ,
                                    [INSURANCE_TAX] = 0 ,
                                    [INS_TX_ADD_ORIG] = 0 ,
                                    [INS_TX_ADD_USD] = 0 ,
                                    [INS_TX_DED_ORIG] = 0 ,
                                    [INS_TX_DED_USD] = 0 ,
                                    [INSURANCE_TAX_USD] = 0 ,
                                    [LAE] = 0 ,
                                    [LAE_USD] = 0 ,
                                    [NETPREMIUM] = 0 ,
                                    [NETPREMIUMUSD] = 0 ,
                                    [PREMIUM] = 0 ,
                                    [PREMIUMUSD] = 0 ,
                                    [SHARE_OF_WHOLE_PCT] = 0 ,
                                    [TRANSACTION_AMOUNT] = TRX.TRN_AMT ,
                                    [TRANSACTION_AMOUNT__USD_] = TRX.TRAN_AMT_USD ,
                                    [CEDED_TAX_USD] = 0 ,
                                    [CEDED_INS_TAX_ADD_ORIG] = 0 ,
                                    [CEDED_INS_TAX_ADD_USD] = 0 ,
                                    [CEDED_INS_TAX_DEDUCT_ORIG] = 0 ,
                                    [CEDED_INS_TAX_DEDUCT_USD] = 0 ,
                                    [CEDED_TAX] = 0 ,
                                    [FEE_INCOME] = 0 ,
                                    [FEE_INCOME_USD] = 0 ,
                                    [FET_DEDUTION] = 0 ,
                                    [CEDEDNETPREMIUM] = 0 ,
                                    [CEDEDNETPREMIUMUSD] = 0 ,
                                    [FET_DEDUTION_USD] = 0 ,
                                    [FUNDS_WH] = 0 ,
                                    [FUNDS_WH_USD] = 0 ,
--01/06/2015 Exclude SAL/SUB
                                    [CEDED_LAE] = ( CLM_DEF_PD_RI_ORIG
                                                    + CLM_LIT_PD_RI_ORIG
                                                    + CLM_LEG_PD_RI_ORIG
                                                    + CLM_EXP_PD_RI_ORIG
                                                    + CLM_ALAE_PD_RI_ORIG )
                                    * ( -1 ) ,
                                    [CEDED_LAE_USD] = ( CLM_DEF_PD_RI_USD
                                                        + CLM_LIT_PD_RI_USD
                                                        + CLM_LEG_PD_RI_USD
                                                        + CLM_EXP_PD_RI_USD
                                                        + CLM_ALAE_PD_RI_USD )
                                    * ( -1 ) ,
                                    [CEDED_PREMIUM_PERCENTAGE] = 0 ,
                                    [FINPRODGROUP] = TRX.FINPRODGROUP ,
                                    RESERVEGROUP = TRX.RESERVEGROUP ,
                                    [REINSDESIGNATIONCODE1] = TRX.REINSDESIGNATIONCODE1 ,
                                    [REINSDESIGNATIONCODE2] = TRX.REINSDESIGNATIONCODE2 ,
                                    POL.[PLCY_PROD_DEPT_NAME] ,
                                    PLCY_PROD_DEPT_CD = CAST(POL.[PLCY_PROD_DEPT_CD] AS VARCHAR(10)) ,
                                    accounting_period_date = MTAP.K1PERIOD_OF_TIME
                          FROM      EDW_PREPROD.WHSUSR.RS_DIRECT_CLAIM_IN TRX
                                    INNER JOIN Sandbox.Procede.TDS_CLAIM_PROCEDE_RI TCPR ON TCPR.CLM_TXN_HDR = TRX.CLM_TXN_HDR COLLATE DATABASE_DEFAULT -- unique in Procede
                                    INNER JOIN EDW_PREPROD.dbo.MAP_CLAIM_MVMT_TYPE2 MVT2 ON TRX.CLAIM_MVMT_TYPE_2_OID = MVT2.BE_ID
                                                              AND MVT2.END_DATE = '12/31/9999'
                                    INNER JOIN EDW_PREPROD.dbo.MAP_TIME TRXDATE ON TRX.TRANSACTION_DATE_DAY__OID = TRXDATE.BE_ID
                                                              AND TRXDATE.END_DATE = '12/31/9999'
                                    INNER JOIN EDW_PREPROD.dbo.MAP_POLICY_DIRECT POL ON TRX.DIRECT_MSTR_PLCY_OID = POL.BE_ID
                                    INNER JOIN EDW_PREPROD.dbo.MAP_TRX_BRCH TRXBRANCH ON POL.BRANCH_CD = TRXBRANCH.TXN_BRCH_CD
                                                              AND TRXBRANCH.END_DATE = '12/31/9999'
                                    INNER JOIN EDW_PREPROD.dbo.MAP_TRANSACTION_ASSURED TRXASSRD ON POL.ASSRD_CD = TRXASSRD.TRANSACTION_ASSURED_CODE
                                                              AND TRXASSRD.END_DATE = '12/31/9999'
                                    INNER JOIN EDW_PREPROD.dbo.MAP_TRANSACTION_INSURER TRXINS ON TRX.TRANSACTION_INS_CD = TRXINS.TRANSACTION_INSURER_CODE
                                                              AND TRXINS.END_DATE = '12/31/9999'
                                    INNER JOIN EDW_PREPROD.dbo.MAP_TRANSACTION_LOB TRXLOB ON POL.LOB_CD = TRXLOB.TRANSACTION_LINE_OF_BUSIN
                                                              AND TRXLOB.END_DATE = '12/31/9999'
                                    INNER JOIN EDW_PREPROD.dbo.MAP_TIME MTAP ON TRX.REPORTING_DAY__OID = MTAP.BE_ID
                                                              AND MTAP.END_DATE = '12/31/9999'
                                    INNER JOIN EDW_PREPROD.dbo.ATT_TRANSACTION_ASLOB ata ON ata.TRANSACTION_ASLOB_CODE = ISNULL(TRX.CLM_TXN_ASLOB,
                                                              '0')
                          WHERE    LEFT(TRX.CEDED_MSTR_PLCY_OID, 3) = 'RI_'
                                    AND -- Only Procede claim transaction
                                    LEFT(TRX.CLM_TXN_HDR, 11) = 'PROCEDE-RIP'
                        ) AS a						
		
				
		
		


					
						
        COMMIT TRANSACTION 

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




