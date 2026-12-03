-- Database: AW_SRC
-- Schema: genius
-- Procedure: load_ZUMRDF00

CREATE PROC genius.load_ZUMRDF00

/*
-- Author: 			N Reilly
-- Date:			Sep 25 2011 
-- Description: 	Loads AW_SRC.genius.ZUMRDF00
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
SET @v_process_name = 'load_ZUMRDF00'
SET @v_source_name = 'AW_STG.genius.ZUMRDF00'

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

MERGE AW_SRC.genius.ZUMRDF00 AS T
	USING
	( SELECT DISTINCT s1.MRDVST , s1.MRDVEN , s1.MREDDC , s1.MRDVSQ , s1.MRDVEP , s1.MRDVPT , s1.MRDVFE , s1.MRDVUV , s1.MRDVF7 , s1.MRDVF8 , s1.MRDVF9 , s1.MRDVF0 
, s1.MRDVF1 , s1.MRDVF2 , s1.MRDVF3 , s1.MRDVF4 , s1.MRDVF5 , s1.MRDVF6 , s1.MRDVP5 , s1.MRDVP6 , s1.MRDVP7 , s1.MRDVP8 , s1.MRDVP9 , s1.MRDVP0 
, s1.MRDVDP , s1.MRDVPR 
, s1.MRDVP1 , s1.MRDVP2 , s1.MRDVP3 , s1.MRDVP4 , CASE WHEN s1.CMTLVL IN ( 'I', 'U' ) THEN 'M' ELSE 'D' END AS CMTLVL  , s1.TMSTMP
		FROM AW_STG.genius.ZUMRDF00 s1 INNER JOIN (SELECT MREDDC ,MAX(TMSTMP) as TMSTMP FROM AW_STG.genius.ZUMRDF00 group by MREDDC  ) as s2 on s1.MREDDC = s2.MREDDC AND s1.tmstmp = s2.TMSTMP ) AS S 
ON (T.MREDDC = S.MREDDC)
WHEN MATCHED
THEN UPDATE
	SET 
T.MRDVST = S.MRDVST , T.MRDVEN = S.MRDVEN , T.MREDDC = S.MREDDC , T.MRDVSQ = S.MRDVSQ , T.MRDVEP = S.MRDVEP , T.MRDVPT = S.MRDVPT , T.MRDVFE = S.MRDVFE , T.MRDVUV = S.MRDVUV , T.MRDVF7 = S.MRDVF7 , T.MRDVF8 = S.MRDVF8 , T.MRDVF9 = S.MRDVF9 , T.MRDVF0 = S.MRDVF0 
, T.MRDVF1 = S.MRDVF1 , T.MRDVF2 = S.MRDVF2 , T.MRDVF3 = S.MRDVF3 , T.MRDVF4 = S.MRDVF4 , T.MRDVF5 = S.MRDVF5 , T.MRDVF6 = S.MRDVF6 , T.MRDVP5 = S.MRDVP5 , T.MRDVP6 = S.MRDVP6 , T.MRDVP7 = S.MRDVP7 , T.MRDVP8 = S.MRDVP8 , T.MRDVP9 = S.MRDVP9 , T.MRDVP0 = S.MRDVP0 
, T.MRDVDP = S.MRDVDP , T.MRDVPR = S.MRDVPR 
, T.MRDVP1 = S.MRDVP1 , T.MRDVP2 = S.MRDVP2 , T.MRDVP3 = S.MRDVP3 , T.MRDVP4 = S.MRDVP4 , T.modified_datetime = S.TMSTMP,
T.deleted_from_source = CASE WHEN s.cmtlvl = 'D' THEN 1 ELSE T.deleted_from_source END
WHEN NOT MATCHED BY TARGET 
THEN 
	INSERT 
		(MRDVST , MRDVEN , MREDDC , MRDVSQ , MRDVEP , MRDVPT , MRDVFE , MRDVUV , MRDVF7 , MRDVF8 , MRDVF9 , MRDVF0 
, MRDVF1 , MRDVF2 , MRDVF3 , MRDVF4 , MRDVF5 , MRDVF6 , MRDVP5 , MRDVP6 , MRDVP7 , MRDVP8 , MRDVP9 , MRDVP0 
, MRDVDP , MRDVPR 
, MRDVP1 , MRDVP2 , MRDVP3 , MRDVP4 , TMSTMP)
	VALUES
		(MRDVST , MRDVEN , MREDDC , MRDVSQ , MRDVEP , MRDVPT , MRDVFE , MRDVUV , MRDVF7 , MRDVF8 , MRDVF9 , MRDVF0 
, MRDVF1 , MRDVF2 , MRDVF3 , MRDVF4 , MRDVF5 , MRDVF6 , MRDVP5 , MRDVP6 , MRDVP7 , MRDVP8 , MRDVP9 , MRDVP0 
, MRDVDP , MRDVPR 
, MRDVP1 , MRDVP2 , MRDVP3 , MRDVP4 , S.TMSTMP) ;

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
