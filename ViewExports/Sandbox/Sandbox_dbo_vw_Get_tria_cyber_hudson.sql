
 CREATE    VIEW dbo.vw_Get_tria_cyber_hudson
AS

--DECLARE v_accounting_period_date CHAR(4)=(SELECT YEAR(GETDATE())-1);

WITH CTE_TBL AS (
    SELECT 
    v_accounting_period_date=CAST((SELECT YEAR(GETDATE())-1) AS CHAR(4)))
SELECT 1 AS id,
       'Total  ' + MAX(v_accounting_period_date)+ ' TRIP-Eligible DEP (All Cyber Policies)' AS Element,
       SUM(   CASE
                  WHEN tddh.[Is Standalone Cyber Policy? Y or N] = 'Y' THEN
                      tddh.[TRIP-Eligible DEP (all policies)]
                  ELSE
                      0
              END
          ) AS [Total + v_accounting_period_date+ TRIP-Eligible DEP (All Cyber Policies)_Standalone],
       SUM(   CASE
                  WHEN tddh. [Is Cyber Policy as Part of Package Policy? Y or N]= 'Y' THEN
                      tddh.[TRIP-Eligible DEP (all policies)]
                  ELSE
                      0
              END
          ) AS [Total + v_accounting_period_date+ TRIP-Eligible DEP (All Cyber Policies)]
FROM dbo.TRIA_Data_ded_hudson AS tddh,CTE_TBL
WHERE tddh. [Is Cyber Policy as Part of Package Policy? Y or N]= 'Y'
      OR tddh.[Is Standalone Cyber Policy? Y or N] = 'Y'
UNION
SELECT 2 AS id,
       'Total  ' + MAX(v_accounting_period_date)+ ' Cyber DEP in TRIP-Eligible Lines of Insurance (Terrorism Risk Coverage Declined)' AS Element,
       SUM(   CASE
                  WHEN tddh.[Is Standalone Cyber Policy? Y or N] = 'Y' THEN
                      [Policyholder Deductibles for TRIP Eligible Property Policies (Terrorism Risk Coverage Declined)]
                  ELSE
                      0
              END
          ) AS [Total + v_accounting_period_date+ TRIP-Eligible DEP (All Cyber Policies)_Standalone],
       SUM(   CASE
                  WHEN tddh. [Is Cyber Policy as Part of Package Policy? Y or N]= 'Y' THEN
                      [Policyholder Deductibles for TRIP Eligible Property Policies (Terrorism Risk Coverage Declined)]
                  ELSE
                      0
              END
          ) AS [Total + v_accounting_period_date+ TRIP-Eligible DEP (All Cyber Policies)]
FROM dbo.TRIA_Data_ded_hudson AS tddh,CTE_TBL
WHERE tddh. [Is Cyber Policy as Part of Package Policy? Y or N]= 'Y'
      OR tddh.[Is Standalone Cyber Policy? Y or N] = 'Y'
UNION
SELECT 3 AS id,
       'Total  ' + MAX(v_accounting_period_date)+ ' Cyber DEP in TRIP-Eligible Lines Insurance (Terrorism Risk Coverage Provided)' AS Element,
       SUM(   CASE
                  WHEN tddh.[Is Standalone Cyber Policy? Y or N] = 'Y' THEN
                      [Policyholder Deductibles for TRIP Eligible Property Policies (Terrorism Risk Coverage Provided)]
                  ELSE
                      0
              END
          ) AS [Total + v_accounting_period_date+ TRIP-Eligible DEP (All Cyber Policies)_Standalone],
       SUM(   CASE
                  WHEN tddh. [Is Cyber Policy as Part of Package Policy? Y or N]= 'Y' THEN
                      [Policyholder Deductibles for TRIP Eligible Property Policies (Terrorism Risk Coverage Provided)]
                  ELSE
                      0
              END
          ) AS [Total + v_accounting_period_date+ TRIP-Eligible DEP (All Cyber Policies)]
FROM dbo.TRIA_Data_ded_hudson AS tddh,CTE_TBL
WHERE tddh. [Is Cyber Policy as Part of Package Policy? Y or N]= 'Y'
      OR tddh.[Is Standalone Cyber Policy? Y or N] = 'Y' --[TRIP-Eligible DEP when Terrorism Risk Coverage Premium Charged]
