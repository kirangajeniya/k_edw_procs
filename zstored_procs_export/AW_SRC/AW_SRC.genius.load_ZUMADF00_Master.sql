-- Database: AW_SRC
-- Schema: genius
-- Procedure: load_ZUMADF00_Master

CREATE PROC genius.load_ZUMADF00_Master

/*
-- Author: 			N Reilly
-- Date:			Sep 25 2011 
-- Description: 	Loads AW_SRC.genius.ZUMADF00_Master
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
SET @v_process_name = 'load_ZUMADF00_Master'
SET @v_source_name = 'AW_STG.genius.ZUMADF00_Master'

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

MERGE AW_SRC.genius.ZUMADF00_Master AS T
	USING
	( SELECT DISTINCT s1.MAMAPC , s1.MALMSQ , s1.MAMAEO , s1.MSTR_MAPORF , s1.MAMAPR , s1.MAMACT , s1.MAMANR , s1.MAMARM , s1.MAMARS , s1.MALMNO , s1.MAMAS4 , s1.MAMAIO , s1.MAMASK , s1.MAMAAU , s1.MAMAST , s1.MAMARW 
, s1.MAMAP2 , s1.MAMAP3 
, s1.MAMAP4 , s1.MAMAS1 , s1.MAMAS2 , s1.MAMAS3 , s1.MAMA3W , s1.MAMA3V , s1.MAMADS , s1.MAMADE , s1.MAMANG , s1.MAICDT , s1.MAUWYR , s1.MAOGIC , s1.MAEKDT , s1.MAMAWD , s1.MAINTM , s1.MAEXTM , s1.MASRPC , s1.MADTLU , s1.MAMANU , s1.MAMASE , s1.MAMATI , s1.MAMAMT , s1.MASSCD , s1.MAPCFG , s1.MACNCD , s1.MAMALU , s1.MAMAP1 , s1.MABLCD , s1.MAMARQ , s1.MAMA1W , s1.MAMA1V , s1.MAMA2W 
, s1.MAMA2V , s1.MAMAA1 , s1.MAMAA2 
, s1.MAMAA3 , s1.MACYOR , s1.MAMAC1 , s1.MAMAT1 , s1.MAMNCD , s1.MAMAIT , s1.MAPNSN , s1.MABRNC , s1.MADPCD , s1.MAMAI2 , s1.MAPORF 
, s1.MAMASN , s1.MAMJCD , s1.MAMABN , s1.MAMAPS , s1.MAMAI1 
, CASE WHEN s1.CMTLVL IN ( 'I', 'U' ) THEN 'M' ELSE 'D' END AS CMTLVL  , s1.TMSTMP
		FROM AW_STG.genius.ZUMADF00_Master s1 INNER JOIN (SELECT MAMANU , MAMASE ,MAX(TMSTMP) as TMSTMP FROM AW_STG.genius.ZUMADF00_Master group by MAMANU , MAMASE  ) as s2 on s1.MAMANU = s2.MAMANU AND s1.MAMASE = s2.MAMASE AND s1.tmstmp = s2.TMSTMP ) AS S 
ON (T.MAMANU = S.MAMANU AND T.MAMASE = S.MAMASE)
WHEN MATCHED
THEN UPDATE
	SET 
T.MAMAPC = S.MAMAPC , T.MALMSQ = S.MALMSQ , T.MAMAEO = S.MAMAEO , T.MSTR_MAPORF = S.MSTR_MAPORF , T.MAMAPR = S.MAMAPR , T.MAMACT = S.MAMACT , T.MAMANR = S.MAMANR , T.MAMARM = S.MAMARM , T.MAMARS = S.MAMARS , T.MALMNO = S.MALMNO , T.MAMAS4 = S.MAMAS4 , T.MAMAIO = S.MAMAIO , T.MAMASK = S.MAMASK , T.MAMAAU = S.MAMAAU , T.MAMAST = S.MAMAST , T.MAMARW = S.MAMARW 
, T.MAMAP2 = S.MAMAP2 , T.MAMAP3 = S.MAMAP3 
, T.MAMAP4 = S.MAMAP4 , T.MAMAS1 = S.MAMAS1 , T.MAMAS2 = S.MAMAS2 , T.MAMAS3 = S.MAMAS3 , T.MAMA3W = S.MAMA3W , T.MAMA3V = S.MAMA3V , T.MAMADS = S.MAMADS , T.MAMADE = S.MAMADE , T.MAMANG = S.MAMANG , T.MAICDT = S.MAICDT , T.MAUWYR = S.MAUWYR , T.MAOGIC = S.MAOGIC , T.MAEKDT = S.MAEKDT , T.MAMAWD = S.MAMAWD , T.MAINTM = S.MAINTM , T.MAEXTM = S.MAEXTM , T.MASRPC = S.MASRPC , T.MADTLU = S.MADTLU , T.MAMANU = S.MAMANU , T.MAMASE = S.MAMASE , T.MAMATI = S.MAMATI , T.MAMAMT = S.MAMAMT , T.MASSCD = S.MASSCD , T.MAPCFG = S.MAPCFG , T.MACNCD = S.MACNCD , T.MAMALU = S.MAMALU , T.MAMAP1 = S.MAMAP1 , T.MABLCD = S.MABLCD , T.MAMARQ = S.MAMARQ , T.MAMA1W = S.MAMA1W , T.MAMA1V = S.MAMA1V , T.MAMA2W = S.MAMA2W 
, T.MAMA2V = S.MAMA2V , T.MAMAA1 = S.MAMAA1 , T.MAMAA2 = S.MAMAA2 
, T.MAMAA3 = S.MAMAA3 , T.MACYOR = S.MACYOR , T.MAMAC1 = S.MAMAC1 , T.MAMAT1 = S.MAMAT1 , T.MAMNCD = S.MAMNCD , T.MAMAIT = S.MAMAIT , T.MAPNSN = S.MAPNSN , T.MABRNC = S.MABRNC , T.MADPCD = S.MADPCD , T.MAMAI2 = S.MAMAI2 , T.MAPORF = S.MAPORF 
, T.MAMASN = S.MAMASN , T.MAMJCD = S.MAMJCD , T.MAMABN = S.MAMABN , T.MAMAPS = S.MAMAPS , T.MAMAI1 = S.MAMAI1 
, T.modified_datetime = S.TMSTMP,
T.deleted_from_source = CASE WHEN s.cmtlvl = 'D' THEN 1 ELSE T.deleted_from_source END
WHEN NOT MATCHED BY TARGET 
THEN 
	INSERT 
		(MAMAPC , MALMSQ , MAMAEO , MSTR_MAPORF , MAMAPR , MAMACT , MAMANR , MAMARM , MAMARS , MALMNO , MAMAS4 , MAMAIO , MAMASK , MAMAAU , MAMAST , MAMARW 
, MAMAP2 , MAMAP3 
, MAMAP4 , MAMAS1 , MAMAS2 , MAMAS3 , MAMA3W , MAMA3V , MAMADS , MAMADE , MAMANG , MAICDT , MAUWYR , MAOGIC , MAEKDT , MAMAWD , MAINTM , MAEXTM , MASRPC , MADTLU , MAMANU , MAMASE , MAMATI , MAMAMT , MASSCD , MAPCFG , MACNCD , MAMALU , MAMAP1 , MABLCD , MAMARQ , MAMA1W , MAMA1V , MAMA2W 
, MAMA2V , MAMAA1 , MAMAA2 
, MAMAA3 , MACYOR , MAMAC1 , MAMAT1 , MAMNCD , MAMAIT , MAPNSN , MABRNC , MADPCD , MAMAI2 , MAPORF 
, MAMASN , MAMJCD , MAMABN , MAMAPS , MAMAI1 
, TMSTMP)
	VALUES
		(MAMAPC , MALMSQ , MAMAEO , MSTR_MAPORF , MAMAPR , MAMACT , MAMANR , MAMARM , MAMARS , MALMNO , MAMAS4 , MAMAIO , MAMASK , MAMAAU , MAMAST , MAMARW 
, MAMAP2 , MAMAP3 
, MAMAP4 , MAMAS1 , MAMAS2 , MAMAS3 , MAMA3W , MAMA3V , MAMADS , MAMADE , MAMANG , MAICDT , MAUWYR , MAOGIC , MAEKDT , MAMAWD , MAINTM , MAEXTM , MASRPC , MADTLU , MAMANU , MAMASE , MAMATI , MAMAMT , MASSCD , MAPCFG , MACNCD , MAMALU , MAMAP1 , MABLCD , MAMARQ , MAMA1W , MAMA1V , MAMA2W 
, MAMA2V , MAMAA1 , MAMAA2 
, MAMAA3 , MACYOR , MAMAC1 , MAMAT1 , MAMNCD , MAMAIT , MAPNSN , MABRNC , MADPCD , MAMAI2 , MAPORF 
, MAMASN , MAMJCD , MAMABN , MAMAPS , MAMAI1 
, S.TMSTMP) ;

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
