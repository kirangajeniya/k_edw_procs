-- Database: SRC_LLOYDS_DB
-- Schema: SSIS
-- Procedure: usp_LLYDS_Source_DataFix


-- EXEC SRC_LLOYDS_DB.[SSIS].[usp_LLYDS_Source_DataFix]

CREATE   PROCEDURE [SSIS].[usp_LLYDS_Source_DataFix]
    (
      @pb_run_movement_only BIT = 0
    )
AS 
    BEGIN

/**********************************************************************************************************
* SP Name:usp_LLYDS_Source_DataFix
* Parameters: None
*  
* Purpose: Purpose to fix data at the source tables before it flows into EDW
*			
* Created By: rmotiani
* Created On: 07/24/2009
* Modified by:
* Paul Creedon		21 March 2013	Changed the logic for date of loss
**        03/03/2015  Robert Mc Gonigle  Added code that was in its own SQL task in package
**                                       PKG_ETL_Lloyds_Source_Extract.
**                                       Moved the execution of this proc from PKG_ETL_Lloyds_Source_Extract
**                                       to LG_Lloyds_Source_Extract_ATT_Mapping.
**                                       Openbox data in SRC_LLOYDS_DB is now loaded as part of the insight job.
**                                       AccuRev 1309, INC0192800, CCB #4878.
**        03/27/2015  Robert Mc Gonigle  Made claim recovery sign correction code idempotent.
**                                       AccuRev 1352, INC0197260, CCB #4961.
**        05/03/2022  Tom Pickrell       Fix ROE to match rsdu and fix brokerage audit variance for policy P32420L22A (total brokerage should be $0 USD)
**        06/10/2024  Subodh K           SD-286654 For closed date: If dtBureauClosed is null or blank then use dtClosed from claim table
**        10/16/2024  Vl.Savchuk         Performance optimization
*********************************************************************************************************/

        SET NOCOUNT ON

        BEGIN TRY

            EXEC etl.audit.log_isql_etl_start @ps_table_name = 'ssis.usp_LLYDS_Source_DataFix'

/*****************************************
Update Parent and Child keys on Policy
******************************************/

UPDATE SRC_LLOYDS_DB..TypeofOffice
SET SCODE= 'LLY',
STYPEOFOFFICE = 'AWAC London Lloyds'
,STYPEOFOFFICESEARCH = 'AWAC London Lloyds'
WHERE LTYPEOFOFFICEKEY = 1


UPDATE  cs
SET     lPolicySectionKey = c.lPolicySectionKey
FROM    SRC_LLOYDS_DB..ClaimMovement cm
        INNER JOIN SRC_LLOYDS_DB..Claim c ON c.lClaimKey = cm.lClaimKey
        INNER JOIN SRC_LLOYDS_DB..ClaimSection cs ON cm.lClaimSectionKey = cs.lClaimSectionKey
WHERE   lClaimMovementKey IN ( 8680, 8703 )

--pc fix for multiple policies in a policy folder (marine cargo and aviation) - will need additional review if we start writing business renewing in the same yoa
UPDATE  SRC_LLOYDS_DB.dbo.Policy set 
child_policy_key = x.lpolicykey
            FROM    SRC_LLOYDS_DB.dbo.Policy p
                    INNER JOIN ( SELECT sPolicyNo ,
                                        lpolicykey,
                                        sPolicyReference ,
                                        nYearOfAccount
                                 FROM   SRC_LLOYDS_DB.dbo.Policy
                               ) x ON p.sPolicyNo + right(p.sPolicyReference,1) = x.sPolicyNo + right(x.sPolicyReference,1)
                                      AND p.nYearOfAccount + 1 = x.nYearOfAccount 
                                      
UPDATE  SRC_LLOYDS_DB.dbo.Policy set 
parent_policy_key = x.lpolicykey
            FROM    SRC_LLOYDS_DB.dbo.Policy p
                    INNER JOIN ( SELECT sPolicyNo ,
                                        lpolicykey,
                                        sPolicyReference ,
                                        nYearOfAccount
                                 FROM   SRC_LLOYDS_DB.dbo.Policy
                               ) x ON p.sPolicyNo + right(p.sPolicyReference,1) = x.sPolicyNo + right(x.sPolicyReference,1)
                                      AND p.nYearOfAccount - 1 = x.nYearOfAccount   
                                      
--USD-286654 Use dtclosed from claim  if dtBeureauClosed is NULL OR BLANK
UPDATE SRC_LLOYDS_DB.dbo.Claim
SET dtClosed = COALESCE(   CASE
                               WHEN CONVERT(DATE, x.dtBureauClosed, 101) = '1/1/1900' THEN
                                   NULL  --To take care of blank balue,space/s
                               ELSE
                                   x.dtBureauClosed
                           END,
                           c.dtClosed
                       ) --SD-286654 if blank OR NULL then use claim.dtclosed
FROM SRC_LLOYDS_DB.dbo.Claim c
    INNER JOIN
    (
        SELECT cbl.lclaimkey,
               CASE
                   WHEN sBureauStatus = 'C' THEN
                       'Closed'
                   ELSE
                       'Open'
               END sBureauStatus,
               dtBureauClosed,
               clm.sClaimReference
        FROM SRC_LLOYDS_DB.dbo.ClaimBureauLloyds cbl
            INNER JOIN SRC_LLOYDS_DB.dbo.Claim clm
                ON clm.lClaimKey = cbl.lclaimkey
    ) x
        ON c.lClaimKey = x.lClaimKey


UPDATE cl 
SET dtMovementDate = '2014-04-01'
FROM  SRC_LLOYDS_DB.dbo.ClaimMovement cl
WHERE  lClaimKey IN (
        SELECT  lClaimKey
        FROM    SRC_LLOYDS_DB.dbo.Claim
        WHERE   sClaimReference IN ( '40218670314', '40246581013',
                                     '40246581013', '40345540314',
                                     '40150621112' ) )
									 AND dtMovementDate = '2014-03-27'


/*****************************************
NAIC for Assured
UPDATE contact table FROM policyactivity
******************************************/

            IF @pb_run_movement_only = 0 
                BEGIN
                
--Claim recovery sign correction. Moved as part of 1309.
UPDATE src_lloyds_db.dbo.ClaimSection SET lPolicySectionKey = 164 WHERE lClaimSectionKey IN (938,1069)

