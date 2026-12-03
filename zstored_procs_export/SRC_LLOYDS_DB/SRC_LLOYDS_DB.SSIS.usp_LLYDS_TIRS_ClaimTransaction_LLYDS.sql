-- Database: SRC_LLOYDS_DB
-- Schema: SSIS
-- Procedure: usp_LLYDS_TIRS_ClaimTransaction_LLYDS




CREATE PROCEDURE [SSIS].[usp_LLYDS_TIRS_ClaimTransaction_LLYDS]



AS

BEGIN




/**********************************************************************************************************
* SP Name:usp_LLYDS_TIRS_ClaimTransaction_LLYDS
* Parameters: None
* Purpose: Populate ClaimTransaction for Lloyds
* Created By: epinkhasov
* Created ON: 09/01/2010
* Modified by:

*********************************************************************************************************/


SET NOCOUNT ON

DECLARE

@vsPrintMessage NVARCHAR(2000)=''

BEGIN TRY

TRUNCATE TABLE EDW_Staging.dbo.TIRS_STG_CLM_CBE_ClaimTransaction_LLYDS


INSERT INTO EDW_Staging.dbo.TIRS_STG_CLM_CBE_ClaimTransaction_LLYDS
(
       CLM_TXN_CD
      ,CLM_TXN_NAME
      ,TIRS_CLM_CD
      ,RECON_KEY
      ,OFFST_TRANS_NBR
      ,US_EXCH_RATE
      ,LMT_EXCH_RATE
      ,CEDED_TRTY
      ,CRTD_ID
      ,TOUCH_ID
      ,SUN_EXPRT_FLG
      ,SYS_SRC_TXT
      ,ASSM_CEDED_FLG
)
SELECT  
'LCLM'+CONVERT(VARCHAR(200),CM.lClaimMovementKey)  AS CLM_TXN_CD,
CONVERT(VARCHAR(200),COALESCE(NULLIF(PT.sPaymentType,''),'Uncoded')) AS  CLM_TXN_NAME,
'LCL'+CONVERT(VARCHAR(200),cm.lClaimSectionKey)   AS TIRS_CLM_CD,
CONVERT(VARCHAR(200),CM.lClaimMovementKey) AS  RECON_KEY,
CONVERT(VARCHAR(200),COALESCE(NULLIF(CM.sMovementReference,''),'-9999')) AS  OFFST_TRANS_NBR,
CONVERT(VARCHAR(200),CAST((CASE ISNULL(CM.dReserveROEOrig,0) WHEN 0 THEN 0 ELSE 1/CM.dReserveROEOrig END) AS DECIMAL(18,7))) AS  US_EXCH_RATE,
CONVERT(VARCHAR(200),CAST((CASE ISNULL(PS.dLimitROE,0) WHEN 0 THEN 0 ELSE 1/PS.dLimitROE END) AS DECIMAL(18,7))) AS  LMT_EXCH_RATE,
'-9999' as CEDED_TRTY,
'-9999' as CRTD_ID,
'-9999' as TOUCH_ID,
'Uncoded' as SUN_EXPRT_FLG,
'Uncoded' as SYS_SRC_TXT,
'A' as ASSM_CEDED_FLG

FROM 
SRC_LLOYDS_DB.dbo.ClaimMovement CM
INNER JOIN SRC_LLOYDS_DB.dbo.ClaimSection CS
ON CS.lClaimSectionKey = CM.lClaimSectionKey
INNER JOIN SRC_LLOYDS_DB.dbo.claim CL
ON CS.lClaimKey = CL.lClaimKey
JOIN EDW_Staging.dbo.TIRS_STG_CBE_Contract_LLYDS CC  -- peak up only assumed records and all policies are active
ON CL.lPolicyKey = CC.lPolicyKey
INNER JOIN SRC_LLOYDS_DB.dbo.PolicySection PS  
ON PS.lpolicysectionkey=CL.lpolicysectionkey
LEFT JOIN PaymentType PT
ON CM.lPaymentTypeKey=PT.lPaymentTypeKey





DELETE FROM  EDW_Staging.dbo.TIRS_STG_CLM_CBE_ClaimTransaction WHERE TIRS_CLM_CD like 'LCL%'
INSERT INTO EDW_Staging.dbo.TIRS_STG_CLM_CBE_ClaimTransaction
 (
       CLM_TXN_CD
      ,CLM_TXN_NAME
      ,TIRS_CLM_CD
      ,RECON_KEY
      ,OFFST_TRANS_NBR
      ,US_EXCH_RATE
      ,LMT_EXCH_RATE
      ,CEDED_TRTY
      ,CRTD_ID
      ,TOUCH_ID
      ,SUN_EXPRT_FLG
      ,SYS_SRC_TXT
      ,ASSM_CEDED_FLG
      )
SELECT
        CLM_TXN_CD
      ,CLM_TXN_NAME
      ,TIRS_CLM_CD
      ,RECON_KEY
      ,OFFST_TRANS_NBR
      ,US_EXCH_RATE
      ,LMT_EXCH_RATE
      ,CEDED_TRTY
      ,CRTD_ID
      ,TOUCH_ID
      ,SUN_EXPRT_FLG
      ,SYS_SRC_TXT
      ,ASSM_CEDED_FLG
FROM EDW_Staging.dbo.TIRS_STG_CLM_CBE_ClaimTransaction_LLYDS

 
END TRY

BEGIN CATCH
EXEC etl.dbo.usp_SSIS_Raise_Error_Message @vsPrintMessage
END CATCH

SET NOCOUNT OFF

END











