-- Database: EDW_PREPROD
-- Schema: dbo
-- Procedure: usp_load_rs_direct_claim_darwin


CREATE PROCEDURE [dbo].[usp_load_rs_direct_claim_darwin]
AS /*****************************************************************************
	**		Name:	dbo.usp_load_rs_direct_claim_darwin
	**		Desc:	Final load into RS_DIRECT_CLAIM_IN 
	**		Tables:  
	**			dbo.tablename
	**	 			describe why tables is used
	**
	**		Date:		Author:			Description:
	**		----------	------------	---------------------------------------
	**		09/06/2012	Neil Reilly		Initial verstion
	**		01/30/2013	Tom Pickrell	Initial verstion
	**		02/04/2013	Tom Pickrell	Rebuild indexes on RS_DIRECT_CLAIM_IN
	**		02/07/2013	Gray Eastaugh	Changes to correct orig currency fields to use original currency source amounts (instead of USD fields)
	**		04/26/2013	Gray Eastaugh	Addition of DRG_TRANSACTIONTYPE for user querying in EDW
	**		07/03/2013	Tom Pickrell	Fix MVMT_AMT, was being loaded with MVMT_AMT_USD amt
	**		06/19/2014	Tom Pickrell	Add PAYMENTDELIVERYTYPE for ivos payments
	**		09/02/2015  Robert Mc Gonigle  This proc was formerly SRC_DRW_DB.dbo.usp_load_rs_direct_claim_darwin.
	**                                   Moved it to edw_preprod to be consistent with similar procs.
	**                                   Updated to take advantage of partitioning of edw_preprod.whsusr.rs_direct_claim.
	**                                   AccuRev #1658. INC0229633, CCB #5552.
	**		04/04/2017	Tom Pickrell	Add PAYMENT_COMMENT for ivos payments
	**		05/15/2017	Gray Eastaugh	Change the DELETE from IN table logic to use source_key instead	
	**		09Aug2017	Carlos Goncalves Add 3 new columns for ivos payments
	**		03Oct2017	Carlos Goncalves Added Medical_transaction  Indicator
	**		2019-04-25	Gray Eastaugh	 Split subro/salvage change
	**		2019-11-21	Tom Pickrell	 Fix subro/salvage (change transaction types) and add Deductible Indeminity/Defense Subro & Salvage types
	**		2021-02-08	Jean Joseph		Added Source_key 2 (Genius)
	**		2023-11-27  Robert Mc Gonigle  Updated to include openBox data as part of EDW2 OB integration.
	**		01/24/2025  Vl.Savchuk			Get rid of _IN tables
	******************************************************************************/

    SET NOCOUNT ON
   -- SET ANSI_WARNINGS OFF 
	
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

  --      DECLARE @vdt_partition_date DATETIME;
  --      SELECT  @vdt_partition_date = current_partition_date
  --      FROM    EDW_PREPROD.dbo.partition_manager
  --      WHERE   table_name = 'ALL';
        
  --      DELETE  EDW_PREPROD.WHSUSR.RS_DIRECT_CLAIM_IN
  --      WHERE source_key in (1,2,3,12) and isnull(is_procede,0)=0

		---- Seed the IN table with the existing Dragon/Vault source data
		--INSERT INTO EDW_PREPROD.whsusr.RS_DIRECT_CLAIM_IN 
		--SELECT * FROM EDW_PREPROD.whsusr.RS_DIRECT_CLAIM 
		--WHERE source_key in (1,2,3,12)
		--AND isnull(is_procede,0)=0
		--AND accounting_period_date>=@vdt_partition_date;
		

      --  INSERT  INTO EDW_PREPROD.WHSUSR.RS_DIRECT_CLAIM_IN
      --          ( DIRECT_MSTR_PLCY_OID ,
      --            CEDED_MSTR_PLCY_OID ,
      --            CLAIM_MVMT_TYPE_2_OID ,
      --            CLM_SECT_OID ,
      --            CLM_PAID_FROM_DAY__OID ,
      --            CLM_PAID_TO_DAY__OID ,
      --            ENTRY_DATE_DAY__OID ,
      --            FGU_AMOUNT_OID ,
      --            GGN_OUTSTANDING_TYPE_OID ,
      --            ORIG_ORIG_CURR_OID ,
      --            OUTSTANDING_PAYMENT_OID ,
      --            RI_ATTACHMENT_SEQUENCE_OI ,
      --            PAYMENT_DAY__OID ,
      --            PAYEE_OID ,
      --            OS_STATUS_OID ,
      --            POSTING_DAY__OID ,
      --            REPORTING_DAY__OID ,
      --            TRANSACTION_DATE_DAY__OID ,
      --            AUTH_STATUS_OID ,
      --            CLM_USR_OID ,
      --            AMOUNT_RETAINED_FLAG_OID ,
      --            CLAIM_PAYMENT_AUTH_OID ,
      --            TRANSACTION_REFERENCE ,
      --            TRANSACTION_DATE ,
      --            PAYMENT_AUTH_DATE ,
      --            PAYMENT_AUTH_TIME ,
      --            CLM_TXN_ASLOB ,
      --            STATSHEADERSEQ ,
      --            STATSSECTIONSEQ ,
      --            CLM_TXN_HDR ,
      --            CLM_TXN_AMT ,
      --            CLAIMTRANSACTIONFXRATE ,
      --            TRANSACTIONICPFLAG ,
      --            TRANSACTIONICP ,
      --            CLM_INC_TOT_USD ,
      --            CLM_IND_PD_RI_ORIG ,
      --            CLM_IND_RES_FGU_ORIG ,
      --            CLM_IND_RES_RI_USD ,
      --            CLM_PD_RI_ORIG ,
      --            CLM_PD_RI_USD ,
      --            CLM_PD_USD ,
      --            CLM_RES_FGU_ORIG ,
      --            CLM_RES_FGU_USD ,
      --            CLM_IND_PD_ORIG ,
      --            CLM_IND_PD_RI_USD ,
      --            CLM_IND_RES_FGU_USD ,
      --            CLM_IND_RES_ORIG ,
      --            CLM_IND_RES_RI_ORIG ,
      --            CLM_RES_RI_ORIG ,
      --            CLM_RES_RI_USD ,
      --            CLM_RES_ORIG ,
      --            CLM_IND_RES_USD ,
      --            CLM_PD_GR_USD ,
      --            CLM_PD_GR_ORIG ,
      --            CLM_PD_ORIG ,
      --            CLM_SAL_RES_USD ,
      --            CLM_SUB_PD_ORIG ,
      --            CLM_SUB_PD_RI_ORIG ,
      --            CLM_EXP_PD_RI_USD ,
      --            CLM_EXP_PD_RI_ORIG ,
      --            CLM_EXP_PD_ORIG ,
      --            CLM_EXP_PD_USD ,
      --            CLM_INC_TOT_ORIG ,
      --            CLM_INC_TOT_RI_ORIG ,
      --            CLM_INC_TOT_RI_USD ,
      --            CLM_IND_PD_USD ,
      --            CLM_SUB_PD_RI_USD ,
      --            CLM_SAL_PD_ORIG ,
      --            CLM_LEG_RES_FGU_ORIG ,
      --            CLM_LEG_RES_FGU_USD ,
      --            CLM_LEG_RES_ORIG ,
      --            CLM_ALAE_PD_RI_USD ,
      --            CLM_ALAE_PD_USD ,
      --            CLM_ALAE_RES_FGU_ORIG ,
      --            CLM_EXP_RES_FGU_ORIG ,
      --            CLM_EXP_RES_FGU_USD ,
      --            CLM_EXP_RES_ORIG ,
      --            CLM_SUB_RES_RI_ORIG ,
      --            CLM_LEG_RES_RI_ORIG ,
      --            CLM_LEG_RES_RI_USD ,
      --            CLM_EXP_RES_RI_ORIG ,
      --            CLM_EXP_RES_RI_USD ,
      --            CLM_EXP_RES_USD ,
      --            CLM_LEG_PD_ORIG ,
      --            CLM_LEG_PD_RI_ORIG ,
      --            CLM_LEG_RES_USD ,
      --            CLM_LEG_PD_RI_USD ,
      --            CLM_LIT_PD_ORIG ,
      --            CLM_LEG_PD_USD ,
      --            CLM_LIT_PD_RI_ORIG ,
      --            CLM_LIT_PD_RI_USD ,
      --            CLM_LIT_PD_USD ,
      --            CLM_LIT_RES_FGU_ORIG ,
      --            CLM_LIT_RES_FGU_USD ,
      --            CLM_LIT_RES_ORIG ,
      --            CLM_LIT_RES_RI_ORIG ,
      --            CLM_SAL_PD_RI_ORIG ,
      --            CLM_SAL_PD_USD ,
      --            CLM_SAL_RES_FGU_ORIG ,
      --            CLM_SAL_RES_FGU_USD ,
      --            CLM_SAL_RES_RI_ORIG ,
      --            CLM_SAL_RES_RI_USD ,
      --            MVMT_AMT_USD ,
      --            CLM_LIT_RES_RI_USD ,
      --            CLM_LIT_RES_USD ,
      --            CLM_SUB_PD_USD ,
      --            CLM_SUB_RES_FGU_USD ,
      --            CLM_DEF_RES_USD ,
      --            CLM_ALAE_RES_FGU_USD ,
      --            CLM_ALAE_RES_ORIG ,
      --            CLM_ALAE_RES_RI_ORIG ,
      --            CLM_SUB_RES_ORIG ,
      --            CLM_INC_TOT_GRS_ORIG ,
      --            CLM_INC_TOT_GRS_USD ,
      --            CLM_ALAE_RES_RI_USD ,
      --            CLM_SUB_RES_RI_USD ,
      --            CLM_ALAE_RES_USD ,
      --            CLM_SUB_RES_USD ,
      --            CLM_DEF_PD_ORIG ,
      --            MVMT_AMT ,
      --            CLM_DEF_PD_RI_ORIG ,
      --            CLM_DEF_PD_RI_USD ,
      --            CLM_DEF_PD_USD ,
      --            CLM_DEF_RES_FGU_ORIG ,
      --            CLM_DEF_RES_FGU_USD ,
      --            CLM_DEF_RES_ORIG ,
      --            CLM_SUB_RES_FGU_ORIG ,
      --            CLM_DEF_RES_RI_ORIG ,
      --            CLM_DEF_RES_RI_USD ,
      --            TRN_AMT ,
      --            CLM_RES_USD ,
      --            TRAN_AMT_USD ,
      --            CLM_SAL_PD_RI_USD ,
      --            CLM_SAL_RES_ORIG ,
      --            CLM_ALAE_PD_ORIG ,
      --            CLM_ALAE_PD_RI_ORIG ,
      --            DEF_DED_PD ,
      --            IND_DED_PD ,
      --            DEF_DED_RES ,
      --            IND_DED_RES ,
      --            IND_DED_RECOVERED ,
      --            DEF_DED_RECOVERED ,
      --            LAE_RECOVERED ,
      --            IND_OTHER_RECOVERED ,
      --            TRANSACTION_INS_CD ,
      --            FINPRODGROUP ,
      --            RESERVEGROUP ,
      --            COVERAGE ,
      --            INVOICE_NUMBER ,
      --            MEDICAL_1099 ,
      --            ATTORNEY_1099 ,
      --            CLAIMANT_OTHER_INCOME_1099 ,
      --            PAYMENTMETHOD ,
      --            PART_OID,
      --            DEF_DED_PD_ORIG ,
      --            IND_DED_PD_ORIG ,
      --            DEF_DED_RES_ORIG ,
      --            IND_DED_RES_ORIG ,
      --            IND_DED_RECOVERED_ORIG ,
      --            DEF_DED_RECOVERED_ORIG ,
      --            LAE_RECOVERED_ORIG ,
      --            IND_OTHER_RECOVERED_ORIG ,
      --            DRG_TRANSACTIONTYPE ,
      --            PAYMENTDELIVERYTYPE,
      --            accounting_period_date,
      --            source_key,
      --            PAYMENT_COMMENT,
				  --ROUTING_NUMBER,
				  --ACCOUNT_NUMBER,
				  --STANDARD_ENTRY_CLASS_CODE,
				  --Medical_Transaction
	     --       )
      --          SELECT  CAST(Direct_Master_Policy AS VARCHAR(20)) AS DIRECT_MSTR_PLCY_OID ,
      --                  CAST(CEDED_MASTER_POLICY AS VARCHAR(20)) AS CEDED_MSTR_PLCY_OID ,
      --                  CAST(CLAIM_MVMT_TYPE_2 AS VARCHAR(10)) AS CLAIM_MVMT_TYPE_2_OID ,
      --                  CAST(CLAIM_SECTION AS VARCHAR(20)) AS CLM_SECT_OID ,
      --                  CAST(CLM_PAID_FROM_DAY AS VARCHAR(10)) AS CLM_PAID_FROM_DAY__OID ,
      --                  CAST(CLM_PAID_TO_DAY AS VARCHAR(10)) AS CLM_PAID_TO_DAY__OID ,
      --                  CAST(ENTRY_DATE_DAY AS VARCHAR(10)) AS ENTRY_DATE_DAY__OID ,
      --                  CAST(FGU_AMOUNT AS VARCHAR(10)) AS FGU_AMOUNT_OID ,
      --                  CAST(GGN_OUTSTANDING_TYPE AS VARCHAR(10)) AS GGN_OUTSTANDING_TYPE_OID ,
      --                  CAST(ORIG_ORIGINAL_CURRENCY AS VARCHAR(10)) AS ORIG_ORIG_CURR_OID ,
      --                  CAST(OUTSTANDING_PAYMENT AS VARCHAR(10)) AS OUTSTANDING_PAYMENT_OID ,
      --                  CAST(RI_ATTACHMENT_SEQUENCE AS VARCHAR(10)) AS RI_ATTACHMENT_SEQUENCE_OI ,
      --                  CAST(PAYMENT_DAY AS VARCHAR(10)) AS PAYMENT_DAY__OID ,
      --                  CAST(PAYEE AS VARCHAR(10)) AS PAYEE_OID ,
      --                  CAST(OS_STATUS AS VARCHAR(10)) AS OS_STATUS_OID ,
      --                  CAST(POSTING_DAY AS VARCHAR(10)) AS POSTING_DAY__OID ,
      --                  CAST(REPORTING_DAY AS VARCHAR(10)) AS REPORTING_DAY__OID ,
      --                  CAST(TRANSACTION_DATE_DAY AS VARCHAR(10)) AS TRANSACTION_DATE_DAY__OID ,
      --                  CAST(AUTHORISATION_STATUS AS VARCHAR(10)) AS AUTH_STATUS_OID ,
      --                  CAST(CLAIM_USER AS VARCHAR(10)) AS CLM_USR_OID ,
      --                  CAST(AMOUNT_RETAINED_FLAG AS VARCHAR(10)) AS AMOUNT_RETAINED_FLAG_OID ,
      --                  CAST(CLAIM_PAYMENT_AUTHORISER AS VARCHAR(10)) AS CLAIM_PAYMENT_AUTH_OID ,
      --                  CAST(TRANSACTION_REF AS VARCHAR(255)) AS TRANSACTION_ID ,
      --                  CAST(TRANSACTION_DATE AS DATETIME) AS TRANSACTION_DATE ,
      --                  CAST(PAYMENT_AUTH_DATE AS DATETIME) AS PAYMENT_AUTH_DATE ,
      --                  CAST(PAYMENT_AUTH_TIME AS VARCHAR(255)) AS PAYMENT_AUTH_TIME ,
      --                  CAST(CLM_TXN_ASLOB AS VARCHAR(255)) AS CLM_TXN_ASLOB ,
      --                  CAST(STATSHEADERSEQ AS VARCHAR(255)) AS STATSHEADERSEQ ,
      --                  CAST(STATSSECTIONSEQ AS VARCHAR(255)) AS STATSSECTIONSEQ ,
      --                  CAST(CLM_TXN_HDR AS VARCHAR(255)) AS CLM_TXN_HDR ,
      --                  CAST(CLM_TXN_AMT AS VARCHAR(255)) AS CLM_TXN_AMT ,
      --                  CAST(CLAIMTRANSACTIONFXRATE AS DECIMAL(18, 5)) AS CLAIMTRANSACTIONFXRATE ,
      --                  CAST(TRANSACTIONICPFLAG AS VARCHAR(255)) AS TRANSACTIONICPFLAG ,
      --                  CAST(TRANSACTIONICP AS DECIMAL(18, 5)) AS TRANSACTIONICP ,
      --                  CAST(0 AS DECIMAL(20, 2)) AS CLM_INC_TOT_USD ,
      --                  CAST(( CASE WHEN RI_ATTACHMENT_SEQUENCE = '508692'
      --                                   AND OUTSTANDING_PAYMENT = '508678'
      --                                   AND CLAIM_MVMT_TYPE_2 = '614226'
      --                                   AND EDW_TRAN_CHECK <> 'DED/REC'
      --                              THEN TRAN_AMT * -1
      --                              ELSE 0
      --                         END ) AS DECIMAL(20, 2)) AS CLM_IND_PD_RI_ORIG ,
      --                  CAST(( CASE WHEN RI_ATTACHMENT_SEQUENCE = '508699'
      --                                   AND OUTSTANDING_PAYMENT = '508671'
      --                                   AND GGN_OUTSTANDING_TYPE = '508685'
      --                                   AND FGU_AMOUNT = '574614'
      --                                   AND CLAIM_MVMT_TYPE_2 = '614226'
      --                                   AND EDW_TRAN_CHECK <> 'DED/REC'
      --                              THEN TRAN_AMT
      --                              ELSE 0
      --                         END ) AS DECIMAL(20, 2)) AS CLM_IND_RES_FGU_ORIG ,
      --                  CAST(( CASE WHEN OS_STATUS NOT IN ( '4500534',
      --                                                      '4500538' )
      --                                   AND RI_ATTACHMENT_SEQUENCE = '508692'
      --                                   AND OUTSTANDING_PAYMENT = '508671'
      --                                   AND GGN_OUTSTANDING_TYPE = '508685'
      --                                   AND FGU_AMOUNT = '508664'
      --                                   AND CLAIM_MVMT_TYPE_2 = '614226'
      --                                   AND EDW_TRAN_CHECK <> 'DED/REC'
      --                              THEN TRAN_AMT_USD * -1
      --                              ELSE 0
      --                         END ) AS DECIMAL(20, 2)) AS CLM_IND_RES_RI_USD ,
      --                  CAST(( CASE WHEN RI_ATTACHMENT_SEQUENCE = '508692'
      --                                   AND OUTSTANDING_PAYMENT = '508678'
      --                                   AND EDW_TRAN_CHECK <> 'DED/REC'
      --                              THEN TRAN_AMT * -1
      --                              ELSE 0
      --                         END ) AS DECIMAL(20, 2)) AS CLM_PD_RI_ORIG ,
      --                  CAST(( CASE WHEN RI_ATTACHMENT_SEQUENCE = '508692'
      --                                   AND OUTSTANDING_PAYMENT = '508678'
      --                                   AND EDW_TRAN_CHECK <> 'DED/REC'
      --                              THEN TRAN_AMT_USD * -1
      --                              ELSE 0
      --                         END ) AS DECIMAL(20, 2)) AS CLM_PD_RI_USD ,
      --                  CAST(( CASE WHEN RI_ATTACHMENT_SEQUENCE = '508699'
      --                                   AND OUTSTANDING_PAYMENT = '508678'
      --                                   AND EDW_TRAN_CHECK <> 'DED/REC'
      --                              THEN TRAN_AMT_USD
      --                              ELSE 0
      --                         END ) AS DECIMAL(20, 2)) AS CLM_PD_USD ,
      --                  CAST(( CASE WHEN RI_ATTACHMENT_SEQUENCE = '508699'
      --                                   AND OUTSTANDING_PAYMENT = '508671'
      --                                   AND GGN_OUTSTANDING_TYPE = '508685'
      --                                   AND FGU_AMOUNT = '508664'
      --                                   AND OS_STATUS NOT IN ( '4500534',
      --                                                        '4500538' )
      --                                   AND EDW_TRAN_CHECK <> 'DED/REC'
      --                              THEN MVMT_AMT
      --                              ELSE 0
      --                         END ) AS DECIMAL(20, 2)) AS CLM_RES_FGU_ORIG ,
      --                  CAST(( CASE WHEN RI_ATTACHMENT_SEQUENCE = '508699'
      --                                   AND OUTSTANDING_PAYMENT = '508671'
      --                                   AND GGN_OUTSTANDING_TYPE = '508685'
      --                                   AND FGU_AMOUNT = '508664'
      --                                   AND OS_STATUS NOT IN ( '4500534',
      --                                                        '4500538' )
      --                                   AND EDW_TRAN_CHECK <> 'DED/REC'
      --                              THEN MVMT_AMT_USD
      --                              ELSE 0
      --                         END ) AS DECIMAL(20, 2)) AS CLM_RES_FGU_USD ,
      --                  CAST(( CASE WHEN RI_ATTACHMENT_SEQUENCE = '508699'
      --                                   AND OUTSTANDING_PAYMENT = '508678'
      --                                   AND CLAIM_MVMT_TYPE_2 = '614226'
      --                                   AND TRANSACTIONTYPE NOT IN (
      --                                   'Defense Subro/Salvage',
      --                                   'Indemnity Subro/Salvage',
						--				 'Medical Subro/Salvage',
						--				 'LAE Subro/Salvage',
						--				 'Defense Subrogation (Recovery)','Defense Salvage (Recovery)',
						--				 'Indemnity Subrogation (Recovery)','Indemnity Salvage (Recovery)',
						--				 'LAE Subrogation (Recovery)','LAE Salvage (Recovery)',
						--				 'Medical Subrogation (Recovery)','Medical Salvage (Recovery)')
      --                                   AND EDW_TRAN_CHECK <> 'DED/REC'
      --                              THEN TRAN_AMT
      --                              ELSE 0
      --                         END ) AS DECIMAL(20, 2)) AS CLM_IND_PD_ORIG ,
      --                  CAST(( CASE WHEN RI_ATTACHMENT_SEQUENCE = '508692'
      --                                   AND OUTSTANDING_PAYMENT = '508678'
      --                                   AND CLAIM_MVMT_TYPE_2 = '614226'
      --                                   AND TRANSACTIONTYPE NOT IN (
      --                                   'Defense Subro/Salvage',
      --                                   'Indemnity Subro/Salvage',
						--				 'Medical Subro/Salvage',
						--				 'LAE Subro/Salvage',
						--				 'Defense Subrogation (Recovery)','Defense Salvage (Recovery)',
						--				 'Indemnity Subrogation (Recovery)','Indemnity Salvage (Recovery)',
						--				 'LAE Subrogation (Recovery)','LAE Salvage (Recovery)',
						--				 'Medical Subrogation (Recovery)','Medical Salvage (Recovery)')
      --                                   AND EDW_TRAN_CHECK <> 'DED/REC'
      --                              THEN TRAN_AMT_USD * -1
      --                              ELSE 0
      --                         END ) AS DECIMAL(20, 2)) AS CLM_IND_PD_RI_USD ,
      --                  CAST(( CASE WHEN RI_ATTACHMENT_SEQUENCE = '508699'
      --                                   AND OUTSTANDING_PAYMENT = '508671'
      --                                   AND GGN_OUTSTANDING_TYPE = '508685'
      --                                   AND FGU_AMOUNT = '574614'
      --                                   AND CLAIM_MVMT_TYPE_2 = '614226'
      --                                   AND EDW_TRAN_CHECK <> 'DED/REC'
      --                              THEN MVMT_AMT_USD
      --                              ELSE 0
      --                         END ) AS DECIMAL(20, 2)) AS CLM_IND_RES_FGU_USD ,
      --                  CAST(( CASE WHEN OS_STATUS NOT IN ( '4500534',
      --                                                      '4500538' )
      --                                   AND RI_ATTACHMENT_SEQUENCE = '508699'
      --                                   AND OUTSTANDING_PAYMENT = '508671'
      --                                   AND GGN_OUTSTANDING_TYPE = '508685'
      --                                   AND FGU_AMOUNT = '508664'
      --                                   AND CLAIM_MVMT_TYPE_2 = '614226'
      --                                   AND EDW_TRAN_CHECK <> 'DED/REC'
      --                              THEN MVMT_AMT
      --                              ELSE 0
      --                         END ) AS DECIMAL(20, 2)) AS CLM_IND_RES_ORIG ,
      --                  CAST(( CASE WHEN OS_STATUS NOT IN ( '4500534',
      --                                                      '4500538' )
      --                                   AND RI_ATTACHMENT_SEQUENCE = '508692'
      --                                   AND OUTSTANDING_PAYMENT = '508671'
      --                                   AND GGN_OUTSTANDING_TYPE = '508685'
      --                                   AND FGU_AMOUNT = '508664'
      --                                   AND CLAIM_MVMT_TYPE_2 = '614226'
      --                                   AND EDW_TRAN_CHECK <> 'DED/REC'
      --                              THEN MVMT_AMT * -1
      --                              ELSE 0
      --                         END ) AS DECIMAL(20, 2)) AS CLM_IND_RES_RI_ORIG ,
      --                  CAST(( CASE WHEN AMOUNT_RETAINED_FLAG <> '28598841'
      --                                   AND RI_ATTACHMENT_SEQUENCE = '508692'
      --                                   AND OUTSTANDING_PAYMENT = '508671'
      --                                   AND GGN_OUTSTANDING_TYPE = '508685'
      --                                   AND FGU_AMOUNT = '508664'
      --                                   AND OS_STATUS NOT IN ( '4500534',
      --                                                        '4500538' )
      --                                   AND EDW_TRAN_CHECK <> 'DED/REC'
      --                              THEN MVMT_AMT * -1
      --                              ELSE 0
      --                         END ) AS DECIMAL(20, 2)) AS CLM_RES_RI_ORIG ,
      --                  CAST(( CASE WHEN AMOUNT_RETAINED_FLAG <> '28598841'
      --                                   AND RI_ATTACHMENT_SEQUENCE = '508692'
      --                                   AND OUTSTANDING_PAYMENT = '508671'
      --                                   AND GGN_OUTSTANDING_TYPE = '508685'
      --                                   AND FGU_AMOUNT = '508664'
      --                                   AND OS_STATUS NOT IN ( '4500534',
      --                                                        '4500538' )
      --                                   AND EDW_TRAN_CHECK <> 'DED/REC'
      --                              THEN MVMT_AMT_USD * -1
      --                              ELSE 0
      --                         END ) AS DECIMAL(20, 2)) AS CLM_RES_RI_USD ,
      --                  CAST(( CASE WHEN RI_ATTACHMENT_SEQUENCE = '508699'
      --                                   AND OUTSTANDING_PAYMENT = '508671'
      --                                   AND GGN_OUTSTANDING_TYPE = '508685'
      --                                   AND FGU_AMOUNT = '508664'
      --                                   AND OS_STATUS NOT IN ( '4500534',
      --                                                        '4500538' )
      --                                   AND EDW_TRAN_CHECK <> 'DED/REC'
      --                              THEN MVMT_AMT
      --                              ELSE 0
      --                         END ) AS DECIMAL(20, 2)) AS CLM_RES_ORIG ,
      --                  CAST(( CASE WHEN OS_STATUS NOT IN ( '4500534',
      --                                                      '4500538' )
      --                                   AND RI_ATTACHMENT_SEQUENCE = '508699'
      --                                   AND OUTSTANDING_PAYMENT = '508671'
      --                                   AND GGN_OUTSTANDING_TYPE = '508685'
      --                                   AND FGU_AMOUNT = '508664'
      --                                   AND CLAIM_MVMT_TYPE_2 = '614226'
      --                                   AND EDW_TRAN_CHECK <> 'DED/REC'
      --                              THEN MVMT_AMT_USD
      --                              ELSE 0
      --                         END ) AS DECIMAL(20, 2)) AS CLM_IND_RES_USD ,
      --                  CAST(0 AS DECIMAL(20, 2)) AS CLM_PD_GR_USD ,
      --                  CAST(0 AS DECIMAL(20, 2)) AS CLM_PD_GR_ORIG ,
      --                  CAST(( CASE WHEN RI_ATTACHMENT_SEQUENCE = '508699'
      --                                   AND OUTSTANDING_PAYMENT = '508678'
      --                                   AND EDW_TRAN_CHECK <> 'DED/REC'
      --                              THEN TRAN_AMT
      --                              ELSE 0
      --                         END ) AS DECIMAL(20, 2)) AS CLM_PD_ORIG ,
      --                  CAST(0 AS DECIMAL(20, 2)) AS CLM_SAL_RES_USD ,
      --                  CAST(( CASE WHEN RI_ATTACHMENT_SEQUENCE = '508699'
      --                                   AND OUTSTANDING_PAYMENT = '508678'
      --                                   AND CLAIM_MVMT_TYPE_2 = '614230'
      --                                   AND EDW_TRAN_CHECK <> 'DED/REC'
      --                              THEN TRAN_AMT
      --                              WHEN RI_ATTACHMENT_SEQUENCE = '508699'
      --                                   AND TRANSACTIONTYPE IN (
      --                                  'Indemnity Subro/Salvage',
						--				'Medical Subro/Salvage',
						--				'Indemnity Subrogation (Recovery)',
						--				'Medical Subrogation (Recovery)'
						--				  )
      --                                   AND EDW_TRAN_CHECK <> 'DED/REC'
      --                              THEN TRAN_AMT
      --                              ELSE 0
      --                         END ) AS DECIMAL(20, 2)) AS CLM_SUB_PD_ORIG ,
      --                  CAST(( CASE WHEN RI_ATTACHMENT_SEQUENCE = '508692'
      --                                   AND OUTSTANDING_PAYMENT = '508678'
      --                                   AND CLAIM_MVMT_TYPE_2 = '614230'
      --                                   AND EDW_TRAN_CHECK <> 'DED/REC'
      --                              THEN TRAN_AMT
      --                              WHEN RI_ATTACHMENT_SEQUENCE = '508692'
      --                                   AND TRANSACTIONTYPE IN (
      --                                  'Indemnity Subro/Salvage',
						--				'Medical Subro/Salvage',
						--				'Indemnity Subrogation (Recovery)',
						--				'Medical Subrogation (Recovery)'
						--				 )
      --                                   AND EDW_TRAN_CHECK <> 'DED/REC'
      --                              THEN TRAN_AMT
      --                              ELSE 0
      --                         END ) AS DECIMAL(20, 2)) AS CLM_SUB_PD_RI_ORIG ,
      --                  CAST(( CASE WHEN RI_ATTACHMENT_SEQUENCE = '508692'
      --                                   AND OUTSTANDING_PAYMENT = '508678'
      --                                   AND CLAIM_MVMT_TYPE_2 = '69270416'
      --                                   AND EDW_TRAN_CHECK <> 'DED/REC'
      --                              THEN TRAN_AMT_USD
      --                              ELSE 0
      --                         END ) AS DECIMAL(20, 2)) AS CLM_EXP_PD_RI_USD ,
      --                  CAST(( CASE WHEN RI_ATTACHMENT_SEQUENCE = '508692'
      --                                   AND OUTSTANDING_PAYMENT = '508678'
      --                                   AND CLAIM_MVMT_TYPE_2 = '69270416'
      --                                   AND EDW_TRAN_CHECK <> 'DED/REC'
      --                              THEN TRAN_AMT
      --                              ELSE 0
      --                         END ) AS DECIMAL(20, 2)) AS CLM_EXP_PD_RI_ORIG ,
      --                  CAST(( CASE WHEN RI_ATTACHMENT_SEQUENCE = '508699'
      --                                   AND OUTSTANDING_PAYMENT = '508678'
      --                                   AND CLAIM_MVMT_TYPE_2 = '69270416'
      --                                   AND EDW_TRAN_CHECK <> 'DED/REC'
      --                              THEN MVMT_AMT
      --                              ELSE 0
      --                         END ) AS DECIMAL(20, 2)) AS CLM_EXP_PD_ORIG ,
      --                  CAST(( CASE WHEN RI_ATTACHMENT_SEQUENCE = '508699'
      --                                   AND OUTSTANDING_PAYMENT = '508678'
      --                                   AND CLAIM_MVMT_TYPE_2 = '69270416'
      --                                   AND EDW_TRAN_CHECK <> 'DED/REC'
      --                              THEN MVMT_AMT_USD
      --                              ELSE 0
      --                         END ) AS DECIMAL(20, 2)) AS CLM_EXP_PD_USD ,
      --                  CAST(0 AS DECIMAL(20, 2)) AS CLM_INC_TOT_ORIG ,
      --                  CAST(0 AS DECIMAL(20, 2)) AS CLM_INC_TOT_RI_ORIG ,
      --                  CAST(0 AS DECIMAL(20, 2)) AS CLM_INC_TOT_RI_USD ,
      --                  CAST(( CASE WHEN RI_ATTACHMENT_SEQUENCE = '508699'
      --                                   AND OUTSTANDING_PAYMENT = '508678'
      --                                   AND CLAIM_MVMT_TYPE_2 = '614226'
      --                                   AND TRANSACTIONTYPE NOT IN (
						--				'Defense Subro/Salvage',
						--				'Indemnity Subro/Salvage',
						--				'LAE Subro/Salvage',
						--				'Medical Subro/Salvage',
						--				'Defense Subrogation (Recovery)',
						--				'Defense Salvage (Recovery)',
						--				'LAE Subrogation (Recovery)',
						--				'LAE Salvage (Recovery)',
						--				'Indemnity Subrogation (Recovery)',
						--				'Indemnity Salvage (Recovery)',
						--				'Medical Subrogation (Recovery)',
						--				'Medical Salvage (Recovery)'
						--				 )
      --                                   AND EDW_TRAN_CHECK <> 'DED/REC'
      --                              THEN TRAN_AMT_USD
      --                              ELSE 0
      --                         END ) AS DECIMAL(20, 2)) AS CLM_IND_PD_USD ,
      --                  CAST(( CASE WHEN RI_ATTACHMENT_SEQUENCE = '508692'
      --                                   AND OUTSTANDING_PAYMENT = '508678'
      --                                   AND CLAIM_MVMT_TYPE_2 = '614230'
      --                                   AND EDW_TRAN_CHECK <> 'DED/REC'
      --                              THEN TRAN_AMT_USD
      --                              WHEN RI_ATTACHMENT_SEQUENCE = '508692'
      --                                   AND TRANSACTIONTYPE IN ('Indemnity Subrogation (Recovery)','Medical Subrogation (Recovery)')
      --                              THEN TRAN_AMT_USD
      --                              ELSE 0
      --                         END ) AS DECIMAL(20, 2)) AS CLM_SUB_PD_RI_USD ,
      --                  CAST(( CASE WHEN RI_ATTACHMENT_SEQUENCE = '508699'
      --                                   AND OUTSTANDING_PAYMENT = '508678'
      --                                   AND CLAIM_MVMT_TYPE_2 = '614230'
      --                                   AND EDW_TRAN_CHECK <> 'DED/REC'
      --                              THEN TRAN_AMT
      --                              WHEN RI_ATTACHMENT_SEQUENCE = '508699'
      --                                   AND TRANSACTIONTYPE IN ('Indemnity Salvage (Recovery)','Medical Salvage (Recovery)')
      --                                   AND EDW_TRAN_CHECK <> 'DED/REC'
      --                              THEN TRAN_AMT
      --                              ELSE 0
      --                         END ) AS DECIMAL(20, 2)) AS CLM_SAL_PD_ORIG ,
      --                  CAST(( CASE WHEN RI_ATTACHMENT_SEQUENCE = '508699'
      --                                   AND OUTSTANDING_PAYMENT = '508671'
      --                                   AND GGN_OUTSTANDING_TYPE = '508685'
      --                                   AND FGU_AMOUNT = '574614'
      --                                   AND CLAIM_MVMT_TYPE_2 = '69053169'
      --                                   AND EDW_TRAN_CHECK <> 'DED/REC'
      --                              THEN MVMT_AMT
      --                              ELSE 0
      --                         END ) AS DECIMAL(20, 2)) AS CLM_LEG_RES_FGU_ORIG ,
      --                  CAST(( CASE WHEN RI_ATTACHMENT_SEQUENCE = '508699'
      --                                   AND OUTSTANDING_PAYMENT = '508671'
      --                                   AND GGN_OUTSTANDING_TYPE = '508685'
      --                                   AND FGU_AMOUNT = '574614'
      --                                   AND CLAIM_MVMT_TYPE_2 = '69053169'
      --                                   AND EDW_TRAN_CHECK <> 'DED/REC'
      --                              THEN MVMT_AMT_USD
      --                              ELSE 0
      --                         END ) AS DECIMAL(20, 2)) AS CLM_LEG_RES_FGU_USD ,
      --                  CAST(( CASE WHEN RI_ATTACHMENT_SEQUENCE = '508699'
      --                                   AND OUTSTANDING_PAYMENT = '508671'
      --                                   AND GGN_OUTSTANDING_TYPE = '508685'
      --                                   AND FGU_AMOUNT = '508664'
      --                                   AND CLAIM_MVMT_TYPE_2 = '69053169'
      --                                   AND EDW_TRAN_CHECK <> 'DED/REC'
      --                              THEN MVMT_AMT
      --                              ELSE 0
      --                         END ) AS DECIMAL(20, 2)) AS CLM_LEG_RES_ORIG ,
      --                  CAST(( CASE WHEN RI_ATTACHMENT_SEQUENCE = '508692'
      --                                   AND OUTSTANDING_PAYMENT = '508678'
      --                                   AND CLAIM_MVMT_TYPE_2 = '614218'
      --                                   AND EDW_TRAN_CHECK <> 'DED/REC'
      --                              THEN TRAN_AMT_USD * -1
      --                              ELSE 0
      --                         END ) AS DECIMAL(20, 2)) AS CLM_ALAE_PD_RI_USD ,
      --                  CAST(( CASE WHEN RI_ATTACHMENT_SEQUENCE = '508699'
      --                                   AND OUTSTANDING_PAYMENT = '508678'
      --                                   AND CLAIM_MVMT_TYPE_2 = '614218'
      --                                   AND EDW_TRAN_CHECK <> 'DED/REC'
      --                              THEN TRAN_AMT_USD
      --                              ELSE 0
      --                         END ) AS DECIMAL(20, 2)) AS CLM_ALAE_PD_USD ,
      --                  CAST(( CASE WHEN RI_ATTACHMENT_SEQUENCE = '508699'
      --                                   AND OUTSTANDING_PAYMENT = '508671'
      --                                   AND GGN_OUTSTANDING_TYPE = '508685'
      --                                   AND FGU_AMOUNT = '574614'
      --                                   AND CLAIM_MVMT_TYPE_2 = '614218'
      --                                   AND EDW_TRAN_CHECK <> 'DED/REC'
      --                              THEN MVMT_AMT
      --                              ELSE 0
      --                         END ) AS DECIMAL(20, 2)) AS CLM_ALAE_RES_FGU_ORIG ,
      --                  CAST(( CASE WHEN RI_ATTACHMENT_SEQUENCE = '508699'
      --                                   AND OUTSTANDING_PAYMENT = '508671'
      --                                   AND GGN_OUTSTANDING_TYPE = '508685'
      --                                   AND FGU_AMOUNT = '574614'
      --                                   AND CLAIM_MVMT_TYPE_2 = '69270416'
      --                                   AND EDW_TRAN_CHECK <> 'DED/REC'
      --                              THEN MVMT_AMT
      --                              ELSE 0
      --                         END ) AS DECIMAL(20, 2)) AS CLM_EXP_RES_FGU_ORIG ,
      --                  CAST(( CASE WHEN RI_ATTACHMENT_SEQUENCE = '508699'
      --                                   AND OUTSTANDING_PAYMENT = '508671'
      --                                   AND GGN_OUTSTANDING_TYPE = '508685'
      --                                   AND FGU_AMOUNT = '574614'
      --                                   AND CLAIM_MVMT_TYPE_2 = '69270416'
      --                                   AND EDW_TRAN_CHECK <> 'DED/REC'
      --                              THEN MVMT_AMT_USD
      --                              ELSE 0
      --                         END ) AS DECIMAL(20, 2)) AS CLM_EXP_RES_FGU_USD ,
      --                  CAST(( CASE WHEN RI_ATTACHMENT_SEQUENCE = '508699'
      --                                   AND OUTSTANDING_PAYMENT = '508671'
      --                                   AND GGN_OUTSTANDING_TYPE = '508685'
      --                                   AND FGU_AMOUNT = '508664'
      --                                   AND CLAIM_MVMT_TYPE_2 = '69270416'
      --                                   AND EDW_TRAN_CHECK <> 'DED/REC'
      --                              THEN MVMT_AMT
      --                              ELSE 0
      --                         END ) AS DECIMAL(20, 2)) AS CLM_EXP_RES_ORIG ,
      --                  CAST(( CASE WHEN RI_ATTACHMENT_SEQUENCE = '508692'
      --                                   AND OUTSTANDING_PAYMENT = '508671'
      --                                   AND GGN_OUTSTANDING_TYPE = '508685'
      --                                   AND FGU_AMOUNT = '508664'
      --                                   AND CLAIM_MVMT_TYPE_2 = '614230'
      --                                   AND EDW_TRAN_CHECK <> 'DED/REC'
      --                              THEN MVMT_AMT
      --                              ELSE 0
      --                         END ) AS DECIMAL(20, 2)) AS CLM_SUB_RES_RI_ORIG ,
      --                  CAST(( CASE WHEN RI_ATTACHMENT_SEQUENCE = '508692'
      --                                   AND OUTSTANDING_PAYMENT = '508671'
      --                                   AND GGN_OUTSTANDING_TYPE = '508685'
      --                                   AND FGU_AMOUNT = '508664'
      --                                   AND CLAIM_MVMT_TYPE_2 = '69053169'
      --                                   AND EDW_TRAN_CHECK <> 'DED/REC'
      --                              THEN MVMT_AMT
      --                              ELSE 0
      --                         END ) AS DECIMAL(20, 2)) AS CLM_LEG_RES_RI_ORIG ,
      --                  CAST(( CASE WHEN RI_ATTACHMENT_SEQUENCE = '508692'
      --                                   AND OUTSTANDING_PAYMENT = '508671'
      --                                   AND GGN_OUTSTANDING_TYPE = '508685'
      --                                   AND FGU_AMOUNT = '508664'
      --                                   AND CLAIM_MVMT_TYPE_2 = '69053169'
      --                                   AND EDW_TRAN_CHECK <> 'DED/REC'
      --                              THEN MVMT_AMT_USD
      --                              ELSE 0
      --                         END ) AS DECIMAL(20, 2)) AS CLM_LEG_RES_RI_USD ,
      --                  CAST(( CASE WHEN RI_ATTACHMENT_SEQUENCE = '508692'
      --                                   AND OUTSTANDING_PAYMENT = '508671'
      --                                   AND GGN_OUTSTANDING_TYPE = '508685'
      --                                   AND FGU_AMOUNT = '508664'
      --                                   AND CLAIM_MVMT_TYPE_2 = '69270416'
      --                                   AND EDW_TRAN_CHECK <> 'DED/REC'
      --                              THEN MVMT_AMT
      --                              ELSE 0
      --                         END ) AS DECIMAL(20, 2)) AS CLM_EXP_RES_RI_ORIG ,
      --                  CAST(( CASE WHEN RI_ATTACHMENT_SEQUENCE = '508692'
      --                                   AND OUTSTANDING_PAYMENT = '508671'
      --                                   AND GGN_OUTSTANDING_TYPE = '508685'
      --                                   AND FGU_AMOUNT = '508664'
      --                                   AND CLAIM_MVMT_TYPE_2 = '69270416'
      --                                   AND EDW_TRAN_CHECK <> 'DED/REC'
      --                              THEN MVMT_AMT_USD
      --                              ELSE 0
      --                         END ) AS DECIMAL(20, 2)) AS CLM_EXP_RES_RI_USD ,
      --                  CAST(( CASE WHEN RI_ATTACHMENT_SEQUENCE = '508699'
      --                                   AND OUTSTANDING_PAYMENT = '508671'
      --                                   AND GGN_OUTSTANDING_TYPE = '508685'
      --                                   AND FGU_AMOUNT = '508664'
      --                                   AND CLAIM_MVMT_TYPE_2 = '69270416'
      --                                   AND EDW_TRAN_CHECK <> 'DED/REC'
      --                              THEN MVMT_AMT_USD
      --                              ELSE 0
      --                         END ) AS DECIMAL(20, 2)) AS CLM_EXP_RES_USD ,
      --                  CAST(( CASE WHEN RI_ATTACHMENT_SEQUENCE = '508699'
      --                                   AND OUTSTANDING_PAYMENT = '508678'
      --                                   AND CLAIM_MVMT_TYPE_2 = '69053169'
      --                                   AND EDW_TRAN_CHECK <> 'DED/REC'
      --                              THEN MVMT_AMT
      --                              ELSE 0
      --                         END ) AS DECIMAL(20, 2)) AS CLM_LEG_PD_ORIG ,
      --                  CAST(( CASE WHEN RI_ATTACHMENT_SEQUENCE = '508692'
      --                                   AND OUTSTANDING_PAYMENT = '508678'
      --                                   AND CLAIM_MVMT_TYPE_2 = '69053169'
      --                                   AND EDW_TRAN_CHECK <> 'DED/REC'
      --                              THEN TRAN_AMT
      --                              ELSE 0
      --                         END ) AS DECIMAL(20, 2)) AS CLM_LEG_PD_RI_ORIG ,
      --                  CAST(( CASE WHEN RI_ATTACHMENT_SEQUENCE = '508699'
      --                                   AND OUTSTANDING_PAYMENT = '508671'
      --                                   AND GGN_OUTSTANDING_TYPE = '508685'
      --                                   AND FGU_AMOUNT = '508664'
      --                                   AND CLAIM_MVMT_TYPE_2 = '69053169'
      --                                   AND EDW_TRAN_CHECK <> 'DED/REC'
      --                              THEN MVMT_AMT_USD
      --                              ELSE 0
      --                         END ) AS DECIMAL(20, 2)) AS CLM_LEG_RES_USD ,
      --                  CAST(( CASE WHEN RI_ATTACHMENT_SEQUENCE = '508692'
      --                                   AND OUTSTANDING_PAYMENT = '508678'
      --                                   AND CLAIM_MVMT_TYPE_2 = '69053169'
      --                                   AND EDW_TRAN_CHECK <> 'DED/REC'
      --                              THEN TRAN_AMT_USD
      --                              ELSE 0
      --                         END ) AS DECIMAL(20, 2)) AS CLM_LEG_PD_RI_USD ,
      --                  CAST(( CASE WHEN RI_ATTACHMENT_SEQUENCE = '508699'
      --                                   AND OUTSTANDING_PAYMENT = '508678'
      --                                   AND CLAIM_MVMT_TYPE_2 = '69134134'
      --                                   AND EDW_TRAN_CHECK <> 'DED/REC'
      --                              THEN MVMT_AMT
      --                              ELSE 0
      --                         END ) AS DECIMAL(20, 2)) AS CLM_LIT_PD_ORIG ,
      --                  CAST(( CASE WHEN RI_ATTACHMENT_SEQUENCE = '508699'
      --                                   AND OUTSTANDING_PAYMENT = '508678'
      --                                   AND CLAIM_MVMT_TYPE_2 = '69053169'
      --                                   AND EDW_TRAN_CHECK <> 'DED/REC'
      --                              THEN MVMT_AMT_USD
      --                              ELSE 0
      --                         END ) AS DECIMAL(20, 2)) AS CLM_LEG_PD_USD ,
      --                  CAST(( CASE WHEN RI_ATTACHMENT_SEQUENCE = '508692'
      --                                   AND OUTSTANDING_PAYMENT = '508678'
      --                                   AND CLAIM_MVMT_TYPE_2 = '69134134'
      --                                   AND EDW_TRAN_CHECK <> 'DED/REC'
      --                              THEN TRAN_AMT
      --                              ELSE 0
      --                         END ) AS DECIMAL(20, 2)) AS CLM_LIT_PD_RI_ORIG ,
      --                  CAST(( CASE WHEN RI_ATTACHMENT_SEQUENCE = '508692'
      --                                   AND OUTSTANDING_PAYMENT = '508678'
      --                                   AND CLAIM_MVMT_TYPE_2 = '69134134'
      --                                   AND EDW_TRAN_CHECK <> 'DED/REC'
      --                              THEN TRAN_AMT_USD
      --                              ELSE 0
      --                         END ) AS DECIMAL(20, 2)) AS CLM_LIT_PD_RI_USD ,
      --                  CAST(( CASE WHEN RI_ATTACHMENT_SEQUENCE = '508699'
      --                                   AND OUTSTANDING_PAYMENT = '508678'
      --                                   AND CLAIM_MVMT_TYPE_2 = '69134134'
      --                                   AND EDW_TRAN_CHECK <> 'DED/REC'
      --                              THEN MVMT_AMT_USD
      --                              ELSE 0
      --                         END ) AS DECIMAL(20, 2)) AS CLM_LIT_PD_USD ,
      --                  CAST(( CASE WHEN RI_ATTACHMENT_SEQUENCE = '508699'
      --                                   AND OUTSTANDING_PAYMENT = '508671'
      --                                   AND GGN_OUTSTANDING_TYPE = '508685'
      --                                   AND FGU_AMOUNT = '574614'
      --                                   AND CLAIM_MVMT_TYPE_2 = '69134134'
      --                                   AND EDW_TRAN_CHECK <> 'DED/REC'
      --                              THEN MVMT_AMT
      --                              ELSE 0
      --                         END ) AS DECIMAL(20, 2)) AS CLM_LIT_RES_FGU_ORIG ,
      --                  CAST(( CASE WHEN RI_ATTACHMENT_SEQUENCE = '508699'
      --                                   AND OUTSTANDING_PAYMENT = '508671'
      --                                   AND GGN_OUTSTANDING_TYPE = '508685'
      --                                   AND FGU_AMOUNT = '574614'
      --                                   AND CLAIM_MVMT_TYPE_2 = '69134134'
      --                                   AND EDW_TRAN_CHECK <> 'DED/REC'
      --                              THEN MVMT_AMT_USD
      --                              ELSE 0
      --                         END ) AS DECIMAL(20, 2)) AS CLM_LIT_RES_FGU_USD ,
      --                  CAST(( CASE WHEN RI_ATTACHMENT_SEQUENCE = '508699'
      --                                   AND OUTSTANDING_PAYMENT = '508671'
      --                                   AND GGN_OUTSTANDING_TYPE = '508685'
      --                                   AND FGU_AMOUNT = '508664'
      --                                   AND CLAIM_MVMT_TYPE_2 = '69134134'
      --                                   AND EDW_TRAN_CHECK <> 'DED/REC'
      --                              THEN MVMT_AMT
      --                              ELSE 0
      --                         END ) AS DECIMAL(20, 2)) AS CLM_LIT_RES_ORIG ,
      --                  CAST(( CASE WHEN RI_ATTACHMENT_SEQUENCE = '508692'
      --                                   AND OUTSTANDING_PAYMENT = '508671'
      --                                   AND GGN_OUTSTANDING_TYPE = '508685'
      --                                   AND FGU_AMOUNT = '508664'
      --                                   AND CLAIM_MVMT_TYPE_2 = '69134134'
      --                                   AND EDW_TRAN_CHECK <> 'DED/REC'
      --                              THEN MVMT_AMT
      --                              ELSE 0
      --                         END ) AS DECIMAL(20, 2)) AS CLM_LIT_RES_RI_ORIG ,
      --                  CAST(( CASE WHEN RI_ATTACHMENT_SEQUENCE = '508692'
      --                                   AND OUTSTANDING_PAYMENT = '508678'
      --                                   AND CLAIM_MVMT_TYPE_2 = '614230'
      --                                   AND EDW_TRAN_CHECK <> 'DED/REC'
      --                              THEN TRAN_AMT
      --                              WHEN RI_ATTACHMENT_SEQUENCE = '508692'
      --                                   AND TRANSACTIONTYPE IN ('Indemnity Salvage (Recovery)','Medical Salvage (Recovery)')
      --                                   AND EDW_TRAN_CHECK <> 'DED/REC'
      --                              THEN TRAN_AMT
      --                              ELSE 0
      --                         END ) AS DECIMAL(20, 2)) AS CLM_SAL_PD_RI_ORIG ,
      --                  CAST(( CASE WHEN RI_ATTACHMENT_SEQUENCE = '508699'
      --                                   AND OUTSTANDING_PAYMENT = '508678'
      --                                   AND CLAIM_MVMT_TYPE_2 = '614230'
      --                              THEN TRAN_AMT_USD
      --                              WHEN RI_ATTACHMENT_SEQUENCE = '508699'
      --                                   AND TRANSACTIONTYPE IN ('Indemnity Salvage (Recovery)','Medical Salvage (Recovery)')
      --                                   AND EDW_TRAN_CHECK <> 'DED/REC'
      --                              THEN TRAN_AMT_USD
      --                              ELSE 0
      --                         END ) AS DECIMAL(20, 2)) AS CLM_SAL_PD_USD ,
      --                  CAST(0 AS DECIMAL(20, 2)) AS CLM_SAL_RES_FGU_ORIG ,
      --                  CAST(0 AS DECIMAL(20, 2)) AS CLM_SAL_RES_FGU_USD ,
      --                  CAST(0 AS DECIMAL(20, 2)) AS CLM_SAL_RES_RI_ORIG ,
      --                  CAST(0 AS DECIMAL(20, 2)) AS CLM_SAL_RES_RI_USD ,
      --                  CAST(MVMT_AMT_USD AS DECIMAL(20, 2)) AS MVMT_AMT_USD ,
      --                  CAST(( CASE WHEN RI_ATTACHMENT_SEQUENCE = '508692'
      --                                   AND OUTSTANDING_PAYMENT = '508671'
      --                                   AND GGN_OUTSTANDING_TYPE = '508685'
      --                                   AND FGU_AMOUNT = '508664'
      --                                   AND CLAIM_MVMT_TYPE_2 = '69134134'
      --                                   AND EDW_TRAN_CHECK <> 'DED/REC'
      --                              THEN MVMT_AMT_USD
      --                              ELSE 0
      --                         END ) AS DECIMAL(20, 2)) AS CLM_LIT_RES_RI_USD ,
      --                  CAST(( CASE WHEN RI_ATTACHMENT_SEQUENCE = '508699'
      --                                   AND OUTSTANDING_PAYMENT = '508671'
      --                                   AND GGN_OUTSTANDING_TYPE = '508685'
      --                                   AND FGU_AMOUNT = '508664'
      --                                   AND CLAIM_MVMT_TYPE_2 = '69134134'
      --                                   AND EDW_TRAN_CHECK <> 'DED/REC'
      --                              THEN MVMT_AMT_USD
      --                              ELSE 0
      --                         END ) AS DECIMAL(20, 2)) AS CLM_LIT_RES_USD ,
      --                  CAST(( CASE WHEN RI_ATTACHMENT_SEQUENCE = '508699'
      --                                   AND OUTSTANDING_PAYMENT = '508678'
      --                                   AND CLAIM_MVMT_TYPE_2 = '614230'
      --                              THEN TRAN_AMT_USD
      --                              WHEN RI_ATTACHMENT_SEQUENCE = '508699'
      --                                   AND TRANSACTIONTYPE IN (
      --                                   'Indemnity Subro/Salvage',
						--				 'Medical Subro/Salvage' ,
						--				 'Indemnity Subrogation (Recovery)',
						--				 'Medical Subrogation (Recovery)'
						--				 )
      --                                   AND EDW_TRAN_CHECK <> 'DED/REC'
      --                              THEN TRAN_AMT_USD
      --                              ELSE 0
      --                         END ) AS DECIMAL(20, 2)) AS CLM_SUB_PD_USD ,
      --                  CAST(( CASE WHEN RI_ATTACHMENT_SEQUENCE = '508699'
      --                                   AND OUTSTANDING_PAYMENT = '508671'
      --                                   AND GGN_OUTSTANDING_TYPE = '508685'
      --                                   AND FGU_AMOUNT = '574614'
      --                                   AND CLAIM_MVMT_TYPE_2 = '614230'
      --                                   AND EDW_TRAN_CHECK <> 'DED/REC'
      --                              THEN MVMT_AMT_USD
      --                              ELSE 0
      --                         END ) AS DECIMAL(20, 2)) AS CLM_SUB_RES_FGU_USD ,
      --                  CAST(( CASE WHEN RI_ATTACHMENT_SEQUENCE = '508699'
      --                                   AND OUTSTANDING_PAYMENT = '508671'
      --                                   AND GGN_OUTSTANDING_TYPE = '508685'
      --                                   AND FGU_AMOUNT = '508664'
      --                                   AND CLAIM_MVMT_TYPE_2 = '614222'
      --                                   AND EDW_TRAN_CHECK <> 'DED/REC'
      --                              THEN MVMT_AMT_USD
      --                              ELSE 0
      --                         END ) AS DECIMAL(20, 2)) AS CLM_DEF_RES_USD ,
      --                  CAST(( CASE WHEN RI_ATTACHMENT_SEQUENCE = '508699'
      --                                   AND OUTSTANDING_PAYMENT = '508671'
      --                                   AND GGN_OUTSTANDING_TYPE = '508685'
      --                                   AND FGU_AMOUNT = '574614'
      --                                   AND CLAIM_MVMT_TYPE_2 = '614218'
      --                                   AND EDW_TRAN_CHECK <> 'DED/REC'
      --                              THEN MVMT_AMT_USD
      --                              ELSE 0
      --                         END ) AS DECIMAL(20, 2)) AS CLM_ALAE_RES_FGU_USD ,
      --                  CAST(( CASE WHEN RI_ATTACHMENT_SEQUENCE = '508699'
      --                                   AND OUTSTANDING_PAYMENT = '508671'
      --                                   AND GGN_OUTSTANDING_TYPE = '508685'
      --                                   AND FGU_AMOUNT = '508664'
      --                                   AND CLAIM_MVMT_TYPE_2 = '614218'
      --                                   AND EDW_TRAN_CHECK <> 'DED/REC'
      --                              THEN MVMT_AMT
      --                              ELSE 0
      --                         END ) AS DECIMAL(20, 2)) AS CLM_ALAE_RES_ORIG ,
      --                  CAST(( CASE WHEN RI_ATTACHMENT_SEQUENCE = '508692'
      --                                   AND OUTSTANDING_PAYMENT = '508671'
      --                                   AND GGN_OUTSTANDING_TYPE = '508685'
      --                                   AND FGU_AMOUNT = '508664'
      --                                   AND CLAIM_MVMT_TYPE_2 = '614218'
      --                                   AND EDW_TRAN_CHECK <> 'DED/REC'
      --                              THEN MVMT_AMT * -1
      --                              ELSE 0
      --                         END ) AS DECIMAL(20, 2)) AS CLM_ALAE_RES_RI_ORIG ,
      --                  CAST(( CASE WHEN RI_ATTACHMENT_SEQUENCE = '508699'
      --                                   AND OUTSTANDING_PAYMENT = '508671'
      --                                   AND GGN_OUTSTANDING_TYPE = '508685'
      --                                   AND FGU_AMOUNT = '508664'
      --                                   AND CLAIM_MVMT_TYPE_2 = '614230'
      --                                   AND EDW_TRAN_CHECK <> 'DED/REC'
      --                              THEN MVMT_AMT
      --                              ELSE 0
      --                         END ) AS DECIMAL(20, 2)) AS CLM_SUB_RES_ORIG ,
      --                  CAST(0 AS DECIMAL(20, 2)) AS CLM_INC_TOT_GRS_ORIG ,
      --                  CAST(0 AS DECIMAL(20, 2)) AS CLM_INC_TOT_GRS_USD ,
      --                  CAST(( CASE WHEN RI_ATTACHMENT_SEQUENCE = '508692'
      --                                   AND OUTSTANDING_PAYMENT = '508671'
      --                                   AND GGN_OUTSTANDING_TYPE = '508685'
      --                                   AND FGU_AMOUNT = '508664'
      --                                   AND CLAIM_MVMT_TYPE_2 = '614218'
      --                                   AND EDW_TRAN_CHECK <> 'DED/REC'
      --                              THEN MVMT_AMT_USD * -1
      --                              ELSE 0
      --                         END ) AS DECIMAL(20, 2)) AS CLM_ALAE_RES_RI_USD ,
      --                  CAST(( CASE WHEN RI_ATTACHMENT_SEQUENCE = '508692'
      --                                   AND OUTSTANDING_PAYMENT = '508671'
      --                                   AND GGN_OUTSTANDING_TYPE = '508685'
      --                                   AND FGU_AMOUNT = '508664'
      --                                   AND CLAIM_MVMT_TYPE_2 = '614230'
      --                                   AND EDW_TRAN_CHECK <> 'DED/REC'
      --                              THEN MVMT_AMT_USD
      --                              ELSE 0
      --                         END ) AS DECIMAL(20, 2)) AS CLM_SUB_RES_RI_USD ,
      --                  CAST(( CASE WHEN RI_ATTACHMENT_SEQUENCE = '508699'
      --                                   AND OUTSTANDING_PAYMENT = '508671'
      --                                   AND GGN_OUTSTANDING_TYPE = '508685'
      --                                   AND FGU_AMOUNT = '508664'
      --                                   AND CLAIM_MVMT_TYPE_2 = '614218'
      --                                   AND EDW_TRAN_CHECK <> 'DED/REC'
      --                              THEN MVMT_AMT_USD
      --                              ELSE 0
      --                         END ) AS DECIMAL(20, 2)) AS CLM_ALAE_RES_USD ,
      --                  CAST(( CASE WHEN RI_ATTACHMENT_SEQUENCE = '508699'
      --                                   AND OUTSTANDING_PAYMENT = '508671'
      --                                   AND GGN_OUTSTANDING_TYPE = '508685'
      --                                   AND FGU_AMOUNT = '508664'
      --                                   AND CLAIM_MVMT_TYPE_2 = '614230'
      --                                   AND EDW_TRAN_CHECK <> 'DED/REC'
      --                              THEN MVMT_AMT_USD
      --                              ELSE 0
      --                         END ) AS DECIMAL(20, 2)) AS CLM_SUB_RES_USD ,
      --                  CAST(( CASE WHEN RI_ATTACHMENT_SEQUENCE = '508699'
      --                                   AND OUTSTANDING_PAYMENT = '508678'
      --                                   AND CLAIM_MVMT_TYPE_2 = '614222'
      --                                   AND EDW_TRAN_CHECK <> 'DED/REC'
      --                              THEN MVMT_AMT
      --                              ELSE 0
      --                         END ) AS DECIMAL(20, 2)) AS CLM_DEF_PD_ORIG ,
      --                  CAST(MVMT_AMT AS DECIMAL(20, 2)) AS MVMT_AMT ,
      --                  CAST(( CASE WHEN RI_ATTACHMENT_SEQUENCE = '508692'
      --                                   AND OUTSTANDING_PAYMENT = '508678'
      --                                   AND CLAIM_MVMT_TYPE_2 = '614222'
      --                                   AND EDW_TRAN_CHECK <> 'DED/REC'
      --                              THEN TRAN_AMT
      --                              ELSE 0
      --                         END ) AS DECIMAL(20, 2)) AS CLM_DEF_PD_RI_ORIG ,
      --                  CAST(( CASE WHEN RI_ATTACHMENT_SEQUENCE = '508692'
      --                                   AND OUTSTANDING_PAYMENT = '508678'
      --                                   AND CLAIM_MVMT_TYPE_2 = '614222'
      --                                   AND EDW_TRAN_CHECK <> 'DED/REC'
      --                              THEN TRAN_AMT_USD
      --                              ELSE 0
      --                         END ) AS DECIMAL(20, 2)) AS CLM_DEF_PD_RI_USD ,
      --                  CAST(( CASE WHEN RI_ATTACHMENT_SEQUENCE = '508699'
      --                                   AND OUTSTANDING_PAYMENT = '508678'
      --                                   AND CLAIM_MVMT_TYPE_2 = '614222'
      --                                   AND EDW_TRAN_CHECK <> 'DED/REC'
      --                              THEN MVMT_AMT_USD
      --                              ELSE 0
      --                         END ) AS DECIMAL(20, 2)) AS CLM_DEF_PD_USD ,
      --                  CAST(( CASE WHEN RI_ATTACHMENT_SEQUENCE = '508699'
      --                                   AND OUTSTANDING_PAYMENT = '508671'
      --                                   AND GGN_OUTSTANDING_TYPE = '508685'
      --                                   AND FGU_AMOUNT = '574614'
      --                                   AND CLAIM_MVMT_TYPE_2 = '614222'
      --                                   AND EDW_TRAN_CHECK <> 'DED/REC'
      --                              THEN MVMT_AMT
      --                              ELSE 0
      --                         END ) AS DECIMAL(20, 2)) AS CLM_DEF_RES_FGU_ORIG ,
      --                  CAST(( CASE WHEN RI_ATTACHMENT_SEQUENCE = '508699'
      --                                   AND OUTSTANDING_PAYMENT = '508671'
      --                                   AND GGN_OUTSTANDING_TYPE = '508685'
      --                                   AND FGU_AMOUNT = '574614'
      --                                   AND CLAIM_MVMT_TYPE_2 = '614222'
      --                                   AND EDW_TRAN_CHECK <> 'DED/REC'
      --                              THEN MVMT_AMT_USD
      --                              ELSE 0
      --                         END ) AS DECIMAL(20, 2)) AS CLM_DEF_RES_FGU_USD ,
      --                  CAST(( CASE WHEN RI_ATTACHMENT_SEQUENCE = '508699'
      --                                   AND OUTSTANDING_PAYMENT = '508671'
      --                                   AND GGN_OUTSTANDING_TYPE = '508685'
      --                                   AND FGU_AMOUNT = '508664'
      --                                   AND CLAIM_MVMT_TYPE_2 = '614222'
      --                                   AND EDW_TRAN_CHECK <> 'DED/REC'
      --                              THEN MVMT_AMT
      --                              ELSE 0
      --                         END ) AS DECIMAL(20, 2)) AS CLM_DEF_RES_ORIG ,
      --                  CAST(( CASE WHEN RI_ATTACHMENT_SEQUENCE = '508699'
      --                                   AND OUTSTANDING_PAYMENT = '508671'
      --                                   AND GGN_OUTSTANDING_TYPE = '508685'
      --                                   AND FGU_AMOUNT = '574614'
      --                                   AND CLAIM_MVMT_TYPE_2 = '614230'
      --                                   AND EDW_TRAN_CHECK <> 'DED/REC'
      --                              THEN MVMT_AMT
      --                              ELSE 0
      --                         END ) AS DECIMAL(20, 2)) AS CLM_SUB_RES_FGU_ORIG ,
      --                  CAST(( CASE WHEN RI_ATTACHMENT_SEQUENCE = '508692'
      --                                   AND OUTSTANDING_PAYMENT = '508671'
      --                                   AND GGN_OUTSTANDING_TYPE = '508685'
      --                                   AND FGU_AMOUNT = '508664'
      --                                   AND CLAIM_MVMT_TYPE_2 = '614222'
      --                                   AND EDW_TRAN_CHECK <> 'DED/REC'
      --                              THEN MVMT_AMT
      --                              ELSE 0
      --                         END ) AS DECIMAL(20, 2)) AS CLM_DEF_RES_RI_ORIG ,
      --                  CAST(( CASE WHEN RI_ATTACHMENT_SEQUENCE = '508692'
      --                                   AND OUTSTANDING_PAYMENT = '508671'
      --                                   AND GGN_OUTSTANDING_TYPE = '508685'
      --                                   AND FGU_AMOUNT = '508664'
      --                                   AND CLAIM_MVMT_TYPE_2 = '614222'
      --                                   AND EDW_TRAN_CHECK <> 'DED/REC'
      --                              THEN MVMT_AMT_USD
      --                              ELSE 0
      --                         END ) AS DECIMAL(20, 2)) AS CLM_DEF_RES_RI_USD ,
      --                  CAST(TRAN_AMT AS DECIMAL(20, 2)) AS TRN_AMT ,
      --                  CAST(( CASE WHEN RI_ATTACHMENT_SEQUENCE = '508699'
      --                                   AND OUTSTANDING_PAYMENT = '508671'
      --                                   AND GGN_OUTSTANDING_TYPE = '508685'
      --                                   AND FGU_AMOUNT = '508664'
      --                                   AND OS_STATUS NOT IN ( '4500534',
      --                                                        '4500538' )
      --                                   AND EDW_TRAN_CHECK <> 'DED/REC'
      --                              THEN MVMT_AMT_USD
      --                              ELSE 0
      --                         END ) AS DECIMAL(20, 2)) AS CLM_RES_USD ,
      --                  CAST(TRAN_AMT_USD AS DECIMAL(20, 2)) AS TRAN_AMT_USD ,
      --                  CAST(( CASE WHEN RI_ATTACHMENT_SEQUENCE = '508692'
      --                                   AND OUTSTANDING_PAYMENT = '508678'
      --                                   AND CLAIM_MVMT_TYPE_2 = '614230'
      --                                   AND EDW_TRAN_CHECK <> 'DED/REC'
      --                              THEN TRAN_AMT_USD
      --                              WHEN RI_ATTACHMENT_SEQUENCE = '508692'
      --                                   AND TRANSACTIONTYPE IN ('Indemnity Salvage (Recovery)','Medical Salvage (Recovery)')
      --                              THEN TRAN_AMT_USD
      --                              ELSE 0
      --                         END ) AS DECIMAL(20, 2)) AS CLM_SAL_PD_RI_USD ,

      --                  CAST(0 AS DECIMAL(20, 2)) AS CLM_SAL_RES_ORIG ,
      --                  CAST(( CASE WHEN RI_ATTACHMENT_SEQUENCE = '508699'
      --                                   AND OUTSTANDING_PAYMENT = '508678'
      --                                   AND CLAIM_MVMT_TYPE_2 = '614218'
      --                                   AND EDW_TRAN_CHECK <> 'DED/REC'
      --                              THEN TRAN_AMT
      --                              ELSE 0
      --                         END ) AS DECIMAL(20, 2)) AS CLM_ALAE_PD_ORIG ,
      --                  CAST(( CASE WHEN RI_ATTACHMENT_SEQUENCE = '508692'
      --                                   AND OUTSTANDING_PAYMENT = '508678'
      --                                   AND CLAIM_MVMT_TYPE_2 = '614218'
      --                                   AND EDW_TRAN_CHECK <> 'DED/REC'
      --                              THEN TRAN_AMT * -1
      --                              ELSE 0
      --                         END ) AS DECIMAL(20, 2)) AS CLM_ALAE_PD_RI_ORIG ,
      --                  CAST(( CASE WHEN TRANSACTION_NOTE = 'Deductible - Defense'
      --                                   AND RI_ATTACHMENT_SEQUENCE = '508699'
      --                                   AND OUTSTANDING_PAYMENT = '508678'
      --                                   AND REC_PAY_FLAG = 'PAID'
      --                              THEN TRAN_AMT_USD
      --                              ELSE 0
      --                         END ) AS DECIMAL(20, 2)) AS DEF_DED_PD ,
      --                  CAST(( CASE WHEN TRANSACTION_NOTE IN ('Deductible - Indemnity', 'Deductible - Medical')
      --                                   AND RI_ATTACHMENT_SEQUENCE = '508699'
      --                                   AND OUTSTANDING_PAYMENT = '508678'
      --                                   AND REC_PAY_FLAG = 'PAID'
      --                              THEN TRAN_AMT_USD
      --                              ELSE 0
      --                         END ) AS DECIMAL(20, 2)) AS IND_DED_PD ,
      --                  CAST(( CASE WHEN TRANSACTION_NOTE = 'Deductible - Defense'
      --                                   AND RI_ATTACHMENT_SEQUENCE = '508699'
      --                                   AND OUTSTANDING_PAYMENT = '508671'
      --                              THEN TRAN_AMT_USD
      --                              ELSE 0
      --                         END ) AS DECIMAL(20, 2)) AS DEF_DED_RES ,
      --                  CAST(( CASE WHEN TRANSACTION_NOTE IN ('Deductible - Indemnity', 'Deductible - Medical')
      --                                   AND RI_ATTACHMENT_SEQUENCE = '508699'
      --                                   AND OUTSTANDING_PAYMENT = '508671'
      --                              THEN TRAN_AMT_USD
      --                              ELSE 0
      --                         END ) AS DECIMAL(20, 2)) AS IND_DED_RES ,
      --                  CAST(( CASE WHEN TRANSACTIONTYPE IN ('Indemnity Deductible Recovery','Deductible - Indemnity Salvage (Recovery)','Deductible - Indemnity Subrogation (Recovery)','Medical Deductible Recovery')
      --                                   AND REC_PAY_FLAG = 'RECOVERED'
      --                              THEN TRAN_AMT_USD
      --                              ELSE 0
      --                         END ) AS DECIMAL(20, 2)) AS IND_DED_RECOVERED ,
      --                  CAST(( CASE WHEN TRANSACTIONTYPE in ('Defense Deductible Recovery','Deductible - Defense Salvage (Recovery)','Deductible - Defense Subrogation (Recovery)')
      --                              THEN TRAN_AMT_USD
      --                              ELSE 0
      --                         END ) AS DECIMAL(20, 2)) AS DEF_DED_RECOVERED ,
      --                  CAST(( CASE WHEN TRANSACTIONTYPE = 'LAE Recovery'
      --                              THEN TRAN_AMT_USD
      --                              ELSE 0
      --                         END ) AS DECIMAL(20, 2)) AS LAE_RECOVERED ,
      --                  CAST(( CASE WHEN TRANSACTIONTYPE = 'Other Indemnity Recovery'
      --                              THEN TRAN_AMT_USD
      --                              ELSE 0
      --                         END ) AS DECIMAL(20, 2)) AS IND_OTHER_RECOVERED ,
      --                  CAST(TRANSACTION_INS_CD AS VARCHAR(50)) AS TRANSACTION_INS_CD ,
      --                  CAST(FINPRODGRP AS VARCHAR(50)) AS FINPRODGROUP ,
      --                  RESERVEGROUP ,
      --                  COVERAGE ,
      --                  CAST(INVOICE_NUMBER AS VARCHAR(35)) AS INVOICE_NUMBER ,
      --                  CAST(MEDICAL_1099 AS VARCHAR(2)) AS MEDICAL_1099 ,
      --                  CAST(ATTORNEY_1099 AS VARCHAR(2)) AS ATTORNEY_1099 ,
      --                  CAST(CLAIMANT_OTHER_INCOME_1099 AS VARCHAR(2)) AS CLAIMANT_OTHER_INCOME_1099 ,
      --                  CAST(PAYMENTMETHOD AS VARCHAR(25)) AS PAYMENTMETHOD ,
      --                  CAST(PARTICIPANT AS VARCHAR(50)) AS PART_OID,
						--CAST(( CASE WHEN TRANSACTION_NOTE = 'Deductible - Defense'
      --                                   AND RI_ATTACHMENT_SEQUENCE = '508699'
      --                                   AND OUTSTANDING_PAYMENT = '508678'
      --                                   AND REC_PAY_FLAG = 'PAID'
      --                              THEN TRAN_AMT
      --                              ELSE 0
      --                         END ) AS DECIMAL(20, 2)) AS DEF_DED_PD_ORIG ,
      --                  CAST(( CASE WHEN TRANSACTION_NOTE IN ('Deductible - Indemnity', 'Deductible - Medical')
      --                                   AND RI_ATTACHMENT_SEQUENCE = '508699'
      --                                   AND OUTSTANDING_PAYMENT = '508678'
      --                                   AND REC_PAY_FLAG = 'PAID'
      --                              THEN TRAN_AMT
      --                              ELSE 0
      --                         END ) AS DECIMAL(20, 2)) AS IND_DED_PD_ORIG ,
      --                  CAST(( CASE WHEN TRANSACTION_NOTE = 'Deductible - Defense'
      --                                   AND RI_ATTACHMENT_SEQUENCE = '508699'
      --                                   AND OUTSTANDING_PAYMENT = '508671'
      --                              THEN TRAN_AMT
      --                              ELSE 0
      --                         END ) AS DECIMAL(20, 2)) AS DEF_DED_RES_ORIG ,
      --                  CAST(( CASE WHEN TRANSACTION_NOTE IN ('Deductible - Indemnity', 'Deductible - Medical')
      --                                   AND RI_ATTACHMENT_SEQUENCE = '508699'
      --                                   AND OUTSTANDING_PAYMENT = '508671'
      --                              THEN TRAN_AMT
      --                              ELSE 0
      --                         END ) AS DECIMAL(20, 2)) AS IND_DED_RES_ORIG ,
      --                  CAST(( CASE WHEN TRANSACTIONTYPE IN('Indemnity Deductible Recovery','Deductible - Indemnity Salvage (Recovery)','Deductible - Indemnity Subrogation (Recovery)','Medical Deductible Recovery')
      --                                   AND REC_PAY_FLAG = 'RECOVERED'
      --                              THEN TRAN_AMT
      --                              ELSE 0
      --                         END ) AS DECIMAL(20, 2)) AS IND_DED_RECOVERED_ORIG ,
      --                  CAST(( CASE WHEN TRANSACTIONTYPE in ('Defense Deductible Recovery','Deductible - Defense Salvage (Recovery)','Deductible - Defense Subrogation (Recovery)')
      --                              THEN TRAN_AMT
      --                              ELSE 0
      --                         END ) AS DECIMAL(20, 2)) AS DEF_DED_RECOVERED_ORIG ,
      --                  CAST(( CASE WHEN TRANSACTIONTYPE = 'LAE Recovery'
      --                              THEN TRAN_AMT
      --                              ELSE 0
      --                         END ) AS DECIMAL(20, 2)) AS LAE_RECOVERED_ORIG ,
      --                  CAST(( CASE WHEN TRANSACTIONTYPE = 'Other Indemnity Recovery'
      --                              THEN TRAN_AMT
      --                              ELSE 0
      --                         END ) AS DECIMAL(20, 2)) AS IND_OTHER_RECOVERED_ORIG ,
						--TRANSACTIONTYPE as DRG_TRANSACTIONTYPE ,
      --                  CAST(PAYMENTDELIVERYTYPE AS VARCHAR(30)) AS PAYMENTDELIVERYTYPE,
      --                  mtap.K1PERIOD_OF_TIME AS accounting_period_date,
      --                  3 AS source_key, -- dragon
						--PAYMENT_COMMENT,
						--ROUTING_NUMBER,
						--ACCOUNT_NUMBER,
						--STANDARD_ENTRY_CLASS_CODE,
						--CASE WHEN TRANSACTION_NOTE IN ('Medical', 'Deductible - Medical')
						--OR	TRANSACTIONTYPE IN ('Medical Subro/Salvage', 'Medical Deductible Recovery','Medical Subrogation (Recovery)','Medical Salvage (Recovery)') THEN 'Y' ELSE 'N' END AS Medical_Transaction
      --          FROM    EDW_STAGING.dbo.TDS_CLAIM_DRW K0
      --          JOIN EDW_PREPROD..MAP_TIME mtap ON K0.REPORTING_DAY = mtap.BE_ID
      --          WHERE mtap.K1PERIOD_OF_TIME >= @vdt_partition_date

		/*Gather info for etl_controller*/
			
        SET @vn_rows_processed = ROWCOUNT_BIG()
        SET @vn_last_processed_event_id = SCOPE_IDENTITY()
        SET @vdt_process_end_datetime = CURRENT_TIMESTAMP
        SELECT  @vn_max_event_id = ISNULL(@vn_last_processed_event_id,
                                          @vn_max_event_id)
                                         
        SELECT  @vdt_data_datetime = ( SELECT   sql_date
                                       FROM     etl.dbo.DAY
                                       WHERE    today = 1
                                     )    

		/*Update etl_controller:*/
                       
        EXEC etl.dbo.update_etl_controller @ps_process_name = @vs_process_name,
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

        SET @vs_user_message = 'Error: Loading RS_DIRECT_CLAIM_IN between '
            + CAST(@vn_last_processed_event_id + 1 AS VARCHAR) + ' and '
            + CAST(@vn_max_event_id AS VARCHAR) + '.'

		/*Update etl_controller:*/

        EXEC etl.dbo.update_etl_controller @ps_process_name = @vs_process_name,
            @pn_rows_processed = @vn_rows_processed,
            @pdt_process_start_datetime = @vdt_process_start_datetime,
            @pdt_data_datetime = @vdt_data_datetime,
            @pdt_process_end_datetime = @vdt_process_end_datetime,
            @pn_error_number = @vn_error, @ps_comment = @vs_user_message,
            @pn_max_processed_event_id = @vn_max_event_id
            
		/*Log error in error_log table */

        EXEC etl.dbo.insert_error_log @process_name = @vs_process_name,
            @object_name = @vs_object_name, @user_message = @vs_user_message,
            @status = 0, @remedy = 'Contact EDW team'

		/*Raise error to SQL Agent*/

        SET @vs_user_message = ERROR_MESSAGE();
        SET @vn_error_severity = ERROR_SEVERITY();
        SET @vn_error_state = ERROR_STATE();

        RAISERROR ( @vs_user_message, @vn_error_severity, @vn_error_state )

    END CATCH	

