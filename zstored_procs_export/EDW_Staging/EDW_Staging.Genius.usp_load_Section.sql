-- Database: EDW_Staging
-- Schema: Genius
-- Procedure: usp_load_Section


CREATE   PROCEDURE  [Genius].[usp_load_Section]
AS

/*************************************************************************************************
**		Date:		    Author:					Description:
**		----------	------------	---------------------------------------
**		04/29/2020	RMG           Created the stored proc
**								
**************************************************************************************************/
    SET NOCOUNT ON;
	
    DECLARE @vs_process_name VARCHAR(100) ,
        @vn_last_processed_event_id BIGINT ,
        @vn_max_event_id BIGINT ,
        @vdt_process_start_datetime DATETIME ,
        @vdt_process_end_datetime DATETIME ,
        @vn_rows_processed BIGINT ,
        @vdt_data_datetime DATETIME ,
        @vs_user_message VARCHAR(8000) ,
        @vn_error INT ,
        @vn_error_severity INT ,
        @vn_error_state INT ,
        @vs_object_name VARCHAR(50);

    SET @vn_error = 0;
    SET @vs_process_name = OBJECT_SCHEMA_NAME(@@PROCID) + '.'
        + OBJECT_NAME(@@PROCID);
    SET @vn_rows_processed = 0;
    SET @vdt_process_start_datetime = CURRENT_TIMESTAMP;

    BEGIN TRY 

    DECLARE @source_key TINYINT;
    SELECT  @source_key = source_key
    FROM    Insight.dbo.sources
    WHERE   source_name = 'genius';

---------------------------------------------------------------------
---  START StgSection_CDC DFT
---------------------------------------------------------------------

--the original UNIONed queries were slow so were re-engineered for performance

IF EXISTS ( SELECT  *
            FROM    tempdb.dbo.sysobjects
            WHERE   id = OBJECT_ID('tempdb.dbo.##Section') )
    DROP TABLE ##Section;

SELECT  DISTINCT
        T1.SectionCode ,
        T2.REREDS ,
        T3.Kalido_TransactionDateTime ,
        SKMANU ,
        SKMASE ,
        SKRKRS ,
        LAYER_CD ,
        SKRECD ,
        EDW_Staging.dbo.udfReplaceNullsSpacesAndTrim(SKSKTL, 'Uncoded') AS SectionName ,
        EDW_Staging.dbo.udfStringDecode(SKSKMS,
                                        '|0=Previous|1=Current|2=Cancelled|') AS SectionStatus ,
        SKSKDS
INTO    ##Section
FROM    ( SELECT    RTRIM(CASE WHEN ZUSK.SKSXCD <> '*BK'
                               THEN ZUSK.SKMANU + ZUSK.SKMASE + ZUSK.SKRKRS
                                    + ZUSK.SKSXCD
                               ELSE ZUSK.SKMANU + ZUSK.SKMASE + ZUSK.SKRKRS
                          END) AS SectionCode ,
                    ZUSK.SKMANU ,
                    ZUSK.SKMASE ,
                    ZUSK.SKRKRS ,
                    CASE WHEN ZUSK.SKSXCD <> '*BK' THEN ZUSK.SKSXCD
                         ELSE ''
                    END AS LAYER_CD ,
                    ZUSK.SKRECD ,
                    ZUSK.SKSKTL ,
                    ZUSK.SKSKMS ,
                    ZUSK.SKSKDS
          FROM      src_genius_db.dbo.ZUSKDF00_Section ZUSK
          WHERE     SKMANU + SKMASE IN (
                    SELECT  MEMANU + MEMASE
                    FROM    EDW_Staging.Genius.MAP_POLICY_CDC )
          UNION ALL
          SELECT    RTRIM(CASE WHEN ZUSK.SKSXCD <> '*BK'
                               THEN ZUSK.SKMANU + ZUSK.SKMASE + ZUSK.SKRKRS
                                    + ZUSK.SKSXCD
                               ELSE ZUSK.SKMANU + ZUSK.SKMASE + ZUSK.SKRKRS
                          END) AS SectionCode ,
                    ZUSK.SKMANU ,
                    ZUSK.SKMASE ,
                    ZUSK.SKRKRS ,
                    CASE WHEN ZUSK.SKSXCD <> '*BK' THEN ZUSK.SKSXCD
                         ELSE ''
                    END AS LAYER_CD ,
                    ZUSK.SKRECD ,
                    ZUSK.SKSKTL ,
                    ZUSK.SKSKMS ,
                    ZUSK.SKSKDS
          FROM      src_genius_db.dbo.ZUSKDF00_Section ZUSK
          WHERE     RTRIM(CASE WHEN ZUSK.SKSXCD <> '*BK'
                               THEN ZUSK.SKMANU + ZUSK.SKMASE + ZUSK.SKRKRS
                                    + ZUSK.SKSXCD
                               ELSE ZUSK.SKMANU + ZUSK.SKMASE + ZUSK.SKRKRS
                          END)
COLLATE SQL_Latin1_General_CP1_CI_AS NOT IN (
                    SELECT DISTINCT
                            PLCY_SECT_CD
                    --FROM    EDW_PREPROD.dbo.ATT_PLCY_SECT 
                    from edw_preprod.cognos.ATT_PLCY_SECT WHERE source_key = 2
                    AND end_date = '9999-12-31 00:00:00.000')
        ) T1
        LEFT OUTER JOIN src_genius_db.dbo.ZHREDF00_SectionType T2 ON T1.SKRECD = T2.RERECD
        LEFT OUTER  JOIN EDW_Staging.Genius.Policy T3 ON T1.SKMANU + T1.SKMASE = T3.PolicyCode

