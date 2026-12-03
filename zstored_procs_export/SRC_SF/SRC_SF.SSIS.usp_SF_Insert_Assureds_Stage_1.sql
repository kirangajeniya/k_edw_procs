-- Database: SRC_SF
-- Schema: SSIS
-- Procedure: usp_SF_Insert_Assureds_Stage_1



CREATE PROCEDURE SSIS.[usp_SF_Insert_Assureds_Stage_1]



AS

BEGIN

/**********************************************************************************************************
* SP Name:usp_SF_Insert_Assureds_Stage_1
* Parameters: None
*			
*  
* Purpose:	Conversion SP for  \\awchpdw02\d$\CRM\05_SF_INSERT_ASSUREDS stage 1.sql
			* Created By: rmotiani
* Created On: 08/24/2009
* Modified by:
* 05/30/2014	TQ		Added Record Type to fix dedupe logic
* 06/07/2014	TQ		Add fix for one assured POSC0025A causing invalid xml
* 06/29/2021	TQ		Add fix for default checkbox fields to be set to false
*********************************************************************************************************/


SET NOCOUNT ON

DECLARE

@vsPrintMessage NVARCHAR(2000)=''

BEGIN TRY

EXEC etl.audit.log_isql_etl_start  @ps_table_name = 'SSIS.usp_SF_Insert_Assureds_Stage_1'


TRUNCATE TABLE [SRC_SF].[dbo].[Account_Load]
drop TABLE [SRC_SF].[dbo].[Account_Load_1]

select distinct --top 1
           BillingPostalCode  = case when len(assured_postal_code) > 20 then left(assured_postal_code,20) else assured_postal_code end,
           BillingStreet  = assured_street_address_1 + char(13) +  assured_street_address_2 ,
           Genius_ID__c = assured_code + 'A',
           Genius_ID__c_old = assured_code + 'A',
           [Name] = assured_name,
           ShippingPostalCode  = case when len(assured_postal_code) > 20 then left(assured_postal_code,20) else assured_postal_code end,
           ShippingStreet = assured_street_address_1 + char(13) +  assured_street_address_2 
into [SRC_SF].[dbo].[Account_Load_1]          
from edw_preprod.dbo.LOOKUP_CRM_Assured_CLEANSED

update al
set Genius_ID__c = acc.Genius_ID__c
from [SRC_SF].[dbo].[Account_Load_1]  al
inner join SRC_SF.dbo.Account acc
on replace(acc.Name,'Inc.','Inc') = replace(al.Name,'Inc.','Inc') collate database_default
and al.BillingPostalCode = acc.BillingPostalCode  collate database_default
and al.ShippingPostalCode = acc.ShippingPostalCode  collate database_default
and acc.RecordTypeId = '012700000005EGXAA2' -- Insured Record Type

--and replace(replace(al.BillingStreet,CHAR(10),''),CHAR(13),'') = replace(replace(acc.BillingStreet,CHAR(10),''),CHAR(13),'')  collate database_default
--and replace(replace(al.ShippingStreet,CHAR(10),''),CHAR(13),'') = replace(replace(acc.ShippingStreet,CHAR(10),''),CHAR(13),'')  collate database_default


INSERT INTO [SRC_SF].[dbo].[Account_Load]
 ([Id]
           ,[Error]
           ,[Account_Status__c]
           ,[AnnualRevenue]
           ,[AW_Claims_Amount_USD__c]
           ,[AW_Claims_Count__c]
           ,[BillingCity]
           ,[BillingCountry]
           ,[BillingPostalCode]
           ,[BillingState]
           ,[BillingStreet]
           ,[broker_Designation__c]
           ,[broker_Group__c]
           ,[broker_Regional_Group__c]
           ,[broker_Specialty__c]
           ,[broker_Type__c]
           ,[Company_Type__c]
           ,[Description]
           ,[Duns__c]
           ,[Fax]
           ,[Genius_ID__c]
           ,[geocodedstatus__c]
           ,[Hidden_Geocoded__c]
           ,[HS_Import_Run__c]
           ,[In_force_Policy_Count__c]
           ,[In_force_Premium_USD__c]
           ,[In_force_Premium_USD_Energy__c]
           ,[In_force_Premium_USD_Fronted_Prop__c]
           ,[In_force_Premium_USD_GC__c]
           ,[In_force_Premium_USD_HC__c]
           ,[In_force_Premium_USD_iBind_D_O__c]
           ,[In_force_Premium_USD_iBind_E_O__c]
           ,[In_force_Premium_USD_PL__c]
           ,[In_force_Premium_USD_PROP__c]
           ,[Industry]
           ,[lat__c]
           ,[lon__c]
           ,[Market_Cap_USD__c]
           ,[Name]
           ,[NumberOfEmployees]
           ,[OwnerId]
           ,[Ownership__c]
           --,[ParentId]
           ,[Phone]
           ,[RecordTypeId]
           ,[ShippingCity]
           ,[ShippingCountry]
           ,[ShippingPostalCode]
           ,[ShippingState]
           ,[ShippingStreet]
           ,[Site]
           ,[Target_Casualty__c]
           ,[Target_Fronted_Property__c]
           ,[Target_Healthcare__c]
           ,[Target_Professional_Liability__c]
           ,[Target_Property__c]
           ,[Target_Property_Energy__c]
           ,[Type]
           ,[Website]
,Total_Premium_Since_Inception__c
,First_Year_of_Insured__c
,Recent_Year_Insured__c
,Number_of_Inception_Years__c,
[NAIC__c],
[NAIC_Sector__c],
[NAIC_US_Industry__c],
CreatedDate,
ENR__c,
X10th_Anniversary_Longest_Clients__c ,
Claims_Feed__c,
Policy_Feed__c,
Risk_Feed__c,
Broker_Details_Checked__c
           
           
           )
