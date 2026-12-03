-- Database: EDW_Staging
-- Schema: dbo
-- Procedure: audit_openbox_source_values



/*
--select top 10 * FROM dbo.audit_result ar

--exec edw_staging.dbo.audit_openbox_source_values -- 20 second execution time

  SELECT am.measure_name, ISNULL(ar.edw_value, 0) AS edw_value, ISNULL(ar.src_value, 0) AS src_value
  , ISNULL(ar.known_variance, 0) AS known_variance, ISNULL(ar.diff_between_edw_and_src, 0) AS diff_between_edw_and_src
  , ar.audit_datetime
  FROM dbo.audit_measure am
  LEFT JOIN dbo.audit_result ar
  ON am.measure_key = ar.measure_key
  AND ar.is_current = 1
  WHERE am.is_active = 1
  AND GetDate() BETWEEN start_datetime AND end_datetime
  --AND am.measure_name LIKE 'openbox ri%'
  AND am.measure_name LIKE 'openbox%'
  ORDER BY am.measure_order

  --exec edw_staging.dbo.audit_openbox  -- 1 minute
*/

CREATE PROCEDURE dbo.audit_openbox_source_values
AS 

	/*****************************************************************************
	**		Name:	dbo.audit_openbox_source_values
	**		Desc:	Writes the edw and openboxri claim values to
	**          edw_staging.dbo.audit_results.
	**          Called by edw_staging.dbo.spAuditReport.
  **
	**
	**		Date:	     	Author:			       Description:
	**		----------	------------	     ---------------------------------------
	**		09/09/2022  Robert Mc Gonigle   Initial creation as part of Openbox RI EDW2 integration. PTE-168
  **		06/10/2022  Robert Mc Gonigle   SD-366280, don't exclude claim transaction 367265.
	******************************************************************************/

    SET NOCOUNT ON
	
    DECLARE @vs_process_name VARCHAR(100) ,
        @vn_max_event_id BIGINT ,
        @vdt_process_start_datetime DATETIME = GetDate() ,
        @vdt_process_end_datetime DATETIME ,
        @vn_rows_processed BIGINT ,
        @vs_user_message VARCHAR(8000) ,
        @vn_error INT ,
        @vn_error_severity INT ,
        @vn_error_state INT ,
        @vs_object_name VARCHAR(50)
        	  
	--Audit values        
	DECLARE @openboxri_Premium MONEY = 0
	DECLARE @openboxri_Brokerage MONEY = 0
    DECLARE @openboxri_Commission MONEY = 0
    DECLARE @openboxri_GrossLossALAEPaid MONEY = 0
    DECLARE @openboxri_GrossLossALAEReserves MONEY = 0

	DECLARE @SRC_Lloyds_DB_Openbox_Premium MONEY = 0

	DECLARE @SRC_Lloyds_DB_Openbox_Brokerage MONEY = 0
	DECLARE @SRC_Lloyds_DB_Openbox_Commission MONEY = 0

	DECLARE @vnSCRClaimReserveDirectAssumed MONEY = 0
	DECLARE @vnSCRClaimPaymentDirectAssumed MONEY = 0



    --Get the name of this proc
	  SET @vs_process_name = OBJECT_SCHEMA_NAME(@@PROCID)+'.'+OBJECT_NAME(@@PROCID)
	  
    IF EXISTS (SELECT *  
           FROM   TEMPDB.DBO.SYSOBJECTS  
           WHERE  ID = OBJECT_ID('tempdb.dbo.#MeasureResults'))  
     DROP TABLE #MeasureResults  
    
    CREATE TABLE #MeasureResults (  
      measure_key int not null,
      measure_name nvarchar(100) not null,
      known_variance money null,
      edw_value money null,
      src_value money null,
      diff_between_edw_and_src money null
    )
  
    BEGIN TRY   
    
    -- Set the error message to describe the next step
    SET @vs_user_message = 'Error getting measure details.'

    -- Look up the measure key.
    -- try to ensure we only get one record even if there is more than one marked active (an error in the table)
    --test this for duplicate measures
    INSERT INTO #MeasureResults
    SELECT DISTINCT am.measure_key AS measure_key, am.measure_name AS measure_name
    , ISNULL(akv.known_variance, 0) AS known_variance
    , 0 AS edw_value, 0 AS src_value, 0 AS diff_between_edw_and_src
    FROM dbo.audit_measure am
    LEFT JOIN dbo.audit_known_variance akv
    ON am.measure_key = akv.measure_key
    AND GetDate() BETWEEN akv.start_datetime AND akv.end_datetime
    AND akv.is_active = 1
    WHERE GetDate() BETWEEN am.start_datetime AND am.end_datetime
    AND am.is_active = 1
    AND am.measure_name IN ('OpenBox RI Premium', 'OpenBox RI Brokerage', 'OpenBox RI Commission'
	    , 'OpenBox RI Gross Loss ALAE Paid', 'OpenBox RI Gross Loss ALAE Reserves'
		, 'OpenBox RI Premium EDW yesterday / EDW today'
		, 'OpenBox Premium', 'Openbox Premium EDW yesterday / EDW today'
		, 'OpenBox Brokerage', 'Openbox Commission'
		, 'Openbox Gross Loss ALAE Paid', 'Openbox Gross Loss ALAE Reserves'
		 );

