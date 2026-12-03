-- Database: EDW_PREPROD
-- Schema: dbo
-- Procedure: usp_load_rs_direct_underwriting_darwin


CREATE PROCEDURE dbo.usp_load_rs_direct_underwriting_darwin
AS /*****************************************************************************
	**		Name:	 EDW_PREPROD.[dbo].[usp_load_rs_direct_underwriting_darwin]
	**		Desc:	Final load into rs_direct_underwriting 
	**		Tables:  
	**			dbo.tablename
	**	 			describe why tables is used
	**
	**		Date:		Author:				Description:
	**		----------	------------		---------------------------------------
	**		09/06/2012	Neil Reilly			Initial verstion
	**		01/30/2013	Tom Pickrell		Performance tune
	**		03/25/2015	Edwin Ignaci		Added new column -Policy_Product_ID 
	**		08/12/2015	Edwin Ignaci		Modified column REINSDESIGNATIONCODE1, REINSDESIGNATIONCODE2 sourced from EDW_PREPROD.dbo.TDS_DIRECT_UNDERWRITING_DRW table
	**										and removed table joins  SRC_DRW_DB.dbo.V_EDW_TRANSACTIONS_FULL_WITH_CDC & EDW_PREPROD.dbo.ATT_PLCY_DRW
	**		09/24/2015	Tom Pickrell		Add code for PATIENTCOMPAMT and HANDLINGFEEAMT
	**		09/30/2015	Edwin Ignaci		Add code for AWW policyadminfeesamt
	**		10Aug2017	Carlos Goncalves	New Columns in RS_DIRECT_UNDERWRITING_IN
	**		07/15/2019	CDA			Add POLICY_ACCOUNT_ZIP
	**		07/24/2019  CDA				Add PREM_W_TRIA_ORIG, PREM_W_TRIA_USD
	**		01/24/2025  Vl.Savchuk			Get rid of _IN tables
	************************************************************************************************************************************************************/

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

  --          DECLARE @vdt_partition_date DATETIME
  --          SELECT  @vdt_partition_date = current_partition_date
  --          FROM    partition_manager
  --          WHERE   table_name = 'ALL'

  --          DELETE  FROM EDW_PREPROD.WHSUSR.RS_DIRECT_UNDERWRITING_IN
  --          WHERE   source_key in (3,12) AND isnull(is_procede,0) = 0
					
		---- Seed the IN table with the existing Dragon/Vault source data
		--	INSERT INTO EDW_PREPROD.whsusr.RS_DIRECT_UNDERWRITING_IN 
		--	SELECT * FROM EDW_PREPROD.whsusr.RS_DIRECT_UNDERWRITING 
		--	WHERE source_key in (3,12) 
		--	AND isnull(is_procede,0) = 0
		--	AND accounting_period_date>=@vdt_partition_date;

			--INSERT INTO EDW_PREPROD.WHSUSR.RS_DIRECT_UNDERWRITING_IN
			--		   (
			--	DIRECT_MSTR_PLCY_OID,
			--	CEDED_MSTR_PLCY_OID,
			--	ACCOUNTED_FROM_DAY__OID,
			--	ACCOUNTED_TO_DAY__OID,
			--	ACCOUNTING_DAY__OID,
			--	ACCOUNTING_PERIOD_MONTH__,
			--	ACC_SEQ_OID,
			--	ENTRY_DATE_DAY__OID,
			--	GROSS_RI_OID,
			--	JRNL_OID,
			--	ORIG_ORIG_CURR_OID,
			--	PART_OID,
			--	PAYEE_OID,
			--	PREM_FLG_OID,
			--	REPORTING_DAY__OID,
			--	REV_CD_OID,
			--	TRANSACTION_DATE_DAY__OID,
			--	TXN_TYPE_OID,
			--	ORIGN_BRKR_OID,
			--	CLM_SECT_OID,
			--	TXN_BRCH_OID,
			--	TRANSACTION_ASSURED_OID,
			--	TRANSACTION_BROKER_OID,
			--	TRANSACTION_INSURER_OID,
			--	NARRATIVE_OID,
			--	ALLOC_STATUS_OID,
			--	SETTLEMENT_ORIG_CURR_OID,
			--	TRANSACTION_LOB_OID,
			--	TRANSACTION_ASLOB_OID,
			--	PREALLOCATION_GROUP_OID,
			--	ADJ_ACCT_PERIOD_MONTH__OI,
			--	TRANSACTION_DATE,
			--	TRANSACTION_REFERENCE,
			--	AUDIT_NBR,
			--	TOTAL_EARNINGS_DAYS,
			--	EARNINGS_START_DATE,
			--	EARNINGS_END_DATE,
			--	STATSHEADERSEQ,
			--	StatsSecSeq,
			--	StatsAmtSeq,
			--	StatsLedgerSeq,
			--	StatsPostingSeq,
			--	TRANS_DESC,
			--	TRANS_REF1,
			--	TRANS_REF2,
			--	SETTL_DUE_DT,
			--	TRANSACTIONICPFLAG,
			--	TRANSACTIONICP,
			--	MISC_EXP,
			--	MISC_EXP_USD,
			--	DIRECT_TAX,
			--	CLSD_AMT_ORIG,
			--	WRITE_OFF_AMT_ORIG,
			--	WRITEOFFAMTSETT,
			--	WRITE_OFF_AMT_USD,
			--	CLSD_AMT_USD,
			--	SETTLE_EXC_DIFF_USD,
			--	TOT_ALLOC_AMT_ORIG,
			--	TOT_ALLOC_AMT_USD,
			--	TOT_UNALLOCATED_ORIG_CALC,
			--	TOT_UNALLOCATED_USD_CALC,
			--	DIRECT_TAX_USD,
			--	CEDING_FUNDS_WH,
			--	CEDING_FUNDS_WH_USD,
			--	CEDING_RNDNG_ERR,
			--	ACQUISITIONCOST,
			--	ACQUISITION_COST_USD,
			--	AWAC_RI_OVERRIDE,
			--	AWAC_RI_OVERRIDE_USD,
			--	BROKERAGEUSD,
			--	CEDED_ACQUISITION_COST,
			--	CEDED_ACQUISITION_COST_US,
			--	CEDED_AWAC_RI_OVERRIDE,
			--	CEDED_AWAC_RI_OVERRRIDE_U,
			--	CEDED_BROKERAGE,
			--	CEDED_BROKERAGE_USD,
			--	CEDED_COMMISSION,
			--	CEDED_COMMISSION_USD,
			--	AUTH_CLM_PD,
			--	AUTH_CLM_PD_RI,
			--	AUTH_CLM_PD_RIUSD,
			--	AUTH_CLM_PD_USD,
			--	CEDING_COMMISSION,
			--	CEDING_COMMISSION_USD,
			--	CEDED_INSURANCE_TAX,
			--	CEDED_INSURANCE_TAX__USD_,
			--	PREMIUM_TAX,
			--	PREMIUM_TAX_USD,
			--	RNDNG_ERR,
			--	RNDNG_ERR_USD,
			--	CEDED_FEE_INCOME,
			--	CEDED_FEE_INCOME_USD,
			--	CEDED_FET_DED,
			--	CEDED_FET_DED_USD,
			--	CEDED_MISC_EXP,
			--	CEDED_MISC_EXP_USD,
			--	CEDED_PREM_TAX_AS_DED,
			--	CEDED_PREM_TAX_DED_USD,
			--	TOT_UNALLOCATED_ORIG,
			--	TOT_UNALLOCATED_USD,
			--	BROKERAGE,
			--	CEDING_RNDNG_ERR_USD,
			--	CEDEDPREMIUM,
			--	CEDEDPREMIUMUSD,
			--	COMMISION,
			--	COMMISSIONUSD,
			--	FINANCIALS_EXCHANGE_RATE,
			--	INSURANCE_PREMIUM_TAX,
			--	INSURANCE_PREMIUM_TAX_USD,
			--	INSURANCE_TAX,
			--	INS_TX_ADD_ORIG,
			--	INS_TX_ADD_USD,
			--	INS_TX_DED_ORIG,
			--	INS_TX_DED_USD,
			--	INSURANCE_TAX_USD,
			--	LAE,
			--	LAE_USD,
			--	NETPREMIUM,
			--	NETPREMIUMUSD,
			--	PREMIUM,
			--	PREMIUMUSD,
			--	SHARE_OF_WHOLE_PCT,
			--	TRANSACTION_AMOUNT,
			--	TRANSACTION_AMOUNT__USD_,
			--	CEDED_TAX_USD,
			--	CEDED_INS_TAX_ADD_ORIG,
			--	CEDED_INS_TAX_ADD_USD,
			--	CEDED_INS_TAX_DEDUCT_ORIG,
			--	CEDED_INS_TAX_DEDUCT_USD,
			--	CEDED_TAX,
			--	FEE_INCOME,
			--	FEE_INCOME_USD,
			--	FET_DEDUTION,
			--	CEDEDNETPREMIUM,
			--	CEDEDNETPREMIUMUSD,
			--	FET_DEDUTION_USD,
			--	FUNDS_WH,
			--	FUNDS_WH_USD,
			--	CEDED_LAE,
			--	CEDED_LAE_USD,
			--	CEDED_PREMIUM_PERCENTAGE,
			--	FINPRODGROUP,
			--	RESERVEGROUP,
			--	TXN_PROD_DEPT_CD,
			--	TXN_PROD_DEPT_NM,
			--	DARWIN_TRX_ID,
			--	COVERAGE,
			--	UND_COMM_RATE,
			--	REINSDESIGNATIONCODE1,
			--	REINSDESIGNATIONCODE2,
			--	BUSINESSTYPECODE,
			--	POLICY_TRX_REASON,
			--	POLICY_TRX_COMMENTS,
			--	POLICY_TRX_PROCESSOR,
			--	accounting_period_date,
			--	source_key,
			--	is_procede,
			--	POLICY_PRODUCT_ID,
			--	AORTA_TRX_ID,
			--	POLICY_ACCOUNT_ZIP,
			--	PREM_W_TRIA_ORIG,
			--	PREM_W_TRIA_USD

			--)
			     
			--SELECT
			--		[DIRECT_MSTR_PLCY_OID]		= DIRECT_MASTER_POLICY,
			--		[CEDED_MSTR_PLCY_OID]		= '9033237',
			--		[ACCOUNTED_FROM_DAY__OID]	= ACCOUNTED_FROM_DAY,
			--		[ACCOUNTED_TO_DAY__OID]		= ACCOUNTED_TO_DAY,
			--		[ACCOUNTING_DAY__OID]		= ACCOUNTING_DAY,
			--		[ACCOUNTING_PERIOD_MONTH__]	= ACCOUNTING_PERIOD_MONTH,
			--		[ACC_SEQ_OID]				= ACCUMULATION_SEQUENCE,
			--		[ENTRY_DATE_DAY__OID]		= ENTRY_DATE_DAY,
			--		[GROSS_RI_OID]				= GROSS_RI,
			--		[JRNL_OID]					= JOURNAL_TYPE,
			--		[ORIG_ORIG_CURR_OID]		= ORIG_ORIGINAL_CURRENCY,
			--		[PART_OID]					= PARTICIPANT,
			--		[PAYEE_OID]					= PAYEE,
			--		[PREM_FLG_OID]				= PREMIUM_FLAG,
			--		[REPORTING_DAY__OID]		= REPORTING_DAY,
			--		[REV_CD_OID]				= REVENUE_CODE,
			--		[TRANSACTION_DATE_DAY__OID]	= TRANSACTION_DATE_DAY,
			--		[TXN_TYPE_OID]				= TRANSACTION_TYPE,
			--		[ORIGN_BRKR_OID]			= ORIGINAL_BROKER,
			--		[CLM_SECT_OID]				= CLAIM_SECTION,
			--		[TXN_BRCH_OID]				= TRANSACTION_BRANCH,
			--		[TRANSACTION_ASSURED_OID]	= TRANSACTION_ASSURED,
			--		[TRANSACTION_BROKER_OID]	= TRANSACTION_BROKER,
			--		[TRANSACTION_INSURER_OID]	= TRANSACTION_INSURER,
			--		[NARRATIVE_OID]				= NARRATIVE,
			--		[ALLOC_STATUS_OID]			= ALLOCATION_STATUS,
			--		[SETTLEMENT_ORIG_CURR_OID]	= WOFF_SETTL_CURR,
			--		[TRANSACTION_LOB_OID]		= TRANSACTION_LOB,
			--		[TRANSACTION_ASLOB_OID]		= TRANSACTION_ASLOB,
			--		[PREALLOCATION_GROUP_OID]	= PREALLOCATION_GROUP,
			--		[ADJ_ACCT_PERIOD_MONTH__OI]	= ADJ_ACCT_PERIOD_MONTH,
			--		[TRANSACTION_DATE]			= TRANSACTION_DATE,
			--		[TRANSACTION_REFERENCE]		= TRANSACTION_REF,
			--		[AUDIT_NBR]					= AUDIT_NBR,
			--		[TOTAL_EARNINGS_DAYS]		= TOTAL_EARNINGS_DAYS,
			--		[EARNINGS_START_DATE]		= EARNINGS_START_DATE,
			--		[EARNINGS_END_DATE]			= EARNINGS_END_DATE,
			--		[STATSHEADERSEQ]			= STATSHEADERSEQ,
			--		[StatsSecSeq]				= StatsSecSeq,
			--		[StatsAmtSeq]				= StatsAmtSeq,
			--		[StatsLedgerSeq]			= StatsLedgerSeq,
			--		[StatsPostingSeq]			= StatsPostingSeq,
			--		[TRANS_DESC]				= TRANS_DESC,
			--		[TRANS_REF1]				= TRANS_REF1,
			--		[TRANS_REF2]				= TRANS_REF2,
			--		[SETTL_DUE_DT]				= SETTL_DUE_DT,
			--		[TRANSACTIONICPFLAG]		= TRANSACTIONICPFLAG,
			--		[TRANSACTIONICP]			= TRANSACTIONICP,
			--		[MISC_EXP]					= 0,
			--		[MISC_EXP_USD]				= 0,
			--		[DIRECT_TAX]				= case When rev.REV_CD_CD = 'TAX' AND TXN_PROD_DEPT_CD <> 'C7' then TRANSACTION_AMOUNT else 0 end, 
			--		[CLSD_AMT_ORIG]				= case When rev.REV_CD_CD = 'TAX' then TRANSACTION_AMOUNT__USD_ else 0 end,
			--		[WRITE_OFF_AMT_ORIG]		= 0,
			--		[WRITEOFFAMTSETT]			= 0,
			--		[WRITE_OFF_AMT_USD]			= 0,
			--		[CLSD_AMT_USD]				= 0,
			--		[SETTLE_EXC_DIFF_USD]		= 0,
			--		[TOT_ALLOC_AMT_ORIG]		= 0,
			--		[TOT_ALLOC_AMT_USD]			= 0,
			--		[TOT_UNALLOCATED_ORIG_CALC]	= 0,
			--		[TOT_UNALLOCATED_USD_CALC]	= 0,
			--		[DIRECT_TAX_USD]			= case When rev.REV_CD_CD = 'TAX' AND TXN_PROD_DEPT_CD <> 'C7' then TRANSACTION_AMOUNT__USD_ else 0 end,
			--		[CEDING_FUNDS_WH]			= 0,
			--		[CEDING_FUNDS_WH_USD]		= 0,
			--		[CEDING_RNDNG_ERR]			= 0,
			--		[ACQUISITIONCOST]			= case when ACCUMULATION_SEQUENCE = '264927' and rev.REV_CD_CD != 'MUE' then TRANSACTION_AMOUNT else 0 end, -- comm
			--		[ACQUISITION_COST_USD]		= case when ACCUMULATION_SEQUENCE = '264927' and rev.REV_CD_CD != 'MUE' then TRANSACTION_AMOUNT__USD_ else 0 end,
			--		[AWAC_RI_OVERRIDE]			= 0,
			--		[AWAC_RI_OVERRIDE_USD]		= 0,
			--		[BROKERAGEUSD]				= 0,
			--		[CEDED_ACQUISITION_COST]	= 0,
			--		[CEDED_ACQUISITION_COST_US]	= 0,
			--		[CEDED_AWAC_RI_OVERRIDE]	= 0,
			--		[CEDED_AWAC_RI_OVERRRIDE_U]	= 0,
			--		[CEDED_BROKERAGE]			= 0,
			--		[CEDED_BROKERAGE_USD]		= 0,
			--		[CEDED_COMMISSION]			= 0,
			--		[CEDED_COMMISSION_USD]		= 0,
			--		[AUTH_CLM_PD]				= 0,
			--		[AUTH_CLM_PD_RI]			= 0,
			--		[AUTH_CLM_PD_RIUSD]			= 0,
			--		[AUTH_CLM_PD_USD]			= 0,
			--		[CEDING_COMMISSION]			= 0,
			--		[CEDING_COMMISSION_USD]		= 0,
			--		[CEDED_INSURANCE_TAX]		= 0,
			--		[CEDED_INSURANCE_TAX__USD_]	= 0,
			--		[PREMIUM_TAX]				= 0,
			--		[PREMIUM_TAX_USD]			= 0,
			--		[RNDNG_ERR]					= 0,
			--		[RNDNG_ERR_USD]				= 0,
			--		[CEDED_FEE_INCOME]			= 0,
			--		[CEDED_FEE_INCOME_USD]		= 0,
			--		[CEDED_FET_DED]				= 0,
			--		[CEDED_FET_DED_USD]			= 0,
			--		[CEDED_MISC_EXP]			= 0,
			--		[CEDED_MISC_EXP_USD]		= 0,
			--		[CEDED_PREM_TAX_AS_DED]		= 0,
			--		[CEDED_PREM_TAX_DED_USD]	= 0,
			--		[TOT_UNALLOCATED_ORIG]		= 0,
			--		[TOT_UNALLOCATED_USD]		= 0,
			--		[BROKERAGE]					= 0,
			--		[CEDING_RNDNG_ERR_USD]		= 0,
			--		[CEDEDPREMIUM]				= 0,
			--		[CEDEDPREMIUMUSD]			= 0,
			--		[COMMISION]					= case When rev.REV_CD_CD = 'COM' then TRANSACTION_AMOUNT else 0 end,
			--		[COMMISSIONUSD]				= case When rev.REV_CD_CD = 'COM' then TRANSACTION_AMOUNT__USD_ else 0 end,
			--		[FINANCIALS_EXCHANGE_RATE]	= FINANCIALS_EXCHANGE_RATE,
			--		[INSURANCE_PREMIUM_TAX]		= 0,
			--		[INSURANCE_PREMIUM_TAX_USD]	= 0,
			--		[INSURANCE_TAX]				= case WHEN rev.REV_CD_CD = 'SUR' then TRANSACTION_AMOUNT else 0 end,
			--		[INS_TX_ADD_ORIG]			= case WHEN rev.REV_CD_CD = 'TAX' AND TXN_PROD_DEPT_CD = 'C7' then TRANSACTION_AMOUNT else 0 end,
			--		[INS_TX_ADD_USD]			= case When rev.REV_CD_CD = 'TAX' AND TXN_PROD_DEPT_CD = 'C7' then TRANSACTION_AMOUNT__USD_ else 0 end,
			--		[INS_TX_DED_ORIG]			= 0,
			--		[INS_TX_DED_USD]			= 0,
			--		[INSURANCE_TAX_USD]			= case WHEN rev.REV_CD_CD = 'SUR' then TRANSACTION_AMOUNT__USD_ else 0 end,
			--		[LAE]						= 0,
			--		[LAE_USD]					= 0,
			--		[NETPREMIUM]				= case When JOURNAL_TYPE = '486656' then TRANSACTION_AMOUNT else 0 end,
			--		[NETPREMIUMUSD]				= case When JOURNAL_TYPE = '486656' then TRANSACTION_AMOUNT__USD_ else 0 end,
			--		[PREMIUM]					= case When PREMIUM_FLAG = '486793' then TRANSACTION_AMOUNT else 0 end,
			--		[PREMIUMUSD]				= case When PREMIUM_FLAG = '486793' then TRANSACTION_AMOUNT__USD_ else 0 end,
			--		[SHARE_OF_WHOLE_PCT]		= 0,
			--		[TRANSACTION_AMOUNT]		= TRANSACTION_AMOUNT,
			--		[TRANSACTION_AMOUNT__USD_]	= TRANSACTION_AMOUNT__USD_,
			--		[CEDED_TAX_USD]				= 0,
			--		[CEDED_INS_TAX_ADD_ORIG]	= 0,
			--		[CEDED_INS_TAX_ADD_USD]		= 0,
			--		[CEDED_INS_TAX_DEDUCT_ORIG]	= 0,
			--		[CEDED_INS_TAX_DEDUCT_USD]	= 0,
			--		[CEDED_TAX]					= 0,
			--		[FEE_INCOME]				= Case When rev.REV_CD_CD in ('FEE','HNDFEE','MCFEE','ADF') then TRANSACTION_AMOUNT else 0 end,
			--		[FEE_INCOME_USD]			= Case When rev.REV_CD_CD in ('FEE','HNDFEE','MCFEE','ADF') then TRANSACTION_AMOUNT__USD_ else 0 end,
			--		[FET_DEDUTION]				= 0,
			--		[CEDEDNETPREMIUM]			= 0,
			--		[CEDEDNETPREMIUMUSD]		= 0,
			--		[FET_DEDUTION_USD]			= 0,
			--		[FUNDS_WH]					= 0,
			--		[FUNDS_WH_USD]				= 0,
			--		[CEDED_LAE]					= 0,
			--		[CEDED_LAE_USD]				= 0,
			--		[CEDED_PREMIUM_PERCENTAGE]	= 0,
			--		FINPRODGROUP				= TDS.FINPRODGROUP,
			--		RESERVEGROUP				= TDS.RESERVEGROUP,
			--		TXN_PROD_DEPT_CD			= TDS.TXN_PROD_DEPT_CD,
			--		TXN_PROD_DEPT_NM			= PD.BE_NAME,
			--		DARWIN_TRX_ID				= TDS.DARWIN_TRX_ID,
			--		COVERAGE					= TDS.COVERAGE,
			--		UND_COMM_RATE				= TDS.UND_COMM_RATE,
			--		REINSDESIGNATIONCODE1		= TDS.REINSDESIGNATIONCODE1,
			--		REINSDESIGNATIONCODE2		= TDS.REINSDESIGNATIONCODE2,
			--		BUSINESSTYPECODE			= TDS.BUSINESSTYPECODE,
			--		POLICY_TRX_REASON			= TDS.POLICY_TRX_REASON,
			--		POLICY_TRX_COMMENTS			= TDS.POLICY_TRX_COMMENTS,
			--		POLICY_TRX_PROCESSOR		= TDS.POLICY_TRX_PROCESSOR,
			--		accounting_period_date = mtap.K1PERIOD_OF_TIME,
			--		3, --DRAGON
			--		0,
			--		POLICY_PRODUCT_ID = TDS.POLICY_PRODUCT_ID,
			--		AORTA_TRX_ID = TDS.AORTA_TRX_ID,
			--		POLICY_ACCOUNT_ZIP = TDS.POLICY_ACCOUNT_ZIP,
			--		PREM_W_TRIA_ORIG = TDS.PREM_W_TRIA_ORIG,
			--		PREM_W_TRIA_USD = TDS.PREM_W_TRIA_USD

			--FROM EDW_PREPROD.dbo.TDS_DIRECT_UNDERWRITING_DRW TDS 

			--	LEFT OUTER JOIN EDW_PREPROD.dbo.ATT_PROD_DEPT PD
			--			ON TDS.TXN_PROD_DEPT_CD = PD.PROD_DEPT_CD and PD.END_DATE = '12/31/9999'
			--	INNER JOIN edw_preprod..MAP_TIME mtap
			--			ON TDS.ACCOUNTING_PERIOD_MONTH = mtap.BE_ID
			--	INNER JOIN EDW_PREPROD.dbo.ATT_REV_CD rev
			--			ON TDS.REVENUE_CODE = rev.BE_ID and rev.end_date = '12/31/9999'

			--WHERE mtap.K1PERIOD_OF_TIME >= @vdt_partition_date

			----DELETE FROM EDW_PREPROD.whsusr.RS_DIRECT_UNDERWRITING_IN
			----WHERE CLM_SECT_OID LIKE 'D%' AND AUDIT_NBR NOT LIKE 'TRI%'

			--INSERT INTO EDW_PREPROD.WHSUSR.RS_Direct_Underwriting_IN
			--		( DIRECT_MSTR_PLCY_OID ,
			--		  CEDED_MSTR_PLCY_OID ,
			--		  ACCOUNTED_FROM_DAY__OID ,
			--		  ACCOUNTED_TO_DAY__OID ,
			--		  ACCOUNTING_DAY__OID ,
			--		  ACCOUNTING_PERIOD_MONTH__ ,
			--		  ACC_SEQ_OID ,
			--		  ENTRY_DATE_DAY__OID ,
			--		  GROSS_RI_OID ,
			--		  JRNL_OID ,
			--		  ORIG_ORIG_CURR_OID ,
			--		  PART_OID ,
			--		  PAYEE_OID ,
			--		  PREM_FLG_OID ,
			--		  REPORTING_DAY__OID ,
			--		  REV_CD_OID ,
			--		  TRANSACTION_DATE_DAY__OID ,
			--		  TXN_TYPE_OID ,
			--		  ORIGN_BRKR_OID ,
			--		  CLM_SECT_OID ,
			--		  TXN_BRCH_OID ,
			--		  TRANSACTION_ASSURED_OID ,
			--		  TRANSACTION_BROKER_OID ,
			--		  TRANSACTION_INSURER_OID ,
			--		  NARRATIVE_OID ,
			--		  ALLOC_STATUS_OID ,
			--		  SETTLEMENT_ORIG_CURR_OID ,
			--		  TRANSACTION_LOB_OID ,
			--		  TRANSACTION_ASLOB_OID ,
			--		  PREALLOCATION_GROUP_OID ,
			--		  ADJ_ACCT_PERIOD_MONTH__OI ,
			--		  TRANSACTION_DATE ,
			--		  TRANSACTION_REFERENCE ,
			--		  AUDIT_NBR ,
			--		  TOTAL_EARNINGS_DAYS ,
			--		  EARNINGS_START_DATE ,
			--		  EARNINGS_END_DATE ,
			--		  STATSHEADERSEQ ,
			--		  StatsSecSeq ,
			--		  StatsAmtSeq ,
			--		  StatsLedgerSeq ,
			--		  StatsPostingSeq ,
			--		  TRANS_DESC ,
			--		  TRANS_REF1 ,
			--		  TRANS_REF2 ,
			--		  SETTL_DUE_DT ,
			--		  TRANSACTIONICPFLAG ,
			--		  TRANSACTIONICP ,
			--		  MISC_EXP ,
			--		  MISC_EXP_USD ,
			--		  DIRECT_TAX ,
			--		  CLSD_AMT_ORIG ,
			--		  WRITE_OFF_AMT_ORIG ,
			--		  WRITEOFFAMTSETT ,
			--		  WRITE_OFF_AMT_USD ,
			--		  CLSD_AMT_USD ,
			--		  SETTLE_EXC_DIFF_USD ,
			--		  TOT_ALLOC_AMT_ORIG ,
			--		  TOT_ALLOC_AMT_USD ,
			--		  TOT_UNALLOCATED_ORIG_CALC ,
			--		  TOT_UNALLOCATED_USD_CALC ,
			--		  DIRECT_TAX_USD ,
			--		  CEDING_FUNDS_WH ,
			--		  CEDING_FUNDS_WH_USD ,
			--		  CEDING_RNDNG_ERR ,
			--		  ACQUISITIONCOST ,
			--		  ACQUISITION_COST_USD ,
			--		  AWAC_RI_OVERRIDE ,
			--		  AWAC_RI_OVERRIDE_USD ,
			--		  BROKERAGEUSD ,
			--		  CEDED_ACQUISITION_COST ,
			--		  CEDED_ACQUISITION_COST_US ,
			--		  CEDED_AWAC_RI_OVERRIDE ,
			--		  CEDED_AWAC_RI_OVERRRIDE_U ,
			--		  CEDED_BROKERAGE ,
			--		  CEDED_BROKERAGE_USD ,
			--		  CEDED_COMMISSION ,
			--		  CEDED_COMMISSION_USD ,
			--		  AUTH_CLM_PD ,
			--		  AUTH_CLM_PD_RI ,
			--		  AUTH_CLM_PD_RIUSD ,
			--		  AUTH_CLM_PD_USD ,
			--		  CEDING_COMMISSION ,
			--		  CEDING_COMMISSION_USD ,
			--		  CEDED_INSURANCE_TAX ,
			--		  CEDED_INSURANCE_TAX__USD_ ,
			--		  PREMIUM_TAX ,
			--		  PREMIUM_TAX_USD ,
			--		  RNDNG_ERR ,
			--		  RNDNG_ERR_USD ,
			--		  CEDED_FEE_INCOME ,
			--		  CEDED_FEE_INCOME_USD ,
			--		  CEDED_FET_DED ,
			--		  CEDED_FET_DED_USD ,
			--		  CEDED_MISC_EXP ,
			--		  CEDED_MISC_EXP_USD ,
			--		  CEDED_PREM_TAX_AS_DED ,
			--		  CEDED_PREM_TAX_DED_USD ,
			--		  TOT_UNALLOCATED_ORIG ,
			--		  TOT_UNALLOCATED_USD ,
			--		  BROKERAGE ,
			--		  CEDING_RNDNG_ERR_USD ,
			--		  CEDEDPREMIUM ,
			--		  CEDEDPREMIUMUSD ,
			--		  COMMISION ,
			--		  COMMISSIONUSD ,
			--		  FINANCIALS_EXCHANGE_RATE ,
			--		  INSURANCE_PREMIUM_TAX ,
			--		  INSURANCE_PREMIUM_TAX_USD ,
			--		  INSURANCE_TAX ,
			--		  INS_TX_ADD_ORIG ,
			--		  INS_TX_ADD_USD ,
			--		  INS_TX_DED_ORIG ,
			--		  INS_TX_DED_USD ,
			--		  INSURANCE_TAX_USD ,
			--		  LAE ,
			--		  LAE_USD ,
			--		  NETPREMIUM ,
			--		  NETPREMIUMUSD ,
			--		  PREMIUM ,
			--		  PREMIUMUSD ,
			--		  SHARE_OF_WHOLE_PCT ,
			--		  TRANSACTION_AMOUNT ,
			--		  TRANSACTION_AMOUNT__USD_ ,
			--		  CEDED_TAX_USD ,
			--		  CEDED_INS_TAX_ADD_ORIG ,
			--		  CEDED_INS_TAX_ADD_USD ,
			--		  CEDED_INS_TAX_DEDUCT_ORIG ,
			--		  CEDED_INS_TAX_DEDUCT_USD ,
			--		  CEDED_TAX ,
			--		  FEE_INCOME ,
			--		  FEE_INCOME_USD ,
			--		  FET_DEDUTION ,
			--		  CEDEDNETPREMIUM ,
			--		  CEDEDNETPREMIUMUSD ,
			--		  FET_DEDUTION_USD ,
			--		  FUNDS_WH ,
			--		  FUNDS_WH_USD ,
			--		  CEDED_LAE ,
			--		  CEDED_LAE_USD ,
			--		  CEDED_PREMIUM_PERCENTAGE ,
			--		  FINPRODGROUP ,
			--		  RESERVEGROUP ,
			--		  REINSDESIGNATIONCODE1 ,
			--		  REINSDESIGNATIONCODE2 ,
			--		  accounting_period_date,
			--		  source_key,
			--		  is_procede
			--		)
					
			--		SELECT  DIRECT_MSTR_PLCY_OID ,
			--				CEDED_MSTR_PLCY_OID ,
			--				ACCOUNTED_FROM_DAY__OID ,
			--				ACCOUNTED_TO_DAY__OID ,
			--				ACCOUNTING_DAY__OID ,
			--				ACCOUNTING_PERIOD_MONTH__ ,
			--				ACC_SEQ_OID ,
			--				ENTRY_DATE_DAY__OID ,
			--				GROSS_RI_OID ,
			--				JRNL_OID ,
			--				ORIG_ORIG_CURR_OID ,
			--				PART_OID ,
			--				PAYEE_OID ,
			--				PREM_FLG_OID ,
			--				REPORTING_DAY__OID ,
			--				REV_CD_OID ,
			--				TRANSACTION_DATE_DAY__OID ,
			--				TXN_TYPE_OID ,
			--				ORIGN_BRKR_OID ,
			--				CLM_SECT_OID ,
			--				TXN_BRCH_OID ,
			--				TRANSACTION_ASSURED_OID ,
			--				TRANSACTION_BROKER_OID ,
			--				TRANSACTION_INSURER_OID ,
			--				NARRATIVE_OID ,
			--				ALLOC_STATUS_OID ,
			--				SETTLEMENT_ORIG_CURR_OID ,
			--				TRANSACTION_LOB_OID ,
			--				TRANSACTION_ASLOB_OID ,
			--				PREALLOCATION_GROUP_OID ,
			--				ADJ_ACCT_PERIOD_MONTH__OI ,
			--				TRANSACTION_DATE ,
			--				TRANSACTION_REFERENCE ,
			--				AUDIT_NBR ,
			--				TOTAL_EARNINGS_DAYS ,
			--				EARNINGS_START_DATE ,
			--				EARNINGS_END_DATE ,
			--				STATSHEADERSEQ ,
			--				StatsSecSeq ,
			--				StatsAmtSeq ,
			--				StatsLedgerSeq ,
			--				StatsPostingSeq ,
			--				TRANS_DESC ,
			--				TRANS_REF1 ,
			--				TRANS_REF2 ,
			--				SETTL_DUE_DT ,
			--				TRANSACTIONICPFLAG ,
			--				TRANSACTIONICP ,
			--				MISC_EXP ,
			--				MISC_EXP_USD ,
			--				DIRECT_TAX ,
			--				CLSD_AMT_ORIG ,
			--				WRITE_OFF_AMT_ORIG ,
			--				WRITEOFFAMTSETT ,
			--				WRITE_OFF_AMT_USD ,
			--				CLSD_AMT_USD ,
			--				SETTLE_EXC_DIFF_USD ,
			--				TOT_ALLOC_AMT_ORIG ,
			--				TOT_ALLOC_AMT_USD ,
			--				TOT_UNALLOCATED_ORIG_CALC ,
			--				TOT_UNALLOCATED_USD_CALC ,
			--				DIRECT_TAX_USD ,
			--				CEDING_FUNDS_WH ,
			--				CEDING_FUNDS_WH_USD ,
			--				CEDING_RNDNG_ERR ,
			--				ACQUISITIONCOST ,
			--				ACQUISITION_COST_USD ,
			--				AWAC_RI_OVERRIDE ,
			--				AWAC_RI_OVERRIDE_USD ,
			--				BROKERAGEUSD ,
			--				CEDED_ACQUISITION_COST ,
			--				CEDED_ACQUISITION_COST_US ,
			--				CEDED_AWAC_RI_OVERRIDE ,
			--				CEDED_AWAC_RI_OVERRRIDE_U ,
			--				CEDED_BROKERAGE ,
			--				CEDED_BROKERAGE_USD ,
			--				CEDED_COMMISSION ,
			--				CEDED_COMMISSION_USD ,
			--				AUTH_CLM_PD ,
			--				AUTH_CLM_PD_RI ,
			--				AUTH_CLM_PD_RIUSD ,
			--				AUTH_CLM_PD_USD ,
			--				CEDING_COMMISSION ,
			--				CEDING_COMMISSION_USD ,
			--				CEDED_INSURANCE_TAX ,
			--				CEDED_INSURANCE_TAX__USD_ ,
			--				PREMIUM_TAX ,
			--				PREMIUM_TAX_USD ,
			--				RNDNG_ERR ,
			--				RNDNG_ERR_USD ,
			--				CEDED_FEE_INCOME ,
			--				CEDED_FEE_INCOME_USD ,
			--				CEDED_FET_DED ,
			--				CEDED_FET_DED_USD ,
			--				CEDED_MISC_EXP ,
			--				CEDED_MISC_EXP_USD ,
			--				CEDED_PREM_TAX_AS_DED ,
			--				CEDED_PREM_TAX_DED_USD ,
			--				TOT_UNALLOCATED_ORIG ,
			--				TOT_UNALLOCATED_USD ,
			--				BROKERAGE ,
			--				CEDING_RNDNG_ERR_USD ,
			--				CEDEDPREMIUM ,
			--				CEDEDPREMIUMUSD ,
			--				COMMISION ,
			--				COMMISSIONUSD ,
			--				FINANCIALS_EXCHANGE_RATE ,
			--				INSURANCE_PREMIUM_TAX ,
			--				INSURANCE_PREMIUM_TAX_USD ,
			--				INSURANCE_TAX ,
			--				INS_TX_ADD_ORIG ,
			--				INS_TX_ADD_USD ,
			--				INS_TX_DED_ORIG ,
			--				INS_TX_DED_USD ,
			--				INSURANCE_TAX_USD ,
			--				LAE ,
			--				LAE_USD ,
			--				NETPREMIUM ,
			--				NETPREMIUMUSD ,
			--				PREMIUM ,
			--				PREMIUMUSD ,
			--				SHARE_OF_WHOLE_PCT ,
			--				TRANSACTION_AMOUNT ,
			--				TRANSACTION_AMOUNT__USD_ ,
			--				CEDED_TAX_USD ,
			--				CEDED_INS_TAX_ADD_ORIG ,
			--				CEDED_INS_TAX_ADD_USD ,
			--				CEDED_INS_TAX_DEDUCT_ORIG ,
			--				CEDED_INS_TAX_DEDUCT_USD ,
			--				CEDED_TAX ,
			--				FEE_INCOME ,
			--				FEE_INCOME_USD ,
			--				FET_DEDUTION ,
			--				CEDEDNETPREMIUM ,
			--				CEDEDNETPREMIUMUSD ,
			--				FET_DEDUTION_USD ,
			--				FUNDS_WH ,
			--				FUNDS_WH_USD ,
			--				CEDED_LAE ,
			--				CEDED_LAE_USD ,
			--				CEDED_PREMIUM_PERCENTAGE ,
			--				FINPRODGROUP ,
			--				RESERVEGROUP ,
			--				REINSDESIGNATIONCODE1 ,
			--				REINSDESIGNATIONCODE2 ,
			--				accounting_period_date,
			--				3 , -- DRAGON
			--				0
			--		FROM edw_staging..stage_rs_direct_underwriting_darwin RS
			--		LEFT OUTER JOIN SRC_DRW_DB.dbo.V_EDW_SUBMISSION_FULL_WITH_CDC POL
			--			ON RS.TRANSACTION_REFERENCE = POL.SUBPOLICYNO + '/' + case when LEN(POL.subid) < 6 then REPLICATE('0', 6 - LEN(POL.subid)) + subid else POL.subid end COLLATE database_default
				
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

        SET @vs_user_message = 'Error: Loading rs_direct_underwriting between '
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

