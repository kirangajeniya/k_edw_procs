-- Database: SRC_DRW_DB
-- Schema: SSIS
-- Procedure: usp_DRW_RI_Att_Sect_Det_Drw


CREATE PROCEDURE SSIS.usp_DRW_RI_Att_Sect_Det_Drw
AS 

	/*****************************************************************************
	**		Name:	SSIS.usp_DRW_RI_Att_Sect_Det_Drw
	**		Desc:	add description here


			* 07/24/2009 rmotiani
			* 1/2/13	rmm				template
			* 1/30/13	tap				performance tune


	**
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
    SET @vs_process_name = OBJECT_SCHEMA_NAME(@@PROCID)+'.'+OBJECT_NAME(@@PROCID)
    SET @vn_rows_processed = 0
    SET @vdt_process_start_datetime = CURRENT_TIMESTAMP

    BEGIN TRY 

        BEGIN TRANSACTION 
		
			delete from EDW_PREPROD.dbo.ATT_PLCY_SECT_DET_DRW WHERE BE_ID LIKE 'DRI_%'
			delete from EDW_PREPROD.dbo.ATT_PLCY_SECT_DET_EDW WHERE BE_ID LIKE 'DRI_%'


			INSERT INTO EDW_PREPROD.dbo.ATT_PLCY_SECT_DET_DRW
					   (
			[BE_ID],
			[START_DATE],
			[END_DATE],
			[BE_NAME],
			[PLCY_SECT_DET_CD],
			[MSTR_PLCY_CD],
			[SIR_TRIGGER_TEXT],
			[TIV],
			[AOP_PCT_DED],
			[RATE_CHANGE],
			[BII_LIMIT],
			[FLOOD_DED],
			[FLOOD_MAX_DED],
			[LOSS_RECORD_5_YEAR_],
			[POLLUTION_CODE],
			[MACH_BRKDWN_BI],
			[AOP_BI],
			[PLCY_SD_RECUR_FLG],
			[AOP_MIN_DEDUCTIBLE],
			[WIND_PCT_DED],
			[WIND_MIN_DED],
			[AOP_MAX_DEDUCTIBLE],
			[ACCT_VALUES_ORIG],
			[FLOOD_AGG_LIMIT],
			[REINSTATEMENT_TYPE],
			[MACH_BRKDWN_SUBLIMIT],
			[MACH_BRKDWN_AGG_LIMIT],
			[BLDG_MAX],
			[BLDG_EXCH_RT],
			[CA_EQ_ACCT_VALUES_ORIG],
			[REASON_I_EXPOSED_AWAC],
			[CONTENTS_LIMIT],
			[CONTENTS_MIN],
			[MACH_BRKDWN_DED],
			[INDUSTRY_CLASS],
			[BLDG_LIMIT],
			[MACH_BRKDWN_PD],
			[FF_EFF_DT],
			[FF_EXP_DT],
			[FF_PER_CLM_AMT],
			[DAYS_TIL_PREM_DUE],
			[EXT_RPTNG_PRD],
			[OCC_FLOOD],
			[BII_EXCH_RT],
			[CONTENTS_MAX],
			[CONTENTS_EXCH_RT],
			[OCC_PART_OF],
			[OCC_ATTACH],
			[OCC_EXCH_RT],
			[MACH_BRKDWN_MAX_DED],
			[AGG_LIAB_LIMIT],
			[AGG_LIAB_PART_OF],
			[OCC_OTHER_COVERAGE],
			[AGG_LIAB_ATTACH],
			[EFF_RATE_CHANGE],
			[MACH_BRKDWN_DED_TYPE],
			[AGG_LIAB_DESC_01],
			[AGG_LIAB_DESC_02],
			[TYPE_OF_COUNT],
			[AGG_LIAB_EXCH_RT],
			[AWAC_LAYER_ALAE],
			[UL_LAYER_ALAE],
			[EQ_MIN_DED],
			[BII_MIN],
			[EQ_MAX_DED],
			[SIR_LAYER_ALAE],
			[OCC_LIMITS_PER_LOC],
			[FF_PREM],
			[DED_MIN],
			[DED_MAX],
			[PLCY_SD_FLG_6],
			[AWAC_PART_LYR],
			[FF_COMP_NM],
			[AOP_SUBLIMIT],
			[AOP_AGGREGATE_LIMIT],
			[DEDE_EXCH_RT],
			[MACH_BRKDWN_ZONE],
			[EQ_BI],
			[TIV_EXCH_RT],
			[PROP_DMG_ACCT_VALUES_ORIG],
			[AOP_DEDUCTIBLE],
			[AOP_DEDUCT_TYPE],
			[AOP_EXCH_RT],
			[AOP_PD],
			[AOP_ZONE],
			[OCC_DEFENSE_IN_OUT],
			[MACH_BRKDWN_PCT_DED],
			[EQ_OCC_LIMIT],
			[AVERAGE_RATES],
			[FF_ANN_AGG],
			[WIND_DED],
			[WIND_PD],
			[FF_PLCY_FORM],
			[PROP_DMG_EXCH_RT],
			[DIC],
			[PREMIUM_100_PCT],
			[AGG_RETENTION],
			[PREMIUM_ADJUST_FREQ],
			[FL_TX_ACCT_VALUES_ORIG],
			[OCC_RETENTION],
			[AAL],
			[MACH_BRKDWN_MIN_DED],
			[EQ_PCT_DED],
			[FL_TX_EXCH_RT],
			[AWAC_PCT],
			[MACH_BRKDWN_EXCH_RT],
			[EO_PCT],
			[REINSTATEMENT_NUMBER],
			[NON_PAY_CANCEL],
			[BII_MAX],
			[DO_PCT],
			[OCC_LIMIT],
			[BLDG_MIN],
			[OTHER_PCT],
			[OCC_LAYER_NBR],
			[OCC_DESC_1],
			[BLENDED_OTHER_DESCRIPTION],
			[OCC_COVERAGE],
			[EQ_AGG_LIMIT],
			[OCC_DESC_2],
			[EQ_DED],
			[EQ_EXCH_RT],
			[EQ_PD],
			[EQ_ZONE],
			[PER_OCC_RETENTION],
			[DED_LIMIT],
			[INFO_EXCH_RT],
			[FF_PLCY_NBR],
			[INFO],
			[MB],
			[AAL_TEXT],
			[MB_FLG],
			[NET_ONLY_FLG],
			[PLCY_SD_END_NBR],
			[PLCY_SD_CAPT],
			[RETENTION_EXCH_RT],
			[RETENTION_DEFENSE_IN_OUT],
			[RETENTION_LIMITS_PER_LOC],
			[RI_LIMIT],
			[RI_DEDUCTIBLE],
			[SIR_LIMIT],
			[SIR_TRIGGER],
			[SIR_EXCH_RT],
			[SIR_DESC_1],
			[NON_TERR_PREMIUM_100_PCT],
			[AWAC_NON_TERRORISM_PREM],
			[TOTAL_AWAC_G_LIM],
			[TOTAL_100_PCT_PREMIUM],
			[GROSS_LIMIT_USD],
			[TOTAL_100_PCT_PREMIUM_USD],
			[TOTAL_AWAC_PREMIUM_ORIG],
			[TOTAL_AWAC_PREMIUM_USD],
			[TOTAL_NBR_OF_LAYERS],
			[AWAC_PCT_TOTAL],
			[EXTRA_EXPENSE],
			[EXTRA_EXPENSE_EXCH_RT],
			[ALT_EXP_ROW],
			[LAYER_NUMBER],
			[FLOOD_BI],
			[DIC_FLG],
			[FLOOD_PCT_DED],
			[AGG_SUBLIMIT_EXCH_RT],
			[CNTNT_VAL],
			[CNTNT_VAL_USD],
			[BI_VAL],
			[BI_VALUE_USD],
			[CAEQ_VAL],
			[CAEQ_VAL_USD],
			[FL_TX_WIND_VAL],
			[FL_TX_WIND_VAL_USD],
			[CAEQ_FLG],
			[EQ_FLG],
			[FLOOD_FLG],
			[RI_EXCHANGE_RATE],
			[AGG_LIAB_DEFENSE_INOUT],
			[AGG_LIAB_EQ],
			[SIR_DESC_2],
			[AGG_SUBLIMIT_AMT],
			[AGG_SUBLIMIT_ATTACH],
			[AGG_SUBLIMIT_DEF_IN_OUT],
			[AGG_SUBLIMIT_PER_LOC],
			[TERR_PREMIUM_100_PCT],
			[TERR_EXCH_RT],
			[ACCOUNT_DESCRIPTION],
			[WIND_OCC_LIMIT],
			[WIND_AGG_LIMIT],
			[PLCY_SD_FLG_5],
			[WIND_ZONE],
			[WIND_BI],
			[WIND_MAX_DED],
			[WIND_EXCH_RT],
			[ALT_EXP_US],
			[ALT_EXPOSURE_BASE_UNITS],
			[FLOOD_OCC_LIMIT],
			[FLOOD_EXCH_RT],
			[FLOOD_PD],
			[AGG_LIAB_LIMITS_PER_LOC],
			[FLOOD_ZONE],
			[FLOOD_MIN_DED],
			[SD_ORIG_CURR],
			[AGG_LIAB_RETENTION],
			[AGG_SUBLIMIT_PART_OF],
			[AWAC_TERR_PREMIUM],
			[PLCY_CD]
			)
			SELECT 
			[BE_ID]					= SectionDetailCode,
			[START_DATE]			= '1753-01-01 00:00:00.000',
			[END_DATE]				= '9999-12-31 00:00:00.000',
			[BE_NAME]				= SectionDetailName,
			[PLCY_SECT_DET_CD]		= SectionDetailCode,
			[MSTR_PLCY_CD]			= SectionDetailCode,
			[SIR_TRIGGER_TEXT]		= '0',
			[TIV]					= 0.000000000000000,
			[AOP_PCT_DED]			= 0.000000000000000,
			[RATE_CHANGE]			= 0,
			[BII_LIMIT]				= 0.000000000000000,
			[FLOOD_DED]				= 0.000000000000000,
			[FLOOD_MAX_DED]			= 0.000000000000000,
			[LOSS_RECORD_5_YEAR_]	= '0',
			[POLLUTION_CODE]		= '0',
			[MACH_BRKDWN_BI]		= '0',
			[AOP_BI]				= 'Uncoded',
			[PLCY_SD_RECUR_FLG]		= 'Uncoded',
			[AOP_MIN_DEDUCTIBLE]	= 0.000000000000000,
			[WIND_PCT_DED]			= 0.000000000000000,
			[WIND_MIN_DED]			= 0.000000000000000,
			[AOP_MAX_DEDUCTIBLE]	= 0.000000000000000,
			[ACCT_VALUES_ORIG]		= '0',
			[FLOOD_AGG_LIMIT]		= 0.000000000000000,
			[REINSTATEMENT_TYPE]	= 'Uncoded',
			[MACH_BRKDWN_SUBLIMIT]	= 0.000000000000000,
			[MACH_BRKDWN_AGG_LIMIT]	= 0.000000000000000,
			[BLDG_MAX]				= 0.000000000000000,
			[BLDG_EXCH_RT]			= 0.000000000000000,
			[CA_EQ_ACCT_VALUES_ORIG]= 0.000000000000000,
			[REASON_I_EXPOSED_AWAC] = '0',
			[CONTENTS_LIMIT]		= 0.000000000000000,
			[CONTENTS_MIN]			= 0.000000000000000,
			[MACH_BRKDWN_DED]		= 0.000000000000000,
			[INDUSTRY_CLASS]		= 'Uncoded',	
			[BLDG_LIMIT]			= 0.000000000000000,
			[MACH_BRKDWN_PD]		= '0',
			[FF_EFF_DT]				= '1900-01-01 00:00:00.000',
			[FF_EXP_DT]				= '1900-01-01 00:00:00.000',
			[FF_PER_CLM_AMT]		= '0',
			[DAYS_TIL_PREM_DUE]		= '0',
			[EXT_RPTNG_PRD]			= '0',
			[OCC_FLOOD]				= 0.000000000000000,
			[BII_EXCH_RT]			= 0.000000000000000,
			[CONTENTS_MAX]			= 0.000000000000000,
			[CONTENTS_EXCH_RT]		= 0.000000000000000,
			[OCC_PART_OF]			= isnull(Occurrence_PartOf,'0'),
			[OCC_ATTACH]			= isnull(Occurrence_Attachment,'0'),
			[OCC_EXCH_RT]			= 1.000000000000000,
			[MACH_BRKDWN_MAX_DED]	= 0.000000000000000,
			[AGG_LIAB_LIMIT]		= isnull(Aggregate_Liability_Limit,'0'),
			[AGG_LIAB_PART_OF]		= isnull(Aggregate_Liability_PartOf,'0'),
			[OCC_OTHER_COVERAGE]	= 'Uncoded',
			[AGG_LIAB_ATTACH]		= isnull(Aggregate_Liability_Attach,'0'),
			[EFF_RATE_CHANGE]		= '0',
			[MACH_BRKDWN_DED_TYPE]	= '0',
			[AGG_LIAB_DESC_01]		= '0',
			[AGG_LIAB_DESC_02]		= '0',
			[TYPE_OF_COUNT]			= '0',
			[AGG_LIAB_EXCH_RT]		= 1.000000000000000,
			[AWAC_LAYER_ALAE]		= '0',
			[UL_LAYER_ALAE]			= '0',
			[EQ_MIN_DED]			= 0.000000000000000,
			[BII_MIN]				= 0.000000000000000,
			[EQ_MAX_DED]			= 0.000000000000000,
			[SIR_LAYER_ALAE]		= '0',
			[OCC_LIMITS_PER_LOC]	= 0.000000000000000,
			[FF_PREM]				= '0',
			[DED_MIN]				= 0.000000000000000,
			[DED_MAX]				= 0.000000000000000,
			[PLCY_SD_FLG_6]			= 'DARWIN',
			[AWAC_PART_LYR]			= '0',
			[FF_COMP_NM]			= '0',
			[AOP_SUBLIMIT]				= 0.000000000000000,
			[AOP_AGGREGATE_LIMIT]		= 0.000000000000000,
			[DEDE_EXCH_RT]				= 0.000000000000000,
			[MACH_BRKDWN_ZONE]			= 'Uncoded',
			[EQ_BI]						= '0',
			[TIV_EXCH_RT]				= 0.000000000000000,
			[PROP_DMG_ACCT_VALUES_ORIG]	= 0.000000000000000,
			[AOP_DEDUCTIBLE]			= 0.000000000000000,
			[AOP_DEDUCT_TYPE]			= 'Uncoded',
			[AOP_EXCH_RT]				= 0.000000000000000,
			[AOP_PD]					= '0',
			[AOP_ZONE]					= 'Uncoded',
			[OCC_DEFENSE_IN_OUT]		= isnull(Occurrence_Defense_InOut,'Uncoded'),
			[MACH_BRKDWN_PCT_DED]		= 0.000000000000000,
			[EQ_OCC_LIMIT]				= 0.000000000000000,
			[AVERAGE_RATES]				= '0',
			[FF_ANN_AGG]				= '0',
			[WIND_DED]					= 0.000000000000000,
			[WIND_PD]					= '0',
			[FF_PLCY_FORM]				= '0',
			[PROP_DMG_EXCH_RT]			= 0.000000000000000,
			[DIC]						= '0',
			[PREMIUM_100_PCT]			= 0.000000000000000,
			[AGG_RETENTION]				= isnull(AGG_Retention,'0'),
			[PREMIUM_ADJUST_FREQ]		= '0',
			[FL_TX_ACCT_VALUES_ORIG]	= 0.000000000000000,
			[OCC_RETENTION]				= 0,
			[AAL]						= 0.000000000000000,
			[MACH_BRKDWN_MIN_DED]		= 0.000000000000000,
			[EQ_PCT_DED]				= 0.000000000000000,
			[FL_TX_EXCH_RT]				= 0.000000000000000,
			[AWAC_PCT]					= 0.000000000000000,
			[MACH_BRKDWN_EXCH_RT]		= 0.000000000000000,
			[EO_PCT]					= 0.000000000000000,
			[REINSTATEMENT_NUMBER]		= '0',
			[NON_PAY_CANCEL]			= 'Uncoded',
			[BII_MAX]					= 0.000000000000000,
			[DO_PCT]					= 0.000000000000000,
			[OCC_LIMIT]					= isnull(Occurrence_Limit,'0'),
			[BLDG_MIN]					= 0.000000000000000,
			[OTHER_PCT]					= 0.000000000000000,
			[OCC_LAYER_NBR]				= 0.000000000000000,
			[OCC_DESC_1]				= 'Uncoded',
			[BLENDED_OTHER_DESCRIPTION]	= 'Uncoded',
			[OCC_COVERAGE]				= 'Uncoded',
			[EQ_AGG_LIMIT]				= 0.000000000000000,
			[OCC_DESC_2]				= 'Uncoded',
			[EQ_DED]					= 0.000000000000000,
			[EQ_EXCH_RT]				= 0.000000000000000,
			[EQ_PD]						= '0',
			[EQ_ZONE]					= 'Uncoded',
			[PER_OCC_RETENTION]			= 0.000000000000000,
			[DED_LIMIT]					= 0.000000000000000,
			[INFO_EXCH_RT]				= '0',
			[FF_PLCY_NBR]				= '0',
			[INFO]						= 'Uncoded',
			[MB]						= 'Uncoded',
			[AAL_TEXT]					= '0',
			[MB_FLG]					= 'Uncoded',
			[NET_ONLY_FLG]				= 'Uncoded',
			[PLCY_SD_END_NBR]			= '000',
			[PLCY_SD_CAPT]				= 'Uncoded',
			[RETENTION_EXCH_RT]			= 0.000000000000000,
			[RETENTION_DEFENSE_IN_OUT]	= '0',
			[RETENTION_LIMITS_PER_LOC]	= '0',
			[RI_LIMIT]					= 0.000000000000000,
			[RI_DEDUCTIBLE]				= 0.000000000000000,
			[SIR_LIMIT]					= 0.000000000000000,
			[SIR_TRIGGER]				= 0.000000000000000,
			[SIR_EXCH_RT]				= 0.000000000000000,
			[SIR_DESC_1]				= 'Uncoded',
			[NON_TERR_PREMIUM_100_PCT]	= 0.000000000000000,
			[AWAC_NON_TERRORISM_PREM]	= 0.000000000000000,
			[TOTAL_AWAC_G_LIM]			= 0.000000000000000,
			[TOTAL_100_PCT_PREMIUM]		= 0.000000000000000,
			[GROSS_LIMIT_USD]			= 0.000000000000000,
			[TOTAL_100_PCT_PREMIUM_USD]	= 0.000000000000000,
			[TOTAL_AWAC_PREMIUM_ORIG]	= 0.000000000000000,
			[TOTAL_AWAC_PREMIUM_USD]	= 0.000000000000000,
			[TOTAL_NBR_OF_LAYERS]		= 0.000000000000000,
			[AWAC_PCT_TOTAL]			= 0.000000000000000,
			[EXTRA_EXPENSE]				= 0.000000000000000,
			[EXTRA_EXPENSE_EXCH_RT]		= 0.000000000000000,
			[ALT_EXP_ROW]				= 'Uncoded',
			[LAYER_NUMBER]				= '0',
			[FLOOD_BI]					= '0',
			[DIC_FLG]					= 'Uncoded',
			[FLOOD_PCT_DED]				= '0',
			[AGG_SUBLIMIT_EXCH_RT]		= 0.000000000000000,
			[CNTNT_VAL]					= '0',
			[CNTNT_VAL_USD]				= '0',
			[BI_VAL]					= '0',
			[BI_VALUE_USD]				= '0',
			[CAEQ_VAL]					= '0',
			[CAEQ_VAL_USD]				= '0',
			[FL_TX_WIND_VAL]			= '0',
			[FL_TX_WIND_VAL_USD]		= '0',
			[CAEQ_FLG]					= 'Uncoded',
			[EQ_FLG]					= 'Uncoded',
			[FLOOD_FLG]					= 'Uncoded',
			[RI_EXCHANGE_RATE]			= 0.000000000000000,
			[AGG_LIAB_DEFENSE_INOUT]	= isnull(Aggregate_Liability_Defense_InOut,'Uncoded'),
			[AGG_LIAB_EQ]				= '0',
			[SIR_DESC_2]				= 'Uncoded',
			[AGG_SUBLIMIT_AMT]			= 0.000000000000000,
			[AGG_SUBLIMIT_ATTACH]		= 0.000000000000000,
			[AGG_SUBLIMIT_DEF_IN_OUT]	= '0',
			[AGG_SUBLIMIT_PER_LOC]		= '0',
			[TERR_PREMIUM_100_PCT]		= '0',
			[TERR_EXCH_RT]				= 0.000000000000000,
			[ACCOUNT_DESCRIPTION]		= '0',
			[WIND_OCC_LIMIT]			= 0.000000000000000,
			[WIND_AGG_LIMIT]			= 0.000000000000000,
			[PLCY_SD_FLG_5]				= 'Uncoded',
			[WIND_ZONE]					= 'Uncoded',
			[WIND_BI]					= '0',
			[WIND_MAX_DED]				= 0.000000000000000,
			[WIND_EXCH_RT]				= 0.000000000000000,
			[ALT_EXP_US]				= 'Uncoded',
			[ALT_EXPOSURE_BASE_UNITS]	= '0',
			[FLOOD_OCC_LIMIT]			= 0.000000000000000,
			[FLOOD_EXCH_RT]				= 0.000000000000000,
			[FLOOD_PD]					= '0',
			[AGG_LIAB_LIMITS_PER_LOC]	= '0',
			[FLOOD_ZONE]				= 'Uncoded',
			[FLOOD_MIN_DED]				= 0.000000000000000,
			[SD_ORIG_CURR]				= 'USD',
			[AGG_LIAB_RETENTION]		= isnull(AGG_Retention,'0'),
			[AGG_SUBLIMIT_PART_OF]		= 0.000000000000000,
			[AWAC_TERR_PREMIUM]			= 0.000000000000000,
			[PLCY_CD]=	POlicyCode
			from edw_staging.dbo.stg_cbe_sectiondetail_drw_ri



			INSERT INTO EDW_PREPROD.dbo.ATT_PLCY_SECT_DET_EDW
					   (
			[BE_ID],
			[START_DATE],
			[END_DATE],
			[BE_NAME],
			[PLCY_SECT_DET_CD],
			[MSTR_PLCY_CD],
			[SIR_TRIGGER_TEXT],
			[TIV],
			[AOP_PCT_DED],
			[RATE_CHANGE],
			[BII_LIMIT],
			[FLOOD_DED],
			[FLOOD_MAX_DED],
			[LOSS_RECORD_5_YEAR_],
			[POLLUTION_CODE],
			[MACH_BRKDWN_BI],
			[AOP_BI],
			[PLCY_SD_RECUR_FLG],
			[AOP_MIN_DEDUCTIBLE],
			[WIND_PCT_DED],
			[WIND_MIN_DED],
			[AOP_MAX_DEDUCTIBLE],
			[ACCT_VALUES_ORIG],
			[FLOOD_AGG_LIMIT],
			[REINSTATEMENT_TYPE],
			[MACH_BRKDWN_SUBLIMIT],
			[MACH_BRKDWN_AGG_LIMIT],
			[BLDG_MAX],
			[BLDG_EXCH_RT],
			[CA_EQ_ACCT_VALUES_ORIG],
			[REASON_I_EXPOSED_AWAC],
			[CONTENTS_LIMIT],
			[CONTENTS_MIN],
			[MACH_BRKDWN_DED],
			[INDUSTRY_CLASS],
			[BLDG_LIMIT],
			[MACH_BRKDWN_PD],
			[FF_EFF_DT],
			[FF_EXP_DT],
			[FF_PER_CLM_AMT],
			[DAYS_TIL_PREM_DUE],
			[EXT_RPTNG_PRD],
			[OCC_FLOOD],
			[BII_EXCH_RT],
			[CONTENTS_MAX],
			[CONTENTS_EXCH_RT],
			[OCC_PART_OF],
			[OCC_ATTACH],
			[OCC_EXCH_RT],
			[MACH_BRKDWN_MAX_DED],
			[AGG_LIAB_LIMIT],
			[AGG_LIAB_PART_OF],
			[OCC_OTHER_COVERAGE],
			[AGG_LIAB_ATTACH],
			[EFF_RATE_CHANGE],
			[MACH_BRKDWN_DED_TYPE],
			[AGG_LIAB_DESC_01],
			[AGG_LIAB_DESC_02],
			[TYPE_OF_COUNT],
			[AGG_LIAB_EXCH_RT],
			[AWAC_LAYER_ALAE],
			[UL_LAYER_ALAE],
			[EQ_MIN_DED],
			[BII_MIN],
			[EQ_MAX_DED],
			[SIR_LAYER_ALAE],
			[OCC_LIMITS_PER_LOC],
			[FF_PREM],
			[DED_MIN],
			[DED_MAX],
			[PLCY_SD_FLG_6],
			[AWAC_PART_LYR],
			[FF_COMP_NM],
			[AOP_SUBLIMIT],
			[AOP_AGGREGATE_LIMIT],
			[DEDE_EXCH_RT],
			[MACH_BRKDWN_ZONE],
			[EQ_BI],
			[TIV_EXCH_RT],
			[PROP_DMG_ACCT_VALUES_ORIG],
			[AOP_DEDUCTIBLE],
			[AOP_DEDUCT_TYPE],
			[AOP_EXCH_RT],
			[AOP_PD],
			[AOP_ZONE],
			[OCC_DEFENSE_IN_OUT],
			[MACH_BRKDWN_PCT_DED],
			[EQ_OCC_LIMIT],
			[AVERAGE_RATES],
			[FF_ANN_AGG],
			[WIND_DED],
			[WIND_PD],
			[FF_PLCY_FORM],
			[PROP_DMG_EXCH_RT],
			[DIC],
			[PREMIUM_100_PCT],
			[AGG_RETENTION],
			[PREMIUM_ADJUST_FREQ],
			[FL_TX_ACCT_VALUES_ORIG],
			[OCC_RETENTION],
			[AAL],
			[MACH_BRKDWN_MIN_DED],
			[EQ_PCT_DED],
			[FL_TX_EXCH_RT],
			[AWAC_PCT],
			[MACH_BRKDWN_EXCH_RT],
			[EO_PCT],
			[REINSTATEMENT_NUMBER],
			[NON_PAY_CANCEL],
			[BII_MAX],
			[DO_PCT],
			[OCC_LIMIT],
			[BLDG_MIN],
			[OTHER_PCT],
			[OCC_LAYER_NBR],
			[OCC_DESC_1],
			[BLENDED_OTHER_DESCRIPTION],
			[OCC_COVERAGE],
			[EQ_AGG_LIMIT],
			[OCC_DESC_2],
			[EQ_DED],
			[EQ_EXCH_RT],
			[EQ_PD],
			[EQ_ZONE],
			[PER_OCC_RETENTION],
			[DED_LIMIT],
			[INFO_EXCH_RT],
			[FF_PLCY_NBR],
			[INFO],
			[MB],
			[AAL_TEXT],
			[MB_FLG],
			[NET_ONLY_FLG],
			[PLCY_SD_END_NBR],
			[PLCY_SD_CAPT],
			[RETENTION_EXCH_RT],
			[RETENTION_DEFENSE_IN_OUT],
			[RETENTION_LIMITS_PER_LOC],
			[RI_LIMIT],
			[RI_DEDUCTIBLE],
			[SIR_LIMIT],
			[SIR_TRIGGER],
			[SIR_EXCH_RT],
			[SIR_DESC_1],
			[NON_TERR_PREMIUM_100_PCT],
			[AWAC_NON_TERRORISM_PREM],
			[TOTAL_AWAC_G_LIM],
			[TOTAL_100_PCT_PREMIUM],
			[GROSS_LIMIT_USD],
			[TOTAL_100_PCT_PREMIUM_USD],
			[TOTAL_AWAC_PREMIUM_ORIG],
			[TOTAL_AWAC_PREMIUM_USD],
			[TOTAL_NBR_OF_LAYERS],
			[AWAC_PCT_TOTAL],
			[EXTRA_EXPENSE],
			[EXTRA_EXPENSE_EXCH_RT],
			[ALT_EXP_ROW],
			[LAYER_NUMBER],
			[FLOOD_BI],
			[DIC_FLG],
			[FLOOD_PCT_DED],
			[AGG_SUBLIMIT_EXCH_RT],
			[CNTNT_VAL],
			[CNTNT_VAL_USD],
			[BI_VAL],
			[BI_VALUE_USD],
			[CAEQ_VAL],
			[CAEQ_VAL_USD],
			[FL_TX_WIND_VAL],
			[FL_TX_WIND_VAL_USD],
			[CAEQ_FLG],
			[EQ_FLG],
			[FLOOD_FLG],
			[RI_EXCHANGE_RATE],
			[AGG_LIAB_DEFENSE_INOUT],
			[AGG_LIAB_EQ],
			[SIR_DESC_2],
			[AGG_SUBLIMIT_AMT],
			[AGG_SUBLIMIT_ATTACH],
			[AGG_SUBLIMIT_DEF_IN_OUT],
			[AGG_SUBLIMIT_PER_LOC],
			[TERR_PREMIUM_100_PCT],
			[TERR_EXCH_RT],
			[ACCOUNT_DESCRIPTION],
			[WIND_OCC_LIMIT],
			[WIND_AGG_LIMIT],
			[PLCY_SD_FLG_5],
			[WIND_ZONE],
			[WIND_BI],
			[WIND_MAX_DED],
			[WIND_EXCH_RT],
			[ALT_EXP_US],
			[ALT_EXPOSURE_BASE_UNITS],
			[FLOOD_OCC_LIMIT],
			[FLOOD_EXCH_RT],
			[FLOOD_PD],
			[AGG_LIAB_LIMITS_PER_LOC],
			[FLOOD_ZONE],
			[FLOOD_MIN_DED],
			[SD_ORIG_CURR],
			[AGG_LIAB_RETENTION],
			[AGG_SUBLIMIT_PART_OF],
			[AWAC_TERR_PREMIUM]
			) 
			select [BE_ID],
			[START_DATE],
			[END_DATE],
			[BE_NAME],
			[PLCY_SECT_DET_CD],
			[MSTR_PLCY_CD],
			[SIR_TRIGGER_TEXT],
			[TIV],
			[AOP_PCT_DED],
			[RATE_CHANGE],
			[BII_LIMIT],
			[FLOOD_DED],
			[FLOOD_MAX_DED],
			[LOSS_RECORD_5_YEAR_],
			[POLLUTION_CODE],
			[MACH_BRKDWN_BI],
			[AOP_BI],
			[PLCY_SD_RECUR_FLG],
			[AOP_MIN_DEDUCTIBLE],
			[WIND_PCT_DED],
			[WIND_MIN_DED],
			[AOP_MAX_DEDUCTIBLE],
			[ACCT_VALUES_ORIG],
			[FLOOD_AGG_LIMIT],
			[REINSTATEMENT_TYPE],
			[MACH_BRKDWN_SUBLIMIT],
			[MACH_BRKDWN_AGG_LIMIT],
			[BLDG_MAX],
			[BLDG_EXCH_RT],
			[CA_EQ_ACCT_VALUES_ORIG],
			[REASON_I_EXPOSED_AWAC],
			[CONTENTS_LIMIT],
			[CONTENTS_MIN],
			[MACH_BRKDWN_DED],
			[INDUSTRY_CLASS],
			[BLDG_LIMIT],
			[MACH_BRKDWN_PD],
			[FF_EFF_DT],
			[FF_EXP_DT],
			[FF_PER_CLM_AMT],
			[DAYS_TIL_PREM_DUE],
			[EXT_RPTNG_PRD],
			[OCC_FLOOD],
			[BII_EXCH_RT],
			[CONTENTS_MAX],
			[CONTENTS_EXCH_RT],
			[OCC_PART_OF],
			[OCC_ATTACH],
			[OCC_EXCH_RT],
			[MACH_BRKDWN_MAX_DED],
			[AGG_LIAB_LIMIT],
			[AGG_LIAB_PART_OF],
			[OCC_OTHER_COVERAGE],
			[AGG_LIAB_ATTACH],
			[EFF_RATE_CHANGE],
			[MACH_BRKDWN_DED_TYPE],
			[AGG_LIAB_DESC_01],
			[AGG_LIAB_DESC_02],
			[TYPE_OF_COUNT],
			[AGG_LIAB_EXCH_RT],
			[AWAC_LAYER_ALAE],
			[UL_LAYER_ALAE],
			[EQ_MIN_DED],
			[BII_MIN],
			[EQ_MAX_DED],
			[SIR_LAYER_ALAE],
			[OCC_LIMITS_PER_LOC],
			[FF_PREM],
			[DED_MIN],
			[DED_MAX],
			[PLCY_SD_FLG_6],
			[AWAC_PART_LYR],
			[FF_COMP_NM],
			[AOP_SUBLIMIT],
			[AOP_AGGREGATE_LIMIT],
			[DEDE_EXCH_RT],
			[MACH_BRKDWN_ZONE],
			[EQ_BI],
			[TIV_EXCH_RT],
			[PROP_DMG_ACCT_VALUES_ORIG],
			[AOP_DEDUCTIBLE],
			[AOP_DEDUCT_TYPE],
			[AOP_EXCH_RT],
			[AOP_PD],
			[AOP_ZONE],
			[OCC_DEFENSE_IN_OUT],
			[MACH_BRKDWN_PCT_DED],
			[EQ_OCC_LIMIT],
			[AVERAGE_RATES],
			[FF_ANN_AGG],
			[WIND_DED],
			[WIND_PD],
			[FF_PLCY_FORM],
			[PROP_DMG_EXCH_RT],
			[DIC],
			[PREMIUM_100_PCT],
			[AGG_RETENTION],
			[PREMIUM_ADJUST_FREQ],
			[FL_TX_ACCT_VALUES_ORIG],
			[OCC_RETENTION],
			[AAL],
			[MACH_BRKDWN_MIN_DED],
			[EQ_PCT_DED],
			[FL_TX_EXCH_RT],
			[AWAC_PCT],
			[MACH_BRKDWN_EXCH_RT],
			[EO_PCT],
			[REINSTATEMENT_NUMBER],
			[NON_PAY_CANCEL],
			[BII_MAX],
			[DO_PCT],
			[OCC_LIMIT],
			[BLDG_MIN],
			[OTHER_PCT],
			[OCC_LAYER_NBR],
			[OCC_DESC_1],
			[BLENDED_OTHER_DESCRIPTION],
			[OCC_COVERAGE],
			[EQ_AGG_LIMIT],
			[OCC_DESC_2],
			[EQ_DED],
			[EQ_EXCH_RT],
			[EQ_PD],
			[EQ_ZONE],
			[PER_OCC_RETENTION],
			[DED_LIMIT],
			[INFO_EXCH_RT],
			[FF_PLCY_NBR],
			[INFO],
			[MB],
			[AAL_TEXT],
			[MB_FLG],
			[NET_ONLY_FLG],
			[PLCY_SD_END_NBR],
			[PLCY_SD_CAPT],
			[RETENTION_EXCH_RT],
			[RETENTION_DEFENSE_IN_OUT],
			[RETENTION_LIMITS_PER_LOC],
			[RI_LIMIT],
			[RI_DEDUCTIBLE],
			[SIR_LIMIT],
			[SIR_TRIGGER],
			[SIR_EXCH_RT],
			[SIR_DESC_1],
			[NON_TERR_PREMIUM_100_PCT],
			[AWAC_NON_TERRORISM_PREM],
			[TOTAL_AWAC_G_LIM],
			[TOTAL_100_PCT_PREMIUM],
			[GROSS_LIMIT_USD],
			[TOTAL_100_PCT_PREMIUM_USD],
			[TOTAL_AWAC_PREMIUM_ORIG],
			[TOTAL_AWAC_PREMIUM_USD],
			[TOTAL_NBR_OF_LAYERS],
			[AWAC_PCT_TOTAL],
			[EXTRA_EXPENSE],
			[EXTRA_EXPENSE_EXCH_RT],
			[ALT_EXP_ROW],
			[LAYER_NUMBER],
			[FLOOD_BI],
			[DIC_FLG],
			[FLOOD_PCT_DED],
			[AGG_SUBLIMIT_EXCH_RT],
			[CNTNT_VAL],
			[CNTNT_VAL_USD],
			[BI_VAL],
			[BI_VALUE_USD],
			[CAEQ_VAL],
			[CAEQ_VAL_USD],
			[FL_TX_WIND_VAL],
			[FL_TX_WIND_VAL_USD],
			[CAEQ_FLG],
			[EQ_FLG],
			[FLOOD_FLG],
			[RI_EXCHANGE_RATE],
			[AGG_LIAB_DEFENSE_INOUT],
			[AGG_LIAB_EQ],
			[SIR_DESC_2],
			[AGG_SUBLIMIT_AMT],
			[AGG_SUBLIMIT_ATTACH],
			[AGG_SUBLIMIT_DEF_IN_OUT],
			[AGG_SUBLIMIT_PER_LOC],
			[TERR_PREMIUM_100_PCT],
			[TERR_EXCH_RT],
			[ACCOUNT_DESCRIPTION],
			[WIND_OCC_LIMIT],
			[WIND_AGG_LIMIT],
			[PLCY_SD_FLG_5],
			[WIND_ZONE],
			[WIND_BI],
			[WIND_MAX_DED],
			[WIND_EXCH_RT],
			[ALT_EXP_US],
			[ALT_EXPOSURE_BASE_UNITS],
			[FLOOD_OCC_LIMIT],
			[FLOOD_EXCH_RT],
			[FLOOD_PD],
			[AGG_LIAB_LIMITS_PER_LOC],
			[FLOOD_ZONE],
			[FLOOD_MIN_DED],
			[SD_ORIG_CURR],
			[AGG_LIAB_RETENTION],
			[AGG_SUBLIMIT_PART_OF],
			[AWAC_TERR_PREMIUM]
			from EDW_PREPROD.dbo.ATT_PLCY_SECT_DET_DRW
			WHERE BE_ID LIKE 'DRI_%'

		/*Gather info for etl_controller*/
			
        SET @vn_rows_processed = ROWCOUNT_BIG()
        SET @vn_last_processed_event_id = SCOPE_IDENTITY()
        SET @vdt_process_end_datetime = CURRENT_TIMESTAMP
        SELECT  @vn_max_event_id = ISNULL(@vn_last_processed_event_id,
                                         @vn_max_event_id)
                                         
		SELECT @vdt_data_datetime = (SELECT sql_date FROM etl.dbo.DAY WHERE today = 1)    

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
                ROLLBACK TRANSACTION ;
            END

        SET @vdt_process_end_datetime = CURRENT_TIMESTAMP

        SET @vs_user_message = 'Error: Loading destination_table_name between '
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

        SET @vs_user_message = ERROR_MESSAGE() ;
        SET @vn_error_severity = ERROR_SEVERITY() ;
        SET @vn_error_state = ERROR_STATE() ;

        RAISERROR ( @vs_user_message, @vn_error_severity, @vn_error_state )

    END CATCH	

