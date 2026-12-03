-- Database: AW_SRC
-- Schema: genius
-- Procedure: load_ZUIEDF00


create PROC [genius].[load_ZUIEDF00]

/*
-- Author: 			rmm
-- Date:			4/2/12
-- Description: 	Loads AW_SRC.genius.ZUIEDF00
*/

AS

SET NOCOUNT ON
SET XACT_ABORT ON

DECLARE @v_process_name VARCHAR(100) ,
@v_source_name VARCHAR(75) ,
@v_last_processed_event_id BIGINT ,
@v_max_event_id BIGINT ,
@v_checkpoint BIGINT ,
@v_process_start_datetime DATETIME ,
@v_process_end_datetime DATETIME ,
@v_rows_processed BIGINT ,
@v_data_datetime DATETIME ,
@v_user_message VARCHAR(8000) ,
@v_error INT ,
@v_error_severity INT ,
@v_error_state INT 

SET @v_error = 0
SET @v_process_name = 'load_ZUIEDF00'
SET @v_source_name = 'AW_STG.genius.ZUIEDF00'

SET @v_rows_processed = 0
SET @v_process_start_datetime = CURRENT_TIMESTAMP

SELECT  @v_max_event_id = max_processed_event_id
FROM    etl.dbo.etl_controller
WHERE   process_name = @v_process_name

SELECT  @v_data_datetime = data_datetime
FROM    etl.dbo.etl_controller
WHERE   destination_table = @v_source_name

BEGIN TRY
BEGIN TRANSACTION


MERGE AW_SRC.genius.ZUIEDF00 AS T
	USING
	( SELECT DISTINCT s1.IEMANU, s1.IEMASE, s1.IEIESG, s1.IER1PR, s1.IEIEPT, s1.IEIEF1, s1.IEIEF2, s1.IEIEF3, s1.IEIEF4, s1.CMTLVL, s1.RECSTS, s1.TMSTMP
		FROM AW_STG.genius.ZUIEDF00 s1 INNER JOIN (SELECT IEMANU, IEMASE, IEIESG  ,MAX(TMSTMP) as TMSTMP FROM AW_STG.genius.ZUIEDF00 group by IEMANU, IEMASE, IEIESG  ) as s2 on s1.IEMANU = s2.IEMANU AND s1.IEMASE = s2.IEMASE AND s1.IEIESG = s2.IEIESG AND s1.tmstmp = s2.TMSTMP ) AS S 
ON (T.IEMANU = S.IEMANU AND T.IEMASE = S.IEMASE AND T.IEIESG = S.IEIESG)
WHEN MATCHED
THEN UPDATE
	SET 
T.IEMANU = S.IEMANU 
, T.IEMASE = S.IEMASE 
, T.IEIESG = S.IEIESG 
, T.IER1PR = S.IER1PR 
, T.IEIEPT = S.IEIEPT 
, T.IEIEF1 = S.IEIEF1 
, T.IEIEF2 = S.IEIEF2 
, T.IEIEF3 = S.IEIEF3 
, T.IEIEF4 = S.IEIEF4 
, T.CMTLVL = S.CMTLVL 
, T.RECSTS = S.RECSTS 
, T.modified_datetime = S.TMSTMP,
T.deleted_from_source = CASE WHEN s.cmtlvl = 'D' THEN 1 ELSE T.deleted_from_source END
WHEN NOT MATCHED BY TARGET 
THEN 
	INSERT 
		( IEMANU, IEMASE, IEIESG, IER1PR, IEIEPT, IEIEF1, IEIEF2, IEIEF3, IEIEF4, CMTLVL, RECSTS , TMSTMP)
	VALUES
		(IEMANU, IEMASE, IEIESG, IER1PR, IEIEPT, IEIEF1, IEIEF2, IEIEF3, IEIEF4, CMTLVL, RECSTS , S.TMSTMP) ;


/*Collect values for the etl_contoller:*/
SET @v_rows_processed = ROWCOUNT_BIG()
SET @v_last_processed_event_id = ISNULL(SCOPE_IDENTITY(),@v_last_processed_event_id )

SET @v_process_end_datetime = CURRENT_TIMESTAMP

SELECT  @v_max_event_id = ISNULL(@v_last_processed_event_id,
	@v_max_event_id)


/*Update etl_controller:*/
EXEC etl.dbo.update_etl_controller @ps_process_name = @v_process_name,
	@pn_rows_processed = @v_rows_processed,
	@pdt_data_datetime = @v_data_datetime,
	@pdt_process_start_datetime = @v_process_start_datetime,
	@pdt_process_end_datetime = @v_process_end_datetime,
	@pn_error_number = @v_error, @ps_comment = NULL,
	@pn_max_processed_event_id = @v_max_event_id	

	COMMIT TRANSACTION
END TRY
BEGIN CATCH
	IF @@TRANCOUNT > 0
	ROLLBACK TRANSACTION ;

/*Update etl_controller:*/
	SET @v_process_end_datetime = CURRENT_TIMESTAMP
	SET @v_error = ERROR_NUMBER()
	SET @v_error_severity = ERROR_SEVERITY() ;
	SET @v_error_state = ERROR_STATE() ;

SET @v_user_message = 'Error: Loading '  + @v_process_name
	+ ' data between event range '
	+ ISNULL(CAST(@v_data_datetime AS VARCHAR), 'NULL') + ' and '
	+ ISNULL(CAST(@v_process_end_datetime AS VARCHAR), 'NULL') + ' .'

EXEC etl.dbo.update_etl_controller @ps_process_name = @v_process_name,
	@pn_rows_processed = @v_rows_processed,
	@pdt_process_start_datetime = @v_process_start_datetime,
	@pdt_data_datetime = @v_data_datetime,
	@pdt_process_end_datetime = @v_process_end_datetime,
	@pn_error_number = @v_error, @ps_comment = @v_user_message,
	@pn_max_processed_event_id = @v_max_event_id

/*Log error in error_log table */
	EXEC etl.dbo.insert_error_log @process_name = @v_process_name,
		@user_message = @v_user_message, @status = 0,
		@remedy = 'Contact DB-DW'

/*Raise error to SQL Agent*/
	SET @v_user_message = @v_user_message + ERROR_MESSAGE() ;
	RAISERROR ( @v_user_message, @v_error_severity, @v_error_state )

END CATCH

