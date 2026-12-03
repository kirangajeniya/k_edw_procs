-- Database: SRC_SF
-- Schema: SSIS
-- Procedure: usp_CRM_Brokers


CREATE PROCEDURE [SSIS].[usp_CRM_Brokers]

AS

BEGIN

/**********************************************************************************************************
* SP Name:usp_CRM_BROKERS
* Parameters: None
*			
*  
* Purpose:	Conversion SP for  \\awchpdw02\d$\CRM\01_CRM_BROKERS.sql
			* Created By: rmotiani
* Created On: 08/24/2009
* Modified by:
* tp 5/7/18	Add index to LOOKUP_CRM_Broker_CLEANSED table
* tp 8/13/21 Optimize query for tmp_LOOKUP_CRM_ORIGBRK_BASE, was using 270GB of memory to execute

*********************************************************************************************************/


SET NOCOUNT ON

DECLARE

@vsPrintMessage NVARCHAR(2000)='', @vsSQL NVARCHAR(2000)

BEGIN TRY


EXEC etl.audit.log_isql_etl_start  @ps_table_name = 'SSIS.usp_CRM_Brokers'



SET @vsPrintMessage= 'Create tmp_company8 table ...'
if exists (select * from EDW_Staging.dbo.sysobjects where name = 'tmp_company8_crm')
drop table edw_staging.dbo.tmp_company8_crm


select *,CONVERT(VARCHAR(200),NULL) AS MapsTo ---added by rmotiani 08/24/2009 after commenting add column as below
into edw_staging.dbo.tmp_company8_crm
from edw_staging.dbo.tmp_company8
where brokerflag='Y' or originalbrokerflag='Y' or transactionbrokerflag = 'Y'

delete from [EDW_Staging].dbo.[tmp_Company8_crm]
where companycode like 'DRP%'


ALTER TABLE [EDW_Staging].dbo.[tmp_Company8_crm] ALTER COLUMN domicileregionname VARCHAR(50)

ALTER TABLE [EDW_Staging].dbo.[tmp_Company8_crm] ALTER COLUMN domicilecountryname VARCHAR(50)

ALTER TABLE [EDW_Staging].dbo.[tmp_Company8_crm] ALTER COLUMN domicilestatename VARCHAR(50)

ALTER TABLE [EDW_Staging].dbo.[tmp_Company8_crm] ALTER COLUMN companycode VARCHAR(50)

ALTER TABLE [EDW_Staging].dbo.[tmp_Company8_crm] ALTER COLUMN [CompanyName] VARCHAR(200)

ALTER TABLE [EDW_Staging].dbo.[tmp_Company8_crm] ALTER COLUMN [LegalName] VARCHAR(200)

ALTER TABLE [EDW_Staging].dbo.[tmp_Company8_crm] ALTER COLUMN [AddressName] VARCHAR(200)

ALTER TABLE [EDW_Staging].dbo.[tmp_Company8_crm] ALTER COLUMN Address VARCHAR(200)

ALTER TABLE [EDW_Staging].dbo.[tmp_Company8_crm] ALTER COLUMN emailAddress VARCHAR(200)

ALTER TABLE [EDW_Staging].dbo.[tmp_Company8_crm] ALTER COLUMN AddressLine1 VARCHAR(200)

ALTER TABLE [EDW_Staging].dbo.[tmp_Company8_crm] ALTER COLUMN AddressLine2 VARCHAR(200)

ALTER TABLE [EDW_Staging].dbo.[tmp_Company8_crm] ALTER COLUMN AddressLine3 VARCHAR(200)

ALTER TABLE [EDW_Staging].dbo.[tmp_Company8_crm] ALTER COLUMN AddressLine5 VARCHAR(200)

ALTER TABLE [EDW_Staging].dbo.[tmp_Company8_crm] ALTER COLUMN zone VARCHAR(50)


INSERT INTO [EDW_Staging].[dbo].[tmp_Company8_crm]
           ([CompanyCode]
           ,[CompanyName]
           ,[LegalName]
           ,[AddressName]
           ,[DomicileRegion]
           ,[DomicileCountry]
           ,[DomicileState]
           ,[Address]
           ,[PostalCode]
           ,[Fortune500] 
           ,[NAIC]
           ,[MarketCapital]
           ,[AnnualRevenue]
           ,[DunnandBradstreetNumber]
           ,[PhoneNumber]
           ,[FaxNumber]
           ,[EMailAddress]
           ,[BrokerFlag]
           ,[InsurerFlag]
           ,[AssuredFlag] 
           ,[RSCBrokerFlag]
           ,[OriginalBrokerFlag]
           ,[CaptiveFlag]
           ,[ReassuredFlag]
           ,[SICCode]
           ,[ParticipantFlag]
           ,[DomicileRegionName]
           ,[DomicileCountryName]
           ,[DomicileStateName]
           ,[AddressLine1] 
           ,[AddressLine2]
           ,[AddressLine3]
           ,[AddressLine4]
           ,[AddressLine5]
           ,[ClaimantFlag]
           ,[CLM_AssuredFlag]
           ,[CLM_LossBrokerFlag]
           ,[PayeeFlag]
           ,[SettlementFlag]
           ,[TransactionBrokerFlag] 
           ,[TransactionInsurerFlag]
           ,[TransactionAssuredFlag]
           ,[SL_License_No]
           ,[SLA_Number]
           ,[TotRevenue]
           ,[ULCarrierFlag]
           ,[Zone]
           ,[START_DATE]
)
     
select 
CompanyCode,
CompanyName,
LegalName,
AddressName,
[DomicileRegion],
[DomicileCountry],
[DomicileState],
[Address],
[PostalCode],
[Fortune500],
[NAIC],
[MarketCapital],
[AnnualRevenue],
[DunnandBradstreetNumber],
[PhoneNumber],
[FaxNumber],
[EMailAddress],
[BrokerFlag],
[InsurerFlag],
[AssuredFlag],
[RSCBrokerFlag],
[OriginalBrokerFlag],
[CaptiveFlag],
[ReassuredFlag],
case when [SICCode] = 'Uncoded' then '-9999' else [SICCode] end,
[ParticipantFlag],
[DomicileRegionName],	
[DomicileCountryName],
[DomicileStateName],
[AddressLine1],
[AddressLine2],
[AddressLine3],
[AddressLine4],
[AddressLine5],
[ClaimantFlag],
[CLM_AssuredFlag],
[CLM_LossBrokerFlag],
[PayeeFlag],
[SettlementFlag],
[TransactionBrokerFlag], 
[TransactionInsurerFlag],
[TransactionAssuredFlag],
[SL_Licence_No],
[SLA_Number],
[TotRevenue],
[ULCarrierFlag],
[Zone],
0
  FROM [EDW_Staging].[Websure].[Company]
where brokerflag='Y' or originalbrokerflag='Y' or transactionbrokerflag = 'Y'

