-- Database: AW_SRC
-- Schema: genius
-- Procedure: load_ZUMZDF00

CREATE PROC genius.load_ZUMZDF00

/*
-- Author: 			N Reilly
-- Date:			Sep 25 2011 
-- Description: 	Loads AW_SRC.genius.ZUMZDF00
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
SET @v_process_name = 'load_ZUMZDF00'
SET @v_source_name = 'AW_STG.genius.ZUMZDF00'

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

MERGE AW_SRC.genius.ZUMZDF00 AS T
	USING
	( SELECT DISTINCT s1.MZEDD4 , s1.MZEDD5 , s1.MZEDD6 , s1.MZNRGU , s1.MZENU6 , s1.MZENU7 
, s1.MZENU8 , s1.MZENU9 , s1.MZENU0 , s1.MZEDD1 , s1.MZEDSA , s1.MZVENM , s1.MZCO01 , s1.MZCO02 , s1.MZC103 , s1.MZCO04 , s1.MZEDS9 , s1.MZEDS0 , s1.MZED13 , s1.MZEDS4 
, s1.MZEDS5 , s1.MZEDS6 , s1.MZEDS7 , s1.MZEDS8 , s1.MZEDR3 , s1.MZEDR4 , s1.MZEDR5 , s1.MZEDR6 , s1.MZEDS1 , s1.MZEDS2 , s1.MZCO17 
, s1.MZCO18 , s1.MZCO19 , s1.MZCO20 , s1.MZEDR1 
, s1.MZEDR2 , s1.MZCO11 , s1.MZC112 , s1.MZCO13 , s1.MZCO14 , s1.MZC115 , s1.MZCO16 , s1.MZCO05 , s1.MZCO06 , s1.MZCO07 
, s1.MZCO08 , s1.MZCO09 , s1.MZC010 , s1.MZEDSG , s1.MZENU1 , s1.MZENU2 , s1.MZENU3 , s1.MZENU4 , s1.MZENU5 , s1.MZEDD2 , s1.MZEDD3 , CASE WHEN s1.CMTLVL IN ( 'I', 'U' ) THEN 'M' ELSE 'D' END AS CMTLVL  , s1.TMSTMP
		FROM AW_STG.genius.ZUMZDF00 s1 INNER JOIN (SELECT MZEDSA , MZVENM , MZEDSG ,MAX(TMSTMP) as TMSTMP FROM AW_STG.genius.ZUMZDF00 group by MZEDSA , MZVENM , MZEDSG  ) as s2 on s1.MZEDSA = s2.MZEDSA AND s1.MZVENM = s2.MZVENM AND s1.MZEDSG = s2.MZEDSG AND s1.tmstmp = s2.TMSTMP ) AS S 
ON (T.MZEDSA = S.MZEDSA AND T.MZVENM = S.MZVENM AND T.MZEDSG = S.MZEDSG)
WHEN MATCHED
THEN UPDATE
	SET 
T.MZEDD4 = S.MZEDD4 , T.MZEDD5 = S.MZEDD5 , T.MZEDD6 = S.MZEDD6 , T.MZNRGU = S.MZNRGU , T.MZENU6 = S.MZENU6 , T.MZENU7 = S.MZENU7 
, T.MZENU8 = S.MZENU8 , T.MZENU9 = S.MZENU9 , T.MZENU0 = S.MZENU0 , T.MZEDD1 = S.MZEDD1 , T.MZEDSA = S.MZEDSA , T.MZVENM = S.MZVENM , T.MZCO01 = S.MZCO01 , T.MZCO02 = S.MZCO02 , T.MZC103 = S.MZC103 , T.MZCO04 = S.MZCO04 , T.MZEDS9 = S.MZEDS9 , T.MZEDS0 = S.MZEDS0 , T.MZED13 = S.MZED13 , T.MZEDS4 = S.MZEDS4 
, T.MZEDS5 = S.MZEDS5 , T.MZEDS6 = S.MZEDS6 , T.MZEDS7 = S.MZEDS7 , T.MZEDS8 = S.MZEDS8 , T.MZEDR3 = S.MZEDR3 , T.MZEDR4 = S.MZEDR4 , T.MZEDR5 = S.MZEDR5 , T.MZEDR6 = S.MZEDR6 , T.MZEDS1 = S.MZEDS1 , T.MZEDS2 = S.MZEDS2 , T.MZCO17 = S.MZCO17 
, T.MZCO18 = S.MZCO18 , T.MZCO19 = S.MZCO19 , T.MZCO20 = S.MZCO20 , T.MZEDR1 = S.MZEDR1 
, T.MZEDR2 = S.MZEDR2 , T.MZCO11 = S.MZCO11 , T.MZC112 = S.MZC112 , T.MZCO13 = S.MZCO13 , T.MZCO14 = S.MZCO14 , T.MZC115 = S.MZC115 , T.MZCO16 = S.MZCO16 , T.MZCO05 = S.MZCO05 , T.MZCO06 = S.MZCO06 , T.MZCO07 = S.MZCO07 
, T.MZCO08 = S.MZCO08 , T.MZCO09 = S.MZCO09 , T.MZC010 = S.MZC010 , T.MZEDSG = S.MZEDSG , T.MZENU1 = S.MZENU1 , T.MZENU2 = S.MZENU2 , T.MZENU3 = S.MZENU3 , T.MZENU4 = S.MZENU4 , T.MZENU5 = S.MZENU5 , T.MZEDD2 = S.MZEDD2 , T.MZEDD3 = S.MZEDD3 , T.modified_datetime = S.TMSTMP,
T.deleted_from_source = CASE WHEN s.cmtlvl = 'D' THEN 1 ELSE T.deleted_from_source END
WHEN NOT MATCHED BY TARGET 
THEN 
	INSERT 
		(MZEDD4 , MZEDD5 , MZEDD6 , MZNRGU , MZENU6 , MZENU7 
, MZENU8 , MZENU9 , MZENU0 , MZEDD1 , MZEDSA , MZVENM , MZCO01 , MZCO02 , MZC103 , MZCO04 , MZEDS9 , MZEDS0 , MZED13 , MZEDS4 
, MZEDS5 , MZEDS6 , MZEDS7 , MZEDS8 , MZEDR3 , MZEDR4 , MZEDR5 , MZEDR6 , MZEDS1 , MZEDS2 , MZCO17 
, MZCO18 , MZCO19 , MZCO20 , MZEDR1 
, MZEDR2 , MZCO11 , MZC112 , MZCO13 , MZCO14 , MZC115 , MZCO16 , MZCO05 , MZCO06 , MZCO07 
, MZCO08 , MZCO09 , MZC010 , MZEDSG , MZENU1 , MZENU2 , MZENU3 , MZENU4 , MZENU5 , MZEDD2 , MZEDD3 , TMSTMP)
	VALUES
		(MZEDD4 , MZEDD5 , MZEDD6 , MZNRGU , MZENU6 , MZENU7 
, MZENU8 , MZENU9 , MZENU0 , MZEDD1 , MZEDSA , MZVENM , MZCO01 , MZCO02 , MZC103 , MZCO04 , MZEDS9 , MZEDS0 , MZED13 , MZEDS4 
, MZEDS5 , MZEDS6 , MZEDS7 , MZEDS8 , MZEDR3 , MZEDR4 , MZEDR5 , MZEDR6 , MZEDS1 , MZEDS2 , MZCO17 
, MZCO18 , MZCO19 , MZCO20 , MZEDR1 
, MZEDR2 , MZCO11 , MZC112 , MZCO13 , MZCO14 , MZC115 , MZCO16 , MZCO05 , MZCO06 , MZCO07 
, MZCO08 , MZCO09 , MZC010 , MZEDSG , MZENU1 , MZENU2 , MZENU3 , MZENU4 , MZENU5 , MZEDD2 , MZEDD3 , S.TMSTMP) ;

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
