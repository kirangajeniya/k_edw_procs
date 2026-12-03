-- Database: AW_SRC
-- Schema: genius
-- Procedure: load_ZUSKDF00_Section

CREATE PROC genius.load_ZUSKDF00_Section

/*
-- Author: 			N Reilly
-- Date:			Sep 25 2011 
-- Description: 	Loads AW_SRC.genius.ZUSKDF00_Section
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
SET @v_process_name = 'load_ZUSKDF00_Section'
SET @v_source_name = 'AW_STG.genius.ZUSKDF00_Section'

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

MERGE AW_SRC.genius.ZUSKDF00_Section AS T
	USING
	( SELECT DISTINCT s1.SKSENG , s1.SKSKDS , s1.SKSKDE , s1.SKSARI , s1.SKSERG , s1.SKGSGN , s1.SKMANU , s1.SKMASE , s1.SKRKRS , s1.SKMALC , s1.SKSEF1 , s1.SKSEF2 , s1.SKSKMS , s1.SKGPMT , s1.SKSKYS , s1.SKSKYP , s1.SKSXCD , s1.SKDGSQ , s1.SKFICD , s1.SKACCR , s1.SKSKTL 
, s1.SKSKLF , s1.SKSEF3 , s1.SKSEF4 , s1.SKRBCD , s1.SKSEPD 
, s1.SKSEPQ , s1.SKRECD , CASE WHEN s1.CMTLVL IN ( 'I', 'U' ) THEN 'M' ELSE 'D' END AS CMTLVL  , s1.TMSTMP
		FROM AW_STG.genius.ZUSKDF00_Section s1 INNER JOIN (SELECT SKMANU , SKMASE , SKRKRS ,MAX(TMSTMP) as TMSTMP FROM AW_STG.genius.ZUSKDF00_Section group by SKMANU , SKMASE , SKRKRS  ) as s2 on s1.SKMANU = s2.SKMANU AND s1.SKMASE = s2.SKMASE AND s1.SKRKRS = s2.SKRKRS AND s1.tmstmp = s2.TMSTMP ) AS S 
ON (T.SKMANU = S.SKMANU AND T.SKMASE = S.SKMASE AND T.SKRKRS = S.SKRKRS)
WHEN MATCHED
THEN UPDATE
	SET 
T.SKSENG = S.SKSENG , T.SKSKDS = S.SKSKDS , T.SKSKDE = S.SKSKDE , T.SKSARI = S.SKSARI , T.SKSERG = S.SKSERG , T.SKGSGN = S.SKGSGN , T.SKMANU = S.SKMANU , T.SKMASE = S.SKMASE , T.SKRKRS = S.SKRKRS , T.SKMALC = S.SKMALC , T.SKSEF1 = S.SKSEF1 , T.SKSEF2 = S.SKSEF2 , T.SKSKMS = S.SKSKMS , T.SKGPMT = S.SKGPMT , T.SKSKYS = S.SKSKYS , T.SKSKYP = S.SKSKYP , T.SKSXCD = S.SKSXCD , T.SKDGSQ = S.SKDGSQ , T.SKFICD = S.SKFICD , T.SKACCR = S.SKACCR , T.SKSKTL = S.SKSKTL 
, T.SKSKLF = S.SKSKLF , T.SKSEF3 = S.SKSEF3 , T.SKSEF4 = S.SKSEF4 , T.SKRBCD = S.SKRBCD , T.SKSEPD = S.SKSEPD 
, T.SKSEPQ = S.SKSEPQ , T.SKRECD = S.SKRECD , T.modified_datetime = S.TMSTMP,
T.deleted_from_source = CASE WHEN s.cmtlvl = 'D' THEN 1 ELSE T.deleted_from_source END
WHEN NOT MATCHED BY TARGET 
THEN 
	INSERT 
		(SKSENG , SKSKDS , SKSKDE , SKSARI , SKSERG , SKGSGN , SKMANU , SKMASE , SKRKRS , SKMALC , SKSEF1 , SKSEF2 , SKSKMS , SKGPMT , SKSKYS , SKSKYP , SKSXCD , SKDGSQ , SKFICD , SKACCR , SKSKTL 
, SKSKLF , SKSEF3 , SKSEF4 , SKRBCD , SKSEPD 
, SKSEPQ , SKRECD , TMSTMP)
	VALUES
		(SKSENG , SKSKDS , SKSKDE , SKSARI , SKSERG , SKGSGN , SKMANU , SKMASE , SKRKRS , SKMALC , SKSEF1 , SKSEF2 , SKSKMS , SKGPMT , SKSKYS , SKSKYP , SKSXCD , SKDGSQ , SKFICD , SKACCR , SKSKTL 
, SKSKLF , SKSEF3 , SKSEF4 , SKRBCD , SKSEPD 
, SKSEPQ , SKRECD , S.TMSTMP) ;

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
