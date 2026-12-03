-- Database: SRC_LLOYDS_DB
-- Schema: SSIS
-- Procedure: usp_LLYDS_Audit_SRC_EDW_Compare


CREATE PROCEDURE [SSIS].[usp_LLYDS_Audit_SRC_EDW_Compare]

@pnETLLoadID INT=0,
@psAuditEmailSubject VARCHAR(4000) OUTPUT


AS

BEGIN

/**********************************************************************************************************
* SP Name:usp_LLYDS_Audit_SRC_EDW_Compare
* Parameters: @pnETLLoadID INT, @psAuditEmailSubject VARCHAR(4000) OUTPUT
* Purpose: Create audit results for Lloyds. This is used by the package to generate XML output
* Created By: rmotiani
* Created On: 09/24/2010
* Modified by:
* 07/12/2012	Simon Assender	Added Miami Lloyds Coverholder
*********************************************************************************************************/


SET NOCOUNT ON


DECLARE
@vsPrintMessage NVARCHAR(2000)='',
@vsServerName AS VARCHAR(250),
@vnETLLoadID INT=0,
@vdtEntryDate DATETIME=GETDATE(),
@vsRowIdentifier VARCHAR(50),

/******************
PolicyCount
******************/
@vnSRCPolicyCount INT=0,
@vnEDWPolicyCount INT=0,
@vnPrevEDWPolicyCount INT=0,
@vnDiffPolicyCount INT=0,
@vnMissingPolicyCount INT=0,
@vnThisLoadPolicyCount INT=0,



/*************************
Gross Original Estimated
*************************/
@vnSRCWrittenPremiumGrossOriginalEstimated MONEY=0,
@vnEDWWrittenPremiumGrossOriginalEstimated MONEY=0,
@vnPrevEDWWrittenPremiumGrossOriginalEstimated MONEY=0,
@vnDiffWrittenPremiumGrossOriginalEstimated MONEY=0,
@vnThisLoadWrittenPremiumGrossOriginalEstimated MONEY=0,

/*************************
Gross Original Signed
*************************/

@vnSRCWrittenPremiumGrossOriginalSigned MONEY=0,
@vnEDWWrittenPremiumGrossOriginalSigned MONEY=0,
@vnPrevEDWWrittenPremiumGrossOriginalSigned MONEY,
@vnDiffWrittenPremiumGrossOriginalSigned MONEY,
@vnThisLoadWrittenPremiumGrossOriginalSigned MONEY,


/******************
ClaimCount
******************/
@vnSRCClaimCount INT=0,
@vnEDWClaimCount INT=0,
@vnPrevEDWClaimCount INT=0,
@vnDiffClaimCount INT=0,
@vnMissingClaimCount INT=0,
@vnThisLoadClaimCount INT=0,

@vnSCRClaimReserveDirectAssumed MONEY = 0,
@vnSCRClaimPaymentDirectAssumed MONEY = 0,
@vnDiffClaimPaymentDirectAssumed MONEY = 0,
@vnDiffClaimReserveDirectAssumed MONEY = 0,
@vnThisLoadClaimPaymentDirectAssumed MONEY = 0,
@vnThisLoadClaimReserveDirectAssumed MONEY = 0,
@vnPrevEDWClaimReserveDirectAssumed MONEY = 0,
@vnPrevEDWClaimPaymentDirectAssumed MONEY = 0,
/********************************
Claims Reserve and Payment Direct
********************************/
@vnEDWClaimPaymentDirect MONEY = 0,
@vnEDWClaimReserveDirect MONEY = 0,

/********************************
Claims Reserve and Payment  Assumed 
********************************/
@vnEDWClaimPaymentAssumed MONEY = 0,
@vnEDWClaimReserveAssumed MONEY = 0,


/******************************

Cash
******************************/
@vnSRCCash MONEY=0,
@vnEDWCash MONEY=0,
@vnPrevEDWCash MONEY=0,
@vnDiffCash MONEY=0,
@vnThisLoadCash MONEY=0



DECLARE @tblETL Table
(	
	ETLLoadID INT,
	ETLDate DATETIME

)

BEGIN TRY

/*************************
Get server name
**************************/

