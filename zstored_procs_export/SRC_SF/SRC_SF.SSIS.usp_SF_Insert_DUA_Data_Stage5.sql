-- Database: SRC_SF
-- Schema: SSIS
-- Procedure: usp_SF_Insert_DUA_Data_Stage5




CREATE PROCEDURE [SSIS].[usp_SF_Insert_DUA_Data_Stage5]
AS
    BEGIN

/**********************************************************************************************************
* SP Name:usp_SF_Insert_DUA_Data_Stage5
* Parameters: None
*			
*  
* Purpose:	Force upsert on Decs _Load table into Salesforce and replicate
			* Created By: tmquinn
* Created On: 08/20/2018
* Modified by:
* 08/20/2018	TQ		Initial version
* 

*********************************************************************************************************/


        SET NOCOUNT ON

        DECLARE @vsPrintMessage NVARCHAR(2000)= ''

        BEGIN TRY

            EXEC ETL.audit.log_isql_etl_start @ps_table_name = 'SSIS.usp_SF_Insert_DUA_Data_Stage5'

----------------- Code begins Here

-- Run Upsert on declarations
            EXEC SRC_SF.dbo.SF_BulkOps 'Upsert', 'SALESFORCE',
                'EDW_Decs__c_Load', 'EDW_Dec_Id__c';

	

-- Force replicate
            EXEC SRC_SF.dbo.SF_Replicate 'SALESFORCE', 'EDW_Decs__c';


----------------- Code ends Here
            EXEC ETL.audit.log_isql_etl_end @ps_table_name = 'SSIS.usp_SF_Insert_DUA_Data_Stage5' 

        END TRY



        BEGIN CATCH
            EXEC ETL.dbo.usp_SSIS_Raise_Error_Message @vsPrintMessage
        END CATCH

        SET NOCOUNT OFF

    END