INSERT INTO [EDW_Staging].[dbo].[tmp_Company8_crm]
           ([CompanyCode]
           ,[CompanyName]
           ,[LegalName]
           ,[AddressName]
           ,[DomicileRegion]
           ,[DomicileCountry]
           ,[DomicileState]
           ,[Address]
           ,[PostalCode]
           ,[Fortune500] --10
           ,[NAIC]
           ,[MarketCapital]
           ,[AnnualRevenue]
           ,[DunnandBradstreetNumber]
           ,[PhoneNumber]
           ,[FaxNumber]
           ,[EMailAddress]
           ,[BrokerFlag]
           ,[InsurerFlag]
           ,[AssuredFlag] --20
           ,[RSCBrokerFlag]
           ,[OriginalBrokerFlag]
           ,[CaptiveFlag]
           ,[ReassuredFlag]
           ,[SICCode]
           ,[ParticipantFlag]
           ,[DomicileRegionName]
           ,[DomicileCountryName]
           ,[DomicileStateName]
           ,[AddressLine1] --30
           ,[AddressLine2]
           ,[AddressLine3]
           ,[AddressLine4]
           ,[AddressLine5]
           ,[ClaimantFlag]
           ,[CLM_AssuredFlag]
           ,[CLM_LossBrokerFlag]
           ,[PayeeFlag]
           ,[SettlementFlag]
           ,[TransactionBrokerFlag] --40
           ,[TransactionInsurerFlag]
           ,[TransactionAssuredFlag]
           ,[SL_License_No]
           ,[SLA_Number]
           ,[TotRevenue]
           ,[ULCarrierFlag]
           ,[Zone]
           ,[START_DATE]
)
     
select 
CompanyCode	=	'DRP' + PRODID,
CompanyName	=	case when len(prodname)>200 then left(prodname,PATINDEX ( '%;%' , prodname )
) else prodname end,
LegalName	=	case when len(prodname)>200 then left(prodname,PATINDEX ( '%;%' , prodname )
) else prodname end,
AddressName	=	left(prodname,30),
[DomicileRegion]	=	'NAMER',
[DomicileCountry]	=	'USA',
[DomicileState]		= convert(varchar(8),prodstate),
[Address]	=	left(prodaddress1 + ', ' + case when prodaddress2 is null then '' else prodaddress2 + ', ' end +  prodcity  + ', ' + prodstate + ' ' + prodzip,42),
[PostalCode]		= prodzip,
[Fortune500]		= 'Uncoded',
[NAIC]				= 'Uncoded',
[MarketCapital]		= 'Uncoded',
[AnnualRevenue]		= 'Uncoded',
[DunnandBradstreetNumber]= 'Uncoded',
[PhoneNumber]		= isnull(prodphone,'Uncoded'),
[FaxNumber]			= isnull(prodfax,'Uncoded'),
[EMailAddress]		= isnull(prodemail,'Uncoded'),
[BrokerFlag]		= 'Y',
[InsurerFlag]		= 'N',
[AssuredFlag]		= 'N',
[RSCBrokerFlag]		= 'N',
[OriginalBrokerFlag]= 'N',
[CaptiveFlag]		= 'N',
[ReassuredFlag]		= 'N',
[SICCode]			= '',
[ParticipantFlag]	= 'N',
[DomicileRegionName]=	'NORTH AMERICA',	
[DomicileCountryName]	= 'UNITED STATES OF AMERICA',
[DomicileStateName] = convert(varchar(50),''),
[AddressLine1]	=	case when len(prodaddress1)>200 then left(prodaddress1,PATINDEX ( '%;%' , prodaddress1 )
) else prodaddress1 end,
[AddressLine2]	= isnull(case when len(prodaddress2)>200 then left(prodaddress2,PATINDEX ( '%;%' , prodaddress2 )
) else prodaddress2 end,'Uncoded'),
[AddressLine3]	= prodcity,
[AddressLine4]		= 'Uncoded',
[AddressLine5]		= prodzip,
[ClaimantFlag]		= 'N',
[CLM_AssuredFlag]	= 'N',
[CLM_LossBrokerFlag]= 'N',
[PayeeFlag]			= 'Y',
[SettlementFlag]	= 'N',
[TransactionBrokerFlag]		= 'Y', 
[TransactionInsurerFlag]	= 'N',
[TransactionAssuredFlag]	= 'N',
[SL_Licence_No]		= '0',
[SLA_Number]		= '0',
[TotRevenue]		= 0,
[ULCarrierFlag]		= 'N',
[Zone]				= isnull(z.[BrokerZone],'Uncoded'),
0 from 
SRC_DRW_DB.dbo.V_EDW_PRODUCER_FULL_WITH_CDC prod
left outer join [EDW_Staging].[dbo].[MAP_BROKER_ZONE] z on
z.[DomicileState] = prod.prodstate

---commented by rmotiani 08/24/2009
--ALTER TABLE edw_staging.dbo.tmp_Company8_crm ADD
--	MapsTo varchar(200) NULL


update edw_staging.dbo.tmp_Company8_crm
set MapsTo = CompanyCode


update edw_staging.dbo.tmp_Company8_crm
set MapsTo = dupe.MapsTo
from edw_staging.dbo.tmp_Company8_crm brk
inner join EDW_PREPROD.dbo.LOOKUP_CRM_BROKER_MAPS_FINAL dupe
on dupe.brokercode = brk.companycode collate database_default


SET @vsPrintMessage= 'Create tmp_company8 table ...done'


SET @vsPrintMessage= 'CRM...broker table base...'
if exists (select * from EDW_PREPROD.dbo.sysobjects where name = 'tmp_LOOKUP_CRM_BROKER_BASE')
drop table EDW_PREPROD.dbo.tmp_LOOKUP_CRM_BROKER_BASE


select distinct [broker code] AS "Broker_Code"
into EDW_PREPROD.dbo.tmp_LOOKUP_CRM_BROKER_BASE
 from edw_preprod.dbo.lookup_broker

insert into EDW_PREPROD.dbo.tmp_LOOKUP_CRM_BROKER_BASE
select distinct CompanyCode
  FROM [EDW_Staging].[Websure].[Company]
where brokerflag='Y' or originalbrokerflag='Y' or transactionbrokerflag = 'Y'

-- in force premium
SET @vsPrintMessage= 'CRM...broker table prems...'
if exists (select * from EDW_PREPROD.dbo.sysobjects where name = 'tmp_LOOKUP_CRM_INFORCE_PREMIUM_SPLIT_BRK')
drop table EDW_PREPROD.dbo.tmp_LOOKUP_CRM_INFORCE_PREMIUM_SPLIT_BRK


if exists (select * from EDW_PREPROD.dbo.sysobjects where name = 'tmp_LOOKUP_CRM_INFORCE_PREMIUM_SPLIT_FINAL_BRK')
drop table EDW_PREPROD.dbo.tmp_LOOKUP_CRM_INFORCE_PREMIUM_SPLIT_FINAL_BRK


