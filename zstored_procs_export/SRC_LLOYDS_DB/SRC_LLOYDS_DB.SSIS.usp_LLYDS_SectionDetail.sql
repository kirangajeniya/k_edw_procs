-- Database: SRC_LLOYDS_DB
-- Schema: SSIS
-- Procedure: usp_LLYDS_SectionDetail


CREATE PROCEDURE [SSIS].[usp_LLYDS_SectionDetail]



AS

BEGIN

/**********************************************************************************************************
* SP Name:usp_DRW_SectionDetail
* Parameters: None
*			
*  
* Purpose:	Conversion SP for d:\Darwin\07_SECTIONDETAIL.sql




*              
* 
*			
* Created By: rmotiani
* Created On: 07/24/2009
* Modified by:
*
*
* KB 20150826 Added CASE statement for master policy original currency selection.
* CD 20200403 EDW-4478: Added PLCY_SD_CAPT
*
* 2022-06-20	Sonal Pathak	SD-181230 Start populating Total_AWAC_Prem_Orig, Total_AWAC_Prem_USD, Total_100_prem, and Total_100_Prem_USD fields
*********************************************************************************************************/


SET NOCOUNT ON

DECLARE

@vsPrintMessage NVARCHAR(2000)=''

BEGIN TRY



SET @vsPrintMessage =  'Truncating Section Detail...'


TRUNCATE TABLE EDW_STAGING.dbo.STG_CBE_SectionDetail_LLYDS


SET @vsPrintMessage =  'Populating Section Detail'


;WITH CTE_SectionPremiumSum AS
(
	SELECT ps.lPolicySectionKey,
		WRITTEN_PREMIUM_ORIG                        = SUM(CASE WHEN SD.SectionStatus='VOID' OR SD.SectionStatus LIKE 'Quote%' OR SD.SectionStatus ='Declined'THEN 0 ELSE CAST(((ISNULL(PS.dActualSignedLinePC, PS.dActualEstimatedLinePC)/100)  * (COALESCE(PL.dTotalRatedPremium100,0))) AS DECIMAL(22,2)) END),
		WRITTEN_PREMIUM_USD                         = SUM(CASE WHEN SD.SectionStatus='VOID' OR SD.SectionStatus LIKE 'Quote%' OR SD.SectionStatus ='Declined'THEN 0  ELSE CAST(((ISNULL(PS.dActualSignedLinePC, PS.dActualEstimatedLinePC)/(PL.dLiabilityPremiumROE*100))  * (COALESCE(PL.dTotalRatedPremium100,0))) AS DECIMAL(22,2)) END),
		WRITTEN_PREMIUM_ORIG_CENTPERCENT            = SUM(CASE WHEN SD.SectionStatus='VOID' OR SD.SectionStatus LIKE 'Quote%' OR SD.SectionStatus ='Declined'THEN 0  ELSE CAST(((COALESCE(PL.dTotalRatedPremium100,0))) AS DECIMAL(22,2)) END),
		WRITTEN_PREMIUM_USD_CENTPERCENT             = SUM(CASE WHEN SD.SectionStatus='VOID' OR SD.SectionStatus LIKE 'Quote%' OR SD.SectionStatus ='Declined'THEN 0  ELSE CAST(((1/PL.dLiabilityPremiumROE)  * (COALESCE(PL.dTotalRatedPremium100,0))) AS DECIMAL(22,2)) END)
	FROM EDW_Staging.dbo.STG_CBE_Section_LLYDS SD
	INNER JOIN SRC_LLOYDS_DB.dbo.PolicySection PS
	ON SD.lPolicySectionKey=PS.lPolicySectionKey
	INNER JOIN SRC_LLOYDS_DB.dbo.PolicyLiability PL
	ON PL.lPolicySectionKey = SD.lPolicySectionKey
	INNER JOIN SRC_LLOYDS_DB.dbo.PolicyActivity PA
	ON PA.lPolicyActivityKey=PS.lPolicyActivityKey
	group by ps.lPolicySectionKey
)
INSERT INTO EDW_STAGING.dbo.STG_CBE_SectionDetail_LLYDS
(
PolicyCode,						
SectionCode,						
SectionDetailCode,					
SectionDetailName,					
SectionDetailEndorsementNumber,	
SectionDetailEndorsementStartDate, 
SectionDetailEndorsementEndDate,	
ProductCode,						
LOBCode,
LOBName,							
PUCCode,							
PLCY_SD_RSK_LOC_CD,				
PLCY_SD_AREA_2_CD,					
PLCY_SD_AREA_3_CD,					
PLCY_SD_GEO_CLASS_CD,				
ProductGroup_SectionCode,			
Kalido_TransactionDateTime,		
OriginalCurrency,					
Aggregate_Liability_Limit,			
Aggregate_Liability_PartOf,		
Aggregate_Liability_Attach,		
Aggregate_Liability_Defense_InOut,	
AGG_Retention,						
Occurrence_Limit,					
Occurrence_PartOf,					
Occurrence_Attachment,				
Occurrence_ExchangeRate,			
Occurrence_Defense_InOut,			
Total_AWAC_Prem_Orig,				
Total_AWAC_Prem_USD,
Total_100_prem,
Total_100_Prem_USD,
lPolicySectionKey,
lOriginalPolicySectionKey,
lPolicyActivityKey,
lPolicyKey,
lPolicyFolderKey,
SectionPremium,
SectionPremium100,
SectionPremiumUSD,
SectionExchangeRate,
Written_Premium_Update_Day_,
SectionStatus,
sSectionReference,
PLCY_SD_RSK_LOC_NAME,			
PLCY_SD_AREA_2_NAME,				
PLCY_SD_AREA_3_NAME,
lTypeOfSectionKey,
PLCY_SD_CAPT


)
SELECT 
PolicyCode								= P.PolicyCode,
SectionCode								= S.SectionCode,--original policy section key
SectionDetailCode						= CONVERT(VARCHAR,'LSD' + CONVERT(VARCHAR,PS.lOriginalPolicySectionKey)),--original policy section key
--SectionDetailCode						= CONVERT(VARCHAR,'LSD' + replace(S.SectionCode,'LS','')) + CONVERT(VARCHAR,PS.lOriginalPolicySectionKey),--original policy section key
--SectionDetailCode						= CONVERT(VARCHAR,'LSD' + convert(varchar,p.lPolicyKey) +replace(S.SectionCode,'LS','') ),--original policy section key

