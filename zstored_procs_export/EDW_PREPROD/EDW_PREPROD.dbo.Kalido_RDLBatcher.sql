-- Database: EDW_PREPROD
-- Schema: dbo
-- Procedure: Kalido_RDLBatcher

-- Modified July 2009 for CR LON#30976 
--
CREATE PROCEDURE dbo.Kalido_RDLBatcher
 --***************************************************************************
 --*  Type:   User-Defined Procedure 
 --*  Desc:   Writes a row to the table defined as an input parameter
 --*
 --*  Parameters      		Description
 --*  ------------------------------------------------------------------------
 --*  @@staging_table		staging table name
 --*  @@codechange_table 	codechange table name
 --*  @@status_table		block status table name
 --*  @@assignment_table	block assignment table name
 --*  @@stats_table		stats/error table name
 --*  @@batchsize 		batch (commit) size
 --*  @@feed_id			load identifier (or null)
 --*  @@row_seq			starting row sequence (or null)
 --*  
 --*  Return          		0 for success, -1 for failure
 --***************************************************************************
	@@staging_table		NVARCHAR(60),	-- staging table name
	@@codechange_table 	NVARCHAR(60), 	-- codechange table name
	@@status_table		NVARCHAR(60),	-- block status table name
	@@assignment_table	NVARCHAR(60),	-- block assignment table name
	@@stats_table		NVARCHAR(60),	-- stats/error table name
	@@batchsize 		INT,			-- batch (commit) size
	@@feed_id			NVARCHAR(255),	-- load identifier
	@@row_seq			INT,			-- starting row sequence
	@@ns_col			NVARCHAR(60),	-- naming scheme column name
	@@row_state			NVARCHAR(500),	-- row state
	@@batch_id			NVARCHAR(100)	-- batch id	

-- Note : returns 0 for success, -1 for failure

AS

SET NOCOUNT ON

-- Kalido_RDLBatcher
-- Process the staging table as defined in the input parameters, optional join to "codechange" table, allocate block ids
-- Commit every "batchsize" rows 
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
DECLARE @c_paramfail		NVARCHAR(30)

SET @c_opencursorfail 	= 'OPENCURSORFAIL'
SET @c_fetchcursorfail 	= 'FETCHCURSORFAIL'
SET @c_insertfail 	= 'INSERTFAIL'
SET @c_updatefail 	= 'UPDATEFAIL'
SET @c_paramfail 		= 'PARAMFAIL'

-- ****************************************************


-- Variable declarations
DECLARE @call_code 		INT
DECLARE @error_code 		INT
DECLARE @cmd 			NVARCHAR(4000)
DECLARE @parameters 		NVARCHAR(4000)

DECLARE @l_batchsize		INT
DECLARE @l_first_time		NVARCHAR(1)
DECLARE @l_trace_value		NVARCHAR(30)
DECLARE @l_trace_table		NVARCHAR(60)
DECLARE @l_lang_value		NVARCHAR(30)
DECLARE @l_error_code 		NVARCHAR(30)
DECLARE @l_error_number 	BIGINT
DECLARE @l_be_code 		NVARCHAR(255)
DECLARE @l_be_group 		BIGINT
DECLARE @l_sql 			NVARCHAR(2000)
DECLARE @l_msg 			NVARCHAR(500)
DECLARE @l_status			NVARCHAR(255)
DECLARE @l_row_seq		BIGINT
DECLARE @l_high_row_seq		BIGINT
DECLARE @l_feedsql		NVARCHAR(300)
DECLARE @l_row_seqsql		NVARCHAR(100)
DECLARE @l_statuscount		BIGINT
DECLARE @l_block_id		BIGINT
DECLARE @l_return			BIGINT
DECLARE @l_cntr			BIGINT
DECLARE @l_save_be_code		NVARCHAR(10)
DECLARE @l_call_code		INT
DECLARE @l_cursor_open		NVARCHAR(1)
DECLARE @l_run_status		NVARCHAR(20)
DECLARE @l_row_state		NVARCHAR(500)
DECLARE @l_row_state_default  NVARCHAR(500)
DECLARE @l_row_state_sql	NVARCHAR(500)
DECLARE @l_batch_id		NVARCHAR(100)
DECLARE @l_batch_id_sql		NVARCHAR(100)

SET @error_code = 0
SET @l_status = 'NULL'
SET @l_return = 0
SET @l_call_code = 0
SET @l_row_state_default = ''''+'WAITING TO LOAD'+''''	-- default setting for row_state

