-- Database: AW_SRC
-- Schema: genius
-- Procedure: load_ZUMKDF00

CREATE PROC genius.load_ZUMKDF00

/*
-- Author: 			N Reilly
-- Date:			Sep 25 2011 
-- Description: 	Loads AW_SRC.genius.ZUMKDF00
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
SET @v_process_name = 'load_ZUMKDF00'
SET @v_source_name = 'AW_STG.genius.ZUMKDF00'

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

MERGE AW_SRC.genius.ZUMKDF00 AS T
	USING
	( SELECT DISTINCT s1.MKFMMN , s1.MKFMMS , s1.MKTMMN , s1.MKTMMS , s1.MKMLKT , s1.MKMLTT , s1.MKMLF7 , s1.MKMLF8 , s1.MKMLF9 , s1.MKMLF1 , s1.MKMLF2 , s1.MKMLF3 , s1.MKMLF4 
, s1.MKMLF5 , s1.MKMLF6 , CASE WHEN s1.CMTLVL IN ( 'I', 'U' ) THEN 'M' ELSE 'D' END AS CMTLVL  , s1.TMSTMP
		FROM AW_STG.genius.ZUMKDF00 s1 INNER JOIN (SELECT MKFMMN , MKFMMS , MKTMMN ,MAX(TMSTMP) as TMSTMP FROM AW_STG.genius.ZUMKDF00 group by MKFMMN , MKFMMS , MKTMMN  ) as s2 on s1.MKFMMN = s2.MKFMMN AND s1.MKFMMS = s2.MKFMMS AND s1.MKTMMN = s2.MKTMMN AND s1.tmstmp = s2.TMSTMP ) AS S 
ON (T.MKFMMN = S.MKFMMN AND T.MKFMMS = S.MKFMMS AND T.MKTMMN = S.MKTMMN)
WHEN MATCHED
THEN UPDATE
	SET 
T.MKFMMN = S.MKFMMN , T.MKFMMS = S.MKFMMS , T.MKTMMN = S.MKTMMN , T.MKTMMS = S.MKTMMS , T.MKMLKT = S.MKMLKT , T.MKMLTT = S.MKMLTT , T.MKMLF7 = S.MKMLF7 , T.MKMLF8 = S.MKMLF8 , T.MKMLF9 = S.MKMLF9 , T.MKMLF1 = S.MKMLF1 , T.MKMLF2 = S.MKMLF2 , T.MKMLF3 = S.MKMLF3 , T.MKMLF4 = S.MKMLF4 
, T.MKMLF5 = S.MKMLF5 , T.MKMLF6 = S.MKMLF6 , T.modified_datetime = S.TMSTMP,
T.deleted_from_source = CASE WHEN s.cmtlvl = 'D' THEN 1 ELSE T.deleted_from_source END
WHEN NOT MATCHED BY TARGET 
THEN 
	INSERT 
		(MKFMMN , MKFMMS , MKTMMN , MKTMMS , MKMLKT , MKMLTT , MKMLF7 , MKMLF8 , MKMLF9 , MKMLF1 , MKMLF2 , MKMLF3 , MKMLF4 
, MKMLF5 , MKMLF6 , TMSTMP)
	VALUES
		(MKFMMN , MKFMMS , MKTMMN , MKTMMS , MKMLKT , MKMLTT , MKMLF7 , MKMLF8 , MKMLF9 , MKMLF1 , MKMLF2 , MKMLF3 , MKMLF4 
, MKMLF5 , MKMLF6 , S.TMSTMP) ;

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
