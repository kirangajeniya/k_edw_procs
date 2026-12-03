-- Database: SRC_DRW_DB
-- Schema: SSIS
-- Procedure: usp_DRW_Section


CREATE PROCEDURE SSIS.usp_DRW_Section
AS 

	/*****************************************************************************
	**		Name:	SRC_DRW_DB.SSIS.usp_DRW_Section

			07/24/2009 rmotiani
			11/27/2012 tap			Update proc for subid >= 1000000
			1/2/13		rmm			proc template
			1/30/13		tap			performance tune
			11/04/2015	Edwin I.	Merge Functionaliy added to this procedure code
	
	**
	******************************************************************************/

    SET NOCOUNT ON
   -- SET ANSI_WARNINGS OFF 
   -- SET ANSI_WARNINGS OFF 
	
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
        @vs_object_name VARCHAR(50)

    SET @vn_error = 0
    SET @vs_process_name = OBJECT_SCHEMA_NAME(@@PROCID)+'.'+OBJECT_NAME(@@PROCID)
    SET @vn_rows_processed = 0
    SET @vdt_process_start_datetime = CURRENT_TIMESTAMP

    BEGIN TRY 

        BEGIN TRANSACTION 		

		
			DELETE FROM EDW_Staging.dbo.MAP_DRW_SECTION WHERE  PolicyCode LIKE 'CLM%';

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



			DELETE FROM EDW_STAGING.dbo.STG_CBE_Section_DRW WHERE  PolicyCode LIKE 'CLM%';

			MERGE EDW_STAGING.dbo.STG_CBE_Section_DRW AS Dest
				USING 
					( 
						SELECT  
							  PolicyCode
							, SectionCode
							, SectionName
							, SectionStatus
							, SectionType
							, SectionStartDate
							, 'D' + PolicyCode AS join_PolicyCode
						FROM EDW_Staging.dbo.MAP_DRW_SECTION
						
						WHERE PolicyCode IN (SELECT distinct case when LEN(subid) < 6 then REPLICATE('0',  6 - LEN(subid)) + subid else subid end FROM SRC_DRW_DB.dbo.V_EDW_SUBMISSION_delta)
					
					) AS SRC  
				ON DEST.PolicyCode = SRC.PolicyCode

				WHEN  MATCHED 
					THEN UPDATE SET  
		  				PolicyCode       =   SRC.PolicyCode,
						SectionCode      =   SRC.SectionCode,
						SectionName      =   SRC.SectionName,	
						SectionStatus    =	 SRC.SectionStatus,
						SectionType		 =   SRC.SectionType,
						SectionStartDate =   SRC.SectionStartDate,
						join_PolicyCode =	 SRC.join_PolicyCode

					WHEN  NOT MATCHED BY TARGET 
					THEN INSERT 
							(
								PolicyCode,
								SectionCode,
								SectionName,
								SectionStatus,
								SectionType,
								SectionStartDate,
								join_PolicyCode
							)
					VALUES  ( 		
								SRC.PolicyCode, 
								SRC.SectionCode,
								SRC.SectionName,
								SRC.SectionStatus,
								SRC.SectionType,
								SRC.SectionStartDate,
								SRC.join_PolicyCode
							);




		/*Gather info for etl_controller*/
			
        SET @vn_rows_processed = ROWCOUNT_BIG()
        SET @vn_last_processed_event_id = SCOPE_IDENTITY()
        SET @vdt_process_end_datetime = CURRENT_TIMESTAMP
        SELECT  @vn_max_event_id = ISNULL(@vn_last_processed_event_id,
                                         @vn_max_event_id)
                                         
		SELECT @vdt_data_datetime = (SELECT sql_date FROM etl.dbo.DAY WHERE today = 1)    

		/*Update etl_controller:*/
                       
		EXEC etl.dbo.update_etl_controller @ps_process_name = @vs_process_name,
           @pn_rows_processed = @vn_rows_processed,
           @pdt_data_datetime = @vdt_data_datetime,
           @pdt_process_start_datetime = @vdt_process_start_datetime,
           @pdt_process_end_datetime = @vdt_process_end_datetime,
           @pn_error_number = @vn_error, @ps_comment = NULL,
           @pn_max_processed_event_id = @vn_max_event_id						
						
        COMMIT TRANSACTION 

    END TRY

    BEGIN CATCH
        
        IF @@TRANCOUNT > 0 
            BEGIN
                ROLLBACK TRANSACTION ;
            END

        SET @vdt_process_end_datetime = CURRENT_TIMESTAMP

        SET @vs_user_message = 'Error: Loading destination_table_name between '
            + CAST(@vn_last_processed_event_id + 1 AS VARCHAR) + ' and '
            + CAST(@vn_max_event_id AS VARCHAR) + '.'

		/*Update etl_controller:*/

         EXEC etl.dbo.update_etl_controller @ps_process_name = @vs_process_name,
            @pn_rows_processed = @vn_rows_processed,
            @pdt_process_start_datetime = @vdt_process_start_datetime,
            @pdt_data_datetime = @vdt_data_datetime,
            @pdt_process_end_datetime = @vdt_process_end_datetime,
            @pn_error_number = @vn_error, @ps_comment = @vs_user_message,
            @pn_max_processed_event_id = @vn_max_event_id
            
		/*Log error in error_log table */

        EXEC etl.dbo.insert_error_log @process_name = @vs_process_name,
            @object_name = @vs_object_name, @user_message = @vs_user_message,
            @status = 0, @remedy = 'Contact EDW team'

		/*Raise error to SQL Agent*/

        SET @vs_user_message = ERROR_MESSAGE() ;
        SET @vn_error_severity = ERROR_SEVERITY() ;
        SET @vn_error_state = ERROR_STATE() ;

        RAISERROR ( @vs_user_message, @vn_error_severity, @vn_error_state )

    END CATCH	



