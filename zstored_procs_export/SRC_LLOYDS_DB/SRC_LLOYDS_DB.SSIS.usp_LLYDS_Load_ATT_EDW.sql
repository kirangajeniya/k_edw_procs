-- Database: SRC_LLOYDS_DB
-- Schema: SSIS
-- Procedure: usp_LLYDS_Load_ATT_EDW


CREATE PROCEDURE [SSIS].[usp_LLYDS_Load_ATT_EDW]
AS

 /*****************************************************************************
  **   Name:		ssis.usp_LLYDS_Load_ATT_EDW
  **   Desc:		
  **   Tables:	edw_preprod.dbo.att_plcy_edw
  **               
  **
  **    Date:		      Author:            Description:
  **    ----------    ------------       ----------------------------
  **    06/15/2010    Ferdinand Gacer    Initial creation.
  **    07/28/2010    rmotiani           Added Leader columns  
  **    06/03/2015    Robert Mc Gonigle  Moved code that effects EDW_PREPROD.dbo.ATT_PLCY_EDW
  **                                     from edw_preprod.dbo.usp_lloyds_post_build
  **                                     to this proc for easier maintenance.
  **                                     AccuRev 1454, INC0210119, CCB #5163.						
  **    12/12/2017    Tom Pickrell       Change policy_subproduct update to exclude Websure policies
  **	11/29/2023	  Subodh K			 SD-249673 Set Maintenance Period 
  ******************************************************************************/
 
BEGIN
	
	SET NOCOUNT ON
	DECLARE @vsPrintMessage NVARCHAR(2000)='',@vsSQL AS NVARCHAR(MAX)


BEGIN TRY
       
       EXEC etl.audit.log_isql_etl_start  @ps_table_name = 'SSIS.usp_LLYDS_Load_ATT_EDW'
       
       
       set @vsPrintMessage='Insert into ATT EDW Tables' 
--Populate Map_Policy_Direct with LLYDS record 

           
/***************************
Delete Lloyds Data
***************************/


IF EXISTS (SELECT TOP 1 1 FROM EDW_PREPROD.dbo.ATT_MSTR_PLCY_EDW
WHERE BE_ID LIKE 'L%')

BEGIN

DELETE FROM EDW_PREPROD.dbo.ATT_MSTR_PLCY_EDW
WHERE BE_ID LIKE 'L%'

END

INSERT INTO EDW_PREPROD.dbo.ATT_MSTR_PLCY_EDW
(BE_ID, 	START_DATE, 	END_DATE, 	BE_NAME, 	MSTR_PLCY_CD )
SELECT 
 BE_ID,
 START_DATE,
 END_DATE,
 BE_NAME,
 MSTR_PLCY_CD
FROM EDW_PREPROD.dbo.ATT_MSTR_PLCY_LLYDS llyds
WHERE llyds.be_id <> '$NOOID'

/*************************
ATT_PLCY_EDW
*************************/
---Add new Lloyds specific columns: rmotiani 07/28/2010

IF NOT exists (select * from EDW_PREPROD.dbo.syscolumns WHERE id=object_id('EDW_PREPROD.dbo.ATT_PLCY_EDW') and name='LLOYDS_LEADER1_CD')
ALTER TABLE EDW_PREPROD.dbo.ATT_PLCY_EDW ADD LLOYDS_LEADER1_CD VARCHAR(50)

IF NOT exists (select * from EDW_PREPROD.dbo.syscolumns WHERE id=object_id('EDW_PREPROD.dbo.ATT_PLCY_EDW') and name='LLOYDS_LEADER1_DESC')
ALTER TABLE EDW_PREPROD.dbo.ATT_PLCY_EDW ADD LLOYDS_LEADER1_DESC VARCHAR(200)

IF NOT exists (select * from EDW_PREPROD.dbo.syscolumns WHERE id=object_id('EDW_PREPROD.dbo.ATT_PLCY_EDW') and name='LLOYDS_LEADER2_CD')
ALTER TABLE EDW_PREPROD.dbo.ATT_PLCY_EDW ADD LLOYDS_LEADER2_CD VARCHAR(50)

