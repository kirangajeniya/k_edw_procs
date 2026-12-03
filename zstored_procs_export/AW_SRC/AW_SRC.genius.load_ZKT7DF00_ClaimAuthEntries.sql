-- Database: AW_SRC
-- Schema: genius
-- Procedure: load_ZKT7DF00_ClaimAuthEntries

CREATE PROC genius.load_ZKT7DF00_ClaimAuthEntries

/*
-- Author: 			N Reilly
-- Date:			Sep 25 2011 
-- Description: 	Loads AW_SRC.genius.ZKT7DF00_ClaimAuthEntries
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
SET @v_process_name = 'load_ZKT7DF00_ClaimAuthEntries'
SET @v_source_name = 'AW_STG.genius.ZKT7DF00_ClaimAuthEntries'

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

MERGE AW_SRC.genius.ZKT7DF00_ClaimAuthEntries AS T
	USING
	( SELECT DISTINCT s1.T7T7F3 , s1.T7T7F4 , s1.T7T7F2 , s1.T7TAPU , s1.T7TAJA , s1.T7TAJB , s1.T7FANO , s1.T7FBCD , s1.T7F3CD , s1.T7WDJM , s1.T7DJD1 
, s1.T7ETIM , s1.T7T8ID , s1.T7JOBN , s1.T7T7F1 , CASE WHEN s1.CMTLVL IN ( 'I', 'U' ) THEN 'M' ELSE 'D' END AS CMTLVL  , s1.TMSTMP
		FROM AW_STG.genius.ZKT7DF00_ClaimAuthEntries s1 INNER JOIN (SELECT T7TAPU ,MAX(TMSTMP) as TMSTMP FROM AW_STG.genius.ZKT7DF00_ClaimAuthEntries group by T7TAPU  ) as s2 on s1.T7TAPU = s2.T7TAPU AND s1.tmstmp = s2.TMSTMP ) AS S 
ON (T.T7TAPU = S.T7TAPU)
WHEN MATCHED
THEN UPDATE
	SET 
T.T7T7F3 = S.T7T7F3 , T.T7T7F4 = S.T7T7F4 , T.T7T7F2 = S.T7T7F2 , T.T7TAPU = S.T7TAPU , T.T7TAJA = S.T7TAJA , T.T7TAJB = S.T7TAJB , T.T7FANO = S.T7FANO , T.T7FBCD = S.T7FBCD , T.T7F3CD = S.T7F3CD , T.T7WDJM = S.T7WDJM , T.T7DJD1 = S.T7DJD1 
, T.T7ETIM = S.T7ETIM , T.T7T8ID = S.T7T8ID , T.T7JOBN = S.T7JOBN , T.T7T7F1 = S.T7T7F1 , T.modified_datetime = S.TMSTMP,
T.deleted_from_source = CASE WHEN s.cmtlvl = 'D' THEN 1 ELSE T.deleted_from_source END
WHEN NOT MATCHED BY TARGET 
THEN 
	INSERT 
		(T7T7F3 , T7T7F4 , T7T7F2 , T7TAPU , T7TAJA , T7TAJB , T7FANO , T7FBCD , T7F3CD , T7WDJM , T7DJD1 
, T7ETIM , T7T8ID , T7JOBN , T7T7F1 , TMSTMP)
	VALUES
		(T7T7F3 , T7T7F4 , T7T7F2 , T7TAPU , T7TAJA , T7TAJB , T7FANO , T7FBCD , T7F3CD , T7WDJM , T7DJD1 
, T7ETIM , T7T8ID , T7JOBN , T7T7F1 , S.TMSTMP) ;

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
