-- Database: AW_SRC
-- Schema: genius
-- Procedure: load_ZUEVDF00_PolicyEvent

CREATE PROC genius.load_ZUEVDF00_PolicyEvent

/*
-- Author: 			N Reilly
-- Date:			Sep 25 2011 
-- Description: 	Loads AW_SRC.genius.ZUEVDF00_PolicyEvent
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
SET @v_process_name = 'load_ZUEVDF00_PolicyEvent'
SET @v_source_name = 'AW_STG.genius.ZUEVDF00_PolicyEvent'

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

MERGE AW_SRC.genius.ZUEVDF00_PolicyEvent AS T
	USING
	( SELECT DISTINCT s1.EVPESQ , s1.EVPEED , s1.EVD5EZ , s1.EVUP20 , s1.EVNRGU 
, s1.EVEDT1 , s1.EVEDT2 , s1.EVPEV1 , s1.EVPEV2 
, s1.EVPEP1 , s1.EVPEP2 , s1.EVMANU , s1.EVMASE , s1.EVPEVC , s1.EVPEDS , s1.EVUSER , s1.EVPESM , s1.EVEVAL , s1.EVPEN1 , s1.EVPEN2 , s1.EVPEF1 , s1.EVPEF2 , s1.EVPEF3 , s1.EVEVLC , CASE WHEN s1.CMTLVL IN ( 'I', 'U' ) THEN 'M' ELSE 'D' END AS CMTLVL  , s1.TMSTMP
		FROM AW_STG.genius.ZUEVDF00_PolicyEvent s1 INNER JOIN (SELECT EVMANU , EVMASE ,MAX(TMSTMP) as TMSTMP FROM AW_STG.genius.ZUEVDF00_PolicyEvent group by EVMANU , EVMASE  ) as s2 on s1.EVMANU = s2.EVMANU AND s1.EVMASE = s2.EVMASE AND s1.tmstmp = s2.TMSTMP ) AS S 
ON (T.EVMANU = S.EVMANU AND T.EVMASE = S.EVMASE)
WHEN MATCHED
THEN UPDATE
	SET 
T.EVPESQ = S.EVPESQ , T.EVPEED = S.EVPEED , T.EVD5EZ = S.EVD5EZ , T.EVUP20 = S.EVUP20 , T.EVNRGU = S.EVNRGU 
, T.EVEDT1 = S.EVEDT1 , T.EVEDT2 = S.EVEDT2 , T.EVPEV1 = S.EVPEV1 , T.EVPEV2 = S.EVPEV2 
, T.EVPEP1 = S.EVPEP1 , T.EVPEP2 = S.EVPEP2 , T.EVMANU = S.EVMANU , T.EVMASE = S.EVMASE , T.EVPEVC = S.EVPEVC , T.EVPEDS = S.EVPEDS , T.EVUSER = S.EVUSER , T.EVPESM = S.EVPESM , T.EVEVAL = S.EVEVAL , T.EVPEN1 = S.EVPEN1 , T.EVPEN2 = S.EVPEN2 , T.EVPEF1 = S.EVPEF1 , T.EVPEF2 = S.EVPEF2 , T.EVPEF3 = S.EVPEF3 , T.EVEVLC = S.EVEVLC , T.modified_datetime = S.TMSTMP,
T.deleted_from_source = CASE WHEN s.cmtlvl = 'D' THEN 1 ELSE T.deleted_from_source END
WHEN NOT MATCHED BY TARGET 
THEN 
	INSERT 
		(EVPESQ , EVPEED , EVD5EZ , EVUP20 , EVNRGU 
, EVEDT1 , EVEDT2 , EVPEV1 , EVPEV2 
, EVPEP1 , EVPEP2 , EVMANU , EVMASE , EVPEVC , EVPEDS , EVUSER , EVPESM , EVEVAL , EVPEN1 , EVPEN2 , EVPEF1 , EVPEF2 , EVPEF3 , EVEVLC , TMSTMP)
	VALUES
		(EVPESQ , EVPEED , EVD5EZ , EVUP20 , EVNRGU 
, EVEDT1 , EVEDT2 , EVPEV1 , EVPEV2 
, EVPEP1 , EVPEP2 , EVMANU , EVMASE , EVPEVC , EVPEDS , EVUSER , EVPESM , EVEVAL , EVPEN1 , EVPEN2 , EVPEF1 , EVPEF2 , EVPEF3 , EVEVLC , S.TMSTMP) ;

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
