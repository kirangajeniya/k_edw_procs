-- Database: AW_SRC
-- Schema: genius
-- Procedure: load_ZNNNDF00_NameToName

CREATE PROC genius.load_ZNNNDF00_NameToName

/*
-- Author: 			N Reilly
-- Date:			Sep 25 2011 
-- Description: 	Loads AW_SRC.genius.ZNNNDF00_NameToName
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
SET @v_process_name = 'load_ZNNNDF00_NameToName'
SET @v_source_name = 'AW_STG.genius.ZNNNDF00_NameToName'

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

MERGE AW_SRC.genius.ZNNNDF00_NameToName AS T
	USING
	( SELECT DISTINCT s1.NNSRPC , s1.NNRLSD , s1.NNRLED , s1.NNRLCD , s1.NNNACD , s1.NNNAC@ , s1.NNRNCD , s1.NNRLMS , s1.NNRL01 , s1.NNRL02 
, s1.NNRL03 , s1.NNRL04 , s1.NNRL05 , CASE WHEN s1.CMTLVL IN ( 'I', 'U' ) THEN 'M' ELSE 'D' END AS CMTLVL  , s1.TMSTMP
		FROM AW_STG.genius.ZNNNDF00_NameToName s1 INNER JOIN (SELECT NNNACD , NNNAC@ , NNRNCD ,MAX(TMSTMP) as TMSTMP FROM AW_STG.genius.ZNNNDF00_NameToName group by NNNACD , NNNAC@ , NNRNCD  ) as s2 on s1.NNNACD = s2.NNNACD AND s1.NNNAC@ = s2.NNNAC@ AND s1.NNRNCD = s2.NNRNCD AND s1.tmstmp = s2.TMSTMP ) AS S 
ON (T.NNNACD = S.NNNACD AND T.NNNAC@ = S.NNNAC@ AND T.NNRNCD = S.NNRNCD)
WHEN MATCHED
THEN UPDATE
	SET 
T.NNSRPC = S.NNSRPC , T.NNRLSD = S.NNRLSD , T.NNRLED = S.NNRLED , T.NNRLCD = S.NNRLCD , T.NNNACD = S.NNNACD , T.NNNAC@ = S.NNNAC@ , T.NNRNCD = S.NNRNCD , T.NNRLMS = S.NNRLMS , T.NNRL01 = S.NNRL01 , T.NNRL02 = S.NNRL02 
, T.NNRL03 = S.NNRL03 , T.NNRL04 = S.NNRL04 , T.NNRL05 = S.NNRL05 , T.modified_datetime = S.TMSTMP,
T.deleted_from_source = CASE WHEN s.cmtlvl = 'D' THEN 1 ELSE T.deleted_from_source END
WHEN NOT MATCHED BY TARGET 
THEN 
	INSERT 
		(NNSRPC , NNRLSD , NNRLED , NNRLCD , NNNACD , NNNAC@ , NNRNCD , NNRLMS , NNRL01 , NNRL02 
, NNRL03 , NNRL04 , NNRL05 , TMSTMP)
	VALUES
		(NNSRPC , NNRLSD , NNRLED , NNRLCD , NNNACD , NNNAC@ , NNRNCD , NNRLMS , NNRL01 , NNRL02 
, NNRL03 , NNRL04 , NNRL05 , S.TMSTMP) ;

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
