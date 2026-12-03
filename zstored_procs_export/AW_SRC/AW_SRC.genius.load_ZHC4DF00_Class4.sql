-- Database: AW_SRC
-- Schema: genius
-- Procedure: load_ZHC4DF00_Class4

CREATE PROC genius.load_ZHC4DF00_Class4

/*
-- Author: 			N Reilly
-- Date:			Sep 25 2011 
-- Description: 	Loads AW_SRC.genius.ZHC4DF00_Class4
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
SET @v_process_name = 'load_ZHC4DF00_Class4'
SET @v_source_name = 'AW_STG.genius.ZHC4DF00_Class4'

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

MERGE AW_SRC.genius.ZHC4DF00_Class4 AS T
	USING
	( SELECT DISTINCT s1.C4C4CD , s1.C4RCID , s1.C4USQ4 , s1.C4C4SD , s1.C4C4DS , s1.C4C4K1 , s1.C4C4T3 , s1.C4C4C3 , s1.C4C4F1 , s1.C4C4F2 , s1.C4C4F3 , s1.C4C4F4 , s1.C4C4K2 , s1.C4GPFG , s1.C4C4T1 , s1.C4C4C1 
, s1.C4C4T2 , s1.C4C4C2 , CASE WHEN s1.CMTLVL IN ( 'I', 'U' ) THEN 'M' ELSE 'D' END AS CMTLVL  , s1.TMSTMP
		FROM AW_STG.genius.ZHC4DF00_Class4 s1 INNER JOIN (SELECT C4C4CD ,MAX(TMSTMP) as TMSTMP FROM AW_STG.genius.ZHC4DF00_Class4 group by C4C4CD  ) as s2 on s1.C4C4CD = s2.C4C4CD AND s1.tmstmp = s2.TMSTMP ) AS S 
ON (T.C4C4CD = S.C4C4CD)
WHEN MATCHED
THEN UPDATE
	SET 
T.C4C4CD = S.C4C4CD , T.C4RCID = S.C4RCID , T.C4USQ4 = S.C4USQ4 , T.C4C4SD = S.C4C4SD , T.C4C4DS = S.C4C4DS , T.C4C4K1 = S.C4C4K1 , T.C4C4T3 = S.C4C4T3 , T.C4C4C3 = S.C4C4C3 , T.C4C4F1 = S.C4C4F1 , T.C4C4F2 = S.C4C4F2 , T.C4C4F3 = S.C4C4F3 , T.C4C4F4 = S.C4C4F4 , T.C4C4K2 = S.C4C4K2 , T.C4GPFG = S.C4GPFG , T.C4C4T1 = S.C4C4T1 , T.C4C4C1 = S.C4C4C1 
, T.C4C4T2 = S.C4C4T2 , T.C4C4C2 = S.C4C4C2 , T.modified_datetime = S.TMSTMP,
T.deleted_from_source = CASE WHEN s.cmtlvl = 'D' THEN 1 ELSE T.deleted_from_source END
WHEN NOT MATCHED BY TARGET 
THEN 
	INSERT 
		(C4C4CD , C4RCID , C4USQ4 , C4C4SD , C4C4DS , C4C4K1 , C4C4T3 , C4C4C3 , C4C4F1 , C4C4F2 , C4C4F3 , C4C4F4 , C4C4K2 , C4GPFG , C4C4T1 , C4C4C1 
, C4C4T2 , C4C4C2 , TMSTMP)
	VALUES
		(C4C4CD , C4RCID , C4USQ4 , C4C4SD , C4C4DS , C4C4K1 , C4C4T3 , C4C4C3 , C4C4F1 , C4C4F2 , C4C4F3 , C4C4F4 , C4C4K2 , C4GPFG , C4C4T1 , C4C4C1 
, C4C4T2 , C4C4C2 , S.TMSTMP) ;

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
