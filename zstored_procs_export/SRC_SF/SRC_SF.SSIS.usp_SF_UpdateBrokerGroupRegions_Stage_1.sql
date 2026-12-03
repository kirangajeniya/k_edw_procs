-- Database: SRC_SF
-- Schema: SSIS
-- Procedure: usp_SF_UpdateBrokerGroupRegions_Stage_1



CREATE PROCEDURE SSIS.[usp_SF_UpdateBrokerGroupRegions_Stage_1]

AS

BEGIN

/**********************************************************************************************************
* SP Name: usp_SF_UpdateBrokerGroupRegions_Stage_1
* Parameters: None
*			
* Purpose: Stage the data for updates to broker groups and broker regions on the account records for Salesforce 
* Created By: tmquinn
* Created On: 08/21/2019
* Modified by:
* 06/29/2021	TQ		Add fix for default checkbox fields to be set to false

*********************************************************************************************************/


SET NOCOUNT ON

DECLARE

@vsPrintMessage NVARCHAR(2000)=''

BEGIN TRY

EXEC etl.audit.log_isql_etl_start  @ps_table_name = 'ssis.usp_SF_UpdateBrokerGroupRegions_Stage_1'

------------------------------------
-- 03 Replicate Broker Groups from SFDC
------------------------------------
EXEC SRC_SF.dbo.SF_Replicate 'SALESFORCE', 'Broker_Group__c'

------------------------------------
-- 06 Replicate Broker Regions from SFDC
------------------------------------
EXEC SRC_SF.dbo.SF_Replicate 'SALESFORCE', 'Broker_Region__c'


-- drop temp table to track the changes
IF OBJECT_ID('dbo.SFDC_BrokerGroupUpdates', 'U') IS NOT NULL
   DROP TABLE dbo.SFDC_BrokerGroupUpdates


-- create temp table to track changes
SELECT distinct 
      sfdc.id,
       [BrokerCode] = [Code] + 'B'
       ,[Broker Legal Name] = bbb.[Name]
      ,[NewMasterBrokerGroup] = [Broker Group_Name]
      ,[NewBrokerGroupRegion] =	CASE 
								WHEN [Broker Group_Name] = [Region_Name] 
								THEN [Broker Group_Name]
								ELSE [Broker Group_Name] + ' ' + [Region_Name]
								END
      ,[NewBGCode] = [Broker Group_Code]
      ,[NewRBGCode] = [Broker Group_Code] + [Region_Code]
      ,sfdc.Broker_Group__c OLDMasterBrokerGroup
      ,sfdc.Broker_Regional_Group__c OLDBrokerGroupRegion
      into SRC_SF.dbo.SFDC_BrokerGroupUpdates
      FROM [MDS].[mdm].[Broker] bbb
      inner join (select distinct 
                    id,
                    Genius_ID__c,
                    [Name] BrokerName,
                    Broker_Group__c,
                    Broker_Regional_Group__c 
                    from src_sf.dbo.Account aaa 
                    where 
                    Broker_Type__c = 'Broker of Record') sfdc on sfdc.Genius_ID__c = [Code] + 'B' and sfdc.Broker_Group__c <> [Broker Group_Name]
  where 1=1
  and [Broker Group_Name] is not null


-- truncate load table
TRUNCATE TABLE [SRC_SF].[dbo].[Account_Load]


-- stage data in load table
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
           -------
           ,Broker_Region_Lookup__c
           ,Broker_Group_Lookup__c
           -------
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
Broker_Production_Region__c ,
CreatedDate,
ENR__c,
X10th_Anniversary_Longest_Clients__c ,
Claims_Feed__c,
Policy_Feed__c,
Risk_Feed__c,
Broker_Details_Checked__c
           
)
select 
           sfdc.Id	,
           Error = null,
           Account_Status__c,
           AnnualRevenue ,
           AW_Claims_Amount_USD__c ,
           AW_Claims_Count__c ,
           BillingCity ,
           BillingCountry ,
           BillingPostalCode  ,
           BillingState ,
           BillingStreet  ,
           sfdc.broker_Designation__c ,
           Broker_Group__c= NewMasterBrokerGroup, 
		       Broker_Regional_Group__c = NewBrokerGroupRegion, 
           -------
           Broker_Region_Lookup__c = br.Id, -- changes here
           Broker_Group_Lookup__c = bg.id, -- changes here
           -------
           Broker_Specialty__c ,
           Broker_Type__c ,
           Company_Type__c ,
           Description ,           
           Duns__c ,
           Fax ,
           Genius_ID__c ,
           geocodedstatus__c,
           Hidden_Geocoded__c,
           HS_Import_Run__c,
           sfdc.In_force_Policy_Count__c ,
           sfdc.In_force_Premium_USD__c ,
           In_force_Premium_USD_Energy__c ,
           In_force_Premium_USD_Fronted_Prop__c ,
           In_force_Premium_USD_GC__c ,
           In_force_Premium_USD_HC__c ,
           In_force_Premium_USD_iBind_D_O__c ,
           In_force_Premium_USD_iBind_E_O__c ,
           In_force_Premium_USD_PL__c ,
           In_force_Premium_USD_PROP__c ,
           Industry ,
           lat__c ,
           lon__c ,
           Market_Cap_USD__c ,
           NAIC__c,
           sfdc.[Name] ,
           NumberOfEmployees ,
           sfdc.OwnerId , -- tq
           Ownership__c,
           --ParentId = null,
           Phone ,
           RecordTypeId ,
           ShippingCity ,
           ShippingCountry,
           ShippingPostalCode,
           ShippingState,
           ShippingStreet,
           Site,
           Target_Casualty__c,
           Target_Fronted_Property__c,
           Target_Healthcare__c,
           Target_Professional_Liability__c,
           Target_Property__c,
           Target_Property_Energy__c,
           [Type],
           Website,
           Total_Premium_Since_Inception__c,
           First_Year_of_Insured__c,
           Recent_Year_Insured__c,
           Number_of_Inception_Years__c,
           Broker_Production_Region__c,
           GETDATE(),
           ENR__c = 'false',
X10th_Anniversary_Longest_Clients__c = 'false',
Claims_Feed__c = 'false',
Policy_Feed__c = 'false',
Risk_Feed__c = 'false',
Broker_Details_Checked__c = 'false'
          
from src_sf.dbo.Account sfdc
inner join src_sf.dbo.SFDC_BrokerGroupUpdates upd on upd.Id = sfdc.id
inner join src_sf.dbo.Broker_Group__c bg on bg.Broker_Group_ID__c = upd.NewBGCode 
inner join src_sf.dbo.Broker_Region__c br on br.Broker_Region_ID__c = Broker_Production_Region__c




EXEC etl.audit.log_isql_etl_end  @ps_table_name = 'ssis.usp_SF_UpdateBrokerGroupRegions_Stage_1' 


END TRY



BEGIN CATCH
EXEC etl.dbo.usp_SSIS_Raise_Error_Message @vsPrintMessage
END CATCH

SET NOCOUNT OFF

END


