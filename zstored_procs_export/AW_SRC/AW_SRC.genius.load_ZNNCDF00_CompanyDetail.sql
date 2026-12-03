-- Database: AW_SRC
-- Schema: genius
-- Procedure: load_ZNNCDF00_CompanyDetail

CREATE PROC genius.load_ZNNCDF00_CompanyDetail

/*
-- Author: 			N Reilly
-- Date:			Sep 25 2011 
-- Description: 	Loads AW_SRC.genius.ZNNCDF00_CompanyDetail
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
SET @v_process_name = 'load_ZNNCDF00_CompanyDetail'
SET @v_source_name = 'AW_STG.genius.ZNNCDF00_CompanyDetail'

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

MERGE AW_SRC.genius.ZNNCDF00_CompanyDetail AS T
	USING
	( SELECT DISTINCT s1.NCEDSQ , s1.NCX03 , s1.NCSTDT 
, s1.NCENDT , s1.NCAC01 , s1.NCAC02 , s1.NCAC03 
, s1.NCAC04 , s1.NCNACD , s1.NCNQSQ , s1.NCCSCD , s1.NCLHNM , s1.NCLHN2 , s1.NCADNM , s1.NCROCD , s1.NCAC05 , s1.NCAC06 , s1.NCRAAZ , s1.NCEDSS , s1.NCNQF1 , s1.NCNQF2 , s1.NCNQF3 , s1.NCNQF4 , CASE WHEN s1.CMTLVL IN ( 'I', 'U' ) THEN 'M' ELSE 'D' END AS CMTLVL  , s1.TMSTMP
		FROM AW_STG.genius.ZNNCDF00_CompanyDetail s1 INNER JOIN (SELECT NCEDSQ , NCNACD , NCNQSQ ,MAX(TMSTMP) as TMSTMP FROM AW_STG.genius.ZNNCDF00_CompanyDetail group by NCEDSQ , NCNACD , NCNQSQ  ) as s2 on s1.NCEDSQ = s2.NCEDSQ AND s1.NCNACD = s2.NCNACD AND s1.NCNQSQ = s2.NCNQSQ AND s1.tmstmp = s2.TMSTMP ) AS S 
ON (T.NCEDSQ = S.NCEDSQ AND T.NCNACD = S.NCNACD AND T.NCNQSQ = S.NCNQSQ)
WHEN MATCHED
THEN UPDATE
	SET 
T.NCEDSQ = S.NCEDSQ , T.NCX03 = S.NCX03 , T.NCSTDT = S.NCSTDT 
, T.NCENDT = S.NCENDT , T.NCAC01 = S.NCAC01 , T.NCAC02 = S.NCAC02 , T.NCAC03 = S.NCAC03 
, T.NCAC04 = S.NCAC04 , T.NCNACD = S.NCNACD , T.NCNQSQ = S.NCNQSQ , T.NCCSCD = S.NCCSCD , T.NCLHNM = S.NCLHNM , T.NCLHN2 = S.NCLHN2 , T.NCADNM = S.NCADNM , T.NCROCD = S.NCROCD , T.NCAC05 = S.NCAC05 , T.NCAC06 = S.NCAC06 , T.NCRAAZ = S.NCRAAZ , T.NCEDSS = S.NCEDSS , T.NCNQF1 = S.NCNQF1 , T.NCNQF2 = S.NCNQF2 , T.NCNQF3 = S.NCNQF3 , T.NCNQF4 = S.NCNQF4 , T.modified_datetime = S.TMSTMP,
T.deleted_from_source = CASE WHEN s.cmtlvl = 'D' THEN 1 ELSE T.deleted_from_source END
WHEN NOT MATCHED BY TARGET 
THEN 
	INSERT 
		(NCEDSQ , NCX03 , NCSTDT 
, NCENDT , NCAC01 , NCAC02 , NCAC03 
, NCAC04 , NCNACD , NCNQSQ , NCCSCD , NCLHNM , NCLHN2 , NCADNM , NCROCD , NCAC05 , NCAC06 , NCRAAZ , NCEDSS , NCNQF1 , NCNQF2 , NCNQF3 , NCNQF4 , TMSTMP)
	VALUES
		(NCEDSQ , NCX03 , NCSTDT 
, NCENDT , NCAC01 , NCAC02 , NCAC03 
, NCAC04 , NCNACD , NCNQSQ , NCCSCD , NCLHNM , NCLHN2 , NCADNM , NCROCD , NCAC05 , NCAC06 , NCRAAZ , NCEDSS , NCNQF1 , NCNQF2 , NCNQF3 , NCNQF4 , S.TMSTMP) ;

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
