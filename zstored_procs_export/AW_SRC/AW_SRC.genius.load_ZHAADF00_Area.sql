-- Database: AW_SRC
-- Schema: genius
-- Procedure: load_ZHAADF00_Area

CREATE PROC genius.load_ZHAADF00_Area

/*
-- Author: 			N Reilly
-- Date:			Sep 25 2011 
-- Description: 	Loads AW_SRC.genius.ZHAADF00_Area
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
SET @v_process_name = 'load_ZHAADF00_Area'
SET @v_source_name = 'AW_STG.genius.ZHAADF00_Area'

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

MERGE AW_SRC.genius.ZHAADF00_Area AS T
	USING
	( SELECT DISTINCT s1.AAAACD , s1.AARCID , s1.AAUSQ3 , s1.AAAAK1 , s1.AAAAK2 , s1.AAAASD , s1.AAAAF2 , s1.AAAAF3 , s1.AAAAF4 , s1.AAGPFG , s1.AAAADS , s1.AAAIFG , s1.AAA1C@ , s1.AAA2C@ 
, s1.AAA3C@ , s1.AAAAF1 , CASE WHEN s1.CMTLVL IN ( 'I', 'U' ) THEN 'M' ELSE 'D' END AS CMTLVL  , s1.TMSTMP
		FROM AW_STG.genius.ZHAADF00_Area s1 INNER JOIN (SELECT AAAACD ,MAX(TMSTMP) as TMSTMP FROM AW_STG.genius.ZHAADF00_Area group by AAAACD  ) as s2 on s1.AAAACD = s2.AAAACD AND s1.tmstmp = s2.TMSTMP ) AS S 
ON (T.AAAACD = S.AAAACD)
WHEN MATCHED
THEN UPDATE
	SET 
T.AAAACD = S.AAAACD , T.AARCID = S.AARCID , T.AAUSQ3 = S.AAUSQ3 , T.AAAAK1 = S.AAAAK1 , T.AAAAK2 = S.AAAAK2 , T.AAAASD = S.AAAASD , T.AAAAF2 = S.AAAAF2 , T.AAAAF3 = S.AAAAF3 , T.AAAAF4 = S.AAAAF4 , T.AAGPFG = S.AAGPFG , T.AAAADS = S.AAAADS , T.AAAIFG = S.AAAIFG , T.AAA1C@ = S.AAA1C@ , T.AAA2C@ = S.AAA2C@ 
, T.AAA3C@ = S.AAA3C@ , T.AAAAF1 = S.AAAAF1 , T.modified_datetime = S.TMSTMP,
T.deleted_from_source = CASE WHEN s.cmtlvl = 'D' THEN 1 ELSE T.deleted_from_source END
WHEN NOT MATCHED BY TARGET 
THEN 
	INSERT 
		(AAAACD , AARCID , AAUSQ3 , AAAAK1 , AAAAK2 , AAAASD , AAAAF2 , AAAAF3 , AAAAF4 , AAGPFG , AAAADS , AAAIFG , AAA1C@ , AAA2C@ 
, AAA3C@ , AAAAF1 , TMSTMP)
	VALUES
		(AAAACD , AARCID , AAUSQ3 , AAAAK1 , AAAAK2 , AAAASD , AAAAF2 , AAAAF3 , AAAAF4 , AAGPFG , AAAADS , AAAIFG , AAA1C@ , AAA2C@ 
, AAA3C@ , AAAAF1 , S.TMSTMP) ;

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
