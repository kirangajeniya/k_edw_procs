-- Database: SRC_SF
-- Schema: SSIS
-- Procedure: usp_CRM_Assureds


CREATE PROCEDURE SSIS.usp_CRM_Assureds
AS 

	/*****************************************************************************
	**		Name:	[SSIS].[usp_CRM_Assureds]
	* Purpose:	Conversion SP for  \\awchpdw02\d$\CRM\02_CRM_ASSUREDS.sql
				* Created By: rmotiani
	* Created On: 08/24/2009
	* Modified by:
	**
	**ryan m 3/30/12 - removed all drop / creates, added indexes
	**tap 1/31/13 - performance tune
	**RMG 12/03/14 -  The Assured_Name column ends up being used by SalesForce, which apparently can't handle an empty
                      string for this field, so set Assured_Name to be CompanyName if LegalName is an empty string.
					  INC0180456, CCB 4479, AccuRev 1087..
	** tq 8/9/16	Added Lloyds assureds
	** tp 1/11/18	Update to use dragon delta view instead of cdc account table to elminate timeouts
	** tp 5/7/18	Add index to LOOKUP_CRM_Assured_CLEANSED table
	** tp 1/22/22	Remove joins to kalido tables and use _EDW tables
	******************************************************************************/

    SET NOCOUNT ON
    SET ANSI_WARNINGS OFF 
	
    DECLARE @vs_process_name VARCHAR(100) ,
        @vn_last_processed_event_id BIGINT ,
        @vn_max_event_id BIGINT ,
        @vdt_process_start_datetime DATETIME ,
        @vdt_process_end_datetime DATETIME ,
        @vn_rows_processed BIGINT ,
        @vdt_data_datetime DATETIME ,
        @vs_user_message VARCHAR(8000) ,
        @vn_error INT ,
        @vn_error_severity INT ,
        @vn_error_state INT ,
        @vs_object_name VARCHAR(50)

    SET @vn_error = 0
    SET @vs_process_name = OBJECT_SCHEMA_NAME(@@PROCID)+'.'+OBJECT_NAME(@@PROCID)
    SET @vn_rows_processed = 0
    SET @vdt_process_start_datetime = CURRENT_TIMESTAMP

    BEGIN TRY 

        BEGIN TRANSACTION 




truncate table [EDW_Staging].[dbo].[tmp_Company8_crm_asd]
truncate table EDW_PREPROD.dbo.tmp_LOOKUP_CRM_ASSURED_BASE
truncate table EDW_PREPROD.dbo.tmp_LOOKUP_CRM_INFORCE_PREMIUM_SPLIT_ASD
truncate table EDW_PREPROD.dbo.tmp_LOOKUP_CRM_INFORCE_PREMIUM_SPLIT_FINAL_ASD
truncate table EDW_PREPROD.dbo.tmp_LOOKUP_CRM_CLMS_AMT
truncate table EDW_PREPROD.dbo.tmp_LOOKUP_CRM_CLMS_COUNT
truncate table EDW_PREPROD.dbo.LOOKUP_CRM_ASSURED_COUNTS_AMTS_DUPES
truncate table src_sf.dbo.itd_assured
truncate table [EDW_PREPROD].[dbo].[LOOKUP_CRM_ASSURED_COUNTS_AMTS_DUPES_ITD]
truncate table EDW_PREPROD.dbo.LOOKUP_CRM_ASSURED_COUNTS_AMTS
truncate table EDW_PREPROD.dbo.tmp_LOOKUP_CRM_ASSURED_BASE_ATTRIBS
truncate table [EDW_PREPROD].[dbo].[tmp_LOOKUP_CRM_ASSURED_OTHER]
truncate table EDW_PREPROD.dbo.tmp_LOOKUP_CRM_ASSURED_NAIC
--truncate table [EDW_PREPROD].[dbo].[LOOKUP_CRM_Assured_CLEANSED]



IF NOT EXISTS(select * from edw_staging.dbo.sysindexes where  name = 'ix_usp_CRM_Assureds' and id = object_id('edw_staging.[dbo].[tmp_company8_crm_asd]') )
BEGIN
	CREATE NONCLUSTERED INDEX ix_usp_CRM_Assureds 
	ON edw_staging.[dbo].[tmp_company8_crm_asd] ([CompanyCode])
END


