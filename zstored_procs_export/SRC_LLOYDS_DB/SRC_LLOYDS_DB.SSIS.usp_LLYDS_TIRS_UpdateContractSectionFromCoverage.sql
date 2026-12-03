-- Database: SRC_LLOYDS_DB
-- Schema: SSIS
-- Procedure: usp_LLYDS_TIRS_UpdateContractSectionFromCoverage






CREATE PROCEDURE [SSIS].[usp_LLYDS_TIRS_UpdateContractSectionFromCoverage]



AS

BEGIN

/**********************************************************************************************************
* SP Name:usp_LLYDS_TIRS_UpdatePolicySectionFromCoverage
* Parameters: None
*			
*  
* Purpose:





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



UPDATE SD
SET 
[REINSTMT_FREE]  = CASE CoverageType WHEN 'Informational ' THEN cov_flg_1 ELSE NULL END,
[REINSTMT_NBR_ALLWD] = CASE CoverageType WHEN 'Informational ' THEN cov_flg_2 ELSE NULL END
FROM  EDW_Staging.dbo.TIRS_STG_CBE_ContractSection_LLYDS SD
JOIN EDW_Staging.dbo.TIRS_STG_CBE_Coverage_LLYDS COV
ON COV.lPolicySectionKey=SD. lPolicySectionKey   
WHERE COV.CoverageType = 'Informational'

UPDATE SD
SET 
[SEC_OCC_LMT_AMT] = CASE CoverageType WHEN 'Occurrence' THEN Deductible1 ELSE '0' END
,
[SEC_OCC_LMT_AWAC_AMT] = CASE CoverageType WHEN 'Occurrence' THEN LimitAmount ELSE '0' END,
[RTN_AMT] = CASE CoverageType WHEN 'Occurrence' THEN COV_EXT_NBR_1 ELSE NULL END ,
[LYR_CD] = CASE CoverageType WHEN 'Occurrence' THEN isnull(COV_EXT_NBR_5 ,'-9999') ELSE '0' END ,
[SEC_OCC_LMT_DESC] = CASE CoverageType WHEN 'Occurrence' THEN COV_EXT_REF_1 ELSE NULL END
-- select Deductible1,*
FROM  EDW_Staging.dbo.TIRS_STG_CBE_ContractSection_LLYDS SD
JOIN EDW_Staging.dbo.TIRS_STG_CBE_Coverage_LLYDS COV
ON COV.lPolicySectionKey=SD. lPolicySectionKey   
WHERE COV.CoverageType = 'Occurrence'

UPDATE SD
SET
[PREM_ADJ_FREQ_CD] = CASE CoverageType WHEN 'Premium' THEN isnull(cov_flg_1,'-9999') ELSE NULL END
FROM  EDW_Staging.dbo.TIRS_STG_CBE_ContractSection_LLYDS SD
JOIN EDW_Staging.dbo.TIRS_STG_CBE_Coverage_LLYDS COV
ON COV.lPolicySectionKey=SD. lPolicySectionKey   
WHERE COV.CoverageType = 'Premium'




END TRY

BEGIN CATCH
EXEC etl.dbo.usp_SSIS_Raise_Error_Message @vsPrintMessage
END CATCH

SET NOCOUNT OFF

END



















