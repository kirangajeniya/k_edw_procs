-- Database: SRC_LLOYDS_DB
-- Schema: SSIS
-- Procedure: usp_LLYDS_ClaimSection



CREATE PROCEDURE [SSIS].[usp_LLYDS_ClaimSection]



AS

BEGIN

/**********************************************************************************************************
* SP Name:usp_LLYDS_ClaimSection
* Parameters: None
*			
*  
* Purpose:	



*              
* 
*			
* Created By: rmotiani
* Created On: 09/24/2010
* Modified by:

*********************************************************************************************************/


SET NOCOUNT ON

DECLARE

@vsPrintMessage NVARCHAR(2000)=''

BEGIN TRY

EXEC etl.audit.log_isql_etl_start  @ps_table_name = 'SSIS.usp_LLYDS_ClaimSection'

TRUNCATE TABLE EDW_Staging.dbo.STG_CLM_CBE_ClaimsSection_LLYDS






INSERT INTO EDW_Staging.dbo.STG_CLM_CBE_ClaimsSection_LLYDS
(		
	
lClaimSectionKey
,lClaimKey								
,CLM_CD
,SECT_CD
,SECT_NAME
,UALN_TYP
,PART_GRP_NUM
,MJR_PART_TYP_CD
,MJR_PART_TYP
,MVMT1_TYP1_LST_MVD_CD
,MVMT2_TYP1_LST_MVD_CD
,MVMT3_TYP1_LST_MVD_CD
,AUTH_BY_CD
,lTransactionTypeKey
      
      
)
  

SELECT 
lClaimSectionKey						= CS.lClaimSectionKey,
lClaimKey								= CL.lClaimKey,  
CLM_CD									= SC.CLM_CD,
SECT_CD									= CONVERT(VARCHAR(200),'LCLS'+ CONVERT(VARCHAR,CS.lClaimSectionKey)) , 
SECT_NAME								= 'Uncoded',
UALN_TYP								= '-9999',
PART_GRP_NUM							= '-9999',
MJR_PART_TYP_CD							= '-9999', 
MJR_PART_TYP							= 'Uncoded',
MVMT1_TYP1_LST_MVD_CD					= '-9999',
MVMT2_TYP1_LST_MVD_CD					= '-9999',
MVMT3_TYP1_LST_MVD_CD					= '-9999',
AUTH_BY_CD								= '-9999',
lTransactionTypeKey						= CS.lTransactionTypeKey
  
FROM SRC_LLOYDS_DB.dbo.Claim CL  
INNER JOIN SRC_LLOYDS_DB.dbo.ClaimSection CS 
ON CS.lClaimKey = CL.lClaimKey
INNER JOIN EDW_Staging.dbo.STG_CLM_CBE_Claim_LLYDS  SC
ON SC.lClaimKey = CS.lClaimKey

EXEC etl.audit.log_isql_etl_end  @ps_table_name = 'SSIS.usp_LLYDS_ClaimSection' 


END TRY


BEGIN CATCH
EXEC etl.dbo.usp_SSIS_Raise_Error_Message @vsPrintMessage
END CATCH

SET NOCOUNT OFF

END

