select 
count_big(distinct pol.PLCY_NBR) AS Policy_Number, 
pol.BRKR_LEGAL_NM AS Broker_Name, 
pol.BRKR_CD AS Broker_Code, 
pol.PLCY_PROD_DEPT_NAME AS Product_Department_Name, 
sum(rs.PREMIUMUSD) AS Premium__USD_, 
case  when min(pol.PLCY_PROD_DEPT_NAME) in ('Professional Lines', 'D&O Private/Not for Profit', 'European Errors and Omissions') then sum(rs.PREMIUMUSD) else 0 end  AS Premium__USD__PL, 
case  when min(pol.PLCY_PROD_DEPT_NAME) = 'Property Energy' then sum(rs.PREMIUMUSD) else 0 end  AS Premium__USD__PropEN, 
case  when min(pol.PLCY_PROD_DEPT_NAME) = 'General Casualty' then sum(rs.PREMIUMUSD) else 0 end  AS Premium__USD__GC, 
case  when min(pol.PLCY_PROD_DEPT_NAME) = 'Fronted Property' then sum(rs.PREMIUMUSD) else 0 end  AS Premium__USD__Fronted_Property, 
case  when min(pol.PLCY_PROD_DEPT_NAME) = 'Healthcare PL' then sum(rs.PREMIUMUSD) else 0 end  AS Premium__USD__HC, 
case  when min(pol.PLCY_PROD_DEPT_NAME) = 'Property' then sum(rs.PREMIUMUSD) else 0 end  AS Premium__USD__Property,
case  when min(pol.PLCY_PROD_DEPT_NAME) = 'iBind' and dr_lineofbusiness = 'D&O' then sum(rs.PREMIUMUSD) else 0 end  AS Premium__USD__iBind_DO,
case  when min(pol.PLCY_PROD_DEPT_NAME) = 'iBind' and dr_lineofbusiness = 'E&O' then sum(rs.PREMIUMUSD) else 0 end  AS Premium__USD__iBind_EO
into EDW_PREPROD.dbo.tmp_LOOKUP_CRM_INFORCE_PREMIUM_SPLIT_BRK
from 
EDW_PREPROD.dbo.MAP_POLICY_DIRECT pol, 
EDW_PREPROD.WHSUSR.RS_Direct_Underwriting rs,
edw_preprod.dbo.att_plcy_edw att
 where 
pol.EXP__1 >= getdate() 
and pol.BE_ID = rs.DIRECT_MSTR_PLCY_OID
and pol.PLCY_PROD_DEPT_NAME <> 'Program Business'
and att.MSTR_PLCY_CD = pol.MSTR_PLCY_CD
group by pol.BRKR_LEGAL_NM, pol.BRKR_CD, pol.PLCY_PROD_DEPT_NAME,dr_lineofbusiness



SELECT     
Broker_Code, 
SUM(Premium__USD__PL) AS Premium_USD_PL, 
SUM(Premium__USD__PropEN) AS Premium_USD_PropEN, 
SUM(Premium__USD__GC) AS Premium_USD_GC, 
SUM(Premium__USD__Fronted_Property) AS Premium_USD_Fronted_Property, 
SUM(Premium__USD__HC) AS Premium_USD_HC, 
SUM(Premium__USD__Property) AS Premium_USD_Property, 
SUM(Premium__USD__iBind_DO) as Premium_USD_iBind_DO,
SUM(Premium__USD__iBind_EO) as Premium_USD_iBind_EO,
SUM(Policy_Number) AS "Policy_Count",
SUM(Premium__USD_) AS "Premium__USD_"
into EDW_PREPROD.dbo.tmp_LOOKUP_CRM_INFORCE_PREMIUM_SPLIT_FINAL_BRK
FROM         EDW_PREPROD.dbo.tmp_LOOKUP_CRM_INFORCE_PREMIUM_SPLIT_BRK
GROUP BY Broker_Code


-- broker claims paid
SET @vsPrintMessage= 'CRM...broker table clms...'
if exists (select * from EDW_PREPROD.dbo.sysobjects where name = 'tmp_LOOKUP_CRM_BRK_CLMS_AMT')
drop table EDW_PREPROD.dbo.tmp_LOOKUP_CRM_BRK_CLMS_AMT


select 
pol.BRKR_CD AS Broker_Code, 
sum((rs.AUTH_CLM_PD_USD + rs.LAE_USD) * -1) AS Gross_Loss___ALAE_Paid__USD_
into EDW_PREPROD.dbo.tmp_LOOKUP_CRM_BRK_CLMS_AMT
 from 
EDW_PREPROD.dbo.MAP_POLICY_DIRECT pol, 
EDW_PREPROD.WHSUSR.RS_Direct_Underwriting rs,
edw_preprod.dbo.att_plcy_edw att
 where 
pol.BE_ID = rs.DIRECT_MSTR_PLCY_OID
and pol.PLCY_PROD_DEPT_NAME <> 'Program Business'
and att.MSTR_PLCY_CD = pol.MSTR_PLCY_CD
 group by pol.BRKR_CD


-- broker clms count
SET @vsPrintMessage= 'broker claims count ...'
if exists (select * from EDW_PREPROD.dbo.sysobjects where name = 'tmp_LOOKUP_CRM_BRK_CLMS_COUNT')
drop table EDW_PREPROD.dbo.tmp_LOOKUP_CRM_BRK_CLMS_COUNT


select 
count_big(distinct MAP_CLM.CLM_MSTR_REF) AS Claims_Count, 
T2.BRKR_CD AS Broker_Code
into EDW_PREPROD.dbo.tmp_LOOKUP_CRM_BRK_CLMS_COUNT
 from (
select MAP_CLM.BE_ID AS BE_ID, MAP_CLM.CLM_MSTR_REF AS CLM_MSTR_REF
 from EDW_PREPROD.dbo.MAP_CLM_EDW MAP_CLM
 where MAP_CLM.START_DATE <= getdate() and MAP_CLM.END_DATE > getdate() 
and MAP_CLM.clm_mstr_ref <> '-9999' and MAP_CLM.CLM_SECT <> '$NOOID') MAP_CLM LEFT OUTER JOIN ((
select MAP_POLICY_DIRECT.BE_ID AS BE_ID, MAP_POLICY_DIRECT.BRKR_CD AS BRKR_CD
 from EDW_PREPROD.dbo.MAP_POLICY_DIRECT MAP_POLICY_DIRECT,
edw_preprod.dbo.att_plcy_edw att
 where 
 MAP_POLICY_DIRECT.INWD_OTWD_CD in ('1', '-9999')
and MAP_POLICY_DIRECT.PLCY_PROD_DEPT_NAME <> 'Program Business'
and att.MSTR_PLCY_CD = MAP_POLICY_DIRECT.MSTR_PLCY_CD
) T2 
INNER JOIN EDW_PREPROD.WHSUSR.RS_Direct_Claim RS_Direct_Claims 
on T2.BE_ID = RS_Direct_Claims.DIRECT_MSTR_PLCY_OID) 
on MAP_CLM.BE_ID = RS_Direct_Claims.CLM_SECT_OID
 group by T2.BRKR_CD


-- broker final table
SET @vsPrintMessage= 'CRM...broker table final with dupes...'
if exists (select * from EDW_PREPROD.dbo.sysobjects where name = 'LOOKUP_CRM_BROKER_COUNTS_AMTS_DUPES')
drop table EDW_PREPROD.dbo.LOOKUP_CRM_BROKER_COUNTS_AMTS_DUPES


