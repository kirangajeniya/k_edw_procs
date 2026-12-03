-- Database: EDW_PREPROD
-- Schema: dbo
-- Procedure: usp_load_LOOKUP_RISKMGT_BASE


CREATE PROCEDURE dbo.usp_load_LOOKUP_RISKMGT_BASE
AS

 /*****************************************************************************
	**		Name:	dbo.usp_load_LOOKUP_RISKMGT_BASE
	**		Desc:	This proc loads data into
	**          EDW_PREPROD.dbo.LOOKUP_RISKMGT_BASE.
	**
	**		Date:	      Author:            Description:
	**		----------	-----------------  ---------------------------------------
	**		01/28/2015	Robert Mc Gonigle  Initial version.
	**                                   Separated each table load out of
	**                                   EDW_Staging.SSIS.usp_STG_Lookup_Tables_Build_Others
	**                                   into individual stored procs in EDW_PREPROD.
	**                                   AccuRev 1210, INC0187529, CCB #4695.
	******************************************************************************/
	
    SET TRANSACTION ISOLATION LEVEL READ UNCOMMITTED
	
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
    SET @vs_process_name = OBJECT_SCHEMA_NAME(@@PROCID) + '.'
        + OBJECT_NAME(@@PROCID)
    SET @vn_rows_processed = 0
    SET @vdt_process_start_datetime = CURRENT_TIMESTAMP

    BEGIN TRY 

        BEGIN TRANSACTION

        TRUNCATE TABLE EDW_PREPROD.dbo.LOOKUP_RISKMGT_BASE

        INSERT  INTO EDW_PREPROD.dbo.LOOKUP_RISKMGT_BASE
                ( PLCY_NBR ,
                  SUBMISSION_SUBID ,
                  TYPE_OF_SERVICE ,
                  QUALITY_RATING ,
                  DESCRIPTION_OF_BUSINESS ,
                  EXPOSURE_RATING ,
                  RISK_MANAGER_EMAIL ,
                  WORKSHEET_COMMENT ,
                  TOTAL_COST_OF_SERVICES ,
                  SERVICE_COMMENTS ,
                  RISK_MGR ,
                  GOAL_ACTIVITY_COST_TOTAL
                )
                SELECT DISTINCT
                        mpd.PLCY_NBR ,
                        rm.SUBMISSION_SUBID ,
                        ISNULL(TYPE_OF_SERVICE, '') AS TYPE_OF_SERVICE ,
                        ISNULL(QUALITY_RATING, '') AS QUALITY_RATING ,
                        ISNULL(DESCRIPTION_OF_BUSINESS, '') AS DESCRIPTION_OF_BUSINESS ,
                        ISNULL(EXPOSURE_RATING, '') AS EXPOSURE_RATING ,
                        ISNULL(RISK_MANAGER_EMAIL, '') AS RISK_MANAGER_EMAIL ,
                        ISNULL(WORKSHEET_COMMENT, '') AS WORKSHEET_COMMENT ,
                        ISNULL(TOTAL_COST_OF_SERVICES, '0') AS TOTAL_COST_OF_SERVICES ,
                        ISNULL(SERVICE_COMMENT1, '') + ISNULL(SERVICE_COMMENT2,
                                                              '')
                        + ISNULL(SERVICE_COMMENT3, '')
                        + ISNULL(SERVICE_COMMENT4, '')
                        + ISNULL(SERVICE_COMMENT5, '')
                        + ISNULL(SERVICE_COMMENT6, '')
                        + ISNULL(SERVICE_COMMENT7, '')
                        + ISNULL(SERVICE_COMMENT8, '')
                        + ISNULL(SERVICE_COMMENT9, '') AS SERVICE_COMMENTS ,
                        ISNULL(DARWIN_RISK_MANAGER, '') AS RISK_MGR ,
                        ISNULL(GOAL_ACTIVITY_COST_TOTAL, '0') AS GOAL_ACTIVITY_COST_TOTAL
                FROM    SRC_DRW_DB.dbo.V_EDW_RISKMGT rm
                        LEFT OUTER JOIN EDW_PREPROD.dbo.ATT_PLCY_EDW mpd ON mpd.DR_SUBMISSIONID = rm.SUBMISSION_SUBID
                WHERE   rm.transaction_id = ( SELECT    MAX(x.transaction_id)
                                              FROM      SRC_DRW_DB.dbo.V_EDW_RISKMGT x
                                              WHERE     rm.submission_subid = x.submission_subid
                                            )
                        AND rm.lastupdatedate = ( SELECT    MAX(x.lastupdatedate)
                                                  FROM      SRC_DRW_DB.dbo.V_EDW_RISKMGT x
                                                  WHERE     rm.submission_subid = x.submission_subid
                                                )
                        AND mpd.PLCY_NBR IS NOT NULL

                        
		/*Gather info for etl_controller*/
			
        SET @vn_rows_processed = ROWCOUNT_BIG()
        SET @vn_last_processed_event_id = SCOPE_IDENTITY()
        SET @vdt_process_end_datetime = CURRENT_TIMESTAMP
        SELECT  @vn_max_event_id = ISNULL(@vn_last_processed_event_id,
                                          @vn_max_event_id)
                                         
        SELECT  @vdt_data_datetime = ( SELECT   sql_date
                                       FROM     etl.dbo.DAY
                                       WHERE    today = 1
                                     )    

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
                ROLLBACK TRANSACTION;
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

        SET @vs_user_message = ERROR_MESSAGE();
        SET @vn_error_severity = ERROR_SEVERITY();
        SET @vn_error_state = ERROR_STATE();

        RAISERROR ( @vs_user_message, @vn_error_severity, @vn_error_state )

    END CATCH	