IF NOT exists (select * from EDW_PREPROD.dbo.syscolumns WHERE id=object_id('EDW_PREPROD.dbo.ATT_PLCY_EDW') and name='LLOYDS_LEADER2_DESC')
ALTER TABLE EDW_PREPROD.dbo.ATT_PLCY_EDW ADD LLOYDS_LEADER2_DESC VARCHAR(200)

IF NOT exists (select * from EDW_PREPROD.dbo.syscolumns WHERE id=object_id('EDW_PREPROD.dbo.ATT_PLCY_EDW') and name='PLCY_LIMIT')
ALTER TABLE EDW_PREPROD.dbo.ATT_PLCY_EDW ADD PLCY_LIMIT VARCHAR(200)


IF NOT exists (select * from EDW_PREPROD.dbo.syscolumns WHERE id=object_id('EDW_PREPROD.dbo.ATT_PLCY_EDW') and name='PLCY_CURR_CD')
ALTER TABLE EDW_PREPROD.dbo.ATT_PLCY_EDW ADD PLCY_CURR_CD VARCHAR(200)

IF NOT exists (select * from EDW_PREPROD.dbo.syscolumns WHERE id=object_id('EDW_PREPROD.dbo.ATT_PLCY_EDW') and name='PLCY_EXCESS')
ALTER TABLE EDW_PREPROD.dbo.ATT_PLCY_EDW ADD PLCY_EXCESS VARCHAR(200)

IF NOT exists (select * from EDW_PREPROD.dbo.syscolumns WHERE id=object_id('EDW_PREPROD.dbo.ATT_PLCY_EDW') and name='PLCY_EXPOSURE')
ALTER TABLE EDW_PREPROD.dbo.ATT_PLCY_EDW ADD PLCY_EXPOSURE VARCHAR(200)

IF NOT exists (select * from EDW_PREPROD.dbo.syscolumns WHERE id=object_id('EDW_PREPROD.dbo.ATT_PLCY_EDW') and name='PLCY_DEDUCTIBLE')
ALTER TABLE EDW_PREPROD.dbo.ATT_PLCY_EDW ADD PLCY_DEDUCTIBLE VARCHAR(200)


IF NOT exists (select * from EDW_PREPROD.dbo.syscolumns WHERE id=object_id('EDW_PREPROD.dbo.ATT_PLCY_EDW') and name='PLCY_LIMIT_EXCH_RATE')
ALTER TABLE EDW_PREPROD.dbo.ATT_PLCY_EDW ADD PLCY_LIMIT_EXCH_RATE VARCHAR(200)

IF NOT exists (select * from EDW_PREPROD.dbo.syscolumns WHERE id=object_id('EDW_PREPROD.dbo.ATT_PLCY_EDW') and name='PLCY_LIMIT_USD')
ALTER TABLE EDW_PREPROD.dbo.ATT_PLCY_EDW ADD PLCY_LIMIT_USD VARCHAR(200)

IF NOT exists (select * from EDW_PREPROD.dbo.syscolumns WHERE id=object_id('EDW_PREPROD.dbo.ATT_PLCY_EDW') and name='PLCY_EXCESS_USD')
ALTER TABLE EDW_PREPROD.dbo.ATT_PLCY_EDW ADD PLCY_EXCESS_USD VARCHAR(200)

IF NOT exists (select * from EDW_PREPROD.dbo.syscolumns WHERE id=object_id('EDW_PREPROD.dbo.ATT_PLCY_EDW') and name='PLCY_EXPOSURE_USD')
ALTER TABLE EDW_PREPROD.dbo.ATT_PLCY_EDW ADD PLCY_EXPOSURE_USD VARCHAR(200)
IF NOT exists (select * from EDW_PREPROD.dbo.syscolumns WHERE id=object_id('EDW_PREPROD.dbo.ATT_PLCY_EDW') and name='PLCY_DEDUCTIBLE_USD')
ALTER TABLE EDW_PREPROD.dbo.ATT_PLCY_EDW ADD PLCY_DEDUCTIBLE_USD VARCHAR(200)



IF EXISTS (SELECT TOP 1 1 FROM EDW_PREPROD.dbo.ATT_PLCY_EDW
WHERE BE_ID LIKE 'L%')

BEGIN