SELECT     
base.Broker_Code, 
isnull(dupe.mapsto,base.Broker_Code) as MapsTo,
isnull(pol_ct.Policy_Count, 0) as [Policy Count],
isnull(pol_ct.Premium__USD_,0) as [Premium (USD)],
isnull(pol_ct.Premium_USD_PL,0) as [Premium (USD) PL],
isnull(pol_ct.Premium_USD_PropEN,0) as [Premium (USD) EN],
isnull(pol_ct.Premium_USD_GC,0) as [Premium (USD) GC],
isnull(pol_ct.Premium_USD_Fronted_Property,0) as [Premium (USD) FP],
isnull(pol_ct.Premium_USD_HC,0) as [Premium (USD) HC],
isnull(pol_ct.Premium_USD_Property,0) as [Premium (USD) PROP],
isnull(pol_ct.Premium_USD_iBind_DO,0) as [Premium (USD) iBind DO],
isnull(pol_ct.Premium_USD_iBind_EO,0) as [Premium (USD) iBind EO],
isnull(clm_ct.Claims_Count, 0) as [Claims Count],
isnull(clm_amt.Gross_Loss___ALAE_Paid__USD_,0) as [Gross Loss & ALAE Paid (USD)]
into EDW_PREPROD.dbo.LOOKUP_CRM_BROKER_COUNTS_AMTS_DUPES
FROM         EDW_PREPROD.dbo.tmp_LOOKUP_CRM_BROKER_BASE base LEFT OUTER JOIN
                      EDW_PREPROD.dbo.tmp_LOOKUP_CRM_INFORCE_PREMIUM_SPLIT_FINAL_BRK pol_ct ON base.Broker_Code = pol_ct.Broker_Code LEFT OUTER JOIN
                      EDW_PREPROD.dbo.tmp_LOOKUP_CRM_BRK_CLMS_COUNT clm_ct ON base.Broker_Code = clm_ct.Broker_Code LEFT OUTER JOIN
                      EDW_PREPROD.dbo.tmp_LOOKUP_CRM_BRK_CLMS_AMT clm_amt ON base.Broker_Code = clm_amt.Broker_Code 
left outer join EDW_PREPROD.dbo.LOOKUP_CRM_BROKER_MAPS_FINAL dupe
on dupe.brokercode = base.Broker_Code collate database_default



if exists (select * from src_sf.dbo.sysobjects where name = 'itd_broker')
drop table src_sf.dbo.itd_broker;

select 
BrokerCode,
MIN(year(inception)) as minInception,
MAX(year(inception)) as maxInception,
count(distinct year(inception)) as countInception,
SUM(premium) as PremiumITD
into src_sf.dbo.itd_broker
from EDW_PREPROD.dbo.LOOKUP_PROFITABILITY
group by BrokerCode
order by 1

if exists (select * from EDW_PREPROD.dbo.sysobjects where name = 'LOOKUP_CRM_BROKER_COUNTS_AMTS_DUPES_ITD')
drop table EDW_PREPROD.dbo.LOOKUP_CRM_BROKER_COUNTS_AMTS_DUPES_ITD;

-- here
 select 
 bb.*,
 isnull(itd.minInception , 9999) as minInception,
 isnull(itd.maxInception , 0) as maxInception,
 isnull(itd.countInception , 0) as countInception, 
 isnull(itd.PremiumITD , 0) as PremiumITD
 into EDW_PREPROD.dbo.LOOKUP_CRM_BROKER_COUNTS_AMTS_DUPES_ITD
from EDW_PREPROD.dbo.LOOKUP_CRM_BROKER_COUNTS_AMTS_DUPES bb
 left outer join src_sf.dbo.itd_broker itd on itd.BrokerCode = bb.Broker_Code


update EDW_PREPROD.dbo.LOOKUP_CRM_BROKER_COUNTS_AMTS_DUPES_ITD
set MapsTo = dupe.MapsTo
from EDW_PREPROD.dbo.LOOKUP_CRM_BROKER_COUNTS_AMTS_DUPES_ITD brk
inner join EDW_PREPROD.dbo.LOOKUP_CRM_BROKER_MAPS_FINAL  dupe
on dupe.brokercode = brk.broker_code collate database_default


SET @vsPrintMessage= 'CRM...broker table final deduped...'
if exists (select * from EDW_PREPROD.dbo.sysobjects where name = 'LOOKUP_CRM_BROKER_COUNTS_AMTS')
drop table EDW_PREPROD.dbo.LOOKUP_CRM_BROKER_COUNTS_AMTS


select 
MapsTo as Broker_Code,
cast('Uncoded' as varchar(255)) as Broker_Name,
cast('Uncoded' as varchar(75)) as BrokerGroup,
cast('Uncoded' as varchar(75)) as RegionalBrokerGroup,
cast('Uncoded' as varchar(75)) as BrokerType,
sum([Policy Count]) as [Policy Count],
sum([Premium (USD)]) as [Premium (USD)],
sum([Premium (USD) PL]) as [Premium (USD) PL],
sum([Premium (USD) EN]) as [Premium (USD) EN],
sum([Premium (USD) GC]) as [Premium (USD) GC],
sum([Premium (USD) FP]) as [Premium (USD) FP],
sum([Premium (USD) HC]) as [Premium (USD) HC],
sum([Premium (USD) PROP]) as [Premium (USD) PROP],
sum([Premium (USD) iBind DO]) as [Premium (USD) iBind DO],
sum([Premium (USD) iBind EO]) as [Premium (USD) iBind EO],
sum([Claims Count]) as [Claims Count],
sum([Gross Loss & ALAE Paid (USD)]) as [Gross Loss & ALAE Paid (USD)],
min(minInception) as minInception,
--minInception,
 MAX(maxInception) as maxInception,
 max(countInception) as countInception, 
 sum(PremiumITD) as PremiumITD
into  EDW_PREPROD.dbo.LOOKUP_CRM_BROKER_COUNTS_AMTS
 from EDW_PREPROD.dbo.LOOKUP_CRM_BROKER_COUNTS_AMTS_DUPES_ITD
--where mapsto = 'ABDI0001'
group by MapsTo--,minInception



SET @vsPrintMessage= 'base attribs ...'
if exists (select * from EDW_PREPROD.dbo.sysobjects where name = 'tmp_LOOKUP_CRM_BROKER_BASE_ATTRIBS')
drop table EDW_PREPROD.dbo.tmp_LOOKUP_CRM_BROKER_BASE_ATTRIBS


select distinct
pol.legalname AS Broker_Name, 
pol.companycode as Broker_Code,
isnull(grp.masterbrokergroup,'Uncoded') as BrokerGroup,
isnull(grp.brokergroupregion,'Uncoded') as RegionalBrokerGroup,
'Broker of Record' as BrokerType
into EDW_PREPROD.dbo.tmp_LOOKUP_CRM_BROKER_BASE_ATTRIBS
from 
edw_staging.dbo.tmp_company8_crm pol
left outer join [EDW_Staging].[dbo].[MAP_BROKER_GROUPS] grp 
on grp.brokercode = pol.mapsto 
where pol.brokerflag='Y'


