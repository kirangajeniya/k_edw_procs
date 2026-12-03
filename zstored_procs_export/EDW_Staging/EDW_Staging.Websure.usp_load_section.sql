-- Database: EDW_Staging
-- Schema: Websure
-- Procedure: usp_load_section



--EXEC [Websure].[usp_load_section]
--SELECT * FROM edw_staging.Websure.Section

	/****************************************************************************************
	**		Name:	[Websure].[usp_load_section]
	**		Desc:	prepares websure Section data for EDW2 build
	**		Tables:  
	**			[Websure].[Section]
	**
	**		Date:		Author:			Description:
	**		----------	------------	-----------------------------------------------------
	**		????		????			Initial version
	**		2021-02-03      Colin Daley     WEB-316: Adding this header and changing delete from table to truncate
    **      2024-02-01      Brent Dej       SD-270955 Include new Scheme 692 (GM Commericial UKC)
    **      2025-09-18      Vitaliy Gr.     DENG-218 Websure Section Detail Staging Load
	**
        **
	****************************************************************************************/

CREATE   PROCEDURE [Websure].[usp_load_section]
AS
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

		/*--set Source key --*/
        DECLARE @source_key TINYINT;
        SELECT  @source_key = source_key
        FROM    Insight.dbo.sources WITH (NOLOCK)
        WHERE   source_name = 'Websure';

        
        /*truncate table before load*/
		TRUNCATE TABLE [EDW_Staging].[Websure].Section;
		
        INSERT  INTO [EDW_Staging].[Websure].[Section]
                ( [PolicyCode]
                ,[SectionCode]
                ,[SectionName]
                ,[SectionStatus]
                ,[SectionType]
                ,[SectionStartDate]
                ,source_key
                )
		SELECT DISTINCT	
				LTRIM(RTRIM(ISNULL(NULLIF(SUBSTRING(wpolicy.CertificateNumber,1,15), ''), '-9999'))) + '/' + CAST(wpolicy.PolicyCode AS VARCHAR(10)) AS PolicyCode,
				LTRIM(RTRIM(ISNULL(NULLIF(SUBSTRING(wpolicy.CertificateNumber,1,15), ''), '-9999'))) + '/' + CAST(wpolicy.PolicyCode AS VARCHAR(10))
--                          + '_' + CAST(qItem.InsuredID AS VARCHAR) ) AS SectionCode
                        + '_' + SUBSTRING(LEFT(qItem.PremiumID, 4), 1, CASE WHEN (CHARINDEX(' ', qItem.PremiumID) - 1) <= 0 THEN 4 ELSE (CHARINDEX(' ', qItem.PremiumID) - 1) END)  AS SectionCode,
				ISNULL(NULLIF(LOB.WebsureSectionDescription, ''), 'Uncoded') AS SectionName,
				'Current' AS SectionStatus,  -- same as Section status
				'-9999' AS SectionType,
				wpolicy.CreationDate AS SectionStartDate,  -- what is the meaning of this date? Section inception date.
				@source_key AS [source_key]
        FROM    AW_STG.websure.qryEDW_Policy wpolicy
        JOIN    [EDW_Staging].[Websure].[Policy] p ON CAST(RIGHT(p.PolicyCode, CHARINDEX('/', REVERSE(p.PolicyCode)) - 1) AS INT) = wpolicy.PolicyCode 
        JOIN	AW_STG.websure.qryEDW_PolicyInsuredItem qItem ON qItem.PolicyCode = wpolicy.PolicyCode AND qItem.PremiumID IS NOT NULL
        JOIN	DM_DataStandard.websure.PolicyLOB LOB ON SUBSTRING(LEFT(qItem.PremiumID, 4), 1, CASE WHEN (CHARINDEX(' ', qItem.PremiumID) - 1) <= 0 THEN 4 ELSE (CHARINDEX(' ', qItem.PremiumID) - 1) END) = LOB.WebsureSectionCode
        WHERE   1 = 1

		SELECT @vn_rows_processed = COUNT(*) FROM [EDW_Staging].[Websure].[Section]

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
