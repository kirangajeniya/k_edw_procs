-- Database: Sandbox
-- Schema: Statistical_Reporting
-- Procedure: usp_INSERT_STAT_REPORT_IMPORT_RAW_DATA_FROM_UI


CREATE   PROCEDURE [Statistical_Reporting].[usp_INSERT_STAT_REPORT_IMPORT_RAW_DATA_FROM_UI]
    @jsondata NVARCHAR(MAX),
    @createdBy VARCHAR(100)
AS
BEGIN
    SET NOCOUNT ON;

    INSERT INTO [Statistical_Reporting].[STATISTICAL_REPORT_IMPORT_RAW_DATA_FROM_UI] 
    (
        IMPORTED_DATE, 
        IMPORTED_BY_USER, 
        IMPORTED_DATA, 
        PROCESS_INDICATOR, 
        PROCESS_EXECUTED_DATE, 
        ERRORMESSAGE
    )
    VALUES 
    (
        GETUTCDATE(),   
        @createdBy,        
        @jsondata,            
        0,                  
        NULL,               
        NULL                
    );
END