SET @vsPrintMessage= 'Update base attribs on final table ...'
update EDW_PREPROD.dbo.LOOKUP_CRM_BROKER_COUNTS_AMTS 
set 
Broker_Name =		case when atts.Broker_Name is null then 'Uncoded' else replace(atts.Broker_Name,',','') end,
BrokerGroup =			case when atts.BrokerGroup is null then 'Uncoded' else replace(atts.BrokerGroup,',','') end,
RegionalBrokerGroup =	case when atts.RegionalBrokerGroup is null then 'Uncoded' else replace(atts.RegionalBrokerGroup,',','') end,
BrokerType =			'Broker of Record' 
from EDW_PREPROD.dbo.LOOKUP_CRM_BROKER_COUNTS_AMTS final -- 2985
inner join EDW_PREPROD.dbo.tmp_LOOKUP_CRM_BROKER_BASE_ATTRIBS atts
on atts.broker_code = final.broker_code collate database_default

-- here ****
SET @vsPrintMessage= 'CRM...origbroker table base...'
if exists (select * from EDW_PREPROD.dbo.sysobjects where name = 'tmp_LOOKUP_CRM_ORIGBRK_BASE')
drop table EDW_PREPROD.dbo.tmp_LOOKUP_CRM_ORIGBRK_BASE

--select --top 1000
--distinct 
--replace(MAP_ORIGINAL_BROKER.ORIGN_BRKR_LEGAL_NM, ',', '') AS Broker_Name, 
--MAP_ORIGINAL_BROKER.ORIGN_BRKR_CD AS Broker_Code,
--MAP_ORIGINAL_BROKER.ORIGN_BRKR_CD AS MapsTo,
--grp.masterbrokergroup as BrokerGroup,
--grp.brokergroupregion as RegionalBrokerGroup,
--count_big(distinct pol.PLCY_NBR) AS Policy_Number, 
--sum(rs.PREMIUMUSD) AS Premium__USD_, 
--case  when min(pol.PLCY_PROD_DEPT_NAME) in ('Professional Lines', 'D&O Private/Not for Profit', 'European Errors and Omissions') then sum(rs.PREMIUMUSD) else 0 end  AS Premium__USD__PL, 
--case  when min(pol.PLCY_PROD_DEPT_NAME) = 'Property Energy' then sum(rs.PREMIUMUSD) else 0 end  AS Premium__USD__PropEN, 
--case  when min(pol.PLCY_PROD_DEPT_NAME) = 'General Casualty' then sum(rs.PREMIUMUSD) else 0 end  AS Premium__USD__GC, 
--case  when min(pol.PLCY_PROD_DEPT_NAME) = 'Fronted Property' then sum(rs.PREMIUMUSD) else 0 end  AS Premium__USD__Fronted_Property, 
--case  when min(pol.PLCY_PROD_DEPT_NAME) = 'Healthcare PL' then sum(rs.PREMIUMUSD) else 0 end  AS Premium__USD__HC, 
--case  when min(pol.PLCY_PROD_DEPT_NAME) = 'Property' then sum(rs.PREMIUMUSD) else 0 end  AS Premium__USD__Property,
--case  when min(pol.PLCY_PROD_DEPT_NAME) = 'iBind' and dr_lineofbusiness = 'D&O' then sum(rs.PREMIUMUSD) else 0 end  AS Premium__USD__iBind_DO,
--case  when min(pol.PLCY_PROD_DEPT_NAME) = 'iBind' and dr_lineofbusiness = 'E&O' then sum(rs.PREMIUMUSD) else 0 end  AS Premium__USD__iBind_EO
--into EDW_PREPROD.dbo.tmp_LOOKUP_CRM_ORIGBRK_BASE
-- from 
--EDW_PREPROD.dbo.MAP_ORIG_BRKR MAP_ORIGINAL_BROKER inner join 
--EDW_PREPROD.WHSUSR.RS_Direct_Underwriting rs
--on MAP_ORIGINAL_BROKER.BE_ID = rs.ORIGN_BRKR_OID
--inner join EDW_PREPROD.dbo.MAP_POLICY_DIRECT pol
--on pol.BE_ID = rs.DIRECT_MSTR_PLCY_OID
--inner join edw_preprod.dbo.att_plcy_edw att
--on att.MSTR_PLCY_CD = pol.MSTR_PLCY_CD
--left outer join [EDW_Staging].[dbo].[MAP_BROKER_GROUPS] grp 
--on grp.brokercode = MAP_ORIGINAL_BROKER.ORIGN_BRKR_CD collate database_default
-- where 
-- pol.EXP__1 >= getdate() and
--pol.INWD_OTWD_CD in ('1', '-9999')  
--and pol.PLCY_PROD_DEPT_NAME <> 'Program Business'
--and MAP_ORIGINAL_BROKER.ORIGN_BRKR_NAME <> 'Uncoded'
--and MAP_ORIGINAL_BROKER.ORIGN_BRKR_CD not in (select broker_code from EDW_PREPROD.dbo.LOOKUP_CRM_BROKER_COUNTS_AMTS_DUPES)
--group by
--replace(MAP_ORIGINAL_BROKER.ORIGN_BRKR_LEGAL_NM, ',', '') , 
--MAP_ORIGINAL_BROKER.ORIGN_BRKR_CD,
--grp.masterbrokergroup ,
--grp.brokergroupregion ,
--dr_lineofbusiness

select --top 1000
MAP_ORIGINAL_BROKER.ORIGN_BRKR_LEGAL_NM AS Broker_Name, 
MAP_ORIGINAL_BROKER.ORIGN_BRKR_CD AS Broker_Code,
MAP_ORIGINAL_BROKER.ORIGN_BRKR_CD AS MapsTo,
grp.masterbrokergroup as BrokerGroup,
grp.brokergroupregion as RegionalBrokerGroup,
count_big(distinct pol.PLCY_NBR) AS Policy_Number, 
sum(rs.PREMIUMUSD) AS Premium__USD_, 
case  when min(pol.PLCY_PROD_DEPT_NAME) in ('Professional Lines', 'D&O Private/Not for Profit', 'European Errors and Omissions') then sum(rs.PREMIUMUSD) else 0 end  AS Premium__USD__PL, 
case  when min(pol.PLCY_PROD_DEPT_NAME) = 'Property Energy' then sum(rs.PREMIUMUSD) else 0 end  AS Premium__USD__PropEN, 
case  when min(pol.PLCY_PROD_DEPT_NAME) = 'General Casualty' then sum(rs.PREMIUMUSD) else 0 end  AS Premium__USD__GC, 
case  when min(pol.PLCY_PROD_DEPT_NAME) = 'Fronted Property' then sum(rs.PREMIUMUSD) else 0 end  AS Premium__USD__Fronted_Property, 
case  when min(pol.PLCY_PROD_DEPT_NAME) = 'Healthcare PL' then sum(rs.PREMIUMUSD) else 0 end  AS Premium__USD__HC, 
case  when min(pol.PLCY_PROD_DEPT_NAME) = 'Property' then sum(rs.PREMIUMUSD) else 0 end  AS Premium__USD__Property,
case  when min(pol.PLCY_PROD_DEPT_NAME) = 'iBind' and dr_lineofbusiness = 'D&O' then sum(rs.PREMIUMUSD) else 0 end  AS Premium__USD__iBind_DO,
case  when min(pol.PLCY_PROD_DEPT_NAME) = 'iBind' and dr_lineofbusiness = 'E&O' then sum(rs.PREMIUMUSD) else 0 end  AS Premium__USD__iBind_EO
into #tmp_LOOKUP_CRM_ORIGBRK_BASE
from EDW_PREPROD.dbo.MAP_ORIG_BRKR MAP_ORIGINAL_BROKER inner join 
EDW_PREPROD.WHSUSR.RS_Direct_Underwriting rs on MAP_ORIGINAL_BROKER.BE_ID = rs.ORIGN_BRKR_OID
inner join EDW_PREPROD.dbo.MAP_POLICY_DIRECT pol on pol.BE_ID = rs.DIRECT_MSTR_PLCY_OID
inner join edw_preprod.dbo.att_plcy_edw att on att.MSTR_PLCY_CD = pol.MSTR_PLCY_CD
left outer join EDW_Staging.dbo.MAP_BROKER_GROUPS grp on grp.brokercode = MAP_ORIGINAL_BROKER.ORIGN_BRKR_CD collate database_default
where pol.EXP__1 >= getdate() and
pol.INWD_OTWD_CD in ('1', '-9999')  
and pol.PLCY_PROD_DEPT_NAME <> 'Program Business'
and MAP_ORIGINAL_BROKER.ORIGN_BRKR_NAME <> 'Uncoded'
group by
MAP_ORIGINAL_BROKER.ORIGN_BRKR_LEGAL_NM, 
MAP_ORIGINAL_BROKER.ORIGN_BRKR_CD,
grp.masterbrokergroup ,
grp.brokergroupregion ,
dr_lineofbusiness

