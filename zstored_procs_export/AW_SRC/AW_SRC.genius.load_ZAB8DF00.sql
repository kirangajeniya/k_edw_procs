-- Database: AW_SRC
-- Schema: genius
-- Procedure: load_ZAB8DF00

CREATE PROC genius.load_ZAB8DF00

/*
-- Author: 			N Reilly
-- Date:			Sep 25 2011 
-- Description: 	Loads AW_SRC.genius.ZAB8DF00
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
SET @v_process_name = 'load_ZAB8DF00'
SET @v_source_name = 'AW_STG.genius.ZAB8DF00'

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

MERGE AW_SRC.genius.ZAB8DF00 AS T
	USING
	( SELECT DISTINCT s1.B8MHST , s1.B8MIST 
, s1.B8MJST , s1.B8GBSF , s1.B8CNCD , s1.B8SQTX , s1.B8MBST , s1.B8MCST , s1.B8MDST , s1.B8MEST , s1.B8MKST , s1.B8MLST , s1.B8MMST , s1.B8MNST , s1.B8MOST , s1.B8MPST , s1.B8MFST , s1.B8MGST , CASE WHEN s1.CMTLVL IN ( 'I', 'U' ) THEN 'M' ELSE 'D' END AS CMTLVL  , s1.TMSTMP
		FROM AW_STG.genius.ZAB8DF00 s1 INNER JOIN (SELECT B8CNCD ,MAX(TMSTMP) as TMSTMP FROM AW_STG.genius.ZAB8DF00 group by B8CNCD  ) as s2 on s1.B8CNCD = s2.B8CNCD AND s1.tmstmp = s2.TMSTMP ) AS S 
ON (T.B8CNCD = S.B8CNCD)
WHEN MATCHED
THEN UPDATE
	SET 
T.B8MHST = S.B8MHST , T.B8MIST = S.B8MIST 
, T.B8MJST = S.B8MJST , T.B8GBSF = S.B8GBSF , T.B8CNCD = S.B8CNCD , T.B8SQTX = S.B8SQTX , T.B8MBST = S.B8MBST , T.B8MCST = S.B8MCST , T.B8MDST = S.B8MDST , T.B8MEST = S.B8MEST , T.B8MKST = S.B8MKST , T.B8MLST = S.B8MLST , T.B8MMST = S.B8MMST , T.B8MNST = S.B8MNST , T.B8MOST = S.B8MOST , T.B8MPST = S.B8MPST , T.B8MFST = S.B8MFST , T.B8MGST = S.B8MGST , T.modified_datetime = S.TMSTMP,
T.deleted_from_source = CASE WHEN s.cmtlvl = 'D' THEN 1 ELSE T.deleted_from_source END
WHEN NOT MATCHED BY TARGET 
THEN 
	INSERT 
		(B8MHST , B8MIST 
, B8MJST , B8GBSF , B8CNCD , B8SQTX , B8MBST , B8MCST , B8MDST , B8MEST , B8MKST , B8MLST , B8MMST , B8MNST , B8MOST , B8MPST , B8MFST , B8MGST , TMSTMP)
	VALUES
		(B8MHST , B8MIST 
, B8MJST , B8GBSF , B8CNCD , B8SQTX , B8MBST , B8MCST , B8MDST , B8MEST , B8MKST , B8MLST , B8MMST , B8MNST , B8MOST , B8MPST , B8MFST , B8MGST , S.TMSTMP) ;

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