--Check here if the figures in src_lloyds_db.dbo.ClaimMovement are the exact negative of the same records in AW_SRC.openbox_insight.ClaimMovement
-- If they are, no need for changes. Otherwise, negate them.
UPDATE cm1
SET cm1.dPaidThisTimeOrig100 = CASE WHEN cm1.dPaidThisTimeOrig100 + cm2.dPaidThisTimeOrig100 != 0 THEN -cm1.dPaidThisTimeOrig100 ELSE cm1.dPaidThisTimeOrig100 END
, cm1.dPaidThisTimeOrigShare = CASE WHEN cm1.dPaidThisTimeOrigShare + cm2.dPaidThisTimeOrigShare != 0 THEN -cm1.dPaidThisTimeOrigShare ELSE cm1.dPaidThisTimeOrigShare END
, cm1.dPaidThisTimeSett100 = CASE WHEN cm1.dPaidThisTimeSett100 + cm2.dPaidThisTimeSett100 != 0 THEN -cm1.dPaidThisTimeSett100 ELSE cm1.dPaidThisTimeSett100 END
, cm1.dPaidThisTimeSettShare = CASE WHEN cm1.dPaidThisTimeSettShare + cm2.dPaidThisTimeSettShare != 0 THEN -cm1.dPaidThisTimeSettShare ELSE cm1.dPaidThisTimeSettShare END
, cm1.dNetPaidThisTimeOrigShare = CASE WHEN cm1.dNetPaidThisTimeOrigShare + cm2.dNetPaidThisTimeOrigShare != 0 THEN -cm1.dNetPaidThisTimeOrigShare ELSE cm1.dNetPaidThisTimeOrigShare END
, cm1.dNetPaidThisTimeSettShare = CASE WHEN cm1.dNetPaidThisTimeSettShare + cm2.dNetPaidThisTimeSettShare != 0 THEN -cm1.dNetPaidThisTimeSettShare ELSE cm1.dNetPaidThisTimeSettShare END
FROM src_lloyds_db.dbo.ClaimMovement cm1
 INNER JOIN AW_SRC.openbox_insight.ClaimMovement cm2
  ON cm1.lClaimMovementKey = cm2.lClaimMovementKey
WHERE   cm1.lPaymentTypeKey = 15

--end 1309
                
;
                    WITH    CTE_ASSRD_NAIC
                              AS ( SELECT   lOriginalInsuredContactKey ,
                                            lTypeOfNAICCodeKey
                                   FROM     ( SELECT    lOriginalInsuredContactKey ,
                                                        lTypeOfNAICCodeKey ,
                                                        ROW_NUMBER() OVER ( PARTITION BY lOriginalInsuredContactKey ORDER BY lPolicyActivityKey DESC ) AS RowNum
                                              FROM      SRC_LLOYDS_DB.dbo.PolicyActivity
                                              WHERE     lTypeOfNAICCodeKey IS NOT NULL
                                            ) v
                                   WHERE    RowNum = 1
                                 )
                        UPDATE  Contact
                        SET     sNAICCode = sCode ,
                                lTypeOfNAICCodeKey = Naic.lTypeOfNAICCodeKey
                        FROM    SRC_LLOYDS_DB.dbo.Contact Contact
                                JOIN CTE_ASSRD_NAIC Naic ON Naic.lOriginalInsuredContactKey = Contact.lContactKey
                                JOIN SRC_LLOYDS_DB.dbo.TypeOfNAICCode TONC ON TONC.lTypeOfNAICCodeKey = Naic.lTypeOfNAICCodeKey

                    UPDATE  SRC_LLOYDS_DB.dbo.ClaimMovement
                    SET     dFacRIReserveOrigCumulative = 0 ,
                            dFacRIReserveSettCumulative = 0 ,
                            dPropRIReserveOrigCumulative = 0 ,
                            dPropRIReserveSettCumulative = 0 ,
                            dPropRIPaidThisTimeOrigCumulative = 0 ,
                            dPropRIPaidThisTimeSettCumulative = 0 ,
                            dFacRIPaidThisTimeOrigCumulative = 0 ,
                            dFacRIPaidThisTimeSettCumulative = 0

-- step 1
-- reserve
                    UPDATE  CM
                    SET     dFacRIReserveOrigCumulative = ISNULL(( SELECT
                                                              CM_Inner.dTotalFacRIReserveOrigShare
                                                              FROM
                                                              SRC_LLOYDS_DB.dbo.ClaimMovement CM_Inner
                                                              WHERE
                                                              1 = 1
                                                              AND CM_Inner.lClaimSectionKey = CM.lClaimSectionKey
                                                              AND ISNULL(CM_Inner.dTotalFacRIReserveOrigShare,
                                                              0) <> 0
                                                              AND CM_Inner.lClaimMovementKey = CM.lClaimMovementKey
                                                              ), 0)
                    FROM    SRC_LLOYDS_DB.dbo.ClaimMovement CM
 
                    UPDATE  CM
                    SET     dFacRIReserveSettCumulative = ISNULL(( SELECT
                                                              CM_Inner.dTotalFacRIReserveSettShare
                                                              FROM
                                                              SRC_LLOYDS_DB.dbo.ClaimMovement CM_Inner
                                                              WHERE
                                                              1 = 1
                                                              AND CM_Inner.lClaimSectionKey = CM.lClaimSectionKey
                                                              AND ISNULL(CM_Inner.dTotalFacRIReserveSettShare,
                                                              0) <> 0
                                                              AND CM_Inner.lClaimMovementKey = CM.lClaimMovementKey
                                                              ), 0)
                    FROM    SRC_LLOYDS_DB.dbo.ClaimMovement CM
 
                    UPDATE  CM
                    SET     dPropRIReserveOrigCumulative = ISNULL(( SELECT
                                                              CM_Inner.dTotalPropRIReserveOrigShare
                                                              FROM
                                                              SRC_LLOYDS_DB.dbo.ClaimMovement CM_Inner
                                                              WHERE
                                                              1 = 1
                                                              AND CM_Inner.lClaimSectionKey = CM.lClaimSectionKey
                                                              AND ISNULL(CM_Inner.dTotalPropRIReserveOrigShare,
                                                              0) <> 0
                                                              AND CM_Inner.lClaimMovementKey = CM.lClaimMovementKey
                                                              ), 0)
                    FROM    SRC_LLOYDS_DB.dbo.ClaimMovement CM
 
 
                    UPDATE  CM
                    SET     dPropRIReserveSettCumulative = ISNULL(( SELECT
                                                              CM_Inner.dTotalPropRIReserveSettShare
                                                              FROM
                                                              SRC_LLOYDS_DB.dbo.ClaimMovement CM_Inner
                                                              WHERE
                                                              1 = 1
                                                              AND CM_Inner.lClaimSectionKey = CM.lClaimSectionKey
                                                              AND ISNULL(CM_Inner.dTotalPropRIReserveSettShare,
                                                              0) <> 0
                                                              AND CM_Inner.lClaimMovementKey = CM.lClaimMovementKey
                                                              ), 0)
                    FROM    SRC_LLOYDS_DB.dbo.ClaimMovement CM
 
