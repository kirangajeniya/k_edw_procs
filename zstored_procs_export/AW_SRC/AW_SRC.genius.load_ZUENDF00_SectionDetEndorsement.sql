-- Database: AW_SRC
-- Schema: genius
-- Procedure: load_ZUENDF00_SectionDetEndorsement

CREATE PROC genius.load_ZUENDF00_SectionDetEndorsement

/*
-- Author: 			N Reilly
-- Date:			Sep 25 2011 
-- Description: 	Loads AW_SRC.genius.ZUENDF00_SectionDetEndorsement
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
SET @v_process_name = 'load_ZUENDF00_SectionDetEndorsement'
SET @v_source_name = 'AW_STG.genius.ZUENDF00_SectionDetEndorsement'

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

MERGE AW_SRC.genius.ZUENDF00_SectionDetEndorsement AS T
	USING
	( SELECT DISTINCT s1.ENDGSQ , s1.ENRGCD 
, s1.ENC1CD , s1.ENSFF2 , s1.ENSFF3 , s1.ENSFF4 , s1.ENSFMS , s1.ENSFTL , s1.ENPRCO , s1.ENSFL4 , s1.ENSFV4 , s1.ENSFL5 , s1.ENSFV5 , s1.ENSFL6 , s1.ENSFV6 , s1.ENSFL1 , s1.ENSFV1 , s1.ENSFL2 , s1.ENSFV2 , s1.ENA1CD , s1.ENA2CD 
, s1.ENA3CD , s1.ENSFAF , s1.ENSFAR , s1.ENC2CD , s1.ENC3CD , s1.ENC4CD , s1.ENT1CD , s1.ENT2CD , s1.ENG1CD , s1.ENKPSQ , s1.ENSFMT , s1.ENSFIT , s1.ENSFL3 , s1.ENSFV3 
, s1.ENG2CD , s1.ENSTDT 
, s1.ENENDT , s1.ENNRGU , s1.ENMAPD , s1.ENSFRT , s1.ENMANU , s1.ENMASE , s1.ENRKRS , s1.ENSDSQ , s1.ENEDNO , s1.ENSFF1 , CASE WHEN s1.CMTLVL IN ( 'I', 'U' ) THEN 'M' ELSE 'D' END AS CMTLVL  , s1.TMSTMP
		FROM AW_STG.genius.ZUENDF00_SectionDetEndorsement s1 INNER JOIN (SELECT ENMANU , ENMASE , ENRKRS , ENSDSQ , ENEDNO ,MAX(TMSTMP) as TMSTMP FROM AW_STG.genius.ZUENDF00_SectionDetEndorsement group by ENMANU , ENMASE , ENRKRS , ENSDSQ , ENEDNO  ) as s2 on s1.ENMANU = s2.ENMANU AND s1.ENMASE = s2.ENMASE AND s1.ENRKRS = s2.ENRKRS AND s1.ENSDSQ = s2.ENSDSQ AND s1.ENEDNO = s2.ENEDNO AND s1.tmstmp = s2.TMSTMP ) AS S 
ON (T.ENMANU = S.ENMANU AND T.ENMASE = S.ENMASE AND T.ENRKRS = S.ENRKRS AND T.ENSDSQ = S.ENSDSQ AND T.ENEDNO = S.ENEDNO)
WHEN MATCHED
THEN UPDATE
	SET 
T.ENDGSQ = S.ENDGSQ , T.ENRGCD = S.ENRGCD 
, T.ENC1CD = S.ENC1CD , T.ENSFF2 = S.ENSFF2 , T.ENSFF3 = S.ENSFF3 , T.ENSFF4 = S.ENSFF4 , T.ENSFMS = S.ENSFMS , T.ENSFTL = S.ENSFTL , T.ENPRCO = S.ENPRCO , T.ENSFL4 = S.ENSFL4 , T.ENSFV4 = S.ENSFV4 , T.ENSFL5 = S.ENSFL5 , T.ENSFV5 = S.ENSFV5 , T.ENSFL6 = S.ENSFL6 , T.ENSFV6 = S.ENSFV6 , T.ENSFL1 = S.ENSFL1 , T.ENSFV1 = S.ENSFV1 , T.ENSFL2 = S.ENSFL2 , T.ENSFV2 = S.ENSFV2 , T.ENA1CD = S.ENA1CD , T.ENA2CD = S.ENA2CD 
, T.ENA3CD = S.ENA3CD , T.ENSFAF = S.ENSFAF , T.ENSFAR = S.ENSFAR , T.ENC2CD = S.ENC2CD , T.ENC3CD = S.ENC3CD , T.ENC4CD = S.ENC4CD , T.ENT1CD = S.ENT1CD , T.ENT2CD = S.ENT2CD , T.ENG1CD = S.ENG1CD , T.ENKPSQ = S.ENKPSQ , T.ENSFMT = S.ENSFMT , T.ENSFIT = S.ENSFIT , T.ENSFL3 = S.ENSFL3 , T.ENSFV3 = S.ENSFV3 
, T.ENG2CD = S.ENG2CD , T.ENSTDT = S.ENSTDT 
, T.ENENDT = S.ENENDT , T.ENNRGU = S.ENNRGU , T.ENMAPD = S.ENMAPD , T.ENSFRT = S.ENSFRT , T.ENMANU = S.ENMANU , T.ENMASE = S.ENMASE , T.ENRKRS = S.ENRKRS , T.ENSDSQ = S.ENSDSQ , T.ENEDNO = S.ENEDNO , T.ENSFF1 = S.ENSFF1 , T.modified_datetime = S.TMSTMP,
T.deleted_from_source = CASE WHEN s.cmtlvl = 'D' THEN 1 ELSE T.deleted_from_source END
WHEN NOT MATCHED BY TARGET 
THEN 
	INSERT 
		(ENDGSQ , ENRGCD 
, ENC1CD , ENSFF2 , ENSFF3 , ENSFF4 , ENSFMS , ENSFTL , ENPRCO , ENSFL4 , ENSFV4 , ENSFL5 , ENSFV5 , ENSFL6 , ENSFV6 , ENSFL1 , ENSFV1 , ENSFL2 , ENSFV2 , ENA1CD , ENA2CD 
, ENA3CD , ENSFAF , ENSFAR , ENC2CD , ENC3CD , ENC4CD , ENT1CD , ENT2CD , ENG1CD , ENKPSQ , ENSFMT , ENSFIT , ENSFL3 , ENSFV3 
, ENG2CD , ENSTDT 
, ENENDT , ENNRGU , ENMAPD , ENSFRT , ENMANU , ENMASE , ENRKRS , ENSDSQ , ENEDNO , ENSFF1 , TMSTMP)
	VALUES
		(ENDGSQ , ENRGCD 
, ENC1CD , ENSFF2 , ENSFF3 , ENSFF4 , ENSFMS , ENSFTL , ENPRCO , ENSFL4 , ENSFV4 , ENSFL5 , ENSFV5 , ENSFL6 , ENSFV6 , ENSFL1 , ENSFV1 , ENSFL2 , ENSFV2 , ENA1CD , ENA2CD 
, ENA3CD , ENSFAF , ENSFAR , ENC2CD , ENC3CD , ENC4CD , ENT1CD , ENT2CD , ENG1CD , ENKPSQ , ENSFMT , ENSFIT , ENSFL3 , ENSFV3 
, ENG2CD , ENSTDT 
, ENENDT , ENNRGU , ENMAPD , ENSFRT , ENMANU , ENMASE , ENRKRS , ENSDSQ , ENEDNO , ENSFF1 , S.TMSTMP) ;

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
