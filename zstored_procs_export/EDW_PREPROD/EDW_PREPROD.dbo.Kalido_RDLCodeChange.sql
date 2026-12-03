-- Database: EDW_PREPROD
-- Schema: dbo
-- Procedure: Kalido_RDLCodeChange

CREATE PROCEDURE dbo.Kalido_RDLCodeChange
 --***************************************************************************
 --*  Type:   User-Defined Procedure 
 --*  Desc:   RDL Code Change Tracker
 --*
 --*  Parameters      		Description
 --*  ------------------------------------------------------------------------
 --*  @@staging_table		staging table name
 --*  @@codechange_table 	codechange table name
 --*  @@stats_table		stats/error table name
 --*  
 --*  Return          		0 for success, -1 for failure
 --***************************************************************************
	@@staging_table		NVARCHAR(60),	-- staging table name
	@@codechange_table 	NVARCHAR(60), 	-- codechange table name
	@@ns_col			NVARCHAR(60),	-- naming scheme column name
	@@stats_table		NVARCHAR(60),	-- stats/error table name
	@@trace			NVARCHAR(30),	-- ON or OFF, set by calling procedure
	@@trace_table		NVARCHAR(60)     	-- trace_table, if not null will overwrite config entry

AS

-- Kalido_RDLCodeChange
--
-- 
-- ********************* CONSTANTS ********************

-- Configuration constants (for function kalido_getconfig)
DECLARE @c_lang		NVARCHAR(5)
DECLARE @c_trace		NVARCHAR(30)
DECLARE @c_tracetable	NVARCHAR(60)

SET @c_lang 		= 'LANG'
SET @c_trace		= 'TRACE'
SET @c_tracetable	= 'TRACETABLE'

-- Error constants (for function kalido_getconstant)
DECLARE @c_opencursorfail	NVARCHAR(30) 
DECLARE @c_fetchcursorfail	NVARCHAR(30) 
DECLARE @c_insertfail		NVARCHAR(30)
DECLARE @c_updatefail		NVARCHAR(30)

SET @c_opencursorfail 	= 'OPENCURSORFAIL'
SET @c_fetchcursorfail 	= 'FETCHCURSORFAIL'
SET @c_insertfail 	= 'INSERTFAIL'
SET @c_updatefail 	= 'UPDATEFAIL'

-- ****************************************************


-- Variable declarations
DECLARE @call_code 		INT
DECLARE @error_code 		INT
DECLARE @cmd 			NVARCHAR(4000)
DECLARE @parameters 		NVARCHAR(4000)

DECLARE @l_trace_value		NVARCHAR(30)
DECLARE @l_trace_table		NVARCHAR(60)
DECLARE @l_error_code 		NVARCHAR(30)
DECLARE @l_error_number 	BIGINT
DECLARE @l_sql 			NVARCHAR(500)
DECLARE @l_msg 			NVARCHAR(500)
DECLARE @l_rowsproc		BIGINT

DECLARE @l_block_id		BIGINT
DECLARE @l_return		BIGINT
DECLARE @l_cntr			BIGINT
DECLARE @l_save_be_code		NVARCHAR(10)
DECLARE @l_exit			INT
DECLARE @l_count		BIGINT
DECLARE @l_prev_count		BIGINT
DECLARE @l_updated		NVARCHAR(1)

SET @error_code = 0
SET @l_return = 0

SET @l_block_id = 0			
SET @l_cntr = 0
SET @l_save_be_code = 'xox'
SET @l_updated = 'N'
SET @l_trace_value = @@trace
SET @l_trace_table = @@trace_table


