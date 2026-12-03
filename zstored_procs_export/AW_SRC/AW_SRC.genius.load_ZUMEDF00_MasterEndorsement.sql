-- Database: AW_SRC
-- Schema: genius
-- Procedure: load_ZUMEDF00_MasterEndorsement

CREATE PROC genius.load_ZUMEDF00_MasterEndorsement

/*
-- Author: 			N Reilly
-- Date:			Sep 25 2011 
-- Description: 	Loads AW_SRC.genius.ZUMEDF00_MasterEndorsement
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
SET @v_process_name = 'load_ZUMEDF00_MasterEndorsement'
SET @v_source_name = 'AW_STG.genius.ZUMEDF00_MasterEndorsement'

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

MERGE AW_SRC.genius.ZUMEDF00_MasterEndorsement AS T
	USING
	( SELECT DISTINCT s1.MEEKDT , s1.MEMAWD , s1.MEINTM , s1.MEEXTM 
, s1.MESRPC , s1.MEDTLU , s1.MEMANU , s1.MEMASE , s1.MEEDNO , s1.MEMATI , s1.MEMAMT , s1.MESSCD , s1.MELMNO , s1.MELMSQ , s1.MEMARW , s1.MEMAPR , s1.MEMACT , s1.MEMANR , s1.MEMARM , s1.MEMARS , s1.MEMAS3 , s1.MEMAS4 , s1.MEMAIO , s1.MEMASK , s1.MEMAAU , s1.MEMAST 
, s1.MEMAP1 , s1.MEMAP2 
, s1.MEMAP3 , s1.MEMAP4 , s1.MEMAS1 , s1.MEMAS2 , s1.MEMA2V , s1.MEMA3W , s1.MEMA3V , s1.MEPCFG , s1.MECNCD , s1.MEMALU , s1.MEMAT1 , s1.MEBLCD , s1.MEMARQ , s1.MEMA1W , s1.MEMA1V 
, s1.MEMA2W , s1.MEMABN , s1.MEMAA1 
, s1.MEMAA2 , s1.MEMAA3 , s1.MECYOR , s1.MEMAC1 , s1.MEMJCD , s1.MEMNCD , s1.MEMAIT , s1.MEPNSN , s1.MEBRNC , s1.MEDPCD , s1.MEPRCO , s1.MEKPSQ 
, s1.MEMAI1 , s1.MEMAI2 , s1.MEPORF , s1.MEMASN , s1.MEMADS , s1.MEMADE , s1.MENRGU , s1.MEICDT , s1.MEUWYR , s1.MEOGIC , s1.MEMAPD , CASE WHEN s1.CMTLVL IN ( 'I', 'U' ) THEN 'M' ELSE 'D' END AS CMTLVL  , s1.TMSTMP
		FROM AW_STG.genius.ZUMEDF00_MasterEndorsement s1 INNER JOIN (SELECT MEMANU , MEMASE , MEEDNO ,MAX(TMSTMP) as TMSTMP FROM AW_STG.genius.ZUMEDF00_MasterEndorsement group by MEMANU , MEMASE , MEEDNO  ) as s2 on s1.MEMANU = s2.MEMANU AND s1.MEMASE = s2.MEMASE AND s1.MEEDNO = s2.MEEDNO AND s1.tmstmp = s2.TMSTMP ) AS S 
ON (T.MEMANU = S.MEMANU AND T.MEMASE = S.MEMASE AND T.MEEDNO = S.MEEDNO)
WHEN MATCHED
THEN UPDATE
	SET 
T.MEEKDT = S.MEEKDT , T.MEMAWD = S.MEMAWD , T.MEINTM = S.MEINTM , T.MEEXTM = S.MEEXTM 
, T.MESRPC = S.MESRPC , T.MEDTLU = S.MEDTLU , T.MEMANU = S.MEMANU , T.MEMASE = S.MEMASE , T.MEEDNO = S.MEEDNO , T.MEMATI = S.MEMATI , T.MEMAMT = S.MEMAMT , T.MESSCD = S.MESSCD , T.MELMNO = S.MELMNO , T.MELMSQ = S.MELMSQ , T.MEMARW = S.MEMARW , T.MEMAPR = S.MEMAPR , T.MEMACT = S.MEMACT , T.MEMANR = S.MEMANR , T.MEMARM = S.MEMARM , T.MEMARS = S.MEMARS , T.MEMAS3 = S.MEMAS3 , T.MEMAS4 = S.MEMAS4 , T.MEMAIO = S.MEMAIO , T.MEMASK = S.MEMASK , T.MEMAAU = S.MEMAAU , T.MEMAST = S.MEMAST 
, T.MEMAP1 = S.MEMAP1 , T.MEMAP2 = S.MEMAP2 
, T.MEMAP3 = S.MEMAP3 , T.MEMAP4 = S.MEMAP4 , T.MEMAS1 = S.MEMAS1 , T.MEMAS2 = S.MEMAS2 , T.MEMA2V = S.MEMA2V , T.MEMA3W = S.MEMA3W , T.MEMA3V = S.MEMA3V , T.MEPCFG = S.MEPCFG , T.MECNCD = S.MECNCD , T.MEMALU = S.MEMALU , T.MEMAT1 = S.MEMAT1 , T.MEBLCD = S.MEBLCD , T.MEMARQ = S.MEMARQ , T.MEMA1W = S.MEMA1W , T.MEMA1V = S.MEMA1V 
, T.MEMA2W = S.MEMA2W , T.MEMABN = S.MEMABN , T.MEMAA1 = S.MEMAA1 
, T.MEMAA2 = S.MEMAA2 , T.MEMAA3 = S.MEMAA3 , T.MECYOR = S.MECYOR , T.MEMAC1 = S.MEMAC1 , T.MEMJCD = S.MEMJCD , T.MEMNCD = S.MEMNCD , T.MEMAIT = S.MEMAIT , T.MEPNSN = S.MEPNSN , T.MEBRNC = S.MEBRNC , T.MEDPCD = S.MEDPCD , T.MEPRCO = S.MEPRCO , T.MEKPSQ = S.MEKPSQ 
, T.MEMAI1 = S.MEMAI1 , T.MEMAI2 = S.MEMAI2 , T.MEPORF = S.MEPORF , T.MEMASN = S.MEMASN , T.MEMADS = S.MEMADS , T.MEMADE = S.MEMADE , T.MENRGU = S.MENRGU , T.MEICDT = S.MEICDT , T.MEUWYR = S.MEUWYR , T.MEOGIC = S.MEOGIC , T.MEMAPD = S.MEMAPD , T.modified_datetime = S.TMSTMP,
T.deleted_from_source = CASE WHEN s.cmtlvl = 'D' THEN 1 ELSE T.deleted_from_source END
WHEN NOT MATCHED BY TARGET 
THEN 
	INSERT 
		(MEEKDT , MEMAWD , MEINTM , MEEXTM 
, MESRPC , MEDTLU , MEMANU , MEMASE , MEEDNO , MEMATI , MEMAMT , MESSCD , MELMNO , MELMSQ , MEMARW , MEMAPR , MEMACT , MEMANR , MEMARM , MEMARS , MEMAS3 , MEMAS4 , MEMAIO , MEMASK , MEMAAU , MEMAST 
, MEMAP1 , MEMAP2 
, MEMAP3 , MEMAP4 , MEMAS1 , MEMAS2 , MEMA2V , MEMA3W , MEMA3V , MEPCFG , MECNCD , MEMALU , MEMAT1 , MEBLCD , MEMARQ , MEMA1W , MEMA1V 
, MEMA2W , MEMABN , MEMAA1 
, MEMAA2 , MEMAA3 , MECYOR , MEMAC1 , MEMJCD , MEMNCD , MEMAIT , MEPNSN , MEBRNC , MEDPCD , MEPRCO , MEKPSQ 
, MEMAI1 , MEMAI2 , MEPORF , MEMASN , MEMADS , MEMADE , MENRGU , MEICDT , MEUWYR , MEOGIC , MEMAPD , TMSTMP)
	VALUES
		(MEEKDT , MEMAWD , MEINTM , MEEXTM 
, MESRPC , MEDTLU , MEMANU , MEMASE , MEEDNO , MEMATI , MEMAMT , MESSCD , MELMNO , MELMSQ , MEMARW , MEMAPR , MEMACT , MEMANR , MEMARM , MEMARS , MEMAS3 , MEMAS4 , MEMAIO , MEMASK , MEMAAU , MEMAST 
, MEMAP1 , MEMAP2 
, MEMAP3 , MEMAP4 , MEMAS1 , MEMAS2 , MEMA2V , MEMA3W , MEMA3V , MEPCFG , MECNCD , MEMALU , MEMAT1 , MEBLCD , MEMARQ , MEMA1W , MEMA1V 
, MEMA2W , MEMABN , MEMAA1 
, MEMAA2 , MEMAA3 , MECYOR , MEMAC1 , MEMJCD , MEMNCD , MEMAIT , MEPNSN , MEBRNC , MEDPCD , MEPRCO , MEKPSQ 
, MEMAI1 , MEMAI2 , MEPORF , MEMASN , MEMADS , MEMADE , MENRGU , MEICDT , MEUWYR , MEOGIC , MEMAPD , S.TMSTMP) ;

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
