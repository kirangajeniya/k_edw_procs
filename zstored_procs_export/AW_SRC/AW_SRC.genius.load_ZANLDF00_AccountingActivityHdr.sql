-- Database: AW_SRC
-- Schema: genius
-- Procedure: load_ZANLDF00_AccountingActivityHdr

CREATE PROC genius.load_ZANLDF00_AccountingActivityHdr

/*
-- Author: 			N Reilly
-- Date:			Sep 25 2011 
-- Description: 	Loads AW_SRC.genius.ZANLDF00_AccountingActivityHdr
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
SET @v_process_name = 'load_ZANLDF00_AccountingActivityHdr'
SET @v_source_name = 'AW_STG.genius.ZANLDF00_AccountingActivityHdr'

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

MERGE AW_SRC.genius.ZANLDF00_AccountingActivityHdr AS T
	USING
	( SELECT DISTINCT s1.NLT0ST , s1.NLT1ST 
, s1.NLT2ST , s1.NLT3ST , s1.NLTDTX , s1.NLMLCD , s1.NLTZST , s1.NLMVNB , s1.NLMONB , s1.NLFGTD 
, s1.NLA0VA , s1.NLMWNB , s1.NLA1VA , s1.NLABTM , s1.NLNRGU , s1.NLA4VA , s1.NLA5VA , s1.NLA2VA , s1.NLA3VA , s1.NLAEDT 
, s1.NLADDT , s1.NLETIM , s1.NLAFDT , s1.NLTXST , s1.NLTYST , s1.NLCNCD , s1.NLMABN , s1.NLB541 , s1.NLB300 , s1.NLTHTX , s1.NLT4ST , s1.NLT5ST , s1.NLT6ST , s1.NLTETX , s1.NLTFTX , s1.NLTGTX 
, s1.NLB068 , s1.NLMCVN , s1.NLSQTX , s1.NLPCCD , s1.NLUZST , CASE WHEN s1.CMTLVL IN ( 'I', 'U' ) THEN 'M' ELSE 'D' END AS CMTLVL  , s1.TMSTMP
		FROM AW_STG.genius.ZANLDF00_AccountingActivityHdr s1 INNER JOIN (SELECT NLMVNB ,MAX(TMSTMP) as TMSTMP FROM AW_STG.genius.ZANLDF00_AccountingActivityHdr group by NLMVNB  ) as s2 on s1.NLMVNB = s2.NLMVNB AND s1.tmstmp = s2.TMSTMP ) AS S 
ON (T.NLMVNB = S.NLMVNB)
WHEN MATCHED
THEN UPDATE
	SET 
T.NLT0ST = S.NLT0ST , T.NLT1ST = S.NLT1ST 
, T.NLT2ST = S.NLT2ST , T.NLT3ST = S.NLT3ST , T.NLTDTX = S.NLTDTX , T.NLMLCD = S.NLMLCD , T.NLTZST = S.NLTZST , T.NLMVNB = S.NLMVNB , T.NLMONB = S.NLMONB , T.NLFGTD = S.NLFGTD 
, T.NLA0VA = S.NLA0VA , T.NLMWNB = S.NLMWNB , T.NLA1VA = S.NLA1VA , T.NLABTM = S.NLABTM , T.NLNRGU = S.NLNRGU , T.NLA4VA = S.NLA4VA , T.NLA5VA = S.NLA5VA , T.NLA2VA = S.NLA2VA , T.NLA3VA = S.NLA3VA , T.NLAEDT = S.NLAEDT 
, T.NLADDT = S.NLADDT , T.NLETIM = S.NLETIM , T.NLAFDT = S.NLAFDT , T.NLTXST = S.NLTXST , T.NLTYST = S.NLTYST , T.NLCNCD = S.NLCNCD , T.NLMABN = S.NLMABN , T.NLB541 = S.NLB541 , T.NLB300 = S.NLB300 , T.NLTHTX = S.NLTHTX , T.NLT4ST = S.NLT4ST , T.NLT5ST = S.NLT5ST , T.NLT6ST = S.NLT6ST , T.NLTETX = S.NLTETX , T.NLTFTX = S.NLTFTX , T.NLTGTX = S.NLTGTX 
, T.NLB068 = S.NLB068 , T.NLMCVN = S.NLMCVN , T.NLSQTX = S.NLSQTX , T.NLPCCD = S.NLPCCD , T.NLUZST = S.NLUZST , T.modified_datetime = S.TMSTMP,
T.deleted_from_source = CASE WHEN s.cmtlvl = 'D' THEN 1 ELSE T.deleted_from_source END
WHEN NOT MATCHED BY TARGET 
THEN 
	INSERT 
		(NLT0ST , NLT1ST 
, NLT2ST , NLT3ST , NLTDTX , NLMLCD , NLTZST , NLMVNB , NLMONB , NLFGTD 
, NLA0VA , NLMWNB , NLA1VA , NLABTM , NLNRGU , NLA4VA , NLA5VA , NLA2VA , NLA3VA , NLAEDT 
, NLADDT , NLETIM , NLAFDT , NLTXST , NLTYST , NLCNCD , NLMABN , NLB541 , NLB300 , NLTHTX , NLT4ST , NLT5ST , NLT6ST , NLTETX , NLTFTX , NLTGTX 
, NLB068 , NLMCVN , NLSQTX , NLPCCD , NLUZST , TMSTMP)
	VALUES
		(NLT0ST , NLT1ST 
, NLT2ST , NLT3ST , NLTDTX , NLMLCD , NLTZST , NLMVNB , NLMONB , NLFGTD 
, NLA0VA , NLMWNB , NLA1VA , NLABTM , NLNRGU , NLA4VA , NLA5VA , NLA2VA , NLA3VA , NLAEDT 
, NLADDT , NLETIM , NLAFDT , NLTXST , NLTYST , NLCNCD , NLMABN , NLB541 , NLB300 , NLTHTX , NLT4ST , NLT5ST , NLT6ST , NLTETX , NLTFTX , NLTGTX 
, NLB068 , NLMCVN , NLSQTX , NLPCCD , NLUZST , S.TMSTMP) ;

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
