-- Database: AW_SRC
-- Schema: genius
-- Procedure: load_ZHC1DF00_Class1

CREATE PROC genius.load_ZHC1DF00_Class1

/*
-- Author: 			N Reilly
-- Date:			Sep 25 2011 
-- Description: 	Loads AW_SRC.genius.ZHC1DF00_Class1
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
SET @v_process_name = 'load_ZHC1DF00_Class1'
SET @v_source_name = 'AW_STG.genius.ZHC1DF00_Class1'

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

MERGE AW_SRC.genius.ZHC1DF00_Class1 AS T
	USING
	( SELECT DISTINCT s1.C1C1CD , s1.C1RCID , s1.C1USQ4 , s1.C1C1SD , s1.C1C1DS , s1.C1C1K1 , s1.C1C1T3 , s1.C1C1C3 , s1.C1C1F1 , s1.C1C1F2 , s1.C1C1F3 , s1.C1C1F4 , s1.C1C1K2 , s1.C1GPFG , s1.C1C1T1 , s1.C1C1C1 
, s1.C1C1T2 , s1.C1C1C2 , CASE WHEN s1.CMTLVL IN ( 'I', 'U' ) THEN 'M' ELSE 'D' END AS CMTLVL  , s1.TMSTMP
		FROM AW_STG.genius.ZHC1DF00_Class1 s1 INNER JOIN (SELECT C1C1CD ,MAX(TMSTMP) as TMSTMP FROM AW_STG.genius.ZHC1DF00_Class1 group by C1C1CD  ) as s2 on s1.C1C1CD = s2.C1C1CD AND s1.tmstmp = s2.TMSTMP ) AS S 
ON (T.C1C1CD = S.C1C1CD)
WHEN MATCHED
THEN UPDATE
	SET 
T.C1C1CD = S.C1C1CD , T.C1RCID = S.C1RCID , T.C1USQ4 = S.C1USQ4 , T.C1C1SD = S.C1C1SD , T.C1C1DS = S.C1C1DS , T.C1C1K1 = S.C1C1K1 , T.C1C1T3 = S.C1C1T3 , T.C1C1C3 = S.C1C1C3 , T.C1C1F1 = S.C1C1F1 , T.C1C1F2 = S.C1C1F2 , T.C1C1F3 = S.C1C1F3 , T.C1C1F4 = S.C1C1F4 , T.C1C1K2 = S.C1C1K2 , T.C1GPFG = S.C1GPFG , T.C1C1T1 = S.C1C1T1 , T.C1C1C1 = S.C1C1C1 
, T.C1C1T2 = S.C1C1T2 , T.C1C1C2 = S.C1C1C2 , T.modified_datetime = S.TMSTMP,
T.deleted_from_source = CASE WHEN s.cmtlvl = 'D' THEN 1 ELSE T.deleted_from_source END
WHEN NOT MATCHED BY TARGET 
THEN 
	INSERT 
		(C1C1CD , C1RCID , C1USQ4 , C1C1SD , C1C1DS , C1C1K1 , C1C1T3 , C1C1C3 , C1C1F1 , C1C1F2 , C1C1F3 , C1C1F4 , C1C1K2 , C1GPFG , C1C1T1 , C1C1C1 
, C1C1T2 , C1C1C2 , TMSTMP)
	VALUES
		(C1C1CD , C1RCID , C1USQ4 , C1C1SD , C1C1DS , C1C1K1 , C1C1T3 , C1C1C3 , C1C1F1 , C1C1F2 , C1C1F3 , C1C1F4 , C1C1K2 , C1GPFG , C1C1T1 , C1C1C1 
, C1C1T2 , C1C1C2 , S.TMSTMP) ;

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
