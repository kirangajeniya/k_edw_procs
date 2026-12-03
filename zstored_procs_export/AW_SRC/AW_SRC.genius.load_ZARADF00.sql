-- Database: AW_SRC
-- Schema: genius
-- Procedure: load_ZARADF00

CREATE PROC genius.load_ZARADF00

/*
-- Author: 			N Reilly
-- Date:			Sep 25 2011 
-- Description: 	Loads AW_SRC.genius.ZARADF00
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
SET @v_process_name = 'load_ZARADF00'
SET @v_source_name = 'AW_STG.genius.ZARADF00'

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

MERGE AW_SRC.genius.ZARADF00 AS T
	USING
	( SELECT DISTINCT s1.RATAJA , s1.RATAJB , s1.RAOOCD , s1.RAMPNB , s1.RATAKA , s1.RAG0PD , s1.RAADCD , s1.RATANG , s1.RATANJ , s1.RATANK , s1.RATALC , s1.RAFANO , s1.RAFBCD , s1.RAF3CD 
, s1.RATALS , s1.RANRGU 
, s1.RATAND , s1.RATAJC , s1.RATAJD , s1.RATAJE , s1.RATAJF , s1.RAMANU , s1.RAMASE 
, s1.RATAPH , s1.RATAPI , s1.RATAPJ , s1.RAPRT1 , s1.RAPRT2 , s1.RATAPB , s1.RATAPC , s1.RATAPD , s1.RATAPE 
, s1.RATAPF , s1.RATAPG , s1.RAG0AN , s1.RARWCD , s1.RATANF 
, s1.RATANH , s1.RATANI , s1.RATAPA , s1.RATANC , s1.RAOQCD , s1.RAB323 , s1.RABNZB , s1.RAG0PY , s1.RATAOM , s1.RATALV , s1.RATALW , s1.RATALX , s1.RATALY , s1.RATALZ , s1.RATANA , s1.RAEDNO , s1.RACNCD , s1.RATANE , s1.RATAKB , s1.RATALT , s1.RATALU , CASE WHEN s1.CMTLVL IN ( 'I', 'U' ) THEN 'M' ELSE 'D' END AS CMTLVL  , s1.TMSTMP
		FROM AW_STG.genius.ZARADF00 s1 INNER JOIN (SELECT RATAJA ,MAX(TMSTMP) as TMSTMP FROM AW_STG.genius.ZARADF00 group by RATAJA  ) as s2 on s1.RATAJA = s2.RATAJA AND s1.tmstmp = s2.TMSTMP ) AS S 
ON (T.RATAJA = S.RATAJA)
WHEN MATCHED
THEN UPDATE
	SET 
T.RATAJA = S.RATAJA , T.RATAJB = S.RATAJB , T.RAOOCD = S.RAOOCD , T.RAMPNB = S.RAMPNB , T.RATAKA = S.RATAKA , T.RAG0PD = S.RAG0PD , T.RAADCD = S.RAADCD , T.RATANG = S.RATANG , T.RATANJ = S.RATANJ , T.RATANK = S.RATANK , T.RATALC = S.RATALC , T.RAFANO = S.RAFANO , T.RAFBCD = S.RAFBCD , T.RAF3CD = S.RAF3CD 
, T.RATALS = S.RATALS , T.RANRGU = S.RANRGU 
, T.RATAND = S.RATAND , T.RATAJC = S.RATAJC , T.RATAJD = S.RATAJD , T.RATAJE = S.RATAJE , T.RATAJF = S.RATAJF , T.RAMANU = S.RAMANU , T.RAMASE = S.RAMASE 
, T.RATAPH = S.RATAPH , T.RATAPI = S.RATAPI , T.RATAPJ = S.RATAPJ , T.RAPRT1 = S.RAPRT1 , T.RAPRT2 = S.RAPRT2 , T.RATAPB = S.RATAPB , T.RATAPC = S.RATAPC , T.RATAPD = S.RATAPD , T.RATAPE = S.RATAPE 
, T.RATAPF = S.RATAPF , T.RATAPG = S.RATAPG , T.RAG0AN = S.RAG0AN , T.RARWCD = S.RARWCD , T.RATANF = S.RATANF 
, T.RATANH = S.RATANH , T.RATANI = S.RATANI , T.RATAPA = S.RATAPA , T.RATANC = S.RATANC , T.RAOQCD = S.RAOQCD , T.RAB323 = S.RAB323 , T.RABNZB = S.RABNZB , T.RAG0PY = S.RAG0PY , T.RATAOM = S.RATAOM , T.RATALV = S.RATALV , T.RATALW = S.RATALW , T.RATALX = S.RATALX , T.RATALY = S.RATALY , T.RATALZ = S.RATALZ , T.RATANA = S.RATANA , T.RAEDNO = S.RAEDNO , T.RACNCD = S.RACNCD , T.RATANE = S.RATANE , T.RATAKB = S.RATAKB , T.RATALT = S.RATALT , T.RATALU = S.RATALU , T.modified_datetime = S.TMSTMP,
T.deleted_from_source = CASE WHEN s.cmtlvl = 'D' THEN 1 ELSE T.deleted_from_source END
WHEN NOT MATCHED BY TARGET 
THEN 
	INSERT 
		(RATAJA , RATAJB , RAOOCD , RAMPNB , RATAKA , RAG0PD , RAADCD , RATANG , RATANJ , RATANK , RATALC , RAFANO , RAFBCD , RAF3CD 
, RATALS , RANRGU 
, RATAND , RATAJC , RATAJD , RATAJE , RATAJF , RAMANU , RAMASE 
, RATAPH , RATAPI , RATAPJ , RAPRT1 , RAPRT2 , RATAPB , RATAPC , RATAPD , RATAPE 
, RATAPF , RATAPG , RAG0AN , RARWCD , RATANF 
, RATANH , RATANI , RATAPA , RATANC , RAOQCD , RAB323 , RABNZB , RAG0PY , RATAOM , RATALV , RATALW , RATALX , RATALY , RATALZ , RATANA , RAEDNO , RACNCD , RATANE , RATAKB , RATALT , RATALU , TMSTMP)
	VALUES
		(RATAJA , RATAJB , RAOOCD , RAMPNB , RATAKA , RAG0PD , RAADCD , RATANG , RATANJ , RATANK , RATALC , RAFANO , RAFBCD , RAF3CD 
, RATALS , RANRGU 
, RATAND , RATAJC , RATAJD , RATAJE , RATAJF , RAMANU , RAMASE 
, RATAPH , RATAPI , RATAPJ , RAPRT1 , RAPRT2 , RATAPB , RATAPC , RATAPD , RATAPE 
, RATAPF , RATAPG , RAG0AN , RARWCD , RATANF 
, RATANH , RATANI , RATAPA , RATANC , RAOQCD , RAB323 , RABNZB , RAG0PY , RATAOM , RATALV , RATALW , RATALX , RATALY , RATALZ , RATANA , RAEDNO , RACNCD , RATANE , RATAKB , RATALT , RATALU , S.TMSTMP) ;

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
