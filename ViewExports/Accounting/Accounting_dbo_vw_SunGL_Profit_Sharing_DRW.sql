




CREATE View [dbo].[vw_SunGL_Profit_Sharing_DRW] 
as 
/**********************************************************************************
**     Name:  [dbo].[vw_SUNGL_Profit_Sharing_DRW] 
**     Desc:   This summarizes Misc Fees Transactions using the 
**                 Bill Payment Amount from the Bill Payment table as a source for the totals.
**               
**     Views:	
**					dbo.vw_Misc_Fees_By_Account_DRW   -- Debit Transactions
**                      
**		Used By the usp_Insert_Subledger_DRW to insert summarized Cash AR Treatments to the SubLedger Table    
**
**     Date:         Author:              Description:
**     ----------    ------------         -------------------------------------
**     03/29/2010   CJ				          Initial Version
**
**********************************************************************************/
SELECT
       
       RIGHT(CONVERT(varchar,Accouting_Period,101),4) + '0' + 
       LEFT(CONVERT(varchar,Accouting_Period,101),2)			as Accounting_Period,
       Financial_Product_Grp												as FinProdGrpCd,
      -- SunGLBranchCode														
       ' '                                                                           as BranchCD,
       case when Financial_Product_Grp is null then null
       when Financial_Product_Grp in ('MEDPL','PSYCH','LIFESCI','MMLTC') then 110
       when Financial_Product_Grp in ('MEDIAOCC','PGUOCC','ALLIEDAPA',
													'GLHARTANC',
													'CASGLOCCS','CASGLOCCB',
													'CASPROCCS','CASPROCCB',
													'CASGLOCCSP','CASGLOCCBP',
													'CASPROCCSP','CASPROCCBP') then 171
       when Financial_Product_Grp in ('CASDBAB','CASFVWCB','CASDBAS','CASFVWCS') then 340
       when Financial_Product_Grp in ('FIRES','FIREB') then 10
       when Financial_Product_Grp in ('ALLIEDS','ALLIEDB') then 20
       when Financial_Product_Grp in ('EARTHQS','EARTHQB') then 120
       when Financial_Product_Grp in ('MACHINES','MACHINEB') then 270
       when Financial_Product_Grp in ('INLANDS','INLANDB') then 90
       when Financial_Product_Grp in ('APDS','APDB') then 212
		else 172 end															as ASLOB,	
		' '                                                                          as PolicyState,
		' '                                                                          as BusinessType,
		' '                                                                          as AssumedDirect,
		' '                                                                          as LineofBusiness,   														
       --POLICY_ACCOUNT_STATE											as PolicyState,
       --pol.SUBBUSINESSTYPE												as BusinessType, 
       --CASE pol.SUBREINSURANCEONLY
       --       WHEN 'Y' THEN 'A'
       --       ELSE 'D'
       --END																		as AssumedDirect, 
       --AWLOBCODE																as Line_Of_Business,
    
       ' '      																		as AccountNumber,
       ' '																			as legalentity,
       ' '							                                                 as SourceLegalEntity,
      -- legal.SunGLLegalEntityCode											as legalentity,
      -- trans.Carrier_Abbrev                                                  as SourceLegalEntity
       Cast(PROFITSHARINGAMT as decimal(16,2))					as Amount                              
FROM
       SRC_DRW_DB.dbo.DW_PROFIT_SHARING_CALCS trans
--LEFT JOIN
--       SRC_DRW_DB.dbo.V_EDW_SUBMISSION_FULL_WITH_CDC pol
--              on trans.POLICY_SUBID = pol.SUBID
--LEFT JOIN
--       DM_DataStandard.AR.LegalEntityMapSunGL legal
--              on trans.CARRIER_ABBREV = legal.LegalEntityCode
--LEFT JOIN
--       DM_DataStandard.Genius.BranchMapSunGL bran
--              on trans.BranchDesc = bran.BranchCode
WHERE
       Cast(PROFITSHARINGAMT as  decimal(16,2))  <> 0
			
				
			
			



