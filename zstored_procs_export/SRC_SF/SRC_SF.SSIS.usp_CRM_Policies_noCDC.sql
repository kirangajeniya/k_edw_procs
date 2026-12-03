-- Database: SRC_SF
-- Schema: SSIS
-- Procedure: usp_CRM_Policies_noCDC






CREATE PROCEDURE [SSIS].[usp_CRM_Policies_noCDC]




AS

BEGIN

/**********************************************************************************************************
* SP Name:usp_CRM_Policies
* Parameters: None
*			
*  
* Purpose:	Conversion SP for  \\awchpdw02\d$\CRM\03_CRM_POLICIES.sql
			* Created By: rmotiani
* Created On: 08/24/2009
* Modified by:

*********************************************************************************************************/


SET NOCOUNT ON

DECLARE

@vsPrintMessage NVARCHAR(2000)=''

BEGIN TRY




EXEC etl.audit.log_isql_etl_start  @ps_table_name = 'SSIS.usp_CRM_Policies_noCDC'



SET @vsPrintMessage= 'CRM...POL table base...'
if exists (select * from EDW_PREPROD.dbo.sysobjects where name = 'tmp_LOOKUP_CRM_POL00_BASE')
drop table EDW_PREPROD.dbo.tmp_LOOKUP_CRM_POL00_BASE


select distinct 
pol.PLCY_NBR AS Policy_Number, 
pol.PLCY_NAME AS Policy_Name, 
pol.INCEPT__1 AS Inception_Date, 
pol.EXP__1 AS Expiry_Date, 
pol.PLCY_STAT_NAME AS Policy_Status, 
pol.ASSRD_NAME AS Assured_Name, 
pol.ASSRD_CD AS Assured_Code, 
pol.BRKR_NAME AS Broker_Name, 
pol.BRKR_CD AS Broker_Code, 
pol.BRCH_GRP_NAME AS Branch_Group, 
pol.BRANCH_NAME AS Branch, 
pol.PLCY_PROD_DEPT_NAME AS Product_Department_Name, 
pol.PLCY_LOB_NAME AS LOB,
pol.INSRD_NAME AS Insurer_Name,
pol.UW_NAME AS UW_Name,
pol.PLCY_REC_TYPE_NAME as Policy_Record_Type,
prod_name,
prod_cd,
isnull(attp.US_Business_Type, 'Uncoded') as US_Business_Type
into EDW_PREPROD.dbo.tmp_LOOKUP_CRM_POL00_BASE
from EDW_PREPROD.dbo.MAP_POLICY_DIRECT pol
inner join
EDW_PREPROD.dbo.ATT_PLCY_EDW attp on attp.MSTR_PLCY_CD = pol.MSTR_PLCY_CD
where pol.INWD_OTWD_CD in ('1', '-9999') and pol.END_DATE = '12/31/9999' 
-- and pol.EXP__1  >= getdate() 


-- POL 01. Claims Count
SET @vsPrintMessage= 'CRM...POL table clms...'
if exists (select * from EDW_PREPROD.dbo.sysobjects where name = 'tmp_LOOKUP_CRM_POL01_CLMS_COUNT')
drop table EDW_PREPROD.dbo.tmp_LOOKUP_CRM_POL01_CLMS_COUNT


select 
pol.PLCY_NBR AS Policy_Number, 
count_big(distinct clm.CLM_MSTR_REF) AS Claims_Count
into EDW_PREPROD.dbo.tmp_LOOKUP_CRM_POL01_CLMS_COUNT
 from EDW_PREPROD.dbo.MAP_POLICY_DIRECT pol, EDW_PREPROD.dbo.ATT_PLCY_SECT_DET_EDW sd, EDW_PREPROD.dbo.ATT_COV_EDW cov, EDW_PREPROD.dbo.MAP_CLM_EDW clm
 where pol.PLCY_SECT_DET = sd.BE_ID and pol.COV = cov.BE_ID and clm.CLM_MSTR_REF <> '-9999' and clm.CLM_SECT <> '$NOOID' 
--and pol.EXP__1 >= getdate() 
and clm.MSTR_PLCY_PARENT = pol.BE_ID
 group by pol.PLCY_NBR



-- POL 02. Claims Amt
if exists (select * from EDW_PREPROD.dbo.sysobjects where name = 'tmp_LOOKUP_CRM_POL02_CLMS_AMT')
drop table EDW_PREPROD.dbo.tmp_LOOKUP_CRM_POL02_CLMS_AMT