IF NOT EXISTS(select * from [EDW_PREPROD].sys.stats where name = 'missingstats' and object_id=object_id ('[EDW_PREPROD].[dbo].[tmp_LOOKUP_CRM_ASSURED_NAIC]'))
BEGIN
	create statistics missingstats on [EDW_PREPROD].[dbo].[tmp_LOOKUP_CRM_ASSURED_NAIC] (AssuredCode)
END

IF NOT EXISTS(select * from [EDW_PREPROD].sys.stats where name = 'missingstats' and object_id=object_id ('[EDW_PREPROD].[dbo].[tmp_LOOKUP_CRM_ASSURED_OTHER]'))
BEGIN
	create statistics missingstats on [EDW_PREPROD].[dbo].[tmp_LOOKUP_CRM_ASSURED_OTHER] (assrd_cd)
END

IF NOT EXISTS(select * from [EDW_PREPROD].sys.stats where name = 'missingstats' and object_id=object_id ('[EDW_PREPROD].[dbo].[LOOKUP_CRM_ASSURED_COUNTS_AMTS]'))
BEGIN
	create statistics missingstats on [EDW_PREPROD].[dbo].[LOOKUP_CRM_ASSURED_COUNTS_AMTS] (Assured_Code)
END

IF NOT EXISTS(select * from [EDW_PREPROD].sys.stats where name = 'missingstats' and object_id=object_id ('[EDW_PREPROD].[dbo].[tmp_LOOKUP_CRM_CLMS_AMT]'))
BEGIN
	create statistics missingstats on [EDW_PREPROD].[dbo].[tmp_LOOKUP_CRM_CLMS_AMT] (Assured_Code)
END


IF NOT EXISTS(select * from [EDW_PREPROD].sys.stats where name = 'missingstats' and object_id=object_id ('[EDW_PREPROD].[dbo].[tmp_LOOKUP_CRM_CLMS_COUNT]'))
BEGIN
	create statistics missingstats on [EDW_PREPROD].[dbo].[tmp_LOOKUP_CRM_CLMS_COUNT] (Assured_Code)
END

IF NOT EXISTS(select * from [EDW_PREPROD].sys.stats where name = 'missingstats' and object_id=object_id ('[EDW_PREPROD].[dbo].[tmp_LOOKUP_CRM_INFORCE_PREMIUM_SPLIT_FINAL_ASD]'))
BEGIN
	create statistics missingstats on [EDW_PREPROD].[dbo].[tmp_LOOKUP_CRM_INFORCE_PREMIUM_SPLIT_FINAL_ASD] (Assured_Code)
END

IF NOT EXISTS(select * from [EDW_PREPROD].sys.stats where name = 'missingstats' and object_id=object_id ('[EDW_PREPROD].[dbo].[tmp_LOOKUP_CRM_ASSURED_BASE]'))
BEGIN
	create statistics missingstats on [EDW_PREPROD].[dbo].[tmp_LOOKUP_CRM_ASSURED_BASE] (Assured_Code)
END

IF NOT EXISTS(select * from [SRC_SF].sys.stats where name = 'missingstats' and object_id=object_id ('[SRC_SF].[dbo].[itd_assured]'))
BEGIN
	create statistics missingstats on [SRC_SF].[dbo].[itd_assured] (AssuredCode)
END

IF NOT EXISTS(select * from [EDW_PREPROD].sys.stats where name = 'missingstats' and object_id=object_id ('[EDW_PREPROD].[dbo].[LOOKUP_CRM_ASSURED_COUNTS_AMTS_DUPES]'))
BEGIN
	create statistics missingstats on [EDW_PREPROD].[dbo].[LOOKUP_CRM_ASSURED_COUNTS_AMTS_DUPES] (Assured_Code)
END

IF NOT EXISTS(select * from [EDW_PREPROD].sys.stats where name = 'missingstats' and object_id=object_id ('[EDW_PREPROD].[dbo].[tmp_LOOKUP_CRM_CLMS_AMT]'))
BEGIN
	create statistics missingstats on [EDW_PREPROD].[dbo].[tmp_LOOKUP_CRM_CLMS_AMT] (Assured_Code)
END

IF NOT EXISTS(select * from [EDW_PREPROD].sys.stats where name = 'missingstats' and object_id=object_id ('[EDW_PREPROD].[dbo].[tmp_LOOKUP_CRM_INFORCE_PREMIUM_SPLIT_FINAL_ASD]'))
BEGIN
	create statistics missingstats on [EDW_PREPROD].[dbo].[tmp_LOOKUP_CRM_INFORCE_PREMIUM_SPLIT_FINAL_ASD] (Assured_Code)
