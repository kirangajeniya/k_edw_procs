-- Database: AW_STG
-- Schema: genius
-- Procedure: stage_ZSE5DF00_StatisticsPosting

CREATE PROC [genius].[stage_ZSE5DF00_StatisticsPosting]

----------------------------------------------------------------------------
-- Author: 			N Reilly
-- Date: 		May 18 2011 
-- Description: 	Loads records into AW_STG.genius.ZSE5DF00_StatisticsPosting
-- Revision: 
----------------------------------------------------------------------------'

	AS

	SET NOCOUNT ON
	SET XACT_ABORT ON

	DECLARE @v_process_name VARCHAR(100) , -- sproc/process doing the work
	@v_source_name VARCHAR(75) , -- source of data
	@v_last_processed_audit_key BIGINT ,
	@v_max_audit_key BIGINT ,
	@v_max_external_event_id BIGINT,
	@v_checkpoint BIGINT ,
	@v_process_start_datetime DATETIME , -- run start time
	@v_process_end_datetime DATETIME , -- run end time
	@v_rows_processed BIGINT , -- rows inserted
	@v_data_datetime DATETIME , -- data processed up to
	@v_user_message VARCHAR(8000) ,
	@v_error INT ,
	@v_error_severity INT ,
	@v_error_state INT, 
	@qry varchar(MAX), 
	@v_from VARCHAR(21), 
	@v_to VARCHAR(21) 

	SET @v_error = 0
	SET @v_process_name = 'stage_ZSE5DF00_StatisticsPosting'
	SET @v_source_name = 'ZSE5DF00'

	SET @v_rows_processed = 0
	SET @v_process_start_datetime = CURRENT_TIMESTAMP

	SELECT  @v_data_datetime = data_datetime,
	   @v_from = CONVERT(VARCHAR(19), data_datetime, 120),
	   @v_to = CONVERT(VARCHAR(19), GETDATE(), 120)
	FROM    etl.dbo.etl_controller
	WHERE   process_name = @v_process_name

BEGIN TRY
	BEGIN TRANSACTION