UNION
SELECT 4 AS id,
       'Total  ' + MAX(v_accounting_period_date)+ ' TRIP-Eligible Charged for Terrorism Risk Coverage Under Cyber Policies' AS Element,
       SUM(   CASE
                  WHEN tddh.[Is Standalone Cyber Policy? Y or N] = 'Y' THEN
                      [TRIP-Eligible DEP when Terrorism Risk Coverage Premium Charged]
                  ELSE
                      0
              END
          ) AS [Total + v_accounting_period_date+ TRIP-Eligible DEP (All Cyber Policies)_Standalone],
       SUM(   CASE
                  WHEN tddh. [Is Cyber Policy as Part of Package Policy? Y or N]= 'Y' THEN
                      [TRIP-Eligible DEP when Terrorism Risk Coverage Premium Charged]
                  ELSE
                      0
              END
          ) AS [Total + v_accounting_period_date+ TRIP-Eligible DEP (All Cyber Policies)]
FROM dbo.TRIA_Data_ded_hudson AS tddh,CTE_TBL
WHERE tddh. [Is Cyber Policy as Part of Package Policy? Y or N]= 'Y'
      OR tddh.[Is Standalone Cyber Policy? Y or N] = 'Y' --Total 2021 Non-Trip-Eligible DEP (All Cyber Policies) 
UNION
SELECT 5 AS id,
       'Total  ' + MAX(v_accounting_period_date)+ ' Non-Trip-Eligible DEP (All Cyber Policies)' AS Element,
       SUM(   CASE
                  WHEN tddh.[Is Standalone Cyber Policy? Y or N] = 'Y' THEN
                      [Disclosed Terrorism Risk Coverage DEP Charged]
                  ELSE
                      0
              END
          ) AS [Total + v_accounting_period_date+ TRIP-Eligible DEP (All Cyber Policies)_Standalone],
       SUM(   CASE
                  WHEN tddh. [Is Cyber Policy as Part of Package Policy? Y or N]= 'Y' THEN
                      [Disclosed Terrorism Risk Coverage DEP Charged]
                  ELSE
                      0
              END
          ) AS [Total + v_accounting_period_date+ TRIP-Eligible DEP (All Cyber Policies)]
FROM dbo.TRIA_Data_ded_hudson AS tddh,CTE_TBL
WHERE tddh. [Is Cyber Policy as Part of Package Policy? Y or N]= 'Y'
      OR tddh.[Is Standalone Cyber Policy? Y or N] = 'Y' --Total 2021 Number of Cyber Policies Issued in TRIP-Eligible Lines of Insurance 
UNION
SELECT 6 AS id,
       'Total  ' + MAX(v_accounting_period_date)+ ' Number of Cyber Policies Issued in TRIP-Eligible Lines of Insurance' AS Element,
       SUM(   CASE
                  WHEN tddh.[Is Standalone Cyber Policy? Y or N] = 'Y' THEN
                      [Number of Policies by Line (Terrorism Coverage Provided for $0 Charge)]
                  ELSE
                      0
              END
          ) AS [Total + v_accounting_period_date+ TRIP-Eligible DEP (All Cyber Policies)_Standalone],
       SUM(   CASE
                  WHEN tddh. [Is Cyber Policy as Part of Package Policy? Y or N]= 'Y' THEN
                      [Number of Policies by Line (Terrorism Coverage Provided for $0 Charge)]
                  ELSE
                      0
              END
          ) AS [Total + v_accounting_period_date+ TRIP-Eligible DEP (All Cyber Policies)]
FROM dbo.TRIA_Data_ded_hudson AS tddh,CTE_TBL
WHERE tddh. [Is Cyber Policy as Part of Package Policy? Y or N]= 'Y'
      OR tddh.[Is Standalone Cyber Policy? Y or N] = 'Y' --Total 2021 Number of Cyber Policies Issued (Terrorism Risk Coverage Provided)  
UNION
SELECT 7 AS id,
       'Total  ' + MAX(v_accounting_period_date)+ ' Number of Cyber Policies Issued (Terrorism Risk Coverage Provided)' AS Element,
       SUM(   CASE
                  WHEN tddh.[Is Standalone Cyber Policy? Y or N] = 'Y' THEN
                      [Number of Policies by Line (Terrorism Coverage Premium Charged)]
                  ELSE
                      0
              END
          ) AS [Total + v_accounting_period_date+ TRIP-Eligible DEP (All Cyber Policies)_Standalone],
       SUM(   CASE
                  WHEN tddh. [Is Cyber Policy as Part of Package Policy? Y or N]= 'Y' THEN
                      [Number of Policies by Line (Terrorism Coverage Premium Charged)]
                  ELSE
                      0
              END
          ) AS [Total + v_accounting_period_date+ TRIP-Eligible DEP (All Cyber Policies)]
