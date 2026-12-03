-- Database: SRC_SF
-- Schema: SSIS
-- Procedure: usp_SF_Replicate


CREATE PROCEDURE SSIS.usp_SF_Replicate
AS

BEGIN

/**********************************************************************************************************
* SP Name:usp_SF_REPLICATE
* Parameters: None
*			
*  
* Purpose:	Conversion SP for  \\awchpdw02\d$\CRM\00_SF_REPLICATE.sql
			* Created By: rmotiani
* Created On: 08/24/2009
* Modified by:

*********************************************************************************************************/


SET NOCOUNT ON

DECLARE

@vsPrintMessage NVARCHAR(2000)=''

BEGIN TRY

EXEC etl.audit.log_isql_etl_start  @ps_table_name = 'SSIS.usp_SF_Replicate'


SET @vsPrintMessage='Replicating Account'
EXEC SRC_SF.dbo.SF_Refresh 'SALESFORCE', 'Account'

SET @vsPrintMessage='Replicating Contact'
EXEC SRC_SF.dbo.SF_Refresh 'SALESFORCE', 'Contact'

SET @vsPrintMessage='Replicating User'
EXEC SRC_SF.dbo.SF_Refresh 'SALESFORCE', 'User'

SET @vsPrintMessage='Replicating Opportunity'
EXEC SRC_SF.dbo.SF_Refresh 'SALESFORCE', 'Opportunity'

SET @vsPrintMessage='Replicating OpportunityContactRole'
EXEC SRC_SF.dbo.SF_Refresh 'SALESFORCE', 'OpportunityContactRole'

SET @vsPrintMessage='Replicating OpportunityContactRole'
EXEC SRC_SF.dbo.SF_Refresh 'SALESFORCE', 'AccountContactRole'

SET @vsPrintMessage='Replicating Event'
EXEC SRC_SF.dbo.SF_Refresh 'SALESFORCE', 'Event'

EXEC etl.audit.log_isql_etl_end  @ps_table_name = 'SSIS.usp_SF_Replicate' 


END TRY

BEGIN CATCH
EXEC etl.dbo.usp_SSIS_Raise_Error_Message @vsPrintMessage
END CATCH

SET NOCOUNT OFF

END

