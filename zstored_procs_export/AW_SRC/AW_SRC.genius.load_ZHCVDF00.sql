-- Database: AW_SRC
-- Schema: genius
-- Procedure: load_ZHCVDF00

CREATE PROC genius.load_ZHCVDF00

/*
-- Author: 			N Reilly
-- Date:			Sep 25 2011 
-- Description: 	Loads AW_SRC.genius.ZHCVDF00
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
SET @v_process_name = 'load_ZHCVDF00'
SET @v_source_name = 'AW_STG.genius.ZHCVDF00'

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

MERGE AW_SRC.genius.ZHCVDF00 AS T
	USING
	( SELECT DISTINCT s1.CVVG01 , s1.CVV243 , s1.CVRCID , s1.CVV235 , s1.CVV236 , s1.CVV237 , s1.CVV238 , s1.CVV239 , s1.CVV240 , s1.CVV241 
, s1.CVV242 , CASE WHEN s1.CMTLVL IN ( 'I', 'U' ) THEN 'M' ELSE 'D' END AS CMTLVL  , s1.TMSTMP
		FROM AW_STG.genius.ZHCVDF00 s1 INNER JOIN (SELECT CVVG01 , CVV243 , CVRCID , CVV235 , CVV236 , CVV237 ,MAX(TMSTMP) as TMSTMP FROM AW_STG.genius.ZHCVDF00 group by CVVG01 , CVV243 , CVRCID , CVV235 , CVV236 , CVV237  ) as s2 on s1.CVVG01 = s2.CVVG01 AND s1.CVV243 = s2.CVV243 AND s1.CVRCID = s2.CVRCID AND s1.CVV235 = s2.CVV235 AND s1.CVV236 = s2.CVV236 AND s1.CVV237 = s2.CVV237 AND s1.tmstmp = s2.TMSTMP ) AS S 
ON (T.CVVG01 = S.CVVG01 AND T.CVV243 = S.CVV243 AND T.CVRCID = S.CVRCID AND T.CVV235 = S.CVV235 AND T.CVV236 = S.CVV236 AND T.CVV237 = S.CVV237)
WHEN MATCHED
THEN UPDATE
	SET 
T.CVVG01 = S.CVVG01 , T.CVV243 = S.CVV243 , T.CVRCID = S.CVRCID , T.CVV235 = S.CVV235 , T.CVV236 = S.CVV236 , T.CVV237 = S.CVV237 , T.CVV238 = S.CVV238 , T.CVV239 = S.CVV239 , T.CVV240 = S.CVV240 , T.CVV241 = S.CVV241 
, T.CVV242 = S.CVV242 , T.modified_datetime = S.TMSTMP,
T.deleted_from_source = CASE WHEN s.cmtlvl = 'D' THEN 1 ELSE T.deleted_from_source END
WHEN NOT MATCHED BY TARGET 
THEN 
	INSERT 
		(CVVG01 , CVV243 , CVRCID , CVV235 , CVV236 , CVV237 , CVV238 , CVV239 , CVV240 , CVV241 
, CVV242 , TMSTMP)
	VALUES
		(CVVG01 , CVV243 , CVRCID , CVV235 , CVV236 , CVV237 , CVV238 , CVV239 , CVV240 , CVV241 
, CVV242 , S.TMSTMP) ;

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
