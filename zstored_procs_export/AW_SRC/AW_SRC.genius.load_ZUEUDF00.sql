-- Database: AW_SRC
-- Schema: genius
-- Procedure: load_ZUEUDF00

CREATE PROC genius.load_ZUEUDF00

/*
-- Author: 			N Reilly
-- Date:			Sep 25 2011 
-- Description: 	Loads AW_SRC.genius.ZUEUDF00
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
SET @v_process_name = 'load_ZUEUDF00'
SET @v_source_name = 'AW_STG.genius.ZUEUDF00'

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

MERGE AW_SRC.genius.ZUEUDF00 AS T
	USING
	( SELECT DISTINCT s1.EUET01 , s1.EUET02 , s1.EUET08 , s1.EUET09 , s1.EUET10 , s1.EUET11 
, s1.EUET12 , s1.EUET13 , s1.EUTE1S , s1.EUTE2S , s1.EUTE3S 
, s1.EUMANU , s1.EUMASE , s1.EUTRSQ , s1.EUET03 , s1.EUET04 , s1.EUET05 , s1.EUET06 , s1.EUET07 , s1.EUCBEN , s1.EUTE1C , s1.EUTE2C , s1.EUTE3C , CASE WHEN s1.CMTLVL IN ( 'I', 'U' ) THEN 'M' ELSE 'D' END AS CMTLVL  , s1.TMSTMP
		FROM AW_STG.genius.ZUEUDF00 s1 INNER JOIN (SELECT EUMANU , EUMASE ,MAX(TMSTMP) as TMSTMP FROM AW_STG.genius.ZUEUDF00 group by EUMANU , EUMASE  ) as s2 on s1.EUMANU = s2.EUMANU AND s1.EUMASE = s2.EUMASE AND s1.tmstmp = s2.TMSTMP ) AS S 
ON (T.EUMANU = S.EUMANU AND T.EUMASE = S.EUMASE)
WHEN MATCHED
THEN UPDATE
	SET 
T.EUET01 = S.EUET01 , T.EUET02 = S.EUET02 , T.EUET08 = S.EUET08 , T.EUET09 = S.EUET09 , T.EUET10 = S.EUET10 , T.EUET11 = S.EUET11 
, T.EUET12 = S.EUET12 , T.EUET13 = S.EUET13 , T.EUTE1S = S.EUTE1S , T.EUTE2S = S.EUTE2S , T.EUTE3S = S.EUTE3S 
, T.EUMANU = S.EUMANU , T.EUMASE = S.EUMASE , T.EUTRSQ = S.EUTRSQ , T.EUET03 = S.EUET03 , T.EUET04 = S.EUET04 , T.EUET05 = S.EUET05 , T.EUET06 = S.EUET06 , T.EUET07 = S.EUET07 , T.EUCBEN = S.EUCBEN , T.EUTE1C = S.EUTE1C , T.EUTE2C = S.EUTE2C , T.EUTE3C = S.EUTE3C , T.modified_datetime = S.TMSTMP,
T.deleted_from_source = CASE WHEN s.cmtlvl = 'D' THEN 1 ELSE T.deleted_from_source END
WHEN NOT MATCHED BY TARGET 
THEN 
	INSERT 
		(EUET01 , EUET02 , EUET08 , EUET09 , EUET10 , EUET11 
, EUET12 , EUET13 , EUTE1S , EUTE2S , EUTE3S 
, EUMANU , EUMASE , EUTRSQ , EUET03 , EUET04 , EUET05 , EUET06 , EUET07 , EUCBEN , EUTE1C , EUTE2C , EUTE3C , TMSTMP)
	VALUES
		(EUET01 , EUET02 , EUET08 , EUET09 , EUET10 , EUET11 
, EUET12 , EUET13 , EUTE1S , EUTE2S , EUTE3S 
, EUMANU , EUMASE , EUTRSQ , EUET03 , EUET04 , EUET05 , EUET06 , EUET07 , EUCBEN , EUTE1C , EUTE2C , EUTE3C , S.TMSTMP) ;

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
