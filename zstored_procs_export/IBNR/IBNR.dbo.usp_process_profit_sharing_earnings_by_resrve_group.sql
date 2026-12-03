-- Database: IBNR
-- Schema: dbo
-- Procedure: usp_process_profit_sharing_earnings_by_resrve_group


CREATE PROCEDURE dbo.usp_process_profit_sharing_earnings_by_resrve_group
	@Period VARCHAR(10)
AS

	/*****************************************************************************
	**		Name:	usp_process_profit_sharing_earnings_by_resrve_group
	**		Desc:	summarize earnings by reserve group the the profit sharing calculations
	**		Tables: IBNR.dbo.DW_EARNINGS_BY_RESERVE_GROUP
	**		        EDW_PREPROD.dbo.LOOKUP_DRAGON_DW_ALLOC_MAPPING_TABLE
	**		        EARNINGS.dbo.tbl_ep_gp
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
        @vdtLastDateofMonth AS DATETIME ,
        @v_period VARCHAR(8)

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
		
		TRUNCATE TABLE IBNR.dbo.DW_EARNINGS_BY_RESERVE_GROUP
			
		/******************************************************************************************************************
		Load earnings data into IBNR.dbo.DW_EARNINGS_BY_RESERVE_GROUP fot the period being processed
		*******************************************************************************************************************/

        INSERT INTO IBNR.dbo.DW_EARNINGS_BY_RESERVE_GROUP
		
                   (as_of_date
                   ,mapping_key
                   ,reserve_group
                   ,financial_product_group
                   ,transaction_insurer_code
                   ,transaction_branch_code
                   ,risk_location_state_code
                   ,assumed_direct_flag
                   ,drg_policy_product
                   ,drg_goal_product_grp
                   ,drg_plan_group
                   ,drg_line_of_business
                   ,drg_type_of_org_id
                   ,accident_year
                   ,accident_quarter
                   ,accident_month
                   ,policy_eff_year
                   ,policy_eff_quarter
                   ,policy_eff_month
                   ,earned_premium_usd)

        SELECT @vdtPeriodDate,
               map.MAPPINGKEY,
               map.RESERVEGROUP,
               earn.FinProdGroup,
               earn.TransactionInsurerCode,
               earn.TransactionBranchCode,
               earn.RiskLocationStateCode,
               earn.AssumedDirectFlag,
               earn.DRG_POLICY_PRODUCT,
               earn.DRG_GOAL_PRODUCT_GRP,
               earn.DRG_PLAN_GROUP,
               earn.DRG_LINE_OF_BUSINESS,
               earn.DRG_v_type_of_org_id,
               DATENAME(YEAR,earn.[Accounting Period Date]),
               DATENAME(QUARTER,earn.[Accounting Period Date]),
               month(earn.[Accounting Period Date]),
               DATENAME(YEAR,earn.[Inception Date]),
               DATENAME(QUARTER,earn.[Inception Date]),
               month(earn.[Inception Date]),
               sum(earn.[Earned Premium (USD)])

        from EARNINGS.dbo.tbl_ep_gp earn
            inner join EDW_PREPROD.dbo.LOOKUP_DRAGON_DW_ALLOC_MAPPING_TABLE map on earn.FinProdGroup = map.FINANCIAL_PRODUCT_GRP
		    
        where earn.AccountingPeriod <= @v_period and earn.PolicySource = 'DRAGON' and earn.[Earned Premium (USD)] <> 0
        
        group by map.MAPPINGKEY, map.RESERVEGROUP, earn.FinProdGroup, earn.TransactionInsurerCode, earn.TransactionBranchCode, 
                 earn.RiskLocationStateCode, earn.AssumedDirectFlag, earn.DRG_POLICY_PRODUCT, earn.DRG_GOAL_PRODUCT_GRP, 
                 earn.DRG_PLAN_GROUP, earn.DRG_LINE_OF_BUSINESS, earn.DRG_v_type_of_org_id, 
                 DATENAME(YEAR,earn.[Accounting Period Date]),DATENAME(QUARTER,earn.[Accounting Period Date]),month(earn.[Accounting Period Date]),
                 DATENAME(YEAR,earn.[Inception Date]),DATENAME(QUARTER,earn.[Inception Date]),month(earn.[Inception Date])

        having sum(earn.[Earned Premium (USD)]) <> 0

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
