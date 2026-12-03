-- Database: AW_SRC
-- Schema: genius
-- Procedure: load_ZUM1DF00

CREATE PROC genius.load_ZUM1DF00

/*
-- Author: 			N Reilly
-- Date:			Sep 25 2011 
-- Description: 	Loads AW_SRC.genius.ZUM1DF00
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
SET @v_process_name = 'load_ZUM1DF00'
SET @v_source_name = 'AW_STG.genius.ZUM1DF00'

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

MERGE AW_SRC.genius.ZUM1DF00 AS T
	USING
	( SELECT DISTINCT s1.M1E0CD , s1.M1E2CD , s1.M1EDSG , s1.M1SS1F , s1.M1SS2F , s1.M1SS3F , s1.M1SS4F , s1.M1SS5F , s1.M1SS6F , s1.M1SS7F 
, s1.M1SS8F , s1.M1SS9F , s1.M1SS0F , CASE WHEN s1.CMTLVL IN ( 'I', 'U' ) THEN 'M' ELSE 'D' END AS CMTLVL  , s1.TMSTMP
		FROM AW_STG.genius.ZUM1DF00 s1 INNER JOIN (SELECT M1E0CD , M1E2CD ,MAX(TMSTMP) as TMSTMP FROM AW_STG.genius.ZUM1DF00 group by M1E0CD , M1E2CD  ) as s2 on s1.M1E0CD = s2.M1E0CD AND s1.M1E2CD = s2.M1E2CD AND s1.tmstmp = s2.TMSTMP ) AS S 
ON (T.M1E0CD = S.M1E0CD AND T.M1E2CD = S.M1E2CD)
WHEN MATCHED
THEN UPDATE
	SET 
T.M1E0CD = S.M1E0CD , T.M1E2CD = S.M1E2CD , T.M1EDSG = S.M1EDSG , T.M1SS1F = S.M1SS1F , T.M1SS2F = S.M1SS2F , T.M1SS3F = S.M1SS3F , T.M1SS4F = S.M1SS4F , T.M1SS5F = S.M1SS5F , T.M1SS6F = S.M1SS6F , T.M1SS7F = S.M1SS7F 
, T.M1SS8F = S.M1SS8F , T.M1SS9F = S.M1SS9F , T.M1SS0F = S.M1SS0F , T.modified_datetime = S.TMSTMP,
T.deleted_from_source = CASE WHEN s.cmtlvl = 'D' THEN 1 ELSE T.deleted_from_source END
WHEN NOT MATCHED BY TARGET 
THEN 
	INSERT 
		(M1E0CD , M1E2CD , M1EDSG , M1SS1F , M1SS2F , M1SS3F , M1SS4F , M1SS5F , M1SS6F , M1SS7F 
, M1SS8F , M1SS9F , M1SS0F , TMSTMP)
	VALUES
		(M1E0CD , M1E2CD , M1EDSG , M1SS1F , M1SS2F , M1SS3F , M1SS4F , M1SS5F , M1SS6F , M1SS7F 
, M1SS8F , M1SS9F , M1SS0F , S.TMSTMP) ;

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
