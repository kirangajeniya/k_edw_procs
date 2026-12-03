-- Database: IBNR
-- Schema: dbo
-- Procedure: usp_process_policy_year


CREATE PROCEDURE dbo.usp_process_policy_year
	@p_period VARCHAR(10), @p_total_Paid_Ulae money
AS

	/*****************************************************************************
	**		Name:	usp_process_policy_year
	**		Desc:	Load policy year experience data for accounting period
	**				in summary table
	**
	**		Date:		Author:			Description:
	**		----------	------------	---------------------------------------
	**		05/04/2012	Tom Pickrell	Initial version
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
        @vdtLastDateofQuarter AS DATE ,
        @v_accounting_period VARCHAR(8) ,
        @v_sun_period VARCHAR(10) ,
        @vn_earnings_reserve_group_period  DATETIME ,
        @vn_losses_reserve_group_period  DATETIME 

    SET @v_error = 0
    SET @v_process_name = OBJECT_SCHEMA_NAME(@@PROCID)+'.'+OBJECT_NAME(@@PROCID)
    SET @v_rows_processed = 0
    SET @v_process_start_datetime = CURRENT_TIMESTAMP

    BEGIN TRY 

        BEGIN TRANSACTION
					    
		IF isdate(@p_period) = 0 
		BEGIN
			SET @v_user_message = 'Proc abort - Period date supplied is not a valid date: ' + @p_period
			GOTO ENDPROC----do not run the proc
		END
		
		SET @vdtPeriodDate = @p_period
		SET @vdtLastDateofQuarter = Dateadd(ms,-3,Dateadd(qq, Datediff(qq,0,@vdtPeriodDate)+1, 0))

		IF @vdtPeriodDate <> @vdtLastDateofQuarter
		BEGIN
			SET @v_user_message = 'Proc abort - Period date supplied must be the last date of the quarter: ' + @p_period
			GOTO ENDPROC----do not run the proc
		END
			
		set @v_accounting_period = convert(varchar(4),year(@vdtPeriodDate)) + '/' + case when month(@vdtPeriodDate) < 10 then '0' else '' end + convert(varchar(2),month(@vdtPeriodDate))
		
		set @v_sun_period = REPLACE(@v_accounting_period,'/','0')

        update IBNR.dbo.DW_TOTAL_ULAE
            set as_of_date = @vdtPeriodDate,
                SunPeriod = @v_sun_period,
                AccountingPeriod = @v_accounting_period,
                total_ulae = @p_total_Paid_Ulae
              
		IF @@ROWCOUNT=0
		BEGIN
			SET @v_user_message = 'Proc abort - Unable to update IBNR.dbo.DW_TOTAL_ULAE table'
			GOTO ENDPROC----do not run the proc
		END

		/******************************************************************************************************************
		Determine if the earnings by reserve group is loaded for the desired period, if not load it
		*******************************************************************************************************************/

		SELECT @vn_earnings_reserve_group_period=MAX(as_of_date)
		FROM IBNR.dbo.DW_EARNINGS_BY_RESERVE_GROUP

		IF @vn_earnings_reserve_group_period<>@vdtPeriodDate
		BEGIN
			EXEC IBNR.dbo.usp_process_profit_sharing_earnings_by_resrve_group @p_period
		END

		/******************************************************************************************************************
		Determine if the losses by reserve group is loaded for the desired period, if not load it
		*******************************************************************************************************************/

		SELECT @vn_losses_reserve_group_period=MAX(as_of_date)
		FROM IBNR.dbo.DW_LOSSES_BY_RESERVE_GROUP

		IF @vn_losses_reserve_group_period<>@vdtPeriodDate
		BEGIN
			EXEC IBNR.dbo.usp_process_profit_sharing_losses_by_resrve_group @p_period
		END

		/******************************************************************************************************************
		Delete any previously loaded data in the DW_POLICY_YEAR_SUMMARY table for the period being processed
		*******************************************************************************************************************/

		DELETE FROM IBNR.dbo.DW_POLICY_YEAR_SUMMARY
			WHERE as_of_date = @vdtPeriodDate

		/******************************************************************************************************************
		Load the policy year data for the desired period
		*******************************************************************************************************************/

		INSERT INTO IBNR.dbo.DW_POLICY_YEAR_SUMMARY
		
	               (as_of_date
	               ,accident_year
	               ,mapping_key
	               ,reserve_group
	               ,policy_eff_year
	               ,earnings
	               ,incurred
	               ,recoveries
	               ,ibnr
	               ,paid_ulae
	               ,ulae_reserve
	               ,total_gross_ultimate
	               ,ceded_earned_premium
	               ,ceded_prior_ep_changes
	               ,ceded_ibnr
	               ,ceded_losses
	               ,total_ceded_ultimate
	               ,total_net_ultimate)

        SELECT @vdtPeriodDate,
               V_POLICY_YEAR_GROSS_ULTIMATE.AY,
               V_POLICY_YEAR_GROSS_ULTIMATE.MAPPINGKEY,
               V_POLICY_YEAR_GROSS_ULTIMATE.RESERVEGROUP,
               V_POLICY_YEAR_GROSS_ULTIMATE.PY,
               V_POLICY_YEAR_GROSS_ULTIMATE.EARNINGS,
               V_POLICY_YEAR_GROSS_ULTIMATE.INCURRED,
               V_POLICY_YEAR_GROSS_ULTIMATE.RECOVERIES,
               V_POLICY_YEAR_GROSS_ULTIMATE.IBNR,
               V_POLICY_YEAR_GROSS_ULTIMATE.PAIDULAE, 
               V_POLICY_YEAR_GROSS_ULTIMATE.ULAERESERVE, 
               V_POLICY_YEAR_GROSS_ULTIMATE.TOTALGROSSULTIMATE,
               isnull(V_POLICY_YEAR_CEDED_ULTIMATE.CEDEDEARNEDPREMIUM,0) as CEDEDEARNEDPREMIUM, 
               isnull(V_POLICY_YEAR_CEDED_ULTIMATE.CEDEDPRIOREPCHANGES,0) as CededPriorEPChanges,
               isnull(V_POLICY_YEAR_CEDED_ULTIMATE.CEDEDIBNR,0) as CEDEDIBNR, 
               isnull(V_POLICY_YEAR_CEDED_ULTIMATE.CEDEDLOSSES,0) as CEDEDLOSSES,
               isnull(V_POLICY_YEAR_CEDED_ULTIMATE.TOTALCEDEDULTIMATE,0) as TOTALCEDEDULTIMATE,
               TOTALGROSSULTIMATE-isnull(TOTALCEDEDULTIMATE,0) as TotalNetUltimate
        FROM IBNR.dbo.V_POLICY_YEAR_GROSS_ULTIMATE
        left outer join IBNR.dbo.V_POLICY_YEAR_CEDED_ULTIMATE on
            V_POLICY_YEAR_GROSS_ULTIMATE.AY = V_POLICY_YEAR_CEDED_ULTIMATE.AY and
            V_POLICY_YEAR_GROSS_ULTIMATE.MAPPINGKEY = V_POLICY_YEAR_CEDED_ULTIMATE.MAPPINGKEY and
            V_POLICY_YEAR_GROSS_ULTIMATE.PY = V_POLICY_YEAR_CEDED_ULTIMATE.PY
        WHERE V_POLICY_YEAR_GROSS_ULTIMATE.EARNINGS <> 0 or
              V_POLICY_YEAR_GROSS_ULTIMATE.INCURRED <> 0 or 
              V_POLICY_YEAR_GROSS_ULTIMATE.RECOVERIES <> 0 or 
              V_POLICY_YEAR_GROSS_ULTIMATE.IBNR <> 0 or 
              V_POLICY_YEAR_GROSS_ULTIMATE.PAIDULAE <> 0 or 
              V_POLICY_YEAR_GROSS_ULTIMATE.ULAERESERVE <> 0 or 
              V_POLICY_YEAR_GROSS_ULTIMATE.TOTALGROSSULTIMATE <> 0 or 
              isnull(V_POLICY_YEAR_CEDED_ULTIMATE.CEDEDEARNEDPREMIUM,0) <> 0 or
              isnull(V_POLICY_YEAR_CEDED_ULTIMATE.CEDEDPRIOREPCHANGES,0) <> 0 or
              isnull(V_POLICY_YEAR_CEDED_ULTIMATE.CEDEDIBNR,0) <> 0 or
              isnull(V_POLICY_YEAR_CEDED_ULTIMATE.CEDEDLOSSES,0) <> 0 or
              isnull(V_POLICY_YEAR_CEDED_ULTIMATE.TOTALCEDEDULTIMATE,0) <> 0
        order by V_POLICY_YEAR_GROSS_ULTIMATE.AY,V_POLICY_YEAR_GROSS_ULTIMATE.PY,V_POLICY_YEAR_GROSS_ULTIMATE.MAPPINGKEY
        
        SET @v_rows_processed = ROWCOUNT_BIG()

		SET @v_user_message = 'Policy Year data has been successfully stored for ' + @p_period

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

