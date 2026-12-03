-- Database: AW_SRC
-- Schema: genius
-- Procedure: load_ZNN8DF00_AdditionalDetails

CREATE PROC genius.load_ZNN8DF00_AdditionalDetails

/*
-- Author: 			N Reilly
-- Date:			Sep 25 2011 
-- Description: 	Loads AW_SRC.genius.ZNN8DF00_AdditionalDetails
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
SET @v_process_name = 'load_ZNN8DF00_AdditionalDetails'
SET @v_source_name = 'AW_STG.genius.ZNN8DF00_AdditionalDetails'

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

MERGE AW_SRC.genius.ZNN8DF00_AdditionalDetails AS T
	USING
	( SELECT DISTINCT s1.N8NACD , s1.N8NUCD , s1.N8AT06 , s1.N8AT04 
, s1.N8AT25 , s1.N8AT26 , s1.N8AT31 , s1.N8AT27 , s1.N8AT28 , s1.N8AD70 , s1.N8AT19 , s1.N8AT20 , s1.N8AT21 , s1.N8AT22 , s1.N8AT23 , s1.N8AT24 
, s1.N8AT13 , s1.N8AT14 
, s1.N8AT15 , s1.N8AT16 , s1.N8AT17 , s1.N8AT18 , s1.N8AT01 , s1.N8AV14 , s1.N8AT02 , s1.N8AT03 , s1.N8AT07 , s1.N8AT08 , s1.N8AD72 , s1.N8AT09 , s1.N8AT10 , s1.N8AT11 , s1.N8AT12 , s1.N8NRGU 
, s1.N8AD71 , s1.N8AV01 , s1.N8AV02 , s1.N8AT05 , s1.N8AT32 , s1.N8C1CD , s1.N8C2CD , s1.N8AT29 , s1.N8AT30 , CASE WHEN s1.CMTLVL IN ( 'I', 'U' ) THEN 'M' ELSE 'D' END AS CMTLVL  , s1.TMSTMP
		FROM AW_STG.genius.ZNN8DF00_AdditionalDetails s1 INNER JOIN (SELECT N8AT01 ,MAX(TMSTMP) as TMSTMP FROM AW_STG.genius.ZNN8DF00_AdditionalDetails group by N8AT01  ) as s2 on s1.N8AT01 = s2.N8AT01 AND s1.tmstmp = s2.TMSTMP ) AS S 
ON (T.N8AT01 = S.N8AT01)
WHEN MATCHED
THEN UPDATE
	SET 
T.N8NACD = S.N8NACD , T.N8NUCD = S.N8NUCD , T.N8AT06 = S.N8AT06 , T.N8AT04 = S.N8AT04 
, T.N8AT25 = S.N8AT25 , T.N8AT26 = S.N8AT26 , T.N8AT31 = S.N8AT31 , T.N8AT27 = S.N8AT27 , T.N8AT28 = S.N8AT28 , T.N8AD70 = S.N8AD70 , T.N8AT19 = S.N8AT19 , T.N8AT20 = S.N8AT20 , T.N8AT21 = S.N8AT21 , T.N8AT22 = S.N8AT22 , T.N8AT23 = S.N8AT23 , T.N8AT24 = S.N8AT24 
, T.N8AT13 = S.N8AT13 , T.N8AT14 = S.N8AT14 
, T.N8AT15 = S.N8AT15 , T.N8AT16 = S.N8AT16 , T.N8AT17 = S.N8AT17 , T.N8AT18 = S.N8AT18 , T.N8AT01 = S.N8AT01 , T.N8AV14 = S.N8AV14 , T.N8AT02 = S.N8AT02 , T.N8AT03 = S.N8AT03 , T.N8AT07 = S.N8AT07 , T.N8AT08 = S.N8AT08 , T.N8AD72 = S.N8AD72 , T.N8AT09 = S.N8AT09 , T.N8AT10 = S.N8AT10 , T.N8AT11 = S.N8AT11 , T.N8AT12 = S.N8AT12 , T.N8NRGU = S.N8NRGU 
, T.N8AD71 = S.N8AD71 , T.N8AV01 = S.N8AV01 , T.N8AV02 = S.N8AV02 , T.N8AT05 = S.N8AT05 , T.N8AT32 = S.N8AT32 , T.N8C1CD = S.N8C1CD , T.N8C2CD = S.N8C2CD , T.N8AT29 = S.N8AT29 , T.N8AT30 = S.N8AT30 , T.modified_datetime = S.TMSTMP,
T.deleted_from_source = CASE WHEN s.cmtlvl = 'D' THEN 1 ELSE T.deleted_from_source END
WHEN NOT MATCHED BY TARGET 
THEN 
	INSERT 
		(N8NACD , N8NUCD , N8AT06 , N8AT04 
, N8AT25 , N8AT26 , N8AT31 , N8AT27 , N8AT28 , N8AD70 , N8AT19 , N8AT20 , N8AT21 , N8AT22 , N8AT23 , N8AT24 
, N8AT13 , N8AT14 
, N8AT15 , N8AT16 , N8AT17 , N8AT18 , N8AT01 , N8AV14 , N8AT02 , N8AT03 , N8AT07 , N8AT08 , N8AD72 , N8AT09 , N8AT10 , N8AT11 , N8AT12 , N8NRGU 
, N8AD71 , N8AV01 , N8AV02 , N8AT05 , N8AT32 , N8C1CD , N8C2CD , N8AT29 , N8AT30 , TMSTMP)
	VALUES
		(N8NACD , N8NUCD , N8AT06 , N8AT04 
, N8AT25 , N8AT26 , N8AT31 , N8AT27 , N8AT28 , N8AD70 , N8AT19 , N8AT20 , N8AT21 , N8AT22 , N8AT23 , N8AT24 
, N8AT13 , N8AT14 
, N8AT15 , N8AT16 , N8AT17 , N8AT18 , N8AT01 , N8AV14 , N8AT02 , N8AT03 , N8AT07 , N8AT08 , N8AD72 , N8AT09 , N8AT10 , N8AT11 , N8AT12 , N8NRGU 
, N8AD71 , N8AV01 , N8AV02 , N8AT05 , N8AT32 , N8C1CD , N8C2CD , N8AT29 , N8AT30 , S.TMSTMP) ;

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