delete from #tmp_LOOKUP_CRM_ORIGBRK_BASE
where Broker_Code in (select broker_code from EDW_PREPROD.dbo.LOOKUP_CRM_BROKER_COUNTS_AMTS_DUPES)

update #tmp_LOOKUP_CRM_ORIGBRK_BASE
set Broker_Name = replace(Broker_Name, ',', '')

select distinct * 
into EDW_PREPROD.dbo.tmp_LOOKUP_CRM_ORIGBRK_BASE
from #tmp_LOOKUP_CRM_ORIGBRK_BASE

if exists (select * from src_sf.dbo.sysobjects where name = 'itd_broker_orig')
drop table src_sf.dbo.itd_broker_orig;
 
 select 
 origbrk.ORIGN_BRKR_CD AS ORIGN_BRKR_CD, 
min(year(pol.INCEPT__1)) AS minInception,
max(year(pol.INCEPT__1)) AS maxInception,
count(distinct year(pol.INCEPT__1)) AS countInception,
 sum(rs.PREMIUMUSD) AS PremiumITD
 into src_sf.dbo.itd_broker_orig
 from 
 EDW_PREPROD.dbo.MAP_ORIG_BRKR origbrk, 
 EDW_PREPROD.dbo.MAP_POLICY_DIRECT pol, 
 EDW_PREPROD.WHSUSR.RS_Direct_Underwriting rs
 where 
 origbrk.END_DATE = '12/31/9999' and 
 origbrk.ORIGN_BRKR_CD  <> '-9999' and 
 origbrk.BE_ID = rs.ORIGN_BRKR_OID and 
 pol.BE_ID = rs.DIRECT_MSTR_PLCY_OID
 group by origbrk.ORIGN_BRKR_CD--, year(pol.INCEPT__1)
 
if exists (select * from EDW_PREPROD.dbo.sysobjects where name = 'tmp_LOOKUP_CRM_ORIGBRK_BASE_ITD')
drop table EDW_PREPROD.dbo.tmp_LOOKUP_CRM_ORIGBRK_BASE_ITD

 select 
 bb.*,
 isnull(itd.minInception , 9999) as minInception,
 isnull(itd.maxInception , 0) as maxInception,
 isnull(itd.countInception , 0) as countInception, 
 isnull(itd.PremiumITD , 0) as PremiumITD
 into EDW_PREPROD.dbo.tmp_LOOKUP_CRM_ORIGBRK_BASE_ITD
from EDW_PREPROD.dbo.tmp_LOOKUP_CRM_ORIGBRK_BASE bb
 left outer join src_sf.dbo.itd_broker_orig itd on itd.ORIGN_BRKR_CD = bb.Broker_Code

-- select * from EDW_PREPROD.dbo.tmp_LOOKUP_CRM_ORIGBRK_BASE_ITD
update EDW_PREPROD.dbo.tmp_LOOKUP_CRM_ORIGBRK_BASE_ITD
set MapsTo = dupe.MapsTo
from EDW_PREPROD.dbo.tmp_LOOKUP_CRM_ORIGBRK_BASE_ITD brk
inner join EDW_PREPROD.dbo.LOOKUP_CRM_BROKER_MAPS_FINAL dupe
on dupe.brokercode = brk.broker_code collate database_default



delete from EDW_PREPROD.dbo.tmp_LOOKUP_CRM_ORIGBRK_BASE_ITD
where  mapsto in (select broker_code from EDW_PREPROD.dbo.LOOKUP_CRM_BROKER_COUNTS_AMTS_DUPES)


SET @vsPrintMessage= 'Insert orig brokers into broker base ...'
insert into EDW_PREPROD.dbo.LOOKUP_CRM_BROKER_COUNTS_AMTS
select 
MapsTo as Broker_Code,
Broker_Name,
BrokerGroup,
RegionalBrokerGroup,
'Originating Broker' as BrokerType,
sum([Policy_Number]) as [Policy Count],
sum(Premium__USD_) as [Premium (USD)],
sum(Premium__USD__PL) as [Premium (USD) PL],
sum(Premium__USD__PropEN) as [Premium (USD) EN],
sum(Premium__USD__GC) as [Premium (USD) GC],
sum(Premium__USD__Fronted_property) as [Premium (USD) FP],
sum(Premium__USD__HC) as [Premium (USD) HC],
sum(Premium__USD__Property) as [Premium (USD) PROP],
sum(Premium__USD__iBind_DO) as [Premium (USD) iBind DO],
sum(Premium__USD__iBind_EO) as [Premium (USD) iBind EO],
0 as [Claims Count],
0 as [Gross Loss & ALAE Paid (USD)],
min(minInception) as minInception,
 MAX(maxInception) as maxInception,
 max(countInception) as countInception, 
 sum(PremiumITD) as PremiumITD
from EDW_PREPROD.dbo.tmp_LOOKUP_CRM_ORIGBRK_BASE_ITD
group by mapsto,Broker_Name,
BrokerGroup,
RegionalBrokerGroup


SET @vsPrintMessage= 'CRM...broker details...'
if exists (select * from EDW_PREPROD.dbo.sysobjects where name = 'tmp_LOOKUP_CRM_BROKER_OTHER')
drop table EDW_PREPROD.dbo.tmp_LOOKUP_CRM_BROKER_OTHER