-- payment
                    UPDATE  CM
                    SET     dPropRIPaidThisTimeOrigCumulative = ISNULL(( SELECT
                                                              CM_Inner.dPropRIPaidToDateOrigShare
                                                              FROM
                                                              SRC_LLOYDS_DB.dbo.ClaimMovement CM_Inner
                                                              WHERE
                                                              1 = 1
                                                              AND CM_Inner.lClaimSectionKey = CM.lClaimSectionKey
                                                              AND ISNULL(CM_Inner.dPropRIPaidToDateOrigShare,
                                                              0) <> 0
                                                              AND CM_Inner.lClaimMovementKey = CM.lClaimMovementKey
                                                              ), 0)
                    FROM    SRC_LLOYDS_DB.dbo.ClaimMovement CM
 
                    UPDATE  CM
                    SET     dPropRIPaidThisTimeSettCumulative = ISNULL(( SELECT
                                                              CM_Inner.dPropRIPaidToDateSettShare
                                                              FROM
                                                              SRC_LLOYDS_DB.dbo.ClaimMovement CM_Inner
                                                              WHERE
                                                              1 = 1
                                                              AND CM_Inner.lClaimSectionKey = CM.lClaimSectionKey
                                                              AND ISNULL(CM_Inner.dPropRIPaidToDateSettShare,
                                                              0) <> 0
                                                              AND CM_Inner.lClaimMovementKey = CM.lClaimMovementKey
                                                              ), 0)
                    FROM    SRC_LLOYDS_DB.dbo.ClaimMovement CM
 
                    UPDATE  CM
                    SET     dFacRIPaidThisTimeOrigCumulative = ISNULL(( SELECT
                                                              CM_Inner.dFacRIPaidToDateOrigShare
                                                              FROM
                                                              SRC_LLOYDS_DB.dbo.ClaimMovement CM_Inner
                                                              WHERE
                                                              1 = 1
                                                              AND CM_Inner.lClaimSectionKey = CM.lClaimSectionKey
                                                              AND ISNULL(CM_Inner.dFacRIPaidToDateOrigShare,
                                                              0) <> 0
                                                              AND CM_Inner.lClaimMovementKey = CM.lClaimMovementKey
                                                              ), 0)
                    FROM    SRC_LLOYDS_DB.dbo.ClaimMovement CM
 
                    UPDATE  CM
                    SET     dFacRIPaidThisTimeSettCumulative = ISNULL(( SELECT
                                                              CM_Inner.dFacRIPaidToDateSettShare
                                                              FROM
                                                              SRC_LLOYDS_DB.dbo.ClaimMovement CM_Inner
                                                              WHERE
                                                              1 = 1
                                                              AND CM_Inner.lClaimSectionKey = CM.lClaimSectionKey
                                                              AND ISNULL(CM_Inner.dFacRIPaidToDateSettShare,
                                                              0) <> 0
                                                              AND CM_Inner.lClaimMovementKey = CM.lClaimMovementKey
                                                              ), 0)
                    FROM    SRC_LLOYDS_DB.dbo.ClaimMovement CM
 
 -- step 2
                    UPDATE  CM
                    SET     dFacRIReserveOrigShare = cm.dFacRIReserveOrigCumulative ,
                            dFacRIReserveSettShare = cm.dFacRIReserveSettCumulative ,
                            dPropRIReserveOrigShare = cm.dPropRIReserveOrigCumulative ,
                            dPropRIReserveSettShare = cm.dPropRIReserveSettCumulative ,
                            dFacRIPaidThisTimeOrigShare = cm.dFacRIPaidThisTimeOrigCumulative ,
                            dFacRIPaidThisTimeSettShare = cm.dFacRIPaidThisTimeSettCumulative ,
                            dPropRIPaidThisTimeOrigShare = cm.dPropRIPaidThisTimeOrigCumulative ,
                            dPropRIPaidThisTimeSettShare = cm.dPropRIPaidThisTimeSettCumulative
                    FROM    SRC_LLOYDS_DB.dbo.ClaimMovement CM
  
 -- step 3
  -- reserve

                    UPDATE  CM
                    SET     dFacRIReserveOrigCumulative = ISNULL(( SELECT TOP 1
                                                              CM_Inner.dFacRIReserveOrigCumulative
                                                              FROM
                                                              SRC_LLOYDS_DB.dbo.ClaimMovement CM_Inner
                                                              WHERE
                                                              1 = 1
                                                              AND CM.lClaimSectionKey = CM_Inner.lClaimSectionKey
                                                              AND CM_Inner.lClaimMovementKey < CM.lClaimMovementKey
                                                              AND CM_Inner.dFacRIReserveOrigCumulative <> 0
                                                              ORDER BY CM_Inner.lClaimMovementKey DESC
                                                              ), 0)
                    FROM    SRC_LLOYDS_DB.dbo.ClaimMovement CM
                    WHERE   CM.dFacRIReserveOrigCumulative = 0
 
                    UPDATE  CM
                    SET     dFacRIReserveSettCumulative = ISNULL(( SELECT TOP 1
                                                              CM_Inner.dFacRIReserveSettCumulative
                                                              FROM
                                                              SRC_LLOYDS_DB.dbo.ClaimMovement CM_Inner
                                                              WHERE
                                                              1 = 1
                                                              AND CM.lClaimSectionKey = CM_Inner.lClaimSectionKey
                                                              AND CM_Inner.lClaimMovementKey < CM.lClaimMovementKey
                                                              AND CM_Inner.dFacRIReserveSettCumulative <> 0
                                                              ORDER BY CM_Inner.lClaimMovementKey DESC
                                                              ), 0)
                    FROM    SRC_LLOYDS_DB.dbo.ClaimMovement CM
                    WHERE   CM.dFacRIReserveSettCumulative = 0
 
                    UPDATE  CM
                    SET     dPropRIReserveOrigCumulative = ISNULL(( SELECT TOP 1
                                                              CM_Inner.dPropRIReserveOrigCumulative
                                                              FROM
                                                              SRC_LLOYDS_DB.dbo.ClaimMovement CM_Inner
                                                              WHERE
                                                              1 = 1
                                                              AND CM.lClaimSectionKey = CM_Inner.lClaimSectionKey
                                                              AND CM_Inner.lClaimMovementKey < CM.lClaimMovementKey
                                                              AND CM_Inner.dPropRIReserveOrigCumulative <> 0
                                                              ORDER BY CM_Inner.lClaimMovementKey DESC
                                                              ), 0)
                    FROM    SRC_LLOYDS_DB.dbo.ClaimMovement CM
                    WHERE   CM.dPropRIReserveOrigCumulative = 0
 
                    UPDATE  CM
                    SET     dPropRIReserveSettCumulative = ISNULL(( SELECT TOP 1
                                                              CM_Inner.dPropRIReserveSettCumulative
                                                              FROM
                                                              SRC_LLOYDS_DB.dbo.ClaimMovement CM_Inner
                                                              WHERE
                                                              1 = 1
                                                              AND CM.lClaimSectionKey = CM_Inner.lClaimSectionKey
                                                              AND CM_Inner.lClaimMovementKey < CM.lClaimMovementKey
                                                              AND CM_Inner.dPropRIReserveSettCumulative <> 0
                                                              ORDER BY CM_Inner.lClaimMovementKey DESC
                                                              ), 0)
                    FROM    SRC_LLOYDS_DB.dbo.ClaimMovement CM
                    WHERE   CM.dPropRIReserveSettCumulative = 0
 
 --Payment
                    UPDATE  CM
                    SET     dPropRIPaidThisTimeOrigCumulative = ISNULL(( SELECT TOP 1
                                                              CM_Inner.dPropRIPaidThisTimeOrigCumulative
                                                              FROM
                                                              SRC_LLOYDS_DB.dbo.ClaimMovement CM_Inner
                                                              WHERE
                                                              1 = 1
                                                              AND CM.lClaimSectionKey = CM_Inner.lClaimSectionKey
                                                              AND CM_Inner.lClaimMovementKey < CM.lClaimMovementKey
                                                              AND CM_Inner.dPropRIPaidThisTimeOrigCumulative <> 0
                                                              ORDER BY CM_Inner.lClaimMovementKey DESC
                                                              ), 0)
                    FROM    SRC_LLOYDS_DB.dbo.ClaimMovement CM
                    WHERE   CM.dPropRIPaidThisTimeOrigCumulative = 0
 
                    UPDATE  CM
                    SET     dPropRIPaidThisTimeSettCumulative = ISNULL(( SELECT TOP 1
                                                              CM_Inner.dPropRIPaidThisTimeSettCumulative
                                                              FROM
                                                              SRC_LLOYDS_DB.dbo.ClaimMovement CM_Inner
                                                              WHERE
                                                              1 = 1
                                                              AND CM.lClaimSectionKey = CM_Inner.lClaimSectionKey
                                                              AND CM_Inner.lClaimMovementKey < CM.lClaimMovementKey
                                                              AND CM_Inner.dPropRIPaidThisTimeSettCumulative <> 0
                                                              ORDER BY CM_Inner.lClaimMovementKey DESC
                                                              ), 0)
                    FROM    SRC_LLOYDS_DB.dbo.ClaimMovement CM
                    WHERE   CM.dPropRIPaidThisTimeSettCumulative = 0
 
                    UPDATE  CM
                    SET     dFacRIPaidThisTimeOrigCumulative = ISNULL(( SELECT TOP 1
                                                              CM_Inner.dFacRIPaidThisTimeOrigCumulative
                                                              FROM
                                                              SRC_LLOYDS_DB.dbo.ClaimMovement CM_Inner
                                                              WHERE
                                                              1 = 1
                                                              AND CM.lClaimSectionKey = CM_Inner.lClaimSectionKey
                                                              AND CM_Inner.lClaimMovementKey < CM.lClaimMovementKey
                                                              AND CM_Inner.dFacRIPaidThisTimeOrigCumulative <> 0
                                                              ORDER BY CM_Inner.lClaimMovementKey DESC
                                                              ), 0)
                    FROM    SRC_LLOYDS_DB.dbo.ClaimMovement CM
                    WHERE   CM.dFacRIPaidThisTimeOrigCumulative = 0
 
                    UPDATE  CM
                    SET     dFacRIPaidThisTimeSettCumulative = ISNULL(( SELECT TOP 1
                                                              CM_Inner.dFacRIPaidThisTimeSettCumulative
                                                              FROM
                                                              SRC_LLOYDS_DB.dbo.ClaimMovement CM_Inner
                                                              WHERE
                                                              1 = 1
                                                              AND CM.lClaimSectionKey = CM_Inner.lClaimSectionKey
                                                              AND CM_Inner.lClaimMovementKey < CM.lClaimMovementKey
                                                              AND CM_Inner.dFacRIPaidThisTimeSettCumulative <> 0
                                                              ORDER BY CM_Inner.lClaimMovementKey DESC
                                                              ), 0)
                    FROM    SRC_LLOYDS_DB.dbo.ClaimMovement CM
                    WHERE   CM.dFacRIPaidThisTimeSettCumulative = 0
 
 -- step 4
 
 -- reserve
                    UPDATE  CM
                    SET     dFacRIReserveOrigShare = ISNULL(CM.dFacRIReserveOrigCumulative
                                                            - ( SELECT TOP 1
                                                              CM_Inner.dFacRIReserveOrigCumulative
                                                              FROM
                                                              SRC_LLOYDS_DB.dbo.ClaimMovement CM_Inner
                                                              WHERE
                                                              1 = 1
                                                              AND CM.lClaimSectionKey = CM_Inner.lClaimSectionKey
                                                              AND CM_Inner.lClaimMovementKey < CM.lClaimMovementKey
                                                              AND CM_Inner.dFacRIReserveOrigCumulative <> 0
                                                              ORDER BY CM_Inner.lClaimMovementKey DESC
                                                              ),
                                                            CM.dFacRIReserveOrigCumulative)
                    FROM    SRC_LLOYDS_DB.dbo.ClaimMovement CM
                    WHERE   CM.dFacRIReserveOrigCumulative <> 0
 
                    UPDATE  CM
                    SET     dFacRIReserveSettShare = ISNULL(CM.dFacRIReserveSettCumulative
                                                            - ( SELECT TOP 1
                                                              CM_Inner.dFacRIReserveSettCumulative
                                                              FROM
                                                              SRC_LLOYDS_DB.dbo.ClaimMovement CM_Inner
                                                              WHERE
                                                              1 = 1
                                                              AND CM.lClaimSectionKey = CM_Inner.lClaimSectionKey
                                                              AND CM_Inner.lClaimMovementKey < CM.lClaimMovementKey
                                                              AND CM_Inner.dFacRIReserveSettCumulative <> 0
                                                              ORDER BY CM_Inner.lClaimMovementKey DESC
                                                              ),
                                                            CM.dFacRIReserveSettCumulative)
                    FROM    SRC_LLOYDS_DB.dbo.ClaimMovement CM
                    WHERE   CM.dFacRIReserveSettCumulative <> 0
 
                    UPDATE  CM
                    SET     dPropRIReserveOrigShare = ISNULL(CM.dPropRIReserveOrigCumulative
                                                             - ( SELECT TOP 1
                                                              CM_Inner.dPropRIReserveOrigCumulative
                                                              FROM
                                                              SRC_LLOYDS_DB.dbo.ClaimMovement CM_Inner
                                                              WHERE
                                                              1 = 1
                                                              AND CM.lClaimSectionKey = CM_Inner.lClaimSectionKey
                                                              AND CM_Inner.lClaimMovementKey < CM.lClaimMovementKey
                                                              AND CM_Inner.dPropRIReserveOrigCumulative <> 0
                                                              ORDER BY CM_Inner.lClaimMovementKey DESC
                                                              ),
                                                             CM.dPropRIReserveOrigCumulative)
                    FROM    SRC_LLOYDS_DB.dbo.ClaimMovement CM
                    WHERE   CM.dPropRIReserveOrigCumulative <> 0 
 
                    UPDATE  CM
                    SET     dPropRIReserveSettShare = ISNULL(CM.dPropRIReserveSettCumulative
                                                             - ( SELECT TOP 1
                                                              CM_Inner.dPropRIReserveSettCumulative
                                                              FROM
                                                              SRC_LLOYDS_DB.dbo.ClaimMovement CM_Inner
                                                              WHERE
                                                              1 = 1
                                                              AND CM.lClaimSectionKey = CM_Inner.lClaimSectionKey
                                                              AND CM_Inner.lClaimMovementKey < CM.lClaimMovementKey
                                                              AND CM_Inner.dPropRIReserveSettCumulative <> 0
                                                              ORDER BY CM_Inner.lClaimMovementKey DESC
                                                              ),
                                                             CM.dPropRIReserveSettCumulative)
                    FROM    SRC_LLOYDS_DB.dbo.ClaimMovement CM
                    WHERE   CM.dPropRIReserveSettCumulative <> 0 
 
 -- payment
                    UPDATE  CM
                    SET     dFacRIPaidThisTimeOrigShare = ISNULL(CM.dFacRIPaidThisTimeOrigCumulative
                                                              - ( SELECT TOP 1
                                                              CM_Inner.dFacRIPaidThisTimeOrigCumulative
                                                              FROM
                                                              SRC_LLOYDS_DB.dbo.ClaimMovement CM_Inner
                                                              WHERE
                                                              1 = 1
                                                              AND CM.lClaimSectionKey = CM_Inner.lClaimSectionKey
                                                              AND CM_Inner.lClaimMovementKey < CM.lClaimMovementKey
                                                              AND CM_Inner.dFacRIPaidThisTimeOrigCumulative <> 0
                                                              ORDER BY CM_Inner.lClaimMovementKey DESC
                                                              ),
                                                              CM.dFacRIPaidThisTimeOrigCumulative)
                    FROM    SRC_LLOYDS_DB.dbo.ClaimMovement CM
                    WHERE   CM.dFacRIPaidThisTimeOrigCumulative <> 0 
 
                    UPDATE  CM
                    SET     dFacRIPaidThisTimeSettShare = ISNULL(CM.dFacRIPaidThisTimeSettCumulative
                                                              - ( SELECT TOP 1
                                                              CM_Inner.dFacRIPaidThisTimeSettCumulative
                                                              FROM
                                                              SRC_LLOYDS_DB.dbo.ClaimMovement CM_Inner
                                                              WHERE
                                                              1 = 1
                                                              AND CM.lClaimSectionKey = CM_Inner.lClaimSectionKey
                                                              AND CM_Inner.lClaimMovementKey < CM.lClaimMovementKey
                                                              AND CM_Inner.dFacRIPaidThisTimeSettCumulative <> 0
                                                              ORDER BY CM_Inner.lClaimMovementKey DESC
                                                              ),
                                                              CM.dFacRIPaidThisTimeSettCumulative)
                    FROM    SRC_LLOYDS_DB.dbo.ClaimMovement CM
                    WHERE   CM.dFacRIPaidThisTimeSettCumulative <> 0 

                    UPDATE  CM
                    SET     dPropRIPaidThisTimeOrigShare = ISNULL(CM.dPropRIPaidThisTimeOrigCumulative
                                                              - ( SELECT TOP 1
                                                              CM_Inner.dPropRIPaidThisTimeOrigCumulative
                                                              FROM
                                                              SRC_LLOYDS_DB.dbo.ClaimMovement CM_Inner
                                                              WHERE
                                                              1 = 1
                                                              AND CM.lClaimSectionKey = CM_Inner.lClaimSectionKey
                                                              AND CM_Inner.lClaimMovementKey < CM.lClaimMovementKey
                                                              AND CM_Inner.dPropRIPaidThisTimeOrigCumulative <> 0
                                                              ORDER BY CM_Inner.lClaimMovementKey DESC
                                                              ),
                                                              CM.dPropRIPaidThisTimeOrigCumulative)
                    FROM    SRC_LLOYDS_DB.dbo.ClaimMovement CM
                    WHERE   CM.dPropRIPaidThisTimeOrigCumulative <> 0 

                    UPDATE  CM
                    SET     dPropRIPaidThisTimeSettShare = ISNULL(CM.dPropRIPaidThisTimeSettCumulative
                                                              - ( SELECT TOP 1
                                                              CM_Inner.dPropRIPaidThisTimeSettCumulative
                                                              FROM
                                                              SRC_LLOYDS_DB.dbo.ClaimMovement CM_Inner
                                                              WHERE
                                                              1 = 1
                                                              AND CM.lClaimSectionKey = CM_Inner.lClaimSectionKey
                                                              AND CM_Inner.lClaimMovementKey < CM.lClaimMovementKey
                                                              AND CM_Inner.dPropRIPaidThisTimeSettCumulative <> 0
                                                              ORDER BY CM_Inner.lClaimMovementKey DESC
                                                              ),
                                                              CM.dPropRIPaidThisTimeSettCumulative)
                    FROM    SRC_LLOYDS_DB.dbo.ClaimMovement CM
                    WHERE   CM.dPropRIPaidThisTimeSettCumulative <> 0 

