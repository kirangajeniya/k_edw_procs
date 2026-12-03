-- Database: EDW_PREPROD
-- Schema: dbo
-- Procedure: usp_AWW_01_Set_AWW_Flags_ATT_PLCY


CREATE PROCEDURE [dbo].[usp_AWW_01_Set_AWW_Flags_ATT_PLCY]
AS /*****************************************************************************
	**		Name:		[dbo].usp_AWW_01_Set_AWW_Flags_ATT_PLCY
	**		Desc:		Updating selective columns 
	**		
	**		Tables:		EDW_PREPROD.dbo.ATT_PLCY_EDW 
	**
	**
	**		Date:		Author:			Description:
	**		----------	------------	---------------------------------------
	**		06/24/2013	Dipen Shah	    Initial Version
	**		12/22/2014	Tom Quinn		Added Standalone logic
	**
	**
	******************************************************************************/

    SET NOCOUNT ON
    SET ANSI_WARNINGS OFF 
	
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

    IF NOT EXISTS ( SELECT  1
                    FROM    dbo.sysobjects
                    WHERE   id = OBJECT_ID(N'[dbo].[usp_AWW_01_Set_AWW_Flags_ATT_PLCY]')
                            AND OBJECTPROPERTY(id, N'IsProcedure') = 1 )
        BEGIN
              
            SET @vs_user_message = 'Error: Initial logging failed '
                + @vs_process_name + '.  Process was halted.'
                            
            /*Log error in error_log table */

            EXEC etl.dbo.insert_error_log @process_name = @vs_process_name,
                @object_name = @vs_object_name,
                @user_message = @vs_user_message, @status = 0,
                @remedy = 'Contact EDW team'

            /*Raise error to SQL Agent*/
        
            
            SET @vn_error_severity = 1;
            SET @vn_error_state = 10;
            RAISERROR ( @vs_user_message, @vn_error_severity, @vn_error_state )
        END

    ELSE
        BEGIN 
            BEGIN TRY 

                BEGIN TRANSACTION 

-- update of EDW_PREPROD.dbo.ATT_PLCY_EDW 

                UPDATE  EDW_PREPROD.dbo.ATT_PLCY_EDW
                SET     MasterAffiliateFlag = aww.TypeAWW
                FROM    EDW_Staging.dbo.stg_cbe_aww aww
                WHERE   aww.PolicyNumber = EDW_PREPROD.dbo.ATT_PLCY_EDW.PLCY_NBR
COLLATE Latin1_General_CI_AI

                UPDATE  EDW_PREPROD.dbo.ATT_PLCY_EDW
                SET     AwwFlag = 'Y'
-- added S
                WHERE   MasterAffiliateFlag IN ( 'A', 'M', 'S' )


                UPDATE  EDW_PREPROD.dbo.ATT_PLCY_EDW
                SET     MasterPolicyNumber = AWW.MasterPolicyNumber
                FROM    EDW_Staging.dbo.stg_cbe_aww aww
                WHERE   aww.PolicyNumber = EDW_PREPROD.dbo.ATT_PLCY_EDW.PLCY_NBR
COLLATE Latin1_General_CI_AI

                UPDATE  EDW_PREPROD.dbo.ATT_PLCY_EDW
                SET     AwwTiedLimits = aww.AffiliateTiedLimit ,
                        AwwTiedLimitsDetails = aww.Tied_IN_LIMITS_INSTRUCTIONS
                FROM    edw_staging.dbo.STG_CBE_AWW aww
                        INNER JOIN EDW_PREPROD.dbo.ATT_PLCY_EDW attp ON attp.PLCY_NBR = aww.PolicyNumber COLLATE database_default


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
                    + CAST(@vn_last_processed_event_id + 1 AS VARCHAR)
                    + ' and ' + CAST(@vn_max_event_id AS VARCHAR) + '.'

		/*Update etl_controller:*/

                EXEC etl.dbo.update_etl_controller @ps_process_name = @vs_process_name,
                    @pn_rows_processed = @vn_rows_processed,
                    @pdt_process_start_datetime = @vdt_process_start_datetime,
                    @pdt_data_datetime = @vdt_data_datetime,
                    @pdt_process_end_datetime = @vdt_process_end_datetime,
                    @pn_error_number = @vn_error,
                    @ps_comment = @vs_user_message,
                    @pn_max_processed_event_id = @vn_max_event_id
            
		/*Log error in error_log table */

                EXEC etl.dbo.insert_error_log @process_name = @vs_process_name,
                    @object_name = @vs_object_name,
                    @user_message = @vs_user_message, @status = 0,
                    @remedy = 'Contact EDW team'

		/*Raise error to SQL Agent*/

                SET @vs_user_message = ERROR_MESSAGE();
                SET @vn_error_severity = ERROR_SEVERITY();
                SET @vn_error_state = ERROR_STATE();

                RAISERROR ( @vs_user_message, @vn_error_severity, @vn_error_state )

            END CATCH	

        END