/*
OpenBox Brokerage
Openbox Commission

Openbox Gross Loss ALAE Paid
Openbox Gross Loss ALAE Reserves

OpenBox Ceded Premium
OpenBox Ceded Commission
OpenBox Ceded Loss Paid
OpenBox Ceded Loss Reserves
OpenBox Ceded Taxes
*/

	  -- Set the error message to describe the next step
    SET @vs_user_message = 'Error calculating audit values.'
    
	  --
	  --  Audit values
	  --

    --  openboxri SOURCE - PREMIUM
    IF EXISTS (SELECT *  
           FROM   TEMPDB.DBO.SYSOBJECTS  
           WHERE  ID = OBJECT_ID('tempdb.dbo.#AssumedContracts'))  
     DROP TABLE #AssumedContracts  
	 
	 SELECT  lPolicyActivityKey = PA.lPolicyActivityKey ,
                CONTRACT_NBR = CASE WHEN nYearOfAccount >= 2016
                                    THEN PF.sFolderReference
                                         + RIGHT(PO.sPolicyReference, 1)
                                         + CONVERT(VARCHAR, nYearOfAccount)
                                    WHEN PO.lPolicyKey IN ( 8956,9321,9322)
                                    THEN PF.sFolderReference
                                         + RIGHT(PO.sPolicyReference, 1)
                                         + CONVERT(VARCHAR, nYearOfAccount)
                                    ELSE PF.sFolderReference
                                         + CONVERT(VARCHAR, nYearOfAccount)
                               END
         ,CNTRCT_REF = sPolicyReference 
		INTO #AssumedContracts
        FROM    SRC_LLOYDS_DB.dbo.PolicyFolder PF
                INNER JOIN SRC_LLOYDS_DB.dbo.Policy PO ON PF.lPolicyFolderKey = PO.lPolicyFolderKey
                INNER JOIN SRC_LLOYDS_DB.dbo.PolicyActivity PA ON PO.lActivePolicyActivityKey = PA.lPolicyActivityKey

--LKPS--This has to be inner join to segregate Assumed and Direct policies
---to get contract status
                INNER JOIN SRC_LLOYDS_DB.dbo.EntityInstanceStates EIS ON EIS.lInstanceKey = PO.lActivePolicyActivityKey
				INNER JOIN (SELECT tr.lTypeOfReportingLayerKey FROM SRC_LLOYDS_DB.dbo.TypeOfReportingLayer tr WHERE tr.lTypeOfProductGroupKey = 3) TR
				ON PA.lTypeOfReportingLayerKey = TR.lTypeofReportingLayerKey

                LEFT JOIN ( SELECT  CONVERT(VARCHAR(200), b.dtDateAmended, 101) AS LastUpdatedDate ,
                                    ISNULL(c.sFullName, sName) AS sSecurityUserName ,
                                    PA.lPolicyActivityKey ,
                                    ROW_NUMBER() OVER ( PARTITION BY PA.lPolicyActivityKey ORDER BY b.dtDateAmended DESC ) AS RowNum
                            FROM    SRC_LLOYDS_DB.dbo.AuditRows a
                                    INNER JOIN SRC_LLOYDS_DB.dbo.AuditHeader b ON a.lAuditHeaderKey = b.lAuditHeaderKey
                                    LEFT JOIN SRC_LLOYDS_DB.dbo.vSecurityUsers c ON c.lSecurityUserKey = b.lSecurityUserKey
                                    INNER JOIN SRC_LLOYDS_DB.dbo.PolicyActivity PA ON PA.lPolicyActivityKey = a.lAuditObjectInstanceKey
                            WHERE   1 = 1
                                    AND a.lAuditObjectKey = ( SELECT
                                                              lEntityKey
                                                              FROM
                                                              SRC_LLOYDS_DB.dbo.Entity
                                                              WHERE
                                                              sTable = 'PolicyActivity'
                                                            ) --614
                                    AND b.nAuditObject = 1 -- LEAVE HARDCODED TO 1 WHICH IS TABLE, WE ALSO AUDIT METADATA CHANGE WHICH YOU WILL NOT BE CONCERNED WITH
                          ) LUPD ON PA.lPolicyActivityKey = LUPD.lPolicyActivityKey
        WHERE   EIS.lEntityKey = 611
				--THIS IS REQUIRED
                AND ( LUPD.RowNum = 1
                      OR LUPD.RowNum IS NULL
                    );

/*****************************
UPDATE CONTRACT_NBR for policies below. Append letter suffix to contract_nbr when NOT 'A'
*****************************/
            UPDATE  llyds
            SET     CONTRACT_NBR = CASE WHEN RIGHT(CNTRCT_REF, 1) != 'A'
                                        THEN CONTRACT_NBR + RIGHT(CNTRCT_REF,
                                                              1)
                                        ELSE CONTRACT_NBR
                                   END
            FROM    #AssumedContracts llyds
            WHERE   CNTRCT_REF IN ( 'P06672H15A', 'P06672H15B', 'P06791E15A',
                                    'P06791E15B', 'P06791E15C'
									--,'P06915V15A','P06915V15B', 'P06915V15C' 
									)
                    AND RIGHT(CONTRACT_NBR, 1) = '5';

/*
--matching
SELECT lPolicyActivityKey, CONTRACT_NBR FROM #AssumedContracts ORDER BY 1, 2
SELECT lPolicyActivityKey, CONTRACT_NBR FROM EDW_Staging.openbox.Contract ORDER BY 1, 2
*/

--next get the contract sections and status for these contracts

--SELECT COUNT(*) FROM EDW_Staging.openbox.ContractSection

    IF EXISTS (SELECT *  
           FROM   TEMPDB.DBO.SYSOBJECTS  
           WHERE  ID = OBJECT_ID('tempdb.dbo.#AssumedContractSections'))  
     DROP TABLE #AssumedContractSections  


                SELECT  lPolicySectionKey = PS.lPolicySectionKey ,
						cc.lPolicyActivityKey,
						CONTRACT_NBR = CC.CONTRACT_NBR ,
                        CNTRCT_SEC_NBR = CONVERT(VARCHAR(200), CC.CONTRACT_NBR
                        + CONVERT(VARCHAR, PS.lOriginalPolicySectionKey)) ,

						                        CNTRCT_SEC_REF = COALESCE(PS.sSectionReference,
                                                  'Uncoded') ,
                        CNTRCT_SEC_STATUS = COALESCE(ESM.sEntityStateMember,
                                                     'Uncoded')
				INTO    #AssumedContractSections
                FROM    #AssumedContracts CC
                        INNER JOIN SRC_LLOYDS_DB.dbo.PolicyActivity PA ON CC.lPolicyActivityKey = PA.lPolicyActivityKey
                        INNER JOIN SRC_LLOYDS_DB.dbo.PolicySection PS ON PA.lPolicyActivityKey = PS.lPolicyActivityKey          
