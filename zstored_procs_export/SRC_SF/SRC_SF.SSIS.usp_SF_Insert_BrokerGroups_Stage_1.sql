-- Database: SRC_SF
-- Schema: SSIS
-- Procedure: usp_SF_Insert_BrokerGroups_Stage_1




CREATE PROCEDURE [SSIS].[usp_SF_Insert_BrokerGroups_Stage_1]



AS

BEGIN

/**********************************************************************************************************
* SP Name: usp_SF_Insert_BrokerGroups_Stage_1
* Parameters: None
*			
* Purpose: Stage the data for broker groups for Salesforce 
* Created By: tmquinn
* Created On: 08/21/2019
* Modified by:

*********************************************************************************************************/


SET NOCOUNT ON

DECLARE

@vsPrintMessage NVARCHAR(2000)=''

BEGIN TRY

EXEC etl.audit.log_isql_etl_start  @ps_table_name = 'ssis.usp_SF_Insert_BrokerGroups_Stage_1'

------------------------------------
-- 01 Populate Broker Groups
------------------------------------
-- 
truncate table src_sf.dbo.Broker_Group__c_Load

insert into [src_sf].[dbo].[Broker_Group__c_Load] (
  [Id]
      ,[Error]
      ,[Broker_designation__c]
      ,[Broker_Group_ID__c]
      ,[City__c]
      ,[Headquarter_Address__c]
      ,[In_force_Policy_Count__c]
      ,[In_force_Premium_USD__c]
      ,[Incurred_to_date_loss_ratio__c]
      ,[Name]
      ,[OwnerId]
      ,[Postal_Code__c]
      ,[Relationship_Manager__c]
      ,[State__c]
      ,[Status__c]
      ,[Website__c]
)
SELECT
distinct 
[Id] = NULL
      ,[Error] = NULL
      ,[Broker_designation__c] = null
      ,[Broker_Group_ID__c] = BGCode
      ,[City__c]=null
      ,[Headquarter_Address__c] = null
      ,[In_force_Policy_Count__c] = null
      ,[In_force_Premium_USD__c]=null
      ,[Incurred_to_date_loss_ratio__c]=null
      ,[Name] = MasterBrokerGroup
      ,[OwnerId] = '00570000000oNazAAE' -- tq
      ,[Postal_Code__c] = null
      ,[Relationship_Manager__c] = null
      ,[State__c] = null
      ,[Status__c] = null
      ,[Website__c] = null

from EDW_Staging.dbo.map_broker_groups
where BGCode is not NULL
order by 2,1


EXEC etl.audit.log_isql_etl_end  @ps_table_name = 'ssis.usp_SF_Insert_BrokerGroups_Stage_1' 


END TRY



BEGIN CATCH
EXEC etl.dbo.usp_SSIS_Raise_Error_Message @vsPrintMessage
END CATCH

SET NOCOUNT OFF

END

