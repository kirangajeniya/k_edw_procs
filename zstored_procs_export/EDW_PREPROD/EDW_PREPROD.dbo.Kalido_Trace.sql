-- Database: EDW_PREPROD
-- Schema: dbo
-- Procedure: Kalido_Trace

CREATE PROCEDURE dbo.Kalido_Trace
 --***************************************************************************
 --*  Type:   User-Defined Procedure 
 --*  Desc:   Writes a row to the Kalido stored procedure trace table defined 
 --*          as an optional input parameter or if NULL from the config table
 --*
 --*  Parameters      Description
 --*  ------------------------------------------------------------------------
 --*  @@trace_table   Optional Input string that contains the Table Name
 --*  @@trace_msg     The message to be written
 --*  @@trace_commit  Should there be a commit (default Y)
 --*  
 --*  Return          0 for success
 --***************************************************************************
	@@trace_table		NVARCHAR(60) = NULL,
	@@trace_msg			NVARCHAR(500),
	@@trace_commit		NVARCHAR(1) = 'Y'
AS
-- 
-- Write error message to SP trace table (optional input param) 
--
-- Table Name 	    : Passed from calling procedure or if NULL obtained from config table

----------------------------------------
-- Configuration constants (for function kalido_getconfig)
DECLARE @c_lang			NVARCHAR(5)
DECLARE @c_trace			NVARCHAR(30)
DECLARE @c_tracetable		NVARCHAR(60)

SET @c_lang 		= 'LANG'
SET @c_trace		= 'TRACE'
SET @c_tracetable		= 'TRACETABLE'
----------------------------------------

DECLARE @l_trace_value		NVARCHAR(30)
DECLARE @l_trace_table		NVARCHAR(60)
DECLARE @l_lang_value		NVARCHAR(30)

DECLARE @l_sql			NVARCHAR(500)
DECLARE @l_trace_value_number	BIGINT
DECLARE @l_return			INT

DECLARE @cmd 			NVARCHAR(4000)
DECLARE @parameters 		NVARCHAR(4000)

    SET @l_return = 0

    EXEC @l_trace_value = kalido_GetConfig @c_trace

    IF @l_trace_value = 'ON'
    BEGIN
    
      IF @@trace_table IS NULL
      BEGIN
       	 EXEC @l_trace_table = kalido_GetConfig @c_tracetable

	 IF EXISTS (select * from dbo.sysobjects where id = object_id(N'[dbo].['+@l_trace_table+']') and OBJECTPROPERTY(id, N'IsTable') = 1)
	 BEGIN
	    SET @l_return = 0
	 END
	 ELSE
	 BEGIN
	    SET @l_trace_table = NULL
	    SET @l_return = -1
	 END
      END
      ELSE
      BEGIN
	 SET @l_trace_table = @@trace_table
      END

      IF @@trace_commit = 'Y'
      BEGIN
        BEGIN TRAN
      END

      IF @l_return = 0
      BEGIN	
        EXEC Kalido_nextVal 'TRACE_SEQ',@l_trace_value_number output

        SET @cmd = N'insert into '+@l_trace_table+N' (trace_number,trace_date,trace_text) VALUES (@l_trace_value_number,getdate(),@@trace_msg)'

        SET @parameters = N'@l_trace_value_number BIGINT, @@trace_msg NVARCHAR(500)'

        EXEC sp_executesql @cmd, @parameters, @l_trace_value_number = @l_trace_value_number, @@trace_msg = @@trace_msg
      END

      IF @@trace_commit = 'Y'
      BEGIN
    	 COMMIT TRAN
      END


    END
    
    RETURN @l_return

