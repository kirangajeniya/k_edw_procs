
CREATE View [dbo].[vw_AR_Policy_DRW] 
as
/**********************************************************************************
**     Name: [dbo].[vw_AR_Policy_DRW] 
**
**     Date:         Author:              Description:
**     ----------    ------------         -------------------------------------
**     07/14/2011   VB                    Initial Version
**     07/20/2011   VB                    Removed the Policy Number from the Query
**********************************************************************************/
		Select  Distinct
					REPLACE(earn.AdjAccountPeriod, '/', '0') as AccountingPeriod, 
					FinProdGroup,
					earn.RiskLocationState, 
					earn.USBusinessType,
					earn.OriginalCurrencyCode, 
					earn.PolicySource, 
					earn.TransactionInsurerCode, 
					earn.TransactionBranchCode, 
					earn.AssumedDirectFlag, 
					earn.TransactionASLOB, 
					legal.SUNGLLegalEntityCode, 
					legal.LegalEntityCode
		from 
			dbo.TBL_EP_GP earn
		JOIN		
			DM_DataStandard.AR.LegalEntityMapSunGL legal -- Map Legal Entity Codes between EDW & SunGL
		ON 
			legal.SUNGLLegalEntityCode = earn.TransactionInsurerCode 
		where 
		PolicySource = 'DRAGON'


