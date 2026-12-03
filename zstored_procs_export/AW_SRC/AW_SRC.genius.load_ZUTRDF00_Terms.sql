-- Database: AW_SRC
-- Schema: genius
-- Procedure: load_ZUTRDF00_Terms

CREATE PROC genius.load_ZUTRDF00_Terms

/*
-- Author: 			N Reilly
-- Date:			Sep 25 2011 
-- Description: 	Loads AW_SRC.genius.ZUTRDF00_Terms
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
SET @v_process_name = 'load_ZUTRDF00_Terms'
SET @v_source_name = 'AW_STG.genius.ZUTRDF00_Terms'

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

MERGE AW_SRC.genius.ZUTRDF00_Terms AS T
	USING
	( SELECT DISTINCT s1.TRTCRD , s1.TRTDT1 , s1.TRNOIN , s1.TRTRDS 
, s1.TRTRDE , s1.TRTRSX , s1.TRTRXR , s1.TRTRER , s1.TRMANU , s1.TRMASE , s1.TRTRSQ , s1.TRCTCD , s1.TRRYCD , s1.TRCCCD , s1.TRTFL3 , s1.TRTFL4 , s1.TRTRMS , s1.TRTRLF , s1.TRTRPF , s1.TRSDLP , s1.TRTFL1 
, s1.TRTFL2 , s1.TRPSCD , s1.TRACCR , s1.TROGCU 
, s1.TRCNTY , s1.TRPRCD , s1.TRFRCD , s1.TRTRNG , s1.TRTRDC , s1.TRTENC , s1.TRTRAD , s1.TRTRWC , s1.TRTRSC , CASE WHEN s1.CMTLVL IN ( 'I', 'U' ) THEN 'M' ELSE 'D' END AS CMTLVL  , s1.TMSTMP
		FROM AW_STG.genius.ZUTRDF00_Terms s1 INNER JOIN (SELECT TRMANU , TRMASE ,MAX(TMSTMP) as TMSTMP FROM AW_STG.genius.ZUTRDF00_Terms group by TRMANU , TRMASE  ) as s2 on s1.TRMANU = s2.TRMANU AND s1.TRMASE = s2.TRMASE AND s1.tmstmp = s2.TMSTMP ) AS S 
ON (T.TRMANU = S.TRMANU AND T.TRMASE = S.TRMASE)
WHEN MATCHED
THEN UPDATE
	SET 
T.TRTCRD = S.TRTCRD , T.TRTDT1 = S.TRTDT1 , T.TRNOIN = S.TRNOIN , T.TRTRDS = S.TRTRDS 
, T.TRTRDE = S.TRTRDE , T.TRTRSX = S.TRTRSX , T.TRTRXR = S.TRTRXR , T.TRTRER = S.TRTRER , T.TRMANU = S.TRMANU , T.TRMASE = S.TRMASE , T.TRTRSQ = S.TRTRSQ , T.TRCTCD = S.TRCTCD , T.TRRYCD = S.TRRYCD , T.TRCCCD = S.TRCCCD , T.TRTFL3 = S.TRTFL3 , T.TRTFL4 = S.TRTFL4 , T.TRTRMS = S.TRTRMS , T.TRTRLF = S.TRTRLF , T.TRTRPF = S.TRTRPF , T.TRSDLP = S.TRSDLP , T.TRTFL1 = S.TRTFL1 
, T.TRTFL2 = S.TRTFL2 , T.TRPSCD = S.TRPSCD , T.TRACCR = S.TRACCR , T.TROGCU = S.TROGCU 
, T.TRCNTY = S.TRCNTY , T.TRPRCD = S.TRPRCD , T.TRFRCD = S.TRFRCD , T.TRTRNG = S.TRTRNG , T.TRTRDC = S.TRTRDC , T.TRTENC = S.TRTENC , T.TRTRAD = S.TRTRAD , T.TRTRWC = S.TRTRWC , T.TRTRSC = S.TRTRSC , T.modified_datetime = S.TMSTMP,
T.deleted_from_source = CASE WHEN s.cmtlvl = 'D' THEN 1 ELSE T.deleted_from_source END
WHEN NOT MATCHED BY TARGET 
THEN 
	INSERT 
		(TRTCRD , TRTDT1 , TRNOIN , TRTRDS 
, TRTRDE , TRTRSX , TRTRXR , TRTRER , TRMANU , TRMASE , TRTRSQ , TRCTCD , TRRYCD , TRCCCD , TRTFL3 , TRTFL4 , TRTRMS , TRTRLF , TRTRPF , TRSDLP , TRTFL1 
, TRTFL2 , TRPSCD , TRACCR , TROGCU 
, TRCNTY , TRPRCD , TRFRCD , TRTRNG , TRTRDC , TRTENC , TRTRAD , TRTRWC , TRTRSC , TMSTMP)
	VALUES
		(TRTCRD , TRTDT1 , TRNOIN , TRTRDS 
, TRTRDE , TRTRSX , TRTRXR , TRTRER , TRMANU , TRMASE , TRTRSQ , TRCTCD , TRRYCD , TRCCCD , TRTFL3 , TRTFL4 , TRTRMS , TRTRLF , TRTRPF , TRSDLP , TRTFL1 
, TRTFL2 , TRPSCD , TRACCR , TROGCU 
, TRCNTY , TRPRCD , TRFRCD , TRTRNG , TRTRDC , TRTENC , TRTRAD , TRTRWC , TRTRSC , S.TMSTMP) ;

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
