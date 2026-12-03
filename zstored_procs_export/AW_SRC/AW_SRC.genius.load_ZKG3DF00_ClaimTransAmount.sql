-- Database: AW_SRC
-- Schema: genius
-- Procedure: load_ZKG3DF00_ClaimTransAmount

CREATE PROC genius.load_ZKG3DF00_ClaimTransAmount

/*
-- Author: 			N Reilly
-- Date:			Sep 25 2011 
-- Description: 	Loads AW_SRC.genius.ZKG3DF00_ClaimTransAmount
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
SET @v_process_name = 'load_ZKG3DF00_ClaimTransAmount'
SET @v_source_name = 'AW_STG.genius.ZKG3DF00_ClaimTransAmount'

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

MERGE AW_SRC.genius.ZKG3DF00_ClaimTransAmount AS T
	USING
	( SELECT DISTINCT s1.G3FANO , s1.G3FBCD , s1.G3F3CD , s1.G3F8CD , s1.G3F8TO , s1.G3F8MO , s1.G3F8TA , s1.G3F8MA , s1.G3F8TB , s1.G3F8MB 
, s1.G3OLDT , s1.G3R6QQ 
, s1.G3G3PO , s1.G3G3M1 , s1.G3G3M2 , s1.G3AMCD , s1.G3GGOT , s1.G3G3AD , s1.G3G3F0 , s1.G3G3F4 , s1.G3G3F5 , s1.G3G3F6 , s1.G3G3F7 , s1.G3G3F8 , s1.G3G3F9 
, s1.G3G3P1 , s1.G3G3P2 , s1.G3E3F1 , s1.G3G3F1 , s1.G3G3F2 , s1.G3G3F3 , CASE WHEN s1.CMTLVL IN ( 'I', 'U' ) THEN 'M' ELSE 'D' END AS CMTLVL  , s1.TMSTMP
		FROM AW_STG.genius.ZKG3DF00_ClaimTransAmount s1 INNER JOIN (SELECT G3FANO , G3FBCD , G3F3CD , G3F8CD ,MAX(TMSTMP) as TMSTMP FROM AW_STG.genius.ZKG3DF00_ClaimTransAmount group by G3FANO , G3FBCD , G3F3CD , G3F8CD  ) as s2 on s1.G3FANO = s2.G3FANO AND s1.G3FBCD = s2.G3FBCD AND s1.G3F3CD = s2.G3F3CD AND s1.G3F8CD = s2.G3F8CD AND s1.tmstmp = s2.TMSTMP ) AS S 
ON (T.G3FANO = S.G3FANO AND T.G3FBCD = S.G3FBCD AND T.G3F3CD = S.G3F3CD AND T.G3F8CD = S.G3F8CD)
WHEN MATCHED
THEN UPDATE
	SET 
T.G3FANO = S.G3FANO , T.G3FBCD = S.G3FBCD , T.G3F3CD = S.G3F3CD , T.G3F8CD = S.G3F8CD , T.G3F8TO = S.G3F8TO , T.G3F8MO = S.G3F8MO , T.G3F8TA = S.G3F8TA , T.G3F8MA = S.G3F8MA , T.G3F8TB = S.G3F8TB , T.G3F8MB = S.G3F8MB 
, T.G3OLDT = S.G3OLDT , T.G3R6QQ = S.G3R6QQ 
, T.G3G3PO = S.G3G3PO , T.G3G3M1 = S.G3G3M1 , T.G3G3M2 = S.G3G3M2 , T.G3AMCD = S.G3AMCD , T.G3GGOT = S.G3GGOT , T.G3G3AD = S.G3G3AD , T.G3G3F0 = S.G3G3F0 , T.G3G3F4 = S.G3G3F4 , T.G3G3F5 = S.G3G3F5 , T.G3G3F6 = S.G3G3F6 , T.G3G3F7 = S.G3G3F7 , T.G3G3F8 = S.G3G3F8 , T.G3G3F9 = S.G3G3F9 
, T.G3G3P1 = S.G3G3P1 , T.G3G3P2 = S.G3G3P2 , T.G3E3F1 = S.G3E3F1 , T.G3G3F1 = S.G3G3F1 , T.G3G3F2 = S.G3G3F2 , T.G3G3F3 = S.G3G3F3 , T.modified_datetime = S.TMSTMP,
T.deleted_from_source = CASE WHEN s.cmtlvl = 'D' THEN 1 ELSE T.deleted_from_source END
WHEN NOT MATCHED BY TARGET 
THEN 
	INSERT 
		(G3FANO , G3FBCD , G3F3CD , G3F8CD , G3F8TO , G3F8MO , G3F8TA , G3F8MA , G3F8TB , G3F8MB 
, G3OLDT , G3R6QQ 
, G3G3PO , G3G3M1 , G3G3M2 , G3AMCD , G3GGOT , G3G3AD , G3G3F0 , G3G3F4 , G3G3F5 , G3G3F6 , G3G3F7 , G3G3F8 , G3G3F9 
, G3G3P1 , G3G3P2 , G3E3F1 , G3G3F1 , G3G3F2 , G3G3F3 , TMSTMP)
	VALUES
		(G3FANO , G3FBCD , G3F3CD , G3F8CD , G3F8TO , G3F8MO , G3F8TA , G3F8MA , G3F8TB , G3F8MB 
, G3OLDT , G3R6QQ 
, G3G3PO , G3G3M1 , G3G3M2 , G3AMCD , G3GGOT , G3G3AD , G3G3F0 , G3G3F4 , G3G3F5 , G3G3F6 , G3G3F7 , G3G3F8 , G3G3F9 
, G3G3P1 , G3G3P2 , G3E3F1 , G3G3F1 , G3G3F2 , G3G3F3 , S.TMSTMP) ;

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