select pol.PLCY_NBR AS Policy_Number, 
sum((rs.AUTH_CLM_PD_USD + rs.LAE_USD) * -1) AS Gross_Loss___ALAE_Paid__USD_
into EDW_PREPROD.dbo.tmp_LOOKUP_CRM_POL02_CLMS_AMT
 from EDW_PREPROD.dbo.MAP_POLICY_DIRECT pol, EDW_PREPROD.dbo.ATT_PLCY_SECT_DET_EDW sd, EDW_PREPROD.dbo.ATT_COV_EDW cov, EDW_PREPROD.WHSUSR.RS_Direct_Underwriting rs
 where pol.INWD_OTWD_CD in ('1', '-9999') 
and pol.PLCY_SECT_DET = sd.BE_ID and pol.COV = cov.BE_ID 
--and pol.EXP__1 >= getdate() -- '10/01/2008' 
and pol.BE_ID = rs.DIRECT_MSTR_PLCY_OID
 group by pol.PLCY_NBR


-- POL 03. EST PREM
SET @vsPrintMessage= 'CRM...POL table estprem...'
if exists (select * from EDW_PREPROD.dbo.sysobjects where name = 'tmp_LOOKUP_CRM_POL03_EST_PREM')
drop table EDW_PREPROD.dbo.tmp_LOOKUP_CRM_POL03_EST_PREM


select pol.PLCY_NBR AS Policy_Number, sum(RS_Direct_Written_Premium.WRITTEN_PREMIUM_USD) AS Written_Premium__USD_
into EDW_PREPROD.dbo.tmp_LOOKUP_CRM_POL03_EST_PREM
 from EDW_PREPROD.dbo.MAP_POLICY_DIRECT pol, EDW_PREPROD.dbo.ATT_PLCY_SECT_DET_EDW sd, EDW_PREPROD.dbo.ATT_COV_EDW cov, EDW_PREPROD.WHSUSR.RS_Written_Premium RS_Direct_Written_Premium
 where pol.INWD_OTWD_CD in ('1', '-9999')
and pol.PLCY_SECT_DET = sd.BE_ID and pol.COV = cov.BE_ID 
--and pol.EXP__1 >= getdate() 
and RS_Direct_Written_Premium.DIRECT_MSTR_PLCY_OID = pol.BE_ID
 group by pol.PLCY_NBR


-- POL 04. Actual PREM
SET @vsPrintMessage= 'CRM...POL table prems...'
if exists (select * from EDW_PREPROD.dbo.sysobjects where name = 'tmp_LOOKUP_CRM_POL04_PREM_USD')
drop table EDW_PREPROD.dbo.tmp_LOOKUP_CRM_POL04_PREM_USD


select pol.PLCY_NBR AS Policy_Number, sum(rs.PREMIUMUSD) AS Premium__USD_
into EDW_PREPROD.dbo.tmp_LOOKUP_CRM_POL04_PREM_USD
 from EDW_PREPROD.dbo.MAP_POLICY_DIRECT pol, EDW_PREPROD.dbo.ATT_PLCY_SECT_DET_EDW sd, EDW_PREPROD.dbo.ATT_COV_EDW cov, EDW_PREPROD.WHSUSR.RS_Direct_Underwriting rs
 where pol.INWD_OTWD_CD in ('1', '-9999') 
and pol.PLCY_SECT_DET = sd.BE_ID and pol.COV = cov.BE_ID 
--and pol.EXP__1 >= getdate() 
and pol.BE_ID = rs.DIRECT_MSTR_PLCY_OID
 group by pol.PLCY_NBR


-- POL 05. Limits
SET @vsPrintMessage= 'CRM...POL table limits...'
if exists (select * from EDW_PREPROD.dbo.sysobjects where name = 'tmp_LOOKUP_CRM_POL05_POL_LIMITS')
drop table EDW_PREPROD.dbo.tmp_LOOKUP_CRM_POL05_POL_LIMITS


