-- Database: AW_SRC
-- Schema: genius
-- Procedure: load_ZHECDF00_PerilType

CREATE PROC genius.load_ZHECDF00_PerilType

/*
-- Author: 			N Reilly
-- Date:			Sep 25 2011 
-- Description: 	Loads AW_SRC.genius.ZHECDF00_PerilType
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
SET @v_process_name = 'load_ZHECDF00_PerilType'
SET @v_source_name = 'AW_STG.genius.ZHECDF00_PerilType'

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

MERGE AW_SRC.genius.ZHECDF00_PerilType AS T
	USING
	( SELECT DISTINCT s1.ECECTC , s1.ECECDC , s1.ECUSQ1 , s1.ECRCID , s1.ECECSD , s1.ECECC1 , s1.ECECC2 , s1.ECECF1 , s1.ECECF2 , s1.ECECF3 
, s1.ECECF4 , CASE WHEN s1.CMTLVL IN ( 'I', 'U' ) THEN 'M' ELSE 'D' END AS CMTLVL  , s1.TMSTMP
		FROM AW_STG.genius.ZHECDF00_PerilType s1 INNER JOIN (SELECT ECECTC ,MAX(TMSTMP) as TMSTMP FROM AW_STG.genius.ZHECDF00_PerilType group by ECECTC  ) as s2 on s1.ECECTC = s2.ECECTC AND s1.tmstmp = s2.TMSTMP ) AS S 
ON (T.ECECTC = S.ECECTC)
WHEN MATCHED
THEN UPDATE
	SET 
T.ECECTC = S.ECECTC , T.ECECDC = S.ECECDC , T.ECUSQ1 = S.ECUSQ1 , T.ECRCID = S.ECRCID , T.ECECSD = S.ECECSD , T.ECECC1 = S.ECECC1 , T.ECECC2 = S.ECECC2 , T.ECECF1 = S.ECECF1 , T.ECECF2 = S.ECECF2 , T.ECECF3 = S.ECECF3 
, T.ECECF4 = S.ECECF4 , T.modified_datetime = S.TMSTMP,
T.deleted_from_source = CASE WHEN s.cmtlvl = 'D' THEN 1 ELSE T.deleted_from_source END
WHEN NOT MATCHED BY TARGET 
THEN 
	INSERT 
		(ECECTC , ECECDC , ECUSQ1 , ECRCID , ECECSD , ECECC1 , ECECC2 , ECECF1 , ECECF2 , ECECF3 
, ECECF4 , TMSTMP)
	VALUES
		(ECECTC , ECECDC , ECUSQ1 , ECRCID , ECECSD , ECECC1 , ECECC2 , ECECF1 , ECECF2 , ECECF3 
, ECECF4 , S.TMSTMP) ;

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
