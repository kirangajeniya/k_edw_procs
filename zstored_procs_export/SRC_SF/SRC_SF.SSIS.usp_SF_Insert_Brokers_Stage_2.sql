-- Database: SRC_SF
-- Schema: SSIS
-- Procedure: usp_SF_Insert_Brokers_Stage_2



CREATE PROCEDURE [SSIS].[usp_SF_Insert_Brokers_Stage_2]



AS

BEGIN

/**********************************************************************************************************
* SP Name:usp_SF_INSERT_BROKERS_Stage_2
* Parameters: None
*			
*  
* Purpose:	Conversion SP for  \\awchpdw02\d$\CRM\04_SF_INSERT_BROKERS stage 2.sql
			* Created By: rmotiani
* Created On: 08/24/2009
* Modified by:

*********************************************************************************************************/


SET NOCOUNT ON

DECLARE

@vsPrintMessage NVARCHAR(2000)=''

BEGIN TRY

EXEC etl.audit.log_isql_etl_start  @ps_table_name = 'SSIS.usp_SF_Insert_Brokers_Stage_2'

EXEC SRC_SF.dbo.sf_bulkops 'Upsert', 'SALESFORCE', 'Account_Load','Genius_ID__c'

-- select * from [SRC_SF].[dbo].[Account_Load] order by error, genius_id__C

EXEC etl.audit.log_isql_etl_end  @ps_table_name = 'SSIS.usp_SF_Insert_Brokers_Stage_2' 

END TRY



BEGIN CATCH
EXEC etl.dbo.usp_SSIS_Raise_Error_Message @vsPrintMessage
END CATCH

SET NOCOUNT OFF

END

















