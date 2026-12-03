-- Database: EDW_Staging
-- Schema: Genius
-- Procedure: usp_load_Narrative


-- EXEC EDW_Staging.[Genius].[usp_load_Narrative]

CREATE   PROCEDURE  [Genius].[usp_load_Narrative]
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

        BEGIN TRANSACTION; 

          DECLARE @vdt_partition_date DATETIME
		      SELECT  @vdt_partition_date = current_partition_date
		      FROM    EDW_PREPROD.dbo.partition_manager
		      WHERE   table_name = 'ALL'

		TRUNCATE TABLE [genius].[Narrative]
		
		;WITH CTE_TEXT AS
		(
			SELECT 
				NarrativeGroupCode,
				LTRIM(replace(replace(replace(replace(REPLACE(isnull(case SUBSTRING(narText,1,2000) when  '.   ' then 'Uncoded' else SUBSTRING(narText,1,2000) end,'Uncoded'),',',''),'"',''),':',''),';',''),char(13),'')) as narText
			FROM
			(
				SELECT 
					NarrativeGroupCode,	
					--STRING_AGG(ISNULL(RTRIM(narText), ''), ' ') WITHIN GROUP (ORDER BY nSequence ASC) as narText
					STRING_AGG(ISNULL(RTRIM(CONVERT(VARCHAR(MAX),narText)), ''), ' ') WITHIN GROUP (ORDER BY nSequence ASC) as narText
				FROM 
				(
					SELECT DISTINCT 
						tblNarGr.NGNRGU AS NarrativeGroupCode,
						tblNarLine.NRNRSQ AS nSequence,
						rtrim(NRNRNR) AS narText
					FROM SRC_GENIUS_DB.dbo.ZHNGDF00_NarrativeGroup tblNarGr
					  LEFT OUTER JOIN SRC_GENIUS_DB.dbo.ZNNRDF00_NarrativeLine tblNarLine
						ON tblNarGr.NGNRGU = tblNarLine.NRNRGU
					WHERE tblNarGr.NGNRGU in (SELECT NRNRGU FROM SRC_GENIUS_DB.dbo.GENZNNRCHG cdc where cdc.collectiondate >= @vdt_partition_date)		
				) CTE_AL1
				GROUP BY NarrativeGroupCode
			) CTE_AL2
		)

		INSERT INTO [genius].[Narrative]
           ([NarrativeGroupCode]
           ,[NarrativeFileTypeCode]
           ,[NarrativeFileType]
           ,[DocumentPath]
           ,[NarrativeText])
           
		SELECT
			NarrativeGroupCode,
			NarrativeFileTypeCode,
			NarrativeFileType,
			docPath AS DocumentPath,
			narText as NarrativeText
		FROM
		(
			SELECT 
				AL1.*,
				CTE_TEXT.narText
			FROM 
			(
				SELECT DISTINCT 
					tblNarGr.NGNRGU AS NarrativeGroupCode,
					tblNarLine.NRNRSQ AS nSequence,
					ROW_NUMBER() OVER (PARTITION BY tblNarGr.NGNRGU ORDER BY tblNarLine.NRNRSQ) AS rNum, 
					CASE tblNarGr.NGNRFT 
						WHEN '' THEN '0'
						WHEN '1' THEN '1' 
					END AS narrativefiletypecode,
					CASE tblNarGr.NGNRFT 
						WHEN '' THEN 'AS400 Narrative'
						WHEN '1' THEN 'PC Narrative' 
					END AS narrativefiletype,
					CASE tblNarGr.NGDCPT 
						WHEN '                                                  ' then 'Uncoded' 
						ELSE tblNarGr.NGDCPT 
					END AS docPath
				FROM SRC_GENIUS_DB.dbo.ZHNGDF00_NarrativeGroup tblNarGr
				  LEFT OUTER JOIN SRC_GENIUS_DB.dbo.ZNNRDF00_NarrativeLine tblNarLine
					ON tblNarGr.NGNRGU = tblNarLine.NRNRGU
				WHERE tblNarGr.NGNRGU in (SELECT NRNRGU FROM SRC_GENIUS_DB.dbo.GENZNNRCHG cdc where cdc.collectiondate >= @vdt_partition_date)		
			) AL1
			INNER JOIN CTE_TEXT ON CTE_TEXT.NarrativeGroupCode = AL1.NarrativeGroupCode
			WHERE rNum = 1
		) AL2
		UNION
		SELECT	
			'-9999' AS NarrativeGroupCode,
			'' AS NarrativeFileTypeCode, 
			'Uncoded' AS NarrativeFileType, 
			'Uncoded' AS DocumentPath, 
			'' AS NarrativeText		

------------------------------------------------------------------------------------
		
		SELECT @vn_rows_processed = @@ROWCOUNT
	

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
	