DELETE FROM EDW_PREPROD.dbo.ATT_PLCY_EDW
WHERE BE_ID LIKE 'L%'

END

--CREATE NEW COLUMNS




SET @vsSQL=

'

INSERT INTO EDW_PREPROD.dbo.ATT_PLCY_EDW
	(
	BE_ID, 
	START_DATE, 
	END_DATE, 
	BE_NAME, 
	PLCY_CD, 
	MSTR_PLCY_CD, 
	PLCY_ENDRSMNT_NUM, 
	PLCY_NBR, 
	PLCY_RENEW_OF, 
	LAST_UPDT_DT, 
	AWAC_PCT_SHARE, 
	COMM_P_1, 
	INCEPT__1, 
	EXP__1, 
	WRTTN_DT, 
	PLCY_ADMITTED_FLAG, 
	RECVD_DT, 
	BOUND_DT, 
	QUOTE_DT, 
	PENDLIT_DT, 
	ICP, 
	ICP_FLAG, 
	US_BUSINESS_TYPE, 
	US_BUSINESS_TYPE_FLAG, 
	UW__1, 
	ADR_LEVEL, 
	PGM_POL_REVENUE, 
	PGM_, 
	PGM_SECONDARY_CODE, 
	POL_COUNT_TYPE, 
	POL_COUNT_NUMBER, 
	POLICY_SOURCE, 
	POLICY_SUBPRODUCT, 
	PGM_PROGRAM_MANAGER, 
	DR, 
	DR_PUBLICFLAG,	
	DR_REINSURANCEONLY, 
	DR_SUBDEFENSEIVO, 
	DR_SOURCE, 
	DR_SUBPROGRAM, 
	DR_TYPEOFORG, 
	DR_TYPEOFORGID, 
	DR_SIDEADIC, 
	DR_ASPN, 
	DR_CORECRAFT, 
	DR_GOALGROUP, 
	DR_PLANGROUP, 
	DR_LINEOFBUSINESS, 
	DR_LEADGROUP, 
	DR_STATUSCOMMENTS, 
	DR_SUBMISSIONID,
	DRSubAWProductLine,
	ACTUARIAL_LOB,
	geniusexpiringpolicynum,
	POLICY_HAS_SUBJECTIVITIES,
	SUBMARKETCAP,
	SUBTOTALASSETS,
	SUBTOTALREVENUE,
	SUBNYFTZCLASS,
	SUBNYFTZCODE,
	SURPLUS_LINES_CONTACT_NAME,
	SURPLUS_LINES_AGENCY_NAME,
	SURPLUS_LINES_ADDRESS_1,
	SURPLUS_LINES_ADDRESS_2,
	SURPLUS_LINES_CITY,
	SURPLUS_LINES_STATE,
	SURPLUS_LINES_ZIP_CODE,
	SURPLUS_LINES_LICENSE_NUMBER,
	SURPLUS_LINES_NJ_TRX_NUMBER,
	SURPLUS_LINES_NH_EMP_ID_NUMBER,
	LLOYDS_LEADER1_CD,
	LLOYDS_LEADER1_DESC,
	LLOYDS_LEADER2_CD,
	LLOYDS_LEADER2_DESC,
	PLCY_LIMIT,
	PLCY_CURR_CD,
	PLCY_EXCESS,
	PLCY_EXPOSURE,
	PLCY_DEDUCTIBLE,
	PLCY_LIMIT_EXCH_RATE,	PLCY_LIMIT_USD,	PLCY_EXCESS_USD,	PLCY_EXPOSURE_USD,	PLCY_DEDUCTIBLE_USD
	
	)