-- XRate Fix

                    UPDATE  cm
                    SET     dPaidROEOrig = dReserveROEOrig
                    FROM    SRC_LLOYDS_DB.dbo.ClaimMovement cm
                    WHERE   ( lReserveCcyOrigKey = lPaidCcyOrigKey
                              AND dReserveROEOrig <> dPaidROEOrig
                            )
                            --AND cm.dtMovementDate < '2012-10-01 00:00:00.000' --simons change is on hold as of 25/4/13


                    DECLARE @next_key INT

                    SELECT  @next_key = MAX(lReportingLayerSubDivisionLinkKey)
                            + 1
                    FROM    dbo.ReportingLayerSubDivisionLink

                    INSERT  INTO dbo.ReportingLayerSubDivisionLink
                            ( lReportingLayerSubDivisionLinkKey ,
                              lTypeOfReportingLayerKey ,
                              lSubDivisionKey
                            )
                    VALUES  ( @next_key ,
                              16 , -- lTypeOfReportingLayerKey - int
                              53  -- lSubDivisionKey - int
                            )
--DECLARE @next_key int  
                    SELECT  @next_key = MAX(lSubDivisionSectionLinkKey) + 1
                    FROM    dbo.SubDivisionSectionLink
       
        
                    INSERT  INTO dbo.SubDivisionSectionLink
                            ( lSubDivisionSectionLinkKey ,
                              lSubDivisionKey ,
                              lTypeOfSectionKey
                            )
                    VALUES  ( @next_key , -- lSubDivisionSectionLinkKey - int
                              53 , -- lSubDivisionKey - int
                              124  -- lTypeOfSectionKey - int
                            )     

	
                END

