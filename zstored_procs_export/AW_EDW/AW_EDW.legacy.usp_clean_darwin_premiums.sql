-- Database: AW_EDW
-- Schema: legacy
-- Procedure: usp_clean_darwin_premiums


CREATE PROCEDURE legacy.usp_clean_darwin_premiums
AS

/*
 *	Name:			legacy.usp_clean_darwin_premiums
 *	Author:			Neil Reilly
 *	Date:			2011-06-08
 *	Description:	
 *	Revision:		2012-02-09 T.Pickrell - Update for dragon earnings being calculated in EDW
 *	         		2012-05-17 T.Pickrell - Add original currency amounts, product dept code & us business type from transaction to tables
 *	         		2012-08-29 T.Pickrell - Change for combined gross and ceded tables for premiums and earnings into one table
 *	         		2012-10-18 T.Pickrell - add transaction lob code to earnings table
 *	         		2012-12-13 T.Pickrell - Add TransactionBranchGroup, TransactionLOBName and TransactionProdDeptName
 *	         		2012-12-14 T.Pickrell - Move insert of premiums with no earnings to the clean_darwin_premiums proc
 *	         		2013-02-05 T.Pickrell - Remove insert of premiums with no earnings from the clean_darwin_premiums proc
 *	         		2013-02-25 T.Pickrell - Add solvency_II_regulatory_key
 *	         		2014-04-18 T.Pickrell - Add index to temp table
 *	         		2015-04-01 T.Pickrell - Remove all code, as icp is now transactional and mixed icp issue no longer exists
 *
 */

    SET NOCOUNT ON
    --SET ANSI_WARNINGS OFF 
	
    DECLARE @v_process_name VARCHAR(100) ,
        @v_last_processed_event_id BIGINT ,
        @v_max_event_id BIGINT ,
        @v_checkpoint BIGINT ,
        @v_process_start_datetime DATETIME ,
        @v_process_end_datetime DATETIME ,
        @v_rows_processed BIGINT ,
        @v_data_datetime DATETIME ,
        @v_user_message VARCHAR(8000) ,
        @v_error INT ,
        @v_error_severity INT ,
        @v_error_state INT ,
        @v_object_name VARCHAR(50)

    SET @v_error = 0
    SET @v_process_name = OBJECT_SCHEMA_NAME(@@PROCID)+'.'+OBJECT_NAME(@@PROCID)
    SET @v_rows_processed = 0
    SET @v_process_start_datetime = CURRENT_TIMESTAMP

    BEGIN TRY 
    
        BEGIN TRANSACTION 
					      
			/*Gather info for etl_controller*/
			
        SET @v_rows_processed = @v_rows_processed + ROWCOUNT_BIG()
        SET @v_last_processed_event_id = SCOPE_IDENTITY()
        SET @v_process_end_datetime = CURRENT_TIMESTAMP
        SELECT  @v_max_event_id = ISNULL(@v_last_processed_event_id,
                                         @v_max_event_id)
            
		SELECT @v_data_datetime = (SELECT sql_date FROM etl.dbo.DAY WHERE today = 1)    

            /*Update etl_controller:*/
                       
        EXEC etl.dbo.update_etl_controller @ps_process_name = @v_process_name,
            @pn_rows_processed = @v_rows_processed,
            @pdt_data_datetime = @v_data_datetime,
            @pdt_process_start_datetime = @v_process_start_datetime,
            @pdt_process_end_datetime = @v_process_end_datetime,
            @pn_error_number = @v_error, @ps_comment = NULL,
            @pn_max_processed_event_id = @v_max_event_id							
						
        COMMIT TRANSACTION 

    END TRY

    BEGIN CATCH
        
        IF @@TRANCOUNT > 0 
            BEGIN
                ROLLBACK TRANSACTION ;
            END

        SET @v_process_end_datetime = CURRENT_TIMESTAMP

        SET @v_user_message = 'Error: Loading destination_table_name between '
            + CAST(@v_last_processed_event_id + 1 AS VARCHAR) + ' and '
            + CAST(@v_max_event_id AS VARCHAR) + '.'

			/*Update etl_controller:*/

        EXEC etl.dbo.update_etl_controller @ps_process_name = @v_process_name,
            @pn_rows_processed = @v_rows_processed,
            @pdt_process_start_datetime = @v_process_start_datetime,
            @pdt_data_datetime = @v_data_datetime,
            @pdt_process_end_datetime = @v_process_end_datetime,
            @pn_error_number = @v_error, @ps_comment = @v_user_message,
            @pn_max_processed_event_id = @v_max_event_id

			/*Log error in error_log table */

        EXEC etl.dbo.insert_error_log @process_name = @v_process_name,
            @object_name = @v_object_name, @user_message = @v_user_message,
            @status = 0, @remedy = 'Contact EDW team'

			/*Raise error to SQL Agent*/

        SET @v_user_message = ERROR_MESSAGE() ;
        SET @v_error_severity = ERROR_SEVERITY() ;
        SET @v_error_state = ERROR_STATE() ;

        RAISERROR ( @v_user_message, @v_error_severity, @v_error_state )

    END CATCH	