---LKPS
                        INNER JOIN SRC_LLOYDS_DB.dbo.EntityInstanceStates EIS ON EIS.lInstanceKey = PS.lPolicySectionKey
                        INNER JOIN SRC_LLOYDS_DB.dbo.EntitystateMembers ESM ON ESM.lEntityStateMemberKey = EIS.lEntityStateMemberKey
                        
						LEFT JOIN SRC_LLOYDS_DB.dbo.NumberofSlides NOS ---No equivalent staging table for this
                        ON PS.lNumberofSlidesKey = NOS.lNumberofSlidesKey
                WHERE   EIS.lEntityKey = 614
                        AND ESM.sEntityStateMember <> 'VOID'---Per Dan all void PolicySections should not be loaded

/*
--matching
SELECT CONTRACT_NBR, CNTRCT_SEC_NBR, CNTRCT_SEC_REF, CNTRCT_SEC_STATUS FROM #AssumedContractSections ORDER BY 1, 2, 3, 4
SELECT CONTRACT_NBR, CNTRCT_SEC_NBR, CNTRCT_SEC_REF, CNTRCT_SEC_STATUS FROM EDW_Staging.openbox.ContractSection ORDER BY 1, 2, 3, 4
*/

--now we get the values?

   
	  --
	  --  Audit values
	  --

    --  openboxri SOURCE - PREMIUM
    IF EXISTS (SELECT *  
           FROM   TEMPDB.DBO.SYSOBJECTS  
           WHERE  ID = OBJECT_ID('tempdb.dbo.#OBUnderwriting'))  
     DROP TABLE #OBUnderwriting

  CREATE TABLE #OBUnderwriting (
	  [lPolicySectionKey] [int] NULL,
	  [lPolicyActivityKey] [int] NULL,
	  [CNTRCT_SEC_NBR] [varchar](200) COLLATE SQL_Latin1_General_CP1_CI_AS NULL,
	  [AWAC_EST_PREM] [decimal](22, 2) NULL,
	  [AWAC_EST_PREM_USD] [decimal](22, 2) NULL,
	  EST_PREM_USD [decimal](22, 2) NULL,
	  [lPolicyLiabilityKey] [int] NULL,
	  [AWAC_BRKRG_FEE] [decimal](22, 2) NULL,
	  BRKRG_FEE_USD [decimal](22, 2) NULL,
	  [REV_CD_CD] [varchar](20) COLLATE SQL_Latin1_General_CP1_CI_AS NULL,
	  [REV_CD_DESC] [varchar](200) COLLATE SQL_Latin1_General_CP1_CI_AS NULL
    );

        WITH    CTE_Written_Premium
                  AS ( SELECT   lPolicySectionKey = SD.lpolicysectionkey ,
								lPolicyLiabilityKey = PL.lPolicyLiabilityKey ,
                                lPolicyActivityKey = PA.lPolicyActivityKey ,
                                CNTRCT_SEC_NBR = SD.CNTRCT_SEC_NBR ,
                                AWAC_EST_PREM = CASE WHEN SD.CNTRCT_SEC_STATUS = 'VOID'
                                                          OR SD.CNTRCT_SEC_STATUS LIKE 'Submission%'
                                                          OR SD.CNTRCT_SEC_STATUS LIKE 'Quote%'
                                                          OR SD.CNTRCT_SEC_STATUS LIKE 'Declined%'
                                                     THEN 0
                                                     ELSE CAST(( ( PS.dActualEstimatedLinePC
                                                              / 100 )
                                                              * ( PL.dTotalRatedPremium100 ) ) AS DECIMAL(22,
                                                              2))
                                                END,
                                AWAC_BRKRG_FEE = 0,
								BRKRG_FEE_USD = 0,
                                AWAC_EST_PREM_USD = CASE WHEN SD.CNTRCT_SEC_STATUS = 'VOID'
                                                              OR SD.CNTRCT_SEC_STATUS LIKE 'Submission%'
                                                              OR SD.CNTRCT_SEC_STATUS LIKE 'Quote%'
                                                              OR SD.CNTRCT_SEC_STATUS LIKE 'Declined%'
                                                              OR dLiabilityPremiumROE = 0
                                                         THEN 0
                                                         ELSE CAST(( ( PS.dActualEstimatedLinePC
                                                              / ( PL.dLiabilityPremiumROE
                                                              * 100 ) )
                                                              * ( PL.dTotalRatedPremium100 ) ) AS DECIMAL(22,
                                                              2))
                                                    END,
                                EST_PREM_USD = CASE WHEN SD.CNTRCT_SEC_STATUS = 'VOID'
                                                         OR SD.CNTRCT_SEC_STATUS LIKE 'Submission%'
                                                         OR SD.CNTRCT_SEC_STATUS LIKE 'Quote%'
                                                         OR SD.CNTRCT_SEC_STATUS LIKE 'Declined%'
                                                         OR dLiabilityPremiumROE = 0
                                                    THEN 0
                                                    ELSE CAST(( ( 1
                                                              / dLiabilityPremiumROE )
                                                              * ( PL.dTotalRatedPremium100 ) ) AS DECIMAL(22,
                                                              2))
                                               END ,
                                REV_CD_CD = 'PRM' ,---premium,
                                REV_CD_DESC = 'Premium'
                       FROM     #AssumedContractSections SD
                                INNER JOIN SRC_LLOYDS_DB.dbo.PolicySection PS ON SD.lpolicysectionkey = PS.lPolicySectionKey
                                INNER JOIN SRC_LLOYDS_DB.dbo.PolicyLiability PL ON PL.lPolicySectionKey = SD.lpolicysectionkey
                                INNER JOIN SRC_LLOYDS_DB.dbo.PolicyActivity PA ON PA.lPolicyActivityKey = PS.lPolicyActivityKey

                       UNION ALL
/**************************
Deductions
**************************/
                       SELECT   lPolicySectionKey = SD.lpolicysectionkey ,
								lPolicyLiabilityKey = PL.lPolicyLiabilityKey ,
                                lPolicyActivityKey = PA.lPolicyActivityKey ,
                                CNTRCT_SEC_NBR = SD.CNTRCT_SEC_NBR ,
                                AWAC_EST_PREM = CASE WHEN SD.CNTRCT_SEC_STATUS = 'VOID'
                                                          OR SD.CNTRCT_SEC_STATUS LIKE 'Submission%'
                                                          OR SD.CNTRCT_SEC_STATUS LIKE 'Quote%'
                                                          OR SD.CNTRCT_SEC_STATUS LIKE 'Declined%'
                                                     THEN 0
                                                     ELSE ( ( CASE PLD.bAddition
                                                              WHEN -1 THEN 1
                                                              ELSE -1
                                                              END )
                                                            * CAST(PLD.dDeductionAmountW AS DECIMAL(22,
                                                              2)) )
                                                END ,
								AWAC_BRKRG_FEE = 0,
								BRKRG_FEE_USD = 0,
                                AWAC_EST_PREM_USD = CASE WHEN SD.CNTRCT_SEC_STATUS = 'VOID'
                                                              OR SD.CNTRCT_SEC_STATUS LIKE 'Submission%'
                                                              OR SD.CNTRCT_SEC_STATUS LIKE 'Quote%'
                                                              OR SD.CNTRCT_SEC_STATUS LIKE 'Declined%'
                                                              OR PLD.dPolicyInterestDeductionROE = 0
                                                         THEN 0
                                                         ELSE ( ( CASE PLD.bAddition
                                                              WHEN -1 THEN 1
                                                              ELSE -1
                                                              END )
                                                              * CAST(( PLD.dDeductionAmountW
                                                              / PLD.dPolicyInterestDeductionROE ) AS DECIMAL(22,
                                                              2)) )
                                                    END,
                                EST_PREM_USD = CASE WHEN SD.CNTRCT_SEC_STATUS = 'VOID'
                                                         OR SD.CNTRCT_SEC_STATUS LIKE 'Submission%'
                                                         OR SD.CNTRCT_SEC_STATUS LIKE 'Quote%'
                                                         OR SD.CNTRCT_SEC_STATUS LIKE 'Declined%'
                                                         OR PS.dActualEstimatedLinePC = 0
                                                    THEN 0
                                                    ELSE ( ( CASE PLD.bAddition
                                                              WHEN -1 THEN 1
                                                              ELSE -1
                                                             END )
                                                           * CAST(( ( PLD.dDeductionAmountW
                                                              * 100 )
                                                              / PS.dActualEstimatedLinePC
                                                              / PLD.dPolicyInterestDeductionROE ) AS DECIMAL(22,
                                                              2)) )
                                               END ,
                                REV_CD_CD = COALESCE(TOD.RevenueCode, '-9999') ,
                                REV_CD_DESC = COALESCE(TOD.RevenueCodeName,
                                                       'Uncoded')
                       FROM     #AssumedContractSections SD
                                INNER JOIN SRC_LLOYDS_DB.dbo.PolicySection PS ON SD.lpolicysectionkey = PS.lPolicySectionKey
                                INNER JOIN SRC_LLOYDS_DB.dbo.PolicyLiability PL ON PL.lPolicySectionKey = SD.lpolicysectionkey
                                JOIN SRC_LLOYDS_DB.dbo.PolicyLiabilityDeduction PLD ON PL.lPolicyLiabilityKey = PLD.lPolicyLiabilityKey
                                INNER JOIN SRC_LLOYDS_DB.dbo.PolicyActivity PA ON PA.lPolicyActivityKey = PS.lPolicyActivityKey
								LEFT JOIN 
								(SELECT
	                             'LR' + UPPER(TRIM(CONVERT(VARCHAR,lTypeOfDeductionkey))) AS RevenueCode,
	                             CONVERT(VARCHAR(200),COALESCE(NULLIF(TRIM(sDeduction),''), 'Uncoded')) AS RevenueCodeName,
	                             lTypeOfDeductionKey
                                 FROM SRC_LLOYDS_DB.dbo.TypeOfDeduction) TOD
								 ON PLD.lTypeOfDeductionKey = TOD.lTypeOfDeductionKey
                     )

            INSERT  INTO #OBUnderwriting
                    ( lPolicySectionKey ,
                      lPolicyLiabilityKey ,
                      lPolicyActivityKey ,
                      CNTRCT_SEC_NBR ,
					  AWAC_EST_PREM ,
					  AWAC_BRKRG_FEE ,
					  BRKRG_FEE_USD ,
                      AWAC_EST_PREM_USD ,
					  EST_PREM_USD ,
                      REV_CD_CD ,
                      REV_CD_DESC 
                    )
                    SELECT  lPolicySectionKey ,
                            lPolicyLiabilityKey ,
                            lPolicyActivityKey ,
                            CNTRCT_SEC_NBR ,
							AWAC_EST_PREM ,
							0.00 AS AWAC_BRKRG_FEE ,
							0.00 AS BRKRG_FEE_USD ,
                            AWAC_EST_PREM_USD ,
							EST_PREM_USD ,
                            REV_CD_CD ,
                            REV_CD_DESC 
                    FROM    CTE_Written_Premium;
  
