-- Database: AW_SRC
-- Schema: genius
-- Procedure: load_ZSE3DF00_StatisticsAmount


--EXEC genius.load_ZSE3DF00_StatisticsAmount

CREATE PROCEDURE genius.load_ZSE3DF00_StatisticsAmount
AS

	/*****************************************************************************
	**		Name:	genius.load_ZSE3DF00_StatisticsAmount
	**		Desc:	Merges AW_STG.genius.ZSE3DF00_StatisticsAmount
	**          into AW_SRC.genius.ZSE3DF00_StatisticsAmount.
	**          This proc runs as part of the real time Genius load.
  **
	**
	**		Date:	     	Author:			       Description:
	**		----------	------------	     ---------------------------------------
  **		09/25/2011	Neil Reilly        Initial version.
  **		03/08/2016	Robert Mc Gonigle  Delete any inactive transactions.
	**                                   AccuRev 1992. INC0270159, CCB #6445.
	******************************************************************************/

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
SET @v_process_name = 'load_ZSE3DF00_StatisticsAmount'
SET @v_source_name = 'AW_STG.genius.ZSE3DF00_StatisticsAmount'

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

MERGE AW_SRC.genius.ZSE3DF00_StatisticsAmount AS T
	USING
	( SELECT DISTINCT s1.E3E3F2 , s1.E3E3F3 , s1.E3E3F4 , s1.E3E3F5 , s1.E3E3F6 
, s1.E3E3F7 , s1.E3E3F8 , s1.E3E0CD , s1.E3E2CD , s1.E3E3CD , s1.E3E6CD , s1.E3SPSP , s1.E3E4CD , s1.E3E3TG 
, s1.E3E3A1 , s1.E3E3A2 , s1.E3E3A3 , s1.E3GPMT , s1.E3SPPN , s1.E3AMCD , s1.E3E3SF , s1.E3E3F1 , CASE WHEN s1.CMTLVL IN ( 'I', 'U' ) THEN 'M' ELSE 'D' END AS CMTLVL  , s1.TMSTMP
		FROM AW_STG.genius.ZSE3DF00_StatisticsAmount s1 INNER JOIN (SELECT E3E0CD , E3E2CD , E3E3CD ,MAX(TMSTMP) as TMSTMP FROM AW_STG.genius.ZSE3DF00_StatisticsAmount group by E3E0CD , E3E2CD , E3E3CD  ) as s2 on s1.E3E0CD = s2.E3E0CD AND s1.E3E2CD = s2.E3E2CD AND s1.E3E3CD = s2.E3E3CD AND s1.tmstmp = s2.TMSTMP ) AS S 
ON (T.E3E0CD = S.E3E0CD AND T.E3E2CD = S.E3E2CD AND T.E3E3CD = S.E3E3CD)
WHEN MATCHED
THEN UPDATE
	SET 
T.E3E3F2 = S.E3E3F2 , T.E3E3F3 = S.E3E3F3 , T.E3E3F4 = S.E3E3F4 , T.E3E3F5 = S.E3E3F5 , T.E3E3F6 = S.E3E3F6 
, T.E3E3F7 = S.E3E3F7 , T.E3E3F8 = S.E3E3F8 , T.E3E0CD = S.E3E0CD , T.E3E2CD = S.E3E2CD , T.E3E3CD = S.E3E3CD , T.E3E6CD = S.E3E6CD , T.E3SPSP = S.E3SPSP , T.E3E4CD = S.E3E4CD , T.E3E3TG = S.E3E3TG 
, T.E3E3A1 = S.E3E3A1 , T.E3E3A2 = S.E3E3A2 , T.E3E3A3 = S.E3E3A3 , T.E3GPMT = S.E3GPMT , T.E3SPPN = S.E3SPPN , T.E3AMCD = S.E3AMCD , T.E3E3SF = S.E3E3SF , T.E3E3F1 = S.E3E3F1 , T.modified_datetime = S.TMSTMP,
T.deleted_from_source = CASE WHEN s.cmtlvl = 'D' THEN 1 ELSE T.deleted_from_source END
WHEN NOT MATCHED BY TARGET 
THEN 
	INSERT 
		(E3E3F2 , E3E3F3 , E3E3F4 , E3E3F5 , E3E3F6 
, E3E3F7 , E3E3F8 , E3E0CD , E3E2CD , E3E3CD , E3E6CD , E3SPSP , E3E4CD , E3E3TG 
, E3E3A1 , E3E3A2 , E3E3A3 , E3GPMT , E3SPPN , E3AMCD , E3E3SF , E3E3F1 , TMSTMP)
	VALUES
		(E3E3F2 , E3E3F3 , E3E3F4 , E3E3F5 , E3E3F6 
, E3E3F7 , E3E3F8 , E3E0CD , E3E2CD , E3E3CD , E3E6CD , E3SPSP , E3E4CD , E3E3TG 
, E3E3A1 , E3E3A2 , E3E3A3 , E3GPMT , E3SPPN , E3AMCD , E3E3SF , E3E3F1 , S.TMSTMP) ;

/*Collect values for the etl_contoller:*/
SET @v_rows_processed = ROWCOUNT_BIG()
SET @v_last_processed_event_id = ISNULL(SCOPE_IDENTITY(),@v_last_processed_event_id )

SET @v_process_end_datetime = CURRENT_TIMESTAMP

SELECT  @v_max_event_id = ISNULL(@v_last_processed_event_id,
	@v_max_event_id)

--Delete any inactive transactions
DELETE FROM AW_SRC.genius.ZSE3DF00_StatisticsAmount
WHERE E3E3F1 = '2' 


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