END





INSERT INTO [EDW_Staging].[dbo].[tmp_company8_crm_asd]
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
           ,[Ticker]
           ,[START_DATE]
           ,[MapsTo])
 select [CompanyCode]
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
      ,[Ticker]
      ,[START_DATE]
	,CONVERT(VARCHAR(500),NULL) AS MapsTo
from edw_staging.dbo.tmp_company8
where assuredflag='Y' or transactionassuredflag = 'Y'

-- Dragon data
INSERT INTO [EDW_Staging].[dbo].[tmp_Company8_crm_asd]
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
CompanyCode	=	'DRA' + ACCID,
CompanyName	=	case when len(accname)>200 then left(accname,200 ) else accname end,
LegalName	=	case when len(acclegalname)>200 then left(acclegalname,200) else acclegalname end,
AddressName	=	left(acclegalname,30),
[DomicileRegion]	=	'NAMER',
[DomicileCountry]	=	'USA',
[DomicileState]		= convert(varchar(8),accstate),
[Address]	=	left(accaddress1 + ', ' + case when accaddress2 is null then '' else accaddress2 + ', ' end +  acccity  + ', ' + accstate + ' ' + acczip,42),
[PostalCode]		= isnull(acczip,'Uncoded'),
[Fortune500]		= 'Uncoded',
[NAIC]				= isnull(accnaics_code,'Uncoded'),
[MarketCapital]		= 'Uncoded',
[AnnualRevenue]		= 'Uncoded',
[DunnandBradstreetNumber]= isnull(accdandbnumber,'Uncoded'),
[PhoneNumber]		= isnull(accphone,'Uncoded'),
[FaxNumber]			= isnull(accfax,'Uncoded'),
[EMailAddress]		= isnull(accemail,'Uncoded'),
[BrokerFlag]		= 'N',
[InsurerFlag]		= 'N',
[AssuredFlag]		= 'Y',
[RSCBrokerFlag]		= 'N',
[OriginalBrokerFlag]	= 'N',
[CaptiveFlag]			= 'N',
[ReassuredFlag]			= 'N',
[SICCode]			= '',
[ParticipantFlag]	= 'N',
[DomicileRegionName]=	'NORTH AMERICA',	
[DomicileCountryName]	= 'UNITED STATES OF AMERICA',
[DomicileStateName] = convert(varchar(50),''),
[AddressLine1]	=	case when len(accaddress1)>200 then left(accaddress1,200 ) else accaddress1 end,
[AddressLine2]	= isnull(case when len(accaddress2)>200 then left(accaddress2,200 ) else accaddress2 end,'Uncoded'),
[AddressLine3]	= acccity,
[AddressLine4]	= '',
[AddressLine5]	= '',

[ClaimantFlag]		= 'N',
[CLM_AssuredFlag]	= 'N',
[CLM_LossBrokerFlag]= 'N',
[PayeeFlag]			= 'Y',
[SettlementFlag]	= 'N',
[TransactionBrokerFlag]		= 'N', 
[TransactionInsurerFlag]	= 'N',
[TransactionAssuredFlag]	= 'Y',
[SL_Licence_No]		= '0',
[SLA_Number]		= '0',
[TotRevenue]		= 0,
[ULCarrierFlag]		= 'N',
[Zone]				= '',
x=0 

--from SRC_DRW_DB.dbo.V_EDW_ACCOUNT_delta
from SRC_DRW_DB.dbo.V_EDW_ACCOUNT_FULL_WITH_CDC

-- LLoyds OB data
INSERT INTO [EDW_Staging].[dbo].[tmp_company8_crm_asd]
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
           ,[Ticker]
           ,[START_DATE]
           ,[MapsTo])

select [CompanyCode]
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
      ,CONVERT(VARCHAR(500),NULL)  AS [SL_License_No]
      ,[SLA_Number]
      ,[TotRevenue]
      ,[ULCarrierFlag]
      ,[Zone]
      ,[Ticker]
     ,CONVERT(VARCHAR(500),NULL)  as [START_DATE]
	,CONVERT(VARCHAR(500),NULL) AS MapsTo
from 
EDW_Staging.dbo.STG_CBE_Company_LLYDS
where assuredflag='Y' or transactionassuredflag = 'Y'


-- updates
update edw_staging.dbo.tmp_Company8_crm_asd
set MapsTo = CompanyCode