SELECT 

	BE_ID, 
	START_DATE, 
	END_DATE, 
	BE_NAME, 
	PLCY_CD, 
	MSTR_PLCY_CD, 
	PLCY_ENDRSMNT_NUM, 
	PLCY_NBR, 
	PLCY_RENEW_OF, 
	LAST_UPDT_DT, 
	AWAC_PCT_SHARE, 
	COMM_P_1, 
	INCEPT__1, 
	EXP__1, 
	WRTTN_DT, 
	PLCY_ADMITTED_FLAG, 
	RECVD_DT, 
	BOUND_DT, 
	QUOTE_DT, 
	PENDLIT_DT, 
	ICP, 
	ICP_FLAG, 
	US_BUSINESS_TYPE, 
	US_BUSINESS_TYPE_FLAG, 
	UW__1, 
	ADR_LEVEL, 
	PGM_POL_REVENUE, 
	PGM_, 
	PGM_SECONDARY_CODE, 
	POL_COUNT_TYPE, 
	POL_COUNT_NUMBER, 
	POLICY_SOURCE, 
	POLICY_SUBPRODUCT, 
	PGM_PROGRAM_MANAGER, 
	DR, 
	DR_PUBLICFLAG,	
	DR_REINSURANCEONLY, 
	DR_SUBDEFENSEIVO, 
	DR_SOURCE, 
	DR_SUBPROGRAM, 
	DR_TYPEOFORG, 
	DR_TYPEOFORGID, 
	DR_SIDEADIC, 
	DR_ASPN, 
	DR_CORECRAFT, 
	DR_GOALGROUP, 
	DR_PLANGROUP, 
	DR_LINEOFBUSINESS, 
	DR_LEADGROUP, 
	DR_STATUSCOMMENTS, 
	DR_SUBMISSIONID,
	DRSubAWProductLine,
	ACTUARIAL_LOB,
	geniusexpiringpolicynum,
	POLICY_HAS_SUBJECTIVITIES,
	SUBMARKETCAP,
	SUBTOTALASSETS,
	SUBTOTALREVENUE,
	SUBNYFTZCLASS,
	SUBNYFTZCODE,
	SURPLUS_LINES_CONTACT_NAME,
	SURPLUS_LINES_AGENCY_NAME,
	SURPLUS_LINES_ADDRESS_1,
	SURPLUS_LINES_ADDRESS_2,
	SURPLUS_LINES_CITY,
	SURPLUS_LINES_STATE,
	SURPLUS_LINES_ZIP_CODE,
	SURPLUS_LINES_LICENSE_NUMBER,
	SURPLUS_LINES_NJ_TRX_NUMBER,
	SURPLUS_LINES_NH_EMP_ID_NUMBER,
	LLOYDS_LEADER1_CD,
	LLOYDS_LEADER1_DESC,
	LLOYDS_LEADER2_CD,
	LLOYDS_LEADER2_DESC,
	PLCY_LIMIT,
	PLCY_CURR_CD,
	PLCY_EXCESS,
	PLCY_EXPOSURE,
	PLCY_DEDUCTIBLE,
	PLCY_LIMIT_EXCH_RATE,	PLCY_LIMIT_USD,	PLCY_EXCESS_USD,	PLCY_EXPOSURE_USD,	PLCY_DEDUCTIBLE_USD
	
	FROM EDW_PREPROD.dbo.ATT_PLCY_LLYDS
	
'

EXEC(@vsSQL)









--Populate EDW with SECTION LLYDS
--ALTER TABLE EDW_PREPROD.dbo.ATT_PLCY_SECT_EDW ALTER COLUMN BE_ID VARCHAR(30)

SET @vsPrintMessage = 'INSERT INTO   ATT_PLCY_SECT_EDW   ...'


IF EXISTS (SELECT TOP 1 1 FROM EDW_PREPROD.dbo.ATT_PLCY_SECT_EDW
WHERE BE_ID LIKE 'L%')

BEGIN

DELETE FROM EDW_PREPROD.dbo.ATT_PLCY_SECT_EDW
WHERE BE_ID LIKE 'L%'

END



INSERT INTO EDW_PREPROD.dbo.ATT_PLCY_SECT_EDW  
(  BE_ID  ,  START_DATE  ,   END_DATE  ,   BE_NAME  ,   PLCY_SECT_CD  ,   MSTR_PLCY_CD  ,   SECT_STAT  ,   SECT_TYPE   )
SELECT
  BE_ID  			,
  START_DATE  	,
  END_DATE  		,
  BE_NAME  		,
  PLCY_SECT_CD  	,
  MSTR_PLCY_CD  	,
  SECT_STAT  		,
  SECT_TYPE  		
FROM EDW_PREPROD  .  dbo  .  ATT_PLCY_SECT_Llyds   Llyds
WHERE Llyds.BE_ID <> '$NOOID'



