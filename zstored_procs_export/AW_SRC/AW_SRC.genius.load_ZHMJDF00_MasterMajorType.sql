-- Database: AW_SRC
-- Schema: genius
-- Procedure: load_ZHMJDF00_MasterMajorType

CREATE PROC genius.load_ZHMJDF00_MasterMajorType

/*
-- Author: 			N Reilly
-- Date:			Sep 25 2011 
-- Description: 	Loads AW_SRC.genius.ZHMJDF00_MasterMajorType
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
SET @v_process_name = 'load_ZHMJDF00_MasterMajorType'
SET @v_source_name = 'AW_STG.genius.ZHMJDF00_MasterMajorType'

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

MERGE AW_SRC.genius.ZHMJDF00_MasterMajorType AS T
	USING
	( SELECT DISTINCT s1.MJMJCD , s1.MJUSQ5 , s1.MJRCID , s1.MJMJDS , s1.MJMJSD , s1.MJMJC1 , s1.MJMJC2 , s1.MJMAIT , s1.MJMJF1 , s1.MJMJF2 
, s1.MJMJF3 , s1.MJMJF4 , CASE WHEN s1.CMTLVL IN ( 'I', 'U' ) THEN 'M' ELSE 'D' END AS CMTLVL  , s1.TMSTMP
		FROM AW_STG.genius.ZHMJDF00_MasterMajorType s1 INNER JOIN (SELECT MJMJCD ,MAX(TMSTMP) as TMSTMP FROM AW_STG.genius.ZHMJDF00_MasterMajorType group by MJMJCD  ) as s2 on s1.MJMJCD = s2.MJMJCD AND s1.tmstmp = s2.TMSTMP ) AS S 
ON (T.MJMJCD = S.MJMJCD)
WHEN MATCHED
THEN UPDATE
	SET 
T.MJMJCD = S.MJMJCD , T.MJUSQ5 = S.MJUSQ5 , T.MJRCID = S.MJRCID , T.MJMJDS = S.MJMJDS , T.MJMJSD = S.MJMJSD , T.MJMJC1 = S.MJMJC1 , T.MJMJC2 = S.MJMJC2 , T.MJMAIT = S.MJMAIT , T.MJMJF1 = S.MJMJF1 , T.MJMJF2 = S.MJMJF2 
, T.MJMJF3 = S.MJMJF3 , T.MJMJF4 = S.MJMJF4 , T.modified_datetime = S.TMSTMP,
T.deleted_from_source = CASE WHEN s.cmtlvl = 'D' THEN 1 ELSE T.deleted_from_source END
WHEN NOT MATCHED BY TARGET 
THEN 
	INSERT 
		(MJMJCD , MJUSQ5 , MJRCID , MJMJDS , MJMJSD , MJMJC1 , MJMJC2 , MJMAIT , MJMJF1 , MJMJF2 
, MJMJF3 , MJMJF4 , TMSTMP)
	VALUES
		(MJMJCD , MJUSQ5 , MJRCID , MJMJDS , MJMJSD , MJMJC1 , MJMJC2 , MJMAIT , MJMJF1 , MJMJF2 
, MJMJF3 , MJMJF4 , S.TMSTMP) ;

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
