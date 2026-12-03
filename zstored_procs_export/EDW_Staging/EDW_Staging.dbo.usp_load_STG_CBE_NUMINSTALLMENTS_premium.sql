-- Database: EDW_Staging
-- Schema: dbo
-- Procedure: usp_load_STG_CBE_NUMINSTALLMENTS_premium

​
CREATE PROCEDURE dbo.usp_load_STG_CBE_NUMINSTALLMENTS_premium
AS 
​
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
​
    SET @vn_error = 0
    SET @vs_process_name = OBJECT_SCHEMA_NAME(@@PROCID)+'.'+OBJECT_NAME(@@PROCID)
    SET @vn_rows_processed = 0
    SET @vdt_process_start_datetime = CURRENT_TIMESTAMP
​
    BEGIN TRY 
​
        BEGIN TRANSACTION 
​
--Singapore
Insert into 
	edw_staging.dbo.STG_CBE_NUMINSTALLMENTS
(
	NumInstallmentsCode,
	NumInstallmentsName
)
Select distinct 
	pol.instot as NumInstallmentsCode,
Case when pol.instot='1' then cast(pol.instot as Varchar(50)) + ' installments'
when pol.instot='2' then cast(pol.instot as Varchar(50)) + ' installments'
when pol.instot='3' then cast(pol.instot as Varchar(50)) + ' installments'
when pol.instot='4' then cast(pol.instot as Varchar(50)) + ' installments' 
when pol.instot='5' then cast(pol.instot as Varchar(50)) + ' installments'
when pol.instot='6' then cast(pol.instot as Varchar(50)) + ' installments'
when pol.instot='7' then cast(pol.instot as Varchar(50)) + ' installments'
when pol.instot='8' then cast(pol.instot as Varchar(50)) + ' installments' 
when pol.instot='9' then cast(pol.instot as Varchar(50)) + ' installments' 
when pol.instot='10' then cast(pol.instot as Varchar(50)) + ' installments'
when pol.instot='11' then cast(pol.instot as Varchar(50)) + ' installments'
when pol.instot='12' then cast(pol.instot as Varchar(50)) + ' installments'
when pol.instot='18' then cast(pol.instot as Varchar(50)) + ' installments'
when pol.instot='20' then cast(pol.instot as Varchar(50)) + ' installments'
when pol.instot='24' then cast(pol.instot as Varchar(50)) + ' installments'
end as NumInstallmentsName
from 
	AW_SRC.premium_singapore.uwm100 pol
Where
	1=1
AND NOT EXISTS (Select distinct NumInstallmentsCode from edw_staging.dbo.STG_CBE_NUMINSTALLMENTS NUM
				Where pol.instot=NUM.NumInstallmentsCode)

--Labuan
Insert into 
	edw_staging.dbo.STG_CBE_NUMINSTALLMENTS
(
	NumInstallmentsCode,
	NumInstallmentsName
)
Select distinct 
	pol.instot as NumInstallmentsCode,
Case when pol.instot='1' then cast(pol.instot as Varchar(50)) + ' installments'
when pol.instot='2' then cast(pol.instot as Varchar(50)) + ' installments'
when pol.instot='3' then cast(pol.instot as Varchar(50)) + ' installments'
when pol.instot='4' then cast(pol.instot as Varchar(50)) + ' installments' 
when pol.instot='5' then cast(pol.instot as Varchar(50)) + ' installments'
when pol.instot='6' then cast(pol.instot as Varchar(50)) + ' installments'
when pol.instot='7' then cast(pol.instot as Varchar(50)) + ' installments'
when pol.instot='8' then cast(pol.instot as Varchar(50)) + ' installments' 
when pol.instot='9' then cast(pol.instot as Varchar(50)) + ' installments' 
when pol.instot='10' then cast(pol.instot as Varchar(50)) + ' installments'
when pol.instot='11' then cast(pol.instot as Varchar(50)) + ' installments'
when pol.instot='12' then cast(pol.instot as Varchar(50)) + ' installments'
when pol.instot='18' then cast(pol.instot as Varchar(50)) + ' installments'
when pol.instot='20' then cast(pol.instot as Varchar(50)) + ' installments'
when pol.instot='24' then cast(pol.instot as Varchar(50)) + ' installments'
end as NumInstallmentsName
from 
	AW_SRC.premium_Labuan.uwm100 pol
Where
	1=1
AND NOT EXISTS (Select distinct NumInstallmentsCode from edw_staging.dbo.STG_CBE_NUMINSTALLMENTS NUM
				Where pol.instot=NUM.NumInstallmentsCode)

