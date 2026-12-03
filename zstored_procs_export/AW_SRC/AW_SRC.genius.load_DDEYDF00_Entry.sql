-- Database: AW_SRC
-- Schema: genius
-- Procedure: load_DDEYDF00_Entry

CREATE PROC genius.load_DDEYDF00_Entry

/*
-- Author: 			N Reilly
-- Date:			Sep 25 2011 
-- Description: 	Loads AW_SRC.genius.DDEYDF00_Entry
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
SET @v_process_name = 'load_DDEYDF00_Entry'
SET @v_source_name = 'AW_STG.genius.DDEYDF00_Entry'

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

MERGE AW_SRC.genius.DDEYDF00_Entry AS T
	USING
	( SELECT DISTINCT s1.EYAFNB , s1.EYNRGU , s1.EYAADT , s1.EYA9NB , s1.EYAATI , s1.EYABDT , s1.EYADDT , s1.EYACTI , s1.EYDRSG , s1.EYALNB , s1.EYAGNB 
, s1.EYAHNB , s1.EYAEDT 
, s1.EYADTI , s1.EYACDT , s1.EYABTI , s1.EYAPTX , s1.EYAQST , s1.EYARST , s1.EYAEVN , s1.EYAMCD , s1.EYASST , s1.EYCHCD , s1.EYALCD , s1.EYCICD , s1.EYCJCD , s1.EYARCD , s1.EYASCD , s1.EYATCD , s1.EYAUCD , s1.EYAVCD , s1.EYCGCD 
, s1.EYBBCD , s1.EYCCTX 
, s1.EYCDTX , s1.EYAOCD , s1.EYAPCD , s1.EYAQCD , s1.EYA1ST , s1.EYA2ST , s1.EYA3ST , s1.EYASVN , s1.EYAFVN , s1.EYAGVN , s1.EYBFST , s1.EYATST , s1.EYAHVN , s1.EYAIVN , s1.EYAZST , s1.EYA0ST , s1.EYAYST , s1.EYAUST , s1.EYAVST , s1.EYAXST , s1.EYBVST , s1.EYAWST 
, CASE WHEN s1.CMTLVL IN ( 'I', 'U' ) THEN 'M' ELSE 'D' END AS CMTLVL  , s1.TMSTMP
		FROM AW_STG.genius.DDEYDF00_Entry s1 INNER JOIN (SELECT EYAFNB ,MAX(TMSTMP) as TMSTMP FROM AW_STG.genius.DDEYDF00_Entry group by EYAFNB  ) as s2 on s1.EYAFNB = s2.EYAFNB AND s1.tmstmp = s2.TMSTMP ) AS S 
ON (T.EYAFNB = S.EYAFNB)
WHEN MATCHED
THEN UPDATE
	SET 
T.EYAFNB = S.EYAFNB , T.EYNRGU = S.EYNRGU , T.EYAADT = S.EYAADT , T.EYA9NB = S.EYA9NB , T.EYAATI = S.EYAATI , T.EYABDT = S.EYABDT , T.EYADDT = S.EYADDT , T.EYACTI = S.EYACTI , T.EYDRSG = S.EYDRSG , T.EYALNB = S.EYALNB , T.EYAGNB = S.EYAGNB 
, T.EYAHNB = S.EYAHNB , T.EYAEDT = S.EYAEDT 
, T.EYADTI = S.EYADTI , T.EYACDT = S.EYACDT , T.EYABTI = S.EYABTI , T.EYAPTX = S.EYAPTX , T.EYAQST = S.EYAQST , T.EYARST = S.EYARST , T.EYAEVN = S.EYAEVN , T.EYAMCD = S.EYAMCD , T.EYASST = S.EYASST , T.EYCHCD = S.EYCHCD , T.EYALCD = S.EYALCD , T.EYCICD = S.EYCICD , T.EYCJCD = S.EYCJCD , T.EYARCD = S.EYARCD , T.EYASCD = S.EYASCD , T.EYATCD = S.EYATCD , T.EYAUCD = S.EYAUCD , T.EYAVCD = S.EYAVCD , T.EYCGCD = S.EYCGCD 
, T.EYBBCD = S.EYBBCD , T.EYCCTX = S.EYCCTX 
, T.EYCDTX = S.EYCDTX , T.EYAOCD = S.EYAOCD , T.EYAPCD = S.EYAPCD , T.EYAQCD = S.EYAQCD , T.EYA1ST = S.EYA1ST , T.EYA2ST = S.EYA2ST , T.EYA3ST = S.EYA3ST , T.EYASVN = S.EYASVN , T.EYAFVN = S.EYAFVN , T.EYAGVN = S.EYAGVN , T.EYBFST = S.EYBFST , T.EYATST = S.EYATST , T.EYAHVN = S.EYAHVN , T.EYAIVN = S.EYAIVN , T.EYAZST = S.EYAZST , T.EYA0ST = S.EYA0ST , T.EYAYST = S.EYAYST , T.EYAUST = S.EYAUST , T.EYAVST = S.EYAVST , T.EYAXST = S.EYAXST , T.EYBVST = S.EYBVST , T.EYAWST = S.EYAWST 
, T.modified_datetime = S.TMSTMP,
T.deleted_from_source = CASE WHEN s.cmtlvl = 'D' THEN 1 ELSE T.deleted_from_source END
WHEN NOT MATCHED BY TARGET 
THEN 
	INSERT 
		(EYAFNB , EYNRGU , EYAADT , EYA9NB , EYAATI , EYABDT , EYADDT , EYACTI , EYDRSG , EYALNB , EYAGNB 
, EYAHNB , EYAEDT 
, EYADTI , EYACDT , EYABTI , EYAPTX , EYAQST , EYARST , EYAEVN , EYAMCD , EYASST , EYCHCD , EYALCD , EYCICD , EYCJCD , EYARCD , EYASCD , EYATCD , EYAUCD , EYAVCD , EYCGCD 
, EYBBCD , EYCCTX 
, EYCDTX , EYAOCD , EYAPCD , EYAQCD , EYA1ST , EYA2ST , EYA3ST , EYASVN , EYAFVN , EYAGVN , EYBFST , EYATST , EYAHVN , EYAIVN , EYAZST , EYA0ST , EYAYST , EYAUST , EYAVST , EYAXST , EYBVST , EYAWST 
, TMSTMP)
	VALUES
		(EYAFNB , EYNRGU , EYAADT , EYA9NB , EYAATI , EYABDT , EYADDT , EYACTI , EYDRSG , EYALNB , EYAGNB 
, EYAHNB , EYAEDT 
, EYADTI , EYACDT , EYABTI , EYAPTX , EYAQST , EYARST , EYAEVN , EYAMCD , EYASST , EYCHCD , EYALCD , EYCICD , EYCJCD , EYARCD , EYASCD , EYATCD , EYAUCD , EYAVCD , EYCGCD 
, EYBBCD , EYCCTX 
, EYCDTX , EYAOCD , EYAPCD , EYAQCD , EYA1ST , EYA2ST , EYA3ST , EYASVN , EYAFVN , EYAGVN , EYBFST , EYATST , EYAHVN , EYAIVN , EYAZST , EYA0ST , EYAYST , EYAUST , EYAVST , EYAXST , EYBVST , EYAWST 
, S.TMSTMP) ;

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