/*****************************************************************************************************
Vl.Savchuk:2025-10-17 Treaty calculation - VERSION 2

Refactored from this query:

UPDATE  @claims
SET     @vn_position_original = position_original = @vn_position_original + movement_original ,
        @vn_running_total_USD = position_USD = 
			CASE
				WHEN @vn_position_original < 0
					THEN @vn_running_total_USD - ( @vn_position_original / rate )
				ELSE @vn_position_original / rate
			END ,
        @vn_movement_USD = movement_USD =
			CASE
                WHEN position_original = @vn_position_original AND date_order = 1
					THEN position_USD
                WHEN ( @vn_position_original / rate ) = 0
					THEN -@vn_movement_USD
                WHEN movement_original < 0
					THEN ( @vn_movement_USD - ( @vn_position_original ) / rate ) * -1
                WHEN ( @vn_position_original / rate ) - position_USD = 0
					THEN -1 * @vn_position_original
                ELSE 
					@vn_running_total_USD - @vn_movement_USD
            END ,
        @vn_movement_USD = 
			CASE 
				WHEN position_original = movement_original
					THEN ( @vn_position_original ) / rate
                ELSE
					@vn_running_total_USD
            END ,
        @vn_treaty_position_original = treaty_position_original = @vn_treaty_position_original + treaty_movement_original ,
        @vn_running_treaty_total_USD = treaty_position_USD = 
		CASE
            WHEN @vn_treaty_position_original < 0
	            THEN @vn_running_treaty_total_USD - ( @vn_treaty_position_original / rate )
            ELSE @vn_treaty_position_original / rate
        END ,
        @vn_treaty_movement_USD = treaty_movement_USD = 
		CASE
            WHEN treaty_position_original = @vn_treaty_position_original AND date_order = 1
				THEN treaty_position_USD
            WHEN ( @vn_treaty_position_original / rate ) = 0
				THEN -@vn_treaty_movement_USD
            WHEN treaty_movement_original < 0
				THEN ( @vn_treaty_movement_USD - ( @vn_treaty_position_original ) / rate ) * -1
            WHEN ( @vn_treaty_position_original / rate ) - treaty_position_USD = 0
				THEN -1 * @vn_treaty_position_original
            ELSE @vn_running_treaty_total_USD - @vn_treaty_movement_USD
        END ,
        @vn_treaty_movement_USD = CASE WHEN treaty_position_original = treaty_movement_original
                                        THEN ( @vn_treaty_position_original )
                                            / rate
                                        ELSE @vn_running_treaty_total_USD
                                    END
FROM    @claims
*****************************************************************************************************/        

                    UPDATE  SRC_LLOYDS_DB.dbo.ClaimMovement
                    SET     position_USD = ISNULL(s.position_USD, 0.00) ,
                            movement_USD = ISNULL(s.movement_USD, 0.00) ,
                            treaty_position_USD = ISNULL(s.treaty_position_USD, 0.00) ,
                            treaty_movement_USD = ISNULL(s.treaty_movement_USD, 0.00) ,
                            position_original = ISNULL(s.position_original, 0.00) ,
                            movement_original = ISNULL(s.movement_original, 0.00)
                    FROM    SRC_LLOYDS_DB.dbo.ClaimMovement d
                            INNER JOIN SRC_LLOYDS_DB.dbo.ClaimSection CS ON cs.lClaimSectionKey = d.lClaimSectionKey
							INNER JOIN SRC_LLOYDS_DB.dbo.PolicySection PS ON CS.lPolicySectionKey = PS.lPolicySectionKey
                            INNER JOIN (
								SELECT
									lClaimMovementKey,
									date_order,
									policy_section_key,
									claim_section_key,
									nSequence,
									movement_date,
									rate,
									movement_original,
									position_original,
									position_USD,
									CAST( CASE	
										WHEN date_order = 1 and movement_original < 0 
											THEN -position_USD
										WHEN date_order = 1 
											THEN position_USD
										WHEN position_original = 0.00
											THEN -(LAG(position_USD) OVER(PARTITION BY policy_section_key, claim_section_key ORDER BY nSequence))
										WHEN (LAG(position_original) OVER(PARTITION BY policy_section_key, claim_section_key ORDER BY nSequence)) = 0.00 AND 
											(LAG(movement_original) OVER(PARTITION BY policy_section_key, claim_section_key ORDER BY nSequence)) >= 0.00
											THEN -position_original
										WHEN position_original / rate - position_USD = 0.00
											AND LAG(position_original) OVER(PARTITION BY policy_section_key, claim_section_key ORDER BY nSequence) = 0.00
											THEN -position_USD
										ELSE
											position_original / rate - (LAG(position_USD) OVER(PARTITION BY policy_section_key, claim_section_key ORDER BY nSequence))
									END AS MONEY) AS movement_USD,
									treaty_movement_original,
									treaty_position_original,
									treaty_position_USD,
									treaty_movement_USD
								FROM
								(
									SELECT
										lClaimMovementKey,
										date_order,
										rNum,
										policy_section_key,
										claim_section_key,
										nSequence,
										movement_date,
										rate,
										movement_original,
										position_original,
										CASE
											WHEN position_original >= 0
												THEN position_USD
											ELSE
												SUM(position_USD) OVER(PARTITION BY policy_section_key, claim_section_key, nGroup ORDER BY nSequence ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW)
												+ LAG(position_USD, rNum, 0.00) OVER(PARTITION BY policy_section_key, claim_section_key ORDER BY nSequence)
										END AS position_USD,
										CAST( CASE	
											WHEN date_order = 1 and movement_original < 0 
												THEN -position_USD
											WHEN date_order = 1 
												THEN position_USD
											WHEN position_original = 0.00
												THEN -(LAG(position_USD) OVER(PARTITION BY policy_section_key, claim_section_key ORDER BY nSequence))
											WHEN (LAG(position_original) OVER(PARTITION BY policy_section_key, claim_section_key ORDER BY nSequence)) = 0.00 AND 
												(LAG(movement_original) OVER(PARTITION BY policy_section_key, claim_section_key ORDER BY nSequence)) >= 0.00
												THEN -position_original
											WHEN position_original / rate - position_USD = 0.00
												AND LAG(position_original) OVER(PARTITION BY policy_section_key, claim_section_key ORDER BY nSequence) = 0.00
												THEN -position_USD
											ELSE
												position_original / rate - (LAG(position_USD) OVER(PARTITION BY policy_section_key, claim_section_key ORDER BY nSequence))
										END AS MONEY) AS movement_USD,
										treaty_movement_original,
										treaty_position_original,
										treaty_position_USD,
										CAST( CASE	
											WHEN date_order = 1 
												THEN treaty_position_USD
											WHEN position_original = 0.00 AND treaty_movement_original != 0.00
												THEN -treaty_position_USD
											WHEN (LAG(position_original) OVER(PARTITION BY policy_section_key, claim_section_key ORDER BY nSequence)) = 0.00
												AND (LAG(movement_original) OVER(PARTITION BY policy_section_key, claim_section_key ORDER BY nSequence)) >= 0.00
												THEN (LAG(treaty_position_USD) OVER(PARTITION BY policy_section_key, claim_section_key ORDER BY nSequence))
											WHEN (LAG(treaty_position_original) OVER(PARTITION BY policy_section_key, claim_section_key ORDER BY nSequence)) = 0.00 AND
												( treaty_position_original / rate ) - treaty_position_USD = 0
												THEN -1 * treaty_position_original
											WHEN treaty_movement_original < 0 and treaty_position_original < 0
												THEN (LAG(treaty_position_USD) OVER(PARTITION BY policy_section_key, claim_section_key ORDER BY nSequence)) - treaty_position_USD 
													+ (LAG(treaty_position_USD) OVER(PARTITION BY policy_section_key, claim_section_key ORDER BY nSequence))
											WHEN position_original  > 0 AND treaty_movement_original > 0 AND movement_original > 0
												THEN treaty_position_USD - LAG(treaty_position_USD) OVER(PARTITION BY policy_section_key, claim_section_key ORDER BY nSequence)
											WHEN position_original  > 0 AND treaty_movement_original > 0
												THEN treaty_movement_original / rate
											ELSE
												treaty_position_USD -
													(LAG(treaty_position_USD) OVER(PARTITION BY policy_section_key, claim_section_key ORDER BY nSequence))
										END AS MONEY) AS treaty_movement_USD
									FROM
									(
										SELECT 
											*,
											ROW_NUMBER() OVER( PARTITION BY policy_section_key, claim_section_key, nGroup ORDER BY nSequence) as rNum
										FROM
										(
											SELECT 
												*,
												SUM(is_sign_changed) OVER(PARTITION BY policy_section_key, claim_section_key ORDER BY nSequence ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW) nGroup
											FROM
											(
												SELECT 
													*,
													CASE
														WHEN date_order = 1
															THEN 1
														WHEN position_original > 0  AND LAG(position_original) OVER(PARTITION BY policy_section_key, claim_section_key ORDER BY nSequence) < 0
															THEN 1
														WHEN position_original < 0  AND LAG(position_original) OVER(PARTITION BY policy_section_key, claim_section_key ORDER BY nSequence) > 0
															THEN 1
														ELSE 0
													END AS is_sign_changed,
													CAST(ABS(position_original) / rate AS MONEY) AS position_USD,
													CAST(ABS(treaty_position_original) / rate AS MONEY) AS treaty_position_USD
												FROM 
												(	
													SELECT  
															CM.lClaimMovementKey,
															ROW_NUMBER() OVER ( PARTITION BY CS.lPolicySectionKey, cs.lClaimSectionKey ORDER BY CS.lPolicySectionKey, cs.lClaimSectionKey, CM.dtMovementDate, CM.nSequence ) AS date_order ,
															CS.lPolicySectionKey AS policy_section_key ,
															cs.lClaimSectionKey AS claim_section_key , --used instead of claimreference
															CM.nSequence ,
															CM.dtMovementDate AS movement_date ,
															CM.dTotalReserveMovementOrigShare AS movement_original ,
															CAST(SUM(CM.dTotalReserveMovementOrigShare) OVER(PARTITION BY CS.lPolicySectionKey, cs.lClaimSectionKey ORDER BY CM.nSequence ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW) AS MONEY) AS position_original,
															CM.dPropRIReserveOrigShare AS treaty_movement_original ,
															CAST(SUM(CM.dPropRIReserveOrigShare) OVER(PARTITION BY CS.lPolicySectionKey, cs.lClaimSectionKey ORDER BY CM.nSequence ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW) AS MONEY) AS treaty_position_original,
															CM.dReserveROEOrig AS rate
													FROM    SRC_LLOYDS_DB..ClaimMovement CM
															INNER JOIN SRC_LLOYDS_DB.dbo.ClaimSection CS ON cs.lClaimSectionKey = cm.lClaimSectionKey
															INNER JOIN SRC_LLOYDS_DB.dbo.PolicySection PS ON CS.lPolicySectionKey = PS.lPolicySectionKey
													WHERE   1 = 1
															AND dTotalReserveMovementOrigShare != 0.00
												) AL1
											) AL2
										) AL3
									) AL4
								) AL5
							) s ON s.lClaimMovementKey = d.lClaimMovementKey
                    WHERE   d.dTotalReserveMovementOrigShare != 0.00

