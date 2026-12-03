-- Database: SRC_LLOYDS_DB
-- Schema: SSIS
-- Procedure: usp_LLYDS_Coverage



CREATE PROCEDURE [SSIS].[usp_LLYDS_Coverage]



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
* Modified by: Pavan Modem 
* Modified on : 04/26/2017  --- As divided by 0 error in the column dLimitROE
*********************************************************************************************************/


SET NOCOUNT ON

DECLARE

@vsPrintMessage NVARCHAR(2000)=''

BEGIN TRY
SET @vsPrintMessage =  'Insert into STG_CBE_Coverage_LLYDS'

EXEC etl.audit.log_isql_etl_start  @ps_table_name = 'SSIS.usp_LLYDS_Coverage' 


TRUNCATE TABLE EDW_STAGING.dbo.STG_CBE_Coverage_LLYDS

INSERT INTO EDW_STAGING.dbo.STG_CBE_Coverage_LLYDS
(
lPOlicySectionCoverageKey
,PolicyCode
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
,ExposureAmount
,ExposureAmountUSD
,ExcessAmount
,ExcessAmountUSD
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
,SUB_PROD_COMM_PCT
,lPolicySectionKey
,LimitBasisCode
,LimitBasisDesc
,bExposureIncluded
,bIsAggregateLimit
)





SELECT
lPolicySectionCoverageKey		= PSL.lPolicySectionLimitKey,
PolicyCode						= SD.PolicyCode,
SectionCode						= SD.SectionCode,
SectionDetailCode				= SD.SectionDetailCode,
CoverageCode					= CONVERT(VARCHAR,'LC' + CONVERT(VARCHAR,PSL.lPolicySectionLimitKey)),
CoverageEndorsementNumber		= SD.SectionDetailEndorsementNumber,
CoverageName					= COALESCE(coveragetype.PolicyCoverageTypeName,'Uncoded'),
CoverageCategory				= 'INT',
CoverageType					= COALESCE(coveragetype.PolicyCoverageTypeName,'-9999'),                                                      
CoverageEndorsementStartDate	= SD.SectionDetailEndorsementStartDate,
CoverageEndorsementEndDate		= SD.SectionDetailEndorsementEndDate,
Kalido_TransactionDateTime		= SD.Kalido_TransactionDateTime,
CoverageOrigCurrency			= COALESCE(currency.OriginalCurrencyCode,'-9999'),
Deductible1Currency				= COALESCE(currency.OriginalCurrencyCode,'-9999'),
Deductible2Currency				= '-9999',---From PolicyLimits
PremiumRate						= '0',--CONVERT(VARCHAR,PS.dSectionPremiumROE),--From PS
Premium							= '0',
PremiumUSD						= '0',--can this be obtained from polcysection
ExchangeRate					= CASE WHEN PSL.dLimitROE !=Cast (0 as  Decimal(18,2)) THEN CONVERT(VARCHAR,CAST(1/PSL.dLimitROE AS DECIMAL(18,7)))  ELSE CONVERT(VARCHAR,CAST(0 AS DECIMAL(18,7)))  END,--can be obtained from policylimit
RatingBasisAmount				= '0',
LimitAmount						= COALESCE(CONVERT(VARCHAR,CAST(PSL.dLimit AS Decimal(18,2))),'0'),--from policylimit
LimitAmountUSD					= CASE WHEN PSL.dLimitROE !=Cast (0 as  Decimal(18,2))  THEN COALESCE(CONVERT(VARCHAR,CAST((PSL.dLimit/PSL.dLimitROE) AS Decimal(18,2))),'0') ELSE CONVERT(VARCHAR,CAST(0 AS DECIMAL(18,7))) END,--from policylimit
ExposureAmount					= COALESCE(CONVERT(VARCHAR,CAST(PSL.dExposureT AS Decimal(18,2))),'0'),--from policylimit
ExposureAmountUSD				= CASE WHEN PSL.dLimitROE !=Cast (0 as  Decimal(18,2)) THEN COALESCE(CONVERT(VARCHAR,CAST((PSL.dExposureT/PSL.dLimitROE) AS Decimal(18,2))),'0') ELSE CONVERT(VARCHAR,CAST(0 AS DECIMAL(18,7))) END,--from policylimit
ExcessAmount					= COALESCE(CONVERT(VARCHAR,CAST(PSL.dExcessOf AS Decimal(18,2))),'0'),--from policylimit
ExcessAmountUSD					= CASE WHEN PSL.dLimitROE !=Cast (0 as  Decimal(18,2)) THEN COALESCE(CONVERT(VARCHAR,CAST((PSL.dExcessOf/PSL.dLimitROE) AS Decimal(18,2))),'0')  ELSE CONVERT(VARCHAR,CAST(0 AS DECIMAL(18,7))) END,--from policylimit
Deductible1						= COALESCE(CONVERT(VARCHAR,CAST(PSL.dDeductible AS Decimal(18,2))),'0'),--from policylimit
Deductible1USD					= CASE WHEN PSL.dLimitROE !=Cast (0 as  Decimal(18,2)) THEN COALESCE(CONVERT(VARCHAR,CAST((PSL.dDeductible/PSL.dLimitROE) AS Decimal(18,2))),'0')  ELSE CONVERT(VARCHAR,CAST(0 AS DECIMAL(18,7))) END,--from policylimit
Deductible2						= '0',--from policylimit
Deductible2USD					= '0',--from policylimit 
COV_FLG_1						= NULL,--CASE bPeril WHEN -1 THEN 'Peril' ELSE 'Not Peril' END,
COV_FLG_2						= NULL,
COV_FLG_3						= NULL,
COV_NBR_1						= NULL,
COV_EXT_CD_1					= 'Uncoded',
COV_EXT_CD_2					= 'Uncoded',
COV_EXT_DT_1					= P.DateRecieved,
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
COV_ProductCode					= SD.ProductCode,
COV_POLL_CD						= NULL,
COV_IND_CLASS					= NULL,
NJ_SURPLUS						= NULL, 
AUDITABLE						= NULL,
ADMITTED						= 'Uncoded',
EXEMPT							= NULL, 
SUB_PROD_COMM_PCT				= NULL,
lPolicySectionKey				= SD.lPolicySectionKey,
LimitBasisCode					= TOL.scode,
LimitBasisDesc					= TOL.sTypeOfLimitBasis,
bExposureIncluded				= PSL.bExposureIncluded,
bIsAggregateLimit				= CASE WHEN TOL.sTypeOfLimitBasis LIKE '%Aggregate%' THEN 1 ELSE 0 END----1=Aggregate,2=Per Occurence

