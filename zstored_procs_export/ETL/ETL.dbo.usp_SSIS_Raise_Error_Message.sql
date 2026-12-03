-- Database: ETL
-- Schema: dbo
-- Procedure: usp_SSIS_Raise_Error_Message



CREATE PROCEDURE [dbo].[usp_SSIS_Raise_Error_Message]
@vsPrintMessage NVARCHAR(2000)=NULL

AS

BEGIN


/**********************************************************************************************************
* SP Name: usp_SSIS_Raise_Error_Message

* Parameters: @vsPrintMessage VARCHAR(250)

* Purpose: Is called in the Catch block of calling proc to raise error which is captured by SSIS
*              
* SP Name: usp_SSIS_Raise_Error_Message
* Example: 
*			
* Created By: rmotiani
* Created On: 07/26/2009
* Modified by:

*********************************************************************************************************/


DECLARE
@ERROR_NUMBER  INT,
@ERROR_MESSAGE  NVARCHAR(4000),
@ERROR_SEVERITY  INT,
@ERROR_STATE  INT,
@ERROR_PROCEDURE NVARCHAR(250),
@ERROR_LINE   INT,
@vsFormattedMessage NVARCHAR(4000)
 
 
SELECT
        @ERROR_NUMBER = ERROR_NUMBER(),
        @ERROR_MESSAGE = ERROR_MESSAGE(),
        @ERROR_SEVERITY = ERROR_SEVERITY(),
        @ERROR_STATE = ERROR_STATE(),
        @ERROR_PROCEDURE = ERROR_PROCEDURE(),
        @ERROR_LINE = ERROR_LINE(),
  -- this renders the error message in command line format
        @vsFormattedMessage = 'Msg ' + CAST(ERROR_NUMBER() AS NVARCHAR(20)) + ', ' +
        'Level ' + CAST(ERROR_SEVERITY() AS NVARCHAR(20)) + ', ' +
        'State ' + CAST(ERROR_STATE() AS NVARCHAR(20)) + ', ' +
        'Procedure ' + ERROR_PROCEDURE() + ', ' +
        'Line ' + CAST(ERROR_LINE() AS NVARCHAR(20)) + ', ' +
		'ErrorMessage: ' + ERROR_MESSAGE() + 
		CASE WHEN NULLIF(LTRIM(RTRIM(@vsPrintMessage)),'') IS NULL THEN '' ELSE ', PrintMessage: ' + @vsPrintMessage END



RAISERROR(@vsFormattedMessage,@ERROR_SEVERITY,@ERROR_STATE)

END