update edw_staging.dbo.tmp_Company8_crm_asd
set MapsTo = dupe.MapsTo
from edw_staging.dbo.tmp_Company8_crm_asd brk
inner join edw_staging.dbo.MAP_CRM_ASSURED_DUPES dupe
on dupe.assured_code = brk.companycode collate database_default


INSERT EDW_PREPROD.dbo.tmp_LOOKUP_CRM_ASSURED_BASE (Assured_Code)
select distinct [assured code] 
 from edw_preprod.dbo.lookup_assured


-- in force premium
-- rmm , slow query 3/30/12
INSERT EDW_PREPROD.dbo.tmp_LOOKUP_CRM_INFORCE_PREMIUM_SPLIT_ASD(Policy_Number, Assured_Name, Assured_Code, Product_Department_Name, Premium__USD_, Premium__USD__PL, Premium__USD__PropEN, Premium__USD__GC, Premium__USD__Fronted_Property, Premium__USD__HC, Premium__USD__Property, Premium__USD__iBind_DO, Premium__USD__iBind_EO)
select 
count_big(distinct pol.PLCY_NBR) AS Policy_Number, 
pol.ASSRD_LEGAL_NM AS Assured_Name, 
pol.ASSRD_CD AS Assured_Code, 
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

from 
EDW_PREPROD.dbo.MAP_POLICY_DIRECT pol, 
EDW_PREPROD.WHSUSR.RS_Direct_Underwriting rs ,
edw_preprod.dbo.att_plcy_edw att
LEFT JOIN AW_EDW.dbo.forcebatch AS fb ON 1 = 0
where 
pol.EXP__1 >= getdate() 
and pol.BE_ID = rs.DIRECT_MSTR_PLCY_OID
and pol.PLCY_PROD_DEPT_NAME <> 'Program Business'
and att.MSTR_PLCY_CD = pol.MSTR_PLCY_CD
and pol.policy_source not in ('STEADFAST','VAULT','FIRSTGEN','PREMIUM')
group by pol.ASSRD_LEGAL_NM, pol.ASSRD_CD, pol.PLCY_PROD_DEPT_NAME, dr_lineofbusiness



INSERT EDW_PREPROD.dbo.tmp_LOOKUP_CRM_INFORCE_PREMIUM_SPLIT_FINAL_ASD (Assured_Code, Premium_USD_PL, Premium_USD_PropEN, Premium_USD_GC, Premium_USD_Fronted_Property, Premium_USD_HC, Premium_USD_Property, Premium_USD_iBind_DO, Premium_USD_iBind_EO, Policy_Count, Premium__USD_)
SELECT     
Assured_Code, 
SUM(Premium__USD__PL) AS Premium_USD_PL, 
SUM(Premium__USD__PropEN) AS Premium_USD_PropEN, 
SUM(Premium__USD__GC) AS Premium_USD_GC, 
SUM(Premium__USD__Fronted_Property) AS Premium_USD_Fronted_Property, 
SUM(Premium__USD__HC) AS Premium_USD_HC, 
SUM(Premium__USD__Property) AS Premium_USD_Property, 
SUM(Premium__USD__iBind_DO) AS Premium_USD_iBind_DO, 
SUM(Premium__USD__iBind_EO) AS Premium_USD_iBind_EO, 
SUM(Policy_Number) AS "Policy_Count",
SUM(Premium__USD_) AS "Premium__USD_"

FROM         EDW_PREPROD.dbo.tmp_LOOKUP_CRM_INFORCE_PREMIUM_SPLIT_ASD
GROUP BY Assured_Code


-- claims amount by Assured
-- rmm , slow query 3/30/12
INSERT EDW_PREPROD.dbo.tmp_LOOKUP_CRM_CLMS_AMT (Assured_Code,Gross_Loss___ALAE_Paid__USD_)
select pol.ASSRD_CD AS Assured_Code, 
sum((rs.AUTH_CLM_PD_USD + rs.LAE_USD) * -1) AS Gross_Loss___ALAE_Paid__USD_

 from 