/**********************************
Update BRKRG_FEE for PRM rows
***********************************/
        UPDATE  TDS
        SET     BRKRG_FEE_USD = v_Brokerage.BRKRG_FEE_USD ,
                AWAC_BRKRG_FEE = CAST(( v_Brokerage.AWAC_BRKRG_FEE_USD
/*                                        * TDS.CURR_EXCHANGE_RATE*/ ) AS DECIMAL(22,
                                                              2))
        FROM    #OBUnderwriting TDS
                JOIN ( SELECT   lPolicyLiabilityKey ,
                                SUM(EST_PREM_USD) AS BRKRG_FEE_USD ,
                                SUM(AWAC_EST_PREM_USD) AS AWAC_BRKRG_FEE_USD
                       FROM     #OBUnderwriting
                       WHERE    REV_CD_CD IN ('LR19', 'LR42')---Code for Brokerage Deduction
                       GROUP BY lPolicyLiabilityKey
                     ) v_Brokerage ON TDS.lPolicyLiabilityKey = v_Brokerage.lPolicyLiabilityKey
        WHERE   REV_CD_CD = 'PRM';

		--prod has different figures
--SELECT CNTRCT_SEC_NBR, SUM(AWAC_EST_PREM_USD) AS AWAC_EST_PREM_USD, SUM(BRKRG_FEE_USD) AS BRKRG_FEE_USD FROM #OBUnderwriting GROUP BY CNTRCT_SEC_NBR ORDER BY CNTRCT_SEC_NBR
--SELECT AWAC_EST_PREM_USD, BRKRG_FEE_USD, * FROM #OBUnderwriting WHERE CNTRCT_SEC_NBR = 'P00028X201030'

