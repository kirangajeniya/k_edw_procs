-- Database: AW_SRC
-- Schema: genius
-- Procedure: load_ZSE0DF00_StatisticsHeader

CREATE PROC genius.load_ZSE0DF00_StatisticsHeader

/*
-- Author: 			N Reilly
-- Date:			Sep 25 2011 
-- Description: 	Loads AW_SRC.genius.ZSE0DF00_StatisticsHeader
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
SET @v_process_name = 'load_ZSE0DF00_StatisticsHeader'
SET @v_source_name = 'AW_STG.genius.ZSE0DF00_StatisticsHeader'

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

MERGE AW_SRC.genius.ZSE0DF00_StatisticsHeader AS T
	USING
	( SELECT DISTINCT s1.E0E0CD , s1.E0FANO , s1.E0NRGU , s1.E0COCD , s1.E0TRCD 
, s1.E0DJD1 , s1.E0DJQ1 , s1.E0FGTD , s1.E0FCRP , s1.E0UWYR , s1.E0E0C1 
, s1.E0E0C2 , s1.E0MANU , s1.E0MASE , s1.E0MAEO , s1.E0EDNO , s1.E0SMTY , s1.E0CVAC , s1.E0E0FA , s1.E0E0FB , s1.E0E0FC , s1.E0E0F4 , s1.E0E0F5 , s1.E0E0F6 , s1.E0E0F7 , s1.E0E0F8 , s1.E0E0F9 , s1.E0MA2V , s1.E0MA3W , s1.E0MA3V , s1.E0E0F1 , s1.E0E0F2 , s1.E0E0F3 
, s1.E0DPCD , s1.E0MABN 
, s1.E0CYOR , s1.E0MA1W , s1.E0MA1V , s1.E0MA2W , s1.E0MAIO , s1.E0PNSN , s1.E0BRNC , s1.E0E0N1 , s1.E0E0N2 , s1.E0CNCD , s1.E0OGCU , s1.E0PRCO , s1.E0KPSQ , s1.E0MJCD 
, s1.E0MNCD , s1.E0MAIT , CASE WHEN s1.CMTLVL IN ( 'I', 'U' ) THEN 'M' ELSE 'D' END AS CMTLVL  , s1.TMSTMP
		FROM AW_STG.genius.ZSE0DF00_StatisticsHeader s1 INNER JOIN (SELECT E0E0CD ,MAX(TMSTMP) as TMSTMP FROM AW_STG.genius.ZSE0DF00_StatisticsHeader group by E0E0CD  ) as s2 on s1.E0E0CD = s2.E0E0CD AND s1.tmstmp = s2.TMSTMP ) AS S 
ON (T.E0E0CD = S.E0E0CD)
WHEN MATCHED
THEN UPDATE
	SET 
T.E0E0CD = S.E0E0CD , T.E0FANO = S.E0FANO , T.E0NRGU = S.E0NRGU , T.E0COCD = S.E0COCD , T.E0TRCD = S.E0TRCD 
, T.E0DJD1 = S.E0DJD1 , T.E0DJQ1 = S.E0DJQ1 , T.E0FGTD = S.E0FGTD , T.E0FCRP = S.E0FCRP , T.E0UWYR = S.E0UWYR , T.E0E0C1 = S.E0E0C1 
, T.E0E0C2 = S.E0E0C2 , T.E0MANU = S.E0MANU , T.E0MASE = S.E0MASE , T.E0MAEO = S.E0MAEO , T.E0EDNO = S.E0EDNO , T.E0SMTY = S.E0SMTY , T.E0CVAC = S.E0CVAC , T.E0E0FA = S.E0E0FA , T.E0E0FB = S.E0E0FB , T.E0E0FC = S.E0E0FC , T.E0E0F4 = S.E0E0F4 , T.E0E0F5 = S.E0E0F5 , T.E0E0F6 = S.E0E0F6 , T.E0E0F7 = S.E0E0F7 , T.E0E0F8 = S.E0E0F8 , T.E0E0F9 = S.E0E0F9 , T.E0MA2V = S.E0MA2V , T.E0MA3W = S.E0MA3W , T.E0MA3V = S.E0MA3V , T.E0E0F1 = S.E0E0F1 , T.E0E0F2 = S.E0E0F2 , T.E0E0F3 = S.E0E0F3 
, T.E0DPCD = S.E0DPCD , T.E0MABN = S.E0MABN 
, T.E0CYOR = S.E0CYOR , T.E0MA1W = S.E0MA1W , T.E0MA1V = S.E0MA1V , T.E0MA2W = S.E0MA2W , T.E0MAIO = S.E0MAIO , T.E0PNSN = S.E0PNSN , T.E0BRNC = S.E0BRNC , T.E0E0N1 = S.E0E0N1 , T.E0E0N2 = S.E0E0N2 , T.E0CNCD = S.E0CNCD , T.E0OGCU = S.E0OGCU , T.E0PRCO = S.E0PRCO , T.E0KPSQ = S.E0KPSQ , T.E0MJCD = S.E0MJCD 
, T.E0MNCD = S.E0MNCD , T.E0MAIT = S.E0MAIT , T.modified_datetime = S.TMSTMP,
T.deleted_from_source = CASE WHEN s.cmtlvl = 'D' THEN 1 ELSE T.deleted_from_source END
WHEN NOT MATCHED BY TARGET 
THEN 
	INSERT 
		(E0E0CD , E0FANO , E0NRGU , E0COCD , E0TRCD 
, E0DJD1 , E0DJQ1 , E0FGTD , E0FCRP , E0UWYR , E0E0C1 
, E0E0C2 , E0MANU , E0MASE , E0MAEO , E0EDNO , E0SMTY , E0CVAC , E0E0FA , E0E0FB , E0E0FC , E0E0F4 , E0E0F5 , E0E0F6 , E0E0F7 , E0E0F8 , E0E0F9 , E0MA2V , E0MA3W , E0MA3V , E0E0F1 , E0E0F2 , E0E0F3 
, E0DPCD , E0MABN 
, E0CYOR , E0MA1W , E0MA1V , E0MA2W , E0MAIO , E0PNSN , E0BRNC , E0E0N1 , E0E0N2 , E0CNCD , E0OGCU , E0PRCO , E0KPSQ , E0MJCD 
, E0MNCD , E0MAIT , TMSTMP)
	VALUES
		(E0E0CD , E0FANO , E0NRGU , E0COCD , E0TRCD 
, E0DJD1 , E0DJQ1 , E0FGTD , E0FCRP , E0UWYR , E0E0C1 
, E0E0C2 , E0MANU , E0MASE , E0MAEO , E0EDNO , E0SMTY , E0CVAC , E0E0FA , E0E0FB , E0E0FC , E0E0F4 , E0E0F5 , E0E0F6 , E0E0F7 , E0E0F8 , E0E0F9 , E0MA2V , E0MA3W , E0MA3V , E0E0F1 , E0E0F2 , E0E0F3 
, E0DPCD , E0MABN 
, E0CYOR , E0MA1W , E0MA1V , E0MA2W , E0MAIO , E0PNSN , E0BRNC , E0E0N1 , E0E0N2 , E0CNCD , E0OGCU , E0PRCO , E0KPSQ , E0MJCD 
, E0MNCD , E0MAIT , S.TMSTMP) ;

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
