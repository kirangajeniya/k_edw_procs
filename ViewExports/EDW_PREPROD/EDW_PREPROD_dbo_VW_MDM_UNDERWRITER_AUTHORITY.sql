
--------------------------------------------------------------------------------
-- View: EDW_PREPROD.dbo.VW_MDM_UNDERWRITER_AUTHORITY
--------------------------------------------------------------------------------
-- 2022-06-13 ststeedman SD-190812 Additional field required in the MDS authority database
--------------------------------------------------------------------------------
-- SELECT * FROM EDW_PREPROD.dbo.VW_MDM_UNDERWRITER_AUTHORITY
--------------------------------------------------------------------------------
CREATE VIEW dbo.VW_MDM_UNDERWRITER_AUTHORITY
AS 
SELECT 
Underwriter_Name COLLATE Latin1_General_CI_AI AS Underwriter_Name,
Underwriting_Year COLLATE Latin1_General_CI_AI AS Underwriting_Year,
Department_Code COLLATE Latin1_General_CI_AI AS Department_Code,
Department_Name,
Line_of_Business_Code COLLATE Latin1_General_CI_AI AS Line_of_Business_Code,
Line_of_Business_Name,
Is_Primary_Ind,
Policy_Limit_CCY_Code COLLATE Latin1_General_CI_AI AS Policy_Limit_CCY_Code,
IS_ORIGINAL_ENTRY,
New_Business_Max_Limit_per_Risk_or_Programme,    
Renewal_Business_Max_Limit_per_Risk_or_Programme,    
Maximum_Premium_per_Risk_or_Programme,
Maximum_Brokerage_Per_Cent,
Can_Write_Direct_Business_Ind,   
Can_Write_Direct_Business_YN,    
Can_Accept_FAC_RI_Ind,
Can_Accept_FAC_RI_YN,
Can_Accept_Treaty_Business_Ind,
Can_Accept_Treaty_Business_YN,
Can_Purchase_FAC_RI_Ind,
Can_Purchase_FAC_RI_YN,
Can_Purchase_Treaty_RI_Ind,  
Can_Purchase_Treaty_RI_YN, 
May_write_global_programmes,
Max_Policy_Period_Months,
Permitted_Deviation_From_Approved_Pricing_Tools_PC,
Max_No_Of_Days_In_Advance_Of_Incept_Date_To_Bind,
Max_Number_of_Days_Post_Inception_To_Quote,
[Direct or Assumed_Code] COLLATE Latin1_General_CI_AI AS [Direct or Assumed_Code],
[Direct or Assumed_Name] COLLATE Latin1_General_CI_AI AS [Direct or Assumed_Name],
Office_Name COLLATE Latin1_General_CI_AI AS Office_Name,
[May accept consortia, full and rated binders_Name] AS [May accept consortia, full and rated binders],
[May accept prior-submit binders and lineslips_Name] AS [May accept prior-submit binders and lineslips],
[May accept profit commissions, profit sharing or similar clauses_Name] AS [May accept profit commissions, profit sharing or similar clauses]
FROM
  (SELECT 
  Underwriter_Name COLLATE Latin1_General_CI_AI AS Underwriter_Name,
  [Year of Account_Name] COLLATE Latin1_General_CI_AI AS Underwriting_Year,
  Department_Code COLLATE Latin1_General_CI_AI AS Department_Code,
  Department_Name COLLATE Latin1_General_CI_AI AS Department_Name,
  [Line of Business_Code] COLLATE Latin1_General_CI_AI AS Line_of_Business_Code,
  [Line of Business_Name] COLLATE Latin1_General_CI_AI AS Line_of_Business_Name,
  [Is Primary_Code] COLLATE Latin1_General_CI_AI AS Is_Primary_Ind,
  a.TIRS_CURRENCY_CODE COLLATE Latin1_General_CI_AI AS Policy_Limit_CCY_Code,
  CASE WHEN ua.[Policy Limit Currency_Code] COLLATE DATABASE_DEFAULT = a.TIRS_CURRENCY_CODE COLLATE DATABASE_DEFAULT THEN 'Y' ELSE 'N' END AS IS_ORIGINAL_ENTRY,
  MAX(CAST(([New Business Max Limit per Risk or Programme] * r.EXCHANGE_RATE) /a.exchange_rate AS DECIMAL(18,2))) AS New_Business_Max_Limit_per_Risk_or_Programme,   
  MAX(CAST(([Renewal Business Max Limit per Risk or Programme]  * r.EXCHANGE_RATE) /a.exchange_rate AS DECIMAL(18,2))) AS Renewal_Business_Max_Limit_per_Risk_or_Programme,  
  MAX(CAST(([Maximum Premium per Risk or Programme] * r.EXCHANGE_RATE) /a.exchange_rate AS DECIMAL(18,2))) AS Maximum_Premium_per_Risk_or_Programme,
  RANK() OVER (PARTITION BY 
  Underwriter_Name,
  [Year of Account_Name],
  Department_Code,
  [Line of Business_Code],
  [Is Primary_Code],
  a.TIRS_CURRENCY_CODE
  ORDER BY CASE WHEN ua.[Policy Limit Currency_Code] COLLATE DATABASE_DEFAULT = a.TIRS_CURRENCY_CODE COLLATE DATABASE_DEFAULT THEN 'Y' ELSE 'N' END DESC) AS rank,
  [Maximum Brokerage Per Cent] AS Maximum_Brokerage_Per_Cent,
  [Can Write Direct Business_Code] AS Can_Write_Direct_Business_Ind,     
  [Can Write Direct Business_Name] AS Can_Write_Direct_Business_YN,  
  [Can Accept FAC RI_Code] AS Can_Accept_FAC_RI_Ind,
  [Can Accept FAC RI_Name] AS Can_Accept_FAC_RI_YN,
  [Can Accept Treaty Business_Code] AS Can_Accept_Treaty_Business_Ind,
  [Can Accept Treaty Business_Name] AS Can_Accept_Treaty_Business_YN,
  [Can Purchase FAC RI_Code] AS Can_Purchase_FAC_RI_Ind,
  [Can Purchase FAC RI_Name] AS Can_Purchase_FAC_RI_YN,
  [Can Purchase Treaty RI_Code] AS Can_Purchase_Treaty_RI_Ind,   
  [Can Purchase Treaty RI_Name] AS Can_Purchase_Treaty_RI_YN, 
  [May write global programmes_Name] AS May_write_global_programmes,
  [Max Policy Period Months inc Odd Time]   AS Max_Policy_Period_Months,
  [Permitted Deviation From Approved Pricing tools PC] AS Permitted_Deviation_From_Approved_Pricing_Tools_PC,
  [Max No Of Days In Advance Of Incept Date To Bind] AS Max_No_Of_Days_In_Advance_Of_Incept_Date_To_Bind,
  [Max Number of Days Post Inception To Quote] AS Max_Number_of_Days_Post_Inception_To_Quote,
  [Direct or Assumed_Code] COLLATE Latin1_General_CI_AI AS [Direct or Assumed_Code],
  [Direct or Assumed_Name] COLLATE Latin1_General_CI_AI AS [Direct or Assumed_Name],
  uw.Office_Name COLLATE Latin1_General_CI_AI AS Office_Name,
  [May accept consortia, full and rated binders_Name],
[May accept prior-submit binders and lineslips_Name],
[May accept profit commissions, profit sharing or similar clauses_Name]
  FROM 
  mds.mdm.underwriter_authority ua 
  INNER JOIN
  edw_preprod.dbo.EDW_TIRS_ROE r ON r.LATEST_RATES_FLG='Y' AND r.TIRS_CURRENCY_CODE=ua.[Policy Limit Currency_Code] COLLATE DATABASE_DEFAULT
  FULL OUTER JOIN 
  edw_preprod.dbo.EDW_TIRS_ROE a ON a.LATEST_RATES_FLG='Y' AND LEFT(a.TIRS_CURRENCY_CODE,1) NOT IN ('0','1','2','9','-') -- exclude tirs entries
  LEFT OUTER JOIN mds.mdm.Underwriter uw ON ua.Underwriter_Code=uw.code
  WHERE 
  ua.validationstatus='Validation Succeeded' 
  AND uw.ValidationStatus='Validation Succeeded' 
  GROUP BY
  Underwriter_Name,
  [Year of Account_Name],
  Department_Code,
  Department_Name,
  [Line of Business_Code],
  [Line of Business_Name],
  [Is Primary_Code],
  a.TIRS_CURRENCY_CODE,
  CASE WHEN ua.[Policy Limit Currency_Code] COLLATE DATABASE_DEFAULT = a.TIRS_CURRENCY_CODE COLLATE DATABASE_DEFAULT THEN 'Y' ELSE 'N' END,
  [Maximum Brokerage Per Cent],
  [Can Write Direct Business_Code],  
  [Can Write Direct Business_Name],  
  [Can Accept FAC RI_Code],
  [Can Accept FAC RI_Name],
  [Can Accept Treaty Business_Code],
  [Can Accept Treaty Business_Name],
  [Can Purchase FAC RI_Code],
  [Can Purchase FAC RI_Name],
  [Can Purchase Treaty RI_Code],     
  [Can Purchase Treaty RI_Name], 
  [May write global programmes_Name],
  [Max Policy Period Months inc Odd Time],
  [Permitted Deviation From Approved Pricing tools PC],
  [Max No Of Days In Advance Of Incept Date To Bind],
  [Max Number of Days Post Inception To Quote],
  [Direct or Assumed_Code],
  [Direct or Assumed_Name],
  uw.Office_Name,
  [May accept consortia, full and rated binders_Name],
  [May accept prior-submit binders and lineslips_Name],
  [May accept profit commissions, profit sharing or similar clauses_Name]
  ) AS innerquery
WHERE rank=1