---Populate EDW with SECTION DETAILS LLYDS 

--ALTER TABLE EDW_PREPROD.[dbo].ATT_PLCY_SECT_DET_EDW 
--	ALTER COLUMN BE_ID VARCHAR(30)
IF EXISTS (SELECT TOP 1 1 FROM EDW_PREPROD.dbo.ATT_PLCY_SECT_DET_EDW
WHERE BE_ID LIKE 'L%')

BEGIN

DELETE FROM EDW_PREPROD.dbo.ATT_PLCY_SECT_DET_EDW
WHERE BE_ID LIKE 'L%'

END



INSERT INTO [EDW_PREPROD].[dbo].[ATT_PLCY_SECT_DET_EDW]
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
SELECT [BE_ID],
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
FROM [EDW_PREPROD].[dbo].[ATT_PLCY_SECT_DET_LLYDS]
 
 
---Populate EDW with COVERAGE LLYDS 
 
--ALTER TABLE EDW_PREPROD.dbo.ATT_COV_EDW ALTER COLUMN BE_ID VARCHAR(30)

IF EXISTS (SELECT TOP 1 1 FROM EDW_PREPROD.dbo.ATT_COV_EDW
WHERE BE_ID LIKE 'L%')

BEGIN

DELETE FROM EDW_PREPROD.dbo.ATT_COV_EDW
WHERE BE_ID LIKE 'L%'

END



INSERT INTO EDW_PREPROD.dbo.ATT_COV_EDW (
BE_ID, 
START_DATE, 
END_DATE, 
BE_NAME, 
COV_CD, 
MSTR_PLCY_CD, 
COV_ENDRSMT_NUM, 
COV_TYPE, 
COV_CAT, 
COV_DED1, 
COV_PREM, 
DED1_CURR, 
COV_DED1_USD, 
COV_EXCH_RT, 
COV_FLG_1, 
COV_FLG_3, 
COV_EXT_CD_1, 
COV_EXT_CD_2, 
NJ_SURPLUS, 
AUDITABLE, 
ADMITTED, 
EXEMPT, 
SUBPROD_COMMISSION_PCT, 
COV_START_DT, 
COV_END_DT, 
COV_LIMIT_AMT, 
COV_FLG_2, 
COV_NBR_1, 
COV_EXT_DT_1, 
COV_EXT_DT_2, 
COV_EXT_DT_3, 
COV_EXT_DT_4, 
COV_EXT_NBR_2, 
COV_EXT_NBR_3, 
COV_EXT_NBR_5, 
COV_EXT_NBR_6, 
COV_EXT_REF_2, 
COV_NARTVE, 
COV_ORIG_CURR, 
COV_RTNG_BASIS_AMT, 
COV_EXT_NBR_4, 
COV_EXT_REF_1, 
COV_DED2, 
DED2_CURR, 
COV_PREM_USD, 
COV_PREM_RT, 
COV_EXT_NBR_1, 
COV_LIMIT_USD, 
COV_DED2_USD
)
SELECT
BE_ID, 
START_DATE, 
END_DATE, 
BE_NAME, 
COV_CD, 
MSTR_PLCY_CD, 
COV_ENDRSMT_NUM, 
COV_TYPE, 
COV_CAT, 
COV_DED1, 
COV_PREM, 
DED1_CURR, 
COV_DED1_USD, 
COV_EXCH_RT, 
COV_FLG_1, 
COV_FLG_3, 
COV_EXT_CD_1, 
COV_EXT_CD_2, 
NJ_SURPLUS, 
AUDITABLE, 
ADMITTED, 
EXEMPT, 
SUBPROD_COMMISSION_PCT, 
COV_START_DT, 
COV_END_DT, 
COV_LIMIT_AMT, 
COV_FLG_2, 
COV_NBR_1, 
COV_EXT_DT_1, 
COV_EXT_DT_2, 
COV_EXT_DT_3, 
COV_EXT_DT_4, 
COV_EXT_NBR_2, 
COV_EXT_NBR_3, 
COV_EXT_NBR_5, 
COV_EXT_NBR_6, 
COV_EXT_REF_2, 
COV_NARTVE, 
COV_ORIG_CURR, 
COV_RTNG_BASIS_AMT, 
COV_EXT_NBR_4, 
COV_EXT_REF_1, 
COV_DED2, 
DED2_CURR, 
COV_PREM_USD, 
COV_PREM_RT, 
COV_EXT_NBR_1, 
COV_LIMIT_USD, 
COV_DED2_USD
FROM EDW_PREPROD.dbo.ATT_COV_LLYDS



