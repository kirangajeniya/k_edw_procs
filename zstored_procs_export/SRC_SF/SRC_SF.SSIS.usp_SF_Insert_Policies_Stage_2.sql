-- Database: SRC_SF
-- Schema: SSIS
-- Procedure: usp_SF_Insert_Policies_Stage_2




CREATE PROCEDURE [SSIS].[usp_SF_Insert_Policies_Stage_2]



AS

BEGIN

/**********************************************************************************************************
* SP Name:usp_SF_INSERT_POLICIES_Stage_2
* Parameters: None
*			
*  
* Purpose:	Conversion SP for  \\awchpdw02\d$\CRM\06_SF_INSERT_POLICIES stage 2.sql
			* Created By: rmotiani
* Created On: 08/24/2009
* Modified by:

*********************************************************************************************************/


SET NOCOUNT ON

DECLARE

@vsPrintMessage NVARCHAR(2000)=''

BEGIN TRY

EXEC etl.audit.log_isql_etl_start  @ps_table_name = 'SSIS.usp_SF_Insert_Policies_Stage_2'


EXEC SRC_SF.dbo.sf_bulkops 'Upsert', 'SALESFORCE', 'Opportunity_Load','Genius_ID__c'

EXEC etl.audit.log_isql_etl_end  @ps_table_name = 'SSIS.usp_SF_Insert_Policies_Stage_2' 


END TRY



BEGIN CATCH
EXEC etl.dbo.usp_SSIS_Raise_Error_Message @vsPrintMessage
END CATCH

SET NOCOUNT OFF

END

