select distinct
mapsto as brkr_cd, 
EDW_PREPROD.dbo.remUnwantedChars(STG.PhoneNumber) AS broker_phone_number,
EDW_PREPROD.dbo.remUnwantedChars(STG.FaxNumber) AS Broker_Fax_Number, 
EDW_PREPROD.dbo.remUnwantedChars(STG.AddressLine1) AS Broker_Street_Address_1, 
EDW_PREPROD.dbo.remUnwantedChars(STG.AddressLine2) AS Broker_Street_Address_2, 
EDW_PREPROD.dbo.remUnwantedChars(STG.AddressLine5) AS Broker_P_O_Box, 
EDW_PREPROD.dbo.remUnwantedChars(STG.AddressLine3) AS Broker_City, 
EDW_PREPROD.dbo.remUnwantedChars(STG.DomicileState) AS Broker_State, 
EDW_PREPROD.dbo.remUnwantedChars(STG.DomicileCountryName) AS Broker_Country, 
EDW_PREPROD.dbo.remUnwantedChars(STG.NAIC) AS Broker_NAIC, 
EDW_PREPROD.dbo.remUnwantedChars(STG.TotRevenue) AS Broker_Total_Revenue, 
EDW_PREPROD.dbo.remUnwantedChars(STG.PostalCode) AS Broker_Postal_Code, 
EDW_PREPROD.dbo.remUnwantedChars(STG.DunnandBradstreetNumber) AS [D&B Number], 
EDW_PREPROD.dbo.remUnwantedChars(STG.AnnualRevenue) AS [Annual Revenue], 
EDW_PREPROD.dbo.remUnwantedChars(STG.Fortune500) AS [Fortune 500], 
convert(varchar(50),' ') AS Ticker, EDW_PREPROD.dbo.remUnwantedChars(STG.SICCode)  AS [SIC Code]
into EDW_PREPROD.dbo.tmp_LOOKUP_CRM_BROKER_OTHER
from EDW_Staging.dbo.tmp_company8_crm stg
where brokerflag = 'Y'
and companycode = mapsto


SET @vsPrintMessage= 'Final cleansed table ...'
if exists (select * from EDW_PREPROD.dbo.sysobjects where name = 'LOOKUP_CRM_Broker_CLEANSED')
drop table edw_preprod.dbo.LOOKUP_CRM_Broker_CLEANSED




select *,CONVERT(VARCHAR(200), NULL) AS DRBrokerType---added by rmotiani 08/24/2009 after commenting add column below
,CONVERT(VARCHAR(200), NULL) AS Zone
into edw_preprod.dbo.LOOKUP_CRM_Broker_CLEANSED
from EDW_PREPROD.dbo.LOOKUP_CRM_BROKER_COUNTS_AMTS base
LEFT outer join EDW_PREPROD.dbo.tmp_LOOKUP_CRM_BROKER_OTHER ot
on ot.brkr_cd = base.broker_code collate database_default

IF NOT EXISTS(select * from [EDW_PREPROD].sys.stats where name = 'missingstatbrokercd' and object_id=object_id ('[EDW_PREPROD].[dbo].[LOOKUP_CRM_Broker_CLEANSED]'))
BEGIN
	create statistics missingstatbrokercd on [EDW_PREPROD].[dbo].LOOKUP_CRM_Broker_CLEANSED (broker_code)
END

IF NOT EXISTS(select * from edw_preprod.dbo.sysindexes where  name = 'ix_usp_CRM_Broker_Cleansed' and id = object_id('[EDW_PREPROD].[dbo].[LOOKUP_CRM_Broker_CLEANSED]') )
BEGIN
	CREATE NONCLUSTERED INDEX ix_usp_CRM_Broker_Cleansed 
	ON [EDW_PREPROD].[dbo].LOOKUP_CRM_Broker_CLEANSED (broker_code)
END


if exists (select * from EDW_PREPROD.dbo.sysobjects where name = 'tmp_LOOKUP_CRM_ORIGBROKER_OTHER')
drop table EDW_PREPROD.dbo.tmp_LOOKUP_CRM_ORIGBROKER_OTHER


-- here
select distinct
mapsto as brkr_cd,
EDW_PREPROD.dbo.remUnwantedChars(STG.PhoneNumber) AS broker_phone_number,
EDW_PREPROD.dbo.remUnwantedChars(STG.FaxNumber) AS Broker_Fax_Number,
EDW_PREPROD.dbo.remUnwantedChars(STG.AddressLine1) AS Broker_Street_Address_1, 
EDW_PREPROD.dbo.remUnwantedChars(STG.AddressLine2) AS Broker_Street_Address_2, 
EDW_PREPROD.dbo.remUnwantedChars(STG.AddressLine5) AS Broker_P_O_Box, 
EDW_PREPROD.dbo.remUnwantedChars(STG.AddressLine3) AS Broker_City, 
EDW_PREPROD.dbo.remUnwantedChars(STG.DomicileState) AS Broker_State, 
EDW_PREPROD.dbo.remUnwantedChars(STG.DomicileCountryName) AS Broker_Country, 
EDW_PREPROD.dbo.remUnwantedChars(STG.NAIC) AS Broker_NAIC, 
EDW_PREPROD.dbo.remUnwantedChars(STG.TotRevenue) AS Broker_Total_Revenue, 
EDW_PREPROD.dbo.remUnwantedChars(STG.PostalCode) AS Broker_Postal_Code, 
EDW_PREPROD.dbo.remUnwantedChars(STG.DunnandBradstreetNumber) AS [D&B Number], 
EDW_PREPROD.dbo.remUnwantedChars(STG.AnnualRevenue) AS [Annual Revenue], 
EDW_PREPROD.dbo.remUnwantedChars(STG.Fortune500) AS [Fortune 500], 
convert(varchar(50),' ') AS Ticker, EDW_PREPROD.dbo.remUnwantedChars(STG.SICCode)  AS [SIC Code]
into EDW_PREPROD.dbo.tmp_LOOKUP_CRM_ORIGBROKER_OTHER
from EDW_Staging.dbo.tmp_company8_crm STG
where originalbrokerflag = 'Y'


SET @vsPrintMessage= 'Update cleansed table ...'

--select * 
update edw_preprod.dbo.LOOKUP_CRM_Broker_CLEANSED
set 
broker_phone_number	= orig.broker_phone_number, 
Broker_FAX_Number		= orig.Broker_FAX_Number, 
Broker_Street_Address_1 = orig.Broker_Street_Address_1, 
Broker_Street_Address_2 = orig.Broker_Street_Address_2, 
Broker_P_O_Box = orig.Broker_P_O_Box, 
Broker_City = orig.Broker_City, 
Broker_State = orig.Broker_State, 
Broker_Country= orig.Broker_Country, 
Broker_NAIC = orig.Broker_NAIC, 
Broker_Postal_Code = orig.Broker_Postal_Code, 
[D&B Number] = orig.[D&B Number],
[Fortune 500] = 'n/a',
Ticker = '',
[SIC Code] = '0',
Broker_Total_Revenue = '0',
[Annual Revenue] = '0'
from edw_preprod.dbo.LOOKUP_CRM_Broker_CLEANSED base
inner join 
EDW_PREPROD.dbo.tmp_LOOKUP_CRM_ORIGBROKER_OTHER orig
on broker_code = orig.brkr_cd collate database_default
where base.brokertype = 'Originating Broker'