--
-- Start of code moved from EDW_PREPROD.dbo.usp_lloyds_post_build
--

        -- correct uncoded brokerage specialty
        -- tq 2-MAY-2012
                UPDATE  attp
                SET     US_BUSINESS_TYPE = bs.USBusinessType ,
                        US_BUSINESS_TYPE_FLAG = bs.USBusinessFlag
                FROM    EDW_PREPROD.dbo.ATT_PLCY_EDW attp
                        INNER JOIN EDW_PREPROD.dbo.MAP_POLICY_DIRECT mpd ON mpd.MSTR_PLCY_CD = attp.MSTR_PLCY_CD
                        INNER JOIN EDW_Staging.dbo._US_Brokerage_Specialty bs ON bs.PolicyNumber = attp.PLCY_NBR COLLATE database_default
                WHERE   BRCH_GRP_NAME = 'USA'
                        AND US_BUSINESS_TYPE IS NULL


        /* Tom Quinn 13-Mar-2012
         TIV Updates in regular EDW
         from lookup Table */
        
                UPDATE  sd
                SET     TIV_EXCH_RT = CASE ob.TIVROE WHEN 0 THEN 0 ELSE CAST(1/ob.TIVROE AS NUMERIC(38,7)) END ,
                        TIV = ob.TIVOrig
				-- select mpd.PLCY_NBR,mpd.PLCY_SECT_DET,sd.be_id,TIV,TIV_EXCH_RT,mpd.MSTR_PLCY_CD_2,sd.MSTR_PLCY_CD , ob.TIVOrig, ob.TIVROE,sd.start_date,PLCY_SECT_DET_CD ,mpd.MSTR_PLCY_CD,sd.MSTR_PLCY_CD
                FROM    EDW_PREPROD.dbo.MAP_POLICY_DIRECT mpd
                        LEFT OUTER JOIN EDW_PREPROD.dbo.ATT_PLCY_SECT_DET_EDW sd ON mpd.PLCY_SECT_DET = sd.be_id
                        INNER JOIN ( SELECT DISTINCT
                                            p.sPolicyReference AS PLCY_NBR ,
                                            TIVCCY = C.SCCY ,
                                            TIVROE = dTreatyProRataAccountROE ,
                                            TIVOrig = NTSITIV ,
                                            TIVUSD = NTSITIV
                                            / dTreatyProRataAccountROE
                                     FROM   SRC_LLOYDS_DB.dbo.PolicySection PS
                                            JOIN SRC_LLOYDS_DB.dbo.PolicyActivity PA ON PA.lPolicyActivityKey = PS.lPolicyActivityKey
                                            JOIN SRC_LLOYDS_DB.dbo.Policy P ON P.lActivePolicyActivityKey = PA.lPolicyActivityKey
                                            LEFT JOIN SRC_LLOYDS_DB.dbo.Currency C ON C.LCURRENCYKEY = PS.lTreatyProRataAccountCurrencyKey
                                     WHERE  C.SCCY IS NOT NULL
                                   ) ob ON ob.PLCY_NBR = mpd.PLCY_NBR COLLATE database_default
                WHERE   1 = 1
                        AND ( ob.TIVOrig IS NOT NULL
                              OR ob.TIVROE IS NOT NULL
                            )
                        AND PLCY_SECT_DET <> '$NOOID'
		
		/* END TIV Updates in regular EDW*/	  
		     
		--Update EDW_PREPROD.dbo.ATT_PLCY_EDW table with General Warranty expiry date for open box policies
		
                DROP TABLE EDW_STAGING.dbo.MAP_OB_WI_DATES

                SELECT DISTINCT
                        LEFT([sSectionReference], 10) COLLATE Latin1_General_CI_AI AS PLCY_NBR ,
                        [dtGeneralWarrantyExpiryDate] EXP_DATE_GEN_WARRANTIES
                INTO    EDW_STAGING.dbo.MAP_OB_WI_DATES
                FROM    [SRC_LLOYDS_DB].[dbo].[PolicySection]
                WHERE   [dtGeneralWarrantyExpiryDate] IS NOT NULL

		-- update att plcy table  
                UPDATE  attp
                SET     EXP_DATE_GEN_WARRANTIES = wid.EXP_DATE_GEN_WARRANTIES
                FROM    EDW_PREPROD.dbo.ATT_PLCY_EDW attp
                        INNER JOIN EDW_STAGING.dbo.MAP_OB_WI_DATES wid ON attp.PLCY_NBR = wid.PLCY_NBR COLLATE database_default

