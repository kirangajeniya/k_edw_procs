-- Database: ETL
-- Schema: dbo
-- Procedure: update_etl_controller_monitor


CREATE PROCEDURE [dbo].[update_etl_controller_monitor]
    @ps_process_name			VARCHAR(100) ,  
    @pdt_data_datetime			DATETIME = NULL ,  
    @pdt_process_start_datetime DATETIME ,  
    @pdt_process_end_datetime	DATETIME ,  
    @pn_max_external_event_id	BIGINT = NULL ,  
    @pn_rows_processed			BIGINT ,  
    @pn_error_number			INT ,  
    @ps_comment					NVARCHAR(800) ,  
    @pn_max_processed_event_id	BIGINT  ,
    @ps_parameter				VARCHAR(50) = NULL
AS
/*****************************************************************************
            **   Name:		dbo.update_etl_controller_monitor
            **   Desc:		Post build fixes
            **   Tables:	Multiple
            **               
            **
            **    Date:		    Author:             Description:
            **    ----------    ------------        ----------------------------
            **    2024-11-04    Yevhen Demchuk      Created
 ******************************************************************************/
BEGIN  
	SET NOCOUNT ON  

	DECLARE @v_rows_processed INT 

	UPDATE  dbo.etl_controller_monitor
	SET     data_datetime                   =  ISNULL(@pdt_data_datetime, data_datetime) ,
			rows_processed                  =  @pn_rows_processed ,
			process_start_datetime          =  @pdt_process_start_datetime ,
			process_end_datetime            =  @pdt_process_end_datetime ,
			max_processed_external_event_id =  @pn_max_external_event_id ,
			error_number                    =  @pn_error_number ,
			comment                         =  @ps_comment ,
			max_processed_event_id          =  @pn_max_processed_event_id,
			is_running                      =  0
	WHERE   process_name = @ps_process_name
			AND ( parameter = @ps_parameter
				  OR parameter is NULL
				  OR parameter = ''
				) 
	
	SET @v_rows_processed = ROWCOUNT_BIG()
	-- Check to see if something was updated
	IF @v_rows_processed = 0
	BEGIN
		INSERT dbo.etl_controller_monitor
		(
		group_name,							group_sequence_number,
		process_name,						process_sequence_number,
		process_type,						source_system,
		source_database,					source_table,
		destination_database,				destination_table,
		data_datetime,						max_processed_event_id,
		max_processed_external_event_id,	rows_processed,
		process_start_datetime,				process_end_datetime,
		error_number,						comment,
		active,								parameter,
		is_parameterized,					is_active,
		is_running,							batch_group_name
		)
		VALUES
		(
		'AutoRegistered',					0,
		@ps_process_name,					0,
		'AUTO',								'AUTO',
		'AUTO',								'AUTO',
		'AUTO',								'AUTO',
		@pdt_data_datetime,					NULL,/*max_processed_event_id*/
		NULL,/*max_processed_event_id*/		@pn_rows_processed,
		@pdt_process_start_datetime,		@pdt_process_end_datetime,
		@pn_error_number,					@ps_comment,
		'N', /*active*/						@ps_parameter,
		NULL,/*is_parameterized*/			0,  /*is_active*/
		0,   /*is_running*/					NULL/*batch_group_name*/
		)
	END
END  
