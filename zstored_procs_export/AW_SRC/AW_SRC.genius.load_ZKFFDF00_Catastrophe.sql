-- Database: AW_SRC
-- Schema: genius
-- Procedure: load_ZKFFDF00_Catastrophe

CREATE PROC genius.load_ZKFFDF00_Catastrophe

/*
-- Author: 			N Reilly
-- Date:			Sep 25 2011 
-- Description: 	Loads AW_SRC.genius.ZKFFDF00_Catastrophe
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
SET @v_process_name = 'load_ZKFFDF00_Catastrophe'
SET @v_source_name = 'AW_STG.genius.ZKFFDF00_Catastrophe'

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

MERGE AW_SRC.genius.ZKFFDF00_Catastrophe AS T
	USING
	( SELECT DISTINCT s1.FFFFDF , s1.FFFFDT , s1.FFNRGU 
, s1.FFFFQU , s1.FFFFCD , s1.FFFFSD , s1.FFFFDS , s1.FFFFC1 , s1.FFFFC2 , s1.FFFFRC , s1.FFA1CD , s1.FFA2CD , s1.FFA3CD , s1.FFFQCD , s1.FFFFF1 , s1.FFFFF2 
, s1.FFFFF3 , s1.FFFFF4 , s1.FFFFEX , s1.FFFFRQ , CASE WHEN s1.CMTLVL IN ( 'I', 'U' ) THEN 'M' ELSE 'D' END AS CMTLVL  , s1.TMSTMP
		FROM AW_STG.genius.ZKFFDF00_Catastrophe s1 INNER JOIN (SELECT FFFFQU , FFFFCD ,MAX(TMSTMP) as TMSTMP FROM AW_STG.genius.ZKFFDF00_Catastrophe group by FFFFQU , FFFFCD  ) as s2 on s1.FFFFQU = s2.FFFFQU AND s1.FFFFCD = s2.FFFFCD AND s1.tmstmp = s2.TMSTMP ) AS S 
ON (T.FFFFQU = S.FFFFQU AND T.FFFFCD = S.FFFFCD)
WHEN MATCHED
THEN UPDATE
	SET 
T.FFFFDF = S.FFFFDF , T.FFFFDT = S.FFFFDT , T.FFNRGU = S.FFNRGU 
, T.FFFFQU = S.FFFFQU , T.FFFFCD = S.FFFFCD , T.FFFFSD = S.FFFFSD , T.FFFFDS = S.FFFFDS , T.FFFFC1 = S.FFFFC1 , T.FFFFC2 = S.FFFFC2 , T.FFFFRC = S.FFFFRC , T.FFA1CD = S.FFA1CD , T.FFA2CD = S.FFA2CD , T.FFA3CD = S.FFA3CD , T.FFFQCD = S.FFFQCD , T.FFFFF1 = S.FFFFF1 , T.FFFFF2 = S.FFFFF2 
, T.FFFFF3 = S.FFFFF3 , T.FFFFF4 = S.FFFFF4 , T.FFFFEX = S.FFFFEX , T.FFFFRQ = S.FFFFRQ , T.modified_datetime = S.TMSTMP,
T.deleted_from_source = CASE WHEN s.cmtlvl = 'D' THEN 1 ELSE T.deleted_from_source END
WHEN NOT MATCHED BY TARGET 
THEN 
	INSERT 
		(FFFFDF , FFFFDT , FFNRGU 
, FFFFQU , FFFFCD , FFFFSD , FFFFDS , FFFFC1 , FFFFC2 , FFFFRC , FFA1CD , FFA2CD , FFA3CD , FFFQCD , FFFFF1 , FFFFF2 
, FFFFF3 , FFFFF4 , FFFFEX , FFFFRQ , TMSTMP)
	VALUES
		(FFFFDF , FFFFDT , FFNRGU 
, FFFFQU , FFFFCD , FFFFSD , FFFFDS , FFFFC1 , FFFFC2 , FFFFRC , FFA1CD , FFA2CD , FFA3CD , FFFQCD , FFFFF1 , FFFFF2 
, FFFFF3 , FFFFF4 , FFFFEX , FFFFRQ , S.TMSTMP) ;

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
