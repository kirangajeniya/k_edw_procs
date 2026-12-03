-- Database: EDW_PREPROD
-- Schema: dbo
-- Procedure: Kalido_CustomCBE_cols

CREATE PROCEDURE dbo.Kalido_CustomCBE_cols
-- This processes the column lists 
-- It converts a column list into an internal table for ease of processing
--
	@@stagingtable		NVARCHAR(100),
	@@customtable		NVARCHAR(100),
	@@columnlist1		NVARCHAR(4000),
	@@columnlist2		NVARCHAR(4000),
        @@columncheck		NVARCHAR(50),
	@@batch_id		NVARCHAR(100)
AS

SET NOCOUNT ON

DECLARE @cmd 			NVARCHAR(4000)
DECLARE @parameters 		NVARCHAR(4000)


DECLARE	@l_sql			NVARCHAR(4000)
DECLARE	@l_staging_sql		NVARCHAR(4000)
DECLARE	@l_batch_id_sql		NVARCHAR(1000)
DECLARE	@l_batch_id_sql_2	NVARCHAR(1000)
DECLARE	@l_null			NVARCHAR(4000)
DECLARE @l_object_id		NVARCHAR(100)
DECLARE @l_row_seq		BIGINT
DECLARE @l_start_date		NVARCHAR(19)
DECLARE @l_col			NVARCHAR(100)		
DECLARE @l_colcheck		NVARCHAR(100)		
DECLARE @l_colcheck_not		NVARCHAR(100)		
DECLARE @l_orig_value		NVARCHAR(100)		
DECLARE @l_value		NVARCHAR(100)		
DECLARE @l_error_code 		INT
DECLARE @l_fetch_code 		INT
DECLARE @l_return		INT
DECLARE @l_first_time	NVARCHAR(1)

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

	IF @@stagingtable IS NULL
	BEGIN
	
		SET @l_staging_sql = N'SELECT ct.object_id, ct.row_seq, convert(char(19),ct.start_date,20), ct.'+
				     @l_col+
		     		     N' FROM '+ @@customtable+' ct '+
		     	 	     N' WHERE '+@l_col+@l_colcheck+
				     @l_batch_id_sql+
		     		     N' ORDER BY ct.object_id, ct.start_date'
	END
	ELSE      
	BEGIN
    		SET @l_staging_sql = N'SELECT ct.object_id, ct.row_seq, convert(char(19),ct.start_date,20),ct.'+
				     @l_col+
		     		     N' FROM '+ @@customtable+' ct '+
				     N' JOIN '+@@stagingtable+' st '+
				     N' ON   st.row_seq = ct.row_seq '+
		     	 	     N' WHERE '+@l_null+
				     @l_batch_id_sql+
		     		     N' ORDER BY ct.object_id, ct.start_date'
	END

	EXEC('DECLARE Staging_cur CURSOR FAST_FORWARD FOR '+@l_staging_sql)

    	OPEN Staging_cur

    	SELECT @l_error_code = @@ERROR

	SET @l_object_id  = NULL
	SET @l_row_seq    = NULL
	SET @l_orig_value = NULL

        IF @l_error_code = 0
        BEGIN
	   FETCH Staging_cur INTO @l_object_id, @l_row_seq, @l_start_date, @l_orig_value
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
		     	     N' AND  ct.object_id = '+N''''+@l_object_id+N''''+
			     @l_batch_id_sql+
			     N' AND  ct.start_date = (select max(ct1.start_date) '+
		     	     			     N' FROM '+ @@customtable+' ct1 '+
		     	     			     N' WHERE ct1.'+@l_col+@l_colcheck_not+
						     N' AND   ct1.object_id = '+N''''+@l_object_id+N''''+
						     @l_batch_id_sql_2+
						     N' AND   ct1.start_date < convert(datetime,'+N''''+@l_start_date+N''''+N',120))'
		
		EXEC('DECLARE Staging_val_cur CURSOR FAST_FORWARD FOR '+@l_sql)

    		OPEN Staging_val_cur

    		SELECT @l_error_code = @@ERROR
		
		SET @l_value = NULL
	
        	IF @l_error_code = 0
        	BEGIN
		   FETCH Staging_val_cur INTO @l_value
    		   SELECT @l_fetch_code = @@ERROR
		END

		IF  @l_fetch_code = 0
		AND @l_error_code = 0
		AND @l_value IS NULL
		AND @@batch_id IS NOT NULL
		BEGIN
		    CLOSE Staging_val_cur
    		    DEALLOCATE Staging_val_cur

		    SET @l_batch_id_sql_2 = N' AND  ct1.batch_id < '+N''''+@@batch_id+N''''
		
		    		

		    SET @l_sql = N'SELECT '+
		     	     @l_col+
		     	     N' FROM '+ @@customtable+' ct '+
		     	     N' WHERE '+
		     	     N'     ct.object_id = '+N''''+@l_object_id+N''''+
			     N' AND  ct.start_date = (select max(ct1.start_date) '+
		     	     			     N' FROM '+ @@customtable+' ct1 '+
		     	     			     N' WHERE '+
						     N'       ct1.object_id = '+N''''+@l_object_id+N''''+
						     @l_batch_id_sql_2+
						     N' AND   ct1.start_date < convert(datetime,'+N''''+@l_start_date+N''''+N',120))'
		
		     EXEC('DECLARE Staging_val_cur CURSOR FAST_FORWARD FOR '+@l_sql)

    		     OPEN Staging_val_cur

    		     SELECT @l_error_code = @@ERROR

		     SET @l_value = NULL

        	     IF @l_error_code = 0
         	     BEGIN
		        FETCH Staging_val_cur INTO @l_value
    		        SELECT @l_fetch_code = @@ERROR
		     END

		END


		IF   @l_fetch_code = 0
		AND  @l_error_code = 0
		AND (@l_orig_value IS NULL OR (ISNULL(@l_value,'~') != @l_orig_value))
		BEGIN
    		   SET @cmd = N'UPDATE '+@@customtable+N' SET '+@l_col+N' = @l_value '+
			      N' WHERE object_id = @l_object_id '+
 			      N' AND row_seq = @l_row_seq '

  		   SET @parameters = N'@l_value NVARCHAR(2000), @l_object_id VARCHAR(30), @l_row_seq BIGINT'

  		   EXEC sp_executesql @cmd, @parameters, @l_value = @l_value, @l_object_id = @l_object_id, @l_row_seq = @l_row_seq

    		   SELECT @l_error_code = @@ERROR

		END

		CLOSE Staging_val_cur
    		DEALLOCATE Staging_val_cur

		FETCH NEXT FROM Staging_cur INTO @l_object_id, @l_row_seq, @l_start_date, @l_orig_value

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