--replace(p.PolicyCode,'L','') + CONVERT(VARCHAR,ps.lOriginalPolicySectionKey),
SectionDetailName						= CONVERT(VARCHAR(200),sSectionDescription),
SectionDetailEndorsementNumber			= P.PolicyEndorsementNumber,
SectionDetailEndorsementStartDate		= COALESCE(NULLIF(CONVERT(VARCHAR(200), PS.dtSectionPeriodFrom,101),''),'01/01/1900'),
SectionDetailEndorsementEndDate			= COALESCE(NULLIF(CONVERT(VARCHAR(200), ISNULL(PS.dtCancelSectionDate,PS.dtSectionPeriodTo),101),''),'01/01/1900'),
ProductCode								= COALESCE(product.ProductCode,'-9999'), -- check
LOBCode									= COALESCE(lob.LineOfBusinessCode,'-9999'), -- check
LOBName									= COALESCE(lob.LineOfBusinessName,'Uncoded'),---added for populating this column in Financials
PUCCode									= ISNULL(puc.PUCCode,'-9999'), -- check
PLCY_SD_RSK_LOC_CD						= COALESCE(Region.RegionCode,'-9999'),
PLCY_SD_AREA_2_CD						= COALESCE(Country.CountryCode,'-9999'),
PLCY_SD_AREA_3_CD						= COALESCE(state.statecode,'-9999'),
PLCY_SD_GEO_CLASS_CD					= '-9999',--'NAMR' in Darwin,
ProductGroup_SectionCode				= COALESCE(productgroup.SectionCode,'-9999'), -- check
Kalido_TransactionDateTime				= P.MasterEndorsementStartDate,
OriginalCurrency						= CASE
											WHEN COALESCE(tmpol.sTypeOfMasterPolicy,'-9999') LIKE 'MASTER%'
												THEN COALESCE(sectionCurrency.OriginalCurrencyCode,'-9999')
											ELSE COALESCE(limitsCurrency.OriginalCurrencyCode,'-9999')
											END,---Limit Currency,