FROM dbo.TRIA_Data_ded_hudson AS tddh,CTE_TBL
WHERE tddh. [Is Cyber Policy as Part of Package Policy? Y or N]= 'Y'
      OR tddh.[Is Standalone Cyber Policy? Y or N] = 'Y' --Total 2021 Number of Cyber Policies Issued in Non-TRIP-Eligible Line of Insurance  
UNION
SELECT 8 AS id,
       'Total  ' + MAX(v_accounting_period_date)+ ' Number of Cyber Policies Issued in Non-TRIP-Eligible Line of Insurance' AS Element,
       SUM(   CASE
                  WHEN tddh.[Is Standalone Cyber Policy? Y or N] = 'Y' THEN
                      [Number of Policies by Line (Terrorism Coverage Not Purchased)]
                  ELSE
                      0
              END
          ) AS [Total + v_accounting_period_date+ TRIP-Eligible DEP (All Cyber Policies)_Standalone],
       SUM(   CASE
                  WHEN tddh. [Is Cyber Policy as Part of Package Policy? Y or N]= 'Y' THEN
                      [Number of Policies by Line (Terrorism Coverage Not Purchased)]
                  ELSE
                      0
              END
          ) AS [Total + v_accounting_period_date+ TRIP-Eligible DEP (All Cyber Policies)]
FROM dbo.TRIA_Data_ded_hudson AS tddh,CTE_TBL
WHERE tddh. [Is Cyber Policy as Part of Package Policy? Y or N]= 'Y'
      OR tddh.[Is Standalone Cyber Policy? Y or N] = 'Y'
UNION --Total 2021 Number of all Cyber Polices Issued 
SELECT 9,
       'Total ' + MAX(v_accounting_period_date)+ ' Number of all Cyber Polices Issued' AS Element,
       SUM(   CASE
                  WHEN tddh.[Is Standalone Cyber Policy? Y or N] = 'Y' THEN
                      [Number of Policies by Line of Business]
                  ELSE
                      0
              END
          ) AS [Total + v_accounting_period_date+ TRIP-Eligible DEP (All Cyber Policies)_Standalone],
       SUM(   CASE
                  WHEN tddh. [Is Cyber Policy as Part of Package Policy? Y or N]= 'Y' THEN
                      [Number of Policies by Line of Business]
                  ELSE
                      0
              END
          ) AS [Total + v_accounting_period_date+ TRIP-Eligible DEP (All Cyber Policies)]
FROM dbo.TRIA_Data_ded_hudson AS tddh,CTE_TBL
WHERE tddh. [Is Cyber Policy as Part of Package Policy? Y or N]= 'Y'
      OR tddh.[Is Standalone Cyber Policy? Y or N] = 'Y' --SELECT   [Number of Policies by Line of Business] FROM dbo.TRIA_Data_ded_hudson --TRIP-Eligible DEP (all policies) 
UNION
SELECT 222 AS ID,
       Element,
       valuess,
       0
FROM
(
    SELECT COUNT(   CASE
                        WHEN
                        (
                            ISNULL(LWcyber.AWCYBER_NUM_EMPLOYEES, 0) > 0
                            AND ISNULL(LWcyber.AWCYBER_NUM_EMPLOYEES, 0) <= 100
                        ) THEN
                            1
                    END
                ) AS 'Total 2021 Number of all Cyber Policies Issued to Small Policyholders (100 or fewer employees)',
           COUNT(   CASE
                        WHEN
                        (
                            ISNULL(LWcyber.AWCYBER_NUM_EMPLOYEES, 0) > 100
                            AND ISNULL(LWcyber.AWCYBER_NUM_EMPLOYEES, 0) <= 500
                        ) THEN
                            1
                    END
                ) AS 'Total 2021 Number of all Cyber Policies Issued to Medium Policyholders (101-500 employees)',
           COUNT(   CASE
                        WHEN (ISNULL(LWcyber.AWCYBER_NUM_EMPLOYEES, 0) > 500) THEN
                            1
                    END
                ) AS 'Total 2021 Number of all Cyber Policies Issued to Large Policyholders (500 or more employees)',
           COUNT(   CASE
                        WHEN (ISNULL(LWcyber.AWCYBER_NUM_EMPLOYEES, 0) = 0) THEN
                            1
                    END
                ) AS 'Total 2021 Number of all Cyber Policies Issued to Large Policyholders (employees count Notavailable)'
    FROM Sandbox.dbo.TRIA_Data_ded_hudson AS tddh JOIN CTE_TBL ON 1=1
        INNER JOIN EDW_PREPROD.dbo.LOOKUP_DRAGON_POLICY_AWCYBER LWcyber
            ON LWcyber.PLCY_NBR = tddh.[Policy Number] COLLATE SQL_Latin1_General_CP1_CI_AS
    WHERE tddh. [Is Cyber Policy as Part of Package Policy? Y or N]= 'Y'
          OR tddh.[Is Standalone Cyber Policy? Y or N] = 'Y'
) P
    UNPIVOT
    (
        valuess
        FOR Element IN ([Total 2021 Number of all Cyber Policies Issued to Small Policyholders (100 or fewer employees)],
                        [Total 2021 Number of all Cyber Policies Issued to Medium Policyholders (101-500 employees)],
                        [Total 2021 Number of all Cyber Policies Issued to Large Policyholders (500 or more employees)],
                        [Total 2021 Number of all Cyber Policies Issued to Large Policyholders (employees count Notavailable)]
                       )	   
    ) AS unpvt