--SELECT SUM(AWAC_EST_PREM_USD) AS AWAC_EST_PREM_USD, SUM(BRKRG_FEE_USD) AS BRKRG_FEE_USD FROM #OBUnderwriting
--SELECT SUM(AWAC_EST_PREM_USD) AS AWAC_EST_PREM_USD, SUM(AWAC_BRKRG_FEE) AS AWAC_BRKRG_FEE FROM #OBUnderwriting

--SELECT * FROM #OBUnderwriting


	--place audit values in variables for later use
    SELECT @openboxri_Premium = SUM(AWAC_EST_PREM_USD)
    , @openboxri_Brokerage = SUM(AWAC_BRKRG_FEE)
    FROM #OBUnderwriting

  --  openboxri SOURCE - CLAIMS
      IF EXISTS (SELECT *  
           FROM   TEMPDB.DBO.SYSOBJECTS  
           WHERE  ID = OBJECT_ID('tempdb.dbo.#OBClaims'))  
     DROP TABLE #OBClaims  

                        SELECT 'LCL'
                                + CONVERT(VARCHAR(200), CS.lClaimSectionKey) AS CLM_CD ,
                                SUM(CM.dPaidThisTimeOrigShare) AS IDMNT_AMT ,  -- only for payment
                                SUM(CM.dTotalReserveMovementOrigShare) AS CHNG_RESRV
                        INTO #OBClaims
                        FROM    SRC_LLOYDS_DB.dbo.ClaimMovement CM
                                INNER JOIN SRC_LLOYDS_DB.dbo.ClaimSection CS ON CS.lClaimSectionKey = CM.lClaimSectionKey
                                INNER JOIN SRC_LLOYDS_DB.dbo.Claim CL ON CS.lClaimKey = CL.lClaimKey
                                INNER JOIN SRC_LLOYDS_DB.dbo.Policy p ON CL.lPolicyKey = p.lPolicyKey
                                INNER JOIN SRC_LLOYDS_DB.dbo.PolicyFolder PF ON PF.lPolicyFolderKey = p.lPolicyFolderKey
                                JOIN SRC_LLOYDS_DB.dbo.PolicySection PS ON CS.lPolicySectionKey = PS.lPolicySectionKey
                                LEFT JOIN SRC_LLOYDS_DB.dbo.accountperiod ap ON ap.lAccountPeriodKey = CM.lAccountPeriodKey
                                LEFT OUTER JOIN SRC_LLOYDS_DB.dbo.Currency cu1 ON cu1.LCURRENCYKEY = CM.lPaidCcyOrigKey
                                LEFT OUTER JOIN SRC_LLOYDS_DB.dbo.Currency cu2 ON cu2.LCURRENCYKEY = CM.lSettCcyKey
                                LEFT OUTER JOIN SRC_LLOYDS_DB.dbo.Currency cu3 ON cu3.LCURRENCYKEY = CM.lReserveCcyOrigKey
                                LEFT OUTER JOIN -- 
                                ( SELECT    b.dtDateAmended AS LastUpdatedDate ,
                                            CL.lClaimKey ,
                                            ROW_NUMBER() OVER ( PARTITION BY CL.lClaimKey ORDER BY b.dtDateAmended DESC ) AS RowNumD
                                  FROM      SRC_LLOYDS_DB.dbo.AuditRows a
                                            INNER JOIN SRC_LLOYDS_DB.dbo.AuditHeader b ON a.lAuditHeaderKey = b.lAuditHeaderKey
                                            LEFT JOIN SRC_LLOYDS_DB.dbo.vSecurityUsers c ON c.lSecurityUserKey = b.lSecurityUserKey
                                            INNER JOIN SRC_LLOYDS_DB.dbo.Claim CL ON CL.lClaimKey = a.lAuditObjectInstanceKey
                                  WHERE     1 = 1
                                            AND a.lAuditObjectKey = ( SELECT
                                                              lEntityKey
                                                              FROM
                                                              SRC_LLOYDS_DB.dbo.Entity
                                                              WHERE
                                                              sTable = 'Claim'
                                                              ) --614
                                            AND b.nAuditObject = 1 -- LEAVE HARDCODED TO 1 WHICH IS TABLE, WE ALSO AUDIT METADATA CHANGE WHICH YOU WILL NOT BE CONCERNED WITH
                                ) LUPD ON LUPD.lClaimKey = CL.lClaimKey
                                          AND RowNumD = 1
                                LEFT OUTER JOIN -- 
                                ( SELECT    b.dtDateAmended AS EntryDate ,
                                            CL.lClaimKey ,
                                            ROW_NUMBER() OVER ( PARTITION BY CL.lClaimKey ORDER BY b.dtDateAmended ASC ) AS RowNumA
                                  FROM      SRC_LLOYDS_DB.dbo.AuditRows a
                                            INNER JOIN SRC_LLOYDS_DB.dbo.AuditHeader b ON a.lAuditHeaderKey = b.lAuditHeaderKey
                                            LEFT JOIN SRC_LLOYDS_DB.dbo.vSecurityUsers c ON c.lSecurityUserKey = b.lSecurityUserKey
                                            INNER JOIN SRC_LLOYDS_DB.dbo.Claim CL ON CL.lClaimKey = a.lAuditObjectInstanceKey
                                  WHERE     1 = 1
                                            AND a.lAuditObjectKey = ( SELECT
                                                              lEntityKey
                                                              FROM
                                                              SRC_LLOYDS_DB.dbo.Entity
                                                              WHERE
                                                              sTable = 'Claim'
                                                              ) --614
                                            AND b.nAuditObject = 1 -- LEAVE HARDCODED TO 1 WHICH IS TABLE, WE ALSO AUDIT METADATA CHANGE WHICH YOU WILL NOT BE CONCERNED WITH
                                ) LUPA ON LUPA.lClaimKey = CL.lClaimKey
                                          AND RowNumA = 1
                                LEFT JOIN SRC_LLOYDS_DB.lkp.LOOKUP_BANK_ACCOUNT lba ON ( PS.lTypeOfTrustFundKey = lba.lTypeOfTrustFundKey
                                                              AND CM.lSettCcyKey = lba.lSettlementCurrencyKey
                                                              )
                                INNER JOIN SRC_LLOYDS_DB.dbo.Typeofreportinglayer rl ON PS.lTypeOfReportingLayerKey = rl.lTypeOfReportingLayerKey
                                INNER JOIN SRC_LLOYDS_DB.dbo.TypeOfProductgroup pg ON pg.lTypeOfProductGroupKey = rl.lTypeOfProductGroupKey
                        WHERE   CM.lTransactionTypeKey = 15 --indemnity
                                AND pg.sCode = 'RI'
                        --AND CM.lClaimSectionKey = '10003'
                        GROUP BY 'LCL' + CONVERT(VARCHAR(200), CS.lClaimSectionKey)
                        HAVING (SUM(dPaidThisTimeOrigShare) ! = 0 OR SUM(dTotalReserveMovementOrigShare) != 0)
                        ORDER BY 'LCL' + CONVERT(VARCHAR(200), CS.lClaimSectionKey)


  SELECT
   @openboxri_GrossLossALAEPaid = SUM(IDMNT_AMT)
  ,@openboxri_GrossLossALAEReserves = SUM(CHNG_RESRV)
  FROM #OBClaims
  WHERE 1 = 1

  --Openbox direct premium AR1323
    ;WITH    policy_list
          AS ( SELECT    DISTINCT
                        p.sPolicyReference COLLATE DATABASE_DEFAULT AS PLCY_NBR
               FROM     SRC_LLOYDS_DB.dbo.PolicySection ps
                        JOIN SRC_LLOYDS_DB.dbo.PolicyActivity pa ON ps.lPolicyActivityKey = pa.lPolicyActivityKey
                        JOIN SRC_LLOYDS_DB.dbo.Policy p ON p.lActivePolicyActivityKey = pa.lPolicyActivityKey
                        JOIN SRC_LLOYDS_DB.dbo.PolicyLiability pl ON pl.lPolicySectionKey = ps.lPolicySectionKey
                        JOIN Insight.mapping.policies ip ON p.lPolicyKey = ip.external_key
                                                            AND ip.end_day_key IS NULL
                                                            AND ip.source_key = 1
                        JOIN Insight.dbo.business_types bt ON bt.business_type_key = ip.business_type_key
                        LEFT JOIN SRC_LLOYDS_DB.dbo.EntityInstanceStates EIS ON EIS.lInstanceKey = ps.lPolicySectionKey
                        LEFT JOIN SRC_LLOYDS_DB.dbo.EntitystateMembers ESM ON ESM.lEntityStateMemberKey = EIS.lEntityStateMemberKey
                        LEFT JOIN SRC_LLOYDS_DB.dbo.Currency c ON c.LCURRENCYKEY = pl.lLiabilityPremiumCcyKey
               WHERE    EIS.lEntityKey = 614
                        AND bt.business_type_name = 'direct'
                        AND ESM.sEntityStateMember NOT IN (
                        'Submission Data Entry',
                                                              --'Written',
                        'Declined', 'Quoted', 'NTU' )
             )
    SELECT  @SRC_Lloyds_DB_Openbox_Premium = SUM(ISNULL(SRC_LLOYDS_DB_PREMIUM, 0)) 
    FROM    policy_list plist
            LEFT JOIN ( SELECT  PLCY_NBR ,
                                SRC_LLOYDS_DB_PREMIUM ,
                                status_name
                        FROM    ( SELECT    p.sPolicyReference AS PLCY_NBR ,
                                            ESM.sEntityStateMember AS status_name ,
                                            SRC_LLOYDS_DB_PREMIUM = SUM(CASE
                                                              WHEN ESM.sEntityStateMember IN (
                                                              'Submission Data Entry',
                                                              --'Written',
                                                              'Declined',
                                                              'Quoted', 'Void', 'NTU' )
                                                              THEN 0
                                                              ELSE CAST(( ( ISNULL((NULLIF(ps.dActualSignedLinePC,0)),
                                                              ps.dActualEstimatedLinePC)
                                                              / 100 )
                                                              * ( pl.dTotalRatedPremium100 ) ) AS DECIMAL(22,
                                                              2))
                                                              END) 
                                  FROM      SRC_LLOYDS_DB.dbo.PolicySection ps
                                            JOIN SRC_LLOYDS_DB.dbo.PolicyActivity pa ON ps.lPolicyActivityKey = pa.lPolicyActivityKey
                                            JOIN SRC_LLOYDS_DB.dbo.Policy p ON p.lActivePolicyActivityKey = pa.lPolicyActivityKey
                                            JOIN SRC_LLOYDS_DB.dbo.PolicyLiability pl ON pl.lPolicySectionKey = ps.lPolicySectionKey
                                            JOIN Insight.mapping.policies ip ON p.lPolicyKey = ip.external_key
                                                              AND ip.end_day_key IS NULL
                                                              AND ip.source_key = 1
                                            JOIN Insight.dbo.business_types bt ON bt.business_type_key = ip.business_type_key
                                            LEFT JOIN SRC_LLOYDS_DB.dbo.EntityInstanceStates EIS ON EIS.lInstanceKey = ps.lPolicySectionKey
                                            LEFT JOIN SRC_LLOYDS_DB.dbo.EntitystateMembers ESM ON ESM.lEntityStateMemberKey = EIS.lEntityStateMemberKey
                                            LEFT JOIN SRC_LLOYDS_DB.dbo.Currency c ON c.LCURRENCYKEY = pl.lLiabilityPremiumCcyKey
                                  WHERE     EIS.lEntityKey = 614
                                            AND bt.business_type_name = 'direct'
                                            AND ESM.sEntityStateMember NOT IN (
                                            'Submission Data Entry',
                                                              --'Written',
                                            'Declined', 'Quoted', 'Void' )
                                  GROUP BY  p.sPolicyReference ,
                                            ESM.sEntityStateMember
                                ) l
                        WHERE   SRC_LLOYDS_DB_PREMIUM != 0
   --ORDER BY l.PLCY_NBR
                      ) AS a ON a.PLCY_NBR = plist.PLCY_NBR