select distinct pol.PLCY_NBR AS Policy_Number, sd.OCC_LIMIT * sd.OCC_EXCH_RT AS Occurrence_Limit__USD_, sd.OCC_PART_OF * sd.OCC_EXCH_RT AS Occurrence_Part_Of__USD_, sd.OCC_ATTACH * sd.OCC_EXCH_RT AS Occurrence_Attachment__USD_
into EDW_PREPROD.dbo.tmp_LOOKUP_CRM_POL05_POL_LIMITS
 from EDW_PREPROD.dbo.MAP_POLICY_DIRECT pol, EDW_PREPROD.dbo.ATT_PLCY_SECT_DET_EDW sd, EDW_PREPROD.dbo.ATT_COV_EDW cov
 where pol.INWD_OTWD_CD in ('1', '-9999') 
and pol.PLCY_SECT_DET = sd.BE_ID and pol.COV = cov.BE_ID 
--and pol.EXP__1 >= getdate() 
and right(sd.PLCY_SECT_DET_CD, 3) = '001'

if exists (select * from EDW_PREPROD.dbo.sysobjects where name = 'tmp_LOOKUP_CRM_POL05_POL_LIMITS_FINAL')
drop table EDW_PREPROD.dbo.tmp_LOOKUP_CRM_POL05_POL_LIMITS_FINAL

select 
Policy_Number, 
sum(Occurrence_Limit__USD_) as Occurrence_Limit__USD_, 
sum(Occurrence_Part_Of__USD_) as Occurrence_Part_Of__USD_, 
sum(Occurrence_Attachment__USD_) as Occurrence_Attachment__USD_
into EDW_PREPROD.dbo.tmp_LOOKUP_CRM_POL05_POL_LIMITS_FINAL
from EDW_PREPROD.dbo.tmp_LOOKUP_CRM_POL05_POL_LIMITS
group by Policy_Number




SET @vsPrintMessage= 'CRM...POL table final...'
if exists (select * from EDW_PREPROD.dbo.sysobjects where name = 'LOOKUP_CRM_POL_COUNTS_AMOUNTS')
drop table EDW_PREPROD.dbo.LOOKUP_CRM_POL_COUNTS_AMOUNTS


SELECT     
ltrim(rtrim(base.Policy_Number)) as Policy_Number, 
ltrim(rtrim(base.Policy_Name)) as Policy_Name, 
base.Inception_Date, 
base.Expiry_Date, 
ltrim(rtrim(base.Policy_Status)) as Policy_Status, 
convert(varchar(100),ltrim(rtrim(base.Assured_Name))) as Assured_Name, 
ltrim(rtrim(base.Assured_Code)) as Assured_Code, 
ltrim(rtrim(base.Broker_Name)) as Broker_Name, 
ltrim(rtrim(base.Broker_Code)) as Broker_Code, 
convert(varchar(255),'') as Original_Broker_Name, 
convert(varchar(255),'') as Original_Broker_Code, 
ltrim(rtrim(base.Branch_Group)) as Branch_Group, 
ltrim(rtrim(base.Branch)) as Branch, 
ltrim(rtrim(base.Product_Department_Name)) as Product_Department_Name, 
ltrim(rtrim(base.LOB)) as LOB, 
ltrim(rtrim(base.Insurer_Name)) as Insurer_Name, 
ltrim(rtrim(base.UW_Name)) as UW_Name, 
base.Policy_Record_Type,
base.prod_name,
base.prod_cd,
ISNULL([03].Written_Premium__USD_, 0) AS [Estimated Premium (USD)], 
ISNULL([04].Premium__USD_, 0) AS [Premium (USD)], 
ISNULL([01].Claims_Count, 0) AS [Claims Count], 
ISNULL([02].Gross_Loss___ALAE_Paid__USD_, 0) AS [Gross Loss & ALAE Paid (USD)], 
ISNULL([05].Occurrence_Limit__USD_,0) AS [Occurrence Limit (USD)], 
ISNULL([05].Occurrence_Part_Of__USD_,0) AS [Occurrence Part of (USD)], 
ISNULL([05].Occurrence_Attachment__USD_,0) AS [Occurrence Attachment (USD)], 
STATUS_MAP.Stage, 
UW_OWNER_MAP.MatchFound, 
UW_OWNER_MAP.OwnerID,
base.US_Business_Type
into EDW_PREPROD.dbo.LOOKUP_CRM_POL_COUNTS_AMOUNTS
FROM         EDW_PREPROD.dbo.tmp_LOOKUP_CRM_POL00_BASE base left outer JOIN
                      EDW_PREPROD.dbo.LOOKUP_CRM_STATUS_MAP STATUS_MAP ON base.Policy_Status = STATUS_MAP.[Policy Status] left outer JOIN
                      EDW_PREPROD.dbo.LOOKUP_CRM_UW_OWNER_MAP UW_OWNER_MAP ON base.UW_Name = UW_OWNER_MAP.[Underwriter Name] LEFT OUTER JOIN
                      EDW_PREPROD.dbo.tmp_LOOKUP_CRM_POL03_EST_PREM [03] ON base.Policy_Number = [03].Policy_Number LEFT OUTER JOIN
                      EDW_PREPROD.dbo.tmp_LOOKUP_CRM_POL02_CLMS_AMT [02] ON base.Policy_Number = [02].Policy_Number LEFT OUTER JOIN
                      EDW_PREPROD.dbo.tmp_LOOKUP_CRM_POL05_POL_LIMITS_FINAL [05] ON base.Policy_Number = [05].Policy_Number LEFT OUTER JOIN
                      EDW_PREPROD.dbo.tmp_LOOKUP_CRM_POL04_PREM_USD [04] ON base.Policy_Number = [04].Policy_Number LEFT OUTER JOIN
                      EDW_PREPROD.dbo.tmp_LOOKUP_CRM_POL01_CLMS_COUNT [01] ON base.Policy_Number = [01].Policy_Number