-- OB Program Indicator
                UPDATE  attp
                SET     PGM_PROGRAM_MANAGER = LTRIM(RTRIM(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(CASE
                                                              WHEN mm.policytype = 'Master'
                                                              THEN mm.ASSRD_LEGAL_NM
                                                              ELSE ISNULL(xx.ASSRD_LEGAL_NM,
                                                              mm.ASSRD_LEGAL_NM)
                                                              END, ' INC', ''),
                                                              ' lineslip', ''),
                                                              ' LIMITED', ''),
                                                              ' 2013', ''),
                                                              ' 2014', ''),
                                                              ' 2012', ''),
                                                              ' 2015', ''),
                                                              ' 2016', ''),
                                                              ' 2017', ''),
                                                              ' LTD', ''),
                                                              ' line-slip', ''),
                                                              ' pph', ''),
                                                              ' SRL', ''),
                                                              ' MASTER', ''),
                                                              ' UNDERWRITING',
                                                              ''), ' BINDER',
                                                              ''), ' LLOYD''S',
                                                              ''), ' USA', '')))
                FROM    ( SELECT DISTINCT
                                    plcy_nbr ,
                                    ASSRD_LEGAL_NM ,
                                    ASSRD_CD ,
                                    policytype ,
                                    masterpolicy
                          FROM      EDW_PREPROD.dbo.LOOKUP_binder lkp
                                    INNER JOIN EDW_PREPROD.dbo.MAP_POLICY_DIRECT mpd ON mpd.PLCY_NBR = lkp.policynumber
                                                              AND lkp.source = 'openbox'
                        ) mm
                        LEFT OUTER JOIN ( SELECT DISTINCT
                                                    plcy_nbr ,
                                                    ASSRD_LEGAL_NM ,
                                                    ASSRD_CD ,
                                                    policytype ,
                                                    masterpolicy
                                          FROM      EDW_PREPROD.dbo.LOOKUP_binder lkp
                                                    INNER JOIN EDW_PREPROD.dbo.MAP_POLICY_DIRECT mpd ON mpd.PLCY_NBR = lkp.policynumber
                                                              AND lkp.source = 'openbox'
                                                              AND policytype like 'Master%'
                                        ) xx ON xx.plcy_nbr = mm.masterpolicy
                        INNER JOIN EDW_PREPROD.dbo.ATT_PLCY_EDW attp ON mm.plcy_nbr = attp.PLCY_NBR
                WHERE   attp.PGM_PROGRAM_MANAGER IS NULL