update edw_preprod.dbo.LOOKUP_CRM_Broker_CLEANSED
set 
broker_name = grp.[Broker Legal Name],
brokergroup = isnull(grp.MasterBrokerGroup,'OTHER'),
regionalbrokergroup = isnull(grp.BrokerGroupRegion,'OTHER')
from edw_preprod.dbo.LOOKUP_CRM_Broker_CLEANSED br
inner join [EDW_Staging].[dbo].[MAP_BROKER_GROUPS] grp 
on brokercode = broker_code collate database_default
where brokergroup = 'Uncoded'
and broker_code <> '-9999'


update edw_preprod.dbo.LOOKUP_CRM_Broker_CLEANSED
set 
brokergroup = 'OTHER',
regionalbrokergroup = 'OTHER'
where brokergroup is null




SET @vsPrintMessage= 'Check broker name ...'

update edw_preprod.dbo.LOOKUP_CRM_Broker_CLEANSED
set 
broker_name = case when  crm.LegalName = 'Uncoded' then crm.CompanyName else crm.LegalName end
from edw_preprod.dbo.LOOKUP_CRM_Broker_CLEANSED br
inner join [EDW_Staging].[dbo].tmp_company8_crm crm
on crm.mapsto = br.broker_code collate database_default
where broker_name = 'Uncoded'

update edw_preprod.dbo.LOOKUP_CRM_Broker_CLEANSED
set 
zone = isnull(crm.zone,'Uncoded')
from edw_preprod.dbo.LOOKUP_CRM_Broker_CLEANSED br
inner join [EDW_Staging].[dbo].tmp_company8_crm crm
on crm.mapsto = br.broker_code collate database_default


SET @vsPrintMessage= 'delete uncodeds ...'

delete from edw_preprod.dbo.LOOKUP_CRM_Broker_CLEANSED
where broker_name = 'Uncoded' and [policy count]=0 and [claims count] = 0

SET @vsSQL=

'

update edw_preprod.dbo.LOOKUP_CRM_Broker_CLEANSED
set minInception = 0 
where minInception = 9999;

'

EXEC (@vsSQL)
-- select * from edw_preprod.dbo.LOOKUP_CRM_Broker_CLEANSED

---commented by rmotiani 08/24/2009. Added this during table creation
--ALTER TABLE edw_preprod.dbo.LOOKUP_CRM_Broker_CLEANSED ADD
--	DRBrokerType varchar(200) NULL


update edw_preprod.dbo.LOOKUP_CRM_Broker_CLEANSED
set DRBrokerType = 'Uncoded'


update edw_preprod.dbo.LOOKUP_CRM_Broker_CLEANSED
set DRBrokerType = ty.BrokerType
from edw_preprod.dbo.LOOKUP_CRM_Broker_CLEANSED brk
inner join [EDW_Staging].[dbo].MAP_CRM_Broker_Types ty
on ty.broker_code = brk.broker_code collate database_default


SET @vsPrintMessage= 'DONE ...'

SET @vsPrintMessage= 'drop temp tables...'
if exists (select * from EDW_Staging.dbo.sysobjects where name = 'tmp_company8_crm')
drop table edw_staging.dbo.tmp_company8_crm


if exists (select * from EDW_PREPROD.dbo.sysobjects where name = 'tmp_LOOKUP_CRM_BROKER_BASE')
drop table EDW_PREPROD.dbo.tmp_LOOKUP_CRM_BROKER_BASE


if exists (select * from EDW_PREPROD.dbo.sysobjects where name = 'tmp_LOOKUP_CRM_INFORCE_PREMIUM_SPLIT_BRK')
drop table EDW_PREPROD.dbo.tmp_LOOKUP_CRM_INFORCE_PREMIUM_SPLIT_BRK


if exists (select * from EDW_PREPROD.dbo.sysobjects where name = 'tmp_LOOKUP_CRM_INFORCE_PREMIUM_SPLIT_FINAL_BRK')
drop table EDW_PREPROD.dbo.tmp_LOOKUP_CRM_INFORCE_PREMIUM_SPLIT_FINAL_BRK


if exists (select * from EDW_PREPROD.dbo.sysobjects where name = 'tmp_LOOKUP_CRM_BRK_CLMS_AMT')
drop table EDW_PREPROD.dbo.tmp_LOOKUP_CRM_BRK_CLMS_AMT


if exists (select * from EDW_PREPROD.dbo.sysobjects where name = 'tmp_LOOKUP_CRM_BRK_CLMS_COUNT')
drop table EDW_PREPROD.dbo.tmp_LOOKUP_CRM_BRK_CLMS_COUNT


if exists (select * from EDW_PREPROD.dbo.sysobjects where name = 'LOOKUP_CRM_BROKER_COUNTS_AMTS_DUPES')
drop table EDW_PREPROD.dbo.LOOKUP_CRM_BROKER_COUNTS_AMTS_DUPES


if exists (select * from EDW_PREPROD.dbo.sysobjects where name = 'LOOKUP_CRM_BROKER_COUNTS_AMTS')
drop table EDW_PREPROD.dbo.LOOKUP_CRM_BROKER_COUNTS_AMTS


if exists (select * from EDW_PREPROD.dbo.sysobjects where name = 'tmp_LOOKUP_CRM_BROKER_BASE_ATTRIBS')
drop table EDW_PREPROD.dbo.tmp_LOOKUP_CRM_BROKER_BASE_ATTRIBS


if exists (select * from EDW_PREPROD.dbo.sysobjects where name = 'tmp_LOOKUP_CRM_ORIGBRK_BASE')
drop table EDW_PREPROD.dbo.tmp_LOOKUP_CRM_ORIGBRK_BASE


if exists (select * from EDW_PREPROD.dbo.sysobjects where name = 'tmp_LOOKUP_CRM_BROKER_OTHER')
drop table EDW_PREPROD.dbo.tmp_LOOKUP_CRM_BROKER_OTHER


if exists (select * from EDW_PREPROD.dbo.sysobjects where name = 'tmp_LOOKUP_CRM_ORIGBROKER_OTHER')
drop table EDW_PREPROD.dbo.tmp_LOOKUP_CRM_ORIGBROKER_OTHER


SET @vsPrintMessage= 'drop temp tables...DONE'
-- select * from edw_preprod.dbo.LOOKUP_CRM_Broker_CLEANSED brk

--SET @vsPrintMessage= 'Deltas only ...'
--drop table edw_staging.dbo.map_crm_producer_delta
--
--
--select 'DRP' + PRODID as broker_code
--into edw_staging.dbo.map_crm_producer_delta
--from SRC_DRW_DB.dbo.V_EDW_producer_delta
--
--insert into edw_staging.dbo.map_crm_producer_delta
--select distinct nanacd as broker_code
--from src_genius_db.dbo.genznnachg
--inner join edw_staging.dbo.tmp_company8_crm co
--on nanacd = mapsto and (co.brokerflag='Y' or co.transactionbrokerflag='Y' or co.originalbrokerflag='Y')
--where convert(datetime,collectiondate) >= dateadd(d,-2,getdate())

EXEC etl.audit.log_isql_etl_end  @ps_table_name = 'SSIS.usp_CRM_Brokers' 


END TRY



BEGIN CATCH
EXEC etl.dbo.usp_SSIS_Raise_Error_Message @vsPrintMessage
END CATCH

SET NOCOUNT OFF

END