SET @l_block_id = 0			
SET @l_cntr = 0
SET @l_save_be_code = 'xox'
SET @l_first_time = 'Y'
SET @l_cursor_open = 'N'
SET @l_high_row_seq = 0
SET @l_statuscount = 0
SET @l_run_status = NULL

BEGIN TRAN


    -- get trace config option (ON/OFF)

    EXEC @l_trace_value = kalido_GetConfig @c_trace

    -- By setting this to NULL the trace table name will be read from the config table
    --  within the kalido_trace procedure.
    -- It can be overwridden here to prevent that extra read from taking place

    SET @l_trace_table = NULL

    IF @l_trace_value = 'ON'
    BEGIN
        SET @l_msg = '********************'
        EXEC kalido_trace @l_trace_table, @l_msg
	EXEC kalido_trace @l_trace_table, 'START RDLBatcher'
	SET @l_msg = N'Parameter staging_table    : '+ISNULL(@@staging_table,N'NULL')
	EXEC kalido_trace @l_trace_table, @l_msg
	SET @l_msg = N'Parameter codechange_table : '+ISNULL(@@codechange_table,N'NULL')
	EXEC kalido_trace @l_trace_table, @l_msg
	SET @l_msg = N'Parameter status_table     : '+ISNULL(@@status_table,N'NULL')
	EXEC kalido_trace @l_trace_table, @l_msg
	SET @l_msg = N'Parameter assignment_table : '+ISNULL(@@assignment_table,N'NULL')
	EXEC kalido_trace @l_trace_table, @l_msg
	SET @l_msg = N'Parameter stats_table      : '+ISNULL(@@stats_table,N'NULL')
	EXEC kalido_trace @l_trace_table, @l_msg
	SET @l_msg = 'Parameter batchsize        : '+ISNULL(cast(@@batchsize as char(20)),N'NULL')
	EXEC kalido_trace @l_trace_table, @l_msg
	SET @l_msg = N'Parameter feed_id          : '+CASE @@feed_id WHEN N'' THEN N'EMPTY STRING' ELSE ISNULL(@@feed_id,N'NULL') END
	EXEC kalido_trace @l_trace_table, @l_msg
	SET @l_msg = 'Parameter start row_seq    : '+ISNULL(cast(@@row_seq as char(20)),'NULL')
	EXEC kalido_trace @l_trace_table, @l_msg
	SET @l_msg = N'Parameter ns_col           : '+CASE @@ns_col WHEN N'' THEN N'EMPTY STRING' ELSE ISNULL(@@ns_col,N'NULL') END
	EXEC kalido_trace @l_trace_table, @l_msg
	SET @l_msg = N'Parameter row_state        : '+CASE @@row_state WHEN N'' THEN N'EMPTY STRING' ELSE ISNULL(@@row_state,N'NULL') END
	EXEC kalido_trace @l_trace_table, @l_msg
	SET @l_msg = N'Parameter batch_id         : '+CASE @@batch_id WHEN N'' THEN N'EMPTY STRING' ELSE ISNULL(@@batch_id,N'NULL') END
	EXEC kalido_trace @l_trace_table, @l_msg
	COMMIT TRAN
	BEGIN TRAN

    END


    IF @l_trace_value = 'ON'
    BEGIN
		SET @l_msg = 'Process all parameters '
 		EXEC kalido_trace @l_trace_table, @l_msg
    END	

    -- process the parameters
    IF @@feed_id IS NULL
    OR @@feed_id = ''
    BEGIN
	 SET @l_feedsql = N' AND (s.feed IS NULL OR s.feed = '+''''+''''+')'
    END
    ELSE
    BEGIN
	 SET @l_feedsql = N' AND s.feed = N'+N''''+@@feed_id+N''''
    END

    IF @@row_seq IS NULL
    OR @@row_seq = ''
    BEGIN
	 SET @l_row_seqsql = ' '
    END
    ELSE
    BEGIN
	 SET @l_row_seqsql = ' AND s.row_seq >= '+CAST(@@row_seq AS NVARCHAR(30))
    END

    IF @@row_state IS NULL
    OR @@row_state = ''
    OR (SUBSTRING(@@row_state,1,1) = '''' AND SUBSTRING(@@row_state,2,1) = '''')
    BEGIN
	   	SET @l_row_state = NULL
    END
    ELSE
    BEGIN
		-- do not add start and end quotes here as there is a check on this later
	      SET @l_row_state = @@row_state
    END

    IF @@batch_id IS NULL
    OR @@batch_id = ''
    OR (SUBSTRING(@@batch_id,1,1) = '''' AND SUBSTRING(@@batch_id,2,1) = '''')
    BEGIN
	   	SET @l_batch_id = NULL
    END
    ELSE
    BEGIN
		IF  SUBSTRING(@@batch_id,1,1) = '''' 
		AND SUBSTRING(@@batch_id,LEN(@@batch_id),1) = '''' 
		BEGIN
		     -- the batch_id was passed in with additional quotes
	           SET @l_batch_id = @@batch_id
	      END
		ELSE
		BEGIN
		    -- add start and end quotes to the batch_id
		    SET @l_batch_id = ''''+@@batch_id+''''
		END
    END

    IF  @l_batch_id IS NULL
    BEGIN
	    SET @l_batch_id_sql = ' AND (s.batch_id IS NULL or s.batch_id = '+''''+''''+')'

    	    IF  @l_row_state IS NULL
          BEGIN
		  SET @l_row_state_sql = ' (s.row_state IS NULL or s.row_state = '+''''+''''+')'
 	    END
	    ELSE
	    BEGIN
		  -- are there any quotes in the string, if not replace any commas with quote comma and add 
	        --  the start and end quotes
		  IF charindex('''',@l_row_state) = 0
	        BEGIN
		     SET @l_row_state = ''''+replace(@l_row_state,',',''',''')+''''
		  END

	    	  SET @l_row_state_sql = N' (s.row_state IS NULL or s.row_state = N'+N''''+N''''+N' OR s.row_state IN ( N'+
					         @l_row_state+N') )'
    	    END
    END
    ELSE
    BEGIN
	    SET @l_batch_id_sql = N' AND s.batch_id = N'+@l_batch_id

    	    IF  @l_row_state IS NULL
          BEGIN
		  SET @l_row_state_sql = ' (s.row_state IS NULL or s.row_state = '+''''+''''+')'
 	    END
	    ELSE
	    BEGIN
		  -- are there any quotes in the string, if not replace any commas with quote comma and add 
	        --  the start and end quotes
		  IF charindex('''',@l_row_state) = 0
	        BEGIN
		     SET @l_row_state = ''''+replace(@l_row_state,',',''',''')+''''
		  END

	    	  SET @l_row_state_sql = N' s.row_state IN ( N'+
					         @l_row_state+N') '
    	    END

    END


    -- check out the above parameter processing with a simple select on the staging table

    SET @cmd = N'SELECT @l_statuscount = 1 FROM dbo.'+@@staging_table+N' s '+
    		   N'WHERE  '+@l_row_state_sql+@l_batch_id_sql+@l_feedsql+@l_row_seqsql+' AND 1 = 2'

    SET @parameters = N'@l_statuscount INT OUTPUT'

    IF @l_trace_value = 'ON'
    BEGIN
		SET @l_msg = 'Run simple test on staging table with all parameters'
 		EXEC kalido_trace @l_trace_table, @l_msg
	 	SET @l_msg = N'SQL = '+REPLACE(@cmd,'''','&quote')
 		EXEC kalido_trace @l_trace_table, @l_msg
    END	

    EXEC sp_executesql @cmd, @parameters, @l_statuscount = @l_statuscount OUTPUT   

    SELECT @error_code = @@ERROR

    IF (@error_code != 0)
    BEGIN
	   	ROLLBACK TRAN
    		IF @l_trace_value = 'ON'
    		BEGIN
	   		SET @l_msg = N'Check on input parameters faileds, return code = '+cast(@error_code as nvarchar(30))
 	   		EXEC kalido_trace @l_trace_table, @l_msg
    		END	
	   	EXEC @l_error_number = dbo.Kalido_GetConstant @c_paramfail
	   	EXEC dbo.Kalido_GetErrMsg @l_error_number, @l_msg OUTPUT
	  	SET  @l_error_code = cast(@error_code as nvarchar(20))
	   	SET  @l_msg = REPLACE(@l_msg,'#ERROR#',@error_code)
	   	EXEC @call_code = dbo.Kalido_StatsReport @@stats_table, @l_msg, 'Y'
	   	SET @l_return = -1
    END


    IF (@l_return = 0)
    BEGIN

      IF ISNULL(@@batchsize,0) < 1
      BEGIN
	 SET @l_batchsize = 1000
      END
      ELSE
      BEGIN
	 SET @l_batchsize = @@batchsize
      END

      IF @@codechange_table IS NOT NULL
      BEGIN

       IF @l_trace_value = 'ON'
       BEGIN
	   SET @l_msg = 'Call procedure Kalido_RDLCodeChange '
 	   EXEC kalido_trace @l_trace_table, @l_msg
       END	

       -- Call codechange sp, supply table names required
       EXEC @l_call_code = kalido_RDLCodeChange @@staging_table, @@codechange_table, @@ns_col, @@stats_table, @l_trace_value, @l_trace_table

       IF @l_call_code != 0
       BEGIN
         ROLLBACK TRAN
         SET @l_return = -1
         IF  @l_trace_value = 'ON'
         BEGIN
	      SET @l_msg = 'Procedure Kalido_RDLCodeChange failed'
 	      EXEC kalido_trace @l_trace_table, @l_msg
         END	
       END

      END

    END


    IF (@l_return = 0)
    BEGIN

       SET @cmd = N'SELECT @l_statuscount = ISNULL(count(*),0) FROM dbo.'+@@status_table+N' a '

       SET @parameters = N'@l_statuscount INT OUTPUT'

       IF @l_trace_value = 'ON'
       BEGIN
		SET @l_msg = N'Get count of rows from '+@@status_table
 		EXEC kalido_trace @l_trace_table, @l_msg
       END	

       EXEC sp_executesql @cmd, @parameters, @l_statuscount = @l_statuscount OUTPUT   

       SELECT @error_code = @@ERROR


       IF @l_trace_value = 'ON'
       BEGIN
	   SET @l_msg = N'Getting row count from ('+@@status_table+N') return code = '+cast(@error_code as nvarchar(30))
 	   EXEC kalido_trace @l_trace_table, @l_msg
       END	

       IF (@error_code != 0)
       BEGIN
	 ROLLBACK TRAN
	   EXEC @l_error_number = dbo.Kalido_GetConstant @c_fetchcursorfail
	   EXEC dbo.Kalido_GetErrMsg @l_error_number, @l_msg OUTPUT
	   SET  @l_error_code = cast(@error_code as nvarchar(20))
	   SET  @l_msg = REPLACE(@l_msg,'#TABLE_NAME#',@@status_table)
	   SET  @l_msg = REPLACE(@l_msg,'#ERROR#',@error_code)
	   EXEC @call_code = dbo.Kalido_StatsReport @@stats_table, @l_msg, 'Y'
	   SET @l_return = -1
       END

	 IF @l_statuscount > 0
	 BEGIN
       	-- get maximum block_id from status table
       	SET @cmd = N'SELECT @l_block_id = isnull(max(a.block_id),0) FROM dbo.'+@@status_table+N' a '

       	SET @parameters = N'@l_block_id BIGINT OUTPUT'

       	IF @l_trace_value = 'ON'
       	BEGIN
			SET @l_msg = N'Get current maximum block_id from '+@@status_table
 			EXEC kalido_trace @l_trace_table, @l_msg
       	END	

       	IF @l_trace_value = 'ON'
       	BEGIN
			SET @l_msg = N'SQL = '+@cmd
 			EXEC kalido_trace @l_trace_table, @l_msg
       	END	

       	EXEC sp_executesql @cmd, @parameters, @l_block_id = @l_block_id OUTPUT   

       	SELECT @error_code = @@ERROR

       	IF @l_trace_value = 'ON'
       	BEGIN
	   		SET @l_msg = N'Getting maximum block_id from ('+@@status_table+N') return code = '+cast(@error_code as nvarchar(30))
 	   		EXEC kalido_trace @l_trace_table, @l_msg
       	END	

       	IF (@error_code != 0)
       	BEGIN
	   		ROLLBACK TRAN
	   		EXEC @l_error_number = dbo.Kalido_GetConstant @c_fetchcursorfail
	   		EXEC dbo.Kalido_GetErrMsg @l_error_number, @l_msg OUTPUT
	  		SET  @l_error_code = cast(@error_code as nvarchar(20))
	   		SET  @l_msg = REPLACE(@l_msg,'#TABLE_NAME#',@@status_table)
	   		SET  @l_msg = REPLACE(@l_msg,'#ERROR#',@error_code)
	   		EXEC @call_code = dbo.Kalido_StatsReport @@stats_table, @l_msg, 'Y'
	   		SET @l_return = -1
       	END

	END

    END


    IF @l_return = 0
    BEGIN

      -- set starting block id
      SET @l_block_id = @l_block_id + 1

      IF @l_trace_value = 'ON'
      BEGIN
	SET @l_msg = 'Block id initial value = '+ cast(@l_block_id as char(20))
 	EXEC kalido_trace @l_trace_table, @l_msg
      END	

      -- if there is a codechange table then issue an outer join to it
	-- also check for empty strings ('')
      IF @@codechange_table IS NOT NULL
      BEGIN
       SET @l_sql = N'SELECT ISNULL(CAST(c.be_group AS NVARCHAR(30)),s.primary_id) be_code, c.be_group, s.row_seq FROM dbo.'+@@staging_table+N' s '+
    			  N'LEFT OUTER JOIN (SELECT DISTINCT c1.be_group,c1.old_code FROM dbo.'+@@codechange_table+N' c1) c '+
    			  N'ON c.old_code = s.primary_id collate database_default '+
    			  N'WHERE  '+@l_row_state_sql+@l_batch_id_sql+@l_feedsql+@l_row_seqsql+
			  N' ORDER BY ISNULL(CAST(c.be_group AS NVARCHAR(30)),s.primary_id) '

       IF @l_trace_value = 'ON'
       BEGIN
	-- replace quotes otherwise it will fail
	SET @l_msg = N'SQL = '+REPLACE(@l_sql,'''','&quote')
 	EXEC kalido_trace @l_trace_table, @l_msg
       END	
      END
      ELSE
      BEGIN
       SET @l_sql = N'SELECT s.primary_id be_code, NULL be_group, s.row_seq FROM dbo.'+@@staging_table+N' s '+
    			  N'WHERE  '+@l_row_state_sql+@l_batch_id_sql+@l_feedsql+@l_row_seqsql+
			  N' ORDER BY s.primary_id '
       IF @l_trace_value = 'ON'
       BEGIN
	-- replace quotes otherwise it will fail
	SET @l_msg = N'SQL = '+REPLACE(@l_sql,'''','&quote')
 	EXEC kalido_trace @l_trace_table, @l_msg
       END	
      END

      EXEC('DECLARE Staging_cur CURSOR FAST_FORWARD FOR '+@l_sql)

      OPEN Staging_cur

      SELECT @error_code = @@ERROR

      IF @l_trace_value = 'ON'
      BEGIN
	   SET @l_msg = N'Opening Staging Cursor ('+@@staging_table+N') return code = '+cast(@error_code as nvarchar(30))
 	   EXEC kalido_trace @l_trace_table, @l_msg
      END	

      IF (@error_code != 0)
      BEGIN
	ROLLBACK TRAN
	EXEC @l_error_number = dbo.Kalido_GetConstant @c_opencursorfail
	EXEC dbo.Kalido_GetErrMsg @l_error_number, @l_msg OUTPUT
	SET  @l_error_code = cast(@error_code as nvarchar(20))
	SET  @l_msg = REPLACE(@l_msg,'#TABLE_NAME#',@@staging_table)
	SET  @l_msg = REPLACE(@l_msg,'#ERROR#',@error_code)
	EXEC @call_code = dbo.Kalido_StatsReport @@stats_table, @l_msg, 'Y'
	SET @l_return = -1
      END

      IF (@l_return = 0)
      BEGIN

	  FETCH Staging_cur INTO @l_be_code, @l_be_group, @l_row_seq

        SELECT @error_code = @@ERROR

	  IF (@error_code != 0)
	  BEGIN
	    ROLLBACK TRAN
          IF @l_trace_value = 'ON'
          BEGIN
	     SET @l_msg = N'Fetch from Staging Cursor failed, error code = '+cast(@error_code as nvarchar(30))
 	     EXEC kalido_trace @l_trace_table, @l_msg
          END	
	    EXEC @l_error_number = dbo.Kalido_GetConstant @c_fetchcursorfail
	    EXEC dbo.Kalido_GetErrMsg @l_error_number, @l_msg OUTPUT
	    SET  @l_error_code = cast(@error_code as nvarchar(20))
	    SET  @l_msg = REPLACE(@l_msg,'#TABLE_NAME#',@@staging_table)
	    SET  @l_msg = REPLACE(@l_msg,'#ERROR#',@error_code)
	    EXEC @call_code = dbo.Kalido_StatsReport @@stats_table, @l_msg, 'Y'
	    SET @l_return = -1
	  END
      END

      IF @l_trace_value = 'ON'
      BEGIN
	 SET @l_msg = N'Begin loop thru staging cursor ('+@@staging_table+')'
 	 EXEC kalido_trace @l_trace_table, @l_msg
      END	

      -- loop thru staging table

      WHILE (@@FETCH_STATUS <> -1 and @error_code = 0 and @l_return = 0)
      BEGIN

	IF @l_first_time = 'Y'
	BEGIN
	   SET @l_save_be_code = @l_be_code
	   SET @l_first_time = 'N'
        END

	IF @l_row_seq > @l_high_row_seq
      BEGIN
	   SET @l_high_row_seq = @l_row_seq		-- set the highest row sequence processed
	END

	SET @l_cntr = @l_cntr +1

	-- rows for the same be code should be in the same batch so only check the batchsize if the code has changed
      	--

	IF @l_be_code != @l_save_be_code		-- is the BE Code different from the previous one, if not batch check is skipped
      	  BEGIN

	   IF  @l_cntr >= @l_batchsize			-- have we reached or exceeded the batchsize

	   BEGIN		

            IF @l_trace_value = 'ON'
            BEGIN
	       SET @l_msg = N'Counter exceeded, Staging Cursor counter = '+cast(@l_cntr as nvarchar(30))
 	       EXEC kalido_trace @l_trace_table, @l_msg
            END	

            IF @l_trace_value = 'ON'
            BEGIN
	       SET @l_msg = N'BE Code = '+@l_be_code+N' , Saved BE Code = '+@l_save_be_code
 	       EXEC kalido_trace @l_trace_table, @l_msg
            END	

	    	IF @l_trace_value = 'ON'
       	BEGIN
	       	SET @l_msg = N'Insert into dbo.'+@@status_table
 	       	EXEC kalido_trace @l_trace_table, @l_msg
       	END	

		IF @l_statuscount = 0
		BEGIN

		   SET @l_statuscount = 1

	    	   SET @cmd = N'INSERT INTO dbo.'+@@status_table+N' (block_id,status) VALUES (@l_block_id,@l_status)'
	    
       	   IF @l_trace_value = 'ON'
        	   BEGIN
	            SET @l_msg = N'SQL = '+@cmd + ', Block_id = '+cast(@l_block_id as nvarchar(30))+N', Status = '+ISNULL(@l_status,'NULL')
 	            EXEC kalido_trace @l_trace_table, @l_msg
       	   END	

  	         SET @parameters = N'@l_block_id BIGINT, @l_status NVARCHAR(255)'

  	         EXEC sp_executesql @cmd, @parameters, @l_block_id = @l_block_id, @l_status = @l_status

    	         SELECT @error_code = @@ERROR

       	   IF @l_trace_value = 'ON'
       	   BEGIN
	            SET @l_msg = N'Insert into dbo.'+@@status_table+N' return code = '+cast(@error_code as nvarchar(30))
 	            EXEC kalido_trace @l_trace_table, @l_msg
       	   END	

		END
		ELSE
		BEGIN

       	   IF @l_trace_value = 'ON'
       	   BEGIN
	       	SET @l_msg = N'Set status table block_id last processed :'+CAST(@l_block_id AS NVARCHAR(30))
 	       	EXEC kalido_trace @l_trace_table, @l_msg
       	    END	

	    	   SET @cmd = N'UPDATE '+@@status_table+N' SET block_id = @l_block_id'

       	   IF @l_trace_value = 'ON'
       	   BEGIN
	       	SET @l_msg = N'SQL = '+@cmd 
 	       	EXEC kalido_trace @l_trace_table, @l_msg
       	   END	

  	         SET @parameters = N'@l_block_id BIGINT'

  	    	   EXEC sp_executesql @cmd, @parameters, @l_block_id = @l_block_id

    	         SELECT @error_code = @@ERROR

       	   IF @l_trace_value = 'ON'
       	   BEGIN
	            SET @l_msg = 'Block_id update of dbo.'+@@status_table+' return code = '+cast(@error_code as nvarchar(30))
 	            EXEC kalido_trace @l_trace_table, @l_msg
       	   END	
		END
		  
	      IF (@error_code = 0)
	      BEGIN
	           	COMMIT TRAN
	           	BEGIN TRAN

		  	-- reset the counter (has to be 1 as we have read a row from staging table)
	        	SET @l_cntr = 1

	        	SET @l_block_id = @l_block_id + 1

	        	SET @l_save_be_code = @l_be_code	-- store current BE Code for comparison against the next one

       	  	IF @l_trace_value = 'ON'
       	  	BEGIN
	           	   SET @l_msg = 'Reset counter to 1'
 	               EXEC kalido_trace @l_trace_table, @l_msg
       	  	END	

       	   	IF @l_trace_value = 'ON'
       	  	BEGIN
	              SET @l_msg = N'New block_id = '+CAST(@l_block_id AS NVARCHAR(30))
 	              EXEC kalido_trace @l_trace_table, @l_msg
       	  	END	

	    END
	    ELSE
	    BEGIN
		ROLLBACK TRAN
		EXEC @l_error_number = dbo.Kalido_GetConstant @c_insertfail
		EXEC dbo.Kalido_GetErrMsg @l_error_number, @l_msg OUTPUT
		SET  @l_error_code = cast(@error_code as nvarchar(20))
		SET  @l_msg = REPLACE(@l_msg,'#TABLE_NAME#',@@status_table)
		SET  @l_msg = REPLACE(@l_msg,'#ERROR#',@error_code)
		EXEC @call_code = dbo.Kalido_StatsReport @@stats_table, @l_msg, 'Y'
		SET @l_return = -1
	    END

	  END -- IF  @l_cntr > @l_batchsize

       	  -- code has changed so store new one

          SET @l_save_be_code = @l_be_code

	END


	-- insert row into the assignment table with the generated block id and the staging table row_seq 

	SET @cmd = N'INSERT INTO dbo.'+@@assignment_table+N' (row_seq,block_id,be_group) VALUES (@l_row_seq,@l_block_id,@l_be_group)'
	    
  	SET @parameters = N'@l_row_seq BIGINT, @l_block_id BIGINT, @l_be_group BIGINT'

  	EXEC sp_executesql @cmd, @parameters, @l_row_seq = @l_row_seq, @l_block_id = @l_block_id, @l_be_group = @l_be_group

    	SELECT @error_code = @@ERROR
	IF (@error_code = 0)
	BEGIN

	   FETCH NEXT FROM Staging_cur INTO @l_be_code, @l_be_group, @l_row_seq

    	   SELECT @error_code = @@ERROR
	   IF (@error_code != 0)
	   BEGIN
		ROLLBACK TRAN
       	IF @l_trace_value = 'ON'
       	BEGIN
	           SET @l_msg = 'Fetch from  '+@@staging_table+' failed, error code = '+CAST(@error_code AS NVARCHAR(30))
 	           EXEC kalido_trace @l_trace_table, @l_msg
       	END	
		EXEC @l_error_number = dbo.Kalido_GetConstant @c_fetchcursorfail
		EXEC dbo.Kalido_GetErrMsg @l_error_number, @l_msg OUTPUT
		SET  @l_error_code = cast(@error_code as nvarchar(20))
		SET  @l_msg = REPLACE(@l_msg,'#TABLE_NAME#',@@staging_table)
		SET  @l_msg = REPLACE(@l_msg,'#ERROR#',@error_code)
		EXEC @call_code = dbo.Kalido_StatsReport @@stats_table, @l_msg, 'Y'
		SET @l_return = -1
	   END
	END
	ELSE
	BEGIN
	  ROLLBACK TRAN
       	  IF @l_trace_value = 'ON'
       	  BEGIN
	     SET @l_msg = N'Insert into dbo.'+@@assignment_table+N' failed, for Block_id = '+cast(@l_block_id as nvarchar(30))+', Row_Seq = '+cast(@l_row_seq as char(30))+', BE Group = '+ISNULL(cast(@l_be_group AS NVARCHAR(30)),'NULL')+', error code = '+CAST(@error_code AS NVARCHAR(30))
 	     EXEC kalido_trace @l_trace_table, @l_msg
       	  END	
	  EXEC @l_error_number = dbo.Kalido_GetConstant @c_insertfail
	  EXEC dbo.Kalido_GetErrMsg @l_error_number, @l_msg OUTPUT
	  SET  @l_error_code = cast(@error_code as nvarchar(20))
	  SET  @l_msg = REPLACE(@l_msg,'#TABLE_NAME#',@@assignment_table)
	  SET  @l_msg = REPLACE(@l_msg,'#ERROR#',@error_code)
	  EXEC @call_code = dbo.Kalido_StatsReport @@stats_table, @l_msg, 'Y'
	  SET @l_return = -1
	END

      END

      -- completed main loop, if the counter exceeds zero and rows processed = 0 then we need to write a row to the status table and commit the work

      IF @l_trace_value = 'ON'
      BEGIN
	 SET @l_msg = N'End of loop thru staging cursor ('+@@staging_table+N')'
 	 EXEC kalido_trace @l_trace_table, @l_msg
      END	


	IF @l_return = 0
	BEGIN
	   SET @l_run_status = 'DONE'
	END
	ELSE
	BEGIN
	   SET @l_run_status = 'BROKE'
	END

	IF @l_statuscount = 0
      BEGIN

       	IF @l_trace_value = 'ON'
       	BEGIN
	       	SET @l_msg = N'Insert into dbo.'+@@status_table+N' , outside main loop'
 	       	EXEC kalido_trace @l_trace_table, @l_msg
       	END	
		
	    	SET @cmd = N'INSERT INTO dbo.'+@@status_table+N' (block_id,status,high_row_seq) VALUES (@l_block_id,@l_run_status,@l_high_row_seq)'
	    
       	IF @l_trace_value = 'ON'
       	BEGIN
	         SET @l_msg = N'SQL = '+@cmd + ', Block_id = '+cast(@l_block_id as nvarchar(30))+N', Status = '+ISNULL(@l_status,'NULL')
 	         EXEC kalido_trace @l_trace_table, @l_msg
       	END	

  	    	SET @parameters = N'@l_block_id BIGINT, @l_run_status NVARCHAR(255), @l_high_row_seq BIGINT'

  	    	EXEC sp_executesql @cmd, @parameters, @l_block_id = @l_block_id, @l_run_status = @l_run_status, @l_high_row_seq = @l_high_row_seq

    	    	SELECT @error_code = @@ERROR

       	IF @l_trace_value = 'ON'
       	BEGIN
	         SET @l_msg = N'Insert into dbo.'+@@status_table+N' return code = '+cast(@error_code as nvarchar(30))
 	         EXEC kalido_trace @l_trace_table, @l_msg
       	END	

	    	IF  (@error_code != 0)
	    	BEGIN
	        ROLLBACK TRAN
		  EXEC @l_error_number = dbo.Kalido_GetConstant @c_insertfail
		  EXEC dbo.Kalido_GetErrMsg @l_error_number, @l_msg OUTPUT
		  SET  @l_error_code = cast(@error_code as nvarchar(20))
		  SET  @l_msg = REPLACE(@l_msg,'#TABLE_NAME#',@@status_table)
		  SET  @l_msg = REPLACE(@l_msg,'#ERROR#',@error_code)
		  EXEC @call_code = dbo.Kalido_StatsReport @@stats_table, @l_msg, 'Y'
		  SET @l_return = -1
	    	END

      END

	ELSE

	BEGIN
      	IF @l_trace_value = 'ON'
      	BEGIN
	    	   SET @l_msg = N'Set high_row_seq for last block_id processed :'+CAST(@l_block_id AS NVARCHAR(30))
 	    	   EXEC kalido_trace @l_trace_table, @l_msg
      	END	

		SET @cmd = N'UPDATE '+@@status_table+N' SET high_row_seq = @l_high_row_seq, status = @l_run_status, block_id = @l_block_id'

      	IF @l_trace_value = 'ON'
      	BEGIN
	      	SET @l_msg = N'SQL = '+@cmd + ', Block_id = '+cast(@l_block_id as nvarchar(30))+N', Status = '+ISNULL(@l_run_status,'NULL')
 	      	EXEC kalido_trace @l_trace_table, @l_msg
      	END	

  		SET @parameters = N'@l_high_row_seq BIGINT, @l_run_status NVARCHAR(20), @l_block_id BIGINT'

  		EXEC sp_executesql @cmd, @parameters, @l_high_row_seq = @l_high_row_seq, @l_run_status = @l_run_status, @l_block_id = @l_block_id

    		SELECT @error_code = @@ERROR

		IF  (@error_code != 0)
		BEGIN
	        ROLLBACK TRAN
		  EXEC @l_error_number = dbo.Kalido_GetConstant @c_updatefail
		  EXEC dbo.Kalido_GetErrMsg @l_error_number, @l_msg OUTPUT
		  SET  @l_error_code = cast(@error_code as nvarchar(20))
		  SET  @l_msg = REPLACE(@l_msg,'#TABLE_NAME#',@@status_table)
		  SET  @l_msg = REPLACE(@l_msg,'#ERROR#',@error_code)
		  EXEC @call_code = dbo.Kalido_StatsReport @@stats_table, @l_msg, 'Y'
		  SET @l_return = -1
		END

	END

      IF  @l_return = 0
      BEGIN    

   	    COMMIT TRAN

          IF @l_trace_value = 'ON'
          BEGIN
	   	SET @l_msg = 'Final COMMIT'
 	   	EXEC kalido_trace @l_trace_table, @l_msg
          END	
      END    

      CLOSE Staging_cur
      DEALLOCATE Staging_cur

      IF @l_trace_value = 'ON'
      BEGIN
	 SET @l_msg = 'Closed and deallocated staging cursor'
 	 EXEC kalido_trace @l_trace_table, @l_msg
      END	

    END

    IF @l_trace_value = 'ON'
    BEGIN
       SET @l_msg = N'END RDLBatcher with return code '+CAST(@l_return AS NVARCHAR(30))
       EXEC kalido_trace @l_trace_table, @l_msg
       SET @l_msg = '********************'
       EXEC kalido_trace @l_trace_table, @l_msg
    END	

    RETURN @l_return

