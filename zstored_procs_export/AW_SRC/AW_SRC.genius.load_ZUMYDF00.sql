-- Database: AW_SRC
-- Schema: genius
-- Procedure: load_ZUMYDF00

CREATE PROC genius.load_ZUMYDF00

/*
-- Author: 			N Reilly
-- Date:			Sep 25 2011 
-- Description: 	Loads AW_SRC.genius.ZUMYDF00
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
SET @v_process_name = 'load_ZUMYDF00'
SET @v_source_name = 'AW_STG.genius.ZUMYDF00'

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

MERGE AW_SRC.genius.ZUMYDF00 AS T
	USING
	( SELECT DISTINCT s1.MYEDS6 , s1.MYEDS7 , s1.MYEDS8 , s1.MYEDS9 , s1.MYEDR4 , s1.MYEDR5 , s1.MYEDR6 , s1.MYEDS1 , s1.MYEDS2 , s1.MYED13 , s1.MYCO18 
, s1.MYCO19 , s1.MYCO20 , s1.MYEDR1 , s1.MYEDR2 
, s1.MYEDR3 , s1.MYC112 , s1.MYCO13 , s1.MYCO14 , s1.MYC115 , s1.MYCO16 , s1.MYCO17 , s1.MYCO06 , s1.MYCO07 , s1.MYCO08 
, s1.MYCO09 , s1.MYC010 , s1.MYCO11 , s1.MYEDSG , s1.MYENU1 , s1.MYENU2 , s1.MYENU3 , s1.MYENU4 , s1.MYENU5 , s1.MYEDD2 , s1.MYEDD3 , s1.MYEDD4 , s1.MYEDD5 , s1.MYEDD6 , s1.MYNRGU , s1.MYENU6 , s1.MYENU7 , s1.MYENU8 
, s1.MYENU9 , s1.MYENU0 , s1.MYEDD1 , s1.MYEDSA , s1.MYCO01 , s1.MYCO02 , s1.MYC103 , s1.MYCO04 , s1.MYCO05 , s1.MYEDS0 , s1.MYEDDC , s1.MYDVSQ , s1.MYEDS4 , s1.MYEDS5 
, CASE WHEN s1.CMTLVL IN ( 'I', 'U' ) THEN 'M' ELSE 'D' END AS CMTLVL  , s1.TMSTMP
		FROM AW_STG.genius.ZUMYDF00 s1 INNER JOIN (SELECT MYEDSG ,MAX(TMSTMP) as TMSTMP FROM AW_STG.genius.ZUMYDF00 group by MYEDSG  ) as s2 on s1.MYEDSG = s2.MYEDSG AND s1.tmstmp = s2.TMSTMP ) AS S 
ON (T.MYEDSG = S.MYEDSG)
WHEN MATCHED
THEN UPDATE
	SET 
T.MYEDS6 = S.MYEDS6 , T.MYEDS7 = S.MYEDS7 , T.MYEDS8 = S.MYEDS8 , T.MYEDS9 = S.MYEDS9 , T.MYEDR4 = S.MYEDR4 , T.MYEDR5 = S.MYEDR5 , T.MYEDR6 = S.MYEDR6 , T.MYEDS1 = S.MYEDS1 , T.MYEDS2 = S.MYEDS2 , T.MYED13 = S.MYED13 , T.MYCO18 = S.MYCO18 
, T.MYCO19 = S.MYCO19 , T.MYCO20 = S.MYCO20 , T.MYEDR1 = S.MYEDR1 , T.MYEDR2 = S.MYEDR2 
, T.MYEDR3 = S.MYEDR3 , T.MYC112 = S.MYC112 , T.MYCO13 = S.MYCO13 , T.MYCO14 = S.MYCO14 , T.MYC115 = S.MYC115 , T.MYCO16 = S.MYCO16 , T.MYCO17 = S.MYCO17 , T.MYCO06 = S.MYCO06 , T.MYCO07 = S.MYCO07 , T.MYCO08 = S.MYCO08 
, T.MYCO09 = S.MYCO09 , T.MYC010 = S.MYC010 , T.MYCO11 = S.MYCO11 , T.MYEDSG = S.MYEDSG , T.MYENU1 = S.MYENU1 , T.MYENU2 = S.MYENU2 , T.MYENU3 = S.MYENU3 , T.MYENU4 = S.MYENU4 , T.MYENU5 = S.MYENU5 , T.MYEDD2 = S.MYEDD2 , T.MYEDD3 = S.MYEDD3 , T.MYEDD4 = S.MYEDD4 , T.MYEDD5 = S.MYEDD5 , T.MYEDD6 = S.MYEDD6 , T.MYNRGU = S.MYNRGU , T.MYENU6 = S.MYENU6 , T.MYENU7 = S.MYENU7 , T.MYENU8 = S.MYENU8 
, T.MYENU9 = S.MYENU9 , T.MYENU0 = S.MYENU0 , T.MYEDD1 = S.MYEDD1 , T.MYEDSA = S.MYEDSA , T.MYCO01 = S.MYCO01 , T.MYCO02 = S.MYCO02 , T.MYC103 = S.MYC103 , T.MYCO04 = S.MYCO04 , T.MYCO05 = S.MYCO05 , T.MYEDS0 = S.MYEDS0 , T.MYEDDC = S.MYEDDC , T.MYDVSQ = S.MYDVSQ , T.MYEDS4 = S.MYEDS4 , T.MYEDS5 = S.MYEDS5 
, T.modified_datetime = S.TMSTMP,
T.deleted_from_source = CASE WHEN s.cmtlvl = 'D' THEN 1 ELSE T.deleted_from_source END
WHEN NOT MATCHED BY TARGET 
THEN 
	INSERT 
		(MYEDS6 , MYEDS7 , MYEDS8 , MYEDS9 , MYEDR4 , MYEDR5 , MYEDR6 , MYEDS1 , MYEDS2 , MYED13 , MYCO18 
, MYCO19 , MYCO20 , MYEDR1 , MYEDR2 
, MYEDR3 , MYC112 , MYCO13 , MYCO14 , MYC115 , MYCO16 , MYCO17 , MYCO06 , MYCO07 , MYCO08 
, MYCO09 , MYC010 , MYCO11 , MYEDSG , MYENU1 , MYENU2 , MYENU3 , MYENU4 , MYENU5 , MYEDD2 , MYEDD3 , MYEDD4 , MYEDD5 , MYEDD6 , MYNRGU , MYENU6 , MYENU7 , MYENU8 
, MYENU9 , MYENU0 , MYEDD1 , MYEDSA , MYCO01 , MYCO02 , MYC103 , MYCO04 , MYCO05 , MYEDS0 , MYEDDC , MYDVSQ , MYEDS4 , MYEDS5 
, TMSTMP)
	VALUES
		(MYEDS6 , MYEDS7 , MYEDS8 , MYEDS9 , MYEDR4 , MYEDR5 , MYEDR6 , MYEDS1 , MYEDS2 , MYED13 , MYCO18 
, MYCO19 , MYCO20 , MYEDR1 , MYEDR2 
, MYEDR3 , MYC112 , MYCO13 , MYCO14 , MYC115 , MYCO16 , MYCO17 , MYCO06 , MYCO07 , MYCO08 
, MYCO09 , MYC010 , MYCO11 , MYEDSG , MYENU1 , MYENU2 , MYENU3 , MYENU4 , MYENU5 , MYEDD2 , MYEDD3 , MYEDD4 , MYEDD5 , MYEDD6 , MYNRGU , MYENU6 , MYENU7 , MYENU8 
, MYENU9 , MYENU0 , MYEDD1 , MYEDSA , MYCO01 , MYCO02 , MYC103 , MYCO04 , MYCO05 , MYEDS0 , MYEDDC , MYDVSQ , MYEDS4 , MYEDS5 
, S.TMSTMP) ;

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