--Hongkong
Insert into 
	edw_staging.dbo.STG_CBE_NUMINSTALLMENTS
(
	NumInstallmentsCode,
	NumInstallmentsName
)
Select distinct 
	pol.instot as NumInstallmentsCode,
Case when pol.instot='1' then cast(pol.instot as Varchar(50)) + ' installments'
when pol.instot='2' then cast(pol.instot as Varchar(50)) + ' installments'
when pol.instot='3' then cast(pol.instot as Varchar(50)) + ' installments'
when pol.instot='4' then cast(pol.instot as Varchar(50)) + ' installments' 
when pol.instot='5' then cast(pol.instot as Varchar(50)) + ' installments'
when pol.instot='6' then cast(pol.instot as Varchar(50)) + ' installments'
when pol.instot='7' then cast(pol.instot as Varchar(50)) + ' installments'
when pol.instot='8' then cast(pol.instot as Varchar(50)) + ' installments' 
when pol.instot='9' then cast(pol.instot as Varchar(50)) + ' installments' 
when pol.instot='10' then cast(pol.instot as Varchar(50)) + ' installments'
when pol.instot='11' then cast(pol.instot as Varchar(50)) + ' installments'
when pol.instot='12' then cast(pol.instot as Varchar(50)) + ' installments'
when pol.instot='18' then cast(pol.instot as Varchar(50)) + ' installments'
when pol.instot='20' then cast(pol.instot as Varchar(50)) + ' installments'
when pol.instot='24' then cast(pol.instot as Varchar(50)) + ' installments'
end as NumInstallmentsName
from 
	AW_SRC.premium_hongkong.uwm100 pol
Where
	1=1
AND NOT EXISTS (Select distinct NumInstallmentsCode from edw_staging.dbo.STG_CBE_NUMINSTALLMENTS NUM
				Where pol.instot=NUM.NumInstallmentsCode)
						
		/*Gather info for etl_controller*/
			
        SET @vn_rows_processed = ROWCOUNT_BIG()
        SET @vn_last_processed_event_id = SCOPE_IDENTITY()
        SET @vdt_process_end_datetime = CURRENT_TIMESTAMP
        SELECT  @vn_max_event_id = ISNULL(@vn_last_processed_event_id,
                                         @vn_max_event_id)
                                         
		SELECT @vdt_data_datetime = (SELECT sql_date FROM etl.dbo.DAY WHERE today = 1)    
​
		/*Update etl_controller:*/
                       
		EXEC etl.dbo.update_etl_controller @ps_process_name = @vs_process_name,
           @pn_rows_processed = @vn_rows_processed,
           @pdt_data_datetime = @vdt_data_datetime,
           @pdt_process_start_datetime = @vdt_process_start_datetime,
           @pdt_process_end_datetime = @vdt_process_end_datetime,
           @pn_error_number = @vn_error, @ps_comment = NULL,
           @pn_max_processed_event_id = @vn_max_event_id						
						
        COMMIT TRANSACTION 
​
    END TRY
​
    BEGIN CATCH
        
        IF @@TRANCOUNT > 0 
            BEGIN
                ROLLBACK TRANSACTION ;
            END
​
        SET @vdt_process_end_datetime = CURRENT_TIMESTAMP
​
        SET @vs_user_message = 'Error: Loading table_name between '
            + CAST(@vn_last_processed_event_id + 1 AS VARCHAR) + ' and '
            + CAST(@vn_max_event_id AS VARCHAR) + '.'
​
		/*Update etl_controller:*/
​
         EXEC etl.dbo.update_etl_controller @ps_process_name = @vs_process_name,
            @pn_rows_processed = @vn_rows_processed,
            @pdt_process_start_datetime = @vdt_process_start_datetime,
            @pdt_data_datetime = @vdt_data_datetime,
            @pdt_process_end_datetime = @vdt_process_end_datetime,
            @pn_error_number = @vn_error, @ps_comment = @vs_user_message,
            @pn_max_processed_event_id = @vn_max_event_id
            
		/*Log error in error_log table */
​
        EXEC etl.dbo.insert_error_log @process_name = @vs_process_name,
            @object_name = @vs_object_name, @user_message = @vs_user_message,
            @status = 0, @remedy = 'Contact EDW team'
​
		/*Raise error to SQL Agent*/
​
        SET @vs_user_message = ERROR_MESSAGE() ;
        SET @vn_error_severity = ERROR_SEVERITY() ;
        SET @vn_error_state = ERROR_STATE() ;
​
        RAISERROR ( @vs_user_message, @vn_error_severity, @vn_error_state )
​
    END CATCH	
​
​
