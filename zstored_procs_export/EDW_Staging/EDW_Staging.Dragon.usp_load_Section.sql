-- Database: EDW_Staging
-- Schema: Dragon
-- Procedure: usp_load_Section


CREATE PROCEDURE Dragon.usp_load_Section
AS

   /*****************************************************************************
	**		Name:	Dragon.Dragon.usp_load_Section
	**		Desc:	Load Dragon Section Tables
	**      Modifier:
	**
	******************************************************************************/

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
        WHERE   source_name = 'DRAGON';
        

			DELETE FROM EDW_Staging.dbo.MAP_DRW_SECTION WHERE PolicyCode LIKE 'CLM%';

			MERGE EDW_Staging.dbo.MAP_DRW_SECTION AS Dest
				USING 
					( 
						SELECT  
							PolicyCode			= CASE  WHEN  LEN(subid) < 6 THEN replicate('0',6-LEN(subid)) + subid ELSE  subid end,
							SectionCode			= CASE  WHEN  LEN(subid) < 6 THEN replicate('0',6-LEN(subid)) + subid ELSE  subid END + '01',
							SectionName			= 'Darwin Layer',
							SectionStatus		= 'Current',
							SectionType			= 'Liability - Single Section',
							SectionStartDate	= CASE  WHEN  month(subeffdate) < 10 THEN '0' ELSE  '' END + convert(varchar(2),month(subeffdate)) + '/' + CASE  WHEN  day(subeffdate) < 10 THEN '0' ELSE  '' END + convert(varchar(2),day(subeffdate)) + '/' + convert(varchar(4),year(subeffdate))   + ' 00:00:00.000'
							
						FROM  SRC_DRW_DB.dbo.V_EDW_SUBMISSION_FULL_WITH_CDC
						
						WHERE SUBID IN (SELECT DISTINCT SUBID FROM SRC_DRW_DB.dbo.V_EDW_SUBMISSION_delta)
					
					) AS SRC
					ON DEST.PolicyCode = SRC.PolicyCode

					WHEN  MATCHED 
						THEN UPDATE SET  	
		  					PolicyCode       =   SRC.PolicyCode,
							SectionCode      =   SRC.SectionCode,
							SectionName      =   SRC.SectionName,	
							SectionStatus    =	 SRC.SectionStatus,
							SectionType		 =   SRC.SectionType,
							SectionStartDate =   SRC.SectionStartDate

					WHEN  NOT MATCHED BY TARGET 
						THEN INSERT (
								PolicyCode,
								SectionCode,
								SectionName,
								SectionStatus,
								SectionType,
								SectionStartDate
								)
						VALUES  ( 		
								SRC.PolicyCode, 
								SRC.SectionCode,
								SRC.SectionName,
								SRC.SectionStatus,
								SRC.SectionType,
								SRC.SectionStartDate
								);



			truncate table EDW_Staging.Dragon.Section

			INSERT INTO EDW_Staging.Dragon.Section
                 (
						PolicyCode,
						SectionCode,
						SectionName,
						SectionStatus,
						SectionType,
						SectionStartDate,
						join_PolicyCode,
						join_SectionCode,
						source_key

				) 

						SELECT  
							  PolicyCode
							, SectionCode
							, SectionName
							, SectionStatus
							, SectionType
							, SectionStartDate
							, 'D' + PolicyCode AS join_PolicyCode
							, 'DS' + PolicyCode AS join_SectionCode
							, @source_key
						FROM EDW_Staging.dbo.MAP_DRW_SECTION
						
						WHERE PolicyCode IN (SELECT distinct case when LEN(subid) < 6 then REPLICATE('0',  6 - LEN(subid)) + subid else subid end FROM SRC_DRW_DB.dbo.V_EDW_SUBMISSION_delta)


			----------------------------------------------------------------------------------
			----------------------------------------------------------------------------------
			--	SECTION - LOAD SKELETON POLICY FOR CLAIMS WITH NO EXISTING POLICY IN DRAGON
			----------------------------------------------------------------------------------
			----------------------------------------------------------------------------------

			insert into EDW_Staging.dbo.MAP_DRW_SECTION
			select 
			[PolicyCode]			= PolicyCode,
			[SectionCode]			= PolicyCode + '01',
			[SectionName]			= 'Darwin Layer',
			[SectionStatus]			= 'Current',
			[SectionType]			= 'Liability - Single Section',
			[SectionStartDate]		= PolicyInceptionDate   + ' 00:00:00.000'
			from EDW_Staging.dbo.MAP_DRW_POLICY pol
			WHERE PolicyCode LIKE 'CLM%'


			INSERT INTO EDW_Staging.Dragon.Section
                 (
						PolicyCode,
						SectionCode,
						SectionName,
						SectionStatus,
						SectionType,
						SectionStartDate,
						join_PolicyCode,
						join_SectionCode,
						source_key

				) 

						SELECT  
							  PolicyCode
							, SectionCode
							, SectionName
							, SectionStatus
							, SectionType
							, SectionStartDate
							, 'D' + PolicyCode AS join_PolicyCode
							, 'DS' + PolicyCode AS join_SectionCode
							, @source_key
						FROM EDW_Staging.dbo.MAP_DRW_SECTION
						WHERE PolicyCode LIKE 'CLM%'

		-- clear fake claims from cognos.att_plcy_sect table
        DELETE FROM [EDW_PREPROD].[cognos].[att_plcy_sect]
        where source_key = 3 and [plcy_sect_cd] LIKE 'DSCLM%';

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