SELECT @vsServerName=CASE WHEN @@SERVERNAME LIKE '%NJT%' THEN 'NJ UAT'
						  WHEN @@SERVERNAME LIKE '%NJP%' THEN 'NJ PROD'
						  WHEN @@SERVERNAME LIKE '%NJC%' THEN 'NJ PROD'
						  WHEN @@SERVERNAME LIKE '%BMT%' THEN 'BM TEST'
						  WHEN @@SERVERNAME LIKE '%NJR%' THEN 'NJ DR'
					  END


SET @vnETLLoadID=@pnETLLoadID

/****************************
Clear load
****************************/

DELETE FROM SRC_LLOYDS_DB.audit.EDWSRCCompare
WHERE ETLLoadID=@vnETLLoadID


SELECT @vnPrevEDWPolicyCount=PolicyCount,
@vnPrevEDWWrittenPremiumGrossOriginalEstimated=WrittenPremiumGrossOriginalEstimated,
@vnPrevEDWWrittenPremiumGrossOriginalSigned=WrittenPremiumGrossOriginalSigned,
@vnPrevEDWClaimCount = ClaimCount,
@vnPrevEDWClaimReserveDirectAssumed = ClaimReserveDirectAssumed,
@vnPrevEDWClaimPaymentDirectAssumed = ClaimPaymentDirectAssumed,
@vnPrevEDWCash=Cash
FROM SRC_LLOYDS_DB.audit.EDWSRCCompare
WHERE EDWSRCCompareID=(
SELECT MAX(EDWSRCCompareID) FROM SRC_LLOYDS_DB.audit.EDWSRCCompare
WHERE ETLLoadID <=@vnETLLoadID
AND RowIdentifier='EDW'
)





/******************************
Get policy count
*******************************/


SELECT @vnSRCPolicyCount=COUNT(DISTINCT lOriginalPolicySectionKey) 
FROM SRC_LLOYDS_DB.dbo.PolicySection PS
INNER JOIN SRC_LLOYDS_DB.dbo.PolicyActivity PA
ON PS.lPolicyActivityKey=PA.lPolicyActivityKey
JOIN SRC_LLOYDS_DB.dbo.Policy PO
ON PO.lActivePolicyActivityKey=PA.lPolicyActivityKey
LEFT JOIN SRC_LLOYDS_DB.dbo.EntityInstanceStates EIS 
ON EIS.lInstanceKey = PS.lPolicySectionKey
LEFT JOIN SRC_LLOYDS_DB.dbo.EntitystateMembers ESM ON 
ESM.lEntitystatememberKey = EIS.LentitySTateMemberkey
WHERE EIS.lEntitykey = 614
AND sSectionReference not like '0%'
AND (ESM.sEntitySTateMember <> 'VOID' OR sSectionReference='P00161V10AA')







SELECT  @vnEDWPolicyCount=COUNT(DISTINCT sSectionReference)
FROM
(
	SELECT DISTINCT SECT_TYPE as sSectionReference FROM EDW_PREPROD.dbo.MAP_POLICY_DIRECT WHERE BE_ID LIKE 'LSD%'
	UNION ALL
	SELECT SECTION_REFERENCE AS sSectionReference FROM EDW_PREPROD.dbo.MAP_CONTRACT WHERE PLCY_SRC='OPENBOX'
	AND END_DATE='12/31/9999' AND CNTRCT_SEC <> '$NOOID' AND CNTRCT_STATUS <> 'VOID' AND SECTION_STATUS <> 'VOID' AND SECTION_REFERENCE NOT IN ('P00623Q11AA',
'P00832X11AA','P00833F11AA')
)v


/***********************
Get claims count
***********************/
--select @vnSRCClaimCount = COUNT(*) 
--from SRC_LLOYDS_DB.dbo.ClaimMovement CM
--LEFT JOIN SRC_LLOYDS_DB.dbo.EntityInstanceStates EIS 
--ON EIS.lInstanceKey = CM.lClaimMovementKey
--LEFT JOIN SRC_LLOYDS_DB.dbo.EntitystateMembers ESM ON 
--ESM.lEntityStateMemberKey = EIS.lEntityStateMemberkey
--WHERE EIS.lEntitykey = 531 -- Claim Movement
--and 
--ESM.lEntityStateMemberKey = 2182 -- Processed

