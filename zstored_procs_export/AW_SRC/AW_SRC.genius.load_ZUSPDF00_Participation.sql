-- Database: AW_SRC
-- Schema: genius
-- Procedure: load_ZUSPDF00_Participation

CREATE PROC genius.load_ZUSPDF00_Participation

/*
-- Author: 			N Reilly
-- Date:			Sep 25 2011 
-- Description: 	Loads AW_SRC.genius.ZUSPDF00_Participation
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
SET @v_process_name = 'load_ZUSPDF00_Participation'
SET @v_source_name = 'AW_STG.genius.ZUSPDF00_Participation'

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

MERGE AW_SRC.genius.ZUSPDF00_Participation AS T
	USING
	( SELECT DISTINCT s1.SPSPSP , s1.SPPCOP , s1.SPCOCD , s1.SPLECD , s1.SPSAUS , s1.SPSATS 
, s1.SPSPDS , s1.SPGPMT , s1.SPGPSQ , s1.SPSPF1 , s1.SPSPF2 , s1.SPSPF3 , s1.SPMASE 
, s1.SPDGSQ , s1.SPSPMS , s1.SPACID , s1.SPSBCD , s1.SPSPAF , s1.SPAUCD , s1.SPSPUW , s1.SPSPSN , s1.SPNDCD , s1.SPSPSG , s1.SPMANU , s1.SPSPSQ , s1.SPSPMT , s1.SPSPPN , s1.SPSPAN , s1.SPSPF4 , s1.SPRKRS , s1.SPSPRP , s1.SPSPNR , s1.SPSASF , s1.SPSPLP , s1.SPGSGN , s1.SPSPWL , s1.SPSPWA 
, s1.SPSPSL , s1.SPSPES , CASE WHEN s1.CMTLVL IN ( 'I', 'U' ) THEN 'M' ELSE 'D' END AS CMTLVL  , s1.TMSTMP
		FROM AW_STG.genius.ZUSPDF00_Participation s1 INNER JOIN (SELECT SPGPSQ , SPSPSQ , SPGSGN ,MAX(TMSTMP) as TMSTMP FROM AW_STG.genius.ZUSPDF00_Participation group by SPGPSQ , SPSPSQ , SPGSGN  ) as s2 on s1.SPGPSQ = s2.SPGPSQ AND s1.SPSPSQ = s2.SPSPSQ AND s1.SPGSGN = s2.SPGSGN AND s1.tmstmp = s2.TMSTMP ) AS S 
ON (T.SPGPSQ = S.SPGPSQ AND T.SPSPSQ = S.SPSPSQ AND T.SPGSGN = S.SPGSGN)
WHEN MATCHED
THEN UPDATE
	SET 
T.SPSPSP = S.SPSPSP , T.SPPCOP = S.SPPCOP , T.SPCOCD = S.SPCOCD , T.SPLECD = S.SPLECD , T.SPSAUS = S.SPSAUS , T.SPSATS = S.SPSATS 
, T.SPSPDS = S.SPSPDS , T.SPGPMT = S.SPGPMT , T.SPGPSQ = S.SPGPSQ , T.SPSPF1 = S.SPSPF1 , T.SPSPF2 = S.SPSPF2 , T.SPSPF3 = S.SPSPF3 , T.SPMASE = S.SPMASE 
, T.SPDGSQ = S.SPDGSQ , T.SPSPMS = S.SPSPMS , T.SPACID = S.SPACID , T.SPSBCD = S.SPSBCD , T.SPSPAF = S.SPSPAF , T.SPAUCD = S.SPAUCD , T.SPSPUW = S.SPSPUW , T.SPSPSN = S.SPSPSN , T.SPNDCD = S.SPNDCD , T.SPSPSG = S.SPSPSG , T.SPMANU = S.SPMANU , T.SPSPSQ = S.SPSPSQ , T.SPSPMT = S.SPSPMT , T.SPSPPN = S.SPSPPN , T.SPSPAN = S.SPSPAN , T.SPSPF4 = S.SPSPF4 , T.SPRKRS = S.SPRKRS , T.SPSPRP = S.SPSPRP , T.SPSPNR = S.SPSPNR , T.SPSASF = S.SPSASF , T.SPSPLP = S.SPSPLP , T.SPGSGN = S.SPGSGN , T.SPSPWL = S.SPSPWL , T.SPSPWA = S.SPSPWA 
, T.SPSPSL = S.SPSPSL , T.SPSPES = S.SPSPES , T.modified_datetime = S.TMSTMP,
T.deleted_from_source = CASE WHEN s.cmtlvl = 'D' THEN 1 ELSE T.deleted_from_source END
WHEN NOT MATCHED BY TARGET 
THEN 
	INSERT 
		(SPSPSP , SPPCOP , SPCOCD , SPLECD , SPSAUS , SPSATS 
, SPSPDS , SPGPMT , SPGPSQ , SPSPF1 , SPSPF2 , SPSPF3 , SPMASE 
, SPDGSQ , SPSPMS , SPACID , SPSBCD , SPSPAF , SPAUCD , SPSPUW , SPSPSN , SPNDCD , SPSPSG , SPMANU , SPSPSQ , SPSPMT , SPSPPN , SPSPAN , SPSPF4 , SPRKRS , SPSPRP , SPSPNR , SPSASF , SPSPLP , SPGSGN , SPSPWL , SPSPWA 
, SPSPSL , SPSPES , TMSTMP)
	VALUES
		(SPSPSP , SPPCOP , SPCOCD , SPLECD , SPSAUS , SPSATS 
, SPSPDS , SPGPMT , SPGPSQ , SPSPF1 , SPSPF2 , SPSPF3 , SPMASE 
, SPDGSQ , SPSPMS , SPACID , SPSBCD , SPSPAF , SPAUCD , SPSPUW , SPSPSN , SPNDCD , SPSPSG , SPMANU , SPSPSQ , SPSPMT , SPSPPN , SPSPAN , SPSPF4 , SPRKRS , SPSPRP , SPSPNR , SPSASF , SPSPLP , SPGSGN , SPSPWL , SPSPWA 
, SPSPSL , SPSPES , S.TMSTMP) ;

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
