-- Database: ETL
-- Schema: dbo
-- Procedure: ME_Update_LOOKUP_TREATY_ALLOCATED_PREMIUM


CREATE Procedure dbo.ME_Update_LOOKUP_TREATY_ALLOCATED_PREMIUM

AS
/*
*************************************************************************************************
* Database Name: ETL
* Procedure Name: dbo.ME_Update_LOOKUP_TREATY_ALLOCATED_PREMIUM
* Description: Update [EDW_PREPROD].[dbo].[ME_Update_LOOKUP_TREATY_ALLOCATED_PREMIUM]
* Update LOOKUP_TREATY_ALLOCATED_PREMIUM for Month End /Quarter End Processing 
*/

 DECLARE @vs_process_name VARCHAR(100) ,
        @vn_last_processed_event_id BIGINT ,
        @vn_max_event_id BIGINT ,
        @vdt_process_end_datetime DATETIME ,
        @vs_user_message VARCHAR(8000) ,
        @vn_error_severity INT ,
        @vn_error_state INT ,
        @vs_object_name VARCHAR(50)

		DECLARE  @accounting_period_code VARCHAR(10) ,@transaction_prm_usd Money

  
		SET @vs_process_name = OBJECT_SCHEMA_NAME(@@PROCID)+'.'+OBJECT_NAME(@@PROCID)
  

BEGIN TRY
	BEGIN TRANSACTION 


			select @accounting_period_code = accounting_period_code
			FROM EDW_PREPROD.dbo.accounting_periods ap_c
		 	WHERE  ap_c.accounting_period_date = (SELECT TOP 1 current_partition_date FROM  EDW_PREPROD..partition_manager )

		
			select @transaction_prm_usd  = sum(transaction_prm_usd)
			from [EDW_PREPROD].[dbo].[LOOKUP_TREATY_ALLOCATED_PREMIUM]
			where [AccountingPeriod] = @accounting_period_code
			and [treaty_id] = 153

			--If the total is 0, we need to submit this update in ME:
			IF @transaction_prm_usd = 0.00
				BEGIN 

					UPDATE [EDW_PREPROD].[dbo].[LOOKUP_TREATY_ALLOCATED_PREMIUM]
					set [layer2_adj_ratio] = 0,
						[layer2_adj_prem_usd] = 0
					where [AccountingPeriod] = @accounting_period_code
					and [treaty_id] = 153
				END
		
		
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
