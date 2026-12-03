
--------------------------------------------------------------------------------
-- View: EDW_PREPROD.lloyds.LLOYDS_UNDERWRITER_AUTHORITY
--------------------------------------------------------------------------------
-- 2022-06-13 ststeedman SD-190812 Additional field required in the MDS authority database
--------------------------------------------------------------------------------
-- SELECT * FROM EDW_PREPROD.lloyds.LLOYDS_UNDERWRITER_AUTHORITY
--------------------------------------------------------------------------------
CREATE VIEW [lloyds].[LLOYDS_UNDERWRITER_AUTHORITY]
AS

SELECT
ua.[Year Of Account_Code] AS YOA,
ua.[Class Of Business_Code] AS COB_CODE,
ua.[Class Of Business_Name] AS COB_NAME,
ua.[Lloyds Risk Code_Code] AS RISK_CODE,
ua.[Lloyds Risk Code_Name] AS RISK_CODE_NAME,
ua.[Underwriter_Name] AS UNDERWRITER,
u.FORENAME,
u.SURNAME,
u.SURNAME + ', ' +u.FORENAME COLLATE Latin1_General_CI_AI AS UW_SURNAME_FORENAME,
ua.[Method Of Placement_Code] AS MOP_CODE,
ua.[Method Of Placement_Name] AS MOP_NAME,
ua.[product department_code] as product_department_code,
ua.[product department_name] as product_department_name,
ua.[Limit Currency_Code] COLLATE Latin1_General_CI_AI AS LIMIT_CURRENCY,
ua.[New Business Max Limit per Risk or Programme] AS NEW_BUS_MAX_LMT_PER_RISK,
ua.[Renewal Business Max Limit per Risk or Programme] AS RENEW_BUS_MAX_LMT_PER_RISK,
ua.[Maximum Premium per Risk or Programme] AS MAX_PREM_PER_RISK,
ua.[Can Promise Lines_Name] AS CAN_PROMISE_LINES,
ua.[Can Endorse_Name] AS CAN_ENDORSE,
ua.[Can Write Direct Business_Name] AS CAN_WRITE_DIRECT,
ua.[Can Accept FAC RI_Name] AS CAN_ACCEPT_FAC_RI,
ua.[Can Accept Treaty Business_Name] AS CAN_ACCEPT_TREATY,
ua.[May accept prior-submit binders and lineslips_Name] AS CAN_WRITE_LINESLIPS,
ua.[May accept consortia, full and rated binders_Name] AS CAN_WRITE_CONSORTIA,
ua.[Can Write Master and Group Policies_Name] AS CAN_WRITE_MASTER_AND_GROUP_POLICIES,
ua.[Can Write Rated Binders_Name] AS CAN_WRITE_RATED_BINDERS,
ua.[Can Write Limited Binders_Name] AS CAN_WRITE_LIMITED_BINDERS,
ua.[May accept profit commissions, profit sharing or similar clauses_Name] AS CAN_WRITE_FULL_BINDERS,
ua.[Can Purchase FAC RI_Name] AS CAN_PURCHASE_FAC_RI,
ua.[Can Purchase Treaty RI_Name] AS CAN_PURCHASE_TREATY_RI,
ua.[May write global programmes_Name] AS MAY_WRITE_GLOBAL_PROGRAMMES,
ua.[Max Policy Period Months inc Odd Time] AS MAX_POLICY_PERIOD_MONTHS,
ua.[Permitted Deviation From Approved Pricing tools PC] AS PERMITTED_DEVIATION_FROM_PRICING_TOOL_PC,
ua.[Can Accept DIC From Placed Reinsurances_Name] AS CAN_ACCEPT_DIC_FROM_PLACED_REINSURANCES,
ua.[Max Number of Days Post Inception To Quote] AS MAX_NO_OF_DAYS_POST_INCEPT_TO_QUOTE,
ua.[Max No of Days In Advance Of Incept Date To Bind] AS MAX_NO_OF_DAYS_IN_ADV_INCEPT_TO_BIND,
ua.[Maximum Brokerage Per Cent] AS MAX_BROKERAGE_PERCENT,
ua.[Comments]
FROM 
	[MDS].[mdm].[LLOYDS_UNDERWRITER_AUTHORITY] ua
