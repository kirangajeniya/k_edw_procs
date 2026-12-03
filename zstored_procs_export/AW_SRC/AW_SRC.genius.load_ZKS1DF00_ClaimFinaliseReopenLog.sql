-- Database: AW_SRC
-- Schema: genius
-- Procedure: load_ZKS1DF00_ClaimFinaliseReopenLog

CREATE PROC genius.load_ZKS1DF00_ClaimFinaliseReopenLog

/*
-- Author: 			N Reilly
-- Date:			Sep 25 2011 
-- Description: 	Loads AW_SRC.genius.ZKS1DF00_ClaimFinaliseReopenLog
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
SET @v_process_name = 'load_ZKS1DF00_ClaimFinaliseReopenLog'
SET @v_source_name = 'AW_STG.genius.ZKS1DF00_ClaimFinaliseReopenLog'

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

MERGE AW_SRC.genius.ZKS1DF00_ClaimFinaliseReopenLog AS T
	USING
	( SELECT DISTINCT s1.S1DJQ1 , s1.S1FADE , s1.S1TOBS 
, s1.S1S1FR , s1.S1USER , s1.S1JOBN , s1.S1FAV1 , s1.S1FAV2 
, s1.S1FAV3 , s1.S1FA4L , s1.S1LITP , s1.S1SUBP , s1.S1FAV4 , s1.S1FAV5 , s1.S1FAV6 , s1.S1FA1L , s1.S1FA2L , s1.S1FA3L , s1.S1FANO , s1.S1S1SQ , s1.S1WDJM , s1.S1DJD1 , CASE WHEN s1.CMTLVL IN ( 'I', 'U' ) THEN 'M' ELSE 'D' END AS CMTLVL  , s1.TMSTMP
		FROM AW_STG.genius.ZKS1DF00_ClaimFinaliseReopenLog s1 INNER JOIN (SELECT S1FANO , S1S1SQ ,MAX(TMSTMP) as TMSTMP FROM AW_STG.genius.ZKS1DF00_ClaimFinaliseReopenLog group by S1FANO , S1S1SQ  ) as s2 on s1.S1FANO = s2.S1FANO AND s1.S1S1SQ = s2.S1S1SQ AND s1.tmstmp = s2.TMSTMP ) AS S 
ON (T.S1FANO = S.S1FANO AND T.S1S1SQ = S.S1S1SQ)
WHEN MATCHED
THEN UPDATE
	SET 
T.S1DJQ1 = S.S1DJQ1 , T.S1FADE = S.S1FADE , T.S1TOBS = S.S1TOBS 
, T.S1S1FR = S.S1S1FR , T.S1USER = S.S1USER , T.S1JOBN = S.S1JOBN , T.S1FAV1 = S.S1FAV1 , T.S1FAV2 = S.S1FAV2 
, T.S1FAV3 = S.S1FAV3 , T.S1FA4L = S.S1FA4L , T.S1LITP = S.S1LITP , T.S1SUBP = S.S1SUBP , T.S1FAV4 = S.S1FAV4 , T.S1FAV5 = S.S1FAV5 , T.S1FAV6 = S.S1FAV6 , T.S1FA1L = S.S1FA1L , T.S1FA2L = S.S1FA2L , T.S1FA3L = S.S1FA3L , T.S1FANO = S.S1FANO , T.S1S1SQ = S.S1S1SQ , T.S1WDJM = S.S1WDJM , T.S1DJD1 = S.S1DJD1 , T.modified_datetime = S.TMSTMP,
T.deleted_from_source = CASE WHEN s.cmtlvl = 'D' THEN 1 ELSE T.deleted_from_source END
WHEN NOT MATCHED BY TARGET 
THEN 
	INSERT 
		(S1DJQ1 , S1FADE , S1TOBS 
, S1S1FR , S1USER , S1JOBN , S1FAV1 , S1FAV2 
, S1FAV3 , S1FA4L , S1LITP , S1SUBP , S1FAV4 , S1FAV5 , S1FAV6 , S1FA1L , S1FA2L , S1FA3L , S1FANO , S1S1SQ , S1WDJM , S1DJD1 , TMSTMP)
	VALUES
		(S1DJQ1 , S1FADE , S1TOBS 
, S1S1FR , S1USER , S1JOBN , S1FAV1 , S1FAV2 
, S1FAV3 , S1FA4L , S1LITP , S1SUBP , S1FAV4 , S1FAV5 , S1FAV6 , S1FA1L , S1FA2L , S1FA3L , S1FANO , S1S1SQ , S1WDJM , S1DJD1 , S.TMSTMP) ;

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
