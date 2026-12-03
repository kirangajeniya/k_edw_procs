-- Database: AW_SRC
-- Schema: genius
-- Procedure: load_ZKF1DF00_ClaimSummary

CREATE PROC genius.load_ZKF1DF00_ClaimSummary

/*
-- Author: 			N Reilly
-- Date:			Sep 25 2011 
-- Description: 	Loads AW_SRC.genius.ZKF1DF00_ClaimSummary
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
SET @v_process_name = 'load_ZKF1DF00_ClaimSummary'
SET @v_source_name = 'AW_STG.genius.ZKF1DF00_ClaimSummary'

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

MERGE AW_SRC.genius.ZKF1DF00_ClaimSummary AS T
	USING
	( SELECT DISTINCT s1.F1F1F2 
, s1.F1F1F3 , s1.F1F1M2 
, s1.F1F1FC , s1.F1F1AU , s1.F1F1NC , s1.F1F1LT , s1.F1F1CP , s1.F1FANO , s1.F1FBCD , s1.F1F1CD , s1.F1F1PO , s1.F1F1PA , s1.F1F1PB , s1.F1F12D , s1.F1F13O , s1.F1F13A , s1.F1F13B , s1.F1F13D , s1.F1F11A , s1.F1F11B , s1.F1F11D , s1.F1F12O , s1.F1F12A 
, s1.F1F12B , s1.F1F1PD , s1.F1F1OO 
, s1.F1F1OA , s1.F1F1OB , s1.F1F1OD , s1.F1F11O , s1.F1F1AC , s1.F1F1OC , s1.F1F1MN , s1.F1F1MS , s1.F1F1SS , s1.F1F1M1 , s1.F1F1RS , s1.F1F1OT , s1.F1F1PT , s1.F1F1FN , s1.F1F1TB , CASE WHEN s1.CMTLVL IN ( 'I', 'U' ) THEN 'M' ELSE 'D' END AS CMTLVL  , s1.TMSTMP
		FROM AW_STG.genius.ZKF1DF00_ClaimSummary s1 INNER JOIN (SELECT F1FANO , F1FBCD , F1F1CD ,MAX(TMSTMP) as TMSTMP FROM AW_STG.genius.ZKF1DF00_ClaimSummary group by F1FANO , F1FBCD , F1F1CD  ) as s2 on s1.F1FANO = s2.F1FANO AND s1.F1FBCD = s2.F1FBCD AND s1.F1F1CD = s2.F1F1CD AND s1.tmstmp = s2.TMSTMP ) AS S 
ON (T.F1FANO = S.F1FANO AND T.F1FBCD = S.F1FBCD AND T.F1F1CD = S.F1F1CD)
WHEN MATCHED
THEN UPDATE
	SET 
T.F1F1F2 = S.F1F1F2 
, T.F1F1F3 = S.F1F1F3 , T.F1F1M2 = S.F1F1M2 
, T.F1F1FC = S.F1F1FC , T.F1F1AU = S.F1F1AU , T.F1F1NC = S.F1F1NC , T.F1F1LT = S.F1F1LT , T.F1F1CP = S.F1F1CP , T.F1FANO = S.F1FANO , T.F1FBCD = S.F1FBCD , T.F1F1CD = S.F1F1CD , T.F1F1PO = S.F1F1PO , T.F1F1PA = S.F1F1PA , T.F1F1PB = S.F1F1PB , T.F1F12D = S.F1F12D , T.F1F13O = S.F1F13O , T.F1F13A = S.F1F13A , T.F1F13B = S.F1F13B , T.F1F13D = S.F1F13D , T.F1F11A = S.F1F11A , T.F1F11B = S.F1F11B , T.F1F11D = S.F1F11D , T.F1F12O = S.F1F12O , T.F1F12A = S.F1F12A 
, T.F1F12B = S.F1F12B , T.F1F1PD = S.F1F1PD , T.F1F1OO = S.F1F1OO 
, T.F1F1OA = S.F1F1OA , T.F1F1OB = S.F1F1OB , T.F1F1OD = S.F1F1OD , T.F1F11O = S.F1F11O , T.F1F1AC = S.F1F1AC , T.F1F1OC = S.F1F1OC , T.F1F1MN = S.F1F1MN , T.F1F1MS = S.F1F1MS , T.F1F1SS = S.F1F1SS , T.F1F1M1 = S.F1F1M1 , T.F1F1RS = S.F1F1RS , T.F1F1OT = S.F1F1OT , T.F1F1PT = S.F1F1PT , T.F1F1FN = S.F1F1FN , T.F1F1TB = S.F1F1TB , T.modified_datetime = S.TMSTMP,
T.deleted_from_source = CASE WHEN s.cmtlvl = 'D' THEN 1 ELSE T.deleted_from_source END
WHEN NOT MATCHED BY TARGET 
THEN 
	INSERT 
		(F1F1F2 
, F1F1F3 , F1F1M2 
, F1F1FC , F1F1AU , F1F1NC , F1F1LT , F1F1CP , F1FANO , F1FBCD , F1F1CD , F1F1PO , F1F1PA , F1F1PB , F1F12D , F1F13O , F1F13A , F1F13B , F1F13D , F1F11A , F1F11B , F1F11D , F1F12O , F1F12A 
, F1F12B , F1F1PD , F1F1OO 
, F1F1OA , F1F1OB , F1F1OD , F1F11O , F1F1AC , F1F1OC , F1F1MN , F1F1MS , F1F1SS , F1F1M1 , F1F1RS , F1F1OT , F1F1PT , F1F1FN , F1F1TB , TMSTMP)
	VALUES
		(F1F1F2 
, F1F1F3 , F1F1M2 
, F1F1FC , F1F1AU , F1F1NC , F1F1LT , F1F1CP , F1FANO , F1FBCD , F1F1CD , F1F1PO , F1F1PA , F1F1PB , F1F12D , F1F13O , F1F13A , F1F13B , F1F13D , F1F11A , F1F11B , F1F11D , F1F12O , F1F12A 
, F1F12B , F1F1PD , F1F1OO 
, F1F1OA , F1F1OB , F1F1OD , F1F11O , F1F1AC , F1F1OC , F1F1MN , F1F1MS , F1F1SS , F1F1M1 , F1F1RS , F1F1OT , F1F1PT , F1F1FN , F1F1TB , S.TMSTMP) ;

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