--OB Brokerage and Commission

	;WITH ob AS (

              SELECT	'openbox' AS source_system ,
						ob_deductions.policy_number ,
                        ob_deductions.status_name ,
                        SUM(ob_deductions.amount_orig) AS amount_orig ,
                        SUM(ob_deductions.amount_usd) AS amount_usd ,
                        ob_deductions.amount_type 
              FROM (
              SELECT  p.sPolicyReference policy_number,
                           ESM.sEntityStateMember AS status_name ,
						   CASE
								WHEN p.sPolicyReference = 'P06837L14A' THEN pld.dDeductionAmountW  
								WHEN PS.dActualSignedLinePC IS NOT NULL THEN pld.dDeductionAmountS 
								WHEN PS.dActualSignedLinePC IS NULL THEN pld.dDeductionAmountW 
							END * case when pld.bAddition = -1 then -1 else 1 end amount_orig,
						   CASE
								WHEN p.sPolicyReference = 'P06837L14A' THEN pld.dDeductionAmountW / pld.dPolicyInterestDeductionROE
								WHEN PS.dActualSignedLinePC IS NOT NULL THEN pld.dDeductionAmountS / pld.dPolicyInterestDeductionROE
								WHEN PS.dActualSignedLinePC IS NULL THEN pld.dDeductionAmountW / pld.dPolicyInterestDeductionROE
							END * case when pld.bAddition = -1 then -1 else 1 end AS amount_usd,                           
                           CASE 
								  WHEN tod.ltypeofdeductionkey IN (12,15,16,17,22,23,28) THEN 'commission'
                                  WHEN tod.ltypeofdeductionkey IN (7,8,10,14,19,26,37,42) THEN 'brokerage'  -- added 42
								  --WHEN tod.ltypeofdeductionkey IN (7,8,10,14,19,26,37) THEN 'brokerage'
								  WHEN tod.ltypeofdeductionkey IN (1,11,21,35) THEN 'tax'
								  ELSE CAST(tod.ltypeofdeductionkey AS VARCHAR(30))
                           END AS amount_type ,
						   tod.ltypeofdeductionkey
              FROM    SRC_LLOYDS_DB.dbo.Policy p
                     INNER JOIN SRC_LLOYDS_DB.dbo.PolicySection ps ON ps.lPolicyKey = p.lPolicyKey
                     INNER JOIN SRC_LLOYDS_DB.dbo.PolicyActivity pa ON p.lActivePolicyActivityKey = pa.lPolicyActivityKey
                     INNER JOIN SRC_LLOYDS_DB.dbo.PolicyLiabilityDeduction pld ON p.lPolicyKey = pld.lPolicyKey
                                                                                         AND ps.lPolicySectionKey = pld.lPolicySectionKey
                                                                                         AND pa.lPolicyActivityKey = pld.lPolicyActivityKey
                     INNER JOIN Insight.mapping.policies ip ON p.lPolicyKey = ip.external_key
                                                                                         AND ip.end_day_key IS NULL
                                                                                         AND ip.source_key = 1
                     INNER JOIN Insight.dbo.business_types bt ON bt.business_type_key = ip.business_type_key
                     INNER JOIN SRC_LLOYDS_DB.dbo.TypeOfDeduction tod ON tod.ltypeofdeductionkey = pld.ltypeofdeductionkey    
                     LEFT JOIN SRC_LLOYDS_DB.dbo.EntityInstanceStates EIS ON EIS.lInstanceKey = ps.lPolicySectionKey
                     LEFT JOIN SRC_LLOYDS_DB.dbo.EntitystateMembers ESM ON ESM.lEntityStateMemberKey = EIS.lEntityStateMemberKey                                                                     
              WHERE   1 = 1
                          AND EIS.lEntityKey = 614
                           AND bt.business_type_name = 'direct'
                           AND ESM.sEntityStateMember NOT IN ( 'Submission Data Entry','Declined', 'Quoted', 'Void', 'NTU' )
                           --AND tod.ltypeofdeductionkey IN (16,15,19,35)
						   --AND p.sPolicyReference IN ('P15474D17A','P22649A18A','P19067F18A','P15472G17A','P15473S17A','P19068Q18A','P02490C15A','P07859Z15A','P09902C15A','P10206Z15A','P19066X18A','P24883X19A')
              ) AS ob_deductions
              GROUP BY ob_deductions.policy_number ,
                        ob_deductions.amount_type ,
                        ob_deductions.status_name
						)