-- select top 1 * from edw_preprod.dbo.LOOKUP_CRM_Assured_CLEANSED
select distinct --top 1
           Id	= null,
           Error = null,
           Account_Status__c= null,
           AnnualRevenue = case when ltrim(rtrim([annual revenue])) = '' then 0 when [annual revenue] is null then 0 else convert(decimal,[annual revenue]) end,
           AW_Claims_Amount_USD__c = convert(decimal,[gross loss & alae paid (usd)]),
           AW_Claims_Count__c = convert(decimal,[claims count]),

           BillingCity = case when len(assured_city) > 40 then left(assured_city,40) else assured_city end,
           BillingCountry = case when len(assured_country) > 40 then left(assured_country,40) else assured_country end,
           BillingPostalCode  = case when len(assured_postal_code) > 20 then left(assured_postal_code,20) else assured_postal_code end,
           BillingState = case when len(assured_state) > 20 then left(assured_state,20) else assured_state end,

           BillingStreet  = assured_street_address_1 + char(13) +  assured_street_address_2 ,
           assured_Designation__c = null,
           assured_Group__c= null,
           assured_Regional_Group__c = null,
           assured_Specialty__c = null,
           assured_Type__c = null,
           Company_Type__c = null,
           Description = null,
           Duns__c = case when len([d&b number]) > 10 then left([d&b number],10) else [d&b number] end,
           Fax = assured_fax_number,
           Genius_ID__c = assured_code + 'A',
           geocodedstatus__c = null,
           Hidden_Geocoded__c = null,
           HS_Import_Run__c = null,
           In_force_Policy_Count__c = convert(decimal,[policy count]),
           In_force_Premium_USD__c = convert(decimal,[Premium (USD)]),
           In_force_Premium_USD_Energy__c = convert(decimal,[Premium (USD) EN]),
           In_force_Premium_USD_Fronted_Prop__c = convert(decimal,[Premium (USD) FP]),
           In_force_Premium_USD_GC__c = convert(decimal,[Premium (USD) GC]),
           In_force_Premium_USD_HC__c = convert(decimal,[Premium (USD) HC]),
           In_force_Premium_USD_iBind_D_O__c = convert(decimal,[Premium (USD) iBind DO]),
           In_force_Premium_USD_iBind_E_O__c = convert(decimal,[Premium (USD) iBind EO]),
           In_force_Premium_USD_PL__c = convert(decimal,[Premium (USD) PL]),
           In_force_Premium_USD_PROP__c = convert(decimal,[Premium (USD) PROP]),
           Industry = null,
           lat__c = 0.00,
           lon__c = 0.00,
           Market_Cap_USD__c = 0.00,
           [Name] = assured_name,
           NumberOfEmployees = convert(int,0),
           OwnerId = '00570000000oNazAAE', -- tq
           Ownership__c = null,
           --ParentId = null,
           Phone = assured_phone_number,
           RecordTypeId = '012700000005EGXAA2',
            ShippingCity = case when len(assured_city) > 40 then left(assured_city,40) else assured_city end,
           ShippingCountry = case when len(assured_country) > 40 then left(assured_country,40) else assured_country end,
           ShippingPostalCode  = case when len(assured_postal_code) > 20 then left(assured_postal_code,20) else assured_postal_code end,
           ShippingState = case when len(assured_state) > 20 then left(assured_state,20) else assured_state end,
           ShippingStreet = assured_street_address_1 + char(13) +  assured_street_address_2 ,
           Site = null,
           Target_Casualty__c = 'false',
           Target_Fronted_Property__c = 'false',
           Target_Healthcare__c = 'false',
           Target_Professional_Liability__c = 'false',
           Target_Property__c = 'false',
           Target_Property_Energy__c = 'false',
           [Type] = null,
           Website = null,
Total_Premium_Since_Inception__c = PremiumITD,
First_Year_of_Insured__c = minInception,
Recent_Year_Insured__c = maxInception,
Number_of_Inception_Years__c = countInception,
ASSRD_NAIC,
Sector,
US_Industry,
GETDATE(),
ENR__c = 'false',
X10th_Anniversary_Longest_Clients__c = 'false',
Claims_Feed__c = 'false',
Policy_Feed__c = 'false',
Risk_Feed__c = 'false',
Broker_Details_Checked__c = 'false'
           
from edw_preprod.dbo.LOOKUP_CRM_Assured_CLEANSED
where assured_code + 'A' in (select distinct genius_id__c from [SRC_SF].[dbo].[Account_Load_1])

-- data fixes
update SRC_SF.dbo.Account_Load
set 
BillingStreet = '',
ShippingStreet = ''
where Genius_ID__c = 'POSC0025A'


-- issues with sf and 7 assureds Gray Eastaugh: 2018-01-12
-- removing them for the short term to allow the build to progress
DELETE  SRC_SF.dbo.Account_Load WHERE Genius_ID__c IN ('____0003A','ANKA0003A','CARP0014A','CCLI0001A','CEME0006A','CITI0010A','GLAX0003A');



--delete from [SRC_SF].[dbo].[Account_Load]
--where genius_id__c not in (
--select distinct ltrim(rtrim(REPLACE(opp.insured__c,'genius_id__c:','')))  
-- from [SRC_SF].[dbo].[Opportunity_Load] opp
--where opp.Error <> ''
--)

EXEC etl.audit.log_isql_etl_end  @ps_table_name = 'SSIS.usp_SF_Insert_Assureds_Stage_1' 

END TRY



BEGIN CATCH
EXEC etl.dbo.usp_SSIS_Raise_Error_Message @vsPrintMessage
END CATCH

SET NOCOUNT OFF

END
