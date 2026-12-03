-- Database: EDW_PREPROD
-- Schema: dbo
-- Procedure: Kalido_GetErrMsg

CREATE PROCEDURE dbo.Kalido_GetErrMsg
 --***************************************************************************
 --*  Type:   User-Defined Procedure
 --*  Desc:   Returns the error message
 --*
 --*  Parameters      Description
 --*  ------------------------------------------------------------------------
 --*  @@Error_number  Input string that contains the Error Number
 --*
 --*  Return          The error message for the error number or UNKNOWN if not found
 --***************************************************************************
(
	@@Error_Number	INT,
	@@Error_Message	NVARCHAR(500) OUTPUT
)
    AS

    ----------------------------------------
    -- Configuration constants (for function kalido_getconfig)
    DECLARE @c_lang		NVARCHAR(5)
 
    SET @c_lang 		= 'LANG'
    ----------------------------------------
   
    DECLARE @l_lang_value NVARCHAR(30)

    BEGIN
        EXEC @l_lang_value = kalido_GetConfig @c_lang
    END

    BEGIN
    	select @@error_message = ISNULL(e.error_msg,'UNKNOWN') from dbo.kalido_sp_errors e where e.error_code=@@error_number and e.lang=@l_lang_value
    END

