-- Database: EDW_PREPROD
-- Schema: dbo
-- Procedure: usp_load_LOOKUP_DBA_EXPOSURE_RATING


CREATE PROCEDURE dbo.usp_load_LOOKUP_DBA_EXPOSURE_RATING
AS

 /*****************************************************************************
	**		Name:	dbo.usp_load_LOOKUP_DBA_EXPOSURE_RATING
	**		Desc:	This proc loads data into
	**          EDW_PREPROD.dbo.LOOKUP_DBA_EXPOSURE_RATING.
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

        TRUNCATE TABLE EDW_PREPROD.dbo.LOOKUP_DBA_EXPOSURE_RATING

        INSERT  INTO EDW_PREPROD.dbo.LOOKUP_DBA_EXPOSURE_RATING
                ( PLCY_NBR ,
                  SUBID ,
                  COUNTRY ,
                  CITY ,
                  US_NATIONALS ,
                  THIRD_COUNTRY_NATIONALS ,
                  LOCAL_NATIONALS ,
                  TYPE_OF_WORK ,
                  PROGRAM_CONTACT_NUM,
		  OVERSEAS_START_DATE
                )
                SELECT  mpd.PLCY_NBR ,
                        dba_er.SUBID ,
                        dba_er.COUNTRY ,
                        dba_er.CITY ,
                        dba_er.US_NATIONALS ,
                        dba_er.THIRD_COUNTRY_NATIONALS ,
                        dba_er.LOCAL_NATIONALS ,
                        dba_er.TYPE_OF_WORK ,
                        dba_er.PROGRAM_CONTACT_NUM,
			dba_er.OVERSEAS_START_DATE
                FROM    AW_SRC.darwin.DW_POLICY_DBA_EXPOSURE_RATING dba_er
                        LEFT OUTER JOIN EDW_PREPROD.dbo.ATT_PLCY_EDW mpd ON mpd.DR_SUBMISSIONID = dba_er.SUBID
                WHERE   dba_er.transaction_id = ( SELECT    MAX(y.transaction_id)
                                                  FROM      AW_SRC.darwin.DW_POLICY_DBA_EXPOSURE_RATING y
                                                  WHERE     dba_er.SUBID = y.SUBID
                                                )
                        AND mpd.PLCY_NBR IS NOT NULL
                        AND NOT ( dba_er.COUNTRY IS NULL
                                  AND dba_er.CITY IS NULL
                                  AND dba_er.US_NATIONALS IS NULL
                                  AND dba_er.THIRD_COUNTRY_NATIONALS IS NULL
                                  AND dba_er.LOCAL_NATIONALS IS NULL
                                  AND dba_er.TYPE_OF_WORK IS NULL
                                  AND dba_er.PROGRAM_CONTACT_NUM IS NULL
				  AND dba_er.OVERSEAS_START_DATE IS NULL
                                )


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

