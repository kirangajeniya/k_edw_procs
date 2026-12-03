-- Database: SRC_SF
-- Schema: SSIS
-- Procedure: usp_SF_Insert_BrokerGroups_Stage_2




CREATE PROCEDURE [SSIS].[usp_SF_Insert_BrokerGroups_Stage_2]



AS

BEGIN

/**********************************************************************************************************
* SP Name: usp_SF_Insert_BrokerGroups_Stage_2
* Parameters: None
*			
* Purpose: Push the data for broker groups to Salesforce 
* Created By: tmquinn
* Created On: 08/21/2019
* Modified by:

*********************************************************************************************************/


SET NOCOUNT ON

DECLARE

@vsPrintMessage NVARCHAR(2000)=''

BEGIN TRY

EXEC etl.audit.log_isql_etl_start  @ps_table_name = 'ssis.usp_SF_Insert_BrokerGroups_Stage_2'

-- Upsert data from staging table
EXEC SRC_SF.dbo.sf_bulkops 'Upsert', 'SALESFORCE', 'Broker_Group__c_Load','Broker_Group_ID__c'

EXEC etl.audit.log_isql_etl_end  @ps_table_name = 'ssis.usp_SF_Insert_BrokerGroups_Stage_2' 


END TRY



BEGIN CATCH
EXEC etl.dbo.usp_SSIS_Raise_Error_Message @vsPrintMessage
END CATCH

SET NOCOUNT OFF

END

