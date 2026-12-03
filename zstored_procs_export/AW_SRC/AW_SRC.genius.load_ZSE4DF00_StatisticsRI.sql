-- Database: AW_SRC
-- Schema: genius
-- Procedure: load_ZSE4DF00_StatisticsRI

CREATE PROC genius.load_ZSE4DF00_StatisticsRI

/*
-- Author: 			N Reilly
-- Date:			Sep 25 2011 
-- Description: 	Loads AW_SRC.genius.ZSE4DF00_StatisticsRI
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
SET @v_process_name = 'load_ZSE4DF00_StatisticsRI'
SET @v_source_name = 'AW_STG.genius.ZSE4DF00_StatisticsRI'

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

MERGE AW_SRC.genius.ZSE4DF00_StatisticsRI AS T
	USING
	( SELECT DISTINCT s1.E4E0CD , s1.E4E2CD , s1.E4E4CD , s1.E4RIMN , s1.E4RIMS , s1.E4RISS , s1.E4RIFC , s1.E4SSRI , s1.E4E4F1 , s1.E4E4F8 , s1.E4E4F2 
, s1.E4E4F3 , s1.E4E4F4 , s1.E4E4F5 , s1.E4E4F6 , s1.E4E4F7 , CASE WHEN s1.CMTLVL IN ( 'I', 'U' ) THEN 'M' ELSE 'D' END AS CMTLVL  , s1.TMSTMP
		FROM AW_STG.genius.ZSE4DF00_StatisticsRI s1 INNER JOIN (SELECT E4E0CD , E4E2CD , E4E4CD ,MAX(TMSTMP) as TMSTMP FROM AW_STG.genius.ZSE4DF00_StatisticsRI group by E4E0CD , E4E2CD , E4E4CD  ) as s2 on s1.E4E0CD = s2.E4E0CD AND s1.E4E2CD = s2.E4E2CD AND s1.E4E4CD = s2.E4E4CD AND s1.tmstmp = s2.TMSTMP ) AS S 
ON (T.E4E0CD = S.E4E0CD AND T.E4E2CD = S.E4E2CD AND T.E4E4CD = S.E4E4CD)
WHEN MATCHED
THEN UPDATE
	SET 
T.E4E0CD = S.E4E0CD , T.E4E2CD = S.E4E2CD , T.E4E4CD = S.E4E4CD , T.E4RIMN = S.E4RIMN , T.E4RIMS = S.E4RIMS , T.E4RISS = S.E4RISS , T.E4RIFC = S.E4RIFC , T.E4SSRI = S.E4SSRI , T.E4E4F1 = S.E4E4F1 , T.E4E4F8 = S.E4E4F8 , T.E4E4F2 = S.E4E4F2 
, T.E4E4F3 = S.E4E4F3 , T.E4E4F4 = S.E4E4F4 , T.E4E4F5 = S.E4E4F5 , T.E4E4F6 = S.E4E4F6 , T.E4E4F7 = S.E4E4F7 , T.modified_datetime = S.TMSTMP,
T.deleted_from_source = CASE WHEN s.cmtlvl = 'D' THEN 1 ELSE T.deleted_from_source END
WHEN NOT MATCHED BY TARGET 
THEN 
	INSERT 
		(E4E0CD , E4E2CD , E4E4CD , E4RIMN , E4RIMS , E4RISS , E4RIFC , E4SSRI , E4E4F1 , E4E4F8 , E4E4F2 
, E4E4F3 , E4E4F4 , E4E4F5 , E4E4F6 , E4E4F7 , TMSTMP)
	VALUES
		(E4E0CD , E4E2CD , E4E4CD , E4RIMN , E4RIMS , E4RISS , E4RIFC , E4SSRI , E4E4F1 , E4E4F8 , E4E4F2 
, E4E4F3 , E4E4F4 , E4E4F5 , E4E4F6 , E4E4F7 , S.TMSTMP) ;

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
