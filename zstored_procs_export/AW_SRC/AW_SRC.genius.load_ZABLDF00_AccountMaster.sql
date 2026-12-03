-- Database: AW_SRC
-- Schema: genius
-- Procedure: load_ZABLDF00_AccountMaster

CREATE PROC genius.load_ZABLDF00_AccountMaster

/*
-- Author: 			N Reilly
-- Date:			Sep 25 2011 
-- Description: 	Loads AW_SRC.genius.ZABLDF00_AccountMaster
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
SET @v_process_name = 'load_ZABLDF00_AccountMaster'
SET @v_source_name = 'AW_STG.genius.ZABLDF00_AccountMaster'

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

MERGE AW_SRC.genius.ZABLDF00_AccountMaster AS T
	USING
	( SELECT DISTINCT s1.BLMPNB , s1.BLMTNB , s1.BLNRGU , s1.BLADCD , s1.BLMUNB 
, s1.BLAWVA 
, s1.BLAXVA , s1.BLCNCD , s1.BLMABN , s1.BLB541 , s1.BLMHCD , s1.BLMECD , s1.BLOYCD , s1.BLS9TX , s1.BLTATX , s1.BLO7CD , s1.BLO8CD , s1.BLTFST , s1.BLTGST , s1.BLTHST , s1.BLTIST , s1.BLTJST , s1.BLTKST , s1.BLS9ST , s1.BLTAST , s1.BLTBST , s1.BLTCST , s1.BLTDST 
, s1.BLTEST , s1.BLHSCN , s1.BLS4ST , s1.BLS5ST , s1.BLS6ST , s1.BLS7ST , s1.BLS8ST , s1.BLMXCD 
, s1.BLGBSF , s1.BLO3CD , s1.BLO4CD , s1.BLO2CD , s1.BLO5CD , s1.BLS3TX , s1.BLOZCD , s1.BLO0CD , s1.BLSTST , s1.BLSUST 
, s1.BLSVST , s1.BLS1TX , s1.BLS2TX , s1.BLMSCD , s1.BLMTCD , s1.BLMWCD , s1.BLSSST , CASE WHEN s1.CMTLVL IN ( 'I', 'U' ) THEN 'M' ELSE 'D' END AS CMTLVL  , s1.TMSTMP
		FROM AW_STG.genius.ZABLDF00_AccountMaster s1 INNER JOIN (SELECT BLMPNB ,MAX(TMSTMP) as TMSTMP FROM AW_STG.genius.ZABLDF00_AccountMaster group by BLMPNB  ) as s2 on s1.BLMPNB = s2.BLMPNB AND s1.tmstmp = s2.TMSTMP ) AS S 
ON (T.BLMPNB = S.BLMPNB)
WHEN MATCHED
THEN UPDATE
	SET 
T.BLMPNB = S.BLMPNB , T.BLMTNB = S.BLMTNB , T.BLNRGU = S.BLNRGU , T.BLADCD = S.BLADCD , T.BLMUNB = S.BLMUNB 
, T.BLAWVA = S.BLAWVA 
, T.BLAXVA = S.BLAXVA , T.BLCNCD = S.BLCNCD , T.BLMABN = S.BLMABN , T.BLB541 = S.BLB541 , T.BLMHCD = S.BLMHCD , T.BLMECD = S.BLMECD , T.BLOYCD = S.BLOYCD , T.BLS9TX = S.BLS9TX , T.BLTATX = S.BLTATX , T.BLO7CD = S.BLO7CD , T.BLO8CD = S.BLO8CD , T.BLTFST = S.BLTFST , T.BLTGST = S.BLTGST , T.BLTHST = S.BLTHST , T.BLTIST = S.BLTIST , T.BLTJST = S.BLTJST , T.BLTKST = S.BLTKST , T.BLS9ST = S.BLS9ST , T.BLTAST = S.BLTAST , T.BLTBST = S.BLTBST , T.BLTCST = S.BLTCST , T.BLTDST = S.BLTDST 
, T.BLTEST = S.BLTEST , T.BLHSCN = S.BLHSCN , T.BLS4ST = S.BLS4ST , T.BLS5ST = S.BLS5ST , T.BLS6ST = S.BLS6ST , T.BLS7ST = S.BLS7ST , T.BLS8ST = S.BLS8ST , T.BLMXCD = S.BLMXCD 
, T.BLGBSF = S.BLGBSF , T.BLO3CD = S.BLO3CD , T.BLO4CD = S.BLO4CD , T.BLO2CD = S.BLO2CD , T.BLO5CD = S.BLO5CD , T.BLS3TX = S.BLS3TX , T.BLOZCD = S.BLOZCD , T.BLO0CD = S.BLO0CD , T.BLSTST = S.BLSTST , T.BLSUST = S.BLSUST 
, T.BLSVST = S.BLSVST , T.BLS1TX = S.BLS1TX , T.BLS2TX = S.BLS2TX , T.BLMSCD = S.BLMSCD , T.BLMTCD = S.BLMTCD , T.BLMWCD = S.BLMWCD , T.BLSSST = S.BLSSST , T.modified_datetime = S.TMSTMP,
T.deleted_from_source = CASE WHEN s.cmtlvl = 'D' THEN 1 ELSE T.deleted_from_source END
WHEN NOT MATCHED BY TARGET 
THEN 
	INSERT 
		(BLMPNB , BLMTNB , BLNRGU , BLADCD , BLMUNB 
, BLAWVA 
, BLAXVA , BLCNCD , BLMABN , BLB541 , BLMHCD , BLMECD , BLOYCD , BLS9TX , BLTATX , BLO7CD , BLO8CD , BLTFST , BLTGST , BLTHST , BLTIST , BLTJST , BLTKST , BLS9ST , BLTAST , BLTBST , BLTCST , BLTDST 
, BLTEST , BLHSCN , BLS4ST , BLS5ST , BLS6ST , BLS7ST , BLS8ST , BLMXCD 
, BLGBSF , BLO3CD , BLO4CD , BLO2CD , BLO5CD , BLS3TX , BLOZCD , BLO0CD , BLSTST , BLSUST 
, BLSVST , BLS1TX , BLS2TX , BLMSCD , BLMTCD , BLMWCD , BLSSST , TMSTMP)
	VALUES
		(BLMPNB , BLMTNB , BLNRGU , BLADCD , BLMUNB 
, BLAWVA 
, BLAXVA , BLCNCD , BLMABN , BLB541 , BLMHCD , BLMECD , BLOYCD , BLS9TX , BLTATX , BLO7CD , BLO8CD , BLTFST , BLTGST , BLTHST , BLTIST , BLTJST , BLTKST , BLS9ST , BLTAST , BLTBST , BLTCST , BLTDST 
, BLTEST , BLHSCN , BLS4ST , BLS5ST , BLS6ST , BLS7ST , BLS8ST , BLMXCD 
, BLGBSF , BLO3CD , BLO4CD , BLO2CD , BLO5CD , BLS3TX , BLOZCD , BLO0CD , BLSTST , BLSUST 
, BLSVST , BLS1TX , BLS2TX , BLMSCD , BLMTCD , BLMWCD , BLSSST , S.TMSTMP) ;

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
