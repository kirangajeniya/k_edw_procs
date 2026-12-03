-- Database: EDW_Staging
-- Schema: SSIS
-- Procedure: usp_STG_Lookup_Tables_Build_vwMapPolicy


CREATE PROCEDURE [SSIS].[usp_STG_Lookup_Tables_Build_vwMapPolicy]
AS 
    BEGIN

/**********************************************************************************************************
* SP Name:usp_STG_Lookup_Tables_Build
* Parameters: None
*			
*  
* Purpose:	Conversion SP for d:\ETL_Staging_Scripts\LOOKUP_Tables_Build.sql
			
* Created By: rmotiani
* Created On: 07/24/2009
* Modified by: rmotiani 11/02/2010: removed all lloyds lookup tables and put them in
* seperate stored procs

*********************************************************************************************************/


        SET NOCOUNT ON

        DECLARE @vsPrintMessage NVARCHAR(2000)= ''

        BEGIN TRY

            EXEC etl.audit.log_isql_etl_start @ps_table_name = 'SSIS.usp_STG_Lookup_Tables_Build_vwMapPolicy'

            EXEC etl.audit.log_isql_etl_end @ps_table_name = 'SSIS.usp_STG_Lookup_Tables_Build_vwMapPolicy' 


        END TRY



        BEGIN CATCH
            EXEC etl.dbo.usp_SSIS_Raise_Error_Message @vsPrintMessage
        END CATCH

        SET NOCOUNT OFF

    END

