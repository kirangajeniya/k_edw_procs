-- Database: EDW_PREPROD
-- Schema: dbo
-- Procedure: usp_load_LOOKUP_DRAGON_RI_TREATY


CREATE PROCEDURE dbo.usp_load_LOOKUP_DRAGON_RI_TREATY
AS

 /*****************************************************************************
	**		Name:	dbo.usp_load_LOOKUP_DRAGON_RI_TREATY
	**		Desc:	This proc loads data into
	**          EDW_PREPROD.dbo.LOOKUP_DRAGON_RI_TREATY.
	**
	**		Date:	      Author:            Description:
	**		----------	-----------------  ---------------------------------------
	**		01/28/2015	Robert Mc Gonigle  Initial version.
	**                                   Separated each table load out of
	**                                   EDW_Staging.SSIS.usp_STG_Lookup_Tables_Build_Others
	**                                   into individual stored procs in EDW_PREPROD.
	**                                   AccuRev 1210, INC0187529, CCB #4695.
	**		07/19/2023	Tom Pickrell  Automate swingrated update when null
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

			/*****************************************
			 Added by Gray 24-Mar-2011
			 Table required for Dragon Claim Summary reports
			*****************************************/

					-- Delete Dragon history Data - MS
        DELETE  FROM EDW_PREPROD.dbo.LOOKUP_DRAGON_RI_TREATY
        WHERE   RI_PLCY_SEC_DET_CODE LIKE 'DRI%'


					-- Add history Dragon Treaty data to the table, include new column [RI_PLCY_SEC_DET_CODE] -MS
        INSERT  INTO EDW_PREPROD.dbo.LOOKUP_DRAGON_RI_TREATY
                ( TREATY_ID ,
                  LAYER_NUM ,
                  EDW_CededPolicyNumber ,
                  TREATYNAME ,
                  TREATYLAYERDESC ,
                  FINTREATY ,
                  TREATYEFFDATE ,
                  TREATYEXPDATE ,
                  TREATY_TYPE ,
                  SWINGRATED ,
                  MINRATE ,
                  PROVISIONALRATE ,
                  MAXRATE ,
                  LCF ,
                  COMMUTEFLAG ,
                  COMMUTEDATE ,
                  REINSBROKERID ,
                  REINSBROKERNAME ,
                  REINSBROKERID_EDW ,
                  RI_PLCY_SEC_DET_CODE
					
					
                )
                SELECT  TREATY_ID ,
                        LAYER_NUM ,
                        TREATYLAYERDESC AS EDW_CededPolicyNumber ,
                        TREATYNAME ,
                        TREATYLAYERDESC ,
                        FINTREATY ,
                        TREATYEFFDATE ,
                        TREATYEXPDATE ,
                        TREATY_TYPE ,
                        SWINGRATED ,
                        MINRATE ,
                        PROVISIONALRATE ,
                        MAXRATE ,
                        LCF ,
                        COMMUTEFLAG ,
                        COMMUTEDATE ,
                        REINSBROKERID ,
                        REINSBROKERNAME ,
                        REINSBROKERID_EDW ,
                        'DRI_' + REPLICATE('0', 6 - LEN(TREATY_ID))
                        + TREATY_ID + REPLICATE('0', 2 - LEN(LAYER_NUM))
                        + LAYER_NUM + '001' AS RI_PLCY_SEC_DET_CODE
                FROM    SRC_DRW_DB.dbo.V_EDW_RI_TREATY
						
			update [EDW_PREPROD].[dbo].[LOOKUP_DRAGON_RI_TREATY]
			set FINTREATY='FAC',SWINGRATED='No'
			where SWINGRATED is null
			and TREATY_TYPE like 'Fac%'

			update [EDW_PREPROD].[dbo].[LOOKUP_DRAGON_RI_TREATY]
			set SWINGRATED='No'
			where SWINGRATED is null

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

