-- Database: SRC_SF
-- Schema: SSIS
-- Procedure: usp_SF_Insert_BrokerRegions_Stage_1





CREATE PROCEDURE [SSIS].[usp_SF_Insert_BrokerRegions_Stage_1]



AS

BEGIN

/**********************************************************************************************************
* SP Name:  usp_SF_Insert_BrokerRegions_Stage_1
* Parameters: None
*			
* Purpose: Stage the data for broker regions for Salesforce 
* Created By: tmquinn
* Created On: 08/21/2019
* Modified by:

*********************************************************************************************************/


SET NOCOUNT ON

DECLARE

@vsPrintMessage NVARCHAR(2000)=''

BEGIN TRY

EXEC etl.audit.log_isql_etl_start  @ps_table_name = 'ssis.usp_SF_Insert_BrokerRegions_Stage_1'

------------------------------------
-- 04 Populate Broker Regions
------------------------------------
truncate table src_sf.dbo.Broker_Region__c_Load;

insert into src_sf.dbo.Broker_Region__c_Load ([Id]      ,[Error]      ,[BD__c]      ,[Broker_Region_ID__c]      ,[In_force_Policy_Count__c]      ,[In_force_Premium_USD__c]      ,[Name]      ,[OwnerId])
SELECT distinct
[Id] = null
      ,[Error] = null
      ,[BD__c] = null
      ,[Broker_Region_ID__c] = BrokerZone
      ,[In_force_Policy_Count__c] = null
      ,[In_force_Premium_USD__c] = null
      ,[Name] = BrokerZone
      ,[OwnerId] = '00570000000oNazAAE' -- tq
from EDW_Staging.dbo.map_broker_zone
order by BrokerZone


EXEC etl.audit.log_isql_etl_end  @ps_table_name = 'ssis.usp_SF_Insert_BrokerRegions_Stage_1' 


END TRY



BEGIN CATCH
EXEC etl.dbo.usp_SSIS_Raise_Error_Message @vsPrintMessage
END CATCH

SET NOCOUNT OFF

END