select @vnSRCClaimCount = COUNT(CS.lClaimSectionKey) 
FROM SRC_LLOYDS_DB.dbo.ClaimSection CS
JOIN SRC_LLOYDS_DB.dbo.PolicySection PS
ON PS.lPolicySectionKey=CS.lPolicySectionKey
LEFT JOIN SRC_LLOYDS_DB.dbo.EntityInstanceStates EIS 
ON EIS.lInstanceKey = PS.lPolicySectionKey
LEFT JOIN SRC_LLOYDS_DB.dbo.EntitystateMembers ESM ON 
ESM.lEntitystatememberKey = EIS.LentitySTateMemberkey
WHERE EIS.lEntitykey = 614
AND sSectionReference not like '0%'
AND (ESM.sEntitySTateMember <> 'VOID' OR sSectionReference='P00161V10AA')

select @vnEDWClaimCount = COUNT (*)
from
(
 select BE_ID as clm_cd from EDW_PREPROD.dbo.MAP_CLM_EDW
 where BE_ID like 'L%'
 union all
 select distinct TIRS_CLM_CD  from EDW_PREPROD.dbo.ATT_TIRS_CLM
 where TIRS_CLM_CD like 'L%' and END_DATE = '12/31/9999'
) v




--SET @vnEDWClaimCount=@vnEDWClaimCount-1---check this

/***********************
Get missing count


SELECT @vnMissingPolicyCount= COUNT(DISTINCT sSectionReference)
FROM SRC_LLOYDS_DB.dbo.PolicySection PS
LEFT JOIN SRC_LLOYDS_DB.dbo.EntityInstanceStates EIS 
ON EIS.lInstanceKey = PS.lPolicySectionKey
LEFT JOIN SRC_LLOYDS_DB.dbo.EntitystateMembers ESM ON 
ESM.lEntitystatememberKey = EIS.LentitySTateMemberkey
WHERE EIS.lEntitykey = 614 
AND sSectionReference not in ('000180A10AA')
AND ESM.sEntitySTateMember <> 'VOID'
AND sSectionReference collate SQL_Latin1_General_CP1_CI_AS   NOT IN

(


SELECT DISTINCT sSectionReference
FROM
(
	SELECT SECT_TYPE AS sSectionReference FROM EDW_PREPROD.dbo.MAP_POLICY_DIRECT WHERE BE_ID LIKE 'LSD%'
	AND END_DATE='12/31/9999'
	UNION ALL
	SELECT SECTION_REFERENCE AS sSectionReference FROM EDW_PREPROD.dbo.MAP_CONTRACT_EDW WHERE PLCY_SRC='OPENBOX'
	AND END_DATE='12/31/9999'
)v

)

************************/

/***********************
Get Policy count difference
************************/

SET @vnDiffPolicyCount=@vnSRCPolicyCount-@vnEDWPolicyCount
SET @vnThisLoadPolicyCount=@vnEDWPolicyCount-@vnPrevEDWPolicyCount

/**************************
Get Claims count difference
**************************/
SET @vnDiffClaimCount=@vnSRCClaimCount-@vnEDWClaimCount
SET @vnThisLoadClaimCount=@vnEDWClaimCount-@vnPrevEDWClaimCount


/************************
Get premiums
************************/

/******************
SRC
******************/


SELECT 
@vnSRCWrittenPremiumGrossOriginalEstimated=SUM(CASE WHEN ESM.sEntitySTateMember IN ('Submission Data Entry','void','Declined','Quoted')THEN 0 ELSE CAST(((PS.dActualEstimatedLinePC/100)  * (PL.dTotalRatedPremium100)) AS DECIMAL(22,2)) END),
@vnSRCWrittenPremiumGrossOriginalSigned=SUM(CASE WHEN ESM.sEntitySTateMember IN ('Submission Data Entry','void','Declined','Quoted')THEN 0 ELSE CAST(((ISNULL(PS.dActualSignedLinePC,0)/100)  * (PL.dTotalRatedPremium100)) AS DECIMAL(22,2)) END)
FROM src_lloyds_db.dbo.policysection ps
JOIN SRC_LLOYDS_DB.dbo.PolicyActivity pa
ON ps.lPolicyActivityKey=pa.lPolicyActivityKey
join SRC_LLOYDS_DB.dbo.Policy p
ON p.lActivePolicyActivityKey=pa.lPolicyActivityKey
join SRC_LLOYDS_DB.dbo.PolicyLiability pl
ON pl.lPolicySectionKey=ps.lPolicySectionKey
LEFT JOIN SRC_LLOYDS_DB.dbo.EntityInstanceStates EIS 
ON EIS.lInstanceKey = PS.lPolicySectionKey
LEFT JOIN SRC_LLOYDS_DB.dbo.EntitystateMembers ESM ON 
ESM.lEntitystatememberKey = EIS.LentitySTateMemberkey
LEFT JOIN SRC_LLOYDS_DB.dbo.Currency c
ON c.LCURRENCYKEY=pl.lLiabilityPremiumCcyKey
WHERE EIS.lEntitykey = 614

