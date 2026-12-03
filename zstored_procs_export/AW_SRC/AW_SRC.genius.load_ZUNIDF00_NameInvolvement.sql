-- Database: AW_SRC
-- Schema: genius
-- Procedure: load_ZUNIDF00_NameInvolvement

CREATE PROC genius.load_ZUNIDF00_NameInvolvement

/*
-- Author: 			N Reilly
-- Date:			Sep 25 2011 
-- Description: 	Loads AW_SRC.genius.ZUNIDF00_NameInvolvement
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
SET @v_process_name = 'load_ZUNIDF00_NameInvolvement'
SET @v_source_name = 'AW_STG.genius.ZUNIDF00_NameInvolvement'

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

MERGE AW_SRC.genius.ZUNIDF00_NameInvolvement AS T
	USING
	( SELECT DISTINCT s1.NIFBCD , s1.NIFDCD , s1.NIFECD , s1.NIFCCC , s1.NINISD 
, s1.NINIED , s1.NINACD , s1.NIU1CD , s1.NIU2CD , s1.NIACID , s1.NISBCD , s1.NINUCD 
, s1.NIMANU , s1.NIMASE , s1.NIRKRS , s1.NINIMS , s1.NINITP , s1.NIISSQ , s1.NICOCD , s1.NILECD , s1.NIADCD , s1.NINRGU , s1.NIFANO , CASE WHEN s1.CMTLVL IN ( 'I', 'U' ) THEN 'M' ELSE 'D' END AS CMTLVL  , s1.TMSTMP
		FROM AW_STG.genius.ZUNIDF00_NameInvolvement s1 INNER JOIN (SELECT NINACD , NIU1CD , NIISSQ ,MAX(TMSTMP) as TMSTMP FROM AW_STG.genius.ZUNIDF00_NameInvolvement group by NINACD , NIU1CD , NIISSQ  ) as s2 on s1.NINACD = s2.NINACD AND s1.NIU1CD = s2.NIU1CD AND s1.NIISSQ = s2.NIISSQ AND s1.tmstmp = s2.TMSTMP ) AS S 
ON (T.NINACD = S.NINACD AND T.NIU1CD = S.NIU1CD AND T.NIISSQ = S.NIISSQ)
WHEN MATCHED
THEN UPDATE
	SET 
T.NIFBCD = S.NIFBCD , T.NIFDCD = S.NIFDCD , T.NIFECD = S.NIFECD , T.NIFCCC = S.NIFCCC , T.NINISD = S.NINISD 
, T.NINIED = S.NINIED , T.NINACD = S.NINACD , T.NIU1CD = S.NIU1CD , T.NIU2CD = S.NIU2CD , T.NIACID = S.NIACID , T.NISBCD = S.NISBCD , T.NINUCD = S.NINUCD 
, T.NIMANU = S.NIMANU , T.NIMASE = S.NIMASE , T.NIRKRS = S.NIRKRS , T.NINIMS = S.NINIMS , T.NINITP = S.NINITP , T.NIISSQ = S.NIISSQ , T.NICOCD = S.NICOCD , T.NILECD = S.NILECD , T.NIADCD = S.NIADCD , T.NINRGU = S.NINRGU , T.NIFANO = S.NIFANO , T.modified_datetime = S.TMSTMP,
T.deleted_from_source = CASE WHEN s.cmtlvl = 'D' THEN 1 ELSE T.deleted_from_source END
WHEN NOT MATCHED BY TARGET 
THEN 
	INSERT 
		(NIFBCD , NIFDCD , NIFECD , NIFCCC , NINISD 
, NINIED , NINACD , NIU1CD , NIU2CD , NIACID , NISBCD , NINUCD 
, NIMANU , NIMASE , NIRKRS , NINIMS , NINITP , NIISSQ , NICOCD , NILECD , NIADCD , NINRGU , NIFANO , TMSTMP)
	VALUES
		(NIFBCD , NIFDCD , NIFECD , NIFCCC , NINISD 
, NINIED , NINACD , NIU1CD , NIU2CD , NIACID , NISBCD , NINUCD 
, NIMANU , NIMASE , NIRKRS , NINIMS , NINITP , NIISSQ , NICOCD , NILECD , NIADCD , NINRGU , NIFANO , S.TMSTMP) ;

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
