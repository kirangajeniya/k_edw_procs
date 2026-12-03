-- Database: AW_SRC
-- Schema: genius
-- Procedure: load_CAELDF00

CREATE PROC genius.load_CAELDF00

/*
-- Author: 			N Reilly
-- Date:			Sep 25 2011 
-- Description: 	Loads AW_SRC.genius.CAELDF00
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
SET @v_process_name = 'load_CAELDF00'
SET @v_source_name = 'AW_STG.genius.CAELDF00'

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

MERGE AW_SRC.genius.CAELDF00 AS T
	USING
	( SELECT DISTINCT s1.LDCNIS , s1.LDLYLT 
, s1.LDATLT , s1.LDDPRM , s1.LDFMDT , s1.LDFNIS , s1.LDUSP3 , s1.LDUSD3 
, s1.LDUSA1 , s1.LDUSA2 , s1.LDUSA3 , s1.LDRECD , s1.LDCROL , s1.LDDTF1 , s1.LDDTF2 , s1.LDDTF3 , s1.LDDV1L , s1.LDDV1V , s1.LDDV2L , s1.LDDSQN , s1.LDDCMP , s1.LDLLCY , s1.LDALCY , s1.LDPMCY , s1.LDDFPL , s1.LDUSP1 , s1.LDUSP2 , s1.LDTODT , s1.LDDNAR 
, s1.LDDTD1 
, s1.LDDTD2 , s1.LDPRPC , s1.LDRTML , s1.LDMANU , s1.LDMASE , s1.LDRKRS , s1.LDSDSQ , s1.LDCVSQ , s1.LDVERS , s1.LDUSC1 , s1.LDUSC2 , s1.LDUSC3 , s1.LDUST1 , s1.LDUST2 , s1.LDUST3 , s1.LDDV2V , s1.LDDV3L , s1.LDDV3V , s1.LDGPRE , CASE WHEN s1.CMTLVL IN ( 'I', 'U' ) THEN 'M' ELSE 'D' END AS CMTLVL  , s1.TMSTMP
		FROM AW_STG.genius.CAELDF00 s1 INNER JOIN (SELECT LDDSQN , LDMANU , LDMASE ,MAX(TMSTMP) as TMSTMP FROM AW_STG.genius.CAELDF00 group by LDDSQN , LDMANU , LDMASE  ) as s2 on s1.LDDSQN = s2.LDDSQN AND s1.LDMANU = s2.LDMANU AND s1.LDMASE = s2.LDMASE AND s1.tmstmp = s2.TMSTMP ) AS S 
ON (T.LDDSQN = S.LDDSQN AND T.LDMANU = S.LDMANU AND T.LDMASE = S.LDMASE)
WHEN MATCHED
THEN UPDATE
	SET 
T.LDCNIS = S.LDCNIS , T.LDLYLT = S.LDLYLT 
, T.LDATLT = S.LDATLT , T.LDDPRM = S.LDDPRM , T.LDFMDT = S.LDFMDT , T.LDFNIS = S.LDFNIS , T.LDUSP3 = S.LDUSP3 , T.LDUSD3 = S.LDUSD3 
, T.LDUSA1 = S.LDUSA1 , T.LDUSA2 = S.LDUSA2 , T.LDUSA3 = S.LDUSA3 , T.LDRECD = S.LDRECD , T.LDCROL = S.LDCROL , T.LDDTF1 = S.LDDTF1 , T.LDDTF2 = S.LDDTF2 , T.LDDTF3 = S.LDDTF3 , T.LDDV1L = S.LDDV1L , T.LDDV1V = S.LDDV1V , T.LDDV2L = S.LDDV2L , T.LDDSQN = S.LDDSQN , T.LDDCMP = S.LDDCMP , T.LDLLCY = S.LDLLCY , T.LDALCY = S.LDALCY , T.LDPMCY = S.LDPMCY , T.LDDFPL = S.LDDFPL , T.LDUSP1 = S.LDUSP1 , T.LDUSP2 = S.LDUSP2 , T.LDTODT = S.LDTODT , T.LDDNAR = S.LDDNAR 
, T.LDDTD1 = S.LDDTD1 
, T.LDDTD2 = S.LDDTD2 , T.LDPRPC = S.LDPRPC , T.LDRTML = S.LDRTML , T.LDMANU = S.LDMANU , T.LDMASE = S.LDMASE , T.LDRKRS = S.LDRKRS , T.LDSDSQ = S.LDSDSQ , T.LDCVSQ = S.LDCVSQ , T.LDVERS = S.LDVERS , T.LDUSC1 = S.LDUSC1 , T.LDUSC2 = S.LDUSC2 , T.LDUSC3 = S.LDUSC3 , T.LDUST1 = S.LDUST1 , T.LDUST2 = S.LDUST2 , T.LDUST3 = S.LDUST3 , T.LDDV2V = S.LDDV2V , T.LDDV3L = S.LDDV3L , T.LDDV3V = S.LDDV3V , T.LDGPRE = S.LDGPRE , T.modified_datetime = S.TMSTMP,
T.deleted_from_source = CASE WHEN s.cmtlvl = 'D' THEN 1 ELSE T.deleted_from_source END
WHEN NOT MATCHED BY TARGET 
THEN 
	INSERT 
		(LDCNIS , LDLYLT 
, LDATLT , LDDPRM , LDFMDT , LDFNIS , LDUSP3 , LDUSD3 
, LDUSA1 , LDUSA2 , LDUSA3 , LDRECD , LDCROL , LDDTF1 , LDDTF2 , LDDTF3 , LDDV1L , LDDV1V , LDDV2L , LDDSQN , LDDCMP , LDLLCY , LDALCY , LDPMCY , LDDFPL , LDUSP1 , LDUSP2 , LDTODT , LDDNAR 
, LDDTD1 
, LDDTD2 , LDPRPC , LDRTML , LDMANU , LDMASE , LDRKRS , LDSDSQ , LDCVSQ , LDVERS , LDUSC1 , LDUSC2 , LDUSC3 , LDUST1 , LDUST2 , LDUST3 , LDDV2V , LDDV3L , LDDV3V , LDGPRE , TMSTMP)
	VALUES
		(LDCNIS , LDLYLT 
, LDATLT , LDDPRM , LDFMDT , LDFNIS , LDUSP3 , LDUSD3 
, LDUSA1 , LDUSA2 , LDUSA3 , LDRECD , LDCROL , LDDTF1 , LDDTF2 , LDDTF3 , LDDV1L , LDDV1V , LDDV2L , LDDSQN , LDDCMP , LDLLCY , LDALCY , LDPMCY , LDDFPL , LDUSP1 , LDUSP2 , LDTODT , LDDNAR 
, LDDTD1 
, LDDTD2 , LDPRPC , LDRTML , LDMANU , LDMASE , LDRKRS , LDSDSQ , LDCVSQ , LDVERS , LDUSC1 , LDUSC2 , LDUSC3 , LDUST1 , LDUST2 , LDUST3 , LDDV2V , LDDV3L , LDDV3V , LDGPRE , S.TMSTMP) ;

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
