-- Database: EDW_Staging
-- Schema: Genius
-- Procedure: usp_load_BrokerContact



CREATE   PROCEDURE  [Genius].usp_load_BrokerContact
AS

/*************************************************************************************************
**		Date:		Author:					Description:
**		----------	------------	---------------------------------------
**		04/03/2020	CDA				Created the stored proc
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

			TRUNCATE TABLE [EDW_Staging].[Genius].BrokerContact

			insert into edw_staging.Genius.BrokerContact
                      (	[BrokerContactCode],
						[BrokerContactName] ,
						[BrokerCompanyCode],
						[BrokerCompanyName],
						[BrokerContactFirstName],
						[BrokerContactLastName],
						[BrokerContactTitle],
						[BrokerContactPhone],
						[BrokerContactEmail])
			SELECT DISTINCT 
						CAST((EDW_Staging.dbo.udfReplaceNullsSpacesAndTrim(ZNNA.NANACD, 'Uncoded')) AS varchar(200)) AS BrokerContactCode,
						CAST((EDW_Staging.dbo.udfReplaceNullsSpacesAndTrim(ZNNA.NANANM, 'Uncoded')) AS varchar(200)) AS BrokerContactName,
						CAST((EDW_Staging.dbo.udfReplaceNullsSpacesAndTrim(MIN (ZUMA.MABRNC), 'Uncoded')) AS varchar(200)) AS BrokerCompanyCode, 
						CAST((EDW_Staging.dbo.udfReplaceNullsSpacesAndTrim(MIN(ZNNA_Broker.NANANM), 'Uncoded')) AS varchar(200)) AS BrokerCompanyName,
						CAST((EDW_Staging.dbo.udfReplaceNullsSpacesAndTrim(ZNNP.NPNPN2, 'Uncoded')) AS varchar(200)) AS BrokerContactFirstName,
						CAST((EDW_Staging.dbo.udfReplaceNullsSpacesAndTrim(ZNNP.NPNPN1, 'Uncoded')) AS varchar(200)) AS BrokerContactLastName,
						CAST((EDW_Staging.dbo.udfReplaceNullsSpacesAndTrim(ZNNP.NPPHNM, 'Uncoded')) AS varchar(50)) AS BrokerContactTitle,
						CAST((EDW_Staging.dbo.udfReplaceNullsSpacesAndTrim(ZNNP.NPTEAZ, 'Uncoded')) AS varchar(50)) AS BrokerContactPhone,
						CASE when ltrim(rtrim(znnp.npkwaz)) = '' then CAST((EDW_Staging.dbo.udfReplaceNullsSpacesAndTrim(ZNNP.NPMLAZ, 'Uncoded')) AS varchar(200))
						else CAST((REPLACE(EDW_Staging.dbo.udfReplaceNullsSpacesAndTrim(ZNNP.NPMLAZ + znnp.npkwaz, 'Uncoded'), '  ', ' ')) AS varchar(200))
						END as BrokerContactEmail
			FROM         src_genius_db.dbo.ZUNIDF00_NameInvolvement ZUNI INNER JOIN
								  src_genius_db.dbo.ZHNKDF00_NameUsageType ZHNK ON ZUNI.NINUCD = ZHNK.NKNUCD INNER JOIN
								  src_genius_db.dbo.ZNNADF00_Name ZNNA ON ZUNI.NINACD = ZNNA.NANACD INNER JOIN
								  src_genius_db.dbo.ZUMADF00_Master ZUMA ON ZUNI.NIMANU = ZUMA.MAMANU AND ZUNI.NIMASE = ZUMA.MAMASE INNER JOIN
								  src_genius_db.dbo.ZNNPDF00_PersonDetail ZNNP ON ZNNA.NANACD = ZNNP.NPNACD INNER JOIN
								  src_genius_db.dbo.ZNNADF00_Name ZNNA_Broker ON ZUMA.MABRNC = ZNNA_Broker.NANACD
			WHERE     (ZUNI.NINUCD = 'BCO')
			GROUP BY ZNNA.NANACD, ZNNA.NANANM, ZNNP.NPNPN1, ZNNP.NPTINM, ZNNP.NPNPN2, ZNNP.NPTEAZ, ZNNP.NPMLAZ,ZNNP.NPPHNM,znnp.npkwaz
			ORDER BY 1

			insert into edw_staging.Genius.BrokerContact
                      (BrokerContactCode, BrokerContactName, BrokerCompanyCode, BrokerCompanyName)
			VALUES     ('-9999', 'Uncoded', 'Uncoded', 'Uncoded')

------------------------------------------------------------------------------------
		
		SELECT @vn_rows_processed = COUNT(*) FROM [EDW_Staging].[Genius].BrokerContact
	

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
	

