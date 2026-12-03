-- Database: SRC_Procede_DB
-- Schema: dbo
-- Procedure: usp_ProcedeAuditReport

CREATE PROCEDURE [dbo].[usp_ProcedeAuditReport]
(
	@strSource Varchar(25)
)
AS 

	/*****************************************************************************

	**		Name:	[dbo].[usp_ProcedeAuditReport]
	**		Desc:	Procede Audit SP - used for email notifications
	
	**
	**		Date:		Author:			Description:
	**		----------	------------	---------------------------------------
	**		01/31/13	mas				Initial version
	**      05/08/13	mas				Do not include cash write-offs in the counts
	**		12/06/13    mas				1. Added joins to Map_Policy_RI; 2. Added Known Cnt Variances
	**		12/20/13    mas				Added OB+
	**      02/25/14    mas				Added OB taxes, moved known variables to the table
	**      06/05/14    VB				Changed the Audit to use SSRS. Added NO LOCK TOO
	**		01/13/15	mas				Added cash Audit- amounts only, counts are not applicable
	**		06/09/15	mas				Added RDU audits for Loss Paid transactions
	**		06/09/15	mas				Added RDA audits 
	**		01/12/16	mas				Split into 3 separate processes to populate [src_procede_db].[dbo].[Procede_Audit]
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
		;
		with CTE as ( SELECT max([AuditDate]) maxdate
		from [src_procede_db].[dbo].[Procede_Audit]
		where [Transaction Type] like '%PREM%')

		SELECT  [Transaction Type]
		,[Procede Amount]
		,[EDW Amount]
		,[Amount Variance]
		,[Procede Count]
		,[EDW Count]
		,[Known Variance]
		,[Count Variance]
		FROM [src_procede_db].[dbo].[Procede_Audit]
		Where [AuditDate] >= ( SELECT maxdate FROM CTE)
		order by [Transaction Type]

		
		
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




