-- Database: SRC_LLOYDS_DB
-- Schema: SSIS
-- Procedure: usp_LLYDS_RI_Coverage



CREATE PROCEDURE [SSIS].[usp_LLYDS_RI_Coverage]



AS

BEGIN

/**********************************************************************************************************
* SP Name:usp_DRW_Coverage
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
SET @vsPrintMessage =  'Insert into STG_CBE_Coverage_LLYDS_RI'



TRUNCATE TABLE EDW_STAGING.dbo.STG_CBE_Coverage_LLYDS_RI

INSERT INTO EDW_STAGING.dbo.STG_CBE_Coverage_LLYDS_RI
           (--lPolicySectionCoverageKey,--make identity for now
           lPolicySectionKey,PolicyCode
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
           ,SUB_PROD_COMM_PCT)





SELECT
--lPolicySectionCoverageKey		= RLP.r3_n_3_values_key,--make identity column for now
lPolicySectionKey				= PS.lPolicySectionKey,
PolicyCode						= PS.PolicyCode,
SectionCode						= PS.SectionCode,
SectionDetailCode				= PS.SectionDetailCode,
CoverageCode					= CONVERT(VARCHAR,'LRIC' + CONVERT(VARCHAR,RLP.r3_n_3_values_key)),
CoverageEndorsementNumber		= PS.SectionDetailEndorsementNumber,
CoverageName					= CONVERT(VARCHAR(200),'Lloyds Ceded Coverage'),
CoverageCategory				= 'INT',
CoverageType					= CONVERT(VARCHAR(20),'Reinsurance'),                                                      
CoverageEndorsementStartDate	= PS.SectionDetailEndorsementStartDate,
CoverageEndorsementEndDate		= PS.SectionDetailEndorsementEndDate,
Kalido_TransactionDateTime		= PS.Kalido_TransactionDateTime,
CoverageOrigCurrency			= PS.OriginalCurrency,
Deductible1Currency				= '-9999',---From PolicyLimits
Deductible2Currency				= '-9999',---From PolicyLimits
PremiumRate						= '.0000000',--From PS
Premium							= '0',--can this be obtained from the PolicySection?
PremiumUSD						= '0',--can this be obtained from polcysection
ExchangeRate					= '0',--can be obtained from policylimit
RatingBasisAmount				= '0',
LimitAmount						= COALESCE(CAST(RLP.r3_a_val1 AS DECIMAL(18,2)), '0'),--from policylimits
LimitAmountUSD					= COALESCE(CAST((RLP.r3_a_val1/RLP.r3_p_roe) AS DECIMAL(18,2)), '0'),--from policylimits,--from policylimit
Deductible1						= '0',--from policylimit
Deductible1USD					= '0',--from policylimit
Deductible2						= '0',--from policylimit
Deductible2USD					= '0',--from policylimit 
COV_FLG_1						= NULL,--CASE bPeril WHEN -1 THEN 'Peril' ELSE 'Not Peril' END,
COV_FLG_2						= NULL,
COV_FLG_3						= NULL,
COV_NBR_1						= NULL,
COV_EXT_CD_1					= 'Uncoded',
COV_EXT_CD_2					= 'Uncoded',
COV_EXT_DT_1					= '01/01/1900',
COV_EXT_DT_2					= '01/01/1900',
COV_EXT_DT_3					= '01/01/1900',
COV_EXT_DT_4					= '01/01/1900',
COV_EXT_NBR_1					= NULL,
COV_EXT_NBR_2					= NULL,
COV_EXT_NBR_3					= NULL,
COV_EXT_NBR_4					= NULL,
COV_EXT_NBR_5					= NULL,
COV_EXT_NBR_6					= NULL,
COV_NARTVE						= NULL,
COV_EXT_REF_1					= NULL,
COV_EXT_REF_2					= NULL,	
COV_ProductCode					= PS.ProductCode,---For now
COV_POLL_CD						= NULL,
COV_IND_CLASS					= NULL,
NJ_SURPLUS						= NULL, 
AUDITABLE						= NULL,
ADMITTED						= 'Uncoded',
EXEMPT							= NULL, 
SUB_PROD_COMM_PCT				= NULL


--select COUNT(*)
FROM
(
SELECT	a.r3_n_3_values_key,a.r3_n_omr, a.r3_a_val1,
a.r3_c_ccy, a.r3_p_roe
FROM 
r3_3_values a 
WHERE  a.r3_c_val = 52 
)RLP
JOIN EDW_Staging.dbo.STG_CBE_SectionDetail_LLYDS_RI PS
ON PS.lPolicySectionKey=RLP.r3_n_omr


/***************************************
For now till richard fixes r3_n_3_values_key
which is currently set to 0
**************************************/

UPDATE EDW_STAGING.dbo.STG_CBE_Coverage_LLYDS_RI
SET CoverageCode=CONVERT(VARCHAR,'LRIC' + CONVERT(VARCHAR,lPolicySectionCoverageKey))





   



END TRY

BEGIN CATCH
EXEC etl.dbo.usp_SSIS_Raise_Error_Message @vsPrintMessage
END CATCH

SET NOCOUNT OFF

END


























