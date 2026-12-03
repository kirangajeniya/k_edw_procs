-- Database: SRC_SF_WRX
-- Schema: dbo
-- Procedure: usp_SF_Replicate


CREATE PROCEDURE [dbo].[usp_SF_Replicate]



AS

BEGIN

/**********************************************************************************************************
* SP Name:usp_SF_REPLICATE
* Parameters: None
*			
*  
* Created By: Tom Quinn
* Created On: 01/13/2017
* Modified by:

*********************************************************************************************************/


SET NOCOUNT ON

DECLARE

@vsPrintMessage NVARCHAR(2000)=''

BEGIN TRY

EXEC etl.audit.log_isql_etl_start  @ps_table_name = 'dbo.usp_SF_Replicate'


SET @vsPrintMessage='Replicating Account'
EXEC SRC_SF_WRX.dbo.SF_Replicate 'SALESFORCE_WRX', 'Account'

SET @vsPrintMessage='Replicating Contact'
EXEC SRC_SF_WRX.dbo.SF_Replicate 'SALESFORCE_WRX', 'Contact'

SET @vsPrintMessage='Replicating User'
EXEC SRC_SF_WRX.dbo.SF_Replicate 'SALESFORCE_WRX', 'User'

SET @vsPrintMessage='Replicating Opportunity'
EXEC SRC_SF_WRX.dbo.SF_Replicate 'SALESFORCE_WRX', 'Opportunity'

SET @vsPrintMessage='Replicating OpportunityContactRole'
EXEC SRC_SF_WRX.dbo.SF_Replicate 'SALESFORCE_WRX', 'OpportunityContactRole'

SET @vsPrintMessage='Replicating OpportunityContactRole'
EXEC SRC_SF_WRX.dbo.SF_Replicate 'SALESFORCE_WRX', 'AccountContactRole'

SET @vsPrintMessage='Replicating Event'
EXEC SRC_SF_WRX.dbo.SF_Replicate 'SALESFORCE_WRX', 'Event'

EXEC etl.audit.log_isql_etl_end  @ps_table_name = 'dbo.usp_SF_Replicate' 


END TRY



BEGIN CATCH
EXEC etl.dbo.usp_SSIS_Raise_Error_Message @vsPrintMessage
END CATCH

SET NOCOUNT OFF

END