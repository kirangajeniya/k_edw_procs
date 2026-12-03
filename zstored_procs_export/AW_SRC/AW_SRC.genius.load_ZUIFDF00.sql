-- Database: AW_SRC
-- Schema: genius
-- Procedure: load_ZUIFDF00


create PROC [genius].[load_ZUIFDF00]

/*
-- Author: 			rmm
-- Date:			4/2/12
-- Description: 	Loads AW_SRC.genius.ZUIFDF00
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
SET @v_process_name = 'load_ZUIFDF00'
SET @v_source_name = 'AW_STG.genius.ZUIFDF00'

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


MERGE AW_SRC.genius.ZUIFDF00 AS T
	USING
	( SELECT DISTINCT s1.IFMANU, s1.IFMASE, s1.IFIESG, s1.IFIFNM, s1.IFDUDT, s1.IFIFFD, s1.IFIFTD, s1.IFIFSP, s1.IFIFF1, s1.IFIFF2, s1.IFIFF3, s1.IFIFF4, s1.IFIFF5, s1.IFIFF6, s1.IFCTDD, s1.IFIDS1, s1.IFIDS2, s1.IFIDS3, s1.CMTLVL, s1.RECSTS, s1.TMSTMP
		FROM AW_STG.genius.ZUIFDF00 s1 INNER JOIN (SELECT IFMANU, IFMASE, IFIESG, IFIFNM,MAX(TMSTMP) as TMSTMP FROM AW_STG.genius.ZUIFDF00 group by IFMANU, IFMASE, IFIESG, IFIFNM  ) as s2 on s1.IFMANU = s2.IFMANU AND s1.IFMASE = s2.IFMASE AND s1.IFIESG = s2.IFIESG AND s1.IFIFNM = s2.IFIFNM  AND s1.tmstmp = s2.TMSTMP ) AS S 
ON (T.IFMANU = S.IFMANU AND T.IFMASE = S.IFMASE AND T.IFIESG = S.IFIESG AND T.IFIFNM = S.IFIFNM)
WHEN MATCHED
THEN UPDATE
	SET 
T.IFMANU = S.IFMANU 
, T.IFMASE = S.IFMASE 
, T.IFIESG = S.IFIESG 
, T.IFIFNM = S.IFIFNM 
, T.IFDUDT = S.IFDUDT
, T.IFIFFD = S.IFIFFD
, T.IFIFTD = S.IFIFTD
, T.IFIFSP = S.IFIFSP
, T.IFIFF1 = S.IFIFF1
, T.IFIFF2 = S.IFIFF2
, T.IFIFF3 = S.IFIFF3
, T.IFIFF4 = S.IFIFF4
, T.IFIFF5 = S.IFIFF5
, T.IFIFF6 = S.IFIFF6
, T.IFCTDD = S.IFCTDD
, T.IFIDS1 = S.IFIDS1
, T.IFIDS2 = S.IFIDS2
, T.IFIDS3 = S.IFIDS3
, T.CMTLVL = S.CMTLVL 
, T.RECSTS = S.RECSTS 
, T.modified_datetime = S.TMSTMP,
T.deleted_from_source = CASE WHEN s.cmtlvl = 'D' THEN 1 ELSE T.deleted_from_source END
WHEN NOT MATCHED BY TARGET 
THEN 
	INSERT 
		( IFMANU, IFMASE, IFIESG, IFIFNM, IFDUDT, IFIFFD, IFIFTD, IFIFSP, IFIFF1, IFIFF2, IFIFF3, IFIFF4, IFIFF5, IFIFF6, IFCTDD, IFIDS1, IFIDS2, IFIDS3 , CMTLVL, RECSTS ,TMSTMP)
	VALUES
		(IFMANU, IFMASE, IFIESG, IFIFNM, IFDUDT, IFIFFD, IFIFTD, IFIFSP, IFIFF1, IFIFF2, IFIFF3, IFIFF4, IFIFF5, IFIFF6, IFCTDD, IFIDS1, IFIDS2, IFIDS3 , CMTLVL, RECSTS , S.TMSTMP) ;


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

