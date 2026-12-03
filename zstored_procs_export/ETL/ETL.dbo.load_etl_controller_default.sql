-- Database: ETL
-- Schema: dbo
-- Procedure: load_etl_controller_default



CREATE PROCEDURE [dbo].[load_etl_controller_default]
(
@ps_source_name varchar(50),
@ps_process_name varchar(100),
@ps_source_table varchar(75),
@ps_destination_table varchar(75),
@ps_process_type VARCHAR(50)
)
AS
BEGIN
DECLARE 
	@vs_group_name varchar(50)
	
	SET @vs_group_name = UPPER(@ps_source_name) + '_temp_group_name'
	
INSERT INTO etl_controller
        ( group_name ,
		  group_sequence_number,
          process_name ,
          process_sequence_number,
          process_type,
          data_datetime,
          source_system ,
          source_table ,
          destination_table,
          active           
        )
VALUES  ( 
		@vs_group_name,
		0,
		@ps_process_name,
		0,
		@ps_process_type,
		'1900-01-01',
		@ps_source_name,
		@ps_source_table,
		@ps_destination_table,
		'N'		
        )
        
END