UNION
SELECT 111 AS id,
       Element,
       valuess,
       0
FROM
(
    SELECT SUM(   CASE
                      WHEN
                      (
                          ISNULL(LWcyber.AWCYBER_NUM_EMPLOYEES, 0) > 0
                          AND ISNULL(LWcyber.AWCYBER_NUM_EMPLOYEES, 0) <= 100
                      ) THEN
                          tddh.[TRIP-Eligible DEP (all policies)]
                      ELSE
                          0
                  END
              ) AS 'Total 2021 DEP of all Cyber Policies Issued to Small Policyholders (100 or fewer employees)',
           SUM(   CASE
                      WHEN
                      (
                          ISNULL(LWcyber.AWCYBER_NUM_EMPLOYEES, 0) > 100
                          AND ISNULL(LWcyber.AWCYBER_NUM_EMPLOYEES, 0) <= 500
                      ) THEN
                          tddh.[TRIP-Eligible DEP (all policies)]
                      ELSE
                          0
                  END
              ) AS 'Total 2021 DEP of all Cyber Policies Issued to Medium Policyholders (101-500 employees)',
           SUM(   CASE
                      WHEN (ISNULL(LWcyber.AWCYBER_NUM_EMPLOYEES, 0) > 500) THEN
                          tddh.[TRIP-Eligible DEP (all policies)]
                      ELSE
                          0
                  END
              ) AS 'Total 2021 DEP of all Cyber Policies Issued to Large Policyholders (500 or more employees)',
           SUM(   CASE
                      WHEN (ISNULL(LWcyber.AWCYBER_NUM_EMPLOYEES, 0) = 0) THEN
                          tddh.[TRIP-Eligible DEP (all policies)]
                      ELSE
                          0
                  END
              ) AS 'Total 2021 DEP of all Cyber Policies Issued to Large Policyholders (employees count Notavailable)'
    FROM Sandbox.dbo.TRIA_Data_ded_hudson AS tddh JOIN CTE_TBL ON 1=1
        INNER JOIN EDW_PREPROD.dbo.LOOKUP_DRAGON_POLICY_AWCYBER LWcyber
            ON LWcyber.PLCY_NBR = tddh.[Policy Number] COLLATE SQL_Latin1_General_CP1_CI_AS
    WHERE tddh. [Is Cyber Policy as Part of Package Policy? Y or N]= 'Y'
          OR tddh.[Is Standalone Cyber Policy? Y or N] = 'Y'
) P
    UNPIVOT
    (
        valuess
        FOR Element IN ([Total 2021 DEP of all Cyber Policies Issued to Small Policyholders (100 or fewer employees)],
                        [Total 2021 DEP of all Cyber Policies Issued to Medium Policyholders (101-500 employees)],
                        [Total 2021 DEP of all Cyber Policies Issued to Large Policyholders (500 or more employees)],
                        [Total 2021 DEP of all Cyber Policies Issued to Large Policyholders (employees count Notavailable)]
                       )
    ) AS unpvt
UNION
SELECT 3333 AS id,
       'Total  ' + MAX(v_accounting_period_date)+ ' Limits of Liability for Cyber Policies Issued in TRIP-Eligible Lines of Insurance' AS Element,
       SUM(   CASE
                  WHEN tddh.[Is Standalone Cyber Policy? Y or N] = 'Y' THEN
                      [Limits of Liability Subject to Terrorism Risk Coverage]
                  ELSE
                      0
              END
          ) AS [Total + v_accounting_period_date+ TRIP-Eligible DEP (All Cyber Policies)_Standalone],
       SUM(   CASE
                  WHEN tddh. [Is Cyber Policy as Part of Package Policy? Y or N]= 'Y' THEN
                      [Limits of Liability Subject to Terrorism Risk Coverage]
                  ELSE
                      0
              END
          ) AS [Total + v_accounting_period_date+ TRIP-Eligible DEP (All Cyber Policies)]
