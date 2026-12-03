-- Database: AW_SRC
-- Schema: genius
-- Procedure: load_ZKFADF00_ClaimMaster

CREATE PROC genius.load_ZKFADF00_ClaimMaster

/*
-- Author: 			N Reilly
-- Date:			Sep 25 2011 
-- Description: 	Loads AW_SRC.genius.ZKFADF00_ClaimMaster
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
SET @v_process_name = 'load_ZKFADF00_ClaimMaster'
SET @v_source_name = 'AW_STG.genius.ZKFADF00_ClaimMaster'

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

MERGE AW_SRC.genius.ZKFADF00_ClaimMaster AS T
	USING
	( SELECT DISTINCT s1.FAFANO , s1.FAFANG , s1.FAFADL 
, s1.FAFADT , s1.FAFATM , s1.FAFADE , s1.FAFADU , s1.FAFADA , s1.FAFAYA , s1.FAFAAD 
, s1.FAFALM , s1.FAFALS , s1.FAFARN , s1.FAFANU , s1.FAFASE , s1.FAFAFN , s1.FAFAMS , s1.FAFAMR , s1.FAFANR , s1.FAFAST , s1.FAFASF , s1.FAFASY 
, s1.FAFASG , s1.FAFAC1 , s1.FAFAT1 , s1.FAFA1A , s1.FAFA2A , s1.FAFA3A , s1.FAFAUU , s1.FAFADC , s1.FAFAHC , s1.FAK701 , s1.FAFA3C , s1.FAFAL1 , s1.FAFAAC , s1.FAFA1L , s1.FAFA2L 
, s1.FAFA3L , s1.FAFA4L , s1.FAFA1Q , s1.FAFASC , s1.FAFACC , s1.FAFAIN , s1.FAFALB , s1.FAFAB1 , s1.FAFAB2 , s1.FAFATL , s1.FAFADQ , s1.FAFAAQ , s1.FAFANC , s1.FAFAAR , s1.FAFAHI , s1.FAK70A , s1.FAFAJC , s1.FAFAMC 
, s1.FAFAV4 , s1.FAFAL5 , s1.FAFAV5 , s1.FAFAL6 , s1.FAFAV6 
, s1.FAFAHB , s1.FAFAV1 
, s1.FAFAL2 , s1.FAFAV2 , s1.FAFAL3 , s1.FAFAV3 , s1.FAFAL4 , s1.FAFA1C , s1.FAFA2Q , s1.FAFA2C , s1.FAFA3Q , CASE WHEN s1.CMTLVL IN ( 'I', 'U' ) THEN 'M' ELSE 'D' END AS CMTLVL  , s1.TMSTMP
		FROM AW_STG.genius.ZKFADF00_ClaimMaster s1 INNER JOIN (SELECT FAFANO ,MAX(TMSTMP) as TMSTMP FROM AW_STG.genius.ZKFADF00_ClaimMaster group by FAFANO  ) as s2 on s1.FAFANO = s2.FAFANO AND s1.tmstmp = s2.TMSTMP ) AS S 
ON (T.FAFANO = S.FAFANO)
WHEN MATCHED
THEN UPDATE
	SET 
T.FAFANO = S.FAFANO , T.FAFANG = S.FAFANG , T.FAFADL = S.FAFADL 
, T.FAFADT = S.FAFADT , T.FAFATM = S.FAFATM , T.FAFADE = S.FAFADE , T.FAFADU = S.FAFADU , T.FAFADA = S.FAFADA , T.FAFAYA = S.FAFAYA , T.FAFAAD = S.FAFAAD 
, T.FAFALM = S.FAFALM , T.FAFALS = S.FAFALS , T.FAFARN = S.FAFARN , T.FAFANU = S.FAFANU , T.FAFASE = S.FAFASE , T.FAFAFN = S.FAFAFN , T.FAFAMS = S.FAFAMS , T.FAFAMR = S.FAFAMR , T.FAFANR = S.FAFANR , T.FAFAST = S.FAFAST , T.FAFASF = S.FAFASF , T.FAFASY = S.FAFASY 
, T.FAFASG = S.FAFASG , T.FAFAC1 = S.FAFAC1 , T.FAFAT1 = S.FAFAT1 , T.FAFA1A = S.FAFA1A , T.FAFA2A = S.FAFA2A , T.FAFA3A = S.FAFA3A , T.FAFAUU = S.FAFAUU , T.FAFADC = S.FAFADC , T.FAFAHC = S.FAFAHC , T.FAK701 = S.FAK701 , T.FAFA3C = S.FAFA3C , T.FAFAL1 = S.FAFAL1 , T.FAFAAC = S.FAFAAC , T.FAFA1L = S.FAFA1L , T.FAFA2L = S.FAFA2L 
, T.FAFA3L = S.FAFA3L , T.FAFA4L = S.FAFA4L , T.FAFA1Q = S.FAFA1Q , T.FAFASC = S.FAFASC , T.FAFACC = S.FAFACC , T.FAFAIN = S.FAFAIN , T.FAFALB = S.FAFALB , T.FAFAB1 = S.FAFAB1 , T.FAFAB2 = S.FAFAB2 , T.FAFATL = S.FAFATL , T.FAFADQ = S.FAFADQ , T.FAFAAQ = S.FAFAAQ , T.FAFANC = S.FAFANC , T.FAFAAR = S.FAFAAR , T.FAFAHI = S.FAFAHI , T.FAK70A = S.FAK70A , T.FAFAJC = S.FAFAJC , T.FAFAMC = S.FAFAMC 
, T.FAFAV4 = S.FAFAV4 , T.FAFAL5 = S.FAFAL5 , T.FAFAV5 = S.FAFAV5 , T.FAFAL6 = S.FAFAL6 , T.FAFAV6 = S.FAFAV6 
, T.FAFAHB = S.FAFAHB , T.FAFAV1 = S.FAFAV1 
, T.FAFAL2 = S.FAFAL2 , T.FAFAV2 = S.FAFAV2 , T.FAFAL3 = S.FAFAL3 , T.FAFAV3 = S.FAFAV3 , T.FAFAL4 = S.FAFAL4 , T.FAFA1C = S.FAFA1C , T.FAFA2Q = S.FAFA2Q , T.FAFA2C = S.FAFA2C , T.FAFA3Q = S.FAFA3Q , T.modified_datetime = S.TMSTMP,
T.deleted_from_source = CASE WHEN s.cmtlvl = 'D' THEN 1 ELSE T.deleted_from_source END
WHEN NOT MATCHED BY TARGET 
THEN 
	INSERT 
		(FAFANO , FAFANG , FAFADL 
, FAFADT , FAFATM , FAFADE , FAFADU , FAFADA , FAFAYA , FAFAAD 
, FAFALM , FAFALS , FAFARN , FAFANU , FAFASE , FAFAFN , FAFAMS , FAFAMR , FAFANR , FAFAST , FAFASF , FAFASY 
, FAFASG , FAFAC1 , FAFAT1 , FAFA1A , FAFA2A , FAFA3A , FAFAUU , FAFADC , FAFAHC , FAK701 , FAFA3C , FAFAL1 , FAFAAC , FAFA1L , FAFA2L 
, FAFA3L , FAFA4L , FAFA1Q , FAFASC , FAFACC , FAFAIN , FAFALB , FAFAB1 , FAFAB2 , FAFATL , FAFADQ , FAFAAQ , FAFANC , FAFAAR , FAFAHI , FAK70A , FAFAJC , FAFAMC 
, FAFAV4 , FAFAL5 , FAFAV5 , FAFAL6 , FAFAV6 
, FAFAHB , FAFAV1 
, FAFAL2 , FAFAV2 , FAFAL3 , FAFAV3 , FAFAL4 , FAFA1C , FAFA2Q , FAFA2C , FAFA3Q , TMSTMP)
	VALUES
		(FAFANO , FAFANG , FAFADL 
, FAFADT , FAFATM , FAFADE , FAFADU , FAFADA , FAFAYA , FAFAAD 
, FAFALM , FAFALS , FAFARN , FAFANU , FAFASE , FAFAFN , FAFAMS , FAFAMR , FAFANR , FAFAST , FAFASF , FAFASY 
, FAFASG , FAFAC1 , FAFAT1 , FAFA1A , FAFA2A , FAFA3A , FAFAUU , FAFADC , FAFAHC , FAK701 , FAFA3C , FAFAL1 , FAFAAC , FAFA1L , FAFA2L 
, FAFA3L , FAFA4L , FAFA1Q , FAFASC , FAFACC , FAFAIN , FAFALB , FAFAB1 , FAFAB2 , FAFATL , FAFADQ , FAFAAQ , FAFANC , FAFAAR , FAFAHI , FAK70A , FAFAJC , FAFAMC 
, FAFAV4 , FAFAL5 , FAFAV5 , FAFAL6 , FAFAV6 
, FAFAHB , FAFAV1 
, FAFAL2 , FAFAV2 , FAFAL3 , FAFAV3 , FAFAL4 , FAFA1C , FAFA2Q , FAFA2C , FAFA3Q , S.TMSTMP) ;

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
