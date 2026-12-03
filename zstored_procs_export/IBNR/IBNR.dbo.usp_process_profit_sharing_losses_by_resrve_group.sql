-- Database: IBNR
-- Schema: dbo
-- Procedure: usp_process_profit_sharing_losses_by_resrve_group


CREATE PROCEDURE dbo.usp_process_profit_sharing_losses_by_resrve_group
	@Period VARCHAR(10)
AS

	/*****************************************************************************
	**		Name:	usp_process_profit_sharing_losses_by_resrve_group
	**		Desc:	summarize losses by reserve group for the profit sharing calculations
	**		Tables: IBNR.dbo.DW_LOSSES_BY_RESERVE_GROUP
	**                      EDW_PREPROD.dbo.LOOKUP_DRAGON_DW_ALLOC_MAPPING_TABLE
	**                      SRC_DRW_DB.dbo.V_EDW_CLAIM_MASTER
	**                      SRC_DRW_DB.dbo.V_EDW_CLAIM_GROSS_RESERVES
	**                      SRC_DRW_DB.dbo.V_EDW_CLAIM_GROSS_PAYMENTS
	**
	**		Date:		Author:			Description:
	**		----------	------------	---------------------------------------
	**		04/20/2012	Tom Pickrell	Initial version
	**
	**
	******************************************************************************/


    SET NOCOUNT ON
    SET ANSI_WARNINGS OFF 
	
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
        @v_object_name VARCHAR(50) ,
        @vdtPeriodDate AS DATETIME ,
        @vdtLastDateofMonth AS DATETIME

    SET @v_error = 0
    SET @v_process_name = OBJECT_SCHEMA_NAME(@@PROCID)+'.'+OBJECT_NAME(@@PROCID)
    SET @v_rows_processed = 0
    SET @v_process_start_datetime = CURRENT_TIMESTAMP

    BEGIN TRY 

        BEGIN TRANSACTION 
					    
		IF isdate(@Period) = 0 
		BEGIN
			SET @v_user_message = 'Proc abort - Period date supplied is not a valid date: ' + @Period
			GOTO ENDPROC----do not run the proc
		END
		
		SET @vdtPeriodDate = @Period
		SET @vdtLastDateofMonth = DateAdd(Month, 1, @vdtPeriodDate - Day(@vdtPeriodDate) + 1) -1

		IF @vdtPeriodDate <> @vdtLastDateofMonth
		BEGIN
			SET @v_user_message = 'Proc abort - Period date supplied must be the last date of the month: ' + @Period
			GOTO ENDPROC----do not run the proc
		END
		
		TRUNCATE TABLE IBNR.dbo.DW_LOSSES_BY_RESERVE_GROUP
			
		/******************************************************************************************************************
		Load loss data into IBNR.dbo.DW_LOSSES_BY_RESERVE_GROUP fot the period being processed
		*******************************************************************************************************************/

		INSERT INTO IBNR.dbo.DW_LOSSES_BY_RESERVE_GROUP
		
	               (as_of_date
	               ,mapping_key
	               ,reserve_group
	               ,financial_product_group
	               ,insured_state
	               ,carrier_abbrev
	               ,reporting_year
	               ,reporting_quarter
	               ,reporting_month
	               ,policy_effective_year
	               ,policy_effective_quarter
	               ,policy_effective_month
	               ,total_reserve
	               ,total_recoveries
	               ,total_paid
	               ,reserve_no_recoveries
	               ,paid_no_recoveries)

		select @vdtPeriodDate,MAPPINGKEY,RESERVEGROUP,finprodgrp,insured_state_code,carrier,RY,RQ,RM,PY,PQ,PM,
                       TotalReserve,TotalRecoveries,TotalPaid,TotalReserve-TotalRecoveries as Reserve_no_Recoveries,
                       TotalPaid-TotalRecoveries AS Paid_no_Recoveries from
		            (select finprodgrp,insured_state_code,carrier,RY,RQ,RM,PY,PQ,PM,
		                    sum(reserve_amount1+reserve_amount2+reserve_amount3) as TotalReserve,
		                    sum(recovery_amount1+recovery_amount2+recovery_amount3) as TotalRecoveries,
		                    sum(payment_amount1+payment_amount2+payment_amount3) as TotalPaid
		                  from (select res.FINPRODGRP,
		                               case when claim.INSURANCE_TYPE_DESC = 'Property' then claim.ACCIDENT_STATE else claim.INSURED_STATE end as insured_state_code,
		                               res.carrier,
		                               DATENAME(YEAR,claim.ACCIDENTDATE) as RY,
		                               DATENAME(QUARTER,claim.ACCIDENTDATE) as RQ,
		                               month(claim.ACCIDENTDATE) as RM,
		                               DATENAME(YEAR,claim.[POLICY_EFFECTIVE_DATE]) as PY,
		                               DATENAME(QUARTER,claim.[POLICY_EFFECTIVE_DATE]) as PQ,
		                               month(claim.[POLICY_EFFECTIVE_DATE]) as PM,
		                               case when res.RESERVECATEGORY = 'Indemnity' then cast(res.amount as money) else 0 end as reserve_amount1,
		                               case when res.RESERVECATEGORY = 'Defense' then cast(res.amount as money) else 0 end as reserve_amount2,
		                               case when res.RESERVECATEGORY = 'LAE' then cast(res.amount as money) else 0 end as reserve_amount3,
		                               case when res.RESERVECATEGORY = 'Deductible - Indemnity' then cast(res.amount as money) else 0 end as reserve_amount4,
		                               case when res.RESERVECATEGORY = 'Deductible - Defense' then cast(res.amount as money) else 0 end as reserve_amount5,
		                               cast(0 as money) as payment_amount1,cast(0 as money) as payment_amount2,cast(0 as money) as payment_amount3,
		                               cast(0 as money) as payment_amount4,cast(0 as money) as payment_amount5,
		                               cast(0 as money) as recovery_amount1,cast(0 as money) as recovery_amount2,cast(0 as money) as recovery_amount3,
		                               cast(0 as money) as recovery_amount4,cast(0 as money) as recovery_amount5
		                        from SRC_DRW_DB.dbo.V_EDW_CLAIM_GROSS_RESERVES res
		                             inner join SRC_DRW_DB.dbo.V_EDW_CLAIM_MASTER claim on res.CLAIMNO = claim.CLAIMNO
		                        where res.PROCESSED_DATE <= @vdtPeriodDate
		                        union all
		                        select pay.FINPRODGRP,
		                               case when claim.INSURANCE_TYPE_DESC = 'Property' then claim.ACCIDENT_STATE else claim.INSURED_STATE end as insured_state_code,
		                               pay.carrier,
		                               DATENAME(YEAR,claim.ACCIDENTDATE) as RY,
		                               DATENAME(QUARTER,claim.ACCIDENTDATE) as RQ,
		                               month(claim.ACCIDENTDATE) as RM,
		                               DATENAME(YEAR,claim.[POLICY_EFFECTIVE_DATE]) as PY,
		                               DATENAME(QUARTER,claim.[POLICY_EFFECTIVE_DATE]) as PQ,
		                               month(claim.[POLICY_EFFECTIVE_DATE]) as PM,
		                               cast(0 as money) as reserveAmt1,cast(0 as money) as reserveAmt2,cast(0 as money) as reserveAmt3,
		                               cast(0 as money) as reserveAmt4,cast(0 as money) as reserveAmt5,
		                               case when pay.RESERVECATEGORY = 'Indemnity' then cast(pay.AMOUNTPAID as money) else 0 end as payment_amount1,
		                               case when pay.RESERVECATEGORY = 'Defense' then cast(pay.AMOUNTPAID as money) else 0 end as payment_amount2,
		                               case when pay.RESERVECATEGORY = 'LAE' then cast(pay.AMOUNTPAID as money) else 0 end as payment_amount3,
		                               case when pay.RESERVECATEGORY = 'Deductible - Indemnity' then cast(pay.AMOUNTPAID as money) else 0 end as payment_amount4,
		                               case when pay.RESERVECATEGORY = 'Deductible - Defense' then cast(pay.AMOUNTPAID as money) else 0 end as payment_amount5,
		                               case when pay.RESERVECATEGORY = 'Indemnity' then cast(pay.AMOUNTRECOVERED as money) else 0 end as recovery_amount1,
		                               case when pay.RESERVECATEGORY = 'Defense' then cast(pay.AMOUNTRECOVERED as money) else 0 end as recovery_amount2,
		                               case when pay.RESERVECATEGORY = 'LAE' then cast(pay.AMOUNTRECOVERED as money) else 0 end as recovery_amount3,
		                               case when pay.RESERVECATEGORY = 'Deductible - Indemnity' then cast(pay.AMOUNTRECOVERED as money) else 0 end as recovery_amount4,
		                               case when pay.RESERVECATEGORY = 'Deductible - Defense' then cast(pay.AMOUNTRECOVERED as money) else 0 end as recovery_amount5
		                        from SRC_DRW_DB.dbo.V_EDW_CLAIM_GROSS_PAYMENTS pay
		                             inner join SRC_DRW_DB.dbo.V_EDW_CLAIM_MASTER claim on pay.CLAIMNO = claim.CLAIMNO
		                        where pay.PROCESSED_DATE <= @vdtPeriodDate) losses
		            group by finprodgrp,insured_state_code,carrier,RY,RQ,RM,PY,PQ,PM) a
		                inner join EDW_PREPROD.dbo.LOOKUP_DRAGON_DW_ALLOC_MAPPING_TABLE on a.finprodgrp = LOOKUP_DRAGON_DW_ALLOC_MAPPING_TABLE.FINANCIAL_PRODUCT_GRP

        SET @v_rows_processed = ROWCOUNT_BIG()

    ENDPROC:

			/*Gather info for etl_controller*/
			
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
            @pn_error_number = @v_error, @ps_comment = @v_user_message,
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

