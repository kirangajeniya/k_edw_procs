-- Database: EDW_PREPROD
-- Schema: dbo
-- Procedure: kalido_codechangecount

CREATE PROCEDURE dbo.kalido_codechangecount
 --***************************************************************************
 --*  Type:   User-Defined Function
 --*  Desc:   Returns the count of unresolved code changes in the codechange table
 --*
 --*  Parameters      		Description
 --*  ------------------------------------------------------------------------
 --*  @@codechange_table  	code change table name
 --*  @@codechange_count	count of unresolved code changes (OUTPUT)
 --*  @@error_code		zero or the sql error code (OUTPUT)
 --*  @@msg			useful info regards any error that occurs
 --*
 --*  Return      		zero for success or -1 for failure
 --***************************************************************************
      @@codechange_table 	NVARCHAR(60),
      @@codechange_count	INT OUTPUT,
	@@error_code		INT OUTPUT,
	@@msg				NVARCHAR(100) OUTPUT
AS

	DECLARE @error_code	INT

	DECLARE @l_count		INT
	DECLARE @l_sql		NVARCHAR(500)
	DECLARE @parameters	NVARCHAR(500)
	DECLARE @l_msg		NVARCHAR(500)
	DECLARE @l_return 	INT

	BEGIN TRAN	-- start transaction

      SET @l_return = 0
	SET @l_count = 0

      SET @l_sql = N'SELECT @l_count = COUNT(*) FROM dbo.'+@@codechange_table+N' c1, '+
		   	@@codechange_table+N' c2 '+
		   	N'WHERE c1.old_code = c2.new_code AND c1.be_group != c2.be_group'

  	SET @parameters = N'@l_count INT OUTPUT'

	SET @@msg = N'SQL = '+@l_sql

  	EXEC sp_executesql @l_sql, @parameters, @l_count = @l_count OUTPUT

      SELECT @error_code = @@ERROR

      IF (@error_code != 0)
      BEGIN
	   SET @l_return = -1
	   ROLLBACK TRAN
      END

	IF @l_return = 0
      BEGIN
	   COMMIT TRAN
	END

	-- set up output parameters

	SET @@codechange_count = @l_count
	SET @@error_code = @error_code

	RETURN @l_return

