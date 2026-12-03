-- Database: EDW_PREPROD
-- Schema: dbo
-- Procedure: usp_load_rs_direct_claim_writeoff_procede



CREATE PROCEDURE [dbo].[usp_load_rs_direct_claim_writeoff_procede]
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
	**		11/13/2016	MAS				Reverse sign for SUB/SAL transactions - paid only
	**      2024/11/06  V.Savchuk       Using of _IN tables removed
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
		
        DECLARE @vdt_partition_datetime DATETIME
        SELECT  @vdt_partition_datetime = current_partition_date
        FROM    EDW_PREPROD..partition_manager
        WHERE   table_name = 'ALL'

		DROP TABLE IF EXISTS #missingHeader

		;WITH CTE AS
		(
			SELECT DISTINCT RDC.CLM_TXN_HDR FROM EDW_PREPROD.WHSUSR.RS_DIRECT_CLAIM RDC
			WHERE RDC.accounting_period_date >= @vdt_partition_datetime
				AND RDC.[CLM_TXN_HDR] LIKE 'WO-PROCEDE%'
		)
		SELECT 
			CLM_TXN_HDR
			INTO #missingHeader
		FROM EDW_STAGING.procede.TDS_CLAIM_WRITEOFF_PROCEDE TRX
			INNER JOIN EDW_PREPROD.dbo.MAP_TIME MTAP ON TRX.REPORTING_DAY = MTAP.BE_ID collate database_default              
		WHERE MTAP.K1PERIOD_OF_TIME >= @vdt_partition_datetime
			AND TRX.Direct_Master_Policy IS NOT NULL
			AND NOT EXISTS(SELECT TOP 1 * FROM CTE WHERE CTE.CLM_TXN_HDR COLLATE DATABASE_DEFAULT = TRX.CLM_TXN_HDR)
		OPTION (RECOMPILE)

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
				CAST(CLAIMTRANSACTIONFXRATE as decimal(18, 5)) as CLAIMTRANSACTIONFXRATE  ,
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
						WHEN CLAIM_MVMT_TYPE_2='614234' THEN TRAN_AMT *-1	--SUB
						WHEN CLAIM_MVMT_TYPE_2='614230' THEN TRAN_AMT *-1	--SAL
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
						WHEN CLAIM_MVMT_TYPE_2='614234' THEN TRAN_AMT_USD *-1	--SUB
						WHEN CLAIM_MVMT_TYPE_2='614230' THEN TRAN_AMT_USD *-1	--SAL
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
				CAST((CASE WHEN OUTSTANDING_PAYMENT='508678' AND CLAIM_MVMT_TYPE_2='614234'  THEN TRAN_AMT *-1 ELSE 0 END )as decimal(20, 2)) as CLM_SUB_PD_RI_ORIG  ,
				CAST((CASE WHEN OUTSTANDING_PAYMENT='508678' AND CLAIM_MVMT_TYPE_2='69270416'  THEN TRAN_AMT_USD  ELSE 0 END )as decimal(20, 2)) as CLM_EXP_PD_RI_USD ,
				CAST((CASE WHEN OUTSTANDING_PAYMENT='508678' AND CLAIM_MVMT_TYPE_2='69270416'  THEN TRAN_AMT  ELSE 0 END )as decimal(20, 2)) as CLM_EXP_PD_RI_ORIG ,
				CAST( 0 as decimal(20, 2)) as CLM_EXP_PD_ORIG ,
				CAST( 0 as decimal(20, 2)) as CLM_EXP_PD_USD , 
				CAST(0 as decimal(20, 2)) as CLM_INC_TOT_ORIG ,
				CAST(0 as decimal(20, 2)) as CLM_INC_TOT_RI_ORIG  ,
				CAST(0 as decimal(20, 2)) as CLM_INC_TOT_RI_USD ,
				CAST(0 as decimal(20, 2)) as CLM_IND_PD_USD ,
				CAST((CASE WHEN OUTSTANDING_PAYMENT='508678' AND CLAIM_MVMT_TYPE_2='614234' THEN TRAN_AMT_USD *-1 ELSE 0 END )as decimal(20, 2)) as CLM_SUB_PD_RI_USD ,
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
				CAST((CASE WHEN OUTSTANDING_PAYMENT='508678' AND CLAIM_MVMT_TYPE_2='614230'  THEN TRAN_AMT *-1 ELSE 0 END )as decimal(20, 2)) as CLM_SAL_PD_RI_ORIG  ,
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
				CAST((CASE WHEN OUTSTANDING_PAYMENT='508678' AND CLAIM_MVMT_TYPE_2='614230' THEN TRAN_AMT_USD *-1 ELSE 0 END )as decimal(20, 2)) as CLM_SAL_PD_RI_USD ,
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
				accounting_period_date = MTAP.K1PERIOD_OF_TIME,
				TRX.source_key ,
				1	
				FROM EDW_STAGING.procede.TDS_CLAIM_WRITEOFF_PROCEDE TRX
				INNER JOIN EDW_PREPROD.dbo.MAP_TIME MTAP ON TRX.REPORTING_DAY = MTAP.BE_ID collate database_default
				WHERE MTAP.K1PERIOD_OF_TIME >= @vdt_partition_datetime
					AND CLM_TXN_HDR IN (SELECT CLM_TXN_HDR FROM #missingHeader)
				
				/*Update*/
				UPDATE 
				 EDW_PREPROD.WHSUSR.RS_DIRECT_CLAIM
				SET
				 CLM_INC_TOT_USD= CLM_PD_USD + CLM_RES_USD ,
				 CLM_PD_GR_USD= CLM_PD_USD + CLM_PD_RI_USD,
				 CLM_PD_GR_ORIG= CLM_PD_ORIG + CLM_PD_RI_ORIG,
				 CLM_INC_TOT_ORIG= CLM_PD_ORIG +  CLM_RES_ORIG,
				 CLM_INC_TOT_RI_ORIG = CLM_PD_RI_ORIG + CLM_RES_RI_ORIG,
				 CLM_INC_TOT_RI_USD = CLM_PD_RI_USD + CLM_RES_RI_USD,
				 CLM_INC_TOT_GRS_ORIG= CLM_PD_ORIG+ CLM_RES_ORIG+ CLM_RES_RI_ORIG+ CLM_PD_RI_ORIG ,
				 CLM_INC_TOT_GRS_USD= CLM_PD_USD+ CLM_RES_USD+ CLM_RES_RI_USD+ CLM_PD_RI_USD
				WHERE
					accounting_period_date >= @vdt_partition_datetime
					AND CLM_TXN_HDR COLLATE DATABASE_DEFAULT IN (SELECT CLM_TXN_HDR FROM #missingHeader)

		
		/*Gather info for etl_controller*/
		
		SET @vn_rows_processed = ROWCOUNT_BIG()
        SET @vn_last_processed_event_id = SCOPE_IDENTITY()
        SET @vdt_process_end_datetime = CURRENT_TIMESTAMP
        SELECT  @vn_max_event_id = ISNULL(@vn_last_processed_event_id,
                                          @vn_max_event_id)
                                        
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


