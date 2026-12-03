-- Database: IBNR
-- Schema: dbo
-- Procedure: usp_process_profit_sharing_k_and_b


CREATE PROCEDURE dbo.usp_process_profit_sharing_k_and_b
	@Period VARCHAR(10)
AS

	/*****************************************************************************
	**		Name:	usp_process_profit_sharing_k_and_b
	**		Desc:	Profit sharing calculation for the K&B Senior Care program
	**		Tables: dbo.DW_PROFIT_SHARING_DETAIL
	**                      dbo.IBNR_Gross_History_EDW_Dragon_Format
	**                      dbo.DW_LOSSES_BY_RESERVE_GROUP
	**                      EARNINGS.dbo.tbl_ep_gp
	**                      dbo.DW_K_AND_B_POLICY_PERIODS
	**
	**		Date:		Author:			Description:
	**		----------	------------	---------------------------------------
	**		04/20/2012	Tom Pickrell	Initial version
	**		12/03/2014	Tom Pickrell	Update to retrieve ibnr from the new IBNR_History_Direct_Detail table
	**		03/18/2022	Tom Pickrell	Update to retrieve ibnr using inception date from att_plcy_edw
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
        @vdtLastDateofMonth AS DATETIME ,
        @v_period VARCHAR(10) ,
        @v_sun_period VARCHAR(10)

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
		
		set @v_period = convert(varchar(4),year(@vdtPeriodDate)) + '/' + case when month(@vdtPeriodDate) < 10 then '0' else '' end + convert(varchar(2),month(@vdtPeriodDate))
		
		set @v_sun_period = REPLACE(@v_period,'/','0')

		/******************************************************************************************************************
		Load earnings data into DW_PROFIT_SHARING_DETAIL table for the k&b senior care program for the period being processed
		*******************************************************************************************************************/

		INSERT INTO IBNR.dbo.DW_PROFIT_SHARING_DETAIL
		
			(financial_product_grp
			,accounting_period
			,category
			,accident_year
			,period
			,amount)
			
		select 'MMLTC',@vdtPeriodDate,'Earnings',earn.accident_year,periods.period,sum(earn.earned_premium_usd)
			FROM IBNR.dbo.DW_EARNINGS_BY_RESERVE_GROUP earn
				inner join IBNR.dbo.DW_K_AND_B_POLICY_PERIODS periods on 
					earn.policy_eff_year = periods.policy_eff_year and
					earn.policy_eff_month = periods.policy_eff_month
			WHERE earn.financial_product_group = 'MMLTC'
			group by earn.accident_year,periods.period

		SET @v_rows_processed = ROWCOUNT_BIG()

		/******************************************************************************************************************
		Load ibnr data into DW_PROFIT_SHARING_DETAIL table for the k&b senior care program for the period being processed
		*******************************************************************************************************************/

		INSERT INTO IBNR.dbo.DW_PROFIT_SHARING_DETAIL
		
			(financial_product_grp
			,accounting_period
			,category
			,accident_year
			,period
			,amount)
			
		select 'MMLTC',@vdtPeriodDate,'IBNR',ibnr.AccidentYear,periods.period,sum(ibnr.GrossIBNR)
			FROM IBNR.dbo.IBNR_History_Direct_Detail ibnr
				inner join EDW_PREPROD.dbo.ATT_PLCY_EDW att_plcy on
					ibnr.PolicyNumber = att_plcy.plcy_nbr collate database_default
				inner join IBNR.dbo.DW_K_AND_B_POLICY_PERIODS periods on 
					DATENAME(YEAR,att_plcy.INCEPT__1) = periods.policy_eff_year and
					month(att_plcy.INCEPT__1) = periods.policy_eff_month
			WHERE ibnr.sunPeriod = @v_sun_period
			and ibnr.FinProdGroup = 'MMLTC'
			and ibnr.allocationsource = 'DRAGON GRS'
			group by ibnr.ACCIDENTYEAR,periods.period

		SET @v_rows_processed = @v_rows_processed + ROWCOUNT_BIG()
        
		/******************************************************************************************************************
		Load loss data into DW_PROFIT_SHARING_DETAIL table for the k&b senior care program for the period being processed
		*******************************************************************************************************************/

		INSERT INTO IBNR.dbo.DW_PROFIT_SHARING_DETAIL
		
			(financial_product_grp
			,accounting_period
			,category
			,accident_year
			,period
			,amount)
			
		select 'MMLTC',@vdtPeriodDate,'Losses',reporting_year,period,sum(reserve_no_recoveries)
			FROM IBNR.dbo.DW_LOSSES_BY_RESERVE_GROUP losses
				inner join IBNR.dbo.DW_K_AND_B_POLICY_PERIODS periods on 
					losses.policy_effective_year = periods.policy_eff_year and
					losses.policy_effective_month = periods.policy_eff_month
			WHERE losses.financial_product_group = 'MMLTC'
			group by reporting_year,period
			
 		SET @v_rows_processed = @v_rows_processed + ROWCOUNT_BIG()
        
		/******************************************************************************************************************
		Load gross written premium data into DW_PROFIT_SHARING_DETAIL table for the k&b senior care program for the period being processed
		*******************************************************************************************************************/

		INSERT INTO IBNR.dbo.DW_PROFIT_SHARING_DETAIL
		
			(financial_product_grp
			,accounting_period
			,category
			,accident_year
			,period
			,amount)
			
		select 'MMLTC',@vdtPeriodDate,'GWP',ACCIDENTYEAR,period,sum([Premium (USD)])
                	from (select DATENAME(YEAR,[Accounting Period Date]) as ACCIDENTYEAR,
                	             DATENAME(YEAR,[Inception Date]) as POLICYEFFYEAR,
                                     month([Inception Date]) as POLICYEFFMONTH,[Premium (USD)]
                        	FROM EARNINGS.dbo.tbl_ep_gp
                        	where PolicySource = 'DRAGON'
                                and AccountingPeriod <= @v_period
                                and FinProdGroup = 'MMLTC'
                        	and [Premium (USD)] <> 0) gwp
					inner join IBNR.dbo.DW_K_AND_B_POLICY_PERIODS periods on 
						gwp.POLICYEFFYEAR = periods.policy_eff_year and
						gwp.POLICYEFFMONTH = periods.policy_eff_month
            		group by ACCIDENTYEAR,period
			
 		SET @v_rows_processed = @v_rows_processed + ROWCOUNT_BIG()
        
		SET @v_user_message = 'Profit sharing details for the k&b senior care program for period ' + @Period + ' has been loaded'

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