/***************
EDW
***************/

SELECT
@vnEDWWrittenPremiumGrossOriginalEstimated=isnull(SUM(Written_Premium_Original),0)
,@vnEDWWrittenPremiumGrossOriginalSigned=isnull(SUM(Written_Premium_Original_Signed),0)
FROM edw_preprod.dbo.LOOKUP_LLOYDS_OPENBOX
WHERE Branch NOT IN  ('LLOYDS', 'Miami Lloyds Coverholder', 'Lloyds China')


 
 SELECT
 @vnDiffWrittenPremiumGrossOriginalEstimated=isnull((@vnSRCWrittenPremiumGrossOriginalEstimated-@vnEDWWrittenPremiumGrossOriginalEstimated),0),
 @vnThisLoadWrittenPremiumGrossOriginalEstimated=isnull((@vnEDWWrittenPremiumGrossOriginalEstimated-@vnPrevEDWWrittenPremiumGrossOriginalEstimated),0),
 @vnDiffWrittenPremiumGrossOriginalSigned=isnull((@vnSRCWrittenPremiumGrossOriginalSigned-@vnEDWWrittenPremiumGrossOriginalSigned),0),
 @vnThisLoadWrittenPremiumGrossOriginalSigned=isnull((@vnEDWWrittenPremiumGrossOriginalSigned-@vnPrevEDWWrittenPremiumGrossOriginalSigned),0)
 
 
 
/*************************
Claims
**************************/
/*************************
SRC
**************************/
-- all below fields in original currency
-- summary for direct + assumed by reserve or payment

--select 
--@vnSCRClaimReserveDirectAssumed = SUM(dTotalReserveMovementOrigShare) 
--, @vnSCRClaimPaymentDirectAssumed = SUM(dPaidThisTimeOrigShare)
--from 
--SRC_LLOYDS_DB.dbo.ClaimMovement CM
--LEFT JOIN SRC_LLOYDS_DB.dbo.EntityInstanceStates EIS 
--ON EIS.lInstanceKey = CM.lClaimMovementKey
--LEFT JOIN SRC_LLOYDS_DB.dbo.EntitystateMembers ESM ON 
--ESM.lEntityStateMemberKey = EIS.lEntityStateMemberkey
--WHERE EIS.lEntitykey = 531 -- Claim Movement
--and 
--ESM.lEntityStateMemberKey = 2182 -- Processed

select 
@vnSCRClaimReserveDirectAssumed = isnull(SUM(CM.dTotalReserveMovementOrigShare ),0) 
, @vnSCRClaimPaymentDirectAssumed = isnull(SUM(CM.dPaidThisTimeOrigShare ),0)
from 
SRC_LLOYDS_DB.dbo.ClaimMovement CM
JOIN SRC_LLOYDS_DB.dbo.ClaimSection CS
ON CM.lClaimSectionKey=CS.lClaimSectionKey
JOIN SRC_LLOYDS_DB.dbo.PolicySection PS
ON PS.lPolicySectionKey=CS.lPolicySectionKey
LEFT JOIN SRC_LLOYDS_DB.dbo.EntityInstanceStates EIS 
ON EIS.lInstanceKey = PS.lPolicySectionKey
LEFT JOIN SRC_LLOYDS_DB.dbo.EntitystateMembers ESM ON 
ESM.lEntitystatememberKey = EIS.LentitySTateMemberkey
WHERE EIS.lEntitykey = 614
AND sSectionReference not like '0%'
AND (ESM.sEntitySTateMember <> 'VOID' OR sSectionReference='P00161V10AA')




