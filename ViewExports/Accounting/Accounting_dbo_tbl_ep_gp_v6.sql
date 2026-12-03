

CREATE  View dbo.tbl_ep_gp_v6
AS
/**********************************************************************************
**     Name:   [dbo].[vw_tbl_ep_gp_v6]
**     Desc:   View to get the data from [AT].[tbl_ep_gp] table
** 
**            
**
**     Date:         Author:              Description:
**     ----------    ------------         -------------------------------------
**                                                                         Initial Version
**        08/14/2019        DC                                Created the view to Replace a table by the same name
**                                                                     
**********************************************************************************/

SELECT [AdjAccountPeriod]
      ,[PolicySource]
      ,[Inception Date]
      ,[TransactionInsurerCode]
      ,CAST(NULL AS VARCHAR(25)) AS [FinProdGroup]
      ,[RiskLocationState]
      ,[USBusinessType]
      ,[Product Department Code]
      ,[LOB_CD]
      ,[TransactionBranchCode]
      ,[AssumedDirectFlag]
      ,[TransactionASLOB]
      ,[OriginalCurrencyCode]
      ,[Premium (USD)]
      ,[Premium (Original)]
      ,[Ceded Premium (USD)]
      ,[Commission (USD)]
      ,[Commission (Original)]
      ,[Ceding Commission (USD)]
      ,[Acquisition Cost (USD)]
      ,[Acquisition Cost (Original)]
      ,[Ceded Acquisition Cost (USD)]
      ,[Ceded Acquisition Cost (Original)]
      ,[Earned Premium (USD)]
      ,[Earned Premium (Original)]
      ,[Earned Acquisition Cost (USD)]
      ,[Earned Ceded Premium (USD)]
      ,[Earned Ceded Premium (Original)]
      ,[Earned Ceded Acquisition Cost (USD)]
      ,[Earned Ceded Acquisition Cost (Original)]
      ,[Earned Acquisition Cost (Original)]
      ,[GEN_INT_T8]
      ,[GEN_INT_T1]
      ,[GEN_INT_T9]
      ,[USE_ANAL_T1]
      ,[AWWFLAG]
      ,[RiskLocationCountry]
      ,[RiskLocationStateCode]
      ,[ICPPercentage]
      ,[MBU]
      ,[L_01]
      ,[L_02]
      ,[L_03]
      ,[L_04]
      ,[L_05]
      ,[L_06]
      ,[L_07]
      ,[L_08]
      ,[L_09]
      ,[L_10]
      ,[GD1]
      ,[RPTCURR1_CD]
      ,[RPTCURR1]
      ,[RPTCURR2_CD]
      ,[RPTCURR2]
      ,[Ceded Premium (Original)]
      ,[EarnedPremRPTCURR1]
      ,[EarnedAcquisitionCostRPTCURR1]
      ,[EarnedCededPremRPTCURR1]
      ,[EarnedCededAcquisitionCostRPTCURR1]
      ,[EarnedSubjectPremRPTCURR1]
      ,[EarnedPremRPTCURR2]
      ,[EarnedAcquisitionCostRPTCURR2]
      ,[EarnedCededPremRPTCURR2]
      ,[EarnedCededAcquisitionCostRPTCURR2]
      ,[EarnedSubjectPremRPTCURR2]
      ,[Policy_Number]
      ,[YOA]
      ,[TransactionREVCD]
From Accounting.AT.tbl_ep_gp


