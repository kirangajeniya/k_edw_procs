-- Database: SRC_LLOYDS_DB
-- Schema: SSIS
-- Procedure: usp_LLYDS_Section











CREATE PROCEDURE [SSIS].[usp_LLYDS_Section]



AS

BEGIN

/**********************************************************************************************************
* SP Name:usp_LLYDS_Section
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
TRUNCATE TABLE EDW_Staging.dbo.STG_CBE_Section_LLYDS

SET @vsPrintMessage =  'Insert into STG_CBE_Section_LLYDS ...'
INSERT INTO EDW_STAGING.dbo.STG_CBE_Section_LLYDS
(
PolicyCode
,SectionCode
,SectionName
,SectionStatus
,SectionType
,SectionStartDate
,lPolicySectionKey
,lOriginalPolicySectionKey
)

SELECT
p.PolicyCode AS PolicyCode,
CONVERT(VARCHAR(200),'LS' + CONVERT(VARCHAR,lOriginalPolicySectionKey)) AS SectionCode,---tie to the Original PolicyectionKey
--CONVERT(VARCHAR(200),'LS' + replace(p.Policycode,'L','') + CONVERT(VARCHAR,lOriginalPolicySectionKey)) AS SectionCode,
--CONVERT(VARCHAR(200),CONVERT(VARCHAR,sSectionReference)) AS SectionCode,
sSectionDescription AS SectionName,
ESM.sEntitySTateMember AS SectionStatus,
sSectionReference AS SectionType,---Per TQ
CONVERT(VARCHAR,dtPeriodFrom,101) + ' 00:00:00.000' AS SectionStartDate,
PS.lPolicySectionKey,
PS.lOriginalPolicySectionKey

FROM 

SRC_LLOYDS_DB.dbo.PolicySection PS
JOIN Edw_Staging.dbo.STG_CBE_Policy_LLYDS P
ON PS.lPolicyActivityKey=P.lPolicyActivityKey
LEFT JOIN SRC_LLOYDS_DB.dbo.EntityInstanceStates EIS 
ON EIS.lInstanceKey = PS.lPolicySectionKey
LEFT JOIN SRC_LLOYDS_DB.dbo.EntitystateMembers ESM ON 
ESM.lEntitystatememberKey = EIS.LentitySTateMemberkey
WHERE EIS.lEntitykey = 614
---change this after confirmation from SI
AND sSectionReference not in (
'P00001H10AB',
'P00001H10AC',
'P00001H10AD'
)




END TRY


BEGIN CATCH
EXEC etl.dbo.usp_SSIS_Raise_Error_Message @vsPrintMessage
END CATCH

SET NOCOUNT OFF

END

