/* End of Treaty calculation - VERSION 2 */

            UPDATE  dbo.ClaimMovement
            SET     movement_USD = dTotalReserveMovementOrigShare
                    / dReserveROEOrig,
				    treaty_movement_USD = dPropRIReserveOrigShare
                    / dReserveROEOrig
            WHERE   dtMovementDate >= '2012-07-01'
			

			
            UPDATE  claimmovement
            SET     dpaidtodateorigshare = 9691.64
            WHERE   lclaimmovementkey = 2398
            UPDATE  claimmovement
            SET     dpaidtodateorigshare = 2922.76
            WHERE   lclaimmovementkey = 2400


            UPDATE  claimmovement
            SET     dpaidtodateorigshare = dpaidthistimeorigshare ,
                    dpaidtodatesettshare = dpaidthistimeorigshare ,
                    dpaidthistimesettshare = dpaidthistimeorigshare ,
                    dpropripaidthistimeorigshare = dpropripaidthistimeorigshare
                    - 887.95 ,
                    dpropripaidthistimesettshare = dpropripaidthistimeorigshare
                    - 887.95 ,
                    dpropripaidtodateorigshare = dpropripaidthistimeorigshare
                    - 887.95 ,
                    dpropripaidtodatesettshare = dpropripaidthistimeorigshare
                    - 887.95
            WHERE   lclaimmovementkey = 2407

