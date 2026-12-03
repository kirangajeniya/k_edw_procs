

create view [V_stg_cbe_aww_Affiliate]
as
SELECT distinct * 
  FROM [EDW_Staging].[dbo].[STG_CBE_AWW] aww
  inner join (
select  
mpd.PLCY_NBR,
BRANCH_CD as AffiliateBranchCode,
BRANCH_NAME  as AffiliateBranchName,
PLCY_PROD_DEPT_CD  as AffiliateProductDepartmentCode,
PLCY_PROD_DEPT_NAME   as AffiliateProductDepartmentName,
attp.US_BUSINESS_TYPE_FLAG as AffiliateUSBusinessTypeCode,
attp.US_BUSINESS_TYPE as AffiliateUSBusinessTypeName
from EDW_PREPROD.dbo.map_policy_direct mpd
inner join EDW_PREPROD.dbo.ATT_PLCY_EDW attp
on attp.MSTR_PLCY_CD = mpd.MSTR_PLCY_CD
 
  ) tq 
  on tq.PLCY_NBR = aww.PolicyNumber collate Latin1_General_CI_AI

  
 where typeaww = 'A'


