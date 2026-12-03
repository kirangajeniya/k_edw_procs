-- Database: AW_SRC
-- Schema: genius
-- Procedure: load_ZNNPDF00_PersonDetail

CREATE PROC genius.load_ZNNPDF00_PersonDetail

/*
-- Author: 			N Reilly
-- Date:			Sep 25 2011 
-- Description: 	Loads AW_SRC.genius.ZNNPDF00_PersonDetail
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
SET @v_process_name = 'load_ZNNPDF00_PersonDetail'
SET @v_source_name = 'AW_STG.genius.ZNNPDF00_PersonDetail'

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

MERGE AW_SRC.genius.ZNNPDF00_PersonDetail AS T
	USING
	( SELECT DISTINCT s1.NPNPN1 , s1.NPTINM , s1.NPNPN2 , s1.NPGGFG , s1.NPPR20 , s1.NPPR21 , s1.NPPR22 , s1.NPPR14 , s1.NPPR15 , s1.NPPR16 
, s1.NPPR17 , s1.NPPR18 , s1.NPPR19 , s1.NPPR10 , s1.NPNA40 , s1.NPPR11 , s1.NPNA42 , s1.NPPR12 , s1.NPPR13 , s1.NPPR07 , s1.NPNA34 , s1.NPPR08 , s1.NPNA36 , s1.NPPR09 
, s1.NPNA38 , s1.NPPR04 
, s1.NPNA21 , s1.NPPR05 , s1.NPNA23 , s1.NPPR06 , s1.NPNA32 , s1.NPPR01 , s1.NPNA25 , s1.NPPR02 , s1.NPNA17 , s1.NPBQDT , s1.NPNACD , s1.NPKWCD , s1.NPPR03 , s1.NPNA19 , s1.NPGHFG , s1.NPPHNM , s1.NPTEAZ 
, s1.NPKWAZ , s1.NPMLAZ , s1.NPNA13 , CASE WHEN s1.CMTLVL IN ( 'I', 'U' ) THEN 'M' ELSE 'D' END AS CMTLVL  , s1.TMSTMP
		FROM AW_STG.genius.ZNNPDF00_PersonDetail s1 INNER JOIN (SELECT NPNACD ,MAX(TMSTMP) as TMSTMP FROM AW_STG.genius.ZNNPDF00_PersonDetail group by NPNACD  ) as s2 on s1.NPNACD = s2.NPNACD AND s1.tmstmp = s2.TMSTMP ) AS S 
ON (T.NPNACD = S.NPNACD)
WHEN MATCHED
THEN UPDATE
	SET 
T.NPNPN1 = S.NPNPN1 , T.NPTINM = S.NPTINM , T.NPNPN2 = S.NPNPN2 , T.NPGGFG = S.NPGGFG , T.NPPR20 = S.NPPR20 , T.NPPR21 = S.NPPR21 , T.NPPR22 = S.NPPR22 , T.NPPR14 = S.NPPR14 , T.NPPR15 = S.NPPR15 , T.NPPR16 = S.NPPR16 
, T.NPPR17 = S.NPPR17 , T.NPPR18 = S.NPPR18 , T.NPPR19 = S.NPPR19 , T.NPPR10 = S.NPPR10 , T.NPNA40 = S.NPNA40 , T.NPPR11 = S.NPPR11 , T.NPNA42 = S.NPNA42 , T.NPPR12 = S.NPPR12 , T.NPPR13 = S.NPPR13 , T.NPPR07 = S.NPPR07 , T.NPNA34 = S.NPNA34 , T.NPPR08 = S.NPPR08 , T.NPNA36 = S.NPNA36 , T.NPPR09 = S.NPPR09 
, T.NPNA38 = S.NPNA38 , T.NPPR04 = S.NPPR04 
, T.NPNA21 = S.NPNA21 , T.NPPR05 = S.NPPR05 , T.NPNA23 = S.NPNA23 , T.NPPR06 = S.NPPR06 , T.NPNA32 = S.NPNA32 , T.NPPR01 = S.NPPR01 , T.NPNA25 = S.NPNA25 , T.NPPR02 = S.NPPR02 , T.NPNA17 = S.NPNA17 , T.NPBQDT = S.NPBQDT , T.NPNACD = S.NPNACD , T.NPKWCD = S.NPKWCD , T.NPPR03 = S.NPPR03 , T.NPNA19 = S.NPNA19 , T.NPGHFG = S.NPGHFG , T.NPPHNM = S.NPPHNM , T.NPTEAZ = S.NPTEAZ 
, T.NPKWAZ = S.NPKWAZ , T.NPMLAZ = S.NPMLAZ , T.NPNA13 = S.NPNA13 , T.modified_datetime = S.TMSTMP,
T.deleted_from_source = CASE WHEN s.cmtlvl = 'D' THEN 1 ELSE T.deleted_from_source END
WHEN NOT MATCHED BY TARGET 
THEN 
	INSERT 
		(NPNPN1 , NPTINM , NPNPN2 , NPGGFG , NPPR20 , NPPR21 , NPPR22 , NPPR14 , NPPR15 , NPPR16 
, NPPR17 , NPPR18 , NPPR19 , NPPR10 , NPNA40 , NPPR11 , NPNA42 , NPPR12 , NPPR13 , NPPR07 , NPNA34 , NPPR08 , NPNA36 , NPPR09 
, NPNA38 , NPPR04 
, NPNA21 , NPPR05 , NPNA23 , NPPR06 , NPNA32 , NPPR01 , NPNA25 , NPPR02 , NPNA17 , NPBQDT , NPNACD , NPKWCD , NPPR03 , NPNA19 , NPGHFG , NPPHNM , NPTEAZ 
, NPKWAZ , NPMLAZ , NPNA13 , TMSTMP)
	VALUES
		(NPNPN1 , NPTINM , NPNPN2 , NPGGFG , NPPR20 , NPPR21 , NPPR22 , NPPR14 , NPPR15 , NPPR16 
, NPPR17 , NPPR18 , NPPR19 , NPPR10 , NPNA40 , NPPR11 , NPNA42 , NPPR12 , NPPR13 , NPPR07 , NPNA34 , NPPR08 , NPNA36 , NPPR09 
, NPNA38 , NPPR04 
, NPNA21 , NPPR05 , NPNA23 , NPPR06 , NPNA32 , NPPR01 , NPNA25 , NPPR02 , NPNA17 , NPBQDT , NPNACD , NPKWCD , NPPR03 , NPNA19 , NPGHFG , NPPHNM , NPTEAZ 
, NPKWAZ , NPMLAZ , NPNA13 , S.TMSTMP) ;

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