SET @qry = ''
SET @qry = 'select * from EDWLIB.ZSE5DF00 where tmstmp >= ''''' + @v_from + ''''' and tmstmp < ''''' + @v_to + ''''''
SET @qry = ' from Openquery(GENIUS,''' + @qry + ''')'
SET @qry = 	'INSERT INTO genius.ZSE5DF00_StatisticsPosting
		(
			E5MINB , E5E6CD , E5E0CD , E5MPNB , E5TAJA , E5TAJB , E5SUS4 , E5SUD4 , E5SUD5 , E5SUD6 , E5SUS1 , E5SUS2 , E5SUS3 , E5ABDT , E5MNNB , E5DEIS , E5SUD1 , E5SUD2 , E5SUD3 , E5E5D2 , E5SIDT , E5MMNB , E5AKDT 
, E5OANB , E5NRGU , E5E5AB , E5B347 
, E5E5A7 , E5E5A8 , E5E5A9 , E5E5D1 , E5TARA , E5TARB , E5TARH , E5TARE , E5TARG , E5E5AA , E5DJD1 
, E5FGTD , E5TAQV , E5TARK , E5TARN , E5TARC , E5RZST , E5R0ST , E5RXST , E5B300 , E5TRRF , E5GPMT 
, E5SUFJ , E5SUFK , E5SUFD , E5SUFE , E5SUFF , E5SUFG , E5SUFH , E5SUFI , E5SUF7 , E5SUF8 , E5SUF9 , E5SUFA , E5SUFB 
, E5SUFC , E5SUF1 
, E5SUF2 , E5SUF3 , E5SUF4 , E5SUF5 , E5SUF6 , E5SUC1 
, E5SUC2 , E5SUC3 , E5SUC4 , E5SUC5 , E5SUC6 , E5E5F7 , E5E5F8 , E5BRNC 
, E5S1NC , E5S2NC , E5OSAC , E5E5F1 , E5E5F2 , E5E5F3 , E5E5F4 , E5E5F5 , E5E5F6 , E5M8CD , E5M7CD , E5NBCD , E5M9CD , E5B340 
, E5NCCD , E5M2CD 
, E5OICD , E5M4CD , E5M3CD , E5M6CD , E5M5CD , E5TARI , E5SQTX , E5R3ST , E5R2ST , E5R9ST , E5SAST , E5TAQS , E5TAQU , E5PGTX , E5TARL , E5TARM 
, E5N2CD , E5D5BX , E5CNCD , E5M1CD , E5M0CD , E5GRII , E5TAQR , E5SFEN , E5CVSQ , E5CVEN , E5N1CD 
, E5G0PY , E5PRCO , E5E0F8 , E5MANU , E5MASE , E5EDNO , E5RKRS , E5SDSQ ,CMTLVL, TMSTMP)
			SELECT E5MINB , E5E6CD , E5E0CD , E5MPNB , E5TAJA , E5TAJB , E5SUS4 , E5SUD4 , E5SUD5 , E5SUD6 , E5SUS1 , E5SUS2 , E5SUS3 , E5ABDT , E5MNNB , E5DEIS , E5SUD1 , E5SUD2 , E5SUD3 , E5E5D2 , E5SIDT , E5MMNB , E5AKDT 
, E5OANB , E5NRGU , E5E5AB , E5B347 
, E5E5A7 , E5E5A8 , E5E5A9 , E5E5D1 , E5TARA , E5TARB , E5TARH , E5TARE , E5TARG , E5E5AA , E5DJD1 
, E5FGTD , E5TAQV , E5TARK , E5TARN , E5TARC , E5RZST , E5R0ST , E5RXST , E5B300 , E5TRRF , E5GPMT 
, E5SUFJ , E5SUFK , E5SUFD , E5SUFE , E5SUFF , E5SUFG , E5SUFH , E5SUFI , E5SUF7 , E5SUF8 , E5SUF9 , E5SUFA , E5SUFB 
, E5SUFC , E5SUF1 
, E5SUF2 , E5SUF3 , E5SUF4 , E5SUF5 , E5SUF6 , E5SUC1 
, E5SUC2 , E5SUC3 , E5SUC4 , E5SUC5 , E5SUC6 , E5E5F7 , E5E5F8 , E5BRNC 
, E5S1NC , E5S2NC , E5OSAC , E5E5F1 , E5E5F2 , E5E5F3 , E5E5F4 , E5E5F5 , E5E5F6 , E5M8CD , E5M7CD , E5NBCD , E5M9CD , E5B340 
, E5NCCD , E5M2CD 
, E5OICD , E5M4CD , E5M3CD , E5M6CD , E5M5CD , E5TARI , E5SQTX , E5R3ST , E5R2ST , E5R9ST , E5SAST , E5TAQS , E5TAQU , E5PGTX , E5TARL , E5TARM 
, E5N2CD , E5D5BX , E5CNCD , E5M1CD , E5M0CD , E5GRII , E5TAQR , E5SFEN , E5CVSQ , E5CVEN , E5N1CD 
, E5G0PY , E5PRCO , E5E0F8 , E5MANU , E5MASE , E5EDNO , E5RKRS , E5SDSQ ,CMTLVL, TMSTMP'	 + @qry
EXEC (@qry)
	/*Collect values for the etl_contoller:*/
	SET @v_rows_processed = ROWCOUNT_BIG()
	SET @v_last_processed_audit_key = SCOPE_IDENTITY()
	SET @v_max_audit_key = ISNULL(@v_last_processed_audit_key,@v_max_audit_key)

	/*Log the process to the etl_controller table:*/
	SET @v_process_end_datetime = CURRENT_TIMESTAMP
	SET @v_data_datetime = @v_to

	EXEC etl.dbo.update_etl_controller @ps_process_name = @v_process_name,
		@pn_rows_processed = @v_rows_processed,
		@pn_max_external_event_id = @v_max_external_event_id,
		@pdt_data_datetime = @v_data_datetime,
		@pdt_process_start_datetime = @v_process_start_datetime,
		@pdt_process_end_datetime = @v_process_end_datetime,
		@pn_error_number = @v_error, @ps_comment = NULL,
	@pn_max_processed_event_id = @v_max_audit_key 

		COMMIT TRANSACTION
	END TRY
	BEGIN CATCH
		IF @@TRANCOUNT > 0
		ROLLBACK TRANSACTION ;

	/*Log the process to the etl_controller table:*/
		SET @v_process_end_datetime = CURRENT_TIMESTAMP
		SET @v_error = ERROR_NUMBER()
		SET @v_error_severity = ERROR_SEVERITY() ;
		SET @v_error_state = ERROR_STATE() ;

	SET @v_user_message = 'Error: Loading '  + @v_process_name
		+ ' data between event range '
		+ ISNULL(CAST(@v_from AS VARCHAR), 'NULL') + ' and '
		+ ISNULL(CAST(@v_to AS VARCHAR), 'NULL') + ' .'

	EXEC etl.dbo.update_etl_controller @ps_process_name = @v_process_name,
		@pn_rows_processed = @v_rows_processed,
		@pdt_process_start_datetime = @v_process_start_datetime,
		@pdt_data_datetime = @v_data_datetime,
		@pdt_process_end_datetime = @v_process_end_datetime,
		@pn_error_number = @v_error, @ps_comment = @v_user_message,
		@pn_max_processed_event_id = @v_max_audit_key

	/*Log the error into the error_log table */
		EXEC etl.dbo.insert_error_log @process_name = @v_process_name,
			@user_message = @v_user_message, @status = 0,
			@remedy = 'Contact DB-DW'

	/*Still need to raise the Error back to SQL Agent*/
		SET @v_user_message = @v_user_message + ERROR_MESSAGE() ;
		RAISERROR ( @v_user_message, @v_error_severity, @v_error_state )

	END CATCH
