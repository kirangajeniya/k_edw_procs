-- Database: EDW_PREPROD
-- Schema: dbo
-- Procedure: Kalido_IgnoreNULLs_cols_MDM_timvar

CREATE PROCEDURE dbo.Kalido_IgnoreNULLs_cols_MDM_timvar
-- This processes the column lists 
-- It converts a column list into an internal table for ease of processing
--
	@@stagingtable		NVARCHAR(100),
	@@customtable		NVARCHAR(100),
	@@columnlist1		NVARCHAR(4000),
	@@columnlist2		NVARCHAR(4000),
      @@columncheck		NVARCHAR(50),
	@@batch_id			NVARCHAR(100),
	@@parent			NVARCHAR(1)
AS

SET NOCOUNT ON

DECLARE @cmd 			NVARCHAR(4000)
DECLARE @parameters 		NVARCHAR(4000)


DECLARE	@l_sql		NVARCHAR(4000)
DECLARE	@l_staging_sql	NVARCHAR(4000)
DECLARE	@l_batch_id_sql	NVARCHAR(1000)
DECLARE	@l_batch_id_sql_2	NVARCHAR(1000)
DECLARE	@l_null			NVARCHAR(4000)
DECLARE @l_subject_id		NVARCHAR(100)
DECLARE @l_row_seq		BIGINT
DECLARE @l_start_date		NVARCHAR(19)
DECLARE @l_col			NVARCHAR(100)		
DECLARE @l_col_type		NVARCHAR(100)		
DECLARE @l_colcheck		NVARCHAR(100)		
DECLARE @l_colcheck_not		NVARCHAR(100)		
DECLARE @l_colx_check		NVARCHAR(200)
DECLARE @l_orig_value		NVARCHAR(100)		
DECLARE @l_orig_value_date	DATETIME
DECLARE @l_value			NVARCHAR(100)		
DECLARE @l_value_date		DATETIME
DECLARE @l_error_code 		INT
DECLARE @l_fetch_code 		INT
DECLARE @l_return			INT
DECLARE @l_first_time		NVARCHAR(1)

