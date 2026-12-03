-- Database: AW_EDW
-- Schema: legacy
-- Procedure: usp_load_reins_summary


CREATE PROCEDURE legacy.usp_load_reins_summary
AS

	/*****************************************************************************
	**		Name:	legacy.usp_load_reins_summary
	**		Desc:	Create monthly reinsurance summary data
	**		Tables:  
	**			AW_EDW.legacy.reins_summary_totals_acctg
	**	 		
	**
	**		Date:		Author:			Description:
	**		----------	------------	---------------------------------------
	**		03/07/2012	Tom Pickrell		initial version
	**		08/29/2012	Tom Pickrell		Change earnings table to AW_EDW.legacy.darwin_earned_premiums to see if we need to run the proc
	**		03/02/2013	Tom Pickrell		Update proc for dragon original currency amounts
	**		06/04/2013	Tom Pickrell		Update join on LOOKUP_DRAGON_RI_TREATY table
	**		07/06/2021	Tom Pickrell		Add code to update gross and ceded earnings built control rows
	**
	**
	******************************************************************************/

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
        @v_object_name VARCHAR(50) ,
        @v_summary_data_found INT = 0 ,
        @v_start_period VARCHAR(8) = '1900/01' ,
        @v_gross_earnings_max_period  VARCHAR(8) ,
        @v_gross_earnings_etl_built_period  VARCHAR(8) ,
        @v_ceded_earnings_max_period  VARCHAR(8) ,
        @v_ceded_earnings_etl_built_period  VARCHAR(8) ,
        @v_summary_table_max_period  VARCHAR(8) 

    SET @v_error = 0
    SET @v_process_name = OBJECT_SCHEMA_NAME(@@PROCID)+'.'+OBJECT_NAME(@@PROCID)
    SET @v_rows_processed = 0
    SET @v_process_start_datetime = CURRENT_TIMESTAMP

    BEGIN TRY 

        BEGIN TRANSACTION 
        
		SELECT @v_gross_earnings_max_period=MAX(accounting_period)
		FROM AW_EDW.legacy.darwin_earned_premiums
		where ri_policy_section_detail_code = 'Not classified at this level'

        SELECT @v_gross_earnings_etl_built_period=etlData
            FROM EDW_Staging.dbo._ETLControl
            where etlKey = 'GrossEarningsBuiltPeriod'

		IF @v_gross_earnings_max_period > @v_gross_earnings_etl_built_period
		BEGIN
			update EDW_Staging.dbo._ETLControl
			SET etlData = @v_gross_earnings_max_period, 
			    LastUpdated = GETDATE()
			where etlKey = 'GrossEarningsBuiltPeriod'    
		END			

		SELECT @v_ceded_earnings_max_period=MAX(accounting_period)
		FROM AW_EDW.legacy.darwin_earned_premiums
		where ri_policy_section_detail_code <> 'Not classified at this level'

        SELECT @v_ceded_earnings_etl_built_period=etlData
            FROM EDW_Staging.dbo._ETLControl
            where etlKey = 'CededEarningsBuiltPeriod'

		IF @v_ceded_earnings_max_period > @v_ceded_earnings_etl_built_period
		BEGIN
			update EDW_Staging.dbo._ETLControl
			SET etlData = @v_ceded_earnings_max_period, 
			    LastUpdated = GETDATE()
			where etlKey = 'CededEarningsBuiltPeriod'    
		END			

		/******************************************************************************************************************
		Determine if data needs to be loaded into the summary table for the first time - if so process initial table load.
		*******************************************************************************************************************/

		SELECT TOP 1 @v_summary_data_found=1
		FROM AW_EDW.legacy.reins_summary_totals_acctg

		IF @v_summary_data_found=0
		BEGIN
			GOTO LOADDATA
		END			

		/******************************************************************************************************************
		Determine if data needs to be loaded for the last earnings month loaded 
		Compare max period in the dragon_ceded_earnings table to the max period in the summary table
		if max period in the dragon_ceded_earnings > max period in the summary table, then run the proc
		*******************************************************************************************************************/

		SELECT @v_summary_table_max_period=MAX(accounting_period)
		FROM AW_EDW.legacy.reins_summary_totals_acctg

		IF @v_summary_table_max_period>=@v_ceded_earnings_max_period 
		BEGIN
			SET @v_user_message = 'reins_summary_totals_acctg table does not need to be updated'
			GOTO ENDPROC----do not run the proc
		END			
			
		SET @v_start_period = @v_ceded_earnings_max_period
		
    LOADDATA:

		INSERT INTO AW_EDW.legacy.reins_summary_totals_acctg

			   (policy_source
			   ,accounting_period
			   ,accounting_period_date
			   ,ceded_policy_number
			   ,ri_policy_section_detail_code
			   ,ri_policy_section_name
			   ,treaty_id
			   ,layer_num
			   ,treaty_name
			   ,fin_treaty
			   ,policy_effective_year
			   ,insurer_code
			   ,branch_code
			   ,fin_prod_group
			   ,original_currency_code
			   ,ceded_premium_usd
			   ,ceded_premium_orig
			   ,earned_ceded_premium_usd
			   ,earned_ceded_premium_orig
			   ,ceded_acquisition_cost_usd
			   ,ceded_acquisition_cost_orig
			   ,earned_ceded_acquisition_cost_usd
			   ,earned_ceded_acquisition_cost_orig
			   ,subject_premium
			   ,subject_premium_earned)
		           
		SELECT sumtots.PolicySource,
			   sumtots.AccountingPeriod,
			   sumtots.[Accounting Period Date],
			   sumtots.CededPolicyNumber,
			   sumtots.RIPolicySectionDetailCode,
			   sumtots.RIPolicySectionName,
			   sumtots.TREATY_ID,
			   sumtots.LAYER_NUM,
			   sumtots.TREATYNAME,
			   sumtots.FINTREATY,
			   sumtots.POLEFFYR,
			   sumtots.TransactionInsurerCode,
			   sumtots.TransactionBranchCode,
			   sumtots.FinProdGroup,
			   sumtots.OriginalCurrencyCode,
			   sumtots.CededPremium_USD,
			   sumtots.CededPremium_Orig,
			   sumtots.EarnedCededPremium_USD,
			   sumtots.EarnedCededPremium_Orig,
			   sumtots.CededCommission_USD,
			   sumtots.CededCommission_Orig,
			   sumtots.EarnedCededCommission_USD,
			   sumtots.EarnedCededCommission_Orig,
			   sumtots.subjectpremium,
			   sumtots.subjectpremiumearned from (
					SELECT ep.PolicySource,
						   ep.AccountingPeriod,
						   ep.[Accounting Period Date],
						   ep.CededPolicyNumber,
						   ep.RIPolicySectionDetailCode,
						   ep.RIPolicySectionName,
						   cast(RITRTY.TREATY_ID as int) as TREATY_ID,
						   cast(RITRTY.LAYER_NUM as int) as LAYER_NUM,
						   RITRTY.TREATYNAME,
						   RITRTY.FINTREATY,
						   YEAR(EP.[Inception Date]) as POLEFFYR,
						   ep.TransactionInsurerCode,
						   ep.TransactionBranchCode,
						   ep.FinProdGroup,
						   ep.OriginalCurrencyCode,
						   sum(ep.[Ceded Premium (USD)]) as CededPremium_USD,
						   sum(ep.[Ceded Premium (Original)]) as CededPremium_Orig,
						   sum(ep.[Earned Ceded Premium (USD)]) as EarnedCededPremium_USD,
						   sum(ep.[Earned Ceded Premium (Original)]) as EarnedCededPremium_Orig,
						   sum(ep.[Ceded Acquisition Cost (USD)]) as CededCommission_USD,
						   sum(ep.[Ceded Acquisition Cost (Original)]) as CededCommission_Orig,
						   sum(ep.[Earned Ceded Acquisition Cost (USD)]) as EarnedCededCommission_USD,
						   sum(ep.[Earned Ceded Acquisition Cost (Original)]) as EarnedCededCommission_Orig,
						   sum(ep.subjectpremium) as subjectpremium,
						   sum(ep.subjectpremiumearned) as subjectpremiumearned
					FROM EARNINGS.dbo.tbl_ep_gp ep LEFT OUTER JOIN
						EDW_PREPROD.dbo.LOOKUP_DRAGON_RI_TREATY RITRTY on ep.RIPolicySectionDetailCode = RITRTY.RI_PLCY_SEC_DET_CODE collate database_default
					where ep.AccountingPeriod between @v_start_period and @v_ceded_earnings_max_period
					and ep.RIPolicySectionDetailCode <> 'Not classified at this level'
					group by ep.PolicySource,
							 ep.AccountingPeriod,
							 ep.[Accounting Period Date],
							 ep.CededPolicyNumber,
							 ep.RIPolicySectionDetailCode,
							 ep.RIPolicySectionName,
							 RITRTY.TREATY_ID,
							 RITRTY.LAYER_NUM,
							 RITRTY.TREATYNAME,
							 RITRTY.FINTREATY,
							 YEAR(EP.[Inception Date]),
							 ep.TransactionInsurerCode,
							 ep.TransactionBranchCode,
							 ep.FinProdGroup,
							 ep.OriginalCurrencyCode) sumtots
							 
		where not (sumtots.CededPremium_USD = 0 and sumtots.CededPremium_Orig = 0 and sumtots.EarnedCededPremium_USD = 0 and sumtots.EarnedCededPremium_Orig = 0 and 
				   sumtots.CededCommission_USD = 0 and sumtots.CededCommission_Orig = 0 and sumtots.EarnedCededCommission_USD = 0 and sumtots.EarnedCededCommission_Orig = 0 and 
				   sumtots.subjectpremium = 0 and sumtots.subjectpremiumearned = 0)   

		/*Gather info for etl_controller*/
			
        SET @v_rows_processed = ROWCOUNT_BIG()
        SET @v_last_processed_event_id = SCOPE_IDENTITY()
        SELECT  @v_max_event_id = ISNULL(@v_last_processed_event_id,
                                         @v_max_event_id)
                                         
		SET @v_user_message = 'Ceded earnings summary for ' + @v_ceded_earnings_max_period + ' has been loaded into reins_summary_totals_acctg table'

    ENDPROC:

			/*Gather info for etl_controller*/
			
        SET @v_process_end_datetime = CURRENT_TIMESTAMP
            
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

