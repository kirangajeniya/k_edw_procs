-- Database: AW_SRC
-- Schema: genius
-- Procedure: load_ZUCODF00_Coverage

CREATE PROC genius.load_ZUCODF00_Coverage

/*
-- Author: 			N Reilly
-- Date:			Sep 25 2011 
-- Description: 	Loads AW_SRC.genius.ZUCODF00_Coverage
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
SET @v_process_name = 'load_ZUCODF00_Coverage'
SET @v_source_name = 'AW_STG.genius.ZUCODF00_Coverage'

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

MERGE AW_SRC.genius.ZUCODF00_Coverage AS T
	USING
	( SELECT DISTINCT s1.COCTCO , s1.COCVNG , s1.COCPST , s1.COCPED 
, s1.COCVLA , s1.COXSAM , s1.CORAAM , s1.COCVN2 , s1.COCVPR 
, s1.COCVA1 , s1.COEAEA , s1.COCVAP , s1.COPBAM , s1.COCVN1 , s1.COMANU , s1.COMASE , s1.CORKRS , s1.COSDSQ , s1.COCVSQ , s1.COEDNO , s1.COCOP3 
, s1.COCOP4 , s1.COCV2L , s1.COCV2F , s1.COCV3L , s1.COCV3F , s1.COCOP1 , s1.COCOP2 , s1.COCVT2 , s1.COCVUG , s1.COCVMJ 
, s1.COCVPF , s1.COCV1L , s1.COCV1F , s1.COOGCU , s1.COD1OC , s1.COD2OC , s1.COD2QL , s1.COCVAC , s1.COCVT1 , s1.CODGSQ , s1.COITGQ , s1.COASCD , s1.COUNDT , s1.CORTCD , s1.COCOMS , s1.COPRCO , s1.COKPSQ , s1.CORECD , s1.COSXCD 
, s1.COCTCC , CASE WHEN s1.CMTLVL IN ( 'I', 'U' ) THEN 'M' ELSE 'D' END AS CMTLVL  , s1.TMSTMP
		FROM AW_STG.genius.ZUCODF00_Coverage s1 INNER JOIN (SELECT COMANU , COMASE , CORKRS , COSDSQ , COCVSQ ,MAX(TMSTMP) as TMSTMP FROM AW_STG.genius.ZUCODF00_Coverage group by COMANU , COMASE , CORKRS , COSDSQ , COCVSQ  ) as s2 on s1.COMANU = s2.COMANU AND s1.COMASE = s2.COMASE AND s1.CORKRS = s2.CORKRS AND s1.COSDSQ = s2.COSDSQ AND s1.COCVSQ = s2.COCVSQ AND s1.tmstmp = s2.TMSTMP ) AS S 
ON (T.COMANU = S.COMANU AND T.COMASE = S.COMASE AND T.CORKRS = S.CORKRS AND T.COSDSQ = S.COSDSQ AND T.COCVSQ = S.COCVSQ)
WHEN MATCHED
THEN UPDATE
	SET 
T.COCTCO = S.COCTCO , T.COCVNG = S.COCVNG , T.COCPST = S.COCPST , T.COCPED = S.COCPED 
, T.COCVLA = S.COCVLA , T.COXSAM = S.COXSAM , T.CORAAM = S.CORAAM , T.COCVN2 = S.COCVN2 , T.COCVPR = S.COCVPR 
, T.COCVA1 = S.COCVA1 , T.COEAEA = S.COEAEA , T.COCVAP = S.COCVAP , T.COPBAM = S.COPBAM , T.COCVN1 = S.COCVN1 , T.COMANU = S.COMANU , T.COMASE = S.COMASE , T.CORKRS = S.CORKRS , T.COSDSQ = S.COSDSQ , T.COCVSQ = S.COCVSQ , T.COEDNO = S.COEDNO , T.COCOP3 = S.COCOP3 
, T.COCOP4 = S.COCOP4 , T.COCV2L = S.COCV2L , T.COCV2F = S.COCV2F , T.COCV3L = S.COCV3L , T.COCV3F = S.COCV3F , T.COCOP1 = S.COCOP1 , T.COCOP2 = S.COCOP2 , T.COCVT2 = S.COCVT2 , T.COCVUG = S.COCVUG , T.COCVMJ = S.COCVMJ 
, T.COCVPF = S.COCVPF , T.COCV1L = S.COCV1L , T.COCV1F = S.COCV1F , T.COOGCU = S.COOGCU , T.COD1OC = S.COD1OC , T.COD2OC = S.COD2OC , T.COD2QL = S.COD2QL , T.COCVAC = S.COCVAC , T.COCVT1 = S.COCVT1 , T.CODGSQ = S.CODGSQ , T.COITGQ = S.COITGQ , T.COASCD = S.COASCD , T.COUNDT = S.COUNDT , T.CORTCD = S.CORTCD , T.COCOMS = S.COCOMS , T.COPRCO = S.COPRCO , T.COKPSQ = S.COKPSQ , T.CORECD = S.CORECD , T.COSXCD = S.COSXCD 
, T.COCTCC = S.COCTCC , T.modified_datetime = S.TMSTMP,
T.deleted_from_source = CASE WHEN s.cmtlvl = 'D' THEN 1 ELSE T.deleted_from_source END
WHEN NOT MATCHED BY TARGET 
THEN 
	INSERT 
		(COCTCO , COCVNG , COCPST , COCPED 
, COCVLA , COXSAM , CORAAM , COCVN2 , COCVPR 
, COCVA1 , COEAEA , COCVAP , COPBAM , COCVN1 , COMANU , COMASE , CORKRS , COSDSQ , COCVSQ , COEDNO , COCOP3 
, COCOP4 , COCV2L , COCV2F , COCV3L , COCV3F , COCOP1 , COCOP2 , COCVT2 , COCVUG , COCVMJ 
, COCVPF , COCV1L , COCV1F , COOGCU , COD1OC , COD2OC , COD2QL , COCVAC , COCVT1 , CODGSQ , COITGQ , COASCD , COUNDT , CORTCD , COCOMS , COPRCO , COKPSQ , CORECD , COSXCD 
, COCTCC , TMSTMP)
	VALUES
		(COCTCO , COCVNG , COCPST , COCPED 
, COCVLA , COXSAM , CORAAM , COCVN2 , COCVPR 
, COCVA1 , COEAEA , COCVAP , COPBAM , COCVN1 , COMANU , COMASE , CORKRS , COSDSQ , COCVSQ , COEDNO , COCOP3 
, COCOP4 , COCV2L , COCV2F , COCV3L , COCV3F , COCOP1 , COCOP2 , COCVT2 , COCVUG , COCVMJ 
, COCVPF , COCV1L , COCV1F , COOGCU , COD1OC , COD2OC , COD2QL , COCVAC , COCVT1 , CODGSQ , COITGQ , COASCD , COUNDT , CORTCD , COCOMS , COPRCO , COKPSQ , CORECD , COSXCD 
, COCTCC , S.TMSTMP) ;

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
