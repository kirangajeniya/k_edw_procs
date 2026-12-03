-- Database: AW_SRC
-- Schema: genius
-- Procedure: load_ICRUREP_INCASRevenueCode

CREATE PROC genius.load_ICRUREP_INCASRevenueCode

/*
-- Author: 			N Reilly
-- Date:			Sep 25 2011 
-- Description: 	Loads AW_SRC.genius.ICRUREP_INCASRevenueCode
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
SET @v_process_name = 'load_ICRUREP_INCASRevenueCode'
SET @v_source_name = 'AW_STG.genius.ICRUREP_INCASRevenueCode'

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

MERGE AW_SRC.genius.ICRUREP_INCASRevenueCode AS T
	USING
	( SELECT DISTINCT s1.IADOSQ , s1.IRDB01 , s1.IRDB02 , s1.IRDB03 , s1.IRDB04 , s1.IRDB06 , s1.IARVCD , s1.IARZFG , s1.IAAMCD , s1.IAAMDS , s1.IAAMSD , s1.IAPRFG 
, s1.IACMFG , s1.IRDB07 , s1.IADOSG 
, s1.IAOLNM , s1.IARCFD , s1.IAXDFG , s1.IARVFG , s1.IACMTY , s1.IAXDTY , s1.IAEXFG , CASE WHEN s1.CMTLVL IN ( 'I', 'U' ) THEN 'M' ELSE 'D' END AS CMTLVL  , s1.TMSTMP
		FROM AW_STG.genius.ICRUREP_INCASRevenueCode s1 INNER JOIN (SELECT IAAMCD ,MAX(TMSTMP) as TMSTMP FROM AW_STG.genius.ICRUREP_INCASRevenueCode group by IAAMCD  ) as s2 on s1.IAAMCD = s2.IAAMCD AND s1.tmstmp = s2.TMSTMP ) AS S 
ON (T.IAAMCD = S.IAAMCD)
WHEN MATCHED
THEN UPDATE
	SET 
T.IADOSQ = S.IADOSQ , T.IRDB01 = S.IRDB01 , T.IRDB02 = S.IRDB02 , T.IRDB03 = S.IRDB03 , T.IRDB04 = S.IRDB04 , T.IRDB06 = S.IRDB06 , T.IARVCD = S.IARVCD , T.IARZFG = S.IARZFG , T.IAAMCD = S.IAAMCD , T.IAAMDS = S.IAAMDS , T.IAAMSD = S.IAAMSD , T.IAPRFG = S.IAPRFG 
, T.IACMFG = S.IACMFG , T.IRDB07 = S.IRDB07 , T.IADOSG = S.IADOSG 
, T.IAOLNM = S.IAOLNM , T.IARCFD = S.IARCFD , T.IAXDFG = S.IAXDFG , T.IARVFG = S.IARVFG , T.IACMTY = S.IACMTY , T.IAXDTY = S.IAXDTY , T.IAEXFG = S.IAEXFG , T.modified_datetime = S.TMSTMP,
T.deleted_from_source = CASE WHEN s.cmtlvl = 'D' THEN 1 ELSE T.deleted_from_source END
WHEN NOT MATCHED BY TARGET 
THEN 
	INSERT 
		(IADOSQ , IRDB01 , IRDB02 , IRDB03 , IRDB04 , IRDB06 , IARVCD , IARZFG , IAAMCD , IAAMDS , IAAMSD , IAPRFG 
, IACMFG , IRDB07 , IADOSG 
, IAOLNM , IARCFD , IAXDFG , IARVFG , IACMTY , IAXDTY , IAEXFG , TMSTMP)
	VALUES
		(IADOSQ , IRDB01 , IRDB02 , IRDB03 , IRDB04 , IRDB06 , IARVCD , IARZFG , IAAMCD , IAAMDS , IAAMSD , IAPRFG 
, IACMFG , IRDB07 , IADOSG 
, IAOLNM , IARCFD , IAXDFG , IARVFG , IACMTY , IAXDTY , IAEXFG , S.TMSTMP) ;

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
