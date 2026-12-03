-- Database: SRC_DRW_DB
-- Schema: SSIS
-- Procedure: usp_DRW_Att_Mstr_Plcy_Drw


CREATE PROCEDURE [SSIS].[usp_DRW_Att_Mstr_Plcy_Drw]
AS 

	/*****************************************************************************

	**
	**		Date:		Author:			Description:
	**		----------	------------	---------------------------------------
 			 07/24/2009		rmotiani	Conversion SP for d:\Darwin\10_ATT_MSTR_PLCY_DRW.sql
			09/09/2009		rohit		 Added COALESCE to PLCY_SD_AREA_3_CD
			12/18/12		rmm			proc template / tuning
			01/30/13		rmm			performance tuning
			02/13/13		tap			remove stat creation
	******************************************************************************/

    SET NOCOUNT ON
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

			ALTER INDEX ALL ON EDW_PREPROD.DBO.ATT_MSTR_PLCY_EDW DISABLE

			TRUNCATE TABLE EDW_PREPROD.dbo.ATT_MSTR_PLCY_EDW

			--INSERT INTO EDW_PREPROD.dbo.ATT_MSTR_PLCY_EDW
			--(BE_ID, START_DATE, END_DATE, BE_NAME, MSTR_PLCY_CD)
			--select 
			--BE_ID,
			--START_DATE,
			--END_DATE,
			--BE_NAME,
			--MSTR_PLCY_CD
			--from EDW_PREPROD.dbo.ATT_MSTR_PLCY
			--where end_date = '12/31/9999'
        INSERT  INTO EDW_PREPROD.dbo.ATT_MSTR_PLCY_EDW
                ( [BE_ID] ,
                  [START_DATE] ,
                  [END_DATE] ,
                  [BE_NAME] ,
                  [MSTR_PLCY_CD]
                )
                VALUES ('$NOOID','1753-01-01 00:00:00.000','9999-12-31 00:00:00.000','Not classified at this level','Not classified at this level');

        INSERT  INTO EDW_PREPROD.dbo.ATT_MSTR_PLCY_EDW
                ( [BE_ID] ,
                  [START_DATE] ,
                  [END_DATE] ,
                  [BE_NAME] ,
                  [MSTR_PLCY_CD]
                )
                SELECT  [BE_ID] = PolicyCode ,
                        [START_DATE] = '1753-01-01 00:00:00.000' ,
                        [END_DATE] = '9999-12-31 00:00:00.000' ,
                        [BE_NAME] = PolicyName ,
                        [MSTR_PLCY_CD] = PolicyCode
                FROM    EDW_Staging.dbo.STG_CBE_POLICY_SPECIAL;


        INSERT  INTO EDW_PREPROD.dbo.ATT_MSTR_PLCY_EDW
                ( [BE_ID] ,
                  [START_DATE] ,
                  [END_DATE] ,
                  [BE_NAME] ,
                  [MSTR_PLCY_CD]
                )
                SELECT  [BE_ID] = PolicyCode + 'DS' ,
                        [START_DATE] = '1753-01-01 00:00:00.000' ,
                        [END_DATE] = '9999-12-31 00:00:00.000' ,
                        [BE_NAME] = SectionName ,
                        [MSTR_PLCY_CD] = PolicyCode + 'DS'
                FROM    EDW_Staging.dbo.STG_CBE_Section_SPECIAL;


        INSERT  INTO EDW_PREPROD.dbo.ATT_MSTR_PLCY_EDW
                ( [BE_ID] ,
                  [START_DATE] ,
                  [END_DATE] ,
                  [BE_NAME] ,
                  [MSTR_PLCY_CD]
                )
                SELECT  [BE_ID] = PolicyCode + 'DSD' ,
                        [START_DATE] = '1753-01-01 00:00:00.000' ,
                        [END_DATE] = '9999-12-31 00:00:00.000' ,
                        [BE_NAME] = SectionDetailName ,
                        [MSTR_PLCY_CD] = PolicyCode + 'DSD'
                FROM    EDW_Staging.dbo.STG_CBE_SectionDetail_SPECIAL;


        INSERT  INTO EDW_PREPROD.dbo.ATT_MSTR_PLCY_EDW
                ( [BE_ID] ,
                  [START_DATE] ,
                  [END_DATE] ,
                  [BE_NAME] ,
                  [MSTR_PLCY_CD]
                )
                SELECT  [BE_ID] = PolicyCode + 'DC' + RIGHT(CoverageCode, 1) ,
                        [START_DATE] = '1753-01-01 00:00:00.000' ,
                        [END_DATE] = '9999-12-31 00:00:00.000' ,
                        [BE_NAME] = CoverageName ,
                        [MSTR_PLCY_CD] = PolicyCode + RIGHT(CoverageCode, 1)
                FROM    EDW_Staging.dbo.STG_CBE_Coverage_SPECIAL;

			ALTER INDEX ALL ON EDW_PREPROD.DBO.ATT_MSTR_PLCY_EDW
			REBUILD WITH (FILLFACTOR = 80, SORT_IN_TEMPDB = ON, maxdop = 8, ONLINE =OFF	)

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

