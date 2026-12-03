-- Database: AW_SRC
-- Schema: genius
-- Procedure: load_ZHRPDF00_PremiumProcessingType

CREATE PROC genius.load_ZHRPDF00_PremiumProcessingType

/*
-- Author: 			N Reilly
-- Date:			Sep 25 2011 
-- Description: 	Loads AW_SRC.genius.ZHRPDF00_PremiumProcessingType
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
SET @v_process_name = 'load_ZHRPDF00_PremiumProcessingType'
SET @v_source_name = 'AW_STG.genius.ZHRPDF00_PremiumProcessingType'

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

MERGE AW_SRC.genius.ZHRPDF00_PremiumProcessingType AS T
	USING
	( SELECT DISTINCT s1.RPPRCD , s1.RPUSQ5 , s1.RPRCID , s1.RPPRDS , s1.RPPRSD , s1.RPPRC1 , s1.RPPPF6 , s1.RPPPF7 , s1.RPPPF8 , s1.RPKJPT , s1.RPKJPC , s1.RPPRC2 , s1.RPPTF1 , s1.RPPTF2 , s1.RPPTF3 
, s1.RPPTF4 , s1.RPPPF5 , CASE WHEN s1.CMTLVL IN ( 'I', 'U' ) THEN 'M' ELSE 'D' END AS CMTLVL  , s1.TMSTMP
		FROM AW_STG.genius.ZHRPDF00_PremiumProcessingType s1 INNER JOIN (SELECT RPPRCD ,MAX(TMSTMP) as TMSTMP FROM AW_STG.genius.ZHRPDF00_PremiumProcessingType group by RPPRCD  ) as s2 on s1.RPPRCD = s2.RPPRCD AND s1.tmstmp = s2.TMSTMP ) AS S 
ON (T.RPPRCD = S.RPPRCD)
WHEN MATCHED
THEN UPDATE
	SET 
T.RPPRCD = S.RPPRCD , T.RPUSQ5 = S.RPUSQ5 , T.RPRCID = S.RPRCID , T.RPPRDS = S.RPPRDS , T.RPPRSD = S.RPPRSD , T.RPPRC1 = S.RPPRC1 , T.RPPPF6 = S.RPPPF6 , T.RPPPF7 = S.RPPPF7 , T.RPPPF8 = S.RPPPF8 , T.RPKJPT = S.RPKJPT , T.RPKJPC = S.RPKJPC , T.RPPRC2 = S.RPPRC2 , T.RPPTF1 = S.RPPTF1 , T.RPPTF2 = S.RPPTF2 , T.RPPTF3 = S.RPPTF3 
, T.RPPTF4 = S.RPPTF4 , T.RPPPF5 = S.RPPPF5 , T.modified_datetime = S.TMSTMP,
T.deleted_from_source = CASE WHEN s.cmtlvl = 'D' THEN 1 ELSE T.deleted_from_source END
WHEN NOT MATCHED BY TARGET 
THEN 
	INSERT 
		(RPPRCD , RPUSQ5 , RPRCID , RPPRDS , RPPRSD , RPPRC1 , RPPPF6 , RPPPF7 , RPPPF8 , RPKJPT , RPKJPC , RPPRC2 , RPPTF1 , RPPTF2 , RPPTF3 
, RPPTF4 , RPPPF5 , TMSTMP)
	VALUES
		(RPPRCD , RPUSQ5 , RPRCID , RPPRDS , RPPRSD , RPPRC1 , RPPPF6 , RPPPF7 , RPPPF8 , RPKJPT , RPKJPC , RPPRC2 , RPPTF1 , RPPTF2 , RPPTF3 
, RPPTF4 , RPPPF5 , S.TMSTMP) ;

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
