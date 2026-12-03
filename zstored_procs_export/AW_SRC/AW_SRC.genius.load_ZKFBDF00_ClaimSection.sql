-- Database: AW_SRC
-- Schema: genius
-- Procedure: load_ZKFBDF00_ClaimSection

CREATE PROC genius.load_ZKFBDF00_ClaimSection

/*
-- Author: 			N Reilly
-- Date:			Sep 25 2011 
-- Description: 	Loads AW_SRC.genius.ZKFBDF00_ClaimSection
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
SET @v_process_name = 'load_ZKFBDF00_ClaimSection'
SET @v_source_name = 'AW_STG.genius.ZKFBDF00_ClaimSection'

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

MERGE AW_SRC.genius.ZKFBDF00_ClaimSection AS T
	USING
	( SELECT DISTINCT s1.FBFBMS , s1.FBFBSS , s1.FBFBSD , s1.FBFBCV , s1.FBFB3T , s1.FBFB4F , s1.FBFB4T , s1.FBFBLT , s1.FBFBCN 
, s1.FBFBPT , s1.FBFBRC , s1.FBFB1F , s1.FBFB1T , s1.FBFB2F , s1.FBFB2T , s1.FBFB3F , s1.FBFB2A , s1.FBFB3A 
, s1.FBFBFC , s1.FBFBIG , s1.FBFBIS , s1.FBFANO , s1.FBFBCD , s1.FBFBNG , s1.FBFBAD , s1.FBFBLM , s1.FBFB1M , s1.FBFB2M 
, s1.FBFB3M , s1.FBFB4M , s1.FBFBDL , s1.FBFBPG , s1.FBFBNB , s1.FBFBMN , s1.FBFBC1 
, s1.FBFBC2 , s1.FBFBC3 , s1.FBK910 , s1.FBK91A 
, s1.FBK91B , s1.FBK91C , s1.FBFBCC , s1.FBFBCT , s1.FBFBUS , s1.FBFBC4 , s1.FBFBG1 , s1.FBFBG2 , s1.FBFBT1 , s1.FBFBT2 , s1.FBFB1A , s1.FBFBTL , s1.FBFBL2 , s1.FBFBRG , CASE WHEN s1.CMTLVL IN ( 'I', 'U' ) THEN 'M' ELSE 'D' END AS CMTLVL  , s1.TMSTMP
		FROM AW_STG.genius.ZKFBDF00_ClaimSection s1 INNER JOIN (SELECT FBFANO , FBFBCD ,MAX(TMSTMP) as TMSTMP FROM AW_STG.genius.ZKFBDF00_ClaimSection group by FBFANO , FBFBCD  ) as s2 on s1.FBFANO = s2.FBFANO AND s1.FBFBCD = s2.FBFBCD AND s1.tmstmp = s2.TMSTMP ) AS S 
ON (T.FBFANO = S.FBFANO AND T.FBFBCD = S.FBFBCD)
WHEN MATCHED
THEN UPDATE
	SET 
T.FBFBMS = S.FBFBMS , T.FBFBSS = S.FBFBSS , T.FBFBSD = S.FBFBSD , T.FBFBCV = S.FBFBCV , T.FBFB3T = S.FBFB3T , T.FBFB4F = S.FBFB4F , T.FBFB4T = S.FBFB4T , T.FBFBLT = S.FBFBLT , T.FBFBCN = S.FBFBCN 
, T.FBFBPT = S.FBFBPT , T.FBFBRC = S.FBFBRC , T.FBFB1F = S.FBFB1F , T.FBFB1T = S.FBFB1T , T.FBFB2F = S.FBFB2F , T.FBFB2T = S.FBFB2T , T.FBFB3F = S.FBFB3F , T.FBFB2A = S.FBFB2A , T.FBFB3A = S.FBFB3A 
, T.FBFBFC = S.FBFBFC , T.FBFBIG = S.FBFBIG , T.FBFBIS = S.FBFBIS , T.FBFANO = S.FBFANO , T.FBFBCD = S.FBFBCD , T.FBFBNG = S.FBFBNG , T.FBFBAD = S.FBFBAD , T.FBFBLM = S.FBFBLM , T.FBFB1M = S.FBFB1M , T.FBFB2M = S.FBFB2M 
, T.FBFB3M = S.FBFB3M , T.FBFB4M = S.FBFB4M , T.FBFBDL = S.FBFBDL , T.FBFBPG = S.FBFBPG , T.FBFBNB = S.FBFBNB , T.FBFBMN = S.FBFBMN , T.FBFBC1 = S.FBFBC1 
, T.FBFBC2 = S.FBFBC2 , T.FBFBC3 = S.FBFBC3 , T.FBK910 = S.FBK910 , T.FBK91A = S.FBK91A 
, T.FBK91B = S.FBK91B , T.FBK91C = S.FBK91C , T.FBFBCC = S.FBFBCC , T.FBFBCT = S.FBFBCT , T.FBFBUS = S.FBFBUS , T.FBFBC4 = S.FBFBC4 , T.FBFBG1 = S.FBFBG1 , T.FBFBG2 = S.FBFBG2 , T.FBFBT1 = S.FBFBT1 , T.FBFBT2 = S.FBFBT2 , T.FBFB1A = S.FBFB1A , T.FBFBTL = S.FBFBTL , T.FBFBL2 = S.FBFBL2 , T.FBFBRG = S.FBFBRG , T.modified_datetime = S.TMSTMP,
T.deleted_from_source = CASE WHEN s.cmtlvl = 'D' THEN 1 ELSE T.deleted_from_source END
WHEN NOT MATCHED BY TARGET 
THEN 
	INSERT 
		(FBFBMS , FBFBSS , FBFBSD , FBFBCV , FBFB3T , FBFB4F , FBFB4T , FBFBLT , FBFBCN 
, FBFBPT , FBFBRC , FBFB1F , FBFB1T , FBFB2F , FBFB2T , FBFB3F , FBFB2A , FBFB3A 
, FBFBFC , FBFBIG , FBFBIS , FBFANO , FBFBCD , FBFBNG , FBFBAD , FBFBLM , FBFB1M , FBFB2M 
, FBFB3M , FBFB4M , FBFBDL , FBFBPG , FBFBNB , FBFBMN , FBFBC1 
, FBFBC2 , FBFBC3 , FBK910 , FBK91A 
, FBK91B , FBK91C , FBFBCC , FBFBCT , FBFBUS , FBFBC4 , FBFBG1 , FBFBG2 , FBFBT1 , FBFBT2 , FBFB1A , FBFBTL , FBFBL2 , FBFBRG , TMSTMP)
	VALUES
		(FBFBMS , FBFBSS , FBFBSD , FBFBCV , FBFB3T , FBFB4F , FBFB4T , FBFBLT , FBFBCN 
, FBFBPT , FBFBRC , FBFB1F , FBFB1T , FBFB2F , FBFB2T , FBFB3F , FBFB2A , FBFB3A 
, FBFBFC , FBFBIG , FBFBIS , FBFANO , FBFBCD , FBFBNG , FBFBAD , FBFBLM , FBFB1M , FBFB2M 
, FBFB3M , FBFB4M , FBFBDL , FBFBPG , FBFBNB , FBFBMN , FBFBC1 
, FBFBC2 , FBFBC3 , FBK910 , FBK91A 
, FBK91B , FBK91C , FBFBCC , FBFBCT , FBFBUS , FBFBC4 , FBFBG1 , FBFBG2 , FBFBT1 , FBFBT2 , FBFB1A , FBFBTL , FBFBL2 , FBFBRG , S.TMSTMP) ;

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
