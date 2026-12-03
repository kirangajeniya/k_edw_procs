-- Database: AW_SRC
-- Schema: premium_hongkong
-- Procedure: usp_load_uwm530


--exec aw_Src.premium_hongkong.usp_load_uwm530

CREATE PROCEDURE premium_hongkong.usp_load_uwm530

AS 

	/*****************************************************************************
	**		Name:	premium_hongkong.usp_load_uwm530
	**		Desc:	MERGES AW_STG AAO delta data into AW_SRC tables.
	**				MERGES data into EDW_PREPROD.dbo.LOOKUP_PREMIUM_HK_BANK_MORTGAGE_INSURANCE
  **
	**
	**		Date:	     	Author:			       Description:
	**		----------	------------	     ---------------------------------------
  **	  14/11/2024  Colin Daley			Initial creation. HK mortgage insurance. GOLD-84. 
  **
	******************************************************************************/

    SET NOCOUNT ON
	
    DECLARE @vs_process_name VARCHAR(100) ,
        @vn_last_processed_event_id BIGINT ,
        @vn_max_event_id BIGINT ,
        @vdt_process_start_datetime DATETIME = GETDATE() ,
        @vdt_process_end_datetime DATETIME ,
        @vn_rows_processed BIGINT ,
        @vdt_data_datetime DATETIME ,
        @vs_user_message VARCHAR(8000) ,
        @vn_error INT ,
        @vn_error_severity INT ,
        @vn_error_state INT ,
        @vs_object_name VARCHAR(50)
    
    SET @vn_error = 0
    SET @vs_process_name = OBJECT_SCHEMA_NAME(@@PROCID) + '.'
        + OBJECT_NAME(@@PROCID)
    SET @vn_rows_processed = 0
    SET @vdt_process_start_datetime = CURRENT_TIMESTAMP

    BEGIN TRY
  
      BEGIN TRANSACTION 

			   MERGE aw_src.premium_hongkong.uwm530 target
            USING 
            ( SELECT bank_name,
							batch_id,
							borrower_dob,
							borrower_employment_type,
							borrower_name,
							cash_out,
							country_by_origin,
							created_user,
							development_name,
							guarantor_dob,
							guarantor_employment_type,
							guarantor_name,
							hibor_loan,
							interest_rate_indicator,
							investment_property,
							loan_amortization_method,
							loan_number,
							mip_version,
							mi_number,
							modified_user,
							non_delegated,
							policy,
							premium_option,
							property_address,
							property_region,
							previous_loan,
							previous_loan_dd,
							loan_change_reason,
							sign_date_sp,
							appraised_value,
							approved_amount,
							dti_ratio,
							floor_ltv,
							gross_area,
							gross_risk_in_force,
							insurance_in_force,
							lenders_incentive,
							lenders_incentive_per,
							levy,
							ltv_ratio,
							max_ltv,
							net_area,
							net_interest_rate,
							net_purchase_price,
							obligor_dti,
							outstanding_loan_balance,
							premium_discount,
							premium_paid,
							purchase_price,
							risk_in_force,
							total_debt_obligors,
							total_salary,
							approved_tenor,
							created_time,
							endcnt,
							modified_time,
							rencnt,
							seq_id,
							year_of_property,
							created_date,
							drawdown_date,
							modified_date,
							property_valuation_date
              FROM aw_stg.premium_hongkong.uwm530_Latest
            ) src
            ON ( target.policy = src.policy AND target.endcnt = src.endcnt AND target.rencnt = src.rencnt AND src.seq_id = target.seq_id)
            WHEN NOT MATCHED 
              THEN INSERT ( bank_name,
							batch_id,
							borrower_dob,
							borrower_employment_type,
							borrower_name,
							cash_out,
							country_by_origin,
							created_user,
							development_name,
							guarantor_dob,
							guarantor_employment_type,
							guarantor_name,
							hibor_loan,
							interest_rate_indicator,
							investment_property,
							loan_amortization_method,
							loan_number,
							mip_version,
							mi_number,
							modified_user,
							non_delegated,
							policy,
							premium_option,
							property_address,
							property_region,
							previous_loan,
							previous_loan_dd,
							loan_change_reason,
							sign_date_sp,
							appraised_value,
							approved_amount,
							dti_ratio,
							floor_ltv,
							gross_area,
							gross_risk_in_force,
							insurance_in_force,
							lenders_incentive,
							lenders_incentive_per,
							levy,
							ltv_ratio,
							max_ltv,
							net_area,
							net_interest_rate,
							net_purchase_price,
							obligor_dti,
							outstanding_loan_balance,
							premium_discount,
							premium_paid,
							purchase_price,
							risk_in_force,
							total_debt_obligors,
							total_salary,
							approved_tenor,
							created_time,
							endcnt,
							modified_time,
							rencnt,
							seq_id,
							year_of_property,
							created_date,
							drawdown_date,
							modified_date,
							property_valuation_date
			        )
             VALUES ( src.bank_name,
							src.batch_id,
							src.borrower_dob,
							src.borrower_employment_type,
							src.borrower_name,
							src.cash_out,
							src.country_by_origin,
							src.created_user,
							src.development_name,
							src.guarantor_dob,
							src.guarantor_employment_type,
							src.guarantor_name,
							src.hibor_loan,
							src.interest_rate_indicator,
							src.investment_property,
							src.loan_amortization_method,
							src.loan_number,
							src.mip_version,
							src.mi_number,
							src.modified_user,
							src.non_delegated,
							src.policy,
							src.premium_option,
							src.property_address,
							src.property_region,
							src.previous_loan,
							src.previous_loan_dd,
							src.loan_change_reason,
							src.sign_date_sp,
							src.appraised_value,
							src.approved_amount,
							src.dti_ratio,
							src.floor_ltv,
							src.gross_area,
							src.gross_risk_in_force,
							src.insurance_in_force,
							src.lenders_incentive,
							src.lenders_incentive_per,
							src.levy,
							src.ltv_ratio,
							src.max_ltv,
							src.net_area,
							src.net_interest_rate,
							src.net_purchase_price,
							src.obligor_dti,
							src.outstanding_loan_balance,
							src.premium_discount,
							src.premium_paid,
							src.purchase_price,
							src.risk_in_force,
							src.total_debt_obligors,
							src.total_salary,
							src.approved_tenor,
							src.created_time,
							src.endcnt,
							src.modified_time,
							src.rencnt,
							src.seq_id,
							src.year_of_property,
							src.created_date,
							src.drawdown_date,
							src.modified_date,
							src.property_valuation_date
              )
            WHEN MATCHED
              THEN UPDATE SET
							target.bank_name = src.bank_name,
							target.batch_id = src.batch_id,
							target.borrower_dob = src.borrower_dob,
							target.borrower_employment_type = src.borrower_employment_type,
							target.borrower_name = src.borrower_name,
							target.cash_out = src.cash_out,
							target.country_by_origin = src.country_by_origin,
							target.created_user = src.created_user,
							target.development_name = src.development_name,
							target.guarantor_dob = src.guarantor_dob,
							target.guarantor_employment_type = src.guarantor_employment_type,
							target.guarantor_name = src.guarantor_name,
							target.hibor_loan = src.hibor_loan,
							target.interest_rate_indicator = src.interest_rate_indicator,
							target.investment_property = src.investment_property,
							target.loan_amortization_method = src.loan_amortization_method,
							target.loan_number = src.loan_number,
							target.mip_version = src.mip_version,
							target.mi_number = src.mi_number,
							target.modified_user = src.modified_user,
							target.non_delegated = src.non_delegated,
							target.policy = src.policy,
							target.premium_option = src.premium_option,
							target.property_address = src.property_address,
							target.property_region = src.property_region,
							target.previous_loan = src.previous_loan,
							target.previous_loan_dd = src.previous_loan_dd,
							target.loan_change_reason = src.loan_change_reason,
							target.sign_date_sp = src.sign_date_sp,
							target.appraised_value = src.appraised_value,
							target.approved_amount = src.approved_amount,
							target.dti_ratio = src.dti_ratio,
							target.floor_ltv = src.floor_ltv,
							target.gross_area = src.gross_area,
							target.gross_risk_in_force = src.gross_risk_in_force,
							target.insurance_in_force = src.insurance_in_force,
							target.lenders_incentive = src.lenders_incentive,
							target.lenders_incentive_per = src.lenders_incentive_per,
							target.levy = src.levy,
							target.ltv_ratio = src.ltv_ratio,
							target.max_ltv = src.max_ltv,
							target.net_area = src.net_area,
							target.net_interest_rate = src.net_interest_rate,
							target.net_purchase_price = src.net_purchase_price,
							target.obligor_dti = src.obligor_dti,
							target.outstanding_loan_balance = src.outstanding_loan_balance,
							target.premium_discount = src.premium_discount,
							target.premium_paid = src.premium_paid,
							target.purchase_price = src.purchase_price,
							target.risk_in_force = src.risk_in_force,
							target.total_debt_obligors = src.total_debt_obligors,
							target.total_salary = src.total_salary,
							target.approved_tenor = src.approved_tenor,
							target.created_time = src.created_time,
							target.endcnt = src.endcnt,
							target.modified_time = src.modified_time,
							target.rencnt = src.rencnt,
							target.seq_id = src.seq_id,
							target.year_of_property = src.year_of_property,
							target.created_date = src.created_date,
							target.drawdown_date = src.drawdown_date,
							target.modified_date = src.modified_date,
							target.property_valuation_date = src.property_valuation_date
							;
 
 -- load edw_preprod lookup table
 -- most columns retain the original value, so if a full reload is required it would need to use the history table, eg. (SELECT * FROM (SELECT *, ROW_NUMBER() OVER (PARTITION BY policy ORDER by created_date) AS rn FROM aw_src.premium_hongkong.uwm530) WHERE rn = 1)

 		MERGE EDW_PREPROD.dbo.LOOKUP_PREMIUM_HK_BANK_MORTGAGE_INSURANCE target
            USING 
            ( SELECT seq_id
				,policy
				,bank_name AS Name_of_Bank
				,loan_number AS Bank_Loan_Reference_Number
				,approved_amount AS Approved_Mortgage_Loan_Amount
				,Value_of_the_Property_at_Mortgage_Loan_Origination 
				,purchase_price AS Property_Transaction_Price
				,ltv_ratio AS LTV_at_Origination
				,outstanding_loan_balance AS Current_Outstanding_Loan_Balance
				,gross_risk_in_force
				,floor_ltv
				,premium_option AS MIP_Premium_Payment_Method
				,premium_paid AS Prem_Amount_After_DC 
				,drawdown_date AS Loan_Drawdown_Date
				,max_ltv
				FROM 	(SELECT 			seq_id
											,policy
											,bank_name
											,loan_number
											,approved_amount
											,CASE WHEN appraised_value < net_purchase_price 
													THEN appraised_value 
													ELSE net_purchase_price
											END AS Value_of_the_Property_at_Mortgage_Loan_Origination 
											,purchase_price
											,ltv_ratio
											,outstanding_loan_balance
											,gross_risk_in_force
											,floor_ltv
											,premium_option
											,premium_paid  
											,drawdown_date
											,max_ltv
											,ROW_NUMBER() OVER (PARTITION BY [POLICY] ORDER BY SEQ_ID DESC) AS row_num
							FROM aw_stg.premium_hongkong.uwm530_Latest) sub
				WHERE row_num = 1
            ) src
            ON ( target.policy COLLATE DATABASE_DEFAULT = src.policy COLLATE DATABASE_DEFAULT)
            WHEN NOT MATCHED 
              THEN INSERT (
				SEQ_ID
				,Policy
				,Name_of_Bank
				,Bank_Loan_Reference_Number
				,Approved_Mortgage_Loan_Amount
				,Value_of_the_Property_at_Mortgage_Loan_Origination
				,Property_Transaction_Price
				,LTV_at_Origination
				,Current_Outstanding_Loan_Balance
				,[Gross_Risk_in_Force]
				,Floor_LTV
				,MIP_Premium_Payment_Method
				,Prem_Amount_After_DC
				,Loan_Drawdown_Date
				,Max_LTV)
             VALUES ( src.seq_id
					,src.policy
					,src.Name_of_Bank
					,src.Bank_Loan_Reference_Number
					,src.Approved_Mortgage_Loan_Amount
					,src.Value_of_the_Property_at_Mortgage_Loan_Origination 
					,src.Property_Transaction_Price
					,src.LTV_at_Origination
					,src.Current_Outstanding_Loan_Balance
					,src.gross_risk_in_force
					,src.floor_ltv
					,src.MIP_Premium_Payment_Method
					,src.Prem_Amount_After_DC 
					,src.Loan_Drawdown_Date
					,src.max_ltv
              )
            WHEN MATCHED
              THEN UPDATE SET -- only a few columns use latest values, the rest retain the original values
							target.Name_of_Bank = src.Name_of_Bank,
							target.Bank_Loan_Reference_Number = src.Bank_Loan_Reference_Number,
							target.Current_Outstanding_Loan_Balance = src.Current_Outstanding_Loan_Balance,
							target.Gross_Risk_in_Force = src.Gross_Risk_in_Force
							;
 
        /*Gather info for etl_controller*/
                
        SET @vn_rows_processed = ROWCOUNT_BIG()
        SET @vn_last_processed_event_id = SCOPE_IDENTITY()
        SET @vdt_process_end_datetime = CURRENT_TIMESTAMP
        SELECT  @vn_max_event_id = ISNULL(@vn_last_processed_event_id,
                                          @vn_max_event_id)
                         
        SELECT  @vdt_data_datetime = ( SELECT   sql_date
                                       FROM     etl.dbo.DAY
                                       WHERE    today = 1
                                     )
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

		/*Update etl_controller:*/

         EXEC etl.dbo.update_etl_controller @ps_process_name = @vs_process_name,
            @pn_rows_processed = @vn_rows_processed,
            @pdt_process_start_datetime = @vdt_process_start_datetime,
            @pdt_data_datetime = @vdt_process_start_datetime,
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