-- sub product updates
                UPDATE  att
                SET     POLICY_SUBPRODUCT = lkp.POLICY_SUBPRODUCT--,
                FROM    EDW_PREPROD.dbo.ATT_PLCY_EDW att
                        INNER JOIN edw_preprod.dbo.map_policy_direct map ON map.MSTR_PLCY_CD = att.MSTR_PLCY_CD
                        INNER JOIN edw_preprod.dbo.LOOKUP_SUBPRODUCT lkp ON lkp.LOB_CD = map.PLCY_LOB_CD
                WHERE   att.POLICY_SUBPRODUCT IS NULL
                        AND att.POLICY_SOURCE not in ('Dragon','Genius','Websure')
                        AND lkp.LOB_CD NOT IN ( 'AV52', 'AVHL', 'AVLB' )
                        AND map.PLCY_PROD_DEPT_CD NOT IN ( 'aval', 'avas', 'avga' )

                UPDATE  att
                SET     POLICY_SUBPRODUCT = lkp.POLICY_SUBPRODUCT--,
                FROM    EDW_PREPROD.dbo.ATT_PLCY_EDW att
                        INNER JOIN edw_preprod.dbo.map_policy_direct map ON map.MSTR_PLCY_CD = att.MSTR_PLCY_CD
                        INNER JOIN edw_preprod.dbo.LOOKUP_SUBPRODUCT lkp ON lkp.LOB_CD = map.PLCY_LOB_CD
                WHERE   att.POLICY_SUBPRODUCT <> lkp.POLICY_SUBPRODUCT
                        AND att.POLICY_SOURCE not in ('Dragon','Genius','Websure')
                        AND lkp.LOB_CD NOT IN ( 'AV52', 'AVHL', 'AVLB' )
                        AND map.PLCY_PROD_DEPT_CD NOT IN ( 'aval', 'avas', 'avga' )

                UPDATE  att
                SET     POLICY_SUBPRODUCT = 'Aviation'
                FROM    EDW_PREPROD.dbo.ATT_PLCY_EDW att
                        INNER JOIN edw_preprod.dbo.map_policy_direct map ON map.MSTR_PLCY_CD = att.MSTR_PLCY_CD
                WHERE   att.POLICY_SOURCE NOT IN ('Dragon','Websure')
                        AND PLCY_LOB_CD IN ( 'AV52', 'AVHL', 'AVLB' )
                        AND map.PLCY_PROD_DEPT_CD IN ( 'aval', 'avas', 'avga' )

-- sub product updates ENDS

-- OB General Warranty Expiry Date for Onshore Construction policies

				UPDATE  attp
				SET     EXP_DATE_GEN_WARRANTIES = PS.dtProjectCompletionDate
				FROM    SRC_LLOYDS_DB..PolicyFolder F
						INNER JOIN SRC_LLOYDS_DB..Policy P ON F.lPolicyFolderKey = P.lPolicyFolderKey--
						INNER JOIN SRC_LLOYDS_DB..PolicyActivity PA ON P.lActivePolicyActivityKey = PA.lPolicyActivityKey
						INNER JOIN SRC_LLOYDS_DB..PolicySection PS ON PA.lPolicyActivityKey = PS.lPolicyActivityKey
																	  AND PA.lPrimarySectionKey = PS.lPolicySectionKey
						INNER JOIN SRC_LLOYDS_DB..EntityInstanceStates EIS ON EIS.lInstanceKey = P.lActivePolicyActivityKey
						INNER JOIN SRC_LLOYDS_DB..EntitystateMembers ESM ON ESM.lEntityStateMemberKey = EIS.lEntityStateMemberKey
						INNER JOIN SRC_LLOYDS_DB..Typeofreportinglayer TR ON PA.lTypeOfReportingLayerKey = TR.lTypeOfReportingLayerKey
						INNER JOIN EDW_PREPROD.dbo.ATT_PLCY_EDW attp ON attp.PLCY_NBR = P.sPolicyReference COLLATE Latin1_General_CI_AI
				WHERE   1 = 1
						AND dtProjectCompletionDate IS NOT NULL
						AND EIS.lEntityKey = 611;

-- OB General Warranty Expiry Date ENDS

--
-- End of code moved from EDW_PREPROD.dbo.usp_lloyds_post_build
--

--Code Begin SD-249673 Set Maintenance Period 
				UPDATE attp
				SET attp.MaintenancePeriod = ps.nMaintenancePeriod
				FROM    [SRC_LLOYDS_DB].[dbo].[PolicySection] ps
					INNER JOIN EDW_PREPROD.dbo.ATT_PLCY_EDW attp ON attp.PLCY_NBR = LEFT(ps.[sSectionReference], 10) COLLATE Latin1_General_CI_AI
--code end  SD-249673 Set Maintanance period code end 

EXEC etl.audit.log_isql_etl_end  @ps_table_name = 'SSIS.usp_LLYDS_Load_ATT_EDW' 

 
END TRY

BEGIN CATCH
EXEC etl.dbo.usp_SSIS_Raise_Error_Message @vsPrintMessage
END CATCH

SET NOCOUNT OFF

END