FROM dbo.TRIA_Data_ded_hudson AS tddh,CTE_TBL
WHERE tddh. [Is Cyber Policy as Part of Package Policy? Y or N]= 'Y'
      OR tddh.[Is Standalone Cyber Policy? Y or N] = 'Y'
UNION
SELECT 3334 AS id,
       'Total  ' + MAX(v_accounting_period_date)+ ' Limits of Liability for Cyber Policies Issues in TRIP-Eligible Lines of Insurance Providing Coverage for Losses for Certified Act of Terrorism Under TRIP' AS Element,
       SUM(   CASE
                  WHEN tddh.[Is Standalone Cyber Policy? Y or N] = 'Y' THEN
                      [Total Liability Policy Limits for Standalone Terrorism Policies Covering TRIP Loss]
                  ELSE
                      0
              END
          ) AS [Total + v_accounting_period_date+ TRIP-Eligible DEP (All Cyber Policies)_Standalone],
       SUM(   CASE
                  WHEN tddh. [Is Cyber Policy as Part of Package Policy? Y or N]= 'Y' THEN
                      [Total Liability Policy Limits for Standalone Terrorism Policies Covering TRIP Loss]
                  ELSE
                      0
              END
          ) AS [Total + v_accounting_period_date+ TRIP-Eligible DEP (All Cyber Policies)]
FROM dbo.TRIA_Data_ded_hudson AS tddh,CTE_TBL
WHERE tddh. [Is Cyber Policy as Part of Package Policy? Y or N]= 'Y'
      OR tddh.[Is Standalone Cyber Policy? Y or N] = 'Y'
UNION
SELECT 3335 AS id,
       'Total  ' + MAX(v_accounting_period_date)+ ' Limits of Liability for Cyber Policies Issued in Non-Trip-Eligible Lines of Insurance' AS Element,
       SUM(   CASE
                  WHEN tddh.[Is Standalone Cyber Policy? Y or N] = 'Y' THEN
                      [Limits of Liability Not Subject to Terrorism Risk Coverage]
                  ELSE
                      0
              END
          ) AS [Total + v_accounting_period_date+ TRIP-Eligible DEP (All Cyber Policies)_Standalone],
       SUM(   CASE
                  WHEN tddh. [Is Cyber Policy as Part of Package Policy? Y or N]= 'Y' THEN
                      [Limits of Liability Not Subject to Terrorism Risk Coverage]
                  ELSE
                      0
              END
          ) AS [Total + v_accounting_period_date+ TRIP-Eligible DEP (All Cyber Policies)]
FROM dbo.TRIA_Data_ded_hudson AS tddh,CTE_TBL
WHERE tddh. [Is Cyber Policy as Part of Package Policy? Y or N]= 'Y'
      OR tddh.[Is Standalone Cyber Policy? Y or N] = 'Y'
UNION
SELECT 3335 AS id,
       'Total ' + MAX(v_accounting_period_date)+ ' Limits of Liability for Cyber Policies Issued in Non-Trip-Eligible Lines of Insurance' AS Element,
       SUM(   CASE
                  WHEN tddh.[Is Standalone Cyber Policy? Y or N] = 'Y' THEN
                      [Limits of Liability Not Subject to Terrorism Risk Coverage]
                  ELSE
                      0
              END
          ) AS [Total + v_accounting_period_date+ TRIP-Eligible DEP (All Cyber Policies)_Standalone],
       SUM(   CASE
                  WHEN tddh. [Is Cyber Policy as Part of Package Policy? Y or N]= 'Y' THEN
                      [Limits of Liability Not Subject to Terrorism Risk Coverage]
                  ELSE
                      0
              END
          ) AS [Total + v_accounting_period_date+ TRIP-Eligible DEP (All Cyber Policies)]
FROM dbo.TRIA_Data_ded_hudson AS tddh,CTE_TBL
WHERE tddh. [Is Cyber Policy as Part of Package Policy? Y or N]= 'Y'
      OR tddh.[Is Standalone Cyber Policy? Y or N] = 'Y'
