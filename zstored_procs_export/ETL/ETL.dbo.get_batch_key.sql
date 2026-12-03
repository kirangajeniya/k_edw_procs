-- Database: ETL
-- Schema: dbo
-- Procedure: get_batch_key


CREATE PROCEDURE [dbo].[get_batch_key]
    (
      @ps_process_name VARCHAR(100) ,
      @ps_parameter VARCHAR(100) = NULL ,
	  @ps_batch_key INT OUTPUT
    )
AS 

	DECLARE @v_batch_key INT, @v_batch_group_name VARCHAR(100), @v_group_name varchar(100)  , @v_group_sequence_number INT 

	SELECT @v_batch_group_name = batch_group_name , @v_group_name = group_name , @v_group_sequence_number = group_sequence_number
	FROM etl.dbo.etl_controller e
	WHERE e.process_name = @ps_process_name
            AND ( e.parameter = ISNULL(@ps_parameter,e.parameter)
                  OR is_parameterized = 0
                )

	-- best case scenario, batch exists

    SELECT  @v_batch_key = etl_group_batch_key
    FROM    etl.dbo.etl_group_batches b
    WHERE   b.group_name = @v_group_name
            AND b.end_datetime IS NULL
			AND b.batch_key IS NULL           
			AND parameter = @ps_parameter          
	
	-- if batch hasn't "started" then timestamp the etl_group_batch_key concerned		 

	UPDATE etl.dbo.etl_group_batches SET start_datetime = getdate() 
	WHERE @v_batch_key = etl_group_batch_key AND start_datetime is NULL AND parameter = @ps_parameter

	-- find out if the batch was running but failed

    IF ( ISNULL(@v_batch_key, -1) = -1 ) 
        BEGIN
			
				IF EXISTS (
				    SELECT  MAX(etl_group_batch_key) 
				    FROM    etl.dbo.etl_group_batches b
					WHERE   b.group_name = @v_group_name
							AND failed = 1 AND batch_key IS NULL 
							AND parameter = @ps_parameter)
					BEGIN
						
						INSERT INTO etl.dbo.etl_group_batches 
						        ( group_name ,
						          group_sequence_number ,
						          batch_group_name ,
								  start_datetime,
								  parameter
						        )
						VALUES  ( @v_group_name,
								  @v_group_sequence_number,
								  @v_batch_group_name,
								  GETDATE(),
								  @ps_parameter
						        )			
								
						SELECT @v_batch_key = @@IDENTITY			

					END     
			
        END
		
		SET @ps_batch_key = @v_batch_key

		RETURN ;
        
        
