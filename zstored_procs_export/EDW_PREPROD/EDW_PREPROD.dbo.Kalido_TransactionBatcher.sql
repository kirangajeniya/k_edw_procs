-- Database: EDW_PREPROD
-- Schema: dbo
-- Procedure: Kalido_TransactionBatcher

CREATE PROCEDURE dbo.Kalido_TransactionBatcher
 --***************************************************************************
 --*  Type:   User-Defined Procedure 
 --*  Desc:   Writes a row to the table defined as an input parameter
 --*
 --*  Parameters      		Description
 --*  ------------------------------------------------------------------------
 --*  @@master_table		master table name
 --*  @@status_table		block status table name
 --*  @@assignment_table	block assignment table name
 --*  @@stats_table		stats/error table name
 --*  @@batchsize 		batch (commit) size
 --*  @@feed_id			load identifier (or null)
 --*  @@row_seq			starting row sequence (or null)
 --*  @@row_state			load identifier (or null)
 --*  @@batch_id			batch_id )or null or empty string)
 --*
 --*  Return          		0 for success, -1 for failure
 --***************************************************************************
	@@master_table		NVARCHAR(60),	-- master table name, the one being batched
	@@status_table		NVARCHAR(60),	-- block status table name
	@@assignment_table	NVARCHAR(60),	-- block assignment table name
	@@stats_table		NVARCHAR(60),	-- stats/error table name
	@@batchsize 		INT,			-- batch (commit) size
	@@feed_id			NVARCHAR(255),	-- load identifier
	@@row_seq			INT,			-- starting row sequence
	@@row_state			NVARCHAR(500),	-- row state
	@@batch_id			NVARCHAR(100)	-- batch id	
-- Note : returns 0 for success, -1 for failure

AS

SET NOCOUNT ON

-- Kalido_TransactionBatcher
-- Process the master table as defined in the input parameters, allocate block ids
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
DECLARE @l_trace_value		NVARCHAR(30)
DECLARE @l_trace_table		NVARCHAR(60)
DECLARE @l_lang_value		NVARCHAR(30)
DECLARE @l_error_code 		NVARCHAR(30)
DECLARE @l_error_number 	BIGINT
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
DECLARE @l_call_code		INT
DECLARE @l_cursor_open		NVARCHAR(1)
DECLARE @l_run_status		NVARCHAR(20)
DECLARE @l_row_state		NVARCHAR(500)
DECLARE @l_row_state_default  NVARCHAR(500)
DECLARE @l_row_state_sql	NVARCHAR(500)
DECLARE @l_batch_id		NVARCHAR(100)
DECLARE @l_batch_id_sql		NVARCHAR(100)
DECLARE @l_data_processed	NVARCHAR(1)
DECLARE @l_check_sql		NVARCHAR(200)

SET @error_code = 0
SET @l_status = 'NULL'
SET @l_return = 0
SET @l_call_code = 0
SET @l_row_state_default = ''''+'WAITING TO LOAD'+''''	-- default setting for row_state