UNION
SELECT 4334 AS id,
       'Total  ' + MAX(v_accounting_period_date)+ ' Limits of Liability for Cyber Extortion under Cyber Policies Issued in TRIP-Eligible Lines of Insurance' AS Element,
       SUM(   CASE
                  WHEN [Is Standalone Terrorism Policy?] = 'Y' THEN
                      LWcyber.[NETSEC_LOI]
                  ELSE
                      0
              END
          ) AS [Total + v_accounting_period_date+ TRIP-Eligible DEP (All Cyber Policies)_Standalone],
       0 AS [Total + v_accounting_period_date+ TRIP-Eligible DEP (All Cyber Policies)]
FROM Sandbox.dbo.TRIA_Data_ded_hudson AS tddh JOIN CTE_TBL ON 1=1
    INNER JOIN EDW_PREPROD.dbo.LOOKUP_DRAGON_POLICY_AWCYBER LWcyber
        ON LWcyber.PLCY_NBR = tddh.[Policy Number] COLLATE SQL_Latin1_General_CP1_CI_AS
WHERE tddh. [Is Cyber Policy as Part of Package Policy? Y or N]= 'Y'
      OR tddh.[Is Standalone Cyber Policy? Y or N] = 'Y'
UNION
SELECT 4334 AS id,
       'Total  ' + MAX(v_accounting_period_date)+ ' Limits of Liability for Ransom Payments for Cyber Extortion under Cyber Policies Issued in TRIP-Eligible Lines of Insurance' AS Element,
       SUM(   CASE
                  WHEN [Is Standalone Terrorism Policy?] = 'Y' THEN
                      LWcyber.[NETSEC_LOI]
                  ELSE
                      0
              END
          ) AS [Total + v_accounting_period_date+ TRIP-Eligible DEP (All Cyber Policies)_Standalone],
       0 AS [Total + v_accounting_period_date+ TRIP-Eligible DEP (All Cyber Policies)]
FROM Sandbox.dbo.TRIA_Data_ded_hudson AS tddh JOIN CTE_TBL ON 1=1
    INNER JOIN EDW_PREPROD.dbo.LOOKUP_DRAGON_POLICY_AWCYBER LWcyber
        ON LWcyber.PLCY_NBR = tddh.[Policy Number] COLLATE SQL_Latin1_General_CP1_CI_AS
WHERE tddh. [Is Cyber Policy as Part of Package Policy? Y or N]= 'Y'
      OR tddh.[Is Standalone Cyber Policy? Y or N] = 'Y'
UNION
SELECT 4335 AS id,
       'Total  ' + MAX(v_accounting_period_date)+ ' Limits of Liability for Cyber Extortion under Cyber Policies Issued in Non-TRIP-Eligible Lines of Insurance' AS Element,
       SUM(   CASE
                  WHEN [Is Standalone Terrorism Policy?] = 'N' THEN
                      LWcyber.[NETSEC_LOI]
                  ELSE
                      0
              END
          ) AS [Total + v_accounting_period_date+ TRIP-Eligible DEP (All Cyber Policies)_Standalone],
       0 AS [Total + v_accounting_period_date+ TRIP-Eligible DEP (All Cyber Policies)]
FROM Sandbox.dbo.TRIA_Data_ded_hudson AS tddh JOIN CTE_TBL ON 1=1
    INNER JOIN EDW_PREPROD.dbo.LOOKUP_DRAGON_POLICY_AWCYBER LWcyber
        ON LWcyber.PLCY_NBR = tddh.[Policy Number] COLLATE SQL_Latin1_General_CP1_CI_AS
WHERE tddh. [Is Cyber Policy as Part of Package Policy? Y or N]= 'Y'
      OR tddh.[Is Standalone Cyber Policy? Y or N] = 'Y'
 
UNION
SELECT 5335 AS id,
       'Total  ' + MAX(v_accounting_period_date)+ ' Limits of Liability for Ransom Payments for Cyber Extortion under Cyber Policies Issued in Non-TRIP-Eligible Lines of Insurance' AS Element,
       SUM(rdc.CLM_PD_USD) AS [Total + v_accounting_period_date+ TRIP-Eligible DEP (All Cyber Policies)_Standalone],
       0 AS [Total + v_accounting_period_date+ TRIP-Eligible DEP (All Cyber Policies)]
FROM EDW_PREPROD.dbo.MAP_CLM_EDW MPC JOIN CTE_TBL ON 1=1
    JOIN EDW_PREPROD.WHSUSR.RS_DIRECT_CLAIM AS rdc
        ON MPC.BE_ID = rdc.CLM_SECT_OID
    JOIN EDW_PREPROD.dbo.MAP_POLICY_DIRECT mpd
        ON MSTR_PLCY_CD = MSTR_PLCY_PARENT
    JOIN Sandbox.dbo.TRIA_Data_ded_hudson AS tddh
        ON mpd.PLCY_NBR = tddh.[Policy Number] COLLATE SQL_Latin1_General_CP1_CI_AS
