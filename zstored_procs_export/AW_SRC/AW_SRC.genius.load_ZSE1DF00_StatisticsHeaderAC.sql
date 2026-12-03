-- Database: AW_SRC
-- Schema: genius
-- Procedure: load_ZSE1DF00_StatisticsHeaderAC

CREATE PROC genius.load_ZSE1DF00_StatisticsHeaderAC

/*
-- Author: 			N Reilly
-- Date:			Sep 25 2011 
-- Description: 	Loads AW_SRC.genius.ZSE1DF00_StatisticsHeaderAC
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
SET @v_process_name = 'load_ZSE1DF00_StatisticsHeaderAC'
SET @v_source_name = 'AW_STG.genius.ZSE1DF00_StatisticsHeaderAC'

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

MERGE AW_SRC.genius.ZSE1DF00_StatisticsHeaderAC AS T
	USING
	( SELECT DISTINCT s1.E1E0CD , s1.E1E1X1 , s1.E1E1X2 , s1.E1E1D1 , s1.E1E1D2 , s1.E1E1D3 
, s1.E1QTIN , s1.E1DUDT , s1.E1E1V1 , s1.E1JBUS , s1.E1E1O1 , s1.E1E1O2 , s1.E1E1PS , s1.E1E1DS , s1.E1E1F3 , s1.E1E1F4 , s1.E1E1F5 , s1.E1E1F6 , s1.E1E1F7 , s1.E1E1F8 , s1.E1E1FA , s1.E1E1FB , s1.E1E1FC , s1.E1E1FD , s1.E1E1F1 , s1.E1E1F2 
, CASE WHEN s1.CMTLVL IN ( 'I', 'U' ) THEN 'M' ELSE 'D' END AS CMTLVL  , s1.TMSTMP
		FROM AW_STG.genius.ZSE1DF00_StatisticsHeaderAC s1 INNER JOIN (SELECT E1E0CD ,MAX(TMSTMP) as TMSTMP FROM AW_STG.genius.ZSE1DF00_StatisticsHeaderAC group by E1E0CD  ) as s2 on s1.E1E0CD = s2.E1E0CD AND s1.tmstmp = s2.TMSTMP ) AS S 
ON (T.E1E0CD = S.E1E0CD)
WHEN MATCHED
THEN UPDATE
	SET 
T.E1E0CD = S.E1E0CD , T.E1E1X1 = S.E1E1X1 , T.E1E1X2 = S.E1E1X2 , T.E1E1D1 = S.E1E1D1 , T.E1E1D2 = S.E1E1D2 , T.E1E1D3 = S.E1E1D3 
, T.E1QTIN = S.E1QTIN , T.E1DUDT = S.E1DUDT , T.E1E1V1 = S.E1E1V1 , T.E1JBUS = S.E1JBUS , T.E1E1O1 = S.E1E1O1 , T.E1E1O2 = S.E1E1O2 , T.E1E1PS = S.E1E1PS , T.E1E1DS = S.E1E1DS , T.E1E1F3 = S.E1E1F3 , T.E1E1F4 = S.E1E1F4 , T.E1E1F5 = S.E1E1F5 , T.E1E1F6 = S.E1E1F6 , T.E1E1F7 = S.E1E1F7 , T.E1E1F8 = S.E1E1F8 , T.E1E1FA = S.E1E1FA , T.E1E1FB = S.E1E1FB , T.E1E1FC = S.E1E1FC , T.E1E1FD = S.E1E1FD , T.E1E1F1 = S.E1E1F1 , T.E1E1F2 = S.E1E1F2 
, T.modified_datetime = S.TMSTMP,
T.deleted_from_source = CASE WHEN s.cmtlvl = 'D' THEN 1 ELSE T.deleted_from_source END
WHEN NOT MATCHED BY TARGET 
THEN 
	INSERT 
		(E1E0CD , E1E1X1 , E1E1X2 , E1E1D1 , E1E1D2 , E1E1D3 
, E1QTIN , E1DUDT , E1E1V1 , E1JBUS , E1E1O1 , E1E1O2 , E1E1PS , E1E1DS , E1E1F3 , E1E1F4 , E1E1F5 , E1E1F6 , E1E1F7 , E1E1F8 , E1E1FA , E1E1FB , E1E1FC , E1E1FD , E1E1F1 , E1E1F2 
, TMSTMP)
	VALUES
		(E1E0CD , E1E1X1 , E1E1X2 , E1E1D1 , E1E1D2 , E1E1D3 
, E1QTIN , E1DUDT , E1E1V1 , E1JBUS , E1E1O1 , E1E1O2 , E1E1PS , E1E1DS , E1E1F3 , E1E1F4 , E1E1F5 , E1E1F6 , E1E1F7 , E1E1F8 , E1E1FA , E1E1FB , E1E1FC , E1E1FD , E1E1F1 , E1E1F2 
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
