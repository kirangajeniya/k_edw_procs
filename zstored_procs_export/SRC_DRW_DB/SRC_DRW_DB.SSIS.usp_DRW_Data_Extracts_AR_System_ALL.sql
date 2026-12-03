-- Database: SRC_DRW_DB
-- Schema: SSIS
-- Procedure: usp_DRW_Data_Extracts_AR_System_ALL


CREATE PROCEDURE [SSIS].[usp_DRW_Data_Extracts_AR_System_ALL]
AS 

	/*****************************************************************************
	**		Name:	SSIS.usp_DRW_Data_Extracts_AR_System
	**		Desc:	Staging load of Dragon AR system tables
	**		Tables:  
					--EDW_AR_BILL_PAYMENT
					--EDW_AR_BILL_PLAN
					--EDW_AR_CONTACTS
					--EDW_AR_CUSTOMER
					--EDW_AR_CUSTOMER_BILL
					--EDW_AR_CUSTOMER_BILL_ITEM
					--EDW_AR_PAYMENT_TYPE
					--EDW_AR_PAYMENT_APPLIED

	**		Date:		Author:			Description:
	**		----------	------------	---------------------------------------
	**		07/28/2012	Gray Eastaugh	Initial release
	**
	**
	******************************************************************************/

    SET NOCOUNT ON
	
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
		




--EDW_AR_BANK_ACCOUNT
if exists (select * from SRC_DRW_DB.dbo.sysobjects where name = 'EDW_AR_BANK_ACCOUNT')
DROP TABLE SRC_DRW_DB.dbo.EDW_AR_BANK_ACCOUNT


SELECT * INTO SRC_DRW_DB.dbo.EDW_AR_BANK_ACCOUNT FROM OPENQUERY(DARWIN_DW,'SELECT * FROM WH_ST.EDW_AR_BANK_ACCOUNT')

-- EDW_AR_BILL_PAYMENT
if exists (select * from SRC_DRW_DB.dbo.sysobjects where name = 'EDW_AR_BILL_PAYMENT')
DROP TABLE SRC_DRW_DB.dbo.EDW_AR_BILL_PAYMENT

SELECT * INTO SRC_DRW_DB.dbo.EDW_AR_BILL_PAYMENT FROM DARWIN_DW..WH_ST.EDW_AR_BILL_PAYMENT


--EDW_AR_BILL_PLAN
if exists (select * from SRC_DRW_DB.dbo.sysobjects where name = 'EDW_AR_BILL_PLAN')
DROP TABLE SRC_DRW_DB.dbo.EDW_AR_BILL_PLAN

SELECT * INTO SRC_DRW_DB.dbo.EDW_AR_BILL_PLAN FROM DARWIN_DW..WH_ST.EDW_AR_BILL_PLAN


--EDW_AR_CONTACTS
if exists (select * from SRC_DRW_DB.dbo.sysobjects where name = 'EDW_AR_CONTACTS')
DROP TABLE SRC_DRW_DB.dbo.EDW_AR_CONTACTS

SELECT * INTO SRC_DRW_DB.dbo.EDW_AR_CONTACTS FROM DARWIN_DW..WH_ST.EDW_AR_CONTACTS


--EDW_AR_CUSTOMER
if exists (select * from SRC_DRW_DB.dbo.sysobjects where name = 'EDW_AR_CUSTOMER')
DROP TABLE SRC_DRW_DB.dbo.EDW_AR_CUSTOMER

SELECT * INTO SRC_DRW_DB.dbo.EDW_AR_CUSTOMER FROM DARWIN_DW..WH_ST.EDW_AR_CUSTOMER


--EDW_AR_CUSTOMER_BILL
if exists (select * from SRC_DRW_DB.dbo.sysobjects where name = 'EDW_AR_CUSTOMER_BILL')
DROP TABLE SRC_DRW_DB.dbo.EDW_AR_CUSTOMER_BILL

SELECT * INTO SRC_DRW_DB.dbo.EDW_AR_CUSTOMER_BILL FROM DARWIN_DW..WH_ST.EDW_AR_CUSTOMER_BILL

--EDW_AR_CUSTOMER_BILL_ITEM
if exists (select * from SRC_DRW_DB.dbo.sysobjects where name = 'EDW_AR_CUSTOMER_BILL_ITEM')
DROP TABLE SRC_DRW_DB.dbo.EDW_AR_CUSTOMER_BILL_ITEM

SELECT * INTO SRC_DRW_DB.dbo.EDW_AR_CUSTOMER_BILL_ITEM FROM DARWIN_DW..WH_ST.EDW_AR_CUSTOMER_BILL_ITEM


--EDW_AR_PAYMENT_TYPE
if exists (select * from SRC_DRW_DB.dbo.sysobjects where name = 'EDW_AR_PAYMENT_TYPE')
DROP TABLE SRC_DRW_DB.dbo.EDW_AR_PAYMENT_TYPE

SELECT * INTO SRC_DRW_DB.dbo.EDW_AR_PAYMENT_TYPE FROM DARWIN_DW..WH_ST.EDW_AR_PAYMENT_TYPE


--EDW_AR_PAYMENT_APPLIED
if exists (select * from SRC_DRW_DB.dbo.sysobjects where name = 'EDW_AR_PAYMENT_APPLIED')
DROP TABLE SRC_DRW_DB.dbo.EDW_AR_PAYMENT_APPLIED

SELECT * INTO SRC_DRW_DB.dbo.EDW_AR_PAYMENT_APPLIED FROM DARWIN_DW..WH_ST.EDW_AR_PAYMENT_APPLIED
						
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

