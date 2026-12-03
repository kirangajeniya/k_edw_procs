-- Database: AW_SRC
-- Schema: genius
-- Procedure: load_ZUCWDF00

CREATE PROC genius.load_ZUCWDF00

/*
-- Author: 			N Reilly
-- Date:			Sep 25 2011 
-- Description: 	Loads AW_SRC.genius.ZUCWDF00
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
SET @v_process_name = 'load_ZUCWDF00'
SET @v_source_name = 'AW_STG.genius.ZUCWDF00'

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

MERGE AW_SRC.genius.ZUCWDF00 AS T
	USING
	( SELECT DISTINCT s1.CWITGQ , s1.CWIMSQ , s1.CWCWWS , s1.CWCWWT , s1.CWCWPS , s1.CWA637 , s1.CWLDPC , s1.CWPWSD , s1.CWPWED , s1.CWPWCN , s1.CWPWUR , s1.CWMANU , s1.CWMASE , s1.CWEDNO , s1.CWRWCD , s1.CWDODC , s1.CWRKRS , s1.CWPWDT , s1.CWPWMS , s1.CWCWF1 , s1.CWCWF2 , s1.CWCWF3 , s1.CWCWF4 , s1.CWDOFO 
, s1.CWPWLN , s1.CWSDSQ 
, s1.CWCVSQ , CASE WHEN s1.CMTLVL IN ( 'I', 'U' ) THEN 'M' ELSE 'D' END AS CMTLVL  , s1.TMSTMP
		FROM AW_STG.genius.ZUCWDF00 s1 INNER JOIN (SELECT CWCWPS , CWMANU , CWMASE ,MAX(TMSTMP) as TMSTMP FROM AW_STG.genius.ZUCWDF00 group by CWCWPS , CWMANU , CWMASE  ) as s2 on s1.CWCWPS = s2.CWCWPS AND s1.CWMANU = s2.CWMANU AND s1.CWMASE = s2.CWMASE AND s1.tmstmp = s2.TMSTMP ) AS S 
ON (T.CWCWPS = S.CWCWPS AND T.CWMANU = S.CWMANU AND T.CWMASE = S.CWMASE)
WHEN MATCHED
THEN UPDATE
	SET 
T.CWITGQ = S.CWITGQ , T.CWIMSQ = S.CWIMSQ , T.CWCWWS = S.CWCWWS , T.CWCWWT = S.CWCWWT , T.CWCWPS = S.CWCWPS , T.CWA637 = S.CWA637 , T.CWLDPC = S.CWLDPC , T.CWPWSD = S.CWPWSD , T.CWPWED = S.CWPWED , T.CWPWCN = S.CWPWCN , T.CWPWUR = S.CWPWUR , T.CWMANU = S.CWMANU , T.CWMASE = S.CWMASE , T.CWEDNO = S.CWEDNO , T.CWRWCD = S.CWRWCD , T.CWDODC = S.CWDODC , T.CWRKRS = S.CWRKRS , T.CWPWDT = S.CWPWDT , T.CWPWMS = S.CWPWMS , T.CWCWF1 = S.CWCWF1 , T.CWCWF2 = S.CWCWF2 , T.CWCWF3 = S.CWCWF3 , T.CWCWF4 = S.CWCWF4 , T.CWDOFO = S.CWDOFO 
, T.CWPWLN = S.CWPWLN , T.CWSDSQ = S.CWSDSQ 
, T.CWCVSQ = S.CWCVSQ , T.modified_datetime = S.TMSTMP,
T.deleted_from_source = CASE WHEN s.cmtlvl = 'D' THEN 1 ELSE T.deleted_from_source END
WHEN NOT MATCHED BY TARGET 
THEN 
	INSERT 
		(CWITGQ , CWIMSQ , CWCWWS , CWCWWT , CWCWPS , CWA637 , CWLDPC , CWPWSD , CWPWED , CWPWCN , CWPWUR , CWMANU , CWMASE , CWEDNO , CWRWCD , CWDODC , CWRKRS , CWPWDT , CWPWMS , CWCWF1 , CWCWF2 , CWCWF3 , CWCWF4 , CWDOFO 
, CWPWLN , CWSDSQ 
, CWCVSQ , TMSTMP)
	VALUES
		(CWITGQ , CWIMSQ , CWCWWS , CWCWWT , CWCWPS , CWA637 , CWLDPC , CWPWSD , CWPWED , CWPWCN , CWPWUR , CWMANU , CWMASE , CWEDNO , CWRWCD , CWDODC , CWRKRS , CWPWDT , CWPWMS , CWCWF1 , CWCWF2 , CWCWF3 , CWCWF4 , CWDOFO 
, CWPWLN , CWSDSQ 
, CWCVSQ , S.TMSTMP) ;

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