Aggregate_Liability_Limit				= '0',--For Now
Aggregate_Liability_PartOf				= '0',--For Now
Aggregate_Liability_Attach				= '0',--For Now
Aggregate_Liability_Defense_InOut		= '0',--For Now
AGG_Retention							= '0',--For Now
Occurrence_Limit						= '0',--For Now
Occurrence_PartOf						= '0',--For Now
Occurrence_Attachment					= '0',--For Now
Occurrence_ExchangeRate					= '0',--For Now
Occurrence_Defense_InOut				= '0',--For Now
Total_AWAC_Prem_Orig					= ISNULL(CONVERT(VARCHAR(20),SectionSum.WRITTEN_PREMIUM_ORIG), '0'),
Total_AWAC_Prem_USD						= ISNULL(CONVERT(VARCHAR(20),SectionSum.WRITTEN_PREMIUM_USD), '0'),
Total_100_prem							= ISNULL(CONVERT(VARCHAR(20),SectionSum.WRITTEN_PREMIUM_ORIG_CENTPERCENT), '0'),
Total_100_Prem_USD						= ISNULL(CONVERT(VARCHAR(20),SectionSum.WRITTEN_PREMIUM_USD_CENTPERCENT), '0'),
lPolicySectionKey						= PS.lPolicySectionKey,
--lPolicySectionKey						= checksum(convert(varchar,p.lPolicyKey) +replace(S.SectionCode,'LS','') ),
lOriginalPolicySectionKey				= PS.lOriginalPolicySectionKey,
lPolicyActivityKey						= PS.lPolicyActivityKey,
lPolicyKey								= PS.lPolicyKey,
lPolicyFolderKey						= PS.lPolicyFolderKey,
SectionPremium							= CONVERT(NUMERIC(18,2),(dTotalRatedPremium*dWrittenLinePC)/100),
SectionPremium100						= dTotalRatedPremium,
SectionPremiumUSD						= CONVERT(NUMERIC(18,2),((dTotalRatedPremium*dWrittenLinePC)/(PS.dSectionPremiumROE*100))),			
SectionExchangeRate						= CONVERT(NUMERIC(18,8),dSectionPremiumROE),
Written_Premium_Update_Day_substring	= SUBSTRING(P.MasterEndorsementStartDate,7,4) + 'M' + SUBSTRING(P.MasterEndorsementStartDate,1,2) + 'D' + SUBSTRING(P.MasterEndorsementStartDate,4,2),
SectionStatus							= S.SectionStatus,
sSectionReference						= PS.sSectionReference,
PLCY_SD_RSK_LOC_NAME					= COALESCE(Region.RegionName,'Uncoded'),
PLCY_SD_AREA_2_NAME						= COALESCE(Country.CountryName,'Uncoded'),
PLCY_SD_AREA_3_NAME						= COALESCE(state.StateName,'Uncoded'),
lTypeOfSectionKey						= PS.lTypeOfSectionKey,
PLCY_SD_CAPT							= CASE tpe.sdescription WHEN 'EXCESS' THEN 'Excess' WHEN 'PRIMARY' THEN 'Primary' ELSE tpe.sdescription END

FROM EDW_Staging.dbo.STG_CBE_Policy_LLYDS P
	JOIN SRC_LLOYDS_DB.dbo.PolicySection PS
ON PS.lPolicyActivityKey=P.lPolicyActivityKey

	LEFT JOIN SRC_LLOYDS_DB.dbo.PolicyActivity PA
ON PS.lPolicyActivityKey = PA.lPolicyActivityKey
	LEFT JOIN [SRC_LLOYDS_DB].[dbo].[TypeOfPrimaryExcess] tpe 
ON PA.lPrimaryExcessKey = tpe.lTypeOfPrimaryExcessKey

	JOIN EDW_Staging.dbo.STG_CBE_Section_LLYDS S---JOIN with Section excludes void sections
ON S.lPolicySectionKey=PS.lPolicySectionKey

LEFT JOIN SRC_LLOYDS_DB.dbo.PolicyFolder pf 
	ON pf.lPolicyFolderKey = p.lPolicyFolderKey
LEFT JOIN SRC_LLOYDS_DB.dbo.TypeOfMasterPolicy tmpol 
	ON tmpol.lTypeOfMasterPolicyKey = pf.lTypeOfMasterPolicyKey

LEFT JOIN EDW_Staging.dbo.STG_CBE_Product_LLYDS product
	ON PS.lTypeOfReportingLayerKey=product.lTypeOfReportingLayerKey
LEFT JOIN EDW_Staging.dbo.STG_CBE_ProductGroup_LLYDS productgroup
	ON  PS.lTypeOfSectionKey=productgroup.lTypeOfSectionKey
	AND PS.lSubdivisionKey=productgroup.lSubdivisionKey
LEFT JOIN EDW_Staging.dbo.STG_CBE_LineOfBusiness_LLYDS lob
	ON PS.lTypeOfSectionKey=lob.lTypeOfSectionKey
LEFT JOIN EDW_Staging.dbo.STG_CBE_PUC_LLYDS puc
	ON PS.lTypeOfOccupancyKey=puc.lTypeOfOccupancyKey

LEFT JOIN EDW_Staging.dbo.STG_CBE_OriginalCurrency_LLYDS limitsCurrency
	ON PS.lPSLimitCcyKey=limitsCurrency.lCurrencyKey

LEFT JOIN EDW_Staging.dbo.STG_CBE_OriginalCurrency_LLYDS sectionCurrency
	ON PS.lPolicySectionCurrencyKey=sectionCurrency.lCurrencyKey

LEFT JOIN EDW_Staging.dbo.STG_CBE_DomicileState_LLYDS state
	ON PS.lStateKey=state.lStateKey
LEFT JOIN EDW_Staging.dbo.STG_CBE_DomicileRegion_LLYDS Region 
	ON PS.lRegionKey=Region.lRegionKey
LEFT JOIN EDW_Staging.dbo.STG_CBE_DomicileCountry_LLYDS Country
	ON Country.lCountrykey =  PS.lTypeOfGeographicAreaKey
LEFT JOIN CTE_SectionPremiumSum as SectionSum
	ON PS.lPolicySectionKey = SectionSum.lPolicySectionKey


END TRY

BEGIN CATCH
EXEC etl.dbo.usp_SSIS_Raise_Error_Message @vsPrintMessage
END CATCH

SET NOCOUNT OFF

END

