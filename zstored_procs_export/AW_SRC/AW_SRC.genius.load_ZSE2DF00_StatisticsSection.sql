-- Database: AW_SRC
-- Schema: genius
-- Procedure: load_ZSE2DF00_StatisticsSection

CREATE PROC genius.load_ZSE2DF00_StatisticsSection

/*
-- Author: 			N Reilly
-- Date:			Sep 25 2011 
-- Description: 	Loads AW_SRC.genius.ZSE2DF00_StatisticsSection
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
SET @v_process_name = 'load_ZSE2DF00_StatisticsSection'
SET @v_source_name = 'AW_STG.genius.ZSE2DF00_StatisticsSection'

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

MERGE AW_SRC.genius.ZSE2DF00_StatisticsSection AS T
	USING
	( SELECT DISTINCT s1.E2SFL4 , s1.E2SFV4 , s1.E2T2CD , s1.E2A1CD , s1.E2A2CD , s1.E2A3CD , s1.E2SFL1 , s1.E2SFV1 , s1.E2C2CD , s1.E2C3CD , s1.E2C4CD , s1.E2G1CD 
, s1.E2G2CD , s1.E2T1CD , s1.E2PRCO , s1.E2KPSQ , s1.E2RECD , s1.E2SXCD , s1.E2RGCD , s1.E2C1CD , s1.E2SFEN , s1.E2E2F8 , s1.E2E2F2 , s1.E2E2F3 
, s1.E2E2F4 , s1.E2E2F5 , s1.E2E2F6 , s1.E2E2F7 , s1.E2CTCC , s1.E2CTCO , s1.E2RTCD , s1.E2CVT1 , s1.E2CVT2 , s1.E2E2F1 , s1.E2SFL5 , s1.E2SFV5 , s1.E2SFL6 , s1.E2SFV6 , s1.E2CVSQ , s1.E2CVEN 
, s1.E2SFL2 , s1.E2SFV2 
, s1.E2SFL3 , s1.E2SFV3 , s1.E2E0CD , s1.E2E2CD , s1.E2FANO , s1.E2FBCD 
, s1.E2CVN3 , s1.E2CVN4 , s1.E2MANU , s1.E2MASE , s1.E2MAEO , s1.E2RKRS , s1.E2SDSQ , CASE WHEN s1.CMTLVL IN ( 'I', 'U' ) THEN 'M' ELSE 'D' END AS CMTLVL  , s1.TMSTMP
		FROM AW_STG.genius.ZSE2DF00_StatisticsSection s1 INNER JOIN (SELECT E2E0CD , E2E2CD ,MAX(TMSTMP) as TMSTMP FROM AW_STG.genius.ZSE2DF00_StatisticsSection group by E2E0CD , E2E2CD  ) as s2 on s1.E2E0CD = s2.E2E0CD AND s1.E2E2CD = s2.E2E2CD AND s1.tmstmp = s2.TMSTMP ) AS S 
ON (T.E2E0CD = S.E2E0CD AND T.E2E2CD = S.E2E2CD)
WHEN MATCHED
THEN UPDATE
	SET 
T.E2SFL4 = S.E2SFL4 , T.E2SFV4 = S.E2SFV4 , T.E2T2CD = S.E2T2CD , T.E2A1CD = S.E2A1CD , T.E2A2CD = S.E2A2CD , T.E2A3CD = S.E2A3CD , T.E2SFL1 = S.E2SFL1 , T.E2SFV1 = S.E2SFV1 , T.E2C2CD = S.E2C2CD , T.E2C3CD = S.E2C3CD , T.E2C4CD = S.E2C4CD , T.E2G1CD = S.E2G1CD 
, T.E2G2CD = S.E2G2CD , T.E2T1CD = S.E2T1CD , T.E2PRCO = S.E2PRCO , T.E2KPSQ = S.E2KPSQ , T.E2RECD = S.E2RECD , T.E2SXCD = S.E2SXCD , T.E2RGCD = S.E2RGCD , T.E2C1CD = S.E2C1CD , T.E2SFEN = S.E2SFEN , T.E2E2F8 = S.E2E2F8 , T.E2E2F2 = S.E2E2F2 , T.E2E2F3 = S.E2E2F3 
, T.E2E2F4 = S.E2E2F4 , T.E2E2F5 = S.E2E2F5 , T.E2E2F6 = S.E2E2F6 , T.E2E2F7 = S.E2E2F7 , T.E2CTCC = S.E2CTCC , T.E2CTCO = S.E2CTCO , T.E2RTCD = S.E2RTCD , T.E2CVT1 = S.E2CVT1 , T.E2CVT2 = S.E2CVT2 , T.E2E2F1 = S.E2E2F1 , T.E2SFL5 = S.E2SFL5 , T.E2SFV5 = S.E2SFV5 , T.E2SFL6 = S.E2SFL6 , T.E2SFV6 = S.E2SFV6 , T.E2CVSQ = S.E2CVSQ , T.E2CVEN = S.E2CVEN 
, T.E2SFL2 = S.E2SFL2 , T.E2SFV2 = S.E2SFV2 
, T.E2SFL3 = S.E2SFL3 , T.E2SFV3 = S.E2SFV3 , T.E2E0CD = S.E2E0CD , T.E2E2CD = S.E2E2CD , T.E2FANO = S.E2FANO , T.E2FBCD = S.E2FBCD 
, T.E2CVN3 = S.E2CVN3 , T.E2CVN4 = S.E2CVN4 , T.E2MANU = S.E2MANU , T.E2MASE = S.E2MASE , T.E2MAEO = S.E2MAEO , T.E2RKRS = S.E2RKRS , T.E2SDSQ = S.E2SDSQ , T.modified_datetime = S.TMSTMP,
T.deleted_from_source = CASE WHEN s.cmtlvl = 'D' THEN 1 ELSE T.deleted_from_source END
WHEN NOT MATCHED BY TARGET 
THEN 
	INSERT 
		(E2SFL4 , E2SFV4 , E2T2CD , E2A1CD , E2A2CD , E2A3CD , E2SFL1 , E2SFV1 , E2C2CD , E2C3CD , E2C4CD , E2G1CD 
, E2G2CD , E2T1CD , E2PRCO , E2KPSQ , E2RECD , E2SXCD , E2RGCD , E2C1CD , E2SFEN , E2E2F8 , E2E2F2 , E2E2F3 
, E2E2F4 , E2E2F5 , E2E2F6 , E2E2F7 , E2CTCC , E2CTCO , E2RTCD , E2CVT1 , E2CVT2 , E2E2F1 , E2SFL5 , E2SFV5 , E2SFL6 , E2SFV6 , E2CVSQ , E2CVEN 
, E2SFL2 , E2SFV2 
, E2SFL3 , E2SFV3 , E2E0CD , E2E2CD , E2FANO , E2FBCD 
, E2CVN3 , E2CVN4 , E2MANU , E2MASE , E2MAEO , E2RKRS , E2SDSQ , TMSTMP)
	VALUES
		(E2SFL4 , E2SFV4 , E2T2CD , E2A1CD , E2A2CD , E2A3CD , E2SFL1 , E2SFV1 , E2C2CD , E2C3CD , E2C4CD , E2G1CD 
, E2G2CD , E2T1CD , E2PRCO , E2KPSQ , E2RECD , E2SXCD , E2RGCD , E2C1CD , E2SFEN , E2E2F8 , E2E2F2 , E2E2F3 
, E2E2F4 , E2E2F5 , E2E2F6 , E2E2F7 , E2CTCC , E2CTCO , E2RTCD , E2CVT1 , E2CVT2 , E2E2F1 , E2SFL5 , E2SFV5 , E2SFL6 , E2SFV6 , E2CVSQ , E2CVEN 
, E2SFL2 , E2SFV2 
, E2SFL3 , E2SFV3 , E2E0CD , E2E2CD , E2FANO , E2FBCD 
, E2CVN3 , E2CVN4 , E2MANU , E2MASE , E2MAEO , E2RKRS , E2SDSQ , S.TMSTMP) ;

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
