-- Database: AW_SRC
-- Schema: genius
-- Procedure: load_ZKSEDF00

CREATE PROC genius.load_ZKSEDF00

/*
-- Author: 			N Reilly
-- Date:			Sep 25 2011 
-- Description: 	Loads AW_SRC.genius.ZKSEDF00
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
SET @v_process_name = 'load_ZKSEDF00'
SET @v_source_name = 'AW_STG.genius.ZKSEDF00'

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

MERGE AW_SRC.genius.ZKSEDF00 AS T
	USING
	( SELECT DISTINCT s1.SECS1F , s1.SECE9C , s1.SECE0C , s1.SECE3C 
, s1.SECS4C , s1.SECS5C , s1.SECE6C , s1.SECE7C , s1.SECE8C , s1.SECS2F , s1.SECS3F 
, s1.SECS4F , s1.SECS5F , s1.SECE1C , s1.SECE2C , s1.SEFANO , s1.SEFBCD , s1.SECS1D , s1.SECS2D , s1.SECS3D , s1.SECS4D , s1.SECS5D , s1.SECS1N , s1.SECS2N , s1.SECS3N 
, s1.SECS4N , s1.SECS5N , s1.SECSA1 , s1.SECSA3 , s1.SECSA4 , s1.SECSCN , s1.SECSHN , CASE WHEN s1.CMTLVL IN ( 'I', 'U' ) THEN 'M' ELSE 'D' END AS CMTLVL  , s1.TMSTMP
		FROM AW_STG.genius.ZKSEDF00 s1 INNER JOIN (SELECT SEFANO , SEFBCD ,MAX(TMSTMP) as TMSTMP FROM AW_STG.genius.ZKSEDF00 group by SEFANO , SEFBCD  ) as s2 on s1.SEFANO = s2.SEFANO AND s1.SEFBCD = s2.SEFBCD AND s1.tmstmp = s2.TMSTMP ) AS S 
ON (T.SEFANO = S.SEFANO AND T.SEFBCD = S.SEFBCD)
WHEN MATCHED
THEN UPDATE
	SET 
T.SECS1F = S.SECS1F , T.SECE9C = S.SECE9C , T.SECE0C = S.SECE0C , T.SECE3C = S.SECE3C 
, T.SECS4C = S.SECS4C , T.SECS5C = S.SECS5C , T.SECE6C = S.SECE6C , T.SECE7C = S.SECE7C , T.SECE8C = S.SECE8C , T.SECS2F = S.SECS2F , T.SECS3F = S.SECS3F 
, T.SECS4F = S.SECS4F , T.SECS5F = S.SECS5F , T.SECE1C = S.SECE1C , T.SECE2C = S.SECE2C , T.SEFANO = S.SEFANO , T.SEFBCD = S.SEFBCD , T.SECS1D = S.SECS1D , T.SECS2D = S.SECS2D , T.SECS3D = S.SECS3D , T.SECS4D = S.SECS4D , T.SECS5D = S.SECS5D , T.SECS1N = S.SECS1N , T.SECS2N = S.SECS2N , T.SECS3N = S.SECS3N 
, T.SECS4N = S.SECS4N , T.SECS5N = S.SECS5N , T.SECSA1 = S.SECSA1 , T.SECSA3 = S.SECSA3 , T.SECSA4 = S.SECSA4 , T.SECSCN = S.SECSCN , T.SECSHN = S.SECSHN , T.modified_datetime = S.TMSTMP,
T.deleted_from_source = CASE WHEN s.cmtlvl = 'D' THEN 1 ELSE T.deleted_from_source END
WHEN NOT MATCHED BY TARGET 
THEN 
	INSERT 
		(SECS1F , SECE9C , SECE0C , SECE3C 
, SECS4C , SECS5C , SECE6C , SECE7C , SECE8C , SECS2F , SECS3F 
, SECS4F , SECS5F , SECE1C , SECE2C , SEFANO , SEFBCD , SECS1D , SECS2D , SECS3D , SECS4D , SECS5D , SECS1N , SECS2N , SECS3N 
, SECS4N , SECS5N , SECSA1 , SECSA3 , SECSA4 , SECSCN , SECSHN , TMSTMP)
	VALUES
		(SECS1F , SECE9C , SECE0C , SECE3C 
, SECS4C , SECS5C , SECE6C , SECE7C , SECE8C , SECS2F , SECS3F 
, SECS4F , SECS5F , SECE1C , SECE2C , SEFANO , SEFBCD , SECS1D , SECS2D , SECS3D , SECS4D , SECS5D , SECS1N , SECS2N , SECS3N 
, SECS4N , SECS5N , SECSA1 , SECSA3 , SECSA4 , SECSCN , SECSHN , S.TMSTMP) ;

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
