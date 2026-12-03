-- Database: EDW_PREPROD
-- Schema: dbo
-- Procedure: usp_load_LOOKUP_DRAGON_UNDERLYING_LAYERS


CREATE PROCEDURE dbo.usp_load_LOOKUP_DRAGON_UNDERLYING_LAYERS
AS

 /*****************************************************************************
	**		Name:	dbo.usp_load_LOOKUP_DRAGON_UNDERLYING_LAYERS
	**		Desc:	This proc loads data into
	**          EDW_PREPROD.dbo.LOOKUP_DRAGON_UNDERLYING_LAYERS.
	**
	**		Date:	      Author:            Description:
	**		----------	-----------------  ---------------------------------------
	**		01/28/2015	Robert Mc Gonigle  Initial version.
	**                                   Separated each table load out of
	**                                   EDW_Staging.SSIS.usp_STG_Lookup_Tables_Build_Others
	**                                   into individual stored procs in EDW_PREPROD.
	**                                   AccuRev 1210, INC0187529, CCB #4695.

	**		08/31/2016	Edwin Ignaci	New column added to Lookup Insert and SourceTable select list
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

			-- Underlying layers lookup from dragon
        TRUNCATE TABLE EDW_PREPROD.dbo.LOOKUP_DRAGON_UNDERLYING_LAYERS

        INSERT  INTO EDW_PREPROD.dbo.LOOKUP_DRAGON_UNDERLYING_LAYERS
                ( PLCY_NBR ,
                  SUBID ,
                  UNDERLYING_ID ,
                  LINE_OF_BUSINESS ,
                  LIMIT1 ,
                  LIMIT2 ,
                  LIMIT3 ,
                  ATTACHMENT_POINT ,
                  LINE_OF_BUSINESS_OTHER ,
                  CARRIER ,
                  POLICY_NUMBER ,
                  QUOTA_SHARE_PCT ,
                  LIMITTYPE1 ,
                  LIMITTYPE2 ,
                  LIMITTYPE3 ,
                  LIMITTYPE4 ,
                  LIMITTYPE5 ,
                  LIMITTYPE6 ,
                  LIMITTYPE7 ,
                  LIMIT4 ,
                  LIMIT5 ,
                  LIMIT6 ,
                  LIMIT7 ,
                  LAYER ,
                  DESCRIPTION ,
                  POLICY_FORM ,
                  EFF_DATE ,
                  EXP_DATE ,
                  SIR ,
                  SIR_AGG ,
                  RETRO_DATE_1 ,
                  RETRO_DATE_2 ,
                  GL_AGG_PER_PROJECT ,
                  GL_AGG_PER_LOCATION ,
                  QUOTE_BINDER_DATE ,
                  OCC_CLAIMS_MADE ,
                  CLAIMS_MADE_DATE ,
                  DEF_IN_OUT ,
                  POLICY_PREMIUM ,
                  COMM_PCT ,
                  TERRORISM_PREM,
				  COVERAGE
                )
                SELECT  mpd.PLCY_NBR ,
                        ul.SUBID ,
                        ul.UNDERLYING_ID ,
                        ul.LINE_OF_BUSINESS ,
                        ul.LIMIT1 ,
                        ul.LIMIT2 ,
                        ul.LIMIT3 ,
                        ul.ATTACHMENT_POINT ,
                        ul.LINE_OF_BUSINESS_OTHER ,
                        ul.CARRIER ,
                        ul.POLICY_NUMBER ,
                        ul.QUOTA_SHARE_PCT ,
                        ul.LIMITTYPE1 ,
                        ul.LIMITTYPE2 ,
                        ul.LIMITTYPE3 ,
                        ul.LIMITTYPE4 ,
                        ul.LIMITTYPE5 ,
                        ul.LIMITTYPE6 ,
                        ul.LIMITTYPE7 ,
                        ul.LIMIT4 ,
                        ul.LIMIT5 ,
                        ul.LIMIT6 ,
                        ul.LIMIT7 ,
                        ul.LAYER ,
                        ul.DESCRIPTION ,
                        ul.POLICY_FORM ,
                        ul.EFF_DATE ,
                        ul.EXP_DATE ,
                        ul.SIR ,
                        ul.SIR_AGG ,
                        ul.RETRO_DATE_1 ,
                        ul.RETRO_DATE_2 ,
                        ul.GL_AGG_PER_PROJECT ,
                        ul.GL_AGG_PER_LOCATION ,
                        ul.QUOTE_BINDER_DATE ,
                        ul.OCC_CLAIMS_MADE ,
                        ul.CLAIMS_MADE_DATE ,
                        ul.DEF_IN_OUT ,
                        ul.POLICY_PREMIUM ,
                        ul.COMM_PCT ,
                        ul.TERRORISM_PREM,
						ul.COVERAGE

                FROM    AW_SRC.darwin.DW_POLICY_UNDERLYING ul
                        LEFT OUTER JOIN EDW_PREPROD.dbo.ATT_PLCY_EDW mpd ON mpd.DR_SUBMISSIONID = ul.SUBID
                WHERE   ul.transaction_id = ( SELECT    MAX(y.transaction_id)
                                              FROM      AW_SRC.darwin.DW_POLICY_UNDERLYING y
                                              WHERE     ul.SUBID = y.SUBID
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

