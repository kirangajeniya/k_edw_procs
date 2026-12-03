-- Database: SRC_SF
-- Schema: SSIS
-- Procedure: usp_SF_Insert_Brokers_Stage_1



CREATE PROCEDURE SSIS.[usp_SF_Insert_Brokers_Stage_1]


AS

BEGIN

/**********************************************************************************************************
* SP Name:usp_SF_Insert_Brokers_Stage_1
* Parameters: None
*			
*  
* Purpose:	Conversion SP for  \\awchpdw02\d$\CRM\04_SF_INSERT_BROKERS stage 1.sql
			* Created By: rmotiani
* Created On: 08/24/2009
* Modified by:
* 06/29/2021	TQ		Add fix for default checkbox fields to be set to false

*********************************************************************************************************/


SET NOCOUNT ON

DECLARE

@vsPrintMessage NVARCHAR(2000)=''

BEGIN TRY

EXEC etl.audit.log_isql_etl_start  @ps_table_name = 'SSIS.usp_SF_Insert_Brokers_Stage_1'


TRUNCATE TABLE [SRC_SF].[dbo].[Account_Load]


INSERT INTO [SRC_SF].[dbo].[Account_Load]
(
			[Id]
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
           ,[Broker_Designation__c]
           ,[Broker_Group__c]
           ,[Broker_Regional_Group__c]
           ,[Broker_Specialty__c]
		   ,[Broker_Type__c]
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
           ,[NAIC__c]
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
,Number_of_Inception_Years__c	,
Broker_Production_Region__c,
CreatedDate,
ENR__c,
X10th_Anniversary_Longest_Clients__c ,
Claims_Feed__c,
Policy_Feed__c,
Risk_Feed__c,
Broker_Details_Checked__c
           
)
select
           Id	= null,
           Error = null,
           Account_Status__c= null,
           AnnualRevenue = case when ltrim(rtrim([annual revenue])) = '' then 0 when [annual revenue] is null then 0 else convert(decimal,[annual revenue]) end,
           AW_Claims_Amount_USD__c = convert(decimal,[gross loss & alae paid (usd)]),
           AW_Claims_Count__c = convert(decimal,[claims count]),
           BillingCity = case when len(broker_city) > 40 then left(broker_city,40) else broker_city end,
           BillingCountry = case when len(broker_country) > 40 then left(broker_country,40) else broker_country end,
           BillingPostalCode  = case when len(broker_postal_code) > 20 then left(broker_postal_code,20) else broker_postal_code end,
           BillingState = case when len(broker_state) > 20 then left(broker_state,20) else broker_state end,
           BillingStreet  = broker_street_address_1 + char(13) +  broker_street_address_2 ,
           broker_Designation__c = drbrokertype,
           Broker_Group__c= brokergroup,
		   Broker_Regional_Group__c = regionalbrokergroup,
           Broker_Specialty__c = null,
           Broker_Type__c = brokertype,
           Company_Type__c = null,
           Description = null,           
Duns__c = case when len([d&b number]) > 10 then left([d&b number],10) else [d&b number] end,
           Fax = broker_fax_number,
           Genius_ID__c = broker_code + 'B',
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
           NAIC__c = null,
          [Name] = broker_name,
           NumberOfEmployees = convert(int,0),
           OwnerId = '00570000000oNazAAE', -- tq
           Ownership__c = null,
           --ParentId = null,
           Phone = broker_phone_number,
           RecordTypeId = '012700000005EGSAA2',
          ShippingCity = case when len(broker_city) > 40 then left(broker_city,40) else broker_city end,
           ShippingCountry = case when len(broker_country) > 40 then left(broker_country,40) else broker_country end,
           ShippingPostalCode  = case when len(broker_postal_code) > 20 then left(broker_postal_code,20) else broker_postal_code end,
           ShippingState = case when len(broker_state) > 20 then left(broker_state,20) else broker_state end,
           ShippingStreet = broker_street_address_1 + char(13) +  broker_street_address_2 ,
           Site = null,
           Target_Casualty__c = 'false',
           Target_Fronted_Property__c = 'false',
           Target_Healthcare__c = 'false',
           Target_Professional_Liability__c = 'false',
           Target_Property__c = 'false',
           Target_Property_Energy__c = 'false',
           [Type] = null,
           Website = null,
Total_Premium_Since_Inception__c	= PremiumITD,
First_Year_of_Insured__c			=	 minInception,
Recent_Year_Insured__c				= maxInception,
Number_of_Inception_Years__c		= countInception,
Broker_Production_Region__c = zone,
GETDATE(),
ENR__c = 'false',
X10th_Anniversary_Longest_Clients__c = 'false',
Claims_Feed__c = 'false',
Policy_Feed__c = 'false',
Risk_Feed__c = 'false',
Broker_Details_Checked__c = 'false'
from edw_preprod.dbo.LOOKUP_CRM_broker_CLEANSED


delete from [SRC_SF].[dbo].[Account_Load] where genius_id__c in (select t1.genius_id__c from (
select genius_id__c,count(genius_id__c) as counter from [SRC_SF].[dbo].[Account_Load] 
group by genius_id__c having count(genius_id__c) > 1) t1 )
and broker_type__c = 'Uncoded'

EXEC etl.audit.log_isql_etl_end  @ps_table_name = 'SSIS.usp_SF_Insert_Brokers_Stage_1' 


END TRY



BEGIN CATCH
EXEC etl.dbo.usp_SSIS_Raise_Error_Message @vsPrintMessage
END CATCH

SET NOCOUNT OFF

END
