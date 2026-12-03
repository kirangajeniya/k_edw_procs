-- Database: AW_SRC
-- Schema: genius
-- Procedure: load_ZURIDF00_RIAttachment

CREATE PROC genius.load_ZURIDF00_RIAttachment

/*
-- Author: 			N Reilly
-- Date:			Sep 25 2011 
-- Description: 	Loads AW_SRC.genius.ZURIDF00_RIAttachment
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
SET @v_process_name = 'load_ZURIDF00_RIAttachment'
SET @v_source_name = 'AW_STG.genius.ZURIDF00_RIAttachment'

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

MERGE AW_SRC.genius.ZURIDF00_RIAttachment AS T
	USING
	( SELECT DISTINCT s1.RIRIF1 , s1.RIRIF2 , s1.RIRKRS , s1.RIRIMI , s1.RIRIFC , s1.RIRINS , s1.RISDSQ , s1.RICVSQ 
, s1.RIRIMN , s1.RIRIMS , s1.RIRISS , s1.RIRIEN , s1.RIRIGN , s1.RICLSQ , s1.RIRICP , s1.RIRIDT , s1.RIRIED , s1.RIRICQ 
, s1.RIMANU , s1.RIMASE , s1.RIRIAQ , CASE WHEN s1.CMTLVL IN ( 'I', 'U' ) THEN 'M' ELSE 'D' END AS CMTLVL  , s1.TMSTMP
		FROM AW_STG.genius.ZURIDF00_RIAttachment s1 INNER JOIN (SELECT RIMANU , RIMASE , RIRIAQ ,MAX(TMSTMP) as TMSTMP FROM AW_STG.genius.ZURIDF00_RIAttachment group by RIMANU , RIMASE , RIRIAQ  ) as s2 on s1.RIMANU = s2.RIMANU AND s1.RIMASE = s2.RIMASE AND s1.RIRIAQ = s2.RIRIAQ AND s1.tmstmp = s2.TMSTMP ) AS S 
ON (T.RIMANU = S.RIMANU AND T.RIMASE = S.RIMASE AND T.RIRIAQ = S.RIRIAQ)
WHEN MATCHED
THEN UPDATE
	SET 
T.RIRIF1 = S.RIRIF1 , T.RIRIF2 = S.RIRIF2 , T.RIRKRS = S.RIRKRS , T.RIRIMI = S.RIRIMI , T.RIRIFC = S.RIRIFC , T.RIRINS = S.RIRINS , T.RISDSQ = S.RISDSQ , T.RICVSQ = S.RICVSQ 
, T.RIRIMN = S.RIRIMN , T.RIRIMS = S.RIRIMS , T.RIRISS = S.RIRISS , T.RIRIEN = S.RIRIEN , T.RIRIGN = S.RIRIGN , T.RICLSQ = S.RICLSQ , T.RIRICP = S.RIRICP , T.RIRIDT = S.RIRIDT , T.RIRIED = S.RIRIED , T.RIRICQ = S.RIRICQ 
, T.RIMANU = S.RIMANU , T.RIMASE = S.RIMASE , T.RIRIAQ = S.RIRIAQ , T.modified_datetime = S.TMSTMP,
T.deleted_from_source = CASE WHEN s.cmtlvl = 'D' THEN 1 ELSE T.deleted_from_source END
WHEN NOT MATCHED BY TARGET 
THEN 
	INSERT 
		(RIRIF1 , RIRIF2 , RIRKRS , RIRIMI , RIRIFC , RIRINS , RISDSQ , RICVSQ 
, RIRIMN , RIRIMS , RIRISS , RIRIEN , RIRIGN , RICLSQ , RIRICP , RIRIDT , RIRIED , RIRICQ 
, RIMANU , RIMASE , RIRIAQ , TMSTMP)
	VALUES
		(RIRIF1 , RIRIF2 , RIRKRS , RIRIMI , RIRIFC , RIRINS , RISDSQ , RICVSQ 
, RIRIMN , RIRIMS , RIRISS , RIRIEN , RIRIGN , RICLSQ , RIRICP , RIRIDT , RIRIED , RIRICQ 
, RIMANU , RIMASE , RIRIAQ , S.TMSTMP) ;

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
