-- Database: AW_SRC
-- Schema: genius
-- Procedure: load_ZAHFDF00_AccountingActivityDtl

CREATE PROC genius.load_ZAHFDF00_AccountingActivityDtl

/*
-- Author: 			N Reilly
-- Date:			Sep 25 2011 
-- Description: 	Loads AW_SRC.genius.ZAHFDF00_AccountingActivityDtl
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
SET @v_process_name = 'load_ZAHFDF00_AccountingActivityDtl'
SET @v_source_name = 'AW_STG.genius.ZAHFDF00_AccountingActivityDtl'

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

MERGE AW_SRC.genius.ZAHFDF00_AccountingActivityDtl AS T
	USING
	( SELECT DISTINCT s1.HFMINB , s1.HFAMBT , s1.HFMVNB , s1.HFMYNB , s1.HFMZNB , s1.HFNANB , s1.HFTITX , s1.HFSRTX , s1.HFB324 , s1.HFT8ST , s1.HFT7ST , s1.HFT9ST 
, s1.HFUEST , s1.HFUAST , s1.HFUBST , s1.HFUCST , s1.HFUDST , CASE WHEN s1.CMTLVL IN ( 'I', 'U' ) THEN 'M' ELSE 'D' END AS CMTLVL  , s1.TMSTMP
		FROM AW_STG.genius.ZAHFDF00_AccountingActivityDtl s1 INNER JOIN (SELECT HFMINB , HFMVNB , HFMYNB ,MAX(TMSTMP) as TMSTMP FROM AW_STG.genius.ZAHFDF00_AccountingActivityDtl group by HFMINB , HFMVNB , HFMYNB  ) as s2 on s1.HFMINB = s2.HFMINB AND s1.HFMVNB = s2.HFMVNB AND s1.HFMYNB = s2.HFMYNB AND s1.tmstmp = s2.TMSTMP ) AS S 
ON (T.HFMINB = S.HFMINB AND T.HFMVNB = S.HFMVNB AND T.HFMYNB = S.HFMYNB)
WHEN MATCHED
THEN UPDATE
	SET 
T.HFMINB = S.HFMINB , T.HFAMBT = S.HFAMBT , T.HFMVNB = S.HFMVNB , T.HFMYNB = S.HFMYNB , T.HFMZNB = S.HFMZNB , T.HFNANB = S.HFNANB , T.HFTITX = S.HFTITX , T.HFSRTX = S.HFSRTX , T.HFB324 = S.HFB324 , T.HFT8ST = S.HFT8ST , T.HFT7ST = S.HFT7ST , T.HFT9ST = S.HFT9ST 
, T.HFUEST = S.HFUEST , T.HFUAST = S.HFUAST , T.HFUBST = S.HFUBST , T.HFUCST = S.HFUCST , T.HFUDST = S.HFUDST , T.modified_datetime = S.TMSTMP,
T.deleted_from_source = CASE WHEN s.cmtlvl = 'D' THEN 1 ELSE T.deleted_from_source END
WHEN NOT MATCHED BY TARGET 
THEN 
	INSERT 
		(HFMINB , HFAMBT , HFMVNB , HFMYNB , HFMZNB , HFNANB , HFTITX , HFSRTX , HFB324 , HFT8ST , HFT7ST , HFT9ST 
, HFUEST , HFUAST , HFUBST , HFUCST , HFUDST , TMSTMP)
	VALUES
		(HFMINB , HFAMBT , HFMVNB , HFMYNB , HFMZNB , HFNANB , HFTITX , HFSRTX , HFB324 , HFT8ST , HFT7ST , HFT9ST 
, HFUEST , HFUAST , HFUBST , HFUCST , HFUDST , S.TMSTMP) ;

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
