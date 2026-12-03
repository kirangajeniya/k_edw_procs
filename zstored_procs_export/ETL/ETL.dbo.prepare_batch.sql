-- Database: ETL
-- Schema: dbo
-- Procedure: prepare_batch


CREATE PROCEDURE [dbo].[prepare_batch]
    (
      @batch_group_name VARCHAR(100),
	  @ps_parameter VARCHAR(100) 
    )
AS 
    INSERT  INTO etl.dbo.etl_group_batches
            ( group_name ,
              group_sequence_number ,
              batch_group_name,
			  parameter
            )
            SELECT  DISTINCT
                    group_name ,
                    group_sequence_number ,
                    batch_group_name,
					@ps_parameter
            FROM    etl.dbo.etl_controller
            WHERE   batch_group_name = @batch_group_name
                    AND parameter = @ps_parameter 
            ORDER BY group_sequence_number