EDW_PREPROD.dbo.MAP_POLICY_DIRECT pol, 
EDW_PREPROD.dbo.ATT_PLCY_SECT_DET_EDW sd, 
EDW_PREPROD.dbo.ATT_COV_EDW cov, 
EDW_PREPROD.WHSUSR.RS_Direct_Underwriting rs
LEFT JOIN AW_EDW.dbo.forcebatch AS fb ON 1 = 0
where pol.INWD_OTWD_CD in ('1', '-9999') and 
pol.START_DATE <= getdate() and 
pol.END_DATE > getdate() and 
sd.START_DATE <= getdate() and 
sd.END_DATE > getdate() and 
cov.START_DATE <= getdate() and 
cov.END_DATE > getdate() and 
pol.PLCY_SECT_DET = sd.BE_ID and 
pol.COV = cov.BE_ID and 
pol.BE_ID = rs.DIRECT_MSTR_PLCY_OID and
pol.policy_source not in ('STEADFAST','VAULT','FIRSTGEN','PREMIUM')
group by pol.ASSRD_CD


-- claims count by assured
INSERT EDW_PREPROD.dbo.tmp_LOOKUP_CRM_CLMS_COUNT (claims_count,assured_code)
select 
count_big(distinct MAP_CLM.CLM_MSTR_REF) AS Claims_Count, 
pol.ASSRD_CD AS Assured_Code

 from 
EDW_PREPROD.dbo.MAP_CLM_EDW MAP_CLM, 
EDW_PREPROD.dbo.MAP_POLICY_DIRECT pol, 
EDW_PREPROD.dbo.ATT_PLCY_SECT_DET_EDW sd, 
EDW_PREPROD.dbo.ATT_COV_EDW cov
LEFT JOIN AW_EDW.dbo.forcebatch AS fb ON 1 = 0
where 
MAP_CLM.START_DATE <= getdate() and 
MAP_CLM.END_DATE > getdate() and 
MAP_CLM.CLM_MSTR_REF <> '-9999' and 
MAP_CLM.CLM_SECT <> '$NOOID' and 
pol.START_DATE <= getdate() and 
pol.END_DATE > getdate() and 
sd.START_DATE <= getdate() and 
sd.END_DATE > getdate() and 
cov.START_DATE <= getdate() and 
cov.END_DATE > getdate() and 
pol.PLCY_SECT_DET = sd.BE_ID and 
pol.COV = cov.BE_ID and 
MAP_CLM.MSTR_PLCY_PARENT = pol.BE_ID and
pol.policy_source not in ('STEADFAST','VAULT','FIRSTGEN','PREMIUM')
group by pol.ASSRD_CD




INSERT EDW_PREPROD.dbo.LOOKUP_CRM_ASSURED_COUNTS_AMTS_DUPES (
Assured_Code
, MapsTo
, [Policy Count]
, [Premium (USD)]
, [Premium (USD) PL]
, [Premium (USD) EN]
, [Premium (USD) GC]
, [Premium (USD) FP]
, [Premium (USD) HC]
, [Premium (USD) PROP]
, [Premium (USD) iBind DO]
, [Premium (USD) iBind EO]
, [Claims Count]
, [Gross Loss & ALAE Paid (USD)]
)

SELECT     
base.Assured_Code, 
base.Assured_Code as MapsTo,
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

FROM         EDW_PREPROD.dbo.tmp_LOOKUP_CRM_ASSURED_BASE base LEFT OUTER JOIN
                      EDW_PREPROD.dbo.tmp_LOOKUP_CRM_INFORCE_PREMIUM_SPLIT_FINAL_ASD pol_ct ON base.Assured_Code = pol_ct.Assured_Code LEFT OUTER JOIN
                      EDW_PREPROD.dbo.tmp_LOOKUP_CRM_CLMS_COUNT clm_ct ON base.Assured_Code = clm_ct.Assured_Code LEFT OUTER JOIN
                      EDW_PREPROD.dbo.tmp_LOOKUP_CRM_CLMS_AMT clm_amt ON base.Assured_Code = clm_amt.Assured_Code
ORDER BY base.Assured_Code

-- rmm , slow query 3/30/12
INSERT  src_sf.dbo.itd_assured(AssuredCode, minInception, maxInception, countInception, PremiumITD)
select 
pol.ASSRD_cd AS AssuredCode, 
min(year(pol.INCEPT__1)) AS minInception,
max(year(pol.INCEPT__1)) AS maxInception,
count(distinct year(pol.INCEPT__1)) AS countInception,
case when sum(rs.PREMIUMUSD) is null then 0 else sum(rs.PREMIUMUSD) end AS PremiumITD

 from EDW_PREPROD.dbo.MAP_POLICY_DIRECT pol, 
 EDW_PREPROD.WHSUSR.RS_Direct_Underwriting rs
