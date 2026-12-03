-- Database: AW_SRC
-- Schema: genius
-- Procedure: load_ZUMUDF00

CREATE PROC genius.load_ZUMUDF00

/*
-- Author: 			N Reilly
-- Date:			Sep 25 2011 
-- Description: 	Loads AW_SRC.genius.ZUMUDF00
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
SET @v_process_name = 'load_ZUMUDF00'
SET @v_source_name = 'AW_STG.genius.ZUMUDF00'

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

MERGE AW_SRC.genius.ZUMUDF00 AS T
	USING
	( SELECT DISTINCT s1.MURTI3 , s1.MURST3 
, s1.MUDAT5 , s1.MUDTI6 
, s1.MUDST6 , s1.MUDAT6 , s1.MURTI1 , s1.MURST1 , s1.MUDAT3 , s1.MUDTI4 , s1.MUDST4 , s1.MUDAT4 , s1.MUDTI5 , s1.MUDST5 , s1.MUDAT1 , s1.MUDTI2 , s1.MUDST2 , s1.MUDAT2 
, s1.MUDTI3 , s1.MUDST3 , s1.MUCB19 , s1.MUTI20 , s1.MUTS20 , s1.MUCB20 , s1.MUDTI1 , s1.MUDST1 , s1.MUCB17 , s1.MUTI18 , s1.MUTS18 , s1.MUCB18 , s1.MUTI19 , s1.MUTS19 
, s1.MUCB15 , s1.MUTI16 
, s1.MUTS16 , s1.MUCB16 , s1.MUTI17 , s1.MUTS17 , s1.MUCB13 , s1.MUEDDC , s1.MUDVSQ , s1.MUVSS1 , s1.MULUCO , s1.MUEN1T , s1.MUES1T , s1.MUFTA3 , s1.MUFFT4 
, s1.MUFST4 , s1.MUFTA4 , s1.MUFTA1 , s1.MUFFT2 , s1.MUFST2 , s1.MUFTA2 , s1.MUFFT3 , s1.MUFST3 , s1.MURAT5 , s1.MURTI6 , s1.MURST6 , s1.MURAT6 
, s1.MUFFT1 , s1.MUFST1 , s1.MURAT3 , s1.MURTI4 , s1.MURST4 , s1.MURAT4 , s1.MURTI5 , s1.MURST5 , s1.MURAT1 , s1.MURTI2 , s1.MURST2 , s1.MURAT2 , s1.MUTI06 
, s1.MUTS06 , s1.MUCB06 , s1.MUTI07 , s1.MUTS07 , s1.MUCB03 , s1.MUTI04 , s1.MUTS04 , s1.MUCB04 , s1.MUTI05 , s1.MUTI14 , s1.MUTS14 , s1.MUCB14 , s1.MUTI15 , s1.MUTS15 , s1.MUCB11 , s1.MUTI12 , s1.MUTS12 , s1.MUCB12 
, s1.MUTI13 , s1.MUTS13 , s1.MUCB09 , s1.MUTI10 , s1.MUTS10 , s1.MUCB10 , s1.MUTI11 , s1.MUTS11 , s1.MUCB07 , s1.MUTI08 , s1.MUTS08 , s1.MUCB08 , s1.MUTI09 , s1.MUTS09 
, s1.MUCB05 , s1.MUNA0T , s1.MUTI01 , s1.MUTS01 , s1.MUNA7T , s1.MUEN8T , s1.MUES8T , s1.MUNA8T , s1.MUEN9T , s1.MUES9T 
, s1.MUNA5T , s1.MUEN6T 
, s1.MUES6T , s1.MUNA6T , s1.MUEN7T , s1.MUES7T , s1.MUNA3T , s1.MUEN4T , s1.MUES4T , s1.MUNA4T , s1.MUEN5T , s1.MUES5T , s1.MUNA1T , s1.MUEN2T , s1.MUES2T , s1.MUNA2T 
, s1.MUEN3T , s1.MUES3T , s1.MUTS05 , s1.MUCB01 , s1.MUTI02 , s1.MUTS02 , s1.MUCB02 
, s1.MUTI03 , s1.MUTS03 , s1.MUNA9T , s1.MUEN0T , s1.MUES0T , CASE WHEN s1.CMTLVL IN ( 'I', 'U' ) THEN 'M' ELSE 'D' END AS CMTLVL  , s1.TMSTMP
		FROM AW_STG.genius.ZUMUDF00 s1 INNER JOIN (SELECT MUEDDC ,MAX(TMSTMP) as TMSTMP FROM AW_STG.genius.ZUMUDF00 group by MUEDDC  ) as s2 on s1.MUEDDC = s2.MUEDDC AND s1.tmstmp = s2.TMSTMP ) AS S 
ON (T.MUEDDC = S.MUEDDC)
WHEN MATCHED
THEN UPDATE
	SET 
T.MURTI3 = S.MURTI3 , T.MURST3 = S.MURST3 
, T.MUDAT5 = S.MUDAT5 , T.MUDTI6 = S.MUDTI6 
, T.MUDST6 = S.MUDST6 , T.MUDAT6 = S.MUDAT6 , T.MURTI1 = S.MURTI1 , T.MURST1 = S.MURST1 , T.MUDAT3 = S.MUDAT3 , T.MUDTI4 = S.MUDTI4 , T.MUDST4 = S.MUDST4 , T.MUDAT4 = S.MUDAT4 , T.MUDTI5 = S.MUDTI5 , T.MUDST5 = S.MUDST5 , T.MUDAT1 = S.MUDAT1 , T.MUDTI2 = S.MUDTI2 , T.MUDST2 = S.MUDST2 , T.MUDAT2 = S.MUDAT2 
, T.MUDTI3 = S.MUDTI3 , T.MUDST3 = S.MUDST3 , T.MUCB19 = S.MUCB19 , T.MUTI20 = S.MUTI20 , T.MUTS20 = S.MUTS20 , T.MUCB20 = S.MUCB20 , T.MUDTI1 = S.MUDTI1 , T.MUDST1 = S.MUDST1 , T.MUCB17 = S.MUCB17 , T.MUTI18 = S.MUTI18 , T.MUTS18 = S.MUTS18 , T.MUCB18 = S.MUCB18 , T.MUTI19 = S.MUTI19 , T.MUTS19 = S.MUTS19 
, T.MUCB15 = S.MUCB15 , T.MUTI16 = S.MUTI16 
, T.MUTS16 = S.MUTS16 , T.MUCB16 = S.MUCB16 , T.MUTI17 = S.MUTI17 , T.MUTS17 = S.MUTS17 , T.MUCB13 = S.MUCB13 , T.MUEDDC = S.MUEDDC , T.MUDVSQ = S.MUDVSQ , T.MUVSS1 = S.MUVSS1 , T.MULUCO = S.MULUCO , T.MUEN1T = S.MUEN1T , T.MUES1T = S.MUES1T , T.MUFTA3 = S.MUFTA3 , T.MUFFT4 = S.MUFFT4 
, T.MUFST4 = S.MUFST4 , T.MUFTA4 = S.MUFTA4 , T.MUFTA1 = S.MUFTA1 , T.MUFFT2 = S.MUFFT2 , T.MUFST2 = S.MUFST2 , T.MUFTA2 = S.MUFTA2 , T.MUFFT3 = S.MUFFT3 , T.MUFST3 = S.MUFST3 , T.MURAT5 = S.MURAT5 , T.MURTI6 = S.MURTI6 , T.MURST6 = S.MURST6 , T.MURAT6 = S.MURAT6 
, T.MUFFT1 = S.MUFFT1 , T.MUFST1 = S.MUFST1 , T.MURAT3 = S.MURAT3 , T.MURTI4 = S.MURTI4 , T.MURST4 = S.MURST4 , T.MURAT4 = S.MURAT4 , T.MURTI5 = S.MURTI5 , T.MURST5 = S.MURST5 , T.MURAT1 = S.MURAT1 , T.MURTI2 = S.MURTI2 , T.MURST2 = S.MURST2 , T.MURAT2 = S.MURAT2 , T.MUTI06 = S.MUTI06 
, T.MUTS06 = S.MUTS06 , T.MUCB06 = S.MUCB06 , T.MUTI07 = S.MUTI07 , T.MUTS07 = S.MUTS07 , T.MUCB03 = S.MUCB03 , T.MUTI04 = S.MUTI04 , T.MUTS04 = S.MUTS04 , T.MUCB04 = S.MUCB04 , T.MUTI05 = S.MUTI05 , T.MUTI14 = S.MUTI14 , T.MUTS14 = S.MUTS14 , T.MUCB14 = S.MUCB14 , T.MUTI15 = S.MUTI15 , T.MUTS15 = S.MUTS15 , T.MUCB11 = S.MUCB11 , T.MUTI12 = S.MUTI12 , T.MUTS12 = S.MUTS12 , T.MUCB12 = S.MUCB12 
, T.MUTI13 = S.MUTI13 , T.MUTS13 = S.MUTS13 , T.MUCB09 = S.MUCB09 , T.MUTI10 = S.MUTI10 , T.MUTS10 = S.MUTS10 , T.MUCB10 = S.MUCB10 , T.MUTI11 = S.MUTI11 , T.MUTS11 = S.MUTS11 , T.MUCB07 = S.MUCB07 , T.MUTI08 = S.MUTI08 , T.MUTS08 = S.MUTS08 , T.MUCB08 = S.MUCB08 , T.MUTI09 = S.MUTI09 , T.MUTS09 = S.MUTS09 
, T.MUCB05 = S.MUCB05 , T.MUNA0T = S.MUNA0T , T.MUTI01 = S.MUTI01 , T.MUTS01 = S.MUTS01 , T.MUNA7T = S.MUNA7T , T.MUEN8T = S.MUEN8T , T.MUES8T = S.MUES8T , T.MUNA8T = S.MUNA8T , T.MUEN9T = S.MUEN9T , T.MUES9T = S.MUES9T 
, T.MUNA5T = S.MUNA5T , T.MUEN6T = S.MUEN6T 
, T.MUES6T = S.MUES6T , T.MUNA6T = S.MUNA6T , T.MUEN7T = S.MUEN7T , T.MUES7T = S.MUES7T , T.MUNA3T = S.MUNA3T , T.MUEN4T = S.MUEN4T , T.MUES4T = S.MUES4T , T.MUNA4T = S.MUNA4T , T.MUEN5T = S.MUEN5T , T.MUES5T = S.MUES5T , T.MUNA1T = S.MUNA1T , T.MUEN2T = S.MUEN2T , T.MUES2T = S.MUES2T , T.MUNA2T = S.MUNA2T 
, T.MUEN3T = S.MUEN3T , T.MUES3T = S.MUES3T , T.MUTS05 = S.MUTS05 , T.MUCB01 = S.MUCB01 , T.MUTI02 = S.MUTI02 , T.MUTS02 = S.MUTS02 , T.MUCB02 = S.MUCB02 
, T.MUTI03 = S.MUTI03 , T.MUTS03 = S.MUTS03 , T.MUNA9T = S.MUNA9T , T.MUEN0T = S.MUEN0T , T.MUES0T = S.MUES0T , T.modified_datetime = S.TMSTMP,
T.deleted_from_source = CASE WHEN s.cmtlvl = 'D' THEN 1 ELSE T.deleted_from_source END
WHEN NOT MATCHED BY TARGET 
THEN 
	INSERT 
		(MURTI3 , MURST3 
, MUDAT5 , MUDTI6 
, MUDST6 , MUDAT6 , MURTI1 , MURST1 , MUDAT3 , MUDTI4 , MUDST4 , MUDAT4 , MUDTI5 , MUDST5 , MUDAT1 , MUDTI2 , MUDST2 , MUDAT2 
, MUDTI3 , MUDST3 , MUCB19 , MUTI20 , MUTS20 , MUCB20 , MUDTI1 , MUDST1 , MUCB17 , MUTI18 , MUTS18 , MUCB18 , MUTI19 , MUTS19 
, MUCB15 , MUTI16 
, MUTS16 , MUCB16 , MUTI17 , MUTS17 , MUCB13 , MUEDDC , MUDVSQ , MUVSS1 , MULUCO , MUEN1T , MUES1T , MUFTA3 , MUFFT4 
, MUFST4 , MUFTA4 , MUFTA1 , MUFFT2 , MUFST2 , MUFTA2 , MUFFT3 , MUFST3 , MURAT5 , MURTI6 , MURST6 , MURAT6 
, MUFFT1 , MUFST1 , MURAT3 , MURTI4 , MURST4 , MURAT4 , MURTI5 , MURST5 , MURAT1 , MURTI2 , MURST2 , MURAT2 , MUTI06 
, MUTS06 , MUCB06 , MUTI07 , MUTS07 , MUCB03 , MUTI04 , MUTS04 , MUCB04 , MUTI05 , MUTI14 , MUTS14 , MUCB14 , MUTI15 , MUTS15 , MUCB11 , MUTI12 , MUTS12 , MUCB12 
, MUTI13 , MUTS13 , MUCB09 , MUTI10 , MUTS10 , MUCB10 , MUTI11 , MUTS11 , MUCB07 , MUTI08 , MUTS08 , MUCB08 , MUTI09 , MUTS09 
, MUCB05 , MUNA0T , MUTI01 , MUTS01 , MUNA7T , MUEN8T , MUES8T , MUNA8T , MUEN9T , MUES9T 
, MUNA5T , MUEN6T 
, MUES6T , MUNA6T , MUEN7T , MUES7T , MUNA3T , MUEN4T , MUES4T , MUNA4T , MUEN5T , MUES5T , MUNA1T , MUEN2T , MUES2T , MUNA2T 
, MUEN3T , MUES3T , MUTS05 , MUCB01 , MUTI02 , MUTS02 , MUCB02 
, MUTI03 , MUTS03 , MUNA9T , MUEN0T , MUES0T , TMSTMP)
	VALUES
		(MURTI3 , MURST3 
, MUDAT5 , MUDTI6 
, MUDST6 , MUDAT6 , MURTI1 , MURST1 , MUDAT3 , MUDTI4 , MUDST4 , MUDAT4 , MUDTI5 , MUDST5 , MUDAT1 , MUDTI2 , MUDST2 , MUDAT2 
, MUDTI3 , MUDST3 , MUCB19 , MUTI20 , MUTS20 , MUCB20 , MUDTI1 , MUDST1 , MUCB17 , MUTI18 , MUTS18 , MUCB18 , MUTI19 , MUTS19 
, MUCB15 , MUTI16 
, MUTS16 , MUCB16 , MUTI17 , MUTS17 , MUCB13 , MUEDDC , MUDVSQ , MUVSS1 , MULUCO , MUEN1T , MUES1T , MUFTA3 , MUFFT4 
, MUFST4 , MUFTA4 , MUFTA1 , MUFFT2 , MUFST2 , MUFTA2 , MUFFT3 , MUFST3 , MURAT5 , MURTI6 , MURST6 , MURAT6 
, MUFFT1 , MUFST1 , MURAT3 , MURTI4 , MURST4 , MURAT4 , MURTI5 , MURST5 , MURAT1 , MURTI2 , MURST2 , MURAT2 , MUTI06 
, MUTS06 , MUCB06 , MUTI07 , MUTS07 , MUCB03 , MUTI04 , MUTS04 , MUCB04 , MUTI05 , MUTI14 , MUTS14 , MUCB14 , MUTI15 , MUTS15 , MUCB11 , MUTI12 , MUTS12 , MUCB12 
, MUTI13 , MUTS13 , MUCB09 , MUTI10 , MUTS10 , MUCB10 , MUTI11 , MUTS11 , MUCB07 , MUTI08 , MUTS08 , MUCB08 , MUTI09 , MUTS09 
, MUCB05 , MUNA0T , MUTI01 , MUTS01 , MUNA7T , MUEN8T , MUES8T , MUNA8T , MUEN9T , MUES9T 
, MUNA5T , MUEN6T 
, MUES6T , MUNA6T , MUEN7T , MUES7T , MUNA3T , MUEN4T , MUES4T , MUNA4T , MUEN5T , MUES5T , MUNA1T , MUEN2T , MUES2T , MUNA2T 
, MUEN3T , MUES3T , MUTS05 , MUCB01 , MUTI02 , MUTS02 , MUCB02 
, MUTI03 , MUTS03 , MUNA9T , MUEN0T , MUES0T , S.TMSTMP) ;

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