/*************************
EDW
**************************/
-- summary for reserve + payment by direct or assumed
select 
@vnEDWClaimReserveDirect = isnull(SUM(CLM_RES_ORIG),0)-- represent field from ClaimMovement.dTotalReserveMovementSettShare
,@vnEDWClaimPaymentDirect = isnull(SUM(CLM_PD_ORIG),0) -- represent field from ClaimMovement.dPaidThisTimeSettShare
FROM EDW_PREPROD.WHSUSR.RS_DIRECT_CLAIM WHERE CLM_SECT_OID LIKE 'L%'

select 
@vnEDWClaimReserveAssumed = isnull(SUM(CHNG_RES),0)-- represent field from ClaimMovement.dTotalReserveMovementSettShare
,@vnEDWClaimPaymentAssumed = isnull(SUM(IDMNT_AMT),0)-- represent field from ClaimMovement.dPaidThisTimeSettShare
FROM EDW_PREPROD.WHSUSR.RS_RI_CLAIMS WHERE CLM_CD LIKE 'L%'

/*******************************************
Find claims difference as payment or reserve
********************************************/

SELECT
 @vnDiffClaimPaymentDirectAssumed=@vnSCRClaimPaymentDirectAssumed-(@vnEDWClaimPaymentDirect + @vnEDWClaimPaymentAssumed),
 @vnDiffClaimReserveDirectAssumed=@vnSCRClaimReserveDirectAssumed- (@vnEDWClaimReserveDirect + @vnEDWClaimReserveAssumed),
 @vnThisLoadClaimReserveDirectAssumed = (@vnEDWClaimReserveDirect + @vnEDWClaimReserveAssumed) - @vnPrevEDWClaimReserveDirectAssumed,
 @vnThisLoadClaimPaymentDirectAssumed = (@vnEDWClaimPaymentDirect + @vnEDWClaimPaymentAssumed) - @vnPrevEDWClaimPaymentDirectAssumed


/********************************
Cash
********************************/

--SELECT @vnSRCCash =SUM(damountshare)
--FROM SRC_LLOYDS_DB.dbo.PolicySigningCash ps
--JOIN SRC_LLOYDS_DB.dbo.PolicySection p
--ON ps.lPolicySectionKey=p.lPolicySectionKey
--WHERE ps.sSectionReference IN
--(SELECT SectionReference COLLATE SQL_Latin1_General_CP1_CI_AS FROM EDW_PREPROD.dbo.LOOKUP_LLOYDS_OPENBOX)
--AND ps.bDelinked=0 and ps.sSectionReference NOT LIKE '00%'


SELECT @vnSRCCash =SUM(damountshare)
FROM SRC_LLOYDS_DB.dbo.PolicySigning ps
JOIN SRC_LLOYDS_DB.dbo.PolicySection p
ON ps.lPolicySectionKey=p.lPolicySectionKey
WHERE 1=1
--AND p.sSectionReference IN
--(SELECT SectionReference COLLATE SQL_Latin1_General_CP1_CI_AS FROM EDW_PREPROD.dbo.LOOKUP_LLOYDS_OPENBOX)
AND ps.bDelinked=0 and p.sSectionReference NOT LIKE '00%'
---and ps.nSigningNo not in (21657,61579,61587)----execeptions---ask Dan



SELECT @vnEDWCash = SUM(EDWCash) 

FROM

(
---Direct
SELECT SUM(CLSD_AMT_SETT) AS EDWCash
FROM EDW_PREPROD.WHSUSR.RS_DIRECT_ACCOUNT 
WHERE DIRECT_MSTR_PLCY_OID LIKE 'LSD%'

UNION ALL
--Assumed

SELECT SUM(csh.NET_APPLD_AMT_SETT) AS EDWCash 
FROM EDW_PREPROD.WHSUSR.RS_RI_CASH csh
JOIN EDW_PREPROD.dbo.ATT_CONTRACT c
ON c.BE_ID=csh.CONTRACT_OID
WHERE c. PLCY_SRC='OpenBox'
AND c.END_DATE='12/31/9999'

)CashEDW