BEGIN TRAN

    IF @l_trace_value = 'ON'
    BEGIN
        SET @l_msg = N'********************'
        EXEC kalido_trace @l_trace_table, @l_msg
	EXEC kalido_trace @l_trace_table, 'START RDLCodeChange'
	SET @l_msg = N'Parameter staging_table    : '+ISNULL(@@staging_table,N'NULL')
	EXEC kalido_trace @l_trace_table, @l_msg
	SET @l_msg = N'Parameter codechange_table : '+ISNULL(@@codechange_table,N'NULL')
	EXEC kalido_trace @l_trace_table, @l_msg
	SET @l_msg = N'Parameter stats_table      : '+ISNULL(@@stats_table,N'NULL')
	EXEC kalido_trace @l_trace_table, @l_msg
    END

    -- Populate codegroup table

    SET @l_sql = 	N'INSERT INTO dbo.'+@@codechange_table+N' (old_code, new_code, be_group, effective_date) '+
		 	N'SELECT primary_id,'+@@ns_col+N',row_seq,CASE WHEN effective_date IS NULL THEN GETDATE() ELSE effective_date END '+
		 	N'FROM '+@@staging_table+N' '+
		 	N'WHERE '+@@ns_col+N' IS NOT NULL AND primary_id != '+@@ns_col

    IF @l_trace_value = 'ON'
    BEGIN
	SET @l_msg = N'Populate table '+@@codechange_table
 	EXEC kalido_trace @l_trace_table, @l_msg
    END	

    IF @l_trace_value = 'ON'
    BEGIN
	SET @l_msg = N'SQL = '+@l_sql
 	EXEC kalido_trace @l_trace_table, @l_msg
    END	

    EXEC(@l_sql)

    SET @l_rowsproc = rowcount_big()

    SELECT @error_code = @@ERROR

    IF @l_rowsproc > 0
    BEGIN
       SET @l_updated = 'Y'
    END

    IF (@error_code != 0)
    BEGIN
	ROLLBACK TRAN
      IF @l_trace_value = 'ON'
      BEGIN
	     	SET @l_msg = N'Insert into (dbo.'+@@codechange_table+N') failed, error code = '+CAST(@error_code AS NVARCHAR(30))
 	     	EXEC kalido_trace @l_trace_table, @l_msg
      END	
	EXEC @l_error_number = dbo.Kalido_GetConstant @c_insertfail
	EXEC dbo.Kalido_GetErrMsg @l_error_number, @l_msg OUTPUT
	SET  @l_error_code = cast(@error_code as nvarchar(20))
	SET  @l_msg = REPLACE(@l_msg,'#TABLE_NAME#',@@codechange_table)
	SET  @l_msg = REPLACE(@l_msg,'#ERROR#',@error_code)
	EXEC @call_code = dbo.Kalido_StatsReport @@stats_table, @l_msg, 'Y'
	SET @l_return = -1
    END
    ELSE
    BEGIN
        IF @l_trace_value = 'ON'
        BEGIN
	   SET @l_msg = 'Rows inserted = '+CAST(@l_rowsproc AS CHAR(20))
 	   EXEC kalido_trace @l_trace_table, @l_msg
	END
    END	

    IF @l_return = 0
    BEGIN
    
    	-- Update codegroup table

    	SET @l_sql = N'UPDATE c SET c.be_group = (SELECT MIN(c1.be_group) FROM dbo.'+@@codechange_table+N' c1 WHERE c1.old_code = c.old_code) '+
			 N' FROM dbo.'+@@codechange_table+N' c '+
			 N' WHERE EXISTS '+
			 N'   (SELECT 1 FROM dbo.'+@@codechange_table+N' c2 '+
			 N'    WHERE c2.old_code = c.old_code '+
			 N'    AND   c2.be_group < c.be_group)' 

    	IF @l_trace_value = 'ON'
    	BEGIN
		SET @l_msg = N'Initial update of table '+@@codechange_table
 		EXEC kalido_trace @l_trace_table, @l_msg
    	END	

    	IF @l_trace_value = 'ON'
    	BEGIN
		SET @l_msg = N'SQL = '+@l_sql
 		EXEC kalido_trace @l_trace_table, @l_msg
    	END	

    	EXEC(@l_sql)

    	SET @l_rowsproc = rowcount_big()

    	SELECT @error_code = @@ERROR

    	IF (@error_code != 0)
    	BEGIN
		ROLLBACK TRAN
      	IF @l_trace_value = 'ON'
      	BEGIN
	     		SET @l_msg = N'Initial update of (dbo.'+@@codechange_table+N') failed, error code = '+CAST(@error_code AS NVARCHAR(30))
 	     		EXEC kalido_trace @l_trace_table, @l_msg
      	END	
		EXEC @l_error_number = dbo.Kalido_GetConstant @c_updatefail
		EXEC dbo.Kalido_GetErrMsg @l_error_number, @l_msg OUTPUT
		SET  @l_error_code = cast(@error_code as nvarchar(20))
		SET  @l_msg = REPLACE(@l_msg,'#TABLE_NAME#',@@codechange_table)
		SET  @l_msg = REPLACE(@l_msg,'#ERROR#',@error_code)
		EXEC @call_code = dbo.Kalido_StatsReport @@stats_table, @l_msg, 'Y'
		SET @l_return = -1
    	END
    	ELSE
    	BEGIN
        	IF @l_trace_value = 'ON'
        	BEGIN
	   		SET @l_msg = 'Rows updated = '+CAST(@l_rowsproc AS CHAR(20))
 	   		EXEC kalido_trace @l_trace_table, @l_msg
		END
    	END	

    END

    IF @l_return = 0
    BEGIN

      SET @l_exit = 0
      SET @l_prev_count = -1

      WHILE (@error_code = 0 and @l_return = 0 and @l_exit = 0)
      BEGIN

      	-- are there any codes to resolve ?

       	IF @l_trace_value = 'ON'
       	BEGIN
	     SET @l_msg = N'Calling kalido_codechangecount for table '+@@codechange_table
 	     EXEC kalido_trace @l_trace_table, @l_msg
       	END	

	EXEC kalido_codechangecount @@codechange_table, @l_count OUTPUT, @error_code OUTPUT, @l_msg OUTPUT
	
	IF (@error_code != 0)
	BEGIN
	  SET @l_return = -1
        IF @l_trace_value = 'ON'
        BEGIN
	     SET @l_msg = N'Call to kalido_codechangecount failed, message = '+@l_msg+N' ,error code = '+CAST(@error_code AS NVARCHAR(30))
 	     EXEC kalido_trace @l_trace_table, @l_msg
        END	
	  EXEC @l_error_number = dbo.Kalido_GetConstant @c_fetchcursorfail
	  EXEC dbo.Kalido_GetErrMsg @l_error_number, @l_msg OUTPUT
	  SET  @l_error_code = cast(@error_code as nvarchar(20))
	  SET  @l_msg = REPLACE(@l_msg,'#TABLE_NAME#',@@codechange_table)
	  SET  @l_msg = REPLACE(@l_msg,'#ERROR#',@error_code)
	  EXEC @call_code = dbo.Kalido_StatsReport @@stats_table, @l_msg, 'Y'
	END
	
	IF (@l_return = 0)
	BEGIN

       	   IF @l_trace_value = 'ON'
       	   BEGIN
	     SET @l_msg = 'Count of rows returned from kalido_codechangecount = '+cast(@l_count AS CHAR(20))
 	     EXEC kalido_trace @l_trace_table, @l_msg
       	   END	

	   IF @l_count != 0
	   BEGIN

       	      IF @l_trace_value = 'ON'
       	      BEGIN
	         SET @l_msg = N'Update table '+@@codechange_table
 	         EXEC kalido_trace @l_trace_table, @l_msg
       	      END	

	      SET @l_sql = N'UPDATE c1 SET c1.be_group = c2.be_group '+
				 N'FROM '+@@codechange_table+N' c1, '+
				@@codechange_table+N' c2 '+ 
				N'WHERE c1.old_code = c2.new_code '+
		   		N'  AND c2.effective_date = '+
	  	   		N'   (SELECT MIN(c2a.effective_date) FROM '+@@codechange_table+N' c2a WHERE c2a.new_code = c1.old_code)'

       	      IF @l_trace_value = 'ON'
       	      BEGIN
	         SET @l_msg = N'SQL = '+@l_sql
 	         EXEC kalido_trace @l_trace_table, @l_msg
       	      END	

	      EXEC (@l_sql)

	      SET @l_rowsproc = rowcount_big()

	      SELECT @error_code = @@ERROR

	      IF (@error_code = 0)
	      BEGIN
       	         IF @l_trace_value = 'ON'
       	         BEGIN
	            SET @l_msg = 'Rows updated =  '+cast(@l_rowsproc AS CHAR(20))
 	            EXEC kalido_trace @l_trace_table, @l_msg
       	         END	
	      END
	      ELSE
	      BEGIN
	  	SET @l_return = -1
        	IF @l_trace_value = 'ON'
       	   	BEGIN
	     	   SET @l_msg = N'Update of table '+@@codechange_table+N' failed ,error_code = '+CAST(@error_code as NVARCHAR(30))
 	     	   EXEC kalido_trace @l_trace_table, @l_msg
       	   	END	
	  	EXEC @l_error_number = dbo.Kalido_GetConstant @c_updatefail
		EXEC dbo.Kalido_GetErrMsg @l_error_number, @l_msg OUTPUT
	  	SET  @l_error_code = cast(@error_code as nvarchar(20))
	  	SET  @l_msg = REPLACE(@l_msg,'#TABLE_NAME#',@@codechange_table)
	  	SET  @l_msg = REPLACE(@l_msg,'#ERROR#',@error_code)
	  	EXEC @call_code = dbo.Kalido_StatsReport @@stats_table, @l_msg, 'Y'
	      END

	      SET @l_updated = 'Y'

	   END

           IF @l_trace_value = 'ON'
       	   BEGIN
	      SET @l_msg = 'Compare current count of rows against previous count, '+CAST(@l_count AS NVARCHAR(20))+' , '+CAST(@l_prev_count AS NVARCHAR(20))
 	      EXEC kalido_trace @l_trace_table, @l_msg
       	   END	
	    
	   IF  @l_count = @l_prev_count
	   BEGIN
	        SET @l_exit = 1
	   END
	   ELSE
	   BEGIN
		SET @l_prev_count = @l_count
	   END

	END -- of @l_return = 0 statement
	
      END -- of While statement

    END -- of @l_return = 0


    IF (@l_return = 0)
    BEGIN

       IF @l_updated = 'Y'
  	 BEGIN
	
           	IF @l_trace_value = 'ON'
       	BEGIN
	      	SET @l_msg = N'Final insert into dbo.'+@@codechange_table
 	      	EXEC kalido_trace @l_trace_table, @l_msg
       	END
	
	   	SET @l_sql = 'INSERT INTO dbo.'+@@codechange_table+' (old_code,be_group) '+
			'SELECT c1.new_code, c1.be_group '+
			'FROM '+@@codechange_table+' c1 '+
			'WHERE NOT EXISTS (SELECT 1 FROM '+@@codechange_table+' c2 WHERE c1.new_code = c2.old_code)'

           	IF @l_trace_value = 'ON'
       	BEGIN
	      	SET @l_msg = N'SQL = '+@l_sql
 	      	EXEC kalido_trace @l_trace_table, @l_msg
       	END

	   	EXEC (@l_sql)

	   	SELECT @error_code = @@ERROR

	   	IF (@error_code != 0)
	   	BEGIN
	         SET @l_return = -1
               IF @l_trace_value = 'ON'
       	   BEGIN
	         	SET @l_msg = N'Final insert into table dbo.'+@@codechange_table+N' failed ,error_code = '+CAST(@error_code as NVARCHAR(30))
 	         	EXEC kalido_trace @l_trace_table, @l_msg
       	   END	
	         EXEC @l_error_number = dbo.Kalido_GetConstant @c_insertfail
		   EXEC dbo.Kalido_GetErrMsg @l_error_number, @l_msg OUTPUT
	         SET  @l_error_code = cast(@error_code as nvarchar(20))
	         SET  @l_msg = REPLACE(@l_msg,'#TABLE_NAME#',@@codechange_table)
	         SET  @l_msg = REPLACE(@l_msg,'#ERROR#',@error_code)
	         EXEC @call_code = dbo.Kalido_StatsReport @@stats_table, @l_msg, 'Y'
	      END
	
	END

    END

   
    IF @l_trace_value = 'ON'
    BEGIN
       SET @l_msg = N'END RDLCodechange with return code '+CAST(@l_return AS NVARCHAR(30))
       EXEC kalido_trace @l_trace_table, @l_msg
       SET @l_msg = '********************'
       EXEC kalido_trace @l_trace_table, @l_msg
    END	

    IF @l_return = 0
    BEGIN
        COMMIT TRANSACTION
    END

    RETURN @l_return