/*****************************************************************************************************
Vl.Savchuk:2025-10-17 Paid this calculation - VERSION 2

Refactored from this query:

UPDATE  @claimmovements
SET     @fac_paid_last_time_orig = fac_paid_this_time_orig = dPropRIPaidToDateOrigShare - @fac_position_last_time_orig ,
        @fac_position_last_time_orig = dPropRIPaidToDateOrigShare ,
        @fac_paid_last_time_share = fac_paid_this_time_sett_share = dPropRIPaidToDateSettShare - @fac_position_last_time_share ,
        @fac_position_last_time_share = dPropRIPaidToDateSettShare
			 
UPDATE  cm
SET     RI_paid_this_time_orig_share = new_cm.fac_paid_this_time_orig ,
        RI_paid_this_time_sett_share = new_cm.fac_paid_this_time_sett_share
FROM    ClaimMovement cm
        INNER JOIN @claimmovements new_cm ON cm.lClaimMovementKey = new_cm.lClaimMovementKey

*****************************************************************************************************/

            UPDATE  cm
            SET     RI_paid_this_time_orig_share = new_cm.fac_paid_this_time_orig ,
                    RI_paid_this_time_sett_share = new_cm.fac_paid_this_time_sett_share
            FROM    ClaimMovement cm
                    INNER JOIN 
					(
						SELECT 
							*,
							fac_paid_this_time_orig = dPropRIPaidToDateOrigShare - LAG(dPropRIPaidToDateOrigShare,1, 0.00) OVER( PARTITION BY lPolicySectionKey, lClaimSectionKey ORDER BY nSequence),
							fac_paid_this_time_sett_share = dPropRIPaidToDateSettShare - LAG(dPropRIPaidToDateSettShare,1, 0.00) OVER( PARTITION BY lPolicySectionKey, lClaimSectionKey ORDER BY nSequence)
						FROM
						(
							SELECT  
								CS.lPolicySectionKey ,
								CM.lClaimSectionKey,
								CM.lClaimMovementKey ,
								CM.RI_paid_this_time_orig_share,
								CM.RI_paid_this_time_sett_share,
								CM.nSequence,
								CM.dPropRIPaidToDateOrigShare,
								CM.dPropRIPaidToDateSettShare 
							FROM    SRC_LLOYDS_DB.dbo.ClaimMovement CM
								INNER JOIN SRC_LLOYDS_DB.dbo.ClaimSection CS ON cs.lClaimSectionKey = CM.lClaimSectionKey
								INNER JOIN SRC_LLOYDS_DB.dbo.PolicySection PS ON CS.lPolicySectionKey = PS.lPolicySectionKey
						) AL1
					)
					new_cm ON cm.lClaimMovementKey = new_cm.lClaimMovementKey