LEFT JOIN [MDS].[mdm].Underwriter u
		ON ua.Underwriter_ID = u.ID
WHERE 
ua.[ValidationStatus] = 'Validation Succeeded'

UNION 

SELECT
ua.[Year Of Account_Code] AS YOA,
ua.[Class Of Business_Code] AS COB_CODE,
ua.[Class Of Business_Name] AS COB_NAME,
ua.[Lloyds Risk Code_Code] AS RISK_CODE,
ua.[Lloyds Risk Code_Name] AS RISK_CODE_NAME,
ua.[Underwriter_Name] AS UNDERWRITER,
u.FORENAME,
u.SURNAME,
u.FORENAME + ' ' + u.SURNAME COLLATE Latin1_General_CI_AI AS UW_SURNAME_FORENAME,
ua.[Method Of Placement_Code] AS MOP_CODE,
ua.[Method Of Placement_Name] AS MOP_NAME,
ua.[product department_code] as product_department_code,
ua.[product department_name] as product_department_name,
ua.[Limit Currency_Code] COLLATE Latin1_General_CI_AI AS LIMIT_CURRENCY,
ua.[New Business Max Limit per Risk or Programme] AS NEW_BUS_MAX_LMT_PER_RISK,
ua.[Renewal Business Max Limit per Risk or Programme] AS RENEW_BUS_MAX_LMT_PER_RISK,
ua.[Maximum Premium per Risk or Programme] AS MAX_PREM_PER_RISK,
ua.[Can Promise Lines_Name] AS CAN_PROMISE_LINES,
ua.[Can Endorse_Name] AS CAN_ENDORSE,
ua.[Can Write Direct Business_Name] AS CAN_WRITE_DIRECT,
ua.[Can Accept FAC RI_Name] AS CAN_ACCEPT_FAC_RI,
ua.[Can Accept Treaty Business_Name] AS CAN_ACCEPT_TREATY,
ua.[May accept prior-submit binders and lineslips_Name] AS CAN_WRITE_LINESLIPS,
ua.[May accept consortia, full and rated binders_Name] AS CAN_WRITE_CONSORTIA,
ua.[Can Write Master and Group Policies_Name] AS CAN_WRITE_MASTER_AND_GROUP_POLICIES,
ua.[Can Write Rated Binders_Name] AS CAN_WRITE_RATED_BINDERS,
ua.[Can Write Limited Binders_Name] AS CAN_WRITE_LIMITED_BINDERS,
ua.[May accept profit commissions, profit sharing or similar clauses_Name] AS CAN_WRITE_FULL_BINDERS,
ua.[Can Purchase FAC RI_Name] AS CAN_PURCHASE_FAC_RI,
ua.[Can Purchase Treaty RI_Name] AS CAN_PURCHASE_TREATY_RI,
ua.[May write global programmes_Name] AS MAY_WRITE_GLOBAL_PROGRAMMES,
ua.[Max Policy Period Months inc Odd Time] AS MAX_POLICY_PERIOD_MONTHS,
ua.[Permitted Deviation From Approved Pricing tools PC] AS PERMITTED_DEVIATION_FROM_PRICING_TOOL_PC,
ua.[Can Accept DIC From Placed Reinsurances_Name] AS CAN_ACCEPT_DIC_FROM_PLACED_REINSURANCES,
ua.[Max Number of Days Post Inception To Quote] AS MAX_NO_OF_DAYS_POST_INCEPT_TO_QUOTE,
ua.[Max No of Days In Advance Of Incept Date To Bind] AS MAX_NO_OF_DAYS_IN_ADV_INCEPT_TO_BIND,
ua.[Maximum Brokerage Per Cent] AS MAX_BROKERAGE_PERCENT,
ua.[Comments]
FROM 
	[MDS].[mdm].[LLOYDS_UNDERWRITER_AUTHORITY] ua
LEFT JOIN [MDS].[mdm].Underwriter u
		ON ua.Underwriter_ID = u.ID
WHERE 
ua.[ValidationStatus] = 'Validation Succeeded'



