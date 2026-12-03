-- Database: AW_SRC
-- Schema: genius
-- Procedure: load_ZUSFDF00_SectionDetail

CREATE PROC genius.load_ZUSFDF00_SectionDetail

/*
-- Author: 			N Reilly
-- Date:			Sep 25 2011 
-- Description: 	Loads AW_SRC.genius.ZUSFDF00_SectionDetail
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
SET @v_process_name = 'load_ZUSFDF00_SectionDetail'
SET @v_source_name = 'AW_STG.genius.ZUSFDF00_SectionDetail'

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

MERGE AW_SRC.genius.ZUSFDF00_SectionDetail AS T
	USING
	( SELECT DISTINCT s1.SFSFDS 
, s1.SFSFDE , s1.SFSFNG , s1.SFSFRT , s1.SFMANU , s1.SFMASE , s1.SFRKRS , s1.SFSDSQ , s1.SFSFF1 , s1.SFSFF2 , s1.SFSFL4 
, s1.SFSFV4 , s1.SFSFL5 , s1.SFSFV5 , s1.SFSFL6 , s1.SFSFV6 , s1.SFSFL1 , s1.SFSFV1 , s1.SFSFL2 , s1.SFSFV2 , s1.SFSFL3 , s1.SFSFV3 , s1.SFT2CD , s1.SFA1CD , s1.SFA2CD 
, s1.SFA3CD , s1.SFSFAF , s1.SFSFAR , s1.SFC2CD , s1.SFC3CD , s1.SFC4CD , s1.SFG1CD , s1.SFG2CD , s1.SFT1CD , s1.SFKPSQ , s1.SFSFMT , s1.SFSFIT , s1.SFDGSQ , s1.SFRGCD 
, s1.SFC1CD , s1.SFSFF3 , s1.SFSFF4 , s1.SFSFEN , s1.SFSFMS , s1.SFSFTL , s1.SFPRCO , CASE WHEN s1.CMTLVL IN ( 'I', 'U' ) THEN 'M' ELSE 'D' END AS CMTLVL  , s1.TMSTMP
		FROM AW_STG.genius.ZUSFDF00_SectionDetail s1 INNER JOIN (SELECT SFMANU , SFMASE , SFRKRS , SFSDSQ ,MAX(TMSTMP) as TMSTMP FROM AW_STG.genius.ZUSFDF00_SectionDetail group by SFMANU , SFMASE , SFRKRS , SFSDSQ  ) as s2 on s1.SFMANU = s2.SFMANU AND s1.SFMASE = s2.SFMASE AND s1.SFRKRS = s2.SFRKRS AND s1.SFSDSQ = s2.SFSDSQ AND s1.tmstmp = s2.TMSTMP ) AS S 
ON (T.SFMANU = S.SFMANU AND T.SFMASE = S.SFMASE AND T.SFRKRS = S.SFRKRS AND T.SFSDSQ = S.SFSDSQ)
WHEN MATCHED
THEN UPDATE
	SET 
T.SFSFDS = S.SFSFDS 
, T.SFSFDE = S.SFSFDE , T.SFSFNG = S.SFSFNG , T.SFSFRT = S.SFSFRT , T.SFMANU = S.SFMANU , T.SFMASE = S.SFMASE , T.SFRKRS = S.SFRKRS , T.SFSDSQ = S.SFSDSQ , T.SFSFF1 = S.SFSFF1 , T.SFSFF2 = S.SFSFF2 , T.SFSFL4 = S.SFSFL4 
, T.SFSFV4 = S.SFSFV4 , T.SFSFL5 = S.SFSFL5 , T.SFSFV5 = S.SFSFV5 , T.SFSFL6 = S.SFSFL6 , T.SFSFV6 = S.SFSFV6 , T.SFSFL1 = S.SFSFL1 , T.SFSFV1 = S.SFSFV1 , T.SFSFL2 = S.SFSFL2 , T.SFSFV2 = S.SFSFV2 , T.SFSFL3 = S.SFSFL3 , T.SFSFV3 = S.SFSFV3 , T.SFT2CD = S.SFT2CD , T.SFA1CD = S.SFA1CD , T.SFA2CD = S.SFA2CD 
, T.SFA3CD = S.SFA3CD , T.SFSFAF = S.SFSFAF , T.SFSFAR = S.SFSFAR , T.SFC2CD = S.SFC2CD , T.SFC3CD = S.SFC3CD , T.SFC4CD = S.SFC4CD , T.SFG1CD = S.SFG1CD , T.SFG2CD = S.SFG2CD , T.SFT1CD = S.SFT1CD , T.SFKPSQ = S.SFKPSQ , T.SFSFMT = S.SFSFMT , T.SFSFIT = S.SFSFIT , T.SFDGSQ = S.SFDGSQ , T.SFRGCD = S.SFRGCD 
, T.SFC1CD = S.SFC1CD , T.SFSFF3 = S.SFSFF3 , T.SFSFF4 = S.SFSFF4 , T.SFSFEN = S.SFSFEN , T.SFSFMS = S.SFSFMS , T.SFSFTL = S.SFSFTL , T.SFPRCO = S.SFPRCO , T.modified_datetime = S.TMSTMP,
T.deleted_from_source = CASE WHEN s.cmtlvl = 'D' THEN 1 ELSE T.deleted_from_source END
WHEN NOT MATCHED BY TARGET 
THEN 
	INSERT 
		(SFSFDS 
, SFSFDE , SFSFNG , SFSFRT , SFMANU , SFMASE , SFRKRS , SFSDSQ , SFSFF1 , SFSFF2 , SFSFL4 
, SFSFV4 , SFSFL5 , SFSFV5 , SFSFL6 , SFSFV6 , SFSFL1 , SFSFV1 , SFSFL2 , SFSFV2 , SFSFL3 , SFSFV3 , SFT2CD , SFA1CD , SFA2CD 
, SFA3CD , SFSFAF , SFSFAR , SFC2CD , SFC3CD , SFC4CD , SFG1CD , SFG2CD , SFT1CD , SFKPSQ , SFSFMT , SFSFIT , SFDGSQ , SFRGCD 
, SFC1CD , SFSFF3 , SFSFF4 , SFSFEN , SFSFMS , SFSFTL , SFPRCO , TMSTMP)
	VALUES
		(SFSFDS 
, SFSFDE , SFSFNG , SFSFRT , SFMANU , SFMASE , SFRKRS , SFSDSQ , SFSFF1 , SFSFF2 , SFSFL4 
, SFSFV4 , SFSFL5 , SFSFV5 , SFSFL6 , SFSFV6 , SFSFL1 , SFSFV1 , SFSFL2 , SFSFV2 , SFSFL3 , SFSFV3 , SFT2CD , SFA1CD , SFA2CD 
, SFA3CD , SFSFAF , SFSFAR , SFC2CD , SFC3CD , SFC4CD , SFG1CD , SFG2CD , SFT1CD , SFKPSQ , SFSFMT , SFSFIT , SFDGSQ , SFRGCD 
, SFC1CD , SFSFF3 , SFSFF4 , SFSFEN , SFSFMS , SFSFTL , SFPRCO , S.TMSTMP) ;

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
