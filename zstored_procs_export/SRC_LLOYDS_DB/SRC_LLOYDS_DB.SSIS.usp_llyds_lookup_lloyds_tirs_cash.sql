-- Database: SRC_LLOYDS_DB
-- Schema: SSIS
-- Procedure: usp_llyds_lookup_lloyds_tirs_cash


CREATE PROCEDURE SSIS.usp_llyds_lookup_lloyds_tirs_cash
AS


/**********************************************************************************
**     Name:    usp_llyds_lookup_lloyds_tirs_cash
**     Desc:    Build lookup table for Lloyds TIRS transactions, installments and cash allocations
**     Tables:  EDW_PREPROD.dbo.LOOKUP_LLOYDS_TIRS_CASH
**
**
**		Date:       		Author:         Description:
**		----------			------------    -------------------------------------
**		21st August 2012	Paul Creedon	initial load
**		7th December 2012	Simon Assender	Added rpt_ofc_cd 15 for Miami Lloyds Coverholder
**		22nd May 2013		Paul Creedon	Added expense amount into the net premium calcs
**********************************************************************************/


    SET NOCOUNT ON
    SET ANSI_WARNINGS OFF

    DECLARE
		@v_process_name VARCHAR(100) ,
        @v_last_processed_event_id BIGINT ,
        @v_max_event_id BIGINT ,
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
    SET @v_process_name = 'SSIS.usp_llyds_lookup_lloyds_tirs_cash'
    SET @v_rows_processed = 0
    SET @v_process_start_datetime = CURRENT_TIMESTAMP

    BEGIN TRY

        BEGIN TRANSACTION

			/* Start logic */

			truncate table EDW_PREPROD.dbo.LOOKUP_LLOYDS_TIRS_CASH;

			insert into EDW_PREPROD.dbo.LOOKUP_LLOYDS_TIRS_CASH
			(contract_no,
			treaty_no,
			underwriting_year,
			document_no,
			document_type,
			registration_date,
			accounted_from_date,
			accounted_to_date,
			original_ccy_code,
			gross_prem_orig,
			gross_prem_usd,
			net_prem_orig,
			net_prem_usd,
			losses_paid_orig,
			losses_paid_usd,
			unpaid_amount_orig,
			unpaid_amount_usd,
			cash_loss_adv_amt_orig,
			cash_loss_adv_amt_usd,
			os_losses_orig,
			os_losses_usd,
			cash_allocation_applied_period,
			due_date_system,
			settlement_ccy_code,
			installment_amount_gross_orig,
			installment_amount_gross_usd,
			installment_date,
			installment_no,
			installment_pc,
			remittance_days,
			due_date_adjusted)
			select
			cast(a.trty_no as varchar(10)) + cast(a.underwriting_year as varchar(4)) as contract_no,
			a.trty_no as treaty_no,
			a.underwriting_year as underwriting_year,
			isnull(a.doc_no,a.doc_key) as document_no,
			a.doc_type_text as document_type,
			a.reg_dt as registration_date,
			a.acct_from_dt as accounted_from_date,
			a.acct_to_dt as  accounted_to_date,
			ocurr.curr_iso_cd as original_ccy_code,
			sum(a.prem_wr) as gross_prem_orig,
			sum(a.prem_wr_usd) as gross_prem_usd,
			sum(a.prem_wr - a.brokerage - a.comm - a.tax_on_prem  - a.xpns_amt) as net_prem_orig,
			sum(a.prem_wr_usd - a.brokerage_usd - a.comm_usd - a.tax_on_prem_usd - a.xpns_amt_usd) as net_prem_usd,
			sum(a.loss_pd) as losses_paid_orig,
			sum(a.loss_pd * a.orig_xch_rt) as losses_paid_usd,
			max(a.unpaid_amt) as unpaid_amount_orig, -- we group and 'max' these rows as unpaid amounts are repeated for treaties with multiple lobs, leading to double counting
			max(a.unpaid_amt_us) as unpaid_amount_usd,
			sum(a.cash_loss_adv_amt) as cash_loss_adv_amt_orig,
			sum(a.cash_loss_adv_amt_usd) as cash_loss_adv_amt_usd,
			sum(a.os_losses) os_losses_orig,
			sum(a.os_losses_usd) os_losses_usd,
			cr.applied_period cash_allocation_applied_period,
			convert(date,a.due_dt,23) as due_date_system,
			scurr.curr_iso_cd as settlement_ccy_code,
			sum(ti.install_amt_trc) as installment_amount_gross_orig,
			sum(ti.install_amt_trc * a.orig_xch_rt) as installment_amount_gross_usd,
			ti.install_dt as installment_date,
			ti.install_no as installment_no,
			ti.install_pct as installment_pc,
			tm.remit_days as remittance_days,
			case
			  when a.doc_type_text = 'Deposit' then DATEADD( DAY,isnull(tm.remit_days,0),convert(date,a.due_dt,23))
			  else DATEADD( DAY,30,DATEADD( DAY,isnull(tm.remit_days,0),a.acct_to_dt ))
			end as due_date_adjusted --if its a deposit add remittance days to system due date otherwise add 30 days to accounted to date - logic per karen m and mick g
			from
			SRC_TIRS_DB.dbo.EDW_ACCTS_MasterView a
			left outer join SRC_TIRS_DB.dbo.trty_installs ti on a.doc_key = ti.doc_key
			left outer join SRC_TIRS_DB.dbo.xrf_curr_names ocurr  on ocurr.curr_cd = a.orig_curr_cd
			left outer join SRC_TIRS_DB.dbo.xrf_curr_names scurr  on scurr.curr_cd = a.settl_curr_cd
			left outer join src_tirs_db.dbo.trty_master tm on a.trty_key = tm.trty_key
			left outer join src_tirs_db.dbo.cash_recon cr on cr.partner_key=a.doc_key
			where
			isnull(cr.recon_type_cd,'Z') <> 'AC' and
			a.doc_type_cd <> 'UE' --exclude unearned premium autocalc
			and a.rpt_ofc_cd IN (10, 15, 16) --lloyds and Miami Lloyds Coverholder
			group by
			cast(a.trty_no as varchar(10)) + cast(a.underwriting_year as varchar(4)),
			a.trty_no ,
			a.underwriting_year,
			a.reg_dt ,
			a.acct_from_dt ,
			a.acct_to_dt ,
			ocurr.curr_iso_cd ,
			ocurr.curr_nm ,
			cr.applied_period ,
			convert(date,a.due_dt,23) ,
			a.doc_type_text ,
			scurr.curr_iso_cd ,
			scurr.curr_nm ,
			isnull(a.doc_no,a.doc_key),
			ti.install_dt ,
			ti.install_no ,
			ti.install_pct ,
			tm.remit_days ,
			case
			  when a.doc_type_text = 'Deposit' then DATEADD( DAY,isnull(tm.remit_days,0),convert(date,a.due_dt,23))
			  else DATEADD( DAY,30,DATEADD( DAY,isnull(tm.remit_days,0),a.acct_to_dt ))
			end;

			/* End of Logic */


		/*Gather info for etl_controller*/

        SET @v_rows_processed = ROWCOUNT_BIG()
        SET @v_last_processed_event_id = SCOPE_IDENTITY()
        SET @v_process_end_datetime = CURRENT_TIMESTAMP
        SELECT  @v_max_event_id = ISNULL(@v_last_processed_event_id,
                                         @v_max_event_id)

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
