 CREATE VIEW dbo.vw_tira_hudson AS 
SELECT COCODE AS [NAIC Company Code],
       LineNumber AS [NAIC Line (Commercial Only)],
       CASE
           WHEN LineNumber = '01' THEN
               'Fire'
           WHEN LineNumber = '2.1' THEN
               'Allied Lines'
           WHEN LineNumber = '05.1' THEN
               'Commercial Multiple Peril (non-liability portion'
           WHEN LineNumber = '05.2' THEN
               'Commercial Multiple Peril (liability portion)'
           WHEN LineNumber = '08' THEN
               'Ocean Marine'
           WHEN LineNumber = '09' THEN
               'Inland Marine'
           WHEN LineNumber = '16' THEN
               'Workers'' Compensation'
           WHEN LineNumber = '17.3' THEN
               'Excess Workers'' Compensation'
           WHEN LineNumber = '17' THEN
               'Other Liability'
           WHEN LineNumber = '18' THEN
               'Products Liability'
           WHEN LineNumber = '22' THEN
               'Aircrafts (all perils)'
           WHEN LineNumber = '27' THEN
               'Boiler and Machinery'
       END AS [TRIP-Eligible Line of Coverage],
       CODE AS [NAICS Code],
       '' AS [SIC Code],
       0 AS [Other Code],
       'N' AS [Is Standalone Terrorism Policy?],
       STABBR AS [Jurisdiction (State)],
       [Policy Number],
       CONVERT(DATE, [Effective Date]) AS [Policy Effective Date],
       CONVERT(DATE, [Expiration Date]) AS [Policy Expiration Date],
       1 AS [Location ID],
       ZIP AS [Zip Code],
       LineNumber AS [Program Number],
       PRETOT AS [TRIP-Eligible DEP (all policies)],
       CASE
           WHEN Description = 'No TRIA' THEN
               PRETOT
           ELSE
               0
       END AS [TRIP-Eligible DEP When Terrorism Risk Coverage Not Purchased],
       CASE
           WHEN Description = '0 Charge' THEN
               PRETOT
           ELSE
               0
       END AS [TRIP-Eligible DEP when Terrorism Risk Coverage Provided for Disclosed $0 Charge],
       CASE
           WHEN Description = 'Charge' THEN
               PRETOT
           ELSE
               0
       END AS [TRIP-Eligible DEP when Terrorism Risk Coverage Premium Charged],
       [PRWTERR] AS [Disclosed Terrorism Risk Coverage DEP Charged],
       CASE
           WHEN Description = 'No TRIA' THEN
               1
           ELSE
               0
       END [Number of Policies by Line (Terrorism Coverage Not Purchased)],
       CASE
           WHEN Description = '0 Charge' THEN
               1
           ELSE
               0
       END [Number of Policies by Line (Terrorism Coverage Provided for $0 Charge)],
       CASE
           WHEN Description = 'Charge' THEN
               1
           ELSE
               0
       END [Number of Policies by Line (Terrorism Coverage Premium Charged)],
       1 AS [Number of Policies by Line of Business],
       0 AS [DEP for Standalone Terrorism Policies],
       0 AS [DEP for TRIP Certified Terrorism Loss Coverage],
       0 AS [DEP for Non-Certified Terrorism Loss Coverage],
       0 AS [Number of Standalone Terrorism Policies Issued],
       0 AS [Total Property Insurance Exposure for Standalone Terrorism Policies Covering TRIP Loss],
       0 AS [Total Liability Policy Limits for Standalone Terrorism Policies Covering TRIP Loss],
       CASE
           WHEN Exhibit = 'Table 1 - Property Coverage'
                AND x1.Description LIKE '%Charge' THEN
               CASE
                   WHEN AggLimitUSD > OCCLimitUSD THEN
                       AggLimitUSD
                   WHEN AggLimitUSD = 0 THEN
                       OCCLimitUSD
                   ELSE
                       OCCLimitUSD
               END
           ELSE
               0
       END AS [Property Insurance Exposure Subject to Terrorism Risk Coverage],
       CASE
           WHEN Exhibit = 'Table 1 - Property Coverage'
                AND x1.Description = 'No TRIA' THEN
               CASE
                   WHEN AggLimitUSD > OCCLimitUSD THEN
                       AggLimitUSD
                   WHEN AggLimitUSD = 0 THEN
                       OCCLimitUSD
                   ELSE
                       OCCLimitUSD
               END
           ELSE
               0
       END AS [Property Insurance Exposure Not Subject to Terrorism Risk Coverage],
       CASE
           WHEN Exhibit = 'Table 1 - Property Coverage'
                AND x1.Description LIKE '%Charge' THEN
               Ded
           ELSE
               0
       END [Policyholder Deductibles for TRIP Eligible Property Policies (Terrorism Risk Coverage Provided)],
       CASE
           WHEN Exhibit = 'Table 1 - Property Coverage'
                AND x1.Description = 'No TRIA' THEN
               Ded
           ELSE
               0
       END [Policyholder Deductibles for TRIP Eligible Property Policies (Terrorism Risk Coverage Declined)],
       CASE
           WHEN Exhibit = 'Table 2 - Liability Coverage'
                AND x1.Description LIKE '%Charge' THEN
               CASE
                   WHEN AggLimitUSD > OCCLimitUSD THEN
                       AggLimitUSD
                   WHEN AggLimitUSD = 0 THEN
                       OCCLimitUSD
                   ELSE
                       OCCLimitUSD
               END
           ELSE
               0
       END AS [Limits of Liability Subject to Terrorism Risk Coverage],
       CASE
           WHEN Exhibit = 'Table 2 - Liability Coverage'
                AND x1.Description = 'No TRIA' THEN
               CASE
                   WHEN AggLimitUSD > OCCLimitUSD THEN
                       AggLimitUSD
                   WHEN AggLimitUSD = 0 THEN
                       OCCLimitUSD
                   ELSE
                       OCCLimitUSD
               END
           ELSE
               0
       END AS [Limits of Liability Not Subject to Terrorism Risk Coverage],
       CASE
           WHEN Exhibit = 'Table 2 - Liability Coverage'
                AND x1.Description LIKE '%Charge' THEN
               Ded
           ELSE
               0
       END [Policyholder Deductibles for TRIP Eligible Liability Policies (Terrorism Risk Coverage Provided)],
       CASE
           WHEN Exhibit = 'Table 2 - Liability Coverage'
                AND x1.Description = 'No TRIA' THEN
               Ded
           ELSE
               0
       END [Policyholder Deductibles for TRIP Eligible Liability Policies (Terrorism Risk Coverage Not Provided)],
       0 AS [Payroll Subject to Terrorism Risk Coverage],
       StandalonCyberPolicy AS [Is Standalone Cyber Policy? Y or N],
       CASE
           WHEN [Product Department Name] = 'Program Business'
                AND LOB_NAME LIKE '%Cyber%' THEN
               'Y'
           ELSE
               'N'
       END AS [Is  Cyber Policy as Part of Package Policy? Y or N],
       CASE
           WHEN [Product Department Name] = 'Program Business'
                AND LOB_NAME LIKE '%Cyber%' THEN
               PRETOT
           ELSE
               0
       END AS [TRIP-Eligible DEP for Cyber Policies as Part of Package Policy],
       CASE
           WHEN [Product Department Name] = 'Program Business'
                AND LOB_NAME LIKE '%Cyber%'
                AND Description = 'No TRIA' THEN
               PRETOT
           ELSE
               0
       END AS [TRIP-Eligible DEP for Policies with Cyber Coverage Provided as Part of Package (Terrorism Risk Coverage Declined)],
       CASE
           WHEN [Product Department Name] = 'Program Business'
                AND LOB_NAME LIKE '%Cyber%'
                AND Description LIKE '%Charge' THEN
               PRETOT
           ELSE
               0
       END AS [TRIP-Eligible DEP for Cyber Policies with Cyber Coverage Provided as Part of Package (Terrorism Risk Coverage Provided)],
       CASE
           WHEN [Product Department Name] = 'Program Business'
                AND LOB_NAME LIKE '%Cyber%'
                AND Description LIKE '%Charge' THEN
               PRWTERR
           ELSE
               0
       END AS [Total Disclosed Terrorism Risk Coverage DEP Charged Under Cyber Policies with Cyber Coverage Provided as Part of Package],
       CASE
           WHEN [Product Department Name] = 'Program Business'
                AND LOB_NAME LIKE '%Cyber%'
                AND Description LIKE '%Charge' THEN
               CASE
                   WHEN AggLimitUSD > OCCLimitUSD THEN
                       AggLimitUSD
                   WHEN AggLimitUSD = 0 THEN
                       ISNULL(OCCLimitUSD, 0)
                   ELSE
                       OCCLimitUSD
               END
           ELSE
               0
       END AS [Total Liability Policy Limits for Cyber Policies Issued with Cyber Coverage Provided as Part of Package (Coverage Provided)],
       0 AS [Payroll Subject to TRIP Coverage under Primary WC Coverage],
       0 AS [Payroll Subject to TRIP Coverage under Excess WC Coverage],
       'N' AS [NBCR Not Excluded?]
FROM dbo.TRIA_Data_ded x1 WHERE x1.PRETOT <>'0.00';

