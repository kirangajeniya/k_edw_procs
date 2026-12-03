-- Database: AW_SRC
-- Schema: genius
-- Procedure: load_ZNDXDF00

CREATE PROC genius.load_ZNDXDF00

/*
-- Author: 			N Reilly
-- Date:			Sep 25 2011 
-- Description: 	Loads AW_SRC.genius.ZNDXDF00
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
SET @v_process_name = 'load_ZNDXDF00'
SET @v_source_name = 'AW_STG.genius.ZNDXDF00'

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

MERGE AW_SRC.genius.ZNDXDF00 AS T
	USING
	( SELECT DISTINCT s1.DXNAJ1 , s1.DXADCD , s1.DXNACD , s1.DXNAE1 , s1.DXA1CD , s1.DXA2CD , s1.DXA3CD , s1.DXNAE2 , s1.DXNAG2 , s1.DXNAJ0 , s1.DXNAF0 , s1.DXQIAZ , s1.DXNAF9 
, s1.DXNAG0 , s1.DXNAG1 , s1.DXNAE9 , s1.DXNAH2 , s1.DXNAI7 , s1.DXNAI8 , s1.DXNAI9 , s1.DXNAH6 , s1.DXNAI5 , s1.DXNAE6 , s1.DXNAE7 , s1.DXNAH1 , s1.DXNAI6 , s1.DXNAE8 
, s1.DXNAE3 , s1.DXNAG9 
, s1.DXNAI4 , s1.DXNAE4 , s1.DXNAE5 , s1.DXNAH0 , CASE WHEN s1.CMTLVL IN ( 'I', 'U' ) THEN 'M' ELSE 'D' END AS CMTLVL  , s1.TMSTMP
		FROM AW_STG.genius.ZNDXDF00 s1 INNER JOIN (SELECT DXNAJ1 ,MAX(TMSTMP) as TMSTMP FROM AW_STG.genius.ZNDXDF00 group by DXNAJ1  ) as s2 on s1.DXNAJ1 = s2.DXNAJ1 AND s1.tmstmp = s2.TMSTMP ) AS S 
ON (T.DXNAJ1 = S.DXNAJ1)
WHEN MATCHED
THEN UPDATE
	SET 
T.DXNAJ1 = S.DXNAJ1 , T.DXADCD = S.DXADCD , T.DXNACD = S.DXNACD , T.DXNAE1 = S.DXNAE1 , T.DXA1CD = S.DXA1CD , T.DXA2CD = S.DXA2CD , T.DXA3CD = S.DXA3CD , T.DXNAE2 = S.DXNAE2 , T.DXNAG2 = S.DXNAG2 , T.DXNAJ0 = S.DXNAJ0 , T.DXNAF0 = S.DXNAF0 , T.DXQIAZ = S.DXQIAZ , T.DXNAF9 = S.DXNAF9 
, T.DXNAG0 = S.DXNAG0 , T.DXNAG1 = S.DXNAG1 , T.DXNAE9 = S.DXNAE9 , T.DXNAH2 = S.DXNAH2 , T.DXNAI7 = S.DXNAI7 , T.DXNAI8 = S.DXNAI8 , T.DXNAI9 = S.DXNAI9 , T.DXNAH6 = S.DXNAH6 , T.DXNAI5 = S.DXNAI5 , T.DXNAE6 = S.DXNAE6 , T.DXNAE7 = S.DXNAE7 , T.DXNAH1 = S.DXNAH1 , T.DXNAI6 = S.DXNAI6 , T.DXNAE8 = S.DXNAE8 
, T.DXNAE3 = S.DXNAE3 , T.DXNAG9 = S.DXNAG9 
, T.DXNAI4 = S.DXNAI4 , T.DXNAE4 = S.DXNAE4 , T.DXNAE5 = S.DXNAE5 , T.DXNAH0 = S.DXNAH0 , T.modified_datetime = S.TMSTMP,
T.deleted_from_source = CASE WHEN s.cmtlvl = 'D' THEN 1 ELSE T.deleted_from_source END
WHEN NOT MATCHED BY TARGET 
THEN 
	INSERT 
		(DXNAJ1 , DXADCD , DXNACD , DXNAE1 , DXA1CD , DXA2CD , DXA3CD , DXNAE2 , DXNAG2 , DXNAJ0 , DXNAF0 , DXQIAZ , DXNAF9 
, DXNAG0 , DXNAG1 , DXNAE9 , DXNAH2 , DXNAI7 , DXNAI8 , DXNAI9 , DXNAH6 , DXNAI5 , DXNAE6 , DXNAE7 , DXNAH1 , DXNAI6 , DXNAE8 
, DXNAE3 , DXNAG9 
, DXNAI4 , DXNAE4 , DXNAE5 , DXNAH0 , TMSTMP)
	VALUES
		(DXNAJ1 , DXADCD , DXNACD , DXNAE1 , DXA1CD , DXA2CD , DXA3CD , DXNAE2 , DXNAG2 , DXNAJ0 , DXNAF0 , DXQIAZ , DXNAF9 
, DXNAG0 , DXNAG1 , DXNAE9 , DXNAH2 , DXNAI7 , DXNAI8 , DXNAI9 , DXNAH6 , DXNAI5 , DXNAE6 , DXNAE7 , DXNAH1 , DXNAI6 , DXNAE8 
, DXNAE3 , DXNAG9 
, DXNAI4 , DXNAE4 , DXNAE5 , DXNAH0 , S.TMSTMP) ;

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
