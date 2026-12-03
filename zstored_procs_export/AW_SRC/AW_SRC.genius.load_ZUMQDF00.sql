-- Database: AW_SRC
-- Schema: genius
-- Procedure: load_ZUMQDF00

CREATE PROC genius.load_ZUMQDF00

/*
-- Author: 			N Reilly
-- Date:			Sep 25 2011 
-- Description: 	Loads AW_SRC.genius.ZUMQDF00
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
SET @v_process_name = 'load_ZUMQDF00'
SET @v_source_name = 'AW_STG.genius.ZUMQDF00'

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

MERGE AW_SRC.genius.ZUMQDF00 AS T
	USING
	( SELECT DISTINCT s1.MQMIUS , s1.MQEFG1 , s1.MQEFG2 , s1.MQEFG3 , s1.MQEFG4 , s1.MQNRGU , s1.MQMIJJ 
, s1.MQEDDC , s1.MQRCID , s1.MQEDSH , s1.MQEDLN , s1.MQEDH1 , s1.MQEDH2 , s1.MQEFG5 , s1.MQEFG6 , s1.MQEFG7 , s1.MQEFG8 , s1.MQEFG9 , s1.MQEFG0 
, s1.MQLKJB , CASE WHEN s1.CMTLVL IN ( 'I', 'U' ) THEN 'M' ELSE 'D' END AS CMTLVL  , s1.TMSTMP
		FROM AW_STG.genius.ZUMQDF00 s1 INNER JOIN (SELECT MQEDDC ,MAX(TMSTMP) as TMSTMP FROM AW_STG.genius.ZUMQDF00 group by MQEDDC  ) as s2 on s1.MQEDDC = s2.MQEDDC AND s1.tmstmp = s2.TMSTMP ) AS S 
ON (T.MQEDDC = S.MQEDDC)
WHEN MATCHED
THEN UPDATE
	SET 
T.MQMIUS = S.MQMIUS , T.MQEFG1 = S.MQEFG1 , T.MQEFG2 = S.MQEFG2 , T.MQEFG3 = S.MQEFG3 , T.MQEFG4 = S.MQEFG4 , T.MQNRGU = S.MQNRGU , T.MQMIJJ = S.MQMIJJ 
, T.MQEDDC = S.MQEDDC , T.MQRCID = S.MQRCID , T.MQEDSH = S.MQEDSH , T.MQEDLN = S.MQEDLN , T.MQEDH1 = S.MQEDH1 , T.MQEDH2 = S.MQEDH2 , T.MQEFG5 = S.MQEFG5 , T.MQEFG6 = S.MQEFG6 , T.MQEFG7 = S.MQEFG7 , T.MQEFG8 = S.MQEFG8 , T.MQEFG9 = S.MQEFG9 , T.MQEFG0 = S.MQEFG0 
, T.MQLKJB = S.MQLKJB , T.modified_datetime = S.TMSTMP,
T.deleted_from_source = CASE WHEN s.cmtlvl = 'D' THEN 1 ELSE T.deleted_from_source END
WHEN NOT MATCHED BY TARGET 
THEN 
	INSERT 
		(MQMIUS , MQEFG1 , MQEFG2 , MQEFG3 , MQEFG4 , MQNRGU , MQMIJJ 
, MQEDDC , MQRCID , MQEDSH , MQEDLN , MQEDH1 , MQEDH2 , MQEFG5 , MQEFG6 , MQEFG7 , MQEFG8 , MQEFG9 , MQEFG0 
, MQLKJB , TMSTMP)
	VALUES
		(MQMIUS , MQEFG1 , MQEFG2 , MQEFG3 , MQEFG4 , MQNRGU , MQMIJJ 
, MQEDDC , MQRCID , MQEDSH , MQEDLN , MQEDH1 , MQEDH2 , MQEFG5 , MQEFG6 , MQEFG7 , MQEFG8 , MQEFG9 , MQEFG0 
, MQLKJB , S.TMSTMP) ;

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