WHERE     (base.Product_Department_Name <> 'Program Business')


update EDW_PREPROD.dbo.LOOKUP_CRM_POL_COUNTS_AMOUNTS 
set Stage = 'Prospecting' where Stage is NULL


update EDW_PREPROD.dbo.LOOKUP_CRM_POL_COUNTS_AMOUNTS
set OwnerId = '00570000000oNazAAE' where ownerid is null


-- *************************************** delete closed won quotes
--delete 
--from EDW_PREPROD.dbo.LOOKUP_CRM_POL_COUNTS_AMOUNTS
--where policy_record_type='Quote'
--and stage = 'Closed Won'

SET @vsPrintMessage= 'CRM...POL table DELETES...'
UPDATE EDW_PREPROD.dbo.LOOKUP_CRM_POL_COUNTS_AMOUNTS
SET Original_Broker_Name=CompanyName,
Original_Broker_Code=CompanyCode
FROM         EDW_PREPROD.dbo.LOOKUP_NAME_INVOLVEMENTS LKP INNER JOIN
                      EDW_PREPROD.dbo.LOOKUP_CRM_POL_COUNTS_AMOUNTS COUNTS_AMTS ON LKP.PolicyNumber = COUNTS_AMTS.Policy_Number
WHERE     (LKP.NameInvolvementCode = 'ORB') OR
                      (LKP.NameInvolvementCode = 'SBP')

-- get those policies where Original Broker = Broker of Record and remove the ORB code
if exists (select * from EDW_PREPROD.dbo.sysobjects where name = 'tmp_LOOKUP_CRM_ORB_BOR')
drop table EDW_PREPROD.dbo.tmp_LOOKUP_CRM_ORB_BOR


SELECT     
LOOKUP_CRM_POL_COUNTS_AMOUNTS.Policy_Number, 
LOOKUP_CRM_POL_COUNTS_AMOUNTS.Broker_Code, 
LOOKUP_CRM_POL_COUNTS_AMOUNTS.Broker_Name, 
LOOKUP_NAME_INVOLVEMENTS.CompanyCode, 
LOOKUP_NAME_INVOLVEMENTS.CompanyName,
UW_Name
into EDW_PREPROD.dbo.tmp_LOOKUP_CRM_ORB_BOR
FROM         EDW_PREPROD.dbo.LOOKUP_CRM_POL_COUNTS_AMOUNTS LOOKUP_CRM_POL_COUNTS_AMOUNTS INNER JOIN
                      EDW_PREPROD.dbo.LOOKUP_NAME_INVOLVEMENTS LOOKUP_NAME_INVOLVEMENTS ON LOOKUP_CRM_POL_COUNTS_AMOUNTS.Policy_Number = LOOKUP_NAME_INVOLVEMENTS.PolicyNumber AND 
                      LOOKUP_CRM_POL_COUNTS_AMOUNTS.Broker_Code = LOOKUP_NAME_INVOLVEMENTS.CompanyCode
WHERE     (LOOKUP_NAME_INVOLVEMENTS.NameInvolvementCode = 'ORB')
order by 1

