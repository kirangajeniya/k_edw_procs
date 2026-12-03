-- Database: AW_SRC
-- Schema: genius
-- Procedure: load_ZUDDDF00_Deduction

CREATE PROC genius.load_ZUDDDF00_Deduction

/*
-- Author: 			N Reilly
-- Date:			Sep 25 2011 
-- Description: 	Loads AW_SRC.genius.ZUDDDF00_Deduction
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
SET @v_process_name = 'load_ZUDDDF00_Deduction'
SET @v_source_name = 'AW_STG.genius.ZUDDDF00_Deduction'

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

MERGE AW_SRC.genius.ZUDDDF00_Deduction AS T
	USING
	( SELECT DISTINCT s1.DDDDSQ , s1.DDDENG , s1.DDCLSQ , s1.DDDDPC 
, s1.DDDDAS , s1.DDDDMX , s1.DDDDND , s1.DDDDM$ , s1.DDDDN$ , s1.DDMANU , s1.DDMASE , s1.DDDGSQ , s1.DDDGVS , s1.DDDDCD , s1.DDDECU , s1.DDDDF3 , s1.DDDDF4 , s1.DDDDNT , s1.DDKUF1 , s1.DDGRFG , s1.DDDDEP , s1.DDDDF1 
, s1.DDDDF2 , CASE WHEN s1.CMTLVL IN ( 'I', 'U' ) THEN 'M' ELSE 'D' END AS CMTLVL  , s1.TMSTMP
		FROM AW_STG.genius.ZUDDDF00_Deduction s1 INNER JOIN (SELECT DDDDSQ , DDMANU , DDMASE , DDDGSQ , DDDGVS ,MAX(TMSTMP) as TMSTMP FROM AW_STG.genius.ZUDDDF00_Deduction group by DDDDSQ , DDMANU , DDMASE , DDDGSQ , DDDGVS  ) as s2 on s1.DDDDSQ = s2.DDDDSQ AND s1.DDMANU = s2.DDMANU AND s1.DDMASE = s2.DDMASE AND s1.DDDGSQ = s2.DDDGSQ AND s1.DDDGVS = s2.DDDGVS AND s1.tmstmp = s2.TMSTMP ) AS S 
ON (T.DDDDSQ = S.DDDDSQ AND T.DDMANU = S.DDMANU AND T.DDMASE = S.DDMASE AND T.DDDGSQ = S.DDDGSQ AND T.DDDGVS = S.DDDGVS)
WHEN MATCHED
THEN UPDATE
	SET 
T.DDDDSQ = S.DDDDSQ , T.DDDENG = S.DDDENG , T.DDCLSQ = S.DDCLSQ , T.DDDDPC = S.DDDDPC 
, T.DDDDAS = S.DDDDAS , T.DDDDMX = S.DDDDMX , T.DDDDND = S.DDDDND , T.DDDDM$ = S.DDDDM$ , T.DDDDN$ = S.DDDDN$ , T.DDMANU = S.DDMANU , T.DDMASE = S.DDMASE , T.DDDGSQ = S.DDDGSQ , T.DDDGVS = S.DDDGVS , T.DDDDCD = S.DDDDCD , T.DDDECU = S.DDDECU , T.DDDDF3 = S.DDDDF3 , T.DDDDF4 = S.DDDDF4 , T.DDDDNT = S.DDDDNT , T.DDKUF1 = S.DDKUF1 , T.DDGRFG = S.DDGRFG , T.DDDDEP = S.DDDDEP , T.DDDDF1 = S.DDDDF1 
, T.DDDDF2 = S.DDDDF2 , T.modified_datetime = S.TMSTMP,
T.deleted_from_source = CASE WHEN s.cmtlvl = 'D' THEN 1 ELSE T.deleted_from_source END
WHEN NOT MATCHED BY TARGET 
THEN 
	INSERT 
		(DDDDSQ , DDDENG , DDCLSQ , DDDDPC 
, DDDDAS , DDDDMX , DDDDND , DDDDM$ , DDDDN$ , DDMANU , DDMASE , DDDGSQ , DDDGVS , DDDDCD , DDDECU , DDDDF3 , DDDDF4 , DDDDNT , DDKUF1 , DDGRFG , DDDDEP , DDDDF1 
, DDDDF2 , TMSTMP)
	VALUES
		(DDDDSQ , DDDENG , DDCLSQ , DDDDPC 
, DDDDAS , DDDDMX , DDDDND , DDDDM$ , DDDDN$ , DDMANU , DDMASE , DDDGSQ , DDDGVS , DDDDCD , DDDECU , DDDDF3 , DDDDF4 , DDDDNT , DDKUF1 , DDGRFG , DDDDEP , DDDDF1 
, DDDDF2 , S.TMSTMP) ;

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
