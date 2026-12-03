-- Database: ETL
-- Schema: dbo
-- Procedure: etl_batch_close


CREATE PROCEDURE [dbo].[etl_batch_close]
	-- Add the parameters for the stored procedure here
    @ps_process_name NVARCHAR(100) = NULL ,
    @ps_group_name NVARCHAR(50) = NULL ,
    @ps_batch_group_name VARCHAR(100) ,
    @ps_parameter VARCHAR(100)
AS 
    BEGIN

        SET NOCOUNT ON;
	
        DECLARE @vi_batch_key INT 
        DECLARE @vs_group_name NVARCHAR(50) = @ps_group_name
        DECLARE @vs_group_sequence_number INT
	
        SELECT  @vi_batch_key = MAX(batch_key)
        FROM    [ETL].[dbo].[etl_group_batches]
        WHERE   parameter = @ps_parameter   
	
        IF ( @vi_batch_key IS NOT NULL ) 
            BEGIN
                SET @vi_batch_key = @vi_batch_key + 1
            END
        IF ( @vi_batch_key IS NULL ) 
            BEGIN
                SET @vi_batch_key = 1
            END		
	
	-- Close batch on error
        IF ( @ps_process_name IS NOT NULL
             AND @ps_group_name IS NULL
           ) 
            BEGIN
	
                SELECT  @vs_group_name = group_name
                FROM    [ETL].[dbo].[etl_controller]
                WHERE   process_name = @ps_process_name
                        AND parameter = @ps_parameter
		
                UPDATE  [ETL].[dbo].[etl_group_batches]
                SET     failed = 1 ,
                        end_datetime = GETDATE()
                WHERE   group_name = @vs_group_name
                        AND batch_key IS NULL
                        AND parameter = @ps_parameter      
		
            END
	
	-- Close the batch group
        IF ( @ps_process_name IS NULL
             AND @ps_group_name IS NOT NULL
           ) 
            BEGIN
	
                UPDATE  [ETL].[dbo].[etl_group_batches]
                SET     end_datetime = GETDATE() ,
                        failed = 0
                WHERE   group_name = @vs_group_name
                        AND batch_key IS NULL
                        AND start_datetime IS NOT NULL
                        AND failed IS NULL
                        AND parameter = @ps_parameter   
		
            END
	
	-- Close the full batch
        IF ( @ps_process_name IS NULL
             AND @ps_group_name IS NULL
             AND @ps_batch_group_name IS NOT NULL
           ) 
            BEGIN
				
				SELECT  @vi_batch_key = MAX(batch_key)
				FROM    [ETL].[dbo].[etl_group_batches]
        
                UPDATE  [ETL].[dbo].[etl_group_batches]
                SET     batch_key = @vi_batch_key + 1
                WHERE   batch_group_name = @ps_batch_group_name
                        AND batch_key IS NULL
                        AND parameter = @ps_parameter         
		
            END
	

    END
    