--SET @vnEDWCash= @vnEDWCash --+ 13880.3800
SET @vnDiffCash=@vnSRCCash-@vnEDWCash
SET @vnThisLoadCash=@vnEDWCash-@vnPrevEDWCash

/**************************************
Insert into audit
***************************************/
INSERT INTO SRC_LLOYDS_DB.audit.EDWSRCCompare
(
ETLLoadID
,EntryDate
,RowIdentifier
,PolicyCount
,WrittenPremiumGrossOriginalEstimated
,WrittenPremiumGrossOriginalSigned
,ClaimCount
,ClaimReserveDirectAssumed
,ClaimPaymentDirectAssumed
,Cash
)

SELECT
@vnETLLoadID,
@vdtEntryDate,
'Openbox',
@vnSRCPolicyCount,
@vnSRCWrittenPremiumGrossOriginalEstimated,
@vnSRCWrittenPremiumGrossOriginalSigned,
@vnSRCClaimCount,
@vnSCRClaimReserveDirectAssumed,
@vnSCRClaimPaymentDirectAssumed,
@vnSRCCash


UNION ALL

SELECT
@vnETLLoadID,
@vdtEntryDate,
'EDW',
@vnEDWPolicyCount,
@vnEDWWrittenPremiumGrossOriginalEstimated,
@vnEDWWrittenPremiumGrossOriginalSigned,
@vnEDWClaimCount,
(@vnEDWClaimReserveDirect + @vnEDWClaimReserveAssumed),
(@vnEDWClaimPaymentDirect + @vnEDWClaimPaymentAssumed),
@vnEDWCash

UNION ALL


SELECT
@vnETLLoadID,
@vdtEntryDate,
'Difference',
@vnDiffPolicyCount,
@vnDiffWrittenPremiumGrossOriginalEstimated,
@vnDiffWrittenPremiumGrossOriginalSigned,
@vnDiffClaimCount,
@vnDiffClaimReserveDirectAssumed,
@vnDiffClaimPaymentDirectAssumed,
@vnDiffCash

UNION ALL

SELECT
@vnETLLoadID,
@vdtEntryDate,
'Increment Since Last Load',
@vnThisLoadPolicyCount,
@vnThisLoadWrittenPremiumGrossOriginalEstimated,
@vnThisLoadWrittenPremiumGrossOriginalSigned,
@vnThisLoadClaimCount,
@vnThisLoadClaimReserveDirectAssumed,
@vnThisLoadClaimPaymentDirectAssumed,
@vnThisLoadCash
--UNION ALL

--SELECT
--@vnETLLoadID,
--@vdtEntryDate,
--'Missing Policy Count',
--@vnMissingPolicyCount,
--NULL,
--NULL 

/************************
Insert into table variable
************************/
INSERT INTO @tblETL(ETLLoadID,ETLDate)
SELECT @vnETLLoadID,@vdtEntryDate

/*********************************
Send query in XML
**********************************/
SELECT ETL.ETLDate,ETL.ETLLoadID
,Compare.RowIdentifier
,Compare.PolicyCount
,Compare.WrittenPremiumGrossOriginalEstimated
,Compare.WrittenPremiumGrossOriginalSigned
,Compare.ClaimCount
,Compare.ClaimReserveDirectAssumed
,Compare.ClaimPaymentDirectAssumed
,Compare.Cash

FROM @tblETL ETL
JOIN SRC_LLOYDS_DB.audit.EDWSRCCompare Compare
ON ETL.ETLLoadID=Compare.ETLLoadID
FOR XML AUTO, ELEMENTS, TYPE, ROOT('Audit')

/****************************
subject
*****************************/
SET @psAuditEmailSubject = 'Lloyds Audit Status as of ' + Replace(convert(varchar(11),isnull(@vdtEntryDate,'1/1/1900'),106),' ','-') + ' : ' + @vsServerName




UPDATE etl.support.etl_alerter SET schedule_override = 1 WHERE etl_alerter_key = 4

END TRY

-- select count(0) from EDW_PREPROD.dbo.ATT_COV_EDWEND TRY

BEGIN CATCH
EXEC etl.dbo.usp_SSIS_Raise_Error_Message @vsPrintMessage---commented for now to avoid error due to string truncation
END CATCH





SET NOCOUNT OFF

END

