-- Database: AW_SRC
-- Schema: genius
-- Procedure: load_ZUM0DF00

CREATE PROC genius.load_ZUM0DF00

/*
-- Author: 			N Reilly
-- Date:			Sep 25 2011 
-- Description: 	Loads AW_SRC.genius.ZUM0DF00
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
SET @v_process_name = 'load_ZUM0DF00'
SET @v_source_name = 'AW_STG.genius.ZUM0DF00'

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

MERGE AW_SRC.genius.ZUM0DF00 AS T
	USING
	( SELECT DISTINCT s1.M0EDSG , s1.M0MANU , s1.M0MASE , s1.M0RKRS , s1.M0SDSQ , s1.M0CVSQ , s1.M0CE1F , s1.M0CE8F , s1.M0CE9F , s1.M0CE0F , s1.M0CE2F , s1.M0CE3F , s1.M0CE4F 
, s1.M0CE5F , s1.M0CE6F , s1.M0CE7F , CASE WHEN s1.CMTLVL IN ( 'I', 'U' ) THEN 'M' ELSE 'D' END AS CMTLVL  , s1.TMSTMP
		FROM AW_STG.genius.ZUM0DF00 s1 INNER JOIN (SELECT M0MANU , M0MASE , M0RKRS , M0SDSQ , M0CVSQ ,MAX(TMSTMP) as TMSTMP FROM AW_STG.genius.ZUM0DF00 group by M0MANU , M0MASE , M0RKRS , M0SDSQ , M0CVSQ  ) as s2 on s1.M0MANU = s2.M0MANU AND s1.M0MASE = s2.M0MASE AND s1.M0RKRS = s2.M0RKRS AND s1.M0SDSQ = s2.M0SDSQ AND s1.M0CVSQ = s2.M0CVSQ AND s1.tmstmp = s2.TMSTMP ) AS S 
ON (T.M0MANU = S.M0MANU AND T.M0MASE = S.M0MASE AND T.M0RKRS = S.M0RKRS AND T.M0SDSQ = S.M0SDSQ AND T.M0CVSQ = S.M0CVSQ)
WHEN MATCHED
THEN UPDATE
	SET 
T.M0EDSG = S.M0EDSG , T.M0MANU = S.M0MANU , T.M0MASE = S.M0MASE , T.M0RKRS = S.M0RKRS , T.M0SDSQ = S.M0SDSQ , T.M0CVSQ = S.M0CVSQ , T.M0CE1F = S.M0CE1F , T.M0CE8F = S.M0CE8F , T.M0CE9F = S.M0CE9F , T.M0CE0F = S.M0CE0F , T.M0CE2F = S.M0CE2F , T.M0CE3F = S.M0CE3F , T.M0CE4F = S.M0CE4F 
, T.M0CE5F = S.M0CE5F , T.M0CE6F = S.M0CE6F , T.M0CE7F = S.M0CE7F , T.modified_datetime = S.TMSTMP,
T.deleted_from_source = CASE WHEN s.cmtlvl = 'D' THEN 1 ELSE T.deleted_from_source END
WHEN NOT MATCHED BY TARGET 
THEN 
	INSERT 
		(M0EDSG , M0MANU , M0MASE , M0RKRS , M0SDSQ , M0CVSQ , M0CE1F , M0CE8F , M0CE9F , M0CE0F , M0CE2F , M0CE3F , M0CE4F 
, M0CE5F , M0CE6F , M0CE7F , TMSTMP)
	VALUES
		(M0EDSG , M0MANU , M0MASE , M0RKRS , M0SDSQ , M0CVSQ , M0CE1F , M0CE8F , M0CE9F , M0CE0F , M0CE2F , M0CE3F , M0CE4F 
, M0CE5F , M0CE6F , M0CE7F , S.TMSTMP) ;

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