SET @l_block_id = 0			
SET @l_cntr = 0
SET @l_cursor_open = 'N'
SET @l_high_row_seq = 0
SET @l_statuscount = 0
SET @l_run_status = NULL
SET @l_data_processed = 'N'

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
	  EXEC kalido_trace @l_trace_table, 'START Kalido_TransactionBatcher'
	  SET @l_msg = N'Parameter master_table    : '+ISNULL(@@master_table,N'NULL')
	  EXEC kalido_trace @l_trace_table, @l_msg
	  SET @l_msg = N'Parameter status_table     : '+ISNULL(@@status_table,N'NULL')
	  EXEC kalido_trace @l_trace_table, @l_msg
	  SET @l_msg = N'Parameter assignment_table : '+ISNULL(@@assignment_table,N'NULL')
	  EXEC kalido_trace @l_trace_table, @l_msg
	  SET @l_msg = N'Parameter stats_table      : '+ISNULL(@@stats_table,N'NULL')
	  EXEC kalido_trace @l_trace_table, @l_msg
	  SET @l_msg = 'Parameter batchsize        : '+ISNULL(cast(@@batchsize as char(20)),N'NULL')
	  EXEC kalido_trace @l_trace_table, @l_msg
	  SET @l_msg = 'Parameter start row_seq    : '+ISNULL(cast(@@row_seq as char(20)),'NULL')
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

    -- check out the above parameter processing with a simple select on the master table

    SET @cmd = N'SELECT @l_statuscount = 1 FROM dbo.'+@@master_table+N' s '+
    		   N'WHERE  '+@l_row_state_sql+@l_batch_id_sql+@l_feedsql+@l_row_seqsql+' AND 1 = 2'

    SET @parameters = N'@l_statuscount INT OUTPUT'

    IF @l_trace_value = 'ON'
    BEGIN
		SET @l_msg = 'Run simple test on master table with all parameters'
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
	   		SET @l_msg = N'Check on input parameters failed, return code = '+cast(@error_code as nvarchar(30))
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

	
	 END -- of 	 IF @l_statuscount > 0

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


      SET @l_sql = N'SELECT s.row_seq FROM dbo.'+@@master_table+N' s '+
    			  N'WHERE  '+@l_row_state_sql+@l_batch_id_sql+@l_feedsql+@l_row_seqsql+
			  N' ORDER BY s.row_seq '

      IF @l_trace_value = 'ON'
      BEGIN
	       -- replace quotes otherwise it will fail
	       SET @l_msg = N'SQL = '+REPLACE(@l_sql,'''','&quote')
 	       EXEC kalido_trace @l_trace_table, @l_msg
      END

      EXEC('DECLARE Master_cur CURSOR FAST_FORWARD FOR '+@l_sql)

      OPEN Master_cur

      SELECT @error_code = @@ERROR

      IF @l_trace_value = 'ON'
      BEGIN
	   SET @l_msg = N'Opening Master Cursor ('+@@master_table+N') return code = '+cast(@error_code as nvarchar(30))
 	   EXEC kalido_trace @l_trace_table, @l_msg
      END	

      IF (@error_code != 0)
      BEGIN
	  	ROLLBACK TRAN
		EXEC @l_error_number = dbo.Kalido_GetConstant @c_opencursorfail
		EXEC dbo.Kalido_GetErrMsg @l_error_number, @l_msg OUTPUT
		SET  @l_error_code = cast(@error_code as nvarchar(20))
		SET  @l_msg = REPLACE(@l_msg,'#TABLE_NAME#',@@master_table)
		SET  @l_msg = REPLACE(@l_msg,'#ERROR#',@error_code)
		EXEC @call_code = dbo.Kalido_StatsReport @@stats_table, @l_msg, 'Y'
		SET @l_return = -1
      END

      IF (@l_return = 0)
      BEGIN

	  FETCH Master_cur INTO @l_row_seq

        SELECT @error_code = @@ERROR

	  IF (@error_code != 0)
	  BEGIN
	    ROLLBACK TRAN
          IF @l_trace_value = 'ON'
          BEGIN
	       SET @l_msg = N'Fetch from Master Cursor failed, error code = '+cast(@error_code as nvarchar(30))
 	       EXEC kalido_trace @l_trace_table, @l_msg
          END	
	    EXEC @l_error_number = dbo.Kalido_GetConstant @c_fetchcursorfail
	    EXEC dbo.Kalido_GetErrMsg @l_error_number, @l_msg OUTPUT
	    SET  @l_error_code = cast(@error_code as nvarchar(20))
	    SET  @l_msg = REPLACE(@l_msg,'#TABLE_NAME#',@@master_table)
	    SET  @l_msg = REPLACE(@l_msg,'#ERROR#',@error_code)
	    EXEC @call_code = dbo.Kalido_StatsReport @@stats_table, @l_msg, 'Y'
	    SET @l_return = -1
	  END
      END

      IF @l_trace_value = 'ON'
      BEGIN
	 SET @l_msg = N'Begin loop thru master cursor ('+@@master_table+')'
 	 EXEC kalido_trace @l_trace_table, @l_msg
      END	

      -- loop thru master table

      WHILE (@@FETCH_STATUS <> -1 and @error_code = 0 and @l_return = 0)
      BEGIN

        SET @l_data_processed = 'Y'

	  IF @l_row_seq > @l_high_row_seq
        BEGIN
	     SET @l_high_row_seq = @l_row_seq		-- set the highest row sequence processed
	  END

	  SET @l_cntr = @l_cntr +1

        -- rows for the same be code should be in the same batch so only check the batchsize if the code has changed
        --


	 IF  @l_cntr > @l_batchsize			-- have we exceeded the batchsize
	 BEGIN

            IF @l_trace_value = 'ON'
            BEGIN
	       SET @l_msg = N'Counter exceeded, Master Cursor counter = '+cast(@l_cntr as nvarchar(30))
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

		  	-- reset the counter (has to be 1 as we have read a row from master table)
	        	SET @l_cntr = 1

	        	SET @l_block_id = @l_block_id + 1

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



	-- insert row into the assignment table with the generated block id and the master table row_seq 

	SET @cmd = N'INSERT INTO dbo.'+@@assignment_table+N' (row_seq,block_id,be_group) VALUES (@l_row_seq,@l_block_id,NULL)'
	    
  	SET @parameters = N'@l_row_seq BIGINT, @l_block_id BIGINT'

  	EXEC sp_executesql @cmd, @parameters, @l_row_seq = @l_row_seq, @l_block_id = @l_block_id

    	SELECT @error_code = @@ERROR
	IF (@error_code = 0)
	BEGIN

	   FETCH NEXT FROM Master_cur INTO @l_row_seq

    	   SELECT @error_code = @@ERROR
	   IF (@error_code != 0)
	   BEGIN
		ROLLBACK TRAN
       	IF @l_trace_value = 'ON'
       	BEGIN
	           SET @l_msg = 'Fetch from  '+@@master_table+' failed, error code = '+CAST(@error_code AS NVARCHAR(30))
 	           EXEC kalido_trace @l_trace_table, @l_msg
       	END	
		EXEC @l_error_number = dbo.Kalido_GetConstant @c_fetchcursorfail
		EXEC dbo.Kalido_GetErrMsg @l_error_number, @l_msg OUTPUT
		SET  @l_error_code = cast(@error_code as nvarchar(20))
		SET  @l_msg = REPLACE(@l_msg,'#TABLE_NAME#',@@master_table)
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
	     SET @l_msg = N'Insert into dbo.'+@@assignment_table+N' failed, for Block_id = '+cast(@l_block_id as nvarchar(30))+', Row_Seq = '+cast(@l_row_seq as char(30))+', error code = '+CAST(@error_code AS NVARCHAR(30))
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
	 SET @l_msg = N'End of loop thru master cursor ('+@@master_table+N')'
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

      CLOSE Master_cur
      DEALLOCATE Master_cur

      IF @l_trace_value = 'ON'
      BEGIN
	 SET @l_msg = 'Closed and deallocated master cursor'
 	 EXEC kalido_trace @l_trace_table, @l_msg
      END	

    END

    IF @l_trace_value = 'ON'
    BEGIN
       SET @l_msg = N'END Kalido_TransactionBatcher with return code '+CAST(@l_return AS NVARCHAR(30))
       EXEC kalido_trace @l_trace_table, @l_msg
       SET @l_msg = '********************'
       EXEC kalido_trace @l_trace_table, @l_msg
    END	

    RETURN @l_return