--ENSURE NO RI SECTIONS ARE INCLUDED!!
DELETE FROM ##Section
WHERE SKMANU + SKMASE
 IN (
 SELECT DISTINCT ZUMA.MAMANU + ZUMA.MAMASE COLLATE DATABASE_DEFAULT PLCY_CD
                               FROM     SRC_GENIUS_DB.dbo.ZUMADF00_Master ZUMA
                               JOIN SRC_GENIUS_DB.dbo.ZUMEDF00_MasterEndorsement ZUME
                               ON ZUMA.MAMANU = ZUME.MEMANU 
			       AND ZUMA.MAMASE = ZUME.MEMASE 
                               WHERE ZUME.MEMAIO != 1 -- InwardOutwardCode - 1 is direct - we don't want RI records
)

------------------------------------------------------------------------
---  END StgSection_CDC DFT
------------------------------------------------------------------------

------------------------------------------------------------------------
--- START LOAD OF Section table

        BEGIN TRANSACTION; 

        TRUNCATE TABLE EDW_Staging.genius.Section

INSERT INTO EDW_Staging.genius.Section (
PolicyCode
, SectionCode
, SectionName
, SectionStatus
, SectionType
, SectionStartDate
, source_key)

SELECT
CAST((TRIM(SKMANU) + TRIM(SKMASE)) AS VARCHAR(200)) AS PolicyCode
, CAST(SectionCode AS VARCHAR(200)) AS SectionCode
, CAST(SectionName AS VARCHAR(200)) AS SectionName
, CAST(SectionStatus AS VARCHAR(200)) AS SectionStatus
, CAST(TRIM(REREDS) AS VARCHAR(200)) AS SectionType
, CAST(TRIM(Kalido_TransactionDateTime) AS VARCHAR(200)) AS SectionStartDate
, @source_key AS source_key
FROM ##Section

------------------------------------------------------------------------------------------		
    --DELETE FROM [genius].Section WHERE PolicyCode != 804123001  -- DEBUG

		SELECT @vn_rows_processed = COUNT(*) FROM [genius].Section
	

		/*Gather info for etl_controller*/
			
        SET @vn_last_processed_event_id = SCOPE_IDENTITY();
        SET @vdt_process_end_datetime = CURRENT_TIMESTAMP;
        SELECT  @vn_max_event_id = ISNULL(@vn_last_processed_event_id,
                                          @vn_max_event_id);
                                         
        SELECT  @vdt_data_datetime = ( SELECT   sql_date
                                       FROM     ETL.dbo.day
                                       WHERE    today = 1
                                     );    

		/*Update etl_controller:*/
                       
        EXEC ETL.dbo.update_etl_controller @ps_process_name = @vs_process_name,
            @pn_rows_processed = @vn_rows_processed,
            @pdt_data_datetime = @vdt_data_datetime,
            @pdt_process_start_datetime = @vdt_process_start_datetime,
            @pdt_process_end_datetime = @vdt_process_end_datetime,
            @pn_error_number = @vn_error, @ps_comment = NULL,
            @pn_max_processed_event_id = @vn_max_event_id;						
						
        COMMIT TRANSACTION; 

    END TRY

  BEGIN CATCH
        
        IF @@TRANCOUNT > 0
            BEGIN
                ROLLBACK TRANSACTION;
            END;

        SET @vdt_process_end_datetime = CURRENT_TIMESTAMP;

        SET @vs_user_message = 'Error: Loading table_name between '
            + CAST(@vn_last_processed_event_id + 1 AS VARCHAR) + ' and '
            + CAST(@vn_max_event_id AS VARCHAR) + '.';

		/*Update etl_controller:*/

        EXEC ETL.dbo.update_etl_controller @ps_process_name = @vs_process_name,
            @pn_rows_processed = @vn_rows_processed,
            @pdt_process_start_datetime = @vdt_process_start_datetime,
            @pdt_data_datetime = @vdt_data_datetime,
            @pdt_process_end_datetime = @vdt_process_end_datetime,
            @pn_error_number = @vn_error, @ps_comment = @vs_user_message,
            @pn_max_processed_event_id = @vn_max_event_id;
            
		/*Log error in error_log table */

        EXEC ETL.dbo.insert_error_log @process_name = @vs_process_name,
            @object_name = @vs_object_name, @user_message = @vs_user_message,
            @status = 0, @remedy = 'Contact EDW team';

		/*Raise error to SQL Agent*/

        SET @vs_user_message = ERROR_MESSAGE();
        SET @vn_error_severity = ERROR_SEVERITY();
        SET @vn_error_state = ERROR_STATE();

        RAISERROR ( @vs_user_message, @vn_error_severity, @vn_error_state );


    END CATCH;	
	

