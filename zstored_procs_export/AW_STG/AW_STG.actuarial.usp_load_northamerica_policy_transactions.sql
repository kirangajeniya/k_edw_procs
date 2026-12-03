-- Database: AW_STG
-- Schema: actuarial
-- Procedure: usp_load_northamerica_policy_transactions


--exec AW_STG.[actuarial].[usp_load_northamerica_policy_transactions]

CREATE PROCEDURE [actuarial].[usp_load_northamerica_policy_transactions]
AS

	/*****************************************************************************
	*		Name:	actuarial.usp_load_northamerica_policy_transactions
	*		Desc:	Loads policy fact table which is then pushed to shared services server.
	*		Tables:  
	*			actuarial.northamerica_policy_transactions
	*
	*		Date:		    Author:			       Description:
	*		----------	------------	     ---------------------------------------
  **  11/23/2015	Robert Mc Gonigle  Initial version.
  **                                 Add monthly task to populate and push
  **                                 new northamerica tables to shared services server.
  **                                 AccuRev 1802. INC0248599, CCB #5915.
  **  03/10/2016	Robert Mc Gonigle  Add CommissionUSD, BrokerageUSD, AcquisitionCostUSD.
  **                                 AccuRev 2000. INC0271001, CCB #6473.  
  **  06/08/2017	Robert Mc Gonigle  Include records with ActuarialLOB LIKE 'LlyBermuda%'.
	**	                               AccuRev #3606, Jira #: SD-2987, CCB #: 8727
	******************************************************************************/

	SET TRANSACTION ISOLATION LEVEL READ UNCOMMITTED
    SET NOCOUNT ON
    SET ANSI_WARNINGS OFF 
	
    DECLARE @v_process_name VARCHAR(100) ,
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
        @v_object_name VARCHAR(50),
        @v_date_time datetime = GETDATE()

    SET @v_error = 0
    SET @v_process_name = OBJECT_SCHEMA_NAME(@@PROCID)+'.'+OBJECT_NAME(@@PROCID)
    SET @v_rows_processed = 0
    SET @v_process_start_datetime = CURRENT_TIMESTAMP

    SELECT @v_data_datetime = CAST(etlData AS DATETIME)
    FROM edw_staging.dbo.[_ETLControl]
    WHERE etlKey = 'Build_date'
    
    BEGIN TRY 

      -- **************************************
      -- northamerica Policy Trans Data
      -- **************************************
      TRUNCATE TABLE [AW_STG].[actuarial].[northamerica_Policy_Transactions]
      
      INSERT INTO [AW_STG].[actuarial].[northamerica_Policy_Transactions]
                 ([PolicyNumber]
                 ,[CededPolicyNumber]
                 ,[CededPolicyName]
                 ,[DragonCoverage]
                 ,[ActuarialLOB]
                 ,[FinancialProductGroup]
                 ,[InceptionDate]
                 ,[ExpiryDate]
                 ,[AccountingPeriod]
                 ,[AccountingYear]
                 ,[PremiumUSD]
                 ,[PremiumPlusCeded]
                 ,[EarnedPremiumUSD]
                 ,[EarnedPremiumPlusEarnedCededUSD]
                 ,[RiskLocationState]
                 ,CommissionUSD
                 ,BrokerageUSD
                 ,AcquisitionCostUSD)
        SELECT 
                PolicyNumber = [Policy Number] ,
                CededPolicyNumber = CededPolicyNumber ,
                CededPolicyName = CededPolicyName ,
                DragonCoverage = drg_coverage ,
                ActuarialLOB = ActuarialLOB ,
                FinancialProductGroup = FinProdGroup ,
                InceptionDate = [Inception Date] ,
                ExpiryDate = [Expiry Date] ,
                AccountingPeriod = AccountingPeriod ,
                AccountingYear = YEAR([Accounting Period Date]) ,
                PremiumUSD = [Premium (USD)] ,
                PremiumPlusCeded = PremiumPlusCeded ,
                EarnedPremiumUSD = [Earned Premium (USD)] ,
                EarnedPremiumPlusEarnedCededUSD = [Earned Premium Plus Earned Ceded (USD)] ,
                RiskLocationState = RiskLocationState,
                CommissionUSD = [Commission (USD)],
                BrokerageUSD = [Brokerage (USD)] ,
                AcquisitionCostUSD = [Acquisition Cost (USD)]               
        FROM    EARNINGS.dbo.tbl_ep_gp
        WHERE   ( ( PolicySource = 'DRAGON' ) --)
                  OR ( PolicySource = 'GENIUS'
                       AND ( ActuarialLOB LIKE 'US%'
                             OR ActuarialLOB LIKE 'Bermuda%'
                             OR ActuarialLOB LIKE 'BDA/SWI%'
                             OR ActuarialLOB LIKE 'LlyBermuda%'
                           )
                     )
                  OR ( AwwFlag = 'Y'
                       AND BranchGroup IN ( 'Bermuda', 'USA' )
                     )
                );
        					
		    /*Gather info for etl_controller*/
			
        SET @v_rows_processed = ROWCOUNT_BIG()
        SET @v_last_processed_event_id = SCOPE_IDENTITY()
        SET @v_process_end_datetime = CURRENT_TIMESTAMP
        SELECT  @v_max_event_id = ISNULL(@v_last_processed_event_id,@v_max_event_id)

		/*Update etl_controller:*/
                       
		EXEC etl.dbo.update_etl_controller @ps_process_name = @v_process_name,
           @pn_rows_processed = @v_rows_processed,
           @pdt_data_datetime = @v_data_datetime,
           @pdt_process_start_datetime = @v_process_start_datetime,
           @pdt_process_end_datetime = @v_process_end_datetime,
           @pn_error_number = @v_error, @ps_comment = NULL,
           @pn_max_processed_event_id = @v_max_event_id						
						

    END TRY

    BEGIN CATCH
        

        SET @v_process_end_datetime = CURRENT_TIMESTAMP

        SET @v_user_message = 'Error: Loading fact table dbo.northamerica_policy_transactions for northamerica Reporting'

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
            @status = 0, @remedy = 'Contact EDW team.'

		/*Raise error to SQL Agent*/

        SET @v_user_message = ERROR_MESSAGE() ;
        SET @v_error_severity = ERROR_SEVERITY() ;
        SET @v_error_state = ERROR_STATE() ;

        RAISERROR ( @v_user_message, @v_error_severity, @v_error_state )

    END CATCH	


