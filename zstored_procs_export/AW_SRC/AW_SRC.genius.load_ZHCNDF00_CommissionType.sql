-- Database: AW_SRC
-- Schema: genius
-- Procedure: load_ZHCNDF00_CommissionType

CREATE PROC genius.load_ZHCNDF00_CommissionType

/*
-- Author: 			N Reilly
-- Date:			Sep 25 2011 
-- Description: 	Loads AW_SRC.genius.ZHCNDF00_CommissionType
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
SET @v_process_name = 'load_ZHCNDF00_CommissionType'
SET @v_source_name = 'AW_STG.genius.ZHCNDF00_CommissionType'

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

MERGE AW_SRC.genius.ZHCNDF00_CommissionType AS T
	USING
	( SELECT DISTINCT s1.CNCMF7 , s1.CNCMF8 , s1.CNCNC2 , s1.CNCNF1 , s1.CNCNF2 , s1.CNCNF3 
, s1.CNCNF4 , s1.CNCMF5 , s1.CNCNTY , s1.CNUSQ5 , s1.CNRCID , s1.CNCNDS , s1.CNCNSD , s1.CNCNC1 , s1.CNCMF6 , CASE WHEN s1.CMTLVL IN ( 'I', 'U' ) THEN 'M' ELSE 'D' END AS CMTLVL  , s1.TMSTMP
		FROM AW_STG.genius.ZHCNDF00_CommissionType s1 INNER JOIN (SELECT CNCNTY ,MAX(TMSTMP) as TMSTMP FROM AW_STG.genius.ZHCNDF00_CommissionType group by CNCNTY  ) as s2 on s1.CNCNTY = s2.CNCNTY AND s1.tmstmp = s2.TMSTMP ) AS S 
ON (T.CNCNTY = S.CNCNTY)
WHEN MATCHED
THEN UPDATE
	SET 
T.CNCMF7 = S.CNCMF7 , T.CNCMF8 = S.CNCMF8 , T.CNCNC2 = S.CNCNC2 , T.CNCNF1 = S.CNCNF1 , T.CNCNF2 = S.CNCNF2 , T.CNCNF3 = S.CNCNF3 
, T.CNCNF4 = S.CNCNF4 , T.CNCMF5 = S.CNCMF5 , T.CNCNTY = S.CNCNTY , T.CNUSQ5 = S.CNUSQ5 , T.CNRCID = S.CNRCID , T.CNCNDS = S.CNCNDS , T.CNCNSD = S.CNCNSD , T.CNCNC1 = S.CNCNC1 , T.CNCMF6 = S.CNCMF6 , T.modified_datetime = S.TMSTMP,
T.deleted_from_source = CASE WHEN s.cmtlvl = 'D' THEN 1 ELSE T.deleted_from_source END
WHEN NOT MATCHED BY TARGET 
THEN 
	INSERT 
		(CNCMF7 , CNCMF8 , CNCNC2 , CNCNF1 , CNCNF2 , CNCNF3 
, CNCNF4 , CNCMF5 , CNCNTY , CNUSQ5 , CNRCID , CNCNDS , CNCNSD , CNCNC1 , CNCMF6 , TMSTMP)
	VALUES
		(CNCMF7 , CNCMF8 , CNCNC2 , CNCNF1 , CNCNF2 , CNCNF3 
, CNCNF4 , CNCMF5 , CNCNTY , CNUSQ5 , CNRCID , CNCNDS , CNCNSD , CNCNC1 , CNCMF6 , S.TMSTMP) ;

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
