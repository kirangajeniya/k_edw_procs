-- Database: AW_SRC
-- Schema: genius
-- Procedure: load_ZUGPDF00_ParticipationGroupVers

CREATE PROC genius.load_ZUGPDF00_ParticipationGroupVers

/*
-- Author: 			N Reilly
-- Date:			Sep 25 2011 
-- Description: 	Loads AW_SRC.genius.ZUGPDF00_ParticipationGroupVers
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
SET @v_process_name = 'load_ZUGPDF00_ParticipationGroupVers'
SET @v_source_name = 'AW_STG.genius.ZUGPDF00_ParticipationGroupVers'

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

MERGE AW_SRC.genius.ZUGPDF00_ParticipationGroupVers AS T
	USING
	( SELECT DISTINCT s1.GPA680 , s1.GPA681 , s1.GPA682 , s1.GPA683 
, s1.GPA684 , s1.GPA685 , s1.GPA676 , s1.GPA677 , s1.GPA668 , s1.GPA671 , s1.GPA678 , s1.GPA679 , s1.GPGSGN , s1.GPGPSD , s1.GPGPED , s1.GPPCRD 
, s1.GPGPMT , s1.GPGPSQ , s1.GPGPMS , s1.GPMANU , s1.GPMASE , s1.GPGPEN , s1.GPA686 , s1.GPA687 , s1.GPA688 , CASE WHEN s1.CMTLVL IN ( 'I', 'U' ) THEN 'M' ELSE 'D' END AS CMTLVL  , s1.TMSTMP
		FROM AW_STG.genius.ZUGPDF00_ParticipationGroupVers s1 INNER JOIN (SELECT GPGSGN , GPGPSQ ,MAX(TMSTMP) as TMSTMP FROM AW_STG.genius.ZUGPDF00_ParticipationGroupVers group by GPGSGN , GPGPSQ  ) as s2 on s1.GPGSGN = s2.GPGSGN AND s1.GPGPSQ = s2.GPGPSQ AND s1.tmstmp = s2.TMSTMP ) AS S 
ON (T.GPGSGN = S.GPGSGN AND T.GPGPSQ = S.GPGPSQ)
WHEN MATCHED
THEN UPDATE
	SET 
T.GPA680 = S.GPA680 , T.GPA681 = S.GPA681 , T.GPA682 = S.GPA682 , T.GPA683 = S.GPA683 
, T.GPA684 = S.GPA684 , T.GPA685 = S.GPA685 , T.GPA676 = S.GPA676 , T.GPA677 = S.GPA677 , T.GPA668 = S.GPA668 , T.GPA671 = S.GPA671 , T.GPA678 = S.GPA678 , T.GPA679 = S.GPA679 , T.GPGSGN = S.GPGSGN , T.GPGPSD = S.GPGPSD , T.GPGPED = S.GPGPED , T.GPPCRD = S.GPPCRD 
, T.GPGPMT = S.GPGPMT , T.GPGPSQ = S.GPGPSQ , T.GPGPMS = S.GPGPMS , T.GPMANU = S.GPMANU , T.GPMASE = S.GPMASE , T.GPGPEN = S.GPGPEN , T.GPA686 = S.GPA686 , T.GPA687 = S.GPA687 , T.GPA688 = S.GPA688 , T.modified_datetime = S.TMSTMP,
T.deleted_from_source = CASE WHEN s.cmtlvl = 'D' THEN 1 ELSE T.deleted_from_source END
WHEN NOT MATCHED BY TARGET 
THEN 
	INSERT 
		(GPA680 , GPA681 , GPA682 , GPA683 
, GPA684 , GPA685 , GPA676 , GPA677 , GPA668 , GPA671 , GPA678 , GPA679 , GPGSGN , GPGPSD , GPGPED , GPPCRD 
, GPGPMT , GPGPSQ , GPGPMS , GPMANU , GPMASE , GPGPEN , GPA686 , GPA687 , GPA688 , TMSTMP)
	VALUES
		(GPA680 , GPA681 , GPA682 , GPA683 
, GPA684 , GPA685 , GPA676 , GPA677 , GPA668 , GPA671 , GPA678 , GPA679 , GPGSGN , GPGPSD , GPGPED , GPPCRD 
, GPGPMT , GPGPSQ , GPGPMS , GPMANU , GPMASE , GPGPEN , GPA686 , GPA687 , GPA688 , S.TMSTMP) ;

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
