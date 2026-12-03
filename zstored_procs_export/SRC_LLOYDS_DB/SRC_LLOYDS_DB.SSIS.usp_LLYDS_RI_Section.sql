-- Database: SRC_LLOYDS_DB
-- Schema: SSIS
-- Procedure: usp_LLYDS_RI_Section





CREATE PROCEDURE [SSIS].[usp_LLYDS_RI_Section]



AS

BEGIN

/**********************************************************************************************************
* SP Name:usp_DRW_RI_Section
* Parameters: None
*			
*  
* Purpose:	Conversion SP for d:\Darwin\06_RI_SECTION.sql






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

EXEC etl.audit.log_isql_etl_start  @ps_table_name = 'SSIS.usp_LLYDS_RI_Section'

TRUNCATE TABLE EDW_Staging.dbo.STG_CBE_Section_LLYDS_RI

INSERT INTO EDW_STAGING.dbo.STG_CBE_Section_LLYDS_RI
(
PolicyCode
,SectionCode
,SectionName
,SectionStatus
,SectionType
,SectionStartDate
)

SELECT
PolicyCode						= P.PolicyCode,
SectionCode						= CONVERT(VARCHAR(200),'LRIS' + CONVERT(VARCHAR,RI.r3_n_omr)),
SectionName						= P.PolicyReferenceID,
SectionStatus					= P.PolicyStatusCode,
SectionType						= 'Liability - Single Section',
SectionStartDate				= P.MasterEndorsementStartDate + ' 00:00:00.000'

FROM 

SRC_LLOYDS_DB.dbo.r3_1_contract RI
JOIN 
Edw_Staging.dbo.STG_CBE_Policy_LLYDS_RI P
ON P.lPolicyKey=RI.r3_n_omr

EXEC etl.audit.log_isql_etl_end  @ps_table_name = 'SSIS.usp_LLYDS_RI_Section' 


END TRY

BEGIN CATCH
EXEC etl.dbo.usp_SSIS_Raise_Error_Message @vsPrintMessage
END CATCH

SET NOCOUNT OFF

END






