LEFT JOIN AW_EDW.dbo.forcebatch AS fb ON 1 = 0
 where 
 pol.BE_ID = rs.DIRECT_MSTR_PLCY_OID and
 pol.policy_source not in ('STEADFAST','VAULT','FIRSTGEN','PREMIUM')
 group by pol.ASSRD_cd
 


INSERT INTO [EDW_PREPROD].[dbo].[LOOKUP_CRM_ASSURED_COUNTS_AMTS_DUPES_ITD]
           ([Assured_Code]
           ,[MapsTo]
           ,[Policy Count]
           ,[Premium (USD)]
           ,[Premium (USD) PL]
           ,[Premium (USD) EN]
           ,[Premium (USD) GC]
           ,[Premium (USD) FP]
           ,[Premium (USD) HC]
           ,[Premium (USD) PROP]
           ,[Premium (USD) iBind DO]
           ,[Premium (USD) iBind EO]
           ,[Claims Count]
           ,[Gross Loss & ALAE Paid (USD)]
           ,[minInception]
           ,[maxInception]
           ,[countInception]
           ,[PremiumITD])

 select 
[Assured_Code]
      ,[MapsTo]
      ,[Policy Count]
      ,[Premium (USD)]
      ,[Premium (USD) PL]
      ,[Premium (USD) EN]
      ,[Premium (USD) GC]
      ,[Premium (USD) FP]
      ,[Premium (USD) HC]
      ,[Premium (USD) PROP]
      ,[Premium (USD) iBind DO]
      ,[Premium (USD) iBind EO]
      ,[Claims Count]
      ,[Gross Loss & ALAE Paid (USD)]
      ,isnull(itd.minInception , 9999) as minInception
      ,isnull(itd.maxInception , 0) as maxInception
      ,isnull(itd.countInception , 0) as countInception
      ,isnull(itd.PremiumITD , 0) as PremiumITD

 from EDW_PREPROD.dbo.LOOKUP_CRM_ASSURED_COUNTS_AMTS_DUPES aa
 left outer join src_sf.dbo.itd_assured itd on itd.AssuredCode = aa.Assured_Code
 


update EDW_PREPROD.dbo.LOOKUP_CRM_ASSURED_COUNTS_AMTS_DUPES_ITD
set MapsTo = dupe.MapsTo
from EDW_PREPROD.dbo.LOOKUP_CRM_ASSURED_COUNTS_AMTS_DUPES_ITD asd
inner join edw_staging.dbo.MAP_CRM_ASSURED_DUPES dupe
on dupe.assured_code = asd.Assured_code collate database_default




INSERT INTO [EDW_PREPROD].[dbo].[LOOKUP_CRM_ASSURED_COUNTS_AMTS]
           ([Assured_Code]
           ,[Assured_Name]
           ,[Policy Count]
           ,[Premium (USD)]
           ,[Premium (USD) PL]
           ,[Premium (USD) EN]
           ,[Premium (USD) GC]
           ,[Premium (USD) FP]
           ,[Premium (USD) HC]
           ,[Premium (USD) PROP]
           ,[Premium (USD) iBind DO]
           ,[Premium (USD) iBind EO]
           ,[Claims Count]
           ,[Gross Loss & ALAE Paid (USD)]
           ,[minInception]
           ,[maxInception]
           ,[countInception]
           ,[PremiumITD])
select 
MapsTo as Assured_Code,
cast('Uncoded' as varchar(500)) as Assured_Name,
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
 MAX(maxInception) as maxInception,
 max(countInception) as countInception, 
 sum(PremiumITD) as PremiumITD

 from EDW_PREPROD.dbo.LOOKUP_CRM_ASSURED_COUNTS_AMTS_DUPES_ITD
group by MapsTo




INSERT EDW_PREPROD.dbo.tmp_LOOKUP_CRM_ASSURED_BASE_ATTRIBS (Assured_Name, Assured_Code)
select distinct
-- The Assured_Name column ends up being used by SalesForce, which apparently can't handle an empty
-- string for this field, so set Assured_Name to be CompanyName if LegalName is an empty string or
-- just a comma - which would be replaced by an empty string in the next section...
CASE WHEN LTRIM(RTRIM(pol.legalname)) = '' THEN NULLIF(pol.CompanyName, ',')
     WHEN LTRIM(RTRIM(pol.legalname)) = ',' THEN NULLIF(pol.CompanyName, ',')
     ELSE pol.legalname
END AS Assured_Name,
pol.companycode as Assured_Code
from 
edw_staging.dbo.tmp_company8_crm_asd pol