FROM EDW_Staging.dbo.STG_CBE_Policy_LLYDS P
JOIN EDW_Staging.dbo.STG_CBE_SectionDetail_LLYDS SD
ON P.lPolicyKey=SD.lPolicyKey
JOIN SRC_LLOYDS_DB.dbo.PolicySection PS
ON PS.lPolicySectionKey=SD.lPolicySectionKey
JOIN SRC_LLOYDS_DB.dbo.PolicySectionLimit PSL
ON PS.lPolicySectionKey=PSL.lPolicySectionKey
LEFT JOIN EDW_Staging.dbo.STG_CBE_POLICYCOVERAGETYPE_LLYDS coveragetype
ON PSL.lTypeOfCoverageKey=coveragetype.lTypeOfCoverageKey
LEFT JOIN EDW_Staging.dbo.STG_CBE_OriginalCurrency_LLYDS currency
ON PSL.lSLLimitCcyKey=currency.lcurrencykey
LEFT JOIN SRC_Lloyds_DB.dbo.TypeOfLimitBasis TOL
ON PSL.lSLTypeOfLimitBasisKey=TOL.lTypeOfLimitBasisKey
WHERE PSL.lPolicySectionLimitKey != 15479--BETWEEN 15479 AND 15480

/*********************************************
Find information from PolicyLimits
to calculate deductibles
Get Info associated with Maximum and Minimum Deductibles for a PolicySection
Create temp table


SELECT lPolicySectionKey,CONVERT(VARCHAR,dDeductible) AS Deductible,
CONVERT(VARCHAR,CONVERT(NUMERIC(18,2),(dDeductibleROE*dDeductible))) AS DeductibleUSD,
COALESCE(currency.OriginalCurrencyCode,'-9999') AS DeductibleCurrency,
ROW_NUMBER() OVER(PARTITION BY lPolicySectionKey ORDER BY CONVERT(NUMERIC(18,2),(dDeductible*dDeductibleROE)) ASC) AS RowNumMin,
ROW_NUMBER() OVER(PARTITION BY lPolicySectionKey ORDER BY CONVERT(NUMERIC(18,2),(dDeductible*dDeductibleROE)) DESC) AS RowNumMax
INTO #PolicySectionDeductibles
FROM SRC_LLOYDS_DB.dbo.PolicySectionLimit PSL
LEFT JOIN EDW_Staging.dbo.STG_CBE_OriginalCurrency_LLYDS currency
ON PSL.lDeductibleCurrencykey=currency.lCurrencyKey
WHERE bexposureincluded=-1
AND dDeductible <> 0 AND dDeductible IS NOT NULL

/**********************************
Create index to speed up join if the nnumber of records go high
**********************************/

CREATE UNIQUE CLUSTERED INDEX idx ON #PolicySectionDeductibles(lPolicySectionKey,RowNumMax)

/****************************************************
Update Information in Coverage Staging
****************************************************/
/********************
Update Max Deductible
********************/

UPDATE Cov
SET Deductible1Currency			= Ded.DeductibleCurrency,---From PolicyLimits
Deductible1						= Ded.Deductible,--from policylimit
Deductible1USD					= Ded.DeductibleUSD--from policylimit
FROM
EDW_STAGING.dbo.STG_CBE_Coverage_LLYDS Cov
JOIN #PolicySectionDeductibles Ded
ON Ded.lPolicySectionKey=Cov.lPolicySectionKey
WHERE RowNumMin=1

/************************
Update Min Deductible
************************/

UPDATE Cov
SET Deductible2Currency			= Ded.DeductibleCurrency,---From PolicyLimits
Deductible2						= Ded.Deductible,--from policylimit
Deductible2USD					= Ded.DeductibleUSD--from policylimit
FROM
EDW_STAGING.dbo.STG_CBE_Coverage_LLYDS Cov
JOIN #PolicySectionDeductibles Ded
ON Ded.lPolicySectionKey=Cov.lPolicySectionKey
WHERE --RowNumMax<>RowNumMin
RowNumMax=1
*********************************************/



EXEC etl.audit.log_isql_etl_end @ps_table_name = 'SSIS.usp_LLYDS_Coverage' 

END TRY

BEGIN CATCH
EXEC etl.dbo.usp_SSIS_Raise_Error_Message @vsPrintMessage
END CATCH

SET NOCOUNT OFF

END































