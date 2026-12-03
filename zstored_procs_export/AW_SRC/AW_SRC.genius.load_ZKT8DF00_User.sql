-- Database: AW_SRC
-- Schema: genius
-- Procedure: load_ZKT8DF00_User

CREATE PROC genius.load_ZKT8DF00_User

/*
-- Author: 			N Reilly
-- Date:			Sep 25 2011 
-- Description: 	Loads AW_SRC.genius.ZKT8DF00_User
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
SET @v_process_name = 'load_ZKT8DF00_User'
SET @v_source_name = 'AW_STG.genius.ZKT8DF00_User'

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

MERGE AW_SRC.genius.ZKT8DF00_User AS T
	USING
	( SELECT DISTINCT s1.T8T8ID , s1.T8T8UN , s1.T8T9UG , s1.T8MABN , s1.T8DPCD , s1.T8T6GC , s1.T8A101 , s1.T8A102 
, s1.T8T8F3 , s1.T8T8F4 , s1.T8T8F5 , s1.T8T8F6 , s1.T8T8F7 , s1.T8T8F8 , s1.T8KMPT , s1.T8NUCD , s1.T8T8P1 , s1.T8T8P2 
, s1.T8T8F1 , s1.T8T8F2 , CASE WHEN s1.CMTLVL IN ( 'I', 'U' ) THEN 'M' ELSE 'D' END AS CMTLVL  , s1.TMSTMP
		FROM AW_STG.genius.ZKT8DF00_User s1 INNER JOIN (SELECT T8T8ID ,MAX(TMSTMP) as TMSTMP FROM AW_STG.genius.ZKT8DF00_User group by T8T8ID  ) as s2 on s1.T8T8ID = s2.T8T8ID AND s1.tmstmp = s2.TMSTMP ) AS S 
ON (T.T8T8ID = S.T8T8ID)
WHEN MATCHED
THEN UPDATE
	SET 
T.T8T8ID = S.T8T8ID , T.T8T8UN = S.T8T8UN , T.T8T9UG = S.T8T9UG , T.T8MABN = S.T8MABN , T.T8DPCD = S.T8DPCD , T.T8T6GC = S.T8T6GC , T.T8A101 = S.T8A101 , T.T8A102 = S.T8A102 
, T.T8T8F3 = S.T8T8F3 , T.T8T8F4 = S.T8T8F4 , T.T8T8F5 = S.T8T8F5 , T.T8T8F6 = S.T8T8F6 , T.T8T8F7 = S.T8T8F7 , T.T8T8F8 = S.T8T8F8 , T.T8KMPT = S.T8KMPT , T.T8NUCD = S.T8NUCD , T.T8T8P1 = S.T8T8P1 , T.T8T8P2 = S.T8T8P2 
, T.T8T8F1 = S.T8T8F1 , T.T8T8F2 = S.T8T8F2 , T.modified_datetime = S.TMSTMP,
T.deleted_from_source = CASE WHEN s.cmtlvl = 'D' THEN 1 ELSE T.deleted_from_source END
WHEN NOT MATCHED BY TARGET 
THEN 
	INSERT 
		(T8T8ID , T8T8UN , T8T9UG , T8MABN , T8DPCD , T8T6GC , T8A101 , T8A102 
, T8T8F3 , T8T8F4 , T8T8F5 , T8T8F6 , T8T8F7 , T8T8F8 , T8KMPT , T8NUCD , T8T8P1 , T8T8P2 
, T8T8F1 , T8T8F2 , TMSTMP)
	VALUES
		(T8T8ID , T8T8UN , T8T9UG , T8MABN , T8DPCD , T8T6GC , T8A101 , T8A102 
, T8T8F3 , T8T8F4 , T8T8F5 , T8T8F6 , T8T8F7 , T8T8F8 , T8KMPT , T8NUCD , T8T8P1 , T8T8P2 
, T8T8F1 , T8T8F2 , S.TMSTMP) ;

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