update EDW_PREPROD.dbo.LOOKUP_CRM_ASSURED_COUNTS_AMTS 
set 
Assured_Name =		case when atts.Assured_Name is null then 'Uncoded' else replace(atts.Assured_Name,',','') end
from EDW_PREPROD.dbo.LOOKUP_CRM_ASSURED_COUNTS_AMTS final -- 2985
inner join EDW_PREPROD.dbo.tmp_LOOKUP_CRM_ASSURED_BASE_ATTRIBS atts
on atts.assured_code = final.assured_code collate database_default





INSERT INTO [EDW_PREPROD].[dbo].[tmp_LOOKUP_CRM_ASSURED_OTHER]
           ([assrd_cd]
           ,[Assured_Phone_Number]
           ,[Assured_Fax_Number]
           ,[Assured_Street_Address_1]
           ,[Assured_Street_Address_2]
           ,[Assured_P_O_Box]
           ,[Assured_City]
           ,[Assured_State]
           ,[Assured_Country]
           ,[Assured_NAIC]
           ,[Assured_Total_Revenue]
           ,[Assured_Postal_Code]
           ,[D&B Number]
           ,[Annual Revenue]
           ,[Fortune 500]
           ,[Ticker]
           ,[SIC Code])
select distinct
mapsto as assrd_cd, 
EDW_PREPROD.dbo.remUnwantedChars(STG.PhoneNumber) AS Assured_Phone_Number, 
EDW_PREPROD.dbo.remUnwantedChars(STG.FaxNumber) AS Assured_Fax_Number, 
EDW_PREPROD.dbo.remUnwantedChars(STG.AddressLine1) AS Assured_Street_Address_1, 
EDW_PREPROD.dbo.remUnwantedChars(STG.AddressLine2) AS Assured_Street_Address_2, 
EDW_PREPROD.dbo.remUnwantedChars(STG.AddressLine5) AS Assured_P_O_Box, 
EDW_PREPROD.dbo.remUnwantedChars(STG.AddressLine3) AS Assured_City, 
EDW_PREPROD.dbo.remUnwantedChars(STG.DomicileState) AS Assured_State, 
                      EDW_PREPROD.dbo.remUnwantedChars(STG.DomicileCountryName) AS Assured_Country, 
EDW_PREPROD.dbo.remUnwantedChars(STG.NAIC) AS Assured_NAIC, 
                      EDW_PREPROD.dbo.remUnwantedChars(STG.TotRevenue) AS Assured_Total_Revenue, 
EDW_PREPROD.dbo.remUnwantedChars(STG.PostalCode) AS Assured_Postal_Code, 
                      EDW_PREPROD.dbo.remUnwantedChars(STG.DunnandBradstreetNumber) AS [D&B Number], 
EDW_PREPROD.dbo.remUnwantedChars(STG.AnnualRevenue) AS [Annual Revenue], 
                      EDW_PREPROD.dbo.remUnwantedChars(STG.Fortune500) AS [Fortune 500], 
convert(varchar(50),' ') AS Ticker, EDW_PREPROD.dbo.remUnwantedChars(STG.SICCode)  AS [SIC Code]


from EDW_Staging.dbo.tmp_company8_crm_asd stg
where companycode = mapsto



-- naics data

INSERT INTO EDW_PREPROD.dbo.tmp_LOOKUP_CRM_ASSURED_NAIC (AssuredCode, ASSRD_NAIC, Sector, US_Industry)
select distinct
asd.ASSRD_cd AS AssuredCode, 
asd.ASSRD_NAIC,
isnull(naic.Sector,'Uncoded') as Sector,
case when naic.US_Industry = 'N/A' then naic.Industry_Group else isnull(naic.US_Industry,'Uncoded') end as US_Industry

from EDW_PREPROD.dbo.ATT_ASSRD_EDW asd
left outer join EDW_PREPROD.dbo.NAIC_2007 naic
on naic.NAIC_Code = asd.ASSRD_NAIC
where asd.END_DATE = '12/31/9999'


if exists (select * from EDW_PREPROD.dbo.sysobjects where name = 'LOOKUP_CRM_Assured_CLEANSED')
drop table edw_preprod.dbo.LOOKUP_CRM_Assured_CLEANSED

