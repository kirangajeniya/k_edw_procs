-- Database: AW_SRC
-- Schema: genius
-- Procedure: load_ZUCEDF00_CoverageEndorsement

CREATE PROC genius.load_ZUCEDF00_CoverageEndorsement

/*
-- Author: 			N Reilly
-- Date:			Sep 25 2011 
-- Description: 	Loads AW_SRC.genius.ZUCEDF00_CoverageEndorsement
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
SET @v_process_name = 'load_ZUCEDF00_CoverageEndorsement'
SET @v_source_name = 'AW_STG.genius.ZUCEDF00_CoverageEndorsement'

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

MERGE AW_SRC.genius.ZUCEDF00_CoverageEndorsement AS T
	USING
	( SELECT DISTINCT s1.CECVN2 , s1.CEMAPD , s1.CECVPR 
, s1.CECVA1 , s1.CEEAEA , s1.CECVAP , s1.CEPBAM , s1.CECVN1 , s1.CEMANU , s1.CEMASE , s1.CERKRS , s1.CESDSQ , s1.CECVSQ , s1.CEEDNO , s1.CECV2L , s1.CECV2F , s1.CECV3L , s1.CECV3F , s1.CECVT2 , s1.CECVUG , s1.CECVMJ 
, s1.CEITGQ , s1.CEASCD , s1.CEUNDT , s1.CERTCD , s1.CECOMS , s1.CEPRCO , s1.CECVPF , s1.CECV1L , s1.CECV1F , s1.CEOGCU , s1.CED1OC , s1.CED2OC , s1.CECVAC , s1.CED2QL , s1.CECVT1 , s1.CEDGSQ , s1.CEKPSQ , s1.CERECD , s1.CESXCD 
, s1.CECTCC , s1.CECTCO , s1.CECVNG , s1.CESTDT , s1.CEENDT 
, s1.CECVLA , s1.CEXSAM , s1.CERAAM , CASE WHEN s1.CMTLVL IN ( 'I', 'U' ) THEN 'M' ELSE 'D' END AS CMTLVL  , s1.TMSTMP
		FROM AW_STG.genius.ZUCEDF00_CoverageEndorsement s1 INNER JOIN (SELECT CEMANU , CEMASE , CERKRS , CESDSQ , CECVSQ , CEEDNO , CECTCO ,MAX(TMSTMP) as TMSTMP FROM AW_STG.genius.ZUCEDF00_CoverageEndorsement group by CEMANU , CEMASE , CERKRS , CESDSQ , CECVSQ , CEEDNO , CECTCO  ) as s2 on s1.CEMANU = s2.CEMANU AND s1.CEMASE = s2.CEMASE AND s1.CERKRS = s2.CERKRS AND s1.CESDSQ = s2.CESDSQ AND s1.CECVSQ = s2.CECVSQ AND s1.CEEDNO = s2.CEEDNO AND s1.CECTCO = s2.CECTCO AND s1.tmstmp = s2.TMSTMP ) AS S 
ON (T.CEMANU = S.CEMANU AND T.CEMASE = S.CEMASE AND T.CERKRS = S.CERKRS AND T.CESDSQ = S.CESDSQ AND T.CECVSQ = S.CECVSQ AND T.CEEDNO = S.CEEDNO AND T.CECTCO = S.CECTCO)
WHEN MATCHED
THEN UPDATE
	SET 
T.CECVN2 = S.CECVN2 , T.CEMAPD = S.CEMAPD , T.CECVPR = S.CECVPR 
, T.CECVA1 = S.CECVA1 , T.CEEAEA = S.CEEAEA , T.CECVAP = S.CECVAP , T.CEPBAM = S.CEPBAM , T.CECVN1 = S.CECVN1 , T.CEMANU = S.CEMANU , T.CEMASE = S.CEMASE , T.CERKRS = S.CERKRS , T.CESDSQ = S.CESDSQ , T.CECVSQ = S.CECVSQ , T.CEEDNO = S.CEEDNO , T.CECV2L = S.CECV2L , T.CECV2F = S.CECV2F , T.CECV3L = S.CECV3L , T.CECV3F = S.CECV3F , T.CECVT2 = S.CECVT2 , T.CECVUG = S.CECVUG , T.CECVMJ = S.CECVMJ 
, T.CEITGQ = S.CEITGQ , T.CEASCD = S.CEASCD , T.CEUNDT = S.CEUNDT , T.CERTCD = S.CERTCD , T.CECOMS = S.CECOMS , T.CEPRCO = S.CEPRCO , T.CECVPF = S.CECVPF , T.CECV1L = S.CECV1L , T.CECV1F = S.CECV1F , T.CEOGCU = S.CEOGCU , T.CED1OC = S.CED1OC , T.CED2OC = S.CED2OC , T.CECVAC = S.CECVAC , T.CED2QL = S.CED2QL , T.CECVT1 = S.CECVT1 , T.CEDGSQ = S.CEDGSQ , T.CEKPSQ = S.CEKPSQ , T.CERECD = S.CERECD , T.CESXCD = S.CESXCD 
, T.CECTCC = S.CECTCC , T.CECTCO = S.CECTCO , T.CECVNG = S.CECVNG , T.CESTDT = S.CESTDT , T.CEENDT = S.CEENDT 
, T.CECVLA = S.CECVLA , T.CEXSAM = S.CEXSAM , T.CERAAM = S.CERAAM , T.modified_datetime = S.TMSTMP,
T.deleted_from_source = CASE WHEN s.cmtlvl = 'D' THEN 1 ELSE T.deleted_from_source END
WHEN NOT MATCHED BY TARGET 
THEN 
	INSERT 
		(CECVN2 , CEMAPD , CECVPR 
, CECVA1 , CEEAEA , CECVAP , CEPBAM , CECVN1 , CEMANU , CEMASE , CERKRS , CESDSQ , CECVSQ , CEEDNO , CECV2L , CECV2F , CECV3L , CECV3F , CECVT2 , CECVUG , CECVMJ 
, CEITGQ , CEASCD , CEUNDT , CERTCD , CECOMS , CEPRCO , CECVPF , CECV1L , CECV1F , CEOGCU , CED1OC , CED2OC , CECVAC , CED2QL , CECVT1 , CEDGSQ , CEKPSQ , CERECD , CESXCD 
, CECTCC , CECTCO , CECVNG , CESTDT , CEENDT 
, CECVLA , CEXSAM , CERAAM , TMSTMP)
	VALUES
		(CECVN2 , CEMAPD , CECVPR 
, CECVA1 , CEEAEA , CECVAP , CEPBAM , CECVN1 , CEMANU , CEMASE , CERKRS , CESDSQ , CECVSQ , CEEDNO , CECV2L , CECV2F , CECV3L , CECV3F , CECVT2 , CECVUG , CECVMJ 
, CEITGQ , CEASCD , CEUNDT , CERTCD , CECOMS , CEPRCO , CECVPF , CECV1L , CECV1F , CEOGCU , CED1OC , CED2OC , CECVAC , CED2QL , CECVT1 , CEDGSQ , CEKPSQ , CERECD , CESXCD 
, CECTCC , CECTCO , CECVNG , CESTDT , CEENDT 
, CECVLA , CEXSAM , CERAAM , S.TMSTMP) ;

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