UPDATE EDW_PREPROD.dbo.LOOKUP_CRM_POL_COUNTS_AMOUNTS
SET Original_Broker_Name='',
Original_Broker_Code=''
WHERE     Policy_Number in (
select Policy_Number from EDW_PREPROD.dbo.tmp_LOOKUP_CRM_ORB_BOR
)




-- select * from EDW_PREPROD.dbo.LOOKUP_CRM_POL_COUNTS_AMOUNTS



-- delete where policies not in CDC
if exists (select * from EDW_PREPROD.dbo.sysobjects where name = 'LOOKUP_CRM_POL_COUNTS_AMOUNTS_tmp')
drop table EDW_PREPROD.dbo.LOOKUP_CRM_POL_COUNTS_AMOUNTS_tmp


if exists (select * from EDW_PREPROD.dbo.sysobjects where name = 'LOOKUP_CRM_POL_COUNTS_AMOUNTS_base')
drop table EDW_PREPROD.dbo.LOOKUP_CRM_POL_COUNTS_AMOUNTS_base


if exists (select * from edw_staging.dbo.sysobjects where name = 'MAP_CRM_CDC_tmp5')
drop table edw_staging.dbo.MAP_CRM_CDC_tmp5

if exists (select * from edw_staging.dbo.sysobjects where name = 'MAP_CRM_CDC_tmp6')
drop table edw_staging.dbo.MAP_CRM_CDC_tmp6

if exists (select * from edw_staging.dbo.sysobjects where name = 'MAP_CRM_CDC_tmp7')
drop table edw_staging.dbo.MAP_CRM_CDC_tmp7



select policy_number 
into edw_staging.dbo.MAP_CRM_CDC_tmp5 from EDW_PREPROD.dbo.LOOKUP_CRM_POL_COUNTS_AMOUNTS
where policy_number COLLATE SQL_Latin1_General_CP1_CI_AS in 
(  select distinct policynumber from edw_staging.dbo.MAP_CRM_POLCLM_CDC )

--select policy_number 
--into edw_staging.dbo.MAP_CRM_CDC_tmp6 from EDW_PREPROD.dbo.LOOKUP_CRM_POL_COUNTS_AMOUNTS
--where left(policy_number,7) COLLATE SQL_Latin1_General_CP1_CI_AS in 
--(select leftpolnumber from edw_staging.dbo.MAP_CRM_POLCLM_CDC )

--select policy_number
--into edw_staging.dbo.MAP_CRM_CDC_tmp7 
--from EDW_PREPROD.dbo.LOOKUP_CRM_POL_COUNTS_AMOUNTS amt
--left outer join src_sf.dbo.opportunity sf 
--on 
--policy_number collate database_default = genius_id__c 
--where sf.genius_id__c is null

select * 
into EDW_PREPROD.dbo.LOOKUP_CRM_POL_COUNTS_AMOUNTS_tmp
from EDW_PREPROD.dbo.LOOKUP_CRM_POL_COUNTS_AMOUNTS
where policy_number in 
(  select distinct policy_number from 
(
select policy_number from edw_staging.dbo.MAP_CRM_CDC_tmp5
--union all
--select policy_number from edw_staging.dbo.MAP_CRM_CDC_tmp6
--union all
--select policy_number from edw_staging.dbo.MAP_CRM_CDC_tmp7
) t1
)

---use EDW_PREPROD


EXEC EDW_PREPROD.dbo.sp_rename 'LOOKUP_CRM_POL_COUNTS_AMOUNTS', 'LOOKUP_CRM_POL_COUNTS_AMOUNTS_base'

--drop table EDW_PREPROD.dbo.LOOKUP_CRM_POL_COUNTS_AMOUNTS
EXEC EDW_PREPROD.dbo.sp_rename 'LOOKUP_CRM_POL_COUNTS_AMOUNTS_tmp', 'LOOKUP_CRM_POL_COUNTS_AMOUNTS'


-- delete Al Fantuzzi policies
delete from EDW_PREPROD.dbo.LOOKUP_CRM_POL_COUNTS_AMOUNTS
where (uw_name = 'Al Fantuzzi' and Product_Department_Name <> 'Professional Lines')