SELECT openbox.policy_number
	, openbox.commission_usd AS commission_usd_openbox
	, openbox.brokerage_usd AS brokerage_usd_openbox
	, openbox.tax_usd AS tax_usd_openbox
	into #Diffs
FROM 

(
SELECT source_system
	   , policy_number
       , premium AS premium_usd
       , COALESCE(commission,0)  AS commission_usd
       , COALESCE(brokerage,0)  AS brokerage_usd
	   , COALESCE(tax, 0)  AS tax_usd
FROM (
SELECT ob.source_system ,
	   ob.policy_number ,
       ob.status_name ,
       ob.amount_usd ,
       ob.amount_type
FROM ob) p 
PIVOT (SUM(amount_usd) 
FOR amount_type IN ([premium],[commission],[brokerage],[tax])
) AS pvt ) as openbox
  	
select @SRC_Lloyds_DB_Openbox_Brokerage = sum(brokerage_usd_openbox)*-1,
@SRC_Lloyds_DB_Openbox_Commission = sum(commission_usd_openbox)*-1
From #Diffs

-- Gross loss and alae paid
	--openbox
	select
      @vnSCRClaimReserveDirectAssumed = isnull(SUM(CM.dTotalReserveMovementOrigShare ),0)
    , @vnSCRClaimPaymentDirectAssumed = isnull(SUM(CM.dPaidThisTimeOrigShare ),0)
    from
    SRC_LLOYDS_DB.dbo.ClaimMovement CM
    JOIN SRC_LLOYDS_DB.dbo.ClaimSection CS ON CM.lClaimSectionKey=CS.lClaimSectionKey
    JOIN SRC_LLOYDS_DB.dbo.PolicySection PS ON PS.lPolicySectionKey=CS.lPolicySectionKey

	/*  Added to exlcude LF transactions  */
	LEFT JOIN SRC_LLOYDS_DB.dbo.ClaimBureauLloyds CBL ON CBL.lClaimKey = CM.lClaimKey
	LEFT JOIN SRC_LLOYDS_DB.dbo.TypeOfFILCode4 TFIL4 ON TFIL4.lTypeOfFILCode4Key = CBL.lLatestTypeOfFILCode4Key

    WHERE ps.sSectionReference not like '0%'

	--there is a difference in this clause in EDW_Staging.openbox.usp_load_TDS_Claims - usp_load_TDS_Claims makes the reserve (movement)
	--amounts zero if the transaction amount is non-zero. This clause (in this proc) does not take that into account and excludes
	--all 'LF' records. That is why the list of lClaimMovementKeys to exclude gets longer...
    AND (isnull(TFIL4.sFILCode4,'*')   not like 'LF%'	 OR   CM.lClaimMovementKey in ( 45052,65500,86964, 164346, 175748,
				60208,122617,165565,182285,182286,103005,162987,175765,89704,162972,177641,136361,158241,176525,380758))

  -- Write the values stored in variables to our temporary table in preparation to write to the audit results table    
  UPDATE #MeasureResults
  SET src_value = @openboxri_Premium
  WHERE measure_name = 'OpenBox RI Premium'
  
  UPDATE #MeasureResults
  SET src_value = @openboxri_Brokerage
  WHERE measure_name = 'OpenBox RI Brokerage'
  
  UPDATE #MeasureResults
  SET src_value = @openboxri_GrossLossALAEPaid
  WHERE measure_name = 'OpenBox RI Gross Loss ALAE Paid'

  UPDATE #MeasureResults
  SET src_value = @openboxri_GrossLossALAEReserves
  WHERE measure_name = 'OpenBox RI Gross Loss ALAE Reserves'

  -- Write the values stored in variables to our temporary table in preparation to write to the audit results table
  UPDATE #MeasureResults
  SET src_value = @SRC_Lloyds_DB_Openbox_Premium
  WHERE measure_name = 'OpenBox Premium'

  UPDATE #MeasureResults
  SET src_value = @SRC_Lloyds_DB_Openbox_Brokerage
  WHERE measure_name = 'OpenBox Brokerage'
    
  UPDATE #MeasureResults
  SET src_value = @SRC_Lloyds_DB_Openbox_Commission
  WHERE measure_name = 'Openbox Commission'

  UPDATE #MeasureResults
  SET src_value = @vnSCRClaimPaymentDirectAssumed
  WHERE measure_name = 'Openbox Gross Loss ALAE Paid'

  UPDATE #MeasureResults
  SET src_value = @vnSCRClaimReserveDirectAssumed
  WHERE measure_name = 'Openbox Gross Loss ALAE Reserves'

    -- Calculate the difference between the sources
    UPDATE #MeasureResults
    SET diff_between_edw_and_src = ((edw_value - src_value) - known_variance)
    
    -- Set the error message to describe the next step
    SET @vs_user_message = 'Error updating audit values in EDW_Staging.dbo.audit_result.'
    
		--Write to the audit results table inside a transaction to ensure the existing audit values are marked as old
		-- and the new values inserted as part of the same task.
	  BEGIN TRANSACTION 
	  
    	--SELECT * FROM #MeasureResults
    	
	  UPDATE ar
      SET ar.is_current = 0
      --SELECT ar.is_current
      FROM dbo.audit_result ar
      JOIN #MeasureResults mr
      ON ar.measure_key = mr.measure_key
      WHERE ar.is_current = 1

      INSERT INTO dbo.audit_result (measure_key, audit_datetime, edw_value, src_value
      , known_variance, diff_between_edw_and_src, is_current)
      SELECT DISTINCT measure_key, @vdt_process_start_datetime AS audit_datetime, edw_value, src_value
      , known_variance, diff_between_edw_and_src, 1 AS is_current
      FROM #MeasureResults

      /*Gather info for etl_controller*/

      SET @vn_rows_processed = ROWCOUNT_BIG()
      SET @vdt_process_end_datetime = CURRENT_TIMESTAMP

      /*Update etl_controller:*/
                   
     EXEC etl.dbo.update_etl_controller @ps_process_name = @vs_process_name,
        @pn_rows_processed = @vn_rows_processed,
        @pdt_process_start_datetime = @vdt_process_start_datetime,
        @pdt_data_datetime = @vdt_process_start_datetime,
        @pdt_process_end_datetime = @vdt_process_end_datetime,
        @pn_error_number = @vn_error, @ps_comment = NULL,
        @pn_max_processed_event_id = @vn_max_event_id
        
    COMMIT TRANSACTION 

    END TRY

    BEGIN CATCH
        
        IF @@TRANCOUNT > 0 
            BEGIN
                ROLLBACK TRANSACTION ;
            END
        SET @vdt_process_end_datetime = CURRENT_TIMESTAMP

		/*Update etl_controller:*/

         EXEC etl.dbo.update_etl_controller @ps_process_name = @vs_process_name,
            @pn_rows_processed = @vn_rows_processed,
            @pdt_process_start_datetime = @vdt_process_start_datetime,
            @pdt_data_datetime = @vdt_process_start_datetime,
            @pdt_process_end_datetime = @vdt_process_end_datetime,
            @pn_error_number = @vn_error, @ps_comment = @vs_user_message,
            @pn_max_processed_event_id = @vn_max_event_id
            
		/*Log error in error_log table */

        EXEC etl.dbo.insert_error_log @process_name = @vs_process_name,
            @object_name = @vs_object_name, @user_message = @vs_user_message,
            @status = 0, @remedy = 'Contact EDW team'

		/*Raise error to SQL Agent*/

        SET @vs_user_message = ERROR_MESSAGE() ;
        SET @vn_error_severity = ERROR_SEVERITY() ;
        SET @vn_error_state = ERROR_STATE() ;

        RAISERROR ( @vs_user_message, @vn_error_severity, @vn_error_state )

    END CATCH

