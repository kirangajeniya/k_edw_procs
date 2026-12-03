-- Database: EDW_Staging
-- Schema: SSIS
-- Procedure: usp_STG_Create_Current_Tables


CREATE PROCEDURE SSIS.usp_STG_Create_Current_Tables
AS 

	/*****************************************************************************
	**		Name:	SSIS.usp_STG_Create_Current_Tables
	
	
		* This script runs as a seperate job in DataStage. The batch file can be found at: D:\ETL_Staging_Scripts\cmdfiles
		* Creates current_ tables for that are predominantly used by seqDirect_CDC datastage job called by SSIS
		* Called in PKG_PRELOAD

					
		10/21/2009 rmotiani
		12/28/12	rmm			proc template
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
		

	UPDATE EDW_Staging.dbo._ETLControl SET etlData='Yes', LastUpdated=GETDATE() WHERE etlKey='edw2_wait'



if exists (select * from EDW_STAGING.dbo.sysobjects where name = 'current_cdcdate')
drop table edw_staging.dbo.current_cdcdate

SELECT     CONVERT(datetime,etlData) as cdcdate
into edw_staging.dbo.current_cdcdate
FROM          EDW_STAGING.dbo._ETLControl
WHERE      etlKey = 'CDC_Date'



if exists (select * from EDW_STAGING.dbo.sysobjects where name = 'current_claimant')
drop table edw_staging.dbo.current_claimant


select distinct clmt_code as companycode
into edw_staging.dbo.current_claimant
from edw_preprod.dbo.ATT_claimant where end_date = '12/31/9999'



if exists (select * from EDW_STAGING.dbo.sysobjects where name = 'current_claimassured')
drop table edw_staging.dbo.current_claimassured

select distinct ca_cd as companycode
into edw_staging.dbo.current_claimassured
from edw_preprod.dbo.ATT_ca where end_date = '12/31/9999'


if exists (select * from EDW_STAGING.dbo.sysobjects where name = 'current_claimlossbroker')
drop table edw_staging.dbo.current_claimlossbroker

select distinct lb_cd as companycode 
into edw_staging.dbo.current_claimlossbroker
from edw_preprod.dbo.ATT_lb where end_date = '12/31/9999'



if exists (select * from EDW_STAGING.dbo.sysobjects where name = 'current_payee')
drop table edw_staging.dbo.current_payee

select distinct payee_cd as companycode
into edw_staging.dbo.current_payee
from edw_preprod.dbo.ATT_payee where end_date = '12/31/9999'



if exists (select * from EDW_STAGING.dbo.sysobjects where name = 'current_origbroker')
drop table edw_staging.dbo.current_origbroker

select distinct orign_brkr_cd as companycode 
into edw_staging.dbo.current_origbroker
from edw_preprod.dbo.ATT_ORIGN_BRKR where end_date = '12/31/9999'


if exists (select * from EDW_STAGING.dbo.sysobjects where name = 'current_txnbroker')
drop table edw_staging.dbo.current_txnbroker

select distinct transaction_broker_code as companycode
into edw_staging.dbo.current_txnbroker
from edw_preprod.dbo.ATT_TRANSACTION_BROKER where end_date = '12/31/9999'


if exists (select * from EDW_STAGING.dbo.sysobjects where name = 'current_txnassured')
drop table edw_staging.dbo.current_txnassured

select distinct transaction_assured_code as companycode
into edw_staging.dbo.current_txnassured
from edw_preprod.dbo.ATT_TRANSACTION_assured where end_date = '12/31/9999'


if exists (select * from EDW_STAGING.dbo.sysobjects where name = 'current_policy')
drop table edw_staging.dbo.current_policy

select distinct plcy_cd as policycode
into edw_staging.dbo.current_policy
from edw_preprod.dbo.ATT_PLCY where end_date = '12/31/9999'



if exists (select * from EDW_STAGING.dbo.sysobjects where name = 'current_claim')
drop table edw_staging.dbo.current_claim

select distinct clm_cd as claimcode 
into edw_staging.dbo.current_claim
from edw_preprod.dbo.att_clm where end_date = '12/31/9999'





						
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