-- dedup assureds
update EDW_PREPROD.dbo.LOOKUP_CRM_POL_COUNTS_AMOUNTS
set Assured_Code = dupe.MapsTo
from EDW_PREPROD.dbo.LOOKUP_CRM_POL_COUNTS_AMOUNTS brk
inner join edw_staging.dbo.MAP_CRM_ASSURED_DUPES dupe
on dupe.assured_code = brk.assured_code collate database_default


-- dedupe brokers
update EDW_PREPROD.dbo.LOOKUP_CRM_POL_COUNTS_AMOUNTS
set broker_code = dupe.MapsTo
from EDW_PREPROD.dbo.LOOKUP_CRM_POL_COUNTS_AMOUNTS brk
inner join EDW_PREPROD.dbo.LOOKUP_CRM_BROKER_MAPS_FINAL dupe
on dupe.brokercode = brk.broker_code collate database_default



-- dedupe orig brokers
update EDW_PREPROD.dbo.LOOKUP_CRM_POL_COUNTS_AMOUNTS
set original_broker_code = dupe.MapsTo
from EDW_PREPROD.dbo.LOOKUP_CRM_POL_COUNTS_AMOUNTS brk
inner join EDW_PREPROD.dbo.LOOKUP_CRM_BROKER_MAPS_FINAL dupe
on dupe.brokercode = brk.original_broker_code collate database_default


-- darwin direct
update EDW_PREPROD.dbo.LOOKUP_CRM_POL_COUNTS_AMOUNTS
set OwnerID= '00570000001eWtXAAU' -- john reints
where Broker_Name like '%darwin direct%'


delete from EDW_PREPROD.dbo.LOOKUP_CRM_POL_COUNTS_AMOUNTS where product_department_name = 'iBind' 


delete from EDW_PREPROD.dbo.LOOKUP_CRM_POL_COUNTS_AMOUNTS where policy_number like 'CLM%'


--select amt.* 
--into edw_preprod.dbo.LOOKUP_CRM_POL_COUNTS_AMOUNTS_miss
--from edw_preprod.dbo.LOOKUP_CRM_POL_COUNTS_AMOUNTS amt -- 95220
--left outer join src_sf.dbo.Opportunity sf
--on amt.policy_number = sf.genius_id__c collate database_default
--where id is null

delete from edw_preprod.dbo.LOOKUP_CRM_Broker_CLEANSED where broker_code not in (select distinct broker_code collate database_default from EDW_PREPROD.dbo.LOOKUP_CRM_POL_COUNTS_AMOUNTS union all select distinct original_broker_code collate database_default from EDW_PREPROD.dbo.LOOKUP_CRM_POL_COUNTS_AMOUNTS union all select distinct nanacd collate database_default from SRC_GENIUS_DB.dbo.GENZNNACHG where DATEDIFF(day,collectiondate,getdate()) <=5)


delete from edw_preprod.dbo.LOOKUP_CRM_Assured_CLEANSED where assured_code not in (select distinct assured_code collate database_default from EDW_PREPROD.dbo.LOOKUP_CRM_POL_COUNTS_AMOUNTS  union all select distinct nanacd collate database_default from SRC_GENIUS_DB.dbo.GENZNNACHG where DATEDIFF(day,collectiondate,getdate()) <=5)


-- drop tmp tables
SET @vsPrintMessage= 'drop temp tables...'

if exists (select * from edw_staging.dbo.sysobjects where name = 'MAP_CRM_POLICY_CDC')
drop table edw_staging.dbo.MAP_CRM_POLICY_CDC


if exists (select * from edw_staging.dbo.sysobjects where name = 'MAP_CRM_CDC_tmp1')
drop table edw_staging.dbo.MAP_CRM_CDC_tmp1

if exists (select * from edw_staging.dbo.sysobjects where name = 'MAP_CRM_CDC_tmp2')
drop table edw_staging.dbo.MAP_CRM_CDC_tmp2

if exists (select * from edw_staging.dbo.sysobjects where name = 'MAP_CRM_CDC_tmp3')
drop table edw_staging.dbo.MAP_CRM_CDC_tmp3

if exists (select * from edw_staging.dbo.sysobjects where name = 'MAP_CRM_CDC_tmp4')
drop table edw_staging.dbo.MAP_CRM_CDC_tmp4

if exists (select * from edw_staging.dbo.sysobjects where name = 'MAP_CRM_CLM_CDC')
drop table edw_staging.dbo.MAP_CRM_CLM_CDC