BEGIN TRAN

  SET @l_return = 0
  SET @l_error_code = 0
  SET @l_first_time = 'Y'

  IF @@batch_id IS NULL
  BEGIN
     SET @l_batch_id_sql = ' '
  END
  ELSE
  BEGIN
     SET @l_batch_id_sql = ' AND ct.batch_id = '+''''+@@batch_id+''''
  END

  IF @@columncheck IS NULL
  BEGIN
     SET @l_colcheck = ' IS NULL '
     SET @l_colcheck_not = ' IS NOT NULL '
     
  END
  ELSE
  BEGIN
     SET @l_colcheck = ' = '+''''+@@columncheck+''''
     SET @l_colcheck_not = ' != '+''''+@@columncheck+''''
  END

  -- convert a comma delimited columnlist into an internal table
  SET @l_sql = N'SELECT columnid from dbo.kalido_ArrayExtract('+N''''+@@columnlist1+N''''+')'
  
  EXEC('DECLARE Col_cur CURSOR FAST_FORWARD FOR '+@l_sql)

  -- open the columns table
  OPEN Col_cur

  SELECT @l_error_code = @@ERROR

  
  IF @l_error_code = 0
  BEGIN
     FETCH col_cur INTO @l_col

     SELECT @l_error_code = @@ERROR
  END

  IF @l_error_code = 0
  BEGIN
  
     IF @@stagingtable IS NOT NULL
     -- If the stagingtable is present then it must be processing subtypes so we need to process 2 column lists
     -- Columnlist1 is the stagingtable columns so we build a list of columns to be checked for null
     BEGIN

       SET @l_null = '('

       WHILE (@@FETCH_STATUS <> -1 and @l_error_code = 0 and @l_return = 0)
       BEGIN

	IF @l_first_time = 'Y'
	BEGIN
	   SET @l_first_time = 'N'
	   SET @l_null = @l_null+N'st.'+@l_col+N' IS NULL'
	END
	ELSE
        BEGIN
	   SET @l_null = @l_null+' OR st.'+@l_col+' IS NULL'
	END

	FETCH NEXT FROM col_cur INTO @l_col

    	SELECT @l_error_code = @@ERROR

       END

       CLOSE col_cur
       DEALLOCATE col_cur
 
       SET @l_null = @l_null+N')'

       -- Open the columnlist2, which is the list of columns defined in the customtable that require to be updated    
       SET @l_sql = N'SELECT columnid from dbo.kalido_ArrayExtract('+N''''+@@columnlist2+N''''+')'
  
       EXEC('DECLARE Col_cur CURSOR FAST_FORWARD FOR '+@l_sql)

       OPEN Col_cur

       SELECT @l_error_code = @@ERROR

       IF @l_error_code = 0
       BEGIN
           FETCH col_cur INTO @l_col
       	   SELECT @l_error_code = @@ERROR
       END
	
     END

  END


  BEGIN

    WHILE (@@FETCH_STATUS <> -1 and @l_error_code = 0 and @l_return = 0)
    BEGIN

      SET @l_sql = N'SELECT UPPER(data_type) FROM information_schema.columns WHERE column_name = '+''''+@l_col+''''+
                     N' AND table_name = '+''''+@@customtable+''''
      EXEC(N'DECLARE getcoltype CURSOR READ_ONLY FOR '+@l_sql)
                             
	OPEN getcoltype

      SELECT @l_error_code = @@ERROR

      FETCH NEXT FROM getcoltype
      INTO @l_col_type

      SELECT @l_error_code = @@ERROR

      CLOSE getcoltype
      DEALLOCATE getcoltype


	IF @@stagingtable IS NULL
	BEGIN
	
		SET @l_staging_sql = N'SELECT ct.subject_id, ct.row_seq, convert(char(19),ct.start_date,20), ct.'+
				     @l_col+
		     		     N' FROM '+ @@customtable+' ct '+
		     	 	     N' WHERE '+@l_col+@l_colcheck+
				     @l_batch_id_sql+
		     		     N' ORDER BY ct.subject_id, ct.start_date'
	END
	ELSE      
	BEGIN
    		SET @l_staging_sql = N'SELECT ct.subject_id, ct.row_seq, convert(char(19),ct.start_date,20),ct.'+
				     @l_col+
		     		     N' FROM '+ @@customtable+' ct '+
				     N' JOIN '+@@stagingtable+' st '+
				     N' ON   st.row_seq = ct.row_seq '+
		     	 	     N' WHERE '+@l_null+
				     @l_batch_id_sql+
		     		     N' ORDER BY ct.subject_id, ct.start_date'
	END

	EXEC('DECLARE Staging_cur CURSOR FAST_FORWARD FOR '+@l_staging_sql)

    	OPEN Staging_cur

    	SELECT @l_error_code = @@ERROR

	SET @l_subject_id  = NULL
	SET @l_row_seq    = NULL
	SET @l_orig_value = NULL
	SET @l_orig_value_date = NULL

        IF @l_error_code = 0
        BEGIN
	   IF @l_col_type = 'DATETIME'
	   BEGIN
	   	FETCH Staging_cur INTO @l_subject_id, @l_row_seq, @l_start_date, @l_orig_value_date
	   END
	   ELSE
	   BEGIN
	   	FETCH Staging_cur INTO @l_subject_id, @l_row_seq, @l_start_date, @l_orig_value
	   END
    	   SELECT @l_error_code = @@ERROR
	END

 	WHILE (@@FETCH_STATUS <> -1 and @l_error_code = 0 and @l_return = 0)
  	BEGIN

		IF @@batch_id IS NULL
		BEGIN
		   SET @l_batch_id_sql_2 = N' '
		END
		ELSE
		BEGIN
		   SET @l_batch_id_sql_2 = N' AND  ct1.batch_id = ct.batch_id '
		END

		SET @l_sql = N'SELECT '+
		     	     @l_col+
		     	     N' FROM '+ @@customtable+' ct '+
		     	     N' WHERE ct.'+@l_col+@l_colcheck_not+
		     	     N' AND  ct.subject_id = '+N''''+@l_subject_id+N''''+
			     @l_batch_id_sql+
			     N' AND  ct.start_date = (select max(ct1.start_date) '+
		     	     			     N' FROM '+ @@customtable+' ct1 '+
		     	     			     N' WHERE ct1.'+@l_col+@l_colcheck_not+
						     N' AND   ct1.subject_id = '+N''''+@l_subject_id+N''''+
						     @l_batch_id_sql_2+
						     N' AND   ct1.start_date <= convert(datetime,'+N''''+@l_start_date+N''''+N',120))'
		
		EXEC('DECLARE Staging_val_cur CURSOR FAST_FORWARD FOR '+@l_sql)

    		OPEN Staging_val_cur

    		SELECT @l_error_code = @@ERROR
		
		SET @l_value = NULL
		SET @l_value_date = NULL
	
        	IF @l_error_code = 0
        	BEGIN
	   	   IF @l_col_type = 'DATETIME'
	   	   BEGIN
		   	FETCH Staging_val_cur INTO @l_value_date
		   END
		   ELSE
		   BEGIN
		   	FETCH Staging_val_cur INTO @l_value
		   END
    		   SELECT @l_fetch_code = @@ERROR
		END

		IF  @l_fetch_code = 0
		AND @l_error_code = 0
		AND (   (@l_value IS NULL and @l_col_type != 'DATETIME') 
                 OR (@l_value_date IS NULL and @l_col_type = 'DATETIME')
  		    )
		AND @@batch_id IS NOT NULL
		BEGIN
		    CLOSE Staging_val_cur
    		    DEALLOCATE Staging_val_cur

		    -- IE-1229 March 2011, convert batch_id to numeric for comparison
		    SET @l_batch_id_sql_2 = N' AND  CAST(ct1.batch_id AS NUMERIC(38)) < CAST('+N''''+@@batch_id+N''''+N' AS NUMERIC(38))'
		
		    		

		    SET @l_sql = N'SELECT '+
		     	     @l_col+
		     	     N' FROM '+ @@customtable+' ct '+
		     	     N' WHERE '+
		     	     N'     ct.subject_id = '+N''''+@l_subject_id+N''''+
			     N' AND  ct.start_date = (select max(ct1.start_date) '+
		     	     			     N' FROM '+ @@customtable+' ct1 '+
		     	     			     N' WHERE '+
						     N'       ct1.subject_id = '+N''''+@l_subject_id+N''''+
						     @l_batch_id_sql_2+
						     N' AND   ct1.start_date <= convert(datetime,'+N''''+@l_start_date+N''''+N',120))'
		
		     EXEC('DECLARE Staging_val_cur CURSOR FAST_FORWARD FOR '+@l_sql)

    		     OPEN Staging_val_cur

    		     SELECT @l_error_code = @@ERROR

		     SET @l_value = NULL
		     SET @l_value_date = NULL

        	     IF @l_error_code = 0
         	     BEGIN
			  IF @l_col_type = 'DATETIME'
			  BEGIN
		           FETCH Staging_val_cur INTO @l_value_date
			  END
			  ELSE
			  BEGIN
		           FETCH Staging_val_cur INTO @l_value
			  END
    		        SELECT @l_fetch_code = @@ERROR
		     END

		END


		IF   @l_fetch_code = 0
		AND  @l_error_code = 0
		AND  (   (@l_col_type != 'DATETIME' AND @l_value IS NOT NULL /*Oct 2010*/)
		      OR (@l_col_type  = 'DATETIME' AND @l_value_date IS NOT NULL)
		     )
		AND  (   ( @l_col_type != 'DATETIME' AND (@l_orig_value IS NULL OR (ISNULL(@l_value,'~') != @l_orig_value)) )
                  OR ( @l_col_type = 'DATETIME' AND (@l_orig_value_date IS NULL OR (ISNULL(@l_value_date,getdate()) != @l_orig_value_date)) )
		     )
		BEGIN

		   -- April 2011, update the parent column only if the corresponding _X column is NULL
		   -- It will add a check to the update statement if there is a _X column (check for NULL)
		   -- There is a new parameter to indicate that a parent is being processed

		   SET @l_colx_check = N' '

		   IF ISNULL(@@parent,'N') = 'Y'
		   BEGIN
          		SET @l_colx_check = N' AND '+@l_col+N'_X IS NULL'
       	   END
       	   ELSE
       	   BEGIN
          		SET @l_colx_check = N' '
       	   END

		   IF @l_col_type = 'DATETIME'
		   BEGIN
    		      SET @cmd = N'UPDATE '+@@customtable+N' SET '+@l_col+N' = @l_value_date '+
			           N' WHERE subject_id = @l_subject_id '+@l_colx_check+
 			           N' AND row_seq = @l_row_seq '

  		      SET @parameters = N'@l_value_date DATETIME, @l_subject_id VARCHAR(30), @l_row_seq BIGINT'
  		      EXEC sp_executesql @cmd, @parameters, @l_value_date = @l_value_date, @l_subject_id = @l_subject_id, @l_row_seq = @l_row_seq
		   END
		   ELSE
		   BEGIN
    		      SET @cmd = N'UPDATE '+@@customtable+N' SET '+@l_col+N' = @l_value '+
			           N' WHERE subject_id = @l_subject_id '+@l_colx_check+
 			           N' AND row_seq = @l_row_seq '

  		      SET @parameters = N'@l_value NVARCHAR(2000), @l_subject_id VARCHAR(30), @l_row_seq BIGINT'
  		      EXEC sp_executesql @cmd, @parameters, @l_value = @l_value, @l_subject_id = @l_subject_id, @l_row_seq = @l_row_seq
		   END 

    		   SELECT @l_error_code = @@ERROR

		END

		CLOSE Staging_val_cur
    		DEALLOCATE Staging_val_cur

	      IF @l_col_type = 'DATETIME'
	      BEGIN
		   FETCH NEXT FROM Staging_cur INTO @l_subject_id, @l_row_seq, @l_start_date, @l_orig_value_date
	      END
		ELSE
		BEGIN
		   FETCH NEXT FROM Staging_cur INTO @l_subject_id, @l_row_seq, @l_start_date, @l_orig_value
		END

    		SELECT @l_error_code = @@ERROR

	END

	CLOSE Staging_cur
    	DEALLOCATE Staging_cur

	FETCH NEXT FROM col_cur INTO @l_col

    	SELECT @l_error_code = @@ERROR

    END

  END


  COMMIT TRAN 

  CLOSE Col_cur
  DEALLOCATE Col_cur

  RETURN @l_return
