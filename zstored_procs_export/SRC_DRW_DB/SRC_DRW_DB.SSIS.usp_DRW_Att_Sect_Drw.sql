-- Database: SRC_DRW_DB
-- Schema: SSIS
-- Procedure: usp_DRW_Att_Sect_Drw


CREATE PROCEDURE [SSIS].[usp_DRW_Att_Sect_Drw]
AS 

	/*****************************************************************************
	**		Name:	SRC_DRW_DB.SSIS.usp_DRW_Att_Sect_Drw

	**
	**		Date:		Author:			Description:
	**		----------	------------	---------------------------------------
	**		07/24/2009	rmotiani
	**		12/28/12	rmm				proc template
	**		01/30/13	tap				performance tune

	**		11/03/2015	Edwin I.	Merge Functionaliy added to this procedure code
	        02/08/2021  SM	EDW2 Genius intigration https://alliedworld.atlassian.net/browse/EDW2-345
	**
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

					DELETE EDW_PREPROD.dbo.ATT_PLCY_SECT_EDW 
					--WHERE BE_ID NOT LIKE 'P%' AND BE_ID NOT LIKE 'D%'
						WHERE BE_ID  LIKE  'L%'
					--INSERT INTO EDW_PREPROD.dbo.ATT_PLCY_SECT_EDW
					--(BE_ID,START_DATE,END_DATE,BE_NAME,PLCY_SECT_CD,MSTR_PLCY_CD,SECT_STAT,SECT_TYPE)
					--	SELECT 
					--		BE_ID, 
					--		START_DATE, 
					--		END_DATE, 
					--		BE_NAME, 
					--		PLCY_SECT_CD, 
					--		MSTR_PLCY_CD, 
					--		SECT_STAT, 
					--		SECT_TYPE

					--	FROM EDW_PREPROD.dbo.ATT_PLCY_SECT
					--	WHERE end_date = '12/31/9999' ;

        --INSERT  INTO [EDW_PREPROD].[dbo].[ATT_PLCY_SECT_EDW]
        --        ( [BE_ID] ,
        --          [START_DATE] ,
        --          [END_DATE] ,
        --          [BE_NAME] ,
        --          [PLCY_SECT_CD] ,
        --          [MSTR_PLCY_CD] ,
        --          [SECT_STAT] ,
        --          [SECT_TYPE]
        --        )
        --        SELECT  [BE_ID] = PolicyCode + 'DS' ,
        --                [START_DATE] = '1753-01-01 00:00:00.000' ,
        --                [END_DATE] = '9999-12-31 00:00:00.000' ,
        --                [BE_NAME] = SectionName ,
        --                [PLCY_SECT_CD] = PolicyCode + 'DS' ,
        --                [MSTR_PLCY_CD] = PolicyCode + 'DS' ,
        --                [SECT_STAT] = SectionStatus ,
        --                [SECT_TYPE] = SectionType
        --        FROM    EDW_Staging.dbo.STG_CBE_Section_SPECIAL;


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