WHERE MPC.LOSS_CAUSE_NAME = 'Network Extortion'
      AND rdc.is_procede IS NULL
      AND tddh. [Is Cyber Policy as Part of Package Policy? Y or N]= 'Y'
      OR tddh.[Is Standalone Cyber Policy? Y or N] = 'Y'
         AND mpd.policy_source = 'Dragon'
         AND YEAR(rdc.accounting_period_date) = v_accounting_period_date
UNION
SELECT 5337 AS id,
       'Total  ' + MAX(v_accounting_period_date)+ ' Direct Losses Incurred for Cyber Extortion under all Cyber Policies Issued' AS Element,
       SUM(rdc.CLM_INC_TOT_USD) AS [Total + v_accounting_period_date+ TRIP-Eligible DEP (All Cyber Policies)_Standalone],
       0 AS [Total + v_accounting_period_date+ TRIP-Eligible DEP (All Cyber Policies)]
FROM EDW_PREPROD.dbo.MAP_CLM_EDW MPC  JOIN CTE_TBL ON 1=1
    JOIN EDW_PREPROD.WHSUSR.RS_DIRECT_CLAIM AS rdc
        ON MPC.BE_ID = rdc.CLM_SECT_OID
    JOIN EDW_PREPROD.dbo.MAP_POLICY_DIRECT mpd
        ON MSTR_PLCY_CD = MSTR_PLCY_PARENT
    JOIN Sandbox.dbo.TRIA_Data_ded_hudson AS tddh
        ON mpd.PLCY_NBR = tddh.[Policy Number] COLLATE SQL_Latin1_General_CP1_CI_AS
WHERE MPC.LOSS_CAUSE_NAME = 'Network Extortion'
      AND rdc.is_procede IS NULL
      AND tddh. [Is Cyber Policy as Part of Package Policy? Y or N]= 'Y'
      OR tddh.[Is Standalone Cyber Policy? Y or N] = 'Y'
         AND mpd.policy_source = 'Dragon'
         AND YEAR(rdc.accounting_period_date) = v_accounting_period_date
UNION
SELECT 5338 AS id,
       'Total  ' + MAX(v_accounting_period_date)+ ' Direct Losses Paid for Cyber Extortion (Ransom Payment or Reimbursement Only) under all Cyber Policies Issued' AS Element,
       SUM(rdc.CLM_PD_USD) AS [Total + v_accounting_period_date+ TRIP-Eligible DEP (All Cyber Policies)_Standalone],
       0 AS [Total + v_accounting_period_date+ TRIP-Eligible DEP (All Cyber Policies)]
FROM EDW_PREPROD.dbo.MAP_CLM_EDW MPC JOIN CTE_TBL ON 1=1
    JOIN EDW_PREPROD.WHSUSR.RS_DIRECT_CLAIM AS rdc
        ON MPC.BE_ID = rdc.CLM_SECT_OID
    JOIN EDW_PREPROD.dbo.MAP_POLICY_DIRECT mpd
        ON MSTR_PLCY_CD = MSTR_PLCY_PARENT
    JOIN Sandbox.dbo.TRIA_Data_ded_hudson AS tddh
        ON mpd.PLCY_NBR = tddh.[Policy Number] COLLATE SQL_Latin1_General_CP1_CI_AS
WHERE MPC.LOSS_CAUSE_NAME = 'Network Extortion'
      AND rdc.is_procede IS NULL
      AND tddh. [Is Cyber Policy as Part of Package Policy? Y or N]= 'Y'
      OR tddh.[Is Standalone Cyber Policy? Y or N] = 'Y'
         AND mpd.policy_source = 'Dragon'
         AND YEAR(rdc.accounting_period_date) = v_accounting_period_date
UNION
SELECT 5338 AS id,
       'Total  ' + MAX(v_accounting_period_date)+ ' Number of Claims Associated with Payments reported in Line' AS Element,
       COUNT(DISTINCT MPC.CLM_MSTR_REF) AS [Total + v_accounting_period_date+ TRIP-Eligible DEP (All Cyber Policies)_Standalone],
       0 AS [Total + v_accounting_period_date+ TRIP-Eligible DEP (All Cyber Policies)]
