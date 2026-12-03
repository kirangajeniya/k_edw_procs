-- Database: AW_SRC
-- Schema: genius
-- Procedure: load_ZKG0DF00_ClaimTransHeader

CREATE PROC genius.load_ZKG0DF00_ClaimTransHeader

/*
-- Author: 			N Reilly
-- Date:			Sep 25 2011 
-- Description: 	Loads AW_SRC.genius.ZKG0DF00_ClaimTransHeader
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
SET @v_process_name = 'load_ZKG0DF00_ClaimTransHeader'
SET @v_source_name = 'AW_STG.genius.ZKG0DF00_ClaimTransHeader'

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

MERGE AW_SRC.genius.ZKG0DF00_ClaimTransHeader AS T
	USING
	( SELECT DISTINCT s1.G0F3NG , s1.G0F3AR , s1.G0F3OA , s1.G0G0D1 , s1.G0G0D2 , s1.G0G0RU , s1.G0G0FD , s1.G0F3PD , s1.G0E0CD , s1.G0OBRT , s1.G0G0T0 , s1.G0G0TA , s1.G0G0TB , s1.G0G0RG , s1.G0COCD , s1.G0F3AC , s1.G0F3OC , s1.G0F3AO , s1.G0F3AA 
, s1.G0OBXT , s1.G0ACID , s1.G0G0G8 , s1.G0G0G9 , s1.G0G0G0 , s1.G0G0G2 , s1.G0G0G3 , s1.G0G0G4 , s1.G0G0G5 
, s1.G0G0G6 , s1.G0G0G7 , s1.G0G0MS , s1.G0G0SS , s1.G0RIAQ , s1.G0G0RL , s1.G0G0XO , s1.G0G0G1 , s1.G0G0P1 , s1.G0G0P2 , s1.G0MANU 
, s1.G0MASE , s1.G0RKRS , s1.G0G0MN , s1.G0CTHA , s1.G0F3MN , s1.G0F3MS 
, s1.G0F3SS , s1.G0G0RI , s1.G0G0RP , s1.G0G0BD , s1.G0G0C1 
, s1.G0G0C2 , s1.G0G0CD , s1.G0T8ID , s1.G0JBNM , s1.G0G0NP , s1.G0G0AN , s1.G0FANO , s1.G0FBCD , s1.G0F3CD , s1.G0G0DT , s1.G0BICD , s1.G0OGCU , s1.G0G0B1 , s1.G0G0B2 , s1.G0G0A1 
, s1.G0G0A2 , s1.G0G0XR , s1.G0WDJM , s1.G0DJD1 , s1.G0DJQ1 , s1.G0G0PN , s1.G0G0RM , s1.G0G0RS , s1.G0E2CD , s1.G0G0PD , s1.G0G0CQ , s1.G0G0PQ 
, s1.G0G0NI , s1.G0ADCD , s1.G0LECD , s1.G0TRLC , s1.G0F3TD , s1.G0F3RP , s1.G0G0F1 
, s1.G0G0F2 , s1.G0G0F3 , s1.G0G0F4 , s1.G0G0PT , s1.G0G0PY , s1.G0SBCD 
, s1.G0SMTY , s1.G0TRRF , s1.G0G0OR , s1.G0G0TR , s1.G0G0TD , CASE WHEN s1.CMTLVL IN ( 'I', 'U' ) THEN 'M' ELSE 'D' END AS CMTLVL  , s1.TMSTMP
		FROM AW_STG.genius.ZKG0DF00_ClaimTransHeader s1 INNER JOIN (SELECT G0FANO , G0FBCD , G0F3CD ,MAX(TMSTMP) as TMSTMP FROM AW_STG.genius.ZKG0DF00_ClaimTransHeader group by G0FANO , G0FBCD , G0F3CD  ) as s2 on s1.G0FANO = s2.G0FANO AND s1.G0FBCD = s2.G0FBCD AND s1.G0F3CD = s2.G0F3CD AND s1.tmstmp = s2.TMSTMP ) AS S 
ON (T.G0FANO = S.G0FANO AND T.G0FBCD = S.G0FBCD AND T.G0F3CD = S.G0F3CD)
WHEN MATCHED
THEN UPDATE
	SET 
T.G0F3NG = S.G0F3NG , T.G0F3AR = S.G0F3AR , T.G0F3OA = S.G0F3OA , T.G0G0D1 = S.G0G0D1 , T.G0G0D2 = S.G0G0D2 , T.G0G0RU = S.G0G0RU , T.G0G0FD = S.G0G0FD , T.G0F3PD = S.G0F3PD , T.G0E0CD = S.G0E0CD , T.G0OBRT = S.G0OBRT , T.G0G0T0 = S.G0G0T0 , T.G0G0TA = S.G0G0TA , T.G0G0TB = S.G0G0TB , T.G0G0RG = S.G0G0RG , T.G0COCD = S.G0COCD , T.G0F3AC = S.G0F3AC , T.G0F3OC = S.G0F3OC , T.G0F3AO = S.G0F3AO , T.G0F3AA = S.G0F3AA 
, T.G0OBXT = S.G0OBXT , T.G0ACID = S.G0ACID , T.G0G0G8 = S.G0G0G8 , T.G0G0G9 = S.G0G0G9 , T.G0G0G0 = S.G0G0G0 , T.G0G0G2 = S.G0G0G2 , T.G0G0G3 = S.G0G0G3 , T.G0G0G4 = S.G0G0G4 , T.G0G0G5 = S.G0G0G5 
, T.G0G0G6 = S.G0G0G6 , T.G0G0G7 = S.G0G0G7 , T.G0G0MS = S.G0G0MS , T.G0G0SS = S.G0G0SS , T.G0RIAQ = S.G0RIAQ , T.G0G0RL = S.G0G0RL , T.G0G0XO = S.G0G0XO , T.G0G0G1 = S.G0G0G1 , T.G0G0P1 = S.G0G0P1 , T.G0G0P2 = S.G0G0P2 , T.G0MANU = S.G0MANU 
, T.G0MASE = S.G0MASE , T.G0RKRS = S.G0RKRS , T.G0G0MN = S.G0G0MN , T.G0CTHA = S.G0CTHA , T.G0F3MN = S.G0F3MN , T.G0F3MS = S.G0F3MS 
, T.G0F3SS = S.G0F3SS , T.G0G0RI = S.G0G0RI , T.G0G0RP = S.G0G0RP , T.G0G0BD = S.G0G0BD , T.G0G0C1 = S.G0G0C1 
, T.G0G0C2 = S.G0G0C2 , T.G0G0CD = S.G0G0CD , T.G0T8ID = S.G0T8ID , T.G0JBNM = S.G0JBNM , T.G0G0NP = S.G0G0NP , T.G0G0AN = S.G0G0AN , T.G0FANO = S.G0FANO , T.G0FBCD = S.G0FBCD , T.G0F3CD = S.G0F3CD , T.G0G0DT = S.G0G0DT , T.G0BICD = S.G0BICD , T.G0OGCU = S.G0OGCU , T.G0G0B1 = S.G0G0B1 , T.G0G0B2 = S.G0G0B2 , T.G0G0A1 = S.G0G0A1 
, T.G0G0A2 = S.G0G0A2 , T.G0G0XR = S.G0G0XR , T.G0WDJM = S.G0WDJM , T.G0DJD1 = S.G0DJD1 , T.G0DJQ1 = S.G0DJQ1 , T.G0G0PN = S.G0G0PN , T.G0G0RM = S.G0G0RM , T.G0G0RS = S.G0G0RS , T.G0E2CD = S.G0E2CD , T.G0G0PD = S.G0G0PD , T.G0G0CQ = S.G0G0CQ , T.G0G0PQ = S.G0G0PQ 
, T.G0G0NI = S.G0G0NI , T.G0ADCD = S.G0ADCD , T.G0LECD = S.G0LECD , T.G0TRLC = S.G0TRLC , T.G0F3TD = S.G0F3TD , T.G0F3RP = S.G0F3RP , T.G0G0F1 = S.G0G0F1 
, T.G0G0F2 = S.G0G0F2 , T.G0G0F3 = S.G0G0F3 , T.G0G0F4 = S.G0G0F4 , T.G0G0PT = S.G0G0PT , T.G0G0PY = S.G0G0PY , T.G0SBCD = S.G0SBCD 
, T.G0SMTY = S.G0SMTY , T.G0TRRF = S.G0TRRF , T.G0G0OR = S.G0G0OR , T.G0G0TR = S.G0G0TR , T.G0G0TD = S.G0G0TD , T.modified_datetime = S.TMSTMP,
T.deleted_from_source = CASE WHEN s.cmtlvl = 'D' THEN 1 ELSE T.deleted_from_source END
WHEN NOT MATCHED BY TARGET 
THEN 
	INSERT 
		(G0F3NG , G0F3AR , G0F3OA , G0G0D1 , G0G0D2 , G0G0RU , G0G0FD , G0F3PD , G0E0CD , G0OBRT , G0G0T0 , G0G0TA , G0G0TB , G0G0RG , G0COCD , G0F3AC , G0F3OC , G0F3AO , G0F3AA 
, G0OBXT , G0ACID , G0G0G8 , G0G0G9 , G0G0G0 , G0G0G2 , G0G0G3 , G0G0G4 , G0G0G5 
, G0G0G6 , G0G0G7 , G0G0MS , G0G0SS , G0RIAQ , G0G0RL , G0G0XO , G0G0G1 , G0G0P1 , G0G0P2 , G0MANU 
, G0MASE , G0RKRS , G0G0MN , G0CTHA , G0F3MN , G0F3MS 
, G0F3SS , G0G0RI , G0G0RP , G0G0BD , G0G0C1 
, G0G0C2 , G0G0CD , G0T8ID , G0JBNM , G0G0NP , G0G0AN , G0FANO , G0FBCD , G0F3CD , G0G0DT , G0BICD , G0OGCU , G0G0B1 , G0G0B2 , G0G0A1 
, G0G0A2 , G0G0XR , G0WDJM , G0DJD1 , G0DJQ1 , G0G0PN , G0G0RM , G0G0RS , G0E2CD , G0G0PD , G0G0CQ , G0G0PQ 
, G0G0NI , G0ADCD , G0LECD , G0TRLC , G0F3TD , G0F3RP , G0G0F1 
, G0G0F2 , G0G0F3 , G0G0F4 , G0G0PT , G0G0PY , G0SBCD 
, G0SMTY , G0TRRF , G0G0OR , G0G0TR , G0G0TD , TMSTMP)
	VALUES
		(G0F3NG , G0F3AR , G0F3OA , G0G0D1 , G0G0D2 , G0G0RU , G0G0FD , G0F3PD , G0E0CD , G0OBRT , G0G0T0 , G0G0TA , G0G0TB , G0G0RG , G0COCD , G0F3AC , G0F3OC , G0F3AO , G0F3AA 
, G0OBXT , G0ACID , G0G0G8 , G0G0G9 , G0G0G0 , G0G0G2 , G0G0G3 , G0G0G4 , G0G0G5 
, G0G0G6 , G0G0G7 , G0G0MS , G0G0SS , G0RIAQ , G0G0RL , G0G0XO , G0G0G1 , G0G0P1 , G0G0P2 , G0MANU 
, G0MASE , G0RKRS , G0G0MN , G0CTHA , G0F3MN , G0F3MS 
, G0F3SS , G0G0RI , G0G0RP , G0G0BD , G0G0C1 
, G0G0C2 , G0G0CD , G0T8ID , G0JBNM , G0G0NP , G0G0AN , G0FANO , G0FBCD , G0F3CD , G0G0DT , G0BICD , G0OGCU , G0G0B1 , G0G0B2 , G0G0A1 
, G0G0A2 , G0G0XR , G0WDJM , G0DJD1 , G0DJQ1 , G0G0PN , G0G0RM , G0G0RS , G0E2CD , G0G0PD , G0G0CQ , G0G0PQ 
, G0G0NI , G0ADCD , G0LECD , G0TRLC , G0F3TD , G0F3RP , G0G0F1 
, G0G0F2 , G0G0F3 , G0G0F4 , G0G0PT , G0G0PY , G0SBCD 
, G0SMTY , G0TRRF , G0G0OR , G0G0TR , G0G0TD , S.TMSTMP) ;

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