select base.*,ot.*,naics.ASSRD_NAIC, naics.Sector, naics.us_industry 
into edw_preprod.dbo.LOOKUP_CRM_Assured_CLEANSED
from EDW_PREPROD.dbo.LOOKUP_CRM_Assured_COUNTS_AMTS base
LEFT outer join EDW_PREPROD.dbo.tmp_LOOKUP_CRM_Assured_OTHER ot
on ot.assrd_cd = base.Assured_code collate database_default
LEFT outer join EDW_PREPROD.dbo.tmp_LOOKUP_CRM_ASSURED_NAIC naics
on naics.AssuredCode = base.Assured_code

IF NOT EXISTS(select * from [EDW_PREPROD].sys.stats where name = 'missingstatassurdcd' and object_id=object_id ('[EDW_PREPROD].[dbo].[LOOKUP_CRM_Assured_CLEANSED]'))
BEGIN
	create statistics missingstatassurdcd on [EDW_PREPROD].[dbo].LOOKUP_CRM_Assured_CLEANSED (Assured_Code)
END

IF NOT EXISTS(select * from edw_preprod.dbo.sysindexes where  name = 'ix_usp_CRM_Assured_Cleansed' and id = object_id('[EDW_PREPROD].[dbo].[LOOKUP_CRM_Assured_CLEANSED]') )
BEGIN
	CREATE NONCLUSTERED INDEX ix_usp_CRM_Assured_Cleansed 
	ON [EDW_PREPROD].[dbo].[LOOKUP_CRM_Assured_CLEANSED] (Assured_Code)
END

delete from edw_preprod.dbo.LOOKUP_CRM_Assured_CLEANSED
where Assured_Code in (
select crm.Assured_Code
from edw_preprod.dbo.LOOKUP_CRM_Assured_CLEANSED crm
left outer join [EDW_Staging].[dbo].[tmp_Company8_crm_asd] tmp on crm.Assured_Code = tmp.[CompanyCode] collate database_default
where crm.Assured_Code like 'DRA%' and tmp.[CompanyCode] is null)

						
		/*Gather info for etl_controller*/
			
        SET @vn_rows_processed = ROWCOUNT_BIG()
        SET @vn_last_processed_event_id = SCOPE_IDENTITY()
        SET @vdt_process_end_datetime = CURRENT_TIMESTAMP
        SELECT  @vn_max_event_id = ISNULL(@vn_last_processed_event_id,
                                         @vn_max_event_id)
                                         
		SELECT @vdt_data_datetime = (SELECT sql_date FROM etl.dbo.DAY WHERE today = 1)    

		/*Update etl_controller:*/
                       
		EXEC etl.dbo.update_etl_controller @ps_process_name = @vs_process_name,
           @pn_rows_processed = @vn_rows_processed,
           @pdt_data_datetime = @vdt_data_datetime,
           @pdt_process_start_datetime = @vdt_process_start_datetime,
           @pdt_process_end_datetime = @vdt_process_end_datetime,
           @pn_error_number = @vn_error, @ps_comment = NULL,
           @pn_max_processed_event_id = @vn_max_event_id						
						
        COMMIT TRANSACTION 

    END TRY

    BEGIN CATCH
        
        IF @@TRANCOUNT > 0 
            BEGIN
                ROLLBACK TRANSACTION ;
            END

        SET @vdt_process_end_datetime = CURRENT_TIMESTAMP

        SET @vs_user_message = 'Error: Loading destination_table_name between '
            + CAST(@vn_last_processed_event_id + 1 AS VARCHAR) + ' and '
            + CAST(@vn_max_event_id AS VARCHAR) + '.'

		/*Update etl_controller:*/

         EXEC etl.dbo.update_etl_controller @ps_process_name = @vs_process_name,
            @pn_rows_processed = @vn_rows_processed,
            @pdt_process_start_datetime = @vdt_process_start_datetime,
            @pdt_data_datetime = @vdt_data_datetime,
            @pdt_process_end_datetime = @vdt_process_end_datetime,
            @pn_error_number = @vn_error, @ps_comment = @vs_user_message,
            @pn_max_processed_event_id = @vn_max_event_id
            
		/*Log error in error_log table */

        EXEC etl.dbo.insert_error_log @process_name = @vs_process_name,
            @object_name = @vs_object_name, @user_message = @vs_user_message,
            @status = 0, @remedy = 'Contact EDW team'

		/*Raise error to SQL Agent*/

        SET @vs_user_message = ERROR_MESSAGE() ;
        SET @vn_error_severity = ERROR_SEVERITY() ;
        SET @vn_error_state = ERROR_STATE() ;

        RAISERROR ( @vs_user_message, @vn_error_severity, @vn_error_state )

    END CATCH	