FROM EDW_PREPROD.dbo.MAP_CLM_EDW MPC JOIN CTE_TBL ON 1=1
    JOIN EDW_PREPROD.WHSUSR.RS_DIRECT_CLAIM AS rdc
        ON MPC.BE_ID = rdc.CLM_SECT_OID
    JOIN EDW_PREPROD.dbo.MAP_POLICY_DIRECT mpd
        ON MSTR_PLCY_CD = MSTR_PLCY_PARENT
    JOIN Sandbox.dbo.TRIA_Data_ded_hudson AS tddh
        ON mpd.PLCY_NBR = tddh.[Policy Number] COLLATE SQL_Latin1_General_CP1_CI_AS
WHERE MPC.LOSS_CAUSE_NAME = 'Network Extortion'
      AND rdc.is_procede IS NULL
      AND tddh. [Is Cyber Policy as Part of Package Policy? Y or N]= 'Y'
      OR tddh.[Is Standalone Cyber Policy? Y or N] = 'Y'
         AND mpd.policy_source = 'Dragon'
         AND YEAR(rdc.accounting_period_date) = v_accounting_period_date
UNION
SELECT 6338 AS id,
       'Total  ' + MAX(v_accounting_period_date)+ ' Direct Defense and Loss Containment Amounts Paid for Cyber Extortion under all Cyber Policies Issued' AS Element,
       SUM(rdc.CLM_LEG_RES_USD) + SUM(rdc.CLM_LEG_PD_USD) [Total + v_accounting_period_date+ TRIP-Eligible DEP (All Cyber Policies)_Standalone],
       0 AS [Total + v_accounting_period_date+ TRIP-Eligible DEP (All Cyber Policies)]
FROM EDW_PREPROD.dbo.MAP_CLM_EDW MPC JOIN CTE_TBL ON 1=1
    JOIN EDW_PREPROD.WHSUSR.RS_DIRECT_CLAIM AS rdc
        ON MPC.BE_ID = rdc.CLM_SECT_OID
    JOIN EDW_PREPROD.dbo.MAP_POLICY_DIRECT mpd
        ON MSTR_PLCY_CD = MSTR_PLCY_PARENT
    JOIN Sandbox.dbo.TRIA_Data_ded_hudson AS tddh
        ON mpd.PLCY_NBR = tddh.[Policy Number] COLLATE SQL_Latin1_General_CP1_CI_AS
WHERE MPC.LOSS_CAUSE_NAME = 'Network Extortion'
      AND rdc.is_procede IS NULL
      AND tddh. [Is Cyber Policy as Part of Package Policy? Y or N]= 'Y'
      OR tddh.[Is Standalone Cyber Policy? Y or N] = 'Y'
         AND mpd.policy_source = 'Dragon'
         AND YEAR(rdc.accounting_period_date) = v_accounting_period_date
UNION
SELECT 6339 AS id,
       'Total  ' + MAX(v_accounting_period_date)+ ' Direct Defense and Loss Containment Amounts Paid for Cyber Extortion under all Cyber Policies Issued' AS Element,
       SUM(rdc.CLM_LEG_RES_USD) + SUM(rdc.CLM_LEG_PD_USD) + SUM(rdc.CLM_EXP_PD_USD) [Total + v_accounting_period_date+ TRIP-Eligible DEP (All Cyber Policies)_Standalone],
       0 AS [Total + v_accounting_period_date+ TRIP-Eligible DEP (All Cyber Policies)]
FROM EDW_PREPROD.dbo.MAP_CLM_EDW MPC JOIN CTE_TBL ON 1=1
    JOIN EDW_PREPROD.WHSUSR.RS_DIRECT_CLAIM AS rdc
        ON MPC.BE_ID = rdc.CLM_SECT_OID
    JOIN EDW_PREPROD.dbo.MAP_POLICY_DIRECT mpd
        ON MSTR_PLCY_CD = MSTR_PLCY_PARENT
    JOIN Sandbox.dbo.TRIA_Data_ded_hudson AS tddh
        ON mpd.PLCY_NBR = tddh.[Policy Number] COLLATE SQL_Latin1_General_CP1_CI_AS
WHERE MPC.LOSS_CAUSE_NAME = 'Network Extortion'
      AND rdc.is_procede IS NULL
      AND tddh. [Is Cyber Policy as Part of Package Policy? Y or N]= 'Y'
      OR tddh.[Is Standalone Cyber Policy? Y or N] = 'Y'
         AND mpd.policy_source = 'Dragon'
         AND YEAR(rdc.accounting_period_date) = v_accounting_period_date


 

