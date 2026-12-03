-- Database: AW_SRC
-- Schema: genius
-- Procedure: load_ZSM4DF00_StatisticsPostingAmount

CREATE PROC genius.load_ZSM4DF00_StatisticsPostingAmount

/*
-- Author: 			N Reilly
-- Date:			Sep 25 2011 
-- Description: 	Loads AW_SRC.genius.ZSM4DF00_StatisticsPostingAmount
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
SET @v_process_name = 'load_ZSM4DF00_StatisticsPostingAmount'
SET @v_source_name = 'AW_STG.genius.ZSM4DF00_StatisticsPostingAmount'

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

MERGE AW_SRC.genius.ZSM4DF00_StatisticsPostingAmount AS T
	USING
	( SELECT DISTINCT s1.M4SJST 
, s1.M4CNCD , s1.M4OSCD , s1.M4SPA1 , s1.M4SPA2 , s1.M4SPA3 , s1.M4SPA4 , s1.M4D5EQ , s1.M4B311 , s1.M4B308 , s1.M4B309 , s1.M4B310 , s1.M4SHST , s1.M4SIST , s1.M4MINB , s1.M4MQNB , s1.M4OOCD , s1.M4B320 , s1.M4E5X1 , s1.M4E5X2 , s1.M4AJVA , s1.M4B312 , s1.M4B313 
, s1.M4B314 , s1.M4E5AA , s1.M4E5AB , s1.M4AVVA , CASE WHEN s1.CMTLVL IN ( 'I', 'U' ) THEN 'M' ELSE 'D' END AS CMTLVL  , s1.TMSTMP
		FROM AW_STG.genius.ZSM4DF00_StatisticsPostingAmount s1 INNER JOIN (SELECT M4MINB , M4MQNB ,MAX(TMSTMP) as TMSTMP FROM AW_STG.genius.ZSM4DF00_StatisticsPostingAmount group by M4MINB , M4MQNB  ) as s2 on s1.M4MINB = s2.M4MINB AND s1.M4MQNB = s2.M4MQNB AND s1.tmstmp = s2.TMSTMP ) AS S 
ON (T.M4MINB = S.M4MINB AND T.M4MQNB = S.M4MQNB)
WHEN MATCHED
THEN UPDATE
	SET 
T.M4SJST = S.M4SJST 
, T.M4CNCD = S.M4CNCD , T.M4OSCD = S.M4OSCD , T.M4SPA1 = S.M4SPA1 , T.M4SPA2 = S.M4SPA2 , T.M4SPA3 = S.M4SPA3 , T.M4SPA4 = S.M4SPA4 , T.M4D5EQ = S.M4D5EQ , T.M4B311 = S.M4B311 , T.M4B308 = S.M4B308 , T.M4B309 = S.M4B309 , T.M4B310 = S.M4B310 , T.M4SHST = S.M4SHST , T.M4SIST = S.M4SIST , T.M4MINB = S.M4MINB , T.M4MQNB = S.M4MQNB , T.M4OOCD = S.M4OOCD , T.M4B320 = S.M4B320 , T.M4E5X1 = S.M4E5X1 , T.M4E5X2 = S.M4E5X2 , T.M4AJVA = S.M4AJVA , T.M4B312 = S.M4B312 , T.M4B313 = S.M4B313 
, T.M4B314 = S.M4B314 , T.M4E5AA = S.M4E5AA , T.M4E5AB = S.M4E5AB , T.M4AVVA = S.M4AVVA , T.modified_datetime = S.TMSTMP,
T.deleted_from_source = CASE WHEN s.cmtlvl = 'D' THEN 1 ELSE T.deleted_from_source END
WHEN NOT MATCHED BY TARGET 
THEN 
	INSERT 
		(M4SJST 
, M4CNCD , M4OSCD , M4SPA1 , M4SPA2 , M4SPA3 , M4SPA4 , M4D5EQ , M4B311 , M4B308 , M4B309 , M4B310 , M4SHST , M4SIST , M4MINB , M4MQNB , M4OOCD , M4B320 , M4E5X1 , M4E5X2 , M4AJVA , M4B312 , M4B313 
, M4B314 , M4E5AA , M4E5AB , M4AVVA , TMSTMP)
	VALUES
		(M4SJST 
, M4CNCD , M4OSCD , M4SPA1 , M4SPA2 , M4SPA3 , M4SPA4 , M4D5EQ , M4B311 , M4B308 , M4B309 , M4B310 , M4SHST , M4SIST , M4MINB , M4MQNB , M4OOCD , M4B320 , M4E5X1 , M4E5X2 , M4AJVA , M4B312 , M4B313 
, M4B314 , M4E5AA , M4E5AB , M4AVVA , S.TMSTMP) ;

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
