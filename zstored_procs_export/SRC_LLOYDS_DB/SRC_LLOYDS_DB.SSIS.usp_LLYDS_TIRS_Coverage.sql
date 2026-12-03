-- Database: SRC_LLOYDS_DB
-- Schema: SSIS
-- Procedure: usp_LLYDS_TIRS_Coverage













CREATE PROCEDURE [SSIS].[usp_LLYDS_TIRS_Coverage]



AS

BEGIN

/**********************************************************************************************************
* SP Name:usp_LLYDS_TIRS_Coverage
* Parameters: None
*			
*  
* Purpose:	Conversion SP for d:\Darwin\08_COVERAGE.sql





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
SET @vsPrintMessage =  'Insert into TIRS_STG_CBE_Coverage_LLYDS'



TRUNCATE TABLE EDW_STAGING.dbo.TIRS_STG_CBE_Coverage_LLYDS

INSERT INTO EDW_STAGING.dbo.TIRS_STG_CBE_Coverage_LLYDS
           (lPolicySectionCoverageKey,PolicyCode
           ,SectionCode
           ,SectionDetailCode
           ,CoverageCode
           ,CoverageEndorsementNumber
           ,CoverageName
           ,CoverageCategory
           ,CoverageType
           ,CoverageEndorsementStartDate
           ,CoverageEndorsementEndDate
           ,Kalido_TransactionDateTime
           ,CoverageOrigCurrency
           ,Deductible1Currency
           ,Deductible2Currency
           ,PremiumRate
           ,Premium
           ,PremiumUSD
           ,ExchangeRate
           ,RatingBasisAmount
           ,LimitAmount
           ,LimitAmountUSD
           ,Deductible1
           ,Deductible1USD
           ,Deductible2
           ,Deductible2USD
           ,COV_FLG_1
           ,COV_FLG_2
           ,COV_FLG_3
           ,COV_NBR_1
           ,COV_EXT_CD_1
           ,COV_EXT_CD_2
           ,COV_EXT_DT_1
           ,COV_EXT_DT_2
           ,COV_EXT_DT_3
           ,COV_EXT_DT_4
           ,COV_EXT_NBR_1
           ,COV_EXT_NBR_2
           ,COV_EXT_NBR_3
           ,COV_EXT_NBR_4
           ,COV_EXT_NBR_5
           ,COV_EXT_NBR_6
           ,COV_NARTVE
           ,COV_EXT_REF_1
           ,COV_EXT_REF_2
           ,COV_ProductCode
           ,COV_POLL_CD
           ,COV_IND_CLASS
           ,NJ_SURPLUS
           ,AUDITABLE
           ,ADMITTED
           ,EXEMPT
           ,SUB_PROD_COMM_PCT,lPolicySectionKey)





SELECT
lPolicySectionCoverageKey		= PSL.lPolicySectionLimitKey,
PolicyCode						= SD.PolicyCode,
SectionCode						= SD.SectionCode,
SectionDetailCode				= SD.SectionDetailCode,
CoverageCode					= CONVERT(VARCHAR,'LC' + CONVERT(VARCHAR,PSL.lPolicySectionLimitKey)),
CoverageEndorsementNumber		= 0,
CoverageName					= COALESCE(coveragetype.PolicyCoverageTypeName,'Uncoded'),
CoverageCategory				= 'INT',
CoverageType					= COALESCE(coveragetype.PolicyCoverageTypeName,'-9999'),                                                      
CoverageEndorsementStartDate	= '1/1/1900',
CoverageEndorsementEndDate		= '1/1/1900',
Kalido_TransactionDateTime		= SD.Kalido_TransactionDateTime,
CoverageOrigCurrency			= COALESCE(currency.OriginalCurrencyCode,'-9999'),
Deductible1Currency				= COALESCE(currency.OriginalCurrencyCode,'-9999'),
Deductible2Currency				= '-9999',---From PolicyLimits
PremiumRate						= '0',--CONVERT(VARCHAR,PS.dSectionPremiumROE),--From PS
Premium							= '0',
PremiumUSD						= '0',--can this be obtained from polcysection
ExchangeRate					= CONVERT(VARCHAR,PSL.dLimitROE),--can be obtained from policylimit
RatingBasisAmount				= '0',
LimitAmount						= COALESCE(CONVERT(VARCHAR,CAST(PSL.dExposureT AS Decimal(18,2))),'0'),--from policylimit
LimitAmountUSD					= COALESCE(CONVERT(VARCHAR,CAST((PSL.dExposureT/PSL.dLimitROE) AS Decimal(18,2))),'0'),--from policylimit
Deductible1						= COALESCE(CONVERT(VARCHAR,CAST(PSL.dDeductible AS Decimal(18,2))),'0'),--from policylimit
Deductible1USD					= COALESCE(CONVERT(VARCHAR,CAST((PSL.dDeductible/PSL.dLimitROE) AS Decimal(18,2))),'0'),--from policylimit
Deductible2						= '0',--from policylimit
Deductible2USD					= '0',--from policylimit 
COV_FLG_1						= NULL,--CASE bPeril WHEN -1 THEN 'Peril' ELSE 'Not Peril' END,
COV_FLG_2						= NULL,
COV_FLG_3						= NULL,
COV_NBR_1						= NULL,
COV_EXT_CD_1					= 'Uncoded',
COV_EXT_CD_2					= 'Uncoded',
COV_EXT_DT_1					= SD.DateReceived,
COV_EXT_DT_2					= COALESCE(CONVERT(VARCHAR,PS.dtEntered,101),'01/01/1900'),
COV_EXT_DT_3					= COALESCE(CONVERT(VARCHAR,PS.dtQuoteIssued,101),'01/01/1900'),
COV_EXT_DT_4					= '01/01/1900',
COV_EXT_NBR_1					= NULL,
COV_EXT_NBR_2					= NULL,
COV_EXT_NBR_3					= NULL,
COV_EXT_NBR_4					= NULL,
COV_EXT_NBR_5					= NULL,
COV_EXT_NBR_6					= NULL,
COV_NARTVE						= NULL,--LEFT(PSC.sAdditionalNotes,1200),---Source length is 1500
COV_EXT_REF_1					= NULL,
COV_EXT_REF_2					= NULL,	
COV_ProductCode					= P.DIV_CD,
COV_POLL_CD						= NULL,
COV_IND_CLASS					= NULL,
NJ_SURPLUS						= NULL, 
AUDITABLE						= NULL,
ADMITTED						= 'Uncoded',
EXEMPT							= NULL, 
SUB_PROD_COMM_PCT				= NULL,
lPolicySectionKey				= SD.lPolicySectionKey


FROM EDW_Staging.dbo.TIRS_STG_CBE_Contract_LLYDS P
JOIN EDW_Staging.dbo.TIRS_STG_CBE_ContractSection_LLYDS SD
ON P.lPolicyKey=SD.lPolicyKey
JOIN SRC_LLOYDS_DB.dbo.PolicySection PS
ON PS.lPolicySectionKey=SD.lPolicySectionKey
JOIN SRC_LLOYDS_DB.dbo.PolicySectionLimit PSL
ON PS.lPolicySectionKey=PSL.lPolicySectionKey
LEFT JOIN EDW_Staging.dbo.STG_CBE_POLICYCOVERAGETYPE_LLYDS coveragetype
ON PSL.lTypeOfCoverageKey=coveragetype.lTypeOfCoverageKey
LEFT JOIN EDW_Staging.dbo.STG_CBE_OriginalCurrency_LLYDS currency
ON PSL.lSLLimitCcyKey=currency.lcurrencykey

END TRY

BEGIN CATCH
EXEC etl.dbo.usp_SSIS_Raise_Error_Message @vsPrintMessage
END CATCH

SET NOCOUNT OFF

END


























