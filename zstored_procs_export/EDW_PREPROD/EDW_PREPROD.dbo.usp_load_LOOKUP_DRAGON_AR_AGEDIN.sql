-- Database: EDW_PREPROD
-- Schema: dbo
-- Procedure: usp_load_LOOKUP_DRAGON_AR_AGEDIN


CREATE PROCEDURE [dbo].usp_load_LOOKUP_DRAGON_AR_AGEDIN 
	@ForceRunNonMonthEnd BIT=0
AS
    SET NOCOUNT ON;

    DECLARE @vs_process_name VARCHAR(100),
        @vn_last_processed_event_id BIGINT,
        @vn_max_event_id BIGINT,
        @vdt_process_start_datetime DATETIME,
        @vdt_process_end_datetime DATETIME,
        @vn_rows_processed BIGINT,
        @vdt_data_datetime DATETIME,
        @vs_user_message VARCHAR(8000),
        @vn_error INT,
        @vn_error_severity INT,
        @vn_error_state INT,
        @vs_object_name VARCHAR(50),
		@vdtCloseDate DATETIME , 
		@vsAccountingPeriod VARCHAR(10);

    SET @vn_error = 0;
    SET @vs_process_name = OBJECT_SCHEMA_NAME(@@PROCID) + '.' + OBJECT_NAME(@@PROCID);
    SET @vn_rows_processed = 0;
    SET @vdt_process_start_datetime = CURRENT_TIMESTAMP;

    BEGIN TRY

        BEGIN TRANSACTION;

		/***********************************
		Get current data date
		************************************/
		SELECT @vdt_data_datetime  =  (SELECT sql_date FROM etl.dbo.DAY WHERE today  =  1)

		/***********************************************************
		Get CloseDate for date prior to todays date
		************************************************************/

		SELECT	TOP 1 @vdtCloseDate = Closedate, @vsAccountingPeriod = ReportingMonth
		FROM	EDW_PREPROD.dbo.LOOKUP_MONTH_END
		WHERE	CloseDate < (SELECT [sql_date] FROM etl.dbo.DAY WHERE today  =  1)
		ORDER	BY CloseDate DESC
 
  		/******************************************************************************************************************
		Determine if it's the close day of the account period. If it's not will do nothing
		*******************************************************************************************************************/

		IF @vdtCloseDate <> @vdt_data_datetime - 1 AND @ForceRunNonMonthEnd=0
		BEGIN
			SET @vs_user_message = 'It''s not the close date for ' + @vsAccountingPeriod + ' so final AGEDIN and AGEDOUT will not be updated'
			GOTO ENDPROC----do not run the proc
		END

	---- =================================== Table build starts

		DELETE 
		FROM	EDW_PREPROD.dbo.LOOKUP_DRAGON_AR_AGEDIN
		WHERE	MonthEndDt = @vdtCloseDate

		INSERT INTO EDW_PREPROD.dbo.LOOKUP_DRAGON_AR_AGEDIN 

			SELECT
				   insured_name,customer_prodid,customer_entity_name,carrier policy_carrier,
				   cast(policy_eff_date as date) policy_eff_date, cast(policy_exp_date as date) policy_exp_date, cast(payment_due_date as date) payment_due_date,
				   policy_number, subid, INVOICE_NUM,currency_iso_code,
				   case isnull(currency_iso_code, 'USD') 
						when 'USD' then net_due_amt-tot_payments_applied_amt
					WHEN 'CAD' then net_due_amount_original-tot_payments_applied_amt_orig END as balance,
					case when DATEDIFF(DAY,payment_due_date,@vdtCloseDate) <=0 then 
						case isnull(currency_iso_code, 'USD') when 'USD' then net_due_amt-tot_payments_applied_amt
							WHEN 'CAD' then net_due_amount_original-tot_payments_applied_amt_orig END
					else 0 end CurrentDue,--{?BookingDate}
					case when DATEDIFF(DAY,payment_due_date,@vdtCloseDate) between 1 and 30 then 
						case isnull(currency_iso_code, 'USD') when 'USD' then net_due_amt-tot_payments_applied_amt
							WHEN 'CAD' then net_due_amount_original-tot_payments_applied_amt_orig END
					else 0 end OverDue1To30,--{?BookingDate}
					case when DATEDIFF(DAY,payment_due_date,@vdtCloseDate) between 31 and 60 then 
						case isnull(currency_iso_code, 'USD') when 'USD' then net_due_amt-tot_payments_applied_amt
							WHEN 'CAD' then net_due_amount_original-tot_payments_applied_amt_orig END
					else 0 end OverDue31To60,--{?BookingDate}
					case when DATEDIFF(DAY,payment_due_date,@vdtCloseDate) between 61 and 90 then 
						case isnull(currency_iso_code, 'USD') when 'USD' then net_due_amt-tot_payments_applied_amt
							WHEN 'CAD' then net_due_amount_original-tot_payments_applied_amt_orig END
					else 0 end OverDue61To90,--{?BookingDate}
					case when DATEDIFF(DAY,payment_due_date,@vdtCloseDate) >90 then 
						case isnull(currency_iso_code, 'USD') when 'USD' then net_due_amt-tot_payments_applied_amt
							WHEN 'CAD' then net_due_amount_original-tot_payments_applied_amt_orig END
					else 0 end OverGT90 ,--{?BookingDate}
				   insured_country,
				   isnull(cast(net_due_amount_original as decimal(38,2)),0) as net_due_amount_OC,
				   isnull(cast(net_due_amt as decimal(38,2)),0) as net_due_amount_USD,
				   case isnull(currency_iso_code, 'USD') when 'CAD' then isnull(cast(net_due_amount_original as decimal(38,2)),0) ELSE 0 END as net_due_amount_CAD,
				   isnull(tot_payments_applied_amt_orig,0) as tot_payments_applied_amt_OC, 
				   isnull(tot_payments_applied_amt,0) as tot_payments_applied_amt_USD,
				   case isnull(currency_iso_code, 'USD') when 'CAD' then isnull(tot_payments_applied_amt_orig,0) ELSE 0 END as tot_payments_applied_amt_CAD, 
				   (isnull(net_due_amount_original,0)- isnull(tot_payments_applied_amt_orig,0)) as OC_CurrentDue, 
				   (isnull(net_due_amt,0)- isnull(tot_payments_applied_amt,0)) as USD_CurrentDue, 
				   case isnull(currency_iso_code, 'USD') when 'CAD' then  
						(isnull(net_due_amount_original,0)- isnull(tot_payments_applied_amt_orig,0)) ELSE 0 END as CAD_CurrentDue,  
				   subproduct--,IsProgram
				   , @vdtCloseDate as MonthEndDt			
			from 
				(select insured_name,customer_prodid,customer_entity_name,carrier,payment_due_date,net_due_amt,insured_country,
						isnull(t.tot_payments_applied_amt,0) as tot_payments_applied_amt,
						isnull(t.tot_payments_applied_amt_orig,0) as tot_payments_applied_amt_orig,
						isnull(net_due_amount_original,0) as net_due_amount_original,
						s.subproduct, a.POLICY_NUMBER, c.INVOICE_NUM,s.subid,a.currency_iso_code,
						--EDW_PREPROD.[dbo].PROGRAMBUSINESS(S.subproduct, S.subprogram, S.subprodid) IsProgram,
						a.policy_eff_date, s.SUBEXPDATE as policy_exp_date
				 from SRC_DRW_DB.[dbo].[EDW_AR_CUSTOMER_BILL_ITEM_ETL]  a
					  INNER JOIN SRC_DRW_DB.[dbo].[EDW_AR_CUSTOMER_BILL_ETL] c on c.bill_id=a.bill_id 
					  INNER JOIN SRC_DRW_DB.[dbo].[EDW_AR_CUSTOMER_ETL] cc ON c.customer_id=cc.customer_id
					  INNER JOIN SRC_DRW_DB.[dbo].[V_EDW_SUBMISSION_FULL_WITH_CDC] s ON c.subid=s.subid  
					  LEFT OUTER JOIN 
						(select b.bill_item_id,
							sum(cast(b.payment_applied_amt as decimal(18,2))) as tot_payments_applied_amt,                
							sum(cast(b.payment_applied_amt_original as decimal(18,2))) as tot_payments_applied_amt_orig
						 from SRC_DRW_DB.[dbo].[EDW_AR_PAYMENT_APPLIED_ETL] b
							  INNER JOIN SRC_DRW_DB.[dbo].[EDW_AR_BILL_PAYMENT_ETL] d ON b.payment_id=d.payment_id 
						where 
						--Rochamberlain changing date filter for payments as it was not capturing transactions made on the close date - close date time default is 00:00:00.0000000 so txns made on this day are being excluded due to the time
						isnull(payment_deposit_date,@vdtCloseDate) < @vdtCloseDate + 1--{?DepositDate}     
						and isnull(payment_applied_date,@vdtCloseDate) < @vdtCloseDate + 1--{?PaymentAppliedDateCutoff}
						group by b.bill_item_id)  t ON t.bill_item_id=a.bill_item_id
			where 
			--Rochamberlain changing date filter for bookings as it was not capturing bookings made on the close date - close date time default is 00:00:00.0000000 so bookings made on this day are being excluded due to the time
			booking_date < @vdtCloseDate + 1 --{?BookingDate} 

			and carrier in ('AWAU','AWNAC','CIC','CSIC','DNA','DPUI','DSI','GAIC','PRIC','AWRE','AWIC','AWSLIC','AWSIC','VSIC') --({?Carrier})
			and cc.customer_prodid <> 289 --exclude APA
			--and EDW_PREPROD.[dbo].PROGRAMBUSINESS(S.subproduct, S.subprogram, S.subprodid) <> 1
			and insured_country = 'Canada'
			) Z
			where 0.1 < 
				CASE isnull(currency_iso_code, 'USD') 
						WHEN 'USD' then abs(isnull(net_due_amt,0) - isnull(tot_payments_applied_amt,0))
						WHEN 'CAD' then abs(isnull(net_due_amount_original,0)-isnull(tot_payments_applied_amt_orig,0))
				END
			order by 1
		
        

        /*Gather info for etl_controller*/

        SET @vn_last_processed_event_id = SCOPE_IDENTITY();
        SET @vdt_process_end_datetime = CURRENT_TIMESTAMP;
        SELECT @vn_max_event_id = ISNULL(@vn_last_processed_event_id,
                                            @vn_max_event_id
                                        );

        SELECT @vdt_data_datetime =
        (
            SELECT sql_date FROM ETL.dbo.day WHERE today = 1
        );

		ENDPROC:
			SET @vdt_process_end_datetime  =  CURRENT_TIMESTAMP

        /*Update etl_controller:*/

        EXEC ETL.dbo.update_etl_controller @ps_process_name = @vs_process_name,
            @pn_rows_processed = @vn_rows_processed,
            @pdt_data_datetime = @vdt_data_datetime,
            @pdt_process_start_datetime = @vdt_process_start_datetime,
            @pdt_process_end_datetime = @vdt_process_end_datetime,
            @pn_error_number = @vn_error,
            @ps_comment = NULL,
            @pn_max_processed_event_id = @vn_max_event_id;

        COMMIT TRANSACTION;

    END TRY
    BEGIN CATCH

        IF @@TRANCOUNT > 0
        BEGIN
            ROLLBACK TRANSACTION;
        END;

        SET @vdt_process_end_datetime = CURRENT_TIMESTAMP;

        SET @vs_user_message
            = 'Error: Loading table_name between ' + CAST(@vn_last_processed_event_id + 1 AS VARCHAR) + ' and '
              + CAST(@vn_max_event_id AS VARCHAR) + '.';
		
		/*Update etl_controller:*/

        EXEC ETL.dbo.update_etl_controller @ps_process_name = @vs_process_name,
            @pn_rows_processed = @vn_rows_processed,
            @pdt_process_start_datetime = @vdt_process_start_datetime,
            @pdt_data_datetime = @vdt_data_datetime,
            @pdt_process_end_datetime = @vdt_process_end_datetime,
            @pn_error_number = @vn_error,
            @ps_comment = @vs_user_message,
            @pn_max_processed_event_id = @vn_max_event_id;

        /*Log error in error_log table */

        EXEC ETL.dbo.insert_error_log @process_name = @vs_process_name,
            @object_name = @vs_object_name,
            @user_message = @vs_user_message,
            @status = 0,
            @remedy = 'Contact EDW team';

        /*Raise error to SQL Agent*/

        SET @vs_user_message = ERROR_MESSAGE();
        SET @vn_error_severity = ERROR_SEVERITY();
        SET @vn_error_state = ERROR_STATE();

        RAISERROR(@vs_user_message, @vn_error_severity, @vn_error_state);

    END CATCH;