if exists (select * from edw_staging.dbo.sysobjects where name = 'MAP_CRM_POLCLM_CDC')
drop table edw_staging.dbo.MAP_CRM_POLCLM_CDC


if exists (select * from EDW_PREPROD.dbo.sysobjects where name = 'tmp_LOOKUP_CRM_POL00_BASE')
drop table EDW_PREPROD.dbo.tmp_LOOKUP_CRM_POL00_BASE


if exists (select * from EDW_PREPROD.dbo.sysobjects where name = 'tmp_LOOKUP_CRM_POL01_CLMS_COUNT')
drop table EDW_PREPROD.dbo.tmp_LOOKUP_CRM_POL01_CLMS_COUNT


if exists (select * from EDW_PREPROD.dbo.sysobjects where name = 'tmp_LOOKUP_CRM_POL02_CLMS_AMT')
drop table EDW_PREPROD.dbo.tmp_LOOKUP_CRM_POL02_CLMS_AMT


if exists (select * from EDW_PREPROD.dbo.sysobjects where name = 'tmp_LOOKUP_CRM_POL03_EST_PREM')
drop table EDW_PREPROD.dbo.tmp_LOOKUP_CRM_POL03_EST_PREM


if exists (select * from EDW_PREPROD.dbo.sysobjects where name = 'tmp_LOOKUP_CRM_POL04_PREM_USD')
drop table EDW_PREPROD.dbo.tmp_LOOKUP_CRM_POL04_PREM_USD


if exists (select * from EDW_PREPROD.dbo.sysobjects where name = 'tmp_LOOKUP_CRM_POL05_POL_LIMITS')
drop table EDW_PREPROD.dbo.tmp_LOOKUP_CRM_POL05_POL_LIMITS


if exists (select * from EDW_PREPROD.dbo.sysobjects where name = 'tmp_LOOKUP_CRM_ORB_BOR')
drop table EDW_PREPROD.dbo.tmp_LOOKUP_CRM_ORB_BOR


if exists (select * from EDW_PREPROD.dbo.sysobjects where name = 'LOOKUP_CRM_POL_COUNTS_AMOUNTS_tmp')
drop table EDW_PREPROD.dbo.LOOKUP_CRM_POL_COUNTS_AMOUNTS_tmp


if exists (select * from EDW_PREPROD.dbo.sysobjects where name = 'LOOKUP_CRM_POL_COUNTS_AMOUNTS_base')
drop table EDW_PREPROD.dbo.LOOKUP_CRM_POL_COUNTS_AMOUNTS_base


if exists (select * from edw_staging.dbo.sysobjects where name = 'MAP_CRM_CDC_tmp5')
drop table edw_staging.dbo.MAP_CRM_CDC_tmp5

if exists (select * from edw_staging.dbo.sysobjects where name = 'MAP_CRM_CDC_tmp6')
drop table edw_staging.dbo.MAP_CRM_CDC_tmp6

if exists (select * from edw_staging.dbo.sysobjects where name = 'MAP_CRM_CDC_tmp7')
drop table edw_staging.dbo.MAP_CRM_CDC_tmp7


SET @vsPrintMessage= 'drop temp tables...DONE'

-- select * from edw_preprod.dbo.LOOKUP_CRM_Broker_CLEANSED
-- select * from edw_preprod.dbo.LOOKUP_CRM_assured_CLEANSED
-- select * from EDW_PREPROD.dbo.LOOKUP_CRM_POL_COUNTS_AMOUNTS 
--where broker_code not in (select broker_code from edw_preprod.dbo.LOOKUP_CRM_broker_CLEANSED asd )
--
--select assured_code from edw_preprod.dbo.LOOKUP_CRM_Assured_CLEANSED asd
--where assured_code like 'LAND%'

-- delete assureds without policy
--delete from edw_preprod.dbo.LOOKUP_CRM_Assured_CLEANSED
--where assured_code not in (select assured_code from EDW_PREPROD.dbo.LOOKUP_CRM_POL_COUNTS_AMOUNTS )
--

EXEC etl.audit.log_isql_etl_end  @ps_table_name = 'SSIS.usp_CRM_Policies_noCDC' 

END TRY



BEGIN CATCH
EXEC etl.dbo.usp_SSIS_Raise_Error_Message @vsPrintMessage
END CATCH

SET NOCOUNT OFF

END



















