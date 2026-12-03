-- Database: SRC_LLOYDS_DB
-- Schema: SSIS
-- Procedure: usp_LLYDS_RI_SectionDetail






CREATE PROCEDURE [SSIS].[usp_LLYDS_RI_SectionDetail]



AS

BEGIN

/**********************************************************************************************************
* SP Name:usp_DRW_RI_SectionDetail
* Parameters: None
*			
*  
* Purpose:	Conversion SP for d:\Darwin\07_RI_SECTIONDETAIL.sql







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

SET @vsPrintMessage= 'Truncating STG_CBE_SectionDetail_LLYDS_RI'

TRUNCATE TABLE EDW_Staging.dbo.STG_CBE_SectionDetail_LLYDS_RI

SET @vsPrintMessage= 'Inserting into STG_CBE_SectionDetail_LLYDS_RI'

INSERT INTO EDW_Staging.dbo.STG_CBE_SectionDetail_LLYDS_RI

(

	lPolicySectionKey
      ,lPolicyKey
      ,PolicyCode
      ,SectionCode
      ,SectionDetailCode
      ,SectionDetailName
      ,SectionDetailEndorsementNumber
      ,SectionDetailEndorsementStartDate
      ,SectionDetailEndorsementEndDate
      ,ProductCode
      ,LOBCode
      ,PUCCode
      ,PLCY_SD_RSK_LOC_CD
      ,PLCY_SD_AREA_2_CD
      ,PLCY_SD_AREA_3_CD
      ,PLCY_SD_GEO_CLASS_CD
      ,ProductGroup_SectionCode
      ,Kalido_TransactionDateTime
      ,OriginalCurrency
      ,Aggregate_Liability_Limit
      ,Aggregate_Liability_PartOf
      ,Aggregate_Liability_Attach
      ,Aggregate_Liability_Defense_InOut
      ,AGG_Retention
      ,Occurrence_Limit
      ,Occurrence_PartOf
      ,Occurrence_Attachment
      ,Occurrence_ExchangeRate
      ,Occurrence_Defense_InOut
      ,Total_AWAC_Prem_Orig
      ,Total_AWAC_Prem_USD
  )



SELECT 
lPolicySectionKey						= RI.r3_n_omr,
lPolicyKey								= P.lPolicyKey,
PolicyCode								= P.PolicyCode,
SectionCode								= CONVERT(VARCHAR(200),'LRIS' + CONVERT(VARCHAR,RI.r3_n_omr)),
SectionDetailCode						= CONVERT(VARCHAR(200),'LRISD' + CONVERT(VARCHAR,RI.r3_n_omr)),
SectionDetailName						= isnull(P.PolicyName,'Uncoded'),
SectionDetailEndorsementNumber			= '000',
SectionDetailEndorsementStartDate		= P.MasterEndorsementStartDate,
SectionDetailEndorsementEndDate			= P.MasterEndorsementEndDate,
ProductCode								= P.ProductCode, --For now. Verify with Richard
LOBCode									= P.LOBCode, --For now. Verify with Richard
PUCCode									= P.PUCCode, --For now. Verify with Richard
PLCY_SD_RSK_LOC_CD						= '-9999', --For now. Verify with Richard
PLCY_SD_AREA_2_CD						= '-9999', --For now. Verify with Richard
PLCY_SD_AREA_3_CD						= '-9999', --For now. Verify with Richard
PLCY_SD_GEO_CLASS_CD					= '-9999', --For now. Verify with Richard
ProductGroup_SectionCode				= '-9999', --For now. Verify with Richard ,
Kalido_TransactionDateTime				= P.MasterEndorsementStartDate,
OriginalCurrency						= P.PolicyLimitCurrencyCode,--for now--COALESCE(RLP.r3_c_ccy,'-9999'), --For now. Verify with Richard
Aggregate_Liability_Limit				= 0, --For now. Verify with Richard
Aggregate_Liability_PartOf				= 0, --For now. Verify with Richard
Aggregate_Liability_Attach				= 0, --For now. Verify with Richard
Aggregate_Liability_Defense_InOut		= 0, --For now. Verify with Richard
AGG_Retention							= 0, --For now. Verify with Richard
Occurrence_Limit						= 0, --For now. Verify with Richard
Occurrence_PartOf						= 0, --For now. Verify with Richard
Occurrence_Attachment					= 0, --For now. Verify with Richard
Occurrence_ExchangeRate					= '-9999', --For now. Verify with Richard
Occurrence_Defense_InOut				= 0, --For now. Verify with Richard
Total_AWAC_Prem_Orig					= 0, --For now. Verify with Richard
Total_AWAC_Prem_USD						= 0 --For now. Verify with Richard

--select count(*)
FROM 
SRC_LLOYDS_DB.dbo.r3_1_contract RI
JOIN 
Edw_Staging.dbo.STG_CBE_Policy_LLYDS_RI P
ON P.lPolicyKey=RI.r3_n_omr

/*******************


LEFT JOIN
(
SELECT	a.r3_n_3_values_key,a.r3_n_omr, a.r3_a_val1,
a.r3_c_ccy, a.r3_p_roe
FROM  SRC_LLOYDS_DB.dbo.r3_3_values a
WHERE a.r3_c_val = 52-- 52 = Limits
)RLP     
ON RI.r3_n_omr = RLP.r3_n_omr


*********************/
 



	
END TRY

BEGIN CATCH
EXEC etl.dbo.usp_SSIS_Raise_Error_Message @vsPrintMessage
END CATCH

SET NOCOUNT OFF

END
























