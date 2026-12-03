-- Database: SRC_LLOYDS_DB
-- Schema: SSIS
-- Procedure: usp_LLYDS_RI_Att_Cov_LLYDS






CREATE PROCEDURE [SSIS].[usp_LLYDS_RI_Att_Cov_LLYDS]



AS

BEGIN

/**********************************************************************************************************
* SP Name:usp_LLYDS_RI_Att_Cov_LLYDS
* Parameters: None
*			
*  
* Purpose:	Conversion SP for d:\Lloyds\13_RI_ATT_COV_LLYDS.sql
*              
* 
*			
* Created By: rmotiani
* Created On: 07/24/2009
* Modified by:

*********************************************************************************************************/


SET NOCOUNT ON

DECLARE

@vsPrintMessage NVARCHAR(2000)=''

BEGIN TRY

EXEC etl.audit.log_isql_etl_start  @ps_table_name = 'SSIS.usp_LLYDS_RI_Att_Cov_LLYDS'


SET @vsPrintMessage = 'delete existing RI Lloyds rows from [ATT_COV_EDW] ...'
DELETE FROM EDW_PREPROD.dbo.ATT_COV_LLYDS WHERE [BE_ID] LIKE 'LRI%'

INSERT into EDW_PREPROD.dbo.ATT_COV_LLYDS(
BE_ID, 
START_DATE, 
END_DATE, 
BE_NAME, 
COV_CD, 
MSTR_PLCY_CD,
PLCY_SECT_DET_CD,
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
COV_DED2_USD,
POLICY_CODE)
SELECT 
CoverageCode as BE_ID, 
[START_DATE]	= '1753-01-01 00:00:00.000',
[END_DATE]		= '9999-12-31 00:00:00.000',
CoverageName, 
CoverageCode, 
CoverageCode as MSTR_PLCY_CD,
SectionDetailCode,
CoverageEndorsementNumber, 
CoverageType, 
CoverageCategory, 
Deductible1, 
Premium, 
Deductible1Currency, 
Deductible1USD, 
ExchangeRate, 
COV_FLG_1, 
COV_FLG_3, 
COV_EXT_CD_1, 
COV_EXT_CD_2, 
NJ_SURPLUS, 
AUDITABLE, 
ADMITTED, 
EXEMPT, 
SUB_PROD_COMM_PCT, 
CoverageEndorsementStartDate, 
CoverageEndorsementEndDate, 
LimitAmount, 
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
CoverageOrigCurrency,  
RatingBasisAmount, 
COV_EXT_NBR_4, 
COV_EXT_REF_1, 
Deductible2, 
Deductible2Currency, 
PremiumUSD, 
PremiumRate, 
COV_EXT_NBR_1, 
LimitAmountUSD, 
Deductible2USD,
PolicyCode
FROM EDW_STAGING.dbo.STG_CBE_Coverage_LLYDS_RI

EXEC etl.audit.log_isql_etl_end  @ps_table_name = 'SSIS.usp_LLYDS_RI_Att_Cov_LLYDS' 


END TRY

-- select count(0) from EDW_PREPROD.dbo.ATT_COV_EDWEND TRY

BEGIN CATCH
EXEC etl.dbo.usp_SSIS_Raise_Error_Message @vsPrintMessage
END CATCH

SET NOCOUNT OFF

END


