/* End of Paid this calculation - VERSION 2 */

            UPDATE  cm
            SET     dPropRIPaidThisTimeOrigShare = RI_paid_this_time_orig_share ,
                    dPropRIPaidThisTimeSettShare = RI_paid_this_time_sett_share
            FROM    dbo.ClaimMovement cm
            WHERE   lClaimKey IN ( SELECT   lclaimkey
                                   FROM     claim
                                   WHERE    lpolicykey IN ( 60, 241 ) )

--pc 21st march 2013
            UPDATE  c
            SET     c.dtLossFrom = c.dtClaimMadeFrom
            FROM    SRC_LLOYDS_DB.dbo.Claim c
            WHERE   c.dtLossFrom IS NULL
                    AND c.dtClaimMadeFrom IS NOT NULL;

-- tp 5/2/2022 Fix ROE to match rsdu and fix brokerage audit variance for policy P32420L22A (total brokerage should be $0 USD)
			UPDATE SRC_LLOYDS_DB.dbo.PolicyLiabilityDeduction
			SET dPolicyInterestDeductionROE = 0.7457678,dPLDEPIROE = 0.7457678
			WHERE lPolicyLiabilityDeductionKey = 20881690

            EXEC etl.audit.log_isql_etl_end @ps_table_name = 'ssis.usp_LLYDS_Source_DataFix' 
        

        END TRY

        BEGIN CATCH
          --  EXEC etl.dbo.usp_SSIS_Raise_Error_Message 
        END CATCH

        SET NOCOUNT OFF

    END


